#!/usr/bin/env bash
# Drives the viewer in headless Chromium (browser_lib.py) on temp docroots that serve.py serves on free ports: the frame (sandbox, size, seed, title, icon, query and hash), the frame client's stand-ins (framed, static, under an older copy), the four routes through the viewer and no other fetch, a frame no viewer answers, the /events stand-in, the bridge's shapes and pace, the viewer's storage and its limits, the stream (a change of the page and of another, checked to the shell's badge, a stopped and restarted server with the look kept in the tab, a refused stream), the version picker and a page's own navigation with and without the user's activation, the two panes, a back-forward cache pageshow, an old service worker, and the shell's number keys and Alt+Shift+P with no click, and, at this machine's own address over plain HTTP, a framed page opened as its own window.
# Misses: a hostile page's whole attack (attack.test.sh); Firefox and Safari; what a screen reader says; the tab's drawn icon (its link element is read); a real back-forward cache return (the pageshow is dispatched); a server version change (a restart of the same serve.py keeps it).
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
import json
import os
import re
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


def put(name, text, root=ROOT):
    with open(os.path.join(root, name), "w", encoding="utf-8") as handle:
        handle.write(text)


FRAME = open(os.path.join(ASSETS, "frame.js"), encoding="utf-8").read()
ICON = "data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%2F%3E"
FULL = "Storage is full; this page's saved choices are not kept"
PAGE = "<!doctype html><html><head><title>%s</title>%s<script>window.first = [innerWidth, innerHeight, window.name.length > 2]</script></head><body><h1>plain</h1></body></html>"
put("plain.html", PAGE % ("Plain page", ""))
put("plain.html", PAGE % ("Plain page", ""), ROOT2)
put("other.html", PAGE % ("Other page", ""))
put("iconed.html", PAGE % ("Iconed page", '<link rel="shortcut icon" href="%s">' % ICON))
put("linked.html", PAGE % ("Linked page", '<link rel="icon" href="/x.png">'))
older = FRAME.replace("if (window.__tmFrame) return;", "if (window.__tmFrame) return; window.olderRan = true;", 1)
put("twice.html", PAGE % ("Twice page", "<script data-taskmaster-frame>" + older + "</script>"))
put(".feedback.jsonl", json.dumps({"id": "feed0001", "ts": "2026-11-29T09:00:00Z", "page": "plain.html", "kind": "note", "variant": "A", "pass": None,
                                   "switchers": {}, "anchor": None, "text": "kept", "context": {"viewport": {"w": 1, "h": 1}, "theme": "", "scheme": None,
                                   "states": {}, "console": []}, "status": "open", "reply": "", "handed_out": False}) + "\n")

LAN = browser_lib.own_address()
if LAN:
    browser_lib.NO_NETWORK[:] = [flag + ", EXCLUDE " + LAN if "resolver" in flag else flag for flag in browser_lib.NO_NETWORK] + ["--proxy-bypass-list=" + LAN]

VIEWER_GOT = "performance.getEntriesByType('resource').map((e) => e.name).filter((n) => n.includes('/_checks?'))"
N_GOT = VIEWER_GOT + ".map((n) => new URL(n).searchParams.get('n'))"
LINE = "[document.getElementById('tm-live').textContent, document.getElementById('tm-bar').hidden, document.querySelectorAll('#tm-bar button').length]"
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


def framed(tab):
    tab.wait("!!document.getElementById('tm-frame')")
    return tab.frame()


def project(tab):
    return tab.evaluate("fetch('/_page?page=plain.html').then((r) => r.json()).then((j) => j.project)")


def viewer(b, rest=""):
    """A fresh viewer of plain.html and its frame."""
    tab = visit(b, server.url + "/plain.html" + rest)
    return tab, framed(tab)


def settled(doc, count, least, seconds=5):
    """count's value once it is at least least and has held for 300 ms; its value then, or after seconds when it never got there."""
    try:
        doc.wait("%s >= %d" % (count, least), seconds)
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


def press(tab, selector):
    tab.wait(PRESSABLE)
    tab.click(*tab.at(selector))


def client_text(b):
    eq("frame.js holds no </script, <script or <!-- (it is inlined in a script element)", re.search(r"</script|<script|<!--", FRAME, re.I) is None, True)


