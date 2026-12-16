#!/usr/bin/env python3
"""versions.py — the one writer of an artifact's versions, and their read-only list (list_versions: no lock, no write): the ledger artifacts/<slug>.versions.json and artifacts/.versions/<slug>/vN.html, each new number one above the ledger's highest and the highest vN.html on disk, taken under artifacts/.versions/<slug>.lock (a bundle waits 10 s, DESIGN_KIT_LOCK_WAIT lowers it), the artifact written by one rename, a linked or unreadable ledger moved to .bad (.bad.N), never read through, and rebuilt from the files on disk (by a restore only once its other steps are done); a bundle equal to the newest version once both lose their design-kit-artifact and design-kit-tokens metas adds none; an input under artifacts/.src/<slug>/ keeps that folder as vN.src/ (10 MB at most, DESIGN_KIT_SRC_CAP lowers it), copied to a temp name and renamed in, links copied as links; a restore (restore, dk restore) writes version N again as the newest and renames N's source copy into .src/<slug>/, the folder it replaces kept as .versions/<slug>/replaced-<M+1>.src/, one version per cid and one row of <docroot>/restores.jsonl each, any failed step undone.
Misses: a writer that skips the lock; a host without fcntl, or a lock file that cannot be opened, goes on unlocked; a crash between the version file and the ledger leaves vN.html with no entry and the artifact behind until a bundle equal to vN puts both back (a changed one numbers above it); the lock is re-entrant within one thread only; a source copy holds .src/<slug>/ only, never the files a page loads from elsewhere; a copy that fails is named and skipped, the version still cut; a restore killed between two steps leaves what it moved under .versions/<slug>/ (replaced-*.src, .tmp-restore-*) and undoes nothing; a linked .versions/<slug>/ is followed by a bundle and by a restore; artifacts/.src/ is checked for a link once, before the lock, so one swapped in after that check is followed.
Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/versions.py
"""
import argparse
import contextlib
import datetime as _dt
import hashlib
import html
import importlib.util
import json
import os
import re
import secrets
import shutil
import stat
import sys
import tempfile
import threading
import time

try:
    import fcntl
except ImportError:
    fcntl = None

HERE = os.path.dirname(os.path.abspath(__file__))
BUNDLE_WAIT_S = 10.0
VERSION_FILE = re.compile(r"v([1-9][0-9]*)\.html\Z")
SRC_CAP = 10 * 1000 * 1000  # a source folder copied beside its version: 10 MB at most; DESIGN_KIT_SRC_CAP lowers it in the harness
STAMPS = re.compile(rb'<meta\s+name="design-kit-(?:artifact|tokens)"[^>]*>\s*', re.I)
STEPS = ("copy", "lock", "aside", "source", "version", "artifact", "ledger", "record")
RECENT_RESTORES = 50
CID = re.compile("[0-9a-f]{16}")
SLUG = re.compile("[a-z0-9-]+")
SHA256 = re.compile("[0-9a-f]{64}")
BRANCH = re.compile("[A-Za-z0-9._/-]{1,255}")
RESTORES = "restores.jsonl"
RESTORES_LOCK = ".restores.lock"
INDEX_NAMES = ("index.html", "index.tsx", "index.jsx")  # a folder's entry in this order; each names its slug after the folder
FOLDER_SCRIPT_EXT = (".tsx", ".jsx", ".ts", ".js")  # a folder's only script is its entry when it holds no page
ARTIFACT_META = re.compile(rb'<meta\s+name="design-kit-artifact"[^>]*>', re.I)


