#!/bin/bash
# UserPromptSubmit: on the session's first work-shaped prompt (not a harness frame or the Create PR button pressed alone) that no ScheduleWakeup or CronCreate call scheduled, hands the model the rules for judging the host's command listing. It picks no command; fails open.
# Misses a symptom without a state verb; fires on a chat sentence carrying one, or a ?-ended one naming a making verb; waits out a ?-ended symptom with no making verb or request form. Off: CC_REMIND=off or CC_ROUTE=off; unset, /config.
# Once more per session, on a prompt judging the look (a look word after a UI noun, a craft ask, `the site screams AI`), the same rules scoped to design and craft commands. Misses `it looks generic` or `it screams AI` with no UI noun; fires on `the API design is generic`.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/hooks/route-prompt.sh
MARKER_TTL_MIN=1440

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
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
  case "$prompt" in "") exit 0 ;; esac

  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac
  case "$(cc_option CC_ROUTE on)" in off) exit 0 ;; esac

  # A harness frame (the shared prompt-shape list) is not a human turn.
  cc_prompt_frame "$prompt" && exit 0

  # Slash commands manage their own flow.
  case "$prompt" in "/"*) exit 0 ;; esac

  # A paste is reference and the Create PR button's steps are the app's, their verbs not the ask; a paste alone is the ask, read whole, and the button alone a ship the app already scripted.
  scrub=$(printf '%s' "$prompt" | cc_prompt_unbutton | cc_prompt_unpaste)
  case "$scrub" in *[![:space:]]*) ;; *) scrub=$prompt ;; esac
  case "$scrub" in '<create-pr-command>'*) exit 0 ;; esac
  scrub=$(printf '%s' "$scrub" | awk '/^```/{f=!f; next} !f')
  ctx=$(printf '%s' "$scrub" | tr -d '`' | tr '\n' ' ' | cut -c1-400)
  scrub=$(printf '%s' "$scrub" | sed 's/`[^`]*`//g')
  head=$(printf '%s' "$scrub" | tr '\n' ' ' | cut -c1-400)
  printf '%s' "$head" | grep -qiE 'hook (success|feedback|output)|task-notification|SYSTEM NOTIFICATION|UserPromptSubmit|\[ccm-guard\]' && exit 0
  # Without a Claude Code word a React hook, a Vite plugin or a DB trigger is work; ctx keeps what backticks quote, so a quoted hooks.json counts.
  about_machinery() {
    local hit
    hit=$(printf '%s' "$head" | grep -oiE '(delete|remove|uninstall|disable|install|list|which|audit|fix|update|change|write|rewrite|edit)([a-z -]{0,39}[ -])?(plugin|hook|reminder|router|route|trigger|catalog)') || return 1
    printf '%s\n' "$hit" | grep -qiE '[ -](router|route|catalog)' && return 0
    ctx="$head $ctx"
    printf '%s' "$ctx" | grep -qiE '(^|[^a-z])(claude[ -]code|claude[ -]plugins?|(claude|reminder|plugin|stop)[ -]hooks?|marketplace|skill-router|ccm-(work|code|design|guard))([^a-z]|$)|plugin\.json|(^|[^a-z])/plugin([^a-z]|$)|hooks\.json|\.claude/(settings|hooks)' && return 0
    printf '%s' "$ctx" | grep -qE '(^|[^A-Za-z])(UserPromptSubmit|PreToolUse|PostToolUse(Failure)?|SessionStart|SessionEnd|SubagentStart|SubagentStop|PreCompact|PermissionRequest)([^A-Za-z]|$)'
  }
  about_machinery && exit 0

  # A question or a hands-off ask is not a work request; one asking for strong-tier work outside the hands-off clause, or a request form (`can you…?`), is.
  strong='build|create|make|add|implement|develop|write|rewrite|refactor|migrate|port|fix|debug|review|audit|design|redesign|restyle|theme|style|test|deploy|ship|optimi[sz]e|speed up|scaffold|set ?up|plan|spec|integrate|automate|investigate|500s?|regress(ed|ion)?|not working'
  cc_prompt_question "$scrub" "\b($strong)\b" && exit 0
  # A look judgement or craft ask gets the rules once more, scoped to design and craft. A look word needs a UI noun before it (`the CI log is ugly` is silent);
  # generic or templated needs a page-level noun or a look verb (`the Button component is generic` is code), and empty, plain or dated a look verb (`the page is empty` is a bug).
  ui='sites?|website|homepage|landing|hero|design|ui|ux|layout|typography|visuals?|aesthetics?|branding|pages?|fonts?|typefaces?|styling|colou?rs?|palette|theme|header|footer|navbar|nav|sections?|cards?|buttons?|icons?|illustrations?|graphics|imagery|images|screens?|dashboard|front-?end|spacing|whitespace|logo'
  page='sites?|website|homepage|landing|hero|design|ui|ux|layout|typography|visuals?|aesthetics?|branding'
  j1='ugly|bland|boring|dull|cluttered|amateur(ish)?|soulless|lifeless|sterile|uninspir(ed|ing)|underwhelming|forgettable|meh|cookie-?cutter|not (quite |yet )?(there|right)'
  j2='generic|templat(e|ed|ey|y)|stock'
  pivot=
  printf '%s' "$head" | grep -qiE "\b($ui)\b[^.!?;]{0,30}\b(looks?|looked|looking|feels?|felt|seems?)( +[a-z]+){0,2} +($j1|$j2|empty|plain|sparse|bare|flat|thin|basic|cheap|dated|off)\b|\b($ui)\b[^.!?;]{0,30}\b(is|are|was|were|less|too)( +[a-z]+){0,2} +($j1)\b|\b($page)\b[^.!?;]{0,30}\b(is|are|was|were|less|too)( +[a-z]+){0,2} +($j2)\b|\b(design|ui|visuals?|styling|layout)\b[^.!?;]{0,30}\bnot (quite |yet )?(there|right)\b|\b(custom|bespoke|more|better|nicer|richer|some|new|add|want|need|polish|improve|refine|change|swap|replace)( +[a-z-]+){0,2} +(graphics|illustrations?|animations?|motion|typography|typefaces?|fonts?|imagery|artwork|visuals|icons?|micro-?interactions?)\b|\bpolish(ed|ing)?( +up)?( +(the|this|our|my))? +($ui)\b|\b($ui)\b[^.!?;]{0,30}\b(screams?|looks?|feels?)( +like)?( +an?)? +(ai|template)\b" && pivot=1
  # One grep, three tiers: validate.sh allows four prompt greps here (two refusals, the look test above, this), so a new tier is an alternation in it, never a fifth line.
  # A weak symptom (down, slow, broken…) or error/crash counts only after a state or weak-tier verb, or error opening a sentence: bare, they match `scroll down` and `that error message in the log`.
  work=
  printf '%s' "$head" | grep -qiE "\b($strong|why is)\b|\b(is|are|was|were|been|went|going|get(s|ting)?|got|keeps?|kept|still|now|seems?|looks?|am|an|with|see(s|ing)?|saw|throw(s|ing|n)?|threw)\b[[:space:]]+([a-z]+[[:space:]]+)?\b(down|slow(er)?|broken|failing|fails|leak(s|ing)?|stuck|crash(es|ed|ing)?|errors?)\b|(^|[.!?;:][[:space:]]+)errors?\b" && work=1
  # Verbs that are nouns as often (the update is live, a rename) count only where they open a clause or follow please, to, you or then, with something to act on.
  asks_change() {
    printf '%s' "$head" | tr 'A-Z' 'a-z' | awk '
      { gsub(/hook up/, "hookup"); gsub(/get rid of/, "getrid"); gsub(/clean up/, "cleanup"); gsub(/sort out/, "sortout"); gsub(/[.,;:!?()]+/, " | ")
        n = split($0, w, /[ \t]+/)
        for (i = 1; i < n; i++)
          if (w[i] ~ /^(change|update|remove|delete|replace|swap|move|rename|upgrade|convert|generate|bump|hookup|getrid|cleanup|sortout)$/ \
              && (i == 1 || w[i - 1] ~ /^(\||please|pls|plz|to|you|lets|let\047s|then|just|now|also)$/) \
              && w[i + 1] !~ /^(\||is|are|was|were|has|have|had|will|did|does|went|looks?|seems?|works?|worked|failed|fails|broke|done|of|on|in|and|or|me|us|nothing|forward|ahead|past|yourself)$/) exit 10 }' >/dev/null
    [ $? = 10 ]
  }
  [ -n "$work$pivot" ] || { asks_change && work=1; }
  [ -n "$work$pivot" ] || exit 0

  # Raw session_id, not route.sh's context key: UserPromptSubmit never fires in a subagent, so no second context shares this marker.
  sid=$(printf '%s' "$input" | jq -r '.session_id // "nosession"' 2>/dev/null)
  key=$(printf '%s' "$sid" | cksum | cut -d' ' -f1)
  seen="${TMPDIR:-/tmp}/cc-route-catalog-$key"
  line='[ccm-guard] If the user named a tool and a listed command fits the ask better, ask once which to use, saying what each gains and costs. If none was named and one clearly fits, name it in one line after any open questions; otherwise say nothing about commands. In a hands-off run the user typed in this request (`goal`, `goal-lean`, `ultra-goal`, `--hands-off`), keep the tool they named and log the better fit; `Goal: true` in a card index alone does not make it one.'
  # The first work-shaped prompt keeps the general line; the look marker is its own, so a later look judgement still speaks after it.
  if [ -z "$work" ] || [ -e "$seen" ]; then
    seen="${TMPDIR:-/tmp}/cc-route-pivot-$key"
    [ -n "$pivot" ] && [ ! -e "$seen" ] || exit 0
    line='[ccm-guard] The user is judging the look or asking for visual craft. If they named a tool and a listed design or craft command fits better, ask once which to use, saying what each gains and costs. If none was named and one clearly fits, name it once, in one line, after any open questions; otherwise say nothing about commands. In a hands-off run the user typed in this request (`goal`, `goal-lean`, `ultra-goal`, `--hands-off`), keep the tool they named and log the better fit; `Goal: true` in a card index alone does not make it one.'
  fi
  # A /loop or ScheduleWakeup re-fire is answered like the slash command that set it; the payload does not mark it, so cc_prompt_scheduled reads the transcript, only once the check would otherwise speak.
  cc_prompt_scheduled "$prompt" "$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)" && exit 0
  # mkdir failed: anything at the path (fired, or a squatting file) suppresses; a vacant path means TMPDIR is unwritable, so deliver.
  if ! mkdir "$seen" 2>/dev/null; then
    [ -e "$seen" ] && exit 0
  fi
  find "${TMPDIR:-/tmp}" -maxdepth 1 \( -name 'cc-route-catalog-*' -o -name 'cc-route-pivot-*' \) -type d -mmin +"$MARKER_TTL_MIN" -exec rmdir {} + 2>/dev/null

  printf '%s\n' "$line"
} 2>/dev/null
exit 0
