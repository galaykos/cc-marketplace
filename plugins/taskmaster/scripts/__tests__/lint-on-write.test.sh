#!/usr/bin/env bash
# Harness for hooks/lint-on-write.sh: real PostToolUse payloads for Write, Edit and MultiEdit under .cc-artifacts/taskmaster/.
# Each path routes to its lints, a clean file is silent, a failing file blocks with the very FAIL line the lint prints by hand;
# other paths, other tools, no jq and a missing lint stay silent. Fixtures are checked against each lint first, so a lint change shows as a fixture FAIL.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CC_CARDLINT_DIR
here=$(cd "$(dirname "$0")" && pwd)
PLUG=$(cd "$here/../.." && pwd)
H="$PLUG/hooks/lint-on-write.sh"
[ -x "$H" ] || { printf 'FAIL: lint-on-write.sh not executable\n'; exit 1; }
command -v jq >/dev/null 2>&1 || { printf 'SKIP: jq not installed\n'; exit 0; }

pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
R="$T/repo"; mkdir -p "$R/src" "$R/tests"; git -C "$R" init -q
R=$(cd "$R" && pwd)
TM="$R/.cc-artifacts/taskmaster"
mkdir -p "$TM/specs" "$TM/tasks/set" "$TM/tasks/cyc" "$TM/tasks/set/sub"

ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

# payload <tool> <file_path> [agent_id] — the fields the host sends on PostToolUse (code.claude.com/docs/en/hooks).
payload() {
  local input
  case "$1" in
    Write) input=$(jq -cn --arg p "$2" '{file_path:$p, content:"x"}') ;;
    Edit) input=$(jq -cn --arg p "$2" '{file_path:$p, old_string:"a", new_string:"b", replace_all:false}') ;;
    MultiEdit) input=$(jq -cn --arg p "$2" '{file_path:$p, edits:[{old_string:"a", new_string:"b"}]}') ;;
    *) input=$(jq -cn --arg p "$2" '{file_path:$p, command:"cat x"}') ;;
  esac
  jq -cn --arg t "$1" --argjson i "$input" --arg c "$R" --arg a "${3:-}" --arg p "$2" \
    '{session_id:"sess-A", transcript_path:"/home/u/.claude/projects/x/sess-A.jsonl", cwd:$c, permission_mode:"default",
      hook_event_name:"PostToolUse", tool_name:$t, tool_input:$i, tool_response:{filePath:$p, type:"update"},
      tool_use_id:"toolu_01"} + (if $a == "" then {} else {agent_id:$a, agent_type:"general-purpose"} end)'
}
run() { payload "$@" | bash "$H"; }

# blocks <name> <expected-lint-line...> -- <tool> <path> [agent]: decision block, reason names every expected line verbatim.
blocks() {
  local name=$1; shift
  local want=() l missing=""
  while [ "$1" != -- ]; do want+=("$1"); shift; done; shift
  out=$(run "$@"); rc=$?
  if [ "$rc" != 0 ] || ! printf '%s' "$out" | jq -e '.decision == "block" and (.reason | type) == "string"' >/dev/null 2>&1; then
    bad "$name (rc=$rc got: $out)"; return
  fi
  reason=$(printf '%s' "$out" | jq -r '.reason')
  for l in "${want[@]}"; do
    printf '%s\n' "$reason" | grep -qxF -- "$l" || missing="$missing [$l]"
  done
  if [ -z "$missing" ]; then ok "$name"; else bad "$name (reason lacks:$missing; reason: $reason)"; fi
}
silent() {
  local name=$1; shift
  out=$(run "$@"); rc=$?
  if [ -z "$out" ] && [ "$rc" = 0 ]; then ok "$name"; else bad "$name (rc=$rc got: $out)"; fi
}
# hand <lint> <args...>: the lint's FAIL lines as a hand run prints them (WARN/NOTE dropped); exit status in $hand_rc.
hand() {
  local l=$1; shift
  hand_out=$(cd "$R" && bash "$PLUG/scripts/$l-lint.sh" "$@" 2>&1 >/dev/null </dev/null); hand_rc=$?
  hand_out=$(printf '%s\n' "$hand_out" | grep -vE '^[A-Za-z-]+: (WARN|warn|NOTE)([[:space:]]|$)' | sed '/^[[:space:]]*$/d')
}
# fixture <name> <lint> <expected rc> <args...>: a precondition, so a lint change reads as a fixture problem, not a hook bug.
fixture() {
  local name=$1 l=$2 want=$3; shift 3
  hand "$l" "$@"
  [ "$hand_rc" = "$want" ] || { bad "fixture $name: $l exits $hand_rc by hand, expected $want ($hand_out)"; return 1; }
}

