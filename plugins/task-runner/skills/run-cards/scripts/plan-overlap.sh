#!/usr/bin/env bash
# plan-overlap.sh — computes a card set's dependency levels and the same-level card pairs that write one path (a `dir/` entry covers what is under it). --group exits 1 when the named cards cannot run at once (shared path, a dependency, no written file). --index prints each milestone of a 00-INDEX.md as eligible for a track or serial, with the file, dependency or asset/MCP card that decides it.
# Misses: a file a card writes but does not list, a path built from a glob or variable, generated and lock files a build rewrites, a legacy bold-label card's `Files` text (reported as no-files), a milestone `Files:` line that omits a card's file, a card needing an MCP tool that is not tagged `asset`, names no `mcp__` tool or is missing from its milestone's `Cards:` line, a <depends-on> example that opens a line before the card's own outside <must-not> and a code fence, a numbered notes file the index names or that shares a card's number (read as a card) and a card file that holds no <card> or **Verify:** line and that no index names (not read as one), shared ports, databases and caches.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/plan-overlap.sh
set -uo pipefail
# Bytes, not characters: in a UTF-8 locale GNU grep drops a match holding a Latin-1 byte, so a card's <file> path would go unread.
export LC_ALL=C

PROG=plan-overlap
usage() { printf '%s: usage: %s --dir <cards dir> [--group <card,card,...>] | --index <00-INDEX.md>\n' "$PROG" "$PROG" >&2; exit 3; }

dir=""; group=""; has_group=0; index=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) [ $# -ge 2 ] || usage; dir=$2; shift 2 ;;
    --group) [ $# -ge 2 ] || usage; group=$2; has_group=1; shift 2 ;;
    --index) [ $# -ge 2 ] || usage; index=$2; shift 2 ;;
    *) usage ;;
  esac
done
if [ -n "$index" ]; then
  [ -f "$index" ] && [ "$has_group" = 0 ] || usage
  [ -n "$dir" ] || dir=$(dirname "$index")
fi
[ -n "$dir" ] && [ -d "$dir" ] || usage

norm() { local n; n=$(printf '%s' "$1" | sed 's/^0*//'); printf '%s' "${n:-0}"; }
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

facts=""
add() { facts="${facts}$1"$'\n'; }
n=0
for f in "$dir"/[0-9]*.md; do
  [ -f "$f" ] || continue
  base=$(basename "$f")
  cc_card_file "$f" "$index" || continue
  shown=$(grep -m1 -oE '<card id="[^"]+"' "$f" | sed -E 's/<card id="([^"]+)"/\1/')
  [ -n "$shown" ] || shown=$(printf '%s' "$base" | grep -oE '^[0-9]+')
  printf '%s' "$shown" | grep -qE '^[0-9]+$' || continue
  id=$(norm "$shown"); n=$((n + 1))
  add "card	$id	$shown"
  deps=$(cc_card_depends "$f")
  for d in $(printf '%s' "$deps" | tr ',;' '  ' | grep -oE '[0-9]+'); do
    add "dep	$id	$(norm "$d")"
  done
  while IFS= read -r p; do
    [ -n "$p" ] && add "file	$id	${p#./}"
  done < <(grep -oE '<file[^>]*>' "$f" | grep -E 'mode="(edit|create|new)"' | sed -nE 's/.*path="([^"]+)".*/\1/p' | sort -u)
  tag=$(grep -oE '<agent>[^<]*</agent>' "$f" | head -1 | sed -E -e 's#</?agent>##g' -e 's/^[[:space:]]+//' -e 's/[[:space:]]+$//')
  [ -n "$tag" ] || tag=$(grep -oE '\*\*Agent:\*\*[[:space:]]*[A-Za-z-]+' "$f" | head -1 | sed -E 's/^\*\*Agent:\*\*[[:space:]]*//')
  tool=$(grep -oE 'mcp__[A-Za-z0-9_-]+' "$f" | head -1)
  if [ "$tag" = asset ]; then add "mcp	$id	is tagged asset"
  elif [ -n "$tool" ]; then add "mcp	$id	names $tool"; fi
