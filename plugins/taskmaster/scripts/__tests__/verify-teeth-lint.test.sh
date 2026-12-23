#!/usr/bin/env bash
# Tests for verify-teeth-lint.sh — the B3(a) author-time denylist lint.
# Each case captures the exit code explicitly and prints PASS/FAIL. The script
# exits 0 only if every case passes.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
lint="$here/../verify-teeth-lint.sh"

[ -x "$lint" ] || { printf 'FAIL: lint not executable at %s\n' "$lint"; exit 1; }

pass=0
fail=0

# run_case <desc> <expected_rc> <expected_stderr_substr> -- <lint args...>
# Empty expected_stderr_substr means "do not check output".
run_case() {
  desc="$1"; exp_rc="$2"; exp_sub="$3"; shift 3
  set +e
  out=$("$lint" "$@" 2>&1)
  rc=$?
  set -e
  ok=1
  [ "$rc" = "$exp_rc" ] || ok=0
  if [ -n "$exp_sub" ]; then
    grep -q -- "$exp_sub" <<< "$out" || ok=0
  fi
  if [ "$ok" = 1 ]; then
    printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"
    pass=$((pass + 1))
  else
    printf 'FAIL: %s (rc=%s want=%s; out=<%s> want-substr=<%s>)\n' \
      "$desc" "$rc" "$exp_rc" "$out" "$exp_sub"
    fail=$((fail + 1))
  fi
}

# --- Required minimum cases (from the card) ---
run_case "existence-only: test -f"        2 "existence-only"  --line 'test -f out.js'
run_case "bare-suite-pass: npm test"      2 "bare-suite-pass" --line 'npm test'
run_case "require-only: node -e require"  2 "require-only"    --line 'node -e "require(\"./x\")"'
run_case "strong: jest -t + asserts"      0 ""                --line 'jest -t "rejects bad host" asserts throw'

run_case "words a grep loop looks for run nothing" 0 "" --line 'for w in "npm run dev" "npm test" "npm run test:e2e"; do grep -qF "$w" README.md || { echo "FAIL missing: $w"; exit 1; }; done; echo "PASS README"'
run_case "a grep loop with -e and braces around the word" 0 "" --line 'for w in "npm test"; do ! grep -qF -e "${w}" README.md || exit 1; done'
run_case "a loop that runs its words is a bare suite" 2 "bare-suite-pass" --line 'for w in "npm test"; do sh -c "$w"; done'
run_case "a grep loop beside a bare suite"        2 "bare-suite-pass" --line 'for w in "a b"; do grep -q "$w" README.md || exit 1; done; npm test'

# --- Additional coverage for every weak form and a strong runner line ---
run_case "strong: pytest -k + asserts"    0 ""                --line 'pytest -k reject_malicious_host asserts 422'
run_case "always-true: || true"           2 "always-true"     --line 'curl -s localhost:3000/health || true'
# --- Fix 3: always-true tails that evaded the old '([[:space:]]|$)' boundary ---
run_case "always-true: || true; (semicolon)" 2 "always-true"  --line 'npm test || true;'
run_case "always-true: cmd || true) (paren)" 2 "always-true"  --line 'cmd || true)'
run_case "always-true: (cmd || true) full"   2 "always-true"  --line '(cmd || true)'
run_case "always-true: || : (no-op builtin)" 2 "always-true"  --line 'cmd || :'
run_case "always-true: bash -c quoted || true" 2 "always-true" --line 'bash -c "npm test || true"'
run_case "strong: colon in url not always-true" 0 ""          --line 'curl -s http://localhost:3000/api | grep -q ready'
run_case "compile-only: tsc --noEmit"     2 "compile-only"    --line 'tsc --noEmit'
run_case "import-only: python -c import"   2 "import-only"     --line 'python -c "import app"'
run_case "existence-only: ls whole check" 2 "existence-only"  --line 'ls dist/'
# --- Fix 1: existence-only via `test -d` and the `[ -f ]` bracket form ---
run_case "existence-only: test -d dir"    2 "existence-only"  --line 'test -d dist'
run_case "existence-only: [ -f ] bracket" 2 "existence-only"  --line '[ -f out.js ]'
run_case "existence-only: [ -d ] bracket" 2 "existence-only"  --line '[ -d dist ]'
run_case "strong: [ -f ] && grep guarded" 0 ""                --line '[ -f out.js ] && grep -q ready out.js'
# --- Fix 2: `.toString`/ordinary methods must NOT count as an assertion, so a bare
#     require(...).toString() is still require-only; real jest matchers still count. ---
run_case "require-only: require().toString()" 2 "require-only" --line 'node -e "require(\"./x\").toString()"'
run_case "strong: require().toBeTruthy() matcher" 0 ""        --line 'node -e "require(\"./x\").val.toBeTruthy()"'
run_case "usage: no args"                 3 "usage"

# --- PHP runners: bare forms blocked, --filter named forms pass ---
run_case "weak: php artisan test bare"    2 "bare-suite-pass"    --line 'php artisan test'
run_case "weak: pest bare"                2 "bare-suite-pass"    --line 'pest'
run_case "weak: phpunit bare"             2 "bare-suite-pass"    --line 'phpunit'
run_case "weak: composer test bare"       2 "bare-suite-pass"    --line 'composer test'
run_case "strong: pest --filter="         0 ""                   --line 'pest --filter=RefundTest'
run_case "strong: phpunit --filter space" 0 ""                   --line 'phpunit --filter OrderTest'

