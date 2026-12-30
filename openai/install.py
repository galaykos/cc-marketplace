#!/usr/bin/env python3
"""Manage CC Marketplace plugins. Never grant project or hook trust."""
import argparse
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import tempfile
import threading
import time

# This file also ships alone in the extracted marketplace, without the builder.
HERE = Path(__file__).resolve().parent
INDEX = ".agents/plugins/marketplace.json"
DEFAULT = HERE.parent / "dist/openai" if (HERE / "build.py").is_file() else HERE
MARKETPLACE = "cc-openai"
GITHUB = {
    "source_type": "git",
    "source": "https://github.com/galaykos/cc-marketplace.git",
    "ref": "codex/cc-openai",
}

# Old plugin name → successor, None without one. Same as renames in .claude-plugin/marketplace.json.
MOVED = {
    "api-design": "ccm-code",
    "approaches": "ccm-work",
    "ask-ledger": "ccm-guard",
    "brain": "ccm-work",
    "candor": "ccm-guard",
    "code-architecture": "ccm-work",
    "code-review": "ccm-code",
    "command-guard": None,
    "craft-layer": "ccm-design",
    "database": "ccm-code",
    "debugging": "ccm-work",
    "design-kit": "ccm-design",
    "devops": "ccm-code",
    "git-workflow": "ccm-work",
    "hindsight": "ccm-work",
    "laravel": "ccm-code",
    "overseer": "ccm-work",
    "resilience": "ccm-code",
    "secret-scanning": "ccm-guard",
    "security": "ccm-code",
    "stack-scan": "ccm-code",
    "task-runner": "ccm-work",
    "taskmaster": "ccm-work",
    "testing": "ccm-work",
    "ui-libraries": "ccm-design",
    "ui-ux": "ccm-design",
    "ultra-deep-research": "ccm-work",
    "web-dev": "ccm-code",
}


def plugin_id(name):
    return f"{name}@{MARKETPLACE}"


def is_on(entry):
    """Codex runs an entry without the enabled key."""
    return isinstance(entry, dict) and entry.get("enabled", True) is True


def successors(plugins, catalog):
    """Group the old entries by new name, None last. Each group maps an old name to its on/off state."""
    groups = {}
    for new in (*catalog, None):
        for name in sorted(MOVED):
            entry = plugins.get(plugin_id(name))
            if entry is not None and MOVED[name] == new and name not in catalog:
                groups.setdefault(new, {})[name] = is_on(entry)
    return groups


def user_config():
    """Read the profile's settings. Codex stops listing a plugin that left the catalog, but still runs it."""
    try:
        import tomllib
    except ImportError:
        print("Old plugin names not checked: this needs Python 3.11+.")
        return {}
    config = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex") / "config.toml"
    return tomllib.loads(config.read_text(encoding="utf-8")) if config.exists() else {}


def in_effect(account, plugins):
    """Merge each project plugin table over the account's, key by key, as Codex does."""
    return {**account, **{key: {**account[key], **entry}
                          if isinstance(entry, dict) and isinstance(account.get(key), dict) else entry
                          for key, entry in plugins.items()}}


def say_beside(account, plugins, groups):
    """Name what still runs from the account in these groups. The project has no entry that switches it off."""
    beside = [name for new, old in successors(account, [new for new in groups if new]).items() if new in groups
              for name, on in old.items() if on and plugin_id(name) not in plugins]
    if beside:
        print(f"still running here from your account: {', '.join(beside)}. "
              "--update --scope user prints the commands that move your account.")


def source_commands(market):
    """Refresh a GitHub source, leave this build alone, switch any other: it is not sure to have ccm-*."""
    if market and {key: market.get(key) for key in GITHUB} == GITHUB:
        return [f"codex plugin marketplace upgrade {MARKETPLACE}"]
    if market and market.get("source_type") == "local" and Path(market.get("source", "")).resolve() == DEFAULT.resolve():
        return []
    # Codex refuses to add a second source under the same name, and to remove one that is not there.
    drop = [f"codex plugin marketplace remove {MARKETPLACE}"] if market else []
    return [*drop, f"codex plugin marketplace add {shlex.quote(str(DEFAULT))}"]


