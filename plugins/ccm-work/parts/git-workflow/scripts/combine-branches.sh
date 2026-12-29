#!/usr/bin/env bash
# combine-branches.sh --base <branch> --into <new-branch> [--title <text>] <branch | PR number>... — makes <new-branch> from the base and merges each source into it in the order given (--no-ff), stopping at the first conflict; never pushes, closes or deletes, and prints the push, gh pr create and gh pr close commands for the user's go-ahead.
# Exit 0 combined, 1 a conflict (left in progress on <new-branch>, branch and files named), 2 usage, 3 refused with nothing changed (not a repository, uncommitted or untracked files other than untracked ones under .cc-artifacts/, an operation in progress, <new-branch> exists here or on a remote), 4 nothing changed: the base or a source is not a branch, or a PR cannot be read (gh missing or failing, not open, head not fetched), 5 a merge failed without a conflict (git's words and the back-out printed).
# Misses: anything since the last fetch (a PR merges the head gh names, a branch its local copy, said when behind its upstream; base commits not on its remote are listed), a source PR's own base, conflicts against a base that moved since the fetch, and whether the combined tree passes its checks.
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/scripts/combine-branches.sh
set -uo pipefail
PROG=combine-branches

die() { printf '%s: %s\n' "$PROG" "$2" >&2; exit "$1"; }
usage() { die 2 "usage error: $1 (usage: combine-branches.sh --base <branch> --into <new-branch> [--title <text>] <branch | PR number>...)"; }
sq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
word() { case "$1" in '' | *[!A-Za-z0-9._/@+=,:-]*) sq "$1" ;; *) printf '%s' "$1" ;; esac; }
plural() { [ "$1" = 1 ] && printf '%s' "$2" || printf '%s' "$3"; }
join() { local out="" x; for x in "$@"; do out="$out${out:+, }$x"; done; printf '%s' "${out:-none}"; }
url_parts() { # <remote>: "HOST OWNER/REPO" from its URL or scp-like address; nothing for a path or file:// remote
  local u h p
  u=$(git remote get-url "$1" 2>/dev/null) || return 0
  case "$u" in
    file://*) return 0 ;;
    *://*) h=${u#*://}; p=${h#*/}; h=${h%%/*} ;;
    *:*) h=${u%%:*}; p=${u#*:}; case "$h" in */*) return 0 ;; esac ;;
    *) return 0 ;;
  esac
  h=${h#*@}; h=${h%%:*}; p=${p%/}; p=${p%.git}
  case "$p" in ?*/?*) ;; *) return 0 ;; esac
  [ -z "$h" ] || printf '%s %s/%s' "$h" "$(basename "$(dirname "$p")")" "$(basename "$p")"
}
slug() { local r; r=$(url_parts "$1"); printf '%s' "${r#* }"; }
ssh_host() { # <host>: the hostname ssh -G maps it to, the translation gh applies to an ssh remote; the host itself when ssh names none
  local t
  t=$(ssh -G "$1" 2>/dev/null | awk '$1 == "hostname" { print $2; exit }')
  printf '%s' "${t:-$1}"
}
lc() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
gh_host() { # <remote>: the host gh reads from its URL, through ssh -G unless the URL is http(s) or git://; nothing for a path remote
  local h
  h=$(url_parts "$1"); h=${h%% *}
  [ -n "$h" ] || return 0
  case "$(git remote get-url "$1")" in http://* | https://* | git://*) ;; *) h=$(ssh_host "$h") ;; esac
  printf '%s' "$h"
}
gh_reads() { # <host>: 0 when gh counts a remote on it, as its resolver does: github.com always, another host only with a token gh holds
  case "$(lc "$1")" in '') return 1 ;; github.com | *.github.com) return 0 ;; esac
  command -v gh >/dev/null 2>&1 && gh auth token --hostname "$(lc "$1")" >/dev/null 2>&1
}

base="" into="" title="" srcs=()
while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help) sed -n '2,4p' "$0"; exit 0 ;;
    --base | --into | --title)
      [ $# -ge 2 ] || usage "$1 needs a value"
      case "$1" in --base) base=$2 ;; --into) into=$2 ;; --title) title=$2 ;; esac
      shift 2 ;;
    --) shift; while [ $# -gt 0 ]; do srcs+=("$1"); shift; done ;;
    -*) usage "unknown option: $1" ;;
    *) srcs+=("$1"); shift ;;
  esac
