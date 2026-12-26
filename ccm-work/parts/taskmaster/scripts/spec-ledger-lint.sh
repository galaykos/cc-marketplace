#!/usr/bin/env bash
# spec-ledger-lint.sh — author-time gate for grill's core rule, "no spec while the ambiguity ledger holds an UNKNOWN row" (skills/grill/SKILL.md): the spec must embed its final ledger, fully converged, and a `## Success criteria` section.
# Misses: whether the interrogation happened or the rows are truthful (skipping convergence now means fabricating a resolved ledger); a table with no Source column at all (its last cell is the status token, so no-source passes); a ledger with no header named Status, read whole-row (an UNKNOWN anywhere in the row blocks); a second, narrower table in the ledger, whose rows are read against the first table's header (a short row draws no-source).
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/spec-ledger-lint.sh (marketplace repository)

# Checks (each -> exit 2, `spec-ledger: <reason>` on stderr):
#   no-ledger     : spec has no `## Ambiguity ledger (final)` section
#   empty-ledger  : the section holds no data rows
#   open-unknown  : a row carries the UNKNOWN status token
#   no-status     : a data row carries none of CLEAR / ASSUMED / UNKNOWN
#   no-source     : a CLEAR row's Source cell holds no alphanumeric character (empty,
#                   a dash, a "?"), or the row has fewer cells than a header that names Status (Source dropped).
#   assumed-undelegated : an ASSUMED row whose Source does not open with `delegated` (the user's words that handed that choice over) or `hands-off` (a run typed as one). A default, a timeout or a round cap is no answer.
#   no-criteria   : spec has no `## Success criteria` section.
#   bad-detail    : a `Detail:` line whose value is not guided or exact.
#   invariants-shape : a `## Shared state & invariants` section that is neither one
#                   `None: <reason>` line nor a table whose rows carry a unique I<n> id,
#                   six cells and a non-empty Writer(s) and Invariant (grill references/contracts.md).
#   (WARN, exit 0) no-invariants: no `## Shared state & invariants` section at all.
#   (NOTE, exit 0) amendment-form: a line under `## Amendments` that is not one dated amendment (grill references/amendments.md).
#   (WARN, exit 0) no-detail: no `Detail:` line; task-cards then cuts exact cards, today's default.
#
# CLI:
#   spec-ledger-lint.sh --spec <spec.md>
# Exit codes:
#   0  ledger present and converged (every row CLEAR, or ASSUMED by the user's leave)
#   2  violation (reason on stderr)
#   3  usage error (Honest limitation law: .claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws".)
set -euo pipefail
# Under pipefail a reader that can stop early (grep -q, head, an awk exit) never sits after a pipe of two or more lines: the writer would die of SIGPIPE and fail the pipe at random. Capture the text, then test it: case, grep < <(printf …) or ${v%%$'\n'*}. Not a here-string: it is a temp file, and where none can be written bash skips the test. A one-line pipe is safe.

# Run record (card-lint-record.sh), written on both outcomes: the lint ran and what it said, never that the spec is good.
_cardlint_target=""
. "$(dirname "$0")/card-lint-record.sh" 2>/dev/null || true
record_run() { # $1 = verdict. No-op in --line mode: no file to key the record on.
  [ -n "$_cardlint_target" ] || return 0
  command -v cardlint_write >/dev/null 2>&1 || return 0
  cardlint_write spec-ledger "$_cardlint_target" "$1"
}

die_usage() {
  printf 'spec-ledger: usage error: %s\n' "$1" >&2
  exit 3
}

violation() {
  record_run block
  printf 'spec-ledger: %s\n' "$1" >&2
  exit 2
}

spec=""
while [ $# -gt 0 ]; do
  case "$1" in
    --spec)
      [ $# -ge 2 ] || die_usage "--spec needs an argument"
      spec="$2"; shift 2 ;;
    -h|--help)
      grep -E '^#' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *)
      die_usage "unknown argument: $1" ;;
  esac
done

[ -n "$spec" ] || die_usage "need --spec <spec.md>"
[ -f "$spec" ] || die_usage "spec file not found: $spec"
_cardlint_target="$spec"

