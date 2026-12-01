#!/usr/bin/env python3
"""pagedata.py — what a page saves, for serve.py and dk.sh: its saved state in <docroot>/.state/<id>.json (one file a page, written whole under .state.lock by one rename, 0600 in a 0700 folder, a batch's cid applied once, 256 KB of UTF-16 units a page and 16 MiB in all); a page's live-data sources in <docroot>/.data.json (declared by dk alone, argv with no shell, each named by a digest of its canonical JSON) and your approvals of them in .data-ok.json, under .data.lock; and the runner, which runs an approved source's argv with no shell in a process group of its own, killed at its timeout, when its approval goes and at stop, its strict JSON value or its error stored in .data/<id>.json beside the last good value. No work at import; serve.py hands it isolate and locked as it loads it.
Misses: a host without fcntl writes unlocked; a symlink swapped in between the check and the rename; a state file edited by hand is read as it stands, its page field checked; what the files an argument names hold, which no digest covers; a command that calls setsid escapes its group's kill, and a process killed outright (SIGKILL), or a dk data run killed by its caller, leaves its runs going.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/pagedata.py
"""
import calendar
import contextlib
import hashlib
import json
import math
import os
import re
import signal
import stat
import subprocess
import threading
import time

try:
    import fcntl
except ImportError:
    fcntl = None

isolate = locked = None  # set by serve.py as it loads this file: one replace_file, one nofollow and one lock for every docroot writer
STATE_DIR, STATE_LOCK = ".state", ".state.lock"
PAGE_UNITS = 256 * 1024  # a page's saved state: the UTF-16 units of each key plus its value, as frame.js counts them
KEY_UNITS = 256
STATE_TOTAL = 16 * 1024 * 1024  # .state/: the sum of its files' sizes, after a write
KEPT_CIDS = 20
STAMP = "%Y-%m-%dT%H:%M:%SZ"
STATE_FULL = "the preview's state folder is full"
OP_SHAPE = 'each op is ["set", key, value], ["del", key] or ["clear"], a key a string of at most %d characters and a value a string' % KEY_UNITS


class Refused(Exception):
    """A write not made: its HTTP status, the line said, and the page's bytes where the page's cap refused it."""

    def __init__(self, status, line, size=None):
        super().__init__(line)
        self.status, self.line, self.size = status, line, size


def page_id(page):
    """The first 24 hex of the SHA-256 of the page path as served, uncut."""
    return hashlib.sha256(page.encode("utf-8", "surrogatepass")).hexdigest()[:24]


def units(text):
    """text's length in UTF-16 code units, as JavaScript's length counts it."""
    return len(text.encode("utf-16-le", "surrogatepass")) // 2


def state_bytes(items):
    return sum(units(k) + units(v) for k, v in items.items())


