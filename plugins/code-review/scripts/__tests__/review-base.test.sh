#!/usr/bin/env bash
# review-base.test.sh — runs the base lookup commands/review.md gives for a branch review, in repositories whose origin/HEAD is set, unset, or left naming
#   a branch renamed on the remote: each must reach the whole branch, not its last commit. Misses whether a session runs the line (agent-graded).
set -u
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
review="$(cd "$(dirname "$0")/../.." && pwd)/commands/review.md"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
export GIT_CONFIG_NOSYSTEM=1 HOME="$WS/home"; mkdir -p "$HOME"
rc=0
lookup=$(grep -m1 -F 'git diff $(git merge-base HEAD origin/HEAD' "$review" | sed 's/^[^`]*`//; s/`.*//')
[ -n "$lookup" ] || { echo "FAIL: commands/review.md carries no base lookup"; exit 1; }
r="$WS/r"; git init -q -b feature "$r"; g() { git -C "$r" -c user.name=t -c user.email=t@t "$@"; }
g commit -q --allow-empty -m init; h=$(g rev-parse HEAD)
for f in one two; do echo "$f" > "$r/$f.txt"; g add -A; g commit -qm "$f"; done
# reviews <want files> <case>
reviews() { local got; got=$(cd "$r" && bash -c "$lookup --name-only" 2>&1 | tr '\n' ' '); if [ "$got" = "$1" ]; then echo "PASS: $2"; else echo "FAIL: $2 — want '$1', got '$got'"; rc=1; fi; }
reviews 'two.txt ' "no remote: the last commit"
g update-ref refs/remotes/origin/main "$h"
reviews 'one.txt two.txt ' "origin/HEAD unset: the branch against origin/main"
g symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/master
reviews 'one.txt two.txt ' "origin/HEAD left naming a renamed branch: the same"
g update-ref refs/remotes/origin/master "$h"; g update-ref -d refs/remotes/origin/main
reviews 'one.txt two.txt ' "origin/HEAD names the default branch"
exit $rc
