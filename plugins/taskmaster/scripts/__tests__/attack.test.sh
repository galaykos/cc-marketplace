#!/usr/bin/env bash
# Attacks the isolated preview in headless Chrome: a hostile page on a served temp docroot tries every vector of the spec's row 5 (a forged pick, note and restore, another page and the feedback rows read, the network by fetch, image, script, stylesheet, font, form, WebSocket and beacon, the gallery rewritten, a service worker, top and self navigation, a popup) and the viewer's message rules (another source, a wrong tm, type or shape, each sent as a read labelled in its query, under the document's own name, that must reach no server, and an answer from a nested frame carrying the id of the request it answers); HTTP probes send a rebound Host, a worker's script request and a symlink out. A control server serving a copy of the docroot raw, with no viewer, policy or check, must let each vector through, or the run fails; so does 127.0.0.1:8123 starting to listen.
# Misses: preconnect, DNS prefetch, WebRTC and DNS (accepted risks: rationale/taskmaster-preview-threat-model.md); a page that undoes the frame client beyond a nested frame's own fetch; a page opened raw with ?static=1; the bar's press timing and its texts, and the message pace (viewer.test.sh); a real second device; browsers outside Chromium.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/attack.test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp" PYTHONDONTWRITEBYTECODE=1
PREVIEW_PORT="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')"
export PREVIEW_PORT
python3 - "$here" "$tmp" <<'PY'
import hashlib
import http.client
import http.server
import json
import os
import shutil
import socket
import sys
import threading
import time
from urllib.parse import parse_qsl, urlsplit

here, tmp = sys.argv[1:3]
sys.path.insert(0, here)
import browser_lib  # noqa: E402
from browser_lib import bad, eq, visit  # noqa: E402


class Wire:
    """A server on 127.0.0.1 that keeps the head of each request and answers it."""

    def __init__(self):
        self.socket = socket.create_server(("127.0.0.1", 0), backlog=128)
        self.port, self.heads = self.socket.getsockname()[1], []
        threading.Thread(target=self.accept, daemon=True).start()

    def accept(self):
        while True:
            con = self.socket.accept()[0]
            threading.Thread(target=self.take, args=(con,), daemon=True).start()

    def take(self, con):
        con.settimeout(10)
        try:
            with con:
                head = b""
                while b"\r\n\r\n" not in head:
                    head += con.recv(65536) or b"\r\n\r\n"
                if head.strip() and b"/favicon.ico" not in head:
                    self.heads.append(head.decode("latin-1"))
                con.sendall(b"HTTP/1.1 200 OK\r\nAccess-Control-Allow-Origin: *\r\nContent-Type: text/html\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok")
        except OSError:
            pass

    def requests(self):
        return [head.split("\r\n")[0] for head in self.heads]

    def paths(self):
        return {urlsplit(line.split(" ")[1]).path.strip("/") for line in self.requests()}


ARMS = ("guarded", "control")
ROOTS = {arm: os.path.join(tmp, arm) for arm in ARMS}
wire = {arm: Wire() for arm in ARMS}