def _sized(n):
    """n as a cap's message says it: in MiB or KB when whole, else in bytes."""
    for unit, size in (("MiB", 1 << 20), ("KB", 1 << 10)):
        if n >= size and not n % size:
            return "%d %s" % (n // size, unit)
    return "%d bytes" % n


def _key(k):
    return isinstance(k, str) and units(k) <= KEY_UNITS


def ops_of(body):
    """(ops, movein) of a /_state body holding exactly one of ops, clear: true or movein (a list of [key, value]); Refused(400) for anything else."""
    given = [k for k in ("ops", "clear", "movein") if k in body]
    if len(given) != 1:
        raise Refused(400, "send exactly one of ops, clear and movein")
    if given == ["clear"]:
        if body["clear"] is not True:
            raise Refused(400, "clear must be true")
        return [["clear"]], False
    rows = body[given[0]]
    if not isinstance(rows, list) or not rows:
        raise Refused(400, "%s must be a list of at least one" % given[0])
    for op in rows:
        if given[0] == "movein":
            ok = isinstance(op, list) and len(op) == 2 and _key(op[0]) and isinstance(op[1], str)
        else:
            ok = isinstance(op, list) and (op == ["clear"] or len(op) == 2 and op[0] == "del" and _key(op[1])
                                           or len(op) == 3 and op[0] == "set" and _key(op[1]) and isinstance(op[2], str))
        if not ok:
            raise Refused(400, OP_SHAPE if given[0] == "ops" else "each movein entry is [key, value], a key of at most %d characters and a value a string" % KEY_UNITS)
    return rows, given[0] == "movein"


def _folder(root, make, name=STATE_DIR):
    """<root>/<name>, made 0700 when make and missing; None when missing and not made; Refused(500) when it is a symlink or not a folder."""
    path = os.path.join(root, name)
    if make:
        try:
            os.mkdir(path, 0o700)
        except FileExistsError:
            pass
    try:
        mode = os.lstat(path).st_mode
    except FileNotFoundError:
        return None
    if not stat.S_ISDIR(mode):
        raise Refused(500, "%s is a symlink or not a folder; nothing was saved" % path)
    return path


def _held(path, page):
    """The state at path for page, never through a symlink: an empty one when there is no file or it holds another page; a file that does not parse is moved to <path>.bad and read as empty, with bad True."""
    empty = {"page": page, "updated": None, "items": {}, "cids": [], "bad": False}
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))
    except FileNotFoundError:
        return empty
    except OSError:
        raise Refused(500, "%s is a symlink or cannot be read; nothing was saved" % path)
    with os.fdopen(fd, "rb") as fh:
        if not stat.S_ISREG(os.fstat(fh.fileno()).st_mode):
            raise Refused(500, "%s is not a file; nothing was saved" % path)
        raw = fh.read()
    try:
        kept = json.loads(raw.decode("utf-8"))
        if not isinstance(kept, dict):
            raise ValueError("not an object")
    except (ValueError, RecursionError):
        os.replace(path, path + ".bad")
        return dict(empty, bad=True)
    if kept.get("page") != page:
        return empty
    items = kept.get("items") if isinstance(kept.get("items"), dict) else {}
    cids = kept.get("cids") if isinstance(kept.get("cids"), list) else []
    return {"page": page, "updated": kept.get("updated") if isinstance(kept.get("updated"), str) else None,
            "items": {k: v for k, v in items.items() if isinstance(v, str)}, "cids": [c for c in cids if isinstance(c, str)][-KEPT_CIDS:], "bad": False}


