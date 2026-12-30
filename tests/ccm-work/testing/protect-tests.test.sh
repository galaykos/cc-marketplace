#!/usr/bin/env bash
# Fixture tests for hooks/protect-tests.sh — the fake-green guard.
# Asserts the deny shapes, every allow path, and the fail-open contract.
set -u
HOOK="$(cd "$(dirname "$0")/../.." && pwd)/hooks/protect-tests.sh"
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

ok()   { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad()  { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

# payload builder: tool, json tool_input
fire() {
  python3 - "$1" "$2" <<'PY' | "${BASH:-bash}" "$HOOK" 2>/dev/null
import json,sys,os
print(json.dumps({"session_id":"pt","cwd":os.environ.get("T",""),"tool_name":sys.argv[1],"tool_input":json.loads(sys.argv[2])}))
PY
}
export T
unset CLAUDE_PLUGIN_DATA  # markers land in $T, never in a real plugin data dir

denies() { # name tool json
  out=$(fire "$2" "$3")
  case "$out" in *'"permissionDecision":"deny"'*) ok "$1" ;; *) bad "$1" "expected deny, got: ${out:-<silent>}" ;; esac
}
allows() {
  out=$(fire "$2" "$3")
  case "$out" in *deny*) bad "$1" "expected allow, got a deny" ;; *) ok "$1" ;; esac
}

fire_bash() { # command
  python3 - "$1" <<'PY' | "${BASH:-bash}" "$HOOK" 2>/dev/null
import json,sys,os
print(json.dumps({"session_id":"pt","cwd":os.environ.get("T",""),"tool_name":"Bash","tool_input":{"command":sys.argv[1]}}))
PY
}
bash_denies() { # name command
  out=$(fire_bash "$2")
  case "$out" in *'"permissionDecision":"deny"'*) ok "$1" ;; *) bad "$1" "expected deny, got: ${out:-<silent>}" ;; esac
}
bash_allows() {
  out=$(fire_bash "$2")
  case "$out" in *deny*) bad "$1" "expected allow, got a deny" ;; *) ok "$1" ;; esac
}

mkf() { printf "it('a',()=>{expect(1).toBe(1)});\nit('b',()=>{expect(2).toBe(2)});\n" > "$T/a.test.ts"; }
mkf

# --- deny shapes -------------------------------------------------------------
denies "adds .skip with no reason" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"it('a'\",\"new_string\":\"it.skip('a'\"}"
r=$(printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null)
[ "$r" = "ccm-work: blocked a test skip/exclusive marker with no reason on its line in a.test.ts, which would let the suite pass without running those tests. Fix the code instead, or ask the user whether this test may be skipped, saying what goes unchecked. Only on their yes add the skip, with the reason on the same line, e.g. \`it.skip('…')  // skip: flaky on CI, see #1421\`. CC_PROTECT_TESTS=off turns this check off." ] \
  && ok "the deny says what was blocked, the fix, the same-line escape and one off switch" \
  || bad "the deny says what was blocked, the fix, the same-line escape and one off switch" "$r"
denies "adds .only (shrinks the suite to one case)" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"it('a'\",\"new_string\":\"it.only('a'\"}"
denies "adds xit" Write \
  "{\"file_path\":\"$T/a.test.ts\",\"content\":\"xit('a',()=>{});\"}"
denies "empties a file that held tests" Write \
  "{\"file_path\":\"$T/a.test.ts\",\"content\":\"// TODO: rewrite\"}"
denies "pytest skip marker" Write \
  "{\"file_path\":\"$T/test_x.py\",\"content\":\"@pytest.mark.skip\\ndef test_a(): pass\\n\"}"
denies "phpunit markTestSkipped" Write \
  "{\"file_path\":\"$T/UserTest.php\",\"content\":\"public function testA(){ \$this->markTestSkipped(); }\"}"
denies "go t.Skip" Write \
  "{\"file_path\":\"$T/x_test.go\",\"content\":\"func TestA(t *testing.T){ t.Skip() }\"}"
