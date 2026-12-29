#!/usr/bin/env bash
# Drives the viewer in headless Chromium (browser_lib.py) on temp docroots that serve.py serves on free ports: the frame (sandbox as isolate.py's, size, seed, title, icon, query and hash), the frame client's stand-ins (framed, static, under an older copy), the four routes through the viewer and no other fetch, a frame no viewer answers, the /events stand-in, the bridge's shapes and pace (a request it drops answered 400, 60 reads in a second the last 10 answered 429, 50 reads then a navigation still offered), the frame client's store pace, request ids an old document's answer cannot match, the viewer's storage and its limits (another project's entries kept from the frame, a clear and its items in one message), the stream (a change of the page and of another, checked to the shell's badge, a stopped and restarted server with the look kept in the tab, a refused stream), the version picker and a page's own navigation with and without the user's activation, the two panes and the focus on Reload page, a back-forward cache pageshow, an old service worker, and the shell's number keys and Alt+Shift+P with no click (also once the viewer's window takes the focus back from its frame, a second time, or after a click in the page), the bar of a held pick, note and restore (its words, every character preview-feedback.sh escapes, a 1500-character note whole with its spaces and one past 2000 cut as serve.py cuts it in a box that scrolls with Send in view, every space but U+0020 escaped, a note's count with scroll to read all and its box a named group in the Tab order while it overflows, an empty live line taking no room, a look name, pass and letter at serve.py's bounds drawn as stored, the status region saying the held line, an offer, Sent, Discarded, Not sent and a stopped server, the focus a redraw took put back on Send again, and on Discard once a pick the page swaps in takes Send again away or lands under Send pick, or one that waited behind a keyboard Send takes the bar, the old pick's Not sent line gone with it, Send storing one row under the viewer's page with its project and cid, also with no AbortSignal.timeout, a pick held 15 s with no press stored nowhere, the focus left in the frame as the bar shows and changes, Discard and a newer request, the server's refusals, Not sent and Send again with the same cid, buttons off while sending, a request it cannot read, an aborted fetch) and, on a LAN viewer, its refusal, the 600 ms in which Send pick, Discard and Open do nothing after each trigger (the bar appearing or changing, a resize, the tab coming back, the window's focus, fullscreen's end) and act after it, a held pick dropped when its frame is rebuilt, holds a new document, goes to one without the frame client (a Send pressed right after storing nothing) or another project answers, a second drop after a new pick said in the status region, a pick asked after a pong heard past 500 ms (a page busy after its load, the viewer's 500 ms run out first) held and sent, a read made before that pong answered 503, a post on its way across such a pong answered 200, a second pong to one ping ignored, Dismiss clearing a line alone, one already on its way (Sent said as it closes), a pick a self-reloading page asks for before its load kept, also behind a post on its way, storage-full lines every 50 ms leaving an offer's Open to act, a repeated one the status region on the waiting pick, and a server of a higher version reloading the tab, also after a pick on its way there is stored once, and the shell's keys after a keyboard Send, the framed shell's waiting lines under Pick and Send note with no time limit, its Restore after a Discard and after a refusal, and its check badge, and, at this machine's own address over plain HTTP, a framed page opened as its own window.
# Misses: a hostile page's whole attack (attack.test.sh); Firefox and Safari; what a screen reader says; the tab's drawn icon (its link element is read); a real back-forward cache return (the pageshow is dispatched); a load of the frame's document while its post is on its way (dispatched too); a server of another version that is not this serve.py with its version line changed; the order of a frame's messages and its load event, which the self-reload cases assert and do not set; a real 403 or 500 from serve.py (DevTools stands in for both); a window that really loses the focus (document.hasFocus is faked); Chrome's own hand-back of the focus under load (the viewer's window.focus() stands in).
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/viewer.test.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
skip() { echo "SKIP: $1"; [ "${PREVIEW_REQUIRE_BROWSER:-}" = 1 ] && exit 1; exit 0; }
command -v python3 >/dev/null 2>&1 || skip "python3 not found"  # skip: nothing here runs without python3; PREVIEW_REQUIRE_BROWSER=1 exits 1 instead
T="$(mktemp -d)"
cleanup() { rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$T/tmp" "$T/docroot"
bash "$here/shell-controls.test.sh" --emit "$T/docroot" >/dev/null 2>"$T/emit.err" || { echo "FAIL fixture pages: shell-controls.test.sh --emit built none: $(tail -n 1 "$T/emit.err")"; exit 1; }
mkdir -p "$T/other-root"
PREVIEW_PORT="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')"
export PREVIEW_PORT TMPDIR="$T/tmp" PYTHONDONTWRITEBYTECODE=1 PREVIEW_IDLE_MINUTES=0
python3 - "$here" "$T/docroot" <<'PY'
import fcntl
import importlib.util
import json
import os
import re
import shutil
import socket
import sys
import tempfile
import threading
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.request import ProxyHandler, build_opener

here, ROOT = sys.argv[1], sys.argv[2]
ROOT2 = os.path.join(os.path.dirname(ROOT), "other-root")
sys.path.insert(0, here)
import browser_lib  # noqa: E402
from browser_lib import Server, bad, eq, visit  # noqa: E402

ASSETS = os.path.join(os.path.dirname(os.path.dirname(here)), "skills", "visual-decisions", "assets")
_isolate = importlib.util.spec_from_file_location("isolate", os.path.join(ASSETS, "isolate.py"))
isolate = importlib.util.module_from_spec(_isolate)
_isolate.loader.exec_module(isolate)


def put(name, text, root=ROOT):
    with open(os.path.join(root, name), "w", encoding="utf-8") as handle:
        handle.write(text)


FRAME = open(os.path.join(ASSETS, "frame.js"), encoding="utf-8").read()
ICON = "data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%2F%3E"
FULL = "Storage is full; this page's saved choices are not kept"
PAGE = "<!doctype html><html><head><title>%s</title>%s<script>window.first = [innerWidth, innerHeight, window.name.length > 2]</script></head><body><h1>plain</h1></body></html>"
put("plain.html", PAGE % ("Plain page", ""))
put("plain.html", PAGE % ("Plain page", ""), ROOT2)
put("writes.html", PAGE % ("Writes", ""), ROOT2)
put("other.html", PAGE % ("Other page", ""))
put("iconed.html", PAGE % ("Iconed page", '<link rel="shortcut icon" href="%s">' % ICON))
put("linked.html", PAGE % ("Linked page", '<link rel="icon" href="/x.png">'))
older = FRAME.replace("if (window.__tmFrame) return;", "if (window.__tmFrame) return; window.olderRan = true;", 1)
put("twice.html", PAGE % ("Twice page", "<script data-taskmaster-frame>" + older + "</script>"))
put("writes.html", PAGE % ("Writes", ""))
put("current.html", PAGE % ("Current", ""))
BUSY = "{ const t = performance.now(); while (performance.now() - t < %d); }"
# 200 ms of parsing, so the viewer hears its ready before its load; then 800 ms from a timer, not the load listener, so the viewer's load and ping come first, and a read at their end, which the viewer hears before the pong
put("busy.html", PAGE % ("Busy", "<script>%s</script><script>addEventListener('load', () => setTimeout(() => { %s window.gap = fetch('/_versions.json').then(async (r) => [r.status, await r.json()], (e) => e.name); }))</script>" % (BUSY % 200, BUSY % 800)))
AGAIN = ("const ask = sessionStorage.getItem('ask'); if (ask) { sessionStorage.removeItem('ask'); window.r = fetch('/_feedback', { method: 'POST',"
         " headers: { 'Content-Type': 'application/json', 'X-Preview-Feedback': '1' }, body: JSON.stringify({ kind: 'pick', variant: ask }) })"
         ".then(async (x) => [x.status, await x.json().catch(() => null)], (e) => e.name); }")
# the pick it asks for at parse time, ahead of two nested frames whose loads hold its own back while it hears the viewer, so the viewer hears the request first
put("again.html", "<!doctype html><html><head><title>Again</title><script>%s</script></head><body><iframe src=\"data:text/html,<iframe src='data:text/html,x'></iframe>\"></iframe></body></html>" % AGAIN)
put("2026-11-28-pass.html", open(os.path.join(ROOT, "layout-3.html"), encoding="utf-8").read())
put(".feedback.jsonl", json.dumps({"id": "feed0001", "ts": "2026-11-29T09:00:00Z", "page": "plain.html", "kind": "note", "variant": "A", "pass": None,
                                   "switchers": {}, "anchor": None, "text": "kept", "context": {"viewport": {"w": 1, "h": 1}, "theme": "", "scheme": None,
                                   "states": {}, "console": []}, "status": "open", "reply": "", "handed_out": False}) + "\n")
FEEDBACK = os.path.join(ROOT, ".feedback.jsonl")
FIRST_ROW = open(FEEDBACK).read()
# serve.py one version up, beside copies of its files, as preview.test.sh's plugin_copy makes one with sed
NEWER = os.path.join(os.path.dirname(ROOT), "newer")
shutil.copytree(ASSETS, NEWER, ignore=shutil.ignore_patterns("__pycache__"))
SERVED = open(os.path.join(ASSETS, "serve.py"), encoding="utf-8").read()
VERSION = int(re.search(r"^SERVER_VERSION = (\d+)$", SERVED, re.M).group(1))
put("serve.py", re.sub(r"^SERVER_VERSION = .*$", "SERVER_VERSION = %d" % (VERSION + 1), SERVED, count=1, flags=re.M), NEWER)

LAN = browser_lib.own_address()
if LAN:
    browser_lib.NO_NETWORK[:] = [flag + ", EXCLUDE " + LAN if "resolver" in flag else flag for flag in browser_lib.NO_NETWORK] + ["--proxy-bypass-list=" + LAN]

VIEWER_GOT = "performance.getEntriesByType('resource').map((e) => e.name).filter((n) => n.includes('/_checks?'))"
N_GOT = VIEWER_GOT + ".map((n) => new URL(n).searchParams.get('n'))"
LINE = "[document.getElementById('tm-live').textContent, document.getElementById('tm-bar').hidden, [...document.querySelectorAll('#tm-bar button')].map((b) => b.textContent)]"
STOPPED = "Preview server stopped. This page reloads when it is back."
NO_LIVE = "Live reload is off in this tab; reload the tab to try again."
ELSEWHERE = "Another project's preview now answers on this port."
OFFSITE = "Page stopped: it tried to open another site."
# a recorder around the viewer's own EventSource, set before viewer.js runs
HEARD = "window.heard = []; { const Real = EventSource; window.EventSource = class extends Real { constructor(...a) { super(...a); heard.push(['made', null]); for (const t of ['open', 'change', 'checked', 'error']) this.addEventListener(t, (e) => heard.push([t, e.data === undefined ? null : e.data])); } }; }"
MARK = "window.mark = document.getElementById('tm-frame'); 1"
NEW = "!!document.getElementById('tm-frame') && document.getElementById('tm-frame') !== window.mark"
TOP = "(({ hidden, textContent }) => (hidden ? '' : textContent))(document.getElementById('tm-top'))"
PANE = "(() => { const p = document.getElementById('tm-pane'); return p.hidden ? null : [p.querySelector('p').textContent, [...p.querySelectorAll('button')].map((b) => b.textContent), p.querySelector('a').hidden ? null : p.querySelector('a').getAttribute('href'), !!document.getElementById('tm-frame')]; })()"
BAR = "[document.getElementById('tm-bar').hidden, document.getElementById('tm-bar-text').textContent, [...document.querySelectorAll('#tm-bar-acts button')].map((b) => b.textContent)]"
PRESSABLE = "performance.now() > Number(document.body.dataset.consent || 0)"
WINDOW_OPEN = "document.body.dataset.consent === 'Infinity' || Number(document.body.dataset.consent) > performance.now() + 300"
LIVE = "document.getElementById('tm-live').textContent"
STATUS = "document.getElementById('tm-status').textContent"
ACTS = "[...document.querySelectorAll('#tm-bar-acts button')].map((b) => b.textContent)"
OFF = "(() => { const all = [...document.querySelectorAll('#tm-bar-acts button')]; return all.length > 0 && all.every((b) => b.disabled); })()"
GONE = "document.getElementById('tm-bar').hidden"
WAITING = "Promise.race([r, new Promise((d) => setTimeout(() => d('waiting'), 300))])"
COUNT = "[document.getElementById('tm-bar-count').textContent, ...['tabindex', 'aria-label', 'role'].map((a) => document.getElementById('tm-bar-text').getAttribute(a))]"
OTHER_DOC = "0123456789abcdef"  # a document name no frame client of this run made
# what the viewer hears from its frame, and the frame's loads, in the order it hears them and when (times), set before viewer.js runs
ORDER = ("window.order = []; window.times = []; { const heard = (t) => { order.push(t); times.push(performance.now()); };"
         " addEventListener('message', (e) => { if (e.data && ['ready', 'req', 'pong'].includes(e.data.t)) heard(e.data.t); });"
         " document.addEventListener('load', (e) => { if (e.target.id === 'tm-frame') heard('load'); }, true); }")
# ORDER, and timeout as the viewer's 500 ms wait for a load's pong runs out
TIMED = ORDER + " { const real = setTimeout; window.setTimeout = (fn, ms, ...more) => real(ms === 500 ? (...a) => { order.push('timeout'); times.push(performance.now()); fn(...a); } : fn, ms, ...more); }"
LOAD = "document.getElementById('tm-frame').dispatchEvent(new Event('load')); 1"
# counts from here on the messages of one type the viewer takes from its frame: its own listener runs first, so a count is one it has acted on
TALLY = "window.tally = 0; addEventListener('message', (e) => { if (e.data && e.data.t === %s) tally++; }); 1"
# the viewer's own writes under tm-store: refused as a full store refuses them
REFUSE = ("(() => { const real = Storage.prototype.setItem; window.realSet = real; Storage.prototype.setItem = function (k, v) {"
          " if (String(k).startsWith('tm-store:')) throw new DOMException('full', 'QuotaExceededError'); return real.call(this, k, v); }; return 1; })()")


def on_taken(t, js):
    """Page script that runs js, the message as this, as the frame client takes each message of type t: it stops the message before it acts on it."""
    return ("{ const real = Event.prototype.stopImmediatePropagation; MessageEvent.prototype.stopImmediatePropagation = function () {"
            " if (this.data && this.data.t === %s) { %s } return real.call(this); }; }" % (json.dumps(t), js))


# the frame client's next ping answered 800 ms late
LATE = on_taken("ping", "if (!window.slowed) { window.slowed = true; %s }" % (BUSY % 800)) + " 1"
put("pings.html", PAGE % ("Pings", "<script>window.pings = []; %s</script>" % on_taken("ping", "pings.push(this.data.n);")))
UNREAD = {"recorded": False, "error": "the preview bar could not read this request"}
REPLACED = {"recorded": False, "error": "Replaced by a newer request; nothing was sent"}
DISCARDED = {"recorded": False, "error": "Discarded in the preview bar; nothing was sent"}
SILENT = {"error": "the page was not answering; try again"}


def framed(tab):
    tab.wait("!!document.getElementById('tm-frame')")
    return tab.frame()


# a shell page's three asks are settled: each can bring header controls that move what is below; true of a page that is no shell
ANSWERED = "!document.getElementById('vd-header') || ['versions', 'feedback', 'checks'].every((n) => (document.body.dataset.vdAnswered || '').split(' ').includes(n))"


def reached(tab, f, selector):
    """Frame.reached of selector, once what the page asks for as it loads can move nothing more."""
    f.wait(ANSWERED)
    return f.reached(selector)


def project(tab):
    return tab.evaluate("fetch('/_page?page=plain.html').then((r) => r.json()).then((j) => j.project)")


def doc_of(tab, frame):
    """The name the frame client gave its document, read off a request it sends."""
    tab.evaluate("window.docs = []; addEventListener('message', (e) => { if (e.data && e.data.t === 'req') docs.push(e.data.doc); }); 1")
    frame.evaluate("fetch('/_versions.json').then((r) => r.status)")
    return tab.evaluate("docs[0]")


def viewer(b, rest=""):
    """A fresh viewer of plain.html and its frame."""
    tab = visit(b, server.url + "/plain.html" + rest)
    return tab, framed(tab)


def settled(doc, count, least):
    """count's value once it is at least least and has held for 300 ms; its value then, or after WAIT_S when it never got there."""
    try:
        doc.wait("%s >= %d" % (count, least))
    except TimeoutError:
        return doc.evaluate(count)
    while True:
        was = doc.evaluate(count)
        time.sleep(0.3)
        now = doc.evaluate(count)
        if now == was:
            return now


def restarted(b, url, source=""):
    """A viewer on a server with no stream held: serve.py keeps a closed tab's for up to 30 s, and 8 at most."""
    server.stop()
    server.start()
    return visit(b, url, source=source)


def bump(name):
    """A new mtime for a docroot file, as a pass written over it gives: the watcher broadcasts its change."""
    path = os.path.join(ROOT, name)
    st = os.stat(path)
    os.utime(path, ns=(st.st_atime_ns, st.st_mtime_ns + 1000000000))


def rewrite(name, text):
    """name replaced whole by text, moved over it from a temp file as a pass is written."""
    put(name + ".part", text)
    os.replace(os.path.join(ROOT, name + ".part"), os.path.join(ROOT, name))


def next_pass(name):
    """name-next.html moved over name.html whole, as shell-controls.test.sh's next_pass does."""
    with open(os.path.join(ROOT, name.replace(".html", "-next.html")), encoding="utf-8") as handle:
        rewrite(name, handle.read())


def hit(tab, selector, how):
    """A click on selector, or the key how on it once it has the focus."""
    if how == "click":
        tab.click(*tab.at(selector))
    else:
        tab.evaluate("document.querySelector(%s).focus(); 1" % json.dumps(selector))
        tab.key(how)


def press(tab, selector, how="click"):
    tab.wait(PRESSABLE)
    tab.evaluate(browser_lib.SETTLE)  # Chrome routes a click by the last frame it drew, so one on a bar just drawn reaches the frame under it
    hit(tab, selector, how)


def early(tab, selector, how="click"):
    """A press while the 600 ms run: the wait fails when the trigger did not move the clock."""
    tab.evaluate(browser_lib.SETTLE)  # as in press()
    tab.wait(WINDOW_OPEN)
    hit(tab, selector, how)


def resized(b, tab, w):
    """The window w px wide, once the viewer heard of it: Chrome tells a page at its next frame."""
    tab.evaluate("window.resizing = new Promise((r) => addEventListener('resize', r, { once: true })); 1")
    b.chrome.call("Emulation.setDeviceMetricsOverride", {"width": w, "height": 800, "deviceScaleFactor": 1, "mobile": False}, tab.sid)
    tab.evaluate("resizing.then(() => 1)")


def unseen(b, tab):
    tab.evaluate("document.hasFocus = () => true; 1")  # so the tab's own change alone counts
    other = b.page("about:blank")
    b.chrome.call("Page.bringToFront", {}, tab.sid)
    b.chrome.call("Page.close", {}, other.sid)
    tab.wait("!document.hidden")
    tab.evaluate("delete document.hasFocus; 1")


def elsewhere(tab):
    # the poll's Infinity lasts a frame or less, too short to poll for, so it is heard as it is set
    tab.evaluate("new Promise((r) => { new MutationObserver((_, o) => { if (document.body.dataset.consent === 'Infinity') { o.disconnect(); r(1); } })"
                 ".observe(document.body, { attributeFilter: ['data-consent'] }); document.hasFocus = () => false; })")
    tab.evaluate("new Promise((r) => setTimeout(r, 300)).then(() => { delete document.hasFocus; return 1; })")


def fullscreen(b, tab):
    b.chrome.call("Runtime.evaluate", {"expression": "document.documentElement.requestFullscreen()", "awaitPromise": True, "userGesture": True}, tab.sid)
    tab.wait("!!document.fullscreenElement")
    tab.evaluate("new Promise((r) => { document.addEventListener('fullscreenchange', r, { once: true }); document.exitFullscreen(); }).then(() => 1)")


def client_text(b):
    eq("frame.js holds no </script, <script or <!-- (it is inlined in a script element)", re.search(r"</script|<script|<!--", FRAME, re.I) is None, True)


def frames(b):
    tab, _ = viewer(b)
    eq("the viewer frames its page in one iframe that fills the window, sandboxed with isolate.py's SANDBOX and titled as the page (spec 2, 3, 4, 16; review fix M6)",
       lambda: tab.evaluate(r"""(() => { const f = document.getElementById('tm-frame'), r = f.getBoundingClientRect();
         return [document.querySelectorAll('iframe').length, f.getAttribute('sandbox'), f.getAttribute('allow'),
           JSON.stringify([r.left, r.top, r.width, r.height]) === JSON.stringify([0, 0, innerWidth, innerHeight]), document.title, f.title,
           /^\/_c\/[\w-]{22}\.[\w-]+\/plain\.html$/.test(new URL(f.src).pathname), document.getElementById('tm-bar').hidden]; })()"""),
       [1, isolate.SANDBOX, "clipboard-write", True, "Plain page", "Plain page", True, True])


def sizes(b):
    seen = []
    for _ in range(10):
        tab, frame = viewer(b)
        seen.append(frame.evaluate("first") == tab.evaluate("[innerWidth, innerHeight, true]"))
    eq("a page's first script sees the window's size and its seed, on 10 loads in a row (spec 32, criterion 15, I4)", seen, [True] * 10)


def icons(b):
    got = []
    for name in ("iconed.html", "plain.html", "linked.html"):
        tab = visit(b, server.url + "/" + name)
        framed(tab)
        got.append(tab.evaluate("document.querySelector('link[rel~=icon]')?.getAttribute('href') ?? null"))
    eq("the viewer's tab icon is the page's data-URL icon, and none for a page without one or with another kind (spec 33)", got, [ICON, None, None])


def query_and_hash(b):
    _, frame = viewer(b, "?a=1&key=zz&static=0&b=2#x9")
    eq("the viewer's query, without key and static, and its hash reach the frame (spec 17)", lambda: frame.evaluate("[location.search, location.hash]"), ["?a=1&b=2", "#x9"])


def stand_ins(b):
    tab, frame = viewer(b)
    # the over-long key goes into an empty sessionStorage, so only its length can refuse it
    eq("the stand-ins cut the frame's own /_c/<seg> from keys and hold 256 KB each, a key over 256 characters refused (spec 7, 8)",
       lambda: frame.evaluate(r"""(() => { %s
         const got = [window.__tmFrame.framed, Object.isFrozen(window.__tmFrame),
           (localStorage.clear(), localStorage.setItem('vd-look\n' + location.pathname + '\nPlain page', '1'), localStorage.key(0))];
         const cost = got[2].length + 1;
         return got.concat([t(() => localStorage.setItem('a', 'x'.repeat(262143 - cost))), t(() => localStorage.setItem('b', '')),
           t(() => sessionStorage.setItem('a', 'y'.repeat(262143))), (sessionStorage.removeItem('a'), t(() => sessionStorage.setItem('k'.repeat(257), '')))]); })()""" % browser_lib.TRY),
       [True, True, "vd-look\n/plain.html\nPlain page", "ok", "QuotaExceededError", "ok", "QuotaExceededError"])
    frame.evaluate("localStorage.clear(); sessionStorage.clear(); 1")
    tab.wait("!Object.keys(localStorage).some((k) => k.startsWith(%s))" % json.dumps("tm-store:%s:plain.html:" % project(tab)))


def mirrored(b):
    tab, frame = viewer(b)
    P = project(tab)
    tab.evaluate("window.stores = []; addEventListener('message', (e) => { if (e.data && e.data.t === 'store') stores.push(e.data); }); 1")
    frame.evaluate("for (let i = 0; i < 30; i++) localStorage.setItem('n', String(i)); sessionStorage.setItem('s', 'on'); 1")
    count = settled(tab, "stores.length", 2)
    eq("framed writes reach the viewer's own storage under tm-store and tm-sess, the latest value per key, one message per store per 100 ms (spec 7, 15, I4)",
       lambda: tab.evaluate("[localStorage.getItem(%s), sessionStorage.getItem(%s), stores.filter((m) => m.area === 'local').length]"
                            % (json.dumps("tm-store:%s:plain.html:n" % P), json.dumps("tm-sess:%s:plain.html:s" % P))), ["29", "on", 1])
    frame.evaluate("localStorage.clear(); 1")
    eq("clear() is one message and empties the page's local entries in the viewer (spec 8)",
       lambda: (tab.wait("stores.length > %d" % count), tab.evaluate("[stores.slice(%d).filter((m) => m.area === 'local')[0], Object.keys(localStorage).some((k) => k.startsWith(%s))]"
                                                                 % (count, json.dumps("tm-store:%s:plain.html:" % P))))[1],
       [{"tm": 1, "t": "store", "area": "local", "clear": True, "items": []}, False])


def store_batch(b):
    tab, frame = viewer(b)
    pre = "tm-store:%s:plain.html:" % project(tab)
    frame.evaluate("localStorage.setItem('old', '1'); 1")
    tab.wait("localStorage.getItem(%s)" % json.dumps(pre + "old"))
    time.sleep(1.1)  # the pace window
    # 19 of the second's 20 store messages spent first, so a clear sent apart from its items loses them
    frame.evaluate("for (let i = 0; i < 19; i++) parent.postMessage({ tm: 1, t: 'store', area: 'session', items: [['pad', String(i)]] }, '*');"
                   " localStorage.clear(); for (let i = 0; i < 300; i++) localStorage.setItem('k' + i, '1'); 1")
    keys = "Object.keys(localStorage).filter((k) => k.startsWith(%s)).map((k) => k.slice(%d))" % (json.dumps(pre), len(pre))
    eq("clear() then 300 setItem in one tick keep exactly those 300 keys in the viewer's store (spec 8, 15; I4)",
       lambda: (settled(tab, keys + ".length", 300), sorted(tab.evaluate(keys)))[1], sorted("k%d" % i for i in range(300)))


def seeded(b):
    tab, _ = viewer(b)
    P = project(tab)
    Q = ("1" if P[0] == "0" else "0") + P[1:]  # another project
    tab.evaluate("localStorage.setItem(%s, 'v'); sessionStorage.setItem(%s, 'w'); localStorage.setItem(%s, 'no'); localStorage.setItem(%s, 'theirs'); sessionStorage.setItem(%s, 'theirs');"
                 " setTimeout(() => location.reload()); 1"
                 % tuple(json.dumps(k % p) for k, p in (("tm-store:%s:plain.html:k", P), ("tm-sess:%s:plain.html:s", P), ("tm-store:%s:other.html:o", P),
                                                         ("tm-store:%s:plain.html:p", Q), ("tm-sess:%s:plain.html:q", Q))))
    tab.wait("performance.getEntriesByType('navigation')[0].type === 'reload' && !!document.getElementById('tm-frame')")
    eq("a framed page's storage starts from the viewer's entries of its own page and project alone (spec 7, 15, I4)",
       lambda: tab.frame().evaluate("[localStorage.getItem('k'), sessionStorage.getItem('s'), localStorage.getItem('o'), localStorage.getItem('p'), sessionStorage.getItem('q')]"),
       ["v", "w", None, None, None])


def static(b):
    tab = visit(b, server.url + "/plain.html?static=1")

    def seen():
        got = tab.evaluate(r"[/^\/_c\/[\w-]{22}\.[\w-]+\.s\/plain\.html$/.test(location.pathname), location.search, window.__tmFrame.framed, localStorage.length, (localStorage.setItem('m', '1'), localStorage.length)]")
        tab.evaluate("setTimeout(() => location.reload()); 1")
        tab.wait("performance.getEntriesByType('navigation')[0].type === 'reload' && document.readyState === 'complete'")
        return got + [tab.evaluate("localStorage.length"), tab.evaluate("fetch('/_checks?page=plain.html').then(() => 'answered', (e) => e.name)")]
    eq("a static page's stand-ins start empty, live in memory and have no route proxy (spec 7, 8; criterion 4)", seen, [True, "?static=1", False, 0, 1, 0, "TypeError"])


def older_copy(b):
    tab = visit(b, server.url + "/twice.html")
    frame = framed(tab)
    P = tab.evaluate("fetch('/_page?page=twice.html').then((r) => r.json()).then((j) => j.project)")

    def seen():
        got = frame.evaluate("[window.__tmFrame.framed, typeof window.olderRan]")
        frame.evaluate("localStorage.setItem('x', '1'); 1")
        return [got, tab.wait("localStorage.getItem(%s)" % json.dumps("tm-store:%s:twice.html:x" % P))]
    eq("a page holding an older copy runs the injected client first and the older copy stops (spec 7; criterion 6)", seen, [[True, "undefined"], "1"])


def routes(b):
    tab, frame = viewer(b)
    shown = "(r) => r.json().then((j) => [r.status, (r.headers.get('content-type') || '').split(';')[0], j])"

    def seen():
        theirs = frame.evaluate("fetch('/_checks?page=nope.html&n=1').then(%s)" % shown)
        read = [n for n in tab.evaluate(VIEWER_GOT) if n.endswith("/_checks?page=plain.html&n=1")]
        own = tab.evaluate("fetch('/_checks?page=plain.html&n=1').then(%s)" % shown)
        rows = frame.evaluate("fetch('/_feedback?page=x').then((r) => r.json()).then((j) => j.rows.map((r) => r.id))")
        versions = frame.evaluate("fetch(location.origin + '/_versions.json').then((r) => r.json())") == tab.evaluate("fetch('/_versions.json').then((r) => r.json())")
        return [theirs == own, len(read), rows, versions]
    eq("the four routes reach the server through the viewer, under the viewer's page (spec 8, 10, I6)", seen, [True, 1, ["feed0001"], True])
    eq("a wrong method answers 405 (spec 10)",
       lambda: frame.evaluate("Promise.all([fetch('/_restore'), fetch('/_checks', { method: 'POST', body: '{}' })].map((p) => p.then((r) => r.json().then((j) => [r.status, j]))))"),
       [[405, {"error": "method not allowed"}]] * 2)
    eq("every other fetch is blocked (spec 8; criterion 3)",
       lambda: frame.evaluate("Promise.all(['/other.html', 'http://localhost:%d/_checks?page=plain.html', 'https://example.com/'].map((u) => fetch(u).then(() => 'answered', (e) => e.name)))" % server.port),
       ["TypeError"] * 3)


def unanswered(b):
    tab, mine = viewer(b)
    doc = doc_of(tab, mine)  # the viewer's own frame's, so the source alone can refuse the other frame's request
    tab.evaluate("fetch('/_page?page=plain.html', { cache: 'no-store' }).then((r) => r.json()).then((j) => { const f = document.createElement('iframe');"
                 " f.setAttribute('sandbox', document.getElementById('tm-frame').getAttribute('sandbox')); f.src = j.src; document.body.append(f); return 1; })")
    lone = tab.frame()
    lone.evaluate("parent.postMessage({ tm: 1, t: 'req', id: 7, method: 'GET', path: '/_checks', query: 'n=lone', body: null, doc: %s }, '*'); 1" % json.dumps(doc))

    def seen():
        rejected = lone.evaluate("(() => { const t0 = performance.now(); return fetch('/_checks?page=plain.html').then(() => 'answered', (e) => {"
                                 " const ms = performance.now() - t0; return ms >= 1900 && ms <= 3000 ? e.name : e.name + ' after ' + Math.round(ms) + ' ms'; }); })()")
        return [rejected, tab.evaluate("%s.includes('lone')" % N_GOT)]
    # the viewer's hello goes to its own frame alone, so only a req posted straight from the other one shows its source check
    eq("a request in a frame no viewer answers rejects with TypeError after 2 s (spec 8, 9)", seen, ["TypeError", False])


def events_stand_in(b):
    tab, frame = viewer(b)
    frame.evaluate("window.heard = []; window.es = new EventSource('/events'); for (const t of ['open', 'change', 'message', 'error', 'checked']) es.addEventListener(t, (e) =>"
                   " heard.push([t, es.readyState, e.data === undefined ? null : e.data])); window.other = new EventSource('/elsewhere'); 1")
    tab.evaluate("(() => { const w = document.getElementById('tm-frame').contentWindow; for (const m of [{ tm: 1, t: 'events', open: true }, { tm: 1, t: 'change' }, { tm: 1, t: 'checked' }])"
                 " w.postMessage(m, '*'); return 1; })()")
    settled(frame, "heard.length", 2)
    seg = frame.evaluate("location.pathname.split('/')[2]")
    eq("the /events stand-in opens and fires checked with the shell's page key when its viewer says so, and never change, message or error (spec 8)",
       lambda: frame.evaluate("[heard, es.constructor.name, other.constructor.name]"), [[["open", 1, None], ["checked", 1, "_c/%s/plain.html" % seg]], "Source", "EventSource"])


IDS = "window.ids = []; window.readies = 0; addEventListener('message', (e) => { if (e.data && e.data.t === 'req') ids.push(e.data.id); if (e.data && e.data.t === 'ready') readies++; }); 1"


def forged_res(b):
    tab, frame = viewer(b)
    tab.evaluate(IDS)
    asks(frame, "/_feedback", pick("A"))
    shown(tab)
    forged = "postMessage({ tm: 1, t: 'res', id: %d, status: 200, body: { forged: true } }, '*'); 1" % tab.evaluate("ids[0]")
    eq("the frame client takes res from its parent alone (spec 9)", lambda: (frame.evaluate(forged), frame.evaluate(WAITING))[1], "waiting")


def stale_res(b):
    tab, frame = viewer(b)
    # the ready goes out in a microtask after the fetch's, so the viewer gets the req first
    frame.evaluate("window.late = 'waiting'; fetch('/_versions.json').then(() => { late = 'answered'; }); Promise.resolve().then(() => parent.postMessage({ tm: 1, t: 'ready', page: 'plain.html', doc: %s }, '*')); 1"
                   % json.dumps(OTHER_DOC))
    tab.wait("performance.getEntriesByType('resource').some((e) => e.name.endsWith('/_versions.json'))")  # the viewer's read has its answer
    eq("a res for a request of the document before the frame's next ready never reaches it (spec 9; review fix N1)", lambda: (time.sleep(0.3), frame.evaluate("late"))[1], "waiting")


def stale_id(b):
    tab, f = writer(b)
    tab.evaluate(IDS)
    f.evaluate("fetch('/_versions.json').then((r) => r.status)")
    old = tab.evaluate("ids[0]")
    f.evaluate("window.before = true; setTimeout(() => location.reload()); 1")
    tab.wait("readies >= 1")
    g = tab.frame()
    asks(g, "/_feedback", pick("A"))
    shown(tab)
    tab.evaluate("document.getElementById('tm-frame').contentWindow.postMessage({ tm: 1, t: 'res', id: %d, status: 200, body: { stale: true } }, '*'); 1" % old)
    eq("an answer meant for the frame's previous document never settles a request of the new one (spec 9)",
       lambda: [g.evaluate("typeof window.before"), g.evaluate(WAITING), rows()], ["undefined", "waiting", []])


def filters(b):
    tab, frame = viewer(b)
    doc = doc_of(tab, frame)
    time.sleep(1.1)  # the pace window
    # the frame client stops each answer it takes, so the page sees them only through that call
    frame.evaluate("window.answered = []; " + on_taken("res", "answered.push([this.data.id, this.data.status, this.data.body]);") + " 1")
    frame.evaluate(r"""(() => { const ask = (label, more) => Object.assign({ tm: 1, t: 'req', id: 901, method: 'GET', path: '/_checks', query: 'n=' + label, body: null, doc: %s }, more);
      for (const m of [ask('tm', { tm: 2 }), ask('type', { t: 'nope', id: 902 }), ask('id0', { id: 0 }), ask('idbig', { id: 2147483648 }), ask('put', { method: 'PUT', id: 905 }),
        ask('page', { path: '/_page', id: 906 }), ask('long', { query: 'n=long&' + 'x'.repeat(2042), id: 907 }), ask('body', { body: 'x'.repeat(8193), id: 908 }),
        ask('object', { body: {}, id: 909 }), ask('ok', { id: 900 })]) parent.postMessage(m, '*');
      return 1; })()""" % json.dumps(doc))
    eq("the viewer drops a message of another tm, type or shape (spec 9)", lambda: (settled(tab, "%s.filter((n) => n === 'ok').length" % N_GOT, 1), tab.evaluate(N_GOT))[1], ["ok"])
    refused = "answered.filter(([id]) => id !== 900)"
    eq("and answers each such request that has an id with 400, so its fetch settles (spec 9)", lambda: (settled(frame, refused + ".length", 5), frame.evaluate(refused))[1],
       [[i, 400, {"error": UNREAD["error"]}] for i in range(905, 910)])
    time.sleep(1.1)
    frame.evaluate("for (let i = 0; i < 60; i++) parent.postMessage({ tm: 1, t: 'req', id: 1000 + i, method: 'GET', path: '/_checks', query: 'n=r' + i, body: null, doc: %s }, '*'); 1" % json.dumps(doc))
    eq("the viewer takes at most 50 messages a second but store (spec 9)", lambda: settled(tab, r"%s.filter((n) => /^r\d+$/.test(n)).length" % N_GOT, 50), 50)


def paced_reads(b):
    _, frame = viewer(b)
    time.sleep(1.1)  # the pace window
    eq("60 reads in one second all settle, the last 10 with 429 (spec 9)",
       lambda: frame.evaluate("Promise.all(Array.from({ length: 60 }, (_, i) => fetch('/_checks?n=p' + i).then((r) => r.json().then((j) => [r.status, j]))))"
                              ".then((all) => [all.slice(0, 50).every(([s]) => s === 200), all.slice(50)])", 8),
       [True, [[429, {"error": "too many requests"}]] * 10])


def paced_ready(b):
    tab, f = viewer(b)
    tab.evaluate(MARK)
    time.sleep(1.1)  # the pace window
    f.evaluate("for (let i = 0; i < 50; i++) fetch('/_checks?n=q' + i); location.assign('/other.html'); 1")
    eq("50 reads then a navigation in the same second: the page the frame went to is still offered (review fix N4)",
       lambda: (tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW), tab.evaluate(BAR))[1],
       [False, "This page asked to open other.html", ["Open", "Dismiss"]])