def user_install(args, names):
    # Running inside a trusted repo would include its enabled plugins in a user update.
    with tempfile.TemporaryDirectory() as cwd:
        account = user_config()
        moves = {new: old for new, old in successors(account.get("plugins", {}), names).items() if new or not args.plugins}
        if args.update:
            try:
                result = subprocess.check_output(
                    ["codex", "plugin", "list", "--marketplace", MARKETPLACE, "--json"], cwd=cwd)
            except subprocess.CalledProcessError:
                if not moves:
                    raise
                result = '{"installed": []}'  # the folder of the old build is gone, the list below switches it
            enabled = [row["name"] for row in json.loads(result)["installed"]
                       if row["enabled"] and row["installed"] and row["marketplaceName"] == MARKETPLACE]
            retired = sorted(set(enabled) - set(names) - {name for old in moves.values() for name in old})
            if retired:
                raise SystemExit("Enabled user plugins absent from the catalog. Review manually: "
                                 + ", ".join(map(plugin_id, retired)))
        if moves:
            print("Old plugins are installed. Nothing changed. Run these commands to move your account.")
            print("Move your projects before your account. "
                  "In a project that moves later, a plugin that ran there can end up off.")
            for command in source_commands(account.get("marketplaces", {}).get(MARKETPLACE)):
                print(command)
            for old in moves.values():
                for name in old:
                    print("codex plugin remove", plugin_id(name))
            for new in names:
                if not args.update or any(moves.get(new, {}).values()):
                    print("codex plugin add", plugin_id(new))
            return
        if args.update:
            names = enabled
        print("User selection:", ", ".join(names) or "none", flush=True)
        if args.dry_run or not names:
            return
        subprocess.run(["codex", "plugin", "marketplace", "add", DEFAULT], cwd=cwd, check=True)
        for name in names:
            subprocess.run(["codex", "plugin", "add", plugin_id(name)], cwd=cwd, check=True)


def matches_build(name, entry, directory):
    source = directory / "plugins" / name
    if len(entry.parents) < 3 or not (source / "plugin.json").is_file():
        return False
    cached = entry.parents[2]
    for file in source.rglob("*"):
        if file.is_file() and "__pycache__" not in file.relative_to(source).parts:
            copy = cached / file.relative_to(source)
            if not copy.is_file() or copy.read_bytes() != file.read_bytes():
                return False
    return True


def refresh_local(root, names, directory):
    """Ask Codex to materialize configured local packages, then query the skills it loaded."""
    with subprocess.Popen(["codex", "app-server"], cwd=root, stdin=subprocess.PIPE,
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True) as server:
        def send(method, params, number=None):
            message = dict(jsonrpc="2.0", method=method, params=params)
            if number is not None:
                message["id"] = number
            server.stdin.write(json.dumps(message) + "\n")
            server.stdin.flush()
            if number is None:
                return
            for line in server.stdout:
                reply = json.loads(line)
                if reply.get("id") == number:
                    if "error" in reply:
                        raise SystemExit(f"Codex {method}: {reply['error']}")
                    return reply["result"]
            raise SystemExit(f"Codex closed during {method}. Check your CLI version and project trust.")

        timer = threading.Timer(60, server.kill)
        timer.start()
        try:
            send("initialize", {"clientInfo": {"name": "cc-openai", "version": "1.0"},
                                "capabilities": {}}, 1)
            send("initialized", {})
            send("plugin/list", {"cwds": [str(root)], "marketplaceKinds": ["local"]}, 2)
            # Local package installation runs asynchronously on app-server startup.
            deadline = time.monotonic() + 6
            expected = {plugin_id(name) for name in names}
            request = 3
            while True:
                result = send("skills/list", {"cwds": [str(root)], "forceReload": True}, request)
                skills = {s["pluginId"]: Path(s["path"]) for s in result["data"][0]["skills"]
                          if s["enabled"] and s.get("pluginId") in expected}
                missing, stale = [], []
                for name in names:
                    entry = skills.get(plugin_id(name))
                    if entry is None:
                        missing.append(name)
                    elif not matches_build(name, entry, directory):
                        stale.append(name)
                if not (missing or stale) or time.monotonic() >= deadline:
                    return missing, stale
                request += 1
                time.sleep(0.2)
        finally:
            timer.cancel()
            server.terminate()


