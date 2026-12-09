#!/usr/bin/env bash
# Tests for negative-control.sh (B3b isolated red-before-green).
#
# SAFETY: every fixture is built under a mktemp -d workspace; negative-control.sh
# is always invoked with CWD set to a fixture dir, so it only ever copies+mutates
# a throwaway temp - never the live repo. Each fixture case snapshots
# `git status --porcelain` (from the repo root) before and after and asserts it is
# byte-identical, proving the control left the caller's tree untouched.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
NC="$here/../negative-control.sh"
repo_root=$(cd "$here" && git rev-parse --show-toplevel)

[ -x "$NC" ] || { printf 'FAIL: negative-control.sh not executable at %s\n' "$NC"; exit 1; }

WS=$(mktemp -d)
trap 'rm -rf "$WS"' EXIT

pass=0; fail=0
git_snap() { ( cd "$repo_root" && git status --porcelain ); }

# ---- real fixture harness: assert exit code AND live-tree-untouched ----
case_run() {
  local desc="$1" wd="$2" exp="$3"; shift 3
  local before after out rc ok reason
  before=$(git_snap)
  set +e
  out=$( cd "$wd" && "$NC" "$@" 2>&1 )
  rc=$?
  set -e
  after=$(git_snap)
  ok=1; reason=""
  [ "$rc" = "$exp" ] || { ok=0; reason="rc=$rc want=$exp"; }
  if [ "$before" != "$after" ]; then ok=0; reason="$reason; git-status CHANGED (live tree mutated!)"; fi
  if [ "$ok" = 1 ]; then
    printf 'PASS: %s (rc=%s, tree-untouched)\n' "$desc" "$rc"; pass=$((pass+1))
  else
    printf 'FAIL: %s (%s)\n' "$desc" "$reason"
    printf '%s\n' "$out" | tail -8 | sed 's/^/  | /'
    fail=$((fail+1))
  fi
}

# ---- classifier-signature harness: deterministic, no runtime needed ----
case_classify() {
  local desc="$1" exp="$2" blob="$3"
  local before after got treeok
  before=$(git_snap)
  got=$(printf '%s' "$blob" | "$NC" --classify-stdin)
  after=$(git_snap)
  treeok=yes; [ "$before" = "$after" ] || treeok=no
  if [ "$got" = "$exp" ] && [ "$treeok" = yes ]; then
    printf 'PASS: classify %s -> %s (tree-untouched)\n' "$desc" "$got"; pass=$((pass+1))
  else
    printf 'FAIL: classify %s -> got=%s want=%s tree-untouched=%s\n' "$desc" "$got" "$exp" "$treeok"
    fail=$((fail+1))
  fi
}

# node-`--test`-requiring live fixtures are gated: on a host without node they SKIP
# (not hard-fail), mirroring the dogfood harness. The classifier-signature stubs and
# the pure-bash regression cases below need no runtime and always run.
HAVE_NODE=0; command -v node >/dev/null 2>&1 && HAVE_NODE=1
maybe_node() { # gate a case whose --verify invokes `node --test`
  if [ "$HAVE_NODE" = 1 ]; then case_run "$@"; else printf 'SKIP: %s (node unavailable)\n' "$1"; fi
}

# ===================== node fixtures (gated on node) =====================

# --- vacuous: the test never checks the feature, so the mutation is undetected ---
V="$WS/vacuous"; mkdir -p "$V"
cat > "$V/impl.js" <<'JS'
function feature() { return 42; }
module.exports = { feature };
JS
cat > "$V/smoke.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
require('./impl.js');            // feature loads but is never asserted against
test('smoke', () => { assert.ok(true); });
JS
maybe_node "vacuous: mutation undetected -> green in both states" "$V" 2 \
  --verify 'node --test smoke.test.js' --target impl.js --mutate 's/return 42/return 0/'

# --- discriminating: a real assertion that the mutation breaks ---
D="$WS/disc"; mkdir -p "$D"
cat > "$D/impl.js" <<'JS'
function add(a, b) { return a + b; }
module.exports = { add };
JS
cat > "$D/add.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { add } = require('./impl.js');
test('add', () => { assert.strictEqual(add(2, 3), 5); });
JS
maybe_node "discriminating: assertion-red on mutated, green on unmutated" "$D" 0 \
  --verify 'node --test add.test.js' --target impl.js --mutate 's/a + b/a - b/'

