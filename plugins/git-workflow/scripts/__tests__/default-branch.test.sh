#!/usr/bin/env bash
# default-branch.test.sh — runs the default-branch lookup branch-completion's SKILL.md gives for the PR-only rule, in repositories whose origin/HEAD is
#   set, unset, or left naming a branch renamed on the remote: the branch pull requests land on must be among the names it gives. Misses whether a session runs the lookup at all (agent-graded).
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/skills/branch-completion/SKILL.md
set -u
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
skill="$(cd "$(dirname "$0")/../.." && pwd)/skills/branch-completion/SKILL.md"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
export GIT_CONFIG_NOSYSTEM=1 HOME="$WS/home"; mkdir -p "$HOME"
rc=0
lookup=$(awk '/^```bash$/ { on = 1; buf = ""; next } /^```$/ { if (on && buf ~ /refs\/remotes\/origin\/HEAD/) { printf "%s", buf; exit } on = 0 } on { buf = buf $0 "\n" }' "$skill")
[ -n "$lookup" ] || { echo "FAIL: SKILL.md carries no default-branch lookup"; exit 1; }

# finds <want> <case> <origin/HEAD target or -> <remote branch or local:branch…>
finds() {
  local want="$1" what="$2" head="$3" r="$WS/r" h got b; shift 3
  rm -rf "$r"; git init -q -b feature "$r"; git -C "$r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init; h=$(git -C "$r" rev-parse HEAD)
  for b in "$@"; do case "$b" in local:*) git -C "$r" branch "${b#local:}" ;; *) git -C "$r" update-ref "refs/remotes/origin/$b" "$h" ;; esac; done
  [ "$head" = - ] || git -C "$r" symbolic-ref refs/remotes/origin/HEAD "refs/remotes/origin/$head"
  got=$(cd "$r" && bash -c "$lookup
printf '%s' \"\$def\"" 2>&1)
  if [ "$got" = "$want" ]; then echo "PASS: $what"; else echo "FAIL: $what — want '$want', got '$got'"; rc=1; fi
}
finds develop "origin/HEAD names develop: only develop is PR-only" develop develop main local:main
finds "main master" "origin/HEAD names main" main main local:main
finds "main master" "renamed, the old branch pruned: main is protected" master main local:main
finds "main master" "renamed, the old branch not pruned: main is protected" master main master local:main
finds "main master" "origin/HEAD unset, with a leftover origin/main: master is protected" - main master local:master
finds "main master" "no remote" - local:main
finds release/2 "a default branch with a slash" release/2 release/2 main
exit $rc
