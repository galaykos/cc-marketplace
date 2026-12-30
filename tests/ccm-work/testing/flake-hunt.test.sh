#!/usr/bin/env bash
# Fixtures for plugins/testing/scripts/flake-hunt.sh.
#
# The classification is the deliverable, so it is what these lock. Detection alone
# would be satisfied by "something failed sometimes", which is the guess the script
# exists to replace. The three classes imply three different fixes; a scanner that
# merged them would be worse than the guess, because it would look authoritative.
#
# The fake runner is deterministic per case rather than random, so a fixture can
# never flake about flakes.
set -u
cd "$(dirname "$0")/../../../.." || exit 1
S=plugins/testing/scripts/flake-hunt.sh
rc=0
FX=$(mktemp -d); trap 'rm -rf "$FX"' EXIT

# A runner whose behaviour is driven by a counter file, so run K is predictable.
cat > "$FX/runner.sh" <<'EOF'
#!/bin/bash
c="$1"; shift
n=$(cat "$c" 2>/dev/null || echo 0); n=$((n+1)); printf '%s' "$n" > "$c"
[ -n "${ALWAYS_RED:-}" ] && echo "FAIL  always_red"
# fails on even-numbered runs only: intermittent in FIXED order
[ -n "${SOMETIMES:-}" ] && [ $((n % 2)) -eq 0 ] && echo "FAIL  sometimes_red"
# fails only when the shuffle flag set SHUFFLE=1
[ -n "${SHUFFLE:-}" ] && echo "FAIL  order_dependent"
exit 0
EOF
chmod +x "$FX/runner.sh"

run() { : > "$FX/c"; bash "$S" --cmd "ALWAYS_RED=${1:-} SOMETIMES=${2:-} bash $FX/runner.sh $FX/c" "${@:3}"; }

# --- classification ---------------------------------------------------------
out=$(run 1 1 --runs 6 2>&1)
if printf '%s' "$out" | grep -A2 'BROKEN' | grep -q 'always_red'; then
  echo "PASS: always-failing test classified BROKEN, not flaky"
else echo "FAIL: always-failing test not classified BROKEN"; rc=1; fi

if printf '%s' "$out" | grep -A2 'NON-DETERMINISTIC' | grep -q 'sometimes_red'; then
  echo "PASS: intermittent test classified NON-DETERMINISTIC"
else echo "FAIL: intermittent test not classified NON-DETERMINISTIC"; rc=1; fi

# A broken test must NOT be counted as a flake — that is the whole distinction.
if printf '%s' "$out" | grep -A2 'NON-DETERMINISTIC' | grep -q 'always_red'; then
  echo "FAIL: broken test leaked into the flake class"; rc=1
else echo "PASS: broken test kept out of the flake class"; fi

# --- order dependence needs the shuffle axis --------------------------------
: > "$FX/c"
out=$(bash "$S" --cmd "bash $FX/runner.sh $FX/c" --runs 4 --shuffle "; SHUFFLE=1 bash $FX/runner.sh $FX/c" 2>&1)
if printf '%s' "$out" | grep -A2 'ORDER-DEPENDENT' | grep -q 'order_dependent'; then
  echo "PASS: shuffle-only failure classified ORDER-DEPENDENT"
else echo "FAIL: shuffle-only failure not classified ORDER-DEPENDENT"; rc=1; fi

# Omitting --shuffle must SAY so. A clean run that silently never tested the
# commonest flake class is a false assurance, which is worse than no run.
: > "$FX/c"
out=$(bash "$S" --cmd "bash $FX/runner.sh $FX/c" --runs 3 2>&1)
if printf '%s' "$out" | grep -q 'ORDER-DEPENDENCE was not tested'; then
  echo "PASS: missing --shuffle is disclosed"
else echo "FAIL: missing --shuffle not disclosed"; rc=1; fi

# The N caveat must always print — 'no flakes at N=5' is not 'stable'.
if printf '%s' "$out" | grep -q '1-in-50 flake almost never'; then
  echo "PASS: sample-size caveat printed on a clean run"
else echo "FAIL: sample-size caveat missing"; rc=1; fi

# --- exit codes -------------------------------------------------------------
ec() { local label="$1" want="$2"; shift 2; "$@" >/dev/null 2>&1; local got=$?
  if [ "$got" = "$want" ]; then echo "PASS: $label (rc=$got)"
  else echo "FAIL: $label — want rc=$want, got $got"; rc=1; fi; }

