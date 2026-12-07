#!/usr/bin/env bash
# index-grammar.test.sh — one fixture 00-INDEX.md (card 100, a `| 1 |` row, a skipped row, a lowercase `goal: true`, a milestone with no Cards: line) fed to index-lint.sh and to every script that reads an index: task-runner's card-status, announce, scope, spawn-cap, coverage-close, park-check and plan-overlap, candor's gate.sh and overseer's program.sh; fails when two read it differently. Also: the lint's status words against card-status.sh's, and the doc lines the grammar settled.
# Misses: readers that are prose (task-runner's run, a model resuming), skill-router and brain, what `skipped` counts as (printed, not asserted: an open decision), a sibling plugin absent from an install (it runs on the repo's copies); a doc line it greps is a mention, not proof a model follows it.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/index-grammar.test.sh
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_CODE_SESSION_ID CC_REMIND CC_SPAWN_CAP CC_CANDOR_GATE \
  TASK_RUNNER_STOP_GATE CC_EVIDENCE_GATE CC_COVERAGE_GATE CC_LOCKFILE_GATE OVERSEER_PREAMBLE
here=$(cd "$(dirname "$0")" && pwd)
TM=$(cd "$here/../.." && pwd); PL=$(cd "$TM/.." && pwd)
LINT="$TM/scripts/index-lint.sh"; TR="$PL/task-runner"
CS="$TR/scripts/card-status.sh"; ANN="$TR/hooks/announce.sh"; SCOPE="$TR/hooks/scope.sh"; SPAWN="$TR/hooks/spawn-cap.sh"
COV="$TR/scripts/coverage-close.sh"; PARK="$TR/scripts/park-check.sh"; OVL="$TR/scripts/plan-overlap.sh"
GATE="$PL/candor/hooks/gate.sh"; PROG="$PL/overseer/scripts/program.sh"
for f in "$LINT" "$CS" "$ANN" "$SCOPE" "$SPAWN" "$COV" "$PARK" "$OVL" "$GATE" "$PROG"; do
  [ -f "$f" ] || { printf 'FAIL: %s is missing: this harness reads the repository'"'"'s plugins side by side\n' "$f"; exit 1; }
done
for c in jq git; do command -v "$c" >/dev/null 2>&1 || { printf 'SKIP: %s not installed\n' "$c"; exit 0; }; done

pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T/tmp" HOME="$T/home" CLAUDE_CONFIG_DIR="$T/cfg"; mkdir -p "$TMPDIR" "$HOME" "$CLAUDE_CONFIG_DIR/plugins"
ok()   { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad()  { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }
note() { printf 'NOTE: %s\n' "$1"; }
is()   { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got: $2; want: $3)"; fi; }

R="$T/repo"; mkdir -p "$R/src"; R=$(cd "$R" && pwd)
git -C "$R" init -q -b main 2>/dev/null || git -C "$R" init -q
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }
printf 'a\n' > "$R/src/a.ts"; g add -A; g commit -qm start; START=$(g rev-parse HEAD)
printf 'b\n' >> "$R/src/a.ts"; g commit -qam card; HEAD=$(g rev-parse HEAD); H12=${HEAD:0:12}; BR=$(g symbolic-ref --short HEAD)
REL=".cc-artifacts/taskmaster/tasks/2026-12-07-fixture"; SET="$R/$REL"; I="$SET/00-INDEX.md"; mkdir -p "$SET"

