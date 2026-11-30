#!/usr/bin/env python3
"""page-export.py --browser PATH --kind pdf|png --out FILE [--board N --width W --height H] PAGE: a deck's or board's PDF, or one artboard's PNG, rendered as dk check renders a page: at its static content URL under its own policy, served by the preview server of $DESIGN_KIT_DIR when one answers (reused and left), else by a serve.py of this run's own on an ephemeral port (no .preview.* file written, stopped after); a page outside that folder, one its server never serves, a name not .html, or any page with DESIGN_KIT_DIR unset, from a throwaway copy on such a server, removed after; in Chrome over DevTools with its sandbox on (off as root or with DESIGN_KIT_BROWSER_NO_SANDBOX=1), a throwaway profile, no network, downloads denied and every request failed but the page's own, its static content URL and files under that URL's segment; written beside FILE (beside its target when FILE is a symlink, keeping an existing file's mode) under a temp name, renamed on success. Exit 0 written, 2 bad arguments, 3 no browser at PATH, 4 nothing written (one line on stderr says why).
Misses: page script still runs: it can reach this machine's loopback by preconnect and by TURN, connections no request carries; a page from a throwaway copy has none of the files beside it, and one at decks/x.html or boards/x.html loads no server file; a host approved in .allow.json is not loaded; a run killed with SIGKILL leaves its own server (which ends at its idle limit) and throwaway folder, a .part beside FILE and the dk-check-* profile; its own server is listed in servers.json while it runs; a port in .preview.url that answers while .preview.pid names a live process is taken for the folder's server.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/page-export.py
"""
import argparse
import base64
import importlib.util
import os
import re
import select
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
from urllib.parse import quote, urlsplit

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("dkcheck", os.path.join(HERE, "render-check.py"))
check = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(check)

PNG_BUDGET_MS = 3000  # virtual time, as --virtual-time-budget=3000 gave the CLI
BUDGET_WAIT_S = 10  # real seconds to wait for that budget
SETTLE_S = 5
MAX_PX = 16384
WORLD = "design-kit-export"
PDF_TAB = (1280, 720)
PDF_CHUNK = 1 << 20  # bytes per IO.read of the printed PDF's stream
COPY_FOLDER = "decks"  # boards/ gets the same policy: a page two parts deep loads no server file either way
SERVE = os.path.join(HERE, "serve.py")
SERVER_START_S = 10
STOP_S = 2  # each wait of the cleanup: a signal during it is ignored, so none may hang
SANDBOX_LINE = ("the browser's sandbox could not start here; set DESIGN_KIT_BROWSER_NO_SANDBOX=1 to export without it"
                " (page script then runs outside the OS sandbox)")
SANDBOX_ERR = re.compile(r"No usable sandbox|Failed to move to new namespace|FATAL:zygote_host_impl_linux")


def die(msg, rc):
    print("dk export: " + msg, file=sys.stderr)
    sys.exit(rc)


class Failed(Exception):
    """A page-side failure; its text is the reason."""


class WriteFailed(Exception):
    """The output's temp file could not be written; its text is the reason."""


def running_origin(root):
    """The loopback origin of root's preview server when .preview.pid names a live process and the port in .preview.url answers, else None."""
    try:
        with open(os.path.join(root, ".preview.pid"), encoding="ascii") as fh:
            pid = int(fh.read().strip())
        with open(os.path.join(root, ".preview.url"), encoding="ascii") as fh:
            port = urlsplit(fh.read().strip()).port
        if pid <= 0 or not port:  # kill(0) addresses the process group and kill(-1) every process the caller may signal, not a server
            return None
        os.kill(pid, 0)
        socket.create_connection(("127.0.0.1", port), timeout=1).close()
    except (OSError, ValueError):
        return None
    # 127.0.0.1, not the URL file's host: a LAN server's printed address is not loopback, and only loopback is given a raw page
    return "http://127.0.0.1:%d" % port


