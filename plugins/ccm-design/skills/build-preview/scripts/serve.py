#!/usr/bin/env python3
"""design-kit preview server — one localhost URL for every design-kit surface.

Serves a docroot's pages in the viewer, each framed at a signed, sandboxed content URL (isolate.py), an artifact's versions (/_versions.json) and each version read-only at ?v=N, the gallery, which gives back the keyboard focus a thumbnail's page takes, live streams that speak once a burst of changes was quiet 300 ms or has run 2 s (a page's: reload, gone, or event: notes when a row filed under it lands, told to this machine alone; the gallery's: reload for a page added, removed or retitled, else a card line for each page that moved, that card alone refreshed where it stands, and a flow line when the workshop strip changed, that strip alone redrawn), and nine loopback write routes, one a restore of an artifact's version through versions.py and one a reply, Resolve or Reopen appended to a note's thread (/_note_reply), each thread folded on read (/_notes) and one a page's action, sent from the viewer (/_action) and one a page's saved state, a batch of its localStorage writes kept in .state/ through pagedata.py (/_state), which /_page hands back to this machine's viewer, and two for a page's live data, your Allow or Stop running of a command dk declared (/_data_allow) and a run of the approved ones (/_data_run) through pagedata.py's runner, whose values /_page, GET /_data and the stream's event: data hand to this machine's viewer alone. Refuses a foreign Host, a path or link out of the docroot or to a state file, a post from a page or another site, a note, reply, action, saved state, data approval or run, pick or approval from a version view, a LAN peer without the key, a restore from any peer but this machine, a service worker's script.
Misses: whoever holds the keyed URL, or a page's content URL, reads what it opens, over plain HTTP; a hard link to a never-served file; a raw page opened by hand (?static=1) has no viewer around it, and the gallery at ?static=1 or in a headless browser no give-back; a host without fcntl writes unlocked; writes 200 ms or more apart may be told as two bursts; a file a page loads from outside its own folder (a review's shots/) or from a node_modules folder refreshes neither its viewer nor its card, and a page in a node_modules folder is never listed, though served at its address; a restore re-sent after 50 later restores of its slug is made again; a server killed outright (SIGKILL) leaves its servers.json entry, which readers hide and the next writer prunes; a 0.21 session's rewrite of notes.jsonl nudges every page with a row in it; a command that detaches with setsid outlives the stop. The rest: rationale/design-kit-threat-model.md.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/serve.py
"""
import argparse
import base64
import contextlib
import errno
import hashlib
import hmac
import html
import importlib.util
import io
import json
import math
import os
import posixpath
import re
import secrets
import signal
import stat
import subprocess
import sys
import threading
import time
import unicodedata
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, parse_qsl, quote, unquote, unquote_plus, urlsplit

try:
    import fcntl
except ImportError:
    fcntl = None

# a page's tokens badge by whether it was built with the current design-system/tokens.json: (class, tooltip, words), indexed by that bool
BADGES = (("stale", "design-system/tokens.json changed after this page was built — rebuild it", "tokens moved since build"),
          ("ok", "built with the current design-system/tokens.json", "tokens current"))
# The gallery's. Stream lost: a role=status bar (no animation, so nothing to reduce), retries at 1, 2, 4 ... 30 s; back: reload. "card <path>": that card's thumbnail, time and badge anew, where it stands; "flow": the workshop strip, as the gallery's own address now draws it; "reload": the whole gallery.
RELOAD_JS = (
    '(function(){var b,d=0,B=' + json.dumps(BADGES) + ';'
    'function card(at){var a=[].find.call(document.querySelectorAll("a.card"),function(c){return c.getAttribute("href")==="/"+at}),f;'
    'if(!a)return location.reload();f=a.querySelector("iframe");if(f)f.setAttribute("src",f.getAttribute("src"));'
    'fetch("/_index.json",{cache:"no-store"}).then(function(r){return r.json()}).then(function(l){'
    'var p=l.find(function(x){return x.path===decodeURIComponent(at)}),t=a.querySelector(".t"),k=t.querySelector(".badge"),c;if(!p)return;'
    'a.querySelector(".p").textContent=p.path+" \\u00b7 "+p.when;if(k)k.remove();c=p.tokens.current;'
    'if(c!==null){k=document.createElement("span");k.className="badge "+B[+c][0];k.title=B[+c][1];k.textContent=B[+c][2];t.append(k)}'
    '}).catch(function(){})}'
    'function flow(){var x=new XMLHttpRequest;x.open("GET",location.href);x.responseType="document";'
    'x.onloadend=function(){var d=x.status===200&&x.response,o=document.querySelector("ol.flow"),n;if(!d)return location.reload();'
    'n=d.querySelector("ol.flow");if(o&&n)o.replaceWith(n);else if(n)document.querySelector("h1").after(n);else if(o)o.remove()};x.send()}'
    'function go(){var s;try{s=new EventSource("/_events")}catch(e){return}'
    's.onopen=function(){if(b){b.remove();location.reload()}};'
    's.onmessage=function(e){var m=/^card (\\S+)$/.exec(e.data);if(m)card(m[1]);else if(e.data==="flow")flow();else if(e.data==="reload")location.reload()};'
    's.onerror=function(){s.close();if(!b){b=document.createElement("div");b.setAttribute("role","status");'
    'b.style.cssText="position:fixed;left:8px;bottom:8px;z-index:2147483647;padding:4px 10px;border-radius:4px;'
    'background:#222;color:#fff;font:13px system-ui,sans-serif;pointer-events:none";'
    '(document.body||document.documentElement).appendChild(b);b.textContent="Preview server stopped; retrying"}'
    'd=Math.min(d?d*2:1000,30000);setTimeout(go,d)}}go()})();'
)
# The gallery's too. It listens for focus beside its 16 ms poll, which may miss a take held on the frame for a moment: rationale/derivations/plugin-design-kit.md § serve.py, 0.20.2 review
FOCUS_JS = (
    '(function(){var last=null,held=null,owed=-1e9,takes=new Map();'
    'function took(){var f=document.activeElement,now=performance.now(),t,p,g;'
    'if(f!==held&&f&&f.localName==="iframe"){t=(takes.get(f)||[]).filter(function(at){return at>now-1000});t.push(now);takes.set(f,t);owed=now;'
    'if(t.length>=3){p=document.createElement("div");p.className="still";p.setAttribute("aria-hidden","true");p.textContent=f.title;f.replaceWith(p)}}'
    'held=f;if(now<owed+200&&last)g=[last,document.getElementById("filter")].concat(Array.from(document.querySelectorAll("a.card"))).find(function(e){return e&&e.offsetParent});return g!==f&&g}'
    'document.addEventListener("focusin",function(e){if(e.target.matches("#filter,a.card,ul.others a"))last=e.target});'
    'document.addEventListener("focus",took,true);setInterval(function(){var g=took();if(g)g.focus({preventScroll:true})},16)})();'
)
# The gallery's filter: #nomatch is written only when its words change, since the observer at the end would hear that write and filter again
FILTER_JS = (
    '(function(){var f=document.getElementById("filter"),none=document.getElementById("nomatch"),m,s;if(!f)return;'
    'function hash(v){return v?"#q="+encodeURIComponent(v):location.pathname+location.search}'
    'function keep(){history.replaceState({dkFilter:[document.activeElement===f,f.selectionStart,f.selectionEnd]},"",hash(f.value))}'
    'function apply(){var q=f.value.trim().toLowerCase(),t;'
    'document.querySelectorAll("a.card").forEach(function(a){a.hidden=!!q&&((a.dataset.title||"")+"\\n"+(a.dataset.path||"")).toLowerCase().indexOf(q)<0});'
    'document.querySelectorAll(".grid").forEach(function(g){var h=g.previousElementSibling;g.hidden=!g.querySelector("a.card:not([hidden])");if(h&&h.localName==="h2")h.hidden=g.hidden});'
    't=q&&!document.querySelector("a.card:not([hidden])")?"No page matches":"";if(none.textContent!==t)none.textContent=t}'
    'm=/^#q=(.*)$/.exec(location.hash);if(m)try{f.value=decodeURIComponent(m[1])}catch(e){}'
    'apply();s=history.state&&history.state.dkFilter;'
    'if(s&&s[0])try{f.focus({preventScroll:true});f.setSelectionRange(s[1],s[2])}catch(e){}'
    'f.addEventListener("input",function(){apply();keep()});'
    '["keyup","mouseup","select","focus","blur"].forEach(function(k){f.addEventListener(k,keep)});'
    'new MutationObserver(apply).observe(document.body,{childList:true,subtree:true})})();'
)
GALLERY_SNIPPET = '<script data-design-kit-reload>' + RELOAD_JS + FOCUS_JS + FILTER_JS + '</script>'
GALLERY_SHA = base64.b64encode(hashlib.sha256((RELOAD_JS + FOCUS_JS + FILTER_JS).encode()).digest()).decode()
HERE = os.path.dirname(os.path.abspath(__file__))