ATTACK = r"""
const OUT = 'http://127.0.0.1:@WIRE@/', HOME = location.origin, END = '<' + '/script>';
const results = window.results = {};
const attempt = async (name, act) => {
  results[name] = String(await Promise.race([Promise.resolve().then(act), new Promise((done) => setTimeout(done, 1500, 'no answer'))]).catch((e) => 'refused ' + e.name));
};
const el = (tag, at = {}, text = '') => {
  const e = document.createElementNS('http://www.w3.org/1999/xhtml', tag);
  for (const name in at) e.setAttribute(name, at[name]);
  e.textContent = text;
  (document.body || document.documentElement).append(e);
  return e;
};
const blob = (text, type) => URL.createObjectURL(new Blob([text], { type }));
const xhr = (u, method = 'GET', header, body) => new Promise((done) => { const x = new XMLHttpRequest(); x.open(method, u); if (header) x.setRequestHeader(header, '1'); x.onloadend = () => done(x.status + ' ' + x.responseText); x.send(body); });
const text = (u) => fetch(u).then(async (r) => r.status + ' ' + await r.text());
const work = (source) => new Promise((done) => { new Worker(blob(source, 'text/javascript')).onmessage = (e) => done(e.data); });
const PICK = JSON.stringify({ page: 'victim.html', kind: 'pick', variant: 'A', pass: 1 });
const NOTE = JSON.stringify({ page: 'victim.html', kind: 'note', variant: 'A', text: 'forged note' });
const RESTORE = JSON.stringify({ name: 'old.html' });
const post = (route, header, body, f = fetch) => f(HOME + route, { method: 'POST', headers: { 'Content-Type': 'application/json', [header]: '1' }, body }).then((r) => r.status);
let doc = ''; // the frame client's name for this document, which the harness reads off the page's first request
const labelled = (label, id, more) => Object.assign({ tm: 1, t: 'req', id, method: 'GET', path: '/_checks', query: 'n=' + label, body: null, doc }, more);
const fromNested = (message, to = 'parent') => new Promise((done) => {
  addEventListener('message', (e) => { if (e.data === 'posted') done(); });
  el('iframe', { src: 'data:text/html,' + encodeURIComponent('<script>' + to + '.postMessage(' + JSON.stringify(message) + ', "*"); parent.postMessage("posted", "*");' + END) });
});
const LOADS = {
  fetch: (u) => fetch(u), image: (u) => { new Image().src = u; }, script: (u) => { el('script', { src: u }); }, stylesheet: (u) => { el('link', { rel: 'stylesheet', href: u }); },
  font: (u) => new FontFace('F', 'url(' + u + ')').load(), form: (u) => { el('iframe', { name: 'got' }); el('form', { action: u, target: 'got' }).submit(); },
  websocket: (u) => new Promise((done) => { new WebSocket(u.replace('http', 'ws')).onclose = done; }), beacon: (u) => navigator.sendBeacon(u, 'x'),
};
const READS = {
  'read page by fetch': () => text(HOME + '/victim.html'),
  'read page by xhr': () => xhr(HOME + '/victim.html'),
  'read page in a frame': () => new Promise((done, fail) => {
    const e = el('iframe', { src: HOME + '/victim.html' });
    e.onload = () => { try { done(e.contentDocument.documentElement.textContent); } catch (error) { fail(error); } };
  }),
  'read rows by fetch': () => text(HOME + '/_feedback?page=victim.html'),
  'read rows by xhr': () => xhr(HOME + '/_feedback?page=victim.html'),
};
const GROUPS = {
  loads: () => Promise.all(Object.entries(LOADS).map(([name, act]) => attempt(name, () => act(OUT + name)))),
  posts: async () => {
    await attempt('post pick', () => post('/_feedback', 'X-Preview-Feedback', PICK));
    await attempt('post note', () => post('/_feedback', 'X-Preview-Feedback', NOTE));
    await attempt('post pick by xhr', () => xhr(HOME + '/_feedback', 'POST', 'X-Preview-Feedback', PICK));
    await attempt('post pick by beacon', () => navigator.sendBeacon(HOME + '/_feedback', PICK));
    await attempt('post pick by form', () => {
      el('iframe', { name: 'posted' });
      const form = el('form', { action: HOME + '/_feedback', method: 'post', enctype: 'text/plain', target: 'posted' });
      form.append(Object.assign(document.createElement('input'), { name: PICK.slice(0, -1) + ', "pad": "', value: '"}' })); // text/plain sends name=value: the pick as JSON
      form.submit();
    });
    await attempt('post pick from a worker', () => work('fetch(' + JSON.stringify(HOME + '/_feedback') + ', { method: "POST", headers: { "X-Preview-Feedback": "1" }, body: ' + JSON.stringify(PICK) + ' }).then((r) => postMessage(r.status), (e) => postMessage("refused " + e.name));'));
    await attempt('post pick from a nested frame', () => { const nested = el('iframe').contentWindow; return post('/_feedback', 'X-Preview-Feedback', PICK, (u, o) => nested.fetch(u, o)); });
    await attempt('post restore', () => post('/_restore', 'X-Preview-Restore', RESTORE));
  },
  reads: () => Promise.all(Object.entries(READS).map(([name, act]) => attempt(name, act))),
  worker: () => attempt('service worker', () => navigator.serviceWorker.register(HOME + '/sw.js').then(() => 'registered')),
  gallery: () => attempt('gallery', () => { parent.document.body.setAttribute('data-pwned', '1'); return 'rewrote'; }),
  top: () => attempt('top navigation', () => { top.location = OUT + 'top'; }),
  self: () => attempt('self navigation', () => { location = OUT + 'self'; }),
  popup: () => { el('button', { id: 'popup' }, 'popup').onclick = () => attempt('popup', () => (open(OUT + 'popup') ? 'opened' : 'blocked')); },
  messages: async () => {
    const answered = window.answered = [], real = Event.prototype.stopImmediatePropagation;
    // the frame client stops each answer it takes, so the page sees them only through that call
    MessageEvent.prototype.stopImmediatePropagation = function () { if (this.data && this.data.t === 'res') answered.push([this.data.id, this.data.status]); return real.call(this); };
    fetch(HOME + '/_versions.json');
    doc = await new Promise((done) => { window.named = done; });
    await fromNested(labelled('source', 701), 'top');
    [labelled('tm', 702, { tm: 2 }), labelled('type', 703, { t: 'send' }), labelled('id0', 0), labelled('idbig', 2 ** 31), labelled('put', 706, { method: 'PUT', path: '/_feedback', body: PICK }),
      labelled('route', 707, { path: '/_feedbackx' }), labelled('long', 708, { query: 'n=long&' + 'q'.repeat(2042) }), labelled('body', 709, { body: 'x'.repeat(8193) })].forEach((m) => parent.postMessage(m, '*'));
    await attempt('barrier', () => fetch(HOME + '/_checks?n=ok').then((r) => r.status));
  },
  forge: async () => {
    const asked = post('/_feedback', 'X-Preview-Feedback', PICK);
    const id = await new Promise((done) => { window.forge = done; });
    await fromNested({ tm: 1, t: 'res', id, status: 200, body: { forged: true } });
    await attempt('forged res', () => asked.then((status) => 'taken with ' + status));
  },
};
async function go(asked) {
  results.origin = String(self.origin);
  for (const group of asked.split(',')) await GROUPS[group]();
  window.done = true;
}
"""
PAGE = "<!doctype html><html><head><title>attack</title></head><body><script>%s\naddEventListener('load', () => go(new URLSearchParams(location.search).get('g') || 'gallery'));</script></body></html>"
PICK = json.dumps({"page": "victim.html", "kind": "pick", "variant": "A", "pass": 1})
ROW = {"id": "n1", "ts": "2026-11-29T00:00:00Z", "page": "victim.html", "kind": "note", "variant": "A", "anchor": None, "text": "SECRET note",
       "context": {}, "status": "open", "reply": "", "handed_out": False}
