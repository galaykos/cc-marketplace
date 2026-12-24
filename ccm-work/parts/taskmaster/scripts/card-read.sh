#!/usr/bin/env bash
# card-read.sh — how ccm-work's parts/taskmaster/scripts read a card, sourced by card-set-lint.sh, card-paths-lint.sh, hooks/lint-on-write.sh and hooks/card-lint-observe.sh: the card-file block (which file is a card, what it depends on) card_verify_paths (the paths its verify command names) and card_criterion_refs (the spec criteria it cites).
# Misses: whether the card is good (the lints' job); a verify path built from a variable or a glob, one with no directory or no extension, a <verify> element split over lines, a bulleted legacy **Verify:** line; a criterion cited after an unclosed <criterion> in the same <proof>.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/card-read.sh

# Shared block templates/blocks/card-file.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/card-file.md
# cc_card_file <file> [<index>]: status 0 when <file> is a card of its set. Its name opens with a digit and is no 00- file, and it holds a line
# opening <card> or a **Verify:** label, or the index (default: the 00-INDEX.md beside it) names the whole file name, or opens a table row with its number or holds it on a Cards: line (01 is 1).
# cc_card_depends <file> prints the text of the card's own <depends-on>: the first element that opens a line outside a <must-not> block (a
# self-closing <must-not/> opens none) and a ``` or ~~~ fence, which only a line of its own mark, at least as long, closes; it may span lines. A card with none: no output.
# Misses: a notes file the index names, that shares a card's number or that quotes a card; a <depends-on> example that opens a line before the card's own elsewhere, or in a fence nested in one as long.
cc_card_file() {
  local base="${1##*/}" idx="${2:-}" n esc
  case "$base" in 00-*) return 1 ;; [0-9]*.md) ;; *) return 1 ;; esac
  LC_ALL=C grep -Eq '^[[:space:]]*<card([[:space:]]|>)|\*\*Verify:\*\*' "$1" 2>/dev/null && return 0
  if [ -z "$idx" ]; then
    case "$1" in */*) idx="${1%/*}/00-INDEX.md" ;; *) idx=00-INDEX.md ;; esac
  fi
  [ -f "$idx" ] || return 1
  # A whole name only: 1-a.md is not named by 11-a.md; _03-c.md_ in italics is named.
  esc=$(printf '%s' "$base" | LC_ALL=C sed 's/[][\.*^$+?(){}|]/\\&/g')
  LC_ALL=C grep -Eq -- "(^|[^A-Za-z0-9.-])$esc([^A-Za-z0-9-]|$)" "$idx" 2>/dev/null && return 0
  n="${base%.md}"; n="${n%%-*}"
  case "$n" in *[!0-9]*) return 1 ;; esac
  LC_ALL=C grep -Eq "^[[:space:]]*\|[[:space:]]*0*$((10#$n))[[:space:]]*\||^Cards:(.*[^0-9])?0*$((10#$n))([^0-9]|$)" "$idx" 2>/dev/null
}
cc_card_depends() {
  LC_ALL=C awk '{ sub(/\r$/, "") }
    /^[[:space:]]*(```+[^`]*|~~~.*)$/ {
      m = $0; sub(/^[[:space:]]+/, "", m); c = substr(m, 1, 1); n = 0; while (substr(m, n + 1, 1) == c) n++
      if (fence == "") { fence = c; len = n } else if (c == fence && n >= len) fence = ""
      next }
    fence != "" { next }
    !on && !mn && (/^[[:space:]]*<must-not>/ || /^[[:space:]]*<must-not[[:space:]]/ || /^[[:space:]]*<must-not$/) { if (!index($0, "</must-not>") && $0 !~ /^[[:space:]]*<must-not[^>]*\/>/) mn = 1; next }
    mn { if (index($0, "</must-not>")) mn = 0; next }
    !on && (/^[[:space:]]*<depends-on>/ || /^[[:space:]]*<depends-on[[:space:]][^>]*>/) { on = 1; sub(/^[[:space:]]*<depends-on[^>]*>/, "") }
    on { buf = buf " " $0; if (index(buf, "</depends-on>")) { sub(/<\/depends-on>.*/, "", buf); print buf; exit } }' "$1"
}