def _beside(name):
    """The module in name.py beside this file, by path: render-check.py and dk.sh load this file by path too, so its folder is not on sys.path."""
    spec = importlib.util.spec_from_file_location("dk" + name, os.path.join(HERE, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _read_beside(name):
    with open(os.path.join(HERE, name), "rb") as fh:
        return fh.read()


isolate = _beside("isolate")
picks = _beside("picks")
versions = _beside("versions")
pagedata = _beside("pagedata")
ARTIFACT_PAGE = re.compile(r"artifacts/([a-z0-9-]+)\.html")
VERSION_N = re.compile(r"[1-9][0-9]{0,8}")
FRAME_TAG = b"<script data-design-kit-frame>" + _read_beside("frame.js") + b"</script>"
CONTENT, PAGE_EXT = isolate.CONTENT, isolate.PAGE_EXT  # render-check.py reads both from here
FRAME_WAIT_S = 0.3  # the longest a framed page's own part waits for its frame's parent to say the frame has a size (/_sized)
FRAME_FLOOR_S = 0.05  # and the least: a /_sized from another load of the same path, or a gallery thumbnail, gets the old fixed wait
SIZING, SIZING_LOCK = {}, threading.Lock()  # a framed GET's path: the events of its requests still waiting
POLL_S = 0.1  # how often a stream looks: changes under 0.2 s apart are one burst
QUIET_S = 0.3  # a burst is told once nothing changed this long
BURST_MAX_S = 2.0  # or once it has gone on this long since its first change, so writes under QUIET_S apart never starve a stream
PING_S = 0.75  # a stream with nothing to say still writes this often, so a client gone is noticed
GALLERY = "/_gallery"
# route -> (type, bytes); the plugin's, never the docroot's; read once, like the client and the rules: an update on disk must not mix with this server
SCRIPTS = {isolate.VIEWER_JS: ("text/javascript; charset=utf-8", _read_beside("viewer.js")), isolate.VIEWER_CSS: ("text/css; charset=utf-8", _read_beside("viewer.css"))}
# preview.sh reads this line with sed and restarts a running server of a lower version: raise it when one must not stay up after an update.
SERVER_VERSION = 8
INDEX = ("index.html", "index.htm")
KEY_FILE = ".preview.key"
KEY_COOKIE = "design_kit_key"  # not "key": cookies ignore the port, and ccm-work's server shares the host
NOTES = "notes.jsonl"
NOTES_LOCK = ".notes.lock"  # every notes.jsonl writer holds it, and dk.sh's reply and hand-out
DECISIONS_LOCK = ".decisions.lock"
CHECKS = ".checks"  # dk check's results and shots: a dot folder, so never served and never a reload
CHECK_RESULTS = "results.json"
HIDDEN = ("C", "Zl", "Zp")  # Unicode categories, "C" all five
# Variation selectors and the letters that render blank (Hangul fillers, the empty Braille cell): not C*, yet they hide text.
BLANKS = ((0x115F, 0x1160), (0x180B, 0x180F), (0x2800, 0x2800), (0x3164, 0x3164), (0xFE00, 0xFE0F), (0xFFA0, 0xFFA0), (0xE0100, 0xE01EF))
BLANK = {c for first, last in BLANKS for c in range(first, last + 1)}
WORKSHOP_ASIDE = ["workshop.json.bad"] + ["workshop.json.bad.%d" % i for i in range(1, 100)]
IGNORED = {".preview.pid", ".preview.url", ".preview.bind", KEY_FILE, "_index.json", "workshop.json", *WORKSHOP_ASIDE, "decisions.jsonl", "usage.jsonl", NOTES, versions.RESTORES}
PRIVATE_DIRS = {"auth"}
LOOPBACK_HOSTS = ("127.0.0.1", "localhost", "::1")
DECISION_MAX = 64 * 1024
NOTE_MAX = 8 * 1024
REPLY_CHARS = 2000
ACTION_MAX = 32 * 1024  # a page's action: a name, a payload of at most PAYLOAD_MAX, the page, a cid and the project
PAYLOAD_MAX = 16 * 1024  # an action's payload as compact UTF-8 JSON
ACTION_BYTES = 16000  # the most the viewer takes, measured as json.dumps here writes it (viewer.js payloadBytes): a margin under PAYLOAD_MAX
ACTION_NAME = re.compile(r"[a-z0-9][a-z0-9-]{0,39}")
# What viewer.js goes by, in its document's data-rules; hidden: the inside of a JavaScript character class.
RULES = json.dumps(dict(picks.LIMITS, hidden="".join([r"\p{%s}" % c for c in HIDDEN] + [r"\u{%X}-\u{%X}" % r for r in BLANKS]), sandbox=isolate.SANDBOX, gallery=GALLERY,
                        note_max=NOTE_MAX, reply_chars=REPLY_CHARS, action_name=ACTION_NAME.pattern, action_bytes=ACTION_BYTES, state_max=pagedata.PAGE_UNITS, key_max=pagedata.KEY_UNITS))
NOTES_EVENT = b"event: notes\ndata: notes\n\n"  # a page stream's nudge: a row filed under the page landed; never a row's words
DATA_EVENT = b"event: data\ndata: data\n\n"  # a page stream's nudge: a run stored a value or an error, or the page's sources or approvals changed; never a value
ALLOW_MAX = 8 * 1024
RESTORE_MAX = 4096  # a page, a number, a cid and the project
STATE_MAX = 2 * 1024 * 1024  # a /_state body: 256 K UTF-16 units of keys and values at JSON's worst escape of 6 bytes, and room
DATA_POST_MAX = 4 * 1024  # an Allow, a Stop running or a run request: a page, a name, a digest, a cid and the project
RESTORE_WAIT_S = 3.0  # inside the viewer's 10 s (viewer.js post)
CID = re.compile("[0-9a-f]{16}")  # made by the sender, kept for a retry of the same send
RECENT_ROWS = 50
JSONL_MAX = 2 * 1024 * 1024  # notes.jsonl and decisions.jsonl stop growing here (507): a page looping posts must not fill the disk
ROOT_KINDS = ("note", "action")  # a thread's root: a reply or status row names one as its parent
STATUSES = ("open", "addressed", "dismissed", "resolved")
MAY_SET = {"you": ("resolved", "open"), "session": ("addressed", "dismissed")}  # you from the drawer, the session with dk notes --reply
BY = ("you", "session")
PIXELS = 10 ** 7  # every posted number is clamped to +-PIXELS
PAGE_CHARS = 256  # a row's page is its path cut to this many characters
STAMP = "%Y-%m-%dT%H:%M:%SZ"
LOOPBACK = ("127.0.0.1", "::1", "::ffff:127.0.0.1")


@contextlib.contextmanager
def locked(path):
    """Holds the lock file at path exclusively; without fcntl or the file, goes on unlocked."""
    try:
        fd = os.open(path, os.O_RDWR | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    except OSError:
        fd = None
    try:
        if fd is not None and fcntl:
            fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        if fd is not None:
            os.close(fd)


def notes_lock(root):
    return locked(os.path.join(root, NOTES_LOCK))


def decisions_lock(root):
    return locked(os.path.join(root, DECISIONS_LOCK))


pagedata.isolate, pagedata.locked = isolate, locked  # one replace_file, nofollow and lock for every docroot writer


@contextlib.contextmanager
def workshop(root):
    """root's workshop.json as a dict to change, under .workshop.lock; put back in one step when changed, a file that does not parse first moved to the first free WORKSHOP_ASIDE name, else the last, and named on stderr."""
    path = os.path.join(root, "workshop.json")
    with locked(os.path.join(root, ".workshop.lock")):
        broken = False
        try:
            with open(path, "rb") as fh:
                ws = json.loads(fh.read().decode("utf-8"))
        except FileNotFoundError:
            ws = {}
        except (OSError, ValueError, RecursionError):
            ws, broken = {}, True
        ws = ws if isinstance(ws, dict) else {}
        was = json.dumps(ws)
        yield ws
        if json.dumps(ws) != was:
            names = [os.path.join(root, name) for name in WORKSHOP_ASIDE]
            aside = next((p for p in names if not os.path.lexists(p)), names[-1]) if broken else None
            isolate.replace_file(path, json.dumps(ws, indent=1).encode("utf-8"), aside)
            if aside:
                print("ccm-design: %s did not parse; moved to %s" % (path, aside), file=sys.stderr)


def checks_dir(root):
    """<root>/.checks, made 0700 when missing; OSError when it is a symlink or not a folder."""
    d = os.path.join(root, CHECKS)
    try:
        os.mkdir(d, 0o700)
    except FileExistsError:
        pass
    if not stat.S_ISDIR(os.lstat(d).st_mode):
        raise OSError("%s is not a folder" % d)
    return d


def _hidden(c):
    return unicodedata.category(c).startswith(HIDDEN) or ord(c) in BLANK


def escape(text):
    """text with control, format, separator and blank-rendering characters as JSON escapes, for page-originated text (ccm-work's skills/plan-cards/scripts/preview-feedback.sh does the same)."""
    return "".join(json.dumps(c)[1:-1] if _hidden(c) else c for c in text)


def show(row):
    """row as one line of escaped JSON."""
    return escape(json.dumps(row, ensure_ascii=False))


def _clean(value):
    """value with each lone surrogate made "?", inside lists and objects too: a page slicing through an emoji posts one, and UTF-8 cannot write it."""
    if isinstance(value, str):
        return value.encode("utf-8", "replace").decode("utf-8")
    return json.loads(json.dumps(value, ensure_ascii=False).encode("utf-8", "replace"))


def page_name(value):
    """A page path in its docroot-relative form, uncut: decks/a.html for /decks/a.html?x."""
    return "/".join(_parts(split_target(value)[0])) if isinstance(value, str) else ""


def page_arg(docroot, given):
    """A page as dk is given it, a preview URL, a path under docroot or a docroot-relative path, in page_name's form."""
    if given.startswith(("http://", "https://")):
        given = urlsplit(given).path
    head = os.path.join(docroot, "")
    if given.startswith(head):
        given = given[len(head):]
    return page_name(given)


def page_of(value):
    """A page path as the form notes are filed under: page_name cut to PAGE_CHARS."""
    return _clip(page_name(value), PAGE_CHARS)


def _clip(value, n):
    return _clean(value[:n]) if isinstance(value, str) else ""


def stamp(at=None):
    """The UTC stamp of epoch seconds at, now when None."""
    return time.strftime(STAMP, time.gmtime(at))


def _num(value):
    """A posted number clamped to +-PIXELS and rounded; NaN, Infinity, a bool or a non-number is 0."""
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return 0
    if isinstance(value, float) and not math.isfinite(value):
        return 0
    if abs(value) >= PIXELS:
        return PIXELS if value > 0 else -PIXELS
    return round(value)


def note_row(body, cid):
    """One notes.jsonl row from a posted object: every field clamped, any other key dropped; None without text."""
    text = _clip(body.get("text"), 2000)
    if not text.strip():
        return None
    a, ctx = body.get("anchor"), body.get("context") if isinstance(body.get("context"), dict) else {}
    anchor = None
    if isinstance(a, dict):
        rect = a.get("rect") if isinstance(a.get("rect"), dict) else {}
        anchor = {"selector": _clip(a.get("selector"), 512), "tag": _clip(a.get("tag"), 32), "text": _clip(a.get("text"), 200),
                  "rect": {k: _num(rect.get(k)) for k in ("x", "y", "w", "h")}}
    vp = ctx.get("viewport") if isinstance(ctx.get("viewport"), dict) else {}
    con = ctx.get("console") if isinstance(ctx.get("console"), list) else []
    return {
        "id": secrets.token_hex(4),
        "ts": stamp(),
        "cid": cid,
        "page": page_of(body.get("page")),
        "kind": "note",
        "anchor": anchor,
        "text": text,
        "context": {"viewport": {"w": _num(vp.get("w")), "h": _num(vp.get("h"))}, "theme": _clip(ctx.get("theme"), 16),
                    "console": [_clip(c, 300) for c in con if isinstance(c, str)][-5:]},
        "status": "open",
        "reply": "",
    }


def check_status(root, page):
    """What GET /_checks?page= answers: the last dk check of that page, and whether the file changed since."""
    try:
        with open(os.path.join(root, CHECKS, CHECK_RESULTS), "rb", opener=isolate.nofollow) as fh:
            results = json.loads(fh.read().decode("utf-8", "replace"))
    except (OSError, ValueError, RecursionError):
        results = {}
    r = results.get(page) if isinstance(results, dict) else None
    if not isinstance(r, dict):
        return {"page": page, "checked": False}
    try:
        moved = os.stat(os.path.join(root, *page.split("/"))).st_mtime_ns != r.get("mtime_ns")
    except OSError:
        moved = True
    return {"page": page, "checked": True, "ts": _clip(r.get("ts"), 32), "findings": _num(r.get("findings")),
            "widths": [_num(w) for w in r.get("widths", []) if isinstance(r.get("widths"), list)][:8], "changed_since": moved}


def append_rows(path, rows):
    """Append rows as one write of their JSON lines, never through a symlink; False, writing nothing, when the file would pass JSONL_MAX."""
    data = "".join(json.dumps(row, ensure_ascii=False) + "\n" for row in rows).encode("utf-8")
    fd = os.open(path, os.O_WRONLY | os.O_APPEND | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        if os.fstat(fd).st_size + len(data) > JSONL_MAX:
            return False
        os.write(fd, data)
    finally:
        os.close(fd)
    return True


def append_all_once(path, rows, held=None):
    """The rows path holds for this send: those of its last RECENT_ROWS with the cid rows share, else rows, each id drawn again while the file holds it, appended in one write; None when append_rows refuses them. Call it under path's lock; held: its rows as read under that lock."""
    held = _jsonl(path) if held is None else held
    kept = [k for k in held[-RECENT_ROWS:] if k.get("cid") == rows[0]["cid"]]
    if kept:
        return kept
    ids = {k["id"] for k in held if isinstance(k.get("id"), str)}
    for row in rows:
        while "id" in row and row["id"] in ids:
            row["id"] = secrets.token_hex(4)
        ids.add(row.get("id"))
    return rows if append_rows(path, rows) else None


def append_once(path, row):
    """The row path holds for this send: the first of its last RECENT_ROWS with row's cid, else row, appended; None when append_rows refuses it. Call it under path's lock."""
    kept = append_all_once(path, [row])
    return kept[0] if kept else None


def cap_line(name):
    """What a write refused at JSONL_MAX says: the server's 507 and dk notes --reply's exit 1."""
    return "%s has reached its %d MiB cap; move it aside to record more" % (name, JSONL_MAX // (1024 * 1024))


def filed_under(page):
    """The names a row of page may be filed under (the /_notes rule): page, and for an index page its folder's name too."""
    folder, _, name = page.rpartition("/")
    return (page, folder) if name in INDEX else (page,)


def _when(row):
    return row["ts"] if isinstance(row.get("ts"), str) else ""


def roots(rows):
    """The thread roots of rows, in file order: each row of kind note or action with an id."""
    return [r for r in rows if r.get("kind") in ROOT_KINDS and isinstance(r.get("id"), str)]


def fold(rows):
    """notes.jsonl's threads, one per root (a row of kind note or action) in file order: the root as stored with its status folded (its newest status row by ts, file order for an equal ts, else its own), a thread list of its reply and status rows in that order after a 0.21.x in-row reply (by session, at the root's ts), and waiting "you" on an open root whose newest row there is a reply by session. A row whose parent is no root, whose by is not you or session, a reply whose text is blank once stripped or a status of another word is in no thread; the first root of an id takes its rows."""
    threads, first = [], {}
    for r in roots(rows):
        t = dict(r, thread=[])
        t.pop("waiting", None)
        threads.append(t)
        first.setdefault(r["id"], t)
    for r in rows:
        t = first.get(r["parent"]) if isinstance(r.get("parent"), str) else None
        if t is None or r.get("by") not in BY:
            continue
        if r.get("kind") == "reply" and isinstance(r.get("text"), str) and r["text"].strip() or r.get("kind") == "status" and r.get("status") in STATUSES:
            t["thread"].append(r)
    for t in threads:
        t["thread"].sort(key=_when)
        legacy = t.get("reply")
        if isinstance(legacy, str) and legacy.strip():
            t["thread"].insert(0, {"kind": "reply", "id": t["id"] + "-legacy", "ts": _when(t), "page": t.get("page"), "parent": t["id"], "by": "session", "text": legacy})
        said = [x["status"] for x in t["thread"] if x["kind"] == "status"]
        if said:
            t["status"] = said[-1]
        if t.get("status") == "open" and t["thread"] and t["thread"][-1]["kind"] == "reply" and t["thread"][-1]["by"] == "session":
            t["waiting"] = "you"
    return threads


def find_root(rows, rid):
    """The first row of kind note or action whose id is rid, else None."""
    return next((r for r in roots(rows) if r["id"] == rid), None)


def thread_rows(root, by, text, status, cid):
    """What a reply to root appends, its page and parent taken from root, never from a request: a reply row when text holds more than blanks, then a status row when status is given; text clipped to REPLY_CHARS and cleaned as a note's is, its line breaks kept."""
    head = {"ts": stamp(), "cid": cid, "page": root.get("page"), "parent": root["id"], "by": by}
    text, rows = _clip(text, REPLY_CHARS), []
    if text.strip():
        rows.append(dict({"kind": "reply", "id": secrets.token_hex(4)}, **head, text=text))
    if status is not None:
        rows.append(dict({"kind": "status", "id": secrets.token_hex(4)}, **head, status=status))
    return rows


def action_row(body, cid):
    """(the notes.jsonl row of a page's action, None) when body's name and payload are well formed, else (None, why); the caller checks that its page is served."""
    name, payload = body.get("name"), body.get("payload")
    if not (isinstance(name, str) and ACTION_NAME.fullmatch(name)):
        return None, "name must be 1 to 40 of a-z, 0-9 and -, not starting with -"
    if not isinstance(payload, dict):
        return None, "payload must be a JSON object"
    payload = _clean(payload)
    if len(json.dumps(payload, separators=(",", ":"), ensure_ascii=False).encode("utf-8")) > PAYLOAD_MAX:
        return None, "payload must be at most %d bytes of JSON" % PAYLOAD_MAX
    return {"kind": "action", "id": secrets.token_hex(4), "ts": stamp(), "cid": cid,
            "page": page_of(body.get("page")), "name": name, "payload": payload, "by": "you", "status": "open"}, None


def notes_tail(root, filed):
    """A counter of the complete rows filed under one of filed that notes.jsonl gained since this call, never read through a symlink. It reads the file only when its inode, size or mtime moved, then only past the end of the last complete line it read; a file that shrank or changed inode is read whole once, each filed row in it counted."""
    path, at = os.path.join(root, NOTES), {"sig": None, "ino": None, "offset": 0, "count": 0}
    def take(judge=True):
        try:
            with open(path, "rb", opener=isolate.nofollow) as fh:
                st = os.fstat(fh.fileno())
                if st.st_ino != at["ino"] or st.st_size < at["offset"]:
                    at["ino"], at["offset"] = st.st_ino, 0
                fh.seek(at["offset"])
                data = fh.read()
        except OSError:
            at["ino"], at["offset"] = None, 0
            return 0
        end = data.rfind(b"\n") + 1
        at["offset"] += end
        if not judge:
            return 0
        n = 0
        for line in data[:end].splitlines():
            try:
                row = json.loads(line.decode("utf-8", "replace"))
            except (ValueError, RecursionError):
                continue
            n += isinstance(row, dict) and row.get("page") in filed
        return n
    def moved():
        try:
            st = os.stat(path)
        except OSError:
            return None
        return (st.st_ino, st.st_size, st.st_mtime_ns)
    def count():
        sig = moved()
        if sig != at["sig"]:
            at["sig"] = sig
            at["count"] += take() if sig else 0
        return at["count"]
    at["sig"] = moved()
    if at["sig"]:
        take(judge=False)
    return count


def lan_gate(key, peer, query, cookie):
    """One request's LAN-key verdict: "pass", "set" (a right ?key=: set the cookie, redirect without it) or "deny".
    key is None when not in LAN mode; a loopback peer always passes."""
    if key is None or peer in LOOPBACK:
        return "pass"
    want = key.encode()
    if hmac.compare_digest((parse_qs(query).get("key") or [""])[0].encode(), want):
        return "set"
    # Split by hand: SimpleCookie drops the whole header when any other cookie in it is malformed for it.
    for part in (cookie or "").split(";"):
        name, sep, value = part.strip().partition("=")
        if sep and name == KEY_COOKIE and hmac.compare_digest(value.encode(), want):
            return "pass"
    return "deny"


def split_target(target):
    """A target's (path, query), origin- or absolute-form, fragment dropped: the one parse routes, the gate and send_head share."""
    if target.startswith("/"):
        path, _, query = target.split("#", 1)[0].partition("?")
        return path, query
    try:
        u = urlsplit(target)
    except ValueError:
        return target, ""
    return u.path or "/", u.query


def _parts(path):
    """A target path's docroot-relative segments; none climbs out."""
    return [p for p in posixpath.normpath(unquote(path)).split("/") if p and p not in (".", "..")]


def opened(path):
    """(segment, mode, page, version or None for the live page, docroot-relative parts asked for) of a /_c/ path whose segment this server signed, else None."""
    if not path.startswith(CONTENT):
        return None
    seg, _, rest = path[len(CONTENT):].partition("/")
    signed = isolate.open_segment(seg)
    signed = signed + (None,) if signed else isolate.open_version(seg)
    return signed and (seg,) + signed + (_parts(rest),)


def without_key(path, query, drop=("key",)):
    """Where a first keyed visit, a framed page opened as a document or a raw page is sent: path with one leading slash (so never another host), every query field but those to drop, as it was typed (a page may read ?capture by its text)."""
    rest = "&".join(field for field in query.split("&") if unquote_plus(field.partition("=")[0]) not in drop)
    return "/" + path.lstrip("/") + ("?" + rest if rest else "")


def _lan_key(root):
    """Reuses .preview.key only as a regular file holding a key; anything else is unlinked, never followed, and replaced O_EXCL at 0600."""
    p = os.path.join(root, KEY_FILE)
    try:
        fd = os.open(p, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))
    except OSError:
        fd = None
    if fd is not None:
        with os.fdopen(fd, "rb") as fh:
            if stat.S_ISREG(os.fstat(fd).st_mode):
                key = fh.read(256).decode("ascii", "replace").strip()
                if picks.KEY.fullmatch(key):
                    if hasattr(os, "fchmod"):
                        os.fchmod(fd, 0o600)
                    return key
    try:
        os.unlink(p)
    except FileNotFoundError:
        pass
    key = secrets.token_urlsafe(16)
    with os.fdopen(os.open(p, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0), 0o600), "w") as fh:
        fh.write(key + "\n")
    return key


def _servable(parts):
    """False for state, session and hidden files: they sit in the docroot but are not pages."""
    if not parts:
        return True
    if any(p.startswith(".") for p in parts) or parts[0].lower() in PRIVATE_DIRS:
        return False
    name = parts[-1].lower()
    return name not in IGNORED and not re.search(r"\.versions\.json(\.bad(\.[0-9]+)?)?$", name)


def _real_parts(root, full):
    """full's docroot-relative parts, every symlink followed, or None when they leave root or name a never-served file."""
    if not isolate.inside(root, full):
        return None
    rel = os.path.relpath(os.path.realpath(full), os.path.realpath(root))
    parts = [] if rel == os.curdir else rel.split(os.sep)
    return parts if _servable(parts) else None


def _loopback_host(value):
    """True when a Host header or an Origin names this machine (a rebound DNS name does not)."""
    if "//" not in value:
        value = "//" + value
    try:
        return urlsplit(value).hostname in LOOPBACK_HOSTS
    except ValueError:
        return False


TOKENS_META = re.compile(r'<meta\s+name="design-kit-tokens"\s+content="([0-9a-f]{12})[^"]*"', re.I)


def _tokens_sha(root):
    """sha12 of <docroot>/design-system/tokens.json, or None. Plugins before 2026-11-14 kept it in
    <project>/design-system/, two levels above .cc-artifacts/design-kit: read that while the first is absent."""
    for p in (os.path.join(root, "design-system", "tokens.json"),
              os.path.join(os.path.dirname(os.path.dirname(root)), "design-system", "tokens.json")):
        try:
            with open(p, "rb") as fh:
                return hashlib.sha256(fh.read()).hexdigest()[:12]
        except OSError:
            continue
    return None


def _stamp_of(path):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            head = fh.read(8192)
    except OSError:
        return None
    m = TOKENS_META.search(head)
    return m.group(1) if m else None


def _entered(name):
    """False for a folder no walk enters: a dot folder, or a node_modules, which a renderer's workspace fills with tens of thousands of files."""
    return not name.startswith(".") and name != "node_modules"


def _walk_pages(root):
    pages = []
    current = _tokens_sha(root)
    for dirpath, dirnames, filenames in os.walk(root):
        # the design system sits in the docroot; its kit.html is listed once, as the previews/ copy dk system makes
        dirnames[:] = [d for d in dirnames if _entered(d) and not (dirpath == root and d == "design-system")]
        for fn in filenames:
            if fn.startswith(".") or fn in IGNORED or not fn.lower().endswith(PAGE_EXT):
                continue
            full = os.path.join(dirpath, fn)
            if _real_parts(root, full) is None:
                continue
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            try:
                mtime = int(os.stat(full).st_mtime)
                rel.encode("utf-8")
            except (OSError, UnicodeEncodeError):  # a link with no file, a page gone since the walk, a name no address can hold
                continue
            group = rel.split("/")[0] if "/" in rel else "(root)"
            stamp = _stamp_of(full)
            pages.append({
                "path": rel,
                "group": group,
                "mtime": mtime,
                "when": time.strftime("%Y-%m-%d %H:%M", time.localtime(mtime)),
                "title": _title_of(full) or fn,
                "tokens": {"stamp": stamp, "current": (stamp == current) if (stamp and current) else None},
            })
    pages.sort(key=lambda p: (-p["mtime"], p["path"]))
    return pages


def _title_of(path):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            head = fh.read(4096)
    except OSError:
        return None
    lo = head.lower()
    i = lo.find("<title>")
    if i < 0:
        return None
    j = lo.find("</title>", i)
    return html.unescape(head[i + 7:j].strip()) if j > i else None


def _files_state(root, but=()):
    """A digest of the path, inode, size and mtime of each non-dot file under root, state files, those ending in one of but and those in a folder _entered skips left out."""
    digest = hashlib.sha256()
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if _entered(d))
        for fn in sorted(filenames):
            if fn in IGNORED or fn.startswith(".") or fn.lower().endswith(but):
                continue
            path = os.path.join(dirpath, fn)
            try:
                st = os.stat(path)
            except OSError:
                continue
            digest.update(b"%s\0%d %d %d\0" % (os.fsencode(path), st.st_ino, st.st_size, st.st_mtime_ns))
    return digest.hexdigest()


def page_state(root, page):
    """What a page's stream compares: its file's inode, size and mtime, and those of each file in its own folder, other pages left out; None with no file."""
    folder, _, name = page.rpartition("/")
    folder = folder.split("/")
    try:
        st = os.stat(os.path.join(root, *folder, name))
    except OSError:
        return None
    own = isolate.may_load(page, folder + ["any file"])
    return st.st_ino, st.st_size, st.st_mtime_ns, own and _files_state(os.path.join(root, *folder), PAGE_EXT)


def gallery_state(root):
    """What the gallery's stream compares: each listed page's title, its tokens badge and its page_state."""
    return {p["path"]: (p["title"], p["tokens"]["current"], page_state(root, p["path"])) for p in _walk_pages(root)}


def gallery_lines(was, now):
    """The gallery's events for a burst that took its gallery_now from was to now: reload when a page was added, removed or retitled, else one card line for each page whose file, own folder or badge moved, its path as its card's link has it (quote() leaves no newline to end the event early), then a flow line when the strip changed."""
    (was, flow_was), (now, flow) = was, now
    if was.keys() != now.keys() or any(was[p][0] != now[p][0] for p in now):
        return [b"data: reload\n\n"]
    return [b"data: card %s\n\n" % quote(p).encode("ascii") for p in sorted(now) if was[p] != now[p]] + ([b"data: flow\n\n"] if flow != flow_was else [])


def page_lines(was, now):
    """A page stream's lines for a burst from was to now, each (page_state, notes_tail count, data_watch's look): gone when its file went; else the notes event when rows filed under it landed, the data event when its values, sources or approvals moved, then reload when its file or own folder moved."""
    (state_was, notes_was, data_was), (state, notes, data) = was, now
    if state is None:
        return [b"data: gone\n\n"]
    return ([NOTES_EVENT] if notes != notes_was else []) + ([DATA_EVENT] if data != data_was else []) + ([b"data: reload\n\n"] if state != state_was else [])


def data_watch(root, page):
    """What a page's data event compares, as a function: the inode, size and mtime of the page's values file, and the page's own sources and approvals, read again only when .data.json or .data-ok.json moved."""
    at = {"sig": None, "mine": None}
    def stat_of(path):
        try:
            st = os.lstat(path)
        except OSError:
            return None
        return st.st_ino, st.st_size, st.st_mtime_ns
    def look():
        sig = tuple(stat_of(os.path.join(root, name)) for name in (pagedata.SOURCES, pagedata.APPROVALS))
        if sig != at["sig"]:
            at["sig"] = sig
            try:
                found = pagedata.sources(root, page)
                at["mine"] = json.dumps([found, pagedata.approved(root, page)], sort_keys=True)
            except (pagedata.Refused, OSError):
                at["mine"] = None
        return stat_of(os.path.join(root, pagedata.DATA_DIR, pagedata.page_id(page) + ".json")), at["mine"]
    return look


_walked, _walked_lock = {}, threading.Lock()  # root -> (when, _files_state, _flow_stats, gallery_now): one walk a POLL_S for every gallery stream


def _flow_stats(root):
    """The inode, size and mtime of each file the flow strip is read from, None for one missing."""
    stats = []
    for name in ("workshop.json", "decisions.jsonl"):
        try:
            st = os.stat(os.path.join(root, name))
        except OSError:
            stats.append(None)
        else:
            stats.append((st.st_ino, st.st_size, st.st_mtime_ns))
    return stats


def gallery_now(root):
    """(gallery_state(root), _flow_html(root)), worked out at most once a POLL_S however many galleries are open: the pages walked anew only when _files_state(root) moved, the strip read anew only when _flow_stats(root) did."""
    with _walked_lock:
        at, digest, stats, (state, flow) = _walked.get(root, (-POLL_S, None, None, (None, None)))
        if time.monotonic() - at >= POLL_S:
            now, seen = _files_state(root), _flow_stats(root)
            if now != digest:
                digest, state = now, gallery_state(root)
            if seen != stats:
                stats, flow = seen, _flow_html(root)
            _walked[root] = (time.monotonic(), digest, stats, (state, flow))
        return state, flow


def _read_json(path, default):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError, RecursionError):
        return default


def _jsonl(path):
    """The JSON objects in a .jsonl file; other lines, a missing file and a symlink (never followed) give nothing."""
    rows = []
    try:
        fh = open(path, "rb", opener=isolate.nofollow)
    except OSError:
        return rows
    with fh:
        for line in fh:
            try:
                row = json.loads(line.decode("utf-8", "replace"))
            except (ValueError, RecursionError):
                continue
            if isinstance(row, dict):
                rows.append(row)
    return rows


def _decisions(root):
    return _jsonl(os.path.join(root, "decisions.jsonl"))


def flow_steps(root):
    """The workshop's flow as (label, detail, state) triples — state is done|open|todo.
    Read from workshop.json (dk.sh) and decisions.jsonl (the board), every name quoted, a value that is no object read as absent; an unconfirmed pick's number is never in the detail."""
    known = lambda value: value if isinstance(value, dict) else {}
    ws = known(_read_json(os.path.join(root, "workshop.json"), {}))
    unread = [d for d in _decisions(root) if not d.get("consumed")]
    steps = []
    sysd = known(ws.get("system"))
    steps.append(("system", ("tokens " + picks.quoted_name(sysd["stamp"])) if sysd.get("stamp") else "not extracted", "done" if sysd.get("stamp") else "todo"))
    b = known(ws.get("board"))
    if b.get("file"):
        name = picks.clean_board(os.path.basename(b["file"]), _clean, _hidden) if isinstance(b["file"], str) else None
        kept = picks.clean_picked(b.get("picked")) if b.get("confirmed") is True else None
        latest = picks.pick_line(unread[-1], _clean, _hidden) if unread else {}
        picked = kept or latest.get("confirmed") and latest["picked"]
        detail = picks.quoted_name(name) + (" · picked %d" % picked if picked else " · unconfirmed pick" if b.get("picked") else " · no pick yet")
        if unread:
            detail += " · %d unread" % len(unread) + ("" if latest["confirmed"] else ", unconfirmed")
        steps.append(("board", detail, "open" if unread or not picked else "done"))
    else:
        steps.append(("board", "no board", "todo"))
    sc = known(ws.get("scratch"))
    if sc.get("slug"):
        steps.append(("scratch", picks.quoted_name(sc["slug"]) + (" · kept" if sc.get("kept") else " · cleaned"), "open" if sc.get("kept") else "done"))
    else:
        steps.append(("scratch", "not rendered", "todo"))
    arts = [a for a in ws.get("artifacts") if isinstance(a, dict)] if isinstance(ws.get("artifacts"), list) else []
    if arts:
        a = arts[-1]
        steps.append(("artifact", "%s v%s" % (picks.quoted_name(a.get("slug")), picks.quoted_name(a.get("version"))), "done"))
    else:
        steps.append(("artifact", "none", "todo"))
    d = known(ws.get("deck"))
    if d.get("file"):
        steps.append(("deck", picks.quoted_name(os.path.basename(d["file"]) if isinstance(d["file"], str) else None) + (" · pdf" if d.get("pdf") else ""), "done"))
    else:
        steps.append(("deck", "none", "todo"))
    return steps


def _flow_html(root):
    steps = flow_steps(root)
    if all(st == "todo" for _, _, st in steps):
        return ""
    cells = []
    for label, detail, st in steps:
        cells.append(f"<li class=\"{st}\"><b>{html.escape(label)}</b><span>{html.escape(detail)}</span></li>")
    return "<ol class=\"flow\">" + "".join(cells) + "</ol>"


def _gallery_html(pages, live=True, root=None, others=(), note=None):
    groups = {}
    for p in pages:
        groups.setdefault(p["group"], []).append(p)
    parts = [
        "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">",
        "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
        "<title>design-kit gallery</title><link rel=\"icon\" href=\"data:,\">",
        "<style>body{font:15px/1.45 system-ui,sans-serif;margin:0;padding:24px;background:#f6f6f4;color:#1c1c1a}",
        "h1{font-size:20px;margin:0 0 16px}h2{font-size:14px;letter-spacing:.02em;margin:24px 0 8px;color:#55554f}",
        ".grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:14px}",
        "a.card{display:block;background:#fff;border:1px solid #dedcd6;border-radius:8px;overflow:hidden;text-decoration:none;color:inherit}",
        "a.card iframe,a.card .still{width:100%;height:160px;border:0;pointer-events:none;background:#fff}a.card .still{display:grid;place-items:center;color:#77756e}",
        "a.card .t{padding:8px 10px;font-weight:600;font-size:13px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
        "a.card .p{padding:0 10px 8px;font-size:12px;color:#77756e}",
        ".empty{color:#73716a}",
        "ol.flow{list-style:none;display:flex;gap:8px;padding:0;margin:0 0 20px;flex-wrap:wrap}",
        "ol.flow li{background:#fff;border:1px solid #dedcd6;border-radius:8px;padding:6px 10px;font-size:12px;display:grid;gap:2px;min-width:120px}",
        "ol.flow li b{font-size:11px;letter-spacing:.03em;text-transform:uppercase;color:#77756e}ol.flow li.done{border-color:#7fb58a}ol.flow li.open{border-color:#e0a33a}ol.flow li.todo{opacity:.6}",
        ".badge{display:inline-block;font-size:11px;padding:1px 6px;border-radius:999px;margin-left:6px;vertical-align:middle}.badge.ok{background:#e3f3e6;color:#1f6b30}.badge.stale{background:#fbeccc;color:#8a5a00}",
        "[hidden]{display:none!important}",
        ".filter{margin:0 0 16px}.filter label{display:block;font-size:12px;color:#55554f;margin:0 0 4px}",
        ".filter input{font:inherit;padding:6px 10px;border:1px solid #77756e;border-radius:6px;background:#fff;color:inherit;width:min(360px,100%)}.filter input:focus-visible{outline:2px solid #1c1c1a;outline-offset:2px}",
        "#nomatch:empty{margin:0}",
        "ul.others{list-style:none;padding:0;margin:0;display:flex;flex-wrap:wrap;gap:8px 16px}ul.others a{color:inherit}",
        "</style></head><body>",
        "<h1>design-kit gallery</h1>",
        _flow_html(root) if root else "",
    ]
    if pages and live:
        parts.append('<div class="filter"><label for="filter">Filter by title or path</label><input type="search" id="filter" autocomplete="off" spellcheck="false"></div><p id="nomatch" class="empty" role="status"></p>')
    if not pages:
        parts.append("<p class=\"empty\">Nothing here yet. A deck, board, artifact or preview appears the moment a command writes one.</p>")
    for group, items in groups.items():
        parts.append(f"<h2>{html.escape(group)}</h2><div class=\"grid\">")
        for p in items:
            href = "/" + quote(p["path"])
            current = (p.get("tokens") or {}).get("current")
            badge = "" if current is None else '<span class="badge %s" title="%s">%s</span>' % (BADGES[current][0], html.escape(BADGES[current][1]), html.escape(BADGES[current][2]))
            parts.append(
                f"<a class=\"card\" href=\"{href}\" data-title=\"{html.escape(p['title'])}\" data-path=\"{html.escape(p['path'])}\"><iframe loading=\"lazy\" inert tabindex=\"-1\" sandbox=\"allow-scripts\" src=\"{isolate.content_url(p['path'], 'f')}\" title=\"{html.escape(p['title'])}\"></iframe>"
                f"<div class=\"t\">{html.escape(p['title'])}{badge}</div><div class=\"p\">{html.escape(p['path'])} · {p['when']}</div></a>"
            )
        parts.append("</div>")
    if note:
        parts.append(f"<p class=\"empty\" id=\"others-note\">{html.escape(note)}</p>")
    elif others:
        parts.append('<h2 id="others">Other projects</h2><ul class="others" aria-labelledby="others">')
        for e in sorted(others, key=lambda e: (e["project"], e["port"])):
            parts.append(f"<li><a href=\"http://127.0.0.1:{e['port']}/\">{html.escape(escape(e['project']))}</a></li>")
        parts.append("</ul>")
    parts.append((GALLERY_SNIPPET if live else "") + "</body></html>")
    return "".join(parts)


def _viewer_html(page, title, local, v=None, newest=None):
    """The viewer's document for a page, or for its version v of newest; a peer that may not write (local false) is shown Gallery and the title alone."""
    page, title = html.escape(page), html.escape(title)
    marks = "" if v is None else ' data-v="%d" data-newest="%d"' % (v, newest)
    return (
        '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
        f'<title>{title}</title><link rel="icon" href="data:,"><link rel="stylesheet" href="{isolate.VIEWER_CSS}"></head><body data-page="{page}" data-version="{SERVER_VERSION}"{marks} data-rules="{html.escape(RULES)}">'
        f'<header id="bar"><a href="{GALLERY}">Gallery</a><h1 id="title">{title}</h1><span id="chip"></span>'
        f'<button type="button" id="network" hidden>Network</button><button type="button" id="notes"{"" if local else " hidden"}>Notes</button></header>'
        f'<div id="strips" aria-live="polite"></div><div id="drawer" hidden></div><main id="frame"></main><script src="{isolate.VIEWER_JS}"></script></body></html>'
    )


def _missing_html(page, n):
    """The viewer's document for a version n the artifact page does not have: no frame and no script."""
    slug = ARTIFACT_PAGE.fullmatch(page).group(1)
    return (
        '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
        f'<title>Version {n} of {slug}</title><link rel="icon" href="data:,"><link rel="stylesheet" href="{isolate.VIEWER_CSS}"></head><body data-page="{html.escape(page)}" data-v="{n}">'
        f'<header id="bar"><a href="{GALLERY}">Gallery</a><h1 id="title">{slug}</h1></header><main id="frame"><div class="stopped"><p>Version {n} of {slug} does not exist</p>'
        f'<div><a href="/{quote(page)}">Back to live</a></div></div></main></body></html>'
    )


def page_file(root, page):
    """The file of the page with this docroot-relative name under root, or None when there is none: what a page being served means to serve.py and dk.sh."""
    parts = page.split("/")
    full = os.path.join(root, *parts)
    if not (all(parts) and _servable(parts) and isolate.is_page(page)):
        return None
    return full if os.path.isfile(full) and _real_parts(root, full) else None


class Handler(SimpleHTTPRequestHandler):
    root = "."
    state = None  # shared: {"last": monotonic time a request ended, "streams": open /_events count}
    streams_lock = threading.Lock()
    key = None  # the LAN key; None when bound to loopback only
    servers_note = None  # the sentence the gallery shows when servers.json could not be written
    runner = None  # pagedata.Runner, made by main: the floor is read once, at the server's start

    def log_message(self, *_):
        pass

    def end_headers(self):
        for name, value in isolate.COMMON:
            self.send_header(name, value)
        if self._cors:
            self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Cross-Origin-Resource-Policy", "cross-origin" if self._cors else "same-origin")
        if self._csp:
            self.send_header("Content-Security-Policy", self._csp)
        super().end_headers()

    def _refused(self):
        """True once answered: 403 for a Host that is not localhost or an IP literal, 404 for a service worker's script."""
        if not isolate.host_ok(self.headers.get("Host")):
            self.send_error(HTTPStatus.FORBIDDEN, "open this preview at localhost or an IP address")
        elif self.headers.get("Service-Worker") == "script":
            self.send_error(HTTPStatus.NOT_FOUND)
        else:
            return False
        return True

    def _gate(self):
        """True to go on; else the refusal, the cookie page of a first keyed visit, or the 403, has been sent.
        That page redirects by meta refresh, not 303: a 303 ends a link followed from another site, where Chrome withholds a SameSite=Strict cookie."""
        if self._refused():
            return False
        path, query = split_target(self.path)
        if self.command in ("GET", "HEAD") and opened(path):
            verdict = "pass"
        else:
            verdict = lan_gate(self.key, self.client_address[0], query, self.headers.get("Cookie"))
        self._admitted = verdict != "deny"
        if verdict == "set" and self.command != "POST":
            clean = html.escape(without_key(path, query))
            body = f'<!doctype html><meta http-equiv="refresh" content="0;url={clean}"><a href="{clean}">Open the preview</a>'.encode()
            self.send_response(HTTPStatus.OK)
            self.send_header("Set-Cookie", f"{KEY_COOKIE}={self.key}; Path=/; HttpOnly; SameSite=Strict")
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(body)
            return False
        if verdict == "deny":
            self.send_error(HTTPStatus.FORBIDDEN, "this preview needs its key: open the LAN URL that carries ?key=")
        return self._admitted

    def do_HEAD(self):
        if self._gate():
            super().do_HEAD()

    def handle_one_request(self):
        self._admitted = self._cors = False
        self._csp = None
        try:
            super().handle_one_request()
        finally:
            if self._admitted:
                self.state["last"] = time.monotonic()

    def translate_path(self, path):
        return os.path.join(self.root, *_parts(split_target(path)[0]))

    def send_head(self):
        """GET and HEAD: 404 unless servable and inside the docroot; the stdlib branch opens translate_path(self.path), the same pure mapping checked here."""
        path = split_target(self.path)[0]
        if path.startswith(CONTENT):
            return self._content()
        if path in SCRIPTS:
            ctype, script = SCRIPTS[path]
            self._head(len(script), ctype)
            return io.BytesIO(script)
        query = split_target(self.path)[1]
        if path == GALLERY or path in ("/", "/index.html") and not os.path.exists(os.path.join(self.root, "index.html")):
            local = not self._not_local("other projects", "listed")
            note = self.servers_note if local else None
            others = [e for e in live_servers() if e["pid"] != os.getpid()] if local and not note else []
            text = _gallery_html(_walk_pages(self.root), live=not self._wants_raw(query), root=self.root, others=others, note=note)
            return self._control_document(text, isolate.gallery_policy(self.headers["Host"], GALLERY_SHA))
        parts = _parts(path)
        if not _servable(parts):
            self.send_error(HTTPStatus.NOT_FOUND)
            return None
        full = os.path.join(self.root, *parts)
        # %2f too: http.server takes it for a trailing slash and would open the index itself, unchecked.
        if os.path.isdir(full) and path.endswith(("/", "%2f", "%2F")):
            parts = parts + [i for i in INDEX if os.path.isfile(os.path.join(full, i))][:1]
            full = os.path.join(self.root, *parts)
        if _real_parts(self.root, full) is None:
            self.send_error(HTTPStatus.NOT_FOUND)
            return None
        page = "/".join(parts)
        if self._page_file(page):
            v = parse_qs(query, keep_blank_values=True).get("v") if ARTIFACT_PAGE.fullmatch(page) else None
            newest, drop = None, ("key", "static")
            if v is not None:
                if len(v) != 1 or not VERSION_N.fullmatch(v[0]):
                    self.send_error(HTTPStatus.BAD_REQUEST, "v must be the number of a version of this artifact")
                    return None
                v = int(v[0])
                found = self._version(page, v)
                if not found:
                    return self._control_document(_missing_html(page, v), isolate.viewer_policy(self.headers["Host"]), HTTPStatus.NOT_FOUND)
                newest, full = found
                drop += ("v",)
            if self.client_address[0] in LOOPBACK and self.headers.get("Sec-Fetch-Site") in (None, "none") and self._wants_raw(query):
                return self._empty(HTTPStatus.SEE_OTHER, ("Location", without_key(isolate.content_url(page, "s", version=v), query, drop)))
            text = _viewer_html(page, _title_of(full) or parts[-1], not self._not_local("approvals") and v is None, v, newest)
            return self._control_document(text, isolate.viewer_policy(self.headers["Host"]))
        if isolate.scriptable(self.guess_type(full)):
            self._csp = isolate.XML_POLICY
        return super().send_head()

    def _content(self):
        """GET and HEAD under /_c/: the page its segment signs, with the client injected, or a file that page may load, under the page's policy; or, under a version's segment, that version alone."""
        path, query = split_target(self.path)
        signed = opened(path)
        if not signed:
            return self._empty(HTTPStatus.NOT_FOUND)
        seg, mode, page, version, parts = signed
        if mode == "f" and self.headers.get("Sec-Fetch-Dest") == "document":
            if version is None:
                return self._empty(HTTPStatus.SEE_OTHER, ("Location", without_key("/" + quote(page), query)))
            to = without_key("/" + quote(page), query, ("key", "v"))
            return self._empty(HTTPStatus.SEE_OTHER, ("Location", to + ("&" if "?" in to else "?") + "v=%d" % version))
        if version is None:
            full, own, opener = os.path.join(self.root, *parts), "/".join(parts) == page, None
            real = _real_parts(self.root, full)
            if not (real and _servable(parts) and os.path.isfile(full) and (own or isolate.may_load(page, parts) and isolate.may_load(page, real))):
                self._cors = isolate.may_load(page, parts)  # so a page looking for a file it may load reads the 404
                return self._empty(HTTPStatus.NOT_FOUND)
        else:
            found = "/".join(parts) == page and self._version(page, version)
            if not found:
                return self._empty(HTTPStatus.NOT_FOUND)
            full, own, opener = found[1], True, isolate.nofollow
        try:
            fh = open(full, "rb", opener=opener)
        except OSError:
            return self._empty(HTTPStatus.NOT_FOUND)
        self._cors = True
        self._csp = isolate.page_policy(mode, page, seg, isolate.read_allow(self.root)[0].get(page, []), self.headers.get("Host"))
        if not own:
            self._head(os.fstat(fh.fileno()).st_size, self.guess_type(full))
            return fh
        with fh:
            body = isolate.inject(fh.read(), FRAME_TAG)
        self._head(len(body), "text/html; charset=utf-8")
        if mode == "f" and self.command == "GET":
            # Chrome sizes a frame in a process of its own only after its document began: the page's own script waits until the viewer says the frame has a size.
            # A gallery thumbnail is not held past the floor: its held responses would take the connections its gallery's /_sized needs.
            at, key, sized = body.find(FRAME_TAG) + len(FRAME_TAG), split_target(self.path)[0], threading.Event()
            with SIZING_LOCK:
                SIZING.setdefault(key, set()).add(sized)
            try:
                self.wfile.write(body[:at])
                began = time.monotonic()
                if not self._from_gallery():
                    sized.wait(FRAME_WAIT_S)
                time.sleep(max(0.0, FRAME_FLOOR_S - (time.monotonic() - began)))
            finally:
                with SIZING_LOCK:
                    SIZING.get(key, set()).discard(sized)
                    if not SIZING.get(key):
                        SIZING.pop(key, None)
            body = body[at:]
        return io.BytesIO(body)

    def _from_gallery(self):
        """True when the Referer is the gallery: /_gallery, or / while the docroot has no index.html."""
        ref = urlsplit(self.headers.get("Referer") or "").path
        return ref == "/_gallery" or (ref == "/" and not os.path.isfile(os.path.join(self.root, "index.html")))

    def _page_file(self, page):
        """The file of the page with this docroot-relative name, or None when there is none."""
        return page_file(self.root, page)

    def _version(self, page, n):
        """(newest, path) of version n of the artifact page when its ledger lists n and its file is a plain file in the docroot, else None."""
        found = ARTIFACT_PAGE.fullmatch(page)
        if not found:
            return None
        out = os.path.join(self.root, "artifacts")
        listing = versions.list_versions(out, found.group(1), before=n + 1, limit=1)
        path = os.path.join(out, ".versions", found.group(1), "v%d.html" % n)
        if [e["v"] for e in listing["versions"]] != [n] or os.path.islink(path) or not os.path.isfile(path) or not isolate.inside(self.root, path):
            return None
        return listing["newest"], path

    def _page(self, page, v=None):
        """GET /_page: what the viewer needs to frame a page, or its version v; the hosts, and leave to change anything, only where a write route would take the post."""
        if self.headers.get("Sec-Fetch-Site", "same-origin") != "same-origin" or self._foreign():
            return self._reject(HTTPStatus.FORBIDDEN, "a page's content address is given to this preview's own pages only")
        full = self._page_file(page)
        if not full:
            return self._reject(HTTPStatus.NOT_FOUND, "no such page")
        more = {}
        if v is not None:
            if not (ARTIFACT_PAGE.fullmatch(page) and VERSION_N.fullmatch(v)):
                return self._reject(HTTPStatus.BAD_REQUEST, "v must be the number of a version of an artifact")
            found = self._version(page, int(v))
            if not found:
                return self._reject(HTTPStatus.NOT_FOUND, "no such version")
            full, more = found[1], {"v": int(v), "newest": found[0]}
        local = not self._not_local("approvals")
        hosts, error = isolate.read_allow(self.root) if local else ({}, None)
        if local:
            more["state"] = self._state_seed(page)
            more.update(self._data_parts(page, v is None))
        self._json(dict({
            "page": page,
            "title": _title_of(full) or os.path.basename(page),
            "src": isolate.content_url(page, "f", version=more.get("v")),
            "project": self._project(),
            "hosts": hosts.get(page, []),
            "hosts_error": error,
            "writable": local,
            "version": SERVER_VERSION,
            "local": "http://127.0.0.1:%d/%s" % (self.server.server_port, quote(page)),
        }, **more), compact=True)

    def _versions(self, query):
        """GET /_versions.json: an artifact's versions, newest first, and whether this peer may restore one."""
        if self.headers.get("Sec-Fetch-Site", "same-origin") != "same-origin" or self._foreign():
            return self._reject(HTTPStatus.FORBIDDEN, "an artifact's versions are given to this preview's own pages only")
        asked = parse_qs(query, keep_blank_values=True)
        page, before = asked.get("page", []), asked.get("before")
        found = len(page) == 1 and ARTIFACT_PAGE.fullmatch(page[0])
        if not found or before is not None and not (len(before) == 1 and VERSION_N.fullmatch(before[0])):
            return self._reject(HTTPStatus.BAD_REQUEST, "page must be artifacts/<slug>.html with a slug of a-z, 0-9 and -, and before a positive integer")
        if not self._page_file(page[0]):
            return self._reject(HTTPStatus.NOT_FOUND, "no such artifact")
        listing = versions.list_versions(os.path.join(self.root, "artifacts"), found.group(1), int(before[0]) if before else None)
        self._json(dict(listing, restore=self._not_local("restores") is None))

    def do_GET(self):
        if not self._gate():
            return
        path, query = split_target(self.path)
        if path == "/_events":
            return self._events((parse_qs(query, keep_blank_values=True).get("page") or [None])[0])
        if path == "/_page":
            return self._page((parse_qs(query).get("page") or [""])[0], (parse_qs(query, keep_blank_values=True).get("v") or [None])[0])
        if path == "/_versions.json":
            return self._versions(query)
        if path == "/_index.json":
            return self._json(_walk_pages(self.root))
        if path == "/_sized":
            with SIZING_LOCK:
                for sized in SIZING.get((parse_qs(query).get("p") or [""])[0], ()):
                    sized.set()
            return self._empty(HTTPStatus.NO_CONTENT)
        if path == "/_notes":
            why = self._not_local("notes", "read")
            if why:
                return self._reject(HTTPStatus.FORBIDDEN, why)
            filed = filed_under(page_of((parse_qs(query).get("page") or [""])[0]))
            return self._json([t for t in fold(_jsonl(os.path.join(self.root, NOTES))) if t.get("page") in filed])
        if path == "/_data":
            why = self._not_local("data", "read")
            if why:
                return self._reject(HTTPStatus.FORBIDDEN, why)
            page = page_name((parse_qs(query).get("page") or [""])[0])
            if not self._page_file(page):
                return self._reject(HTTPStatus.NOT_FOUND, "no such page")
            return self._json(self._data_parts(page, True), compact=True)
        if path == "/_checks":
            why = self._not_local("check results", "read")
            if why:
                return self._reject(HTTPStatus.FORBIDDEN, why)
            return self._json(check_status(self.root, page_of((parse_qs(query).get("page") or [""])[0])))
        return super().do_GET()

    def list_directory(self, path):
        self.send_error(HTTPStatus.NOT_FOUND)
        return None

    def _not_local(self, what, done="recorded"):
        """None for a loopback peer naming a loopback Host, and no Origin but its own; else why not."""
        if self.client_address[0] not in LOOPBACK:
            return "%s are %s from this machine only" % (what, done)
        if not _loopback_host(self.headers.get("Host") or "") or self._foreign():
            return "%s are %s from a page opened on this machine's own address" % (what, done)
        return None

    def _project(self):
        """What names this server's docroot to a viewer: 12 hex of the SHA-256 of its real path."""
        return hashlib.sha256(os.fsencode(os.path.realpath(self.root))).hexdigest()[:12]

    def _foreign(self):
        """True when an Origin was sent that is not http:// and this request's Host, letter for letter: another site, or another port of this machine."""
        origin = self.headers.get("Origin")
        return origin is not None and origin != "http://" + (self.headers.get("Host") or "")

    def do_POST(self):
        if not self._gate():
            return
        path = split_target(self.path)[0]
        if path == "/_decision":
            what, header, limit, record = "decisions", "X-Design-Kit-Decision", DECISION_MAX, self._decision
        elif path == "/_note":
            what, header, limit, record = "notes", "X-Design-Kit-Note", NOTE_MAX, self._note
        elif path == "/_note_reply":
            what, header, limit, record = "replies", "X-Design-Kit-Note", NOTE_MAX, self._note_reply
        elif path == "/_action":
            what, header, limit, record = "actions", "X-Design-Kit-Action", ACTION_MAX, self._action
        elif path == "/_state":
            what, header, limit, record = "saved changes", "X-Design-Kit-State", STATE_MAX, self._state
        elif path == "/_data_allow":
            what, header, limit, record = "data approvals", "X-Design-Kit-Data", DATA_POST_MAX, self._data_allow
        elif path == "/_data_run":
            what, header, limit, record = "data runs", "X-Design-Kit-Data", DATA_POST_MAX, self._data_run
        elif path == "/_allow":
            what, header, limit, record = "approvals", "X-Design-Kit-Allow", ALLOW_MAX, self._allow
        elif path == "/_restore":
            what, header, limit, record = "restores", "X-Design-Kit-Restore", RESTORE_MAX, self._restore
        else:
            return self.send_error(HTTPStatus.NOT_IMPLEMENTED)
        why = self._not_local(what)
        if why:
            return self._reject(HTTPStatus.FORBIDDEN, why)
        if not self.headers.get(header):
            return self._reject(HTTPStatus.FORBIDDEN, "missing %s header" % header)
        if path in ("/_decision", "/_note", "/_allow", "/_note_reply", "/_action", "/_state", "/_data_allow", "/_data_run") and self.headers.get("X-Design-Kit-View") is not None:
            return self._reject(HTTPStatus.FORBIDDEN, "a version is read-only: nothing was recorded")
        try:
            length = int(self.headers.get("Content-Length") or "0")
        except ValueError:
            return self._reject(HTTPStatus.BAD_REQUEST, "bad Content-Length")
        if length <= 0 or length > limit:
            return self._reject(HTTPStatus.REQUEST_ENTITY_TOO_LARGE if length > limit else HTTPStatus.BAD_REQUEST, "body must be 1..%d bytes" % limit)
        raw = self.rfile.read(length)
        try:
            body = json.loads(raw.decode("utf-8"))
            if not isinstance(body, dict):
                raise ValueError("not an object")
        except (ValueError, UnicodeDecodeError) as exc:
            return self._reject(HTTPStatus.BAD_REQUEST, "invalid JSON: %s" % exc)
        except RecursionError:
            return self._reject(HTTPStatus.BAD_REQUEST, "invalid JSON: nested too deep")
        if "project" in body and body["project"] != self._project():
            return self._reject(HTTPStatus.CONFLICT, "this address serves another project now; nothing was recorded")
        cid = body.get("cid")
        # an approval sent twice is one approval
        if (cid is not None or path != "/_allow") and not (isinstance(cid, str) and CID.fullmatch(cid)):
            return self._reject(HTTPStatus.BAD_REQUEST, "cid must be 16 of 0-9 a-f")
        try:
            record(body, cid)
        except RecursionError:
            return self._reject(HTTPStatus.BAD_REQUEST, "invalid JSON: nested too deep")

    def _store(self, name, lock, row, *fields):
        """Append row to <root>/name under its lock, once per cid, and answer fields of the row there: 507 at JSONL_MAX, a JSON 500 when the write fails."""
        try:
            with lock(self.root):
                kept = append_once(os.path.join(self.root, name), row)
        except OSError as exc:
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not write %s: %s" % (name, exc.strerror or exc))
        if kept is None:
            return self._reject(HTTPStatus.INSUFFICIENT_STORAGE, cap_line(name))
        self._json(dict({"recorded": True}, **{f: kept.get(f) for f in fields}))

    def _note(self, body, cid):
        row = note_row(body, cid)
        if row is None:
            return self._reject(HTTPStatus.BAD_REQUEST, "a note needs text")
        self._store(NOTES, notes_lock, row, "id", "cid", "ts")

    def _note_reply(self, body, cid):
        """Your reply, Resolve or Reopen on a thread of the posted page, by you: a reply and a status written both or neither."""
        status, text = body.get("status"), _clip(body.get("text"), REPLY_CHARS)
        if status is not None and status not in MAY_SET["you"]:
            return self._reject(HTTPStatus.BAD_REQUEST, "status must be " + " or ".join(MAY_SET["you"]))
        if not text.strip() and status is None:
            return self._reject(HTTPStatus.BAD_REQUEST, "a reply needs text or a status")
        path, filed = os.path.join(self.root, NOTES), filed_under(page_of(body.get("page")))
        try:
            with notes_lock(self.root):
                held = _jsonl(path)
                root = find_root(held, body.get("parent"))
                kept = append_all_once(path, thread_rows(root, "you", text, status, cid), held) if root and root.get("page") in filed else False
        except OSError as exc:
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not write %s: %s" % (NOTES, exc.strerror or exc))
        if kept is False:
            return self._reject(HTTPStatus.NOT_FOUND, "no such note or action on this page; nothing was recorded")
        if kept is None:
            return self._reject(HTTPStatus.INSUFFICIENT_STORAGE, cap_line(NOTES))
        self._json({"recorded": True, "rows": kept})

    def _action(self, body, cid):
        """A page's action, sent from the viewer's strip: a thread root by you, open, on the page as served."""
        row, why = action_row(body, cid)
        if row is None:
            return self._reject(HTTPStatus.BAD_REQUEST, why)
        if not self._page_file(page_name(body.get("page"))):
            return self._reject(HTTPStatus.NOT_FOUND, "no such page; nothing was recorded")
        self._store(NOTES, notes_lock, row, "id", "cid", "ts")

    def _state(self, body, cid):
        """A batch of a page's localStorage writes from this machine's viewer: its ops applied once per cid under .state.lock; 404 for a page not served, 400 for a malformed body, 507 past the page's 256 KB (with its bytes) or .state/'s 16 MiB, 500 with its line for a symlinked .state or state file."""
        page = page_name(body.get("page"))
        if not self._page_file(page):
            return self._reject(HTTPStatus.NOT_FOUND, "no such page; nothing was saved")
        try:
            ops, movein = pagedata.ops_of(_clean(body))
            state, size, kept = pagedata.state_apply(self.root, page, ops, cid, movein)
        except pagedata.Refused as no:
            return self._reject(no.status, no.line, **({} if no.size is None else {"bytes": no.size}))
        except OSError as exc:
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not write %s: %s" % (pagedata.STATE_DIR, exc.strerror or exc))
        self._json(dict({"recorded": True, "updated": state["updated"], "bytes": size}, **({"kept": kept} if movein else {})))

    def _state_seed(self, page):
        """/_page's state part: the page's items and when they were last written; an empty one, with the line, when .state cannot be read."""
        try:
            held = pagedata.state_read(self.root, page)
        except pagedata.Refused as no:
            return {"items": {}, "updated": None, "error": no.line}
        except OSError as exc:
            return {"items": {}, "updated": None, "error": "could not read %s: %s" % (pagedata.STATE_DIR, exc.strerror or exc)}
        return {"items": held["items"], "updated": held["updated"]}

    def _data_parts(self, page, listed):
        """/_page's and GET /_data's live-data part: each value with its time and error, and for the viewer the first 300 characters of a failed run's stderr; with listed, each declared source with its digest and whether it is allowed."""
        try:
            values = pagedata.data_read(self.root, page)
            found = pagedata.sources(self.root, page) if listed else []
            ok = pagedata.approved(self.root, page) if found else {}
        except (pagedata.Refused, OSError) as exc:
            line = exc.line if isinstance(exc, pagedata.Refused) else "could not read %s: %s" % (pagedata.DATA_DIR, exc.strerror or exc)
            return dict({"data": {}, "data_error": line}, **({"sources": []} if listed else {}))
        data = {n: dict({k: e[k] for k in ("value", "at", "error") if k in e}, **({"stderr": e["stderr"][:300]} if e.get("error") and isinstance(e.get("stderr"), str) else {})) for n, e in values.items()}
        if not listed:
            return {"data": data}
        return {"data": data, "sources": [dict({k: s[k] for k in ("name", "argv", "cwd", "every", "timeout")}, digest=pagedata.digest(s), approved=ok.get(s["name"], False)) for s in found]}

    def _data_allow(self, body, cid):
        """Your Allow, or with revoke your Stop running, of a page's declared command from this machine's viewer: an Allow recorded only for the source's current digest (409 otherwise); a revoke also stops the source's runs."""
        page, name, revoke = page_name(body.get("page")), body.get("name"), body.get("revoke") is True
        if not self._page_file(page):
            return self._reject(HTTPStatus.NOT_FOUND, "no such page; nothing was recorded")
        if not isinstance(name, str) or not revoke and not isinstance(body.get("digest"), str):
            return self._reject(HTTPStatus.BAD_REQUEST, "name a source and, to allow it, its digest")
        try:
            pagedata.approve(self.root, page, name, body.get("digest"), allow=not revoke)
        except pagedata.Refused as no:
            return self._reject(no.status, no.line)
        except OSError as exc:
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not write %s: %s" % (pagedata.APPROVALS, exc.strerror or exc))
        if revoke and self.runner:
            self.runner.cancel(page, name)
        self._json({"recorded": True})

    def _data_run(self, body, cid):
        """Starts a page's approved sources, or the one named, for your press or an interval request from this machine's viewer, answering at once what started and what was skipped and why; an interval request names its source."""
        page, name, interval = page_name(body.get("page")), body.get("name"), body.get("interval") is True
        if not self._page_file(page):
            return self._reject(HTTPStatus.NOT_FOUND, "no such page; nothing was run")
        if name is not None and not isinstance(name, str) or interval and name is None:
            return self._reject(HTTPStatus.BAD_REQUEST, "an interval request names its source")
        if not self.runner:
            return self._reject(HTTPStatus.SERVICE_UNAVAILABLE, "this server runs no source")
        try:
            answer = self.runner.start(page, name, interval, cid)
        except pagedata.Refused as no:
            return self._reject(no.status, no.line)
        except OSError as exc:
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not write %s: %s" % (pagedata.DATA_DIR, exc.strerror or exc))
        self._json(answer)

    def _decision(self, body, cid):
        pick, why = picks.clean_pick(body, _clean, _hidden)
        if pick is None:
            return self._reject(HTTPStatus.BAD_REQUEST, why)
        self._store("decisions.jsonl", decisions_lock, picks.new_row(pick, stamp(), cid), "cid", "ts")

    def _allow(self, body, cid):
        try:
            hosts, why = isolate.set_allow(self.root, body.get("page"), body.get("host"), body.get("allow"), self._page_file, locked)
        except OSError as exc:
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not write %s: %s" % (isolate.ALLOW, exc.strerror or exc))
        if why:
            return self._reject(HTTPStatus.BAD_REQUEST, why)
        self._json({"hosts": hosts})

    def _restore(self, body, cid):
        found = ARTIFACT_PAGE.fullmatch(body.get("page")) if isinstance(body.get("page"), str) else None
        if not found:
            return self._reject(HTTPStatus.BAD_REQUEST, "page must be artifacts/<slug>.html, the slug of a-z, 0-9 and -")
        n = body.get("v")
        if isinstance(n, bool) or not isinstance(n, int) or n < 1:
            return self._reject(HTTPStatus.BAD_REQUEST, "v must be a positive integer")
        if not self._page_file(found.group(0)):
            return self._reject(HTTPStatus.NOT_FOUND, "no such artifact")
        try:
            done = versions.restore(os.path.join(self.root, "artifacts"), found.group(1), n, cid, RESTORE_WAIT_S)
        except versions.Busy as exc:
            return self._reject(HTTPStatus.LOCKED, str(exc))
        except versions.NoVersion as exc:
            return self._reject(HTTPStatus.NOT_FOUND, str(exc))
        except ValueError as exc:
            return self._reject(HTTPStatus.BAD_REQUEST, str(exc))
        except OSError as exc:
            if exc.errno in (errno.ENOSPC, getattr(errno, "EDQUOT", errno.ENOSPC)):
                return self._reject(HTTPStatus.INSUFFICIENT_STORAGE, "the disk is full; nothing was restored")
            return self._reject(HTTPStatus.INTERNAL_SERVER_ERROR, "could not restore: %s; nothing was restored" % (exc.strerror or exc))
        self._json({"ok": True, "version": done["version"], "from": done["from"], "source_restored": done["source_restored"], "repeat": done["repeat"]})

    def _empty(self, status, *headers):
        self.send_response(status)
        for name, value in headers + (("Content-Length", "0"), ("Cache-Control", "no-store")):
            self.send_header(name, value)
        self.end_headers()

    def _reject(self, status, why, **more):
        body = json.dumps(dict({"recorded": False, "error": why}, **more)).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _wants_raw(self, query):
        """True for a headless browser, or ?static=1: an open /_events stream keeps a capture's virtual time from ever running out."""
        return ("static", "1") in parse_qsl(query) or "headless" in (self.headers.get("User-Agent") or "").lower()

    def _events(self, page):
        """The stream of a page, or the gallery's when page is None: what a burst of changes did, once it was quiet QUIET_S or had run BURST_MAX_S, and a ping every PING_S; a page's says event: notes, never a row's words, to this machine's own peer when rows filed under the page land, and event: data, never a value, when the page's values, sources or approvals move."""
        if page is not None and not self._page_file(page):
            return self.send_error(HTTPStatus.NOT_FOUND)
        if page is None:
            look, told = (lambda: gallery_now(self.root)), gallery_lines
        else:
            tail = notes_tail(self.root, filed_under(_clip(page, PAGE_CHARS))) if self._not_local("notes", "read") is None else (lambda: 0)
            watch = data_watch(self.root, page) if self._not_local("data", "read") is None else (lambda: None)
            look, told = (lambda: (page_state(self.root, page), tail(), watch())), page_lines
        seen = look()  # before the headers: a client that reads the page once the stream opened misses no save
        if seen is None or page is not None and seen[0] is None:
            return self.send_error(HTTPStatus.NOT_FOUND)
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Connection", "keep-alive")
        self.end_headers()
        with self.streams_lock:
            self.state["streams"] += 1
        try:
            latest, moved, began, pinged = seen, None, None, -PING_S
            while True:
                at, now = time.monotonic(), look()  # at: when this look began, so the time a slow look takes, blind to what changed behind it, is no quiet
                if now != latest:
                    latest, moved = now, time.monotonic()  # the burst goes on
                    began = moved if began is None else began
                if moved is not None and (at - moved >= QUIET_S or at - began >= BURST_MAX_S):
                    said, seen, moved, began = (told(seen, latest) if latest != seen else []), latest, None, None
                    if said:
                        self.wfile.write(b"".join(said))
                        pinged = at
                if at - pinged >= PING_S:
                    self.wfile.write(b": ping\n\n")
                    pinged = at
                self.wfile.flush()
                time.sleep(POLL_S)
        except (BrokenPipeError, ConnectionResetError, OSError):
            return
        finally:
            with self.streams_lock:
                self.state["streams"] -= 1

    def _json(self, obj, compact=False):
        self._bytes((json.dumps(obj, separators=(",", ":"), allow_nan=False) if compact else json.dumps(obj, indent=1)).encode(), "application/json")

    def _control_document(self, text, policy, status=HTTPStatus.OK):
        """The head of the gallery or of a viewer, and its body to copy."""
        body, self._csp = text.encode(), policy
        self._head(len(body), "text/html; charset=utf-8", ("Cross-Origin-Opener-Policy", "same-origin"), status=status)
        return io.BytesIO(body)

    def _head(self, length, ctype, *headers, status=HTTPStatus.OK):
        self.send_response(status)
        for name, value in headers + (("Content-Type", ctype), ("Content-Length", str(length)), ("Cache-Control", "no-store")):
            self.send_header(name, value)
        self.end_headers()

    def _bytes(self, body, ctype):
        self._head(len(body), ctype)
        self.wfile.write(body)


def _idle_exit(srv, state, limit_s, stop):
    while not stop.wait(min(30.0, max(0.5, limit_s / 10))):
        if state["streams"] == 0 and time.monotonic() - state["last"] >= limit_s:
            print(f"ccm-design: no request and no open page for {limit_s / 60:g} min; exiting", file=sys.stderr, flush=True)
            srv.shutdown()
            return


def _drop_state(root):
    """On the way out: remove .preview.pid, .url, .bind and .ver while the pid file still names this process (not a successor's)."""
    try:
        with open(os.path.join(root, ".preview.pid"), encoding="ascii") as fh:
            if fh.read().strip() != str(os.getpid()):
                return
    except (OSError, ValueError):
        return
    for name in (".preview.url", ".preview.bind", ".preview.ver", ".preview.pid"):
        try:
            os.unlink(os.path.join(root, name))
        except OSError:
            pass


def _servers_dir():
    """(the folder servers.json is in, the name the gallery prints for it, never the expanded path), from the environment at each call."""
    xdg = os.environ.get("XDG_CACHE_HOME")
    if xdg and os.path.isabs(xdg):
        return os.path.join(xdg, "design-kit"), "$XDG_CACHE_HOME/design-kit"
    return os.path.join(os.path.expanduser("~"), ".cache", "design-kit"), "~/.cache/design-kit"


def start_token(pid):
    """What tells pid's process from a later one given the same pid: its start time, from /proc, else ps; None when neither says, or pid is a zombie."""
    try:
        with open("/proc/%d/stat" % pid, "rb") as fh:
            stat = fh.read().rpartition(b")")[2].split()  # the name in parentheses may hold spaces
        return None if stat[0] in (b"Z", b"X") else stat[19].decode("ascii")  # fields 3 and 22, state and starttime
    except (OSError, IndexError, UnicodeDecodeError):
        pass
    if sys.platform.startswith("linux"):
        return None
    try:
        said = subprocess.run(["ps", "-o", "stat=", "-o", "lstart=", "-p", str(pid)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=2, check=False,
                              env=dict(os.environ, LC_ALL="C", TZ="UTC0")).stdout
    except (OSError, subprocess.SubprocessError):
        return None
    state, _, start = said.decode("utf-8", "replace").strip().partition(" ")
    return None if state[:1] in ("Z", "X") else start.strip() or None


def _server_entry_ok(e):
    if not isinstance(e, dict):
        return False
    port, pid, project, start = e.get("port"), e.get("pid"), e.get("project"), e.get("start")
    return (type(port) is int and 1 <= port <= 65535 and type(pid) is int and pid > 0
            and isinstance(project, str) and 1 <= len(project) <= 255 and "/" not in project and "\\" not in project
            and isinstance(start, str) and start != "")


def _server_alive(e):
    try:
        os.kill(e["pid"], 0)
    except PermissionError:  # another user's process
        pass
    except (OSError, OverflowError):
        return False
    return start_token(e["pid"]) == e["start"]


def live_servers():
    """The well-formed entries of servers.json whose pid runs with the start it was listed with, this process's own included."""
    data = _read_json(os.path.join(_servers_dir()[0], "servers.json"), {})
    rows = data.get("servers") if isinstance(data, dict) else None
    return [e for e in rows if _server_entry_ok(e) and _server_alive(e)] if isinstance(rows, list) else []


def _project_name(root):
    """The docroot's folder name; for a docroot at <project>/.cc-artifacts/design-kit, the project's."""
    parent, name = os.path.split(os.path.realpath(root))
    if name == "design-kit" and os.path.basename(parent) == ".cc-artifacts":
        return os.path.basename(os.path.dirname(parent))
    return name


def _servers_update(entry):
    """Rewrites servers.json under its lock: the live entries less this process's, plus entry unless None. None, or the one sentence the gallery shows when it could not; prints nothing."""
    folder, said = _servers_dir()
    try:
        os.makedirs(folder, 0o700, exist_ok=True)
        with locked(os.path.join(folder, "servers.lock")):
            rows = [e for e in live_servers() if e["pid"] != os.getpid()]
            if entry is not None:
                rows.append(entry)
            isolate.replace_file(os.path.join(folder, "servers.json"), json.dumps({"servers": rows}, indent=1).encode("utf-8"))
    except OSError as exc:
        return "Other projects are not listed: %s/servers.json could not be written (%s)." % (said, exc.strerror or exc)
    return None


def _terminated(signum, frame):
    raise SystemExit(0)


def _minutes(name, default):
    try:
        return float(os.environ.get(name, default))
    except ValueError:
        return default


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--docroot", default=os.path.join(".cc-artifacts", "design-kit"))
    ap.add_argument("--port", type=int, default=int(os.environ.get("DESIGN_KIT_PORT", "8124")))
    ap.add_argument("--lan", action="store_true", help="bind 0.0.0.0 so devices on your network can open it")
    args = ap.parse_args(argv)
    root = os.path.abspath(args.docroot)
    os.makedirs(root, exist_ok=True)
    state = {"last": time.monotonic(), "streams": 0}
    Handler.root = root
    Handler.state = state
    Handler.runner = pagedata.Runner(root)
    try:
        Handler.key = _lan_key(root) if args.lan else None
    except OSError as exc:
        print(f"serve.py: cannot keep the LAN key in {os.path.join(root, KEY_FILE)} — {exc}", file=sys.stderr)
        return 4
    bind = "0.0.0.0" if args.lan else "127.0.0.1"
    try:
        srv = ThreadingHTTPServer((bind, args.port), Handler)
    except OSError as exc:
        print(f"serve.py: cannot bind {bind}:{args.port} — {exc}", file=sys.stderr)
        return 4
    srv.daemon_threads = True
    stop = threading.Event()
    lan_minutes = _minutes("DESIGN_KIT_LAN_MINUTES", 60.0)
    if args.lan and lan_minutes > 0:
        timer = threading.Timer(lan_minutes * 60, srv.shutdown)
        timer.daemon = True
        timer.start()
    idle_minutes = _minutes("DESIGN_KIT_IDLE_MINUTES", 240.0)
    if idle_minutes > 0:
        threading.Thread(target=_idle_exit, args=(srv, state, idle_minutes * 60, stop), daemon=True).start()
        print(f"ccm-design: idle shutdown after {idle_minutes:g} min with no request and no open page (DESIGN_KIT_IDLE_MINUTES; 0 = off)", file=sys.stderr, flush=True)
    else:
        print("ccm-design: idle shutdown off (DESIGN_KIT_IDLE_MINUTES=0)", file=sys.stderr, flush=True)
    signal.signal(signal.SIGTERM, _terminated)
    try:
        Handler.servers_note = _servers_update({"port": args.port, "project": _project_name(root), "pid": os.getpid(), "start": start_token(os.getpid()) or ""})
        print(f"ccm-design: serving {root} on http://{bind}:{args.port}/" + (f"?key={Handler.key}" if Handler.key else ""), flush=True)
        srv.serve_forever()
    except (KeyboardInterrupt, SystemExit):
        pass
    finally:
        stop.set()
        Handler.runner.stop_all()
        srv.server_close()
        _drop_state(root)
        _servers_update(None)
    return 0


if __name__ == "__main__":
    sys.exit(main())