# --- invalid-control: mutation breaks syntax -> build red (not an assertion) ---
maybe_node "invalid-control: mutation -> SyntaxError build red" "$D" 4 \
  --verify 'node --test add.test.js' --target impl.js --mutate 's/return a + b;/return a + b);/'

# --- discriminating via --auto: auto picks a feature-disabling edit ---
A="$WS/auto"; mkdir -p "$A"
cat > "$A/impl.js" <<'JS'
function flag() { return true; }
module.exports = { flag };
JS
cat > "$A/flag.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { flag } = require('./impl.js');
test('flag', () => { assert.strictEqual(flag(), true); });
JS
maybe_node "auto: chosen edit disables feature -> assertion red" "$A" 0 \
  --verify 'node --test flag.test.js' --target impl.js --auto

# --- Fix 3: --root narrows the copied subtree; the control still discriminates.
#     wd carries a sibling file OUTSIDE the root that the target never needs. ---
R="$WS/rooted"; mkdir -p "$R/sub"
cat > "$R/sub/impl.js" <<'JS'
function add(a, b) { return a + b; }
module.exports = { add };
JS
cat > "$R/sub/add.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { add } = require('./impl.js');
test('add', () => { assert.strictEqual(add(2, 3), 5); });
JS
printf 'heavy sibling the target does not need\n' > "$R/ignore-me.txt"
maybe_node "root: --root narrows copy to subdir, control discriminates" "$R" 0 \
  --root sub --verify 'node --test add.test.js' --target impl.js --mutate 's/a + b/a - b/'

# ===================== regression: classifier precedence (Fix 1 + Fix 2) =====================

# --- Fix 1: an ASSERTION whose failure message merely CONTAINS "SyntaxError"
#     must classify as assertion (exit 0), NOT be swallowed as a build red (exit 4). ---
F1="$WS/assert_mentions_build"; mkdir -p "$F1"
cat > "$F1/impl.js" <<'JS'
function errorLabel() { return 'SyntaxError'; }
module.exports = { errorLabel };
JS
cat > "$F1/label.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { errorLabel } = require('./impl.js');
test('errorLabel is SyntaxError', () => {
  assert.strictEqual(errorLabel(), 'SyntaxError');
});
JS
maybe_node "Fix1: assertion message mentions SyntaxError -> exit 0 (not 4)" "$F1" 0 \
  --verify 'node --test label.test.js' --target impl.js --mutate 's/SyntaxError/OTHERWORD/'

# --- Fix 2: a discriminating red whose runner emits TAP `not ok` (outside the
#     build/collection allowlist) is a VALID control (exit 0), not parked (exit 4). ---
F2="$WS/tap_red"; mkdir -p "$F2"
cat > "$F2/impl.sh" <<'SH'
answer() { echo 42; }
SH
case_run "Fix2: TAP not-ok discriminating red -> exit 0 (not 4)" "$F2" 0 \
  --verify 'source ./impl.sh; if [ "$(answer)" = 42 ]; then echo "ok 1 - answer"; else echo "not ok 1 - answer $(answer)"; exit 1; fi' \
  --target impl.sh --mutate 's/echo 42/echo 7/'

# --- Fix 2: a plain `exit 1` with a diff and no recognized marker (-> unknown)
#     is still a valid discriminating red (exit 0), not parked (exit 4). ---
F3="$WS/plain_red"; mkdir -p "$F3"
cat > "$F3/impl.sh" <<'SH'
greet() { echo hello; }
SH
case_run "Fix2: plain exit-1 diff (unknown) discriminating red -> exit 0 (not 4)" "$F3" 0 \
  --verify 'source ./impl.sh; got=$(greet); [ "$got" = hello ] || { printf "want hello got %s\n" "$got"; exit 1; }' \
  --target impl.sh --mutate 's/echo hello/echo goodbye/'
