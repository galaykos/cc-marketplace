#!/bin/bash
# where-we-stand.sh — prints what is still open across the repository: this branch against its upstream and the default branch, uncommitted
#   and untracked files (TEMP, debug and fake markers in what changed), stashes, other worktrees, unmerged local branches, open PRs in merge order.
# Misses: anything since the last fetch, other repositories, other people's PRs, PRs off GitHub or with gh missing or signed out (said so), markers outside its word list, ignored files. Exit 0 nothing open, 1 open, 2 no repo.
# Why, limits, history: rationale/derivations/plugin-git-workflow.md § plugins/git-workflow/scripts/where-we-stand.sh
set -u
LIMIT=12
MARKERS='(^|[^A-Za-z0-9_])(TEMP|TODO|FIXME|XXX|HACK|dd|dump|var_dump|print_r|console\.log|debugger)([^A-Za-z0-9_]|$)|[Ff]ake|[Dd]ebug'
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "where-we-stand: not inside a git repository"; exit 2; }
cd "$root" || exit 2
open=0; left=""
add_left() { open=1; left="$left${left:+; }$1"; }
cap() { awk -v n="$LIMIT" 'NR <= n { print } END { if (NR > n) printf "  … and %d more\n", NR - n }'; }

def=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null); def=${def#origin/}
if [ -z "$def" ]; then for b in main master; do git show-ref --verify --quiet "refs/heads/$b" && { def=$b; break; }; done; fi
branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) || branch=""

echo "== Branch"
if [ -z "$branch" ]; then
  echo "  detached HEAD at $(git rev-parse --short HEAD)"; add_left "detached HEAD"
else
  up=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || up=""
  if [ -n "$up" ]; then
    set -- $(git rev-list --left-right --count "$up...HEAD" 2>/dev/null || echo "0 0")
    echo "  $branch, upstream $up: ahead $2, behind $1 (as of the last fetch)"
    [ "$2" -gt 0 ] && add_left "$2 unpushed commit(s) on $branch"
    [ "$1" -gt 0 ] && add_left "$branch is $1 commit(s) behind $up"
  else
    echo "  $branch has no upstream: never pushed"; [ "$branch" != "$def" ] && add_left "$branch never pushed"
  fi
  if [ -n "$def" ] && [ "$branch" != "$def" ]; then
    echo "  $(git rev-list --count "$def..HEAD" 2>/dev/null || echo '?') commit(s) not on $def"
    # A local branch, unmerged into the default, that this one contains: merging this one merges it too.
    git for-each-ref refs/heads --format='%(refname:short)' | while IFS= read -r b; do
      { [ "$b" = "$branch" ] || [ "$b" = "$def" ]; } && continue
      git merge-base --is-ancestor "$b" HEAD 2>/dev/null || continue
      git merge-base --is-ancestor "$b" "$def" 2>/dev/null && continue
      echo "  builds on $b, which is not merged into $def"
    done
  fi
fi

echo "== Working tree"
st=$(git status --porcelain=v1 --untracked-files=all 2>/dev/null)
if [ -z "$st" ]; then echo "  clean"
else
  printf '%s\n' "$st" | awk '{ s = substr($0, 1, 2); f = substr($0, 4)
    k = (s == "??") ? "untracked" : (substr(s, 1, 1) != " " ? "staged" : "modified")
    if (k == "untracked" && f ~ /(^|\/)migrations\//) k = k ", a migration not in git"
    printf "  %s: %s\n", k, f }' | cap
  add_left "$(printf '%s\n' "$st" | grep -c .) uncommitted or untracked path(s)"
  marks=$( { git diff -U0 HEAD 2>/dev/null | awk '/^\+\+\+ b\//{ f = substr($0, 7) } /^@@/{ split($3, a, ","); n = substr(a[1], 2) - 1 } /^\+[^+]/{ n++; print f ":" n ":" substr($0, 2) }'
      git ls-files --others --exclude-standard -z 2>/dev/null | while IFS= read -r -d '' f; do
        [ -f "$f" ] && [ "$(wc -c < "$f")" -lt 200000 ] && grep -I -n '' "$f" 2>/dev/null | sed "s#^#$f:#"
      done; } | grep -E "^[^:]+:[0-9]+:.*($MARKERS)" | cut -c1-140)
  if [ -n "$marks" ]; then
    echo "  markers in what changed (test code, debug output, fake data?):"
    printf '%s\n' "$marks" | sed 's/^/    /' | cap
    add_left "$(printf '%s\n' "$marks" | grep -c .) marker line(s) in uncommitted work"
  fi
fi

echo "== Stashes"
stashes=$(git stash list 2>/dev/null)
if [ -z "$stashes" ]; then echo "  none"; else printf '%s\n' "$stashes" | sed 's/^/  /' | cap; add_left "$(printf '%s\n' "$stashes" | grep -c .) stash(es)"; fi