def flush_pace(b):
    tab, f = viewer(b)
    tab.evaluate("window.stored = []; addEventListener('message', (e) => { if (e.data && e.data.t === 'store' && e.data.area === 'local') stored.push(e.timeStamp); }); 1")
    f.evaluate("window.writing = setInterval(() => localStorage.setItem('w', String(performance.now())), 5); 1")
    tab.wait("stored.length >= 15")
    f.evaluate("clearInterval(writing); 1")
    eq("under a write every 5 ms the frame client mirrors one store an area at most every 125 ms, so an unload's flush fits in the viewer's 20 a second (review fix: flush headroom)",
       lambda: tab.evaluate("(() => { const ms = (stored[stored.length - 1] - stored[0]) / (stored.length - 1); return ms >= 120 || 'every ' + Math.round(ms) + ' ms'; })()"), True)


def storing(b):
    tab, frame = viewer(b)
    pre = "tm-store:%s:plain.html:" % project(tab)
    tab.evaluate(REFUSE)
    frame.evaluate("localStorage.setItem('p', '1'); 1")
    eq("a viewer write that fails sends storefull and shows the storage line with Dismiss alone (spec 15; review fix M7)",
       lambda: (tab.wait("document.getElementById('tm-live').textContent"), tab.evaluate(LINE))[1], [FULL, False, ["Dismiss"]])
    tab.evaluate("Storage.prototype.setItem = realSet; 1")
    frame.evaluate("localStorage.setItem('q', '2'); 1")
    both = "[localStorage.getItem(%s), localStorage.getItem(%s)]" % (json.dumps(pre + "p"), json.dumps(pre + "q"))
    eq("a refused key goes again with the next store message (spec 15)", lambda: (settled(tab, "%s.filter((v) => v !== null).length" % both, 2), tab.evaluate(both))[1], ["1", "2"])

    tab, frame = viewer(b)
    frame.evaluate("parent.postMessage({ tm: 1, t: 'store', area: 'local', items: [['big', 'x'.repeat(300 * 1024)]] }, '*'); 1")
    eq("a store past 256 KB as the viewer counts is refused the same way (spec 15)",
       lambda: (tab.wait("document.getElementById('tm-live').textContent"), tab.evaluate("[Object.keys(localStorage).some((k) => k.endsWith(':big')), %s]" % LINE))[1],
       [False, [FULL, False, ["Dismiss"]]])

    tab, frame = viewer(b)
    time.sleep(1.1)  # the pace window
    frame.evaluate("for (let i = 0; i < 25; i++) parent.postMessage({ tm: 1, t: 'store', area: 'local', items: [['k' + i, '1']] }, '*'); 1")
    eq("the viewer takes at most 20 store messages a second (spec 15)",
       lambda: settled(tab, "Array.from({ length: 25 }, (_, i) => %s + i).filter((k) => localStorage.getItem(k) !== null).length" % json.dumps(pre + "k"), 20), 20)


