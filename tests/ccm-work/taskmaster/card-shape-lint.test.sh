#!/usr/bin/env bash
# Tests for card-shape-lint.sh — the structural lint over a role-tagged card.
# Each case writes a fixture card, captures the exit code and the reason string,
# and prints PASS/FAIL. The good card is asserted FIRST: a lint that fails
# everything passes every "blocks X" case, so the clean pass is the load-bearing one.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
lint="$here/../card-shape-lint.sh"
[ -x "$lint" ] || { printf 'FAIL: lint not executable at %s\n' "$lint"; exit 1; }

FX=$(mktemp -d); trap 'rm -rf "$FX"' EXIT
export CC_CARDLINT_DIR="$FX/records"
pass=0; fail=0

run_case() { # <desc> <expected_rc> <expected_stderr_substr> <card-body>
  desc="$1"; exp_rc="$2"; exp_sub="$3"; body="$4"
  f="$FX/$(printf '%s' "$desc" | tr -c 'a-zA-Z0-9' '_').md"
  printf '%s\n' "$body" > "$f"
  set +e; out=$("$lint" --card "$f" 2>&1); rc=$?; set -e
  ok=1
  [ "$rc" = "$exp_rc" ] || ok=0
  [ -n "$exp_sub" ] && { grep -qF -- "$exp_sub" <<< "$out" || ok=0; }
  if [ "$ok" = 1 ]; then printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"; pass=$((pass+1))
  else printf 'FAIL: %s (rc=%s want=%s; out=<%s> want-substr=<%s>)\n' "$desc" "$rc" "$exp_rc" "$out" "$exp_sub"; fail=$((fail+1)); fi
}

good='# 03 — Extract invoice totals

<card id="03">
<goal>Card 04 needs totals as a standalone rounded function.</goal>

<facts>
<file path="invoices/invoice.py" line="11" mode="edit">totals summed inline</file>
<file path="invoices/totals.py" mode="create"/>
<current>total() returns an unrounded Decimal</current>
<target>total() returns a Decimal quantized to 2 places</target>
</facts>

<must>
<change>create invoices/totals.py with compute_total; Invoice.total() delegates to it</change>
<interface consumer="04" kind="signature">def compute_total(lines: list[Line], tax_rate: Decimal) -> Decimal</interface>
<skill name="money-conventions"/>
</must>

<must-not>
<file path="invoices/discounts.py" reason="known float bug, owned by card 05"/>
<rule reason="card 04 imports the exact signature">rename or add parameters</rule>
</must-not>

<proof>
<criterion>Invoice.total() still returns Decimal("22.00") for the existing case</criterion>
<criterion>a .005 total rounds up to the next cent</criterion>
<verify>python3 -m unittest tests.test_totals.TotalsTest.test_half_up_rounding</verify>
</proof>

<depends-on>none</depends-on>
<agent>backend</agent>
</card>'

run_case "good card passes" 0 "" "$good"

# --- legacy shape: accepted with a NOTE, never blocked ---
run_case "legacy bold-label card -> NOTE, exit 0" 0 "NOTE legacy" \
'# 03 — old shape

**Verify:** `pytest -k rounds asserts 10.01`
**Agent:** backend'

run_case "neither shape -> no-shape" 2 "no-shape" \
'# 03 — nothing

just prose'

# --- one finding per rule ---
run_case "missing <goal>" 2 "missing-section: <goal>" "$(printf '%s' "$good" | grep -v '<goal>')"
run_case "missing <depends-on>" 2 "missing-section: <depends-on>" "$(printf '%s' "$good" | grep -v '<depends-on>')"
run_case "two <verify>" 2 "verify-count: expected exactly one <verify>, found 2" \
  "$(printf '%s' "$good" | sed 's|<verify>\(.*\)</verify>|<verify>\1</verify>\n<verify>npm test -- x</verify>|')"
run_case "no <verify>" 2 "verify-count" "$(printf '%s' "$good" | grep -v '<verify>')"
run_case "multi-line <verify>" 2 "verify-multiline" \
  "$(printf '%s' "$good" | sed 's|<verify>\(.*\)</verify>|<verify>\n\1\n</verify>|')"
