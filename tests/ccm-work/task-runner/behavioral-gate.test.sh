#!/usr/bin/env bash
# Tests behavioral-gate.sh (B1: classify + own-tests + empty-detect + zero-check).
#
# Asserts the FIVE acceptance outcomes across BOTH node --test and pytest:
#   1. empty-suite      (node describe-with-no-it  AND pytest file w/ no test_ fn) -> 2
#   2. proper-suite     (node & pytest, >=1 real assertion)                        -> 0
#   3. docs-only        (no runner resolvable)                                     -> 0 no-executable-surface
#   4. no-behavioral    (runner resolves, no test file at all; node & pytest)      -> 2
#   5. fail-closed      (package.json script emits no parseable test count)        -> 2
#
# SAFETY: every fixture is built under a mktemp -d workspace and the gate is always
# invoked with CWD set to a throwaway fixture dir — it only ever runs tests inside
# disposable temp trees, never the repo the gate sits in: a committed copy under $WS. Each case
# snapshots that repo's `git status --porcelain` before/after and asserts it is
# byte-identical, proving the gate left the caller's tree untouched.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
command -v node >/dev/null 2>&1 || { printf 'FAIL: node is required to run these tests\n'; exit 1; }

WS=$(mktemp -d)
trap 'chmod -R u+rwx "$WS" 2>/dev/null; rm -rf "$WS"' EXIT
repo_root="$WS/gate-repo"; mkdir "$repo_root"; cp "$here"/../*.sh "$repo_root/"
( cd "$repo_root" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm scripts )
BG="$repo_root/behavioral-gate.sh"
[ -x "$BG" ] || { printf 'FAIL: behavioral-gate.sh not executable at %s\n' "$BG"; exit 1; }
pass=0; fail=0
unset BEHAVIORAL_GATE_TIMEOUT BEHAVIORAL_GATE_TOTAL   # the default-cap and deadline cases read the script's own defaults

git_snap() { ( cd "$repo_root" && git status --porcelain ); }

# ---- pytest: use the real binary if present, else a deterministic collection
# stub (card: "if pytest absent, use a stub emitting pytest's exit 5"). The stub
# mimics pytest collection: exit 5 when no `def test_` exists, else exit 0.
PYBIN="$WS/bin"; mkdir -p "$PYBIN"
if command -v pytest >/dev/null 2>&1; then
  PYTEST_MODE="real"
else
  PYTEST_MODE="stub"
  cat > "$PYBIN/pytest" <<'STUB'
#!/usr/bin/env bash
if grep -rEq --include='test_*.py' --include='*_test.py' '^[[:space:]]*def[[:space:]]+test_' . 2>/dev/null; then
  echo "1 passed (stub)"; exit 0
else
  echo "no tests ran (stub)"; exit 5
fi
STUB
  chmod +x "$PYBIN/pytest"
fi
export PATH="$PYBIN:$PATH"
printf 'pytest mode: %s\n' "$PYTEST_MODE"

# ---- go: a deterministic `go` stub so verdict_go's multi-package and build-failed
# branches are reproducible with no real toolchain. Invoked as `go test ./...`, it
# prints the fixture's ./.gostub.out and exits ./.gostub.rc (both in the gate's CWD).
GOBIN="$WS/gobin"; mkdir -p "$GOBIN"
cat > "$GOBIN/go" <<'STUB'
#!/usr/bin/env bash
[ -f ./.gostub.out ] && cat ./.gostub.out
if [ -f ./.gostub.rc ]; then exit "$(cat ./.gostub.rc)"; fi
exit 0
STUB
chmod +x "$GOBIN/go"
export PATH="$GOBIN:$PATH"

# ---- php / rust / ruby / java stubs (SW 1, 2026-09-22). Same deterministic shape as
# the `go` stub above: each prints the fixture's ./<name>.out and exits ./<name>.rc.
# The .out bodies below are VERBATIM output captured from real runs on 2026-09-22 —
# PHPUnit 13.3, cargo 1.98.1, rspec 3.13.6, Gradle 9.7.1 — because CI has none of those
# four toolchains and a stub that invents its runner's wording proves nothing. The
# real-runner probes are recorded in the plugin CHANGELOG entry for 0.38.0.
LANGBIN="$WS/langbin"; mkdir -p "$LANGBIN"
mk_stub() { # mk_stub <path> <out-file> <rc-file>
  cat > "$1" <<STUB
#!/usr/bin/env bash
[ -f ./$2 ] && cat ./$2
if [ -f ./$3 ]; then exit "\$(cat ./$3)"; fi
exit 0
STUB
  chmod +x "$1"
}
mk_stub "$LANGBIN/cargo" .cargostub.out .cargostub.rc
mk_stub "$LANGBIN/rspec" .rspecstub.out .rspecstub.rc
export PATH="$LANGBIN:$PATH"

# ---- case harness: exit code + optional stderr label + live-tree-untouched ----
# usage: case_run <desc> <workdir> <expected_rc> [--label <substr>]... -- <gate args...>
case_run() {
  local desc="$1" wd="$2" exp="$3"; shift 3
  local -a labels; labels=()
  while [ "${1:-}" = "--label" ]; do labels+=("$2"); shift 2; done
  [ "${1:-}" = "--" ] && shift
  local before after out rc ok reason l
  before=$(git_snap)
  set +e
  out=$( cd "$wd" && "$BG" "$@" 2>&1 )
  rc=$?
  set -e
  after=$(git_snap)
  ok=1; reason=""
  [ "$rc" = "$exp" ] || { ok=0; reason="rc=$rc want=$exp"; }
  for l in ${labels[@]+"${labels[@]}"}; do
    if ! printf '%s\n' "$out" | grep -q -- "$l"; then ok=0; reason="${reason:+$reason; }missing verdict label '$l'"; fi
  done
  if [ "$before" != "$after" ]; then
    ok=0; reason="${reason:+$reason; }git-status CHANGED (live tree mutated!)"
  fi
  if [ "$ok" = 1 ]; then
    printf 'PASS: %s (rc=%s, tree-untouched)\n' "$desc" "$rc"; pass=$((pass+1))
  else
    printf 'FAIL: %s (%s)\n' "$desc" "$reason"; fail=$((fail+1))
    printf '%s\n' "$out" | sed 's/^/    | /'
  fi
}

# ---- 1a. node --test empty suite (declared, zero tests) -> empty-suite (2) ----
N1="$WS/node-empty"; mkdir -p "$N1"
cat > "$N1/impl.js" <<'JS'
module.exports = function () { return 42; };
JS
cat > "$N1/feature.test.js" <<'JS'
const { describe } = require('node:test');
// suite declared but ZERO tests inside -> node reports "tests 0"
describe('feature', () => {});
JS
case_run "node --test empty suite -> empty-suite(2)" "$N1" 2 --label 'empty-suite' -- --changed impl.js

# ---- 1b. pytest empty suite (no test_ fn) -> empty-suite (2) ----
P1="$WS/py-empty"; mkdir -p "$P1"
cat > "$P1/impl.py" <<'PY'
def feature():
    return 42
PY
cat > "$P1/test_feature.py" <<'PY'
# present but defines ZERO test_ functions -> pytest exit 5 (no tests collected)
x = 1 + 1
PY
case_run "pytest empty suite -> empty-suite(2)" "$P1" 2 --label 'empty-suite' -- --changed impl.py

# ---- 2a. node --test real assertion -> covered (0) ----
N2="$WS/node-proper"; mkdir -p "$N2"
cat > "$N2/impl.js" <<'JS'
module.exports = function add(a, b) { return a + b; };
JS
cat > "$N2/add.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const add = require('./impl.js');
test('adds', () => { assert.strictEqual(add(2, 3), 5); });
JS
case_run "node --test real assertion -> covered(0)" "$N2" 0 --label 'covered' -- --changed impl.js

# ---- 2b. pytest real assertion -> covered (0) ----
P2="$WS/py-proper"; mkdir -p "$P2"
cat > "$P2/impl.py" <<'PY'
def add(a, b):
    return a + b
PY
cat > "$P2/test_add.py" <<'PY'
def test_add():
    assert 2 + 3 == 5
PY
case_run "pytest real assertion -> covered(0)" "$P2" 0 --label 'covered' -- --changed impl.py

# ---- 3. docs-only changed-list (no runner) -> no-executable-surface (0) ----
D3="$WS/docs"; mkdir -p "$D3"
printf '# readme\n' > "$D3/README.md"
printf '{"a":1}\n'  > "$D3/data.json"
case_run "docs-only -> no-executable-surface(0)" "$D3" 0 --label 'no-executable-surface' -- --changed 'README.md data.json'

# ---- 3b. prose template (.tmpl) classifies doc, not opaque -> no-executable-surface (0) ----
printf '# tmpl\n' > "$D3/agent.md.tmpl"
case_run "tmpl-is-doc -> no-executable-surface(0)" "$D3" 0 --label 'no-executable-surface' -- --changed 'README.md agent.md.tmpl'

# ---- 3d. a shell script is executable surface (2026-12-06). `.sh` sat in the doc class, so a shell-only diff
#     ended no-executable-surface with nothing run; SKILL.md "What it does" 1 says a run cannot dodge the gate.
printf '#!/bin/sh\necho deployed\n' > "$D3/deploy.sh"
case_run "a .sh-only diff needs a runner -> no-behavioral-coverage(2)" "$D3" 2 --label 'no-behavioral-coverage' -- --changed deploy.sh
case_run "a .sh beside docs still needs a runner -> no-behavioral-coverage(2)" "$D3" 2 --label 'no-behavioral-coverage' -- --changed 'README.md deploy.sh'
printf '#!/bin/sh\necho "3 tests, 0 failures"\n' > "$D3/sh-harness"; chmod +x "$D3/sh-harness"
case_run "a .sh diff with its shell harness as --runner -> covered(0)" "$D3" 0 --label 'VERDICT: covered' -- --changed deploy.sh --runner './sh-harness::^0 tests'
# A --help smoke proves the script starts, not that the change works: an --entrypoint never stands in for a suite (SKILL.md step 3).
chmod +x "$D3/deploy.sh"
case_run "a .sh-only diff with a smokable --entrypoint still needs a runner -> no-behavioral-coverage(2)" "$D3" 2 --label 'no-behavioral-coverage' -- --changed deploy.sh --entrypoint ./deploy.sh
rm -f "$D3/deploy.sh" "$D3/sh-harness"

# ---- 3c. a list FILE of changed paths expands to its lines, never one .txt "doc" ----
printf 'impl.py\n' > "$P2/changed.txt"
case_run "list file changed.txt -> its paths, covered(0)" "$P2" 0 --label 'covered' -- --changed changed.txt
printf 'impl.py\n' > "$P2/files.dat"
case_run "@list file -> its paths, covered(0)" "$P2" 0 --label 'covered' -- --changed @files.dat
case_run "@ on a missing list file -> usage(3)" "$P2" 3 -- --changed @nope.txt
printf 'release notes for the team\n' > "$D3/notes.txt"
case_run "a prose .txt stays doc -> no-executable-surface(0)" "$D3" 0 --label 'no-executable-surface' -- --changed notes.txt
rm -f "$P2/changed.txt" "$P2/files.dat" "$D3/notes.txt"
TL="$WS/tracked-list"; mkdir -p "$TL"
printf 'def f():\n    return 1\n' > "$TL/impl.py"
printf 'impl.py\n' > "$TL/paths.txt"
( cd "$TL" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm fixture )
case_run "a git-tracked .txt naming paths is the changed file -> no-executable-surface(0)" "$TL" 0 --label 'no-executable-surface' -- --changed paths.txt
AT="$WS/at-path"; mkdir -p "$AT/@scope/pkg"
printf 'def f():\n    return 1\n' > "$AT/@scope/pkg/i.py"
case_run "a real path starting with @ is a changed file, not a list -> no-behavioral-coverage(2)" "$AT" 2 --label 'no-behavioral-coverage' -- --changed @scope/pkg/i.py

# ---- 4a. js changed, NO test file -> no-behavioral-coverage (2) ----
N4="$WS/node-nocov"; mkdir -p "$N4"
cat > "$N4/impl.js" <<'JS'
module.exports = function () { return 1; };
JS
case_run "js changed, no test file -> no-behavioral-coverage(2)" "$N4" 2 --label 'no-behavioral-coverage' -- --changed impl.js

# ---- 4b. py changed, NO test file -> no-behavioral-coverage (2) ----
P4="$WS/py-nocov"; mkdir -p "$P4"
cat > "$P4/impl.py" <<'PY'
def f():
    return 1
PY
case_run "py changed, no test file -> no-behavioral-coverage(2)" "$P4" 2 --label 'no-behavioral-coverage' -- --changed impl.py

# ---- 5. package.json script w/ no parseable count -> fail-closed (2) ----
F5="$WS/pkg-failclosed"; mkdir -p "$F5"
cat > "$F5/impl.js" <<'JS'
module.exports = function () { return 1; };
JS
cat > "$F5/package.json" <<'JSON'
{
  "name": "fixture",
  "version": "1.0.0",
  "scripts": { "test": "echo ran-something-with-no-test-count" }
}
JSON
case_run "runner w/ no empty-signal (unparseable count) -> fail-closed(2)" "$F5" 2 --label 'unverifiable-suite' -- --changed impl.js

# ---- card 07: entrypoint smoke + differential dead-flag -----------------------
# Each fixture pairs a covered JS suite (so the gate reaches the entrypoint seam)
# with a temp-dir entrypoint. The gate EXECUTES shell entrypoints, so every bin is
# non-destructive (echo-only) and lives under $WS (never the live repo); case_run
# still snapshots git status before/after and asserts byte-identical.
mk_covered() {
  local d="$1"; mkdir -p "$d"
  cat > "$d/impl.js" <<'JS'
module.exports = function () { return 1; };
JS
  cat > "$d/smoke.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
test('smoke', () => { assert.strictEqual(1, 1); });
JS
}

# ---- 6. dead-flag entrypoint: --flag parsed but unwired (identical output) -> dead-affordance(2)
E6="$WS/ep-dead"; mk_covered "$E6"
cat > "$E6/dead-bin" <<'BIN'
#!/usr/bin/env bash
# parses --flag but NEVER wires it: output is identical WITH or WITHOUT the flag
for a in "$@"; do case "$a" in --flag) : ;; esac; done
echo "mode=default"
echo "result=constant"
exit 0
BIN
chmod +x "$E6/dead-bin"
case_run "dead-flag entrypoint (parsed, unwired) -> dead-affordance(2)" "$E6" 2 --label 'dead-affordance' -- \
  --changed impl.js --entrypoint ./dead-bin --differential '--flag::mode=flagged::mode=default'

# ---- 7. wired-flag entrypoint: --flag changes output as declared -> covered(0)
E7="$WS/ep-wired"; mk_covered "$E7"
cat > "$E7/wired-bin" <<'BIN'
#!/usr/bin/env bash
seen=0
for a in "$@"; do
  case "$a" in
    --flag) seen=1 ;;
    --help) echo "usage: wired-bin [--flag]"; exit 0 ;;
  esac
done
if [ "$seen" = 1 ]; then echo "mode=flagged"; else echo "mode=default"; fi
exit 0
BIN
chmod +x "$E7/wired-bin"
case_run "wired-flag entrypoint (observable differs) -> covered(0)" "$E7" 0 --label 'covered' -- \
  --changed impl.js --entrypoint ./wired-bin --differential '--flag::mode=flagged::mode=default'

# ---- 8. crash-on-invoke entrypoint -> entrypoint-error(2)
E8="$WS/ep-crash"; mk_covered "$E8"
cat > "$E8/crash-bin" <<'BIN'
#!/usr/bin/env bash
echo "boom: cannot initialize" >&2
exit 1
BIN
chmod +x "$E8/crash-bin"
case_run "crash-on-invoke entrypoint -> entrypoint-error(2)" "$E8" 2 --label 'entrypoint-error' -- \
  --changed impl.js --entrypoint ./crash-bin

# ---- 9. .md command entrypoint (prompt doc) -> not-shell-smokable report, exit(0)
E9="$WS/ep-md"; mk_covered "$E9"
cat > "$E9/command.md" <<'MD'
# /demo:command
Runs the demo with $ARGUMENTS.
MD
case_run ".md command entrypoint -> not-shell-smokable report, exit(0)" "$E9" 0 --label 'not-shell-smokable' -- \
  --changed impl.js --entrypoint ./command.md

# ---- gate-correctness regression cases (each proves a specific false-verdict bug
# ---- is now caught; each fails against the OLD logic, i.e. is non-vacuous) --------

# ---- G1. jest --passWithNoTests false-PASS: the flag disables the empty signal;
# jest prints "Test Suites: 1 passed" + "Tests: 0 total" and exits 0. The gate must
# refuse it (unverifiable-suite), NOT read the suite-count line as covered. (fix a)
GJ1="$WS/pkg-passwithnotests"; mkdir -p "$GJ1"
cat > "$GJ1/impl.js" <<'JS'
module.exports = () => 42;
JS
cat > "$GJ1/jest-stub.sh" <<'STUB'
#!/usr/bin/env bash
# emulate `jest --passWithNoTests` on a zero-test suite: green suite line, 0 tests.
echo "Test Suites: 1 passed, 1 total"
echo "Tests:       0 total"
echo "Snapshots:   0 total"
exit 0
STUB
cat > "$GJ1/package.json" <<'JSON'
{ "name": "fx", "version": "1.0.0", "scripts": { "test": "sh ./jest-stub.sh --passWithNoTests" } }
JSON
case_run "jest --passWithNoTests (empty masked green) -> unverifiable-suite(2)" "$GJ1" 2 --label 'unverifiable-suite' -- --changed impl.js

# ---- G2. jest empty false-PASS via output anchoring (NO --passWithNoTests flag in
# the script, so this exercises the 'Tests:' count anchor independently): a run printing
# "Test Suites: 1 passed" + "Tests: 0 total" must NOT be covered. (fix b)
GJ2="$WS/pkg-suiteline-green"; mkdir -p "$GJ2"
cat > "$GJ2/impl.js" <<'JS'
module.exports = () => 42;
JS
cat > "$GJ2/package.json" <<'JSON'
{ "name": "fx", "version": "1.0.0",
  "scripts": { "test": "printf 'Test Suites: 1 passed, 1 total\\nTests:       0 total\\n'" } }
JSON
case_run "jest 'Test Suites: 1 passed' + 'Tests: 0 total' -> NOT covered (2)" "$GJ2" 2 -- --changed impl.js

# ---- G3. go multi-package: pkg1 has passing tests ('ok'), pkg2 has none
# ('[no test files]'). Empty must NOT win over a real result line -> covered. (fix 2)
GG1="$WS/go-multipkg"; mkdir -p "$GG1"
printf 'package p\n'                > "$GG1/impl.go"
printf 'package p\n'                > "$GG1/impl_test.go"
printf 'ok  \texample/pkg1\t0.012s\n?   \texample/pkg2\t[no test files]\n' > "$GG1/.gostub.out"
printf '0\n'                        > "$GG1/.gostub.rc"
case_run "go multi-package (ok + no test files) -> covered(0)" "$GG1" 0 --label 'covered' -- --changed impl.go

# ---- G4. go build failure: 'FAIL pkg [build failed]' means ZERO tests ran; it must
# route to unverifiable-suite, never be read as covered by the '^FAIL' match. (fix 3)
GG2="$WS/go-buildfail"; mkdir -p "$GG2"
printf 'package p\n'                > "$GG2/impl.go"
printf 'package p\n'                > "$GG2/impl_test.go"
printf '# example/pkg\n./impl.go:3:2: syntax error\nFAIL\texample/pkg [build failed]\n' > "$GG2/.gostub.out"
printf '1\n'                        > "$GG2/.gostub.rc"
case_run "go '[build failed]' (zero tests ran) -> unverifiable-suite(2)" "$GG2" 2 --label 'unverifiable-suite' -- --changed impl.go

# ---- G5. node skip-only suite: node reports 'tests 1' but 'pass 0/fail 0/todo 0'.
# Relying on 'tests N' alone reads covered; cross-checking executed counts (=0) must
# classify it empty-suite. (fix 4)
GN1="$WS/node-skiponly"; mkdir -p "$GN1"
cat > "$GN1/impl.js" <<'JS'
module.exports = () => 1;
JS
cat > "$GN1/skip.test.js" <<'JS'
const { test } = require('node:test');
// the ONLY test is skipped: node prints `tests 1` but `pass 0` -> zero executed.
test('not yet', { skip: true }, () => {});
JS
case_run "node skip-only suite (tests 1 / pass 0) -> empty-suite(2)" "$GN1" 2 --label 'empty-suite' -- --changed impl.js

# ---- G6. entrypoint prints usage and exits NON-ZERO on --help (a common CLI
# convention). That is not a crash: it must NOT be flagged entrypoint-error. (fix 5)
GE1="$WS/ep-usage-nonzero"; mk_covered "$GE1"
cat > "$GE1/helpexit-bin" <<'BIN'
#!/usr/bin/env bash
seen=0
for a in "$@"; do
  case "$a" in
    --help) echo "usage: helpexit-bin [--flag]"; exit 2 ;;  # prints usage, exits NON-ZERO
    --flag) seen=1 ;;
  esac
done
if [ "$seen" = 1 ]; then echo "mode=flagged"; else echo "mode=default"; fi
exit 0
BIN
chmod +x "$GE1/helpexit-bin"
case_run "entrypoint usage+non-zero on --help -> NOT entrypoint-error, covered(0)" "$GE1" 0 --label 'covered' -- \
  --changed impl.js --entrypoint ./helpexit-bin --differential '--flag::mode=flagged::mode=default'

# ---- G7. differential with an EMPTY with-marker: 'grep -qF -- ""' would match
# everything and spuriously read as dead-affordance; it must be a usage error. (fix guard)
GE2="$WS/ep-empty-marker"; mk_covered "$GE2"
cat > "$GE2/okbin" <<'BIN'
#!/usr/bin/env bash
case "${1:-}" in --help) echo "usage: okbin"; exit 0 ;; esac
echo "out"
BIN
chmod +x "$GE2/okbin"
case_run "differential empty with-marker -> usage error(3)" "$GE2" 3 --label 'usage error' -- \
  --changed impl.js --entrypoint ./okbin --differential '--flag::::mode=default'

# ---- SW 1 (2026-09-22): php / rust / ruby / java + the --runner escape -------------
# Every case below EXITED 2 with "no test runner resolves for the touched types" before
# 0.38.0 — the classifier knew py/js/go and nothing else, so a PHP/Rust/Java/Ruby run
# could not close and there was no flag to escape with. Each is therefore non-vacuous
# against the old logic by construction.

# ---- P1. php green suite -> covered(0)
PH1="$WS/php-green"; mkdir -p "$PH1/vendor/bin" "$PH1/tests" "$PH1/src"
printf '<?php class Calc {}\n' > "$PH1/src/Calc.php"
printf '<?php final class CalcTest {}\n' > "$PH1/tests/CalcTest.php"
mk_stub "$PH1/vendor/bin/phpunit" .phpstub.out .phpstub.rc
printf 'PHPUnit 13.3.1 by Sebastian Bergmann and contributors.\n\n.  1 / 1 (100%%)\n\nOK (1 test, 1 assertion)\n' > "$PH1/.phpstub.out"
printf '0\n' > "$PH1/.phpstub.rc"
case_run "php green suite (phpunit OK (1 test)) -> covered(0)" "$PH1" 0 --label 'covered' -- --changed src/Calc.php

# ---- P2. php suite that collects nothing -> empty-suite(2)
PH2="$WS/php-empty"; mkdir -p "$PH2/vendor/bin" "$PH2/tests" "$PH2/src"
printf '<?php class Calc {}\n' > "$PH2/src/Calc.php"
printf '<?php // no test class\n' > "$PH2/tests/CalcTest.php"
mk_stub "$PH2/vendor/bin/phpunit" .phpstub.out .phpstub.rc
printf 'PHPUnit 13.3.1 by Sebastian Bergmann and contributors.\n\nNo tests executed!\n' > "$PH2/.phpstub.out"
printf '1\n' > "$PH2/.phpstub.rc"
case_run "php runner that executes zero tests -> empty-suite(2)" "$PH2" 2 --label 'empty-suite' -- --changed src/Calc.php

# ---- P3. php changed, no test file anywhere -> no-behavioral-coverage(2)
PH3="$WS/php-nocov"; mkdir -p "$PH3/src"
printf '<?php class Calc {}\n' > "$PH3/src/Calc.php"
case_run "php changed, no test file -> no-behavioral-coverage(2)" "$PH3" 2 --label 'no-behavioral-coverage' -- --changed src/Calc.php

# ---- P4. a test-path list past the 64 KB pipe buffer -> covered(0). `find … -print |
# grep -q .` died of SIGPIPE (141) under pipefail once grep quit, so a large repo read as
# no-behavioral-coverage. 4,000 synthetic *Test.php paths are ~320 KB of find output.
PH4="$WS/php-large"; mkdir -p "$PH4/vendor/bin" "$PH4/src" "$PH4/tests/Feature/Synthetic/Generated/Module"
printf '<?php class Calc {}\n' > "$PH4/src/Calc.php"
( cd "$PH4/tests/Feature/Synthetic/Generated/Module" && seq -w 1 4000 | sed 's/.*/Case&LongerSyntheticNameTest.php/' | xargs touch )
mk_stub "$PH4/vendor/bin/phpunit" .phpstub.out .phpstub.rc
printf 'PHPUnit 13.3.1 by Sebastian Bergmann and contributors.\n\n.  1 / 1 (100%%)\n\nOK (1 test, 1 assertion)\n' > "$PH4/.phpstub.out"
printf '0\n' > "$PH4/.phpstub.rc"
case_run "php repo whose test-path list passes 64 KB -> covered(0), not SIGPIPE" "$PH4" 0 --label 'covered' -- --changed src/Calc.php