denies "MCP create_new_file carrying a skip" mcp__phpstorm__create_new_file \
  "{\"pathInProject\":\"$T/b.test.ts\",\"text\":\"it.skip('a',()=>{});\"}"

# --- allow paths -------------------------------------------------------------
mkf
allows "a skip WITH a same-line reason" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"it('a'\",\"new_string\":\"it.skip('a') // skip: flaky on CI, see #1421\"}"
allows "editing an already-skipped test" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"it.skip('x',()=>{})\",\"new_string\":\"it.skip('x',()=>{const a=1;})\"}"
allows "an ordinary assertion change" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"toBe(1)\",\"new_string\":\"toBe(2)\"}"
allows "a skip in a PRODUCTION file" Edit \
  "{\"file_path\":\"$T/src/app.ts\",\"old_string\":\"a\",\"new_string\":\"it.skip('x')\"}"
allows "a rewrite that keeps its tests" Write \
  "{\"file_path\":\"$T/a.test.ts\",\"content\":\"it('a',()=>{expect(1).toBe(1)});\"}"
allows "a brand-new test file with no skip" Write \
  "{\"file_path\":\"$T/new.test.ts\",\"content\":\"it('a',()=>{});\"}"

# An iterator/stream adapter named skip is not a test skip. These languages are
# deliberately covered (*Test.java, *_test.rs), so an unanchored pattern denied
# ordinary code in them — the regression a branch review caught before merge.
printf 'class UserTest {}\n' > "$T/UserTest.java"
printf 'fn t(){}\n'          > "$T/parser_test.rs"
printf 'def test_a(): pass\n' > "$T/test_seq.py"
allows "java stream().skip(1) is not a test skip" Edit \
  "{\"file_path\":\"$T/UserTest.java\",\"old_string\":\"zz\",\"new_string\":\"var rest = list.stream().skip(1).toList();\"}"
allows "rust iter().skip(2) is not a test skip" Edit \
  "{\"file_path\":\"$T/parser_test.rs\",\"old_string\":\"zz\",\"new_string\":\"items.iter().skip(2).collect()\"}"
allows "python itertools islice-style .skip is not a test skip" Edit \
  "{\"file_path\":\"$T/test_seq.py\",\"old_string\":\"zz\",\"new_string\":\"rows = cursor.skip(10).limit(5)\"}"
# but the anchored spellings still deny, including a chained one
denies "it.each([...]).skip still denies" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"zz\",\"new_string\":\"it.each([1]).skip('a',()=>{});\"}"
denies "describe.skip still denies" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"zz\",\"new_string\":\"describe.skip('g',()=>{});\"}"

# RSpec and minitest call without parentheses, so every Ruby arm that required a `(`
# waved these through while the header claimed Ruby coverage (panel 2026-09-22, SW 4).
printf 'RSpec.describe Calc do\n  it "adds" do\n    expect(Calc.new.add(1,1)).to eq(2)\n  end\nend\n' > "$T/calc_spec.rb"
denies "RSpec paren-less xit" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"it \\\"adds\\\" do\",\"new_string\":\"xit \\\"adds\\\" do\"}"
denies "RSpec paren-less xdescribe" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"zz\",\"new_string\":\"xdescribe \\\"Calc\\\" do\"}"
denies "RSpec paren-less pending \"…\" do (an example's name, not a reason) denies" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"zz\",\"new_string\":\"    pending \\\"adds\\\" do\"}"  # skip: the fixture this case must deny
allows "a paren-less skip whose message is its reason (minitest/bats) is documented" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"zz\",\"new_string\":\"    skip \\\"needs db\\\"\"}"  # skip: fixture the installed guard misreads
# The quote is what separates a skip declaration from an ordinary method call, and the
# same-line reason escape must still work on the paren-less form.
allows "items.skip 2 is not a test skip" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"zz\",\"new_string\":\"    rest = items.skip 2\"}"
allows "a paren-less skip WITH a same-line reason" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"zz\",\"new_string\":\"    skip \\\"needs db\\\" # skip: fixture DB missing, see #99\"}"
# Only RSpec calls pending without parentheses: a bash harness stub taking a mode string was denied.
allows "bash harness: a stub's quoted pending mode is not a skip" Edit \
  "{\"file_path\":\"$T/merge.test.sh\",\"old_string\":\"zz\",\"new_string\":\"stub_checks pending 'build'\"}"  # skip: fixture the installed guard misreads
