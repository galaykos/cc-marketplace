#!/usr/bin/env bash
# index-lint.sh --index <00-INDEX.md> — author-time lint of one card set's index against task-cards references/index-grammar.md: the first table is the one card table (a Card or # column, a Status column), card ids are unique numbers, a status cell opens with a word of task-runner's card-status.sh, the Ultra:/Goal:/Verify:/Milestone:/Tracks: markers sit above that table exactly as the grammar writes them, each milestone heading has a Files: and a Cards: line naming card rows (every card in one milestone), a ## Coverage section has its two columns. Exit 2 with one `index: <reason>: <detail>` line per finding on stderr, 0 clean, 3 usage.
# Misses: whether a marker belongs (a Verify: range copied from a brief, a boost the user asked for), the cards themselves (card-set-lint.sh), a Files: line that omits a card's file, a status that is untrue, a Coverage row naming a card with no row (coverage-close.sh names it at close), a table inside a code fence, a marker-like line below the table whose value differs (`Verify: npm test`, `Ultra: false`).
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/index-lint.sh
set -uo pipefail

PROG=index-lint
# task-runner's scripts/card-status.sh STATUSES, copied: this lint runs where task-runner is not installed.
# scripts/__tests__/index-grammar.test.sh fails when the two lists differ.
STATUSES="pending in_progress done parked blocked skipped"
usage() { printf '%s: usage: %s --index <00-INDEX.md>\n' "$PROG" "$PROG" >&2; exit 3; }