def free_port():
    with socket.socket() as sock:  # an ephemeral port: 8124-8139 are the users' preview ports, 8123 taskmaster's
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def own_server(root, servers):
    """The origin of a serve.py of this run's own on root, or None when it did not start; each one is in servers from its start, and a port taken before its bind is tried once more."""
    env = {k: v for k, v in os.environ.items() if k not in ("DESIGN_KIT_PORT", "DESIGN_KIT_OPEN")}
    for _ in range(2):
        port = free_port()
        with tempfile.TemporaryFile() as err:
            proc = subprocess.Popen([sys.executable, "-I", SERVE, "--docroot", root, "--port", str(port)], stdin=subprocess.DEVNULL,
                                    stdout=subprocess.PIPE, stderr=err, start_new_session=True, env=env)
            servers.append(proc)
            until = time.monotonic() + SERVER_START_S
            while time.monotonic() < until and select.select([proc.stdout], [], [], until - time.monotonic())[0]:
                line = proc.stdout.readline()
                if line.startswith(b"design-kit: serving "):
                    return "http://127.0.0.1:%d" % port
                if not line:
                    break
            stop_server(proc)
            servers.remove(proc)
            err.seek(0)
            if b"cannot bind" not in err.read():
                return None
    return None


def stop_server(proc):
    proc.terminate()
    try:
        proc.wait(STOP_S)
    except subprocess.TimeoutExpired:
        proc.kill()
        try:
            proc.wait(STOP_S)
        except subprocess.TimeoutExpired:
            pass
    proc.stdout.close()


def copy_name(path):
    stem = os.path.splitext(os.path.basename(path))[0]
    return re.sub(r"[^a-z0-9-]+", "-", stem.lower()).strip("-")[:64] or "export"


class ExportChrome(check.Chrome):
    """render-check.py's Chrome, keeping the top frame's navigations and the end of a virtual-time budget, and failing each request of the fenced tab that is not the page's."""

    PREFS = {"net": {"network_prediction_options": 2}}  # network prediction off; whether that stops a page's <link rel=preconnect> is not settled (derivation § Fence)

    def __init__(self, *a, **k):
        self.navs = {}
        self.fence = None
        super().__init__(*a, **k)

    def keep(self, e):
        name, p = e["method"], e.get("params") or {}
        if name == "Page.frameNavigated" and not (p.get("frame") or {}).get("parentId"):
            self.navs.setdefault(e.get("sessionId"), []).append(str((p.get("frame") or {}).get("url", "")))
        elif name == "Emulation.virtualTimeBudgetExpired":
            self.events.append(e)
        else:
            super().keep(e)

    def fenced(self, sid, origin, url, rel):
        """From now on the tab sid loads url, the static content URL it is sent to and files under that URL's segment, and nothing else."""
        self.fence = {"sid": sid, "origin": origin, "url": url.split("#")[0], "tail": "/" + quote(rel), "segment": None}
        self.call("Fetch.enable", {"patterns": [{"urlPattern": "*"}]}, sid)

    def allowed(self, url):
        f = self.fence
        if url == f["url"]:
            return True
        parts = urlsplit(url)
        own = check.CONTENT.match(parts.path) if "%s://%s" % (parts.scheme, parts.netloc) == f["origin"] else None
        if own and f["segment"] is None and parts.path == own.group(0) + f["tail"]:
            f["segment"] = own.group(0)
        return bool(own) and own.group(0) == f["segment"]

    def read(self, deadline):
        msg = super().read(deadline)
        if msg.get("method") == "Fetch.requestPaused" and self.fence and msg.get("sessionId") == self.fence["sid"]:
            p = msg.get("params") or {}
            if self.allowed(str((p.get("request") or {}).get("url", ""))):
                self.send("Fetch.continueRequest", {"requestId": p.get("requestId")}, msg["sessionId"])
            else:
                self.send("Fetch.failRequest", {"requestId": p.get("requestId"), "errorReason": "BlockedByClient"}, msg["sessionId"])
        return msg


def stay(ch, sid, origin, rel):
    """Failed unless the tab's top document is still the static content URL of rel it first committed."""
    urls = list(ch.navs.get(sid, []))
    while urls and urls[0] == "about:blank":
        urls.pop(0)
    first = urls[0] if urls else ""
    path = urlsplit(first).path
    if not (first.startswith(origin + "/") and check.CONTENT.match(path) and path.endswith("/" + quote(rel))):
        raise Failed("the server did not send the page to its static content URL")
    if any(u.split("#")[0] != first.split("#")[0] for u in urls[1:]):
        raise Failed("the page navigated away from itself")


