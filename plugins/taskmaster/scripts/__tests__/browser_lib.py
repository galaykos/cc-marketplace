# browser_lib.py — what taskmaster's browser harnesses share: a Chromium found as find-browser.sh finds it, headless over its DevTools pipe (sandbox on, no network but loopback), a tab's and its sandboxed frame's own sessions, real mouse and keys, a stand-in answer for one route, serve.py in a process of its own on a free port, eq() and bad, and a check, polled every 200 ms for the whole run, that 127.0.0.1:8123 did not start listening.
# Misses: browsers outside Chromium; a child frame Chrome keeps in its parent's process (frame() finds only one with a process of its own, which a sandboxed frame gets); DevTools' mouse tells a page nothing of the pointer over its frame; a listener on 8123 up for less than one poll, and any while one already listened at the start (a NOTE line says so).
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/browser_lib.py
import base64
import contextlib
import fcntl
import json
import os
import select
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS = os.path.dirname(HERE)
SERVE_PY = os.path.join(os.path.dirname(SCRIPTS), "skills", "visual-decisions", "assets", "serve.py")
FIND = os.path.join(SCRIPTS, "find-browser.sh")
NO_NETWORK = ["--proxy-server=http://127.0.0.1:9", "--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1",
              "--webrtc-ip-handling-policy=disable_non_proxied_udp", "--force-webrtc-ip-handling-policy=disable_non_proxied_udp"]
MODS = {"Alt": 1, "Control": 2, "Meta": 4, "Shift": 8}
KEYS = {"Tab": 9, "Enter": 13, "Escape": 27, " ": 32, "ArrowLeft": 37, "ArrowUp": 38, "ArrowRight": 39, "ArrowDown": 40}
SETTLE = """(async () => { if (document.fonts) await document.fonts.ready;
  await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))); return true; })()"""
CENTRE = "(() => { const e = document.querySelector(%s); if (!e) return null; const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; })()"
WAIT_S = float(os.environ.get("BROWSER_TEST_WAIT_S") or 30)  # the most any wait lasts: one whose event comes returns at once
TRY = "const t = (f) => { try { f(); return 'ok'; } catch (e) { return e instanceof DOMException ? e.name : String(e); } };"
bad = []


def eq(name, fn, want):
    """Prints ok, or FAIL and what came instead, for what fn is or returns; a FAIL's name goes to bad."""
    try:
        got = fn() if callable(fn) else fn
    except Exception as exc:
        got = repr(exc)
    print("ok: " + name if got == want else "FAIL: %s: got %.900s, want %.400s" % (name, json.dumps(got, default=sorted), json.dumps(want, default=sorted)), flush=True)
    if got != want:
        bad.append(name)


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def listening(port, host="127.0.0.1"):
    try:
        socket.create_connection((host, port), 0.5).close()
        return True
    except OSError:
        return False


@contextlib.contextmanager
def no_8123(port=8123):
    """Fails the run when 127.0.0.1:port (8123: the preview's default, maybe the owner's live server) listens at any 200 ms poll of the block; blind, with a NOTE, when it already listens at entry."""
    if listening(port):
        print("NOTE: 127.0.0.1:%d already listens, so this run cannot tell whether it started a server there" % port, flush=True)
        yield
        return
    heard, done = [], threading.Event()

    def poll():
        while not done.wait(0.2):
            if listening(port):
                heard.append(port)
                return
    watcher = threading.Thread(target=poll, daemon=True)
    watcher.start()
    try:
        yield
    finally:
        done.set()
        watcher.join()
        if heard or listening(port):
            print("FAIL: port %d started listening during the run" % port, flush=True)
            bad.append("port %d started listening during the run" % port)


def own_address():
    """This machine's address on its default route (a UDP connect sends nothing), or None when it has none but loopback."""
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(("203.0.113.1", 9))
        address = probe.getsockname()[0]
    except OSError:
        return None
    finally:
        probe.close()
    return None if address.startswith("127.") else address