def frames(b):
    tab, _ = viewer(b)
    eq("the viewer frames its page in one iframe that fills the window, sandboxed and titled as the page (spec 2, 3, 4, 16)",
       lambda: tab.evaluate(r"""(() => { const f = document.getElementById('tm-frame'), r = f.getBoundingClientRect();
         return [document.querySelectorAll('iframe').length, f.getAttribute('sandbox'), f.getAttribute('allow'),
           JSON.stringify([r.left, r.top, r.width, r.height]) === JSON.stringify([0, 0, innerWidth, innerHeight]), document.title, f.title,
           /^\/_c\/[\w-]{22}\.[\w-]+\/plain\.html$/.test(new URL(f.src).pathname), document.getElementById('tm-bar').hidden]; })()"""),
       [1, "allow-scripts allow-forms allow-modals allow-downloads", "clipboard-write", True, "Plain page", "Plain page", True, True])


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
       [{"tm": 1, "t": "store", "area": "local", "clear": True}, False])


def seeded(b):
    tab, _ = viewer(b)
    P = project(tab)
    tab.evaluate("localStorage.setItem(%s, 'v'); sessionStorage.setItem(%s, 'w'); localStorage.setItem(%s, 'no'); setTimeout(() => location.reload()); 1"
                 % tuple(json.dumps(k % P) for k in ("tm-store:%s:plain.html:k", "tm-sess:%s:plain.html:s", "tm-store:%s:other.html:o")))
    tab.wait("performance.getEntriesByType('navigation')[0].type === 'reload' && !!document.getElementById('tm-frame')")
    eq("a framed page's storage starts from the viewer's entries of its own page and project alone (spec 7, 15, I4)",
       lambda: tab.frame().evaluate("[localStorage.getItem('k'), sessionStorage.getItem('s'), localStorage.getItem('o')]"), ["v", "w", None])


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
    tab, _ = viewer(b)
    tab.evaluate("fetch('/_page?page=plain.html', { cache: 'no-store' }).then((r) => r.json()).then((j) => { const f = document.createElement('iframe');"
                 " f.setAttribute('sandbox', document.getElementById('tm-frame').getAttribute('sandbox')); f.src = j.src; document.body.append(f); return 1; })")
    lone = tab.frame()
    lone.evaluate("parent.postMessage({ tm: 1, t: 'req', id: 7, method: 'GET', path: '/_checks', query: 'n=lone', body: null }, '*'); 1")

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


def forged_res(b):
    tab, frame = viewer(b)
    eq("the frame client takes res from its parent alone (spec 9)",
       lambda: frame.evaluate("(() => { const p = fetch('/_versions.json'); postMessage({ tm: 1, t: 'res', id: 1, status: 200, body: { forged: true } }, '*'); return p.then((r) => r.json()); })()"),
       tab.evaluate("fetch('/_versions.json').then((r) => r.json())"))


def stale_res(b):
    tab, frame = viewer(b)
    # the ready goes out in a microtask after the fetch's, so the viewer gets the req first
    frame.evaluate("window.late = 'waiting'; fetch('/_versions.json').then(() => { late = 'answered'; }); Promise.resolve().then(() => parent.postMessage({ tm: 1, t: 'ready', page: 'plain.html' }, '*')); 1")
    frame.evaluate("fetch('/_versions.json').then((r) => r.status)")
    eq("a res for a request made before its frame's next ready never reaches it (spec 9)", lambda: (time.sleep(0.3), frame.evaluate("late"))[1], "waiting")


def filters(b):
    tab, frame = viewer(b)
    time.sleep(1.1)  # the pace window
    frame.evaluate(r"""(() => { const ask = (label, more) => Object.assign({ tm: 1, t: 'req', id: 901, method: 'GET', path: '/_checks', query: 'n=' + label, body: null }, more);
      for (const m of [ask('tm', { tm: 2 }), ask('type', { t: 'nope', id: 902 }), ask('id0', { id: 0 }), ask('idbig', { id: 2147483648 }), ask('put', { method: 'PUT', id: 905 }),
        ask('page', { path: '/_page', id: 906 }), ask('long', { query: 'n=long&' + 'x'.repeat(2042), id: 907 }), ask('body', { body: 'x'.repeat(8193), id: 908 }),
        ask('object', { body: {}, id: 909 }), ask('ok', { id: 900 })]) parent.postMessage(m, '*');
      return 1; })()""")
    eq("the viewer drops a message of another tm, type or shape (spec 9)", lambda: (settled(tab, "%s.filter((n) => n === 'ok').length" % N_GOT, 1), tab.evaluate(N_GOT))[1], ["ok"])
    time.sleep(1.1)
    frame.evaluate("for (let i = 0; i < 60; i++) parent.postMessage({ tm: 1, t: 'req', id: 1000 + i, method: 'GET', path: '/_checks', query: 'n=r' + i, body: null }, '*'); 1")
    eq("the viewer takes at most 50 messages a second but store (spec 9)", lambda: settled(tab, r"%s.filter((n) => /^r\d+$/.test(n)).length" % N_GOT, 50), 50)


