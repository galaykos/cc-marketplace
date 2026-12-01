#!/usr/bin/env bash
# Drives pagedata.py's live-data part in-process, loaded through serve.py as dk.sh loads it: a source's digest, the rules of a declared command (name, argv, cwd, timeout, interval, the floor variable), the caps a page and in all (lowered here), approvals by digest, their revoke and drop, the runner (no shell, its group killed at its timeout, cancelled, stopped and when its approvals cannot be read, a stop while a command starts, strict JSON with finite numbers and whole UTF-8, a missing folder, the caps on a value, a page and the folder, one run at a time even when started twice at once, 5 s apart, at most 4 at once), unreadable and symlinked stores refused before anything is written, reads that write nothing.
# Misses: the routes and the stream (serve.test.sh), the viewer (viewer.test.sh), dk's verbs (dk.test.sh); a command that calls setsid, a server killed with SIGKILL (accepted residuals); Windows, where nothing is locked.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/__tests__/pagedata.test.sh
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export PYTHONDONTWRITEBYTECODE=1
unset DESIGN_KIT_DATA_FLOOR_S
python3 -I - "$here/serve.py" "$tmp" <<'PY' || exit 1
import calendar, contextlib, fcntl, hashlib, importlib.util, json, os, shutil, stat, sys, tempfile, threading, time
spec = importlib.util.spec_from_file_location("dkserve", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
pd, base = m.pagedata, sys.argv[2]
failed = []
def eq(claim, got, want):
    if got != want:
        failed.append(claim)
        print("FAIL: %s: got %.500r, want %.500r" % (claim, got, want), flush=True)
def held(claim):
    if not [f for f in failed if f == claim or f.startswith(claim + ": ")]: print("ok: " + claim, flush=True)
def refused(fn, *args, **kw):
    """(status, line) of the Refused fn raises, else ("took", what it returned)."""
    try:
        return "took", fn(*args, **kw)
    except pd.Refused as no:
        return no.status, no.line
def fresh():
    """A new docroot with decks/a.html in it."""
    root = tempfile.mkdtemp(dir=base)
    os.makedirs(os.path.join(root, "decks"))
    with open(os.path.join(root, "decks", "a.html"), "w") as fh: fh.write("<h1>a</h1>")
    return root
def disk(path):
    with open(path, "rb") as fh: return fh.read()
def put(path, data):
    with open(path, "wb") as fh: fh.write(data)
def mode(path):
    return stat.S_IMODE(os.lstat(path).st_mode)
def snap(folder):
    """{path: (bytes, inode)} of each file under folder: a rewrite with the same bytes still shows."""
    return {os.path.relpath(os.path.join(d, n), folder): (disk(os.path.join(d, n)), os.lstat(os.path.join(d, n)).st_ino)
            for d, _, names in os.walk(folder) for n in names if not os.path.islink(os.path.join(d, n))}
def linked(got):
    return got[0], "symlink" in str(got[1])
PAGE, AT = "decks/a.html", "2026-12-01T00:00:00Z"
def values_at(root):
    return os.path.join(pd._folder(root, True, pd.DATA_DIR), pd.page_id(PAGE) + ".json")
def store(path, **data):
    put(path, json.dumps({"page": PAGE, "data": {n: {"value": v, "at": AT} for n, v in data.items()}}).encode())

c = "a source's digest is the SHA-256 of its canonical JSON, and changes with each of page, name, argv, cwd, timeout and every"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
canon = lambda src: hashlib.sha256(json.dumps({k: src[k] for k in ("page", "name", "argv", "cwd", "timeout", "every")}, sort_keys=True, separators=(",", ":")).encode()).hexdigest()
eq(c, pd.digest(s), canon(s))
wide = pd.source_of(PAGE, "rev", ["printf", "é中"], root)
eq(c + ": a non-ASCII argument as ensure_ascii writes it", pd.digest(wide), canon(wide))
for k, v in (("page", "decks/b.html"), ("name", "rev2"), ("argv", ["git", "log", "-2"]), ("cwd", root + "/x"), ("timeout", 31), ("every", 60)):
    eq(c + ": " + k, pd.digest(dict(s, **{k: v})) == pd.digest(s), False)
held(c)

c = "source_add takes a name, argv, timeout and every within their rules and refuses each other with its line"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
def of(**kw):
    return refused(pd.source_of, PAGE, **dict({"name": "rev", "argv": ["git", "log"], "cwd": root}, **kw))
eq(c + ": the defaults", of(), ("took", {"page": PAGE, "name": "rev", "argv": ["git", "log"], "cwd": root, "timeout": 30, "every": None}))
for desc, kw in (("a 40-character name", {"name": "a" * 40}), ("64 arguments", {"argv": ["x"] * 64}), ("an argument of 4096", {"argv": ["a" * 4096]}),
                 ("16,384 bytes", {"argv": ["a" * 4096] * 4}), ("timeout 1", {"timeout": 1}), ("timeout 120", {"timeout": 120}),
                 ("every 60", {"every": 60}), ("every 86400", {"every": 86400})):
    eq(c + ": takes " + desc, of(**kw)[0], "took")
NAME_L, ARGV_L = "a name is 1 to 40 of a-z, 0-9 and -, not starting with -", "a command is 1 to 64 arguments, each at most 4096 characters with no NUL"
BYTES_L, CWD_L = "a command's arguments are at most 16 KiB together", "the folder a command runs in is an absolute path"
TIME_L, EVERY_L = "a timeout is 1 to 120 seconds", "an interval is 60 to 86400 seconds"
for desc, kw, line in (("name ''", {"name": ""}, NAME_L), ("name -x", {"name": "-x"}, NAME_L), ("name A", {"name": "A"}, NAME_L), ("a 41-character name", {"name": "a" * 41}, NAME_L),
                       ("name 7", {"name": 7}, NAME_L), ("argv []", {"argv": []}, ARGV_L), ("argv as a string", {"argv": "git log"}, ARGV_L),
                       ("a NUL", {"argv": ["git", "a\0b"]}, ARGV_L), ("65 arguments", {"argv": ["x"] * 65}, ARGV_L), ("an argument of 4097", {"argv": ["a" * 4097]}, ARGV_L),
                       ("a non-string argument", {"argv": ["git", 1]}, ARGV_L), ("16,385 bytes", {"argv": ["a" * 4096] * 4 + ["x"]}, BYTES_L),
                       ("16,385 bytes in 8,193 characters", {"argv": ["é" * 4096] * 2 + ["x"]}, BYTES_L), ("a relative cwd", {"cwd": "decks"}, CWD_L),
                       ("timeout 0", {"timeout": 0}, TIME_L), ("timeout 121", {"timeout": 121}, TIME_L), ("timeout 1.5", {"timeout": 1.5}, TIME_L), ("timeout True", {"timeout": True}, TIME_L),
                       ("every 59", {"every": 59}, EVERY_L), ("every 86401", {"every": 86401}, EVERY_L), ("every '60'", {"every": "60"}, EVERY_L)):
    eq(c + ": refuses " + desc, of(**kw), (400, line))
try:
    os.environ["DESIGN_KIT_DATA_FLOOR_S"] = "2"
    eq(c + ": the floor lowered to 2", (pd.floor(), of(every=2)[0], of(every=1)), (2, "took", (400, "an interval is 2 to 86400 seconds")))
    for v in ("0", "x"):
        os.environ["DESIGN_KIT_DATA_FLOOR_S"] = v
        eq(c + ": the floor with " + v, pd.floor(), 60)
finally:
    os.environ.pop("DESIGN_KIT_DATA_FLOOR_S", None)
eq(c + ": the floor unset", pd.floor(), 60)
pd.source_add(root, s)
path = os.path.join(root, pd.SOURCES)
eq(c + ": recorded", (mode(path), json.loads(disk(path)), pd.sources(root, PAGE)), (0o600, {"sources": [s]}, [s]))
s2 = pd.source_of(PAGE, "rev", ["git", "log", "-2"], root)
pd.source_add(root, s2)
eq(c + ": a re-add replaces", pd.sources(root), [s2])
held(c)

c = "a page holds at most its cap of sources and the docroot at most its own, lowered here"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
path = os.path.join(root, pd.SOURCES)
add = lambda page, name: refused(pd.source_add, root, pd.source_of(page, name, ["true"], root))
caps = pd.PAGE_SOURCES, pd.ALL_SOURCES
try:
    pd.PAGE_SOURCES = 2
    pd.source_add(root, s); add(PAGE, "b")
    before = snap(root)
    eq(c + ": a third on the page", (add(PAGE, "c"), snap(root)), ((409, "a page has at most 2 sources; remove one first"), before))
    eq(c + ": a replacing add at the cap", (add(PAGE, "rev")[0], [x["name"] for x in pd.sources(root, PAGE)]), ("took", ["b", "rev"]))
    pd.ALL_SOURCES = 3
    eq(c + ": a third in all", add("decks/b.html", "a")[0], "took")
    before = snap(root)
    eq(c + ": a fourth in all", (add("decks/c.html", "a"), snap(root)), ((409, "the preview holds at most 3 sources; remove one first"), before))
finally:
    pd.PAGE_SOURCES, pd.ALL_SOURCES = caps
held(c)

c = "an approval is recorded only for the source's current digest; a stale one answers 409 and an unknown source 404"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
pd.source_add(root, s)
ok, src = os.path.join(root, pd.APPROVALS), os.path.join(root, pd.SOURCES)
eq(c + ": declared, not approved", pd.approved(root, PAGE), {"rev": False})
eq(c + ": a stale digest", (refused(pd.approve, root, PAGE, "rev", "0" * 64), os.path.lexists(ok)), ((409, "the command changed; look again"), False))
eq(c + ": the current digest", (refused(pd.approve, root, PAGE, "rev", pd.digest(s)), pd.approved(root, PAGE), mode(ok), json.loads(disk(ok))),
   (("took", None), {"rev": True}, 0o600, {"approved": {PAGE: {"rev": pd.digest(s)}}}))
eq(c + ": an unknown source", refused(pd.approve, root, PAGE, "nope", pd.digest(s)), (404, "no such source on this page; nothing was recorded"))
pd.approve(root, PAGE, "rev", None, allow=False)
eq(c + ": revoked", (pd.approved(root, PAGE), json.loads(disk(ok))), ({"rev": False}, {"approved": {}}))
other = pd.source_of(PAGE, "other", ["true"], root)
pd.approve(root, PAGE, "rev", pd.digest(s)); pd.source_add(root, other); pd.approve(root, PAGE, "other", pd.digest(other))
edited = dict(s, argv=["git", "log", "-5"])
put(src, json.dumps({"sources": [edited]}).encode())
eq(c + ": a source changed by hand reads as not approved", pd.approved(root, PAGE), {"rev": False})
pd.approve(root, PAGE, "rev", pd.digest(edited))
eq(c + ": the approval of a source removed by hand is dropped", json.loads(disk(ok)), {"approved": {PAGE: {"rev": pd.digest(edited)}}})
held(c)

c = "a replacing add and a removal drop the source's approval and its stored value"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
pd.source_add(root, s); pd.approve(root, PAGE, "rev", pd.digest(s))
ok, vals = os.path.join(root, pd.APPROVALS), values_at(root)
store(vals, rev=1, other=2)
eq(c + ": the values stored", pd.data_read(root, PAGE), {"rev": {"value": 1, "at": AT}, "other": {"value": 2, "at": AT}})
s2 = pd.source_of(PAGE, "rev", ["git", "log", "-2"], root)
pd.source_add(root, s2)
eq(c + ": a replacing add", (json.loads(disk(ok)), pd.approved(root, PAGE), pd.data_read(root, PAGE)), ({"approved": {}}, {"rev": False}, {"other": {"value": 2, "at": AT}}))
pd.approve(root, PAGE, "rev", pd.digest(s2)); store(vals, rev=1, other=2)
eq(c + ": a removal", (pd.source_remove(root, PAGE, "rev"), pd.sources(root), json.loads(disk(ok)), pd.data_read(root, PAGE)),
   (True, [], {"approved": {}}, {"other": {"value": 2, "at": AT}}))
before = snap(root)
eq(c + ": a second removal writes nothing", (pd.source_remove(root, PAGE, "rev"), snap(root)), (False, before))
held(c)

c = "reading a page's values and approvals in a docroot with no .data and no source writes nothing"
root = fresh(); before = sorted(os.listdir(root))
eq(c, (pd.data_read(root, PAGE), pd.approved(root, PAGE), sorted(os.listdir(root))), ({}, {}, before))
held(c)

c = "a .data.json, .data-ok.json or .data/ file that does not parse, or holds a number past a float, NaN or a lone surrogate's escape, is refused before anything writes: .data.json stops dk and reads as no source, the other two are moved to .bad and read as empty"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
src, ok = os.path.join(root, pd.SOURCES), os.path.join(root, pd.APPROVALS)
put(src, b"{nope")
eq(c + ": the server reads no source", pd.sources(root), [])
for desc, got in (("dk's strict read", refused(pd.sources, root, strict=True)), ("source_add", refused(pd.source_add, root, s))):
    eq(c + ": " + desc, (got[0], "move .data.json aside" in str(got[1])), (500, True))
eq(c + ": .data.json stays", disk(src), b"{nope")
os.unlink(src); pd.source_add(root, s)
put(ok, b"{nope")
eq(c + ": .data-ok.json", (pd.approved(root, PAGE), disk(ok + ".bad"), os.path.lexists(ok)), ({"rev": False}, b"{nope", False))
vals = values_at(root); put(vals, b"{nope")
eq(c + ": the page's .data/ file", (pd.data_read(root, PAGE), disk(vals + ".bad"), os.path.lexists(vals)), ({}, b"{nope", False))
UNWRITABLE = (("1e400", b"1e400"), ("NaN", b"NaN"), ("a lone surrogate's escape", b'"\\ud800"'))
for desc, value in UNWRITABLE:
    raw = b'{"page": "%s", "data": {"x": {"value": %s, "at": "%s"}}}' % (PAGE.encode(), value, AT.encode())
    put(vals, raw)
    eq(c + ": the page's .data/ file holding " + desc, (pd.data_read(root, PAGE), disk(vals + ".bad"), os.path.lexists(vals)), ({}, raw, False))
declared = disk(src)
for desc, value in UNWRITABLE:
    raw = declared.replace(b'"git"', value, 1)
    put(src, raw)
    eq(c + ": .data.json holding " + desc, (pd.sources(root), refused(pd.source_add, root, s)[0], "move .data.json aside" in str(refused(pd.sources, root, strict=True)[1]), disk(src)), ([], 500, True, raw))
put(src, declared)
for desc, value in UNWRITABLE:
    raw = b'{"approved": {"%s": {"rev": %s}}}' % (PAGE.encode(), value)
    put(ok, raw)
    eq(c + ": .data-ok.json holding " + desc, (pd.approved(root, PAGE), disk(ok + ".bad"), os.path.lexists(ok)), ({"rev": False}, raw, False))
held(c)

c = "a symlinked .data, .data.json or .data-ok.json is refused with a line, nothing written outside"
root = fresh(); s = pd.source_of(PAGE, "rev", ["git", "log", "-1"], root, 30, None)
out = tempfile.mkdtemp(dir=base)
src, ok = os.path.join(root, pd.SOURCES), os.path.join(root, pd.APPROVALS)
put(os.path.join(out, "sources.json"), json.dumps({"sources": [s]}).encode())
os.symlink(os.path.join(out, "sources.json"), src)
before = snap(out)
eq(c + ": .data.json, source_add", linked(refused(pd.source_add, root, s)), (500, True))
eq(c + ": .data.json, source_remove", linked(refused(pd.source_remove, root, PAGE, "rev")), (500, True))
eq(c + ": .data.json, dk's strict read", linked(refused(pd.sources, root, strict=True)), (500, True))
eq(c + ": .data.json, approve", linked(refused(pd.approve, root, PAGE, "rev", pd.digest(s))), (500, True))
eq(c + ": .data.json, outside and the link", (snap(out), os.path.islink(src), os.path.lexists(ok)), (before, True, False))
os.unlink(src); pd.source_add(root, s)
put(os.path.join(out, "approvals.json"), json.dumps({"approved": {PAGE: {"rev": pd.digest(s)}}}).encode())
os.symlink(os.path.join(out, "approvals.json"), ok)
before, kept = snap(out), snap(root)
for name, fn, args in (("approve", pd.approve, (root, PAGE, "rev", pd.digest(s))), ("source_add", pd.source_add, (root, s)), ("source_remove", pd.source_remove, (root, PAGE, "rev"))):
    eq(c + ": .data-ok.json, " + name + ", .data.json as it was", (linked(refused(fn, *args)), snap(root) == kept), ((500, True), True))
eq(c + ": .data-ok.json, outside and the link", (snap(out), os.path.islink(ok)), (before, True))
os.unlink(ok); pd.source_add(root, s); pd.approve(root, PAGE, "rev", pd.digest(s))
far = tempfile.mkdtemp(dir=base)
store(os.path.join(far, pd.page_id(PAGE) + ".json"), rev=1)
os.rmdir(os.path.join(root, pd.DATA_DIR)) if os.path.isdir(os.path.join(root, pd.DATA_DIR)) else None
os.symlink(far, os.path.join(root, pd.DATA_DIR))
before, kept = snap(far), snap(root)
eq(c + ": .data, data_read", linked(refused(pd.data_read, root, PAGE)), (500, True))
for name, fn, args in (("source_add", pd.source_add, (root, s)), ("source_remove", pd.source_remove, (root, PAGE, "rev"))):
    eq(c + ": .data, " + name + " of a source with a value, .data.json as it was", (linked(refused(fn, *args)), snap(root) == kept), ((500, True), True))
eq(c + ": .data, outside", snap(far), before)
held(c)

def add(root, name, code, timeout=30, every=None, argv=None, cwd=None):
    """Declares [sys.executable, "-c", code] (or argv) on PAGE, run in cwd or root, and approves it."""
    src = pd.source_of(PAGE, name, argv or [sys.executable, "-c", code], cwd or root, timeout, every, least=1)
    pd.source_add(root, src); pd.approve(root, PAGE, name, pd.digest(src))
    return src
def plant(root, **values):
    """Each value stored by hand under its name, at AT, merged with what the page's .data/ file holds."""
    path = values_at(root)
    kept = json.loads(disk(path))["data"] if os.path.lexists(path) else {}
    kept.update({n: {"value": v, "at": AT} for n, v in values.items()})
    put(path, json.dumps({"page": PAGE, "data": kept}).encode())
def done(r, root):
    """Stops what r runs, waits for its threads and removes root."""
    r.stop_all()
    for e in list(r.live.values()):
        e["thread"].join(5)
    shutil.rmtree(root, ignore_errors=True)
def ran(at):
    return isinstance(at, str) and at != AT and abs(calendar.timegm(time.strptime(at, pd.STAMP)) - time.time()) < 10
def first(got):
    return got[0] or {}
def gone(pids, within):
    """True once no pid answers os.kill(pid, 0), looked at for up to within s."""
    end = time.time() + within
    while True:
        left = []
        for p in pids:
            try:
                os.kill(p, 0); left.append(p)
            except ProcessLookupError:
                pass
        if not left or time.time() > end:
            return not left
        time.sleep(0.05)
def started(r, name, within=3):
    """The live run's entry once its process started."""
    end = time.time() + within
    while time.time() < end:
        e = r.live.get((PAGE, name))
        if e and e["proc"]:
            return e
        time.sleep(0.02)
    return None

c = "an approved source's run stores its strict JSON value with the time it ran"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "ok", "print('{\"n\": 1}')")
    eq(c + ": the answer", r.start(PAGE), {"started": ["ok"], "skipped": []})
    got = r.wait(["ok"], PAGE, 10); at = first(got).get("at")
    eq(c + ": its outcome", (got, ran(at)), ([{"name": "ok", "ok": True, "at": at}], True))
    eq(c + ": stored", pd.data_read(root, PAGE), {"ok": {"value": {"n": 1}, "at": at}})
    eq(c + ": .data 0700, its file 0600", (mode(os.path.join(root, pd.DATA_DIR)), mode(values_at(root))), (0o700, 0o600))
