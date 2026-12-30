#!/usr/bin/env bash
# command-rules.test.sh — pins that /ccm-code:review runs its generic pass once when the host built-in answers late, and when it may offer fixes.
#   A text pin: it fails when a rule leaves the file or moves, and cannot tell whether a model follows it.
# Why, limits, history: rationale/derivations/plugin-code-review.md § plugins/code-review/scripts/__tests__/command-rules.test.sh
set -u
F="$(cd "$(dirname "$0")/../.." && pwd)/commands/review.md"
pass=0; fail=0
text=$(tr -s '[:space:]' ' ' < "$F")  # one line, so a re-wrap is not a change
has() { # <name> <literal text>
  case "$text" in *"$2"*) pass=$((pass+1)); echo "PASS  $1" ;; *) fail=$((fail+1)); echo "FAIL  $1: '$2' is not in commands/review.md" ;; esac
}
order() { # <name> <text>...: each first occurs after the one before it
  local name="$1" rest="$text" t; shift
  for t in "$@"; do
    case "$rest" in *"$t"*) rest=${rest#*"$t"} ;; *) fail=$((fail+1)); echo "FAIL  $name: '$t' is missing or out of order"; return ;; esac
  done
  pass=$((pass+1)); echo "PASS  $name"
}

has   "a built-in that answers later is waited for" "The Skill call can return before the built-in's findings do (the host may run it in the background)"
has   "a built-in that fails, or a headless run that would end first, is the skill absent" "A built-in that fails, is stopped or returns nothing, or a run that would end before it returns (headless), counts as the skill absent."
has   "findings that come after the generic pass started: the first complete set, never a second pass" "whichever set of findings is complete first is the generic pass: leave the other set out, run neither again, and say on \`Checked:\` which one was used and how many findings the other held."
order "the once rule stands with the built-in's, ahead of the pass's items" "**Generic pass — the host's, not a second one.**" "**The generic pass runs once.**" "1. Read every changed hunk"
order "a user who ruled fixes out is asked nothing: that line stands first, ahead of the offer" "the first line that fits settles what gets fixed" "**Fixes are ruled out** (report only, change nothing: their request, a brief it points to, or the review that handed its scope here): the report is the end, with no question." "**Otherwise the user picks**: AskUserQuestion"
has   "an interactive review still offers the fixes, finding by finding" '**Otherwise the user picks**: AskUserQuestion, multiSelect, one finding per option, worst first, up to 4 questions of 4 a call and further calls for the rest, one slot a call being "Stop, fix nothing more".'

has   "REVIEW.md is read from before the change, never the branch under review" 'Read the project'"'"'s review rules once, from before the change: `git show <base>:REVIEW.md`'
has   "REVIEW.md binds every pass, not only the convention pass the built-in replaces" 'When it exists it binds the merged findings of every pass (the built-in'"'"'s, the fan-in'"'"'s, the comment, history and structural passes)'
has   "REVIEW.md reaches reviewers and refuters through the patch file" 'Append its text to the patch file under a `# REVIEW.md (base)` line, so a dispatched reviewer and every refuter, which cannot run git, judge by the same copy.'
has   "the refute checklist reads REVIEW.md from the patch" "a stylistic call not stated in CLAUDE.md, the REVIEW.md copy in the patch file or the surrounding file"

echo "command-rules: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
