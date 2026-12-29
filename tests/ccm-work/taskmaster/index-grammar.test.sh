#!/usr/bin/env bash
# index-grammar.test.sh — one fixture 00-INDEX.md (card 100, a `| 1 |` row, a skipped row, a lowercase `goal: true`, a milestone with no Cards: line) fed to index-lint.sh and to every script that reads an index: ccm-work's card-status, announce, scope, spawn-cap, coverage-close, park-check and plan-overlap, ccm-guard's gate.sh and ccm-work's parts/overseer/scripts/program.sh; fails when two read it differently. Its variants hold what the lint FAILs and the readers miss or misread: merged, complete(d) and ✅ status words, a second card table, a headerless table, a \| in a cell, an empty or absent card table, a split child on no Cards: line, a bold marker, an Ultra: beside a boost=off Goal:; a milestone's track Status: line changes no reader. Also: the lint's status words against card-status.sh's, the doc lines the grammar settled, and how a headless grill takes a design doc and an approach pick.
# Misses: readers that are prose (ccm-work's run, a model resuming), skill-router and brain, a sibling plugin absent from an install (it runs on the repo's copies); a doc line it greps is a mention, not proof a model follows it.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/__tests__/index-grammar.test.sh
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_CODE_SESSION_ID CC_REMIND CC_SPAWN_CAP CC_CANDOR_GATE \
  TASK_RUNNER_STOP_GATE CC_EVIDENCE_GATE CC_COVERAGE_GATE CC_LOCKFILE_GATE OVERSEER_PREAMBLE
here=$(cd "$(dirname "$0")" && pwd)
TM=$(cd "$here/../.." && pwd); PL=$(cd "$here/../../../../plugins" && pwd)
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
is "ccm-guard: its status words are card-status.sh's" "$(sed -n 's/^IDX_STATUSES="\(.*\)"$/\1/p' "$GATE")" "$csw"
tow=$(sed -n 's/^- `Status: \([a-z]*\).*/\1/p' "$TR/skills/track-orchestration/SKILL.md" | tr '\n' ' '); mw=$(sed -n 's/^MSTATES="\(.*\)"$/\1/p' "$LINT")
[ -n "$tow" ] && is "lint: its track states are track-orchestration's Status: lines" "$mw " "$tow" || bad "lint: no Status: bullets in track-orchestration SKILL.md"

# --- ccm-work: one parser, card-status.sh --list -------------------------------------------------------------------------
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
is "park-check: the split's child 100 is a card row, and the skipped card 03 is listed for the report" "$prc|$pk" "0|skipped: card 03 — skipped"
ovl=$(bash "$OVL" --index "$I" 2>&1)
is "plan-overlap: milestones A and B, as the lint names them, and no order for B without its Cards: line" \
  "$(printf '%s\n' "$ovl" | sed -n 's/^milestone \([^:]*\):.*/\1/p; s/^\(after:.*\)/\1/p' | tr '\n' ' ')" "A B "
exact > "$I"
is "plan-overlap: with B's Cards: line, B is ordered after A (card 100 needs card 02)" "$(bash "$OVL" --index "$I" 2>&1 | grep '^after:')" "after: B needs A merged first"

# A skipped card is closed but not delivered: progress and the close count it finished,
#   coverage-close keeps its criterion undelivered, and the closing report names it (park-check lists it, candor holds the report).
fixture > "$I"
is "announce: the skipped card 03 counts closed, so card 100 alone is open" "${open% *}" "1"
printf '%s' "$cov" | grep -qF 'missing: 3. The third thing works — no covering card is done (03 skipped)' \
  && ok "coverage-close: card 03's criterion is not delivered" || bad "coverage-close: skipped card 03 (got: $cov)"
fixture | sed 's/| 100 | Hundredth | 02 | backend | B | pending |/| 100 | Hundredth | 02 | backend | B | done |/' > "$I"
sc=$(jq -cn --arg c "$R" --arg f "$R/other.js" '{hook_event_name:"PostToolUse",session_id:"q",cwd:$c,tool_name:"Edit",tool_input:{file_path:$f}}' | bash "$SCOPE" 2>/dev/null)
is "scope: with card 100 done the run is finished, the skipped card 03 closed" "$sc" ""