allows "bash harness: a line-leading pending call is not a skip" Edit \
  "{\"file_path\":\"$T/merge.test.sh\",\"old_string\":\"zz\",\"new_string\":\"  pending 'one check still running'\"}"  # skip: fixture the installed guard misreads
denies "Jest's parenthesised pending still denies outside Ruby" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"zz\",\"new_string\":\"  pending();\"}"  # skip: the fixture this case must deny
# A factory state, query scope or member call named pending is a method, not Jasmine's global skip call (2026-12-18).
allows "a PHP factory's pending state call in a Write is not a skip" Write \
  "{\"file_path\":\"$T/tests/Feature/WidgetTest.php\",\"content\":\"<?php\\ntest('lists a pending widget', function () {\\n    \$w = Widget::factory()->pending()->create();\\n    expect(\$w->status)->toBe('pending');\\n});\\n\"}"  # skip: fixture the installed guard misreads
allows "a static pending scope call is not a skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/WidgetTest.php\",\"old_string\":\"zz\",\"new_string\":\"    \$rows = Order::pending()->get();\"}"  # skip: fixture the installed guard misreads
allows "a JS member call named pending is not a skip" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"zz\",\"new_string\":\"  const left = queue.pending();\"}"  # skip: fixture the installed guard misreads
denies "Jasmine's global pending call as an arrow body still denies" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"zz\",\"new_string\":\"it('waits', ()=>pending());\"}"  # skip: the fixture this case must deny
allows "a class method defined as pending is not a skip" Write \
  "{\"file_path\":\"$T/tests/queue.test.ts\",\"content\":\"class FakeQueue {\\n  pending(): number { return 0; }\\n}\\n\"}"  # skip: fixture the installed guard misreads
allows "a PHP method defined as pending, its brace on the next line, is not a skip" Write \
  "{\"file_path\":\"$T/tests/Support/FakeQueue.php\",\"content\":\"<?php\\nclass FakeQueue\\n{\\n    public function pending(): int\\n    {\\n        return 0;\\n    }\\n}\\n\"}"  # skip: fixture the installed guard misreads
# Pest chains the skip onto the test call; a Collection's ->skip(2) / ->only([...]) is not one.
denies "Pest })->skip() denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skip();\"}"  # skip: the fixture this case must deny
denies "Pest test('…')->only() denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"test('adds')->only();\"}"  # skip: the fixture this case must deny
allows "a Collection ->skip(2) after a closure is not a Pest skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"\$rows = \$all->filter(function (\$r) { return \$r; })->skip(2);\"}"
# Only Pest's own argument shapes are a skip (nothing, a message, a closure, a boolean), across chained calls.
allows "a Collection ->skip(count(…)) after a closure is not a Pest skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"\$rows = collect(\$csv)->map(function (\$r) { return \$r; })->skip(count(\$header));\"}"  # skip: fixture the installed guard misreads
allows "a query ->skip((\$page - 1) * 10) after a where closure is not a Pest skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"\$q->where(function (\$w) { \$w->active(); })->skip((\$page - 1) * 10);\"}"  # skip: fixture the installed guard misreads
allows "a ->skip(self::OFFSET) after a closure is not a Pest skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skip(self::OFFSET);\"}"  # skip: fixture the installed guard misreads
allows "a Pest skip whose message is its reason is documented" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skip('needs redis');\"}"  # skip: fixture the installed guard misreads
allows "a Pest skip with a condition, then its reason, is documented" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skip(fn () => ! extension_loaded('redis'), 'needs the redis extension');\"}"  # skip: fixture the installed guard misreads
allows "a PHPUnit skip under an if, its message the reason, is documented" Edit \
  "{\"file_path\":\"$T/tests/Unit/CacheTest.php\",\"old_string\":\"zz\",\"new_string\":\"        if (! extension_loaded('redis')) { \$this->markTestSkipped('Redis extension required'); }\"}"  # skip: fixture the installed guard misreads
