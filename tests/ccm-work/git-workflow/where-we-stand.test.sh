#!/usr/bin/env bash
# where-we-stand.test.sh — builds throwaway repositories (origin, a stacked branch, a stash, other worktrees, uncommitted TEMP code, an untracked
#   migration, a squash merge, a conflict) with fake gh on PATH, and asserts what scripts/where-we-stand.sh names, its merge order and its exit codes.
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/scripts/where-we-stand.sh
set -u
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
here=$(cd "$(dirname "$0")" && pwd)
S="$here/../where-we-stand.sh"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
WS=$(cd "$(mktemp -d)" && pwd -P); trap 'rm -rf "$WS"' EXIT
pass=0; fail=0
ok()  { pass=$((pass + 1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }
has() { case "$OUT" in *"$2"*) ok "$1" ;; *) bad "$1" "missing: $2" ;; esac; }
hasnt() { case "$OUT" in *"$2"*) bad "$1" "present: $2" ;; *) ok "$1" ;; esac; }
exits() { [ "$rc" = "$2" ] && ok "$1" || bad "$1" "exit $rc"; }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_NOSYSTEM=1
export HOME="$WS/home"; mkdir -p "$HOME"
fakegh() { mkdir -p "$WS/$1"; cat > "$WS/$1/gh"; chmod +x "$WS/$1/gh"; }

# Two open PRs, #13 stacked on #12; #12 has a failing check.
fakegh bin <<'EOF'
#!/bin/sh
case "$*" in
  "auth status"*) exit 0 ;;
  *"pr list"*) printf '%s\n' '[{"number":13,"title":"m2","headRefName":"feature/m2","baseRefName":"feature/m1","isDraft":false},{"number":12,"title":"m1","headRefName":"feature/m1","baseRefName":"main","isDraft":false}]' ;;
  "pr checks 12"*) printf 'tests\tfail\t2m\turl\nlint\tpass\t1m\turl\n'; exit 1 ;;
  "pr checks 13"*) printf 'tests\tpass\t2m\turl\n' ;;
esac
EOF
fakegh bin-empty <<'EOF'
#!/bin/sh
case "$*" in "auth status"*) exit 0 ;; *"pr list"*) echo "[]" ;; esac
EOF
fakegh bin-out <<'EOF'
#!/bin/sh
exit 1
EOF
fakegh bin-err <<'EOF'
#!/bin/sh
case "$*" in "auth status"*) exit 0 ;; esac
exit 1
EOF
fakegh bin-flat <<'EOF'
#!/bin/sh
case "$*" in
  "auth status"*) exit 0 ;;
  *"pr list"*) printf '%s\n' '[{"number":21,"title":"a","headRefName":"a","baseRefName":"main","isDraft":false},{"number":22,"title":"b","headRefName":"b","baseRefName":"main","isDraft":true},{"number":23,"title":"c","headRefName":"c","baseRefName":"old/m1","isDraft":false}]' ;;
esac
EOF

R="$WS/repo"
git init -q --bare "$WS/origin.git"
git init -q -b main "$R" && cd "$R" && git remote add origin "$WS/origin.git"
git config diff.noprefix true
printf 'a\n' > a.txt && git add -A && git commit -qm init && git push -q -u origin main 2>/dev/null
git checkout -qb feature/m1 && printf 'm1\n' > m1.txt && git add -A && git commit -qm m1 && git push -q -u origin feature/m1 2>/dev/null
git checkout -qb feature/m2 && printf 'm2\n' > m2.txt && git add -A && git commit -qm m2 && git push -q -u origin feature/m2 2>/dev/null
printf 'more\n' >> m2.txt && git add -A && git commit -qm "m2 more"
git branch -q spike feature/m1 && git worktree add -q "$WS/spike" spike && ( cd "$WS/spike" && printf 's\n' > s.txt && git add -A && git commit -qm spike )
git branch -q tool-wt main && git worktree add -q "$WS/.claude/worktrees/tool" tool-wt
printf 'wip\n' >> a.txt && git stash push -q -m "wip a"
printf 'a\n\n// TEMP: fake 250 deposit for local testing\ndd($y);\n' > a.txt
printf 'TEMPLATES_DIR=views\n' > settings.ini
printf 'console.log(1)\n' > 'n#1.js'
mkdir -p database/migrations && printf 'x\n' > database/migrations/2026_add_runs.php

