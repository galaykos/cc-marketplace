#!/usr/bin/env bash
# Harness for hooks/lint-on-write.sh, real PostToolUse payloads: each path routes to its lints, a clean file is silent, a failing file blocks with every FAIL line the lint prints by hand (each fixture checked against its lint first), and other paths and tools, a non-card numbered file, a design doc, the off switch, a run-owned index, no jq and a missing lint stay silent, and a lint that crashes blocks.
# Misses: a real host (its 10 s timeout, card-lint-observe running beside it, the payload's session_id against register-run.sh's), the lints' own verdicts (their harnesses), a real macOS run (a failing realpath, BSD sed and cut are simulated on piped input; the stubs refuse any high byte, valid UTF-8 too), a Windows path; the GNU-grep Latin-1 case SKIPs where C.UTF-8 keeps the line.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/hooks/lint-on-write.sh
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CC_CARDLINT_DIR CC_TASKMASTER_LINT CLAUDE_PLUGIN_OPTION_CC_TASKMASTER_LINT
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

# blocks <name> <expected-lint-lines...> -- <tool> <path> [agent]: decision block, reason holds every expected line verbatim.
# An argument may hold several lines; each is checked on its own (grep -F reads a multi-line pattern as alternatives).
blocks() {
  local name=$1; shift
  local want=() l missing=""
  while [ "$1" != -- ]; do
    while IFS= read -r l; do [ -n "$l" ] && want+=("$l"); done <<EOF
$1
EOF
    shift
  done
  shift
  [ "${#want[@]}" -gt 0 ] || { bad "$name (no expected line: its fixture printed nothing)"; return; }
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
# blocks() must refuse an empty expectation: a fixture that printed nothing would otherwise pass on any block.
blocks_selfcheck() { local r; r=$(blocks "self-check" "" -- "$@"); case "$r" in "FAIL: self-check (no expected line"*) ok "blocks() refuses an empty expectation" ;; *) bad "blocks() passed with no expected line ($r)" ;; esac; }
silent() {
  local name=$1; shift
  out=$(run "$@"); rc=$?
  if [ -z "$out" ] && [ "$rc" = 0 ]; then ok "$name"; else bad "$name (rc=$rc got: $out)"; fi
}
# hand <lint> <args...>: the lint's FAIL lines as a hand run prints them (WARN/NOTE dropped); exit status in $hand_rc.
hand() {
  local l=$1; shift
  hand_out=$(cd "$R" && bash "$PLUG/scripts/$l-lint.sh" "$@" 2>&1 >/dev/null </dev/null); hand_rc=$?
  hand_out=$(printf '%s\n' "$hand_out" | LC_ALL=C grep -a -vE '^[A-Za-z-]+: (WARN|warn|NOTE)([[:space:]]|$)' | LC_ALL=C sed '/^[[:space:]]*$/d')
}
# fixture <name> <lint> <expected rc> <args...>: a precondition, so a lint change reads as a fixture problem, not a hook bug.
fixture() {
  local name=$1 l=$2 want=$3; shift 3
  hand "$l" "$@"
  [ "$hand_rc" = "$want" ] || { bad "fixture $name: $l exits $hand_rc by hand, expected $want ($hand_out)"; return 1; }
}

card() { # card <file> <goal-line> <verify> <extra facts> <skill-line> [depends-on, default none]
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
<depends-on>${6:-none}</depends-on>
<agent>backend</agent>
$5
</card>
EOF
}
GOAL='<goal>Refunds round half up.</goal>'
VERIFY='pytest tests/test_refund.py::test_rounds_half_up'
SKILL='<skill name="none"/>'

# Cards: tasks/<set>/[0-9]*.md -> card-shape, verify-teeth, card-paths, skills-stamp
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
printf '%s' "$out" | jq -r '.reason' | grep -qF "$PLUG/../../skills/verify-teeth/SKILL.md" \
  && ok "a verify-teeth FAIL points at its fix" || bad "verify-teeth hint (got: $out)"

blocks_selfcheck Write "$C/02-shape.md"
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
# An empty <verify></verify> is a finished card no command can check: verify-teeth FAILs it, where a card with no element yet stays usage.
card "$C/15-empty.md" "$GOAL" "" "" "$SKILL"
fixture "empty verify (shape)" card-shape 0 --card "$C/15-empty.md" && fixture "empty verify" verify-teeth 2 --card "$C/15-empty.md" \
  && blocks "an empty <verify></verify> blocks with verify-teeth's empty-verify" "$hand_out" -- Write "$C/15-empty.md"
rm -f "$C/15-empty.md"

# A lint that only warns exits 0, so nothing is sent: a framework card stamped with a skill no plugin ships.
card "$C/08-warn.md" "$GOAL" "$VERIFY" '<file path="app/Http/Refund.php" mode="create"/>' '<skill name="nosuchplugin:nosuchskill"/>'
fixture "WARN-only card" skills-stamp 0 --card "$C/08-warn.md" \
  && silent "a card whose lints only WARN is silent" Write "$C/08-warn.md"

