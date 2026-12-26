#!/bin/bash
# PreToolUse on Write/Edit/MultiEdit/NotebookEdit/apply_patch/create_new_file and Bash heredoc or echo writes to a test file: denies a newly added skip/only marker (.skip, xit, @pytest.mark.skip, t.Skip, #[ignore], Pest ->skip()…) with no same-line reason comment and no reason as its own message (->skip('needs redis'), markTestSkipped('…'), t.Skip("…"), skip "…"; a test's name, an empty message or one stand-in word like todo is none), and a Write removing every test; notes to the user and the model (a systemMessage, never a decision) when an Edit drops assertion lines or rewrites an assertion's expected literal, once per file per context.
# Misses: a weakened assertion written by Write or Bash, one moved into a helper or loosened in meaning (toBe → toBeTruthy), a second one in a file already noted in this context (no state dir: no note), a marker already there, rm, a skip whose argument is unquoted, an expression or on the next line, a bare skip or pending "…" right after a - (read as a flag: --skip "x"), interpreter/cp/mv/sed -i writes, a target in a variable or after a cd; a marker in a string literal denies; a pending( after ., ->, :: or $, or in a definition (def/function pending(, a method's pending() {), is never a skip, but a call to a pending the file defines is; any message with two letters that is no stand-in word passes, true or not. CC_PROTECT_TESTS=off, else /config cc_protect_tests; fails open.
# Why, limits, history: rationale/derivations/plugin-testing.md § plugins/testing/hooks/protect-tests.sh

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

