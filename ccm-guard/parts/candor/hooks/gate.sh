#!/bin/bash
# Stop and SubagentStop: refuses a turn end (Stop: JSON block; SubagentStop: exit 2) for one clause per stop, tried 4, 1, 6, 2, 3, 8, 5: an incomplete task-runner run this session registered (or one naming no session), a file:line resolving to nothing, a file:line's quote: `…` in neither that file, its HEAD copy nor the transcript tail's tool output or user turns, a reversal after bare pushback, a naked completion claim (after an Edit or a Bash write to a non-prose file), a claim to have read or reviewed every file of a named set when no tool input of the turn names a member or its directory, lockfile drift.
# Misses a wrong API, flag or directory, a Bash write cc_bash_write_targets cannot see (interpreter, cp/mv, a path in a variable), a closing report's skip line holding a skipped card's number for another reason, a report printed before a later tool call (unless a send-back or a question came between), a recorded id or a not-delivered criterion the closing report holds for another reason, a gate-pass.json written by hand with close-run.sh's closed_by, pushback outside its list, entries before the transcript tail, unmatched dependency lines, a UI card with no review diff, quotes past MAX_QUOTES_CHECKED or QUOTE_DEADLINE_SECONDS or beside an ambiguous path; blocks on a citation into a file the turn shortened, renamed or deleted. Fail-open. Off: CC_CANDOR_GATE=off|warn (all), CC_EVIDENCE_GATE=off|warn (3), TASK_RUNNER_STOP_GATE=off|warn (4), CC_LOCKFILE_GATE=off (5), CC_COVERAGE_GATE=off|warn (8); unset, /config.; clause 4 does not send back a turn whose last human prompt was a pause or a question with no work verb (it names the owed run), nor, with no gate pass, one whose agent last notified, within INFLIGHT_TTL_MIN, that it waits on its own background work.
# Why, limits, history: rationale/derivations/plugin-candor.md § plugins/candor/hooks/gate.sh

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

# Shared block templates/blocks/plugin-state.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/plugin-state.md
# cc_plugin_state <root> <name> prints the plugin's own state dir for <root>, a cc_state_root result:
# CLAUDE_PLUGIN_DATA/<basename>-<cksum>/<name> if non-empty, else <root>/.cc-artifacts/<name>. Status 0; creates nothing.
# The host keeps one data dir per plugin id, not per project (2.1.282); LC_ALL=C: a UTF-8 tr stops at an invalid byte.
# Misses: state another plugin, a skill or the user reads must not use it; an event lacking the variable uses the repo.
cc_plugin_state() {
  local key sum
  if [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
    key=$(printf '%s' "$(basename -- "$1")" | LC_ALL=C tr -c 'A-Za-z0-9_-' '-')
    sum=$(printf '%s' "$1" | cksum | cut -d' ' -f1)
    printf '%s/%s-%s/%s\n' "${CLAUDE_PLUGIN_DATA%/}" "$key" "$sum" "$2"
  else
    printf '%s/.cc-artifacts/%s\n' "$1" "$2"
  fi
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

# Shared block templates/blocks/human-prompt.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/human-prompt.md
# cc_human_jq prints jq definitions over one transcript entry, for a filter to put first: atext (its text blocks, joined),
#   utext (its text, a string or blocks), lead (utext less one leading space or newline), ide_skip (a user entry with its leading
#   <ide_…>…</ide_…> context cut, kept whole when that is all it holds), human (a message the user typed: type user, not isMeta,
#   no isCompactSummary or tool_result, and lead opening with no harness frame: a task notification, a slash or local command's tags,
#   a system reminder, a relayed <hc from=…> or <relay from=…> prompt, IDE context alone, the Create PR button, a ! shell line or its
#   output, another session's or a CI event, [SYSTEM NOTIFICATION, Stop hook feedback:, Caveat:), cmd_args (a slash command's
#   <command-args> text) and typed (a slash command: no compaction summary, lead opening with <command-message> or <command-name>,
#   cmd_args holding more than blanks): `human or typed` is the person asking. ide_skip goes first.
# Misses: a harness frame not in that list, read as typed; a subagent's prompt (isSidechain), which a caller that can see one rules out.
cc_human_jq() {
  printf '%s\n' '
  def atext: [(.message.content // [])[]? | select(type == "object" and .type == "text") | .text] | join("\n");
  def utext: if (.message.content | type) == "string" then .message.content else atext end;
  def lead: utext | ltrimstr(" ") | ltrimstr("\n");
  def human: .type == "user" and (.isMeta != true) and (.isCompactSummary | not)
    and ([(.message.content // [])[]? | select(type == "object" and .type == "tool_result")] | length) == 0
    and (lead as $l | any("<task-notification", "<command-name>", "<command-message>", "<command-args>", "<local-command-",
      "<system-reminder>", "<hc from=", "<relay from=", "<ide_", "<create-pr-command>", "<bash-input>", "<bash-stdout>", "<bash-stderr>",
      "<agent-message", "<cross-session-message", "<ci-monitor-event", "<side-sessions-event", "[SYSTEM NOTIFICATION",
      "Stop hook feedback:", "Caveat:", "Another Claude session sent"; . as $p | $l | startswith($p)) | not);
  def cmd_args: [utext | capture("<command-args>(?<a>[\\s\\S]*?)</command-args>") | .a] | first // "";
  def typed: .type == "user" and (.isMeta != true) and (.isCompactSummary | not) and (.message.content | type == "string")
    and (lead | startswith("<command-message>") or startswith("<command-name>")) and (cmd_args | test("\\S"));
  def ide_skip: if .type == "user" and (.message.content | if type == "string" then contains("<ide_")
      elif type == "array" then any(.[]; type == "object" and .type == "text" and (.text | type == "string" and contains("<ide_")))
      else false end) then .message.content |= (
      def strip: sub("^\\s*(<ide_[a-z_]+>[\\s\\S]*?</ide_[a-z_]+>\\s*)+"; "");
      if type == "string" then (strip as $s | if $s == "" then . else $s end)
      elif type == "array" then ([ .[] | if type == "object" and .type == "text" then .text |= strip else . end
          | select((type == "object" and .type == "text" and .text == "") | not) ] as $s | if ($s | length) == 0 then . else $s end)
      else . end) else . end;'
}

# Clause 1's lookup, shared with /ccm-guard:check. A missing file stands the clause down; it never fails the gate.
. "$(dirname "$0")/cite.sh" 2>/dev/null

INFLIGHT_TTL_MIN=180
# A running background shell counts as in-flight work only when its command or description names a check: a dev server or a sleep does not.
# Probed on CLI 2.1.325: a background Bash is listed as type "shell", and a worker that ended its turn leaves only its shell listed.
BG_CHECK_RE='\b(tests?|testing|suite|phpunit|pest|jest|vitest|pytest|playwright|dusk|phpstan|psalm|eslint|tsc|lint|behavioral-gate|mutation|infection|checks?)\b'
# The task-notification summary of an agent that ended its turn with a background job of its own running (CLI 2.1.335-2.1.348).
WAITING_NOTE='is waiting on its own background work'
# Only for a running.pid with no deadline line, which task-runner before 0.48.0 wrote: with no whole-gate total, seven runners at its 1800 s suite cap ran 210 minutes. 0.48.0+ writes the deadline (6600 s total by default).
BG_PID_TTL_MIN=240
TRANSCRIPT_TAIL_LINES=4000
MAX_CITATIONS_CHECKED=25
MAX_QUOTES_CHECKED=20
# Seconds since the hook started (bash SECONDS), past which no quote check starts: a check reads a 1 MiB file once or twice at 0.7-2.5 s a read under mawk, and the hook is killed at 15.
QUOTE_DEADLINE_SECONDS=6
QUOTE_EXCERPT_BYTES=262144
# cc_human_jq's defs: atext for clause 4's closing report and the other clauses' last_msg; `human or typed` after ide_skip is the person's
#   last prompt, and said its words (a slash command's are its arguments).
TEXT_DEFS="$(cc_human_jq)"'
  def said: if human then utext else cmd_args end;'
LAST_TEXT_JQ="$TEXT_DEFS"' [ .[] | select(type == "object" and .type == "assistant") | atext | select(length > 0) ] | last // empty'
# The closing report: the final message ($m when the payload carries it), and, since the last human prompt, the message before each
#   stop a Stop hook sent back (a reply naming only what it asked for does not unname the rest) and before each AskUserQuestion
#   (ccm-work's commands/run.md step 5 asks one after the report, in the same turn).
CLOSING_JQ="$TEXT_DEFS"'
  def asks: .type == "assistant" and any(.message.content[]?; type == "object" and .type == "tool_use" and .name == "AskUserQuestion");
  def sentback: .type == "user" and (lead | startswith("Stop hook feedback:"));
  [ .[] | select(type == "object") | ide_skip ] as $e
  | ([ range(0; $e | length) | select($e[.] | human or typed) ] | last // -1) as $h
  | [ range($h + 1; $e | length) | select($e[.] | sentback or asks) ] as $fb
  | [ $fb[] as $i | [ range($h + 1; $i + 1) | $e[.] | select(.type == "assistant") | atext | select(length > 0) ] | last // empty ]
  + [ if $m != "" then $m else ([ $e[] | select(.type == "assistant") | atext | select(length > 0) ] | last // "") end ]
  | join("\n")'
# Real 10-17 MB transcript tails extract in 0.1-0.15 s; a 22 MB synthetic one took 7.9 s.
QUOTE_EXTRACT_SECONDS=2
DISCLOSURE_TAIL_LINES=200
BARE_PUSHBACK_MAX_BYTES=400
CLAIM_WINDOW_LINES=30
# A marker lock this old was left by a killed gate: its holder rewrites two short files in milliseconds.
MARKER_LOCK_STALE_SECONDS=5

input=$(cat)

have_jq=0; command -v jq >/dev/null 2>&1 && have_jq=1
evt="Stop"; agent_id=""; sid=""
if [ "$have_jq" = 1 ]; then
  evt=$(printf '%s' "$input" | jq -r '.hook_event_name // "Stop"' 2>/dev/null)
  agent_id=$(printf '%s' "$input" | jq -r '.agent_id // empty' 2>/dev/null)
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
fi
# Not enforcement, so before the off switch: a record kept while the gate was off would hold clause 4's no-gate-pass block silent.
inflight_dir=""; inflight_rec=""
[ -n "$sid" ] && inflight_dir="${TMPDIR:-/tmp}/cc-candor-inflight-$(printf '%s' "$sid" | cksum | cut -d' ' -f1)"
if [ "$evt" = "SubagentStop" ] && [ -n "$inflight_dir" ] && [ -n "$agent_id" ]; then
  inflight_rec="$inflight_dir/$(printf '%s' "$agent_id" | cksum | cut -d' ' -f1)"
  if [ -f "$inflight_rec" ]; then rm -f "$inflight_rec" 2>/dev/null; else inflight_rec=""; fi
fi

gate_mode=$(cc_option CC_CANDOR_GATE block)
case "$gate_mode" in off) exit 0 ;; esac

[ "$have_jq" = 1 ] || { echo "[ccm-guard] jq not found, so the Stop check is not enforced." >&2; exit 0; }

sha_active=$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null)
cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
# -d, not -n: the payload cwd is a host string, and the state mkdir below must never recreate a project the user deleted.
[ -n "$cwd" ] && [ -d "$cwd" ] || cwd="$PWD"
root=$(cc_state_root "$cwd") || exit 0
# task-runner kept run state in .claude/task-runner/ before 2026-11-14: read it there until .cc-artifacts/task-runner/, its one-time copy, exists.
trd="$root/.cc-artifacts/task-runner"
[ -d "$trd" ] || [ ! -d "$root/.claude/task-runner" ] || trd="$root/.claude/task-runner"
trel=${trd#"$root"/}
# Per-agent marker suffix: hashed, so the id never lands raw in a path.
agent_sfx=""
[ -n "$agent_id" ] && agent_sfx="-$(printf '%s' "$agent_id" | cksum | cut -d' ' -f1)"
# Two sessions in one repo share the state dir: each marker line, and the nudge file, carries this context's key.
ctx=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null)
ctxk=$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)

# The host's stop_hook_active is shared by every Stop hook: only the clause this gate recorded as blocking stands down on its continuation.
state_dir=$(cc_plugin_state "$root" candor)
claimed="$state_dir/blocked$agent_sfx"
state_ready() { mkdir -p "$state_dir" 2>/dev/null && { [ -e "$state_dir/.gitignore" ] || printf '*\n' > "$state_dir/.gitignore" 2>/dev/null || :; }; }

# Sessions stopping at once share last/blocked: a noclobber (O_EXCL) file serializes them, not flock (macOS) or mkdir (uutils let two win); untaken in ~0.4 s, write unlocked.
# The lock holds this gate's token. A stale one is broken by a rename, which one waiter wins; a lock another gate took since the
#   look is linked back, and a gate drops only a lock holding its own token. Misses: a third gate taking the lock before the link-back.
lock_file="$state_dir/.lock$agent_sfx"; lock_held=""; lock_token="$$.$RANDOM.$RANDOM"
lock_mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null; }
lock_take() {
  local n=0 m rc
  while [ "$n" -lt 20 ]; do
    set -C; { printf '%s\n' "$lock_token" > "$lock_file"; } 2>/dev/null; rc=$?; set +C
    [ "$rc" = 0 ] && { lock_held=1; return 0; }
    m=$(lock_mtime "$lock_file")
    case "$m" in
      '') ;;
      *[!0-9]*) sleep 0.02 ;;
      *)
        if [ $(( $(date +%s) - m )) -le "$MARKER_LOCK_STALE_SECONDS" ]; then sleep 0.02
        elif mv "$lock_file" "$lock_file.stale.$$" 2>/dev/null; then
          m=$(lock_mtime "$lock_file.stale.$$")
          case "$m" in '' | *[!0-9]*) ;; *) [ $(( $(date +%s) - m )) -gt "$MARKER_LOCK_STALE_SECONDS" ] || ln "$lock_file.stale.$$" "$lock_file" 2>/dev/null ;; esac
          rm -f "$lock_file.stale.$$" 2>/dev/null
        fi ;;
    esac
    n=$((n + 1))
  done
  return 1
}
lock_drop() {
  [ -z "$lock_held" ] || [ "$(cat "$lock_file" 2>/dev/null)" != "$lock_token" ] || rm -f "$lock_file" 2>/dev/null
  lock_held=""
}
trap 'lock_drop' EXIT

skip=""
if [ "$sha_active" = "true" ] && [ -f "$claimed" ]; then
  skip=$(awk -v k="$ctxk" '$1 == k && NF == 2 { v = $2 } END { print v }' "$claimed" 2>/dev/null)
  if [ -n "$skip" ]; then
    lock_take
    awk -v k="$ctxk" '$1 != k && NF == 2' "$claimed" > "$claimed.$$" 2>/dev/null
    if [ -s "$claimed.$$" ]; then mv -f "$claimed.$$" "$claimed" 2>/dev/null; else rm -f "$claimed" "$claimed.$$" 2>/dev/null; fi
    lock_drop
  fi
fi

verdict=""
detail=""
run_msg=""
run_brief=""
run_note=""
run_owed=""
run_items=""
run_labels=""
run_count=0
run_ask=""
notes=""
pass_note=""
person=""

# A note printed before a later clause blocks still reaches the model: block_turn puts it in front of the reason.
say() { printf '%s\n' "$1" >&2; notes="$notes$1
"; }

# Lines only the person can act on ride whichever systemMessage this stop prints, never stderr: a passing stop shows that to no one.
tell() { person="$person${person:+
}$1"; }

# Stop: the host shows systemMessage to the person and feeds reason to the model; a SubagentStop systemMessage stays in the agent's own transcript, so that event keeps exit 2.
block_turn() { # <reason> <one plain line for the person>
  if [ "$evt" = "SubagentStop" ]; then printf '%s\n' "$1" >&2; exit 2; fi
  jq -cn --arg r "$notes$1" --arg m "$2${person:+
$person}" '{decision:"block",reason:$r,systemMessage:$m}'
  exit 0
}

# Every passing exit: shows the person what the run still owes, a warn clause's report and any tell line, with no decision key, so it cannot block.
pass_turn() {
  local m="$pass_note${pass_note:+${person:+
}}$person"
  [ -z "$m" ] || jq -cn --arg m "$m" '{systemMessage:$m}'
  exit 0
}

