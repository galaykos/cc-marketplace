#!/bin/bash
# generated from templates/reminder-hook.sh.tmpl by scripts/generate.sh — edit the template or .chassis.json, not this file
# Fail open: one reminder when the prompt's first 400 characters ask for the work it nudges about: one line, plus at most one per route or exception the manifest adds (routeAlso, armsClarifyGate). Misses an ask past them or phrased as a question.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/reminder-hook.sh.tmpl
command -v jq >/dev/null 2>&1 || exit 0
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

# Shared block templates/blocks/phase-file.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-file.md
# cc_phase_file <root> <session_id> prints <root>/.cc-artifacts/cc-phase/<key>.json, that session's own phase sentinel; <key> is
# <session_id> with every byte outside A-Za-z0-9_- dropped. An empty key: no output, status 1. Creates nothing.
# cc_phase_file_legacy: the same key under <root>/.claude/cc-phase/, where plugins wrote it before 2026-11-14; read it, never write it.
# Misses: two ids equal once those bytes are dropped share one file (a UUID loses none).
cc_phase_file() {
  local key
  key=$(printf '%s' "${2:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
  [ -n "$key" ] || return 1
  printf '%s/.cc-artifacts/cc-phase/%s.json\n' "$1" "$key"
}
cc_phase_file_legacy() {
  local key
  key=$(printf '%s' "${2:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
  [ -n "$key" ] || return 1
  printf '%s/.claude/cc-phase/%s.json\n' "$1" "$key"
}

# Shared block templates/blocks/phase-guard.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-guard.md
# No template directive in these comments: _expand_includes copies this file raw, then conditionals and substitution run over all of it.
# cc_phase_guard returns 1 only when this session's sentinel (cc_phase_file of the cc_state_root and $sid, else cc_phase_file_legacy), unexpired,
# names a phase past $1's phase in this plugin's own lane.tsv; else 0. It deletes every sentinel older than cc_phase_ttl_min.
# cc_phase_now: the phase this session's unexpired sentinel names, or empty; another session's sentinel never counts.
# Set $cwd, or $input (the hook payload; an empty $cwd is then assigned its .cwd), and $sid before the call: without
# $sid, or with neither $cwd nor $input, it always proceeds.
# Misses: a bare prompt writes no phase, so nothing stands down outside a run a command declared; without jq, cc_state_root or cc_phase_file it proceeds.
cc_phase_ttl_min=120
cc_phase_now=""
cc_phase_guard() { # $1 = this artifact's id, e.g. ccm-work:remind. 0 = proceed.
  local sentinel lane want have root d
  command -v jq >/dev/null 2>&1 || return 0
  [ -n "${cwd:-}" ] || cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] || return 0
  root=$(cc_state_root "$cwd") || return 0
  [ -d "$root/.cc-artifacts/cc-phase" ] || [ -d "$root/.claude/cc-phase" ] || return 0
  for d in "$root/.cc-artifacts/cc-phase" "$root/.claude/cc-phase"; do
    if [ -d "$d" ]; then find "$d" -maxdepth 1 -name '*.json' -mmin +"$cc_phase_ttl_min" -exec rm -f {} + 2>/dev/null; fi
  done
  sentinel=$(cc_phase_file "$root" "${sid:-}") || return 0
  [ -r "$sentinel" ] || sentinel=$(cc_phase_file_legacy "$root" "${sid:-}") || return 0
  [ -r "$sentinel" ] || return 0
  [ -z "$(find "$sentinel" -maxdepth 0 -mmin +"$cc_phase_ttl_min" 2>/dev/null)" ] || return 0

  have=$(jq -r '.phase // empty' "$sentinel" 2>/dev/null) || return 0
  [ -n "$have" ] || return 0
  cc_phase_now="$have"

  lane="${CLAUDE_PLUGIN_ROOT:-}/lane.tsv"
  [ -r "$lane" ] || return 0
  want=$(awk -F'\t' -v a="$1" '$1==a {print $3; exit}' "$lane" 2>/dev/null)
  [ -n "$want" ] || return 0
  [ "$want" = any ] && return 0

  cc_phase_ix() { case "$1" in
    understand) echo 1 ;; shape) echo 2 ;; decide) echo 3 ;; plan) echo 4 ;;
    build) echo 5 ;; verify) echo 6 ;; review) echo 7 ;; ship) echo 8 ;; *) echo 0 ;;
  esac; }
  local wi hi; wi=$(cc_phase_ix "$want"); hi=$(cc_phase_ix "$have")
  { [ "$wi" = 0 ] || [ "$hi" = 0 ]; } && return 0
  [ "$hi" -gt "$wi" ] && return 1
  return 0
}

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