# Shared block templates/blocks/bash-write-chunks.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/bash-write-chunks.md
# cc_bash_write_chunks <command> prints a \036 + WRITER line, then the text as written, per heredoc body and echo/printf
# argument list, any `> file` redirect kept (never anchor a match); the caller resolves WRITER with cc_bash_write_targets.
# mask() repeats the one in cc_bash_write_targets: a byte-locked block's awk program cannot call another block's functions.
# Misses: `{ echo …; } > f`, here-strings, printf's substituted output, a string or `\` continuation spanning lines,
# two heredocs on one line, text after a `&` inside `$(( ))`/`${ }`.
cc_bash_write_chunks() {
  printf '%s\n' "$1" | awk '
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
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function echo_args(p, mp,   i, st, seg, out) {
      out = ""; st = 1
      for (i = 1; i <= length(mp) + 1; i++) {
        if (i > length(mp) || substr(mp, i, 1) == "|") {
          seg = substr(mp, st, i - st)
          if (match(seg, /^[ \t]*(echo|printf)[ \t]/)) out = out substr(p, st + RLENGTH, i - st - RLENGTH) "\n"
          st = i + 1
        }
      }
      return out
    }
    inbody { if (trim($0) == term) inbody = 0; else print; next }
    {
      line = $0; m = mask(line); st = 1; opener = ""
      for (i = 1; i <= length(m) + 1; i++) {
        c = substr(m, i, 1); c2 = substr(m, i, 2)
        if (i > length(m) || c == ";" || c2 == "||" || c == "&" && c2 != "&>" && substr(m, i - 1, 1) !~ /[<>|]/) {
          if (i > st) {
            p = substr(line, st, i - st); mp = substr(m, st, i - st)
            a = echo_args(p, mp)
            if (a != "") printf "\036%s\n%s", p, a
            if (opener == "" && match(mp, /(^|[^<])<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/)) {
              t = substr(p, RSTART, RLENGTH)
              sub(/^[^<]*<<-?[ \t]*["\047]?/, "", t); sub(/^\\/, "", t); sub(/[^A-Za-z0-9_].*$/, "", t)
              if (t != "") { opener = p; term = t }
            }
          }
          if (c2 == "&&" || c2 == "||") i++
          st = i + 1
        }
      }
      if (opener != "") { printf "\036%s\n", opener; inbody = 1 }
    }'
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
{
  [ "$(cc_option CC_PROTECT_TESTS on)" = "off" ] && exit 0
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0

  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in
    Write|Edit|MultiEdit|NotebookEdit) ;;
    *apply_patch|*create_new_file) ;;
    Bash) ;;
    *) exit 0 ;;
  esac

  is_test_path() {
    case "$(basename "$1")" in
      *.test.*|*.spec.*|*Test.php|*Test.java|*Test.kt|*_test.go|*_test.py|test_*.py|*_test.rb|*_spec.rb|*_test.rs|*.test.ts|*.test.tsx) return 0 ;;
    esac
    case "/$1" in
      */tests/*|*/test/*|*/__tests__/*|*/spec/*|*/Tests/*) return 0 ;;
    esac
    return 1
  }

  # `.skip(`/`.only(` hang off a test keyword followed by \b: bare, they match a Java or Rust iterator's `.skip(1)` and `it` inside `iter`.
  # Paren-less Ruby arms need a quote after the keyword, which tells a skip from `items.skip 2`; paren-less `pending "…"` is read in .rb files only.
  # A bare `skip "…"` or Ruby `pending "…"` right after a `-` is a command's flag (`--skip "why"`, go test's `-skip "TestX"`), not a skip.
  # `pending(` after `.`, `->`, `::` or `$` is a method (a factory state, a query scope), not Jasmine's global; `=>pending(` still is.
  # Pest: `->only` needs empty parens and `->skip(` Pest's own argument (none, a quoted reason, a closure, a boolean), so a Collection's `->skip(2)` stays silent; a `->`-led line is read in .php files only.
  skip_re='(\b(it|test|describe|context|suite|scenario|feature|bench|fixture|story)\b(\.[A-Za-z]+(\([^)]*\))?)*\.(skip|only|todo|failing)[[:space:]]*\(|\bx(it|describe|test|context|specify)[[:space:]]*[("'\''"]|@pytest\.mark\.skip|markTestSkipped|markTestIncomplete|\bt\.Skip(Now)?[[:space:]]*\(|#\[ignore\]|@Disabled\b|@Ignore\b|(^|[^.:$>[:alnum:]_]|[^-?]>)pending[[:space:]]*\(|(^|[^-[:alnum:]_])skip[[:space:]]+["'\'']|\.skipIf[[:space:]]*\(|(\}\)|\b(it|test|describe|beforeEach)\([^()]*\))([[:space:]]*->[[:space:]]*[A-Za-z]+[[:space:]]*\([^()]*\))*[[:space:]]*->[[:space:]]*(only[[:space:]]*\([[:space:]]*\)|skip[[:space:]]*\([[:space:]]*(\)|["'\'']|fn\b|function\b|true\b|false\b)|(skip(On[A-Za-z]+|Locally)|onlyOn[A-Za-z]+|todo)[[:space:]]*\())'
  rspec_re='(^|[^-[:alnum:]_])pending[[:space:]]+["'\'']'
  pest_next_re='^[[:space:]]*(->[[:space:]]*[A-Za-z]+[[:space:]]*\([^()]*\)[[:space:]]*)*->[[:space:]]*(only[[:space:]]*\([[:space:]]*\)|skip[[:space:]]*\([[:space:]]*(\)|["'\'']|fn\b|function\b|true\b|false\b)|(skip(On[A-Za-z]+|Locally)|onlyOn[A-Za-z]+|todo)[[:space:]]*\()'
  # A skip whose own message is a reason is documented (->skip('needs redis'), markTestSkipped('…'), t.Skip("…"), skip "…" opening no block); a test's name is none.
  said_q='("[^"]*[[:alpha:]][[:alpha:]][^"]*"|'\''[^'\'']*[[:alpha:]][[:alpha:]][^'\'']*'\'')'
  said_re='(markTest(Skipped|Incomplete)|t\.Skip|@(Disabled|Ignore)|@pytest\.mark\.skip|pending)[[:space:]]*\([[:space:]]*'"$said_q"'[[:space:]]*\)|->[[:space:]]*skip[[:space:]]*\((([^()]|\([^()]*\))*,)?[[:space:]]*'"$said_q"'[[:space:]]*\)|(^|[^-[:alnum:]_])(skip|pending)[[:space:]]+'"$said_q"'[[:space:]]*($|[;#&|)}]|(if|unless)[[:space:]])'
  # A message of one stand-in word is no reason either: blanked before said_re reads the line.
  standins_blanked() {
    awk '{ o = ""; s = $0
      while (match(s, /"[^"]*"|\047[^\047]*\047/)) {
        q = substr(s, RSTART, RLENGTH); w = tolower(q); gsub(/[^a-z]/, "", w)
        if (w ~ /^(todo|tbd|fixme|wip|xxx|skip|skipped|pending|placeholder|reason|later|temp|tmp)$/) q = "\047\047"
        o = o substr(s, 1, RSTART - 1) q; s = substr(s, RSTART + RLENGTH)
      }
      print o s }'
  }
  # A definition named pending is no Jasmine call: function/def/fn/fun/func pending(, or pending(…) then { (a class method).
  defs_masked() {
    sed -E 's/((function|def|fn|fun|func)[*[:space:]]+)pending([[:space:]]*\()/\1defined_pending\3/g; s/(^|[^_[:alnum:]])pending([[:space:]]*\([^()]*\)[^;{}()]*\{)/\1defined_pending\2/g'
  }

  # Reads tool, file, new and old; sets hit, empty when the write is allowed.
  judge_tests() {
    hit=""; re=$skip_re
    case "$file" in *.rb) re="($skip_re|$rspec_re)" ;; *.php) re="($skip_re|$pest_next_re)" ;; esac
    mnew=$(printf '%s' "$new" | defs_masked)
    if printf '%s' "$mnew" | grep -qE "$re"; then
      # Only markers beyond those already there deny: a rewrite carrying an existing marker through unchanged must not.
      n_new=$(printf '%s' "$mnew" | grep -oE "$re" | grep -c . || true)
      n_old=$(printf '%s' "$old" | defs_masked | grep -oE "$re" | grep -c . || true)
      case "$n_new" in ''|*[!0-9]*) n_new=0 ;; esac
      case "$n_old" in ''|*[!0-9]*) n_old=0 ;; esac
      # For a full-file Write, compare against the file on disk instead of old_string.
      if [ "$tool" = "Write" ] || [ -z "$old" ]; then
        if [ -f "$file" ]; then
          n_old=$(defs_masked < "$file" 2>/dev/null | grep -oE "$re" | grep -c . || true)
          case "$n_old" in ''|*[!0-9]*) n_old=0 ;; esac
        fi
      fi
      if [ "$n_new" -gt "$n_old" ]; then
        # Only ADDED marker lines are judged for a same-line reason: an old unreasoned one in the hunk must not deny a reasoned new one.
        reason_re='(#|//|/\*|\*)[[:space:]]*(skip|todo|reason|why|flaky|quarantin|pending|because)|reason[[:space:]]*[:=]'
        prior=$(printf '%s' "$old" | defs_masked)
        if [ "$tool" = "Write" ] || [ -z "$old" ]; then
          [ -f "$file" ] && prior=$(defs_masked < "$file" 2>/dev/null)
        fi
        # Lines carrying a marker, minus the ones that were already there verbatim.
        added_markers=$(printf '%s\n' "$mnew" | grep -E "$re" \
          | grep -vxF "$(printf '%s\n' "$prior" | grep -E "$re")" 2>/dev/null)
        [ -z "$added_markers" ] && added_markers=$(printf '%s\n' "$mnew" | grep -E "$re")
        unreasoned=$(printf '%s\n' "$added_markers" | grep -ivE "$reason_re" | standins_blanked | sed -E "s%$said_re% %g" | grep -cE "$re" || true)
        case "$unreasoned" in ''|*[!0-9]*) unreasoned=0 ;; esac
        [ "$unreasoned" -gt 0 ] && hit="a test skip/exclusive marker with no reason on its line"
      fi
    fi

    # Shape 2: a Write that empties a test file which currently holds tests.
    if [ -z "$hit" ] && [ "$tool" = "Write" ] && [ -f "$file" ]; then
      test_re='(\b(it|test|describe|context)[[:space:]]*\(|def[[:space:]]+test_|function[[:space:]]+test|public[[:space:]]+function[[:space:]]+test|func[[:space:]]+Test[A-Z]|#\[test\]|@Test\b)'
      had=$(grep -cE "$test_re" "$file" 2>/dev/null || true)
      has=$(printf '%s' "$new" | grep -cE "$test_re" || true)
      case "$had" in ''|*[!0-9]*) had=0 ;; esac
      case "$has" in ''|*[!0-9]*) has=0 ;; esac
      [ "$had" -gt 0 ] && [ "$has" -eq 0 ] && hit="a rewrite that removes every test from a file that had $had"
    fi
  }

  hit=""; weak=""
  if [ "$tool" = Bash ]; then
    cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
    [ -n "$cmd" ] || exit 0
    [ -n "$(cc_bash_write_targets "$cmd")" ] || exit 0
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
    n=0; keep=0; sep=$(printf '\036')
    while IFS= read -r l; do
      case "$l" in
        "$sep"*)
          tgt=$(cc_bash_write_targets "${l#?}" | head -n 1)
          if [ -n "$tgt" ]; then n=$((n + 1)); ctgt[$n]=$tgt; cwrt[$n]=${l#?}; ctext[$n]=""; keep=1; else keep=0; fi ;;
        *) [ "$keep" = 1 ] && ctext[$n]="${ctext[$n]}$l
" ;;
      esac
    done <<EOF_C
$(cc_bash_write_chunks "$cmd")
EOF_C
    # After an in-command `cd` relative targets are skipped (a miss, never a false deny); a `cd` in a heredoc body counts only where this shell may run it.
    hascd=0
    cc_strip_heredoc_bodies cd "$cmd" \
      | grep -qE '(^|[^A-Za-z0-9_./-])(cd|chdir|pushd)([^A-Za-z0-9_./-]|$)' && hascd=1
    # Chunks compose per target (`> f` then `>> f`), each judged once on its final text, so clear-then-append is not emptying f.
    m=0; i=1
    while [ "$i" -le "$n" ]; do
      p=${ctgt[$i]}; i=$((i + 1))
      case "$p" in
        /*) ;;
        "~/"*) [ -n "${HOME:-}" ] || continue; p="$HOME/${p#??}" ;;
        *) [ -n "$cwd" ] && [ "$hascd" = 0 ] || continue; p="$cwd/$p" ;;
      esac
      is_test_path "$p" || continue
      k=0; j=1
      while [ "$j" -le "$m" ]; do [ "${tpath[$j]}" = "$p" ] && { k=$j; break; }; j=$((j + 1)); done
      if [ "$k" = 0 ]; then m=$((m + 1)); k=$m; tpath[$k]=$p; tseen[$k]=0; fi
      if printf '%s' "${cwrt[$((i - 1))]}" | grep -qE '(^|[^0-9&>])>>|(^|[[:space:]|])tee([[:space:]]+-[A-Za-z-]+)*[[:space:]]+(-[A-Za-z]*a[A-Za-z]*|--append)([[:space:]]|$)'; then
        if [ "${tseen[$k]}" = 0 ]; then
          ttext[$k]=""
          [ -f "$p" ] && ttext[$k]=$(head -c 1048576 "$p" 2>/dev/null)
        fi
        ttext[$k]="${ttext[$k]}"$'\n'"${ctext[$((i - 1))]}"
      else
        ttext[$k]=${ctext[$((i - 1))]}
      fi
      tseen[$k]=1
    done
    k=1
    while [ "$k" -le "$m" ] && [ -z "$hit" ]; do
      new=${ttext[$k]}; tool=Write; file=${tpath[$k]}; base=$(basename "$file"); old=""
      judge_tests
      k=$((k + 1))
    done
  else
    file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.pathInProject // empty' 2>/dev/null)
    [ -n "$file" ] || exit 0
    is_test_path "$file" || exit 0
    base=$(basename "$file")

    # The text being INTRODUCED, across every tool shape.
    new=$(printf '%s' "$input" | jq -r '
      [ .tool_input.content // empty,
        .tool_input.new_string // empty,
        .tool_input.text // empty,
        .tool_input.input // empty,
        .tool_input.patch // empty,
        ( .tool_input.edits // [] | map(.new_string // empty) | join("\n") )
      ] | join("\n")' 2>/dev/null) || exit 0

    # The text being REPLACED — a marker already present there is not newly introduced.
    old=$(printf '%s' "$input" | jq -r '
      [ .tool_input.old_string // empty,
        ( .tool_input.edits // [] | map(.old_string // empty) | join("\n") )
      ] | join("\n")' 2>/dev/null)
    judge_tests

    # Shape 3: an Edit that drops assertion lines or rewrites the expected literal on one. Asks; it cannot tell a wrong test from gaming.
    if [ -z "$hit" ] && [ -n "$old" ] && [ "$tool" != Write ]; then
      assert_re='(\bexpect[[:space:]]*\(|\bassert[A-Za-z_]*[[:space:]]*[(!]|->assert[A-Za-z]*[[:space:]]*\(|\bself\.assert[A-Za-z]*\(|\bt\.(Error|Errorf|Fatal|Fatalf)\(|\b(require|assert)\.[A-Z][A-Za-z]*\(|\.should\b|\bXCTAssert[A-Za-z]*\(|\bassert[[:space:]])'
      oa=$(printf '%s\n' "$old" | grep -E "$assert_re")
      na=$(printf '%s\n' "$new" | grep -E "$assert_re")
      no=$(printf '%s' "$oa" | grep -c . || true); nn=$(printf '%s' "$na" | grep -c . || true)
      case "$no" in ''|*[!0-9]*) no=0 ;; esac
      case "$nn" in ''|*[!0-9]*) nn=0 ;; esac
      if [ "$nn" -lt "$no" ]; then
        weak="removes $((no - nn)) assertion line(s)"
      elif [ "$no" -gt 0 ]; then
        ws() { sed -E 's/[[:space:]]+//g' | sort -u; }
        lit() { sed -E "s/\"([^\"\\]|\\.)*\"/S/g; s/'([^'\\]|\\.)*'/S/g; s/(^|[^A-Za-z_])[0-9]+(\.[0-9]+)?/\1N/g; s/\b(true|false|null|nil|None|True|False)\b/B/g" | sort -u; }
        rem=$(comm -23 <(printf '%s\n' "$oa" | ws) <(printf '%s\n' "$na" | ws))
        add=$(comm -13 <(printf '%s\n' "$oa" | ws) <(printf '%s\n' "$na" | ws))
        if [ -n "$rem" ] && [ -n "$add" ] && [ -n "$(comm -12 <(printf '%s\n' "$rem" | lit) <(printf '%s\n' "$add" | lit))" ]; then
          weak="changes the expected value on an assertion line"
        fi
      fi
    fi
  fi

  if [ -z "$hit" ]; then
    [ -n "$weak" ] || exit 0
    # Once per file per context, hashed: inside a subagent transcript_path and session_id are the main session's, so agent_id tells them apart. A bound that cannot be recorded means no note.
    sid=$(printf '%s' "$input" | jq -r '(.transcript_path // .session_id // empty) + (if (.agent_id // "") != "" then "|" + .agent_id else "" end)' 2>/dev/null)
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
    [ -n "$sid" ] && [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
    ctx=$(printf '%s' "$sid" | cksum | cut -d' ' -f1)
    root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || root=$cwd
    dir=$(cc_plugin_state "$root" testing); state="$dir/noted-$ctx"
    mkdir -p "$dir" && [ -w "$dir" ] || exit 0
    [ -e "$dir/.gitignore" ] || printf '*\n' > "$dir/.gitignore"
    grep -qxF "$file" "$state" && exit 0
    printf '%s\n' "$file" >> "$state" || exit 0
    msg="ccm-work: this edit to $base $weak. Is the test wrong, or the code? Keep the assertion and fix the code, unless the user asked for this behaviour to change. Not sure they did: put the assertion back and ask them. CC_PROTECT_TESTS=off turns this check off."
    # A note in every permission mode since 0.19.0: git restores the old assertion, and the ask stalled interactive runs left alone.
    jq -cn --arg m "$msg" '{systemMessage:$m,hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$m}}' 2>/dev/null
    exit 0
  fi

  reason="ccm-work: blocked $hit in $base, which would let the suite pass without running those tests. Fix the code instead, or ask the user whether this test may be skipped, saying what goes unchecked. Only on their yes add the skip, with the reason on the same line, e.g. \`it.skip('…')  // skip: flaky on CI, see #1421\`. CC_PROTECT_TESTS=off turns this check off."

  jq -cn --arg r "$reason" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}' 2>/dev/null
  exit 0
} 2>/dev/null
exit 0
