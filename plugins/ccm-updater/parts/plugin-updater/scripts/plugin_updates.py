#!/usr/bin/env python3
# plugin_updates.py — `update`: run `claude plugin update` for each install behind its marketplace clone, one at a time, at local scope in the current folder (`--scope`: other scopes; `--all`: every folder; `--prune`: uninstall the ones whose marketplace removed the plugin); `hook`: at session start, start that run detached when due, report the last one.
# Misses: other project folders unless --all or --project names them, a remote-source plugin whose version lives only in its own plugin.json, releases the clones have not fetched when the refresh is skipped, updates of linked git worktree installs (skipped; `--prune` does uninstall there), and updates or uninstalls of an install recorded for a folder with no .git of its own inside another repository (skipped: the CLI acts on that repository from there). An id ending `@builtin` is skipped as a CLI built-in, never updated or pruned, so a marketplace named builtin, were the CLI to accept one, would be too.
# Why, limits, history: rationale/derivations/plugin-plugin-updater.md § plugins/plugin-updater/scripts/plugin_updates.py
import argparse
import contextlib
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time

PLUGIN = "ccm-updater"
SKILL = "/ccm-updater:update-plugins"
UPDATE_TIMEOUT = 300
LOCK_STALE = 6 * 3600
LOCK_GRACE = 60
GONE = "orphaned entry: folder no longer exists"
WORKTREE = "linked git worktree: run from here, the CLI updates the main checkout's install instead"
NESTED = "inside another git repository: run from here, the CLI updates that repository's install instead"
REMOVED = "removed from the marketplace"
BUILTIN = "built into the CLI: no marketplace to update from, nothing to uninstall"


def plugins_dir():
    base = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.join(os.path.expanduser("~"), ".claude")
    return os.path.join(base, "plugins")


def option(name, default):
    """Env var NAME, else the plugin option the host exports as CLAUDE_PLUGIN_OPTION_NAME, else default."""
    v = os.environ.get(name, "")
    if not v:
        v = os.environ.get("CLAUDE_PLUGIN_OPTION_" + name, "")
        v = {"true": "on", "false": "off"}.get(v.lower(), v)
    return v or default


def interval_hours():
    try:
        h = float(option("CC_PLUGIN_UPDATER_INTERVAL", "0"))
    except ValueError:
        return 0.0
    return h if h >= 0 else 0.0


def default_data_dir():
    """${CLAUDE_PLUGIN_DATA}, else the directory the host would give this install, else plugins/data/plugin-updater."""
    env = os.environ.get("CLAUDE_PLUGIN_DATA")
    if env:
        return env
    parts = os.path.realpath(__file__).split(os.sep)
    mkt = None
    for i in range(1, len(parts) - 2):
        if parts[i - 1] == "plugins" and parts[i] == "cache" and parts[i + 2] == PLUGIN:
            mkt = parts[i + 1]
        elif parts[i - 1] == "plugins" and parts[i] == "marketplaces":
            mkt = parts[i + 1]
    pid = f"{PLUGIN}@{mkt}" if mkt else PLUGIN
    return os.path.join(plugins_dir(), "data", re.sub(r"[^A-Za-z0-9_-]", "-", pid))


def of_project(data, folder):
    """Each project has its own lock, log and state, so two opened together both update and each hears its own result."""
    return os.path.join(data, "project-" + hashlib.sha256(folder.encode("utf-8", "surrogateescape")).hexdigest()[:16])


def read_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def read_state(data):
    try:
        st = read_json(os.path.join(data, "last-run.json"))
        return st if isinstance(st, dict) else {}
    except (OSError, ValueError):
        return {}


def keep_reported(data):
    """Copy the log of the run a startup line just reported to reported-run.log, its time kept: the next run truncates last-run.log."""
    log, kept = os.path.join(data, "last-run.log"), os.path.join(data, "reported-run.log")
    tmp = f"{kept}.{os.getpid()}.tmp"
    try:
        shutil.copy2(log, tmp)
        os.replace(tmp, kept)
    except OSError:
        with contextlib.suppress(OSError):
            os.unlink(tmp)


def write_state(data, st):
    os.makedirs(data, exist_ok=True)
    path = os.path.join(data, "last-run.json")
    tmp = f"{path}.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(st, f, indent=1)
    os.replace(tmp, path)


