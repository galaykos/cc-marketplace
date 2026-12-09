#!/usr/bin/env bash
# Tests scripts/authoring-guard.sh against PostToolUse-shaped stdin JSON. Asserts
# the additionalContext envelope appears (or not) per case AND exit 0 in every case
# (fail-open). Local harness; run from anywhere.
set -u
cd "$(dirname "$0")/../.." || exit 2
GUARD=scripts/authoring-guard.sh
ROOT=$(pwd)
rc=0

json() { jq -cn --arg p "$1" '{tool_input:{file_path:$p}}'; }

check() { # $1 desc  $2 file_path  $3 want: ceiling|doc-location|none
  local out ex body
  out=$(printf '%s' "$(json "$2")" | bash "$GUARD"; printf 'EXIT:%s' "$?")
  ex=${out##*EXIT:}; body=${out%EXIT:*}
  if [ "$ex" != 0 ]; then echo "FAIL[$1]: exit $ex (want 0)"; rc=1; return; fi
  if [ "$3" = none ]; then
    [ -z "$body" ] && echo "PASS[$1]: silent, exit 0" || { echo "FAIL[$1]: wanted silence, got: $body"; rc=1; }
  else
    if printf '%s' "$body" | grep -q additionalContext && printf '%s' "$body" | grep -qi "$3"; then
      echo "PASS[$1]: warned ($3), exit 0"
    else echo "FAIL[$1]: wanted $3 warning, got: $body"; rc=1; fi
  fi
}

TMPSK="plugins/debugging/skills/_guardtest"; mkdir -p "$TMPSK"
{ echo '---'; echo 'name: _guardtest'; echo 'description: Use when testing that a long body of short lines draws no budget warning.'; echo '---'; echo; for i in $(seq 1 220); do echo "l$i"; done; } > "$TMPSK/SKILL.md"
CLEANSK="plugins/debugging/skills/_guardclean"; mkdir -p "$CLEANSK"
# 40 lines, DELIBERATELY: this fixture is the regression guard for the removed
# 100-line floor. At its old 110 lines it sat above the floor, so re-adding
# `-lt 100` to pc_skill_budget would have kept every smoke test green.
{ echo '---'; echo 'name: _guardclean'; echo 'description: Use when testing the guard with a short body that stays clean.'; echo '---'; echo; for i in $(seq 1 40); do echo "l$i"; done; } > "$CLEANSK/SKILL.md"
# Byte-ceiling fixture: 180 lines of ~100 bytes, ~18 kB, over the 16,000-byte ceiling.
# Every cap-sized fixture in this repo asserts the check FIRES, so moving a cap breaks
# the suite ("wanted bytes warning, got:") rather than silently retiring the test.
# Keep it that way: a fixture that only runs the check would go quiet instead.
BYTESK="plugins/debugging/skills/_guardbytes"; mkdir -p "$BYTESK"
{ echo '---'; echo 'name: _guardbytes'; echo 'description: Use when testing the guard byte path with a fat but short body.'; echo '---'; echo
  for i in $(seq 1 180); do printf 'l%s %s\n' "$i" "$(head -c 95 < /dev/zero | tr '\0' 'x')"; done; } > "$BYTESK/SKILL.md"
# Line-length fixture: 20 short lines and one 400-character prose line.
LONGSK="plugins/debugging/skills/_guardlong"; mkdir -p "$LONGSK"
{ echo '---'; echo 'name: _guardlong'; echo 'description: Use when testing the guard line-length path with one jammed line.'; echo '---'; echo
  for i in $(seq 1 20); do echo "l$i"; done; head -c 400 < /dev/zero | tr '\0' 'y'; echo; } > "$LONGSK/SKILL.md"
# Exemption fixture: the same 400 characters as a TABLE ROW, which cannot wrap and
# must NOT fail — the residual this check declares rather than pretends away.
TABLESK="plugins/debugging/skills/_guardtable"; mkdir -p "$TABLESK"
{ echo '---'; echo 'name: _guardtable'; echo 'description: Use when testing that a long table row is exempt from the line check.'; echo '---'; echo
  echo '| a | b |'; echo '|---|---|'; printf '| %s |\n' "$(head -c 400 < /dev/zero | tr '\0' 'z')"; } > "$TABLESK/SKILL.md"
STRAY="plugins/debugging/_guardstray.md"; echo "# stray" > "$STRAY"
cleanup() { rm -rf "$TMPSK" "$CLEANSK" "$BYTESK" "$LONGSK" "$TABLESK" "$STRAY"; }
trap cleanup EXIT

check "220-line SKILL"    "$ROOT/$TMPSK/SKILL.md"                                   none
check "stray plugin .md"  "$ROOT/$STRAY"                                            Non-functional
check "clean SKILL"       "$ROOT/$CLEANSK/SKILL.md"                                 none
check "over-bytes SKILL"  "$ROOT/$BYTESK/SKILL.md"                                  bytes
check "jammed line SKILL" "$ROOT/$LONGSK/SKILL.md"                                  line-length
check "long table row"    "$ROOT/$TABLESK/SKILL.md"                                 none
check "non-plugin edit"   "$ROOT/src/app.ts"                                        none
check "absolute README"   "$ROOT/plugins/debugging/README.md"                       none
check "worktree path"     "$ROOT/.claude/worktrees/foo/plugins/x/skills/y/SKILL.md" none

# ---- prose fidelity: a shrinking rewrite of model-read prose that lost a guarded token ----
check_payload() { # $1 desc  $2 payload JSON  $3 want: none|<substring of the warning>  [$4 guard path]
  local out ex body g="${4:-$GUARD}"
  out=$(printf '%s' "$2" | bash "$g"; printf 'EXIT:%s' "$?")
  ex=${out##*EXIT:}; body=${out%EXIT:*}
  if [ "$ex" != 0 ]; then echo "FAIL[$1]: exit $ex (want 0)"; rc=1; return; fi
  if [ "$3" = none ]; then
    [ -z "$body" ] && echo "PASS[$1]: silent, exit 0" || { echo "FAIL[$1]: wanted silence, got: $body"; rc=1; }
  elif printf '%s' "$body" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null | grep -qF -- "$3"; then
    echo "PASS[$1]: warned ($3), exit 0"
  else echo "FAIL[$1]: wanted a warning holding '$3', got: $body"; rc=1; fi
}
edit_json() { jq -cn --arg p "$1" --arg o "$2" --arg n "$3" '{hook_event_name:"PostToolUse",tool_name:"Edit",tool_input:{file_path:$p,old_string:$o,new_string:$n,replace_all:false}}'; }
FSK="$ROOT/$CLEANSK/SKILL.md"
check_payload "fidelity: shorter rewrite drops never/unless/span" \
  "$(edit_json "$FSK" 'Never run it unless the user asked, and pass `--dry-run` first.' 'Run it when asked.')" \
  'lost negation: never -1; condition: unless -1; code span: `--dry-run` -1'
check_payload "fidelity: must traded for may" \
  "$(edit_json "$FSK" 'The reviewer must re-run the suite after every fix, start to end.' 'The reviewer may re-run the suite after a fix.')" \
  'modal: must -1; may +1'
check_payload "fidelity: a backslash span survives the %b print" \
  "$(edit_json "$FSK" 'Match `\d+\c` here, and only if the user asked for it.' 'Match digits.')" \
  'code span: `\d+\c` -1'
check_payload "fidelity: a longer rewrite is not a compression" \
  "$(edit_json "$FSK" 'Run it.' 'Never run it unless the user asked.')" none
check_payload "fidelity: a shorter rewrite that keeps every guarded token" \
  "$(edit_json "$FSK" 'Do not run it when the tree is dirty, ever, at all.' 'Do not run it on a dirty tree.')" none
check_payload "fidelity: a pure deletion is a cut, not a rewrite" \
  "$(edit_json "$FSK" 'Never run it unless asked.' '')" none
for fp in skills/x/references/deep/notes.md commands/run.md agents/reviewer.md; do
  check_payload "fidelity: a shorter rewrite of plugins/<p>/$fp is read" \
    "$(edit_json "$ROOT/plugins/debugging/$fp" 'Stop unless the suite is green, every single time.' 'Stop when red.')" \
    'condition: unless -1'
done
check_payload "fidelity: prose outside commands/agents/skills is not read" \
  "$(edit_json "$ROOT/plugins/debugging/README.md" 'Never run it unless asked, see `x`.' 'Run it.')" none
check_payload "fidelity: MultiEdit reads only its shrinking pairs" \
  "$(jq -cn --arg p "$FSK" '{tool_name:"MultiEdit",tool_input:{file_path:$p,edits:[{old_string:"Run it.",new_string:"Run it only if the tree is clean and the user asked."},{old_string:"Stop unless the suite is green, every time.",new_string:"Stop when red."}]}}')" \
  'condition: unless -1'
# Write: the old text is HEAD's copy, so this arm runs the guard from a mirror repo with one committed skill.
MIR=$(mktemp -d) || exit 2
mkdir -p "$MIR/scripts/lib" "$MIR/plugins/demo/skills/demo"
cp "$GUARD" "$MIR/scripts/" && cp scripts/lib/plugin-checks.sh "$MIR/scripts/lib/" && cp scripts/host-constants.sh scripts/removed-plugins.tsv "$MIR/scripts/"
printf -- '---\nname: demo\ndescription: Use when testing.\n---\nNever push unless the suite is green; run `scripts/validate.sh` first.\n' > "$MIR/plugins/demo/skills/demo/SKILL.md"
( cd "$MIR" && git init -q . && git add . && git -c user.email=f@f -c user.name=f -c commit.gpgsign=false commit -qm fixture --no-verify ) || { echo "FAIL[fidelity mirror]: git"; rc=1; }
printf -- '---\nname: demo\ndescription: Use when testing.\n---\nPush when green.\n' > "$MIR/plugins/demo/skills/demo/SKILL.md"
check_payload "fidelity: a shorter Write is compared with HEAD's copy" \
  "$(jq -cn --arg p "$MIR/plugins/demo/skills/demo/SKILL.md" '{tool_name:"Write",tool_input:{file_path:$p,content:"x"}}')" \
  'condition: unless -1' "$MIR/scripts/authoring-guard.sh"
rm -rf "$MIR"

badex=$(printf 'not json' | bash "$GUARD" >/dev/null 2>&1; echo $?)
[ "$badex" = 0 ] && echo "PASS[bad JSON]: exit 0" || { echo "FAIL[bad JSON]: exit $badex"; rc=1; }

[ "$rc" = 0 ] && echo "ALL GUARD TESTS PASS" || echo "GUARD TESTS FAILED"
exit $rc