# --- candor clause 4 and ccm-work dispatch check read the same markers ------------------------------------------------------
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":4,"cards_done":2,"cards_parked":1,"cards_skipped":1}' "$HEAD" > "$R/.cc-artifacts/task-runner/gate-pass.json"
printf '{}' > "$R/.cc-artifacts/task-runner/rv/range-$H12.json"
printf '{"head":"%s","verdict":"covered"}' "$HEAD" > "$R/.cc-artifacts/task-runner/bg/bg-$HEAD.json"
TP="$T/t.jsonl"; { jq -cn '{type:"user",message:{content:"run the cards"}}'; jq -cn '{type:"assistant",message:{content:[{type:"text",text:"All cards done."}]}}'; } > "$TP"
candor_out() { # [transcript] -> ccm-guard's whole output for a Stop, card 100 closed first (the pass holds 2 done of 4, as the index then does)
  sed 's/| 100 | Hundredth | 02 | backend | B | pending |/| 100 | Hundredth | 02 | backend | B | done |/' "$I" > "$T/closed.md" && cat "$T/closed.md" > "$I"
  jq -cn --arg c "$R" --arg t "${1:-$TP}" '{hook_event_name:"Stop",session_id:"q",transcript_path:$t,cwd:$c,stop_hook_active:false}' | bash "$GATE" 2>&1
  rm -rf "$R/.cc-artifacts/candor"
}
candor() { # -> "range=<0|1> boost=<0|1>"
  local o; o=$(candor_out)
  printf 'range=%s boost=%s' "$(case "$o" in (*"RT-LENS: teeth-$H12"*) echo 1 ;; (*'have a review recorded'*) echo 0 ;; (*) echo '?' ;; esac)" \
    "$(case "$o" in (*'red-team panel is short'*) echo 1 ;; (*) echo 0 ;; esac)"
}
export OVERSEER_ROOT="$R"
bash "$PROG" init --goal g --slug g >/dev/null 2>&1; bash "$PROG" milestone add --id m1 --title t --branch b --rigour adversarial >/dev/null 2>&1
printf 'MODEL: opus\nTOUCH ONLY src/\nVERIFY: make test\n' > "$T/p.md"
overseer() { # -> "found=<0|1> boost=<0|1>"
  local o; touch "$I"; o=$(bash "$PROG" dispatch check "$T/p.md" --milestone m1 2>&1)
  printf 'found=%s boost=%s' "$(case "$o" in (*'briefed to taskmaster'*) echo 0 ;; (*) echo 1 ;; esac)" \
    "$(case "$o" in (*'carries no Ultra: marker'*) echo 0 ;; (*) echo 1 ;; esac)"
}
fixture > "$I"
is "ccm-guard: Verify: range is read, the lowercase goal: true is no boost" "$(candor)" "range=1 boost=0"
is "ccm-work: finds the index by Milestone: m1 past line 5, reads no boost either" "$(overseer)" "found=1 boost=0"
exact > "$I"
is "ccm-guard: Goal: true is a boost" "$(candor)" "range=1 boost=1"
is "ccm-work: Goal: true is a boost" "$(overseer)" "found=1 boost=1"
below > "$I"
is "ccm-guard: markers under the card table are not read" "$(candor)" "range=0 boost=0"
is "ccm-work: a Goal: line under the card table is not read" "$(overseer)" "found=1 boost=0"
# CRLF line ends, the card table's header with no closing pipe: every reader reads the exact variant's rows and markers.
crlf() { exact | sed 's/| Parallel group | Status |$/| Parallel group | Status/' | awk '{ printf "%s\r\n", $0 }'; }
exact > "$T/lf.md"; lfcov=$(bash "$COV" --index "$T/lf.md" 2>&1; echo "rc=$?")
crlf > "$I"
out=$(bash "$LINT" --index "$I" 2>&1); rc=$?
is "lint: the exact variant with CRLF line ends and a pipe-less header is clean" "$rc|$out" "0|"
is "card-status --list: the same four cards and cells with CRLF line ends and a pipe-less header" \
  "$(bash "$CS" --index "$I" --list | tr '\t' '=' | tr '\n' ';')" "1=done (abc1234) — landed;02=parked (split: 100);03=skipped;100=pending;"