# --- JVM / .NET / C++ runners: blind until 2026-09-22, when the alternation demanded a
#     literal `mvn test` / `gradle test` and every wrapper form passed as if it named a
#     test. Bare forms blocked; --tests / -Dtest= / --filter named forms pass. ---
run_case "weak: ./gradlew test bare"      2 "bare-suite-pass"    --line './gradlew test'
run_case "weak: mvn -q test bare"         2 "bare-suite-pass"    --line 'mvn -q test'
run_case "weak: dotnet test bare"         2 "bare-suite-pass"    --line 'dotnet test'
run_case "weak: ./mvnw test bare"         2 "bare-suite-pass"    --line './mvnw test'
run_case "weak: sbt test bare"            2 "bare-suite-pass"    --line 'sbt test'
run_case "weak: bazel test bare"          2 "bare-suite-pass"    --line 'bazel test //...'
run_case "weak: ctest bare"               2 "bare-suite-pass"    --line 'ctest'
run_case "strong: gradlew --tests"        0 ""                   --line './gradlew test --tests com.acme.OrderServiceTest'
run_case "strong: mvn -Dtest="            0 ""                   --line 'mvn test -Dtest=OrderServiceTest'
run_case "strong: dotnet test --filter"   0 ""                   --line 'dotnet test --filter FullyQualifiedName~OrderTests'

# --- migration-run-only: the command ran proves the DDL parsed, not the schema ---
run_case "weak: artisan migrate only"     2 "migration-run-only" --line 'php artisan migrate — exits 0'
run_case "weak: alembic upgrade only"     2 "migration-run-only" --line 'alembic upgrade head'
run_case "weak: rails db:migrate only"    2 "migration-run-only" --line 'rails db:migrate runs cleanly'
run_case "strong: migrate + assertion"    0 ""                   --line 'php artisan migrate then assert orders.refund_id is NOT NULL'

# --- WP4 holes (review 2026-12-06, TM I2 N1-N5 + taskmaster-1): each weak row failed open before; each twin keeps its legitimate form passing ---
run_case "F24: docker exec -T (capital) is not -t"      2 "bare-suite-pass" --line 'docker compose exec -T app php artisan test'
run_case "F24 twin: docker exec ... --filter named"     0 ""                --line 'docker compose exec -T app php artisan test --filter RefundTest'
run_case "F24 twin: jest -t lower-case still names"     0 ""                --line 'npx jest -t "rejects bad host"'
run_case "F25: || exit 0 neuters the status"            2 "always-true"     --line 'pytest -k invoice || exit 0'
run_case "F25: ; exit 0 neuters the status"             2 "always-true"     --line 'pytest -k invoice; exit 0'
run_case "F25: || echo neuters the status"              2 "always-true"     --line 'pytest -k invoice || echo skipped'
run_case "F25: || return 0"                             2 "always-true"     --line 'pytest -k invoice || return 0'
run_case "F25 twin: || exit 1 keeps the status"         0 ""                --line 'pytest -k invoice || exit 1'
run_case "F26: bun test bare"                           2 "bare-suite-pass" --line 'bun test'
run_case "F26: deno test bare"                          2 "bare-suite-pass" --line 'deno test'
run_case "F26: rake test bare"                          2 "bare-suite-pass" --line 'rake test'
run_case "F26: mix test bare"                           2 "bare-suite-pass" --line 'mix test'
run_case "F26: playwright test bare"                    2 "bare-suite-pass" --line 'npx playwright test'
run_case "F26 twin: bun test named file"                0 ""                --line 'bun test src/refund.test.ts'
run_case "F27: go test path containing 'observ'"        2 "bare-suite-pass" --line 'go test ./internal/observability/...'
run_case "F27: go test path 'billing' (control)"        2 "bare-suite-pass" --line 'go test ./internal/billing/...'
run_case "F27 twin: go test path + asserts clause"      0 ""                --line 'go test ./internal/observability/... asserts the span is closed'
run_case "F27 twin: observable clause still counts"     0 ""                --line 'go test ./... observing the refund row'
run_case "F28: process.exit(0) is not an assertion"     2 "require-only"    --line 'node -e "require(\"./lib\"); process.exit(0)"'
run_case "F28 twin: process.exit(1) guard counts"       0 ""                --line 'node -e "require(\"./lib\").x || process.exit(1)"'
run_case "F29: existence && compile-only"               2 "existence-only"  --line 'test -f dist/a.js && tsc --noEmit'
run_case "F29: cd && compile-only"                      2 "compile-only"    --line 'cd app && tsc --noEmit'
run_case "F29 twin: compile && named test passes"       0 ""                --line 'tsc --noEmit && vitest run a.test.ts -t "refund"'
run_case "F29 twin: existence && grep still guarded"    0 ""                --line 'test -f dist/a.js && grep -q ready dist/a.js'