def storing(b):
    tab, frame = viewer(b)
    pre = "tm-store:%s:plain.html:" % project(tab)
    tab.evaluate("(() => { const real = Storage.prototype.setItem; window.realSet = real; Storage.prototype.setItem = function (k, v) {"
                 " if (String(k).startsWith('tm-store:')) throw new DOMException('full', 'QuotaExceededError'); return real.call(this, k, v); }; return 1; })()")
    frame.evaluate("localStorage.setItem('p', '1'); 1")
    eq("a viewer write that fails sends storefull and shows the storage line with no button (spec 15)",
       lambda: (tab.wait("document.getElementById('tm-live').textContent"), tab.evaluate(LINE))[1], [FULL, False, 0])
    tab.evaluate("Storage.prototype.setItem = realSet; 1")
    frame.evaluate("localStorage.setItem('q', '2'); 1")
    both = "[localStorage.getItem(%s), localStorage.getItem(%s)]" % (json.dumps(pre + "p"), json.dumps(pre + "q"))
    eq("a refused key goes again with the next store message (spec 15)", lambda: (settled(tab, "%s.filter((v) => v !== null).length" % both, 2), tab.evaluate(both))[1], ["1", "2"])

    tab, frame = viewer(b)
    frame.evaluate("parent.postMessage({ tm: 1, t: 'store', area: 'local', items: [['big', 'x'.repeat(300 * 1024)]] }, '*'); 1")
    eq("a store past 256 KB as the viewer counts is refused the same way (spec 15)",
       lambda: (tab.wait("document.getElementById('tm-live').textContent"), tab.evaluate("[Object.keys(localStorage).some((k) => k.endsWith(':big')), %s]" % LINE))[1],
       [False, [FULL, False, 0]])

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
        tab.wait("!!document.getElementById('tm-frame')", 10)
        with build_opener(ProxyHandler({})).open("http://127.0.0.1:%d/_page?page=plain.html" % lan.port, timeout=5) as answer:
            src = json.loads(answer.read().decode("utf-8"))["src"]
        tab.evaluate("window.left = true; 1")
        b.chrome.call("Page.navigate", {"url": "http://%s:%d%s" % (LAN, lan.port, src)}, tab.sid)
        # the bounce comes from an opaque origin, so the SameSite=Strict key cookie stays behind and the LAN-key gate answers 403 (an accepted risk)
        eq("a framed page opened as its own window over plain HTTP goes to its page URL (spec 5; criterion 4)",
           lambda: (tab.wait("!window.left && location.pathname === '/plain.html' && document.readyState === 'complete'", 10),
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
    eq("a checked event for the viewer's page reaches the shell's badge (spec 8, 17; criterion 17)", lambda: f.wait("badge >= 1", 5), True)


def kept_look(b):
    tab = restarted(b, server.url + "/kept.html", HEARD)
    f = tab.frame()
    tab.click(*f.at('[data-vd-switcher="palette"] [data-vd-option="Berry"]'))
    f.wait("document.documentElement.dataset.vdPalette === 'Berry'")
    tab.wait("Object.keys(sessionStorage).some((k) => k.startsWith('tm-sess:') && k.includes('/kept.html') && sessionStorage.getItem(k).includes('Berry'))")
    tab.evaluate(MARK)
    next_pass("kept.html")
    eq("a shell page keeps its look across a pass written over it, in the same tab (spec 7, 17; criterion 7)",
       lambda: (tab.wait(NEW), tab.frame().evaluate("[document.documentElement.dataset.vdPalette, document.body.dataset.vdPass]"))[1], ["Berry", "2"])
    server.stop()
    eq("a stopped server is said at the window's top (spec 17; criterion 17)", lambda: tab.wait(TOP, 5), STOPPED)
    tab.evaluate(MARK)
    server.start()
    eq("the page comes back with its look once the server does, in the same tab (spec 7, 17; criterion 7)",
       lambda: (tab.wait("document.getElementById('tm-top').hidden && (%s)" % NEW, 10), tab.frame().evaluate("document.documentElement.dataset.vdPalette"))[1], "Berry")
    tab.evaluate(MARK)
    bump("kept.html")
    eq("the viewer opens its stream again after a restart (spec 17; R4)",
       lambda: [tab.wait(NEW, 5), tab.evaluate("heard.filter((h) => h[0] === 'made').length")], [True, 2])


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
           lambda: [tab.wait(TOP, 5), (time.sleep(3), tab.evaluate("heard.filter((h) => h[0] === 'made').length"))[1]], [NO_LIVE, 1])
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
    tab.click(*f.at("h1"))  # the user's activation, which a click in the frame gives the viewer: probed 2026-11-29
    f.evaluate("(() => { const s = document.getElementById('vd-ver-select'); s.value = 'layout-2.html'; s.dispatchEvent(new Event('change')); return 1; })()")
    eq("the version picker inside the frame lands the viewer on the chosen pass (spec 5, 6, 17; criterion 5)",
       lambda: [tab.wait("location.pathname === '/layout-2.html' && !!document.getElementById('tm-frame')", 10), tab.frame().evaluate("location.pathname.endsWith('/layout-2.html')")],
       [True, True])

    tab = asked_away(b)
    eq("a page-initiated navigation without the user's activation keeps the viewer on its page, frames it anew and offers Open (spec 17; criterion 17)",
       lambda: (tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW, 10),
                [tab.evaluate("location.pathname"), tab.evaluate(BAR), tab.frame().evaluate("location.pathname.endsWith('/plain.html')")])[1],
       ["/plain.html", [False, "This page asked to open other.html", ["Open", "Dismiss"]], True])
    press(tab, "#tm-bar-acts button:first-child")
    eq("Open goes to the page the frame asked for (spec 17)", lambda: tab.wait("location.pathname === '/other.html'", 10), True)

    tab = asked_away(b)
    tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW, 10)
    press(tab, "#tm-bar-acts button:last-child")
    eq("Dismiss closes the offer (spec 17)", lambda: tab.wait("document.getElementById('tm-bar').hidden"), True)

    tab = visit(b, server.url + "/plain.html")
    f = tab.frame()
    tab.evaluate(MARK)
    f.evaluate("parent.postMessage({ tm: 1, t: 'ready', page: '/other.html' }, '*'); 1")
    tab.wait("(%s) && document.getElementById('tm-bar-text').textContent" % NEW, 10)
    tab.frame()
    eq("Open stays at this address for a page name that starts with a slash, never another site (spec 17)",
       lambda: (press(tab, "#tm-bar-acts button:first-child"),
                tab.wait("location.host === %s && location.pathname === '/other.html'" % json.dumps("127.0.0.1:%d" % server.port), 10))[1], True)


