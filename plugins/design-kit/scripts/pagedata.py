#!/usr/bin/env python3
"""pagedata.py — what a page saves, for serve.py and dk.sh: its saved state in <docroot>/.state/<id>.json (one file a page, written whole under .state.lock by one rename, 0600 in a 0700 folder, a batch's cid applied once, 256 KB of UTF-16 units a page and 16 MiB in all). No work at import; serve.py hands it isolate and locked as it loads it.
Misses: a host without fcntl writes unlocked; a symlink swapped in between the check and the rename; a state file edited by hand is read as it stands, its page field checked.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/pagedata.py
"""
import hashlib
import json
import os
import stat
import time

isolate = locked = None  # set by serve.py as it loads this file: one replace_file, one nofollow and one lock for every docroot writer
STATE_DIR, STATE_LOCK = ".state", ".state.lock"
PAGE_UNITS = 256 * 1024  # a page's saved state: the UTF-16 units of each key plus its value, as frame.js counts them
KEY_UNITS = 256
STATE_TOTAL = 16 * 1024 * 1024  # .state/: the sum of its files' sizes, after a write
KEPT_CIDS = 20
STAMP = "%Y-%m-%dT%H:%M:%SZ"
STATE_FULL = "the preview's state folder is full"
OP_SHAPE = 'each op is ["set", key, value], ["del", key] or ["clear"], a key a string of at most 256 characters and a value a string'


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
            raise Refused(400, OP_SHAPE if given[0] == "ops" else "each movein entry is [key, value], a key of at most 256 characters and a value a string")
    return rows, given[0] == "movein"


def _folder(root, make):
    """<root>/.state, made 0700 when make and missing; None when missing and not made; Refused(500) when it is a symlink or not a folder."""
    path = os.path.join(root, STATE_DIR)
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
            raise Refused(507, "this page's saved state would pass 256 KB; nothing was saved", state_bytes(held["items"]))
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