: > "$FX/c"
ec "clean suite exits 0" 0 bash "$S" --cmd "bash $FX/runner.sh $FX/c" --runs 3
: > "$FX/c"
ec "flake exits 2" 2 bash "$S" --cmd "SOMETIMES=1 bash $FX/runner.sh $FX/c" --runs 6
ec "missing --cmd is a usage error" 3 bash "$S" --runs 3
ec "--runs 1 is a usage error" 3 bash "$S" --cmd "true" --runs 1
ec "non-integer --runs is a usage error" 3 bash "$S" --cmd "true" --runs abc

# --- baseline ratchet: a KNOWN flake must not fail the build twice -----------
: > "$FX/c"
bash "$S" --cmd "SOMETIMES=1 bash $FX/runner.sh $FX/c" --runs 6 --baseline "$FX/flakes.txt" --update-baseline >/dev/null 2>&1
if grep -q 'sometimes_red' "$FX/flakes.txt" 2>/dev/null; then
  echo "PASS: baseline records the known flake"
else echo "FAIL: baseline did not record the flake"; rc=1; fi
: > "$FX/c"
ec "known flake passes against baseline" 0 bash "$S" --cmd "SOMETIMES=1 bash $FX/runner.sh $FX/c" --runs 6 --baseline "$FX/flakes.txt"

# --- replayable seed: the runner's own seed flag, printed on failure, replayed by --seed ---
# This runner logs its arguments and fails under any shuffle, so every shuffled run fails.
cat > "$FX/seedrunner.sh" <<'EOF'
#!/bin/bash
log="$1"; shift
printf '%s\n' "$*" >> "$log"
case " $* " in *" --randomize "*|*"--order-by=random"*|*"-p randomly"*|*"-shuffle="*|*"--sequence.shuffle"*) echo "FAIL  order_dependent" ;; esac
exit 0
EOF
: > "$FX/seedlog"
out=$(bash "$S" --cmd "bash $FX/seedrunner.sh $FX/seedlog" --runs 2 --shuffle "--randomize" 2>&1)
first=$(sed -n 's/^--randomize --seed=\([0-9][0-9]*\)$/\1/p' "$FX/seedlog" | head -1)
if [ -n "$first" ] && printf '%s' "$out" | grep -q "shuffled #1 .*seed=$first"; then
  echo "PASS: each shuffled run gets a seed through the runner's flag, and the run line shows it"
else echo "FAIL: shuffled run seed not passed or not shown"; rc=1; fi
if printf '%s' "$out" | grep -A1 'replay a failing shuffled order' | grep -q -- "--seed $first"; then
  echo "PASS: a failing shuffled run prints its replay command"
else echo "FAIL: no replay line for the failing seed"; rc=1; fi

: > "$FX/seedlog"
out=$(bash "$S" --cmd "bash $FX/seedrunner.sh $FX/seedlog" --runs 3 --shuffle "--randomize" --seed 12345 2>&1)
# Fixed-order runs log an empty line; only the shuffled ones carry flags.
if [ "$(grep . "$FX/seedlog" | sort -u)" = "--randomize --seed=12345" ] && [ "$(grep -c . "$FX/seedlog")" = 3 ]; then
  echo "PASS: --seed 12345 replays that seed in every shuffled run"
else echo "FAIL: --seed did not replay the seed: $(grep . "$FX/seedlog" | sort -u | tr '\n' '|')"; rc=1; fi

