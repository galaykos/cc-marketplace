#!/usr/bin/env bash
# combine-branches.test.sh — builds throwaway repositories under mktemp (a bare origin, branches that merge clean, two that edit one line of a shared file, a
#   stacked pair) with a fake gh on PATH, and asserts what scripts/combine-branches.sh merges, refuses and prints, that it never pushes or deletes, and every exit code.
set -u
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
here=$(cd "$(dirname "$0")" && pwd)
S="$here/../combine-branches.sh"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
WS=$(cd "$(mktemp -d)" && pwd -P); trap 'rm -rf "$WS"' EXIT
export GIT_CEILING_DIRECTORIES="$WS" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$WS/gitconfig" HOME="$WS/home"
mkdir -p "$HOME" "$WS/aside"
printf '[user]\n\tname = t\n\temail = t@t\n[init]\n\tdefaultBranch = main\n[commit]\n\tgpgsign = false\n' > "$GIT_CONFIG_GLOBAL"
pass=0; fail=0
ok()  { pass=$((pass + 1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }
has() { case "$OUT" in *"$2"*) ok "$1" ;; *) bad "$1" "missing: $2 | output: $OUT" ;; esac; }
hasnt() { case "$OUT" in *"$2"*) bad "$1" "present: $2" ;; *) ok "$1" ;; esac; }
exits() { [ "$rc" = "$2" ] && ok "$1" || bad "$1" "exit $rc, want $2 | output: $OUT"; }
run() { OUT=$(PATH="$WS/bin:$PATH" bash "$S" "$@" 2>&1); rc=$?; }
state() { printf '%s\n' "$(git symbolic-ref -q HEAD || git rev-parse HEAD)"; git for-each-ref --format='%(refname) %(objectname)'; }
unchanged() { [ "$(state)" = "$BEFORE" ] && ok "$1" || bad "$1" "$(diff <(echo "$BEFORE") <(state))"; }
c() { printf '%s\n' "$2" >> "$1" && git add "$1" && git commit -qm "$3"; }

git init -q --bare "$WS/origin.git"
git clone -q "$WS/origin.git" "$WS/work" 2>/dev/null
cd "$WS/work" || exit 1
printf 'alpha=0\nbeta=0\ngamma=0\n' > shared.txt && git add shared.txt && git commit -qm base
git push -q -u origin main 2>/dev/null
git switch -q -c feature/a main && c a.txt 1 "a: one"
git switch -q -c feature/d feature/a && c d.txt 1 "d: stacked on a"
git switch -q -c feature/b main && sed 's/^alpha=0$/alpha=b/' shared.txt > s.tmp && mv s.tmp shared.txt && git commit -qam "b: alpha"
git switch -q -c feature/c main && sed 's/^alpha=0$/alpha=c/' shared.txt > s.tmp && mv s.tmp shared.txt && git commit -qam "c: alpha"
git switch -q -c feature/e main && c e.txt 1 "e: one" && c e.txt 2 "e: two"
for b in feature/a feature/b feature/c feature/d feature/e; do git push -q -u origin "$b" 2>/dev/null; done
git switch -q main
git branch -q -f feature/e feature/e~1
git tag v1 main
OID_A=$(git rev-parse feature/a); OID_D=$(git rev-parse feature/d)

mkdir -p "$WS/bin"
cat > "$WS/bin/gh" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$WS/gh.log"
case "\$*" in
  "pr view 12 "*) printf '12\tOPEN\t%s\tfeature/a\tmain\tAdd a, first\n' "$OID_A" ;;
  "pr view 13 "*) printf '13\tOPEN\t%s\tfeature/d\tfeature/a\tStacked d\n' "$OID_D" ;;
  "pr view 14 "*) printf '14\tOPEN\t%s\tfeature/gone\tmain\tNot fetched\n' 0123456789abcdef0123456789abcdef01234567 ;;
  "pr view 15 "*) printf '15\tMERGED\t%s\tfeature/a\tmain\tDone already\n' "$OID_A" ;;
  "pr view 16 "*) echo "GraphQL: Could not resolve to a PullRequest with the number of 16." >&2; exit 1 ;;
  "pr create "*) printf '%s\n' "\$@" > "$WS/create.args"; cat > "$WS/create.body" ;;
  "auth token --hostname ghe.acme.io") echo ghe-token ;;
  "auth token "*) exit 1 ;;
  *) echo "fake gh: unexpected \$*" >&2; exit 9 ;;
