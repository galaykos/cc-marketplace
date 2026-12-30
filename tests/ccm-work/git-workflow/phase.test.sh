#!/usr/bin/env bash
# Drives this part's scripts/phase.sh, its way to ccm-work's parts/taskmaster/scripts/phase-sentinel.sh: that writer runs from any directory, gets every
# argument whole, and its status comes back; and commands/finish.md writes and clears through this script.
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
W="write ship --owner ccm-work:finish --session S1"

check "a write from a subdirectory puts this session's ship sentinel at the project root" "0 ship|ccm-work:finish|S1" "$(run "$PROJ/sub dir" $W)"
check "a phase outside the arc: the writer's exit 3 comes back and the sentinel stands" "3 ship|ccm-work:finish|S1" "$(run "$PROJ" write no-such-phase --owner x:y --session S1)"
check "clear removes it" "0 " "$(run "$PROJ" clear --session S1)"
check "--cwd names a project with a space in its path from elsewhere" "0 ship|ccm-work:finish|S1" "$(run "$WS" $W --cwd "$PROJ/sub dir")"

# commands/finish.md is what the model reads: both the write and the clear name this script, and it spells no sentinel JSON to write by hand.
C="$PLUGIN/commands/finish.md"
w=$(grep -c 'scripts/phase.sh" write ship --owner ccm-work:finish --session "${CLAUDE_SESSION_ID}"' "$C")
c=$(grep -c 'scripts/phase.sh" clear --session "${CLAUDE_SESSION_ID}"' "$C")
j=$(grep -cE '\{"phase": ?"|phase-sentinel\.sh" (write|clear)' "$C")
check "commands/finish.md writes and clears through scripts/phase.sh, never by hand" "1 1 0" "$w $c $j"

echo "---- phase.sh: $pass passed, $fail failed ----"
[ "$fail" -eq 0 ]