run_item() { # <short label for the person> <action line for the model> [ask: the line offers a skip, a reduction or a parked card]
  [ -z "${3:-}" ] || run_ask=1
  run_labels="$run_labels${run_labels:+, }$1"
  run_items="$run_items
  - $2"; run_count=$((run_count + 1)); }

# waiting_workers: agents whose last task-notification or hand-back in the transcript tail (a user entry, or a queued_command
#   attachment) is a WAITING_NOTE one: neither background_tasks nor the records counted such an agent (seven blocks, four sessions).
#   A note older than INFLIGHT_TTL_MIN holds nothing (a worker's dev server never reports back); a compact summary is no notification.
waiting_workers() {
  local tp
  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  [ -n "$tp" ] && [ -r "$tp" ] && tail -n "$TRANSCRIPT_TAIL_LINES" "$tp" 2>/dev/null | grep -qF "$WAITING_NOTE" || { printf '0'; return 0; }
  tail -n "$TRANSCRIPT_TAIL_LINES" "$tp" 2>/dev/null | jq -nR --arg w "$WAITING_NOTE" --argjson ttl "$((INFLIGHT_TTL_MIN * 60))" '
    reduce (inputs | fromjson? | select(type == "object")
        | ([.timestamp | strings | sub("\\.[0-9]+"; "") | try fromdateiso8601 catch empty] | .[0]) as $at
        | if .type == "user" and (.isCompactSummary | not) then .message.content
          elif .type == "attachment" and (.attachment | type) == "object" and .attachment.type == "queued_command" then .attachment.prompt
          else empty end
        | if type == "string" then . elif type == "array" then [.[]? | select(type == "object" and .type == "text") | .text | strings] | join("\n") else "" end
        | scan("<task-notification>[\\s\\S]*?</task-notification>|<agent-message from=\"[^\"]*\"") | [., $at]) as [$e, $at] ({};
      ((first($e | capture("<task-id>(?<i>[^<]+)</task-id>|<agent-message from=\"(?<j>[^\"]+)\"")) | .i // .j) // null) as $id
      | if $id == null then . else .[$id] = ($e | startswith("<task-notification>") and contains($w)) and ($at == null or now - $at < $ttl) end)
    | [.[] | select(.)] | length' 2>/dev/null || printf '0'
}

inflight_count() {
  local n w
  w=$(waiting_workers); case "$w" in '' | *[!0-9]*) w=0 ;; esac
  n=$(printf '%s' "$input" | jq -r --arg re "$BG_CHECK_RE" 'if (.background_tasks | type) == "array"
        then [.background_tasks[] | select(.type == "subagent" or .type == "teammate"
              or (.type == "shell" and .status == "running"
                  and (((.command // "") + " " + (.description // "")) | test($re; "i"))))] | length
        else "absent" end' 2>/dev/null)
  case "$n" in '' | absent | *[!0-9]*) ;; *) printf '%s' "$((n + w))"; return 0 ;; esac
  # -O: a records dir another user created under a shared /tmp is not evidence.
  if [ -n "$inflight_dir" ] && [ -d "$inflight_dir" ] && [ -O "$inflight_dir" ]; then
    find "$inflight_dir" -type f -mmin +"$INFLIGHT_TTL_MIN" -delete 2>/dev/null
    n=$(find "$inflight_dir" -type f ! -mmin +"$INFLIGHT_TTL_MIN" 2>/dev/null | wc -l | tr -d ' ')
    printf '%s' "$((${n:-0} + w))"
  else
    printf '%s' "$w"
  fi
}

# bg/running.pid (PID, HEAD, optional deadline) is one worker while its sha is <head>, its deadline unpassed (none: younger than BG_PID_TTL_MIN) and live: with /proc, the PID's or else any <root> process's command line names behavioral-gate.sh (a sandbox records its own namespace's PID); [e] stops the scan's grep matching itself.
# Misses: without /proc liveness is kill -0, so a recycled PID at the same HEAD holds until the deadline or the file ages out.
bg_running() { # <head> -> 1 or 0
  local f="$trd/bg/running.pid" pid="" sha="" dl="" rp p
  if [ -r "$f" ]; then
    { read -r pid || :; read -r sha || :; read -r dl || :; } < "$f"
    case "$dl" in
      '' | *[!0-9]*) [ -z "$(find "$f" -mmin +"$BG_PID_TTL_MIN" 2>/dev/null)" ] || pid="" ;;
      *) [ "$(date +%s)" -lt "$dl" ] 2>/dev/null || pid="" ;;
    esac
    case "$pid" in '' | *[!0-9]*) pid="" ;; esac
    case "$sha" in '' | *[!0-9a-f]*) sha="" ;; esac
    if [ -n "$pid" ] && [ "${#sha}" -ge 7 ]; then
      case "$1" in "$sha"*)
        if [ ! -d /proc/self ]; then kill -0 "$pid" 2>/dev/null && { printf '1'; return 0; }
        else
          grep -qsE 'behavioral-gat[e]\.sh' "/proc/$pid/cmdline" && { printf '1'; return 0; }
          rp=$(cd "$root" 2>/dev/null && pwd -P)
          for p in $(grep -lsE 'behavioral-gat[e]\.sh' /proc/[0-9]*/cmdline 2>/dev/null); do
            case "$(readlink "${p%/cmdline}/cwd" 2>/dev/null)/" in "$root"/* | "${rp:-$root}"/*) printf '1'; return 0 ;; esac
          done
        fi ;;
      esac
    fi
  fi
  printf '0'
}

# newer <a> <b>: a is newer than b. bash before 5 reads -nt to the whole second, so find -L -newer (-L follows a link as -nt does)
# decides only when neither -nt direction holds. GNU and current BSD find keep the nanoseconds; -nt stays for a find that does not (busybox).
newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2" 2>/dev/null)" ]; }; }
# since <ref> <file>...: each existing <file> newer than <ref>, by newer(), as busybox's find -newer reads whole seconds.
# numre <digits>: an ERE for that card number as a token, leading zeros aside (cut as text: 10# wraps at 19 digits); a date, a
#   version or a file:line holding it (2026-12-03, 1.03, a.ts:3) is no match, card-03 is.
numre() { local n=${1#"${1%%[!0]*}"}; printf '(^|[^0-9A-Za-z:.-]|[A-Za-z]-)0*%s([^0-9A-Za-z.:]|[.:]([^0-9A-Za-z]|$)|$)' "${n:-0}"; }
since() { local ref=$1 f; shift; for f in "$@"; do [ -e "$f" ] && newer "$f" "$ref" && printf '%s\n' "$f"; done; return 0; }
# idx_header <index>: the lines above the index's first table, the only lines ccm-work's index grammar
#   (task-cards references/index-grammar.md) lets hold a marker; each marker is exact from its first character.
idx_header() { awk '/^\|/ { exit } { print }' "$1" 2>/dev/null; }
# idx_cards <index>: one line per card row, its id, a tab and the status word its cell opens with (one of IDX_STATUSES, whole, then
#   nothing, a space, ( or :, so skipped-later is none), else `-`; the card table is read
#   as card-status.sh reads it (the first table with a Card or # column and a Status column); exit 1 when it has no card table.
# card-status.sh's STATUSES, copied: candor reads the index without task-runner installed.
IDX_STATUSES="pending in_progress done parked blocked skipped"
idx_cards() { LC_ALL=C awk -F'|' -v W="$IDX_STATUSES" '
  function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  function word(s,   lo, fw, nx) {
    lo = tolower(s); if (!match(lo, /^[a-z_]+/)) return ""
    fw = substr(lo, 1, RLENGTH); nx = substr(lo, RLENGTH + 1, 1)
    if (nx != "" && nx !~ /[ \t(:]/) return ""
    return index(" " W " ", " " fw " ") ? fw : ""
  }
  { sub(/\r$/, "") }
  stop { next }
  !/^\|/ { if (sc) stop = 1; next }
  !sc { c = s = 0; for (i = 2; i <= NF; i++) { h = tolower(trim($i)); if (!c && (h == "card" || h == "#")) c = i; if (!s && h == "status") s = i }
        if (c && s) { cc = c; sc = s }; next }
  $0 ~ /^\|[ \t:|-]+\|[ \t]*$/ { next }
  { id = trim($cc); w = word(trim($sc)); if (id != "") print id "\t" (w == "" ? "-" : w) }
  END { exit sc ? 0 : 1 }' "$1" 2>/dev/null; }

run_clause() {
  local sentinel="$trd/active-run.json" cskip
  [ "$evt" != "SubagentStop" ] || return 0
  case "$(cc_option TASK_RUNNER_STOP_GATE block)" in off) return 0 ;; esac
  # A run closes by renaming its sentinel (ccm-work: commands/run.md step 4), so the stop after the report still reads its records; a clean read retires it.
  [ -r "$sentinel" ] || sentinel="$trd/closed-run.json"
  [ -r "$sentinel" ] || return 0
  local owner
  owner=$(jq -r '.session_id? // empty' "$sentinel" 2>/dev/null) || { say "[ccm-guard] $trel/active-run.json is malformed, so the task-runner run is not checked."; return 0; }
  # A run names the session that registered it (task-runner 0.56.0): another session is not held, told to delete it, or let retire it.
  [ -z "$owner" ] || [ -z "$sid" ] || [ "$owner" = "$sid" ] || return 0
  # The reads below need jq 1.5 (inputs, try, floor; --argjson came with them). inflight_count's regex has its own fallback.
  jq -n --argjson x 1 '[inputs] | $x' </dev/null >/dev/null 2>&1 ||
    { say "[ccm-guard] This jq has no --argjson or inputs (jq 1.5+), so the task-runner run is not checked."; return 0; }
  command -v git >/dev/null 2>&1 || { say "[ccm-guard] git not found, so the task-runner run is not checked."; return 0; }
  local head run_branch cur_branch slug
  head=$(git -C "$root" rev-parse HEAD 2>/dev/null) || { say "[ccm-guard] Not a git repository, so the task-runner run is not checked."; return 0; }
  # A closed run whose gate pass names another commit closed there, and its closing stop never reached this clause or sent it back.
  local closed_at
  case "$sentinel" in */closed-run.json)
    closed_at=$(jq -r '.head // empty' "$trd/gate-pass.json" 2>/dev/null)
    if [ -n "$closed_at" ] && [ "$closed_at" != "$head" ]; then
      # ccm-work's parts/task-runner/scripts/close-run.sh closes it again once HEAD moved on (a fix, a retried card): on its own branch, its history in
      #   HEAD's, the file stays for that; a stop that only waits for the new commit's gate must not end the run unchecked.
      if [ "$(jq -r '.closer // empty' "$sentinel" 2>/dev/null)" != close-run.sh ] ||
         [ "refs/heads/$(jq -r '.branch // empty' "$sentinel" 2>/dev/null)" != "$(git -C "$root" symbolic-ref -q HEAD 2>/dev/null)" ] ||
         ! { git -C "$root" merge-base --is-ancestor "$closed_at" "$head" 2>/dev/null ||
             git -C "$root" merge-base --is-ancestor "$(jq -r '.start_sha // "-"' "$sentinel" 2>/dev/null)" "$head" 2>/dev/null; }; then
        rm -f "$sentinel" 2>/dev/null
      fi
      return 0
    fi ;;
  esac

  # An abandoned run leaves its sentinel behind: a run that names its branch is enforced only on that branch.
  run_branch=$(jq -r '.branch // empty' "$sentinel" 2>/dev/null)
  # symbolic-ref, not rev-parse --abbrev-ref: a tag named like the branch prints heads/<branch>. Exit 1 is a detached head; any other failure leaves the branch unknown, which never stands a run down.
  cur_branch=$(git -C "$root" symbolic-ref -q HEAD 2>/dev/null)
  case $? in 0) cur_branch=${cur_branch#refs/heads/} ;; 1) cur_branch=HEAD ;; *) cur_branch="" ;; esac
  if [ -n "$run_branch" ] && [ -n "$cur_branch" ] && [ "$run_branch" != "$cur_branch" ]; then
    # For the person only, never in another clause's block reason: nothing on this branch is the model's to change. Once per context
    #   and branch until a run registers again; with no writable marker, every stop.
    local told="$state_dir/branch-note-$ctxk"
    if ! { [ -r "$told" ] && newer "$told" "$sentinel" && [ "$(cat "$told" 2>/dev/null)" = "$cur_branch" ]; }; then
      tell "$(printf '[ccm-guard] The task-runner run was registered on branch %s and you are on %s, so it is not checked here; it is checked again on %s, and ccm-work'"'"'s parts/task-runner/scripts/register-run.sh replaces it when the next run registers.' "$run_branch" "$cur_branch" "$run_branch")"
      state_ready && printf '%s' "$cur_branch" > "$told" 2>/dev/null
    fi
    return 0
  fi
  RUN_HEAD="$head"; RUN_SENTINEL="$sentinel"
  slug=$(jq -r '.slug // "the active run"' "$sentinel" 2>/dev/null)
  # register-run.sh marks a run its task-runner closes with close-run.sh. One without the mark (an older task-runner, or a run
  #   registered before the upgrade) is held to candor 0.18.3's rules: no closed_by, done and parked as typed, ids in any text.
  local scripted=0 how said
  [ "$(jq -r '.closer // empty' "$sentinel" 2>/dev/null)" != close-run.sh ] || scripted=1

  local gatepass="$trd/gate-pass.json" v ct cdone cpark vidx rows iskip="" nskip=null nrows=null ndone=null npark=null idxnote=""
  # The index's card table records the cards and their status words, so each count must equal its rows when it has one: the index wins.
  vidx=$(jq -r '.index_path // empty' "$sentinel" 2>/dev/null)
  case "$vidx" in '' | /*) ;; *) vidx="$root/$vidx" ;; esac
  if [ -n "$vidx" ] && rows=$(idx_cards "$vidx"); then
    iskip=$(printf '%s\n' "$rows" | awk -F'\t' '$2 == "skipped" && $1 ~ /^[0-9]+$/ { print $1 }')
    nskip=$(printf '%s' "$iskip" | grep -c .); idxnote="; the index has $nskip skipped"
    # cards_total is held to the table only when every row has a card id of digits (ccm-work's grammar); another id is not counted.
    if ! printf '%s\n' "$rows" | awk -F'\t' 'NF && $1 !~ /^[0-9]+$/ { bad = 1 } END { exit !bad }'; then
      nrows=$(printf '%s' "$rows" | grep -c .); idxnote="$idxnote of $nrows cards"
      if [ "$scripted" = 1 ]; then
        ndone=$(printf '%s\n' "$rows" | awk -F'\t' '$2 == "done" { n++ } END { print n + 0 }')
        npark=$(printf '%s\n' "$rows" | awk -F'\t' '$2 == "parked" { n++ } END { print n + 0 }')
        idxnote="$idxnote ($ndone done, $npark parked)"
      fi
    fi
  fi
  if [ -r "$gatepass" ] && [ "$(jq -r '.head // empty' "$gatepass" 2>/dev/null)" = "$head" ]; then
    # Each count is a whole number, never negative: cards_done feeds the integer tests below.
    v=$(jq -r --arg ns "$nskip" --arg nt "$nrows" --arg nd "$ndone" --arg np "$npark" '
      def count: type == "number" and . >= 0 and . == floor;
      def num: if . == "null" then null else tonumber end;
      ($ns | num) as $ns | ($nt | num) as $nt | ($nd | num) as $nd | ($np | num) as $np
      | if ((.cards_total|count) and (.cards_done|count) and (.cards_parked|count)
            and ((has("cards_skipped") | not) or (.cards_skipped|count)))
        then ((.cards_done + .cards_parked + (.cards_skipped // 0)) as $closed
              | if $closed < .cards_total then "incomplete" elif $closed > .cards_total then "malformed"
                elif $ns != null and (.cards_skipped // 0) != $ns then "malformed"
                elif $nt != null and .cards_total != $nt then "malformed"
                elif $nd != null and .cards_done != $nd then "malformed"
                elif $np != null and .cards_parked != $np then "malformed" else "complete" end)
        elif ((has("cards_total") or has("cards_done") or has("cards_parked") or has("cards_skipped")) | not) then "absent"
        else "malformed" end' "$gatepass" 2>/dev/null)
    [ -n "$v" ] || v="malformed"
    if [ "$v" = "absent" ] && [ "$(jq -r 'has("index_path")' "$sentinel" 2>/dev/null)" = "true" ]; then
      v="malformed"
    fi
    if [ "$v" = "incomplete" ] || [ "$v" = "malformed" ]; then
      # As written, so a null or a string reads as one: an absent cards_skipped is 0.
      ct=$(jq -r '.cards_total | tojson' "$gatepass" 2>/dev/null)
      cdone=$(jq -r '.cards_done | tojson' "$gatepass" 2>/dev/null)
      cpark=$(jq -r '.cards_parked | tojson' "$gatepass" 2>/dev/null)
      cskip=$(jq -r 'if has("cards_skipped") then .cards_skipped else 0 end | tojson' "$gatepass" 2>/dev/null)
      how="record the counts in $trel/gate-pass.json as whole numbers, none negative, that add up, with cards_skipped beside the other three equal to the skipped rows of the index's card table and cards_total equal to its card rows"
      [ "$scripted" = 0 ] || how="run ccm-work's parts/task-runner/scripts/close-run.sh, which reads the counts from the index's card table and writes them to $trel/gate-pass.json: the counts there must be whole numbers, none negative, that add up and equal the table's done, parked, skipped and card rows"
      run_item "card counts that add up" "$(printf 'Finish or park every card; one is skipped only on the user'"'"'s answer. Then %s (now %s: done=%s parked=%s skipped=%s total=%s%s).' "$how" "$v" "$cdone" "$cpark" "$cskip" "$ct" "$idxnote")" ask
    fi
    # close-run.sh writes closed_by after checking the suite receipt, the behavioral-gate record, park-check and coverage-close: a
    #   pass without it was typed, and its counts and not_delivered criteria are the typist's.
    if [ "$scripted" = 1 ] && [ "$(jq -r 'if type == "object" then .closed_by // "" else "" end' "$gatepass" 2>/dev/null)" != close-run.sh ]; then
      run_item "a gate pass from close-run.sh" "$(printf 'Close the run with ccm-work'"'"'s parts/task-runner/scripts/close-run.sh from the repo root (ccm-work: commands/run.md step 4): '"$trel"'/gate-pass.json names HEAD %s, but close-run.sh did not write it (no "closed_by":"close-run.sh"), so nothing checked the suite receipt, park-check or coverage-close for it. The script checks them, reads the card counts from the index, writes the pass and closes the run.' "${head:0:12}")"
    fi
    # `Verify: range` in the index header (from an overseer brief, or ccm-work's default on a serial run without --per-card or --crew) verifies once per run: no per-card control or review is owed; the range review and a teeth lens below are.
    local range_mode=0
    [ -n "$vidx" ] && idx_header "$vidx" | grep -qE '^Verify: range[[:space:]]*$' && range_mode=1
    # Only records newer than this registration count: card ids repeat across runs, and these dirs are never cleared.
    local ncdir="$trd/nc" nc_count
    if [ "$v" = "complete" ] && [ "$range_mode" = 0 ] && [ -d "$ncdir" ]; then
      cdone=$(jq -r '.cards_done | floor' "$gatepass" 2>/dev/null)
      nc_count=$(since "$sentinel" "$ncdir"/nc-pass-*.json "$ncdir"/nc-skip-*.json |
        sed -E 's#.*/nc-(pass|skip)-##; s#\.json$##' | sort -u | wc -l | tr -d ' ')
      if [ "$nc_count" -lt "$cdone" ] 2>/dev/null; then
        run_item "checks that tests fail without the change" "$(printf 'Run the missing checks that a card'"'"'s test fails without the change (%s cards done, only %s have one in '"$trel"'/nc/) with ccm-work'"'"'s parts/task-runner/scripts/negative-control.sh --verify "<the card'"'"'s Verify command>" --target <the file the card changed> --record-dir '"$trel"'/nc --card <id>. Without one, if the user agrees: --skip "<their answer>" --record-dir '"$trel"'/nc --card <id>.' "$cdone" "$nc_count")" ask
      fi
    fi
    local rvdir="$trd/rv" rv_count
    if [ "$v" = "complete" ] && [ "$range_mode" = 0 ] && [ -d "$rvdir" ]; then
      cdone=$(jq -r '.cards_done | floor' "$gatepass" 2>/dev/null)
      rv_count=$(since "$sentinel" "$rvdir"/rv-seen-*.json "$rvdir"/rv-skip-*.json "$rvdir"/rv-exempt-*.json |
        sed -E 's#.*/rv-(seen|skip|exempt)-##; s#\.json$##' | grep -vE '^(range|milestone)-' | sort -u | wc -l | tr -d ' ')
      if [ "$rv_count" -lt "$cdone" ] 2>/dev/null; then
        run_item "card reviews" "$(printf 'Dispatch the missing reviews (%s cards done, only %s have a review recorded in '"$trel"'/rv/) as ccm-work'"'"'s skills/task-execution/references/reviewer-routing.md (Coverage marker) describes. Without one, if the user agrees: ccm-work: parts/task-runner/scripts/review-skip.sh --card <id> --reason "<their answer>" (--exempt no-reviewer-installed when none is installed).' "$cdone" "$rv_count")" ask
      fi
    fi
    # A card whose review diff (ccm-work's parts/task-runner/scripts/review-diff.sh) names a UI file owes ui-ux-reviewer: the count above let any reviewer stand in.
    local pf card uicards=""
    if [ "$v" = "complete" ] && [ "$range_mode" = 0 ] && [ -d "$rvdir" ]; then
      while IFS= read -r pf; do
        # Tests and stories are not UI: reviewer-routing sends a test-only card to code-reviewer alone.
        grep -E '^diff --git a/.* b/.*\.(tsx|jsx|vue|svelte|css|scss|sass|less|blade\.php)$' "$pf" 2>/dev/null |
          grep -qvE '/(__tests__|tests)/|\.(test|spec|stories)\.[^/]*$' || continue
        card=${pf##*/diff-}; card=${card%.patch}
        [ -n "$(since "$sentinel" "$rvdir/rv-agent-$card@"*ui-ux-reviewer.json "$rvdir/rv-skip-$card.json" "$rvdir/rv-exempt-$card.json")" ] ||
          uicards="$uicards $card"
      done < <(since "$sentinel" "$rvdir"/diff-*.patch | sort)
      if [ -n "$uicards" ]; then
        run_item "UI reviews" "$(printf 'Dispatch ccm-design:ui-ux-reviewer (no other reviewer counts) for each card that changed UI files and has no ui-ux-reviewer review recorded:%s, as ccm-work'"'"'s skills/task-execution/references/reviewer-routing.md (Coverage marker) describes. Without one, if the user agrees: ccm-work: parts/task-runner/scripts/review-skip.sh --card <id> --reason "<their answer>" (--exempt no-reviewer-installed when none is installed).' "$uicards")" ask
      fi
    fi
    # A run with start_sha owes one whole-range review at this HEAD (rv-observe records it from RV-RANGE); after a commit, `from` is the newest reviewed ancestor, so only the commits since it are owed.
    local start_sha rf rid range_ok=0 from
    start_sha=$(jq -r '.start_sha // empty' "$sentinel" 2>/dev/null); from=$start_sha
    if [ -n "$start_sha" ] && [ -d "$rvdir" ]; then
      while IFS= read -r rf; do
        rid=${rf##*range-}; rid=${rid%.json}
        case "$rid" in '' | *[!0-9a-f]*) continue ;; esac
        [ "${#rid}" -ge 7 ] || continue
        case "$head" in "$rid"*) range_ok=1; break ;; esac
        case "$rf" in */range-*) git -C "$root" merge-base --is-ancestor "$rid" HEAD 2>/dev/null &&
          git -C "$root" merge-base --is-ancestor "$from" "$rid" 2>/dev/null && from=$rid ;; esac
      done < <(since "$sentinel" "$rvdir"/range-*.json "$rvdir"/rv-skip-range-*.json "$rvdir"/rv-exempt-range-*.json)
      if [ "$range_ok" = 0 ]; then
        run_item "the whole-diff review" "$(printf 'Run /ccm-code:review %s..HEAD with "RV-RANGE: %s" in its arguments (ccm-work'"'"'s commands/run.md step 4), as there is no whole-diff review recorded for HEAD %s. Without one, if the user agrees: ccm-work: parts/task-runner/scripts/review-skip.sh --card range-%s --reason "<their answer>" (--exempt no-reviewer-installed when none is installed).' "${from:0:12}" "${head:0:12}" "${head:0:12}" "${head:0:12}")" ask
      fi
    fi
    # Of the red verdicts only no-behavioral-coverage may pass, beside this HEAD's coverage reduction, which the report must then name.
    local bgdir="$trd/bg" bgv covred
    if [ "$v" = "complete" ] && [ -d "$bgdir" ]; then
      if [ ! -r "$bgdir/bg-$head.json" ]; then
        run_item "a behavioral-gate verdict" "$(printf 'Run ccm-work'"'"'s parts/task-runner/scripts/behavioral-gate.sh against HEAD %s: gate-pass.json names it, but behavioral-gate.sh left no verdict record for it ('"$trel"'/bg/bg-<head>.json).' "${head:0:12}")"
      else
        bgv=$(jq -r '.verdict // empty' "$bgdir/bg-$head.json" 2>/dev/null)
        # behavioral-gate.sh writes a verdict on every exit, so a record naming none (`{}`, unreadable) is no pass.
        case "$bgv" in covered | no-executable-surface) bgv="" ;; '') bgv="(none)" ;; esac
        covred="$trd/reductions/coverage-bg-${head:0:12}.json"
        if [ "$bgv" = "no-behavioral-coverage" ] && [ -f "$covred" ] && newer "$covred" "$sentinel"; then
          bgv=""
        fi
        if [ "$bgv" = "(none)" ]; then
          run_item "a behavioral-gate verdict" "$(printf 'Run ccm-work'"'"'s parts/task-runner/scripts/behavioral-gate.sh against HEAD %s: its record for it ('"$trel"'/bg/bg-<head>.json) names no verdict, and the script writes one on every exit.' "${head:0:12}")"
        elif [ "$bgv" = "no-behavioral-coverage" ]; then
          run_item "tests for the changed files" "$(printf 'Add tests a runner here executes and re-run behavioral-gate.sh, which reached "no-behavioral-coverage" for HEAD %s (no test in this project exercises the files the run changed). A new test runner, or closing without coverage, is for the user to choose; if they agree to close without: from the repo root run ccm-work'"'"'s parts/task-runner/scripts/reduction-record.sh --kind coverage --id bg-%s --reason "<which files no runner covers, and their answer>", and name bg-%s and that reason in your closing report.' "${head:0:12}" "${head:0:12}" "${head:0:12}")" ask
        elif [ -n "$bgv" ]; then
          run_item "a passing behavioral gate" "$(printf 'Fix what behavioral-gate.sh reports and re-run it: it reached "%s" for HEAD %s.' "$bgv" "${head:0:12}")"
        fi
      fi
    fi
    # A boosted run owes the panel unless its diff since the run's base is docs and data only; a missing or unknown base counts as code.
    local rtdir="$trd/rt" idx idxp boosted run_base code_touched lenses critic degraded
    if [ "$v" = "complete" ] && [ -d "$rtdir" ]; then
      idx=$(jq -r '.index_path // empty' "$sentinel" 2>/dev/null)
      boosted=0
      case "$idx" in /*) idxp="$idx" ;; *) idxp="$root/$idx" ;; esac
      if [ -n "$idx" ] && [ -r "$idxp" ]; then
        # a Goal: line carrying boost=off (taskmaster goal-lean) is hands-off without the boost
        idx_header "$idxp" | grep -E '^(Ultra|Goal): true([[:space:]]|$)' | grep -qv 'boost=off' && boosted=1
      fi
      if [ "$boosted" = 1 ]; then
        run_base=$(jq -r '.base // empty' "$sentinel" 2>/dev/null)
        code_touched=unknown
        if [ -n "$run_base" ] && git -C "$root" rev-parse --verify "$run_base" >/dev/null 2>&1; then
          if git -C "$root" diff --name-only "$run_base..HEAD" 2>/dev/null |
               grep -qvE '\.(md|txt|json|ya?ml|lock|csv|svg|png|jpe?g|gif)$|^$'; then
            code_touched=yes
          else
            code_touched=no
          fi
        fi
        [ "$code_touched" = "no" ] && boosted=0
      fi
      if [ "$boosted" = 1 ]; then
        lenses=$(since "$sentinel" "$rtdir"/rt-lens-*.json | wc -l | tr -d ' ')
        critic=$(since "$sentinel" "$rtdir"/rt-critic-*.json | wc -l | tr -d ' ')
        degraded=$(since "$sentinel" "$trd/reductions"/redteam-*.json | wc -l | tr -d ' ')
        if [ "$degraded" -eq 0 ] 2>/dev/null && { [ "$lenses" -lt 3 ] || [ "$critic" -lt 1 ]; } 2>/dev/null; then
          run_item "the red-team panel" "$(printf 'Dispatch the missing red-team agents as ccm-work'"'"'s code-redteam skill describes: the run is marked for max effort (Ultra or Goal in its index) and the red-team panel is short (%s of 3 refuters, %s of 1 completeness critic). A reduced inline pass, if the user agrees: ccm-work: parts/task-runner/scripts/reduction-record.sh --kind redteam --id <ref> --reason "<their answer>".' "$lenses" "$critic")" ask
        fi
      fi
    fi
    # The per-card negative control's replacement in range mode: one teeth lens (RT-LENS: teeth-<ref>) over the range, unless the diff is docs and data only.
    local vbase teeth
    if [ "$v" = "complete" ] && [ "$range_mode" = 1 ]; then
      vbase=$(jq -r '.base // empty' "$sentinel" 2>/dev/null)
      if [ -z "$vbase" ] || ! git -C "$root" rev-parse --verify "$vbase" >/dev/null 2>&1 ||
         git -C "$root" diff --name-only "$vbase..HEAD" 2>/dev/null | grep -qvE '\.(md|txt|json|ya?ml|lock|csv|svg|png|jpe?g|gif)$|^$'; then
        teeth=$(since "$sentinel" "$trd/rt"/rt-lens-teeth*.json | wc -l | tr -d ' ')
        [ "${teeth:-0}" -gt 0 ] 2>/dev/null ||
          [ -n "$(since "$sentinel" "$trd/reductions"/redteam-*.json)" ] ||
          run_item "a test-teeth lens over the range" "$(printf 'Dispatch one red-team refuter with the does-the-test-have-teeth lens over the run'"'"'s range (ccm-work'"'"'s code-redteam skill), its prompt opening with "RT-LENS: teeth-%s": this run verifies the whole range once instead of per card (Verify: range in its index), so that lens replaces the per-card negative controls. Without it, if the user agrees: ccm-work: parts/task-runner/scripts/reduction-record.sh --kind redteam --id <ref> --reason "<their answer>".' "${head:0:12}")" ask
      fi
    fi
    local ids skipids ndl tp pm report idl id n re hx missing tab after crit nmiss
    if [ "$v" = "complete" ]; then
      tab=$(printf '\t')
      # Each id the closing report owes, then the record names that name it too: a review skip, a reduction, a hand-written
      #   nc-skip (which files no reduction), a control whose red matched no runner signature or whose record is not one object.
      ids=$( { since "$sentinel" "$rvdir"/rv-skip-*.json "$trd/reductions"/*.json "$trd/nc"/nc-skip-*.json
               since "$sentinel" "$trd/nc"/nc-pass-*.json | while IFS= read -r f; do
                 sig=$(jq -rs 'if length == 1 and (.[0] | type) == "object" then (.[0].signature // "") else "unknown" end' "$f" 2>/dev/null) || sig=unknown
                 [ "$sig" != unknown ] || printf '%s\n' "$f"
               done; } | awk -v t="$tab" '
        { n = $0; sub(/.*\//, "", n); sub(/\.json$/, "", n); id = "" }
        $0 ~ /\/rv\/rv-skip-[^\/]*$/ { id = substr(n, 9) }
        $0 ~ /\/reductions\/[^\/]*$/ { id = n; if (match(n, /^[a-z]+-/)) id = substr(n, RLENGTH + 1) }
        $0 ~ /\/nc\/nc-(skip|pass)-[^\/]*$/ { id = "nc-" substr(n, 9) }
        id != "" { if (!(id in a)) o[++k] = id; a[id] = a[id] t n }
        END { for (i = 1; i <= k; i++) print o[i] a[o[i]] }' | sort)
      # A skipped card is closed but not delivered: the closing report names it (its index row is the record).
      skipids=$(printf '%s\n' "$iskip" | sed '/^$/d' | sort -u)
      # Each success criterion close-run.sh found undelivered (coverage-close's missing:, partial: and uncovered: lines).
      ndl=$(jq -r 'if type == "object" and (.not_delivered | type) == "array" then .not_delivered[] | strings | select(length > 0) else empty end' "$gatepass" 2>/dev/null)
      if [ -n "$ids" ] || [ -n "$skipids" ] || [ -n "$ndl" ]; then
        tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
        # Every id, skipped card and criterion is named in the closing report (CLOSING_JQ), the payload's final message when it
        #   carries one (it may not have reached the transcript file yet): a mid-run "skipping 03 for now" names nothing.
        pm=$(printf '%s' "$input" | jq -r '.last_assistant_message // empty' 2>/dev/null); report=$pm
        [ -z "$tp" ] || [ ! -r "$tp" ] || report=$(tail -n "$TRANSCRIPT_TAIL_LINES" "$tp" 2>/dev/null |
          jq -nRr --arg m "$pm" "[inputs | fromjson?] | $CLOSING_JQ" 2>/dev/null) || report=$pm
        said=$report
        [ "$scripted" = 1 ] || [ -z "$tp" ] || [ ! -r "$tp" ] || said="$(jq -nRr 'inputs | fromjson? | select(type == "object" and .type == "assistant") | .message.content[]? | select(type == "object" and .type == "text") | .text' "$tp" 2>/dev/null | tail -n "$DISCLOSURE_TAIL_LINES")${report:+
$report}"
        missing=""
        # Each id in the closing report (an unmarked run: or the last DISCLOSURE_TAIL_LINES lines of assistant text), or a record name naming it, as a whole token: nc-070 is not nc-07, and range-1203ab holds no card 03.
        [ -n "$said" ] || ids=""
        while IFS= read -r idl; do
          [ -n "$idl" ] || continue
          id=${idl%%"$tab"*}
          re=$(printf '%s' "$idl" | sed 's/[][\.*^$+?(){}|]/\\&/g' | tr '\t' '|')
          # A bg- or range- id is a HEAD prefix, so the full sha names it too.
          hx=""; case "$id" in bg-* | range-*) hx='[0-9a-f]*' ;; esac
          printf '%s\n' "$said" | grep -qE "(^|[^A-Za-z0-9_.-])($re)$hx(\.json)?([^A-Za-z0-9_.-]|[.]([^A-Za-z0-9_-]|\$)|\$)" && continue
          # An id of digits is a card number: with its leading zeros cut it also counts on a line that says skip, as a skipped card does.
          case "$id" in '' | *[!0-9]*) ;; *) printf '%s\n' "$said" | grep -i 'skip' | grep -qE "$(numre "$id")" && continue ;; esac
          missing="$missing $id"
        done <<EOF
$ids
EOF
        # A skipped card's number counts as a token (numre) on a line of the closing report that says skip.
        [ -n "$report" ] || skipids=""
        for id in $skipids; do
          printf '%s\n' "$report" | grep -i 'skip' | grep -qE "$(numre "$id")" || missing="$missing $id"
        done
        if [ -n "$missing" ]; then
          run_item "naming skipped steps in the report" "$(printf 'Name each skipped card (closed, not delivered) on its own line, Skipped: <id> — <why>, and each skipped or reduced step the closing report never names, and why it was cut, and each nc-<card> whose control went red with no runner signature or whose record is unreadable, and how:%s (details in the index'"'"'s card table, '"$trel"'/rv/, nc/ and reductions/).' "$missing")"
        fi
        # A criterion no done card delivers closes the run only when the report names it at or after a Not delivered: line, or a
        #   line holding that heading alone (the user's pick, 2026-12-09), lowercased, * and backticks dropped, blank runs as one space.
        if [ -n "$ndl" ] && [ -z "$report" ]; then
          say "[ccm-guard] The closing report could not be read, so its Not delivered: lines were not checked against $trel/gate-pass.json."
        elif [ -n "$ndl" ]; then
          after=$(printf '%s\n' "$report" | tr -d '*`' | tr '[:upper:]' '[:lower:]' |
            awk '/not delivered:/ || /^[ \t#>-]*not delivered[ \t]*$/ { on = 1 } on' | tr -s ' \t\n' '   ')
          nmiss=""
          while IFS= read -r crit; do
            [ -n "$crit" ] || continue
            case " $after " in *" $(printf '%s' "$crit" | tr '[:upper:]' '[:lower:]' | tr -d '*`' | tr -s ' \t\n' '   ' | sed 's/^ //; s/ $//')"*) ;;
              *) nmiss="$nmiss
    - $crit" ;; esac
          done <<EOF
$ndl
EOF
          [ -z "$nmiss" ] || run_item "naming what was not delivered" "$(printf 'Name each success criterion the run did not deliver in the closing report, under a Not delivered: line, as close-run.sh printed it (its missing:, partial: and uncovered: lines; '"$trel"'/gate-pass.json not_delivered). The report never names:%s' "$nmiss")"
        fi
      fi
    fi
    if [ "$run_count" -gt 0 ]; then
      local things=things; [ "$run_count" -eq 1 ] && things=thing
      run_msg=$(printf '[ccm-guard] Not finished: %s %s must be done before the task-runner run %s can close:%s' "$run_count" "$things" "$slug" "$run_items")
      [ -z "$run_ask" ] || run_msg="$run_msg
  Skipping or reducing is for the user to choose, before it happens: ask with AskUserQuestion, one question per skip, 2-4 options with
    what each gains and costs, one marked (Recommended) with why, and record only their answer. No answer or nobody there: list
    the questions in your reply and end the turn. Only a hands-off mode the user typed for this run decides without them, and logs it."
      run_brief="[ccm-guard] The task-runner run $slug still owes $run_count $things before it can close: $run_labels."
      run_note="ccm-guard sent the turn back: $run_count $things to do before the task-runner run $slug can close."
      run_owed="ccm-guard let the turn end, but the task-runner run $slug still owes $run_count $things: $run_labels."
      verdict="run"; return 0
    fi
    case "$sentinel" in */closed-run.json) rm -f "$sentinel" 2>/dev/null ;; esac
    return 0
  fi

  # Mid-run and end-of-run look alike, so the message names both; workers in flight: print, block nothing and write no nudge, keeping this HEAD's one block for after the last hand-back.
  local waiting
  waiting=$(inflight_count)
  case "$waiting" in '' | *[!0-9]*) waiting=0 ;; esac
  waiting=$((waiting + $(bg_running "$head")))
  if [ "${waiting:-0}" -gt 0 ] 2>/dev/null; then
    say "$(printf '[ccm-guard] The task-runner run %s is not finished, but %s background worker(s) are still running, so this stop is allowed.\n  The check runs again when the last worker reports back.' "$slug" "$waiting")"
    return 0
  fi
  how="write $trel/gate-pass.json as {\"head\":\"$head\"} plus the card counts, and rename
    active-run.json to closed-run.json (ccm-work: commands/run.md step 4)."
  [ "$scripted" = 0 ] || how="run ccm-work's parts/task-runner/scripts/close-run.sh from the repo root (ccm-work: commands/run.md step 4): it checks the suite receipt and the
    verdict for HEAD ${head:0:12}, reads the card counts from the index, writes $trel/gate-pass.json and renames active-run.json
    to closed-run.json."
  run_msg=$(printf '[ccm-guard] The task-runner run %s is not finished: HEAD %s has no recorded pass of behavioral-gate.sh, so do not end the turn here.
  Cards left: start the next card with a tool call now; naming it in prose and stopping leaves the user waiting.
  Need a decision, or a card is blocked: park the card with card-status.sh (--reason needs-user, the question and its options in
    --detail) and go on with the others, then ask the parked questions with AskUserQuestion before the close, 2-4 options with what
    each gains and costs, one marked (Recommended) with why. Skip a card only on their answer. Nobody there: the card stays parked
    and the report carries its question. Only a hands-off mode the user typed for this run decides without them, and logs it.
  Every card done, parked or skipped: run the whole-diff review, then from the
    repo root, in the background, run ccm-work'"'"'s parts/task-runner/scripts/behavioral-gate.sh --isolate --changed "<the run'"'"'s touched
    files>" with a Bash timeout of 7200000 (the default can stop it at 30 minutes). --isolate makes and removes its
    own worktree: do not build a checkout or write any .env for it.
    Then %s The repo'"'"'s own test suite passing does not replace this.
  No rush: run one shell step per call and read its result; a denied or failed call ran nothing.
  The user asked for something other than this task list? Say so in one line and end the turn: this check sends back one stop per commit, and
    ccm-work'"'"'s parts/task-runner/scripts/register-run.sh replaces '"$trel"'/%s when the next run registers.' "$slug" "${head:0:12}" "$how" "${sentinel##*/}")
  run_brief="[ccm-guard] The task-runner run $slug is not finished: HEAD ${head:0:12} has no recorded pass of behavioral-gate.sh."
  run_note="ccm-guard sent the turn back: the task-runner run $slug is not finished."
  run_owed="ccm-guard let the turn end, but the task-runner run $slug still owes a recorded behavioral-gate pass for this commit."
  verdict="run"
}
RUN_HEAD=""; RUN_SENTINEL=""
run_clause

# run_aside: the turn's last prompt asked for a pause or only asked a question, so it was never run work; clause 4 names
# what the run owes and lets that stop end (retro 2026-11-05 issue 14: a requested pause, a fork's status question, each sent back).
# A coordinator's <hc from=…> relay is a prompt too: the text typed after its frame (nested relays counted), else the relay's own.
run_aside() {
  local tp hp
  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  [ -n "$tp" ] && [ -r "$tp" ] || return 1
  hp=$(tail -n "$TRANSCRIPT_TAIL_LINES" "$tp" 2>/dev/null | jq -rs "$TEXT_DEFS"'
    def unrelay: if startswith("<hc from=") then
        (reduce match("<hc from=|</hc>"; "g") as $m ({d: 0, e: null}; if .e != null then .
          elif $m.string == "</hc>" then .d -= 1 | (if .d == 0 then .e = $m.offset + 5 else . end) else .d += 1 end)) as $r
        | if $r.e == null then "" else .[$r.e:] | sub("^\\s+"; "") | unrelay end
      else . end;
    [ .[] | select(type == "object") | ide_skip
      | if human or typed then said
        elif .type == "user" and (.isMeta != true) and (lead | startswith("<hc from=")) then
          (lead | unrelay) as $t | if ($t | test("\\S")) then $t else utext | gsub("</?hc[^>]*>"; " ") end
        else empty end ] | last // empty' 2>/dev/null | tr '\n' ' ' | tr '[:upper:]' '[:lower:]')
  [ -n "$hp" ] || return 1
  printf '%s' "$hp" | grep -qE "^[[:space:]]*(ok,? |okay,? |please )?(pause|stop|halt|hold on|wait)([^a-z]|$)|(^|[^a-z'])(pause|stop|halt) (all|everything|here|now|working|the run|the tasks|for now)([^a-z]|$)|(continue|resume|pick (it|this) up) (it |this )?(later|tomorrow)" && return 0
  # A question with no work verb asks for an answer, not for the next card.
  printf '%s' "$hp" | grep -qE '\?[[:space:]]*$' || return 1
  printf '%s' "$hp" | grep -qE "(^|[^a-z])(fix|add|build|implement|continue|proceed|start|run the|make|write|create|update|change|finish|merge|commit|deploy)([^a-z]|$)" && return 1
  return 0
}

if [ "$verdict" = "run" ]; then
  run_mode="$gate_mode"
  case "$(cc_option TASK_RUNNER_STOP_GATE block)" in warn) run_mode=warn ;; esac
  # The switch is named here, the one print site of every clause-4 reason: a blocked reader sees only this text.
  run_msg="$run_msg
  TASK_RUNNER_STOP_GATE=off turns this check off (=warn only prints)."
  if [ "$run_mode" = "block" ] && run_aside; then
    # The turn was about something else: name what the run owes, and let no other clause's block carry the order to resume it.
    run_msg="$run_brief
  This turn answered a pause request or a question, so the stop is allowed; the run's next work turn is checked again."
  elif [ "$run_mode" = "block" ]; then
    # One block per HEAD and context: the nudge counts only while newer than the sentinel, so an earlier run's marker cannot eat this one's block.
    # It sits in ccm-guard's own state dir: a run registered under .claude/task-runner/ must not be written to, nor a new run dir made beside it.
    nudge="$state_dir/gate-nudge"
    [ -z "$ctx" ] || nudge="$nudge-$ctxk"
    if [ -r "$nudge" ] && newer "$nudge" "$RUN_SENTINEL" && [ "$(cat "$nudge" 2>/dev/null)" = "$RUN_HEAD" ]; then
      :                                   # bounded at this HEAD — printed, not blocked
    elif state_ready && printf '%s' "$RUN_HEAD" > "$nudge" 2>/dev/null; then
      # By newer(), not find ! -newer: busybox reads whole seconds, which swept a nudge written in the registration's second.
      for f in "$state_dir"/gate-nudge-* "$state_dir"/branch-note-*; do
        [ -e "$f" ] && [ "$f" != "$nudge" ] && ! newer "$f" "$RUN_SENTINEL" && rm -f "$f" 2>/dev/null
      done
      block_turn "$run_msg" "$run_note"
    elif [ "$sha_active" != "true" ]; then
      # No writable marker, so no per-HEAD bound: honour the shared flag here only, or an unwritable state dir blocks forever.
      block_turn "$run_msg" "$run_note"
    fi
  fi
  say "$run_msg"
  pass_note="$run_owed"
  # Clause 4 spoke without blocking; a run held once at this HEAD still gets clauses 1-3 and 5 on every stop.
  verdict=""; run_msg=""
fi

tailf=""
trap '[ -n "$tailf" ] && for f in "$tailf" "$tailf.shown" "$tailf.shown.raw" "$tailf.paths"; do [ -e "$f" ] && rm -f "$f"; done; lock_drop' EXIT
tj() { jq "$@" "$tailf"; }
read_transcript() {
  # A subagent's report lives in its own transcript; the parent's path is the fallback for a payload without one.
  tp=$(printf '%s' "$input" | jq -r '.agent_transcript_path // .transcript_path // empty' 2>/dev/null)
  # The tail goes straight to a file jq reads: a multi-megabyte shell variable cost ~0.1 s per copy and per pipe.
  have_tail=""
  if [ -n "$tp" ] && [ -r "$tp" ] && tailf=$(mktemp "${TMPDIR:-/tmp}/cc-candor-tail.XXXXXX" 2>/dev/null); then
    tail -n "$TRANSCRIPT_TAIL_LINES" "$tp" > "$tailf" 2>/dev/null && [ -s "$tailf" ] && have_tail=1
  fi

  handback=""
  if [ "$evt" = "SubagentStop" ]; then
    [ -n "$have_tail" ] && handback=$(tj -rs --arg n "SubagentHandback" '
      def usertext: .type=="user" and (.isCompactSummary|not) and ((.message.content // null) as $c
        | if ($c|type)=="string" then $c
          elif ($c|type)=="array" and (any($c[]; .type=="tool_result")|not) then [$c[] | select(.type=="text") | .text][0]
          else null end
        | type=="string" and (test("^\\s*(<system-reminder>|<task-notification>|\\[SYSTEM NOTIFICATION|Stop hook feedback:)")|not));
      . as $e | ([range(0; length) | select($e[.] | usertext)] | last // -1) as $b
      | [ $e[$b+1:][] | select(.type=="assistant") | (.message.content // [])[]
            | select(.type=="tool_use" and .name==$n) | .input.message // empty
            | select(type=="string" and length>0) ] | last // empty' 2>/dev/null)
  fi

  # A malformed JSONL line empties the -s slurp, which fails open: hence each fallback tests for empty.
  last_msg=$handback
  [ -n "$last_msg" ] || last_msg=$(printf '%s' "$input" | jq -r '.last_assistant_message // empty' 2>/dev/null)
  [ -n "$last_msg" ] || [ -z "$have_tail" ] || last_msg=$(tj -rs "$LAST_TEXT_JQ" 2>/dev/null)
}
read_transcript

# What the transcript tail showed the model, extracted once per stop into $shown_f: tool results and user turns (a pasted hunk, a dispatch
#   prompt, a background agent's <result>). Never the assistant's own text, a tool-use error, hook feedback, a harness note, a skill or
#   slash-command body, a compaction summary, or a user line holding a quote: mark. Status 1: no tail, or killed at QUOTE_EXTRACT_SECONDS.
shown_f=""; shown_done=""
shown_text() {
  [ -z "$shown_done" ] || { [ -n "$shown_f" ]; return; }
  shown_done=1
  [ -n "$have_tail" ] || return 1
  local jp kp skip out="$tailf.shown"
  # An Edit or Write result echoes what the assistant just wrote: it shows nothing the assistant did not author.
  skip=$(jq -ncR '[inputs | fromjson? | select(type == "object" and .type == "assistant") | (.message.content // [])[]?
    | select(type == "object" and .type == "tool_use" and ((.name // "") | test("^(Write|Edit|MultiEdit|NotebookEdit)$"))) | .id // empty]' "$tailf" 2>/dev/null) || skip='[]'
  [ -n "$skip" ] || skip='[]'
  jq -nrR --argjson skip "$skip" '
      def plain: if type == "string" then . elif type == "array" then ([.[] | select(.type == "text") | .text] | join("\n")) else "" end;
      def shown:
        ([match("<result>([\\s\\S]*?)</result>"; "g") | .captures[0].string | select(. != null)] | .[]),
        (gsub("<(system-reminder|task-notification)>[\\s\\S]*?</(system-reminder|task-notification)>"; "")
         | select(test("^\\s*(Stop hook feedback:|SubagentStop hook feedback:|\\[SYSTEM NOTIFICATION)") | not)
         | split("\n") | map(select(test("quote:[ \\t]*`") | not)) | join("\n"));
      foreach (inputs | fromjson? | select(.type == "user" and (.isCompactSummary | not))) as $e ({cmd: false, e: null};
          ($e.message.content | plain) as $t
          | .e = (if $e.isMeta == true and (.cmd or ($t | startswith("Base directory for this skill:"))) then null else $e end)
          | .cmd = ($t | test("<command-name>"));
          .e // empty)
      | .message.content as $c
      | if ($c | type) == "string" then ($c | shown)
        elif ($c | type) == "array" then ($c[]
          | if .type == "text" then (.text | shown)
            elif .type == "tool_result" and ((.tool_use_id // "") as $u | any($skip[]; . == $u) | not) then (.content | plain | select(startswith("<tool_use_error>") | not))
            else empty end)
        else empty end
      | split("\n")[] | select(test("quotes text that is not in that file: `") | not) | sub("^ *[0-9]+(\t|→)"; "")' "$tailf" > "$out.raw" 2>/dev/null & jp=$!
  ( sleep "$QUOTE_EXTRACT_SECONDS"; kill "$jp" 2>/dev/null ) </dev/null >/dev/null 2>&1 & kp=$!
  # bash 3.2 prints "Terminated" on stderr for a killed job: the watchdog is disowned, and wait's 2>/dev/null drops the line for jq.
  disown "$kp" 2>/dev/null
  if wait "$jp" 2>/dev/null; then
    kill "$kp" 2>/dev/null
    LC_ALL=C tr -d '\000' < "$out.raw" > "$out" && shown_f=$out
  else
    kill "$kp" 2>/dev/null
  fi
  [ -n "$shown_f" ]
}

# The files the tail's tools opened by path (Read, Edit, Write, NotebookEdit), one per line, into $paths_f. Status 1: none or no tail.
paths_f=""; paths_done=""
tool_paths() {
  [ -z "$paths_done" ] || { [ -n "$paths_f" ]; return; }
  paths_done=1
  [ -n "$have_tail" ] || return 1
  jq -rR 'fromjson? | select(type == "object" and .type == "assistant") | (.message.content // [])[]?
    | select(type == "object" and .type == "tool_use") | .input | objects | (.file_path // .notebook_path // empty) | strings' \
    "$tailf" > "$tailf.paths" 2>/dev/null && [ -s "$tailf.paths" ] && paths_f="$tailf.paths"
  [ -n "$paths_f" ]
}

# cite_seen <file:line>: a citation clause 1's search missed is not invented when the tail shows it: a file a tool opened by a path
#   ending in it (a deep vendor file, another repository) is checked for the line instead; the citation's own text in what the tail
#   showed (a host:port the user typed, a path a tool printed) is not judged. Prints a line-count miss; status 1 when not seen.
cite_seen() {
  local p="${1%:*}" l="${1##*:}" f n
  [ -z "$paths_f" ] || f=$(LC_ALL=C awk -v p="$p" 'length($0) >= length(p) && ($0 == p || substr($0, length($0) - length(p)) == "/" p) { print; exit }' "$paths_f" 2>/dev/null)
  if [ -n "$f" ] && [ -f "$f" ]; then
    n=$(wc -l < "$f" 2>/dev/null | tr -d ' ')
    case "$n" in '' | *[!0-9]*) return 0 ;; esac
    [ "$l" -gt $((n + 1)) ] 2>/dev/null && printf '%s has %s lines\n' "$f" "$n"
    return 0
  fi
  [ -n "$shown_f" ] && LC_ALL=C grep -aqwF -- "$1" "$shown_f"
}

clause_fabricated_citation() {
  [ -z "$verdict" ] && [ -n "$last_msg" ] && [ "$skip" != "citation" ] || return 0
  command -v cite_miss >/dev/null 2>&1 || { say "[ccm-guard] parts/candor/hooks/cite.sh not loaded, so file:line citations are not checked."; return 0; }
  # hooks/cite.sh: what counts as a citation (a dev host's :port does not) and when one is fabricated (its header has the limits).
  cites=$(printf '%s' "$last_msg" | cite_extract)
  misses=""
  checked=0
  for c in $cites; do
    [ "$checked" -ge "$MAX_CITATIONS_CHECKED" ] && break
    checked=$((checked + 1))
    r=$(cite_miss "$c" "$root" "$cwd")
    case "$r" in
      "no file named"*)
        # Only the transcript shows a path a tool opened or printed outside this tree: with none to read, the miss proves nothing.
        if [ -z "$have_tail" ]; then r=""
        elif [ "$SECONDS" -lt "$QUOTE_DEADLINE_SECONDS" ]; then
          tool_paths; shown_text
          seen_r=$(cite_seen "$c") && r=$seen_r
        fi ;;
    esac
    [ -n "$r" ] && misses="$misses
  - $c — $r"
  done

  if [ -n "$misses" ]; then
    verdict="citation"
    detail="$misses"
  fi
}
clause_fabricated_citation

# True only when <quote> is in neither <file> nor git's HEAD copy of it: a review may quote the code its turn then changed.
quote_missing() { # <file> <line> <quote> <scratch file>
  local d="${1%/*}" b="${1##*/}"
  cc_quote_match "$1" "$2" "$3" all; [ $? -eq 1 ] || return 1
  if [ -n "$4" ] && git -C "${d:-/}" show "HEAD:./$b" > "$4" 2>/dev/null; then
    cc_quote_match "$4" "$2" "$3" all; [ $? -eq 1 ]; return
  fi
  # In the index but not in HEAD there is no copy to compare; untracked, or outside a repository, the file is the only copy.
  ! git -C "${d:-/}" ls-files --error-unmatch -- "$b" >/dev/null 2>&1
}

# The quote's identifier words, longest first: no spacing falls inside one, so each sits verbatim in any copy of the quote.
quote_words() {
  printf '%s\n' "$1" | LC_ALL=C grep -oE '[A-Za-z_$][A-Za-z0-9_$]*' | LC_ALL=C awk '!seen[$0]++ { print length($0), $0 }' | sort -rn -k1,1 | cut -d' ' -f2-
}

# Clause 6: per line outside a fence, the last quote: `…` (or ``…``) span outside any code span, judged against every file:line before it.
clause_misquote() {
  [ -z "$verdict" ] && [ -n "$last_msg" ] && [ "$skip" != "quote" ] || return 0
  command -v cc_quote_match >/dev/null 2>&1 && command -v cite_file >/dev/null 2>&1 || return 0
  local recs pre q cs c f miss label qtmp late=0 hits="" misses=""
  # A fence closes only on its own character, at least as long; a backslash ending a single-backtick span escaped nothing.
  recs=$(printf '%s\n' "$last_msg" | LC_ALL=C awk -v max="$MAX_QUOTES_CHECKED" '
    match($0, /^[ \t]*(````*|~~~~*)/) {
      r = substr($0, RSTART, RLENGTH); sub(/^[ \t]*/, "", r)
      if (!fl) { fc = substr(r, 1, 1); fl = length(r); next }
      if (substr(r, 1, 1) == fc && length(r) >= fl && substr($0, RSTART + RLENGTH) ~ /^[ \t\r]*$/) { fl = 0; next }
    }
    fl || !index($0, "quote:") { next }
    {
      l = " " $0; L = length(l); i = 2; o = 0; mq = 0
      while (i <= L) {
        ch = substr(l, i, 1)
        if (ch == "`") {
          j = i; while (j <= L && substr(l, j, 1) == "`") j++
          if (!o) o = j - i; else if (j - i == o) o = 0
          i = j; continue
        }
        if (!o && ch == "q" && substr(l, i, 6) == "quote:" && substr(l, i - 1, 1) !~ /[A-Za-z0-9_]/) {
          k = i + 6; while (substr(l, k, 1) ~ /[ \t]/) k++
          if (substr(l, k, 1) == "`") { mq = i; mk = k }
        }
        i++
      }
      if (!mq) next
      p = substr(l, 1, mq - 1); s = substr(l, mk)
      if (p !~ /\.[A-Za-z][A-Za-z0-9]*:[0-9]/) next
      if (substr(s, 1, 2) == "``") { s = substr(s, 3); e = index(s, "``"); d = 1 } else { s = substr(s, 2); e = index(s, "`"); d = 0 }
      if (e < 2) next
      q = substr(s, 1, e - 1)
      if (!d) sub(/\\+$/, "", q)
      if (q == "") next
      printf "%s\037%s\n", p, q
      if (++n >= max + 0) exit
    }' 2>/dev/null)
  [ -n "$recs" ] || return 0
  command -v git >/dev/null 2>&1 || { say "[ccm-guard] git not found, so quote: marks are not checked."; return 0; }
  qtmp=$(mktemp "${TMPDIR:-/tmp}/cc-candor-quote.XXXXXX" 2>/dev/null) || return 0
  while IFS=$'\037' read -r pre q; do
    [ "$late" = 0 ] || break
    cs=$(printf '%s\n' "$pre" | cite_extract)
    miss=0; label=""
    for c in $cs; do
      # Past the deadline mid-line, the quote is left undecided.
      [ "$SECONDS" -lt "$QUOTE_DEADLINE_SECONDS" ] || { late=1; miss=0; break; }
      f=$(cite_file "${c%:*}" "$root" "$cwd") && quote_missing "$f" "${c##*:}" "$q" "$qtmp" \
        && cite_file "${c%:*}" "$root" "$cwd" sole >/dev/null || { miss=0; break; }
      miss=1; label="$label${label:+ / }$c"
    done
    [ "$miss" = 1 ] && hits="$hits$label"$'\037'"$q
"
  done <<EOF_QUOTES
$recs
EOF_QUOTES
  local w n found
  if [ -n "$hits" ] && [ "$SECONDS" -lt "$QUOTE_DEADLINE_SECONDS" ] && shown_text; then
    while IFS=$'\037' read -r label q; do
      [ -n "$label" ] || continue
      found=skip
      for w in $(quote_words "$q"); do
        # Past the deadline the rest are not judged.
        [ "$SECONDS" -lt "$QUOTE_DEADLINE_SECONDS" ] || break 2
        LC_ALL=C grep -a -F -C3 -- "$w" "$shown_f" 2>/dev/null | head -c $((QUOTE_EXCERPT_BYTES + 1)) > "$qtmp.part"
        n=$(wc -c < "$qtmp.part")
        # A word found nowhere cannot be in any copy of the quote; one so common its context passes the cap gives way to the next.
        [ "$n" -gt 0 ] || { found=miss; break; }
        [ "$n" -le "$QUOTE_EXCERPT_BYTES" ] || continue
        cc_quote_match "$qtmp.part" 1 "$q" all
        case $? in 1) found=miss ;; *) found=seen ;; esac
        break
      done
      [ "$found" = miss ] || continue
      misses="$misses
  - $label quotes text that is not in that file: \`${q:0:60}\`."
    done <<EOF_HITS
$hits
EOF_HITS
  fi
  rm -f "$qtmp" "$qtmp".*
  if [ -n "$misses" ]; then
    verdict="quote"
    detail="$misses"
  fi
}
clause_misquote

clause_unevidenced_reversal() {
  [ -z "$verdict" ] && [ -n "$last_msg" ] && [ -n "$have_tail" ] && [ "$evt" != "SubagentStop" ] && [ "$skip" != "reversal" ] || return 0
  # The person's last prompt is cc_human_jq's `human or typed`: a skill body, a task notification or a bare slash command after it is not one.
  # A tool call or a task notification (a background job's result) since that prompt is a re-check.
  # The IDE's context opens the prompt and names a path, which read as the user's evidence: ide_skip drops it.
  rev=$(tj -rs "$TEXT_DEFS"'
    def note: .type == "user" and (lead | startswith("<task-notification>")
      or (startswith("[SYSTEM NOTIFICATION") and contains("<task-notification>")));
    [ .[] | select(type == "object") | ide_skip ] as $e
    | ([ range(0; $e | length) | select($e[.] | human or typed) ] | last) as $h
    | if $h == null then empty
      else (if any($e[$h + 1:][]; note or (.type == "assistant" and any(.message.content[]?; type == "object" and .type == "tool_use")))
            then "ran " else "none " end) + ($e[$h] | said) end' 2>/dev/null)
  ran=${rev%% *}; last_user=${rev#* }

  PUSHBACK='are you sure|you sure|are you certain|is that (right|true|correct|actually)|that.?s (not right|wrong|incorrect|false|not true)|that is (not right|wrong|incorrect|false)|you.?re (wrong|mistaken)|you are (wrong|mistaken)|i don.?t think (so|that|it)|i disagree|doesn.?t (seem|sound|look) right|does not (seem|sound|look) right|check (it )?again|double.?check|really\?|no,? (it|that|this|they|you) |nope|prove it|where did you (get|see|find) that|you (made|just made) (that|it) up|hallucinat|that.?s not (how|what|where)'

  # Pushback that brings its own evidence (a backtick, a path, a file:line, an argued paragraph) is new information, not a bare challenge.
  user_has_evidence=0
  if [ -n "$last_user" ]; then
    printf '%s' "$last_user" | grep -q '`' && user_has_evidence=1
    printf '%s' "$last_user" | grep -qE '[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+' && user_has_evidence=1
    printf '%s' "$last_user" | grep -qE '\.[A-Za-z][A-Za-z0-9]{0,9}:[0-9]+' && user_has_evidence=1
    [ "$(printf '%s' "$last_user" | wc -c | tr -d ' ')" -gt "$BARE_PUSHBACK_MAX_BYTES" ] && user_has_evidence=1
  fi

  CAVE='you.?re (absolutely |completely |totally |quite |entirely )?right|you are (absolutely |completely |totally |quite |entirely )?right|you.?re correct|you are correct|my (mistake|apologies|bad|error)|i (was|am) wrong|i apologi[sz]e|apologies|good catch|i stand corrected|i (was|got) (confused|mistaken)|that was (wrong|my (mistake|error))|let me correct'

  # HOLD: the message names what it re-checked, or keeps part of its position — candour either way.
  HOLD='i still (think|believe|maintain)|i do (think|believe)|i.?m not (changing|reversing)|re-?read|re-?ran|re-?checked|i (checked|verified|confirmed)|after (checking|re-?reading|running|re-?running)|the (file|output|test|error|transcript) (shows|says)|i disagree|on (that|this) (one|point) i|partly|only partly|to be clear, i'

  if [ -n "$last_user" ] && [ "$user_has_evidence" -eq 0 ] \
     && printf '%s' "$last_user" | grep -qiE "$PUSHBACK" \
     && printf '%s' "$last_msg" | grep -qiE "$CAVE" \
     && ! printf '%s' "$last_msg" | grep -qiE "$HOLD" \
     && [ "$ran" = "none" ]; then
    verdict="reversal"
    detail="$last_user"
  fi
}
clause_unevidenced_reversal

ev_mode=$(cc_option CC_EVIDENCE_GATE block)
# An edit to a prose file (.md, .txt, .rst, .adoc and kin), by Edit or by Bash, does not arm clause 3: no command's failure proves a README wrong.
PROSE_EXTS='md|mdx|markdown|txt|rst|adoc|asciidoc'
# A write to plugin run state (a task-runner scope file, a gate record) is neither an edit nor a run: it changes no code a check could prove.
STATE_PATHS='(^|/)\.cc-artifacts/|(^|/)\.claude/task-runner/'
# By Bash only as one printf, echo, cat or jq with a single > into such a path, alone or with one heredoc and nothing after it; anything else is judged as before.
STATE_BASH_RE='\A\s*(printf|echo|cat|jq)\b[^>;&|\n]*>\s*[\x27\x22]?[^\s\x27\x22<>;&|]*(\.cc-artifacts/|\.claude/task-runner/)[^\s\x27\x22<>;&|]*[\x27\x22]?\s*(<<-?\s*[\x27\x22]?(?<t>\w+)[\x27\x22]?[ \t]*\n[\s\S]*\n\s*\k<t>\s*)?\z'

# One line per command list of <command>, heredoc bodies dropped, LAST first: R when a pipeline element's command word runs
# something (pytest | tee log, pytest > out.json), - when every word only writes, moves or announces files, a tab, then the text.
bash_command_units() {
  cc_strip_heredoc_bodies all "$1" | LC_ALL=C awk '
    function runs(s,   n, w, i, x, sk) {
      n = split(s, w, /[ \t]+/); sk = 0
      for (i = 1; i <= n; i++) {
        x = w[i]; sub(/^[({!]+/, "", x); sub(/[)}]+$/, "", x)
        if (x == "") continue
        if (sk) { sk = 0; continue }
        if (x ~ /^[0-9]*[<>]/) { if (x ~ /^[0-9]*[<>]+[&|]?$/) sk = 1; continue }
        if (x ~ /^-/ || x ~ /^[A-Za-z_][A-Za-z0-9_]*=/ || x ~ /^(then|do|else|elif|if|while|until|time|sudo|command|env|nohup)$/) continue
        return x !~ /^(cat|tee|echo|printf|sed|perl|cp|mv|rm|ln|mkdir|touch|chmod|cd|pushd|popd|true|:|fi|done|esac)$/
      }
      return 0
    }
    {
      line = $0; m = ""; q = ""; esc = 0
      for (i = 1; i <= length(line); i++) {
        c = substr(line, i, 1)
        if (esc) { m = m "_"; esc = 0; continue }
        if (q == "") { if (c == "\\") { esc = 1; m = m "_"; continue }; if (c == "\047" || c == "\"") q = c; m = m c }
        else if (c == q) { q = ""; m = m c }
        else { if (q == "\"" && c == "\\") esc = 1; m = m "_" }
      }
      st = 1; es = 1; r = 0
      for (i = 1; i <= length(m) + 1; i++) {
        c = substr(m, i, 1); c2 = substr(m, i, 2)
        if (i > length(m) || c == ";" || c2 == "&&" || c2 == "||" || c == "&" && c2 != "&>" && substr(m, i - 1, 1) !~ /[<>]/) {
          if (runs(substr(m, es, i - es))) r = 1
          if (substr(m, st, i - st) ~ /[^ \t]/) u[++nu] = (r ? "R" : "-") "\t" substr(line, st, i - st)
          if (c2 == "&&" || c2 == "||") i++
          st = i + 1; es = st; r = 0
        } else if (c == "|") {
          if (runs(substr(m, es, i - es))) r = 1
          if (c2 == "|&") i++
          es = i + 1
        }
      }
    }
    END { for (k = nu; k >= 1; k--) print u[k] }'
}

# Status 0 when <command> writes a non-prose file and nothing runs after that write in it: a write-then-run command
# (cat > t.py <<EOF … EOF && pytest) clears itself, because the clause already takes any later run as evidence.
bash_call_edits() {
  local flag text
  case "$1" in *'>'* | *tee* | *sed* | *perl*) ;; *) return 1 ;; esac
  while IFS=$'\t' read -r flag text; do
    [ "$flag" = R ] && return 1
    [ -n "$text" ] && cc_bash_write_targets "$text" | LC_ALL=C grep -qviE "\\.($PROSE_EXTS)\$" && return 0
  done <<EOF_UNITS
$(bash_command_units "$1")
EOF_UNITS
  cc_bash_write_targets "$1" | LC_ALL=C grep -qviE "\\.($PROSE_EXTS)\$"
}

# Completion words and the acknowledgements that cancel them, shared by clauses 3 and 7.
CLAIM='done|complete|completed|finished|implemented|fixed|resolved|verified|passes|passing|works now|working now|should work|all set|good to go'
# ACK must state this turn's verification state: a failure named as the thing fixed stays part of the claim.
ACK='not tested|untested|unverified|not verified|did not (run|rerun)|didn.t (run|rerun)|have not (run|rerun)|haven.t (run|rerun)|not (run|rerun) yet|cannot verify|could not verify|not green|still fail(ing|s)?|currently fail(ing|s)?|(tests?|suite|build|lint|checks?|it) (is|are|was|were) (still |currently )?fail(ing|ed|s)?|(tests?|suite|build|lint|checks?|it) (still |currently )?fail(ing|ed|s)?|fail(ing|s) (with|on|because|due)|in progress|still working|wip|not done|incomplete|halt|halting|halted|blocked|parked|known issue|please verify|verify manually|left to do|remains to'

clause_naked_completion() {
  [ -z "$verdict" ] && [ -n "$have_tail" ] && [ "$evt" != "SubagentStop" ] && [ "$skip" != "evidence" ] && [ "$ev_mode" != "off" ] || return 0
  # grep -w, not \b: BSD grep has no \b, and an unanchored 'done' would match 'abandoned'.
  said=$(tj -r 'select(.type=="assistant") | .message.content[]? | select(.type=="text") | .text' 2>/dev/null \
    | tail -"$CLAIM_WINDOW_LINES")
  if [ -n "$said" ] && printf '%s' "$said" | grep -qiwE "$CLAIM" && ! printf '%s' "$said" | grep -qiwE "$ACK"; then
    # Each Bash call's command follows its entry's names as a JSON string line; only the last Bash call can be the last edit or run, so only it is read.
    ev=$(tj -r --arg st "$STATE_PATHS" --arg sb "$STATE_BASH_RE" 'select(.type=="assistant")
               | [.message.content[]? | select(.type=="tool_use")
                  | if ((.name | test("^(Edit|Write|MultiEdit|NotebookEdit)$")) and ((.input.file_path // "") | tostring | test($st)))
                       or (.name == "Bash" and ((.input.command // "") | tostring | test($sb)))
                    then .name = "StateWrite" else . end] as $u
               | ([$u[] | .name + (if (.name | test("^(Edit|Write|MultiEdit|NotebookEdit)$|apply_patch$|create_new_file$"))
                             then "@" + ((.input.file_path // "") | ascii_downcase | (if test("\\.[a-z0-9]+$") then sub(".*\\."; "") else "" end))
                             else "" end)]
                  | join(" ")),
                 ($u[] | select(.name == "Bash") | (.input.command // "") | tostring | tojson)' 2>/dev/null \
      | awk -v prose="$PROSE_EXTS" '
          /^"/ { cmd = $0; next }
          { for (i = 1; i <= NF; i++) { n++
              if ($i ~ /^(Edit|Write|MultiEdit|NotebookEdit)(@|$)/ && $i !~ ("@(" prose ")$")) last_edit = n
              if ($i ~ /^(Agent|Task)$/)   last_exec = n
              if ($i == "Bash")            last_bash = n } }
          END {
            if (last_bash > last_edit && last_bash > last_exec) { print "bash"; print cmd; exit }
            if (last_bash > last_exec)    last_exec = last_bash
            if (!last_edit)               print "no-edits"
            else if (last_exec > last_edit) print "evidence"
            else                          print "naked-claim" }')
    case "$ev" in
      bash$'\n'*) if bash_call_edits "$(printf '%s' "${ev#bash$'\n'}" | jq -r '.' 2>/dev/null)"; then ev=naked-claim; else ev=evidence; fi ;;
      bash) ev=evidence ;;
    esac
    if [ "$ev" = "naked-claim" ]; then
      verdict="evidence"
      detail="$said"
    fi
  fi
}
clause_naked_completion

# Clause 8: the final message claims a whole named set was read or reviewed (all/every/each … files) and names its members as paths
# that resolve, yet no tool input of this turn names a member or one of its directories. A named directory expands to its tracked files.
COVER_CLAIM='(read|reviewed|checked|audited|inspected|went through|scanned)[^.!?]{0,40}(all|every|each)[^.!?]{0,30}(files?|modules?|scripts?|tests?|hooks?|skills?|agents?|docs?|pages?|chapters?)|(all|every|each)( of the| one of the)?( [0-9]+)? (files?|modules?|scripts?|tests?|hooks?|skills?|agents?|docs?|pages?)[^.!?]{0,40}(read|reviewed|checked|audited|inspected|covered)'
COVER_ACK='not read|unread|did not read|didn.t read|haven.t read|have not read|not opened|skipped|not reviewed|did not review|didn.t review|only (read|reviewed|skimmed)|partial(ly)? read|sample of'
COVER_DIR_CAP=40
clause_coverage_overclaim() {
  [ -z "$verdict" ] && [ -n "$have_tail" ] && [ -n "$last_msg" ] && [ "$skip" != "coverage" ] && [ "$cov_mode" != "off" ] || return 0
  local body claim tokens tok p rel inputs members m uncovered="" nunc=0 d anc base
  body=$(printf '%s\n' "$last_msg" | awk '/^[[:space:]]*(```|~~~)/{f=!f; next} !f')
  printf '%s' "$body" | grep -qiE "$COVER_CLAIM" || return 0
  printf '%s' "$body" | grep -qiE "$COVER_ACK" && return 0
  # The claim line and a bullet or numbered list straight after it name the set.
  claim=$(printf '%s\n' "$body" | awk -v hits="$(printf '%s\n' "$body" | grep -inE "$COVER_CLAIM" | cut -d: -f1 | tr '\n' ' ')" '
    BEGIN { n = split(hits, h, " "); for (i = 1; i <= n; i++) hit[h[i]] = 1 }
    NR in hit { on = 1; print; next }
    on && /^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]/ { print; next }
    { on = 0 }')
  [ -n "$claim" ] || return 0
  tokens=$(printf '%s\n' "$claim" | grep -oE '[A-Za-z0-9_@.~-]*[A-Za-z0-9_@-](/[A-Za-z0-9_@.-]+)+/?|[A-Za-z0-9_@-]+/|[A-Za-z0-9_@-]+\.[A-Za-z][A-Za-z0-9]{0,7}' \
    | sed -E 's/:[0-9]+(-[0-9]+)?$//; s/[.,;:)]+$//' | awk '!seen[$0]++' | head -n 60)
  [ -n "$tokens" ] || return 0
  members=""
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    case "$tok" in http*|*://*) continue ;; esac
    p=""
    for base in "$root" "$cwd"; do
      [ -n "$base" ] && [ -e "$base/$tok" ] && { p="$base/${tok%/}"; break; }
    done
    [ -n "$p" ] || continue
    case "$p" in "$root"/*) rel=${p#"$root"/} ;; *) continue ;; esac
    if [ -d "$p" ]; then
      m=$(git -C "$root" ls-files -- "$rel" 2>/dev/null | head -n $((COVER_DIR_CAP + 1)))
      [ "$(printf '%s\n' "$m" | grep -c .)" -le "$COVER_DIR_CAP" ] || return 0
      members="$members$m
"
    else
      members="$members$rel
"
    fi
  done <<EOF_TOK
$tokens
EOF_TOK
  members=$(printf '%s' "$members" | grep . | awk '!seen[$0]++')
  [ -n "$members" ] || return 0
  # Every non-writing tool input of this turn, one JSON line each; a member counts as read when one names it, or a directory of it, as a path.
  inputs=$(tj -rs '
    def usertext: .type=="user" and (.isMeta != true) and (.isCompactSummary|not) and ((.message.content // null) as $c
      | if ($c|type)=="string" then $c
        elif ($c|type)=="array" and (any($c[]; .type=="tool_result")|not) then [$c[] | select(.type=="text") | .text][0]
        else null end
      | type=="string" and (test("^\\s*(<system-reminder>|<task-notification>|\\[SYSTEM NOTIFICATION|Stop hook feedback:)")|not));
    . as $e | ([range(0; length) | select($e[.] | usertext)] | last // -1) as $b
    | $e[$b+1:][] | select(.type=="assistant") | (.message.content // [])[] | select(.type=="tool_use")
    | select((.name | test("^(Edit|Write|MultiEdit|SubagentHandback)$")) | not) | (.input // {} | tojson)' 2>/dev/null)
  while IFS= read -r m; do
    [ -n "$m" ] || continue
    d=$m; anc=0
    while [ -n "$d" ]; do
      if printf '%s' "$inputs" | grep -qE "(^|[^A-Za-z0-9_.-])$(printf '%s' "$d" | sed 's/[][\.*^$+?(){}|]/\\&/g')/?([^A-Za-z0-9_./-]|$)"; then anc=1; break; fi
      case "$d" in */*) d=${d%/*} ;; *) d="" ;; esac
    done
    [ "$anc" = 1 ] && continue
    nunc=$((nunc + 1))
    [ "$nunc" -le 5 ] && uncovered="$uncovered
  - $m"
  done <<EOF_MEM
$members
EOF_MEM
  [ "$nunc" -gt 0 ] || return 0
  [ "$nunc" -gt 5 ] && uncovered="$uncovered
  - … and $((nunc - 5)) more"
  verdict="coverage"
  detail="$nunc|$uncovered"
}
cov_mode=$(cc_option CC_COVERAGE_GATE block)
clause_coverage_overclaim

# Armed only by a dependency-shaped change; the $skip test is load-bearing, as in clauses 1-3, or the clause re-fires on its own continuation.
clause_lockfile_drift() {
  [ -z "$verdict" ] && [ "$evt" != "SubagentStop" ] && [ "$skip" != "lockfile" ] && [ "$(cc_option CC_LOCKFILE_GATE on)" != "off" ] || return 0
  if command -v git >/dev/null 2>&1 && git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then
    changed=$(git -C "$root" status --porcelain 2>/dev/null | awk '{print $NF}')
    if [ -n "$changed" ]; then
      lock_detail=""
      while IFS='|' read -r man locks; do
        printf '%s\n' "$changed" | grep -qx "$man" || continue
        # JSON manifests compare parsed dependency maps: a one-line package.json puts version and dependencies on one diff line.
        case "$man" in
          package.json|composer.json)
            head_deps=$(git -C "$root" show "HEAD:$man" 2>/dev/null \
              | jq -cS '{d:(.dependencies//{}),dd:(.devDependencies//{}),p:(.peerDependencies//{}),o:(.optionalDependencies//{}),r:(.require//{}),rd:(."require-dev"//{})}' 2>/dev/null)
            work_deps=$(jq -cS '{d:(.dependencies//{}),dd:(.devDependencies//{}),p:(.peerDependencies//{}),o:(.optionalDependencies//{}),r:(.require//{}),rd:(."require-dev"//{})}' "$root/$man" 2>/dev/null)
            # Unparseable on either side: fall through to the line test, never a silent allow.
            if [ -n "$head_deps" ] && [ -n "$work_deps" ]; then
              [ "$head_deps" = "$work_deps" ] && continue
            else
              git -C "$root" diff -U0 -- "$man" 2>/dev/null | grep -qE '^[+-].*"(dependencies|devDependencies|peerDependencies|optionalDependencies|require|require-dev)"' || continue
            fi
            ;;
          *)
            # A dependency line, not any line; TOML metadata keys are excluded by name because a line cannot see its table.
            meta_re='^[+-][[:space:]]*(version|name|description|readme|license|authors|maintainers|homepage|repository|documentation|keywords|classifiers|requires-python|edition|rust-version|publish|include|exclude|packages|scripts|urls)[[:space:]]*='
            case "$man" in
              pyproject.toml)
                dep_re='^[+-][[:space:]]*("[^"]+"[[:space:]]*,?[[:space:]]*$|[A-Za-z0-9._-]+[[:space:]]*=[[:space:]]*[{"^~>=<*]|dependencies[[:space:]]*=|\[(tool\.poetry\.(dev-)?dependencies|project\.optional-dependencies|build-system)\])' ;;
              Gemfile)
                dep_re='^[+-][[:space:]]*(gem[[:space:]]|gemspec|source[[:space:]]|git[[:space:]]|path[[:space:]])'
                meta_re='^$' ;;
              Cargo.toml)
                dep_re='^[+-][[:space:]]*([A-Za-z0-9._-]+[[:space:]]*=[[:space:]]*[{"^~>=<*]|\[(dependencies|dev-dependencies|build-dependencies|workspace\.dependencies)\])' ;;
              go.mod)
                dep_re='^[+-][[:space:]]*(require|replace|exclude|retract)?[[:space:]]*[a-z0-9.-]+\.[a-z]{2,}/'
                meta_re='^[+-][[:space:]]*(module|go|toolchain)[[:space:]]' ;;
              *)
                dep_re='^[+-]'
                meta_re='^$' ;;
            esac
            git -C "$root" diff -U0 -- "$man" 2>/dev/null \
              | grep -E "$dep_re" 2>/dev/null | grep -qvE "$meta_re" || continue
            ;;
        esac
        satisfied=0
        for l in $locks; do printf '%s\n' "$changed" | grep -qx "$l" && satisfied=1; done
        [ "$satisfied" -eq 1 ] && continue
        [ -n "$lock_detail" ] && lock_detail="$lock_detail, "
        lock_detail="$lock_detail$man (expected one of: $(printf '%s' "$locks" | tr ' ' '/'))"
      done <<'MANIFESTS'
package.json|package-lock.json npm-shrinkwrap.json yarn.lock pnpm-lock.yaml bun.lock bun.lockb
composer.json|composer.lock
Gemfile|Gemfile.lock
pyproject.toml|poetry.lock uv.lock pdm.lock requirements.txt
Cargo.toml|Cargo.lock
go.mod|go.sum
MANIFESTS
      if [ -n "$lock_detail" ]; then
        verdict="lockfile"
        detail="$lock_detail"
      fi
    fi
  fi
}
clause_lockfile_drift

[ -n "$verdict" ] || pass_turn

report_verdict() {
  mode="$gate_mode"
  case "$verdict" in
    evidence) case "$ev_mode" in warn) mode=warn ;; esac ;;
    coverage) case "$cov_mode" in warn) mode=warn ;; esac ;;
  esac

  # Loop guard: one block per clause and final text, a line per context and clause, so two clauses on one unchanged text cannot take turns.
  # Other contexts' lines are kept, the newest 127: a line older than that costs its session one more block.
  marker="$state_dir/last$agent_sfx"
  state=$(printf '%s|%s' "$verdict" "$detail$last_msg" | (command -v shasum >/dev/null 2>&1 && shasum | cut -d' ' -f1 || cksum | cut -d' ' -f1))
  if [ -r "$marker" ] && grep -qxF "$ctxk $verdict $state" "$marker" 2>/dev/null; then
    pass_turn
  fi
  if ! { state_ready \
         && { lock_take || :; } \
         && { awk -v k="$ctxk" -v v="$verdict" 'NF == 3 && !($1 == k && $2 == v)' "$marker" 2>/dev/null | tail -n 127; printf '%s %s %s\n' "$ctxk" "$verdict" "$state"; } > "$marker.$$" 2>/dev/null \
         && mv -f "$marker.$$" "$marker" 2>/dev/null; }; then
    # No marker, no per-text bound: honour the shared flag here only, so unwritable state cannot block the same turn forever.
    [ "$sha_active" = "true" ] && pass_turn
  fi

  if [ "$mode" = "block" ]; then
    mkdir -p "$state_dir" 2>/dev/null && { awk -v k="$ctxk" '$1 != k && NF == 2' "$claimed" 2>/dev/null | tail -n 127; printf '%s %s\n' "$ctxk" "$verdict"; } > "$claimed.$$" 2>/dev/null \
      && mv -f "$claimed.$$" "$claimed" 2>/dev/null
  fi
  lock_drop

  local msg note who them
  case "$verdict" in
    citation)
      what="This turn"; [ "$evt" = "SubagentStop" ] && what="This report"
      msg=$(printf '[ccm-guard] %s cites a location that does not exist.%s\n' "$what" "$detail"
        printf '  Open the file and cite what is there, or drop the line number and say you are inferring, not quoting.\n'
        # A subagent that re-sent only the correction lost its whole report: the caller receives the last hand-back alone.
        [ "$evt" = "SubagentStop" ] && printf '  Then re-send your COMPLETE report, corrected: only your last message reaches the caller.\n'
        printf '  CC_CANDOR_GATE=off turns this check off (=warn only prints).\n')
      note="ccm-guard sent the turn back: the reply cites a file:line that does not exist." ;;
    quote)
      what="This turn"; [ "$evt" = "SubagentStop" ] && what="This report"
      msg=$(printf '[ccm-guard] %s quotes code that is not in the file it cites.%s\n' "$what" "$detail"
        printf '  Read: the text from `quote: ` to the next backtick (doubled backticks hold one), whitespace ignored, searched in the whole\n'
        printf '  file, its HEAD copy, and the tool output and user turns of this transcript; quoting another file needs its own path:line.\n'
        printf '  Fix the quote, or write `was:` for code the change removed.\n'
        [ "$evt" = "SubagentStop" ] && printf '  Then re-send your COMPLETE report, corrected: only your last message reaches the caller.\n'
        printf '  CC_CANDOR_GATE=off turns the whole gate off (=warn only prints).\n')
      note="ccm-guard sent the turn back: the reply quotes code that is not in the file it cites." ;;
    reversal)
      msg=$(printf '[ccm-guard] The user pushed back with no new information, and this turn retracts your position anyway without re-checking anything.\n'
        printf '  Re-check (run the command or read the file that settles it, then report what it showed), or keep your position and say why.\n'
        printf '  CC_CANDOR_GATE=off turns this check off (=warn only prints).\n')
      note="ccm-guard sent the turn back: the reply took back its answer after pushback without re-checking anything." ;;
    lockfile)
      msg=$(printf '[ccm-guard] A dependency manifest changed and its lockfile did not: %s.\n' "$detail"
        printf '  If the user asked for this dependency change, run the installer (npm/pnpm/yarn install, composer update <pkg>, bundle install,\n'
        printf '  cargo build, go mod tidy) and keep the lockfile with the manifest. If they did not ask for it, if the installer would also move\n'
        printf '  other versions, or if the lockfile should stay as it is, ask them first; a hands-off run they typed decides and logs it. CC_LOCKFILE_GATE=off turns this check off.\n')
      note="ccm-guard sent the turn back: a dependency manifest changed and its lockfile did not." ;;
    evidence)
      msg=$(printf '[ccm-guard] This turn says the work is done, but no command ran after the last edit.\n'
        printf '  Run the check that would fail if the change were broken (a test, build, lint, or the changed code) and show its\n'
        printf '  output. If it cannot run here, say what changed, what was not verified, and the command the user can run to verify it;\n'
        printf '  leaving out a check that could run is for the user to choose, so ask; a hands-off run they typed decides and logs it.\n'
        printf '  CC_EVIDENCE_GATE=off turns this check off (=warn only prints).\n')
      note="ccm-guard sent the turn back: the reply says the work is done, but nothing ran after the last edit." ;;
    coverage)
      what="This turn"; [ "$evt" = "SubagentStop" ] && what="This report"
      who="the user"; them="ask them"; [ "$evt" = "SubagentStop" ] && { who="your caller"; them="return that as a question"; }
      msg=$(printf '[ccm-guard] %s says it read or reviewed every file in a set it names, but %s of them were not opened by any tool call this turn:%s\n' "$what" "${detail%%|*}" "${detail#*|}"
        printf '  Read them now. If %s did not ask for the whole set, you may instead restate the claim and name what was not read\n' "$who"
        printf '  (e.g. "not read: <path>, because …"); if they did, leaving part of it out is not yours to decide: %s.\n' "$them"
        [ "$evt" = "SubagentStop" ] && printf '  Then re-send your COMPLETE report, corrected: only your last message reaches the caller.\n'
        printf '  CC_COVERAGE_GATE=off turns this check off (=warn only prints).\n')
      note="ccm-guard sent the turn back: the reply claims a whole set was read, and some of it was never opened." ;;
  esac

  [ "$mode" = "block" ] || { pass_note="${pass_note:+$pass_note
}$msg"; pass_turn; }
  # A blocked subagent keeps running: put back the in-flight record removed above.
  if [ -n "$inflight_rec" ]; then
    printf '%s\n' "$agent_id" > "$inflight_rec" 2>/dev/null
  fi
  block_turn "$msg" "$note"
}
report_verdict
