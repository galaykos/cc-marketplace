#!/usr/bin/env bash
# review-skip.test.sh — drives scripts/review-skip.sh: the records it writes and its stderr, and --exempt no-reviewer-installed against a
#   stub `claude plugin list --json`: refused where it waives a review an enabled reviewer still owes the card, recorded with a note when the
#   check cannot run (no CLI or jq, no JSON list, a hung CLI). --exempt leaf stays unchecked. The gate's reading is in scripts/smoke/.
set -u

here=$(cd "$(dirname "$0")" && pwd)
RS="$here/../review-skip.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available (the no-reviewer-installed check needs it)"; exit 0; }

rc=0
ok()  { echo "PASS: $1"; }
bad() { echo "FAIL: $1 — $2"; rc=1; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT

REPO="$WS/repo"; mkdir -p "$REPO"; git init -q "$REPO" 2>/dev/null
REPO_P=$(cd "$REPO" && pwd -P)
RV="$WS/rv"
STUB="$WS/stub"; mkdir -p "$STUB"
# stub <body>: a claude whose `plugin list --json` runs <body> and exits 0 unless the body exits; any other call exits 1.
stub() { printf '#!/bin/sh\nif [ "$*" = "plugin list --json" ]; then\n%s\nexit 0\nfi\nexit 1\n' "$1" > "$STUB/claude"; chmod +x "$STUB/claude"; }
# list <json>: the stub prints <json> as the plugin list.
list() { printf '%s' "$1" > "$WS/list.json"; stub "cat '$WS/list.json'"; }
# skip <args>: review-skip.sh from the repo, the stub first on PATH (or $SKIP_PATH); sets out, err, code. The rv/ dir is kept.
skip() { out=$(cd "$REPO" && PATH="$STUB:${SKIP_PATH:-$PATH}" bash "$RS" --record-dir "$RV" "$@" 2>"$WS/err"); code=$?; err=$(cat "$WS/err"); }
fresh_rv() { rm -rf "$RV" "$WS/active-run.json"; mkdir -p "$RV"; }
row() { jq -cn --arg id "$1" --arg s "$2" --arg p "$3" --argjson e "$4" '{id:$id, scope:$s, projectPath:$p, enabled:$e}'; }
both="[$(row ccm-code@m local "$REPO_P" true),$(row ccm-design@m user "" true)]"
ui_diff() { printf 'diff --git a/src/Button.tsx b/src/Button.tsx\n' > "$RV/diff-$1.patch"; }

# 1) ccm-code is enabled and no review of the card is recorded: refused, nothing written, the reviewer to dispatch named.
list "$both"; fresh_rv; skip --card 05 --exempt no-reviewer-installed
[ "$code" = 4 ] && [ ! -e "$RV/rv-exempt-05.json" ] && printf '%s' "$err" | grep -qF 'no review of card 05 is recorded: dispatch ccm-code:code-reviewer with RV-CARD: 05' \
  && printf '%s' "$err" | grep -qF -- '--card 05 --reason' \
  && ok "code-review enabled, card 05 unreviewed: exit 4, no record, code-reviewer and the --reason form named" \
  || bad "code-review enabled, card 05 unreviewed: refused" "code=$code err=<$err>"
list "[$(row ccm-code@m local "$REPO_P" true)]"; fresh_rv; skip --card 05 --exempt no-reviewer-installed
[ "$code" = 4 ] && ok "code-review enabled and ui-ux missing: an unreviewed card is still refused" || bad "code-review only, unreviewed card refused" "code=$code err=<$err>"
for c in range-0123456789ab milestone-2; do
  list "[$(row ccm-code@m user "" true)]"; fresh_rv; skip --card "$c" --exempt no-reviewer-installed
  [ "$code" = 4 ] && [ ! -e "$RV/rv-exempt-$c.json" ] && ok "$c is /ccm-code:review itself: refused while ccm-code is enabled at user scope" \
    || bad "$c refused while ccm-code is enabled" "code=$code err=<$err>"
done

# 2) the card's reviews that can run have run: an exemption for a reviewer that is not installed (architecture, security) is recorded.
list "$both"; fresh_rv; printf '{}' > "$RV/rv-seen-05.json"; skip --card 05 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ "$(jq -r .exempt "$RV/rv-exempt-05.json" 2>/dev/null)" = no-reviewer-installed ] && ! printf '%s' "$err" | grep -qE 'refused|could not check' \
  && ok "a reviewed card with no UI diff: the exemption (a missing architecture or security reviewer) is recorded" \
  || bad "a reviewed non-UI card's exemption is recorded" "code=$code err=<$err>"
# 3) a UI card owes ui-ux-reviewer while ccm-design is enabled, whatever else is missing.
list "$both"; fresh_rv; printf '{}' > "$RV/rv-seen-05.json"; ui_diff 05; skip --card 05 --exempt no-reviewer-installed
[ "$code" = 4 ] && printf '%s' "$err" | grep -qF 'card 05 changed UI files: dispatch ccm-design:ui-ux-reviewer with RV-CARD: 05' \
  && ok "a reviewed UI card with ui-ux enabled and no ui-ux-reviewer record: refused" || bad "UI card owes ui-ux-reviewer" "code=$code err=<$err>"