echo "== Other worktrees"
here=$(pwd -P); others=0
while IFS=$'\t' read -r p b; do
  [ -n "$p" ] || continue
  [ "$(cd "$p" 2>/dev/null && pwd -P)" = "$here" ] && continue
  others=$((others + 1))
  d=$(git -C "$p" status --porcelain 2>/dev/null | grep -c .)
  u=""; [ -n "$def" ] && [ "$b" != "(detached)" ] && u=$(git rev-list --count "$def..$b" 2>/dev/null)
  t=""; case "$p" in */.claude/worktrees/*|*/.codex/worktrees/*) t="; made by a tool: report it, its owner removes it" ;; esac
  echo "  $p on $b: $d uncommitted path(s)${u:+, $u commit(s) not on $def}$t"
done <<EOF
$(git worktree list --porcelain 2>/dev/null | awk '/^worktree /{ p = substr($0, 10) } /^branch /{ b = substr($0, 8); sub(/^refs\/heads\//, "", b) } /^detached/{ b = "(detached)" } /^$/{ if (p != "") print p "\t" b; p = ""; b = "" } END { if (p != "") print p "\t" b }')
EOF
if [ "$others" -eq 0 ]; then echo "  none"; else add_left "$others other worktree(s)"; fi

echo "== Local branches not merged into ${def:-the default branch}"
ub=""
if [ -n "$def" ]; then
  ub=$(git for-each-ref refs/heads --format='%(refname:short)	%(upstream:short)	%(upstream:track)' | while IFS=$'\t' read -r b up track; do
    { [ -z "$b" ] || [ "$b" = "$def" ] || [ "$b" = "$branch" ]; } && continue
    git merge-base --is-ancestor "$b" "$def" 2>/dev/null && continue
    echo "  $b: $(git rev-list --count "$def..$b" 2>/dev/null) commit(s) not on $def, ${up:-no upstream}${track:+ $track}"
  done)
fi
if [ -z "$ub" ]; then echo "  none"; else printf '%s\n' "$ub" | cap; add_left "$(printf '%s\n' "$ub" | grep -c .) other unmerged branch(es)"; fi

echo "== Open pull requests"
if command -v gh >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  if ! prs=$(gh pr list --author "@me" --state open --limit 30 --json number,title,headRefName,baseRefName,isDraft 2>/dev/null); then
    echo "  not checked: gh could not list pull requests for this repository"; prs="[]"; n=0
  else n=$(printf '%s' "$prs" | jq 'length' 2>/dev/null) || n=0; [ "${n:-0}" = 0 ] && echo "  none of yours"; fi
  if [ "${n:-0}" != 0 ]; then
    # Merge order: a PR whose base is the default branch first, then one whose base is an earlier PR's head (stacked).
    ORDER='. as $all | [.[] | .headRefName] as $heads
      | def depth($p; $k): if $k > 9 or ($p.baseRefName == $def) or (($heads | index($p.baseRefName)) == null) then 0
          else 1 + depth(first($all[] | select(.headRefName == $p.baseRefName)); $k + 1) end;
      [.[] | . + {d: depth(.; 0)}] | sort_by(.d, .number)'
    while IFS=$'\t' read -r num d base head draft title; do
      c=$(gh pr checks "$num" 2>/dev/null | awk -F'\t' 'NF > 1 { k[$2]++ } END { for (s in k) printf "%s%d %s", (o++ ? ", " : ""), k[s], s }')
      stack=""; [ "$d" -gt 0 ] && stack=", stacked on $base: merge after it"
      dr=""; [ "$draft" = true ] && dr="; draft"
      echo "  #$num $title ($head -> $base$stack)${c:+; checks: $c}$dr"
    done <<EOF
$(printf '%s' "$prs" | jq -r --arg def "$def" "$ORDER"'[] | "\(.number)\t\(.d)\t\(.baseRefName)\t\(.headRefName)\t\(.isDraft)\t\(.title)"' 2>/dev/null)
EOF
    if printf '%s' "$prs" | jq -e --arg def "$def" "$ORDER"' | any(.d > 0)' >/dev/null 2>&1; then
      order=$(printf '%s' "$prs" | jq -r --arg def "$def" "$ORDER"' | map("#\(.number)") | join(" then ")' 2>/dev/null)
      echo "  merge order: $order"; add_left "$n open PR(s) of yours, merge order $order"
    else add_left "$n open PR(s) of yours, none stacked"; fi
    fails=$(for num in $(printf '%s' "$prs" | jq -r '.[].number' 2>/dev/null); do gh pr checks "$num" 2>/dev/null | awk -F'\t' -v n="$num" '$2 == "fail" { print "#" n; exit }'; done | paste -sd, -)
    [ -n "$fails" ] && add_left "failing checks on $fails"
  fi
else
  echo "  not checked: gh is not installed or not signed in"
fi

echo "== Left"
if [ "$open" -eq 0 ]; then echo "  nothing: clean tree, everything pushed, no stash, worktree, unmerged branch or open PR"; exit 0; fi
printf '%s\n' "$left" | tr ';' '\n' | sed 's/^ */  - /'
exit 1
