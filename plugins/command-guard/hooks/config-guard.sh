#!/bin/bash
# PreToolUse on file writes and Bash, never denies: asks before a write to the agent's own guard surface (an existing settings or hooks file, a hook script under the hooks/ that holds a hooks.json, command-guard-strict), a Bash rm, unlink, truncate, mv, cp, git rm, git mv or redirect that removes or replaces one included (surface_targets); notes (systemMessage, no prompt) a write to an existing plugin-manifest, lint/test (dependency checkers' configs included), analyzer-baseline (deptrac's, dependency-cruiser's known violations, an ArchUnit freeze store) or git-hook or CI config, or a symlink to one, a pyproject.toml or setup.cfg Edit only inside a lint or test section, and a flag or command that writes baseline entries (baseline_regen: deptrac's baseline formatter, dependency-cruiser's --baseline, depcruise-baseline and baseline reporter, ArchUnit's refreeze or store creation). On Bash, the first guard-surface target, else a baseline-writing flag, else the first config one. Silent in a marketplace repository.
# Misses unlisted files, a hook script whose hooks/ holds no hooks.json, what the edit changes, new files, a lint setting a pyproject.toml Edit puts under a non-lint header (a dotted key, a hatch or poe test script), MCP apply_patch, Bash writes the targets block misses (install, ln, rsync, dd, python), a write target past the eighth (a removal, mv or cp has no such cap), a path in a variable or after an in-command cd, an rm, mv or cp of any other config, a guard file taken with its directory, by glob or by git checkout or restore, a quoted regenerate flag (a quoted JAVA_TOOL_OPTIONS or _JAVA_OPTIONS value is read) or one in a heredoc body no shell reads, phpstan's -b and dependency-cruiser's --baseline behind a script name, a checker baseline under a name nothing marks (no stored.rules beside it, no skip_violations, no package.json script passing its path, a .. in that path), a tool word or an rm behind another command word (docker exec, bash -c, xargs), a symlink chain past its first link; sed -i or perl -i through a symlink is judged as the file it names, though it replaces the link. Fail-open. Off: CC_CONFIG_GUARD=off or CLAUDE_DESTRUCTIVE_GUARD=off|deny-only; unset, /config decides.
# Why, limits, history: rationale/derivations/plugin-command-guard.md § plugins/command-guard/hooks/config-guard.sh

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

