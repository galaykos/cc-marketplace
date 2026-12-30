#!/usr/bin/env bash
# Tests for spec-ledger-lint.sh — the converged-ledger author-time gate.
# Same harness shape as verify-teeth-lint.test.sh: explicit exit codes,
# PASS/FAIL per case, exit 0 only if every case passes.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
lint="$here/../spec-ledger-lint.sh"

[ -x "$lint" ] || { printf 'FAIL: lint not executable at %s\n' "$lint"; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0

# run_case <desc> <expected_rc> <expected_stderr_substr> -- <lint args...>
run_case() {
  desc="$1"; exp_rc="$2"; exp_sub="$3"; shift 3
  set +e
  out=$("$lint" "$@" 2>&1)
  rc=$?
  set -e
  ok=1
  [ "$rc" = "$exp_rc" ] || ok=0
  if [ -n "$exp_sub" ]; then
    grep -q -- "$exp_sub" <<< "$out" || ok=0
  fi
  if [ "$ok" = 1 ]; then
    printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"
    pass=$((pass + 1))
  else
    printf 'FAIL: %s (rc=%s want=%s; out=<%s> want-substr=<%s>)\n' \
      "$desc" "$rc" "$exp_rc" "$out" "$exp_sub"
    fail=$((fail + 1))
  fi
}

mk() { printf '%s\n' "$2" > "$tmp/$1"; }

# 1) converged ledger: every row CLEAR, or ASSUMED because the user handed it over -> pass
mk good.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
| 2 | Who can delete | Owner only | ASSUMED | delegated, round 2: "you pick who can delete" |
## Success criteria
- it works
## Goal
Do the thing.'
run_case "converged ledger passes" 0 "" --spec "$tmp/good.md"

# 2) open UNKNOWN row -> blocked
mk unknown.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
| 3 | Bulk-action UX | ? | UNKNOWN | — |
## Goal
Do the thing.'
run_case "open UNKNOWN row blocked" 2 "open-unknown" --spec "$tmp/unknown.md"

# 3) no ledger section at all -> blocked
mk noledger.md '# Spec
## Goal
Do the thing.
## Success criteria
- it works'
run_case "missing ledger section blocked" 2 "no-ledger" --spec "$tmp/noledger.md"

# 4) ledger section with no data rows -> blocked
mk empty.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
## Goal
Do.'
run_case "empty ledger blocked" 2 "empty-ledger" --spec "$tmp/empty.md"

# 5) row with no status token at all -> blocked (status column dropped)
mk nostatus.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution |
|---|----------|------------|
| 1 | Auth method | Session-based |
## Goal
Do.'
run_case "row without status blocked" 2 "no-status" --spec "$tmp/nostatus.md"

# 6) UNKNOWN as lowercase prose in a question cell does NOT trip the gate
mk prose.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Handle unknown hosts? | Reject with 422 | CLEAR | user, round 1 |
## Success criteria
- it works
## Goal
Do.'
run_case "lowercase unknown in prose passes" 0 "" --spec "$tmp/prose.md"

# 7) ledger heading variants: bare "## Ambiguity ledger" (no "(final)") accepted
mk bare.md '# Spec
## Ambiguity ledger
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Auth | Session | CLEAR | code |
## Success criteria
- it works
## Goal
Do.'
run_case "bare heading accepted" 0 "" --spec "$tmp/bare.md"

# 8) grill's canonical Item header: converged ledger -> pass
mk item-good.md '# Spec
## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
| 2 | Who can delete | Owner only | ASSUMED | delegated, round 2: "you pick who can delete" |
## Success criteria
- it works
## Goal
Do the thing.'
run_case "Item-header converged ledger passes" 0 "" --spec "$tmp/item-good.md"

# 9) grill's canonical Item header: open UNKNOWN row -> blocked
mk item-unknown.md '# Spec
## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
| 3 | Bulk-action UX | ? | UNKNOWN | — |
## Goal
Do the thing.'
run_case "Item-header UNKNOWN row blocked" 2 "open-unknown" --spec "$tmp/item-unknown.md"

# 10a) CLEAR row with a blank Source cell -> blocked
mk nosource.md '# Spec
## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR |  |
## Success criteria
- it works
## Goal
Do.'
run_case "CLEAR row with blank source blocked" 2 "no-source" --spec "$tmp/nosource.md"

# 10b) an em-dash Source on a CLEAR row is not a source either -> blocked
mk dashsource.md '# Spec
## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | — |
## Success criteria
- it works
## Goal
Do.'
run_case "CLEAR row with dash source blocked" 2 "no-source" --spec "$tmp/dashsource.md"

# 10c) an ASSUMED row owes a Source too: the words that handed it over
mk assumed-nosource.md '# Spec
## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Who can delete | Owner only | ASSUMED |  |
## Success criteria
- it works
## Goal
Do.'
run_case "ASSUMED row without source blocked" 2 "assumed-undelegated" --spec "$tmp/assumed-nosource.md"

# 10d) three-column variant has no Source column at all -> lenient, passes
mk nosourcecol.md '# Spec
## Ambiguity ledger (final)
| # | Question | Status |
|---|----------|--------|
| 1 | Auth method | CLEAR |
## Success criteria
- it works
## Goal
Do.'
run_case "table without a Source column passes (documented leniency)" 0 "" --spec "$tmp/nosourcecol.md"

# 10e) converged ledger but no success-criteria heading -> blocked
mk nocriteria.md '# Spec
## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
## Goal
Do.'
run_case "spec without success criteria blocked" 2 "no-criteria" --spec "$tmp/nocriteria.md"

# 12) detail level: guided/exact pass silently, a missing line warns but passes, any other value blocks
base='## Ambiguity ledger (final)
| # | Item | Current understanding | Status | Source |
|---|------|-----------------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
## Success criteria
- it works'
mk dguided.md "# Spec
Detail: guided
## Shared state & invariants
None: one card, no shared state
$base"
run_case "Detail: guided passes" 0 "" --spec "$tmp/dguided.md"
mk dexact.md "# Spec
**Detail:** exact
$base"
run_case "bold **Detail:** exact passes" 0 "" --spec "$tmp/dexact.md"
mk dbad.md "# Spec
Detail: loose
$base"
run_case "Detail: loose blocked" 2 "bad-detail" --spec "$tmp/dbad.md"
mk dnone.md "# Spec
$base"
run_case "no Detail line warns and passes" 0 "WARN no-detail" --spec "$tmp/dnone.md"
set +e; quiet=$("$lint" --spec "$tmp/dguided.md" 2>&1); set -e
[ -z "$quiet" ] && { printf 'PASS: a guided spec prints nothing\n'; pass=$((pass+1)); } || { printf 'FAIL: guided spec printed <%s>\n' "$quiet"; fail=$((fail+1)); }

# 13) Shared state & invariants (grill references/contracts.md): a valid table or None: <reason> passes; a broken shape blocks; absent only warns
inv_hdr='## Shared state & invariants
| ID | Entity / flow | States & transitions | Writer(s) | Invariant | Error meaning |
|---|---|---|---|---|---|'
mk inv-ok.md "# Spec
Detail: exact
$inv_hdr
| I1 | Order | draft → settled | OrderSettler | lock order Batch → Order | OrderLocked = retry |
| I2 | Import poll | GET /imports/{id} | none (read-only) | a poll never enqueues work | 404 = stop polling |
$base"
run_case "invariants table with I<n> rows passes" 0 "" --spec "$tmp/inv-ok.md"
set +e; quiet=$("$lint" --spec "$tmp/inv-ok.md" 2>&1); set -e
[ -z "$quiet" ] && { printf 'PASS: a valid invariants table prints nothing\n'; pass=$((pass+1)); } || { printf 'FAIL: invariants table printed <%s>\n' "$quiet"; fail=$((fail+1)); }
mk inv-none.md "# Spec
Detail: exact
## Shared state & invariants
None:
$base"
run_case "None: with no reason blocked" 2 "invariants-shape: None: carries no reason" --spec "$tmp/inv-none.md"
mk inv-id.md "# Spec
Detail: exact
$inv_hdr
| 1 | Order | draft → settled | OrderSettler | lock order | retry |
$base"
run_case "row id not I<n> blocked" 2 "invariants-shape: row id is not I<n>" --spec "$tmp/inv-id.md"
mk inv-dup.md "# Spec
Detail: exact
$inv_hdr
| I1 | Order | a → b | A | x | y |
| I1 | Batch | a → b | B | z | w |
$base"
run_case "duplicate invariant id blocked" 2 "invariants-shape: duplicate id I1" --spec "$tmp/inv-dup.md"
mk inv-writer.md "# Spec
Detail: exact
$inv_hdr
| I1 | Order | a → b |  | x | y |
$base"
run_case "row with an empty Writer(s) cell blocked" 2 "invariants-shape: row I1 lacks" --spec "$tmp/inv-writer.md"
mk inv-empty.md "# Spec
Detail: exact
## Shared state & invariants
TBD
$base"
run_case "section with neither None: nor rows blocked" 2 "invariants-shape: neither" --spec "$tmp/inv-empty.md"
mk inv-case.md "# Spec
Detail: exact
## Shared State & Invariants
None: one card, no shared state
$base"
run_case "a differently-cased section heading still reads its None: line" 0 "" --spec "$tmp/inv-case.md"
run_case "no invariants section warns and passes" 0 "WARN no-invariants" --spec "$tmp/dexact.md"

# 10b) WP4 holes (review 2026-12-06, TM N10, N13)
mk item-unknown.md '# Spec
## Ambiguity ledger (final)
| Question | Resolution | Status | Source |
|----------|------------|--------|--------|
| Auth method | Session-based | CLEAR | config/auth.php:14 |
| Item catalog sync | open | UNKNOWN | — |
## Success criteria
- it works'
run_case "N10: a data row starting 'Item' with no number column still blocks on UNKNOWN" 2 "open-unknown" --spec "$tmp/item-unknown.md"
mk item-only.md '# Spec
## Ambiguity ledger (final)
| Question | Resolution | Status | Source |
|----------|------------|--------|--------|
| Item catalog sync | one-way | CLEAR | grill round 1 |
## Success criteria
- it works'
run_case "N10 twin: that row, resolved, is a data row (ledger not empty)" 0 "" --spec "$tmp/item-only.md"
mk lower-heading.md '# Spec
## ambiguity LEDGER (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Auth method | Session-based | CLEAR | config/auth.php:14 |
## Success criteria
- it works'
run_case "N13: a differently-cased ledger heading is found" 0 "" --spec "$tmp/lower-heading.md"
mk word-elsewhere.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | What if the answer stays UNKNOWN | ask the user | CLEAR | grill round 2 |
## Success criteria
- it works'
run_case "N13: UNKNOWN in the question cell, CLEAR in the status cell, passes" 0 "" --spec "$tmp/word-elsewhere.md"
mk status-elsewhere.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Is CLEAR wording needed | tbd | TBD | grill round 2 |
## Success criteria
- it works'
run_case "N13: CLEAR in the question cell, no status in the status cell, blocks" 2 "no-status" --spec "$tmp/status-elsewhere.md"

# --- #330 review: an escaped pipe or a pipe inside inline code is not a column break ---
mk escaped-pipe.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Is a \| b allowed | yes | CLEAR | grill round 2 |
## Success criteria
- it works'
run_case "R5: an escaped pipe in the question keeps the Status column" 0 "" --spec "$tmp/escaped-pipe.md"
mk code-pipe.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | What does `a || b` do | short-circuit | CLEAR | grill round 2 |
## Success criteria
- it works'
run_case "R5: a || inside inline code keeps the Status column" 0 "" --spec "$tmp/code-pipe.md"
mk escaped-unknown.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Is a \| b allowed | tbd | UNKNOWN | grill round 2 |
## Success criteria
- it works'
mk mask-needed.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Is a \| b CLEAR | tbd | TBD | grill round 2 |
## Success criteria
- it works'
run_case "R5: an escaped pipe hides no CLEAR in the question from the Status cell" 2 "no-status" --spec "$tmp/mask-needed.md"
mk mask-code.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | What does `a || b` give CLEAR | tbd | TBD | grill round 2 |
## Success criteria
- it works'
run_case "R5: a || in inline code hides no CLEAR in the question from the Status cell" 2 "no-status" --spec "$tmp/mask-code.md"
mk short-row.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | Is CLEAR wording needed | tbd | TBD |
## Success criteria
- it works'
run_case "R5: a row missing its Source cell still reads its Status cell" 2 "no-status" --spec "$tmp/short-row.md"
mk short-row-ok.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | What if it stays UNKNOWN | ask the user | CLEAR |
## Success criteria
- it works'
run_case "R5 twin: a short CLEAR row reads its Status cell, then lacks its Source cell" 2 "no-source" --spec "$tmp/short-row-ok.md"
run_case "R5 twin: an escaped pipe row with UNKNOWN is still open-unknown" 2 "open-unknown" --spec "$tmp/escaped-unknown.md"
mk extra-cells.md '# Spec
## Ambiguity ledger (final)
| # | Question | Resolution | Status | Source |
|---|----------|------------|--------|--------|
| 1 | q | a | b | UNKNOWN | s |
## Success criteria
- it works'
run_case "R5: a row with more cells than the header is read whole, UNKNOWN found" 2 "open-unknown" --spec "$tmp/extra-cells.md"

# 10b) pipefail race (taskmaster 0.68.4): a reader that stopped early (the header awk's exit, head -1 on each First: line and on the
#     invariants check) left its writer to SIGPIPE; under set -e the lint exited 141, which lint-on-write read as clean before 0.68.5,
#     so the violation went unreported. 140 rows of 2 KiB (280 KiB) are past twice any pipe buffer (64 KiB on Linux and macOS): every old run fails.
#     A table with no |---| row has no header line, so the awk exit cannot fire first and each First: line is reached on its own.
rows() { # rows <cells>: 140 rows "| <cells> |", %I% the row number, %F% 2 KiB of x
  awk -v c="$1" 'BEGIN { x = sprintf("%2000s", ""); gsub(/ /, "x", x)
    for (i = 1; i <= 140; i++) { r = c; gsub(/%I%/, i, r); gsub(/%F%/, x, r); printf "| %s |\n", r } }'
}
{ printf '# Spec\n## Ambiguity ledger (final)\n| # | Question | Resolution | Status | Source |\n|---|---|---|---|---|\n'
  rows '%I% | q%I% %F% | a | CLEAR | src.md:%I%'; printf '## Success criteria\n- it works\n'; } > "$tmp/race-clean.md"