def bounce(b):
    if not LAN:
        print("SKIP: no non-loopback IPv4 address: a framed page opened as its own window over plain HTTP is not driven", flush=True)  # skip: a machine with no network address has no plain-HTTP origin to drive; the 303 of a browser that sends Sec-Fetch-Dest is serve.test.sh's
        return
    lan = Server(ROOT)
    try:
        lan.start("--lan")
        with open(os.path.join(ROOT, ".preview.key"), encoding="utf-8") as handle:
            key = handle.read().strip()
        tab = visit(b, "http://%s:%d/plain.html?key=%s" % (LAN, lan.port, key))
        tab.wait("!!document.getElementById('tm-frame')")
        with build_opener(ProxyHandler({})).open("http://127.0.0.1:%d/_page?page=plain.html" % lan.port, timeout=5) as answer:
            src = json.loads(answer.read().decode("utf-8"))["src"]
        tab.evaluate("window.left = true; 1")
        b.chrome.call("Page.navigate", {"url": "http://%s:%d%s" % (LAN, lan.port, src)}, tab.sid)
        # the bounce comes from an opaque origin, so the SameSite=Strict key cookie stays behind and the LAN-key gate answers 403 (an accepted risk)
        eq("a framed page opened as its own window over plain HTTP goes to its page URL (spec 5; criterion 4)",
           lambda: (tab.wait("!window.left && location.pathname === '/plain.html' && document.readyState === 'complete'"),
                    tab.evaluate("[location.pathname, (document.body ? document.body.innerText : '').includes('LAN key required')]"))[1],
           ["/plain.html", True])
    finally:
        lan.stop()