for pair in "--order-by=random|--order-by=random --random-order-seed=12345" \
            "-p randomly|-p randomly --randomly-seed=12345" \
            "-shuffle=on|-shuffle=12345" \
            "--sequence.shuffle|--sequence.shuffle --sequence.seed=12345"; do
  flag=${pair%%|*}; want=${pair#*|}; : > "$FX/seedlog"
  bash "$S" --cmd "bash $FX/seedrunner.sh $FX/seedlog" --runs 2 --shuffle "$flag" --seed 12345 >/dev/null 2>&1
  if [ "$(grep . "$FX/seedlog" | sort -u)" = "$want" ]; then echo "PASS: --shuffle \"$flag\" replays as \"$want\""
  else echo "FAIL: --shuffle \"$flag\" sent \"$(grep . "$FX/seedlog" | sort -u | tr '\n' '|')\", want \"$want\""; rc=1; fi
done

# Every printed seed replays through --seed. Sixty shuffled runs: a generator reaching past --seed's range shows up.
: > "$FX/seedlog"
out=$(bash "$S" --cmd "bash $FX/seedrunner.sh $FX/seedlog" --runs 60 --shuffle "--randomize" 2>&1)
max=$(printf '%s\n' "$out" | sed -n 's/.*seed=\([0-9][0-9]*\)$/\1/p' | sort -n | tail -1)
: > "$FX/seedlog"
bash "$S" --cmd "bash $FX/seedrunner.sh $FX/seedlog" --runs 2 --shuffle "--randomize" --seed "$max" >/dev/null 2>&1; got=$?
if [ -n "$max" ] && [ "$got" != 3 ] && [ "$(grep . "$FX/seedlog" | sort -u)" = "--randomize --seed=$max" ]; then
  echo "PASS: the largest of 60 generated seeds ($max) replays through --seed"
else echo "FAIL: generated seed ${max:-none} did not replay through --seed (rc=$got)"; rc=1; fi
ec "--seed 999999999, the top of its range, is accepted (rc 2 is the flake, 3 would be a refusal)" 2 bash "$S" --cmd "bash $FX/seedrunner.sh $FX/seedlog" --runs 2 --shuffle "--randomize" --seed 999999999

# Nearest silent input: a shuffle flag flake-hunt does not know keeps its old behaviour, no seed claimed.
: > "$FX/c"
out=$(bash "$S" --cmd "bash $FX/runner.sh $FX/c" --runs 2 --shuffle "; true" 2>&1)
if printf '%s' "$out" | grep -qE 'seed=|replay a failing'; then
  echo "FAIL: an unknown shuffle flag was given a seed"; rc=1
else echo "PASS: an unknown shuffle flag runs verbatim, with no seed claimed"; fi

ec "--seed without --shuffle is a usage error" 3 bash "$S" --cmd "true" --seed 5
ec "a non-integer --seed is a usage error" 3 bash "$S" --cmd "true" --shuffle "--randomize" --seed abc
ec "--seed with an unknown shuffle flag is a usage error" 3 bash "$S" --cmd "true" --shuffle "--mystery" --seed 5

# --- a red run that names no test (gap-hunt probe TE1): judged by exit codes, per axis ----
# kind <n> <red-when> <output> <exit>: run n's red-when test against the counter decides; output is printf-ready.
mk() { cat > "$FX/$1.sh" <<EOF
n=\$(cat "$FX/$1.c" 2>/dev/null || echo 0); echo \$((n+1)) > "$FX/$1.c"
if $2; then printf '$3'; exit $4; else echo "all green"; exit 0; fi
EOF
: > "$FX/$1.c"; }
probe() { # name want-exit match absent args...
  local name="$1" want="$2" match="$3" absent="$4"; shift 4
  local out got; out=$(bash "$S" "$@" 2>&1); got=$?
  if [ "$got" = "$want" ] && { [ -z "$match" ] || printf '%s' "$out" | grep -qiE -- "$match"; } && { [ -z "$absent" ] || ! printf '%s' "$out" | grep -qiE -- "$absent"; }; then
    echo "PASS: $name (rc=$got)"
  else echo "FAIL: $name (rc=$got, want $want)"; rc=1; fi
}
mk rspec '[ $((n % 3)) = 1 ]' '  1) User is valid\n\nrspec ./spec/user_spec.rb:5 # User is valid\n4 examples, 1 failure\n' 1
probe "RSpec output, red 1 run in 3: flaky" 2 "NON-DETERMINISTIC" "no flakes detected" --cmd "bash $FX/rspec.sh" --runs 3
mk cargo '[ $((n % 3)) = 1 ]' 'test tests::adds ... FAILED\ntest result: FAILED. 3 passed; 1 failed\n' 101
probe "cargo test output, red 1 run in 3: flaky" 2 "" "no flakes detected" --cmd "bash $FX/cargo.sh" --runs 3
mk node '[ $((n % 3)) = 1 ]' 'not ok 1 - adds\n# fail 1\n' 1
probe "node:test output, red 1 run in 3: flaky" 2 "" "no flakes detected" --cmd "bash $FX/node.sh" --runs 3
mk red 'true' 'something broke\n' 1
probe "red in every run, no test named: BROKEN, exit 3" 3 "BROKEN" "no flakes detected" --cmd "bash $FX/red.sh" --runs 3
cat > "$FX/dur.sh" <<EOF
n=\$(cat "$FX/dur.c" 2>/dev/null || echo 0); echo \$((n+1)) > "$FX/dur.c"
printf '  FAIL  adds (%sms)\\n' "\$((n * 7 + 3))"; exit 1
EOF
: > "$FX/dur.c"
probe "always red, the duration in the line changes: one BROKEN test, not flaky" 0 "BROKEN" "NON-DETERMINISTIC|no flakes detected" --cmd "bash $FX/dur.sh" --runs 3
mk py '[ $((n % 3)) = 1 ]' 'FAILED tests/test_x.py::test_adds - assert 1 == 2\n' 1
probe "pytest output, red 1 run in 3: flaky (control)" 2 "test_adds" "" --cmd "bash $FX/py.sh" --runs 3
probe "a green suite: no flakes (benign)" 0 "no flakes detected" "" --cmd "true" --runs 3
cat > "$FX/shufrej.sh" <<'EOF'
case "$*" in *--random*) echo "unknown option --random"; exit 2 ;; esac; echo "all green"
EOF
probe "the runner rejects the shuffle flag: the shuffled axis did not run" 3 "shuffled.*did not run" "no flakes detected" --cmd "bash $FX/shufrej.sh" --runs 3 --shuffle "--random"
cat > "$FX/ord.sh" <<EOF
n=\$(cat "$FX/ord.c" 2>/dev/null || echo 0); echo \$((n+1)) > "$FX/ord.c"
case "\$*" in *--random*) [ \$((n % 2)) = 0 ] && { echo "1 failure"; exit 1; } ;; esac; echo "all green"
EOF
: > "$FX/ord.c"
probe "green in fixed order, red in some shuffled runs, no test named: order-dependent" 2 "order-dependent" "no flakes detected" --cmd "bash $FX/ord.sh" --runs 4 --shuffle "--random"
cat > "$FX/both.sh" <<EOF
n=\$(cat "$FX/both.c" 2>/dev/null || echo 0); echo \$((n+1)) > "$FX/both.c"
case "\$*" in *--random*) echo "unknown option"; exit 2 ;; esac; [ \$((n % 2)) = 1 ] && { echo "1 failure"; exit 1; }; echo "all green"
EOF
: > "$FX/both.c"
probe "the axes disagree: exit 2 wins over 3, and both verdicts print" 2 "NON-DETERMINISTIC.*" "" --cmd "bash $FX/both.sh" --runs 4 --shuffle "--random"
: > "$FX/both.c"; out=$(bash "$S" --cmd "bash $FX/both.sh" --runs 4 --shuffle "--random" 2>&1)
if printf '%s' "$out" | grep -q 'NON-DETERMINISTIC' && printf '%s' "$out" | grep -q 'did not run'; then echo "PASS: both verdicts print"; else echo "FAIL: both verdicts print"; rc=1; fi
out=$(run 1 "" --runs 3 2>&1)
if printf '%s' "$out" | grep -q 'no flakes detected'; then echo "FAIL: a named red test printed no flakes detected"; rc=1; else echo "PASS: a named always-red test never reads as no flakes detected"; fi
mk unb '[ $((n % 3)) = 1 ]' '1 failure\n' 1
probe "an unnamed failure is never written to a baseline, and the run still exits 2" 2 "" "" --cmd "bash $FX/unb.sh" --runs 3 --baseline "$FX/base.txt" --update-baseline
if [ ! -s "$FX/base.txt" ]; then echo "PASS: the baseline holds no unnamed failure"; else echo "FAIL: the baseline holds: $(cat "$FX/base.txt")"; rc=1; fi
printf 'some_known_flake\n' > "$FX/base.txt"; : > "$FX/unb.c"
probe "a baseline never excuses an unnamed failure" 2 "" "no NEW flakes" --cmd "bash $FX/unb.sh" --runs 3 --baseline "$FX/base.txt"