finally:
    done(r, root)
held(c)

c = "a command runs as argv with no shell, stdin /dev/null, its recorded folder and the server's environment"
root = fresh(); r = pd.Runner(root, least=2)
probe = "import json, os, sys; print(json.dumps([os.getcwd(), os.path.samestat(os.fstat(0), os.stat(os.devnull)), os.environ.get('DK_PROBE'), sys.argv[1:]]))"
try:
    os.environ["DK_PROBE"] = "here"
    add(root, "probe", None, argv=[sys.executable, "-c", probe, "$(touch x); echo hi"])
    r.start(PAGE); r.wait(["probe"], PAGE, 10)
    eq(c, (pd.data_read(root, PAGE).get("probe", {}).get("value"), os.path.lexists(os.path.join(root, "x"))),
       ([os.path.realpath(root), True, "here", ["$(touch x); echo hi"]], False))
finally:
    os.environ.pop("DK_PROBE", None); done(r, root)
held(c)

c = "a non-zero exit, a timeout, output over 1 MiB, output that is not strict JSON and a missing command or folder each store an error with the stderr tail beside the last value"
root = fresh(); r = pd.Runner(root, least=2)
nest = lambda n: "[" * n + "]" * n
NOT_JSON = "output is not strict JSON"
cases = (("exit", "import sys; sys.stderr.write('boom'); sys.exit(3)", None, ("exited 3", 3, "boom")),
         ("big", "print('1' * (1024 * 1024 + 1))", None, ("output over 1 MiB", None, "")),
         ("nan", "print('NaN')", None, (NOT_JSON, 0, "")), ("inf", "print('Infinity')", None, (NOT_JSON, 0, "")), ("huge", "print('1e400')", None, (NOT_JSON, 0, "")),
         ("deep", "print(%r)" % nest(65), None, (NOT_JSON, 0, "")), ("text", "print('not json')", None, (NOT_JSON, 0, "")),
         ("missing", None, ["/nonexistent/cmd"], ("command not found: /nonexistent/cmd", None, "")),
         ("tail", "import sys; sys.stderr.write('a' * 1000 + 'b' * 2000); sys.exit(1)", None, ("exited 1", 1, "b" * 2000)))