# --- Pass, but disclose (F10, answered 2026-12-06). Until 0.66.0 an unknown red passed like an assertion and said
#     nothing, by design (Fix 2 above, and the header's Misses line). It still passes; its record is marked
#     "signature":"unknown" and the script says the report must name nc-<card>, which candor's gate requires. ---
F3R="$WS/plain_red_rec"
set +e
f3out=$( cd "$F3" && "$NC" --verify 'source ./impl.sh; got=$(greet); [ "$got" = hello ] || { printf "want hello got %s\n" "$got"; exit 1; }' \
  --target impl.sh --mutate 's/echo hello/echo goodbye/' --record-dir "$F3R" --card 07 2>&1 ); f3rc=$?
set -e
if [ "$f3rc" = 0 ] && [ "$(jq -r '.signature // empty' "$F3R/nc-pass-07.json" 2>/dev/null)" = unknown ] &&
   printf '%s' "$f3out" | grep -qF 'nc-07'; then
  printf 'PASS: an unknown red passes, its record says "signature":"unknown", and the script names nc-07 for the report\n'; pass=$((pass+1))
else
  printf 'FAIL: an unknown red passes, its record says "signature":"unknown", and the script names nc-07 for the report (rc=%s record=%s)\n' \
    "$f3rc" "$(cat "$F3R/nc-pass-07.json" 2>/dev/null)"; fail=$((fail+1))
fi
F2R="$WS/tap_red_rec"
( cd "$F2" && "$NC" --verify 'source ./impl.sh; if [ "$(answer)" = 42 ]; then echo "ok 1 - answer"; else echo "not ok 1 - answer $(answer)"; exit 1; fi' \
  --target impl.sh --mutate 's/echo 42/echo 7/' --record-dir "$F2R" --card 08 >/dev/null 2>&1 ) || true
if [ "$(jq -r '.signature // empty' "$F2R/nc-pass-08.json" 2>/dev/null)" = assertion ]; then
  printf 'PASS: a recognised red records "signature":"assertion", which owes no disclosure\n'; pass=$((pass+1))
else
  printf 'FAIL: a recognised red records "signature":"assertion" (record=%s)\n' "$(cat "$F2R/nc-pass-08.json" 2>/dev/null)"; fail=$((fail+1))
fi
F4="$WS/odd_chars"; mkdir -p "$F4"; printf 'greet() { echo hello; }\n' > "$F4/q\"t.sh"
F4R="$WS/odd_chars_rec"; v4=$'source ./q*t.sh;\tgot=$(greet)\n[ "$got" = hello ] || exit 1'
( cd "$F4" && "$NC" --verify "$v4" --target 'q"t.sh' --mutate 's/echo hello/echo bye/' --record-dir "$F4R" --card 09 >/dev/null 2>&1 ) || true
if jq -e --arg v "$v4" '.card == "09" and .target == "q\"t.sh" and .verify == $v and .signature == "unknown"' "$F4R/nc-pass-09.json" >/dev/null 2>&1; then
  printf 'PASS: an nc-pass record is valid JSON with a newline and tab in Verify and a quote in the target\n'; pass=$((pass+1))
else
  printf 'FAIL: an nc-pass record is valid JSON with a newline and tab in Verify and a quote in the target (record=%s)\n' \
    "$(cat "$F4R/nc-pass-09.json" 2>/dev/null)"; fail=$((fail+1))
fi
mkdir -p "$WS/nojq"; printf '#!/bin/sh\nexit 127\n' > "$WS/nojq/jq"; chmod +x "$WS/nojq/jq"
( cd "$F4" && PATH="$WS/nojq:$PATH" "$NC" --verify "$v4" --target 'q"t.sh' --mutate 's/echo hello/echo bye/' --record-dir "$F4R" --card 11 >/dev/null 2>&1 ) || true
if jq -e '.target == "q\"t.sh" and .verify == "source ./q*t.sh;got=$(greet)[ \"$got\" = hello ] || exit 1" and .signature == "unknown"' "$F4R/nc-pass-11.json" >/dev/null 2>&1; then
  printf 'PASS: without jq the nc-pass record is still valid JSON, its control characters dropped\n'; pass=$((pass+1))