# Row 100 without its closing pipe: its CR ends the status cell itself, so only the write's restore keeps it.
awk '/^\| 100 / { sub(/ \|\r$/, "\r") } { print }' "$I" > "$T/w.md"; bash "$CS" --index "$T/w.md" --card 100 --to in_progress >/dev/null 2>&1
is "card-status --to: writes card 100's pipe-less CRLF row and keeps its CR" "$(grep -c "^| 100 .*| in_progress $(printf '\r')\$" "$T/w.md")" "1"
cp "$I" "$T/wp.md"; bash "$CS" --index "$T/wp.md" --card 100 --to in_progress >/dev/null 2>&1
is "card-status --to: writes card 100's piped CRLF row and keeps its CR" "$(grep -c "^| 100 .*| in_progress |$(printf '\r')\$" "$T/wp.md")" "1"
ann=$(jq -cn --arg c "$R" '{hook_event_name:"SessionStart",source:"startup",cwd:$c,session_id:"q"}' | bash "$ANN" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext // empty')
is "announce: the CRLF index has 1 of 4 cards open" "$(printf '%s' "$ann" | sed -n 's/.* \([0-9][0-9]*\) of \([0-9][0-9]*\) cards still open.*/\1 \2/p')" "1 4"
pk=$(bash "$PARK" --index "$I" 2>&1); prc=$?
is "park-check: the CRLF index lists the skipped card 03" "$prc|$pk" "0|skipped: card 03 — skipped"
is "coverage-close: the CRLF index reads as the LF one" "$(bash "$COV" --index "$I" 2>&1; echo "rc=$?")" "$lfcov"
exact | awk '{ printf "%s\r\n", $0 }' > "$T/crlf-piped.md"
is "coverage-close: a CRLF Coverage separator is no criterion" "$(bash "$COV" --index "$T/crlf-piped.md" 2>&1; echo "rc=$?")" "$lfcov"
exact | sed -e 's/^| Success criterion | Covered by |$/| Success criterion | Covered by/' -e '/^## Coverage/,$ s/^|---|---|$/|---|---/' > "$T/bare-cov.md"
is "coverage-close: a Coverage header and separator with no closing pipe read as the piped ones" "$(bash "$COV" --index "$T/bare-cov.md" 2>&1; echo "rc=$?")" "$lfcov"
is "ccm-guard: CRLF line ends read the same markers" "$(candor)" "range=1 boost=1"
case "$(candor_out)" in *'Name each skipped card'*'how: 03 '*) ok "ccm-guard: the CRLF index's skipped card 03 is owed in the report" ;;
  *) bad "ccm-guard: the CRLF index's skipped card 03 is owed in the report" ;; esac
is "ccm-work: CRLF line ends read the same markers" "$(overseer)" "found=1 boost=1"
crlf | sed 's/| 100 | Hundredth | 02 | backend | B | pending |/| 100 | Hundredth | 02 | backend | B | done |/' > "$I"
sc=$(jq -cn --arg c "$R" --arg f "$R/other.js" '{hook_event_name:"PostToolUse",session_id:"q",cwd:$c,tool_name:"Edit",tool_input:{file_path:$f}}' | bash "$SCOPE" 2>/dev/null)
is "scope: the CRLF index with every card closed is a finished run" "$sc" ""
fixture > "$I"
case "$(candor_out)" in *'Name each skipped card'*'how: 03 '*) ok "ccm-guard: the skipped card 03 is owed in the closing report" ;; *) bad "ccm-guard: the skipped card 03 is owed in the report" ;; esac
TP2="$T/t2.jsonl"; { jq -cn '{type:"user",message:{content:"run the cards"}}'; jq -cn '{type:"assistant",message:{content:[{type:"text",text:"Done. Skipped: card 03, the third thing (the user dropped it)."}]}}'; } > "$TP2"
case "$(candor_out "$TP2")" in *'Name each skipped card'*) bad "ccm-guard: a report naming card 03 still owes it" ;; *) ok "ccm-guard: a report naming the skipped card 03 owes nothing for it" ;; esac
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":4,"cards_done":1,"cards_parked":1}' "$HEAD" > "$R/.cc-artifacts/task-runner/gate-pass.json"
case "$(candor_out "$TP2")" in *'done=1 parked=1 skipped=0 total=4'*) ok "ccm-guard: counts that leave the skipped card out do not add up" ;; *) bad "ccm-guard: counts without cards_skipped" ;; esac
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":4,"cards_done":2,"cards_parked":1,"cards_skipped":1}' "$HEAD" > "$R/.cc-artifacts/task-runner/gate-pass.json"
case "$(candor_out "$TP2")" in *'add up'*) bad "ccm-guard: cards_skipped does not close the count" ;; *) ok "ccm-guard: cards_skipped counts the skipped card closed" ;; esac
# skipped-later is no status word (card-status.sh's word(): the word, whole, then nothing, a space, ( or :): candor counts no skipped card.
fixture | sed 's/| 03 | Third | 1 | backend | B | skipped |/| 03 | Third | 1 | backend | B | skipped-later |/' > "$I"
o=$(candor_out "$TP")
case "$o" in *'the index has 0 skipped of 4 cards'*) ok "ccm-guard: skipped-later is no skipped card, as card-status.sh reads it" ;;
  *) bad "ccm-guard: skipped-later read as skipped (got: $o)" ;; esac

