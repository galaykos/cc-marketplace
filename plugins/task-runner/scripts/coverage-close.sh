#!/usr/bin/env bash
# coverage-close.sh --index <00-INDEX.md> — at run close, joins the index's card table (Status column) with its `## Coverage` table: prints `missing:` for a success criterion none of whose cards is done, `partial:` when only some are, and `uncovered:` for a criterion no card covers. Done is the word `done`: a `skipped` card is closed but not delivered, and a cell that opens with no word of card-status.sh's STATUSES (complete, merged, ✅, empty) prints `status:` with the card, its cell and the card-status.sh call that fixes it, and is not done. Exit 1 on any missing, partial or status line, 0 otherwise, 3 when the index lacks either table, its card table has no numbered rows, or card-status.sh fails.
# Misses: a card marked done whose change does not meet the criterion (the reviewers' job), a criterion row whose cards are named in prose rather than as numbers, a card row in a second card table (taskmaster's index-lint.sh FAILs that table).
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

# The card rows come from card-status.sh, the one parser every task-runner reader of the index shares, and so do the status words.
cs="$(dirname "$0")/card-status.sh"
rows=$(bash "$cs" --index "$idx" --list 2>/dev/null); lrc=$?
case "$lrc" in 0) ;; 1) rows="" ;; *) usage "card-status.sh --list failed (exit $lrc) on $idx, so no card was read" ;; esac
statuses=$(sed -n 's/^STATUSES="\(.*\)"$/\1/p' "$cs" 2>/dev/null)
[ -n "$statuses" ] || usage "no STATUSES line in $cs, so no status word can be checked"

ROWS="$rows" LRC="$lrc" STATUSES="$statuses" LC_ALL=C awk -F'|' '
  function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  function norm(n) { sub(/^0+/, "", n); return n == "" ? "0" : n }
  function show(s) { return length(s) > 70 ? substr(s, 1, 67) "..." : s }
  # The status word a cell opens with, as taskmaster index-lint.sh reads it: one of STATUSES, followed by nothing, a space, ( or :; else "".
  function word(s,   lo, fw, nx) {
    lo = tolower(s); if (!match(lo, /^[a-z_]+/)) return ""
    fw = substr(lo, 1, RLENGTH); nx = substr(lo, RLENGTH + 1, 1)
    if (nx != "" && nx !~ /[ \t(:]/) return ""
    return index(" " ENVIRON["STATUSES"] " ", " " fw " ") ? fw : ""
  }
  BEGIN {
    words = ENVIRON["STATUSES"]; gsub(/ /, ", ", words)
    n = split(ENVIRON["ROWS"], row, "\n")
    for (i = 1; i <= n; i++) {
      t = index(row[i], "\t"); if (!t) continue
      raw = substr(row[i], 1, t - 1); id = norm(raw); cell = substr(row[i], t + 1); w = word(cell)
      if (w == "") { printf "status: card %s: \"%s\" does not open with a task-runner status word (%s), so it is not done; write its true status with card-status.sh --card %s --to <word>, then run coverage-close again\n", raw, show(cell), words, raw; bad = 1 }
      cards[id] = 1; status[id] = tolower(cell); done[id] = (w == "done"); havecards = 1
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
      n = split(by, parts, /[^0-9]+/); k = 0; d = 0; detail = ""
      for (j = 1; j <= n; j++) {
        if (parts[j] == "") continue
        id = norm(parts[j]); k++
        if (id in done && done[id]) d++
        else detail = detail sprintf("%s%s %s", (detail == "" ? "" : ", "), parts[j], (id in status ? status[id] : "has no card row"))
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