# Shared block templates/blocks/prompt-shape.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/prompt-shape.md
# Prompt-shape tests for a UserPromptSubmit hook; each reads only its arguments (cc_prompt_unpaste, cc_prompt_unrelay,
#   cc_prompt_auth_surface: stdin; cc_prompt_scheduled: the file it names) and writes nothing.
# cc_prompt_frame <prompt>: status 0 when <prompt> opens as a harness frame or a host /loop tick, or a line opens with the hand-back marker.
# cc_prompt_scheduled <prompt> <transcript>: status 0 when <transcript> holds a ScheduleWakeup or CronCreate call whose prompt is
#   <prompt> exactly: a timer re-delivering an earlier ask, which the hook payload does not mark. Needs jq.
# cc_prompt_auth_surface: filter for paths; prints each stdin line naming an auth, secret, payment or migration surface (not `author`;
#   sign-up only as a word or a camelCase part, so not DesignUpdates).
# cc_prompt_auth_ask <text>: status 0 when <text> names an auth, account, invite, secret or payment surface as a word, camelCase split;
#   no bare session, token, guard or crypt (design tokens, a session retro, a guard clause).
# cc_prompt_unpaste: filter; cuts each <pasted_content …>…</pasted_content …> span, keeps text beside a tag, drops lines it emptied;
#   an opening tag with no closing tag after it cuts only itself.
# cc_prompt_unrelay: filter; prints what follows the leading <hc from=…>…</hc> coordinator relays (nesting counted, the blank space after
#   each dropped); a relay with no closing tag leaves nothing, and text not opening with a relay passes through whole.
# cc_prompt_unbutton: filter; text opening the desktop app's Create PR button (<create-pr-command>…</create-pr-command>) prints only what
#   follows its closing tag, leading blank space dropped; the button with nothing typed after it, or with no closing tag, passes through whole.
# cc_prompt_ship_only <text> <verb-ERE>: status 0 when every <verb-ERE> match is create, add, open or make governing a PR, pull request
#   or commit, or a branch, push, merge, tag or release once a PR, commit, `git` or a name beside the noun marks the text as git work;
#   a hyphen-, slash-, dot- or underscore-joined name (fix-login, feature/add-auth) is one word, holds no verb, may follow the noun.
#   Also 0 for text opening <create-pr-command>: the desktop app's Create PR button, a ship ask whose steps the host wrote.
# cc_prompt_question <text> <verb-ERE>: status 0 when <text> ends in `?` and holds no <verb-ERE> match and no request (can/could
#   you|someone, please, why, any idea), or holds a hands-off ask (don't work on it, don't change anything yet) and, outside it, no match
#   opening a clause or following to, please, a modal or a conjunction (`the deploy` is a noun, `then deploy` an ask).
cc_prompt_frame() {
  case "${1:-}" in
    '<system-reminder>'*|'<task-notification'*|'[SYSTEM NOTIFICATION'*|'Stop hook feedback:'*) return 0 ;;
    'Another Claude session sent a message:'*|'<agent-message'*|'<cross-session-message'*) return 0 ;;
    '<ci-monitor-event'*|'<side-sessions-event'*) return 0 ;;
    '# Autonomous loop check'*|'# Autonomous loop tick'*|'# /loop tick'*) return 0 ;;
    *'[Subagent hand-back]'*) printf '%s\n' "$1" | grep -qE '^[*_[:space:]]*\[Subagent hand-back\]' ;;
    *) return 1 ;;
  esac
}
cc_prompt_scheduled() {
  local n
  [ -n "${1:-}" ] && [ -f "${2:-}" ] || return 1
  n=$(printf '%s' "$1" | jq -Rs . 2>/dev/null) && [ -n "$n" ] || return 1
  grep -F -- "\"prompt\":$n" "$2" 2>/dev/null | grep -qE '"name":"(ScheduleWakeup|CronCreate)"'
}
cc_prompt_auth_surface() {
  LC_ALL=C awk '{ l = " " tolower($0) " " } l ~ /auth[^o]|authori[sz]|login|passw|token|secret|credential|polic|permission|role|guard|middleware|impersonat|session|oauth|webhook|payment|crypt|registration|[^a-z]sign[-_ ]?up|[ \/]migrations\// || /Sign[-_]?[Uu]p/'
}
cc_prompt_auth_ask() {
  printf '%s\n' "${1:-}" | sed -E 's/([a-z])([A-Z])/\1 \2/g' | grep -qiE "(^|[^a-z])((un|re|o)?auth(ori[sz]|[^o]|$)|log[- ]?(in|out)|logged[- ]?(in|out)|sign(ed)?[-_ ]?(in|up|out)s?([^a-z]|$)|pass(w|key)|secrets?([^a-z]|$)|credential|polic|permission|roles?([^a-z]|$)|middleware|impersonat|webhook|payment|(en|de|b)crypt|cryptograph|registration|accounts?([^a-z]|$)|invit(e|ation)|(api|access|refresh|bearer|reset)[-_ ]?(tokens?|keys?)|session[-_ ]?(cookie|token|id|fixation|hijack)|(2fa|mfa|two[- ]factor|sso|saml|jwts?|[cx]srf)([^a-z]|$))|(^|/)migrations/"
}
cc_prompt_unpaste() {
  awk '{ a[NR] = $0; if (index($0, "</pasted_content")) z = NR }
    END { for (n = 1; n <= NR; n++) { out = ""; line = a[n]; cut = p
      while (1) {
        if (p) { j = index(line, "</pasted_content"); if (!j) break
                 line = substr(line, j); k = index(line, ">"); line = k ? substr(line, k + 1) : ""; p = 0 }
        else { i = index(line, "<pasted_content"); if (!i) { out = out line; break }
               out = out substr(line, 1, i - 1) " "; line = substr(line, i); cut = 1
               if (n < z + 0 || index(line, "</pasted_content")) p = 1
               else { k = index(line, ">"); if (!k) { out = out line; break }; line = substr(line, k + 1) } } }
      if (!cut || out ~ /[^[:space:]]/) print out } }'
}
cc_prompt_unrelay() {
  LC_ALL=C awk 'BEGIN { RS = "\001" } { s = $0
    while (substr(s, 1, 9) == "<hc from=") { d = 0
      while (1) { a = index(s, "<hc from="); b = index(s, "</hc>"); if (!b) { s = ""; break }
        if (a && a < b) { d++; s = substr(s, a + 9) } else { d--; s = substr(s, b + 5); if (d <= 0) break } }
      sub(/^[ \t\r\n]+/, "", s) }
    printf "%s", s }'
}
cc_prompt_unbutton() {
  LC_ALL=C awk 'BEGIN { RS = "\001" } { s = $0; b = index(s, "</create-pr-command>")
    if (substr(s, 1, 19) == "<create-pr-command>" && b) { t = substr(s, b + 20); sub(/^[ \t\r\n]+/, "", t); if (t != "") s = t }
    printf "%s", s }'
}
cc_prompt_ship_only() {
  local t v s n
  [ -n "${2:-}" ] || return 1
  case "${1:-}" in '<create-pr-command>'*) return 0 ;; esac
  t=$(printf '%s' "${1:-}" | tr '\n' ' ' | sed -E 's#[[:alnum:]]+([-/_.][[:alnum:]]+)+#x#g; s/ +([Aa]nd|[Tt]hen|&) +/ ; /g')
  v=$(printf '%s' "$t" | grep -oiE "($2)" | grep -c .)
  n='prs?|pull[ -]requests?|commits?'
  printf '%s' "$t" | grep -qiE "(^|[^a-z])($n|git|(x|feature|hotfix|release) +(branch(es)?|tags?|releases?))([^a-z]|$)|(^|[^a-z])(branch(es)?|tags?|releases?) +x([^a-z]|$)" \
    && n="$n|branch(es)?|push(es)?|merges?|tags?|releases?"
  s=$(printf '%s' "$t" | grep -oiE "($2)( +(a|an|the|new|draft|this|that|my|our|feature|hotfix|release|git|remote|local|separate|fresh))*( +[^ .,;:!?]+)? +($n)( +x)?( *([.,;:!?]|$)| +(for|from|off|against|called|named)([^a-z]|$))" \
    | grep -ciE '^(create|add|open|make)([^a-z]|$)')
  [ "${v:-0}" -gt 0 ] && [ "${s:-0}" -ge "$v" ]
}
cc_prompt_question() {
  local t h
  [ -n "${2:-}" ] || return 1
  t=$(printf '%s' "${1:-}" | tr '\n' ' ' | sed 's/[[:space:]]*$//')
  case "$t" in *'?') printf '%s' "$t" | grep -qiE "($2)|(^|[^a-z])((can|could|would|will) +(you|u|we|someone|anyone)|please|why|any +ideas?)([^a-z]|$)" || return 0 ;; esac
  h="(^|[^a-z])(don't|don’t|dont|do not|never)( +start)? +work(ing)? on +(anything|it|this|that)( *[.,;:!?]| +(yet|for now|until|before)([^a-z]|$)| *$)|(^|[^a-z])(don't|don’t|dont|do not) +(touch|change|edit|modify|build|code|write|fix|make|implement) +anything +(yet|for now|until|before)([^a-z]|$)|^[[:space:]]*(please,? +)?(don't|don’t|dont|do not) +(touch|change|edit|modify|build|code|write|fix|make|implement) +anything[[:space:][:punct:]]*$"
  printf '%s' "$t" | grep -qiE "$h" || return 1
  ! printf '%s' "$t" | tr 'A-Z' 'a-z' | sed -E "s#$h# ; #g" \
    | grep -qiE "(^|[.,;:!?]|(^|[^a-z])(and|but|then|so|also|first|just|now|please|to|should|must|can|could|will|would|let'?s))[^a-z0-9]*($2)"
}

