#!/usr/bin/env bash
# command-rules.test.sh — pins when /ccm-code:resilience-review may offer a fix round, and which status codes resilience-design retries.
#   A text pin: it fails when a rule leaves the file or moves, and cannot tell whether a model follows it.
# Why, limits, history: rationale/derivations/plugin-resilience.md § plugins/resilience/scripts/__tests__/command-rules.test.sh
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

has   "a user who ruled fixes out is asked nothing" "**Fixes are ruled out**: the request, or a brief the user pointed you to, says report only, change nothing or no fixes. Stop at the report and ask nothing."
order "the first line that fits: ruled out, another command, asked for, headless, then the offer" "Take the first line that fits" "**Fixes are ruled out**" "**Another command called this review**" "**Fixes were already asked for**" "**Headless or non-interactive**" "**Anything else: the user picks.** AskUserQuestion"
has   "a headless run prints the apply command and dispatches nothing" "report only and print the apply command instead of dispatching."
has   "the hand-up counts the six surfaces the --concern table names" 'a file that touches none of the six surfaces the `--concern` table names'
has   "a scope handed up takes the user's word on fixes with it" "hand the scope over with anything the user said about fixes, and stop; never run both"
has   "an interactive review still offers the fix, finding by finding" 'AskUserQuestion, multiSelect, one finding per option, worst first, up to 4 questions of 4 a call and further calls for the rest, one slot a call being "Stop, fix nothing more".'
has   "the headless apply command is a pasteable line naming each group's worker" "the one line the user can paste into an interactive session, naming each rubric group and the worker the chain below sends it to"
has   "measure first changes no code, and the user picks with the numbers" 'first ask "Measure first" (Recommended: take the measurement each finding names, changing no code, then pick with the numbers beside them)'

# The retry rule in resilience-design (gap-hunt probe RS1): 408 and 429 are retried, 429 after Retry-After, no other 4xx
skill=$(tr -s '[:space:]' ' ' < "$(dirname "$F")/../../../skills/resilience-design/SKILL.md")
rule() { # <name> <0 present | 1 absent> <ERE>
  if printf '%s' "$skill" | grep -qE -- "$3"; then got=0; else got=1; fi
  if [ "$got" = "$2" ]; then pass=$((pass+1)); echo "PASS  $1"; else fail=$((fail+1)); echo "FAIL  $1"; fi
}
rule "retry: the skill file is read" 0 "Retry transport errors|5xx"
rule "retry: 429 is retried, after Retry-After" 0 "429 \(rate limited\), after the .?Retry-After.? delay"
rule "retry: 408 is retried" 0 "408 \(the server gave up waiting"
rule "retry: no blanket never-4xx rule" 1 "never 4xx"
rule "retry: every other 4xx stays out" 0 "Never another 4xx"

echo "command-rules: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
