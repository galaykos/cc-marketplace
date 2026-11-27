#!/bin/bash
# auto-bundle.sh — PostToolUse on Write|Edit|MultiEdit: a file written under <project root>/.cc-artifacts/design-kit/artifacts/.src/<folder>/ rebuilds that slug's artifact in this process (artifact-bundle.py --live: no version, the slug marked changed for the end-of-turn cut) and keeps one workshop entry per slug; a failed, busy or overdue bundle keeps the artifact and says so in one additionalContext line. Never starts the server or a browser; exits 0. Off: CC_DESIGN_KIT_AUTO_BUNDLE=off (unset: /config option cc_design_kit_auto_bundle).
# Misses: Bash and other interpreter writes, a relative file_path, a DESIGN_KIT_DIR elsewhere, a .src/<folder> that is a symlink out of .src/, a stray <subdir>/.cc-artifacts/design-kit/; a bundle past the 28 s deadline gives up with its line, and one the host kills at 30 s says nothing.
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/hooks/auto-bundle.sh

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    (CDPATH= cd -- "$1/$up" 2>/dev/null && pwd) && return 0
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
  printf '%s\n' "$v"
  return 0
}

# context-key-ok: the session id is data here: the changed-slug mark names the session whose Stop cuts it, and a subagent's edits share it on purpose.
# No set -e: an unset variable or a failing probe must not fail the tool call.
prog=$(cat <<'PY'
import contextlib, importlib.util, io, json, os, re, signal, sys, time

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


def ledger_slug():
    """The first slug, by name, whose ledger source lies inside folder; an unreadable ledger is skipped."""
    inside = os.path.realpath(folder) + os.sep
    try:
        names = sorted(os.listdir(out))
    except OSError:
        return None
    for name in names:
        m = re.fullmatch(r"([a-z0-9-]+)\.versions\.json", name)
        if not m:
            continue
        try:
            with open(os.path.join(out, name), "rb") as fh:
                ledger = json.loads(fh.read().decode("utf-8"))
            source = ledger.get("source") if isinstance(ledger, dict) else None
            if isinstance(source, str) and os.path.realpath(source).startswith(inside):
                return m.group(1)
        except (OSError, ValueError, RecursionError):
            continue
    return None


dkbundle = load("dkbundle", os.path.join(here, "scripts", "artifact-bundle.py"))
slug = ledger_slug() or dkbundle.slugify(parts[0])


class GaveUp(BaseException):
    """A BaseException, so no except OSError inside the bundler swallows it."""


try:
    deadline = int(os.environ.get("DESIGN_KIT_HOOK_DEADLINE") or 28)
except ValueError:
    deadline = 28
deadline = deadline if deadline > 0 else 28


def give_up(signum, frame):
    raise GaveUp("gave up after %d s" % deadline)


signal.signal(signal.SIGALRM, give_up)
signal.alarm(deadline)
err, said, errs = None, io.StringIO(), io.StringIO()
try:
    with contextlib.redirect_stdout(said), contextlib.redirect_stderr(errs):
        dkbundle.main([folder, "--name", slug, "--out-dir", out, "--live", "--json"] + (["--session", sid] if sid else []))
except SystemExit as exc:
    if exc.code not in (0, None):
        lines = [ln for ln in errs.getvalue().splitlines() if ln.strip()]
        err = lines[-1] if lines else str(exc.code)
        err = err[len("artifact-bundle: "):] if err.startswith("artifact-bundle: ") else err
except (GaveUp, Exception) as exc:
    err = str(exc) or type(exc).__name__
finally:
    signal.alarm(0)
if err is not None:
    if err.startswith("no entry file in "):
        sys.exit(0)
    line = "design-kit: %s did not rebuild: %s" % (slug, " ".join(err.split())[:300])
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": line}}))
    sys.exit(0)
result = json.loads(said.getvalue())
entry = {"slug": slug, "version": result["version"], "changed": result["changed"],
         "at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "file": result["out"]}
try:
    with load("dkserve", os.path.join(here, "scripts", "serve.py")).workshop(dk) as ws:
        kept = ws.get("artifacts") if isinstance(ws.get("artifacts"), list) else []
        ws["artifacts"] = [a for a in kept if not (isinstance(a, dict) and a.get("slug") == slug)] + [entry]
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