try:
    for name, code, argv, _ in cases:
        add(root, name, code, argv=argv)
    add(root, "slow", "import time; time.sleep(10)", timeout=1); add(root, "deep64", "print(%r)" % nest(64))
    moved = os.path.join(root, "gone")
    add(root, "moved", "print(1)", cwd=moved)
    plant(root, slow=1, deep64=1, moved=1, **{name: 1 for name, _, _, _ in cases})
    t0 = time.time(); r.start(PAGE, "slow"); got = r.wait(["slow"], PAGE, 5)
    eq(c + ": a timeout's outcome within 2 s", (first(got).get("error"), time.time() - t0 < 2), ("timed out after 1 s", True))
    names = [name for name, _, _, _ in cases] + ["deep64", "moved"]
    eq(c + ": all started", sorted(r.start(PAGE)["started"]), sorted(names))
    r.wait(names, PAGE, 20)
    stored = pd.data_read(root, PAGE)
    for name, _, _, (error, code, tail) in cases + (("slow", None, None, ("timed out after 1 s", None, "")), ("moved", None, None, ("folder not found: " + moved, None, ""))):
        e = stored.get(name, {})
        eq(c + ": " + name, (e, ran(e.get("at"))), ({"value": 1, "at": e.get("at"), "error": error, "exit": code, "stderr": tail}, True))
    eq(c + ": 64 nested lists are a value", stored.get("deep64", {}).get("value"), json.loads(nest(64)))
