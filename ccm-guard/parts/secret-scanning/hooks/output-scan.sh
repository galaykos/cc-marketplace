#!/bin/bash
# PostToolUse and PostToolUseFailure on every tool: adds one context line naming the label of each hooks/patterns.tsv row with a non-placeholder match in the tool's output (its string fields, or the failure's error), never the value. Never blocks, never masks.
# Releases a private key header in the test or fixture file the call names (tool_input.file_path or notebook_path) when no real body follows it, the write guard's rule (patterns.sh pat_fake_key); a Bash cat of one still fires.
# Misses: output past 1 MiB, base64 fields, JSON keys, an assigned value whose directory part exists under the call's cwd (read as a path), what patterns.tsv misses; repeats on every call that shows a value. Fail-open, a malformed patterns.tsv included. Off: CC_SECRET_OUTPUT_SCAN=off; unset, /config decides.
# Why, limits, history: rationale/derivations/plugin-secret-scanning.md § plugins/secret-scanning/hooks/output-scan.sh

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

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares. A <cwd> that is a link into
# a work tree: the parent of <cwd> that is git's toplevel, as <cwd> spells it, else (a link from outside it) its real path.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up top d pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    if top=$(CDPATH= cd -- "$1/$up" 2>/dev/null && pwd); then
      # The shell's .. leaves a link by the link's own path, git's by the directory it names.
      if ! [ "$top" -ef "$1/$up" ]; then
        d="$1"
        while [[ "$d" == ?*/* ]]; do
          d="${d%/*}"
          [ "$d" -ef "$1/$up" ] && { printf '%s\n' "$d"; return 0; }
        done
        top=$(CDPATH= cd -P -- "$1/$up" 2>/dev/null && pwd -P) || top="$1"
      fi
      printf '%s\n' "$top"; return 0
    fi
  fi
  if [ -n "$pd" ] && [ -d "$pd" ]; then
    case "$1/" in "$pd"/*) printf '%s\n' "$pd"; return 0 ;; esac
  fi
  printf '%s\n' "$1"
}

MAX_OUTPUT_BYTES=1048576
{
  [ "$(cc_option CC_SECRET_OUTPUT_SCAN on)" = off ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  tool=""; event=""; cwd=""; named=""
  { IFS= read -r tool; IFS= read -r event; IFS= read -r cwd; IFS= read -r named; } < <(printf '%s' "$input" | jq -r '.tool_name // "", .hook_event_name // "", .cwd // "", .tool_input.file_path // .tool_input.notebook_path // ""' 2>/dev/null)
  case "$event" in PostToolUse | PostToolUseFailure) ;; *) exit 0 ;; esac
  # Every string leaf, so a JSON-escaped quote never hides an assigned value; base64 media bytes stay out.
  text=$(printf '%s' "$input" | jq -r '[(.tool_response // .error // empty) | walk(if type == "object" then del(.base64) | (if (.type == "base64" or .type == "image") and (.data | type == "string" and length >= 256 and (.[0:256] | test("^[A-Za-z0-9+/]+$"))) then del(.data) else . end) else . end) | .. | strings] | join("\n")' 2>/dev/null | head -c "$MAX_OUTPUT_BYTES")
  [ -n "$text" ] || exit 0

  pat_file="$(dirname "$0")/patterns.tsv"
  . "$(dirname "$0")/patterns.sh" || exit 0
  pat_pin
  # Cheap exit before the validating load: most output matches no row. One alternation per flag, read as scan.sh's detect reads it.
  any_row() { awk -F'\t' -v f="$1" '/^#/ || NF != 4 || $1 == "placeholder" || $3 != f { next } { printf "%s(%s)", (n++ ? "|" : ""), $4 }' "$pat_file" 2>/dev/null; }
  cs=$(any_row -); ci=$(any_row i)
  { [ -n "$cs" ] && printf '%s' "$text" | pat_grep -qE -- "$cs"; } || { [ -n "$ci" ] && printf '%s' "$text" | pat_grep -qiE -- "$ci"; } || exit 0

  load_patterns "$pat_file" || exit 0
  # An assigned value is a path, not a secret, when the part before its last / is a directory: an echoed `secret-…: <path>` line.
  is_path() {
    local dir=${1%/*}
    [ "$dir" != "$1" ] && [ -n "$dir" ] || return 1
    case "$dir" in
      /*) [ -d "$dir" ] ;;
      '~/'*) [ -n "${HOME:-}" ] && [ -d "$HOME/${dir#\~/}" ] ;;
      *) [ -n "$cwd" ] && [ -d "$cwd/$dir" ] ;;
    esac
  }
  labels=""; pat_fk=""
  for k in "${!pat_re[@]}"; do
    opts=-oE; [ "${pat_flags[$k]}" = i ] && opts=-oiE
    while IFS= read -r m; do
      [ -n "$m" ] || continue
      pat_value "${pat_kind[$k]}" "$m"
      placeholder "$pat_v" "${pat_kind[$k]}" && continue
      [ "${pat_kind[$k]}" = assigned ] && is_path "$pat_v" && continue
      case "$m" in -----BEGIN*) pat_fixture_key "$named" "$cwd" "${pat_re[$k]}" "$text" && continue ;; esac
      labels="$labels${labels:+, }${pat_label[$k]}"
      break
    done < <(printf '%s' "$text" | pat_grep "$opts" -- "${pat_re[$k]}" 2>/dev/null)
  done
  [ -n "$labels" ] || exit 0
  jq -cn --arg c "secret-scanning: this ${tool:-tool} output holds what looks like ${labels}. It reached you unmasked: never repeat, log, commit or write the value; refer to it by its variable or file name. If it is real and was not meant to be read, tell the user so they can rotate it. CC_SECRET_OUTPUT_SCAN=off turns this off." \
    --arg ev "$event" '{hookSpecificOutput:{hookEventName:$ev,additionalContext:$c}}' 2>/dev/null
  exit 0
} 2>/dev/null
exit 0
