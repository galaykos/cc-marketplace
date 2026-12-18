#!/usr/bin/env bash
# where-we-stand.test.sh — builds throwaway repositories (origin, a stacked branch, a stash, a second worktree, uncommitted TEMP code, an
#   untracked migration) with a fake gh on PATH, and asserts what scripts/where-we-stand.sh names, its merge order and its exit codes.
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/scripts/where-we-stand.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
S="$here/../where-we-stand.sh"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
pass=0; fail=0
ok()  { pass=$((pass + 1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }
has() { case "$OUT" in *"$2"*) ok "$1" ;; *) bad "$1" "missing: $2" ;; esac; }
hasnt() { case "$OUT" in *"$2"*) bad "$1" "present: $2" ;; *) ok "$1" ;; esac; }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_NOSYSTEM=1
export HOME="$WS/home"; mkdir -p "$HOME"

# Fake gh: two open PRs, #13 stacked on #12; #12 has a failing check.
mkdir -p "$WS/bin"
cat > "$WS/bin/gh" <<'EOF'
#!/bin/sh
case "$*" in
  "auth status"*) exit 0 ;;
  *"pr list"*) printf '%s\n' '[{"number":13,"title":"m2","headRefName":"feature/m2","baseRefName":"feature/m1","isDraft":false},{"number":12,"title":"m1","headRefName":"feature/m1","baseRefName":"main","isDraft":false}]' ;;
  "pr checks 12"*) printf 'tests\tfail\t2m\turl\nlint\tpass\t1m\turl\n'; exit 1 ;;
  "pr checks 13"*) printf 'tests\tpass\t2m\turl\n' ;;
esac
EOF
chmod +x "$WS/bin/gh"

R="$WS/repo"
git init -q --bare "$WS/origin.git"
git init -q -b main "$R" && cd "$R" && git remote add origin "$WS/origin.git"
printf 'a\n' > a.txt && git add -A && git commit -qm init && git push -q -u origin main 2>/dev/null
git checkout -qb feature/m1 && printf 'm1\n' > m1.txt && git add -A && git commit -qm m1 && git push -q -u origin feature/m1 2>/dev/null
git checkout -qb feature/m2 && printf 'm2\n' > m2.txt && git add -A && git commit -qm m2 && git push -q -u origin feature/m2 2>/dev/null
printf 'more\n' >> m2.txt && git add -A && git commit -qm "m2 more"
git branch -q spike feature/m1 && git worktree add -q "$WS/spike" spike && ( cd "$WS/spike" && printf 's\n' > s.txt && git add -A && git commit -qm spike )
printf 'wip\n' >> a.txt && git stash push -q -m "wip a"
printf 'a\n// TEMP: fake 250 deposit for local testing\n' > a.txt
printf 'TEMPLATES_DIR=views\n' > settings.ini
git branch -q tool-wt main && git worktree add -q "$WS/.claude/worktrees/tool" tool-wt
mkdir -p database/migrations && printf 'x\n' > database/migrations/2026_add_runs.php

OUT=$(PATH="$WS/bin:$PATH" bash "$S" 2>&1); rc=$?
[ "$rc" = 1 ] && ok "something open exits 1" || bad "something open exits 1" "exit $rc"
has "names the unpushed commit" "1 unpushed commit(s) on feature/m2"
has "names the branch it is stacked on" "builds on feature/m1, which is not merged into main"
has "lists the modified file" "modified: a.txt"
has "names an untracked migration" "untracked, a migration not in git: database/migrations/2026_add_runs.php"
has "quotes a TEMP marker with its line" "a.txt:2:// TEMP: fake 250 deposit"
has "names the stash" "wip a"
has "names the other worktree and its unmerged commits" "$WS/spike on spike: 0 uncommitted path(s), 2 commit(s) not on main"
has "lists an unmerged branch with no upstream" "spike: 2 commit(s) not on main, no upstream"
has "orders stacked PRs base first" "merge order: #12 then #13"
has "says the stacked PR merges after its base" "#13 m2 (feature/m2 -> feature/m1, stacked on feature/m1: merge after it)"
has "names the failing check" "failing checks on #12"
hasnt "a marker inside a longer word is not one" "settings.ini:1"
has "a worktree another tool made is reported, not cleaned" "$WS/.claude/worktrees/tool on tool-wt: 0 uncommitted path(s), 0 commit(s) not on main; made by a tool"

# gh signed out, or unable to list: the PR section says it did not check instead of reporting none.
mkdir -p "$WS/bin-out" "$WS/bin-err"
printf '#!/bin/sh\nexit 1\n' > "$WS/bin-out/gh"
printf '#!/bin/sh\ncase "$*" in "auth status"*) exit 0 ;; esac\nexit 1\n' > "$WS/bin-err/gh"
chmod +x "$WS/bin-out/gh" "$WS/bin-err/gh"
OUT=$(PATH="$WS/bin-out:$PATH" bash "$S" 2>&1)
has "signed out, the PR section says it did not check" "not checked: gh is not installed or not signed in"
hasnt "signed out, no PR is reported" "merge order"
OUT=$(PATH="$WS/bin-err:$PATH" bash "$S" 2>&1)
has "a failed PR listing is not read as no PRs" "not checked: gh could not list pull requests"

# Two PRs on the default branch have no order between them.
mkdir -p "$WS/bin-flat"
cat > "$WS/bin-flat/gh" <<'EOF'
#!/bin/sh
case "$*" in
  "auth status"*) exit 0 ;;
  *"pr list"*) printf '%s\n' '[{"number":21,"title":"a","headRefName":"a","baseRefName":"main","isDraft":false},{"number":22,"title":"b","headRefName":"b","baseRefName":"main","isDraft":true}]' ;;
esac
EOF
chmod +x "$WS/bin-flat/gh"
OUT=$(PATH="$WS/bin-flat:$PATH" bash "$S" 2>&1)
has "PRs on the default branch are not ordered" "2 open PR(s) of yours, none stacked"
hasnt "no merge order without a stack" "merge order"
has "a draft says so" "#22 b (b -> main); draft"

# A clean, pushed, merged repository has nothing left.
C="$WS/clean"; git init -q --bare "$WS/c.git"; git init -q -b main "$C" && cd "$C" && git remote add origin "$WS/c.git"
printf 'a\n' > a.txt && git add -A && git commit -qm init && git push -q -u origin main 2>/dev/null
mkdir -p "$WS/bin-empty"; printf '#!/bin/sh\ncase "$*" in "auth status"*) exit 0 ;; *"pr list"*) echo "[]" ;; esac\n' > "$WS/bin-empty/gh"; chmod +x "$WS/bin-empty/gh"
OUT=$(PATH="$WS/bin-empty:$PATH" bash "$S" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "a clean repository exits 0" || bad "a clean repository exits 0" "exit $rc: $OUT"
has "a clean repository says nothing is left" "nothing: clean tree, everything pushed"

# Outside a repository.
cd "$WS" && OUT=$(bash "$S" 2>&1); rc=$?
[ "$rc" = 2 ] && ok "outside a repository exits 2" || bad "outside a repository exits 2" "exit $rc"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
