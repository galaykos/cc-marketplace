#!/usr/bin/env bash
# index-lint.sh --index <00-INDEX.md> — author-time lint of one card set's index against task-cards references/index-grammar.md, one `index: <reason>: <detail>` line per finding on stderr, exit 2: the first table is the one card table, with rows (first-table, card-table-twice, no-card-table, card-rows); card ids are unique numbers (card-id, card-dup); a status cell opens with a word of ccm-work's parts/task-runner/scripts/card-status.sh (status); no card or Coverage cell holds `\|` (pipe-escape), and no such row has more cells than its header, which a bare | in a cell makes (cell-count); no row outside the card and Coverage tables, an indented one included, opens with a card number (stray-row); the Ultra:/Goal:/Verify:/Milestone:/Tracks: markers sit above that table in the grammar's exact form, once each, a bold or colon-less one named too, and a boost marker's tier well formed (marker, marker-form, marker-dup, marker-conflict, marker-place); each milestone heading has a Files: and a Cards: line naming card rows, every card on one, and at most one Status: line holding a track state (milestone-heading, milestone-dup, milestone-files, milestone-cards, milestone-orphan, milestone-none, milestone-line, milestone-status); ## Coverage has its two columns (coverage-heading, coverage-columns). An optional ## Pipeline section draws `index: NOTE pipeline-…` lines only, which change no exit (a table in it is still held to the table rules above): it is there once and last, and its lines are one `- <phase>: ran — <what>` or `- <phase>: skipped — <why>` per phase. Exit 0 clean, 3 usage, 4 the awk failed (a crash, named on stderr, no verdict).
# Misses: whether a ## Pipeline line is true, an index with no such section (no NOTE), whether a marker belongs (a Verify: range copied from a brief, a boost the user asked for), the cards themselves (card-set-lint.sh), a Files: line that omits a card's file, a status that is untrue, a Coverage row naming a card with no row (coverage-close.sh names it at close), a table inside a code fence (only stray-row skips fenced lines), a marker-like line below the table with another value (`Ultra: false`, `- goal: true north`), a | or `\|` in another table's cell, a bare | in a row that lacks a cell elsewhere (the count comes out even).
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/index-lint.sh
set -uo pipefail

PROG=index-lint
# ccm-work's parts/task-runner/scripts/card-status.sh STATUSES, copied: this lint runs where task-runner is not installed.
# scripts/__tests__/index-grammar.test.sh fails when the two lists differ.
STATUSES="pending in_progress done parked blocked skipped"
# ccm-work's track-orchestration SKILL.md track states (§ Status the orchestrator writes), copied: scripts/__tests__/index-grammar.test.sh fails when they differ.
MSTATES="queued running merged parked"
# The phases a ## Pipeline section logs, in order.
PHASES="scout questions red-team coverage lints"
usage() { printf '%s: usage: %s --index <00-INDEX.md>\n' "$PROG" "$PROG" >&2; exit 3; }