# A numbered file is a card only by the test in scripts/card-read.sh: a <card> or **Verify:** line, or named by its set's index.
printf '# Probe results\n\n| probe | result |\n|---|---|\n| ping | ok |\n' > "$C/13-probe-results.md"
fixture "notes file, if routed" card-shape 2 --card "$C/13-probe-results.md" \
  && silent "a numbered notes file (no <card>, no Verify, no index) is not a card" Write "$C/13-probe-results.md"
printf '<card id="00">\n# Overview\n\njust notes\n' > "$C/00-OVERVIEW.md"
fixture "00- file with a <card> line, if routed" card-shape 2 --card "$C/00-OVERVIEW.md" \
  && silent "a 00- file other than 00-INDEX.md is never a card, even with a <card> line and no index" Write "$C/00-OVERVIEW.md"
printf '# 11 legacy\n\n- **Verify:** `pytest`\n' > "$C/11-legacy.md"
fixture "legacy Verify card" verify-teeth 2 --card "$C/11-legacy.md" \
  && blocks "a **Verify:** line makes a numbered file a card" "$hand_out" -- Write "$C/11-legacy.md"
NM="$TM/tasks/named"; mkdir -p "$NM"
printf '# Index\n\nOverview: 00-OVERVIEW.md. Card 03 is 03-named.md.\n\n| # | Card | Status |\n|---|---|---|\n| 04 | the fourth card | pending |\n' > "$NM/00-INDEX.md"
printf '# 03\n\nnotes only\n' > "$NM/03-named.md"; printf '# 04\n\nnotes only\n' > "$NM/04-row.md"
printf '<card id="00">\nnot a card\n' > "$NM/00-OVERVIEW.md"
fixture "named 00- file, if routed" card-shape 2 --card "$NM/00-OVERVIEW.md" \
  && silent "a 00- file is never a card, even named by the index with a <card> line" Write "$NM/00-OVERVIEW.md"
fixture "index-named file" card-shape 2 --card "$NM/03-named.md" \
  && blocks "a file its index names is a card" "$hand_out" -- Write "$NM/03-named.md"
fixture "index-row file" card-shape 2 --card "$NM/04-row.md" \
  && blocks "a file whose number opens an index row is a card" "$hand_out" -- Write "$NM/04-row.md"
# A card id has any width and 01 is 1 (0.68.0, ccm-work's index grammar): 5-row.md is the index's row 05, 100-row.md its row 100.
printf '| 05 | the fifth card | pending |\n| 100 | the hundredth card | pending |\n' >> "$NM/00-INDEX.md"
printf '# 5\n\nnotes only\n' > "$NM/5-row.md"; printf '# 100\n\nnotes only\n' > "$NM/100-row.md"
fixture "index-row file 5" card-shape 2 --card "$NM/5-row.md" \
  && blocks "a file 5-row.md is the index's row 05" "$hand_out" -- Write "$NM/5-row.md"
fixture "index-row file 100" card-shape 2 --card "$NM/100-row.md" \
  && blocks "a file 100-row.md is the index's row 100" "$hand_out" -- Write "$NM/100-row.md"
printf '# 6\n\nnotes only\n' > "$NM/6-row.md"
fixture "notes file 6, if routed" card-shape 2 --card "$NM/6-row.md" \
  && silent "a numbered notes file whose number opens no row is not a card" Write "$NM/6-row.md"
# The index names a file by its whole name: 1-a.md is not named by "11-a.md".
printf 'Card 11 is 11-a.md.\n' >> "$NM/00-INDEX.md"; printf '# 1\n\nnotes only\n' > "$NM/1-a.md"
fixture "notes file 1-a.md, if routed" card-shape 2 --card "$NM/1-a.md" \
  && silent "a file name inside a longer index name (1-a.md in 11-a.md) is not a card" Write "$NM/1-a.md"
printf '# 7\n\nnotes only\n' > "$NM/7-c.md"; printf 'Next: _7-c.md_\n' >> "$NM/00-INDEX.md"
fixture "7-c.md named in italics" card-shape 2 --card "$NM/7-c.md" \
  && blocks "a file the index names in _italics_ is a card" "$hand_out" -- Write "$NM/7-c.md"
# A number is a row number only when it is digits: 1.5-notes.md is not the index's row 125.
printf '| 125 | a far card | pending |\n' >> "$NM/00-INDEX.md"; printf '# 1.5\n\nnotes only\n' > "$NM/1.5-notes.md"
fixture "1.5-notes.md, if routed" card-shape 2 --card "$NM/1.5-notes.md" \
  && silent "a number with a dot opens no index row (1.5 is not 125)" Write "$NM/1.5-notes.md"
# An indented <card> line makes a card; so does a number on a milestone's Cards: line, whole (10 is not 110).
printf '# 9\n\n  <card id="09">\n  <goal>g</goal>\n  </card>\n' > "$NM/9-indented.md"
fixture "indented <card> file" card-shape 2 --card "$NM/9-indented.md" \
  && blocks "an indented <card> line makes a numbered file a card" "$hand_out" -- Write "$NM/9-indented.md"