printf '{}' > "$RV/rv-agent-05@ui-ux.ui-ux-reviewer.json"; skip --card 05 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-05.json" ] && ok "the same UI card with its ui-ux-reviewer record: recorded" || bad "UI card reviewed by ccm-design: recorded" "code=$code err=<$err>"
list "[$(row ccm-design@m user "" true)]"; fresh_rv; ui_diff 06; skip --card 06 --exempt no-reviewer-installed
[ "$code" = 4 ] && printf '%s' "$err" | grep -qF 'dispatch ccm-design:ui-ux-reviewer' && ok "code-review missing, ui-ux enabled: a UI card's exemption is refused" \
  || bad "code-review missing, UI card refused" "code=$code err=<$err>"
printf 'diff --git a/src/__tests__/Button.test.tsx b/src/__tests__/Button.test.tsx\n' > "$RV/diff-06.patch"; skip --card 06 --exempt no-reviewer-installed
[ "$code" = 0 ] && ok "a card whose only UI-extension file is a test owes no ui-ux-reviewer: recorded" || bad "test-only UI diff recorded" "code=$code err=<$err>"
list "[$(row ccm-code@m local "$REPO_P" true)]"; fresh_rv; printf '{}' > "$RV/rv-seen-07.json"; ui_diff 07; skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && ok "ui-ux missing: a reviewed UI card's exemption is recorded" || bad "ui-ux missing, UI card recorded" "code=$code err=<$err>"
# a review recorded before this run's registration is another run's
list "$both"; fresh_rv; printf '{}' > "$RV/rv-seen-05.json"; touch -t 200001010000 "$RV/rv-seen-05.json"; printf '{}' > "$WS/active-run.json"
skip --card 05 --exempt no-reviewer-installed
[ "$code" = 4 ] && ok "a review older than the run's registration does not count" || bad "a stale review does not count" "code=$code err=<$err>"

# 4) what counts as enabled here: the row's own flag, this project's path or user scope, and the repo's settings turning it off.
for l in "[$(row ccm-code@m local /elsewhere true),$(row ccm-design@m local /elsewhere true)]" \
         "[$(row ccm-code@m user "" false),$(row ccm-design@m user "" false)]" \
         "[$(row code-review-extra@m user "" true),$(row ccm-design@m local "$REPO_P/sub" true)]" \
         '[]'; do
  list "$l"; fresh_rv; ui_diff 06; skip --card 06 --exempt no-reviewer-installed
  [ "$code" = 0 ] && [ -f "$RV/rv-exempt-06.json" ] && ok "recorded when no matching enabled install is listed here: $l" \
    || bad "recorded when no matching enabled install is listed here: $l" "code=$code err=<$err>"
done
mkdir -p "$REPO/.claude"; printf '{"enabledPlugins":{"ccm-design@m":false,"ccm-code@m":false}}' > "$REPO/.claude/settings.json"
printf '{"enabledPlugins":{"ccm-code@m":true}}' > "$REPO/.claude/settings.local.json"
list "[$(row ccm-code@m user "" true),$(row ccm-design@m user "" true)]"; fresh_rv; printf '{}' > "$RV/rv-seen-06.json"; ui_diff 06
skip --card 06 --exempt no-reviewer-installed
[ "$code" = 0 ] && ok "ui-ux turned off in .claude/settings.json: a reviewed UI card's exemption is recorded" || bad "project settings turn ui-ux off" "code=$code err=<$err>"
rm -f "$RV/rv-seen-06.json"; skip --card 06 --exempt no-reviewer-installed
[ "$code" = 4 ] && ok "code-review turned back on in .claude/settings.local.json still owes the unreviewed card" || bad "local settings win over project" "code=$code err=<$err>"
# One settings file alone is read too.
for f in settings.json settings.local.json; do
  rm -rf "$REPO/.claude"; mkdir -p "$REPO/.claude"; printf '{"enabledPlugins":{"ccm-design@m":false}}' > "$REPO/.claude/$f"
  fresh_rv; printf '{}' > "$RV/rv-seen-06.json"; ui_diff 06; skip --card 06 --exempt no-reviewer-installed
  [ "$code" = 0 ] && ok "ui-ux turned off in .claude/$f alone: a reviewed UI card's exemption is recorded" || bad "ui-ux off in $f alone" "code=$code err=<$err>"
done
rm -rf "$REPO/.claude"; fresh_rv; printf '{}' > "$RV/rv-seen-06.json"; ui_diff 06; skip --card 06 --exempt no-reviewer-installed
[ "$code" = 4 ] && ok "no settings file: ui-ux stays enabled and the UI card owes it" || bad "no settings file" "code=$code err=<$err>"
# A long review diff: the UI read must not lose its first grep to SIGPIPE under pipefail.
fresh_rv; printf '{}' > "$RV/rv-seen-06.json"
i=0; while [ "$i" -lt 4000 ]; do printf 'diff --git a/src/C%s.tsx b/src/C%s.tsx\n' "$i" "$i"; i=$((i + 1)); done > "$RV/diff-06.patch"
skip --card 06 --exempt no-reviewer-installed
[ "$code" = 4 ] && printf '%s' "$err" | grep -qF 'changed UI files' && ok "a review diff of 4000 UI files still reads as UI" || bad "a long UI diff reads as UI" "code=$code err=<$err>"