run_case "no <criterion>" 2 "no-criterion" "$(printf '%s' "$good" | grep -v '<criterion>')"
run_case "<file> without mode" 2 "file-mode" \
  "$(printf '%s' "$good" | sed 's| mode="create"||')"
run_case "<file mode=edit> without line" 2 "file-line" \
  "$(printf '%s' "$good" | sed 's| line="11"||')"
run_case "<must-not> file without reason" 2 "must-not-reason" \
  "$(printf '%s' "$good" | sed 's| reason="known float bug, owned by card 05"||')"
run_case "<must-not> rule with empty reason" 2 "must-not-reason" \
  "$(printf '%s' "$good" | sed 's|reason="card 04 imports the exact signature"|reason=""|')"
run_case "<interface> without consumer" 2 "interface-consumer" \
  "$(printf '%s' "$good" | sed 's| consumer="04"||')"
run_case "<skill> without name" 2 "skill-name" \
  "$(printf '%s' "$good" | sed 's|<skill name="money-conventions"/>|<skill/>|')"
run_case "<agent> outside vocabulary" 2 "agent-vocabulary" \
  "$(printf '%s' "$good" | sed 's|<agent>backend</agent>|<agent>wizard</agent>|')"
run_case "<agent>generic</agent> is in vocabulary" 0 "" \
  "$(printf '%s' "$good" | sed 's|<agent>backend</agent>|<agent>generic</agent>|')"
# The list is matched as fixed strings: as a regex, a dot would match any letter and .* every entry.
run_case "<agent>b.ck.nd</agent> is not backend" 2 "agent-vocabulary: <agent>b.ck.nd</agent>" \
  "$(printf '%s' "$good" | sed 's|<agent>backend</agent>|<agent>b.ck.nd</agent>|')"
run_case "<agent>.*</agent> is not in vocabulary" 2 "agent-vocabulary: <agent>.*</agent>" \
  "$(printf '%s' "$good" | sed 's|<agent>backend</agent>|<agent>.*</agent>|')"

# --- contract tags (grill references/contracts.md): <interface kind>, <reuse path symbol>, <invariant id> ---
with_must() { printf '%s\n' "$good" | L="$1" awk '{ print } /^<must>/ { print ENVIRON["L"] }'; }
run_case "<interface> without kind" 2 "interface-kind" \
  "$(printf '%s' "$good" | sed 's| kind="signature"||')"
run_case "<interface> kind outside the vocabulary" 2 "interface-kind" \
  "$(printf '%s' "$good" | sed 's|kind="signature"|kind="thing"|')"
run_case "<reuse> with path and symbol passes" 0 "" \
  "$(printf '%s\n' "$good" | awk '{ print } /^<facts>/ { print "<reuse path=\"invoices/money.py\" symbol=\"quantize_cents\">rounding already lives here</reuse>" }')"
run_case "<reuse> without symbol" 2 "reuse-shape" \
  "$(printf '%s\n' "$good" | awk '{ print } /^<facts>/ { print "<reuse path=\"invoices/money.py\">rounding</reuse>" }')"
run_case "<invariant id=I2> on one line passes" 0 "" "$(with_must '<invariant id="I2">a poll never enqueues work</invariant>')"
run_case "<invariant> with a non-I<n> id" 2 "invariant-id" "$(with_must '<invariant id="2">a poll never enqueues work</invariant>')"
run_case "<invariant> wrapped over two lines" 2 "invariant-id" "$(with_must '<invariant id="I2">a poll never
enqueues work</invariant>')"

# --- <walk> (UI cards, task-cards card-shape.md) is optional: present passes, absent
#     passes (the good card above has none), and it is not counted as a <verify> ---
run_case "UI card with a <walk> line passes" 0 "" \
  "$(printf '%s\n' "$good" | awk '{ print } /^<verify>/ { print "<walk surface=\"/invoices\" widths=\"1280,375\">an invoice with a half-cent total: the rounded amount, not truncated, at both widths</walk>" }')"

