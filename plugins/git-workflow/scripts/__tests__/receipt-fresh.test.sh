#!/usr/bin/env bash
# Drives receipt-fresh.sh on receipts written here with the reader's own digest: fresh only for a passing check at this HEAD on this tree with
# task-runner's log; stale for every other HEAD, tree, exit, command, log or file shape; an older .claude/task-runner/ receipt read only while
# the .cc-artifacts/ one is absent. Every git command runs in a scratch repo that is its own root.
set -u
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
here="$(cd "$(dirname "$0")/.." && pwd)" || exit 1; s="$here/receipt-fresh.sh"
command -v jq >/dev/null 2>&1 || { echo "FAIL: jq not found"; exit 1; }
tmp=$(mktemp -d) || { echo "FAIL: mktemp -d failed"; exit 1; }
tmp=$(cd "$tmp" && pwd -P) || exit 1
trap 'rm -rf "$tmp"' EXIT
export GIT_CEILING_DIRECTORIES="$tmp"
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }
# expect <label> <want-rc> <want-line-regex> <args...> — runs the reader from the current directory.
expect() {
  local label="$1" want="$2" re="$3" out rc; shift 3
  out=$(bash "$s" "$@" 2>&1); rc=$?
  if [ "$rc" = "$want" ] && grep -qE "$re" <<<"$out"; then ok; else bad "$label" "rc=$rc out=$out"; fi
}

eval "$(sed -n '/^tree_digest() {$/,/^}$/p' "$s")"
declare -F tree_digest >/dev/null || { echo "FAIL: no tree_digest in $s"; exit 1; }
# B is task-runner's state dir; like task-runner, it holds a .gitignore of `*`. Before 2026-11-14 it was .claude/task-runner.
B=.cc-artifacts/task-runner; R=$B/receipt.json
# receipt [<exit>] [<log>] — a version-1 receipt for HEAD and the tree as it is now, holding one suite check and its log.
receipt() {
  local h; h=$(git rev-parse HEAD) || exit 1
  local log="$B/receipts/suite-${h:0:12}.txt"
  mkdir -p "$B/receipts" && printf '*\n' > "$B/.gitignore" && printf '$ make test\nexit %s\n' "${1:-0}" > "$log"
  jq -n --arg h "$h" --arg t "$(ROOT=$repo tree_digest)" --arg l "${2-$log}" --argjson e "${1:-0}" --arg c "make test" \
    '{version:1, head:$h, tree:$t, checks:{suite:{cmd:$c, exit:$e, log:$l, at:"2026-10-26T00:00:00Z"}}}' > "$R"
}
edit() { jq "$1" "$R" > "$R.t" && mv "$R.t" "$R"; }

expect "no --name is a usage error" 2 'usage error: need --name' --root "$tmp"
expect "an unknown argument is a usage error" 2 'usage error: unknown argument' --name suite --bogus
expect "a --name with path characters is a usage error" 2 'usage error: --name takes' --name ../x

nongit="$tmp/nongit"; mkdir -p "$nongit" || exit 1; cd "$nongit" || exit 1
expect "outside a git repository" 1 '^stale: not inside a git repository$' --name suite

repo="$tmp/repo"; mkdir -p "$repo" || exit 1; cd "$repo" || exit 1
git init -q || exit 1
[ "$(git rev-parse --show-toplevel)" = "$repo" ] || { echo "FAIL: scratch repo is not its own root"; exit 1; }
git config user.email t@t; git config user.name t; git config commit.gpgsign false
expect "a repository with no commit" 1 '^stale: the repository has no commit yet$' --name suite
echo one > a.txt; mkdir -p src; echo x > src/b.txt; echo x > src/c.txt; echo .env > .gitignore
git add -A && git commit -q -m one || exit 1
expect "no receipt" 1 '^stale: no receipt at \.cc-artifacts/task-runner/receipt\.json$' --name suite