printf '\n### Milestone A — first\nCards: 08, 110\n' >> "$NM/00-INDEX.md"
printf '# 8\n\nnotes only\n' > "$NM/8-ms.md"; printf '# 10\n\nnotes only\n' > "$NM/10-ms.md"
fixture "file on a Cards: line" card-shape 2 --card "$NM/8-ms.md" \
  && blocks "a file whose number is on a Cards: line is a card" "$hand_out" -- Write "$NM/8-ms.md"
fixture "file not on the Cards: line, if routed" card-shape 2 --card "$NM/10-ms.md" \
  && silent "a number inside a longer one on a Cards: line (10 in 110) is not a card" Write "$NM/10-ms.md"

# Index: tasks/<set>/00-INDEX.md -> card-set
Y="$TM/tasks/cyc"
INV='<invariant id="I1">refund totals never go negative</invariant>'
card "$Y/01-a.md" "$GOAL" "$VERIFY" "$INV" "$SKILL" 02; card "$Y/02-b.md" "$GOAL" "$VERIFY" "" "$SKILL" 01
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n| 02 | 02-b.md | pending |\n' > "$Y/00-INDEX.md"
for l in card-shape verify-teeth card-paths skills-stamp; do fixture "cyclic set card / $l" "$l" 0 --card "$Y/01-a.md"; done
# The index names no spec while a card cites an invariant, so card-set prints a NOTE beside its FAIL lines.
cs_raw=$(cd "$R" && bash "$PLUG/scripts/card-set-lint.sh" --dir "$Y" 2>&1)
printf '%s\n' "$cs_raw" | grep -q '^card-set-lint: NOTE ' || bad "fixture cyclic set: no NOTE beside the FAIL ($cs_raw)"
cyc_lines=""
fixture "cyclic set" card-set 2 --dir "$Y" && cyc_lines=$hand_out \
  && blocks "index routes to card-set-lint, every FAIL line" "$cyc_lines" -- Edit "$Y/00-INDEX.md"
[ "$(printf '%s\n' "$cyc_lines" | grep -c '^card-set: depends-cycle: ')" = 2 ] || bad "fixture cyclic set: want two depends-cycle lines ($cyc_lines)"
out=$(run Edit "$Y/00-INDEX.md"); reason=$(printf '%s' "$out" | jq -r '.reason' 2>/dev/null)
if [ -n "$reason" ] && ! printf '%s\n' "$reason" | grep -q 'NOTE'; then ok "a NOTE beside a FAIL stays out of the feedback"; else bad "NOTE leaked or no block ($out)"; fi
printf '%s' "$reason" | grep -qF "card-set's fixes land in the cards it names; it runs again on the next write of 00-INDEX.md, or by hand ($(printf '%q' "$PLUG/scripts/card-set-lint.sh") --dir $(printf '%q' "$Y"))." \
  && ok "a card-set FAIL says the fix goes in the cards and how it re-runs" || bad "card-set hint (got: $reason)"
printf '%s' "$reason" | grep -qF 'not written yet' && bad "a cycle draws the index-before-cards hint ($reason)" || ok "a cycle draws no index-before-cards hint"
silent "a card write does not run card-set (its cycle is not reported)" Write "$Y/01-a.md"

# While ccm-work's registered run names this index, its writes draw nothing; cards and other indexes still do.
TR="$R/.cc-artifacts/task-runner"; mkdir -p "$TR"
printf '{"slug":"cyc","index_path":".cc-artifacts/taskmaster/tasks/cyc/00-INDEX.md"}\n' > "$TR/active-run.json"
silent "a run's own index is left alone while the run is registered" Edit "$Y/00-INDEX.md"
cp "$C/02-shape.md" "$Y/03-shape.md"
fixture "run-set card" card-shape 2 --card "$Y/03-shape.md" && blocks "a card of the run's set is still linted" "$hand_out" -- Write "$Y/03-shape.md"
rm "$Y/03-shape.md"
printf '{"slug":"cyc","index_path":"%s"}\n' "$Y/00-INDEX.md" > "$TR/active-run.json"
silent "an absolute index_path is matched too" Edit "$Y/00-INDEX.md"
printf '{"slug":"cyc","index_path":"%s","session_id":"sess-A"}\n' "$Y/00-INDEX.md" > "$TR/active-run.json"
silent "the session that registered the run is left alone" Edit "$Y/00-INDEX.md"
printf '{"slug":"cyc","index_path":"%s","session_id":"sess-OLD"}\n' "$Y/00-INDEX.md" > "$TR/active-run.json"
blocks "a run another session left registered (aborted) does not silence the index" "$cyc_lines" -- Edit "$Y/00-INDEX.md"
out=$(payload Edit "$Y/00-INDEX.md" | jq -c 'del(.session_id)' | bash "$H")
[ -z "$out" ] && ok "a payload with no session_id stands down for a registered run (named in Misses)" || bad "no session_id in the payload (got: $out)"
printf '{"slug":"other","index_path":".cc-artifacts/taskmaster/tasks/other/00-INDEX.md"}\n' > "$TR/active-run.json"
blocks "another run's index does not silence this one" "$cyc_lines" -- Edit "$Y/00-INDEX.md"
rm "$TR/active-run.json"