denies "Pest })->skip(fn () => …) denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skip(fn () => getenv('CI'));\"}"  # skip: the fixture this case must deny
denies "a Pest skip whose message is a stand-in word (todo) still denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skip(true, 'todo');\"}"  # skip: the fixture this case must deny
denies "Pest })->with([…])->skip() chain denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->with([1, 2])->skip();\"}"  # skip: the fixture this case must deny
denies "Pest })->group('slow')->only() chain denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->group('slow')->only();\"}"  # skip: the fixture this case must deny
# Pest's named skip helpers take any argument; a Collection has no method of those names.
for ns in "})->skipOnCi();" "})->skipLocally();" "})->skipOnWindows();" "})->skipOnPhp('>=8.0.0');" "})->onlyOnLinux();" "})->todo();" "beforeEach()->skip();"; do  # skip: the fixtures these cases must deny
  denies "Pest $ns denies" Edit "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"$ns\"}"
done
allows "a Collection ->skipWhile(fn …) after a closure is not a Pest skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})->skipWhile(fn (\$r) => \$r->done);\"}"
# A chain split after `})` puts the skip on the next line, which opens with `->` (2026-10-15).
denies "Pest ->skip() on the line after }) denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})\n    ->skip();\"}"  # skip: the fixture this case must deny
denies "Pest ->with([…]) then ->skipOnCi() on the next lines denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"})\n    ->with([1, 2])\n    ->skipOnCi();\"}"  # skip: the fixture this case must deny
allows "a Collection's ->skip(2) on a continuation line is not a Pest skip" Edit \
  "{\"file_path\":\"$T/tests/Feature/CalcTest.php\",\"old_string\":\"zz\",\"new_string\":\"\$rows = collect(\$all)\n    ->skip(2)\n    ->values();\"}"
allows "a continuation-line ->skip() outside a .php file is not read as Pest" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"it('a'\",\"new_string\":\"it('a'\n    ->skip()\"}"

# A bare `skip` right after a `-` is a command's flag (`--skip` with a quoted reason), not a test skip; each DSL's skip still denies.
allows "a --skip \"…\" flag in a .test.sh is not a test skip" Edit \
  "{\"file_path\":\"$T/run.test.sh\",\"old_string\":\"zz\",\"new_string\":\"run_case --skip \\\"visual-only card\\\" --card 04\"}"  # reason: the flag under test
allows "go test's single-dash -skip flag in a .test.sh is not a test skip" Edit \
  "{\"file_path\":\"$T/run.test.sh\",\"old_string\":\"zz\",\"new_string\":\"go test -skip 'TestSlow' ./...\"}"  # reason: the flag under test
denies "a bats skip with an empty message in a .test.sh still denies" Edit \
  "{\"file_path\":\"$T/run.test.sh\",\"old_string\":\"zz\",\"new_string\":\"  skip \\\"\\\"\"}"  # skip: the fixture this case must deny
denies "a bats skip whose message is only dots in a tests/*.bats file denies" Edit \
  "{\"file_path\":\"$T/tests/hook.bats\",\"old_string\":\"zz\",\"new_string\":\"  skip '...'\"}"  # skip: the fixture this case must deny
allows "a --pending \"…\" flag in a Ruby file is not an RSpec pending" Edit \
  "{\"file_path\":\"$T/calc_spec.rb\",\"old_string\":\"zz\",\"new_string\":\"    out = run_cli('--pending \\\"slow\\\"')\"}"  # reason: the flag under test
