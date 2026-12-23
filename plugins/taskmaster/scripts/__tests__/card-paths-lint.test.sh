#!/usr/bin/env bash
# Tests for card-paths-lint.sh: the retro 2026-11-05 card misses (an unreplaced __B__, a verify target that
# does not exist, an edited file that does not exist) exit 2, and their neighbours that must stay clean exit 0.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); lint="$here/../card-paths-lint.sh"
[ -x "$lint" ] || { printf 'FAIL: lint not executable at %s\n' "$lint"; exit 1; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
R="$WS/repo"; mkdir -p "$R/app/Models" "$R/tests/Feature" "$R/cards" "$R/Assets/Scripts"
git -C "$R" init -q 2>/dev/null
printf '<?php\n' > "$R/app/Models/Report.php"; printf '<?php\n' > "$R/tests/Feature/ReportTest.php"
export CC_CARDLINT_DIR="$WS/records"
pass=0; fail=0
card() { # name verify-line [extra lines] -> path
  local f="$R/cards/$1.md"; shift
  { printf '<card id="x">\n<facts>\n'; printf '%s\n' "${@:2}"; printf '</facts>\n<proof><verify>%s</verify></proof>\n</card>\n' "$1"; } > "$f"
  printf '%s' "$f"
}
case_() { # desc want-rc want-substr card
  local out rc; out=$("$lint" --card "$4" --root "$R" 2>&1); rc=$?
  if [ "$rc" = "$2" ] && { [ -z "$3" ] || grep -qF -- "$3" <<< "$out"; }; then pass=$((pass+1)); printf 'PASS: %s\n' "$1"
  else fail=$((fail+1)); printf 'FAIL: %s (rc=%s want=%s out=<%s>)\n' "$1" "$rc" "$2" "$out"; fi
}

case_ "clean: an edited file and a verify target that exist" 0 "" \
  "$(card 01 'vendor/bin/pest tests/Feature/ReportTest.php --filter=totals' '<file path="app/Models/Report.php" line="12" mode="edit">totals</file>')"
case_ "retro: __B__ left in a verify line" 2 "placeholder: __B__" \
  "$(card 02 'flock __B____B__ vendor/bin/pest tests/Feature/ReportTest.php' '<file path="app/Models/Report.php" line="3" mode="edit">x</file>')"
case_ "an all-caps {{CARD_ID}} token is a placeholder" 2 "placeholder: {{CARD_ID}}" \
  "$(card 03 'vendor/bin/pest tests/Feature/ReportTest.php' '<file path="app/Models/Report.php" line="3" mode="edit">see {{CARD_ID}}</file>')"
case_ "neighbour: PHP __DIR__ and a Blade {{ \$user->name }} are code, not tokens" 0 "" \
  "$(card 04 'vendor/bin/pest tests/Feature/ReportTest.php' '<file path="app/Models/Report.php" line="3" mode="edit">require __DIR__ and render {{ $user->name }}</file>')"
case_ "retro: card 09's verify names a test file that does not exist" 2 "verify-target-missing: tests/Feature/CardNineTest.php" \
  "$(card 09 'vendor/bin/pest tests/Feature/CardNineTest.php' '<file path="app/Models/Report.php" line="3" mode="edit">x</file>')"
case_ "neighbour: a verify target this card creates is fine" 0 "" \
  "$(card 10 'vendor/bin/pest tests/Feature/NewTest.php' '<file path="tests/Feature/NewTest.php" mode="create"/>')"
card 11 'vendor/bin/pest tests/Feature/Sibling.php' '<file path="tests/Feature/Sibling.php" mode="create"/>' >/dev/null
case_ "neighbour: a verify target a sibling card creates is fine" 0 "" \
  "$(card 12 'vendor/bin/pest tests/Feature/Sibling.php' '<file path="app/Models/Report.php" line="3" mode="edit">x</file>')"
case_ "words a grep loop looks for are not paths it runs" 0 "" \
  "$(card 13 'for w in "data/list.sqlite" "npm test"; do grep -qF "$w" app/Models/Report.php || exit 1; done')"
case_ "files a grep loop reads are paths" 2 "verify-target-missing: app/Gone.php" \
  "$(card 15 'for f in "app/Gone.php" "app/Models/Report.php"; do grep -q "strict_types" "$f" || exit 1; done')"
case_ "a loop that runs its words still names paths" 2 "verify-target-missing: tests/Feature/Gone.php" \
  "$(card 14 'for t in "tests/Feature/Gone.php" "tests/Feature/ReportTest.php"; do vendor/bin/pest "$t"; done')"
printf '<?php\nfinal class Money { public static function sum(array $a) {} }\n' > "$R/app/Models/Money.php"
case_ "a <reuse> path and symbol that exist pass" 0 "" \
  "$(card 14 'vendor/bin/pest tests/Feature/ReportTest.php' '<reuse path="app/Models/Money.php" symbol="Money::sum">totals round here</reuse>')"
case_ "a <reuse> path that does not exist blocks" 2 "reuse-missing: app/Support/InFlight.php" \
  "$(card 15 'vendor/bin/pest tests/Feature/ReportTest.php' '<reuse path="app/Support/InFlight.php" symbol="InFlight::STATES">in-flight set</reuse>')"
case_ "a <reuse> symbol missing from its file only warns" 0 "WARN reuse-symbol: Money::refund" \
  "$(card 16 'vendor/bin/pest tests/Feature/ReportTest.php' '<reuse path="app/Models/Money.php" symbol="Money::refund">x</reuse>')"
printf 'export class Money { sum(a) {} }\n' > "$R/app/Models/money.ts"
case_ "a dotted symbol is looked up by its last segment" 0 "" \
  "$(card 17 'vendor/bin/pest tests/Feature/ReportTest.php' '<reuse path="app/Models/money.ts" symbol="Money.sum">x</reuse>')"
out=$("$lint" --card "$R/cards/17.md" --root "$R" 2>&1)
if grep -q 'WARN reuse-symbol' <<< "$out"; then fail=$((fail+1)); printf 'FAIL: dotted symbol warned (%s)\n' "$out"; else pass=$((pass+1)); printf 'PASS: a dotted symbol present in the file does not warn\n'; fi
case_ "retro: an edited file that does not exist (StarDef.cs)" 2 "edit-missing: Assets/Scripts/StarDef.cs" \
  "$(card 13 'dotnet test core/Tests' '<file path="Assets/Scripts/StarDef.cs" line="40" mode="edit">dead reference</file>')"
case_ "neighbour: URLs, flags, globs and absolute paths in verify are not targets" 0 "" \
  "$(card 14 'curl -fsS http://localhost/api/x.json && npx playwright test e2e/*.spec.ts --reporter=line /tmp/out.log' '<file path="app/Models/Report.php" line="3" mode="edit">x</file>')"
# N15 (review 2026-12-06): the dunder exemption was PHP-only, and a pytest node id hid its file from the verify check.
case_ "N15: a JS build-flag __DEV__ is code, not a token" 0 "" \
  "$(card 30 'vendor/bin/pest tests/Feature/ReportTest.php' '<file path="app/Models/Report.php" line="3" mode="edit">guard with if (__DEV__) and __TEST__</file>')"
case_ "N15 twin: an unlisted all-caps __B__ is still a token" 2 "placeholder: __B__" \
  "$(card 31 'vendor/bin/pest tests/Feature/ReportTest.php' '<file path="app/Models/Report.php" line="3" mode="edit">see __B__</file>')"
printf 'def test_x():\n  pass\n' > "$R/tests/test_real.py"
case_ "N15: a pytest node id naming a file that does not exist blocks" 2 "verify-target-missing: tests/test_ghost.py" \
  "$(card 32 'pytest tests/test_ghost.py::test_x' '<file path="app/Models/Report.php" line="3" mode="edit">x</file>')"
case_ "N15 twin: a pytest node id naming a file that exists passes" 0 "" \
  "$(card 33 'pytest tests/test_real.py::test_x -q' '<file path="app/Models/Report.php" line="3" mode="edit">x</file>')"
printf '# Card 15\n\n**Verify:** `vendor/bin/pest tests/Feature/Ghost.php`\n' > "$R/cards/15.md"
case_ "legacy bold Verify line is read too" 2 "verify-target-missing: tests/Feature/Ghost.php" "$R/cards/15.md"
printf '# Card 35\n\n  **Verify:** `vendor/bin/pest tests/Feature/Ghost.php`\n' > "$R/cards/35.md"
case_ "an indented legacy Verify line is read too" 2 "verify-target-missing: tests/Feature/Ghost.php" "$R/cards/35.md"
case_ "an indented <reuse> path that does not exist blocks" 2 "reuse-missing: app/Support/Gone.php" \
  "$(card 36 'vendor/bin/pest tests/Feature/ReportTest.php' '  <reuse path="app/Support/Gone.php" symbol="Gone::X">x</reuse>')"
case_ "twin: an indented <reuse> path that exists passes" 0 "" \
  "$(card 37 'vendor/bin/pest tests/Feature/ReportTest.php' '  <reuse path="app/Models/Money.php" symbol="Money::sum">x</reuse>')"
mkdir -p "$WS/alone"; cp "$lint" "$WS/alone/"
out=$(bash "$WS/alone/card-paths-lint.sh" --card "$R/cards/01.md" --root "$R" 2>&1); rc=$?
case "$rc|$out" in "4|card-paths-lint: card-read.sh is missing"*) pass=$((pass+1)); echo "PASS: card-read.sh missing: exit 4, named, never clean" ;; *) fail=$((fail+1)); echo "FAIL: card-read.sh missing (rc=$rc out=$out)" ;; esac
out=$("$lint" --card "$R/cards/nope.md" 2>&1); rc=$?
[ "$rc" = 3 ] && { pass=$((pass+1)); echo "PASS: a missing card is a usage error"; } || { fail=$((fail+1)); echo "FAIL: missing card rc=$rc"; }
. "$here/../card-lint-record.sh"
[ -s "$(cardlint_file "$R/cards/01.md")" ] && grep -q 'card-paths' "$(cardlint_file "$R/cards/01.md")" \
  && { pass=$((pass+1)); echo "PASS: a run record is written"; } || { fail=$((fail+1)); echo "FAIL: no run record"; }

