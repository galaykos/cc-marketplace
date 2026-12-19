#!/usr/bin/env bash
# gate-mutations-tests.sh — drives scripts/gate-mutations.sh with throwaway registries: a killed row exits 0 (an empty replacement too), and a survivor, a hang, a find text absent or doubled, a red baseline and a malformed row each fail with their own word.
# Misses: whether the real registry's rows still hit live code (the CI step runs that); the hang case is skipped on a host with no timeout command.
# Why, limits, history: rationale/derivations/scripts.md § scripts/gate-mutations.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
command -v git >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || { echo "SKIP: git and python3 are required — not a pass"; exit 0; }
RUN=scripts/gate-mutations.sh
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
rc=0
TAB=$'\t'
row() { printf '%s\t%s\t%s\t%s\t%s\n' "$@"; }
expect() { # <desc> <want exit> <want substring> <registry rows…>  (EXTRA holds extra runner flags)
  local desc=$1 want=$2 sub=$3 out got; shift 3
  printf '%s\n' "$@" > "$T/reg.tsv"
  out=$(bash "$RUN" --registry "$T/reg.tsv" ${EXTRA:-} 2>&1); got=$?
  if [ "$got" = "$want" ] && printf '%s' "$out" | grep -qF -- "$sub"; then echo "PASS: $desc"
  else echo "FAIL: $desc — exit $got (want $want), output: $(printf '%s' "$out" | tail -n 3 | tr '\n' ' ')"; rc=1; fi
}

KEEP="grep -q '^# Repository conventions' CLAUDE.md"
expect "a row whose harness turns red is KILLED, exit 0" 0 "1 of 1 killed" \
  "$(row heading-renamed CLAUDE.md '# Repository conventions' '# Renamed' "$KEEP")"
expect "an empty replacement deletes the find text and still reads the harness" 0 "1 of 1 killed" \
  "$(row heading-deleted CLAUDE.md '# Repository conventions' '' "$KEEP")"
if command -v timeout >/dev/null 2>&1; then
  EXTRA="--max-seconds 2" expect "a harness hung past --max-seconds is TIMEOUT, never KILLED, exit 1" 1 "TIMEOUT       heading-hang" \
    "$(row heading-hang CLAUDE.md '# Repository conventions' '# Renamed' "$KEEP || sleep 30")"
else
  echo "SKIP: the hang case needs a timeout command — not a pass"
fi
expect "a harness still green with the defect planted is SURVIVED, exit 1" 1 "SURVIVED      heading-ignored" \
  "$(row heading-ignored CLAUDE.md '# Repository conventions' '# Renamed' true)"
expect "a find text the file does not hold is CANNOT PLANT, exit 1" 1 "holds the find text 0 times" \
  "$(row stale-row CLAUDE.md 'no such text anywhere 7f3a' 'x' "$KEEP")"
expect "a find text the file holds twice is CANNOT PLANT, exit 1" 1 "CANNOT PLANT  doubled" \
  "$(row doubled CLAUDE.md '**Standing:' 'x' "$KEEP")"
expect "a missing file is CANNOT PLANT, exit 1" 1 "is missing" \
  "$(row gone scripts/no-such-file.sh 'a' 'b' "$KEEP")"
expect "a harness red before any defect is BASELINE RED, exit 2" 2 "BASELINE RED" \
  "$(row any CLAUDE.md '# Repository conventions' '# Renamed' false)"
expect "a row without five fields exits 2" 2 "is not name<TAB>file<TAB>find<TAB>replace<TAB>harness" \
  "only-four${TAB}CLAUDE.md${TAB}a${TAB}b"
expect "a backslash-t in find matches a tab in the file" 0 "1 of 1 killed" \
  "$(row tab-escape scripts/gate-mutations.tsv 'scan-floor-zero-only\tscripts/lib' 'renamed\tscripts/lib' \
      "awk -F'\t' '\$1 == \"scan-floor-zero-only\"' scripts/gate-mutations.tsv | grep -q .")"
EXTRA="--shard 1/2" expect "--shard 1/2 runs every second row from the second" 0 "1 of 1 killed" \
  "$(row shard-a CLAUDE.md '# Repository conventions' '# Renamed' false)" "$(row shard-b CLAUDE.md '# Repository conventions' '# Renamed' "$KEEP")"
EXTRA="--only typo --shard 0/2" expect "--only naming no row exits 2, sharded or not" 2 "no mutant to run named typo" "$(row any CLAUDE.md '# Repository conventions' '# Renamed' "$KEEP")"
EXTRA="--shard 2/2" expect "--shard I/N with I >= N exits 2" 2 "needs 0 <= I < N" "$(row any CLAUDE.md '# Repository conventions' '# Renamed' "$KEEP")"
out=$(bash "$RUN" --list 2>&1) && printf '%s' "$out" | grep -q '^hook-footprint-stray-write ' \
  && echo "PASS: --list names the live registry's rows" || { echo "FAIL: --list names the live registry's rows — $out"; rc=1; }

[ "$rc" = 0 ] && echo "ALL GATE-MUTATIONS RUNNER TESTS PASS"
exit "$rc"
