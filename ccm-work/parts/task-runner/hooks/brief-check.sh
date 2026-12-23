#!/bin/bash
# PostToolUse on Write/Edit/MultiEdit: a written file named *brief*.md or *brief*.txt is scored by scripts/brief-lint.sh against delegation-contracts' external-brief template; the first one in a session that misses a field gets one note (additionalContext) naming them. Never blocks.
# Misses: a brief written through Bash, named without "brief" or in another format; skips skill files and the consult, overseer and taskmaster briefs; field presence, not truth. CC_BRIEF_LINT=off or /config cc_brief_lint; fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/brief-check.sh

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
  [ "$(cc_option CC_BRIEF_LINT on)" = off ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  f=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
  [ -n "$f" ] || exit 0
  base=$(printf '%s' "${f##*/}" | tr '[:upper:]' '[:lower:]')
  case "$base" in *brief*.md | *brief*.txt) ;; *) exit 0 ;; esac
  case "$f" in */skills/* | */.cc-artifacts/approaches/* | */.cc-artifacts/overseer/* | */.cc-artifacts/taskmaster/* | */taskmaster-docs/*) exit 0 ;; esac
  case "$f" in /*) ;; *) cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null); f="$cwd/$f" ;; esac
  [ -f "$f" ] || exit 0
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  [ -n "$sid" ] || exit 0
  key=$(printf '%s' "$sid" | cksum 2>/dev/null | cut -d' ' -f1)
  [ -n "$key" ] || exit 0
  marker="${TMPDIR:-/tmp}/cc-brief-lint-$key"
  [ -d "$marker" ] && exit 0

  root=$(cd "$(dirname "$0")/.." && pwd)
  out=$(bash "$root/scripts/brief-lint.sh" "$f" 2>/dev/null) && exit 0
  score=$(printf '%s\n' "$out" | sed -n 's/^brief-lint: score \([0-9]*\/8\).*/\1/p')
  gaps=$(printf '%s\n' "$out" | sed -n 's/^brief-lint: missing \(.*\) — .*/\1/p' | paste -sd '|' - | sed 's/|/; /g')
  [ -n "$score" ] && [ -n "$gaps" ] || exit 0

  find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'cc-brief-lint-*' -type d -mmin +1440 -exec rmdir {} + 2>/dev/null
  mkdir "$marker" 2>/dev/null || exit 0
  msg="task-runner brief check: ${f##*/} scores $score against the brief template for outside tools ($root/../../skills/delegation-contracts/references/external-brief.md). Missing: $gaps. Fill them from the user's own words, or ask the user, before the brief goes to the tool. Once per session; CC_BRIEF_LINT=off turns it off."
  jq -cn --arg r "$msg" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$r}}'
} 2>/dev/null
exit 0