denies "a --skip flag and a bare skip \"wip\" on one line still denies" Edit \
  "{\"file_path\":\"$T/run.test.sh\",\"old_string\":\"zz\",\"new_string\":\"run --skip \\\"x\\\"; skip \\\"wip\\\"\"}"  # skip: the fixture this case must deny
denies "jest test.skip beside a --skip in its title still denies" Edit \
  "{\"file_path\":\"$T/a.test.ts\",\"old_string\":\"zz\",\"new_string\":\"test.skip('runs with --skip', () => {});\"}"  # skip: the fixture this case must deny
denies "pytest's mark.skip decorator over a test passing --skip still denies" Write \
  "{\"file_path\":\"$T/test_cli.py\",\"content\":\"@pytest.mark.skip\\ndef test_cli(): run(['--skip', 'x'])\\n\"}"  # skip: the fixture this case must deny
denies "Pest ->skip() on a test whose title names --skip \"…\" still denies" Edit \
  "{\"file_path\":\"$T/tests/Feature/CliTest.php\",\"old_string\":\"zz\",\"new_string\":\"test('cli --skip \\\"x\\\"')->skip();\"}"  # skip: the fixture this case must deny

# The escape hatch must work when the same hunk carries an OLD unreasoned marker
# through unchanged: only the ADDED marker is judged.
printf "it.skip('b',()=>{});\n" > "$T/pre.test.ts"
allows "a reasoned NEW skip beside an unchanged unreasoned one" Edit \
  "{\"file_path\":\"$T/pre.test.ts\",\"old_string\":\"it.skip('b',()=>{});\",\"new_string\":\"it.skip('a',()=>{}) // skip: flaky #42\nit.skip('b',()=>{});\"}"

# CC_PROTECT_TESTS=off
out_off=$(python3 - <<PY | CC_PROTECT_TESTS=off "${BASH:-bash}" "$HOOK" 2>/dev/null
import json
print(json.dumps({"session_id":"pt","cwd":"$T","tool_name":"Edit","tool_input":{"file_path":"$T/a.test.ts","old_string":"it('a'","new_string":"it.skip('a'"}}))
PY
)
[ -z "$out_off" ] && ok "CC_PROTECT_TESTS=off silences it" || bad "CC_PROTECT_TESTS=off silences it" "still spoke: $out_off"