def enabled_local(plugins):
    return {key for key, value in plugins.items()
            if key.endswith("@" + MARKETPLACE) and key.count("@") == 1
            and isinstance(value, dict) and value.get("enabled") is True}


def edit_tables(text, settings, dropped, additions=()):
    """Drop plugin tables and append new ones. The result must parse back to exactly `settings`."""
    import tomllib

    # Edit the explicit plugin table form written by this installer. Verify the
    # entire parsed result before replacing the file, including unrelated tables.
    header = re.compile(r"""\[\s*plugins\s*\.\s*(["'])([^"']+)\1\s*\]\s*(?:#.*)?""")
    keep = []
    removing = False
    for line in text.splitlines(keepends=True):
        stripped = line.strip()
        if stripped.startswith("["):
            match = header.fullmatch(stripped)
            removing = match is not None and match[2] in dropped
        if not removing or stripped.startswith("#"):
            keep.append(line)
    updated = "".join(keep)
    if additions:
        updated += ("\n\n" if updated else "") + "\n\n".join(additions) + "\n"
    try:
        parsed = tomllib.loads(updated)
    except ValueError:
        parsed = None
    if parsed is None or {"plugins": {}, **parsed} != {"plugins": {}, **settings}:
        raise SystemExit("Unsupported project TOML layout. No changes made.")
    return updated


def uninstall_local(config, original, settings, dry_run, selected):
    """Remove project enablements, never the shared Codex cache or user profile."""
    plugins = settings.get("plugins", {})
    print(f"Local removal for {config.parent.parent}:", ", ".join(sorted(selected)) or "none")
    if not selected:
        return
    for key in selected:
        del plugins[key]
    updated = edit_tables(original, settings, selected)
    if dry_run:
        return
    write_config(config, original, updated)
    print(f"Removed local plugin entries: {len(selected)}. Open a fresh project chat.")


def fetch_github(work, dry_run):
    """Refresh just this Git snapshot via Codex before changing any project files."""
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0")
    if dry_run:
        home = Path(work) / "preview"
        home.mkdir()
        env["CODEX_HOME"] = str(home)
    fields = ", ".join(f"{k}={json.dumps(v)}" for k, v in GITHUB.items())
    override = f"marketplaces.{MARKETPLACE}={{{fields}}}"
    result = subprocess.run(
        ["codex", "-c", override, "plugin", "marketplace", "upgrade", MARKETPLACE, "--json"],
        cwd=work, env=env, text=True, capture_output=True, timeout=120)
    if result.returncode:
        raise SystemExit(f"GitHub refresh failed. Project unchanged.\n{result.stderr.strip() or result.stdout.strip()}")
    data = json.loads(result.stdout)
    if data.get("errors") or data.get("selectedMarketplaces") != [MARKETPLACE]:
        raise SystemExit(f"GitHub refresh failed. Project unchanged. {data.get('errors') or data}")
    # Codex returns no upgradedRoots for a successful no-op. Resolve the path
    # through the CLI in both cases, never via its private cache layout.
    listing = subprocess.check_output(
        ["codex", "-c", override, "plugin", "marketplace", "list", "--json"],
        cwd=work, env=env, text=True, timeout=30)
    roots = [row["root"] for row in json.loads(listing)["marketplaces"]
             if row["name"] == MARKETPLACE
             and row["marketplaceSource"] == {"sourceType": "git", "source": GITHUB["source"]}]
    if len(roots) != 1:
        raise SystemExit("Cannot verify the Git marketplace source. Project unchanged.")
    print(f"Checked {GITHUB['source']} at {GITHUB['ref']}.")
    return Path(roots[0])


