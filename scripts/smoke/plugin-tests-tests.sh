#!/usr/bin/env bash
# plugin-tests-tests.sh — drives scripts/plugin-tests.sh on a scratch repo: a green, a red, an untracked and a missing harness, the paths, shards and weights that select them, tests/all, and what the view links.
# Misses: the real plugins and harnesses (plugin-tests.sh itself stops on a NAMES row that does not fit them); bash 3.2, unless this runs under it.
set -u
cd "$(dirname "$0")/../.." || exit 2
for tool in git jq; do command -v "$tool" > /dev/null 2>&1 || { echo "FAIL: $tool not on PATH"; exit 1; }; done
T=$(mktemp -d) || exit 2
trap 'rm -rf "${T:?}"' EXIT
fails=0
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: want [$2], got [$3]"; fails=$((fails + 1)); fi; }
put() { mkdir -p "${1%/*}" && printf '%s\n' "$2" > "$1"; }

r=$T/repo code=$T/repo/plugins/ccm-code sec=tests/ccm-code/security
mkdir -p "$r/scripts" "$T/tmp" && cp scripts/plugin-tests.sh "$r/scripts/" || exit 2
for f in agents/security-engineer.md commands/security-audit.md skills/api-auth/SKILL.md skills/threat-modeling/SKILL.md \
  skills/security-review/SKILL.md skills/security-review/references/data-privacy/guide.md parts/security/hooks/scan.sh parts/extra/hooks/x.sh; do
  put "$code/$f" "$f"
done
put "$r/plugins/ccm-guard/parts/plugin-updater/hooks/accept.sh" lent
put "$r/plugins/ccm-updater/parts/plugin-updater/hooks/start.sh" own
put "$r/plugins/ccm-updater/skills/update-plugins/SKILL.md" own
put "$r/plugins/old/skills/x/SKILL.md" old
root='${CLAUDE_PLUGIN_ROOT}'
jq -n --arg r "$root" '
  def run($part; $file): {type: "command", command: "CLAUDE_PLUGIN_ROOT=\"\($r)/parts/\($part)\" \"\($r)/parts/\($part)/hooks/\($file)\"", timeout: 5};
  {hooks: {PreToolUse: [{matcher: "Bash", hooks: [run("security"; "scan.sh")]}, {hooks: [run("extra"; "x.sh")]}], Stop: [{hooks: [run("extra"; "x.sh")]}]}}' > "$T/hooks.json" \
  && mkdir -p "$code/hooks" && cp "$T/hooks.json" "$code/hooks/" || exit 2
put "$r/$sec/green.test.sh" 'echo ran-green'
put "$r/$sec/red.test.sh" ': > "$(dirname "$0")/../../planted" && echo ran-red; exit 3'
put "$r/$sec/gone.test.sh" 'echo ran-gone'
put "$r/tests/all/fixes/view.test.sh" 'cat > /dev/null; echo ran-all; [ "$PWD" = "$VIEW" ] && [ "$0" = "$VIEW/tests/all/fixes/view.test.sh" ] && [ -f "$VIEW/ccm-code/commands/security-audit.md" ]'
(cd "$r" && git init -q && git add -A) || exit 2
put "$r/$sec/new.test.sh" 'echo ran-new'

run() { out=$(cd "$r" && TMPDIR=$T/tmp bash scripts/plugin-tests.sh "$@" 2>&1); rc=$?; }
last() { printf '%s\n' "$out" | tail -n 1; }
ran() { printf '%s\n' "$out" | sed -n 's/^ran-//p' | tr '\n' ' '; }

run; check 'a red harness is reported by path and exit code, and the run exits 1' "1|  $sec/red.test.sh: exit 3|plugin-tests: 5 harnesses, 1 red" "$rc|$(printf '%s\n' "$out" | tail -n 2 | tr '\n' '|' | sed 's/|$//')"
check 'a first harness that reads stdin leaves the rest their turn, the untracked one runs too, and each prints its output' 'all gone green new red ' "$(ran)"
check 'a harness that writes into its plugin leaves the repo as it was, and the scratch folder is gone' "$sec/new.test.sh" "$(cd "$r" && git diff --name-only; git ls-files -o; ls -A "$T/tmp")"
run "$sec/green.test.sh" tests/all/ tests/all/fixes; check 'paths select a file and a folder, one harness once, and a green run exits 0' '0|all green |plugin-tests: 2 harnesses, 0 red' "$rc|$(ran)|$(last)"
put "$r/$sec/slow.test.sh" 'echo ran-slow; sleep 30'
PLUGIN_TESTS_LIMIT=1 run "$sec/slow.test.sh" "$sec/green.test.sh"
check 'a harness past the time limit is red and named, and the next one runs' "1|green slow |  $sec/slow.test.sh: exit 124, ended after 1 s|plugin-tests: 2 harnesses, 1 red" "$rc|$(ran)|$(printf '%s\n' "$out" | tail -n 2 | tr '\n' '|' | sed 's/|$//')"
rm "$r/$sec/slow.test.sh"
run "$sec/gree"; check 'a path that names no harness exits 2' "2|plugin-tests: no harness at $sec/gree" "$rc|$out"

