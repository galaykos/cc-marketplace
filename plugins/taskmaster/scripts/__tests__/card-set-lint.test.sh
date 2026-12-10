#!/usr/bin/env bash
# Fixture tests for card-set-lint.sh — ordering across a card set.
# Load-bearing: a consumer scheduled beside its producer (no <depends-on> path) must fail, and a
# transitive dependency (03 → 02 → 01) must pass; the silent neighbours are "none" and a card's own file.
set -u
here=$(cd "$(dirname "$0")" && pwd)
L="$here/../card-set-lint.sh"
[ -x "$L" ] || { printf 'FAIL: card-set-lint.sh not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

# card <dir> <NN> <facts> <must> <verify> <depends-on>
card() {
  mkdir -p "$1"
  printf '# %s — title\n\n<card id="%s">\n<goal>g</goal>\n<facts>\n%s\n</facts>\n<must>\n%s\n</must>\n<proof>\n<criterion>c</criterion>\n<verify>%s</verify>\n</proof>\n<depends-on>%s</depends-on>\n<agent>generic</agent>\n</card>\n' \
    "$2" "$2" "$3" "$4" "$5" "$6" > "$1/$2-card.md"
}
expect() { # name dir rc reason
  err=$(bash "$L" --dir "$2" 2>&1 >/dev/null); rc=$?
  if [ "$rc" = "$3" ] && { [ -z "$4" ] || printf '%s' "$err" | grep -q "card-set: $4:"; }; then ok "$1"
  else bad "$1 (rc=$rc err=$err)"; fi
}

D="$T/clean"
card "$D" 01 '<file path="src/a.ts" mode="create"/>' '<interface consumer="03">a(): number</interface>' 'npm test -- src/a.test.ts' 'none'
card "$D" 02 '<file path="src/b.ts" mode="edit" line="3">x</file>' '<change>x</change>' 'npm test' '01'
card "$D" 03 '<file path="src/a.ts" mode="edit" line="1">x</file>' '<change>use a()</change>' 'npm test -- src/a.ts' '02'
printf '# index\n' > "$D/00-INDEX.md"
expect "transitive dependency satisfies interface and create order" "$D" 0 ""

D="$T/iface"
card "$D" 01 '' '<interface consumer="02">a()</interface>' 'npm test' 'none'
card "$D" 02 '' '<change>x</change>' 'npm test' 'none'
expect "consumer with no path to its producer fails" "$D" 2 interface-unordered

D="$T/consumer-missing"
card "$D" 01 '' '<interface consumer="07">a()</interface>' 'npm test' 'none'
expect "interface for a card that does not exist fails" "$D" 2 interface-consumer-missing

D="$T/create"
card "$D" 01 '<file path="src/new.ts" mode="create"/>' '<change>x</change>' 'npm test' 'none'
card "$D" 02 '' '<change>x</change>' 'npx vitest run src/new.ts' 'none'
expect "verify on a sibling-created file without the dependency fails" "$D" 2 create-unordered

D="$T/own"
card "$D" 01 '<file path="src/new.ts" mode="create"/>' '<change>x</change>' 'npx vitest run src/new.ts' 'none'
expect "a card using the file it creates itself passes" "$D" 0 ""

D="$T/ondisk"; mkdir -p "$D/src"; git -C "$D" init -q; : > "$D/src/new.ts"
card "$D/cards" 01 '<file path="src/new.ts" mode="create"/>' '<change>x</change>' 'npm test' 'none'
card "$D/cards" 02 '' '<change>x</change>' 'npx vitest run src/new.ts' 'none'
expect "a follow-up card using a file already on disk passes" "$D/cards" 0 ""

D="$T/missing"
card "$D" 01 '' '<change>x</change>' 'npm test' '04'
expect "depends-on a card that does not exist fails" "$D" 2 depends-missing

D="$T/self"
card "$D" 01 '' '<change>x</change>' 'npm test' '01'
expect "depends on itself fails" "$D" 2 depends-self

D="$T/cycle"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' '01'
expect "two-card cycle fails" "$D" 2 depends-cycle

D="$T/badref"
card "$D" 01 '' '<change>x</change>' 'npm test' 'card two'
expect "a non-number dependency fails" "$D" 2 bad-ref

D="$T/glob"
card "$D" 01 '' '<change>x</change>' 'npm test' '*'
err=$(cd "$D" && bash "$L" --dir . 2>&1 >/dev/null); rc=$?
if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'bad-ref: card 1 names "*"'; then ok "a * dependency is a bad-ref, not glob-expanded"
else bad "a * dependency is a bad-ref, not glob-expanded (rc=$rc err=$err)"; fi

D="$T/cycle-memo"
card "$D" 01 '' '<change>x</change>' 'npm test' '02, 03'
card "$D" 02 '' '<change>x</change>' 'npm test' '01'
card "$D" 03 '' '<interface consumer="01">a()</interface><interface consumer="02">b()</interface>' 'npm test' 'none'
err=$(bash "$L" --dir "$D" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'depends-cycle' && ! printf '%s' "$err" | grep -q 'interface-unordered'; then ok "a reach cut short by a cycle is not memoised as unreachable"
else bad "a reach cut short by a cycle is not memoised as unreachable (rc=$rc err=$err)"; fi

# --- invariants: each card's <invariant> must match the spec's Shared state & invariants row ---
# Replay of a real miss: card 09 dispatched a fingerprint job unconditionally, card 10 polled
# every 3 s, and together they queued a job per poll. The spec row I2 names the rule both cards must carry.
spec_with() { # <dir> <rows...>: a spec under <dir>/specs and an index pointing at it
  mkdir -p "$1/specs"; git -C "$1" init -q; local d=$1; shift
  { printf '# Spec\n\n## Shared state & invariants\n\n| ID | Entity / flow | States & transitions | Writer(s) | Invariant | Error meaning |\n|---|---|---|---|---|---|\n'
    printf '%s\n' "$@"; printf '\n## Success criteria\n- x\n'; } > "$d/specs/s.md"
  printf '# index\nSpec: specs/s.md\n' > "$d/cards/00-INDEX.md"
}
I1='| I1 | Fingerprint | queued → done · queued → failed | FingerprintJob | dispatched once per repo per rules version | `RulesStale` = re-queue once |'
I2='| I2 | Import status poll | GET /imports/{id} | none (read-only) | a GET or poll never enqueues work; polling stops at done/failed | 404 = stop polling |'
D="$T/inv-ok"
card "$D/cards" 09 '' '<invariant id="I1">dispatched once per repo per rules version</invariant>' 'npm test' 'none'
card "$D/cards" 10 '' '<invariant id="I2">a GET or poll never enqueues work;  polling stops at done/failed</invariant>' 'npm test' '09'
spec_with "$D" "$I1" "$I2"
err=$(bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 0 ] && [ -z "$err" ]; then ok "cards citing spec invariants verbatim pass silently (whitespace-normalised)"
else bad "cards citing spec invariants verbatim pass silently (rc=$rc err=$err)"; fi

D="$T/inv-drift"
card "$D/cards" 09 '' '<invariant id="I1">dispatched once per repo per rules version</invariant>' 'npm test' 'none'
card "$D/cards" 10 '' '<invariant id="I2">the poll refreshes the fingerprint</invariant>' 'npm test' '09'
spec_with "$D" "$I1" "$I2"
expect "poll-and-dispatch replay: card 10 paraphrasing I2 is invariant-drift" "$D/cards" 2 invariant-drift

# #330 review: an indented <invariant> is read, as card-shape-lint accepts the indented tag.
D="$T/inv-indent-drift"
card "$D/cards" 09 '' '  <invariant id="I1">dispatched once per repo per rules version</invariant>' 'npm test' 'none'
card "$D/cards" 10 '' '  <invariant id="I2">the poll refreshes the fingerprint</invariant>' 'npm test' '09'
spec_with "$D" "$I1" "$I2"
expect "R8: an indented <invariant> that paraphrases the spec is invariant-drift" "$D/cards" 2 invariant-drift
D="$T/inv-indent-ok"
card "$D/cards" 09 '' '  <invariant id="I1">dispatched once per repo per rules version</invariant>' 'npm test' 'none'
card "$D/cards" 10 '' '  <invariant id="I2">a GET or poll never enqueues work;  polling stops at done/failed</invariant>' 'npm test' '09'
spec_with "$D" "$I1" "$I2"
err=$(bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 0 ] && [ -z "$err" ]; then ok "R8 twin: indented verbatim invariants pass silently"
else bad "R8 twin: indented verbatim invariants pass silently (rc=$rc err=$err)"; fi

D="$T/inv-unknown"
card "$D/cards" 01 '' '<invariant id="I9">x</invariant>' 'npm test' 'none'
spec_with "$D" "$I1"
expect "an invariant id the spec does not hold is invariant-unknown" "$D/cards" 2 invariant-unknown

D="$T/inv-orphan"
card "$D/cards" 09 '' '<invariant id="I1">dispatched once per repo per rules version</invariant>' 'npm test' 'none'
spec_with "$D" "$I1" "$I2"
err=$(bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 0 ] && printf '%s' "$err" | grep -q 'WARN invariant-orphan: spec invariant I2'; then ok "a spec invariant no card cites warns, exit 0"
else bad "a spec invariant no card cites warns, exit 0 (rc=$rc err=$err)"; fi

D="$T/inv-nospec"
card "$D" 01 '' '<invariant id="I1">x</invariant>' 'npm test' 'none'
err=$(bash "$L" --dir "$D" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 0 ] && printf '%s' "$err" | grep -q 'NOTE cards cite <invariant> but no spec'; then ok "invariants with no findable spec NOTE and pass"
else bad "invariants with no findable spec NOTE and pass (rc=$rc err=$err)"; fi

D="$T/inv-flag"
card "$D/cards" 01 '' '<invariant id="I1">wrong text</invariant>' 'npm test' 'none'
spec_with "$D" "$I1"; rm "$D/cards/00-INDEX.md"
err=$(bash "$L" --dir "$D/cards" --spec "$D/specs/s.md" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'invariant-drift'; then ok "--spec overrides the index lookup"
else bad "--spec overrides the index lookup (rc=$rc err=$err)"; fi

D="$T/inv-pipe"
card "$D/cards" 01 '' '<invariant id="I1">`enabled \|\| forced` stays true while held</invariant>' 'npm test' 'none'
spec_with "$D" '| I1 | Flag | on → off | FlagSvc | `enabled \|\| forced` stays true while held | none |'
err=$(bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 0 ] && [ -z "$err" ]; then ok "an escaped pipe inside the Invariant cell is one cell, not two"
else bad "an escaped pipe inside the Invariant cell is one cell, not two (rc=$rc err=$err)"; fi

D="$T/inv-case"
card "$D/cards" 09 '' '<invariant id="I1">dispatched once per repo per rules version</invariant>' 'npm test' 'none'
spec_with "$D" "$I1"; sed -i.bak 's/^## Shared state & invariants/## Shared State \& Invariants/' "$D/specs/s.md"
err=$(bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
if [ "$rc" = 0 ] && [ -z "$err" ]; then ok "the section heading matches in any case"
else bad "the section heading matches in any case (rc=$rc err=$err)"; fi

D="$T/inv-nocol"
card "$D/cards" 01 '' '<invariant id="I1">x</invariant>' 'npm test' 'none'
mkdir -p "$D/specs"; git -C "$D" init -q
printf '# Spec\n## Shared state & invariants\n| ID | E | S | Writer(s) | Rule | Err |\n|---|---|---|---|---|---|\n| I1 | a | b | c | x | e |\n' > "$D/specs/s.md"
printf 'Spec: specs/s.md\n' > "$D/cards/00-INDEX.md"
expect "a table with no Invariant column names the header, not the cards" "$D/cards" 2 invariant-header

# N11: a <depends-on> split over lines read as no dependencies — a cycle was missed and an ordering FAIL was false.
mlcard() { # <dir> <NN> <depends-on lines...> — depends-on opens and closes on separate lines
  local d=$1 id=$2; shift 2; mkdir -p "$d"
  { printf '# %s — title\n\n<card id="%s">\n<goal>g</goal>\n<facts>\n</facts>\n<must>\n' "$id" "$id"
    [ "$id" = 01 ] && printf '<interface consumer="02">a()</interface>\n'
    printf '</must>\n<proof>\n<criterion>c</criterion>\n<verify>npm test</verify>\n</proof>\n<depends-on>\n'
    printf '%s\n' "$@"; printf '</depends-on>\n<agent>generic</agent>\n</card>\n'; } > "$d/$id-card.md"
}
D="$T/ml-ok"
mlcard "$D" 01 none
mlcard "$D" 02 01
expect "N11: a multi-line <depends-on> orders the consumer after its producer" "$D" 0 ""
D="$T/ml-cycle"
mlcard "$D" 01 02
mlcard "$D" 02 01
expect "N11: a multi-line <depends-on> cycle is found" "$D" 2 depends-cycle
D="$T/ml-missing"
mlcard "$D" 01 none
mlcard "$D" 02 01 09
expect "N11: a multi-line <depends-on> naming a missing card fails" "$D" 2 depends-missing

# --- what counts as a card, and which <depends-on> is the card's own ---
# A 00- file is never a card, and a numbered file is one only by card-lint-observe's test (a <card> or **Verify:** line, or named by the index).
D="$T/notes-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '13'
printf '# Probe results\n\n| probe | result |\n|---|---|\n| ping | ok |\n' > "$D/13-probe-results.md"
expect "a numbered notes file is no card, so depending on it is depends-missing" "$D" 2 depends-missing
D="$T/notes-row"
card "$D" 01 '' '<change>x</change>' 'npm test' '13'
printf '# Probe results\n\nnotes\n' > "$D/13-probe-results.md"
printf '# Index\n\n| # | Card | Status |\n|---|---|---|\n| 01 | 01-card.md | pending |\n| 13 | probes | pending |\n' > "$D/00-INDEX.md"
expect "twin: a numbered file whose number opens an index row is a card" "$D" 0 ""
D="$T/notes-name"
card "$D" 01 '' '<change>x</change>' 'npm test' '1'
mv "$D/01-card.md" "$D/02-card.md"; sed -i.bak 's/<card id="01">/<card id="02">/' "$D/02-card.md"; rm -f "$D/02-card.md.bak"
printf '# 1 notes\n' > "$D/1-a.md"
printf '# Index\n\nCard 11 is 11-a.md.\n\n| # | Card | Status |\n|---|---|---|\n| 02 | 02-card.md | pending |\n' > "$D/00-INDEX.md"
expect "a file name inside a longer index name (1-a.md in 11-a.md) is no card" "$D" 2 depends-missing
printf 'Notes: _1-a.md_ holds the probe.\n' >> "$D/00-INDEX.md"
expect "twin: a file the index names in _italics_ is a card" "$D" 0 ""
D="$T/only-notes"; mkdir -p "$D"
printf '# Overview\n\n<card id="00">\n' > "$D/00-OVERVIEW.md"; printf '# Probe results\n' > "$D/13-probe-results.md"
expect "a set holding only an overview and notes has no cards (usage)" "$D" 3 ""
D="$T/prose-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' 'none'
{ printf '# 02 — title\n\nThe old card used <depends-on>01</depends-on> here, which was wrong.\n\n'; cat "$D/02-card.md"; } > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "a <depends-on> inside prose is not the card's" "$D" 0 ""
D="$T/mustnot-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' 'none'
awk '{ print } /^<\/must>/ { print "<must-not>"; print "<depends-on>01</depends-on>"; print "</must-not>" }' "$D/02-card.md" > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "a <depends-on> inside <must-not> is not the card's" "$D" 0 ""
D="$T/fence-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' 'none'
awk '{ print } /^<must>/ { print "\140\140\140"; print "<depends-on>01</depends-on>"; print "\140\140\140" }' "$D/02-card.md" > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "a <depends-on> inside a code fence is not the card's" "$D" 0 ""
D="$T/tilde-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' 'none'
awk '{ print } /^<must>/ { print "~~~"; print "<depends-on>01</depends-on>"; print "~~~" }' "$D/02-card.md" > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "a <depends-on> inside a ~~~ fence is not the card's" "$D" 0 ""
D="$T/mixed-fence"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' '01'
awk '{ print } /^<must>/ { print "\140\140\140"; print "~~~"; print "\140\140\140" }' "$D/02-card.md" > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "a ~~~ line inside a backtick fence does not hide the card's own <depends-on> (cycle found)" "$D" 2 depends-cycle
D="$T/selfclose-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' '01'
awk '/^<proof>/ { print "<must-not/>" } { print }' "$D/02-card.md" > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "a self-closing <must-not/> before the card's <depends-on> hides nothing (cycle found)" "$D" 2 depends-cycle
D="$T/second-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' 'none'
printf '<depends-on>01</depends-on>\n' >> "$D/02-card.md"
expect "only the first element is read, not a second one after it" "$D" 0 ""
D="$T/twin-dep"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
card "$D" 02 '' '<change>x</change>' 'npm test' '01'
{ printf '# 02 — title\n\nprose\n\n'; cat "$D/02-card.md"; } > "$D/x" && mv "$D/x" "$D/02-card.md"
expect "twin: the card's own <depends-on> after prose is still read" "$D" 2 depends-cycle
D="$T/crlf"
mlcard "$D" 01 02; mlcard "$D" 02 01
for f in "$D"/*.md; do awk '{ printf "%s\r\n", $0 }' "$f" > "$f.x" && mv "$f.x" "$f"; done
expect "a CRLF card's multi-line <depends-on> reads its numbers (cycle found)" "$D" 2 depends-cycle
# A Latin-1 byte on an <invariant> line: in a UTF-8 locale GNU grep drops the line, so the drift would go unseen. Only where that hazard exists.
case "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" in
  "$(printf 'Caf\351')") printf 'SKIP: Latin-1 <invariant>: grep keeps the line under C.UTF-8 here, so the hazard is absent\n' ;;
  *) D="$T/inv-latin1"
     card "$D/cards" 09 '' "$(printf '<invariant id="I1">caf\351 totals never go negative</invariant>')" 'npm test' 'none'
     spec_with "$D" '| I1 | Fingerprint | q | w | dispatched once per repo per rules version | e |'
     err=$(LC_ALL=C.UTF-8 bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
     if [ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'invariant-drift'; then ok "a Latin-1 <invariant> line is read in a UTF-8 locale"
     else bad "a Latin-1 <invariant> line in a UTF-8 locale (rc=$rc err=$err)"; fi ;;
esac

# An indented <card> line makes a card, as every other tag may be indented: read as notes, the card that depends on it draws depends-missing.
D="$T/indent-card"
card "$D" 01 '' '<change>x</change>' 'npm test' '02'
printf '# 02 — title\n\n  <card id="02">\n  <goal>g</goal>\n  <depends-on>none</depends-on>\n  </card>\n' > "$D/02-card.md"
expect "an indented <card> line makes a card" "$D" 0 ""
# A pytest node id is read by its file part, as card-paths-lint reads it.
D="$T/pytest-id"
card "$D" 01 '<file path="tests/test_new.py" mode="create"/>' '<change>x</change>' 'npm test' 'none'
card "$D" 02 '' '<change>x</change>' 'pytest tests/test_new.py::test_y -q' 'none'
expect "a verify on a pytest node id in a sibling-created file without the dependency fails" "$D" 2 create-unordered
card "$D" 02 '' '<change>x</change>' 'pytest tests/test_new.py::test_y -q' '01'
expect "twin: the same verify with the dependency passes" "$D" 0 ""
printf '# 02 — legacy\n\n  **Verify:** `pytest tests/test_new.py`\n' > "$D/02-card.md"
expect "a legacy **Verify:** line, indented, is read for its paths too" "$D" 2 create-unordered
mkdir -p "$T/alone"; cp "$L" "$T/alone/"
err=$(bash "$T/alone/card-set-lint.sh" --dir "$T/clean" 2>&1 >/dev/null); rc=$?
case "$rc|$err" in "4|card-set-lint: card-read.sh is missing"*) ok "card-read.sh missing: exit 4, named, never clean" ;; *) bad "card-read.sh missing (rc=$rc err=$err)" ;; esac

# --- criterion ids: <criterion ref="C3"> against the spec's numbered ## Success criteria ---
cite() { # <card file> <ids…>: the card cites each id in its <proof>
  local f=$1; shift
  IDS="$*" awk '{ print } /^<proof>$/ { n = split(ENVIRON["IDS"], a, " "); for (i = 1; i <= n; i++) printf "<criterion ref=\"%s\"/>\n", a[i] }' "$f" > "$f.x" && mv "$f.x" "$f"
}
crit_set() { # <dir> <spec criteria line…>: cards 01 and 02, and a spec holding those lines
  local d=$1; shift
  card "$d/cards" 01 '' '<change>x</change>' 'npm test' 'none'; card "$d/cards" 02 '' '<change>x</change>' 'npm test' '01'
  mkdir -p "$d/specs"; git -C "$d" init -q
  { printf '# Spec\n\n## Decisions\n\nC9. A numbered line of another section.\n\n## Success criteria\n\n'; printf '%s\n' "$@"; printf '\n## Non-goals\n\nC8. Not one.\n'; } > "$d/specs/s.md"
  printf '# index\nSpec: specs/s.md\n' > "$d/cards/00-INDEX.md"
}
said() { # <name> <dir> <rc> <stderr, whole>
  err=$(bash "$L" --dir "$2" 2>&1 >/dev/null); rc=$?
  if [ "$rc|$err" = "$3|$4" ]; then ok "$1"; else bad "$1 (rc=$rc err=$err)"; fi
}
unknown() { printf 'card-set: criterion-unknown: card %s cites %s, which the spec'"'"'s ## Success criteria does not number (C1., C2. …); cite the criterion the card proves, or number it in the spec' "$1" "$2"; }
D="$T/crit-legacy"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
said "a set whose cards cite no id draws nothing, though the spec numbers its criteria" "$D/cards" 0 ""
D="$T/crit-legacy-spec"; crit_set "$D" '1. The export works.' '- The import works.'
said "twin: nor does a set of before the ids" "$D/cards" 0 ""
cite "$D/cards/01-card.md" C1
expect "a ref against a spec that numbers no criterion is criterion-unknown" "$D/cards" 2 criterion-unknown
D="$T/crit-ok"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
cite "$D/cards/01-card.md" C1 C2; cite "$D/cards/02-card.md" C1
said "a card citing two criteria, and a criterion two cards cite, are silent" "$D/cards" 0 ""
sed -i.bak '/^C2\. /d' "$D/specs/s.md"
said "a criterion removed after the cards were written: its ref is criterion-unknown" "$D/cards" 2 "$(unknown 1 C2)"
D="$T/crit-renum"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C2
sed -i.bak 's/^C2\. /C3. /' "$D/specs/s.md"
said "a criterion renumbered after the cards were written: the old id is unknown, the new one a gap" "$D/cards" 2 "card-set: WARN criterion-gap: spec criterion C3 is cited by no card
$(unknown 2 C2)"
D="$T/crit-section"; crit_set "$D" 'C1. The export works.'
cite "$D/cards/01-card.md" C1 C8; cite "$D/cards/02-card.md" C9 C9
said "a C<n> line of another section is no criterion, and a ref repeated in a card draws one line" "$D/cards" 2 "$(unknown 1 C8)
$(unknown 2 C9)"
D="$T/crit-mixed"; crit_set "$D" 'C1. The export works.'
card "$D/cards" 03 '' '<change>x</change>' 'npm test' '02'; cite "$D/cards/01-card.md" C1
said "some cards cite and others do not: a NOTE naming the others, exit 0" "$D/cards" 0 "card-set: NOTE criterion-uncited: no success criterion is cited by card 2, 3, while other cards cite theirs"
D="$T/crit-gap"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C1
said "a numbered criterion no card cites WARNs, exit 0" "$D/cards" 0 "card-set: WARN criterion-gap: spec criterion C2 is cited by no card"
D="$T/crit-dup"; crit_set "$D" 'C1. The export works.' 'C1. The import works.'
cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C1
said "an id the spec numbers twice WARNs, exit 0" "$D/cards" 0 "card-set: WARN criterion-dup: the spec numbers two success criteria C1, so a card citing it names either"
D="$T/crit-nospec"; crit_set "$D" 'C1. The export works.'; cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C7; printf '# index\n' > "$D/cards/00-INDEX.md"
said "cited ids with no spec to be found NOTE and pass" "$D/cards" 0 "card-set: NOTE cards cite <criterion ref> but no spec was found (--spec, or a specs/*.md path in 00-INDEX.md), so no id was checked"
D="$T/crit-forms"; crit_set "$D" 'C1. a' '- C2: b' '**C3.** c' '- [ ] **C4** d' '5. C5) e' '' '| C6 | f |' '### C7 — g' 'C08. h' 'C10-ish prose' 'C11th' '```' 'C12. in a fence' '```'
cite "$D/cards/01-card.md" C1 C2 C3 C4 C5 C6 C7; cite "$D/cards/02-card.md" C8
said "the ways a spec numbers a line: plain, bulleted, bold, a checkbox, numbered, a table row, a heading, C08 as C8" "$D/cards" 0 ""
cite "$D/cards/02-card.md" C10 C11 C12
said "twin: C10-ish, C11th and a fenced C12. number nothing" "$D/cards" 2 "$(unknown 2 C10)
$(unknown 2 C11)
$(unknown 2 C12)"
D="$T/crit-text"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
awk '/^<proof>$/ { print; print "  <criterion ref=\"C1\">the export"; print "  works</criterion>"; print "<criterion>the lint FAILs <criterion ref=\"C7\"/> in prose</criterion>"; print "<criterion>and over lines:"; print "<criterion ref=\"C3\"/> is quoted too</criterion>"; print "```"; print "<criterion ref=\"C6\"/>"; print "```"; next } /^<must>$/ { print; print "<change>write <criterion ref=\"C5\"/></change>"; print "<criterion ref=\"C4\"/>"; next } { print }' "$D/cards/01-card.md" > "$D/x" && mv "$D/x" "$D/cards/01-card.md"
awk '/^<proof>$/ { printf "<proof><criterion ref=\"C2\"/><criterion>c</criterion>"; next } { print }' "$D/cards/02-card.md" > "$D/x" && mv "$D/x" "$D/cards/02-card.md"
said "a ref with text, indented and over two lines, and one on the <proof> line count; one quoted, fenced or outside <proof> does not" "$D/cards" 0 ""
D="$T/crit-fence"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C2
tb=$(printf '```\n    raise X\n    ~~~~~~^^^\n~~~\n```\n```x``` inline opens nothing\n')
{ printf '%s\n\n' "$tb"; cat "$D/specs/s.md"; } > "$D/x" && mv "$D/x" "$D/specs/s.md"
TB="$tb" awk '/^<must>$/ { print "<current>"; print ENVIRON["TB"]; print "</current>" } { print }' "$D/cards/01-card.md" > "$D/x" && mv "$D/x" "$D/cards/01-card.md"
said "a ~~~ line inside a backtick fence closes nothing, in the spec or a card" "$D/cards" 0 ""
D="$T/crit-level"; crit_set "$D" 'C1. The export works.'
cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C2
sed -i.bak -e 's/^## Success criteria/### Success criteria/' -e 's/^## Non-goals/### Constraints\
\
C1. Not one.\
C2. Nor this.\
\
## Non-goals/' "$D/specs/s.md"
said "a ### Success criteria section ends at the next ### heading" "$D/cards" 2 "$(unknown 2 C2)"
D="$T/crit-latin1"; crit_set "$D" 'C1. The export works.'; cite "$D/cards/02-card.md" C1
L1="$(printf '<criterion ref="C7">caf\351</criterion>')" awk '{ print } /^<proof>$/ { print ENVIRON["L1"] }' "$D/cards/01-card.md" > "$D/x" && mv "$D/x" "$D/cards/01-card.md"
err=$(LC_ALL=C.UTF-8 bash "$L" --dir "$D/cards" 2>&1 >/dev/null); rc=$?
if [ "$rc|$err" = "2|$(unknown 1 C7)" ]; then ok "a Latin-1 byte on a cite's line: the id is read in a UTF-8 locale"; else bad "a Latin-1 cite (rc=$rc err=$err)"; fi
D="$T/crit-crlf"; crit_set "$D" 'C1. The export works.' 'C2. The import works.'
cite "$D/cards/01-card.md" C1; cite "$D/cards/02-card.md" C7
for f in "$D"/cards/0[12]*.md "$D/specs/s.md"; do awk '{ printf "%s\r\n", $0 }' "$f" > "$f.x" && mv "$f.x" "$f"; done
said "CRLF cards and spec: the ids read the same" "$D/cards" 2 "card-set: WARN criterion-gap: spec criterion C2 is cited by no card
$(unknown 2 C7)"

D="$T/empty"; mkdir -p "$D"
expect "a dir with no cards is a usage error" "$D" 3 ""
expect "no --dir is a usage error" "$T/nope" 3 ""

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