receipt
h=$(git rev-parse HEAD)
expect "clean tree, passing check" 0 "^fresh: suite passed at ${h:0:7} \(make test\), log \.cc-artifacts/task-runner/receipts/suite-${h:0:12}\.txt$" --name suite
expect "the expected command" 0 '^fresh: ' --name suite --cmd "make test"
expect "another command" 1 '^stale: recorded command differs: make test$' --name suite --cmd "make check"
expect "run from a subdirectory" 0 '^fresh: ' --name suite --root src
cd src || exit 1; expect "cwd in a subdirectory" 0 '^fresh: ' --name suite; cd .. || exit 1
cd "$tmp" || exit 1; expect "--root from outside" 0 '^fresh: ' --name suite --root "$repo"; cd "$repo" || exit 1
expect "a check the receipt does not hold" 1 '^stale: the receipt has no lint check$' --name lint

mkdir -p .claude/other; echo scratch > .claude/other/x.txt
expect "untracked file under .claude/" 0 '^fresh: ' --name suite
mkdir -p taskmaster-docs; echo spec > taskmaster-docs/spec.md
expect "untracked file under taskmaster-docs/" 0 '^fresh: ' --name suite
mkdir -p .cc-artifacts/taskmaster/specs; echo spec > .cc-artifacts/taskmaster/specs/a.md
expect "untracked file under .cc-artifacts/" 0 '^fresh: ' --name suite
rm -rf .claude/other taskmaster-docs .cc-artifacts/taskmaster
mkdir -p .claude/skills/x; echo skill > .claude/skills/x/SKILL.md
expect "untracked project skill" 1 '^stale: files changed since the check ran$' --name suite
rm -rf .claude/skills

echo two >> a.txt
expect "edited tracked file" 1 '^stale: files changed since the check ran$' --name suite
git add a.txt
expect "staged change" 1 '^stale: files changed since the check ran$' --name suite
git reset -q --hard || exit 1
echo new > new.txt
expect "new untracked file" 1 '^stale: files changed since the check ran$' --name suite
receipt; chmod +x new.txt
expect "untracked file made executable" 1 '^stale: files changed since the check ran$' --name suite
rm new.txt; receipt
echo A=1 > .env; receipt; echo A=2 > .env
expect "ignored root .env edited" 1 '^stale: files changed since the check ran$' --name suite
rm .env; receipt
mkdir -p .claudex; echo new > .claudex/new.txt
expect "untracked file under a name that only starts with .claude" 1 '^stale: files changed' --name suite
rm -rf .claudex
ln -s src/b.txt link; receipt
expect "untracked symlink, unchanged" 0 '^fresh: ' --name suite
ln -sfn src/c.txt link
expect "untracked symlink pointed at a file with the same content" 1 '^stale: files changed since the check ran$' --name suite
rm link; receipt
git rm -q src/b.txt
expect "deleted tracked file" 1 '^stale: files changed since the check ran$' --name suite
git reset -q --hard || exit 1
chmod +x a.txt
expect "mode change" 1 '^stale: files changed since the check ran$' --name suite
chmod -x a.txt
expect "tree restored reads fresh again" 0 '^fresh: ' --name suite

git commit -q --allow-empty -m two || exit 1
expect "new commit" 1 "^stale: the receipt is for another commit, not HEAD $(git rev-parse HEAD | cut -c1-7)$" --name suite
receipt
git checkout -q HEAD~1 || exit 1
expect "other HEAD" 1 '^stale: the receipt is for another commit' --name suite
git checkout -q - || exit 1
expect "back on the receipt's HEAD" 0 '^fresh: ' --name suite
h=$(git rev-parse HEAD)

