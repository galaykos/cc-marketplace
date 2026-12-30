#!/usr/bin/env bash
# old-names.sh <file>... — one line per command or skill of the plugins folded into ccm-* that the files name, with what replaced it (old-names.tsv); nothing when they name none. Writes no file, always exits 0.
# Misses: an old plugin named without a colon ("the taskmaster pipeline"), an old folder path, an unreadable file (skipped silently), an entry missing from the table.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/ccm-work/parts/task-runner/scripts/old-names.sh
set -u
table=$(dirname "$0")/old-names.tsv
[ -r "$table" ] || exit 0
files=()
for f in "$@"; do [ -f "$f" ] && [ -r "$f" ] && files+=("$f"); done
[ "${#files[@]}" -gt 0 ] || exit 0
LC_ALL=C awk -F '\t' '
  FILENAME == ARGV[1] { if ($0 !~ /^#/ && NF == 3) { kind[$1] = $2; to[$1] = $3 } next }
  {
    rest = " " $0
    while (match(rest, /[^A-Za-z0-9_.@\/-]\/?[a-z][a-z0-9-]*:[a-z][a-z0-9-]*/)) {
      hit = substr(rest, RSTART + 1, RLENGTH - 1); slash = sub(/^\//, "", hit) ? "/" : ""
      rest = substr(rest, RSTART + RLENGTH)
      if (!(hit in kind) || rest ~ /^[:\/]/) continue
      if (!(hit in form)) { form[hit] = slash; order[++n] = hit } else if (slash != "") form[hit] = slash
    }
  }
  END {
    for (i = 1; i <= n; i++) {
      hit = order[i]; name = form[hit] hit
      if (kind[hit] == "gone") print name " is gone: " to[hit]
      else if (kind[hit] == "guide") print name " is a guide now: " to[hit]
      else print name " is now " form[hit] to[hit]
    }
  }' "$table" "${files[@]}" 2>/dev/null
exit 0