# --- every finding is reported, not just the first ---
f="$FX/multi.md"
printf '%s\n' "$good" | sed -e 's| consumer="04"||' -e 's| line="11"||' > "$f"
set +e; out=$("$lint" --card "$f" 2>&1); rc=$?; set -e
if [ "$rc" = 2 ] && grep -q interface-consumer <<< "$out" && grep -q file-line <<< "$out"; then
  printf 'PASS: two defects -> both reported (rc=%s)\n' "$rc"; pass=$((pass+1))
else printf 'FAIL: two defects -> both reported (rc=%s out=<%s>)\n' "$rc" "$out"; fail=$((fail+1)); fi

# --- walk-surface: a <walk> on a file is never walked (task-runner walks routes at UI group close) ---
with_walk() { printf '%s\n' "$good" | W="$1" awk '{ print } /^<proof>/ { print ENVIRON["W"] }'; }
run_case "walk-surface blocks a png path" 2 "walk-surface" "$(with_walk '<walk surface="assets/preview/side.png" widths="768">side view</walk>')"
run_case "walk-surface blocks uppercase with query" 2 "walk-surface" "$(with_walk '<walk surface="Out/Render.PNG?v=2">render</walk>')"
run_case "walk-surface passes a route" 0 "" "$(with_walk '<walk surface="/approvals" widths="1280,375">seeded state</walk>')"
run_case "walk-surface passes an svg web path" 0 "" "$(with_walk '<walk surface="/opengraph-image.svg">og image</walk>')"
run_case "walk-surface passes an absolute url" 0 "" "$(with_walk '<walk surface="https://example.com/a.png">remote</walk>')"

# --- WP4 N12 (review 2026-12-06): indented child tags skipped most checks; a one-line <proof> read as no criterion ---
indented=$(printf '%s\n' "$good" | sed -E 's/^(<(file|current|target|change|interface|skill|criterion|verify|rule)[ >\/])/  \1/')
run_case "N12 twin: the good card, children indented, passes" 0 "" "$indented"
run_case "N12: an indented <file mode=edit> without line= is found" 2 "file-line" "$(printf '%s\n' "$good" | sed 's|^<file path="invoices/invoice.py" line="11" mode="edit">|  <file path="invoices/invoice.py" mode="edit">|')"
run_case "N12: an indented <interface> without consumer= is found" 2 "interface-consumer" "$(printf '%s\n' "$good" | sed 's|^<interface consumer="04" kind="signature">|  <interface kind="signature">|')"
run_case "N12: an indented <must-not> child without reason= is found" 2 "must-not-reason" "$(printf '%s\n' "$good" | sed 's|^<rule reason="card 04 imports the exact signature">|  <rule>|')"
run_case "N12: an indented <skill> without name= is found" 2 "skill-name" "$(printf '%s\n' "$good" | sed 's|^<skill name="money-conventions"/>|  <skill/>|')"
oneline=$(printf '%s\n' "$good" | awk '/^<proof>$/ { print "<proof><criterion>total rounds half-up</criterion><verify>python3 -m unittest tests.test_totals.TotalsTest.test_half_up_rounding</verify></proof>"; skip = 1; next } skip && /^<\/proof>$/ { skip = 0; next } skip { next } { print }')
run_case "N12: a one-line <proof> with a <criterion> is not no-criterion" 0 "" "$oneline"
run_case "N12 twin: a one-line <proof> without a <criterion> still is" 2 "no-criterion" "$(printf '%s\n' "$oneline" | sed 's|<criterion>[^<]*</criterion>||')"