def lock_holder(lock):
    """Who holds the run lock, or None when it is absent or stale (dead pid past the grace, or older than LOCK_STALE)."""
    try:
        age = time.time() - os.stat(lock).st_mtime
    except OSError:
        return None
    if age > LOCK_STALE:
        return None
    if age < LOCK_GRACE:
        return f"a run started {int(age)} s ago"
    try:
        with open(os.path.join(lock, "pid"), encoding="utf-8") as f:
            pid = int(f.read().strip())
        os.kill(pid, 0)
    except PermissionError:
        pass
    except (OSError, ValueError):
        return None
    return f"pid {pid}, started {int(age // 60)} min ago"


def acquire_lock(data):
    """(lock path, None) when taken, (None, holder) when another run has it."""
    lock = os.path.join(data, "run.lock")
    os.makedirs(data, exist_ok=True)
    for _ in range(2):
        try:
            os.mkdir(lock)
        except FileExistsError:
            holder = lock_holder(lock)
            if holder:
                return None, holder
            shutil.rmtree(lock, ignore_errors=True)
            continue
        claim_lock(lock)
        return lock, None
    return None, "another run"


def claim_lock(lock):
    os.makedirs(lock, exist_ok=True)
    with open(os.path.join(lock, "pid"), "w", encoding="utf-8") as f:
        f.write(str(os.getpid()))


def inside(root, path):
    root, path = os.path.realpath(root), os.path.realpath(path)
    return path == root or path.startswith(root + os.sep)


def plugin_dir_in_clone(loc, manifest, source):
    """The plugin's directory inside the marketplace clone, or None for a remote source."""
    if not isinstance(source, str) or not source:
        return None
    if source.startswith("./"):
        rel = source
    elif "/" not in source:
        root = (manifest.get("metadata") or {}).get("pluginRoot")
        if not isinstance(root, str) or not root:
            return None
        rel = os.path.join(root, source)
    else:
        return None
    d = os.path.normpath(os.path.join(loc, rel))
    return d if inside(loc, d) else None


def marketplace_locations(pdir):
    locs = {}
    try:
        known = read_json(os.path.join(pdir, "known_marketplaces.json"))
    except (OSError, ValueError):
        known = {}
    if isinstance(known, dict):
        for name, info in known.items():
            loc = info.get("installLocation") if isinstance(info, dict) else None
            locs[name] = loc or os.path.join(pdir, "marketplaces", name)
    try:
        for name in os.listdir(os.path.join(pdir, "marketplaces")):
            locs.setdefault(name, os.path.join(pdir, "marketplaces", name))
    except OSError:
        pass
    return locs


def load_catalog(pdir):
    """latest: {id: version or None}; remote: ids whose plugin.json is not in the clone;
    renames: {marketplace: {name: new name or None}}; unreadable: {marketplace}."""
    latest, remote, renames, unreadable = {}, set(), {}, set()
    for mkt, loc in marketplace_locations(pdir).items():
        try:
            manifest = read_json(os.path.join(loc, ".claude-plugin", "marketplace.json"))
            if not isinstance(manifest, dict):
                raise ValueError("not an object")
        except (OSError, ValueError):
            unreadable.add(mkt)
            continue
        ren = manifest.get("renames")
        renames[mkt] = ren if isinstance(ren, dict) else {}
        for entry in manifest.get("plugins") or []:
            if not isinstance(entry, dict) or not isinstance(entry.get("name"), str):
                continue
            version = None
            d = plugin_dir_in_clone(loc, manifest, entry.get("source"))
            if d:  # the plugin's own manifest wins over the entry's version, as the host resolves it
                try:
                    pj = read_json(os.path.join(d, ".claude-plugin", "plugin.json"))
                    version = pj.get("version") if isinstance(pj, dict) else None
                except (OSError, ValueError):
                    version = None
            if not version:
                version = entry.get("version")
            pid = f"{entry['name']}@{mkt}"
            latest[pid] = version if isinstance(version, str) and version else None
            if not d:
                remote.add(pid)
    return {"latest": latest, "remote": remote, "renames": renames, "unreadable": unreadable}


