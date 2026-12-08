#!/usr/bin/env bash
# Drives scratch-ignore.sh: --check names an unignored scratch dir (exit 1), --apply
# writes one managed block that opens with .cc-artifacts/, ignores it and the legacy
# dirs older versions wrote, leaves tracked/state paths alone, keeps legacy plugin-data
# patterns and keeps home rows out, a second --apply does not duplicate, an empty repo
# and a non-repo exit 0, and a scratch dir whose tracked paths pass a pipe buffer reads tracked.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"; s="$here/scratch-ignore.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*"; exit 1; }

repo="$tmp/repo"; mkdir -p "$repo/brain" "$repo/.design-kit/decks" "$repo/.cc-artifacts/taskmaster/specs"; cd "$repo"
git init -q; git config user.email t@t; git config user.name t
echo "# map" > brain/INDEX.md; git add brain && git commit -q -m brain
echo "<html>" > .design-kit/decks/a.html
echo spec > .cc-artifacts/taskmaster/specs/a.md

set +e; out="$(bash "$s" --check)"; rc=$?; set -e
[ "$rc" -eq 1 ] || fail "--check should exit 1 with an unignored scratch dir (rc=$rc)"
grep -q "NEEDS IGNORE" <<<"$out" || fail "no NEEDS IGNORE row: $out"
grep -qE '^\.design-kit/ .*NEEDS IGNORE' <<<"$out" || fail ".design-kit/ not named: $out"
grep -qE '^\.cc-artifacts/ .*NEEDS IGNORE' <<<"$out" || fail ".cc-artifacts/ not named: $out"
grep -qE '^brain/ .*state.*left to you' <<<"$out" || fail "brain/ should be left to you: $out"
grep -q '^~/' <<<"$out" && fail "home row reported by --check: $out"

bash "$s" --apply >/dev/null
[ -f .gitignore ] || fail "no .gitignore written"
git check-ignore -q .design-kit/decks/a.html || fail ".design-kit not ignored after --apply"
git check-ignore -q __design-kit__/x.html || fail "cleaned pattern should be in the block too"
git check-ignore -q .claude/skill-router/x || fail "legacy plugin-data pattern not in the block"
git check-ignore -q .cc-artifacts/taskmaster/specs/a.md || fail ".cc-artifacts/ not ignored after --apply"
[ "$(sed -n '/cc-plugins-marketplace scratch (managed/{n;p;}' .gitignore)" = ".cc-artifacts/" ] || fail ".cc-artifacts/ is not the block's first pattern"
grep -qx '\.cc-artifacts/code-review/rv/' .gitignore || fail "code-review's current rv/ row is not in the block"
mkdir -p .cc-artifacts/code-review/rv && echo x > .cc-artifacts/code-review/rv/arch-1111111.md
out="$(bash "$s" --check)"
grep -qE '^\.cc-artifacts/code-review/rv/ +cleaned +on-disk=yes ignored=yes .*ignored$' <<<"$out" || fail "an rv/ holding arch-<tip>.md is not reported cleaned and ignored: $out"
for p in .claude/hindsight/x .claude/code-architecture/x .claude/security/x .claude/secret-scanning/x .craft-layer/x taskmaster-docs/x; do
  git check-ignore -q "$p" || fail "legacy dir $p not in the block"
done
grep -q '^~/' .gitignore && fail "home row leaked into .gitignore"
grep -q '^brain/$' .gitignore && fail "brain/ (state) must not be in the block"
grep -q '^design-system/$' .gitignore && fail "design-system/ (state) must not be in the block"
grep -q '^research/$' .gitignore && fail "research/ (state) must not be in the block"
[ "$(grep -c 'cc-plugins-marketplace scratch (managed' .gitignore)" -eq 1 ] || fail "block header count"
bash "$s" --check >/dev/null || fail "--check should pass after --apply"

bash "$s" --apply >/dev/null
[ "$(grep -c 'cc-plugins-marketplace scratch (managed' .gitignore)" -eq 1 ] || fail "second --apply duplicated the block"
[ "$(grep -c '^\.design-kit/$' .gitignore)" -eq 1 ] || fail "pattern duplicated"

# a tracked scratch path is warned about, never added
mkdir -p taskmaster-docs && echo spec > taskmaster-docs/spec.md && git add -f taskmaster-docs && git commit -q -m spec
out="$(bash "$s" --apply)"
grep -q "WARN taskmaster-docs/ has tracked files" <<<"$out" || fail "tracked scratch should warn: $out"
grep -q '^taskmaster-docs/$' .gitignore && fail "tracked path must not enter the block"

# user lines outside the block survive a rewrite
echo "node_modules/" >> .gitignore; bash "$s" --apply >/dev/null
grep -q '^node_modules/$' .gitignore || fail "user line lost on rewrite"

empty="$tmp/empty"; mkdir -p "$empty"; cd "$empty"; git init -q
out="$(bash "$s" --check)"; grep -q "clean" <<<"$out" || fail "empty repo should be clean: $out"

nongit="$tmp/nongit"; mkdir -p "$nongit"; cd "$nongit"
out="$(bash "$s" --check)"; grep -q "not a git repository" <<<"$out" || fail "non-repo: $out"

# The pipefail race (git-workflow 0.17.3): `git ls-files -- <pattern> | head -1` under pipefail. head stopped after one line, git died of
# SIGPIPE writing the rest, and the script exited 141 with no row. 1,000 tracked paths of ~210 bytes (210 KiB, past twice the 64 KiB
# pipe buffer of Linux and macOS) under one scratch pattern fail every old run.
big="$tmp/big"; mkdir -p "$big/.design-kit/decks"; cd "$big"; git init -q
long=$(printf '%0180d' 0); ( cd .design-kit/decks && seq -w 1 1000 | sed "s/$/-$long.html/" | xargs touch )
git add -f .design-kit
set +e; out="$(bash "$s" --check)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "a scratch dir with 210 KiB of tracked paths: --check should exit 0 (rc=$rc): $(printf '%s' "$out" | tail -n 3)"
grep -qE '^\.design-kit/ .*tracked=yes .*TRACKED — not touched' <<<"$out" || fail "a scratch dir with 210 KiB of tracked paths is not reported tracked: $out"

# every inventory row has five tab-separated fields, a known kind and location, and
# a pattern starting ~/ exactly when its location is home
grep -qE '^\.cc-artifacts/code-review/rv/	code-review	cleaned	project	' "$here/../skills/branch-completion/references/marketplace-scratch.tsv" \
  || fail "no current row for code-review's .cc-artifacts/code-review/rv/ (the legacy .claude/code-review/ row is not it)"
grep -qE '^\.claude/code-review/	' "$here/../skills/branch-completion/references/marketplace-scratch.tsv" || fail "the legacy .claude/code-review/ row is gone"

awk -F'\t' '!/^#/ && NF {if (NF!=5 || $3!~/^(scratch|cleaned|state)$/ || $4!~/^(project|plugin-data|home)$/ || ($4=="home") != ($1~/^~\//)) {print "bad row: " $0; bad=1}} END {exit bad}' \
  "$here/../skills/branch-completion/references/marketplace-scratch.tsv" || fail "inventory shape"
echo "PASS scratch-ignore.test.sh"
