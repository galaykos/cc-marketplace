#!/usr/bin/env bash
# Harness for index-lint.sh: a clean index (card 100, a `| 1 |` row, every marker, two milestones, ## Coverage) exits 0, each one-line change
#   draws exactly the reason that names it (flags_crlf: on CRLF too), prose and a milestone's Verify: or Status: line stay silent; a failed awk exits 4.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/index-lint.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
L="$here/../index-lint.sh"
[ -x "$L" ] || { printf 'FAIL: index-lint.sh not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
I="$T/00-INDEX.md"
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

clean() {
  cat <<'EOF'
# Cards — refunds
Spec: .cc-artifacts/taskmaster/specs/2026-12-07-refunds.md

## Upgraded statement

> Goal: refunds never go negative, quoted, so not a marker

Ultra: true (model=auto, effort=xhigh)
Goal: true (model=auto, effort=xhigh) — requires task-runner ≥0.11.0
Verify: range
Milestone: m1
Tracks: true

| Card | Title | Depends on | Agent | Parallel group | Status |
|---|---|---|---|---|---|
| 1 | One | none | backend | A | done (abc1234) — landed |
| 02 | Two | 1 | backend | A | parked (evidence: suite red at x.test.ts:4) |
| 03 | Three | 1 | backend | B | Blocked — by 02 |
| 100 | Hundred | 02 | backend | B | pending |

### Milestone A — first half
Files: src/a.ts, src/b/
Cards: 1, 02

### Milestone B — second half
Files: src/c.ts
Verify: npm test -- refunds
Cards: 03, 100

## Coverage

| Success criterion | Covered by |
|---|---|
| 1. A refund never goes negative | 1, 100 |
EOF
}
lint() { out=$(bash "$L" --index "$I" 2>&1); rc=$?; }
# flags <name> <reason> <detail> <sed program>: the clean index with one change exits 2 with exactly one line, that reason, holding detail.
# check <name> <reason> <detail>: the last lint exited 2 with exactly one line, that reason, holding detail.
check() {
  if [ "$rc" = 2 ] && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] && printf '%s' "$out" | grep -qF -- "index: $2: " && printf '%s' "$out" | grep -qF -- "$3"; then ok "$1"
  else bad "$1 (rc=$rc out=$out)"; fi
}
flags() { clean | sed -e "$4" > "$I"; lint; check "$@"; }
# flags_crlf: flags on the changed index written with CRLF line ends, as Windows editors save it.
flags_crlf() { clean | sed -e "$4" | awk '{ printf "%s\r\n", $0 }' > "$I"; lint; check "$1 (CRLF)" "$2" "$3"; }
silent() { # <name> <sed program>
  clean | sed -e "$2" > "$I"; lint
  if [ "$rc" = 0 ] && [ -z "$out" ]; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}

silent "the clean index exits 0 and prints nothing" ''
silent "an index with no marker, milestone or Coverage section is clean" '/^Ultra:/d; /^Goal:/d; /^Verify: range/d; /^Milestone:/d; /^Tracks:/d; /^###/,$d'
silent "a status word in another case reads as that word" 's/| done (abc1234)/| DONE (abc1234)/'

flags "a lowercase marker is not read" marker '"goal: true (boost=off)"' 's/^Goal: true.*/goal: true (boost=off)/'
flags "an indented marker is not read" marker '"  Verify: range"' 's/^Verify: range/  Verify: range/'
flags "a bulleted marker is not read" marker '"- Ultra: true' 's/^Ultra: true/- Ultra: true/'
flags "a Verify: line with another value is not a marker" marker '"Verify: per-card"' 's/^Verify: range/Verify: per-card/'
flags "prose opening Goal: in the header is read as an attempted marker" marker 'quote it with "> "' 's/^Goal: true.*/Goal: refunds never go negative/'
flags "a Milestone: marker holds one token" marker '"Milestone: m1 — refunds"' 's/^Milestone: m1/Milestone: m1 — refunds/'
flags "a marker below the first table is not read" marker-place '"Verify: range" sits below the first table (line 14)' '/^## Coverage/i\
Verify: range\
'
flags "a lowercase marker below the first table is named" marker-place '"ultra: true (model=auto, effort=xhigh)" sits below' '/^## Coverage/i\
ultra: true (model=auto, effort=xhigh)\
'
flags "an indented marker below the first table is named" marker-place '"  Ultra: true" sits below' '/^## Coverage/i\
\  Ultra: true\
'
flags "a marker with no space after its colon below the first table is named" marker-place '"Ultra:true" sits below' '/^## Coverage/i\
Ultra:true\
'
flags "a bulleted marker below the first table is named" marker-place '"- Ultra: true" sits below' '/^## Coverage/i\
- Ultra: true\
'
silent "a marker-like line with another value below the first table is silent" '/^## Coverage/i\
Ultra: false\
'