card "$Y/01-a.md" "$GOAL" "$VERIFY" "$INV" "$SKILL" none
fixture "acyclic set" card-set 0 --dir "$Y" && silent "a clean index is silent (its NOTE too)" Write "$Y/00-INDEX.md"

# index-lint runs beside card-set on the same write (0.68.0): an index read differently by its readers blocks with the lint's lines.
cp "$Y/00-INDEX.md" "$T/clean-index"
printf '# Index\n\ngoal: true (boost=off)\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n| 02 | 02-b.md | todo |\n' > "$Y/00-INDEX.md"
fixture "off-grammar index, its cards" card-set 0 --dir "$Y" && fixture "off-grammar index" index 2 --index "$Y/00-INDEX.md" \
  && blocks "an index write routes to index-lint too, every FAIL line" "$hand_out" -- Write "$Y/00-INDEX.md"
[ "$(printf '%s\n' "$hand_out" | grep -c '^index: ')" = 2 ] || bad "fixture off-grammar index: want a marker and a status line ($hand_out)"
out=$(run Write "$Y/00-INDEX.md")
printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -qF "The index's form is $PLUG/../../skills/task-cards/references/index-grammar.md" \
  && ok "an index FAIL points at the grammar reference" || bad "index hint (got: $out)"
cp "$T/clean-index" "$Y/00-INDEX.md"

# An index written before its cards: a 'which has no card' line about a card the index lists carries a hint.
PT="$TM/tasks/part"; mkdir -p "$PT"
card "$PT/01-a.md" "$GOAL" "$VERIFY" "" "$SKILL" 02
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n| 02 | 02-b.md | pending |\n' > "$PT/00-INDEX.md"
fixture "index before its cards" card-set 2 --dir "$PT" \
  && blocks "an index written before its cards blocks with depends-missing" "$hand_out" -- Write "$PT/00-INDEX.md"
out=$(run Write "$PT/00-INDEX.md")
printf '%s' "$out" | jq -r '.reason' | grep -qF "The index lists cards not written yet (card 2): a 'which has no card' line about them clears once they exist" \
  && ok "a card the index lists but nobody wrote yet draws the hint" || bad "index-before-cards hint (got: $out)"
# A card name in underscore italics (_03-c.md_) is still a card the index lists; two pending cards read "(cards 2, 3)".
card "$PT/01-a.md" "$GOAL" "$VERIFY" "" "$SKILL" "02, 03"
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n| 02 | 02-b.md | pending |\n\nNext: _03-c.md_\n' > "$PT/00-INDEX.md"
fixture "index before two cards" card-set 2 --dir "$PT" && out=$(run Write "$PT/00-INDEX.md")
printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -qF "The index lists cards not written yet (cards 2, 3)" \
  && ok "an underscore before a card name does not hide it, and two pending cards are named as cards" || bad "underscore / plural hint (got: $out)"
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n| 02 | 02-b.md | pending |\n' > "$PT/00-INDEX.md"
card "$PT/01-a.md" "$GOAL" "$VERIFY" "" "$SKILL" 03
fixture "a dependency the index does not list" card-set 2 --dir "$PT" && out=$(run Write "$PT/00-INDEX.md")
printf '%s' "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 && ! printf '%s' "$out" | grep -qF 'not written yet' \
  && ok "a dependency on a card the index does not list draws no hint" || bad "unlisted dependency (got: $out)"
# A dated spec path in the index names no card: 2026-12-07 must not read as card 07 or card 12.
PD="$TM/tasks/dated"; mkdir -p "$PD"
card "$PD/01-a.md" "$GOAL" "$VERIFY" "" "$SKILL" "07, 12"
printf '# Index\n\nSpec: .cc-artifacts/taskmaster/specs/2026-12-07-refunds.md\nOld spec: specs/2026_12_07-refunds.md\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n' > "$PD/00-INDEX.md"
fixture "dated spec in the index" card-set 2 --dir "$PD" && out=$(run Write "$PD/00-INDEX.md")
for m in 07 12; do printf '%s\n' "$hand_out" | grep -qF "depends on ${m#0}, which has no card" || bad "fixture dated spec: card-set names no missing card $m ($hand_out)"; done
printf '%s' "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 && ! printf '%s' "$out" | grep -qF 'not written yet' \
  && ok "a date in the index's spec path is not read as a pending card" || bad "dated spec path (got: $out)"

# Spec: specs/*.md holding the ledger heading, or not named *-design.md -> spec-ledger, FAIL rules only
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
printf '%s' "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 && ! printf '%s' "$out" | grep -qF 'never by rewriting its status' \
  && ok "the UNKNOWN hint rides only on open-unknown" || bad "UNKNOWN hint on another spec FAIL ($out)"
