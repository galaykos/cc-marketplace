#!/usr/bin/env bash
# mod-tests-tests.sh — drives scripts/mod-tests.sh over fixture plugins with a stub `claude`: a mod with no test of its own fails, though another mod of the plugin has one; a test counts by its name or by its import.
# Misses: whether the real `claude plugin test` fails a red test (the CI step runs it).
set -u
cd "$(dirname "$0")/../.." || exit 1
rc=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/repo/scripts" "$T/repo/plugins/two/hooks" "$T/repo/plugins/two/tests"
cp scripts/mod-tests.sh "$T/repo/scripts/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$T/bin/claude"; chmod +x "$T/bin/claude"
echo '{"modules": ["./mods.ts"]}' > "$T/repo/plugins/two/hooks/hooks.json"
printf "import { register as a } from '../parts/one/hooks/one'\nimport { register as b } from '../parts/other/hooks/x'\n" > "$T/repo/plugins/two/hooks/mods.ts"
want() { # want <exit> <text or empty> <what>
  local out st
  out=$(PATH="$T/bin:$PATH" bash "$T/repo/scripts/mod-tests.sh" 2>&1); st=$?
  if [ "$st" = "$1" ] && { [ -z "$2" ] || printf '%s\n' "$out" | grep -qF "$2"; }; then echo "PASS: $3"; else echo "FAIL: $3 (exit $st): $out"; rc=1; fi
}
: > "$T/repo/plugins/two/tests/one-main.test.ts"
want 1 'no test in plugins/two/tests/ for the mod of parts/other' "a second mod without a test fails"
echo "import { register } from '../parts/other/hooks/x'" > "$T/repo/plugins/two/tests/x.test.ts"
want 0 '' "a test that imports the mod counts"
rm -f "$T/repo/plugins/two/tests/one-main.test.ts"
want 1 'for the mod of parts/one' "the same rule for the first mod"
exit $rc