flags "a card cell that is not a number is no card" card-id 'line 20: "04a"' '/^| 100 |/a\
| 04a | Extra | none | backend | B | pending |'
flags "01 and 1 are the same card" card-dup 'card 01 (line 20) repeats card 1 (line 16)' '/^| 100 |/a\
| 01 | Again | none | backend | B | pending |'
flags "a status outside the vocabulary" status 'card 03 (line 18): "todo"' 's/Blocked — by 02/todo/'
flags "in progress is not in_progress" status '"in progress"' 's/Blocked — by 02/in progress/'
flags "blocked-by is not blocked" status '"blocked-by 02"' 's/Blocked — by 02/blocked-by 02/'
flags "an empty status cell" status 'card 03 (line 18): ""' 's/Blocked — by 02//'
flags "a check mark is not done" status '"✅"' 's/Blocked — by 02/✅/'
flags "complete is not done" status '"complete"' 's/Blocked — by 02/complete/'
flags "completed is not done" status '"completed (abc1234)"' 's/Blocked — by 02/completed (abc1234)/'
flags "merged is a track state, not a card status" status '"merged (abc1234)"' 's/Blocked — by 02/merged (abc1234)/'
flags "queued is a track state, not a card status" status '"queued"' 's/Blocked — by 02/queued/'
flags "running(worktree) is a track state, not a card status" status '"running(worktree)"' 's/Blocked — by 02/running(worktree)/'
flags_crlf "merged is a track state, not a card status" status '"merged"' 's/Blocked — by 02/merged/'