class Server:
    """serve.py on root at its own port, in a process of its own: what it signed dies with it."""

    def __init__(self, root, port=0, serve=SERVE_PY):
        self.port = port or free_port()
        if self.port == 8123:
            raise ValueError("port 8123 is the preview's default, maybe the owner's live server")
        self.root, self.serve, self.proc = root, serve, None
        self.url = "http://127.0.0.1:%d" % self.port

    def start(self, *args, env=None):
        """Until it listens, for at most WAIT_S; stderr goes to serve-<port>.log in the temp folder."""
        environ = dict(os.environ, PREVIEW_PORT=str(self.port), PREVIEW_IDLE_MINUTES="0")
        environ.update(env or {})
        with open(os.path.join(tempfile.gettempdir(), "serve-%d.log" % self.port), "ab") as log:
            self.proc = subprocess.Popen([sys.executable, self.serve, "--docroot", self.root, "--port", str(self.port), *args],
                                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=log, env=environ)
        until = time.monotonic() + WAIT_S
        while time.monotonic() < until and self.proc.poll() is None:
            if listening(self.port):
                return self
            time.sleep(0.05)
        self.stop()
        raise OSError("serve.py did not start on port %d" % self.port)

    def stop(self):
        if self.proc:
            self.proc.kill()
            self.proc.wait()
            self.proc = None


def find_browser():
    found = subprocess.run(["bash", "-c", '. "$1"; find_browser', "bash", FIND], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, universal_newlines=True)
    return found.stdout.strip() if found.returncode == 0 else ""


class Chrome:
    """One headless Chromium on --remote-debugging-pipe: NUL-terminated JSON on fds 3 (to it) and 4 (from it)."""

    def __init__(self, exe, deadline):
        self.deadline = deadline  # absolute: no read waits past it
        self.children, self.stand_ins, self.fulfilled, self.said = {}, {}, {}, {}
        self.buf, self.seq = b"", 0
        self.profile = tempfile.mkdtemp(prefix="tm-viewer-")
        sandbox = ["--no-sandbox"] if os.geteuid() == 0 or os.environ.get("PREVIEW_BROWSER_NO_SANDBOX") == "1" else []
        to_r, self.to_w = os.pipe()
        self.from_r, from_w = os.pipe()
        # Above fd 9, so the redirects below cannot clobber one with the other.
        a, b = fcntl.fcntl(to_r, fcntl.F_DUPFD_CLOEXEC, 10), fcntl.fcntl(from_w, fcntl.F_DUPFD_CLOEXEC, 10)
        os.close(to_r)
        os.close(from_w)
        args = [exe, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run", "--no-default-browser-check",
                "--disable-background-networking", "--disable-extensions", "--disable-sync", "--no-pings", *NO_NETWORK,
                "--user-data-dir=" + self.profile, "--remote-debugging-pipe", *sandbox, "about:blank"]
        try:
            self.proc = subprocess.Popen(["bash", "-c", 'exec "$@" 3<&%d 4>&%d %d<&- %d>&-' % (a, b, a, b), "bash"] + args,
                                         pass_fds=(a, b), stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                         stderr=subprocess.DEVNULL, start_new_session=True)
        except OSError:
            for fd in (self.to_w, self.from_r):
                os.close(fd)
            shutil.rmtree(self.profile, ignore_errors=True)
            raise
        finally:
            os.close(a)
            os.close(b)

    def read(self, until):
        """The next message; TimeoutError past until or the run's deadline, EOFError once the browser is gone."""
        until = min(until, self.deadline)
        while b"\0" not in self.buf:
            left = until - time.monotonic()
            if left <= 0 or not select.select([self.from_r], [], [], left)[0]:
                raise TimeoutError("the run's time ran out" if time.monotonic() >= self.deadline else "no answer from the browser in time")
            chunk = os.read(self.from_r, 1 << 20)
            if not chunk:
                raise EOFError("the browser exited")
            self.buf += chunk
        raw, _, self.buf = self.buf.partition(b"\0")
        return json.loads(raw)

    def send(self, method, params=None, session=None):
        self.seq += 1
        msg = {"id": self.seq, "method": method, "params": params or {}}
        if session:
            msg["sessionId"] = session
        data = json.dumps(msg).encode("utf-8") + b"\0"
        while data:
            data = data[os.write(self.to_w, data):]
        return self.seq

    def call(self, method, params=None, session=None, seconds=WAIT_S):
        """The result of one command; RuntimeError on an error answer. Every event read meanwhile goes to keep()."""
        want = self.send(method, params, session)
        until = time.monotonic() + seconds
        while True:
            got = self.read(until)
            if got.get("id") == want:
                if "error" in got:
                    raise RuntimeError("%s: %s" % (method, got["error"].get("message", got["error"])))
                return got.get("result", {})
            if "method" in got:
                self.keep(got)

    def keep(self, e):
        name, p, sid = e["method"], e.get("params") or {}, e.get("sessionId")
        if name == "Target.attachedToTarget" and p["targetInfo"]["type"] == "iframe":
            self.children.setdefault(sid, []).append(p["sessionId"])
            self.send("Runtime.enable", None, p["sessionId"])  # its console, for said
        elif name == "Runtime.exceptionThrown" or name == "Runtime.consoleAPICalled" and p.get("type") in ("error", "assert"):
            details = p.get("exceptionDetails") or {}
            words = [(details.get("exception") or {}).get("description") or details.get("text")] if details else [a.get("value") or a.get("description") for a in p.get("args", [])]
            self.said[sid] = (self.said.get(sid, []) + [" ".join(str(w) for w in words)[:200]])[-5:]
        elif name == "Target.detachedFromTarget" and p.get("sessionId") in self.children.get(sid, []):
            self.children[sid].remove(p["sessionId"])
        elif name == "Page.javascriptDialogOpening":
            # alert(), confirm() and prompt() block the page until answered: accept, as a user clicking OK would
            self.send("Page.handleJavaScriptDialog", {"accept": True}, sid)
        elif name == "Fetch.requestPaused":
            stand, request = self.stand_ins.get(sid), p.get("request") or {}
            if stand and stand["method"] == request.get("method"):
                body = base64.b64encode(json.dumps(stand["body"]).encode("utf-8")).decode("ascii")
                self.send("Fetch.fulfillRequest", {"requestId": p["requestId"], "responseCode": stand["status"],
                                                   "responseHeaders": [{"name": "Content-Type", "value": "application/json"}], "body": body}, sid)
                self.fulfilled.setdefault(sid, []).append(request)
            else:
                self.send("Fetch.continueRequest", {"requestId": p["requestId"]}, sid)

    def close(self):
        try:
            self.call("Browser.close", seconds=3)
        except Exception:  # gone already, or past its deadline: the kill below ends it
            pass
        try:
            self.proc.wait(5)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(self.proc.pid, signal.SIGKILL)
            except OSError:
                pass
            self.proc.wait()
        for fd in (self.to_w, self.from_r):
            try:
                os.close(fd)
            except OSError:
                pass
        shutil.rmtree(self.profile, ignore_errors=True)