# --- one vocabulary and one card table: what the lint FAILs, the readers miss or misread -----------------------------------------
# A word outside card-status.sh's STATUSES: the lint FAILs it, and coverage-close and park-check name it and count it not done.
for w in merged complete completed '✅' skipped-later; do
  for le in lf crlf; do
    if [ "$le" = lf ]; then exact; else crlf; fi | sed "s/| done (abc1234) — landed |/| $w |/" > "$I"
    l=$(bash "$LINT" --index "$I" 2>&1); lr=$?; c=$(bash "$COV" --index "$I" 2>&1); cr=$?; p=$(bash "$PARK" --index "$I" 2>&1); pr=$?
    case "$lr$cr$pr" in 211) ;; *) bad "status word $w ($le): exits lint=$lr coverage-close=$cr park-check=$pr, want 2 1 1"; continue ;; esac
    case "$l" in "index: status: card 1 (line 15): \"$w\" does not open"*) ;; *) bad "lint: $w ($le) (got: $l)"; continue ;; esac
    case "$c" in *"status: card 1: \"$w\" does not open"*"missing: 1. The first thing works — no covering card is done (1 $w)"*) ;; *) bad "coverage-close: $w ($le) (got: $c)"; continue ;; esac
    case "$p" in *"status: card 1: \"$w\" does not open"*) ok "status word $w ($le): the lint FAILs it, coverage-close and park-check name it, not done" ;; *) bad "park-check: $w ($le) (got: $p)" ;; esac
  done
done
# The character after a status word: index-lint.sh's word() and card-status.sh's (the one classifier every task-runner reader
#   calls, --list --words) take a word only when nothing, a space, ( or : follows it, so a word glued to more text is none.
for w in doneish done-later parked-later; do
  exact | sed "s/| done (abc1234) — landed |/| $w |/" > "$I"
  l=$(bash "$LINT" --index "$I" 2>&1); lr=$?; cw=$(bash "$CS" --index "$I" --list --words | grep '^1	')
  c=$(bash "$COV" --index "$I" 2>&1); p=$(bash "$PARK" --index "$I" 2>&1)
  case "$lr|$l" in "2|index: status: card 1 (line 15): \"$w\" does not open"*) ;; *) bad "lint: $w (rc=$lr got: $l)"; continue ;; esac
  [ "$cw" = "$(printf '1\t-\t%s' "$w")" ] || { bad "card-status --list --words: $w (got: $cw)"; continue; }
  case "$c$p" in *"status: card 1: \"$w\" does not open"*"status: card 1: \"$w\" does not open"*) ok "status word $w: the lint FAILs it, card-status reads no word, coverage-close and park-check name it" ;;
    *) bad "readers: $w (coverage-close: $c | park-check: $p)" ;; esac