def _write(path, state):
    data = json.dumps({k: state[k] for k in ("page", "updated", "items", "cids")}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    folder = os.path.dirname(path)
    held = sum(e.stat(follow_symlinks=False).st_size for e in os.scandir(folder) if e.is_file(follow_symlinks=False) and e.path != path)
    if held + len(data) > STATE_TOTAL:
        raise Refused(507, STATE_FULL)
    isolate.replace_file(path, data)


def state_read(root, page):
    """The page's state: {page, updated, items, cids, bad}; empty when it has none, and in a docroot with no .state, read without making .state.lock."""
    empty = {"page": page, "updated": None, "items": {}, "cids": [], "bad": False}
    if _folder(root, False) is None:
        return empty
    with locked(os.path.join(root, STATE_LOCK)):
        folder = _folder(root, False)
        if folder is None:
            return empty
        return _held(os.path.join(folder, page_id(page) + ".json"), page)


def state_apply(root, page, ops, cid, movein=False):
    """(state, bytes, kept) once ops (from ops_of) are applied in order, movein setting only keys the page does not hold (kept: how many it held); the state as it stands when cid is among its last KEPT_CIDS. Refused(507) past PAGE_UNITS, with the page's bytes, or past STATE_TOTAL, nothing written."""
    with locked(os.path.join(root, STATE_LOCK)):
        path = os.path.join(_folder(root, True), page_id(page) + ".json")
        held = _held(path, page)
        if cid in held["cids"]:
            return held, state_bytes(held["items"]), 0
        items, kept = dict(held["items"]), 0
        for op in ops:
            if movein:
                kept += op[0] in items
                items.setdefault(op[0], op[1])
            elif op[0] == "set":
                items[op[1]] = op[2]
            elif op[0] == "del":
                items.pop(op[1], None)
            else:
                items.clear()
        size = state_bytes(items)
        if size > PAGE_UNITS:
            raise Refused(507, "this page's saved state would pass %s; nothing was saved" % _sized(PAGE_UNITS), state_bytes(held["items"]))
        state = {"page": page, "updated": time.strftime(STAMP, time.gmtime()), "items": items, "cids": (held["cids"] + [cid])[-KEPT_CIDS:], "bad": held["bad"]}
        _write(path, state)
        return state, size, kept


def state_clear(root, page):
    """The page's state emptied, its cids kept, written by one rename; None, writing nothing, when it has no file."""
    with locked(os.path.join(root, STATE_LOCK)):
        folder = _folder(root, False)
        path = folder and os.path.join(folder, page_id(page) + ".json")
        if not path or not os.path.lexists(path):
            return None
        held = _held(path, page)
        state = dict(held, items={}, updated=time.strftime(STAMP, time.gmtime()))
        _write(path, state)
        return state


def state_all(root, served):
    """{page, updated, keys, bytes, gone} for each state file in .state/, by page; served(page) says the page is still served."""
    with locked(os.path.join(root, STATE_LOCK)):
        folder = _folder(root, False)
        names = sorted(e.name for e in os.scandir(folder) if e.name.endswith(".json") and e.is_file(follow_symlinks=False)) if folder else []
        out = []
        for name in names:
            try:
                with open(os.path.join(folder, name), "rb", opener=isolate.nofollow) as fh:
                    kept = json.loads(fh.read().decode("utf-8"))
                page = kept["page"] if isinstance(kept, dict) and isinstance(kept.get("page"), str) and page_id(kept["page"]) + ".json" == name else None
            except (OSError, ValueError, RecursionError):
                page = None
            if page is None:
                continue
            state = _held(os.path.join(folder, name), page)
            out.append({"page": page, "updated": state["updated"], "keys": len(state["items"]), "bytes": state_bytes(state["items"]), "gone": not served(page)})
        return sorted(out, key=lambda r: r["page"])


DATA_DIR, DATA_LOCK = ".data", ".data.lock"
SOURCES, APPROVALS = ".data.json", ".data-ok.json"
NAME = re.compile(r"[a-z0-9][a-z0-9-]{0,39}")
ARGV_PARTS, ARG_CHARS, ARGV_BYTES = 64, 4096, 16 * 1024
TIMEOUT_DEFAULT, TIMEOUT_MAX = 30, 120
EVERY_FLOOR, EVERY_MAX = 60, 86400
PAGE_SOURCES, ALL_SOURCES = 20, 200
CHANGED = "the command changed; look again"


def floor():
    """The least interval: DESIGN_KIT_DATA_FLOOR_S when it is an integer of 1 or more (a harness's setting, read by serve.py once at its start and by dk data add), else 60."""
    try:
        n = int(os.environ.get("DESIGN_KIT_DATA_FLOOR_S", ""))
    except ValueError:
        return EVERY_FLOOR
    return n if n >= 1 else EVERY_FLOOR


def digest(src):
    """The SHA-256 of the canonical JSON (sorted keys, compact, ASCII) of a source's page, name, argv, cwd, timeout and every."""
    keyed = {k: src.get(k) for k in ("page", "name", "argv", "cwd", "timeout", "every")}
    return hashlib.sha256(json.dumps(keyed, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode("ascii")).hexdigest()


def source_of(page, name, argv, cwd, timeout=TIMEOUT_DEFAULT, every=None, least=None):
    """The source these declare, its keys in order; Refused(400) with why for a bad name, argv, cwd, timeout or every (every at least least, else floor())."""
    least = floor() if least is None else least
    if not (isinstance(name, str) and NAME.fullmatch(name)):
        raise Refused(400, "a name is 1 to 40 of a-z, 0-9 and -, not starting with -")
    if not (isinstance(argv, list) and 1 <= len(argv) <= ARGV_PARTS and all(isinstance(a, str) and "\0" not in a and len(a) <= ARG_CHARS for a in argv)):
        raise Refused(400, "a command is 1 to %d arguments, each at most %d characters with no NUL" % (ARGV_PARTS, ARG_CHARS))
    if sum(len(a.encode("utf-8", "surrogatepass")) for a in argv) > ARGV_BYTES:
        raise Refused(400, "a command's arguments are at most 16 KiB together")
    if not (isinstance(cwd, str) and os.path.isabs(cwd) and "\0" not in cwd):
        raise Refused(400, "the folder a command runs in is an absolute path")
    if isinstance(timeout, bool) or not isinstance(timeout, int) or not 1 <= timeout <= TIMEOUT_MAX:
        raise Refused(400, "a timeout is 1 to %d seconds" % TIMEOUT_MAX)
    if every is not None and (isinstance(every, bool) or not isinstance(every, int) or not least <= every <= EVERY_MAX):
        raise Refused(400, "an interval is %d to %d seconds" % (least, EVERY_MAX))
    return {"page": page, "name": name, "argv": argv, "cwd": cwd, "timeout": timeout, "every": every}


def _store(root, name):
    """The object in the docroot dot file name, never through a symlink: None when there is none; Refused(500) for a symlink or another kind of file; ValueError when it does not parse."""
    path = os.path.join(root, name)
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))
    except FileNotFoundError:
        return None
    except OSError:
        raise Refused(500, "%s is a symlink or cannot be read; nothing was written" % path)
    with os.fdopen(fd, "rb") as fh:
        if not stat.S_ISREG(os.fstat(fh.fileno()).st_mode):
            raise Refused(500, "%s is not a file; nothing was written" % path)
        raw = fh.read()
    kept = json.loads(raw.decode("utf-8"))
    if not isinstance(kept, dict):
        raise ValueError("not an object")
    return kept