# --- #330 review (2026-12-06): only a segment joined by && guards; a pipe guards only into grep/wc; a || fallback never guards ---
run_case "R1: tsc --noEmit | tee is compile-only"        2 "compile-only"    --line 'tsc --noEmit | tee build.log'
run_case "R1: go build 2>&1 | tee is compile-only"       2 "compile-only"    --line 'go build ./... 2>&1 | tee build.log'
run_case "R1: test -f || npm run build is existence-only" 2 "existence-only" --line 'test -f dist/a.js || npm run build'
run_case "R1: ls | head is existence-only"               2 "existence-only"  --line 'ls dist | head'
run_case "R1: wc always exits 0, so | wc guards nothing"  2 "existence-only"  --line 'ls dist | wc -l'
run_case "R1: tsc --noEmit | wc -l is compile-only"      2 "compile-only"    --line 'tsc --noEmit | wc -l'
run_case "R1: || (echo; exit 1) fallback never guards"   2 "existence-only"  --line 'test -f dist/a.js || (echo "missing"; exit 1)'
run_case "R1: tsc || (echo; exit 1) is compile-only"     2 "compile-only"    --line 'tsc --noEmit || (echo "type errors"; exit 1)'
run_case "R1: a pipe into grep guards nothing (ls | grep -q)"  2 "existence-only"  --line 'ls dist | grep -q main.js'
run_case "R1: tsc --noEmit | grep -c is compile-only"    2 "compile-only"    --line 'tsc --noEmit | grep -c error'
run_case "R1: the left side of a pipe into tee guards nothing" 2 "compile-only" --line 'tsc --noEmit && node check.js | tee b.log'
run_case "R1: || { echo; exit 1; } fallback never guards" 2 "existence-only"  --line 'test -f dist/a.js || { echo "missing"; exit 1; }'
run_case "R1: tsc || { echo; exit 1; } is compile-only"  2 "compile-only"    --line 'tsc --noEmit || { echo x; exit 1; }'
run_case "R1: || (echo; false) fallback never guards"    2 "existence-only"  --line 'test -f a || (echo m; false)'
run_case "R1 twin: ls && node check.js still guarded"    0 ""                --line 'ls dist && node check.js'
run_case "R1 twin: compile ; node check.js still guarded" 0 ""               --line 'tsc --noEmit; node check.js'
# runners added to runner_re needed a selector of their own, or a scoped line failed with a message to name a file that was named
run_case "R2: cypress --spec names a spec"               0 ""                --line 'cypress run --spec cypress/e2e/refund.cy.ts'
run_case "R2: phpspec RefundSpec.php names a spec"       0 ""                --line 'phpspec run spec/RefundSpec.php'
run_case "R2: behat .feature names a feature"            0 ""                --line 'behat features/refund.feature'
run_case "R2: codecept RefundCest names a Cest"          0 ""                --line 'codecept run unit RefundCest'
run_case "R2: make test-refund names a target"           0 ""                --line 'make test-refund'
run_case "R2: nox -s refund names a session"             0 ""                --line 'nox -s refund'
run_case "R2: dart test --name names a test"             0 ""                --line 'dart test --name refund'
run_case "R2 twin: cypress run bare still blocked"       2 "bare-suite-pass" --line 'cypress run'
run_case "R2 twin: make test bare still blocked"         2 "bare-suite-pass" --line 'make test'
run_case "R2 twin: nox bare still blocked"               2 "bare-suite-pass" --line 'nox'
run_case "R2 twin: pytest -s (no capture) is no selector" 2 "bare-suite-pass" --line 'pytest -s'
run_case "R3: rspec -e with a capitalised example name"  0 ""                --line 'rspec -e "Refund rounds half up"'
run_case "R3 twin: rspec -E is not a selector"           2 "bare-suite-pass" --line 'rspec -E Refund'
run_case "R4: process.exit(call ? 0 : 1) asserts"        0 ""                --line 'node -e "process.exit(require(\"./check\").ok() ? 0 : 1)"'
run_case "R4: process.exit(code) asserts"                0 ""                --line 'node -e "const r = require(\"./x\"); process.exit(r.code)"'
run_case "R4 twin: process.exit() is no assertion"       2 "require-only"    --line 'node -e "require(\"./lib\"); process.exit()"'

# review round 1 (same PR): selectors must not let a bare suite through
run_case "R2: codecept run bare is blocked"              2 "bare-suite-pass" --line 'codecept run'
run_case "R2: vendor/bin/codecept run acceptance blocked" 2 "bare-suite-pass" --line 'php vendor/bin/codecept run acceptance'
run_case "R2: make test-unit is a suite, not a test"     2 "bare-suite-pass" --line 'make test-unit'
run_case "R2: make test-all is a suite, not a test"      2 "bare-suite-pass" --line 'make test-all'
run_case "R2: nox -s tests is a suite, not a test"       2 "bare-suite-pass" --line 'nox -s tests'
run_case "R2: make test-coverage is a suite"             2 "bare-suite-pass" --line 'make test-coverage'
run_case "R2: make test-race is a suite"                 2 "bare-suite-pass" --line 'make test-race'
run_case "R2: make test-unit-fast is a suite"            2 "bare-suite-pass" --line 'make test-unit-fast'
run_case "R2: nox -s tests-3.12 is a suite on a version" 2 "bare-suite-pass" --line 'nox -s tests-3.12'
run_case "R2: nox -s unit_tests is a suite"              2 "bare-suite-pass" --line 'nox -s unit_tests'
run_case "R2: docker run --name is a container name"     2 "bare-suite-pass" --line 'docker run --name ci app npm test'
run_case "R3: a quoted -e \"APP_ENV=testing\" is an env flag" 2 "bare-suite-pass" --line 'docker compose exec -e "APP_ENV=testing" app php artisan test'
run_case "R3: a quoted -e 'RAILS_ENV=test' is an env flag" 2 "bare-suite-pass" --line "docker run --rm -e 'RAILS_ENV=test' web rspec"
run_case "R3: grep -e after a pipe is not a selector"    2 "bare-suite-pass" --line 'npm test 2>&1 | grep -e "Tests:"'
run_case "R3: docker run -e CI=true is an env flag"      2 "bare-suite-pass" --line 'docker compose run -e CI=true app npm test'
run_case "R3: docker run -e RAILS_ENV=test is an env flag" 2 "bare-suite-pass" --line 'docker run --rm -e RAILS_ENV=test web rspec'