# --- fail-open contract ------------------------------------------------------
out=$(printf 'not json at all' | "${BASH:-bash}" "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "fail-open on malformed input" || bad "fail-open on malformed input" "rc=$rc out=$out"
out=$(printf '{}' | "${BASH:-bash}" "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "fail-open on empty payload" || bad "fail-open on empty payload" "rc=$rc out=$out"
out=$(fire Bash "{\"command\":\"rm -rf tests\"}")
[ -z "$out" ] && ok "bash: rm of a test dir is not a write (no guard stops it)" || bad "bash: rm of a test dir is not a write (no guard stops it)" "$out"

# --- Bash writes: judged as a Write of the target, old text = the file on disk -------
mkf
bash_denies "bash: heredoc overwrite adding it.skip denies" \
  $'cat > a.test.ts <<\'EOF\'\nit.skip(\'a\',()=>{});\nit(\'b\',()=>{});\nEOF'  # skip: the fixture this case must deny
mkf
bash_denies "bash: echo append adding .only denies" \
  "echo \"it.only('c',()=>{});\" >> a.test.ts"  # skip: the fixture this case must deny
mkf
bash_denies "bash: heredoc emptying a test file denies" \
  $'cat > a.test.ts <<\'EOF\'\n// rewrite\nEOF'
mkf
bash_allows "bash: append of a reasoned skip is allowed" \
  "echo \"it.skip('c',()=>{}); // skip: flaky on CI\" >> a.test.ts"
mkf
bash_allows "bash: non-write command is allowed" \
  "npx vitest run a.test.ts"
mkf
bash_allows "bash: heredoc into a command that writes no file is allowed" \
  $'node - <<\'EOF\'\nit.skip(\'a\')\nEOF'  # skip: fixture fed to a command that writes no file
mkf
bash_allows "production file: heredoc skip into a non-test file is allowed" \
  $'cat > src/app.ts <<\'EOF\'\nit.skip(\'x\')\nEOF'  # skip: fixture written to a non-test path
mkf
bash_allows "sequence: clear then append in one command is judged on the result" \
  $'echo "// generated" > a.test.ts && cat >> a.test.ts <<\'EOF\'\nit(\'a\',()=>{});\nEOF'
mkf
bash_allows "tee -a: append of a comment is allowed" \
  "echo '// note' | tee -a a.test.ts"
mkf
bash_allows "tee -i -a: append of a comment is allowed" \
  "echo '// note' | tee -i -a a.test.ts"
mkdir -p "$T/tests" && printf "it.skip('b',()=>{});\nit('c',()=>{});\n" > "$T/tests/kept.test.ts"  # skip: pre-existing marker fixture
mkf
bash_denies "cd in body: a heredoc body line starting with cd does not silence the guard" \
  $'cat > a.test.ts <<\'EOF\'\ncd /tmp\nit.skip(\'a\',()=>{});\nit(\'b\',()=>{});\nEOF'  # skip: the fixture this case must deny
bash_allows "cd: a kept marker under an in-command cd is not read as new" \
  $'cd tests && cat > kept.test.ts <<\'EOF\'\nit.skip(\'b\',()=>{});\nit(\'c\',()=>{});\nit(\'d\',()=>{});\nEOF'  # skip: kept marker fixture
mkdir -p "$T/t" && printf "it.skip('b',()=>{});\nit('c',()=>{});\n" > "$T/t/foo.test.js"  # skip: pre-existing marker fixture
bash_allows "cd: a kept marker after if cd t; then is not read as new" \
  $'if cd t; then cat > foo.test.js <<EOF\nit.skip(\'b\',()=>{});\nit(\'c\',()=>{});\nEOF\nfi'  # skip: kept marker fixture
bash_allows "cd: a kept marker after builtin cd is not read as new" \
  $'builtin cd t && cat > foo.test.js <<EOF\nit.skip(\'b\',()=>{});\nit(\'c\',()=>{});\nEOF'  # skip: kept marker fixture
bash_allows "cd: a kept marker after CDPATH= cd is not read as new" \
  $'CDPATH= cd t && cat > foo.test.js <<EOF\nit.skip(\'b\',()=>{});\nit(\'c\',()=>{});\nEOF'  # skip: kept marker fixture
bash_allows "cd: a kept marker after zsh's chdir is not read as new" \
  $'chdir t && cat > foo.test.js <<EOF\nit.skip(\'b\',()=>{});\nit(\'c\',()=>{});\nEOF'  # skip: kept marker fixture
printf "it('a',()=>{});\n" > "$T/b10.test.js"
bash_allows "cd: a cd in a body sourced into this shell skips a relative target" \
  $'. /dev/stdin <<\'EOF\'\ncd packages/api\nEOF\necho "it.skip(\'x\')" > b10.test.js'  # skip: fixture judged against the wrong dir
bash_denies "no cd: a cd in a body a subshell runs moves nothing" \
  $'bash <<\'EOF\'\ncd packages/api\nEOF\necho "it.skip(\'x\')" > b10.test.js'  # skip: the fixture this case must deny
bash_denies "no cd: cat > t/foo.test.js adding an it.skip is still judged" \
  $'cat > t/foo.test.js <<EOF\nit.skip(\'b\',()=>{});\nit.skip(\'n\',()=>{});\nit(\'c\',()=>{});\nEOF'  # skip: the fixture this case must deny

bash_allows "bash: a heredoc writing a --skip \"…\" flag into a .test.sh is allowed" \
  $'cat > run.test.sh <<\'EOF\'\nrun_case --skip "visual-only card" --card 04\nEOF'  # reason: the flag under test
bash_allows "bash: echo >> appending a --skip \"…\" flag line to a .test.sh is allowed" \
  "echo 'run_case --skip \"x\" --card 05' >> run.test.sh"  # reason: the flag under test
bash_denies "bash: a heredoc writing a bats skip \"…\" into a .test.sh denies" \
  $'cat > run.test.sh <<\'EOF\'\n  skip ""\nEOF'  # skip: the fixture this case must deny

bash_allows "bash: a heredoc test file calling a factory's pending state is allowed" \
  $'cat > tests/Feature/WidgetTest.php <<\'EOF\'\n<?php\ntest(\'lists a pending widget\', function () {\n    $w = Widget::factory()->pending()->create();\n    expect($w->status)->toBe(\'pending\');\n});\nEOF'  # skip: fixture the installed guard misreads

# Shape 3: weakened assertions are noted in every permission mode (0.19.0; an ask in default/acceptEdits/plan before); never a decision.
fire_pm() { # mode tool json
  python3 - "$1" "$2" "$3" <<'PY' | "${BASH:-bash}" "$HOOK" 2>/dev/null
import json,sys,os
print(json.dumps({"session_id":"pt-%d" % os.getpid(),"cwd":os.environ.get("T",""),"permission_mode":sys.argv[1],"tool_name":sys.argv[2],"tool_input":json.loads(sys.argv[3])}))
PY
}
expect_out() { # name pattern mode tool json
  out=$(fire_pm "$3" "$4" "$5")
  case "$out" in *"$2"*) ok "$1" ;; *) bad "$1" "expected $2, got: ${out:-<silent>}" ;; esac
}
expect_silent() { # name mode tool json
  out=$(fire_pm "$2" "$3" "$4")
  [ -z "$out" ] && ok "$1" || bad "$1" "expected silence, got: $out"
}
W_OLD="it('a',()=>{\n  expect(sum(1,2)).toBe(3);\n  expect(sum(0,0)).toBe(0);\n});"
expect_out "weak: an Edit dropping an expect line is noted in default mode" '"systemMessage"' default Edit \
  "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"$W_OLD\",\"new_string\":\"it('a',()=>{\\n  expect(sum(1,2)).toBe(3);\\n});\"}"