# The fixture. Line 9 is a lowercase goal marker, line 11 the overseer milestone, past the first five lines.
fixture() {
  cat <<'EOF'
# Cards — index grammar fixture
Spec: .cc-artifacts/taskmaster/specs/2026-12-07-fixture.md

## Upgraded statement

> Goal: true here is prose, quoted, so never a marker
> Both halves of the fixture work.

goal: true (model=auto, effort=xhigh)
Verify: range
Milestone: m1

| Card | Title | Depends on | Agent | Parallel group | Status |
|---|---|---|---|---|---|
| 1 | First | none | backend | A | done (abc1234) — landed |
| 02 | Second | 1 | backend | A | parked (split: 100) |
| 03 | Third | 1 | backend | B | skipped |
| 100 | Hundredth | 02 | backend | B | pending |

### Milestone A — first half
Files: src/a.ts, src/b.ts
Cards: 1, 02

### Milestone B — second half
Files: src/c.ts, src/d.ts

## Coverage

| Success criterion | Covered by |
|---|---|
| 1. The first thing works | 1 |
| 2. The hundredth thing works | 100 |
| 3. The third thing works | 03 |
EOF
}
# Variants: exact (the goal marker as the grammar writes it, milestone B with its Cards: line); below (the exact Goal: and
#   Verify: range lines moved under the card table, Milestone: m1 left above it).
exact() { fixture | sed -e 's/^goal: true/Goal: true/' -e '/^Files: src\/c.ts/a\
Cards: 03, 100'; }
below() { fixture | sed -e '/^goal: true/d' -e '/^Verify: range/d' -e '/^| 100 |/a\
\
Goal: true (model=auto, effort=xhigh)\
Verify: range'; }
card() { # <file> <id> <path> <depends>
  printf '# %s\n\n<card id="%s">\n<facts>\n<file path="%s" mode="edit" line="1">x</file>\n</facts>\n<depends-on>%s</depends-on>\n<agent>backend</agent>\n</card>\n' "$2" "$2" "$3" "$4" > "$SET/$1"
}
card 01-first.md 1 src/a.ts none; card 02-second.md 02 src/b.ts 1; card 03-third.md 03 src/c.ts 1; card 100-hundredth.md 100 src/d.ts 02

# --- the producer: index-lint.sh ------------------------------------------------------------------------------------------
fixture > "$I"
out=$(bash "$LINT" --index "$I" 2>&1); rc=$?
want=$(printf '%s\n' 'index: marker: line 9 "goal: true (model=auto, effort=xhigh)" is not read as a marker; write it as "Goal: true (...)" at the start of the line, or quote it with "> " if it is prose' \
  'index: milestone-cards: milestone B (line 24) has no Cards: line, so plan-overlap.sh cannot order it against the other milestones')
is "lint: the fixture fails on its lowercase marker and its milestone with no Cards: line, nothing else" "$rc|$out" "2|$want"
exact > "$I"; out=$(bash "$LINT" --index "$I" 2>&1); rc=$?
is "lint: the exact variant is clean, so every row (1, 02, 03, 100) was read as a card in a milestone" "$rc|$out" "0|"
below > "$I"; out=$(bash "$LINT" --index "$I" 2>&1); rc=$?
case "$out" in *'index: marker-place: line 18 "Goal: true'*'index: marker-place: line 19 "Verify: range"'*) ok "lint: markers below the card table are named as unread" ;;
  *) bad "lint: markers below the card table (rc=$rc out=$out)" ;; esac
csw=$(sed -n 's/^STATUSES="\(.*\)"$/\1/p' "$CS"); lw=$(sed -n 's/^STATUSES="\(.*\)"$/\1/p' "$LINT")
[ -n "$csw" ] && is "lint: its status words are card-status.sh's" "$lw" "$csw" || bad "lint: no STATUSES line in card-status.sh"

# --- task-runner: one parser, card-status.sh --list -------------------------------------------------------------------------
fixture > "$I"
is "card-status --list: card 1, 02, 03 and 100 with their cells" "$(bash "$CS" --index "$I" --list | tr '\t' '=' | tr '\n' ';')" \
  "1=done (abc1234) — landed;02=parked (split: 100);03=skipped;100=pending;"
