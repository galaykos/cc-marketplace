#!/usr/bin/env bash
# Drives serve.py through preview.sh: the viewer's document and headers at every page URL, its two files as the server started with them, the raw page's 303 (query, Sec-Fetch-Site, headless, ?static=1), the gallery (its address, reconnect client, its filter field and each card's title and path as data, no field where its script does not run, sandboxed inert thumbnails, markup in what it lists, policy), /_index.json, SSE (a page's own: reload or gone; the gallery's: reload for a page added, removed or retitled, else a card line a saved page, and a flow line a workshop step its strip shows; one event a burst, 300 ms after its last change or 2 s after its first), never-served paths (GET and HEAD, origin- and absolute-form), the Host rule, symlinks leaving the docroot or to a never-served file, the headers of every answer, SVG/XHTML/XML policy, /_decision (stored through picks.py with the server's own prompt), /_note (clamps, text required), both: body limits, lone surrogates, a cid, one row per cid under the file's lock, the 2 MiB cap, no symlink, a failed write; /_note_reply (its guards, one reply and status pair per cid, the pair both or neither at the cap) and the threads /_notes folds, with the fold's cost; /_action (its guards, name, payload and page, a page path past 256 characters, one row per cid, the cap) and a page stream's notes event (that page's alone, whole lines alone, never to a LAN peer); /_page, /_c/ (what a segment opens, the injected client, the policy on every file, links, 303, static), /_versions.json and the version view at ?v=N with its content URL, /_restore (guards, a LAN peer, one version per cid, a held lock's 423, a bundle beside it, 507 and 500), /_allow, the Origin of every POST; /_notes, token badges, servers.json (its entry, readers, a zombie, the ps token read in C and UTC, the lock, one rename, SIGTERM, XDG_CACHE_HOME), the other projects' links (local only, as text, an unwritable cache folder), stop.
# LAN key: lan_gate and without_key as a unit, a symlinked key file, then end to end from 127.0.0.2 (not in serve.py's LOOPBACK), else this machine's network address, /_page, /_c/ and /_allow included; that half skips where neither can send.
# Misses: what a browser does with a /_c/ answer (viewer.test.sh, attack.test.sh); the reconnect bar and the cookie page in a browser (run by hand in Chrome on 2026-11-12); Tab past the thumbnails and the gallery's give-back of the focus a thumbnail takes (viewer.test.sh; a page taking it by itself only in Firefox, by hand); a real BSD or macOS ps, whose two columns are faked in-process; a real second device, never run.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'bash "$here/preview.sh" --docroot "$tmp" --stop >/dev/null 2>&1 || true; bash "$here/preview.sh" --docroot "$tmp.o/x<u>y/.cc-artifacts/design-kit" --stop >/dev/null 2>&1 || true; rm -rf "$tmp" "$tmp.out" "$tmp.o"' EXIT
export XDG_CACHE_HOME="$tmp/.cache"
port=$(( 20000 + RANDOM % 10000 ))
mkdir -p "$tmp/decks"
printf '<!doctype html><html><head><title>Deck A</title></head><body><h1>a</h1></body></html>' > "$tmp/decks/a.html"
unset DESIGN_KIT_LOCK_WAIT DESIGN_KIT_RESTORE_FAIL_AT DESIGN_KIT_OPEN DESIGN_KIT_OPENER DESIGN_KIT_DATA_FLOOR_S
bash "$here/preview.sh" --docroot "$tmp" --port "$port" >/dev/null
sleep 0.4
gal="$(curl -s "http://127.0.0.1:$port/")"
case "$gal" in *"design-kit gallery"*"Deck A"*) ;; *) echo "FAIL: gallery missing page: ${gal:0:200}"; exit 1 ;; esac
# the gallery's client reconnects: a role=status bar while the stream is down, a retry timer, no external asset; none for a headless browser or ?static=1
snip="$(printf '%s' "$gal" | python3 -c 'import re,sys;m=re.search(r"<script data-design-kit-reload>.*?</script>",sys.stdin.read(),re.S);print(m.group(0) if m else "")')"
for want in '"role","status"' setTimeout location.reload; do
  case "$snip" in *"$want"*) ;; *) echo "FAIL: the gallery's client lacks $want (reconnect bar, retry, reload): $snip"; exit 1 ;; esac
done
case "$snip" in *"src="*|*"href="*|*"http"*|*"//"*) echo "FAIL: the gallery's client loads an external asset: $snip"; exit 1 ;; esac
case "$(curl -s -A "Mozilla/5.0 HeadlessChrome/130" "http://127.0.0.1:$port/")$(curl -s "http://127.0.0.1:$port/_gallery?static=1")" in *"<script"*) echo "FAIL: the gallery carries its reload client for a headless UA or ?static=1"; exit 1 ;; *"Deck A"*"Deck A"*) ;; *) echo "FAIL: no gallery for a headless UA or ?static=1"; exit 1 ;; esac
case "$(curl -s "http://127.0.0.1:$port/_gallery?static=1")$(curl -s -A "Mozilla/5.0 HeadlessChrome/130" "http://127.0.0.1:$port/")" in *'id="filter"'*) echo "FAIL: the gallery shows a filter where its script does not run"; exit 1 ;; esac; echo "ok: no filter where the gallery's script does not run"
# a page URL answers the viewer, or sends a capture of this machine to the static segment; the gallery has an address of its own and runs nothing of a page's
mkdir -p "$tmp/motion/y" "$tmp/motion/z"
printf '<!doctype html><html><head><title>&lt;b&gt; &amp; "two"</title></head><body><h1>own</h1></body></html>' | tee "$tmp/motion/y/index.html" "$tmp/motion/z/index.htm" > "$tmp/decks/q\"<b>.html"
python3 - "$here" "$tmp" "$port" <<'PY' || exit 1
import base64, hashlib, html.parser, http.client, importlib.util, json, os, re, sys
from urllib.parse import quote
here, root, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
spec = importlib.util.spec_from_file_location("dkserve", here + "/serve.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
host, failed = "127.0.0.1:%d" % port, []
def eq(claim, got, want):
    if got != want: failed.append("FAIL: %s: got %.500r, want %.500r" % (claim, got, want))
def said(claim, got, want):
    eq(claim, got, want)
    if got == want: print("ok: " + claim, flush=True)
def ask(path, method="GET", **headers):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
    con.request(method, path, headers={k.replace("_", "-"): v for k, v in headers.items()})
    r = con.getresponse()
    return r.status, r.headers, r.read()
def parsed(body):
    tags, texts = [], {}
    class P(html.parser.HTMLParser):
        def handle_starttag(self, tag, attrs): tags.append((tag, dict(attrs)))
        def handle_data(self, data): texts.setdefault(tags[-1][0] if tags else "", data)
    P().feed(body.decode())
    return tags, texts
def document(page, *notes):
    return [("html", {"lang": "en"}), ("head", {}), ("meta", {"charset": "utf-8"}), ("meta", {"name": "viewport", "content": "width=device-width,initial-scale=1"}), ("title", {}), ("link", {"rel": "icon", "href": "data:,"}), ("link", {"rel": "stylesheet", "href": "/_viewer.css"}),
            ("body", {"data-page": page, "data-version": str(m.SERVER_VERSION), "data-rules": m.RULES}), ("header", {"id": "bar"}), ("a", {"href": "/_gallery"}), ("h1", {"id": "title"}), ("span", {"id": "chip"}),
            ("button", {"type": "button", "id": "network", "hidden": None}), ("button", dict({"type": "button", "id": "notes"}, **{n: None for n in notes})),
            ("div", {"id": "strips", "aria-live": "polite"}), ("div", {"id": "drawer", "hidden": None}), ("main", {"id": "frame"}), ("script", {"src": "/_viewer.js"})]
def viewed(path, **headers):
    """The page a viewer answer names, or the answer's status."""
    status, _, body = ask(path, **headers)
    found = re.search(rb'<body data-page="([^"]*)"', body)
    return found.group(1).decode() if status == 200 and found else status

page = "decks/a.html"
status, headers, body = ask("/" + page)
tags, texts = parsed(body)
eq("a page URL answers the viewer's document", (status, tags), (200, document(page)))
eq("with the page's title and the bar's words, and nothing of the page", (texts, b"<h1>a</h1>" in body), ({"title": "Deck A", "a": "Gallery", "h1": "Deck A", "button": "Network"}, False))
eq("the viewer is handed the rules a pick, a frame and a drawn character go by", json.loads(dict(tags)["body"].get("data-rules", "null")), {
    "knobs": {"space": [0, 64, "spacing base {}px"], "radius": [0, 64, "corner radius {}px"], "hue": [0, 360, "accent hue {}°"], "type": [0.5, 3, "type scale ×{}"], "density": [0.5, 3, "density ×{}"], "scheme": ["light", "dark", "{} scheme"]},
    "decimals": 2, "picked": [1, 99], "scope": "[1-9][0-9]?", "path": "[a-z0-9:/-]{1,200}", "edits": 100, "chars": 500,
    "hidden": r"\p{C}\p{Zl}\p{Zp}\u{115F}-\u{1160}\u{180B}-\u{180F}\u{2800}-\u{2800}\u{3164}-\u{3164}\u{FE00}-\u{FE0F}\u{FFA0}-\u{FFA0}\u{E0100}-\u{E01EF}",
    "sandbox": "allow-scripts allow-forms allow-modals allow-downloads", "gallery": "/_gallery",
    "note_max": 8192, "reply_chars": 2000, "action_name": "[a-z0-9][a-z0-9-]{0,39}", "action_bytes": 16000, "state_max": 262144, "key_max": 256})
eq("the viewer's headers", [headers.get_all(h) for h in ("Content-Type", "Content-Security-Policy", "Cross-Origin-Opener-Policy", "Cache-Control")], [["text/html; charset=utf-8"], [m.isolate.viewer_policy(host)], ["same-origin"], ["no-store"]])
again = ask("/" + page, "HEAD")
eq("HEAD of a page URL answers the viewer's headers", (again[0], again[1]["Content-Length"], again[1]["Content-Security-Policy"], again[2]), (200, str(len(body)), m.isolate.viewer_policy(host), b""))
status, headers, body = ask("/" + page, Host="192.0.2.7:%d" % port)
eq("at an address no write route takes the viewer hides Notes", (status, parsed(body)[0], headers["Content-Security-Policy"]), (200, document(page, "hidden"), m.isolate.viewer_policy("192.0.2.7:%d" % port)))
odd = 'decks/q"<b>.html'
tags, texts = parsed(ask("/" + quote(odd))[2])
eq("a page name and a title holding markup are text in the viewer", (tags, texts.get("title"), texts.get("h1")), (document(odd), '<b> & "two"', '<b> & "two"'))
eq("a missing page is 404", [ask("/decks/none.html", method)[0] for method in ("GET", "HEAD")], [404, 404])
for path, want in (("/motion/y/", "motion/y/index.html"), ("/motion/y%2f", "motion/y/index.html"), ("/motion/y%2F", "motion/y/index.html"), ("/motion/y/index.html", "motion/y/index.html"), ("/motion/z/", "motion/z/index.htm"), ("/decks%2fa.html", page), ("/decks/../decks//a.html", page)):
    eq("a page is named by its file path: %s" % path, viewed(path), want)
eq("a folder asked without its slash is sent to it", (ask("/motion/y")[0], ask("/motion/y")[1]["Location"]), (301, "/motion/y/"))

HEADLESS = "Mozilla/5.0 (X11) HeadlessChrome/130"
static = re.compile(r"/_c/([\w-]{22}\.[\w-]+\.s)/decks/a\.html")
for site, want in ((None, "static"), ("none", "static"), ("cross-site", page), ("same-site", page), ("same-origin", page), ("", page)):
    sent = {} if site is None else {"Sec_Fetch_Site": site}
    for claim, path, more in (("?static=1", "/%s?static=1" % page, {}), ("a headless browser", "/" + page, {"User_Agent": HEADLESS})):
        for method in ("GET", "HEAD"):
            status, headers, _ = ask(path, method, **dict(more, **sent))
            got = "static" if status == 303 and static.fullmatch(headers["Location"] or "") else viewed(path, **dict(more, **sent)) if status == 200 else status
            eq("%s with Sec-Fetch-Site %s gets the %s: %s" % (claim, site, "static segment" if want == "static" else "viewer", method), got, want)
status, headers, _ = ask("/decks/a.html?capture&static=1&key=K&a=%20b+c&st%61tic=1&static=0")
at, _, query = (headers["Location"] or "").partition("?")
eq("the 303 keeps the query as it was typed, static and key left out", (status, bool(static.fullmatch(at)), query), (303, True, "capture&a=%20b+c"))
eq("only static=1 asks for the raw page", [viewed("/decks/a.html?" + q) for q in ("static=10", "xstatic=1", "static=0", "static")], [page] * 4)
eq("a folder's index is raw too", [re.sub(r"/_c/[^/]+", "", ask(p, User_Agent=HEADLESS)[1]["Location"] or "") for p in ("/motion/y/", "/motion/y%2f")], ["/motion/y/index.html"] * 2)
status, headers, body = ask(at or "/")
with open(os.path.join(root, page), "rb") as fh: raw = fh.read()
eq("that static segment is the page under its static policy, with the in-frame client and no other script of the plugin's", (status, headers["Content-Security-Policy"], body.replace(m.FRAME_TAG, b"")), (200, m.isolate.page_policy("s", page, (at.split("/") + ["", ""])[2], [], host), raw))
status, headers, _ = ask("/decks/a.html?_outline=h1", User_Agent=HEADLESS)
eq("?_outline= is a query field like any other, and /_note.js is gone", (status, b"data-design-kit-outline" in ask(headers["Location"] or "/")[2], ask("/_note.js")[0]), (303, False, 404))
for path, name, ctype in (("/_viewer.js", "viewer.js", "text/javascript; charset=utf-8"), ("/_viewer.css", "viewer.css", "text/css; charset=utf-8")):
    with open(os.path.join(here, name), "rb") as fh: want = fh.read()
    status, headers, body = ask(path)
    eq("%s is the plugin's file" % path, (status, headers["Content-Type"], body), (200, ctype, want))

def gallery(path):
    status, headers, body = ask(path)
    tags, _ = parsed(body)
    scripts = re.findall(r"<script[^>]*>(.*?)</script>", body.decode(), re.S)
    sha = base64.b64encode(hashlib.sha256(scripts[0].encode()).digest()).decode() if scripts else ""
    frames = [a for t, a in tags if t == "iframe"]
    eq("the gallery is at %s" % path, (status, b"<title>design-kit gallery</title>" in body, len(frames) >= 4, headers["Cross-Origin-Opener-Policy"]), (200, True, True, "same-origin"))
    eq("%s: every thumbnail carries sandbox and a framed /_c/ src" % path, [a for a in frames if a.get("sandbox") != "allow-scripts" or not re.match(r"/_c/[\w-]{22}\.[\w-]+/", a.get("src", ""))], [])
    eq("%s: no thumbnail takes Tab" % path, [a for a in frames if "inert" not in a or a.get("tabindex") != "-1"], [])
    eq("%s: its icon is one its policy allows, so no browser asks for /favicon.ico" % path, [a for t, a in tags if t == "link"], [{"rel": "icon", "href": "data:,"}])
    eq("%s: a thumbnail's src is its page" % path, {ask(a["src"], Sec_Fetch_Dest="iframe")[0] for a in frames}, {200})
    eq("%s: the policy allows its one inline script by its SHA-256" % path, (len(scripts), headers["Content-Security-Policy"]), (1, m.isolate.gallery_policy(host, sha)))
    eq("%s: no unsafe-inline in its script-src" % path, re.findall(r"script-src ([^;]*)", headers["Content-Security-Policy"] or ""), ["'sha256-%s'" % sha])
    eq("%s: a card's link opens a page of any name" % path, [viewed(a["href"]) for t, a in tags if t == "a" and a.get("class") == "card" and "q%22" in a["href"]], [odd.replace('"', "&quot;").replace("<", "&lt;").replace(">", "&gt;")])
    said("the gallery carries its filter, labelled, at %s" % path, [(t, a) for t, a in tags if (t, a.get("for"), a.get("id")) in (("label", "filter", None), ("input", None, "filter"), ("p", None, "nomatch"))], [("label", {"for": "filter"}), ("input", {"type": "search", "id": "filter", "autocomplete": "off", "spellcheck": "false"}), ("p", {"id": "nomatch", "class": "empty", "role": "status"})])
    said("%s: each card carries its title and path as data, escaped" % path, [(a.get("data-title"), a.get("data-path")) for t, a in tags if t == "a" and a.get("class") == "card" and "q%22" in a["href"]], [('<b> & "two"', 'decks/q"<b>.html')])
for path in ("/", "/index.html", "/_gallery"):
    gallery(path)
said("the filter's script writes text only and never pushes history", ([w for w in ("innerHTML", "outerHTML", "insertAdjacentHTML", "document.write", "pushState") if w in m.FILTER_JS], "replaceState" in m.FILTER_JS), ([], True))
os.makedirs(os.path.join(root, "<u>dir"))
with open(os.path.join(root, "<u>dir", "<u>file.html"), "w") as fh: fh.write("<title>&lt;u&gt;title</title>")
with open(os.path.join(root, "workshop.json"), "w") as fh: json.dump({"scratch": {"slug": "<u>slug", "kept": True}}, fh)
body = ask("/_gallery")[2].decode()
eq("a folder, a file, a title and a flow step holding markup are text in the gallery", ("<u>" in body, [html.escape(w) in body for w in ("<u>dir", "<u>dir/<u>file.html", "<u>title", "<u>slug")]), (False, [True] * 4))
for name in ("<u>dir/<u>file.html", "workshop.json"): os.unlink(os.path.join(root, name))
os.rmdir(os.path.join(root, "<u>dir"))
eq("HEAD of the gallery answers its headers", [(ask(p, "HEAD")[0], ask(p, "HEAD")[1]["Content-Length"]) for p in ("/", "/_gallery")], [(200, str(len(ask("/")[2])))] * 2)
os.symlink("gone.html", os.path.join(root, "decks", "dangling.html"))
unnamed = os.path.join(os.fsencode(root), b"decks", b"un\xffutf8.html")
with open(unnamed, "wb") as fh: fh.write(b"<title>unutf8</title>")
def listed(path):
    try: status, _, body = ask(path)
    except (OSError, http.client.HTTPException) as exc: return repr(exc)
    return status, b"dangling" in body, b"unutf8" in body
eq("a page link with no file and a name that is not UTF-8 are left out of a gallery that answers", [listed(p) for p in ("/_gallery", "/_index.json")], [(200, False, False)] * 2)
os.unlink(os.path.join(root, "decks", "dangling.html")); os.unlink(unnamed)
def flowed(planted):
    with open(os.path.join(root, "workshop.json"), "w") as fh: fh.write(planted)
    try: status, _, body = ask("/_gallery")
    except (OSError, http.client.HTTPException) as exc: return repr(exc)
    finally: os.unlink(os.path.join(root, "workshop.json"))
    return status, b'class="flow"' in body
eq("a workshop.json value that is not an object, or nested past the parser, reads as nothing recorded, in a gallery that answers", [flowed(p) for p in ("[]", '{"system": "x", "board": "x", "scratch": 5, "artifacts": ["x", 3], "deck": []}', "[" * 200000)], [(200, False)] * 3)
with open(os.path.join(root, "index.html"), "w") as fh: fh.write("<h1>mine</h1>")
eq("with an index.html in the docroot / is that page", [viewed(p) for p in ("/", "/index.html")], ["index.html"] * 2)
gallery("/_gallery")
os.unlink(os.path.join(root, "index.html"))
# a framed GET holds the page's own part until /_sized names its path (the frame's parent passes on that the frame has a size), FRAME_WAIT_S at most
import threading, time
def framed_in(ping):
    src, done = json.loads(ask("/_page?page=" + page)[2])["src"], threading.Event()
    def pinger():
        while not done.wait(0.02):
            ask("/_sized?p=" + quote(src, safe=""))
    if ping: threading.Thread(target=pinger, daemon=True).start()
    start = time.monotonic(); status, _, body = ask(src, Sec_Fetch_Dest="iframe"); took = time.monotonic() - start
    done.set()
    return status, body.endswith(b"</html>"), took
def from_gallery():
    src = json.loads(ask("/_page?page=" + page)[2])["src"]
    start = time.monotonic(); status, _, _ = ask(src, Sec_Fetch_Dest="iframe", Referer="http://127.0.0.1:%d/_gallery" % port)
    return status, time.monotonic() - start
held, freed, thumb = framed_in(False), framed_in(True), from_gallery()
said("a framed page's own part waits for its frame's size, and no longer than FRAME_WAIT_S", (held[:2], m.FRAME_WAIT_S * 0.9 <= held[2] < m.FRAME_WAIT_S + 1), ((200, True), True))
said("/_sized naming the page's path sends the rest at once, after the floor", (freed[:2], m.FRAME_FLOOR_S * 0.9 <= freed[2] < m.FRAME_WAIT_S * 0.7), ((200, True), True))
said("a gallery thumbnail is held the floor alone: held thumbnails would take the connections its /_sized needs", (thumb[0], thumb[1] < m.FRAME_WAIT_S * 0.7), (200, True))
said("/_sized naming nothing that waits answers 204", ask("/_sized?p=/nothing")[0], 204)
print("\n".join(failed), end="\n" if failed else "")
sys.exit(1 if failed else 0)
PY
rm -rf "$tmp/motion" "$tmp/decks/q\"<b>.html"
idx="$(curl -s "http://127.0.0.1:$port/_index.json")"
case "$idx" in *'"path": "decks/a.html"'*) ;; *) echo "FAIL: _index.json: $idx"; exit 1 ;; esac
# /_events says reload at a page added, removed or retitled, else a card line for each page that moved; with ?page= reload at a change of that page or of a file in its own folder alone, and gone when its file is deleted
python3 - "$here" "$tmp" "$port" <<'PY' || exit 1
import http.client, importlib.util, json, os, sys, threading, time
from urllib.parse import quote, unquote
here, root, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
spec = importlib.util.spec_from_file_location("dkserve", here + "/serve.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
said, bursts, failed = {}, {}, []  # bursts: said, a list for each burst
WAIT_S = float(os.environ.get("BROWSER_TEST_WAIT_S") or 30)  # the most a wait for what must come lasts
def eq(claim, got, want):
    if got != want:
        failed.append(claim)
        print("FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
def put(name, body, like=None):
    """Saves a file in one step; like: keeps that mtime, in ns."""
    path = os.path.join(root, name)
    tmp = os.path.join(os.path.dirname(path), ".put")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(tmp, "w") as fh: fh.write(body)
    if like: os.utime(tmp, ns=(like, like))
    os.replace(tmp, path)
def answer(query=""):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
    con.request("GET", "/_events" + query)
    return con.getresponse()
def listen(page=None, then=None):
    r, said[page] = answer("" if page is None else "?page=" + quote(page, safe="")), []
    bursts[page] = []
    eq("%s has a stream" % page, (r.status, r.headers["Content-Type"]), (200, "text/event-stream"))
    def read():
        rest = b""
        for got in iter(lambda: r.read1(65536), b""):  # what the server wrote at once, a burst's lines, comes in one read
            *lines, rest = (rest + got).split(b"\n")
            burst = [line[6:].decode().strip() for line in lines if line.startswith(b"data: ")]
            if burst:
                said[page] += burst
                bursts[page].append(burst)
                if then: then()
    threading.Thread(target=read, daemon=True).start()
def heard(*first, more=0.0):
    """What each stream that said anything said, more seconds after each of first did."""
    until = time.monotonic() + WAIT_S
    while time.monotonic() < until and not all(said[p] for p in first): time.sleep(0.05)
    time.sleep(more)
    got = {p: said[p][:] for p in said if said[p]}
    for p in said: del said[p][:], bursts[p][:]
    return got
TWO_POLLS = 1.6
def at_once(*files):
    """Saves these (name, body) as near one another as two renames go; the seconds that took."""
    for i, (name, body) in enumerate(files):
        with open(os.path.join(root, ".put%d" % i), "w") as fh: fh.write(body)
    began = time.monotonic()
    for i, (name, _) in enumerate(files): os.replace(os.path.join(root, ".put%d" % i), os.path.join(root, name))
    return time.monotonic() - began

for name in ("decks/b.html", "motion/x/index.html", "motion/x/other.html", "motion/x/style.css", "motion/x/sub/n.js", "motion/y/index.html", "decks/ino.html", "decks/size.html", "decks/time.html"):
    put(name, "<html><body>saved</body></html>")
for page in (None, "decks/a.html", "decks/b.html", "motion/x/index.html", "motion/y/index.html", "decks/ino.html", "decks/size.html", "decks/time.html"):
    listen(page)
heard(more=TWO_POLLS)
for name in ("decks/b.html", "motion/x/.put.css", "motion/x/.d/n.js", "motion/x/other.html"):
    put(name, "<html><body>changed</body></html>")
got = heard(None, "decks/b.html", more=TWO_POLLS)
eq("a save reaches the page's own stream, once, and the gallery's as one card line a saved page", (got.pop("decks/b.html", None), got.pop(None, None)), (["reload"], ["card decks/b.html", "card motion/x/other.html"]))
eq("saving another page sends nothing on this page's stream, in its own folder too, nor does a dot file there", got, {})
put("motion/x/style.css", "i {}")
eq("saving motion/x/style.css reloads motion/x/index.html only, and refreshes the cards of motion/x's pages", heard(None, "motion/x/index.html", more=TWO_POLLS), {None: ["card motion/x/index.html", "card motion/x/other.html"], "motion/x/index.html": ["reload"]})
stat_of = lambda name: os.stat(os.path.join(root, "decks", name + ".html"))
was = {name: stat_of(name) for name in ("ino", "size", "time")}
put("decks/ino.html", "<html><body>again</body></html>", like=was["ino"].st_mtime_ns)
eq("the inode alone moved", [getattr(stat_of("ino"), k) == getattr(was["ino"], k) for k in ("st_ino", "st_size", "st_mtime_ns")], [False, True, True])
with open(os.path.join(root, "decks/size.html"), "a") as fh: fh.write(" ")
os.utime(fh.name, ns=(was["size"].st_mtime_ns,) * 2)
os.utime(os.path.join(root, "decks/time.html"), ns=(was["time"].st_mtime_ns + 1000,) * 2)
put("motion/x/sub/n.js", "1")
os.unlink(os.path.join(root, "decks/b.html"))
got = heard("decks/ino.html", "decks/size.html", "decks/time.html", "motion/x/index.html", "decks/b.html")
got.pop(None, None)
eq("an inode, a size or an mtime alone, and a file below the page's own folder, is a change; a deleted file is gone", {page: lines[-1] for page, lines in got.items()},
   {"decks/ino.html": "reload", "decks/size.html": "reload", "decks/time.html": "reload", "motion/x/index.html": "reload", "decks/b.html": "gone"})
put("decks/b.html", "<html><body>back</body></html>")
eq("a page that returns reloads, after one gone", heard("decks/b.html").get("decks/b.html"), ["reload"])
heard(more=TWO_POLLS)  # the gallery may tell b.html's return after b.html's own stream did; heard here, it cannot join the next burst
put("motion/x/logo.svg", "<svg/>", like=10 ** 18)
eq("a file copied into a page's own folder with an older mtime reloads that page and refreshes its folder's cards", heard("motion/x/index.html", None, more=TWO_POLLS), {"motion/x/index.html": ["reload"], None: ["card motion/x/index.html", "card motion/x/other.html"]})
# spec 1-3: one event a burst, QUIET_S after its last change; the gallery reloads whole only for a page added, removed or retitled
put("artifacts/a.html", "<title>A</title><p>a</p>"); put("artifacts/b.html", "<title>B</title><p>b</p>")
for name in ("artifacts/a.html", "artifacts/b.html"):
    listen(name)
heard(more=TWO_POLLS)
put("artifacts/a.html", "<title>A</title><p>saved</p>")
eq("a save of artifacts/a.html is one reload on its own stream and one card line on the gallery's, and nothing on artifacts/b.html's (spec 1)",
   heard(None, "artifacts/a.html", more=TWO_POLLS), {None: ["card artifacts/a.html"], "artifacts/a.html": ["reload"]})
told = []
for change in (lambda: put("artifacts/c.html", "<title>C</title>"), lambda: put("artifacts/b.html", "<title>B again</title><p>b</p>"), lambda: os.unlink(os.path.join(root, "artifacts/c.html"))):
    change()
    told.append(heard(None, more=TWO_POLLS).get(None))
eq("a page added, retitled or removed reloads the gallery whole, once (spec 2)", told, [["reload"]] * 3)
step = lambda ws: put("workshop.json", json.dumps(ws))
step({"system": {"stamp": "aaaaaaaaaaaa"}}); told = [heard(None, more=TWO_POLLS).get(None)]
step({"system": {"stamp": "bbbbbbbbbbbb"}}); told.append(heard(None, more=TWO_POLLS).get(None))
step({"system": {"stamp": "bbbbbbbbbbbb"}, "brief": "b"}); told.append(heard(more=TWO_POLLS).get(None))
for n in range(5):  # changes under QUIET_S apart are one burst: a machine that stalled between these two proves nothing, so they are made again
    took = at_once(("artifacts/a.html", "<title>A</title><p>with a step %d</p>" % n), ("workshop.json", json.dumps({"system": {"stamp": "bbbbbbbbbbbb"}, "deck": {"file": "decks/a.html"}})))
    until = time.monotonic() + WAIT_S
    while time.monotonic() < until and not said[None]: time.sleep(0.05)
    time.sleep(TWO_POLLS)
    spoke = bursts[None][:]
    heard()
    if took < m.POLL_S: break
    step({"system": {"stamp": "bbbbbbbbbbbb"}, "brief": "b"}); heard(None, more=TWO_POLLS)
told += [spoke[0] if spoke else None, spoke[1:] or None]
claim = "a workshop step the strip shows is told as one flow line, not a reload"
eq(claim, told, [["flow"], ["flow"], None, ["card artifacts/a.html", "flow"], None])
if claim not in failed: print("ok: " + claim, flush=True)
reads, drawn = [], m._flow_html
m._flow_html = lambda r: (reads.append(r), drawn(r))[1]
for _ in range(3):
    m.gallery_now(root); time.sleep(m.POLL_S)
step({"system": {"stamp": "cccccccccccc"}}); m.gallery_now(root)
m._flow_html = drawn
eq("the gallery's stream reads the strip's files once while they stay as they are, and again once one moved", len(reads), 2)
full = "<!doctype html><title>burst</title>" + "".join("<p>part %d of a page written in place</p>" % i for i in range(40))
put("artifacts/burst.html", "<title>burst</title>")
framed_then = []
def frames_it():
    """What a viewer frames the moment its stream speaks: the page /_page names, the in-frame client taken out."""
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=5); con.request("GET", "/_page?page=artifacts/burst.html")
    src = json.loads(con.getresponse().read())["src"]
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=5); con.request("GET", src, headers={"Sec-Fetch-Dest": "iframe"})
    framed_then.append((time.monotonic(), con.getresponse().read().replace(m.FRAME_TAG, b"")))
