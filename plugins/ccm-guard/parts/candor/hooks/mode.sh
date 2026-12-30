#!/bin/bash
# UserPromptSubmit: switches the terse level (CC_TERSE, then the level file, then /config cc_terse) on `/ccm-guard:level <level>` or a narrow natural-language request, writing the level file; while a level is active, adds one budget line to each other prompt but a coordinator relay or a harness event (task notification, hand-back) with nothing typed after it, plus a reader name's (newcomer, expert, on-call) row of the skill's reader table. Advisory; fails open; exits 0.
# Misses a switch phrased outside its few patterns (the slash command is the reliable path), a switch asked for beside a plugin, hook or reminder edit but not in a clause of its own, the budget line after a prompt its negation or question guard stops, and text typed after a frame that is not a tag (Stop hook feedback, a cross-session message, a /loop tick).
# Why, limits, history: rationale/derivations/plugin-candor.md § plugins/candor/hooks/mode.sh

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
  command -v jq >/dev/null 2>&1 || exit 0

  input=$(cat)
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
  [ -n "$prompt" ] || exit 0
  # A harness event (a task notification, a hand-back) is no person asking: no switch, no line. Only text typed after its closed tags is read,
  # and a hand-back quoted below the person's own first line leaves the prompt theirs.
  first=${prompt%%$'\n'*}
  if cc_prompt_frame "$first"; then
    case "$prompt" in '<'*) ;; *) exit 0 ;; esac
    rest=$(printf '%s' "$prompt" | LC_ALL=C awk 'BEGIN { RS = "\001" } { s = $0
      while (match(s, /^[ \t\r\n]*<[a-z][a-z-]*/)) { t = substr(s, RSTART, RLENGTH); sub(/^[ \t\r\n]*</, "", t)
        e = index(s, "</" t ">"); if (!e) { s = ""; break }; s = substr(s, e + length(t) + 3) }
      sub(/^[ \t\r\n]+/, "", s); printf "%s", s }')
    [ -n "$rest" ] || exit 0
    prompt=$rest
  fi

  cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
  state="$cfg/terse-mode"
  root="${CLAUDE_PLUGIN_ROOT:-}"
  skill="$root/../../skills/terse-output/SKILL.md"

  emit() { # emit <text> — as UserPromptSubmit context, or not at all
    jq -cn --arg m "$1" \
      '{hookSpecificOutput:{hookEventName:"UserPromptSubmit",additionalContext:$m}}' 2>/dev/null
    exit 0
  }

  card() { # the skill body's marked contract block, read at runtime so the injected card cannot drift from it
    [ -n "$root" ] && [ -r "$skill" ] || return 0
    awk '/<!-- terse-contract:start -->/{f=1; next} /<!-- terse-contract:end -->/{f=0} f' "$skill" 2>/dev/null
  }

  length_of() { # length_of <level> — the length level whose budgets a reader name takes; any other value unchanged
    case "$1" in newcomer) echo lite ;; expert) echo full ;; on-call) echo ultra ;; *) printf '%s\n' "$1" ;; esac
  }

  reader() { # reader <name> — the skill body's reader-table row for <name>, as one line
    [ -n "$root" ] && [ -r "$skill" ] || return 0
    awk -F'|' -v n="$1" '/<!-- terse-readers:start -->/{f=1; next} /<!-- terse-readers:end -->/{f=0}
      f { for (i = 2; i <= 5; i++) gsub(/^ +| +$/, "", $i)
          if ($2 == n) printf "Reader %s: %s. Lists and findings %s (no cap when findings are the deliverable).", n, $4, $5 }' "$skill" 2>/dev/null
  }

  write_level() { # write_level <lite|full|ultra|off>
    [ -L "$state" ] && return 1 # never follow a symlink into someone else's file
    if [ "$1" = "off" ]; then
      rm -f "$state" 2>/dev/null
      return 0
    fi
    mkdir -p "$cfg" 2>/dev/null || return 1
    printf '%s\n' "$1" > "$state.$$" 2>/dev/null || return 1
    mv -f "$state.$$" "$state" 2>/dev/null || { rm -f "$state.$$" 2>/dev/null; return 1; }
  }

  confirm() { # confirm <level> — level just changed, so re-state the whole contract
    if [ "$1" = "off" ]; then
      # CC_TERSE and the cc_terse option outlive the removed file, so "off" names whichever still sets a level.
      lvl=$(cc_option CC_TERSE off)
      held=$(length_of "$lvl")
      [ "$held" = "$lvl" ] || held="$lvl ($held)"
      case "$lvl" in
        lite | full | ultra | wenyan-lite | wenyan-full | wenyan-ultra | newcomer | expert | on-call)
          [ -n "$CC_TERSE" ] && emit "TERSE MODE: level file cleared, but CC_TERSE=$CC_TERSE is set in the environment and overrides it — still active at $held. Unset CC_TERSE to stop."
          emit "TERSE MODE: level file cleared, but the ccm-guard /config option cc_terse keeps it active at $held. Set cc_terse to off in /config to stop." ;;
      esac
      emit 'TERSE MODE OFF. Normal response length resumes; no further reminders this session.'
    fi
    len=$(length_of "$1"); shown=$1; r=""
    [ "$len" = "$1" ] || { shown="$1 ($len)"; r=$(reader "$1"); }
    [ -z "$r" ] || r=$'\n\n'"$r"
    c=$(card)
    if [ -n "$c" ]; then
      emit "$(printf 'TERSE MODE — level: %s. Applies to chat messages only.\n\n%s%s' "$shown" "$c" "$r")"
    fi
    emit "TERSE MODE — level: $shown. Applies to chat messages only."
  }

  slash=0
  case "$prompt" in
    /ccm-guard:level* | /candor\ * | /candor)
      arg=$(printf '%s' "$prompt" | tr 'A-Z' 'a-z' | awk '{print $2}')
      case "$arg" in
        wenyan) write_level wenyan-full && confirm wenyan-full ;; # documented alias
        lite | full | ultra | wenyan-lite | wenyan-full | wenyan-ultra | newcomer | expert | on-call)
          write_level "$arg" && confirm "$arg" ;;
        off | stop | disable) write_level off && confirm off ;;
        *) exit 0 ;; # bare or unknown arg: the command file reports current state
      esac
      exit 0
      ;;
    /*) slash=1 ;; # another command's arguments describe a task: they never switch the level, but the budget line still prints
  esac

  scrub=$(printf '%s' "$prompt" | awk '/^```/{f=!f; next} !f')
  ctx=$(printf '%s' "$scrub" | tr -d '`' | tr '\n' ' ' | cut -c1-400)
  head=$(printf '%s' "$scrub" | sed 's/`[^`]*`//g' | tr '\n' ' ' | cut -c1-400 | tr 'A-Z' 'a-z')
  about=$slash
  # A wrong switch outlasts the session, so beside any plugin, hook or reminder edit only a clause that asks for nothing but the switch counts, and none does when a Claude Code word says whose hook it is.
  about_machinery() {
    local verb='(delete|remove|uninstall|disable|install|list|which|audit|fix|write|edit|test)([a-z -]{0,39}[ -])?' lvl='(lite|full|ultra|wenyan(-(lite|full|ultra))?)'
    printf '%s' "$head" | grep -qE "$verb(skill|command)" && return 0
    printf '%s' "$head" | grep -qE "$verb(plugin|hook|reminder)" || return 1
    ctx="$head $ctx"
    printf '%s' "$ctx" | grep -qiE '(^|[^a-z])(claude[ -]code|claude[ -]plugins?|(claude|reminder|plugin|stop)[ -]hooks?|marketplace|candor)([^a-z]|$)|plugin\.json|(^|[^a-z])/plugin([^a-z]|$)|hooks\.json|\.claude/(settings|hooks)' && return 0
    printf '%s' "$ctx" | grep -qE '(^|[^A-Za-z])(UserPromptSubmit|PreToolUse|PostToolUse(Failure)?|SessionStart|SessionEnd|SubagentStart|SubagentStop|PreCompact|PermissionRequest)([^A-Za-z]|$)' && return 0
    ! printf '%s' "$head" | sed -E 's/[.,;!?]+( |$)/;/g' | tr ';' '\n' \
      | grep -qE "^ *((please|then|and|also|but|first|now|next|finally) )*((turn on|turn off|enable|activate|stop|disable|exit|end|use|switch to) (the )?terse( mode| level)?( (to )?$lvl)?|(make it )?terse( mode| level)?( to)? (on|off|$lvl)|(go )?back to normal (length|verbosity|replies)|(resume|return to) normal (length|verbosity|replies)|be more verbose|stop being terse)( (please|now|again|first|too|instead|for now))* *$"
  }
  about_machinery && about=1
  # This hook's own lines, echoed back in a pasted transcript, are not a request.
  printf '%s' "$head" | grep -qE 'terse mode (active|—)|terse mode off\. normal|terse (lite|full|ultra|wenyan-[a-z]+) —' && about=1

  if [ "$about" -eq 0 ]; then
    if printf '%s' "$head" | grep -qE '\b(stop|disable|turn off|exit|end) (the )?terse\b|\bterse (mode )?off\b|\b(back to|resume|return to|go back to) normal (length|verbosity|replies)\b|\bbe more verbose\b|\bstop being terse\b'; then
      write_level off && confirm off
    fi
    printf '%s' "$head" | grep -qE "(do ?n.?t|don't|never|no need to|without|avoid|stop|rather not|hate|dislike)[a-z ,'’-]{0,30}(terse|enable|activate|turn on)" && exit 0
    # "is that terse full?" is a question about the mode, not a request for it.
    case "$head" in \?*|*\?) printf '%s' "$head" | grep -qE '^(is|are|was|does|did|what|why|how)\b' && exit 0 ;; esac
    on_verb='\bterse mode on\b|\b(enable|activate|turn on) terse( mode)?\b'
    on_level='\bterse( mode| level| to)* (lite|full|ultra|wenyan(-(lite|full|ultra))?)[[:space:]]*([.,!?;]|$)'
    if printf '%s' "$head" | grep -qE "$on_level"; then
      lvl=$(printf '%s' "$head" | grep -oE "$on_level" | head -1 |
            tr -d '.,!?;' | awk '{print $NF}')
      [ "$lvl" = "wenyan" ] && lvl=wenyan-full
      write_level "$lvl" && confirm "$lvl"
    elif printf '%s' "$head" | grep -qE "$on_verb"; then
      write_level full && confirm full
    fi
  fi

  # A coordinator relay with nothing typed after it is answered to the coordinator, not to a person.
  case "$prompt" in '<hc from='*) [ -n "$(printf '%s' "$prompt" | cc_prompt_unrelay | tr -d '[:space:]')" ] || exit 0 ;; esac

  level=$(cc_option CC_TERSE off "$state")
  len=$(length_of "$level"); shown=$level; r=""
  [ "$len" = "$level" ] || { shown="$level ($len)"; r=$(reader "$level"); }
  [ -z "$r" ] || r=$'\n'"$r"

  # wenyan levels share their latin counterpart's budgets (skills/terse-output/references/wenyan.md).
  case "$len" in
    lite | wenyan-lite)   b='answer 10, report 18' ;;
    full | wenyan-full)   b='answer 6, report 12' ;;
    ultra | wenyan-ultra) b='answer 3, report 6' ;;
    *) exit 0 ;;
  esac
  case "$level" in
    wenyan-*) w=' Write in 文言 per the terse-output skill'\''s references/wenyan.md; identifiers, paths and error strings stay verbatim.' ;;
    *) w='' ;;
  esac

  emit "$(printf 'TERSE %s — chat message only; full depth in the work, the code, the files, the subagent prompts. Budget: progress 1 line, %s prose lines (tables, code and trees are free). Questions to the user stay whole, options and costs included, outside the budget. Report shape: verdict → blocker or decision (each open choice that is the user'\''s) → artifacts → max 5 findings as `path:line — problem — impact` (cap waived when findings are the deliverable, e.g. an invoked review or audit) → skipped (with the user'\''s yes or still open; print `none` if nothing was) → next. Cut process narration, re-summary of files just written, unchanged inventories, framing phrases, empty closing offers. Never drop a finding to fit — overflow goes to a file, cited by path.%s%s' "$shown" "$b" "$w" "$r")"
} 2>/dev/null
exit 0