def _sources(root):
    """Every declared source, by page and name; Refused(500, "move .data.json aside") when it does not parse."""
    try:
        kept = _store(root, SOURCES)
    except (ValueError, RecursionError):
        raise Refused(500, "%s does not parse; move .data.json aside" % os.path.join(root, SOURCES))
    rows = kept.get("sources") if isinstance(kept, dict) and isinstance(kept.get("sources"), list) else []
    out = []
    for r in rows:
        try:
            out.append(source_of(r.get("page"), r.get("name"), r.get("argv"), r.get("cwd"), r.get("timeout"), r.get("every"), least=1))
        except (Refused, AttributeError):
            continue
    return sorted((s for s in out if isinstance(s["page"], str)), key=lambda s: (s["page"], s["name"]))


def sources(root, page=None, strict=False):
    """The declared sources, of page alone when given; a .data.json that does not parse reads as none, or raises Refused(500) with strict (dk)."""
    try:
        found = _sources(root)
    except Refused:
        if strict:
            raise
        return []
    return [s for s in found if page is None or s["page"] == page]


def _approvals(root):
    """{page: {name: digest}}; a .data-ok.json that does not parse is moved to .data-ok.json.bad and reads as none."""
    try:
        kept = _store(root, APPROVALS)
    except (ValueError, RecursionError):
        os.replace(os.path.join(root, APPROVALS), os.path.join(root, APPROVALS + ".bad"))
        return {}
    pages = kept.get("approved") if isinstance(kept, dict) and isinstance(kept.get("approved"), dict) else {}
    return {p: {n: d for n, d in names.items() if isinstance(d, str)} for p, names in pages.items() if isinstance(names, dict)}


def _approved(root, page):
    held = _approvals(root).get(page, {})
    return {s["name"]: held.get(s["name"]) == digest(s) for s in sources(root, page)}


def approved(root, page):
    """{name: True or False} for each source of page: True only while its approval names its current digest; a page with no source is read without making .data.lock."""
    if not sources(root, page):
        return {}
    with locked(os.path.join(root, DATA_LOCK)):
        return _approved(root, page)


def _write_json(root, name, obj):
    isolate.replace_file(os.path.join(root, name), json.dumps(obj, indent=1, ensure_ascii=False).encode("utf-8"))