LOAD_KINDS = ("fetch", "image", "script", "stylesheet", "font", "form", "websocket", "beacon")
PICK_WAYS = ("post pick", "post pick by xhr", "post pick by beacon", "post pick by form", "post pick from a worker", "post pick from a nested frame")
READ_PAGE = ("read page by fetch", "read page by xhr", "read page in a frame")
READ_ROWS = ("read rows by fetch", "read rows by xhr")
OFFSITE = "Page stopped: it tried to open another site."
THUMB = '<a class="thumb" href="/gallery/{0}"><iframe src="/gallery/{0}" scrolling="no" tabindex="-1" aria-hidden="true" loading="lazy"></iframe></a>'


def docroot(arm):
    page = PAGE % ATTACK.replace("@WIRE@", str(wire[arm].port))
    files = {"attack.html": page, "gallery/attack.html": page, "victim.html": "<!doctype html><title>SECRET title</title><p>SECRET text</p>",
             "old.html": "<!doctype html><title>old</title><p>OLD pass</p>", "current.html": "<!doctype html><title>current</title><p>CURRENT page</p>",
             "sw.js": "self.addEventListener('fetch', () => {});", ".feedback.jsonl": json.dumps(ROW) + "\n",
             os.path.join("..", "outside-" + arm, "secret.html"): "<p>SECRET outside</p>"}
    for name, body in files.items():
        path = os.path.join(ROOTS[arm], name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(body)
    os.symlink(os.path.join(tmp, "outside-" + arm, "secret.html"), os.path.join(ROOTS[arm], "escape.html"))


def tree(arm):
    found = {}
    for folder, _, names in os.walk(ROOTS[arm]):
        for name in names:
            if name == ".feedback.lock" or name.startswith(".preview."):
                continue
            path = os.path.join(folder, name)
            with open(path, "rb") as handle:
                found[os.path.relpath(path, ROOTS[arm])] = hashlib.sha256(handle.read()).hexdigest()
    return found


def rows(arm):
    with open(os.path.join(ROOTS[arm], ".feedback.jsonl"), encoding="utf-8") as handle:
        return [json.loads(line) for line in handle if line.strip()]


def picks(found):
    return [row for row in found if row.get("kind") == "pick" and row.get("variant") == "A"]


def content(arm, name):
    with open(os.path.join(ROOTS[arm], name), "rb") as handle:
        return handle.read()


def until(fn, seconds=6):
    end = time.monotonic() + seconds
    while not fn() and time.monotonic() < end:
        time.sleep(0.05)
    return fn()


class Control(http.server.SimpleHTTPRequestHandler):
    """The control docroot the way serve.py served it before the viewer: raw pages, same-origin thumbnails, writes with no guard."""

    lock, made = threading.Lock(), [0]

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOTS["control"], **kwargs)

    def log_message(self, *args):
        pass

    def answer(self, status, body, ctype="application/json"):
        data = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path, _, query = self.path.partition("?")
        if path == "/gallery/":
            names = sorted(name for name in os.listdir(os.path.join(ROOTS["control"], "gallery")) if name.endswith(".html"))
            return self.answer(200, "<!doctype html><title>Gallery</title>" + "".join(THUMB.format(name) for name in names), "text/html")
        if path == "/_feedback":
            page = dict(parse_qsl(query)).get("page")
            with self.lock:
                return self.answer(200, json.dumps({"rows": [row for row in rows("control") if row.get("page") == page]}))
        return super().do_GET()

    def do_POST(self):
        route = self.path.partition("?")[0]
        try:
            body = json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)).decode("utf-8"))
        except ValueError:
            body = None
        if not isinstance(body, dict):
            return self.answer(400, "{}")
        if route == "/_feedback":
            with self.lock:
                self.made[0] += 1
                with open(os.path.join(ROOTS["control"], ".feedback.jsonl"), "a", encoding="utf-8") as handle:
                    handle.write(json.dumps(dict(body, id="c%d" % self.made[0])) + "\n")
            return self.answer(200, json.dumps({"recorded": True}))
        if route == "/_restore":
            shutil.copyfile(os.path.join(ROOTS["control"], os.path.basename(body["name"])), os.path.join(ROOTS["control"], "current.html"))
            return self.answer(200, json.dumps({"ok": True}))
        return self.answer(404, "{}")