config_kind() {
  local b
  b=$(basename "$1")
  case "/$1" in
    */.claude/settings.json|*/.claude/settings.local.json|*/.claude/settings.*.json) echo "a Claude Code settings file"; return ;;
    */.claude/command-guard-strict)                                                  echo "command-guard's strictness file"; return ;;
    */.claude/hooks/*|*/hooks/hooks.json)                                            echo "a hooks configuration"; return ;;
    */.github/workflows/*.yml|*/.github/workflows/*.yaml)                             echo "a CI configuration"; return ;;
    */.husky/*|*/.git/hooks/*)                                                       echo "a git hook"; return ;;
    */archunit_store/*)                                                              echo "an analyzer baseline"; return ;;
  esac
  case "$b" in
    hooks.json)            echo "a hooks configuration"; return ;;
    phpstan-baseline.neon|phpstan-baseline.neon.dist|phpstan-baseline.php|psalm-baseline.xml|eslint-suppressions.json)
                           echo "an analyzer baseline"; return ;;
    deptrac.baseline.yaml|deptrac.baseline.yml|depfile.baseline.yml|depfile.baseline.yaml|.dependency-cruiser-known-violations.json|stored.rules)
                           echo "an analyzer baseline"; return ;;
    plugin.json|marketplace.json)
                           echo "a plugin manifest"; return ;;
    .eslintrc|.eslintrc.*|eslint.config.*|biome.json|biome.jsonc|pint.json|.rubocop.yml|ruff.toml|.flake8|setup.cfg|pytest.ini|pyproject.toml|phpstan.neon|phpstan.neon.dist|phpstan.dist.neon|psalm.xml|psalm.xml.dist|.php-cs-fixer.php|.php-cs-fixer.dist.php|.golangci.yml|.golangci.yaml|clippy.toml|tsconfig.json|tsconfig.*.json|mypy.ini|.stylelintrc|.stylelintrc.*)
                           echo "a lint, type-check or test config"; return ;;
    phpunit.xml|phpunit.xml.dist|jest.config.*|vitest.config.*|playwright.config.[jt]s|playwright.config.[cm][jt]s|.mocharc|.mocharc.*|karma.conf.*|.coveragerc|.nycrc|.nycrc.*|codecov.yml)
                           echo "a lint, type-check or test config"; return ;;
    deptrac.yaml|deptrac.yml|deptrac.php|depfile.yaml|depfile.yml|.dependency-cruiser.*|.importlinter|archunit.properties)
                           echo "a lint, type-check or test config"; return ;;
    .gitlab-ci.yml|Jenkinsfile)
                           echo "a CI configuration"; return ;;
    .pre-commit-config.yaml|lefthook.yml)
                           echo "a git-hook configuration"; return ;;
  esac
  # A plugin's hook script sits under the hooks/ that holds its hooks.json; src/hooks/useAuth.js is a React hook, not one.
  local s="/$1" d
  case "$s" in
    */hooks/*.sh|*/hooks/*.py|*/hooks/*.mjs|*/hooks/*.js)
      s=${s%/hooks/*}; d=${s#/}
      [ -f "${d:+$d/}hooks/hooks.json" ] && echo "a hook script" ;;
  esac
}

# A dependency checker's baseline under a name the project picked, one check per tool; each prints the kind and returns 0, or returns 1.
archunit_store_file() { local d=${1%/*}; [ "$d" != "$1" ] || d=.; [ -n "$d" ] || d=/; [ -f "$d/stored.rules" ] && echo "an analyzer baseline"; }
deptrac_baseline_yaml() {
  case "$1" in *.yaml|*.yml) grep -qE '^[[:space:]]*skip_violations[[:space:]]*:' "$1" 2>/dev/null && echo "an analyzer baseline" ;; *) return 1 ;; esac
}
depcruise_known_file() { # the JSON a package.json script up to the repository root passes to dependency-cruiser's --ignore-known or --baseline
  local p=$1 d n=0
  case "$p" in *.json) ;; *) return 1 ;; esac
  d=${p%/*}; [ "$d" != "$p" ] || d=.; [ -n "$d" ] || d=/
  while [ "$n" -lt 8 ]; do
    if [ -f "$d/package.json" ] && awk -v d="$d" -v p="$p" '
        function norm(s) { while (sub(/\/\.\//, "/", s)) ; while (sub(/\/\/+/, "/", s)) ; sub(/^\.\//, "", s); return s }
        /depcruise|dependency-cruiser/ { s = $0
          while (match(s, /--(ignore-known|baseline)[= ]+[^ "&;|]+/)) {
            v = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); sub(/^--[a-z-]+[= ]+/, "", v); sub(/^\.\//, "", v)
            if (v !~ /^\//) v = d "/" v
            if (norm(v) == norm(p)) { f = 1; exit }
          }
        }
        END { exit !f }' "$d/package.json" 2>/dev/null; then
      echo "an analyzer baseline"; return 0
    fi
    [ -e "$d/.git" ] && return 1
    case "$d" in /|.) return 1 ;; */*) d=${d%/*}; [ -n "$d" ] || d=/ ;; *) d=. ;; esac
    n=$((n + 1))
  done
  return 1
}
baseline_on_disk() { archunit_store_file "$1" || deptrac_baseline_yaml "$1" || depcruise_known_file "$1"; }

kind_of() {
  local k t
  k=$(config_kind "$1"); [ -n "$k" ] && { echo "$k"; return; }
  [ -f "$1" ] || return
  k=$(baseline_on_disk "$1"); [ -n "$k" ] && { echo "$k"; return; }
  [ -L "$1" ] && t=$(readlink "$1" 2>/dev/null) || return
  case "$t" in /*) ;; *) case "$1" in */*) t="${1%/*}/$t" ;; esac ;; esac
  k=$(config_kind "$t"); [ -n "$k" ] || k=$(baseline_on_disk "$t")
  printf '%s' "$k"
}

