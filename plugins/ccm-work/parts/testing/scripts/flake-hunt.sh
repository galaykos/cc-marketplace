#!/usr/bin/env bash
# flake-hunt.sh — runs a test suite N times in fixed and (with --shuffle) randomized order and set-diffs the per-run failures to CLASSIFY each flake, not merely detect it.
# Misses: the cause (it observes, never diagnoses); a rare flake (N=5 finds 1-in-3 reliably, 1-in-50 almost never); test names outside the vitest/jest, pytest, go test and phpunit/pest shapes (such a red run is judged by exit code per axis).
# Why, limits, history: rationale/derivations/plugin-testing.md § plugins/testing/scripts/flake-hunt.sh (marketplace repository)

# Three shapes, each implying a different fix:
#
#   order-dependent   fails under shuffle, passes in fixed order
#                     → shared state between tests; fix per-test isolation
#   non-deterministic fails in FIXED order across different seeds/runs
#                     → clock, network, concurrency; freeze time, stub the network
#   broken            failed in EVERY fixed run — red, not intermittent
#                     → read the failure; this one is not a flake at all
#
#   flake-hunt.sh --cmd "<test command>" [--runs N] [--shuffle "<flag>"] [--seed N]
#                 [--baseline FILE] [--update-baseline]
#
#   With a --shuffle flag it knows (PHPUnit/Pest, Jest, Vitest, pytest-randomly, go test,
#   RSpec), each shuffled run gets its own seed through the runner's seed flag, a failing
#   run prints that seed, and --seed N replays exactly that order in every shuffled run.
#
# Exit: 0 no flakes (or none new vs baseline; a named test red in every run is BROKEN and still 0) · 2 flake detected
#       · 3 cannot run, or red with no test named in every fixed run (BROKEN) or every shuffled run · 2 wins over 3
set -u
PROG=${0##*/}

cmd="" ; runs=5 ; shuffle="" ; seed="" ; baseline="" ; update=0
while [ $# -gt 0 ]; do
  case "$1" in
    --cmd) cmd="${2:-}"; shift 2 ;;
    --runs) runs="${2:-5}"; shift 2 ;;
    --shuffle) shuffle="${2:-}"; shift 2 ;;
    --seed) seed="${2:-}"; shift 2 ;;
    --baseline) baseline="${2:-}"; shift 2 ;;
    --update-baseline) update=1; shift ;;
    -h|--help) grep -E '^#' "$0" | sed 's/^#!.*//; s/^# \{0,1\}//'; exit 0 ;;
    *) printf '%s: unknown argument %s\n' "$PROG" "$1" >&2; exit 3 ;;
  esac
done

[ -n "$cmd" ] || { printf '%s: --cmd "<test command>" is required\n' "$PROG" >&2; exit 3; }
printf '%s' "$runs" | grep -qE '^[0-9]+$' || { printf '%s: --runs must be an integer\n' "$PROG" >&2; exit 3; }
[ "$runs" -ge 2 ] || { printf '%s: --runs must be at least 2 — one run cannot show variance\n' "$PROG" >&2; exit 3; }

# The runner's own seed flag for each --shuffle value (read from each runner's CLI source, 2026-11).
seeded() { # shuffle seed -> the order flags with that seed; returns 1 for a runner not listed
  case "$1" in
    --order-by=random|"--order-by random"|--random-order) printf '%s' "$1 --random-order-seed=$2" ;; # PHPUnit 9.6-13.4, Pest
    --randomize) printf '%s' "--randomize --seed=$2" ;;                                               # Jest
    --sequence.shuffle) printf '%s' "--sequence.shuffle --sequence.seed=$2" ;;                         # Vitest
    "-p randomly") printf '%s' "-p randomly --randomly-seed=$2" ;;                                     # pytest-randomly
    -shuffle=on|"-shuffle on") printf '%s' "-shuffle=$2" ;;                                            # go test
    "--order random"|"--order rand"|--order=random|--order=rand) printf '%s' "--order rand:$2" ;;      # RSpec
    *) return 1 ;;
  esac
}
if [ -n "$seed" ]; then
  printf '%s' "$seed" | grep -qE '^[1-9][0-9]{0,8}$' || { printf '%s: --seed must be a positive integer below 10^9\n' "$PROG" >&2; exit 3; }
  [ -n "$shuffle" ] || { printf '%s: --seed replays a shuffled order, so it needs --shuffle\n' "$PROG" >&2; exit 3; }
  seeded "$shuffle" 1 >/dev/null || { printf '%s: flake-hunt does not know the seed flag for --shuffle "%s"; put the seeded flag in --shuffle itself\n' "$PROG" "$shuffle" >&2; exit 3; }
fi

WORK=$(mktemp -d) || exit 3
trap 'rm -rf "$WORK"' EXIT