def market_table(source):
    return f"[marketplaces.{MARKETPLACE}]\n" + "\n".join(
        f"{key} = {json.dumps(value, ensure_ascii=False)}" for key, value in source.items())


def write_config(config, original, updated):
    with tempfile.TemporaryDirectory(dir=config.parent) as temp:
        staged = Path(temp) / config.name
        staged.write_bytes(updated.encode("utf-8"))
        if config.exists():
            shutil.copymode(config, staged)
        current = config.read_bytes() if config.exists() else b""
        if config.is_symlink() or current != original.encode("utf-8"):
            raise SystemExit("Project config changed. Rerun the command.")
        staged.replace(config)


def local_install(args, parser):
    try:
        import tomllib
    except ImportError:
        raise SystemExit("Local scope needs Python 3.11+ for safe TOML parsing.")

    def git(*argv):
        return subprocess.check_output(["git", "-C", args.project or ".", *argv], text=True).rstrip("\n")

    root = Path(git("rev-parse", "--show-toplevel")).resolve()
    config = root / ".codex/config.toml"
    if config.parent.is_symlink() or config.is_symlink():
        raise SystemExit(f"Refusing to edit a linked config or directory: {config}")
    if git("ls-files", "--", ":(top).codex/config.toml"):
        raise SystemExit(f"{config} is tracked. Local scope requires an untracked project config.")
    original = config.read_bytes().decode("utf-8") if config.exists() else ""
    settings = tomllib.loads(original)
    plugins = settings.get("plugins", {})
    enabled = enabled_local(plugins)
    if args.uninstall:
        return uninstall_local(config, original, settings, args.dry_run, enabled)
    market = settings.get("marketplaces", {}).get(MARKETPLACE)
    source = GITHUB if args.github else {"source_type": "local", "source": str(DEFAULT)}
    legacy = {"source_type": "local", "source": str(Path.home() / ".local/share" / MARKETPLACE)}
    migrate = args.github and market == legacy
    if market is not None and market != source and not migrate:
        raise SystemExit(f"Another {MARKETPLACE} source is configured in {config}. Check its path first.")
    account = user_config().get("plugins", {})
    effective = in_effect(account, plugins)
    running = {key for key in plugins if key.endswith("@" + MARKETPLACE) and is_on(effective[key])}
    old_names = any(plugin_id(name) in plugins for name in MOVED)
    if args.update and not running and not old_names or args.remove_retired and not enabled:
        print(f"No enabled {MARKETPLACE} plugins in {root}.")
        if args.update:
            say_beside(account, plugins, [new for new in dict.fromkeys(MOVED.values())
                                          if new and plugin_id(new) in plugins])
        return

    # A preview uses a disposable Codex cache. A normal refresh returns the
    # client-managed snapshot, which remains available after this block.
    with tempfile.TemporaryDirectory() as work:
        directory = fetch_github(work, args.dry_run) if args.github else DEFAULT
        names = select_plugins(args, parser, directory)
    # A named install is a subset of the validated catalog. The other actions select all of it.
    catalog, named, written = names, bool(args.plugins), {}
    retired = set() if named else enabled - {plugin_id(name) for name in names}
    if args.remove_retired:
        return uninstall_local(config, original, settings, args.dry_run, retired)
    off = {new for new in catalog if plugin_id(new) in plugins and not is_on(effective[plugin_id(new)])}
    # A named plugin that is off here stays off, so its old ones stay too.
    moves = {new: old for new, old in successors(effective, catalog).items()
             if any(plugin_id(name) in plugins for name in old) and (not named or new and new not in off)}
    here = [name for old in moves.values() for name in old if plugin_id(name) in plugins]
    # Without its own entry, an old plugin the account still has would run in this project again.
    kept = [name for name in here if plugin_id(name) in account and not is_on(plugins[plugin_id(name)])]
    dropped = {plugin_id(name) for name in here if name not in kept}
    retired -= dropped
    if retired:
        raise SystemExit("Enabled entries missing from this catalog may still run: "
                         + ", ".join(sorted(retired))
                         + ". Project settings unchanged. Check the source and possible renames. "
                         "Preview targeted removal with --remove-retired --scope local --dry-run.")
    for new, old in moves.items():
        key = plugin_id(new)
        if new and key not in plugins:
            written[key] = named or any(old.values())
        elif new in off and any(old[n] for n in old if plugin_id(n) in plugins):
            written[key] = True
    if args.update:
        names = [n for n in names if plugin_id(n) in running | written.keys()]
    disabled = [n for n in names if not written.get(plugin_id(n), n not in off)]
    names = [n for n in names if n not in disabled]
    groups = [new for new in (*catalog, None) if new in (*names, *disabled, *moves) or not named and new in off]
    print(f"Local selection for {root}:", ", ".join(names) or "none", flush=True)
    if disabled:
        print("Keeping disabled:", ", ".join(disabled))
    if not names and not moves:
        return say_beside(account, plugins, groups)

    updated = original
    if migrate:
        print(f"Switch the previous local {MARKETPLACE} build to GitHub for this project.")
        old = market_table(legacy)
        normalized = original.replace("\r\n", "\n")
        if normalized.count(old) != 1:
            raise SystemExit("Custom marketplace settings. No project changes made.")
        newline = "\r\n" if "\r\n" in original else "\n"
        updated = normalized.replace(old, market_table(source)).replace("\n", newline)
        settings["marketplaces"][MARKETPLACE] = source
        if tomllib.loads(updated) != settings:
            raise SystemExit("Unsupported marketplace settings. No project changes made.")
    for name in names:
        if plugin_id(name) not in plugins:
            written[plugin_id(name)] = True
    additions = [market_table(source)] if market is None else []
    additions += [f'[plugins."{key}"]\nenabled = {json.dumps(on)}' for key, on in written.items()]
    settings.setdefault("marketplaces", {})[MARKETPLACE] = source
    settings["plugins"] = {key: value for key, value in plugins.items() if key not in dropped}
    for key, on in written.items():
        settings["plugins"][key] = {**plugins.get(key, {}), "enabled": on}
    updated = edit_tables(updated, settings, dropped | written.keys(), additions)
    for new, old in moves.items():
        gone = [name for name in old if plugin_id(name) in dropped]
        if new and (gone or plugin_id(new) in written):
            print(f"moved: {', '.join(name for name in old if plugin_id(name) in plugins)} → {new}")
        elif gone:
            print(f"removed: {', '.join(gone)}, it has no successor")
    if kept:
        print(f"kept off here: {', '.join(kept)}, still installed for your account. "
              "The next --update after your account has moved removes what was kept.")
    say_beside(account, settings["plugins"], groups)
    if updated != original:
        print(f"Save local settings to {config} and exclude it from Git if necessary.")
        if not args.dry_run:
            ignore = subprocess.run(["git", "check-ignore", "-q", ".codex/config.toml"], cwd=root)
            if ignore.returncode == 1:
                exclude = Path(git("rev-parse", "--path-format=absolute", "--git-path", "info/exclude"))
                if exclude.is_symlink():
                    raise SystemExit(f"Refusing to edit a linked exclude file: {exclude}")
                exclude.parent.mkdir(parents=True, exist_ok=True)
                with exclude.open("a", encoding="utf-8") as stream:
                    stream.write("\n/.codex/config.toml\n")
                subprocess.run(["git", "check-ignore", "-q", ".codex/config.toml"], cwd=root, check=True)
            else:
                ignore.check_returncode()
            config.parent.mkdir(exist_ok=True)
            write_config(config, original, updated)
    if args.dry_run or not names:
        return

    missing, stale = refresh_local(root, names, directory)
    if missing:
        print("Unavailable:", ", ".join(missing))
        print("Check project trust, policies and the local marketplace path, then rerun.")
    if stale:
        print("Cached files differ from this build:", ", ".join(stale))
        print("Use a release with a new package version for changed files, then rerun.")
    if missing or stale:
        raise SystemExit("Project settings saved. Codex could not verify every local package.")
    print(f"Verified local plugins: {len(names)}. Start a fresh session and review /hooks.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plugins", nargs="*", help="plugin names from the OpenAI catalog")
    parser.add_argument("--all", action="store_true", help="install the full catalog, including new plugins")
    parser.add_argument("--update", action="store_true", help="refresh the enabled selection in this scope")
    parser.add_argument("--uninstall", action="store_true", help="remove only enabled @cc-openai entries in local scope")
    parser.add_argument("--remove-retired", action="store_true",
                        help="remove only enabled local entries absent from the current cc-openai catalog")
    parser.add_argument("--scope", choices=("local", "user"), help="default user, or local with --project")
    parser.add_argument("--github", action="store_true", help="refresh from the cc-openai GitHub branch in local scope")
    parser.add_argument("--project", type=Path, help="target Git checkout for local scope (default current directory)")
    parser.add_argument("--dry-run", action="store_true", help="preview the selection without changing plugins")
    args = parser.parse_args()
    if sum((args.all, args.update, args.uninstall, args.remove_retired, bool(args.plugins))) != 1:
        parser.error("supply plugin names, --all, --update, --remove-retired or --uninstall")
    if args.scope == "user" and args.project:
        parser.error("--project is only valid with local scope")
    if (args.github or args.uninstall or args.remove_retired) and args.scope != "local" and not args.project:
        parser.error("--github, --uninstall and --remove-retired require --scope local or --project PATH")
    try:
        if args.scope == "local" or args.project:
            local_install(args, parser)
        else:
            user_install(args, select_plugins(args, parser, DEFAULT))
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        parser.exit(1, f"Install failed: {error}\n")


