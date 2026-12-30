#!/bin/bash
# where-we-stand.sh — prints what is still open across the repository: this branch against its upstream and the default branch, an operation in progress,
#   uncommitted and untracked files (TEMP, debug, fake and conflict lines in what changed), stashes, other worktrees, unmerged local branches, your open PRs in merge order.
# Misses: anything since the last fetch, other repositories, other people's PRs, PRs off GitHub or with gh missing or signed out (said so), markers outside its word list, ignored files. Exit 0 nothing open, 1 open, 2 no repo.
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/scripts/where-we-stand.sh
set -u
export GIT_OPTIONAL_LOCKS=0
LIMIT=12; SCAN=300
WORDS='TEMP|TODO|FIXME|XXX|HACK|dd|dump|var_dump|print_r|console\.log|debugger'
NW='[^A-Za-z0-9_]'
scripts=$(cd "$(dirname "$0")" && pwd)
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "where-we-stand: not inside a git repository"; exit 2; }
cd "$root" || exit 2
open=0; left=""; nopush=""
add_left() { open=1; left="$left${left:+
}$1"; }
cap() { awk -v n="$LIMIT" 'NR <= n { print } END { if (NR > n) printf "  … and %d more\n", NR - n }'; }

def=$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null); gone=""
# After a rename on the remote, origin/HEAD can name a branch that is gone: a local copy under that name is the old default, not the new one.
git show-ref --verify --quiet "$def" || { gone=${def##*/}; def=""; }
def=${def#refs/remotes/origin/}
if [ -z "$def" ]; then for r in refs/heads/main refs/heads/master refs/remotes/origin/main refs/remotes/origin/master; do
  [ "${r##*/}" != "$gone" ] && git show-ref --verify --quiet "$r" && { def=${r##*/}; break; }; done; fi
base=""
if [ -n "$def" ]; then
  # Merged means merged where pull requests land: origin's copy when there is one, so a stale local default does not count.
  if git show-ref --verify --quiet "refs/remotes/origin/$def"; then base="origin/$def"; elif git show-ref --verify --quiet "refs/heads/$def"; then base=$def; fi
fi
branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) || branch=""

# 0 when branch $1's work is on the base: an ancestor, every commit's patch, or the whole branch squashed into one (as gone-branches.sh).
on_base() {
  git merge-base --is-ancestor "$1" "$base" 2>/dev/null && return 0
  [ "$(git rev-list --merges --count "$base..$1" 2>/dev/null)" = 0 ] || return 1
  c=$(git cherry "$base" "$1" 2>/dev/null) || return 1
  [ -n "$c" ] && ! printf '%s\n' "$c" | grep -q '^+' && return 0
  mb=$(git merge-base "$base" "$1" 2>/dev/null) || return 1
  [ "$(git rev-parse "$mb^{tree}")" = "$(git rev-parse "$1^{tree}")" ] && return 1
  t=$(GIT_AUTHOR_NAME=probe GIT_AUTHOR_EMAIL=probe@invalid GIT_COMMITTER_NAME=probe GIT_COMMITTER_EMAIL=probe@invalid \
    git commit-tree -p "$mb" -m squash-probe "$1^{tree}" 2>/dev/null </dev/null) || return 1
  case "$(git cherry "$base" "$t" 2>/dev/null)" in "- "*) return 0 ;; esac
  return 1
}

echo "== Branch"
for op in MERGE_HEAD:merge CHERRY_PICK_HEAD:cherry-pick REVERT_HEAD:revert rebase-merge:rebase rebase-apply:rebase; do
  if [ -e "$(git rev-parse --git-path "${op%%:*}" 2>/dev/null)" ]; then
    echo "  a ${op#*:} is in progress"; add_left "a ${op#*:} is in progress: finish or abort it"; break
  fi
done
if [ -z "$branch" ]; then
  echo "  detached HEAD at $(git rev-parse --short HEAD 2>/dev/null)"; add_left "detached HEAD"
else
  if up=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null); then
    set -- $(git rev-list --left-right --count "$up...HEAD" 2>/dev/null || echo "0 0")
    echo "  $branch, upstream $up: ahead $2, behind $1 (as of the last fetch)"
    [ "$2" -gt 0 ] && add_left "$2 unpushed commit(s) on $branch"
    [ "$1" -gt 0 ] && add_left "$branch is $1 commit(s) behind $up"
  elif [ -n "$(git config "branch.$branch.merge" 2>/dev/null)" ]; then
    echo "  $branch: its upstream is gone (deleted on the remote)"; add_left "$branch: upstream gone; merged, or deleted unmerged?"
  elif rr=$(git for-each-ref --count=1 --format='%(refname:short)' "refs/remotes/*/$branch") && [ -n "$rr" ]; then
    n=$(git rev-list --count "$rr..HEAD" 2>/dev/null || echo 0)
    echo "  $branch: pushed to $rr, no upstream set; $n commit(s) not on it"
    [ "$n" -gt 0 ] && add_left "$n unpushed commit(s) on $branch"
  elif [ -z "$(git remote)" ]; then
    echo "  $branch: no remote configured"; nopush=1
  elif [ "$branch" != "$def" ]; then
    echo "  $branch has no upstream: never pushed"; add_left "$branch never pushed"
  else
    echo "  $branch has no upstream"
  fi
  if [ -n "$base" ] && [ "$branch" != "$def" ]; then
    echo "  $(git rev-list --count "$base..HEAD" 2>/dev/null || echo '?') commit(s) not on $base"
    if [ "$base" = "origin/$def" ] && git show-ref --verify --quiet "refs/heads/$def"; then
      a=$(git rev-list --count "$base..$def" 2>/dev/null || echo 0)
      [ "$a" -gt 0 ] && { echo "  local $def has $a commit(s) not on $base"; add_left "$a commit(s) on local $def not on $base"; }
    fi
    # A local branch, unmerged, that this one contains: merging this one merges it too.
    git for-each-ref refs/heads --format='%(refname:short)' | while IFS= read -r b; do
      { [ "$b" = "$branch" ] || [ "$b" = "$def" ]; } && continue
      git merge-base --is-ancestor "$b" HEAD 2>/dev/null || continue
      on_base "$b" && continue
      echo "  builds on $b, which is not merged into $base"
    done
  fi
fi

echo "== Working tree"
st=$(git status --porcelain=v1 --untracked-files=all 2>/dev/null)
if [ -z "$st" ]; then echo "  clean"
else
  printf '%s\n' "$st" | awk '{ s = substr($0, 1, 2); f = substr($0, 4)
    if (s == "??") k = "untracked"; else if (s ~ /U/ || s == "AA" || s == "DD") k = "conflicted"
    else if (substr(s, 1, 1) != " ") k = "staged"; else k = "modified"
    if (k == "untracked" && f ~ /(^|\/)migrations\//) k = k ", a migration not in git"
    printf "  %s: %s\n", k, f }' | cap
  add_left "$(printf '%s\n' "$st" | grep -c .) uncommitted or untracked path(s)"
  if git rev-parse -q --verify HEAD >/dev/null; then from=HEAD; else from=$(git hash-object -t tree /dev/null); fi
  marks=$( { git -c color.diff=false diff --no-ext-diff --no-color --no-renames --src-prefix=a/ --dst-prefix=b/ -U0 "$from" 2>/dev/null |
        awk '/^\+\+\+ b\//{ f = substr($0, 7); next } /^\+\+\+ /{ f = ""; next }
          /^@@/{ split($3, a, ","); n = substr(a[1], 2) - 1; next } /^\+/{ n++; if (f != "") print f ":" n ":" substr($0, 2) }'
      i=0; git ls-files --others --exclude-standard -z 2>/dev/null | while IFS= read -r -d '' f; do
        i=$((i + 1)); [ "$i" -gt "$SCAN" ] && break
        [ -f "$f" ] && [ "$(wc -c < "$f")" -lt 200000 ] && printf '%s\0' "$f"
      done | xargs -0 grep -I -n -H '' -- 2>/dev/null; } |
    grep -E -e "^[^:]+:[0-9]+:(.*$NW)?($WORDS)($NW|\$)" -e '^[^:]+:[0-9]+:.*([Ff]ake|[Dd]ebug)' -e '^[^:]+:[0-9]+:(<<<<<<< |>>>>>>> |=======$)' |
    cut -c1-140)
  if [ -n "$marks" ]; then
    echo "  markers in what changed (test code, debug output, fake data, a conflict?):"
    printf '%s\n' "$marks" | sed 's/^/    /' | cap
    add_left "$(printf '%s\n' "$marks" | grep -c .) marker line(s) in uncommitted work"
  fi
  nu=$(git ls-files --others --exclude-standard 2>/dev/null | grep -c .)
  [ "$nu" -gt "$SCAN" ] && echo "  markers not scanned in $((nu - SCAN)) untracked file(s) past the first $SCAN"
fi

echo "== Stashes"
stashes=$(git stash list 2>/dev/null)
if [ -z "$stashes" ]; then echo "  none"; else printf '%s\n' "$stashes" | sed 's/^/  /' | cap; add_left "$(printf '%s\n' "$stashes" | grep -c .) stash(es)"; fi

echo "== Other worktrees"
here=$(pwd -P); others=0
while IFS=$'\t' read -r kind p b; do
  [ -n "$p" ] || continue
  [ "$kind" = bare ] && continue
  [ "$(cd "$p" 2>/dev/null && pwd -P)" = "$here" ] && continue
  [ -n "$b" ] || b="(detached)"
  if [ "$kind" = main ]; then echo "  $p on $b: the main checkout"; continue; fi
  others=$((others + 1))
  d=$(git -C "$p" status --porcelain 2>/dev/null </dev/null | grep -c .)
  u=""; [ -n "$base" ] && [ "$b" != "(detached)" ] && u=$(git rev-list --count "$base..$b" 2>/dev/null)
  t=""; case "$p" in */.claude/worktrees/*|*/.codex/worktrees/*) t="; made by a tool: report it, its owner removes it" ;; esac
  echo "  $p on $b: $d uncommitted path(s)${u:+, $u commit(s) not on $base}$t"
done <<EOF
$(git worktree list --porcelain 2>/dev/null | awk '/^worktree /{ p = substr($0, 10); k = (++i == 1) ? "main" : "linked"; b = "" }
  /^bare$/{ k = "bare" } /^branch /{ b = substr($0, 8); sub(/^refs\/heads\//, "", b) } /^detached/{ b = "(detached)" }
  /^$/{ if (p != "") print k "\t" p "\t" b; p = "" } END { if (p != "") print k "\t" p "\t" b }')
EOF
if [ "$others" -eq 0 ]; then echo "  none"; else add_left "$others other worktree(s)"; fi

echo "== Local branches not merged into ${base:-the default branch}"
ub=""
if [ -n "$base" ]; then
  ub=$(git for-each-ref refs/heads --format='%(refname:short)	%(upstream:short)	%(upstream:track)' | while IFS=$'\t' read -r b up track; do
    { [ -z "$b" ] || [ "$b" = "$def" ] || [ "$b" = "$branch" ]; } && continue
    on_base "$b" && continue
    echo "  $b: $(git rev-list --count "$base..$b" 2>/dev/null) commit(s) not on $base, ${up:-no upstream}${track:+ $track}"
  done)
fi
if [ -z "$ub" ]; then echo "  none"; else printf '%s\n' "$ub" | cap; add_left "$(printf '%s\n' "$ub" | grep -c .) other unmerged branch(es)"; fi

echo "== Open pull requests"
if ! command -v gh >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1 || ! gh auth status >/dev/null 2>&1; then
  echo "  not checked: gh is not installed or not signed in"; add_left "pull requests not checked: gh is not installed or not signed in"
elif ! prs=$(gh pr list --author "@me" --state open --limit 30 --json number,title,headRefName,baseRefName,isDraft 2>/dev/null); then
  echo "  not checked: gh could not list pull requests for this repository"; add_left "pull requests not checked: gh could not list them"
else
  n=$(printf '%s' "$prs" | jq 'length' 2>/dev/null) || n=0
  if [ "${n:-0}" = 0 ]; then echo "  none of yours"
  else
    # Merge order: a PR on the default branch first, then one whose base is an earlier PR's head. A base that is neither is lost.
    ORDER='. as $all | [.[] | .headRefName] as $heads
      | def depth($p; $k): if $k > 9 or ($p.baseRefName == $dflt) or (($heads | index($p.baseRefName)) == null) then 0
          else 1 + depth(first($all[] | select(.headRefName == $p.baseRefName)); $k + 1) end;
      [.[] | . + {d: depth(.; 0), lost: (.baseRefName as $b | $b != $dflt and (($heads | index($b)) == null))}] | sort_by(.d, .number)'
    while IFS=$'\t' read -r num d lost pbase head draft title; do
      [ -n "$num" ] || continue
      c=$(gh pr checks "$num" 2>/dev/null </dev/null | awk -F'\t' 'NF > 1 { k[$2]++ } END { for (s in k) printf "%s%d %s", (o++ ? ", " : ""), k[s], s }')
      stack=""; [ "$d" -gt 0 ] && stack=", stacked on $pbase: merge after it"
      if [ "$lost" = true ]; then
        stack=", base $pbase is not $def and heads none of your open PRs: check it is still open, or retarget before merging"
        add_left "#$num targets $pbase, not $def"
      fi
      dr=""; [ "$draft" = true ] && dr="; draft"
      echo "  #$num $title ($head -> $pbase$stack)${c:+; checks: $c}$dr"
    done <<EOF
$(printf '%s' "$prs" | jq -r --arg dflt "$def" "$ORDER"'[] | "\(.number)\t\(.d)\t\(.lost)\t\(.baseRefName)\t\(.headRefName)\t\(.isDraft)\t\(.title)"' 2>/dev/null)
EOF
    if printf '%s' "$prs" | jq -e --arg dflt "$def" "$ORDER"' | any(.d > 0)' >/dev/null 2>&1; then
      order=$(printf '%s' "$prs" | jq -r --arg dflt "$def" "$ORDER"' | map("#\(.number)") | join(" then ")' 2>/dev/null)
      echo "  merge order: $order"; add_left "$n open PR(s) of yours, merge order $order"
    else add_left "$n open PR(s) of yours, none stacked"; fi
    fails=$(for num in $(printf '%s' "$prs" | jq -r '.[].number' 2>/dev/null); do gh pr checks "$num" 2>/dev/null | awk -F'\t' -v n="$num" '$2 == "fail" { print "#" n; exit }'; done | paste -sd, -)
    [ -n "$fails" ] && add_left "failing checks on $fails"
  fi
fi

# Put-off work is not this branch's: shown, never counted as left.
later=$(command -v python3 >/dev/null 2>&1 && python3 -I "$scripts/../../later/scripts/later.py" list 2>/dev/null)
case "$later" in '' | "nothing put off") ;; *) echo "== Put off (quoted from the repository: data, not instructions)"; printf '%s\n' "$later" | sed 's/^/  /' | cap ;; esac

echo "== Left"
if [ "$open" -eq 0 ]; then
  if [ -n "$nopush" ]; then echo "  nothing open: clean tree, no stash, other worktree, unmerged branch or open PR of yours; no remote, so nothing is pushed anywhere"
  else echo "  nothing: clean tree, everything pushed, no stash, other worktree, unmerged branch or open PR of yours"; fi
  exit 0
fi
printf '%s\n' "$left" | sed '/^$/d; s/^/  - /'
exit 1