run_case "race: a converged 280 KiB ledger passes (the header awk)" 0 "" --spec "$tmp/race-clean.md"
{ printf '# Spec\n## Ambiguity ledger (final)\n'; rows '%I% | q%I% %F% | ? | UNKNOWN | -'; printf '## Success criteria\n- it works\n'; } > "$tmp/race-open.md"
run_case "race: 280 KiB of UNKNOWN rows -> open-unknown, the first named" 2 "open-unknown: .*First: | 1 | q1 x" --spec "$tmp/race-open.md"
{ printf '# Spec\n## Ambiguity ledger (final)\n'; rows '%I% | q%I% %F% | a | PENDING | src'; printf '## Success criteria\n- it works\n'; } > "$tmp/race-nostatus.md"
run_case "race: 280 KiB of rows with no status -> no-status, the first named" 2 "no-status: .*First: | 1 | q1 x" --spec "$tmp/race-nostatus.md"
{ printf '# Spec\n## Ambiguity ledger (final)\n'; rows '%I% | q%I% %F% | a | CLEAR | -'; printf '## Success criteria\n- it works\n'; } > "$tmp/race-nosource.md"
run_case "race: 280 KiB of CLEAR rows with no source -> no-source, the first named" 2 "no-source: .*First: | 1 | q1 x" --spec "$tmp/race-nosource.md"
{ printf '# Spec\n## Ambiguity ledger (final)\n| # | Question | Resolution | Status | Source |\n|---|---|---|---|---|\n| 1 | q | a | CLEAR | src |\n## Success criteria\n- it works\n'
  printf '## Shared state & invariants\n| Id | State | Writer(s) | Reader(s) | Invariant | Card |\n|---|---|---|---|---|---|\n'
  rows 'X%I% | s %F% | w | r | inv | 01'; } > "$tmp/race-inv.md"