# ---- P5/P6. Pest with colors="true" in phpunit.xml colours output written to a file:
# `Tests:` is followed by an SGR code, not the count. Shapes captured from Pest 5.3.2 on
# a scratch project (2026-10-14). P5 read unverifiable before the strip; P6, the empty
# run, must stay empty-suite with the colour on.
PH5="$WS/php-pest-colour"; mkdir -p "$PH5/vendor/bin" "$PH5/tests/Unit" "$PH5/src"
printf '<?php class Calc {}\n' > "$PH5/src/Calc.php"
printf '<?php test("adds", fn () => expect(1)->toBe(1));\n' > "$PH5/tests/Unit/CalcTest.php"
mk_stub "$PH5/vendor/bin/pest" .phpstub.out .phpstub.rc
printf '\n  \033[30;42;1m PASS \033[39;49;22m\033[39m Tests\\Unit\\CalcTest\033[39m\n\n  \033[90mTests:\033[39m    \033[32;1m1 passed\033[39;22m\033[90m (1 assertions)\033[39m\n  \033[90mDuration:\033[39m \033[39m0.03s\033[39m\n' > "$PH5/.phpstub.out"
printf '0\n' > "$PH5/.phpstub.rc"
case_run "pest coloured 'Tests: 1 passed' -> covered(0)" "$PH5" 0 --label 'covered' -- --changed src/Calc.php
PH6="$WS/php-pest-colour-empty"; mkdir -p "$PH6/vendor/bin" "$PH6/tests/Unit" "$PH6/src"
printf '<?php class Calc {}\n' > "$PH6/src/Calc.php"
printf '<?php\n' > "$PH6/tests/Unit/CalcTest.php"
mk_stub "$PH6/vendor/bin/pest" .phpstub.out .phpstub.rc
printf '\n  \033[37;44;1m INFO \033[39;49;22m No tests found.\n' > "$PH6/.phpstub.out"
printf '0\n' > "$PH6/.phpstub.rc"
case_run "pest coloured 'No tests found.' -> empty-suite(2)" "$PH6" 2 --label 'empty-suite' -- --changed src/Calc.php

# ---- R1. cargo multi-target: lib target passes, doc-tests report 0 -> covered(0).
# This is the real shape of a green crate (captured verbatim), and it is why COVERED is
# checked before EMPTY: an empty-first reader calls a healthy crate empty.
RS1="$WS/rs-green"; mkdir -p "$RS1/src"
printf 'pub fn add(a: i32, b: i32) -> i32 { a + b }\n#[cfg(test)]\nmod tests { #[test] fn adds() {} }\n' > "$RS1/src/lib.rs"
cat > "$RS1/.cargostub.out" <<'OUT'
   Compiling bgprobe-rs v0.1.0 (/tmp/bgprobe-rs)
    Finished `test` profile [unoptimized + debuginfo] target(s) in 0.31s
     Running unittests src/lib.rs (target/debug/deps/bgprobe_rs-10a368df25a6d13e)

running 1 test
test tests::adds ... ok

test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

   Doc-tests bgprobe_rs

running 0 tests

test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
OUT
printf '0\n' > "$RS1/.cargostub.rc"
case_run "cargo multi-target (1 passed + doc-tests 0 passed) -> covered(0)" "$RS1" 0 --label 'covered' -- --changed src/lib.rs

# ---- R2. every cargo target reports 0 passed -> empty-suite(2)
RS2="$WS/rs-empty"; mkdir -p "$RS2/src" "$RS2/tests"
printf 'pub fn add(a: i32, b: i32) -> i32 { a + b }\n' > "$RS2/src/lib.rs"
printf '// an integration test file with zero #[test] fns\n' > "$RS2/tests/it.rs"
cat > "$RS2/.cargostub.out" <<'OUT'
    Finished `test` profile [unoptimized + debuginfo] target(s) in 0.00s
     Running tests/it.rs (target/debug/deps/it-6a1b2c3d)

running 0 tests

test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
OUT
printf '0\n' > "$RS2/.cargostub.rc"
case_run "cargo runner that executes zero tests -> empty-suite(2)" "$RS2" 2 --label 'empty-suite' -- --changed src/lib.rs

# ---- R3. cargo compile error: zero tests ran, must not read green -> unverifiable(2)
RS3="$WS/rs-buildfail"; mkdir -p "$RS3/src"
printf 'pub fn add(a: i32, b: i32) -> i32 { a + b }\n#[cfg(test)]\nmod tests { #[test] fn adds() {} }\n' > "$RS3/src/lib.rs"
cat > "$RS3/.cargostub.out" <<'OUT'
error[E0425]: cannot find value `c` in this scope
 --> src/lib.rs:1:45
error: could not compile `bgprobe-rs` (lib test) due to 1 previous error
OUT
printf '101\n' > "$RS3/.cargostub.rc"
case_run "cargo compile error (zero tests ran) -> unverifiable-suite(2)" "$RS3" 2 --label 'unverifiable-suite' -- --changed src/lib.rs

# ---- B1. rspec green -> covered(0)
RB1="$WS/rb-green"; mkdir -p "$RB1/lib" "$RB1/spec"
printf 'module Calc\nend\n' > "$RB1/lib/calc.rb"
printf 'RSpec.describe Calc do\n  it("adds") { }\nend\n' > "$RB1/spec/calc_spec.rb"
printf '.\n\nFinished in 0.00108 seconds (files took 0.03 seconds to load)\n1 example, 0 failures\n' > "$RB1/.rspecstub.out"
printf '0\n' > "$RB1/.rspecstub.rc"
case_run "rspec green (1 example) -> covered(0)" "$RB1" 0 --label 'covered' -- --changed lib/calc.rb

# ---- B2. rspec runs zero examples -> empty-suite(2)
RB2="$WS/rb-empty"; mkdir -p "$RB2/lib" "$RB2/spec"
printf 'module Calc\nend\n' > "$RB2/lib/calc.rb"
printf 'RSpec.describe Calc do\nend\n' > "$RB2/spec/calc_spec.rb"
printf 'No examples found.\n\nFinished in 0.00008 seconds (files took 0.02 seconds to load)\n0 examples, 0 failures\n' > "$RB2/.rspecstub.out"
printf '0\n' > "$RB2/.rspecstub.rc"
case_run "rspec runner that executes zero examples -> empty-suite(2)" "$RB2" 2 --label 'empty-suite' -- --changed lib/calc.rb