def _dropping(root, page, name):
    """Reads page's approvals and stored values, so a store that is refused stops a caller before it writes; returns what drops name's approval and value."""
    held, path = _approvals(root), _data_path(root, page, False)
    values = _values(path, page) if path else {}
    def drop():
        if name in held.get(page, {}):
            del held[page][name]
            _write_json(root, APPROVALS, {"approved": {p: n for p, n in held.items() if n}})
        if name in values:
            del values[name]
            isolate.replace_file(path, json.dumps({"page": page, "data": values}, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode("utf-8"))
    return drop


def source_add(root, src):
    """Records src (from source_of) in .data.json under .data.lock by one rename, replacing a source of its page and name, whose approval and stored value go; Refused(409) past PAGE_SOURCES a page or ALL_SOURCES in all, Refused(500) when .data.json does not parse."""
    with locked(os.path.join(root, DATA_LOCK)):
        held = [s for s in _sources(root) if (s["page"], s["name"]) != (src["page"], src["name"])]
        if sum(s["page"] == src["page"] for s in held) >= PAGE_SOURCES:
            raise Refused(409, "a page has at most %d sources; remove one first" % PAGE_SOURCES)
        if len(held) >= ALL_SOURCES:
            raise Refused(409, "the preview holds at most %d sources; remove one first" % ALL_SOURCES)
        drop = _dropping(root, src["page"], src["name"])
        _write_json(root, SOURCES, {"sources": sorted(held + [src], key=lambda s: (s["page"], s["name"]))})
        drop()
    return src


def source_remove(root, page, name):
    """Removes the source, its approval and its stored value under .data.lock; False, writing nothing, when there is none."""
    with locked(os.path.join(root, DATA_LOCK)):
        held = _sources(root)
        left = [s for s in held if (s["page"], s["name"]) != (page, name)]
        if len(left) == len(held):
            return False
        drop = _dropping(root, page, name)
        _write_json(root, SOURCES, {"sources": left})
        drop()
    return True


def approve(root, page, name, given, allow=True):
    """Records (allow) or removes the approval of page's source name under .data.lock: Refused(404) for no such source, Refused(409, CHANGED) when given is not its current digest; approvals of sources that are gone are dropped."""
    with locked(os.path.join(root, DATA_LOCK)):
        found = {(s["page"], s["name"]): s for s in _sources(root)}
        src = found.get((page, name))
        if src is None:
            raise Refused(404, "no such source on this page; nothing was recorded")
        if allow and given != digest(src):
            raise Refused(409, CHANGED)
        held = {p: {n: d for n, d in names.items() if (p, n) in found} for p, names in _approvals(root).items()}
        if allow:
            held.setdefault(page, {})[name] = given
        else:
            held.get(page, {}).pop(name, None)
        _write_json(root, APPROVALS, {"approved": {p: n for p, n in held.items() if n}})


def _data_path(root, page, make):
    folder = _folder(root, make, DATA_DIR)
    return folder and os.path.join(folder, page_id(page) + ".json")


def _values(path, page):
    """The stored values of page at path: {name: entry}; a file that does not parse is moved to <path>.bad and reads as none."""
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))
    except FileNotFoundError:
        return {}
    except OSError:
        raise Refused(500, "%s is a symlink or cannot be read; nothing was written" % path)
    with os.fdopen(fd, "rb") as fh:
        if not stat.S_ISREG(os.fstat(fh.fileno()).st_mode):
            raise Refused(500, "%s is not a file; nothing was written" % path)
        raw = fh.read()
    try:
        kept = json.loads(raw.decode("utf-8"), parse_constant=_constant, parse_float=_finite)
        if not isinstance(kept, dict):
            raise ValueError("not an object")
        _size(kept)  # raises for a lone surrogate's escape, which the next write could not encode
    except (ValueError, RecursionError):
        os.replace(path, path + ".bad")
        return {}
    data = kept.get("data") if kept.get("page") == page and isinstance(kept.get("data"), dict) else {}
    return {n: e for n, e in data.items() if isinstance(e, dict) and isinstance(e.get("at"), str)}