# The ledger section: from the `## Ambiguity ledger` heading (any level, any case, optional "(final)") to the next `## ` heading or EOF.
section=$(awk '
  tolower($0) ~ /^##+[[:space:]]+ambiguity ledger/ { grab=1; next }
  grab && /^##[^#]/ { exit }
  grab { print }
' "$spec")

[ -n "$section" ] || violation "no-ledger: spec has no '## Ambiguity ledger (final)' section — grill must embed the converged ledger before cards"

# Table rows: the row just above a |---| separator is the header (by position, not by its first word, so a data row starting "Item…" or "Question…" stays data). `H<TAB>header` once, then `R<TAB>row`.
tbl=$(printf '%s\n' "$section" | awk '
  /^\|/ { if ($0 ~ /^\|[[:space:]:|-]+\|?[[:space:]]*$/) { if (held != "" && !hdr) { print "H\t" held; hdr = 1 } held = ""; next }
           if (held != "") print "R\t" held; held = $0; next }
  { if (held != "") print "R\t" held; held = "" }
  END { if (held != "") print "R\t" held }')
header=$(printf '%s\n' "$tbl" | awk -F'\t' '$1 == "H" && !h { h = 1; print $2 }')
# A pipe is no column break when escaped (\|) or inside a backtick span; mask() turns those into \001 before a row is split.
mask='function mask(s,   o, i, c, bt, n) { o = ""; bt = 0; n = length(s)
  for (i = 1; i <= n; i++) { c = substr(s, i, 1)
    if (c == "\\" && substr(s, i + 1, 1) == "|") { o = o "\001"; i++; continue }
    if (c == "`") bt = !bt
    if (c == "|" && bt) c = "\001"
    o = o c }
  return o }
'
# The Status column is read from the header (`<index> <cell count>`); a ledger with no Status header falls back to the whole row.
cols=$(printf '%s' "$header" | awk "$mask"'{ line = $0; sub(/^[[:space:]]*\|/, "", line); sub(/\|[[:space:]]*$/, "", line); n = split(mask(line), f, "|")
  for (i = 1; i <= n; i++) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", f[i]); if (tolower(f[i]) ~ /^status/) { print i, n; exit } } }') || cols=""
statcol=${cols%% *}; ncols=${cols##* }
# `<status cell><TAB><row>` per data row; a row with more cells than the header (a stray pipe) is read whole.
rows=$(printf '%s\n' "$tbl" | awk -F'\t' -v col="${statcol:-0}" -v ncols="${ncols:-0}" "$mask"'$1 == "R" {
  row = $2; line = row; sub(/^[[:space:]]*\|/, "", line); sub(/\|[[:space:]]*$/, "", line); n = split(mask(line), f, "|")
  st = (col > 0 && n >= col && n <= ncols) ? f[col] : row
  gsub(/\001/, "|", st)
  print st "\t" row }')

[ -n "$rows" ] || violation "empty-ledger: ledger section holds no data rows"

open=$(printf '%s\n' "$rows" | awk -F'\t' '$1 ~ /(^|[^[:alnum:]_])UNKNOWN([^[:alnum:]_]|$)/ { print $2 }')
if [ -n "$open" ]; then
  first=${open%%$'\n'*}
  violation "open-unknown: ledger still holds an UNKNOWN row — no spec while an UNKNOWN row holds. First: ${first}"
fi

nostatus=$(printf '%s\n' "$rows" | awk -F'\t' '$1 !~ /(^|[^[:alnum:]_])(CLEAR|ASSUMED)([^[:alnum:]_]|$)/ { print $2 }')
if [ -n "$nostatus" ]; then
  first=${nostatus%%$'\n'*}
  violation "no-status: ledger row carries no CLEAR/ASSUMED status. First: ${first}"
fi

nosource=$(printf '%s\n' "$rows" | awk -F'\t' -v ncols="${ncols:-0}" "$mask"'
  $1 !~ /(^|[^[:alnum:]_])CLEAR([^[:alnum:]_]|$)/ { next }
  {
    line = $2
    sub(/^[[:space:]]*\|/, "", line)
    sub(/[[:space:]]+$/, "", line)
    sub(/\|$/, "", line)
    n = split(mask(line), f, "|")
    # Source is the last column: a row with fewer cells than the header has lost it, so its last cell is not read as one
    src = (ncols > 0 && n < ncols) ? "" : f[n]
    if (src !~ /[[:alnum:]]/) print $2
  }' || true)
if [ -n "$nosource" ]; then
  first=${nosource%%$'\n'*}
  violation "no-source: CLEAR row cites no source — a settled decision must name what settled it. First: ${first}"
fi

undelegated=$(printf '%s\n' "$rows" | awk -F'\t' -v ncols="${ncols:-0}" "$mask"'
  $1 !~ /(^|[^[:alnum:]_])ASSUMED([^[:alnum:]_]|$)/ { next }
  {
    line = $2
    sub(/^[[:space:]]*\|/, "", line); sub(/[[:space:]]+$/, "", line); sub(/\|$/, "", line)
    n = split(mask(line), f, "|")
    src = (ncols > 0 && n < ncols) ? "" : tolower(f[n])
    if (src !~ /^[^[:alnum:]]*(delegated|hands-off)([^[:alnum:]]|$)/) print $2
  }' || true)
if [ -n "$undelegated" ]; then
  first=${undelegated%%$'\n'*}
  violation "assumed-undelegated: an ASSUMED row nobody handed over — ask the user, then write CLEAR with their answer. Only 'delegated — \"<their words>\"' or 'hands-off' may stand in Source. First: ${first}"
fi

grep -qEi '^##+[[:space:]]+Success criteria' "$spec" \
  || violation "no-criteria: spec has no '## Success criteria' section — coverage-check and spec-redteam both read that heading"

# grill's detail question: `Detail: guided|exact` (bold label allowed). Missing only warns, so a spec written before the question existed still converts.
# The Detail line is read as bytes (a Latin-1 byte makes GNU grep drop the line as binary); the awk tables keep the user's locale, so [[:alnum:]] holds a non-ASCII source.
detail=$(LC_ALL=C grep -m1 -E '^(\*\*)?Detail:' "$spec" | LC_ALL=C sed -E 's/^(\*\*)?Detail:(\*\*)?[[:space:]]*//; s/[[:space:]`*].*$//' | tr 'A-Z' 'a-z' || true)
if grep -qE '^(\*\*)?Detail:' "$spec"; then
  case "$detail" in guided|exact) ;; *) violation "bad-detail: 'Detail:' is '${detail}' — grill writes exactly guided or exact" ;; esac
else
  printf 'spec-ledger: WARN no-detail: no Detail: guided|exact line — task-cards will cut exact cards; grill asks this every run\n' >&2
fi

# Shared state & invariants (grill references/contracts.md): absent only warns, so a spec written before the section existed still converts.
inv=$(awk '
  tolower($0) ~ /^##+[[:space:]]+shared state/ { grab=1; next }
  grab && /^##[^#]/ { exit }
  grab { print }
' "$spec")
if grep -qEi '^##+[[:space:]]+Shared state' "$spec"; then
  bad=$(printf '%s\n' "$inv" | awk '
    /^[[:space:]]*(\*\*)?None:/ { none = 1; line = $0; sub(/^[[:space:]]*(\*\*)?None:(\*\*)?[[:space:]]*/, "", line); if (line !~ /[[:alnum:]]/) print "None: carries no reason"; next }
    /^\|/ {
      line = $0; sub(/^[[:space:]]*\|/, "", line); sub(/\|[[:space:]]*$/, "", line); gsub(/\\\|/, "\001", line)
      n = split(line, f, "|")
      for (i = 1; i <= n; i++) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", f[i]); gsub(/\001/, "|", f[i]) }
      if (!hdr) { hdr = 1; for (i = 1; i <= n; i++) { h = tolower(f[i]); if (h == "invariant") ci = i; if (h ~ /^writer/) cw = i }
                  if (!ci || !cw || n < 6) print "header needs six columns incl. Writer(s) and Invariant: " $0; next }
      if (f[1] ~ /^:?-+:?$/) next
      rows++
      if (f[1] !~ /^I[0-9]+$/) { print "row id is not I<n>: " $0; next }
      if (f[1] in seen) print "duplicate id " f[1]
      seen[f[1]] = 1
      if (n < 6 || f[ci] !~ /[[:alnum:]]/ || f[cw] !~ /[[:alnum:]]/) print "row " f[1] " lacks six cells or an empty Writer(s)/Invariant"
    }
    END { if (!none && !rows) print "neither a None: <reason> line nor any data row" }')
  bad=${bad%%$'\n'*}
  [ -z "$bad" ] || violation "invariants-shape: ${bad} — see grill references/contracts.md"
else
  printf 'spec-ledger: WARN no-invariants: no ## Shared state & invariants section — a multi-card spec writes one, or `None: <why>` (grill references/contracts.md)\n' >&2
fi

# Amendments (grill references/amendments.md): one line each. NOTE only, so a spec amended in another form still passes.
LC_ALL=C awk '
  { sub(/\r$/, ""); sub(/[[:space:]]+$/, "") }
  /^##?[[:space:]]/ { grab = (tolower($0) ~ /^##[[:space:]]+amendments$/); next }
  !grab || $0 == "" { next }
  !/^[-*] [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]: [^ ].*; why: [^ ].*; cards: (none|[0-9]+(, *[0-9]+)*)[.]?$/ {
    printf "spec-ledger: NOTE amendment-form: an ## Amendments line is not \"- YYYY-MM-DD: <what changed>; why: <why>; cards: <numbers or none>\": %s\n", $0 }' "$spec" >&2 || true

record_run pass
exit 0