def changes(b):
    tab = restarted(b, server.url + "/plain.html", HEARD)
    tab.wait("heard.some((h) => h[0] === 'open')")
    tab.evaluate("window.mark = document.getElementById('tm-frame'); window.depth = history.length; 1")
    bump("other.html")
    tab.wait("heard.some((h) => h[0] === 'change' && h[1] === 'other.html')")
    # read after a /_page round trip, the time a rebuild the change started would take
    eq("a change of another page leaves the frame alone (spec 17)",
       lambda: tab.evaluate("fetch('/_page?page=plain.html', { cache: 'no-store' }).then((r) => r.json()).then(() => document.getElementById('tm-frame') === window.mark)"), True)
    rewrite("plain.html", PAGE % ("Plain page 2", ""))
    eq("a change of the viewer's page replaces its frame with a new one and no history entry (spec 17; criterion 17)",
       lambda: (tab.wait(NEW), tab.evaluate("[history.length === window.depth, document.title, document.querySelectorAll('iframe').length]"))[1], [True, "Plain page 2", 1])
    tab.evaluate(MARK)
    rewrite("plain.html", PAGE % ("Plain page", ""))
    tab.wait(NEW)


def checked_badge(b):
    tab = restarted(b, server.url + "/layout-3.html")
    f = tab.frame()
    f.wait("!document.getElementById('vd-check-badge').hidden")
    f.evaluate("window.badge = 0; addEventListener('vd-checked', () => { badge++; }); 1")
    os.makedirs(os.path.join(ROOT, ".checks", "viewer-test"), exist_ok=True)
    with open(os.path.join(ROOT, ".checks", "viewer-test", "run.json"), "w", encoding="utf-8") as handle:
        json.dump({"page": "layout-3.html"}, handle)
    eq("a checked event for the viewer's page reaches the shell's badge (spec 8, 17; criterion 17)", lambda: f.wait("badge >= 1"), True)


# the viewer's read of /_versions.json waits for letGo()
SLOW_VERSIONS = "window.held = new Promise((r) => { window.letGo = r; }); { const real = window.fetch; window.fetch = (u, ...a) => (String(u).startsWith('/_versions.json') ? held.then(() => real(u, ...a)) : real(u, ...a)); }"


def late_controls(b):
    tab = restarted(b, server.url + "/kept.html", SLOW_VERSIONS)
    f = tab.frame()
    f.wait("!document.getElementById('vd-fb').hidden && !document.getElementById('vd-check-badge').hidden")
    now = "[(document.body.dataset.vdAnswered || '').split(' ').sort(), document.getElementById('vd-header').offsetHeight]"
    early_, height = f.evaluate(now)
    tab.evaluate("letGo(); 1")
    f.wait("!document.getElementById('vd-versions').hidden")
    eq("a shell page says in body data-vd-answered which of its asks are settled: the last one's controls still make its header taller",
       lambda: [early_, f.evaluate(now)[0], f.evaluate(now)[1] > height], [["checks", "feedback"], ["checks", "feedback", "versions"], True])
    f.evaluate("addEventListener('mousemove', () => { document.getElementById('vd-header').style.paddingTop = '90px'; }, { once: true, capture: true }); 1")
    tab.click(*reached(tab, f, '[data-vd-switcher="palette"] [data-vd-option="Berry"]'))
    eq("a press lands on a control that moved as the mouse came to it", lambda: f.wait("document.documentElement.dataset.vdPalette === 'Berry'"), True)


def kept_look(b):
    tab = restarted(b, server.url + "/kept.html", HEARD)
    f = tab.frame()
    tab.click(*reached(tab, f, '[data-vd-switcher="palette"] [data-vd-option="Berry"]'))
    f.wait("document.documentElement.dataset.vdPalette === 'Berry'")
    tab.wait("Object.keys(sessionStorage).some((k) => k.startsWith('tm-sess:') && k.includes('/kept.html') && sessionStorage.getItem(k).includes('Berry'))")
    tab.evaluate(MARK)
    next_pass("kept.html")
    eq("a shell page keeps its look across a pass written over it, in the same tab (spec 7, 17; criterion 7)",
       lambda: (tab.wait(NEW), tab.frame().evaluate("[document.documentElement.dataset.vdPalette, document.body.dataset.vdPass]"))[1], ["Berry", "2"])
    server.stop()
    eq("a stopped server is said at the window's top (spec 17; criterion 17)", lambda: tab.wait(TOP), STOPPED)
    eq("and in the status region (review fix H9)", lambda: tab.evaluate(STATUS), STOPPED)
    tab.evaluate(MARK)
    server.start()
    eq("the page comes back with its look once the server does, in the same tab (spec 7, 17; criterion 7)",
       lambda: (tab.wait("document.getElementById('tm-top').hidden && (%s)" % NEW), tab.frame().evaluate("document.documentElement.dataset.vdPalette"))[1], "Berry")
    tab.evaluate(MARK)
    bump("kept.html")
    eq("the viewer opens its stream again after a restart (spec 17; R4)",
       lambda: [tab.wait(NEW), tab.evaluate("heard.filter((h) => h[0] === 'made').length")], [True, 2])


def no_live(b):
    server.stop()
    server.start()
    held = []
    try:
        for _ in range(8):
            stream = socket.create_connection(("127.0.0.1", server.port), 5)
            held.append(stream)
            stream.sendall(b"GET /events HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n" % server.port)
            got = b""
            while b": connected" not in got:
                chunk = stream.recv(4096)
                if not chunk:
                    raise OSError("serve.py closed a held stream before it was connected")
                got += chunk
        tab = visit(b, server.url + "/plain.html", source=HEARD)
        # the 3 s pass a 1 s retry, and no press follows them
        eq("a stream refused before it ever opened shows the live-reload line once and is never retried (spec 17; R4)",
           lambda: [tab.wait(TOP), (time.sleep(3), tab.evaluate("heard.filter((h) => h[0] === 'made').length"))[1]], [NO_LIVE, 1])
    finally:
        for stream in held:
            stream.close()


def asked_away(b):
    """A viewer of plain.html whose frame went to other.html with no user activation (DevTools gives an evaluation none)."""
    tab = visit(b, server.url + "/plain.html")
    f = tab.frame()
    tab.evaluate(MARK)
    f.evaluate("location.assign('/other.html'); 1")
    return tab


def navigation(b):
    tab = restarted(b, server.url + "/layout-3.html")
    f = tab.frame()
    f.wait("!document.getElementById('vd-versions').hidden")
    tab.click(*reached(tab, f, "h1"))  # the user's activation, which a click in the frame gives the viewer: probed 2026-11-29
    f.evaluate("(() => { const s = document.getElementById('vd-ver-select'); s.value = 'layout-2.html'; s.dispatchEvent(new Event('change')); return 1; })()")
    eq("the version picker inside the frame lands the viewer on the chosen pass (spec 5, 6, 17; criterion 5)",
       lambda: [tab.wait("location.pathname === '/layout-2.html' && !!document.getElementById('tm-frame')"), tab.frame().evaluate("location.pathname.endsWith('/layout-2.html')")],
       [True, True])

    tab = asked_away(b)
    eq("a page-initiated navigation without the user's activation keeps the viewer on its page, frames it anew and offers Open (spec 17; criterion 17)",
       lambda: (tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW),
                [tab.evaluate("location.pathname"), tab.evaluate(BAR), tab.frame().evaluate("location.pathname.endsWith('/plain.html')")])[1],
       ["/plain.html", [False, "This page asked to open other.html", ["Open", "Dismiss"]], True])
    eq("and the status region says the offer (review fix N6)", lambda: tab.evaluate(STATUS), "This page asked to open other.html")
    press(tab, "#tm-bar-acts button:first-child")
    eq("Open goes to the page the frame asked for (spec 17)", lambda: tab.wait("location.pathname === '/other.html'"), True)

    tab = asked_away(b)
    tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW)
    press(tab, "#tm-bar-acts button:last-child")
    eq("Dismiss closes the offer (spec 17)", lambda: tab.wait("document.getElementById('tm-bar').hidden"), True)

    tab = visit(b, server.url + "/plain.html")
    f = tab.frame()
    tab.evaluate(MARK)
    f.evaluate("parent.postMessage({ tm: 1, t: 'ready', page: '/other.html', doc: %s }, '*'); 1" % json.dumps(OTHER_DOC))
    tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW)
    tab.frame()
    eq("Open stays at this address for a page name that starts with a slash, never another site (spec 17)",
       lambda: (press(tab, "#tm-bar-acts button:first-child"),
                tab.wait("location.host === %s && location.pathname === '/other.html'" % json.dumps("127.0.0.1:%d" % server.port)))[1], True)