run_case "race: 280 KiB of bad invariant rows -> invariants-shape, the first named" 2 "invariants-shape: row id is not I<n>: | X1 | s x" --spec "$tmp/race-inv.md"

# 10c) No temp file can be written (ulimit -f 0, SIGXFSZ ignored). The header read was a here-string (`read … <<< "$(…)"`): under bash 3.2 to 5.0
#     it failed there, set -e exited 1, and lint-on-write read the spec as clean. Bash 5.1 and later pipe a short here-string, so CI's
#     bash 5 cannot show this red; the bash:3.2 container did (taskmaster 0.68.4, PR #347 round 2).
set +e; out=$( (trap '' XFSZ; ulimit -f 0; "$lint" --spec "$tmp/unknown.md") 2>&1 ); rc=$?; set -e
if [ "$rc" = 2 ] && grep -q open-unknown < <(printf '%s' "$out"); then printf 'PASS: no temp file: an open UNKNOWN row is still open-unknown (rc=2)\n'; pass=$((pass + 1))
else printf 'FAIL: no temp file: an open UNKNOWN row (rc=%s want=2; out=<%.300s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi

# 10d) A Latin-1 byte on the Detail: line: in a UTF-8 locale GNU grep drops the line as binary, so a good spec would draw bad-detail ''.
#     Only where that hazard exists.
if [ "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" != "$(printf 'Caf\351')" ]; then
  printf '# Spec\n\nDetail: exact (caf\351)\n\n## Success criteria\n\n- x\n\n## Ambiguity ledger (final)\n\n| # | Item | Status | Source |\n|---|---|---|---|\n| 1 | Rounding | CLEAR | user |\n\n## Shared state & invariants\n\nNone: one card, no shared state.\n' > "$tmp/latin1-detail.md"
  set +e; out=$(LC_ALL=C.UTF-8 "$lint" --spec "$tmp/latin1-detail.md" 2>&1); rc=$?; set -e
  if [ "$rc" = 0 ]; then printf 'PASS: a Latin-1 Detail: line is read in a UTF-8 locale (rc=0)\n'; pass=$((pass + 1))
  else printf 'FAIL: a Latin-1 Detail: line in a UTF-8 locale (rc=%s want=0; out=<%s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi
else printf 'SKIP: Latin-1 Detail: line: grep keeps the line under C.UTF-8 here, so the hazard is absent\n'; fi

# 10e) A non-ASCII Source or Invariant cell counts as content: the awk tables run in the caller's locale, so [[:alnum:]] holds a Cyrillic letter.
#     Only where awk classifies UTF-8 letters (gawk under C.UTF-8; mawk and BWK awk read bytes, where such a cell drew no-source before this change too).
if [ "$(printf 'д\n' | LC_ALL=C.UTF-8 awk '/[[:alnum:]]/ { print "y" }' 2>/dev/null)" = y ]; then
  printf '# Spec\n\nDetail: exact\n\n## Success criteria\n\n- x\n\n## Ambiguity ledger (final)\n\n| # | Item | Status | Source |\n|---|---|---|---|\n| 1 | Округление | CLEAR | пользователь |\n\n## Shared state & invariants\n\nNone: одна карточка.\n' > "$tmp/cyrillic.md"
  set +e; out=$(LC_ALL=C.UTF-8 "$lint" --spec "$tmp/cyrillic.md" 2>&1); rc=$?; set -e
  if [ "$rc" = 0 ]; then printf 'PASS: a Cyrillic Source cell and None: reason count as content (rc=0)\n'; pass=$((pass + 1))
  else printf 'FAIL: a Cyrillic Source cell (rc=%s want=0; out=<%s>)\n' "$rc" "$out"; fail=$((fail + 1)); fi
