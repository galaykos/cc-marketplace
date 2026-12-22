#!/bin/bash
# notice.sh — UserPromptSubmit: on the session's first prompt that asks to build or redesign a website, landing page, marketing site, app, dashboard or design system, reads `claude plugin list --json` once in the project and, when taskmaster, craft-layer, design-kit, code-architecture or approaches is not enabled, adds one context line naming them and how to turn them on. Off: CC_ALL_PLUGINS_NOTICE=off. Fails open.
# Misses: an ask past the first 400 characters, in a question, or with the noun first unless "build it" follows; plugins loaded by --plugin-dir or --settings read as off; a "build the app" compile ask speaks.
# Why, limits, history: rationale/derivations/plugin-all-plugins.md § plugins/all-plugins/hooks/notice.sh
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
  [ "$(cc_option CC_ALL_PLUGINS_NOTICE on)" = off ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
  # A slash command runs its own procedure; a prompt opening with < or [ is a harness frame, not the user's ask.
  case "$prompt" in '' | /* | '<'* | '['*) exit 0 ;; esac

  clauses=$(printf '%s' "$prompt" | sed 's/`[^`]*`//g' | head -c 400 | tr 'A-Z' 'a-z' \
    | awk '{ gsub(/[.!?;] +/, "&\n"); print }' \
    | grep -vE '^[^a-z]*(how|what|why|where|when|which|who|whether|is|are|does|do|did|should|shall)[^a-z]')
  # The verb opens the clause or follows a word that leads one, so "the build" and "website design" stay nouns.
  lead="(^[^a-z]*|(^|[^a-z'])(to|please|pls|and|then|so|now|just|also|first|lets|let's|let us|we|we're|i|i'm|i'd|you|u|me|us|can|could|would|will|must|gonna|help) +)"
  verb="(build|create|design|redesign|restyle|rebuild|revamp|overhaul|scaffold|craft)(s|ing)?|set(ting)? ?up|make( me| us)? (a|an|new)"
  noun="websites?|web ?sites?|sites?|landing( pages?)?|marketing (sites?|pages?)|home ?pages?|web ?apps?|apps?|applications?|dashboards?|admin (panels?|dashboards?)|design (systems?|languages?)|storefronts?|portals?"
  printf '%s\n' "$clauses" | grep -qE "${lead}(${verb})[^a-z]([^.!?;]{0,60}[^a-z-])?(${noun})([^a-z-]|$)|(^|[^a-z])(want|need)s? (a|an|new)( [a-z-]+){0,2} (${noun})([^a-z-]|$)|(^|[^a-z-])(${noun})[^a-z-]([^.!?;]{0,60}[^a-z])?(build|create|design|redesign|restyle|craft|make) (it|one|this|that)([^a-z]|$)" || exit 0

  # One per session, claimed before the CLI runs so it runs once; UserPromptSubmit never fires inside a subagent. No marker, no notice.
  key=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null)
  [ -n "$key" ] || exit 0
  key=$(printf '%s' "$key" | cksum | cut -d' ' -f1)
  find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'cc-all-plugins-notice-*' -type d -mmin +1440 -exec rmdir {} + 2>/dev/null
  mkdir "${TMPDIR:-/tmp}/cc-all-plugins-notice-$key" 2>/dev/null || exit 0

  proj="${CLAUDE_PROJECT_DIR:-}"
  [ -n "$proj" ] && [ -d "$proj" ] || proj=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$proj" ] && [ -d "$proj" ] || exit 0
  command -v claude >/dev/null 2>&1 || exit 0
  # The host's own verdict for this directory: each row's enabled merges every settings scope the CLI reads.
  list_plugins() {
    export DISABLE_AUTOUPDATER=1 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
    if command -v timeout >/dev/null 2>&1; then exec timeout 8 claude plugin list --json
    elif command -v gtimeout >/dev/null 2>&1; then exec gtimeout 8 claude plugin list --json
    elif command -v perl >/dev/null 2>&1; then exec perl -e 'alarm shift; exec @ARGV' 8 claude plugin list --json
    else exec claude plugin list --json; fi
  }
  list=$(CDPATH= cd -- "$proj" && list_plugins </dev/null 2>/dev/null) || exit 0
  # A list that does not show all-plugins itself enabled is not this session's view: stay silent.
  res=$(printf '%s' "$list" | jq -r 'select(type == "array")
    | [.[] | select(.enabled == true) | (.id // "" | tostring | split("@")[0])] as $on
    | select($on | index("all-plugins"))
    | (["taskmaster", "craft-layer", "design-kit", "code-architecture", "approaches"] - $on | join(", "))
      + "|" + (if $on | index("stack-scan") then "/stack-scan:plugin-scout" else "" end)' 2>/dev/null)
  off=${res%%|*} scout=${res#*|}
  [ -n "$off" ] || exit 0
  how="/plugin turns them on, then /reload-plugins"
  [ -n "$scout" ] && how="$how; $scout picks them for this project"
  jq -cn --arg m "[all-plugins] This prompt asks to build a product surface, and these plugins are not enabled in this session: $off. They carry the intake questions, design boards and planning steps for this kind of work. In your reply, before any tool call and after any Reading line, give one line telling the user which are off and that $how; say it once. CC_ALL_PLUGINS_NOTICE=off hides this notice." \
    '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $m}}'
} 2>/dev/null
exit 0