def panes(b):
    tab = visit(b, server.url + "/plain.html")
    tab.frame().evaluate("location.href = 'https://example.com/'; 1")
    eq("a frame that tries to open another site is replaced by the stopped pane (spec 17; criterion 17)", lambda: tab.wait(PANE),
       [OFFSITE, ["Reload page"], "/gallery/", False])
    eq("the pane's Reload page has the focus and its sentence alone is the alert (review fix H9, M7)",
       lambda: tab.evaluate("[document.activeElement.textContent, [...document.querySelectorAll('[role=alert]')].map((e) => e.textContent)]"), ["Reload page", [OFFSITE]])

    tab = restarted(b, server.url + "/plain.html", HEARD)
    tab.wait("heard.some((h) => h[0] === 'open')")
    server.stop()
    other = Server(ROOT2, port=server.port)
    try:
        other.start()
        eq("a viewer whose port another project's server took shows the project pane (spec 17; criterion 34)", lambda: tab.wait(PANE),
           [ELSEWHERE, ["Reload page"], None, False])
    finally:
        other.stop()
        server.start()


def bfcache(b):
    tab = visit(b, server.url + "/plain.html")
    tab.frame()
    tab.evaluate(MARK)
    tab.evaluate("dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true })); 1")
    eq("a pageshow from the back-forward cache rebuilds the frame on the viewer's page (spec 17; R18)", lambda: tab.wait(NEW), True)


class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def workers(b):
    folder, port = tempfile.mkdtemp(prefix="sw-"), browser_lib.free_port()
    with open(os.path.join(folder, "reg.html"), "w", encoding="utf-8") as handle:
        handle.write("<script>navigator.serviceWorker.register('/sw.js').then(() => navigator.serviceWorker.ready).then(() => { document.title = 'registered'; })</script>")
    with open(os.path.join(folder, "sw.js"), "w", encoding="utf-8") as handle:
        handle.write("self.addEventListener('install', () => self.skipWaiting());")
    plain = ThreadingHTTPServer(("127.0.0.1", port), partial(Quiet, directory=folder))
    threading.Thread(target=plain.serve_forever, daemon=True).start()
    try:
        visit(b, "http://127.0.0.1:%d/reg.html" % port).wait("document.title === 'registered'")
    finally:
        plain.shutdown()
        plain.server_close()
    old = Server(ROOT, port=port)
    try:
        old.start()
        tab = visit(b, old.url + "/plain.html")
        eq("the viewer unregisters a service worker left at its address (spec 17, 22; criterion 17)",
           lambda: tab.wait("navigator.serviceWorker.getRegistrations().then((all) => all.length === 0)"), True)
    finally:
        old.stop()


def keys(b):
    def typed(f):
        f.wait("!document.getElementById('vd-fb').hidden")
        f.wait("document.hasFocus()")  # its process hears of the focus after the viewer's: design-kit commit e50c3bce
        tab.key("2")
        f.wait("document.activeElement.id === 'vd-b'")
        tab.key("P", "Alt+Shift")
        return f.wait("document.body.classList.contains('vd-fb-picking')")

    tab = restarted(b, server.url + "/layout-3.html")
    f = tab.frame()
    eq("number keys and Alt+Shift+P work in the frame right after the viewer loads, with no click (spec 17; criterion 35)", lambda: typed(f), True)
    tab.key("Escape")
    tab.evaluate(MARK)
    bump("layout-3.html")
    tab.wait(NEW)
    f = tab.frame()
    eq("and after a pass written over the page (criterion 35)", lambda: typed(f), True)
    tab.key("Escape")
    f.evaluate("document.activeElement.blur(); 1")
    tab.evaluate("window.focus(); 1")  # what Chrome under load can do just after the frame took the focus: the viewer's window holds it, the frame still its active element
    eq("and after the viewer's window takes the focus back while the frame is its active element (criterion 35)", lambda: typed(f), True)
    tab.key("Escape")
    f.evaluate("document.activeElement.blur(); 1")
    tab.evaluate("new Promise((r) => { window.focus(); setTimeout(() => setTimeout(r)); }).then(() => { window.focus(); return 1; })")  # the second time comes once the viewer gave the focus back, which leaves its body, not the frame, as the active element
    eq("and after it takes the focus back twice (L373-Q1)", lambda: typed(f), True)
    tab.key("Escape")
    tab.evaluate("dispatchEvent(new Event('pointerdown')); document.getElementById('tm-frame').blur(); 1")  # a press in the viewer, so that only the click below can tell it the focus went to the page
    tab.wait("document.activeElement === document.body")
    tab.click(*reached(tab, f, "h1"))
    f.wait("document.hasFocus()")
    tab.evaluate("window.focus(); 1")
    eq("and after it takes the focus back from a page that was clicked (L373-Q1)", lambda: typed(f), True)


def forget():
    with open(FEEDBACK, "w") as fh:
        fh.write(FIRST_ROW)


def rows(page="writes.html"):
    out = []
    for line in open(FEEDBACK, encoding="utf-8"):
        try:
            row = json.loads(line)
        except ValueError:
            continue
        if row.get("page") == page:
            out.append(row)
    return out


def asks(f, path, body, signal=""):
    """The page posts body (a string, sent as it is) to path; window.r settles to [status, JSON] or the rejection's name."""
    header = "X-Preview-Restore" if path == "/_restore" else "X-Preview-Feedback"
    f.evaluate("window.r = fetch(%s, { method: 'POST', headers: { 'Content-Type': 'application/json', %s: '1' }, body: %s%s }).then(async (x) => [x.status, await x.json().catch(() => null)], (e) => e.name); 1"
               % (json.dumps(path), json.dumps(header), json.dumps(body), signal))


def pick(letter):
    return json.dumps({"kind": "pick", "variant": letter})


def shown(tab):
    tab.wait("!document.getElementById('tm-bar').hidden")
    return tab.evaluate(BAR)


def writer(b, source=""):
    """A fresh viewer of writes.html and its frame, the feedback file back to its fixture row."""
    forget()
    tab = visit(b, server.url + "/writes.html", source=source)
    return tab, framed(tab)


def send(tab):
    press(tab, "#tm-bar-acts button:first-child")


def discard(tab):
    press(tab, "#tm-bar-acts button:last-child")
    tab.wait(GONE)


def pick_bar(b):
    tab, f = writer(b)
    asks(f, "/_feedback", json.dumps({"page": "other.html", "kind": "pick", "variant": "B", "pass": 2, "switchers": {"palette": "Berry", "style": "Sharp", "type": "Serif"}}))
    eq("a pick waits in the bar with its exact words (spec 11; criterion 11)",
       lambda: [shown(tab), tab.evaluate("document.getElementById('tm-bar').getAttribute('role')"), tab.evaluate("document.getElementById('tm-bar').getAttribute('aria-label')"), f.evaluate(WAITING)],
       [[False, "Pick B on pass 2 with Berry · Sharp · Serif", ["Send pick", "Discard"]], "region", "Waiting for you", "waiting"])
    eq("an empty live line takes no room in the bar (review fix N5)", lambda: tab.evaluate("document.getElementById('tm-live').getClientRects().length"), 0)
    eq("the held line is said in the one status region, outside the bar and never hidden (spec 11; review fix H9)",
       lambda: tab.evaluate("(() => { const s = document.getElementById('tm-status'); return [s.textContent, document.querySelectorAll('[role=status], [aria-live]').length, s.getAttribute('role'), s.parentElement === document.body, s.checkVisibility()]; })()"),
       ["Pick B on pass 2 with Berry · Sharp · Serif waits: press Send pick in the bar", 1, "status", True, True])
    send(tab)
    eq("Send stores exactly one row, under the viewer's page, and answers the page (spec 11, 13; criterion 11, I3, I6)",
       lambda: [f.evaluate("r")[0], f.evaluate("r")[1]["recorded"], [[r["page"], r["variant"], r["pass"], bool(re.fullmatch("[0-9a-f]{16}", r.get("cid") or ""))] for r in rows()],
                rows("other.html"), tab.wait(GONE)],
       [200, True, [["writes.html", "B", 2, True]], [], True])
    eq("and the status region says Sent as the bar closes (review fix N6, D1)", lambda: tab.evaluate(STATUS), "Sent")


def bar_focus(b):
    tab, f = writer(b)
    framed_focus = "document.activeElement === document.getElementById('tm-frame')"
    tab.wait(framed_focus)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    first = tab.evaluate(framed_focus)
    asks(f, "/_feedback", pick("B"))
    tab.wait("document.getElementById('tm-bar-mark').textContent")
    eq("the bar never takes the focus by itself: the frame keeps it as the bar shows and as it changes (spec 11; criterion 11)",
       lambda: [first, tab.evaluate(framed_focus)], [True, True])
    tab.evaluate(browser_lib.SETTLE)  # as in press()
    tab.click(*tab.at("#tm-bar-text"))
    eq("a press on the bar's text keeps the focus in the viewer, so its text can be selected and copied (L373-Q1)",
       lambda: tab.evaluate("new Promise((r) => setTimeout(r, 300)).then(() => [document.hasFocus(), document.activeElement === document.body])"), [True, True])


def sent_body(b):
    tab, f = writer(b)
    tab.fulfill("*/_feedback", 200, {"recorded": True, "id": "stub0001"})
    try:
        asks(f, "/_feedback", pick("A"))
        shown(tab)
        send(tab)
        f.evaluate("r")
    finally:
        tab.unfulfill()

    def seen():
        q = tab.fulfilled[-1]
        sent = json.loads(q["postData"])
        return [sent["page"], sent["project"] == project(tab), re.fullmatch("[0-9a-f]{16}", sent["cid"]) is not None, q["headers"].get("X-Preview-Feedback")]
    eq("Send posts the held body with the viewer's page, project and a 16-hex cid, and the feedback header (spec 11, 13, 29; criterion 34)", seen, ["writes.html", True, True, "1"])


# a format and a bidi control, a variation selector and its supplement, a Hangul filler, the empty Braille cell, LF, BEL, a line separator, a private-use and an unassigned code point
ESCAPED = [0x202E, 0x200B, 0xFE0F, 0xE0100, 0x3164, 0x2800, 0x0A, 0x07, 0x2028, 0xE000, 0x0378]


def note_bar(b):
    tab, f = writer(b)
    asks(f, "/_feedback", json.dumps({"kind": "note", "variant": "A", "text": "".join("x" + chr(c) for c in ESCAPED)}))
    eq("a note's bar draws every character preview-feedback.sh escapes as \\u{XXXX} (spec 11; criterion 11, R13; review fix H5)",
       lambda: shown(tab)[1], 'Note on A: "' + "".join("x\\u{%04X}" % c for c in ESCAPED) + '"')
    discard(tab)
    lines = []
    # a list's letter reads as "A" to a regex test, and serve.py stores it as none
    for body in ({"kind": "note", "text": "hi"}, {"kind": "note", "variant": "Z", "text": "hi"}, {"kind": "note", "variant": ["A"], "text": "hi"}):
        asks(f, "/_feedback", json.dumps(body))
        lines.append(shown(tab)[1])
        discard(tab)
    eq("a note with no letter is on this page, one with a wrong letter on ? (spec 11)", lines, ['Note on this page: "hi"', 'Note on ?: "hi"', 'Note on ?: "hi"'])


def note_whole(b):
    tab, f = writer(b)
    text = "".join("word%d%s" % (i, " " * (i % 4 + 1)) for i in range(300))[:1500]
    asks(f, "/_feedback", json.dumps({"kind": "note", "variant": "A", "text": text}))
    eq("a note of 1500 characters shows every one in the bar, its runs of spaces kept, and Send stores exactly that text (spec 11; criterion 11; review fix H4)",
       lambda: [shown(tab)[1], tab.evaluate("document.getElementById('tm-bar-text').innerText"), (send(tab), f.evaluate("r")[0])[1], [r["text"] for r in rows()]],
       ['Note on A: "%s"' % text] * 2 + [200, [text]])
    forget()
    tab = visit(b, server.url + "/writes.html", 500)
    f = framed(tab)
    asks(f, "/_feedback", json.dumps({"kind": "note", "variant": "A", "text": "n" * 2000 + "Z"}))
    shown(tab)
    fits = r"""(() => { const t = document.getElementById('tm-bar-text').getBoundingClientRect(), s = document.querySelector('#tm-bar-acts button').getBoundingClientRect();
      const box = document.getElementById('tm-bar-text'), bar = document.getElementById('tm-bar').getBoundingClientRect();
      return [t.height <= innerHeight / 2, box.scrollHeight > box.clientHeight, bar.height <= innerHeight / 2, s.top >= bar.top && s.bottom <= innerHeight]; })()"""
    eq("a note past 2000 characters shows the 2000 serve.py keeps, in a box that scrolls in half a 500 px window with Send in view (spec 11; review fix H4)",
       lambda: [shown(tab)[1], tab.evaluate(fits)], ['Note on A: "%s"' % ("n" * 2000), [True, True, True, True]])
    eq("and Send stores those 2000 (spec 11; review fix H4)", lambda: [(send(tab), f.evaluate("r")[0])[1], [r["text"] for r in rows()]], [200, ["n" * 2000]])


SPACES = [0xA0, 0x1680] + list(range(0x2000, 0x200B)) + [0x202F, 0x205F, 0x3000]  # every Zs but U+0020