{
  is_machinery_prompt() {
    printf '%s' "$head" | grep -qiE 'hook (success|feedback|output)|task-notification|SYSTEM NOTIFICATION|UserPromptSubmit'
  }
  # The noun must start a word or directly follow the verb, else `fix the webhook handler` counts as a hook change.
  # A React hook, a Vite plugin or a DB trigger is work: only a Claude Code word in `head` or `ctx` (which keeps what backticks quote) makes an edit of one about Claude Code.
  # Stop and Notification are plain words too: they count as the host spells them, inside a sentence, before hook.
  is_about_hooks() {
    printf '%s' "$head" | grep -qiE '(delete|remove|uninstall|disable|install|list|which|audit|fix|update|change|write|rewrite|edit)([a-z -]{0,39}[ -])?(plugin|hook|reminder|trigger)' || return 1
    ctx=$(printf '%s\n%s' "$head" "$ctx")
    printf '%s' "$ctx" | grep -qiE '(^|[^a-z])(claude[ -]code|claude[ -]plugins?|(claude|reminder|plugin)[ -]hooks?|marketplace|skill-router|ccm-(work|code|design|guard))([^a-z]|$)|plugin\.json|(^|[^a-z])/plugin([^a-z]|$)|hooks\.json|\.claude/(settings|hooks)' && return 0
    printf '%s' "$ctx" | grep -qE '(^|[^A-Za-z])(UserPromptSubmit|PreToolUse|PostToolUse(Failure)?|SessionStart|SessionEnd|SubagentStart|SubagentStop|PreCompact|PermissionRequest)([^A-Za-z]|$)|[A-Za-z] (Stop|Notification)[ -]hook([^A-Za-z]|$)'
  }
  is_own_echo() {
    printf '%s' "$head" | grep -qF '/ccm-work:task'
  }
  # Asking whether to do the work is not asking for it; one imperative trigger clause is enough to speak.
  is_question_only() {
    clauses=$(printf '%s' "$head" | awk '{gsub(/\?/," __Q__\n"); gsub(/\. /,"\n"); print}')
    if printf '%s\n' "$clauses" | grep -qiE '\b(build|create|add|implement|develop|rewrite|refactor|fix|update|change|write)\b'; then
      printf '%s\n' "$clauses" | grep -iE '\b(build|create|add|implement|develop|rewrite|refactor|fix|update|change|write)\b' \
        | grep -qvE '(__Q__|^[[:space:]]*(can|could|should|would|shall|is|are|was|were|do|does|did|am|will|what|why|how|when|where|which|who|whether)[^a-z])' \
        || return 0
    fi
    return 1
  }
  # cc_plugin_off <plugin> <this plugin> <marketplace>: status 0 when the settings turn <plugin> off, or list this one as on and <plugin> not at all. Managed beats local beats
  # project beats user, a file that does not parse counts for nothing, and the host reads settings.local.json at the git toplevel and in a worktree's main checkout too.
  cc_plugin_off() {
    local cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}" proj="${CLAUDE_PROJECT_DIR:-.}" top main f
    top=$(git -C "$proj" rev-parse --show-toplevel) || top=$proj
    main=$(CDPATH= cd -- "$proj" && f=$(git rev-parse --git-common-dir) && CDPATH= cd -- "$f/.." && pwd -P) || main=$top
    for f in "$cfg/settings.json" "$proj/.claude/settings.json" "$main/.claude/settings.local.json" "$top/.claude/settings.local.json" "$proj/.claude/settings.local.json" \
             '/Library/Application Support/ClaudeCode/managed-settings.json' /etc/claude-code/managed-settings.json; do
      [ -r "$f" ] && jq -c '.enabledPlugins? | objects' "$f"
    done | jq -es --arg k "$1@$3" --arg own "$2@$3" 'add // {} | if has($k) then .[$k] == false else (.[$own] // false) != false end' >/dev/null
  }
  # yes | no | unknown for a plugin beside this one on disk (versioned: a version without .orphaned_at, and not turned off); an unrecognised layout is unknown, so the text stays as shipped.
  cc_sibling_state() {
    [ -d "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/../$1" ] && { echo yes; return 0; }
    root="${CLAUDE_PLUGIN_ROOT:-}"
    own=$(jq -r '.name // empty' "$root/.claude-plugin/plugin.json" 2>/dev/null)
    [ -n "$own" ] || { echo unknown; return 0; }
    if [ "$(basename "$root")" = "$own" ]; then base=$(dirname "$root"); layout=flat
    elif [ "$(basename "$(dirname "$root")")" = "$own" ]; then base=$(dirname "$(dirname "$root")"); layout=versioned
    else echo unknown; return 0; fi
    [ -d "$base/$1" ] || { echo no; return 0; }
    [ "$layout" = versioned ] || { echo yes; return 0; }
    cc_plugin_off "$1" "$own" "${base##*/}" && { echo no; return 0; }
    for v in "$base/$1"/*/; do [ -d "$v" ] && [ ! -e "$v.orphaned_at" ] && { echo yes; return 0; }; done
    echo no
  }
  # Flat, never nested under a per-key dir: the sweep's rmdir at -maxdepth 1 cannot clear a nested one.
  claim_rank() {
    mkdir "${TMPDIR:-/tmp}/cc-remind-$key-rank-25" 2>/dev/null
  }
  best_rank() {
    ls -d "${TMPDIR:-/tmp}/cc-remind-$key-rank-"* 2>/dev/null \
      | sed 's/.*-rank-//' | sort -n | head -1
  }
  sweep_stale_markers() {
    find "${TMPDIR:-/tmp}" -maxdepth 1 \( -name 'cc-remind-*' -o -name 'cc-workprompt-*' \) -type d -mmin +1440 -exec rmdir {} + 2>/dev/null
  }

  input=$(cat)
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
  case "$prompt" in "" | "/"*) exit 0 ;; esac # empty, or slash commands manage their own flow
  # CC_REMIND=off silences every reminder hook, the cc_remind /config option only this plugin's; a non-empty CC_REMIND wins.
  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac
  # promptShape: a harness frame (hand-back, notification, /loop tick) is not the user's ask, and a <pasted_content> span is reference.
  cc_prompt_frame "$prompt" && exit 0
  # relayQuiet (needs promptShape): coordinator relays (<hc from=…>…</hc>, one or more, nesting counted) arrive already clarified;
  # what follows the last is judged alone, frames included, and $prompt is restored for the rank key and the scheduled check.
  full=$prompt
  case "$prompt" in '<hc from='*)
    prompt=$(printf '%s' "$prompt" | cc_prompt_unrelay)
    [ -n "$prompt" ] || exit 0
    cc_prompt_frame "$prompt" && exit 0 ;;
  esac
  # Only the head outside fences and backtick spans counts: a pasted log or quote buries its keywords.
  scrub=$(printf '%s' "$prompt" | cc_prompt_unbutton | cc_prompt_unpaste | awk '/^```/{f=!f; next} !f')
  ctx=$(printf '%s' "$scrub" | tr -d '`' | tr '\n' ' ' | cut -c1-400)
  head=$(printf '%s' "$scrub" | sed 's/`[^`]*`//g' | tr '\n' ' ' | cut -c1-400)
  is_machinery_prompt && exit 0
  is_about_hooks && exit 0
  is_own_echo && exit 0
  is_question_only && exit 0
  # shipVerbs, not regex: a regex of nouns (api-design's) never matches a verb. Needs promptShape.
  cc_prompt_ship_only "$head" '\b(build|create|add|implement|develop|rewrite|refactor|fix|update|change|write)\b' && exit 0
  prompt=$full
  # sid before cc_phase_guard: its session check reads it.
  sid=$(printf '%s' "$input" | jq -r '.session_id // ""' 2>/dev/null)
  cc_phase_guard 'ccm-work:remind' || exit 0
  if printf '%s' "$head" | grep -qiE '\b(build|create|add|implement|develop|rewrite|refactor|fix|update|change|write)\b'; then
    # A /loop or ScheduleWakeup re-fire repeats an earlier ask on a timer: the /loop that set it was a slash command, and nobody is there to answer.
    cc_prompt_scheduled "$prompt" "$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)" && exit 0
    # MONOTONIC PRECEDENCE: the best rank eligible this turn always speaks; a worse rank that reads before it claims also prints.
    key=$(printf '%s%s%s' "$sid" "$prompt" "$cc_phase_now" | cksum | cut -d' ' -f1)
    claim_rank
    best=$(best_rank)
    if [ -z "$best" ] || [ "$best" = '25' ]; then
      # ultra.sh speaks for a prompt it boosts and sends it to the pipeline: no line here points away from that.
      boost=$(printf '%s' "$head" | cut -c1-200); boosted=""
      boost=$(printf '%s' "$boost" | sed -E 's/([.!?]).*/\1/')
      case "$boost" in *'?') ;; *) printf '%s' "$boost" | grep -qiE '^[[:space:]]*((please|run|do|use|start|with|in)[[:space:]]+)*ultra-?(task|goal)([[:space:]:,.!]|$)' \
        && ! printf '%s' "$boost" | grep -qiE 'ultra-?(task|goal)[[:space:]]+(is|was|does|did|has|should|must|can|active|mode|section|skill|hook|flag|token|directive|vs|or)([^a-z]|$)' && boosted=1 ;; esac
      msg='ccm-work: before the first edit the user answers, unless this prompt is their answer, says not to ask, or types a hands-off mode. Small ask: put your reading and every open choice to them in one batch, then do it inline with /ccm-work:work. Large or vague ask, or an intake line came with it: ask in rounds, as the full pipeline does'
      [ "$(cc_sibling_state 'code-architecture')" = no ] && msg='ccm-work: before the first edit the user answers, unless this prompt is their answer, says not to ask, or types a hands-off mode. Small ask: put your reading and every open choice to them in one batch, then do it inline. Large or vague ask, or an intake line came with it: ask in rounds, as the full pipeline does'
      [ -n "$boosted" ] || printf '%s (%s).\n' "$msg" '/ccm-work:task'
      [ -n "$boosted" ] || { [ "$(cc_sibling_state 'overseer')" = yes ] && printf '%s\n' 'A whole product across sessions: the user types /ccm-work:start.'; }
      # The build-vs-buy test of approaches/hooks/remind.sh, whose own line yields to this one on every prompt that holds one of its verbs.
      bvb_v='\b(build|implement|write|create)\b|roll[[:space:]-]*(my|our|your)?[[:space:]-]*own|from[[:space:]]scratch|hand[[:space:]-]*roll'; bvb_n='\b(auth(entic\w*|ori[sz]\w*)?|login|session|oauth2?|jwt|password[[:space:]]hash|parser|tokeni[sz]er|date[[:space:]-]*(lib|library|math|parsing)|time[[:space:]]?zone|queu(e|e?ing)|job[[:space:]]queue|message[[:space:]]broker|cache|rate[[:space:]-]*limit(er|ing)?|state[[:space:]]machine|pdf|csv[[:space:]]parser|email[[:space:]]sending|smtp|payment|billing|encryption|crypto(graph\w*)?|hashing|search[[:space:]]engine|full[[:space:]-]*text[[:space:]]search|orm|scheduler|cron(job|tab)?|websocket|pub[[:space:]-]*sub|i18n|internationali[sz]ation|feature[[:space:]]flag|markdown[[:space:]]parser|diff(ing)?[[:space:]]algorithm|uuid|slug(ify)?)s?\b'
      printf '%s' "$head" | grep -qiE "($bvb_v)[^.,;:!?]{0,40}($bvb_n)|($bvb_n)[^.,;:!?]{0,40}($bvb_v)" \
        && ! printf '%s' "$head" | tr 'A-Z' 'a-z' | sed -E 's/(my|our|your)[[:space:]-]+own([^a-z]|$)/ /g' | grep -qE '\b(our|existing|current)([[:space:]]+[a-z0-9-]+){0,2}[[:space:]]+(gateway|provider|processor|vendor|sdk)s?\b' \
        && printf '%s\n' 'It names something a library or service may already do: check for one before writing it by hand (/ccm-work:approach-deliberation, its build-vs-buy guide).'
      [ -z "$boosted" ] || exit 0
      # An auth change is never a small ask: the prompt-shape block's auth words say so (needs promptShape).
      cc_prompt_auth_ask "$head" && printf '%s\n' 'The prompt names an auth surface: treat it as a large ask, however small it looks.'
    fi
    sweep_stale_markers
  fi
} 2>/dev/null
exit 0