done
[ "$n" -gt 0 ] || { printf '%s: no cards (NN-*.md) in %s\n' "$PROG" "$dir" >&2; exit 3; }

if [ "$has_group" = 1 ]; then
  members=0
  for g in $(printf '%s' "$group" | tr ',' ' '); do
    printf '%s' "$g" | grep -qE '^[0-9]+$' || { printf '%s: --group takes card numbers: %s\n' "$PROG" "$g" >&2; exit 3; }
    add "group	$(norm "$g")	$g"; members=$((members + 1))
  done
  [ "$members" -ge 2 ] || { printf '%s: --group needs at least two cards\n' "$PROG" >&2; exit 3; }
fi

if [ -n "$index" ]; then
  ms=""; found_ms=0
  while IFS= read -r line; do
    line=${line%$'\r'}   # a CRLF index: no path or milestone id ends in CR
    case "$line" in
      '#'*)
        ms=$(printf '%s\n' "$line" | awk "$(cc_milestone_awk)"' { print milestone_id($0) }')
        [ -z "$ms" ] || { found_ms=1; add "ms	$ms"; } ;;
      Files:*)
        [ -n "$ms" ] || continue
        while IFS= read -r p; do
          p=$(printf '%s' "$p" | sed -E -e 's/[[:space:]]*\([^)]*\)//g' -e 's/^[[:space:]]+//' -e 's/[[:space:]]+$//' -e 's/:[0-9]+(-[0-9]+)?$//' -e 's#^\./##')
          [ -n "$p" ] && add "msfile	$ms	$p"
        done < <(printf '%s\n' "${line#Files:}" | tr ',' '\n') ;;
      Cards:*)
        [ -n "$ms" ] || continue
        for c in $(printf '%s' "${line#Cards:}" | grep -oE '[0-9]+'); do add "mscard	$ms	$(norm "$c")"; done ;;
    esac
  done < "$index"
  [ "$found_ms" = 1 ] || { printf '%s: no "### Milestone <id>" heading in %s\n' "$PROG" "$index" >&2; exit 3; }
fi