# --- criterion ids (0.68.16): <criterion ref="C3"/> cites, a criterion with text is still owed ---
crit() { printf '%s\n' "$good" | W="$1" awk '{ print } /^<proof>/ { print ENVIRON["W"] }'; }
run_case "a card citing two criteria passes" 0 "" "$(crit '<criterion ref="C1"/>
<criterion ref="C12"/>')"
run_case "a criterion with its ref and its text is the one the <proof> needs" 0 "" "$(printf '%s\n' "$good" | sed -e '/^<criterion>a \.005/d' -e 's|^<criterion>|<criterion ref="C1">|')"
run_case "a <proof> holding only a cite is no-criterion" 2 "no-criterion: <proof> carries no <criterion> with text" "$(printf '%s\n' "$good" | sed -e '/^<criterion>a \.005/d' -e 's|^<criterion>.*|<criterion ref="C1"/>|')"
run_case "a <proof> holding only an empty pair that cites is no-criterion" 2 "no-criterion: <proof> carries no <criterion> with text" "$(printf '%s\n' "$good" | sed -e '/^<criterion>a \.005/d' -e 's|^<criterion>.*|<criterion ref="C1"> </criterion>|')"
run_case "twin: an empty <criterion></criterion>, no cite, passes as it always did" 0 "" "$(printf '%s\n' "$good" | sed -e '/^<criterion>a \.005/d' -e 's|^<criterion>.*|<criterion></criterion>|')"
run_case "a ref naming two ids" 2 "criterion-ref" "$(crit '<criterion ref="C1, C2"/>')"
run_case "a ref that is no C<n>" 2 "criterion-ref" "$(crit '  <criterion ref="3"/>')"
run_case "a ref in single quotes" 2 "criterion-ref" "$(crit "<criterion ref='C3'/>")"
run_case "twin: a bad ref quoted in a criterion's text is no cite" 0 "" "$(crit '<criterion>the lint FAILs <criterion ref="x"/></criterion>')"