class Document:
    """One document: the tab's, or a frame's."""

    def __init__(self, chrome, sid):
        self.chrome, self.sid = chrome, sid

    def evaluate(self, expression, seconds=WAIT_S):
        """The value of expression (a promise is awaited); RuntimeError with the page's own words when it throws."""
        r = self.chrome.call("Runtime.evaluate", {"expression": expression, "awaitPromise": True, "returnByValue": True}, self.sid, seconds)
        if r.get("exceptionDetails"):
            details = r["exceptionDetails"]
            raise RuntimeError((details.get("exception") or {}).get("description") or details.get("text", "exception"))
        return r.get("result", {}).get("value")

    def state(self):
        """Where the document stands, for a wait that ran out: its address, its readyState and its last console errors."""
        try:
            at = "%s %s" % tuple(self.evaluate("[location.href, document.readyState]", 2))
        except Exception as exc:
            at = repr(exc)
        return "%s; console errors: %s" % (at, self.chrome.said.get(self.sid) or "none")

    def wait(self, expression, seconds=0, within=None):
        """expression's first truthy value, polled every 30 ms; TimeoutError, with what it waited for and the document's state, when it is still false after WAIT_S, or seconds where that is longer; within, where the time is the claim, is exact."""
        seconds = max(seconds, WAIT_S) if within is None else within
        until, threw = time.monotonic() + seconds, ""
        while True:
            try:
                got = self.evaluate(expression)
            except RuntimeError as exc:  # the document is being replaced
                got, threw = None, "; it last threw %s" % exc
            if got:
                return got
            if time.monotonic() >= until:
                raise TimeoutError("still false after %s s: %s; at %s%s" % (seconds, expression, self.state(), threw))
            time.sleep(0.03)

    def at(self, selector):
        """(x, y), the centre of the first element selector matches, in this document's viewport; LookupError when none does."""
        got = self.evaluate(CENTRE % json.dumps(selector))
        if not got:
            raise LookupError("nothing matches %s" % selector)
        return tuple(got)


