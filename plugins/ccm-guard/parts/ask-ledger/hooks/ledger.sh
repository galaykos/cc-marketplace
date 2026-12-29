#!/bin/bash
# ledger.sh — UserPromptSubmit: on a work-shaped prompt, ledgers the names it introduces (quoted 1-3 word terms, mid-clause proper nouns with A+B+C split and adjacent ones joined, three words at most, digit-letter tokens, a rename's hyphenated target) that the repo's tracked tree lacks, deduped, 12 at most, for gate.sh; a name it names again is owed again, its earlier block forgotten; on the session's first work-shaped prompt also owes gate.sh a `Reading:` line from the first reply, naming what is open, and a question to the user; says what the gate will ask. A request that typed a hands-off mode (the mark `free`) owes no question and no approvals; one with words like "just do it" or "you decide" owes no question. Off: CC_ASK_LEDGER=off (unset: /config option cc_ask_ledger); the Reading line alone: CC_ASK_LEDGER_READING=off (cc_ask_ledger_reading). Fails open.
# Skips all-caps file names (CLAUDE.md), capital-digit labels (M0), hex fragments (77eb), names after `or`, `look like`, `similar to` or `inspired by`, a filler word after a digit token (3D etc), Markdown headings (## Overview), the first word of a quoted (>) line. Misses: lowercase features, names in code spans or pastes, a name the ask adds to one the repo has, S3-style names; ledgers passing mentions; no repo filter outside git, for untracked-only names, or past 24 greps; a later task in the same session owes no Reading line; "you decide the colour" drops the owed question though other choices stay open.
# Why, limits, history: rationale/derivations/plugin-ask-ledger.md § plugins/ask-ledger/hooks/ledger.sh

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

# hands_off_typed and waived are the same functions as in ccm-work's clarify-gate.sh; scripts/ccm-edits/tests/95-ask-first.sh compares the two.
# hands_off_typed <text>: status 0 when <text> asks for a hands-off run: a slash command that carries --hands-off or --run-to-end as its first argument or among its closing flags, a prompt that opens or ends with the flag,
#   goal as the first argument of the ccm-work commands that take it, or ultra-goal opening the prompt as an order. A flag the text talks about ("add a --hands-off flag", "the docs on --run-to-end") does not count.
hands_off_typed() {
  local t first f='--(hands-off|run-to-end)'
  case "$1" in /*$'\n'*) hands_off_typed "${1%%$'\n'*}" && return 0 ;; esac
  t=$(printf '%s' "$1" | tr '\n' ' ' | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')
  printf '%s' "$t" | grep -qiE "^/[^ ]+ +(--[a-z-]+([ =][^ -][^ ]*)? +)*$f( |\$)|^$f( |\$)|^/ccm-work:(task|taskmaster|brainstorm|coverage|redteam) +(ultra-?goal|goal(-lean)?)( |\$)" && return 0
  printf '%s' "$t" | grep -qiE "[^ ] +$f[.!]?( +--[a-z-]+([ =][^ -][^ ]*)?)*\$" \
    && { printf '%s' "$t" | grep -qiE "^/|(^|[^a-z])(go|carry) on +$f" || ! printf '%s' "$t" | grep -qiE "(^|[^a-z])(the|an?|of|on|for|about|to|with|without|called|named|support|add|adds|document|remove|drop|fix|test|and|or|is|via|using|like|our|its|this|that|no|not) +$f"; } && return 0
  first=$(printf '%s' "$t" | sed -E 's/([.!?]).*/\1/')
  case "$first" in *'?') return 1 ;; esac
  printf '%s' "$first" | grep -qiE '^((please|run|do|use|start|with|in) +)*ultra-?goal([ :,.!]|$)' \
    && ! printf '%s' "$first" | grep -qiE 'ultra-?goal +(is|was|does|did|has|should|must|can|active|mode|section|skill|hook|flag|token|directive|vs|or)([^a-z]|$)'
}

# waived <text>: status 0 when a clause that is no question says there is nothing to ask or hands every choice over. "You decide the colour" hands over one choice, and "the page shows no questions" is about the page: neither counts.
waived() {
  printf '%s' "$1" | tr '\n' '.' | tr 'A-Z' 'a-z' | sed "s/’/'/g; s/\`[^\`]*\`//g; s/\"[^\"]*\"//g" | awk '
    { s = $0
      while (length(s)) {
        i = match(s, /[.!?;:,]/); c = i ? substr(s, 1, i - 1) : s; e = i ? substr(s, i, 1) : ""; s = i ? substr(s, i + 1) : ""
        if (e == "?") continue
        gsub(/[ \t]+/, " ", c); c = " " c " "
        if (c ~ /^ +(and |but |so |then |please |with )*no (more |further )?questions( asked| needed| please| this time)? +$/) exit 10
        if (match(c, / ((there is |there.s )?nothing to ask|(do not|don.t) ask( me)?( anything| any questions| questions| again| first)?|just do it|you (decide|choose|pick)( everything| it all)?|(it.s )?(your call|your choice|up to you)|(use|do) your (own )?(picks?|judge?ment)) (and |then |so |now |please |thanks |$)/)) {
          b = substr(c, 1, RSTART)
          if (b !~ / (never|not|no|nor|nothing|stop|without|if|when|unless|let|lets|letting|have|having|that|where|don.t|didn.t|doesn.t|won.t|can.t|shouldn.t) ([a-z. ]* )?$/) exit 10
        }
      } }' >/dev/null
  [ $? = 10 ]
}

