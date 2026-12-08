#!/usr/bin/env bash
# review-skip.sh — record a card whose reviewer pass did not run.
# Misses: whether the reason is true (model-authored); whether a card is a leaf (--exempt leaf is unchecked); for no-reviewer-installed, a card owing no UI review exempted while only ui-ux is missing, and a check with no CLI, jq or JSON list (recorded with a note). Buys the reason on stderr at the skip, into the transcript.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/review-skip.sh (marketplace repository)

# Usage:
#   review-skip.sh --card <id> --reason "<why>" [--record-dir <dir>]
#   review-skip.sh --card <id> --exempt <leaf|no-reviewer-installed> [--record-dir <dir>]
#
# TWO KINDS, DELIBERATELY NAMED DIFFERENTLY:
#   --reason  a DISCRETIONARY skip — a judgment call made mid-run (context pressure,
#             time, "it looked trivial"). Writes rv-skip-<card>.json. The PreToolUse
#             consent hook asks the user before this record exists, and the completion
#             gate refuses a clean stop whose final report does not disclose it.
#   --exempt  a DESIGN carve-out — a parallel-group/track leaf gets no reviewer pass by
#             the routing rules, and a reviewer plugin that is not installed cannot run.
#             Writes rv-exempt-<card>.json. Routine, never prompts, still counted.
#             no-reviewer-installed is refused (exit 4) while `claude plugin list --json`
#             shows every reviewer the gate asks for enabled here: code-review, plus
#             ui-ux for a card (not for a range- or milestone- id).
#
# Default --record-dir is <repo-root>/.cc-artifacts/task-runner/rv, where the observer hook and
# the completion gate look.
set -euo pipefail

PROG=review-skip
usage() { printf '%s: usage error: %s\n' "$PROG" "$1" >&2; exit 3; }
# Plugins before 2026-11-14 kept run state in .claude/task-runner/: copied once while the new dir is absent, never iso/ (git worktrees), the old dir left as it was.
tr_state_dir() {
  local new="$1/.cc-artifacts/task-runner" old="$1/.claude/task-runner" tmp="$1/.cc-artifacts/.task-runner.$$" e
  if [ ! -d "$new" ] && [ -d "$old" ] && mkdir -p "$tmp" 2>/dev/null; then
    for e in "$old"/* "$old"/.[!.]*; do
      [ -e "$e" ] && [ "${e##*/}" != iso ] || continue
      cp -Rp "$e" "$tmp/" 2>/dev/null || :
    done
    [ -d "$new" ] || mv "$tmp" "$new" 2>/dev/null || :
    rm -rf "$tmp"
  fi
  printf '%s\n' "$new"
}

CARD=""; REASON=""; EXEMPT="";
# The repo root, not the cwd: a record written under a subdirectory is one the completion gate never finds.
ROOT_DIR=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --card) [ $# -ge 2 ] || usage "--card needs an argument"; CARD="$2"; shift 2 ;;
    --reason) [ $# -ge 2 ] || usage "--reason needs an argument"; REASON="$2"; shift 2 ;;
    --exempt) [ $# -ge 2 ] || usage "--exempt needs an argument"; EXEMPT="$2"; shift 2 ;;
    --record-dir) [ $# -ge 2 ] || usage "--record-dir needs an argument"; DIR="$2"; shift 2 ;;
    -h | --help) grep -E '^#' "$0" | sed 's/^#!.*//; s/^# \{0,1\}//'; exit 0 ;;
    *) usage "unknown argument: $1" ;;
  esac
done

[ -n "$CARD" ] || usage "need --card <id>"
case "$CARD" in *[!a-zA-Z0-9._-]*) usage "--card carries path characters: $CARD" ;; esac
[ -n "$REASON" ] || [ -n "$EXEMPT" ] || usage "need --reason \"<why>\" or --exempt <kind>"
[ -z "$REASON" ] || [ -z "$EXEMPT" ] || usage "--reason and --exempt are mutually exclusive"

case "$EXEMPT" in
  "" | leaf | no-reviewer-installed) ;;
  *) usage "--exempt takes leaf or no-reviewer-installed, got: $EXEMPT" ;;