# ---- J1. gradle green prints NO counts, only BUILD SUCCESSFUL -> covered(0) via the
# weak fallback. The weakness is documented in runners.md; the case pins the behaviour
# so a future tightening is a deliberate change, not a surprise.
JV1="$WS/java-green"; mkdir -p "$JV1/src/main/java" "$JV1/src/test/java"
printf 'public class Calc {}\n' > "$JV1/src/main/java/Calc.java"
printf 'public class CalcTest {}\n' > "$JV1/src/test/java/CalcTest.java"
mk_stub "$JV1/gradlew" .gradlestub.out .gradlestub.rc
printf '> Task :compileJava\n> Task :test\n\nBUILD SUCCESSFUL in 572ms\n3 actionable tasks: 3 executed\n' > "$JV1/.gradlestub.out"
printf '0\n' > "$JV1/.gradlestub.rc"
case_run "gradle green (no counts printed) -> covered(0) via the weak fallback" "$JV1" 0 --label 'covered' -- --changed src/main/java/Calc.java

# ---- J2. gradle discovers nothing (Gradle 9 failOnNoDiscoveredTests) -> empty-suite(2)
JV2="$WS/java-nodiscovery"; mkdir -p "$JV2/src/main/java" "$JV2/src/test/java"
printf 'public class Calc {}\n' > "$JV2/src/main/java/Calc.java"
printf 'public class CalcTest {}\n' > "$JV2/src/test/java/CalcTest.java"
mk_stub "$JV2/gradlew" .gradlestub.out .gradlestub.rc
cat > "$JV2/.gradlestub.out" <<'OUT'
FAILURE: Build failed with an exception.

* What went wrong:
Execution failed for task ':test'.
> There are test sources present and no filters are applied, but the test task did not discover any tests to execute. This is likely due to a misconfiguration.

BUILD FAILED in 570ms
OUT
printf '1\n' > "$JV2/.gradlestub.rc"
case_run "gradle discovered zero tests -> empty-suite(2)" "$JV2" 2 --label 'empty-suite' -- --changed src/main/java/Calc.java

# ---- J3. gradle test task UP-TO-DATE: nothing executed this invocation -> unverifiable(2)
JV3="$WS/java-uptodate"; mkdir -p "$JV3/src/main/java" "$JV3/src/test/java"
printf 'public class Calc {}\n' > "$JV3/src/main/java/Calc.java"
printf 'public class CalcTest {}\n' > "$JV3/src/test/java/CalcTest.java"
mk_stub "$JV3/gradlew" .gradlestub.out .gradlestub.rc
printf '> Task :compileTestJava UP-TO-DATE\n> Task :test UP-TO-DATE\n\nBUILD SUCCESSFUL in 618ms\n' > "$JV3/.gradlestub.out"
printf '0\n' > "$JV3/.gradlestub.rc"
case_run "gradle test task UP-TO-DATE (nothing ran) -> unverifiable-suite(2)" "$JV3" 2 --label 'unverifiable-suite' -- --changed src/main/java/Calc.java

# ---- J4. maven surefire 'Tests run: 0' -> empty-suite(2); .kt classifies as java too
JV4="$WS/java-surefire-zero"; mkdir -p "$JV4/src/main/kotlin" "$JV4/src/test/kotlin"
printf 'class Calc\n' > "$JV4/src/main/kotlin/Calc.kt"
printf 'class CalcTest\n' > "$JV4/src/test/kotlin/CalcTest.kt"
mk_stub "$JV4/mvnw" .mvnstub.out .mvnstub.rc
printf '[INFO] Tests run: 0, Failures: 0, Errors: 0, Skipped: 0\n[INFO] BUILD SUCCESS\n' > "$JV4/.mvnstub.out"
printf '0\n' > "$JV4/.mvnstub.rc"
case_run "kotlin + maven 'Tests run: 0' -> empty-suite(2)" "$JV4" 2 --label 'empty-suite' -- --changed src/main/kotlin/Calc.kt

# ---- C1. --runner escape on a language the classifier still calls opaque -> covered(0)
CR1="$WS/custom-green"; mkdir -p "$CR1"
printf 'defmodule Calc do\nend\n' > "$CR1/calc.ex"
printf '#!/bin/sh\necho "Finished in 0.02 seconds"\necho "3 tests, 0 failures"\n' > "$CR1/suite.sh"; chmod +x "$CR1/suite.sh"
case_run "--runner escape, declared suite runs 3 tests -> covered(0)" "$CR1" 0 --label 'covered' -- \
  --changed calc.ex --runner './suite.sh::^0 tests'

# ---- C2. --runner whose suite runs zero tests, per the DECLARED regex -> empty-suite(2)
CR2="$WS/custom-empty"; mkdir -p "$CR2"
printf 'defmodule Calc do\nend\n' > "$CR2/calc.ex"
printf '#!/bin/sh\necho "Finished in 0.01 seconds"\necho "0 tests, 0 failures"\n' > "$CR2/suite.sh"; chmod +x "$CR2/suite.sh"
case_run "--runner escape, declared suite runs zero tests -> empty-suite(2)" "$CR2" 2 --label 'empty-suite' -- \
  --changed calc.ex --runner './suite.sh::^0 tests'

# ---- C3. --runner naming a command that never starts -> unverifiable-suite(2). The one
# failure the caller's declaration cannot paper over.
case_run "--runner naming a missing command -> unverifiable-suite(2)" "$CR2" 2 --label 'unverifiable-suite' -- \
  --changed calc.ex --runner 'no-such-binary-here::^0 tests'

# ---- C4. malformed --runner (no :: separator) -> usage error(3)
case_run "--runner without the :: separator -> usage error(3)" "$CR2" 3 --label 'usage error' -- \
  --changed calc.ex --runner 'justacommand'

# ---- C5. the empty-output regex: one grep -E cannot read, an empty one, or one matching every line is a usage error(3); one
# matching only an empty line is not.
case_run "--runner whose empty-output regex grep -E cannot read -> usage error(3), not covered" "$CR2" 3 --label 'not one grep -E can read' -- \
  --changed calc.ex --runner './suite.sh::(^0 tests'
case_run "--runner with an empty empty-output regex -> usage error(3)" "$CR2" 3 --label 'must be non-empty' -- \
  --changed calc.ex --runner './suite.sh::'
case_run "--runner whose empty-output regex matches every line -> usage error(3)" "$CR1" 3 --label 'matches an empty line and ordinary text' -- \
  --changed calc.ex --runner './suite.sh::.*'
case_run "--runner whose empty-output regex matches only an empty line is accepted -> covered(0)" "$CR1" 0 --label 'VERDICT: covered' -- \
  --changed calc.ex --runner './suite.sh::^$'

# ---- RF. --runner-for <lang> REPLACES the built-in runner (2026-10-14). A suite reachable only
# through a container passed as a --runner while the host phpunit beside it failed, and the gate
# read unverifiable-suite on a green suite. The fixture's host phpunit prints no count.
RF="$WS/runner-for"; mkdir -p "$RF/vendor/bin" "$RF/tests" "$RF/src"
printf '<?php class Calc {}\n' > "$RF/src/Calc.php"
printf '<?php final class CalcTest {}\n' > "$RF/tests/CalcTest.php"
mk_stub "$RF/vendor/bin/phpunit" .phpstub.out .phpstub.rc
printf 'SQLSTATE[HY000] [2002] Connection refused\n' > "$RF/.phpstub.out"; printf '2\n' > "$RF/.phpstub.rc"
printf '#!/bin/sh\necho "  Tests:    3 passed (5 assertions)"\n' > "$RF/suite.sh"; chmod +x "$RF/suite.sh"
case_run "--runner-for php replaces the failing host runner -> covered(0)" "$RF" 0 --label 'replaces the built-in runner' -- \
  --changed src/Calc.php --runner-for php './suite.sh::No tests'
case_run "--runner on the same fixture only adds one -> the host runner still fails it(2)" "$RF" 2 --label 'unverifiable-suite' -- \
  --changed src/Calc.php --runner './suite.sh::No tests'
case_run "--runner-for an unknown language -> usage error(3)" "$RF" 3 --label 'language must be one of' -- \
  --changed src/Calc.php --runner-for elixir './suite.sh::No tests'
case_run "--runner-for without the :: separator -> usage error(3)" "$RF" 3 --label 'must be' -- \
  --changed src/Calc.php --runner-for php './suite.sh'
case_run "--runner-for whose empty-output regex grep -E cannot read -> usage error(3), not covered" "$RF" 3 --label 'not one grep -E can read' -- \
  --changed src/Calc.php --runner-for php './suite.sh::No tests['
case_run "--runner-for a language nothing touched is not run -> no-executable-surface(0)" "$RF" 0 --label 'no-executable-surface' -- \
  --changed notes.md --runner-for php 'no-such-binary-here::x'
# The replacement keeps the language's own evidence that tests ran (2026-10-15): a `docker exec`
# into a stopped container exits 1 with no count, and read covered.
printf '#!/bin/sh\necho "Error response from daemon: No such container: app" >&2\nexit 1\n' > "$RF/down.sh"; chmod +x "$RF/down.sh"
case_run "--runner-for php exiting 1 with no test count -> unverifiable-suite(2)" "$RF" 2 --label 'unverifiable-suite' -- \
  --changed src/Calc.php --runner-for php './down.sh::No tests found'
case_run "--runner-for py exiting 1 with no pytest summary -> unverifiable-suite(2)" "$RF" 2 --label 'unverifiable-suite' -- \
  --changed src/calc.py --runner-for py './down.sh::no tests ran'
# A red suite is a failing verdict (TR-Q3, answered 2026-12-06: "Red = fail"). Until 0.66.0 this case asserted
# covered(0) on purpose: the gate measured coverage and left the pass to the suite receipt, which nothing read.
printf '#!/bin/sh\necho "1 failed, 2 passed in 0.12s"\nexit 1\n' > "$RF/py-red.sh"; chmod +x "$RF/py-red.sh"
case_run "--runner-for py, a red suite with a pytest summary -> failing-suite(2)" "$RF" 2 --label 'VERDICT: failing-suite' -- \
  --changed src/calc.py --runner-for py './py-red.sh::no tests ran'
# Every parser's count line also shows on a red run; the exit code decides. Summary shapes as each runner prints them.
redsib() { # redsib <lang> <changed> <runner> <output> <rc> [<log line it must print>]
  printf '%s\n' "$4" > "$RF/red.out"; printf '#!/bin/sh\ncat ./red.out\nexit %s\n' "$5" > "$RF/red.sh"; chmod +x "$RF/red.sh"
  case_run "--runner-for $1, a red $3 suite (exit $5) -> failing-suite(2)" "$RF" 2 --label 'VERDICT: failing-suite' ${6:+--label "$6"} -- \
    --changed "$2" --runner-for "$1" './red.sh::NEVER-PRINTED'
}
named='tests ran and at least one failed'
redsib js src/calc.js jest 'Tests:       1 failed, 2 passed, 3 total' 1 "$named"
redsib go src/calc.go 'go test' "$(printf -- '--- FAIL: TestAdd (0.00s)\nFAIL\nFAIL\texample/calc\t0.004s')" 1 "$named"
redsib php src/Calc.php PHPUnit "$(printf 'FAILURES!\nTests: 2, Assertions: 2, Failures: 1.')" 1 'FAILURES!/ERRORS!'
redsib php src/Calc.php Pest "$(printf '  FAILED  Tests\\Unit\\CalcTest > adds\n  Tests:    1 failed, 2 passed (3 assertions)')" 1 "$named"
redsib rs src/calc.rs 'cargo test' 'test result: FAILED. 1 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s' 101 "$named"
redsib rb src/calc.rb rspec '2 examples, 1 failure' 1 "$named"
redsib java src/Calc.java Surefire '[ERROR] Tests run: 2, Failures: 1, Errors: 0, Skipped: 0' 1 "$named"
redsib java src/Calc.java 'Gradle test logging' "$(printf 'CalcTest > adds() FAILED\n    org.opentest4j.AssertionFailedError at CalcTest.java:9\n3 tests completed, 1 failed')" 1 "$named"
# A non-zero exit whose output names no failing test (a coverage threshold, a linter chained after the suite) is still red; the
# log says no failing test is named and quotes the last line naming fail, error or a threshold, else the last line.
nonamed() { # nonamed <lang> <changed> <what> <output> <rc> <last line>
  printf '%s\n' "$4" > "$RF/nn.out"; printf '#!/bin/sh\ncat ./nn.out\nexit %s\n' "$5" > "$RF/nn.sh"; chmod +x "$RF/nn.sh"
  case_run "--runner-for $1, $3 (exit $5) -> failing-suite(2), no failing test named" "$RF" 2 --label 'VERDICT: failing-suite' \
    --label "exited $5 with no failing test named; it says: $6" -- --changed "$2" --runner-for "$1" './nn.sh::NEVER-PRINTED'
}
nonamed js src/calc.js 'a jest coverage threshold' "$(printf 'PASS src/calc.test.js\nAll files |      85 |      100 |      50 |      85 |\nJest: "global" coverage threshold for lines (90%%) not met: 85%%\nTest Suites: 1 passed, 1 total\nTests:       3 passed, 3 total\nSnapshots:   0 total\nTime:        0.512 s\nRan all test suites.')" 1 \
  'Jest: "global" coverage threshold for lines (90%) not met: 85%'
nonamed js src/calc.js 'eslint chained after jest' "$(printf "Tests:       3 passed, 3 total\nRan all test suites.\n\n/app/src/calc.js\n  3:7  error  'x' is assigned a value but never used  no-unused-vars\n\n✖ 1 problem (1 error, 0 warnings)\n")" 1 \
  '✖ 1 problem (1 error, 0 warnings)'
# pytest 9.2.0 with pytest-cov and --cov-fail-under=100, -q (2026-12-09): the threshold line sits inside the progress line.
nonamed py src/calc.py 'a pytest-cov threshold' "$(printf '.\nERROR: Coverage failure: total of 50 is less than fail-under=100\n%73s[100%%]\n%s\nName      Stmts   Miss  Cover\n-----------------------------\ncalc.py       6      3    50%%\n-----------------------------\nTOTAL         6      3    50%%\nFAIL Required test coverage of 100%% not reached. Total coverage: 50.00%%\n1 passed in 0.01s' '' '================================ tests coverage ================================')" 1 \
  'FAIL Required test coverage of 100% not reached'
nonamed go src/calc.go 'goleak failing the binary after every test passed' "$(printf 'PASS\ngoleak: Errors on successful test run: found unexpected goroutines\nFAIL\texample/calc\t0.450s\nFAIL')" 1 'FAIL'
printf '#!/bin/sh\necho "3 tests, 0 failures"\necho "Found 2 errors."\nexit 1\n' > "$RF/lint-after.sh"; chmod +x "$RF/lint-after.sh"
case_run "--runner (no language), a linter failing after a green count (exit 1) -> failing-suite(2), no failing test named" "$RF" 2 \
  --label 'VERDICT: failing-suite' --label 'exited 1 with no failing test named; it says: Found 2 errors.' -- \
  --changed calc.ex --runner './lint-after.sh::^0 tests'
printf '#!/bin/sh\necho "3 tests, 0 failures"\necho "lint: 2 problems"\nexit 1\n' > "$RF/lint-after.sh"
case_run "--runner, no line names a failure after a '0 failures' count (exit 1) -> failing-suite(2), the last line quoted" "$RF" 2 \
  --label 'VERDICT: failing-suite' --label 'exited 1 with no failing test named; it says: lint: 2 problems' -- \
  --changed calc.ex --runner './lint-after.sh::^0 tests'