class Frame(Document):
    """A child frame with a process of its own."""

    def __init__(self, tab, sid):
        super().__init__(tab.chrome, sid)
        self.tab = tab

    def at(self, selector):
        """(x, y), the centre of an element of the frame, in the tab's viewport, where click() and hover() take it."""
        left, top = self.tab.evaluate("(() => { const r = document.getElementById('tm-frame').getBoundingClientRect(); return [r.left, r.top]; })()")
        x, y = super().at(selector)
        return left + x, top + y

    def reached(self, selector):
        """at(selector), once a hover there is heard by what selector matches and it has not moved since: for a moment after the frame painted, Chrome can still send the tab's mouse to the viewer, and a control that arrives late moves the rest."""
        self.evaluate("window.tmOver = null; addEventListener('mousemove', (e) => { window.tmOver = e.target; }, true); 1")
        until, nudge = time.monotonic() + WAIT_S, 0
        while True:
            xy, nudge = self.at(selector), 1 - nudge
            self.evaluate("window.tmOver = null; 1")
            self.tab.hover(xy[0] + nudge, xy[1])  # a pixel aside every other time: a mouse that has not moved may go unheard
            self.evaluate("new Promise((r) => setTimeout(r, 20))")
            if self.evaluate("!!window.tmOver && !!window.tmOver.closest(%s)" % json.dumps(selector)) and self.at(selector) == xy:
                return xy
            if time.monotonic() >= until:
                raise TimeoutError("the mouse never came to rest on %s in %s s; over %s, at %s" % (selector, WAIT_S, self.evaluate("window.tmOver && window.tmOver.outerHTML.slice(0, 120)"), self.state()))


class Tab(Document):
    """A tab: its own document, its frames, and the user's mouse and keys."""

    target = None

    @property
    def fulfilled(self):
        """The requests fulfill() answered, as DevTools gives them: url, method, headers, postData."""
        return self.chrome.fulfilled.setdefault(self.sid, [])

    def frame(self):
        """The newest child frame, once its document is complete and painted; TimeoutError when none came in WAIT_S."""
        until = time.monotonic() + WAIT_S
        while time.monotonic() < until:
            self.evaluate("new Promise((r) => setTimeout(r, 30))")  # lets attach and detach events in
            for sid in self.chrome.children.get(self.sid, [])[-1:]:
                frame = Frame(self, sid)
                try:
                    if frame.evaluate("document.readyState === 'complete'"):
                        frame.evaluate(SETTLE)
                        return frame
                except RuntimeError:  # replaced meanwhile
                    pass
        raise TimeoutError("no child frame with a process of its own, complete, in %s s; at %s" % (WAIT_S, self.state()))

    def hover(self, x, y):
        self.chrome.call("Input.dispatchMouseEvent", {"type": "mouseMoved", "x": x, "y": y}, self.sid)

    def click(self, x, y, mods=""):
        """Move the mouse to (x, y) and click; mods as in key(): "Control", "Alt+Shift"."""
        self.hover(x, y)
        bits = sum(MODS[m] for m in mods.split("+") if m)
        for kind in ("mousePressed", "mouseReleased"):
            self.chrome.call("Input.dispatchMouseEvent", {"type": kind, "x": x, "y": y, "button": "left", "clickCount": 1, "modifiers": bits}, self.sid)

    def key(self, name, mods=""):
        """Press and release one key where the focus is: a name in KEYS, or one letter or digit; mods "Shift", "Alt+Shift"."""
        bits = sum(MODS[m] for m in mods.split("+") if m)
        code = "Space" if name == " " else name if name in KEYS else ("Digit" if name.isdigit() else "Key") + name.upper()
        text = "\r" if name == "Enter" else name if (name == " " or name not in KEYS) and not bits & 7 else ""
        event = {"key": name, "code": code, "windowsVirtualKeyCode": KEYS.get(name) or ord(name.upper()), "modifiers": bits}
        self.chrome.call("Input.dispatchKeyEvent", dict(event, type="keyDown", text=text) if text else dict(event, type="rawKeyDown"), self.sid)
        self.chrome.call("Input.dispatchKeyEvent", dict(event, type="keyUp"), self.sid)

    def fulfill(self, pattern, status, body, method="POST"):
        """Answer this tab's requests matching pattern and method with status and body as JSON, before they reach the server."""
        self.chrome.stand_ins[self.sid] = {"method": method, "status": status, "body": body}
        self.chrome.call("Fetch.enable", {"patterns": [{"urlPattern": pattern, "requestStage": "Request"}]}, self.sid)

    def unfulfill(self):
        self.chrome.stand_ins.pop(self.sid, None)
        self.chrome.call("Fetch.disable", None, self.sid)