def render(ch, url, rel, origin, kind, w, h, put):
    """Hands the PDF's or PNG's bytes to put, in order."""
    ch.call("Browser.setDownloadBehavior", {"behavior": "deny"})
    sid = ch.open(w, h)[1]
    ch.fenced(sid, origin, url, rel)
    nav = ch.call("Page.navigate", {"url": url}, sid)
    if nav.get("errorText"):
        raise Failed("the page did not load: " + nav["errorText"])
    if not ch.wait_for(sid, "Page.loadEventFired", check.LOAD_S):
        raise Failed("the page did not finish loading in %g s" % check.LOAD_S)
    for e in ch.events:
        p = e.get("params") or {}
        if e.get("sessionId") == sid and e["method"] == "Network.responseReceived" and p.get("type") == "Document" and p.get("frameId") == nav["frameId"]:
            raise Failed("the page did not load: HTTP %d" % p["response"]["status"])
    if kind == "pdf":
        try:
            ctx = ch.call("Page.createIsolatedWorld", {"frameId": nav["frameId"], "worldName": WORLD}, sid)["executionContextId"]
            ch.evaluate(sid, check.SETTLE_JS, SETTLE_S, ctx)
        except (TimeoutError, RuntimeError):
            if time.monotonic() >= ch.deadline:
                raise
        stay(ch, sid, origin, rel)
        stream = ch.call("Page.printToPDF", {"printBackground": True, "preferCSSPageSize": True, "displayHeaderFooter": False,
                                             "transferMode": "ReturnAsStream"}, sid)["stream"]
        while True:
            got = ch.call("IO.read", {"handle": stream, "size": PDF_CHUNK}, sid)
            put(base64.b64decode(got["data"]) if got.get("base64Encoded") else got["data"].encode("latin-1"))
            if got.get("eof"):
                break
        ch.call("IO.close", {"handle": stream}, sid)
    else:
        # after the load event: a budget set before Page.navigate runs out before the page commits
        ch.call("Emulation.setVirtualTimePolicy", {"policy": "pauseIfNetworkFetchesPending", "budget": PNG_BUDGET_MS}, sid)
        ch.wait_for(sid, "Emulation.virtualTimeBudgetExpired", BUDGET_WAIT_S)
        stay(ch, sid, origin, rel)
        put(base64.b64decode(ch.call("Page.captureScreenshot", {"format": "png"}, sid)["data"]))
    stay(ch, sid, origin, rel)


def sandbox_failed(ch):
    return not ch.answered and ch.sandboxed and bool(SANDBOX_ERR.search(ch.said()))


def browser_failed(ch, exc):
    """The reason a browser failure ends the export with: its sandbox only when its own stderr names it."""
    if sandbox_failed(ch):
        return SANDBOX_LINE
    said = ch.said()
    if not ch.answered and (isinstance(exc, (EOFError, BrokenPipeError)) or ch.proc.poll() is not None):
        for line in [l for l in said.splitlines() if l.strip()][-5:]:
            print("".join(c if c.isprintable() else "?" for c in line)[:300], file=sys.stderr)
        return "the browser exited before answering (see its error above)"
    return "the browser failed: %s; nothing was exported" % exc