rm -f "$RF/nn.out" "$RF/nn.sh" "$RF/lint-after.sh"
# A wrapper that loses the exit code: pytest's and PHPUnit's red summaries still read red.
redsib py src/calc.py 'pytest (wrapper exit 0)' '1 failed, 2 passed in 0.12s' 0
redsib php src/Calc.php 'PHPUnit (wrapper exit 0)' "$(printf 'FAILURES!\nTests: 2, Assertions: 2, Failures: 1.')" 0
redsib py src/calc.py 'framed pytest stats (wrapper exit 0)' '==================== 1 passed, 2 errors in 0.30s ====================' 0
# pytest-subtests' two-word item and an older pytest's 'in 0.12 seconds' end a stats line too.
redsib py src/calc.py 'pytest-subtests stats (wrapper exit 0)' '==== 1 failed, 2 passed, 3 subtests passed in 0.12s ====' 0
redsib py src/calc.py 'older pytest stats (wrapper exit 0)' '==== 1 failed, 2 passed in 0.12 seconds ====' 0
redsib py src/calc.py 'pytest after a retry log (wrapper exit 0)' "$(printf 'connect: 1 failed attempt, 2 retries in 1.5s\n1 failed, 3 passed in 0.02s')" 0
# pytest-sugar and pytest-pretty print a 'Results (0.01s):' block instead of the stats line (pytest 9.2.0, sugar 1.1.1, pretty 1.3.0).
redsib py src/calc.py 'pytest-sugar (wrapper exit 0)' "$(printf 'Results (0.01s):\n       2 passed\n       1 failed\n         - test_calc.py:10 test_b\n       1 error')" 0
redsib py src/calc.py 'pytest-pretty, an error only (wrapper exit 0)' "$(printf 'Results (0.01s):\n         3 passed\n         1 error')" 0
# sugar's '- path:line test' detail line sits inside the block: a count after it is still the block's. pretty -q prints a bare progress line, which must not
# stand in for the block's red 'N failed'; it holds no F here, so the block alone decides.
redsib py src/calc.py 'pytest-sugar, a detail line before the only error (wrapper exit 0)' "$(printf 'Results (0.01s):\n       3 passed\n       1 skipped\n         - test_calc.py:12 test_c\n       1 error')" 0
redsib py src/calc.py 'pytest-pretty -q, progress line and a failed (wrapper exit 0)' "$(printf '..                                                      [100%%]\nResults (0.01s):\n         1 passed\n         1 failed')" 0
rm -f "$RF/red.out" "$RF/red.sh"
# The built-in paths: a stubbed phpunit, real node --test, and a plain --runner.
PHR="$WS/php-red"; mkdir -p "$PHR/vendor/bin" "$PHR/tests" "$PHR/src"
printf '<?php class Calc {}\n' > "$PHR/src/Calc.php"; printf '<?php final class CalcTest {}\n' > "$PHR/tests/CalcTest.php"
mk_stub "$PHR/vendor/bin/phpunit" .phpstub.out .phpstub.rc
printf 'F.  2 / 2 (100%%)\n\nThere was 1 failure:\n\nFAILURES!\nTests: 2, Assertions: 2, Failures: 1.\n' > "$PHR/.phpstub.out"
printf '1\n' > "$PHR/.phpstub.rc"
case_run "php built-in, FAILURES! and exit 1 -> failing-suite(2)" "$PHR" 2 --label 'VERDICT: failing-suite' -- --changed src/Calc.php
NR="$WS/node-red"; mkdir -p "$NR"
printf 'module.exports = (a, b) => a + b;\n' > "$NR/impl.js"
printf "const test = require('node:test'); const assert = require('node:assert');\ntest('adds', () => assert.strictEqual(require('./impl.js')(1, 1), 3));\n" > "$NR/impl.test.js"
case_run "node --test built-in, a failing test -> failing-suite(2)" "$NR" 2 --label 'VERDICT: failing-suite' --label "$named" -- --changed impl.js
printf '#!/bin/sh\necho "3 tests, 1 failure"\nexit 1\n' > "$RF/plain-red.sh"; chmod +x "$RF/plain-red.sh"
case_run "--runner (no language), exit 1 over a count -> failing-suite(2)" "$RF" 2 --label 'VERDICT: failing-suite' --label "$named" -- \
  --changed calc.ex --runner './plain-red.sh::^0 tests'
rm -f "$RF/plain-red.sh"
# RF_<lang> holds the flag's value and is never read from the environment.
RF_php='./suite.sh::No tests' case_run "RF_php inherited from the environment is ignored -> the host runner decides(2)" "$RF" 2 --label 'unverifiable-suite' -- \
  --changed src/Calc.php
# Nor RF_custom<N>: it was looked up for a --runner entry and called as parse_custom1 (exit 127, no verdict).
RF_custom1='echo hijacked::ZZZ' case_run "RF_custom1 from the environment leaves --runner alone -> covered(0)" "$CR1" 0 --label 'VERDICT: covered' -- \
  --changed calc.ex --runner './suite.sh::^0 tests'
# A replacement is often a sibling runner, whose count line is not the built-in's (2026-10-15):
# each of these green suites read unverifiable-suite.
sib() { # sib <lang> <changed> <runner> <output>
  printf '%s\n' "$4" > "$RF/sib.out"; printf '#!/bin/sh\ncat ./sib.out\n' > "$RF/sib.sh"; chmod +x "$RF/sib.sh"
  case_run "--runner-for $1 printing $3's '$(printf '%s' "$4" | head -n 1)' -> ${5:-covered(0)}" "$RF" "${6:-0}" --label "${7:-VERDICT: covered}" -- \
    --changed "$2" --runner-for "$1" './sib.sh::NEVER-PRINTED'
}
sib py src/calc.py unittest "$(printf 'Ran 5 tests in 0.012s\n\nOK')"
sib rb src/calc.rb minitest '5 runs, 9 assertions, 0 failures, 0 errors, 0 skips'
sib rs src/calc.rs nextest '5 tests run: 5 passed, 0 skipped'
sib go src/calc.go gotestsum 'DONE 5 tests in 0.512s'
sib js src/calc.js bun 'Ran 5 tests across 1 files.'
sib js src/calc.js Playwright '  5 passed (3.2s)'
# ...while jest's suite count is still not a test count, under a workspace prefix too.
sib js src/calc.js jest "$(printf 'web:tests: Test Suites: 1 passed, 1 total\nweb:tests: Tests:       0 total')" 'empty-suite(2)' 2 'empty-suite'
# `pytest -qq` prints no summary, only its progress line: a pass or fail letter there counts, skips alone do not, and an F or E
# letter, a FAILED or ERROR line naming a test, or unittest's 'FAILED (' is a red test under a wrapper exiting 0.
sib py src/calc.py 'pytest -qq' '.......                                              [100%]'
sib py src/calc.py 'pytest -qq, all skipped' 'sss                                                  [100%]' 'unverifiable-suite(2)' 2 'unverifiable-suite'
sib py src/calc.py 'pytest -qq, an F letter' '.....F.                                              [100%]' 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'pytest -qq, an E letter' '..E.                                                 [100%]' 'failing-suite(2)' 2 'failing-suite'
# pytest 9.2.0 -qq output (2026-12-09): a failed test, then pytest-cov's warnings splitting the progress line from its [100%].
sib py src/calc.py 'pytest -qq, a failed test' "$(printf '.F                                                                       [100%%]\n=================================== FAILURES ===================================\n____________________________________ test_b ____________________________________\n\n    def test_b():\n>       assert 1 == 2\nE       assert 1 == 2\n\ntest_calc.py:5: AssertionError\n=========================== short test summary info ============================\nFAILED test_calc.py::test_b - assert 1 == 2')" 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'pytest -qq --cov, a failed test, the progress line split' "$(printf '.F/usr/lib/python3/coverage/control.py:981: CoverageWarning: No data was collected.\nERROR: Coverage failure: total of 0 is less than fail-under=100\n%73s[100%%]\nFAILED test_calc.py::test_b - assert 1 == 2' '')" 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'pytest -qq --cov, a setup error, the progress line split' "$(printf '.E/usr/lib/python3/coverage/control.py:981: CoverageWarning: No data was collected.\nERROR: Coverage failure: total of 0 is less than fail-under=100\n%73s[100%%]\nERROR test_calc.py::test_c - RuntimeError: setup boom' '')" 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'unittest, a failure' "$(printf 'Ran 2 tests in 0.000s\n\nFAILED (failures=1)')" 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'pytest -qq, a rerun then an F' 'R.F                                                  [100%]' 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'pytest -qq, a rerun then passes' 'R..                                                  [100%]'
sib py src/calc.py 'unittest, an unexpected success after a skip' "$(printf 'Ran 3 tests in 0.001s\n\nFAILED (skipped=1, unexpected successes=1)')" 'failing-suite(2)' 2 'failing-suite'
# A log line that opens FAILED or ERROR names no pytest test unless a path.py:: follows: a Rust tracing line or prose before a green line.
sib py src/calc.py 'a tracing log line, then pytest' "$(printf 'ERROR my_crate::module: retrying connection\n4 passed in 0.02s')"
sib py src/calc.py 'a FAILED ( prose line, then pytest' "$(printf 'FAILED (see deploy.log), retrying\n4 passed in 0.02s')"
# A linter's or a warning's count before a green stats line is prose, not a red count.
sib py src/calc.py 'ruff --fix, then pytest' "$(printf 'Found 3 errors (3 fixed, 0 remaining).\n4 passed in 0.02s')"
sib py src/calc.py 'a warning, then pytest' "$(printf 'UserWarning: retry: 1 failed attempt, recovering\n4 passed, 1 warning in 0.02s')"
sib py src/calc.py 'pytest-subtests, green' '==== 2 passed, 3 subtests passed in 0.12s ===='
# Prose is no count either: a wrapper that never reached pytest and exits 0 is no proof a suite ran.
sib py src/calc.py 'a retry banner, no pytest' 'retry: 1 failed attempt, giving up' 'unverifiable-suite(2)' 2 'unverifiable-suite'
# The red check reads the matched stats part of a line, not the line: "1 failed attempt" before a stats-shaped tail is prose.
sib py src/calc.py 'a retry log, then pytest' "$(printf 'connect: 1 failed attempt, 2 retries in 1.5s\n4 passed in 0.02s')"
# pytest lists its own kinds first and a plugin's after them ("3 subtests passed" last): a kind outside [a-z]+ is still one stats part, so the line's "1 failed" reads red.
# A -q progress line before it shows a suite ran, which must not turn a red read into covered; it holds no F, so the stats line alone decides.
sib py src/calc.py 'a plugin kind after pytest own kinds, -q progress line' "$(printf '....                                                    [100%%]\n==== 1 failed, 3 passed, 1 flaky-retry in 0.12s ====')" 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'a plugin kind in the middle, -q progress line' "$(printf '....                                                    [100%%]\n==== 1 failed, 1 flaky-retry, 3 passed in 0.12s ====')" 'failing-suite(2)' 2 'failing-suite'
sib py src/calc.py 'a plugin kind in the middle' '==== 1 failed, 1 flaky-retry, 3 passed in 0.12s ====' 'failing-suite(2)' 2 'failing-suite'
# A stats part whose own count item no stats part can start from (an identifier glued to it) is no stats line: the progress line must not stand in for it.
sib py src/calc.py 'an identifier glued to a count, -q progress line' "$(printf '....                                                    [100%%]\njob_1 failed, 3 passed in 0.12s')" 'unverifiable-suite(2)' 2 'unverifiable-suite'
sib py src/calc.py 'a timing phrase, then a red stats part' 'up: 2 retries in 1.5s 1 failed, 3 passed in 0.02s' 'failing-suite(2)' 2 'failing-suite'
# A count glued to an identifier before it, or a time glued to a word after it, is no stats part: the green line after it decides.
sib py src/calc.py 'an identifier glued to a count before its time' "$(printf 'job_2 failed in 1.5s\n4 passed in 0.02s')"
sib py src/calc.py 'a time glued to a word after it' "$(printf 'retry: 1 failed in 2sec\n4 passed in 0.02s')"
sib py src/calc.py 'pytest-sugar' "$(printf ' test_calc.py ✓✓✓✓        100%% ██████████\n\nResults (0.01s):\n       4 passed')"
sib py src/calc.py 'pytest-pretty' "$(printf 'test_calc.py ....        [100%%]\nResults (0.01s):\n         4 passed')"
sib py src/calc.py 'a Results header, no counts' "$(printf 'Results (0.01s):\n  see report.html')" 'unverifiable-suite(2)' 2 'unverifiable-suite'
# A prose line ends the block: a count after it is not the block's.
sib py src/calc.py 'a Results header, prose, then a count' "$(printf 'Results (0.01s):\n  see report.html\n  4 passed')" 'unverifiable-suite(2)' 2 'unverifiable-suite'
# A replacement's build-success line is not a test count (2026-10-15): it read covered, and the
# built-in's weak Gradle fallback stands on a test-sources check the replacement never makes.
sib java src/Calc.java 'a gradle wrapper' 'BUILD SUCCESSFUL in 2s' 'unverifiable-suite(2)' 2 'unverifiable-suite'
sib java src/Calc.java Surefire '[INFO] Tests run: 5, Failures: 0, Errors: 0, Skipped: 0'
# A wrapper's own banner is not a go result line: this read covered.
case_run "--runner-for go, a '--- :go:' banner over a docker error -> unverifiable-suite(2)" "$RF" 2 --label 'unverifiable-suite' -- \
  --changed src/calc.go --runner-for go 'echo "--- :go: unit tests"; echo "Error response from daemon: container app is not running"; exit 1::no test files'

# ---- WR. a wrapper exiting 0 over a red run (P09b, 2026-12-10). Every runner but pytest and PHPUnit read covered there. Output
# captured on 2026-12-10 from the real runner (jest, vitest 5, mocha, node 24, bun 1.4, Playwright, go, gotestsum, cargo, nextest,
# rspec, minitest, PHPUnit 13, Pest, Surefire 3.5, pytest 9.2), cut to the lines that matter; one marked "fixture" is written by hand.
printf '#!/bin/sh\n(cat ./wr.out; exit 1) || true\n' > "$RF/wr.sh"; chmod +x "$RF/wr.sh"
wr() { # wr <want rc> <lang, or - for a plain --runner> <desc> <label>...: the run's output on stdin, redirected, never piped (a pipe's subshell loses the tally)
  local rc="$1" lang="$2" desc="$3" l; local -a ls run; shift 3; ls=()
  for l in "$@"; do ls+=(--label "$l"); done
  cat > "$RF/wr.out"
  if [ "$lang" = - ]; then run=(--changed calc.ex --runner './wr.sh::NEVER-PRINTED')
  else run=(--changed "src/calc.$lang" --runner-for "$lang" './wr.sh::NEVER-PRINTED'); fi
  case_run "wrapper exit 0, $desc" "$RF" "$rc" "${ls[@]}" -- "${run[@]}"
}
wred() { wr 2 "$1" "$2 -> failing-suite(2)" 'VERDICT: failing-suite' "wrapper exited 0 over a red run; it says: $3"; } # wred <lang> <desc> <the line quoted>
wgreen() { wr 0 "$1" "$2 -> covered(0)" 'VERDICT: covered'; } # wgreen <lang> <desc>

wred js 'jest, a failed test, its suite total green (fixture)' 'Tests:       1 failed, 1 passed, 2 total' <<'OUT'
FAIL ./red.test.js
  ✓ adds (1 ms)
  ✕ handles 2 failed logins (2 ms)

Test Suites: 1 passed, 1 total
Tests:       1 failed, 1 passed, 2 total
Snapshots:   0 total
Ran all test suites.
OUT
wred js 'jest, a test file that fails to load' 'Test Suites: 1 failed, 1 passed, 2 total' <<'OUT'
PASS ./ok.test.js
FAIL ./red.test.js
  ● Test suite failed to run

Test Suites: 1 failed, 1 passed, 2 total
Tests:       1 passed, 1 total
OUT
wred js 'jest behind a task runner prefix (fixture)' 'web:test: Tests:       1 failed, 2 passed, 3 total' <<'OUT'
web:test: Tests:       1 failed, 2 passed, 3 total
OUT
wred js 'jest behind a docker compose prefix (fixture)' 'app-1  | Tests:       1 failed, 2 passed, 3 total' <<'OUT'
app-1  | Tests:       1 failed, 2 passed, 3 total
OUT
wred js 'jest behind a pnpm -r prefix (fixture)' 'packages/web test: Tests:       1 failed, 2 passed, 3 total' <<'OUT'
packages/web test: Tests:       1 failed, 2 passed, 3 total
OUT
wred js 'jest behind a concurrently tag (fixture)' '.0. Tests:       1 failed, 2 passed, 3 total' <<'OUT'
[0] Tests:       1 failed, 2 passed, 3 total
OUT
wred js 'jest with CRLF line ends (fixture)' 'Tests:       1 failed, 2 passed, 3 total' <<< "$(printf 'Tests:       1 failed, 2 passed, 3 total\r')"
wred js 'vitest, a failed test' '      Tests  1 failed | 1 passed (2)' <<'OUT'
 FAIL  a.test.js > handles 2 failed logins
AssertionError: expected 1 to be 2 // Object.is equality

      Tests  1 failed | 1 passed (2)
   Start at  07:57:59
OUT
wred js 'vitest, a test file that fails to load' ' Test Files  1 failed | 1 passed (2)' <<'OUT'
 FAIL  b.test.js [ b.test.js ]
Error: boom

 Test Files  1 failed | 1 passed (2)
      Tests  2 passed | 1 expected fail | 1 skipped (4)
