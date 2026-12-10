#!/usr/bin/env bash
# close-run.test.sh — drives scripts/close-run.sh in a throwaway repo registered by register-run.sh: the clean close (counts from the index, closed_by, the rename, the phase, run-cost's line last), coverage not checked (no ## Coverage), missing:, skipped and parked lines, each blocker (a status word, an open card, an unclassified park, the suite receipt, the behavioral-gate record), counts that disagree with the index, a closed-run.json left behind, a second close, another session or branch, run-cost.sh missing or failing.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/close-run.sh
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_CODE_SESSION_ID CLAUDE_PLUGIN_DATA
here=$(cd "$(dirname "$0")" && pwd)
S=$(cd "$here/.." && pwd)
CR="$S/close-run.sh"; REG="$S/register-run.sh"; CKR="$S/check-receipt.sh"; CS="$S/card-status.sh"
[ -x "$CR" ] || { printf 'FAIL: close-run.sh not executable\n'; exit 1; }
for c in jq git; do command -v "$c" >/dev/null 2>&1 || { printf 'SKIP: %s not installed\n' "$c"; exit 0; }; done
pass=0; fail=0
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T/tmp" HOME="$T/home"; mkdir -p "$TMPDIR" "$HOME"

R="$T/repo"; mkdir -p "$R/src"; R=$(cd "$R" && pwd -P)
git -C "$R" init -q -b main 2>/dev/null || git -C "$R" init -q
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }
printf 'a\n' > "$R/src/a.sh"; g add -A; g commit -qm start
g checkout -q -b run
printf 'b\n' >> "$R/src/a.sh"; g commit -qam card
REL=".cc-artifacts/taskmaster/tasks/2026-12-09-close"; I="$R/$REL/00-INDEX.md"; mkdir -p "$R/$REL"
TRD="$R/.cc-artifacts/task-runner"
index() { # <status 01> <status 02> <status 03> [nocov]
  printf '# Cards\n\n| Card | Title | Status |\n|---|---|---|\n| 01 | One | %s |\n| 02 | Two | %s |\n| 03 | Three | %s |\n' "$1" "$2" "$3"
  [ "${4:-}" = nocov ] || printf '\n## Coverage\n\n| Success criterion | Covered by |\n|---|---|\n| 1. The thing exists | 01 |\n| 2. The thing is wired | 02, 03 |\n'
}
HEAD=$(g rev-parse HEAD); H12=${HEAD:0:12}
# fresh <index statuses...>: a new registration, a fresh suite receipt and a covered verdict at HEAD.
fresh() {
  rm -rf "$TRD"; index "$@" > "$I"
  (cd "$R" && bash "$REG" --index "$I" --fresh >/dev/null 2>&1)
  touch -t 200001010000 "$TRD/active-run.json"
  (cd "$R" && bash "$CKR" run --name suite -- true >/dev/null 2>&1)
  printf '{"head":"%s","verdict":"covered"}' "$HEAD" > "$TRD/bg/bg-$HEAD.json"
}
run() { out=$(cd "$R" && env ${CENV:-} bash "${CRX:-$CR}" "$@" 2>&1); rc=$?; }
gp() { jq -c "$1" "$TRD/gate-pass.json" 2>/dev/null; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got: $2; want: $3)"; fi; }
has() { case "$out" in *"$2"*) ok "$1" ;; *) bad "$1 (rc=$rc out=$out)" ;; esac; }

# 1) no run registered
rm -rf "$TRD"; run
is "no registered run: exit 2" "$rc" 2; has "no registered run: says so" "no registered run"

# 2) the clean close: counts read from the index, closed_by, the rename (time kept), coverage checked, run-cost's line last
fresh 'done' 'done' 'done'
run
is "clean close: exit 0" "$rc" 0
is "clean close: gate-pass.json carries the index's counts and closed_by" \
  "$(gp '[.head == "'"$HEAD"'", .closed_by, .index_path, .cards_total, .cards_done, .cards_parked, .cards_skipped, .coverage, .not_delivered]')" \
  '[true,"close-run.sh","'"$REL"'/00-INDEX.md",3,3,0,0,"checked",[]]'
[ ! -e "$TRD/active-run.json" ] && [ -f "$TRD/closed-run.json" ] && [ -z "$(find "$TRD/closed-run.json" -newer "$I")" ] \
  && ok "clean close: active-run.json renamed to closed-run.json, its time kept" || bad "clean close: the rename ($(ls "$TRD"))"