flags "a \\| in a card row moves its Status column" pipe-escape 'card 03 (line 18)' 's/| 03 | Three |/| 03 | Three a\\|b |/'
flags_crlf "a \\| in a card row moves its Status column" pipe-escape 'card 03 (line 18)' 's/| 03 | Three |/| 03 | Three a\\|b |/'
flags "a \\| in a Coverage row moves its Covered by column" pipe-escape 'line 34' 's/| 1. A refund never goes negative |/| 1. A refund a\\|b |/'
flags "a bare | in a card's title, in backticks, makes a cell too many" cell-count 'card 03 (line 18) has 7 cells where the header (line 14) has 6' 's/| 03 | Three |/| 03 | Three `a | b` |/'
flags_crlf "a bare | in a card's title, in backticks, makes a cell too many" cell-count 'card 03 (line 18) has 7 cells where the header (line 14) has 6' 's/| 03 | Three |/| 03 | Three `a | b` |/'
flags "a bare | in a Coverage row makes a cell too many" cell-count 'has 3 cells where the ## Coverage header has 2' 's/| 1. A refund never goes negative |/| 1. `a | b` holds |/'
flags "a bare | before the Card column is named as a cell too many, not as a bad card id" cell-count 'line 18 "| a | b | 03 | x |' 's/^| Card | Title |/| Title | Card |/; s/^| 1 | One |/| One | 1 |/; s/^| 02 | Two |/| Two | 02 |/; s/^| 03 | Three | 1 |/| a | b | 03 | x |/; s/^| 100 | Hundred |/| Hundred | 100 |/; s/^Cards: 03, 100/Cards: 100/'
flags "text after a row's closing | is a cell too many, and the line says so" cell-count 'nothing after the closing | of the row' 's/Blocked — by 02 |$/Blocked — by 02 | <!-- late -->/'
silent "a card row with no closing | holds no cell too many" 's/Blocked — by 02 |$/Blocked — by 02/'
silent "a header with no closing | counts its cells alike" 's/| Parallel group | Status |$/| Parallel group | Status/'
silent "a row with blanks after its closing | holds no cell too many" 's/Blocked — by 02 |$/Blocked — by 02 |  /'
flags "a headerless pipe table after the card table: its card row is named" stray-row 'line 21 "| 7 | Seven' '/^| 100 |/a\
\
| 7 | Seven | none | backend | B | pending |'
flags_crlf "a headerless pipe table after the card table: its card row is named" stray-row 'line 21' '/^| 100 |/a\
\
| 7 | Seven | none | backend | B | pending |'
flags "an indented card row after the card table is named" stray-row 'line 21 "  | 7 | Seven' '/^| 100 |/a\
\
\  | 7 | Seven | none | backend | B | pending |'
flags "a numbered row in another table after the card table is named" stray-row 'line 32 "| 1 | 1, 02 |"' '/^## Coverage/i\
| Wave | Cards |\
|---|---|\
| 1 | 1, 02 |\
'
silent "a fenced example row below the card table is no card (a backtick fence)" '/^## Coverage/i\
```\
| 1 | example |\
```\
'
silent "a fenced example row below the card table is no card (a tilde fence)" '/^## Coverage/i\
~~~\
| 1 | example |\
~~~\
'
flags "a card-number row after a closed fence is named" stray-row 'line 33 "| 7 | x |"' '/^## Coverage/i\
```\
| 1 | example |\
```\
| 7 | x |\
'
silent "another table after the card table whose rows open with words is silent" '/^## Coverage/i\
| Wave | Cards |\
|---|---|\
| A | 1, 02 |\
'
flags "an empty card table" card-rows 'the card table (line 14) has no card rows' '16,19d; /^###/,$d'

flags "a second card table" card-table-twice 'a second card table at line 30; task-runner reads only the first (line 14)' '/^## Coverage/i\
| Card | Status |\
|---|---|\
| 101 | pending |\
'
flags "a table above the card table" first-table 'the first table (line 14) is not the card table (line 17)' '/^| Card |/i\
| Group | Cards |\
|---|---|\
'
flags "a card table with no Status column is no card table" no-card-table 'no table names a Card' 's/| Parallel group | Status |/| Parallel group | State |/'