{
  command -v jq >/dev/null 2>&1 || exit 0
  [ "$(cc_option CC_ASK_LEDGER on)" = "off" ] && exit 0
  input=$(cat)
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
  [ -n "$prompt" ] || exit 0
  # Anchored at the start: an ask that merely quotes a frame marker mid-sentence is still an ask.
  cc_prompt_frame "$prompt" && exit 0
  ctx=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null)
  [ -n "$ctx" ] || exit 0
  dir="${TMPDIR:-/tmp}/cc-ask-ledger-$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)"
  typed=$(printf '%s' "$prompt" | cc_prompt_unpaste | awk '/^```/{f=!f; next} !f')
  free=""; hands_off_typed "$typed" && free=1
  # The mark holds for the request that typed the mode: the next slash command or work prompt without it ends it.
  mark_free() { if [ -n "$free" ]; then mkdir -p "$dir" && : > "$dir/free"; else rm -f "$dir/free"; fi; }
  case "$prompt" in /*) mark_free; exit 0 ;; esac
  [ -z "$free" ] || mark_free

  # A tag's attributes (<hc from="t2p">) are markup, not the ask: their quoted values would ledger as names.
  scrub=$(printf '%s' "$prompt" | cc_prompt_unpaste \
    | awk '/^```/{f=!f; next} !f' | sed 's/`[^`]*`//g' | sed -E "s/<([A-Za-z][A-Za-z0-9_-]*)([[:space:]]+[A-Za-z_:][-A-Za-z0-9_:.]*=(\"[^\"]*\"|'[^']*'|[^[:space:]>]*))+[[:space:]]*\/?>/<\1>/g")
  # A mid-clause capitalised compound is a name, not a verb: "Turn on Auto-fix" asks for no fix.
  head=$(printf '%s' "$scrub" | tr '\n' ' ' | cut -c1-600 | sed -E 's/([[:alnum:],;)] +)[A-Z][[:alnum:]]*(-[[:alnum:]]+)+/\1X/g' | tr 'A-Z' 'a-z')
  verbs='\b(build|create|add|implement|develop|rewrite|refactor|fix|update|change|write|make|ship|redo|replace|rename)\b'
  clauses=$(printf '%s' "$head" | awk '{gsub(/\?/," __Q__\n"); gsub(/\. /,"\n"); print}')
  printf '%s\n' "$clauses" | grep -iE "$verbs" \
    | grep -qvE '(__Q__|^[[:space:]]*(can|could|should|would|shall|is|are|was|were|do|does|did|am|will|what|why|how|when|where|which|who|whether)[^a-z])' \
    || exit 0

  # A /loop or ScheduleWakeup re-fire returns as plain text the payload does not mark; only the transcript shows it.
  cc_prompt_scheduled "$prompt" "$ctx" && exit 0
  find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'cc-ask-ledger-*' -type d -mmin +1440 -exec rm -rf {} + 2>/dev/null
  mkdir -p "$dir" 2>/dev/null || exit 0
  mark_free

  # The transcript's line count marks where the first reply starts, so gate.sh can find a Reading line written before the turn's last message.
  # "quiet" after it: the user typed a hands-off mode, or words that hand choices over or wave questions off, so gate.sh asks for no question.
  rmsg=""
  if [ "$(cc_option CC_ASK_LEDGER_READING on)" != "off" ] && [ ! -e "$dir/reading" ]; then
    tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
    n=0; [ -f "$tp" ] && n=$(wc -l < "$tp" | tr -cd '0-9')
    quiet=""; { [ -n "$free" ] || waived "$typed"; } && quiet=quiet
    rmsg="ccm-guard: open your first reply with \`Reading: <the ask in one sentence>. Open: <each choice the user has not made, or nothing>\`, before any question or work."
    if [ -n "$free" ]; then rmsg="$rmsg This hands-off run settles the open choices itself: log each as a decision."
    else rmsg="$rmsg Then ask about each open choice they did not hand to you with AskUserQuestion: 2-4 options, what each gains and costs, one marked (Recommended) with why. Nothing open: ask them to confirm the reading, unless they said no questions. Change nothing before their answer; with no dialog, write the questions in the reply and stop."; fi
    printf 'owed %s %s\n' "${n:-0}" "$quiet" > "$dir/reading" || rmsg=""
  fi
  finish() { # $1: the names line, if any
    local m="$rmsg${rmsg:+${1:+ }}${1:-}"
    [ -z "$m" ] || jq -cn --arg m "$m" '{hookSpecificOutput:{hookEventName:"UserPromptSubmit",additionalContext:$m}}' 2>/dev/null
    exit 0
  }

  # A quoted span over three words is a phrase; an in-word apostrophe is masked so it opens no quote (rock'n'roll's second still does).
  ap=$(printf '\001')
  # What follows an `or` up to the next clause mark is an offered alternative; an all-caps word with an extension (CLAUDE.md) is a file the ask points at.
  # A following `and`/`then`/`but` clause is new work, not part of the offer: \002 marks where the cut must stop.
  cm=$(printf '\002')
  bare=$(printf '%s\n' "$scrub" | sed -E "s/([[:space:]])([Aa][Nn][Dd]|[Tt][Hh][Ee][Nn]|[Bb][Uu][Tt])([[:space:]])/\\1$cm\\2\\3/g; s/(^|[^A-Za-z])[Oo][Rr]([[:space:]][^,;:.!?$cm]*)?([^A-Za-z]|\$)/\\1\\3/g; s/([[:space:]])([Ww][Ii][Tt][Hh]|[Uu][Ss][Ii][Nn][Gg])([[:space:]])/\\1$cm\\2\\3/g; s/(^|[^A-Za-z])(((looks?|feels?|works?|acts?|behaves?|just|something|anything|styled|apps?|sites?|websites?|pages?|tools?|vibe) +)like|like +(on|in|how)|similar +to|inspired +by|in +the +style +of)[[:space:]][^,;:.!?$cm]*/\\1/g; s/$cm//g; s/(^|[^A-Za-z0-9_])[A-Z][A-Z0-9_]*\\.[a-z][a-z0-9]*/\\1/g")
  found=$(
    printf '%s\n' "$scrub" | sed "s/\([A-Za-z]\)'\([A-Za-z]\)/\1$ap\2/g" \
      | grep -oE '"[^"]{2,40}"|'"'"'[^'"'"']{2,40}'"'" | sed 's/^["'"'"']//; s/["'"'"']$//' | tr "$ap" "'" | awk 'NF <= 3'
    # Digits then two-plus lowercase hex letters (77eb, 8aca) are a fragment of an id or hash; a filler word is not the token's word.
    printf '%s\n' "$bare" | grep -oE '\b[0-9]+[A-Za-z]{1,4}\b( [A-Za-z]{3,})?' \
      | awk '$1 ~ /^[0-9]+[a-f][a-f]+$/ && length($1) >= 4 { next }
          NF == 2 && tolower($2) ~ /^(etc|and|nor|but|yet|the|for|with|from|into|onto|via|per|plus|than|then|that|this|its|our|your|any|all|are|was|not)$/ { $0 = $1 }
          { print }'
    printf '%s\n' "$bare" | grep -oiE '\brenam(e|es|ed|ing)\b[^.;:!?]{0,60}\bto +[A-Za-z0-9]+([-_][A-Za-z0-9]+)+' \
      | sed -E 's/.*[[:space:]][Tt][Oo][[:space:]]+//'
    # A capital and digits only (M0, P1) is a plan label; A+B+C is three names.
    printf '%s\n' "$bare" | awk '
      function flush() { if (name != "") print name; name = ""; words = 0 }
      # A Markdown heading is a section title (## Overview); a quote marker (>) is not the clause opener, the quoted word after it is.
      /^[[:space:]]*#+[[:space:]]/ { next }
      { line=$0; gsub(/[.?!:;]+/, "\n", line); n=split(line, parts, "\n")
        for (i=1;i<=n;i++){ m=split(parts[i], w, /[[:space:]]+/); first=1
          for (j=1;j<=m;j++){ t=w[j]; if (t=="") continue
            if (first){ if (t ~ /^>+$/) continue; first=0; continue }
            # A word opening a parenthetical phrase starts a clause: "(Standing yes: …)"; "(Laravel)" alone is still a name.
            if (t ~ /^\([A-Z]/ && t !~ /\)[,]?$/ && w[j+1] ~ /^[a-z]/) { flush(); continue }
            if (t ~ /^\(?[A-Z][A-Za-z0-9+#.-]{1,}[,)]?$/ && t !~ /^(And|Or|The|For|Of|With|To|In|On)$/){ last=(t ~ /[,)]$/); if (t ~ /^\(/) flush(); gsub(/[(),]/,"",t)
              if (t ~ /^[A-Z][0-9]+$/) { flush(); continue }
              if (t ~ /\+[A-Za-z]/){ flush(); k=split(t, pp, "+"); for (q=1;q<=k;q++) if (pp[q] ~ /^[A-Z][A-Za-z0-9#.-]+$/) print pp[q]; continue }
              name=name (name=="" ? "" : " ") t; if (last || ++words == 3) flush(); continue }
            flush() }
          flush() } }'
  )
  stop='(I|Claude|OK|Also|Then|Now|Please|Note|The|A|An|And|But|Or|If|It|We|You|They|He|She|This|That|These|Those|My|Our|Your|Its|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday|January|February|March|April|May|June|July|August|September|October|November|December|README|TODO|Milestone|(PR|CI|MVP|API|UI|UX|MCP)s?)'; stop="^$stop( $stop)*\$"
  # A capital I glued to a listed word is the pronoun missing a space; Inertia and an unlisted `Iforked` still ledger.
  glued='^I(i[a-z]+|m|d|ve|ll|am|was|have|had|did|got|saw|see|know|think|guess|mean|want|wanted|need|needed|tried|added|fixed|made|used|changed|updated|created|wrote|just|also|already|like|hope|can|will|would|could|should)$'
  printf '%s\n' "$found" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | grep -vE '^$' | grep -vE "$stop" | grep -vE "$glued" \
    | awk '{ k=tolower($0); if (!(k in s)) { s[k]=1; print } }' \
    | awk '{ a[NR]=$0 } END { for (i=1;i<=NR;i++){ keep=1; for (j=1;j<=NR;j++) if (i!=j && length(a[j])>length(a[i]) && index(tolower(a[j]), tolower(a[i]))) keep=0; if (keep) print a[i] } }' > "$dir/new" 2>/dev/null
  [ -s "$dir/new" ] || finish

  # Drop what the repo has. 24 greps at most (twice the 12-name cap), inside a 5-second hook; later candidates pass unfiltered.
  root=""
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] && [ -d "$cwd" ] && root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)
  if [ -n "$root" ]; then
    kept=""; scanned=0
    in_repo() {
      [ "$scanned" -lt 48 ] || return 1
      scanned=$((scanned + 1))
      # -i: the repo spells a name as a slug, column or class (`laravel/framework`, `payments`). Status >1 is an error and only that falls to rg.
      git -C "$root" grep -qliF -- "$1" >/dev/null 2>&1
      case $? in
        0) return 0 ;;
        1) return 1 ;;
        *) command -v rg >/dev/null 2>&1 && rg -qiF --max-count 1 -- "$1" "$root" >/dev/null 2>&1 ;;
      esac
    }
    joined='^[A-Z][^ ]*( [A-Z][^ ]*)+$'
    while IFS= read -r cand; do
      [ -n "$cand" ] || continue
      in_repo "$cand" && continue
      # An unquoted joined name (Laravel Config) is not new either when the repo has each of its words.
      if [[ $cand =~ $joined ]]; then
        case "$scrub" in
          *[\"\']"$cand"[\"\']*) ;;
          *) known=1; for word in $cand; do in_repo "$word" || { known=""; break; }; done
             [ -z "$known" ] || continue ;;
        esac
      fi
      kept="${kept}${cand}