else
  printf 'FAIL: without jq the nc-pass record is still valid JSON, its control characters dropped (record=%s)\n' "$(cat "$F4R/nc-pass-11.json" 2>/dev/null)"; fail=$((fail+1))
fi
r4=$'manual check:\tscreenshot\nreviewed by "ops"'
( cd "$F4" && "$NC" --skip "$r4" --record-dir "$F4R" --card 10 >/dev/null 2>&1 ) || true  # reason: the flag under test
if jq -e --arg r "$r4" '.card == "10" and .skipped == true and .reason == $r' "$F4R/nc-skip-10.json" >/dev/null 2>&1; then
  printf 'PASS: an nc-skip record is valid JSON with a newline, tab and quote in the reason\n'; pass=$((pass+1))
else
  printf 'FAIL: an nc-skip record is valid JSON with a newline, tab and quote in the reason (record=%s)\n' \
    "$(cat "$F4R/nc-skip-10.json" 2>/dev/null)"; fail=$((fail+1))
fi

# ===================== halt / usage guards =====================

# --- no-op mutation is not a control -> exit 5 ---
maybe_node "no-op mutation (sed matches nothing) -> halt 5" "$D" 5 \
  --verify 'node --test add.test.js' --target impl.js --mutate 's/__ABSENT_TOKEN__/x/'

# --- baseline that is not green on the unmutated copy -> exit 5 ---
B="$WS/badbase"; mkdir -p "$B"
cat > "$B/impl.js" <<'JS'
function add(a, b) { return a + b; }
module.exports = { add };
JS
cat > "$B/bad.test.js" <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { add } = require('./impl.js');
test('bad', () => { assert.strictEqual(add(1, 1), 999); }); // fails even unmutated
JS
maybe_node "baseline not green on unmutated copy -> halt 5" "$B" 5 \
  --verify 'node --test bad.test.js' --target impl.js --mutate 's/a + b/a - b/'

# --- usage: required flag missing -> exit 3 ---
before=$(git_snap)
set +e; ( "$NC" --verify 'true' ) >/dev/null 2>&1; rc=$?; set -e
after=$(git_snap)
if [ "$rc" = 3 ] && [ "$before" = "$after" ]; then
  printf 'PASS: usage: missing --target -> rc=3 (tree-untouched)\n'; pass=$((pass+1))
else
  printf 'FAIL: usage missing --target (rc=%s want=3)\n' "$rc"; fail=$((fail+1))
fi

# ===================== pytest fixtures (if available) =====================
if command -v pytest >/dev/null 2>&1; then
  P="$WS/py"; mkdir -p "$P"
  cat > "$P/impl.py" <<'PY'
def add(a, b):
    return a + b
PY
  cat > "$P/test_add.py" <<'PY'
from impl import add
def test_add():
    assert add(1, 1) == 2
PY
  case_run "pytest discriminating: assertion red" "$P" 0 \
    --verify 'pytest -q test_add.py' --target impl.py --mutate 's/a + b/a - b/'
  case_run "pytest invalid-control: mutation -> collection error" "$P" 4 \
    --verify 'pytest -q test_add.py' --target impl.py --mutate 's/def add(a, b):/def add(a, b)/'
else
  printf 'SKIP: pytest unavailable - pytest collection classification covered by stub cases\n'
fi

# ===================== classifier signature stubs (deterministic) =====================
# Exercises the {assertion|build|collection} classifier across node/pytest/jest/go
# using canned stderr signatures, so the classifier is proven even where a runtime
# is absent.

case_classify "node assertion" assertion \
'✖ add
  AssertionError [ERR_ASSERTION]: Expected values to be strictly equal:
  -1 !== 5
    code: '"'"'ERR_ASSERTION'"'"','

case_classify "node syntax" build \
'add.test.js:1
foo(() => { ; ) }
        ^
SyntaxError: Unexpected token '"'"')'"'"''

case_classify "node missing-module" collection \
"Error: Cannot find module './impl.js'
  code: 'MODULE_NOT_FOUND',"