# Shared block templates/blocks/milestone-heading.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/milestone-heading.md
# cc_milestone_awk prints the awk function milestone_id(line), for the head of an awk program: "" when <line> is no milestone heading of a
# 00-INDEX.md; its id, the one token after "Milestone ", on a "## Milestone <id>" heading of any level from ##; the whole line on another ##
# heading that holds "milestone " (## Plan by milestone (overview)), which every reader takes as a milestone and index-lint.sh FAILs.
# Misses: a heading inside a code fence (read as one); "MILESTONE", "Milestones" and a heading ending in "Milestone" are none. Strip a CR first.
cc_milestone_awk() {
  printf '%s\n' 'function milestone_id(s) {
    if (s !~ /^##.*[Mm]ilestone /) return ""
    if (s ~ /^#+ +[Mm]ilestone +[^ ]/) { sub(/^#+ +[Mm]ilestone +/, "", s); sub(/ .*/, "", s) }
    return s
  }'
}

idx=""
while [ $# -gt 0 ]; do
  case "$1" in
    --index) [ $# -ge 2 ] || usage; idx=$2; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$idx" ] && [ -f "$idx" ] || usage

hits=$(LC_ALL=C awk -F'|' -v STATUSES="$STATUSES" -v MSTATES="$MSTATES" -v PHASES="$PHASES" "$(cc_milestone_awk)"'
  function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  function norm(n) { sub(/^0+/, "", n); return n == "" ? "0" : n }
  function show(s) { return length(s) > 70 ? substr(s, 1, 67) "..." : s }
  function fail(s) { hit[++nh] = "index: " s }
  function note(s) { notes[++nn] = "index: NOTE " s }
  # The cells of a row, the blank after its closing | not counted. Split here, not read from NF, which mawk 1.3.4 gave stale.
  function cells(s,   c, n) { n = split(s, c, "|"); return n - 1 - (c[n] ~ /^[ \t]*$/ ? 1 : 0) }
  function split_msg() { return "every reader splits a row at every |, in backticks too; write no | inside a cell, and nothing after the closing | of the row" }
  function listed(l) { gsub(/ /, ", ", l); return l }
  # The word a cell opens with when it is one of vocab (space-separated), else "": a word is followed by nothing, a space, ( or :.
  function word(s, vocab,   lo, fw, nx) {
    lo = tolower(s); if (!match(lo, /^[a-z_]+/)) return ""
    fw = substr(lo, 1, RLENGTH); nx = substr(lo, RLENGTH + 1, 1)
    if (nx != "" && nx !~ /[ \t(:]/) return ""
    return index(" " vocab " ", " " fw " ") ? fw : ""
  }
  # A marker-like line: Ultra:, Goal:, Verify:, Milestone: or Tracks: in any case, indented, bulleted, in bold or italics; or, with no
  #   colon, "ultra true", "goal true", "tracks true" or "verify range" ending the line. Returns the key, out["rest"] the text after it; "" when not one.
  function marker_key(s, out,   t, k, r) {
    t = tolower(s); sub(/^[ \t]*([-*+][ \t]+)?[*_]*/, "", t)
    if (!match(t, /^(ultra|goal|verify|milestone|tracks)/)) return ""
    k = substr(t, 1, RLENGTH); r = substr(t, RLENGTH + 1)
    if (match(r, /^[*_]*[ \t]*:[*_]*/)) { out["rest"] = substr(r, RLENGTH + 1); return k }
    if (k == "milestone" || !match(r, /^[*_]*[ \t]+/)) return ""
    r = substr(r, RLENGTH + 1); sub(/[*_ \t]+$/, "", r)
    if (k == "verify" ? r != "range" : r !~ /^true[ \t]*(\(|—|$)/) return ""
    out["rest"] = r; return k
  }
  # A boost tier is any well-formed (model=<m>[, effort=<e>]): the task-runner role-floors lever sets (model=haiku) by hand.
  #   Only a parenthesis right after "true" is a tier; text after it is a note every reader ignores.
  function tier_ok(s, lean,   t) {
    t = s; sub(/^[A-Za-z]+: true[ \t]*/, "", t)
    if (substr(t, 1, 1) != "(") return 1
    if (t ~ /^\(model=[A-Za-z0-9._-]+(, effort=[a-z]+)?\)/) return 1
    return lean && t ~ /^\(boost=off\)/
  }
  function exact(k, s) {
    if (k == "ultra") return s ~ /^Ultra: true([ \t]|$)/ && tier_ok(s, 0)
    if (k == "goal") return s ~ /^Goal: true([ \t]|$)/ && tier_ok(s, 1)
    if (k == "verify") return s ~ /^Verify: range[ \t]*$/
    if (k == "milestone") return s ~ /^Milestone: [A-Za-z0-9][A-Za-z0-9._-]*[ \t]*$/
    return s ~ /^Tracks: true[ \t]*$/
  }
  # The marker with its value in any letter case, indent, bullet, emphasis, colon or spacing: below the table it is still unread.
  #   An Ultra:/Goal: value is "true" alone or before "(" or "—", so "- goal: true north" is prose.
  function loose(k, r) {
    gsub(/\*/, "", r); sub(/^[ \t_]+/, "", r); sub(/[ \t_]+$/, "", r)
    if (k == "ultra" || k == "goal") return r ~ /^true[ \t]*(\(|—|$)/
    if (k == "verify") return r == "range"
    if (k == "milestone") return r ~ /^[a-z0-9][a-z0-9._-]*$/
    return r == "true"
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
  # One line of the ## Pipeline section.
  function pipeline_line(s,   p) {
    if (s !~ /^- [a-z-]+: (ran|skipped) — [^ \t]/) { note(sprintf("pipeline-line: line %d \"%s\" is not in the log form; write \"- <phase>: ran — <what>\" or \"- <phase>: skipped — <why>\"", NR, show(s))); return }
    p = substr(s, 3); sub(/:.*/, "", p)
    if (!index(" " PHASES " ", " " p " ")) note(sprintf("pipeline-line: line %d names \"%s\", which is no phase (%s)", NR, p, listed(PHASES)))
    else if (p in phase) note(sprintf("pipeline-line: line %d repeats the %s line of line %d", NR, p, phase[p]))
    else phase[p] = NR
  }
  function endtable() { intable = 0; curcard = 0; curcov = 0; curother = 0 }
  # A row no reader reads as a card: in a table that is neither the card nor the Coverage table, or indented (it ends the table).
  function stray(how) {
    if (!infence && trim($2) ~ /^[0-9]+$/) fail(sprintf("stray-row: line %d \"%s\" opens with a card number %s, and no reader reads it; put the card in the card table (line %d), or open the row with no bare number", NR, show($0), how, cardline))
  }
  # A CRLF index reads as LF, as in card-status.sh, coverage-close.sh and the idx_cards of candor gate.sh (each strips the CR first) and the marker reads ([[:space:]]* takes it); assigning $0 re-splits the fields.
  { sub(/\r$/, "") }

  inpipe && !infence && /^\|/ && !pipetab { pipetab = 1; note(sprintf("pipeline-line: line %d: the ## Pipeline section holds a table; write one \"- <phase>: …\" line per phase", NR)) }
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
      curcard = curcov = curother = 0
      if (incov && !covtab) {
        covtab = 1; curcov = 1; covcells = cells($0)
        if (!cr || !cb) fail(sprintf("coverage-columns: the ## Coverage table (line %d) has no \"Success criterion\" and \"Covered by\" columns, which coverage-close.sh reads", NR))
      } else if (cc && sc && !incov) {
        if (!cardtab) {
          cardtab = ntab; ccol = cc; scol = sc; cardline = NR; curcard = 1; cardcells = cells($0)
          if (ntab > 1) fail(sprintf("first-table: the first table (line %d) is not the card table (line %d): readers take the markers only from the lines above the first table", tabline[1], NR))
        } else fail(sprintf("card-table-twice: a second card table at line %d; ccm-work reads only the first (line %d), so list every card there and name each milestone'"'"'s cards on its Cards: line", NR, cardline))
      } else if (cardtab) {
        # The first line of a headerless table is a row too.
        curother = 1; stray("outside the card table")
      }
      next
    }
    if ($0 ~ /^\|[ \t:|-]+$/) next
    if (curcov) {
      if (index($0, "\\|")) fail(sprintf("pipe-escape: line %d \"%s\": coverage-close.sh splits a row at every |, a \\| too, so the Covered by column moves; write the cell without |", NR, show($0)))
      else if (cells($0) > covcells) fail(sprintf("cell-count: line %d \"%s\" has %d cells where the ## Coverage header has %d: %s", NR, show($0), cells($0), covcells, split_msg()))
      next
    }
    if (curother) { stray("outside the card table"); next }
    if (!curcard) next
    cardrows++
    id = trim($ccol)
    wide = (cells($0) > cardcells && !index($0, "\\|")) ? sprintf("has %d cells where the header (line %d) has %d: %s", cells($0), cardline, cardcells, split_msg()) : ""
    if (wide != "" && id !~ /^[0-9]+$/) { fail(sprintf("cell-count: line %d \"%s\" %s", NR, show($0), wide)); next }
    if (id !~ /^[0-9]+$/) { fail(sprintf("card-id: line %d: \"%s\" in the card column is not a card number, so no reader counts this row", NR, show(id))); next }
    k = norm(id)
    if (k in rowline) fail(sprintf("card-dup: card %s (line %d) repeats card %s (line %d)", id, NR, rowid[k], rowline[k]))
    else { rowline[k] = NR; rowid[k] = id; order[++nrow] = k }
    if (index($0, "\\|")) { fail(sprintf("pipe-escape: card %s (line %d): every reader splits a row at every |, a \\| too, so the cells after it shift and the Status column may read another; write the cell without |", id, NR)); next }
    if (wide != "") { fail(sprintf("cell-count: card %s (line %d) %s", id, NR, wide)); next }
    st = trim($scol)
    if (word(st, STATUSES) == "")
      fail(sprintf("status: card %s (line %d): \"%s\" does not open with a task-runner status word (%s)", id, NR, show(st), listed(STATUSES)))
    next
  }

  {
    endtable()
    # A fenced example is no row: stray-row skips lines between ``` or ~~~ fences, as cc_card_depends (templates/blocks/card-file.md) does.
    if ($0 ~ /^[ \t]*(```|~~~)/) { f = $0; sub(/^[ \t]*/, "", f); f = substr(f, 1, 3); if (!infence) { infence = 1; fencech = f } else if (f == fencech) infence = 0 }
    if (cardtab && $0 ~ /^[ \t]+\|/) stray("on an indented line, which ends the table for every reader,")
    k = marker_key($0, mk)
    if (k != "" && !ntab) {
      if (exact(k, $0)) {
        v = $0; sub(/[ \t]+$/, "", v)
        if (!(k in mkline)) { mkline[k] = NR; mkval[k] = v }
        else if (mkval[k] == v) fail(sprintf("marker-dup: line %d repeats the %s marker of line %d; write each marker once", NR, canon(k), mkline[k]))
        else fail(sprintf("marker-conflict: line %d \"%s\" and line %d \"%s\" are one marker with two values, and readers differ on which counts; keep one", mkline[k], show(mkval[k]), NR, show(v)))
      } else if ((k == "ultra" || k == "goal") && $0 ~ /^(Ultra|Goal): true([ \t]|$)/)
        fail(sprintf("marker-form: line %d \"%s\" is read as a boost marker but its tier is malformed, so task-runner falls back to its default tier; write it as \"%s\", a tier as (model=<m>, effort=<e>)", NR, show($0), (k == "ultra" ? canon(k) : "Goal: true (model=auto, effort=xhigh) — ...\" or \"Goal: true (boost=off) — ...")))
      else fail(sprintf("marker: line %d \"%s\" is not read as a marker; write it as \"%s\" at the start of the line, or quote it with \"> \" if it is prose", NR, show($0), canon(k)))
    }
    if (k != "" && ntab && loose(k, mk["rest"])) fail(sprintf("marker-place: line %d \"%s\" sits below the first table (line %d); readers take markers only from the lines above it", NR, show($0), tabline[1]))
  }
  /^#/ {
    close_ms(); pohead = 0
    if ($0 ~ /^## /) { incov = ($0 ~ /^## Coverage[ \t]*$/); covtab = 0 }
    t = tolower($0)
    if (t ~ /^##+[ \t]*coverage/ && $0 !~ /^## Coverage[ \t]*$/)
      fail(sprintf("coverage-heading: line %d \"%s\": coverage-close.sh reads only a \"## Coverage\" heading", NR, show($0)))
    if (!infence) {
      inpipe = ($0 ~ /^## Pipeline[ \t]*$/)
      if (!inpipe) { if (pipeline && !pipeafter) pipeafter = NR }
      else if (!pipeline) pipeline = NR
      else note(sprintf("pipeline-place: line %d is a second ## Pipeline heading (line %d); keep one section", NR, pipeline))
    }
    ms = milestone_id($0)
    if (ms == $0) {
      # A heading every reader takes as a milestone, in another form than the grammar: the lines under it are read there.
      ms = ""; pohead = 1
      fail(sprintf("milestone-heading: line %d \"%s\": plan-overlap.sh reads a ## heading holding \"milestone \" as a milestone; open it with \"Milestone <id> —\" or reword it", NR, show($0)))
    } else if (ms != "") {
      if (ms in msline) fail(sprintf("milestone-dup: milestone %s (line %d) repeats line %d", ms, NR, msline[ms]))
      else { msline[ms] = NR; msorder[++nms] = ms }
    }
    next
  }
  inpipe && !infence && /[^ \t]/ && !/^[ \t]*(```|~~~)/ { pipeline_line($0) }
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
  ms != "" && /^Status:/ {
    if (ms in msstat) fail(sprintf("milestone-status: line %d repeats the Status: line of milestone %s (line %d); the orchestrator replaces it, so keep one", NR, ms, msstat[ms]))
    else msstat[ms] = NR
    if (word(trim(substr($0, 8)), MSTATES) == "")
      fail(sprintf("milestone-status: line %d \"%s\": a milestone'"'"'s Status: line opens with a track state (%s); a card'"'"'s own status goes in its card row", NR, show($0), listed(MSTATES)))
    next
  }
  ms == "" && !pohead && cardtab && /^(Files|Cards):/ {
    fail(sprintf("milestone-none: line %d \"%s\" is under no milestone heading, so plan-overlap.sh never reads it; put it under \"### Milestone <id> — <title>\"", NR, show($0)))
  }
  ms != "" && tolower($0) ~ /^[ \t*-]*(files|cards)[ \t*]*:/ {
    fail(sprintf("milestone-line: line %d \"%s\": plan-overlap.sh reads only a line opening \"Files:\" or \"Cards:\" at its first character", NR, show($0)))
  }
  END {
    close_ms()
    if (!cardtab) fail("no-card-table: no table names a Card (or #) column and a Status column; ccm-work reads card rows only from one")
    else if (!cardrows) fail(sprintf("card-rows: the card table (line %d) has no card rows; ccm-work'"'"'s parts/task-runner/scripts/coverage-close.sh and park-check.sh stop on it (exit 3)", cardline))
    if (("ultra" in mkline) && ("goal" in mkline) && index(mkval["goal"], "(boost=off)"))
      fail(sprintf("marker-conflict: line %d \"%s\" beside line %d \"%s\": goal-lean declines the boost and writes no Ultra: line, while every reader takes the Ultra: line as one; keep one", mkline["ultra"], show(mkval["ultra"]), mkline["goal"], show(mkval["goal"])))
    for (i = 1; i <= nnamed; i++) if (cardtab && !(named[i] in rowline))
      fail(sprintf("milestone-cards: line %d names card %s, which has no row in the card table", namedline[i], named[i]))
    allnamed = (nms > 0)
    for (i = 1; i <= nms; i++) if (!mscards[msorder[i]]) allnamed = 0
    if (allnamed) for (i = 1; i <= nrow; i++) if (!(order[i] in cardms))
      fail(sprintf("milestone-orphan: card %s (line %d) is on no milestone'"'"'s Cards: line", rowid[order[i]], rowline[order[i]]))
    if (pipeline) {
      if (pipeafter || pipeline < cardline) note(sprintf("pipeline-place: the ## Pipeline section (line %d) is not the last one; move it to the end of the file", pipeline))
      np = split(PHASES, ph, " "); gone = ""
      for (i = 1; i <= np; i++) if (!(ph[i] in phase)) gone = gone (gone == "" ? "" : ", ") ph[i]
      if (gone != "") note(sprintf("pipeline-missing: the ## Pipeline section (line %d) has no line for %s; log a phase that did not run as \"- <phase>: skipped — <why>\"", pipeline, gone))
    }
    for (i = 1; i <= nh; i++) print hit[i]
    for (i = 1; i <= nn; i++) print notes[i]
  }' "$idx"); arc=$?
if [ "$arc" -ne 0 ]; then
  printf '%s: awk failed (exit %s) reading %s; no verdict on the index\n' "$PROG" "$arc" "$idx" >&2
  exit 4
fi

# NOTE lines never decide the exit. sed in LC_ALL=C: a quoted line may hold a Latin-1 byte, which grep would call binary.
notes=$(printf '%s\n' "$hits" | LC_ALL=C sed -n '/^index: NOTE /p')
hits=$(printf '%s\n' "$hits" | LC_ALL=C sed '/^index: NOTE /d')
[ -z "$notes" ] || printf '%s\n' "$notes" >&2
if [ -n "$hits" ]; then
  printf '%s\n' "$hits" >&2
  exit 2
fi
exit 0