flags "a bold marker in the header is not read" marker '"**Verify:** range"' 's/^Verify: range/**Verify:** range/'
flags "a colon-less marker in the header is not read" marker '"Tracks true"' 's/^Tracks: true/Tracks true/'
flags_crlf "a bold marker in the header is not read" marker '"**Verify:** range"' 's/^Verify: range/**Verify:** range/'
silent "a hand-set tier is well formed (task-runner's role-floors lever)" 's/^Ultra: true.*/Ultra: true (model=haiku)/'
silent "another tier with its effort is well formed" 's/^Ultra: true.*/Ultra: true (model=opus, effort=high)/'
silent "a bare Ultra: true carries no tier, which is well formed" 's/^Ultra: true.*/Ultra: true/'
flags "an Ultra: line holding boost=off is malformed" marker-form '"Ultra: true (boost=off)" is read as a boost marker but its tier is malformed' 's/^Ultra: true.*/Ultra: true (boost=off)/'
silent "a tier followed by an ASCII-hyphen note is well formed" 's/^Goal: true.*/Goal: true (model=auto, effort=xhigh) - requires task-runner 0.11.0/'
silent "a tier followed by another parenthesis is well formed" 's/^Ultra: true.*/Ultra: true (model=auto, effort=xhigh) (from brief)/'
flags "a parenthesis right after true that is no tier is malformed" marker-form '"Ultra: true (from brief)" is read as a boost marker but its tier is malformed' 's/^Ultra: true.*/Ultra: true (from brief)/'
flags "a misspelt tier key is malformed" marker-form '"Ultra: true (modle=opus)"' 's/^Ultra: true.*/Ultra: true (modle=opus)/'
silent "colon-less prose in the header with more after the word is silent" 's/^Spec:.*/Verify range of the refund table before merge./'
flags "a misspelt boost=off is read but malformed" marker-form '"Goal: true (boost=of)' 's/^Goal: true.*/Goal: true (boost=of) — lean/'
flags "a marker written twice" marker-dup 'line 11 repeats the Verify: range marker of line 10' '/^Verify: range/a\
Verify: range'
flags_crlf "a marker written twice" marker-dup 'line 11 repeats the Verify: range marker of line 10' '/^Verify: range/a\
Verify: range'
flags "one marker with two values" marker-conflict 'line 11 "Milestone: m1" and line 12 "Milestone: m2"' '/^Milestone: m1/a\
Milestone: m2'
flags "an Ultra: line beside a boost=off Goal: line" marker-conflict 'line 8 "Ultra: true (model=auto, effort=xhigh)" beside line 9 "Goal: true (boost=off)' 's/^Goal: true.*/Goal: true (boost=off) — requires task-runner ≥0.32.0/'
silent "a boost=off Goal: line with no Ultra: line is clean" '/^Ultra:/d; s/^Goal: true.*/Goal: true (boost=off) — requires task-runner ≥0.32.0/'
flags "a bold marker below the first table is named" marker-place '"**Ultra:** true (model=auto, effort=xhigh)" sits below' '/^## Coverage/i\
**Ultra:** true (model=auto, effort=xhigh)\
'
flags "a colon-less marker below the first table is named" marker-place '"Verify range" sits below' '/^## Coverage/i\
Verify range\
'
flags "a Goal: line with its note below the first table is named" marker-place '"Goal: true — hands-off" sits below' '/^## Coverage/i\
Goal: true — hands-off\
'
flags "a bulleted boost=off goal below the first table is named" marker-place '"- goal: true (boost=off)" sits below' '/^## Coverage/i\
- goal: true (boost=off)\
'
silent "a bulleted goal: true prose line below the first table is silent" '/^## Coverage/i\
- goal: true north for this set: refunds never go negative\
'

silent "a milestone's Status: line with a track state is clean" '/^Cards: 1, 02/a\
Status: running(worktree)'
silent "a milestone's Status: merged line with its sha is clean" '/^Cards: 03, 100/a\
Status: merged (abc1234)'
flags "a card status on a milestone's Status: line" milestone-status '"Status: done"' '/^Cards: 1, 02/a\
Status: done'
flags_crlf "a card status on a milestone's Status: line" milestone-status '"Status: done"' '/^Cards: 1, 02/a\
Status: done'
flags "a second Status: line under one milestone" milestone-status 'line 25 repeats the Status: line of milestone A (line 24)' '/^Cards: 1, 02/a\
Status: queued\
Status: running(worktree)'

flags "a milestone with no Files: line" milestone-files 'milestone B (line 25)' '/^Files: src\/c.ts/d'
flags "an empty Files: line" milestone-files 'milestone B (line 25)' 's/^Files: src\/c.ts/Files: /'
flags "a milestone with no Cards: line, and no orphan noise" milestone-cards 'milestone B (line 25) has no Cards: line' '/^Cards: 03, 100/d'
flags "a Cards: line naming a card with no row" milestone-cards 'names card 7, which has no row' 's/^Cards: 03, 100/Cards: 03, 100, 07/'
flags "a card on two Cards: lines" milestone-cards 'card 2 is on the Cards: line of milestone A and of milestone B' 's/^Cards: 03, 100/Cards: 02, 03, 100/'
flags "a card on no Cards: line" milestone-orphan 'card 100 (line 19)' 's/^Cards: 03, 100/Cards: 03/'
flags "two milestones with one id" milestone-dup 'milestone A (line 25) repeats line 21' 's/^### Milestone B/### Milestone A/'
flags "a heading naming a milestone mid-sentence" milestone-heading 'Plan by milestone (overview)' '/^### Milestone A/i\
## Plan by milestone (overview)\
'
flags "### Milestone with no id is no milestone heading" milestone-none '"Files: src/e.ts" is under no milestone heading' '/^## Coverage/i\
### Milestone\
Files: src/e.ts\
'
silent "## milestone C, lowercase and with no title, is a milestone heading" 's/^### Milestone B — second half/## milestone B/'
flags "Files: under a heading that is no milestone heading is named" milestone-none '"Files: src/e.ts" is under no milestone heading' '/^## Coverage/i\
## Milestone: C\
Files: src/e.ts\
'
flags "Files: under a heading plan-overlap.sh reads as a milestone draws only the heading's FAIL" milestone-heading 'line 30 "## Plan by milestone (overview)"' '/^## Coverage/i\
## Plan by milestone (overview)\
Files: src/e.ts\
'
flags "a bold Cards: label is not read" milestone-line 'line 29 "**Cards:** 100"' '/^Cards: 03, 100/a\
**Cards:** 100'