OUT=$(PATH="$WS/bin:$PATH" bash "$S" 2>&1); rc=$?
exits "something open exits 1" 1
has "names the unpushed commit" "1 unpushed commit(s) on feature/m2"
has "names the branch it is stacked on" "builds on feature/m1, which is not merged into origin/main"
has "lists the modified file" "modified: a.txt"
has "names an untracked migration" "untracked, a migration not in git: database/migrations/2026_add_runs.php"
has "quotes a TEMP marker with its line, counting a blank added line" "a.txt:3:// TEMP: fake 250 deposit"
has "a marker at column 1 is found, with diff.noprefix set" 'a.txt:4:dd($y);'
has "an untracked name with # is scanned" "n#1.js:1:console.log(1)"
hasnt "a marker inside a longer word is not one" "settings.ini:1"
has "names the stash" "wip a"
has "names the other worktree and its unmerged commits" "$WS/spike on spike: 0 uncommitted path(s), 2 commit(s) not on origin/main"
has "a worktree another tool made is reported, not cleaned" "$WS/.claude/worktrees/tool on tool-wt: 0 uncommitted path(s), 0 commit(s) not on origin/main; made by a tool"
has "lists an unmerged branch with no upstream" "spike: 2 commit(s) not on origin/main, no upstream"
has "orders stacked PRs base first" "merge order: #12 then #13"
has "says the stacked PR merges after its base" "#13 m2 (feature/m2 -> feature/m1, stacked on feature/m1: merge after it)"
has "names the failing check" "failing checks on #12"

# Run from the linked worktree, the main checkout is not a leftover.
OUT=$(cd "$WS/spike" && PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
has "the main checkout is named as such" "$R on feature/m2: the main checkout"
has "from a linked worktree only the other linked one counts" "  - 1 other worktree(s)"

# gh signed out, or unable to list: said, and never read as no PRs.
OUT=$(PATH="$WS/bin-out:$PATH" bash "$S" 2>&1)
has "signed out, the PR section says it did not check" "not checked: gh is not installed or not signed in"
hasnt "signed out, no PR is reported" "merge order"
OUT=$(PATH="$WS/bin-err:$PATH" bash "$S" 2>&1)
has "a failed PR listing is not read as no PRs" "not checked: gh could not list pull requests"

# PRs on the default branch have no order between them; a PR on a base nobody heads is lost.
OUT=$(PATH="$WS/bin-flat:$PATH" bash "$S" 2>&1)
has "PRs on the default branch are not ordered" "3 open PR(s) of yours, none stacked"
hasnt "no merge order without a stack" "merge order"
has "a draft says so" "#22 b (b -> main); draft"
has "a PR on a base no open PR heads says to retarget" "#23 c (c -> old/m1, base old/m1 is not main and heads none of your open PRs"
has "and is left over" "#23 targets old/m1, not main"

# A clean, pushed, merged repository has nothing left; signed out, it says PRs went unchecked.
C="$WS/clean"; git init -q --bare "$WS/c.git"; git init -q -b main "$C" && cd "$C" && git remote add origin "$WS/c.git"
printf 'a\n' > a.txt && git add -A && git commit -qm init && git push -q -u origin main 2>/dev/null
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1); rc=$?
exits "a clean repository exits 0" 0
has "a clean repository says nothing is left" "nothing: clean tree, everything pushed"
OUT=$(PATH="$WS/bin-out:$PATH" bash "$S" 2>&1); rc=$?
exits "clean but signed out exits 1" 1
has "clean but signed out says PRs went unchecked" "  - pull requests not checked"

# A branch pushed without -u is not "never pushed"; one whose upstream was deleted says so.
git checkout -qb nou && git push -q origin nou 2>/dev/null
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
has "pushed without an upstream" "nou: pushed to origin/nou, no upstream set; 0 commit(s) not on it"
hasnt "is not called never pushed" "never pushed"
git branch -q --set-upstream-to=origin/nou && git push -q origin --delete nou 2>/dev/null && git fetch -q --prune
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
has "an upstream deleted on the remote says so" "nou: its upstream is gone (deleted on the remote)"