esac
EOF
chmod +x "$WS/bin/gh"
printf '#!/bin/sh\n[ "$1" = -G ] && case "$2" in github-work) echo "hostname github.com" ;; *) echo "hostname $2" ;; esac\n' > "$WS/bin/ssh" && chmod +x "$WS/bin/ssh"
ORIGIN_BEFORE=$(git ls-remote "$WS/origin.git")

# Usage errors change nothing and exit 2.
BEFORE=$(state)
run; exits "no arguments is a usage error" 2
run --base main --into x; exits "no source is a usage error" 2
run --base main --into x --bogus feature/a; exits "an unknown option is a usage error" 2
run --base main --into x '#1x'; exits "a # that is not a number is a usage error" 2
run --base main --into x feature/a feature/a; exits "a source named twice is a usage error" 2
run --base main --into 'bad..name' feature/a; exits "an invalid --into name is a usage error" 2
run --help; exits "--help exits 0" 0; has "--help prints the exit codes" "Exit 0 combined"
unchanged "usage errors change nothing"

# Refusals before any change: an existing target, local or remote, and a dirty tree.
run --base main --into feature/b feature/a; exits "an existing local branch as --into is refused" 3; has "names the existing branch" "feature/b already exists"
git update-ref refs/remotes/origin/only-remote main; BEFORE=$(state)
run --base main --into only-remote feature/a; exits "an --into name existing only on a remote is refused" 3; has "names the remote copy" "origin/only-remote"
git update-ref -d refs/remotes/origin/only-remote; BEFORE=$(state)
echo dirty >> shared.txt
run --base main --into combined/x feature/a; exits "a modified tracked file is refused" 3; has "says why" "uncommitted or untracked"; has "lists the file" "shared.txt"
git checkout -q -- shared.txt
echo scratch > scratch.txt; git config status.showUntrackedFiles no
run --base main --into combined/x feature/a; exits "an untracked file is refused, under status.showUntrackedFiles=no too" 3; has "lists the untracked file" "scratch.txt"
git config --unset status.showUntrackedFiles; mv scratch.txt "$WS/aside/"
unchanged "refusals change nothing"

# A base or source that does not resolve exits 4 with nothing changed.
run --base v1 --into combined/x feature/a; exits "a tag as base exits 4" 4; has "says the base is not a branch" "v1 is not a branch"
run --base nope --into combined/x feature/a; exits "an unknown base exits 4" 4
run --base main --into combined/x feature/a no-such-branch; exits "an unknown source exits 4" 4; has "names the source" "no-such-branch"
run --base main --into combined/x '#14'; exits "a PR whose head is not fetched exits 4" 4; has "prints the fetch for it" "git fetch origin pull/14/head"
run --base main --into combined/x 15; exits "a merged PR exits 4" 4; has "says it is not open" "MERGED"
run --base main --into combined/x '#16'; exits "gh failing on a PR exits 4" 4; has "quotes gh's error" "Could not resolve"
unchanged "unresolved sources change nothing, even after earlier ones resolved"

# A clean chain: a branch, a stacked PR by number, a branch; then one already contained.
run --base origin/main --into combined/one feature/a '#13' feature/b
exits "a conflict-free chain exits 0" 0
[ "$(git symbolic-ref -q HEAD)" = refs/heads/combined/one ] && ok "HEAD is on the new branch" || bad "HEAD is on the new branch" "$(git symbolic-ref -q HEAD)"
for s in main feature/a feature/d feature/b; do
  git merge-base --is-ancestor "$s" HEAD && ok "$s is in the combined branch" || bad "$s is in the combined branch" "$(git log --oneline -5)"
