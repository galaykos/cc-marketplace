#!/bin/bash
# version-cut.sh — Stop: for each artifacts/.versions/<slug>.changed mark this session's edits set, cuts one version from the live artifact through versions.py cut (bytes equal to the newest: none, the mark cleared); no mark: no python. Never blocks, exits 0; prints nothing but one systemMessage naming each cut that failed other than at a busy lock. Off: CC_DESIGN_KIT_AUTO_BUNDLE=off (unset: /config option cc_design_kit_auto_bundle).
# Misses: a mark another session set, or one that does not parse (left for the next dk bundle); a DESIGN_KIT_DIR elsewhere; a busy lock or the host's 30 s kill leaves the mark for the next turn's end; a subagent's own Stop (not hooked: its edits are cut at the parent's); a session cwd inside a nested git repo or submodule (the root comes from the payload's cwd, so the project's marks are not seen); a Stop another plugin's hook blocks has already cut, so the edits after it are cut at the next Stop (two versions in one user turn).
# Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/hooks/version-cut.sh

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

# No set -e: an unset variable or a failing probe must not touch the end of the turn.
prog=$(cat <<'PY'
import importlib.util, json, os, sys

root, here, marks = sys.argv[1], sys.argv[2], sys.argv[3:]
try:
    p = json.loads(sys.stdin.buffer.read().decode("utf-8"))
except ValueError:
    sys.exit(0)
sid = p.get("session_id") if isinstance(p, dict) else None
if not isinstance(sid, str) or not sid:
    sys.exit(0)
spec = importlib.util.spec_from_file_location("dkversions", os.path.join(here, "scripts", "versions.py"))
v = importlib.util.module_from_spec(spec)
spec.loader.exec_module(v)
out = os.path.join(root, ".cc-artifacts", "design-kit", "artifacts")
failed = []
for mark in marks:
    slug = os.path.basename(mark)[:-len(".changed")]
    if not v.SLUG.fullmatch(slug):
        continue
    try:
        v.cut(out, slug, sid, [])
    except v.Busy:
        continue
    except Exception as exc:  # broad on purpose: a cut that keeps failing (ENOSPC, EACCES) is said, never raised into the Stop
        failed.append("design-kit: could not cut a version of %s: %s" % (slug, " ".join((str(exc) or type(exc).__name__).split())[:300]))
if failed:
    print(json.dumps({"systemMessage": "\n".join(failed)}))
PY
)
[ "$(cc_option CC_DESIGN_KIT_AUTO_BUNDLE on)" = "off" ] && exit 0
input="$(cat 2>/dev/null || true)"
cwd=""; if command -v jq >/dev/null 2>&1; then cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null || true)"; fi; [ -n "$cwd" ] || cwd="$PWD"
root=$(cc_state_root "$cwd") || exit 0
set -- "$root/.cc-artifacts/design-kit/artifacts/.versions"/*.changed
[ -e "$1" ] || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
here="$(cd "$(dirname "$0")/.." && pwd)" || exit 0
printf '%s' "$input" | python3 -I -c "$prog" "$root" "$here" "$@" 2>/dev/null
exit 0