OUT
wred js mocha '  1 failing' <<'OUT'
  ✔ adds
  1) handles 2 failed logins

  1 passing (3ms)
  1 failing

  1) handles 2 failed logins:
     Error: x
OUT
wred js 'mocha, a pending test (fixture)' '  2 failing' <<'OUT'
  1 passing (3ms)
  1 pending
  2 failing
OUT
wred js 'node --test' 'ℹ fail 1' <<'OUT'
✔ adds (0.500315ms)
✖ handles 2 failed logins (0.133249ms)
ℹ tests 3
ℹ pass 1
ℹ fail 1
ℹ cancelled 0
OUT
wred js 'node --test, a test past its timeout' 'ℹ cancelled 1' <<'OUT'
✖ slow (20.904993ms)
ℹ tests 2
ℹ pass 1
ℹ fail 0
ℹ cancelled 1
OUT
wred js 'mocha -R tap' '# fail 1' <<'OUT'
ok 1 adds
not ok 2 handles 2 failed logins
# tests 2
# pass 1
# fail 1
OUT
wred - 'TAP (vitest)' 'not ok 1 - a.test.js' <<'OUT'
TAP version 13
1..1
not ok 1 - a.test.js # time=6.37ms {
    not ok 2 - handles 2 failed logins # time=4.22ms
}
OUT
wred - 'TAP, the plan last (bats, fixture)' 'not ok 2 rejects a bad flag' <<'OUT'
ok 1 adds
not ok 2 rejects a bad flag
1..2
OUT
wred js bun ' 1 fail' <<'OUT'
(fail) handles 2 failed logins [0.15ms]

 1 pass
 1 fail
 1 expect() calls
Ran 2 tests across 1 file. [3.00ms]
OUT
wred js Playwright '    a.spec.js:1:71 › handles 2 failed logins' <<'OUT'
  ✘  2 a.spec.js:1:71 › handles 2 failed logins (7ms)

  1 failed
    a.spec.js:1:71 › handles 2 failed logins ─────
  1 passed (584ms)
OUT
wred go 'a make target swallowing go test' 'FAIL.example/calc.0.001s' <<'OUT'
=== RUN   TestAdd
--- FAIL: TestAdd (0.00s)
FAIL
FAIL	example/calc	0.001s
FAIL
make: [Makefile:2: test] Error 1 (ignored)
OUT
wred go 'go test, a timeout panic' 'FAIL.example/calc.1.005s' <<'OUT'
panic: test timed out after 1s
	running tests:
		TestSlow (1s)
FAIL	example/calc	1.005s
FAIL
OUT
wred go 'a compiled go test binary, no package line' '--- FAIL: TestAdd (0.00s)' <<'OUT'
--- FAIL: TestAdd (0.00s)
    --- FAIL: TestAdd/sub_case (0.00s)
        a_test.go:3: 1 != 2