# Several runner shapes on purpose: the point is to name the test when possible, not to support one runner.
extract_failures() { # file -> names, one per line
  {
    grep -oE '^[[:space:]]*(FAIL|✕|×|✗)[[:space:]]+.*' "$1" 2>/dev/null | sed -E 's/^[[:space:]]*(FAIL|✕|×|✗)[[:space:]]+//'
    grep -oE '^FAILED [^ ]+' "$1" 2>/dev/null | sed 's/^FAILED //'          # pytest
    grep -oE '^--- FAIL: [^ ]+' "$1" 2>/dev/null | sed 's/^--- FAIL: //'    # go test
    grep -oE '^[0-9]+\) [^ ].*' "$1" 2>/dev/null | sed -E 's/^[0-9]+\) //'  # phpunit
  } | sed -E 's/[[:space:]]*$//; s/[[:space:]]+[([][0-9]+([.][0-9]+)?[[:space:]]*(ms|s)[])]$//' | sort -u # a bracketed duration after a space changes between runs; TestTimeout/1s keeps its name
}

run_once() { # label extra-args outfile [note] -> writes rc to <outfile>.rc
  local label="$1" extra="$2" out="$3"
  # shellcheck disable=SC2086
  ( eval "$cmd $extra" ) > "$out" 2>&1
  printf '%s' "$?" > "$out.rc"
  printf '  %-22s rc=%s  failures=%s%s\n' "$label" "$(cat "$out.rc")" "$(extract_failures "$out" | wc -l | tr -d ' ')" "${4:+  $4}"
}

printf 'flake-hunt: %s run(s) fixed order' "$runs"
[ -n "$shuffle" ] && printf ' + %s run(s) shuffled (%s)' "$runs" "$shuffle"
printf '\ncommand: %s\n\n' "$cmd"

printf 'fixed order:\n'
for i in $(seq 1 "$runs"); do run_once "fixed #$i" "" "$WORK/fixed.$i"; done

if [ -n "$shuffle" ]; then
  printf '\nrandomized order:\n'
  [ -n "$seed" ] && printf '  replaying seed %s in every shuffled run\n' "$seed"
  for i in $(seq 1 "$runs"); do
    s=${seed:-$(( (RANDOM << 15 | RANDOM) % 999999999 + 1 ))} # the range --seed accepts
    if extra=$(seeded "$shuffle" "$s"); then
      printf '%s\n' "$s" > "$WORK/shuf.$i.seed"
      run_once "shuffled #$i" "$extra" "$WORK/shuf.$i" "seed=$s"
    else
      run_once "shuffled #$i" "$shuffle" "$WORK/shuf.$i"
    fi
  done
fi

cat "$WORK"/fixed.*[0-9] 2>/dev/null >/dev/null
fixed_fail_union=$(for i in $(seq 1 "$runs"); do extract_failures "$WORK/fixed.$i"; done | sort -u)
fixed_fail_inter=$(for i in $(seq 1 "$runs"); do extract_failures "$WORK/fixed.$i"; done | sort | uniq -c \
  | awk -v n="$runs" '$1==n {sub(/^ *[0-9]+ /,""); print}')
shuf_fail_union=""
if [ -n "$shuffle" ]; then
  shuf_fail_union=$(for i in $(seq 1 "$runs"); do extract_failures "$WORK/shuf.$i"; done | sort -u)
fi

# Failed in every fixed run is broken, not a flake: calling it one sends the reader hunting nondeterminism in a red test.
broken="$fixed_fail_inter"
nondet=$(comm -23 <(printf '%s\n' "$fixed_fail_union" | sed '/^$/d') <(printf '%s\n' "$broken" | sed '/^$/d'))
order_dep=""
if [ -n "$shuffle" ]; then
  order_dep=$(comm -13 <(printf '%s\n' "$fixed_fail_union" | sed '/^$/d') <(printf '%s\n' "$shuf_fail_union" | sed '/^$/d'))
fi

printf '\n--- classification ---\n'
emit() { # label fix names
  local names; names=$(printf '%s\n' "$3" | sed '/^$/d')
  [ -n "$names" ] || return 0
  printf '\n%s\n  fix lane: %s\n' "$1" "$2"
  printf '%s\n' "$names" | sed 's/^/    /'
}
emit "BROKEN (failed in every fixed run — not flaky)" \
     "read the failure; this test is red, not intermittent" "$broken"
emit "NON-DETERMINISTIC (fails in fixed order, not every time)" \
     "clock, network or concurrency — freeze time, stub the network, remove sleeps" "$nondet"
emit "ORDER-DEPENDENT (only fails under shuffle)" \
     "shared state between tests — isolate per-test fixtures, reset globals in teardown" "$order_dep"

if [ -n "$shuffle" ]; then
  replay=""
  for i in $(seq 1 "$runs"); do
    { [ "$(cat "$WORK/shuf.$i.rc")" != 0 ] || [ -n "$(extract_failures "$WORK/shuf.$i")" ]; } || continue
    if [ -f "$WORK/shuf.$i.seed" ]; then
      s=$(cat "$WORK/shuf.$i.seed")
      replay="$replay  shuffled #$i, seed $s: bash $(printf '%q' "$0") --cmd $(printf '%q' "$cmd") --shuffle $(printf '%q' "$shuffle") --seed $s"$'\n'
      replay="$replay      or the runner alone: $cmd $(seeded "$shuffle" "$s")"$'\n'
    else
      replay="  a shuffled run failed, but flake-hunt does not know the seed flag for \"$shuffle\"; read the seed from the runner's output"$'\n'
      break
    fi
  done
  [ -n "$replay" ] && printf '\nreplay a failing shuffled order (same seed, same order):\n%s' "$replay"