def select_plugins(args, parser, directory):
    path = directory / INDEX
    if not path.is_file():
        parser.error(f"missing marketplace at {path}" if args.github else "build with python3 openai/build.py or extract the complete Codex ZIP")
    try:
        manifest = json.loads(path.read_text(encoding="utf-8"))
        catalog = [entry["name"] for entry in manifest["plugins"]]
        if (manifest["name"] != MARKETPLACE or not catalog or len(set(catalog)) != len(catalog)
                or any(not re.fullmatch(r"[a-z][a-z0-9-]*", n) for n in catalog)):
            parser.error(f"invalid marketplace: {path}")
        for row in manifest["plugins"]:
            name = row["name"]
            if row["source"] != {"source": "local", "path": f"./plugins/{name}"}:
                parser.error(f"unexpected source for {name}")
            package = directory / "plugins" / name / "plugin.json"
            if json.loads(package.read_text(encoding="utf-8"))["name"] != name:
                parser.error(f"mismatched package for {name}")
    except (ValueError, TypeError, KeyError, OSError) as error:
        parser.error(f"cannot read {path}: {error}")
    names = list(dict.fromkeys(args.plugins)) or catalog
    if set(names) - set(catalog):
        parser.error("unknown plugin, choose from " + ", ".join(catalog))
    if not args.dry_run and not shutil.which("codex"):
        parser.error("install the Codex CLI first")
    return names


if __name__ == "__main__":
    main()