finally:
    done(r, root)
held(c)

c = "a value holding a lone surrogate's escape is not strict JSON, and the page's other values stay"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "z", "print(5)"); add(root, "x", "print('{\"a\": \"\\\\ud800\"}')")
    r.start(PAGE, "z"); r.wait(["z"], PAGE, 10)
    r.start(PAGE, "x"); got = r.wait(["x"], PAGE, 10)
    stored = pd.data_read(root, PAGE)
    eq(c, (first(got).get("error"), stored.get("z", {}).get("value"), stored.get("x", {}).get("error"), os.path.lexists(values_at(root) + ".bad")), (NOT_JSON, 5, NOT_JSON, False))
finally:
    done(r, root)
held(c)

c = "a stored lone surrogate's escape is moved to .bad before a run or a removal on its page writes, and an argument holding one makes .data.json not parse, so nothing runs"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "z", "print(5)"); add(root, "y", "print(6)")
    planted = ('{"page": "%s", "data": {"y": {"value": "\\ud800", "at": "%s"}, "z": {"value": 4, "at": "%s"}}}' % (PAGE, AT, AT)).encode()
    put(values_at(root), planted)
    r.start(PAGE, "z"); got = r.wait(["z"], PAGE, 10)
    eq(c + ": a run of another source", (first(got).get("ok"), pd.data_read(root, PAGE), os.path.lexists(values_at(root) + ".bad") and disk(values_at(root) + ".bad")), (True, {"z": {"value": 5, "at": first(got).get("at")}}, planted))
    put(values_at(root), planted)
    try:
        removed = pd.source_remove(root, PAGE, "z")
    except ValueError as exc:
        removed = repr(exc)
    eq(c + ": a removal of another source", (removed, [s["name"] for s in pd.sources(root)], pd.data_read(root, PAGE)), (True, ["y"], {}))
    odd = pd.source_of(PAGE, "odd", [sys.executable, "-c", "print(1)", "\ud800"], root, 30, None, least=1)
    put(os.path.join(root, pd.SOURCES), json.dumps({"sources": pd.sources(root) + [odd]}).encode())
    eq(c + ": an argument holding a lone surrogate, written into .data.json by hand", (refused(pd.approve, root, PAGE, "odd", pd.digest(odd))[0], refused(r.start, PAGE, "odd"), pd.sources(root)), (500, (404, "no such source on this page"), []))