listen("artifacts/burst.html", then=frames_it)
heard(more=TWO_POLLS)
with open(os.path.join(root, "artifacts/burst.html"), "w") as fh:  # in place, as an editor that does not rename writes
    for i in range(5):
        if i:
            time.sleep(0.05)
        fh.write(full[i * len(full) // 5:(i + 1) * len(full) // 5]); fh.flush()
    last = time.monotonic()
eq("five writes 50 ms apart are one reload, sent 300 ms or more after the last, and what it frames is the whole page (spec 3)",
   (heard("artifacts/burst.html", more=TWO_POLLS).get("artifacts/burst.html"), [(t - last >= m.QUIET_S, body == full.encode()) for t, body in framed_then]), (["reload"], [(True, True)]))
put("artifacts/busy.html", "<title>busy</title><p>0</p>")
listen("artifacts/busy.html")
heard(more=TWO_POLLS)
writing = threading.Event()
def rewrite():
    n = 0
    while not writing.wait(0.1):
        n += 1
        put("artifacts/busy.html", "<title>busy</title><p>%d</p>" % n)
first = time.monotonic()
put("artifacts/busy.html", "<title>busy</title><p>first</p>")
writer = threading.Thread(target=rewrite, daemon=True); writer.start()
while time.monotonic() < first + 6 and not said["artifacts/busy.html"]: time.sleep(0.02)
spoke = time.monotonic() - first if said["artifacts/busy.html"] else None
writing.set(); writer.join()
heard(more=TWO_POLLS)
eq("a page rewritten every 100 ms is told a reload within %.1f s of its first change, while the writes go on (it spoke after %s s)" % (m.BURST_MAX_S + 0.5, spoke and round(spoke, 2)),
   spoke is not None and spoke <= m.BURST_MAX_S + 0.5, True)
# a look that takes longer than QUIET_S, on a slow machine, sees nothing of what changed behind it: it is no quiet, so the burst goes on
# (QUIET_S 2 s for it, so a machine that stalls between two looks does not end the burst by itself)
slow, looks, over, kept_m = [], [], [], (m.gallery_now, m.QUIET_S, m.BURST_MAX_S)
def slow_look(_):
    """The gallery as it is told: look 1 the start, 2 a page saved, 3 the same but longer than QUIET_S, 4 on the strip moved too; once over, the stream's end."""
    if over: raise ConnectionResetError
    looks.append(1)
    if len(looks) == 3: time.sleep(m.QUIET_S + 0.5)
    return {"p.html": ("P", min(len(looks), 2), 0)}, "strip" if len(looks) > 3 else ""
class Slow(m.Handler): pass
Slow.root, Slow.state = root, {"version": 0, "last": time.monotonic(), "streams": 0}
m.gallery_now, m.QUIET_S, m.BURST_MAX_S = slow_look, 2.0, 60.0
try:
    server = m.ThreadingHTTPServer(("127.0.0.1", 0), Slow); threading.Thread(target=server.serve_forever, daemon=True).start()
    con = http.client.HTTPConnection("127.0.0.1", server.server_port, timeout=WAIT_S); con.request("GET", "/_events")
    r, until = con.getresponse(), time.monotonic() + WAIT_S
    while b"flow" not in b"".join(slow) and time.monotonic() < until:
        slow.append(r.read1(65536))
    over.append(1)
    r.close()
    while Slow.state["streams"] and time.monotonic() < until + WAIT_S: time.sleep(0.05)  # gone before what it reads is the module's own again
finally:
    m.gallery_now, m.QUIET_S, m.BURST_MAX_S = kept_m
con.close(); server.shutdown(); server.server_close()
eq("a look slower than the quiet time does not end a burst: its card and flow lines still come together", [[line for line in got.decode().split("\n") if line.startswith("data: ")] for got in slow if b"data: " in got], [["data: card p.html", "data: flow"]])
class Racing(m.Handler):
    def _page_file(self, page):
        found = super()._page_file(page)
        if found: os.unlink(found)  # the page goes between the check and the first look
        return found
Racing.root, Racing.state = root, {"version": 0, "last": time.monotonic(), "streams": 0}
put("decks/racing.html", "<p>r</p>")
racing = m.ThreadingHTTPServer(("127.0.0.1", 0), Racing); threading.Thread(target=racing.serve_forever, daemon=True).start()
con = http.client.HTTPConnection("127.0.0.1", racing.server_port, timeout=5); con.request("GET", "/_events?page=decks/racing.html")
try: got = con.getresponse().status
except (OSError, http.client.HTTPException) as exc: got = repr(exc)
con.close(); racing.shutdown(); racing.server_close()
eq("a page deleted between the check and the first look is 404, not a stream that never says gone", got, 404)
eq("no stream for what is not a page", {q: answer(q).status for q in ("?page=decks/none.html", "?page=", "?page=motion/x", "?page=motion/x/style.css", "?page=../serve.py", "?page=/decks/a.html")}, dict.fromkeys(("?page=decks/none.html", "?page=", "?page=motion/x", "?page=motion/x/style.css", "?page=../serve.py", "?page=/decks/a.html"), 404))
walked, walk = [], os.walk
m.os.walk = lambda top, *rest, **more: (walked.append(os.path.relpath(top, root)), walk(top, *rest, **more))[1]  # Python 3.8's walk calls itself, positionally, for each folder below
m.page_state(root, "decks/a.html"); m.page_state(root, "reviews/r.html")
eq("a page with no folder of its own walks nothing", walked, [])
m.page_state(root, "motion/x/index.html")
eq("a page with one walks that folder alone", [p for p in walked if not p.startswith("motion/x/")], ["motion/x"])
odd = "decks/ev\ndata: reload %25.html"
put(odd, "<p>1</p>")
heard(None, more=TWO_POLLS)
put(odd, "<p>2</p>")
time.sleep(TWO_POLLS + 0.5)
lines = said[None][:]
claim = "a file name holding a line break is one percent-encoded card line on the gallery's stream"
eq(claim, [(line.startswith("card "), "\n" in line, unquote(line[5:])) for line in lines], [(True, False, odd)])
if claim not in failed: print("ok: " + claim, flush=True)
os.unlink(os.path.join(root, odd))
claim = "node_modules under the docroot is never walked"
put("film/nm/index.html", "<title>film</title>"); put("film/nm/node_modules/pkg/index.html", "<title>dep</title>")
listen("film/nm/index.html")
heard(more=TWO_POLLS)
put("film/nm/node_modules/pkg/index.html", "<title>dep</title><p>changed</p>"); put("film/nm/node_modules/pkg/dep.js", "1")
got = heard(more=TWO_POLLS)
con = http.client.HTTPConnection("127.0.0.1", port, timeout=5); con.request("GET", "/_index.json")
eq(claim, (got, [p["path"] for p in json.loads(con.getresponse().read()) if p["path"].startswith("film/")]), ({}, ["film/nm/index.html"]))
if claim not in failed: print("ok: " + claim, flush=True)
sys.exit(1 if failed else 0)
PY
rm -rf "$tmp/motion" "$tmp/film" "$tmp/decks/ino.html" "$tmp/decks/size.html" "$tmp/decks/time.html"
echo "OUTSIDE" > "$tmp.outside.txt"
for probe in "/../$(basename "$tmp").outside.txt" "/%2e%2e/$(basename "$tmp").outside.txt" "/../../etc/passwd"; do
  curl -s --path-as-is "http://127.0.0.1:$port$probe" | grep -qE "OUTSIDE|root:" && { echo "FAIL: path traversal via $probe"; exit 1; }
done
rm -f "$tmp.outside.txt"
# never served: hidden files, auth/, state files, version ledgers, directory listings
mkdir -p "$tmp/auth" "$tmp/artifacts/.versions/a" "$tmp/shots"
echo '{"cookies":[{"value":"SECRET"}]}' > "$tmp/auth/walk.json"
echo '{"s":"SECRET"}' | tee "$tmp/workshop.json.bad" "$tmp/workshop.json.bad.1" "$tmp/workshop.json.bad.99" > "$tmp/workshop.json"; echo '{"s":"SECRET"}' > "$tmp/usage.jsonl"
echo '<p>SECRET</p>' > "$tmp/artifacts/.versions/a/v1.html"; echo '{"s":"SECRET"}' | tee "$tmp/artifacts/a.versions.json.bad" "$tmp/artifacts/a.versions.json.bad.1" > "$tmp/artifacts/a.versions.json"
printf 'PNG' > "$tmp/shots/one.png"; echo 'SECRET' | tee "$tmp/.notes-cursor" "$tmp/.notes-cursor.bad" > "$tmp/.preview.key"
# never_served <path> <leak>: 404 with no body for GET and HEAD, origin-form and absolute-form (http://x//auth/... was 200 once)
never_served() {
  local t c
  for t in "$1" "http://x$1" "http://x/$1"; do
    c="$(curl -s -o "$tmp/.resp" -w '%{http_code}' --request-target "$t" "http://127.0.0.1:$port/")"
    [ "$c" = 404 ] || { echo "FAIL: GET $t should be 404, got $c"; exit 1; }
    grep -q "$2" "$tmp/.resp" && { echo "FAIL: GET $t leaked its content"; exit 1; }
  done
  for t in "$1" "http://x$1" "http://x/$1"; do
    c="$(curl -s -I -o /dev/null -w '%{http_code}' --request-target "$t" "http://127.0.0.1:$port/")"
    [ "$c" = 404 ] || { echo "FAIL: HEAD $t should be 404, got $c"; exit 1; }
  done
}
for probe in /auth/walk.json /auth/ /AUTH/walk.json /workshop.json /workshop.json.bad /workshop.json.bad.1 /workshop.json.bad.99 /usage.jsonl /.preview.pid /.preview.url /.preview.key /.notes-cursor /.notes-cursor.bad /artifacts/.versions/a/v1.html /artifacts/a.versions.json /artifacts/a.versions.json.bad /artifacts/a.versions.json.bad.1 /shots/ /decks/; do
  never_served "$probe" "SECRET\|one.png"
done
[ "$(curl -s "http://127.0.0.1:$port/shots/one.png")" = PNG ] || { echo "FAIL: an ordinary asset is no longer served"; exit 1; }
# /_decision: loopback + header + size + JSON, append-only; a row holds what picks.py keeps (its bounds: picks.test.sh) and the server's own prompt
post() { curl -s -o "$tmp/.resp" -w '%{http_code}' -X POST "$@" "http://127.0.0.1:$port/_decision"; }
# with_cid <object>: it with a cid no other send holds
with_cid() { printf '{"cid":"%04x%04x%04x%04x",%s' $RANDOM $RANDOM $RANDOM $RANDOM "${1#\{}"; }
c="$(post -H 'X-Design-Kit-Decision: 1' -H 'Content-Type: application/json' --data '{"cid":"00000000000000f1","board":"a.html","picked":1,"knobs":{"all":{"hue":400,"evil":"x"}},"text":{"1":{"h1":{"was":"Old","now":"New","evil":"x"}}},"prompt":"POSTED","evil":"x","v":9,"ts":"x","consumed":true}')"
[ "$c" = 200 ] || { echo "FAIL: decision accept http $c: $(cat "$tmp/.resp")"; exit 1; }
python3 - "$tmp/decisions.jsonl" <<'PY' || { echo "FAIL: posted prompt never stored, every other field as picks.py keeps it: $(cat "$tmp/decisions.jsonl" 2>/dev/null)"; exit 1; }
import json, re, sys
row = json.loads(open(sys.argv[1], encoding="utf-8").read())
assert re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", row.pop("ts")), row
assert row == {"v": 2, "cid": "00000000000000f1", "board": "a.html", "picked": 1, "knobs": {"all": {"hue": 360}}, "text": {"1": {"h1": {"was": "Old", "now": "New"}}},
               "prompt": "From the design board \"a.html\", implement artboard 1. Update design-kit in this session to read adjustments and text edits.", "consumed": False}, row
PY
c="$(post -H 'Content-Type: application/json' --data '{"board":"a.html"}')"; [ "$c" = 403 ] || { echo "FAIL: missing header should be 403, got $c"; exit 1; }
big="$(python3 -c 'print("{\"board\":\"a.html\",\"prompt\":\"" + "x"*70000 + "\"}")')"
c="$(post -H 'X-Design-Kit-Decision: 1' --data "$big")"; [ "$c" = 413 ] || { echo "FAIL: a 70 KiB pick should be 413, got $c"; exit 1; }
c="$(post -H 'X-Design-Kit-Decision: 1' --data 'not json')"; [ "$c" = 400 ] || { echo "FAIL: bad json should be 400, got $c"; exit 1; }
c="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'X-Design-Kit-Decision: 1' --data '{}' "http://127.0.0.1:$port/decks/a.html")"; [ "$c" = 501 ] || { echo "FAIL: POST elsewhere should be 501, got $c"; exit 1; }
ok_body='{"board":"a.html","picked":2,"prompt":"planted"}'
c="$(post -H 'X-Design-Kit-Decision: 1' -H 'Host: attacker.example' --data "$ok_body")"; [ "$c" = 403 ] || { echo "FAIL: a foreign Host should be 403, got $c"; exit 1; }
c="$(post -H 'X-Design-Kit-Decision: 1' -H 'Origin: http://attacker.example' --data "$ok_body")"; [ "$c" = 403 ] || { echo "FAIL: a foreign Origin should be 403, got $c"; exit 1; }
c="$(post -H 'X-Design-Kit-Decision: 1' -H "Origin: http://127.0.0.1:$port" --data "$(with_cid '{"board":"a.html","picked":3}')")"; [ "$c" = 200 ] || { echo "FAIL: the page's own Origin should be 200, got $c"; exit 1; }
c="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'X-Design-Kit-Decision: 1' --data "$(with_cid '{"board":"a.html","picked":4}')" "http://localhost:$port/_decision")"; [ "$c" = 200 ] || { echo "FAIL: localhost should be 200, got $c"; exit 1; }
c="$(post -H 'X-Design-Kit-Decision: 1' --data "$(with_cid '{"board":"a\ud83d.html","picked":5}')")"
[ "$c" = 400 ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["recorded"] is False and d["error"].startswith("board must be"), d' "$tmp/.resp" \
  || { echo "FAIL: a board picks.py refuses should be 400 with its reason, got $c: $(head -c 200 "$tmp/.resp")"; exit 1; }
[ "$(wc -l < "$tmp/decisions.jsonl" | tr -d ' ')" = 3 ] || { echo "FAIL: rejected posts must not append"; exit 1; }
fits="$(python3 -c 'import json; print(json.dumps({"cid": "00000000000000f2", "board": "a.html", "picked": 2, "text": {"1": {"h1:%d" % i: {"was": "w" * 295, "now": "n" * 295} for i in range(100)}}}))')"
[ "${#fits}" -ge 61440 ] || { echo "FAIL: the big pick is under 60 KiB: ${#fits}"; exit 1; }
c="$(post -H 'X-Design-Kit-Decision: 1' --data "$fits")"
[ "$c" = 200 ] && tail -n 1 "$tmp/decisions.jsonl" | python3 -c 'import json,sys; t=json.load(sys.stdin)["text"]["1"]; assert len(t) == 100 and all(e == {"was": "w" * 295, "now": "n" * 295} for e in t.values())' \
  || { echo "FAIL: a 60 KiB pick should be recorded whole, got $c: $(head -c 200 "$tmp/.resp")"; exit 1; }
never_served /decisions.jsonl '"picked"'

# /_note: /_decision's guards with its own header; every field clamped, unknown keys dropped; notes.jsonl never served
npost() { curl -s -o "$tmp/.resp" -w '%{http_code}' -X POST "$@" "http://127.0.0.1:$port/_note"; }
nbody="$(python3 -c '
import json
b = {"page": "/decks/a.html?x=1", "text": "y" * 2500, "evil": "dropped", "status": "addressed", "cid": "0123456789abcdef",
     "anchor": {"selector": "s" * 600, "tag": "t" * 40, "text": "z" * 300, "rect": {"x": 1.4, "y": "2", "w": 3, "h": 7}, "more": 1},
     "context": {"viewport": {"w": 800, "h": 600}, "theme": "d" * 30, "console": ["e%d" % i + "c" * 400 for i in range(7)] + [5], "x": 1}}
print(json.dumps(b).replace("\"h\": 7", "\"h\": Infinity"))')"
c="$(npost -H 'X-Design-Kit-Note: 1' -H 'Content-Type: application/json' --data "$nbody")"
[ "$c" = 200 ] || { echo "FAIL: note accept http $c: $(cat "$tmp/.resp")"; exit 1; }
c="$(npost -H 'X-Design-Kit-Note: 1' -H "Origin: http://127.0.0.1:$port" --data '{"cid":"00000000000000f3","page":"/decks/a.html","text":"page note","anchor":"no"}')"
[ "$c" = 200 ] || { echo "FAIL: a page note from the page's own Origin should be 200, got $c"; exit 1; }
python3 - "$tmp/notes.jsonl" <<'PY' || { echo "FAIL: notes.jsonl rows: $(cat "$tmp/notes.jsonl" 2>/dev/null)"; exit 1; }
import json, re, sys
a, b = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8")]
assert set(a) == set(b) == {"id", "ts", "cid", "page", "kind", "anchor", "text", "context", "status", "reply"}, (sorted(a), sorted(b))
assert (a["cid"], b["cid"]) == ("0123456789abcdef", "00000000000000f3"), (a["cid"], b["cid"])
assert re.fullmatch(r"[0-9a-f]{8}", a["id"]) and a["id"] != b["id"], (a["id"], b["id"])
assert re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", a["ts"]), a["ts"]
assert (a["page"], a["kind"], a["status"], a["reply"]) == ("decks/a.html", "note", "open", ""), a
assert len(a["text"]) == 2000
an = a["anchor"]
assert set(an) == {"selector", "tag", "text", "rect"} and (len(an["selector"]), len(an["tag"]), len(an["text"])) == (512, 32, 200), an
assert an["rect"] == {"x": 1, "y": 0, "w": 3, "h": 0}, an["rect"]
cx = a["context"]
assert set(cx) == {"viewport", "theme", "console"} and cx["viewport"] == {"w": 800, "h": 600} and len(cx["theme"]) == 16, cx
assert len(cx["console"]) == 5 and all(len(s) == 300 for s in cx["console"]) and cx["console"][0].startswith("e2"), cx["console"]
assert b["anchor"] is None and b["text"] == "page note", b
PY
c="$(npost -H 'Content-Type: application/json' --data '{"text":"x"}')"; [ "$c" = 403 ] || { echo "FAIL: a note without X-Design-Kit-Note should be 403, got $c"; exit 1; }
c="$(npost -H 'X-Design-Kit-Decision: 1' --data '{"text":"x"}')"; [ "$c" = 403 ] || { echo "FAIL: the decision header must not open /_note, got $c"; exit 1; }
c="$(npost -H 'X-Design-Kit-Note: 1' -H 'Host: attacker.example' --data '{"text":"x"}')"; [ "$c" = 403 ] || { echo "FAIL: a note with a foreign Host should be 403, got $c"; exit 1; }
c="$(npost -H 'X-Design-Kit-Note: 1' -H 'Origin: http://attacker.example' --data '{"text":"x"}')"; [ "$c" = 403 ] || { echo "FAIL: a note with a foreign Origin should be 403, got $c"; exit 1; }
big="$(python3 -c 'print("{\"text\":\"" + "x"*9216 + "\"}")')"
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$big")"; [ "$c" = 413 ] || { echo "FAIL: a 9 KiB note should be 413, got $c"; exit 1; }
c="$(npost -H 'X-Design-Kit-Note: 1' --data 'not json')"; [ "$c" = 400 ] || { echo "FAIL: a non-JSON note should be 400, got $c"; exit 1; }
c="$(npost -H 'X-Design-Kit-Note: 1' --data '["a list"]')"; [ "$c" = 400 ] || { echo "FAIL: a note that is not a JSON object should be 400, got $c"; exit 1; }
[ "$(wc -l < "$tmp/notes.jsonl" | tr -d ' ')" = 2 ] || { echo "FAIL: rejected notes must not append"; exit 1; }
never_served /notes.jsonl '"kind"'
# GET /_notes?page=: that page's rows, from this machine's own address only
c="$(curl -s -o "$tmp/.resp" -w '%{http_code}' "http://127.0.0.1:$port/_notes?page=%2Fdecks%2Fa.html")"
[ "$c" = 200 ] && python3 -c 'import json,sys; r=json.load(open(sys.argv[1])); assert [x["text"][:4] for x in r] == ["yyyy", "page"], r' "$tmp/.resp" \
  || { echo "FAIL: /_notes for decks/a.html: $c $(head -c 300 "$tmp/.resp")"; exit 1; }
[ "$(curl -s "http://127.0.0.1:$port/_notes?page=decks/b.html" | tr -d ' \n')" = "[]" ] || { echo "FAIL: /_notes leaked another page's rows"; exit 1; }
c="$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: attacker.example' "http://127.0.0.1:$port/_notes?page=decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: /_notes with a foreign Host should be 403, got $c"; exit 1; }
# a note needs text, as taskmaster's /_feedback does
for b in '{"context":{}}' '{"text":"   "}' '{"page":"/decks/a.html","anchor":{"selector":"h1"}}'; do
  c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid "$b")")"; [ "$c" = 400 ] && grep -q 'a note needs text' "$tmp/.resp" || { echo "FAIL: a note without text ($b) should be 400, got $c: $(cat "$tmp/.resp")"; exit 1; }
done
[ "$(wc -l < "$tmp/notes.jsonl" | tr -d ' ')" = 2 ] || { echo "FAIL: a note without text was recorded"; exit 1; }
# numbers clamp to +-1e7; NaN and Infinity read as 0
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"/decks/n.html","text":"big","anchor":{"selector":"p","rect":{"x":1e308,"y":-1e308,"w":3,"h":1e999}},"context":{"viewport":{"w":3e9,"h":NaN}}}')")"
[ "$c" = 200 ] && tail -n 1 "$tmp/notes.jsonl" | python3 -c 'import json,sys; r=json.load(sys.stdin); assert r["anchor"]["rect"]=={"x":10000000,"y":-10000000,"w":3,"h":0} and r["context"]["viewport"]=={"w":10000000,"h":0}, (r["anchor"]["rect"], r["context"]["viewport"])' \
  || { echo "FAIL: note numbers are not clamped to +-1e7 ($c): $(tail -n 1 "$tmp/notes.jsonl" | cut -c1-300)"; exit 1; }
# a folder's index page lists what was filed under the folder's own name too, and nothing else does
for p in motion/w motion/w/index.html motion/w/other.html motion/ww; do
  c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"/'"$p"'","text":"at '"$p"'"}')")"; [ "$c" = 200 ] || { echo "FAIL: a note on $p should be 200, got $c"; exit 1; }
done
for q in "motion/w/index.html=at motion/w,at motion/w/index.html" "motion/w/index.htm=at motion/w" "motion/w=at motion/w" "motion/w/other.html=at motion/w/other.html"; do
  got="$(curl -s "http://127.0.0.1:$port/_notes?page=/${q%%=*}" | python3 -c 'import json,sys; print(",".join(r["text"] for r in json.load(sys.stdin)))')"
  [ "$got" = "${q#*=}" ] || { echo "FAIL: /_notes for ${q%%=*}: got $got, want ${q#*=}"; exit 1; }
done
# a lone surrogate (a page slicing through an emoji) is stored as ?, and the post gets its answer
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"/decks/s\ud83d.html","text":"cut \ud83d","anchor":{"selector":"p\udc00","tag":"p\ud83d","text":"\ud83d","rect":{}},"context":{"theme":"\ud83d","console":["e\ud83d"]}}')")"
[ "$c" = 200 ] && tail -n 1 "$tmp/notes.jsonl" | python3 -c '
import json,sys
r=json.loads(sys.stdin.buffer.read().decode("utf-8")); a=r["anchor"]
assert (r["page"], r["text"], a["selector"], a["tag"], a["text"], r["context"]["theme"], r["context"]["console"]) == ("decks/s?.html", "cut ?", "p?", "p?", "?", "?", ["e?"]), r' \
  || { echo "FAIL: a note with a lone surrogate should be 200 and stored with ? ($c): $(tail -n 1 "$tmp/notes.jsonl" | cut -c1-200)"; exit 1; }
c="$(post -H 'X-Design-Kit-Decision: 1' --data "$(with_cid '{"board":"a.html","picked":1,"text":{"1":{"h1":{"was":"w\ud83d","now":"\udc00"}}}}')")"
[ "$c" = 200 ] && tail -n 1 "$tmp/decisions.jsonl" | python3 -c '
import json,sys
r=json.loads(sys.stdin.buffer.read().decode("utf-8"))
assert r["text"] == {"1": {"h1": {"was": "w?", "now": "?"}}}, r' \
  || { echo "FAIL: a text edit with a lone surrogate should be 200 and stored with ? ($c): $(tail -n 1 "$tmp/decisions.jsonl" | cut -c1-200)"; exit 1; }
deep="$(python3 -c 'print("[" * 8000)')"
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$deep")"; [ "$c" = 400 ] || { echo "FAIL: 8 KiB of nesting to /_note should be 400, got $c"; exit 1; }
deep="$(python3 -c 'print("[" * 65000)')"
c="$(post -H 'X-Design-Kit-Decision: 1' --data "$deep")"; [ "$c" = 400 ] || { echo "FAIL: 64 KiB of nesting to /_decision should be 400, got $c"; exit 1; }
# one row per cid, both routes: the same send answers the row on disk and writes nothing, only the last 50 rows count, the file's lock covers the search and the write
python3 - "$here/serve.py" "$tmp" "$port" <<'PY' || { echo "FAIL: one row per cid"; exit 1; }
import http.client, importlib.util, json, os, sys, threading, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
root, port = sys.argv[2], int(sys.argv[3])
A, B, C, NONE = "00000000000000aa", "00000000000000bb", "00000000000000cc", object()
bad = []
for route, header, name, lock, body, keys in (
        ("/_decision", "X-Design-Kit-Decision", "decisions.jsonl", ".decisions.lock", {"board": "a.html", "picked": 1}, {"recorded", "cid", "ts"}),
        ("/_note", "X-Design-Kit-Note", "notes.jsonl", ".notes.lock", {"page": "/decks/a.html", "text": "t"}, {"recorded", "id", "cid", "ts"})):
    path = os.path.join(root, name)
    def check(case, got, want):
        if got != want: bad.append("  %s %s: got %r, want %r" % (route, case, got, want))
    def send(cid):
        con = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
        con.request("POST", route, json.dumps(body if cid is NONE else dict(body, cid=cid)), {header: "1"})
        r = con.getresponse()
        return r.status, json.loads(r.read())
    def rows():
        with open(path, encoding="utf-8") as fh: return [json.loads(line) for line in fh]
    with open(path, "rb") as fh: kept = fh.read()
    n = len(rows())
    first = send(A); row = rows()[-1]
    check("a new cid is recorded", first, (200, {k: True if k == "recorded" else row.get(k) for k in keys}))
    check("the cid is stored", (row.get("cid"), len(rows())), (A, n + 1))
    check("one row per cid", (send(A), len(rows())), (first, n + 1))
    check("a new cid writes a second row", (send(B)[0], len(rows())), (200, n + 2))
    for cid in ("a" * 15, "a" * 17, "A" * 16, "g" * 16, "a" * 16 + "\n", "", 1234567890123456, False, [A], None, NONE):
        got = send(cid)
        check("cid %s is refused" % ("left out" if cid is NONE else repr(cid)), (got[0], got[1].get("error"), len(rows())), (400, "cid must be 16 of 0-9 a-f", n + 2))
    old = {"cid": C, "ts": "2001-01-01T00:00:00Z", "id": "0badc0de"}
    with open(path, "w", encoding="utf-8") as fh:
        for r in [old] + [{"cid": None}] * 49: fh.write(json.dumps(r) + "\n")
    check("the 50th row from the end answers its own ts", (send(C), len(rows())), ((200, {k: True if k == "recorded" else old[k] for k in keys}), 50))
    with open(path, "a", encoding="utf-8") as fh: fh.write('{"cid": null}\n')
    check("the 51st is not searched", (send(C)[0], len(rows())), (200, 52))
    got = []
    threads = [threading.Thread(target=lambda: got.append(send(A))) for _ in range(4)]
    with m.locked(os.path.join(root, lock)):
        for t in threads: t.start()
        time.sleep(0.5)
        check("nothing is written while %s is held" % lock, (got, len(rows())), ([], 52))
    for t in threads: t.join()
    check("four sends that waited make one row", ([g == got[0] for g in got], got[0][0], len(rows())), ([True] * 4, 200, 53))
    with open(path, "wb") as fh: fh.write(kept)
for b in bad: print(b)
sys.exit(1 if bad else 0)
PY
# appends stop at 2 MiB: 507 with a JSON reason, the file untouched
for f in notes.jsonl decisions.jsonl; do
  cp "$tmp/$f" "$tmp/.keep"
  python3 -c '
import json,sys
with open(sys.argv[1],"a") as h:
    while h.tell() < 2*1024*1024: h.write(json.dumps({"id":"pad","cid":"00000000000000dd","page":"old.html","text":"p"*500,"status":"dismissed","consumed":True})+"\n")' "$tmp/$f"
  size="$(wc -c < "$tmp/$f" | tr -d ' ')"
  send() { if [ "$f" = notes.jsonl ]; then npost -H 'X-Design-Kit-Note: 1' --data "{\"text\":\"one more\",\"cid\":\"$1\"}"; else post -H 'X-Design-Kit-Decision: 1' --data "{\"board\":\"a.html\",\"picked\":1,\"cid\":\"$1\"}"; fi; }
  c="$(send 00000000000000dd)"; [ "$c" = 200 ] || { echo "FAIL: a send a full $f already holds should be answered, got $c"; exit 1; }
  c="$(send 00000000000000ee)"
  [ "$c" = 507 ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["recorded"] is False and "MiB" in d["error"], d' "$tmp/.resp" \
    || { echo "FAIL: a post to a full $f should be 507 with a JSON reason, got $c: $(head -c 200 "$tmp/.resp")"; exit 1; }
  [ "$(wc -c < "$tmp/$f" | tr -d ' ')" = "$size" ] || { echo "FAIL: $f grew past the cap"; exit 1; }
  if [ "$f" = notes.jsonl ]; then
    c="$(curl -s -o "$tmp/.resp" -w '%{http_code}' -X POST -H 'X-Design-Kit-Action: 1' --data '{"page":"decks/a.html","name":"full","payload":{},"cid":"00000000000000ef"}' "http://127.0.0.1:$port/_action")"
    [ "$c" = 507 ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["recorded"] is False and "MiB" in d["error"], d' "$tmp/.resp" \
      || { echo "FAIL: an action to a full notes.jsonl should be 507 with a JSON reason, got $c: $(head -c 200 "$tmp/.resp")"; exit 1; }
    [ "$(wc -c < "$tmp/$f" | tr -d ' ')" = "$size" ] || { echo "FAIL: an action grew notes.jsonl past the cap"; exit 1; }
  fi
  mv "$tmp/.keep" "$tmp/$f"
done
# a pick that cannot be written answers 500 and leaves nothing behind
mv "$tmp/decisions.jsonl" "$tmp/.keep"; mkdir "$tmp/decisions.jsonl"
c="$(post -H 'X-Design-Kit-Decision: 1' --data '{"board":"a.html","picked":1,"cid":"00000000000000aa"}' || true)"
[ "$c" = 500 ] && [ -z "$(ls -A "$tmp/decisions.jsonl")" ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["recorded"] is False and d["error"], d' "$tmp/.resp" \
  || { echo "FAIL: a pick while decisions.jsonl is a folder should be a JSON 500, got $c: $(head -c 200 "$tmp/.resp")"; exit 1; }
rmdir "$tmp/decisions.jsonl"; mv "$tmp/.keep" "$tmp/decisions.jsonl"
# notes.jsonl is never followed through a symlink (a tracked one would let a post append to its target), and a failed append answers 500
mv "$tmp/notes.jsonl" "$tmp/.keep"
printf '{"id":"out1","page":"decks/a.html","kind":"note","text":"FROM-OUTSIDE","status":"open"}\n' > "$tmp.target.jsonl"
ln -s "$tmp.target.jsonl" "$tmp/notes.jsonl"
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"/decks/a.html","text":"through the link"}')")"
[ "$c" = 500 ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["recorded"] is False, d' "$tmp/.resp" \
  || { echo "FAIL: a note to a symlinked notes.jsonl should be a JSON 500, got $c: $(head -c 200 "$tmp/.resp")"; exit 1; }
[ "$(wc -l < "$tmp.target.jsonl" | tr -d ' ')" = 1 ] || { echo "FAIL: a note was appended through the notes.jsonl symlink"; exit 1; }
case "$(curl -s "http://127.0.0.1:$port/_notes?page=decks/a.html")" in *FROM-OUTSIDE*) echo "FAIL: /_notes read through the notes.jsonl symlink"; exit 1 ;; esac
rm -f "$tmp/notes.jsonl" "$tmp.target.jsonl"; mkdir "$tmp/notes.jsonl"
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"/decks/a.html","text":"into a folder"}')")"
[ "$c" = 500 ] || { echo "FAIL: an append that fails (notes.jsonl is a folder) should answer 500, got $c"; exit 1; }
rmdir "$tmp/notes.jsonl"; mv "$tmp/.keep" "$tmp/notes.jsonl"
# a lock file that is a symlink to nothing is not followed: the post goes on unlocked and makes no file at the far end
ln -sfn "$tmp.lock-target" "$tmp/.notes.lock"; ln -sfn "$tmp.lock-target" "$tmp/.decisions.lock"
c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"/decks/a.html","text":"lock link"}')") $(post -H 'X-Design-Kit-Decision: 1' --data "$(with_cid '{"board":"a.html","picked":1}')")"
[ "$c" = "200 200" ] && [ ! -e "$tmp.lock-target" ] || { echo "FAIL: a dangling lock symlink should make no target (got $c, $(ls -l "$tmp.lock-target" 2>&1))"; rm -f "$tmp.lock-target"; exit 1; }
rm -f "$tmp/.notes.lock" "$tmp/.decisions.lock"
# a note or its lock must not reload every open page (a half-typed note on another tab would be lost)
python3 - "$here/serve.py" "$tmp" <<'PY' || { echo "FAIL: writing notes.jsonl or .notes.lock moves the reload clock"; exit 1; }
import importlib.util, os, sys, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
before = m._files_state(sys.argv[2]); later = time.time() + 60
for name in ("notes.jsonl", ".notes.lock", ".notes.jsonl.tmp"):
    p = os.path.join(sys.argv[2], name); open(p, "a").close(); os.utime(p, (later, later))
assert m._files_state(sys.argv[2]) == before
os.unlink(os.path.join(sys.argv[2], ".notes.jsonl.tmp"))
PY
# threads: /_note_reply appends your reply and status under the write routes' guards, a pair both or neither; /_notes folds each root's thread
python3 - "$here/serve.py" "$tmp" "$port" <<'PY' || exit 1
import http.client, importlib.util, json, os, re, shutil, statistics, sys, threading, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
root, port = sys.argv[2], int(sys.argv[3])
path = os.path.join(root, "notes.jsonl")
failed = []
def eq(claim, got, want):
    if got != want:
        failed.append(claim)
        print("FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
def held(claim):
    if not [f for f in failed if f == claim or f.startswith(claim + ": ")]: print("ok: " + claim, flush=True)
def cid():
    return os.urandom(8).hex()
def send(body, headers=None, route="/_note_reply", at=None):
    con = http.client.HTTPConnection("127.0.0.1", at or port, timeout=10)
    con.request("POST", route, body if isinstance(body, str) else json.dumps(body), {"X-Design-Kit-Note": "1"} if headers is None else headers)
    r = con.getresponse(); out = r.read()
    try: out = json.loads(out)
    except ValueError: pass
    return r.status, out
def notes(page):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    con.request("GET", "/_notes?page=" + page); r = con.getresponse()
    return r.status, r.read()
def disk(p=path):
    with open(p, "rb") as fh: return fh.read()
def rows(data):
    return [json.loads(l) for l in data.decode("utf-8").splitlines()]
now = lambda: time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
entry = disk()
try:
    A, B, F = (send({"page": p, "text": "thread root", "cid": cid()}, route="/_note")[1]["id"] for p in ("/decks/a.html", "/decks/b.html", "/motion/w"))

    c = "/_note_reply appends your reply and status rows, the file before a byte prefix of the file after"
    body = {"page": "/decks/a.html?x=1", "parent": A, "text": "x" * 999 + "\n" + "y" * 1500, "status": "resolved", "cid": cid(), "by": "session", "id": "0badc0de", "ts": "2001-01-01T00:00:00Z"}
    before, t0 = disk(), now(); got = send(body); after, t1 = disk(), now(); paired = rows(after[len(before):])
    eq(c, (got, after[:len(before)] == before), ((200, {"recorded": True, "rows": paired}), True))
    eq(c, [list(r) for r in paired], [["kind", "id", "ts", "cid", "page", "parent", "by", "text"], ["kind", "id", "ts", "cid", "page", "parent", "by", "status"]])
    eq(c, [(r["kind"], r["page"], r["parent"], r["by"], r["cid"], t0 <= r["ts"] <= t1) for r in paired], [(k, "decks/a.html", A, "you", body["cid"], True) for k in ("reply", "status")])
    ids = [r.get("id") for r in rows(after)]
    eq(c, [(bool(re.fullmatch("[0-9a-f]{8}", r["id"])), ids.count(r["id"])) for r in paired], [(True, 1)] * 2)
    eq(c, (paired[0]["text"], paired[1]["status"]), (body["text"][:2000], "resolved"))
    got = send({"page": "/motion/w/index.html", "parent": F, "text": "on the folder's index page", "cid": cid()})
    eq(c, (got[0], [r["page"] for r in got[1].get("rows", [])]), (200, ["motion/w"]))
    before = disk(); got = send({"page": "decks/a.html", "parent": A, "text": "   ", "status": "open", "cid": cid()}); added = rows(disk()[len(before):])
    eq(c, (got, [r["kind"] for r in added]), ((200, {"recorded": True, "rows": added}), ["status"]))
    scratch, draw, drawn = os.path.join(root, ".thread-ids"), m.secrets.token_hex, iter(["aaaaaaaa", "bbbbbbbb", "aaaaaaaa", "cccccccc"])
    os.mkdir(scratch)
    try:
        with open(os.path.join(scratch, "n.jsonl"), "w") as fh: fh.write('{"id": "aaaaaaaa"}\n')
        m.secrets.token_hex = lambda n: next(drawn)
        m.append_all_once(os.path.join(scratch, "n.jsonl"), [{"id": "aaaaaaaa", "cid": "1" * 16}, {"id": "bbbbbbbb", "cid": "1" * 16}])
        eq(c, [r["id"] for r in rows(disk(os.path.join(scratch, "n.jsonl")))], ["aaaaaaaa", "bbbbbbbb", "cccccccc"])
    finally:
        m.secrets.token_hex = draw
        shutil.rmtree(scratch)
    held(c)

    c = "/_note_reply refuses each guard, a parent that is no root of the page and a bad status, writing nothing"
    good = lambda **kw: dict({"page": "decks/a.html", "parent": A, "text": "guard", "cid": cid()}, **kw)
    note = {"X-Design-Kit-Note": "1"}
    cases = [("no header", good(), {}, 403, None), ("only X-Design-Kit-Decision", good(), {"X-Design-Kit-Decision": "1"}, 403, None),
             ("Host attacker.example", good(), dict(note, Host="attacker.example"), 403, None), ("Origin http://attacker.example", good(), dict(note, Origin="http://attacker.example"), 403, None),
             ("X-Design-Kit-View: 2", good(), dict(note, **{"X-Design-Kit-View": "2"}), 403, "a version is read-only: nothing was recorded"),
             ("a 9 KiB body", good(text="x" * 9216), None, 413, None), ("not json", "not json", None, 400, None), ("a list", '["a list"]', None, 400, None),
             ("another project", good(project="000000000000"), None, 409, "this address serves another project now; nothing was recorded"),
             ("cid of 15", good(cid="a" * 15), None, 400, "cid must be 16 of 0-9 a-f"),
             ("neither text nor status", {"page": "decks/a.html", "parent": A, "cid": cid()}, None, 400, "a reply needs text or a status"),
             ("a blank text alone", good(text="  "), None, 400, "a reply needs text or a status")]
    cases += [("status %s" % s, good(status=s), None, 400, "status must be resolved or open") for s in ("addressed", "dismissed", "done")]
    cases += [("parent %s" % what, good(parent=p), None, 404, "no such note or action on this page; nothing was recorded")
              for what, p in (("nosuch", "nosuch"), ("B, a root of decks/b.html", B), ("a reply row", paired[0]["id"]), ("a status row", paired[1]["id"]))]
    before = disk()
    for what, b, h, code, why in cases:
        st, out = send(b, h)
        eq("%s: %s" % (c, what), (st, out.get("error") if why else None), (code, why))
    eq(c, disk() == before, True)
    held(c)

    c = "one cid is one reply and status pair, sent twice or four times at once"
    before = disk()
    eq(c, (send(body), disk() == before), ((200, {"recorded": True, "rows": paired}), True))
    four, got = good(status="resolved", text="four at once"), []
    threads = [threading.Thread(target=lambda: got.append(send(four))) for _ in range(4)]
    with m.locked(os.path.join(root, ".notes.lock")):
        for t in threads: t.start()
        time.sleep(0.5)
        eq(c, (got, disk() == before), ([], True))
    for t in threads: t.join()
    added = rows(disk()[len(before):])
    eq(c, ([g == got[0] for g in got], got[0], len(added)), ([True] * 4, (200, {"recorded": True, "rows": added}), 2))
    held(c)

    c = "a reply and its status at the cap are written both or neither"
    class Capped(m.Handler): pass
    capped, cap = os.path.join(root, ".thread-cap"), m.JSONL_MAX
    os.mkdir(capped)
    Capped.root, Capped.state = capped, {"last": time.monotonic(), "streams": 0}
    srv = m.ThreadingHTTPServer(("127.0.0.1", 0), Capped); srv.daemon_threads = True
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    m.JSONL_MAX = 4096
    try:
        cpath, kept = os.path.join(capped, "notes.jsonl"), m.note_row({"page": "decks/a.html", "text": "capped"}, cid())
        line = lambda r: len((json.dumps(r, ensure_ascii=False) + "\n").encode("utf-8"))
        pair = {"page": "decks/a.html", "parent": kept["id"], "text": "a reply at the cap", "status": "resolved", "cid": cid()}
        reply, status = m.thread_rows(kept, "you", pair["text"], pair["status"], pair["cid"])
        def pad(room):
            head = (json.dumps(kept, ensure_ascii=False) + "\n").encode("utf-8")
            with open(cpath, "wb") as fh: fh.write(head + b'{"pad": "' + b"p" * (m.JSONL_MAX - room - len(head) - 12) + b'"}\n')
            return disk(cpath)
        full = pad(line(reply) + 1)
        eq(c, (send(pair, at=srv.server_port), disk(cpath) == full), ((507, {"recorded": False, "error": m.cap_line(m.NOTES)}), True))
        room = pad(line(reply) + line(status))
        got = send(pair, at=srv.server_port); after = disk(cpath); added = rows(after[len(room):])
        eq(c, (got, [r["kind"] for r in added], len(after)), ((200, {"recorded": True, "rows": added}), ["reply", "status"], m.JSONL_MAX))
        eq(c, (send(pair, at=srv.server_port), disk(cpath) == after), (got, True))
    finally:
        srv.shutdown(); srv.server_close(); m.JSONL_MAX = cap
        shutil.rmtree(capped)
    held(c)

    c = "/_notes folds each thread: replies in ts order, the newest status, a 0.21.1 reply, waiting on you, a blank reply in none"
    N, W = "0221aaaa", "0221bbbb"
    def row(kind, rid, ts, parent, by, **more):
        return dict({"kind": kind, "id": rid, "ts": "2026-11-30T00:00:%sZ" % ts, "cid": cid(), "page": "decks/a.html", "parent": parent, "by": by}, **more)
    planted = [{"id": "0210aaaa", "ts": "2026-11-01T00:00:00Z", "page": "decks/a.html", "kind": "note", "text": "old", "status": "addressed", "reply": "done in 0.21"},
               {"id": N, "ts": "2026-11-30T00:00:00Z", "cid": cid(), "page": "decks/a.html", "kind": "note", "text": "N", "status": "open", "reply": ""},
               row("reply", "0221a002", "02", N, "session", text="second"), row("reply", "0221a001", "01", N, "session", text="first"),
               row("reply", "0221a011", "01", N, "session", text="first, later in the file"), row("status", "0221a003", "03", N, "session", status="dismissed"),
               row("status", "0221a004", "04", N, "you", status="open"), row("reply", "0221a007", "05", N, "nobody", text="by no one"), row("status", "0221a008", "05", N, "you", status="done"),
               row("reply", "0221a005", "05", "nosuch", "session", text="no root"), row("reply", "0221a006", "05", "0221a002", "session", text="on a reply"), row("reply", "0221a009", "05", N, "session", text=" \n "),
               {"id": W, "ts": "2026-11-30T00:00:00Z", "cid": cid(), "page": "decks/a.html", "kind": "note", "text": "W", "status": "open", "reply": ""},
               row("reply", "0221b001", "01", W, "session", text="over to you"), {"id": N, "ts": "2026-11-30T00:00:00Z", "cid": cid(), "page": "decks/a.html", "kind": "note", "text": "N again", "status": "open", "reply": ""}]
    with open(path, "a", encoding="utf-8") as fh:
        for r in planted: fh.write(json.dumps(r) + "\n")
    st, out = notes("decks/a.html"); got, by = json.loads(out), {}
    for t in got: by.setdefault(t["id"], t)
    old, n, w = by.get("0210aaaa", {}), by.get(N, {}), by.get(W, {})
    eq(c, (old.get("status"), [(x["kind"], x["by"], x["text"], x["ts"]) for x in old.get("thread", [])]), ("addressed", [("reply", "session", "done in 0.21", "2026-11-01T00:00:00Z")]))
    eq(c, ([x["id"] for x in n.get("thread", [])], n.get("status"), "waiting" in n), (["0221a001", "0221a011", "0221a002", "0221a003", "0221a004"], "open", False))
    eq(c, [(t["text"], len(t["thread"])) for t in got if t["id"] == N], [("N", 5), ("N again", 0)])
    eq(c, (w.get("status"), w.get("waiting")), ("open", "you"))
    eq(c, [x["id"] for t in got for x in t["thread"] if x["id"] in ("0221a005", "0221a006", "0221a009")], [])
    eq(c, (st, {t["page"] for t in got}, B in by), (200, {"decks/a.html"}, False))
    eq(c, send({"page": "decks/a.html", "parent": W, "text": "seen", "cid": cid()})[0], 200)
    w = {t["id"]: t for t in json.loads(notes("decks/a.html")[1])}.get(W, {})
    eq(c, (w.get("status"), "waiting" in w, [x["by"] for x in w.get("thread", [])]), ("open", False, ["session", "you"]))
    held(c)

    share, out = (2 * 1024 * 1024 - 4096) / 100, []
    for i in range(100):
        r = {"id": "%08x" % i, "ts": "2026-11-30T00:00:00Z", "cid": "%016x" % i, "page": "decks/f%d.html" % (i % 10), "kind": "note", "anchor": None, "text": "root %d" % i, "context": {}, "status": "open", "reply": ""}
        out.append(json.dumps(r)); used, k = len(out[-1]) + 1, 0
        while share - used > 400:
            k += 1; j = 10 ** 6 + i * 1000 + k
            out.append(json.dumps(dict({"kind": "reply", "id": "%08x" % j, "ts": "2026-11-30T00:%02d:%02dZ" % (k // 60 % 60, k % 60), "cid": "%016x" % j, "page": r["page"], "parent": r["id"], "by": "session"},
                                       **({"kind": "status", "status": "addressed"} if k % 10 == 0 else {"text": "r" * 200}))))
            used += len(out[-1]) + 1
    with open(path, "w", encoding="utf-8") as fh: fh.write("\n".join(out) + "\n")
    took = []
    for _ in range(5):
        t = time.perf_counter(); st, out = notes("decks/f0.html"); took.append((time.perf_counter() - t) * 1000)
    ms, got = round(statistics.median(took)), json.loads(out)
    print("fold median %d ms: GET /_notes over a 2 MiB notes.jsonl of 100 threads" % ms, flush=True)
    if ms > 200: print("KILL-TRIGGER: fold median %d ms is over 200 ms (spec Approach)" % ms, flush=True)
    eq("the fold of a 2 MiB notes.jsonl of 100 threads takes at most 1000 ms, f0's ten threads each folded addressed", (ms <= 1000, len(disk()) > 2 * 1024 * 1024 - 4096 - 100 * 400, st, len(got), {t["status"] for t in got}), (True, True, 200, 10, {"addressed"}))
finally:
    with open(path, "wb") as fh: fh.write(entry)
sys.exit(1 if failed else 0)
PY
# /_action: a page's action from the viewer's strip, one root by you; a page's stream nudges this machine's drawer
python3 - "$here/serve.py" "$tmp" "$port" <<'PY' || exit 1
import http.client, importlib.util, json, os, re, shutil, sys, threading, time
from urllib.parse import quote
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
root, port = sys.argv[2], int(sys.argv[3])
path = os.path.join(root, "notes.jsonl")
failed = []
def eq(claim, got, want):
    if got != want:
        failed.append(claim)
        print("FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
def held(claim):
    if not [f for f in failed if f == claim or f.startswith(claim + ": ")]: print("ok: " + claim, flush=True)
def cid():
    return os.urandom(8).hex()
def stringify(body):
    """body as the viewer's JSON.stringify sends it: UTF-8, a lone surrogate as its escape."""
    return re.sub(r"[\ud800-\udfff]", lambda s: "\\u%04x" % ord(s.group()), json.dumps(body, ensure_ascii=False)).encode("utf-8")
def compact(payload):
    return len(json.dumps(payload, separators=(",", ":"), ensure_ascii=False).encode("utf-8"))
ACTION, NOTE = {"X-Design-Kit-Action": "1"}, {"X-Design-Kit-Note": "1"}
def send(body, headers=None, route="/_action"):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    con.request("POST", route, body if isinstance(body, str) else stringify(body), ACTION if headers is None else headers)
    r = con.getresponse(); out = r.read()
    try: out = json.loads(out)
    except ValueError: pass
    return r.status, out
def notes(page):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    con.request("GET", "/_notes?page=" + page); r = con.getresponse()
    return r.status, json.loads(r.read())
def disk(p=path):
    with open(p, "rb") as fh: return fh.read()
def rows(data):
    return [json.loads(l) for l in data.decode("utf-8").splitlines()]
def put(name, body):
    path = os.path.join(root, name)
    tmp = os.path.join(os.path.dirname(path), ".put")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(tmp, "w") as fh: fh.write(body)
    os.replace(tmp, path)
now = lambda: time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
good = lambda **kw: dict({"page": "decks/a.html", "name": "guard", "payload": {"k": 1}, "cid": cid()}, **kw)
entry, had_motion = disk(), os.path.isdir(os.path.join(root, "motion"))
try:
    c = "SERVER_VERSION is 8"
    eq(c, m.SERVER_VERSION, 8)
    held(c)

    c = "/_action stores a page's action by you, open, on the page as served"
    body = {"page": "/decks/a.html?x=1", "name": "pick-plan", "payload": {"plan": "b", "n": [1, 2], "cut": "\ud83d"}, "cid": cid()}
    eq(c + ": the JSON text carries the lone surrogate escape", b'"cut": "\\ud83d"' in stringify(body), True)
    before, t0 = disk(), now(); first = send(body); after, t1 = disk(), now(); added = rows(after[len(before):])
    row = added[0] if added else {}
    eq(c, (first, after[:len(before)] == before, len(added)), ((200, {"recorded": True, "id": row.get("id"), "cid": body["cid"], "ts": row.get("ts")}), True, 1))
    eq(c, list(row), ["kind", "id", "ts", "cid", "page", "name", "payload", "by", "status"])
    eq(c, {k: row.get(k) for k in ("kind", "cid", "page", "name", "payload", "by", "status")},
       {"kind": "action", "cid": body["cid"], "page": "decks/a.html", "name": "pick-plan", "payload": {"plan": "b", "n": [1, 2], "cut": "?"}, "by": "you", "status": "open"})
    eq(c, (bool(re.fullmatch("[0-9a-f]{8}", row.get("id", ""))), [r.get("id") for r in rows(after)].count(row.get("id")), t0 <= row.get("ts", "") <= t1), (True, 1, True))
    st, listed = notes("decks/a.html")
    eq(c, (st, [(t["kind"], t["status"], t["thread"], "waiting" in t) for t in listed if t.get("id") == row.get("id")]), (200, [("action", "open", [], False)]))
    before = disk(); got = send(dict(body, cid=cid(), by="session", status="resolved", id="0badc0de", ts="2001-01-01T00:00:00Z")); added = rows(disk()[len(before):])
    forged = added[0] if added else {}
    eq(c, (got[0], forged.get("by"), forged.get("status"), bool(re.fullmatch("[0-9a-f]{8}", forged.get("id", ""))) and forged.get("id") != "0badc0de", forged.get("ts") != "2001-01-01T00:00:00Z"),
       (200, "you", "open", True, True))
    held(c)

    c = "/_action refuses each guard, a bad name or payload and a page not served, writing nothing"
    NAME, OBJECT, PAGE = "name must be 1 to 40 of a-z, 0-9 and -, not starting with -", "payload must be a JSON object", "no such page; nothing was recorded"
    over = {"s": "x" * 16377}
    eq(c + ": the payload over the limit", compact(over), 16385)
    cases = [("no header", good(), {}, 403, None), ("only X-Design-Kit-Note", good(), NOTE, 403, None),
             ("Host attacker.example", good(), dict(ACTION, Host="attacker.example"), 403, None), ("Origin http://attacker.example", good(), dict(ACTION, Origin="http://attacker.example"), 403, None),
             ("X-Design-Kit-View: 1", good(), dict(ACTION, **{"X-Design-Kit-View": "1"}), 403, "a version is read-only: nothing was recorded"),
             ("a 33 KiB body", good(payload={"s": "x" * 33 * 1024}), None, 413, None), ("not json", "not json", None, 400, None), ("a list", '["a list"]', None, 400, None),
             ("another project", good(project="000000000000"), None, 409, "this address serves another project now; nothing was recorded"),
             ("cid of 15", good(cid="a" * 15), None, 400, "cid must be 16 of 0-9 a-f")]
    cases += [("name %r" % n, good(name=n), None, 400, NAME) for n in ("", "-a", "A", "a_b", "a" * 41, "a\n", 7)]
    cases += [("payload %r" % p, good(payload=p), None, 400, OBJECT) for p in ([1], "x", None)] + [("no payload", {k: v for k, v in good().items() if k != "payload"}, None, 400, OBJECT)]
    cases += [("a payload of 16,385 bytes", good(payload=over), None, 400, "payload must be at most 16384 bytes of JSON")]
    cases += [("page %r" % p, good(page=p), None, 404, PAGE) for p in ("decks/none.html", "", "../serve.py", "notes.jsonl")]
    before = disk()
    for what, b, h, code, why in cases:
        st, out = send(b, h)
        eq("%s: %s" % (c, what), (st, out.get("error") if why and isinstance(out, dict) else None), (code, why))
    eq(c, disk() == before, True)
    held(c)

    c = "an action payload of 16,384 bytes is taken, and 16,000 bytes of 2- and 4-byte characters"
    sized = [{"s": "x" * 16376}, {"s": "\u00e9" * 7996}, {"s": "\U0001f600" * 3998}]
    eq(c + ": the payloads' sizes", [compact(p) for p in sized], [16384, 16000, 16000])
    for p in sized:
        before = disk(); st = send(good(name="sized", payload=p))[0]
        eq(c, (st, [r.get("payload") for r in rows(disk()[len(before):])]), (200, [p]))
    held(c)

    c = "one cid is one action row, sent twice or four times at once"
    before = disk()
    eq(c, (send(body), disk() == before), (first, True))
    four, got = good(name="four"), []
    threads = [threading.Thread(target=lambda: got.append(send(four))) for _ in range(4)]
    with m.locked(os.path.join(root, ".notes.lock")):
        for t in threads: t.start()
        time.sleep(0.5)
        eq(c, (got, disk() == before), ([], True))
    for t in threads: t.join()
    added = rows(disk()[len(before):])
    eq(c, ([g == got[0] for g in got], got[0][0], [r.get("id") for r in added]), ([True] * 4, 200, [got[0][1].get("id")]))
    held(c)

    c = "a row filed under a page brings one event: notes on its stream alone, with no row content"
    PAIR, TWO_POLLS = ["event: notes", "data: notes"], 1.6
    pages = ("decks/n1.html", "decks/n2.html", "motion/v/index.html", None)
    for name in pages[:3]:
        put(name, "<html><body>nudge</body></html>")
    said, log = {}, {}
    def listen(page):
        con = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
        con.request("GET", "/_events" + ("" if page is None else "?page=" + quote(page, safe="")))
        r = con.getresponse()
        eq("%s: %s has a stream" % (c, page), (r.status, r.headers["Content-Type"]), (200, "text/event-stream"))
        said[page], log[page] = [], []
        def read():
            try:
                for raw in r:
                    line = raw.decode("utf-8", "replace").rstrip("\r\n")
                    if line and not line.startswith(":"):
                        said[page].append(line); log[page].append(line)
            except (OSError, ValueError, http.client.HTTPException):
                pass
        threading.Thread(target=read, daemon=True).start()
    def heard(*first):
        """What each stream said, TWO_POLLS after each of first said anything."""
        until = time.monotonic() + 6
        while time.monotonic() < until and not all(said[p] for p in first): time.sleep(0.05)
        time.sleep(TWO_POLLS)
        got = {p: said[p][:] for p in said if said[p]}
        for p in said: del said[p][:]
        return got
    for page in pages:
        listen(page)
    opened = heard(); opened.pop(None, None)
    eq(c + ": a page's stream says nothing as it opens", opened, {})
    for page in pages: del log[page][:]
    root_note = send({"page": "/decks/n1.html", "text": "nudge one", "cid": cid()}, NOTE, "/_note")
    posts, told = [root_note[0]], [heard("decks/n1.html")]
    for b, h, route in (({"page": "decks/n1.html", "parent": root_note[1].get("id"), "text": "a reply", "status": "resolved", "cid": cid()}, NOTE, "/_note_reply"),
                        ({"page": "decks/n1.html", "parent": root_note[1].get("id"), "status": "open", "cid": cid()}, NOTE, "/_note_reply"),
                        (good(page="decks/n1.html", name="nudge"), ACTION, "/_action")):
        posts.append(send(b, h, route)[0]); told.append(heard("decks/n1.html"))
    posts.append(send({"page": "motion/v", "text": "on the folder", "cid": cid()}, NOTE, "/_note")[0]); folder = heard("motion/v/index.html")
    eq(c + ": each post recorded", posts, [200] * 5)
    eq(c + ": a note, a reply and status, a status, an action", told, [{"decks/n1.html": PAIR}] * 4)
    eq(c + ": a note filed under the folder", folder, {"motion/v/index.html": PAIR})
    for i in range(3):
        if i: time.sleep(0.05)
        send({"page": "decks/n1.html", "text": "burst %d" % i, "cid": cid()}, NOTE, "/_note")
    eq(c + ": three notes 50 ms apart", heard("decks/n1.html"), {"decks/n1.html": PAIR})
    held(c)

    c = "a page whose path passes 256 characters takes an action, filed under the cut path /_notes reads, and its stream hears each row land"
    deep = "decks/" + "/".join(["d" * 80] * 4) + "/long.html"
    put(deep, "<html><body>deep</body></html>")
    listen(deep); heard()
    st = send({"page": "/" + deep, "text": "deep note", "cid": cid()}, NOTE, "/_note")[0]
    eq(c + ": a note", (st, heard(deep)), (200, {deep: PAIR}))
    before = disk(); st = send(good(page="/" + deep, name="deep"))[0]; added = rows(disk()[len(before):])
    eq(c + ": an action", (st, [(r["kind"], r["page"]) for r in added], heard(deep)), (200, [("action", deep[:256])], {deep: PAIR}))
    st, listed = notes(quote(deep, safe=""))
    eq(c + ": /_notes", (st, sorted(t["kind"] for t in listed)), (200, ["action", "note"]))
    held(c)

    c = "the nudge reads only past its offset and waits for a whole line"
    line = lambda rid, text: (json.dumps({"kind": "note", "id": rid, "ts": now(), "cid": cid(), "page": "decks/n1.html", "text": text, "status": "open"}) + "\n").encode("utf-8")
    half = line("0a0b0c0d", "half, then whole")
    with open(path, "ab") as fh: fh.write(half[:40])
    time.sleep(0.3)
    early = {p: said[p][:] for p in said if said[p]}
    with open(path, "ab") as fh: fh.write(half[40:])
    late = heard("decks/n1.html")
    with open(path, "ab") as fh: fh.write(line("0a0b0c0e", "one more"))
    eq(c, (early, late, heard("decks/n1.html")), ({}, {"decks/n1.html": PAIR}, {"decks/n1.html": PAIR}))
    scratch = os.path.join(root, ".tail-case")
    os.mkdir(scratch)
    try:
        tpath, row_of = os.path.join(scratch, "notes.jsonl"), lambda page, text: (json.dumps({"kind": "note", "page": page, "text": text}) + "\n").encode("utf-8")
        with open(tpath, "wb") as fh: fh.write(row_of("p.html", "one") + row_of("q.html", "two"))
        t = m.notes_tail(scratch, ("p.html",))
        counts = [t()]
        with open(tpath, "r+b") as fh:
            fh.seek(len(row_of("p.html", "one"))); fh.write(row_of("p.html", "two"))
        with open(tpath, "ab") as fh: fh.write(row_of("p.html", "three"))
        counts.append(t())
        with open(os.path.join(scratch, ".swap"), "wb") as fh: fh.write(row_of("p.html", "four" + "x" * 200) + row_of("p.html", "five" + "x" * 200))
        os.replace(os.path.join(scratch, ".swap"), tpath)
        counts.append(t())
        with open(tpath, "wb") as fh: fh.write(row_of("p.html", "six"))
        counts.append(t())
        with open(os.path.join(scratch, "elsewhere.jsonl"), "wb") as fh: fh.write(row_of("p.html", "six") * 4)
        os.unlink(tpath); os.symlink(os.path.join(scratch, "elsewhere.jsonl"), tpath)
        counts.append(t())
        eq(c + ": in place, appended, a new inode longer than the old file, the same inode shrunk, a symlink", counts, [0, 1, 3, 4, 4])
    finally:
        shutil.rmtree(scratch)
    every = [l for page in pages[:3] for l in log[page]]
    after = lambda said: [log[p][i - 1] if i else None for p in pages[:3] for i, l in enumerate(log[p]) if l == said]
    eq(c + ": every data: notes follows event: notes, every data: data follows event: data, and no data line is other than reload, gone, notes or data",
       (after("data: notes"), after("data: data"), sorted({l for l in every if l.startswith("data: ")} - {"data: reload", "data: gone", "data: notes", "data: data"})),
       (["event: notes"] * every.count("data: notes"), ["event: data"] * every.count("data: data"), []))
    held(c)
finally:
    with open(path, "wb") as fh: fh.write(entry)
    for name in ("decks/n1.html", "decks/n2.html"):
        if os.path.exists(os.path.join(root, name)): os.unlink(os.path.join(root, name))
    shutil.rmtree(os.path.join(root, "decks", "d" * 80), ignore_errors=True)
    shutil.rmtree(os.path.join(root, "motion" if not had_motion else "motion/v"), ignore_errors=True)
sys.exit(1 if failed else 0)
PY
# saved state: /_state applies a page's batches once per cid under .state.lock, within 256 KB a page and 16 MiB in all; /_page hands it to this machine's viewer
python3 - "$here/serve.py" "$tmp" "$port" <<'PY' || exit 1
import http.client, importlib.util, json, os, re, shutil, stat, sys, threading, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
root, port = sys.argv[2], int(sys.argv[3])
STORE, CASES, TOTAL, KEY = os.path.join(root, m.pagedata.STATE_DIR), os.path.join(root, ".state-case"), m.pagedata.STATE_TOTAL, "k" * 22
failed, servers = [], []
def eq(claim, got, want):
    if got != want:
        failed.append(claim)
        print("FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
def held(claim):
    if not [f for f in failed if f == claim or f.startswith(claim + ": ")]: print("ok: " + claim, flush=True)
def cid():
    return os.urandom(8).hex()
def stringify(body):
    """body as the viewer's JSON.stringify sends it: UTF-8, a lone surrogate as its escape."""
    return re.sub(r"[\ud800-\udfff]", lambda s: "\\u%04x" % ord(s.group()), json.dumps(body, ensure_ascii=False)).encode("utf-8")
STATE = {"X-Design-Kit-State": "1"}
def send(body, headers=None, route="/_state", at=None):
    con = http.client.HTTPConnection("127.0.0.1", at or port, timeout=30)
    con.request("POST", route, body if isinstance(body, str) else stringify(body), STATE if headers is None else headers)
    r = con.getresponse(); out = r.read()
    try: out = json.loads(out)
    except ValueError: pass
    return r.status, out
def ask(path, at=None, method="GET", **headers):
    con = http.client.HTTPConnection("127.0.0.1", at or port, timeout=30)
    con.request(method, path, headers=headers)
    r = con.getresponse()
    return r.status, r.read()
def about(query, at=None, **headers):
    """/_page's status, raw answer and parsed answer."""
    status, raw = ask("/_page?" + query, at, **headers)
    try: return status, raw, json.loads(raw)
    except ValueError: return status, raw, None
def put(name, body, at=root):
    path = os.path.join(at, name)
    tmp = os.path.join(os.path.dirname(path), ".put")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(tmp, "w") as fh: fh.write(body)
    os.replace(tmp, path)
def state_path(page, at=root):
    return os.path.join(at, m.pagedata.STATE_DIR, m.pagedata.page_id(page) + ".json")
def state_file(page, at=root):
    try:
        with open(state_path(page, at), "rb") as fh: return fh.read()
    except FileNotFoundError: return None
def items(page, at=root):
    raw = state_file(page, at)
    return None if raw is None else json.loads(raw)["items"]
def serving(at, far=False):
    """An in-process server on port 0 over the docroot at; far: a LAN peer of one that holds KEY."""
    class Here(m.Handler):
        root, state = at, {"last": time.monotonic(), "streams": 0}
    class Far(Here):
        key = KEY
        def setup(self):
            super().setup()
            self.client_address = ("192.0.2.7", 50000)
    srv = m.ThreadingHTTPServer(("127.0.0.1", 0), Far if far else Here)
    srv.daemon_threads = True
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    servers.append(srv)
    return srv.server_port
def stop(at):
    for srv in [s for s in servers if s.server_port == at]:
        srv.shutdown(); srv.server_close(); servers.remove(srv)
now = lambda: time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
answer = lambda out: out if isinstance(out, dict) else {}
had_motion, ours = os.path.isdir(os.path.join(root, "motion")), ("decks/fresh.html", "decks/mv.html", "decks/two.html", "artifacts/st.html", "artifacts/st.versions.json")
shutil.rmtree(STORE, ignore_errors=True)
try:
    c = "SERVER_VERSION is 8, and RULES says state_max 262144"
    eq(c, (m.SERVER_VERSION, json.loads(m.RULES).get("state_max")), (8, 262144))
    held(c)

    c = "/_state applies a batch's ops in order to the page's file of page, updated, items and its last 20 cids, 0600 in a 0700 folder"
    first = {"page": "/decks/a.html?x=1", "ops": [["set", "a", "1"], ["set", "b", "2"], ["del", "a"], ["clear"], ["set", "c", "3"]], "cid": cid()}
    t0 = now(); st, out = send(first); t1 = now()
    stamp = answer(out).get("updated") or ""
    eq(c + ": the answer", (st, out, bool(re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", stamp)) and t0 <= stamp <= t1), (200, {"recorded": True, "updated": stamp, "bytes": 2}, True))
    kept = json.loads(state_file("decks/a.html") or b"{}")
    eq(c + ": the file", (list(kept), kept.get("page"), kept.get("updated"), kept.get("items"), kept.get("cids")), (["page", "updated", "items", "cids"], "decks/a.html", stamp, {"c": "3"}, [first["cid"]]))
    sent = [first["cid"]] + [cid() for _ in range(24)]
    for i, k in enumerate(sent[1:]):
        send({"page": "decks/a.html", "ops": [["set", "n", str(i)]], "cid": k})
    eq(c + ": its last 20 cids", json.loads(state_file("decks/a.html"))["cids"], sent[-20:])
    eq(c + ": the modes", (oct(stat.S_IMODE(os.lstat(STORE).st_mode)), oct(stat.S_IMODE(os.lstat(state_path("decks/a.html")).st_mode))), ("0o700", "0o600"))
    st, out = send({"page": "decks/a.html", "clear": True, "cid": cid()})
    eq(c + ": clear", (st, answer(out).get("bytes"), items("decks/a.html")), (200, 0, {}))
    held(c)

    c = "a resent cid answers the kept state and applies nothing twice"
    x, y = cid(), cid()
    send({"page": "decks/a.html", "ops": [["set", "k", "1"]], "cid": x})
    second = send({"page": "decks/a.html", "ops": [["set", "k", "2"]], "cid": y})
    was = state_file("decks/a.html")
    again = send({"page": "decks/a.html", "ops": [["set", "k", "1"]], "cid": x})
    eq(c, (second[0], again, items("decks/a.html"), state_file("decks/a.html") == was), (200, second, {"k": "2"}, True))
    held(c)

    c = "/_state refuses each guard, a page not served and every malformed body, writing nothing"
    good = lambda **kw: dict({"page": "decks/a.html", "ops": [["set", "k", "refused"]], "cid": cid()}, **kw)
    without = lambda key, **kw: {k: v for k, v in good(**kw).items() if k != key}
    cases = [("no header", good(), {}, 403, "missing X-Design-Kit-State header"),
             ("Origin http://127.0.0.1:1", good(), dict(STATE, Origin="http://127.0.0.1:1"), 403, "saved changes are recorded from a page opened on this machine's own address"),
             ("Host evil.example", good(), dict(STATE, Host="evil.example:%d" % port), 403, None),
             ("X-Design-Kit-View: 1", good(), dict(STATE, **{"X-Design-Kit-View": "1"}), 403, "a version is read-only: nothing was recorded"),
             ("Content-Length: 2097153", "{}", dict(STATE, **{"Content-Length": "2097153"}), 413, "body must be 1..2097152 bytes"),
             ("not json", "not json", None, 400, None), ("a list", '["a list"]', None, 400, "invalid JSON: not an object"),
             ("another project", good(project="000000000000"), None, 409, "this address serves another project now; nothing was recorded"),
             ("cid nope", good(cid="nope"), None, 400, "cid must be 16 of 0-9 a-f"),
             ("page decks/none.html", good(page="decks/none.html"), None, 404, "no such page; nothing was saved")]
    malformed = [("ops not a list", good(ops="x")), ("ops empty", good(ops=[])), ("set with no value", good(ops=[["set", "k"]])), ("put", good(ops=[["put", "k", "v"]])),
                 ("a value not a string", good(ops=[["set", "k", 1]])), ("a key of 257", good(ops=[["set", "k" * 257, "v"]])), ("del with no key", good(ops=[["del"]])),
                 ("clear with an argument", good(ops=[["clear", "x"]])), ("ops and clear", good(clear=True)), ("neither", without("ops")), ("clear: 1", without("ops", clear=1)),
                 ("movein beside ops", good(movein=[["k", "v"]])), ("movein of a key alone", without("ops", movein=[["k"]]))]
    def line_of(body):
        try: m.pagedata.ops_of(body)
        except m.pagedata.Refused as no: return no.line if no.status == 400 else no
        return "ops_of took it"
    cases += [(what, b, None, 400, line_of(b)) for what, b in malformed]
    before, listed = state_file("decks/a.html"), sorted(os.listdir(STORE))
    for what, b, h, code, why in cases:
        st, out = send(b, h)
        eq("%s: %s" % (c, what), (st, out.get("error") if why and isinstance(out, dict) else None, state_file("decks/a.html") == before), (code, why, True))
    eq(c + ": the folder", (sorted(os.listdir(STORE)), state_file("decks/none.html")), (listed, None))
    eq(c + ": a key of 256 characters is taken", (send(good(ops=[["set", "k" * 256, "v"]]))[0], (items("decks/a.html") or {}).get("k" * 256)), (200, "v"))
    held(c)

    c = "a batch past the page's 256 KB answers 507 with its bytes and writes nothing; one past .state/'s total answers 507"
    st, out = send({"page": "decks/b.html", "ops": [["set", "k", "\u5b57" * 262143]], "cid": cid()})
    eq(c + ": 262,144 units are taken", (st, answer(out).get("bytes")), (200, 262144))
    was = state_file("decks/b.html")
    eq(c + ": one unit more", send({"page": "decks/b.html", "ops": [["set", "l", ""]], "cid": cid()}), (507, {"recorded": False, "error": "this page's saved state would pass 256 KB; nothing was saved", "bytes": 262144}))
    eq(c + ": the file did not move", state_file("decks/b.html") == was, True)
    own = os.path.join(CASES, "total")
    put("decks/c.html", "<p>c</p>", own)
    at = serving(own)
    m.pagedata.STATE_TOTAL = 4096
    small = send({"page": "decks/c.html", "ops": [["set", "k", "v"]], "cid": cid()}, at=at)[0]
    was = state_file("decks/c.html", own)
    big = send({"page": "decks/c.html", "ops": [["set", "k", "x" * 4096]], "cid": cid()}, at=at)
    eq(c + ": past 4096 bytes in all", (small, big, state_file("decks/c.html", own) == was, os.listdir(os.path.join(own, m.pagedata.STATE_DIR))),
       (200, (507, {"recorded": False, "error": "the preview's state folder is full"}), True, [m.pagedata.page_id("decks/c.html") + ".json"]))
    m.pagedata.STATE_TOTAL = TOTAL
    stop(at)
    held(c)

    c = "a 250 K-unit CJK state is written and read back"
    st = send({"page": "decks/a.html", "ops": [["set", "cjk", "\u5b57" * 250000]], "cid": cid()})[0]
    got, raw, d = about("page=decks/a.html")
    eq(c, (st, got, ((d or {}).get("state") or {}).get("items", {}).get("cjk") == "\u5b57" * 250000, b"\n" in raw), (200, 200, True, False))
    held(c)

    c = "/_page seeds a loopback viewer with its page's state, a version view with the live page's, a LAN peer with none"
    put("artifacts/st.html", "<title>st</title><p>live</p>"); put("artifacts/.versions/st/v1.html", "<p>v1</p>"); put("decks/fresh.html", "<p>fresh</p>")
    put("artifacts/st.versions.json", json.dumps({"slug": "st", "versions": [{"v": 1, "date": "2026-11-01T00:00:00+00:00", "bytes": 10, "sha256": "0" * 64, "source": False}]}))
    st, out = send({"page": "artifacts/st.html", "ops": [["set", "k", "live"]], "cid": cid()})
    live = {"items": {"k": "live"}, "updated": answer(out).get("updated")}
    seen = [about(q) for q in ("page=artifacts/st.html", "page=artifacts/st.html&v=1", "page=decks/fresh.html")]
    eq(c + ": here", (st, [(s, (d or {}).get("v"), (d or {}).get("state")) for s, _, d in seen]), (200, [(200, None, live), (200, 1, live), (200, None, {"items": {}, "updated": None})]))
    at, keyed = serving(root, far=True), {"Cookie": "design_kit_key=" + KEY}
    s, _, d = about("page=artifacts/st.html", at, **keyed)
    eq(c + ": a LAN peer", ((s, (d or {}).get("writable"), "state" in (d or {"state": 1})), send({"page": "artifacts/st.html", "ops": [["set", "k", "far"]], "cid": cid()}, dict(STATE, **keyed), at=at), items("artifacts/st.html")),
       ((200, False, False), (403, {"recorded": False, "error": "saved changes are recorded from this machine only"}), {"k": "live"}))
    stop(at)
    held(c)

    c = "movein sets only the keys the page does not hold"
    put("decks/mv.html", "<p>mv</p>")
    send({"page": "decks/mv.html", "ops": [["set", "a", "server"]], "cid": cid()})
    st, out = send({"page": "decks/mv.html", "movein": [["a", "old"], ["b", "old"]], "cid": cid()})
    eq(c, (st, answer(out).get("kept"), items("decks/mv.html")), (200, 1, {"a": "server", "b": "old"}))
    held(c)

    c = "the state files are never served and reload no page"
    put("motion/v/index.html", "<title>v</title><p>v</p>")
    probes = ["/.state/%s.json" % m.pagedata.page_id("decks/a.html"), "/.state/", "/.state.lock"]
    eq(c + ": GET and HEAD", [(p, how, s, b'"items"' in body) for p in probes for how in ("GET", "HEAD") for s, body in [ask(p, method=how)]], [(p, how, 404, False) for p in probes for how in ("GET", "HEAD")])
    was = (m.page_state(root, "motion/v/index.html"), m.gallery_state(root))
    st = send({"page": "motion/v/index.html", "ops": [["set", "k", "v"]], "cid": cid()})[0]
    eq(c + ": a post", (st, items("motion/v/index.html"), (m.page_state(root, "motion/v/index.html"), m.gallery_state(root)) == was), (200, {"k": "v"}, True))
    held(c)

    c = "a symlinked .state or state file is refused with a line, nothing written outside"
    linked, outside = os.path.join(CASES, "linked"), os.path.join(CASES, "outside")
    put("decks/a.html", "<p>a</p>", linked); os.makedirs(outside)
    os.symlink(outside, os.path.join(linked, m.pagedata.STATE_DIR))
    at = serving(linked)
    st, out = send({"page": "decks/a.html", "ops": [["set", "k", "v"]], "cid": cid()}, at=at)
    eq(c + ": a symlinked .state", (st, "symlink" in (answer(out).get("error") or ""), os.listdir(outside)), (500, True, []))
    os.unlink(os.path.join(linked, m.pagedata.STATE_DIR)); os.mkdir(os.path.join(linked, m.pagedata.STATE_DIR), 0o700)
    target = os.path.join(outside, "target.json")
    with open(target, "wb") as fh: fh.write(b'{"kept": "outside"}')
    os.symlink(target, state_path("decks/a.html", linked))
    st, out = send({"page": "decks/a.html", "ops": [["set", "k", "v"]], "cid": cid()}, at=at)
    with open(target, "rb") as fh: still = fh.read()
    eq(c + ": a symlinked state file", (st, "symlink" in (answer(out).get("error") or ""), still, os.path.islink(state_path("decks/a.html", linked))), (500, True, b'{"kept": "outside"}', True))
    stop(at)
    held(c)

    c = "a state file that does not parse is moved to .bad and read as empty"
    with open(state_path("decks/a.html"), "wb") as fh: fh.write(b"{nope")
    s, _, d = about("page=decks/a.html")
    with open(state_path("decks/a.html") + ".bad", "rb") as fh: bad = fh.read()
    eq(c, (s, ((d or {}).get("state") or {}).get("items"), bad, os.path.exists(state_path("decks/a.html"))), (200, {}, b"{nope", False))
    held(c)

    c = "a state file holding a lone surrogate's escape is moved to .bad and read as empty, and the next post is answered and saved"
    planted = b'{"page": "decks/a.html", "updated": null, "items": {"a": "\\ud800"}, "cids": []}'
    with open(state_path("decks/a.html"), "wb") as fh: fh.write(planted)
    st, out = send({"page": "decks/a.html", "ops": [["set", "b", "1"]], "cid": cid()})
    with open(state_path("decks/a.html") + ".bad", "rb") as fh: bad = fh.read()
    eq(c, (st, answer(out).get("recorded"), items("decks/a.html"), bad), (200, True, {"b": "1"}, planted))
    held(c)

    c = "two posts of different keys keep both, two of one key keep the later"
    put("decks/two.html", "<p>two</p>")
    both = [send({"page": "decks/two.html", "ops": [op], "cid": cid()})[0] for op in (["set", "x", "1"], ["set", "y", "2"])] + [items("decks/two.html")]
    later = [send({"page": "decks/two.html", "ops": [["set", "x", "3"]], "cid": cid()})[0], items("decks/two.html")]
    eq(c, (both, later), ([200, 200, {"x": "1", "y": "2"}], [200, {"x": "3", "y": "2"}]))
    held(c)

    c = "a lone surrogate in a key or value is stored as ?"
    body = {"page": "decks/fresh.html", "ops": [["set", "k\ud83d", "v\udc00"]], "cid": cid()}
    eq(c, (b'"k\\ud83d"' in stringify(body), send(body)[0], items("decks/fresh.html")), (True, 200, {"k?": "v?"}))
    held(c)
finally:
    m.pagedata.STATE_TOTAL = TOTAL
    for srv in servers: srv.shutdown(); srv.server_close()
    shutil.rmtree(STORE, ignore_errors=True)
    shutil.rmtree(CASES, ignore_errors=True)
    for name in ours:
        if os.path.exists(os.path.join(root, name)): os.unlink(os.path.join(root, name))
    shutil.rmtree(os.path.join(root, "artifacts", ".versions", "st"), ignore_errors=True)
    shutil.rmtree(os.path.join(root, "motion" if not had_motion else "motion/v"), ignore_errors=True)
sys.exit(1 if failed else 0)
PY
# live data: /_data_allow and /_data_run under the write-route guards, GET /_data and /_page's data for this machine alone, the stream's event: data, runs stopped with the server, the seed's cost
python3 - "$here/serve.py" "$tmp" "$port" <<'PY' || exit 1
import http.client, importlib.util, json, os, re, shutil, signal, socket, statistics, subprocess, sys, threading, time
from urllib.parse import quote
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
root, port, pd = sys.argv[2], int(sys.argv[3]), m.pagedata
PAGE, CASES, KEY, RAN = "decks/a.html", os.path.join(root, ".data-case"), "k" * 22, os.path.join(root, ".data-ran")
STORE, NOTES, DECISIONS, ALLOWED = os.path.join(root, pd.STATE_DIR), os.path.join(root, "notes.jsonl"), os.path.join(root, "decisions.jsonl"), os.path.join(root, ".allow.json")
DATA = {"X-Design-Kit-Data": "1"}
failed, servers, runners, held_pids, proc = [], [], [], [], None
def eq(claim, got, want):
    if got != want:
        failed.append(claim)
        print("FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
def held(claim):
    if not [f for f in failed if f == claim or f.startswith(claim + ": ")]: print("ok: " + claim, flush=True)
def cid():
    return os.urandom(8).hex()
def send(body, headers=None, route="/_data_run", at=None):
    con = http.client.HTTPConnection("127.0.0.1", at or port, timeout=30)
    con.request("POST", route, body if isinstance(body, str) else json.dumps(body), DATA if headers is None else headers)
    r = con.getresponse(); out = r.read()
    try: out = json.loads(out)
    except ValueError: pass
    return r.status, out
def ask(path, at=None, method="GET", **headers):
    con = http.client.HTTPConnection("127.0.0.1", at or port, timeout=30)
    con.request(method, path, headers=headers)
    r = con.getresponse()
    return r.status, r.read()
def parsed(status, raw):
    try: return status, raw, json.loads(raw)
    except ValueError: return status, raw, None
def read(page=PAGE, at=None, **headers):
    """GET /_data's status, raw answer and parsed answer."""
    return parsed(*ask("/_data?page=" + quote(page, safe=""), at, **headers))
def about(query, at=None, **headers):
    """/_page's status, raw answer and parsed answer."""
    return parsed(*ask("/_page?" + query, at, **headers))
def values(page=PAGE):
    return pd.data_read(root, page)
def disk(path):
    try:
        with open(path, "rb") as fh: return fh.read()
    except FileNotFoundError: return None
def put(name, body, at=root):
    path = os.path.join(at, name)
    tmp = os.path.join(os.path.dirname(path), ".put")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(tmp, "w") as fh: fh.write(body)
    os.replace(tmp, path)
def declare(name, code, page=PAGE, at=root, timeout=30, every=None, args=()):
    """A source declared as dk data add declares it."""
    src = pd.source_of(page, name, [sys.executable, "-c", code] + list(args), at, timeout, every)
    pd.source_add(at, src)
    return src
def allow(src, at=None):
    return send({"page": src["page"], "name": src["name"], "digest": pd.digest(src), "cid": cid()}, route="/_data_allow", at=at)
def until(test, within=10):
    end = time.monotonic() + within
    while not test():
        if time.monotonic() > end: return False
        time.sleep(0.05)
    return True
def folder(at=root):
    """Each file in .data/ with its bytes; None with no .data/."""
    d = os.path.join(at, pd.DATA_DIR)
    return {n: disk(os.path.join(d, n)) for n in sorted(os.listdir(d))} if os.path.isdir(d) else None
def scrub(at=root):
    shutil.rmtree(os.path.join(at, pd.DATA_DIR), ignore_errors=True)
    for name in (pd.SOURCES, pd.APPROVALS, pd.DATA_LOCK):
        if os.path.lexists(os.path.join(at, name)): os.unlink(os.path.join(at, name))
def serving(at, far=False, runner=None):
    """An in-process server on port 0 over the docroot at, running sources through runner; far: a LAN peer of one that holds KEY."""
    class Here(m.Handler):
        pass
    Here.root, Here.state, Here.runner = at, {"last": time.monotonic(), "streams": 0}, runner
    class Far(Here):
        key = KEY
        def setup(self):
            super().setup()
            self.client_address = ("192.0.2.7", 50000)
    srv = m.ThreadingHTTPServer(("127.0.0.1", 0), Far if far else Here)
    srv.daemon_threads = True
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    servers.append(srv)
    return srv.server_port
def stop(at):
    for srv in [s for s in servers if s.server_port == at]:
        srv.shutdown(); srv.server_close(); servers.remove(srv)
answer = lambda out: out if isinstance(out, dict) else {}
had = {p: disk(p) for p in (NOTES, DECISIONS, ALLOWED)}
had_state, ours = os.path.isdir(STORE), ("decks/tick.html", "decks/f.html", "artifacts/st.html", "artifacts/st.versions.json")
scrub()
try:
    c = "/_data_allow records an approval only for the source's current digest, 409 for a changed one, 404 for none, and a revoke removes it"
    ok_src = declare("ok", "import sys; open(sys.argv[1], 'a').write('r'); print(1)", args=[RAN])
    first, approved = allow(ok_src), pd.approved(root, PAGE)
    kept = disk(os.path.join(root, pd.APPROVALS))
    changed = send({"page": PAGE, "name": "ok", "digest": "0" * 64, "cid": cid()}, route="/_data_allow")
    none = send({"page": PAGE, "name": "nope", "digest": pd.digest(ok_src), "cid": cid()}, route="/_data_allow")
    eq(c + ": an Allow of the current digest", (first, approved), ((200, {"recorded": True}), {"ok": True}))
    eq(c + ": a changed digest and no such source, writing nothing", (changed, none, disk(os.path.join(root, pd.APPROVALS)) == kept, pd.approved(root, PAGE)),
       ((409, {"recorded": False, "error": "the command changed; look again"}), (404, {"recorded": False, "error": "no such source on this page; nothing was recorded"}), True, {"ok": True}))
    revoked = send({"page": PAGE, "name": "ok", "revoke": True, "cid": cid()}, route="/_data_allow")
    eq(c + ": a revoke", (revoked, pd.approved(root, PAGE)), ((200, {"recorded": True}), {"ok": False}))
    eq(c + ": allowed again", allow(ok_src)[0], 200)
    held(c)

    c = "/_data_allow and /_data_run refuse each guard, writing nothing and starting nothing"
    shapes = {"/_data_allow": ("data approvals", "recorded", lambda **kw: dict({"page": PAGE, "name": "ok", "revoke": True, "cid": cid()}, **kw)),
              "/_data_run": ("data runs", "run", lambda **kw: dict({"page": PAGE, "cid": cid()}, **kw))}
    kept, listed = disk(os.path.join(root, pd.APPROVALS)), folder()
    for route, (what, done, good) in shapes.items():
        cases = [("no header", good(), {}, 403, "missing X-Design-Kit-Data header"),
                 ("Origin http://127.0.0.1:1", good(), dict(DATA, Origin="http://127.0.0.1:1"), 403, "%s are recorded from a page opened on this machine's own address" % what),
                 ("Host evil.example", good(), dict(DATA, Host="evil.example:%d" % port), 403, None),
                 ("X-Design-Kit-View: 1", good(), dict(DATA, **{"X-Design-Kit-View": "1"}), 403, "a version is read-only: nothing was recorded"),
                 ("Content-Length: 4097", "{}", dict(DATA, **{"Content-Length": "4097"}), 413, "body must be 1..4096 bytes"),
                 ("not json", "not json", None, 400, None),
                 ("another project", good(project="000000000000"), None, 409, "this address serves another project now; nothing was recorded"),
                 ("cid nope", good(cid="nope"), None, 400, "cid must be 16 of 0-9 a-f"),
                 ("page decks/none.html", good(page="decks/none.html"), None, 404, "no such page; nothing was %s" % done)]
        if route == "/_data_run":
            cases += [("an interval request with no name", good(interval=True), None, 400, "an interval request names its source"),
                      ("a name the page does not declare", good(name="nope"), None, 404, "no such source on this page")]
        for case, b, h, code, why in cases:
            st, out = send(b, h, route)
            eq("%s: %s %s" % (c, route, case), (st, answer(out).get("error") if why else None), (code, why))
    time.sleep(0.5)
    eq(c + ": .data-ok.json, .data/ and the command", (disk(os.path.join(root, pd.APPROVALS)) == kept, folder() == listed, disk(RAN), pd.approved(root, PAGE)), (True, True, None, {"ok": True}))
    held(c)

    c = "/_data_run starts each approved source at once and answers what started and what was skipped and why"
    slow = declare("slow", "import time; time.sleep(2); print(2)")
    declare("no", "print(3)")
    allow(slow)
    press = {"page": PAGE, "cid": cid()}
    t0 = time.monotonic(); first = send(press); took = time.monotonic() - t0
    eq(c + ": the first press, within 0.5 s", (first, took < 0.5), ((200, {"started": ["ok", "slow"], "skipped": [{"name": "no", "why": "not allowed"}]}), True))
    eq(c + ": ok stored", until(lambda: "ok" in values()), True)
    time.sleep(0.2)
    st, again = send({"page": PAGE, "cid": cid()})
    why = {s.get("name"): s.get("why") for s in answer(again).get("skipped", [])}
    eq(c + ": a second press at once", (st, answer(again).get("started"), sorted(why), why.get("no"), why.get("slow"), bool(re.fullmatch(r"too soon \([01] s\)", why.get("ok") or ""))),
       (200, [], ["no", "ok", "slow"], "not allowed", "running", True))
    until(lambda: "slow" in values(), 5)
    st, _, d = read()
    eq(c + ": both values stored", (st, {n: e.get("value") for n, e in answer((d or {}).get("data")).items()}), (200, {"ok": 1, "slow": 2}))
    held(c)

    c = "a cid among the page's last 20 run cids answers the first answer and starts nothing"
    time.sleep(max(0, t0 + 6 - time.monotonic()))
    was, ran = values(), disk(RAN)
    repeat = send(press)
    time.sleep(1)
    eq(c, (repeat, values() == was, disk(RAN) == ran), (first, True, True))
    fresh = send({"page": PAGE, "name": "ok", "cid": cid()})
    eq(c + ": a new cid then starts ok", (fresh, until(lambda: disk(RAN) != ran)), ((200, {"started": ["ok"], "skipped": []}), True))
    held(c)

    c = "an interval request runs a stale source, answers fresh within its interval and no interval for a source without one"
    put("decks/tick.html", "<p>tick</p>")
    os.environ["DESIGN_KIT_DATA_FLOOR_S"] = "2"
    try:
        tick, plain = declare("tick", "print(4)", page="decks/tick.html", every=4), declare("plain", "print(5)", page="decks/tick.html")
        runner = pd.Runner(root)
    finally:
        os.environ.pop("DESIGN_KIT_DATA_FLOOR_S", None)
    runners.append(runner)
    at = serving(root, runner=runner)
    allow(tick); allow(plain)
    interval = lambda name: send({"page": "decks/tick.html", "name": name, "interval": True, "cid": cid()}, at=at)
    stale = interval("tick")
    until(lambda: "tick" in values("decks/tick.html") and not runner.live)
    eq(c, (runner.least, stale, interval("tick"), interval("plain")),
       (2, (200, {"started": ["tick"], "skipped": []}), (200, {"started": [], "skipped": [{"name": "tick", "why": "fresh"}]}), (200, {"started": [], "skipped": [{"name": "plain", "why": "no interval"}]})))
    stop(at)
    held(c)

    c = "GET /_data answers this machine's viewer the page's values, errors and sources, and 403 to any other"
    fail = declare("fail", 'import sys; sys.stderr.write("e" * 500); sys.exit(2)')
    allow(fail)
    eq(c + ": fail runs", send({"page": PAGE, "name": "fail", "cid": cid()}), (200, {"started": ["fail"], "skipped": []}))
    until(lambda: "fail" in values())
    stored = values()
    st, raw, d = read()
    data, listed = answer(answer(d).get("data")), answer(d).get("sources") or []
    eq(c + ": the values", (st, sorted(data), data.get("ok"), data.get("fail")),
       (200, ["fail", "ok", "slow"], {"value": 1, "at": stored["ok"]["at"]}, {"at": stored["fail"]["at"], "error": "exited 2", "stderr": "e" * 300}))
    eq(c + ": the error as stored, its exit and whole tail kept from the viewer", (stored["fail"].get("exit"), stored["fail"].get("stderr")), (2, "e" * 500))
    want = [dict({k: s[k] for k in ("name", "argv", "cwd", "every", "timeout")}, digest=pd.digest(s), approved=s["name"] != "no") for s in pd.sources(root, PAGE)]
    eq(c + ": the sources by name, exactly these keys", ([s.get("name") for s in listed], listed, [list(s) for s in listed]),
       (["fail", "no", "ok", "slow"], want, [["name", "argv", "cwd", "every", "timeout", "digest", "approved"]] * 4))
    eq(c + ": compact", raw, json.dumps(d, separators=(",", ":")).encode())
    far, keyed = serving(root, far=True), {"Cookie": "design_kit_key=" + KEY}
    refused = [read(Origin="http://127.0.0.1:1"), read(Host="evil.example"), read(at=far, **keyed)]
    eq(c + ": a foreign Origin, Host evil.example and a LAN peer with the key", [(s, b'"value"' in r) for s, r, _ in refused], [(403, False)] * 3)
    eq(c + ": a page not served", read("decks/none.html")[0], 404)
    held(c)

    c = "/_page carries a loopback viewer's data and sources, a version view's data alone, and a LAN peer's neither"
    put("artifacts/st.html", "<title>st</title><p>live</p>"); put("artifacts/.versions/st/v1.html", "<p>v1</p>")
    put("artifacts/st.versions.json", json.dumps({"slug": "st", "versions": [{"v": 1, "date": "2026-11-01T00:00:00+00:00", "bytes": 10, "sha256": "0" * 64, "source": False}]}))
    st_src = declare("st", "print(7)", page="artifacts/st.html")
    allow(st_src); send({"page": "artifacts/st.html", "cid": cid()})
    until(lambda: "st" in values("artifacts/st.html"))
    kept = {"st": {"value": 7, "at": values("artifacts/st.html").get("st", {}).get("at")}}
    seen = [about("page=artifacts/st.html"), about("page=artifacts/st.html&v=1"), about("page=artifacts/st.html", far, **keyed)]
    eq(c, [(s, answer(d).get("v"), answer(d).get("data"), [x.get("name") for x in answer(d)["sources"]] if "sources" in answer(d) else None) for s, _, d in seen],
       [(200, None, kept, ["st"]), (200, 1, kept, None), (200, None, None, None)])
    stop(far)
    held(c)

    c = "the data event says data: data alone, to this machine's stream of the page, when a run stores and when its sources or approvals change"
    PAIR, TWO_POLLS = ["event: data", "data: data"], 1.6
    said = {}
    def listen(page):
        con = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
        con.request("GET", "/_events" + ("" if page is None else "?page=" + quote(page, safe="")))
        r = con.getresponse()
        eq("%s: %s has a stream" % (c, page), (r.status, r.headers["Content-Type"]), (200, "text/event-stream"))
        said[page] = []
        def hear():
            try:
                for line in r:
                    line = line.decode("utf-8", "replace").rstrip("\r\n")
                    if line and not line.startswith(":"):
                        said[page].append(line)
            except (OSError, ValueError, http.client.HTTPException):
                pass
        threading.Thread(target=hear, daemon=True).start()
    def heard(*first):
        """What each stream said, TWO_POLLS after each of first said anything."""
        until(lambda: all(said[p] for p in first), 6)
        time.sleep(TWO_POLLS)
        got = {p: said[p][:] for p in said if said[p]}
        for p in said: del said[p][:]
        return got
    for page in (PAGE, "decks/b.html", None):
        listen(page)
    opened = heard(); opened.pop(None, None)
    eq(c + ": nothing as they open", opened, {})
    h1 = declare("h1", "print(8)")
    told = [heard(PAGE)]
    allow(h1); told.append(heard(PAGE))
    send({"page": PAGE, "name": "h1", "cid": cid()}); told.append(heard(PAGE))
    eq(c + ": a source added on decks/a.html, its Allow and its run", (told, "h1" in values()), ([{PAGE: PAIR}] * 3, True))
    declare("h2", "print(9)", page="decks/b.html")
    eq(c + ": a source added on decks/b.html", heard("decks/b.html"), {"decks/b.html": PAIR})
    held(c)

    c = "no route writes .data.json"
    was = disk(os.path.join(root, pd.SOURCES))
    note = send({"page": PAGE, "text": "data case", "cid": cid()}, {"X-Design-Kit-Note": "1"}, "/_note")
    posts = [note[0]] + [send(b, h, r)[0] for r, h, b in (
        ("/_decision", {"X-Design-Kit-Decision": "1"}, {"board": "a.html", "picked": 7, "cid": cid()}),
        ("/_note_reply", {"X-Design-Kit-Note": "1"}, {"page": PAGE, "parent": answer(note[1]).get("id"), "text": "a reply", "cid": cid()}),
        ("/_action", {"X-Design-Kit-Action": "1"}, {"page": PAGE, "name": "data-case", "payload": {}, "cid": cid()}),
        ("/_allow", {"X-Design-Kit-Allow": "1"}, {"page": PAGE, "host": "cdn.example.org", "allow": False}),
        ("/_state", {"X-Design-Kit-State": "1"}, {"page": PAGE, "ops": [["set", "k", "v"]], "cid": cid()}),
        ("/_data_allow", DATA, {"page": PAGE, "name": "ok", "digest": pd.digest(ok_src), "cid": cid()}),
        ("/_data_run", DATA, {"page": PAGE, "name": "no", "cid": cid()}))]
    eq(c, (posts, disk(os.path.join(root, pd.SOURCES)) == was), ([200] * 8, True))
    held(c)

    c = "the data files are never served and reload no page"
    probes = ["/" + pd.SOURCES, "/" + pd.APPROVALS, "/%s/%s.json" % (pd.DATA_DIR, pd.page_id(PAGE)), "/" + pd.DATA_LOCK]
    eq(c + ": each is there", [os.path.exists(root + p) for p in probes], [True] * 4)
    eq(c + ": GET and HEAD", [(p, how, s, any(w in body for w in (b'"sources"', b'"approved"', b'"value"'))) for p in probes for how in ("GET", "HEAD") for s, body in [ask(p, method=how)]],
       [(p, how, 404, False) for p in probes for how in ("GET", "HEAD")])
    was = (m.page_state(root, PAGE), m.gallery_state(root))
    j = declare("j", "print(10)")
    allow(j); send({"page": PAGE, "name": "j", "cid": cid()})
    eq(c + ": a source declared, allowed and run", (until(lambda: "j" in values()), (m.page_state(root, PAGE), m.gallery_state(root)) == was), (True, True))
    held(c)

    c = "an error from the data folder answers /_data_run 500 with a line, and /_page and GET /_data without data and with the line"
    case = os.path.join(CASES, "oserror")
    put("decks/a.html", "<p>a</p>", case)
    lk = declare("lk", "print(1)", page="decks/a.html", at=case)
    runner = pd.Runner(case)
    runners.append(runner)
    at = serving(case, runner=runner)
    def tried(fn):
        try: return fn()
        except (OSError, http.client.HTTPException) as exc: return "no answer: " + type(exc).__name__
    eq(c + ": allowed", allow(lk, at)[0], 200)
    data_at, outside = os.path.join(case, pd.DATA_DIR), os.path.join(CASES, "outside.run")
    os.mkdir(data_at, 0o700)
    os.symlink(outside, os.path.join(data_at, "%s.lk.run" % pd.page_id("decks/a.html")))
    ran = tried(lambda: send({"page": "decks/a.html", "cid": cid()}, at=at))
    eq(c + ": a symlinked .run file", (ran[0], bool(answer(ran[1]).get("error")), os.path.lexists(outside)) if isinstance(ran, tuple) else ran, (500, True, False))
    stored = os.path.join(data_at, pd.page_id("decks/a.html") + ".json")
    with open(stored, "w") as fh: fh.write("{nope")
    os.mkdir(stored + ".bad")
    seen = [tried(lambda: about("page=decks/a.html", at)), tried(lambda: read(at=at))]
    eq(c + ": a values file that cannot be moved aside", [(s[0], answer(s[2]).get("data"), bool(answer(s[2]).get("data_error"))) if isinstance(s, tuple) else s for s in seen], [(200, {}, True)] * 2)
    stop(at)
    held(c)

    c = "a stopped server leaves no source process running"
    case = os.path.join(CASES, "stop")
    put("decks/a.html", "<p>a</p>", case)
    pids = os.path.join(case, ".pids")
    hold = ("import os, subprocess, sys, time\n"
            "c = subprocess.Popen(['sleep', '60'])\n"
            "with open(sys.argv[1] + '.part', 'w') as fh: fh.write('%d %d' % (os.getpid(), c.pid))\n"
            "os.replace(sys.argv[1] + '.part', sys.argv[1])\n"
            "time.sleep(60)\n")
    src = declare("hold", hold, page="decks/a.html", at=case, timeout=60, args=[pids])
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0)); free = s.getsockname()[1]
    proc = subprocess.Popen([sys.executable, sys.argv[1], "--docroot", case, "--port", str(free)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                            env=dict(os.environ, DESIGN_KIT_IDLE_MINUTES="0"))
    def up():
        try: return ask("/_index.json", free)[0] == 200
        except OSError: return False
    eq(c + ": the server is up", until(up), True)
    started = (allow(src, free), send({"page": "decks/a.html", "cid": cid()}, at=free))
    if until(lambda: os.path.exists(pids)):
        held_pids += [int(p) for p in disk(pids).split()]
    proc.send_signal(signal.SIGTERM)
    gone = until(lambda: proc.poll() is not None and all(m.start_token(p) is None for p in held_pids), 2)
    eq(c, (started, len(held_pids), gone, proc.wait(5)), (((200, {"recorded": True}), (200, {"started": ["hold"], "skipped": []})), 2, True, 0))
    held(c)

    c = "the page seed's median is at most 1000 ms: /_page with a 256 KB state and 2 MiB of data"
    put("decks/f.html", "<p>f</p>")
    seeded = send({"page": "decks/f.html", "ops": [["set", "k", "字" * (256 * 1024 - 1)]], "cid": cid()}, {"X-Design-Kit-State": "1"}, "/_state")[0]
    big, at_ = {}, time.strftime(pd.STAMP, time.gmtime())
    for i in range(32):
        v = "%02d" % i + "x" * 64998
        for _ in range(64):
            v = [v]
        big["v%02d" % i] = {"value": v, "at": at_}
    size = sum(len(json.dumps(e["value"], separators=(",", ":"), ensure_ascii=False).encode("utf-8")) for e in big.values())
    put(os.path.join(pd.DATA_DIR, pd.page_id("decks/f.html") + ".json"), json.dumps({"page": "decks/f.html", "data": big}, separators=(",", ":")))
    times = []
    for _ in range(5):
        t = time.perf_counter(); s, raw = ask("/_page?page=decks/f.html"); times.append((time.perf_counter() - t) * 1000)
    d = json.loads(raw) if s == 200 else {}
    median = int(round(statistics.median(times)))
    print("page seed median %d ms: /_page with a 256 KB state and 2 MiB of data" % median, flush=True)
    if median > 300:
        print("KILL-TRIGGER: page seed median %d ms is over 300 ms (spec Approach)" % median, flush=True)
    eq(c + ": what it carried", (seeded, s, pd.units(answer(answer(d).get("state")).get("items", {}).get("k", "")), sorted(answer(d.get("data"))) == sorted(big), 2 * 1024 * 1024 - 16 * 1024 < size <= pd.PAGE_DATA),
       (200, 200, 256 * 1024 - 1, True, True))
    eq(c, median <= 1000, True)
    held(c)
finally:
    os.environ.pop("DESIGN_KIT_DATA_FLOOR_S", None)
    for r in runners: r.stop_all()
    for srv in servers: srv.shutdown(); srv.server_close()
    if proc and proc.poll() is None:
        proc.kill(); proc.wait()
    for p in held_pids:
        if m.start_token(p) is not None:
            try: os.kill(p, signal.SIGKILL)
            except OSError: pass
    scrub()
    shutil.rmtree(CASES, ignore_errors=True)
    if not had_state: shutil.rmtree(STORE, ignore_errors=True)
    for path, raw in had.items():
        if raw is None:
            if os.path.lexists(path): os.unlink(path)
        else:
            with open(path, "wb") as fh: fh.write(raw)
    for name in ours + (".data-ran",):
        if os.path.lexists(os.path.join(root, name)): os.unlink(os.path.join(root, name))
    shutil.rmtree(os.path.join(root, "artifacts", ".versions", "st"), ignore_errors=True)
sys.exit(1 if failed else 0)
PY

# what the control origin refuses, on every method and route: a Host that is not localhost or an IP literal (a rebound DNS name), a service worker's script
base="http://127.0.0.1:$port"
code() { curl -s -o "$tmp/.resp" -w '%{http_code}' --max-time 2 "$@" || true; }
for n in evil.example localhost.evil "evil.example:$port" empty missing; do
  case "$n" in empty) h='Host;' ;; missing) h='Host:' ;; *) h="Host: $n" ;; esac
  for p in / /_gallery /decks/a.html /_index.json /_events /_viewer.js; do
    c="$(code -H "$h" "$base$p")"; [ "$c" = 403 ] || { echo "FAIL: GET with Host $n is 403: $p got $c"; exit 1; }
    c="$(code -I -H "$h" "$base$p")"; [ "$c" = 403 ] || { echo "FAIL: HEAD with Host $n is 403: $p got $c"; exit 1; }
  done
  c="$(code -X POST -H "$h" --data '{}' "$base/decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: POST with Host $n is 403: got $c"; exit 1; }
done
for n in "127.0.0.1:$port" localhost "LOCALHOST:$port" "[::1]:$port" "192.0.2.7:$port"; do
  c="$(code -H "Host: $n" "$base/decks/a.html")"; [ "$c" = 200 ] || { echo "FAIL: GET with Host $n is 200: got $c"; exit 1; }
  c="$(code -I -H "Host: $n" "$base/decks/a.html")"; [ "$c" = 200 ] || { echo "FAIL: HEAD with Host $n is 200: got $c"; exit 1; }
  c="$(code -X POST -H "Host: $n" --data '{}' "$base/decks/a.html")"; [ "$c" = 501 ] || { echo "FAIL: POST with Host $n passes the Host check (501, no such route): got $c"; exit 1; }
done
for p in / /decks/a.html /_viewer.js; do
  c="$(code -H 'Service-Worker: script' "$base$p")"; [ "$c" = 404 ] || { echo "FAIL: Service-Worker: script is 404: GET $p got $c"; exit 1; }
  c="$(code -I -H 'Service-Worker: script' "$base$p")"; [ "$c" = 404 ] || { echo "FAIL: Service-Worker: script is 404: HEAD $p got $c"; exit 1; }
done
# a file or folder that resolves outside the docroot, or to a file that is never served, is 404 and unlisted; %2f is a trailing slash to http.server, which would open the index itself
mkdir -p "$tmp.out" "$tmp/decks/sub"
printf '<!doctype html><title>OUTSIDE</title><body>OUTSIDE</body>' | tee "$tmp.out/index.html" > "$tmp.out/p.html"; printf 'OUTSIDE' > "$tmp.out/p.png"
ln -s "$tmp.out/p.html" "$tmp/decks/out.html"; ln -s "$tmp.out/p.png" "$tmp/shots/out.png"; ln -s "$tmp.out" "$tmp/decks/outdir"
ln -s "$tmp.out/index.html" "$tmp/decks/sub/index.html"; ln -s a.html "$tmp/decks/in.html"
for p in /decks/out.html /shots/out.png /decks/outdir /decks/outdir/ /decks/outdir%2f /decks/outdir/p.html /decks/outdir/p.png /decks/sub/ /decks/sub%2f /decks/sub%2F /decks/%00; do
  c="$(code "$base$p")"; [ "$c" = 404 ] && ! grep -q OUTSIDE "$tmp/.resp" || { echo "FAIL: symlink leaving the docroot is 404: GET $p got $c"; exit 1; }
  c="$(code -I "$base$p")"; [ "$c" = 404 ] || { echo "FAIL: symlink leaving the docroot is 404: HEAD $p got $c"; exit 1; }
done
case "$(curl -s "$base/_index.json")" in *OUTSIDE*) echo "FAIL: /_index.json gives the title of a page outside the docroot"; exit 1 ;; *'"path": "decks/in.html"'*) ;; *) echo "FAIL: /_index.json lost a link that stays inside the docroot"; exit 1 ;; esac
c="$(code -L "$base/decks/in.html?static=1")"; [ "$c" = 200 ] && grep -q '<h1>a</h1>' "$tmp/.resp" || { echo "FAIL: a symlink that stays inside the docroot is still served: got $c"; exit 1; }
ln -s ../auth/walk.json "$tmp/decks/in.json"; ln -s ../auth "$tmp/decks/indir"; ln -s ../artifacts/.versions/a/v1.html "$tmp/decks/inver.html"; ln -s ../artifacts/a.versions.json "$tmp/decks/inled.json"; ln -s ../workshop.json "$tmp/shots/in.png"
for p in /decks/in.json /decks/indir /decks/indir/ /decks/indir/walk.json /decks/inver.html /decks/inled.json /shots/in.png; do
  c="$(code "$base$p")"; [ "$c" = 404 ] && ! grep -q SECRET "$tmp/.resp" || { echo "FAIL: a link to a never-served file is 404: GET $p got $c"; exit 1; }
  c="$(code -I "$base$p")"; [ "$c" = 404 ] || { echo "FAIL: a link to a never-served file is 404: HEAD $p got $c"; exit 1; }
done
case "$(curl -s "$base/_index.json")" in *inver.html*) echo "FAIL: /_index.json lists a link to a never-served page"; exit 1 ;; esac
rm -rf "$tmp.out" "$tmp/decks/out.html" "$tmp/decks/outdir" "$tmp/decks/in.html" "$tmp/decks/sub" "$tmp/shots/out.png" "$tmp/decks/in.json" "$tmp/decks/indir" "$tmp/decks/inver.html" "$tmp/decks/inled.json" "$tmp/shots/in.png"
# an XML type opened directly runs no script: the policy, GET and HEAD; other types carry none
heads() { curl -s -D - -o /dev/null --max-time 2 "$@" | tr -d '\r' || true; }
for f in x.svg X.SVG x.xhtml x.xml x.pdf; do printf '<svg xmlns="http://www.w3.org/2000/svg"><script>1</script></svg>' > "$tmp/decks/$f"; done
xml="Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; img-src data:; sandbox"
for f in x.svg X.SVG x.xhtml x.xml; do
  for m in "" -I; do hd="$(heads $m "$base/decks/$f")"; [ "$(printf '%s\n' "$hd" | grep -cxF "$xml")" = 1 ] || { echo "FAIL: $f opened directly carries the sandbox policy ($m): $hd"; exit 1; }; done
done
for f in /decks/x.pdf /shots/one.png; do hd="$(heads "$base$f")"; case "$hd" in *" 200 "*) ;; *) echo "FAIL: $f is 200: $hd"; exit 1 ;; esac; case "$hd" in *Content-Security-Policy*) echo "FAIL: $f carries no sandbox policy: $hd"; exit 1 ;; esac; done
# every answer carries the common headers and CORP same-origin, once each
has_common() {
  local h
  for h in 'X-Content-Type-Options: nosniff' 'Referrer-Policy: no-referrer' 'X-DNS-Prefetch-Control: off' 'Cross-Origin-Resource-Policy: same-origin'; do
    [ "$(printf '%s\n' "$2" | grep -cxF "$h")" = 1 ] || { echo "FAIL: every answer carries one $h: $1: $2"; exit 1; }
  done
}
for p in / /_gallery /decks/a.html "/decks/a.html?static=1" /_index.json /_notes /_checks /_versions.json /_events /_viewer.js /_viewer.css /shots/one.png /decks /auth/walk.json /nope; do has_common "GET $p" "$(heads "$base$p")"; done
has_common "HEAD a page" "$(heads -I "$base/decks/a.html")"
has_common "a 304" "$(heads -H 'If-Modified-Since: Fri, 01 Jan 2100 00:00:00 GMT' "$base/shots/one.png")"
has_common "a 403 on Host" "$(heads -H 'Host: evil.example' "$base/")"
has_common "a refused POST" "$(heads -X POST --data '{}' "$base/_note")"
has_common "a recorded POST" "$(heads -X POST -H 'X-Design-Kit-Decision: 1' --data "$(with_cid '{"board":"a.html","picked":1}')" "$base/_decision")"
has_common "an unknown method" "$(heads -X PUT "$base/")"
rm -f "$tmp/decks/x.svg" "$tmp/decks/X.SVG" "$tmp/decks/x.xhtml" "$tmp/decks/x.xml" "$tmp/decks/x.pdf"

# a page in its own origin: /_page names its signed URL, /_c/ answers that page and the files it may load under the page's policy, /_allow lists the hosts it may load from
bad=""; say() { echo "FAIL: $1"; bad=1; }
answer() { head -c 200 "$tmp/.resp" | tr -d ' \n'; }
same() { [ "$2" = "$3" ] || say "$1: got $2, want $3"; }
own='motion/a;b, c ü'; mkdir -p "$tmp/$own/sub" "$tmp/$own/.d" "$tmp/motion/y" "$tmp/decks/folder.html" "$tmp.out"
printf '<!doctype html><html><head><title>Own &amp; only</title></head><body><h1>own</h1></body></html>' | tee "$tmp/$own/two.html" "$tmp/motion/y/index.html" > "$tmp/$own/index.html"
printf '<svg xmlns="http://www.w3.org/2000/svg"><script>1</script></svg>' > "$tmp/$own/x.svg"
printf 'export default 1' | tee "$tmp/$own/.m.js" "$tmp/$own/.d/m.js" "$tmp.out/m.js" > "$tmp/$own/sub/m.js"
ln -s "$tmp.out/m.js" "$tmp/$own/out.js"; ln -s "$tmp.out" "$tmp/$own/outdir"; ln -s ../../workshop.json "$tmp/$own/state.json"; ln -s ../../auth "$tmp/$own/in"
ln -s ../../decks/a.html "$tmp/$own/a.txt"; ln -s ../../shots/one.png "$tmp/$own/one.png"; ln -s sub/m.js "$tmp/$own/near.js"; ln -s sub/m.js "$tmp/$own/usage.jsonl"; ln -s "../$own/sub/m.js" "$tmp/shots/m.js"; mkfifo "$tmp/$own/pipe"
printf '<h1>OUTSIDE</h1>' > "$tmp.out/p.html"; ln -s "$tmp.out/p.html" "$tmp/decks/out.html"; ln -s ../artifacts/.versions/a/v1.html "$tmp/decks/linked.html"
page_of() { curl -s -G --data-urlencode "page=$1" "$base/_page"; }
field() { python3 -c 'import json,sys; print(json.load(sys.stdin)[sys.argv[1]])' "$1" 2>/dev/null || true; }
src="$(page_of "$own/index.html" | field src)"; at="${src%/index.html}"; rest="${src#/_c/*/}"; seg="${src#/_c/}"; seg="${seg%%/*}"
live="$(code "$base${src:-/_c/}")"; same "a page is served at the URL /_page gives it" "$live $(grep -c '<h1>own</h1>' "$tmp/.resp")" "200 1"
# gone <claim> <path>: 404 to GET and HEAD, while the segment's own page answers (a server without the route fails too). One line it can print: HEAD of a symlinked folder under /_c/ is 404
gone() {
  local c; [ "$live" = 200 ] || { say "$1: its own page got $live"; return; }
  c="$(code --path-as-is "$base$2")"; [ "$c" = 404 ] && ! grep -q 'SECRET\|export\|PNG\|<h1>\|<svg' "$tmp/.resp" || say "$1: GET $2 got $c"
  c="$(code --path-as-is -I "$base$2")"; [ "$c" = 404 ] || say "HEAD of $1: $2 got $c"
}
gone "a wrong token is 404" "/_c/AAAAAAAAAAAAAAAAAAAAAA${seg:22}/$rest"
for s in x "${seg%%.*}" "$seg.s.s" "${seg%%.*}%2e${seg#*.}" %2e%2e; do gone "a malformed segment is 404" "/_c/$s/$rest"; done
for p in "/_c/$seg" "/_c/$seg/"; do gone "a segment with no path is 404" "$p"; done
for p in "/_c/$seg/decks/a.html" "/_c/$seg/motion/y/index.html" "$at/two.html" "$at/sub/../../../decks/a.html" "/_c/$seg/motion/%2e%2e/decks%2Fa.html"; do gone "another page's path under a valid token is 404" "$p"; done
gone "a framed token used as static is 404" "/_c/$seg.s/$rest"
gone "a symlinked file under /_c/ is 404" "$at/out.js"
gone "a symlinked folder under /_c/ is 404" "$at/outdir/m.js"
for p in "$at/.m.js" "$at/.d/m.js" "/_c/$seg/.preview.key"; do gone "a dot path under /_c/ is 404" "$p"; done
for p in "$at/state.json" "$at/usage.jsonl" "$at/in/walk.json" "/_c/$seg/auth/walk.json" "/_c/$seg/workshop.json"; do gone "a never-served file under /_c/ is 404" "$p"; done
for p in "$at/a.txt" "$at/one.png" "/_c/$seg/shots/one.png" "/_c/$seg/shots/m.js"; do gone "a file the page may not load, by its path or through a link, is 404" "$p"; done
for p in "$at/" "$at/sub" "$at/sub/" "$at/sub%2f" "$at/pipe" "$at/gone.js" "$at/%00"; do gone "what is no file under /_c/ is 404" "$p"; done
printf '<h1>t</h1>' > "$tmp/decks/turn.html"; turn="$(page_of decks/turn.html | field src)"; same "a page is served until it becomes a link out" "$(code "$base${turn:-/_c/}")" 200
for p in "$tmp.out/p.html" ../artifacts/.versions/a/v1.html; do ln -sf "$p" "$tmp/decks/turn.html"; gone "a page that became a link out of the docroot or to a never-served file is 404" "$turn"; done
for p in sub/m.js near.js; do same "a file in the page's own folder is served: $p" "$(code "$base$at/$p") $(answer)" "200 exportdefault1"; done
for p in "$src" "$at/x.svg" "$at/gone.js"; do
  hd="$(heads -H 'Sec-Fetch-Dest: document' "$base$p" | sed -n '1s/^[^ ]* \([0-9]*\).*/\1/p;s/^Location: //p' | tr '\n' ' ')"; same "a framed segment opened as a document is 303 to the page URL: GET $p" "$hd" "303 /motion/a%3Bb%2C%20c%20%C3%BC/index.html "
  c="$(code -I -H 'Sec-Fetch-Dest: document' "$base$p")"; same "a framed segment opened as a document is 303 to the page URL: HEAD $p" "$c" 303
  for d in "-H Sec-Fetch-Dest:document" -I ""; do hd="$(heads $d "$base$p")"; same "every answer under /_c/ is no-store: ${d:-GET} $p" "$(printf '%s\n' "$hd" | grep -cxF 'Cache-Control: no-store')" 1; done
done
hd="$(heads -H 'Sec-Fetch-Dest: document' "$base$src?still=1&key=x" | sed -n 's/^Location: //p')"; same "that 303 keeps the query, the key left out" "$hd" "/motion/a%3Bb%2C%20c%20%C3%BC/index.html?still=1"
same "a framed segment in a frame is the page" "$(code -H 'Sec-Fetch-Dest: iframe' "$base$src")" 200
same "a valid segment passes neither the Host check nor the service worker check" "$(code -H 'Host: evil.example' "$base$src") $(code -I -H 'Service-Worker: script' "$base$src")" "403 404"
same "a POST under /_c/ is no route" "$(code -X POST --data '{}' "$base$src")" 501
python3 - "$here" "$tmp" "$port" "$own/index.html" "$src" <<'PY' || bad=1
import hashlib, http.client, importlib.util, json, mimetypes, os, sys
from urllib.parse import quote
here, root, port, page, src = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5]
spec = importlib.util.spec_from_file_location("dkserve", here + "/serve.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
failed = []
def eq(claim, got, want):
    if got != want: failed.append("FAIL: %s: got %.400r, want %.400r" % (claim, got, want))
def ask(path, method="GET", **headers):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
    con.request(method, path, headers={k.replace("_", "-"): v for k, v in headers.items()})
    r = con.getresponse()
    return r.status, r.headers, r.read()
def about(page, **headers):
    status, _, body = ask("/_page?page=" + quote(page), **headers)
    try: return status, json.loads(body)
    except ValueError: return status, None

host, seg, encoded = "127.0.0.1:%d" % port, (src.split("/") + ["", "", ""])[2], "/motion/a%3Bb%2C%20c%20%C3%BC/index.html"
eq("/_page answers the fields of decision 21 on loopback", about(page), (200, {
    "page": page, "title": "Own & only", "src": "/_c/" + seg + encoded, "project": hashlib.sha256(os.path.realpath(root).encode()).hexdigest()[:12], "hosts": [], "hosts_error": None,
    "writable": True, "version": m.SERVER_VERSION, "local": "http://" + host + encoded, "state": {"items": {}, "updated": None}, "data": {}, "sources": []}))
eq("/_page says not writable at an address no write route takes", (about(page, Host="192.0.2.7:%d" % port)[1] or {}).get("writable"), False)
eq("a page with no title is named by its file", (about("decks/b.html")[1] or {}).get("title"), "b.html")
eq("/_page is for a same-origin fetch", [about(page, Sec_Fetch_Site=s)[0] for s in ("same-origin", "cross-site", "same-site", "none", "")], [200, 403, 403, 403, 403])
for name in ("decks/gone.html", "decks", "motion", page.rsplit("/", 1)[0], "shots/one.png", "", "/", "/decks/a.html", "decks//a.html", "decks/./a.html", "decks/../decks/a.html", "../" + os.path.basename(root) + "/decks/a.html",
             "artifacts/.versions/a/v1.html", "auth/x.html", "decks/a.html\0", "decks/folder.html", "decks/linked.html", "decks/out.html"):
    eq("no such page is 404: %r" % name, about(name)[0], 404)

with open(os.path.join(root, page), "rb") as fh: raw = fh.read()
with open(here + "/frame.js", "rb") as fh: client = b"<script data-design-kit-frame>" + fh.read() + b"</script>"
policy = m.isolate.page_policy("f", page, seg, [], host)
status, headers, body = ask(src)
eq("a framed page is its file with the client right after <head>, and nothing else", (status, body), (200, raw.replace(b"<head>", b"<head>" + client)))
eq("HEAD of a framed page gives its injected length", (ask(src, "HEAD")[1]["Content-Length"], ask(src, "HEAD")[2]), (str(len(body)), b""))
at = src.rsplit("/", 1)[0]
for claim, path, ctype in (("a framed page carries its policy", src, "text/html; charset=utf-8"), ("own-folder SVG carries sandbox", at + "/x.svg", "image/svg+xml"), ("a module carries the page's policy", at + "/sub/m.js", mimetypes.guess_type("m.js")[0])):
    for method in ("GET", "HEAD"):
        status, headers, _ = ask(path, method, If_Modified_Since="Fri, 01 Jan 2100 00:00:00 GMT")
        eq("%s: %s" % (claim, method), [status] + [headers.get_all(h) for h in ("Content-Type", "Content-Security-Policy", "Access-Control-Allow-Origin", "Cross-Origin-Resource-Policy", "X-Content-Type-Options", "Referrer-Policy", "X-DNS-Prefetch-Control")],
           [200, [ctype], [policy], ["*"], ["cross-origin"], ["nosniff"], ["no-referrer"], ["off"]])
eq("a page reads the 404 of a file it may load, never of another path", [ask(p)[1]["Access-Control-Allow-Origin"] for p in (at + "/gone.js", "/_c/" + seg + "/decks/a.html")], ["*", None])
eq("that policy is the page's: sandboxed, framed here alone", (policy.startswith("sandbox allow-scripts "), policy.endswith("; frame-ancestors http://" + host)), (True, True))
print("\n".join(failed), end="\n" if failed else "")
sys.exit(1 if failed else 0)
PY
has_common "/_page" "$(heads "$base/_page?page=decks/a.html")"
has_common "a 404 under /_c/" "$(heads "$base/_c/x/decks/a.html")"
# a static segment opens top-level; on one connection the next answer is the control origin's again; a page is what ends in .htm or goes out as text/html; a docroot reached by a link is its real path
python3 - "$here/serve.py" "$tmp" <<'PY' || say "a static segment, the answer after it, a page by its type, a linked docroot"
import hashlib, http.client, importlib.util, json, mimetypes, os, sys, threading, time
mimetypes.add_type("text/html", ".dkpage"); mimetypes.add_type("text/plain", ".htm")
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
class H(m.Handler):
    root, state, protocol_version = sys.argv[2] + "/.lnk", {"version": 0, "last": time.monotonic(), "streams": 0}, "HTTP/1.1"
os.symlink(sys.argv[2], H.root)
srv = m.ThreadingHTTPServer(("127.0.0.1", 0), H); srv.daemon_threads = True
threading.Thread(target=srv.serve_forever, daemon=True).start()
con = http.client.HTTPConnection("127.0.0.1", srv.server_port, timeout=5)
def ask(method, path, **headers):
    con.request(method, path, headers=headers); r = con.getresponse(); body = r.read()
    return r, body
src, got = m.isolate.content_url("decks/a.html", "s"), []
for method, path, headers in (("GET", src, {"Sec-Fetch-Dest": "document"}), ("HEAD", "/shots/one.png", {})):
    r, _ = ask(method, path, **headers)
    got.append((r.status, r.getheader("Cross-Origin-Resource-Policy"), r.getheader("Access-Control-Allow-Origin"), r.getheader("Content-Security-Policy")))
for name in ("decks/x.dkpage", "decks/x.htm"):
    with open(os.path.join(H.root, name), "w") as fh: fh.write("<h1>x</h1>")
    found, body = ask("GET", "/_page?page=" + name)
    page = json.loads(body) if found.status == 200 else {}
    framed, _ = ask("GET", page.get("src", "/_c/"))
    _, viewer = ask("GET", "/" + name)
    got.append((found.status, page.get("project"), framed.status, framed.getheader("Content-Type"), ('data-page="%s"' % name).encode() in viewer))
apart, beside = {}, m.isolate.content_url("motion/y/index.html", "f").rsplit("/", 1)[0]
for name in ("report.html.gz", "x.dkpage", "x.htm", "x.txt"):
    with open(os.path.join(H.root, "motion/y", name), "w") as fh: fh.write("x")
    apart[name] = [ask("GET", at + name)[0].status for at in ("/_page?page=motion/y/", beside + "/")]
srv.shutdown()
policy = m.isolate.page_policy("s", "decks/a.html", src.split("/")[2], [], "127.0.0.1:%d" % srv.server_port)
page = (200, hashlib.sha256(os.path.realpath(sys.argv[2]).encode()).hexdigest()[:12], 200, "text/html; charset=utf-8", True)
assert got == [(200, "cross-origin", "*", policy), (200, "same-origin", None, None), page, page], got
assert apart == {"report.html.gz": [404, 200], "x.dkpage": [200, 404], "x.htm": [200, 404], "x.txt": [404, 200]}, ("a file is a page or a file its folder's pages may load, never neither", apart)
PY
rm -f "$tmp/decks/x.dkpage" "$tmp/decks/x.htm" "$tmp/.lnk"
# an update on disk under a running server: the viewer's files stay those it started with, like the client and the rules it sends
mkdir "$tmp/.kit"; cp "$here/serve.py" "$here/isolate.py" "$here/picks.py" "$here/versions.py" "$here/pagedata.py" "$here/frame.js" "$here/viewer.js" "$here/viewer.css" "$tmp/.kit"
python3 - "$tmp/.kit" <<'PY' || say "an update on disk changes the viewer's files of a running server"
import http.client, importlib.util, os, sys, threading, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1] + "/serve.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
class H(m.Handler):
    root, state = sys.argv[1], {"version": 0, "last": time.monotonic(), "streams": 0}
srv = m.ThreadingHTTPServer(("127.0.0.1", 0), H); srv.daemon_threads = True
threading.Thread(target=srv.serve_forever, daemon=True).start()
def ask(path):
    con = http.client.HTTPConnection("127.0.0.1", srv.server_port, timeout=5)
    con.request("GET", path); r = con.getresponse()
    return r.status, r.read()
got = {}
for name in ("viewer.js", "viewer.css"):
    path = os.path.join(sys.argv[1], name)
    with open(path, "rb") as fh: started = (200, fh.read())
    with open(path, "ab") as fh: fh.write(b"\n/* updated */")
    got[name] = [ask("/_" + name) == started]
    os.unlink(path)
    got[name].append(ask("/_" + name) == started)
srv.shutdown()
assert got == {"viewer.js": [True, True], "viewer.css": [True, True]}, ("as it started, once changed and once deleted", got)
PY
rm -rf "$tmp/.kit"
# /_allow: the host in, on that page alone; what is refused writes nothing
allow() { code -X POST -H 'Content-Type: application/json' "$@" "$base/_allow"; }
csp() { heads "$base$(page_of "$1" | field src)" | sed -n 's/^Content-Security-Policy: //p'; }
A='X-Design-Kit-Allow: 1'; yes='{"page":"decks/a.html","host":"CDN.example.org","allow":true}'
same "/_allow without its header is 403" "$(allow -H 'X-Design-Kit-Note: 1' --data "$yes")" 403
same "/_allow with a foreign Origin is 403" "$(allow -H "$A" -H 'Origin: http://attacker.example' --data "$yes")" 403
same "/_allow with a foreign Host is 403" "$(allow -H "$A" -H 'Host: attacker.example' --data "$yes")" 403
for h in '"127.0.0.1"' '"localhost"' '"https://cdn.example.org"' '"cdn.example.org:443"' 7 null; do
  same "/_allow with a bad host is 400: $h" "$(allow -H "$A" --data '{"page":"decks/a.html","host":'"$h"',"allow":true}') $(field error < "$tmp/.resp" | cut -c1-12)" "400 host must be"
done
same "/_allow for no such page is 400" "$(allow -H "$A" --data '{"page":"shots/one.png","host":"cdn.example.org","allow":true}') $(field error < "$tmp/.resp")" "400 no such page"
same "/_allow takes allow as true or false" "$(allow -H "$A" --data '{"page":"decks/a.html","host":"cdn.example.org","allow":"no"}') $(field error < "$tmp/.resp")" "400 allow must be true or false"
same "/_allow past 8 KiB is 413" "$(allow -H "$A" --data "$(python3 -c 'print("{\"page\":\"" + "x" * 9000 + "\"}")')")" 413
[ ! -e "$tmp/.allow.json" ] || say "a refused /_allow writes nothing: $(cat "$tmp/.allow.json")"
same "/_allow lists the host" "$(allow -H "$A" -H "Origin: $base" --data "$yes") $(answer)" '200 {"hosts":["cdn.example.org"]}'
same "/_page lists the page's hosts" "$(page_of decks/a.html | field hosts) $(page_of "$own/index.html" | field hosts)" "['cdn.example.org'] []"
case "$(csp decks/a.html)" in *"; img-src data: blob: https://cdn.example.org; "*"; connect-src data: blob:; "*) ;; *) say "an allowed host is in its page's policy: $(csp decks/a.html)" ;; esac
case "$(csp "$own/index.html")" in *cdn.example.org*|"") say "an allowed host is in no other page's policy: $(csp "$own/index.html")" ;; esac
never_served /.allow.json cdn.example.org
same "/_allow removes the host" "$(allow -H "$A" --data '{"page":"decks/a.html","host":"cdn.example.org","allow":false}') $(answer)" '200 {"hosts":[]}'
printf '{"decks/a.html":["127.0.0.1","evil.local","cdn.example.org"]}' > "$tmp/.allow.json"
case "$(csp decks/a.html)" in *"; img-src data: blob: https://cdn.example.org; "*) ;; *) say "a host written in by hand is checked at read: $(csp decks/a.html)" ;; esac
printf '{"decks/a.html":' > "$tmp/.allow.json"
same "an unreadable approvals file allows nothing and says so" "$(page_of decks/a.html | field hosts) $(page_of decks/a.html | field hosts_error) $(csp decks/a.html | grep -c https:)" "[] approvals file unreadable; all hosts blocked 0"
same "Remove on an unreadable approvals file is a 400 with its reason, the file as it was" "$(allow -H "$A" --data '{"page":"decks/a.html","host":"cdn.example.org","allow":false}') $(field error < "$tmp/.resp") $(cat "$tmp/.allow.json")" \
  '400 approvals file unreadable; all hosts blocked; nothing removed until .allow.json is repaired or deleted {"decks/a.html":'