has "clean close: the Cards line" "Cards: 3 in $REL/00-INDEX.md — 3 done, 0 parked, 0 skipped."
has "clean close: coverage checked, nothing undelivered" "Coverage: checked against the index's ## Coverage table; 0 criteria not delivered."
printf '%s\n' "$out" | grep -q '^Not delivered:' && bad "clean close: no Not delivered: line" || ok "clean close: no Not delivered: line"
has "clean close: suite and verdict named" "Behavioral gate: covered at $H12."
is "clean close: run-cost's line is printed last (before the report, never after)" "$(printf '%s\n' "$out" | sed -n '$p' | cut -c1-14)" "Process cost: "

# 3) a criterion with no done card closes, is named under Not delivered:, and recorded for candor; parked and skipped cards get lines
fresh 'parked (evidence: 3 cycles, TypeError at a.sh:2)' 'done' 'skipped — the user dropped it'
run
is "missing and partial: exit 0" "$rc" 0
is "missing and partial: gate-pass.json not_delivered names each criterion" "$(gp '[.cards_done, .cards_parked, .cards_skipped, .not_delivered]')" \
  '[1,1,1,["1. The thing exists","2. The thing is wired"]]'
has "missing: printed under Not delivered:" "Not delivered:
- missing: 1. The thing exists — no covering card is done (01 parked (evidence: 3 cycles, typeerror at a.sh:2))
- partial: 2. The thing is wired — 1 of 2 covering cards done (03 skipped — the user dropped it)"
has "skipped card: one line with its reason" "Skipped: 03 — the user dropped it"
has "parked card: one line with its cell" "Parked: 01 — parked (evidence: 3 cycles, TypeError at a.sh:2)"
has "missing and partial: the count line says how many" "2 criteria not delivered."

# 4) an index with no ## Coverage (coverage-close exit 3): the run closes, the coverage is named not checked, never a gate
fresh 'done' 'done' 'done' nocov
run
is "no ## Coverage: exit 0" "$rc" 0
is "no ## Coverage: recorded not-checked with the reason" "$(gp '[.coverage, .coverage_note, .not_delivered]')" \
  '["not-checked","no ## Coverage table (Success criterion | Covered by)",[]]'
has "no ## Coverage: the report line says why and that nothing held the criteria" \
  "Coverage: not checked — no ## Coverage table (Success criterion | Covered by). Nothing held this run to its success criteria."

# 5) a run with no taskmaster index (an inline list): no counts, coverage no-index
rm -rf "$TRD"; (cd "$R" && bash "$REG" --slug inline --fresh >/dev/null 2>&1)
(cd "$R" && bash "$CKR" run --name suite -- true >/dev/null 2>&1); printf '{"verdict":"covered"}' > "$TRD/bg/bg-$HEAD.json"
run
is "no index: exit 0" "$rc" 0
is "no index: gate-pass.json carries no counts" "$(gp '[.closed_by, .coverage, has("cards_total"), has("index_path")]')" '["close-run.sh","no-index",false,false]'
has "no index: the Cards line says so" "Cards: no taskmaster index (an inline list); coverage not checked."

# 6) a cell with a word outside the vocabulary (a run started before 0.68.10: complete), routed to card-status.sh, nothing written
fresh 'complete' 'done' 'done'
run
is "old status word: exit 1" "$rc" 1
has "old status word: names the card and the card-status.sh call, then a re-run" \
  "status: card 01: \"complete\" opens with no status word (pending, in_progress, done, parked, blocked, skipped), so it is not done: write its true status with card-status.sh --index $REL/00-INDEX.md --card 01 --to <word>, then run close-run.sh again"
case "$out" in *'Not delivered'*|*'missing:'*) bad "old status word: its criterion is not copied into Not delivered" ;; *) ok "old status word: its criterion is not copied into Not delivered" ;; esac
[ ! -e "$TRD/gate-pass.json" ] && [ -f "$TRD/active-run.json" ] && ok "old status word: nothing written, the run still active" || bad "old status word: wrote ($(ls "$TRD"))"
(cd "$R" && bash "$CS" --index "$I" --card 01 --to done >/dev/null 2>&1); run
is "old status word: after the card-status.sh fix the close passes" "$rc" 0

