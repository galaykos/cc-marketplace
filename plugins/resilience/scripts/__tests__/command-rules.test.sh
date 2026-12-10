#!/usr/bin/env bash
# command-rules.test.sh — pins when /resilience:review may offer a fix round.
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
order "the first line that fits: ruled out, another command, asked for, headless, then the offer" "Take the first line that fits" "**Fixes are ruled out**" "**Another command called this review**" "**Fixes were already asked for**" "**Headless or non-interactive**" "offer the choice (AskUserQuestion)"
has   "a headless run prints the apply command and dispatches nothing" "report only and print the apply command instead of dispatching."
has   "a scope handed up takes the user's word on fixes with it" "hand the WHOLE scope to it, with anything the user said about fixes, and stop."
has   "an interactive review still offers the fix" "Apply all / Apply critical+high only / Report only"

echo "command-rules: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
