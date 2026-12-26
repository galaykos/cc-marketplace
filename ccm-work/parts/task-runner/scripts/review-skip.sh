#!/usr/bin/env bash
# review-skip.sh — record a card whose reviewer pass did not run.
# Misses: whether the reason is true (model-authored); whether a card is a leaf (--exempt leaf is unchecked); for no-reviewer-installed, a UI card with no review diff, any reviewer but code-review and ui-ux, and a check with no CLI, jq or JSON list, or a CLI past REVIEW_SKIP_CLI_SECONDS (recorded with a note); on the perl or busybox timeout path, a CLI child that keeps stdout open past it. Buys the reason on stderr at the skip, into the transcript.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/review-skip.sh (marketplace repository)

# Usage:
#   review-skip.sh --card <id> --reason "<why>" [--record-dir <dir>]
#   review-skip.sh --card <id> --exempt <leaf|no-reviewer-installed> [--record-dir <dir>]
#
# TWO KINDS, DELIBERATELY NAMED DIFFERENTLY:
#   --reason  a skip the user agreed to: ask before the call (what it saves, what
#             stays unreviewed); this script cannot tell whether you did. Writes
#             rv-skip-<card>.json. A PreToolUse hook notes it to the user, and the
#             completion gate refuses a clean stop whose final report does not disclose it.
#   --exempt  a DESIGN carve-out — a parallel-group/track leaf gets no reviewer pass by
#             the routing rules, and a reviewer plugin that is not installed cannot run.
#             Writes rv-exempt-<card>.json. Routine, never prompts, still counted.
#             no-reviewer-installed is refused (exit 4) where `claude plugin list --json`
#             shows enabled here a reviewer the card still owes: code-review before any
#             review of it is recorded, ui-ux for a UI card (gate's diff read).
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

[ -n "$DIR" ] || DIR="$(tr_state_dir "$ROOT_DIR")/rv"
# enabled <plugin>: 0 when the CLI lists an enabled install of <plugin> for this project or at user scope (as register-run.sh reads
#   it) that this repo's .claude/settings{,.local}.json do not turn off; 1 when none; another status when jq cannot read the list.
enabled() {
  printf '%s' "$list" | jq -e --arg p "$1@" --arg a "$ROOT_DIR" --arg b "$ROOT_P" --arg c "$PWD" --arg d "$PWD_P" --argjson off "$off" '
    any(.[]; type == "object" and .enabled == true and ((.id // "") | startswith($p)) and ($off[.id] != false)
        and (.scope == "user" or (.projectPath as $pp | any($a, $b, $c, $d; . == $pp))))' >/dev/null 2>&1
}
# fresh <file>: it exists and is not older than this run's registration (a card id repeats across runs).
fresh() { [ -e "$1" ] && { [ ! -e "${DIR%/*}/active-run.json" ] || ! [ "${DIR%/*}/active-run.json" -nt "$1" ]; }; }
# An exemption counts as the card's review at the completion gate, so it is refused where it would waive one that can run:
#   code-review's (and the range review, which is /ccm-code:review) before any review of the card is recorded, and
#   ccm-design's on a card whose review diff names a UI file, read as ccm-guard's gate.sh reads it. A missing architecture or security
#   reviewer passes once those ran.
if [ "$EXEMPT" = no-reviewer-installed ]; then
  ROOT_P=$(cd "$ROOT_DIR" 2>/dev/null && pwd -P) || ROOT_P=$ROOT_DIR
  PWD_P=$(pwd -P 2>/dev/null) || PWD_P=$PWD
  unchecked="" list="" off="{}" owed=""
  secs=${REVIEW_SKIP_CLI_SECONDS:-60}
  if ! command -v claude >/dev/null 2>&1; then unchecked="no claude CLI in PATH"
  elif ! command -v jq >/dev/null 2>&1; then unchecked="no jq"
  else
    # macOS has no timeout(1): gtimeout, else perl's alarm, which survives the exec; without either a hung CLI hangs this script.
    if command -v timeout >/dev/null 2>&1; then tmo="timeout $secs"
    elif command -v gtimeout >/dev/null 2>&1; then tmo="gtimeout $secs"
    elif command -v perl >/dev/null 2>&1; then tmo="perl -e alarm(shift);exec(@ARGV) $secs"
    else tmo=""; fi
    list=$($tmo claude plugin list --json 2>/dev/null </dev/null) || list=""
    printf '%s' "$list" | jq -e 'type == "array"' >/dev/null 2>&1 ||
      unchecked="claude plugin list --json gave no JSON list in $secs s (a CLI without --json, or one that failed or hung)"
    # Only the settings files that exist are read: under pipefail one missing file fails a cat of both.
    off=$(for f in settings.json settings.local.json; do [ ! -r "$ROOT_DIR/.claude/$f" ] || cat "$ROOT_DIR/.claude/$f"; done |
      jq -cs 'reduce (.[] | objects | .enabledPlugins | objects) as $e ({}; . * $e)' 2>/dev/null) || off="{}"
    [ -n "$off" ] || off="{}"
  fi
  if [ -z "$unchecked" ]; then
    cr=0; enabled ccm-code || cr=$?
    ux=0; enabled ccm-design || ux=$?
    if [ "$cr" -gt 1 ] || [ "$ux" -gt 1 ]; then
      unchecked="jq could not read the claude plugin list --json output"
    else
      case "$CARD" in
        range-* | milestone-*) [ "$cr" -ne 0 ] || owed="ccm-code is enabled here, and this review is /ccm-code:review itself" ;;
        *)
          if [ "$cr" -eq 0 ] && ! fresh "$DIR/rv-seen-$CARD.json"; then
            owed="ccm-code is enabled here and no review of card $CARD is recorded: dispatch ccm-code:code-reviewer with RV-CARD: $CARD first"
          # A captured list, not grep -q: under pipefail an early exit SIGPIPEs the first grep on a long diff.
          elif [ "$ux" -eq 0 ] && fresh "$DIR/diff-$CARD.patch" &&
               [ -n "$(grep -E '^diff --git a/.* b/.*\.(tsx|jsx|vue|svelte|css|scss|sass|less|blade\.php)$' "$DIR/diff-$CARD.patch" 2>/dev/null |
                 grep -vE '/(__tests__|tests)/|\.(test|spec|stories)\.[^/]*$')" ]; then
            seen=""
            for f in "$DIR/rv-agent-$CARD@"*ui-ux-reviewer.json; do fresh "$f" && { seen=1; break; }; done
            [ -n "$seen" ] || owed="ccm-design is enabled here and card $CARD changed UI files: dispatch ccm-design:ui-ux-reviewer with RV-CARD: $CARD first"
          fi ;;
      esac
    fi
  fi
  if [ -n "$unchecked" ]; then
    printf '%s: could not check that no reviewer is installed (%s); recorded unchecked.\n' "$PROG" "$unchecked" >&2
  elif [ -n "$owed" ]; then
    printf '%s: --exempt no-reviewer-installed refused for card %s: %s (claude plugin list --json).\n' "$PROG" "$CARD" "$owed" >&2
    printf '%s: or ask the user, and on their yes record a skip the report must name: --card %s --reason "<why>".\n' "$PROG" "$CARD" >&2
    exit 4
  fi
fi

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
printf '%s: name it and why in the completion report, e.g. Skipped: review of %s — <why>; the gate checks.\n' "$PROG" "$CARD" >&2
echo "skip-recorded"