rm "$r/$sec/gone.test.sh"
for how in '' --list "$sec/green.test.sh"; do
  run $how; check "a tracked harness missing from disk stops the run although as many are found (${how:-no argument})" "2||$sec/gone.test.sh" "$rc|$(ran)|$(last)"
done
(cd "$r" && git rm -q --cached "$sec/gone.test.sh") || exit 2

printf '9 %s\n1 %s\n' "$sec/red.test.sh" "$sec/green.test.sh" > "$T/weights"
run --list --weights "$T/weights" --shard 0/2; check 'the heaviest harness has a shard to itself' "0|$sec/red.test.sh" "$rc|$out"
run --list --weights "$T/weights" --shard 1/2; check 'the other shard holds the rest, and --list runs none' "0|tests/all/fixes/view.test.sh $sec/green.test.sh $sec/new.test.sh" "$rc|$(printf '%s\n' "$out" | tr '\n' ' ' | sed 's/ $//')"
run --shard 1/2 --weights "$T/weights"; check 'a shard runs what it lists' '0|plugin-tests: 3 harnesses, 0 red' "$rc|$(last)"
run --shard 8/9; check 'a shard that holds no harness exits 2' '2|plugin-tests: shard 8/9 holds no harness' "$rc|$out"
run --shard 2/2; check 'a shard beyond the count exits 2' 2 "$rc"
run --weights "$T/none"; check 'a weights file that is not there exits 2' "2|plugin-tests: no weights file $T/none" "$rc|$(last)"
eval "$(sed -n '/^pick() {$/,/^}$/p' scripts/plugin-tests.sh)"
got=$(shard=0 count=2 weights='3 b'; for l in 'a b c d e' 'e c a d b'; do printf '%s\n' $l | pick | tr '\n' ' '; done)
check 'the order the harnesses come in does not change a shard' 'b e b e ' "$got"
if grep -qix 'en_US[.]utf-\{0,1\}8' <<< "$(locale -a 2> /dev/null)"; then
  put "$r/$sec/B.test.sh" 'echo ran-B'; put "$r/$sec/a.test.sh" 'echo ran-a'
  LC_ALL=C run --list --shard 0/2; want=$out
  LC_ALL=en_US.UTF-8 run --list --shard 0/2; check 'a shard holds the same harnesses in the C and the en_US.UTF-8 locale' "0|$want" "$rc|$out"
  rm "$r/$sec/B.test.sh" "$r/$sec/a.test.sh"
else
  echo 'SKIP a shard in the C and the en_US.UTF-8 locale (no en_US.UTF-8 here)'
fi

run --view "$T/view"; v=$T/view
check '--view builds the view and runs nothing' '0|' "$rc|$(ran)"
check '--view lists each harness with its place in the view' "$v/ccm-code/parts/security/scripts/__tests__/green.test.sh ran-green" "$(p=$(awk -F '\t' -v t="$sec/green.test.sh" '$1 == t { print $2 }' "$v/.harnesses"); printf '%s %s' "$p" "$(bash "$p")")"
check 'a renamed command and a skill that became a guide are found under their old names' 'commands/security-audit.md skills/security-review/references/data-privacy/guide.md ' \
  "$(cat "$v/plugins/security/commands/review.md" "$v/ccm-code/plugins/security/skills/data-privacy/guide.md" 2>&1 | tr '\n' ' ')"
check "a part's hooks.json holds its own entries as an old plugin wrote them" \
  '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"\"'"$root"'/hooks/scan.sh\"","timeout":5}]}]}}' "$(jq -c . "$v/plugins/security/hooks/hooks.json" 2>&1)"
check 'plugins/ holds the parts, plugin-updater the one of ccm-updater, and no old plugin' 'extra plugin-updater security |start.sh' "$(ls "$v/plugins" | tr '\n' ' ')|$(ls "$v/plugins/plugin-updater/hooks")"
check 'scripts/ and templates/ lead to the repo' "$(cd "$r" && pwd -P)/scripts" "$(cd "$v/ccm-code/scripts" && pwd -P)"
run --view "$T/view"; check '--view refuses a folder that holds something' "2|plugin-tests: --view wants a new or empty folder: $T/view" "$rc|$out"
run --view plugins/view; check '--view refuses a folder under plugins/' '2|no' "$rc|$([ -e "$r/plugins/view" ] && echo yes || echo no)"

mv "$code/commands/security-audit.md" "$code/commands/other.md" || exit 2
run "$sec/green.test.sh"; check 'a NAMES row whose file is gone exits 2 with the row and runs nothing' '2||plugin-tests: NAMES has review of ccm-code/security at commands/security-audit.md, which is not in ccm-code: correct its row' "$rc|$(ran)|$(last)"
mv "$code/commands/other.md" "$code/commands/security-audit.md" || exit 2
put "$r/tests/ccm-code/loose.test.sh" 'echo ran-loose'
run; check 'a harness outside a part folder exits 2 instead of being left out' '2||tests/ccm-code/loose.test.sh' "$rc|$(ran)|$(last)"

echo "plugin-tests-tests: $fails failed"
[ "$fails" -eq 0 ]
