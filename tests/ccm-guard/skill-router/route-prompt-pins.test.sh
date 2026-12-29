#!/usr/bin/env bash
# route-prompt-pins.test.sh — pins both sides of the catalog-marker sweep age in hooks/route-prompt.sh, and which hook and trigger prompts it takes for Claude Code work (silent) or ordinary work (speaks).
# Misses what the model does with the line it prints.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_DATA CC_REMIND CC_ROUTE CLAUDE_PLUGIN_OPTION_CC_REMIND CLAUDE_PLUGIN_OPTION_CC_ROUTE
SR="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$SR/hooks/route-prompt.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available (the hook fails open without it)"; exit 0; }
[ -x "$HOOK" ] || { echo "FAIL: hook not executable at $HOOK"; exit 1; }

pass=0; fail=0
WS="$(mktemp -d)"; trap 'rm -rf "$WS"' EXIT
verdict() { # label status
  if [ "$2" -eq 0 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$1"
  else fail=$((fail+1)); printf 'FAIL  %s\n' "$1"; fi
}
age_seconds() { # path seconds
  local e s
  e=$(( $(date +%s) - $2 ))
  s=$(date -r "$e" +%Y%m%d%H%M.%S 2>/dev/null) || s=$(date -d "@$e" +%Y%m%d%H%M.%S)
  touch -t "$s" "$1"
}

# Half a minute either side of 1440: BSD find rounds an age up to whole minutes once a second has passed, GNU compares it exactly.
T="$WS/tmp"; mkdir -p "$T/cc-route-catalog-1439m30s" "$T/cc-route-catalog-1440m30s" "$WS/cwd"
age_seconds "$T/cc-route-catalog-1439m30s" 86370
age_seconds "$T/cc-route-catalog-1440m30s" 86430
out=$(jq -cn --arg c "$WS/cwd" --arg tp "$WS/transcript.jsonl" \
    '{hook_event_name:"UserPromptSubmit",prompt:"build a landing page",session_id:"pins",transcript_path:$tp,cwd:$c}' \
  | TMPDIR="$T" CLAUDE_PLUGIN_ROOT="$SR" bash "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -n "$out" ] && [ -d "$T/cc-route-catalog-1439m30s" ]
verdict "a catalog marker 1439.5 minutes old survives the first work-shaped prompt's sweep" $?
[ ! -e "$T/cc-route-catalog-1440m30s" ]
verdict "a catalog marker 1440.5 minutes old is swept by the first work-shaped prompt" $?

# Each prompt gets its own TMPDIR and session, so the once-per-session marker never decides a case.
n=0
ask() { # prompt: sets out to the hook's stdout
  n=$((n+1)); mkdir -p "$WS/ask-$n"
  out=$(jq -cn --arg p "$1" --arg s "ask-$n" --arg tp "$WS/ask-$n/transcript.jsonl" --arg c "$WS/cwd" \
      '{hook_event_name:"UserPromptSubmit",prompt:$p,session_id:$s,transcript_path:$tp,cwd:$c}' \
    | TMPDIR="$WS/ask-$n" CLAUDE_PLUGIN_ROOT="$SR" bash "$HOOK" 2>/dev/null)
}
speaks() { ask "$2"; [ -n "$out" ]; verdict "speaks: $1" $?; }
silent() { ask "$2"; [ -z "$out" ]; verdict "silent: $1" $?; }

speaks "a React hook"                 'fix the React hook that refetches twice'
speaks "a React Hook, capitalised"    'Fix the React Hook'
speaks "the useAuth hook"             'fix the useAuth hook'
speaks "a useRouter hook"             'fix the useRouter hook'
speaks "a backticked hook name"       'fix the `useAuth` hook'
speaks "a DB trigger"                 'write a DB trigger that audits salary changes'
speaks "a GitHub Actions trigger"     'fix the GitHub Actions trigger'
speaks "a webhook"                    'fix the webhook handler'
speaks "a webhook beside a Claude Code word" 'fix the webhook handler on the marketplace page'
speaks "an event name inside a name"  'fix the useSessionStart hook'
speaks "a plain hook"                 'fix the hook'
speaks "a pre-hook"                   'fix the pre-hook script'
speaks "a Vite plugin"                'write a Vite plugin that inlines svg'
speaks "an event word inside a name"  'fix the useSession hook so sessionEnd clears the cache'
speaks "Claude Code words only in a fence" "$(printf 'fix the useAuth hook\n```\nclaude code plugin.json hooks.json\n```')"
silent "the plugin hook"              'fix the plugin hook'
silent "the Plugin Hook, capitalised" 'Fix the Plugin Hook'
silent "a Stop hook"                  'write a Stop hook'
silent "a Stop-hook, hyphenated"      'fix the Stop-hook script'
silent "a PreToolUse hook"            'fix the PreToolUse hook'
silent "a SubagentStop hook"          'fix the SubagentStop hook'
silent "a hook on a backticked event"  'fix the hook on `UserPromptSubmit`'
silent "a hook in hooks.json"         'fix the hook entry in hooks.json'
silent "a hook in a backticked hooks.json" 'fix the hook in `hooks.json` so it stops firing'
silent "a Claude Code trigger"        'fix the trigger in my Claude Code setup'
silent "a lower-case stop hook"       'fix the stop hook'
silent "a backticked Stop hook"       'write a `Stop` hook'
silent "a backticked plugin hook"     'fix the `plugin` hook'
silent "a backticked skill-router hook" 'fix the `skill-router` hook'
silent "hooks.json after long backtick spans" "fix the hook in \`$(printf 'a/%.0s' $(seq 1 220))\` and hooks.json"
for w in 'in claude code' 'in claude-code' 'for a claude plugin' 'or claude hook' 'or reminder hook' 'or plugin hook' 'in the marketplace' 'in skill-router' \
         'in .claude-plugin' 'in plugin.json' 'under /plugin' 'in hooks.json' 'in .claude/settings.json' 'in .claude/hooks/guard.sh' \
         PreToolUse PostToolUse PostToolUseFailure SessionStart SessionEnd SubagentStart SubagentStop PreCompact PermissionRequest; do
  silent "a hook, $w" "fix the hook $w"
done
silent "the router hook"              'fix the router hook'
silent "the skill catalog"            'fix the skill catalog'
# The real button body: its steps fill the 400 characters the head reads, so only text typed after them can decide.
CPR=$(printf '<create-pr-command>\n## Overview\n\nCreate a pull request for the changes in this session, ready for review (not a draft).\n\n## Steps\n\n1. Check for uncommitted changes. If any exist, stage and commit them with a message that describes what changed and why.\n2. Push the branch to the remote.\n3. Open the PR with `gh pr create`. Write a title that summarizes the change and a body that covers what changed and why.\n4. Report the PR URL when done.\n\n## Target\n\nRepository: owner/repo\nBranch: feature/export\n</create-pr-command>')
speaks "work typed after the Create PR button" "$CPR"$'\n\nalso fix the React hook that refetches twice'
silent "a skill-router hook fix typed after the Create PR button" "$CPR"$'\n\nalso update the skill-router hook so it skips this'
silent "the Create PR button pressed alone" "$CPR"

printf '\nroute-prompt-pins: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