finally:
    done(r, root)
held(c)

c = "a timeout and a stop kill the command and its children"
root = fresh(); r = pd.Runner(root, least=2)
spawn = ("import json, os, subprocess, sys, time\n"
         "p = subprocess.Popen([sys.executable, '-c', 'import time; time.sleep(30)'])\n"
         "open('child.pid', 'w').write(json.dumps([os.getpid(), p.pid]))\n"
         "time.sleep(30)")
def pids_of(root, within=5):
    end = time.time() + within
    while time.time() < end:
        try:
            pids = json.loads(disk(os.path.join(root, "child.pid")))
            if len(pids) == 2:
                return pids
        except (OSError, ValueError):
            pass
        time.sleep(0.05)
    return []
try:
    add(root, "spawn", spawn, timeout=1)
    r.start(PAGE, "spawn"); got = r.wait(["spawn"], PAGE, 10)
    pids = pids_of(root)
    eq(c + ": the timeout", (first(got).get("error"), len(pids), gone(pids, 1)), ("timed out after 1 s", 2, True))
    os.unlink(os.path.join(root, "child.pid"))
    add(root, "stay", spawn, timeout=30)
    r.start(PAGE, "stay"); pids = pids_of(root); time.sleep(0.5)
    t0 = time.time(); r.stop_all(); got = r.wait(["stay"], PAGE, 5)
    eq(c + ": the stop", (first(got).get("error"), len(pids), gone(pids, max(0, 1 - (time.time() - t0))), "stay" in pd.data_read(root, PAGE)), ("stopped", 2, True, False))