# The agent's own permission and guard surface: an edit there changes what the agent may do or which guards run, so it asks. Every
# other kind is a check's config; an edit there loses nothing git cannot restore, so it is a note the user sees, never a prompt.
guard_surface() { # kind
  case "$1" in
    "a Claude Code settings file"|"command-guard's strictness file"|"a hooks configuration"|"a hook script") return 0 ;;
  esac
  return 1
}

# Shrink-only runs are left out on purpose: psalm --update-baseline and eslint --prune-suppressions only drop fixed entries.
# The awk keeps q global, so a quote left open on one line masks the next; a comment ends the line, so its quotes open nothing.
baseline_regen() {
  local c=$1
  case "$c" in *'<<'*) c=$(cc_strip_heredoc_bodies inert "$c") ;; esac
  printf '%s\n' "$c" | awk '
    function mask(s,   i, c, out, esc) {
      out = ""; esc = 0
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (esc) { out = out "_"; esc = 0; continue }
        if (q == "") {
          if (c == "#" && (i == 1 || substr(s, i - 1, 1) ~ /[ \t;&|()<>]/)) break
          if (c == "\\") { esc = 1; out = out "_"; continue }
          if (c == "\047" || c == "\"") q = c
          out = out c
        } else if (c == q) { q = ""; out = out c }
        else { if (q == "\"" && c == "\\") esc = 1; out = out "_" }
      }
      return out
    }
    {
      m = mask($0)
      # A quoted JAVA_TOOL_OPTIONS value is masked: read it from the line itself, only where the masked line shows the assignment.
      if (match(m, /(^|[ \t;&|(])(JAVA_TOOL_OPTIONS|_JAVA_OPTIONS)=("[^"]*"|\047[^\047]*\047)/)) {
        v = tolower(substr($0, RSTART, RLENGTH))
        if (v ~ /-darchunit\.freeze\.refreeze=true/) { print "archunit.freeze.refreeze=true"; exit }
        if (v ~ /-darchunit\.freeze\.store\.default\.allowstorecreation=true/) { print "archunit.freeze.store.default.allowStoreCreation=true"; exit }
      }
      n = split(m, seg, /[;&|()`]/)
      for (s = 1; s <= n; s++) {
        k = split(seg[s], w, /[ \t]+/); dc = 0; dt = 0; shrink = 0; cw = 0
        for (i = 1; i <= k; i++) {
          if (w[i] ~ /^--baseline-mode=(shrink-only|format)$/ || w[i] == "--baseline-mode" && w[i + 1] ~ /^(shrink-only|format)$/) shrink = 1
          # Only the command word names the tool: the first word that is no assignment, wrapper (npx, pnpm exec, sudo, env, php) or its flag.
          if (cw || w[i] == "" || w[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/ || w[i] ~ /^-/) continue
          b = w[i]; sub(/.*\//, "", b); sub(/@[^@]*$/, "", b)
          if (b ~ /^(sudo|env|command|exec|nohup|time|npx|bunx|pnpx|npm|pnpm|yarn|bun|run|dlx|php)$/) continue
          cw = 1
          if (b ~ /^(depcruise|depcruise-fmt|dependency-cruiser)$/) dc = 1
          if (b == "depcruise-baseline") { print b; exit }
          if (b ~ /^deptrac(\.phar)?$/) dt = 1
        }
        php = 0
        for (i = 1; i <= k; i++) {
          b = w[i]; sub(/.*\//, "", b); x = tolower(w[i])
          if (b ~ /^phpstan(\.phar)?$/) php = 1
          if (w[i] ~ /^--(generate-baseline|set-baseline|suppress-all|suppress-rule)(=|$)/) { sub(/=.*/, "", w[i]); print w[i]; exit }
          if (php && w[i] ~ /^-b/) { print "phpstan -b"; exit }
          if (dc && !shrink && w[i] ~ /^--baseline(=|$)/) { print "--baseline"; exit }
          if (w[i] == "--output-type=baseline" || w[i] == "--output-type" && w[i + 1] == "baseline" \
              || dc && (w[i] == "-Tbaseline" || w[i] == "-T" && w[i + 1] == "baseline")) { print "--output-type baseline"; exit }
          if (w[i] == "--formatter=baseline" || w[i] == "--formatter" && w[i + 1] == "baseline" \
              || dt && (w[i] == "-fbaseline" || w[i] == "-f" && w[i + 1] == "baseline")) { print "--formatter=baseline"; exit }
          if (x ~ /-darchunit\.freeze\.refreeze=true$/) { print "archunit.freeze.refreeze=true"; exit }
          if (x ~ /-darchunit\.freeze\.store\.default\.allowstorecreation=true$/) { print "archunit.freeze.store.default.allowStoreCreation=true"; exit }
        }
      }
    }' 2>/dev/null
}

# Each path the command may take away or write over, one per line behind a verb: an operand of rm, unlink, truncate, mv, git rm or git mv,
# where cp, mv or git mv puts a file, and a redirect target. The caller keeps the guard surface; a Write of it asks, so these do.
surface_targets() {
  local c=$1
  case "$c" in *'<<'*) c=$(cc_strip_heredoc_bodies inert "$c") ;; esac
  printf '%s\n' "$c" | awk -v cap="$MAX_BASH_TARGETS" '
    BEGIN { dep = 0 }
    function out(v, p) { sub(/^([.]\/+)+/, "", p); if (p != "" && p !~ /^\/dev\//) print v, (p ~ /^[\/~]/ ? "" : pre) p }
    # A copy of braces() in destructive-guard.sh; config-guard-pins.test.sh holds the two equal.
    function braces(w,   n, i, j, k, c, d, np, part, res) {
      n = length(w)
      for (i = 1; i <= n; i++) {
        c = substr(w, i, 1)
        if (c == "\\") { i++; continue }
        if (c == "\047" || c == "\"") { j = index(substr(w, i + 1), c); if (!j) return w; i += j; continue }
        if (c != "{") continue
        d = np = 0; k = i + 1
        for (j = i; j <= n; j++) {
          c = substr(w, j, 1)
          if (c == "\\") j++
          else if (c == "{") d++
          else if (c == "}" && !--d) break
          else if (c == "," && d == 1) { part[++np] = substr(w, k, j - k); k = j + 1 }
        }
        if (j > n) return w
        if (substr(w, i - 1, 1) == "$") { i = j; continue }
        if (np) part[++np] = substr(w, k, j - k)
        else if (substr(w, i, j - i + 1) ~ /^\{[^{}]+\.\.[^{}]+\}$/) part[np = 1] = "*"
        else continue
        if ((made += np) > 64) return substr(w, 1, i - 1) "*" substr(w, j + 1)
        for (k = 1; k <= np; k++) res = res (k > 1 ? " " : "") braces(substr(w, 1, i - 1) part[k] substr(w, j + 1))
        return res
      }
      return w
    }
    function flush(   n, i, p) {
      if (inw && rd == ">") { if (w !~ /^([0-9-]+|\/dev\/.*)$/ && ++redirects <= cap) out("editing", w) }
      else if (inw && rd == "") {
        if (w !~ /\{.*\}/ || w ~ /[ \t\n]/) wv[dep, ++nw[dep]] = w
        else { made = 0; n = split(braces(w), p, " "); for (i = 1; i <= n; i++) wv[dep, ++nw[dep]] = p[i] }
      }
      if (inw) rd = ""
      w = ""; inw = 0
    }
    # The index of the command word among the first n, behind assignments, shell keywords and wrappers with their options.
    function lead(n,   j, x, wr) {
      for (j = 1; j <= n; j++) {
        x = wv[dep, j]
        if (x ~ /^[A-Za-z_][A-Za-z0-9_]*=/) continue
        if (x ~ /^(sudo|doas|command|builtin|exec|nohup|env|time|if|elif|then|else|while|until|do|!|[{])$/) wr = x
        else if (j == 1 || x !~ /^-/) return j
        else if (wr ~ /^(sudo|doas|env)$/ && x ~ /^-([ughpCDRrTtUa]|-(user|group|host|prompt|chdir|chroot|unset))$/) j++
      }
      return n + 1
    }
    function judge(   n, i, j, b, g, a, d, x, untrack) {
      n = nw[dep]; nw[dep] = 0; rd = ""
      j = lead(n)
      b = j <= n ? wv[dep, j] : ""; sub(/^.*\//, "", b)
      if (b == "git") {
        for (j++; j <= n && wv[dep, j] ~ /^-/; j++) if (wv[dep, j] ~ /^-[Cc]$/) { if (wv[dep, j++] == "-C") pre = pre wv[dep, j] "/" }
        g = 1; b = j <= n ? wv[dep, j] : ""
      }
      if (b ~ /^(rm|mv)$/ || !g && b ~ /^(unlink|truncate|cp)$/) {
        i = 0
        for (j++; j <= n; j++) {
          x = wv[dep, j]
          if (b ~ /^(cp|mv)$/ && match(x, /^(-[A-Za-z]*t|--target-directory=?)/)) { d = substr(x, RLENGTH + 1); if (d == "") d = wv[dep, ++j] }
          else if (x != "" && x !~ /^-/) a[++i] = x
          else if (x == "--cached") untrack = 1
        }
        if (b ~ /^(cp|mv)$/) {
          if (d == "" && i > 1) d = a[i--]
          if (d != "") { sub(/\/+$/, "", d); out("replacing", d) }
        }
        for (j = 1; j <= i; j++) {
          # --cached keeps the file on disk, and settings.local.json is the one of these not meant to be tracked.
          if (b != "cp" && !(untrack && a[j] ~ /settings[.]local[.]json$/)) out(b == "truncate" ? "emptying" : "removing", a[j])
          if (b ~ /^(cp|mv)$/ && d != "") { x = a[j]; sub(/\/+$/, "", x); sub(/^.*\//, "", x); out("replacing", d "/" x) }
        }
      }
      pre = ""
    }
    {
      s = $0; n = length(s)
      for (i = 1; i <= n + 1; i++) {
        c = i <= n ? substr(s, i, 1) : "\n"
        if (q != "") { if (c == q) q = ""; else if (c == "\\" && q == "\"") w = w substr(s, ++i, 1); else w = w c; continue }
        if (c == "\\") { if (++i <= n) { w = w substr(s, i, 1); inw = 1 }; continue }
        if (c == "\047" || c == "\"") { q = c; inw = 1; continue }
        if (c == "#" && !inw) { i = n; continue }
        if (c ~ /[<>]/) { if (w ~ /^[0-9]+$/) inw = 0; flush(); rd = c; continue }
        # Part of a redirect, not a separator: >& >| &>
        if (c ~ /[&|]/ && (substr(s, i - 1, 1) == ">" || c == "&" && substr(s, i + 1, 1) == ">")) continue
        # What the bracket holds is a word of the command around it, so a cp still has its source.
        if (c == "(") { if (inw || rd != "") wv[dep, ++nw[dep]] = w == "" ? "(" : w; w = ""; inw = 0; rd = ""; nw[++dep] = 0; continue }
        if (c ~ /[ \t;&|)`\n]/) { flush(); if (c !~ /[ \t]/) judge(); if (c == ")" && dep) dep--; continue }
        w = w c; inw = 1
      }
    }' 2>/dev/null
}