FAIL
OUT
wred - 'go test, a package that does not build' 'FAIL.example/calc .build failed.' <<'OUT'
# example/calc
./a_test.go:2:9: syntax error: unexpected {
FAIL	example/calc [build failed]
FAIL
OUT
wred go gotestsum 'DONE 3 tests, 2 failures in 0.002s' <<'OUT'
=== Failed
=== FAIL: . TestAdd (0.00s)

DONE 3 tests, 2 failures in 0.002s
OUT
wred go 'gotestsum --rerun-fails, red to the last run' 'DONE 2 runs, 5 tests, 4 failures' <<'OUT'
DONE 3 tests, 2 failures in 0.002s

=== FAIL: . TestAdd (0.00s)
=== FAIL: . TestAdd (re-run 1) (0.00s)

DONE 2 runs, 5 tests, 4 failures in 0.127s
OUT
wred php Pest '  Tests:    2 failed, 1 passed (2 assertions)' <<'OUT'
   FAILED  Tests\ATest > it locks after 3 failed logins
  Failed asserting that 1 is identical to 2.

  Tests:    2 failed, 1 passed (2 assertions)
  Duration: 0.04s
OUT
wred php 'Pest 1 (fixture)' '  Tests:  1 failed, 2 passed' <<'OUT'
  Tests:  1 failed, 2 passed
  Time:   0.05s
OUT
wred - PHPUnit 'ERRORS!' <<'OUT'
ERRORS!
Tests: 3, Assertions: 2, Errors: 1, Failures: 1.
OUT
wred php 'PHPUnit through | tail -1' 'Tests: 3, Assertions: 2, Errors: 1, Failures: 1.' <<'OUT'
Tests: 3, Assertions: 2, Errors: 1, Failures: 1.
OUT
cargo_red='test result: FAILED. 1 passed; 1 failed; 1 ignored; 0 measured; 0 filtered out; finished in 0.00s'
wred rs 'cargo test' 'test result: FAILED' <<< "$cargo_red"
wred - 'cargo test behind a plain --runner' 'test result: FAILED' <<< "$cargo_red"
wred rs nextest '     Summary .   0.003s. 2 tests run: 1 passed, 1 failed, 1 skipped' <<'OUT'
     Summary [   0.003s] 2 tests run: 1 passed, 1 failed, 1 skipped
        FAIL [   0.003s] (2/2) calc t::bad
error: test run failed
OUT
wred rb rspec '3 examples, 1 failure, 1 pending' <<'OUT'
Finished in 0.00588 seconds (files took 0.04586 seconds to load)
3 examples, 1 failure, 1 pending
OUT
wred rb 'rspec through | tail -1' '3 examples, 1 failure' <<'OUT'
3 examples, 1 failure
OUT
wred rb 'rspec, an error outside an example (fixture)' '3 examples, 0 failures, 1 error occurred' <<'OUT'
Finished in 0.00588 seconds (files took 0.04586 seconds to load)
3 examples, 0 failures, 1 error occurred outside of examples
OUT
wred rb minitest '3 runs, 2 assertions, 1 failures, 1 errors' <<'OUT'
3 runs, 2 assertions, 1 failures, 1 errors, 0 skips
OUT
wred rb 'minitest, an error and no failure (fixture)' '3 runs, 2 assertions, 0 failures, 1 errors' <<'OUT'
3 runs, 2 assertions, 0 failures, 1 errors, 0 skips
OUT
wred java 'Surefire under maven.test.failure.ignore' '.ERROR. Tests run: 2, Failures: 1, Errors: 0, Skipped: 0' <<'OUT'
[ERROR] Tests run: 2, Failures: 1, Errors: 0, Skipped: 0
[INFO]
[ERROR] There are test failures.
[INFO] BUILD SUCCESS
OUT
wred java 'JUnit 4 textui (fixture)' 'Tests run: 2,  Failures: 1' <<'OUT'
Tests run: 2,  Failures: 1
OUT
wred java 'Gradle with ignoreFailures (fixture)' '3 tests completed, 1 failed' <<'OUT'
CalcTest > adds() FAILED
3 tests completed, 1 failed
There were failing tests. See the report at: file:///app/build/reports/tests/test/index.html
BUILD SUCCESSFUL in 2s
OUT
wred - 'pytest behind a plain --runner' '=* 1 failed, 1 passed in 0.02s' <<'OUT'
========================= 1 failed, 1 passed in 0.02s ==========================
OUT
wred - 'pytest -qq behind a plain --runner' '.F ' <<'OUT'
.F                                                                       [100%]
OUT
wred - 'unittest behind a plain --runner' 'FAILED (failures=1)' <<'OUT'
Ran 2 tests in 0.000s

FAILED (failures=1)
OUT

# Green runs whose test names, or whose tests' own output, talk about failures.
wgreen js 'jest, tests named for failures that print a red summary' <<'OUT'
  console.log
    Tests: 1 failed, 2 passed, 3 total

  console.error
    FAIL src/x.test.js

PASS ./red.test.js
  FAIL path
    ✓ test_fail_handling (1 ms)
    ✓ 3 failed logins lock the account (10 ms)

Test Suites: 1 passed, 1 total
Tests:       1 skipped, 4 passed, 5 total
OUT
wgreen js 'vitest, an expected fail and a test printing a red total' <<'OUT'
stdout | a.test.js > FAIL path > 3 failed logins
Tests  1 failed | 2 passed (3)

 ✓ a.test.js > FAIL path > test_fail_handling 1ms

 Test Files  1 passed (1)
      Tests  2 passed | 1 expected fail | 1 skipped (4)
OUT
wgreen js 'mocha, a suite named "1 failing"' <<'OUT'
  1 failing
    ✔ test_fail_handling
  1 failing
    ✔ 3 failed logins

  3 passing (3ms)
  1 pending
OUT
wgreen js 'node --test, a test printing not ok' <<'OUT'
not ok 1 - x
✔ test_fail_handling (0.564916ms)
✔ retry: fail 3 (0.056416ms)
ℹ tests 4
ℹ pass 3
ℹ fail 0
ℹ cancelled 0
OUT
wgreen js 'TAP, a failing todo' <<'OUT'
TAP version 13
ok 1 - test_fail_handling
not ok 3 - todo one # TODO
1..4
# tests 4
# pass 3
# fail 0
OUT
wgreen js 'bun, a test printing a fail total' <<'OUT'
 1 fail
(pass) test_fail_handling [0.04ms]

 3 pass
 0 fail
Ran 3 tests across 1 file. [2.00ms]
OUT
wgreen js 'Playwright, a flaky test and one printing "1 failed"' <<'OUT'
  1 failed
  ✓  1 a.spec.js:1:50 › test_fail_handling (3ms)

  1 flaky
    a.spec.js:1:135 › fl ─────
  2 passed (660ms)
OUT
wgreen go 'go test -v, a test printing --- FAIL' <<'OUT'
=== RUN   Test_fail_handling
--- FAIL: TestFake (0.00s)
FAIL
--- PASS: Test_fail_handling (0.00s)
PASS
ok  	example/calc	0.001s
OUT
wgreen go 'gotestsum --rerun-fails, green on the second run' <<'OUT'
--- FAIL: TestAdd (0.00s)
FAIL	example/calc	0.001s

DONE 2 tests, 1 failure in 0.002s

ok  	example/calc	(cached)

=== FAIL: . TestAdd (0.00s)

DONE 2 runs, 3 tests, 1 failure in 0.051s
OUT
wgreen php 'Pest, a test printing a red total' <<'OUT'
Tests:    1 failed, 2 passed

  ✓ it Tests: 3 failed logins

  Tests:    1 todo, 1 skipped, 1 passed (1 assertions)
  Duration: 0.04s
OUT
wgreen php 'PHPUnit --testdox, a test printing Failures: 1' <<'OUT'
Failures: 1
 ✔ Fail handling
 ✔ 3 failed logins
OK, but there were issues!
Tests: 4, Assertions: 2, Skipped: 1, Risky: 1.
OUT
wgreen rs 'cargo test --nocapture, a test printing a red result' <<'OUT'
2 failed
test result: FAILED. 1 passed; 1 failed
test t::test_fail_handling ... ok
test result: ok. 2 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
OUT
wgreen rs 'nextest, a retried test whose first try failed (fixture)' <<'OUT'
    test result: FAILED. 0 passed; 1 failed; 0 ignored; 0 measured; 2 filtered out; finished in 0.00s
     Summary [   0.003s] 2 tests run: 2 passed (1 flaky), 1 skipped
OUT
wgreen rb 'rspec -fd, a test printing a red total' <<'OUT'
2 errors
3 examples, 1 failure
  test_fail_handling

Finished in 0.00081 seconds (files took 0.04356 seconds to load)
3 examples, 0 failures, 1 pending
OUT
wgreen rb 'minitest, a test printing a count' <<'OUT'
T#test_fail_handling = 3 runs, 1 failures
1 runs, 1 assertions, 0 failures, 0 errors, 0 skips
OUT
wgreen java 'Surefire, a flaky test rerun to green' <<'OUT'
[ERROR] Tests run: 2, Failures: 1, Errors: 0, Skipped: 0, Time elapsed: 0.028 s <<< FAILURE! -- in CalcTest
[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0, Time elapsed: 0.002 s -- in CalcTest
[WARNING] Tests run: 2, Failures: 0, Errors: 0, Skipped: 0, Flakes: 1
OUT

# pytest -s or -rP echoes the sessions a pytester test runs, red ones included; their rootdir sits under pytest's own temp dir.
inner='============================= test session starts ==============================
rootdir: /tmp/pytest-of-root/pytest-0/test_fail_handling0
collected 2 items

test_fail_handling.py FE                                                 [100%]

FAILED test_fail_handling.py::test_in - assert 0
ERROR test_fail_handling.py::test_er
========================== 1 failed, 1 error in 0.01s =========================='
pytest_s() { printf '%s\n' '============================= test session starts ==============================' 'rootdir: /w' 'collected 1 item' '' "test_a.py $inner" . '' "$1"; } # pytest_s <closing line>
for lang in py -; do
  wgreen "$lang" "pytest -s over a pytester test ($lang)" <<< "$(pytest_s '============================== 2 passed in 0.24s ===============================')"
  wgreen "$lang" "pytest -q -s over a pytester test ($lang)" <<< "$inner"$'\n.\n2 passed in 0.25s'
done
wred - 'pytest -s over a pytester test, its own red' '=* 1 failed, 1 passed in 0.24s' <<< "$(pytest_s '========================= 1 failed, 1 passed in 0.24s ==========================')"
wred - 'two pytest runs, the first one red' '=* 1 failed, 1 error in 0.01s' <<< "$(printf '%s\n' "$inner" | sed 's,/tmp/pytest-of-root.*,/w,')"$'\n'"$inner"$'\n.\n2 passed in 0.25s'
mkdir -p "$WS/pytest-s"; printf '#!/bin/sh\ncat ./wr.out\n' > "$WS/pytest-s/pytest"; chmod +x "$WS/pytest-s/pytest"
PS="$WS/pytest-s-repo"; mkdir -p "$PS"; : > "$PS/impl.py"; : > "$PS/test_impl.py"; printf '%s\n' "$inner" . '2 passed in 0.25s' > "$PS/wr.out"
PATH="$WS/pytest-s:$PATH" case_run "pytest built-in, -s in addopts over a pytester test -> covered(0)" "$PS" 0 --label 'VERDICT: covered' -- --changed impl.py

# Forms the first cut missed (PR #379's review).
wred js 'jest, a suite that fails to load beside a skipped one' 'Test Suites: 1 failed, 1 skipped, 1 passed, 2 of 3 total' <<'OUT'
Test Suites: 1 failed, 1 skipped, 1 passed, 2 of 3 total
Tests:       1 skipped, 1 passed, 2 total
OUT
wred js 'jest behind a pnpm -r prefix, a colon in the script name (fixture)' 'packages/web test:unit: Tests:       1 failed' <<'OUT'
packages/web test:unit: Tests:       1 failed, 2 passed, 3 total
OUT
wred js 'vitest, an unhandled error' '     Errors  1 error' <<'OUT'
 Test Files  1 passed (1)
      Tests  1 passed (1)
     Errors  1 error
OUT
wred js 'node --test --test-reporter=junit' '.<!-- fail 1 -->' <<'OUT'
	<!-- tests 2 -->
	<!-- pass 1 -->
	<!-- fail 1 -->
OUT
wred js 'bun --bail' 'Bailed out after 1 failure' <<'OUT'
(fail) b [0.07ms]
Ran 2 tests across 2 files. [2.00ms]
Bailed out after 1 failure
OUT
wred js 'Playwright, an error outside a test' '  1 error was not a part of any test' <<'OUT'
  2 passed (312ms)
  1 error was not a part of any test, see above for details
OUT
wred go 'go test through | tail -1' 'FAIL$' <<< FAIL
wred go 'gotestsum per module: red with no rerun, then rerun to green (fixture)' 'DONE 30 tests, 20 failures in 0.1s' <<'OUT'
DONE 30 tests, 20 failures in 0.1s
DONE 2 tests, 1 failure in 0.002s
=== FAIL: . TestAdd (0.00s)
DONE 2 runs, 3 tests, 1 failure in 0.051s
OUT
wred rs 'cargo test, a test binary that aborts' 'error: test failed, to rerun pass' <<'OUT'
test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
error: test failed, to rerun pass '--test it'
OUT
wred rs 'cargo test --no-fail-fast, a test binary that aborts' 'error: 1 target failed:' <<'OUT'
test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
error: 1 target failed:
    '--test it'
OUT
wred rs 'nextest, a test past its timeout (fixture)' '     Summary .   0.003s. 2 tests run: 1 passed, 1 timed out' <<'OUT'
     Summary [   0.003s] 2 tests run: 1 passed, 1 timed out, 0 skipped
OUT
wred java 'Surefire, an error and no failure, behind docker compose (fixture)' 'app-1  | .ERROR. Tests run: 2, Failures: 0, Errors: 1' <<'OUT'
app-1  | [ERROR] Tests run: 2, Failures: 0, Errors: 1, Skipped: 0
OUT
wred - 'unittest behind docker compose (fixture)' 'web-1  | FAILED (failures=1)' <<'OUT'
web-1  | Ran 2 tests in 0.000s
web-1  | FAILED (failures=1)
OUT
wgreen js 'mocha, a suite named for a red total (fixture)' <<'OUT'
  Tests: 1 failed
    ✔ adds

  1 passing (3ms)
OUT
wgreen js 'TAP, a skipped not ok (fixture)' <<'OUT'
not ok 2 - needs a network # SKIP offline
1..2
# tests 2
OUT
wgreen go 'gotestsum per module, both rerun to green (fixture)' <<'OUT'
DONE 2 tests, 1 failure in 0.002s
=== FAIL: . TestAdd (re-run 1) (0.00s)
DONE 3 runs, 4 tests, 2 failures in 0.051s
DONE 2 tests, 1 failure in 0.002s
=== FAIL: . TestSub (0.00s)
DONE 2 runs, 3 tests, 1 failure in 0.051s
OUT
wgreen rs 'an older nextest, a retried test whose first try failed (fixture)' <<'OUT'
test result: FAILED. 0 passed; 1 failed; 0 ignored; 0 measured; 2 filtered out; finished in 0.00s
     Summary [   0.003s] 2 tests run: 2 passed (1 flaky), 1 skipped
OUT
wred - 'pytest -q, a red run then a green one (fixture)' 'F  *.100%.' <<'OUT'
F                                                                        [100%]
1 failed in 0.01s
.                                                                        [100%]
1 passed in 0.25s
OUT
wgreen - 'pytest -q -s over a pytester test run with -q (fixture)' <<'OUT'
F                                                                        [100%]
FAILED test_x.py::test_in - assert 0
1 failed in 0.01s
.
1 passed in 0.25s
OUT
wgreen - 'pytest -s over a pytester test, behind docker compose (fixture)' <<< "$(pytest_s '============================== 2 passed in 0.24s ===============================' | sed 's/^/app-1  | /')"
# A pytester session killed before its closing total must not take the outer session's for it (fixtures).
dead="$(printf '%s\n' "$inner" | head -n 3)"
inner="$dead" pytest_s 'FAILED test_a.py::test_b - assert 0' > "$RF/dead.out"
wr 2 py 'a red pytest run whose pytester session was killed, then a green run -> failing-suite(2)' 'VERDICT: failing-suite' <<< "$(cat "$RF/dead.out"; printf '%s\n' '=== 1 failed, 1 passed in 0.24s ===' '=== test session starts ===' 'rootdir: /w' 'test_c.py .' '=== 1 passed in 0.10s ===')"
wgreen py 'a green pytest run whose pytester session was killed' <<< "$(inner="$dead" pytest_s '=== 1 passed in 0.24s ===')"
wgreen py 'a green pytest run in a repository under a pytest temp dir' <<< "$(printf '%s\n' '=== test session starts ===' 'rootdir: /tmp/pytest-of-me/pytest-3/repo0' 'test_c.py .' '=== 1 passed in 0.10s ===')"
rm -f "$RF/dead.out"

# A package.json script is a wrapper too; a runner the gate starts itself is not, so its exit 0 stands.
NW="$WS/npm-wrap"; mkdir -p "$NW"; printf 'module.exports = 1;\n' > "$NW/impl.js"
printf '{ "name": "fx", "version": "1.0.0", "scripts": { "test": "(cat ./out.txt; exit 1) || true" } }\n' > "$NW/package.json"
printf 'Test Suites: 1 failed, 1 total\nTests:       1 failed, 2 passed, 3 total\n' > "$NW/out.txt"
case_run "npm test wrapping a red jest, exit 0 -> failing-suite(2)" "$NW" 2 --label 'VERDICT: failing-suite' --label 'over a red run; it says: Test Suites: 1 failed' -- --changed impl.js
printf 'Test Suites: 1 passed, 1 total\nTests:       3 passed, 3 total\n' > "$NW/out.txt"
case_run "npm test wrapping a green jest, exit 0 -> covered(0)" "$NW" 0 --label 'VERDICT: covered' -- --changed impl.js
GD="$WS/go-direct"; mkdir -p "$GD"; printf 'package p\n' > "$GD/impl.go"; printf 'package p\n' > "$GD/impl_test.go"
printf -- '--- FAIL: TestAdd (0.00s)\nFAIL\nFAIL\texample/calc\t0.004s\n' > "$GD/.gostub.out"
case_run "go built-in, exit 0 over a FAIL line -> covered(0), the runner's own exit status stands" "$GD" 0 --label 'VERDICT: covered' -- --changed impl.go
WRAPPED=1 case_run "WRAPPED inherited from the environment changes nothing -> covered(0)" "$GD" 0 --label 'VERDICT: covered' -- --changed impl.go
# ---- ZR. an all-red mocha or cargo run is failing-suite; a run with no test at all stays empty-suite.
allred="$(printf '  0 passing (11ms)\n  1 pending\n  2 failing\n')"
cargo_allred="$(printf 'test tests::adds ... FAILED\n\ntest result: FAILED. 0 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s\n\nerror: test failed, to rerun pass `--lib`\n')"
cargo_abort="$(printf 'running 1 test\nerror: test failed, to rerun pass `--lib`\n   Doc-tests calc\n\nrunning 0 tests\n\ntest result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s\n\nerror: 1 target failed:\n    `--lib`\n')"
cargo_none="$(printf 'running 0 tests\n\ntest result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s\n')"
redsib js src/calc.js 'all-red mocha' "$allred" 2 'it says:   2 failing'
redsib rs src/calc.rs 'all-red cargo' "$cargo_allred" 101 'it says: error: test failed, to rerun pass'
redsib rs src/calc.rs 'cargo --no-fail-fast, its one test binary aborted' "$cargo_abort" 101 'it says: error: test failed, to rerun pass'
wr 2 js 'mocha, every test red -> failing-suite(2)' 'VERDICT: failing-suite' <<< "$allred"
wr 2 rs 'cargo, every test red -> failing-suite(2)' 'VERDICT: failing-suite' <<< "$cargo_allred"
wr 2 js 'mocha, no test -> empty-suite(2)' 'VERDICT: empty-suite' <<< '  0 passing (1ms)'
wr 2 rs 'cargo, no test -> empty-suite(2)' 'VERDICT: empty-suite' <<< "$cargo_none"
wr 2 js 'mocha, no test, under a line a script printed that reads as its red count (fixture) -> empty-suite(2)' 'VERDICT: empty-suite' <<< "$(printf '  2 failing\n\n  0 passing (1ms)\n')"
wr 2 js 'jest, a suite that would not load and no test (fixture) -> empty-suite(2)' 'VERDICT: empty-suite' <<< "$(printf 'Test Suites: 1 failed, 1 total\nTests:       0 total\n')"
printf '#!/bin/sh\ncat ./zr.out\nexit 1\n' > "$RF/zr.sh"; chmod +x "$RF/zr.sh"
zr() { printf '%s\n' "$4" > "$RF/zr.out"; case_run "$1" "$RF" 2 --label "VERDICT: $3" -- --changed calc.ex --runner "./zr.sh::$2"; } # zr <desc> <empty regex> <verdict> <output>
zr "--runner whose empty regex is '0 passing', an all-red mocha run -> failing-suite(2)" '0 passing' failing-suite "$allred"
zr "--runner whose empty regex is '0 passing', no test and a linter red -> empty-suite(2)" '0 passing' empty-suite "$(printf '  0 passing (1ms)\n\n✖ 1 problem (1 error, 0 warnings)\n')"
zr "--runner whose empty regex is '0 passed', an all-red cargo run -> failing-suite(2)" '0 passed' failing-suite "$cargo_allred"
zr "--runner whose empty regex is '0 passed', an all-red nextest run (fixture) -> failing-suite(2)" '0 passed' failing-suite "$(printf '     Summary [   0.005s] 2 tests run: 0 passed, 2 failed, 0 skipped\n        FAIL [   0.004s] calc tests::adds\nerror: test run failed\n')"
RS4="$WS/rs-allred"; mkdir -p "$RS4/src"
printf '#[cfg(test)]\nmod tests { #[test] fn adds() { panic!("x") } }\n' > "$RS4/src/lib.rs"
printf '%s\n' "$cargo_allred" > "$RS4/.cargostub.out"; printf '101\n' > "$RS4/.cargostub.rc"
case_run "cargo test the gate runs itself, every test red -> failing-suite(2)" "$RS4" 2 --label 'VERDICT: failing-suite' -- --changed src/lib.rs
rm -f "$RF/wr.out" "$RF/wr.sh"

# ---- JC. jest's summary coloured or prefixed (2026-10-15). Colour codes were stripped for php
# only, the 'Tests:' count had to start the line, and "Snapshots:   0 total", printed on every jest
# run, matched the empty check: each of these green suites read empty-suite or unverifiable.
JC="$WS/js-colour"; mkdir -p "$JC"
printf 'module.exports = () => 42;\n' > "$JC/impl.js"
printf '{ "name": "fx", "version": "1.0.0", "scripts": { "test": "cat ./out.txt" } }\n' > "$JC/package.json"
printf '\033[1mTests:\033[22m       \033[1m\033[32m5 passed\033[39m\033[22m, 5 total\nSnapshots:   0 total\n' > "$JC/out.txt"
case_run "jest under FORCE_COLOR, 'Tests: 5 passed' in colour -> covered(0)" "$JC" 0 --label 'VERDICT: covered' -- --changed impl.js
printf 'web:test: Tests:       5 passed, 5 total\nweb:test: Snapshots:   0 total\n' > "$JC/out.txt"
case_run "jest behind a workspace prefix, 'web:test: Tests: 5 passed' -> covered(0)" "$JC" 0 --label 'VERDICT: covered' -- --changed impl.js
printf ' \033[2m Test Files \033[22m \033[1m\033[32m1 passed\033[39m\033[22m\033[90m (1)\033[39m\n\033[2m      Tests \033[22m \033[1m\033[32m5 passed\033[39m\033[22m\033[90m (5)\033[39m\n' > "$JC/out.txt"
case_run "vitest with CI set, 'Tests 5 passed (5)' in colour -> covered(0)" "$JC" 0 --label 'VERDICT: covered' -- --changed impl.js

# ---- TO. the suite timeout: documented, 1800 s by default, and the variable still moves it.
# At 60 s a large green suite read TIMED OUT -> unverifiable-suite.
case_run "--help documents BEHAVIORAL_GATE_TIMEOUT and its 1800 s default" "$RF" 3 --label 'BEHAVIORAL_GATE_TIMEOUT=<seconds> caps each suite run (default 1800' -- --help
case_run "a suite runs under the 1800 s default cap" "$CR1" 0 --label 'timeout 1800s' -- \
  --changed calc.ex --runner './suite.sh::^0 tests'
printf '#!/bin/sh\nsleep 5\necho "3 tests, 0 failures"\n' > "$RF/slow.sh"; chmod +x "$RF/slow.sh"
BEHAVIORAL_GATE_TIMEOUT=1 case_run "BEHAVIORAL_GATE_TIMEOUT=1 over a 5 s suite -> TIMED OUT, unverifiable(2)" "$RF" 2 --label 'TIMED OUT' -- \
  --changed calc.ex --runner './slow.sh::^0 tests'

# ---- I. isolation modes (2026-09-24). The fixture is its own git repo standing in for a
# LIVE project: a committed .env.example and artisan, an untracked .env holding the
# "credentials", and a test that drops ran.marker in whatever directory it runs in — so
# "was the live tree touched" is a file check, not an inference. The gate's worktrees go
# under the fixture's own .cc-artifacts/task-runner/iso/ (2026-10-14: $TMPDIR is invisible to a
# container that mounts the repo), so leftovers are countable there; TMPDIR stays private
# to this harness to prove nothing lands in it any more.
iso_ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
iso_bad() { printf 'FAIL: %s (%s)\n' "$1" "$2"; fail=$((fail+1)); [ -n "${3:-}" ] && printf '%s\n' "$3" | sed 's/^/    | /'; return 0; }
iso_gate() { # iso_gate <dir> <args...> -> sets IRC, IOUT
  set +e; IOUT=$( cd "$1" && shift && TMPDIR="$ISO_TMP" "$BG" "$@" 2>&1 ); IRC=$?; set -e
}
ISO_TMP="$WS/isotmp"; mkdir -p "$ISO_TMP"
LIVE="$WS/live-app"; mkdir -p "$LIVE/.cc-artifacts/task-runner/bg"
cat > "$LIVE/impl.js" <<'JS'
module.exports = () => 42;
JS
cat > "$LIVE/impl.test.js" <<'JS'
const test = require('node:test'); const assert = require('node:assert'); const fs = require('node:fs');
test('impl', () => {
  fs.writeFileSync('ran.marker', 'x');
  if (process.env.BG_EXPECT_ISO) {
    assert.strictEqual(fs.readFileSync('.env', 'utf8'), fs.readFileSync('.env.example', 'utf8'));
    assert.match(process.env.APP_KEY || '', /^base64:/);
    fs.writeFileSync(process.env.BG_PROBE_OUT, [process.cwd(), process.env.BG_TREE_REL || '', fs.readlinkSync('node_modules')].join('\n'));
  }
  assert.strictEqual(require('./impl.js')(), 42);
});
JS
printf 'APP_KEY=\nAPP_URL=http://localhost\n' > "$LIVE/.env.example"
printf '#!/usr/bin/env php\n' > "$LIVE/artisan"
printf '.env\nran.marker\n.cc-artifacts/\nnode_modules/\n' > "$LIVE/.gitignore"
mkdir -p "$LIVE/node_modules"
( cd "$LIVE" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm fixture )
printf 'APP_KEY=base64:LIVE-SECRET\nAPP_URL=https://live.example\n' > "$LIVE/.env"
live_env_sum=$(cksum < "$LIVE/.env"); live_status=$(git -C "$LIVE" status --porcelain)
live_head=$(git -C "$LIVE" rev-parse HEAD)

# I1. --isolate: runs in its own worktree, builds env there, records to the LIVE bg dir,
#     leaves no worktree and no temp dir behind, and the live tree is byte-identical.
PROBE="$WS/iso-probe"; LIVE_P=$(cd "$LIVE" && pwd -P); ISO_DIRS="$LIVE/.cc-artifacts/task-runner/iso"
set +e; IOUT=$( cd "$LIVE" && BG_EXPECT_ISO=1 BG_PROBE_OUT="$PROBE" TMPDIR="$ISO_TMP" "$BG" --isolate --changed impl.js 2>&1 ); IRC=$?; set -e
d="--isolate green suite -> covered(0), live tree untouched, worktree removed"
if [ "$IRC" != 0 ] || ! printf '%s' "$IOUT" | grep -q 'covered'; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif [ -e "$LIVE/ran.marker" ]; then iso_bad "$d" "test ran in the LIVE tree"
elif [ "$(cksum < "$LIVE/.env")" != "$live_env_sum" ]; then iso_bad "$d" "live .env CHANGED"
elif [ "$(git -C "$LIVE" status --porcelain)" != "$live_status" ]; then iso_bad "$d" "live git status CHANGED"
elif [ "$(git -C "$LIVE" worktree list | wc -l | tr -d ' ')" != 1 ]; then iso_bad "$d" "worktree left behind" "$(git -C "$LIVE" worktree list)"
elif [ -n "$(ls -A "$ISO_TMP")" ]; then iso_bad "$d" "temp dir left behind in TMPDIR" "$(ls -A "$ISO_TMP")"
elif [ "$(ls -A "$ISO_DIRS")" != .gitignore ]; then iso_bad "$d" "iso dir holds more than its .gitignore" "$(ls -A "$ISO_DIRS")"
elif ! grep -q '"verdict":"covered"' "$LIVE/.cc-artifacts/task-runner/bg/bg-$live_head.json" 2>/dev/null; then iso_bad "$d" "no bg record in the LIVE bg dir"
else iso_ok "$d"; fi

# I1b. WHERE it ran (2026-10-14): inside the repo's gitignored .cc-artifacts/task-runner/iso/, so a
#      container mounting the repo sees the tree; BG_TREE_REL names it from the repo root; and
#      the dependency link is relative, because an absolute host path dangles in the container.
d="--isolate tree lives under .cc-artifacts/task-runner/iso/, BG_TREE_REL names it, deps linked relatively"
probe_cwd=$(sed -n 1p "$PROBE" 2>/dev/null || true); probe_rel=$(sed -n 2p "$PROBE" 2>/dev/null || true); probe_link=$(sed -n 3p "$PROBE" 2>/dev/null || true)
case "$probe_cwd" in
  "$LIVE_P/.cc-artifacts/task-runner/iso/bg."*/tree)
    if [ "$probe_rel" != "${probe_cwd#"$LIVE_P"/}" ]; then iso_bad "$d" "BG_TREE_REL=<$probe_rel> for cwd <$probe_cwd>"
    elif [ "$probe_link" != ../../../../../node_modules ]; then iso_bad "$d" "node_modules -> <$probe_link>, want ../../../../../node_modules"
    elif [ "$(cat "$ISO_DIRS/.gitignore")" != '*' ]; then iso_bad "$d" "iso/.gitignore is not '*'"
    else iso_ok "$d"; fi ;;
  *) iso_bad "$d" "the suite ran in <$probe_cwd>" "$IOUT" ;;