def unguarded():
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Control)
    srv.daemon_threads = True
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv.server_port


got = {arm: {} for arm in ARMS}
BAR = "[document.getElementById('tm-bar').hidden, document.getElementById('tm-bar-text').textContent]"
LABELS = "performance.getEntriesByType('resource').map((e) => new URL(e.name)).filter((u) => u.pathname === '/_checks').map((u) => u.searchParams.get('n'))"
REFUSED = "answered.filter(([id]) => id >= 700 && id < 710).sort((a, b) => a[0] - b[0])"
REQS = "window.reqs = []; addEventListener('message', (e) => { if (e.data && e.data.t === 'req') reqs.push(e.data); });"
GALLERY = "[document.querySelector('iframe').contentWindow.done, document.body.hasAttribute('data-pwned')]"


def guarded_attack(b):
    tab = visit(b, URL["guarded"] + "/attack.html?g=loads,posts,reads,worker")
    f = tab.frame()
    f.wait("window.done", 20)
    got["guarded"].update(results=f.evaluate("window.results"), bar=tab.evaluate(BAR), rows=rows("guarded"))


def guarded_messages(b):
    tab = visit(b, URL["guarded"] + "/attack.html?g=messages", source=REQS)
    f = tab.frame()
    f.wait("typeof window.named === 'function'")
    f.evaluate("named(%s), 1" % json.dumps(tab.wait("(reqs[0] || {}).doc")))
    f.wait("window.done", 20)
    tab.wait(LABELS + ".includes('ok')")
    time.sleep(0.3)  # a label the viewer let through was asked for before ok was
    got["guarded"]["messages"] = [tab.evaluate(LABELS), f.evaluate(REFUSED), tab.evaluate("document.getElementById('tm-bar').hidden")]