def classify(inst, cat):
    """('current'|'outdated'|'moved'|'unresolved', detail). moved: the marketplace renamed or removed the plugin, so an update can only fail."""
    pid = inst.get("id", "")
    name, _, mkt = pid.partition("@")
    have = inst.get("version")
    if pid in cat["latest"]:
        want = cat["latest"][pid]
        if want is None:
            if pid in cat["remote"]:
                return "unresolved", "remote source, its version is not readable locally"
            return "unresolved", "no version declared (the host versions it by commit)"
        return ("current", want) if have == want else ("outdated", want)
    renames = cat["renames"]
    if mkt in renames and name in renames[mkt]:
        seen, to = {name}, renames[mkt][name]
        while to in renames[mkt] and to not in seen:
            seen.add(to)
            to = renames[mkt][to]
        if to is None:
            return "moved", REMOVED
        return "moved", f"renamed to {to}" + (", switched off here" if inst.get("enabled") is False else "; Claude Code moves it at a session start")
    if mkt in cat["unreadable"]:
        return "unresolved", "marketplace manifest unreadable"
    if mkt in renames:
        return "unresolved", "not in the marketplace manifest"
    return "unresolved", "no local clone of its marketplace"


def session_folder(base, paths):
    """The nearest folder at or above base that an install is recorded for; base itself when there is none."""
    base = os.path.realpath(base)
    known = {os.path.realpath(p) for p in paths if isinstance(p, str) and p}
    d = base
    while d not in known:
        if os.path.lexists(os.path.join(d, ".git")):  # a repository of its own: what lies above is another project
            return base
        parent = os.path.dirname(d)
        if parent == d:
            return base
        d = parent
    return d


def in_folder(inst, folder):
    """True for an install with no project folder (user, managed) or one recorded for folder."""
    pp = inst.get("projectPath")
    return not pp or os.path.realpath(pp) == folder


def installed_entries(pdir):
    """[(id, entry)] from installed_plugins.json; raises on an unreadable file."""
    installed = read_json(os.path.join(pdir, "installed_plugins.json"))
    plugins = installed.get("plugins") if isinstance(installed, dict) else None
    if not isinstance(plugins, dict):
        return []
    return [(pid, e) for pid, entries in plugins.items() if isinstance(entries, list)
            for e in entries if isinstance(e, dict)]


def local_here(inst, folder):
    return inst.get("scope") == "local" and in_folder(inst, folder)


def folder_of(inst):
    return os.path.expanduser("~") if inst.get("scope") == "user" else inst.get("projectPath")


def where(inst):
    return "~ (user)" if inst.get("scope") == "user" else f"{inst.get('projectPath')} ({inst.get('scope')})"


def worktree_gitdir(folder):
    """The git directory a linked worktree's .git file names (<repo>/.git/worktrees/<name>), or "" when folder is not one."""
    try:
        with open(os.path.join(folder, ".git"), encoding="utf-8") as f:
            head = f.read(4096)
    except OSError:
        return ""
    path = head.partition("gitdir:")[2].strip().replace("\\", "/") if head.startswith("gitdir:") else ""
    return os.path.normpath(os.path.join(folder, path)) if "/worktrees/" in path else ""


def is_linked_worktree(folder):
    return bool(worktree_gitdir(folder))


def in_another_repo(folder):
    """True for a folder with no .git entry of its own below one that has one: git resolves it to that repository."""
    d = os.path.realpath(folder)
    if os.path.lexists(os.path.join(d, ".git")):
        return False
    while os.path.dirname(d) != d:
        d = os.path.dirname(d)
        if os.path.lexists(os.path.join(d, ".git")):
            return True
    return False


def in_worktree_of(inst, folders):
    """True for an install recorded for a linked git worktree whose main checkout is one of folders."""
    gitdir = worktree_gitdir(inst["projectPath"]) if inst.get("projectPath") else ""
    common = os.path.dirname(os.path.dirname(gitdir)) if gitdir else ""
    return os.path.basename(common) == ".git" and os.path.realpath(os.path.dirname(common)) in folders


def is_builtin(inst):
    """The CLI lists its own plugins as <name>@builtin, and refuses to add a marketplace named builtin."""
    return inst.get("id", "").endswith("@builtin")


def why_not_updatable(inst):
    if is_builtin(inst):
        return BUILTIN
    scope = inst.get("scope")
    if scope not in ("user", "project", "local"):
        return f"{scope} scope is set by policy, not updated here"
    folder = folder_of(inst)
    if not folder or not os.path.isdir(folder):
        return GONE
    if scope != "user" and is_linked_worktree(folder):
        return WORKTREE
    if scope != "user" and in_another_repo(folder):
        return NESTED
    return None