done
[ "$(git rev-list --merges --first-parent --count main..HEAD)" = 3 ] && ok "three merge commits on the first-parent line" || bad "three merge commits" "$(git log --oneline --graph -10)"
[ "$(git log --format=%s -n 3 --first-parent | tr '\n' '|')" = "Merge branch 'feature/b' into combined/one|Merge #13 (feature/d) into combined/one|Merge branch 'feature/a' into combined/one|" ] && ok "merge messages name each source in order" || bad "merge messages" "$(git log --format=%s -n 3 --first-parent)"
git rev-parse -q --verify 'combined/one@{upstream}' >/dev/null 2>&1 && bad "the new branch tracks nothing" "$(git rev-parse --symbolic-full-name 'combined/one@{upstream}')" || ok "the new branch tracks nothing"
has "reports each merge" "merged   feature/a"
has "reports the PR merge" "merged   #13 (feature/d)"
[ "$(git ls-remote "$WS/origin.git")" = "$ORIGIN_BEFORE" ] && ok "nothing was pushed" || bad "nothing was pushed" "$(git ls-remote "$WS/origin.git")"
gone=""; for b in feature/a feature/b feature/c feature/d feature/e; do git show-ref -q --verify "refs/heads/$b" || gone="$gone $b"; done
[ -z "$gone" ] && ok "no source branch was deleted" || bad "no source branch was deleted" "gone:$gone"
has "prints the push" "git push -u origin combined/one"
has "prints the close for the PR source" "gh pr close 13 --comment"
hasnt "prints no close for plain branches" "gh pr close feature"
printf '%s\n' "$OUT" | awk '/^git push -u /{on=1} on{print} /^COMBINED_PR_BODY$/{exit}' > "$WS/next.sh"
PATH="$WS/bin:$PATH" bash "$WS/next.sh" >/dev/null 2>&1; nrc=$?
[ "$nrc" = 0 ] && ok "the printed push and gh pr create run as printed" || bad "printed commands run" "exit $nrc: $(cat "$WS/next.sh")"
[ "$(tr '\n' '|' < "$WS/create.args" 2>/dev/null)" = "pr|create|--base|main|--head|combined/one|--title|Combine feature/a, #13, feature/b|--body-file|-|" ] && ok "gh pr create gets base, head and title as separate words" || bad "gh pr create args" "$(cat "$WS/create.args" 2>/dev/null)"
OUT=$(cat "$WS/create.body" 2>/dev/null)
has "body lists the first source" "1. feature/a"
has "body lists the PR with its title" "2. #13 Stacked d (feature/d)"
has "body lists the third source" "3. feature/b"
has "body says when to close the PR sources" "Close #13 after this PR merges, not before: until then it stays the record of its change."
git switch -q main
run --base main --into combined/two --title "Ship it's all" feature/d '#12'
exits "an already contained source still exits 0" 0
has "says the PR was already contained" "already  #12 (feature/a)"
has "a quote in --title survives the printed command" "--title 'Ship it'\\''s all'"

# A conflict: stops at the branch, names it and the file, leaves the merge to resolve.
git switch -q main; ORIGIN_BEFORE=$(git ls-remote "$WS/origin.git")
run --base main --into combined/clash feature/b feature/c feature/a
exits "a conflict exits 1" 1
has "names the conflicting branch" "CONFLICT merging feature/c"
has "names the conflicted file" "conflicted  shared.txt"
has "names what merged before it" "merged before it: feature/b"
has "names what is still to merge" "not merged yet: feature/a"
has "the PR command waits for the resolved merges" "once every merge above is committed"
has "prints the rest as commands" "git merge --no-ff -m 'Merge branch '\\''feature/a'\\'' into combined/clash' refs/heads/feature/a"
hasnt "prints no merge for the conflicting source again" "refs/heads/feature/c"
git rev-parse -q --verify MERGE_HEAD >/dev/null && ok "the merge is left in progress" || bad "the merge is left in progress" "no MERGE_HEAD"
[ "$(git symbolic-ref -q HEAD)" = refs/heads/combined/clash ] && ok "HEAD is on the new branch at the conflict" || bad "HEAD at conflict" "$(git symbolic-ref -q HEAD)"
git merge-base --is-ancestor feature/a HEAD && bad "nothing after the conflict merged" "feature/a merged" || ok "nothing after the conflict merged"
[ "$(git ls-remote "$WS/origin.git")" = "$ORIGIN_BEFORE" ] && ok "nothing was pushed at the conflict" || bad "pushed at conflict" "$(git ls-remote "$WS/origin.git")"
BEFORE=$(state)
run --base main --into combined/again feature/a; exits "a run in the middle of a conflicted merge is refused" 3
unchanged "the refusal mid-merge changes nothing"
git merge --abort; git switch -q main

# An operation stopped on a clean tree: the dirty check sees nothing, only git's state files do.
for op in merge rebase cherry-pick; do
  case $op in
    merge) git merge -q -s ours --no-commit --no-ff feature/a >/dev/null ;;
    rebase) git switch -q feature/e && git rebase -q -x false HEAD~1 >/dev/null 2>&1 ;;
    cherry-pick) git switch -q feature/a && git cherry-pick feature/a >/dev/null 2>&1 ;;
  esac
  BEFORE=$(state); run --base main --into combined/again feature/b
  case "$rc $OUT" in "3 "*"a $op is in progress"*) unchanged "a $op stopped on a clean tree exits 3, named, nothing changed" ;; *) bad "a $op stopped on a clean tree exits 3, named" "exit $rc | $OUT" ;; esac
  git "$op" --abort; git switch -q main
done

