#!/bin/bash
# PreToolUse on Agent/Task: runs scripts/dispatch-lint.sh --intent on a design, visual or copy prompt (a fork skips the user's-words and audience checks); the first failing dispatch in a session is denied once with its gaps named so it is rewritten and resent, the next gets one note (additionalContext), then silence.
# Misses: the four contract parts (CLI only), quality beyond phrasing, workers launched another way; in a parallel batch only one sibling is held, the rest go out with the note. CC_DISPATCH_LINT=off or /config cc_dispatch_lint; fails open, and a marker it cannot write means no deny.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/dispatch-check.sh

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
# With <default> on (an on/off switch) false, 0, no or off in any case, spaces around it dropped, prints off; any other <default> (a level, a number) changes nothing.
# The host exports only SAVED options, so <default> must equal the manifest's default.
# Misses: a malformed name, which yields <default>; a variable passed instead of a literal name; a value outside the vocabulary.
cc_option() {
  local v="" opt
  case "${1:-}" in '' | [0-9]* | *[!A-Za-z0-9_]*) printf '%s\n' "${2:-}"; return 0 ;; esac
  v="${!1:-}"
  if [ -z "$v" ] && [ -n "${3:-}" ] && [ -f "$3" ] && [ -r "$3" ]; then
    read -r v _ 2>/dev/null < "$3" || :
  fi
  if [ -z "$v" ]; then
    opt="CLAUDE_PLUGIN_OPTION_$1"; v="${!opt:-}"
    case "$v" in true) v=on ;; false) v=off ;; esac
  fi
  [ -n "$v" ] || v="${2:-}"
  if [ "${2:-}" = on ]; then
    opt="${v#"${v%%[![:space:]]*}"}"; opt="${opt%"${opt##*[![:space:]]}"}"
    case "$opt" in [Ff][Aa][Ll][Ss][Ee] | 0 | [Nn][Oo] | [Oo][Ff][Ff]) v=off ;; esac
  fi
  printf '%s\n' "$v"
  return 0
}

{
  [ "$(cc_option CC_DISPATCH_LINT on)" = off ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in Agent|Task) ;; *) exit 0 ;; esac
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  [ -n "$sid" ] || exit 0
  # context-key-ok: one deny and one note per SESSION, its workers included; a key per context would deny again inside each worker that dispatches.
  key=$(printf '%s' "$sid" | cksum 2>/dev/null | cut -d' ' -f1)
  [ -n "$key" ] || exit 0
  dir="${TMPDIR:-/tmp}/cc-dispatch-lint-$key"
  [ -d "$dir/deny" ] && [ -d "$dir/note" ] && exit 0

  prompt=$(printf '%s' "$input" | jq -r '.tool_input.prompt // empty' 2>/dev/null)
  [ -n "$prompt" ] || exit 0
  type=$(printf '%s' "$input" | jq -r '.tool_input.subagent_type // empty' 2>/dev/null)
  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  set -- --intent
  case "$type" in [Ff][Oo][Rr][Kk]) set -- "$@" --fork ;; esac
  [ -z "$tp" ] || set -- "$@" --transcript "$tp"
  out=$(printf '%s\n' "$prompt" | bash "$(dirname "$0")/../scripts/dispatch-lint.sh" "$@" 2>/dev/null) && exit 0

  # One sentence per group; the CLI's per-item hints (after the last " — ") are dropped.
  group() { printf '%s\n' "$out" | sed -n "s/^dispatch-lint: $1: //p" | sed 's/ — [^—]*$//' | paste -sd '|' - | sed 's/|/; /g'; }
  miss=$(group missing); over=$(group over-constrained)
  gaps=""
  [ -z "$miss" ] || gaps="Missing: $miss."
  [ -z "$over" ] || gaps="${gaps:+$gaps }Over-constrained: $over."
  [ -n "$gaps" ] || exit 0

  find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'cc-dispatch-lint-*' -type d -mmin +1440 -exec rm -rf {} + 2>/dev/null
  mkdir -p "$dir" 2>/dev/null || exit 0
  if mkdir "$dir/deny" 2>/dev/null; then
    msg="task-runner dispatch check, sent back once per session: this design, visual or copy prompt is not ready. $gaps Rewrite it from the user's own words, leave open what they never chose, and resend only this one; any sibling dispatched beside it already started. An engineering dispatch (tests, QA, a refactor), not design work: say so in one line and resend as is. Later dispatches get one note at most. CC_DISPATCH_LINT=off turns this off."
    jq -cn --arg r "$msg" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  elif mkdir "$dir/note" 2>/dev/null; then
    msg="task-runner dispatch check (note; this dispatch went out): $gaps The last note this session. CC_DISPATCH_LINT=off turns it off."
    jq -cn --arg r "$msg" '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$r}}'
  fi
} 2>/dev/null
exit 0