class Browser:
    """The browser; chrome is its DevTools pipe."""

    def __init__(self, chrome):
        self.chrome = chrome

    def page(self, url="about:blank", w=1280, h=800):
        """A new tab w by h, its child frames attached as they come, sent to url unless that is about:blank."""
        target = self.chrome.call("Target.createTarget", {"url": "about:blank"})["targetId"]
        sid = self.chrome.call("Target.attachToTarget", {"targetId": target, "flatten": True})["sessionId"]
        for method, params in (("Page.enable", None), ("Runtime.enable", None),
                               ("Emulation.setDeviceMetricsOverride", {"width": w, "height": h, "deviceScaleFactor": 1, "mobile": False}),
                               ("Target.setAutoAttach", {"autoAttach": True, "waitForDebuggerOnStart": False, "flatten": True})):
            self.chrome.call(method, params, sid)
        if url != "about:blank":
            self.chrome.call("Page.navigate", {"url": url}, sid)
        tab = Tab(self.chrome, sid)
        tab.target = target
        return tab


def visit(b, url, w=1280, h=800, source=""):
    """The one open tab, at url once it is complete: each viewer left open keeps one of the six connections Chrome gives a host. source runs before any script of each document."""
    tab = b.page("about:blank", w, h)
    for t in b.chrome.call("Target.getTargets")["targetInfos"]:
        if t["type"] == "page" and t["targetId"] != tab.target:
            try:
                b.chrome.call("Target.closeTarget", {"targetId": t["targetId"]})
            except RuntimeError:  # on its way out already
                pass
    if source:
        b.chrome.call("Page.addScriptToEvaluateOnNewDocument", {"source": source}, tab.sid)
    b.chrome.call("Page.bringToFront", None, tab.sid)
    b.chrome.call("Page.navigate", {"url": url}, tab.sid)
    tab.wait("location.href !== 'about:blank' && document.readyState === 'complete'")
    return tab


def _no_browser(why):
    if os.environ.get("PREVIEW_REQUIRE_BROWSER") == "1":
        print("FAIL: " + why, flush=True)
        sys.exit(1)
    print("SKIP: " + why, flush=True)  # skip: no browser, no case runs; PREVIEW_REQUIRE_BROWSER=1 exits 1 instead
    sys.exit(0)


@contextlib.contextmanager
def browser(seconds=120):
    """A Browser for at most that many seconds, closed at the end; where none starts, SKIP and exit 0, or FAIL and exit 1 under PREVIEW_REQUIRE_BROWSER=1."""
    exe = find_browser()
    if not exe:
        _no_browser("no Chromium-family browser here (PREVIEW_BROWSER, PATH, the macOS bundles, Playwright's cache)")
    try:
        chrome = Chrome(exe, time.monotonic() + seconds)
    except OSError as exc:
        _no_browser("the browser did not start: %s" % exc)
    try:
        try:
            chrome.call("Browser.setDownloadBehavior", {"behavior": "deny"}, seconds=max(30, WAIT_S))
        except (OSError, EOFError, RuntimeError, TimeoutError) as exc:
            _no_browser("the browser did not start: %s" % exc)
        yield Browser(chrome)
    finally:
        chrome.close()