def data_read(root, page):
    """{name: {value?, at, error?, exit?, stderr?}} of page's stored values, under .data.lock; in a docroot with no .data, read without making .data.lock."""
    if _folder(root, False, DATA_DIR) is None:
        return {}
    with locked(os.path.join(root, DATA_LOCK)):
        path = _data_path(root, page, False)
        return _values(path, page) if path else {}


RUN_AT_ONCE = 4
OUT_MAX = 1024 * 1024  # a run's stdout, and a value as compact UTF-8 JSON
PAGE_DATA = 2 * 1024 * 1024  # a page's values together, as compact UTF-8 JSON
DATA_TOTAL = 32 * 1024 * 1024  # .data/: the sum of its files' sizes, after a write
TAIL, DEPTH, GAP, RUN_CIDS = 2000, 64, 5, 20
WATCH_S = 0.25  # how often a running command's approval is looked at again


def _constant(name):
    raise ValueError("%s is not JSON" % name)


def _finite(text):
    value = float(text)
    if not math.isfinite(value):
        raise ValueError("%s is past a float" % text)
    return value


def _depth(value):
    """How deep value nests, as lists and objects inside each other."""
    most, todo = 0, [(value, 1)]
    while todo:
        v, d = todo.pop()
        if isinstance(v, (list, dict)):
            most = max(most, d)
            todo.extend((x, d + 1) for x in (v.values() if isinstance(v, dict) else v))
    return most


def strict(raw):
    """The value of raw, UTF-8 bytes of strict JSON nesting at most DEPTH deep, its numbers finite and its strings whole UTF-8; ValueError otherwise (NaN, Infinity, 1e400 and a lone surrogate's escape included)."""
    try:
        value = json.loads(raw.decode("utf-8"), parse_constant=_constant, parse_float=_finite)
    except (UnicodeDecodeError, RecursionError) as exc:
        raise ValueError(str(exc))
    if _depth(value) > DEPTH:
        raise ValueError("nested past %d" % DEPTH)
    _size(value)  # raises for a lone surrogate, which UTF-8 cannot write
    return value


def _size(value):
    return len(json.dumps(value, separators=(",", ":"), ensure_ascii=False, allow_nan=False).encode("utf-8"))


def _epoch(text):
    try:
        return calendar.timegm(time.strptime(text, STAMP))
    except (TypeError, ValueError):
        return None