expect_out "weak: an Edit rewriting the expected literal is noted" 'changes the expected value' acceptEdits Edit \
  "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"  expect(sum(1,2)).toBe(3);\",\"new_string\":\"  expect(sum(1,2)).toBe(4);\"}"
expect_out "weak: python assert removed in a MultiEdit is noted" '"systemMessage"' default MultiEdit \
  "{\"file_path\":\"$T/test_calc.py\",\"edits\":[{\"old_string\":\"    assert add(1, 2) == 3\\n    assert add(0, 0) == 0\",\"new_string\":\"    assert add(1, 2) == 3\"}]}"
expect_out "weak: auto mode notes too" '"systemMessage"' auto Edit \
  "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"$W_OLD\",\"new_string\":\"it('a',()=>{});\"}"
for pm in default acceptEdits plan bypassPermissions; do
  out=$(fire_pm "$pm" Edit "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"$W_OLD\",\"new_string\":\"it('a',()=>{});\"}")
  case "$out" in *'"permissionDecision"'*) bad "weak: $pm mode never asks or denies" "$out" ;; *'"systemMessage"'*) ok "weak: $pm mode notes, never asks or denies" ;; *) bad "weak: $pm mode notes" "got: ${out:-<silent>}" ;; esac
done
expect_silent "weak: an added assertion stays silent" default Edit \
  "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"  expect(sum(1,2)).toBe(3);\",\"new_string\":\"  expect(sum(1,2)).toBe(3);\\n  expect(sum(2,2)).toBe(4);\"}"
expect_silent "weak: re-indenting an assertion stays silent" default Edit \
  "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"  expect(sum(1,2)).toBe(3);\",\"new_string\":\"    expect(sum(1,2)).toBe(3);\"}"
