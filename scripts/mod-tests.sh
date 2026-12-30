#!/usr/bin/env bash
# mod-tests.sh — `claude plugin test` on every plugin whose hooks.json has `modules` and on templates/mods/kit-harness: FAILs a red test, a mod that no *.test.ts(x) is named after or imports from, hooks modules turned off (exit 1 or that text).
# Misses: a test that names a mod and asserts nothing about it, a module branch no test reaches, a mod that hooks/mods.ts does not import, types (no tsc), whether each `modules` entry exists and exports register (validate.sh: pc_mod_modules, pc_mod_kit). Standing: gate, a CI step and a pre-push check.
# Why, limits, history: rationale/derivations/scripts.md § scripts/mod-tests.sh
set -u
cd "$(dirname "$0")/.." || exit 2

command -v claude >/dev/null 2>&1 || { echo "FAIL: claude CLI not on PATH"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "FAIL: jq not on PATH — cannot read hooks.json modules"; exit 1; }

targets=()
for hj in plugins/*/hooks/hooks.json; do
  [ -f "$hj" ] || continue
  jq -e 'has("modules")' "$hj" >/dev/null 2>&1 && targets+=("${hj%/hooks/hooks.json}")
done
targets+=(templates/mods/kit-harness)

out="$(mktemp)" || exit 2
trap 'rm -f "$out"' EXIT
rc=0
for d in "${targets[@]}"; do
  # A plugin holds several mods, one per part, and the CLI only asks for one test file per plugin.
  for part in $(sed -n "s|^import .*parts/\([^/]*\)/.*|\1|p" "$d"/hooks/mods.ts 2>/dev/null | sort -u); do
    ls "$d/tests/$part"-*.test.ts* >/dev/null 2>&1 || grep -qs "parts/$part/" "$d"/tests/*.test.ts* \
      || { echo "FAIL $d: no test in $d/tests/ for the mod of parts/$part"; rc=1; }
  done
  if claude plugin test "$d" </dev/null >"$out" 2>&1 && ! grep -qF "hooks modules are turned off" "$out"; then
    echo "PASS $d"
  else
    echo "FAIL $d"; tail -n 20 "$out"; rc=1
  fi
done
exit $rc