# py_config_outside <file> <payload> prints "outside" when every Edit/MultiEdit old_string of a pyproject.toml or setup.cfg
# occurs once, below a header that names no lint or test tool, and neither it nor its new_string touches such a header.
py_config_outside() {
  local ini=0
  case "$(basename "$1")" in setup.cfg) ini=1 ;; pyproject.toml) ;; *) return 0 ;; esac
  [ "$(wc -c < "$1")" -le 1048576 ] || return 0
  printf '%s' "$2" | jq -r --rawfile f "$1" --argjson ini "$ini" '
    def ishdr: if $ini == 1 then test("^\\[[^\\]]+\\][ \\t\\r]*([#;].*)?$")
      else test("^[ \\t]*\\[\\[?[^\\]\\[,=]+\\]\\]?[ \\t\\r]*(#.*)?$") end;
    def guarded: sub("[#;].*$"; "") | gsub("[\\[\\]\"\u0027 \\t\\r]"; "") | ascii_downcase
      | test("^((tool[.:])?(ruff|mypy|pytest|flake8|coverage|pylint|pyright|basedpyright|black|isort|pydocstyle|pycodestyle|bandit|tox|importlinter)([.:_-]|$)|tool$)");
    def heads: split("\n") | map(select(ishdr));
    [ (.tool_input.edits // [.tool_input])[] | (.old_string // "") as $o | (.new_string // "") as $n
      | if $o == "" then "inside"
        else ($f | split($o)) as $p
        | if ($p | length) != 2 then "inside"
          else ($p[0] | split("\n")) as $b | ($b | map(select(ishdr)) | last) as $h | ($p[1] | split("\n") | first) as $r
          | if $h == null then "inside"
            elif ([$h] + (($b | last) + $o + $r | heads) + (($b | last) + $n + $r | heads)) | any(guarded) then "inside"
            else "outside" end
          end
        end ]
    | if length > 0 and all(. == "outside") then "outside" else "inside" end' 2>/dev/null
}