def report_worth_saying(st):
    """The line for a finished run; a run that updated nothing and says what the last line said stays quiet."""
    line = report_line(st)
    return line if st.get("updated") or line != st.get("said") else None


def report_line(st):
    if not st.get("completed"):
        return f"ccm-updater: the background run did not finish (exit {st.get('rc')}); {SKILL} --last shows its log."
    parts = [f"{label} {st[key]}" for key, label in
             (("updated", "updated"), ("removed", "uninstalled"), ("needs_you", "need you"), ("failed", "failed"),
              ("orphaned", "orphaned"), ("worktree", "in worktrees"), ("nested", "in nested folders")) if st.get(key)]
    if not parts:
        return None
    restart = " Restart running sessions to load the updates." if st.get("updated") or st.get("removed") else ""
    at = f" in {st['folder']}" if st.get("folder") else ""
    return f"ccm-updater, background run{at}: {', '.join(parts)}. {SKILL} --last shows the log.{restart}"


def due(st, folder):
    """True when no completed run covered folder ("*" is every folder) within the interval."""
    done = st.get("done")
    done = done if isinstance(done, dict) else {}
    last = max([t for t in (done.get("*"), done.get(folder)) if isinstance(t, (int, float))], default=None)
    return last is None or time.time() - last >= interval_hours() * 3600


def spawn(data, lock, folder):
    script = os.path.join(os.path.dirname(os.path.realpath(__file__)), "update-all.sh")
    try:
        with open(os.path.join(data, "last-run.log"), "w", encoding="utf-8") as log:
            subprocess.Popen(["bash", script, "--background", "--owns-lock", "--data-dir", data, "--cwd", folder],
                             cwd=os.path.expanduser("~"), stdin=subprocess.DEVNULL, stdout=log,
                             stderr=subprocess.STDOUT, start_new_session=True, close_fds=True)
    except OSError:
        shutil.rmtree(lock, ignore_errors=True)


def hook():
    """SessionStart: report an unreported background run, then start a detached run when due; returns at once."""
    try:
        try:
            payload = json.load(sys.stdin)
        except (OSError, ValueError):
            payload = {}
        base = (payload.get("cwd") if isinstance(payload, dict) else None) or os.getcwd()
        try:
            entries = installed_entries(plugins_dir())
        except (OSError, ValueError):
            entries = None
        folder = session_folder(base, [e.get("projectPath") for _, e in entries or []])
        data = of_project(default_data_dir(), folder)
        msgs, lock = [], None
        st = read_state(data)
        if st.get("reported") is False:
            # Under the run lock, read again: another session's hook may have reported it, or a run may hold the log.
            lock, _ = acquire_lock(data)
            if lock:
                st = read_state(data)
                if st.get("reported") is False:
                    line = report_worth_saying(st)
                    st["reported"], st["said"] = True, report_line(st)
                    write_state(data, st)
                    keep_reported(data)
                    if line:
                        msgs.append(line)
        here = any(local_here(e, folder) and not why_not_updatable(e) for _, e in entries or [])
        if here and option("CC_PLUGIN_UPDATER_AUTO", "on").strip().lower() not in ("off", "false", "no", "0") and due(st, folder):
            lock = lock or acquire_lock(data)[0]
            if lock:
                spawn(data, lock, folder)
                lock = None
        if lock:
            shutil.rmtree(lock, ignore_errors=True)
        if msgs:
            print(json.dumps({"systemMessage": " ".join(msgs)}))
    except Exception:
        return


def claude_bin():
    found = shutil.which("claude")
    if found:
        return found
    exe = os.environ.get("CLAUDE_CODE_EXECPATH", "")
    return exe if exe and os.path.isfile(exe) and os.access(exe, os.X_OK) else None


def claude(args, cwd=None, timeout=UPDATE_TIMEOUT):
    return subprocess.run([claude_bin() or "claude", *args], cwd=cwd, stdin=subprocess.DEVNULL,
                          capture_output=True, text=True, timeout=timeout)


def last_json(text):
    for line in reversed((text or "").strip().splitlines()):
        line = line.strip()
        if line.startswith("{"):
            try:
                return json.loads(line)
            except ValueError:
                continue
    return None