# 7) an open card, an unclassified park, a skipped-later cell
fresh 'done' 'pending' 'done'; run
is "open card: exit 1" "$rc" 1; has "open card: named" "open: card 02 is pending: finish it"
fresh 'parked' 'done' 'done'; run
is "unclassified park: exit 1" "$rc" 1; has "unclassified park: park-check's line, routed" "unclassified: card 01 — parked: make its smallest step"
fresh 'done' 'skipped-later' 'done'; run
is "skipped-later is no skipped card: exit 1" "$rc" 1; has "skipped-later: named as no status word" "status: card 02: \"skipped-later\" opens with no status word"

# 8) the suite receipt and the behavioral-gate record at HEAD
fresh 'done' 'done' 'done'; rm -f "$R/.cc-artifacts/task-runner/receipt.json"; run
is "no suite receipt: exit 1" "$rc" 1; has "no suite receipt: named with the call" "suite: no receipt has been written (.cc-artifacts/task-runner/receipt.json): run the whole suite at this commit through check-receipt.sh run --name suite"
fresh 'done' 'done' 'done'; (cd "$R" && bash "$CKR" run --name suite -- false >/dev/null 2>&1); run
is "red suite: exit 1" "$rc" 1; has "red suite: named" "suite: suite failed at"
fresh 'done' 'done' 'done'; rm -f "$TRD/bg/bg-$HEAD.json"; run
is "no verdict record: exit 1" "$rc" 1; has "no verdict record: named" "behavioral gate: no verdict record for HEAD $H12"
fresh 'done' 'done' 'done'; printf '{"verdict":"failing-suite"}' > "$TRD/bg/bg-$HEAD.json"; run
is "red verdict: exit 1" "$rc" 1; has "red verdict: named" "behavioral gate: failing-suite at $H12"
fresh 'done' 'done' 'done'; printf '{"verdict":"no-behavioral-coverage"}' > "$TRD/bg/bg-$HEAD.json"; run
is "no-behavioral-coverage without a reduction: exit 1" "$rc" 1; has "no-behavioral-coverage: names the reduction" "reduction-record.sh --kind coverage --id bg-$H12"
(cd "$R" && bash "$S/reduction-record.sh" --kind coverage --id "bg-$H12" --reason "no shell runner here" --record-dir "$TRD/reductions" >/dev/null 2>&1); run
is "no-behavioral-coverage with its reduction: exit 0" "$rc" 0; has "the reduction is a report line" "Reduced: bg-$H12 — no shell runner here"

# 9) counts in a gate-pass.json that disagree with the index: the index wins, the mismatch is named
fresh 'done' 'done' 'parked (needs-user: which API?)'
printf '{"head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$HEAD" > "$TRD/gate-pass.json"; run
is "disagreeing counts: exit 0" "$rc" 0
has "disagreeing counts: named" "Counts: gate-pass.json said done=3 parked=0 skipped=0 total=3; the index has done=2 parked=1 skipped=0 total=3"
is "disagreeing counts: the pass carries the index's" "$(gp '[.cards_done, .cards_parked]')" '[2,1]'
# a pass at HEAD written by hand while the run cannot close is removed
fresh 'done' 'pending' 'done'; printf '{"head":"%s"}' "$HEAD" > "$TRD/gate-pass.json"; run
is "hand pass, open card: exit 1" "$rc" 1
[ ! -e "$TRD/gate-pass.json" ] && ok "hand pass, open card: the pass at HEAD is removed" || bad "hand pass, open card: pass kept"

# 10) closed-run.json: left by a crashed run (another HEAD), beside a new run, a second close, a reopen
fresh 'done' 'done' 'done'; run; printf '{"head":"0123456789abcdef0123456789abcdef01234567","closed_by":"close-run.sh"}' > "$TRD/gate-pass.json"; run
is "stale closed-run.json, no active run: exit 2" "$rc" 2; has "stale closed-run.json: named, nothing closed" "closed-run.json is left from a run closed at 0123456789abcdef0123456789abcdef01234567"
fresh 'done' 'done' 'done'; printf '{"slug":"old"}' > "$TRD/closed-run.json"; run
is "stale closed-run.json beside an active run: exit 0" "$rc" 0; has "stale closed-run.json: replaced, said" "Replaced .cc-artifacts/task-runner/closed-run.json, left by an earlier run."
run
is "second close at the same HEAD: exit 0" "$rc" 0; has "second close: says again" "closed the run 2026-12-09-close at $H12 again"
index 'done' 'pending' 'done' > "$I"; run
is "second close after a card reopened: exit 1" "$rc" 1
[ -f "$TRD/active-run.json" ] && [ ! -e "$TRD/closed-run.json" ] && [ ! -e "$TRD/gate-pass.json" ] && [ -z "$(find "$TRD/active-run.json" -newer "$I")" ] \
  && ok "second close after a card reopened: the run is active again, its time kept, the pass removed" || bad "reopen ($(ls "$TRD"))"

