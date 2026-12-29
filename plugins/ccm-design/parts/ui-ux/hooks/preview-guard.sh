#!/bin/bash
# preview-guard.sh — PreToolUse on Artifact: asks, every time, before an .html/.htm page from a mockups folder (.cc-artifacts/taskmaster/mockups, or an older project's taskmaster-docs/mockups) is published remotely. Off: CC_PREVIEW_GUARD=off (unset: /config option cc_preview_guard). Fails open: no jq, no ask; always exits 0.
# Misses: a mockup saved anywhere else, whatever its name: it publishes with no ask. Asks twice with ui-ux and taskmaster both installed.
# Why, limits, history: rationale/derivations/plugin-ui-ux.md § plugins/ui-ux/hooks/preview-guard.sh

# TWIN: plugins/ccm-work/parts/taskmaster/hooks/preview-guard.sh is an identical copy save this line.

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

[ "$(cc_option CC_PREVIEW_GUARD on)" = "off" ] && exit 0
command -v jq >/dev/null 2>&1 || exit 0
{
  input=$(cat)

  path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
  case "$path" in
    *.html | *.htm | *.HTML | *.HTM) ;;
    *) exit 0 ;;
  esac

  # A relative path is read from the payload's .cwd (the session's working directory, which follows cd), else from $PWD.
  case "$path" in
    /*) ;;
    *) cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null); path="${cwd:-$PWD}/$path" ;;
  esac
  # Resolves . and .. in the folder; one that does not exist stays as written.
  dir=$(CDPATH= cd -- "${path%/*}/" 2>/dev/null && pwd) && path="$dir/${path##*/}"
  case "$path" in
    */.cc-artifacts/taskmaster/mockups/* | */taskmaster-docs/mockups/*) ;;
    *) exit 0 ;;
  esac

  # Digits only: jq keeps the JSON valid, but a crafted PREVIEW_PORT would still read as prose in the guard's own voice.
  port="${PREVIEW_PORT:-8123}"
  case "$port" in '' | *[!0-9]*) port=8123 ;; esac

  jq -cn --arg p "$port" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason:
        ("This looks like a mockup or theme preview. Those belong on the local "
         + "preview server at http://localhost:" + $p + "/ — it carries the viewport "
         + "presets, the version picker, and push-reload that a published page does "
         + "not, and it keeps unreleased design work off a remote host. Publish only "
         + "if the point is sharing with someone who cannot reach this machine. "
         + "ccm-work and ccm-design each have this guard: turn cc_preview_guard off in /config for each one installed, or set CC_PREVIEW_GUARD=off "
         + "in the environment Claude Code starts with; an export inside a Bash call never reaches a hook.")
    }
  }'
} 2>/dev/null
exit 0