# N17 (review 2026-12-06): under CC_CARDLINT_DIR two sets' 01-*.md shared one record, so linting one marked the other as linted.
mkdir -p "$WS/setA" "$WS/setB"
printf '<card id="01">\n<facts>\n</facts>\n<proof><verify>true</verify></proof>\n</card>\n' > "$WS/setA/01.md"; cp "$WS/setA/01.md" "$WS/setB/01.md"
"$lint" --card "$WS/setA/01.md" --root "$R" >/dev/null 2>&1
if cardlint_has card-paths "$WS/setA/01.md" && ! cardlint_has card-paths "$WS/setB/01.md"; then pass=$((pass+1)); echo "PASS: N17: a record under CC_CARDLINT_DIR belongs to its own set's 01.md"
else fail=$((fail+1)); echo "FAIL: N17: linting setA/01.md marked setB/01.md as linted"; fi
( unset CC_CARDLINT_DIR; "$lint" --card "$WS/setA/01.md" --root "$R" >/dev/null 2>&1
  [ "$(cardlint_file "$WS/setA/01.md")" = "$WS/setA/.lint-records/01.md.log" ] && [ -s "$WS/setA/.lint-records/01.md.log" ] ) \
  && { pass=$((pass+1)); echo "PASS: N17 twin: with no override the record stays beside the card, named by its basename"; } \
  || { fail=$((fail+1)); echo "FAIL: N17 twin: default record path changed"; }

