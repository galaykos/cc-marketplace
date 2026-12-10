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
