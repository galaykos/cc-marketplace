#!/bin/bash
# auto-bundle.sh — PostToolUse on Write|Edit|MultiEdit: a file written under <project root>/.cc-artifacts/design-kit/artifacts/.src/<folder>/ rebuilds in this process every slug whose ledger source lies in that folder, each from that source (one no longer there: slugify(<folder>) from its entry page when no other slug's ledger holds that page, else its line; any other slug skipped), else slugify(<folder>) from its entry page unless that slug's ledger holds another source (artifact-bundle.py --live: no version, the slug marked changed for the end-of-turn cut) and keeps one workshop entry per slug; a failed, busy or overdue bundle, or a slug held by another source, keeps the artifact and gets its own line in one additionalContext. Never starts the server; compiles a script entry with the project's own esbuild and renders a page's Mermaid fences as dk bundle does, passing the seconds left (--deadline-s), so it starts a browser only for a page with a fence and a render the deadline would cut leaves the fences as code with one line (escaped as dk bundle's); a give-up, at the deadline or on SIGTERM, SIGHUP or SIGINT, kills each tool it started and gives each slug not rebuilt its line; exits 0. Off: CC_DESIGN_KIT_AUTO_BUNDLE=off (unset: /config option cc_design_kit_auto_bundle).
# Misses: Bash and other interpreter writes, a relative file_path, a DESIGN_KIT_DIR elsewhere, a session cwd inside a nested git repo or submodule (the root comes from the payload's cwd, so the project's .src/ is not seen), a .src/<folder> that is a symlink out of .src/, a stray <subdir>/.cc-artifacts/design-kit/; a bundle past the 28 s deadline gives up with its line, and one the host kills at 30 s says nothing; a tool run with no Bash prompt from the project's node_modules/.bin (the threat model's residual); a tool the host's SIGKILL at 30 s leaves.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/hooks/auto-bundle.sh

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares. A <cwd> that is a link into
# a work tree: the parent of <cwd> that is git's toplevel, as <cwd> spells it, else (a link from outside it) its real path.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up top d pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    if top=$(CDPATH= cd -- "$1/$up" 2>/dev/null && pwd); then
      # The shell's .. leaves a link by the link's own path, git's by the directory it names.
      if ! [ "$top" -ef "$1/$up" ]; then
        d="$1"
        while [[ "$d" == ?*/* ]]; do
          d="${d%/*}"
          [ "$d" -ef "$1/$up" ] && { printf '%s\n' "$d"; return 0; }
        done
        top=$(CDPATH= cd -P -- "$1/$up" 2>/dev/null && pwd -P) || top="$1"
      fi
      printf '%s\n' "$top"; return 0
    fi
  fi
  if [ -n "$pd" ] && [ -d "$pd" ]; then
    case "$1/" in "$pd"/*) printf '%s\n' "$pd"; return 0 ;; esac
  fi
  printf '%s\n' "$1"
}

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
# With <default> on (an on/off switch) false, 0, no or off in any case, spaces around it dropped, prints off; any other <default> (a level, a number) changes nothing.
# The host exports only SAVED options, so <default> must equal the manifest's default.
# Misses: a malformed name, which yields <default>; a variable passed instead of a literal name; a value outside the vocabulary.
cc_option() {
  local v="" opt
  case "${1:-}" in '' | [0-9]* | *[!A-Za-z0-9_]*) printf '%s\n' "${2:-}"; return 0 ;; esac
  v="${!1:-}"
  if [ -z "$v" ] && [ -n "${3:-}" ] && [ -f "$3" ] && [ -r "$3" ]; then
    read -r v _ 2>/dev/null < "$3" || :
  fi
  if [ -z "$v" ]; then
    opt="CLAUDE_PLUGIN_OPTION_$1"; v="${!opt:-}"
    case "$v" in true) v=on ;; false) v=off ;; esac
  fi
  [ -n "$v" ] || v="${2:-}"
  if [ "${2:-}" = on ]; then
    opt="${v#"${v%%[![:space:]]*}"}"; opt="${opt%"${opt##*[![:space:]]}"}"
    case "$opt" in [Ff][Aa][Ll][Ss][Ee] | 0 | [Nn][Oo] | [Oo][Ff][Ff]) v=off ;; esac
  fi
  printf '%s\n' "$v"
  return 0
}

# context-key-ok: the session id is data here: the changed-slug mark names the session whose Stop cuts it, and a subagent's edits share it on purpose.
# No set -e: an unset variable or a failing probe must not fail the tool call.
prog=$(cat <<'PY'
import contextlib, importlib.util, io, json, os, shlex, signal, sys, time

root, here, cwd = sys.argv[1:4]
try:
    payload = json.loads(sys.stdin.buffer.read().decode("utf-8"))
except ValueError:
    sys.exit(0)
if not isinstance(payload, dict) or payload.get("tool_name") not in ("Write", "Edit", "MultiEdit"):
    sys.exit(0)
given = payload.get("tool_input")
path = given.get("file_path") if isinstance(given, dict) else None
if not isinstance(path, str) or not path:
    sys.exit(0)
sid = payload.get("session_id")
sid = sid if isinstance(sid, str) and sid else None

dk = os.path.join(root, ".cc-artifacts", "design-kit")
out = os.path.join(dk, "artifacts")
src_root = os.path.realpath(os.path.join(out, ".src"))
parts = os.path.relpath(os.path.realpath(os.path.join(cwd, path)), src_root).split(os.sep)
if parts[0] in ("..", ".") or len(parts) < 2:
    sys.exit(0)
folder = os.path.join(src_root, parts[0])


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def inside(source):
    try:
        return isinstance(source, str) and os.path.realpath(source).startswith(os.path.realpath(folder) + os.sep)
    except ValueError:
        return False


dkbundle = load("dkbundle", os.path.join(here, "scripts", "artifact-bundle.py"))
own = dkbundle.slugify(parts[0])
recorded = dkbundle.versions.ledger_sources(out)
targets = []
for slug, source in recorded.items():
    if not inside(source):
        continue
    if os.path.isfile(source):
        targets.append((slug, source))
    elif slug == own:  # a gone source: only the folder's own slug follows the folder's entry, and only to a page no other slug holds
        entry = dkbundle.entry_file(folder)
        held = entry and os.path.realpath(entry) in {os.path.realpath(s) for k, s in recorded.items() if k != own}
        targets.append((own, source if held else folder))


def say(failed, kept=()):
    lines = ["design-kit: %s did not rebuild: %s" % (slug, " ".join(err.split())[:300]) for slug, err in failed]
    lines += ["design-kit: %s rebuilt; diagram: %s" % (slug, " ".join(line.split())[:300]) for slug, line in kept]
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "\n".join(lines)}}))


if not targets:
    slug = own
    source = recorded.get(slug)
    if source is not None:
        say([(slug, 'slug "%s" already holds versions of %s; bundle this folder with dk.sh bundle %s --name <another slug>' % (slug, source, shlex.quote(folder)))])
        sys.exit(0)
    targets = [(slug, folder)]


class GaveUp(BaseException):
    """A BaseException, so no except OSError inside the bundler swallows it."""


try:
    deadline = int(os.environ.get("DESIGN_KIT_HOOK_DEADLINE") or 28)
except ValueError:
    deadline = 28
deadline = min(deadline, 28) if deadline > 0 else 28


def give_up(signum, frame):
    raise GaveUp("gave up after %d s" % deadline if signum == signal.SIGALRM else "stopped by " + signal.Signals(signum).name)


started = time.monotonic()
for s in (signal.SIGALRM, signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
    signal.signal(s, give_up)
signal.alarm(deadline)
done, failed = [], []
try:
    for slug, given in targets:
        err, said, errs = None, io.StringIO(), io.StringIO()
        left = int(max(0.0, deadline - (time.monotonic() - started)) * 10) / 10  # rounded down: --deadline-s never exceeds what is left
        try:
            with contextlib.redirect_stdout(said), contextlib.redirect_stderr(errs):
                dkbundle.main([given, "--name", slug, "--out-dir", out, "--live", "--json", "--deadline-s", "%.1f" % left] + (["--session", sid] if sid else []))
        except SystemExit as exc:
            if exc.code not in (0, None):
                lines = [ln for ln in errs.getvalue().splitlines() if ln.strip()]
                err = next((ln.strip() for ln in lines if "[ERROR]" in ln), lines[-1] if lines else str(exc.code))
                err = err[len("artifact-bundle: "):] if err.startswith("artifact-bundle: ") else err
        except Exception as exc:
            err = str(exc) or type(exc).__name__
        if err is None:
            done.append((slug, json.loads(said.getvalue())))
        elif not err.startswith("no entry file in "):
            failed.append((slug, err))
except GaveUp as exc:
    finished = {slug for slug, _ in done + failed}
    failed += [(slug, str(exc)) for slug, _ in targets if slug not in finished]
finally:
    signal.alarm(0)
kept = []
for slug, r in done:
    late = [g["line"] for g in r.get("diagrams", []) if not g.get("rendered") and g.get("line")]
    if late:
        kept.append((slug, late[0]))
if kept:
    escape = load("dkserve", os.path.join(here, "scripts", "serve.py")).escape
    kept = [(slug, escape(line)) for slug, line in kept]
if failed or kept:
    say(failed, kept)
if not done:
    sys.exit(0)
at = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
entries = [{"slug": slug, "version": r["version"], "changed": r["changed"], "at": at, "file": r["out"]} for slug, r in done]
rebuilt = {slug for slug, _ in done}
try:
    with load("dkserve", os.path.join(here, "scripts", "serve.py")).workshop(dk) as ws:
        kept = ws.get("artifacts") if isinstance(ws.get("artifacts"), list) else []
        ws["artifacts"] = [a for a in kept if not (isinstance(a, dict) and a.get("slug") in rebuilt)] + entries
except OSError:
    pass
PY
)
[ "$(cc_option CC_DESIGN_KIT_AUTO_BUNDLE on)" = "off" ] && exit 0
command -v python3 >/dev/null 2>&1 || exit 0
input="$(cat 2>/dev/null || true)"
case "$input" in *'/.cc-artifacts/design-kit/artifacts/.src/'*) ;; *) exit 0 ;; esac
here="$(cd "$(dirname "$0")/.." && pwd)" || exit 0
cwd=""; if command -v jq >/dev/null 2>&1; then cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null || true)"; fi; [ -n "$cwd" ] || cwd="$PWD"
root=$(cc_state_root "$cwd") || exit 0
printf '%s' "$input" | python3 -I -c "$prog" "$root" "$here" "$cwd" 2>/dev/null
exit 0
