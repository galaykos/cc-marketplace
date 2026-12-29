#!/usr/bin/env bash
# coverage-close.sh --index <00-INDEX.md> — at run close, joins the index's card table (Status column) with its `## Coverage` table: prints `missing:` for a success criterion none of whose cards is done, `partial:` when only some are, and `uncovered:` for a criterion no card covers. A criterion's cards are the numbers in its Covered by cell and, when the row opens with an id (`C3.`), the cards beside the index whose <proof> cites it (<criterion ref="C3">) and that have a card row. Done is the word `done`: a `skipped` card is closed but not delivered, and a cell card-status.sh --list --words finds no status word in (complete, merged, ✅, doneish, empty) prints `status:` with the card, its cell and the card-status.sh call that fixes it, and is not done. Exit 1 on any missing, partial or status line, 0 otherwise, 3 when the index lacks either table, its card table has no numbered rows, or card-status.sh fails.
# Misses: an id a card cites that no Coverage row opens with, a row opening with two ids or a range (C1-C3: its Covered by cell alone counts), a card marked done whose change does not meet the criterion (the reviewers' job), a criterion row whose cards are named in prose rather than as numbers, a card row in a second card table (ccm-work's parts/taskmaster/scripts/index-lint.sh FAILs that table); its own table locator, a second copy of card-status.sh's header test, read only to skip card rows.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/coverage-close.sh
set -uo pipefail

PROG=coverage-close
usage() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 3; }
idx=""
while [ $# -gt 0 ]; do
  case "$1" in
    --index) [ $# -ge 2 ] || usage "--index requires a path"; idx=$2; shift 2 ;;
    *) usage "usage: coverage-close.sh --index <00-INDEX.md>" ;;
  esac
done
[ -n "$idx" ] && [ -f "$idx" ] || usage "no index file: ${idx:-<none>}"

# The card rows, their status words and the vocabulary come from card-status.sh, the one parser and classifier every task-runner reader shares.
cs="$(dirname "$0")/card-status.sh"
rows=$(bash "$cs" --index "$idx" --list --words 2>/dev/null); lrc=$?
case "$lrc" in 0) ;; 1) rows="" ;; *) usage "card-status.sh --list failed (exit $lrc) on $idx, so no card was read" ;; esac
statuses=$(bash "$cs" --statuses 2>/dev/null) || statuses=""
case "$statuses" in '' | *[!a-z_\ ]*) usage "card-status.sh --statuses printed no status words, so no status word can be checked" ;; esac
[ -z "$rows" ] || printf '%s\n' "$rows" | awk -F'\t' 'NF < 3 { exit 1 }' || usage "card-status.sh --list --words printed a row with no status-word column"

# card_criterion_refs <card>: one line per id the card's <proof> cites with <criterion ref="C3"/> or <criterion ref="C3">text</criterion>, read only where an element
# opens its line or follows another, so a ref quoted in a fence or in a criterion's text is none (a text that quotes </criterion> too ends there). The same text is in
# ccm-work's parts/taskmaster/scripts/card-read.sh, checked by its index-grammar.test.sh.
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

# <id> TAB <cited criterion>, one line per cite. A set whose cards cite none leaves this empty, and every row is read as before.
refs=""
for f in "$(dirname "$idx")"/[0-9]*.md; do
  base=${f##*/}
  case "$base" in 00-*) continue ;; esac
  [ -f "$f" ] && LC_ALL=C grep -q '<criterion[[:space:]]' "$f" 2>/dev/null || continue
  id=$(LC_ALL=C sed -n 's/^[[:space:]]*<card id="\([^"]*\)".*/\1/p' "$f"); id=${id%%$'\n'*}
  [ -n "$id" ] || id=${base%%[!0-9]*}
  while IFS= read -r c; do
    [ -z "$c" ] || refs="$refs$id	$c
"
  done < <(card_criterion_refs "$f")
done