# #335 round-2 review (2026-12-07): R7, R8 and R10 exited the wrong way at ae9ca4e2; R9 needs the group tracking; the twins pin the boundary
run_case "R7: a real command piped into grep guards a compile step" 0 "" --line 'tsc --noEmit && curl -s localhost:3000/health | grep -q ok'
run_case "R7: a real command piped into grep guards an existence check" 0 "" --line 'ls dist && node check.js | grep -q ok'
run_case "R7 twin: a pipeline inside a || fallback still guards nothing" 2 "existence-only" --line 'test -f dist/a.js || node check.js | grep -q ok'
run_case "R7 twin: a setup word piped into grep guards nothing" 2 "compile-only" --line 'tsc --noEmit && echo ok | grep -q ok'
run_case "R8: a selector after a later && is read past a pipe" 0 "" --line 'npm ci | tail -1 && pytest -k refund'
run_case "R8: a pipe inside a quoted example name is no pipe" 0 "" --line 'rspec -e "refund|credit"'
run_case "R8: a selector after a later ; is read past a pipe" 0 "" --line 'npm ci | tail -1; pytest -k refund'
run_case "R9: a || group holding a real command is still a fallback" 2 "existence-only" --line 'test -f dist/a.js || { npm run build && node check.js; }'
run_case "R9 twin: a command after the group closes guards" 0 "" --line 'test -f dist/a.js || { echo missing; exit 1; }; node check.js'
run_case "R10: nox -s mypy is a type-check session, not a test" 2 "bare-suite-pass" --line 'nox -s mypy'
run_case "R10: nox -s typecheck is no test" 2 "bare-suite-pass" --line 'nox -s typecheck'
run_case "R10: make test-api is a suite, not a test" 2 "bare-suite-pass" --line 'make test-api'
run_case "R10 twin: make test-api-refund still names a test" 0 "" --line 'make test-api-refund'

# #338 round-2 review (2026-12-07): R11-R13 exited the wrong way at d2a47076; the twins pin the boundary
run_case "R11: grep -e after a pipe's && is grep's flag, not a selector" 2 "bare-suite-pass" --line 'npm test 2>&1 | tee out.log && grep -e "Tests:" out.log'
run_case "R11: sort -k after a pipe's && is no selector" 2 "bare-suite-pass" --line 'pytest | tee log && sort -k 2 log'
run_case "R11 twin: a selector in the runner's own segment still names" 0 "" --line 'cd app && npm test -- -t refund'
run_case "R12: grep -v cannot fail, so it guards nothing" 2 "compile-only" --line 'tsc --noEmit && npm run e2e 2>&1 | grep -v "npm WARN"'
run_case "R12: a -v inside a flag cluster guards nothing" 2 "existence-only" --line 'ls dist && node check.js | grep -qv x'
run_case "R12: grep -q . matches any output" 2 "compile-only" --line 'tsc --noEmit && node check.js 2>&1 | grep -q .'
run_case "R12: a quoted match-anything pattern" 2 "existence-only" --line 'ls dist && node check.js | grep -q "."'
run_case "R12: a negated pipeline into grep guards nothing" 2 "compile-only" --line 'tsc --noEmit && ! curl -s localhost:3000/health | grep -q error'
run_case "R12 twin: grep -c still guards (it exits 1 on no match)" 0 "" --line 'tsc --noEmit && node check.js | grep -c ok'
run_case "R13: an echo feeding a real command into grep guards" 0 "" --line 'tsc --noEmit && echo "{\"amount\":5}" | node check.js | grep -q ok'

# --- --card extraction: weak and strong Verify lines from a markdown card ---
tmp_weak=$(mktemp)
tmp_strong=$(mktemp)
trap 'rm -f "$tmp_weak" "$tmp_strong"' EXIT
printf '# Card 07\n\n- **Goal:** ship it\n- **Verify:** `npm test`\n' > "$tmp_weak"
printf -- '- **Verify:** `pytest -k reject_bad_host asserts 422`\n' > "$tmp_strong"
run_case "card: extracts weak Verify line"   2 "bare-suite-pass" --card "$tmp_weak"
run_case "card: extracts strong Verify line" 0 ""                --card "$tmp_strong"

# --- --card extraction, role-tagged shape: <verify> element wins over a legacy line ---
tmp_tag_weak=$(mktemp); tmp_tag_strong=$(mktemp); tmp_tag_both=$(mktemp); tmp_tag_none=$(mktemp)
trap 'rm -f "$tmp_weak" "$tmp_strong" "$tmp_tag_weak" "$tmp_tag_strong" "$tmp_tag_both" "$tmp_tag_none"' EXIT
printf '# 07\n<card id="07">\n<proof>\n<verify>npm test</verify>\n</proof>\n</card>\n' > "$tmp_tag_weak"
printf '# 07\n<card id="07">\n<proof>\n<verify>`pytest -k reject_bad_host asserts 422`</verify>\n</proof>\n</card>\n' > "$tmp_tag_strong"
printf '# 07\n<verify>pytest -k reject_bad_host asserts 422</verify>\n**Verify:** `npm test`\n' > "$tmp_tag_both"
printf '# 07\n<card id="07">\n<proof>\n<criterion>x</criterion>\n</proof>\n</card>\n' > "$tmp_tag_none"
run_case "card: tagged weak <verify>"          2 "bare-suite-pass" --card "$tmp_tag_weak"
run_case "card: tagged strong <verify>"        0 ""                --card "$tmp_tag_strong"
run_case "card: tagged element beats legacy"   0 ""                --card "$tmp_tag_both"
run_case "card: no element, no line -> usage"  3 "no <verify> element" --card "$tmp_tag_none"

