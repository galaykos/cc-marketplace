#!/bin/bash
# intake.sh — UserPromptSubmit: a prompt head asking to build or redesign a product surface (cc_build_ask: a site, landing page, app or design system; a page, screen or dashboard only when redesigned or rebuilt, the home or marketing one, a whole one, or in a fresh folder or from scratch) gets the taste-and-intent intake set, once per session. PreToolUse AskUserQuestion: the first batch after such a prompt (read from the transcript) whose every question is a technical pick and none asks about intent is denied once, naming what is missing; its re-ask, if still all technical, passes with a note, or with none when re-asked as is (the deny's way out for a compile, a fix or a feature). Off: CC_INTAKE=off (/config cc_intake) or CC_REMIND=off. Fails open.
# Misses: a surface ask cc_build_ask misses (its block names them: past 400 bytes, in the passive, after improve or write, question-led); questions whose words are paraphrased past the keyword classes (question, header and option labels; descriptions unread). Standing: gate for the one send-back; recorded for the prompt line and the note.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/hooks/intake.sh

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

# Shared block templates/blocks/build-ask.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/build-ask.md
# cc_build_ask <text>: status 0 when <text>, one prompt, asks to build or redesign a product surface. Its cc_build_ask_head is read lowercased,
#   a sentence opening with a question word (how, what, is, do, should…) skipped. An ask: a making verb (build create design redesign re-design
#   rebuild revamp restyle reskin overhaul develop craft plan; want or need before a, an or new; make generate scaffold implement before those,
#   me, us or landing) reaches a surface noun within four words, no clause break or preposition between, the noun no modifier (app config). A comma
#   after a listed or hyphenated adjective or "a new" (a clean, modern site) passes and adds two words, unless a surface noun follows it. A page,
#   screen, dashboard or ui counts only after a rework verb, home, marketing, whole or entire, or a fresh-folder signal. With no fresh-folder
#   signal a design for or of something counts only when that is a surface, and "build the app" or "rebuild the site", platform words between or
#   not (the iOS app), is a compile. A verb near a negation (don't redesign it), or one that is also a noun after an article, an owner or a surface
#   noun (the new design breaks the app), is read as no ask.
#   Or noun first: a site, landing, homepage, app, storefront or portfolio, then within ten words of that sentence build, create, design,
#   redesign, restyle or craft it, one, this or that, no engineering noun (bug, migration, config…) between; a page, screen, dashboard or ui with
#   redesign or restyle; "build it" after app, site or website with no fresh-folder signal is a compile. A prompt whose first verb is fix, debug
#   or repair is no ask without a fresh or rework signal.
#   Or no verb at all: a first sentence of 12 words or fewer that is a site, landing page, app, storefront or portfolio, plain adjectives
#   before it, then "for a|an|my|our" or "with my|our", and no bug, engineering or state word (is, returns, broken) after that.
# cc_build_ask_head: filter; each \003-ended record of stdin (all of it when there is none) as one line: <ide_…> and <system-reminder> spans,
#   fenced code and backtick spans cut, blank runs one space, the first 400 bytes; a record still opening with < (a harness frame) prints nothing.
# cc_build_ask_lines: filter; status 0 when a line of stdin is an ask by cc_build_ask's test, or is \004 (a caller's marker).
# cc_build_ask_seen <transcript> [<command>]: status 0 when a typed prompt in <transcript> (type user, not isMeta or a compaction summary, no
#   tool_result) is an ask, or ran slash command <command>. Needs jq.
# Misses: an ask in the passive, after improve, write or another verb not listed, past 400 bytes or 5+ words from its noun; a question-led ask
#   ("should we build a site?"); a product no surface word names (a job board, a design for my bakery); "a website for my bakery, build it" with
#   no fresh-folder signal; a verbless ask with neither of those owners ("landing page for coffee lovers"); a fix-led prompt that also asks for a new surface; "and" before the noun (a Node.js and React app).
cc_build_ask() {
  printf '%s' "${1:-}" | cc_build_ask_head | cc_build_ask_lines
}
cc_build_ask_head() {
  LC_ALL=C awk 'BEGIN { RS = "\003" } {
    s = $0
    while (match(s, /<(ide_[a-z_]+|system-reminder)>/)) {
      t = substr(s, RSTART + 1, RLENGTH - 2); r = substr(s, RSTART + RLENGTH); e = index(r, "</" t ">")
      s = substr(s, 1, RSTART - 1) " " (e ? substr(r, e + length(t) + 3) : "")
    }
    n = split(s, l, "\n"); s = ""; f = 0
    for (i = 1; i <= n; i++) { if (l[i] ~ /^[ \t]*```/) { f = !f; continue }; if (!f) s = s " " l[i] }
    gsub(/`[^`]*`/, " ", s); gsub(/[ \t\r]+/, " ", s); sub(/^ /, "", s)
    if (s != "" && substr(s, 1, 1) != "<") print substr(s, 1, 400) }'
}
cc_build_ask_lines() {
  LC_ALL=C awk '
    function engineering(t) {
      if (t in stop) return 1
      if (t ~ /(ss|sh)es$/) sub(/es$/, "", t); else if (!sub(/ies$/, "y", t)) sub(/s$/, "", t)
      return (t in stop)
    }
    function gated(verb1, next1) {
      if (verb1 ~ /^(want|need)s?$/) return (next1 !~ /^(a|an|new)$/)
      return (verb1 ~ /^(make|generate|scaffold|implement)$/ && next1 !~ /^(a|an|new|me|us|landing)$/)
    }
    function listed(j) { return w[j] == "," && ((w[j - 1] in adj) || w[j - 1] ~ /.-./ || (w[j - 1] == "new" && w[j - 2] ~ /^an?$/)) && !(w[j + 1] in noun) }
    function negated(i,  g, far) {
      far = (w[i - 1] == "to") ? 4 : (w[i - 1] ~ /^n?or$/) ? 6 : 2
      for (g = i - 1; g > 0 && g >= i - far && w[g] !~ /^([|,]|how|wait|only|hesitate|forget|so|but|then)$/; g--)
        if (w[g] ~ /^(not|never|without|avoid|cannot|(do|ca|wo|did|does|should|would)nt)$|n(\047|’)t$/ || (w[g] == "no" && w[g + 1] == "need")) return 1
      return 0
    }
    function as_noun(i,  p) {
      p = w[i - 1]
      if (!(w[i] in dual) || p == "," || p == "|") return 0
      if ((p in mark) || (p ~ /(\047|’)s$/ && p !~ /^let/)) return 1
      if (!(p in noun) && (!(w[i - 2] in mark) || w[i - 2] ~ /^th(is|at)$/)) return 0
      return !((w[i + 1] in opens) || (w[i + 1] in noun) || (w[i + 1] in part))
    }
    function visual(j,  g) {
      if (fresh || w[j] != "design" || w[j + 1] !~ /^(for|of)$/) return 1
      for (g = j + 2; g <= n && g <= j + 7; g++) {
        if (listed(g)) continue
        if ((w[g] in brk) || engineering(w[g])) return 0
        if ((w[g] in noun) || (w[g] in part)) return !engineering(w[g + 1])
      }
      return 0
    }
    # "landing page for a gym", "a portfolio site with my photos": the first sentence names a surface and its owner, and holds no verb.
    function noun_ask(  k, i, j, m, u) {
      for (k = 1; k <= ns && sen[k] !~ /[a-z]/; k++) ;
      if (k > ns || !asked[k]) return 0
      x = sen[k]; sub(/^[^a-z]+/, "", x); sub(/[^a-z0-9]+$/, "", x)
      m = split(x, u, /[^a-z0-9\047-]+/)
      if (m > 12) return 0
      for (i = 1; i <= 5 && !(u[i] in lead); i++) if (!(u[i] in plain) && !(u[i] in adj)) return 0
      if (!(u[i] in lead)) return 0
      while ((u[i + 1] in lead) || u[i + 1] == "page") i++
      if (!((u[i + 1] == "for" && u[i + 2] ~ /^(an?|my|our)$/) || (u[i + 1] == "with" && u[i + 2] ~ /^(my|our)$/)) || i + 3 > m) return 0
      for (j = i + 3; j <= m; j++) if ((u[j] in state) || u[j] ~ /^[45][0-9][0-9]s?$/) return 0
      return 1
    }
    BEGIN {
      n = split("a an another new marketing personal business company corporate one-page single-page multi-page online product promo event static", a, " "); for (i = 1; i <= n; i++) plain[a[i]] = 1
      n = split("is are was were be been isn isn\047t aren\047t has have had does do did don\047t doesn\047t didn\047t will won\047t can can\047t cannot could should would keeps keep shows show returns return throws throw looks look loads works work worked fails fail failed failing breaks break broke broken down slow slower stopped stops stuck takes needs says gives gets got went goes crashes crashed overflows flickers jumps missing wrong live done finished ready shipped launched deployed merged bug bugs crash error errors issue issues typo typos test tests testing config migration migrations deploy deployment debugging staging server endpoint api route schema queue worker webhook pipeline container leak hotfix ticket branch commit log logs refactor regression redirects redirected freezes hangs hanging times loops scrolls stutters overlaps uses rename remove replace swap move delete change update upgrade translate merge review explain analysis fix", a, " "); for (i = 1; i <= n; i++) state[a[i]] = 1
      n = split("build create design redesign re-design rebuild revamp restyle reskin overhaul develop craft plan make generate scaffold implement want wants need needs", a, " "); for (i = 1; i <= n; i++) verb[a[i]] = 1
      n = split("website websites site sites homepage homepages landing app apps webapp application ux frontend front-end storefront portfolio logo logos branding design crm saas landing-page web-app", a, " "); for (i = 1; i <= n; i++) noun[a[i]] = 1
      n = split("page pages screen screens dashboard dashboards ui", a, " "); for (i = 1; i <= n; i++) part[a[i]] = 1
      n = split("redesign re-design rebuild revamp restyle reskin overhaul", a, " "); for (i = 1; i <= n; i++) rework[a[i]] = 1
      n = split("home marketing whole entire", a, " "); for (i = 1; i <= n; i++) whole[a[i]] = 1
      n = split(", | for of to in on with from into by at via about that which who when where if because so then but or and than as", a, " "); for (i = 1; i <= n; i++) brk[a[i]] = 1
      n = split("bug crash error issue test spec config configuration server endpoint api route build log schema model migration service class object doc document review pattern decision note file performance architecture token store state deploy deployment pipeline container bundle package repo repository folder directory layer module middleware permission setting filter header footer nav navbar menu sidebar modal form button widget component section card table chart panel tab field feature queue cache worker job webhook hook script scraper crawler backend gateway backup report icon query integration contact load zone uptime password id rollout map", a, " "); for (i = 1; i <= n; i++) stop[a[i]] = 1
      n = split("app apps webapp web-app frontend front-end application site sites website websites", a, " "); for (i = 1; i <= n; i++) compiled[a[i]] = 1
      n = split("website websites site sites landing landing-page landing-pages homepage homepages webapp web-app app apps application storefront portfolio", a, " "); for (i = 1; i <= n; i++) lead[a[i]] = 1
      n = split("build create design redesign re-design restyle craft", a, " "); for (i = 1; i <= n; i++) doit[a[i]] = 1
      n = split("it one this that", a, " "); for (i = 1; i <= n; i++) obj[a[i]] = 1
      n = split("fix debug repair", a, " "); for (i = 1; i <= n; i++) mend[a[i]] = 1
      n = split("build rebuild design redesign re-design revamp overhaul craft plan restyle reskin", a, " "); for (i = 1; i <= n; i++) dual[a[i]] = 1
      n = split("the a an this that our my your its their his her new last latest previous recent current old", a, " "); for (i = 1; i <= n; i++) mark[a[i]] = 1
      n = split("the a an our my your their me us new it one this", a, " "); for (i = 1; i <= n; i++) opens[a[i]] = 1
      n = split("ios android macos mac windows linux web mobile desktop native electron tauri expo react react-native next.js nextjs vue nuxt svelte angular vite astro laravel flutter docker production prod staging release debug dev", a, " "); for (i = 1; i <= n; i++) plat[a[i]] = 1
      n = split("clean modern simple sleek slick minimal minimalist minimalistic bold fast quick responsive beautiful pretty playful fun cool nice elegant polished professional friendly dark light bright colorful colourful warm cozy calm stylish fancy premium luxurious unique creative interactive animated accessible lightweight static small tiny little big full complete basic", a, " "); for (i = 1; i <= n; i++) adj[a[i]] = 1
    }
    $0 == "\004" { found = 1; exit }
    {
      line = tolower($0)
      fresh = (line ~ /from scratch|greenfield|(fresh|new|empty) (folder|repo|repository|project|directory)/)
      x = line; gsub(/[!?;]+|[.]+[")\047]*( |$)/, "\n", x)
      ns = split(x, sen, "\n"); fv = ""
      for (k = 1; k <= ns; k++) {
        asked[k] = (sen[k] !~ /^[^a-z]*(how|what|why|where|when|which|who|whether|is|are|does|do|did|should|shall)([^a-z]|$)/)
        m = split(sen[k], v, /[^a-z-]+/)
        for (i = 1; i <= m && asked[k] && fv == ""; i++) if (!(v[i - 1] in mark) && ((v[i] in mend) || ((v[i] in verb) && !gated(v[i], v[i + 1])))) fv = v[i]
      }
      if ((fv in mend) && !fresh && line !~ /(^|[^a-z-])(redesign|re-design|rebuild|revamp|restyle|reskin|overhaul)/) next
      if (noun_ask()) { found = 1; exit }
      for (k = 1; k <= ns; k++) {
        if (!asked[k]) continue
        x = sen[k]; gsub(/[:()<>{}"]+|\[|\]/, " | ", x); gsub(/,+/, " , ", x)
        n = split(x, w, /[ \t]+/)
        for (i = 1; i <= n; i++) {
          if (((w[i] in lead) || (w[i] in part)) && !engineering(w[i + 1]))
            for (j = i + 1; j < n && j <= i + 10; j++) {
              if ((w[j] in doit) && (w[j + 1] in obj) && ((w[i] in lead) || (w[j] in rework)) && (fresh || w[j] != "build" || w[j + 1] == "one" || !(w[i] in compiled)) && !negated(j) && !as_noun(j)) { found = 1; exit }
              if (engineering(w[j])) break
            }
          if (!(w[i] in verb) || gated(w[i], w[i + 1]) || negated(i) || as_noun(i)) continue
          q = fresh || (w[i] in rework); lim = i + 4; after = 0
          compile = (!fresh && w[i] ~ /^(re)?build$/ && w[i + 1] == "the")
          for (j = i + 1; j <= n && j <= lim; j++) {
            t = w[j]
            if (listed(j)) { lim += 2; after = 1; continue }
            if ((t in brk) || (after && t ~ /^(the|an?|my|our|your|its|this|that)$/)) break
            if (t in whole) q = 1
            if (!((t in noun) || ((t in part) && q))) { if (j > i + 1 && !(t in plat)) compile = 0; continue }
            if ((j < n && engineering(w[j + 1])) || !visual(j)) continue
            if (compile && (t in compiled)) { compile = 0; continue }
            found = 1; exit
          }
        }
      }
    }
    END { exit !found }'
}
cc_build_ask_seen() {
  [ -f "${1:-}" ] && [ -r "$1" ] || return 1
  LC_ALL=C grep -E '"type": ?"user"' "$1" 2>/dev/null | LC_ALL=C grep -vE '"type": ?"tool_result"' \
    | jq -jR --arg c "${2:-}" 'fromjson? | select(.type == "user" and (.isMeta | not) and (.isCompactSummary | not)) | .message.content
        | if type == "string" then . elif type == "array" then ([.[]? | select(type == "object" and .type == "text") | .text] | join("\n")) else empty end
        | if $c != "" and contains("<command-name>" + $c + "</command-name>") then "\u0004" else . end | . + "\u0003"' 2>/dev/null \
    | cc_build_ask_head | cc_build_ask_lines
}

# Every verb cc_build_ask knows: intake_armed drops a prompt that holds none of them and names no surface.
intake_verbs='\b(build|create|design|redesign|re-design|rebuild|revamp|restyle|reskin|overhaul|develop|craft|plan|make|generate|scaffold|implement|wants?|needs?)\b'

# intake_head <prompt>: cc_build_ask_head of the prompt outside a paste (400 bytes, no IDE context, fence or backtick span); status 1 for a slash command,
# a harness frame, or a coordinator relay with nothing after it (relays arrive clarified: only what follows the last one is judged).
intake_head() {
  local p="${1:-}"
  case "$p" in '' | '/'* | '<command-'* | '<bash-'* | '<local-command'*) return 1 ;; esac
  cc_prompt_frame "$p" && return 1
  case "$p" in '<hc from='*)
    p=$(printf '%s' "$p" | cc_prompt_unrelay)
    [ -n "$p" ] || return 1
    cc_prompt_frame "$p" && return 1 ;;
  esac
  printf '%s' "$p" | cc_prompt_unbutton | cc_prompt_unpaste | cc_build_ask_head
}

# intake_class: reads a PreToolUse payload; prints intent when a question names audience, look, references, art, voice or done;
# technical when every question names a technical or launch-mechanics pick (waitlist, sign-up); else mixed, or none for no questions.
intake_class() {
  jq -r '
    def tech: "\\b(framework|stack|host|hosting|hosted|deploy|deployment|server|serverless|ssr|ssg|static|cdn|cloudflare|workers?|vercel|netlify|aws|database|db|d1|postgres|mysql|sqlite|storage|store|stored|persist|cache|repo|repository|monorepo|workspace|packages?|languages?|i18n|locales?|translations?|e-?mail|mail|smtp|legal|privacy|terms|gdpr|cookies?|consent|ci|pipeline|github|bundler|typescript|javascript|react|astro|next\\.?js|nuxt|vue|svelte|tailwind|cms|analytics|tracking|seo|sitemap|robots|domain|dns|auth|login|sign-?up|register|registration|waitlist|early access|forms?|endpoints?|api|backend|tests?|testing|lint|node|pnpm|npm|docker)\\b";
    def intent: "\\b(audience|visitors?|customers?|buyers?|personas?|target (market|users?|customers?|audience)|who (is|are) (it|this|the site|the product) for|look|looks|feel|mood|style|aesthetic|vibe|visuals?|typeface|fonts?|typography|colou?rs?|palette|theme|layout|references?|inspiration|competitors?|similar to|graphics?|illustrations?|imagery|images?|photos?|photography|renders?|rendering|3d|blender|screenshots?|video|motion|animation|art|artwork|voice|tone|copywriting|(site|marketing|page|web|landing|hero) copy|messag(e|es|ing)|headline|tagline|wording|done|success|marketable|acceptance|quality bar|good enough|premium)\\b";
    [.tool_input.questions[]? | [(.question // ""), (.header // ""), (.options[]?.label // "")] | join(" ") | ascii_downcase]
    | if length == 0 then "none"
      elif any(.[]; test(intent)) then "intent"
      elif all(.[]; test(tech)) then "technical"
      else "mixed" end' 2>/dev/null
}

# intake_scan <transcript> <current tool_use_id>: sets intake_last, the id of the last other AskUserQuestion call, and intake_prompts,
# the human prompts after it as JSON strings. The host may already have written the current call; it is skipped by id. Unreadable lines are skipped.
intake_scan() {
  local recs
  intake_last=""; intake_prompts=""
  [ -f "$1" ] || return 0
  recs=$(grep -E '"type": ?"user"|"name": ?"AskUserQuestion"' "$1" 2>/dev/null | grep -vE '"type": ?"tool_result"' | jq -cR --arg cur "$2" 'fromjson? |
    if .type == "user" and (.isMeta | not) and (.isCompactSummary | not) then
      (.message.content | if type == "string" then . elif type == "array" then ([.[]? | select(type == "object" and .type == "text") | .text] | select(length > 0) | join("\n")) else empty end) | ["U", .]
    elif .type == "assistant" then (.message.content[]? | select(type == "object" and .type == "tool_use" and .name == "AskUserQuestion" and .id != $cur) | ["A", .id])
    else empty end' 2>/dev/null | jq -sc '(to_entries | map(select(.value[0] == "A")) | last | .key // -1) as $k
      | {last: (if $k >= 0 then .[$k][1] else "" end), prompts: [.[$k + 1:][] | select(.[0] == "U") | .[1]]}' 2>/dev/null)
  intake_last=$(printf '%s' "$recs" | jq -r '.last // empty' 2>/dev/null)
  intake_prompts=$(printf '%s' "$recs" | jq -c '.prompts[]?' 2>/dev/null)
}

# intake_batch: a checksum of the PreToolUse payload's questions, headers and option labels.
intake_batch() {
  printf '%s' "$input" | jq -c '[.tool_input.questions[]? | [.question, .header, [.options[]?.label]]]' 2>/dev/null | cksum | cut -d' ' -f1
}

# intake_hands_off <head>: status 0 when ultra.sh reads <head> as ultra-goal, a run that takes every answer itself.
intake_hands_off() {
  local h
  h=$(printf '%s' "$1" | cut -c1-200 | sed -E 's/([.!?]).*/\1/')
  case "$h" in *'?') return 1 ;; esac
  printf '%s' "$h" | grep -qiE '^[[:space:]]*((please|run|do|use|start|with|in)[[:space:]]+)*ultra-?goal([[:space:]:,.!]|$)' \
    && ! printf '%s' "$h" | grep -qiE 'ultra-?goal[[:space:]]+(is|was|does|did|has|should|must|can|active|mode|section|skill|hook|flag|token|directive|vs|or)([^a-z]|$)'
}

# intake_armed: status 0 when a prompt intake_scan kept asks to build or redesign a product surface, outside an ultra-goal run.
intake_armed() {
  local j p h
  while IFS= read -r j; do
    [ -n "$j" ] || continue
    printf '%s' "$j" | grep -qiE "$intake_verbs|\b(web-?sites?|sites?|landing|homepages?|(web-?)?apps?|storefront|portfolio)\b" || continue
    p=$(printf '%s' "$j" | jq -r '.' 2>/dev/null) || continue
    h=$(intake_head "$p") || continue
    intake_hands_off "$h" && return 1
    cc_prompt_question "$h" "$intake_verbs" && continue
    cc_build_ask "$h" && return 0
  done <<EOF
$intake_prompts
EOF
  return 1
}

{
  case "$(cc_option CC_INTAKE on)" in off) exit 0 ;; esac
  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  event=$(printf '%s' "$input" | jq -r '.hook_event_name // empty') || exit 0
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty')
  # One state per session, its subagents included: inside one both fields are the parent's.
  ctx=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty')
  [ -n "$ctx" ] || exit 0
  key=$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)
  cc_phase_guard 'ccm-work:intake' || exit 0
  dir="${TMPDIR:-/tmp}"
  find "$dir" -maxdepth 1 -name 'cc-intake-*' -type d -mmin +1440 -exec rmdir {} + 2>/dev/null
  find "$dir" -maxdepth 1 \( -name 'cc-intake-*.id' -o -name 'cc-intake-*.q' \) -type f -mmin +1440 -exec rm -f {} + 2>/dev/null

  case "$event" in
  UserPromptSubmit)
    head=$(intake_head "$(printf '%s' "$input" | jq -r '.prompt // empty')") || exit 0
    cc_prompt_question "$head" "$intake_verbs" && exit 0
    cc_build_ask "$head" || exit 0
    mkdir "$dir/cc-intake-told-$key" 2>/dev/null || exit 0
    intake_hands_off "$head" && {
      printf '%s\n' 'ccm-work intake: a hands-off run the user typed, which builds or redesigns a product surface. Do not ask: before any plan, decide the audience and buyer, the one message the first screen must land, the references, the art medium and which tools for it are on this machine (check, e.g. Blender), the voice, and what "done" and "marketable" mean here, and write each decision to the goal ledger with the option not taken.'
      exit 0
    }
    printf '%s\n' 'ccm-work intake: this prompt asks to build or redesign a product surface, so it is not a small ask. Before any plan, ask in rounds until the user has answered each of these, taste and intent first, with options that say what each gains and costs: the audience and buyer; the one message the first screen must land; 2-3 reference sites liked and one disliked, with what to take from each; the art medium (3D renders, product screenshots, photography, illustration) and which tools for it are on this machine (check, e.g. Blender); the voice; what "done" and "marketable" mean here; look first or plumbing first. Technical picks (stack, hosting, storage, languages) come last; read the repo for what it can answer instead of asking. Only when this prompt says not to ask or types a hands-off mode: decide each, and list it with the option not taken.'
    ;;
  PreToolUse)
    [ "$(printf '%s' "$input" | jq -r '.tool_name // empty')" = AskUserQuestion ] || exit 0
    [ "$(printf '%s' "$input" | intake_class)" = technical ] || exit 0
    [ -d "$dir/cc-intake-noted-$key" ] && exit 0
    sent="$dir/cc-intake-sent-$key"
    cur=$(printf '%s' "$input" | jq -r '.tool_use_id // empty')
    intake_scan "$(printf '%s' "$input" | jq -r '.transcript_path // empty')" "$cur"
    if [ -d "$sent" ]; then
      # The note answers only the re-ask of the batch this hook sent back.
      [ -n "$intake_last" ] && [ "$intake_last" = "$(cat "$sent.id" 2>/dev/null)" ] || exit 0
      mkdir "$dir/cc-intake-noted-$key" 2>/dev/null || exit 0
      # Re-asked as is: the deny's way out for a compile, a fix or a feature, so no note.
      [ "$(intake_batch)" = "$(cat "$sent.q" 2>/dev/null)" ] && exit 0
      jq -cn --arg r 'ccm-work intake: this batch still asks only technical picks. Still open: the audience and buyer, the one message the first screen must land, references liked and disliked, the art medium and its tools, the voice, what done and marketable mean, look first or plumbing first. Ask them before building; an unanswered one stays open, never assumed. Off: CC_INTAKE=off.' \
        '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$r}}'
      exit 0
    fi
    intake_armed || exit 0
    # The bound is recorded before the deny; one that cannot be recorded means no deny.
    mkdir "$sent" 2>/dev/null || exit 0
    printf '%s' "$cur" > "$sent.id"
    intake_batch > "$sent.q"
    jq -cn --arg r '[ccm-work] Sent back once: this is the first question batch after a build or redesign ask, and every question is a technical pick. Missing: the audience and buyer; the one message the first screen must land; 2-3 references liked and one disliked; the art medium (3D renders, product screenshots, photography, illustration) and which tools for it are on this machine; the voice; what done and marketable mean; look first or plumbing first. Re-ask with these first (up to 4 questions a call: intent in this one, the technical picks in the next). A compile, a fix or a feature inside an existing app, not a product build: say so in one line and re-ask as is. Off: CC_INTAKE=off.' \
      '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
    ;;
  esac
} 2>/dev/null
exit 0