done
# A milestone's Status: line holds the --tracks orchestrator's state; no reader of the card table sees it.
exact > "$SET/plain.md"; exact | sed '/^Cards: 1, 02/a\
Status: merged (abc1234)' > "$I"
is "lint: a milestone's Status: merged line is clean" "$(bash "$LINT" --index "$I" 2>&1; echo "rc=$?")" "rc=0"
is "readers: a milestone's Status: line changes no card, coverage, park or plan reading" \
  "$(bash "$CS" --index "$I" --list; bash "$COV" --index "$I" 2>&1; bash "$PARK" --index "$I" 2>&1; bash "$OVL" --index "$I" 2>&1)" \
  "$(bash "$CS" --index "$SET/plain.md" --list; bash "$COV" --index "$SET/plain.md" 2>&1; bash "$PARK" --index "$SET/plain.md" 2>&1; bash "$OVL" --index "$SET/plain.md" 2>&1)"
# A ## Pipeline section: the lint takes it, and no reader sees it.
{ exact; printf '\n## Pipeline\n\n- scout: ran — 9 CLEAR rows\n- questions: ran — 2 rounds, 7 questions\n- red-team: skipped — one-file change\n- coverage: ran — 1 GAP fixed\n- lints: ran — 4 cards, 0 FAIL\n'; } > "$I"
is "lint: a ## Pipeline section is clean" "$(bash "$LINT" --index "$I" 2>&1; echo "rc=$?")" "rc=0"
is "readers: a ## Pipeline section changes no card, coverage, park or plan reading" \
  "$(bash "$CS" --index "$I" --list; bash "$COV" --index "$I" 2>&1; bash "$PARK" --index "$I" 2>&1; bash "$OVL" --index "$I" 2>&1)" \
  "$(bash "$CS" --index "$SET/plain.md" --list; bash "$COV" --index "$SET/plain.md" 2>&1; bash "$PARK" --index "$SET/plain.md" 2>&1; bash "$OVL" --index "$SET/plain.md" 2>&1)"
# The reader of a card's <criterion ref>: card-read.sh's (card-set-lint) and coverage-close.sh's are one text.
fn() { sed -n '/^card_criterion_refs() {$/,/^}$/p' "$1"; }
[ -n "$(fn "$COV")" ] && is "card_criterion_refs: card-read.sh's and coverage-close.sh's are the same" "$(fn "$TM/scripts/card-read.sh")" "$(fn "$COV")" || bad "card_criterion_refs: none in coverage-close.sh"
rm -f "$SET/plain.md"
# One card table: the lint FAILs a second, and the readers read the first only.
exact | sed -e '/^## Coverage/i\
| Card | Status |\
|---|---|\
| 101 | done |\
' -e '/^| 3. The third thing works/a\
| 4. The extra thing works | 101 |' > "$I"
case "$(bash "$LINT" --index "$I" 2>&1)" in "index: card-table-twice: a second card table at line"*) ok "lint: a second card table FAILs" ;; *) bad "lint: a second card table" ;; esac
is "card-status --list: the second table's card 101 is no card" "$(bash "$CS" --index "$I" --list | cut -f1 | tr '\n' ' ')" "1 02 03 100 "
case "$(bash "$COV" --index "$I" 2>&1)" in *'missing: 4. The extra thing works — no covering card is done (101 has no card row)'*) ok "coverage-close: card 101 of the second table has no card row" ;; *) bad "coverage-close: second card table" ;; esac
is "park-check: the second table's card is not read, the first table's skipped card is" "$(bash "$PARK" --index "$I" 2>&1; echo "rc=$?")" "skipped: card 03 — skipped
rc=0"
# A headerless table after the card table: the lint FAILs its card-like row, which no reader sees.
for le in lf crlf; do
  if [ "$le" = lf ]; then exact; else crlf; fi | sed '/^| 100 |/a\
\
| 7 | Seventh | none | backend | B | done |' > "$I"
  case "$(bash "$LINT" --index "$I" 2>&1)" in "index: stray-row: line 20 \"| 7 | Seventh"*) ok "lint: a headerless table's card row FAILs ($le)" ;; *) bad "lint: headerless table ($le)" ;; esac
  is "card-status --list: the headerless table's card 7 is no card ($le)" "$(bash "$CS" --index "$I" --list | cut -f1 | tr '\n' ' ')" "1 02 03 100 "
