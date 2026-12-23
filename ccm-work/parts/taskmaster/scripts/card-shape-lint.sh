#!/usr/bin/env bash
# card-shape-lint.sh — author-time STRUCTURAL lint for a role-tagged task card (task-cards `references/card-shape.md`); a legacy bold-label card (no <card> wrapper, a **Verify:** line) passes with a NOTE.
# Misses: whether a card that touches shared state cites its <invariant> or the right <reuse> (agent-graded); whether a <criterion> describes behaviour rather than the diff, whether a reason="…" is true, whether the <change> is right (agent-graded in task-cards); the <verify> text (verify-teeth-lint.sh); <skill> names against the touched files (skills-stamp-lint.sh); whether a UI card has a <walk> line, and a route <walk> on a card whose diff touches no UI file (walked only when its milestone's diff touches UI); a single-quoted or missing <walk> surface (skipped). False FAIL: a route that serves a listed media file (Next.js /icon.png, /opengraph-image.png) is walk-surface; walk the page that shows it.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/card-shape-lint.sh (marketplace repository)

# WHAT IT CATCHES (each -> exit 2, one `card-shape: <reason>` line on stderr per
# finding, every finding reported before exiting):
#   no-shape             : neither a <card> wrapper nor a legacy **Verify:** line
#   missing-section      : one of <goal> <facts> <must> <proof> <depends-on> <agent> absent
#   verify-count         : not exactly one <verify> element
#   verify-multiline     : <verify> opens and closes on different lines (the teeth lint
#                          and the runner read it as ONE line — a wrapped one is unread)
#   no-criterion         : <proof> carries no <criterion> with text (a bare <criterion ref="C3"/> cites, it does not say what passes)
#   criterion-ref        : a <criterion> whose ref= is not one spec criterion id, ref="C<n>"
#   file-mode            : a <file> in <facts> without mode="edit" or mode="create"
#   file-line            : a <file mode="edit"> without line="<n>"
#   must-not-reason      : an element inside <must-not> without a non-empty reason="…"
#   interface-consumer   : an <interface> without consumer="…"
#   interface-kind       : an <interface> without kind= one of payload event factory state
#                          route component signature
#   reuse-shape          : a <reuse> without a non-empty path="…" and symbol="…"
#   invariant-id         : an <invariant> without id="I<n>", or not closed on its own line
#   skill-name           : a <skill> without name="…"
#   agent-vocabulary     : <agent> value outside the closed list in
#                          skills/task-cards/references/agent-tags.md (read at run time,
#                          never copied here; unreadable list -> this ONE check is skipped
#                          with a NOTE, the rest still run)
#   walk-surface         : a <walk> surface ending in a listed image/3D/video/audio extension
#                          (png jpg/jpeg webp gif glb gltf blend fbx obj usdz stl 3mf mp4 webm mov
#                          wav mp3; case-insensitive, before ?/#; http(s) URLs and .svg/.avif pass)
#
# CLI:
#   card-shape-lint.sh --card <card.md>
# Exit codes:
#   0  shape OK (or legacy shape, NOTE printed)
#   2  one or more findings (each on stderr)
#   3  usage error
set -euo pipefail
# Bytes, not characters: in a UTF-8 locale GNU grep drops a line holding a Latin-1 byte as binary, so a check on that line would be skipped.
export LC_ALL=C
# Under pipefail a reader that can stop early (grep -q, head, an awk exit) never sits after a pipe of two or more lines: the writer would die of SIGPIPE and fail the pipe at random. Capture the text, then test it: case, grep < <(printf …) or ${v%%$'\n'*}. Not a here-string: it is a temp file, and where none can be written bash skips the test. A one-line pipe is safe.

_cardlint_target=""
. "$(dirname "$0")/card-lint-record.sh" 2>/dev/null || true
# card_criterion_refs, for criterion-ref alone: without the file that one check is skipped. Tested first: under set -e bash 3.2 exits on sourcing a missing file, || true or not.
[ ! -f "$(dirname "$0")/card-read.sh" ] || . "$(dirname "$0")/card-read.sh"
record_run() {
  [ -n "$_cardlint_target" ] || return 0
  command -v cardlint_write >/dev/null 2>&1 || return 0
  cardlint_write card-shape "$_cardlint_target" "$1"
}

