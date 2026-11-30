#!/usr/bin/env python3
"""page-export.py --browser PATH --kind pdf|png --out FILE [--board N --width W --height H] PAGE: a deck's or board's PDF, or one artboard's PNG, rendered as dk check renders a page: at its static content URL under its own policy, served by the preview server of $DESIGN_KIT_DIR (else .cc-artifacts/design-kit at the git top), or, for a page outside that folder, from a throwaway copy on a throwaway server, both removed after; in Chrome over DevTools with its sandbox on (off as root or with DESIGN_KIT_BROWSER_NO_SANDBOX=1), a throwaway profile, no network and downloads denied; written beside FILE under a temp name, renamed on success. Exit 0 written, 2 bad arguments or a page the server never serves, 3 no browser at PATH, 4 nothing written (one line on stderr says why).
Misses: page script still runs: it can reach this machine's loopback by navigating itself (then nothing is written), by preconnect and by TURN; a page outside the folder exports without the files beside it, and one at decks/x.html or boards/x.html loads no server file; a host approved in .allow.json is not loaded; a run killed with SIGKILL leaves the throwaway folder and its server (which ends at its idle limit), a .part beside FILE (empty until the write) and the dk-check-* profile; a run that started the folder's server stops it at its end, even when another export, dk preview or dk check began using it meanwhile; an alive pid in .preview.pid that is not the server reads as a server already running.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/page-export.py
"""
import argparse
import base64
import importlib.util
import os
import re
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
SANDBOX_LINE = ("the browser's sandbox could not start here; set DESIGN_KIT_BROWSER_NO_SANDBOX=1 to export without it"
                " (page script then runs outside the OS sandbox)")
BOARD_META = re.compile(rb'<meta\s+name="design-kit-board"')


def die(msg, rc):
    print("dk export: " + msg, file=sys.stderr)
    sys.exit(rc)


class Failed(Exception):
    """A page-side failure; its text is the reason."""


def docroot():
    """DESIGN_KIT_DIR, else .cc-artifacts/design-kit at the git top: deck-export.sh's rule."""
    if os.environ.get("DESIGN_KIT_DIR"):
        return os.environ["DESIGN_KIT_DIR"]
    try:
        top = subprocess.run(["git", "rev-parse", "--show-cdup"], capture_output=True, text=True)
        cdup = top.stdout.rstrip("\n") if top.returncode == 0 else ""
    except OSError:
        cdup = ""
    return cdup + ".cc-artifacts/design-kit"


def server_up(root):
    try:
        with open(os.path.join(root, ".preview.pid"), encoding="ascii") as fh:
            pid = int(fh.read().strip())
        if pid <= 0:  # kill(0) addresses the process group and kill(-1) every process the caller may signal, not a server
            return False
        os.kill(pid, 0)
        return True
    except (OSError, ValueError):
        return False


def copy_name(path):
    stem = os.path.splitext(os.path.basename(path))[0]
    return re.sub(r"[^a-z0-9-]+", "-", stem.lower()).strip("-")[:64] or "export"


class ExportChrome(check.Chrome):
    """render-check.py's Chrome, keeping the top frame's navigations and the end of a virtual-time budget."""

    def __init__(self, *a, **k):
        self.navs = {}
        super().__init__(*a, **k)

    def keep(self, e):
        name, p = e["method"], e.get("params") or {}
        if name == "Page.frameNavigated" and not (p.get("frame") or {}).get("parentId"):
            self.navs.setdefault(e.get("sessionId"), []).append(str((p.get("frame") or {}).get("url", "")))
        elif name == "Emulation.virtualTimeBudgetExpired":
            self.events.append(e)
        else:
            super().keep(e)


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