def note_spaces(b):
    tab, f = writer(b)
    asks(f, "/_feedback", json.dumps({"kind": "note", "variant": "A", "text": "a b" + "".join(chr(c) for c in SPACES)}))
    eq("a note's bar draws every space but U+0020 as \\\\u{XXXX}, its count under it, the box out of the Tab order while it fits (review fix N3, N7)",
       lambda: [shown(tab)[1], tab.evaluate(COUNT)], ['Note on A: "a b' + "".join("\\u{%04X}" % c for c in SPACES) + '"', ["(%d characters)" % (3 + len(SPACES)), None, None, None]])
    discard(tab)
    text = "looks good" + chr(0xA0) * 1900 + "tail"
    asks(f, "/_feedback", json.dumps({"kind": "note", "variant": "A", "text": text}, ensure_ascii=False))  # 2 bytes a space, inside the bridge's 8192
    eq("1900 no-break spaces in a note are drawn as escapes, the count says to scroll, and the box is in the Tab order as a group named Note text (review fix N3, N7, F6-4)",
       lambda: [shown(tab)[1], tab.evaluate(COUNT)], ['Note on A: "looks good' + "\\u{00A0}" * 1900 + 'tail"', ["(1914 characters; scroll to read all)", "0", "Note text", "group"]])
    eq("and Send stores exactly that text, the box no longer a named group (review fix N3, F6-4)",
       lambda: [(send(tab), f.evaluate("r")[0])[1], [r["text"] for r in rows()], (tab.wait(GONE), tab.evaluate(COUNT))[1]], [200, [text], ["", None, None, None]])


def focus_kept(b):
    tab, f = writer(b)
    tab.fulfill("*/_feedback", 500, {"recorded": False, "error": "disk said no"})
    try:
        asks(f, "/_feedback", pick("A"))
        shown(tab)
        press(tab, "#tm-bar-acts button:first-child", "Enter")
        eq("Enter on Send pick against a server answering 500 leaves the focus on Send again (review fix H9)",
           lambda: (tab.wait(LIVE), tab.evaluate("document.activeElement.textContent"))[1], "Send again")
        asks(f, "/_feedback", pick("B"))
        tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick B'")
        eq("a pick the page swaps in takes Send again away: the focus goes to Discard, never to Send pick (review fix F6-2)", lambda: tab.evaluate("document.activeElement.textContent"), "Discard")
        eq("and the replaced pick's Not sent line goes with it (review fix F6-7)", lambda: tab.evaluate(LIVE), "")
    finally:
        tab.unfulfill()
    discard(tab)