def main(argv=None):
    started = time.monotonic()
    ap = argparse.ArgumentParser(prog="page-export.py", description="A deck's or board's PDF, or one artboard's PNG, from the static lane.")
    ap.add_argument("--browser", required=True)
    ap.add_argument("--kind", required=True, choices=("pdf", "png"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--board", type=int)
    ap.add_argument("--width", type=int)
    ap.add_argument("--height", type=int)
    ap.add_argument("page")
    a = ap.parse_args(argv)
    png = a.kind == "png"
    sized = (a.board, a.width, a.height)
    if not png and any(v is not None for v in sized):
        die("--board, --width and --height go with --kind png only", 2)
    if png and any(v is None for v in sized):
        die("--kind png needs --board, --width and --height", 2)
    if png and not 0 <= a.board <= 999:
        die("--board takes 0 to 999", 2)
    if png and not (1 <= a.width <= MAX_PX and 1 <= a.height <= MAX_PX):
        die("--width and --height take 1 to %d px" % MAX_PX, 2)
    if not (os.path.isfile(a.browser) and os.access(a.browser, os.X_OK)):
        die("no browser at %s (not an executable file)" % a.browser, 3)
    if not os.path.isfile(a.page):
        die("no such file: %s" % a.page, 2)
    real = os.path.realpath(a.page)

    check.exit_on_signals()
    throwaway = tmp_out = fd = ch = None
    servers = []
    try:
        root = os.environ.get("DESIGN_KIT_DIR")
        why = "%s is outside %s" % (a.page, root) if root else "%s is in no preview folder (DESIGN_KIT_DIR is not set)" % a.page
        if root and (real + os.sep).startswith(os.path.realpath(root) + os.sep):
            try:
                real, rel = check.resolve(root, real)
                why = None
            except ValueError as exc:
                why = str(exc)
        if why:
            rel = COPY_FOLDER + "/" + copy_name(real) + ".html"
            throwaway = tempfile.mkdtemp(prefix="dk-export-")
            os.makedirs(os.path.join(throwaway, COPY_FOLDER))
            shutil.copyfile(real, os.path.join(throwaway, *rel.split("/")))
            print("dk export: %s: exported from a throwaway copy, without the files beside it" % why, file=sys.stderr)
        origin = None if throwaway else running_origin(root)
        if not origin:
            origin = own_server(throwaway or os.path.realpath(root), servers)
        if not origin:
            die("the preview server did not start; nothing was exported", 4)
        url = "%s/%s?static=1%s" % (origin, quote(rel), "#board=%d" % a.board if png else "")
        tab = (a.width, a.height) if png else PDF_TAB

        target = os.path.realpath(a.out)  # through a symlink at FILE, as the CLI's write was
        try:
            mode = os.stat(target).st_mode & 0o7777
        except OSError:
            mask = os.umask(0)
            os.umask(mask)
            mode = 0o666 & ~mask  # not mkstemp's 0600: an export is meant to be shared, as the CLI's was
        try:
            fd, tmp_out = tempfile.mkstemp(dir=os.path.dirname(target), prefix="." + os.path.basename(target) + ".", suffix=".part")
            os.fchmod(fd, mode)
        except OSError as exc:
            die("could not write %s: %s" % (a.out, exc.strerror or exc), 4)

        def put(data):
            try:
                view = memoryview(data)
                while view:
                    view = view[os.write(fd, view):]
            except OSError as exc:
                raise WriteFailed(exc.strerror or str(exc))

        deadline = started + check.TOTAL_S
        try:
            ch = ExportChrome(a.browser, deadline, check.TOTAL_S)  # the deadline is the only limit of a call
        except OSError as exc:
            die("could not start %s: %s; nothing was exported" % (a.browser, exc.strerror or exc), 4)
        try:
            render(ch, url, rel, origin, a.kind, *tab, put)
        except Failed as exc:
            die("%s; nothing was exported" % exc, 4)
        except WriteFailed as exc:
            die("could not write %s: %s" % (a.out, exc), 4)
        except (EOFError, OSError, RuntimeError, TimeoutError) as exc:
            if time.monotonic() >= deadline and not sandbox_failed(ch):
                die("the export ran past %g s; nothing was exported" % check.TOTAL_S, 4)
            die(browser_failed(ch, exc), 4)
        try:
            os.close(fd)
            fd = None
            os.replace(tmp_out, target)
        except OSError as exc:
            die("could not write %s: %s" % (a.out, exc.strerror or exc), 4)
        tmp_out = None
        return 0
    finally:
        for s in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
            signal.signal(s, signal.SIG_IGN)  # a second signal would end the cleanup half-way
        if ch:
            ch.close(STOP_S)
        for proc in servers:
            stop_server(proc)
        if throwaway:
            shutil.rmtree(throwaway, ignore_errors=True)
        if fd is not None:
            try:
                os.close(fd)
            except OSError:
                pass
        if tmp_out:
            try:
                os.unlink(tmp_out)
            except OSError:
                pass


if __name__ == "__main__":
    try:
        sys.exit(main())
    except SystemExit:
        raise
    except Exception as exc:  # print no page-controlled text
        die("stopped on an unexpected %s; nothing was exported" % type(exc).__name__, 4)