# pipefail race (taskmaster 0.68.4): is_created piped the sibling cards' create list into grep -qxF, which stopped at its match; printf
# died of SIGPIPE and pipefail read the path as missing. A 180 KiB list (past twice any 64 KiB pipe buffer) whose first path is the one
# edited fails every old run.
BG="$WS/race-set"; mkdir -p "$BG"
printf '<card id="01">\n<facts>\n<file path="aaa/first.py" line="3" mode="edit">x</file>\n</facts>\n<proof><verify>vendor/bin/pest tests/Feature/ReportTest.php</verify></proof>\n</card>\n' > "$BG/01.md"
{ printf '<card id="02">\n<facts>\n<file path="aaa/first.py" mode="create"/>\n'
  awk 'BEGIN { for (i = 1; i <= 3000; i++) printf "<file path=\"src/generated/module_%05d_named_long_enough_to_fill_a_pipe.py\" mode=\"create\"/>\n", i }'
  printf '</facts>\n<proof><verify>vendor/bin/pest tests/Feature/ReportTest.php</verify></proof>\n</card>\n'; } > "$BG/02.md"
case_ "race: a path a sibling creates, first of 180 KiB of created paths, is not edit-missing" 0 "" "$BG/01.md"
case_ "race twin: a path no sibling creates is still edit-missing" 2 "edit-missing: aaa/second.py" \
  "$(sed 's|aaa/first.py|aaa/second.py|' "$BG/01.md" > "$BG/03.md"; printf '%s' "$BG/03.md")"