MAX_BASH_TARGETS=8

{
  [ "$(cc_option CC_CONFIG_GUARD on)" = "off" ] && exit 0
  case "$(printf '%s' "$(cc_option CLAUDE_DESTRUCTIVE_GUARD deny)" | tr '[:upper:]' '[:lower:]')" in
    off | deny-only) exit 0 ;;
  esac
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0

  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in
    Write|Edit|MultiEdit|NotebookEdit) ;;
    *apply_patch|*create_new_file) ;;
    Bash) ;;
    *) exit 0 ;;
  esac

  verb=editing; base=""
  if [ "$tool" = Bash ]; then
    cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
    regen=$(baseline_regen "$cmd")
    surface=$(surface_targets "$cmd")
    targets=$(cc_bash_write_targets "$cmd" | head -n "$MAX_BASH_TARGETS")
    [ -n "$regen$surface$targets" ] || exit 0
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
    # The first guard-surface target wins; failing one, a baseline regenerate; failing that, the first other config target. Only the first asks.
    file=""; kind=""
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      v=""
      case "$p" in "removing "*|"replacing "*|"emptying "*|"editing "*) v=${p%% *}; p=${p#* } ;; esac
      # Without a cwd a relative target would resolve against `/`.
      case "$p" in
        /*) ;;
        "~/"*) [ -n "${HOME:-}" ] || continue; p="$HOME/${p#??}" ;;
        *) [ -n "$cwd" ] || continue; p="$cwd/$p" ;;
      esac
      [ -f "$p" ] || continue
      # Only a guard-surface path or a link to one is worth a fork here: a command may name a thousand operands.
      [ -z "$v" ] || case "$p" in */.claude/*|*/hooks.json|*/hooks/*) ;; *) [ -L "$p" ] || continue ;; esac
      k=$(kind_of "$p")
      [ -n "$k" ] || continue
      if guard_surface "$k"; then file=$p; kind=$k; verb=${v:-$verb}; break; fi
      [ -n "$file$v" ] || { file=$p; kind=$k; }
    done <<EOF_T
$surface
$targets
EOF_T
    if [ -n "$regen" ] && { [ -z "$file" ] || ! guard_surface "$kind"; }; then
      verb=regenerating; kind="an analyzer baseline"; base=$regen
    else
      [ -n "$file" ] || exit 0
      base=$(basename "$file")
    fi
  else
    file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.pathInProject // empty' 2>/dev/null)
    [ -n "$file" ] || exit 0
    base=$(basename "$file")
    kind=$(kind_of "$file")
    [ -n "$kind" ] || exit 0

    # Nothing to weaken if it does not exist yet: creating a config is not relaxing one.
    [ -f "$file" ] || exit 0
    case "$tool" in Edit|MultiEdit) [ "$(py_config_outside "$file" "$input")" = outside ] && exit 0 ;; esac
  fi

  # Exempt: a marketplace repository (manifest at its git root) edits these files as its product.
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  if [ -n "$cwd" ]; then
    root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || root="$cwd"
    [ -f "$root/.claude-plugin/marketplace.json" ] && exit 0
  fi

  if guard_surface "$kind"; then
    reason="command-guard: $verb $kind (\`$base\`). Confirm this change is intended: it changes what the agent may do or which guards run. CC_CONFIG_GUARD=off turns this prompt off."
    jq -cn --arg r "$reason" \
      '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}' 2>/dev/null
  else
    note="command-guard: noted, not asked — the agent is $verb $kind (\`$base\`); review the change if a failing check went green. CC_CONFIG_GUARD=off turns this note off."
    jq -cn --arg m "$note" '{systemMessage:$m}' 2>/dev/null
  fi
  exit 0
} 2>/dev/null
exit 0