def panes(b):
    tab = visit(b, server.url + "/plain.html")
    tab.frame().evaluate("location.href = 'https://example.com/'; 1")
    eq("a frame that tries to open another site is replaced by the stopped pane (spec 17; criterion 17)", lambda: tab.wait(PANE, 5),
       [OFFSITE, ["Reload page"], "/gallery/", False])

    tab = restarted(b, server.url + "/plain.html", HEARD)
    tab.wait("heard.some((h) => h[0] === 'open')")
    server.stop()
    other = Server(ROOT2, port=server.port)
    try:
        other.start()
        eq("a viewer whose port another project's server took shows the project pane (spec 17; criterion 34)", lambda: tab.wait(PANE, 10),
           [ELSEWHERE, ["Reload page"], None, False])
    finally:
        other.stop()
        server.start()


def bfcache(b):
    tab = visit(b, server.url + "/plain.html")
    tab.frame()
    tab.evaluate(MARK)
    tab.evaluate("dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true })); 1")
    eq("a pageshow from the back-forward cache rebuilds the frame on the viewer's page (spec 17; R18)", lambda: tab.wait(NEW, 5), True)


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
           lambda: tab.wait("navigator.serviceWorker.getRegistrations().then((all) => all.length === 0)", 5), True)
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
                events_stand_in, forged_res, stale_res, filters, storing, bounce, changes, checked_badge, kept_look, no_live, navigation, panes, bfcache,
                workers, keys)
finally:
    server.stop()
if bad:
    print("FAIL viewer.test.sh (%d failed)" % len(bad), flush=True)
    sys.exit(1)
print("PASS viewer.test.sh", flush=True)
PY
exit $?