case_classify "pytest assertion" assertion \
'>       assert add(1,1) == 2
E       assert 0 == 2
test_a.py:3: AssertionError
FAILED test_a.py::test_add - assert 0 == 2'

case_classify "pytest collection" collection \
'==================================== ERRORS ====================================
__________________________ ERROR collecting test_a.py __________________________
E   SyntaxError: expected '"'"':'"'"'
!!!!!!!!! Interrupted: 1 error during collection !!!!!!!!!'

case_classify "pytest import" collection \
"ImportError while importing test module 'test_a.py'.
ModuleNotFoundError: No module named 'impl'"

case_classify "go build-failed" build \
'# example/pkg
./impl.go:5:10: undefined: helper
FAIL	example/pkg [build failed]'

case_classify "go test-fail" assertion \
'--- FAIL: TestAdd (0.00s)
    impl_test.go:10: add(2,3)=4, want 5
FAIL
exit status 1'

case_classify "jest assertion" assertion \
'  ● adds
    expect(received).toBe(expected)
    Expected: 5
    Received: -1'

# --- Fix 1: an assertion whose message merely CONTAINS "SyntaxError" must
#     classify as assertion, not build (the build substring must not win). ---
case_classify "assertion message mentions SyntaxError -> assertion" assertion \
'✖ errorLabel is SyntaxError
  AssertionError [ERR_ASSERTION]: Expected values to be strictly equal:
  '"'"'OTHERWORD'"'"' !== '"'"'SyntaxError'"'"''

# --- TAP `not ok` with no build/collection signature is an assertion (tier 4). ---
case_classify "TAP not-ok -> assertion" assertion \
'TAP version 13
1..1
not ok 1 - answer should be 42
  ---
  operator: equal'

# --- Reporter independence: the SAME node build failure prints ✖ under the spec
#     reporter and `not ok` under TAP (the non-TTY default on older Node). Both
#     must classify as build, or CI's node version decides the verdict. This is
#     the regression behind "invalid-control ... (rc=0 want=4)" on TAP runners. ---
case_classify "node syntax under TAP reporter -> build" build \
'TAP version 13
# Subtest: add.test.js
not ok 1 - add.test.js
  ---
  error: '"'"'test failed'"'"'
  stack: |-
    SyntaxError: Unexpected token '"'"')'"'"'
  ...'

# --- Fix 1: a bare per-test fail glyph, no build/collection signature -> assertion. ---
case_classify "bare fail glyph -> assertion" assertion \
'✗ widget renders the header
    rendered output differs from the golden file'

# --- Output past the pipe buffer: a signature early in a blob over 64 KiB is still read, so a build red never falls
#     to unknown, which counts as discriminating. ---
big_tail=$(seq 1 40000)
case_classify "a build error ahead of 200 KB of output -> build" build "SyntaxError: Unexpected end of input
$big_tail"
case_classify "an assertion ahead of 200 KB of output -> assertion" assertion "AssertionError: expected 5, got 4
$big_tail"
# --- No temp file can be written (a file-size limit of 0 fails every file write): every tier still reads a blob past the pipe
#     buffer, which bash would write to a temp file as a here-string. Where that write does not fail, the case cannot tell. ---
case_classify_notmp() { # <desc> <want> <blob>
  local got
  if ( ulimit -f 0; trap '' XFSZ; grep -q . <<<"$3" ) 2>/dev/null; then
    printf 'SKIP: classify, no temp file can be written: %s (a here-string under a file-size limit of 0 still reads here)\n' "$1"; return 0
  fi
  got=$( (ulimit -f 0; trap '' XFSZ; printf '%s' "$3" | "$NC" --classify-stdin) 2>/dev/null ) || true
  if [ "$got" = "$2" ]; then
    printf 'PASS: classify, no temp file can be written: %s -> %s\n' "$1" "$got"; pass=$((pass+1))
  else
    printf 'FAIL: classify, no temp file can be written: %s -> got=%s want=%s\n' "$1" "$got" "$2"; fail=$((fail+1))
  fi
}
case_classify_notmp "an assertion ahead of 200 KB" assertion "AssertionError: expected 5, got 4
$big_tail"
case_classify_notmp "a missing module ahead of 200 KB" collection "ModuleNotFoundError: No module named 'impl'
$big_tail"
case_classify_notmp "a build error ahead of 200 KB" build "SyntaxError: Unexpected end of input
$big_tail"
case_classify_notmp "a bare fail glyph ahead of 200 KB" assertion "✗ widget renders the header
$big_tail"
BR="$WS/big_build_red"; mkdir -p "$BR"
printf 'ok=1\n' > "$BR/impl.sh"
case_run "a mutated run printing a build error, then 200 KB -> invalid-control 4 (not discriminating)" "$BR" 4 \
  --verify '. ./impl.sh; [ "$ok" = 1 ] && exit 0; echo "SyntaxError: Unexpected end of input"; seq 1 40000; exit 1' \
  --target impl.sh --mutate 's/ok=1/ok=0/'