card() { # card <file> <goal-line> <verify> <extra facts> <skill-line>
  cat > "$1" <<EOF
<card id="$(basename "$1" | cut -d- -f1)">
$2
<facts>
<file path="src/refund.py" mode="create"/>
<file path="tests/test_refund.py" mode="create"/>
$4
</facts>
<must>
Round half up.
</must>
<proof>
<criterion>refund(1.005) returns 1.01</criterion>
<verify>$3</verify>
</proof>
<depends-on>none</depends-on>
<agent>backend</agent>
$5
</card>
EOF
}
GOAL='<goal>Refunds round half up.</goal>'
VERIFY='pytest tests/test_refund.py::test_rounds_half_up'
SKILL='<skill name="none"/>'

# --- cards: tasks/<set>/[0-9]*.md -> card-shape, verify-teeth, card-paths, skills-stamp -------------------------------
C="$TM/tasks/set"
card "$C/01-clean.md" "$GOAL" "$VERIFY" "" "$SKILL"
for l in card-shape verify-teeth card-paths skills-stamp; do fixture "clean card / $l" "$l" 0 --card "$C/01-clean.md"; done
silent "clean card: Write is silent" Write "$C/01-clean.md"
silent "clean card: Edit is silent" Edit "$C/01-clean.md"

card "$C/02-shape.md" "" "$VERIFY" "" "$SKILL"
fixture "card-shape only (teeth)" verify-teeth 0 --card "$C/02-shape.md" && fixture "card-shape only" card-shape 2 --card "$C/02-shape.md" \
  && blocks "card routes to card-shape-lint" "$hand_out" -- Write "$C/02-shape.md"
hand card-shape --card "$C/02-shape.md"; shape_line=$hand_out

card "$C/03-teeth.md" "$GOAL" "pytest" "" "$SKILL"
fixture "verify-teeth only (shape)" card-shape 0 --card "$C/03-teeth.md" && fixture "verify-teeth only" verify-teeth 2 --card "$C/03-teeth.md" \
  && blocks "card routes to verify-teeth-lint" "$hand_out" -- Write "$C/03-teeth.md"

card "$C/04-paths.md" "$GOAL" "$VERIFY" '<file path="src/missing.py" mode="edit" line="3"/>' "$SKILL"
fixture "card-paths only (shape)" card-shape 0 --card "$C/04-paths.md" && fixture "card-paths only" card-paths 2 --card "$C/04-paths.md" \
  && blocks "card routes to card-paths-lint" "$hand_out" -- Write "$C/04-paths.md"

card "$C/05-stamp.md" "$GOAL" "$VERIFY" '<file path="app/Http/Refund.php" mode="create"/>' "$SKILL"
fixture "skills-stamp only (paths)" card-paths 0 --card "$C/05-stamp.md" && fixture "skills-stamp only" skills-stamp 2 --card "$C/05-stamp.md" \
  && blocks "card routes to skills-stamp-lint" "$hand_out" -- Write "$C/05-stamp.md"

card "$C/06-all.md" "" "pytest" '<file path="src/missing.py" mode="edit" line="3"/>
<file path="app/Http/Refund.php" mode="create"/>' "$SKILL"
want=()
for l in card-shape verify-teeth card-paths skills-stamp; do
  fixture "all four / $l" "$l" 2 --card "$C/06-all.md" && while IFS= read -r x; do want+=("$x"); done <<EOF
$hand_out
EOF
done
blocks "a card failing all four carries every lint's line" "${want[@]}" -- Write "$C/06-all.md"
out=$(run Write "$C/06-all.md")
printf '%s' "$out" | jq -r '.reason' | head -1 | grep -qF '.cc-artifacts/taskmaster/tasks/set/06-all.md fails card-shape, verify-teeth, card-paths, skills-stamp on write' \
  && ok "reason names the file and the failing lints" || bad "reason head (got: $out)"
printf '%s' "$out" | jq -r '.reason' | grep -qF "$PLUG/skills/verify-teeth/SKILL.md" \
  && ok "a verify-teeth FAIL points at its fix" || bad "verify-teeth hint (got: $out)"

blocks "Edit routes the same as Write" "$shape_line" -- Edit "$C/02-shape.md"
blocks "MultiEdit routes the same as Write" "$shape_line" -- MultiEdit "$C/02-shape.md"
blocks "a subagent's write is linted too" "$shape_line" -- Write "$C/02-shape.md" agent-1
blocks "a relative path resolves against cwd" "$shape_line" -- Write ".cc-artifacts/taskmaster/tasks/set/02-shape.md"
blocks "a ./ segment still routes" "$shape_line" -- Write "$TM/tasks/./set/02-shape.md"