def tail(text):
    lines = [l for l in (text or "").strip().splitlines() if l.strip()]
    return lines[-1][:300] if lines else ""


def parse_args(argv):
    ap = argparse.ArgumentParser(prog="update-all.sh", description="Update the Claude Code plugins installed at local scope for the current folder, one install at a time.")
    ap.add_argument("--dry-run", action="store_true", help="list what would be updated; run no `claude plugin update`")
    ap.add_argument("--no-refresh", action="store_true", help="skip `claude plugin marketplace update` and compare against the clones as they are")
    ap.add_argument("--scope", action="append", choices=["user", "project", "local"], help="this scope instead of local (repeatable)")
    ap.add_argument("--all", action="store_true", help="every project folder, not only the current one")
    ap.add_argument("--prune", action="store_true", help="uninstall an install whose marketplace removed its plugin (renames maps it to null) instead of trying to update it")
    ap.add_argument("--project", action="append", metavar="PATH", help="only installs whose project folder is PATH, in place of the current folder (repeatable)")
    ap.add_argument("--plugin", action="append", metavar="NAME", help="only this plugin, as name or name@marketplace (repeatable)")
    ap.add_argument("--last", action="store_true", help="print the last background run's log and exit")
    ap.add_argument("--data-dir", metavar="DIR", help="run state, lock and log (default: ${CLAUDE_PLUGIN_DATA})")
    ap.add_argument("--background", action="store_true", help=argparse.SUPPRESS)
    ap.add_argument("--owns-lock", action="store_true", help=argparse.SUPPRESS)
    ap.add_argument("--cwd", help=argparse.SUPPRESS)
    return ap.parse_args(argv)


def prunable(inst, a, cat):
    return a.prune and classify(inst, cat)[1] == REMOVED


def covered_by(inst, a, cat):
    """True when --scope and the folders the run covers include inst."""
    if a.scope and inst.get("scope") not in a.scope:
        return False
    if a.project:
        pp = inst.get("projectPath")
        matched = bool(pp) and os.path.realpath(pp) in a.project
    else:
        matched = a.all or in_folder(inst, a.folder)
    # /plugin's marketplace update counts a worktree's installs as the main checkout's, so a removed plugin there fails it.
    return matched or (prunable(inst, a, cat) and in_worktree_of(inst, a.project or {a.folder}))


def wanted(inst, a, cat):
    if not covered_by(inst, a, cat):
        return False
    if a.plugin:
        pid = inst.get("id", "")
        if pid not in a.plugin and pid.partition("@")[0] not in a.plugin:
            return False
    return True


def run_one(inst):
    """(bucket, line). bucket: updated | current | skipped | failed | needs_you."""
    pid, scope = inst["id"], inst["scope"]
    try:
        p = claude(["plugin", "update", pid, "--scope", scope, "--json"], cwd=folder_of(inst))
    except subprocess.TimeoutExpired:
        return "failed", f"timed out after {UPDATE_TIMEOUT}s"
    except OSError as e:
        return "failed", f"could not run claude: {e}"
    r = last_json(p.stdout)
    if not isinstance(r, dict):
        return "failed", f"exit {p.returncode}, no JSON result: {tail(p.stderr) or tail(p.stdout) or 'no output'}"
    if r.get("outcome") == "ok" and r.get("updateOutcome") == "updated":
        return "updated", f"{r.get('oldVersion')} → {r.get('newVersion')}"
    if r.get("outcome") == "ok" and r.get("updateOutcome") == "up_to_date":
        if r.get("oldVersion") and inst.get("version") and r["oldVersion"] != inst["version"]:
            return "skipped", (f"not updatable from its folder: the CLI checked another install of {pid} (it reports "
                               f"{r['oldVersion']}, this one records {inst['version']})")
        return "current", r.get("newVersion") or ""
    code = str(r.get("failureCode") or "")
    if r.get("shownCommand") or "confirm" in code or "command" in code:
        return "needs_you", r.get("message") or code or "marketplace-declared command changed"
    msg = r.get("message") or json.dumps(r)[:300]
    return "failed", f"{code}: {msg}" if code else msg


