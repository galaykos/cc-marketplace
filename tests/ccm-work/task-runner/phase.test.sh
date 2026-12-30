#!/usr/bin/env bash
# Drives this part's scripts/phase.sh, its way to ccm-work's parts/taskmaster/scripts/phase-sentinel.sh: that writer runs from any directory, gets every
# argument whole, and its status comes back; and the run's close clears through this script.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_CODE_SESSION_ID
here=$(cd "$(dirname "$0")" && pwd)
PLUGIN=$(cd "$here/../.." && pwd)
PH="$PLUGIN/scripts/phase.sh"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }

pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS: $1"; pass=$((pass + 1)); else echo "FAIL: $1 — want [$2], got [$3]"; fail=$((fail + 1)); fi; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
PROJ="$WS/my proj"; mkdir -p "$PROJ/sub dir"; git -C "$PROJ" init -q
S="$PROJ/.cc-artifacts/cc-phase/S1.json"
# run <directory> <argument>...: the script's status and the sentinel it left
run() {
  local d=$1; shift
  (cd "$d" && bash "$PH" "$@" >/dev/null 2>&1)
  echo "$? $(sed -n 's/.*"phase":"\([^"]*\)","owner":"\([^"]*\)","session_id":"\([^"]*\)".*/\1|\2|\3/p' "$S" 2>/dev/null)"
}
W="write build --owner ccm-work:run --session S1"

check "a write from a subdirectory puts this session's build sentinel at the project root" "0 build|ccm-work:run|S1" "$(run "$PROJ/sub dir" $W)"
check "a phase outside the arc: the writer's exit 3 comes back and the sentinel stands" "3 build|ccm-work:run|S1" "$(run "$PROJ" write no-such-phase --owner x:y --session S1)"
check "clear removes it" "0 " "$(run "$PROJ" clear --session S1)"
check "--cwd names a project with a space in its path from elsewhere" "0 build|ccm-work:run|S1" "$(run "$WS" $W --cwd "$PROJ/sub dir")"

# The close clears the sentinel through this script, never by hand: run-close.md calls scripts/close-run.sh with the session (0.68.13),
#   and close-run.sh calls phase.sh clear (close-run.test.sh proves the file goes).
CLOSE="$PLUGIN/skills/task-execution/references/run-close.md"
c=$(grep -c 'scripts/close-run.sh" --session "${CLAUDE_SESSION_ID}"' "$CLOSE")
s=$(grep -c '"$here/phase.sh" clear --session' "$PLUGIN/scripts/close-run.sh")
h=$(cat "$PLUGIN/commands/run.md" "$CLOSE" | tr '\n' ' ' | grep -oE '(rm|delete|remove)[^|]{0,80}cc-phase/|\{ *"phase" *:' | wc -l | tr -d ' ')
check "the close clears this session's sentinel through scripts/phase.sh (run-close.md calls close-run.sh), never by hand" "1 1 0" "$c $s $h"

echo "---- phase.sh: $pass passed, $fail failed ----"
[ "$fail" -eq 0 ]
