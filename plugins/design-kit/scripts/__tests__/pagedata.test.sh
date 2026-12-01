#!/usr/bin/env bash
# Drives pagedata.py's live-data part in-process, loaded through serve.py as dk.sh loads it: a source's digest, the rules of a declared command (name, argv, cwd, timeout, interval, the floor variable), the caps a page and in all (lowered here), approvals by digest, their revoke and drop, the runner (no shell, its group killed at its timeout, cancelled and stopped, strict JSON, the caps on a value, a page and the folder, one run at a time, 5 s apart, at most 4 at once), unreadable and symlinked stores.
# Misses: the routes and the stream (serve.test.sh), the viewer (viewer.test.sh), dk's verbs (dk.test.sh); a command that calls setsid, a server killed with SIGKILL (accepted residuals); Windows, where nothing is locked.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export PYTHONDONTWRITEBYTECODE=1
unset DESIGN_KIT_DATA_FLOOR_S
python3 -I - "$here/serve.py" "$tmp" <<'PY' || exit 1
import contextlib, hashlib, importlib.util, json, os, shutil, stat, sys, tempfile, time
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
eq(c + ": the order of keys", pd.digest(dict(reversed(list(s.items())))), pd.digest(s))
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

c = "a .data.json that does not parse stops dk and reads as no source; a .data-ok.json or .data/ file that does not parse is moved to .bad and read as empty"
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
eq(c + ": .data.json, approve reads no source", refused(pd.approve, root, PAGE, "rev", pd.digest(s)), (404, "no such source on this page; nothing was recorded"))
eq(c + ": .data.json, outside and the link", (snap(out), os.path.islink(src), os.path.lexists(ok)), (before, True, False))
os.unlink(src); pd.source_add(root, s)
put(os.path.join(out, "approvals.json"), json.dumps({"approved": {PAGE: {"rev": pd.digest(s)}}}).encode())
os.symlink(os.path.join(out, "approvals.json"), ok)
before = snap(out)
for name, fn, args in (("approve", pd.approve, (root, PAGE, "rev", pd.digest(s))), ("source_add", pd.source_add, (root, s)), ("source_remove", pd.source_remove, (root, PAGE, "rev"))):
    eq(c + ": .data-ok.json, " + name, linked(refused(fn, *args)), (500, True))
eq(c + ": .data-ok.json, outside and the link", (snap(out), os.path.islink(ok)), (before, True))
os.unlink(ok); pd.source_add(root, s); pd.approve(root, PAGE, "rev", pd.digest(s))
far = tempfile.mkdtemp(dir=base)
store(os.path.join(far, pd.page_id(PAGE) + ".json"), rev=1)
os.rmdir(os.path.join(root, pd.DATA_DIR)) if os.path.isdir(os.path.join(root, pd.DATA_DIR)) else None
os.symlink(far, os.path.join(root, pd.DATA_DIR))
before = snap(far)
eq(c + ": .data, data_read", linked(refused(pd.data_read, root, PAGE)), (500, True))
eq(c + ": .data, source_remove of a source with a value", linked(refused(pd.source_remove, root, PAGE, "rev")), (500, True))
eq(c + ": .data, outside", snap(far), before)
held(c)

sys.exit(1 if failed else 0)
PY
echo "PASS pagedata.test.sh"