# ===================== --skip: counted as a control, and filed as a reduction =====================
# 0.65.0: an nc-skip record counted as a control with no note and no report line, so a run could
# drop the control on every card and say nothing. The skip now also files coverage-nc-<card> beside
# the record dir, in the reductions/ candor's gate makes the closing report name.
# (The "# reason:" tails below satisfy testing's protect-tests hook: `--skip "…"` is the flag under test.)
skip_case() { # <desc> <want-rc> <check-fn> -- <negative-control args...>
  local desc="$1" exp="$2" chk="$3"; shift 4
  local before after
  before=$(git_snap)
  set +e; SKIP_OUT=$( cd "$S" && "$NC" "$@" 2>&1 ); SKIP_RC=$?; set -e
  after=$(git_snap)
  if [ "$SKIP_RC" = "$exp" ] && [ "$before" = "$after" ] && "$chk"; then
    printf 'PASS: %s (rc=%s, tree-untouched)\n' "$desc" "$SKIP_RC"; pass=$((pass+1))
  else
    printf 'FAIL: %s (rc=%s want=%s)\n' "$desc" "$SKIP_RC" "$exp"
    printf '%s\n' "$SKIP_OUT" | tail -8 | sed 's/^/  | /'
    ( cd "$S" && find . -type f | sort | sed 's/^/  ls /' )
    fail=$((fail+1))
  fi
}
S="$WS/skip"; mkdir -p "$S"

chk_relative() {
  local red="$S/state/reductions/coverage-nc-07.json"
  [ -f "$S/state/nc/nc-skip-07.json" ] && [ -f "$red" ] &&
    grep -q '"kind":"coverage"' "$red" && grep -q '"id":"nc-07"' "$red" &&
    grep -q '"reason":"visual-only card"' "$red" &&
    printf '%s' "$SKIP_OUT" | grep -q 'NEGATIVE CONTROL SKIPPED for card 07; name nc-07' &&
    printf '%s' "$SKIP_OUT" | grep -q 'skip-recorded'
}
skip_case "--skip writes nc-skip AND the coverage-nc-<card> reduction beside the record dir" 0 chk_relative -- --skip "visual-only card" --record-dir state/nc --card 07  # reason: the flag under test

chk_absolute() { [ -f "$S/abs/nc/nc-skip-08.json" ] && [ -f "$S/abs/reductions/coverage-nc-08.json" ]; }
skip_case "--skip with an absolute record dir and a trailing slash files the reduction beside it" 0 chk_absolute -- --skip "no single impl file" --record-dir "$S/abs/nc/" --card 08  # reason: the flag under test

chk_empty() { [ ! -e "$S/empty" ]; }
skip_case "--skip with an empty reason is refused, nothing written" 3 chk_empty -- --skip "" --record-dir empty/nc --card 09  # reason: the flag under test

mkdir -p "$S/blocked"; printf 'not a dir\n' > "$S/blocked/reductions"
chk_blocked() { [ ! -e "$S/blocked/nc/nc-skip-10.json" ]; }
skip_case "--skip whose reduction cannot be written halts, and writes no nc-skip record" 5 chk_blocked -- --skip "visual-only card" --record-dir blocked/nc --card 10  # reason: the flag under test

printf -- '---- %s passed, %s failed ----\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