done
# A \| in a cell: every reader splits there, so card 03's Status column reads the cell after it.
exact | sed 's/| 03 | Third |/| 03 | Third a\\|b |/' > "$I"
case "$(bash "$LINT" --index "$I" 2>&1)" in "index: pipe-escape: card 03 (line 17)"*) ok "lint: a \\| in a card row FAILs" ;; *) bad "lint: \\| in a card row" ;; esac
is "card-status --list: the \\| moves card 03's status to the next cell" "$(bash "$CS" --index "$I" --list | grep '^03' | cut -f2)" "B"
# An empty card table, and none: the lint FAILs both, and coverage-close and park-check stop (exit 3) on both.
exact | sed -e '/^| [0-9]* | [A-Z]/d' -e '/^### Milestone A/,/^Cards: 03, 100/d' > "$I"
is "lint: an empty card table FAILs, nothing else" "$(bash "$LINT" --index "$I" 2>&1 | sed 's/(line [0-9]*)/(line N)/')" "index: card-rows: the card table (line N) has no card rows; ccm-work's parts/task-runner/scripts/coverage-close.sh and park-check.sh stop on it (exit 3)"
is "readers: an empty card table lists nothing, and coverage-close and park-check exit 3 naming it" \
  "$(bash "$CS" --index "$I" --list; echo "cs=$?"; bash "$COV" --index "$I" 2>&1 >/dev/null; echo "cov=$?"; bash "$PARK" --index "$I" 2>&1; echo "park=$?")" \
  "cs=0
coverage-close: the card table has no numbered card rows
cov=3
park-check: the card table has no numbered card rows
park=3"
exact | sed -e '/^| Card |/,/^$/d' > "$I"
is "lint: no card table FAILs, nothing else" "$(bash "$LINT" --index "$I" 2>&1)" "index: no-card-table: no table names a Card (or #) column and a Status column; ccm-work reads card rows only from one"
is "readers: no card table, and coverage-close and park-check exit 3 naming it" \
  "$(bash "$COV" --index "$I" 2>&1 >/dev/null; echo "cov=$?"; bash "$PARK" --index "$I" 2>&1; echo "park=$?")" \
  "coverage-close: no card table with a Status column
cov=3
park-check: no card table with a Status column
park=3"
# A split child appended to the card table but to no Cards: line: the lint and park-check both name it.
exact | sed 's/^Cards: 03, 100$/Cards: 03/' > "$I"
case "$(bash "$LINT" --index "$I" 2>&1)" in *"index: milestone-orphan: card 100"*) ok "lint: the split child 100 on no Cards: line is an orphan" ;; *) bad "lint: split child orphan" ;; esac
is "park-check: the split child 100 on no Cards: line is named, with its parent's milestone" "$(bash "$PARK" --index "$I" 2>&1; echo "rc=$?")" \
  "split-orphan: card 02's child 100 is on no milestone's Cards: line, so plan-overlap.sh and --tracks never see it; add it to the Cards: line of milestone A, where card 02 is
skipped: card 03 — skipped
rc=1"
# A bold marker is read by no reader, and the lint names it; an Ultra: line beside a boost=off Goal: line is a boost to every reader.
exact | sed 's/^Verify: range/**Verify:** range/' > "$I"
case "$(bash "$LINT" --index "$I" 2>&1)" in 'index: marker: line 10 "**Verify:** range"'*) ok "lint: a bold Verify: marker FAILs" ;; *) bad "lint: bold marker" ;; esac
is "ccm-guard: a bold Verify: marker is not read" "$(candor)" "range=0 boost=1"
exact | sed -e 's/^Goal: true.*/Goal: true (boost=off) — lean/' -e '/^Goal: true/i\
Ultra: true (model=auto, effort=xhigh)' > "$I"
case "$(bash "$LINT" --index "$I" 2>&1)" in "index: marker-conflict: line 9 \"Ultra: true"*) ok "lint: Ultra: beside a boost=off Goal: FAILs" ;; *) bad "lint: Ultra beside boost=off" ;; esac
is "candor and ccm-work: the Ultra: line makes it a boost" "$(candor) $(overseer)" "range=1 boost=1 found=1 boost=1"