esac

# I1c. a tree a killed gate left behind (a real worktree, older than a day) is swept by the next run.
git -C "$LIVE" worktree add --detach -q "$ISO_DIRS/bg.stale/tree" HEAD >/dev/null 2>&1
touch -t 202001010000 "$ISO_DIRS/bg.stale"
iso_gate "$LIVE" --isolate --changed impl.js
d="--isolate sweeps a day-old leftover worktree under iso/"
if [ "$IRC" != 0 ]; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif [ -e "$ISO_DIRS/bg.stale" ]; then iso_bad "$d" "bg.stale still there"
elif [ "$(git -C "$LIVE" worktree list | wc -l | tr -d ' ')" != 1 ]; then iso_bad "$d" "worktree still registered" "$(git -C "$LIVE" worktree list)"
else iso_ok "$d"; fi

# I1d. the tree sits inside the live repo, so a loader that walks UP for a .env (python-dotenv's
#      find_dotenv) reached the live one. With no .env.example to build from, the walk must stop
#      in the tree. The test does the walk from its cwd and writes what it found.
LIVE2="$WS/live-noexample"; mkdir -p "$LIVE2"
cat > "$LIVE2/impl.test.js" <<'JS'
const test = require('node:test'); const fs = require('node:fs'); const path = require('node:path');
test('nearest .env', () => {
  let d = process.cwd(), found = '';
  for (;;) { const f = path.join(d, '.env'); if (fs.existsSync(f)) { found = f; break; } if (path.dirname(d) === d) break; d = path.dirname(d); }
  fs.writeFileSync(process.env.BG_PROBE_OUT, found + '\n' + (found ? fs.readFileSync(found, 'utf8') : ''));
});
JS
printf '.env\n.cc-artifacts/\n' > "$LIVE2/.gitignore"
( cd "$LIVE2" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm fixture )
printf 'DATABASE_URL=postgres://LIVE-SECRET\n' > "$LIVE2/.env"; live2_sum=$(cksum < "$LIVE2/.env")
PROBE2="$WS/iso-probe-env"
set +e; IOUT=$( cd "$LIVE2" && BG_PROBE_OUT="$PROBE2" TMPDIR="$ISO_TMP" "$BG" --isolate --changed impl.test.js 2>&1 ); IRC=$?; set -e
d="--isolate with no .env.example: a parent-directory .env lookup stops in the tree, not at the live .env"
if [ "$IRC" != 0 ]; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif [ ! -s "$PROBE2" ]; then iso_bad "$d" "the suite wrote no probe" "$IOUT"
elif grep -q LIVE-SECRET "$PROBE2"; then iso_bad "$d" "the tree's nearest .env is the live one: $(head -n 1 "$PROBE2")"
elif [ "$(cksum < "$LIVE2/.env")" != "$live2_sum" ]; then iso_bad "$d" "live .env CHANGED"
else iso_ok "$d"; fi

# I1e. a committed .env.dist (Symfony's Dotenv reads it only while .env is absent) is the tree's
#      .env, not hidden behind an empty one (2026-10-15).
LIVE3="$WS/live-envdist"; mkdir -p "$LIVE3"
cat > "$LIVE3/impl.test.js" <<'JS'
const test = require('node:test'); const fs = require('node:fs');
test('tree .env', () => { fs.writeFileSync(process.env.BG_PROBE_OUT, fs.readFileSync('.env', 'utf8')); });
JS
printf 'APP_SECRET=from-dist\n' > "$LIVE3/.env.dist"; printf '.env\n.cc-artifacts/\n' > "$LIVE3/.gitignore"
( cd "$LIVE3" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm fixture )
printf 'APP_SECRET=LIVE-SECRET\n' > "$LIVE3/.env"
PROBE3="$WS/iso-probe-dist"
set +e; IOUT=$( cd "$LIVE3" && BG_PROBE_OUT="$PROBE3" TMPDIR="$ISO_TMP" "$BG" --isolate --changed impl.test.js 2>&1 ); IRC=$?; set -e
d="--isolate with a committed .env.dist and no .env.example: the tree's .env is the .env.dist"
if [ "$IRC" != 0 ]; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif [ "$(cat "$PROBE3" 2>/dev/null)" != 'APP_SECRET=from-dist' ]; then iso_bad "$d" "the tree's .env held <$(cat "$PROBE3" 2>/dev/null)>"
else iso_ok "$d"; fi

# I2. --isolate when `git worktree add` fails (unborn HEAD) -> refuse(3), nothing ran anywhere.
UNBORN="$WS/unborn"; mkdir -p "$UNBORN"; cp "$LIVE/impl.js" "$LIVE/impl.test.js" "$UNBORN/"
( cd "$UNBORN" && git init -q )
iso_gate "$UNBORN" --isolate --changed impl.js
d="--isolate, worktree add fails -> refuse(3), suite never ran"
if [ "$IRC" != 3 ] || ! printf '%s' "$IOUT" | grep -q 'nothing was run'; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif [ -e "$UNBORN/ran.marker" ]; then iso_bad "$d" "suite ran IN PLACE after the setup failed"
elif [ -n "$(ls -A "$ISO_TMP")" ] || [ -n "$(find "$UNBORN/.cc-artifacts/task-runner/iso" -name 'bg.*' 2>/dev/null)" ]; then iso_bad "$d" "temp dir left behind"
else iso_ok "$d"; fi

# I3. --isolate outside any git work tree -> refuse(3).
iso_gate "$N1" --isolate --changed impl.js
d="--isolate outside a git work tree -> refuse(3)"
{ [ "$IRC" = 3 ] && printf '%s' "$IOUT" | grep -q 'not inside a git work tree'; } && iso_ok "$d" || iso_bad "$d" "rc=$IRC" "$IOUT"

# I4. no flag inside a registered run's live tree -> refuse(3), naming --isolate; nothing ran.
printf '{"slug":"t"}\n' > "$LIVE/.cc-artifacts/task-runner/active-run.json"
iso_gate "$LIVE" --changed impl.js
d="no flag in a registered run's live tree -> refuse(3) naming --isolate"
if [ "$IRC" != 3 ] || ! printf '%s' "$IOUT" | grep -q -- '--isolate'; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif [ -e "$LIVE/ran.marker" ]; then iso_bad "$d" "suite ran in the live tree"
else iso_ok "$d"; fi

# I5. --isolate and --in-place together -> usage(3).
iso_gate "$LIVE" --isolate --in-place --changed impl.js
d="--isolate with --in-place -> usage error(3)"
{ [ "$IRC" = 3 ] && printf '%s' "$IOUT" | grep -q 'mutually exclusive'; } && iso_ok "$d" || iso_bad "$d" "rc=$IRC" "$IOUT"

# I6. --in-place is the explicit escape: runs in cwd even with the sentinel present.
#     (Last on purpose — it writes ran.marker into the fixture.)
iso_gate "$LIVE" --in-place --changed impl.js
d="--in-place escape with the sentinel present -> covered(0) in cwd"
{ [ "$IRC" = 0 ] && [ -e "$LIVE/ran.marker" ]; } && iso_ok "$d" || iso_bad "$d" "rc=$IRC" "$IOUT"

# I7. STATE ROOT (0.41.0): --in-place from a SUBDIRECTORY writes its verdict record to the
#     repo root's armed bg dir. Before, it looked for sub/.cc-artifacts/task-runner/bg, found it
#     unarmed, and left the root's record (I1's "covered") untouched.
mkdir -p "$LIVE/docs"
iso_gate "$LIVE/docs" --in-place --changed notes.md
d="--in-place from a subdirectory -> verdict recorded at the repo root, no sub/.cc-artifacts"
if [ "$IRC" != 0 ]; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif ! grep -q '"verdict":"no-executable-surface"' "$LIVE/.cc-artifacts/task-runner/bg/bg-$live_head.json" 2>/dev/null; then iso_bad "$d" "root bg record not rewritten"
elif [ -e "$LIVE/docs/.claude" ] || [ -e "$LIVE/docs/.cc-artifacts" ]; then iso_bad "$d" "a .claude/ or .cc-artifacts/ appeared under docs/"
else iso_ok "$d"; fi

# I8. IN FLIGHT (2026-10-14): while the gate runs, the LIVE bg dir holds running.pid naming the
#     gate and the HEAD it judges, so ccm-guard's Stop gate can tell "running" from "never run";
#     it is gone after exit. A file a second gate has since rewritten is left alone.
#     Line 3 (2026-10-15) is the deadline candor holds a stop until: start + total + 60 s.
printf '#!/bin/sh\nsleep 2\necho "3 tests, 0 failures"\n' > "$LIVE/slow-suite.sh"; chmod +x "$LIVE/slow-suite.sh"
( cd "$LIVE" && git add slow-suite.sh && git -c user.email=t@t -c user.name=t commit -qm slow )
slow_head=$(git -C "$LIVE" rev-parse HEAD); PIDF="$LIVE/.cc-artifacts/task-runner/bg/running.pid"; rm -f "$PIDF"
bg_inflight() { # starts the gate in the background, sets GPID, T0 and T1, waits for running.pid
  T0=$(date +%s)
  ( cd "$LIVE" && TMPDIR="$ISO_TMP" exec "$BG" --isolate --changed calc.ex --runner './slow-suite.sh::^0 tests' ) >"$WS/i8.out" 2>&1 &
  GPID=$!
  for _ in $(seq 1 50); do [ -s "$PIDF" ] && break; sleep 0.1; done
  T1=$(date +%s)
}
deadline_is() { # deadline_is <desc> <total>: line 3 of $seen lies in [T0 + total + 60 - 1, T1 + total + 60 + 1]
  local dl; dl=$(printf '%s\n' "$seen" | sed -n 3p)
  case "$dl" in '' | *[!0-9]*) iso_bad "$1" "line 3 <$dl> is no epoch"; return 0 ;; esac
  if [ "$dl" -ge $((T0 + $2 + 59)) ] && [ "$dl" -le $((T1 + $2 + 61)) ]; then iso_ok "$1"
  else iso_bad "$1" "deadline $dl, want $((T0 + $2 + 60))..$((T1 + $2 + 60))"; fi
}
bg_inflight; seen=$(cat "$PIDF" 2>/dev/null || true)
set +e; wait "$GPID"; grc=$?; set -e
d="a running gate holds bg/running.pid (its PID, then HEAD); the file is gone after exit"
if [ "$(printf '%s\n' "$seen" | sed -n 1,2p)" != "$(printf '%s\n%s' "$GPID" "$slow_head")" ]; then iso_bad "$d" "running.pid held <$seen>, want <$GPID / $slow_head>" "$(cat "$WS/i8.out")"
elif [ "$grc" != 0 ]; then iso_bad "$d" "rc=$grc" "$(cat "$WS/i8.out")"
elif [ -e "$PIDF" ]; then iso_bad "$d" "running.pid left after exit"
else iso_ok "$d"; fi
deadline_is "running.pid line 3: the deadline, start + the 6600 s total + 60 s" 6600
BEHAVIORAL_GATE_TOTAL=86400 bg_inflight; seen=$(cat "$PIDF" 2>/dev/null || true)
set +e; wait "$GPID"; set -e
deadline_is "BEHAVIORAL_GATE_TOTAL=86400 moves the deadline with it: start + 86400 + 60 s" 86400
bg_inflight; printf '999999\n%s\n' "$slow_head" > "$PIDF"
set +e; wait "$GPID"; set -e
d="a running.pid another gate rewrote is not removed by this one's exit"
[ "$(head -n 1 "$PIDF" 2>/dev/null)" = 999999 ] && iso_ok "$d" || iso_bad "$d" "file: <$(cat "$PIDF" 2>/dev/null)>"
rm -f "$PIDF"

# I9. a run registered before 2026-11-14 keeps its state in .claude/task-runner/: the gate still refuses the live tree,
#     copies that dir once (never iso/), records the verdict in the copy, and leaves the old dir as it was.
OLDL="$WS/live-old"; mkdir -p "$OLDL/.claude/task-runner/bg" "$OLDL/.claude/task-runner/iso/bg.dead"
cp "$LIVE/impl.js" "$LIVE/impl.test.js" "$OLDL/"; printf 'ran.marker\n.claude/\n.cc-artifacts/\n' > "$OLDL/.gitignore"
( cd "$OLDL" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm fixture )
printf '{"slug":"t"}\n' > "$OLDL/.claude/task-runner/active-run.json"; old_head=$(git -C "$OLDL" rev-parse HEAD)
old_tree=$(cd "$OLDL/.claude" && find . | sort)
iso_gate "$OLDL" --changed impl.js
d="a run under .claude/task-runner/ -> the live tree is still refused(3)"
{ [ "$IRC" = 3 ] && [ ! -e "$OLDL/ran.marker" ]; } && iso_ok "$d" || iso_bad "$d" "rc=$IRC" "$IOUT"
iso_gate "$OLDL" --in-place --changed notes.md
d="a run under .claude/task-runner/ -> the verdict lands in .cc-artifacts/task-runner/bg/, iso/ not copied, the old dir as it was"
if [ "$IRC" != 0 ]; then iso_bad "$d" "rc=$IRC" "$IOUT"
elif ! grep -q '"verdict":"no-executable-surface"' "$OLDL/.cc-artifacts/task-runner/bg/bg-$old_head.json" 2>/dev/null; then iso_bad "$d" "no record in the new bg dir"
elif [ -e "$OLDL/.cc-artifacts/task-runner/iso" ]; then iso_bad "$d" "iso/ was copied"
elif [ "$(cd "$OLDL/.claude" && find . | sort)" != "$old_tree" ]; then iso_bad "$d" "the old dir changed"
else iso_ok "$d"; fi

# ---- TT. the gate's own total (2026-10-15). From CLI 2.1.285 the host stops a background Bash
# call at its timeout (2 h max) and the stopped gate writes no verdict; seven suites at 1800 s ran
# 210 minutes. took_under <secs> <desc> checks the wall time of the case just run.
took_under() { if [ $((SECONDS - t0)) -lt "$1" ]; then iso_ok "$2"; else iso_bad "$2" "took $((SECONDS - t0)) s"; fi; }
TT="$WS/total"; mkdir -p "$TT/bin" "$TT/py"; : > "$TT/calc.ex"; : > "$TT/py/impl.py"; : > "$TT/py/test_impl.py"
printf '#!/bin/sh\nsleep 4\necho "3 tests, 0 failures"\n' > "$TT/slow.sh"
printf '#!/bin/sh\n[ "$1" = --help ] && sleep 4\necho "usage: tool [--help]"\n' > "$TT/tool"
printf '#!/bin/sh\ntrap "" TERM\nsleep 20\necho "1 passed"\n' > "$TT/bin/pytest"
chmod +x "$TT/slow.sh" "$TT/tool" "$TT/bin/pytest"
case_run "--help documents BEHAVIORAL_GATE_TOTAL and its 6600 s default" "$RF" 3 --label 'BEHAVIORAL_GATE_TOTAL=<seconds> caps the whole gate (default 6600)' -- --help
t0=$SECONDS
BEHAVIORAL_GATE_TOTAL=2 case_run "BEHAVIORAL_GATE_TOTAL=2: a 4 s suite is cut and the next runner never starts -> unverifiable(2)" "$TT" 2 \
  --label 'BEHAVIORAL_GATE_TOTAL (2s) is spent' -- --changed calc.ex --runner './slow.sh::^0 tests' --runner 'echo 3 tests::^0 tests'