# 11) another session's run, another branch
fresh 'done' 'done' 'done'; jq -c '.session_id = "sA"' "$TRD/active-run.json" > "$T/s" && cat "$T/s" > "$TRD/active-run.json"
CENV="CLAUDE_CODE_SESSION_ID=sB"; run; CENV=""
is "another session's run: exit 2" "$rc" 2; has "another session's run: names the takeover" "registered by session sA, not this one (sB): run register-run.sh"
CENV="CLAUDE_CODE_SESSION_ID=sA"; run; CENV=""
is "the owner session closes it" "$rc" 0
fresh 'done' 'done' 'done'; jq -c '.branch = "elsewhere"' "$TRD/active-run.json" > "$T/s" && cat "$T/s" > "$TRD/active-run.json"; run
is "another branch: exit 2" "$rc" 2; has "another branch: named" "registered on branch elsewhere and HEAD is on run"

# 12) the phase sentinel is cleared; run-cost.sh missing or failing still closes and says so
fresh 'done' 'done' 'done'; (cd "$R" && bash "$S/phase.sh" write build --owner task-runner:run --cwd "$R" --session ph1 >/dev/null 2>&1)
PH="$R/.cc-artifacts/cc-phase/ph1.json"
if [ -f "$PH" ]; then run --session ph1; [ "$rc" = 0 ] && [ ! -e "$PH" ] && ok "--session: the build phase is cleared" || bad "--session: phase kept (rc=$rc)"
else bad "fixture: phase.sh wrote no sentinel"; fi
mkdir -p "$T/nocost"; for f in "$S"/*.sh; do [ "${f##*/}" = run-cost.sh ] || cp "$f" "$T/nocost/"; done
fresh 'done' 'done' 'done'; CRX="$T/nocost/close-run.sh"; run; CRX=""
is "run-cost.sh missing: still closes" "$rc" 0; has "run-cost.sh missing: says so" "Process cost: unknown — run-cost.sh is missing"
printf '#!/usr/bin/env bash\nexit 1\n' > "$T/nocost/run-cost.sh"
fresh 'done' 'done' 'done'; CRX="$T/nocost/close-run.sh"; run; CRX=""
is "run-cost.sh failing: still closes" "$rc" 0; has "run-cost.sh failing: says so" "Process cost: unknown — run-cost.sh printed nothing (exit 1)"

# 13) the index gone
fresh 'done' 'done' 'done'; mv "$I" "$T/gone.md"; run; mv "$T/gone.md" "$I"
is "index gone: exit 1" "$rc" 1; has "index gone: named" "index: $REL/00-INDEX.md, the run's index, is gone"