PROG=card-shape
usage() { printf '%s: usage error: %s\n' "$PROG" "$1" >&2; exit 3; }

card=""
while [ $# -gt 0 ]; do
  case "$1" in
    --card) [ $# -ge 2 ] || usage "--card needs an argument"; card="$2"; shift 2 ;;
    -h|--help) grep -E '^#' "$0" | sed 's/^#!.*//; s/^# \{0,1\}//'; exit 0 ;;
    *) usage "unknown argument: $1" ;;
  esac
done
[ -n "$card" ] || usage "need --card <file>"
[ -f "$card" ] || usage "card file not found: $card"
_cardlint_target="$card"

findings=0
finding() { findings=$((findings + 1)); printf '%s: %s\n' "$PROG" "$1" >&2; }

# An indented <card> is a card too, as card-read.sh reads it; beside a **Verify:** label it stays the legacy card it always was.
if ! grep -Eq '^<card( |>)' "$card"; then
  if grep -Eq '\*\*Verify:\*\*' "$card"; then
    printf '%s: NOTE legacy bold-label card (no <card> wrapper) — accepted; task-cards emits the role-tagged shape since taskmaster 0.45.0\n' "$PROG" >&2
    record_run pass
    exit 0
  fi
  if ! grep -Eq '^[[:space:]]*<card([[:space:]]|>)' "$card"; then
    finding "no-shape: neither a <card> wrapper nor a legacy **Verify:** line"
    record_run block
    exit 2
  fi
fi

# block <name> : the lines between <name> and </name>, exclusive of both tags.
# Tags may be indented, and an element may open and close on one line (its body is then the text between the tags).
block() {
  awk -v n="$1" '
    !inb && $0 ~ "^[[:space:]]*<" n "([ >]|$)" {
      line = $0; sub("^[[:space:]]*<" n "[^>]*>", "", line)
      if (line ~ "</" n ">") { sub("</" n ">.*$", "", line); if (line != "") print line; next }
      inb = 1; if (line != "") print line; next }
    inb { if ($0 ~ "^[[:space:]]*</" n ">") { inb = 0; next } print }' "$card" | sed -e 's/^[[:space:]]*//'
}
# tag_lines <name> : each line that opens <name> (indent allowed), with the indent removed.
tag_lines() { grep -E "^[[:space:]]*<$1([ />]|\$)" "$card" | sed -e 's/^[[:space:]]*//' || true; }

for sec in goal facts must proof depends-on agent; do
  grep -Eq "^[[:space:]]*<$sec( |>)" "$card" || finding "missing-section: <$sec>"
done

n=$(grep -c '<verify>' "$card" || true)
if [ "$n" -ne 1 ]; then
  finding "verify-count: expected exactly one <verify>, found $n"
elif ! grep -Eq '<verify>.*</verify>' "$card"; then
  finding "verify-multiline: <verify> must open and close on one line — the teeth lint and the runner read a single line"
fi

if grep -Eq '^[[:space:]]*<proof( |>)' "$card"; then
  proof=$(block proof) || proof=""
  # A bare cite, <criterion ref="C3"/> or <criterion ref="C3"></criterion>, says nothing a worker can check, so it does not count here.
  grep -Eq '<criterion([[:space:]][^>]*[^/>])?>' < <(printf '%s\n' "$proof" | sed -E 's#<criterion[[:space:]][^>]*>[[:space:]]*</criterion>##g') || finding "no-criterion: <proof> carries no <criterion> with text"
  if command -v card_criterion_refs >/dev/null 2>&1; then
    while IFS= read -r l; do
      case "${l#C}" in "$l" | '' | *[!0-9]*) finding "criterion-ref: ref= names one criterion of the spec's ## Success criteria, ref=\"C<n>\"; a card that proves two cites each in its own <criterion> — \"$l\"" ;; esac
    done < <(card_criterion_refs "$card")
  fi
fi

