#!/usr/bin/env bash
# mode-hook.test.sh — drives hooks/mode.sh with UserPromptSubmit payloads under a sandboxed CLAUDE_CONFIG_DIR and asserts its level switching,
#   the budget line (slash-command turns included), the guards against a false switch, the /config option's rank and fail-open.
# Why, limits, history: rationale/derivations/plugin-candor.md § plugins/candor/scripts/__tests__/mode-hook.test.sh
set -u
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HOOK="$ROOT/plugins/candor/hooks/mode.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available"; exit 0; }
[ -f "$HOOK" ] || { echo "FAIL: $HOOK not found"; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
rc=0
# Unpinned, this harness rewrote the runner's real level file; a saved /config option must not leak in either.
export CLAUDE_CONFIG_DIR="$TMP/cfg"; mkdir -p "$CLAUDE_CONFIG_DIR"
unset CLAUDE_PLUGIN_OPTION_CC_TERSE

run() { # $1 prompt, $2 cwd  — CC_TERSE unset so the level FILE is what decides
  jq -n --arg pr "$1" --arg c "$2" \
    '{hook_event_name:"UserPromptSubmit",session_id:"t1",cwd:$c,prompt:$pr}' \
    | env -u CC_TERSE CLAUDE_PLUGIN_ROOT="$ROOT/plugins/candor" bash "$HOOK" 2>/dev/null
}
box() { d="$TMP/b$RANDOM$RANDOM"; mkdir -p "$d/.claude"; printf '%s\n' "$d"; }

has()  { case "$2" in *"$1"*) return 0 ;; esac; return 1; }
check(){ # $1 label, $2 out, $3 want-substring ('' = must be silent)
  if [ -n "$3" ]; then has "$3" "$2" && { echo "PASS: $1"; return; }
  else [ -z "$2" ] && { echo "PASS: $1"; return; }; fi
  echo "FAIL: $1 — got: ${2:-<silent>}"; rc=1
}

BUDGET='chat message only'
CONFIRM='TERSE MODE — level'

B=$(box); run "/ccm-guard:level full" "$B" >/dev/null

check "plain work prompt reinforces"            "$(run 'add a google endpoint' "$B")"                 "$BUDGET"
check "/coding-task reinforces"                 "$(run '/coding-task add a google endpoint' "$B")"    "$BUDGET"
check "namespaced slash command reinforces"     "$(run '/ccm-work:coding-task add it' "$B")" "$BUDGET"
check "another plugin's command reinforces"     "$(run '/ccm-design:build a card' "$B")"                   "$BUDGET"

C=$(box); run "/ccm-guard:level full" "$C" >/dev/null
out=$(run '/coding-task please stop being terse and go back to normal length' "$C")
check "slash args do NOT switch the level off"  "$out" "$BUDGET"
check "  …and emit no switch confirmation"      "$(printf '%s' "$out" | grep "$CONFIRM" || true)" ""
out=$(run '/coding-task make it terse ultra.' "$C")
check "slash args do NOT switch the level up"   "$(printf '%s' "$out" | grep "$CONFIRM" || true)" ""

D=$(box)
out=$(run '/ccm-guard:level ultra' "$D")
check "/ccm-guard:level switches"                   "$out" "$CONFIRM"
check "  …without doubling the budget line"     "$(printf '%s' "$out" | grep "$BUDGET" || true)" ""

E=$(box); run "/ccm-guard:level full" "$E" >/dev/null
check "negation does not switch on"             "$(printf '%s' "$(run 'never turn on terse mode' "$E")" | grep "$CONFIRM" || true)" ""
check "level word mid-sentence does not switch" "$(printf '%s' "$(run 'I prefer terse full sentences in docs' "$E")" | grep "$CONFIRM" || true)" ""
check "the hook's own line echoed back is inert" \
  "$(printf '%s' "$(run 'TERSE full — chat message only; full depth in the work.' "$E")" | grep "$CONFIRM" || true)" ""
check "plain 'terse mode off' still switches"   "$(run 'terse mode off' "$E")" "TERSE MODE OFF"

check "level off reinforces nothing"            "$(run 'add an endpoint' "$E")" ""
F=$(box)
check "no level set at all is silent"           "$(run 'add an endpoint' "$F")" ""