flags "a lowercase coverage heading" coverage-heading '"## coverage"' 's/^## Coverage/## coverage/'
flags "a coverage heading with more words" coverage-heading '"## Coverage check"' 's/^## Coverage/## Coverage check/'
flags "a Coverage table with no Covered by column" coverage-columns 'Covered by' 's/| Success criterion | Covered by |/| Success criterion | Cards |/'

# --- ## Pipeline: its form draws NOTE lines, exit 0 ---
pipeline() { printf '\n## Pipeline\n\n- scout: ran — 9 CLEAR rows\n- questions: ran — 2 rounds, 7 questions, 1 ASSUMED\n- red-team: skipped — one-file change\n- coverage: ran — 1 GAP fixed\n- lints: ran — 4 cards, 0 FAIL\n'; }
noted() { # <name> <NOTE, after "index: NOTE "; "" for no output> — the index is in $I already
  lint; if [ "$rc|$out" = "0|${2:+index: NOTE $2}" ]; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}
{ clean; pipeline; } > "$I"; noted "a well-formed ## Pipeline section at the end is silent" ""
{ clean; pipeline; } | awk '{ printf "%s\r\n", $0 }' > "$I"; noted "a CRLF ## Pipeline section is silent" ""
{ clean; pipeline; } | sed '/^- red-team:/d; /^- lints:/d' > "$I"
noted "a phase with no line is named" 'pipeline-missing: the ## Pipeline section (line 36) has no line for red-team, lints; log a phase that did not run as "- <phase>: skipped — <why>"'
{ clean; pipeline; } | sed 's/^- lints:.*/Linted all four./' > "$I"; lint
case "$rc|$out" in '0|index: NOTE pipeline-line: line 42 "Linted all four." is not in the log form'*'index: NOTE pipeline-missing: '*' has no line for lints;'*) ok "a line in another form is named, and its phase counts as unlogged" ;; *) bad "a line in another form (rc=$rc out=$out)" ;; esac
{ clean; pipeline; } | sed 's/^- red-team: skipped — one-file change/- red-team: skipped/' > "$I"; lint
case "$rc|$out" in '0|index: NOTE pipeline-line: line 40 "- red-team: skipped" is not in'*) ok "a skipped phase with no reason is named" ;; *) bad "a skipped phase with no reason (rc=$rc out=$out)" ;; esac
{ clean; pipeline; echo '- deploy: ran — x'; } > "$I"; noted "a phase outside the list is named" 'pipeline-line: line 43 names "deploy", which is no phase (scout, questions, red-team, coverage, lints)'
{ clean; pipeline; echo '- scout: ran — again'; } > "$I"; noted "a phase logged twice is named" 'pipeline-line: line 43 repeats the scout line of line 38'
{ clean; pipeline; printf '\n| a | b |\n|---|---|\n| x | y |\n'; } > "$I"; noted "a table in the section is named once" 'pipeline-line: line 44: the ## Pipeline section holds a table; write one "- <phase>: …" line per phase'
{ clean; pipeline; printf '\n## Notes\n\nprose\n'; } > "$I"; noted "a section after it is named, and its prose is no log line" 'pipeline-place: the ## Pipeline section (line 36) is not the last one; move it to the end of the file'
{ clean; pipeline; pipeline; } | awk '/^## Pipeline/ { n++ } n < 2 || /^## / || !/^-/' > "$I"; noted "a second heading is named" 'pipeline-place: line 44 is a second ## Pipeline heading (line 36); keep one section'
{ clean | sed -n '1,3p'; pipeline; echo; clean | sed 1,3d; } > "$I"; noted "a ## Pipeline section above the card table is out of place" 'pipeline-place: the ## Pipeline section (line 5) is not the last one; move it to the end of the file'
{ echo '# Cards'; pipeline; echo; clean | sed -n '/^| Card/,/^| 100/p'; } > "$I"; lint
case "$rc|$out" in '0|'*'index: NOTE pipeline-place: the ## Pipeline section (line 3) is not the last one;'*) ok "above the card table with no heading after it, it is still out of place" ;; *) bad "above the card table with no heading after it (rc=$rc out=$out)" ;; esac
{ clean; printf '\n## Pipeline\n\n| Card | Status |\n|---|---|\n| 1 | pending |\n'; } > "$I"; lint
case "$rc|$out" in '2|'*'index: card-table-twice: '*) ok "twin: a card table inside the section still FAILs as one" ;; *) bad "twin: a card table inside ## Pipeline (rc=$rc out=$out)" ;; esac
{ clean; printf '\n```\n## Pipeline\n- nonsense\n```\n'; } > "$I"; noted "a fenced ## Pipeline example is no section" ""
{ clean | sed 's/Blocked — by 02/todo/'; pipeline | sed '/^- lints:/d'; printf -- '- caf\351\n'; } > "$I"
out=$(LC_ALL=C.UTF-8 bash "$L" --index "$I" 2>&1); rc=$?; out=$(printf '%s' "$out" | LC_ALL=C tr '\351' 'e')
case "$rc|$out" in '2|'*'index: NOTE pipeline-line: line 42 "- cafe" '*'index: NOTE pipeline-missing: '*'index: status: '*) ok "a Latin-1 byte in a ## Pipeline line hides no NOTE and no FAIL in a UTF-8 locale" ;; *) bad "a Latin-1 ## Pipeline line (rc=$rc out=$out)" ;; esac
{ clean | sed 's/Blocked — by 02/todo/'; pipeline | sed '/^- lints:/d'; } > "$I"; lint
[ "$rc" = 2 ] && [ "$(printf '%s\n' "$out" | grep -c '^index: status: ')|$(printf '%s\n' "$out" | grep -c '^index: NOTE pipeline-missing: ')" = "1|1" ] && ok "a NOTE beside a FAIL: both print, the FAIL decides the exit" || bad "a NOTE beside a FAIL (rc=$rc out=$out)"

