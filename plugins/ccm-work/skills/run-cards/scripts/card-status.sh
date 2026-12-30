#!/usr/bin/env bash
# card-status.sh --index <00-INDEX.md> --card NN --to <status> [--reason R] [--detail D] [--children "NN NN"] — writes one card's Status cell atomically (a temp file beside the real file, a symlink's target included, renamed over it with its mode); --list [--words] prints `<id>` TAB [`<status word, else ->` TAB] `<status cell>` per row of the same table, writing nothing (the one card-table parser and status-word classifier every task-runner reader calls: a STATUSES word, whole, then nothing, a space, ( or :; exit 1 with no card table); --statuses, --closed and --reasons print the vocabulary, the words that close a card, and the park reasons, each alone. Refuses (exit 1) an unknown status or card, a park with no reason or no detail, a skip with no detail, a split naming no child, itself or a missing row, a split parent reopened before its children are done, a detail with | or a newline. Exit 0 written, 2 usage or I/O.
# Misses: who calls it (a subagent can run it; only the orchestrator should), a reason that is untrue, a second in_progress card (noted on stderr, still written, since a delegated parallel group has several), two writers at once (the last rename wins), another hard link to the index (keeps the old bytes).
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/card-status.sh
set -uo pipefail

PROG=card-status
STATUSES="pending in_progress done parked blocked skipped"
CLOSED="done parked skipped"
REASONS="evidence misspec needs-user split guard"
die() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 2; }
refuse() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 1; }

idx="" card="" to="" reason="" detail="" children="" list=0 words=0 vocab=""
while [ $# -gt 0 ]; do
  case "$1" in
    --statuses|--closed|--reasons) [ -z "$vocab" ] || die "$vocab and $1 go alone"; vocab=$1; shift ;;
    --list) list=1; shift ;;
    --words) words=1; shift ;;
    --index|--card|--to|--reason|--detail|--children)
      [ $# -ge 2 ] || die "$1 requires a value"
      case "$1" in
        --index) idx=$2 ;; --card) card=$2 ;; --to) to=$2 ;;
        --reason) reason=$2 ;; --detail) detail=$2 ;; --children) children=$2 ;;
      esac
      shift 2 ;;
    *) die "usage: card-status.sh --index <00-INDEX.md> --card NN --to <status> [--reason R] [--detail D] [--children \"NN NN\"] | --index <00-INDEX.md> --list [--words] | --statuses | --closed | --reasons" ;;
  esac
done
if [ -n "$vocab" ]; then
  [ -z "$idx$card$to$reason$detail$children" ] && [ "$list$words" = 00 ] || die "$vocab takes no other argument"
  case "$vocab" in --statuses) printf '%s\n' "$STATUSES" ;; --closed) printf '%s\n' "$CLOSED" ;; --reasons) printf '%s\n' "$REASONS" ;; esac
  exit 0
fi
[ -n "$idx" ] && [ -f "$idx" ] || die "no index file: ${idx:-<none>}"
[ "$list" = 1 ] || [ "$words" = 0 ] || die "--words goes with --list"
[ "$list" = 1 ] || [ -n "$card" ] || die "--card is required"