def run_remove(inst, keep_data):
    """(bucket, line). bucket: removed | failed. keep_data: another install of the plugin still uses its data directory."""
    pid, scope = inst["id"], inst["scope"]
    args = ["plugin", "uninstall", pid, "--scope", scope, "--json"] + (["--keep-data"] if keep_data else [])
    try:
        p = claude(args, cwd=folder_of(inst))
    except subprocess.TimeoutExpired:
        return "failed", f"uninstall timed out after {UPDATE_TIMEOUT}s"
    except OSError as e:
        return "failed", f"could not run claude: {e}"
    r = last_json(p.stdout)
    if p.returncode == 0 and (not isinstance(r, dict) or r.get("outcome", "ok") == "ok"):
        return "removed", f"{inst.get('version')}: uninstalled" + (" (data kept for its other installs)" if keep_data else "")
    msg = (r.get("message") or r.get("failureCode")) if isinstance(r, dict) else None
    return "failed", f"uninstall failed (exit {p.returncode}): {msg or tail(p.stderr) or tail(p.stdout) or 'no output'}"


def install_key(inst):
    return inst.get("id"), inst.get("scope"), inst.get("projectPath")


def list_installs():
    """The installs `claude plugin list --json` reports; raises when the CLI fails or prints anything else."""
    p = claude(["plugin", "list", "--json"], cwd=os.path.expanduser("~"), timeout=120)
    installs = json.loads(p.stdout)
    if not isinstance(installs, list):
        raise ValueError("not a list")
    return [i for i in installs if isinstance(i, dict) and i.get("id")]


def check_removed(results):
    """Move an install the CLI still lists after it reported the uninstall from removed to failed."""
    if not results["removed"]:
        return
    try:
        still = {install_key(i) for i in list_installs()}
    except (subprocess.TimeoutExpired, OSError, ValueError) as e:
        print(f"Uninstalls not verified: could not read `claude plugin list --json` again: {e}")
        return
    for item in [r for r in results["removed"] if install_key(r[0]) in still]:
        results["removed"].remove(item)
        results["failed"].append((item[0], "the CLI reported it uninstalled, but still lists this install"))


def show_last(data):
    """The log of the run the last startup line reported, and one line naming a newer run; before any report, the newest log."""
    log, kept = os.path.join(data, "last-run.log"), os.path.join(data, "reported-run.log")
    shown = kept if os.path.isfile(kept) else log
    if not os.path.isfile(shown):
        print(f"No background run recorded in {data}.")
        return 0
    def when(path):
        return time.strftime("%Y-%m-%d %H:%M", time.localtime(os.path.getmtime(path)))
    head = "Last reported background run" if shown == kept else "Last background run"
    print(f"{head}, log {shown} (last written {when(shown)}):\n")
    with open(shown, encoding="utf-8", errors="replace") as f:
        sys.stdout.write(f.read())
    if shown == kept and os.path.isfile(log) and os.path.getmtime(log) > os.path.getmtime(kept):
        print(f"\nA newer run, not reported yet, last wrote {log} at {when(log)}.")
    return 0


def update(argv):
    a = parse_args(argv)
    a.scope = a.scope or ["local"]
    data = a.data_dir or default_data_dir()
    if not a.owns_lock:  # the hook hands its run the project's own directory
        try:
            paths = [e.get("projectPath") for _, e in installed_entries(plugins_dir())]
        except (OSError, ValueError):
            paths = []
        data = of_project(data, session_folder(a.cwd or os.getcwd(), paths))
    if a.last:
        return show_last(data)
    if a.project:
        a.project = {os.path.realpath(os.path.expanduser(p)) for p in a.project}
    if a.dry_run:
        return plan_and_run(a)
    if a.owns_lock:
        lock = os.path.join(data, "run.lock")
        claim_lock(lock)
    else:
        lock, holder = acquire_lock(data)
        if not lock:
            print(f"update-all.sh: another update run is in progress ({holder}); its log: {os.path.join(data, 'last-run.log')}", file=sys.stderr)
            return 2
    rc, counts = 2, {}
    try:
        rc, counts = plan_and_run(a)
    finally:
        before = read_state(data)
        prev = before.get("done")
        done = dict(prev) if isinstance(prev, dict) else {}
        covered = counts.pop("covered", [])
        completed = rc in (0, 1) and not counts.get("interrupted")
        if completed:
            done.update(dict.fromkeys(covered, time.time()))
        st = dict(counts, said=before.get("said"), rc=rc, completed=completed, background=a.background, reported=not a.background,
                  finished_at=time.strftime("%Y-%m-%d %H:%M:%S %Z"), done=done)
        # The log is this process's stdout: flushed before the state says the run is there to report.
        with contextlib.suppress(OSError, ValueError):
            sys.stdout.flush()
            sys.stderr.flush()
        try:
            write_state(data, st)
        except OSError:
            pass
        shutil.rmtree(lock, ignore_errors=True)
    return rc