else printf 'SKIP: Cyrillic Source cell: this awk does not class UTF-8 letters as [[:alnum:]]\n'; fi

# 14) ## Amendments (grill references/amendments.md): each line's form is a NOTE, never a FAIL, and only when the section is there
plain=$(cat "$tmp/dguided.md")
quiet_case() { # <desc> <file>: exit 0 and not one line printed
  set +e; out=$("$lint" --spec "$2" 2>&1); rc=$?; set -e
  if [ "$rc" = 0 ] && [ -z "$out" ]; then printf 'PASS: %s\n' "$1"; pass=$((pass + 1))
  else printf 'FAIL: %s (rc=%s out=<%s>)\n' "$1" "$rc" "$out"; fail=$((fail + 1)); fi
}
two='- 2026-12-10: C3 returns 422, not 400; why: the form library sends 422; cards: 03, 05
- 2026-12-10: C5 dropped; why: the user dropped CSV export; cards: none'
mk am-ok.md "$plain
## Amendments

$two"
quiet_case "two amendments on one day, in form, print nothing" "$tmp/am-ok.md"
{ cat "$tmp/am-ok.md"; printf '\n## Notes\nfree prose here\n'; } > "$tmp/am-next.md"
quiet_case "a section after ## Amendments is not read as amendments" "$tmp/am-next.md"
awk '{ printf "%s\r\n", $0 }' "$tmp/am-ok.md" > "$tmp/am-crlf.md"
run_case "amendments with CRLF endings pass" 0 "" --spec "$tmp/am-crlf.md"
grep -q amendment-form < <("$lint" --spec "$tmp/am-crlf.md" 2>&1 || true) && { echo "FAIL: CRLF amendments draw a NOTE"; fail=$((fail + 1)); } || { echo "PASS: CRLF amendments draw no NOTE"; pass=$((pass + 1)); }
mk am-bullet.md "$plain
## Amendments to the contract
free prose here"
quiet_case "a heading that only starts with Amendments is not the section" "$tmp/am-bullet.md"
for bad in '- C3 returns 422; why: x; cards: 03' '- 2026-12-10: C3 returns 422; cards: 03' '- 2026-12-10: C3 returns 422; why: x' '- 2026-12-10: C3 returns 422; why: x; cards: three' 'C3 was wrong.'; do
  mk am-bad.md "$plain