spec "$S/2026-12-07-api-design.md" UNKNOWN 'Detail: exact' ''
fixture "spec slugged api-design" spec-ledger 2 --spec "$S/2026-12-07-api-design.md" \
  && blocks "a spec whose slug ends in -design is linted by its ledger heading" "$hand_out" -- Write "$S/2026-12-07-api-design.md"
printf '# Spec: refunds\n\n## Success criteria\n\n- refund(1.005) returns 1.01\n' > "$S/2026-12-07-noledger.md"
fixture "spec without its ledger" spec-ledger 2 --spec "$S/2026-12-07-noledger.md" \
  && blocks "a spec that lost its ledger heading is still linted (no-ledger)" "$hand_out" -- Write "$S/2026-12-07-noledger.md"

# The pipefail race (taskmaster 0.68.4), end to end: a lint's reader that stopped at its match left the writer to SIGPIPE. A clean card
# with a long <proof> drew a false no-criterion; a spec whose ledger outran the pipe made spec-ledger exit 141, which this hook read as
# clean, so its open UNKNOWN went unreported. 140 lines of 2 KiB (280 KiB) are past twice any pipe buffer: both fail every old run.
x2k=$(awk 'BEGIN { x = sprintf("%2000s", ""); gsub(/ /, "x", x); print x }')
LP="$TM/tasks/long"; mkdir -p "$LP"
card "$LP/01-long-proof.md" "$GOAL" "$VERIFY" "" "$SKILL"
awk -v x="$x2k" '{ print } /^<criterion>/ { for (i = 1; i <= 140; i++) printf "filler %03d %s\n", i, x }' "$LP/01-long-proof.md" > "$T/long-proof" \
  && mv "$T/long-proof" "$LP/01-long-proof.md"
long_ok=1; for l in card-shape verify-teeth card-paths skills-stamp; do fixture "long-proof card / $l" "$l" 0 --card "$LP/01-long-proof.md" || long_ok=0; done
[ "$long_ok" = 1 ] && silent "race: a clean card with 280 KiB of <proof> after its <criterion> is silent" Write "$LP/01-long-proof.md"
{ printf '# Spec: refunds\n\nDetail: exact\n\n## Success criteria\n\n- refund(1.005) returns 1.01\n\n## Ambiguity ledger (final)\n\n| # | Item | Status | Source |\n|---|---|---|---|\n| 1 | Rounding mode | UNKNOWN | user, round 1 |\n'
  awk -v x="$x2k" 'BEGIN { for (i = 2; i <= 140; i++) printf "| %d | Rounding %s | UNKNOWN | user, round 1 |\n", i, x }'; } > "$S/2026-12-07-long-ledger.md"
fixture "long open ledger" spec-ledger 2 --spec "$S/2026-12-07-long-ledger.md" \
  && blocks "race: a spec whose 280 KiB ledger holds open UNKNOWN rows blocks" "$hand_out" -- Write "$S/2026-12-07-long-ledger.md"

# Other paths and tools stay silent
printf '# Design: refunds\n\n## Problem\n\nRefunds round down.\n\n## Success criteria\n\n- refund(1.005) returns 1.01\n' > "$S/2026-12-07-x-design.md"
silent "a brainstorm design doc (no ledger heading) is not a spec" Write "$S/2026-12-07-x-design.md"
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

# The lints run from the project root: a monorepo session at the git root, the project in app/, src/x.py only there.
M="$T/mono"; mkdir -p "$M/app/src" "$M/app/.cc-artifacts/taskmaster/tasks/m"; git -C "$M" init -q; M=$(cd "$M" && pwd)
printf 'x = 1\n' > "$M/app/src/x.py"
MC="$M/app/.cc-artifacts/taskmaster/tasks/m/01-mono.md"
card "$MC" "$GOAL" "$VERIFY" '<file path="src/x.py" mode="edit" line="1"/>' "$SKILL"
from_app=$(cd "$M/app" && bash "$PLUG/scripts/card-paths-lint.sh" --card "$MC" >/dev/null 2>&1; echo $?)
from_top=$(cd "$M" && bash "$PLUG/scripts/card-paths-lint.sh" --card "$MC" >/dev/null 2>&1; echo $?)
if [ "$from_app" = 0 ] && [ "$from_top" = 2 ]; then
  out=$(cd / && payload Write "$MC" | jq -c --arg c "$M" '.cwd = $c' | bash "$H")
  [ -z "$out" ] && ok "a monorepo card is linted from its project root, not the session's" || bad "monorepo (got: $out)"