def plan_and_run(a):
    """Dry run: exit code. Real run: (exit code, counts)."""
    pdir = plugins_dir()
    if not claude_bin():
        print("update-all.sh: the claude CLI is not on PATH", file=sys.stderr)
        return 2 if a.dry_run else (2, {})

    if a.no_refresh:
        print("Marketplaces: not refreshed (--no-refresh); comparing against the local clones as they are.")
    else:
        try:
            p = claude(["plugin", "marketplace", "update"], cwd=os.path.expanduser("~"))
            if p.returncode == 0:
                print("Marketplaces: refreshed.")
            else:
                print(f"Marketplaces: refresh failed (exit {p.returncode}: {tail(p.stderr) or tail(p.stdout)}); comparing against the clones as they are.")
        except (subprocess.TimeoutExpired, OSError) as e:
            print(f"Marketplaces: refresh failed ({e}); comparing against the clones as they are.")

    try:
        installs = list_installs()
    except (subprocess.TimeoutExpired, OSError, ValueError) as e:
        print(f"update-all.sh: could not read `claude plugin list --json`: {e}", file=sys.stderr)
        return 2 if a.dry_run else (2, {})

    cat = load_catalog(pdir)
    left = {}
    for i in installs:
        left[i["id"]] = left.get(i["id"], 0) + 1
    a.folder = None
    if a.project:
        covered = sorted(a.project)
        print(f"Folders: {', '.join(covered)}.")
    elif a.all:
        covered = ["*"]
        print(f"Folders: every project folder, {' and '.join(a.scope)} scope.")
    else:
        a.folder = session_folder(a.cwd or os.getcwd(), [i.get("projectPath") for i in installs])
        covered = [a.folder]
        print(f"Folder: {a.folder}, {' and '.join(a.scope)} scope.")
    installs = [i for i in installs if wanted(i, a, cat)]
    installs.sort(key=lambda i: (i["id"], i.get("scope") != "user", i.get("projectPath") or ""))

    current, skipped, jobs, removals = [], [], [], []
    for inst in installs:
        state, detail = classify(inst, cat)
        if state == "current":
            current.append(inst)
            continue
        blocked = why_not_updatable(inst)
        if blocked in (None, WORKTREE) and prunable(inst, a, cat):
            removals.append(inst)
            continue
        if blocked:
            skipped.append((inst, blocked))
            continue
        if state == "moved":
            hint = f"; uninstall it: cd {folder_of(inst)} && claude plugin uninstall {inst['id']} --scope {inst['scope']}, or run again with --prune"
            skipped.append((inst, detail + hint if detail == REMOVED else detail))
            continue
        why = f"{inst.get('version')} → {detail}" if state == "outdated" else f"{inst.get('version')}: {detail}"
        jobs.append((inst, state, why))

    uninstall = f"{len(removals)} to uninstall, " if a.prune else ""
    matched = sum(1 for i in installs if covered_by(i, a, cat))
    print(f"Installs: {matched} matched; {len(current)} current, {len(jobs)} to update or check, {uninstall}{len(skipped)} skipped.")
    if a.dry_run:
        return dry_run_report(jobs, removals, skipped, len(current))

    results = {"updated": [], "current": [], "failed": [], "needs_you": [], "removed": []}
    steps = [(inst, state, why) for inst, state, why in jobs] + [(inst, "remove", REMOVED) for inst in removals]
    done, interrupted = 0, False
    try:
        for n, (inst, state, why) in enumerate(steps, 1):
            if state == "remove":
                bucket, line = run_remove(inst, left.get(inst["id"], 1) > 1)
                if bucket == "removed":
                    left[inst["id"]] -= 1
            else:
                bucket, line = run_one(inst)
            if bucket == "skipped":
                skipped.append((inst, line))
            else:
                results[bucket].append((inst, line))
            done = n
            print(f"[{n}/{len(steps)}] {bucket:<9} {inst['id']}  {where(inst)}  {line}", flush=True)
    except KeyboardInterrupt:
        interrupted = True
        print(f"\nInterrupted after {done} of {len(steps)}; the rest were not attempted.")
    check_removed(results)
    rc = final_report(results, len(current), skipped, a.prune)
    counts = {"updated": len(results["updated"]), "removed": len(results["removed"]), "failed": len(results["failed"]),
              "needs_you": len(results["needs_you"]), "interrupted": interrupted,
              "orphaned": sum(1 for _, w in skipped if w == GONE),
              "worktree": sum(1 for _, w in skipped if w == WORKTREE),
              "nested": sum(1 for _, w in skipped if w == NESTED),
              "folder": a.folder, "covered": covered}
    return rc, counts


