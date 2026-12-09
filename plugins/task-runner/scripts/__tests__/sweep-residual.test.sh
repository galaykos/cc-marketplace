#!/usr/bin/env bash
# Fixtures for plugins/task-runner/scripts/sweep-residual.sh.
#
# The fixture tree is the failure the gate exists for, seeded deliberately: twelve
# occurrences is the anecdote, but the SHAPE is what matters — one file a grep for
# the obvious form finds, one where the symbol is aliased before use, and one
# non-code carrier (a CI workflow). A model that edits the obvious file, runs a
# green suite over the paths that have tests, and reports the migration complete
# passes every other check in this repo. It must not pass this one.
set -u
cd "$(dirname "$0")/../../../.." || exit 1
S=plugins/task-runner/scripts/sweep-residual.sh
rc=0
FX=$(mktemp -d); trap 'rm -rf "$FX"' EXIT

command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not found"; exit 0; }

seed() {
  rm -rf "$FX"/*; mkdir -p "$FX/src" "$FX/.github/workflows"
  printf 'import axios from "axios"\naxios.get(a)\naxios.post(b)\n'  > "$FX/src/direct.ts"
  printf 'const http = axios\nhttp.get(c)\naxios.put(d)\n'           > "$FX/src/aliased.ts"
  printf 'run: npx axios-cli check\n'                                > "$FX/.github/workflows/ci.yml"
}

expect() { # label want args...
  local label="$1" want="$2"; shift 2
  bash "$S" "$@" >/dev/null 2>&1; local got=$?
  if [ "$got" = "$want" ]; then echo "PASS: $label (rc=$got)"
  else echo "FAIL: $label — want rc=$want, got $got"; rc=1; fi
}

seed
expect "freeze succeeds"                 0 --freeze  --id m1 --dir "$FX" --pattern 'axios'
expect "untouched tree is residual"      2 --measure --id m1 --dir "$FX"

# The exact failure mode: the obvious file is done, the aliased one and the CI
# carrier are not. A suite over src/direct.ts would be green here.
printf 'import x from "fetch"\nx.get(a)\n' > "$FX/src/direct.ts"
expect "partial migration still fails"   2 --measure --id m1 --dir "$FX"

printf 'const http = f\nhttp.get(c)\n' > "$FX/src/aliased.ts"
expect "non-code carrier alone fails"    2 --measure --id m1 --dir "$FX"

expect "allow WITHOUT a reason is a usage error" 3 --allow --id m1 --dir "$FX" --file "$FX/.github/workflows/ci.yml"
expect "allow with a reason succeeds"    0 --allow --id m1 --dir "$FX" --file "$FX/.github/workflows/ci.yml" --reason "external CLI, unrelated package"
expect "allowlisted survivor passes"     0 --measure --id m1 --dir "$FX"

# A file carrying the pattern that appeared AFTER the freeze is the case a
# one-shot grep cannot see at all: the target set moved under the migration.
printf 'axios.get(z)\n' > "$FX/src/added-later.ts"
expect "target set moved"                4 --measure --id m1 --dir "$FX"

expect "measure with no freeze"          5 --measure --id never --dir "$FX"
expect "freeze without a pattern"        3 --freeze  --id m2 --dir "$FX"
expect "no mode is a usage error"        3 --id m1 --dir "$FX"

# Residual must be recorded, not just reported — the state file is what makes
# "did this batch move the number" answerable after the fact.
seed
bash "$S" --freeze --id m3 --dir "$FX" --pattern 'axios' >/dev/null 2>&1
bash "$S" --measure --id m3 --dir "$FX" >/dev/null 2>&1
n=$(jq -r '.measurements | length' "$FX/.cc-artifacts/task-runner/sweep-m3.json" 2>/dev/null)
if [ "${n:-0}" -ge 1 ]; then echo "PASS: measurement recorded in state ($n)"
else echo "FAIL: measurement not recorded"; rc=1; fi

orig=$(jq -r '.original_total' "$FX/.cc-artifacts/task-runner/sweep-m3.json" 2>/dev/null)
if [ "${orig:-0}" -eq 6 ]; then echo "PASS: original total frozen (6)"
else echo "FAIL: original total wrong (got ${orig:-none}, want 6)"; rc=1; fi

# STATE ROOT (0.41.0): a --dir inside a git repo keeps its state at the repo ROOT. Before,
# `--dir src` left src/.cc-artifacts/task-runner/ beside the code it scanned.
G="$FX/g"; mkdir -p "$G/src"; git init -q "$G" 2>/dev/null
printf 'axios.get(a)\n' > "$G/src/a.ts"
expect "freeze with --dir in a subdirectory"       0 --freeze  --id m4 --dir "$G/src" --pattern 'axios'
if [ -f "$G/.cc-artifacts/task-runner/sweep-m4.json" ] && [ ! -e "$G/src/.claude" ] && [ ! -e "$G/src/.cc-artifacts" ]; then
  echo "PASS: state lands at the repo root, none beside the scanned dir"
else echo "FAIL: state not at the repo root (or a src/.claude/ or src/.cc-artifacts/ appeared)"; rc=1; fi
expect "measure finds the root-anchored state"      2 --measure --id m4 --dir "$G/src"

# A sweep frozen before 2026-11-14 keeps its state in .claude/task-runner/: measured from a one-time copy, which takes the
# measurement, while the old file and the pattern it holds stay out of the scan and as they were.
O="$FX/old"; mkdir -p "$O/src"; git init -q "$O" 2>/dev/null
printf 'axios.get(a)\n' > "$O/src/a.ts"
bash "$S" --freeze --id m5 --dir "$O" --pattern 'axios' >/dev/null 2>&1
mkdir -p "$O/.claude"; mv "$O/.cc-artifacts/task-runner" "$O/.claude/task-runner"; rmdir "$O/.cc-artifacts"
before=$(cksum < "$O/.claude/task-runner/sweep-m5.json")
expect "a sweep frozen under .claude/task-runner/ is measured" 2 --measure --id m5 --dir "$O"
if [ "$(jq -r '.measurements | length' "$O/.cc-artifacts/task-runner/sweep-m5.json" 2>/dev/null)" = 1 ] &&
   [ "$(cksum < "$O/.claude/task-runner/sweep-m5.json")" = "$before" ]; then
  echo "PASS: the measurement lands in the copy under .cc-artifacts/task-runner/, the old state untouched"
else echo "FAIL: legacy sweep state"; rc=1; fi
printf 'fetch(a)\n' > "$O/src/a.ts"
expect "once fixed, neither state file counts as residual" 0 --measure --id m5 --dir "$O"

# An option given no value is a usage error (0.68.12). Each runs under a 10 s cap where one exists, so a loop reads as a
# FAIL (124), never a hung harness.
cap=""; for b in timeout gtimeout; do command -v "$b" >/dev/null 2>&1 && { cap=$b; break; }; done
for args in "--measure --id" "--freeze --id m9 --pattern" "--freeze --id m9 --pattern x --dir" \
            "--allow --id m1 --file" "--allow --id m1 --file x --reason"; do
  if [ -n "$cap" ]; then out=$($cap 10 bash "$S" $args 2>&1); got=$?; else out=$(bash "$S" $args 2>&1); got=$?; fi
  last=${args##* }
  if [ "$got" = 3 ] && [ "$out" = "sweep-residual.sh: usage error: $last needs a value" ]; then echo "PASS: $last as the last argument is a usage error (rc=3)"
  else echo "FAIL: $last as the last argument — want rc=3 and '$last needs a value', got rc=$got: $out"; rc=1; fi
done

# The id lands in a file name (sweep-<id>.json), so it takes the id characters only; --glob was parsed and never read, and is gone.
expect "an id with a slash is a usage error"  3 --freeze --id ../x --dir "$FX" --pattern 'axios'
[ ! -e "$FX/.cc-artifacts/x.json" ] && [ ! -e "$FX/x.json" ] && echo "PASS: and nothing is written outside the state dir" || { echo "FAIL: an id with a slash wrote outside the state dir"; rc=1; }
expect "--glob is no option"                  3 --freeze --id m10 --dir "$FX" --pattern 'axios' --glob ts

[ "$rc" -eq 0 ] && echo "All sweep-residual fixtures passed."
exit "$rc"