## Amendments
$bad"
  run_case "a line in another form is a NOTE, exit 0 [$bad]" 0 "^spec-ledger: NOTE amendment-form: .*: $bad\$" --spec "$tmp/am-bad.md"
done
mk am-mixed.md "$plain
## Amendments
$two
- we changed C7"
n=$("$lint" --spec "$tmp/am-mixed.md" 2>&1 | grep -c 'NOTE amendment-form' || true)
if [ "$n" = 1 ]; then echo "PASS: one bad line beside two good ones: one NOTE"; pass=$((pass + 1)); else echo "FAIL: one bad line beside two good ones: $n NOTEs, want 1"; fail=$((fail + 1)); fi
{ cat "$tmp/unknown.md"; printf '## Amendments\n\n%s\n' "$two"; } > "$tmp/am-unknown.md"
run_case "an amended spec is still held to its ledger" 2 "open-unknown" --spec "$tmp/am-unknown.md"

# 15) An amended spec on write (hooks/lint-on-write.sh): a good one and one with a malformed line (a NOTE) draw no feedback; an UNKNOWN row still blocks
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CC_TASKMASTER_LINT CLAUDE_PLUGIN_OPTION_CC_TASKMASTER_LINT
if command -v jq >/dev/null 2>&1; then
  proj="$tmp/proj"; sd="$proj/.cc-artifacts/taskmaster/specs"; mkdir -p "$sd"
  on_write() { jq -nc --arg p "$sd/2026-12-10-x.md" --arg c "$proj" '{hook_event_name:"PostToolUse",tool_name:"Edit",session_id:"S1",cwd:$c,tool_input:{file_path:$p}}' | bash "$here/../../hooks/lint-on-write.sh" 2>/dev/null; }
  for c in am-ok:silent am-mixed:silent am-unknown:blocks; do
    cp "$tmp/${c%:*}.md" "$sd/2026-12-10-x.md"
    got=silent; case "$(on_write)" in *'"decision":"block"'*) got=blocks ;; esac
    if [ "$got" = "${c#*:}" ]; then printf 'PASS: on write, %s: %s\n' "${c%:*}" "$got"; pass=$((pass + 1)); else printf 'FAIL: on write, %s: %s\n' "${c%:*}" "$got"; fail=$((fail + 1)); fi
  done
else printf 'SKIP: on write: jq is required\n'; fi

# 16) A dropped criterion as references/amendments.md has it written: the id kept, so a done card citing it draws no card-set FAIL; twin: the id taken out
cards="$tmp/cards"; mkdir -p "$cards"
printf '# 01 — a\n\n<card id="01">\n<proof>\n<criterion ref="C1">a</criterion>\n<criterion ref="C2"/>\n</proof>\n</card>\n' > "$cards/01-a.md"
for c in 'C2. dropped 2026-12-10: the old text:0' 'the old text, dropped:2'; do
  printf '# Spec\n## Success criteria\n\n- C1. one\n- %s\n\n## Amendments\n\n- 2026-12-10: C2 dropped; why: y; cards: 01\n' "${c%:*}" > "$tmp/dropped.md"
  set +e; out=$(bash "$here/../card-set-lint.sh" --dir "$cards" --spec "$tmp/dropped.md" 2>&1); rc=$?; set -e
  if [ "$rc" = "${c##*:}" ]; then printf 'PASS: card-set-lint on a spec holding [%s]: exit %s\n' "${c%:*}" "$rc"; pass=$((pass + 1))
  else printf 'FAIL: card-set-lint on a spec holding [%s] (rc=%s want=%s; out=<%s>)\n' "${c%:*}" "$rc" "${c##*:}" "$out"; fail=$((fail + 1)); fi
done

# 11) usage errors
run_case "missing --spec is usage error" 3 "usage error" --line "x"
run_case "nonexistent file is usage error" 3 "not found" --spec "$tmp/nope.md"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