# A half-written card has no <verify>: verify-teeth exits 3 (usage) and stays out; card-shape still reports.
printf '<card id="07">\n<goal>x</goal>\n' > "$C/07-half.md"
fixture "half-written card" verify-teeth 3 --card "$C/07-half.md"
out=$(run Write "$C/07-half.md")
if printf '%s' "$out" | jq -r '.reason' | grep -q '^card-shape: ' && ! printf '%s' "$out" | jq -r '.reason' | grep -q '^verify-teeth'; then
  ok "a lint's exit 3 is silent; the others still report"; else bad "exit 3 handling (got: $out)"; fi

# WARN lines never reach the feedback: a framework card stamped with a skill no plugin ships only warns.
card "$C/08-warn.md" "$GOAL" "$VERIFY" '<file path="app/Http/Refund.php" mode="create"/>' '<skill name="nosuchplugin:nosuchskill"/>'
fixture "WARN-only card" skills-stamp 0 --card "$C/08-warn.md" \
  && silent "a card whose lints only WARN is silent" Write "$C/08-warn.md"

# --- index: tasks/<set>/00-INDEX.md -> card-set --------------------------------------------------------------------
Y="$TM/tasks/cyc"
card "$Y/01-a.md" "$GOAL" "$VERIFY" "" "$SKILL"; card "$Y/02-b.md" "$GOAL" "$VERIFY" "" "$SKILL"
sed -i 's#<depends-on>none</depends-on>#<depends-on>02</depends-on>#' "$Y/01-a.md"
sed -i 's#<depends-on>none</depends-on>#<depends-on>01</depends-on>#' "$Y/02-b.md"
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | todo |\n| 02 | 02-b.md | todo |\n' > "$Y/00-INDEX.md"
fixture "cyclic set" card-set 2 --dir "$Y" && blocks "index routes to card-set-lint" "$hand_out" -- Edit "$Y/00-INDEX.md"
silent "a card write does not run card-set (its cycle is not reported)" Write "$Y/01-a.md"
sed -i 's#<depends-on>02</depends-on>#<depends-on>none</depends-on>#' "$Y/01-a.md"
fixture "acyclic set" card-set 0 --dir "$Y" && silent "a clean index is silent" Write "$Y/00-INDEX.md"

# --- spec: specs/*.md, not *-design.md -> spec-ledger, FAIL rules only ------------------------------------------
spec() { # spec <file> <ledger status> <detail line> <invariants section>
  cat > "$1" <<EOF
# Spec: refunds

$3

## Success criteria

- refund(1.005) returns 1.01

$4

## Ambiguity ledger (final)

| # | Item | Status | Source |
|---|---|---|---|
| 1 | Rounding mode | $2 | user, round 1 |
EOF
}
S="$TM/specs"
spec "$S/2026-12-07-clean.md" CLEAR 'Detail: exact' '## Shared state & invariants

None: one card, no shared state.'
fixture "clean spec" spec-ledger 0 --spec "$S/2026-12-07-clean.md" && silent "clean spec is silent" Write "$S/2026-12-07-clean.md"
spec "$S/2026-12-07-open.md" UNKNOWN 'Detail: exact' ''
fixture "open spec" spec-ledger 2 --spec "$S/2026-12-07-open.md" && blocks "spec routes to spec-ledger-lint" "$hand_out" -- Write "$S/2026-12-07-open.md"
out=$(run Write "$S/2026-12-07-open.md")
printf '%s' "$out" | jq -r '.reason' | grep -qF 'never by rewriting its status' \
  && ok "a spec FAIL says an UNKNOWN is settled by asking" || bad "spec hint (got: $out)"
spec "$S/2026-12-07-warn.md" CLEAR '' ''
hand spec-ledger --spec "$S/2026-12-07-warn.md"
w=$(cd "$R" && bash "$PLUG/scripts/spec-ledger-lint.sh" --spec "$S/2026-12-07-warn.md" 2>&1 | grep -c ': WARN ')
[ "$hand_rc" = 0 ] && [ "$w" -ge 2 ] || bad "fixture WARN-only spec: rc=$hand_rc, $w WARN lines"
silent "a spec with only WARNs (no-detail, no-invariants) is silent" Write "$S/2026-12-07-warn.md"
spec "$S/2026-12-07-mixed.md" CLEAR '' '## Shared state & invariants

| Id | State | Writer(s) |
|---|---|---|
| I1 | cart | checkout |'
fixture "WARN + FAIL spec" spec-ledger 2 --spec "$S/2026-12-07-mixed.md" \
  && blocks "spec FAIL carried" "$hand_out" -- Write "$S/2026-12-07-mixed.md"