SENT="$R/.cc-artifacts/task-runner/active-run.json"; mkdir -p "$R/.cc-artifacts/task-runner/rv" "$R/.cc-artifacts/task-runner/rt" "$R/.cc-artifacts/task-runner/nc" "$R/.cc-artifacts/task-runner/bg"
jq -cn --arg b "$BR" --arg s "$START" --arg i "$REL/00-INDEX.md" '{slug:"fixture",branch:$b,start_sha:$s,base:$s,index_path:$i,session_id:"q"}' > "$SENT"
touch -t 200001010000 "$SENT"
ann=$(jq -cn --arg c "$R" '{hook_event_name:"SessionStart",source:"startup",cwd:$c,session_id:"q"}' | bash "$ANN" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext // empty')
open=$(printf '%s' "$ann" | sed -n 's/.* \([0-9][0-9]*\) of \([0-9][0-9]*\) cards still open.*/\1 \2/p')
is "announce: counts the 4 card rows" "${open#* }" "4"
[ "${open% *}" -ge 1 ] 2>/dev/null && ok "announce: counts card 100 open" || bad "announce: card 100 open (got: $ann)"
printf '{"allow":["src/d.ts"],"task":"100"}' > "$R/.cc-artifacts/task-runner/scope-100.json"
sc=$(jq -cn --arg c "$R" --arg f "$R/other.js" '{hook_event_name:"PostToolUse",session_id:"q",cwd:$c,tool_name:"Edit",tool_input:{file_path:$f}}' | bash "$SCOPE" 2>/dev/null)
case "$sc" in *'other.js was edited but is NOT among the files card 100 declared'*) ok "scope: card 100 is open, so the run is live and the stray edit is named" ;;
  *) bad "scope: card 100 open (got: ${sc:-<silent>})" ;; esac
said=""; last=""
for n in $(seq 1 12); do
  o=$(jq -cn --arg c "$R" '{session_id:"spawn-fixture",tool_name:"Agent",cwd:$c,tool_input:{}}' | CC_SPAWN_CAP=1 bash "$SPAWN" 2>/dev/null)
  [ -n "$o" ] && { said="$said $n"; last=$o; }
done
case "$said|$last" in ' 12|'*"(4 cards in $REL/00-INDEX.md, about 12 dispatches"*) ok "spawn-cap: plans 4 cards, first notice at dispatch 12" ;;
  *) bad "spawn-cap: 4 cards (notices at:$said; last: $last)" ;; esac
cov=$(bash "$COV" --index "$I" 2>&1); crc=$?
case "$crc|$cov" in 1\|*'missing: 2. The hundredth thing works — no covering card is done (100 pending)'*)
  printf '%s' "$cov" | grep -qE 'has no card row|^missing: 1\.|^partial: 1\.' && bad "coverage-close: a card row it should see (got: $cov)" \
    || ok "coverage-close: card 1 done, card 100 pending, each a row" ;;
  *) bad "coverage-close (rc=$crc out=$cov)" ;; esac
pk=$(bash "$PARK" --index "$I" 2>&1); prc=$?
is "park-check: the split's child 100 is a card row" "$prc|$pk" "0|"
ovl=$(bash "$OVL" --index "$I" 2>&1)
is "plan-overlap: milestones A and B, as the lint names them, and no order for B without its Cards: line" \
  "$(printf '%s\n' "$ovl" | sed -n 's/^milestone \([^:]*\):.*/\1/p; s/^\(after:.*\)/\1/p' | tr '\n' ' ')" "A B "
exact > "$I"
is "plan-overlap: with B's Cards: line, B is ordered after A (card 100 needs card 02)" "$(bash "$OVL" --index "$I" 2>&1 | grep '^after:')" "after: B needs A merged first"

# what `skipped` counts as is an open decision: each reader's reading is printed, not asserted
fixture > "$I"
case "${open% *}" in 1) note "skipped: announce and scope count card 03 closed" ;; 2) note "skipped: announce counts card 03 open" ;; esac
printf '%s' "$cov" | grep -q '^missing: 3\.' && note "skipped: coverage-close counts card 03 not done"
printf '%s' "$pk" | grep -q 'card 03' || note "skipped: park-check does not look at card 03"