mkdir "$tmp/.allow.json.bad"
same "an approval that cannot be written is a JSON 500, the file as it was and nothing left beside it" "$(allow -H "$A" --data "$yes") $(field error < "$tmp/.resp" | cut -c1-28) $(cat "$tmp/.allow.json") $(cd "$tmp" && echo .allow*)" \
  '500 could not write .allow.json: {"decks/a.html": .allow.json .allow.json.bad .allow.lock'
rmdir "$tmp/.allow.json.bad"; rm -f "$tmp/.allow.json"
python3 - "$here/serve.py" "$tmp" "$port" <<'PY' || say "/_allow writes only with .allow.lock held"
import http.client, importlib.util, os, sys, threading, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
got = []
def send():
    con = http.client.HTTPConnection("127.0.0.1", int(sys.argv[3]), timeout=10)
    con.request("POST", "/_allow", '{"page":"decks/a.html","host":"a.io","allow":true}', {"X-Design-Kit-Allow": "1"})
    got.append(con.getresponse().status)
one = threading.Thread(target=send)
with m.locked(os.path.join(sys.argv[2], ".allow.lock")):
    one.start(); time.sleep(0.4)
    assert (got, os.path.exists(os.path.join(sys.argv[2], ".allow.json"))) == ([], False), got
one.join()
assert got == [200] and os.path.exists(os.path.join(sys.argv[2], ".allow.json")), got
PY
rm -f "$tmp/.allow.json"
# a sent Origin is http:// and the Host, letter for letter, on every write route: a page of another local port is another site
written() { cat "$tmp/decisions.jsonl" "$tmp/notes.jsonl" | wc -l; cat "$tmp/.state"/*.json 2>/dev/null || true; cat "$tmp/.data-ok.json" 2>/dev/null || true; ls -A "$tmp/.data" 2>/dev/null || true; }
rid="$(curl -s "$base/_notes?page=decks/a.html" | python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["id"])')" || { echo "FAIL: no note on decks/a.html to reply to"; exit 1; }
# an allowed source each for /_data_allow to revoke and /_data_run to start, so a refused post that got through would show in .data-ok.json or .data/
rm -rf "$tmp/.data"
python3 - "$here/serve.py" "$tmp" <<'PY' || { echo "FAIL: no source declared and allowed on decks/a.html, so the Origin cases of the data routes prove nothing"; exit 1; }
import importlib.util, sys
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
for name, every in (("origin", None), ("run", 60)):
    src = m.pagedata.source_add(sys.argv[2], m.pagedata.source_of("decks/a.html", name, ["printf", "1"], sys.argv[2], every=every))
    m.pagedata.approve(sys.argv[2], "decks/a.html", name, m.pagedata.digest(src))
PY
for r in decision note note_reply action state data_allow data_run allow; do
  case "$r" in decision) h='X-Design-Kit-Decision: 1' b="$(with_cid '{"board":"a.html","picked":7}')" ;; note) h='X-Design-Kit-Note: 1' b="$(with_cid '{"page":"decks/a.html","text":"origin"}')" ;; allow) h="$A" b="$yes" ;;
    note_reply) h='X-Design-Kit-Note: 1' b="$(with_cid '{"page":"decks/a.html","parent":"'"$rid"'","text":"origin"}')" ;;
    action) h='X-Design-Kit-Action: 1' b="$(with_cid '{"page":"decks/a.html","name":"origin","payload":{}}')" ;;
    state) h='X-Design-Kit-State: 1' b="$(with_cid '{"page":"decks/a.html","ops":[["set","origin","1"]]}')" ;;
    data_allow) h='X-Design-Kit-Data: 1' b="$(with_cid '{"page":"decks/a.html","name":"origin","revoke":true}')" ;;
    data_run) h='X-Design-Kit-Data: 1' b="$(with_cid '{"page":"decks/a.html","name":"run","interval":true}')" ;; esac
  n="$(written)"
  for o in "http://127.0.0.1:1" "http://localhost:$port" "https://127.0.0.1:$port" "$base/" "http://127.0.0.1" null; do
    same "a sent Origin must equal http:// and the Host: /_$r from $o" "$(code -X POST -H "$h" -H "Origin: $o" --data "$b" "$base/_$r")" 403
  done
  same "an empty Origin was sent: /_$r" "$(code -X POST -H "$h" -H 'Origin;' --data "$b" "$base/_$r")" 403
  [ "$(written)" = "$n" ] && [ ! -e "$tmp/.allow.json" ] || say "a refused Origin writes nothing: /_$r"
  same "the server's own Origin passes: /_$r" "$(code -X POST -H "$h" -H "Origin: http://localhost:$port" --data "$b" "http://localhost:$port/_$r")" 200
  # the run that post started has stored its value before the next route's count is taken
  [ "$r" != data_run ] || for _ in $(seq 50); do compgen -G "$tmp/.data/*.json" >/dev/null && break; sleep 0.1; done
done
# and on the routes that read them back
for r in "_notes?page=decks/a.html" "_checks?page=decks/a.html" "_page?page=decks/a.html" "_data?page=decks/a.html"; do
  for o in "http://127.0.0.1:1" "http://localhost:$port" "https://127.0.0.1:$port" "$base/" "http://127.0.0.1" null http://attacker.example; do
    same "a sent Origin must equal http:// and the Host: /$r from $o" "$(code -H "Origin: $o" "$base/$r")" 403
  done
  same "an empty Origin was sent: /$r" "$(code -H 'Origin;' "$base/$r")" 403
  same "the server's own Origin passes: /$r" "$(code -H "Origin: http://localhost:$port" "http://localhost:$port/$r")" 200
done
# a post that names another project (a viewer left open while another project's server took this port) records nothing; one with none is as before
mine="$(curl -s "$base/_page?page=decks/a.html" | python3 -c 'import json,sys; print(json.load(sys.stdin)["project"])')"
for r in decision note note_reply action state data_allow data_run allow; do
  case "$r" in decision) h='X-Design-Kit-Decision: 1' b="$(with_cid '{"board":"a.html","picked":7}')" ;; note) h='X-Design-Kit-Note: 1' b="$(with_cid '{"page":"decks/a.html","text":"project"}')" ;; allow) h="$A" b="$yes" ;;
    note_reply) h='X-Design-Kit-Note: 1' b="$(with_cid '{"page":"decks/a.html","parent":"'"$rid"'","text":"origin"}')" ;;
    action) h='X-Design-Kit-Action: 1' b="$(with_cid '{"page":"decks/a.html","name":"origin","payload":{}}')" ;;
    state) h='X-Design-Kit-State: 1' b="$(with_cid '{"page":"decks/a.html","ops":[["set","origin","1"]]}')" ;;
    data_allow) h='X-Design-Kit-Data: 1' b="$(with_cid '{"page":"decks/a.html","name":"origin","revoke":true}')" ;;
    data_run) h='X-Design-Kit-Data: 1' b="$(with_cid '{"page":"decks/a.html","name":"run","interval":true}')" ;; esac
  rm -f "$tmp/.allow.json"; n="$(written)"
  same "a post naming another project is 409: /_$r" "$(code -X POST -H "$h" --data "${b%\}},\"project\":\"000000000000\"}" "$base/_$r") $(answer)" "409 {\"recorded\":false,\"error\":\"thisaddressservesanotherprojectnow;nothingwasrecorded\"}"
  [ "$(written)" = "$n" ] && [ ! -e "$tmp/.allow.json" ] || say "a post naming another project writes nothing: /_$r"
  same "a post naming this project passes: /_$r" "$(code -X POST -H "$h" --data "${b%\}},\"project\":\"$mine\"}" "$base/_$r")" 200
done
[ -z "$bad" ] || exit 1
rm -rf "$tmp/.data" "$tmp/.data.json" "$tmp/.data-ok.json" "$tmp/.data.lock"
rm -rf "$tmp.out" "$tmp/motion" "$tmp/decks/folder.html" "$tmp/decks/out.html" "$tmp/decks/linked.html" "$tmp/decks/turn.html" "$tmp/shots/m.js"
# an artifact's versions: /_versions.json lists them with no path, ?v=N views one, its content URL serves that version alone, here and to a LAN peer with the key; reading them writes nothing
python3 - "$here/serve.py" "$tmp/.versions-case" <<'PY' || exit 1
import datetime, hashlib, html.parser, http.client, importlib.util, json, os, subprocess, sys, threading, time
from urllib.parse import quote
here, root = os.path.dirname(sys.argv[1]), sys.argv[2]
def load():
    spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    return m
m, failed = load(), []
def eq(claim, got, want):
    try:
        got, want = (got() if callable(got) else got), (want() if callable(want) else want)
    except Exception as exc:
        got, want = repr(exc), "no exception"
    if got == want:
        print("ok: " + claim, flush=True)
    else:
        failed.append(claim); print("FAIL: %s: got %.900r, want %.900r" % (claim, got, want), flush=True)
def put(name, body):
    path = os.path.join(root, name); os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh: fh.write(body if isinstance(body, bytes) else body.encode())
PAGE, KEY, HEADLESS = "artifacts/a.html", "Zx9_-Zx9_-Zx9_-Zx9_-ab", "Mozilla/5.0 (X11) HeadlessChrome/130"
ARTS, LEDGER_PATH = os.path.join(root, "artifacts"), os.path.join(root, "artifacts", "a.versions.json")
doc = lambda title, text: "<!doctype html><html><head><title>%s</title></head><body><p>%s</p></body></html>" % (title, text)
put(PAGE, doc("live", "live")); put("decks/d.html", doc("deck", "deck"))
for n in range(1, 26): put("artifacts/.versions/a/v%d.html" % n, doc("v%d" % n, "version %d" % n))
os.mkdir(os.path.join(ARTS, ".versions", "a", "v4.src"))
LEDGER = json.dumps({"slug": "a", "versions": [{"v": n, "date": "2026-11-%02dT10:00:00+00:00" % n, "bytes": 100 + n, "sha256": "0" * 64, "source": n % 2 == 0} for n in range(1, 26)]})
put("artifacts/a.versions.json", LEDGER)
for name in ("artifacts/a.versions.json.bad", "artifacts/a.versions.json.bad.1"): put(name, '{"s":"SECRET"}')
put(".allow.json", json.dumps({PAGE: ["cdn.example.org"]}))
with open(os.path.join(ARTS, ".versions", "a", "v2.html"), "rb") as fh: V2 = fh.read()
def tree():
    """Every file and folder under the docroot, dot ones included, each file by its sha256."""
    found = {}
    for top, dirs, files in os.walk(root):
        found.update((os.path.relpath(os.path.join(top, d), root), "folder") for d in dirs)
        for f in files:
            with open(os.path.join(top, f), "rb") as fh: found[os.path.relpath(os.path.join(top, f), root)] = hashlib.sha256(fh.read()).hexdigest()
    return found
before = tree()
class H(m.Handler):
    root, state = root, {"version": 0, "last": time.monotonic(), "streams": 0}
class Far(H):
    """A LAN peer: not this machine's address, at a server that holds a key."""
    key = KEY
    def setup(self):
        super().setup()
        self.client_address = ("192.0.2.7", 50000)
servers = [m.ThreadingHTTPServer(("127.0.0.1", 0), kind) for kind in (H, Far)]
for srv in servers:
    srv.daemon_threads = True; threading.Thread(target=srv.serve_forever, daemon=True).start()
near, far = (srv.server_port for srv in servers)
host = "127.0.0.1:%d" % near
def ask(path, port=near, **headers):
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
    con.request("GET", path, headers={k.replace("_", "-"): v for k, v in headers.items()})
    r = con.getresponse()
    return r.status, r.headers, r.read()
def listed(query, port=near, **headers):
    status, _, body = ask("/_versions.json?" + query, port, **headers)
    try: return status, json.loads(body)
    except ValueError: return status, body[:200]
def entry(n):
    return {"v": n, "date": "2026-11-%02dT10:00:00+00:00" % n, "bytes": 100 + n, "source": n % 2 == 0}
def body_of(body):
    """A document's body attributes and its title."""
    found = {}
    class P(html.parser.HTMLParser):
        at = None
        def handle_starttag(self, tag, attrs):
            self.at = tag
            if tag == "body": found["body"] = dict(attrs)
        def handle_data(self, data):
            if self.at == "title": found.setdefault("title", data)
    P().feed(body.decode())
    return found.get("body") or {}, found.get("title")

status, _, body = ask("/_versions.json?page=" + PAGE)
eq("the versions list gives number, date, size and source copy, never a path", lambda: (status, json.loads(body) if status == 200 else body[:200], b"/" in body),
   (200, {"slug": "a", "newest": 25, "changed": False, "versions": [entry(n) for n in range(25, 5, -1)], "older": True, "restore": True}, False))
eq("older versions page by number: before=6 lists 5 to 1, and nothing older", lambda: [listed("page=%s&before=%s" % (PAGE, b)) for b in (6, 22)],
   [(200, {"slug": "a", "newest": 25, "changed": False, "versions": [entry(n) for n in range(5, 0, -1)], "older": False, "restore": True}),
    (200, {"slug": "a", "newest": 25, "changed": False, "versions": [entry(n) for n in range(21, 1, -1)], "older": True, "restore": True})])
MARK = os.path.join(ARTS, ".versions", "a.changed")
def marked():
    got = []
    for make in (lambda: put("artifacts/.versions/a.changed", '{"session": "s", "date": "d"}'), lambda: os.symlink("gone", MARK)):
        make()
        try: got.append(listed("page=" + PAGE)[1]["changed"])
        finally: os.unlink(MARK)
    return got + [listed("page=" + PAGE)[1]["changed"]]
eq("the list says when the artifact changed since its newest version", marked, [True, True, False])
def from_disk(n):
    st = os.stat(os.path.join(ARTS, ".versions", "a", "v%d.html" % n))
    return {"v": n, "date": datetime.datetime.fromtimestamp(st.st_mtime, datetime.timezone.utc).replace(microsecond=0).isoformat(), "bytes": st.st_size, "source": n == 4}
def unreadable():
    names, got = sorted(os.listdir(ARTS)), []
    def both_pages():
        first, rest = listed("page=" + PAGE)[1], listed("page=%s&before=6" % PAGE)[1]
        return first["newest"], first["older"], first["versions"] + rest["versions"], rest["older"]
    try:
        with open(LEDGER_PATH, "w") as fh: fh.write("{")
        got.append(both_pages())
        with open(LEDGER_PATH) as fh: got.append((fh.read(), sorted(os.listdir(ARTS)) == names))
        os.unlink(LEDGER_PATH); put("artifacts/.linked.json", LEDGER.replace("2026-11-", "through the link ")); os.symlink(".linked.json", LEDGER_PATH)
        got.append(both_pages())
    finally:
        for p in (LEDGER_PATH, os.path.join(ARTS, ".linked.json")):
            if os.path.lexists(p): os.unlink(p)
        put("artifacts/a.versions.json", LEDGER)
    return got
eq("an unreadable ledger is listed from the files on disk and left where it is", unreadable,
   lambda: [(25, True, [from_disk(n) for n in range(25, 0, -1)], False), ("{", True), (25, True, [from_disk(n) for n in range(25, 0, -1)], False)])
SHAPE = "page must be artifacts/<slug>.html with a slug of a-z, 0-9 and -, and before a positive integer"
asked = ["page=" + quote(p, safe="") for p in ("artifacts/A.html", "artifacts/a_b.html", "artifacts/x/a.html", "decks/d.html", "artifacts/a.htm", "artifacts/../artifacts/a.html", "artifacts/.html", "")]
asked += ["", "page=%s&page=%s" % (PAGE, PAGE)] + ["page=%s&before=%s" % (PAGE, b) for b in ("0", "-1", "x", "1.5", "", "06", "2&before=3")]
eq("a page that is not artifacts/<slug>.html, or a before that is not a positive integer, is 400 with no versions", lambda: [listed(q) for q in asked], [(400, {"recorded": False, "error": SHAPE})] * len(asked))
eq("an artifact that is not there is 404 with no versions", lambda: listed("page=artifacts/none.html"), (404, {"recorded": False, "error": "no such artifact"}))
OWN = "an artifact's versions are given to this preview's own pages only"
eq("the list is for the preview's own pages: a cross-site fetch or a foreign Origin is 403",
   lambda: [listed("page=" + PAGE, **h) for h in ({"Sec_Fetch_Site": "cross-site"}, {"Sec_Fetch_Site": "same-site"}, {"Sec_Fetch_Site": "none"}, {"Origin": "http://evil.example"}, {"Origin": "http://127.0.0.1:1"}, {"Origin": "null"})]
   + [listed("page=" + PAGE, Sec_Fetch_Site="same-origin", Origin="http://" + host)[0]], [(403, {"recorded": False, "error": OWN})] * 6 + [200])
def version_view():
    status, headers, body = ask("/%s?v=2" % PAGE)
    attrs, title = body_of(body)
    pstatus, _, pbody = ask("/_page?page=%s&v=2" % PAGE)
    about = json.loads(pbody) if pstatus == 200 else {}
    fstatus, fheaders, fbody = ask(about.get("src", "/_c/"), Sec_Fetch_Dest="iframe")
    live = json.loads(ask("/_page?page=" + PAGE)[2])["src"]
    return ((status, headers["Content-Security-Policy"], {k: attrs.get(k) for k in ("data-page", "data-v", "data-newest")}, title),
            (pstatus, {k: about.get(k) for k in ("page", "title", "src", "writable", "local", "v", "newest")}),
            (fstatus, fbody, fheaders["Content-Type"], fheaders["Access-Control-Allow-Origin"], fheaders["Content-Security-Policy"], ask(live, Sec_Fetch_Dest="iframe")[1]["Content-Security-Policy"]))
eq("a version view is the page's viewer address with ?v=N, its frame that version under the page's policy", version_view, lambda: (
    (200, m.isolate.viewer_policy(host), {"data-page": PAGE, "data-v": "2", "data-newest": "25"}, "v2"),
    (200, {"page": PAGE, "title": "v2", "src": m.isolate.content_url(PAGE, "f", version=2), "writable": True, "local": "http://%s/%s" % (host, PAGE), "v": 2, "newest": 25}),
    (200, m.isolate.inject(V2, m.FRAME_TAG), "text/html; charset=utf-8", "*") + (m.isolate.page_policy("f", PAGE, m.isolate.segment(PAGE, "f"), ["cdn.example.org"], host),) * 2))
def only_own():
    vsrc, live = m.isolate.content_url(PAGE, "f", version=2), m.isolate.segment(PAGE, "f")
    vseg = vsrc.split("/")[2]
    paths = [vsrc.replace(".v2/", ".v3/"), "/_c/%s.v2/%s" % (live, PAGE), "/_c/%s/artifacts/b.html" % vseg, "/_c/%s/decks/d.html" % vseg, "/_c/%s.s/%s" % (vseg, PAGE),
             load().isolate.content_url(PAGE, "f", version=2), m.isolate.content_url("decks/d.html", "f", version=1), m.isolate.content_url(PAGE, "f", version=99)]
    return [ask(p, Sec_Fetch_Dest="iframe")[0] for p in paths]
eq("a version segment opens its own page and version only", only_own, [404] * 8)
def as_document():
    vsrc = m.isolate.content_url(PAGE, "f", version=2)
    return [(r[0], r[1]["Location"]) for r in (ask(vsrc + q, Sec_Fetch_Dest="document") for q in ("", "?x=1&key=K", "?v=7&x=1"))]
eq("a framed version segment opened as a document is sent to its version view", as_document, [(303, "/artifacts/a.html?v=2"), (303, "/artifacts/a.html?x=1&v=2"), (303, "/artifacts/a.html?x=1&v=2")])
def never():
    vseg = m.isolate.segment(PAGE, "f", 2)
    names = ("artifacts/a.versions.json", "artifacts/a.versions.json.bad", "artifacts/a.versions.json.bad.1", "artifacts/.versions/a/v2.html", "artifacts/.versions/a/v4.src/")
    return [(ask("/" + n)[0], ask("/_c/%s/%s" % (vseg, n), Sec_Fetch_Dest="iframe")[0]) for n in names]
eq("dot paths and ledgers stay never served, at their own address and under a version segment", never, [(404, 404)] * 5)
def linked():
    path = os.path.join(ARTS, ".versions", "a", "v3.html")
    with open(path, "rb") as fh: was = fh.read()
    os.unlink(path); os.symlink("../../../decks/d.html", path)
    try:
        return [ask("/_page?page=%s&v=3" % PAGE)[0], ask(m.isolate.content_url(PAGE, "f", version=3), Sec_Fetch_Dest="iframe")[0], ask(m.isolate.content_url(PAGE, "s", version=3))[0], ask("/%s?v=3" % PAGE)[0]]
    finally:
        os.unlink(path); put("artifacts/.versions/a/v3.html", was)
eq("a version file that is a symlink is no version", linked, [404] * 4)
def missing():
    status, headers, body = ask("/%s?v=99" % PAGE)
    return status, headers["Content-Security-Policy"], b"Version 99 of a does not exist" in body, b'<a href="/artifacts/a.html">Back to live</a>' in body, b"<script" in body, body_of(body)
eq("a missing version says so, with Back to live, and runs no script", missing, lambda: (404, m.isolate.viewer_policy(host), True, True, False, ({"data-page": PAGE, "data-v": "99"}, "Version 99 of a")))
def not_numbers():
    got = []
    for q in ("v=forge", "v=0", "v=-1", "v=", "v=007", "v=1&v=2", "v=1000000000"):
        status, _, body = ask("/%s?%s" % (PAGE, q))
        got.append((status, b"v must be the number of a version of this artifact" in body, b"data-page" in body, b"/_c/" in body))
    status, _, body = ask("/decks/d.html?v=2")
    raw = ask("/decks/d.html?v=2", User_Agent=HEADLESS)
    return got, (status, body_of(body)[0].get("data-page"), "data-v" in body_of(body)[0]), "data-v" in body_of(ask("/" + PAGE)[2])[0], (raw[0], (raw[1]["Location"] or "").endswith("/decks/d.html?v=2"))
eq("?v= is a version number on an artifact alone: forge, 0, -1, empty, 007 or twice is 400; a deck keeps its own v", not_numbers, ([(400, True, False, False)] * 7, (200, "decks/d.html", False), False, (303, True)))
def headless():
    s1, h1, _ = ask("/%s?v=2" % PAGE, User_Agent=HEADLESS)
    s2, h2, _ = ask("/%s?x=1&v=2&static=1" % PAGE)
    s3, h3, b3 = ask(h1["Location"] or "/")
    return (s1, h1["Location"]), (s2, h2["Location"]), (s3, b3, h3["Content-Security-Policy"])
eq("a headless browser at ?v=N is sent to that version's static segment", headless, lambda: (
    (303, m.isolate.content_url(PAGE, "s", version=2)), (303, m.isolate.content_url(PAGE, "s", version=2) + "?x=1"),
    (200, m.isolate.inject(V2, m.FRAME_TAG), m.isolate.page_policy("s", PAGE, m.isolate.segment(PAGE, "s", 2), ["cdn.example.org"], host))))
def lan():
    keyed = {"Cookie": "design_kit_key=" + KEY}
    s1, l1 = listed("page=" + PAGE, far, **keyed)
    s2, _, b2 = ask("/%s?v=2" % PAGE, far, **keyed)
    s3, _, b3 = ask("/_page?page=%s&v=2" % PAGE, far, **keyed)
    about = json.loads(b3) if s3 == 200 else {}
    s4, _, b4 = ask(about.get("src", "/_c/"), far, Sec_Fetch_Dest="iframe")
    keyless = [ask(p, far)[0] for p in ("/_versions.json?page=" + PAGE, "/%s?v=2" % PAGE, "/_page?page=%s&v=2" % PAGE)]
    return (s1, l1.get("restore"), l1.get("versions") == [entry(n) for n in range(25, 5, -1)]), (s2, body_of(b2)[0].get("data-v")), (s3, about.get("v"), about.get("writable")), (s4, b4), keyless
eq("a LAN peer with the key lists and opens versions, restore false; one without it gets 403", lan, lambda: ((200, False, True), (200, "2"), (200, 2, False), (200, m.isolate.inject(V2, m.FRAME_TAG)), [403] * 3))
def cli():
    got = []
    for more, query in (([], ""), (["--before", "6"], "&before=6")):
        r = subprocess.run([sys.executable, "-I", os.path.join(here, "versions.py"), "list", ARTS, "a"] + more, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=30)
        route = listed("page=" + PAGE + query)[1]
        route.pop("restore", None)
        got.append((r.returncode, json.loads(r.stdout) == route if r.stdout.strip() else r.stderr[-200:]))
    return got
eq("versions.py list prints what the route lists", cli, [(0, True), (0, True)])
for srv in servers:
    srv.shutdown(); srv.server_close()
eq("reading versions writes nothing", lambda: sorted(set(tree().items()) ^ set(before.items())), [])
sys.exit(1 if failed else 0)
PY
rm -rf "$tmp/.versions-case"
# /_restore: the write routes' chain for this machine's viewer alone, one version per cid, a held lock's 423 within the viewer's 10 s, a bundle beside it, a full disk and a failed step
mkdir -p "$tmp/artifacts/.src/rs"
for t in one two; do
  printf '<h1>%s</h1>' "$t" > "$tmp/artifacts/.src/rs/index.html"
  python3 -I "$here/artifact-bundle.py" "$tmp/artifacts/.src/rs" --out-dir "$tmp/artifacts" --json > /dev/null
done
python3 - "$here" "$tmp" "$port" <<'PY' || exit 1
import errno, hashlib, http.client, importlib.util, json, os, shutil, subprocess, sys, tempfile, threading, time
here, root, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
spec = importlib.util.spec_from_file_location("dkserve", here + "/serve.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
v, failed, ART, KEY = m.versions, [], os.path.join(root, "artifacts"), "k" * 22
def eq(claim, got, want):
    try:
        got, want = (got() if callable(got) else got), (want() if callable(want) else want)
    except Exception as exc:
        got, want = repr(exc), "no exception"
    if got == want:
        print("ok: " + claim, flush=True)
    else:
        failed.append(claim); print("FAIL: %s: got %.900r, want %.900r" % (claim, got, want), flush=True)
con = http.client.HTTPConnection("127.0.0.1", port, timeout=5); con.request("GET", "/_page?page=artifacts/rs.html")
project = json.loads(con.getresponse().read())["project"]
def send(body, headers=None, port=port, path="/_restore"):
    """POST body as JSON; headers go over the defaults, a None one leaves that header out. (status, the JSON answer, or None for one that is not JSON)."""
    sent = dict({"X-Design-Kit-Restore": "1", "Content-Type": "application/json"}, **(headers or {}))
    con = http.client.HTTPConnection("127.0.0.1", port, timeout=15)
    try:
        con.request("POST", path, json.dumps(body), {k: x for k, x in sent.items() if x is not None})
        r = con.getresponse(); data = r.read()
    finally:
        con.close()
    try: return r.status, json.loads(data)
    except ValueError: return r.status, None
def ask(n, cid, **more):
    return dict({"project": project, "page": "artifacts/rs.html", "v": n, "cid": cid}, **more)
fresh = iter("0000000000000c%02x" % i for i in range(256))
def read(*parts):
    with open(os.path.join(ART, *parts), "rb") as fh: return fh.read()
def ledger():
    return json.loads(read("rs.versions.json"))["versions"]
def state():
    """Every file and folder under artifacts/, dot ones included, each file by its sha256, and restores.jsonl."""
    found = {}
    for top, dirs, files in os.walk(ART):
        found.update((os.path.relpath(os.path.join(top, d), ART), "folder") for d in dirs)
        for f in files:
            with open(os.path.join(top, f), "rb") as fh: found[os.path.relpath(os.path.join(top, f), ART)] = hashlib.sha256(fh.read()).hexdigest()
    try:
        with open(os.path.join(root, "restores.jsonl"), "rb") as fh: found["restores.jsonl"] = fh.read()
    except FileNotFoundError:
        pass
    return found

eq("/_restore of v1 writes v3 from it, with its source, and answers its number",
   lambda: [send(ask(1, "0000000000000a01")), {k: ledger()[-1].get(k) for k in ("v", "from", "cid")}, read("rs.html") == read(".versions", "rs", "v3.html"), read(".src", "rs", "index.html"), read(".versions", "rs", "replaced-3.src", "index.html")],
   [(200, {"ok": True, "version": 3, "from": 1, "source_restored": True, "repeat": False}), {"v": 3, "from": 1, "cid": "0000000000000a01"}, True, b"<h1>one</h1>", b"<h1>two</h1>"])
eq("a restore sent from a version view is taken", lambda: send(ask(2, "0000000000000a04"), {"X-Design-Kit-View": "1"}),
   (200, {"ok": True, "version": 4, "from": 2, "source_restored": True, "repeat": False}))
def once():
    kept = len(ledger())
    again, after, got = send(ask(1, "0000000000000a01")), len(ledger()), []
    sends = [threading.Thread(target=lambda: got.append(send(ask(1, "0000000000000a02")))) for _ in range(4)]
    with v.slug_lock(ART, "rs", 10):
        for t in sends: t.start()
        time.sleep(0.5)
    for t in sends: t.join()
    return [again, after - kept, sorted(s for s, _ in got), {b.get("version") for _, b in got}, sorted(b.get("repeat") for _, b in got), len(ledger()) - after]
eq("one cid is one restore: sent again, or four at once, it makes one version", once,
   [(200, {"ok": True, "version": 3, "from": 1, "source_restored": True, "repeat": True}), 0, [200] * 4, {5}, [False, True, True, True], 1])
before = state()
OTHER, HEADER, SHAPE, NUMBER = "restores are recorded from a page opened on this machine's own address", "missing X-Design-Kit-Restore header", "page must be artifacts/<slug>.html, the slug of a-z, 0-9 and -", "v must be a positive integer"
def refused():
    cases = [(ask(1, next(fresh)), {"X-Design-Kit-Restore": None}), (ask(1, next(fresh)), {"X-Design-Kit-Restore": None, "X-Design-Kit-Note": "1"})]
    cases += [(ask(1, next(fresh)), {"Origin": o}) for o in ("http://attacker.example", "http://127.0.0.1:1", "null", "http://localhost:%d" % port)]
    cases += [(ask(1, next(fresh)), {"Host": h}) for h in ("attacker.example", "192.0.2.7:%d" % port)] + [(ask(1, next(fresh), project="000000000000"), {})]
    cases += [({k: x for k, x in ask(1, None).items() if k != "cid"}, {}), (ask(1, "a" * 15), {}), (ask(1, "A" * 16), {}), (ask(1, next(fresh), pad="x" * 4096), {})]
    cases += [(ask(1, next(fresh), page=p), {}) for p in ("decks/a.html", "artifacts/sub/rs.html", "artifacts/RS.html", "artifacts/rs.htm", "../artifacts/rs.html", 7)]
    cases += [(ask(n, next(fresh)), {}) for n in (0, -1, "1", 1.5, True, None)] + [(ask(99, next(fresh)), {}), (ask(1, next(fresh), page="artifacts/none.html"), {})]
    said = [send(body, headers) for body, headers in cases]
    return [(s, b.get("error") if isinstance(b, dict) else b) for s, b in said], state() == before
eq("a restore refused for its header, Origin, Host, project, cid, size, page or version answers 403, 409, 400, 413 or 404 and writes nothing", refused,
   ([(403, HEADER)] * 2 + [(403, OTHER)] * 4 + [(403, None), (403, OTHER), (409, "this address serves another project now; nothing was recorded")] + [(400, "cid must be 16 of 0-9 a-f")] * 3
    + [(413, "body must be 1..4096 bytes")] + [(400, SHAPE)] * 6 + [(400, NUMBER)] * 6 + [(404, "version 99 of rs does not exist"), (404, "no such artifact")], True))
class Local(m.Handler):
    root, state = root, {"last": time.monotonic(), "streams": 0}
class Far(Local):
    def setup(self):
        super().setup()
        self.client_address = ("192.0.2.7", 50000)
class Keyed(Far):
    key = KEY
servers = {kind.__name__: m.ThreadingHTTPServer(("127.0.0.1", 0), kind) for kind in (Local, Far, Keyed)}
for srv in servers.values():
    srv.daemon_threads = True; threading.Thread(target=srv.serve_forever, daemon=True).start()
at = {name: srv.server_port for name, srv in servers.items()}
def lan():
    said = [send(ask(1, next(fresh)), port=at["Far"]), send(ask(1, next(fresh)), port=at["Keyed"]), send(ask(1, next(fresh)), {"Cookie": "design_kit_key=" + KEY}, port=at["Keyed"]),
            send(ask(1, next(fresh)), port=at["Keyed"], path="/_restore?key=" + KEY)]
    return [(s, b.get("error") if isinstance(b, dict) else b) for s, b in said], state() == before
FAR = "restores are recorded from this machine only"
eq("any peer but this machine is refused a restore, with the key or without, and nothing is written", lan, ([(403, FAR), (403, None), (403, FAR), (403, FAR)], True))
def held():
    with v.slug_lock(ART, "rs", 10):
        start = time.monotonic()
        said = send(ask(1, "0000000000000a03"))
        took = time.monotonic() - start
        return [said, 2.5 <= took < 10, state() == before]
eq("a restore while the slug lock is held answers 423 in about 3 s, inside the viewer's 10 s, writing nothing", held,
   [(423, {"recorded": False, "error": "another bundle or restore of rs is running"}), True, True])
def failing():
    real = m.versions.restore
    def full(*args):
        raise OSError(errno.ENOSPC, "No space left on device")
    m.versions.restore = full
    try:
        disk = send(ask(1, next(fresh)), port=at["Local"])
    finally:
        m.versions.restore = real
    os.environ["DESIGN_KIT_RESTORE_FAIL_AT"] = "artifact"
    try:
        status, said = send(ask(1, next(fresh)), port=at["Local"])
    finally:
        del os.environ["DESIGN_KIT_RESTORE_FAIL_AT"]
    return [disk, status, str((said or {}).get("error")).startswith("could not restore: injected failure at artifact"), state() == before]
eq("a full disk answers 507 and a failed step 500, nothing restored", failing, [(507, {"recorded": False, "error": "the disk is full; nothing was restored"}), 500, True, True])
for srv in servers.values():
    srv.shutdown(); srv.server_close()
def bundle(out):
    return subprocess.run([sys.executable, "-I", os.path.join(here, "artifact-bundle.py"), os.path.join(ART, ".src", "rs"), "--out-dir", out, "--json"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=60)
def race(k, delay):
    """Round k: a new source by one rename, then a bundle and, delay s later, a restore of v1, so either may take the lock first; what the ledger, the version files and the artifact are after both."""
    with open(os.path.join(ART, ".src", ".round"), "w") as fh: fh.write("<h1>round %d</h1>" % k)
    os.rename(os.path.join(ART, ".src", ".round"), os.path.join(ART, ".src", "rs", "index.html"))
    kept, start, printed = len(ledger()), threading.Barrier(2), []
    both = [threading.Thread(target=lambda: (start.wait(), time.sleep(delay), send(ask(1, "0000000000000b%02x" % k)))), threading.Thread(target=lambda: (start.wait(), printed.append(bundle(ART))))]
    for t in both: t.start()
    for t in both: t.join()
    entries = ledger()
    numbers, new = [e["v"] for e in entries], len(entries) - kept
    out = tempfile.mkdtemp()
    try:
        bundle(out)
        with open(os.path.join(out, "rs.html"), "rb") as fh: matches = v.strip_stamps(read("rs.html")) == v.strip_stamps(fh.read())
    finally:
        shutil.rmtree(out)
    done = printed[0]
    told = new == (1 if json.loads(done.stdout)["unchanged"] else 2) if done.returncode == 0 else done.stderr[-300:]
    return [new, len(set(numbers)) == len(numbers), all(hashlib.sha256(read(".versions", "rs", "v%d.html" % e["v"])).hexdigest() == e["sha256"] for e in entries),
            read("rs.html") == read(".versions", "rs", "v%d.html" % max(numbers)), matches, told]
rounds = []
def raced():
    rounds.extend(race(k, delay) for k, delay in enumerate((0, 0.02, 0.04, 0.08, 0.16), 1))  # started together, every round went restore first and the bundle never added its own
    return rounds
eq("a restore and a bundle at once never tear a file, the artifact matching its source", raced, lambda: [[r[0] if r[0] in (1, 2) else "1 or 2"] + [True] * 5 for r in rounds])
sys.exit(1 if failed else 0)
PY
never_served /restores.jsonl '"from"'
echo "ok: restores.jsonl is never served"

# token badge: a stamped page vs <docroot>/design-system/tokens.json; the design-system/ folder is not a gallery group
dr="$tmp.ds/.cc-artifacts/design-kit"
mkdir -p "$dr/design-system"; printf '{"color":{"a":{"$value":"#000"}}}' > "$dr/design-system/tokens.json"
printf '<!doctype html><html><head><title>Kit</title></head><body>k</body></html>' > "$dr/design-system/kit.html"
sha="$(python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest()[:12])' "$dr/design-system/tokens.json")"
mkdir -p "$dr/decks"
printf '<!doctype html><html><head><title>Cur</title><meta name="design-kit-tokens" content="%s none"></head><body>x</body></html>' "$sha" > "$dr/decks/cur.html"
printf '<!doctype html><html><head><title>Old</title><meta name="design-kit-tokens" content="000000000000 none"></head><body>x</body></html>' > "$dr/decks/old.html"
port2=$(( 20000 + RANDOM % 10000 ))
bash "$here/preview.sh" --docroot "$dr" --port "$port2" >/dev/null; sleep 0.4
idx="$(curl -s "http://127.0.0.1:$port2/_index.json")"
python3 -c '
import json,sys; d={p["path"]:p["tokens"] for p in json.loads(sys.argv[1])}
assert d["decks/cur.html"]["current"] is True, d
assert d["decks/old.html"]["current"] is False, d
assert not [p for p in d if p.startswith("design-system/")], d' "$idx" || { echo "FAIL: _index.json tokens: $idx"; exit 1; }
gal2="$(curl -s "http://127.0.0.1:$port2/")"
case "$gal2" in *"tokens current"*"tokens moved since build"*|*"tokens moved since build"*"tokens current"*) ;; *) echo "FAIL: badges missing in gallery"; exit 1 ;; esac
bash "$here/preview.sh" --docroot "$dr" --stop >/dev/null
# plugins before 2026-11-14 kept design-system/ at the project root: read it while the docroot holds none
mkdir -p "$tmp.ds/design-system"; mv "$dr/design-system/tokens.json" "$tmp.ds/design-system/tokens.json"
python3 - "$here/serve.py" "$dr" "$sha" <<'PY' || { echo "FAIL: the badge did not fall back to <project>/design-system/tokens.json"; exit 1; }
import importlib.util, sys
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
assert m._tokens_sha(sys.argv[2]) == sys.argv[3], m._tokens_sha(sys.argv[2])
PY
rm -rf "$tmp.ds"

# LAN key, as a unit: the peer/key decision and the redirect target are pure functions
python3 - "$here/serve.py" <<'PY' || { echo "FAIL: lan_gate / without_key unit cases"; exit 1; }
import importlib.util, sys
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
k, far = "Zx9_-Zx9_-Zx9_-Zx9_-ab", "192.168.1.9"
cases = [((None, far, "", ""), "pass"), ((k, "127.0.0.1", "", ""), "pass"), ((k, "::1", "", ""), "pass"),
         ((k, "::ffff:127.0.0.1", "", ""), "pass"), ((k, far, "", ""), "deny"), ((k, far, "key=" + k, ""), "set"),
         ((k, far, "static=1&key=" + k, ""), "set"), ((k, far, "key=" + k[:-1], ""), "deny"), ((k, far, "key=" + k + "x", ""), "deny"),
         ((k, far, "key=", ""), "deny"), ((k, far, "key=%C3%A9%00", ""), "deny"), ((k, far, "", "design_kit_key=" + k), "pass"),
         ((k, far, "", "a=1; design_kit_key=" + k), "pass"), ((k, far, "", "design_kit_key=nope"), "deny"),
         ((k, far, "", "key=" + k), "deny"), ((k, far, "", 'design_kit_key="; ;=='), "deny"), ((k, far, "key=nope", "design_kit_key=" + k), "pass"),
         ((k, far, "", "design_kit_key=" + k + "; theme=dark mode"), "pass"), ((k, far, "", "theme=dark mode; design_kit_key=" + k), "pass"),
         ((k, far, "", "flag; design_kit_key=" + k), "pass"), ((k, far, "", 'x=a"b; design_kit_key=' + k), "pass"),
         ((k, far, "", "xdesign_kit_key=" + k), "deny"), ((k, far, "", "design_kit_key=" + k + "x"), "deny")]
bad = [(a, want, m.lan_gate(*a)) for a, want in cases if m.lan_gate(*a) != want]
for path, q, want in [("/decks/a.html", "key=K", "/decks/a.html"), ("/decks/a.html", "static=1&key=K", "/decks/a.html?static=1"),
                      ("//evil.example/x", "key=K", "/evil.example/x"), ("/", "key=K&b=2", "/?b=2")]:
    if m.without_key(path, q) != want:
        bad.append(((path, q), want, m.without_key(path, q)))
for b in bad:
    print("  case, wanted, got:", b)
sys.exit(1 if bad else 0)
PY
# serve.py --lan prints its keyed URL, keeps the key in a 0600 dot-file, and a restart reuses it
mkdir -p "$tmp/k"; pk=$(( 20000 + RANDOM % 10000 ))
lan_once() { DESIGN_KIT_IDLE_MINUTES=0 DESIGN_KIT_LAN_MINUTES=0 python3 "$here/serve.py" --docroot "$tmp/k" --port "$pk" --lan > "$tmp/k.out" 2>/dev/null & local p=$!; sleep 0.5; kill "$p" 2>/dev/null || true; wait "$p" 2>/dev/null || true; }
lan_once; k1="$(cat "$tmp/k/.preview.key" 2>/dev/null || true)"
[ -n "$k1" ] && grep -q "?key=$k1" "$tmp/k.out" || { echo "FAIL: serve.py --lan printed no keyed URL: $(cat "$tmp/k.out")"; exit 1; }
[ "$(python3 -c 'import os,sys;print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$tmp/k/.preview.key")" = 0o600 ] || { echo "FAIL: .preview.key is not mode 0600"; exit 1; }
lan_once; [ "$(cat "$tmp/k/.preview.key")" = "$k1" ] && grep -q "?key=$k1" "$tmp/k.out" || { echo "FAIL: a restart changed the LAN key"; exit 1; }
# a symlinked key file is replaced, never read, chmod-ed or written through
printf 'Outside_key_0123456789abc\n' > "$tmp/k.target"; chmod 644 "$tmp/k.target"
rm -f "$tmp/k/.preview.key"; ln -s "$tmp/k.target" "$tmp/k/.preview.key"; lan_once
[ -L "$tmp/k/.preview.key" ] && { echo "FAIL: .preview.key is still a symlink after a --lan start"; exit 1; }
grep -q "?key=Outside_key" "$tmp/k.out" && { echo "FAIL: serve.py took its key through a symlink"; exit 1; }
[ "$(cat "$tmp/k.target")" = Outside_key_0123456789abc ] && [ "$(python3 -c 'import os,sys;print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$tmp/k.target")" = 0o644 ] || { echo "FAIL: the symlink's target was changed"; exit 1; }
[ "$(python3 -c 'import os,sys;print(oct(os.lstat(sys.argv[1]).st_mode & 0o777))' "$tmp/k/.preview.key")" = 0o600 ] || { echo "FAIL: the replaced .preview.key is not mode 0600"; exit 1; }
rm -f "$tmp/k/.preview.key"; ln -s "$tmp/k.planted" "$tmp/k/.preview.key"; lan_once
[ -e "$tmp/k.planted" ] && { echo "FAIL: a dangling .preview.key symlink created its target"; exit 1; }

xo="$tmp.o/x<u>y/.cc-artifacts/design-kit"
read -r p2 p3 < <(python3 -c 'import socket;s=[socket.socket() for _ in "ab"];[x.bind(("127.0.0.1",0)) for x in s];print(*(x.getsockname()[1] for x in s))')
# LAN key, end to end: a peer at 127.0.0.2, which serve.py's LOOPBACK does not name, else at this machine's own network address
lanip="$(python3 -c 'import socket
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.connect(("192.0.2.1",9)); print(s.getsockname()[0])' 2>/dev/null || true)"
far="$(python3 -c 'import socket; socket.socket().bind(("127.0.0.2", 0)); print("127.0.0.2")' 2>/dev/null || printf '%s' "$lanip")"
if [ -z "$far" ] || [ "$far" = 127.0.0.1 ]; then echo "SKIP: neither 127.0.0.2 nor a network address to send from — the LAN key ran as a unit only"
else
  out="$(bash "$here/preview.sh" --docroot "$tmp" --port "$port" --lan)"
  key="$(cat "$tmp/.preview.key" 2>/dev/null || true)"
  [ -n "$key" ] || { echo "FAIL: --lan wrote no .preview.key"; exit 1; }
  [ -n "$lanip" ] || echo "SKIP: no network address — the LAN URL preview.sh and dk share print names no host, so only its key is checked"
  case "$out" in
    *"/?key=$key"*) ;;
    *"?key=$key"*) [ -z "$lanip" ] || { echo "FAIL: preview.sh --lan URL lacks the key: $out"; exit 1; } ;;
    *) echo "FAIL: preview.sh --lan URL lacks the key: $out"; exit 1 ;;
  esac
  L="http://$far:$port"
  hc() { curl -s -o "$tmp/.resp" -w '%{http_code}' --interface "$far" "$@" || true; }
  here_hc() { curl -s -o "$tmp/.resp" -w '%{http_code}' "$@" || true; }
  for probe in / /_gallery /decks/a.html /_index.json /_viewer.js "/decks/a.html?static=1" "/decks/a.html?key=wrong" "/decks/a.html?key="; do
    for o in "" -I; do c="$(hc $o "$L$probe")"; [ "$c" = 403 ] || { echo "FAIL: $probe from a LAN peer without the key should be 403 (${o:-GET}), got $c"; exit 1; }; done
  done
  c="$(hc --max-time 2 "$L/_events")"; [ "$c" = 403 ] || { echo "FAIL: /_events from a LAN peer without the key should be 403, got $c"; exit 1; }
  c="$(hc -b "design_kit_key=wrong" "$L/decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: a wrong cookie should be 403, got $c"; exit 1; }
  c="$(hc -X POST --data '{}' "$L/decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: a POST from a LAN peer without the key should meet the key gate (403), got $c"; exit 1; }
  # first keyed visit: 200 + cookie + a meta refresh to the clean URL (a 303 measured 403 in Chrome for a link from another site)
  hdr="$(curl -s -D - -o "$tmp/.resp" --interface "$far" "$L/decks/a.html?static=1&key=$key" | tr -d '\r')"
  case "$hdr" in "HTTP/1."?" 200"*) ;; *) echo "FAIL: first keyed visit should be 200: $hdr"; exit 1 ;; esac
  grep -qF 'http-equiv="refresh" content="0;url=/decks/a.html?static=1"' "$tmp/.resp" || { echo "FAIL: first keyed visit does not refresh to the clean URL: $(cat "$tmp/.resp")"; exit 1; }
  grep -qF "$key" "$tmp/.resp" && { echo "FAIL: the cookie page echoes the key"; exit 1; }
  has_common "the cookie page" "$hdr"
  ck="$(printf '%s\n' "$hdr" | grep -i '^set-cookie:' || true)"
  case "$ck" in *"design_kit_key=$key"*HttpOnly*SameSite=Strict*) ;; *) echo "FAIL: cookie lacks the key, HttpOnly or SameSite=Strict: $ck"; exit 1 ;; esac
  c="$(hc -b "design_kit_key=$key" "$L/decks/a.html")"; [ "$c" = 200 ] && grep -q 'data-page="decks/a.html"' "$tmp/.resp" && grep -q 'id="notes" hidden' "$tmp/.resp" || { echo "FAIL: the cookie should serve the viewer, with no Notes, got $c: $(head -c 400 "$tmp/.resp")"; exit 1; }
  c="$(hc -b "design_kit_key=$key" "$L/_index.json")"; [ "$c" = 200 ] || { echo "FAIL: the cookie should serve /_index.json, got $c"; exit 1; }
  c="$(hc -b "design_kit_key=$key" --max-time 2 "$L/_events")"; [ "$c" = 200 ] || { echo "FAIL: the cookie should open /_events, got $c"; exit 1; }
  bash "$here/preview.sh" --docroot "$xo" --port "$p2" >/dev/null
  here_hc "http://127.0.0.1:$port/_gallery" >/dev/null; grep -qF "http://127.0.0.1:$p2/" "$tmp/.resp" || { echo "FAIL: the gallery on this machine does not link the second project, so the LAN case proves nothing: $(tail -c 400 "$tmp/.resp")"; exit 1; }
  c="$(hc -b "design_kit_key=$key" "$L/_gallery")"
  [ "$c" = 200 ] && ! grep -q "Other projects" "$tmp/.resp" || { echo "FAIL: the gallery over the LAN lists no other project: got $c: $(tail -c 400 "$tmp/.resp")"; exit 1; }
  echo "ok: the gallery over the LAN lists no other project"
  bash "$here/preview.sh" --docroot "$xo" --stop >/dev/null  # servers.json's own cases below want its list exact
  n="$(wc -l < "$tmp/decisions.jsonl")"
  c="$(hc -b "design_kit_key=$key" -X POST -H 'X-Design-Kit-Decision: 1' --data '{"board":"a.html","picked":9}' "$L/_decision?key=$key")"
  [ "$c" = 403 ] && [ "$(wc -l < "$tmp/decisions.jsonl")" = "$n" ] || { echo "FAIL: /_decision from a LAN peer with the key should be 403 and not append, got $c"; exit 1; }
  n="$(wc -l < "$tmp/notes.jsonl")"
  c="$(hc -b "design_kit_key=$key" -X POST -H 'X-Design-Kit-Note: 1' --data '{"text":"from a phone"}' "$L/_note?key=$key")"
  [ "$c" = 403 ] && [ "$(wc -l < "$tmp/notes.jsonl")" = "$n" ] || { echo "FAIL: /_note from a LAN peer with the key should be 403 and not append, got $c"; exit 1; }
  c="$(hc -b "design_kit_key=$key" -X POST -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"decks/a.html","parent":"'"$rid"'","text":"from a phone"}')" "$L/_note_reply?key=$key")"
  [ "$c" = 403 ] && [ "$(wc -l < "$tmp/notes.jsonl")" = "$n" ] || { echo "FAIL: /_note_reply from a LAN peer with the key should be 403 and not append, got $c"; exit 1; }
  c="$(hc -b "design_kit_key=$key" -X POST -H 'X-Design-Kit-Action: 1' --data "$(with_cid '{"page":"decks/a.html","name":"phone","payload":{"k":1}}')" "$L/_action?key=$key")"
  [ "$c" = 403 ] && [ "$(wc -l < "$tmp/notes.jsonl")" = "$n" ] || { echo "FAIL: /_action from a LAN peer with the key should be 403 and not append, got $c"; exit 1; }
  held_state="$(ls -A "$tmp/.state" 2>/dev/null; cat "$tmp/.state"/*.json 2>/dev/null || true)"
  c="$(hc -b "design_kit_key=$key" -X POST -H 'X-Design-Kit-State: 1' --data "$(with_cid '{"page":"decks/a.html","ops":[["set","origin","1"]]}')" "$L/_state?key=$key")"
  [ "$c" = 403 ] && [ "$(ls -A "$tmp/.state" 2>/dev/null; cat "$tmp/.state"/*.json 2>/dev/null || true)" = "$held_state" ] || { echo "FAIL: /_state from a LAN peer with the key should be 403 and write nothing, got $c"; exit 1; }
  echo "ok: /_state from a LAN peer with the key is 403 and writes nothing"
  python3 - "$here/serve.py" "$tmp" <<'PY' || { echo "FAIL: no source declared and allowed on decks/a.html, so the LAN data cases prove nothing"; exit 1; }
import importlib.util, sys
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
src = m.pagedata.source_add(sys.argv[2], m.pagedata.source_of("decks/a.html", "lan", [sys.executable, "-c", "print(1)"], sys.argv[2]))
m.pagedata.approve(sys.argv[2], "decks/a.html", "lan", m.pagedata.digest(src))
PY
  held_data="$(cat "$tmp/.data-ok.json"; ls -A "$tmp/.data" 2>/dev/null || true)"
  for r in data_allow data_run; do
    case "$r" in data_allow) b="$(with_cid '{"page":"decks/a.html","name":"lan","revoke":true}')" ;; data_run) b="$(with_cid '{"page":"decks/a.html"}')" ;; esac
    c="$(hc -b "design_kit_key=$key" -X POST -H 'X-Design-Kit-Data: 1' --data "$b" "$L/_$r?key=$key")"
    [ "$c" = 403 ] || { echo "FAIL: /_$r from a LAN peer with the key should be 403, got $c"; exit 1; }
  done
  c="$(hc -b "design_kit_key=$key" "$L/_data?page=decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: GET /_data from a LAN peer with the key should be 403, got $c"; exit 1; }
  sleep 0.5
  [ "$(cat "$tmp/.data-ok.json"; ls -A "$tmp/.data" 2>/dev/null || true)" = "$held_data" ] || { echo "FAIL: a LAN peer's /_data_allow or /_data_run wrote or ran something"; exit 1; }
  echo "ok: /_data_allow, /_data_run and GET /_data from a LAN peer with the key are 403, recording and running nothing"
  curl -s -N --max-time 4 --interface "$far" -b "design_kit_key=$key" "$L/_events?page=decks/a.html" > "$tmp/lan.events" & lan_events=$!
  curl -s -N --max-time 4 "http://127.0.0.1:$port/_events?page=decks/a.html" > "$tmp/here.events" & here_events=$!
  sleep 1
  c="$(npost -H 'X-Design-Kit-Note: 1' --data "$(with_cid '{"page":"decks/a.html","text":"nudge the LAN"}')")"
  wait "$lan_events" || true; wait "$here_events" || true
  [ "$c" = 200 ] && grep -qx 'event: notes' "$tmp/here.events" && ! grep -q 'notes' "$tmp/lan.events" \
    || { echo "FAIL: a note nudges this machine's stream and no LAN peer's (got $c): here $(head -c 200 "$tmp/here.events" | tr '\n' '|'), LAN $(head -c 200 "$tmp/lan.events" | tr '\n' '|')"; exit 1; }
  echo "ok: no notes nudge reaches a LAN peer's stream"
  curl -s -N --max-time 4 --interface "$far" -b "design_kit_key=$key" "$L/_events?page=decks/a.html" > "$tmp/lan.events" & lan_events=$!
  curl -s -N --max-time 4 "http://127.0.0.1:$port/_events?page=decks/a.html" > "$tmp/here.events" & here_events=$!
  sleep 1
  c="$(here_hc -X POST -H 'X-Design-Kit-Data: 1' --data "$(with_cid '{"page":"decks/a.html","name":"lan"}')" "http://127.0.0.1:$port/_data_run")"
  wait "$lan_events" || true; wait "$here_events" || true
  [ "$c" = 200 ] && grep -qx 'event: data' "$tmp/here.events" && ! grep -qx -e 'event: data' -e 'data: data' "$tmp/lan.events" \
    || { echo "FAIL: a run nudges this machine's stream and no LAN peer's (got $c): here $(head -c 200 "$tmp/here.events" | tr '\n' '|'), LAN $(head -c 200 "$tmp/lan.events" | tr '\n' '|')"; exit 1; }
  echo "ok: no data event reaches a LAN peer's stream"
  rm -rf "$tmp/lan.events" "$tmp/here.events" "$tmp/.data" "$tmp/.data.json" "$tmp/.data-ok.json" "$tmp/.data.lock"
  c="$(hc -b "design_kit_key=$key" "$L/_notes?page=decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: /_notes from a LAN peer with the key should be 403, got $c"; exit 1; }
  c="$(hc -b "design_kit_key=$key" -A "Mozilla/5.0 HeadlessChrome/130" "$L/decks/a.html?static=1")"
  [ "$c" = 200 ] && grep -q 'data-page="decks/a.html"' "$tmp/.resp" || { echo "FAIL: a LAN peer asking for the raw page should get the viewer, got $c"; exit 1; }
  # a signed content URL needs no key; what names one and what allows a host do, and a LAN peer may change nothing
  c="$(hc "$L/_page?page=decks/a.html")"; [ "$c" = 403 ] || { echo "FAIL: /_page from a LAN peer without the key should be 403, got $c"; exit 1; }
  hc -b "design_kit_key=$key" "$L/_page?page=decks/a.html" > /dev/null
  python3 - "$tmp/.resp" "$port" <<'PY' || { echo "FAIL: /_page for a LAN peer is not writable, lists no hosts and carries no state, data or sources: $(head -c 400 "$tmp/.resp")"; exit 1; }
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh: d = json.load(fh)
assert (d["page"], d["writable"], d["hosts"], d["hosts_error"], d["local"], "state" in d, "data" in d, "sources" in d) == ("decks/a.html", False, [], None, "http://127.0.0.1:%s/decks/a.html" % sys.argv[2], False, False, False), d
PY
  [ "$(curl -s "http://127.0.0.1:$port/_page?page=decks/a.html" | field hosts)" = "['cdn.example.org']" ] || { echo "FAIL: /_page lost the host /_allow listed, so a LAN peer's empty list proves nothing"; exit 1; }
  lsrc="$(field src < "$tmp/.resp")"; lseg="${lsrc#/_c/}"; lseg="${lseg%%/*}"
  for o in "" -I; do c="$(hc $o "$L$lsrc")"; [ "$c" = 200 ] || { echo "FAIL: a valid segment is served to a LAN peer with no cookie (${o:-GET}): got $c"; exit 1; }; done
  hc "$L$lsrc" > /dev/null; grep -q '<h1>a</h1>' "$tmp/.resp" || { echo "FAIL: a valid segment gave a LAN peer something else: $(head -c 200 "$tmp/.resp")"; exit 1; }
  for p in "/_c/AAAAAAAAAAAAAAAAAAAAAA${lseg:22}/decks/a.html" "/_c/$lseg.s/decks/a.html" "/_c/" "/_c/../decks/a.html" "/x/../_c/$lseg/decks/a.html" "/$lseg/_c/decks/a.html"; do
    c="$(hc --path-as-is "$L$p")"; [ "$c" = 403 ] || { echo "FAIL: a segment that does not open should meet the key gate: $p got $c"; exit 1; }
  done
  c="$(hc -X POST --data '{}' "$L$lsrc")"; [ "$c" = 403 ] || { echo "FAIL: a POST under a valid segment should meet the key gate, got $c"; exit 1; }
  c="$(hc -b "design_kit_key=$key" "$L/_c/$lseg/decks/b.html")"; [ "$c" = 404 ] || { echo "FAIL: another page under a LAN peer's valid segment should be 404, got $c"; exit 1; }
  cp "$tmp/.allow.json" "$tmp/.keep"
  for o in "$L" "http://127.0.0.1:$port"; do
    c="$(hc -b "design_kit_key=$key" -X POST -H "$A" -H "Origin: $o" --data '{"page":"decks/a.html","host":"cdn.example.org","allow":false}' "$L/_allow?key=$key")"
    [ "$c" = 403 ] && cmp -s "$tmp/.allow.json" "$tmp/.keep" || { echo "FAIL: /_allow from the LAN is 403 and writes nothing, got $c"; exit 1; }
  done
  rm -f "$tmp/.keep"
  c="$(here_hc "http://127.0.0.1:$port/decks/a.html")"; [ "$c" = 200 ] || { echo "FAIL: a loopback peer should need no key, got $c"; exit 1; }
  c="$(here_hc "http://127.0.0.1:$port/.preview.key")"; [ "$c" = 404 ] || { echo "FAIL: /.preview.key should be 404, got $c"; exit 1; }
  kill "$(cat "$tmp/.preview.pid")"; sleep 0.3
  again="$(bash "$here/preview.sh" --docroot "$tmp" --port "$port" --lan)"
  case "$again" in *"?key=$key"*) ;; *) echo "FAIL: a restart changed the LAN URL: $again"; exit 1 ;; esac
  share="$(cd "$tmp" && DESIGN_KIT_DIR="$tmp" DESIGN_KIT_PORT="$port" bash "$here/dk.sh" share "$tmp/decks/a.html" --lan 2>/dev/null)"
  case "$share" in
    *"url=http://"*"/decks/a.html?key=$key") ;;
    *"/decks/a.html?key=$key") [ -z "$lanip" ] || { echo "FAIL: dk share --lan URL lacks the key: $share"; exit 1; } ;;
    *) echo "FAIL: dk share --lan URL lacks the key: $share"; exit 1 ;;
  esac
fi

python3 - "$here" "$tmp" "$port" "$p2" "$p3" <<'PY' || exit 1
import http.client, importlib.util, json, os, select, shutil, signal, socket, subprocess, sys, time
from unittest import mock
here, root, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
spec = importlib.util.spec_from_file_location("dkserve", here + "/serve.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
dir = os.path.join(os.environ["XDG_CACHE_HOME"], "design-kit")
main, failed = os.path.basename(os.path.realpath(root)), []
def ok(claim, got, want):
    try:
        want = want() if callable(want) else want
        got = got() if callable(got) else got
    except Exception as exc:
        got = repr(exc)
    print("ok: " + claim if got == want else "FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
    if got != want:
        failed.append(claim)
def rows():
    with open(dir + "/servers.json", encoding="utf-8") as fh:
        return json.load(fh)["servers"]
def projects():
    return sorted(e["project"] for e in rows())
with open(root + "/.preview.pid", encoding="ascii") as fh:
    pid = int(fh.read())
ok("servers.json lists the running server: its port as an integer, its folder name, pid and start", lambda: [e for e in rows() if e.get("pid") == pid],
   lambda: [{"port": port, "project": main, "pid": pid, "start": m.start_token(pid)}])
sleeper, dead, proc = subprocess.Popen(["sleep", "30"]), subprocess.Popen(["true"]), None
dead.wait()
try:
    def readers():
        live = {"port": 1, "project": "kept", "pid": sleeper.pid, "start": m.start_token(sleeper.pid)}
        planted = [live, dict(live, project="restarted", start=live["start"] + "0"), dict(live, project="dead", pid=dead.pid)]
        # a pid past a C int: os.kill raises OverflowError, not OSError
        planted += [dict(live, project="port %r" % p, port=p) for p in (0, 65536, "80", True, 80.0)] + [dict(live, project="a/b"), dict(live, project="pid 2**31", pid=2 ** 31)]
        with m.locked(dir + "/servers.lock"):
            m.isolate.replace_file(dir + "/servers.json", json.dumps({"servers": rows() + planted}).encode("utf-8"))
        return [e["project"] for e in m.live_servers() if e["project"] != main]
    ok("readers hide every entry but a live pid with its own start and a port 1-65535", readers, ["kept"])
    def zombie():
        child = subprocess.Popen([sys.executable, "-c", "import sys; sys.stdin.read()"], stdin=subprocess.PIPE)
        try:
            listed = {"port": 1, "project": "zombie", "pid": child.pid, "start": m.start_token(child.pid)}
            child.stdin.close()
            os.waitid(os.P_PID, child.pid, os.WEXITED | os.WNOWAIT)  # exited, not reaped
            return [bool(listed["start"]), m._server_alive(listed)]
        finally:
            child.wait()
    ok("a zombie server is not live", zombie, [True, False])
    def ps(*said):
        """What start_token answers with no /proc on a host that is not Linux, once for each line ps prints, and the LC_ALL and TZ each ps call got."""
        told, envs = iter(said), []
        def run(args, **kw):
            envs.append([(kw.get("env") or {}).get(k) for k in ("LC_ALL", "TZ")])
            return subprocess.CompletedProcess(args, 0, next(told))
        with mock.patch.object(m.sys, "platform", "darwin"), mock.patch.object(m.subprocess, "run", run):
            return [m.start_token(2 ** 22 + 1) for _ in said], envs  # past Linux's highest pid, so no /proc entry
    ok("the ps start token is read in the C locale and UTC", lambda: ps(b"Ss   Tue Nov 28 04:57:16 2026\n")[1], [["C", "UTC0"]])
    ok("on the ps path the token is the start alone; a zombie and a gone pid have none",
       lambda: ps(b"Ss   Tue Nov 28 04:57:16 2026\n", b"Z    Tue Nov 28 04:57:16 2026\n", b"")[0], ["Tue Nov 28 04:57:16 2026", None, None])
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0)); free = s.getsockname()[1]
    before = os.stat(dir + "/servers.json").st_ino
    with m.locked(dir + "/servers.lock"):
        proc = subprocess.Popen([sys.executable, here + "/serve.py", "--docroot", root + ".srv/proj x/.cc-artifacts/design-kit", "--port", str(free)],
                                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=dict(os.environ, DESIGN_KIT_IDLE_MINUTES="0"))
        time.sleep(0.6)
        ok("a starting server writes nothing while servers.lock is held", lambda: [e for e in rows() if e.get("pid") == proc.pid], [])
    def wrote():
        said = proc.stdout.readline().decode("utf-8", "replace") if select.select([proc.stdout], [], [], 10)[0] else ""
        return [said.startswith("design-kit: serving "), os.stat(dir + "/servers.json").st_ino != before, projects()]
    ok("a server writes its entry by one rename and prunes the dead ones", wrote, [True, True, sorted([main, "kept", "proj x"])])
    def terminated():
        proc.terminate()
        return [proc.wait(5), projects()]
    ok("SIGTERM removes the server's own entry and nothing else", terminated, [0, sorted([main, "kept"])])
    def moved():
        was = os.environ["XDG_CACHE_HOME"]
        try:
            os.environ["XDG_CACHE_HOME"] = root + "/.xdg"
            got = [m._servers_dir()[0]]
            os.environ["XDG_CACHE_HOME"] = "rel/x"
            return got + [m._servers_dir()[0]]
        finally:
            os.environ["XDG_CACHE_HOME"] = was
    ok("XDG_CACHE_HOME moves servers.json, and only an absolute one", moved, [root + "/.xdg/design-kit", os.path.join(os.path.expanduser("~"), ".cache", "design-kit")])
finally:
    for p in (sleeper, proc):
        if p and p.poll() is None:
            p.kill(); p.wait()
    shutil.rmtree(root + ".srv", ignore_errors=True)
p2, p3 = int(sys.argv[4]), int(sys.argv[5])
other, d3, seen = root + ".o/x<u>y/.cc-artifacts/design-kit", [], {}
def gallery(at=port, **headers):
    con = http.client.HTTPConnection("127.0.0.1", at, timeout=5)
    try:
        con.request("GET", "/_gallery", headers=headers)
        r = con.getresponse()
        return r.status, r.read().decode("utf-8")
    finally:
        con.close()
def linked():
    subprocess.run(["bash", here + "/preview.sh", "--docroot", other, "--port", str(p2)], stdout=subprocess.DEVNULL, check=True)
    status, body = gallery()
    return [status, body.count('<a href="http://127.0.0.1:%d/">x&lt;u&gt;y</a>' % p2), "<u>" in body, root + ".o" in body, 'href="http://127.0.0.1:%d/"' % port in body]
def elsewhere():
    status, body = gallery(Host="192.0.2.7:%d" % port)
    return [status, "design-kit gallery" in body, "Other projects" in body, "127.0.0.1:%d" % p2 in body]
def killed():
    with open(other + "/.preview.pid", encoding="ascii") as fh:
        pid = int(fh.read())
    os.kill(pid, signal.SIGKILL)
    for _ in range(100):
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            return "127.0.0.1:%d" % p2 in gallery()[1]
        time.sleep(0.05)
    return "pid %d still runs" % pid
def unwritable():
    open(root + ".o/ro", "w").close()
    with open(root + ".o/d3.err", "wb") as err:
        d3.append(subprocess.Popen([sys.executable, here + "/serve.py", "--docroot", root + ".o/d3", "--port", str(p3)], stdout=subprocess.DEVNULL, stderr=err,
                                   env=dict(os.environ, XDG_CACHE_HOME=root + ".o/ro", DESIGN_KIT_IDLE_MINUTES="0")))
    for _ in range(100):
        try:
            body, seen["far"] = gallery(p3)[1], gallery(p3, Host="192.0.2.7:%d" % p3)[1]
            break
        except OSError:
            time.sleep(0.1)
    d3[0].terminate()
    d3[0].wait(5)
    with open(root + ".o/d3.err", encoding="utf-8") as fh:
        said = fh.read()
    return [body.count("Other projects are not listed:"), "Other projects</h2>" in body, "servers" in said, "not listed" in said]
try:
    ok("the gallery links another live project by its folder name, as text", linked, [200, 1, False, False, False])
    ok("a gallery asked with another Host lists no other project", elsewhere, [200, True, False, False])
    ok("a server killed outright is no longer linked", killed, False)
    ok("an unwritable cache folder is said once in the gallery, never on stderr", unwritable, [1, False, False, False])
    ok("a gallery asked with another Host says nothing of an unwritable cache folder", lambda: "not listed" in seen["far"], False)
finally:
    for p in d3:
        if p.poll() is None:
            p.kill(); p.wait()
sys.exit(1 if failed else 0)
PY
out="$(bash "$here/preview.sh" --docroot "$tmp" --stop)"
case "$out" in *stopped*) ;; *) echo "FAIL: stop: $out"; exit 1 ;; esac
[ -f "$tmp/.preview.key" ] && { echo "FAIL: --stop left .preview.key; the next LAN start should mint a new one"; exit 1; }
echo "PASS serve.test.sh"