idx=""
while [ $# -gt 0 ]; do
  case "$1" in
    --index) [ $# -ge 2 ] || usage; idx=$2; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$idx" ] && [ -f "$idx" ] || usage

hits=$(LC_ALL=C awk -F'|' -v STATUSES="$STATUSES" '
  function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  function norm(n) { sub(/^0+/, "", n); return n == "" ? "0" : n }
  function show(s) { return length(s) > 70 ? substr(s, 1, 67) "..." : s }
  function fail(s) { hit[++nh] = "index: " s }
  # A marker-like line: Ultra:, Goal:, Verify:, Milestone: or Tracks: in any case, indented or bulleted. "" when not one.
  function marker_key(s,   t) {
    t = tolower(s)
    if (t !~ /^[ \t]*([-*+][ \t]+)?(ultra|goal|verify|milestone|tracks)[ \t]*:/) return ""
    sub(/^[ \t]*([-*+][ \t]+)?/, "", t); sub(/[ \t]*:.*/, "", t); return t
  }
  function exact(k, s) {
    if (k == "ultra") return s ~ /^Ultra: true([ \t]|$)/
    if (k == "goal") return s ~ /^Goal: true([ \t]|$)/
    if (k == "verify") return s ~ /^Verify: range[ \t]*$/
    if (k == "milestone") return s ~ /^Milestone: [A-Za-z0-9][A-Za-z0-9._-]*[ \t]*$/
    return s ~ /^Tracks: true[ \t]*$/
  }
  # The exact marker in any letter case, indent, bullet or spacing after the colon: below the table it is still unread.
  function loose(k, s,   t) {
    t = tolower(s); sub(/^[ \t]*([-*+][ \t]+)?/, "", t)
    if (k == "ultra" || k == "goal") return t ~ ("^" k "[ \t]*:[ \t]*true([ \t]|$)")
    if (k == "verify") return t ~ /^verify[ \t]*:[ \t]*range[ \t]*$/
    if (k == "milestone") return t ~ /^milestone[ \t]*:[ \t]*[a-z0-9][a-z0-9._-]*[ \t]*$/
    return t ~ /^tracks[ \t]*:[ \t]*true[ \t]*$/
  }
  function canon(k) {
    if (k == "ultra") return "Ultra: true (model=auto, effort=xhigh)"
    if (k == "goal") return "Goal: true (...)"
    if (k == "verify") return "Verify: range"
    if (k == "milestone") return "Milestone: <overseer milestone id>"
    return "Tracks: true"
  }
  function close_ms() {
    if (ms == "") return
    if (!msfiles[ms]) fail(sprintf("milestone-files: milestone %s (line %d) has no Files: line with a path, so --tracks cannot prove it disjoint and runs it serially", ms, msline[ms]))
    if (!mscards[ms]) fail(sprintf("milestone-cards: milestone %s (line %d) has no Cards: line, so plan-overlap.sh cannot order it against the other milestones", ms, msline[ms]))
    ms = ""
  }
  BEGIN { n = split(STATUSES, w, " "); for (i = 1; i <= n; i++) word[w[i]] = 1; words = STATUSES; gsub(/ /, ", ", words) }
  # A CRLF index reads as LF, as in card-status.sh, coverage-close.sh and the idx_skipped of candor gate.sh (each strips the CR first) and the marker reads ([[:space:]]* takes it); assigning $0 re-splits the fields.
  { sub(/\r$/, "") }

  /^\|/ {
    if (!intable) { intable = 1; ntab++; tabline[ntab] = NR; head = 1 } else head = 0
    if (head) {
      cc = sc = cr = cb = 0
      for (i = 2; i <= NF; i++) {
        h = tolower(trim($i))
        if (!cc && (h == "card" || h == "#")) cc = i
        if (!sc && h == "status") sc = i
        if (h ~ /^success criteri/) cr = i
        if (h == "covered by") cb = i
      }
      curcard = 0
      if (incov) {
        if (!covtab) { covtab = 1; if (!cr || !cb) fail(sprintf("coverage-columns: the ## Coverage table (line %d) has no \"Success criterion\" and \"Covered by\" columns, which coverage-close.sh reads", NR)) }
      } else if (cc && sc) {
        if (!cardtab) {
          cardtab = ntab; ccol = cc; scol = sc; cardline = NR; curcard = 1
          if (ntab > 1) fail(sprintf("first-table: the first table (line %d) is not the card table (line %d): readers take the markers only from the lines above the first table", tabline[1], NR))
        } else fail(sprintf("card-table-twice: a second card table at line %d; task-runner reads only the first (line %d), so list every card there and name each milestone'"'"'s cards on its Cards: line", NR, cardline))
      }
      next
    }
    if (!curcard || $0 ~ /^\|[ \t:|-]+$/) next
    id = trim($ccol)
    if (id !~ /^[0-9]+$/) { fail(sprintf("card-id: line %d: \"%s\" in the card column is not a card number, so no reader counts this row", NR, show(id))); next }
    k = norm(id)
    if (k in rowline) fail(sprintf("card-dup: card %s (line %d) repeats card %s (line %d)", id, NR, rowid[k], rowline[k]))
    else { rowline[k] = NR; rowid[k] = id; order[++nrow] = k }
    st = trim($scol); lo = tolower(st); fw = ""; nx = ""
    if (match(lo, /^[a-z_]+/)) { fw = substr(lo, 1, RLENGTH); nx = substr(lo, RLENGTH + 1, 1) }
    if (!(fw in word) || (nx != "" && nx !~ /[ \t(:]/))
      fail(sprintf("status: card %s (line %d): \"%s\" does not open with a task-runner status word (%s)", id, NR, show(st), words))
    next
  }

  {
    intable = 0; curcard = 0
    k = marker_key($0)
    if (k != "") {
      if (!ntab && !exact(k, $0)) fail(sprintf("marker: line %d \"%s\" is not read as a marker; write it as \"%s\" at the start of the line, or quote it with \"> \" if it is prose", NR, show($0), canon(k)))
      if (ntab && loose(k, $0)) fail(sprintf("marker-place: line %d \"%s\" sits below the first table (line %d); readers take markers only from the lines above it", NR, show($0), tabline[1]))
    }
  }
  /^#/ {
    close_ms()
    if ($0 ~ /^## /) { incov = ($0 ~ /^## Coverage[ \t]*$/); covtab = 0 }
    t = tolower($0)
    if (t ~ /^##+[ \t]*coverage/ && $0 !~ /^## Coverage[ \t]*$/)
      fail(sprintf("coverage-heading: line %d \"%s\": coverage-close.sh reads only a \"## Coverage\" heading", NR, show($0)))
    if ($0 ~ /^##+ +[Mm]ilestone +[^ ]/) {
      ms = $0; sub(/^#+ +[Mm]ilestone +/, "", ms); sub(/ .*/, "", ms)
      if (ms in msline) fail(sprintf("milestone-dup: milestone %s (line %d) repeats line %d", ms, NR, msline[ms]))
      else { msline[ms] = NR; msorder[++nms] = ms }
    } else if ($0 ~ /^##/ && t ~ /milestone /)
      fail(sprintf("milestone-heading: line %d \"%s\": plan-overlap.sh reads a ## heading holding \"milestone \" as a milestone; open it with \"Milestone <id> —\" or reword it", NR, show($0)))
    next
  }
  ms != "" && /^Files:/ {
    rest = substr($0, 7); m = split(rest, p, ",")
    for (i = 1; i <= m; i++) { q = p[i]; gsub(/^[ \t]+|[ \t]+$/, "", q); if (q != "") msfiles[ms]++ }
    next
  }
  ms != "" && /^Cards:/ {
    rest = substr($0, 7); mscards[ms] = 1
    while (match(rest, /[0-9]+/)) {
      c = norm(substr(rest, RSTART, RLENGTH)); rest = substr(rest, RSTART + RLENGTH)
      if (c in cardms && cardms[c] != ms) fail(sprintf("milestone-cards: card %s is on the Cards: line of milestone %s and of milestone %s", c, cardms[c], ms))
      else if (!(c in cardms)) { cardms[c] = ms; named[++nnamed] = c; namedline[nnamed] = NR }
    }
    next
  }
  ms == "" && cardtab && /^(Files|Cards):/ {
    fail(sprintf("milestone-none: line %d \"%s\" is under no milestone heading, so plan-overlap.sh never reads it; put it under \"### Milestone <id> — <title>\"", NR, show($0)))
  }
  ms != "" && tolower($0) ~ /^[ \t*-]*(files|cards)[ \t*]*:/ {
    fail(sprintf("milestone-line: line %d \"%s\": plan-overlap.sh reads only a line opening \"Files:\" or \"Cards:\" at its first character", NR, show($0)))
  }
  END {
    close_ms()
    if (!cardtab) { fail("no-card-table: no table names a Card (or #) column and a Status column; task-runner reads card rows only from one"); }
    for (i = 1; i <= nnamed; i++) if (cardtab && !(named[i] in rowline))
      fail(sprintf("milestone-cards: line %d names card %s, which has no row in the card table", namedline[i], named[i]))
    allnamed = (nms > 0)
    for (i = 1; i <= nms; i++) if (!mscards[msorder[i]]) allnamed = 0
    if (allnamed) for (i = 1; i <= nrow; i++) if (!(order[i] in cardms))
      fail(sprintf("milestone-orphan: card %s (line %d) is on no milestone'"'"'s Cards: line", rowid[order[i]], rowline[order[i]]))
    for (i = 1; i <= nh; i++) print hit[i]
  }' "$idx") || { printf '%s: cannot read %s\n' "$PROG" "$idx" >&2; exit 3; }

if [ -n "$hits" ]; then
  printf '%s\n' "$hits" >&2
  exit 2
fi
exit 0