done
[ -n "$base" ] || usage "--base is required"
[ -n "$into" ] || usage "--into is required"
[ ${#srcs[@]} -gt 0 ] || usage "name at least one branch or PR to merge"
git check-ref-format --branch "$into" >/dev/null 2>&1 || usage "--into '$into' is not a valid branch name"
for s in "${srcs[@]}"; do
  case "$s" in '#'*) case "${s#\#}" in '' | *[!0-9]*) usage "'$s' is not a PR number" ;; esac ;; esac
done

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die 3 "not inside a git working tree; nothing changed"
git show-ref -q --verify "refs/heads/$into" && die 3 "$into already exists here; pick another --into name (nothing changed)"
on_remote=$(git for-each-ref --format='%(refname:short)' "refs/remotes/*/$into")
[ -z "$on_remote" ] || die 3 "$(printf '%s' "$on_remote" | head -n 1) already exists; pushing $into would collide, pick another --into name (nothing changed)"
dirty=$(git status --porcelain --untracked-files=all 2>/dev/null) || die 3 "git status failed; nothing changed"
# .cc-artifacts/ holds what these plugins write, not the user's work.
dirty=$(printf '%s\n' "$dirty" | grep -vE '^\?\? "?\.cc-artifacts/')
[ -z "$dirty" ] || die 3 "uncommitted or untracked files; the merges run in this checkout, so commit or move them first (nothing changed):
$(printf '%s\n' "$dirty" | head -n 10)"
for f in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply BISECT_LOG; do
  [ -e "$(git rev-parse --git-path "$f")" ] || continue
  case "$f" in MERGE_HEAD) op=merge ;; CHERRY_PICK_HEAD) op=cherry-pick ;; REVERT_HEAD) op=revert ;; BISECT_LOG) op=bisect ;; *) op=rebase ;; esac
  die 3 "a $op is in progress; finish or abort it first (nothing changed)"
done

branch_ref() { # <name>: prints its full ref when it names a local or remote-tracking branch
  local r
  r=$(git rev-parse --verify --quiet --symbolic-full-name "$1" 2>/dev/null) || return 1
  case "$r" in refs/heads/* | refs/remotes/*) printf '%s' "$r" ;; *) return 1 ;; esac
}
notes=()
behind_note() { # <full ref> <label>
  local short n up
  case "$1" in refs/heads/*) short=${1#refs/heads/} ;; *) return 0 ;; esac
  up=$(git rev-parse --verify --quiet --symbolic-full-name "$short@{upstream}" 2>/dev/null) || return 0
  n=$(git rev-list --count "$1..$up" 2>/dev/null) || return 0
  [ "$n" -gt 0 ] || return 0
  notes+=("note     $2 is $n $(plural "$n" commit commits) behind ${up#refs/remotes/} as of the last fetch; the local copy is what merges")
}

bref=$(branch_ref "$base") || die 4 "$base is not a branch here (a local branch or a remote one such as origin/main; nothing changed)"
push="" base_push="" rbase=""
case "$bref" in
  refs/heads/*) bname=${bref#refs/heads/}; remote=$(git config "branch.$bname.remote" 2>/dev/null) || remote=origin
    push=$(git config "branch.$bname.pushRemote" 2>/dev/null)
    rbase=$(git config "branch.$bname.merge" 2>/dev/null) ;;
  *) r=${bref#refs/remotes/}; remote=${r%%/*}; bname=${r#*/} ;;
