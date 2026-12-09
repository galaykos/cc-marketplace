#!/usr/bin/env bash
# review-trigger-parity.test.sh — fails when commands/review.md's structural row quotes a trigger other than the definite_trigger of
#   code-architecture:architecture-reviewer in code-architecture/lane.tsv, both read from disk and compared as exact strings.
#   Misses whether the two still mean what the dispatch needs; it compares text only, and needs both plugins in one checkout.
# Why, limits, history: rationale/derivations/plugin-code-review.md § plugins/code-review/scripts/__tests__/review-trigger-parity.test.sh
set -u
here="$(cd "$(dirname "$0")/../.." && pwd)"
review="$here/commands/review.md"
lane="$here/../code-architecture/lane.tsv"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

quoted() { # review.md -> the trigger it quotes, its wrapped lines joined by one space
  awk '{ sub(/^[ \t]+/, ""); sub(/[ \t]+$/, ""); printf "%s ", $0 }' "$1" \
    | sed -n 's/.*lane trigger for its reviewer, "\([^"]*\)".*/\1/p'
}
trigger() { # lane.tsv -> the architecture-reviewer row's definite_trigger
  awk -F'\t' '$1 == "code-architecture:architecture-reviewer" { print $5; exit }' "$1"
}

[ -f "$lane" ] || { echo "FAIL  code-architecture/lane.tsv is missing beside this plugin: $lane"; exit 1; }
q=$(quoted "$review"); t=$(trigger "$lane")
[ -n "$q" ] && ok "review.md quotes code-architecture's lane trigger for its reviewer" \
  || bad "review.md quotes code-architecture's lane trigger for its reviewer" "no quote after 'lane trigger for its reviewer, \"' in $review"
[ -n "$t" ] && ok "lane.tsv has an architecture-reviewer row with a trigger" \
  || bad "lane.tsv has an architecture-reviewer row with a trigger" "no code-architecture:architecture-reviewer row in $lane"
[ -n "$q" ] && [ "$q" = "$t" ] && ok "the quoted trigger is lane.tsv's, character for character" \
  || bad "the quoted trigger is lane.tsv's, character for character" "review.md: [$q] lane.tsv line $(grep -n '^code-architecture:architecture-reviewer' "$lane" | cut -d: -f1): [$t]"

# The comparison has teeth: one word changed on either side reads as drift.
sed 's/drafted or$/written or/' "$review" > "$T/review.md"
[ "$(quoted "$T/review.md")" != "$t" ] && ok "a reworded quote in review.md reads as drift" \
  || bad "a reworded quote in review.md reads as drift" "the copy's quote still equals the lane trigger"
awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "code-architecture:architecture-reviewer" { $5 = $5 " or a test moved" } { print }' "$lane" > "$T/lane.tsv"
[ "$q" != "$(trigger "$T/lane.tsv")" ] && ok "a changed lane trigger reads as drift" \
  || bad "a changed lane trigger reads as drift" "the copy's trigger still equals the quote"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
