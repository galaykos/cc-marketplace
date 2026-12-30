#!/usr/bin/env bash
# Drives the viewer in headless Chrome on a served temp docroot: every kind of page framed with frame.js first, the bar and the focus a page takes, the messages it acts on, reload and snapshots, a page's storage on the server (the outbox, refusals, the move-in, tabs) and in a LAN browser, its declared commands (the strip, Refresh data, the Data panel, the bar's status line, the interval), picks, actions, notes, threads, hosts, links, versions and restores, the gallery, and the contract's states at 1280 and 375 px; browser_lib.py's exit 4 where no browser starts.
# Misses: a hostile page (attack.test.sh), a gallery thumbnail's page taking the focus by itself, which Chrome refuses (the case's own script, run in the gallery, makes the take), what an allowed host's file does, a real second device, what a screen reader says, a page behind an open alert() or print dialog, a page that never stops computing, browsers outside Chromium; a window that really loses and gets the focus, but for a tab in front of it (document.hasFocus is faked, and the viewer kept from hearing of a lost one); a scroll by a scrollbar, which headless Chrome hides.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/viewer.test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export TMPDIR="$tmp" PYTHONDONTWRITEBYTECODE=1 XDG_CACHE_HOME="$tmp/.cache"
unset DESIGN_KIT_PORT DESIGN_KIT_OPEN DESIGN_KIT_OPENER

cat > "$tmp/viewer.py" <<'PY'
import base64, calendar, contextlib, http.client, http.server, importlib.util, io, json, os, re, shutil, signal, socket, struct, subprocess, sys, threading, time, wave, zlib
from urllib.parse import quote, unquote

here, ROOT = sys.argv[1:3]
sys.path.insert(0, os.path.join(here, "__tests__"))
import browser_lib
from browser_lib import FONT, TRY, WRITES, Server, bad, eq, visit

m = browser_lib.check.m  # serve.py
_film = importlib.util.spec_from_file_location("film", os.path.join(here, "film.py")); film = importlib.util.module_from_spec(_film); _film.loader.exec_module(film)

def put(name, body):
    path = os.path.join(ROOT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(body if isinstance(body, bytes) else body.encode())

EARLY = "<script>window.early = window.__designKitFrame</script>"
def page(name, title="fixture", head=EARLY, body=""):
    put(name, "<!doctype html><html lang=\"en\"><head><title>%s</title>%s</head><body><h1>%s</h1>%s</body></html>" % (title, head, title, body))

def png():
    chunk = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 0, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(b"\0\0")) + chunk(b"IEND", b"")

def wav():
    out = io.BytesIO()
    with wave.open(out, "wb") as w:
        w.setnchannels(1); w.setsampwidth(1); w.setframerate(8000); w.writeframes(b"\x80" * 800)
    return out.getvalue()

OWN, BOARD, KIT_TEXT = "motion/a;b, c ü/", "boards/fixture.html", "data-design-kit-frame"
KINDS = (
    ("boards", BOARD, None), ("decks", "decks/fixture.html", None), ("artifacts", "artifacts/fixture.html", None), ("previews", "previews/fixture.html", None),
    ("motion", "motion/one/index.html", None), (".htm", "decks/old.htm", None), ("a folder's index", "motion/one/index.html", "/motion/one/"), ("a folder's index asked with %2f", "motion/one/index.html", "/motion/one%2f"),
    ("a folder's index.htm", "motion/two/index.htm", "/motion/two/"), ("a page with no head", "artifacts/nohead.html", None),
    ("a head inside a script and a textarea", "artifacts/nested.html", None), ("a page holding the text " + KIT_TEXT, "artifacts/saved.html", None),
)
for name in (BOARD, "decks/fixture.html", "artifacts/fixture.html", "previews/fixture.html", "motion/one/index.html", "decks/old.htm", "motion/two/index.htm"):
    page(name)
put("artifacts/nohead.html", "<h1>fixture</h1>" + EARLY)
put("artifacts/nested.html", "<!doctype html><html><script>const s = '<head>';</script>" + EARLY + "<textarea><head></textarea><h1>fixture</h1>")
page("artifacts/saved.html", head="<!-- %s --><script %s>window.saved = 1</script>%s" % (KIT_TEXT, KIT_TEXT, EARLY))
put("artifacts/markup.html", "<title>&lt;img src=x onerror=alert(1)&gt; &amp; &quot;two&quot;</title><h1>markup</h1>")
page("artifacts/long.html", title="A quarterly review of every office and its revenue, with the notes of the third quarter and what comes next")
page(OWN + "index.html", head='<style>@font-face { font-family: F; src: url(f.ttf) }</style><script src="s.js"></script><script type="module" src="sub/m.js"></script>', body='<img src="i.png"><audio src="a.wav" preload="auto"></audio>')
for name, body in (("s.js", "window.script = 1"), ("sub/m.js", "import { two } from './n.js'; window.module = two"), ("sub/n.js", "export const two = 2"), ("f.ttf", FONT), ("i.png", png()), ("a.wav", wav()), ("d.json", '{"three": 3}')):
    put(OWN + name, body)
put("shots/one.png", png())
page("reviews/r.html", body='<img src="../shots/one.png">')
page("decks/loads.html", head='<script src="s.js"></script>', body='<img src="../shots/one.png">')
put("decks/s.js", "window.script = 1")
page("decks/sized.html", head="<script>window.sized = [innerWidth, innerHeight]</script>")
page("motion/top/index.html", head="<script>if (parent === window) new Image().src = 'ran.png'</script>")
page("artifacts/bridge.html", head="<script>window.printed = 0; addEventListener('beforeprint', () => printed++)</script>", body="<iframe srcdoc=\"<script>onmessage = (e) => parent.parent.postMessage(e.data, '*')</script>\"></iframe>")
NOTED = "artifacts/noted.html"
def noted_page():
    page(NOTED, title="noted", body='<script>document.documentElement.dataset.theme = "sepia"</script><button id="one" onclick="window.pressed = 1">One</button> <input id="field"> <a id="far" href="/decks/old.htm?static=1#/2">far</a>')
noted_page()

def versioned(slug, n, changed=False, body=lambda v: ""):
    """The artifact slug with versions 1 to n on disk and in its ledger, its live page version n's; with changed, a live page titled live and the slug marked changed."""
    shutil.rmtree(os.path.join(ROOT, "artifacts", ".versions", slug), ignore_errors=True)
    for v in range(1, n + 1):
        page("artifacts/.versions/%s/v%d.html" % (slug, v), title="version %d" % v, body=body(v))
    put("artifacts/%s.versions.json" % slug, json.dumps({"slug": slug, "versions": [{"v": v, "date": "2026-11-%02dT05:46:25+00:00" % v, "bytes": 1024 * v, "sha256": "0" * 64, "source": False} for v in range(1, n + 1)]}))
    mark = "artifacts/.versions/%s.changed" % slug
    if changed:
        put(mark, json.dumps({"session": "s", "date": "2026-11-27T00:00:00+00:00"}))
        page("artifacts/%s.html" % slug, title="live")
    else:
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(ROOT, mark))
        page("artifacts/%s.html" % slug, title="version %d" % n, body=body(n))

def unversioned(slug):
    shutil.rmtree(os.path.join(ROOT, "artifacts", ".versions", slug), ignore_errors=True)
    for name in ("artifacts/.versions/%s.changed" % slug, "artifacts/%s.versions.json" % slug, "artifacts/%s.html" % slug):
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(ROOT, name))
    with contextlib.suppress(OSError):
        os.rmdir(os.path.join(ROOT, "artifacts", ".versions"))

def bundled(slug, *bodies):
    """The artifact slug bundled from artifacts/.src/<slug>/index.html once per body: versions that keep a copy of their source."""
    src = os.path.join(ROOT, "artifacts", ".src", slug)
    for body in bodies:
        put("artifacts/.src/%s/index.html" % slug, '<!doctype html><html lang="en"><head><title>%s</title></head><body><h1>%s</h1></body></html>' % (slug, body))
        subprocess.run([sys.executable, "-I", os.path.join(here, "artifact-bundle.py"), src, "--out-dir", os.path.join(ROOT, "artifacts"), "--json"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def unbundled(slug):
    """unversioned(slug), with its source folder, its lock and the docroot's restore ledger gone too."""
    unversioned(slug)
    shutil.rmtree(os.path.join(ROOT, "artifacts", ".src", slug), ignore_errors=True)
    for name in ("artifacts/.versions/%s.lock" % slug, "restores.jsonl", ".restores.lock"):
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(ROOT, name))
    for folder in (".src", ".versions"):
        with contextlib.suppress(OSError):
            os.rmdir(os.path.join(ROOT, "artifacts", folder))

def led(slug):
    """(v, the version it was restored from or None) for each entry of the slug's ledger."""
    with open(os.path.join(ROOT, "artifacts", "%s.versions.json" % slug), encoding="utf-8") as fh:
        return [(e["v"], e.get("from")) for e in json.load(fh)["versions"]]

page("artifacts/copies.html", body="""<button id="clip" onclick="navigator.clipboard.writeText('by clipboard').then(() => { window.said = 'copied'; }, (e) => { window.said = e.name; })">clip</button>
<button id="exec" onclick="const t = document.createElement('textarea'); t.value = 'by execCommand'; document.body.append(t); t.select(); window.said = document.execCommand('copy'); t.remove()">exec</button>
<a id="data" download="data.txt" href="data:text/plain,x">data</a> <a id="blob" download="blob.txt">blob</a><script>document.querySelector('#blob').href = URL.createObjectURL(new Blob(['y']))</script>""")

def built(script, name, spec):
    """A page one of the kit's builders makes."""
    src = os.path.join(os.path.dirname(ROOT), os.path.basename(name) + ".spec." + ("json" if spec[0] == "{" else "md"))
    with open(src, "w") as fh:
        fh.write(spec)
    subprocess.run([sys.executable, os.path.join(here, script), src, "--out", os.path.join(ROOT, name)], cwd=os.path.dirname(ROOT), check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

DECK, PICKS, OLD = "decks/slides.html", "boards/my, picks.html", "boards/old.html"
built("deck-build.py", DECK, "# Review\n\n## One\n\n- a\n\n## Two\n\n- b\n\n## Three\n\n- c\n")
for board in (PICKS, OLD):
    built("board-build.py", board, json.dumps({"title": "Checkout", "brief": "errors", "device": "phone", "boards": [{"title": t, "tradeoff": "wide", "body": "<h1>%s</h1>" % t} for t in ("One", "Two")]}))

asked = []

class Far(m.Handler):
    """serve.py as a LAN peer meets it: not this machine's address, and no Sec-Fetch header, which a browser sends to a trustworthy address only."""
    root, state = ROOT, {"version": 0, "last": time.monotonic(), "streams": 0}

    def setup(self):
        super().setup()
        self.client_address = ("192.0.2.7", 50000)

    def parse_request(self):
        parsed = super().parse_request()
        if parsed:
            asked.append(unquote(self.path))
            for name in [n for n in self.headers if n.lower().startswith("sec-fetch-")]:
                del self.headers[name]
        return parsed

def got(path):
    """The policy and the body the server answers this path with."""
    con = http.client.HTTPConnection("127.0.0.1", server.port, timeout=5)
    con.request("GET", path)
    answer = con.getresponse()
    return answer.headers["Content-Security-Policy"], answer.read()

def logged(b, tab):
    return [str((e["params"].get("entry") or {}).get("text") or e["params"])[:200] for e in b.chrome.events if e.get("sessionId") == tab.sid and e["method"] in ("Log.entryAdded", "Runtime.exceptionThrown", "Runtime.consoleAPICalled")]

SHOWN = "(() => { const e = document.querySelector('%s'); return !!e && e.checkVisibility(); })()"
STRIPS = "[...document.querySelectorAll('#strips > *')].map((s) => s.textContent)"
FOCUS = "((document.activeElement || document.body).id || document.activeElement.localName)"
H1 = "(document.querySelector('h1') || {}).textContent"

def kinds(b):
    origins = {}
    for label, name, at in KINDS:
        tab = visit(b, server.url + (at or "/" + quote(name)))
        def shown():
            origins[label] = None
            frame = tab.frame()
            origins[label] = frame.evaluate("self.origin")
            return [tab.evaluate("[document.body.dataset.page, document.querySelectorAll('#bar, #strips, #drawer, main#frame > iframe').length]"), frame.evaluate("[window.early, %s]" % H1)]
        eq("%s shows the viewer, with the client before the page's first script" % label, shown, [[name, 4], [True, "fixture"]])
    eq("frame origin is null for boards, motion, .htm and a page with no head", origins, {label: "null" for label, _, _ in KINDS})
    sizes = []
    for _ in range(8):
        sizes.append(visit(b, server.url + "/decks/sized.html").frame().evaluate("window.sized"))
    eq("a page's first script sees its frame's size, every time of 8", sizes, [[1280, 757]] * 8)

LOADED = """(async () => {
  const audio = document.querySelector('audio');
  if (!audio.readyState) await new Promise((r) => { audio.onloadedmetadata = audio.onerror = r; });
  return { script: window.script, module: window.module, font: (await document.fonts.load('12px F').catch(() => [])).map((f) => f.status), image: document.querySelector('img').naturalWidth,
    audio: audio.duration > 0, json: await fetch('d.json').then((r) => r.json()).catch((e) => e.name), gone: await fetch('gone.json').then((r) => r.status).catch((e) => e.name) };
})()"""

OWN_FILES = {"script": 1, "module": 2, "font": ["loaded"], "image": 1, "audio": True, "json": {"three": 3}, "gone": 404}

def files(b):
    image = "[document.querySelector('img').complete, document.querySelector('img').naturalWidth]"
    def framed(name):
        return visit(b, server.url + "/" + quote(name)).frame()
    def raw(name):
        tab = visit(b, server.url + "/" + quote(name) + "?static=1")
        eq("?static=1 opens %s raw, at its own address" % name, lambda: tab.evaluate("[self.origin, location.pathname.startsWith('/_c/'), location.search, document.querySelectorAll('#bar').length]"), ["null", True, "", 0])
        return tab
    for how, at in (("framed", framed), ("raw", raw)):
        eq("a page in a folder named 'a;b, c ü' loads its script, module, font, image, audio and JSON, %s, and reads a 404 for a file that is not there" % how, lambda: at(OWN + "index.html").evaluate(LOADED), OWN_FILES)
        eq("a review page shows its shots/ image, %s" % how, lambda: at("reviews/r.html").wait(image), [True, 1])
        eq("a deck loads no server file, %s" % how, lambda: at("decks/loads.html").evaluate("(async () => [window.script || 0, document.querySelector('img').naturalWidth, await fetch('../shots/one.png').then((r) => r.status, (e) => e.name)])()"), [0, 0, "TypeError"])

def bar(b):
    tab = visit(b, server.url + "/" + BOARD)
    tab.frame()
    eq("the bar holds Gallery, the title, the check result and Notes, in that order", lambda: (tab.wait("document.querySelector('#chip').textContent"), tab.evaluate("[...document.querySelectorAll('#bar a, #bar h1, #bar #chip, #bar button')].filter((e) => e.checkVisibility()).map((e) => [e.localName, e.textContent])"))[1],
       [["a", "Gallery"], ["h1", "fixture"], ["span", "Not checked"], ["button", "Notes"]])
    eq("the Gallery link opens the gallery's own address", lambda: tab.evaluate("document.querySelector('#bar a').getAttribute('href')"), "/_gallery")
    eq("Network hidden while nothing was blocked or allowed", lambda: tab.evaluate("[%s, %s]" % (SHOWN % "#network", SHOWN % "#notes")), [False, True])
    eq("the frame is sandboxed as its policy says, seeded by name, and named for a screen reader", lambda: tab.evaluate("(() => { const f = document.querySelector('iframe'); return [f.getAttribute('sandbox'), f.getAttribute('allow'), f.name, f.title, f.allowFullscreen, /^\\/_c\\/[\\w-]{22}\\.[\\w-]+\\/boards\\/fixture\\.html$/.test(f.getAttribute('src'))]; })()"),
       ["allow-scripts allow-forms allow-modals allow-downloads", "clipboard-write", '{"dk":1,"max":%d,"key_max":%d,"store":{},"data":{}}' % (m.pagedata.PAGE_UNITS, m.pagedata.KEY_UNITS), "fixture", False, True])
    eq("the viewer logs no error and no refused load", lambda: logged(b, tab), [])
    for findings, changed, want, ink in ((0, 0, "Checked, 0 problems", "rgb(22, 101, 52)"), (1, 0, "Checked, 1 problem", "rgb(133, 77, 14)"), (2, 1, "Checked, 2 problems; page changed since", "rgb(85, 83, 77)")):
        put(".checks/results.json", json.dumps({BOARD: {"ts": "2026-11-24T10:00:00Z", "findings": findings, "widths": [375], "mtime_ns": os.stat(os.path.join(ROOT, BOARD)).st_mtime_ns - changed}}))
        tab = visit(b, server.url + "/" + BOARD)
        eq("the chip says what the last check found: " + want, lambda: (tab.wait("document.querySelector('#chip').textContent"), tab.evaluate("[document.querySelector('#chip').textContent, getComputedStyle(document.querySelector('#chip')).color]"))[1], [want, ink])
    title = '<img src=x onerror=alert(1)> & "two"'
    tab = visit(b, server.url + "/artifacts/markup.html")
    eq("a page title holding markup shows as text in the bar", lambda: (tab.frame(), tab.evaluate("[document.title, document.querySelector('#bar h1').textContent, document.querySelector('#bar').querySelectorAll('img').length, document.querySelector('iframe').title]"))[1], [title, title, 0, title])
    with open(os.path.join(here, "viewer.js"), encoding="utf-8") as fh:
        eq("viewer.js builds no markup from text", re.findall(r"innerHTML|outerHTML|insertAdjacentHTML|document\.write|createContextualFragment|DOMParser", fh.read()), [])
    eq("the policy carries require-trusted-types-for 'script', and the browser refuses markup from a string for it", lambda: ["require-trusted-types-for 'script'" in got("/" + BOARD)[0].split("; "), tab.evaluate("(() => { try { document.createElement('p').innerHTML = '<b>b</b>'; return 'built'; } catch (e) { return e.name; } })()")], [True, "TypeError"])
    for w in (1280, 375):
        tab = visit(b, server.url + "/artifacts/long.html", w)
        tab.frame()
        eq("at %d px the frame fills the window under the bar, the title is cut and nothing scrolls sideways" % w, lambda: tab.evaluate("(() => { const bar = document.querySelector('#bar').getBoundingClientRect(), f = document.querySelector('iframe').getBoundingClientRect(), t = document.querySelector('#bar h1'), n = document.querySelector('#notes').getBoundingClientRect(); return [bar.top, f.top === bar.bottom, f.bottom, f.left, f.width, document.documentElement.scrollWidth, getComputedStyle(t).textOverflow, t.scrollWidth > t.clientWidth || innerWidth > 1000, n.right <= innerWidth, %s]; })()" % (SHOWN % "#chip")),
           [0, True, 800, 0, w, w, "ellipsis", True, True, w == 1280])
    eq("at 375 px a long title ends in an ellipsis", lambda: tab.evaluate("(({ scrollWidth, clientWidth }, { textOverflow, overflowX, whiteSpace }) => [scrollWidth > clientWidth, textOverflow, overflowX, whiteSpace])(document.querySelector('#bar h1'), getComputedStyle(document.querySelector('#bar h1')))"), [True, "ellipsis", "hidden", "nowrap"])
    eq("and the whole title is its tooltip", lambda: tab.evaluate("(({ title, textContent }) => [title === textContent, textContent.length > 60])(document.querySelector('#bar h1'))"), [True, True])

# before the viewer's own listener, and a window's run in the order they came; deaf: the viewer hears no answer
HEARD = "window.heard = []; addEventListener('message', (e) => { const { t, n } = e.data, forged = n === 1 || n === 1e9; heard.push(e.source && (forged ? 'forged' : t)); if (window.mute || window.deaf && t === 'pong' && !forged) e.stopImmediatePropagation(); });"
QUICK = "{ const real = setTimeout; window.setTimeout = (fn, ms) => real(fn, { 2000: 200, 8000: 1000 }[ms] || ms); }"

def quick(b, tab):
    """The viewer in tab loaded again, with its pings 10 and its patience 8 times as short."""
    again(b, tab, HEARD + QUICK)
    tab.wait("heard.includes('ready')", 10)
    return tab

def again(b, tab, source=""):
    """The tab, loaded again, and from now on source before any script of its document."""
    b.chrome.call("Page.addScriptToEvaluateOnNewDocument", {"source": source}, tab.sid)
    tab.evaluate("window.was = 1")
    b.chrome.call("Page.reload", {}, tab.sid)
    tab.wait("!window.was && !!document.querySelector('iframe')", 10)
    return tab

MARK = "window.mark = document.querySelector('iframe'); 1"
IN_PAGE = "document.hasFocus()"  # in the frame: its process hears of the focus after the viewer's, and a key sent before goes to the viewer
NEW = "document.querySelector('iframe') !== window.mark"

def reframed(tab, do):
    """The frame the viewer builds anew once do() happened."""
    tab.evaluate(MARK)
    do()
    if not tab.wait(NEW, 12):
        raise TimeoutError("the frame was not replaced")
    return tab.frame()

def reload(b):
    tab = visit(b, server.url + "/decks/fixture.html")
    tab.frame()
    eq("the frame takes focus on load", lambda: tab.wait(FOCUS + " === 'iframe'") and tab.evaluate(FOCUS), "iframe")
    tab.evaluate(MARK)
    before = tab.evaluate("history.length")
    page("decks/other.html")
    put("shots/two.png", png())
    eq("saving another page, or a file that is not the page's own, reloads nothing", lambda: (time.sleep(2.4), tab.evaluate(NEW))[1], False)
    page("decks/fixture.html", title="saved")
    eq("a save reloads the frame alone, as a new frame, with no new history entry, and renames the bar", lambda: (tab.wait("document.querySelector('iframe') !== window.mark", 8), tab.wait(FOCUS + " === 'iframe'"), tab.frame().evaluate(H1), tab.evaluate("[!!window.mark, history.length - %d, document.title, document.querySelector('#bar h1').textContent]" % before))[1:],
       (True, "saved", [True, 0, "saved", "saved"]))
    tab.evaluate("document.querySelector('#notes').focus(); 1")
    on_bar = (reframed(tab, lambda: page("decks/fixture.html", title="again")), time.sleep(0.2), tab.evaluate(FOCUS))[2]
    name = "decks/hung.html"
    page(name, title="first")
    tab = quick(b, visit(b, server.url + "/" + name))
    tab.evaluate("window.said = 0; new MutationObserver((all) => { for (const one of all) window.said += one.addedNodes.length; }).observe(document.querySelector('#strips'), { childList: true }); 1")
    eq("a frame that answers shows no strip", lambda: (time.sleep(1.4), tab.evaluate("window.said"))[1], 0)
    tab.evaluate("window.deaf = true")
    tab.wait(STRIPS + ".length", 3)
    tab.evaluate("document.querySelector('#strips button')?.focus(); window.was = document.querySelector('#strips').firstChild; 1")
    said = "[document.activeElement.textContent, window.was?.isConnected]"
    eq("reload keeps focus on a viewer control", lambda: [on_bar, reframed(tab, lambda: page(name, title="second")).evaluate(H1), (time.sleep(0.3), tab.evaluate(said))[1]], ["notes", "second", ["Reload page", True]])
    eq("Reload page frames the page again and keeps the focus until it answers", lambda: [reframed(tab, lambda: tab.key("Enter")).evaluate(H1), (time.sleep(0.3), tab.evaluate(said))[1]], ["second", ["Reload page", True]])
    tab.evaluate("window.deaf = false")
    eq("an answer takes the strip away and gives the page its focus", lambda: (tab.wait("!%s.length" % STRIPS, 3), tab.evaluate(FOCUS)), (True, "iframe"))
    tab.evaluate("heard.length = 0")
    eq("one ping every 2 s, 10 times as fast here, however often the frame was replaced", lambda: (time.sleep(1), 3 <= tab.evaluate("heard.filter((t) => t === 'pong').length") <= 6)[1], True)
    tab.evaluate("window.deaf = true; Object.defineProperty(document, 'hidden', { configurable: true, value: true }); document.dispatchEvent(new Event('visibilitychange')); 1")
    reframed(tab, lambda: page(name, title="third"))
    tab.evaluate("heard.length = 0")
    eq("a hidden viewer pings nothing and shows no strip", lambda: (time.sleep(1.4), tab.evaluate("[heard.filter((t) => t === 'pong').length < 2, %s]" % STRIPS))[1], [True, []])
    tab.evaluate("delete document.hidden; document.dispatchEvent(new Event('visibilitychange')); 1")
    eq("and pings again once it is visible", lambda: (tab.wait(STRIPS + ".length", 3), tab.evaluate("heard.includes('pong')")), (1, True))
    tab.frame().evaluate("location.href = 'https://out.example/'; 1")
    eq("a frame that left is not one that does not answer", lambda: (tab.wait("!document.querySelector('iframe')"), time.sleep(1.4), tab.evaluate(STRIPS))[2], [])
    again(b, tab, "window.mute = true")
    eq("a frame that never starts is", lambda: tab.wait(STRIPS + ".length", 3), 1)

# a page that hands its state over: what it got, read by its first script, and what its hook hands the next frame
SNAP = "<script>window.got = 'dkRestored' in window ? dkRestored : 'none'; window.dkSnapshot = () => ({ n: (got.n || 0) + 1 })</script>"
DROPPED = {
    "throws": "() => { throw new Error('no') }",
    "returns a Promise": "() => Promise.resolve({ n: 1 })",
    "makes no JSON": "() => () => 1",
    "passes 64 KB": "() => 'x'.repeat(65535)",
    "passes 200 ms": "() => { const t = performance.now(); while (performance.now() - t < 250); return { n: 1 }; }",
    "forges an answer that is not JSON": "() => { parent.postMessage({ dk: 1, t: 'snapshot', text: '{not json' }, '*'); throw 0; }",
    "forges one over 64 KB": "() => { parent.postMessage({ dk: 1, t: 'snapshot', text: JSON.stringify('x'.repeat(65535)) }, '*'); throw 0; }",
}
# /_page names another project once moved is set, as when another server took the address between a save and its read
MOVED_PAGE = "{ const real = fetch; window.fetch = (at, ...more) => (String(at).startsWith('/_page') && window.moved ? real(at, ...more).then(async (r) => Response.json({ ...(await r.json()), project: 'moved' })) : real(at, ...more)); }"
# when the page's stream last spoke
SPOKE = "window.spoke = 0; { const real = EventSource; window.EventSource = class extends real { constructor(...at) { super(...at); this.addEventListener('message', () => { spoke = performance.now(); }); } }; }"

def snapshots(b):
    name, to = "artifacts/snap.html", "artifacts/snap-to.html"
    save = lambda: page(name, head=SNAP, body='<a id="to" href="/%s">to</a>' % to)
    save()
    page(to, head=SNAP)
    tab = visit(b, server.url + "/" + name)
    eq("a save hands the page what its dkSnapshot returned, as dkRestored before its own scripts run, each save the latest (spec 4)",
       lambda: [tab.frame().evaluate("got"), reframed(tab, save).evaluate("got"), reframed(tab, save).evaluate("got")], ["none", {"n": 1}, {"n": 2}])
    hashed = reframed(tab, lambda: tab.evaluate("location.hash = '#/x'; 1")).evaluate("got")
    tab.frame().evaluate("location.reload(); 1")
    time.sleep(0.5)
    eq("it is read once: a hash typed into the address and the page's own reload, with no save, have none (spec 4)", lambda: [hashed, tab.frame().wait("window.got")], ["none", "none"])
    dropped = {}
    for what, hook in DROPPED.items():
        tab.frame().evaluate("window.dkSnapshot = %s; 1" % hook)
        dropped[what] = reframed(tab, save).evaluate("got")
    eq("a dkSnapshot that throws, returns a Promise, makes no JSON, passes 64 KB or 200 ms, or a forged answer of the page's, leaves its next frame no dkRestored (spec 5)", dropped, dict.fromkeys(DROPPED, "none"))
    tab.frame().evaluate("window.dkSnapshot = () => 'x'.repeat(65534); 1")
    eq("a dkSnapshot of 64 KB to the character is handed over (spec 5)", lambda: reframed(tab, save).evaluate("got === 'x'.repeat(65534)"), True)
    tab = quick(b, tab)
    reframed(tab, save)  # its frame now holds a hook with something to hand over
    tab.evaluate("window.deaf = true")
    tab.wait(STRIPS + ".length", 3)
    tab.evaluate("document.querySelector('#strips button').focus(); 1")
    reloaded = reframed(tab, lambda: tab.key("Enter")).evaluate("got")
    tab.evaluate("window.deaf = false")
    tab = visit(b, server.url + "/" + name)
    f = reframed(tab, save)
    fitted(tab, f)
    tab.click(*f.at("#to"))
    linked = (tab.wait("document.body.dataset.page === '%s'" % to, 8), tab.frame().evaluate("got"))[1]
    second = os.path.join(os.path.dirname(ROOT), "snap-second")
    os.makedirs(os.path.join(second, "artifacts"), exist_ok=True)
    with open(os.path.join(second, name), "w") as fh:
        fh.write("<!doctype html><html><head><title>second</title>%s</head><body><h1>second</h1></body></html>" % SNAP)
    tab = visit(b, server.url + "/" + name)
    reframed(tab, save)
    server.stop()
    try:
        server.start(root=second)
        other_project = (tab.wait("document.title === 'second'", 12), tab.frame().evaluate("got"))[1]
    finally:
        server.stop()
        server.start()
    eq("Reload page, a link to another page of the project and another project's page at the same address get no snapshot (spec 6)", [reloaded, linked, other_project], ["none"] * 3)
    tab = visit(b, server.url + "/" + name, source=MOVED_PAGE)
    reframed(tab, save)  # its frame now holds a hook with something to hand over
    tab.evaluate("window.moved = true")
    eq("a save whose /_page names another project, as when another server took the address meanwhile, hands no snapshot (spec 6)", lambda: reframed(tab, save).evaluate("got"), "none")
    tab = visit(b, server.url + "/" + name, source=SPOKE)
    tab.frame().evaluate("window.dkSnapshot = () => { const t = performance.now(); while (performance.now() - t < 3000); return { n: 1 }; }; 1")
    tab.evaluate("window.built = 0; new MutationObserver(() => { built = performance.now(); }).observe(document.querySelector('#frame'), { childList: true }); 1")
    save()
    eq("a dkSnapshot that takes 3 s holds the next frame 300 ms, not until it returns", lambda: (tab.wait("built", 8), tab.evaluate("built - spoke < 1500"))[1], True)

SESSION = "<script>window.had = [sessionStorage.getItem('n'), sessionStorage.length]</script>"

def sessions(b):
    name = "artifacts/session.html"
    save = lambda: page(name, head=SESSION)
    save()
    tab = visit(b, server.url + "/" + name)
    tab.frame().evaluate("sessionStorage.setItem('n', 'tab-only-1'); 1")
    eq("sessionStorage survives a save-triggered reload, and the viewer's localStorage never holds it (spec 7)",
       lambda: [reframed(tab, save).evaluate("had"), [k for k, v in tab.evaluate("Object.entries(localStorage)") if "tab-only" in k + v]], [["tab-only-1", 1], []])
    eq("a new tab on the page starts with no sessionStorage (spec 7)", lambda: visit(b, server.url + "/" + name, beside=True).frame().evaluate("had"), [None, 0])
    b.chrome.call("Page.bringToFront", {}, tab.sid)
    eq("a reload no save caused carries no sessionStorage (spec 7, I4)", lambda: reframed(tab, lambda: tab.evaluate("location.hash = '#/s'; 1")).evaluate("had"), [None, 0])
    tab.frame().evaluate("localStorage.setItem('big', 'x'.repeat(200 * 1024)); window.dkSnapshot = () => { parent.postMessage({ dk: 1, t: 'snapshot', session: [['s', 'y'.repeat(100 * 1024)]] }, '*'); }; 1")
    saving("artifacts/session.html", lambda s: "big" in s)
    eq("a session that would pass the 256 KB it shares with localStorage is not handed over, a page's own answer included (spec 7)", lambda: reframed(tab, save).evaluate("had"), [None, 0])
    tab.frame().evaluate("localStorage.removeItem('big'); 1")

def entries(tab, part=""):
    return {k: v for k, v in tab.evaluate("Object.entries(localStorage)") if k.startswith("dk-store:") and part in k}

def saved(name, root=None):
    """The items of the page's state file on the server, {} when it has none."""
    try:
        with open(os.path.join(root or ROOT, ".state", m.pagedata.page_id(name) + ".json"), encoding="utf-8") as fh:
            return json.load(fh)["items"]
    except (OSError, ValueError, KeyError):
        return {}

def saving(name, test, seconds=4, root=None):
    """saved(name) once test(it) holds, or when seconds have passed."""
    until = time.monotonic() + seconds
    while not test(saved(name, root)) and time.monotonic() < until:
        time.sleep(0.05)
    return saved(name, root)

def unsave():
    """No page's saved state on the server."""
    shutil.rmtree(os.path.join(ROOT, ".state"), ignore_errors=True)

OUTBOX = "Object.entries(localStorage).filter(([k]) => k.startsWith('dk-outbox:')).map(([k, v]) => [k, JSON.parse(v).batches])"

def unsent(tab, name):
    """The ops of each batch in this origin's outboxes of the page, by the outbox's name."""
    return {k: [one["ops"] for one in batches] for k, batches in tab.evaluate(OUTBOX) if (":%s:" % name) in k}

def delivered(tab, name, seconds=3):
    """True once this origin's outboxes of the page hold no batch."""
    return tab.wait("%s.every(([k, batches]) => !k.includes(%s) || !batches.length)" % (OUTBOX, json.dumps(":%s:" % name)), seconds)

WHOLE = "JSON.stringify([location.href, document.title, document.body.innerHTML, Object.entries(localStorage).map(([k, v]) => [k, k.startsWith('dk-outbox:') ? JSON.parse(v).batches : v]).sort(), %s])" % FOCUS
POST = "postMessage(%s, '*'); "
KINDLY = ("{ dk: 1, t: 'ready', hash: '#' }", "{ dk: 1, t: 'hash', hash: '#/9' }", "{ dk: 1, t: 'store', items: [['forged', '1']] }", "{ dk: 1, t: 'key', name: 'print' }")
WRONG = (
    "null", "'ready'", "{ dk: 2, t: 'ready', hash: '#' }", "{ dk: 1, t: ['ready'], hash: '#' }", "{ dk: 1, t: 'toString', hash: '#' }", "{ dk: 1, t: 'open', hash: '#' }",
    "{ dk: 1, t: 'ready' }", "{ dk: 1, t: 'ready', hash: 7 }", "{ dk: 1, t: 'ready', hash: '#<' }",
    "{ dk: 1, t: 'hash' }", "{ dk: 1, t: 'hash', hash: '#<' }", "{ dk: 1, t: 'hash', hash: '/decks/old.htm' }", "{ dk: 1, t: 'hash', hash: '#' + 'x'.repeat(129) }", "{ dk: 1, t: 'hash', hash: ['#/9'] }",
    "{ dk: 1, t: 'store' }", "{ dk: 1, t: 'store', items: 'k' }", "{ dk: 1, t: 'store', items: [['k', 1]] }", "{ dk: 1, t: 'store', items: [['k']] }", "{ dk: 1, t: 'store', items: [['k', '1', '2']] }", "{ dk: 1, t: 'store', items: [['j', '1'], [1, '1']] }",
    "{ dk: 1, t: 'store', items: [['k'.repeat(257), '1']] }", "{ dk: 1, t: 'store', items: [['k', '1'], , ['j', '1']] }", "{ dk: 1, t: 'store', items: new Array(2 ** 32 - 1) }", "{ dk: 1, t: 'store', items: { 0: ['k', '1'], length: 1 } }", "{ dk: 1, t: 'store', clear: 1 }", "{ dk: 1, t: 'store', clear: true, items: [['k', '1']] }",
    "{ dk: 1, t: 'key' }", "{ dk: 1, t: 'key', name: 'Print' }", "{ dk: 1, t: 'key', name: ['print'] }", "{ dk: 1, t: 'key', name: 'constructor' }",
    "{ dk: 1, t: 'pong', n: 0 }", "{ dk: 1, t: 'pong', n: 1e9 }", "{ dk: 1, t: 'pong', n: '1' }",
    "{ dk: 1, t: 'blocked' }", "{ dk: 1, t: 'blocked', host: 7, kind: 'script' }", "{ dk: 1, t: 'blocked', host: '', kind: 'script' }", "{ dk: 1, t: 'blocked', host: 'x'.repeat(254), kind: 'script' }", "{ dk: 1, t: 'blocked', host: 'a.example', kind: 'connect' }", "{ dk: 1, t: 'blocked', host: 'a.example', kind: ['script'] }",
    "{ dk: 1, t: 'anchor', anchor: { selector: 'h1', tag: 'h1', text: 'x', rect: { x: 0, y: 0, w: 1, h: 1 } }, context: { viewport: { w: 1, h: 1 }, theme: '', console: [] } }", "{ dk: 1, t: 'context', context: { viewport: { w: 1, h: 1 }, theme: '', console: [] } }",
    "{ dk: 1, t: 'action', name: 'Bad', payload: {} }", "{ dk: 1, t: 'action', name: '-x', payload: {} }", "{ dk: 1, t: 'action', name: 'x'.repeat(41), payload: {} }", "{ dk: 1, t: 'action', name: ['x'], payload: {} }", "{ dk: 1, t: 'action', name: 'x' }", "{ dk: 1, t: 'action', name: 'x', payload: [] }",
    "{ dk: 1, t: 'action', name: 'x', payload: null }", "{ dk: 1, t: 'action', name: 'x', payload: new Map() }", "{ dk: 1, t: 'action', name: 'x', payload: { n: 1n } }", "(() => { const o = {}; o.o = o; return { dk: 1, t: 'action', name: 'x', payload: o }; })()", "{ dk: 1, t: 'action', name: 'x', payload: { t: 'x'.repeat(15993) } }",
)

def bridge(b):
    tab = visit(b, server.url + "/artifacts/bridge.html")
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    f.evaluate("parent." + POST % "{ dk: 1, t: 'store', items: [['mine', '1']] }" + "1")
    saving("artifacts/bridge.html", lambda s: "mine" in s)
    delivered(tab, "artifacts/bridge.html", 2)
    tab.evaluate("document.activeElement.blur(); 1")
    before = tab.evaluate(WHOLE)
    tab.evaluate("".join(POST % one for one in KINDLY + ("{ dk: 1, t: 'store', clear: true }", "{ dk: 1, t: 'action', name: 'forged', payload: {} }")) + "1")
    eq("a message from another window changes nothing", lambda: (time.sleep(0.2), tab.evaluate(WHOLE), f.evaluate("printed"))[1:], (before, 0))
    f.evaluate("".join("document.querySelector('iframe').contentWindow." + POST % one for one in KINDLY + ("{ dk: 1, t: 'store', clear: true }", "{ dk: 1, t: 'action', name: 'forged', payload: {} }")) + "1")
    eq("a message from a frame inside the page changes nothing", lambda: (time.sleep(0.2), tab.evaluate(WHOLE), f.evaluate("printed"))[1:], (before, 0))
    f.evaluate("".join("parent." + POST % one for one in WRONG) + "1")
    eq("a wrong shape, an unknown type, a malformed action and an anchor with notes off change nothing", lambda: (time.sleep(0.6), tab.evaluate(WHOLE), f.evaluate("printed"))[1:], (before, 0))
    f.evaluate("".join("parent." + POST % one for one in KINDLY) + "1")
    eq("the page's own of the same four types are acted on", lambda: (f.wait("printed"), tab.wait(FOCUS + " === 'iframe'"), tab.evaluate("location.hash"), sorted(saving("artifacts/bridge.html", lambda s: "forged" in s)))[1:], (True, "#/9", ["forged", "mine"]))
    tab.evaluate("window.moves = []; history.replaceState = function (...args) { moves.push(performance.now()); History.prototype.replaceState.apply(this, args); }; 1")
    f.evaluate("let n = 0; const flood = setInterval(() => { for (let i = 0; i < 10; i++, n++) { parent." + POST % "{ dk: 1, t: 'hash', hash: '#/' + n }" + "if (n % 100 === 0) parent." + POST % "{ dk: 1, t: 'store', items: [['n' + n, 'x']] }" + "} if (n === 500) clearInterval(flood); }, 12); 1")
    saving("artifacts/bridge.html", lambda s: "n400" in s, 5)
    time.sleep(0.3)
    eq("of 500 hash messages in a second at most 50 are acted on, while store messages still land", lambda: tab.evaluate("[Math.max(...moves.map((t) => moves.filter((u) => u >= t && u < t + 990).length)) <= 50, moves.length >= 40]") + [len([k for k in saved("artifacts/bridge.html") if re.fullmatch(r"n\d+", k)])], [True, True, 5])

# a page's own scroll is smooth, its viewer's must not be; it hears the viewer's messages too
TALL = "<style>html { scroll-behavior: smooth }</style><script>window.told = []; { const real = Event.prototype.stopImmediatePropagation; Event.prototype.stopImmediatePropagation = function () { if (this.type !== 'message') real.call(this); }; } addEventListener('message', (e) => { if (e.data.t === 'scroll') told.push(e.data); })</script>%s"
HIGH = TALL % "<div style='height: 4000px'></div>"
GROWS = TALL % "<script>window.grow = () => document.body.append(Object.assign(document.createElement('div'), { style: 'height: 4000px' }));%s</script>"
# the tries of a frame to go back to its place, four times as far apart, and pings, whose answers end them, ten times
TRIES = "{ const real = setTimeout; window.setTimeout = (fn, ms) => real(fn, { 150: 600, 400: 1600, 700: 2800, 1000: 4000, 2000: 20000, 8000: 80000 }[ms] || ms); }"

def scrolls(b):
    name, other = "artifacts/tall.html", "artifacts/tall-too.html"
    for one in (name, other):
        page(one, body=HIGH)
    tab = visit(b, server.url + "/" + name)
    f = tab.frame()
    to = lambda f, y: f.evaluate("scrollTo({ top: %d, behavior: 'instant' }); scrollY" % y)
    at = lambda f, y, rest=1.2: [f.wait("scrollY === %d" % y, 3), time.sleep(rest), f.evaluate("scrollY")][::2]
    to(f, 1200)
    f = reframed(tab, lambda: page(name, title="saved", body=HIGH))
    eq("a save keeps the page's scroll", lambda: [f.evaluate(H1)] + at(f, 1200), ["saved", True, 1200])
    f = reframed(tab, lambda: page(name, title="grows", body=GROWS % "addEventListener('load', () => setTimeout(grow, 500));"))
    eq("also of a page that is short until it grows, half a second after it loaded", lambda: [f.evaluate(H1)] + at(f, 1200), ["grows", True, 1200])
    to(f, 650)
    f = reframed(tab, lambda: (server.stop(), server.start()))
    eq("and where it scrolled itself since, over a server restart", lambda: at(f, 650), [True, 650])
    to(f, 300)
    f = reframed(tab, lambda: tab.evaluate("location.hash = '#/1'; 1"))
    f.evaluate("window.grow && grow(); 1")
    eq("a hash typed into the address does not", lambda: [time.sleep(1.2), f.evaluate("[scrollY, told.length]")][1], [0, 0])

    tab = visit(b, server.url + "/" + name, source=TRIES)
    f = tab.frame()
    f.evaluate("grow(); 1")
    to(f, 1200)
    f = reframed(tab, lambda: page(name, title="short", body=GROWS % ""))
    fitted(tab, f)
    b.chrome.call("Input.dispatchMouseEvent", {"type": "mouseWheel", "x": 600, "y": 400, "deltaX": 0, "deltaY": 10}, tab.sid)
    time.sleep(0.2)
    def asked_again():
        """The page grown, and asked to scroll at least once more."""
        n = f.evaluate("grow(); told.length")
        return [f.wait("told.length > %d" % n, 5), f.evaluate("scrollY < 100")]
    eq("a scroll of the user's in the page ends it", asked_again, [True, True])
    to(f, 500)
    f = reframed(tab, lambda: page(name, title="tall", body=HIGH))
    eq("and from then on the page's place is the user's", lambda: f.wait("scrollY === 500", 4), True)
    tab = visit(b, server.url + "/" + name, source=TRIES)
    f = tab.frame()
    press(tab, "#notes")
    to(f, 1200)
    f = reframed(tab, lambda: page(name, title="short", body=GROWS % ""))
    fitted(tab, f)
    tab.click(*f.at("h1"))
    eq("so does a press in the page that picks an element for a note", lambda: [tab.wait(WRITING), asked_again()], [True, [True, True]])
    page(name, body=HIGH)
    tab = visit(b, server.url + "/" + name, source=TRIES)
    f = tab.frame()
    to(f, 900)
    f = reframed(tab, lambda: page(name, title="short", body=GROWS % ""))
    f = reframed(tab, lambda: page(name, title="tall", body=HIGH))
    eq("a save while it is still going on keeps the place", lambda: f.wait("scrollY === 900", 4), True)

    tab = quick(b, visit(b, server.url + "/" + name))
    f = tab.frame()
    to(f, 700)
    time.sleep(0.5)
    tab.evaluate("window.deaf = true")
    tab.wait(STRIPS + ".length", 3)
    f = reframed(tab, lambda: press(tab, "#strips button", "Enter"))
    eq("Reload page keeps the place the page last said", lambda: at(f, 700), [True, 700])
    tab.evaluate("window.deaf = false")
    f.evaluate("location.href = 'https://out.example/'; 1")
    tab.wait("!document.querySelector('iframe')")
    f = reframed(tab, lambda: press(tab, "#frame button", "Enter"))
    eq("also where it left", lambda: at(f, 700), [True, 700])
    b.chrome.call("Page.navigate", {"url": server.url + "/" + other}, tab.sid)
    tab.wait("document.body.dataset.page === '%s'" % other)
    f = tab.frame()
    eq("another page is at the top", lambda: [time.sleep(1.2), f.evaluate("[scrollY, told.length]")][1], [0, 0])

    second = os.path.join(os.path.dirname(ROOT), "second")
    os.makedirs(os.path.join(second, "artifacts"), exist_ok=True)
    with open(os.path.join(second, other), "w") as fh:
        fh.write("<!doctype html><title>second</title><h1>second</h1>" + HIGH)
    to(f, 800)
    time.sleep(0.5)
    try:
        f = reframed(tab, lambda: (server.stop(), server.start(root=second)))
        eq("so is one of its name in another docroot on the same port", lambda: [f.evaluate(H1), time.sleep(1.2), f.evaluate("[scrollY, told.length]")][::2], ["second", [0, 0]])
    finally:
        server.stop()
        server.start()

    tab = visit(b, server.url + "/" + other)
    f = tab.frame()
    def answers(more):
        """What the viewer asks of the next frame, once this page, rid of its client, answered it with more."""
        tab.frame().evaluate("document.open(); document.write('<!doctype html><h1>undone</h1>'); document.close(); addEventListener('message', (e) => { if (e.data.t === 'ping') parent.postMessage({ dk: 1, t: 'pong', n: e.data.n, ...%s }, '*'); }); 1" % more)
        f = reframed(tab, lambda: page(other, title=more.replace("<", ""), body=HIGH))
        f.wait("told.length > 4", 2)
        return f.evaluate("[...new Set(told.map((one) => JSON.stringify(one)))].map((one) => JSON.parse(one))")
    back = lambda left, top: [{"dk": 1, "t": "scroll", "left": left, "top": top, "behavior": "instant"}]
    eq("what a page says of its scroll is clamped and handed back, and nothing else it says", lambda: answers("{ moved: true, left: 1e308, top: -1e308, behavior: 'smooth', x: '<b>' }"), back(1e7, -1e7))
    eq("with no word of it the last one stands", lambda: [answers("{ moved: true, left: 0, top: 250 }"), answers("{}")], [back(0, 250)] * 2)
    for wrong in ("{ moved: true, left: NaN, top: 9 }", "{ moved: true, left: 9, top: '9' }", "{ moved: true, left: 9 }", "{ moved: 1, left: 9, top: 9 }"):
        eq("nor is one of another shape taken: " + wrong, lambda: answers(wrong), back(0, 250))

def place(b):
    deck = "/" + DECK
    with open(os.path.join(ROOT, DECK), encoding="utf-8") as fh:
        slides = fh.read()
    isolated = "[location.hash, [...document.querySelectorAll('.dk-board')].findIndex((one) => one.classList.contains('isolated')) + 1]"
    slide = "[location.hash, [...document.querySelectorAll('.slide')].findIndex((one) => one.classList.contains('current')) + 1]"
    eq("a board opens at #board=2", lambda: visit(b, server.url + "/" + quote(PICKS) + "#board=2").frame().evaluate(isolated), ["#board=2", 2])
    for what, happen in (("moving slides", None), ("a save", lambda: put(DECK, slides)), ("a server restart", lambda: (server.stop(), server.start()))):
        tab = visit(b, server.url + "/artifacts/fixture.html")
        tab.frame()
        b.chrome.call("Page.navigate", {"url": server.url + deck + "#/2"}, tab.sid)
        tab.wait("location.hash")
        f = tab.frame()
        eq("a deck opens at #/2", lambda: f.evaluate(slide), ["#/2", 2])
        tab.wait(FOCUS + " === 'iframe'")
        tab.key("ArrowRight")
        eq("an arrow key right after load moves the deck, and the address with it", lambda: (tab.wait("location.hash === '#/3'"), f.evaluate(slide), tab.evaluate("location.pathname + location.hash"))[1:], (["#/3", 3], deck + "#/3"))
        if happen:
            eq("after %s at #/3 the frame stays at #/3" % what, lambda: (reframed(tab, happen).evaluate(slide), tab.evaluate("[location.pathname + location.hash, !!window.mark]")), (["#/3", 3], [deck + "#/3", True]))
        tab.evaluate("history.back(); 1")
        eq("Back after %s goes to the page before" % what, lambda: (tab.wait("location.pathname !== '%s'" % deck), tab.evaluate("location.pathname + location.hash"), tab.frame().evaluate(H1))[1:], ("/artifacts/fixture.html", "fixture"))
    tab = visit(b, server.url + "/_gallery")
    asked_for = "?still=1&static=1&key=k&capture=a%20b&st%61tic=1&x"
    tab.evaluate("location.href = '/decks/fixture.html%s#/2'; 1" % asked_for)  # from the gallery, as ?static=1 typed opens the raw page
    tab.wait("document.body.dataset.page")
    f = tab.frame()
    eq("?still=1 reaches the frame and static does not", lambda: f.evaluate("location.search + location.hash"), "?still=1&capture=a%20b&x#/2")
    f.evaluate("location.hash = '#/4'; 1")
    eq("the address keeps its own query as the frame moves", lambda: (tab.wait("location.hash === '#/4'"), tab.evaluate("location.search + location.hash"))[1], asked_for + "#/4")
    f.evaluate("document.body.append(Object.assign(document.createElement('a'), { href: '#/5', id: 'inside', textContent: 'inside' })); 1")
    tab.evaluate(MARK)
    tab.click(*f.at("#inside"))
    tab.wait("location.hash === '#/5'")
    tab.evaluate("history.back(); 1")
    eq("Back after a link inside the page steps back in it", lambda: (tab.wait("location.hash === '#/4'"), time.sleep(0.5), f.evaluate("location.hash"), tab.evaluate(NEW)), (True, None, "#/4", False))
    eq("a hash typed into the address moves the frame", lambda: reframed(tab, lambda: tab.evaluate("location.hash = '#/1'; 1")).evaluate("location.hash"), "#/1")
    tab = visit(b, server.url + deck + "#/2")
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    f.wait(IN_PAGE)
    f.evaluate("document.activeElement.blur(); 1")
    tab.evaluate("window.focus(); 1")  # what Chrome under load can do just after the frame took the focus: the viewer's window holds it, the frame still its active element
    eq("an arrow key moves the deck after the viewer's window takes the focus back while the frame is its active element",
       lambda: (f.wait(IN_PAGE), tab.key("ArrowRight"), tab.wait("location.hash === '#/3'"), f.evaluate(slide))[2:], (True, ["#/3", 3]))

def copies(b):
    tab = visit(b, server.url + "/artifacts/copies.html")
    f = tab.frame()
    del b.chrome.downloads[:]
    tab.evaluate("document.body.append(document.createElement('input')); document.querySelector('input').style.cssText = 'position: fixed; right: 0; bottom: 0'; 1")
    def copied(how):
        f.evaluate("window.said = null")
        tab.click(*f.at(how))
        said = f.wait("window.said")
        tab.evaluate("document.querySelector('input').value = ''; document.querySelector('input').focus(); 1")
        b.chrome.call("Input.dispatchKeyEvent", {"type": "rawKeyDown", "commands": ["paste"]}, tab.sid)
        tab.wait("document.querySelector('input').value", 2)
        return [said, tab.evaluate("document.querySelector('input').value")]
    eq("copy by clipboard works in the frame", lambda: copied("#clip"), ["copied", "by clipboard"])
    eq("copy by execCommand works in the frame", lambda: copied("#exec"), [True, "by execCommand"])
    for one in ("#data", "#blob"):
        tab.click(*f.at(one))
    eq("a download link works in the frame", lambda: (tab.evaluate("new Promise((r) => setTimeout(r, 300))"), sorted(b.chrome.downloads))[1], ["blob.txt", "data.txt"])

def prints(b):
    said = []
    for at, key in (("iframe", "p"), ("iframe", "Control+p"), ("#notes", "Control+p"), ("#notes", "Meta+p"), ("#notes", "p"), ("#notes", "Control+b"), ("#notes", "Control+Shift+p")):  # headless Chrome prints once a document
        tab = visit(b, server.url + "/" + DECK)
        f = tab.frame()
        f.evaluate("window.printed = 0; addEventListener('beforeprint', () => printed++); 1")
        tab.wait(FOCUS + " === 'iframe'")
        tab.evaluate("document.querySelector('%s').focus(); 1" % at)
        tab.key(key)
        time.sleep(0.3)
        said.append(f.evaluate("printed"))
    eq("P and Ctrl+P fire beforeprint in the frame, Ctrl+P and Cmd+P on a viewer control too, no other key there does", said, [1, 1, 1, 1, 0, 0, 0])

STOPPED = [["p", "Page stopped: it tried to open another site."], ["button", "Reload page"], ["a", "Back to gallery"]]
AREA = "[...document.querySelectorAll('#frame *')].filter((e) => !e.children.length).map((e) => [e.localName, e.textContent])"
BAR = "[...document.querySelectorAll('#bar *')].filter((e) => !e.children.length && e.checkVisibility()).map((e) => e.textContent)"

def stops(b):
    tab = visit(b, server.url + "/artifacts/fixture.html")
    tab.wait("document.querySelector('#chip').textContent")
    bar = tab.evaluate(BAR)
    for how in ("location.href = 'https://out.example/'", "location.replace('/_gallery')"):
        tab.wait(FOCUS + " === 'iframe'")
        tab.frame().evaluate(how + "; 1")
        eq("a frame that navigates away shows the stopped area", lambda: (tab.wait("!document.querySelector('iframe')"), tab.evaluate("[%s, %s, %s]" % (AREA, STRIPS, BAR)))[1], [STOPPED, [], bar])
        eq("the stopped area is read out where the page had the focus", lambda: tab.evaluate("document.activeElement.textContent"), STOPPED[0][1])
        eq("Reload page in the stopped area brings the page back", lambda: (tab.click(*tab.at("#frame button")), tab.frame().evaluate(H1), tab.wait(FOCUS + " === 'iframe'"))[1:], ("fixture", True))
    tab.evaluate("document.querySelector('#notes').focus(); 1")
    tab.frame().evaluate("location.href = 'https://out.example/'; 1")
    tab.wait("!document.querySelector('iframe')")
    eq("a viewer control keeps the focus: the area is announced, and nothing there happens by itself", lambda: (time.sleep(2.2), tab.evaluate("[%s, %s, %s, document.querySelector('#frame [role=alert]').textContent]" % (AREA, STRIPS, FOCUS)))[1], [STOPPED, [], "notes", "".join(text for _, text in STOPPED)])
    for _ in range(2):
        press(tab, "#notes")
    eq("and the viewer threw nothing", lambda: [e["params"] for e in b.chrome.events if e.get("sessionId") == tab.sid and e["method"] == "Runtime.exceptionThrown"], [])
    eq("Back to gallery opens the gallery", lambda: (tab.click(*tab.at("#frame a")), tab.wait("location.pathname === '/_gallery'"), tab.evaluate("document.title"))[2], "design-kit gallery")
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    offered(tab, f, 1)
    tab.evaluate("document.querySelector('%s').focus(); 1" % DISCARD)
    f.evaluate("location.href = 'https://out.example/'; 1")
    tab.wait("!document.querySelector('iframe')")
    time.sleep(ACTS)
    press(tab, DISCARD, "Enter")
    eq("a strip that leaves with the focus while the page is stopped gives it to the stopped text", lambda: [tab.wait(GONE), tab.evaluate("document.activeElement.textContent")], [True, STOPPED[0][1]])

def hangs(b):
    page("artifacts/busy.html", title="busy", body="<script>const from = Date.now(); while (Date.now() - from < 9000);</script>")
    tab = visit(b, server.url + "/artifacts/fixture.html")
    b.chrome.call("Page.navigate", {"url": server.url + "/artifacts/busy.html"}, tab.sid)
    tab.wait("document.body.dataset.page === 'artifacts/busy.html' && !!document.querySelector('iframe')")
    tab.evaluate(MARK)
    eq("a frame blocked 9 s shows the not-answering strip", lambda: (tab.wait(STRIPS + ".length", 10), tab.evaluate("[[...document.querySelectorAll('#strips > * > *')].map((e) => [e.localName, e.textContent]), %s]" % FOCUS))[1], [[["p", "This page is not answering"], ["button", "Reload page"]], "iframe"])
    eq("its answer clears the strip, and nothing was reloaded", lambda: (tab.wait("!%s.length" % STRIPS, 5), tab.evaluate(NEW), tab.frame().evaluate(H1)), (True, False, "busy"))
    os.unlink(os.path.join(ROOT, "artifacts/busy.html"))  # before the gallery frames it

def keeps(b):
    name, other = "boards/keeps.html", "boards/keeps.html:k.html"
    for one in (name, other, "boards/going.html", "boards/kept.shtml"):
        page(one)
    page("design-system/kit.html")
    at = lambda one: server.url + "/" + quote(one)
    mine = "[localStorage.k, localStorage.getItem('at:' + location.pathname), localStorage.getItem('__proto__'), localStorage.length]"
    tab = visit(b, at(name))
    f = tab.frame()
    f.evaluate("localStorage.setItem('k', 'one'); localStorage.setItem('at:' + location.pathname, 'two'); localStorage.setItem('gone', '1'); 1")
    saving(name, lambda s: "gone" in s)
    f.evaluate("localStorage.removeItem('gone'); localStorage.setItem('__proto__', 'three'); 1")
    saving(name, lambda s: "gone" not in s)
    want = ["one", "two", "three", 3]
    eq("storage survives a frame reload, a key holding the content path included", lambda: reframed(tab, lambda: page(name, title="saved")).evaluate(mine), want)
    eq("storage survives a server restart", lambda: reframed(tab, lambda: (server.stop(), server.start())).evaluate(mine), want)
    tab = visit(b, at(other))
    f = tab.frame()
    eq("another page sees nothing", lambda: f.evaluate("Object.keys(localStorage)"), [])
    f.evaluate("localStorage.setItem('k', 'of the other'); localStorage.clear(); localStorage.setItem('j', 'of the other'); 1")
    saving(other, lambda s: "j" in s)
    eq("nor does what it writes, or its clear(), reach this one", lambda: visit(b, at(name)).frame().evaluate(mine), want)
    second = os.path.join(os.path.dirname(ROOT), "second")
    os.makedirs(os.path.join(second, "boards"))
    theirs = "boards/going.html"
    for one in (name, theirs):
        with open(os.path.join(second, one), "w") as fh:
            fh.write("<!doctype html><title>second</title><h1>second</h1>")
    server.stop()
    server.start(root=second)
    try:
        for one in (name, theirs):
            tab = visit(b, at(one))
            f = tab.frame()
            eq("another docroot on the same port sees nothing", lambda: f.evaluate("[document.title, Object.keys(localStorage)]"), ["second", []])
            f.evaluate("localStorage.setItem('k', 'of the second'); 1")
            saving(one, lambda s: s.get("k") == "of the second", root=second)
        time.sleep(0.5)
    finally:
        server.stop()
        server.start()
    tab = visit(b, at(name))
    f = tab.frame()
    eq("and its own writes, and its list of pages, leave this one's", lambda: f.evaluate(mine), want)
    eq("a write past the cap throws QuotaExceededError and the page goes on", lambda: f.evaluate(TRY + "[t(() => localStorage.setItem('big', 'x'.repeat(256 * 1024))), t(() => localStorage.setItem('after', '1'))]"), ["QuotaExceededError", "ok"])
    eq("and keeps what it writes after that", lambda: (saving(name, lambda s: "after" in s), tab.evaluate(STRIPS))[1], [])
    def big(f, *keys):
        """What the server keeps once the page, going round its client, posted each of these keys with 100 KB, or removed it: -2."""
        f.evaluate("for (const i of %s) parent." % json.dumps(keys) + POST % "{ dk: 1, t: 'store', items: [['big' + Math.abs(i), i < 0 ? null : 'x'.repeat(100 * 1024)]] }" + "1")
        time.sleep(0.8)
        return [sorted(k for k in saved(name) if k.startswith("big")), tab.evaluate(STRIPS + ".length")]
    eq("nor does the viewer keep more than 256 KB for a page that goes round its client, a key counted once however often written", lambda: big(f, 1, 1, 1, 2, 3), [["big1", "big2"], 1])
    f = reframed(tab, lambda: page(name, title="big"))
    eq("a reload takes the strip away and counts what is there", lambda: [tab.evaluate(STRIPS), big(f, 4), big(f, -1, -2, 4), big(f, 1, 2)], [[], [["big1", "big2"], 1], [["big4"], 0], [["big1", "big4"], 1]])
    f.evaluate("parent." + POST % "{ dk: 1, t: 'store', clear: true }" + "1")
    eq("and so does a clear()", lambda: big(f), [[], 0])
    def one(size):
        f.evaluate("parent." + POST % ("{ dk: 1, t: 'store', items: [['c', %s]] }" % ("null" if size is None else "'x'.repeat(%d)" % size)) + "1")
        time.sleep(0.8)
        return [[len(v) for k, v in saved(name).items() if k == "c"], tab.evaluate(STRIPS + ".length")]
    cap = 256 * 1024
    eq("the cap is 256 KB to the character: a key and a value that make it are kept, one more is refused", lambda: [one(cap - 1), one(cap), one(None)], [[[cap - 1], 0], [[cap - 1], 1], [[], 0]])

    f.evaluate(WRITES % "location.reload()")
    eq("120 writes a second to one key, then the page's own reload, keep the last value", lambda: (saving(name, lambda s: s.get("count") == "120"), tab.frame().wait("localStorage.count === '120'"))[1], True)
    tab.frame().evaluate(WRITES % "1")
    eq("and then the viewer's", lambda: again(b, tab).frame().evaluate("localStorage.count"), "120")

    project = tab.evaluate("fetch('/_page?page=%s').then((r) => r.json()).then((at) => at.project)" % quote(name))
    for one in ("boards/going.html", "boards/kept.shtml", "design-system/kit.html"):  # as 0.22.0 left them: a loopback viewer writes none
        tab.evaluate("localStorage.setItem(%s, 'here'); 1" % json.dumps("dk-store:%s:%s:k" % (project, one)))
    tab.evaluate("localStorage.setItem('dk-store:000000000000:boards/going.html:k', 'of the second'); 1")
    os.unlink(os.path.join(ROOT, "boards/going.html"))
    before = entries(tab)
    tab = visit(b, at(BOARD))
    tab.wait("!Object.entries(localStorage).some(([k, v]) => k.includes(':boards/going.html:') && v === 'here')", 5)
    time.sleep(0.3)
    eq("entries of a deleted page are gone on the next load, those of a page no list names and of another docroot are not", lambda: [sorted(k.split(":", 2)[2] for k in set(before) - set(entries(tab))), len([k for k in entries(tab) if "kept.shtml" in k or "kit.html" in k]), list(entries(tab).values()).count("of the second")], [["boards/going.html:k"], 2, 1])

    state, newer = ({"knobs": {"all": {"space": n}}, "text": {}, "picked": None} for n in (12, 14))
    old = "localStorage.%s('design-kit:' + new URL('/" + PICKS + "', location).pathname%s); 1"
    board = "window.designKit.state()"
    tab.evaluate(old % ("setItem", ", " + json.dumps(json.dumps(state))))
    tab = visit(b, at(PICKS))
    eq("a board's state left by 0.19.3 is read", lambda: tab.frame().evaluate(board), state)
    tab.evaluate(old % ("setItem", ", " + json.dumps(json.dumps(newer))))
    tab = visit(b, at(PICKS))
    eq("not where the board has one of its own", lambda: tab.frame().evaluate(board), state)
    tab.evaluate(old % ("removeItem", ""))
    tab.frame().evaluate("localStorage.clear(); 1")
    saving(PICKS, lambda s: not s)
    eq("and once", lambda: visit(b, at(PICKS)).frame().evaluate(board + ".knobs"), {})
    encoded = json.dumps("design-kit:/" + quote(PICKS))
    tab = visit(b, at(BOARD))
    tab.evaluate("localStorage.setItem(%s, %s); 1" % (encoded, json.dumps(json.dumps(state))))
    tab = visit(b, at(PICKS))
    eq("a 0.19.3 key percent-encoded whole is read too, and goes", lambda: [tab.frame().evaluate(board), (tab.wait("localStorage.getItem(%s) === null" % encoded, 3), tab.evaluate("localStorage.getItem(%s)" % encoded))[1]], [state, None])
    tab.frame().evaluate("localStorage.clear(); 1")
    saving(PICKS, lambda s: not s)
    tab.evaluate(old % ("setItem", ", " + json.dumps(json.dumps(newer))))
    tab.evaluate("localStorage.setItem(%s, %s); 1" % (encoded, json.dumps(json.dumps(state))))
    tab = visit(b, at(PICKS))
    eq("of two 0.19.3 keys the one that is read goes, the other stays", lambda: [tab.frame().evaluate(board), (tab.wait("localStorage.getItem('design-kit:' + new URL('/%s', location).pathname) === null" % PICKS, 3), tab.evaluate("[localStorage.getItem('design-kit:' + new URL('/%s', location).pathname), localStorage.getItem(%s)]" % (PICKS, encoded)))[1]], [newer, [None, json.dumps(state)]])
    tab.evaluate("localStorage.removeItem(%s); 1" % encoded)
    whose = "localStorage.getItem('design-kit:' + location.pathname)"
    for odd, plain in (("boards/a.html#x.html", "boards/a.html"), ("boards/a.html?x.html", "boards/a.html"), ("boards/q\\a.html", "boards/q/a.html"), ("boards/%2e%2e/a.html", "a.html"), ("boards/a\tb.html", "boards/ab.html")):
        for one in (odd, plain):
            page(one)
        tab.evaluate("localStorage.setItem('design-kit:/%s', 'of %s'); 1" % (plain, plain))
        tab = visit(b, at(odd))
        first = tab.frame().evaluate(whose)
        tab = visit(b, at(plain))
        eq("the state of %s is not taken by %s, which a URL reads as it" % (plain, json.dumps(odd)), lambda: [first, tab.frame().evaluate(whose)], [None, "of " + plain])
        for one in (odd, plain):
            os.unlink(os.path.join(ROOT, one))

def shares(b):
    name = "boards/shared.html"
    page(name)
    one = visit(b, server.url + "/" + name)
    first = one.frame()
    two = visit(b, server.url + "/" + name, beside=True)
    second = two.frame()
    def writes(f, *keys):
        """What the server keeps once this one's page posted each of these keys with 100 KB, or removed it: -2; and how many strips each shows."""
        f.evaluate("for (const i of %s) parent." % json.dumps(keys) + POST % "{ dk: 1, t: 'store', items: [['big' + Math.abs(i), i < 0 ? null : 'x'.repeat(100 * 1024)]] }" + "1")
        time.sleep(0.5)
        return [sorted(k for k in saved(name) if k.startswith("big")), one.evaluate(STRIPS + ".length"), two.evaluate(STRIPS + ".length")]
    eq("two tabs of a page keep 256 KB between them on the server, and the one the server refuses says so", lambda: [writes(first, 1, 2), writes(second, 3)], [[["big1", "big2"], 0, 0], [["big1", "big2"], 0, 1]])
    second = again(b, two).frame()
    eq("so the next load writes", lambda: [second.evaluate(TRY + "t(() => localStorage.setItem('after', '1'))"), "after" in saving(name, lambda s: "after" in s)], ["ok", True])
    made = writes(first, -1)
    second = again(b, two).frame()  # a frame counts what the server holds at its build alone
    eq("room the other one made is room there once its frame is built again", lambda: [made, writes(second, 3)], [[["big2"], 0, 0], [["big2", "big3"], 0, 0]])
    writes(first, -9)
    second.evaluate("localStorage.clear(); 1")
    saving(name, lambda s: not s)
    b.chrome.call("Page.bringToFront", {}, one.sid)
    first = again(b, one).frame()
    eq("all of it too", lambda: writes(first, 4, 5), [["big4", "big5"], 0, 0])

STORAGE = "(document.querySelector('#strips [data-kind=storage]') || {}).textContent"
FULL = "Storage is full; changes to this page are not saved"
UNANSWERED = "the preview server did not answer. Changes are kept in this browser and sent when it is back."

def full(b):
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    tab.evaluate("for (const size of [1 << 20, 1 << 10]) { try { for (let i = 0; ; i++) localStorage.setItem('fill' + size + i, 'x'.repeat(size)); } catch (e) { /* full */ } } 1")
    f.evaluate("localStorage.setItem('late', 'y'.repeat(4096)); 1")
    eq("a full browser store does not stop a loopback page's saving", lambda: [len(saving(BOARD, lambda s: "late" in s).get("late", "")), (time.sleep(0.4), tab.evaluate(STRIPS))[1]], [4096, []])
    tab.evaluate("for (const k of Object.keys(localStorage)) if (k.startsWith('fill')) localStorage.removeItem(k); 1")
    f = again(b, tab, "Object.defineProperty(window, 'localStorage', { get() { throw new DOMException('refused', 'SecurityError'); } })").frame()
    server.stop()
    try:
        f.evaluate("localStorage.setItem('late', 'y'); 1")
        unkept = "Not saved, and this browser would not keep them: " + UNANSWERED
        eq("a browser that keeps no site data says so once a write is not saved", lambda: [tab.wait("%s === %s" % (STORAGE, json.dumps(unkept)), 5) and tab.evaluate(STORAGE), f.evaluate(H1 + " + localStorage.late")], [unkept, "fixturey"])
    finally:
        server.start()
    eq("and saves it once the server is back", lambda: [tab.wait("!document.querySelector('#strips [data-kind=storage]')", 12), saving(BOARD, lambda s: s.get("late") == "y").get("late")], [True, "y"])
    tab.frame().evaluate("localStorage.clear(); 1")
    eq("and once the page clears its storage, says nothing is unsaved, the viewer throwing nothing", lambda: [tab.wait("!%s.length" % STRIPS, 3), [e["params"]["exceptionDetails"].get("text") for e in b.chrome.events if e.get("sessionId") == tab.sid and e["method"] == "Runtime.exceptionThrown"]], [True, []])

LAN_KEEPS, LAN_SHARED, LAN_FULL = "artifacts/lan-keeps.html", "artifacts/lan-shared.html", "artifacts/lan-full.html"
STORAGE_SHOWN = "document.querySelectorAll('#strips [data-kind=storage]').length"

def lan_keeps(b):
    page(LAN_KEEPS)
    srv = threaded(Far)
    try:
        tab = visit(b, "http://127.0.0.1:%d/%s" % (srv.server_port, quote(LAN_KEEPS)))
        project = tab.evaluate("fetch('/_page?page=%s').then((r) => r.json()).then((at) => at.project)" % quote(LAN_KEEPS))
        mine = "dk-store:%s:%s:" % (project, LAN_KEEPS)
        tab.evaluate("localStorage.setItem(%s, 'x'.repeat(200 * 1024)); 1" % json.dumps("dk-store:000000000000:%s:big0" % LAN_KEEPS))
        f = again(b, tab).frame()
        def big(*keys):
            """What this browser keeps once the page, going round its client, posted each of these keys with 100 KB, or removed it: -2; and how many storage strips show."""
            f.evaluate("for (const i of %s) parent." % json.dumps(keys) + POST % "{ dk: 1, t: 'store', items: [['big' + Math.abs(i), i < 0 ? null : 'x'.repeat(100 * 1024)]] }" + "1")
            time.sleep(0.3)
            return [sorted(k[len(mine):] for k in entries(tab, mine + "big")), tab.evaluate(STORAGE_SHOWN)]
        eq("nor does the viewer keep more than 256 KB for a page that goes round its client, a key counted once however often written, another docroot's entries of the page not counted (a LAN viewer, criterion 7)", lambda: big(1, 1, 1, 2, 3), [["big1", "big2"], 1])
        f = again(b, tab).frame()
        eq("a reload takes the strip away and counts what is there (a LAN viewer)", lambda: [tab.evaluate(STORAGE_SHOWN), big(4), big(-1, -2, 4), big(1, 2)], [0, [["big1", "big2"], 1], [["big4"], 0], [["big1", "big4"], 1]])
        f.evaluate("parent." + POST % "{ dk: 1, t: 'store', clear: true }" + "1")
        eq("and so does a clear() (a LAN viewer)", lambda: big(), [[], 0])
        def one(size):
            f.evaluate("parent." + POST % ("{ dk: 1, t: 'store', items: [['c', %s]] }" % ("null" if size is None else "'x'.repeat(%d)" % size)) + "1")
            time.sleep(0.3)
            return [[len(v) for k, v in entries(tab, mine).items() if k == mine + "c"], tab.evaluate(STORAGE_SHOWN)]
        cap = 256 * 1024
        eq("the cap is 256 KB to the character: a key and a value that make it are kept, one more is refused (a LAN viewer)", lambda: [one(cap - 1), one(cap), one(None)], [[[cap - 1], 0], [[cap - 1], 1], [[], 0]])
    finally:
        srv.shutdown()

def lan_shares(b):
    page(LAN_SHARED)
    srv = threaded(Far)
    try:
        url = "http://127.0.0.1:%d/%s" % (srv.server_port, quote(LAN_SHARED))
        one = visit(b, url)
        first = one.frame()
        two = visit(b, url, beside=True)
        second = two.frame()
        def writes(f, *keys):
            """What both keep once this one's page posted each of these keys with 100 KB, or removed it: -2; and how many storage strips each shows."""
            f.evaluate("for (const i of %s) parent." % json.dumps(keys) + POST % "{ dk: 1, t: 'store', items: [['big' + Math.abs(i), i < 0 ? null : 'x'.repeat(100 * 1024)]] }" + "1")
            time.sleep(0.5)
            return [sorted(k.split(":")[-1] for k in entries(two, LAN_SHARED + ":big")), one.evaluate(STORAGE_SHOWN), two.evaluate(STORAGE_SHOWN)]
        eq("two tabs of a page keep 256 KB between them, and the one that is refused says so (a LAN viewer)", lambda: [writes(first, 1, 2), writes(second, 3)], [[["big1", "big2"], 0, 0], [["big1", "big2"], 0, 1]])
        second = again(b, two).frame()
        eq("so the next load writes (a LAN viewer)", lambda: [second.evaluate(TRY + "t(() => localStorage.setItem('after', '1'))"), two.wait("Object.keys(localStorage).some((k) => k.endsWith(':after'))", 2)], ["ok", True])
        eq("room the other one made is room here, told by the storage event (a LAN viewer)", lambda: [writes(first, -1), writes(second, 3)], [[["big2"], 0, 0], [["big2", "big3"], 0, 0]])
        writes(first, -9)
        two.evaluate("localStorage.clear(); 1")
        eq("all of it too (a LAN viewer)", lambda: writes(first, 4, 5), [["big4", "big5"], 0, 0])
    finally:
        srv.shutdown()

def lan_full(b):
    page(LAN_FULL)
    srv = threaded(Far)
    try:
        tab = visit(b, "http://127.0.0.1:%d/%s" % (srv.server_port, quote(LAN_FULL)))
        f = tab.frame()
        tab.evaluate("for (const size of [1 << 20, 1 << 10]) { try { for (let i = 0; ; i++) localStorage.setItem('fill' + size + i, 'x'.repeat(size)); } catch (e) { /* full */ } } 1")
        f.evaluate("localStorage.setItem('late', 'y'.repeat(4096)); 1")
        eq("storage-full strip shown (a LAN viewer)", lambda: (tab.wait(STORAGE_SHOWN), tab.evaluate("[%s, %s]" % (STORAGE, FOCUS)))[1], [FULL, "iframe"])
        f.evaluate("localStorage.setItem('small', 'z'); 1")
        eq("it stays while a change is not saved (a LAN viewer)", lambda: (time.sleep(0.4), tab.evaluate(STORAGE))[1], FULL)
        tab.evaluate("for (const k of Object.keys(localStorage)) if (k.startsWith('fill')) localStorage.removeItem(k); 1")
        f.evaluate("localStorage.setItem('next', 'z'); 1")
        eq("it goes, and the refused write is saved, with the next write there is room for (a LAN viewer)", lambda: (tab.wait("!" + STORAGE_SHOWN), sorted((k.split(":")[-1], len(v)) for k, v in entries(tab, LAN_FULL).items())), (True, [("late", 4096), ("next", 1), ("small", 1)]))
    finally:
        srv.shutdown()

# the viewer's /_state posts: their bodies, and the most at once
LOG = "{ const real = fetch; window.posts = []; window.flying = 0; window.most = 0; window.fetch = async (at, init) => { if (String(at) !== '/_state') return real(at, init); posts.push(JSON.parse(init.body)); most = Math.max(most, ++flying); try { return await real(at, init); } finally { flying--; } }; }"

@contextlib.contextmanager
def profile(b, url):
    """A tab at url in a browser context of its own, as a second browser profile on this machine opens it; the context goes after."""
    context = b.chrome.call("Target.createBrowserContext", {})["browserContextId"]
    try:
        sid = b.chrome.open(1280, 800, context)[1]
        b.chrome.call("Target.setAutoAttach", {"autoAttach": True, "waitForDebuggerOnStart": False, "flatten": True}, sid)
        b.chrome.call("Emulation.setUserAgentOverride", {"userAgent": browser_lib.UA}, sid)
        b.chrome.call("Page.navigate", {"url": url}, sid)
        tab = browser_lib.Tab(b.chrome, sid)
        tab.wait("location.href !== 'about:blank' && document.readyState === 'complete'", 10)
        yield tab
    finally:
        b.chrome.call("Target.disposeBrowserContext", {"browserContextId": context})

def state_file(name):
    with open(os.path.join(ROOT, ".state", m.pagedata.page_id(name) + ".json"), encoding="utf-8") as fh:
        return json.load(fh)

def saves(b):
    name = "artifacts/saves.html"
    url = server.url + "/" + name
    unsave()
    page(name)
    try:
        tab = visit(b, url)
        f = tab.frame()
        f.evaluate("localStorage.setItem('k', 'v'); 1")
        soon = saving(name, lambda s: s.get("k") == "v", 2).get("k")
        f.evaluate("for (let i = 0; i < 25; i++) setTimeout(() => localStorage.setItem('n' + i, String(i)), i * 150); 1")
        saving(name, lambda s: "n24" in s, 8)
        held = state_file(name)
        reread = reframed(tab, lambda: page(name, title="saved")).evaluate("localStorage.k")
        beside = visit(b, url, beside=True).frame().evaluate("localStorage.k")
        with profile(b, url) as there:
            profiled = there.frame().evaluate("localStorage.k")
        eq("a page's localStorage write reaches the server within 2 s, and a frame reload, a second tab and a second browser profile read it (criterion 1)",
           [soon, list(held), len(held["cids"]), reread, beside, profiled], ["v", ["page", "updated", "items", "cids"], 20, "v", "v", "v"])
        one = visit(b, url)
        first = one.frame()
        second = visit(b, url, beside=True).frame()
        first.evaluate("localStorage.setItem('a', '1'); 1")
        second.evaluate("localStorage.setItem('b', '1'); 1")
        both = saving(name, lambda s: "a" in s and "b" in s)
        first.evaluate("localStorage.setItem('k', '1'); 1")
        saving(name, lambda s: s.get("k") == "1")
        second.evaluate("localStorage.setItem('k', '2'); 1")
        eq("two tabs writing different keys keep both, and one key keeps the later arrival (criterion 4)", lambda: [both.get("a"), both.get("b"), saving(name, lambda s: s.get("k") == "2").get("k")], ["1", "1", "2"])
    finally:
        unsave()

def outbox(b):
    name = "artifacts/outbox.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + name, source=LOG)
        f = tab.frame()
        got = {}
        def rebuilt():
            got["x"] = reframed(tab, lambda: page(name, title="saved")).evaluate("localStorage.getItem('x')")
        def meanwhile():
            for k, v in (("b", "1"), ("c", "1"), ("b", "2")):
                f.evaluate("localStorage.setItem(%s, %s); 1" % (json.dumps(k), json.dumps(v)))
                time.sleep(0.15)
        with catching(b) as (caught, paused):
            caught(tab, lambda: f.evaluate("localStorage.setItem('a', '1'); 1"), "Request", "continueRequest", meanwhile, routes=("*/_state",))
            late = saving(name, lambda s: s.get("b") == "2")
            eq("with the server answering late, one /_state post is in flight and the writes meanwhile arrive as one later batch (criterion 4)",
               lambda: [tab.evaluate("posts.map((p) => p.ops)"), tab.evaluate("most"), late], [[[["set", "a", "1"]], [["set", "c", "1"], ["set", "b", "2"]]], 1, {"a": "1", "b": "2", "c": "1"}])
            caught(tab, lambda: f.evaluate("localStorage.setItem('x', '1'); 1"), "Request", "continueRequest", rebuilt, routes=("*/_state",))
        f = tab.frame()
        for one in ("localStorage.setItem('y', '1')", "localStorage.clear()", "localStorage.setItem('z', '1')"):
            f.evaluate(one + "; 1")
            time.sleep(0.15)
        cleared = saving(name, lambda s: s == {"z": "1"})
        cids = state_file(name)["cids"]
        eq("a save while a batch is in flight loses no op, each batch applied once and in order (criterion 25)",
           lambda: [got.get("x"), cleared, len(cids) == len(set(cids)), sorted(set(tab.evaluate("posts.map((p) => p.cid)"))) == sorted(cids)], ["1", {"z": "1"}, True, True])
        server.stop()
        try:
            f.evaluate("localStorage.setItem('p', '1'); 1")
            tab.wait("%s === %s" % (STORAGE, json.dumps("Not saved: " + UNANSWERED)), 5)
            f.evaluate("localStorage.clear(); localStorage.setItem('q', '2'); 1")
            time.sleep(0.4)
            down = [f.evaluate("[localStorage.getItem('p'), localStorage.getItem('q')]"), [[bool(re.fullmatch(r"dk-outbox:[0-9a-f]{12}:artifacts/outbox\.html:[0-9a-f]{16}", k)), ops] for k, ops in unsent(tab, name).items()], tab.evaluate(STORAGE)]
        finally:
            back = reframed(tab, server.start)
        eq("with the server stopped the page reads its writes, the outbox keeps them and the strip says Not saved; after a restart they are sent and the strip goes (criteria 6, 25)",
           lambda: [down, tab.wait("!document.querySelector('#strips [data-kind=storage]')", 12), (delivered(tab, name, 12), list(unsent(tab, name).values()))[1], saving(name, lambda s: s == {"q": "2"}), back.evaluate("[localStorage.getItem('p'), localStorage.getItem('q')]")],
           [[[None, "2"], [[True, [[["set", "p", "1"]], [["clear"], ["set", "q", "2"]]]]], "Not saved: " + UNANSWERED], True, [[]], {"q": "2"}, [None, "2"]])
    finally:
        unsave()

def state_post(name, ops, cid):
    """The status of another tab's /_state post of these ops for the page."""
    con = http.client.HTTPConnection("127.0.0.1", server.port, timeout=5)
    con.request("POST", "/_state", json.dumps({"page": "/" + name, "ops": ops, "cid": cid}), {"Content-Type": "application/json", "X-Design-Kit-State": "1"})
    answer = con.getresponse()
    answer.read()
    return answer.status

def refusals(b):
    name = "artifacts/refusals.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + name, source=LOG)
        f = tab.frame()
        stores = lambda items: f.evaluate("parent." + POST % ("{ dk: 1, t: 'store', items: %s }" % items) + "1")
        sized = lambda k, kb: "['%s', 'x'.repeat(%d * 1024)]" % (k, kb)
        stores("[%s, %s]" % (sized("big1", 100), sized("big2", 100)))
        saving(name, lambda s: "big2" in s)
        stores("[%s]" % sized("big3", 100))
        alone = [tab.wait("%s === %s" % (STORAGE, json.dumps(FULL)), 3) and tab.evaluate(STORAGE), "big3" in saved(name), tab.evaluate("posts.some((p) => p.ops.some((op) => op[1] === 'big3'))")]
        stores("[['s', '1']]")
        small = sorted(saving(name, lambda s: "s" in s))
        stores("[['big3', null]]")
        tab.wait("!document.querySelector('#strips [data-kind=storage]')", 3)
        other = state_post(name, [["set", "other", "y" * 50 * 1024]], "0" * 15 + "a")
        stores("[['big1', null], %s]" % sized("big4", 150))  # the viewer lets big4 by, the server's 256 KB holds other's 50 KB too
        removed = sorted(saving(name, lambda s: "big1" not in s))
        by_server = [tab.evaluate("posts.some((p) => p.ops.some((op) => op[1] === 'big4'))"), tab.wait("%s === %s" % (STORAGE, json.dumps(FULL)), 3) and tab.evaluate(STORAGE)]
        stores("[['t', '1']]")
        eq("a key refused for the page's 256 KB, by the viewer or by a 507, leaves room for a small write and lets the batch's removal through (criteria 3, 26)",
           lambda: [alone, small, other, removed, by_server, sorted(saving(name, lambda s: "t" in s))],
           [[FULL, False, False], ["big1", "big2", "s"], 200, ["big2", "other", "s"], [True, FULL], ["big2", "other", "s", "t"]])
        refused = {}
        with catching(b) as (caught, paused):
            for status, line in ((404, "no such page; nothing was saved"), (400, m.pagedata.OP_SHAPE)):
                caught(tab, lambda: f.evaluate("localStorage.setItem('n%d', '1'); 1" % status), "Request", "fulfillRequest", routes=("*/_state",), responseCode=status, body=base64.b64encode(json.dumps({"recorded": False, "error": line}).encode()).decode())
                refused[status] = [tab.wait("%s === %s" % (STORAGE, json.dumps("Not saved: " + line)), 3) and tab.evaluate(STORAGE), (delivered(tab, name), list(unsent(tab, name).values()))[1]]
            b.chrome.call("Fetch.enable", {"patterns": [{"urlPattern": "*/_state", "requestStage": "Request"}]}, tab.sid)
            f.evaluate("localStorage.setItem('r', '1'); 1")
            arrived, until = [], time.monotonic() + 30
            while time.monotonic() < until and (len(arrived) < 4 or time.monotonic() < arrived[-1] + 3):
                tab.evaluate("new Promise((r) => setTimeout(r, 30))")
                while paused:
                    arrived.append(time.monotonic())
                    b.chrome.call("Fetch.fulfillRequest", {"requestId": paused.pop(), "responseCode": 500, "body": base64.b64encode(b'{"recorded": false, "error": "could not write .state: test"}').decode()}, tab.sid)
            b.chrome.call("Fetch.disable", {}, tab.sid)
        failing = [len(arrived), [abs(later - sooner - want) <= 0.5 for sooner, later, want in zip(arrived, arrived[1:], (1, 4, 16))], tab.evaluate("new Set(posts.slice(-4).map((p) => p.cid)).size"),
                   tab.evaluate(STORAGE), [ops for ops in unsent(tab, name).values() if ops]]
        reframed(tab, lambda: page(name, title="saved"))
        eq("a 400 or 404 drops its batch and says why; a 500 is retried three times and kept (criterion 26)",
           lambda: [refused, failing, saving(name, lambda s: "r" in s).get("r")],
           [{404: ["Not saved: no such page; nothing was saved", [[]]], 400: ["Not saved: " + m.pagedata.OP_SHAPE, [[]]]},
            [4, [True] * 3, 1, "Not saved: could not write .state: test. Changes are kept in this browser and sent when it is back.", [[[["set", "r", "1"]]]]], "1"])
    finally:
        unsave()

def moves_in(b):
    name = "artifacts/moves.html"
    unsave()
    page(name)
    try:
        here, there = server.url, "http://localhost:%d" % server.port
        tab = visit(b, here + "/" + BOARD)
        project = tab.evaluate("fetch('/_page?page=%s').then((r) => r.json()).then((at) => at.project)" % quote(BOARD))
        prefix, board = "dk-store:%s:%s:" % (project, name), "design-kit:/" + name
        plant = lambda tab, items: tab.evaluate("".join("localStorage.setItem(%s, %s); " % (json.dumps(k), json.dumps(v)) for k, v in items) + "1")
        left = "Object.keys(localStorage).some((k) => k.startsWith(%s) || k === %s)" % (json.dumps(prefix), json.dumps(board))
        movein = "posts.filter((p) => p.movein).map((p) => p.movein.sort())"
        plant(tab, [(prefix + "a", "one"), (prefix + "s", "mine"), (board, "of 0.19.3")])
        tab = visit(b, here + "/" + name, source=LOG)
        first = [tab.frame().evaluate("[localStorage.a, localStorage.s, localStorage.getItem('design-kit:' + location.pathname)]"), saving(name, lambda s: len(s) == 3), tab.wait("!" + left, 3), (time.sleep(0.5), tab.evaluate(movein))[1]]
        tab = visit(b, there + "/" + BOARD)
        plant(tab, [(prefix + "b", "two"), (prefix + "a", "older")])
        tab = visit(b, there + "/" + name, source=LOG)
        second = [tab.frame().evaluate("[localStorage.a, localStorage.b]"), saving(name, lambda s: len(s) == 4), tab.wait("!" + left, 3), tab.evaluate(movein), tab.wait("(document.querySelector('#strips [data-kind=kept] p') || {}).textContent", 3)]
        eq("0.22.0 entries of two origins and a 0.19.3 board key move in once and leave the browser, the server's own keys kept (criterion 5)", [first, second],
           [[["one", "mine", "of 0.19.3"], {"a": "one", "s": "mine", board: "of 0.19.3"}, True, [[["a", "one"], [board, "of 0.19.3"], ["s", "mine"]]]],
            [["one", "two"], {"a": "one", "b": "two", "s": "mine", board: "of 0.19.3"}, True, [[["b", "two"]]], "1 older value in this browser was kept on the server's"]])
    finally:
        unsave()

KEPT_SAID = "(document.querySelector('#strips [data-kind=kept] p') || {}).textContent"

def leftover(prefix):
    """A JS expression: the keys this origin still holds under prefix, sorted."""
    return "Object.keys(localStorage).filter((k) => k.startsWith(%s)).map((k) => k.slice(%d)).sort()" % (json.dumps(prefix), len(prefix))
MOVEINS = "posts.filter((p) => p.movein).map((p) => p.movein.map(([k]) => k).sort())"

KEPT_HERE = "kept in this browser but not shown to the page: "

def moves_refused(b):
    name = "artifacts/moved-full.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + BOARD)
        project = tab.evaluate("fetch('/_page?page=%s').then((r) => r.json()).then((at) => at.project)" % quote(BOARD))
        prefix, long = "dk-store:%s:%s:" % (project, name), "k" * 300
        m.pagedata.state_apply(ROOT, name, [["set", "other", "y" * 200 * 1024]], "0" * 15 + "b")
        tab.evaluate("".join("localStorage.setItem(%s, %s); " % (json.dumps(prefix + k), json.dumps(v)) for k, v in (("a", "one"), (long, "long"), ("p", "x" * 50 * 1024), ("q", "x" * 60 * 1024))) + "1")
        reads = "[localStorage.getItem(%s), (localStorage.q || '').length]" % json.dumps(long)
        tab = visit(b, server.url + "/" + name, source=LOG)
        f = tab.frame()
        first = [sorted(k for k in saving(name, lambda s: "p" in s) if k != "other"), tab.wait("%s.length === 2 && %s" % (leftover(prefix), leftover(prefix)), 3), tab.wait(KEPT_SAID, 3), tab.evaluate(MOVEINS), f.evaluate(reads)]
        f = again(b, tab).frame()
        eq("a move-in the server refuses for the page's 256 KB posts what fits, keeps the rest and a key over 256 characters in this browser and out of the frame, the strip says once in the tab how many and why, and the tab's next load posts none (review fix K4, resolution 30)",
           lambda: [first, [(time.sleep(1), tab.evaluate(MOVEINS))[1], tab.evaluate(KEPT_SAID + " || null"), tab.evaluate(leftover(prefix)), f.evaluate(reads)]],
           [[["a", "p"], [long, "q"], "1 older value is " + KEPT_HERE + "a key is over 256 characters. 1 older value is " + KEPT_HERE + "this page's saved state would pass 256 KB", [["a", "p", "q"], ["a", "p"]], [None, 0]],
            [[], None, [long, "q"], [None, 0]]])
        eq("after that refusal and a reload a page write is saved, the kept entries counted nowhere and left in this browser (review fix K4)",
           lambda: [f.evaluate("{ %s t(() => localStorage.setItem('r', '1')) }" % TRY), saving(name, lambda s: "r" in s).get("r"), tab.evaluate(leftover(prefix))], ["ok", "1", [long, "q"]])
        f.evaluate("{ %s t(() => { localStorage.removeItem('a'); localStorage.removeItem(%s); localStorage.setItem('n', '1'); }) }" % (TRY, json.dumps(long)))
        f.evaluate("parent." + POST % ("{ dk: 1, t: 'store', items: [[%s, null], ['m', '1']] }" % json.dumps(long)) + "1")
        eq("a removal of the kept long key, by the page or in a store message beside other writes, is dropped alone: the other writes are saved and the entry stays (review fix K4)",
           lambda: [sorted(k for k in saving(name, lambda s: {"m", "n"} <= set(s) and "a" not in s) if k != "other"), tab.evaluate(leftover(prefix))], [["m", "n", "p", "r"], [long, "q"]])
        f.evaluate("localStorage.removeItem('q'); 1")
        f = again(b, tab).frame()
        eq("a kept entry the page never saw stays out of the frame after a removeItem of its key and a reload, and stays in this browser (review fix K4)",
           lambda: [f.evaluate("localStorage.getItem('q')"), tab.evaluate(leftover(prefix))], [None, [long, "q"]])
    finally:
        unsave()

def moves_kept(b):
    name = "artifacts/moved-kept.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + BOARD)
        project = tab.evaluate("fetch('/_page?page=%s').then((r) => r.json()).then((at) => at.project)" % quote(BOARD))
        prefix = "dk-store:%s:%s:" % (project, name)
        m.pagedata.state_apply(ROOT, name, [["set", "h", "server"]], "0" * 15 + "d")
        tab.evaluate("".join("localStorage.setItem(%s, %s); " % (json.dumps(prefix + k), json.dumps(v)) for k, v in (("a", "one"), ("b", "two"), ("h", "older"))) + "1")
        os.makedirs(os.path.join(ROOT, ".state"), 0o700, exist_ok=True)
        with open(os.path.join(ROOT, ".state", "filler"), "wb") as fh:
            fh.truncate(m.pagedata.STATE_TOTAL)
        reads, said = "[localStorage.a, localStorage.b, localStorage.h]", "2 older values are " + KEPT_HERE + m.pagedata.STATE_FULL
        tab = visit(b, server.url + "/" + name, source=LOG)
        f = tab.frame()
        first = [tab.wait(KEPT_SAID, 3), tab.evaluate(MOVEINS), tab.wait("%s.length === 2 && %s" % (leftover(prefix), leftover(prefix)), 3), f.evaluate(reads)]
        tab.evaluate("localStorage.setItem(%s, 'older'); 1" % json.dumps(prefix + "h"))
        f = again(b, tab).frame()
        second = [(time.sleep(1), tab.evaluate(MOVEINS))[1], tab.evaluate(KEPT_SAID + " || null"), tab.evaluate(leftover(prefix)), f.evaluate(reads)]
        tab = visit(b, server.url + "/" + name, source=LOG)
        tab.frame()
        held = "1 older value in this browser was kept on the server's"
        eq("a move-in refused as the state folder is full removes the entries of keys the server holds, at the refusal and at a load that posts nothing, keeps the rest in this browser, out of the frame from the next load, says so once in the tab, is not posted again by its next load, and a new tab tries once more (review fix K4, resolution 30)",
           lambda: [first, second, [tab.wait(KEPT_SAID, 3), tab.evaluate(MOVEINS), tab.evaluate(leftover(prefix))]],
           [[held + ". " + said, [["a", "b"]], ["a", "b"], ["one", "two", "server"]], [[], held, ["a", "b"], [None, None, "server"]], [said, [["a", "b"]], ["a", "b"]]])
    finally:
        unsave()

def moves_adopted(b):
    name = "artifacts/moved-adopted.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + BOARD)
        project = tab.evaluate("fetch('/_page?page=%s').then((r) => r.json()).then((at) => at.project)" % quote(BOARD))
        prefix, old = "dk-store:%s:%s:" % (project, name), [["a", "one"], ["b", "two"]]
        tab.evaluate("".join("localStorage.setItem(%s, %s); " % (json.dumps(prefix + k), json.dumps(v)) for k, v in old) + "1")
        plant(tab, "dk-outbox:%s:%s:%s" % (project, name, "f" * 16), "0", "[{ cid: %s, at: Date.now(), movein: %s, names: %s, gone: [], stay: [] }]" % (json.dumps("f" * 16), json.dumps(old), json.dumps([prefix + k for k, _ in old])))
        tab = visit(b, server.url + "/" + name, source=LOG)
        f = tab.frame()
        eq("a move-in waiting in an outbox this tab takes up seeds the frame and is posted once, with none of this tab's own beside it (review fix K4)",
           lambda: [f.evaluate("[localStorage.a, localStorage.b]"), saving(name, lambda s: len(s) == 2), tab.wait("!%s.length" % leftover(prefix), 3), (time.sleep(1), tab.evaluate(MOVEINS))[1], tab.evaluate(KEPT_SAID + " || null")],
           [["one", "two"], {"a": "one", "b": "two"}, True, [["a", "b"]], None])
    finally:
        unsave()

def full_after_outage(b):
    name = "artifacts/outage-full.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + name)
        f = tab.frame()
        server.stop()
        try:
            f.evaluate("localStorage.setItem('k', 'x'.repeat(20 * 1024)); 1")
            down = tab.wait("%s === %s" % (STORAGE, json.dumps("Not saved: " + UNANSWERED)), 5) and tab.evaluate(STORAGE)
            m.pagedata.state_apply(ROOT, name, [["set", "other", "y" * 250 * 1024]], "0" * 15 + "c")
        finally:
            server.start()
        eq("a batch kept through an outage, then refused with 507 for a page filled meanwhile, shows the FULL strip and no longer says it is kept (review fix K2)",
           lambda: [down, tab.wait("%s === %s" % (STORAGE, json.dumps(FULL)), 20) and tab.evaluate(STORAGE), "k" in saved(name)], ["Not saved: " + UNANSWERED, FULL, False])
    finally:
        unsave()

# counts the viewer's writes of an outbox to its origin
OUTBOX_WRITES = "window.outboxWrites = 0; { const real = Storage.prototype.setItem; Storage.prototype.setItem = function (k, v) { if (String(k).startsWith('dk-outbox:')) outboxWrites++; return real.call(this, k, v); }; }"

def many_writes(b):
    name = "artifacts/many.html"
    unsave()
    page(name)
    try:
        tab = visit(b, server.url + "/" + name, source=LOG + OUTBOX_WRITES)
        f = tab.frame()
        tab.evaluate("outboxWrites = 0; 1")
        f.evaluate("parent." + POST % "{ dk: 1, t: 'store', items: Array.from({ length: 500 }, (_, i) => ['k' + i, '1']) }" + "1")
        few = [len(saving(name, lambda s: len(s) == 500)), delivered(tab, name), tab.evaluate("outboxWrites < 10")]
        f.evaluate("parent." + POST % "{ dk: 1, t: 'store', items: Array.from({ length: 120000 }, (_, i) => [String.fromCharCode(0x4e00 + (i >> 8), 0x4e00 + (i & 255)), '']) }" + "1")
        eq("a store message of many keys writes the outbox once, and a batch of tiny ops is split under the server's 2 MiB body, each part recorded (review fix K2)",
           lambda: [few, len(saving(name, lambda s: len(s) == 120500, 30)), tab.evaluate("posts.length >= 3 && posts.every((p) => new TextEncoder().encode(JSON.stringify(p)).length < 2 * 1024 * 1024)"), tab.evaluate(STRIPS)],
           [[500, True, True], 120500, True, []])
    finally:
        unsave()

# this tab's id; the source a duplicated tab's first document runs, holding one; what removes every outbox of the part's page; /_state posts held until release()
ID = "JSON.parse(sessionStorage.getItem('dk-tab'))"
DUPLICATE = "try { sessionStorage.setItem('dk-tab', JSON.stringify(%s)) } catch (e) {}"
FORGET = "try { for (const k of Object.keys(localStorage)) if (k.startsWith('dk-outbox:') && k.includes(':artifacts/tabs.html:')) localStorage.removeItem(k); } catch (e) {}"
HOLD = "{ const real = fetch; let go; const held = new Promise((r) => { go = r; }); window.release = () => go(); window.fetch = (at, init) => (String(at) === '/_state' ? held.then(() => real(at, init)) : real(at, init)); }"

def plant(tab, name, alive, batches):
    """Another tab's outbox entry, its alive and batches given as JavaScript."""
    tab.evaluate("localStorage.setItem(%s, JSON.stringify({ alive: %s, batches: %s })); 1" % (json.dumps(name), alive, batches))

def tab_outboxes(b):
    name = "artifacts/tabs.html"
    url = server.url + "/" + name
    unsave()
    page(name)
    tab = None
    try:
        one = visit(b, url, source=FORGET)
        first = one.frame()
        two = visit(b, url, beside=True)
        second = two.frame()
        ids = [one.evaluate(ID), two.evaluate(ID)]
        three = visit(b, url, beside=True, source=DUPLICATE % json.dumps(ids[0]))
        third = three.frame()
        ids.append(three.evaluate(ID))
        holding = lambda n: "%s.filter(([k, batches]) => k.includes(%s) && batches.length).length === %d" % (OUTBOX, json.dumps(":%s:" % name), n)
        server.stop()
        try:
            first.evaluate("localStorage.setItem('one', '1'); 1")
            second.evaluate("localStorage.setItem('two', '1'); 1")
            one.wait(holding(2), 5)
            apart = [unsent(one, name), unsent(two, name)]
            third.evaluate("localStorage.setItem('three', '1'); 1")
            three.wait(holding(3), 5)
            listed = unsent(three, name)
        finally:
            server.start()
        prefix = min(listed).rsplit(":", 1)[0] + ":"
        mine = lambda kept: {k[len(prefix):]: ops for k, ops in kept.items() if ops}
        eq("two tabs' outboxes are kept apart, and a duplicated tab takes a new id (criterion 28)",
           lambda: [ids[2] != ids[0], mine(apart[0]), apart[0] == apart[1], mine(listed), sorted(saving(name, lambda s: len(s) == 3, 12))],
           [True, {ids[0]: [[["set", "one", "1"]]], ids[1]: [[["set", "two", "1"]]]}, True, {ids[0]: [[["set", "one", "1"]]], ids[1]: [[["set", "two", "1"]]], ids[2]: [[["set", "three", "1"]]]}, ["one", "three", "two"]])
        reader = visit(b, server.url + "/" + BOARD)  # a document of this origin while the server is stopped
        before = browser_lib.tabs(b)
        gone = visit(b, url, beside=True)
        target = (browser_lib.tabs(b) - before).pop()
        f = gone.frame()
        entry = prefix + gone.evaluate(ID)
        server.stop()
        try:
            f.evaluate("localStorage.setItem('gone', '1'); 1")
            cid = gone.wait("(JSON.parse(localStorage.getItem(%s)) || {}).batches?.[0]?.cid" % json.dumps(entry), 5)
            browser_lib.close(b, [target])
            goodbye = reader.wait("(JSON.parse(localStorage.getItem(%s)) || {}).alive === 0" % json.dumps(entry), 5)
        finally:
            server.start()
        tab = visit(b, url, beside=True, source=HOLD)
        unanswered = [tab.frame().evaluate("localStorage.gone"), "gone" in saved(name), tab.evaluate("localStorage.getItem(%s) !== null" % json.dumps(entry))]
        tab.evaluate("release(); 1")
        adopted = [saving(name, lambda s: "gone" in s, 12).get("gone"), cid in state_file(name)["cids"], tab.wait("localStorage.getItem(%s) === null" % json.dumps(entry), 3)]
        stale = prefix + "c" * 16
        plant(tab, stale, "Date.now() - 130000", '[{ cid: "cccccccccccccccc", at: Date.now(), ops: [["set", "stale", "1"]], sent: true }]')
        again(b, tab).evaluate("release(); 1")
        taken = [saving(name, lambda s: "stale" in s, 12).get("stale"), "c" * 16 in state_file(name)["cids"], tab.wait("localStorage.getItem(%s) === null" % json.dumps(stale), 3)]
        eq("a closed tab's outbox is adopted once its owner is gone, sent with its own cids, then deleted (criterion 28)",
           lambda: [bool(cid), goodbye, unanswered, adopted, taken], [True, True, ["1", False, True], ["1", True, True], ["1", True, True]])
        young = prefix + "e" * 16
        plant(tab, young, "Date.now() - 30000", '[{ cid: "eeeeeeeeeeeeeeee", at: Date.now(), ops: [["set", "young", "1"]], sent: true }]')
        again(b, tab).evaluate("release(); 1")
        eq("an outbox whose owner was alive under 2 minutes ago is left alone (criterion 28)",
           lambda: [tab.evaluate("JSON.parse(localStorage.getItem(%s)).alive < Date.now() - 25000" % json.dumps(young)), "young" in saving(name, lambda s: "young" in s, 2)], [True, False])
        tab.evaluate("localStorage.removeItem(%s); 1" % json.dumps(young))
        old = prefix + "d" * 16
        plant(tab, old, "0", '[{ cid: "dddddddddddddddd", at: Date.now() - 25 * 3600 * 1000, ops: [["set", "old1", "1"], ["set", "old2", "1"]], sent: true }]')
        again(b, tab).evaluate("release(); 1")
        dropped = "Not saved: 2 changes older than a day were dropped."
        eq("batches older than 24 hours are dropped and the strip says how many (criterion 28)",
           lambda: [tab.wait("localStorage.getItem(%s) === null" % json.dumps(old), 3), sorted(k for k in saving(name, lambda s: "old1" in s or "old2" in s, 2) if k.startswith("old")), tab.wait("%s === %s" % (STORAGE, json.dumps(dropped)), 3) and tab.evaluate(STORAGE)],
           [True, [], dropped])
    finally:
        if tab:
            tab.evaluate(FORGET + " 1")
        unsave()

def drops(b):
    name = "decks/writes.html"
    writes = "<script>let n = 0; setInterval(() => localStorage.setItem('n', ++n), 10); let k = 0; setInterval(() => parent.postMessage({ dk: 1, t: 'pong', n: k++ % 2 ? 1 : 1e9 }, '*'), 40)</script>"
    page(name, head=writes)
    tab = visit(b, server.url + "/" + name)
    again(b, tab, HEARD)
    tab.wait("heard.includes('ready')", 10)
    tab.evaluate("new MutationObserver(() => heard.push('replaced')).observe(document.querySelector('#frame'), { childList: true }); 1")
    reframed(tab, lambda: page(name, title="saved", head=writes))
    # the save asks for a snapshot before it pings: with no write left to send, the snapshot's answer is the last before the pong
    eq("a frame is replaced once its last write is in", lambda: tab.evaluate("(() => { const s = heard.filter((t) => t !== 'forged').join().split(',replaced')[0].split(','); return [s[s.length - 1], s.lastIndexOf('pong') > s.lastIndexOf('snapshot')]; })()"), ["pong", True])
    tab.evaluate("window.deaf = true")
    eq("a frame that does not answer is replaced all the same", lambda: reframed(tab, lambda: page(name, title="unanswered")).evaluate(H1), "unanswered")
    eq("and no sooner for a pong that answers no ping, or an earlier one", lambda: tab.evaluate("heard.join().split(',replaced')[1].split(',pong').pop().split('forged').length > 3"), True)

def gone(b):
    page("decks/going.html", title="going")
    tab = visit(b, server.url + "/decks/going.html")
    tab.frame()
    os.unlink(os.path.join(ROOT, "decks/going.html"))
    eq("a page deleted while open says so, its frame answering or not", lambda: (tab.wait(STRIPS + ".length", 8), time.sleep(2.2), tab.evaluate(STRIPS))[2], ["This page was deleted"])
    server.stop()
    eq("then a lost server too", lambda: (tab.wait(STRIPS + ".length > 1", 8), tab.evaluate(STRIPS))[1], ["This page was deleted", "Preview server stopped; retrying"])
    server.start()
    eq("and once it is back, the deleted page alone", lambda: (tab.wait(STRIPS + ".length === 1", 8), tab.evaluate(STRIPS))[1], ["This page was deleted"])
    page("decks/going.html", title="back")
    eq("the page shows again when it returns", lambda: (tab.wait("!%s.length" % STRIPS, 12), tab.wait("document.title === 'back'"), tab.frame().evaluate(H1))[1:], (True, "back"))

def lost(b):
    tab = visit(b, server.url + "/" + BOARD)
    tab.frame()
    tab.evaluate("window.mark = document.querySelector('iframe'); window.was = window.mark.src; window.said = 0; new MutationObserver((all) => { for (const one of all) window.said += one.addedNodes.length; }).observe(document.querySelector('#strips'), { childList: true, subtree: true }); document.querySelector('#notes').focus(); 1")
    server.stop()
    eq("server lost strip", lambda: (tab.wait(STRIPS + ".length", 8), tab.evaluate("[%s, document.querySelector('#strips').getAttribute('aria-live'), %s]" % (STRIPS, FOCUS)))[1], [["Preview server stopped; retrying"], "polite", "notes"])
    time.sleep(3.5)
    eq("the strip is said once, however often the viewer retries", lambda: tab.evaluate("[window.said, %s.length]" % STRIPS), [1, 1])
    server.start()
    eq("the strip goes when the server answers again", lambda: tab.wait("!%s.length" % STRIPS, 12), True)
    eq("the frame is then a new one, at the new server's address for the page; the bar stayed", lambda: (tab.wait("document.querySelector('iframe') !== window.mark"), tab.frame().evaluate(H1), tab.evaluate("[document.querySelector('iframe').src !== window.was, %s]" % FOCUS))[1:], ("fixture", [True, "notes"]))
    writes(tab, tab.frame(), "half a note")
    def newer():
        server.stop()
        server.start(first="m.SERVER_VERSION += 1")
    eq("a viewer older than the server that came back keeps a draft: the frame alone is new", lambda: (reframed(tab, newer).evaluate(H1), tab.evaluate("[!!window.was, document.querySelector('textarea').value]")), ("fixture", [True, "half a note"]))
    press(tab, CANCEL)
    newer()
    eq("a viewer older than the server that came back reloads itself", lambda: (tab.wait("!window.was && document.body.dataset.version === '%d'" % (m.SERVER_VERSION + 1), 12), tab.frame().evaluate(H1))[1], "fixture")
    server.stop()
    server.start()

# the first retry of a lost stream four times as late
LATE = "{ const real = setTimeout; window.setTimeout = (fn, ms) => real(fn, ms === 1000 ? 4000 : ms); } { const real = EventSource; window.streams = 0; window.EventSource = class extends real { constructor(...at) { super(...at); streams++; } }; }"

def regains(b):
    name = "decks/regained.html"
    page(name, title="first")
    tab = visit(b, server.url + "/" + name, source=LATE)
    tab.frame()
    server.stop()
    server.start()
    tab.wait(STRIPS + ".length", 5)
    until = time.monotonic() + 4.5
    reframed(tab, lambda: tab.evaluate("location.hash = '#/2'; 1"))
    tab.evaluate("window.built = 0; new MutationObserver(() => { built++; }).observe(document.querySelector('#frame'), { childList: true }); 1")
    eq("a page asked for while its stream is lost has it again at once, and no second frame", lambda: [time.sleep(1), tab.evaluate("[%s, streams, built]" % STRIPS)][1], [[], 2, 0])
    page(name, title="second")
    eq("so a save made before the retry is not missed", lambda: tab.wait("document.title === 'second'", 4), True)
    time.sleep(max(0, until - time.monotonic()))
    eq("nor framed twice, as the retry is dropped", lambda: [time.sleep(1), tab.evaluate("[streams, built]")][1], [2, 1])

def gallery(b):
    for at in ("/_gallery", "/", "/index.html"):
        tab = visit(b, server.url + at)
        eq("the gallery answers at %s, its pages sandboxed" % at, lambda: tab.evaluate("[document.title, [...document.querySelectorAll('iframe')].every((f) => f.getAttribute('sandbox') === 'allow-scripts' && f.getAttribute('src').startsWith('/_c/')), document.querySelectorAll('iframe').length > 5]"), ["design-kit gallery", True, True])
    eq("a thumbnail is a page in its null origin", lambda: browser_lib.Frame(tab, b.chrome.children[tab.sid][0]).evaluate("self.origin"), "null")  # the first: Chrome paints no thumbnail below the window
    tab.evaluate("window.mark = 1")
    page("decks/new.html", title="a new deck")
    eq("the gallery reloads on a save, under its own policy", lambda: (tab.wait("!window.mark && document.readyState !== 'loading' && document.body.textContent.includes('a new deck')", 8), logged(b, tab))[1], [])
    tab.evaluate("document.querySelector('a.card[href^=\"/motion/a\"]').click(); 1")
    eq("a card opens its page in the viewer", lambda: (tab.wait("document.body.dataset.page", 8), tab.frame().evaluate(H1))[0], OWN + "index.html")

def filters(b):
    # the cards a person sees: offsetParent is null for a hidden one, also where a.card's display:block would override [hidden]
    SHOWN = "[...document.querySelectorAll('a.card')].filter((a) => a.offsetParent !== null).map((a) => a.getAttribute('href'))"
    page("decks/filter-alpha.html", title="Alpha filter")
    page("decks/filter-beta.html", title="Beta")
    page("decks/filter-mark.html", title="&lt;b&gt;bold&lt;/b&gt;")
    tab = visit(b, server.url + "/_gallery")
    every, before = tab.evaluate("[document.querySelectorAll('a.card').length, history.length]")
    def filled(text):
        tab.evaluate("((f) => { f.value = %s; f.dispatchEvent(new Event('input')); return 1; })(document.querySelector('#filter'))" % json.dumps(text))
    def typed(text):
        filled("")
        tab.click(*tab.at("#filter"))
        for ch in text:
            tab.key(ch)
    eq("the gallery's filter narrows the cards by title", lambda: [typed("alpha"), tab.evaluate(SHOWN)][1], ["/decks/filter-alpha.html"])
    eq("the filter is kept in the address's hash, replaced, never pushed", lambda: tab.evaluate("[location.hash, history.length]"), ["#q=alpha", before])
    eq("the filter narrows the cards by path", lambda: [typed("filter-be"), tab.evaluate(SHOWN)][1], ["/decks/filter-beta.html"])
    eq("no match says No page matches and hides every group",
       lambda: [typed("zzqq"), tab.evaluate("[document.querySelector('#nomatch').textContent, %s, [...document.querySelectorAll('h2')].filter((h) => h.offsetParent !== null && h.nextElementSibling && h.nextElementSibling.matches('.grid')).map((h) => h.textContent)]" % SHOWN)][1],
       ["No page matches", [], []])
    eq("an empty filter shows every card", lambda: [typed(""), tab.evaluate("[%s.length, document.querySelector('#nomatch').textContent]" % SHOWN)][1], [every, ""])
    eq("a title holding markup is shown as text",
       lambda: [typed("bold"), tab.evaluate("[%s, ((t) => [!!t.querySelector('b'), t.textContent.startsWith('<b>bold</b>')])(document.querySelector('a.card[href=\"/decks/filter-mark.html\"] .t'))]" % SHOWN)][1],
       [["/decks/filter-mark.html"], [False, True]])
    typed("alpha")
    for _ in range(2):
        tab.key("ArrowLeft")
    page("decks/filter-beta.html", title="Beta")
    eq("a card-only refresh keeps a filtered-out card hidden", lambda: [time.sleep(2.5), tab.evaluate(SHOWN)][1], ["/decks/filter-alpha.html"])
    tab.evaluate("window.mark = 1")
    page("decks/filter-gamma.html", title="Gamma")
    eq("a whole gallery reload keeps the filter, focused, with its caret",
       lambda: [tab.wait("!window.mark && document.readyState === 'complete'", 8), tab.evaluate("((f) => [document.activeElement.id, f.value, f.selectionStart, f.selectionEnd, location.hash, %s])(document.querySelector('#filter'))" % SHOWN)][1],
       ["filter", "alpha", 3, 3, "#q=alpha", ["/decks/filter-alpha.html"]])
    tab = visit(b, server.url + "/_gallery")
    WHERE, BETA = "(document.activeElement.id || document.activeElement.getAttribute('href') || document.activeElement.localName)", "document.querySelector('a.card[href=\"/decks/filter-beta.html\"]')"
    def taken():
        tab.evaluate("((f) => { f.inert = false; f.focus(); f.inert = true; return 1; })(document.querySelector('a.card[href=\"/decks/filter-alpha.html\"] iframe'))")
        tab.wait("document.activeElement.id === 'filter'", 1)
        return tab.evaluate(WHERE)
    def back():
        tab.click(*tab.at("#filter"))
        alone = taken()
        time.sleep(0.3)  # past the 200 ms in which the gallery gives a take back
        tab.evaluate(BETA + ".focus(); 1")
        was = tab.evaluate(WHERE)
        filled("alpha")
        return [alone, was, tab.evaluate(BETA + ".offsetParent === null"), taken()]
    eq("the gallery gives the focus back to the filter, never to a hidden card", back, ["filter", "/decks/filter-beta.html", True, "filter"])
    def empty_text():
        filled("zzqq")
        text, fg, bg = tab.evaluate("((e) => [e.textContent, getComputedStyle(e).color, getComputedStyle(document.body).backgroundColor])(document.querySelector('.empty'))")
        ratio = film.contrast(*("#%02x%02x%02x" % tuple(int(n) for n in re.findall(r"\d+", c)[:3]) for c in (fg, bg)))
        return [text, ratio >= 4.5 or round(ratio, 3)]
    eq("the gallery's empty text meets 4.5:1", empty_text, ["No page matches", True])

# every load of a card's thumbnail, by the card's link, from before the gallery's own script
LOADS = "window.loads = {}; document.addEventListener('load', (e) => { const a = e.target.closest && e.target.closest('a.card'); if (a) loads[a.getAttribute('href')] = (loads[a.getAttribute('href')] || 0) + 1; }, true);"
CARDS = "[window.mark, [...document.querySelectorAll('a.card')].map((a) => a.getAttribute('href')), window.loads, document.querySelector('a.card[href=\"/artifacts/a.html\"] .p').textContent]"
# the words of the strip's first step, where the server draws it, under the title; null with no strip
STRIP = "((o) => o ? o.previousElementSibling.localName === 'h1' && o.querySelector('span').textContent : null)(document.querySelector('ol.flow')) === %s"
FOCUSED = "document.activeElement.getAttribute('href')"

def cards(b):
    there_root = os.path.join(os.path.dirname(ROOT), "cards")
    def write(name, title, body=""):
        path = os.path.join(there_root, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as fh:
            fh.write("<!doctype html><html><head><title>%s</title></head><body><h1>%s</h1>%s</body></html>" % (title, title, body))
        return path
    for days, one in ((3, "a"), (2, "b"), (1, "c")):  # a oldest: the gallery lists c, b, a, and a whole reload after a's save would put a first
        old = time.time() - days * 86400
        os.utime(write("artifacts/%s.html" % one, one), (old, old))
    there = Server(there_root)
    there.start()
    try:
        a = visit(b, there.url + "/artifacts/a.html"); a.frame()
        other = visit(b, there.url + "/artifacts/b.html", beside=True); other.frame()
        g = visit(b, there.url + "/_gallery", beside=True, source=LOADS)
        g.wait("Object.values(window.loads).length === 3 && Object.values(window.loads).every((n) => n === 1)", 8)
        for tab in (a, other):
            tab.evaluate(MARK)
        g.evaluate("window.mark = 1")
        saved = write("artifacts/a.html", "a", "<p>saved</p>")
        when = time.strftime("%Y-%m-%d %H:%M", time.localtime(os.stat(saved).st_mtime))
        eq("a save of a.html reloads its viewer alone and refreshes its gallery card alone, in its place, with its new time (spec 1, 2)",
           lambda: [a.wait(NEW, 8), (g.wait("window.loads['/artifacts/a.html'] === 2", 8), time.sleep(1.5), other.evaluate(NEW))[2], g.evaluate(CARDS)],
           [True, False, [1, ["/artifacts/c.html", "/artifacts/b.html", "/artifacts/a.html"], {"/artifacts/a.html": 2, "/artifacts/b.html": 1, "/artifacts/c.html": 1}, "artifacts/a.html · " + when]])
        whole = []
        for change in (lambda: write("artifacts/d.html", "d"), lambda: write("artifacts/b.html", "b again"), lambda: os.unlink(os.path.join(there_root, "artifacts/c.html"))):
            g.evaluate("window.mark = 1")
            change()
            whole.append(g.wait("!window.mark && document.readyState === 'complete'", 8))
        eq("a page added, retitled or removed reloads the gallery whole (spec 2)", whole, [True] * 3)
        g.wait("Object.values(window.loads).length === 3 && Object.values(window.loads).every((n) => n === 1)", 8)
        loads, focused = g.evaluate("window.loads"), g.evaluate("window.mark = 1; document.querySelector('a.card').focus(); " + FOCUSED)
        drawn = []
        for stamp in ("aaaaaaaaaaaa", "bbbbbbbbbbbb", None):
            with open(os.path.join(there_root, "workshop.json"), "w") as fh:
                json.dump({"system": {"stamp": stamp}} if stamp else {}, fh)
            drawn.append(g.wait(STRIP % json.dumps('tokens "%s"' % stamp if stamp else None), 2))
        eq("the gallery redraws its flow strip in place when a workshop step changes", lambda: [drawn, g.evaluate("[window.mark, window.loads, %s]" % FOCUSED)], [[True] * 3, [1, loads, focused]])
    finally:
        there.stop()

def recorded(name="decisions.jsonl"):
    try:
        with open(os.path.join(ROOT, name), encoding="utf-8") as fh:
            return [json.loads(line) for line in fh]
    except FileNotFoundError:
        return []

def chosen():
    return [[r["board"], r["picked"], r["knobs"], r["text"]] for r in recorded()]

def forget(name="decisions.jsonl"):
    if recorded(name):
        os.unlink(os.path.join(ROOT, name))

PICK = "#strips [data-kind=pick]"
SEND, DISCARD = PICK + " button.primary", PICK + " button:last-child"
THERE, GONE = "!!document.querySelector('%s')" % PICK, "!document.querySelector('%s')" % PICK
PARTS = "[...document.querySelectorAll('%s > *')].map((e) => [e.localName, e.textContent])" % PICK
ROWS = "[...document.querySelectorAll('%s li')].map((e) => e.textContent)" % PICK
HEAD = "(document.querySelector('%s p') || { textContent: '' }).textContent" % PICK
KEPT = "Object.keys(sessionStorage).filter((k) => k.startsWith('dk-pick:')).map((k) => k.split(':')[2])"
ACTS, PACE = 0.9, 1.7  # s: past the 600 ms in which Send pick and Discard do nothing, and past the 1.5 s in which a page cannot change the strips again

def says(f, picked=None, knobs=None, text=None, **more):
    """The page reports a pick."""
    f.evaluate("parent." + POST % json.dumps(dict({"dk": 1, "t": "pick", "picked": picked, "knobs": knobs or {}, "text": text or {}}, **more)) + "1")

def offered(tab, f, *args, **more):
    """The page reports a pick; its strip is there and can be acted on."""
    says(f, *args, **more)
    if not tab.wait(THERE, 4):
        raise TimeoutError("no pick strip")
    time.sleep(ACTS)

def press(tab, selector, how="click"):
    if not tab.evaluate("!!document.querySelector(%s)" % json.dumps(selector)):
        raise LookupError("nothing to press: no %s" % selector)
    if how == "click":
        return tab.click(*tab.at(selector))
    tab.evaluate("document.querySelector(%s).focus(); 1" % json.dumps(selector))
    tab.key(how)

def fitted(tab, f):
    """Once the frame is drawn where a strip or the drawer left it: until then Chrome takes a click for where it was."""
    f.wait("innerHeight + ' ' + innerWidth === %s" % json.dumps(tab.evaluate("(({ clientHeight, clientWidth }) => clientHeight + ' ' + clientWidth)(document.querySelector('iframe'))")))
    for one in (f, tab):
        one.evaluate(browser_lib.check.SETTLE_JS)

def toggle(tab, f, times=1):
    """Clicks on the first artboard's Pick this, near enough to each other for the board to report them once."""
    fitted(tab, f)
    for _ in range(times):
        tab.click(*f.at('[data-act="pick"]'))

def picks(b):
    forget()
    saved = {"knobs": {"all": {"space": 12}}, "text": {}, "picked": None}
    tab = visit(b, server.url + "/" + BOARD)
    tab.evaluate("localStorage.setItem('design-kit:/%s', %s); 1" % (OLD, json.dumps(json.dumps(saved))))
    b.chrome.call("Page.navigate", {"url": server.url + "/" + OLD}, tab.sid)
    tab.wait("document.body.dataset.page === '%s'" % OLD)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    time.sleep(0.8)
    eq("a board of 0.19.3 keeps its saved knobs, and saved state alone shows no strip", lambda: [f.evaluate("window.designKit.state()"), tab.evaluate(STRIPS)], [saved, []])
    f.evaluate("window.toasts = []; new MutationObserver(() => toasts.push(document.querySelector('#dk-toast').textContent)).observe(document.querySelector('#dk-toast'), { childList: true }); 1")
    toggle(tab, f)
    want = [["p", "Artboard 1 picked"], ["ul", "All artboards: spacing base 12px"], ["button", "Send pick"], ["button", "Discard"]]
    eq("Pick shows the strip and writes no row", lambda: [tab.wait(HEAD, 3), tab.evaluate(PARTS), recorded()][1:], [want, []])
    eq("old board shows no Recorded before Send", lambda: [time.sleep(0.4), tab.evaluate(HEAD), f.evaluate("toasts")][1:], ["Artboard 1 picked", ["Picked One"]])
    eq("the strip takes no focus", lambda: tab.evaluate(FOCUS), "iframe")
    with open(os.path.join(ROOT, OLD), encoding="utf-8") as fh:
        board = fh.read()
    for what, happen in (("a frame reload", lambda: reframed(tab, lambda: put(OLD, board))), ("a tab reload", lambda: again(b, tab).frame()), ("a server restart", lambda: reframed(tab, lambda: (server.stop(), server.start())))):
        eq("an unsent strip survives " + what, lambda: [happen(), time.sleep(0.2), tab.evaluate(PARTS), recorded()][2:], [want, []])
    b.chrome.call("Page.navigate", {"url": server.url + "/decks/fixture.html"}, tab.sid)
    tab.wait("document.body.dataset.page === 'decks/fixture.html'")
    tab.frame()
    away = tab.evaluate(STRIPS)
    tab.evaluate("history.back(); 1")
    eq("a link away does not show it, and one back does again", lambda: [away, tab.wait("document.body.dataset.page === '%s' && %s" % (OLD, THERE)), tab.evaluate(PARTS)], [[], True, want])
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    time.sleep(ACTS)
    tab.click(*f.at(".dk-help"))
    press(tab, SEND)
    row = ["old.html", 1, {"all": {"space": 12}}, {}]
    eq("Send pick writes exactly one row, at the first click that comes from the page", lambda: [tab.wait(GONE), time.sleep(0.2), chosen(), tab.evaluate(KEPT)][2:], [[row], []])
    eq("which a session reads as the user's", lambda: [m.picks.pick_line(r, m._clean, m._hidden)["confirmed"] for r in recorded()], [True])
    f = again(b, tab).frame()
    tab.wait(FOCUS + " === 'iframe'")
    eq("a recorded pick does not come back", lambda: [time.sleep(0.3), tab.evaluate(STRIPS)][1], [])
    toggle(tab, f, 2)
    eq("picking the same artboard again after a Send shows the strip again", lambda: [tab.wait(HEAD, 3), tab.evaluate(PARTS)][1], want)
    time.sleep(ACTS)
    press(tab, DISCARD)
    eq("Discard takes it away and writes nothing", lambda: [tab.wait(GONE), tab.evaluate(KEPT), chosen()], [True, [], [row]])
    toggle(tab, f, 2)
    eq("and after a Discard", lambda: [tab.wait(HEAD, 3), tab.evaluate(PARTS)][1], want)
    toggle(tab, f)
    eq("a null pick reads Changes, no artboard picked", lambda: [tab.wait(HEAD + ".startsWith('Changes')", 4), tab.evaluate(HEAD)][1], "Changes, no artboard picked Updated")
    f.evaluate("document.querySelector('[data-act=\"reset-all\"]').click(); 1")
    eq("a cleared one Pick cleared", lambda: [tab.wait(HEAD + ".startsWith('Pick')", 4), tab.evaluate(PARTS)][1], [["p", "Pick cleared Updated"], ["button", "Send pick"], ["button", "Discard"]])

    tab = visit(b, server.url + "/decks/fixture.html")
    says(tab.frame(), 1, {"all": {"space": 12}})
    eq("a pick from a page outside boards/ shows no strip", lambda: [time.sleep(0.4), tab.evaluate("[%s, %s]" % (STRIPS, KEPT))][1], [[], []])
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    for wrong in ("picked: 1", "picked: '1', knobs: {}, text: {}", "picked: 1, knobs: [], text: {}", "picked: 1, knobs: {}, text: null", "picked: 1.5, knobs: {}, text: {}"):
        f.evaluate("parent." + POST % ("{ dk: 1, t: 'pick', %s }" % wrong) + "1")
    eq("nor does a report of another shape", lambda: [time.sleep(0.3), tab.evaluate(STRIPS)][1], [])
    offered(tab, f, 2, board="other.html", cid="0" * 16, prompt="do this")
    press(tab, SEND)
    eq("a message naming another board is filed under the viewer's page", lambda: [tab.wait(GONE), chosen(), [r["cid"] == "0" * 16 or "do this" in r["prompt"] for r in recorded()]][1:], [[["fixture.html", 2, {}, {}]], [False]])
    other = "boards/deep/other.html"
    page(other)
    tab = visit(b, server.url + "/" + BOARD)
    offered(tab, tab.frame(), 3)
    b.chrome.call("Page.navigate", {"url": server.url + "/" + other}, tab.sid)
    tab.wait("document.body.dataset.page === '%s'" % other)
    offered(tab, tab.frame(), 4)
    press(tab, SEND)
    eq("another board has a strip of its own, and leaves this one's", lambda: [tab.wait(GONE), chosen()[1:], tab.evaluate(KEPT)][1:], [[["other.html", 4, {}, {}]], [BOARD]])
    os.unlink(os.path.join(ROOT, other))
    second, both = os.path.join(os.path.dirname(ROOT), "second"), "boards/both.html"
    page(both)
    os.makedirs(os.path.join(second, "boards"), exist_ok=True)
    with open(os.path.join(second, both), "w") as fh:
        fh.write("<h1>second</h1>")
    tab = visit(b, server.url + "/" + both)
    offered(tab, tab.frame(), 5)
    try:
        eq("another docroot on the same port is not offered it", lambda: [reframed(tab, lambda: (server.stop(), server.start(root=second))).evaluate(H1), tab.evaluate(STRIPS)], ["second", []])
    finally:
        eq("and it is back with its own", lambda: [reframed(tab, lambda: (server.stop(), server.start())) and tab.evaluate(HEAD)], ["Artboard 5 picked"])

def values(b):
    forget()
    rlo, markup = chr(0x202e), "<img src=x onerror=alert(1)>"
    raw = {"picked": 2,
           "knobs": {"all": {"space": 99, "radius": -3, "hue": 361.5, "type": 0.1, "density": 1.2345, "scheme": "dark", "zoom": 2}, "3": {}, "2": {"scheme": "blue", "space": "12", "radius": True}, "1": {"type": 1.05, "hue": 7}, "100": {"space": 1}, "x": {"space": 1}},
           "text": {"2": {"h1:0": {"was": "One", "now": ""}, "H1": {"was": "a", "now": "b"}, "p:1": {"was": "x"}}, "1": {"h1:0/a:2": {"was": markup, "now": "y" * 600}, "p:0": {"was": chr(0x1f600) * 501, "now": "a" + chr(0xd800) + "b" + rlo + "c"}, "constructor": {"was": "q", "now": "r"}}, "7": {}, "all": {"p:9": {"was": "a", "now": "b"}}}}
    tab = visit(b, server.url + "/" + BOARD)
    tab.evaluate("window.posted = []; { const real = fetch; window.fetch = (at, init) => { if (init && init.body) posted.push(JSON.parse(init.body)); return real(at, init); }; } 1")
    f = tab.frame()
    f.evaluate("parent." + POST % "{ dk: 1, t: 'pick', picked: 100, knobs: { all: { space: NaN, radius: Infinity, hue: -0 } }, text: {} }" + "1")
    eq("an artboard past 99 is none, a number that is none is dropped, one past a bound is moved to it", lambda: [tab.wait(HEAD), tab.evaluate("[%s, %s]" % (HEAD, ROWS))][1], ["Changes, no artboard picked", ["All artboards: corner radius 64px", "All artboards: accent hue 0°"]])
    time.sleep(PACE)
    says(f, **raw)
    tab.wait(HEAD + ".includes('Updated')", 3)
    stored = m.picks.clean_pick(dict(raw, board="fixture.html"), m._clean, m._hidden)[0]
    shown = tab.evaluate(ROWS)
    time.sleep(ACTS)
    press(tab, SEND)
    tab.wait(GONE)
    eq("the viewer clamps a pick as picks.py does", chosen, [[stored[k] for k in ("board", "picked", "knobs", "text")]])
    eq("and posts what it clamped", lambda: [{k: v for k, v in one.items() if k not in ("cid", "project")} for one in tab.evaluate("posted")], [stored])
    knobs = [m.picks._words({name: v}) for own in stored["knobs"].values() for name, v in own.items()]
    texts = [t.replace(rlo, "U+202E") for edits in stored["text"].values() for path, e in edits.items() for t in (path, e["was"], e["now"])]
    eq("every value sent is in the strip's text, a character that draws nothing as its number", lambda: [t for t in knobs + texts if t not in "\n".join(shown)], [])
    eq("each knob is under its scope, by picks.py's words, each edit as was → now", lambda: [one for one in shown if len(one) < 60],
       ["All artboards: " + w for w in ("spacing base 64px", "corner radius 0px", "accent hue 360°", "type scale ×0.5", "density ×1.23", "dark scheme")]
       + ["Artboard 1: accent hue 7°", "Artboard 1: type scale ×1.05", "Artboard 1 text, constructor: “q” → “r”", "Artboard 2 text, h1:0: “One” → “”"])
    past = {"1": {name: low - 1 for name, (low, _, _) in m.picks.KNOBS.items() if name != "scheme"}, "2": {name: high + 1 for name, (_, high, _) in m.picks.KNOBS.items() if name != "scheme"}, "3": {"scheme": "light"}}
    bounds = m.picks.clean_pick({"board": "fixture.html", "picked": 1, "knobs": past, "text": {}}, m._clean, m._hidden)[0]["knobs"]
    says(f, 1, past)
    eq("each knob past a bound reads as picks.py words the bound", lambda: [tab.wait(HEAD), tab.evaluate(ROWS)][1], ["Artboard %s: %s" % (scope, m.picks._words({name: v})) for scope, own in bounds.items() for name, v in own.items()])
    time.sleep(ACTS)
    press(tab, DISCARD)
    tab.wait(GONE)
    hides = sorted(m.BLANK) + [0x1, 0x200b, 0xe000, 0x378, 0x2028, 0x2029]  # one of Cc, Cf, Co, Cn, Zl and Zp
    says(f, 1, {}, {"1": {"p:0": {"was": "".join(map(chr, hides)), "now": "x"}}})
    eq("every character serve.py counts as blank, and one of each hidden category, is drawn as its number", lambda: [tab.wait(HEAD), tab.evaluate(ROWS)][1], ["Artboard 1 text, p:0: “%s” → “x”" % "".join("U+%X" % c for c in hides)])
    time.sleep(ACTS)
    press(tab, DISCARD)
    tab.wait(GONE)
    offered(tab, f, 1, {}, {str(n): {"p:%d" % i: {"was": "w", "now": "n"} for i in range(40)} for n in (3, 2, 1)})
    eq("of 120 edits the first 100 are sent, lowest artboard first", lambda: [len(tab.evaluate(ROWS))] + [sum("Artboard %d" % n in one for one in tab.evaluate(ROWS)) for n in (1, 2, 3)], [100, 40, 40, 20])
    press(tab, DISCARD)
    tab.wait(GONE)
    letters = chr(0x5d0) + chr(0x5d1)
    says(f, 1, {}, {"1": {"p:0": {"was": letters, "now": markup}}})
    eq("a text edit holding markup shows as text, and neither text reorders the other", lambda: [tab.wait(HEAD), tab.evaluate("[%s, [...document.querySelectorAll('%s li *')].map((e) => [e.localName, getComputedStyle(e).unicodeBidi])]" % (ROWS, PICK))][1], [["Artboard 1 text, p:0: “%s” → “%s”" % (letters, markup)], [["bdi", "isolate"]] * 2])

BOXES = """(() => { const at = (s) => document.querySelector(s).getBoundingClientRect(), bg = (s) => getComputedStyle(document.querySelector(s)).backgroundColor, send = at('SEND'), discard = at('DISCARD');
  return { primary: [bg('SEND'), bg('DISCARD') !== bg('SEND')], under: send.top >= at('PICK ul').bottom, stacked: send.bottom <= discard.top, tall: send.height >= 24, frame: [at('iframe').top - at('#strips').bottom, at('iframe').bottom], wide: [document.documentElement.scrollWidth, document.querySelector('#strips').scrollWidth <= innerWidth] }; })()""".replace("SEND", SEND).replace("DISCARD", DISCARD).replace("PICK", PICK)

PALETTE = {"--ink": "#1b1b1a", "--soft": "#55534d", "--paper": "#fff", "--surface": "#f1f0eb", "--line": "#c9c8c2", "--edge": "#8c8a82", "--accent": "#1a56db", "--err": "#b91c1c",
           "--ok-ink": "#166534", "--ok": "#dcfce7", "--ok-edge": "#86efac", "--warn-ink": "#854d0e", "--warn": "#fef9c3", "--warn-edge": "#fde047"}
DARK = "matchMedia('(prefers-color-scheme: dark)').matches"
LOOK = """(() => { const of = (s) => getComputedStyle(document.querySelector(s)), bar = of('#bar'), send = of('SEND'), discard = of('DISCARD');
  return [DARK, [of('html'), of('iframe')].map((s) => s.colorScheme), bar.backgroundColor, bar.borderBottomColor, of('body').color, send.color, discard.backgroundColor, discard.borderTopColor, send.borderRadius, Object.fromEntries(NAMES.map((name) => [name, of('html').getPropertyValue(name).trim()]))]; })()""".replace("SEND", SEND).replace("DISCARD", DISCARD).replace("DARK", DARK).replace("NAMES", json.dumps(list(PALETTE)))
# what the frame is painted on, and the Canvas of a light and of a dark reader
PAINTED = "(() => { const canvas = (scheme) => { const e = document.createElement('p'); e.style.cssText = 'background: Canvas; color-scheme: ' + scheme; document.body.append(e); const is = getComputedStyle(e).backgroundColor; e.remove(); return is; }; return [getComputedStyle(document.querySelector('iframe')).backgroundColor, canvas('light'), canvas('dark')]; })()"

def looks(b):
    edits = {"1": {"p:%d" % i: {"was": "was %d" % i, "now": "now %d" % i} for i in range(60)}}
    for w in (1280, 375):
        tab = visit(b, server.url + "/" + BOARD, w)
        offered(tab, tab.frame(), 2, {}, edits)
        eq("40vh list scrolls inside the strip, at %d px" % w, lambda: tab.evaluate("(() => { const u = document.querySelector('%s ul'), r = u.getBoundingClientRect(), s = u.parentElement.getBoundingClientRect(); return [u.children.length, r.height, u.scrollHeight > 2 * u.clientHeight, r.top >= s.top && r.bottom <= s.bottom]; })()" % PICK), [60, 320, True, True])
        tab.evaluate("document.querySelector('%s ul').focus(); 1" % PICK)
        tab.key("End")
        eq("with the keyboard too, at %d px" % w, lambda: tab.wait("document.querySelector('%s ul').scrollTop > 100" % PICK), True)
        eq("Send pick is the primary button, both under the list, stacked when narrow, the frame under them, nothing sideways, at %d px" % w, lambda: tab.evaluate(BOXES),
           {"primary": ["rgb(26, 86, 219)", True], "under": True, "stacked": w == 375, "tall": True, "frame": [0, 800], "wide": [w, True]})
    tab = visit(b, server.url + "/" + BOARD, 1280, 160)
    f = tab.frame()
    offered(tab, f, 2, {}, edits)
    f.evaluate("document.body.append(Object.assign(document.createElement('p'), { id: 'low', style: 'margin-top: 3000px' })); document.querySelector('#low').scrollIntoView(); 1")
    eq("a page cannot scroll the strips away, however low the window", lambda: [time.sleep(0.3), tab.evaluate("[scrollY, document.documentElement.scrollHeight]"), f.evaluate("scrollY > 1000")][1:], [[0, 160], True])
    light = [f.evaluate(DARK), tab.evaluate(PAINTED)]
    b.chrome.call("Emulation.setEmulatedMedia", {"features": [{"name": "prefers-color-scheme", "value": "dark"}]}, tab.sid)
    eq("the palette picked, light for a reader whose scheme is dark too, and the frame keeps that scheme for its page", lambda: tab.evaluate(LOOK),
       [True, ["light", "light dark"], "rgb(241, 240, 235)", "rgb(201, 200, 194)", "rgb(27, 27, 26)", "rgb(255, 255, 255)", "rgb(255, 255, 255)", "rgb(140, 138, 130)", "6px", PALETTE])
    eq("which is told it, and is painted on its Canvas, light or dark", lambda: [light[0], light[1][0] == light[1][1], f.wait(DARK, 2), (lambda now: now[0] == now[2] != now[1])(tab.evaluate(PAINTED))], [False, True, True, True])

@contextlib.contextmanager
def catching(b):
    """caught(tab, do, stage, method, meanwhile, routes), and the requests it still holds: the request that do() sends to a write route, or to one of routes, is held before it leaves (Request) or before its answer arrives (Response), then let go by a Fetch command."""
    paused, keep = [], b.chrome.keep
    b.chrome.keep = lambda e: paused.append(e["params"]["requestId"]) if e["method"] == "Fetch.requestPaused" else keep(e)
    def caught(tab, do, stage, method, meanwhile=lambda: None, routes=("*/_decision", "*/_note", "*/_allow"), **params):
        b.chrome.call("Fetch.enable", {"patterns": [{"urlPattern": at, "requestStage": stage} for at in routes]}, tab.sid)
        do()
        until = time.monotonic() + 3
        while not paused and time.monotonic() < until:
            tab.evaluate("new Promise((r) => setTimeout(r, 30))")
        meanwhile()
        if not paused:
            raise AssertionError("no request to %s was held within 3 s" % ", ".join(routes))
        b.chrome.call("Fetch." + method, dict(params, requestId=paused.pop()), tab.sid)
        b.chrome.call("Fetch.disable", {}, tab.sid)
    try:
        yield caught, paused
    finally:
        b.chrome.keep = keep

def once(b):
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    numbers = lambda: [r["picked"] for r in recorded()]
    again_there = "(document.querySelector('%s') || {}).textContent === 'Send again'" % SEND
    def lost(how="click"):
        caught("Response", how, "failRequest", errorReason="ConnectionReset")
        tab.wait(again_there)
    with catching(b) as (held, paused):
        caught = lambda stage, how, *more, **params: held(tab, lambda: press(tab, SEND, how), stage, *more, **params)
        offered(tab, f, 1)
        x, y = tab.at(SEND)
        for n in (1, 2):
            for kind in ("mousePressed", "mouseReleased"):
                b.chrome.call("Input.dispatchMouseEvent", {"type": kind, "x": x, "y": y, "button": "left", "clickCount": n}, tab.sid)
        eq("double click on Send pick writes one row", lambda: [tab.wait(GONE), time.sleep(0.3), chosen()][2], [["fixture.html", 1, {}, {}]])
        def meanwhile():
            says(f, 3)
            time.sleep(2)
            for control in (SEND, DISCARD):
                press(tab, control)
            eq("while a POST is pending its buttons are disabled, its content stays and a press does nothing", lambda: tab.evaluate("[[...document.querySelectorAll('%s button')].map((b) => b.ariaDisabled), %s]" % (PICK, HEAD)), [["true", "true"], "Artboard 2 picked"])
        offered(tab, f, 2)
        caught("Request", "Enter", "continueRequest", meanwhile)
        eq("then what was on screen is the row, and the newer report is the strip", lambda: [tab.wait(HEAD + " === 'Artboard 3 picked Updated'"), numbers(), len(paused)], [True, [1, 2], 0])
        time.sleep(ACTS)
        press(tab, SEND)
        eq("one row for each Send", lambda: [tab.wait(GONE), numbers()][1], [1, 2, 3])
        offered(tab, f, 4, {"all": {"hue": 10}})
        lost("Enter")
        eq("a lost answer shows Send again, which has the focus; the row is there", lambda: [tab.evaluate("[%s, document.activeElement.textContent]" % PARTS), numbers()],
           [[[["p", "Artboard 4 picked"], ["ul", "All artboards: accent hue 10°"], ["p", "The preview server did not answer"], ["button", "Send again"], ["button", "Discard"]], "Send again"], [1, 2, 3, 4]])
        time.sleep(ACTS)
        press(tab, SEND, " ")
        eq("a retry after a lost answer writes no second row", lambda: [tab.wait(GONE), numbers()], [True, [1, 2, 3, 4]])
        eq("a strip that leaves with the focus gives it to the page", lambda: tab.evaluate(FOCUS), "iframe")
        offered(tab, f, 5)
        lost()
        f = again(b, tab).frame()
        time.sleep(ACTS)
        press(tab, SEND)
        eq("nor one after a tab reload", lambda: [tab.wait(GONE), numbers()], [True, [1, 2, 3, 4, 5]])
        offered(tab, f, 6)
        lost()
        time.sleep(PACE)
        says(f, 7)
        eq("a change made after a lost answer takes its place, and says why the one before was not sent", lambda: [tab.wait(HEAD + ".startsWith('Artboard 7')"), tab.evaluate(PARTS)][1], [["p", "Artboard 7 picked Updated"], ["p", "Last Send: The preview server did not answer"], ["button", "Send pick"], ["button", "Discard"]])
        time.sleep(ACTS)
        press(tab, SEND)
        eq("and is sent as a second row", lambda: [tab.wait(GONE), numbers(), len({r["cid"] for r in recorded()})][1:], [[1, 2, 3, 4, 5, 6, 7], 7])
        offered(tab, f, 7)
        press(tab, SEND)
        eq("and the same pick sent anew as one more", lambda: [tab.wait(GONE), numbers()][1], [1, 2, 3, 4, 5, 6, 7, 7])
        forget()
        offered(tab, f, 8)
        lost()
        time.sleep(PACE)
        says(f, 8)
        tab.wait("(document.querySelector('%s') || {}).textContent === 'Send pick'" % SEND, 4)
        time.sleep(ACTS)
        press(tab, SEND)
        eq("a report of the same pick after a lost answer makes no second row of it", lambda: [tab.wait(GONE), numbers()], [True, [8]])
        forget()
        offered(tab, f, 5)
        caught("Request", "click", "fulfillRequest", lambda: (says(f, 6), time.sleep(PACE)), responseCode=500, body=base64.b64encode(b'{"error": "the reason"}').decode())
        carried = lambda n: [["p", "Artboard %d picked Updated" % n], ["p", "Last Send: Not recorded: the reason"], ["button", "Send pick"], ["button", "Discard"]]
        seen = [tab.wait("(document.querySelector('%s .why') || {}).textContent === 'Not recorded: the reason'" % PICK, 1), tab.wait(HEAD + ".startsWith('Artboard 6')", 4), tab.evaluate(PARTS)]
        time.sleep(PACE)
        says(f, 7)
        eq("a failed Send's reason is seen, and is there with a report that came meanwhile and the one after it", lambda: seen + [tab.wait(HEAD + ".startsWith('Artboard 7')", 4), tab.evaluate(PARTS), numbers()],
           [True, True, carried(6), True, carried(7), []])
        time.sleep(ACTS)
        press(tab, SEND)
        eq("and is gone once one is sent, as one row of what was on screen", lambda: [tab.wait(GONE), numbers(), says(f, 8), tab.wait(THERE, 4), tab.evaluate("!document.querySelector('%s .why')" % PICK)], [True, [7], None, True, True])
        time.sleep(ACTS)
        press(tab, DISCARD)
        tab.wait(GONE)
        forget()
        offered(tab, f, 8)
        press(tab, SEND)
        tab.wait(GONE)
        offered(tab, f, 1)
        says(f, 2)
        press(tab, SEND)
        eq("Send posts the pick on screen, not a newer report that waits to be drawn", lambda: [tab.wait(HEAD + ".startsWith('Artboard 2')", 4), numbers()], [True, [8, 1]])
        time.sleep(ACTS)
        says(f, 3)
        f = again(b, tab).frame()
        eq("a report that waited to be drawn is there after a tab reload", lambda: [tab.wait(HEAD, 4), tab.evaluate(HEAD)][1], "Artboard 3 picked")
        time.sleep(ACTS)
        press(tab, DISCARD)
        tab.wait(GONE)
        forget()
        offered(tab, f, 1)
        server.stop()
        tab.wait(STRIPS + ".length === 2", 8)
        time.sleep(ACTS)
        press(tab, SEND)
        eq("with no server, the reason and Send again", lambda: [tab.wait(again_there), tab.evaluate(PARTS)][1][1:3], [["p", "The preview server did not answer"], ["button", "Send again"]])
        f = reframed(tab, server.start)
        time.sleep(ACTS)
        press(tab, SEND)
        eq("which sends it once there is one", lambda: [tab.wait(GONE), numbers()][1], [1])
        tab.evaluate("{ const real = AbortSignal.timeout; AbortSignal.timeout = (ms) => real.call(AbortSignal, ms / 20); } 1")
        offered(tab, f, 2)
        os.kill(server.proc.pid, signal.SIGSTOP)
        press(tab, SEND)
        eq("a server that says nothing for 10 s, 20 times as short here, is one that did not answer", lambda: [tab.wait(again_there), tab.evaluate(PARTS)[1]], [True, ["p", "The preview server did not answer"]])
        os.kill(server.proc.pid, signal.SIGCONT)
        time.sleep(ACTS)
        press(tab, SEND)
        eq("and what it had taken is not sent twice", lambda: [tab.wait(GONE), time.sleep(0.3), numbers()][2], [1, 2])
        forget()
        for status, body, why in ((400, b'{"recorded": false, "error": "the reason"}', "the reason"), (403, b"<h1>no</h1>", "the server answered 403"), (413, b'{"error": "the reason"}', "the reason"), (507, b'{"error": "the reason"}', "the reason"),
                                  (500, b'{"error": "the reason"}', "the reason"), (200, b"null", "the server answered 200")):
            offered(tab, f, 2)
            caught("Request", "click", "fulfillRequest", responseCode=status, body=base64.b64encode(body).decode())
            retry = [["button", "Send again"]] if status in (500, 200) else []
            eq("%d shows the reason and %s" % (status, "Send again" if retry else "no Send again"), lambda: [tab.wait("document.querySelectorAll('%s p').length === 2" % PICK), tab.evaluate(PARTS)][1], [["p", "Artboard 2 picked"], ["p", "Not recorded: " + why]] + retry + [["button", "Discard"]])
            if status == 507:
                time.sleep(PACE)
                says(f, 2)
                eq("the same pick reported again after a refusal can be sent again", lambda: [tab.wait("!!document.querySelector('%s')" % SEND), tab.evaluate(PARTS)][1], [["p", "Artboard 2 picked"], ["p", "Last Send: Not recorded: the reason"], ["button", "Send pick"], ["button", "Discard"]])
            time.sleep(ACTS)
            press(tab, DISCARD)
            tab.wait(GONE)
        offered(tab, f, 3, {}, {"1": {"p:%d" % i: {"was": "x" * 500, "now": "y" * 500} for i in range(80)}})
        press(tab, SEND)
        eq("the server's own refusal of a pick past 64 KiB is shown", lambda: [tab.wait("!!document.querySelector('%s .why')" % PICK), tab.evaluate("[document.querySelector('%s .why').textContent, !!document.querySelector('%s')]" % (PICK, SEND)), numbers()][1:], [["Not recorded: body must be 1..65536 bytes", False], []])

SENT = "Sent. The session reads it with dk decision."

def tells(b):
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    tab.evaluate("window.said = []; new MutationObserver((all) => { for (const one of all) for (const el of one.addedNodes) said.push([el.dataset.kind, el.textContent, Math.round(performance.now())]); }).observe(document.querySelector('#strips'), { childList: true }); 1")
    told = lambda: tab.evaluate("said.map(([kind, text]) => (kind === 'sent' ? text : kind))")
    offered(tab, f, 1)
    press(tab, SEND)
    eq("a Send that is recorded says so, in the live region and the notes' words, and takes no focus", lambda: [tab.wait("%s.length === 1 && %s" % (STRIPS, GONE)), time.sleep(0.3), tab.evaluate("[%s, document.querySelector('#strips').ariaLive, document.querySelectorAll('#strips button').length, %s]" % (STRIPS, FOCUS)), told()][2:], [[[SENT], "polite", 0, "iframe"], ["pick", SENT]])
    eq("for 5 s, with the focus as it was", lambda: [time.sleep(3), tab.evaluate("[%s, %s]" % (STRIPS, FOCUS)), tab.wait("!%s.length" % STRIPS, 4), tab.evaluate(FOCUS)][1:], [[[SENT], "iframe"], True, "iframe"])
    offered(tab, f, 2)
    press(tab, SEND)
    tab.wait("%s.length === 1 && %s" % (STRIPS, GONE))
    says(f, 3)
    eq("and goes with the next pick, drawn no sooner than 1.5 s after it", lambda: [tab.wait(THERE, 4), tab.evaluate("[%s.length, said[4][2] - said[3][2] >= 1400]" % STRIPS), told()[2:]], [True, [1, True], ["pick", SENT, "pick"]])
    with catching(b) as (held, paused):
        time.sleep(ACTS)
        held(tab, lambda: press(tab, SEND), "Request", "continueRequest", lambda: (says(f, 4), time.sleep(PACE)))
        eq("also with one that came while the Send was pending", lambda: [tab.wait(HEAD + ".startsWith('Artboard 4')", 4), tab.evaluate("said[6][2] - said[5][2] >= 1400"), told()[5:], [r["picked"] for r in recorded()]], [True, True, [SENT, "pick"], [1, 2, 3]])
    time.sleep(ACTS)
    press(tab, DISCARD)
    eq("a Discard says nothing", lambda: [tab.wait(GONE), time.sleep(0.3), tab.evaluate(STRIPS)][2], [])
    for n in (5, 6):
        offered(tab, f, n)
        press(tab, SEND)
        tab.wait("%s.length === 1 && %s" % (STRIPS, GONE))
    eq("a second Send is said for as long as the first", lambda: [time.sleep(3.2), tab.evaluate(STRIPS)][1], [SENT])

# when the strips last changed, and how long after it each press of one of their buttons was made
TIMES = "window.drawn = 0; window.pressed = []; new MutationObserver(() => { drawn = performance.now(); }).observe(document.querySelector('#strips'), { childList: true, subtree: true, attributes: true }); document.querySelector('#strips').addEventListener('click', (e) => { if (e.target.localName === 'button') pressed.push(e.timeStamp - drawn); }, true); 1"
EARLY_SEND = {"click": "click 300 ms after a strip appears writes none", "Enter": "Enter inside the window sends nothing", " ": "Space inside the window sends nothing"}

def resized(b, tab):
    """The window 1200 px wide, once the viewer heard of it: Chrome tells a page at its next frame, after a key sent meanwhile."""
    tab.evaluate("window.resizing = new Promise((r) => addEventListener('resize', r, { once: true })); 1")
    b.chrome.call("Emulation.setDeviceMetricsOverride", {"width": 1200, "height": 800, "deviceScaleFactor": 1, "mobile": False}, tab.sid)
    tab.evaluate("resizing.then(() => 1)")

def unseen(b, tab):
    tab.evaluate("document.hasFocus = () => true; 1")  # so the tab's own change alone counts
    other = b.page("about:blank")
    b.chrome.call("Page.bringToFront", {}, tab.sid)
    b.chrome.call("Page.close", {}, other.sid)
    tab.wait("!document.hidden")
    tab.evaluate("delete document.hasFocus; 1")

def elsewhere(tab):
    tab.evaluate("document.hasFocus = () => false; 1")
    time.sleep(0.8)
    tab.evaluate("delete document.hasFocus; 1")

def above(tab, f, on):
    """The storage strip there, above what can be sent, or gone again."""
    f.evaluate("parent." + POST % ("{ dk: 1, t: 'store', items: [['big', %s]] }" % ("'x'.repeat(300 * 1024)" if on else "null")) + "1")
    tab.wait("!!document.querySelector('#strips [data-kind=storage]') === %s" % json.dumps(on), 4)

def consent(b):
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    tab.evaluate(TIMES)
    f = tab.frame()
    for how, said in EARLY_SEND.items():
        for control, name in ((DISCARD, "Discard"), (SEND, "Send pick")):
            says(f, 1)
            tab.wait(THERE, 4)
            time.sleep(0.2)
            tab.evaluate("pressed.length = 0")
            press(tab, control, how)
            time.sleep(0.15)
            eq(said if control == SEND else "nor does Discard act on it: " + said.split(" ")[0], lambda: [tab.evaluate("[pressed.length, pressed[0] < 600, %s]" % THERE), recorded()], [[1, True, True], []])
            time.sleep(0.6)
            press(tab, control, how)
            eq("%s acts after it: %s" % (name, said.split(" ")[0]), lambda: [tab.wait(GONE), time.sleep(0.1), len(recorded())][2], int(control == SEND))
            forget()

    for _ in range(5):  # until a press falls where it should
        says(f, 1)
        tab.wait(THERE, 4)
        tab.evaluate("document.querySelector('%s').focus(); pressed.length = 0; new Promise((r) => setTimeout(r, drawn + 490 - performance.now()))" % SEND)
        tab.key("Enter")
        time.sleep(0.1)
        near = [tab.evaluate("pressed[0] > 450 && pressed[0] < 590"), tab.evaluate(THERE), recorded()]
        time.sleep(0.8)
        if tab.evaluate(THERE):
            press(tab, DISCARD)
            tab.wait(GONE)
        if near[0]:
            break
    eq("nor does a press about 500 ms after it", near, [True, True, []])
    forget()

    said = lambda n, word: (f, 1, {"all": {"space": n}}, {"1": {"h1:0": {"was": "One", "now": word}}})
    says(*said(8, "Uno"))
    tab.wait(THERE)
    time.sleep(PACE)
    tab.evaluate("document.querySelector('%s').focus(); pressed.length = 0; 1" % DISCARD)
    says(*said(9, "Eins"))
    eq("a same-count swap shows Updated, and the focus stays on its button", lambda: [tab.wait(HEAD + ".includes('Updated')"), tab.evaluate("[%s, %s, document.activeElement.textContent]" % (HEAD, ROWS))][1], ["Artboard 1 picked Updated", ["All artboards: spacing base 9px", "Artboard 1 text, h1:0: “One” → “Eins”"], "Discard"])
    press(tab, SEND)
    eq("it is not sent before it was drawn for 600 ms", lambda: [time.sleep(0.2), tab.evaluate("pressed[0] < 600"), recorded()][1:], [True, []])
    time.sleep(0.7)
    press(tab, SEND)
    eq("and is then", lambda: [tab.wait(GONE), [[r["knobs"]["all"]["space"], r["text"]["1"]["h1:0"]["now"]] for r in recorded()]][1], [[9, "Eins"]])

    forget()
    offered(tab, f, 1)
    busy = "const from = performance.now(); while (performance.now() - from < 1000);"
    for n, start, after, name in ((2, busy, 0.75, "a press made before a newer pick was painted does not send that one"), (3, "setTimeout(() => { %s }, 150)" % busy, 0.35, "nor one made 350 ms after, which the viewer gets to later")):
        time.sleep(PACE - ACTS)
        tab.evaluate("document.querySelector('%s').focus(); addEventListener('message', () => { %s }, { once: true }); 1" % (SEND, start))
        says(f, n)
        time.sleep(after)
        tab.key("Enter")
        eq(name, lambda: [tab.wait(HEAD + ".startsWith('Artboard %d')" % n), time.sleep(0.3), recorded()][2], [])
        time.sleep(ACTS)

    def fullscreen():
        b.chrome.call("Runtime.evaluate", {"expression": "document.documentElement.requestFullscreen()", "awaitPromise": True, "userGesture": True}, tab.sid)
        time.sleep(0.8)
        tab.evaluate("new Promise((r) => { document.addEventListener('fullscreenchange', r, { once: true }); document.exitFullscreen(); }).then(() => 1)")  # told at the next frame, as a resize is
    for what, happen in (("another strip appeared above it", lambda: above(tab, f, True)), ("that strip was removed", lambda: above(tab, f, False)), ("a resize", lambda: resized(b, tab)), ("the tab became visible", lambda: unseen(b, tab)), ("the window gained focus", lambda: elsewhere(tab)),
                         ("fullscreen ended", fullscreen), ("a drawer opened", lambda: tab.evaluate("document.querySelector('#drawer').hidden = false; 1")), ("a row changed in it", lambda: tab.evaluate("document.querySelector('#drawer').textContent = 'a row'; 1")), ("it closed", lambda: tab.evaluate("document.querySelector('#drawer').hidden = true; 1"))):
        time.sleep(PACE if "strip" in what else ACTS)
        tab.evaluate("document.querySelector('%s').focus(); pressed.length = 0; 1" % SEND)
        happen()
        tab.key("Enter")
        eq("Send pick does nothing right after " + what, lambda: [time.sleep(0.1), tab.evaluate("[pressed.length, %s]" % THERE), recorded()][1:], [[1, True], []])
    tab.evaluate("const s = document.querySelector('#strips'); s.style.maxHeight = '10px'; document.querySelector('%s').focus(); s.scrollTop = s.scrollHeight; 1" % SEND)
    time.sleep(PACE)
    tab.evaluate("new Promise((r) => { const s = document.querySelector('#strips'); s.addEventListener('scroll', () => r(1), { once: true }); pressed.length = 0; s.scrollTop = 0; })")
    tab.key("Enter")
    eq("Send pick does nothing right after the strips scrolled", lambda: [time.sleep(0.1), tab.evaluate("[pressed.length, %s]" % THERE), recorded()][1:], [[1, True], []])
    tab.evaluate("document.querySelector('#strips').style.maxHeight = ''; 1")
    ask = "document.documentElement.requestFullscreen().then(() => 'full', (e) => e.name)"
    eq("requestFullscreen in the frame is refused", lambda: [f.evaluate("document.fullscreenEnabled"), b.chrome.call("Runtime.evaluate", {"expression": ask, "awaitPromise": True, "returnByValue": True, "userGesture": True}, f.sid)["result"]["value"]], [False, "TypeError"])
    time.sleep(ACTS)
    press(tab, SEND)
    eq("and it acts once nothing changed for a while", lambda: [tab.wait(GONE), [r["picked"] for r in recorded()]][1], [3])

    forget()
    tab.evaluate("window.draws = []; window.left = 0; new MutationObserver(() => { if (%s) draws.push(performance.now()); else left++; }).observe(document.querySelector('#strips'), { childList: true }); 1" % THERE)
    f.evaluate("let n = 0; window.flood = setInterval(() => { n++; parent.postMessage({ dk: 1, t: 'pick', picked: 1 + n % 2, knobs: {}, text: {} }, '*'); parent.postMessage({ dk: 1, t: 'store', items: [['big', n % 4 < 2 ? 'x'.repeat(300 * 1024) : null]] }, '*'); }, 40); 1")
    tab.wait(THERE)
    time.sleep(3.6)
    eq("a page that floods reports and storage changes the strips at most once in 1.5 s", lambda: tab.evaluate("[draws.length > 2, Math.min(...draws.slice(1).map((t, i) => t - draws[i])) > 1400]"), [True, True])
    until = time.monotonic() + 6
    while not tab.evaluate("left") and time.monotonic() < until:
        press(tab, DISCARD)
        time.sleep(0.2)
    eq("so Discard acts meanwhile", lambda: tab.evaluate("left > 0"), True)
    f.evaluate("clearInterval(flood); 1")

BOX, TEXT, ON_PAGE = "#drawer [role=group]", "#drawer textarea", "#drawer section > button"
SEND_NOTE, CANCEL = BOX + " button.primary", BOX + " button:last-child"
DRAWN, WRITING = SHOWN % "#drawer", "!!document.querySelector('%s')" % BOX
ON = "(document.querySelector('%s p') || {}).textContent" % BOX
VALUE = "(document.querySelector('%s') || {}).value" % TEXT
WHY = "(document.querySelector('%s .why') || {}).textContent" % BOX
COUNT = "document.querySelector('#notes').textContent"
THREADS_DRAWN = "document.querySelectorAll('#drawer li[data-root]').length"
LINK = "#strips [data-kind=link]"
CHANGE = "document.querySelector('#strips').dataset.changed = performance.now(); 1"  # what a page brings then waits for PACE
ANCHOR = "{ dk: 1, t: 'anchor', anchor: { selector: '#one', tag: 'b', text: 'forged', rect: { x: 1, y: 2, w: 3, h: 4 } }, context: { viewport: { w: 5, h: 6 }, theme: 'forged', console: [] } }"

def noted():
    return recorded("notes.jsonl")

def said(*fields):
    return [[r[f] for f in fields] if fields[1:] else r[fields[0]] for r in noted()]

def types(tab, text):
    tab.chrome.call("Input.insertText", {"text": text}, tab.sid)

def opens(tab, f):
    press(tab, "#notes")
    fitted(tab, f)

def writes(tab, f, text):
    """This text typed in a note on the page, whose Send note can act."""
    if not tab.evaluate(DRAWN):
        opens(tab, f)
    press(tab, ON_PAGE)
    types(tab, text)
    time.sleep(ACTS)

def notes(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    f.wait(IN_PAGE)
    state = "[%s, document.querySelector('#notes').getAttribute('aria-expanded'), %s]" % (DRAWN, FOCUS)
    def after(key, at=None):
        if at:
            tab.evaluate("document.querySelector('%s').focus(); 1" % at)
        if at == "iframe":
            f.wait(IN_PAGE)
        tab.key(key)
        time.sleep(0.2)
        return tab.evaluate(state)
    on_one = ["On <button> “One”", "textarea"]
    eq("Alt+N opens the notes from the page, the focus left in it, and how to pick is said", lambda: [after("Alt+n"), tab.evaluate("document.querySelector('#drawer [role=status]').textContent.split(',')[0]")], [[True, "true", "iframe"], "Click an element"])
    tab.key("Tab")
    tab.key("Enter")
    eq("Tab then Enter picks an element", lambda: [tab.wait(WRITING), tab.evaluate("[%s, %s]" % (ON, FOCUS)), f.evaluate("window.pressed || 0")][1:], [on_one, 0])
    tab.evaluate("document.querySelector('%s').dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', isComposing: true, bubbles: true })); 1" % TEXT)
    eq("an Escape that ends an IME's composition closes nothing", lambda: tab.evaluate("[%s, %s]" % (DRAWN, WRITING)), [True, True])
    eq("Alt+N in the composer is typing", lambda: [after("Alt+n"), tab.evaluate(WRITING)], [[True, "true", "textarea"], True])
    eq("Escape closes the composer", lambda: [after("Escape"), tab.evaluate(WRITING)], [[True, "true", "notes"], False])
    eq("then the drawer, then focus is on Notes", lambda: after("Escape"), [False, "false", "notes"])
    eq("Alt+N toggles from the viewer, and focuses Notes", lambda: [after("Alt+n", "#bar a"), after("Alt+n")], [[True, "true", "notes"], [False, "false", "notes"]])
    eq("Alt+N toggles from the page", lambda: [after("Alt+n", "iframe"), after("Alt+n")], [[True, "true", "iframe"], [False, "false", "iframe"]])
    f.evaluate("document.querySelector('#field').focus(); 1")
    eq("not in a field of it", lambda: after("Alt+n", "iframe"), [False, "false", "iframe"])
    outlined = "(() => { const o = document.querySelector('[data-design-kit-note]'), at = (e) => JSON.stringify(e.getBoundingClientRect()); return !!o && at(o) === at(document.querySelector('#one')); })()"
    def hovered():
        tab.hover(*f.at("h1"))
        tab.hover(*f.at("#one"))
        return f.wait(outlined, 0.4)
    closed = hovered()
    opens(tab, f)
    eq("hover outlines an element while the notes are open, and not before", lambda: [closed, hovered(), tab.evaluate(FOCUS)], [False, True, "notes"])
    tab.click(*f.at("#one"))
    eq("a click picks an element, and does nothing else", lambda: [tab.wait(WRITING), tab.evaluate("[%s, %s]" % (ON, FOCUS)), f.evaluate("window.pressed || 0")][1:], [on_one, 0])
    types(tab, "half")
    tab.click(*f.at("h1"))
    eq("another click names another element, and keeps the text", lambda: [tab.wait(ON + ".includes('h1')", 4), tab.evaluate("[%s, %s, %s]" % (ON, VALUE, FOCUS))][1], ["On <h1> “noted”", "half", "textarea"])
    time.sleep(ACTS)
    press(tab, SEND_NOTE)
    eq("the note's row is what was typed, on the element picked", lambda: [tab.wait("!" + WRITING), said("page", "kind", "text", "status"), [r["anchor"]["selector"] for r in noted()]][1:], [[[NOTED, "note", "half", "open"]], ["h1"]])
    eq("the drawer says so and lists it, and the focus is on Notes", lambda: [tab.wait(THREADS_DRAWN + " === 1"), tab.evaluate("[document.querySelector('#drawer [role=status]').textContent, document.querySelectorAll('#drawer li').length, %s]" % FOCUS)], [True, ["Sent. The session reads it with dk notes.", 1, "notes"]])
    fitted(tab, f)
    tab.click(*f.at("#one"))
    tab.wait(WRITING)
    time.sleep(PACE)
    eq("Escape in the page closes a composer with nothing typed", lambda: [after("Escape", "iframe"), tab.evaluate(WRITING)], [[True, "true", "notes"], False])
    time.sleep(PACE)  # the listed thread's Resolve is a consent control: a key from the page acts 1.5 s after the composer closed
    eq("then the drawer", lambda: [after("Escape", "iframe"), f.evaluate("!!document.querySelector('[data-design-kit-note]')")], [[False, "false", "notes"], False])

    f.evaluate("console.error('boom'); 1")
    writes(tab, f, "of the page")
    size = f.evaluate("[innerWidth, innerHeight]")
    f.evaluate("parent." + POST % ANCHOR.replace("'anchor'", "'context'").replace("anchor: {", "x: {", 1) + "1")
    on = tab.evaluate(ON)
    press(tab, SEND_NOTE)
    eq("Note on this page works, with viewport, theme and console context, as they were when it was asked for them", lambda: [on, tab.wait("!" + WRITING), said("text", "anchor", "context")[1:]],
       ["On this page", True, [["of the page", None, {"viewport": {"w": size[0], "h": size[1]}, "theme": "sepia", "console": ["boom"]}]]])
    for wrong in ("anchor: undefined", "anchor: 'x'", "anchor: { ...a, selector: 1 }", "anchor: { ...a, tag: null }", "anchor: { ...a, rect: [] }", "anchor: { ...a, rect: { x: 1, y: 2, w: 3 } }", "anchor: { ...a, rect: { x: NaN, y: 2, w: 3, h: 4 } }",
                  "context: undefined", "context: { ...c, viewport: { w: 1 } }", "context: { ...c, theme: 1 }", "context: { ...c, console: 'x' }", "context: { ...c, console: [1] }", "context: { ...c, console: [,] }", "context: { ...c, console: ['1', '2', '3', '4', '5', '6'] }", "context: { ...c, console: new Array(2 ** 32 - 1) }"):
        f.evaluate("{ const m = %s, a = m.anchor, c = m.context; parent." % ANCHOR + POST % ("{ ...m, %s }" % wrong) + "} 1")
    eq("an anchor of another shape opens no composer, notes on", lambda: [time.sleep(0.3), tab.evaluate("[%s, %s]" % (DRAWN, WRITING))][1], [True, False])
    f.evaluate("parent." + POST % ANCHOR + "1")
    eq("one of its shape does", lambda: [tab.wait(WRITING), tab.evaluate(ON)][1], "On <b> “forged”")
    types(tab, "on the first")
    time.sleep(ACTS)
    f.evaluate("parent." + POST % ANCHOR.replace("#one", "#two").replace("'b'", "'i'") + "1")
    on = tab.evaluate(ON)
    press(tab, SEND_NOTE)
    eq("a note sent before its composer names a newer element is on the one it names", lambda: [on, tab.wait(THREADS_DRAWN + " === 3"), [r["anchor"]["selector"] for r in noted() if r["text"] == "on the first"]], ["On <b> “forged”", True, ["#one"]])
    time.sleep(PACE)
    if tab.evaluate(WRITING):
        press(tab, CANCEL)
    press(tab, "#notes")
    f.evaluate("parent." + POST % ANCHOR + "1")
    eq("notes off, none does", lambda: [time.sleep(0.3), tab.evaluate("[%s, %s]" % (DRAWN, WRITING))][1], [False, False])

    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    opens(tab, f)
    offered(tab, f, 1)
    tab.evaluate(CHANGE)
    f.evaluate("parent." + POST % ANCHOR + "1")
    press(tab, "#notes")
    shut = (time.sleep(PACE), tab.evaluate("[%s, %s]" % (DRAWN, WRITING)))[1]
    tab.evaluate(CHANGE)
    f.evaluate("parent." + POST % ANCHOR + "1")
    opens(tab, f)
    eq("what was picked before the notes were closed, or opened, writes none", lambda: [shut, time.sleep(PACE), tab.evaluate("[%s, %s]" % (DRAWN, WRITING))], [[False, False], None, [True, False]])
    tab.evaluate("document.querySelector('%s').focus(); 1" % SEND)
    def floods(*more):
        f.evaluate("window.n = 0; window.flood = setInterval(() => { n++; const m = %s; m.anchor.text = 'forged ' + n; for (const one of [m, %s]) parent.postMessage(one, '*'); }, 60); 1" % (ANCHOR, ", ".join(more)))
    floods("{ dk: 1, t: 'key', name: n % 2 ? 'notes' : 'escape' }")
    tab.wait(WRITING, 4)
    time.sleep(0.5)
    eq("a page takes no focus from Send pick, and closes no drawer by a key pressed nowhere", lambda: tab.evaluate("[document.activeElement.textContent, %s, %s]" % (DRAWN, WRITING)), ["Send pick", True, True])
    until = time.monotonic() + 6
    while not recorded() and time.monotonic() < until:
        tab.key("Enter")
        time.sleep(0.2)
    f.evaluate("clearInterval(flood); 1")
    eq("nor does it keep Send pick from acting", lambda: len(recorded()), 1)
    if not tab.evaluate(DRAWN):
        opens(tab, f)
    floods()
    tab.wait(WRITING, 4)
    press(tab, TEXT)
    types(tab, "sent")
    until = time.monotonic() + 6
    while len(noted()) < 4 and time.monotonic() < until:
        press(tab, SEND_NOTE)
        time.sleep(0.2)
    f.evaluate("clearInterval(flood); 1")
    eq("nor Send note", lambda: said("text")[3:], ["sent"])
    forget()

def drafts(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    opens(tab, f)
    tab.click(*f.at("#one"))
    tab.wait(WRITING)
    types(tab, "half a note")
    draft = "[%s, %s, %s, %s]" % (DRAWN, ON, VALUE, FOCUS)
    kept = [True, "On <button> “One”", "half a note", "textarea"]
    f = reframed(tab, noted_page)
    eq("reload keeps focus in the composer, and a half-typed note survives a save", lambda: [time.sleep(0.3), tab.evaluate(draft)][1], kept)
    eq("the page that came back picks elements too", lambda: [tab.hover(*f.at("#one")), f.wait("!!document.querySelector('[data-design-kit-note]')", 1)][1], True)
    f = reframed(tab, lambda: (server.stop(), server.start()))
    eq("a half-typed note survives a server restart", lambda: [time.sleep(0.3), tab.evaluate(draft)][1], kept)
    escape = "parent." + POST % "{ dk: 1, t: 'key', name: 'escape' }" + "1"
    time.sleep(PACE)
    f.evaluate(escape)
    eq("a half-typed note survives a forged escape", lambda: [time.sleep(0.2), tab.evaluate(draft)][1], kept)
    tab.evaluate("document.querySelector('iframe').focus(); 1")
    f.evaluate(escape)
    eq("also with the focus in the page", lambda: [time.sleep(0.2), tab.evaluate(draft)][1], kept[:3] + ["iframe"])
    tab.evaluate("document.querySelector('%s').focus(); %s" % (TEXT, CHANGE))
    f.evaluate("parent." + POST % "{ dk: 1, t: 'key', name: 'notes' }" + "1")
    tab.evaluate("new Promise((r) => setTimeout(r, 50)).then(() => document.querySelector('iframe').focus())")
    eq("a key forged while the user is in the viewer does nothing, then or once the page has the focus", lambda: [time.sleep(PACE), tab.evaluate(draft)][1], kept[:3] + ["iframe"])
    tab.evaluate(CHANGE)
    f.evaluate("parent." + POST % "{ dk: 1, t: 'key', name: 'notes' }" + "1")
    tab.evaluate("new Promise((r) => setTimeout(r, 50)).then(() => document.querySelector('%s').focus())" % TEXT)
    eq("nor does one of the page once the user is back in the viewer", lambda: [time.sleep(PACE), tab.evaluate(draft)][1], kept)
    press(tab, "#notes")
    hidden = tab.evaluate(DRAWN)
    fitted(tab, f)
    tab.evaluate("window.opened = []; window.open = (...args) => { opened.push(args); }; 1")
    tab.click(*f.at("#far"))
    at = server.url + "/decks/old.htm#/2"
    parts = "[...document.querySelectorAll('%s > *')].map((e) => [e.localName, e.textContent])" % LINK
    here = "[location.pathname, %s, document.body.dataset.page, opened]" % VALUE
    stays = ["/" + NOTED, "half a note", NOTED, []]
    eq("a half-typed note survives a page link click, which shows the link strip", lambda: [hidden, tab.wait("!!document.querySelector('%s')" % LINK, 3), tab.evaluate(parts), tab.evaluate(here)], [False, True, [["p", at], ["button", "Open"], ["button", "Dismiss"]], stays])
    press(tab, LINK + " button")
    eq("Open does nothing in its first 600 ms", lambda: tab.evaluate("opened"), [])
    time.sleep(ACTS)
    press(tab, LINK + " button")
    eq("and then opens the link in a window that knows nothing of this one", lambda: [tab.evaluate("opened"), tab.evaluate("!document.querySelector('%s')" % LINK)], [[[at, "_blank", "noopener,noreferrer"]], True])
    fitted(tab, f)
    tab.click(*f.at("#far"))
    tab.wait("!!document.querySelector('%s')" % LINK, 3)
    fitted(tab, f)
    press(tab, LINK + " button:last-child")
    eq("Dismiss opens nothing", lambda: [tab.evaluate("opened.length"), tab.evaluate("!document.querySelector('%s')" % LINK)], [1, True])
    for href in ("7", "'javascript:alert(1)'", "'data:text/html,x'", "'file:///etc'", "'http://'", "'https://a.example/' + 'x'.repeat(2048)"):
        f.evaluate("parent." + POST % ("{ dk: 1, t: 'link', href: %s }" % href) + "1")
    eq("a link of another scheme or shape shows nothing", lambda: [time.sleep(PACE), tab.evaluate("%s.length" % STRIPS), [e["params"] for e in b.chrome.events if e.get("sessionId") == tab.sid and e["method"] == "Runtime.exceptionThrown"]][1:], [0, []])
    opens(tab, f)
    eq("the drawer opens on the note as it was left", lambda: tab.evaluate(draft), kept[:3] + ["notes"])
    press(tab, CANCEL)
    eq("Cancel drops the draft and focuses Notes, which opened its drawer", lambda: tab.evaluate("[%s, %s]" % (WRITING, FOCUS)), [False, "notes"])
    writes(tab, f, "another")
    press(tab, CANCEL)
    eq("and the button that opened the composer", lambda: tab.evaluate("[%s, document.activeElement.textContent]" % WRITING), [False, "Note on this page"])
    tab.key("Enter")
    eq("the next note begins empty", lambda: tab.evaluate("[%s, %s]" % (VALUE, FOCUS)), ["", "textarea"])
    press(tab, "#notes")
    press(tab, "#notes")
    eq("and is gone once the drawer was closed on it", lambda: tab.evaluate("[%s, %s]" % (DRAWN, WRITING)), [True, False])
    eq("none was sent", noted, [])

def sends(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    tab.evaluate("window.drawn = 0; window.pressed = []; new MutationObserver(() => { drawn = performance.now(); }).observe(document.querySelector('#drawer'), { childList: true, subtree: true, attributes: true }); document.querySelector('#drawer').addEventListener('click', (e) => { if (e.target.className === 'primary') pressed.push(e.timeStamp - drawn); }, true); 1")
    opens(tab, f)
    early = []
    for how in ("click", "Enter", " "):
        press(tab, ON_PAGE)
        types(tab, "by " + how)
        tab.evaluate("pressed.length = 0")
        press(tab, SEND_NOTE, how)
        time.sleep(0.15)
        early.append(tab.evaluate("[pressed.length, pressed[0] < 600, %s]" % VALUE) + [len(noted())])
        time.sleep(0.6)
        if tab.evaluate(WRITING):
            press(tab, SEND_NOTE, how)
            tab.wait("!" + WRITING)
    eq("Send note guarded: click, Enter and Space in the first 600 ms do nothing", early, [[1, True, "by " + how, n] for n, how in enumerate(("click", "Enter", " "))])
    eq("and act after it", lambda: said("text"), ["by click", "by Enter", "by"])
    writes(tab, f, "   ")
    invalid = "document.querySelector('%s').getAttribute('aria-invalid')" % TEXT
    fresh = tab.evaluate(invalid)
    press(tab, SEND_NOTE)
    eq("a note of nothing is not sent, and the composer says why", lambda: [time.sleep(0.2), len(noted()), tab.evaluate("[%s, %s]" % (WHY, FOCUS))][1:], [3, ["A note needs text", "textarea"]])
    eq("and marks its field invalid, which it was not before and is not once typed in", lambda: [fresh, tab.evaluate(invalid), types(tab, "x"), tab.evaluate(invalid)], ["false", "true", None, "false"])
    press(tab, CANCEL)
    forget("notes.jsonl")

    def double():
        x, y = tab.at(SEND_NOTE)
        for n in (1, 2):
            for kind in ("mousePressed", "mouseReleased"):
                b.chrome.call("Input.dispatchMouseEvent", {"type": kind, "x": x, "y": y, "button": "left", "clickCount": n}, tab.sid)
    sent = lambda: tab.evaluate("[...document.querySelectorAll('%s button')].filter((e) => e.checkVisibility()).map((e) => e.textContent)" % BOX)
    with catching(b) as (held, paused):
        caught = lambda stage, *more, **params: held(tab, lambda: press(tab, SEND_NOTE), stage, *more, **params)
        def lost():
            caught("Response", "failRequest", errorReason="ConnectionReset")
            tab.wait("%s.length > 0" % WHY)
            tab.wait(THREADS_DRAWN + " === %d" % len(noted()))  # the nudge's redraw of the open drawer holds Send again 600 ms
        writes(tab, f, "twice")
        held(tab, double, "Request", "continueRequest")
        eq("a double click on Send note writes one row", lambda: [tab.wait("!" + WRITING), time.sleep(0.3), said("text"), len(paused)][2:], [["twice"], 0])
        forget("notes.jsonl")
        writes(tab, f, "kept")
        for status, body, why in ((400, b'{"recorded": false, "error": "the reason"}', "the reason"), (403, b"<h1>no</h1>", "the server answered 403"), (413, b'{"error": "the reason"}', "the reason"), (507, b'{"error": "the reason"}', "the reason"), (500, b'{"error": "the reason"}', "the reason")):
            caught("Request", "fulfillRequest", responseCode=status, body=base64.b64encode(body).decode())
            retry = status == 500
            eq("a failed note keeps its text: %d shows the reason and %s" % (status, "Send again" if retry else "no Send again"), lambda: [tab.wait("%s.length > 0" % WHY), tab.evaluate("[%s, %s, document.querySelector('%s').readOnly, %s]" % (WHY, VALUE, TEXT, FOCUS)), sent()][1:],
               [["Not recorded: " + why, "kept" + "!" * (status != 400), False, "button" if retry else "textarea"], (["Send again"] if retry else []) + ["Cancel"]])
            if status == 400:
                types(tab, "!")
                eq("an edit takes the reason away and brings Send note back", lambda: [tab.evaluate(WHY), sent()], ["", ["Send note", "Cancel"]])
            elif not retry:
                tab.evaluate("document.querySelector('%s').dispatchEvent(new Event('input', { bubbles: true })); 1" % TEXT)
            time.sleep(ACTS)
        def meanwhile():
            f.evaluate("parent." + POST % ANCHOR + "1")
            time.sleep(1.7)
            for how in ("click", "Enter"):
                press(tab, SEND_NOTE, how)
            press(tab, CANCEL)
            tab.key("Escape")
            eq("while a note is pending its buttons are disabled and its text, its target and the composer stay", lambda: tab.evaluate("[[...document.querySelectorAll('%s button')].map((e) => e.ariaDisabled), document.querySelector('%s').readOnly, %s, %s]" % (BOX, TEXT, VALUE, ON)), [["true", "true"], True, "kept!", "On this page"])
        caught("Request", "continueRequest", meanwhile)
        eq("then it is one row", lambda: [tab.wait("!" + WRITING), time.sleep(0.2), said("text"), len(paused)][2:], [["kept!"], 0])
        writes(tab, f, "answer lost")
        lost()
        eq("a lost answer shows Send again, and the row is there", lambda: [tab.evaluate("[%s, %s]" % (WHY, VALUE)), sent(), said("text")], [["The preview server did not answer", "answer lost"], ["Send again", "Cancel"], ["kept!", "answer lost"]])
        time.sleep(ACTS)
        press(tab, SEND_NOTE)
        eq("a retry after a lost answer writes no second row", lambda: [tab.wait("!" + WRITING), said("text")], [True, ["kept!", "answer lost"]])
        writes(tab, f, "changed")
        lost()
        tab.evaluate("document.querySelector('%s').focus(); 1" % TEXT)
        types(tab, ", after")
        eq("a change after a lost answer is a new note", lambda: [tab.evaluate(WHY), sent()], ["", ["Send note", "Cancel"]])
        time.sleep(ACTS)
        press(tab, SEND_NOTE)
        eq("and is sent as a second row", lambda: [tab.wait("!" + WRITING), said("text")[2:]], [True, ["changed", "changed, after"]])
        writes(tab, f, "changed, after")
        press(tab, SEND_NOTE)
        eq("and the same words sent anew as one more", lambda: [tab.wait("!" + WRITING), said("text")[4:], len(set(said("cid")))], [True, ["changed, after"], 5])
    writes(tab, f, "no server")
    server.stop()
    tab.wait(STRIPS + ".length", 8)
    time.sleep(ACTS)
    press(tab, SEND_NOTE)
    eq("with no server a note keeps its text", lambda: [tab.wait("%s.length > 0" % WHY), tab.evaluate("[%s, %s]" % (WHY, VALUE))], [True, ["The preview server did not answer", "no server"]])
    f = reframed(tab, server.start)
    time.sleep(ACTS)
    press(tab, SEND_NOTE)
    eq("which is sent once there is one", lambda: [tab.wait("!" + WRITING), said("text")[5:]], [True, ["no server"]])

    forget("notes.jsonl")
    wide = chr(0x6f22)
    f.evaluate("for (let i = 0; i < 5; i++) console.error('%s'.repeat(300)); 1" % wide)
    writes(tab, f, wide * 2000)
    press(tab, SEND_NOTE)
    tab.wait("!" + WRITING)
    f.evaluate("parent." + POST % ("{ dk: 1, t: 'anchor', anchor: { selector: '%s'.repeat(9000), tag: 'p', text: '%s'.repeat(9000), rect: { x: 1, y: 2, w: 3, h: 4 } }, context: { viewport: { w: 5, h: 6 }, theme: 't'.repeat(9000), console: [] } }" % (wide, wide)) + "1")
    tab.wait(WRITING)
    types(tab, wide * 2000)
    time.sleep(ACTS)
    press(tab, SEND_NOTE)
    tab.wait("!" + WRITING)
    eq("past the server's 8 KiB a note loses console lines, then the end of its text; what a page says of it is clamped first", lambda: [[len(r["text"]), len(r["context"]["console"]), len(r["anchor"]["selector"]) if r["anchor"] else 0] for r in noted()], [[2000, 2, 0], [1600, 0, 512]])

def late(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    f.evaluate("document.open(); document.write('<!doctype html><h1>undone</h1>'); document.close(); addEventListener('message', (e) => { if (e.data.t === 'ping') parent.postMessage({ dk: 1, t: 'pong', n: e.data.n }, '*'); }); 1")
    def context(n):
        f.evaluate("parent." + POST % ("{ dk: 1, t: 'context', context: { viewport: { w: %d, h: 1 }, theme: 'late', console: [] } }" % n) + "1")
        time.sleep(0.2)
    with catching(b) as (held, paused):
        writes(tab, f, "once")
        held(tab, lambda: press(tab, SEND_NOTE), "Response", "failRequest", lambda: context(1), errorReason="ConnectionReset")
        tab.wait("%s.length > 0" % WHY)
        context(2)
        time.sleep(ACTS)
        press(tab, SEND_NOTE)
        eq("what a page says of a note once it is being sent, or was, changes nothing: Send again after a lost answer makes no second row", lambda: [tab.wait("!" + WRITING), said("text", "context")], [True, [["once", {"viewport": {"w": 0, "h": 0}, "theme": "", "console": []}]]])
    writes(tab, f, "twice")
    context(3)
    press(tab, SEND_NOTE)
    eq("before that it is the note's", lambda: [tab.wait("!" + WRITING), said("context")[1]["viewport"]["w"]], [True, 3])
    forget("notes.jsonl")

def lists(b):
    row = lambda n, status="open", reply="", of=NOTED: {"id": "%08d" % n, "ts": "2026-11-24T10:00:00Z", "page": of, "kind": "note", "anchor": {"selector": "h1", "tag": "h1", "text": "noted", "rect": {}} if n % 2 else None, "text": "note <b>%d</b>" % n, "context": {}, "status": status, "reply": reply}
    given = lambda *rows: put("notes.jsonl", "".join(json.dumps(r) + "\n" for r in rows))
    listed = "[...document.querySelectorAll('#drawer li')].map((li) => [...li.children].map((e) => e.textContent))"
    def seen(*rows, w=1280):
        given(*rows)
        tab = visit(b, server.url + "/" + NOTED, w)
        tab.frame()
        tab.wait("document.querySelector('#chip').textContent")
        time.sleep(0.2)
        return tab
    tab = seen(row(1, of=BOARD))
    eq("the Notes button reads Notes with none of this page's", lambda: [tab.evaluate(COUNT), press(tab, "#notes"), tab.evaluate("document.querySelector('#drawer ul').textContent")], ["Notes", None, "No notes on this page yet."])
    two = (row(1, "addressed", "done"), row(2))
    tab = seen(*two)
    eq("and Notes (1) with one thread a session replied to, before they are opened (criterion 24)", lambda: tab.evaluate(COUNT), "Notes (1)")
    press(tab, "#notes")
    given(*two + (row(3, "dismissed", "no <i>room</i>"),))
    press(tab, "#notes")
    press(tab, "#notes")
    eq("newest first, each with its status and its replies labelled, as text, read anew when the drawer opens (criterion 11)", lambda: [tab.wait("document.querySelector('#drawer ul').textContent.includes('note <b>3</b>')"), tab.evaluate(listed), tab.evaluate(COUNT)], [True, [["Dismissed", "<h1>", "note <b>3</b>", "Session: no <i>room</i>", "Reply", "Resolve"], ["Open", "Page", "note <b>2</b>", "Reply", "Resolve"], ["Addressed", "<h1>", "note <b>1</b>", "Session: done", "Reply", "Resolve"]], "Notes"])
    tab = seen(dict(row(1), anchor=dict(row(1)["anchor"], tag="b" + chr(0x202e) + "x")))
    press(tab, "#notes")
    eq("a tag the page named is listed as the composer shows it, a character that draws nothing as its number", lambda: [tab.wait("!!document.querySelector('#drawer li b')"), tab.evaluate("(({ textContent, children }) => [textContent, [...children].map((e) => e.localName)])(document.querySelector('#drawer li b'))")][1], ["<bU+202Ex>", ["bdi"]])
    tab = seen(dict(row(1), anchor=dict(row(1)["anchor"], tag=5)))
    press(tab, "#notes")
    eq("a tag that is not a string is listed as its text", lambda: [tab.wait("!!document.querySelector('#drawer li b')"), tab.evaluate("document.querySelector('#drawer li b').textContent")][1], "<5>")
    boxes = "(() => { const at = (s) => document.querySelector(s).getBoundingClientRect(), d = at('#drawer'), f = at('iframe'), e = document.querySelector('#drawer'); return { drawer: [d.left, d.right, d.top === at('#strips').bottom], frame: [f.left, f.right, f.bottom], meet: innerWidth > 600 ? f.right === d.left && f.top === d.top : f.top === d.bottom, high: d.height <= innerHeight * .6, scrolls: e.scrollHeight > e.clientHeight, sideways: document.documentElement.scrollWidth, chip: %s, check: [%s, document.querySelector('#check').textContent] }; })()" % (SHOWN % "#chip", SHOWN % "#check")
    for w in (1280, 375):
        tab = seen(*[row(n) for n in range(1, 26)], w=w)
        press(tab, "#notes")
        tab.wait("document.querySelector('#drawer li').textContent.includes('25')")
        eq("25 notes list 20, the newest, at %d px" % w, lambda: [tab.evaluate(COUNT), [one[2] for one in tab.evaluate(listed)]], ["Notes", ["note <b>%d</b>" % n for n in range(25, 5, -1)]])
        got = tab.evaluate(boxes)
        if w == 1280:
            eq("the drawer opens below the strips at the right, the frame fills the rest, and the check line is in the bar alone, at 1280 px", got, dict(got, drawer=[976, 1280, True], frame=[0, 976, 800], meet=True, sideways=1280, chip=True, check=[False, "Not checked"]))
        else:
            eq("the drawer is full width, at most 60vh, and scrolls inside itself, and the check line is in the drawer, at 375 px only", got, {"drawer": [0, 375, True], "frame": [0, 375, 800], "meet": True, "high": True, "scrolls": True, "sideways": 375, "chip": False, "check": [True, "Not checked"]})
    forget("notes.jsonl")
    odd = "decks/100%25 #1?.html"
    page(odd)
    put(".checks/results.json", json.dumps({odd: {"ts": "2026-11-24T10:00:00Z", "findings": 1, "widths": [375], "mtime_ns": os.stat(os.path.join(ROOT, odd)).st_mtime_ns}}))
    tab = visit(b, server.url + "/" + quote(odd))
    eq("the check of a page of any name is said", lambda: becomes(tab, "document.querySelector('#chip').textContent", "Checked, 1 problem"), "Checked, 1 problem")
    put(".checks/results.json", "{}")
    writes(tab, tab.frame(), "odd")
    press(tab, SEND_NOTE)
    eq("a note on a page of any name is filed under it, and listed there", lambda: [tab.wait(THREADS_DRAWN + " === 1"), said("page")], [True, [odd]])
    os.unlink(os.path.join(ROOT, odd))
    forget("notes.jsonl")

ACTION = "#strips [data-kind=action]"
SEND_ACTION, DISCARD_ACTION = ACTION + " button.primary", ACTION + " button:last-child"
ACTION_ASKED, UNASKED = "!!document.querySelector('%s')" % ACTION, "!document.querySelector('%s')" % ACTION
ACTION_PARTS = "[...document.querySelectorAll('%s > *')].map((e) => [e.localName, e.textContent])" % ACTION
ACTION_HEAD = "(document.querySelector('%s p') || { textContent: '' }).textContent" % ACTION
ACTION_KEPT = "Object.keys(sessionStorage).filter((k) => k.startsWith('dk-action:')).map((k) => JSON.parse(sessionStorage.getItem(k)))"
FETCHED = "fetch('/_action', { method: 'POST', body: JSON.stringify({ name: 'add-row', payload: { n: 2 } }) }).then((r) => r.status)"
SENT_ACTION = "Sent. The session reads it with dk notes."

def wants(f, name, payload):
    """The page's frame tells the viewer of an action, as frame.js does for its fetch to /_action."""
    f.evaluate("parent." + POST % json.dumps({"dk": 1, "t": "action", "name": name, "payload": payload}) + "1")

def acted():
    """[name, payload, by, status, page] of each action row."""
    return [[r["name"], r["payload"], r["by"], r["status"], r["page"]] for r in noted() if r.get("kind") == "action"]

def actions(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    want = [["p", "This page asks to send add-row to the session"], ["pre", '{\n  "n": 2\n}'], ["p", "7 B"], ["button", "Send action"], ["button", "Discard"]]
    eq("a page's fetch to /_action answers 409 and draws the action strip, taking no focus (criterion 10)", lambda: [f.evaluate(FETCHED), tab.wait(ACTION_ASKED, 4), tab.evaluate(ACTION_PARTS), tab.evaluate(FOCUS), noted()], [409, True, want, "iframe", []])
    press(tab, SEND_ACTION)
    eq("Send action does nothing for 600 ms (criterion 10)", (time.sleep(0.2), noted())[1], [])
    time.sleep(ACTS)
    press(tab, SEND_ACTION)
    eq("then it records one action row by you (criteria 7, 10)", lambda: [tab.wait(UNASKED), (time.sleep(0.2), acted())[1], tab.evaluate(STRIPS)], [True, [["add-row", {"n": 2}, "you", "open", NOTED]], [SENT_ACTION]])
    time.sleep(PACE)
    wants(f, "other", {"a": 1})
    eq("and the Sent line goes with the next action strip, as with the next pick", lambda: [tab.wait(ACTION_ASKED, 4), SENT_ACTION in tab.evaluate(STRIPS)], [True, False])
    time.sleep(ACTS)
    press(tab, DISCARD_ACTION)
    eq("Discard takes an action away for good (criterion 37)", lambda: [tab.wait(UNASKED), tab.evaluate(ACTION_KEPT), len(acted()), again(b, tab).frame() and time.sleep(0.5), tab.evaluate(ACTION_ASKED)], [True, [], 1, None, False])
    f = tab.frame()
    wants(f, "first", {"a": 1})
    tab.wait(ACTION_ASKED, 4)
    tab.evaluate("document.querySelector('%s pre').focus(); 1" % ACTION)
    time.sleep(PACE)
    wants(f, "second", {"a": 2})
    eq("a newer action replaces the strip, marked Updated (criterion 10)", lambda: [tab.wait(ACTION_HEAD + ".includes('second')", 4), tab.evaluate("[%s, document.querySelectorAll('%s').length]" % (ACTION_HEAD, ACTION))], [True, ["This page asks to send second to the session Updated", 1]])
    eq("the focus on an action's payload stays on it when a newer action replaces the strip, never moving to Send action", lambda: tab.evaluate("document.activeElement.localName + ': ' + document.activeElement.textContent"), 'pre: {\n  "a": 2\n}')
    again_there = "(document.querySelector('%s') || {}).textContent === 'Send again'" % SEND_ACTION
    with catching(b) as (held, paused):
        time.sleep(ACTS)
        held(tab, lambda: press(tab, SEND_ACTION), "Request", "continueRequest", lambda: (wants(f, "third", {"a": 3}), time.sleep(PACE)), routes=("*/_action",))
        eq("an action that comes while a Send waits is drawn after its answer, with its own cid (criterion 10)", lambda: [tab.wait(ACTION_HEAD + ".startsWith('This page asks to send third')", 4), [a[0] for a in acted()], len({r["cid"] for r in noted()}), len(paused)], [True, ["add-row", "second"], 2, 0])
        time.sleep(ACTS)
        held(tab, lambda: press(tab, SEND_ACTION), "Response", "failRequest", routes=("*/_action",), errorReason="ConnectionReset")
        eq("a lost answer offers Send again with the same cid, one row (criterion 32)", lambda: [tab.wait(again_there, 4), (time.sleep(ACTS), press(tab, SEND_ACTION), tab.wait(UNASKED, 4))[2], [a[0] for a in acted()]], [True, True, ["add-row", "second", "third"]])
        for status in (404, 409, 400):
            time.sleep(PACE)
            wants(f, "refused-%d" % status, {"s": status})
            tab.wait(ACTION_HEAD + ".includes('refused-%d')" % status, 4)
            time.sleep(ACTS)
            held(tab, lambda: press(tab, SEND_ACTION), "Request", "fulfillRequest", routes=("*/_action",), responseCode=status, body=base64.b64encode(b'{"recorded": false, "error": "the reason"}').decode())
            eq("a %d to Send action says why and offers no Send again (criterion 32)" % status, lambda: [tab.wait("!!document.querySelector('%s .why')" % ACTION, 3), tab.evaluate("[document.querySelector('%s .why').textContent, [...document.querySelectorAll('%s button')].map((e) => e.textContent)]" % (ACTION, ACTION)), tab.evaluate(ACTION_KEPT)], [True, ["Not recorded: the reason", ["Discard"]], []])
            time.sleep(ACTS)
            press(tab, DISCARD_ACTION)
            tab.wait(UNASKED)
    time.sleep(PACE)
    wants(f, "kept", {"k": 1})
    tab.wait(ACTION_ASKED, 4)
    cid, elsewhere_seen = tab.evaluate(ACTION_KEPT)[0]["cid"], []
    def away_and_back():
        b.chrome.call("Page.navigate", {"url": server.url + "/decks/fixture.html"}, tab.sid)
        tab.wait("document.body.dataset.page === 'decks/fixture.html' && !!document.querySelector('iframe')")
        elsewhere_seen.append((time.sleep(0.5), tab.evaluate(ACTION_ASKED))[1])
        tab.evaluate("history.back(); 1")
        tab.wait("document.body.dataset.page === '%s'" % NOTED)
    for what, happen in (("a tab reload", lambda: again(b, tab)), ("a reframe", lambda: reframed(tab, noted_page)), ("leaving the page and coming back", away_and_back)):
        eq("an unsent action strip is drawn again with its cid after %s (criterion 37)" % what, lambda: [happen(), tab.wait(ACTION_ASKED, 4), tab.evaluate(ACTION_HEAD), tab.evaluate(ACTION_KEPT)[0]["cid"]][1:], [True, "This page asks to send kept to the session", cid])
    eq("another page in the tab shows no action strip", elsewhere_seen, [False])
    f = tab.frame()
    fitted(tab, f)
    tab.click(*f.at("#far"))
    eq("while an action strip shows, a link to a page here is offered, not followed (criterion 37)", lambda: [tab.wait("!!document.querySelector('%s')" % LINK, 3), tab.evaluate("document.body.dataset.page")], [True, NOTED])
    time.sleep(ACTS)
    press(tab, LINK + " button:last-child")
    time.sleep(ACTS)
    press(tab, DISCARD_ACTION)
    tab.wait(UNASKED)
    time.sleep(PACE)
    wants(f, "marked", {"html": "<img src=x onerror=window.hit=1>", "flip": "a\u202eb"})
    tab.wait(ACTION_ASKED, 4)
    eq("an action's payload draws markup as text and a hidden character as its U+ code (criterion 17)", lambda: tab.evaluate("[document.querySelector('%s pre').textContent, document.querySelectorAll('%s img').length, [...document.querySelectorAll('%s pre code')].map((e) => e.textContent), window.hit || 0]" % (ACTION, ACTION, ACTION)),
       ['{\n  "html": "<img src=x onerror=window.hit=1>",\n  "flip": "aU+202Eb"\n}', 0, ["U+202E"], 0])
    time.sleep(ACTS)
    press(tab, DISCARD_ACTION)
    tab.wait(UNASKED)
    time.sleep(PACE)
    wants(f, "rows", {"rows": list(range(400))})
    tab.wait(ACTION_ASKED, 4)
    eq("a payload past 2,000 characters shows its first 2,000 in a region Tab reaches, with its size (criterion 10)", lambda: tab.evaluate("((e) => [e.textContent.length, e.tabIndex, e.scrollHeight > e.clientHeight, document.querySelector('%s .size').textContent])(document.querySelector('%s pre'))" % (ACTION, ACTION)), [2000, 0, True, "1.5 KB; the first 2,000 characters shown"])
    tab.evaluate("document.querySelector('%s pre').focus(); 1" % ACTION)
    tab.key("End")
    eq("and the keyboard scrolls that region", lambda: tab.wait("document.querySelector('%s pre').scrollTop > 100" % ACTION), True)
    time.sleep(ACTS)
    press(tab, DISCARD_ACTION)
    tab.wait(UNASKED)
    for label, text in (("ASCII", "x" * 15992), ("two-byte", "\u00e9" * 7996)):
        time.sleep(PACE)
        wants(f, "full", {"t": text})
        tab.wait(ACTION_ASKED, 4)
        time.sleep(ACTS)
        press(tab, SEND_ACTION)
        eq("an action of 16,000 bytes of %s characters is drawn and recorded (criterion 36)" % label, lambda: [tab.wait(UNASKED, 4), acted()[-1][1] == {"t": text}], [True, True])
    for text in ("x" * 15993, "\u00e9" * 7996 + "x"):
        wants(f, "over", {"t": text})
    eq("an action of 16,001 bytes is dropped (criterion 36)", lambda: [time.sleep(PACE), tab.evaluate(ACTION_ASKED)][1], False)
    tiny = [1e-7] * 3190
    wants(f, "tiny", {"v": tiny})
    eq("so is one of 15,957 bytes of JSON.stringify's 1e-7 that serve.py writes as 19,147 of 1e-07 (criterion 36)", lambda: [time.sleep(PACE), tab.evaluate(ACTION_ASKED)][1], False)
    wants(f, "tiny", {"v": tiny[:2000]})
    tab.wait(ACTION_ASKED, 4)
    time.sleep(ACTS)
    press(tab, SEND_ACTION)
    eq("while one of small floats under both limits is drawn and recorded (criterion 36)", lambda: [tab.wait(UNASKED, 4), acted()[-1][:2]], [True, ["tiny", {"v": tiny[:2000]}]])
    for name in (BOARD, DECK, "motion/one/index.html"):
        tab = visit(b, server.url + "/" + name)
        wants(tab.frame(), "kinds", {})
        eq("an action strip shows on %s too (criterion 10)" % name.split("/")[0], lambda: tab.wait(ACTION_ASKED, 4), True)
    forget("notes.jsonl")

DATA_ASK = "#strips [data-kind=data]"
ALLOW_DATA, NOT_NOW = DATA_ASK + " button.primary", DATA_ASK + " button:last-child"
ASK_PARTS = "[...document.querySelectorAll('%s > *')].map((e) => [e.localName, e.textContent])" % DATA_ASK
DATA_ASKED, DATA_UNASKED = "!!document.querySelector('%s')" % DATA_ASK, "!document.querySelector('%s')" % DATA_ASK
ASK_HEAD = "(document.querySelector('%s p') || { textContent: '' }).textContent" % DATA_ASK
# the viewer's /_data_allow posts, as LOG keeps /_state's: their bodies, and the status each was answered with
DATA_LOG = "{ const real = fetch; window.posts = []; window.answers = []; window.fetch = async (at, init) => { if (String(at) !== '/_data_allow') return real(at, init); posts.push(JSON.parse(init.body)); const r = await real(at, init); answers.push(r.status); return r; }; }"
# the viewer's stream says no data event to it
DEAF_TO_DATA = "{ const real = EventSource; window.EventSource = class extends real { addEventListener(type, ...rest) { if (type !== 'data') super.addEventListener(type, ...rest); } }; }"

def declare(page, name, argv, every=None, timeout=30, cwd=ROOT):
    """A source of page, declared as dk data add does."""
    return m.pagedata.source_add(ROOT, m.pagedata.source_of(page, name, argv, cwd, timeout, every))

def undeclare():
    for one in (".data.json", ".data-ok.json"):
        with contextlib.suppress(FileNotFoundError): os.remove(os.path.join(ROOT, one))
    shutil.rmtree(os.path.join(ROOT, ".data"), ignore_errors=True)

def asks_to_run(b):
    name = "artifacts/asks.html"
    url = server.url + "/" + name
    page(name, body='<a id="far" href="/decks/old.htm">far</a>')
    undeclare()
    try:
        tab = visit(b, url)
        tab.frame()
        tab.wait(FOCUS + " === 'iframe'")
        declare(name, "tick", ["python3", "-c", "print(1)", "<img src=x onerror=window.hit=1>\u202e"], every=120)
        eq("within 2 s of a source dk declared an open viewer asks: the session set this page to run it, each argument drawn as text, its folder and interval (criterion 11)",
           lambda: [tab.wait(DATA_ASKED, 2), tab.evaluate("[%s, ...((ul) => [ul.querySelectorAll('img').length, [...ul.querySelectorAll('code')].map((e) => e.textContent), ul.tabIndex, ul.ariaLabel])(document.querySelector('%s ul')), window.hit, %s]" % (ASK_PARTS, DATA_ASK, FOCUS))],
           [True, [[["p", "The session set this page to run tick:"], ["ul", "python3-cprint(1)<img src=x onerror=window.hit=1>U+202E"], ["p", "in %s, every 120 s; it runs whatever these files hold when it runs." % ROOT], ["button", "Allow"], ["button", "Not now"]],
                   0, ["U+202E"], 0, "Command", None, "iframe"]])
        tab = visit(b, url, source=DATA_LOG)
        tab.frame()
        tab.wait(DATA_ASKED, 4)
        press(tab, ALLOW_DATA)
        early = [(time.sleep(0.3), tab.evaluate("posts.length"))[1], m.pagedata.approved(ROOT, name)]
        time.sleep(ACTS)
        press(tab, ALLOW_DATA)
        eq("Allow records the approval once per press made 600 ms or more after the strip changed (criterion 11)",
           lambda: [early, tab.wait(DATA_UNASKED, 4), tab.evaluate("[posts.map((p) => p.digest), answers]"), m.pagedata.approved(ROOT, name)],
           [[0, {"tick": False}], True, [[m.pagedata.digest(m.pagedata.sources(ROOT, name)[0])], [200]], {"tick": True}])

        undeclare()
        declare(name, "odd", ["<b>x</b>\u200b"], cwd=os.path.join(ROOT, "<b>w</b>\u202e"))
        tab = visit(b, url)
        tab.frame()
        eq("an argument and a folder holding hidden characters and markup are drawn as text (criterion 19)",
           lambda: [tab.wait(DATA_ASKED, 4), tab.evaluate("((s) => [s.querySelector('ul').textContent, s.querySelector('.where').textContent, [...new Set([...s.querySelectorAll('*')].map((e) => e.localName))].sort(), [...s.querySelectorAll('code')].map((e) => e.textContent)])(document.querySelector('%s'))" % DATA_ASK)],
           [True, ["<b>x</b>U+200B", "in %s; it runs whatever these files hold when it runs." % os.path.join(ROOT, "<b>w</b>U+202E"), ["bdi", "button", "code", "li", "p", "ul"], ["U+200B", "U+202E"]]])

        undeclare()
        declare(name, "pay", ["python3", "-c", "print(2)"])
        tab = visit(b, url, source=DATA_LOG + DEAF_TO_DATA)
        tab.frame()
        tab.wait(DATA_ASKED, 4)
        declare(name, "pay", ["python3", "-c", "print(3)"])
        time.sleep(ACTS)
        press(tab, ALLOW_DATA)
        eq("a command changed between the strip and the press answers 409 and the strip redraws with the new one (criterion 11)",
           lambda: [tab.wait("(document.querySelector('%s ul') || {}).textContent === 'python3-cprint(3)'" % DATA_ASK, 4), tab.evaluate("[posts.length, answers]"), m.pagedata.approved(ROOT, name)], [True, [1, [409]], {"pay": False}])

        undeclare()
        declare(name, "hide", ["python3", "-c", "print(4)"])
        tab = visit(b, url)
        tab.frame()
        tab.wait(DATA_ASKED, 4)
        time.sleep(ACTS)
        press(tab, NOT_NOW)
        hidden = tab.wait(DATA_UNASKED, 3)
        again(b, tab).frame()
        reloaded = (time.sleep(1), tab.evaluate(DATA_ASKED))[1]
        beside = visit(b, url, beside=True)
        beside.frame()
        elsewhere_asks = beside.wait(DATA_ASKED, 4)
        declare(name, "hide", ["python3", "-c", "print(5)"])
        eq("Not now hides the strip for this tab until the source changes; another tab still asks (criterion 11)",
           lambda: [hidden, reloaded, elsewhere_asks, tab.wait(DATA_ASKED, 2), tab.evaluate("document.querySelector('%s ul').textContent" % DATA_ASK)], [True, False, True, True, "python3-cprint(5)"])

        undeclare()
        declare(name, "b2", ["python3", "-c", "print(6)"])
        declare(name, "a1", ["python3", "-c", "print(7)"])
        tab = visit(b, url)
        f = tab.frame()
        first = [tab.wait(ASK_HEAD + " === 'The session set this page to run a1:'", 4), tab.evaluate("document.querySelectorAll('%s').length" % DATA_ASK)]
        time.sleep(ACTS)
        press(tab, ALLOW_DATA)
        eq("one command is asked for at a time, the first by name (spec 12)", lambda: [first, tab.wait(ASK_HEAD + " === 'The session set this page to run b2:'", 4)], [[True, 1], True])

        time.sleep(ACTS)
        offered = []
        def clicked():
            fitted(tab, f)
            tab.click(*f.at("#far"))
            offered.append((time.sleep(PACE), tab.evaluate("[document.body.dataset.page, !!document.querySelector('%s')]" % LINK))[1])
        with catching(b) as (held, _):
            held(tab, lambda: press(tab, ALLOW_DATA), "Request", "continueRequest", clicked, routes=("*/_data_allow",))
        tab.wait(DATA_UNASKED, 4)
        fitted(tab, f)
        tab.click(*f.at("#far"))
        eq("an Allow pending keeps a link here offered in a strip, not followed, and once answered a link is followed again (resolution 41)",
           lambda: [offered, tab.wait("document.body.dataset.page === 'decks/old.htm'", 5)], [[[name, True]], True])
    finally:
        undeclare()

RUNS = "artifacts/runs.html"
# the viewer's data messages, as the page hears them where frame.js no longer keeps them from it
DATA_TOLD = "<script>window.told = []; { const real = Event.prototype.stopImmediatePropagation; Event.prototype.stopImmediatePropagation = function () { if (this.type !== 'message') real.call(this); }; } addEventListener('message', (e) => { if (e.data && e.data.t === 'data') told.push(e.data.data); })</script>"
# the viewer's /_data_run posts, as LOG keeps /_state's: their bodies
RUN_LOG = "{ const real = fetch; window.runs = []; window.fetch = async (at, init) => { if (String(at) === '/_data_run') runs.push(JSON.parse(init.body)); return real(at, init); }; }"
# a command's line in the Data panel, a failure's summary in place of its details, and its button
LINE_OF = "((li) => li ? [[...li.childNodes].filter((n) => n.localName !== 'button').map((n) => (n.localName === 'details' ? n.firstChild.textContent : n.textContent)).join('').trim(), (li.querySelector('button') || {}).textContent || null] : null)([...document.querySelectorAll('#drawer .sources li')].find((li) => li.querySelector('bdi').textContent === %s))"
TICK_VALUE = "fetch('/_data/tick').then((r) => r.json())"
CLOCKS = "runs.filter((r) => r.name === 'clock' && r.interval === true)"
TICK_N, SLOW_PID = os.path.join(os.path.dirname(ROOT), "tick-n"), os.path.join(os.path.dirname(ROOT), "slow-pid")
TICK = ["python3", "-c", "import json, os, time\ntime.sleep(1)\np = %s\nn = int(open(p).read()) + 1 if os.path.exists(p) else 1\nopen(p, 'w').write(str(n))\nprint(json.dumps({'n': n}))" % json.dumps(TICK_N)]

def allowed(page, name, argv, **more):
    """A source declared, then approved as an Allow press approves it."""
    src = declare(page, name, argv, **more)
    m.pagedata.approve(ROOT, page, name, m.pagedata.digest(src))
    return src

def ran(page):
    """The page's allowed sources run once by a runner of the harness's own, as dk data run runs them."""
    runner = m.pagedata.Runner(ROOT)
    return runner.wait(runner.start(page)["started"], page, 10)

def line(tab, name):
    return tab.evaluate(LINE_OF % json.dumps(name))

def local_minute(name, page=RUNS):
    """The stored time of a source's last run as when() draws it."""
    return time.strftime("%Y-%m-%d %H:%M", time.localtime(calendar.timegm(time.strptime(m.pagedata.data_read(ROOT, page)[name]["at"], m.pagedata.STAMP))))

def apart(page, *names):
    """Once the last runs of names are 5 s old, past the gap between runs of one source."""
    for name in names:
        at = calendar.timegm(time.strptime(m.pagedata.data_read(ROOT, page)[name]["at"], m.pagedata.STAMP))
        time.sleep(max(0, at + 5.2 - time.time()))

def runs(b):
    url = server.url + "/" + RUNS
    page(RUNS, head=DATA_TOLD + "<script>window.first = fetch('/_data/tick').then((r) => r.status)</script>", body="<script>window.heard = []; addEventListener('dk:data', (e) => heard.push(e.detail.names)); window.loads = (window.loads || 0) + 1; localStorage.setItem('mine', 'kept')</script>")
    undeclare()
    for one in (TICK_N, SLOW_PID):
        with contextlib.suppress(FileNotFoundError): os.remove(one)
    pid = None
    try:
        tab = visit(b, url, source=RUN_LOG)
        f = tab.frame()
        tab.wait(FOCUS + " === 'iframe'")
        unseeded = f.evaluate("first")
        allowed(RUNS, "tick", TICK)
        appeared = tab.wait(SHOWN % "#refresh", 4)
        press(tab, "#refresh")
        early = (time.sleep(0.3), tab.evaluate("runs.length"))[1]
        press(tab, "#data")
        time.sleep(ACTS)
        held = []
        with catching(b) as (caught, _):
            caught(tab, lambda: press(tab, "#refresh"), "Request", "continueRequest", lambda: held.append(tab.evaluate("[runs.length, document.querySelector('#refresh').ariaDisabled]")), routes=("*/_data_run",))
        answered = tab.wait("document.querySelector('#refresh').ariaDisabled === null", 4)
        running = tab.wait("((l) => l && l[0] === 'tick: running' && l)(%s)" % (LINE_OF % '"tick"'), 2)
        updated = tab.wait("((l) => l && l[0].startsWith('tick: updated') && l)(%s)" % (LINE_OF % '"tick"'), 4)
        eq("Refresh data runs each allowed command once per press and the Data panel shows running, then updated at a local time (criteria 12, 29)",
           lambda: [appeared, early, held, answered, tab.evaluate("runs.map((r) => [r.page, r.name === undefined, r.interval === undefined])"), running, updated, m.pagedata.data_read(ROOT, RUNS)["tick"]["value"]],
           [True, 0, [[1, "true"]], True, [["/" + RUNS, True, True]], ["tick: running", "Stop running tick"], ["tick: updated " + local_minute("tick"), "Stop running tick"], {"n": 1}])

        allowed(RUNS, "fail", ["python3", "-c", "import sys; sys.stderr.buffer.write(('<b>x</b>\\u202e' + 'e' * 400).encode()); sys.exit(2)"])
        tab.wait("!!(%s)" % (LINE_OF % '"fail"'), 4)
        time.sleep(ACTS)
        press(tab, "#refresh")
        failed = tab.wait("((l) => l && l[0].startsWith('fail: failed') && l)(%s)" % (LINE_OF % '"fail"'), 4)
        eq("a failure shows failed: <error> with the first 300 characters of its stderr drawn as text (criteria 19, 29)",
           lambda: [failed, tab.evaluate("((pre) => [pre.textContent, [...new Set([...pre.querySelectorAll('*')].map((e) => e.localName + (e.className ? '.' + e.className : '')))].sort(), [...pre.querySelectorAll('code')].map((e) => e.textContent), document.querySelectorAll('#drawer b').length])(document.querySelector('#drawer .sources details pre'))")],
           [["fail: failed: exited 2", "Stop running fail"], ["<b>x</b>U+202E" + "e" * 291, ["bdi", "code", "span.lines"], ["U+202E"], 0]])
        told_fail = f.evaluate("[...new Set(told.filter((d) => d.fail).map((d) => Object.keys(d.fail).sort().join()))]")

        apart(RUNS, "tick", "fail")
        before = f.evaluate("heard.length")
        press(tab, "#refresh")
        newer = f.wait("%s.then((v) => v.n === 2)" % TICK_VALUE, 4)
        time.sleep(0.5)
        heard = f.evaluate("[[...new Set(heard.slice(%d).flat())].sort(), heard.slice(%d).flat().length, window.loads, localStorage.getItem('mine')]" % (before, before))
        tab = visit(b, url, source=RUN_LOG)
        f = tab.frame()
        eq("a run while the page is open fires dk:data in it, for fail's new time too, and its next fetch returns the new value, with no reload and its state intact (criterion 14)",
           lambda: [newer, heard, [unseeded, f.evaluate("first"), f.evaluate(TICK_VALUE)]], [True, [["fail", "tick"], 2, 1, "kept"], [404, 200, {"n": 2}]])
        eq("a failing command's stderr never reaches the page: the data messages and the seed carry its value, at and error alone (invariant I6)",
           lambda: [told_fail, f.evaluate("Object.keys(JSON.parse(window.name).data.fail).sort()")], [["at,error"], ["at", "error"]])

        apart(RUNS, "tick", "fail")
        before = f.evaluate("heard.length")
        with catching(b) as (caught, paused):
            def newer_first():
                until = time.monotonic() + 8
                while time.monotonic() < until and f.evaluate(TICK_VALUE) != {"n": 3}:
                    while len(paused) > 1:
                        b.chrome.call("Fetch.continueRequest", {"requestId": paused.pop()}, tab.sid)
                    time.sleep(0.05)
            caught(tab, lambda: press(tab, "#refresh"), "Response", "continueRequest", newer_first, routes=("*/_data\\?*",))
        time.sleep(0.5)
        eq("two GET /_data answers arriving in reverse order leave the frame with the newer data (criterion 31)",
           lambda: [f.evaluate(TICK_VALUE), f.evaluate("[[...new Set(heard.slice(%d).flat())].sort(), heard.slice(%d).flat().length]" % (before, before)), line(tab, "tick")], [{"n": 3}, [["fail", "tick"], 2], ["tick: updated " + local_minute("tick"), "Stop running tick"]])

        allowed(RUNS, "slow", ["python3", "-c", "import os, time; open(%s, 'w').write(str(os.getpid())); time.sleep(30)" % json.dumps(SLOW_PID)], timeout=45)
        tab.wait("!!(%s)" % (LINE_OF % '"slow"'), 4)
        press(tab, "#data")
        time.sleep(ACTS)
        press(tab, "#refresh")
        until = time.monotonic() + 4
        while not os.path.exists(SLOW_PID) and time.monotonic() < until:
            time.sleep(0.05)
        time.sleep(0.1)
        with open(SLOW_PID) as fh:
            pid = int(fh.read())
        tab.wait("((l) => l && l[0] === 'slow: running')(%s)" % (LINE_OF % '"slow"'), 2)
        time.sleep(ACTS)
        press(tab, "#drawer .sources [data-stop=slow]")
        def gone_within(seconds):
            until = time.monotonic() + seconds
            while time.monotonic() < until:
                try:
                    os.kill(pid, 0)
                except ProcessLookupError:
                    return True
                time.sleep(0.05)
            return False
        eq("Stop running removes the approval, the strip asks again, and a running run is killed and stores nothing (criterion 30)",
           lambda: [gone_within(2), tab.wait(ASK_HEAD + " === 'The session set this page to run slow:'", 3), m.pagedata.approved(ROOT, RUNS).get("slow"), (time.sleep(0.5), "slow" in m.pagedata.data_read(ROOT, RUNS))[1], line(tab, "slow")],
           [True, True, False, False, ["slow: not allowed", None]])

        b.chrome.call("Page.navigate", {"url": "about:blank"}, tab.sid)
        undeclare()
        server.stop()
        os.environ["DESIGN_KIT_DATA_FLOOR_S"] = "2"
        try:
            server.start()
            allowed(RUNS, "clock", ["python3", "-c", "import time; print(time.time())"], every=2)
            tab = visit(b, url, source=RUN_LOG)
            asked_first = tab.wait(CLOCKS + ".length > 0", 2)
            until = time.monotonic() + 2
            while "value" not in m.pagedata.data_read(ROOT, RUNS).get("clock", {}) and time.monotonic() < until:
                time.sleep(0.05)
            stored = "value" in m.pagedata.data_read(ROOT, RUNS).get("clock", {})
            asked_again = tab.wait(CLOCKS + ".length > 1", 3)
            other = b.page("about:blank")
            hidden = tab.wait("document.hidden", 2)
            n = tab.evaluate(CLOCKS + ".length")
            time.sleep(5)
            quiet = tab.evaluate(CLOCKS + ".length") == n
            b.chrome.call("Page.bringToFront", {}, tab.sid)
            b.chrome.call("Page.close", {}, other.sid)
            tab.wait("!document.hidden")
            back = tab.wait(CLOCKS + ".length > %d" % n, 2)
            eq("a source with an interval is asked for when its page opens with a stale value, each request naming it, and again each interval while visible; a hidden tab asks nothing (criterion 15)",
               lambda: [asked_first, stored, asked_again, hidden, quiet, back, tab.evaluate("[runs.every((r) => r.name === 'clock' && r.interval === true), new Set(runs.map((r) => r.cid)).size === runs.length]")],
               [True, True, True, True, True, True, [True, True]])
            b.chrome.call("Page.navigate", {"url": "about:blank"}, tab.sid)
        finally:
            del os.environ["DESIGN_KIT_DATA_FLOOR_S"]
            server.stop()
            server.start()
    finally:
        undeclare()
        if pid:
            with contextlib.suppress(ProcessLookupError): os.kill(pid, signal.SIGKILL)
        for one in (TICK_N, SLOW_PID):
            with contextlib.suppress(FileNotFoundError): os.remove(one)

STUCK = "artifacts/stuck.html"
STUCK_PIDS = [os.path.join(os.path.dirname(ROOT), "stuck-pid-%d" % n) for n in (1, 2)]
# the bar's status line of Refresh data
RAN = "(document.querySelector('#ran') || {}).textContent"
# the viewer's GET /_data answered by no server while noData holds
NO_DATA_READS = "{ const real = fetch; window.noData = false; window.fetch = (at, ...more) => (window.noData && String(at).startsWith('/_data?') ? Promise.reject(new TypeError('held')) : real(at, ...more)); }"

def line_is(tab, name, want, seconds=3):
    """The command's line once its words are want, else None."""
    return tab.wait("((l) => l && l[0] === %s && l)(%s)" % (json.dumps(want), LINE_OF % json.dumps(name)), seconds)

def slept(n):
    return ["python3", "-c", "import os, time; open(%s, 'w').write(str(os.getpid())); time.sleep(%d)" % (json.dumps(STUCK_PIDS[n]), 30 - n)]

def pid_of(n):
    until = time.monotonic() + 4
    while not os.path.exists(STUCK_PIDS[n]) and time.monotonic() < until:
        time.sleep(0.05)
    time.sleep(0.1)
    with open(STUCK_PIDS[n]) as fh:
        return int(fh.read())

def data_lines(b):
    url = server.url + "/" + STUCK
    page(STUCK)
    undeclare()
    pids = []
    try:
        allowed(STUCK, "fast", ["python3", "-c", "print(1)"])
        tab = visit(b, url, source=RUN_LOG + NO_DATA_READS)
        tab.frame()
        tab.wait(SHOWN % "#refresh", 4)
        time.sleep(ACTS)
        def stored_then_late():
            until = time.monotonic() + 4
            while "value" not in m.pagedata.data_read(ROOT, STUCK).get("fast", {}) and time.monotonic() < until:
                time.sleep(0.05)
            time.sleep(1.5)  # the data event is read before the answer, which comes a second past the stored time
        with catching(b) as (caught, _):
            caught(tab, lambda: press(tab, "#refresh"), "Response", "continueRequest", stored_then_late, routes=("*/_data_run",))
        tab.wait("document.querySelector('#refresh').ariaDisabled === null", 3)
        time.sleep(0.5)  # the read after the answer
        said = "fast: updated " + local_minute("fast", STUCK)
        eq("a run that ends before its /_data_run answer is not left running, and the bar's status line says how it went with the Data panel closed (review fix K2, WCAG 4.1.3)",
           lambda: [line_is(tab, "fast", said), tab.wait("%s === %s && %s" % (RAN, json.dumps(said), RAN), 2), tab.evaluate("[document.querySelector('#drawer').hidden, document.querySelector('#ran').role]")],
           [[said, "Stop running fast"], said, [True, "status"]])
        apart(STUCK, "fast")
        was = m.pagedata.data_read(ROOT, STUCK)["fast"]["at"]
        press(tab, "#refresh")
        until = time.monotonic() + 4
        while m.pagedata.data_read(ROOT, STUCK)["fast"]["at"] == was and time.monotonic() < until:
            time.sleep(0.05)
        tab.wait("%s === %s" % (RAN, json.dumps("fast: updated " + local_minute("fast", STUCK))), 3)
        time.sleep(ACTS)
        press(tab, "#refresh")
        soon = tab.wait("/^fast: too soon \\(\\d+ s\\)$/.test(%s) && %s" % (RAN, RAN), 3)
        time.sleep(ACTS)
        with catching(b) as (caught, _):
            caught(tab, lambda: press(tab, "#refresh"), "Request", "fulfillRequest", routes=("*/_data_run",), responseCode=409, body=REFUSED)
        eq("Refresh data says in the bar's status line a command skipped as too soon, and a refused press (review fix K2, WCAG 4.1.3)",
           lambda: [bool(soon), tab.wait("%s === 'Not run: the reason'" % RAN, 3)], [True, True])

        allowed(STUCK, "slow", slept(0), timeout=45)
        line_is(tab, "slow", "slow: not run yet")
        time.sleep(ACTS)
        press(tab, "#refresh")
        running = line_is(tab, "slow", "slow: running")
        pids.append(pid_of(0))
        changed = declare(STUCK, "slow", slept(1), timeout=45)
        eq("a run waited on whose command was declared again, so no longer allowed, is not left running (review fix K2)",
           lambda: [running, line_is(tab, "slow", "slow: not allowed", 4)], [["slow: running", "Stop running slow"], ["slow: not allowed", None]])

        m.pagedata.approve(ROOT, STUCK, "slow", m.pagedata.digest(changed))
        line_is(tab, "slow", "slow: not run yet", 4)
        press(tab, "#data")
        time.sleep(ACTS)
        press(tab, "#refresh")
        line_is(tab, "slow", "slow: running")
        pids.append(pid_of(1))
        tab.wait("((l) => l && l[0] !== 'fast: running')(%s)" % (LINE_OF % '"fast"'), 4)  # this press may run fast again, and its line's redraw holds Stop running for 600 ms
        time.sleep(ACTS)
        with catching(b) as (caught, _):
            caught(tab, lambda: press(tab, "#drawer .sources [data-stop=slow]"), "Request", "fulfillRequest", routes=("*/_data_allow",), responseCode=409, body=REFUSED)
        refused = [line_is(tab, "slow", "slow: running Not stopped: the reason"), m.pagedata.approved(ROOT, STUCK).get("slow")]
        time.sleep(ACTS)
        press(tab, "#drawer .sources [data-stop=slow]")
        eq("a Stop running the server refuses says why in the Data panel and leaves the run shown and allowed; one recorded stops it (review fix K2)",
           lambda: [refused, line_is(tab, "slow", "slow: not allowed", 4)], [[["slow: running Not stopped: the reason", "Stop running slow"], True], ["slow: not allowed", None]])

        allowed(STUCK, "late", ["python3", "-c", "import time; time.sleep(30)"], timeout=1)
        line_is(tab, "late", "late: not run yet", 4)
        tab.evaluate("window.noData = true; 1")
        time.sleep(ACTS)
        press(tab, "#refresh")
        before = line_is(tab, "late", "late: running")
        tab.evaluate("dispatchEvent(new HashChangeEvent('hashchange')); 1")
        reset = tab.wait("((l) => l && l[0] !== 'late: running')(%s)" % (LINE_OF % '"late"'), 2)
        until = time.monotonic() + 4
        while "late" not in m.pagedata.data_read(ROOT, STUCK) and time.monotonic() < until:
            time.sleep(0.05)
        apart(STUCK, "late")
        tab.wait(SHOWN % "#drawer .sources [data-stop=late]", 2)
        press(tab, "#refresh")
        again_running = line_is(tab, "late", "late: running")
        expired = tab.wait("((l) => l && l[0] !== 'late: running')(%s)" % (LINE_OF % '"late"'), 9)
        eq("a run waited on is not left running when the page is framed anew, nor past its timeout and 5 s when no outcome is read (review fix K2)",
           lambda: [before, reset, again_running, expired], [["late: running", "Stop running late"], True, ["late: running", "Stop running late"], True])
        tab.evaluate("window.noData = false; 1")
    finally:
        undeclare()
        for pid in pids:
            with contextlib.suppress(ProcessLookupError): os.kill(pid, signal.SIGKILL)
        for one in STUCK_PIDS:
            with contextlib.suppress(FileNotFoundError): os.remove(one)

def ran_said(b):
    name = "artifacts/ran-said.html"
    page(name)
    undeclare()
    try:
        allowed(name, "soon", ["python3", "-c", "print(2)"])
        allowed(name, "fast", ["python3", "-c", "print(1)"])
        tab = visit(b, server.url + "/" + name)
        tab.frame()
        tab.wait(SHOWN % "#refresh", 4)
        runner = m.pagedata.Runner(ROOT)
        runner.wait(runner.start(name, "soon")["started"], name, 10)
        line_is(tab, "soon", "soon: updated " + local_minute("soon", name), 4)
        time.sleep(ACTS)
        def stored_then_late():
            until = time.monotonic() + 4
            while "value" not in m.pagedata.data_read(ROOT, name).get("fast", {}) and time.monotonic() < until:
                time.sleep(0.05)
            time.sleep(1.5)  # the data event is read before the answer
        with catching(b) as (caught, _):
            caught(tab, lambda: press(tab, "#refresh"), "Response", "continueRequest", stored_then_late, routes=("*/_data_run",))
        tab.wait("%s.includes('fast: ')" % RAN, 3)
        time.sleep(0.3)
        eq("the first press in a tab says in the bar's status line a command skipped as too soon and one whose run was read before the answer, the later words kept (review fix K3)",
           lambda: bool(re.fullmatch(r"soon: too soon \(\d+ s\); " + re.escape("fast: updated " + local_minute("fast", name)), tab.evaluate(RAN) or "")) or tab.evaluate(RAN), True)
    finally:
        undeclare()

LATE_FRAME = "artifacts/late-frame.html"
COUNT_N = os.path.join(os.path.dirname(ROOT), "count-n")
COUNT_ARGV = ["python3", "-c", "import json, os\np = %s\nn = int(open(p).read()) + 1 if os.path.exists(p) else 1\nopen(p, 'w').write(str(n))\nprint(json.dumps({'n': n}))" % json.dumps(COUNT_N)]
# a frame's src is set slowSrc ms late, so its page loads that late
SLOW_SRC = "{ const d = Object.getOwnPropertyDescriptor(HTMLIFrameElement.prototype, 'src'); window.slowSrc = 0; Object.defineProperty(HTMLIFrameElement.prototype, 'src', { get() { return d.get.call(this); }, set(v) { if (window.slowSrc) setTimeout(() => d.set.call(this, v), slowSrc); else d.set.call(this, v); } }); }"
DATA_READS = "{ const real = fetch; window.dataReads = 0; window.fetch = (at, ...more) => { const got = real(at, ...more); if (String(at).startsWith('/_data?')) got.then(() => dataReads++, () => {}); return got; }; }"

def data_reframed(b):
    page(LATE_FRAME)
    undeclare()
    with contextlib.suppress(FileNotFoundError): os.remove(COUNT_N)
    try:
        allowed(LATE_FRAME, "count", COUNT_ARGV)
        ran(LATE_FRAME)
        tab = visit(b, server.url + "/" + LATE_FRAME, source=SLOW_SRC + DATA_READS)
        seeded = tab.frame().evaluate("fetch('/_data/count').then((r) => r.json())")
        apart(LATE_FRAME, "count")
        reads = tab.evaluate("dataReads")
        tab.evaluate(MARK)
        tab.evaluate("window.slowSrc = 4000; dispatchEvent(new HashChangeEvent('hashchange')); 1")
        tab.wait(NEW, 3)
        ran(LATE_FRAME)
        meanwhile = tab.wait("dataReads > %d && !document.querySelector('iframe').hasAttribute('src')" % reads, 3)
        stale = tab.evaluate("JSON.parse(document.querySelector('iframe').name).data.count.value")
        f = tab.frame()
        eq("values a data message brought while a new frame was loading reach its page once it is ready, its seed older (review fix K2)",
           lambda: [seeded, meanwhile, stale, f.wait("fetch('/_data/count').then((r) => r.json()).then((v) => v.n === 2)", 3)],
           [{"n": 1}, True, {"n": 1}, True])
    finally:
        undeclare()
        with contextlib.suppress(FileNotFoundError): os.remove(COUNT_N)

def data_focus(b):
    name = "artifacts/focus-data.html"
    page(name)
    undeclare()
    try:
        allowed(name, "fail", ["python3", "-c", "import sys; sys.stderr.write('no such file'); sys.exit(2)"])
        ran(name)
        tab = visit(b, server.url + "/" + name)
        tab.frame()
        tab.wait(SHOWN % "#data", 4)
        press(tab, "#data")
        tab.wait(SHOWN % "#drawer .sources summary", 3)
        time.sleep(ACTS)
        press(tab, "#drawer .sources summary")
        opened = tab.wait("document.querySelector('#drawer .sources details').open && document.activeElement.localName === 'summary'", 2)
        declare(name, "other", ["python3", "-c", "print(1)"])
        state = "[document.querySelector('#drawer .sources details').open, document.activeElement.localName, (document.activeElement.closest('details') || { dataset: {} }).dataset.source]"
        on_summary = tab.wait("!!(%s) && %s" % (LINE_OF % '"other"', state), 4)
        tab.key("Tab")
        on_pre = tab.evaluate("document.activeElement.localName")
        declare(name, "third", ["python3", "-c", "print(3)"])
        eq("a failure opened in the Data panel stays open, and the focus stays on its summary or its stderr, over a data event's redraw (review fix K2, WCAG 2.4.3)",
           lambda: [opened, on_summary, on_pre, tab.wait("!!(%s) && %s" % (LINE_OF % '"third"', state), 4)], [True, [True, "summary", "fail"], "pre", [True, "pre", "fail"]])
    finally:
        undeclare()

SAIDS = "window.saids = []; new MutationObserver(() => saids.push(document.querySelector('#drawer section[aria-label=\"Notes on this page\"] > p[role=status]').textContent)).observe(document.querySelector('#drawer section[aria-label=\"Notes on this page\"] > p[role=status]'), { childList: true, characterData: true, subtree: true }); 1"
SESSION_SAID = "saids.filter((s) => s.startsWith('Session replied'))"
LATE_NOTES = "{ const real = fetch; window.fetch = (at, ...more) => { const got = real(at, ...more); if (!String(at).startsWith('/_notes') || !window.late) return got; window.late = false; return got.then((r) => new Promise((done) => setTimeout(done, 1500, r))); }; }"
ROOTS = "[...document.querySelectorAll('#drawer li[data-root]')].map((li) => li.dataset.root)"
THREAD = "document.querySelector('#drawer li[data-root=\"%s\"]')"
answered = [0]

def root(n, kind="note", **more):
    """A thread's root as serve.py stores one on NOTED, at second n of 2026-11-30."""
    row = {"id": "%08x" % n, "ts": "2026-11-30T00:%02d:%02dZ" % (n // 60, n % 60), "cid": "%016x" % n, "page": NOTED, "kind": kind}
    row.update({"anchor": None, "text": "note %d" % n, "context": {}, "status": "open", "reply": ""} if kind == "note" else {"name": "add-row", "payload": {"n": n}, "by": "you", "status": "open"})
    return dict(row, **more)

def answer(parent, by="session", **more):
    """A reply row (text) or a status row (status) on parent, each a second newer than the last."""
    answered[0] += 1
    n = answered[0]
    row = {"kind": "status" if "status" in more else "reply", "id": "%08x" % (0x10000000 + n), "ts": "2026-11-30T01:%02d:%02dZ" % (n // 60 % 60, n % 60), "cid": "%016x" % (0x10000000 + n), "page": NOTED, "parent": parent, "by": by}
    return dict(row, **({} if "status" in more or "text" in more else {"text": "reply %d" % n}), **more)

def append(*rows):
    with open(os.path.join(ROOT, "notes.jsonl"), "a", encoding="utf-8") as fh:
        fh.write("".join(json.dumps(r) + "\n" for r in rows))

def by_session(nid, *more):
    """dk notes --reply as a session runs it on this docroot; its exit code."""
    return subprocess.run(["bash", os.path.join(here, "dk.sh"), "notes", "--reply", nid, *more], cwd=os.path.dirname(ROOT), env=dict(os.environ, DESIGN_KIT_DIR=ROOT), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode

def threads(b):
    forget("notes.jsonl")
    append(*[root(n) for n in range(1, 26)])
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    eq("a closed drawer counts no thread without a reply by session, an action or a status (criterion 24)", lambda: tab.evaluate(COUNT), "Notes")
    append(answer("00000001"))
    eq("a closed drawer's Notes counts the thread a reply by session lands on, after the nudge (criteria 12, 24)", lambda: becomes(tab, COUNT, "Notes (1)", 3), "Notes (1)")
    opens(tab, f)
    eq("the drawer orders threads by newest activity: the oldest root, replied to last, comes first, 20 drawn (criterion 24)", lambda: [tab.wait(THREADS_DRAWN + " === 20"), tab.evaluate(ROOTS)[:3]], [True, ["00000001", "00000019", "00000018"]])
    press(tab, "#notes")
    eq("opening the drawer and closing it leaves its count at none (criterion 24)", lambda: [time.sleep(0.3), tab.evaluate(COUNT)][1], "Notes")
    other = visit(b, server.url + "/" + NOTED, beside=True)
    other.frame()
    eq("a second tab of the page keeps its own count (criterion 24)", lambda: [becomes(other, COUNT, "Notes (1)", 3), tab.evaluate(COUNT)], ["Notes (1)", "Notes"])
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    append(*[answer("00000002", text="r%d" % i) for i in range(1, 61)])
    opens(tab, f)
    eq("a thread of 60 replies draws its 50 newest under 10 earlier replies (criterion 24)", lambda: [tab.wait("!!" + THREAD % "00000002" + ".querySelector('.earlier')"), tab.evaluate("((li) => [li.querySelector('.earlier').textContent, li.querySelectorAll('.reply').length, li.querySelector('.reply').textContent])(%s)" % (THREAD % "00000002"))], [True, ["10 earlier replies", 50, "Session: r11"]])
    append(answer("00000005", by="you", text="mine"), answer("00000005", text="theirs"), answer("00000005", by="you", status="resolved"))
    mine = ["Resolved", "Page", "note 5", "You: mine", "Session: theirs", "You marked it resolved", "Reply", "Reopen"]
    eq("replies and status changes are labelled You or Session from their by field (criterion 11)", lambda: becomes(tab, "[...%s.children].map((e) => e.textContent)" % (THREAD % "00000005"), mine, 3), mine)
    append(answer("00000003", text="over to you"))
    eq("a thread whose newest row is a reply by session reads Open, waiting on you (criterion 29)", lambda: becomes(tab, "(%s.querySelector('.st') || {}).textContent" % (THREAD % "00000003"), "Open, waiting on you", 3), "Open, waiting on you")
    tab.evaluate(SAIDS)
    by_session("00000004", "--text", "Header is <b>sticky</b> now\u202e\nsecond line")
    eq("an open drawer shows a reply dk notes --reply wrote within 2 s, by Session, markup as text, a hidden character as its U+ code, its line break kept (criteria 12, 17)",
       lambda: [tab.wait("!!%s && %s.textContent.includes('sticky')" % (THREAD % "00000004", THREAD % "00000004"), 2), tab.evaluate("((e) => [e.textContent, [...e.querySelectorAll('*')].map((x) => x.localName)])(%s.querySelector('.reply'))" % (THREAD % "00000004"))],
       [True, ["Session: Header is <b>sticky</b> nowU+202E\nsecond line", ["b", "span", "bdi", "code", "bdi"]]])
    eq("a reply by session that lands while the drawer is open is said once: Session replied on its thread (criterion 34)", lambda: [time.sleep(0.5), tab.evaluate(SESSION_SAID)][1], ["Session replied on note 4"])
    append(root(26))
    eq("and not again at the next read (criterion 34)", lambda: [tab.wait("!!" + THREAD % "0000001a", 3), tab.evaluate(SESSION_SAID)], [True, ["Session replied on note 4"]])
    tab = visit(b, server.url + "/" + NOTED, source=LATE_NOTES)
    f = tab.frame()
    tab.evaluate(SAIDS)
    opens(tab, f)
    eq("the replies present when the tab first read the notes are not said (criterion 34)", lambda: [tab.wait(THREADS_DRAWN + " === 20"), time.sleep(0.5), tab.evaluate(SESSION_SAID)][::2], [True, []])
    tab.evaluate("window.late = true; 1")
    append(root(27))
    time.sleep(0.8)
    append(root(28))
    eq("two reads answered in reverse order leave the drawer drawing the newer one's answer (criterion 35)", lambda: [tab.wait("!!" + THREAD % "0000001c", 3), time.sleep(1.5), tab.evaluate("!!" + THREAD % "0000001c")][::2], [True, True])
    server.stop()
    by_session("0000001b", "--text", "written while it was down")
    f = reframed(tab, server.start)
    eq("after a server restart an open drawer shows rows written while it was down (criterion 12)", lambda: tab.wait("[...document.querySelectorAll('#drawer .reply')].some((e) => e.textContent === 'Session: written while it was down')", 8), True)
    payload = {"html": "<img src=x>", "flip": "a\u202eb", "long": "y" * 400}
    js = json.dumps(payload, separators=(",", ":"), ensure_ascii=False)
    append(root(29, kind="action", payload=payload))
    eq("an action root draws Action <name>, the first 300 characters of its payload as text, a hidden character as its U+ code, and its size (criterion 38)",
       lambda: [becomes(tab, "!!" + THREAD % "0000001d", True, 3), tab.evaluate("((li) => [[...li.children].map((e) => e.textContent), li.querySelectorAll('img').length])(%s)" % (THREAD % "0000001d"))],
       [True, [["Open", "Action add-row", js[:300].replace("\u202e", "U+202E"), "%d B" % len(js.encode()), "Reply", "Resolve"], 0]])
    forget("notes.jsonl")

REPLY_BOX, REPLY_TEXT = "#reply", "#reply textarea"
SEND_REPLY, CANCEL_REPLY = "#reply button.primary", "#reply button:last-child"
REPLY_WHY = "(document.querySelector('#reply .why') || {}).textContent"
NOTES_SAID = "document.querySelector('#drawer section[aria-label=\"Notes on this page\"] > p[role=status]').textContent"
CONTROLS = "Object.fromEntries([...document.querySelectorAll('#drawer li[data-root]')].map((li) => [li.dataset.root, [...li.querySelectorAll('button')].map((e) => e.textContent)]))"
CONTROL = "#drawer li[data-root=\"%s\"] button[data-act=%s]"
POSTED = "window.posted = []; { const real = fetch; window.fetch = (at, init, ...more) => { if (String(at) === '/_note_reply') posted.push(JSON.parse(init.body)); return real(at, init, ...more); }; }"
REFUSED = base64.b64encode(b'{"recorded": false, "error": "the reason"}').decode()

def yours(parent):
    """[kind, text or status] of each row by you on parent."""
    return [[r["kind"], r.get("text", r.get("status"))] for r in noted() if r.get("by") == "you" and r.get("parent") == parent]

def front(b, tab):
    b.chrome.call("Page.bringToFront", {}, tab.sid)
    tab.wait("!document.hidden")
    time.sleep(ACTS)

def scroll_to(tab, selector):
    """The element scrolled to the middle of the drawer: a press lands only on what is in the window, and a scroll holds every consent control 600 ms."""
    tab.evaluate("document.querySelector(%s).scrollIntoView({ block: 'center' }); 1" % json.dumps(selector))

def cids(tab, parent):
    return [p["cid"] for p in tab.evaluate("posted") if p.get("parent") == parent]

def replies(b):
    forget("notes.jsonl")
    append(root(1), root(2, status="addressed"), root(3, status="dismissed"), root(4, status="resolved"), root(5, kind="action"))
    tab = visit(b, server.url + "/" + NOTED, source=POSTED)
    f = tab.frame()
    opens(tab, f)
    tab.wait(THREADS_DRAWN + " === 5")
    eq("Resolve on every open, addressed or dismissed note and action, Reopen on a resolved one (criterion 30)", lambda: tab.evaluate(CONTROLS), {"00000001": ["Reply", "Resolve"], "00000002": ["Reply", "Resolve"], "00000003": ["Reply", "Resolve"], "00000004": ["Reply", "Reopen"], "00000005": ["Reply", "Resolve"]})
    press(tab, CONTROL % ("00000001", "reply"))
    eq("Reply opens one composer outside the list, naming its thread, the focus in it, with the characters left (criteria 11, 36)", lambda: [tab.wait("!!document.querySelector('%s')" % REPLY_BOX), tab.evaluate("[document.querySelector('#reply-on').textContent, %s, !document.querySelector('#drawer ul').contains(document.querySelector('#reply')), document.querySelector('#reply .left').textContent]" % FOCUS)], [True, ["Reply on note 1", "textarea", True, "2000 characters left"]])
    types(tab, "first reply")
    press(tab, SEND_REPLY)
    eq("Send reply does nothing for 600 ms (criterion 11)", (time.sleep(0.2), yours("00000001"))[1], [])
    time.sleep(ACTS)
    press(tab, SEND_REPLY)
    eq("then it records one reply by you on its thread, drawn as You (criteria 1, 11)", lambda: [tab.wait("!document.querySelector('%s')" % REPLY_BOX, 4), yours("00000001"), becomes(tab, "[...%s.querySelectorAll('.reply')].map((e) => e.textContent)" % (THREAD % "00000001"), ["You: first reply"], 3)], [True, [["reply", "first reply"]], ["You: first reply"]])
    time.sleep(ACTS)
    tab.evaluate(CHANGE)
    press(tab, CONTROL % ("00000002", "resolve"))
    eq("Resolve does nothing for 600 ms (criterion 11)", (time.sleep(0.2), yours("00000002"))[1], [])
    time.sleep(ACTS)
    press(tab, CONTROL % ("00000002", "resolve"))
    eq("then it records one status row by you, and the thread reads Resolved with Reopen (criteria 11, 30)", lambda: [becomes(tab, "[%s.querySelector('.st').textContent, [...%s.querySelectorAll('button')].map((e) => e.textContent)]" % (THREAD % "00000002", THREAD % "00000002"), ["Resolved", ["Reply", "Reopen"]], 3), yours("00000002")], [["Resolved", ["Reply", "Reopen"]], [["status", "resolved"]]])
    time.sleep(ACTS)
    press(tab, CONTROL % ("00000004", "reopen"))
    eq("Reopen records an open status row by you, and the thread reads Open with Resolve (criteria 11, 30)", lambda: [becomes(tab, "%s.querySelector('.st').textContent" % (THREAD % "00000004"), "Open", 3), yours("00000004")], ["Open", [["status", "open"]]])
    time.sleep(ACTS)
    press(tab, CONTROL % ("00000003", "reply"))
    types(tab, "half")
    by_session("00000002", "--text", "meanwhile")
    eq("a half-typed reply survives a nudge's redraw, the focus still in it (criterion 11)", lambda: [becomes(tab, "[...document.querySelectorAll('#drawer .reply')].some((e) => e.textContent === 'Session: meanwhile')", True, 3), tab.evaluate("[document.querySelector('%s').value, %s]" % (REPLY_TEXT, FOCUS))], [True, ["half", "textarea"]])
    f = reframed(tab, lambda: (server.stop(), server.start()))
    eq("and a server restart (criterion 11)", lambda: [time.sleep(0.3), tab.evaluate("[document.querySelector('%s').value, document.querySelector('#reply-on').textContent]" % REPLY_TEXT)][1], ["half", "Reply on note 3"])
    server.stop()
    tab.wait(STRIPS + ".length", 8)
    time.sleep(ACTS)
    press(tab, SEND_REPLY)
    eq("a reply sent while the server is down says so in the composer's status line, the focus still in the composer (criteria 11, 38)", lambda: [tab.wait("%s === 'The preview server did not answer'" % REPLY_WHY, 12), tab.evaluate("[document.querySelector('#reply').contains(document.activeElement), document.querySelector('%s').value, (document.querySelector('%s') || {}).textContent]" % (REPLY_TEXT, SEND_REPLY))], [True, [True, "half", "Send again"]])
    f = reframed(tab, server.start)
    time.sleep(ACTS)
    press(tab, SEND_REPLY)
    eq("and Send again records it once the server is back (criterion 11)", lambda: [tab.wait("!document.querySelector('%s')" % REPLY_BOX, 4), [r for r in yours("00000003") if r == ["reply", "half"]]], [True, [["reply", "half"]]])
    time.sleep(ACTS)
    tab.evaluate("document.querySelector('%s').focus(); 1" % (CONTROL % ("00000004", "resolve")))
    by_session("00000005", "--text", "x")
    eq("with the focus on a thread's Resolve, a nudge's redraw leaves it there (criterion 34)", lambda: [becomes(tab, "[...document.querySelectorAll('#drawer .reply')].some((e) => e.textContent === 'Session: x')", True, 3), tab.evaluate("[document.activeElement.closest('li[data-root]')?.dataset.root, document.activeElement.dataset.act]")], [True, ["00000004", "resolve"]])
    other = visit(b, server.url + "/" + NOTED, beside=True, source=POSTED)
    g = other.frame()
    opens(other, g)
    other.wait(THREADS_DRAWN + " === 5")
    time.sleep(ACTS)
    press(other, CONTROL % ("00000004", "resolve"))
    eq("a Resolve in one tab shows in the other, whose focus goes to that thread's first control (criteria 12, 34)", lambda: [becomes(tab, "%s.querySelector('.st').textContent" % (THREAD % "00000004"), "Resolved", 3), tab.evaluate("[document.activeElement.closest('li[data-root]')?.dataset.root, document.activeElement.dataset.act]")], ["Resolved", ["00000004", "reply"]])
    for one, said_by in ((tab, "from A"), (other, "from B")):
        front(b, one)
        press(one, CONTROL % ("00000005", "reply"))
        types(one, said_by)
        time.sleep(ACTS)
        press(one, SEND_REPLY)
        one.wait("!document.querySelector('%s')" % REPLY_BOX, 4)
    both = ["Session: x", "You: from A", "You: from B"]
    eq("two tabs of one page each send a reply, and both drawers show both in ts order (criterion 12)", lambda: [becomes(one, "[...%s.querySelectorAll('.reply')].map((e) => e.textContent)" % (THREAD % "00000005"), both, 3) for one in (tab, other)], [both, both])
    tab = visit(b, server.url + "/" + NOTED, source=POSTED)
    f = tab.frame()
    opens(tab, f)
    tab.wait(THREADS_DRAWN + " === 5")
    with catching(b) as (held, paused):
        time.sleep(ACTS)
        def meanwhile():
            press(tab, CONTROL % ("00000003", "resolve"))
            eq("a pending Resolve is disabled and a press on it does nothing (criterion 30)", lambda: [tab.evaluate("document.querySelector('%s').ariaDisabled" % (CONTROL % ("00000003", "resolve"))), len(cids(tab, "00000003"))], ["true", 1])
        held(tab, lambda: press(tab, CONTROL % ("00000003", "resolve")), "Request", "continueRequest", meanwhile, routes=("*/_note_reply",))
        eq("and its answer writes one status row (criterion 30)", lambda: [becomes(tab, "%s.querySelector('.st').textContent" % (THREAD % "00000003"), "Resolved", 3), [r for r in yours("00000003") if r[0] == "status"]], ["Resolved", [["status", "resolved"]]])
        scroll_to(tab, CONTROL % ("00000001", "resolve"))
        time.sleep(ACTS)
        held(tab, lambda: press(tab, CONTROL % ("00000001", "resolve")), "Request", "failRequest", routes=("*/_note_reply",), errorReason="ConnectionRefused")
        eq("a Resolve the server did not answer says so, and its retry sends the same cid and writes one row (criterion 30)", lambda: [becomes(tab, NOTES_SAID, "The preview server did not answer", 3), (time.sleep(ACTS), press(tab, CONTROL % ("00000001", "resolve")), becomes(tab, "%s.querySelector('.st').textContent" % (THREAD % "00000001"), "Resolved", 3))[2], len(set(cids(tab, "00000001"))), [r for r in yours("00000001") if r[0] == "status"]], ["The preview server did not answer", "Resolved", 1, [["status", "resolved"]]])
        for status in (404, 409):
            time.sleep(ACTS)
            held(tab, lambda: press(tab, CONTROL % ("00000005", "resolve")), "Request", "fulfillRequest", routes=("*/_note_reply",), responseCode=status, body=REFUSED)
            eq("a %d to Resolve says why and keeps no cid (criterion 32)" % status, lambda: becomes(tab, NOTES_SAID, "Not recorded: the reason", 3), "Not recorded: the reason")
            tab.evaluate("document.querySelector('#drawer section[aria-label=\"Notes on this page\"] > p[role=status]').textContent = ''; 1")
        time.sleep(ACTS)
        press(tab, CONTROL % ("00000005", "resolve"))
        eq("so the next Resolve is a new post with a cid of its own (criterion 32)", lambda: [becomes(tab, "%s.querySelector('.st').textContent" % (THREAD % "00000005"), "Resolved", 3), len(set(cids(tab, "00000005")))], ["Resolved", 3])
        time.sleep(ACTS)
        scroll_to(tab, CONTROL % ("00000002", "reply"))
        press(tab, CONTROL % ("00000002", "reply"))
        types(tab, "refused")
        for status in (404, 409):
            time.sleep(ACTS)
            held(tab, lambda: press(tab, SEND_REPLY), "Request", "fulfillRequest", routes=("*/_note_reply",), responseCode=status, body=REFUSED)
            eq("a %d to Send reply says why in the composer, offers no Send again and keeps the text (criterion 32)" % status, lambda: [tab.wait("%s === 'Not recorded: the reason'" % REPLY_WHY, 3), tab.evaluate("[[...document.querySelectorAll('#reply button')].filter((e) => e.checkVisibility()).map((e) => e.textContent), document.querySelector('%s').value]" % REPLY_TEXT)], [True, [["Cancel"], "refused"]])
            tab.evaluate("document.querySelector('%s').dispatchEvent(new Event('input', { bubbles: true })); 1" % REPLY_TEXT)
        time.sleep(ACTS)
        press(tab, CANCEL_REPLY)
    def reply_capped(typed):
        """typed into a reply on note 4, then sent: [what the composer held, what it said is left, its body's bytes, the reply text stored]."""
        time.sleep(ACTS)
        scroll_to(tab, CONTROL % ("00000004", "reply"))
        press(tab, CONTROL % ("00000004", "reply"))
        types(tab, typed)
        held = tab.evaluate("((t) => [t.value, document.querySelector('#reply .left').textContent, new TextEncoder().encode(JSON.stringify({ page: '/%s', parent: '00000004', text: t.value, cid: '0'.repeat(16), project: 'x'.repeat(12) })).length])(document.querySelector('%s'))" % (NOTED, REPLY_TEXT))
        time.sleep(ACTS)
        press(tab, SEND_REPLY)
        tab.wait("!document.querySelector('%s')" % REPLY_BOX, 4)
        return held + [[r[1] for r in yours("00000004") if r[0] == "reply"][-1:]]
    for label, typed in (("ASCII", "x" * 2500), ("4-byte", chr(0x1F600) * 3000)):
        eq("the reply composer takes no input past 2,000 %s characters, says none are left, and the server stores what it held (criterion 36)" % label, lambda: (lambda held, left, size, stored: [held == typed[:2000], left, stored == [held]])(*reply_capped(typed)), [True, "0 characters left", True])
    eq("past 8 KiB of body, on characters JSON writes in 6 bytes, it takes no input either, says the bytes left, and the server stores what it held, answering no 413 (criterion 36)", lambda: (lambda held, left, size, stored: [size <= 8192, len(held) > 1300, re.fullmatch(r"[0-5] bytes left", left) is not None, stored == [held]])(*reply_capped("\x01" * 3000)), [True, True, True, True])
    time.sleep(ACTS)
    scroll_to(tab, CONTROL % ("00000001", "reply"))
    press(tab, CONTROL % ("00000001", "reply"))
    tab.key("Escape")
    eq("Escape closes an empty reply composer, then the drawer", lambda: [tab.evaluate("[!document.querySelector('%s'), %s]" % (REPLY_BOX, DRAWN)), (tab.key("Escape"), tab.evaluate(DRAWN))[1]], [[True, True], False])
    forget("notes.jsonl")

# which strips were drawn, in turn, since the document began
SAID = "window.said = []; addEventListener('DOMContentLoaded', () => { const at = document.querySelector('#strips'); if (at) new MutationObserver((all) => { for (const one of all) for (const el of one.addedNodes) said.push(el.dataset.kind); }).observe(at, { childList: true }); });"
CDN, IMAGES, NET, OTHER = "cdn.example.org", "img.example.net", "artifacts/net.html", "artifacts/fixture.html"
EVERY = ["script-src", "style-src", "img-src", "font-src", "media-src"]
BLOCKED = "#strips [data-kind=blocked]"
ALLOW, ROW = BLOCKED + " [data-consent]", "#drawer .hosts button"
ASKS = "[...document.querySelectorAll('%s')].map((s) => [...s.children].map((e) => e.textContent))" % BLOCKED
LISTED = "[...document.querySelectorAll('#drawer .hosts')].map((ul) => [...ul.children].map((li) => [...li.children].map((e) => e.textContent)))"
NETWORK = "(({ hidden, textContent }) => (hidden ? null : textContent))(document.querySelector('#network'))"
PANELS = "[...document.querySelectorAll('#bar button[aria-controls=drawer]')].map((e) => [e.id, e.getAttribute('aria-expanded')]).concat([...document.querySelectorAll('#drawer section')].filter((e) => e.checkVisibility()).map((e) => e.ariaLabel))"

def loads(title="net", body='<script src="https://%s/a.js"></script><link rel="stylesheet" href="https://%s/a.css"><img src="https://%s/i.png" alt="">' % (CDN, CDN, IMAGES)):
    page(NET, title=title, body=body)

def asks(host, kinds, *whys):
    return ["%s blocked: %s" % (host, kinds)] + list(whys) + ["Allow for this page", "Keep blocked"]

def blocked(f, host, kind="script"):
    """The page says it was refused a file of this kind from host."""
    f.evaluate("parent." + POST % json.dumps({"dk": 1, "t": "blocked", "host": host, "kind": kind}) + "1")

def becomes(tab, expression, want, seconds=8):
    """expression's value once it is want, else its last when the seconds run out."""
    tab.wait("JSON.stringify(%s) === %s" % (expression, json.dumps(json.dumps(want, separators=(",", ":"), ensure_ascii=False))), seconds)
    return tab.evaluate(expression)

def policy(name, host=CDN):
    """The directives of this page's policy that name host."""
    csp, _ = got(json.loads(got("/_page?page=" + quote(name))[1])["src"])
    return [directive.split()[0] for directive in csp.split("; ") if "https://" + host in directive.split()]

def approved(hosts=None):
    """.allow.json with these hosts for NET, or none."""
    for name in (".allow.json", ".allow.json.bad"):
        if os.path.exists(os.path.join(ROOT, name)):
            os.unlink(os.path.join(ROOT, name))
    if hosts is not None:
        put(".allow.json", hosts if isinstance(hosts, str) else json.dumps({NET: hosts}))

def approves(b):
    approved()
    loads()
    tab = visit(b, server.url + "/" + NET, source=SAID)
    tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    of_cdn, of_images = asks(CDN, "scripts, styles"), asks(IMAGES, "images")
    eq("a blocked host shows one strip with its name and kinds, said once", lambda: [becomes(tab, ASKS, [of_cdn, of_images]), tab.evaluate("said")], [[of_cdn, of_images], ["blocked"] * 2])
    eq("and takes no focus", lambda: tab.evaluate(FOCUS), "iframe")
    eq("Network appears with a count when a host is blocked", lambda: tab.evaluate(NETWORK), "Network (2)")
    time.sleep(ACTS)
    tab.evaluate("window.said = []; new MutationObserver((all) => { for (const one of all) for (const el of one.addedNodes) said.push(el.textContent); }).observe(document.querySelector('#strips'), { childList: true, subtree: true }); 1")
    was = policy(NET)
    reframed(tab, lambda: press(tab, ALLOW))
    eq("Allow changes this page's policy only", lambda: [was, policy(NET), policy(OTHER), policy(NET, IMAGES)], [[], EVERY, [], []])
    eq("Allow reloads the frame, which asks for that host no more; the host still blocked is not said again", lambda: [time.sleep(2.8), tab.evaluate("[%s, %s, said]" % (ASKS, NETWORK))][1], [[of_images], "Network (2)", []])
    eq("the browser keeps no approval", lambda: tab.evaluate("[localStorage, sessionStorage].flatMap(Object.entries).filter((one) => one.join().includes('%s'))" % CDN), [])
    press(tab, "#network")
    both = [[[CDN, "Remove"]], [[IMAGES, "images", "Allow"]]]
    eq("Network lists allowed hosts with Remove and blocked ones with Allow, under their names", lambda: tab.evaluate("[%s, [...document.querySelectorAll('#drawer h3')].map((e) => e.textContent), [...document.querySelectorAll('%s')].map((e) => e.ariaLabel)]" % (LISTED, ROW)), [both, ["Allowed", "Blocked"], ["Remove: " + CDN, "Allow: " + IMAGES]])
    eq("the list survives a restart", lambda: [bool(reframed(tab, lambda: (server.stop(), server.start()))), policy(NET), tab.evaluate(LISTED)], [True, EVERY, both])
    again(b, tab)
    press(tab, "#network")
    eq("and a tab reload", lambda: becomes(tab, LISTED, both), both)
    time.sleep(ACTS)
    tab.evaluate("document.querySelector('%s').focus(); 1" % ROW)
    reframed(tab, lambda: tab.key("Enter"))
    eq("Remove takes it away, the focus stays at its host, and it is asked for as the page loads it again", lambda: [policy(NET), becomes(tab, ASKS, [of_images, of_cdn]), tab.evaluate("document.activeElement.ariaLabel"), tab.evaluate(LISTED)],
       [[], [of_images, of_cdn], "Allow: " + CDN, [[[IMAGES, "images", "Allow"], [CDN, "scripts, styles", "Allow"]]]])
    fitted(tab, tab.frame())
    press(tab, BLOCKED + "[data-key='%s'] button:last-child" % CDN)
    eq("Keep blocked takes the strip away", lambda: becomes(tab, ASKS, [of_images]), [of_images])
    listed = tab.evaluate(LISTED)
    reframed(tab, lambda: loads("saved"))
    eq("Keep blocked survives a frame reload, and Network lists the host with Allow", lambda: [time.sleep(2.8), tab.evaluate("[%s, %s]" % (ASKS, LISTED))][1], [[of_images], listed])
    again(b, tab)
    tab.wait(NETWORK)
    press(tab, "#network")
    listed[0].reverse()
    eq("and a reload of the tab", lambda: [becomes(tab, LISTED, listed), time.sleep(0.5), tab.evaluate(ASKS)], [listed, None, [of_images]])
    time.sleep(PACE)
    def twice():
        for _ in range(2):
            press(tab, "#drawer [data-host='%s']" % CDN)
            time.sleep(0.15)
    reframed(tab, twice)
    eq("Allow in Network allows a host kept blocked, a double click too", lambda: [policy(NET), becomes(tab, LISTED, both), time.sleep(0.5), policy(NET)], [EVERY, both, None, EVERY])
    reframed(tab, lambda: loads("empty", ""))
    eq("a host the page asks no more for leaves the list", lambda: [becomes(tab, NETWORK, "Network (1)"), tab.evaluate("[%s, %s]" % (ASKS, LISTED))], ["Network (1)", [[], both[:1]]])
    time.sleep(ACTS)
    tab.evaluate("document.querySelector('%s').focus(); 1" % ROW)
    reframed(tab, lambda: tab.key("Enter"))
    eq("Network hidden again with no host left", lambda: [becomes(tab, NETWORK, None), tab.evaluate("[%s, %s]" % (DRAWN, FOCUS)), policy(NET)], [None, [False, "iframe"], []])
    reframed(tab, lambda: loads())
    eq("and there again with one, asked for anew where Allow had ended Keep blocked", lambda: [becomes(tab, ASKS, [of_cdn, of_images]), tab.evaluate(NETWORK)], [[of_cdn, of_images], "Network (2)"])
    tab = visit(b, server.url + "/" + NET)
    eq("Keep blocked lasts for the tab", lambda: becomes(tab, ASKS, [of_cdn, of_images]), [of_cdn, of_images])
    for _ in range(2):
        fitted(tab, tab.frame())
        press(tab, BLOCKED + " button:last-child")
    reframed(tab, lambda: loads("empty again", ""))
    eq("with none allowed the last blocked host hides Network too", lambda: [becomes(tab, NETWORK, None), tab.evaluate(ASKS)], [None, []])
    reframed(tab, lambda: loads())
    becomes(tab, NETWORK, "Network (2)")
    approved([IMAGES])
    reframed(tab, lambda: loads("by another tab"))
    eq("an approval made elsewhere is taken at the next load", lambda: [tab.evaluate(NETWORK), press(tab, "#network"), tab.evaluate(LISTED)], ["Network (2)", None, [[[IMAGES, "Remove"]], [[CDN, "scripts, styles", "Allow"]]]])

def refuses(b):
    loads()
    of_images = asks(IMAGES, "images")
    full = ["h%d.example.org" % n for n in range(20)]
    approved(full)
    tab = visit(b, server.url + "/" + NET)
    becomes(tab, ASKS, [asks(CDN, "scripts, styles"), of_images])
    time.sleep(ACTS)
    press(tab, ALLOW)
    why = "Not recorded: a page may load from at most 20 hosts; remove one first"
    eq("a cap's refusal names the cap, and Allow stays", lambda: becomes(tab, ASKS, [asks(CDN, "scripts, styles", why), of_images]), [asks(CDN, "scripts, styles", why), of_images])
    press(tab, "#network")
    eq("Network says so too", lambda: tab.evaluate("[document.querySelector('#drawer section:last-child [role=status]').textContent, %s]" % NETWORK), [CDN + ": " + why, "Network (22)"])
    tab.evaluate("window.rewrites = 0; new MutationObserver((all) => { rewrites += all.length; }).observe(document.querySelector('#drawer section:last-child [role=status]'), { childList: true, characterData: true, subtree: true }); 1")
    blocked(tab.frame(), IMAGES, "img")
    eq("once: the hosts drawn again do not write it again", lambda: [time.sleep(PACE + 0.5), tab.evaluate("[rewrites, %s]" % NETWORK)][1], [0, "Network (22)"])
    with catching(b) as (caught, paused):
        def meanwhile():
            for how in ("click", "Enter"):
                press(tab, ALLOW, how)
            eq("while a POST is pending its host's buttons are disabled and a press posts nothing more", lambda: [time.sleep(0.3), tab.evaluate("[...document.querySelectorAll('[data-host=\"%s\"]')].map((e) => e.ariaDisabled)" % CDN), len(paused)], [None, ["true", "true"], 1])
        time.sleep(ACTS)
        caught(tab, lambda: press(tab, ALLOW), "Request", "failRequest", meanwhile, errorReason="ConnectionReset")
    lost = asks(CDN, "scripts, styles", "The preview server did not answer")
    eq("a lost answer is said, and Allow acts again", lambda: [becomes(tab, ASKS, [lost, of_images]), tab.evaluate("document.querySelector('%s').ariaDisabled" % ALLOW)], [[lost, of_images], None])
    tab.evaluate("rewrites = 0")
    time.sleep(ACTS)
    with catching(b) as (caught, _):
        caught(tab, lambda: press(tab, ALLOW), "Request", "failRequest", errorReason="ConnectionReset")
    said_again = CDN + ": The preview server did not answer"
    eq("a second failure the same as the one before is said again", lambda: [becomes(tab, "document.querySelector('#drawer section:last-child [role=status]').textContent", said_again), tab.evaluate("rewrites > 0")], [said_again, True])
    approved("{")
    reframed(tab, lambda: loads("unreadable"))
    broken = "Approvals file unreadable; all hosts blocked"
    eq("an unreadable approvals file blocks all hosts, and the viewer says so", lambda: [becomes(tab, ASKS + ".map((parts) => parts[1])", [broken, "Allow for this page"]), policy(NET, full[0]), tab.evaluate("[document.querySelector('#drawer section:last-child div .why').textContent, %s]" % NETWORK)], [[broken, "Allow for this page"], [], [broken, "Network (2)"]])
    time.sleep(ACTS)
    reframed(tab, lambda: press(tab, ALLOW))
    with open(os.path.join(ROOT, ".allow.json.bad")) as fh:
        eq("the next Allow keeps that file aside and starts a new one", lambda: [fh.read(), policy(NET), becomes(tab, ASKS, [of_images]), tab.evaluate("[...document.querySelectorAll('#drawer section:last-child .why')].map((e) => e.textContent)")], ["{", EVERY, [of_images], [""]])
    approved()

    tab = visit(b, server.url + "/" + OTHER)
    f = tab.frame()
    for n in range(10):
        blocked(f, "h%d.example" % n)
    ten = [asks("h%d.example" % n, "scripts") for n in range(10)]
    count = "(document.querySelector('#strips [data-kind=more]') || {}).textContent"
    eq("ten blocked hosts are ten strips", lambda: [becomes(tab, ASKS, ten) == ten, tab.evaluate(count)], [True, None])
    blocked(f, "h0.example", "font")
    ten[0] = asks("h0.example", "scripts, fonts")
    eq("a strip that changes stays where it is", lambda: becomes(tab, ASKS, ten) == ten, True)
    blocked(f, "h10.example")
    eq("an eleventh blocked host becomes a count", lambda: [becomes(tab, count, "1 more host blocked; Network lists it"), tab.evaluate(ASKS) == ten, tab.evaluate(NETWORK)], ["1 more host blocked; Network lists it", True, "Network (11)"])
    press(tab, BLOCKED + " button:last-child", "Enter")
    eq("and the tenth strip once one was kept blocked", lambda: [becomes(tab, ASKS, ten[1:] + [asks("h10.example", "scripts")]) == ten[1:] + [asks("h10.example", "scripts")], tab.evaluate("%s === undefined" % count)], [True, True])
    f.evaluate("for (let n = 11; n < 49; n++) parent.postMessage({ dk: 1, t: 'blocked', host: 'h' + n + '.example', kind: 'img' }, '*'); 1")
    time.sleep(1.2)
    f.evaluate("for (let n = 49; n < 99; n++) parent.postMessage({ dk: 1, t: 'blocked', host: 'h' + n + '.example', kind: 'img' }, '*'); 1")
    time.sleep(1.2)
    f.evaluate("for (let n = 99; n < 120; n++) parent.postMessage({ dk: 1, t: 'blocked', host: 'h' + n + '.example', kind: 'img' }, '*'); 1")
    eq("no more than 100 are listed, whatever a page names", lambda: [becomes(tab, NETWORK, "Network (100)"), time.sleep(PACE), tab.evaluate("[%s, %s, [...document.querySelectorAll('#strips > *')].map((s) => s.dataset.kind)]" % (NETWORK, count))], ["Network (100)", None, ["Network (100)", "89 more hosts blocked; Network lists them", ["blocked"] * 10 + ["more"]]])
    tab = visit(b, server.url + "/" + OTHER)
    f = tab.frame()
    odd = "<img src=x onerror=alert(1)>" + chr(0x202e)
    blocked(f, odd, "font")
    shown = asks(odd.replace(chr(0x202e), "U+202E"), "fonts")
    eq("a host holding markup shows as text, a character that draws nothing as its number", lambda: becomes(tab, ASKS, [shown]), [shown])
    tab = visit(b, server.url + "/" + OTHER)
    blocked(tab.frame(), "127.0.0.1")
    tab.wait(ASKS + ".length")
    time.sleep(ACTS)
    press(tab, ALLOW)
    shown = asks("127.0.0.1", "scripts", "Not recorded: host must be a public https host name with no port, such as cdn.example.org")
    eq("a host the server refuses stays blocked, for the server's reason", lambda: [becomes(tab, ASKS, [shown]), policy(OTHER, "127.0.0.1"), os.path.exists(os.path.join(ROOT, ".allow.json"))], [[shown], [], False])

PLACED = """(() => { const at = (s) => document.querySelector(s).getBoundingClientRect(), d = at('#drawer'), f = at('iframe'), p = at('BLOCKED p'), a = at('ALLOW'), k = at('BLOCKED button:last-child'), wide = innerWidth > 600;
  return { drawer: [d.left, d.right, d.top === at('#strips').bottom, wide || d.height <= innerHeight * .6], frame: wide ? f.right === d.left : f.top === d.bottom, stacked: wide ? a.left >= p.right && a.top === k.top : a.top >= p.bottom && k.top >= a.bottom,
    tall: [...document.querySelectorAll('BLOCKED button, ROW')].every((e) => e.getBoundingClientRect().height >= 24), sideways: [document.documentElement.scrollWidth, document.querySelector('#strips').scrollWidth <= innerWidth, document.querySelector('#drawer').scrollWidth <= document.querySelector('#drawer').clientWidth] }; })()""".replace("BLOCKED", BLOCKED).replace("ALLOW", ALLOW).replace("ROW", ROW)

def panels(b):
    approved([CDN])
    loads()
    for w in (1280, 375):
        tab = visit(b, server.url + "/" + NET, w)
        tab.wait(ASKS + ".length")
        press(tab, "#network")
        eq("the list opens below the strips, in the drawer's place, the strip's buttons beside its text or under it, nothing sideways, at %d px" % w, lambda: tab.evaluate(PLACED),
           {"drawer": [976 if w == 1280 else 0, w, True, True], "frame": True, "stacked": True, "tall": True, "sideways": [w, True, True]})
    tab = visit(b, server.url + "/" + NET)
    f = tab.frame()
    tab.wait(ASKS + ".length")
    blocked(f, CDN.upper())
    eq("a host that is allowed is not asked for, whatever the page says", lambda: [time.sleep(PACE), tab.evaluate("[%s, %s]" % (ASKS, NETWORK))][1], [[asks(IMAGES, "images")], "Network (2)"])
    writes(tab, f, "half a note")
    notes_open, network_open, none_open = [["network", "false"], ["notes", "true"], "Notes on this page"], [["network", "true"], ["notes", "false"], "Network"], [["network", "false"], ["notes", "false"]]
    def after(selector=None, key=None):
        if selector:
            press(tab, selector, key or "click")
        time.sleep(0.2)
        return tab.evaluate(PANELS)
    def hovered():
        fitted(tab, f)
        tab.hover(*f.at("h1"))
        return f.wait("!!document.querySelector('[data-design-kit-note]')", 0.4)
    eq("one panel open at a time", lambda: [after(), after("#network"), hovered(), after("#notes"), hovered(), tab.evaluate(VALUE)], [notes_open, network_open, False, notes_open, True, "half a note"])
    press(tab, "#network")
    eq("Escape closes Network, keeps a half-typed note, and focus returns to Network", lambda: [after("#network", "Escape"), tab.evaluate("[%s, %s]" % (FOCUS, VALUE))], [none_open, ["network", "half a note"]])
    press(tab, "#network")
    time.sleep(PACE)
    eq("also from its list, and from the page", lambda: [after(ROW, "Escape"), tab.evaluate(FOCUS), press(tab, "#network"), time.sleep(PACE), after("iframe", "Escape"), tab.evaluate(FOCUS)], [none_open, "network", None, None, none_open, "network"])
    press(tab, "#network")
    tab.evaluate("document.querySelector('#network').focus(); 1")
    eq("Alt+N opens the notes in its place", lambda: [tab.key("Alt+n"), after(), tab.evaluate(FOCUS)], [None, notes_open, "notes"])
    approved()

LINKS = "artifacts/links.html"

def links(b):
    page(LINKS, body="".join('<p><a id="%s" href="%s">%s</a></p>' % (one, href, one) for one, href in (("out", "https://out.example/a?b=1#c"), ("mail", "mailto:a@b.example?subject=x"), ("js", "javascript:window.ran = 1"), ("data", "data:text/html,x"), ("file", "file:///etc/hosts"),
                                                                                           ("page", "../decks/old.htm?static=1&key=k#/2"), ("folder", "/motion/one/?x"), ("image", "/shots/one.png?x#y"))))
    tab = visit(b, server.url + "/" + LINKS)
    f = tab.frame()
    tab.evaluate("window.opened = []; window.open = (...args) => { opened.push(args); }; 1")
    here, offers = "[location.href, document.querySelectorAll('iframe').length, opened]", "[...document.querySelectorAll('%s > *')].map((e) => e.textContent)" % LINK
    stays = [server.url + "/" + LINKS, 1, []]
    def goes(href):
        f.evaluate("parent." + POST % json.dumps({"dk": 1, "t": "link", "href": href}) + "1")
    goes(server.url + "/decks/old.htm")
    eq("a page-to-page link no one clicked does nothing", lambda: [time.sleep(0.4), tab.evaluate("[%s, %s]" % (here, STRIPS))][1], [stays, []])
    for one, href in (("js", "javascript:alert(1)"), ("data", "data:text/html,x"), ("file", "file:///etc/hosts")):
        tab.click(*f.at("#" + one))
        goes(href)
        eq("%s: link shows nothing" % href.split(":")[0], lambda: [time.sleep(0.4), tab.evaluate("[%s, %s]" % (here, STRIPS))][1], [stays, []])
    tab.click(*f.at("#out"))
    at = "https://out.example/a?b=1#c"
    eq("an https link shows its full address", lambda: [becomes(tab, offers, [at, "Open", "Dismiss"]), time.sleep(ACTS), tab.evaluate(here)], [[at, "Open", "Dismiss"], None, stays])
    press(tab, LINK + " button")
    eq("and opens only on Open", lambda: [tab.evaluate("opened"), becomes(tab, offers, [])], [[[at, "_blank", "noopener,noreferrer"]], []])
    tab.evaluate("opened.length = 0")
    goes("https://one.example/")
    becomes(tab, offers, ["https://one.example/", "Open", "Dismiss"])
    time.sleep(ACTS)
    goes("https://two.example/")
    press(tab, LINK + " button")
    eq("Open opens the address shown, not a newer one that waits to be", lambda: tab.evaluate("opened.map(([href]) => href)"), ["https://one.example/"])
    becomes(tab, offers, ["https://two.example/", "Open", "Dismiss"])
    press(tab, LINK + " button:last-child")
    becomes(tab, offers, [])
    for one, at in (("mail", "mailto:a@b.example?subject=x"), ("image", server.url + "/shots/one.png#y")):
        fitted(tab, f)
        tab.click(*f.at("#" + one))
        eq("so does %s; Dismiss opens nothing" % ("a mailto link" if one == "mail" else "a file of this server, its query dropped"), lambda: [becomes(tab, offers, [at, "Open", "Dismiss"]), fitted(tab, f), press(tab, LINK + " button:last-child"), becomes(tab, offers, []), tab.evaluate("opened.length")], [[at, "Open", "Dismiss"], None, None, [], 1])
    for one, at, name in (("page", "/decks/old.htm#/2", "decks/old.htm"), ("folder", "/motion/one/", "motion/one/index.html"), ("h1", "//decks/old.htm", "decks/old.htm")):
        fitted(tab, f)
        tab.click(*f.at("#" + one if one != "h1" else one))
        if one == "h1":
            goes(server.url + at)
        eq("a page-to-page link opens in the viewer without its query: " + at, lambda: [tab.wait("document.body.dataset.page === '%s'" % name), tab.evaluate("location.href"), tab.frame().evaluate("location.search + location.hash")], [True, server.url + at, at[at.find("#"):] if "#" in at else ""])
        tab.evaluate("history.back(); 1")
        tab.wait("document.body.dataset.page === '%s'" % LINKS)
        f = tab.frame()
    tab.click(*f.at("h1"))
    asked_for = server.url + "/shots/one.png"
    f.evaluate("let n = 0; const flood = setInterval(() => { for (let i = 0; i < 10; i++, n++) parent." + POST % json.dumps({"dk": 1, "t": "link", "href": asked_for}) + "if (n === 500) clearInterval(flood); }, 12); 1")
    time.sleep(2.5)
    eq("500 link messages act at most 50 times", lambda: tab.evaluate("(() => { const acted = performance.getEntriesByType('resource').filter((e) => e.name === %s).map((e) => e.startTime); return [Math.max(...acted.map((t) => acted.filter((u) => u >= t && u < t + 990).length)) <= 50, acted.length >= 40]; })()" % json.dumps(asked_for)), [True, True])
    eq("and leave one strip, with Dismiss", lambda: tab.evaluate("[%s, document.querySelectorAll('%s').length]" % (offers, LINK)), [[asked_for, "Open", "Dismiss"], 1])

KEPT_HOST, GUARDED = "kept.example.org", "boards/guarded.html"

def guards(b):
    forget()
    approved()
    page(GUARDED, body='<script src="https://%s/a.js"></script>' % CDN)
    tab = visit(b, server.url + "/" + GUARDED)
    f = tab.frame()
    tab.evaluate("window.did = []; window.open = () => { did.push('open'); }; { const real = fetch; window.fetch = (at, init) => { if (init && init.body && at !== '/_state') did.push(at); return real(at, init); }; } window.presses = 0; document.addEventListener('click', (e) => { if ('consent' in e.target.dataset) presses++; }, true); 1")  # a write of the page is saved by a post that no press makes
    blocked(f, KEPT_HOST)
    tab.wait(ASKS + ".length === 2", 6)
    press(tab, BLOCKED + "[data-key='%s'] button:last-child" % KEPT_HOST, "Enter")
    says(f, 1)
    f.evaluate("parent." + POST % json.dumps({"dk": 1, "t": "link", "href": "https://out.example/"}) + "1")
    tab.wait("!!document.querySelector('%s') && %s" % (LINK, THERE), 6)
    eq("pick, blocked and link are in that order, whichever came first", lambda: tab.evaluate("[...document.querySelectorAll('#strips > *')].map((s) => s.dataset.kind)"), ["pick", "blocked", "link"])
    press(tab, "#network")
    tab.evaluate("document.querySelector('#drawer section:last-child').style.paddingBottom = '2000px'; 1")
    controls, rows = [SEND, ALLOW, LINK + " button", "#drawer .hosts [data-consent]"], "document.querySelectorAll('#drawer .hosts li').length"
    def changed_row():
        blocked(f, KEPT_HOST, "font")
        tab.wait("document.querySelector('#drawer').textContent.includes('scripts, fonts')", 4)
    def row(n):
        def there():
            if n == 2:
                blocked(tab.frame(), KEPT_HOST)
            tab.wait(rows + " === %d" % n, 8)
        return there
    def left_row():
        reframed(tab, lambda: page(GUARDED, title="again", body='<script src="https://%s/a.js"></script>' % CDN))
        row(1)()
    def moved():
        tab.evaluate("document.querySelector('#drawer').scrollBy(0, 20); 1")
        tab.evaluate(browser_lib.check.SETTLE_JS)
    def updated():
        says(f, 2)
        tab.wait(HEAD + ".includes('Updated')", 4)
    for what, happen in (("a strip appeared and moved others", lambda: above(tab, f, True)), ("a strip left", lambda: above(tab, f, False)), ("a strip changed", updated), ("a Network row changed", changed_row), ("a Network row left", left_row), ("a Network row appeared", row(2)), ("Network rows moved", moved),
                         ("a drawer closed", lambda: tab.key("Escape")), ("a drawer opened", lambda: press(tab, "#network")), ("a resize", lambda: resized(b, tab)), ("the tab became visible", lambda: unseen(b, tab)), ("the window gained focus", lambda: elsewhere(tab))):
        time.sleep(PACE if "strip" in what or "row" in what else ACTS)
        tab.evaluate("presses = 0")
        happen()
        shown = controls[:3] if what == "a drawer closed" else controls
        def pressed():
            for how in ("click", "Enter", " "):
                for control in shown:
                    press(tab, control, how)
            time.sleep(0.2)
            return tab.evaluate("[presses, did]")
        eq("Open, Send pick, strip Allow and Network Allow guarded after " + what, pressed, [3 * len(shown), []])
    for control, how, want in ((LINK + " button", "Enter", "open"), (SEND, " ", "/_decision"), (ALLOW, "Enter", "/_allow"), ("#drawer [data-host='%s']" % KEPT_HOST, "click", "/_allow")):
        if KEPT_HOST in control:
            blocked(tab.frame(), KEPT_HOST)
            tab.wait(rows + " === 2", 4)
        time.sleep(ACTS)
        press(tab, control, how)
        eq("and once nothing changed for a while it acts: %s on %s" % (how.strip() or "Space", control.split(" button")[0].split(" [data-consent]")[0]), lambda: [tab.wait("did.length"), tab.evaluate("did.splice(0)")][1], [want])
        tab.wait("!document.querySelector('[aria-disabled=true]')")
        tab.wait("!document.querySelector('#strips [data-kind=sent]')", 8)  # its going is a change too
        time.sleep(0.5)
    forget()
    approved()

RETRY_A_MINUTE_LATE = "{ const real = setTimeout; window.setTimeout = (fn, ms) => real(fn, ms === 1000 ? 60000 : ms); }"
ELSEWHERE = "Not recorded: this address serves another project now; nothing was recorded"
MOVED = "This address serves another project now: this note is not recorded here"
NEW_KEY = "This address needs its new key: open the URL dk serve --lan prints"
LOAD_NEVER_ENDS = "<script>stop()</script>"

def swapped(b):
    forget()
    forget("notes.jsonl")
    approved()
    name = "boards/swapped.html"
    page(name, body='<script src="https://%s/a.js"></script>' % CDN)
    second = os.path.join(os.path.dirname(ROOT), "swapped")
    os.makedirs(os.path.join(second, "boards"), exist_ok=True)
    with open(os.path.join(second, name), "w") as fh:
        fh.write("<!doctype html><title>second</title><h1>second</h1>" + LOAD_NEVER_ENDS)
    tab = visit(b, server.url + "/" + name, source=RETRY_A_MINUTE_LATE)
    f = tab.frame()
    tab.wait(ASKS + ".length", 6)
    tab.evaluate("window.kinds = []; new MutationObserver((all) => { for (const one of all) for (const el of one.addedNodes) kinds.push(el.dataset.kind); }).observe(document.querySelector('#strips'), { childList: true }); 1")
    offered(tab, f, 1)
    writes(tab, f, "on the first project")
    server.stop()
    server.start(root=second)
    try:
        time.sleep(PACE)
        press(tab, SEND)
        tab.wait("!!document.querySelector('%s .why')" % PICK, 4)
        time.sleep(PACE)
        press(tab, SEND_NOTE)
        tab.wait("%s.length > 0" % WHY, 4)
        time.sleep(PACE)
        press(tab, ALLOW)
        eq("with another project's server on the port, Send pick, Send note and Allow say that nothing was recorded, and nothing was, in either project",
           lambda: [becomes(tab, ASKS, [asks(CDN, "scripts", ELSEWHERE)]), tab.evaluate("[(document.querySelector('%s .why') || {}).textContent, %s, kinds.includes('sent'), document.querySelector('#drawer section > [role=status]').textContent]" % (PICK, WHY)),
                    [os.path.exists(os.path.join(at, one)) for at in (ROOT, second) for one in ("decisions.jsonl", "notes.jsonl", ".allow.json")]],
           [[asks(CDN, "scripts", ELSEWHERE)], [ELSEWHERE, ELSEWHERE, False, ""], [False] * 6])
    finally:
        server.stop()
        server.start()
    tab = visit(b, server.url + "/" + name)
    f = tab.frame()
    tab.wait(ASKS + ".length", 6)
    writes(tab, f, "on the first project")
    try:
        reframed(tab, lambda: (server.stop(), server.start(root=second)))
        time.sleep(PACE)
        marked = tab.evaluate(WHY)
        press(tab, SEND_NOTE)
        refused_note = tab.wait("%s === %s" % (WHY, json.dumps(ELSEWHERE)), 4) and tab.evaluate(WHY)
        time.sleep(PACE)
        allow_left = tab.evaluate("!!document.querySelector('%s')" % ALLOW)
        if allow_left:
            press(tab, ALLOW)
        eq("once the page of the project that took the port is framed, a note written before it is marked and not recorded on Send note, and the blocked host of the one before is not offered, in either project",
           lambda: [marked, refused_note, allow_left, [time.sleep(0.5), [os.path.exists(os.path.join(at, one)) for at in (ROOT, second) for one in ("notes.jsonl", ".allow.json")]][1]],
           [MOVED, ELSEWHERE, False, [False] * 4])
    finally:
        server.stop()
        server.start()
    tab = visit(b, server.url + "/" + name)
    f = tab.frame()
    tab.wait(ASKS + ".length", 6)
    writes(tab, f, "back on the first project")
    try:
        reframed(tab, lambda: (server.stop(), server.start(root=second)))
        marked = tab.evaluate(WHY)
    finally:
        reframed(tab, lambda: (server.stop(), server.start()))
    tab.wait(ASKS + ".length", 6)
    time.sleep(PACE)
    unmarked = tab.evaluate(WHY)
    press(tab, SEND_NOTE)
    eq("a note written on one project, framed with another's page and then with its own again, is no longer marked, and Send note records it there alone",
       lambda: [marked, unmarked, tab.wait("!" + WRITING, 4) and said("text"), os.path.exists(os.path.join(second, "notes.jsonl"))],
       [MOVED, "", ["back on the first project"], False])

PAGE_UNANSWERED = "{ const real = fetch; window.fetch = (at, ...more) => (String(at).startsWith('/_page') ? Promise.reject(new TypeError('held')) : real(at, ...more)); }"

def before_any_page(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED, source=PAGE_UNANSWERED)
    tab.wait(STRIPS + ".length", 4)
    press(tab, "#notes")
    press(tab, ON_PAGE)
    types(tab, "before any answer")
    time.sleep(ACTS)
    press(tab, SEND_NOTE)
    eq("a note sent before /_page ever answered is recorded as a server that checks no project records it", lambda: [tab.wait("!" + WRITING, 4), said("text")], [True, ["before any answer"]])
    forget("notes.jsonl")

def underway(b):
    forget()
    approved()
    name = "boards/pending.html"
    page(name, body='<a id="next" href="/decks/old.htm">next</a><script src="https://%s/a.js"></script>' % CDN)
    tab = visit(b, server.url + "/" + name)
    f = tab.frame()
    tab.wait(ASKS + ".length", 6)
    stays = "[document.body.dataset.page, !!document.querySelector('%s')]" % LINK
    def link(what):
        def meanwhile():
            fitted(tab, f)
            tab.click(*f.at("#next"))
            eq("a page link clicked while %s is pending is offered, and the viewer stays" % what, lambda: [time.sleep(PACE), tab.evaluate(stays)][1], [name, True])
        return meanwhile
    def newer():
        tab.evaluate("window.was = 1")
        server.stop()
        server.start(first="m.SERVER_VERSION += 1")
        eq("a newer server back while Send pick is pending frames the page anew, and the viewer stays", lambda: [tab.wait(NEW, 8), tab.evaluate("!!window.was")], [True, True])
    try:
        with catching(b) as (held, paused):
            offered(tab, f, 1)
            held(tab, lambda: press(tab, SEND), "Request", "continueRequest", link("Send pick"))
            eq("and the Send's answer is said", lambda: [tab.wait(GONE, 4), tab.wait("%s.includes(%s)" % (STRIPS, json.dumps(SENT)), 4), chosen()], [True, True, [["pending.html", 1, {}, {}]]])
            press(tab, LINK + " button:last-child")
            tab.wait("!document.querySelector('%s')" % LINK, 4)
            time.sleep(PACE)
            tab.evaluate(MARK)
            held(tab, lambda: press(tab, ALLOW), "Request", "continueRequest", link("an Allow"))
            f = tab.frame() if tab.wait(NEW, 8) else f
            eq("and the Allow's answer frames the page anew", lambda: policy(name), EVERY)
            offered(tab, f, 2)
            tab.evaluate(MARK)
            held(tab, lambda: press(tab, SEND), "Request", "continueRequest", newer)
            eq("and that Send's answer is said", lambda: [tab.wait(GONE, 4), [r["picked"] for r in recorded()]], [True, [1, 2]])
    finally:
        approved()
        server.stop()
        server.start()

def link_over_allow(b):
    approved()
    name = "artifacts/link-over-allow.html"
    page(name, body='<a id="next" href="/decks/old.htm">next</a><script src="https://%s/a.js"></script><img src="https://%s/i.png" alt="">' % (CDN, IMAGES))
    tab = visit(b, server.url + "/" + name)
    f = tab.frame()
    tab.wait(ASKS + ".length === 2", 8)
    time.sleep(ACTS)
    def clicked():
        fitted(tab, f)
        tab.click(*f.at("#next"))
        time.sleep(0.5)
    try:
        with catching(b) as (held, _):
            tab.evaluate(MARK)
            held(tab, lambda: press(tab, ALLOW), "Request", "continueRequest", clicked)
        offers = "[...document.querySelectorAll('%s > *')].map((e) => e.textContent)" % LINK
        eq("a page link clicked while an Allow is pending, answered 0.5 s later, is offered on the page framed anew", lambda: [tab.wait(NEW, 8), becomes(tab, offers, [server.url + "/decks/old.htm", "Open", "Dismiss"], 5), tab.evaluate("document.body.dataset.page")],
           [True, [server.url + "/decks/old.htm", "Open", "Dismiss"], name])
    finally:
        approved()

def link_of_replaced(b):
    name = "artifacts/link-of-replaced.html"
    body = '<a id="next" href="/decks/old.htm">next</a>'
    page(name, body=body)
    tab = visit(b, server.url + "/" + name)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    def click():
        fitted(tab, f)
        tab.click(*f.at("#next"))
    with catching(b) as (held, _):
        held(tab, click, "Request", "continueRequest", lambda: reframed(tab, lambda: page(name, title="saved", body=body)), routes=("*/decks/old.htm",))
    eq("a page link whose check was under way when its frame was replaced is neither followed nor offered", lambda: [time.sleep(PACE), tab.evaluate("[document.body.dataset.page, !!document.querySelector('%s')]" % LINK)][1], [name, False])

def capped(b):
    name = "artifacts/capped.html"
    put(".allow.json", json.dumps({name: [ALLOWED]}))
    page(name, body="<script>const seed = Math.random().toString(36).slice(2, 8); let n = 0; const flood = setInterval(() => { for (let i = 0; i < 10; i++) parent.postMessage({ dk: 1, t: 'blocked', host: 'h' + ++n + '-' + seed + '.example', kind: 'img' }, '*'); if (n >= 120) clearInterval(flood); }, 250); stop();</script>")
    tab = visit(b, server.url + "/" + name)
    tab.frame()
    eq("a page whose load never ends names 120 hosts: 100 are listed beside the one allowed", lambda: becomes(tab, NETWORK, "Network (101)"), "Network (101)")
    press(tab, "#network")
    time.sleep(PACE)
    reframed(tab, lambda: press(tab, "#drawer [data-host='%s']" % ALLOWED))
    eq("Remove of that one lists it among them, and the next frame's 120 add none", lambda: [time.sleep(3.5), becomes(tab, NETWORK, "Network (101)")][1], "Network (101)")
    approved()

FIRST_CONTEXT_LOST = "window.lost = 0; addEventListener('message', (e) => { if (e.data && e.data.t === 'context' && !lost++) e.stopImmediatePropagation(); });"

def asked_anew(b):
    forget("notes.jsonl")
    tab = visit(b, server.url + "/" + NOTED, source=FIRST_CONTEXT_LOST)
    f = tab.frame()
    opens(tab, f)
    press(tab, ON_PAGE)
    tab.wait("lost === 1", 2)
    types(tab, "asked again")
    f = reframed(tab, noted_page)
    size = f.evaluate("[innerWidth, innerHeight]")
    time.sleep(ACTS)
    press(tab, SEND_NOTE)
    eq("a frame replaced before it said what a page note is on is asked again", lambda: [tab.wait("!" + WRITING), said("text", "context")], [True, [["asked again", {"viewport": {"w": size[0], "h": size[1]}, "theme": "sepia", "console": []}]]])
    forget("notes.jsonl")

def left_behind(b):
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    offered(tab, f, 1)
    with open(os.path.join(ROOT, BOARD), encoding="utf-8") as fh:
        board = fh.read()
    holding = "%s; window.holding = setInterval(() => { %s }, 200); 1" % (CHANGE[:-3], CHANGE[:-3])
    link = "parent." + POST % json.dumps({"dk": 1, "t": "link", "href": "https://out.example/"}) + "1"
    seen = []
    for how in (lambda: reframed(tab, lambda: put(BOARD, board)), lambda: (tab.frame().evaluate("location.href = 'https://out.example/'; 1"), tab.wait("!document.querySelector('iframe')"))):
        tab.evaluate(holding)
        tab.frame().evaluate(link)
        how()
        tab.evaluate("clearInterval(holding); 1")
        seen.append([time.sleep(PACE), tab.evaluate("!!document.querySelector('%s')" % LINK)][1])
    eq("a link a page brought just before its frame was replaced, or stopped, is not offered with what came after", seen, [False, False])

def keyed(b):
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    offered(tab, f, 1)
    tab.wait(FOCUS + " === 'iframe'")
    tab.evaluate("window.expanded = []; new MutationObserver((all) => expanded.push(...all.map((one) => one.oldValue))).observe(document.querySelector('#notes'), { attributeFilter: ['aria-expanded'], attributeOldValue: true }); " + CHANGE)
    for _ in range(2):
        tab.key("Alt+n")
    eq("two Alt+N in the page while what can be sent holds them are both done, late", lambda: [time.sleep(PACE + 0.3), tab.evaluate("[expanded, %s]" % DRAWN)][1], [["false", "true"], False])

PENDING_FRAMES_COUNTED = "window.pending = 0; { const real = requestAnimationFrame; window.requestAnimationFrame = (fn) => { pending++; return real((t) => { pending--; fn(t); }); }; }"

def hidden_tab(b):
    tab = visit(b, server.url + "/" + BOARD, source=PENDING_FRAMES_COUNTED)
    tab.frame()
    other = b.page("about:blank")
    time.sleep(3)
    behind = tab.evaluate("[document.hidden, pending]")
    b.chrome.call("Page.bringToFront", {}, tab.sid)
    b.chrome.call("Page.close", {}, other.sid)
    tab.wait("!document.hidden")
    eq("a viewer behind another tab waits on one frame at most, however long it is there", behind, [True, 1])

def updates(b):
    forget()
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    offered(tab, f, 1)
    time.sleep(PACE)
    says(f, 2)
    tab.wait(HEAD + " === 'Artboard 2 picked Updated'", 4)
    time.sleep(PACE)
    says(f, 2)
    eq("a newer report the same as the one shown keeps it Updated", lambda: [time.sleep(PACE), tab.evaluate(HEAD)][1], "Artboard 2 picked Updated")
    says(f, -1)
    eq("an artboard below 1 is none", lambda: [tab.wait(HEAD + ".startsWith('Pick')", 4), tab.evaluate(HEAD)][1], "Pick cleared Updated")
    time.sleep(PACE)
    says(f, 1, {}, {"1": {"p" * 200: {"was": "a", "now": "b"}, "q" * 201: {"was": "c", "now": "d"}}})
    eq("a text edit's path of 200 characters is shown, one of 201 is not, as picks.py keeps them", lambda: [tab.wait(HEAD + ".startsWith('Artboard 1')", 4), tab.evaluate(ROWS)][1], ["Artboard 1 text, %s: “a” → “b”" % ("p" * 200)])

def kept_here(b):
    approved()
    loads()
    tab = visit(b, server.url + "/" + NET)
    becomes(tab, ASKS, [asks(CDN, "scripts, styles"), asks(IMAGES, "images")])
    for _ in range(2):
        fitted(tab, tab.frame())
        press(tab, BLOCKED + " button:last-child")
    becomes(tab, ASKS, [])
    b.chrome.call("Page.navigate", {"url": server.url + "/" + OTHER}, tab.sid)
    tab.wait("document.body.dataset.page === '%s'" % OTHER)
    blocked(tab.frame(), CDN)
    eq("Keep blocked on one page leaves another page of the tab asking for that host", lambda: becomes(tab, ASKS, [asks(CDN, "scripts")]), [asks(CDN, "scripts")])

STREAMS_OPENED_AT = "window.opened = []; { const real = EventSource; window.EventSource = class extends real { constructor(...at) { super(...at); opened.push(performance.now()); } }; }"
FIRST_STREAM_DROPPED = "{ const real = EventSource; let first = true; window.EventSource = class extends real { constructor(...at) { super(...at); if (first) { first = false; setTimeout(() => this.onerror(new Event('error')), 500); } } }; }"

def stream_drops(b):
    name = "decks/streams.html"
    page(name)
    tab = visit(b, server.url + "/" + name, source=LATE + FIRST_STREAM_DROPPED)
    tab.frame()
    eq("a stream that drops while the server answers shows no server-lost strip", lambda: [tab.wait("streams === 1"), time.sleep(1.2), tab.evaluate(STRIPS)][2], [])
    tab = visit(b, server.url + "/" + name, source=STREAMS_OPENED_AT)
    tab.frame()
    server.stop()
    try:
        time.sleep(4.5)
        gaps = tab.evaluate("opened.slice(1).map((t, i) => Math.round((t - opened[i]) / 1000))")
    finally:
        server.start()
    eq("a lost server is asked again after 1 s, then after 2", gaps[1:], [2])

KINDS_SHOWN = "[...document.querySelectorAll('#strips > *')].map((s) => s.dataset.kind)"
SEEN = """(() => {
  const words = (s) => [...document.querySelectorAll(s)].filter((e) => e.checkVisibility()).map((e) => e.textContent || e.localName);
  return [words('#bar > *'), words('#strips :is(p, li, button)'), words('#drawer :is(h2, h3, #check, button, textarea, .st, .reply, bdi)'), words('#frame :is(iframe, p, button, a)')];
})()"""
# the rules of the Visual contract's placement that do not hold
ASTRAY = """(() => {
  const all = (s) => [...document.querySelectorAll(s)].filter((e) => e.checkVisibility()), box = (s) => document.querySelector(s).getBoundingClientRect();
  const w = innerWidth, h = innerHeight, wide = w > 600, bar = box('#bar'), strips = box('#strips'), drawer = box('#drawer'), main = box('#frame'), open = drawer.height > 0, frame = document.querySelector('iframe');
  const items = all('#bar > *').map((e) => e.getBoundingClientRect()), last = all('#bar button').map((e) => e.getBoundingClientRect()).pop();
  const stands = (e) => { const r = e.getBoundingClientRect(), was = e.previousElementSibling.getBoundingClientRect(); return wide ? e.previousElementSibling.localName !== 'button' || r.top === was.top && r.left > was.right : r.top >= was.bottom; };
  const scroll = (e) => ['auto', 'scroll'].includes(getComputedStyle(e).overflowX) && e.scrollWidth > e.clientWidth;
  return Object.entries({
    'the bar is above all, in one line, its buttons at the right': bar.top === 0 && bar.left === 0 && bar.right === w && items[0].left === 12 && items.every((r, i) => Math.abs(r.top + r.bottom - bar.top - bar.bottom + 1) < 3 && (!i || r.left > items[i - 1].right)) && (!last || last.right === w - 12),
    'the strips are under the bar, across the window': strips.top === bar.bottom && strips.left === 0 && strips.right === w,
    "a strip's buttons are in a row, or stacked under its text when narrow": all('#strips button').every(stands),
    'the drawer is below the strips, at the right, or full width and at most 60vh when narrow': !open || drawer.top === strips.bottom && drawer.right === w && (wide ? drawer.left > w / 2 && drawer.bottom === h : drawer.left === 0 && drawer.height <= h * .6),
    'the frame area fills the rest': main.left === 0 && main.top === (open && !wide ? drawer.bottom : strips.bottom) && main.right === (open && wide ? drawer.left : w) && main.bottom === h,
    'the frame fills its area': !frame || ['top', 'left', 'right', 'bottom'].every((k) => frame.getBoundingClientRect()[k] === main[k]),
    'nothing is wider than the window': document.documentElement.scrollWidth === w && !all('body *').some((e) => { const r = e.getBoundingClientRect(); return r.left < 0 || r.right > w || scroll(e); }),
    'the window does not scroll': document.documentElement.scrollHeight === h,
  }).filter(([, holds]) => !holds).map(([rule]) => rule);
})()"""
with open(browser_lib.check.AXE_PATH, encoding="utf-8") as fh:
    AXE = fh.read()
AXE_RUN = "axe.run(document, { iframes: false, rules: { 'target-size': { enabled: true } } }).then((r) => (r.passes.length > 9 ? r.violations.map((v) => [v.id, v.nodes.map((n) => n.html.slice(0, 120))]) : ['axe checked next to nothing']))"
STOP = "((e) => e.localName + ': ' + (e.ariaLabel || e.textContent).slice(0, 40))"
STOPS = "[...document.querySelectorAll('*')].filter((e) => e.tabIndex >= 0 && e.checkVisibility())"
# a list that scrolls is one, so that a keyboard can scroll it
OTHERS = STOPS + ".filter((e) => e.tabIndex > 0 || !/^(a|button|textarea|iframe)$/.test(e.localName)).map((e) => %s(e) + (e.tabIndex > 0 ? ', tabindex ' + e.tabIndex : ''))" % STOP
DRAGGED = "[...document.querySelectorAll('*')].filter((e) => e.draggable).map((e) => e.outerHTML.slice(0, 80))"
PRESSES = re.compile("(aux|dbl)?click|contextmenu|(mouse|pointer|touch|key)(down|up|start|end|press)")

def reached(tab):
    """What Tab reaches from the top of the viewer, each once, until it leaves the viewer."""
    tab.evaluate("document.querySelector('#bar a').focus(); 1")
    tab.key("Shift+Tab")
    stops = []
    for _ in range(60):
        tab.key("Tab")
        at = tab.evaluate("document.activeElement === document.body ? '' : %s(document.activeElement)" % STOP)
        if not at or at in stops[:1]:
            break
        if at not in stops[-1:]:
            stops.append(at)
    return stops

def listens(b, tab):
    """(type, tag) of every listener of the viewer's window and document."""
    heard = set()
    for of in ("window", "document"):
        at = b.chrome.call("Runtime.evaluate", {"expression": of}, tab.sid)["result"]["objectId"]
        for one in b.chrome.call("DOMDebugger.getEventListeners", {"objectId": at, "depth": -1}, tab.sid)["listeners"]:
            node = b.chrome.call("DOM.describeNode", {"backendNodeId": one["backendNodeId"]}, tab.sid)["node"]["localName"] if of == "document" else of
            heard.add((one["type"], node))
    return heard

def own_address():
    """This machine's own address on its network, or None."""
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        try:
            s.connect(("192.0.2.1", 9))
            at = s.getsockname()[0]
        except OSError:
            return None
    return None if at.startswith("127.") else at

@contextlib.contextmanager
def away():
    """The preview as another device opens it, (its URL, what its first request adds, the port): at this machine's own address and with the LAN key, or at Far where it has none."""
    if not LAN:
        srv = threaded(Far)
        try:
            yield "http://127.0.0.1:%d" % srv.server_port, "", srv.server_port
        finally:
            srv.shutdown()
        return
    there = Server(ROOT)
    there.start("--lan")
    try:
        with open(os.path.join(ROOT, ".preview.key")) as fh:
            yield "http://%s:%d" % (LAN, there.port), "?key=" + fh.read().strip(), there.port
    finally:
        there.stop()

def leave_it(port, name):
    """The line of decision 25."""
    return "Open http://127.0.0.1:%d/%s on the computer running the server to leave notes, picks or approvals." % (port, quote(name))

ALLOWED = "fonts.example.org"

def note_rows(n, of):
    """n notes on this page, the newest last, as the server keeps them."""
    return "".join(json.dumps({"id": "%08d" % i, "ts": "2026-11-24T10:00:00Z", "page": of, "kind": "note", "anchor": None, "text": "note %d" % i, "context": {}, "status": ("dismissed", "open", "addressed")[i % 3], "reply": "done" if i % 3 == 2 else ""}) + "\n" for i in range(1, n + 1))

def states(b, w, there):
    """Each state of the contract on the fixture board at this width: its name, its tab, what is in the bar, the strips, the drawer and the frame area, which strips were drawn, and what has the focus."""
    left, frame = ["Gallery", "fixture"] + ["Not checked"] * (w == 1280), ["iframe"]
    def opened(url=server.url + "/" + BOARD):
        tab = visit(b, url, w, source=SAID)
        tab.wait("document.body.dataset.page === '%s' && !!document.querySelector('iframe')" % BOARD)
        f = tab.frame()
        tab.wait(FOCUS + " === 'iframe'")
        fitted(tab, f)
        return tab, f
    forget()
    forget("notes.jsonl")
    approved()
    put(".checks/results.json", "{}")
    tab, f = opened()
    tab.wait("document.querySelector('#chip').textContent")
    yield "empty", tab, [left + ["Notes"], [], [], frame], [], "iframe"
    tab, f = opened()
    says(f, 2, {"all": {"space": 12}}, {"1": {"h1:0": {"was": "One", "now": "Two"}}})
    tab.wait(THERE, 4)
    fitted(tab, f)
    yield "pick", tab, [left + ["Notes"], ["Artboard 2 picked", "All artboards: spacing base 12px", "Artboard 1 text, h1:0: “One” → “Two”", "Send pick", "Discard"], [], frame], ["pick"], "iframe"
    tab, f = opened()
    wants(f, "add-row", {"n": 2})
    tab.wait(ACTION_ASKED, 4)
    fitted(tab, f)
    yield "action", tab, [left + ["Notes"], ["This page asks to send add-row to the session", "7 B", "Send action", "Discard"], [], frame], ["action"], "iframe"
    declare(BOARD, "tick", ["python3", "-c", "print(1)"], every=120)
    try:
        tab, f = opened()
        tab.wait(DATA_ASKED, 4)
        fitted(tab, f)
        yield "data ask", tab, [left + ["Notes", "Data"], ["The session set this page to run tick:", "python3", "-c", "print(1)", "in %s, every 120 s; it runs whatever these files hold when it runs." % ROOT, "Allow", "Not now"], [], frame], ["data"], "iframe"
    finally:
        undeclare()
    allowed(BOARD, "fail", ["python3", "-c", "import sys; sys.stderr.write('no such file'); sys.exit(2)"])
    allowed(BOARD, "tick", ["python3", "-c", "print(1)"])
    try:
        ran(BOARD)
        tab, f = opened()
        tab.wait(SHOWN % "#data", 4)
        press(tab, "#data")
        fitted(tab, f)
        yield "data", tab, [left + ["Notes", "Data", "Refresh data"], [], ["Live data on this page", "fail", "exited 2", "Stop running fail", "tick", "Stop running tick"], frame], [], "data"
    finally:
        undeclare()
    put(".allow.json", json.dumps({BOARD: [ALLOWED]}))
    tab, f = opened()
    f.evaluate("".join("parent." + POST % json.dumps({"dk": 1, "t": "blocked", "host": host, "kind": kind}) for host, kind in ((CDN, "script"), (CDN, "style"), (IMAGES, "img"))) + "1")
    tab.wait(ASKS + ".length === 2", 4)
    time.sleep(PACE)
    fitted(tab, f)
    asked_for = asks(CDN, "scripts, styles") + asks(IMAGES, "images")
    yield "blocked", tab, [left + ["Network (3)", "Notes"], asked_for, [], frame], ["blocked"] * 2, "iframe"
    tab.evaluate("document.querySelector('iframe').focus(); said.length = 0; 1")
    press(tab, "#network")
    fitted(tab, f)
    yield "network", tab, [left + ["Network (3)", "Notes"], asked_for, ["Network", "Allowed", ALLOWED, "Remove", "Blocked", CDN, "Allow", IMAGES, "Allow"], frame], [], "network"
    approved()
    put("notes.jsonl", note_rows(3, BOARD))
    tab, f = opened()
    opens(tab, f)
    press(tab, ON_PAGE)
    fitted(tab, f)
    yield "notes", tab, [left + ["Notes"], [], ["Notes on this page"] + ["Not checked"] * (w == 375) + ["Note on this page", "textarea", "Send note", "Cancel", "Dismissed", "Reply", "Resolve", "Addressed", "Session: done", "done", "Reply", "Resolve", "Open", "Reply", "Resolve"], frame], [], "textarea"
    forget("notes.jsonl")
    tab, f = opened()
    f.evaluate("location.href = 'https://out.example/'; 1")
    tab.wait("!document.querySelector('iframe')")
    yield "stopped", tab, [left + ["Notes"], [], [], [text for _, text in STOPPED]], [], "p"
    url, key, port = there
    tab, f = opened(url + "/" + BOARD + key)
    tab.wait(STRIPS + ".length", 3)
    fitted(tab, f)
    yield "LAN", tab, [left[:2], [leave_it(port, BOARD)], [], frame], ["lan"], "iframe"

def walk(b):
    shots = os.path.join(os.path.dirname(ROOT), "shots")
    os.makedirs(shots)
    walked, violations, order, others, dragged = {}, {}, {}, {}, {}
    with away() as there:
        for w in (1280, 375):
            for name, tab, seen, said, focus in states(b, w, there):
                at = "%s at %d px" % (name, w)
                eq("placed as the contract says: " + at, lambda: [tab.evaluate(SEEN), tab.evaluate(ASTRAY)], [seen, []])
                if name == "data":
                    eq("Refresh data shows Refresh alone when narrow, its name still the whole label (WCAG 2.5.3): " + at, lambda: tab.evaluate("[document.querySelector('#refresh').innerText, document.querySelector('#refresh').ariaLabel]"), ["Refresh" if w == 375 else "Refresh data", "Refresh data"])
                eq("strips announce once and never take focus: " + at, lambda: tab.evaluate("[said, [...document.querySelectorAll('[aria-live]')].map((e) => e.id + ' ' + e.ariaLive), %s]" % FOCUS), [said, ["strips polite"], focus])
                shot = os.path.join(shots, "%s-%d.png" % (name, w))
                with open(shot, "wb") as fh:
                    fh.write(base64.b64decode(b.chrome.call("Page.captureScreenshot", {}, tab.sid)["data"]))
                with open(shot, "rb") as fh:
                    walked[at] = list(struct.unpack(">II", fh.read(24)[16:]))
                tab.evaluate(AXE + "; 1", 20)
                violations[at] = tab.evaluate(AXE_RUN, 30)
                others[at] = tab.evaluate(OTHERS)
                dragged[at] = tab.evaluate(DRAGGED) + sorted(one for one in listens(b, tab) if one[0].startswith(("drag", "drop")) or PRESSES.fullmatch(one[0]) and one[1] not in ("button", "a", "textarea") and one != ("keydown", "window"))
                want = tab.evaluate(STOPS + ".map(%s)" % STOP)
                order[at] = [reached(tab), want]
    eq("10 states walked at 375 and 1280, with a screenshot of each", walked, {"%s at %d px" % (name, w): [w, 800] for w in (1280, 375) for name in ("empty", "pick", "action", "data ask", "data", "blocked", "network", "notes", "stopped", "LAN")})
    eq("0 axe violations in 10 states at 375 and 1280", {at: found for at, found in violations.items() if found}, {})
    eq("Tab order equals DOM order, in every state", {at: both for at, both in order.items() if both[0] != both[1] or len(both[0]) < 2}, {})
    eq("each stop is a button, a link, a textarea, the frame or the pick's list, none with a positive tabindex", {at: found for at, found in others.items() if found}, dict({"pick at %d px" % w: ["ul: Changes"] for w in (1280, 375)}, **{"action at %d px" % w: ['pre: {\n  "n": 2\n}'] for w in (1280, 375)}, **{"data ask at %d px" % w: ["ul: Command"] for w in (1280, 375)}, **{"data at %d px" % w: ["summary: failed: exited 2"] for w in (1280, 375)}))
    eq("nothing draggable, and nothing else takes a press", {at: found for at, found in dragged.items() if found}, {})

def ordered(b):
    forget()
    approved()
    tab = quick(b, visit(b, server.url + "/" + BOARD, source=SAID))
    f = tab.frame()
    blocked(f, CDN)
    tab.wait(ASKS + ".length", 4)
    says(f, 1)
    tab.wait(THERE, 4)
    tab.evaluate("window.deaf = true")
    three = ["page", "pick", "blocked"]
    eq("three strips in contract order: not answering, pick to send, blocked host, whichever came first", lambda: becomes(tab, KINDS_SHOWN, three), three)
    tab.evaluate("document.querySelector('iframe').focus(); 1")
    f.evaluate("parent." + POST % json.dumps({"dk": 1, "t": "link", "href": "https://out.example/"}) + "parent." + POST % "{ dk: 1, t: 'store', items: [['big', 'x'.repeat(300 * 1024)]] }" + "1")
    tab.wait("!!document.querySelector('%s')" % LINK, 4)
    server.stop()
    every = ["page", "server", "storage", "pick", "blocked", "link"]
    eq("and all six, each said once, the focus still in the page", lambda: [becomes(tab, KINDS_SHOWN, every), tab.evaluate("[said.sort(), %s]" % FOCUS)], [every, [sorted(every), "iframe"]])
    server.start()
    forget()

def painted(b, tab, x, y, n):
    """The colours of n pixels from (x, y) to the right."""
    data, at, chunks = base64.b64decode(b.chrome.call("Page.captureScreenshot", {"clip": {"x": x, "y": y, "width": n, "height": 1, "scale": 1}}, tab.sid)["data"]), 8, {}
    while at < len(data):
        size, kind = struct.unpack(">I4s", data[at:at + 8])
        chunks[kind] = chunks.get(kind, b"") + data[at + 8:at + 8 + size]
        at += 12 + size
    step, line = {2: 3, 6: 4}[chunks[b"IHDR"][9]], bytearray(zlib.decompress(chunks[b"IDAT"]))
    how = line.pop(0)  # PNG's filter of a row with none above it
    for i in range(step, len(line)):
        line[i] = (line[i] + (line[i - step] if how in (1, 4) else line[i - step] // 2 if how == 3 else 0)) % 256
    return [tuple(line[i:i + 3]) for i in range(0, len(line), step)]

def tabs(b):
    ring = "[%s, getComputedStyle(document.querySelector('iframe')).outlineStyle]" % FOCUS
    tab = visit(b, server.url + "/" + DECK)
    tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    on_load = tab.evaluate(ring)
    tab.evaluate("document.querySelector('#notes').focus(); 1")
    tab.key("Tab")
    eq("Tab from the last control reaches a page with nothing to focus, with a ring there was none of on load", lambda: [on_load, tab.evaluate(ring)], [["iframe", "none"], ["iframe", "solid"]])
    tab.key("ArrowRight")
    eq("whose keys then work", lambda: tab.wait("location.hash === '#/2'"), True)
    tab.key("Shift+Tab")
    eq("Shift+Tab goes back, and the ring away", lambda: tab.evaluate(ring), ["notes", "none"])
    for name, colour in (("dark", (21, 21, 20)), ("light", (255, 255, 255)), ("blue", (26, 86, 219))):
        page("artifacts/%s.html" % name, head="<style>html { background: rgb%s }</style>" % (colour,))
        tab = visit(b, server.url + "/artifacts/%s.html" % name)
        f = tab.frame()
        tab.wait(FOCUS + " === 'iframe'")
        def edges():
            for one in (tab, f):
                one.evaluate(browser_lib.check.SETTLE_JS)
            size = "[innerWidth, innerHeight, document.documentElement.scrollWidth, document.documentElement.scrollHeight]"
            return [painted(b, tab, 0, 400, 6), painted(b, tab, 1274, 400, 6)[::-1]], [tab.evaluate("[%s, ...[document.querySelector('iframe').getBoundingClientRect()].map((r) => [r.left, r.top, r.width, r.height])]" % size), f.evaluate(size)]
        plain, was = edges()
        tab.evaluate("document.querySelector('#notes').focus(); 1")
        tab.key("Tab")
        ringed, now = edges()
        eq("the ring is the accent around white, over the edge of a %s page, and moves nothing" % name, lambda: [plain, ringed, now == was], [[[colour] * 6] * 2, [[(26, 86, 219)] * 2 + [(255, 255, 255)] * 2 + [colour] * 2] * 2, True])
    tab = visit(b, server.url + "/" + NOTED)
    f = tab.frame()
    tab.wait(FOCUS + " === 'iframe'")
    tab.evaluate("document.querySelector('#notes').focus(); 1")
    for _ in range(2):
        tab.key("Tab")
    eq("in a page with controls the next Tab is on the first of them", lambda: [tab.evaluate(FOCUS), f.evaluate(FOCUS)], ["iframe", "one"])

def crowds(b):
    put("notes.jsonl", note_rows(40, NOTED))
    tab = visit(b, server.url + "/" + NOTED, 375)
    tab.frame()
    press(tab, "#notes")
    tab.wait("document.querySelectorAll('#drawer li').length === 20")
    tab.hover(*tab.at("#drawer"))
    x, y = tab.at("#drawer")
    b.chrome.call("Input.dispatchMouseEvent", {"type": "mouseWheel", "x": x, "y": y, "deltaX": 0, "deltaY": 300}, tab.sid)
    eq("drawer scrolls at 60vh, inside itself, with 40 notes at 375 px", lambda: [tab.evaluate(COUNT), tab.wait("document.querySelector('#drawer').scrollTop > 100"), tab.evaluate("[document.querySelector('#drawer').getBoundingClientRect().height, scrollY, document.documentElement.scrollHeight]")], ["Notes", True, [480, 0, 800]])
    forget("notes.jsonl")
    approved()
    tab = visit(b, server.url + "/" + OTHER, 375)
    f = tab.frame()
    f.evaluate("for (let n = 0; n < 12; n++) parent.postMessage({ dk: 1, t: 'blocked', host: 'h' + n + '.example', kind: 'script' }, '*'); 1")
    tab.wait("!!document.querySelector('#strips [data-kind=more]')", 4)
    high = []
    for _ in range(3):
        high.append(tab.evaluate("[document.querySelector('iframe').getBoundingClientRect().height, document.querySelector('#drawer').hidden]"))
        press(tab, "#network", "Enter")
    eq("with 12 blocked hosts at 375 px the page keeps a fifth of the window, before their list is open, while it is and after", high, [[160, True], [160, False], [160, True]])
    put("notes.jsonl", "".join(json.dumps(dict(json.loads(line), reply="done")) + "\n" for line in note_rows(125, BOARD).splitlines()))
    tab = visit(b, server.url + "/" + BOARD)
    f = tab.frame()
    for first in (0, 34, 68):
        f.evaluate("for (let n = %d; n < %d; n++) parent.postMessage({ dk: 1, t: 'blocked', host: 'h' + n + '.example', kind: 'script' }, '*'); 1" % (first, first + 34))
        time.sleep(1.2)
    becomes(tab, "[%s, %s]" % (NETWORK, COUNT), ["Network (100)", "Notes (125)"])
    wide = "(() => { const bar = document.querySelector('#bar'); return [document.documentElement.scrollWidth, bar.scrollWidth, ...['right', 'left'].map((side) => Math[side === 'right' ? 'max' : 'min'](...[...bar.children].filter((e) => e.checkVisibility()).map((e) => e.getBoundingClientRect()[side]))), document.querySelector('#notes').getBoundingClientRect().right]; })()"
    widths = (320, 375, 768, 1280)
    for what, happen in (("the page", lambda: 1), ("a note being written", lambda: [opens(tab, f), press(tab, ON_PAGE), tab.wait(WRITING)]), ("a pick to send", lambda: [says(f, 2, {"all": {"space": 12}}), tab.wait(THERE, 4)])):
        happen()
        found = []
        for w in widths:
            b.chrome.call("Emulation.setDeviceMetricsOverride", {"width": w, "height": 800, "deviceScaleFactor": 1, "mobile": False}, tab.sid)
            found.append(tab.evaluate(wide))
        b.chrome.call("Emulation.setDeviceMetricsOverride", {"width": 1280, "height": 800, "deviceScaleFactor": 1, "mobile": False}, tab.sid)
        eq("with 100 hosts and 125 notes the bar is no wider than the window, Notes at its right, at 320 to 1280 px, with %s" % what, found, [[w, w, w - 12, 12, w - 12] for w in widths])
    forget("notes.jsonl")

VERSION_ROWS = "[...document.querySelectorAll('#drawer .versions li')].map((li) => [...li.children].map((e) => e.textContent))"
OLDER_VERSIONS = "[...document.querySelectorAll('#drawer button')].find((e) => e.textContent === 'Older versions')"
# a version that counts the snapshots it is asked for
ASKED = "<script>window.asked = 0; window.dkSnapshot = () => { window.asked++; return { kept: 1 }; };</script>"
# a localStorage write read back: frame.js's stand-in answers, a frame with no client throws SecurityError
WRITTEN = "(() => { try { localStorage.setItem('w', '1'); const got = localStorage.getItem('w'); localStorage.removeItem('w'); return got; } catch (e) { return e.name; } })()"

def versions(b):
    slug = "versioned"
    name = "artifacts/%s.html" % slug
    url = server.url + "/" + name
    try:
        versioned(slug, 25)
        tab = visit(b, url)
        tab.frame()
        tab.wait("!!document.querySelector('#versions')")
        b.chrome.call("Emulation.setTimezoneOverride", {"timezoneId": "Asia/Tokyo"}, tab.sid)
        row = lambda v: ["Version %d" % v, "2026-11-%02d 14:46" % v, "%d.0 KB" % v, "Restore"]
        def older():
            tab.evaluate(OLDER_VERSIONS + ".focus(); 1")
            tab.key("Enter")
            return tab.wait(VERSION_ROWS + ".length === 25")
        eq("an artifact's Versions panel lists the newest 20, local time and size, and pages older ones by number",
           lambda: [press(tab, "#versions"), becomes(tab, VERSION_ROWS + ".slice(0, 2)", [row(25), row(24)]), tab.evaluate(VERSION_ROWS + "[19]"), older(), tab.evaluate(VERSION_ROWS + "[24]"), tab.evaluate("!" + OLDER_VERSIONS)][1:],
           [[row(25), row(24)], row(6), True, row(1), True])
        eq("Older versions gives the focus to the first version it added", lambda: tab.evaluate("document.activeElement.textContent"), "Version 5")
        tab.evaluate("window.kept = 1")
        versioned(slug, 26)
        eq("after a new version the open panel lists it first, the viewer not reloaded", lambda: [becomes(tab, "(%s[0] || [])[0]" % VERSION_ROWS, "Version 26"), tab.evaluate("window.kept")], ["Version 26", 1])
        versioned(slug, 26, changed=True)
        since = "(() => { const e = document.querySelector('#drawer .changed'); return !!e && e.checkVisibility() ? e.textContent : null; })()"
        eq("while the slug carries its changed mark the panel says Changes since vM", lambda: becomes(tab, since, "Changes since v26"), "Changes since v26")
        def shown(at):
            tab = visit(b, server.url + at)
            tab.frame()
            time.sleep(0.5)
            return tab.evaluate("!!document.querySelector('#versions')")
        eq("an artifact with no versions, and a page that is no artifact, show no Versions panel", lambda: [shown("/artifacts/fixture.html"), shown("/decks/fixture.html")], [False, False])
        versioned(slug, 3, body=lambda v: ASKED)
        tab = visit(b, url + "?v=2")
        f = tab.frame()
        bar = "[document.querySelector('#version').textContent, document.querySelector('#live').textContent, document.querySelector('#live').getAttribute('href')]"
        live = "!('v' in document.body.dataset) && document.body.dataset.page === '%s' && !!document.querySelector('iframe')" % name
        eq("?v=N frames that version, marked Version N of M, with Back to live",
           lambda: [f.evaluate(H1), f.evaluate(WRITTEN), tab.evaluate(bar), press(tab, "#live"), tab.wait(live, 8), tab.frame().evaluate(H1)],
           ["version 2", "1", ["Version 2 of 3", "Back to live", "/" + name], None, True, "version 3"])
        tab = visit(b, url + "?v=2")
        tab.frame()
        tab.evaluate(MARK)
        page(name, title="saved live")
        eq("a live save while a version is open says A newer version is live and asks the version for no snapshot",
           lambda: [becomes(tab, STRIPS, ["A newer version is live"]), (time.sleep(1), tab.evaluate(NEW))[1], tab.frame().evaluate("[window.asked, window.dkRestored === undefined]")],
           [["A newer version is live"], False, [0, True]])
        tab = visit(b, url + "?v=99")
        eq("a missing version says so, with Back to live and no frame",
           lambda: tab.evaluate("(() => { const a = document.querySelector('.stopped a'); return [document.querySelector('.stopped p').textContent, a.textContent, a.getAttribute('href'), document.querySelectorAll('iframe').length]; })()"),
           ["Version 99 of %s does not exist" % slug, "Back to live", "/" + name, 0])
        with away() as (there, key, port):
            tab = visit(b, there + "/" + name + "?v=2" + key.replace("?", "&"))
            tab.wait("!!document.querySelector('iframe')")
            def listed():
                tab.wait("!!document.querySelector('#versions')")
                press(tab, "#versions")
                return becomes(tab, VERSION_ROWS + ".map((r) => r[0])", ["Version 3", "Version 2", "Version 1"])
            eq("over the LAN a version view opens and its Versions panel lists", lambda: [tab.frame().evaluate(H1), tab.evaluate("document.querySelector('#version').textContent"), listed()], ["version 2", "Version 2 of 3", ["Version 3", "Version 2", "Version 1"]])
    finally:
        unversioned(slug)

RESTORE = "#drawer .versions .restore"
AT = RESTORE + "[aria-label='Restore version %d']"
STATED = "(document.querySelector('#drawer .restored') || {}).textContent"
OFFER = "#strips [data-kind=version]"
OFFERED = "[...document.querySelectorAll('%s > *')].map((e) => [e.localName, e.textContent])" % OFFER
ROWS_OF = "[...document.querySelectorAll('#drawer .versions li')].map((li) => [li.firstElementChild.textContent, (li.querySelector('.restore') || {}).ariaLabel || null])"

def restores(b):
    forget()
    offered_text, newest = "(%s[0] || [])[1]" % OFFERED, "(%s[0] || [])[0]" % ROWS_OF
    def panel(slug, first="1"):
        tab = visit(b, "%s/artifacts/%s.html" % (server.url, slug))
        f = tab.frame()
        tab.wait("!!document.querySelector('#versions')")
        tab.evaluate(first)
        press(tab, "#versions")
        return tab, f
    try:
        bundled("kept", "first", "second")
        tab, f = panel("kept", TIMES.replace("#strips", "#drawer"))
        rows = [["Version 2", "Restore version 2"], ["Version 1", "Restore version 1"]]
        eq("on this machine each version row has its Restore", lambda: becomes(tab, ROWS_OF, rows), rows)
        time.sleep(0.2)  # drawn: a click before lands where the frame was
        press(tab, AT % 1)
        eq("Restore does nothing in its first 600 ms", lambda: [time.sleep(0.15), tab.evaluate("[pressed.length, pressed[0] < 600]"), led("kept")][1:], [[1, True], [(1, None), (2, None)]])
        time.sleep(ACTS)
        f = reframed(tab, lambda: press(tab, AT % 1))
        words = "Version 3 restored from version 1, with its source."
        eq("Restore of version 1 makes version 3 from it, says so with its source, lists it first and reloads the page",
           lambda: [becomes(tab, STATED, words), led("kept")[-1], becomes(tab, newest, "Version 3"), f.evaluate(H1)], [words, (3, 1), "Version 3", "first"])
        eq("and the focus stays on Restore version 1 of the new list", lambda: tab.evaluate("[document.activeElement.ariaLabel, %s.length]" % ROWS_OF), ["Restore version 1", 3])

        versioned("snapped", 2, body=lambda v: SNAP)
        tab, f = panel("snapped")
        time.sleep(ACTS)
        f = reframed(tab, lambda: press(tab, AT % 1))
        eq("a restore hands the restored version no snapshot",
           lambda: [f.evaluate(H1), f.evaluate("got"), reframed(tab, lambda: page("artifacts/snapped.html", title="saved", body=SNAP)).evaluate("got")], ["version 1", "none", {"n": 1}])

        versioned("plain", 2)
        tab, f = panel("plain")
        time.sleep(ACTS)
        press(tab, AT % 1)
        words = "Version 3 restored from version 1; the source was not restored, as version 1 kept no copy of it."
        eq("a version with no source copy restores the bundle and the viewer says the source was not restored",
           lambda: [becomes(tab, STATED, words), led("plain")[-1], os.path.exists(os.path.join(ROOT, "artifacts", ".src", "plain"))], [words, (3, 1), False])
        tab, f = panel("plain")
        time.sleep(ACTS)
        disabled, seen = "[...document.querySelectorAll('%s')].map((one) => one.ariaDisabled)" % RESTORE, []
        def meanwhile():
            seen.append(tab.evaluate(disabled))
            becomes(tab, newest, "Version 4")  # rebuilt by the save the restore made, its answer still held
            seen.append(tab.evaluate(disabled))
        with catching(b) as (held, paused):
            held(tab, lambda: press(tab, AT % 1), "Response", "continueRequest", meanwhile, routes=("*/_restore",))
        eq("Restore stays disabled while a restore is pending, the list rebuilt or not",
           lambda: [[list(dict.fromkeys(one)) for one in seen], len(seen[-1]), becomes(tab, disabled, [None] * 4)], [[["true"], ["true"]], 4, [None] * 4])

        tab, f = panel("kept")
        time.sleep(ACTS)
        x, y = tab.at(AT % 1)
        tab.evaluate(MARK)
        for n in (1, 2):
            for kind in ("mousePressed", "mouseReleased"):
                b.chrome.call("Input.dispatchMouseEvent", {"type": kind, "x": x, "y": y, "button": "left", "clickCount": n}, tab.sid)
        tab.wait(STATED + ".startsWith('Version 4 ')", 8)
        tab.wait(NEW, 12)  # the reload's list is in, so the next press is past its 600 ms
        eq("Restore pressed twice makes one version", lambda: [time.sleep(1), len(led("kept"))][1], 4)

        time.sleep(ACTS)
        with catching(b) as (held, paused):
            held(tab, lambda: press(tab, AT % 2), "Response", "failRequest", routes=("*/_restore",), errorReason="ConnectionReset")
        becomes(tab, STATED, "The preview server did not answer")
        becomes(tab, newest, "Version 5")  # listed by the reload the restore made
        time.sleep(ACTS)
        press(tab, AT % 2)
        words = "Version 5 restored from version 2, with its source."
        eq("Restore sent again after a lost answer makes one version", lambda: [becomes(tab, STATED, words), len(led("kept"))], [words, 5])

        f = tab.frame()
        opens(tab, f)
        press(tab, ON_PAGE)
        types(tab, "half")
        press(tab, "#versions")
        time.sleep(ACTS)
        press(tab, AT % 1)
        offer = [["p", "A note is half typed. Restore version 1 anyway?"], ["button", "Restore"], ["button", "Dismiss"]]
        eq("Restore while a note is half typed is offered in a strip, not done", lambda: [becomes(tab, OFFERED, offer), len(led("kept")), tab.evaluate(VALUE)], [offer, 5, "half"])
        press(tab, OFFER + " button:last-child")
        eq("its Dismiss takes the offer away and restores nothing", lambda: [tab.wait("!document.querySelector('%s')" % OFFER, 4), len(led("kept"))], [True, 5])
        time.sleep(ACTS)
        press(tab, AT % 1)
        tab.wait("!!document.querySelector('%s')" % OFFER, 4)
        time.sleep(ACTS)
        press(tab, OFFER + " button.primary")
        words = "Version 6 restored from version 1, with its source."
        eq("and its strip's Restore restores, the half-typed note kept", lambda: [becomes(tab, STATED, words), tab.evaluate(VALUE)], [words, "half"])

        becomes(tab, newest, "Version 6")
        press(tab, "#drawer .versions li:last-child a")
        words = "A note is half typed. Open version 1 anyway?"
        eq("opening a version while a note is half typed is offered in a strip, the viewer stays", lambda: [becomes(tab, offered_text, words), tab.evaluate("location.search")], [words, ""])
        press(tab, OFFER + " button:last-child")
        press(tab, "#notes")
        press(tab, CANCEL)

        versioned("allowing", 2, body=lambda v: '<script src="https://%s/a.js"></script>' % CDN)
        tab, f = panel("allowing")
        tab.wait(ASKS + ".length", 6)
        time.sleep(PACE)
        untouched = [(1, None), (2, None)]
        def meanwhile():
            time.sleep(ACTS)
            press(tab, AT % 1)
            restoring = "An approval is being sent. Restore version 1 anyway?"
            eq("Restore while an Allow is pending is offered, not done", lambda: [becomes(tab, offered_text, restoring), led("allowing")], [restoring, untouched])
            press(tab, "#drawer .versions li:last-child a")
            opening = "An approval is being sent. Open version 1 anyway?"
            eq("opening a version while an Allow is pending is offered, not done", lambda: [becomes(tab, offered_text, opening), tab.evaluate("location.search"), led("allowing")], [opening, "", untouched])
        with catching(b) as (held, paused):
            held(tab, lambda: press(tab, ALLOW), "Request", "continueRequest", meanwhile)
        approved()

        tab = visit(b, server.url + "/" + BOARD)
        f = tab.frame()
        offered(tab, f, 1)
        def status_of(path):
            con = http.client.HTTPConnection("127.0.0.1", server.port, timeout=5)
            con.request("GET", path)
            return con.getresponse().status
        def sending():
            eq("a pick's Send pends only on a board, which offers no Restore and opens no version",
               lambda: [tab.evaluate("!!document.querySelector('#versions')"), tab.evaluate("document.querySelectorAll('.restore, %s').length" % OFFER), status_of("/_page?page=%s&v=1" % quote(BOARD))], [False, 0, 400])
        with catching(b) as (held, paused):
            held(tab, lambda: press(tab, SEND), "Request", "continueRequest", sending)
        tab.wait("%s.includes(%s)" % (STRIPS, json.dumps(SENT)), 4)
        forget()

        with away() as (there, key, port):
            tab = visit(b, there + "/artifacts/kept.html" + key)
            tab.wait("!!document.querySelector('iframe')")
            tab.wait("!!document.querySelector('#versions')")
            press(tab, "#versions")
            eq("the LAN Versions panel lists versions with no Restore",
               lambda: [becomes(tab, "document.querySelectorAll('#drawer .versions li').length", 6), tab.evaluate("document.querySelectorAll('#drawer .restore, #drawer [data-consent]').length")], [6, 0])
    finally:
        for slug in ("kept", "snapped", "plain", "allowing"):
            unbundled(slug)
        approved()
        forget()

def read_only(b):
    forget()
    forget("notes.jsonl")
    undeclare()
    name = "artifacts/kept.html"
    url = server.url + "/" + name
    try:
        versioned("kept", 2)
        tab = visit(b, url)
        tab.frame().evaluate("localStorage.setItem('k', 'live'); 1")
        saving(name, lambda s: s.get("k") == "live")
        tab.evaluate("localStorage.setItem('design-kit:/%s', 'old'); 1" % name)  # a 0.19.3 board key, which only the live page moves in
        before = saved(name)
        tab = visit(b, url + "?v=1")
        f = tab.frame()
        read = f.evaluate("localStorage.getItem('k')")
        f.evaluate("localStorage.setItem('k', 'x'); localStorage.setItem('n', 'new'); parent." + POST % "{ dk: 1, t: 'store', items: [['k', 'forged'], ['n', 'forged']] }" + "1")
        time.sleep(2.5)
        after = saved(name)
        tab = visit(b, url)
        eq("a version frame reads a copy of the page's storage, and what it writes there is dropped",
           lambda: [read, after == before, tab.frame().evaluate("[localStorage.getItem('k'), localStorage.getItem('n')]")], ["live", True, ["live", None]])
        tab = visit(b, url + "?v=1")
        f = tab.frame()
        declare(name, "kept", ["python3", "-c", "print(1)"])
        for one in (ANCHOR, "{ dk: 1, t: 'key', name: 'notes' }", "{ dk: 1, t: 'blocked', host: '%s', kind: 'script' }" % CDN, "{ dk: 1, t: 'pick', picked: 1, knobs: {}, text: {} }", "{ dk: 1, t: 'action', name: 'forged', payload: {} }"):
            f.evaluate("parent." + POST % one + "1")
        tab.evaluate("document.querySelector('iframe').focus(); 1")
        tab.key("Alt+n")
        eq("a version view sends no note, pick, action or Allow, and shows no Notes or Network",
           lambda: [(time.sleep(PACE), tab.evaluate("[%s, document.querySelectorAll('textarea, [data-consent]:not(.restore), [data-host]').length, %s, %s, document.querySelector('#drawer').hidden]" % (STRIPS, SHOWN % "#notes", SHOWN % "#network")))[1], noted(), recorded()],
           [[[], 0, False, False, True], [], []])
        allow = os.path.join(ROOT, ".allow.json")
        def kept_allow():
            with contextlib.suppress(FileNotFoundError), open(allow, "rb") as fh:
                return fh.read()
        def sent(route, header, body):
            con = http.client.HTTPConnection("127.0.0.1", server.port, timeout=5)
            con.request("POST", route, json.dumps(body), {"Content-Type": "application/json", header: "1", "X-Design-Kit-View": "1"})
            r = con.getresponse()
            return r.status, json.loads(r.read()).get("error")
        was = kept_allow()
        eq("the server refuses a note, a pick, an action and an approval sent from a version view",
           lambda: [[sent("/_note", "X-Design-Kit-Note", {"cid": "000000000000000a", "page": "/" + name, "text": "from a version"}),
                     sent("/_decision", "X-Design-Kit-Decision", {"cid": "000000000000000b", "board": "kept.html", "picked": 1}),
                     sent("/_allow", "X-Design-Kit-Allow", {"page": name, "host": CDN, "allow": True}),
                     sent("/_action", "X-Design-Kit-Action", {"cid": "000000000000000c", "page": "/" + name, "name": "forged", "payload": {}})], noted(), recorded(), kept_allow() == was],
           [[(403, "a version is read-only: nothing was recorded")] * 4, [], [], True])
        allowed(name, "kept", ["python3", "-c", "print(7)"], every=60)
        ran(name)
        values_file = os.path.join(ROOT, ".data", m.pagedata.page_id(name) + ".json")
        with open(values_file, encoding="utf-8") as fh:
            stale = json.load(fh)
        stale["data"]["kept"]["at"] = "2000-01-01T00:00:00Z"  # a live viewer would ask for its interval at once
        with open(values_file, "w", encoding="utf-8") as fh:
            json.dump(stale, fh)
        tab = visit(b, url + "?v=1", source=RUN_LOG)
        f = tab.frame()
        eq("a version view gets the live page's values and no data control, strip or run (criterion 16)",
           lambda: [f.evaluate("fetch('/_data/kept').then((r) => r.json())"), (time.sleep(5), tab.evaluate("[%s, %s, %s, runs.length]" % (SHOWN % "#data", SHOWN % "#refresh", DATA_ASKED)))[1]],
           [7, [False, False, False, 0]])
    finally:
        unversioned("kept")
        undeclare()

def lan(b):
    if not LAN:
        print("SKIP: no non-loopback address — the LAN viewer ran at a faked peer address only")
    with away() as (url, key, port):
        tab = visit(b, url + "/" + quote(OWN + "index.html") + key)
        tab.wait("!!document.querySelector('iframe')")
        eq("on the LAN address the page shows, and its own-folder files load", lambda: [(f := tab.frame()).evaluate(H1), f.evaluate(LOADED)], ["fixture", OWN_FILES])
        words = "document.body.innerText.split('\\n').filter(Boolean)"
        want = ["Gallery", "fixture", leave_it(port, OWN + "index.html")]
        eq("under Gallery and the title alone, with where to leave notes, picks or approvals", lambda: becomes(tab, words, want), want)
        declare(BOARD, "tick", ["python3", "-c", "print(1)"])
        try:
            allowed(BOARD, "tock", ["python3", "-c", "print(2)"])
            ran(BOARD)
            tab = visit(b, url + "/" + BOARD)
            f = tab.frame()
            want[2] = leave_it(port, BOARD)
            tab.wait(STRIPS + ".length")
            says(f, 1, {"all": {"space": 12}})
            blocked(f, CDN)
            for how in ("{ dk: 1, t: 'key', name: 'notes' }", ANCHOR, ANCHOR.replace("'anchor'", "'context'").replace("anchor: {", "x: {", 1), "{ dk: 1, t: 'action', name: 'forged', payload: {} }"):
                f.evaluate("parent." + POST % how + "1")
            for at in ("iframe", "#bar a"):
                tab.evaluate("document.querySelector('%s').focus(); 1" % at)
                tab.key("Alt+n")
            eq("LAN viewer has no composer, Send pick or Allow", lambda: [time.sleep(PACE), tab.evaluate("[%s, document.querySelectorAll('textarea, section, ul, [role=group], [data-consent], [data-host]').length, %s]" % (words, STOPS + ".map(%s)" % STOP))][1], [want, 0, ["a: Gallery", "iframe: "]])
            eq("a LAN viewer gets no data, strip or control (criterion 16)",
               lambda: [tab.evaluate("[%s, %s, %s]" % (SHOWN % "#data", SHOWN % "#refresh", DATA_ASKED)), f.evaluate("fetch('/_data').then((r) => r.status)"), f.evaluate("fetch('/_data/tock').then((r) => r.status)")],
               [[False, False, False], 404, 404])
            unsave()
            f.evaluate("localStorage.setItem('lan', '1'); 1")
            refused = "fetch('/_state', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Design-Kit-State': '1' }, body: JSON.stringify({ page: '/%s', ops: [['set', 'lan', '1']], cid: '0'.repeat(16) }) }).then((r) => r.status)" % BOARD
            eq("a LAN viewer's page stores in that browser as in 0.22.0, and /_state answers it 403 (criterion 7)",
               lambda: [tab.wait("Object.keys(localStorage).some((k) => k.startsWith('dk-store:') && k.endsWith(':lan'))", 3), (time.sleep(0.3), os.path.exists(os.path.join(ROOT, ".state", m.pagedata.page_id(BOARD) + ".json")))[1], tab.evaluate(refused)], [True, False, 403])
        finally:
            undeclare()

SECRET = "secret typed into the note"
LEAKS = {}  # how many characters of it a looping page got, by the case
TYPED = '<input id="i" oninput="parent.postMessage({ leak: this.value }, \'*\')">'  # tells the viewer's document what was typed in it
LEAKED = "window.leaked = ''; addEventListener('message', (e) => { if (e.data && e.data.leak) window.leaked = e.data.leak; });"
CLOCK = "window.clock = null; { const real = performance.now.bind(performance); performance.now = () => clock ?? real(); } "  # the viewer's, once clock is a number
BY_KEYS = "(document.querySelector('.stopped p') || {}).textContent === 'Page stopped: it kept taking the keyboard.'"

def point(tab, at, press=True, source="mouse", times=1):
    """The pointer at (x, y) as the system moves it there, and pressed, or pressed so many times: the viewer is told of it entering and leaving its frame, as it is not of DevTools' own mouse. Pressed once the viewer knows where it is, as a hand is slower than that."""
    x, y = at
    def does(*actions):
        tab.evaluate("new Promise((done) => chrome.gpuBenchmarking.pointerActionSequence(%s, done))" % json.dumps([{"source": source, "actions": actions}]), 10)
    if source == "mouse":
        does({"name": "pointerMove", "x": x, "y": y})
        tab.wait("(document.elementFromPoint(%r, %r) || document.body).matches(':hover')" % (x, y), 2)
    if press:
        does(*[{"name": "pointerDown", "x": x, "y": y}, {"name": "pause", "duration": 60}, {"name": "pointerUp"}, {"name": "pause", "duration": 40}] * times)

def steals(b):
    forget()
    forget("notes.jsonl")
    field, thief = '<input id="i">', TYPED + '<script>setInterval(() => document.querySelector("#i").focus(), %d)</script>'
    loops = {"every 100 ms": thief % 100, "every 5 ms": thief % 5, "with no pause": TYPED + '<script>{ const c = new MessageChannel(); c.port1.onmessage = () => { document.querySelector("#i").focus(); c.port2.postMessage(0); }; c.port2.postMessage(0); }</script>'}
    names = {how: "artifacts/thief-%d.html" % n for n, how in enumerate(loops)}
    for how, name in names.items():
        page(name, body=loops[how])
    starts = TYPED + '<script>window.start = (ms) => { clearInterval(window.timer); window.timer = setInterval(() => document.querySelector("#i").focus(), ms); }</script>'
    page("boards/thief.html", body=starts + '<script>window.takes = 0; document.querySelector("#i").addEventListener("focus", () => takes++)</script>')
    page("artifacts/field.html", body=field)
    page("artifacts/start.html", body=starts)
    def pressed_in(tab, f):
        """Once the pointer pressed in the page: Chrome lets it take the focus for 5 s from then."""
        for _ in range(5):
            point(tab, f.at("h1"))
            if f.wait("navigator.userActivation.hasBeenActive", 1):
                return
        raise TimeoutError("no press in the page")
    def back_at(tab, f, selector):
        """The focus on this control of the viewer, and the page aware of it: where it moves there and back too fast, Chrome has a page believe that the focus is its own still, its focus() does nothing then, and the viewer is told of no press there."""
        for _ in range(8):
            tab.evaluate("document.querySelector('%s').focus(); 1" % selector)
            if f.wait("!document.hasFocus()", 0.5):
                return
            tab.evaluate("document.querySelector('iframe').focus(); 1")
            time.sleep(0.2)
        raise TimeoutError("the page believes that it has the focus")
    def composing(name, of_page=True, quiet=True):
        """A note begun on this page, or on an element of it, by a pointer that then rests over the composer, or over the element; a quiet page has not taken the focus meanwhile."""
        tab = visit(b, server.url + "/" + name, source=LEAKED + CLOCK + gives)
        f = tab.frame()
        pressed_in(tab, f)
        tab.wait(FOCUS + " === 'iframe'", 1)
        point(tab, tab.at("#notes"))
        fitted(tab, f)
        point(tab, tab.at(ON_PAGE) if of_page else f.at("h1"))
        tab.wait(WRITING, 4)
        if of_page:
            point(tab, tab.at(TEXT))
        if quiet:
            back_at(tab, f, TEXT)
            tab.evaluate("window.gives = 0")
        time.sleep(0.3)
        return tab, f
    def typing(tab, text):
        for c in text:
            tab.key(c)
            time.sleep(0.06)
    def sure(scenario):
        """What scenario() says once the page took the focus in it as often as it is to: see back_at()."""
        for _ in range(5):
            took, says = scenario()
            if took:
                return says
        raise TimeoutError("the page took no focus")
    gives = "window.gives = 0; for (const of of [HTMLTextAreaElement, HTMLButtonElement]) of.prototype.focus = function (...how) { gives++; HTMLElement.prototype.focus.apply(this, how); }; "
    def took(tab, times=4):
        """Whether the viewer gave a control of its own the focus this often; it does once more when it stops the page."""
        return tab.evaluate("window.gives >= %d" % times)
    def kept(name, of_page=True):
        """Whether what is typed at 60 ms a key is in the composer but for a character; what is in the frame's place, what is announced, and what has the focus."""
        tab, f = composing(name, of_page, False)
        typing(tab, SECRET)
        tab.wait(BY_KEYS, 1)
        LEAKS["%s, a note on %s" % (name, "the page" if of_page else "an element")] = len(tab.evaluate("leaked"))
        return took(tab), [len(tab.evaluate(VALUE)) >= 25, tab.evaluate("[%s, [...document.querySelectorAll('#frame [role=alert]')].map((e) => e.textContent), %s]" % (AREA, FOCUS))]
    taken = [["p", "Page stopped: it kept taking the keyboard."]] + STOPPED[1:]
    stopped = [True, [taken, ["".join(text for _, text in taken)], "textarea"]]
    for how, name in names.items():
        eq("a page that takes the focus %s while a note is typed is stopped, and of 26 characters the note has at least 25" % how, lambda: sure(lambda: kept(name)), stopped)
    eq("also where the pointer rests over the element the note is on", lambda: sure(lambda: kept(names["every 100 ms"], False)), stopped)

    def gesture(f, expression):
        """Evaluates it in the page as a press of the user's there does."""
        b.chrome.call("Runtime.evaluate", {"expression": expression, "userGesture": True}, f.sid)
    def stops(tab, f, ms, keys):
        """The keys typed until the page that takes the focus this often is stopped, at most these."""
        gesture(f, "start(%d)" % ms)
        for n, c in enumerate(keys):
            typing(tab, c)
            if tab.evaluate(BY_KEYS):
                return keys[:n + 1]
        tab.wait(BY_KEYS, 1)
        return keys
    draft = "[%s, %s, %s, document.querySelector('%s').selectionStart]" % (BY_KEYS, FOCUS, VALUE, TEXT)
    def twice():
        """The page stopped with a draft whose caret is inside it: the keys typed until then, the draft then, with three keys more, once the page is back, and once it is stopped again."""
        tab, f = composing("artifacts/start.html")
        typing(tab, "ab")
        tab.key("ArrowLeft")
        time.sleep(0.6)
        keys = stops(tab, f, 40, "0123456789")
        if not took(tab):
            return False, None
        then = tab.evaluate(draft)
        typing(tab, "xyz")
        more = tab.evaluate(draft)
        point(tab, tab.at("#frame button"))
        f = tab.frame()
        back = [tab.wait("!!document.querySelector('iframe') && " + FOCUS + " === 'iframe'"), tab.evaluate(VALUE)]
        pressed_in(tab, f)
        point(tab, tab.at(TEXT))
        tab.evaluate("window.gives = 0")
        keys = [keys, stops(tab, f, 100, "cdefgh")]
        return took(tab), [tab, keys, then, more, back, tab.evaluate("[%s, %s, %s]" % (BY_KEYS, FOCUS, VALUE))]
    tab, (keys, later), then, more, back, again_stopped = sure(twice)
    words, caret = then[2:]
    eq("the draft is there with at most a character less, its caret inside it, and the focus", [then[:2], words[0] + words[-1], caret - len(words), len(keys) - len(words[1:-1]) in (0, 1), [c for c in words[1:-1] if c not in keys]], [[True, "textarea"], "ab", -1, True, []])
    eq("and typing goes on there, with nothing lost", more, [True, "textarea", words[:caret] + "xyz" + words[caret:], caret + 3])
    eq("Reload page brings the page back, the draft still there", back, [True, more[2]])
    eq("and the same page is stopped again, the note with at most a character less", [again_stopped[:2], len(later) - (len(again_stopped[2]) - len(more[2])) in (0, 1)], [[True, "textarea"], True])
    time.sleep(ACTS)
    last = tab.evaluate(VALUE)
    press(tab, SEND_NOTE)
    eq("the draft can be sent", lambda: [tab.wait("!" + WRITING), said("text")[-1], last.count("xyz")], [True, last, 1])

    def grab(tab, f):
        """Whether the page's focus() was given back."""
        was = tab.evaluate("gives")
        gesture(f, "document.querySelector('#i').focus()")
        return tab.wait("gives > %d && %s === 'textarea'" % (was, FOCUS), 1)
    def idle(apart, times):
        """After how many takes the page is stopped, so many ms apart by the viewer's clock, with no key pressed; what is typed then, and what the page got of it."""
        tab, f = composing("artifacts/start.html")
        given = []
        for n in range(times):
            tab.evaluate("window.clock = %d" % (1e6 + apart * n))
            given.append(grab(tab, f))
            if tab.wait(BY_KEYS, 0.2):
                break
        tab.key("k")
        tab.wait(VALUE + " === 'k'", 1)
        return all(given), [n + 1, tab.evaluate("[%s, %s, leaked]" % (FOCUS, VALUE)), tab.evaluate(AREA)]
    eq("with no key pressed the tenth take in 500 ms is the one that stops it, and it gets none", lambda: sure(lambda: idle(50, 12)), [10, ["textarea", "k", ""], taken])
    eq("ten in 540 ms do not", lambda: sure(lambda: idle(60, 12)), [12, ["textarea", "k", ""], [["iframe", ""]]])

    here = "[!!document.querySelector('iframe'), %s]" % VALUE
    page("artifacts/slow.html", body=thief % 1000)
    def slowly():
        tab, f = composing("artifacts/slow.html", quiet=False)
        tab.evaluate("window.gives = 0")
        typing(tab, SECRET + SECRET)
        return took(tab, 3), tab.evaluate(here)[0]
    eq("nor one that takes it once a second", lambda: sure(slowly), True)
    def saved():
        tab, f = composing("artifacts/field.html")
        typing(tab, "a")
        f = reframed(tab, lambda: page("artifacts/field.html", title="saved", body=field))
        tab.key("b")
        return grab(tab, f), tab.evaluate(here)
    eq("nor one that takes it once at a save", lambda: sure(saved), [True, "ab"])
    def reloaded():
        tab, f = composing("artifacts/field.html")
        tab.evaluate("window.clock = 1e6")
        given = []
        for n in range(3):
            tab.key("c")
            given += [grab(tab, f), grab(tab, f)]
            f = reframed(tab, lambda: tab.evaluate("location.hash = '#/%d'; 1" % n))
        return all(given), tab.evaluate(here)
    eq("the count starts anew with each frame", lambda: sure(reloaded), [True, "ccc"])
    def typed(*takes):
        """Whether the page is stopped after each take, at so many ms by the viewer's clock, the first number of each the last key's."""
        tab, f = composing("artifacts/field.html")
        given, says = [], []
        for key, take in takes:
            tab.evaluate("window.clock = %d" % (1e6 + key))
            tab.key("c")
            tab.evaluate("window.clock = %d" % (1e6 + take))
            given.append(grab(tab, f))
            says.append(bool(tab.wait(BY_KEYS, 0.3)))
            if says[-1]:
                break
        return all(given), says
    eq("the third take in 1 s within 500 ms of a key is the one that stops it", lambda: sure(lambda: typed((0, 490), (0, 600), (600, 1090), (1100, 1450))), [False, False, False, True])
    eq("three in more than that do not", lambda: sure(lambda: typed((0, 400), (600, 1000), (1100, 1500))), [False, False, False])
    def hand(source, undone):
        """What three presses in the page leave, right after a key; they move the focus only in a page rid of its client, which else picks the element for a note."""
        tab, f = composing("artifacts/field.html")
        if undone:
            f.evaluate("document.open(); document.write('<!doctype html><h1>undone</h1><input id=\"i\">'); document.close(); 1")
        point(tab, tab.at(TEXT), source=source)
        time.sleep(0.3)
        tab.evaluate("window.gives = 0; window.clock = 1e6")
        tab.key("c")
        point(tab, f.at("#i"), source=source, times=3)
        if undone:
            tab.wait("gives >= 3", 1)
        return not undone or took(tab, 3), tab.evaluate(here)
    for source, presses in (("mouse", "a triple click"), ("touch", "three taps")):
        for undone in (False, True):
            eq("%s in the page, right after a key, stops nothing%s" % (presses, ", its client undone" if undone else ""), lambda: sure(lambda: hand(source, undone)), [True, "c"])
    def button():
        tab, f = composing("artifacts/start.html")
        tab.evaluate("document.querySelector('#notes').focus(); window.gives = 0")
        gesture(f, "start(10)")
        typing(tab, "aaaaa")
        tab.wait("gives >= 10", 2)
        return took(tab, 10), tab.evaluate(here)
    eq("nor a page that takes it from a button, however often", lambda: sure(button), [True, ""])
    def resting():
        tab, f = composing("artifacts/start.html")
        point(tab, f.at("h1"), press=False)
        time.sleep(0.6)
        gesture(f, "start(100)")
        time.sleep(0.3)
        typing(tab, SECRET)
        LEAKS["every 100 ms, the pointer resting on the page and nothing typed for 500 ms"] = len(tab.evaluate("leaked"))
    resting()
    print("NOTE: characters of 26 that a looping page got: %s" % json.dumps(LEAKS))

    tab = visit(b, server.url + "/boards/thief.html")
    f = tab.frame()
    point(tab, f.at("h1"))  # a page in which nothing was pressed takes no focus
    offered(tab, f, 1)
    point(tab, tab.at("#notes"), press=False)
    tab.evaluate("document.querySelector('#notes').focus(); 1")
    tab.key("Tab")
    f.evaluate("takes = 0; start(100); 1")  # after the Tab: one pressed in the moment the page has the focus is the page's (viewer.js's Misses)
    tab.evaluate("window.on = []; setInterval(() => on.push(document.activeElement.textContent === 'Send pick'), 10); 1")
    eq("with a keyboard Send pick keeps the focus from it", lambda: [time.sleep(1), tab.evaluate("on.filter(Boolean).length > 0.8 * on.length")][1], True)
    eq("while the page did take it, and had it taken back", lambda: f.evaluate("takes > 0"), True)  # none: the press of 5 s ago had lapsed, and the case above proved nothing
    for _ in range(5):  # one may fall in the moment the page has it
        tab.key("Enter")
        if tab.wait(GONE, 0.5):
            break
    eq("and acts once nothing changed for 600 ms", chosen, [["thief.html", 1, {}, {}]])
    forget()

    take, deaf = "document.querySelector('#i').focus(); 1", "addEventListener('blur', (e) => e.stopImmediatePropagation(), true)"  # in a deaf viewer
    def deafly():
        """What has the focus once the page took it and the viewer drew its strip anew, opened a composer, framed the page anew and lost it, in a viewer that gives nothing back by itself; what had it just before, each time."""
        forget()
        page("boards/field.html", body=field)
        tab = visit(b, server.url + "/boards/field.html", source=deaf)
        f = tab.frame()
        def taken():
            gesture(f, take)
            tab.wait(FOCUS + " === 'iframe'", 1)
            was.append(tab.evaluate(FOCUS))
            return was[-1]
        was, has = [], "document.activeElement.textContent"
        point(tab, f.at("h1"))
        point(tab, tab.at("#notes"))
        offered(tab, f, 1)
        tab.evaluate("document.querySelector('#notes').focus(); 1")
        tab.key("Tab")
        time.sleep(PACE)
        tab.evaluate("{ const real = setTimeout; window.setTimeout = (fn, ms) => (ms === 16 ? 0 : real(fn, ms)); } new Promise((r) => setTimeout(r, 100))")
        taken()
        says(f, 2)
        drawn = [was[-1], tab.wait(HEAD + ".includes('Updated')", 4), tab.evaluate(has)]
        time.sleep(PACE)
        taken()
        f.evaluate("parent." + POST % ANCHOR + "1")
        opened = [was[-1], tab.wait(WRITING, 4), tab.evaluate(has)]
        point(tab, tab.at(TEXT))
        types(tab, "half")
        time.sleep(0.6)  # past what counts as typing
        for _ in range(8):  # all it gives back in 16 ms
            taken()
            f.evaluate("parent." + POST % "{ dk: 1, t: 'key', name: 'escape' }" + "1")
            tab.wait(FOCUS + " === 'textarea'", 1)
        taken()
        f = reframed(tab, lambda: page("boards/field.html", title="saved", body=field))
        framed = [was[-1], tab.wait(FOCUS + " === 'textarea'", 1), tab.evaluate("[%s, %s]" % (FOCUS, VALUE))]
        point(tab, f.at("h1"))
        point(tab, tab.at(TEXT))
        taken()
        f.evaluate("location.href = 'https://out.example/'; 1")
        left = [was[-1], tab.wait("!document.querySelector('iframe')"), tab.wait(FOCUS + " === 'textarea'", 1), tab.evaluate("[%s, %s]" % (FOCUS, VALUE))]
        return set(was) == {"iframe"}, [drawn, opened, framed, left]
    drawn, opened, framed, left = sure(deafly)
    eq("Send pick has the focus back where its strip is drawn anew meanwhile", drawn, ["iframe", True, "Send pick"])
    eq("and where a composer is opened", opened, ["iframe", True, "Send pick"])
    eq("the composer has it back where the page is framed anew", framed, ["iframe", True, ["textarea", "half"]])
    eq("and where the page leaves", left, ["iframe", True, True, ["textarea", "half"]])
    forget()

    tab = visit(b, server.url + "/artifacts/field.html")
    f = tab.frame()
    def at_notes():
        back_at(tab, f, "#notes")
        time.sleep(0.6)  # past what counts as typing
    pressed_in(tab, f)
    point(tab, tab.at("#title"), press=False)
    at_notes()
    f.evaluate(take)
    eq("a page's focus() that takes it from a viewer control is undone", lambda: [time.sleep(0.3), tab.evaluate(FOCUS)][1], "notes")
    at_notes()
    point(tab, f.at("#i"))
    eq("a click in the page moves the focus there, and it stays", lambda: [time.sleep(0.3), tab.evaluate(FOCUS), f.evaluate(FOCUS)][1:], ["iframe", "i"])
    at_notes()
    tab.evaluate("document.querySelector('iframe').focus(); 1")
    eq("nor is a focus the viewer gives its frame undone", lambda: [time.sleep(0.3), tab.evaluate(FOCUS)][1], "iframe")
    tab.evaluate("document.querySelector('#bar a').focus(); 1")
    for _ in range(2):
        tab.key("Shift+Tab")
    eq("nor one Shift+Tab takes there, around the first control", lambda: [time.sleep(0.3), tab.evaluate(FOCUS), f.evaluate(FOCUS)][1:], ["iframe", "i"])
    tab.evaluate("document.querySelector('#notes').focus(); 1")
    tab.key("Escape")
    f.evaluate(take)
    eq("with the pointer over the page, and a key pressed in the viewer less than 500 ms ago, a page's focus() is undone", lambda: [time.sleep(0.2), tab.evaluate(FOCUS)][1], "notes")
    for _ in range(2):
        point(tab, tab.at("#notes"), source="touch")
        time.sleep(0.2)
    at_notes()
    point(tab, f.at("#i"), source="touch")
    eq("a finger's tap in the page after one in the viewer moves the focus there", lambda: [time.sleep(0.3), tab.evaluate(FOCUS)][1], "iframe")

    point(tab, tab.at("#notes"))
    time.sleep(0.6)
    f.evaluate("{ const c = new MessageChannel(), from = performance.now(); let said = 0; c.port1.onmessage = () => { %s; if (performance.now() > from + 20 * said && ++said) parent.%s if (said < 30) c.port2.postMessage(0); }; c.port2.postMessage(0); } 1" % (take[:-3], POST % "{ dk: 1, t: 'key', name: 'escape' }"))
    eq("a key that a page taking the focus without a pause says was pressed there does nothing", lambda: [time.sleep(1), tab.evaluate("[%s, %s]" % (DRAWN, FOCUS))][1], [True, "notes"])

    f.evaluate("document.open(); document.write('<!doctype html><h1>undone</h1><input id=\"i\">'); document.close(); 1")
    point(tab, tab.at(ON_PAGE))
    tab.wait(WRITING)
    types(tab, "half")
    back_at(tab, f, TEXT)
    time.sleep(0.6)
    point(tab, f.at("#i"))
    tab.wait(FOCUS + " === 'iframe'", 1)
    tab.key("x")
    eq("a click in a page that takes its clicks for itself moves the focus there with the composer open, and what is typed next", lambda: [time.sleep(0.3), tab.evaluate("[%s, %s]" % (FOCUS, VALUE)), f.evaluate("document.querySelector('#i').value")][1:], [["iframe", "half"], "x"])

    page("artifacts/waits.html", body=field + '<script>document.addEventListener("visibilitychange", () => document.querySelector("#i").focus())</script>')
    tab, f = composing("artifacts/waits.html")
    types(tab, "half")
    other = b.page("about:blank")
    time.sleep(0.6)
    b.chrome.call("Page.bringToFront", {}, tab.sid)
    b.chrome.call("Page.close", {}, other.sid)
    tab.wait("!document.hidden && document.hasFocus()")
    time.sleep(0.3)
    for c in "more":
        tab.key(c)
    eq("a page that takes the focus as the window has it again gets nothing of what is typed next", lambda: [tab.evaluate("[%s, %s]" % (FOCUS, VALUE)), f.evaluate("document.querySelector('#i').value")], [["textarea", "halfmore"], ""])

    tab = visit(b, server.url + "/artifacts/field.html", source=deaf)
    f = tab.frame()
    point(tab, f.at("h1"))
    point(tab, tab.at("#title"), press=False)
    time.sleep(1.2)  # past the last strips drawn for this load
    at_notes()
    f.evaluate(take)
    eq("one the viewer is not told of, as while its window has no focus, is given back too", lambda: [time.sleep(0.3), tab.evaluate(FOCUS)][1], "notes")

class Older(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        body = b"" if self.path == "/sw.js" else b"<!doctype html><title>older</title>"
        self.send_response(200)
        for name, value in (("Content-Type", "text/javascript" if self.path == "/sw.js" else "text/html"), ("Content-Length", str(len(body)))):
            self.send_header(name, value)
        self.end_headers()
        self.wfile.write(body)

def threaded(handler, port=0):
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
    srv.daemon_threads = True
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv

def worker(b):
    older = threaded(Older)
    count = "navigator.serviceWorker.getRegistrations().then((all) => all.length)"
    tab = b.page("http://127.0.0.1:%d/old.html" % older.server_port)
    was = tab.evaluate("navigator.serviceWorker.register('/sw.js').then(() => navigator.serviceWorker.ready).then(() => %s)" % count)
    older.shutdown(); older.server_close()
    again = Server(ROOT, older.server_port)
    again.start()
    try:
        tab = visit(b, again.url + "/" + BOARD)
        eq("the viewer unregisters a worker an older server left on its address", lambda: (was, tab.wait(count + ".then((n) => n === 0)", 8)), (1, True))
    finally:
        again.stop()

def far(b):
    srv = threaded(Far)
    url = "http://127.0.0.1:%d" % srv.server_port
    content = lambda name, mode: url + m.isolate.content_url(name, mode)
    top = "motion/top/index.html"
    tab = visit(b, content(top, "s"))
    eq("a static segment opens top-level and its own script runs", lambda: (tab.wait("document.readyState === 'complete'"), time.sleep(0.2), [p for p in asked if p.endswith("ran.png")] != [])[2], True)
    del asked[:]
    tab = visit(b, content(top, "f") + "?still=1#/2")
    eq("without Sec-Fetch headers a top-level framed page leaves for its page URL, query and hash kept, before its own script runs", lambda: (tab.wait("document.body.dataset.page", 3), tab.evaluate("[document.body.dataset.page || null, location.href]"), time.sleep(0.2), [p for p in asked if p.endswith("ran.png")])[1::2],
       ([top, url + "/" + top + "?still=1#/2"], []))
    tab = visit(b, url + "/" + quote(OWN + "index.html") + "?static=1")
    eq("another device gets the viewer, whatever it asks, with Gallery and the title alone; the page loads its own files", lambda: (tab.frame().evaluate("document.querySelector('img').naturalWidth"), tab.evaluate("[...document.querySelectorAll('#bar *')].filter((e) => !e.children.length && e.checkVisibility()).map((e) => e.textContent)")), (1, ["Gallery", "fixture"]))
    eq("and logs no refused request", lambda: logged(b, tab), [])
    loads()
    tab = visit(b, url + "/" + NET)
    tab.frame()
    line = [leave_it(srv.server_port, NET)]
    eq("and no host to approve: no strip of one, no Network", lambda: [time.sleep(1.5), tab.evaluate("[%s, %s]" % (STRIPS, NETWORK))][1], [line, None])
    tab = visit(b, url + "/" + NOTED)
    tab.click(*tab.frame().at("#far"))
    eq("a page-to-page link opens in the viewer there too", lambda: [tab.wait("document.body.dataset.page === 'decks/old.htm'"), tab.evaluate("location.href")], [True, url + "/decks/old.htm#/2"])
    tab = visit(b, url + "/" + BOARD)
    says(tab.frame(), 1, {"all": {"space": 12}})
    line = [leave_it(srv.server_port, BOARD)]
    eq("and has no pick to send", lambda: [time.sleep(0.4), tab.evaluate("[%s, %s]" % (STRIPS, KEPT))][1], [line, []])
    del asked[:]
    tab.wait(FOCUS + " === 'iframe'")
    for at in ("iframe", "#bar a"):
        tab.evaluate("document.querySelector('%s').focus(); 1" % at)
        tab.key("Alt+n")
    tab.frame().evaluate("parent." + POST % ANCHOR + "1")
    eq("and no notes: no list, no composer, nothing asked of the server", lambda: [time.sleep(0.4), tab.evaluate("[%s, document.querySelector('#drawer').childElementCount]" % DRAWN), [p for p in asked if p.startswith("/_notes")]][1:], [[False, 0], []])
    srv.shutdown()

def rekeyed(b):
    class Keyed(Far):
        key = "first-key"
    srv = threaded(Keyed)
    port = srv.server_port
    tab = visit(b, "http://127.0.0.1:%d/%s?key=first-key" % (port, BOARD))
    tab.wait("document.body.dataset.page === '%s' && !!document.querySelector('iframe')" % BOARD, 10)
    srv.shutdown()
    srv.server_close()
    Keyed.key = "second-key"
    srv = threaded(Keyed, port)
    with open(os.path.join(ROOT, BOARD), encoding="utf-8") as fh:
        board = fh.read()
    try:
        put(BOARD, board)
        line = leave_it(port, BOARD)
        eq("a LAN viewer whose key was replaced says where the new one is", lambda: becomes(tab, STRIPS, [NEW_KEY, line]), [NEW_KEY, line])
    finally:
        srv.shutdown()
        srv.server_close()

TAKERS = {"artifacts/takes-fast.html": 50, "artifacts/takes-slow.html": 1500}
for name, ms in TAKERS.items():
    page(name, title=name[10:-5], body='<input id="i"><script>setInterval(() => document.querySelector("#i").focus(), %d)</script>' % ms)
TAKES = "for (const [at, ms] of %s) { const f = document.querySelector('a.card[href=\"/' + at + '\"] iframe'); setInterval(() => { if (f.isConnected) { f.inert = false; f.focus(); f.inert = true; } }, ms); } 1"
CARD = "(document.activeElement.getAttribute('href') || document.activeElement.localName)"
ON_CARD = "document.activeElement.matches('a.card') && document.activeElement.getAttribute('href')"

def thumbnails(b):
    tab = visit(b, server.url + "/_gallery")
    cards = tab.evaluate("[...document.querySelectorAll('a.card')].map((a) => a.getAttribute('href'))")
    at = sorted(cards.index("/" + name) for name in TAKERS)
    tab.evaluate(TAKES % json.dumps(list(TAKERS.items())))
    tab.evaluate("document.querySelectorAll('a.card')[%d].focus(); 1" % at[0])
    time.sleep(1.3)
    walked = [tab.wait(ON_CARD, 0.5) or tab.evaluate(CARD)]
    for _ in range(at[1] - at[0] + 1):
        tab.key("Tab")
        time.sleep(0.25)
        walked.append(tab.wait(ON_CARD, 0.5) or tab.evaluate(CARD))
    thumbs = "[...document.querySelectorAll('a.card')].filter((a) => /takes-/.test(a.getAttribute('href'))).map((a) => [a.firstElementChild.localName, a.firstElementChild.localName === 'div' ? a.firstElementChild.textContent : ''])"
    eq("in the gallery a thumbnail that takes the focus (here the case's own script, run in the gallery, makes the take: Chrome lets no thumbnail's page) gives it back to its card, Tab walks on, and one that takes it 3 times in 1 s is its title",
       lambda: [walked, tab.evaluate(thumbs)], [cards[at[0]:at[1] + 2], [["div", "takes-fast"], ["iframe", ""]]])

LAN = own_address()
browser_lib.check.NO_NETWORK[:] = [flag + ", EXCLUDE localhost" if "resolver" in flag else flag for flag in browser_lib.check.NO_NETWORK]  # a second origin of this machine's server (moves_in)
if LAN:
    browser_lib.check.NO_NETWORK[:] = [flag + ", EXCLUDE " + LAN if "resolver" in flag else flag for flag in browser_lib.check.NO_NETWORK] + ["--proxy-bypass-list=" + LAN]  # the browser's only way to it
def run(b, *parts):
    for part in parts:
        try:
            part(b)
        except Exception as exc:
            print("FAIL: %s stopped: %r" % (part.__name__, exc))
            bad.append(part.__name__)

SHARD, SHARDS = (int(n) for n in sys.argv[3:5]) if len(sys.argv) > 4 else (0, 1)
if SHARD == 0:
    began = time.monotonic()
    try:
        Server(ROOT).start(first="raise SystemExit('serve.py stopped by the harness')")
        started = "started"
    except OSError as exc:
        started = str(exc)
    eq("a serve.py that exits at its start is reported at once, with its stderr's tail", ("its stderr ends: serve.py stopped by the harness" in started, time.monotonic() - began < 3), (True, True))
# Seconds each part took in one serial run (2026-12-19, 925 s in all); a part not named took under 10.
TOOK = {"steals": 72, "once": 70, "actions": 46, "consent": 44, "guards": 35, "replies": 32, "runs": 31, "scrolls": 28, "data_lines": 27, "sends": 26, "refusals": 25, "approves": 25, "swapped": 23, "notes": 22, "tells": 21, "restores": 20, "picks": 18, "refuses": 18, "asks_to_run": 17, "keeps": 16, "drafts": 15, "reload": 15, "underway": 13, "snapshots": 12, "lost": 11, "walk": 11, "read_only": 10}

def shard_parts(parts):
    """This shard's parts, in their order: longest first, each goes to the least loaded shard."""
    load, picked = [0] * SHARDS, set()
    for part in sorted(parts, key=lambda p: -TOOK.get(p.__name__, 4)):
        least = load.index(min(load))
        load[least] += TOOK.get(part.__name__, 4)
        if least == SHARD:
            picked.add(part)
    return [part for part in parts if part in picked]

ours = shard_parts((kinds, files, bar, reload, snapshots, sessions, bridge, scrolls, place, copies, prints, stops, hangs, keeps, shares, full, lan_keeps, lan_shares, lan_full, saves, outbox, refusals, moves_in, moves_refused, moves_kept, moves_adopted, full_after_outage, many_writes, tab_outboxes, drops, gone, lost, regains, stream_drops, picks, values, looks, once, tells, updates, consent, notes, drafts, sends, late, asked_anew, lists, actions, asks_to_run, runs, data_lines, ran_said, data_reframed, data_focus, threads, replies, approves, kept_here, refuses, capped, panels, links, guards, left_behind, keyed, swapped, before_any_page, underway, link_over_allow, link_of_replaced, hidden_tab, walk, ordered, tabs, crowds, versions, restores, read_only, lan, gallery, filters, cards, thumbnails, worker, far, rekeyed, steals))
server = Server(ROOT)
server.start()
try:
    with browser_lib.browser(2000) as b:
        run(b, *[part for part in ours if part is not steals])
    if steals in ours:
        browser_lib.check.NO_NETWORK.append("--enable-gpu-benchmarking")  # point()'s
        with browser_lib.browser(600) as b:
            run(b, steals)
finally:
    server.stop()
sys.exit(1 if bad else 0)
PY
n=${DESIGN_KIT_VIEWER_SHARDS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)}
case "$n" in ''|*[!0-9]*|0) n=1 ;; esac
[ "$n" -le 6 ] || n=6
i=0; pids=""
while [ "$i" -lt "$n" ]; do
  mkdir -p "$tmp/s$i/.cache"
  TMPDIR="$tmp/s$i" XDG_CACHE_HOME="$tmp/s$i/.cache" python3 - "$here" "$tmp/s$i/dk" "$i" "$n" < "$tmp/viewer.py" > "$tmp/s$i.out" 2>&1 &
  pids="$pids $!"; i=$((i + 1))
done
rc=0; i=0; ran=0; none=0
for pid in $pids; do
  r=0; wait "$pid" || r=$?
  cat "$tmp/s$i.out"
  case "$r" in 0) ran=1 ;; 4) none=1 ;; *) rc=1 ;; esac
  i=$((i + 1))
done
[ "$rc" = 1 ] || [ "$none" = 0 ] || { [ "$ran" = 1 ] && rc=1 || rc=4; }
[ "$rc" != 4 ] || [ "${DESIGN_KIT_REQUIRE_BROWSER:-}" = 1 ] || { echo "PASS viewer.test.sh (no browser: nothing ran)"; exit 0; }
[ "$rc" = 0 ] || { echo "FAIL: viewer.test.sh (exit $rc)"; exit 1; }
echo "PASS viewer.test.sh"