# 14) a run closed by hand (gate-pass.json typed or never written, the run file renamed): this session's, or no session's, closes
#     through the script; another HEAD's or session's stays exit 2
hand() { fresh 'done' "${1:-done}" 'done'; printf '{"head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$HEAD" > "$TRD/gate-pass.json"; mv "$TRD/active-run.json" "$TRD/closed-run.json"; }
owned() { jq -c '.session_id = "sA"' "$TRD/closed-run.json" > "$T/s" && cat "$T/s" > "$TRD/closed-run.json"; }
hand; run
is "hand-closed run, no session id: exit 0" "$rc" 0; is "hand-closed run: the pass is close-run.sh's" "$(gp '[.closed_by, .cards_done]')" '["close-run.sh",3]'
[ -f "$TRD/closed-run.json" ] && [ ! -e "$TRD/active-run.json" ] && ok "hand-closed run: the run file stays closed-run.json" || bad "hand-closed run: the run file ($(ls "$TRD"))"
has "hand-closed run: says it was renamed without the script" "had been renamed without close-run.sh"
hand; owned; CENV="CLAUDE_CODE_SESSION_ID=sA"; run; CENV=""
is "hand-closed run of this session: exit 0" "$rc" 0
hand; rm -f "$TRD/gate-pass.json"; run
is "hand-closed run with no gate pass: exit 0" "$rc" 0
hand; owned; CENV="CLAUDE_CODE_SESSION_ID=sB"; run; CENV=""
is "hand-closed run of another session: exit 2" "$rc" 2; [ -f "$TRD/closed-run.json" ] && ok "hand-closed run of another session: left alone" || bad "hand-closed run of another session: moved"
hand; printf '{"head":"0123456789abcdef0123456789abcdef01234567"}' > "$TRD/gate-pass.json"; run
is "hand-closed run at another HEAD: exit 2" "$rc" 2
hand pending; run
is "hand-closed run with an open card: exit 1" "$rc" 1
[ -f "$TRD/active-run.json" ] && [ ! -e "$TRD/gate-pass.json" ] && ok "hand-closed run with an open card: active again, the typed pass removed" || bad "hand-closed run with an open card ($(ls "$TRD"))"

# 15) a card table with no numbered row (ids A1, B2): blocked with the fix named, not with park-check's exit
fresh 'done' 'done' 'done'; sed 's/^| 01 /| A1 /; s/^| 02 /| A2 /; s/^| 03 /| A3 /' "$I" > "$T/ids" && cat "$T/ids" > "$I"; run
is "no numbered card row: exit 1" "$rc" 1; has "no numbered card row: names the fix" "no numbered card row: number its Card column with digits (01, 02)"
case "$out" in *'park-check.sh exited'*) bad "no numbered card row: park-check's exit is not the line" ;; *) ok "no numbered card row: park-check's exit is not the line" ;; esac

# 16) a behavioral gate still running on HEAD is waited for, never started again; one gone, past its deadline or on another HEAD is not
printf 'sleep 60\n:\n' > "$T/behavioral-gate.sh"; bash "$T/behavioral-gate.sh" > /dev/null 2>&1 & GPID=$!
pidf() { printf '%s\n%s\n%s\n' "$1" "$2" "$3" > "$TRD/bg/running.pid"; }
soon=$(( $(date +%s) + 600 ))
fresh 'done' 'done' 'done'; rm -f "$TRD/bg/bg-$HEAD.json"; pidf "$GPID" "$HEAD" "$soon"; run
is "gate running on HEAD: exit 1" "$rc" 1; has "gate running on HEAD: wait for it" "behavioral gate: still running on HEAD $H12 (PID $GPID): wait for it to end"
case "$out" in *'run behavioral-gate.sh'*) bad "gate running on HEAD: no second run is asked for" ;; *) ok "gate running on HEAD: no second run is asked for" ;; esac
pidf "$GPID" "$HEAD" 1000; run; has "gate past its deadline: run it" "no verdict record for HEAD $H12"
pidf "$GPID" 0123456789abcdef0123456789abcdef01234567 "$soon"; run; has "gate running on another HEAD: run it" "no verdict record for HEAD $H12"
kill "$GPID" 2>/dev/null; pkill -P "$GPID" 2>/dev/null; wait "$GPID" 2>/dev/null
pidf "$GPID" "$HEAD" "$soon"; run; has "gate gone, its running.pid left: run it" "no verdict record for HEAD $H12"

# 17) --check, before the review and the gates: the index's blockers and undelivered criteria, nothing written, removed or renamed
fresh 'done' 'pending' 'parked'; printf '{"head":"%s"}' "$HEAD" > "$TRD/gate-pass.json"; run --check
is "--check, an open card: exit 1" "$rc" 1; has "--check: names the open card" "open: card 02 is pending"; has "--check: names the unclassified park" "unclassified: card 03"
[ -f "$TRD/gate-pass.json" ] && [ -f "$TRD/active-run.json" ] && ok "--check: nothing removed or renamed" || bad "--check: changed the run dir ($(ls "$TRD"))"
fresh 'parked (evidence: x)' 'done' 'done'; rm -f "$TRD/receipt.json" "$TRD/bg/bg-$HEAD.json"; run --check
is "--check, no gate run yet: exit 0" "$rc" 0; has "--check: names an undelivered criterion" "missing: 1. The thing exists"
[ ! -e "$TRD/gate-pass.json" ] && [ -f "$TRD/active-run.json" ] && ok "--check, ready: no pass written" || bad "--check, ready: wrote ($(ls "$TRD"))"