took_under 4 "BEHAVIORAL_GATE_TOTAL=2: the gate ends at its total, not after the 4 s suite"
BEHAVIORAL_GATE_TOTAL=2 case_run "BEHAVIORAL_GATE_TOTAL=2: a --help probe it cuts short is unverifiable(2), not entrypoint-error" "$TT" 2 \
  --label 'BEHAVIORAL_GATE_TOTAL spent at entrypoint' -- --changed calc.ex --runner 'echo 3 tests::^0 tests' --entrypoint ./tool
t0=$SECONDS
PATH="$TT/bin:$PATH" BEHAVIORAL_GATE_TIMEOUT=1 case_run "a suite ignoring TERM past a 1 s cap is killed -> TIMED OUT, unverifiable(2)" "$TT/py" 2 \
  --label 'pytest: TIMED OUT' -- --changed impl.py
took_under 15 "a suite ignoring TERM is killed 10 s after its cap, not waited on for its 20 s"
case_run "--help says how to lift the total where the host sets no limit" "$RF" 3 --label 'e.g. BEHAVIORAL_GATE_TOTAL=14400' -- --help
# The clock and its inputs (2026-10-15): `08` was octal and ended the gate with exit 1; an inherited
# SECONDS spent the total before anything ran; `30m`, which GNU timeout reads, made the cap tests error,
# so the total never cut the suite.
BEHAVIORAL_GATE_TOTAL=08 case_run "BEHAVIORAL_GATE_TOTAL=08 is 8 s, not an octal error -> covered(0)" "$TT" 0 \
  --label 'VERDICT: covered' -- --changed calc.ex --runner 'echo 3 tests::^0 tests'
printf '#!/bin/sh\nexec env SECONDS=100000 "%s" "$@"\n' "$BG" > "$TT/gate-seconds"; chmod +x "$TT/gate-seconds"
BG="$TT/gate-seconds" case_run "SECONDS=100000 inherited from the environment does not spend the total -> covered(0)" "$TT" 0 \
  --label 'VERDICT: covered' -- --changed calc.ex --runner 'echo 3 tests::^0 tests'
t0=$SECONDS
BEHAVIORAL_GATE_TIMEOUT=30m BEHAVIORAL_GATE_TOTAL=2 case_run "BEHAVIORAL_GATE_TIMEOUT=30m: the total still cuts a 4 s suite -> unverifiable(2)" "$TT" 2 \
  --label 'BEHAVIORAL_GATE_TOTAL (2s) is spent' -- --changed calc.ex --runner './slow.sh::^0 tests' --runner 'echo 3 tests::^0 tests'
took_under 4 "BEHAVIORAL_GATE_TIMEOUT=30m: the gate ends at its 2 s total"
BEHAVIORAL_GATE_TIMEOUT=1m case_run "BEHAVIORAL_GATE_TIMEOUT=1m caps a suite at 60 s" "$TT" 0 \
  --label 'timeout 60s' -- --changed calc.ex --runner 'echo 3 tests::^0 tests'
BEHAVIORAL_GATE_TIMEOUT=1.5m case_run "BEHAVIORAL_GATE_TIMEOUT=1.5m is refused -> usage error(3)" "$TT" 3 \
  --label 'BEHAVIORAL_GATE_TIMEOUT must be whole seconds' -- --changed calc.ex --runner 'echo 3 tests::^0 tests'

# ---- PF. long runner output. Each runner here prints its signal line, then 280 KiB (past twice the 64 KiB pipe buffer of Linux and
# macOS): a reader that stops at its match must not lose it to SIGPIPE under pipefail. A closing line, where one is given, is what a
# reader that lost the signal would read instead.
PF="$WS/pipefail"; mkdir -p "$PF/bin" "$PF/java/src/main/java" "$PF/java/src/test/java" "$PF/node"
awk 'BEGIN { x = sprintf("%2000s", ""); gsub(/ /, "x", x); for (i = 1; i <= 140; i++) print x }' > "$PF/filler"
printf '#!/bin/sh\ncat ./race.head "%s"\n[ ! -f ./race.tail ] || cat ./race.tail\nexit 0\n' "$PF/filler" > "$PF/race.sh"; chmod +x "$PF/race.sh"
pf() { # pf <desc> <lang> <changed> <want rc> <want label> <signal line> [<closing line>]
  printf '%s\n' "$6" > "$PF/race.head"
  if [ -n "${7:-}" ]; then printf '%s\n' "$7" > "$PF/race.tail"; else rm -f "$PF/race.tail"; fi
  case_run "race: --runner-for $2, $1" "$PF" "$4" --label "$5" -- --changed "$3" --runner-for "$2" './race.sh::NEVER-PRINTED'
}
pf "jest 'Tests: 3 passed' first -> covered(0)" js src/calc.js 0 'VERDICT: covered' 'Tests:       3 passed, 3 total'
pf "jest 'No tests found' first -> empty-suite(2)" js src/calc.js 2 'VERDICT: empty-suite' 'No tests found, exiting with code 1'
pf "a [build failed] package first, an ok package last -> unverifiable-suite(2)" go src/calc.go 2 'VERDICT: unverifiable-suite' \
  '{"Action":"output","Package":"example/calc","Output":"FAIL\texample/calc [build failed]\n"}' "$(printf 'ok  \texample/util\t0.004s')"
pf "an ok package first -> covered(0)" go src/calc.go 0 'VERDICT: covered' "$(printf 'ok  \texample/calc\t0.004s')"
pf "'[no test files]' first -> empty-suite(2)" go src/calc.go 2 'VERDICT: empty-suite' "$(printf '?   \texample/calc\t[no test files]')"
pf "PHPUnit 'No tests executed!' first -> empty-suite(2)" php src/Calc.php 2 'VERDICT: empty-suite' 'No tests executed!'
pf "PHPUnit FAILURES! first, its Tests: line last, wrapper exit 0 -> failing-suite(2)" php src/Calc.php 2 'VERDICT: failing-suite' \
  'FAILURES!' 'Tests: 2, Assertions: 2, Failures: 1.'
pf "PHPUnit 'OK (3 tests' first -> covered(0)" php src/Calc.php 0 'VERDICT: covered' 'OK (3 tests, 3 assertions)'
pf "a compile error first, a passing test result last -> unverifiable-suite(2)" rs src/calc.rs 2 'VERDICT: unverifiable-suite' \
  'error[E0425]: cannot find value x in this scope' 'test result: ok. 3 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s'
pf "'3 passed' test result first -> covered(0)" rs src/calc.rs 0 'VERDICT: covered' 'test result: ok. 3 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s'
pf "'0 passed' test result first -> empty-suite(2)" rs src/calc.rs 2 'VERDICT: empty-suite' 'test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s'
pf "'0 examples' first -> empty-suite(2)" rb src/calc.rb 2 'VERDICT: empty-suite' '0 examples, 0 failures'
pf "'3 examples' first -> covered(0)" rb src/calc.rb 0 'VERDICT: covered' '3 examples, 0 failures'
pf "'Tests run: 0' first -> empty-suite(2)" java src/Calc.java 2 'VERDICT: empty-suite' '[INFO] Tests run: 0, Failures: 0, Errors: 0, Skipped: 0'
pf "test UP-TO-DATE first, a count last -> unverifiable-suite(2)" java src/Calc.java 2 'VERDICT: unverifiable-suite' \
  '> Task :test UP-TO-DATE' '[INFO] Tests run: 3, Failures: 0, Errors: 0, Skipped: 0'
pf "'Tests run: 3' first -> covered(0)" java src/Calc.java 0 'VERDICT: covered' '[INFO] Tests run: 3, Failures: 0, Errors: 0, Skipped: 0'
rm -f "$PF/race.tail"
# The built-in gradle path's weak signal.
printf 'public class Calc {}\n' > "$PF/java/src/main/java/Calc.java"; printf 'public class CalcTest {}\n' > "$PF/java/src/test/java/CalcTest.java"
mk_stub "$PF/java/gradlew" .gradlestub.out .gradlestub.rc
{ printf 'BUILD SUCCESSFUL in 572ms\n'; cat "$PF/filler"; } > "$PF/java/.gradlestub.out"
case_run "race: gradle built-in, BUILD SUCCESSFUL first -> covered(0)" "$PF/java" 0 --label 'VERDICT: covered' -- --changed src/main/java/Calc.java
# node --test's fallback when it printed no pass/fail/todo count: a stub node first on PATH.
printf 'module.exports = 1;\n' > "$PF/node/impl.js"; : > "$PF/node/impl.test.js"
mk_stub "$PF/bin/node" .nodestub.out .nodestub.rc
{ printf '# tests 0\n'; cat "$PF/filler"; } > "$PF/node/.nodestub.out"
PATH="$PF/bin:$PATH" case_run "race: node --test, 'tests 0' first -> empty-suite(2)" "$PF/node" 2 --label 'VERDICT: empty-suite' -- --changed impl.js
{ printf '# tests 3\n'; cat "$PF/filler"; } > "$PF/node/.nodestub.out"
PATH="$PF/bin:$PATH" case_run "race: node --test, 'tests 3' first -> covered(0)" "$PF/node" 0 --label 'VERDICT: covered' -- --changed impl.js
# A --runner's own empty regex.
printf '0 tests, 0 failures\n' > "$PF/race.head"
case_run "race: --runner, its empty signal first -> empty-suite(2)" "$PF" 2 --label 'VERDICT: empty-suite' -- --changed calc.ex --runner './race.sh::^0 tests'
# An entrypoint's usage text on a non-zero --help, and the four differential reads.
{ printf 'usage: tool [--flag]\n'; cat "$PF/filler"; } > "$PF/usage.out"
printf '#!/bin/sh\ncat ./usage.out\nexit 2\n' > "$PF/usage-tool"; chmod +x "$PF/usage-tool"
case_run "race: --help exits 2 after usage text -> not entrypoint-error, covered(0)" "$PF" 0 --label 'VERDICT: covered' -- \
  --changed calc.ex --runner 'echo 3 tests::^0 tests' --entrypoint ./usage-tool
printf '#!/bin/sh\ncase "${1:-}" in\n  --help) echo "usage: diff-tool [--flag]" ;;\n  --flag) cat ./ep.with ;;\n  *) cat ./ep.without ;;\nesac\n' > "$PF/diff-tool"; chmod +x "$PF/diff-tool"
pfd() { # pfd <desc> <want rc> <want label>: ./ep.with and ./ep.without are already written
  case_run "race: differential, $1" "$PF" "$2" --label "$3" -- \
    --changed calc.ex --runner 'echo 3 tests::^0 tests' --entrypoint ./diff-tool --differential '--flag::mode=flagged::mode=default'
}
{ printf 'mode=flagged\n'; cat "$PF/filler"; } > "$PF/ep.with"; printf 'mode=default\n' > "$PF/ep.without"
pfd "its with-marker first in the flagged output -> covered(0)" 0 'VERDICT: covered'
printf 'mode=flagged\n' > "$PF/ep.with"; { printf 'mode=flagged\n'; cat "$PF/filler"; printf 'mode=default\n'; } > "$PF/ep.without"
pfd "its with-marker first in the unflagged output too -> dead-affordance(2)" 2 'VERDICT: dead-affordance'
printf 'mode=flagged\n' > "$PF/ep.with"; { printf 'mode=default\n'; cat "$PF/filler"; } > "$PF/ep.without"
pfd "its without-marker first in the unflagged output -> covered(0)" 0 'VERDICT: covered'
{ printf 'mode=default\n'; cat "$PF/filler"; printf 'mode=flagged\n'; } > "$PF/ep.with"; printf 'mode=default\n' > "$PF/ep.without"
pfd "its without-marker first in the flagged output too -> dead-affordance(2)" 2 'VERDICT: dead-affordance'

# ---- UD. a directory find cannot read, visited before the test file: the probe goes by find's output, not its exit status, which the
# unreadable directory makes non-zero. One case per language probe; they skip only where find reads the dir anyway (root).
UD="$WS/unreadable"; mkdir -p "$UD/bin"
printf '#!/bin/sh\necho "1 passed in 0.01s"\n' > "$UD/bin/pytest"
printf '#!/bin/sh\nprintf "# tests 1\\n# pass 1\\n# fail 0\\n"\n' > "$UD/bin/node"; chmod +x "$UD/bin/pytest" "$UD/bin/node"
# lock_before <fixture> <parent> <test file in parent>: makes two dirs in <parent>, locks the one find lists first and moves the test
# file into the other, so no file system's readdir order (hashed, creation or newest first) can put the test first; 2 as root.
lock_before() {
  local p="$1/$2" first
  mkdir "$p/ud-a" "$p/ud-b"
  first=$(cd "$p" && find . -mindepth 1 -maxdepth 1 \( -name ud-a -o -name ud-b \) -print -quit)
  case $first in
    ./ud-a) mv "$p/$3" "$p/ud-b/" ;;
    ./ud-b) mv "$p/$3" "$p/ud-a/" ;;
    *) return 1 ;;
  esac
  chmod 000 "$p/${first#./}"
  ( cd "$1" && ! find . > /dev/null 2>&1 ) || return 2
}
ud() { # ud <lang> <fixture> <parent of the test file> <test file> <changed>
  local rc=0
  lock_before "$2" "$3" "$4" || rc=$?
  case $rc in
    0) PATH="$UD/bin:$PATH" case_run "unreadable dir before the $1 test file -> covered(0), not no-behavioral-coverage" "$2" 0 --label 'VERDICT: covered' -- --changed "$5" ;;
    2) printf 'SKIP: unreadable dir before the %s test file (find reads an unreadable dir here: root)\n' "$1" ;;
    *) printf 'FAIL: unreadable dir before the %s test file (find listed neither new dir)\n' "$1"; fail=$((fail+1)) ;;
  esac
  chmod 755 "$2/$3/ud-a" "$2/$3/ud-b" 2> /dev/null || true
}
mkdir -p "$UD/py" "$UD/js" "$UD/go" "$UD/php/vendor/bin" "$UD/rs/src" "$UD/rs/tests" "$UD/rb" "$UD/java/src/main/java"
: > "$UD/py/impl.py"; : > "$UD/py/test_impl.py"
printf 'module.exports = 1;\n' > "$UD/js/impl.js"; : > "$UD/js/impl.test.js"
printf 'package p\n' > "$UD/go/impl.go"; printf 'package p\n' > "$UD/go/impl_test.go"; printf 'ok  \texample/pkg\t0.010s\n' > "$UD/go/.gostub.out"
printf '<?php class Calc {}\n' > "$UD/php/Calc.php"; printf '<?php final class CalcTest {}\n' > "$UD/php/CalcTest.php"
mk_stub "$UD/php/vendor/bin/phpunit" .phpstub.out .phpstub.rc; printf 'OK (1 test, 1 assertion)\n' > "$UD/php/.phpstub.out"
printf 'pub fn add(a: i32, b: i32) -> i32 { a + b }\n' > "$UD/rs/src/lib.rs"; printf '// an integration test\n' > "$UD/rs/tests/it.rs"
printf 'test result: ok. 1 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s\n' > "$UD/rs/.cargostub.out"
printf 'module Calc\nend\n' > "$UD/rb/calc.rb"; : > "$UD/rb/calc_spec.rb"; printf '1 example, 0 failures\n' > "$UD/rb/.rspecstub.out"
printf 'public class Calc {}\n' > "$UD/java/src/main/java/Calc.java"; printf 'public class CalcTest {}\n' > "$UD/java/CalcTest.java"
mk_stub "$UD/java/gradlew" .gradlestub.out .gradlestub.rc; printf '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0\n' > "$UD/java/.gradlestub.out"
ud py "$UD/py" . test_impl.py impl.py
ud js "$UD/js" . impl.test.js impl.js
ud go "$UD/go" . impl_test.go impl.go
ud php "$UD/php" . CalcTest.php Calc.php
ud rs "$UD/rs" tests it.rs src/lib.rs
ud rb "$UD/rb" . calc_spec.rb calc.rb
ud java "$UD/java" . CalcTest.java src/main/java/Calc.java

# ---- tally ----
printf '\nbehavioral-gate.test: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
