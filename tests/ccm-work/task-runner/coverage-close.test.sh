#!/usr/bin/env bash
# Harness for coverage-close.sh. Load-bearing: a criterion whose only card was parked is reported `missing`,
# one with a parked and a done card `partial`; an all-done index is clean (so the clean verdict is not vacuous,
# the parked case flips the same fixture); only `done` is done, and a word outside card-status.sh's STATUSES is named.
set -u
here=$(cd "$(dirname "$0")" && pwd)
C="$here/../coverage-close.sh"
[ -x "$C" ] || { printf 'FAIL: coverage-close.sh not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

index() { # <status of 01> <status of 02> <status of 03>
  cat <<EOF
# Index

| Card | Title | Size | Depends on | Agent | Parallel group | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 01 | Add the thing | S | none | generic | A | $1 |
| 02 | Wire the thing | S | 01 | generic | B | $2 |
| 03 | Test the thing | S | 02 | generic | C | $3 |

## Coverage

| Success criterion | Covered by | Status |
| --- | --- | --- |
| 1. The thing exists | 01 | covered |
| 2. The thing is wired and tested | 02, 03 | covered (folded) |
| 3. A note nobody built | — | GAP (accepted) |

Accepted gaps: 3.
EOF
}
expect() { # name rc grep
  out=$(bash "$C" --index "$T/00-INDEX.md" 2>&1); rc=$?
  if [ "$rc" = "$2" ] && { [ -z "$3" ] || printf '%s' "$out" | grep -q -- "$3"; }; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}

index 'done (abc123)' 'done (def456)' 'done' > "$T/00-INDEX.md"
expect "all cards done: clean, accepted gap listed" 0 "uncovered: 3. A note nobody built"

index 'complete (abc)' 'merged' '✅ shipped' > "$T/00-INDEX.md"
expect "complete is no status word: named with the call that fixes it, its criterion missing" 1 'status: card 01: "complete (abc)" does not open with a task-runner status word (pending, in_progress, done, parked, blocked, skipped), so it is not done; write its true status with card-status.sh --card 01 --to <word>, then run coverage-close again'
expect "merged is no status word: named" 1 'status: card 02: "merged"'
expect "a check mark is no status word: named" 1 'status: card 03: "✅ shipped"'
expect "none of them counts done" 1 "missing: 2. The thing is wired and tested — no covering card is done (02 merged, 03 ✅ shipped)"
index 'Done(abc)' 'DONE' 'done: landed' > "$T/00-INDEX.md"
expect "done in any letter case, before a space, ( or :, is done" 0 "uncovered: 3."
index 'completed' 'done' 'doneish' | awk '{ printf "%s\r\n", $0 }' > "$T/00-INDEX.md"
expect "a CRLF index: completed and a word glued to done are named" 1 'status: card 03: "doneish"'
expect "a CRLF index: completed is named" 1 'status: card 01: "completed"'

index 'parked — 3 failed cycles' 'done' 'done' > "$T/00-INDEX.md"
expect "only card parked: missing" 1 "missing: 1. The thing exists — no covering card is done (01 parked"

index 'done' 'done' 'halted: suite red' > "$T/00-INDEX.md"
expect "one of two cards halted: partial" 1 "partial: 2. The thing is wired and tested — 1 of 2"

index 'done' 'pending' 'pending' > "$T/00-INDEX.md"
expect "neither card started: missing" 1 "missing: 2."

# A skipped card is closed but not delivered: its criteria are not done.
index 'skipped (the user dropped it)' 'done' 'done' > "$T/00-INDEX.md"
expect "a criterion only a skipped card covers: missing" 1 "missing: 1. The thing exists — no covering card is done (01 skipped (the user dropped it))"

# --- criterion ids: a Coverage row opening with C<n> also counts the cards whose <proof> cites it ---
S="$T/set"; mkdir -p "$S"
cards() { # <refs of 01> <refs of 02> <refs of 03>: the card files, each citing its ids
  local n=0 r id
  rm -f "$S"/0[123]-x.md
  for r in "$@"; do n=$((n + 1)); { printf '# 0%s\n\n<card id="0%s">\n<proof>\n<criterion>c</criterion>\n' "$n" "$n"; for id in $r; do printf '<criterion ref="%s"/>\n' "$id"; done; printf '<verify>x</verify>\n</proof>\n</card>\n'; } > "$S/0$n-x.md"; done
}
ids() { sed -e 's/^| \([123]\)\. /| C\1. /'; }
closes() { # <name> <rc> <stdout, whole>
  out=$(bash "$C" --index "$S/00-INDEX.md" 2>&1); rc=$?
  if [ "$rc|$out" = "$2|$3" ]; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}
index 'done' 'done' 'parked' | ids > "$S/00-INDEX.md"
cards 'C1' 'C2' 'C2'; closes "ids naming the cards the table names: the same lines as before" 1 "partial: C2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)
uncovered: C3. A note nobody built"
cards 'C1' 'C2' 'C1 C3'; closes "two cards cite C1 and the table names one: the parked one makes it partial; a card citing two criteria counts for both" 1 "partial: C1. The thing exists — 1 of 2 covering cards done (3 parked)
partial: C2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)
missing: C3. A note nobody built — no covering card is done (3 parked)"
cards 'C1 C3' 'C2' 'C2'; closes "a criterion the table leaves uncovered and a done card cites is delivered" 1 "partial: C2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)"
cards 'C1' 'C2' 'C2 C03'; closes "C03 is C3: only a parked card cites it, so it is missing" 1 "partial: C2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)
missing: C3. A note nobody built — no covering card is done (3 parked)"
index 'done' 'done' 'parked' > "$S/00-INDEX.md"
closes "ids on the cards, a Coverage table without them: the table alone, as before" 1 "partial: 2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)
uncovered: 3. A note nobody built"
index 'done' 'done' 'parked' | ids > "$S/00-INDEX.md"; cards '' '' ''
closes "ids in the Coverage table, none on the cards: the table alone" 1 "partial: C2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)
uncovered: C3. A note nobody built"
cards 'C1' 'C2' 'C1'; for f in "$S"/*.md; do awk '{ printf "%s\r\n", $0 }' "$f" > "$f.x" && mv "$f.x" "$f"; done
closes "CRLF cards and index: the ids join the same" 1 "partial: C1. The thing exists — 1 of 2 covering cards done (3 parked)
partial: C2. The thing is wired and tested — 1 of 2 covering cards done (03 parked)
uncovered: C3. A note nobody built"
index 'done' 'done' 'parked' | sed -e 's/^| 1\. /| **C1**: /' -e 's/^| 2\. /| C1-C2 /' -e 's/^| 3\. /| C1, C3: /' > "$S/00-INDEX.md"; cards '' '' 'C1'
closes "a bold id joins; a row opening with a range or two ids is read by its Covered by cell alone" 1 "partial: C1**: The thing exists — 1 of 2 covering cards done (3 parked)
partial: C1-C2 The thing is wired and tested — 1 of 2 covering cards done (03 parked)
uncovered: C1, C3: A note nobody built"
for two in 'C3 and C4.' 'C3 – C4' 'C3 & **C4**' 'C3 / C4' 'C3..C4'; do
  index 'done' 'done' 'done' | TWO="$two" awk '/^\| 3\. / { print "| " ENVIRON["TWO"] " A note | — | GAP |"; next } { print }' > "$S/00-INDEX.md"; cards 'C3' 'C2' 'C2'
  out=$(bash "$C" --index "$S/00-INDEX.md" 2>&1)
  case "$out" in "uncovered: C3"*) ok "a row opening \"$two\" holds two ids, so a card citing the first covers nothing" ;; *) bad "a row opening \"$two\" (out=$out)" ;; esac
done
index 'parked' 'done' 'done' | ids > "$S/00-INDEX.md"; cards '' 'C2' 'C2'
printf '# 01\n\n<card id="01">\n<current>\n```\n    ~~~~~^^^\n```\n</current>\n<proof>\n<criterion ref="C2">caf\351</criterion>\n</proof>\n</card>\n' > "$S/01-x.md"
out=$(LC_ALL=C.UTF-8 bash "$C" --index "$S/00-INDEX.md" 2>&1)
case "$out" in *'partial: C2. The thing is wired and tested — 2 of 3 covering cards done (1 parked)'*) ok "a ~~~ line inside a backtick fence, and a Latin-1 byte on the cite's line, hide no cite" ;; *) bad "a ~~~ line or a Latin-1 byte (out=$out)" ;; esac
index 'done' 'done' 'done' | ids > "$S/00-INDEX.md"; cards 'C1' 'C2' 'C2'
printf '# 09 — dropped\n\n<card id="09">\n<proof>\n<criterion ref="C1"/>\n</proof>\n</card>\n' > "$S/09-dropped.md"; printf '# notes\n\n<card id="01">\n<proof>\n<criterion ref="C3"/>\n</proof>\n' > "$S/00-notes.md"
closes "a card file with no card row, and a 00- file, cite for no one" 0 "uncovered: C3. A note nobody built"

{ index 'done' 'done' 'done'; } | sed '/^## Coverage/,$d' > "$T/00-INDEX.md"
expect "no coverage table: usage(3)" 3 "no ## Coverage table"

printf '# empty\n' > "$T/00-INDEX.md"
expect "no card table: usage(3)" 3 "no card table with a Status column"

index 'done' 'done' 'done' | sed '/^| 0[123] |/d' > "$T/00-INDEX.md"
expect "an empty card table: usage(3), named as such, and no criterion line" 3 "the card table has no numbered card rows"
case "$out" in *missing:*) bad "an empty card table prints no missing: line (out=$out)" ;; *) ok "an empty card table prints no missing: line" ;; esac

# card-status.sh failing, printing no vocabulary or no status-word column, is no verdict: exit 3 naming it, never "no card table".
mkdir -p "$T/alone" "$T/fake"; cp "$C" "$T/alone/"; cp "$C" "$T/fake/"
printf '#!/usr/bin/env bash\nprintf "01\\tdone\\n"\n' > "$T/fake/card-status.sh"
index 'done' 'done' 'done' > "$T/00-INDEX.md"
out=$(bash "$T/alone/coverage-close.sh" --index "$T/00-INDEX.md" 2>&1); rc=$?
case "$rc|$out" in "3|coverage-close: card-status.sh --list failed (exit 127)"*) ok "card-status.sh missing: exit 3, named" ;; *) bad "card-status.sh missing (rc=$rc out=$out)" ;; esac
out=$(bash "$T/fake/coverage-close.sh" --index "$T/00-INDEX.md" 2>&1); rc=$?
case "$rc|$out" in "3|coverage-close: card-status.sh --statuses printed no status words"*) ok "a card-status.sh printing no vocabulary: exit 3, named" ;; *) bad "no vocabulary (rc=$rc out=$out)" ;; esac
printf '#!/usr/bin/env bash\ncase "$1" in --statuses) echo "pending done" ;; *) printf "01\\tdone\\n" ;; esac\n' > "$T/fake/card-status.sh"
out=$(bash "$T/fake/coverage-close.sh" --index "$T/00-INDEX.md" 2>&1); rc=$?
case "$rc|$out" in "3|coverage-close: card-status.sh --list --words printed a row with no status-word column"*) ok "a card-status.sh with no word column: exit 3, named" ;; *) bad "no word column (rc=$rc out=$out)" ;; esac

out=$(bash "$C" --index "$T/nope.md" 2>&1); rc=$?
[ "$rc" = 3 ] && ok "missing index file: usage(3)" || bad "missing index (rc=$rc)"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