@contextlib.contextmanager
def _run_lock(root, page, name):
    """Holds .data/<id>.<name>.run, never through a symlink, without waiting: yields False while another runner holds it; without fcntl, yields True."""
    path = os.path.join(_folder(root, True, DATA_DIR), "%s.%s.run" % (page_id(page), name))
    fd = os.open(path, os.O_RDWR | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        if fcntl:
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError:
                yield False
                return
        yield True
    finally:
        os.close(fd)


def _kill(proc):
    try:
        os.killpg(proc.pid, signal.SIGKILL)
    except (OSError, AttributeError):
        pass


class Runner:
    """The runs of one process (serve.py's, or one dk data run's): each approved source in a thread of its own, at most RUN_AT_ONCE at once, the rest waiting; a command is its argv with no shell, stdin /dev/null, its recorded folder, the process's environment and a process group of its own, killed with its group at its timeout, when its approval goes, at cancel and at stop; its digest is checked when it starts and again before its outcome is stored."""

    def __init__(self, root, least=None):
        self.root = root
        self.least = floor() if least is None else least  # read once, at the start of the server
        self.gap = min(GAP, self.least)
        self.slots = threading.BoundedSemaphore(RUN_AT_ONCE)
        self.lock = threading.Lock()
        self.live, self.answers, self.outcomes = {}, {}, {}
        self.stopping = threading.Event()

    def _current(self, src, held=False):
        """True while src is its page's declared source, unchanged, and its digest approved; held: the caller holds .data.lock."""
        if not held:
            with locked(os.path.join(self.root, DATA_LOCK)):
                return self._current(src, True)
        return _approved(self.root, src["page"]).get(src["name"]) is True and any(s == src for s in sources(self.root, src["page"]))

    def _busy_elsewhere(self, page, name):
        with _run_lock(self.root, page, name) as mine:
            return not mine

    def start(self, page, name=None, interval=False, cid=None):
        """{"started": [names], "skipped": [{"name", "why"}]} at once, why one of running, too soon (<N> s), fresh, not allowed, no interval; each started source runs in a thread of its own. A cid among the page's last RUN_CIDS answers what it answered then and starts nothing. Refused(404) for a name the page does not declare."""
        with self.lock:
            for kept, answer in self.answers.get(page, []):
                if cid is not None and kept == cid:
                    return answer
        srcs = sources(self.root, page)
        if name is not None:
            srcs = [s for s in srcs if s["name"] == name]
            if not srcs:
                raise Refused(404, "no such source on this page")
        ok, values, now = approved(self.root, page), data_read(self.root, page), time.time()
        started, skipped = [], []
        for src in srcs:
            key = (page, src["name"])
            last = _epoch(values.get(src["name"], {}).get("at"))
            ago = None if last is None else now - last
            every = max(src["every"], self.least) if src["every"] else None
            with self.lock:  # checked and reserved in one hold: two starts at once run a source once
                if not ok.get(src["name"]):
                    why = "not allowed"
                elif key in self.live or self._busy_elsewhere(*key):
                    why = "running"
                elif interval and every is None:
                    why = "no interval"
                elif interval and ago is not None and ago < every - min(5, every / 2):
                    why = "fresh"
                elif ago is not None and ago < self.gap:
                    why = "too soon (%d s)" % int(ago)
                else:
                    why = None
                    entry = {"proc": None, "cancel": threading.Event()}
                    entry["thread"] = threading.Thread(target=self._run, args=(src, entry), daemon=True)
                    self.live[key] = entry
                    entry["thread"].start()
            if why:
                skipped.append({"name": src["name"], "why": why})
            else:
                started.append(src["name"])
        answer = {"started": started, "skipped": skipped}
        with self.lock:
            self.answers[page] = (self.answers.get(page, []) + [(cid, answer)])[-RUN_CIDS:]
        return answer

    def _run(self, src, entry):
        key, outcome = (src["page"], src["name"]), None
        try:
            with self.slots:
                if entry["cancel"].is_set() or self.stopping.is_set() or not self._current(src):
                    return
                with _run_lock(self.root, *key) as mine:
                    if mine:
                        got = self._exec(src, entry)
                        if got is not None:
                            outcome = self._store(src, *got)
        except (OSError, Refused, ValueError) as exc:
            outcome = {"name": src["name"], "ok": False, "at": time.strftime(STAMP, time.gmtime()), "error": str(getattr(exc, "line", None) or exc)}
        finally:
            with self.lock:
                if self.live.get(key) is entry:
                    del self.live[key]
                self.outcomes[key] = outcome or {"name": src["name"], "ok": False, "at": time.strftime(STAMP, time.gmtime()), "error": "stopped"}

    def _exec(self, src, entry):
        """(value, None, None, "") or (None, error, exit, stderr tail) of one run; None when it was stopped or its approval went (nothing stored)."""
        try:
            proc = subprocess.Popen(src["argv"], cwd=src["cwd"], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True, close_fds=True)
        except OSError as exc:
            if not os.path.isdir(src["cwd"]):
                return None, "folder not found: %s" % src["cwd"], None, ""
            if isinstance(exc, FileNotFoundError):
                return None, "command not found: %s" % src["argv"][0], None, ""
            return None, "could not start: %s" % (exc.strerror or exc), None, ""
        entry["proc"] = proc
        out, err, over = bytearray(), bytearray(), threading.Event()
        def read_out():
            for chunk in iter(lambda: proc.stdout.read(65536), b""):
                out.extend(chunk)
                if len(out) > OUT_MAX:
                    over.set()
                    _kill(proc)
                    break
        def read_err():
            for chunk in iter(lambda: proc.stderr.read(65536), b""):
                err.extend(chunk)
                del err[:-TAIL * 4]
        readers = [threading.Thread(target=f, daemon=True) for f in (read_out, read_err)]
        for r in readers:
            r.start()
        deadline, looked, why = time.monotonic() + src["timeout"], time.monotonic(), None
        try:
            while proc.poll() is None:
                now = time.monotonic()
                if now > deadline:
                    why = "timed out after %d s" % src["timeout"]
                    break
                if now - looked >= WATCH_S:
                    looked = now
                    if not self._current(src):
                        entry["cancel"].set()
                if entry["cancel"].is_set() or self.stopping.is_set():
                    break
                time.sleep(0.05)
        finally:
            _kill(proc)  # its group too: no child stays after its leader
            proc.wait()
        for r in readers:
            r.join(2)
        if entry["cancel"].is_set() or self.stopping.is_set():
            return None
        tail = err.decode("utf-8", "replace")[-TAIL:]
        if over.is_set():
            return None, "output over %s" % _sized(OUT_MAX), None, tail
        if why:
            return None, why, None, tail
        if proc.returncode != 0:
            return None, "exited %d" % proc.returncode, proc.returncode, tail
        try:
            return strict(bytes(out)), None, 0, tail
        except ValueError:
            return None, "output is not strict JSON", 0, tail

    def _store(self, src, value, error, code, tail):
        """Stores a run's value, or its error beside the last value, by one rename under .data.lock; a value past OUT_MAX or the page's PAGE_DATA, and a folder past DATA_TOTAL, store their error instead. The outcome as start's callers print it; None, storing nothing, when src is no longer current under that lock."""
        page, name, at = src["page"], src["name"], time.strftime(STAMP, time.gmtime())
        with locked(os.path.join(self.root, DATA_LOCK)):
            if not self._current(src, True):
                return None
            path = _data_path(self.root, page, True)
            held = _values(path, page)
            if error is None:
                others = sum(_size(e["value"]) for n, e in held.items() if n != name and "value" in e)
                error = "output over %s" % _sized(OUT_MAX) if _size(value) > OUT_MAX else "this page's data is over %s" % _sized(PAGE_DATA) if others + _size(value) > PAGE_DATA else None
            last = {"value": held[name]["value"]} if "value" in held.get(name, {}) else {}
            entry = {"value": value, "at": at} if error is None else dict(last, at=at, error=error, exit=code, stderr=tail)
            folder = os.path.dirname(path)
            elsewhere = sum(e.stat(follow_symlinks=False).st_size for e in os.scandir(folder) if e.is_file(follow_symlinks=False) and e.path != path)
            data = json.dumps({"page": page, "data": dict(held, **{name: entry})}, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode("utf-8")
            if elsewhere + len(data) > DATA_TOTAL:
                entry = dict(last, at=at, error="the data folder is full", exit=code, stderr=tail)
                data = json.dumps({"page": page, "data": dict(held, **{name: entry})}, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode("utf-8")
            isolate.replace_file(path, data)
        return dict({"name": name, "ok": "error" not in entry, "at": at}, **({"error": entry["error"]} if "error" in entry else {}))

    def cancel(self, page, name):
        """Stops the source's waiting run and kills its running one with its group: neither stores anything."""
        with self.lock:
            entry = self.live.get((page, name))
        if entry:
            entry["cancel"].set()
            if entry["proc"]:
                _kill(entry["proc"])

    def wait(self, names, page, timeout=None):
        """The outcome of each of names' runs on page once it ended, in that order (dk data run)."""
        for n in names:
            with self.lock:
                entry = self.live.get((page, n))
            if entry:
                entry["thread"].join(timeout)
        with self.lock:
            return [self.outcomes.get((page, n)) for n in names]

    def stop_all(self, wait=2.0):
        """At the server's stop: every waiting run dropped and every running command killed with its group, their threads waited for up to wait s in all (a run still inside Popen kills its own)."""
        self.stopping.set()
        with self.lock:
            entries = list(self.live.values())
        for entry in entries:
            entry["cancel"].set()
            if entry["proc"]:
                _kill(entry["proc"])
        end = time.monotonic() + wait
        for entry in entries:
            entry["thread"].join(max(0, end - time.monotonic()))