def render(ch, url, rel, origin, kind, w, h):
    """The PDF's or PNG's bytes."""
    ch.call("Browser.setDownloadBehavior", {"behavior": "deny"})
    sid = ch.open(w, h)[1]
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
        out = ch.call("Page.printToPDF", {"printBackground": True, "preferCSSPageSize": True, "displayHeaderFooter": False}, sid)
    else:
        # after the load event: a budget set before Page.navigate runs out before the page commits
        ch.call("Emulation.setVirtualTimePolicy", {"policy": "pauseIfNetworkFetchesPending", "budget": PNG_BUDGET_MS}, sid)
        ch.wait_for(sid, "Emulation.virtualTimeBudgetExpired", BUDGET_WAIT_S)
        stay(ch, sid, origin, rel)
        out = ch.call("Page.captureScreenshot", {"format": "png"}, sid)
    stay(ch, sid, origin, rel)
    return base64.b64decode(out["data"])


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
    if not real.lower().endswith(check.m.PAGE_EXT):
        die("%s is not an .html page" % a.page, 2)

    check.exit_on_signals()
    os.environ.pop("DESIGN_KIT_OPEN", None)  # an export opens no desktop tab, not even for a server it starts
    throwaway = stop = tmp_out = ch = None
    try:
        root = docroot()
        if (real + os.sep).startswith(os.path.realpath(root) + os.sep):
            try:
                real, rel = check.resolve(root, real)
            except ValueError as exc:
                die(str(exc), 2)
            if not server_up(root):
                stop = root
            origin = check.start_server(root)
        else:
            with open(real, "rb") as fh:
                folder = "boards" if BOARD_META.search(fh.read(65536)) else "decks"
            rel = folder + "/" + copy_name(real) + ".html"
            throwaway = tempfile.mkdtemp(prefix="dk-export-")
            stop = throwaway
            os.makedirs(os.path.join(throwaway, folder))
            shutil.copyfile(real, os.path.join(throwaway, *rel.split("/")))
            print("dk export: %s is outside %s: exported from a throwaway copy, without the files beside it" % (a.page, root), file=sys.stderr)
            with socket.socket() as sock:  # an ephemeral port: 8124-8139 are the users' preview ports, 8123 taskmaster's
                sock.bind(("127.0.0.1", 0))
                os.environ["DESIGN_KIT_PORT"] = str(sock.getsockname()[1])
            origin = check.start_server(throwaway)
        if not origin:
            die("the preview server did not start; nothing was exported", 4)
        url = "%s/%s?static=1%s" % (origin, quote(rel), "#board=%d" % a.board if png else "")
        tab = (a.width, a.height) if png else PDF_TAB

        out_dir = os.path.dirname(os.path.abspath(a.out))
        try:
            fd, tmp_out = tempfile.mkstemp(dir=out_dir, prefix="." + os.path.basename(a.out) + ".", suffix=".part")
            os.close(fd)
        except OSError as exc:
            die("could not write %s: %s" % (a.out, exc.strerror or exc), 4)

        deadline = started + check.TOTAL_S
        try:
            ch = ExportChrome(a.browser, deadline, check.TOTAL_S)  # the deadline is the only limit of a call
        except OSError as exc:
            die("could not start %s: %s; nothing was exported" % (a.browser, exc.strerror or exc), 4)
        try:
            data = render(ch, url, rel, origin, a.kind, *tab)
        except Failed as exc:
            die("%s; nothing was exported" % exc, 4)
        except (EOFError, OSError, RuntimeError, TimeoutError) as exc:
            if time.monotonic() >= deadline:
                die("the export ran past %g s; nothing was exported" % check.TOTAL_S, 4)
            # Chrome's stderr is discarded: a browser that never answered is the one sign of a sandbox that cannot start
            if not ch.answered and os.geteuid() != 0 and os.environ.get("DESIGN_KIT_BROWSER_NO_SANDBOX") != "1":
                die(SANDBOX_LINE, 4)
            die("the browser failed: %s; nothing was exported" % exc, 4)

        try:
            mask = os.umask(0)
            os.umask(mask)
            with open(tmp_out, "wb", opener=check.m.isolate.nofollow) as fh:
                fh.write(data)
                os.fchmod(fh.fileno(), 0o666 & ~mask)  # not mkstemp's 0600: an export is meant to be shared, as the CLI's was
            os.replace(tmp_out, a.out)
        except OSError as exc:
            die("could not write %s: %s" % (a.out, exc.strerror or exc), 4)
        tmp_out = None
        return 0
    finally:
        for s in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
            signal.signal(s, signal.SIG_IGN)  # a second signal would end the cleanup half-way
        if ch:
            ch.close()
        if stop:
            subprocess.run(["bash", os.path.join(check.HERE, "preview.sh"), "--docroot", stop, "--stop"], capture_output=True)
        if throwaway:
            shutil.rmtree(throwaway, ignore_errors=True)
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
