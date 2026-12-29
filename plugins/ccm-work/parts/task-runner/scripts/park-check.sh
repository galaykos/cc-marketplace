#!/usr/bin/env bash
# park-check.sh --index <00-INDEX.md> — at run close, reads the card table's Status column: prints `unclassified:` for a parked card whose status does not open `parked` + one of card-status.sh --reasons (evidence, misspec, needs-user, split, guard); `split-orphan:` for a split naming no child, itself, or a number with no card row, or, when every milestone has a Cards: line, a child on none of them; `status:` for a cell card-status.sh --list --words finds no status word in (merged, complete, ✅, doneish, empty), with the card-status.sh call that fixes it (exit 1 on any of these); and `skipped:` for each skipped card, closed but not delivered, for the closing report to name (exit unaffected). Exit 0 clean, 3 when the index has no card table, its card table has no numbered rows, or card-status.sh fails.
# Misses: a reason that is untrue (`evidence` written over a forecast), a card left pending instead of parked, a card skipped that should have been parked, a split whose children do not add up to the parent, a card row in a second card table (ccm-work's parts/taskmaster/scripts/index-lint.sh FAILs that table).
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/park-check.sh
set -uo pipefail

PROG=park-check
usage() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 3; }
idx=""
while [ $# -gt 0 ]; do
  case "$1" in
    --index) [ $# -ge 2 ] || usage "--index requires a path"; idx=$2; shift 2 ;;
    *) usage "usage: park-check.sh --index <00-INDEX.md>" ;;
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
reasons=$(bash "$cs" --reasons 2>/dev/null) || reasons=""
case "$reasons" in '' | *[!a-z_\ -]*) usage "card-status.sh --reasons printed no park reasons, so no park can be checked" ;; esac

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

# The index itself is read only for its milestones' Cards: lines.
ROWS="$rows" LRC="$lrc" STATUSES="$statuses" REASONS="$reasons" LC_ALL=C awk "$(cc_milestone_awk)"'
  function norm(n) { sub(/^0+/, "", n); return n == "" ? "0" : n }
  function show(s) { return length(s) > 70 ? substr(s, 1, 67) "..." : s }
  BEGIN {
    m = split(ENVIRON["ROWS"], row, "\n")
    for (i = 1; i <= m; i++) {
      # <id> TAB <status word, else -> TAB <cell>; the cell keeps any tab inside it.
      t = index(row[i], "\t"); if (!t) continue
      id = substr(row[i], 1, t - 1); rest = substr(row[i], t + 1); u = index(rest, "\t")
      n++; shown[n] = id; key[n] = norm(id); wd[n] = substr(rest, 1, u - 1); cell[n] = substr(rest, u + 1); rows[norm(id)] = 1
    }
  }
  { sub(/\r$/, "") }
  /^#/ {
    ms = milestone_id($0)
    if (ms != "" && !(ms in msseen)) { msseen[ms] = 1; nms++ }
    next
  }
  ms != "" && /^Cards:/ {
    if (!(ms in mscards)) { mscards[ms] = 1; nmscards++ }
    rest = substr($0, 7)
    while (match(rest, /[0-9]+/)) { c = norm(substr(rest, RSTART, RLENGTH)); rest = substr(rest, RSTART + RLENGTH); if (!(c in cardms)) cardms[c] = ms }
  }
  END {
    if (!n) { print (ENVIRON["LRC"] == "0" ? "park-check: the card table has no numbered card rows" : "park-check: no card table with a Status column") > "/dev/stderr"; exit 3 }
    words = ENVIRON["STATUSES"]; gsub(/ /, ", ", words)
    alt = ENVIRON["REASONS"]; gsub(/ /, "|", alt)
    # A split child goes on a milestone Cards: line, checked as index-lint.sh checks an orphan card: only when every milestone has one.
    allnamed = (nms > 0 && nmscards == nms)
    for (k = 1; k <= n; k++) {
      if (wd[k] == "-") { printf "status: card %s: \"%s\" does not open with a task-runner status word (%s); write its true status with card-status.sh --card %s --to <word>\n", shown[k], show(cell[k]), words, shown[k]; bad = 1; continue }
      st = tolower(cell[k])
      if (wd[k] == "skipped") { printf "skipped: card %s — %s\n", shown[k], cell[k]; continue }
      if (wd[k] != "parked") continue
      rest = st; sub(/^parked/, "", rest); sub(/^[^a-z]+/, "", rest)
      if (match(rest, "^(" alt ")") == 0 || substr(rest, RLENGTH + 1, 1) ~ /[a-z0-9_-]/) {
        printf "unclassified: card %s — %s\n", shown[k], cell[k]; bad = 1; continue
      }
      if (rest !~ /^split/) continue
      sub(/^split/, "", rest); sub(/\).*$/, "", rest)
      m = split(rest, parts, /[^0-9]+/); kids = 0
      pm = (key[k] in cardms) ? "the Cards: line of milestone " cardms[key[k]] ", where card " shown[k] " is" : "the Cards: line of its milestone"
      for (j = 1; j <= m; j++) {
        if (parts[j] == "") continue
        kids++; c = norm(parts[j])
        if (c == key[k]) { printf "split-orphan: card %s names itself as a child\n", shown[k]; bad = 1 }
        else if (!(c in rows)) { printf "split-orphan: card %s names child %s, which has no card row\n", shown[k], parts[j]; bad = 1 }
        else if (allnamed && !(c in cardms)) { printf "split-orphan: card %s'"'"'s child %s is on no milestone'"'"'s Cards: line, so plan-overlap.sh and --tracks never see it; add it to %s\n", shown[k], parts[j], pm; bad = 1 }
      }
      if (!kids) { printf "split-orphan: card %s is split into no child cards\n", shown[k]; bad = 1 }
    }
    exit bad ? 1 : 0
  }' "$idx"