# --- ui-static-only WARN (exit stays 0). The fixture is the shape of card 39 from a run
#     reviewed 2026-09-25: a React component verified by types + lint + a data-test grep.
#     The lint exited 0 on it and the UI shipped with no browser check. ---
ui_dir=$(mktemp -d)
trap 'rm -f "$tmp_weak" "$tmp_strong" "$tmp_tag_weak" "$tmp_tag_strong" "$tmp_tag_both" "$tmp_tag_none"; rm -rf "$ui_dir"' EXIT
cat > "$ui_dir/39-ai-controls.md" <<'CARD'
# 39 — Add AI caption controls to the approval row

<card id="39">
<goal>Approvers regenerate or reject an AI caption from the approval row without leaving the queue.</goal>

<facts>
<file path="resources/js/components/approvals/approval-row.tsx" line="42" mode="edit">row renders the caption text only</file>
<file path="resources/js/components/approvals/approval-ai-controls.tsx" mode="create"/>
<convention>interactive hooks carry data-test="…" attributes</convention>
</facts>

<must>
<change>render ApprovalAiControls (Regenerate caption, Reject) inside approval-row, posting to the existing endpoints</change>
<skill name="inertia-best-practices"/>
</must>

<must-not>
<file path="resources/js/pages/approvals/index.tsx" reason="card 40 owns the page layout"/>
</must-not>

<proof>
<criterion>an approver sees Regenerate caption and Reject on a row with an AI caption</criterion>
<verify>npm run types:check && npm run check && grep -c 'data-test="approval-ai-controls"' resources/js/components/approvals/approval-row.tsx</verify>
</proof>

<depends-on>38</depends-on>
<agent>frontend</agent>
</card>
CARD
p1="$ui_dir/39-ai-controls.md"
p1_line=$(sed -n 's|^<verify>\(.*\)</verify>$|\1|p' "$p1")
sed 's|^<verify>.*</verify>$|<verify>npm run types:check \&\& npx vitest run resources/js/components/approvals/approval-row.test.tsx -t "reject returns focus to the row"</verify>|' "$p1" > "$ui_dir/twin-runner.md"
sed 's|^<verify>.*</verify>$|<verify>npx playwright test tests/e2e/approvals.spec.ts -g "regenerate caption"</verify>|' "$p1" > "$ui_dir/twin-browser.md"
awk '{ print } /^<verify>/ { print "<walk surface=\"/approvals\" widths=\"1280,375\">a row with an AI caption: both controls visible; at 375 they sit under the caption</walk>" }' "$p1" > "$ui_dir/with-walk.md"
sed 's|resources/js/components/approvals/|resources/js/Pages/Approvals/|' "$p1" > "$ui_dir/inertia-pages.md"
sed -e 's|path="resources/js/components/approvals/approval-row.tsx"|path="app/Services/CaptionService.php"|' \
    -e 's|path="resources/js/components/approvals/approval-ai-controls.tsx"|path="app/Services/CaptionPrompt.php"|' "$p1" > "$ui_dir/backend-only.md"
sed 's|path="resources/js/components/approvals/approval-ai-controls.tsx"|path="resources/js/components/approvals/approval-row.test.tsx"|; s|path="resources/js/components/approvals/approval-row.tsx"|path="app/Services/CaptionService.php"|' "$p1" > "$ui_dir/test-file-only.md"

run_case "ui-static-only: P1 card 39 WARNs, exit 0"     0 "WARN ui-static-only: resources/js/components/approvals/approval-row.tsx" --card "$p1"
run_case "ui-static-only: names the missing <walk>"    0 "this card has none"     --card "$p1"
run_case "ui-static-only: with <walk>, says so"         0 "<walk> line is the only look" --card "$ui_dir/with-walk.md"
run_case "ui-static-only: Inertia Pages/ (any case)"    0 "WARN ui-static-only"    --card "$ui_dir/inertia-pages.md"

# run_quiet <desc> <lint args...> : exit 0 AND no ui-static-only line. run_case cannot
# assert an ABSENT string, and a twin that passes only because the lint says nothing
# is the load-bearing half of this pair.
run_quiet() {
  desc="$1"; shift
  set +e; out=$("$lint" "$@" 2>&1); rc=$?; set -e
  if [ "$rc" = 0 ] && ! grep -q 'ui-static-only' <<< "$out"; then
    printf 'PASS: %s (rc=%s, no WARN)\n' "$desc" "$rc"; pass=$((pass + 1))
  else
    printf 'FAIL: %s (rc=%s out=<%s>)\n' "$desc" "$rc" "$out"; fail=$((fail + 1))
  fi
}
run_quiet "ui-static-only: twin with a named vitest test"   --card "$ui_dir/twin-runner.md"
run_quiet "ui-static-only: twin with a Playwright test"     --card "$ui_dir/twin-browser.md"
run_quiet "ui-static-only: same verify, backend files only" --card "$ui_dir/backend-only.md"
run_quiet "ui-static-only: a test file is not a UI file"    --card "$ui_dir/test-file-only.md"
run_quiet "ui-static-only: --line mode has no files"        --line "$p1_line"
if grep -q "$(printf '\tverify-teeth\twarn\t39-ai-controls.md')" "$ui_dir/.lint-records/39-ai-controls.md.log" 2>/dev/null; then
  printf 'PASS: ui-static-only: run record verdict is warn\n'; pass=$((pass + 1))