def focus_owner(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    tab.evaluate("document.querySelector('#tm-bar-acts button').focus(); 1")
    asks(f, "/_feedback", pick("B"))
    tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick B'")
    eq("a pick the page swaps in under the focus on Send pick takes the focus to Discard, never to its own Send pick (review fix F7-1)",
       lambda: tab.evaluate("document.activeElement.textContent"), "Discard")
    tab.evaluate(TALLY % json.dumps("req"))
    fd = os.open(os.path.join(ROOT, ".feedback.lock"), os.O_WRONLY | os.O_CREAT)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        press(tab, "#tm-bar-acts button:first-child", "Enter")
        tab.wait(OFF)
        f.evaluate("window.rb = r; 1")
        asks(f, "/_feedback", pick("C"))
        tab.wait("tally >= 1")
    finally:
        os.close(fd)
    eq("a pick that waited behind a keyboard Send takes the bar with the focus on Discard, never on its own Send pick (review fix F7-1)",
       lambda: [f.evaluate("rb")[0], tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick C'"), tab.evaluate("document.activeElement.textContent"), [r["variant"] for r in rows()]],
       [200, True, "Discard", ["B"]])


def restore_bar(b):
    tab, f = writer(b)
    asks(f, "/_restore", json.dumps({"name": "layout-2.html"}))
    eq("a restore waits in the bar and copies the pass over current.html on Restore (spec 11; criterion 11)",
       lambda: [shown(tab), (send(tab), f.evaluate("r"))[1], open(os.path.join(ROOT, "current.html"), "rb").read() == open(os.path.join(ROOT, "layout-2.html"), "rb").read()],
       [[False, "Restore layout-2.html over current.html", ["Restore", "Discard"]], [200, {"ok": True, "restored": "layout-2.html"}], True])


def discard_replace(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    press(tab, "#tm-bar-acts button:last-child")
    eq("Discard answers 409 with its sentence and stores nothing (spec 11; criterion 11)", lambda: [f.evaluate("r"), rows(), tab.wait(GONE)], [[409, DISCARDED], [], True])
    eq("and the status region says Discarded (review fix N6, D1)", lambda: tab.evaluate(STATUS), "Discarded")
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    f.evaluate("window.r1 = r; 1")
    asks(f, "/_feedback", pick("C"))
    eq("a newer request replaces the held one, which answers 409, and the bar marks it Updated (spec 11; criterion 11)",
       lambda: [f.evaluate("r1"), tab.wait("document.getElementById('tm-bar-mark').textContent"), tab.evaluate(BAR)[1], (send(tab), f.evaluate("r")[0])[1], [r["variant"] for r in rows()]],
       [[409, REPLACED], "Updated", "Pick C", 200, ["C"]])


def unreadable(b):
    tab, f = writer(b)

    def seen():
        got = []
        for path, body in (("/_feedback", "not json"), ("/_feedback", "[1]"), ("/_feedback", json.dumps({"kind": "vote"})),
                           ("/_restore", json.dumps({"name": "../x.html"})), ("/_restore", json.dumps({"name": "a" * 124 + ".html"})), ("/_restore", json.dumps({"name": "x.txt"}))):
            asks(f, path, body)
            got.append([f.evaluate("r"), tab.evaluate(GONE)])
        return got
    eq("a request the bar cannot read answers 400 and draws no bar (spec 11; criterion 11)", seen, [[[400, UNREAD], True]] * 6)


def refusals(b):
    tab, f = writer(b)
    seen, after, stored = [], [], []

    def refused(body):
        asks(f, "/_feedback", body)
        shown(tab)
        send(tab)
        seen.append([f.evaluate("r")[0], tab.wait(LIVE), tab.evaluate(BAR)[2]])
        stored.extend(rows())
        discard(tab)
        after.append([tab.evaluate(GONE), f.evaluate("r")[0]])

    refused(pick("Z"))
    note = {"kind": "note", "variant": "A", "text": "big", "pad": ""}
    note["pad"] = "p" * (8150 - len(json.dumps(note)))
    refused(json.dumps(note))
    with open(FEEDBACK, "a") as fh:
        fh.write("#" * (2 * 1024 * 1024) + "\n")
    try:
        refused(pick("A"))
    finally:
        forget()
    tab.fulfill("*/_feedback", 403, {"recorded": False, "error": "Forbidden for this case"})
    try:
        refused(pick("A"))
    finally:
        tab.unfulfill()
    eq("a 400, 413, 507 or 403 answer goes to the page and the bar shows the server's sentence, or its status, with Discard alone (spec 11; criterion 11)", seen + [stored],
       [[400, "body must be a JSON pick or note of 1..8192 bytes", ["Discard"]], [413, "the server answered 413", ["Discard"]],
        [507, ".feedback.jsonl has reached its 2 MiB cap; move it aside to record more", ["Discard"]], [403, "Forbidden for this case", ["Discard"]], []])
    eq("Discard after the server's answer only closes the bar (spec 11; I2)", after, [[True, 400], [True, 413], [True, 507], [True, 403]])


def not_sent(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    server.stop()
    try:
        send(tab)
        lost = [tab.wait(LIVE), tab.evaluate(BAR)[2], f.evaluate(WAITING)]
        discard(tab)  # before the server is back, so no rebuild of the frame meets it
    finally:
        server.start()
    tab, f = writer(b)
    tab.fulfill("*/_feedback", 500, {"recorded": False, "error": "disk said no"})
    try:
        asks(f, "/_feedback", pick("B"))
        shown(tab)
        send(tab)
        failed = [tab.wait(LIVE), tab.evaluate(BAR)[2]]
        eq("a failed send is said in the status region (spec 11; review fix H9)", lambda: tab.evaluate(STATUS), "Not sent: disk said no")
    finally:
        tab.unfulfill()
    send(tab)
    eq("a network error or a 500 shows Not sent with Send again and Discard, and Send again sends it (spec 11; criterion 11)",
       lambda: lost + failed + [f.evaluate("r")[0], [r["variant"] for r in rows()]],
       ["Not sent: the preview server did not answer", ["Send again", "Discard"], "waiting", "Not sent: disk said no", ["Send again", "Discard"], 200, ["B"]])


def same_cid(b):
    tab, f = writer(b, source="{ const real = AbortSignal.timeout.bind(AbortSignal); AbortSignal.timeout = (ms) => real(ms === 10000 ? 1000 : ms); }")  # the viewer's 10 s limit cut to 1 s
    fd = os.open(os.path.join(ROOT, ".feedback.lock"), os.O_WRONLY | os.O_CREAT)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        asks(f, "/_feedback", pick("D"))
        shown(tab)
        send(tab)
        eq("every bar button is disabled while a post is on its way (spec 11, 19; criterion 11)", lambda: tab.wait(OFF), True)
        timed_out = tab.wait(LIVE, within=8)
    finally:
        os.close(fd)  # the server's waiting post now writes its row
    send(tab)
    eq("a timeout shows Not sent with Send again, which sends the same cid, so the row is stored once (spec 11, 13; criterion 11, 13)",
       lambda: [timed_out, f.evaluate("r")[0], len(rows()), len({r["cid"] for r in rows()})], ["Not sent: no answer from the server in 10 s", 200, 1, 1])


def no_timeout(b):
    tab, f = writer(b, source="delete AbortSignal.timeout;")
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    send(tab)
    eq("with no AbortSignal.timeout in the viewer a pick still sends and a read still answers (spec 10, 11)",
       lambda: [tab.evaluate("typeof AbortSignal.timeout"), f.evaluate("r")[0], [r["variant"] for r in rows()], f.evaluate("fetch('/_versions.json').then((r) => r.status)")],
       ["undefined", 200, ["A"], 200])
    # the timer that stands in for it cut from 10 s to 1 s
    tab, f = writer(b, source="delete AbortSignal.timeout; { const real = setTimeout; window.setTimeout = (fn, ms, ...more) => real(fn, ms === 10000 ? 1000 : ms, ...more); }")
    fd = os.open(os.path.join(ROOT, ".feedback.lock"), os.O_WRONLY | os.O_CREAT)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        asks(f, "/_feedback", pick("B"))
        shown(tab)
        send(tab)
        eq("and its timer still ends a post with no answer as Not sent (spec 11)", lambda: tab.wait(LIVE, within=8), "Not sent: no answer from the server in 10 s")
    finally:
        os.close(fd)
    discard(tab)
    forget()


def long_hold(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    time.sleep(15)  # the real clock, once: a viewer that sends a held pick by itself after some seconds stores it by now
    eq("a pick held 15 s with no press still waits in the bar and stores no row (spec 11; I2)", lambda: [f.evaluate(WAITING), tab.evaluate(BAR)[2], rows()],
       ["waiting", ["Send pick", "Discard"], []])


def aborted(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("E"), ", signal: (window.c = new AbortController()).signal")
    f.evaluate("c.abort(); 1")
    eq("an aborted fetch rejects in the page and leaves its request held, which Send still stores (spec 8; criterion 8)",
       lambda: [f.evaluate("r"), shown(tab)[1], (send(tab), tab.wait(GONE), [r["variant"] for r in rows()])[2]], ["AbortError", "Pick E", ["E"]])


def lan_bar(b):
    if not LAN:
        print("SKIP: no non-loopback IPv4 address: the LAN viewer's refusal is not driven", flush=True)  # skip: a machine with no network address has no LAN peer; serve.test.sh's loopback-only rule still holds the writes
        return
    forget()
    lan = Server(ROOT)
    try:
        lan.start("--lan")
        with open(os.path.join(ROOT, ".preview.key"), encoding="utf-8") as handle:
            key = handle.read().strip()
        tab = visit(b, "http://%s:%d/writes.html?key=%s" % (LAN, lan.port, key))
        tab.wait("!!document.getElementById('tm-frame')")
        f = tab.frame()
        asks(f, "/_feedback", pick("A"))
        eq("a LAN viewer draws no bar and answers a held write with the loopback sentence (spec 14; criterion 14)",
           lambda: [f.evaluate("r"), tab.evaluate(GONE), rows()],
           [[403, {"recorded": False, "error": "Picks, notes and restores are taken only on the computer running the preview: open http://127.0.0.1:%d/writes.html there" % lan.port}], True, []])
    finally:
        lan.stop()


def consent_appears(b):
    tab, f = writer(b)
    for how, said in (("click", "click"), ("Enter", "Enter"), (" ", "Space")):
        for name, button in (("Discard", "#tm-bar-acts button:last-child"), ("Send pick", "#tm-bar-acts button:first-child")):
            asks(f, "/_feedback", pick("A"))
            shown(tab)
            early(tab, button, how)
            eq("a %s on %s in the 600 ms after the bar appears does nothing (spec 12; criterion 12, I2)" % (said, name),
               lambda: [f.evaluate(WAITING), tab.evaluate(BAR)[0], rows()], ["waiting", False, []])
            eq("and acts after them (spec 12; criterion 12)",
               lambda: (press(tab, button, how), [f.evaluate("r")[0], len(rows())] if name == "Send pick" else f.evaluate("r")[0])[1], [200, 1] if name == "Send pick" else 409)
            tab.wait(GONE)
            forget()


def consent_triggers(b):
    tab, f = writer(b)
    first = "#tm-bar-acts button:first-child"

    def full():
        f.evaluate("parent.postMessage({ tm: 1, t: 'store', area: 'local', items: [['big', 'x'.repeat(300 * 1024)]] }, '*'); 1")

    for said, trigger, after in (("the bar changed", lambda: asks(f, "/_feedback", pick("C")), None), ("a resize", lambda: resized(b, tab, 1200), lambda: resized(b, tab, 1280)),
                                 ("the tab came back", lambda: unseen(b, tab), None), ("the window regained focus", lambda: elsewhere(tab), None),
                                 ("fullscreen ended", lambda: fullscreen(b, tab), None), ("the live line changed", full, None)):
        asks(f, "/_feedback", pick("A"))
        shown(tab)
        tab.wait(PRESSABLE)
        trigger()
        early(tab, first)
        eq("a press in the 600 ms after %s does nothing, and one after them acts (spec 12; criterion 12)" % said,
           lambda: [f.evaluate(WAITING), (press(tab, first), f.evaluate("r")[0])[1]], ["waiting", 200])
        tab.wait("!document.getElementById('tm-bar-text').textContent")
        if after:
            after()
        forget()


def consent_open(b):
    tab = asked_away(b)
    tab.wait("document.getElementById('tm-bar-text').textContent")
    early(tab, "#tm-bar-acts button:first-child")
    eq("Open does nothing in its first 600 ms (spec 12, 17)",
       lambda: [(time.sleep(0.3), tab.evaluate("location.pathname"))[1], (press(tab, "#tm-bar-acts button:first-child"), tab.wait("location.pathname === '/other.html'"))[1]],
       ["/plain.html", True])


def offer_steady(b):
    tab = asked_away(b)
    tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW)
    tab.frame().evaluate("setInterval(() => parent.postMessage({ tm: 1, t: 'store', area: 'local', items: [['big', 'x'.repeat(300 * 1024)]] }, '*'), 50); 1")
    tab.wait("document.getElementById('tm-live').textContent === %s" % json.dumps(FULL))
    eq("storage-full lines every 50 ms leave the offer's Open alone, so it acts after its 600 ms (review fix N9)",
       lambda: (press(tab, "#tm-bar-acts button:first-child"), tab.wait("location.pathname === '/other.html'"))[1], True)


def full_status(b):
    tab, f = writer(b)
    tab.evaluate(REFUSE)
    tab.evaluate(TALLY % json.dumps("store"))
    f.evaluate("localStorage.setItem('p', '1'); 1")
    tab.wait("tally >= 1")
    asks(f, "/_feedback", pick("A"))
    tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick A'")
    waiting = tab.evaluate(STATUS)
    f.evaluate("localStorage.setItem('q', '2'); 1")
    tab.wait("tally >= 2")
    eq("with storage full, a page write after a pick waits leaves the status region on the waiting pick and the full line in the bar (review fix F7-3)",
       lambda: [waiting, tab.evaluate(STATUS), tab.evaluate(LIVE)], ["Pick A waits: press Send pick in the bar"] * 2 + [FULL])


def drop_rebuilt(b):
    forget()
    tab = restarted(b, server.url + "/writes.html")
    f = tab.frame()
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    bump("writes.html")
    eq("a held pick whose frame is rebuilt is dropped: nothing sent, no res, and the live line says so (spec 17; criterion 11, R3, I2)",
       lambda: [tab.wait(LIVE), tab.evaluate(ACTS), rows()], ["The page changed, so the waiting pick was not sent", ["Dismiss"], []])
    eq("Dismiss clears a bar that holds a line alone (review fix M7)", lambda: (press(tab, "#tm-bar-acts button"), tab.wait(GONE), tab.evaluate(LIVE))[2], "")


def drop_new_document(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    f.evaluate("parent.postMessage({ tm: 1, t: 'ready', page: 'writes.html', doc: %s }, '*'); 1" % json.dumps(OTHER_DOC))
    eq("a new document in the frame drops what the old one held, and no res reaches it (spec 9, 17; criterion 11, I2)",
       lambda: [tab.wait(LIVE), f.evaluate("Promise.race([r, new Promise((d) => setTimeout(() => d('waiting'), 1000))])"), rows()],
       ["The page changed, so the waiting pick was not sent", "waiting", []])


def drop_twice(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    named = "parent.postMessage({ tm: 1, t: 'ready', page: 'writes.html', doc: %s }, '*'); 1"
    f.evaluate(named % json.dumps(OTHER_DOC))
    tab.wait(LIVE)
    f.evaluate("parent.postMessage({ tm: 1, t: 'req', id: 5, method: 'POST', path: '/_feedback', query: '', body: %s, doc: %s }, '*'); 1" % (json.dumps(pick("B")), json.dumps(OTHER_DOC)))
    tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick B'")
    waiting = tab.evaluate(STATUS)
    f.evaluate(named % json.dumps("fedcba9876543210"))
    eq("a drop, a new pick, then the same drop again: the status region says the drop, no longer the waiting pick (review fix F6-3)",
       lambda: [waiting, (tab.wait("!document.getElementById('tm-bar-text').textContent"), tab.evaluate(STATUS))[1], rows()],
       ["Pick B waits: press Send pick in the bar", "The page changed, so the waiting pick was not sent", []])


def drop_left(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    f.evaluate("location.assign('missing.html'); 1")
    eq("a held pick whose frame went to a document without the frame client is dropped: nothing sent, and the live line says so (spec 17; criterion 11, R3, I2)",
       lambda: [tab.wait(LIVE), tab.evaluate(ACTS), rows()], ["The page changed, so the waiting pick was not sent", ["Dismiss"], []])


def send_after_leaving(b):
    tab, f = writer(b)
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    tab.wait(PRESSABLE)
    tab.evaluate(browser_lib.SETTLE)
    x, y = tab.at("#tm-bar-acts button:first-child")
    tab.evaluate("window.left = new Promise((r) => document.getElementById('tm-frame').addEventListener('load', r, { once: true })); 1")
    f.evaluate("location.assign('missing.html'); 1")
    tab.evaluate("left.then(() => 1)")
    tab.click(x, y)  # where Send pick was, at once: no wait for the bar to change
    eq("a Send pressed right after the frame went to a document without the frame client stores no row (spec 17; criterion 11, I2; review fix H2)",
       lambda: (tab.wait("!document.querySelector('#tm-bar-acts .primary')"), rows())[1], [])


def late_pong(b):
    forget()
    tab = visit(b, server.url + "/busy.html", source=TIMED)
    f = framed(tab)
    tab.wait("order.lastIndexOf('pong') > order.lastIndexOf('load')")
    late = tab.evaluate("(() => { const l = order.lastIndexOf('load'); return [order.indexOf('ready') < l, times[order.indexOf('pong', l)] - times[l] > 500, order.slice(l)]; })()")
    eq("a page busy for 800 ms after its load: its ready heard before its load, its pong after the viewer's 500 ms ran out, and a read it made before that pong answered 503 (review fix F6-1, F7-2)",
       lambda: [late, f.evaluate("Promise.race([gap, new Promise((d) => setTimeout(() => d('waiting'), 1000))])")], [[True, True, ["load", "timeout", "req", "pong"]], [503, SILENT]])
    asks(f, "/_feedback", pick("A"))
    eq("and a pick it asks for after that pong reaches the bar and Send stores it (review fix F6-1)",
       lambda: [shown(tab)[1], (send(tab), f.evaluate("r")[0])[1], [r["variant"] for r in rows("busy.html")]], ["Pick A", 200, ["A"]])


def pong_in_flight(b):
    forget()
    tab = visit(b, server.url + "/writes.html", source=TIMED)
    f = framed(tab)
    fd = os.open(os.path.join(ROOT, ".feedback.lock"), os.O_WRONLY | os.O_CREAT)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        asks(f, "/_feedback", pick("A"))
        shown(tab)
        send(tab)
        tab.wait(OFF)
        f.evaluate(LATE)
        n = tab.evaluate("order.length")
        tab.evaluate(LOAD)  # the document's own load after its Send, which no page here can hold back that long
        tab.wait("order.slice(%d).includes('pong')" % n)
        heard = tab.evaluate("order.slice(%d)" % n)
    finally:
        os.close(fd)  # the server's waiting post now writes its row
    eq("a post on its way across a load whose pong comes after the viewer's 500 ms ran out still answers the page: 200, one row (review fix F7-2)",
       lambda: [heard, f.evaluate("Promise.race([r.then((x) => x[0]), new Promise((d) => setTimeout(() => d('waiting'), 3000))])"), [r["variant"] for r in rows()]],
       [["load", "timeout", "pong"], 200, ["A"]])


def pong_once(b):
    forget()
    tab = visit(b, server.url + "/pings.html", source=ORDER)
    f = framed(tab)
    tab.wait("order.lastIndexOf('pong') > order.lastIndexOf('load')")
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    f.evaluate("parent.postMessage({ tm: 1, t: 'pong', n: pings[pings.length - 1], doc: %s }, '*'); 1" % json.dumps(OTHER_DOC))
    tab.wait("order.filter((t) => t === 'pong').length >= 2")
    eq("a second pong to the last ping, naming another document, leaves the held pick in the bar (review fix F7-2)",
       lambda: [tab.evaluate(BAR), tab.evaluate(LIVE)], [[False, "Pick A", ["Send pick", "Discard"]], ""])


def loaded_from(tab, n):
    """What the viewer heard from its frame since order[n], once a load came and, within 1 s more, a pong after it."""
    tab.wait("order.slice(%d).includes('load')" % n)
    try:
        tab.wait("order.slice(%d).lastIndexOf('pong') > order.slice(%d).lastIndexOf('load')" % (n, n), within=1)
    except TimeoutError:  # no ping went out: the case's own check says what that cost
        pass
    return tab.evaluate("order.slice(%d)" % n)


def again(b):
    """A fresh viewer of again.html, the order it hears its frame in recorded, and its frame once loaded; the feedback file back to its fixture row."""
    forget()
    tab = visit(b, server.url + "/again.html", source=ORDER)
    f = framed(tab)
    loaded_from(tab, 0)
    return tab, f


def reasked(tab, f, letter):
    """f keeps letter under ask and reloads itself; what the viewer heard from then until the new document loaded."""
    n = tab.evaluate("order.length")
    f.evaluate("sessionStorage.setItem('ask', %s); location.reload(); 1" % json.dumps(letter))
    return loaded_from(tab, n)


def reload_asks(b):
    tab, f = again(b)
    heard = reasked(tab, f, "A")
    tab.wait("!!document.querySelector('#tm-bar-acts button:not(:disabled)')")
    eq("a page that reloads itself and asks for a pick before its load event keeps the pick in the bar (review fix N1)",
       lambda: [heard[:3], tab.evaluate(BAR)], [["ready", "req", "load"], [False, "Pick A", ["Send pick", "Discard"]]])
    send(tab)
    eq("and Send stores it (review fix N1)", lambda: [tab.frame().evaluate("r")[0], [r["variant"] for r in rows("again.html")]], [200, ["A"]])


def parked_next(b):
    tab, f = again(b)
    fd = os.open(os.path.join(ROOT, ".feedback.lock"), os.O_WRONLY | os.O_CREAT)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        asks(f, "/_feedback", pick("B"))
        shown(tab)
        send(tab)
        tab.wait(OFF)
        heard = reasked(tab, f, "C")
    finally:
        os.close(fd)  # the server's waiting post now writes its row
    eq("a pick a self-reloading page asks for before its load, while the old document's is on its way, takes the bar once that one is answered (review fix N1)",
       lambda: [heard[:3], tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick C'"), [r["variant"] for r in rows("again.html")]],
       [["ready", "req", "load"], True, ["B"]])
    send(tab)
    eq("and Send stores it (review fix N1)", lambda: [tab.frame().evaluate("r")[0], [r["variant"] for r in rows("again.html")]], [200, ["B", "C"]])


def same_rules(b):
    tab, f = writer(b)
    seen = []
    for body in ({"kind": "pick", "variant": "F", "pass": 9, "switchers": {"palette": "p" * 24, "style": "s" * 25}}, {"kind": "pick", "variant": "A", "pass": 10},
                 {"kind": "note", "variant": "G", "text": "g"}):
        asks(f, "/_feedback", json.dumps(body))
        seen.append(shown(tab)[1])
        send(tab)
        f.evaluate("r")
        tab.wait(GONE)
    got = rows()
    eq("a 24-character look name is drawn and stored, a 25-character one left out of the bar and stored null, as serve.py's LOOK_NAME (review fix M6)",
       [seen[0], got[0]["switchers"]], ["Pick F on pass 9 with " + "p" * 24, {"palette": "p" * 24, "style": None}])
    eq("pass 9 is drawn and stored, pass 10 left out of the bar and stored null, as serve.py's _pass_number (review fix M6)",
       [seen[0].startswith("Pick F on pass 9 "), got[0]["pass"], seen[1], got[1]["pass"]], [True, 9, "Pick A", None])
    eq("letter F is drawn and stored, G drawn ? and stored null, as serve.py's VARIANTS (review fix M6)",
       [seen[0].startswith("Pick F "), got[0]["variant"], seen[2], got[2]["variant"]], [True, "F", 'Note on ?: "g"', None])


def drop_project(b):
    forget()
    tab = restarted(b, server.url + "/writes.html")
    f = tab.frame()
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    server.stop()
    other = Server(ROOT2, port=server.port)
    try:
        other.start()
        eq("another project's server on the port drops the held write, and no row reaches either docroot (spec 17, 29; criterion 34, R12)",
           lambda: [tab.wait(LIVE), tab.wait(PANE)[0], rows(), os.path.exists(os.path.join(ROOT2, ".feedback.jsonl"))],
           ["The page changed, so the waiting pick was not sent", ELSEWHERE, [], False])
    finally:
        other.stop()
        server.start()


def newer_version(b):
    forget()
    tab = restarted(b, server.url + "/writes.html")
    f = tab.frame()
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    tab.evaluate("window.before = true; 1")
    server.stop()
    newer = Server(ROOT, port=server.port, serve=os.path.join(NEWER, "serve.py"))
    try:
        newer.start()
        eq("a held pick, then a server of a higher version on the port: the viewer reloads the tab and no row is stored (spec 17; criterion 17, I2)",
           lambda: [tab.wait("!window.before && performance.getEntriesByType('navigation')[0].type === 'reload' && !!document.getElementById('tm-frame')"), rows()], [True, []])
    finally:
        newer.stop()
        server.start()


def held_posts(tab):
    """Every POST this tab makes to /_feedback held by DevTools until let_go(): the list of their request ids fills as they come."""
    chrome, kept = tab.chrome, []
    keep = chrome.keep

    def holding(e):
        p = e.get("params") or {}
        if e["method"] == "Fetch.requestPaused" and e.get("sessionId") == tab.sid and (p.get("request") or {}).get("method") == "POST":
            kept.append(p["requestId"])
        else:
            keep(e)
    chrome.keep = holding
    chrome.call("Fetch.enable", {"patterns": [{"urlPattern": "*/_feedback", "requestStage": "Request"}]}, tab.sid)
    return kept


def let_go(tab, kept):
    """Sends on what held_posts() holds, then holds no more."""
    for request in kept:
        tab.chrome.call("Fetch.continueRequest", {"requestId": request}, tab.sid)
    del kept[:]
    tab.chrome.call("Fetch.disable", None, tab.sid)
    tab.chrome.__dict__.pop("keep", None)


def version_in_flight(b):
    forget()
    tab = restarted(b, server.url + "/writes.html")
    f = tab.frame()
    asks(f, "/_feedback", pick("A"))
    shown(tab)
    kept = held_posts(tab)
    newer = Server(ROOT, port=server.port, serve=os.path.join(NEWER, "serve.py"))
    stopped = False
    try:
        send(tab)
        tab.wait(OFF)
        until = time.monotonic() + browser_lib.WAIT_S
        while not kept and time.monotonic() < until:
            tab.evaluate("new Promise((r) => setTimeout(r, 30)).then(() => 1)")
        tab.evaluate("window.before = true; 1")
        server.stop()
        stopped = True
        tab.wait(TOP)
        newer.start()
        tab.wait("document.getElementById('tm-top').hidden")  # back() has heard the higher version: what waits is dropped, the post on its way kept
        posted = len(kept)
        let_go(tab, kept)
        eq("a pick on its way when a server of a higher version answers is stored once, and the tab reloads after its answer (spec 17; review fix H7, D2)",
           lambda: [posted, tab.wait("!window.before && performance.getEntriesByType('navigation')[0].type === 'reload' && !!document.getElementById('tm-frame')"),
                    [r["variant"] for r in rows()]], [1, True, ["A"]])
    finally:
        if "keep" in tab.chrome.__dict__:
            let_go(tab, kept)
        newer.stop()
        if stopped:  # a start over the one still running would orphan it
            server.start()


def in_flight(b, then):
    """Pick B sent while serve.py waits on the feedback lock, its frame rebuilt meanwhile, then(new frame) run before the lock is let go."""
    forget()
    tab = restarted(b, server.url + "/writes.html")
    f = tab.frame()
    fd = os.open(os.path.join(ROOT, ".feedback.lock"), os.O_WRONLY | os.O_CREAT)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        asks(f, "/_feedback", pick("B"))
        shown(tab)
        send(tab)
        tab.wait(OFF)
        tab.evaluate(MARK)
        bump("writes.html")
        tab.wait(NEW)
        then(tab.frame())
    finally:
        os.close(fd)
    return tab


def drop_in_flight(b):
    tab = in_flight(b, lambda g: None)
    eq("a held pick already on its way when its frame goes finishes, and its bar closes on the answer (spec 17; I2)",
       lambda: [tab.wait(GONE), [r["variant"] for r in rows()]], [True, ["B"]])
    eq("and the status region says Sent (review fix F6-5)", lambda: tab.evaluate(STATUS), "Sent")

    def two(g):
        asks(g, "/_feedback", pick("C"))
        g.evaluate("window.rc = r; 1")
        asks(g, "/_feedback", pick("D"))
        g.wait("rc.then((x) => x[0] === 409)")  # C's 409: D came while B was on its way
    tab = in_flight(b, two)
    eq("a pick the new document asks for while the old one's is on its way takes the bar once that one is answered (spec 17; I2)",
       lambda: [tab.wait("document.getElementById('tm-bar-text').textContent === 'Pick D'"), [r["variant"] for r in rows()]], [True, ["B"]])


def keys_after_send(b):
    forget()
    tab = restarted(b, server.url + "/layout-3.html")
    f = tab.frame()
    f.wait("!document.getElementById('vd-fb').hidden")
    tab.click(*reached(tab, f, "#vd-b .vd-fb-pick"))
    tab.wait("!document.getElementById('tm-bar').hidden")
    tab.wait(PRESSABLE)
    tab.evaluate("document.querySelector('#tm-bar-acts button').focus(); 1")
    tab.key("Enter")
    tab.wait(GONE)
    f.wait("document.hasFocus()")
    tab.key("3")
    eq("number keys work in the frame after a keyboard Send closes the bar, with no click (spec 17; criterion 35, R16)",
       lambda: [f.wait("document.activeElement.id === 'vd-c'"), [r["variant"] for r in rows("layout-3.html")]], [True, ["B"]])
    tab.key("P", "Alt+Shift")
    eq("Alt+Shift+P turns Point & note on in the frame after a keyboard Send (criterion 35, R16)", lambda: f.wait("document.body.classList.contains('vd-fb-picking')"), True)


def framed_shell(b):
    forget()
    tab = visit(b, server.url + "/layout-3.html")
    f = framed(tab)

    def pick_waits():
        f.wait("!document.getElementById('vd-fb').hidden")
        f.evaluate("(() => { window.vdWaits = []; const t = AbortSignal.timeout && AbortSignal.timeout.bind(AbortSignal); if (t) AbortSignal.timeout = (ms) => (vdWaits.push(ms), t(ms));"
                   " const s = window.setTimeout; window.setTimeout = (fn, ms, ...r) => (ms === 10000 && vdWaits.push(ms), s(fn, ms, ...r)); return 1; })()")
        tab.click(*reached(tab, f, '#vd-b button[aria-label^="Pick"]'))
        tab.wait("!document.getElementById('tm-bar').hidden")
        return [f.evaluate("document.getElementById('vd-fb-refused-b').textContent"), f.evaluate("window.vdWaits")]
    eq("a framed pick waits with its line and no time limit (review fix L3)", pick_waits, ["Waiting: press Send pick in the bar below", []])

    def pick_discarded():
        acts = tab.evaluate(BAR)[2]
        press(tab, "#tm-bar-acts button:last-child")
        f.wait("document.getElementById('vd-fb-refused-b').textContent.startsWith('Not recorded')")
        return [acts, f.evaluate("document.getElementById('vd-fb-refused-b').textContent"), [r for r in rows("layout-3.html") if r["kind"] == "pick"]]
    eq("a Discarded pick says nothing was sent", pick_discarded, [["Send pick", "Discard"], "Not recorded: Discarded in the preview bar; nothing was sent (409)", []])

    def note_sent():
        tab.click(*f.at('#vd-b button[aria-label="Note on variant B"]'))
        f.wait("document.activeElement.id === 'vd-fb-text' && document.hasFocus()")
        tab.key("n")
        tab.click(*f.at('#vd-fb-box button[type="submit"]'))
        acts = shown(tab)[2]
        line = f.evaluate("document.getElementById('vd-fb-box-refused').textContent")
        press(tab, "#tm-bar-acts button:first-child")
        return [line, acts, f.wait("document.getElementById('vd-fb-box').hidden"), [[r["kind"], r["text"]] for r in rows("layout-3.html")]]
    eq("a framed note waits, then is stored by Send note (review fix L3)", note_sent, ["Waiting: press Send note in the bar below", ["Send note", "Discard"], True, [["note", "n"]]])

    eq("the framed page's check badge reads not checked",
       lambda: f.wait("(({ hidden, textContent }) => !hidden && textContent)(document.getElementById('vd-check-badge'))"), "not checked")

    held = "Waiting: press Restore in the bar below"
    button = "[document.getElementById('vd-ver-restore').textContent, document.getElementById('vd-ver-restore').disabled]"
    answered = "document.getElementById('vd-ver-restore').textContent !== %s" % json.dumps(held)
    current = os.path.join(ROOT, "current.html")
    tab = visit(b, server.url + "/2026-11-28-pass.html")
    f = framed(tab)

    def restore_discarded():
        f.wait("!document.getElementById('vd-versions').hidden && !document.getElementById('vd-ver-restore').disabled")
        before = open(current, "rb").read()
        tab.click(*f.at("#vd-ver-restore"))
        acts = shown(tab)[2]
        waiting = f.evaluate(button)
        press(tab, "#tm-bar-acts button:last-child")
        f.wait(answered)
        return [waiting, acts, f.evaluate(button), open(current, "rb").read() == before]
    eq("a Discarded restore sets its button back to Restore", restore_discarded, [[held, True], ["Restore", "Discard"], ["Restore", False], True])

    def restore_refused():
        tab.click(*f.at("#vd-ver-restore"))
        acts = shown(tab)[2]
        os.remove(os.path.join(ROOT, "2026-11-28-pass.html"))  # a pass gone from disk is no ledger file: serve.py answers 400
        press(tab, "#tm-bar-acts button:first-child")
        f.wait(answered)
        return [acts, f.evaluate("document.getElementById('vd-ver-restore').textContent")]
    eq("a refused restore reads Restore failed", restore_refused, [["Restore", "Discard"], "Restore failed"])


def run(b, *parts):
    for part in parts:
        try:
            part(b)
        except Exception as exc:
            print("FAIL: %s stopped: %r" % (part.__name__, exc), flush=True)
            bad.append(part.__name__)


server = Server(ROOT)
server.start()
try:
    with browser_lib.no_8123():
        with browser_lib.browser(600) as b:
            run(b, client_text, frames, sizes, icons, query_and_hash, stand_ins, mirrored, seeded, static, older_copy, routes, unanswered,
                events_stand_in, forged_res, stale_res, stale_id, filters, paced_reads, paced_ready, flush_pace, storing, store_batch, bounce, changes, checked_badge, late_controls, kept_look, no_live,
                navigation, panes, bfcache, workers, keys, pick_bar, bar_focus, sent_body, note_bar, note_whole, note_spaces, same_rules, restore_bar, discard_replace, unreadable, refusals,
                not_sent, focus_kept, focus_owner, same_cid, no_timeout, long_hold, aborted, lan_bar, consent_appears, consent_triggers, consent_open, offer_steady, full_status, drop_rebuilt, drop_new_document,
                drop_twice, drop_left, send_after_leaving, late_pong, pong_in_flight, pong_once, reload_asks, parked_next, drop_project, newer_version, version_in_flight, drop_in_flight, keys_after_send, framed_shell)
finally:
    server.stop()
if bad:
    print("FAIL viewer.test.sh (%d failed)" % len(bad), flush=True)
    sys.exit(1)
print("PASS viewer.test.sh", flush=True)
PY
exit $?