else bad "fixture monorepo: card-paths exits $from_app from app/ and $from_top from the git root, want 0 and 2"; fi
# task-runner registers a monorepo run at the git top (register-run.sh), its index_path relative to that top.
MI="$M/app/.cc-artifacts/taskmaster/tasks/mc"; mkdir -p "$MI" "$M/.cc-artifacts/task-runner"
card "$MI/01-a.md" "$GOAL" "$VERIFY" "" "$SKILL" 02; card "$MI/02-b.md" "$GOAL" "$VERIFY" "" "$SKILL" 01
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-a.md | pending |\n| 02 | 02-b.md | pending |\n' > "$MI/00-INDEX.md"
mono_cs=$(cd "$M/app" && bash "$PLUG/scripts/card-set-lint.sh" --dir "$MI" >/dev/null 2>&1; echo $?)
printf '{"slug":"mc","index_path":"app/.cc-artifacts/taskmaster/tasks/mc/00-INDEX.md","session_id":"sess-A"}\n' > "$M/.cc-artifacts/task-runner/active-run.json"
if [ "$mono_cs" = 2 ]; then
  out=$(cd / && payload Edit "$MI/00-INDEX.md" | jq -c --arg c "$M" '.cwd = $c' | bash "$H")
  [ -z "$out" ] && ok "a monorepo run registered at the git top stands its index down" || bad "monorepo stand-down (got: $out)"
else bad "fixture monorepo cyclic set: card-set exits $mono_cs from app/, want 2"; fi
rm "$M/.cc-artifacts/task-runner/active-run.json"
out=$(cd / && payload Edit "$MI/00-INDEX.md" | jq -c --arg c "$M" '.cwd = $c' | bash "$H")
printf '%s' "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 \
  && ok "the same monorepo index write blocks once the run is gone (control)" || bad "monorepo control (got: $out)"

# /./ and // fold in plain bash: a realpath that fails (no -m on macOS) is simulated by a stub first on PATH.
NR="$T/norealpath"; mkdir -p "$NR"; printf '#!/bin/sh\nexit 1\n' > "$NR/realpath"; chmod +x "$NR/realpath"
out=$(payload Write "$TM/tasks/./set//02-shape.md" | PATH="$NR:$PATH" bash "$H")
printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -qxF -- "$shape_line" \
  && ok "a /./ and // path routes without realpath" || bad "no realpath (got: $out)"

# A FAIL line quoting a Latin-1 byte reaches the feedback in a UTF-8 locale (GNU grep would call the input binary and drop it).
printf '# Spec: refunds\n\nDetail: exact\n\n## Success criteria\n\n- x\n\n## Ambiguity ledger (final)\n\n| # | Item | Status | Source |\n|---|---|---|---|\n| 1 | Caf\351 rounding | UNKNOWN | user |\n' > "$S/2026-12-07-latin1.md"
fixture "Latin-1 ledger row" spec-ledger 2 --spec "$S/2026-12-07-latin1.md"
# Only where the hazard exists: without a C.UTF-8 locale grep sees no encoding error and the case would pass for nothing.
# The probe compares the line: GNU grep before 3.5 prints "Binary file (standard input) matches" on stdout instead of dropping it silently.
if [ "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" != "$(printf 'Caf\351')" ]; then
  out=$(payload Write "$S/2026-12-07-latin1.md" | LC_ALL=C.UTF-8 bash "$H")
  printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -q '^spec-ledger: open-unknown: .*Caf' \
    && ok "a Latin-1 FAIL line is not dropped" || bad "Latin-1 line (got: $out)"
  # A Latin-1 byte on a card's <verify> line: the lints read bytes, so verify-teeth still sees the bare suite.
  card "$C/14-latin1.md" "$GOAL" "$(printf 'npm test # caf\351')" "" "$SKILL"
  out=$(payload Write "$C/14-latin1.md" | LC_ALL=C.UTF-8 bash "$H")
  printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -q '^verify-teeth: bare-suite-pass' \
    && ok "a Latin-1 <verify> line is linted in a UTF-8 locale" || bad "Latin-1 verify line (got: $out)"
  rm -f "$C/14-latin1.md"
else printf 'SKIP: Latin-1 under GNU grep: grep keeps the line under C.UTF-8 here (no such locale, or no encoding check)\n'; fi
# BSD sed and cut stop at a Latin-1 byte in a UTF-8 locale (GNU ones do not): stubs first on PATH behave so on piped input unless LC_ALL=C.
# The shebang is this bash, so no /bin/bash is needed.
BS="$T/bsdtools"; mkdir -p "$BS"
for t in sed cut; do
  real=$(command -v "$t")
  cat > "$BS/$t" <<EOF
#!$BASH
[ "\${LC_ALL:-}" = C ] && exec "$real" "\$@"
tmp=\$(mktemp); cat > "\$tmp"
if LC_ALL=C grep -q \$'[\\x80-\\xff]' "\$tmp"; then rm -f "\$tmp"; echo "$t: RE error: illegal byte sequence" >&2; exit 1; fi
"$real" "\$@" < "\$tmp"; rc=\$?; rm -f "\$tmp"; exit \$rc
EOF
  chmod +x "$BS/$t"
done
out=$(payload Write "$S/2026-12-07-latin1.md" | PATH="$BS:$PATH" LC_ALL=C.UTF-8 bash "$H")
printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -q '^spec-ledger: open-unknown: .*Caf' \
  && ok "a Latin-1 FAIL line survives a BSD-like sed and cut" || bad "BSD sed/cut Latin-1 (got: $out)"