# Linked worktree from inside, clean and pushed: nothing left.
git checkout -q main && git branch -q -D nou && git branch -q feat && git push -q -u origin feat 2>/dev/null && git worktree add -q "$WS/cwt" feat
OUT=$(cd "$WS/cwt" && PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1); rc=$?
exits "a clean linked worktree exits 0" 0
git worktree remove "$WS/cwt" && git branch -q -D feat && git push -q origin --delete feat 2>/dev/null

# A branch squash-merged on the remote, fetched but not pulled, is not left over.
git checkout -qb sq && printf '1\n' > s1 && git add -A && git commit -qm s1 && printf '2\n' > s2 && git add -A && git commit -qm s2 && git push -q -u origin sq 2>/dev/null
git clone -q -b main "$WS/c.git" "$WS/other" && ( cd "$WS/other" && git merge -q --squash origin/sq >/dev/null 2>&1 && git commit -qm "squash sq" && git push -q origin main 2>/dev/null )
git checkout -q main && git fetch -q
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
hasnt "a squash-merged branch is not an unmerged branch" "  sq: "
has "a stale local main reads behind, not the branch unmerged" "main is 1 commit(s) behind origin/main"

# A merge stopped on a conflict is named, with its conflict lines.
git pull -q --ff-only 2>/dev/null; git checkout -qb x && printf 'x\n' > a.txt && git commit -qam x && git checkout -q main && printf 'y\n' > a.txt && git commit -qam y
git merge -q x >/dev/null 2>&1
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
has "a merge in progress is named" "a merge is in progress"
has "a conflicted path is not called staged" "conflicted: a.txt"
has "a conflict marker is quoted" "a.txt:1:<<<<<<< HEAD"
git merge --abort

# Before the first commit, staged files are scanned too.
F="$WS/fresh"; git init -q -b main "$F" && cd "$F" && printf '// TEMP fake\n' > t.txt && git add t.txt
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
has "a staged marker before the first commit" "t.txt:1:// TEMP fake"
has "a repository with no remote says so" "main: no remote configured"

# Many untracked files: the scan stops and says how many it skipped.
i=0; while [ "$i" -lt 305 ]; do printf 'x\n' > "f$i.txt"; i=$((i + 1)); done
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
has "the untracked scan is capped" "markers not scanned in 5 untracked file(s) past the first 300"

# A bare repository with worktrees: the bare entry is not a worktree.
git clone -q --bare "$WS/c.git" "$WS/b.git" && git -C "$WS/b.git" worktree add -q "$WS/bw" main 2>/dev/null
OUT=$(cd "$WS/bw" && PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1)
hasnt "the bare entry is not listed" "b.git on"

# A default branch renamed on the remote: origin/HEAD still names the old one, and the unmerged list read "none" (2026-12-20).
git init -q -b main "$WS/renamed" && cd "$WS/renamed" && git commit -q --allow-empty -m init
git update-ref refs/remotes/origin/main HEAD && git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/master
git checkout -q -b unmerged && echo x > x.txt && git add -A && git commit -qm x && git checkout -q main
OUT=$(PATH="$WS/bin-flat:$PATH" bash "$S" 2>&1)
has "a renamed default branch: an unmerged branch is still listed" "unmerged"
hasnt "a renamed default branch: a PR into main does not read as a stray target" "#21 targets main"
git branch -q -m main master
OUT=$(PATH="$WS/bin-flat:$PATH" bash "$S" 2>&1)
hasnt "the same before the local branch is renamed too" "#21 targets main"
git symbolic-ref -d refs/remotes/origin/HEAD && git update-ref refs/remotes/origin/master HEAD
OUT=$(PATH="$WS/bin-flat:$PATH" bash "$S" 2>&1)
has "origin/HEAD unset, with a leftover origin/main: the local master is the default" "#21 targets main, not master"

# Outside a repository.
cd "$WS" && OUT=$(bash "$S" 2>&1); rc=$?
exits "outside a repository exits 2" 2

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