"
    done < "$dir/new"
    printf '%s' "$kept" > "$dir/new" 2>/dev/null
    [ -s "$dir/new" ] || finish
  fi

  # A name this prompt names again is owed again: the block gate.sh already spent on it no longer counts.
  if [ -s "$dir/asked" ]; then
    awk -v nf="$dir/new" 'FILENAME==nf { re[tolower($0)]=1; next } !(tolower($0) in re)' "$dir/new" "$dir/asked" > "$dir/asked.$$" \
      && mv -f "$dir/asked.$$" "$dir/asked" || rm -f "$dir/asked.$$"
  fi
  touch "$dir/entries"
  added=$(awk -v ef="$dir/entries" 'FILENAME==ef { seen[tolower($0)]=1; n++; next } !(tolower($0) in seen) && n+c<12 { c++; print }' "$dir/entries" "$dir/new")
  [ -n "$added" ] || finish
  printf '%s\n' "$added" >> "$dir/entries"
  total=$(awk 'NF' "$dir/entries" | head -12 | paste -sd ',' - | sed 's/,/, /g')

  yes=" (you approved)"; rule="Swapping or dropping one is the user's choice: ask before you do it, write (you approved) only after their yes, and until then it is pending."
  [ -z "$free" ] || { yes=""; rule="This hands-off run may swap or drop one itself: log each as a decision."; }
  finish "ccm-guard: the request names $total. Your final reply gives each one line — \`<name>: as named\` | \`<name>: substituted → what, why$yes\` | \`<name>: omitted → why$yes\` | \`<name>: pending → what remains\`. $rule"
} 2>/dev/null
exit 0