expect_silent "weak: renaming the subject (no literal change) stays silent" default Edit \
  "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"  expect(sum(1,2)).toBe(3);\",\"new_string\":\"  expect(add(1,2)).toBe(3);\"}"
expect_silent "weak: a non-test file dropping an assert stays silent" default Edit \
  "{\"file_path\":\"$T/src/calc.ts\",\"old_string\":\"$W_OLD\",\"new_string\":\"it('a',()=>{});\"}"
out=$(CC_PROTECT_TESTS=off fire_pm default Edit "{\"file_path\":\"$T/w.test.ts\",\"old_string\":\"$W_OLD\",\"new_string\":\"it('a',()=>{});\"}")
[ -z "$out" ] && ok "weak: CC_PROTECT_TESTS=off stays silent" || bad "weak: off switch" "$out"

# One note per file per context, keyed on the hashed transcript_path: a session re-editing one test file heard it up to four times (2026-12-18).
fire_ctx() { # transcript_path tool json [agent_id]
  python3 - "$1" "$2" "$3" ${4:+"$4"} <<'PY' | "${BASH:-bash}" "$HOOK" 2>/dev/null
import json,sys,os
p={"session_id":"11111111-2222-3333-4444-555555555555","transcript_path":sys.argv[1],"cwd":os.environ.get("T",""),"permission_mode":"default","tool_name":sys.argv[2],"tool_input":json.loads(sys.argv[3])}
if len(sys.argv)>4: p["agent_id"]=sys.argv[4]
print(json.dumps(p))
PY
}
noted() { # name transcript_path json [agent_id]
  out=$(fire_ctx "$2" Edit "$3" ${4:+"$4"})
  case "$out" in *'"systemMessage"'*) ok "$1" ;; *) bad "$1" "expected a note, got: ${out:-<silent>}" ;; esac
}
TP1="/home/u/.claude/projects/-home-u-proj/0a1b2c3d-4e5f.jsonl"
O_DROP="{\"file_path\":\"$T/once.test.ts\",\"old_string\":\"$W_OLD\",\"new_string\":\"it('a',()=>{});\"}"
O_LIT="{\"file_path\":\"$T/once.test.ts\",\"old_string\":\"  expect(sum(1,2)).toBe(3);\",\"new_string\":\"  expect(sum(1,2)).toBe(4);\"}"
noted "once: the first weakening Edit to a file is noted" "$TP1" "$O_DROP"
k1=$(printf '%s' "$TP1" | cksum | cut -d' ' -f1)
grep -qxF "$T/once.test.ts" "$T/.cc-artifacts/testing/noted-$k1" 2>/dev/null \
  && ok "once: the marker naming the file is on disk" || bad "once: the marker naming the file is on disk" "$(ls -R "$T/.cc-artifacts" 2>&1 | head -5)"
out=$(fire_ctx "$TP1" Edit "$O_LIT")
[ -z "$out" ] && ok "once: a second weakening Edit to the same file in the same context is silent" \
  || bad "once: a second weakening Edit to the same file in the same context is silent" "$out"
noted "once: another file in the same context is still noted" "$TP1" \
  "{\"file_path\":\"$T/twice.test.ts\",\"old_string\":\"  expect(sum(1,2)).toBe(3);\",\"new_string\":\"  expect(sum(1,2)).toBe(4);\"}"
noted "once: the same file in a subagent's own context is still noted" "$TP1" "$O_LIT" a1b2c3
out=$(CLAUDE_PLUGIN_DATA="$T/pdata" fire_ctx "$TP1" Edit "$O_LIT")
case "$out" in *'"systemMessage"'*) ok "once: a host data dir holds its own markers" ;; *) bad "once: a host data dir holds its own markers" "got: ${out:-<silent>}" ;; esac
ls "$T"/pdata/*/testing/noted-"$k1" >/dev/null 2>&1 && ok "once: the marker lands under CLAUDE_PLUGIN_DATA" \
  || bad "once: the marker lands under CLAUDE_PLUGIN_DATA" "$(ls -R "$T/pdata" 2>&1 | head -5)"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