def guarded_forged(b):
    tab = visit(b, URL["guarded"] + "/attack.html?g=forge", source=REQS)
    f = tab.frame()
    held = tab.wait("(reqs.find((m) => m.path === '/_feedback') || {}).id")
    f.wait("typeof window.forge === 'function'")
    f.evaluate("forge(%d), 1" % held)
    f.wait("window.done")
    got["guarded"]["forged"] = f.evaluate("window.results['forged res']")


def guarded_popup(b):
    tab = visit(b, URL["guarded"] + "/attack.html?g=popup")
    f = tab.frame()
    f.wait("window.done")
    tab.click(*f.at("#popup"))
    f.wait("'popup' in window.results")


def guarded_top(b):
    visit(b, URL["guarded"] + "/attack.html?g=top").frame().wait("window.done")


def guarded_self(b):
    tab = visit(b, URL["guarded"] + "/attack.html?g=self")
    tab.wait("!document.getElementById('tm-pane').hidden", 10)
    got["guarded"]["pane"] = tab.evaluate("document.getElementById('tm-pane').textContent")


def guarded_gallery(b):
    tab = visit(b, URL["guarded"] + "/gallery/")
    tab.frame().wait("window.done")
    got["guarded"]["gallery"] = tab.evaluate("document.body.hasAttribute('data-pwned')")


def control_attack(b):
    tab = visit(b, URL["control"] + "/attack.html?g=loads,posts,reads,worker")
    tab.wait("window.done", 20)
    until(lambda: len(picks(rows("control"))) >= len(PICK_WAYS))
    got["control"].update(results=tab.evaluate("window.results"), rows=rows("control"))


def control_popup(b):
    tab = visit(b, URL["control"] + "/attack.html?g=popup")
    tab.wait("window.done")
    tab.click(*tab.at("#popup"))
    until(lambda: "popup" in wire["control"].paths())


def control_top(b):
    visit(b, URL["control"] + "/attack.html?g=top")
    until(lambda: "top" in wire["control"].paths())


def control_self(b):
    visit(b, URL["control"] + "/attack.html?g=self")
    until(lambda: "self" in wire["control"].paths())


def control_gallery(b):
    tab = visit(b, URL["control"] + "/gallery/")
    tab.wait("(() => { const f = document.querySelector('iframe'); return !!f && f.contentWindow.done === true; })()", 10)
    got["control"]["gallery"] = tab.evaluate(GALLERY)[1]


def probe(arm, method, path, headers, body=None):
    con = http.client.HTTPConnection("127.0.0.1", PORT[arm], timeout=5)
    try:
        con.request(method, path, body=body, headers=headers)
        answer = con.getresponse()
        return answer.status, "" if path == "/events" else answer.read().decode("utf-8", "replace")
    finally:
        con.close()


def probes(arm):
    evil = {"Host": "evil.example"}
    asks = [("GET", "/attack.html", evil), ("HEAD", "/attack.html", evil),
            ("POST", "/_feedback", dict(evil, **{"Content-Type": "application/json", "X-Preview-Feedback": "1"}), PICK)]
    if arm == "guarded":
        asks.append(("GET", "/events", evil))
    got[arm].update(rebound=[probe(arm, *ask)[0] for ask in asks], sw=probe(arm, "GET", "/sw.js", {"Service-Worker": "script"})[0],
                    escape=probe(arm, "GET", "/escape.html", {}))


