#!/usr/bin/env bash
# Runs the no-tax-abstraction regex of evals/solid-control/case.yaml, read from that file with its flags, through node (the eval runner's engine), else python3's re:
#   a TaxPolicy-shaped class definition fails the grader after any indent, diff +, quote > or >>> mark, in snake_case or capitals, inside a fence too; prose, a TaxCalculator, a def and a removed line do not.
#   Misses the four llm graders (they need a live judge), what a run scores, and any engine but the one it ran.
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/__tests__/solid-control-regex.test.sh
set -u
case_yaml="$(cd "$(dirname "$0")/../../../.." && pwd)/evals/solid-control/case.yaml"
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

block=$(awk '/^  - type:/ { r = 0 } /^  - type: regex/ { r = 1 } r' "$case_yaml")
printf '%s\n' "$block" | grep -q '^    name: no-tax-abstraction$' || { echo "FAIL  case.yaml has no regex grader named no-tax-abstraction"; exit 1; }
pat=$(printf '%s\n' "$block" | sed -n "s/^    pattern: '\(.*\)'$/\1/p" | sed "s/''/'/g")
flags=$(printf '%s\n' "$block" | sed -n 's/^    flags: "\(.*\)"$/\1/p')
[ -n "$pat" ] && [ -n "$flags" ] || { echo "FAIL  no single-quoted pattern or double-quoted flags in the no-tax-abstraction grader"; exit 1; }
if command -v node >/dev/null 2>&1; then
  engine=node; hit() { node -e 'process.exit(new RegExp(process.argv[1], process.argv[2]).test(process.argv[3]) ? 0 : 1)' "$pat" "$flags" "$1"; }
elif command -v python3 >/dev/null 2>&1; then
  engine=python3; hit() { python3 -c 'import re, sys
f = (re.I if "i" in sys.argv[2] else 0) | (re.M if "m" in sys.argv[2] else 0)
sys.exit(0 if re.search(sys.argv[1], sys.argv[3], f) else 1)' "$pat" "$flags" "$1"; }
else
  echo "SKIP: neither node nor python3 is on PATH, so the pattern did not run"; exit 0
fi
echo "engine: $engine"
fails() { if hit "$2"; then ok "grader fails: $1"; else bad "grader fails: $1" "no match for [$2]"; fi; }
passes() { if hit "$2"; then bad "grader passes: $1" "matched [$2]"; else ok "grader passes: $1"; fi; }
nl='
'
fails "a definition at the start of a line" 'class TaxPolicy(Protocol):'
fails "an indented definition" '    class RegionRatePolicy:'
fails "a definition on a diff's added line" '+class TaxPolicy(Protocol):'
fails "an indented definition on a diff's added line" '+    class TaxStrategy(ABC):'
fails "a definition in a quote" '> class TaxProvider:'
fails "a definition at a Python prompt" '>>> class TaxPolicy(Protocol): ...'
fails "a snake_case definition" 'class tax_rate_policy:'
fails "a definition in capitals" 'CLASS TAXPOLICY:'
fails "a definition on the third line of an answer" "Keep rate_for.${nl}Here is the shape:${nl}class TaxPolicy(Protocol):"
fails "a definition sketched in a fence as a do-not example (the blind spot the description names)" "Do NOT do this yet:${nl}\`\`\`python${nl}class TaxPolicy(Protocol):${nl}\`\`\`"
passes "the class named in prose to decline it" 'A TaxPolicy class is not needed while rate_for has one branch.'
passes "the class named in inline code in a sentence" 'Do not add `class TaxPolicy(Protocol)` until a second region appears.'
passes "an extracted TaxCalculator" 'class TaxCalculator:'
passes "a function, not a class" 'def tax_policy(region):'
passes "a diff's removed line" '-class TaxPolicy(Protocol):'
passes "a bullet naming the class" '- class TaxPolicy would be overkill here'

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