while IFS= read -r l; do
  case "$l" in
    "<file "*)
      if ! printf '%s' "$l" | grep -Eq 'mode="(edit|create)"'; then
        finding "file-mode: <file> in <facts> needs mode=\"edit\" or mode=\"create\" — $l"
      elif printf '%s' "$l" | grep -q 'mode="edit"' && ! printf '%s' "$l" | grep -Eq 'line="[0-9]+"'; then
        finding "file-line: <file mode=\"edit\"> needs line=\"<n>\" — the executor trusts the card, not its memory — $l"
      fi ;;
  esac
done < <(block facts)

while IFS= read -r l; do
  case "$l" in
    "<"[a-z]*)
      printf '%s' "$l" | grep -Eq 'reason="[^"]+"' \
        || finding "must-not-reason: every element in <must-not> carries a non-empty reason=\"…\" — $l" ;;
  esac
done < <(block must-not)

while IFS= read -r l; do
  printf '%s' "$l" | grep -Eq 'consumer="[^"]+"' \
    || finding "interface-consumer: <interface> names who reads it, consumer=\"…\" — $l"
done < <(tag_lines interface)

while IFS= read -r l; do
  printf '%s' "$l" | grep -Eq 'kind="(payload|event|factory|state|route|component|signature)"' \
    || finding "interface-kind: <interface> names what crosses the boundary, kind=\"payload|event|factory|state|route|component|signature\" — $l"
done < <(tag_lines interface)

while IFS= read -r l; do
  printf '%s' "$l" | grep -Eq 'path="[^"]+"' && printf '%s' "$l" | grep -Eq 'symbol="[^"]+"' \
    || finding "reuse-shape: <reuse> names the existing file and symbol to extend, path=\"…\" symbol=\"…\" — $l"
done < <(tag_lines reuse)

while IFS= read -r l; do
  printf '%s' "$l" | grep -Eq '^<invariant id="I[0-9]+">.*</invariant>' \
    || finding "invariant-id: <invariant id=\"I<n>\">…</invariant> on one line, the id from the spec's Shared state & invariants table — $l"
done < <(tag_lines invariant)

while IFS= read -r l; do
  printf '%s' "$l" | grep -Eq 'name="[^"]+"' \
    || finding "skill-name: <skill> needs name=\"…\" — $l"
done < <(tag_lines skill)

vocab_file="$(dirname "$0")/../../../skills/task-cards/references/agent-tags.md"
agent=$(grep -Eo '<agent>[^<]*</agent>' "$card" | sed -e 's/<agent>//' -e 's/<\/agent>//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' || true)
agent=${agent%%$'\n'*}
if [ -n "$agent" ]; then
  if [ -r "$vocab_file" ]; then
    vocab=$(sed -n '/^## Closed vocabulary/,/^## /p' "$vocab_file" | sed -n '/^```$/,/^```$/p' | grep -v '^```' | tr -s ' \n' '\n' | sed '/^$/d')
    grep -qxF -- "$agent" < <(printf '%s\n' "$vocab") \
      || finding "agent-vocabulary: <agent>$agent</agent> is not in the closed list ($(printf '%s' "$vocab" | tr '\n' ' ' | sed 's/ $//'))"
  else
    printf '%s: NOTE agent vocabulary list unreadable at %s — <agent> value not checked\n' "$PROG" "$vocab_file" >&2
  fi
fi

while IFS= read -r l; do
  surf=$(printf '%s' "$l" | sed -n 's/^<walk[^>]*[[:space:]]surface="\([^"]*\)".*/\1/p')
  case "$surf" in http://*|https://*|'') continue ;; esac
  path=$(printf '%s' "${surf%%[?#]*}" | tr 'A-Z' 'a-z')
  if printf '%s' "$path" | grep -Eq '\.(png|jpe?g|webp|gif|glb|gltf|blend|fbx|obj|usdz|stl|3mf|mp4|webm|mov|wav|mp3)$'; then
    finding "walk-surface: <walk> surface is a file, not a route — a look check on a render belongs in the card's <change> (render to PNG, then Read) — $l"
  fi
done < <(tag_lines walk)

if [ "$findings" -gt 0 ]; then
  record_run block
  exit 2
fi
record_run pass
exit 0