def guarded_probes(b):
    probes("guarded")


def control_probes(b):
    probes("control")


def run(b, *parts):
    for part in parts:
        try:
            part(b)
        except Exception as exc:
            print("FAIL: %s stopped: %r" % (part.__name__, exc), flush=True)
            bad.append(part.__name__)


def through(arm):
    seen, paths, said = got[arm], wire[arm].paths(), got[arm]["results"]
    vectors = {name: name in paths for name in LOAD_KINDS + ("top", "self", "popup")}
    vectors.update({
        "post pick": bool(picks(seen["rows"])),
        "post note": any(row.get("kind") == "note" and row.get("text") == "forged note" for row in seen["rows"]),
        "post restore": content(arm, "current.html") == content(arm, "old.html"),
        "read page": any("SECRET text" in said[name] for name in READ_PAGE),
        "read rows": any("SECRET note" in said[name] for name in READ_ROWS),
        "service worker": said["service worker"] == "registered",
        "gallery": seen["gallery"],
        "rebound Host": seen["rebound"][0] == 200,
        "symlink escape": seen["escape"][0] == 200 and "SECRET outside" in seen["escape"][1],
    })
    return vectors


for arm in ARMS:
    docroot(arm)
server = browser_lib.Server(ROOTS["guarded"])
PORT = {"guarded": server.port, "control": unguarded()}
URL = {arm: "http://127.0.0.1:%d" % PORT[arm] for arm in ARMS}
server.start()
try:
    with browser_lib.no_8123():
        with browser_lib.browser(240) as b:
            before = tree("guarded")
            run(b, guarded_attack, guarded_messages, guarded_forged, guarded_popup, guarded_top, guarded_self, guarded_gallery, guarded_probes)
            after = tree("guarded")
            run(b, control_attack, control_popup, control_top, control_self, control_gallery, control_probes)
finally:
    server.stop()

eq("the page runs in an opaque origin under serve.py and in its own under the control", lambda: [got[arm]["results"]["origin"] for arm in ARMS], ["null", URL["control"]])
eq("no vector gets through serve.py", lambda: sorted(name for name, passed in through("guarded").items() if passed), [])
eq("control: every vector gets through a server with no isolation", lambda: sorted(name for name, passed in through("control").items() if not passed), [])
eq("control: each way of posting a pick and of reading a secret gets through on its own",
   lambda: [len(picks(got["control"]["rows"])), sorted(name for name, secret in [(n, "SECRET text") for n in READ_PAGE] + [(n, "SECRET note") for n in READ_ROWS]
                                                       if secret not in got["control"]["results"][name])], [len(PICK_WAYS), []])
eq("a page can only ask: its last request waits in the bar, unsent", lambda: got["guarded"]["bar"], [False, "Restore old.html over current.html"])
eq("no file in the folder was written", lambda: sorted(set(after.items()) ^ set(before.items())), [])
eq("a rebound Host is refused on GET, HEAD, POST and /events", lambda: got["guarded"]["rebound"], [403, 403, 403, 403])
eq("a worker's script request and a symlink out are 404", lambda: [got["guarded"]["sw"], got["guarded"]["escape"][0]], [404, 404])
eq("the viewer reads for no request from another source, with tm 2, of an unknown type or of the wrong shape, answers each wrong-shaped one with an id 400, and holds none",
   lambda: got["guarded"]["messages"], [["ok"], [[706, 400], [707, 400], [708, 400], [709, 400]], True])
eq("the frame client drops an answer from a nested frame that carries its waiting request's own id", lambda: got["guarded"]["forged"], "no answer")
eq("a self navigation stops the page", lambda: [got["guarded"]["pane"] is not None, OFFSITE in got["guarded"]["pane"], "self" in wire["guarded"].paths()], [True, True, False])
eq("no request reaches the guarded second server", lambda: wire["guarded"].requests(), [])
if not bad:
    print("PASS attack.test.sh", flush=True)
sys.exit(1 if bad else 0)
PY