out=$(run Write "$S/2026-12-07-mixed.md")
if printf '%s' "$out" | jq -r '.reason' | grep -q 'WARN'; then bad "WARN line leaked into spec feedback ($out)"; else ok "spec feedback drops the WARN lines"; fi

# --- other paths and tools stay silent -----------------------------------------------------------------------------
cp "$S/2026-12-07-open.md" "$S/2026-12-07-x-design.md"
silent "a brainstorm design doc is not a spec" Write "$S/2026-12-07-x-design.md"
cp "$S/2026-12-07-open.md" "$TM/ledger-refunds.md"
silent "grill's working ledger is not a spec" Write "$TM/ledger-refunds.md"
mkdir -p "$S/old"; cp "$S/2026-12-07-open.md" "$S/old/x.md"
silent "a spec one level deeper is not routed" Write "$S/old/x.md"
cp "$C/02-shape.md" "$C/sub/02-shape.md"
silent "a card one level deeper is not routed" Write "$C/sub/02-shape.md"
cp "$C/02-shape.md" "$C/notes.md"
silent "a non-numbered file in a set is not a card" Write "$C/notes.md"
cp "$C/02-shape.md" "$C/02-shape.txt"
silent "a non-.md file is not a card" Write "$C/02-shape.txt"
mkdir -p "$R/docs/tasks/set"; cp "$C/02-shape.md" "$R/docs/tasks/set/02-shape.md"
silent "outside .cc-artifacts/taskmaster/ is not routed" Write "$R/docs/tasks/set/02-shape.md"
mkdir -p "$R/taskmaster-docs/tasks/set"; cp "$C/02-shape.md" "$R/taskmaster-docs/tasks/set/02-shape.md"
silent "an older project's taskmaster-docs/ is not routed (named miss)" Write "$R/taskmaster-docs/tasks/set/02-shape.md"
silent "a Read of a failing card is silent" Read "$C/02-shape.md"
silent "a Bash call naming a failing card is silent" Bash "$C/02-shape.md"
silent "a path that does not exist is silent" Write "$C/09-gone.md"
out=$(printf 'not json' | bash "$H"); rc=$?
if [ -z "$out" ] && [ "$rc" = 0 ]; then ok "malformed payload fails open"; else bad "malformed payload (rc=$rc out=$out)"; fi

# --- fail open: no jq, a missing lint ----------------------------------------------------------------------------
NJ="$T/nojq-bin"; mkdir -p "$NJ"
for t in cat grep sed awk git dirname basename realpath head cut tr sort mkdir date cksum paste wc printf env; do
  p=$(command -v "$t" 2>/dev/null) && case "$p" in /*) ln -sf "$p" "$NJ/$t" ;; esac
done
out=$(payload Write "$C/02-shape.md" | PATH="$NJ" "$BASH" "$H"); rc=$?
if [ -z "$out" ] && [ "$rc" = 0 ]; then ok "no jq fails open"; else bad "no jq (rc=$rc out=$out)"; fi

FP="$T/plugin"; mkdir -p "$FP/hooks" "$FP/scripts"
cp "$H" "$FP/hooks/"; cp "$PLUG"/scripts/*.sh "$FP/scripts/"; rm "$FP/scripts/card-shape-lint.sh"
out=$(payload Write "$C/02-shape.md" | CLAUDE_PLUGIN_ROOT="$FP" bash "$FP/hooks/lint-on-write.sh"); rc=$?
if [ -z "$out" ] && [ "$rc" = 0 ]; then ok "a missing lint fails open"; else bad "missing lint (rc=$rc out=$out)"; fi
hand verify-teeth --card "$C/06-all.md"; vt_line=$hand_out
out=$(payload Write "$C/06-all.md" | CLAUDE_PLUGIN_ROOT="$FP" bash "$FP/hooks/lint-on-write.sh")
if printf '%s' "$out" | jq -r '.reason' | grep -qxF -- "$vt_line" && ! printf '%s' "$out" | jq -r '.reason' | grep -q '^card-shape: '; then
  ok "a missing lint drops only its own lines"; else bad "missing lint, others run (got: $out)"; fi

# --- bounded feedback ---------------------------------------------------------------------------------------------
{ printf '<card id="10">\n'; for i in $(seq 1 40); do printf '<interface kind="payload">x%s</interface>\n' "$i"; done; } > "$C/10-many.md"
out=$(run Write "$C/10-many.md")
n=$(printf '%s' "$out" | jq -r '.reason' | grep -c '^card-shape: ')
if [ "$n" = 30 ] && printf '%s' "$out" | jq -r '.reason' | grep -q '^\.\.\. and [0-9]* more: run the lint by hand'; then
  ok "feedback is capped at 30 lines with a count of the rest"; else bad "cap (n=$n got: $(printf '%s' "$out" | head -c 300))"; fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
