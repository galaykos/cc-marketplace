#!/usr/bin/env bash
# plugin-tests.sh — runs the harnesses in tests/ against a copy of plugins/ccm-* in a scratch folder, laid out as they were written for (tests/<plugin>/<part>/ as the part's scripts/__tests__/, the old plugin names as links), and fails on a red one or one that runs past $LIMIT seconds; when git tracks a harness that is not on disk it names it and runs nothing.
# Misses: a case a harness skips itself; a harness that hangs where there is no timeout command (stock macOS); a harness green only after another ran; a skill, command or agent that NAMES does not list, which no part links. Exit 2 when it cannot run.
# Why, limits, history: rationale/derivations/scripts.md § scripts/plugin-tests.sh

set -uo pipefail
LIMIT=${PLUGIN_TESTS_LIMIT:-600} # seconds a harness gets; the slowest took 351 s in CI on 2026-12-10

# "<plugin>/<part> <folder> <old name>...": what each old plugin had. old=new was renamed, old@host is a guide now: <host>/references/<old>/guide.md.
NAMES='
ccm-code/api-design commands check drift review=api-review scaffold
ccm-code/api-design skills api-design api-docs-first
ccm-code/code-review agents analyzer-expert code-reviewer
ccm-code/code-review commands comment-review review
ccm-code/code-review skills analyzer-triage code-smells comment-discipline reuse-hygiene
ccm-code/database agents database-engineer
ccm-code/database skills mariadb-best-practices@sql-best-practices sql-best-practices
ccm-code/devops agents devops-engineer devops-reviewer
ccm-code/devops commands init review=devops-review
ccm-code/devops skills compose-init devops-practices docker-best-practices
ccm-code/laravel agents backend-engineer
ccm-code/laravel skills inertia-best-practices laravel-best-practices
ccm-code/resilience commands review=resilience-review
ccm-code/resilience skills concurrency-safety error-handling-design event-driven@resilience-design observability-design@resilience-design performance-tuning resilience-design
ccm-code/security agents security-engineer
ccm-code/security commands review=security-audit
ccm-code/security skills api-auth data-privacy@security-review security-review threat-modeling
ccm-code/stack-scan commands audit report
ccm-code/stack-scan skills installed-versions package-hygiene vercel-skills-scout
ccm-code/web-dev agents frontend-reviewer web-developer
ccm-code/web-dev skills nextjs-best-practices react-native-best-practices vite-best-practices
ccm-design/craft-layer agents craft-reviewer creative-director
ccm-design/craft-layer commands audit=craft-audit craft motion=motion-kit research sections
ccm-design/craft-layer skills asset-sourcing creative-direction design-research information-design motion-tiers scroll-orchestration section-decisions threejs-best-practices ultra-craft
ccm-design/design-kit skills artifact design film in-codebase motion slides system
ccm-design/ui-libraries skills aceternity-best-practices@component-libraries astryx-best-practices@component-libraries component-libraries mui-best-practices@component-libraries primereact-best-practices@component-libraries reui-best-practices
ccm-design/ui-ux agents a11y-engineer ui-ux-engineer ui-ux-reviewer
ccm-design/ui-ux commands audit build reuse theme
ccm-design/ui-ux skills a11y-audit component-api design-tokens motion-best-practices shadcn-best-practices shadcn-theming tailwind-best-practices theming-system
ccm-guard/candor commands check level
ccm-guard/candor skills straight-talk terse-output
ccm-guard/secret-scanning commands scan
ccm-guard/secret-scanning skills secret-scanning
ccm-updater/plugin-updater skills update-plugins
ccm-work/approaches agents consultant opinion-lens
ccm-work/approaches commands compare opinions
ccm-work/approaches skills approach-deliberation build-vs-buy@approach-deliberation consult pattern-selection@approach-deliberation rollout-planning@approach-deliberation
ccm-work/brain agents indexer
ccm-work/brain commands brain
ccm-work/code-architecture agents architecture-reviewer
ccm-work/code-architecture commands coding-task plan verify work
ccm-work/code-architecture skills coding-entry domain-modeling@system-design drift-review low-cognitive-load plan-before-code solid-principles@low-cognitive-load system-design work-verification yagni-check@low-cognitive-load
ccm-work/debugging agents debugger
ccm-work/debugging commands debug
ccm-work/debugging skills systematic-debugging
ccm-work/git-workflow commands clean-gone finish
ccm-work/git-workflow skills branch-completion review-exchange@branch-completion where-we-stand worktree-isolation@branch-completion
ccm-work/hindsight agents transcript-miner
ccm-work/hindsight skills harvest
ccm-work/overseer commands resume start status
ccm-work/overseer skills overseer
ccm-work/task-runner agents task-executor
ccm-work/task-runner commands plan=dry-run run
ccm-work/task-runner skills behavioral-gate code-redteam delegation-contracts parallel-planning task-execution track-orchestration verification-panels
ccm-work/taskmaster agents context-scout spec-adversary
ccm-work/taskmaster commands brainstorm coverage redteam task taskmaster
ccm-work/taskmaster skills coverage-check erd experience-walkthrough grill spec-redteam task-cards ultra verify-teeth visual-decisions
ccm-work/testing agents test-engineer
ccm-work/testing commands flake-hunt
ccm-work/testing skills tdd@testing-best-practices testing-best-practices
ccm-work/ultra-deep-research agents researcher verifier
ccm-work/ultra-deep-research commands research
ccm-work/ultra-deep-research skills ultra-deep-research
'
# ccm-guard carries one hook of plugin-updater; the part itself, and so plugins/plugin-updater, is ccm-updater's.
LENT=ccm-guard/plugin-updater

