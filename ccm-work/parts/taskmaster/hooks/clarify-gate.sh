#!/bin/bash
# clarify-gate.sh — no project file is written until the user has answered a question about the request in hand, or said there is nothing to ask. UserPromptSubmit opens a request; a fully answered AskUserQuestion dialog (PostToolUse), a reply to a question Claude asked, words such as "no questions" or "you decide", or a typed --hands-off, --run-to-end, ultra-goal or goal argument settles it; PreToolUse denies Edit, Write, MultiEdit, NotebookEdit and Bash writes while it is open, subagents included. Free: .cc-artifacts/, ~/.claude, temp folders outside the project. Off: CC_CLARIFY_GATE=off (unset: /config option cc_clarify_gate); CC_REMIND=off does not, for a block is no reminder. Fails open.
# Misses: whether the question was worth asking; a new request worded as a reply ("yes, and also add …"), or typed right after a question about something else; what Claude writes after a plain question about settled work; interpreter writes, cp, mv and a path in a variable from Bash; a session whose request came before the plugin was on. Standing: gate.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/hooks/clarify-gate.sh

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

# Shared block templates/blocks/heredoc-bodies.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/heredoc-bodies.md
# cc_strip_heredoc_bodies <mode> <command> [<reader ERE>] prints the command without the heredoc bodies the scan can place,
# their terminators dropped with them. Mode all drops every such body. Mode inert keeps a body a reader may run: its opener's line
# names a shell (rbash, mksh too), ssh, su, sudo -i/-s, runuser, chroot, exec, xargs, eval, source or `.`, or matches <reader ERE>
# (tested lowercased, unquoted, space-padded), or the reader can sit off that line: a `\` continuation, a trailing | ( { do then
# else, an unquoted $( ) ( ) <( ) but x=$( ), an fd number, a $ or quoted command word, a done/fi/esac/}/) lead. Once it drops a
# body, inert keeps every line if a later line pipes into a reader (other words may sit before it, but a grep or rg lead is a filter
# whatever its pattern names; `.`, source, eval or a $ command word first), or runs eval, a shell's -c or a $ command word after an
# x=$( ) or x="$( )" body. Mode cd is inert with eval, source, `.` and the ERE the only named readers, for a cd test: a body this
# shell runs is kept, one a named subshell runs is not. Every mode keeps every line after a `<<` the scan cannot place (quoted,
# after a #, in arithmetic, ${ } or $[ ], an odd delimiter, a quote or ${ open across its line, a backtick, $$', an unmatched ),
# a terminator with stray blanks) and a body with no terminator.
# Misses: inert drops a body fed to anything else (python3 -, node, at, a function, alias or coproc), written to a script a later
# line runs, or read into a variable by read; a case pattern's ) inside $( ) closes it early.
cc_strip_heredoc_bodies() {
  printf '%s\n' "$2" | heredoc_readers="${3:-}" LC_ALL=C awk -v how="$1" '
    BEGIN {
      rd = ENVIRON["heredoc_readers"]; sw = "((ba|z|da|k|c|tc|a|rba|mk|ok|ya)?sh|fish)"; hr = "[ /](eval|source|\\.) "
      sh = "[ /](" sw "|ssh|su|runuser|chroot|exec|xargs) |[ /](sudo|doas) ([^;&|()]* )?(-[a-z]*[is][a-z]*|--login|--shell) "
      shc = "[ /]" sw "( -[-a-z]+)* -[a-z]*c "
    }
    function reads(w) { return rd != "" && w ~ rd || w ~ hr || how != "cd" && w ~ sh }
    function norm(s) { s = tolower(s); gsub(/\\[^a-z0-9_]/, "", s); gsub(/["\047\\]/, "", s); gsub(/[<>|;&()]/, " & ", s); gsub(/[ \t]+/, " ", s); return " " s " " }
    function delim(s, j,   c, q, w) {
      q = ""; w = ""
      for (; j <= length(s); j++) {
        c = substr(s, j, 1)
        if (q != "") { if (c == q) q = ""; else w = w c; continue }
        if (c ~ /[ \t;&|<>()]/) break
        if (c == "\\") { j++; w = w substr(s, j, 1) } else if (c == "\047" || c == "\"") q = c; else w = w c
      }
      return q == "" ? w : ""
    }
    # One physical line; quote and $( ) state (st: p plain, v after =, q in "", w in ="", a/b arithmetic, e ${, s $[) carry across lines. 1 = ends in \.
    function scan(s,   n, i, c, nx, d, t, w, j) {
      n = length(s); cc = 0
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1); nx = substr(s, i + 1, 1); d = dl; dl = 0
        if (sq) {
          if (c == "<" && nx == "<") { off = 1; return 0 }
          if (c == "\\" && ans) i++; else if (c == "\047") sq = 0
          continue
        }
        if (c == "\\") { if (i == n) { dl = d; return 1 }; i++; pc = "x"; cs = 0; continue }
        if (dq) {
          if (c == "\"") { dq = 0; pc = c }
          else if (c == "`" || c == "<" && nx == "<") { off = 1; return 0 }
          else if (c == "$" && nx == "(") {
            if (substr(s, i + 2, 1) == "(") { st = st "b"; i += 2 } else { st = st (dq > 1 ? "w" : "q"); i++ }
            dq = 0; pc = "("; cs = 1
          }
          continue
        }
        if (cs && c !~ /[ \t]/) {
          if (c ~ /[$"`\047]/) cw = 1
          else if (c == ")" || match(substr(s, i, 6), /^(done|fi|esac|[}])([ \t;&|<>)]|$)/)) cl = 1
          else if (match(substr(s, i, 7), /^([{!]|then|do|else|elif|if|while|until)[ \t]/)) { i += RLENGTH - 1; pc = " "; continue }
          cs = 0
        }
        if (c == "\047") { if (d > 1) { off = 1; return 0 }; sq = 1; ans = (d == 1); pc = c; continue }
        if (c == "\"") { dq = 1 + (pc == "="); pc = c; continue }
        if (c == "`") { off = 1; return 0 }
        if (c == "#") {
          if (pc ~ /[ \t\n;&|()<>]/) { cc = i; if (index(substr(s, i), "<<") || substr(s, n, 1) == "\\") off = 1; return 0 }
          hash = 1
        }
        if (c == "$") {
          dl = d + 1
          if (nx == "(") {
            if (substr(s, i + 2, 1) == "(") { st = st "a"; i += 2 } else { st = st (pc == "=" ? "v" : "p"); i++ }
            pc = "("; cs = 1; continue
          }
          if (nx ~ /[{[]/) { st = st (nx == "{" ? "e" : "s"); i++; pc = nx; continue }
        }
        t = substr(st, length(st))
        if (c ~ /[]}[]/ && t == (c == "}" ? "e" : "s")) { if (c == "[") st = st t; else { st = substr(st, 1, length(st) - 1); pc = "x" }; continue }
        if (c == "(") { if (nx == "(") { st = st "a"; i++ } else st = st "p"; pc = c; cs = 1; continue }
        if (c == ")") {
          if (t ~ /^[es]?$/) { off = 1; return 0 }
          if (t ~ /[ab]/) { if (nx != ")") { off = 1; return 0 }; i++ }
          st = substr(st, 1, length(st) - 1); if (t ~ /[qbw]/) dq = 1 + (t == "w")
          pc = "x"; continue
        }
        if (c == "<" && nx == "<") {
          if (substr(s, i + 2, 1) == "<") { i += 2; pc = "<"; continue }
          if (hash || st ~ /[abes]/) { off = 1; return 0 }
          if (st ~ /p/ || sd0 != "" || substr(s, i - 1, 1) ~ /[0-9]/) k2 = 1
          j = i + 2; t = (substr(s, j, 1) == "-"); j += t
          while (substr(s, j, 1) ~ /[ \t]/) j++
          w = delim(s, j)
          if (w !~ /^[A-Za-z0-9_.-]+$/) { off = 1; return 0 }
          term[++nc] = w; tdash[nc] = t
          i++; pc = "<"; continue
        }
        if (c ~ /[;&|]/) cs = 1
        pc = c
      }
      return 0
    }
    { all[++na] = $0 }
    mode == 2 { out[++no] = $0; next }
    mode == 1 {
      t = $0; if (tdash[qi]) sub(/^\t+/, "", t)
      if (t == term[qi]) { if (keep) out[++no] = $0; else held[++nh] = $0; if (++qi > nc) { mode = 0; if (!keep) cut = 1; nh = 0 }; next }
      t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t)
      if (t == term[qi]) { for (k = 1; k <= nh; k++) out[++no] = held[k]; nh = 0; out[++no] = $0; mode = 2; next }
      if (keep) out[++no] = $0; else held[++nh] = $0
      next
    }
    {
      out[++no] = $0
      if (cont) cflag = 1
      else { sd0 = st; startq = sq || dq; nc = 0; hash = 0; cw = 0; cl = 0; k2 = 0; cflag = 0; pc = "\n"; cs = 1; lw = ""; dl = 0 }
      lw = lw " " $0
      cont = scan($0)
      if (off) { mode = 2; next }
      if (cont || !nc) next
      if (startq || sq || dq || st ~ /[es]/) { mode = 2; next }
      t = cc ? substr($0, 1, cc - 1) : $0; sub(/[ \t]+$/, "", t)
      keep = how != "all" && (k2 || cw || cl || cflag || st ~ /[pab]/ || t ~ /(\|&?|[({]|(^|[ \t;&|])(do|then|else|elif))$/ || reads(norm(lw)))
      if (!keep && !c0) c0 = no; if (!keep && st ~ /[vw]/) cv = 1
      qi = 1; mode = 1; nh = 0
      next
    }
    END {
      if (mode == 1 && !keep) for (k = 1; k <= nh; k++) out[++no] = held[k]
      for (k = c0; cut && how != "all" && k <= no; k++) {
        t = out[k]; if (t ~ /[|(]&?[ \t]*$/ && k < no) t = t " " out[k + 1]
        u = t = norm(t); r = cv && (t ~ / eval |(^|[;&|]) \$/ || how != "cd" && t ~ shc)
        while (!r && match(u, /\|/)) { u = substr(u, RSTART + 1); p = u; sub(/^( [&(])+ /, " ", p); sub(/[;&|()].*/, " ", p); r = p !~ /^ ([ef]?grep|rg) / && (rd != "" && p ~ rd || how != "cd" && p ~ sh || p ~ /^ (\$[a-z_{]|(\.|source|eval) )/) }
        if (r) { for (k = 1; k <= na; k++) print all[k]; exit }
      }
      for (k = 1; k <= no; k++) print out[k]
    }'
}

# Shared block templates/blocks/bash-write-targets.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/bash-write-targets.md
# cc_bash_write_targets <command> prints each path the command writes through `>`/`>>`, `[sudo] tee` or `sed -i`/`perl -i`,
# one per line as spelled; heredoc bodies and quoted text never match. A path guard keeps existing files under its root.
# A backup suffix is never a target: the word after BSD sed's -I, or a `''` or `.`-led word after a bare sed -i unless it is the only file.
# Misses: interpreter writes, cp/mv/install, a path in a variable, a glob, a `\` line continuation, a digit- or &-led
# redirect and `>&`, sed/perl/tee behind another command word (gsed, /usr/bin/sed, env, xargs, sudo -u), a `-`-led
# operand with no `/` or `.`, operands cut short by a `&` inside `$(( ))`/`${ }`, every line after a `<<\EOF` opener.
cc_bash_write_targets() {
  printf '%s\n' "$1" | awk '
    function emit(p) {
      gsub(/^["\047]|["\047]$/, "", p)
      if (p == "" || p ~ /^\/dev\// || p ~ /[$`*?]/ || p ~ /^[&0-9-]/ && p !~ /[\/.]/) return
      print p
    }
    function mask(s,   i, c, q, out, esc) {
      q = ""; out = ""; esc = 0
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (esc) { out = out "_"; esc = 0; continue }
        if (q == "") {
          if (c == "\\") { esc = 1; out = out "_"; continue }
          if (c == "\047" || c == "\"") q = c
          out = out c
        } else if (c == q) { q = ""; out = out c }
        else { if (q == "\"" && c == "\\") esc = 1; out = out "_" }
      }
      return out
    }
    function segment(ms, os,   rest, off, tok, w, k, j, st, en, word, n, ws, we, x, c, a, inp, scr, eo, sfx, nf, f) {
      rest = ms; off = 0
      while (match(rest, /(^|[^0-9&=<>-])>>?[ \t]*("[^"]*"|\047[^\047]*\047|[^ \t&|;<>()"\047]+)/)) {
        tok = substr(os, off + RSTART, RLENGTH)
        off += RSTART + RLENGTH - 1; rest = substr(ms, off + 1)
        sub(/^[^>]*>>?[ \t]*/, "", tok)
        emit(tok)
      }
      n = 0; j = 1
      while (j <= length(ms)) {
        while (j <= length(ms) && substr(ms, j, 1) ~ /[ \t]/) j++
        if (j > length(ms)) break
        st = j; while (j <= length(ms) && substr(ms, j, 1) !~ /[ \t]/) j++
        n++; ws[n] = st; we[n] = j - 1
      }
      if (n == 0) return
      k = 1; word = substr(os, ws[1], we[1] - ws[1] + 1)
      if (word == "sudo" && n > 1) { k = 2; word = substr(os, ws[2], we[2] - ws[2] + 1) }
      if (word == "tee") {
        for (k = k + 1; k <= n; k++) {
          w = substr(os, ws[k], we[k] - ws[k] + 1)
          if (w == "<" || w == "<<<") { k++; continue }
          if (w !~ /^-/ && w !~ /^[<>0-9]/) emit(w)
        }
      } else if (word == "sed" || word == "perl") {
        inp = 0; scr = 0; eo = 0; sfx = ""; nf = 0
        for (k = k + 1; k <= n; k++) {
          w = substr(os, ws[k], we[k] - ws[k] + 1); x = substr(ms, ws[k], we[k] - ws[k] + 1)
          if (x ~ /[<>]/) {
            a = substr(w, 1, match(x, /[<>]/) - 1)
            if (a !~ /^[0-9&]*$/) f[++nf] = a
            if (x ~ /[<>][&|]?$/) k++
            continue
          }
          if (eo || x !~ /^-./) { f[++nf] = w; if (word == "perl") eo = 1; continue }
          if (x == "--") { eo = 1; continue }
          if (x ~ /^--/) {
            if (word == "sed" && x ~ /^--in-place(=|$)/) inp = 1
            if (word == "sed" && x ~ /^--(expression|file)(=|$)/) { scr = 1; if (x !~ /=/) k++ }
            continue
          }
          for (j = 2; j <= length(x); j++) {
            c = substr(x, j, 1)
            if (c == "i" || word == "sed" && c == "I") {
              inp = 1
              if (word == "sed" && j == length(x) && k < n) {
                a = substr(os, ws[k + 1], we[k + 1] - ws[k + 1] + 1); gsub(/^["\047]|["\047]$/, "", a)
                if (c == "I") k++
                else if (a == "" || a ~ /^\.[^\/<>]*$/) { k++; sfx = a }
              }
              break
            }
            if (c == "e" || c == (word == "sed" ? "f" : "E")) { scr = 1; if (j == length(x)) k++; break }
            if (c == (word == "sed" ? "l" : "I")) { if (j == length(x)) k++; break }
            if (word == "perl" && c ~ /[MmFxdDVC]/) break
            if (word == "perl" && c ~ /[l0]/) while (substr(x, j + 1, 1) ~ /[0-7]/) j++
          }
        }
        if (!inp) return
        for (j = scr ? 1 : 2; j <= nf; j++) if (f[j] !~ /^-/ || eo) { emit(f[j]); sfx = "" }
        if (sfx != "") emit(sfx)
      }
    }
    skip { t = $0; sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t); if (t == term) skip = 0; next }
    {
      line = $0; m = mask(line)
      if (match(m, /(^|[^<])<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/)) {
        if (substr(m, RSTART, 1) != "<") { RSTART++; RLENGTH-- }
        term = substr(line, RSTART, RLENGTH + 1)
        sub(/^<<-?[ \t]*["\047]?/, "", term); sub(/[^A-Za-z0-9_].*$/, "", term)
        skip = 1
      }
      st = 1
      for (i = 1; i <= length(m) + 1; i++) {
        c = substr(m, i, 1); c2 = substr(m, i, 2)
        if (i > length(m) || c == ";" || c == "|" || c == "&" && c2 != "&>" && substr(m, i - 1, 1) !~ /[<>]/) {
          if (i > st) segment(substr(m, st, i - st), substr(line, st, i - st))
          if (c2 == "&&" || c2 == "||" || c2 == "|&") i++
          st = i + 1
        }
      }
    }' | awk '!seen[$0]++'
}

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

# asked_since <transcript>: status 0 when Claude asked something after the previous human prompt: a sentence of its last message that ends in a question mark, outside code and not a closer such as "anything else?", a dialog, or a next-step box with a question.
asked_since() {
  [ -f "$1" ] || return 1
  tail -n 1500 "$1" 2>/dev/null | jq -cR 'def asks: gsub("(?s)```.*?(```|$)"; " ") | gsub("`[^`]*`"; "x") | gsub("https?://[^ )]*"; "x")
      | [splits("(?<=[.!?:])[*_\")]*[ \t]+|\n+")] | any(.[]; test("\\?[*_\") ]*$") and (test("(any|some)thing (else|more)|what.?s next|what next|how can i help"; "i") | not));
    fromjson? | select(.isSidechain | not)
    | if .type == "user" and (.isMeta | not) and (.toolUseResult == null) then
        (.message.content | if type == "string" then . elif type == "array" then ([.[]? | select(type == "object" and .type == "text") | .text] | join("\n")) else "" end)
        | select(length > 0 and (startswith("<system-reminder>") or startswith("<task-notification") | not)) | "U"
      elif .type == "assistant" then
        (.message.content | if type == "string" then (if asks then "Q" else "T" end)
          elif type == "array" then (.[]? | select(type == "object") | if .type == "text" and ((.text // "") | length) > 0 then (if (.text | asks) then "Q" else "T" end)
            elif .type == "tool_use" and (.name == "AskUserQuestion" or ((.input | type) == "object" and ((.input.ask // "") | type) == "string" and (.input.ask // "") != "")) then "D" else empty end) else empty end)
      else empty end' 2>/dev/null | awk '
      # Q or T: a text with or without a question, only the last one counts; D: a dialog or box. The host may already have written the prompt being submitted: a trailing U is that one.
      { l[NR] = $0 } END { n = NR; if (l[n] == "\"U\"") n--
        for (i = n; i > 0; i--) { if (l[i] == "\"D\"") exit 0; if (l[i] == "\"U\"") exit 1; if (!seen && l[i] == "\"Q\"") exit 0; seen = 1 } exit 1 }'
}

# reply_kind <text>: yes (agrees), pick (chooses), go (carry on), thanks (says nothing about the work), fresh (opens a new piece of work), wish ("I want …": an answer while a question is open, new work after it) or other.
reply_kind() {
  printf '%s' "$1" | tr '\n' ' ' | tr 'A-Z' 'a-z' | sed "s/’/'/g" | awk '
    { s = $0; sub(/^[ \t]+/, "", s)
      if (s ~ /^(yes|yep|yeah|yup|sure|go ahead|do it|do that|correct|agreed|approved?|exactly|sounds good|looks good)([^a-z]|$)/) { print "yes"; exit }
      if (s ~ /^(option |choice )?([0-9]+[a-z]?|[a-e])([).,:; ]|$)/ || s ~ /^(option|choice|the (first|second|third|fourth|last|recommended|suggested)|both|neither|all of|none)([^a-z]|$)/) { print "pick"; exit }
      if (s ~ /^(please )?(continue|go on|keep going|carry on|proceed|resume|next)([^a-z]|$)/ || s ~ /^(ok|okay|k)[ .!]*$/) { print "go"; exit }
      if (s ~ /^(thanks|thank you|thx|great|good|perfect|nice|cool)([ ,]+(thanks|thank you|work|job|a lot|so much|very much))*[ .!]*$/) { print "thanks"; exit }
      while (sub(/^(ok|okay|great|good|thanks|thank you|nice|cool|perfect|now|and|then|also|next|please|just|so|hi|hey|can you|could you|would you|will you|lets|let.s|i.d like you to|i want you to)[ ,.!:-]+/, "", s)) ;
      if (s ~ /^(i|we)( would|.d)? (want|need|like) /) { print "wish"; exit }
      if (s ~ /^(add|build|create|implement|develop|make|write|rewrite|refactor|fix|update|change|improve|redesign|restyle|design|remove|delete|drop|rename|move|replace|convert|migrate|port|set ?up|install|integrate|support|allow|show|hide|optimi[sz]e|clean|style|turn|enable|disable|upgrade|bump|extend|merge|split|extract|generate|scaffold|test|review|debug|put|ship|deploy|translate|sort|filter|import|export)[ ]/ \
          && s !~ /^[a-z]+( up| on| off)? ((it|this|that|these|those|them|all|both|everything)( (all|both|one|ones|two|three|of (it|them|those|these)|too|first|now|please|as well|for me))*([^a-z ]| *$| (and|but|with|as|like|before|after|then) )|the (first|second|third|last|recommended|suggested)([^a-z]|$))/) { print "fresh"; exit }
      print "other" }'
}

# untagged: filter; drops the IDE and reminder spans the host puts around a typed prompt.
untagged() {
  LC_ALL=C awk 'BEGIN { RS = "\001" } { s = $0
    while (match(s, /<(ide_[a-z_]+|system-reminder)>/)) { t = substr(s, RSTART + 1, RLENGTH - 2); a = substr(s, 1, RSTART - 1); r = substr(s, RSTART + RLENGTH); e = index(r, "</" t ">"); s = a (e ? substr(r, e + length(t) + 3) : "") }
    sub(/^[ \t\r\n]+/, "", s); printf "%s", s }'
}

# gated <path>: status 0 when <path> is a file the user would call theirs.
gated() {
  case "$1" in */../*) return 0 ;; esac
  case "$1" in */.cc-artifacts/* | */taskmaster-docs/*) return 1 ;; esac
  case "$1" in "$conf"/*) return 1 ;; "$proj"/*) return 0 ;; esac
  case "$1" in /tmp/* | /private/tmp/* | /var/folders/* | /private/var/folders/* | "$tmp"/* | /dev/*) return 1 ;; esac
  return 0
}

MAX_BASH_TARGETS=8

{
  case "$(cc_option CC_CLARIFY_GATE on)" in off) exit 0 ;; esac
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  event=$(printf '%s' "$input" | jq -r '.hook_event_name // empty' 2>/dev/null) || exit 0
  # One state per session, its subagents included: inside one the transcript is the parent's.
  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  ctx=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null)
  [ -n "$ctx" ] || exit 0
  tmp="${TMPDIR:-/tmp}"; tmp="${tmp%/}"
  key=$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)
  state="$tmp/cc-ask-first-$key"
  now=""; from=0
  [ -f "$state" ] && read -r now from _ < "$state"
  case "$from" in '' | *[!0-9]*) from=0 ;; esac

  case "$event" in
  UserPromptSubmit)
    prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null)
    [ -n "$prompt" ] || exit 0
    # A harness frame, a coordinator relay or a timer's re-fire is not the user speaking: the request in hand stays as it is.
    cc_prompt_frame "$prompt" && exit 0
    case "$prompt" in '<hc from='*) prompt=$(printf '%s' "$prompt" | cc_prompt_unrelay); [ -n "$prompt" ] || exit 0; cc_prompt_frame "$prompt" && exit 0 ;; esac
    cc_prompt_scheduled "$prompt" "$tp" && exit 0
    text=$(printf '%s' "$prompt" | untagged | cc_prompt_unbutton | cc_prompt_unpaste | awk '/^```/{f=!f; next} !f')
    # A paste alone is a request in someone's words: nothing in it waives a question.
    pasted=""; case "$text" in *[![:space:]]*) ;; *) pasted=1 ;; esac
    # Asking how it goes, or a command that only reads, leaves a settled request settled.
    case "$now" in answered | free)
      case "$text" in '/ccm-work:status'* | '/ccm-work:brain'*) exit 0 ;; esac
      cc_prompt_question "$text" '\b(add|build|create|implement|make|write|rewrite|refactor|fix|update|change|improve|redesign|remove|delete|rename|move|replace|convert|migrate|install|show|hide|turn|enable|disable)\b' && exit 0 ;;
    esac
    find "$tmp" -maxdepth 1 \( -name 'cc-ask-first-*' -o -name 'cc-ask-told-*' \) -type f -mmin +1440 -exec rm -f {} + 2>/dev/null
    n=0; [ -f "$tp" ] && n=$(wc -l < "$tp" | tr -cd '0-9')
    if [ -n "$pasted" ]; then new=open
    elif hands_off_typed "$text" || waived "$text"; then new=free
    # The task board sends a parked card's answer in these words.
    elif printf '%s' "$text" | grep -qE '^[[:space:]]*Card [0-9]+ is waiting on me: '; then new=answered
    else
      new=open
      case "$text" in /*) kind=fresh ;; *) kind=$(reply_kind "$text") ;; esac
      case "$kind" in
        yes | go) if asked_since "$tp"; then new=answered; else case "$now" in answered | free) exit 0 ;; esac; fi ;;
        thanks) [ -n "$now" ] && exit 0 ;;
        pick | other) asked_since "$tp" && new=answered ;;
        wish) [ "$now" = open ] && asked_since "$tp" && new=answered ;;
      esac
    fi
    printf '%s %s\n' "$new" "${n:-0}" > "$state" || exit 0
    # Said once per session, so the first request need not run into the deny to learn the rule.
    [ "$new" = open ] && [ ! -e "$tmp/cc-ask-told-$key" ] && : > "$tmp/cc-ask-told-$key" \
      && printf '%s\n' 'ccm-work: writing project files is held until the user answers a question about their request. Before the first edit, ask with AskUserQuestion about every open choice that affects them: scope, behaviour, design, copy, data, packages, architecture, deletions. Give 2-4 options, each with what it gains and costs, one marked (Recommended) with why. Nothing open: ask them to confirm your reading. Never assume an answer.'
    ;;
  PostToolUse)
    [ "$now" = open ] || exit 0
    # Every question needs an answer: a dialog that timed out submits only what was already selected.
    printf '%s' "$input" | jq -e 'select(.tool_name == "AskUserQuestion") | (.tool_response | if type == "string" then (fromjson? // {}) else . end) as $r
      | ($r | tostring | test("may be away") | not) and (($r.answers // {}) | length) > 0
        and ([$r.answers[]? | select((tostring | gsub("\\s"; "")) != "")] | length) >= ([(.tool_input.questions // $r.questions // [])[]] | length)' >/dev/null 2>&1 \
      && printf 'answered %s\n' "$from" > "$state"
    ;;
  PreToolUse)
    [ "$now" = open ] || exit 0
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
    proj="${CLAUDE_PROJECT_DIR:-$cwd}"; proj="${proj%/}"; conf="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; conf="${conf%/}"
    [ -n "$proj" ] || exit 0
    hit=""
    case "$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)" in
      Edit | Write | MultiEdit | NotebookEdit)
        f=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' 2>/dev/null)
        [ -n "$f" ] || exit 0
        case "$f" in /*) ;; *) f="$cwd/$f" ;; esac
        gated "$f" && hit=$f ;;
      Bash)
        cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
        targets=$(cc_bash_write_targets "$cmd" | head -n "$MAX_BASH_TARGETS")
        [ -n "$targets" ] || exit 0
        # A leading "cd <path> &&" moves the relative targets; after any other cd they are not read.
        base=$cwd; bare=$(cc_strip_heredoc_bodies all "$cmd" 2>/dev/null)
        lead=$(printf '%s\n' "$bare" | head -n 1 | sed -nE "s/^[[:space:]]*cd[[:space:]]+['\"]?([^'\"\$\`&;|]+)['\"]?[[:space:]]*(&&|;).*/\1/p" | sed 's/[[:space:]]*$//')
        cds=$(printf '%s\n' "$bare" | grep -oE '(^|[;&|({])[[:space:]]*(cd|pushd)[[:space:]]' | grep -c .)
        if [ -n "$lead" ]; then case "$lead" in /*) base=$lead ;; '~'*) base="$HOME${lead#\~}" ;; *) base="$cwd/$lead" ;; esac; cds=$((cds - 1)); fi
        while IFS= read -r f; do
          case "$f" in '') continue ;; /*) ;; '~/'*) f="$HOME/${f#\~/}" ;; *) [ "$cds" -le 0 ] || continue; f="${base%/}/${f#./}" ;; esac
          gated "$f" && { hit=$f; break; }
        done <<EOF_T
$targets
EOF_T
        ;;
    esac
    [ -n "$hit" ] || exit 0
    # The dialog's result may be in the transcript although its PostToolUse event did not reach this hook.
    if [ -f "$tp" ] && tail -n +"$((from + 1))" "$tp" 2>/dev/null | grep -F '"answers"' | jq -cR 'fromjson? | select(.type == "user") | .toolUseResult | select(type == "object")
        | select((.answers | type) == "object" and (.answers | length) > 0 and ([.answers[] | select((tostring | gsub("\\s"; "")) != "")] | length) >= ((.questions // []) | length)) | 1' 2>/dev/null | grep -q 1; then
      printf 'answered %s\n' "$from" > "$state"; exit 0
    fi
    if [ -n "$(printf '%s' "$input" | jq -r '.agent_id // empty' 2>/dev/null)" ]; then
      r="[ccm-work] Not written: $hit. The user has not answered a question about this request yet, and a subagent cannot ask. Write nothing in the project: return the open choices to your caller under QUESTIONS, each with its options and what they cost."
    else
      r="[ccm-work] Not written: $hit. The user has not answered a question about this request yet. Ask with AskUserQuestion: every open choice that affects them (scope, behaviour, design, copy, data, packages, architecture, deletions), 2-4 options each, saying what each gains and costs, one marked (Recommended) with why. Nothing open: ask them to confirm your reading of the request. No dialog here: write the questions in your reply and end the turn. Do not write the file another way. They can say \"no questions\" to skip this for a request; CC_CLARIFY_GATE=off turns it off."
    fi
    jq -cn --arg r "$r" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
    ;;
  esac
} 2>/dev/null
exit 0