printf '%s' "$facts" | awk -F'\t' -v grouped="$has_group" -v by_milestone="${index:+1}" '
  $1 == "card"  { shown[$2] = $3; order[++nc] = $2; next }
  $1 == "dep"   { nd[$2]++; dep[$2, nd[$2]] = $3; next }
  $1 == "file"  { nf[$2]++; file[$2, nf[$2]] = $3; next }
  $1 == "group" { member[++ng] = $2; asked[$2] = $3; next }
  $1 == "ms"     { mo[++nm] = $2; next }
  $1 == "msfile" { mf[$2]++; mfile[$2, mf[$2]] = $3; next }
  $1 == "mscard" { mc[$2]++; mcard[$2, mc[$2]] = $3; next }
  $1 == "mcp"    { needs_mcp[$2] = $3; next }
  function shared_file(p,    b) {
    b = p; sub(/.*\//, "", b)
    return b == "marketplace.json" || p == "README.md" || p == "CHANGELOG.md" || p == "ROADMAP.md" || b == "package.json" || b == "package-lock.json" || b ~ /\.lock$/ || index(p, ".github/workflows/") == 1 || index(p, "scripts/") == 1
  }
  function ms_shared(a, b,    i, j, p, q) {
    for (i = 1; i <= mf[a]; i++) for (j = 1; j <= mf[b]; j++) {
      p = mfile[a, i]; q = mfile[b, j]
      if (covers(p, q)) return q
      if (covers(q, p)) return p
    }
    return ""
  }
  function ms_needs(a, b,    i, j) {
    for (i = 1; i <= mc[a]; i++) for (j = 1; j <= mc[b]; j++)
      if ((mcard[a, i] in shown) && (mcard[b, j] in shown) && reach(mcard[a, i], mcard[b, j])) return 1
    return 0
  }
  function level(a,    i, d, l, best) {
    if (a in lv) return lv[a]
    if (a in visiting) { cyclic = 1; return 0 }
    visiting[a] = 1; best = 0
    for (i = 1; i <= nd[a]; i++) {
      d = dep[a, i]
      if (!(d in shown) || d == a) continue
      l = level(d) + 1; if (l > best) best = l
    }
    delete visiting[a]; lv[a] = best; return best
  }
  function reach(a, b,    i, d) {
    if (lv[a] <= lv[b]) return 0
    for (i = 1; i <= nd[a]; i++) {
      d = dep[a, i]
      if (!(d in shown) || d == a) continue
      if (d == b || reach(d, b)) return 1
    }
    return 0
  }
  function covers(p, q) { return p == q || (p ~ /\/$/ && index(q, p) == 1) }
  function shared(a, b,    i, j, p, q) {
    for (i = 1; i <= nf[a]; i++) for (j = 1; j <= nf[b]; j++) {
      p = file[a, i]; q = file[b, j]
      if (covers(p, q)) return q
      if (covers(q, p)) return p
    }
    return ""
  }
  function pair(a, b,    s) {
    s = shared(a, b)
    if (s != "") { printf "overlap: cards %s and %s both write %s\n", shown[a], shown[b], s; found = 1 }
  }
  END {
    max = 0
    for (i = 1; i <= nc; i++) { l = level(order[i]); if (l > max) max = l }
    if (cyclic) { print "plan-overlap: the cards <depends-on> each other in a cycle; card-set-lint.sh names it" > "/dev/stderr"; exit 3 }
    if (by_milestone) {
      for (i = 1; i <= nm; i++) {
        a = mo[i]; why = ""
        if (mf[a] == 0) why = "no Files: line, so nothing proves it disjoint"
        for (k = 1; k <= mf[a] && why == ""; k++) if (shared_file(mfile[a, k])) why = "shared file " mfile[a, k]
        for (j = 1; j <= nm && why == ""; j++) if (j != i) { s = ms_shared(a, mo[j]); if (s != "") why = "overlaps " mo[j] " on " s }
        for (k = 1; k <= mc[a] && why == ""; k++) if (mcard[a, k] in needs_mcp) why = "card " shown[mcard[a, k]] " " needs_mcp[mcard[a, k]] " (track workers hold no MCP tools)"
        printf "milestone %s: %s\n", a, why == "" ? "eligible" : "serial — " why
      }
      for (i = 1; i <= nm; i++) for (j = 1; j <= nm; j++)
        if (i != j && ms_needs(mo[i], mo[j])) printf "after: %s needs %s merged first\n", mo[i], mo[j]
      exit 0
    }
    if (grouped) {
      for (i = 1; i <= ng; i++) if (!(member[i] in shown)) {
        printf "plan-overlap: no card %s in this set\n", asked[member[i]] > "/dev/stderr"; exit 3
      }
      for (i = 1; i <= ng; i++) {
        a = member[i]
        if (nf[a] == 0) { printf "no-files: card %s lists no <file> with a mode, so nothing proves it disjoint\n", shown[a]; found = 1 }
        for (j = i + 1; j <= ng; j++) {
          b = member[j]
          if (reach(a, b)) { printf "dependent: card %s depends on card %s\n", shown[a], shown[b]; found = 1 }
          else if (reach(b, a)) { printf "dependent: card %s depends on card %s\n", shown[b], shown[a]; found = 1 }
          pair(a, b)
        }
      }
      exit found ? 1 : 0
    }
    for (l = 0; l <= max; l++) {
      line = ""
      for (i = 1; i <= nc; i++) if (lv[order[i]] == l) line = line " " shown[order[i]]
      printf "level %d:%s\n", l, line
    }
    for (i = 1; i <= nc; i++) for (j = i + 1; j <= nc; j++)
      if (lv[order[i]] == lv[order[j]]) pair(order[i], order[j])
    for (i = 1; i <= nc; i++) if (nf[order[i]] == 0)
      printf "no-files: card %s lists no <file> with a mode, so nothing proves it disjoint\n", shown[order[i]]
    exit 0
  }'