silent "a separator row with no closing pipe is a separator, not a card row" 's/^|---|---|---|---|---|---|$/|---|---|---|---|---|---/'
clean | awk '{ printf "%s\r\n", $0 }' > "$I"; lint
if [ "$rc" = 0 ] && [ -z "$out" ]; then ok "a CRLF index is clean, as its readers read it"; else bad "a CRLF index (rc=$rc out=$out)"; fi

# A failed awk (here a stand-in that exits 2) is a crash with no verdict: exit 4 and a line naming it, never the silent usage exit 3.
mkdir -p "$T/bin"; printf '#!/bin/sh\nexit 2\n' > "$T/bin/awk"; chmod +x "$T/bin/awk"
clean > "$I"; out=$(PATH="$T/bin:$PATH" bash "$L" --index "$I" 2>&1); rc=$?
case "$rc|$out" in "4|index-lint: awk failed (exit 2) reading $I; no verdict on the index") ok "a failed awk exits 4 and names itself" ;;
  *) bad "a failed awk (rc=$rc out=$out)" ;; esac

out=$(bash "$L" 2>&1); rc=$?
[ "$rc" = 3 ] && ok "no --index is a usage error, exit 3" || bad "usage (rc=$rc out=$out)"
out=$(bash "$L" --index "$T/none.md" 2>&1); rc=$?
[ "$rc" = 3 ] && ok "a missing index is a usage error, exit 3" || bad "missing index (rc=$rc out=$out)"

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
