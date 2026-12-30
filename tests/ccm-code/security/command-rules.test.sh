#!/usr/bin/env bash
# command-rules.test.sh — pins when /ccm-code:security-audit may offer remediation.
#   A text pin: it fails when a rule leaves the file or moves, and cannot tell whether a model follows it.
# Why, limits, history: rationale/derivations/plugin-security.md § plugins/security/scripts/__tests__/command-rules.test.sh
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

has   "a user who ruled fixes out is asked nothing" "**The user said no fixes**: their request, or a brief it sent you to, asks for a report only or for nothing to change. Report and ask nothing;"
order "the first rule that applies: no fixes, another command, asked for, headless, then the offer" "the first line that fits settles whether anything is fixed" "**The user said no fixes**" "**Another command ran this review**" "**The user already asked for fixes**" "**Headless**: bare instructions only." "**Otherwise the user picks**: AskUserQuestion"
has   "an interactive review still offers remediation, finding by finding" 'AskUserQuestion, multiSelect, one finding per option, critical first, up to 4 questions of 4 a call and further calls for the rest, one slot a call being "Stop, fix nothing more".'
has   "each finding line carries its severity and who can exploit it" '`path:line — severity — problem; who can exploit it and how — fix`'
has   "a headless review prints the fixes and dispatches nothing" '**Headless**: bare instructions only. Print each fix as an instruction a later run can apply, and dispatch nothing.'

echo "command-rules: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