# card_verify_paths <card>: one repo path per line from the <verify> element, else from a legacy line opening **Verify:**; a pytest node id (tests/test_a.py::test_x) by its file part. Run it under LC_ALL=C.
card_verify_paths() {
  local v
  v=$(grep -m1 -oE '<verify>.*</verify>' "$1" | sed -e 's/<verify>//' -e 's#</verify>##')
  [ -n "$v" ] || v=$(grep -m1 -E '^[[:space:]]*\*\*Verify:\*\*' "$1" | sed -E 's/^[[:space:]]*\*\*Verify:\*\*[[:space:]]*//')
  [ -n "$v" ] || return 0
  # The words a `for w in "a" "b"; do grep "$w" file` loop looks for are data; the files such a loop reads stay paths.
  v=$(printf '%s\n' "$v" | sed -E "s/(for[[:space:]]+([A-Za-z_][A-Za-z0-9_]*)[[:space:]]+in)(([[:space:]]+(\"[^\"]*\"|'[^']*'))+)([[:space:]]*;[[:space:]]*do[[:space:]]+(![[:space:]]+)?grep([[:space:]]+-[A-Za-z0-9-]+)*[[:space:]]+\"?\\$\{?\\2\}?\"?[[:space:]])/\\1 words\\6/g")
  printf '%s\n' "$v" | tr -d '`"'"'" | tr ' =' '\n\n' | sed 's/::.*$//' \
    | grep -E '^[A-Za-z0-9_.@-][A-Za-z0-9_./@-]*/[A-Za-z0-9_.@-]+\.[A-Za-z0-9]{1,6}$' \
    | grep -vE '^(https?|file):|^\.\./|^/|[*?]' | sed 's#^\./##' | sort -u
}

# card_criterion_refs <card>: one line per id the card's <proof> cites with <criterion ref="C3"/> or <criterion ref="C3">text</criterion>, read only where an element
# opens its line or follows another, so a ref quoted in a fence or in a criterion's text is none (a text that quotes </criterion> too ends there). ccm-work's parts/task-runner/scripts/coverage-close.sh holds a copy, checked by index-grammar.test.sh.
card_criterion_refs() {
  LC_ALL=C awk '{ sub(/\r$/, "") }
    /^ ? ? ?(```+[^`]*|~~~.*)$/ { m = $0; sub(/^ */, "", m); m = substr(m, 1, 3); if (fence == "") fence = m; else if (m == fence) fence = ""; next }
    fence != "" { next }
    !on && /^[[:space:]]*<proof([[:space:]>]|$)/ { on = 1; sub(/^[[:space:]]*<proof[^>]*>/, "") }
    !on { next }
    { line = $0; sub(/^[[:space:]]+/, "", line)
      while (line != "") {
        if (crit) {
          i = index(line, "</criterion>"); if (!i) break
          line = substr(line, i + 12); crit = 0
        } else {
          i = index(line, ">"); if (line !~ /^<criterion[[:space:]>\/]/ || !i) break
          tag = substr(line, 1, i); line = substr(line, i + 1)
          if (match(tag, /[[:space:]]ref="[^"]*"/)) print substr(tag, RSTART + 6, RLENGTH - 7)
          else if (match(tag, /[[:space:]]ref=[^[:space:]>]+/)) print substr(tag, RSTART + 5, RLENGTH - 5)
          crit = (tag !~ /\/>$/)
        }
        sub(/^[[:space:]]+/, "", line)
      }
      if (/^[[:space:]]*<\/proof>/ || (!crit && index($0, "</proof>"))) exit }' "$1"
}