finally:
    done(r, root)
held(c)

c = "a run whose approvals cannot be read while it runs is killed at once and stores nothing"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "watched", "import time; time.sleep(5); print(1)")
    r.start(PAGE, "watched"); entry = started(r, "watched")
    ok = os.path.join(root, pd.APPROVALS); put(ok + ".far", disk(ok)); os.symlink(ok + ".far", ok + ".link"); os.replace(ok + ".link", ok)
    got = r.wait(["watched"], PAGE, 5)
    eq(c, (bool(entry) and gone([entry["proc"].pid], 1), "symlink" in str(first(got).get("error")), os.path.lexists(values_at(root))), (True, True, False))
finally:
    done(r, root)
held(c)

c = "a stop waits for a run that is starting its command, which is killed and stores nothing"
root = fresh(); r = pd.Runner(root, least=2)
real, made, entering = pd.subprocess.Popen, [], threading.Event()
def slow_popen(*args, **kw):
    entering.set(); time.sleep(0.5)
    p = real(*args, **kw); made.append(p)
    return p
try:
    add(root, "late", "import time; time.sleep(30); print(1)")
    pd.subprocess.Popen = slow_popen
    r.start(PAGE, "late"); entry = r.live.get((PAGE, "late"))
    entering.wait(5); r.stop_all()
    eq(c, (entry["thread"].is_alive(), [p.poll() is None for p in made], "late" in pd.data_read(root, PAGE)), (False, [False], False))