# 18) a skipped card's reason keeps its own parentheses; skipped (reason) loses its pair
fresh 'skipped — moot (see 04)' 'skipped (dropped by the user)' 'skipped: no longer wanted'; run
has "skipped reason ending in a parenthesis is kept whole" "Skipped: 01 — moot (see 04)
"; has "skipped (reason) prints the reason alone" "Skipped: 02 — dropped by the user
"; has "skipped: reason prints the reason alone" "Skipped: 03 — no longer wanted
"

# 19) a coverage-close.sh that exits with a status it does not document keeps the run open
mkdir -p "$T/nocov"; cp "$S"/*.sh "$T/nocov/"; printf '#!/usr/bin/env bash\necho boom >&2\nexit 7\n' > "$T/nocov/coverage-close.sh"
fresh 'done' 'done' 'done'; CRX="$T/nocov/close-run.sh"; run; CRX=""
is "coverage-close.sh failing: exit 1" "$rc" 1; has "coverage-close.sh failing: named" "coverage-close: coverage-close.sh exited 7 (boom)"

# 20) a rename that fails leaves no pass at HEAD beside a run still active
mkdir -p "$T/mvbin"; printf '#!/bin/sh\nfor a in "$@"; do case "$a" in */closed-run.json) exit 1 ;; esac; done\nexec %s "$@"\n' "$(command -v mv)" > "$T/mvbin/mv"; chmod +x "$T/mvbin/mv"
fresh 'done' 'done' 'done'; CENV="PATH=$T/mvbin:$PATH"; run; CENV=""
is "rename fails: exit 2" "$rc" 2; [ ! -e "$TRD/gate-pass.json" ] && [ -f "$TRD/active-run.json" ] && ok "rename fails: the pass is removed" || bad "rename fails: ($(ls "$TRD"))"

# 21) another HEAD's pass is not compared with this run's counts; --session names the owner where the host sets no session id
fresh 'done' 'done' 'done'; printf '{"head":"0123456789abcdef0123456789abcdef01234567","cards_total":9,"cards_done":9,"cards_parked":0}' > "$TRD/gate-pass.json"; run
is "another HEAD's pass: exit 0" "$rc" 0; case "$out" in *'Counts:'*) bad "another HEAD's pass: its counts are not compared" ;; *) ok "another HEAD's pass: its counts are not compared" ;; esac
fresh 'done' 'done' 'done'; jq -c '.session_id = "sA"' "$TRD/active-run.json" > "$T/s" && cat "$T/s" > "$TRD/active-run.json"; run --session sB
is "another session's run, by --session: exit 2" "$rc" 2; run --session sA; is "this session's run, by --session: exit 0" "$rc" 0

# 22) the line telling the model to copy opens no Not delivered: window in candor's read of the report
case "$(printf '%s\n' "$out" | grep -i 'copy the lines')" in *'ot delivered:'*) bad "the copy line holds no Not delivered: heading" ;; '') bad "the copy line is gone" ;; *) ok "the copy line holds no Not delivered: heading" ;; esac

# 23) a receipt holding another command's failed run: its command and the recorded way out are printed, and that way out closes
fresh 'done' 'done' 'done'; (cd "$R" && bash "$CKR" run --name suite -- bash -c 'npm_tset' >/dev/null 2>&1); run
is "failed receipt: exit 1" "$rc" 1; has "failed receipt: names the recorded command" "bash -c npm_tset"; has "failed receipt: names the way out" "--replaces-failed"
(cd "$R" && bash "$CKR" run --name suite -- true >/dev/null 2>&1); run
is "failed receipt: another command alone replaces nothing: exit 1" "$rc" 1
(cd "$R" && bash "$CKR" run --name suite --replaces-failed "a typo, not the suite" -- true >/dev/null 2>&1); run
is "failed receipt replaced, its reason recorded: exit 0" "$rc" 0
has "failed receipt replaced: the report line says so" "it replaced the failed run of bash -c npm_tset (exit 127): a typo, not the suite"

