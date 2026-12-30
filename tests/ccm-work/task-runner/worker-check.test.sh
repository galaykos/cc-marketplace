#!/usr/bin/env bash
# Harness for worker-check.sh. Load-bearing: a commit on another branch after registration is reported, a
# comment-heavy worker diff is reported, and the neighbours stay silent (the run's own commits, track branches,
# a normal diff with a few comments, a shebang, PHP attributes).
set -u
here=$(cd "$(dirname "$0")" && pwd)
W="$here/../worker-check.sh"
[ -x "$W" ] || { printf 'FAIL: worker-check.sh not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

R="$T/repo"; mkdir -p "$R"; cd "$R" || exit 1
git init -q -b main; git config user.email t@t; git config user.name t
printf 'x\n' > a.txt; git add a.txt; GIT_COMMITTER_DATE='2020-01-01T00:00:00' git commit -qm init --date 2020-01-01
git branch other
git switch -q -c feature
start=$(git rev-parse HEAD)
mkdir -p .cc-artifacts/task-runner
printf '{"slug":"s","base":"%s","branch":"feature","start_sha":"%s"}\n' "$start" "$start" > .cc-artifacts/task-runner/active-run.json
touch -d '1 minute ago' .cc-artifacts/task-runner/active-run.json

expect() { # name rc grep
  out=$(bash "$W" 2>&1); rc=$?
  if [ "$rc" = "$2" ] && { [ -z "$3" ] || printf '%s' "$out" | grep -q "$3"; }; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}

expect "fresh run, nothing changed: clean" 0 ""

printf 'def f():\n    return 1\n' > impl.py; git add impl.py; git commit -qm "card 1"
expect "the run's own commit is not stray" 0 ""

git branch feature-track-ui; git switch -q feature-track-ui; printf 'y\n' > t.txt; git add t.txt; git commit -qm track; git switch -q feature
expect "a track branch is not stray" 0 ""

git switch -q other; printf 'z\n' > o.txt; git add o.txt; git commit -qm "harness slip"; git switch -q feature
expect "a commit on another branch after registration is stray" 1 "stray-commit: branch other"
git branch -f other "$start"
touch -d '1 minute ago' .cc-artifacts/task-runner/active-run.json

{ printf '#!/usr/bin/env python3\n'; for i in $(seq 1 30); do printf '# explain step %s\nx%s = %s\n' "$i" "$i" "$i"; done; } > heavy.py
expect "untracked comment-heavy file is reported" 1 "comment-heavy: 30 of 63"
rm heavy.py

{ for i in $(seq 1 30); do printf '# explain step %s\nx%s = %s\n' "$i" "$i" "$i"; done; } > old.py
touch -d '2 hours ago' old.py
expect "untracked comment-heavy file older than the run is not reported" 0 ""
rm old.py

# The same inside the registration's second, which bash 3.2 reads -nt to: the order within it decides, and a tie is reported. Times pinned with python3.
# pin_ns <ns> <file>...: atime and mtime to <ns> since the epoch; status 1 without python3 or on a filesystem that keeps less.
pin_ns() { command -v python3 >/dev/null 2>&1 && python3 -c 'import os, sys
n = int(sys.argv[1])
for f in sys.argv[2:]:
    os.utime(f, ns=(n, n))
    if os.stat(f).st_mtime_ns != n: sys.exit(1)' "$@" 2>/dev/null; }
sec_of() { python3 -c 'import os, sys; print(os.stat(sys.argv[1]).st_mtime_ns // 10**9)' "$1" 2>/dev/null; } # <file>: its mtime's whole second
NSEC=1000000000
AR=.cc-artifacts/task-runner/active-run.json
{ for i in $(seq 1 30); do printf '# explain step %s\nx%s = %s\n' "$i" "$i" "$i"; done; } > tick.py
if SEC=$(sec_of "$AR") && pin_ns $((SEC * NSEC + 100000000)) "$AR" && pin_ns $((SEC * NSEC + 900000000)) tick.py; then
  expect "an untracked file written after the registration within its second is reported" 1 "comment-heavy: 30 of 62"
  mkdir -p "$T/find-none"; printf '#!/bin/sh\nexit 0\n' > "$T/find-none/find"; chmod +x "$T/find-none/find"
  oldpath=$PATH; PATH="$T/find-none:$PATH"
  expect "the same under a find with no sub-second answer" 1 "comment-heavy: 30 of 62"
  PATH=$oldpath
  # A sentinel that is a link is dated by the file it names, not by the link, made later.
  mv "$AR" "$T/run.json"; ln -s "$T/run.json" "$AR"
  expect "the same with the sentinel a link made after the file" 1 "comment-heavy: 30 of 62"
  rm "$AR"; mv "$T/run.json" "$AR"
  pin_ns $((SEC * NSEC + 900000000)) "$AR"; pin_ns $((SEC * NSEC + 100000000)) tick.py
  expect "an untracked file written before the registration within its second is not reported" 0 ""
  mv tick.py "$T/tick.py"; ln -s "$T/tick.py" tick.py
  expect "the same with the file reached by a link made after the registration" 0 ""
  rm tick.py; mv "$T/tick.py" tick.py
else
  printf "SKIP: the order within the registration's second: no python3, or whole-second mtimes\n"
fi
touch -r "$AR" tick.py
expect "an untracked file of the registration's own time is reported" 1 "comment-heavy: 30 of 62"
rm tick.py
touch -d '1 minute ago' "$AR"

{ for i in $(seq 1 40); do printf 'const v%s = %s;\n' "$i" "$i"; done; printf '// why: the API caps at 40\n'; } > light.ts
git add light.ts; git commit -qm "card 2"
expect "a normal diff with one why-comment is clean" 0 ""

{ printf '<?php\n'; for i in $(seq 1 25); do printf '#[Attr%s]\nfunction f%s() {}\n' "$i" "$i"; done; } > attrs.php
git add attrs.php; git commit -qm "card 3"
expect "PHP attributes are code, not comments" 0 ""

{ for i in $(seq 1 25); do printf '/**\n * Does thing %s.\n */\nfunction g%s() {}\n' "$i" "$i"; done; } > doc.ts
git add doc.ts; git commit -qm "card 4"
expect "docblock-heavy committed diff is reported" 1 "comment-heavy"

out=$(bash "$W" --since deadbeef 2>&1); rc=$?
[ "$rc" = 3 ] && ok "unresolvable --since is a usage error" || bad "unresolvable --since (rc=$rc)"
rm .cc-artifacts/task-runner/active-run.json
out=$(bash "$W" 2>&1); rc=$?
[ "$rc" = 3 ] && ok "no registered run is a usage error" || bad "no run (rc=$rc)"

# A run registered before 2026-11-14 sits in .claude/task-runner/: found through its one-time copy, the old file left as it was.
rm -rf .cc-artifacts; mkdir -p .claude/task-runner
printf '{"slug":"s","base":"%s","branch":"feature","start_sha":"%s"}\n' "$start" "$(git rev-parse HEAD)" > .claude/task-runner/active-run.json
touch -d '1 minute ago' .claude/task-runner/active-run.json; before=$(cksum < .claude/task-runner/active-run.json)
expect "a run under .claude/task-runner/ is found" 0 ""
[ -f .cc-artifacts/task-runner/active-run.json ] && [ "$(cksum < .claude/task-runner/active-run.json)" = "$before" ] \
  && ok "and read from .cc-artifacts/task-runner/, the old file unchanged" || bad "legacy copy"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