# 5) the check cannot run: recorded, and stderr says it was not checked.
NOCLI=""
while IFS= read -r d; do
  [ -n "$d" ] && [ ! -x "$d/claude" ] && NOCLI="${NOCLI:+$NOCLI:}$d"
done <<EOF
$(printf '%s' "$PATH" | tr ':' '\n')
EOF
rm -f "$STUB/claude"; fresh_rv; SKIP_PATH=$NOCLI skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'could not check that no reviewer is installed (no claude CLI in PATH); recorded unchecked' \
  && ok "no claude in PATH: fails open, recorded, with a note" || bad "no claude in PATH: fails open with a note" "code=$code err=<$err>"
MIN="$WS/min"; mkdir -p "$MIN"
for t in bash sh git mkdir sed tr cat rm cp mv dirname env; do p=$(command -v "$t" 2>/dev/null) && ln -s "$p" "$MIN/$t"; done
list "$both"; fresh_rv; SKIP_PATH=$MIN skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF '(no jq); recorded unchecked' \
  && ok "no jq: fails open, recorded, with a note" || bad "no jq: fails open with a note" "code=$code err=<$err>"
for body in "echo \"error: unknown option '--json'\" >&2; exit 1" "echo 'ccm-code@m  1.0.0  enabled'" "exec sleep 5"; do
  stub "$body"; fresh_rv; s=$(date +%s)
  out=$(cd "$REPO" && PATH="$STUB:$PATH" REVIEW_SKIP_CLI_SECONDS=1 bash "$RS" --record-dir "$RV" --card 07 --exempt no-reviewer-installed 2>"$WS/err"); code=$?; err=$(cat "$WS/err")
  [ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'gave no JSON list in 1 s' && [ $(( $(date +%s) - s )) -lt 4 ] \
    && ok "a CLI that fails, prints text or hangs ($body): fails open within REVIEW_SKIP_CLI_SECONDS, with a note" \
    || bad "a CLI that fails, prints text or hangs ($body): fails open with a note" "code=$code err=<$err>"
done
# Without timeout or gtimeout on PATH, perl's alarm bounds the CLI.
if command -v perl >/dev/null 2>&1; then
  PL="$WS/pl"; mkdir -p "$PL"
  for t in bash sh git mkdir sed tr cat rm cp mv dirname env jq perl sleep date; do p=$(command -v "$t" 2>/dev/null) && ln -s "$p" "$PL/$t"; done
  stub "exec sleep 5"; fresh_rv; s=$(date +%s)
  out=$(cd "$REPO" && PATH="$STUB:$PL" REVIEW_SKIP_CLI_SECONDS=1 bash "$RS" --record-dir "$RV" --card 07 --exempt no-reviewer-installed 2>"$WS/err"); code=$?; err=$(cat "$WS/err")
  [ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'gave no JSON list in 1 s' && [ $(( $(date +%s) - s )) -lt 4 ] \
    && ok "no timeout(1): perl's alarm ends a hung CLI within REVIEW_SKIP_CLI_SECONDS" || bad "perl alarm path" "code=$code err=<$err>"
else
  echo "SKIP: no perl, so the alarm fallback is not exercised"
fi
list '[{"id":5,"scope":"user","enabled":true}]'; fresh_rv; skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'jq could not read' \
  && ok "a list jq cannot read (a numeric id): fails open with a note, not read as nothing installed" || bad "jq read error: note" "code=$code err=<$err>"

# 6) leaf is not checked; a discretionary skip is recorded and says how the report names it.
list "$both"; fresh_rv; skip --card 08 --exempt leaf
[ "$code" = 0 ] && [ "$(jq -r .exempt "$RV/rv-exempt-08.json" 2>/dev/null)" = leaf ] && [ -z "$(printf '%s' "$err" | grep -E 'refused|could not check')" ] \
  && ok "--exempt leaf is recorded unchecked, whatever is installed" || bad "--exempt leaf is recorded unchecked" "code=$code err=<$err>"
fresh_rv; skip --card 09 --reason "context pressure"
[ "$code" = 0 ] && [ "$(jq -r .reason "$RV/rv-skip-09.json" 2>/dev/null)" = "context pressure" ] \
  && printf '%s' "$err" | grep -qF 'e.g. Skipped: review of 09 — <why>' && ! printf '%s' "$err" | grep -qF 'under Skipped:' \
  && ok "a --reason skip is recorded and asks the report to name the review of 09" || bad "a --reason skip asks for its line" "code=$code err=<$err>"
rm -rf "$RV"; skip --card 10 --exempt nothing-installed
[ "$code" = 3 ] && [ ! -e "$RV" ] && ok "an unknown --exempt value is a usage error" || bad "an unknown --exempt value is a usage error" "code=$code"

exit $rc