# 24) a suite that cannot pass here, recorded as a reduction for this HEAD, closes and is a report line
nosuite() { (cd "$R" && bash "$S/reduction-record.sh" --kind suite --id "$1" --reason "no suite in this project" >/dev/null 2>&1); }
fresh 'done' 'done' 'done'; rm -f "$TRD/receipt.json"; run; has "no suite: the line names the reduction" "reduction-record.sh --kind suite --id suite-$H12"
nosuite suite-0123456789ab; run; is "a suite reduction for another commit: exit 1" "$rc" 1
nosuite "suite-$H12"; run
is "a suite reduction for this HEAD: exit 0" "$rc" 0; has "a suite reduction is a report line" "Reduced: suite-$H12 — no suite in this project"
fresh 'done' 'done' 'done'; rm -f "$TRD/receipt.json"; nosuite "suite-$H12"; touch -t 199901010000 "$TRD/reductions/suite-suite-$H12.json"; run
is "a suite reduction older than the run: exit 1" "$rc" 1

# 25) bg/running.pid counts only while its own PID is a behavioral-gate.sh that is not this close's own caller
fresh 'done' 'done' 'done'; rm -f "$TRD/bg/bg-$HEAD.json"
(cd "$R" && exec bash "$T/behavioral-gate.sh" >/dev/null 2>&1) & OPID=$!; sleep 0.3; pidf "$GPID" "$HEAD" "$soon"; run
has "gate gone, another process under the repo naming the script: run it" "no verdict record for HEAD $H12"
kill "$OPID" 2>/dev/null; pkill -P "$OPID" 2>/dev/null; wait "$OPID" 2>/dev/null
out=$(cd "$R" && bash -c 'printf "%s\n%s\n%s\n" "$$" "$1" "$2" > "$3"; bash "$4"; : behavioral-gate.sh' x "$HEAD" "$soon" "$TRD/bg/running.pid" "$CR" 2>&1); rc=$?
has "running.pid naming this close's own caller: run it" "no verdict record for HEAD $H12"

# 26) HEAD moved after the close (a fix after a send-back, a retried card): still this session's run, start_sha and time kept
gates() { (cd "$R" && bash "$CKR" run --name suite -- true >/dev/null 2>&1); printf '{"head":"%s","verdict":"covered"}' "$HEAD" > "$TRD/bg/bg-$HEAD.json"; }
commit() { printf 'fix\n' >> "$R/src/a.sh"; g commit -qa "$@"; HEAD=$(g rev-parse HEAD); H12=${HEAD:0:12}; }
moved() { fresh 'done' 'done' 'done'; sha=$(jq -r .start_sha "$TRD/active-run.json"); run; [ "$rc" = 0 ] || bad "fixture: the first close (rc=$rc out=$out)"; commit -m fix; }
moved; gates; run
is "closed, then a commit: exit 0" "$rc" 0
is "closed, then a commit: the pass names the new HEAD, the run keeps its start_sha" "$(jq -r .head "$TRD/gate-pass.json") $(jq -r .start_sha "$TRD/closed-run.json")" "$HEAD $sha"
[ -z "$(find "$TRD/closed-run.json" -newer "$I")" ] && ok "closed, then a commit: the run's time is kept, so its records still count" || bad "closed, then a commit: the run's time moved"
moved; run
is "closed, then a commit, no gate run yet: exit 1" "$rc" 1
[ -f "$TRD/active-run.json" ] && [ -z "$(find "$TRD/active-run.json" -newer "$I")" ] && ok "closed, then a commit, no gate run yet: active again, its time kept" || bad "closed, then a commit: reopen ($(ls "$TRD"))"
moved; gates; owned; CENV="CLAUDE_CODE_SESSION_ID=sB"; run; CENV=""
is "another session's closed run, then a commit: exit 2" "$rc" 2
CENV="CLAUDE_CODE_SESSION_ID=sA"; run; CENV=""; is "this session's closed run, then a commit: exit 0" "$rc" 0
moved; g checkout -q -b elsewhere; run
is "closed, then a commit on another branch: exit 2" "$rc" 2; has "closed, then a commit on another branch: named" "registered on branch run and HEAD is on elsewhere"
g checkout -q run
fresh 'done' 'done' 'done'; commit -m work; gates; run; owned; commit --amend -m work2; gates; CENV="CLAUDE_CODE_SESSION_ID=sA"; run; CENV=""
is "closed, then the closed commit amended, this session's: exit 0" "$rc" 0

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