# No temp file can be written (ulimit -f 0, SIGXFSZ ignored): a here-string is a temp file, so a test built on one fails there before its
# grep runs and reads false; a process substitution needs no file.
out=$( (trap '' XFSZ; ulimit -f 0; "$lint" --card "$BG/01.md" --root "$R") 2>&1 ); rc=$?
if [ "$rc" = 0 ]; then pass=$((pass+1)); printf 'PASS: no temp file: a path a sibling creates, first of 180 KiB, is not edit-missing\n'
else fail=$((fail+1)); printf 'FAIL: no temp file: a path a sibling creates (rc=%s want=0 out=<%.300s>)\n' "$rc" "$out"; fi

# A created path that starts with '-': grep given no '--' reads it as options, so a sibling's -legacy/a.py would never count as
# created and this card's edit of it would read edit-missing.
DS="$WS/dash-set"; mkdir -p "$DS"
printf '<card id="01">\n<facts>\n<file path="-legacy/a.py" mode="create"/>\n</facts>\n<proof><verify>vendor/bin/pest tests/Feature/ReportTest.php</verify></proof>\n</card>\n' > "$DS/01.md"
printf '<card id="02">\n<facts>\n<file path="-legacy/a.py" line="1" mode="edit">x</file>\n</facts>\n<proof><verify>vendor/bin/pest tests/Feature/ReportTest.php</verify></proof>\n</card>\n' > "$DS/02.md"
case_ "a path starting with - that a sibling creates is not edit-missing" 0 "" "$DS/02.md"
case_ "twin: a path starting with - that no sibling creates is still edit-missing" 2 "edit-missing: -legacy/b.py" \
  "$(sed 's|-legacy/a.py|-legacy/b.py|' "$DS/02.md" > "$DS/03.md"; printf '%s' "$DS/03.md")"

# A Latin-1 byte on an edited <file> line: in a UTF-8 locale GNU grep drops the match, so a missing file would go unreported. Only where that hazard exists.
if [ "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" != "$(printf 'Caf\351')" ]; then
  f=$(card 15 'vendor/bin/pest tests/Feature/ReportTest.php' "$(printf '<file path="app/Models/Caf\351.php" line="3" mode="edit">x</file>')")
  out=$(LC_ALL=C.UTF-8 "$lint" --card "$f" --root "$R" 2>&1); rc=$?
  if [ "$rc" = 2 ] && grep -q 'edit-missing: app/Models/Caf' < <(printf '%s' "$out"); then pass=$((pass+1)); printf 'PASS: a Latin-1 edited path is checked in a UTF-8 locale\n'
  else fail=$((fail+1)); printf 'FAIL: a Latin-1 edited path in a UTF-8 locale (rc=%s want=2 out=<%s>)\n' "$rc" "$out"; fi
else printf 'SKIP: Latin-1 <file> line: grep keeps the line under C.UTF-8 here, so the hazard is absent\n'; fi

echo "card-paths-lint: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