def _beside(name):
    """The module in name.py beside this file, by path: python3 -I leaves this folder off sys.path."""
    spec = importlib.util.spec_from_file_location("dk" + name, os.path.join(HERE, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


isolate = _beside("isolate")


class Busy(Exception):
    """The slug's lock was not taken in time."""


class NoVersion(ValueError):
    """The version asked for has no vN.html or no ledger entry, or the artifact, the ledger or artifacts/.src/ is a symbolic link."""


_local = threading.local()


def _held():
    return _local.__dict__.setdefault("held", {})


def _wait(wait_s):
    try:
        return min(wait_s, float(os.environ["DESIGN_KIT_LOCK_WAIT"]))
    except (KeyError, ValueError):
        return wait_s


@contextlib.contextmanager
def _flocked(path, wait_s, busy):
    """An exclusive flock on the file at path, opened 0600 and never through a link, polled every 50 ms; Busy(busy) after wait_s. Without fcntl or the file, goes on unlocked."""
    try:
        fd = os.open(path, os.O_RDWR | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
    except OSError:
        fd = None
    try:
        if fd is not None and fcntl:
            deadline = time.monotonic() + _wait(wait_s)
            while True:
                try:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except BlockingIOError:
                    if time.monotonic() >= deadline:
                        raise Busy(busy)
                    time.sleep(0.05)
        yield
    finally:
        if fd is not None:
            os.close(fd)


@contextlib.contextmanager
def slug_lock(out_dir, slug, wait_s):
    """Holds artifacts/.versions/<slug>.lock; raises Busy after wait_s. Re-entrant in one thread: a bundle holds it from reading its source to the ledger write."""
    path = os.path.join(out_dir, ".versions", slug + ".lock")
    key, held = os.path.realpath(path), _held()
    if held.get(key):
        held[key] += 1
        try:
            yield
        finally:
            held[key] -= 1
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with _flocked(path, wait_s, "another bundle or restore of %s is running" % slug):
        held[key] = 1
        try:
            yield
        finally:
            held.pop(key, None)


def _now():
    return _dt.datetime.now(_dt.timezone.utc).replace(microsecond=0).isoformat()


def _vdir(out_dir, slug):
    return os.path.join(out_dir, ".versions", slug)


def _ledger_path(out_dir, slug):
    return os.path.join(out_dir, slug + ".versions.json")


def _on_disk(out_dir, slug):
    """{N: path} for each vN.html under .versions/<slug>/."""
    try:
        names = os.listdir(_vdir(out_dir, slug))
    except OSError:
        return {}
    found = {}
    for name in names:
        m = VERSION_FILE.match(name)
        if m:
            found[int(m.group(1))] = os.path.join(_vdir(out_dir, slug), name)
    return found


def _entry_from_disk(out_dir, slug, n, path):
    with open(path, "rb") as fh:
        data = fh.read()
    date = _dt.datetime.fromtimestamp(os.stat(path).st_mtime, _dt.timezone.utc).replace(microsecond=0).isoformat()
    return {"v": n, "date": date, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(),
            "source": os.path.isdir(os.path.join(_vdir(out_dir, slug), "v%d.src" % n))}


def _page_mode(path):
    """The mode a served page written to path gets: the regular file there keeps its own, else 0666 less the umask, as a plain write gives. The umask is read from /proc/self/status: serve.py restores from request threads, and os.umask's round trip, used only where that file cannot be read, sets it to 0 for a moment."""
    with contextlib.suppress(OSError):
        st = os.lstat(path)
        if stat.S_ISREG(st.st_mode):
            return stat.S_IMODE(st.st_mode)
    mask = None
    with contextlib.suppress(OSError, ValueError, IndexError):
        with open("/proc/self/status", "rb") as fh:
            mask = next((int(line.split()[1], 8) for line in fh if line.startswith(b"Umask:")), None)
    if mask is None:
        mask = os.umask(0)
        os.umask(mask)
    return 0o666 & ~mask


def _write_ledger(out_dir, slug, ledger):
    isolate.replace_file(_ledger_path(out_dir, slug), json.dumps(ledger, indent=1).encode("utf-8"))


def _read_ledger(out_dir, slug):
    """(ledger, why): the slug's ledger, never read through a link, and why None; for a link or a file that does not parse, one rebuilt in memory from the vN.html files on disk, and why ("a symbolic link", "unreadable"). Writes nothing."""
    path = _ledger_path(out_dir, slug)
    if os.path.islink(path):
        ledger, why = None, "a symbolic link"
    else:
        why = "unreadable"
        try:
            with open(path, "rb", opener=isolate.nofollow) as fh:
                ledger = json.loads(fh.read().decode("utf-8"))
        except FileNotFoundError:
            return {"slug": slug, "versions": []}, None
        except (OSError, ValueError, RecursionError):
            ledger = None
    if isinstance(ledger, dict) and isinstance(ledger.setdefault("versions", []), list):
        return ledger, None
    return {"slug": slug, "versions": [_entry_from_disk(out_dir, slug, v, p) for v, p in sorted(_on_disk(out_dir, slug).items())]}, why


def _set_aside(path):
    """Renames path, a ledger that could not be read, to path.bad (.bad.N when taken); returns that name."""
    bad, n = path + ".bad", 0
    while os.path.lexists(bad):
        n += 1
        bad = "%s.bad.%d" % (path, n)
    os.rename(path, bad)
    return bad


def load_ledger(out_dir, slug, warnings):
    """The slug's ledger as a dict; a linked or unreadable one is moved to .bad (.bad.N when taken), never read through, rebuilt from the vN.html files on disk and written back. Call it under slug_lock."""
    ledger, why = _read_ledger(out_dir, slug)
    if why:
        path = _ledger_path(out_dir, slug)
        bad = _set_aside(path)
        _write_ledger(out_dir, slug, ledger)
        warnings.append("%s was %s: moved to %s and rebuilt from the %d version files on disk" % (path, why, bad, len(ledger["versions"])))
    return ledger


def _numbers(ledger):
    known = [e.get("v") for e in ledger.get("versions", []) if isinstance(e, dict)]
    return [v for v in known if isinstance(v, int) and not isinstance(v, bool) and v > 0]


def next_number(out_dir, slug, ledger):
    """One above both the ledger's highest v and the highest vN.html on disk; 1 when there is none."""
    return max(_numbers(ledger) + list(_on_disk(out_dir, slug)) + [0]) + 1


def strip_stamps(data):
    """data (bytes) without its design-kit-artifact and design-kit-tokens metas, and the whitespace after each: the bytes two versions are compared by."""
    return STAMPS.sub(b"", data)


def _src_cap():
    try:
        return min(SRC_CAP, int(os.environ["DESIGN_KIT_SRC_CAP"]))
    except (KeyError, ValueError):
        return SRC_CAP


def _source_root(out_dir, slug, src_dir):
    """artifacts/.src/<slug>/ when src_dir lies in it, else None: only such an input keeps a source copy."""
    if not src_dir:
        return None
    root, real = os.path.realpath(os.path.join(out_dir, ".src", slug)), os.path.realpath(src_dir)
    return root if (real == root or real.startswith(root + os.sep)) and os.path.isdir(root) else None


def _tree_bytes(root):
    total = 0
    for top, dirs, files in os.walk(root):
        for name in dirs + files:
            path = os.path.join(top, name)
            if os.path.islink(path) or os.path.isfile(path):
                total += os.lstat(path).st_size
    return total


def _copy_source(out_dir, slug, n, root, warnings):
    """Copies root to .versions/<slug>/.tmp-vN.src, links kept as links, then renames it to vN.src; True when vN.src is there."""
    tmp = os.path.join(_vdir(out_dir, slug), ".tmp-v%d.src" % n)
    try:
        size, cap = _tree_bytes(root), _src_cap()
        if size > cap:
            warnings.append(".src/%s/ is %d bytes, over the %d-byte cap: v%d keeps no source copy, so its restore puts back the bundle only" % (slug, size, cap, n))
            return False
        shutil.copytree(root, tmp, symlinks=True)
        os.rename(tmp, os.path.join(_vdir(out_dir, slug), "v%d.src" % n))
    except OSError as exc:
        shutil.rmtree(tmp, ignore_errors=True)
        warnings.append("the copy of .src/%s/ failed (%s): v%d keeps no source copy" % (slug, exc, n))
        return False
    return True


def stamp(doc, slug, version, date):
    meta = f'<meta name="design-kit-artifact" content="{html.escape(slug)} v{version} {date}">'
    doc = re.sub(r"<meta\s+name=\"design-kit-artifact\"[^>]*>\s*", "", doc, flags=re.I)
    m = re.search(r"<head\b[^>]*>", doc, flags=re.I)
    if m:
        doc = doc[: m.end()] + "\n" + meta + doc[m.end():]
    else:
        doc = f"<!doctype html><html><head><meta charset=\"utf-8\">{meta}</head><body>{doc}</body></html>"
    return with_stamp(doc, None)  # an artifact reads no tokens file: sha `none`, revision recorded


def tokens_stamp(tokens_path):
    """`<meta name="design-kit-tokens" content="<sha12> <gitshort|none>">` — the
    tokens file this build actually read (first 12 hex of its sha256, or `none`)
    and the repo revision, so a gallery can tell a page built against tokens
    that have since moved. Reads the file bytes; never the git index."""
    import hashlib
    import subprocess
    sha = "none"
    if tokens_path and os.path.isfile(tokens_path):
        with open(tokens_path, "rb") as fh:
            sha = hashlib.sha256(fh.read()).hexdigest()[:12]
    short = "none"
    try:
        r = subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True, timeout=5)
        if r.returncode == 0 and r.stdout.strip():
            short = r.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        pass
    return '<meta name="design-kit-tokens" content="%s %s">' % (sha, short)


def with_stamp(page, tokens_path):
    meta = tokens_stamp(tokens_path)
    page = re.sub(r'<meta\s+name="design-kit-tokens"[^>]*>\s*', "", page, flags=re.I)
    m = re.search(r"<head\b[^>]*>", page, flags=re.I)
    return page[: m.end()] + "\n" + meta + page[m.end():] if m else page


def _repair(out_dir, slug, n, path, was, ledger):
    """Puts back an equal bundle's vN: the artifact from vN when it is missing or differs from vN but for its stamps, vN's ledger entry when there is none."""
    artifact = os.path.join(out_dir, slug + ".html")
    try:
        with open(artifact, "rb") as fh:
            held = strip_stamps(fh.read())
    except OSError:
        held = None
    if held != strip_stamps(was):
        isolate.replace_file(artifact, was, mode=_page_mode(artifact))
    if n not in _numbers(ledger):
        ledger["versions"].append(_entry_from_disk(out_dir, slug, n, path))
        _write_ledger(out_dir, slug, ledger)


def add_version(out_dir, slug, doc, source, src_dir, warnings):
    """Cuts version N of slug from doc (str), under the slug's lock: vN.html, then the artifact by one rename, then the ledger entry."""
    with slug_lock(out_dir, slug, BUNDLE_WAIT_S):
        ledger = load_ledger(out_dir, slug, warnings)
        earlier = ledger.get("source")
        if source and earlier and earlier != source and os.path.exists(earlier):
            warnings.append('slug "%s" already holds versions of %s; pass --name to keep them apart' % (slug, earlier))
        if source:
            ledger["source"] = source
        n = next_number(out_dir, slug, ledger)
        date = _now()
        data = stamp(doc, slug, n, date).encode("utf-8")
        newest = _on_disk(out_dir, slug).get(n - 1)
        if newest:
            with open(newest, "rb") as fh:
                was = fh.read()
            if strip_stamps(was) == strip_stamps(data):
                _repair(out_dir, slug, n - 1, newest, was, ledger)
                _clear_mark(out_dir, slug)
                return {"version": n - 1, "unchanged": True, "bytes": len(was), "source_copied": False}
        version_path = os.path.join(_vdir(out_dir, slug), "v%d.html" % n)
        os.makedirs(_vdir(out_dir, slug), exist_ok=True)
        if os.path.lexists(version_path):
            raise FileExistsError(version_path)
        isolate.replace_file(version_path, data, mode=_page_mode(version_path))
        root = _source_root(out_dir, slug, src_dir)
        copied = bool(root) and _copy_source(out_dir, slug, n, root, warnings)
        artifact = os.path.join(out_dir, slug + ".html")
        isolate.replace_file(artifact, data, mode=_page_mode(artifact))
        ledger["versions"].append({"v": n, "date": date, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(), "source": copied})
        _write_ledger(out_dir, slug, ledger)
        _clear_mark(out_dir, slug)
    return {"version": n, "unchanged": False, "bytes": len(data), "source_copied": copied}


def mark_path(out_dir, slug):
    return os.path.join(out_dir, ".versions", slug + ".changed")


def _clear_mark(out_dir, slug):
    try:
        os.unlink(mark_path(out_dir, slug))
    except FileNotFoundError:
        pass


def live_rebuild(out_dir, slug, doc, session_id, warnings):
    """Writes the artifact from doc (str) stamped v<M>+, M the newest version (0 before any), and marks the slug changed, the mark first; equal to vM but for its stamps, puts vM's bytes back and clears the mark. Adds no version."""
    with slug_lock(out_dir, slug, BUNDLE_WAIT_S):
        kept = [v for v in _numbers(load_ledger(out_dir, slug, warnings)) if os.path.exists(os.path.join(_vdir(out_dir, slug), "v%d.html" % v))]
        newest = max(kept + [0])
        date = _now()
        data = stamp(doc, slug, "%d+" % newest, date).encode("utf-8")
        artifact = os.path.join(out_dir, slug + ".html")
        if newest:
            with open(os.path.join(_vdir(out_dir, slug), "v%d.html" % newest), "rb") as fh:
                was = fh.read()
            if strip_stamps(data) == strip_stamps(was):
                isolate.replace_file(artifact, was, mode=_page_mode(artifact))
                _clear_mark(out_dir, slug)
                return {"changed": False, "newest": newest}
        isolate.replace_file(mark_path(out_dir, slug), json.dumps({"session": session_id, "date": date}).encode("utf-8"))
        isolate.replace_file(artifact, data, mode=_page_mode(artifact))
    return {"changed": True, "newest": newest}


def slugify(s):
    s = re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
    return s or "artifact"


def entry_file(folder):
    """folder's entry page: index.html, else index.tsx, else index.jsx, else its only top-level .html or .md file, else, with neither, its only .tsx, .jsx, .ts or .js; None when it has none or several."""
    try:
        names = sorted(n for n in os.listdir(folder) if os.path.isfile(os.path.join(folder, n)))
    except OSError:
        return None
    for index in INDEX_NAMES:
        found = [n for n in names if n.lower() == index]
        if found:
            return os.path.join(folder, found[0])
    pages = [n for n in names if n.lower().endswith((".html", ".md"))]
    if not pages:
        pages = [n for n in names if n.lower().endswith(FOLDER_SCRIPT_EXT)]
    return os.path.join(folder, pages[0]) if len(pages) == 1 else None


def _cut_source(out_dir, slug, warnings):
    """(src_dir, source) of a cut: the .src/ folder the ledger's source lies in, with that source, or with the folder's entry page when that source is gone, the folder's name slugifies to slug and no other slug's ledger records that page; with no ledger source, .src/<slug>/ with its entry page; (None, None) when the ledger's source lies outside .src/ or its folder is gone, or with neither."""
    top = os.path.realpath(os.path.join(out_dir, ".src"))
    led = load_ledger(out_dir, slug, warnings).get("source")
    if isinstance(led, str) and led:
        led = os.path.realpath(led)
        parts = os.path.relpath(led, top).split(os.sep)
        folder = os.path.join(top, parts[0])
        if parts[0] in ("..", ".") or len(parts) < 2 or not os.path.isdir(folder):
            return None, None
        entry = entry_file(folder) if slugify(parts[0]) == slug and not os.path.isfile(led) else None
        entry = entry and os.path.realpath(entry)
        if entry and any(os.path.realpath(s) == entry for k, s in ledger_sources(out_dir).items() if k != slug):
            entry = None
        return folder, entry or led
    folder = os.path.join(top, slug)
    if not os.path.isdir(folder):
        return None, None
    entry = entry_file(folder)
    return folder, os.path.realpath(entry) if entry else None


def cut(out_dir, slug, session_id, warnings):
    """One version of slug from its live artifact when its changed mark is session_id's (None: any mark); None when there is nothing to cut."""
    def mine():
        try:
            with open(mark_path(out_dir, slug), "rb") as fh:
                m = json.loads(fh.read().decode("utf-8"))
        except FileNotFoundError:
            return False
        except (OSError, ValueError, RecursionError):
            m = None
        return session_id is None or (isinstance(m, dict) and m.get("session") == session_id)

    if not mine():
        return None
    with slug_lock(out_dir, slug, BUNDLE_WAIT_S):
        if not mine():
            return None
        try:
            with open(os.path.join(out_dir, slug + ".html"), "rb") as fh:
                doc = fh.read().decode("utf-8")
        except FileNotFoundError:
            _clear_mark(out_dir, slug)
            return None
        src_dir, source = _cut_source(out_dir, slug, warnings)
        r = add_version(out_dir, slug, doc, source, src_dir, warnings)
    return {"version": r["version"], "unchanged": r["unchanged"]}


def list_versions(out_dir, slug, before=None, limit=20):
    """The slug's versions below before, newest first, at most limit, read from its ledger, or from the vN.html files on disk when the ledger does not parse or is a link; the ledger is left as it is."""
    try:
        fd = isolate.nofollow(_ledger_path(out_dir, slug), os.O_RDONLY)
    except FileNotFoundError:
        entries = []
    except OSError:
        entries = None
    else:
        try:
            with os.fdopen(fd, "rb") as fh:
                ledger = json.loads(fh.read().decode("utf-8"))
        except (OSError, ValueError, RecursionError):
            ledger = None
        entries = ledger.get("versions", []) if isinstance(ledger, dict) else None
        entries = entries if isinstance(entries, list) else None
    if entries is None:
        entries = [_entry_from_disk(out_dir, slug, v, p) for v, p in sorted(_on_disk(out_dir, slug).items())]
    known = {}
    for e in entries:
        v = e.get("v") if isinstance(e, dict) else None
        if isinstance(v, int) and not isinstance(v, bool) and v > 0 and v not in known:
            size = e.get("bytes")
            known[v] = {"v": v, "date": e.get("date") if isinstance(e.get("date"), str) else "", "bytes": size if isinstance(size, int) and not isinstance(size, bool) else 0,
                        "source": e.get("source") is True}
    below = [v for v in sorted(known, reverse=True) if before is None or v < before]
    return {"slug": slug, "newest": max(known, default=0), "changed": os.path.lexists(mark_path(out_dir, slug)),
            "versions": [known[v] for v in below[:limit]], "older": len(below) > limit}


def published(out_dir, slug):
    """(the ledger's publish record, a dict or None, the warnings load_ledger gave), read under the slug's lock; None for a slug with no ledger."""
    warnings = []
    with slug_lock(out_dir, slug, BUNDLE_WAIT_S):
        record = load_ledger(out_dir, slug, warnings).get("published")
    return (record if isinstance(record, dict) else None), warnings


def record_publish(out_dir, slug, sha256, branch):
    """Sets the ledger's "published" to {sha256, date, branch} under the slug's lock, by one rename, no version entry touched; returns the warnings load_ledger gave."""
    if not isinstance(sha256, str) or not SHA256.fullmatch(sha256):
        raise ValueError("a sha256 is 64 of 0-9 a-f")
    if not isinstance(branch, str) or not BRANCH.fullmatch(branch):
        raise ValueError("a branch is 1 to 255 of A-Z, a-z, 0-9, ., _, / and -")
    warnings = []
    with slug_lock(out_dir, slug, BUNDLE_WAIT_S):
        ledger = load_ledger(out_dir, slug, warnings)
        ledger["published"] = {"sha256": sha256, "date": _now(), "branch": branch}
        _write_ledger(out_dir, slug, ledger)
    return warnings


def _fail_at(step):
    """Raises before step, one of STEPS, when DESIGN_KIT_RESTORE_FAIL_AT names it (the harness's way into each step)."""
    if os.environ.get("DESIGN_KIT_RESTORE_FAIL_AT") == step:
        raise OSError("injected failure at %s" % step)


def restamp(data, slug, version, date):
    """data (bytes) with its first design-kit-artifact meta replaced in place for version and date; its design-kit-tokens meta, what that version was built against, stays."""
    meta = ('<meta name="design-kit-artifact" content="%s v%s %s">' % (html.escape(slug), version, date)).encode("utf-8")
    m = ARTIFACT_META.search(data)
    if m:
        return data[: m.start()] + meta + data[m.end():]
    m = re.search(rb"<head\b[^>]*>", data, re.I)
    return data[: m.end()] + meta + b"\n" + data[m.end():] if m else meta + data


def _peek(out_dir, slug):
    """The ledger as read, never repaired; {} when it does not parse to an object."""
    try:
        with open(_ledger_path(out_dir, slug), "rb", opener=isolate.nofollow) as fh:
            ledger = json.load(fh)
    except (OSError, ValueError, RecursionError):
        return {}
    return ledger if isinstance(ledger, dict) else {}


def ledger_sources(out_dir):
    """{slug: source} for each ledger in out_dir whose source is a path (a str with no NUL), read as _peek reads it: never through a link, never repaired."""
    try:
        names = sorted(os.listdir(out_dir))
    except OSError:
        return {}
    found = {}
    for name in names:
        m = re.fullmatch(r"([a-z0-9-]+)\.versions\.json", name)
        source = _peek(out_dir, m.group(1)).get("source") if m else None
        if isinstance(source, str) and source and "\0" not in source:
            found[m.group(1)] = source
    return found


def _repeat(ledger, cid):
    """The answer an earlier restore with cid gave, when it is among the slug's last RECENT_RESTORES restore entries; else None."""
    entries = ledger.get("versions")
    restores = [e for e in entries if isinstance(e, dict) and "from" in e] if isinstance(entries, list) else []
    for e in reversed(restores[-RECENT_RESTORES:]):
        if e.get("cid") == cid:
            return {"version": e["v"], "from": e["from"], "source_restored": bool(e.get("source")), "repeat": True}
    return None


def _record(docroot, row, wait_s):
    """Appends row to <docroot>/restores.jsonl (0600, never through a link) under .restores.lock, which restore-notice.sh holds while it marks rows told."""
    lock = os.path.join(docroot, RESTORES_LOCK)
    with _flocked(lock, wait_s, "another restore or restore notice holds %s" % lock):
        fd = os.open(os.path.join(docroot, RESTORES), os.O_WRONLY | os.O_APPEND | os.O_CREAT | getattr(os, "O_NOFOLLOW", 0), 0o600)
        with os.fdopen(fd, "wb") as fh:
            fh.write((json.dumps(row) + "\n").encode("utf-8"))


def _held_bytes(path):
    """path's bytes, its target (a str) when it is a symbolic link, None when it is missing; never read through a link."""
    if os.path.islink(path):
        return os.readlink(path)
    try:
        with open(path, "rb", opener=isolate.nofollow) as fh:
            return fh.read()
    except FileNotFoundError:
        return None


def _put_back(path, was, mode=None):
    if was is None:
        os.unlink(path)
    elif isinstance(was, str):
        tmp = os.path.join(os.path.dirname(path), ".%s.%s" % (os.path.basename(path), secrets.token_hex(4)))
        os.symlink(was, tmp)
        try:
            os.replace(tmp, path)
        except BaseException:
            os.unlink(tmp)
            raise
    else:
        isolate.replace_file(path, was, mode=mode)


def restore(out_dir, slug, n, cid=None, wait_s=BUNDLE_WAIT_S):
    """Writes version n of slug again as version M+1, and n's source, when it kept one, back into .src/<slug>/, the source there kept as .versions/<slug>/replaced-<M+1>.src/; a cid among the slug's last RECENT_RESTORES restores answers that restore again. On a raise (Busy, NoVersion, ValueError, OSError) every step is undone, and an undo that fails is named in the OSError, the write it could not undo left in place."""
    if not isinstance(slug, str) or not SLUG.fullmatch(slug):
        raise ValueError("a slug is a-z, 0-9 and -")
    if not isinstance(n, int) or isinstance(n, bool) or n < 1:
        raise ValueError("N must be a positive integer")
    if cid is None:
        cid = secrets.token_hex(8)
    elif not isinstance(cid, str) or not CID.fullmatch(cid):
        raise ValueError("cid must be 16 of 0-9 a-f")
    out_dir = os.path.abspath(out_dir)
    vdir, live, art = _vdir(out_dir, slug), os.path.join(out_dir, ".src", slug), os.path.join(out_dir, slug + ".html")
    for path in (art, _ledger_path(out_dir, slug), os.path.join(out_dir, ".src")):
        if os.path.islink(path):
            raise NoVersion("%s is a symbolic link; version %d of %s was not restored" % (os.path.basename(path), n, slug))
    done = _repeat(_peek(out_dir, slug), cid)
    if done:
        return done
    version = os.path.join(vdir, "v%d.html" % n)
    if os.path.islink(version) or not os.path.isfile(version):
        raise NoVersion("version %d of %s does not exist" % (n, slug))
    tmp = None
    try:
        _fail_at("copy")
        tmp = tempfile.mkdtemp(prefix=".tmp-restore-", dir=vdir)
        with open(version, "rb", opener=isolate.nofollow) as fh, open(os.path.join(tmp, "bundle.html"), "wb") as out:
            shutil.copyfileobj(fh, out)
        src = os.path.join(vdir, "v%d.src" % n)
        has_src = os.path.isdir(src) and not os.path.islink(src)
        if has_src:
            for name in ("live", "kept"):
                shutil.copytree(src, os.path.join(tmp, name), symlinks=True)
        _fail_at("lock")
        with slug_lock(out_dir, slug, wait_s):
            ledger, unread = _read_ledger(out_dir, slug)
            done = _repeat(ledger, cid)
            if done:
                return done
            if n not in _numbers(ledger):
                raise NoVersion("version %d of %s does not exist" % (n, slug))
            m1 = next_number(out_dir, slug, ledger)
            date = _now()
            with open(os.path.join(tmp, "bundle.html"), "rb") as fh:
                data = restamp(fh.read(), slug, m1, date)
            undo = []
            try:
                _fail_at("aside")
                if has_src and os.path.lexists(live):
                    aside, k = os.path.join(vdir, "replaced-%d.src" % m1), 0
                    while os.path.lexists(aside):
                        k += 1
                        aside = os.path.join(vdir, "replaced-%d.%d.src" % (m1, k))
                    os.rename(live, aside)
                    undo.append((os.rename, aside, live))
                _fail_at("source")
                if has_src:
                    top = os.path.join(out_dir, ".src")
                    with contextlib.suppress(FileExistsError):
                        os.mkdir(top)
                        undo.append((os.rmdir, top))
                    os.rename(os.path.join(tmp, "live"), live)
                    undo.append((os.rename, live, os.path.join(tmp, "live")))
                _fail_at("version")
                version_path, version_src = os.path.join(vdir, "v%d.html" % m1), os.path.join(vdir, "v%d.src" % m1)
                if os.path.lexists(version_path):
                    raise FileExistsError(version_path)
                isolate.replace_file(version_path, data, mode=_page_mode(version_path))
                undo.append((os.unlink, version_path))
                if has_src:
                    os.rename(os.path.join(tmp, "kept"), version_src)
                    undo.append((os.rename, version_src, os.path.join(tmp, "kept")))
                _fail_at("artifact")
                was, mode = _held_bytes(art), _page_mode(art)
                isolate.replace_file(art, data, mode=mode)
                undo.append((_put_back, art, was, mode))
                _fail_at("ledger")
                ledger_path = _ledger_path(out_dir, slug)
                before = None
                if unread:
                    undo.append((os.rename, _set_aside(ledger_path), ledger_path))
                else:
                    before = _held_bytes(ledger_path)
                ledger["versions"].append({"v": m1, "date": date, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(),
                                           "source": has_src, "from": n, "cid": cid})
                _write_ledger(out_dir, slug, ledger)
                undo.append((_put_back, ledger_path, before))
                _fail_at("record")
                _record(os.path.dirname(out_dir), {"slug": slug, "v": m1, "from": n, "date": date, "source": has_src, "src_folder": os.path.isdir(live), "told": False}, wait_s)
            except BaseException as exc:
                broken = []
                for inverse in reversed(undo):
                    try:
                        inverse[0](*inverse[1:])
                    except Exception as err:  # broad on purpose: every inverse runs, and each that fails is named in the raise
                        broken.append(str(err))
                if broken:
                    raise OSError("restore of %s from v%d did not finish and could not undo: %s" % (slug, n, "; ".join(broken))) from exc
                raise
            with contextlib.suppress(OSError):  # a mark a failed unlink leaves is cleared by the next cut, which finds the bytes equal
                os.unlink(mark_path(out_dir, slug))
    finally:
        if tmp:
            shutil.rmtree(tmp, ignore_errors=True)
    return {"version": m1, "from": n, "source_restored": has_src, "repeat": False}


def _slug(slug):
    if not SLUG.fullmatch(slug):
        raise ValueError("not a slug: %r" % slug)
    return slug


def _warn(warnings):
    for w in warnings:
        print("WARN: %s" % w, file=sys.stderr)


def _cli_list(a):
    print(json.dumps(list_versions(a.out_dir, _slug(a.slug), a.before), indent=1))
    return 0


def _cli_cut(a):
    warnings = []
    r = cut(a.out_dir, _slug(a.slug), a.session, warnings)
    print(json.dumps(r if r is not None else {"cut": False}))
    _warn(warnings)
    return 0


def _cli_restore(a):
    if not re.fullmatch("[0-9]{1,9}", a.n):
        raise ValueError("N must be a positive integer")
    r = restore(a.out_dir, a.slug, int(a.n), a.cid, BUNDLE_WAIT_S)
    print(json.dumps(r) if a.json else "restored %s v%d from v%d; source %s" % (a.slug, r["version"], r["from"], "restored" if r["source_restored"] else "not restored"))
    return 0


def _cli_published(a):
    record, warnings = published(a.out_dir, _slug(a.slug))
    print(json.dumps(record))
    _warn(warnings)
    return 0


def _cli_record_publish(a):
    _warn(record_publish(a.out_dir, _slug(a.slug), a.sha256, a.branch))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(prog="versions.py")
    sub = ap.add_subparsers(dest="verb")
    sub.required = True
    p = sub.add_parser("cut")
    p.add_argument("out_dir")
    p.add_argument("slug")
    p.add_argument("--session")
    p.set_defaults(run=_cli_cut)
    p = sub.add_parser("list")
    p.add_argument("out_dir")
    p.add_argument("slug")
    p.add_argument("--before", type=int)
    p.set_defaults(run=_cli_list)
    p = sub.add_parser("restore")
    p.add_argument("out_dir")
    p.add_argument("slug")
    p.add_argument("n")
    p.add_argument("--cid")
    p.add_argument("--json", action="store_true")
    p.set_defaults(run=_cli_restore)
    p = sub.add_parser("published")
    p.add_argument("out_dir")
    p.add_argument("slug")
    p.set_defaults(run=_cli_published)
    p = sub.add_parser("record-publish")
    p.add_argument("out_dir")
    p.add_argument("slug")
    p.add_argument("sha256")
    p.add_argument("branch")
    p.set_defaults(run=_cli_record_publish)
    a = ap.parse_args(argv)
    try:
        return a.run(a)
    except (Busy, ValueError, OSError) as exc:
        print("versions.py %s: %s" % (a.verb, exc), file=sys.stderr)
        return 4 if isinstance(exc, Busy) else 2 if isinstance(exc, ValueError) else 1


if __name__ == "__main__":
    sys.exit(main())