die() { echo "plugin-tests: $*" >&2; exit 2; }
usage() { die "usage: plugin-tests.sh [--list] [--shard I/N] [--weights FILE] [--view DIR] [path under tests/ ...]"; }

# pick: of the harnesses on stdin, those of shard I of N: heaviest first, each to the shard holding the fewest seconds. $weights holds "<seconds> <path>" lines; a harness with none weighs 1.
pick() {
  WEIGHED=$weights awk '
    BEGIN { n = split(ENVIRON["WEIGHED"], l, "\n"); for (i = 1; i <= n; i++) if (split(l[i], f, " ") >= 2 && f[1] + 0 > 0) w[f[2]] = f[1] + 0 }
    { print (($0 in w) ? w[$0] : 1) "\t" $0 }' \
    | LC_ALL=C sort -t "$(printf '\t')" -k1,1nr -k2 \
    | awk -F '\t' -v shard="$shard" -v count="$count" '
      { b = 0; for (i = 1; i < count; i++) if (load[i] + 0 < load[b] + 0) b = i; load[b] += $1; if (b == shard + 0) print $2 }' \
    | LC_ALL=C sort
}

# in_view <harness>: its path in the view.
in_view() {
  local plugin part file
  IFS=/ read -r _ plugin part file <<< "$1"
  if [ "$plugin" = all ]; then printf '%s\n' "$1"; else printf '%s\n' "$plugin/parts/$part/scripts/__tests__/$file"; fi
}