else printf 'FAIL: ui-static-only: no warn record under %s\n' "$ui_dir/.lint-records"; fail=$((fail + 1)); fi

# pipefail race: a selector test that piped every runner segment into grep -Eq stopped at the first -k, printf died of SIGPIPE and
# pipefail read "no selector", so a named test drew bare-suite-pass. 140 segments of 2 KiB (280 KiB, past twice any 64 KiB pipe buffer)
# fail that form every run. has(), hascs() and has_np() read a process substitution, whose writer's status nothing reads.
x2k=$(awk 'BEGIN { x = sprintf("%2000s", ""); gsub(/ /, "x", x); print x }')
segs="pytest -k refund"; for i in $(seq 1 140); do segs="$segs && pytest tests/$x2k"; done
printf '<card id="50">\n<proof>\n<verify>%s</verify>\n</proof>\n</card>\n' "$segs" > "$ui_dir/50-race.md"
run_case "race: a 280 KiB verify whose first runner segment names -k passes" 0 "" --card "$ui_dir/50-race.md"
printf '<card id="51">\n<proof>\n<verify>%s</verify>\n</proof>\n</card>\n' "${segs#pytest -k refund}" | sed 's|<verify> \&\& |<verify>|' > "$ui_dir/51-race.md"
run_case "race twin: the same verify with no -k is bare-suite-pass" 2 "bare-suite-pass" --card "$ui_dir/51-race.md"
# No temp file can be written (ulimit -f 0, SIGXFSZ ignored): a here-string is a temp file, so a test built on one fails there before its
# grep runs and reads false; a process substitution needs no file. Both halves: the runner test (51, bare) and the selector test (50, named).
set +e; out=$( (trap '' XFSZ; ulimit -f 0; "$lint" --card "$ui_dir/51-race.md") 2>&1 ); rc=$?; set -e
if [ "$rc" = 2 ] && grep -q bare-suite-pass < <(printf '%s' "$out"); then printf 'PASS: no temp file: a 280 KiB bare suite is still bare-suite-pass (rc=2)\n'; pass=$((pass + 1))
else printf 'FAIL: no temp file: a 280 KiB bare suite (rc=%s want=2; out=<%.300s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi
set +e; out=$( (trap '' XFSZ; ulimit -f 0; "$lint" --card "$ui_dir/50-race.md") 2>&1 ); rc=$?; set -e
if [ "$rc" = 0 ]; then printf 'PASS: no temp file: a 280 KiB verify whose first runner segment names -k still passes (rc=0)\n'; pass=$((pass + 1))
else printf 'FAIL: no temp file: a 280 KiB verify naming -k (rc=%s want=0; out=<%.300s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi

# --- Each weak row below has a twin that must keep passing ---
run_case "R15: a closing ; echo leaves echo's 0 as the line's status" 2 "always-true" --line 'pytest -k invoice; echo done'
run_case "R15 twin: && echo keeps the suite's status" 0 "" --line 'pytest -k invoice && echo done'
run_case "R15 twin: an echo before the suite is no tail" 0 "" --line 'echo start; pytest -k invoice'
run_case "R16: a test name holding false is no nonzero exit after || echo" 2 "always-true" --line 'pytest -k test_false_refund || echo failed'
run_case "R16: false inside a quoted message is no exit either" 2 "always-true" --line 'pytest -k invoice || echo "is false"'
run_case "R16 twin: an exit 1 after || echo keeps a failing status" 0 "" --line 'pytest -k test_false_refund || echo failed; exit 1'
run_case "R17: docker's -t before the runner is no selector" 2 "bare-suite-pass" --line 'docker exec -t app npm test'
run_case "R17: tox -e picks an environment, not a test" 2 "bare-suite-pass" --line 'tox -e py311'
run_case "R17 twin: a selector after tox's -- names a test" 0 "" --line 'tox -e py311 -- -k refund'
run_case "R17 twin: a selector after the runner still names" 0 "" --line 'docker exec -t app npm test -- -t refund'
run_case "R18: a named runner piped into tail exits with tail's status" 2 "always-true: a test runner piped into 'tail'" --line 'pytest -k refund | tail -5'
run_case "R18: a named runner piped into tee likewise" 2 "always-true: a test runner piped into 'tee'" --line 'npm test -- -t refund 2>&1 | tee out.log'
run_case "R18: a named runner piped into grep -v likewise (grep -v cannot fail)" 2 "always-true" --line 'pytest -k refund | grep -v WARN'
run_case "R18 twin: a pipe into a grep that can fail keeps a status" 0 "" --line 'pytest -k refund | grep -q "1 passed"'
run_case "R18 twin: set -o pipefail keeps the suite's status" 0 "" --line 'set -o pipefail; pytest -k refund | tail -5'
run_case "R18 twin: PIPESTATUS keeps it too" 0 "" --line 'npm test -- -t refund 2>&1 | tee out.log; exit ${PIPESTATUS[0]}'
run_case "R11: a runner name inside a log file name is no runner" 2 "bare-suite-pass" --line 'pytest | tee pytest.log && sort -k 2 pytest.log'
run_case "R11: grep -e on jest.log is grep's flag" 2 "bare-suite-pass" --line 'npx jest 2>&1 | tee jest.log && grep -e "Tests:" jest.log'
run_case "R11: a flag after a log named for the runner is that command's" 2 "bare-suite-pass" --line 'pytest | tee pytest.log && sort pytest.log -k 2'
run_case "R19: an echo through cat into grep tests the literal only" 2 "compile-only" --line 'tsc --noEmit && echo "ok" | cat | grep -q ok'
run_case "R19: an echo through tee likewise" 2 "compile-only" --line 'tsc --noEmit && printf x | tee f | grep -q x'
run_case "R19 twin: an echo through cat into a real command still guards" 0 "" --line 'tsc --noEmit && echo x | cat | node check.js | grep -q ok'
run_case "R20: grep -qE '.+' matches any output" 2 "compile-only" --line "tsc --noEmit && node check.js | grep -qE '.+'"
run_case "R20: grep -q '^.*$' matches any line" 2 "compile-only" --line "tsc --noEmit && node check.js | grep -q '^.*$'"
run_case "R20: a single-quoted $ matches any line" 2 "existence-only" --line "ls dist && node check.js | grep -q '$'"
run_case "R20: grep -x '.*' matches any line" 2 "compile-only" --line "tsc --noEmit && node check.js | grep -qx '.*'"
run_case "R20 twin: an ANSI-C quoted pattern is a real pattern" 0 "" --line "ls dist && node check.js | grep -q $'\\tok'"
run_case "R20 twin: ^$ matches only an empty line, so it can fail" 0 "" --line "ls dist && node check.js | grep -q '^$'"
run_case "R21: --invert (an abbreviation) cannot fail" 2 "compile-only" --line 'tsc --noEmit && node check.js | grep --invert ok'
run_case "R21: --invert-match likewise" 2 "existence-only" --line 'ls dist && node check.js | grep --invert-match x'
run_case "R21: grep -L exits 0 when nothing matches" 2 "compile-only" --line 'tsc --noEmit && node check.js | grep -L ok'
run_case "R21 twin: -v after -- is the pattern" 0 "" --line 'ls dist && node check.js | grep -q -- -v'
run_case "R21 twin: -x with an empty pattern matches only an empty line" 0 "" --line 'tsc --noEmit && node check.js | grep -qx ""'
run_case "R21: an option's argument is skipped, so grep -m 5 . still matches any output" 2 "compile-only" --line 'tsc --noEmit && node check.js | grep -m 5 .'
run_case "R21 twin: -x with a dot matches only a one-character line, so it can fail" 0 "" --line 'tsc --noEmit && node check.js | grep -qx "."'
run_case "R22: a migration checked by a bare DESCRIBE asserts nothing about columns" 2 "migration-run-only" --line 'php artisan migrate && mysql -e "DESCRIBE refunds" app'
run_case "R22 twin: a migration and a named schema test" 0 "" --line 'php artisan migrate && php artisan test --filter RefundSchemaTest'
printf '<card id="52">\n<proof>\n<verify></verify>\n</proof>\n</card>\n' > "$ui_dir/52-empty.md"
run_case "R23: an empty <verify></verify> is empty-verify, not a half-written card" 2 "empty-verify" --card "$ui_dir/52-empty.md"
printf '<card id="53">\n<proof>\n<verify>``</verify>\n</proof>\n</card>\n' > "$ui_dir/53-empty.md"
run_case "R23: a <verify> holding only backticks is empty too" 2 "empty-verify" --card "$ui_dir/53-empty.md"
# Round 2 (PR #354 review): legitimate lines the first draft of R15-R21 blocked; each exited 2 on that draft.
run_case "R25: a pipe into jq -e asserts on the output" 0 "" --line "npx jest -t refund --json | jq -e '.numFailedTests == 0'"
run_case "R25: a pipe into an awk that exits on a match asserts" 0 "" --line "pytest -k refund -q | awk '/1 passed/ {ok=1} END {exit !ok}'"
run_case "R25: a pipe into a script judges the output" 0 "" --line 'go test -run TestRefund -json ./... | node scripts/assert-pass.js'
run_case 'R25: a pipeline inside $(…) is not the line'"'"'s status' 0 "" --line '[ $(npx jest -t refund --json | jq .numFailedTests) -eq 0 ]'
run_case "R25: a later grep that can fail on what tee saved asserts" 0 "" --line 'pytest -k x | tee out.txt && grep -q "1 passed" out.txt'
run_case "R25: an apostrophe inside double quotes pairs with no later quote" 0 "" --line "npx jest -t \"doesn't crash\" && grep -Eq 'a|b' out.log"
run_case "R25: an env-prefixed grep is a grep" 0 "" --line 'pytest -k test_x | LC_ALL=C grep -q passed'
run_case "R25: a path-qualified grep is a grep" 0 "" --line 'pytest -k test_x | /usr/bin/grep -q passed'
run_case "R25: set -e stops the line before a closing echo" 0 "" --line 'set -e; pytest -k test_refund; echo done'
run_case "R25: || exit 1 stops it too" 0 "" --line 'pytest -k test_refund || exit 1; echo PASS'
run_case "R25 twin: a long option's value is not the pattern, so grep . still matches any output" 2 "always-true" --line 'pytest -k x | grep -q --max-count 1 .'
run_case "R25 twin: a pipe into cat still hides the status" 2 "always-true: a test runner piped into 'cat'" --line 'npx jest -t "x" | cat'
run_case "R26: a runner run by its script path keeps its selector" 0 "" --line 'node --experimental-vm-modules node_modules/jest/bin/jest.js -t refund'
run_case "R26: a log named after a runner is no runner" 0 "" --line 'tsc --noEmit && node check.js > jest.log && grep -q ok jest.log'
run_case "R26: a { …; } group piped into tail hides the suite's status" 2 "always-true: a test runner piped into 'tail'" --line '{ pytest -k refund; } | tail -5'
run_case "R26: a ( … ) group piped into tail likewise" 2 "always-true" --line '(pytest -k refund; echo done) | tail -5'
run_case 'R26: a pipe inside an assignment'"'"'s $(…) is not the line'"'"'s status' 0 "" --line 'out=$(pytest -k refund | tail -1); case $out in *"1 passed"*) ;; *) exit 1 ;; esac'
run_case "R26: a pipe continued on the next line is one pipeline" 0 "" --line "$(printf 'pytest -k refund |\n  grep -q "1 passed"')"
run_case "R26: an echo that opens a later line closes nothing" 0 "" --line "$(printf 'pytest -k x; echo start\nnode check.js')"
run_case "R26: pipefail inside a test name is no pipefail" 2 "always-true" --line 'pytest -k test_pipefail_exit | tail -5'
run_case "R26 twin: |& into a grep that can fail keeps a status" 0 "" --line 'pytest -k refund |& grep -q passed'
# Round 3 (the coordinator's review of #354): a failure exit before a closing echo, a later check on saved output, and the lists' edges.
run_case "R27: || { echo; exit 1; } before a closing echo fails the line first" 0 "" --line 'pytest -k refund || { echo FAIL; exit 1; }; echo PASS'
run_case "R27: if ! …; then exit 1; fi before a closing echo likewise" 0 "" --line 'if ! pytest -k refund; then exit 1; fi; echo ok'
run_case "R27: || false before a closing echo likewise" 0 "" --line 'pytest -k refund || false; echo done'
run_case 'R27: an echo inside $(…) closes nothing' 0 "" --line '[ $(pytest -k x >/dev/null; echo $?) -eq 0 ]'
run_case "R27 twin: a bare closing echo still wins the status" 2 "always-true" --line 'pytest -k refund; echo done'
run_case "R27: set -E is errtrace, not errexit" 2 "always-true" --line 'set -E; pytest -k refund; echo done'
run_case "R27: errexit inside a test name is no errexit" 2 "always-true" --line 'pytest -k test_errexit; echo done'
run_case "R27 twin: set -o errexit stops the line" 0 "" --line 'set -o errexit; pytest -k refund; echo done'
run_case "R27: jq -e on what tee saved is a later check" 0 "" --line "npx jest -t refund --json | tee r.json && jq -e '.numFailedTests == 0' r.json"
run_case "R27: diff on what tee saved is a later check" 0 "" --line 'pytest -k refund | tee out.txt && diff out.txt expected.txt'
run_case "R27: a script reading the saved file is a later check" 0 "" --line 'pytest -k refund | tee out.txt && node check.js out.txt'
run_case "R27: test -s on the saved file is a later check" 0 "" --line 'pytest -k refund | tee out.txt && test -s out.txt'
run_case "R27 twin: cat of the saved file checks nothing" 2 "always-true: a test runner piped into 'tee'" --line 'pytest -k refund | tee out.txt && cat out.txt'
run_case "R27: ^.$ matches only a one-character line, so it can fail" 0 "" --line "tsc --noEmit && node check.js | grep -q '^.$'"
run_case "R27: a log named after a runner before a ; is no runner" 0 "" --line 'tsc --noEmit && node check.js > jest.log; grep -q ok jest.log'
run_case "R27: a quoted log named after a runner is no runner" 0 "" --line 'tsc --noEmit && node check.js > "jest.log" && grep -q ok jest.log'
set +e; out=$(element=1 "$lint" --line '' 2>&1); rc=$?; set -e
if [ "$rc" = 3 ]; then printf 'PASS: R25: an empty --line is usage whatever the caller exports (rc=3)\n'; pass=$((pass + 1))
else printf 'FAIL: R25: an empty --line with element=1 exported (rc=%s want=3; out=<%s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi
# A Latin-1 byte on the <verify> line: in a UTF-8 locale GNU grep calls the line binary and drops it, so the card would read as having none
# (exit 3, silent on write). Only where that hazard exists (GNU grep and a C.UTF-8 locale): elsewhere the case would pass for nothing.
printf '<card id="54">\n<proof>\n<verify>npm test # caf\351</verify>\n</proof>\n</card>\n' > "$ui_dir/54-latin1.md"
case "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" in
  "$(printf 'Caf\351')") printf 'SKIP: Latin-1 <verify> line: grep keeps the line under C.UTF-8 here, so the hazard is absent\n' ;;
  *) set +e; out=$(LC_ALL=C.UTF-8 "$lint" --card "$ui_dir/54-latin1.md" 2>&1); rc=$?; set -e
     if [ "$rc" = 2 ] && grep -q bare-suite-pass < <(printf '%s' "$out"); then printf 'PASS: R24: a Latin-1 <verify> line is read in a UTF-8 locale (rc=2)\n'; pass=$((pass + 1))
     else printf 'FAIL: R24: a Latin-1 <verify> line in a UTF-8 locale (rc=%s want=2; out=<%s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi ;;
esac

# BSD/macOS regcomp rejects an empty alternation branch, "(a|)" or "(|a)"; GNU sed and grep accept it, so a Linux CI run cannot see one.
if empty_branch=$(grep -nE '(sed|grep)[^|]* -E' "$lint" | grep -E '[|][)]|[(][|]'); then
  printf 'FAIL: R14: an empty alternation branch in a sed -E or grep -E expression (BSD sed rejects it): %s\n' "$empty_branch"; fail=$((fail + 1))
else printf 'PASS: R14: no empty alternation branch in a sed -E or grep -E expression\n'; pass=$((pass + 1)); fi

printf -- '---- %s passed, %s failed ----\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
