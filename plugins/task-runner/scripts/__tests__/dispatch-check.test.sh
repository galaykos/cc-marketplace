#!/usr/bin/env bash
# Fixture tests for hooks/dispatch-check.sh — replays the Acme v1 session's own Agent prompts and user turns.
set -u
HOOK="$(cd "$(dirname "$0")/../.." && pwd)/hooks/dispatch-check.sh"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
TRANSCRIPT="$FX/v1-transcript.jsonl"
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T"
unset CC_DISPATCH_LINT CLAUDE_PLUGIN_OPTION_CC_DISPATCH_LINT

ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

fire() { # session fixture subagent_type -> the hook's stdout
  jq -cn --arg s "$1" --arg t "$TRANSCRIPT" --arg p "$(cat "$FX/$2")" --arg a "$3" \
    '{session_id:$s, transcript_path:$t, cwd:"/tmp", hook_event_name:"PreToolUse", tool_name:"Agent",
      tool_input:{description:"Draft page", prompt:$p, subagent_type:$a}}' | bash "$HOOK" 2>/dev/null
}
decision() { printf '%s' "$1" | jq -r '.hookSpecificOutput.permissionDecision // "none"' 2>/dev/null; }
reason()   { printf '%s' "$1" | jq -r '.hookSpecificOutput.permissionDecisionReason // .hookSpecificOutput.additionalContext // ""' 2>/dev/null; }

# Each v1 design fork, in a fresh session: sent back once, its gaps named; a fork is not asked for the user's words.
replay() { # fixture session want... ; a want starting with ! must be absent
  local fx="$1" s="$2" out r w; shift 2
  out=$(fire "$s" "$fx" fork); r=$(reason "$out")
  [ "$(decision "$out")" = deny ] || { bad "v1 $fx: denied once" "got: $(decision "$out") ${out:-<silent>}"; return; }
  for w in "$@" "!Missing: the user's own words"; do
    case "$w" in
      '!'*) case "$r" in *"${w#!}"*) bad "v1 $fx: does not name '${w#!}'" "$r"; return ;; esac ;;
      *) case "$r" in *"$w"*) ;; *) bad "v1 $fx: names '$w'" "$r"; return ;; esac ;;
    esac
  done
  ok "v1 $fx: denied once, naming its gaps"
}
replay v1-exploded.txt r1 'reference or quality bar' 'done-when a reviewer can check' 'fixed copy "Ship to servers you own."' 'typeface Archivo' 'isometric' '4-item ban list' 'fixed section list' \
  'resend only this one; any sibling dispatched beside it already started' 'An engineering dispatch (tests, QA, a refactor), not design work: say so in one line and resend as is' '!with any sibling'
replay v1-sea-chart.txt r2 'reference or quality bar' 'fixed copy "Ship to servers you own."' 'svg paths' 'ban list' 'fixed section list'
replay v1-big-type.txt r3 'typeface Archivo' '(+6 more)' 'ban list' 'done-when a reviewer can check'
# The user typed "IBM Plex" (07:09), so the Lovable prompt's Plex is theirs; nobody typed "isometric" (the fork's hand-back did).
replay v1-lovable.txt r4 "fixed copy \"There's a slot waiting for your app.\"" 'isometric' 'fixed section list' '!IBM Plex'

# The neighbours that must stay silent, and must not spend the session's deny: a research prompt, and a design prompt
# that carries the user's words, an audience, a reference and a done-when.
out=$(fire q1 v1-research-heroku.txt general-purpose)
[ -z "$out" ] && ok "v1 research prompt (Heroku facts): silent" || bad "v1 research prompt (Heroku facts): silent" "$out"
out=$(fire q1 creative-complete.txt general-purpose)
[ -z "$out" ] && ok "a design prompt with the user's words, audience, reference and done-when: silent" \
  || bad "a design prompt with the user's words, audience, reference and done-when: silent" "$out"
out=$(fire q1 v1-exploded.txt general-purpose)
r=$(reason "$out")
case "$(decision "$out") $r" in
  "deny "*"the user's own words"*"who it is for"*) ok "silence spent nothing; a non-fork is also asked for the user's words and the audience" ;;
  *) bad "silence spent nothing; a non-fork is also asked for the user's words and the audience" "${out:-<silent>}" ;;
esac

# One session: deny, then one note (the dispatch goes out), then silence; both markers on disk.
o1=$(fire s1 v1-exploded.txt fork); o2=$(fire s1 v1-sea-chart.txt fork); o3=$(fire s1 v1-big-type.txt fork)
key=$(printf '%s' s1 | cksum | cut -d' ' -f1)
if [ "$(decision "$o1")" = deny ] && [ "$(decision "$o2")" = none ] && [ -n "$(reason "$o2")" ] && [ -z "$o3" ] \
   && [ -d "$T/cc-dispatch-lint-$key/deny" ] && [ -d "$T/cc-dispatch-lint-$key/note" ]; then
  ok "one session: deny, one note, then silence; both markers on disk"
else
  bad "one session: deny, one note, then silence; both markers on disk" "1=$(decision "$o1") 2=$(decision "$o2") 3=${o3:-<silent>}"
fi

# Off switches: the variable and the /config option.
out=$(CC_DISPATCH_LINT=off fire o1 v1-exploded.txt fork)
[ -z "$out" ] && ok "CC_DISPATCH_LINT=off: silent" || bad "CC_DISPATCH_LINT=off: silent" "$out"
out=$(CLAUDE_PLUGIN_OPTION_CC_DISPATCH_LINT=false fire o2 v1-exploded.txt fork)
[ -z "$out" ] && ok "option cc_dispatch_lint false: silent" || bad "option cc_dispatch_lint false: silent" "$out"

# Fails open: a marker it cannot write means no deny; malformed input and other tools are no-ops.
: > "$T/not-a-dir"
out=$(TMPDIR="$T/not-a-dir" fire m1 v1-exploded.txt fork)
[ -z "$out" ] && ok "a marker that cannot be written: no deny" || bad "a marker that cannot be written: no deny" "$out"
out=$(printf 'garbage' | bash "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "fail-open on malformed input" || bad "fail-open on malformed input" "rc=$rc out=$out"
out=$(jq -cn --arg t "$TRANSCRIPT" '{session_id:"b1", transcript_path:$t, tool_name:"Bash", tool_input:{command:"ls"}}' | bash "$HOOK" 2>/dev/null)
[ -z "$out" ] && ok "another tool: silent" || bad "another tool: silent" "$out"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
