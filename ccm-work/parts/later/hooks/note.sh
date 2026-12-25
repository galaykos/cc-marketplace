#!/bin/bash
# note.sh — PostToolUse on Edit|Write|MultiEdit: a comment added to a file of the repository that puts work off until a release, a date or a PR ("TODO: drop once v2.0 is tagged") goes on the later list, silently. Off: CC_LATER=off (unset: /config option cc_later). Fails open.
# Misses: what scripts/later.py misses, a comment written through Bash or NotebookEdit, one in an ignored file.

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
  input=$(cat)
  # Most edits name no release, PR or date; the script reads the rest. The word before it ("after") may stand outside the edited text.
  printf '%s' "$input" | grep -qiE '(^|[^a-z0-9])(v[0-9]|[0-9]+\.[0-9]|#[0-9]|(pr|pull request) ?[0-9]|20[0-9][0-9]-|(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.? [0-9]|[0-9](st|nd|rd|th)? (of )?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec))' || exit 0
  [ "$(cc_option CC_LATER on)" = off ] && exit 0
  command -v python3 >/dev/null 2>&1 || exit 0
  printf '%s' "$input" | python3 -I "$(dirname "$0")/../scripts/later.py" capture
} >/dev/null 2>&1
exit 0