REFS="$refs" ROWS="$rows" LRC="$lrc" STATUSES="$statuses" LC_ALL=C awk -F'|' '
  function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  function norm(n) { sub(/^0+/, "", n); return n == "" ? "0" : n }
  function cid(x) { sub(/^C0*/, "", x); return x == "" ? "0" : x }
  # The id a Coverage row opens with, C3 of "C3. The export works" or "**C3** …", as its number; "" when it opens with none.
  function row_id(s,   d) {
    if (!match(s, /^C[0-9]+/)) return ""
    d = substr(s, 1, RLENGTH); s = substr(s, RLENGTH + 1); sub(/^[*_`]+/, "", s)
    if (s ~ /^[[:space:]]*(and|or|to|&|\/|-|–|—|\.\.+)[[:space:]]*[*_`]*C[0-9]/) return ""
    return (s == "" || s ~ /^[.):[:space:]]/) ? cid(d) : ""
  }
  function show(s) { return length(s) > 70 ? substr(s, 1, 67) "..." : s }
  BEGIN {
    words = ENVIRON["STATUSES"]; gsub(/ /, ", ", words)
    n = split(ENVIRON["ROWS"], row, "\n")
    for (i = 1; i <= n; i++) {
      # <id> TAB <status word, else -> TAB <cell>; the cell keeps any tab inside it.
      t = index(row[i], "\t"); if (!t) continue
      raw = substr(row[i], 1, t - 1); id = norm(raw); rest = substr(row[i], t + 1)
      u = index(rest, "\t"); w = substr(rest, 1, u - 1); cell = substr(rest, u + 1); if (w == "-") w = ""
      if (w == "") { printf "status: card %s: \"%s\" does not open with a task-runner status word (%s), so it is not done; write its true status with card-status.sh --card %s --to <word>, then run coverage-close again\n", raw, show(cell), words, raw; bad = 1 }
      cards[id] = 1; status[id] = tolower(cell); done[id] = (w == "done"); havecards = 1
    }
    n = split(ENVIRON["REFS"], row, "\n")
    for (i = 1; i <= n; i++) {
      t = index(row[i], "\t"); if (!t) continue
      id = norm(substr(row[i], 1, t - 1)); w = substr(row[i], t + 1)
      if ((id in cards) && w ~ /^C[0-9]+$/ && !((cid(w), id) in cites)) { cites[cid(w), id] = 1; citer[++nciter] = id; cited[nciter] = cid(w) }
    }
  }
  { sub(/\r$/, "") }
  /^## / { insec = ($0 ~ /^## Coverage[[:space:]]*$/); mode = ""; next }
  /^\|/ {
    # A header row: find the columns by name, wherever the table sits.
    if (mode == "" ) {
      cc = sc = cr = cb = 0
      for (i = 2; i <= NF; i++) {
        h = tolower(trim($i))
        if (h == "card" || h == "#") cc = i
        if (h == "status") sc = i
        if (h ~ /^success criteri/) cr = i
        if (h == "covered by") cb = i
      }
      if (insec && cr && cb) { mode = "cov"; covst = sc; next }
      if (!insec && cc && sc) mode = "card"
      next
    }
    if ($0 ~ /^\|[ \t:|-]+$/) next
    if (mode == "card") next
    if (mode == "cov") {
      crit = trim($cr); by = trim($cb); if (crit == "" || !havecards) next
      ncov++; havecov = 1
      n = split(by, parts, /[^0-9]+/); k = 0; d = 0; detail = ""; split("", listed)
      for (j = 1; j <= n; j++) {
        if (parts[j] == "") continue
        id = norm(parts[j]); k++; listed[id] = 1
        if (id in done && done[id]) d++
        else detail = detail sprintf("%s%s %s", (detail == "" ? "" : ", "), parts[j], (id in status ? status[id] : "has no card row"))
      }
      rid = row_id(crit)
      for (j = 1; rid != "" && j <= nciter; j++) {
        id = citer[j]; if (cited[j] != rid || (id in listed)) continue
        listed[id] = 1; k++
        if (done[id]) d++
        else detail = detail sprintf("%s%s %s", (detail == "" ? "" : ", "), id, status[id])
      }
      if (k == 0) { printf "uncovered: %s\n", crit; next }
      if (d == 0) { printf "missing: %s — no covering card is done (%s)\n", crit, detail; bad = 1 }
      else if (d < k) { printf "partial: %s — %d of %d covering cards done (%s)\n", crit, d, k, detail; bad = 1 }
      next
    }
  }
  !/^\|/ { if (mode != "") mode = "" }
  END {
    if (!havecards) { print (ENVIRON["LRC"] == "0" ? "coverage-close: the card table has no numbered card rows" : "coverage-close: no card table with a Status column") > "/dev/stderr"; exit 3 }
    if (!havecov) { print "coverage-close: no ## Coverage table (Success criterion | Covered by)" > "/dev/stderr"; exit 3 }
    exit bad ? 1 : 0
  }' "$idx"