fi

# A red run that names no test (RSpec, cargo, node --test print shapes extract_failures does not read): judged by exit codes, per axis.
red_unnamed() { # prefix -> how many of that axis's runs ended non-zero with no test named
  local n=0 i; for i in $(seq 1 "$runs"); do
    [ "$(cat "$WORK/$1.$i.rc")" != 0 ] && [ -z "$(extract_failures "$WORK/$1.$i")" ] && n=$((n + 1)); done; echo "$n"
}
red_any() { # prefix -> how many of that axis's runs ended non-zero or named a failing test
  local n=0 i; for i in $(seq 1 "$runs"); do
    { [ "$(cat "$WORK/$1.$i.rc")" != 0 ] || [ -n "$(extract_failures "$WORK/$1.$i")" ]; } && n=$((n + 1)); done; echo "$n"
}
uf=$(red_unnamed fixed); rf=$(red_any fixed); us=0; [ -n "$shuffle" ] && us=$(red_unnamed shuf)
verdict2=0; verdict3=0
if [ "$uf" -eq "$runs" ]; then
  printf '\nBROKEN (every fixed run red, no test named)\n  fix lane: read the output; the suite is red, not intermittent\n'; verdict3=1
elif [ "$uf" -gt 0 ]; then
  printf '\nNON-DETERMINISTIC (%s of %s fixed runs red, no test named)\n  fix lane: clock, network or concurrency; rerun one red run alone to name the test\n' "$uf" "$runs"; verdict2=1
fi
if [ -n "$shuffle" ] && [ "$us" -gt 0 ]; then
  if [ "$us" -eq "$runs" ] && [ -n "$seed" ] && [ "$uf" -eq 0 ]; then
    printf '\nORDER-DEPENDENT (seed %s red in every shuffled run, no test named)\n  fix lane: this replay is the repro to fix against\n' "$seed"; verdict2=1
  elif [ "$us" -eq "$runs" ]; then
    printf '\nSHUFFLED AXIS: every shuffled run red, no test named: the shuffled axis did not run, or fails in every order\n  fix lane: check the runner takes "%s"; then read one shuffled run'"'"'s output\n' "$shuffle"; verdict3=1
  elif [ "$uf" -eq 0 ]; then
    printf '\nORDER-DEPENDENT (%s of %s shuffled runs red with no test named, no fixed run so)\n  fix lane: shared state between tests; replay a red seed below to name the test\n' "$us" "$runs"; verdict2=1
  else
    printf '\nshuffled: %s of %s runs red with no test named, beside fixed runs red with no test named\n' "$us" "$runs"
  fi
fi
unnamed_exit() { [ "$verdict2" = 1 ] && exit 2; [ "$verdict3" = 1 ] && exit 3; }

flaky=$(printf '%s\n%s\n' "$nondet" "$order_dep" | sed '/^$/d' | sort -u)
count=$(printf '%s\n' "$flaky" | sed '/^$/d' | wc -l | tr -d ' ')

if [ -z "$shuffle" ]; then
  printf '\nnote: no --shuffle flag given, so ORDER-DEPENDENCE was not tested — the\n'
  printf '      single most common flake class is invisible in this run. Pass your\n'
  printf '      runner'"'"'s randomize flag, e.g. --shuffle "--sequence.shuffle" (vitest),\n'
  printf '      "-p randomly" (pytest-randomly), "-shuffle=on" (go test).\n'
fi
printf '\nnote: %s runs per axis. A 1-in-3 flake shows up reliably at this N; a\n' "$runs"
printf '      1-in-50 flake almost never does. No finding is not a stable suite.\n'

if [ -n "$baseline" ]; then
  if [ "$update" -eq 1 ]; then
    printf '%s\n' "$flaky" | sed '/^$/d' | sort -u > "$baseline"
    printf '\nbaseline written: %s (%s known flake(s); a run that names no test is never written)\n' "$baseline" "$count"
    unnamed_exit; exit 0
  fi
  if [ -f "$baseline" ]; then
    newly=$(comm -13 <(sort -u "$baseline") <(printf '%s\n' "$flaky" | sed '/^$/d' | sort -u))
    if [ -n "$newly" ]; then
      printf '\nNEW flake(s) not in the baseline:\n'; printf '%s\n' "$newly" | sed 's/^/    /'
      exit 2
    fi
    unnamed_exit
    printf '\nno NEW flakes vs %s\n' "$baseline"
    exit 0
  fi
fi

[ "$count" -gt 0 ] && exit 2
unnamed_exit
rs=0; [ -n "$shuffle" ] && rs=$(red_any shuf)
if [ "$rf" -gt 0 ] || [ "$rs" -gt 0 ]; then
  printf '\nno flaky test detected; the suite is red (see BROKEN above).\n'
else
  printf '\nno flakes detected.\n'
fi
exit 0