run_case "twin: a bad ref opening the second line of a criterion's text is no cite" 0 "" "$(crit '<criterion>the lint rejects
<criterion ref="x"/> as malformed</criterion>')"
run_case "twin: nor is a fenced one" 0 "" "$(crit '```
<criterion ref="x"/>
```')"

# --- an indented <card> (L378-Q1), as card-read.sh reads one ---
run_case "an indented <card>, with its children, passes" 0 "" "$(printf '%s\n' "$good" | sed 's/^</  </')"
run_case "twin: an indented <card> is checked, not waved through" 2 "missing-section: <goal>" "$(printf '%s\n' "$good" | sed 's/^</  </' | grep -v '<goal>')"
run_case "twin: an indented <card> quoted in a legacy card leaves it legacy" 0 "NOTE legacy" '# 03 — old shape

    <card id="03">

**Verify:** `pytest -k rounds asserts 10.01`'

run_case "twin: a <card> line with a tab in a legacy card leaves it legacy" 0 "NOTE legacy" "$(printf '# 03\n\n<card\tid="03">\n\n**Verify:** npm test')"

# --- pipefail race (taskmaster 0.68.4): `block proof | grep -q '<criterion>'` stopped reading at its match, the block's sed died of
#     SIGPIPE, and pipefail read 141 as "no criterion", so a clean card was blocked at random. Each writer here has 280 KiB after the match,
#     past twice any pipe buffer (64 KiB on Linux and macOS): a reader that stops early leaves its writer mid-write, so it fails every run. ---
with_filler() { awk -v at="$1" '{ print } index($0, at) == 1 { x = sprintf("%2000s", ""); gsub(/ /, "x", x); for (i = 1; i <= 140; i++) printf "filler %03d %s\n", i, x }'; }
big_proof=$(printf '%s\n' "$good" | with_filler '<criterion>Invoice')
run_case "race: a <criterion> followed by 280 KiB more <proof> passes" 0 "" "$big_proof"
run_case "race twin: that <proof> without its <criterion> is no-criterion" 2 "no-criterion" "$(printf '%s\n' "$big_proof" | grep -v '<criterion>')"
# The agent list (118 bytes in agent-tags.md today, so latent there): a copy of the lint beside a 240 KiB vocabulary that opens with the card's agent.
VP="$FX/vocab-plugin"; mkdir -p "$VP/scripts" "$VP/skills/task-cards/references"
cp "$lint" "$here/../card-lint-record.sh" "$VP/scripts/"
{ printf '## Closed vocabulary\n\n```\nbackend\n'; awk 'BEGIN { for (i = 1; i <= 20000; i++) printf "agent-%05d\n", i }'; printf '```\n'; } > "$VP/skills/task-cards/references/agent-tags.md"
set +e; out=$("$VP/scripts/card-shape-lint.sh" --card "$FX/good_card_passes.md" 2>&1); rc=$?; set -e
if [ "$rc" = 0 ]; then printf 'PASS: race: an <agent> first in a 240 KiB vocabulary is in it (rc=0)\n'; pass=$((pass+1))
else printf 'FAIL: race: an <agent> first in a 240 KiB vocabulary (rc=%s out=<%.300s>)\n' "$rc" "$out"; fail=$((fail+1)); fi
# No temp file can be written (ulimit -f 0, SIGXFSZ ignored): a here-string is a temp file, so a test built on one fails there before its
# grep runs and reads false; a process substitution needs no file.
set +e; out=$( (trap '' XFSZ; ulimit -f 0; "$VP/scripts/card-shape-lint.sh" --card "$FX/good_card_passes.md") 2>&1 ); rc=$?; set -e
if [ "$rc" = 0 ]; then printf 'PASS: no temp file: an <agent> first in a 240 KiB vocabulary is in it (rc=0)\n'; pass=$((pass+1))
else printf 'FAIL: no temp file: an <agent> first in a 240 KiB vocabulary (rc=%s out=<%.300s>)\n' "$rc" "$out"; fail=$((fail+1)); fi
# The race at its natural size: 50 runs of the good card. A quiet host rarely loses one even before the fix (0 of 40 measured), a busy
# runner can; the cases above are the deterministic proof.
bad_runs=0
for i in $(seq 1 50); do "$lint" --card "$FX/good_card_passes.md" >/dev/null 2>&1 || bad_runs=$((bad_runs + 1)); done
if [ "$bad_runs" = 0 ]; then printf 'PASS: race: 50 runs of the good card, all clean\n'; pass=$((pass+1))
else printf 'FAIL: race: %s of 50 runs of the good card failed\n' "$bad_runs"; fail=$((fail+1)); fi

# A Latin-1 byte on an <interface> line: in a UTF-8 locale GNU grep drops the line as binary, so its checks would be skipped. Only where that hazard exists.
if [ "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" != "$(printf 'Caf\351')" ]; then
  printf '%s\n' "$good" | awk -v l="$(printf '<interface>caf\351</interface>')" '{ print } /^<must>/ { print l }' > "$FX/latin1.md"
  set +e; out=$(LC_ALL=C.UTF-8 "$lint" --card "$FX/latin1.md" 2>&1); rc=$?; set -e
  if [ "$rc" = 2 ] && grep -q 'interface-consumer: .*<interface>caf' < <(printf '%s' "$out"); then printf 'PASS: a Latin-1 <interface> line is checked in a UTF-8 locale (rc=2)\n'; pass=$((pass+1))
  else printf 'FAIL: a Latin-1 <interface> line in a UTF-8 locale (rc=%s want=2; out=<%s>)\n' "$rc" "$out"; fail=$((fail+1)); fi
else printf 'SKIP: Latin-1 <interface> line: grep keeps the line under C.UTF-8 here, so the hazard is absent\n'; fi

# --- usage ---
set +e; out=$("$lint" 2>&1); rc=$?; set -e
if [ "$rc" = 3 ]; then printf 'PASS: usage: no args (rc=3)\n'; pass=$((pass+1))
else printf 'FAIL: usage: no args (rc=%s)\n' "$rc"; fail=$((fail+1)); fi

# --- a run record is written on both verdicts ---
if grep -rq "$(printf '\tcard-shape\tpass\t')" "$CC_CARDLINT_DIR" && grep -rq "$(printf '\tcard-shape\tblock\t')" "$CC_CARDLINT_DIR"; then
  printf 'PASS: run record written for pass and block\n'; pass=$((pass+1))
else printf 'FAIL: run record missing under %s\n' "$CC_CARDLINT_DIR"; fail=$((fail+1)); fi

printf -- '---- %s passed, %s failed ----\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