# A merge that fails without a conflict (a hook refusing) exits 5, git's words printed.
printf '#!/bin/sh\necho "hook says no"\nexit 1\n' > .git/hooks/pre-merge-commit && chmod +x .git/hooks/pre-merge-commit
run --base main --into combined/hooked feature/a
exits "a merge refused by a hook exits 5" 5; has "prints git's message" "hook says no"; hasnt "is not called a conflict" "CONFLICT"
has "prints the back-out, the merge abort first" "To back out (the user decides; it deletes only the branch this run made): git merge --abort && git switch main && git branch -D combined/hooked"
mv .git/hooks/pre-merge-commit "$WS/aside/"
git merge --abort 2>/dev/null; git switch -q main

# A local branch behind its upstream merges as it is, and says so.
run --base main --into combined/behind feature/e
exits "a branch behind its upstream merges" 0; has "says it is behind" "feature/e is 1 commit behind origin/feature/e"
has "one source reads singular" "Combines 1 source onto main"

# A local base with commits its remote lacks lists them; the push goes where remote.pushDefault points.
git switch -q -c release main && git push -q -u origin release 2>/dev/null && c r.txt 1 "release: not pushed" && git switch -q main
git remote add fork "$WS/fork.git"; git config remote.pushDefault fork
run --base release --into combined/rel feature/a
has "warns of base commits the remote lacks" "warning  release has 1 commit not on origin/release"
has "lists them" "release: not pushed"
has "pushes to remote.pushDefault" "git push -u fork combined/rel"
has "a push remote that is a path has no owner to put in --head" "--head combined/rel "
git switch -q main; git remote set-url fork git@github.com:alice/proj.git; git remote set-url origin https://ghe.acme.io/acme/proj.git
run --base main --into combined/forked feature/a '#13'
has "a push to another repository names its owner in --head" "--head alice:combined/forked"
has "gh pr create names the base remote's repository, host included" "gh pr create --repo ghe.acme.io/acme/proj --base main"
v13=$(grep '^pr view 13 ' "$WS/gh.log" | tail -n 1)
case "$v13" in "pr view 13 --repo ghe.acme.io/acme/proj "*) has "gh pr view and the printed gh pr close name that repository too" "gh pr close 13 --repo ghe.acme.io/acme/proj --comment" ;; *) bad "gh pr view names that repository" "$v13" ;; esac
git switch -q main; git remote set-url origin git@github-work:acme/proj.git
run --base main --into combined/alias feature/a
has "several remotes, no gh default: an ssh alias in --repo is the host ssh -G names, as gh resolves it" "gh pr create --repo github.com/acme/proj --base main"
has "a --repo chosen for want of a gh default says so" "several GitHub remotes and no gh default repository"
run --base main --into combined/nopr '#16'
has "a PR gh cannot read in the --repo it chose names gh repo set-default" "for a PR in the repository of another remote, run gh repo set-default"
git remote set-url fork https://gitlab.com/alice/proj.git
run --base main --into combined/gl feature/a
hasnt "a remote on a host gh holds no token for is not one of several: no --repo" "--repo"
git switch -q main; git config --unset remote.pushDefault; git remote set-url origin git@github.com:alice/proj.git
git remote add upstream https://github.com/acme/proj.git; git config remote.upstream.gh-resolved base
run --base main --into combined/fork feature/a '#13'
v13=$(grep '^pr view 13 ' "$WS/gh.log" | tail -n 1)
case "$v13" in *--repo*) bad "a gh default repository: gh pr view gets no --repo" "$v13" ;; *) has "a gh default repository: gh resolves it, no --repo, the head names the fork's owner" "gh pr create --base main --head alice:combined/fork" ;; esac
git switch -q main; run --base main --into combined/fork2 '#14'
has "a PR head is fetched from the gh default repository's remote" "git fetch upstream pull/14/head"
git remote remove upstream; git remote set-url origin "$WS/origin.git"; git switch -q main

# A local base its remote lacks: gh pr create would fail on it, so its push comes first.
git branch local-base main
run --base local-base --into combined/lb feature/a
has "a base missing on its remote prints its push before the PR" "gh pr create fails on a base the remote lacks; push it first:
git push origin local-base"
git switch -q main; git branch -q --track tmain origin/main
run --base tmain --into combined/up feature/a
has "a base tracking another name: the PR's base is its upstream's" "--base main --head combined/up"
hasnt "a base tracking another name is not missing on its remote" "push it first"
git switch -q main; git config branch.tmain.merge refs/heads/trunk
run --base tmain --into combined/up2 feature/a
has "an upstream branch missing on the remote is pushed under its own name" "git push origin tmain:trunk"
git switch -q main

mkdir "$WS/nongit" && cd "$WS/nongit" && run --base main --into x feature/a
exits "outside a repository exits 3" 3

echo "combine-branches.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