finally:
    pd.subprocess.Popen = real; done(r, root)
held(c)

c = "a value past the page's 2 MiB or a folder past its total stores its error and keeps the last value, lowered here"
root = fresh(); r = pd.Runner(root, least=2)
caps = pd.PAGE_DATA, pd.DATA_TOTAL
try:
    add(root, "forty", "print('\"' + 'x' * 38 + '\"')"); add(root, "wide", "print('\"' + 'z' * 300 + '\"')")
    plant(root, forty=1, wide=1, other="y" * 38)
    pd.PAGE_DATA = 64
    r.start(PAGE, "forty"); r.wait(["forty"], PAGE, 10)
    e = pd.data_read(root, PAGE).get("forty", {})
    eq(c + ": the page's cap", (e.get("value"), e.get("error")), (1, "this page's data is over 64 bytes"))
    pd.PAGE_DATA, pd.DATA_TOTAL = caps[0], 200
    r.start(PAGE, "wide"); r.wait(["wide"], PAGE, 10)
    e = pd.data_read(root, PAGE).get("wide", {})
    eq(c + ": the folder's total", (e.get("value"), e.get("error")), (1, "the data folder is full"))
finally:
    pd.PAGE_DATA, pd.DATA_TOTAL = caps; done(r, root)
held(c)

c = "a source runs once at a time and not within its gap: running, too soon, and a run lock another process holds"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "nap", "import time; open('nap.runs', 'a').write('x'); time.sleep(1); print(1)")
    add(root, "held", "open('held.runs', 'a').write('x'); print(1)")
    eq(c + ": twice at once", (r.start(PAGE, "nap"), r.start(PAGE, "nap")),
       ({"started": ["nap"], "skipped": []}, {"started": [], "skipped": [{"name": "nap", "why": "running"}]}))
    r.wait(["nap"], PAGE, 10)
    eq(c + ": right after its run", r.start(PAGE, "nap")["skipped"][0]["why"] in ("too soon (0 s)", "too soon (1 s)"), True)
    fd = os.open(os.path.join(pd._folder(root, True, pd.DATA_DIR), "%s.held.run" % pd.page_id(PAGE)), os.O_RDWR | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        answer = r.start(PAGE, "held"); time.sleep(0.3)
    finally:
        os.close(fd)
    eq(c + ": a run lock held elsewhere", (answer, os.path.lexists(os.path.join(root, "held.runs")), disk(os.path.join(root, "nap.runs"))),
       ({"started": [], "skipped": [{"name": "held", "why": "running"}]}, False, b"x"))
finally:
    done(r, root)
held(c)

c = "two starts of one source at once: one starts it, the other is skipped as running, and cancel reaches the run"
root = fresh(); r = pd.Runner(root, least=2)
busy, one_at_a_time = r._busy_elsewhere, threading.Lock()
def slow_busy(page, name):
    with one_at_a_time:
        mine = busy(page, name)
    time.sleep(0.3)  # widens the gap between a start's check and its reservation
    return mine
try:
    add(root, "both", "import time; time.sleep(5); print(1)")
    r._busy_elsewhere = slow_busy
    answers, gate = [], threading.Barrier(2)
    def go():
        gate.wait(); answers.append(r.start(PAGE, "both"))
    twice = [threading.Thread(target=go) for _ in range(2)]
    for t in twice: t.start()
    for t in twice: t.join(5)
    entry = started(r, "both")
    t0 = time.time(); r.cancel(PAGE, "both"); got = r.wait(["both"], PAGE, 5)
    eq(c, (sorted(answers, key=lambda a: a["started"]), bool(entry), first(got).get("error"), time.time() - t0 < 1, "both" in pd.data_read(root, PAGE)),
       ([{"started": [], "skipped": [{"name": "both", "why": "running"}]}, {"started": ["both"], "skipped": []}], True, "stopped", True, False))
finally:
    done(r, root)
held(c)

c = "at most 4 sources run at once, the rest waiting"
root = fresh(); r = pd.Runner(root, least=2)
lap = ("import time\n"
       "with open(%r, 'a') as f: f.write('start %%r\\n' %% time.time())\n"
       "time.sleep(0.6)\n"
       "with open(%r, 'a') as f: f.write('end %%r\\n' %% time.time())\n"
       "print(1)")
six = ["lap%d" % i for i in range(6)]
try:
    for name in six:
        add(root, name, lap % (name + ".log", name + ".log"))
    eq(c + ": all started", r.start(PAGE)["started"], six)
    r.wait(six, PAGE, 20)
    marks = sorted((float(t), +1 if w == "start" else -1) for name in six for w, t in (ln.split() for ln in disk(os.path.join(root, name + ".log")).decode().splitlines()))
    now = most = 0
    for _, step in marks:
        now += step; most = max(most, now)
    eq(c, (most, len(marks), sorted(n for n, e in pd.data_read(root, PAGE).items() if e.get("value") == 1)), (pd.RUN_AT_ONCE, 12, six))
finally:
    done(r, root)
held(c)

c = "an interval request runs a stale source alone, answers fresh within its interval and no interval for a source without one"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "tick", "print(1)", every=4); add(root, "once", "print(2)")
    eq(c + ": stale", r.start(PAGE, "tick", interval=True), {"started": ["tick"], "skipped": []})
    r.wait(["tick"], PAGE, 10); t0 = time.time()
    eq(c + ": fresh", r.start(PAGE, "tick", interval=True), {"started": [], "skipped": [{"name": "tick", "why": "fresh"}]})
    eq(c + ": no interval", r.start(PAGE, "once", interval=True), {"started": [], "skipped": [{"name": "once", "why": "no interval"}]})
    time.sleep(max(0, 2.1 - (time.time() - t0)))
    eq(c + ": stale again 2.1 s later", r.start(PAGE, "tick", interval=True), {"started": ["tick"], "skipped": []})
    r.wait(["tick"], PAGE, 10)