is_one_of() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }
key_of() { printf '%s' "$1" | sed -E 's/^0+([0-9])/\1/'; }
trim() { local s=$1; s=${s#"${s%%[![:space:]]*}"}; printf '%s' "${s%"${s##*[![:space:]]}"}"; }

[ "$list" = 1 ] || is_one_of "$to" "$STATUSES" || refuse "status is one of ${STATUSES// /, }"

# The first table whose header names a card (or #) column and a status column. One line per row:
# <line number> US <id> US <status word, else nothing> US <status cell>, after a first line holding the status field number.
# Read as bytes (LC_ALL=C), as ccm-work's skills/plan-cards/scripts/index-lint.sh reads the words.
US=$'\037'
table=$(LC_ALL=C awk -F'|' -v US="$US" -v STATUSES="$STATUSES" '
  function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  # The status word a cell opens with: a word of STATUSES, whole, followed by nothing, a space, ( or :; else "" (doneish, parked-later).
  function word(s,   lo, fw, nx) {
    lo = tolower(s); if (!match(lo, /^[a-z_]+/)) return ""
    fw = substr(lo, 1, RLENGTH); nx = substr(lo, RLENGTH + 1, 1)
    if (nx != "" && nx !~ /[ \t(:]/) return ""
    return index(" " STATUSES " ", " " fw " ") ? fw : ""
  }
  { sub(/\r$/, "") }
  done_ { next }
  !/^\|/ { if (sc) done_ = 1; next }
  !sc {
    c = s = 0
    for (i = 2; i <= NF; i++) { h = tolower(trim($i)); if (!c && (h == "card" || h == "#")) c = i; if (!s && h == "status") s = i }
    if (c && s) { cc = c; sc = s; print sc }
    next
  }
  $0 ~ /^\|[ \t:|-]+\|[ \t]*$/ { next }
  { id = trim($cc); st = trim($sc); if (id ~ /^[0-9]+$/) print NR US id US word(st) US st }
' "$idx") || die "cannot read $idx"

scol=$(printf '%s\n' "$table" | head -n1)
rows=$(printf '%s\n' "$table" | tail -n +2)
[ -n "$scol" ] || refuse "the index has no card table with a status column"
if [ "$list" = 1 ]; then
  # The cell is everything after the id (and the word): a tab inside it stays in it. No word prints as -.
  [ -z "$rows" ] || printf '%s\n' "$rows" | awk -F"$US" -v W="$words" '{
    cell = substr($0, length($1 $2 $3) + 4)
    if (W) print $2 "\t" ($3 == "" ? "-" : $3) "\t" cell; else print $2 "\t" cell
  }'
  exit 0
fi
[ -n "$rows" ] || refuse "the index has no card table with a status column"

want=$(key_of "$(trim "$card")")
line="" id="" from="" ids="" others=""
while IFS="$US" read -r n rid rw rst; do
  [ -n "$n" ] || continue
  ids="$ids $rid"
  if [ -z "$line" ] && [ "$(key_of "$rid")" = "$want" ]; then line=$n; id=$rid; from=$rst
  else others="$others$rid$US$rw"$'\n'; fi
done <<<"$rows"
[ -n "$line" ] || refuse "no card $card in the index (cards:$ids)"

word_of() { # <id> — the status word of the row whose key matches (nothing when its cell opens with none); exit 1 with no such row
  local k; k=$(key_of "$1")
  while IFS="$US" read -r n rid rw rst; do
    [ -n "$n" ] && [ "$(key_of "$rid")" = "$k" ] && { printf '%s' "$rw"; return 0; }
  done <<<"$rows"
  return 1
}

# A split parent leaves parked only once every child it names is done.
if [ "$to" != parked ]; then
  named=$(printf '%s' "$from" | grep -ioE '^parked[^[:alnum:]_]+split([^[:alnum:]_][^)]*)?' || true)
  named=${named#*[sS][pP][lL][iI][tT]}
  open=""
  for child in $(printf '%s' "$named" | grep -oE '[0-9]+' || true); do
    [ "$(word_of "$child")" = done ] && continue
    open="${open:+$open, }$child"
  done
  [ -z "$open" ] || refuse "card $id is split and its child $open is not done; finish or park the children first"
fi

detail=$(trim "$detail")
case "$detail" in *'|'*|*$'\n'*|*$'\r'*) refuse "detail must be one line with no | in it" ;; esac
[ "$to" != skipped ] || [ -n "$detail" ] || refuse "a skipped card is one the user dropped: say in --detail what they answered. A card that looks moot to you is a question: --to parked --reason needs-user"

if [ "$to" != parked ]; then
  cell=$to; [ -z "$detail" ] || cell="$to — $detail"
else
  if [ -z "$reason" ] || ! is_one_of "$reason" "$REASONS"; then
    refuse "a parked card names its reason: one of ${REASONS// /, }. \"Too large\" or \"infeasible\" is a forecast, not a reason: make the card's smallest step and run its verify command first"
  fi
  if [ "$reason" != split ]; then
    [ -n "$detail" ] || refuse "parked ($reason) needs a detail: what was tried and the failing line, the mismatch, the question with its options, or the refusal text"
    cell="parked ($reason: $detail)"
  else
    read -r -a kid_list <<<"${children//,/ }"
    kids="${kid_list[*]-}"
    [ -n "$kids" ] || refuse "a split names its child cards in --children; append them to the index first"
    for child in $kids; do
      [ "$(key_of "$child")" != "$(key_of "$id")" ] || refuse "card $id cannot be its own child"
      word_of "$child" >/dev/null || refuse "child $child has no card row; append it to the index first"
    done
    cell="parked (split: $kids)"; [ -z "$detail" ] || cell="$cell — $detail"
  fi
fi

if [ "$to" = in_progress ]; then
  while IFS="$US" read -r rid rw; do
    [ -n "$rid" ] && [ "$rw" = in_progress ] \
      && printf '%s: note: card %s is also in_progress; one card at a time unless its parallel group was delegated\n' "$PROG" "$rid" >&2
  done <<<"$others"
fi

# Through a symlink to its target, never over the link; the temp file beside the real file keeps the rename atomic.
real=$idx; hops=0
while [ -L "$real" ]; do
  hops=$((hops + 1)); [ "$hops" -le 40 ] || die "too many symlinks from $idx"
  link=$(readlink "$real") || die "cannot read the symlink $real"
  case "$link" in /*) real=$link ;; *) real=$(dirname "$real")/$link ;; esac
done
tmp=""
trap 'rm -f "$tmp"' EXIT
trap 'rm -f "$tmp"; exit 2' HUP INT TERM
tmp=$(mktemp "${real}.XXXXXX") || die "cannot write beside $real"
# A copy first, so the temp file has the index's mode; the redirect below keeps it.
cp -p "$real" "$tmp" 2>/dev/null || die "cannot copy $real beside itself"
# Every other byte stays as it was, a missing final newline included.
noeol=0; [ -z "$(tail -c1 "$idx")" ] || noeol=1
CELL=" $cell " awk -F'|' -v OFS='|' -v L="$line" -v S="$scol" -v NOEOL="$noeol" '
  NR == L { cr = sub(/\r$/, ""); $S = ENVIRON["CELL"]; if (cr) $0 = $0 "\r" }
  NR > 1 { print prev }
  { prev = $0 }
  END { if (NR) printf "%s%s", prev, (NOEOL ? "" : "\n") }
' "$idx" >"$tmp" || die "cannot rewrite $idx"
mv -f "$tmp" "$real" || die "cannot write $real"
printf 'card %s: %s → %s\n' "$card" "${from:-(empty)}" "$cell"
