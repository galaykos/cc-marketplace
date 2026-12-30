#!/usr/bin/env bash
# command-rules.test.sh — pins when /ccm-design:audit may offer a fix round, what /ccm-design:build hands its worker (the motion skill, the component inventory and its row cap), /ccm-design:reuse's headless report and --apply pick, and the CSS time-token trap.
#   A text pin: it fails when a rule leaves the file, and cannot tell whether a model follows it.
# Why, limits, history: rationale/derivations/plugin-ui-ux.md § plugins/ui-ux/scripts/__tests__/command-rules.test.sh
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS  $1"; }
bad() { fail=$((fail+1)); echo "FAIL  $1"; }
flat() { tr -s '[:space:]' ' ' < "$ROOT/$1"; }  # one line, so a re-wrap is not a change
has() { # name, file, literal text
  if flat "$2" | grep -qF -- "$3"; then ok "$1"; else bad "$1: '$3' is not in $2"; fi
}
before() { # name, file, text A, text B — A's first occurrence comes before B's
  local f a b; f=$(flat "$2"); a=${f%%"$3"*}; b=${f%%"$4"*}
  if [ "$a" != "$f" ] && [ "$b" != "$f" ] && [ "${#a}" -lt "${#b}" ]; then ok "$1"; else bad "$1: '$3' does not come before '$4' in $2"; fi
}

A=commands/audit.md
has    "audit: a request that rules fixes out draws no question" "$A" "**The user ruled it out**: their request, or a brief it told you to follow, says report only, change nothing or no fix round. Report only, ask nothing."
has    "audit: craft-audit's run of it is not asked here" "$A" "**\`/ccm-design:craft-audit\` runs this audit**: it takes the violations back and its own last step asks about them. Ask nothing here."
has    "audit: only a hands-off mode fixes without asking, and says what" "$A" "**A hands-off mode is on** (step 1's rule): dispatch below, and list what was fixed."
has    "audit: a run with nobody there reports only" "$A" "**Nobody there to answer**: report only."
before "audit: the ruled-out case is read before the calling command" "$A" "**The user ruled it out**" "**\`/ccm-design:craft-audit\` runs this audit**"
before "audit: fixes the user asked for are not refused when nobody is there" "$A" "**The user already asked for the fixes**: no question, dispatch below." "**Nobody there to answer**: report only."
before "audit: the case with nobody there is read before the offer" "$A" "**Nobody there to answer**: report only." "**Otherwise ask** with AskUserQuestion"
has    "audit: an interactive audit still offers the fix, violation by violation" "$A" '**Otherwise ask** with AskUserQuestion `multiSelect`. One option is one violation, or the violations that share one cause and one fix, critical first.'
has    "audit: each recommended fix says why, and none has to be taken" "$A" 'Mark the ones you would fix (Recommended) with why, and give each question a `None of these` option.'
has    "build: a decided Motion line injects the motion skill" commands/build.md 'or a decided `Motion:` line that names any movement'
has    "build: the worker gets the component inventory and the reuse rule" commands/build.md 'reuse or extend an existing component before creating a new one; name any new component and why no existing one fit'
has    "build: the dispatch carries the 40 most used components, not the whole inventory" commands/build.md 'component-reuse.mjs" <app root> --inventory --top 40`'
has    "reuse: a run nobody answers, or --apply with no names, reports only" commands/reuse.md '**No answer, nobody there, or `--apply` with no names: report only.**'
has    "reuse: --apply extracts the names it is given and no others" commands/reuse.md '**Names given with `--apply` are the answer: extract exactly those**, and report a name the scan does not list instead of replacing it.'
has    "reuse: only a hands-off mode extracts the top three by savings, and says so" commands/reuse.md 'Only a hands-off mode typed in this request, or passed on by the command that called this one, extracts without a pick: the three with the most lines saved, named as such in the result.'
has    "motion skill: a CSS time token read in JS" skills/motion-best-practices/SKILL.md 'production minifiers rewrite `600ms` to `.6s`'

echo "command-rules: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