# Off switch: CC_TASKMASTER_LINT, else the /config option the host exports as CLAUDE_PLUGIN_OPTION_CC_TASKMASTER_LINT.
out=$(payload Write "$C/02-shape.md" | CC_TASKMASTER_LINT=off bash "$H")
[ -z "$out" ] && ok "CC_TASKMASTER_LINT=off silences a failing card" || bad "env off (got: $out)"
out=$(payload Write "$C/02-shape.md" | CLAUDE_PLUGIN_OPTION_CC_TASKMASTER_LINT=false bash "$H")
[ -z "$out" ] && ok "the /config option off silences it" || bad "option off (got: $out)"
out=$(payload Write "$C/02-shape.md" | CC_TASKMASTER_LINT=on CLAUDE_PLUGIN_OPTION_CC_TASKMASTER_LINT=false bash "$H")
printf '%s' "$out" | jq -r '.reason' 2>/dev/null | grep -qF 'CC_TASKMASTER_LINT=off turns these lints off' \
  && ok "the variable beats the option, and the feedback names the switch" || bad "env on over option off (got: $out)"

# Fail open: no jq, a missing lint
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

# A lint that crashes gives no verdict, so it blocks rather than passing the file. One case per lint the hook runs: a plugin copy whose
# lint is a stub exiting with a crash's status and, when it prints one, a neutral line (a stub claims no cause), the file one its real lints pass, so the
# block is a crash-only one with its own lead.
stub_plugin() { # stub_plugin <dir> <lint> <stub body>: a copy of the plugin whose <lint>-lint.sh is the stub
  mkdir -p "$1/hooks" "$1/scripts"; cp "$H" "$1/hooks/"; cp "$PLUG"/scripts/*.sh "$1/scripts/"; ln -sfn "$PLUG/skills" "$1/skills"
  printf '#!/bin/bash\n%s\n' "$3" > "$1/scripts/$2-lint.sh"
}
crash_case() { # crash_case <lint> <exit status> <stub stderr line, or ''> <tool> <path>
  local l=$1 code=$2 msg=$3 CP="$T/crash-$1" r rel; shift 3; rel=${2#"$R"/}
  stub_plugin "$CP" "$l" "$([ -z "$msg" ] || printf 'echo %q >&2\n' "$msg"; printf 'exit %s' "$code")"
  out=$(payload "$@" | CLAUDE_PLUGIN_ROOT="$CP" bash "$CP/hooks/lint-on-write.sh"); r=$(printf '%s' "$out" | jq -r '.reason' 2>/dev/null)
  if printf '%s' "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 \
    && printf '%s\n' "$r" | grep -qxF "the $l lint crashed (exit $code)" \
    && { [ -z "$msg" ] || printf '%s\n' "$r" | grep -qxF -- "$msg"; } \
    && printf '%s\n' "$r" | head -n 1 | grep -qF "[ccm-work] the $l lint crashed on $rel; no verdict on the file" \
    && ! printf '%s' "$r" | grep -qF 'Fix it now'; then
    ok "a crashing $l lint (exit $code) blocks with the crash-only lead"
  else bad "a crashing $l lint (exit $code) (got: $out)"; fi
}
for l in card-shape verify-teeth card-paths skills-stamp; do fixture "crash cases: clean card / $l" "$l" 0 --card "$C/01-clean.md"; done
fixture "crash cases: clean index / card-set" card-set 0 --dir "$Y"; fixture "crash cases: clean index" index 0 --index "$Y/00-INDEX.md"
fixture "crash cases: WARN-only spec" spec-ledger 0 --spec "$S/2026-12-07-warn.md"
crash_case card-shape 1 'stub: card-shape crash output' Write "$C/01-clean.md"
crash_case verify-teeth 141 '' Edit "$C/01-clean.md"
crash_case card-paths 126 'stub: card-paths crash output' MultiEdit "$C/01-clean.md"
crash_case skills-stamp 143 'stub: skills-stamp crash output' Write "$C/01-clean.md"
crash_case card-set 1 'stub: card-set crash output' Write "$Y/00-INDEX.md"
crash_case index 127 'stub: index crash output' Edit "$Y/00-INDEX.md"
crash_case spec-ledger 141 '' Write "$S/2026-12-07-warn.md"
# Exit 2 is a FAIL only beside a "<lint>: " line: bash exits 2 on a syntax error, and so does a grep that cannot parse its pattern under set -e.
crash_case card-shape 2 'stub: card-shape crash output' Write "$C/01-clean.md"
crash_case card-set 2 '' Write "$Y/00-INDEX.md"
stub_plugin "$T/warn2" verify-teeth 'echo "verify-teeth: WARN a warning is no FAIL line" >&2
exit 2'
out=$(payload Write "$C/01-clean.md" | CLAUDE_PLUGIN_ROOT="$T/warn2" bash "$T/warn2/hooks/lint-on-write.sh"); r=$(printf '%s' "$out" | jq -r '.reason' 2>/dev/null)
if printf '%s\n' "$r" | head -n 1 | grep -qF "[ccm-work] the verify-teeth lint crashed on .cc-artifacts/taskmaster/tasks/set/01-clean.md; no verdict" \
  && printf '%s\n' "$r" | grep -qxF 'the verify-teeth lint crashed (exit 2)' && ! printf '%s' "$r" | grep -q 'WARN'; then
  ok "an exit 2 beside only a WARN line is a crash, and the WARN stays out"
else bad "exit 2 with a WARN line only (got: $out)"; fi
# A real FAIL and a crash on one write: the head names the failing lint, then the crashed one, and keeps "Fix it now" for the FAIL.
for l in card-paths skills-stamp; do fixture "mixed case: shape-only card / $l" "$l" 0 --card "$C/02-shape.md"; done
stub_plugin "$T/mixed" verify-teeth 'exit 141'
out=$(payload Write "$C/02-shape.md" | CLAUDE_PLUGIN_ROOT="$T/mixed" bash "$T/mixed/hooks/lint-on-write.sh"); r=$(printf '%s' "$out" | jq -r '.reason' 2>/dev/null)
if printf '%s\n' "$r" | head -n 1 | grep -qF '.cc-artifacts/taskmaster/tasks/set/02-shape.md fails card-shape, verify-teeth on write; the file is saved as written. Fix it now' \
  && printf '%s\n' "$r" | grep -qxF -- "$shape_line" && printf '%s\n' "$r" | grep -qxF 'the verify-teeth lint crashed (exit 141)' \
  && printf '%s' "$r" | grep -qF 'A crashed lint (verify-teeth) gave no verdict on the file'; then
  ok "a FAIL and a crash on one write: the head names the failing lint, then the crashed one"
else bad "FAIL plus crash on one write (got: $out)"; fi
# A lint that printed a FAIL line and then crashed: the FAIL still counts, so the block keeps "Fix it now" and says the lines may be partial.
stub_plugin "$T/partial" card-shape 'echo "card-shape: missing-section: <goal>" >&2
exit 1'
out=$(payload Write "$C/01-clean.md" | CLAUDE_PLUGIN_ROOT="$T/partial" bash "$T/partial/hooks/lint-on-write.sh"); r=$(printf '%s' "$out" | jq -r '.reason' 2>/dev/null)
if printf '%s\n' "$r" | head -n 1 | grep -qF '.cc-artifacts/taskmaster/tasks/set/01-clean.md fails card-shape on write; the file is saved as written. Fix it now' \
  && printf '%s\n' "$r" | grep -qxF 'card-shape: missing-section: <goal>' && printf '%s\n' "$r" | grep -qxF 'the card-shape lint crashed (exit 1)' \
  && printf '%s' "$r" | grep -qF 'A lint that crashed after its FAIL lines (card-shape): fix those lines, which may be only part of its findings'; then
  ok "a lint that crashed after a FAIL line still reports the FAIL as one"
else bad "FAIL line then crash (got: $out)"; fi
# A legacy card (no <card> wrapper, so card-shape stops at its NOTE) whose <skill> has no name="…": skills-stamp gives a verdict, not a crash.
printf '# 12 legacy refund\n\n- Files: `app/Http/Refund.php`\n<skill>laravel-best-practices</skill>\n\n**Verify:** `pytest tests/test_refund.py::test_rounds_half_up`\n' > "$C/12-legacy-skill.md"
legacy_ok=1; for l in card-shape verify-teeth card-paths; do fixture "legacy nameless-skill card / $l" "$l" 0 --card "$C/12-legacy-skill.md" || legacy_ok=0; done
if [ "$legacy_ok" = 1 ] && fixture "legacy nameless-skill card" skills-stamp 2 --card "$C/12-legacy-skill.md"; then
  blocks "a legacy card's nameless <skill> draws skills-stamp's FAIL" "$hand_out" -- Write "$C/12-legacy-skill.md"
  run Write "$C/12-legacy-skill.md" | jq -r '.reason' | grep -q 'crashed' && bad "a legacy card's nameless <skill> reads as a crash" || ok "a legacy card's nameless <skill> is no crash"
fi
rm -f "$C/12-legacy-skill.md"

# Bounded feedback
{ printf '<card id="10">\n'; for i in $(seq 1 40); do printf '<interface kind="payload">x%s</interface>\n' "$i"; done; } > "$C/10-many.md"
out=$(run Write "$C/10-many.md")
n=$(printf '%s' "$out" | jq -r '.reason' | grep -c '^card-shape: ')
if [ "$n" = 30 ] && printf '%s' "$out" | jq -r '.reason' | grep -q '^\.\.\. and [0-9]* more: run the lint by hand'; then
  ok "feedback is capped at 30 lines with a count of the rest"; else bad "cap (n=$n got: $(printf '%s' "$out" | head -c 300))"; fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