run_opt() { # $1 prompt, $2 cwd, $3 option value, [$4 CC_TERSE]
  jq -n --arg pr "$1" --arg c "$2" \
    '{hook_event_name:"UserPromptSubmit",session_id:"t1",cwd:$c,prompt:$pr}' \
    | if [ -n "${4:-}" ]; then env CC_TERSE="$4" CLAUDE_PLUGIN_OPTION_CC_TERSE="$3" CLAUDE_PLUGIN_ROOT="$ROOT/plugins/candor" bash "$HOOK" 2>/dev/null
      else env -u CC_TERSE CLAUDE_PLUGIN_OPTION_CC_TERSE="$3" CLAUDE_PLUGIN_ROOT="$ROOT/plugins/candor" bash "$HOOK" 2>/dev/null; fi
}
rm -f "$CLAUDE_CONFIG_DIR/terse-mode"
G=$(box)
check "option alone sets the level"             "$(run_opt 'add an endpoint' "$G" full)" "TERSE full"
printf 'lite\n' > "$CLAUDE_CONFIG_DIR/terse-mode"
check "level file beats the option"             "$(run_opt 'add an endpoint' "$G" full)" "TERSE lite"
check "level off names the option still holding it" "$(run_opt '/ccm-guard:level off' "$G" full)" "cc_terse keeps it active at full"
check "level off names CC_TERSE before the option" "$(run_opt '/ccm-guard:level off' "$G" full ultra)" "CC_TERSE=ultra"
for nl in newcomer:lite expert:full on-call:ultra; do
  n=${nl%%:*} l=${nl#*:}
  check "level off names reader $n held by CC_TERSE, with its length" "$(run_opt '/ccm-guard:level off' "$G" '' "$n")" \
    "CC_TERSE=$n is set in the environment and overrides it — still active at $n ($l)."
  check "level off names reader $n held by the option, with its length" "$(run_opt '/ccm-guard:level off' "$G" "$n")" \
    "cc_terse keeps it active at $n ($l)."
done

ctx() { jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null; }
session() { printf '{"hook_event_name":"SessionStart","source":"startup"}' \
  | env -u CC_TERSE CLAUDE_PLUGIN_ROOT="$ROOT/plugins/candor" bash "$ROOT/plugins/candor/hooks/activate.sh" 2>/dev/null; }
eq() { # $1 label, $2 got, $3 want
  [ "$2" = "$3" ] && { echo "PASS: $1"; return; }
  echo "FAIL: $1 — want '$3', got '${2:-<empty>}'"; rc=1
}
lvlfile() { cat "$CLAUDE_CONFIG_DIR/terse-mode" 2>/dev/null || echo '<absent>'; }

R=$(box)
while IFS='|' read -r name len budgets jargon cap; do
  rm -f "$CLAUDE_CONFIG_DIR/terse-mode"
  conf=$(run "/ccm-guard:level $name" "$R" | ctx)
  line=$(printf '%s\n' "$conf" | grep '^Reader ')
  eq    "$name: the level file stores the reader name"     "$(lvlfile)" "$name"
  check "$name: the switch names its length level"         "$conf" "TERSE MODE — level: $name ($len). Applies"
  check "$name: the switch carries the contract card"      "$conf" "## Contract"
  check "$name: the reader line carries the word rule"     "$line" "Reader $name: $jargon"
  check "$name: …and the cap, none on deliverable findings" "$line" "Lists and findings $cap (no cap when findings are the deliverable)."
  turn=$(run 'add an endpoint' "$R" | ctx)
  check "$name: each prompt names its length level"        "$turn" "TERSE $name ($len) — chat message only"
  check "$name: …with that level's budgets"                "$turn" "$budgets prose lines"
  eq    "$name: …and the same reader line, last"           "$(printf '%s\n' "$turn" | tail -1)" "$line"
  check "$name: SessionStart names its length level"       "$(session | head -1)" "level: $name ($len). Applies"
  eq    "$name: SessionStart injects the same reader line" "$(session | grep '^Reader ')" "$line"
done <<'EOF'
newcomer|lite|answer 10, report 18|explain in plain words, at first use, any plugin or project term a newcomer would not know|≤ 5
expert|full|answer 6, report 12|jargon allowed|≤ 8
on-call|ultra|answer 3, report 6|plain words only: no abbreviations, arrows or internal terms|≤ 3
EOF

rm -f "$CLAUDE_CONFIG_DIR/terse-mode"
conf=$(run '/ccm-guard:level full' "$R" | ctx)
check "control full: the switch names no length level"   "$conf" "TERSE MODE — level: full. Applies"
check "control full: …and adds no reader line"           "$(printf '%s\n' "$conf" | grep '^Reader ' || true)" ""
turn=$(run 'add an endpoint' "$R" | ctx)
check "control full: the prompt line is unchanged"       "$turn" "TERSE full — chat message only"
eq    "control full: …one line, no reader line"          "$(printf '%s\n' "$turn" | wc -l | tr -d ' ')" 1
check "control full: SessionStart adds no reader line"   "$(session | grep '^Reader ' || true)" ""

rm -f "$CLAUDE_CONFIG_DIR/terse-mode"
check "an unknown name switches nothing"                 "$(run '/ccm-guard:level newbie' "$R")" ""
eq    "  …and writes no level file"                      "$(lvlfile)" "<absent>"
printf 'newbie\n' > "$CLAUDE_CONFIG_DIR/terse-mode"
check "an unknown name in the level file is off"         "$(run 'add an endpoint' "$R")" ""
check "  …and SessionStart says nothing"                 "$(session)" ""

run '/ccm-guard:level on-call' "$R" >/dev/null
check "/ccm-guard:level off clears a reader name"           "$(run '/ccm-guard:level off' "$R" | ctx)" "TERSE MODE OFF"
eq    "  …and removes the level file"                    "$(lvlfile)" "<absent>"
check "  …and the next prompt is silent"                 "$(run 'add an endpoint' "$R")" ""

H=$(box)
asked() { rm -f "$CLAUDE_CONFIG_DIR/terse-mode"; run "$1" "$H" >/dev/null; lvlfile; }
while IFS='|' read -r label p; do
  eq "switches: $label" "$(asked "$p")" full
done <<'EOF'
a React hook|turn on terse mode, then fix the React hook
a React Hook, capitalised|Turn on terse mode, then Fix the React Hook
the useAuth hook|turn on terse mode, then edit the useAuth hook
a backticked hook name|turn on terse mode, then fix the `useAuth` hook
a webhook|turn on terse mode, then fix the webhook handler
a webhook beside a Claude Code word|turn on terse mode, then fix the webhook handler in claude code
a subcommand|turn on terse mode, then fix the subcommand parser
an event name inside a name|turn on terse mode, then fix the useSessionStart hook
a pre-hook|turn on terse mode, then fix the pre-hook script
a Vite plugin|turn on terse mode, then write a Vite plugin
the hook first|fix the React hook, then turn on terse mode
a sentence of its own|fix the React hook. Terse mode on please.
a level|terse mode full, then fix the React hook
EOF
while IFS='|' read -r label p; do
  eq "does not switch: $label" "$(asked "$p")" '<absent>'
done <<'EOF'
the plugin hook|turn on terse mode, then fix the plugin hook
a Stop hook|turn on terse mode, then write a Stop hook
a backticked Stop hook|turn on terse mode, then write a `Stop` hook
a PreToolUse hook|turn on terse mode, then fix the PreToolUse hook
a hook in hooks.json|turn on terse mode, then fix the hook entry in hooks.json
a hook in a backticked hooks.json|turn on terse mode, then fix the hook in `hooks.json`
the Claude Code plugin|turn on terse mode, then install the plugin in claude code
the hook that turns terse mode on|fix the hook that turns terse mode on
the hook, which turns terse mode on|fix the hook, which turns terse mode on
the user's terse mode|fix the hook that turns the user's terse mode on
a hook tested with terse mode on|test the hook with terse mode on
a reminder's wording|fix the reminder wording for terse full
a plugin README|edit the plugin README: terse mode on writes the file
terse mode in the hook's test|fix the hook, turn on terse mode in its test
a backticked candor path|fix the hook in `plugins/candor/hooks/mode.sh`, turn on terse mode
the terse mode on hook|fix the terse mode on hook
the candor hook|fix the candor hook: turn on terse mode
a skill|turn on terse mode, then write a skill
a slash command|turn on terse mode, then test the command
EOF
for w in 'in candor' 'in claude code' 'in claude-code' 'for a claude plugin' 'or claude hook' 'or reminder hook' 'or plugin hook' 'or stop hook' 'in the marketplace' \
         'in .claude-plugin' 'in plugin.json' 'under /plugin' 'in hooks.json' 'in .claude/settings.json' 'in .claude/hooks/guard.sh' \
         UserPromptSubmit PreToolUse PostToolUse PostToolUseFailure SessionStart SessionEnd SubagentStart SubagentStop PreCompact PermissionRequest; do
  eq "does not switch: a hook, $w" "$(asked "turn on terse mode, then fix the hook $w")" '<absent>'
done
eq "does not switch: hooks.json after long backtick spans" "$(asked "turn on terse mode, then fix the hook in \`$(printf 'a/%.0s' $(seq 1 220))\` and hooks.json")" '<absent>'
kept() { printf 'full\n' > "$CLAUDE_CONFIG_DIR/terse-mode"; run "$1" "$H" >/dev/null; lvlfile; }
eq "switches off: a React hook" "$(kept 'go back to normal length, then fix the React hook')" '<absent>'
eq "does not switch off: the hook that goes back to normal length" "$(kept 'fix the hook that makes replies go back to normal length')" full
eq "does not switch off: a hook test for terse mode off" "$(kept 'fix the hook test for terse mode off')" full
eq "does not switch off: which hook handles terse mode off" "$(kept 'which hook handles terse mode off?')" full
for p in 'stop being terse' 'be more verbose' 'return to normal replies' 'turn off terse mode' 'terse mode off'; do
  eq "switches off beside a React hook: $p" "$(kept "$p, then fix the React hook")" '<absent>'
done
rm -f "$CLAUDE_CONFIG_DIR/terse-mode"

# Relays and frames (harvest 2026-12-18): a coordinator relay or a harness frame (a task-notification, a hand-back) with nothing typed
# after it gets no budget line (3,176 notification turns carried one in a sample); text typed after either keeps it.
RL=$(box); printf 'full\n' > "$CLAUDE_CONFIG_DIR/terse-mode"
check "a coordinator relay gets no budget line"         "$(run '<hc from="t1">Coordinator: read .scratch/BRIEF.md and build the parser.</hc>' "$RL")" ""
check "two relays back to back get no budget line"      "$(run $'<hc from="t1">Coordinator: status.</hc>\n<hc from="t1">Coordinator: merge origin/master first.</hc>' "$RL")" ""
check "an unclosed relay gets no budget line"           "$(run '<hc from="t1">Coordinator: build the parser and add tests.' "$RL")" ""
check "a relay then the user's own text keeps the line" "$(run $'<hc from="t1">Coordinator: status ok.</hc>\nNow add the export.' "$RL")" "$BUDGET"
check "an hc tag mid-prompt keeps the line"             "$(run 'reply as <hc from="t1"> when done, then add the export' "$RL")" "$BUDGET"
TN=$'<task-notification>\n<task-id>a1</task-id>\n<status>completed</status>\n</task-notification>'
check "a task-notification alone gets no budget line"   "$(run "$TN" "$RL")" ""
check "a task-notification then typed text keeps it"    "$(run "$TN"$'\nNow add the export.' "$RL")" "$BUDGET"
check "a subagent hand-back alone gets no budget line"  "$(run $'<agent-message from="a1">\n[Subagent hand-back] Built the parser.\n</agent-message>' "$RL")" ""
eq "switches off: a hand-back quoted under the person's own line" "$(kept $'Worker said:\n[Subagent hand-back] Built it.\nterse mode off')" '<absent>'
eq "does not switch off: a notification's text before typed text" \
  "$(kept $'<task-notification>\n<task-id>a1</task-id>\n<result>terse mode off</result>\n</task-notification>\nthanks')" full
rm -f "$CLAUDE_CONFIG_DIR/terse-mode"

out=$(printf '' | env -u CC_TERSE CLAUDE_PLUGIN_ROOT="$ROOT/plugins/candor" bash "$HOOK" 2>/dev/null); e=$?
[ "$e" -eq 0 ] && echo "PASS: empty stdin exits 0" || { echo "FAIL: empty stdin exit $e"; rc=1; }
out=$(printf '{}' | env -u CC_TERSE CLAUDE_PLUGIN_ROOT="$ROOT/plugins/candor" bash "$HOOK" 2>/dev/null); e=$?
[ "$e" -eq 0 ] && [ -z "$out" ] && echo "PASS: empty JSON is silent, exits 0" \
  || { echo "FAIL: empty JSON (exit $e, out '$out')"; rc=1; }

[ "$rc" -eq 0 ] && echo "mode-hook.test: all assertions passed"
exit "$rc"