esac

# enabled <plugin> <list>: the CLI lists an enabled install of <plugin> for this project or at user scope (as register-run.sh reads it).
enabled() {
  printf '%s' "$2" | jq -e --arg p "$1@" --arg a "$ROOT_DIR" --arg b "$ROOT_P" --arg c "$PWD" --arg d "$PWD_P" '
    any(.[]; type == "object" and .enabled == true and ((.id // "") | startswith($p))
        and (.scope == "user" or (.projectPath as $pp | any($a, $b, $c, $d; . == $pp))))' >/dev/null 2>&1
}
if [ "$EXEMPT" = no-reviewer-installed ]; then
  case "$CARD" in range-* | milestone-*) need="code-review" ;; *) need="code-review ui-ux" ;; esac
  ROOT_P=$(cd "$ROOT_DIR" 2>/dev/null && pwd -P) || ROOT_P=$ROOT_DIR
  PWD_P=$(pwd -P 2>/dev/null) || PWD_P=$PWD
  unchecked="" list=""
  if ! command -v claude >/dev/null 2>&1; then unchecked="no claude CLI in PATH"
  elif ! command -v jq >/dev/null 2>&1; then unchecked="no jq"
  else
    tmo=""; command -v timeout >/dev/null 2>&1 && tmo="timeout 60"
    list=$($tmo claude plugin list --json 2>/dev/null </dev/null) || list=""
    printf '%s' "$list" | jq -e 'type == "array"' >/dev/null 2>&1 ||
      unchecked="\`claude plugin list --json\` gave no JSON list (a CLI without --json?)"
  fi
  if [ -n "$unchecked" ]; then
    printf '%s: could not check that no reviewer is installed (%s); recorded unchecked.\n' "$PROG" "$unchecked" >&2
  else
    missing=""
    for p in $need; do enabled "$p" "$list" || missing="$missing $p"; done
    if [ -z "$missing" ]; then
      printf '%s: --exempt no-reviewer-installed refused for card %s: claude plugin list --json shows %s enabled here.\n' "$PROG" "$CARD" "$(printf '%s' "$need" | sed 's/ / and /')" >&2
      printf '%s: dispatch the review, or record a skip the report must name: --card %s --reason "<why>".\n' "$PROG" "$CARD" >&2
      exit 4
    fi
  fi
fi

[ -n "$DIR" ] || DIR="$(tr_state_dir "$ROOT_DIR")/rv"
mkdir -p "$DIR" 2>/dev/null || { printf '%s: cannot create %s\n' "$PROG" "$DIR" >&2; exit 5; }
# Only the default state root ignores itself (as hooks/scope.sh does), never a --record-dir override.
case "${DIR%/*}" in */.cc-artifacts/task-runner) [ -e "${DIR%/*}/.gitignore" ] || printf '*\n' > "${DIR%/*}/.gitignore" 2>/dev/null ;; esac

# Control characters stripped too: a newline in --reason made the record invalid JSON.
esc() { printf '%s' "$1" | tr -d '\000-\037' | sed 's/\\/\\\\/g; s/"/\\"/g'; }

if [ -n "$EXEMPT" ]; then
  printf '{"card":"%s","exempt":"%s"}\n' "$CARD" "$EXEMPT" > "$DIR/rv-exempt-$CARD.json"
  printf '%s: card %s exempt from the reviewer pass (%s) — recorded.\n' "$PROG" "$CARD" "$EXEMPT" >&2
  echo "exempt-recorded"
  exit 0
fi

printf '{"card":"%s","skipped":true,"reason":"%s"}\n' "$CARD" "$(esc "$REASON")" > "$DIR/rv-skip-$CARD.json"
# Loud on purpose: this line is the mid-run disclosure.
printf '%s: REVIEWER PASS SKIPPED for card %s — %s\n' "$PROG" "$CARD" "$REASON" >&2
printf '%s: name it in the completion report on its own line, Skipped: %s — <why>; the gate checks.\n' "$PROG" "$CARD" >&2
echo "skip-recorded"