esac
[ "$remote" = . ] && remote=origin rbase=""
rbase=${rbase#refs/heads/}; [ -n "$rbase" ] || rbase=$bname
[ -n "$push" ] || push=$(git config remote.pushDefault 2>/dev/null) || push=$remote
# gh's own pick wins (gh-resolved, from gh repo set-default or a fork clone; else its only GitHub remote); only several and no default get --repo.
grepo="" tslug="" repo_note="" why_repo="" ghdef=$(git config --get-regexp '^remote\..*\.gh-resolved$' 2>/dev/null | head -n 1)
if [ -n "$ghdef" ]; then
  r=${ghdef%% *}; r=${r#remote.}; r=${r%.gh-resolved}; v=${ghdef#* }
  if [ "$v" = base ]; then tslug=$(slug "$r"); else tslug=${v#base:}; fi
else
  urls=""; for r in $(git remote); do gh_reads "$(gh_host "$r")" && urls="$urls $r"; done
  set -- $urls
  if [ $# -le 1 ]; then tslug=$(slug "${1:-$remote}")
  else
    h=$(gh_host "$remote"); tslug=$(slug "$remote")
    if [ -n "$h" ]; then
      grepo="$h/$tslug"
      why_repo="several GitHub remotes and no gh default repository, so --repo names $grepo, the base's remote"
      repo_note="note     $why_repo; for another, drop --repo and run gh repo set-default first"
    fi
  fi
fi
prremote=$remote
[ -z "$tslug" ] || [ "$(lc "$(slug "$remote")")" = "$(lc "$tslug")" ] ||
  for r in $(git remote); do [ "$(lc "$(slug "$r")")" = "$(lc "$tslug")" ] && { prremote=$r; break; }; done
behind_note "$bref" "$base"
case "$bref" in
  refs/heads/*)
    up="refs/remotes/$remote/$rbase"
    spec=$bname; [ "$rbase" = "$bname" ] || spec="$bname:$rbase"
    git show-ref -q --verify "$up" || base_push="git push $(word "$remote") $(word "$spec")"
    n=$(git rev-list --count "$up..$bref" 2>/dev/null) || n=0
    [ "$n" -eq 0 ] || notes+=("warning  $base has $n $(plural "$n" commit commits) not on ${up#refs/remotes/} as of the last fetch; the PR carries them unless they are pushed first:
$(git log --format='         %h %s' -n 10 "$up..$bref")")
    ;;
esac

keys=() revs=() labels=() msgs=() items=() prs=()
for s in "${srcs[@]}"; do
  n=${s#\#}
  case "$n" in '' | *[!0-9]*) n="" ;; esac
  if [ -n "$n" ]; then
    key="pr:$n"
    command -v gh >/dev/null 2>&1 || die 4 "gh is not installed, so PR #$n cannot be read; name its branch instead (nothing changed)"
    row=$(gh pr view "$n" ${grepo:+--repo "$grepo"} --json number,state,headRefOid,headRefName,baseRefName,title --jq '[.number,.state,.headRefOid,.headRefName,.baseRefName,.title]|@tsv' 2>&1) ||
      die 4 "gh could not read PR #$n${grepo:+ in $grepo}: $(printf '%s\n' "$row" | head -n 3 | paste -sd ' ' -) (nothing changed)${why_repo:+; $why_repo: for a PR in the repository of another remote, run gh repo set-default and run this again}"
    IFS=$'\t' read -r _ pstate poid phead _ ptitle <<<"$row"
    [ "$pstate" = OPEN ] || die 4 "PR #$n is ${pstate:-unreadable}, not open (nothing changed)"
    git cat-file -e "$poid^{commit}" 2>/dev/null ||
      die 4 "PR #$n's head ${poid:0:7} ($phead) is not in this repository; fetch it first: git fetch $prremote pull/$n/head (nothing changed)"
    rev=$poid label="#$n ($phead)" msg="Merge #$n ($phead) into $into" item="#$n $ptitle ($phead)"
    prs+=("$n")
  else
    ref=$(branch_ref "$s") || die 4 "$s is not a branch here (a remote copy is <remote>/$s, a PR is its bare number; nothing changed)"
    key=$ref label=${ref#refs/heads/}; label=${label#refs/remotes/}
    rev=$ref msg="Merge branch '$label' into $into" item=$label
    behind_note "$ref" "$label"
  fi
  for k in ${keys[@]+"${keys[@]}"}; do [ "$k" = "$key" ] && usage "$s is named twice"; done
  keys+=("$key") revs+=("$rev") labels+=("$label") msgs+=("$msg") items+=("$item")
done

[ -n "$title" ] || title="Combine $(join "${labels[@]%% (*}")"
head=$into pslug=$(slug "$push")
[ -n "$pslug" ] && [ "$(lc "$pslug")" != "$(lc "$tslug")" ] && head="${pslug%%/*}:$into"
orig=$(git symbolic-ref -q --short HEAD) && back="git switch $(word "$orig")" ||
  { orig=$(git rev-parse --short HEAD); back="git switch --detach $orig"; }

drop_line() { # <lead>: the commands that undo this run, git merge --abort first when git left a merge in progress
  local abort=""
  [ -e "$(git rev-parse --git-path MERGE_HEAD)" ] && abort="git merge --abort && "
  printf '%s (the user decides; it deletes only the branch this run made): %s%s && git branch -D %s\n' "$1" "$abort" "$back" "$(word "$into")"
}

pr_block() { # [<when>]: what must be true before the commands run, beyond the user's go-ahead
  local i=0 n
  printf '\nnot pushed, no PR opened; when the user says so, %safter the full suite passes on %s:\n' "${1:-}" "$into"
  git remote get-url "$push" >/dev/null 2>&1 || printf 'note     no remote named %s here: the push needs one\n' "$push"
  [ -z "$base_push" ] || printf 'warning  %s is not on %s as of the last fetch, and gh pr create fails on a base the remote lacks; push it first:\n%s\n' "$rbase" "$remote" "$base_push"
  [ -z "$repo_note" ] || printf '%s\n' "$repo_note"
  printf 'git push -u %s %s\n' "$(word "$push")" "$(word "$into")"
  printf "gh pr create %s--base %s --head %s --title %s --body-file - <<'COMBINED_PR_BODY'\n" "${grepo:+--repo $(word "$grepo") }" "$(word "$rbase")" "$(word "$head")" "$(sq "$title")"
  printf 'Combines %s %s onto %s, merged in this order with --no-ff so each stays its own merge commit:\n\n' "${#items[@]}" "$(plural ${#items[@]} source sources)" "$rbase"
  while [ $i -lt ${#items[@]} ]; do printf '%s. %s\n' $((i + 1)) "${items[$i]}"; i=$((i + 1)); done
  if [ ${#prs[@]} -gt 0 ]; then
    printf '\nClose %s after this PR merges, not before: until then %s.\n' "$(join "${prs[@]/#/#}")" "$(plural ${#prs[@]} 'it stays the record of its change' 'each stays the record of its change')"
  fi
  printf 'COMBINED_PR_BODY\n'
  [ ${#prs[@]} -gt 0 ] || return 0
  printf '\nafter the combined PR merges, close the PR sources (nothing here closes or deletes them):\n'
  for n in "${prs[@]}"; do printf 'gh pr close %s %s--comment %s\n' "$n" "${grepo:+--repo $(word "$grepo") }" "$(sq "Merged through the combined PR from $into.")"; done
}

out=$(git switch -q --no-track -c "$into" "$bref" 2>&1) || die 3 "git could not create $into from $base: $out (nothing changed)"
printf 'base     %s at %s; %s made from it and checked out (you were on %s)\n' "$base" "$(git rev-parse --short HEAD)" "$into" "$orig"
for line in ${notes[@]+"${notes[@]}"}; do printf '%s\n' "$line"; done

i=0 merged=0 contained=0
while [ $i -lt ${#revs[@]} ]; do
  before=$(git rev-parse HEAD)
  out=$(git merge --no-ff -m "${msgs[$i]}" "${revs[$i]}" 2>&1); rc=$?
  if [ $rc -eq 0 ]; then
    if [ "$(git rev-parse HEAD)" = "$before" ]; then
      printf 'already  %s: every commit is already on %s\n' "${labels[$i]}" "$into"; contained=$((contained + 1))
    else
      n=$(git rev-list --count HEAD^1..HEAD^2)
      printf 'merged   %s: %s %s\n' "${labels[$i]}" "$n" "$(plural "$n" commit commits)"; merged=$((merged + 1))
    fi
    i=$((i + 1)); continue
  fi
  conflicted=$(git diff --name-only --diff-filter=U 2>/dev/null)
  if [ -z "$conflicted" ]; then
    printf '%s\n' "$out"
    printf '\nFAILED   merging %s into %s (source %s of %s), not a conflict: git refused, its words above. %s holds the merges before it.\n' "${labels[$i]}" "$into" $((i + 1)) ${#revs[@]} "$into"
    drop_line 'To back out'
    exit 5
  fi
  printf '\nCONFLICT merging %s into %s (source %s of %s); the merge is left in progress here to resolve:\n' "${labels[$i]}" "$into" $((i + 1)) ${#revs[@]}
  printf '%s\n' "$conflicted" | sed 's/^/conflicted  /'
  printf 'merged before it: %s\n' "$(join "${labels[@]:0:$i}")"
  printf 'not merged yet: %s\n' "$(join "${labels[@]:$((i + 1))}")"
  printf "\nRead each source's commits and PR. Where both sides changed behaviour, ask the user which wins. Resolve each file, git add it, git commit --no-edit; then merge the rest in this order:\n"
  j=$((i + 1))
  while [ $j -lt ${#revs[@]} ]; do printf 'git merge --no-ff -m %s %s\n' "$(sq "${msgs[$j]}")" "$(word "${revs[$j]}")"; j=$((j + 1)); done
  drop_line 'To drop the attempt instead'
  pr_block 'once every merge above is committed and '
  exit 1
done

printf 'done     %s = %s + %s %s' "$into" "$bname" "$merged" "$(plural "$merged" merge merges)"
[ "$contained" -eq 0 ] || printf ', %s already contained' "$contained"
printf '; you are on it now (back: %s)\n' "$back"
pr_block
exit 0