# part_hooks <hooks.json> <part>: the entries of that part, as the part's own hooks.json would hold them; nothing when it has none.
part_hooks() {
  jq --arg part "$2" '
    ("${CLAUDE_PLUGIN_ROOT}/parts/" + $part) as $root
    | .hooks
    | map_values(map(.hooks |= map(
        select((.command // "") | contains($root + "/"))
        | .command |= (ltrimstr("CLAUDE_PLUGIN_ROOT=\"" + $root + "\" ") | split($root + "/") | join("${CLAUDE_PLUGIN_ROOT}/")))
      | select(.hooks != [])))
    | with_entries(select(.value != []))
    | select(. != {}) | {hooks: .}' "$1"
}

# build_view <empty dir>
build_view() {
  local view=$1 d plugin part folder names name to ext hooks
  cp -pPR plugins/ccm-* "$view/" && mkdir "$view/plugins" && ln -s "$top/templates" "$top/scripts" "$view/" || die "the plugins were not copied to $view"
  if [ -d tests/all ]; then mkdir "$view/tests" && cp -pPR tests/all "$view/tests/" || die "tests/all was not copied"; fi
  for d in tests/ccm-*/*/; do
    [ -d "$d" ] || continue
    d=${d%/}; part=${d##*/}; plugin=${d%/*}; to=$view/${plugin#tests/}/parts/$part/scripts
    mkdir -p "$to" && cp -pPR "$d" "$to/__tests__" || die "$d was not copied"
  done
  for d in "$view"/ccm-*; do
    for to in plugins templates scripts; do [ -e "$d/$to" ] || ln -s "$view/$to" "$d/$to" || die "no link $d/$to"; done
  done
  for d in "$view"/ccm-*/parts/*; do
    [ -d "$d" ] || continue
    part=${d##*/}; plugin=${d%/parts/*}
    if [ "${plugin##*/}/$part" != "$LENT" ]; then
      [ ! -e "$view/plugins/$part" ] || die "two plugins hold a part named $part"
      ln -s "$d" "$view/plugins/$part" || die "no link plugins/$part"
    fi
    [ -f "$plugin/hooks/hooks.json" ] || continue
    hooks=$(part_hooks "$plugin/hooks/hooks.json" "$part") || die "$plugin/hooks/hooks.json was not read (is jq installed?)"
    [ -z "$hooks" ] || { mkdir -p "$d/hooks" && printf '%s\n' "$hooks" > "$d/hooks/hooks.json"; } || die "no hooks.json for $d"
  done
  while read -r d folder names; do
    plugin=$view/${d%%/*} part=${d#*/}
    [ -n "$d" ] && [ -d "$plugin/parts/$part" ] || continue
    mkdir -p "$plugin/parts/$part/$folder" || die "no folder parts/$part/$folder"
    ext=.md; [ "$folder" != skills ] || ext=''
    for name in $names; do
      case $name in (*=*) to=${name#*=} ;; (*@*) to=${name#*@}/references/${name%@*} ;; (*) to=$name ;; esac
      name=${name%%[=@]*}
      [ -e "$plugin/$folder/$to$ext" ] || die "NAMES has $name of $d at $folder/$to$ext, which is not in ${d%%/*}: correct its row"
      ln -s "$plugin/$folder/$to$ext" "$plugin/parts/$part/$folder/$name$ext" || die "no link parts/$part/$folder/$name$ext"
    done
  done <<< "$NAMES"
}

shard=0 count=1 weights='' list='' view='' only=()
while [ $# -gt 0 ]; do
  case $1 in
    (--list) list=1 ;;
    (--shard) shift; v=${1:-}; shard=${v%/*} count=${v#*/} ;;
    (--weights) shift; weights=$(cat "${1:-}") || die "no weights file ${1:-}" ;;
    (--view) shift; view=${1:-}; [ -n "$view" ] || usage; case $view in (/*) ;; (*) view=$PWD/$view ;; esac ;;
    (-* | '') usage ;;
    (*) only+=("${1%/}") ;;
  esac
  shift
done
case "$shard/$count" in (*[!0-9/]* | /* | */ | */*/*) usage ;; esac
[ "$shard" -lt "$count" ] || usage
cd "$(dirname "$0")/.." && top=$(pwd -P) || exit 2

all=$(find tests -type f -name '*.test.sh' | LC_ALL=C sort)
tracked=$(git ls-files tests) || die "git does not list tests/, so a missing harness would go unseen"
lost=$(LC_ALL=C comm -13 <(printf '%s\n' "$all") <(printf '%s\n' "$tracked" | grep '\.test\.sh$' | LC_ALL=C sort))
[ -z "$lost" ] || die "nothing ran: git tracks harnesses that are not on disk:
$lost"
[ -n "$all" ] || die "no *.test.sh under tests/"
stray=$(printf '%s\n' "$all" | grep -vE '^tests/(all|ccm-[^/]+)/[^/]+/.')
[ -z "$stray" ] || die "not in tests/<plugin>/<part>/ or tests/all/<group>/:
$stray"
if [ "${#only[@]}" -gt 0 ]; then
  picked=''
  for p in "${only[@]}"; do
    hit=$(printf '%s\n' "$all" | P=$p/ awk 'index($0 "/", ENVIRON["P"]) == 1')
    [ -n "$hit" ] || die "no harness at $p"
    picked="$picked$hit
"
  done
  all=$(printf '%s' "$picked" | LC_ALL=C sort -u)
fi
run=$(printf '%s\n' "$all" | pick)
if [ -n "$list" ]; then [ -z "$run" ] || printf '%s\n' "$run"; exit 0; fi

if [ -n "$view" ]; then
  case $view/ in ("$top"/plugins/*) die "--view does not write under plugins/" ;; esac
  mkdir -p "$view" && [ -z "$(ls -A "$view")" ] || die "--view wants a new or empty folder: $view"
  view=$(cd "$view" && pwd -P) || exit 2
  build_view "$view"
  # For bash32-harnesses.sh: each harness and where the view holds it.
  while IFS= read -r t; do printf '%s\t%s\n' "$t" "$view/$(in_view "$t")"; done <<< "$all" > "$view/.harnesses"
  echo "plugin-tests: view built in $view"
  exit 0
fi
[ -n "$run" ] || die "shard $shard/$count holds no harness"
work=$(mktemp -d) && work=$(cd "$work" && pwd -P) || exit 2
trap 'rm -rf "${work:?}"' EXIT
export VIEW=$work/view
mkdir "$VIEW" || exit 2
build_view "$VIEW"

limit=(timeout -k 10 "$LIMIT")
command -v timeout > /dev/null 2>&1 || { limit=(); echo "plugin-tests: no timeout command, so a harness that hangs holds the run"; }
n=0 nred=0 red=''
while IFS= read -r t; do
  n=$((n + 1)); echo "== $t"; s=$(date +%s)
  # Through a file: a process the harness left behind would hold a pipe open.
  (cd "$VIEW" && exec ${limit[@]+"${limit[@]}"} bash "$VIEW/$(in_view "$t")") > "$work/out" 2>&1 < /dev/null; rc=$?
  cat "$work/out"
  echo "-- $t: exit $rc, $(($(date +%s) - s)) s"
  late=''; case $rc in (124 | 137) [ "$(($(date +%s) - s))" -lt "$LIMIT" ] || late=", ended after $LIMIT s" ;; esac
  [ "$rc" -eq 0 ] || { nred=$((nred + 1)); red="$red  $t: exit $rc$late
"; }
done <<< "$run"
[ -z "$red" ] || printf 'plugin-tests: red:\n%s' "$red"
echo "plugin-tests: $n harnesses, $nred red"
[ "$nred" -eq 0 ]