receipt 1
expect "failed check" 1 '^stale: suite exited 1$' --name suite
receipt; rm "$B"/receipts/*.txt
expect "missing log" 1 '^stale: the suite log file is missing' --name suite
receipt; echo appended >> "$B/receipts/suite-${h:0:12}.txt"
expect "log not ending with exit 0" 1 '^stale: the suite log does not end with exit 0' --name suite
receipt 0 "$B/receipts/other.txt"; cp "$B/receipts/suite-${h:0:12}.txt" "$B/receipts/other.txt"
expect "log at another path" 1 '^stale: the suite log is not the one task-runner writes' --name suite
receipt 0 ""
expect "empty log path" 1 '^stale: the suite log is not the one task-runner writes' --name suite

receipt; edit '.checks.suite.cmd = "make\ntest"'
expect "a command holding a newline prints on one line" 0 "^fresh: suite passed at ${h:0:7} \(make test\), log " --name suite
receipt; edit '.checks.suite.replaced = {cmd: "make\ntset", exit: 2, why: "a typo"}'
expect "a run recorded with --replaces-failed says so, as check-receipt.sh check does" 0 "^fresh: suite passed at ${h:0:7} \(make test\), log [^ ]*\.txt; it replaced the failed run of make tset \(exit 2\): a typo$" --name suite
# check-receipt.sh beside this plugin in a checkout: the words are its own, read from the same jq program.
cr="$here/../../task-runner/scripts/check-receipt.sh"
if [ -f "$cr" ]; then
  if [ -n "$(grep -F 'gone=$(field ' "$s")" ] && [ "$(sed -n 's/^ *\(gone=$(field .*\)/\1/p' "$s")" = "$(sed -n 's/^ *\(gone=$(field .*\)/\1/p' "$cr")" ]; then ok; else
    bad "the replaced-run words are check-receipt.sh's" "$(grep -F 'gone=$(field ' "$s" "$cr")"; fi
fi
receipt; edit 'del(.checks.suite.cmd)'
expect "check with no command" 1 'records no command$' --name suite
receipt; edit '.checks.suite.exit = "0"'
expect "exit as a string" 1 '^stale: suite exited "0"$' --name suite
receipt; edit '.version = 2'
expect "unknown version" 1 'cannot be read as a receipt$' --name suite
receipt; edit 'del(.tree)'
expect "no tree field" 1 'cannot be read as a receipt$' --name suite
printf '{"version":1,' > "$R"
expect "truncated JSON" 1 'cannot be read as a receipt$' --name suite
: > "$R"
expect "empty receipt" 1 'cannot be read as a receipt$' --name suite
echo '[1,2]' > "$R"
expect "a JSON array" 1 'cannot be read as a receipt$' --name suite

# A task-runner from before 2026-11-14 wrote .claude/task-runner/: read only while the new receipt is absent, never written.
rm -rf .cc-artifacts; B=.claude/task-runner; R=$B/receipt.json; receipt
legacy_sum=$(cat "$R" "$B/receipts/suite-${h:0:12}.txt" | cksum)
expect "an old-only receipt is read, with its own log" 0 "^fresh: suite passed at ${h:0:7} \(make test\), log \.claude/task-runner/receipts/suite-${h:0:12}\.txt$" --name suite
if [ "$(cat "$R" "$B/receipts/suite-${h:0:12}.txt" | cksum)" = "$legacy_sum" ] && [ ! -e .cc-artifacts ]; then ok; else
  bad "the old receipt stays untouched and nothing is written to .cc-artifacts/" "$(ls -A)"; fi
B=.cc-artifacts/task-runner; R=$B/receipt.json; receipt 1
expect "a new receipt wins over an old passing one" 1 '^stale: suite exited 1$' --name suite
# task-runner copies the old dir across once; the copied receipt still names its log under .claude/task-runner/.
cp .claude/task-runner/receipt.json "$R"
expect "a copied receipt naming its log under .claude/ reads fresh" 0 "^fresh: suite passed at ${h:0:7} \(make test\), log \.claude/task-runner/receipts/suite-${h:0:12}\.txt$" --name suite

echo "receipt-fresh.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