# --- candor clause 4 and overseer dispatch check read the same markers ------------------------------------------------------
printf '{"head":"%s","cards_total":4,"cards_done":2,"cards_parked":2}' "$HEAD" > "$R/.cc-artifacts/task-runner/gate-pass.json"
printf '{}' > "$R/.cc-artifacts/task-runner/rv/range-$H12.json"
printf '{"head":"%s","verdict":"covered"}' "$HEAD" > "$R/.cc-artifacts/task-runner/bg/bg-$HEAD.json"
TP="$T/t.jsonl"; { jq -cn '{type:"user",message:{content:"run the cards"}}'; jq -cn '{type:"assistant",message:{content:[{type:"text",text:"All cards done."}]}}'; } > "$TP"
candor() { # -> "range=<0|1> boost=<0|1>"
  local o; o=$(jq -cn --arg c "$R" --arg t "$TP" '{hook_event_name:"Stop",session_id:"q",transcript_path:$t,cwd:$c,stop_hook_active:false}' | bash "$GATE" 2>&1)
  rm -rf "$R/.cc-artifacts/candor"
  printf 'range=%s boost=%s' "$(case "$o" in *"RT-LENS: teeth-$H12"*) echo 1 ;; *'have a review recorded'*) echo 0 ;; *) echo '?' ;; esac)" \
    "$(case "$o" in *'red-team panel is short'*) echo 1 ;; *) echo 0 ;; esac)"
}
export OVERSEER_ROOT="$R"
bash "$PROG" init --goal g --slug g >/dev/null 2>&1; bash "$PROG" milestone add --id m1 --title t --branch b --rigour adversarial >/dev/null 2>&1
printf 'MODEL: opus\nTOUCH ONLY src/\nVERIFY: make test\n' > "$T/p.md"
overseer() { # -> "found=<0|1> boost=<0|1>"
  local o; touch "$I"; o=$(bash "$PROG" dispatch check "$T/p.md" --milestone m1 2>&1)
  printf 'found=%s boost=%s' "$(case "$o" in *'briefed to taskmaster'*) echo 0 ;; *) echo 1 ;; esac)" \
    "$(case "$o" in *'carries no Ultra: marker'*) echo 0 ;; *) echo 1 ;; esac)"
}
fixture > "$I"
is "candor: Verify: range is read, the lowercase goal: true is no boost" "$(candor)" "range=1 boost=0"
is "overseer: finds the index by Milestone: m1 past line 5, reads no boost either" "$(overseer)" "found=1 boost=0"
exact > "$I"
is "candor: Goal: true is a boost" "$(candor)" "range=1 boost=1"
is "overseer: Goal: true is a boost" "$(overseer)" "found=1 boost=1"
below > "$I"
is "candor: markers under the card table are not read" "$(candor)" "range=0 boost=0"
is "overseer: a Goal: line under the card table is not read" "$(overseer)" "found=1 boost=0"

# --- the doc lines the grammar settled ---------------------------------------------------------------------------------------
doc() { # <name> <file> <fixed string> [absent]
  if [ "${4:-}" = absent ]; then grep -qF -- "$3" "$2" && bad "$1 ($2 still says: $3)" || ok "$1"
  else grep -qF -- "$3" "$2" && ok "$1" || bad "$1 ($2 lacks: $3)"; fi
}
doc "task-execution marks a dependency-blocked card blocked, card-status's word" "$TR/skills/task-execution/SKILL.md" 'marked blocked-by' absent
doc "range-verify no longer says a plain run never has the line" "$PL/overseer/skills/overseer/references/range-verify.md" 'A plain' absent
doc "range-verify names /task-runner:run as a writer of the line" "$PL/overseer/skills/overseer/references/range-verify.md" '`/task-runner:run` writes it'
doc "candor's range wording is per run, not per milestone" "$GATE" 'per milestone' absent
doc "the spec header carries the brief's markers, so a cards session without the brief keeps them" "$TM/commands/task.md" 'the brief'"'"'s `Verify: range`, `Milestone: <id>` and `Tracks: true` lines'
doc "the handoff adds --tracks under Tracks: true" "$TM/commands/task.md" 'index carries `Tracks: true`'
doc "grill says how an overseer brief's acceptance lines enter the ledger" "$TM/skills/grill/SKILL.md" 'An overseer brief'
doc "the overseer brief carries Milestone: <id>" "$PL/overseer/skills/overseer/references/dispatch-prompts.md" 'Milestone: <id>'
doc "index-markers names task-runner's run as a writer of Verify: range" "$TM/skills/task-cards/references/index-markers.md" 'also writes it'

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