cat > "$FX/gonames.sh" <<EOF
n=\$(cat "$FX/gonames.c" 2>/dev/null || echo 0); echo \$((n+1)) > "$FX/gonames.c"
echo "--- FAIL: TestTimeout/1s (0.00s)"; [ \$((n % 3)) = 1 ] && echo "--- FAIL: TestTimeout/5s (0.00s)"; exit 1
EOF
: > "$FX/gonames.c"
probe "a name ending in a time (TestTimeout/1s, /5s) is not a duration: the flaky one stays flaky" 2 "TestTimeout/5s" "" --cmd "bash $FX/gonames.sh" --runs 3
cat > "$FX/crash.sh" <<EOF
n=\$(cat "$FX/crash.c" 2>/dev/null || echo 0); echo \$((n+1)) > "$FX/crash.c"
case "\$*" in *--random*) [ \$((n % 2)) = 1 ] && { echo "Segmentation fault"; exit 139; } ;; esac
echo "FAIL  always_broken"; exit 1
EOF
: > "$FX/crash.c"
probe "an unnamed shuffled crash beside a named red test is order-dependent" 2 "ORDER-DEPENDENT" "no flaky test detected" --cmd "bash $FX/crash.sh" --runs 4 --shuffle "--random"
cat > "$FX/replay.sh" <<'EOF'
case "$*" in *"rand:777"*) echo "1 example, 1 failure"; exit 1 ;; esac; echo "all green"
EOF
probe "replaying a failing seed that is red every time is order-dependent, not a rejected flag" 2 "ORDER-DEPENDENT.*seed 777|seed 777.*ORDER" "did not run" --cmd "bash $FX/replay.sh" --runs 3 --shuffle "--order random" --seed 777

[ "$rc" -eq 0 ] && echo "All flake-hunt fixtures passed."
exit "$rc"