# --- the doc lines the grammar settled ---------------------------------------------------------------------------------------
doc() { # <name> <file, or a directory searched whole but for its CHANGELOG.md> <fixed string> [absent]
  # -L: a part's skills/, commands/ and agents/ hold links, which grep -r passes over.
  if [ "${4:-}" = absent ]; then find -L "$2" -type f ! -name CHANGELOG.md -exec cat {} + | grep -qF -- "$3" && bad "$1 ($2 still says: $3)" || ok "$1"
  else find -L "$2" -type f ! -name CHANGELOG.md -exec cat {} + | grep -qF -- "$3" && ok "$1" || bad "$1 ($2 lacks: $3)"; fi
}
doc "task-execution marks a dependency-blocked card blocked, card-status's word" "$TR/skills/task-execution/SKILL.md" 'marked blocked-by' absent
doc "task-execution: skipped is closed, not delivered" "$TR/skills/task-execution/SKILL.md" 'closed, so progress and the close count it finished, but not delivered'
doc "run-close.md: the report names each skipped card on its own line" "$TR/skills/task-execution/references/run-close.md" 'each skipped card on its own line, `Skipped: <id> — <why>`'
doc "ccm-work: no page keeps the Skipped: block form" "$TR" 'in the block under a `Skipped:` label' absent
doc "task-execution: one line per skipped card" "$TR/skills/task-execution/SKILL.md" 'one line per skipped card, `Skipped: <id> — <why>`'
doc "task-runner owns the range procedure" "$TR/skills/task-execution/references/range-verification.md" '## At close (once per run)'
doc "task-execution points at its own range procedure" "$TR/skills/task-execution/SKILL.md" 'Procedure: `references/range-verification.md`.'
doc "range-verify points at ccm-work's procedure" "$PL/overseer/skills/overseer/references/range-verify.md" '`references/range-verification.md`'
doc "range-verify restates no procedure" "$PL/overseer/skills/overseer/references/range-verify.md" '## At close' absent
doc "range-verify no longer says a plain run never has the line" "$PL/overseer/skills/overseer/references/range-verify.md" 'A plain' absent
doc "range-verify: on an index without the line /ccm-work:run asks, range or per card" "$PL/overseer/skills/overseer/references/range-verify.md" 'on any other index `/ccm-work:run` asks the user, range or'
doc "ccm-guard's range wording is per run, not per milestone" "$GATE" 'per milestone' absent
doc "the spec header carries the brief's markers, so a cards session without the brief keeps them" "$TM/commands/task.md" 'the brief'"'"'s `Verify: range`, `Milestone: <id>` and `Tracks: true` lines'
doc "the handoff adds --tracks under Tracks: true" "$TM/commands/task.md" 'index carries `Tracks: true`'
doc "grill says how an overseer brief's acceptance lines enter the ledger" "$TM/skills/grill/SKILL.md" 'An overseer brief'
doc "grill asks each choice of a design doc nobody approved, as an UNKNOWN row" "$TM/skills/grill/SKILL.md" 'choices is an UNKNOWN row, asked with the doc'"'"'s version as one option'
doc "approach-deliberation hands a headless taskmaster round its options as an UNKNOWN row and stops" "$PL/approaches/skills/approach-deliberation/SKILL.md" 'hand them back as an UNKNOWN row), and stop'
doc "the overseer brief carries Milestone: <id>" "$PL/overseer/skills/overseer/references/dispatch-prompts.md" 'Milestone: <id>'
doc "index-markers names ccm-work's run as a writer of Verify: range" "$TM/skills/task-cards/references/index-markers.md" 'also writes it'
doc "ccm-work: no page still skips the review-mode question on any Verify: line" "$TR" 'whose index has no `Verify:` line' absent
doc "run-start.md: the user picks the review mode, range or per card" "$TR/skills/task-execution/references/run-start.md" '## Review mode — range or per card, the user'"'"'s pick'
doc "run-start.md: only the exact Verify: range line is read as range mode" "$TR/skills/task-execution/references/run-start.md" 'is not read, since ccm-guard'"'"'s clause 4 reads only the'
doc "task-execution: a run ends when every task is done, parked or skipped" "$TR/skills/task-execution/SKILL.md" 'When every task is done, parked or skipped'
doc "/ccm-work:run closes when every card is done, parked or skipped" "$TR/commands/run.md" 'when every card is done, parked or skipped'

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
