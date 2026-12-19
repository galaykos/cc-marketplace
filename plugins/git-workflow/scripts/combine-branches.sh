#!/usr/bin/env bash
# combine-branches.sh --base <branch> --into <new-branch> [--title <text>] <branch | PR number>... — makes <new-branch> from the base and merges each source into it in the order given (--no-ff), stopping at the first conflict; never pushes, closes or deletes, and prints the push, gh pr create and gh pr close commands for the user's go-ahead.
# Exit 0 combined, 1 a conflict (left in progress on <new-branch>, branch and files named), 2 usage, 3 refused with nothing changed (not a repository, uncommitted or untracked files, an operation in progress, <new-branch> exists here or on a remote), 4 nothing changed: the base or a source is not a branch, or a PR cannot be read (gh missing or failing, not open, head not fetched), 5 a merge failed without a conflict (git's words printed).
# Misses: anything since the last fetch (a PR merges the head gh names, a branch its local copy, said when behind its upstream), a source PR's own base, conflicts against a base that moved since the fetch, and whether the combined tree passes its checks.
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/scripts/combine-branches.sh
set -uo pipefail
PROG=combine-branches

die() { printf '%s: %s\n' "$PROG" "$2" >&2; exit "$1"; }
usage() { die 2 "usage error: $1 (usage: combine-branches.sh --base <branch> --into <new-branch> [--title <text>] <branch | PR number>...)"; }
sq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
word() { case "$1" in '' | *[!A-Za-z0-9._/@+=,:-]*) sq "$1" ;; *) printf '%s' "$1" ;; esac; }
plural() { [ "$1" = 1 ] && printf '%s' "$2" || printf '%s' "$3"; }
join() { local out="" x; for x in "$@"; do out="$out${out:+, }$x"; done; printf '%s' "${out:-none}"; }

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
dirty=$(git status --porcelain 2>/dev/null) || die 3 "git status failed; nothing changed"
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
case "$bref" in
  refs/heads/*) bname=${bref#refs/heads/}; remote=$(git config "branch.$bname.remote" 2>/dev/null) || remote=origin ;;
  *) r=${bref#refs/remotes/}; remote=${r%%/*}; bname=${r#*/} ;;
esac
[ "$remote" = . ] && remote=origin
behind_note "$bref" "$base"

keys=() revs=() labels=() msgs=() items=() prs=()
for s in "${srcs[@]}"; do
  n=${s#\#}
  case "$n" in '' | *[!0-9]*) n="" ;; esac
  if [ -n "$n" ]; then
    key="pr:$n"
    command -v gh >/dev/null 2>&1 || die 4 "gh is not installed, so PR #$n cannot be read; name its branch instead (nothing changed)"
    row=$(gh pr view "$n" --json number,state,headRefOid,headRefName,baseRefName,title --jq '[.number,.state,.headRefOid,.headRefName,.baseRefName,.title]|@tsv' 2>&1) ||
      die 4 "gh could not read PR #$n: $(printf '%s' "$row" | head -n 3 | tr '\n' ' ')(nothing changed)"
    IFS=$'\t' read -r _ pstate poid phead _ ptitle <<<"$row"
    [ "$pstate" = OPEN ] || die 4 "PR #$n is ${pstate:-unreadable}, not open (nothing changed)"
    git cat-file -e "$poid^{commit}" 2>/dev/null ||
      die 4 "PR #$n's head ${poid:0:7} ($phead) is not in this repository; fetch it first: git fetch $remote pull/$n/head (nothing changed)"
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
orig=$(git symbolic-ref -q --short HEAD) && back="git switch $(word "$orig")" ||
  { orig=$(git rev-parse --short HEAD); back="git switch --detach $orig"; }

pr_block() { # [<when>]: what must be true before the commands run, beyond the user's go-ahead
  local i=0 n
  printf '\nnot pushed, no PR opened; when the user says so, %safter the full suite passes on %s:\n' "${1:-}" "$into"
  git remote get-url "$remote" >/dev/null 2>&1 || printf 'note     no remote named %s here: the push needs one\n' "$remote"
  printf 'git push -u %s %s\n' "$(word "$remote")" "$(word "$into")"
  printf "gh pr create --base %s --head %s --title %s --body-file - <<'COMBINED_PR_BODY'\n" "$(word "$bname")" "$(word "$into")" "$(sq "$title")"
  printf 'Combines %s %s onto %s, merged in this order with --no-ff so each stays its own merge commit:\n\n' "${#items[@]}" "$(plural ${#items[@]} source sources)" "$bname"
  while [ $i -lt ${#items[@]} ]; do printf '%s. %s\n' $((i + 1)) "${items[$i]}"; i=$((i + 1)); done
  if [ ${#prs[@]} -gt 0 ]; then
    printf '\nClose %s after this PR merges, not before: until then %s.\n' "$(join "${prs[@]/#/#}")" "$(plural ${#prs[@]} 'it stays the record of its change' 'each stays the record of its change')"
  fi
  printf 'COMBINED_PR_BODY\n'
  [ ${#prs[@]} -gt 0 ] || return 0
  printf '\nafter the combined PR merges, close the PR sources (nothing here closes or deletes them):\n'
  for n in "${prs[@]}"; do printf 'gh pr close %s --comment %s\n' "$n" "$(sq "Merged through the combined PR from $into.")"; done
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
    exit 5
  fi
  printf '\nCONFLICT merging %s into %s (source %s of %s); the merge is left in progress here to resolve:\n' "${labels[$i]}" "$into" $((i + 1)) ${#revs[@]}
  printf '%s\n' "$conflicted" | sed 's/^/conflicted  /'
  printf 'merged before it: %s\n' "$(join "${labels[@]:0:$i}")"
  printf 'not merged yet: %s\n' "$(join "${labels[@]:$((i + 1))}")"
  printf "\nResolve each file from both sides' intent (read each source's commits and PR), git add it, git commit --no-edit; then merge the rest in this order:\n"
  j=$((i + 1))
  while [ $j -lt ${#revs[@]} ]; do printf 'git merge --no-ff -m %s %s\n' "$(sq "${msgs[$j]}")" "$(word "${revs[$j]}")"; j=$((j + 1)); done
  printf 'To drop the attempt instead (the user decides; it deletes only the branch this run made): git merge --abort && %s && git branch -D %s\n' "$back" "$(word "$into")"
  pr_block 'once every merge above is committed and '
  exit 1
done

printf 'done     %s = %s + %s %s' "$into" "$bname" "$merged" "$(plural "$merged" merge merges)"
[ "$contained" -eq 0 ] || printf ', %s already contained' "$contained"
printf '; you are on it now (back: %s)\n' "$back"
pr_block
exit 0