finally:
    done(r, root)
held(c)

c = "a revoked, removed or replaced source's run is killed or never starts, and stores nothing"
root = fresh(); r = pd.Runner(root, least=2)
def stopped_by(name, act):
    """(outcome error, ended within 1 s, stored) of a 5 s run that act ends."""
    add(root, name, "import time; time.sleep(5); print(1)")
    r.start(PAGE, name); started(r, name)
    t0 = time.time(); act(); got = r.wait([name], PAGE, 5)
    return first(got).get("error"), time.time() - t0 < 1, name in pd.data_read(root, PAGE)
try:
    for name, act in (("revoked", lambda: pd.approve(root, PAGE, "revoked", None, allow=False)),
                      ("removed", lambda: pd.source_remove(root, PAGE, "removed")),
                      ("replaced", lambda: pd.source_add(root, pd.source_of(PAGE, "replaced", [sys.executable, "-c", "print(2)"], root))),
                      ("cancelled", lambda: r.cancel(PAGE, "cancelled"))):
        eq(c + ": " + name, stopped_by(name, act), ("stopped", True, False))
finally:
    done(r, root)
one = pd.RUN_AT_ONCE
root = fresh()
try:
    pd.RUN_AT_ONCE = 1; r = pd.Runner(root, least=2)
finally:
    pd.RUN_AT_ONCE = one
try:
    add(root, "ahead", "import time; time.sleep(2); print(1)"); add(root, "behind", "print(2)")
    r.start(PAGE, "ahead"); started(r, "ahead")
    r.start(PAGE, "behind"); waiting = r.live.get((PAGE, "behind"))
    pd.approve(root, PAGE, "behind", None, allow=False)
    got = r.wait(["ahead", "behind"], PAGE, 10)
    eq(c + ": revoked while it waits", ([o and o.get("error") for o in got], waiting and waiting["proc"], sorted(pd.data_read(root, PAGE))), ([None, "stopped"], None, ["ahead"]))
finally:
    done(r, root)
watch = pd.WATCH_S
root = fresh(); r = pd.Runner(root, least=2)
try:
    pd.WATCH_S = 100
    add(root, "late", "import time; time.sleep(1); print(1)")
    r.start(PAGE, "late"); entry = started(r, "late")
    pd.approve(root, PAGE, "late", None, allow=False)
    got = r.wait(["late"], PAGE, 5)
    eq(c + ": revoked while it runs unwatched, it ends and stores nothing", (first(got).get("error"), entry and entry["proc"].returncode, "late" in pd.data_read(root, PAGE)), ("stopped", 0, False))
finally:
    pd.WATCH_S = watch; done(r, root)
held(c)

c = "a cid among the page's last 20 answers its first answer and starts nothing"
root = fresh(); r = pd.Runner(root, least=2)
try:
    add(root, "count", "open('runs', 'a').write('x'); print(1)")
    cid, once = "1" * 16, {"started": ["count"], "skipped": []}
    eq(c + ": twice", (r.start(PAGE, cid=cid), r.start(PAGE, cid=cid)), (once, once))
    r.wait(["count"], PAGE, 10); t0 = time.time()
    for i in range(19):
        r.start(PAGE, cid="%016x" % (i + 2))
    eq(c + ": after 19 other cids", (r.start(PAGE, cid=cid), disk(os.path.join(root, "runs"))), (once, b"x"))
    r.start(PAGE, cid="%016x" % 21)
    time.sleep(max(0, 2.1 - (time.time() - t0)))
    eq(c + ": after 20 other cids it starts again", r.start(PAGE, cid=cid), once)
    r.wait(["count"], PAGE, 10)
    eq(c + ": two runs", disk(os.path.join(root, "runs")), b"xx")
finally:
    done(r, root)
held(c)

sys.exit(1 if failed else 0)
PY
echo "PASS pagedata.test.sh"