def dry_run_report(jobs, removals, skipped, current):
    print("\nDry run: nothing was updated.")
    if jobs:
        print(f"\nWould run `claude plugin update` for {len(jobs)} install(s):")
        for inst, state, why in jobs:
            tag = "outdated " if state == "outdated" else "check    "
            print(f"  {tag} {inst['id']}  {where(inst)}  {why}")
    elif skipped and not removals:
        print(f"\nNothing to update: {current} current, {len(skipped)} skipped.")
    elif not removals:
        print("\nEvery matched install is current.")
    if removals:
        print(f"\nWould run `claude plugin uninstall` for {len(removals)} install(s) whose plugin left its marketplace:")
        for inst in removals:
            print(f"  remove    {inst['id']}  {where(inst)}  {inst.get('version')}: {REMOVED}")
    print_skipped(skipped)
    return 0


def print_skipped(skipped):
    if not skipped:
        return
    by_folder = {}
    other = []
    builtin = [inst["id"] for inst, why in skipped if why == BUILTIN]
    for inst, why in skipped:
        if why == BUILTIN:
            continue
        if why in (GONE, WORKTREE, NESTED):
            by_folder.setdefault((why, inst.get("projectPath")), []).append(inst["id"])
        else:
            other.append((inst, why))
    print(f"\nSkipped ({len(skipped)}):")
    for (why, folder), ids in sorted(by_folder.items(), key=lambda kv: (kv[0][0], str(kv[0][1]))):
        names = ": " + ", ".join(sorted(ids)) if len(ids) <= 4 else ""
        print(f"  {folder}  {why} ({len(ids)} install(s){names})")
    if builtin:
        print(f"  {BUILTIN} ({len(builtin)} install(s): {', '.join(sorted(set(builtin)))})")
    for inst, why in other:
        print(f"  {inst['id']}  {where(inst)}  {why}")


def final_report(results, already_current, skipped, prune=False):
    up, cur, failed, needs = results["updated"], results["current"], results["failed"], results["needs_you"]
    rm = results.get("removed", [])
    print("\nSummary")
    print(f"  updated          {len(up)}")
    if prune:
        print(f"  uninstalled      {len(rm)}")
    print(f"  already current  {already_current + len(cur)}")
    print(f"  skipped          {len(skipped)}")
    print(f"  failed           {len(failed)}")
    print(f"  need you         {len(needs)}")
    if up:
        print(f"\nUpdated ({len(up)}):")
        for inst, line in up:
            print(f"  {inst['id']}  {where(inst)}  {line}")
    if rm:
        print(f"\nUninstalled ({len(rm)}): their plugin left its marketplace.")
        for inst, line in rm:
            print(f"  {inst['id']}  {where(inst)}  {line}")
    print_skipped(skipped)
    if failed:
        print(f"\nFailed ({len(failed)}):")
        for inst, line in failed:
            print(f"  {inst['id']}  {where(inst)}  {line}")
    if needs:
        print(f"\nNeed you ({len(needs)}): the marketplace-declared command changed, and this script never accepts one.")
        for inst, line in needs:
            print(f"  {inst['id']}  {where(inst)}  {line}")
            print(f"    review and accept it yourself: cd {folder_of(inst)} && claude plugin update {inst['id']} --scope {inst['scope']}")
    if up or rm:
        print("\nRestart running Claude Code sessions (or run /reload-plugins in each) to load the changes.")
    else:
        print("\nNothing was updated; no restart needed.")
    return 1 if failed or needs else 0


def main(argv):
    if argv[:1] == ["hook"]:
        hook()
        return 0
    if argv[:1] == ["update"]:
        return update(argv[1:])
    print("usage: plugin_updates.py update [options] | hook", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
