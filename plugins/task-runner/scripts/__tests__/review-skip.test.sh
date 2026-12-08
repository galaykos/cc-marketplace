#!/usr/bin/env bash
# review-skip.test.sh — drives scripts/review-skip.sh: the records it writes and its stderr, and --exempt no-reviewer-installed checked
#   against a stub `claude plugin list --json` (refused while every reviewer the gate asks for is enabled here; recorded with a note
#   when no CLI, no JSON list or a CLI without --json can tell). --exempt leaf stays unchecked. The gate's reading is in scripts/smoke/.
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
# A PATH with no claude on it: every entry holding one is left out (the last entry read too, though no newline ends it).
NOCLI=""
while IFS= read -r d || [ -n "$d" ]; do
  [ -n "$d" ] && [ ! -x "$d/claude" ] && NOCLI="${NOCLI:+$NOCLI:}$d"
done <<EOF
$(printf '%s' "$PATH" | tr ':' '\n')
EOF
STUB="$WS/stub"; mkdir -p "$STUB"
# stub <body>: a claude whose `plugin list --json` runs <body> and exits 0 unless the body exits; any other call exits 1.
stub() { printf '#!/bin/sh\nif [ "$*" = "plugin list --json" ]; then\n%s\nexit 0\nfi\nexit 1\n' "$1" > "$STUB/claude"; chmod +x "$STUB/claude"; }
# list <json>: the stub prints <json> as the plugin list.
list() { printf '%s' "$1" > "$WS/list.json"; stub "cat '$WS/list.json'"; }
# skip <args>: review-skip.sh from the repo with the stub first on PATH; sets out, err, code.
skip() { rm -rf "$RV"; out=$(cd "$REPO" && PATH="$STUB:$NOCLI" bash "$RS" --record-dir "$RV" "$@" 2>"$WS/err"); code=$?; err=$(cat "$WS/err"); }
row() { jq -cn --arg id "$1" --arg s "$2" --arg p "$3" --argjson e "$4" '{id:$id, scope:$s, projectPath:$p, enabled:$e}'; }
both="[$(row code-review@m local "$REPO_P" true),$(row ui-ux@m user "" true)]"

# 1) every reviewer the gate asks for is enabled here: the exemption is refused and nothing is recorded.
list "$both"; skip --card 05 --exempt no-reviewer-installed
[ "$code" = 4 ] && [ ! -e "$RV/rv-exempt-05.json" ] && printf '%s' "$err" | grep -qF 'refused for card 05' && printf '%s' "$err" | grep -qF -- '--card 05 --reason' \
  && ok "no-reviewer-installed with code-review and ui-ux enabled here: exit 4, no record, the --reason form named" \
  || bad "no-reviewer-installed with code-review and ui-ux enabled here is refused" "code=$code err=<$err> $(ls "$RV" 2>/dev/null)"
list "[$(row code-review@m user "" true)]"; skip --card range-0123456789ab --exempt no-reviewer-installed
[ "$code" = 4 ] && [ ! -e "$RV/rv-exempt-range-0123456789ab.json" ] \
  && ok "a range review needs only code-review: enabled at user scope, its exemption is refused" \
  || bad "a range exemption with code-review enabled is refused" "code=$code err=<$err>"
skip --card milestone-2 --exempt no-reviewer-installed
[ "$code" = 4 ] && ok "a milestone review needs only code-review: its exemption is refused too" || bad "a milestone exemption with code-review enabled is refused" "code=$code err=<$err>"

# 2) a reviewer the card may need is missing here: the exemption is recorded, silently.
skip --card 05 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ "$(jq -r .exempt "$RV/rv-exempt-05.json" 2>/dev/null)" = no-reviewer-installed ] && ! printf '%s' "$err" | grep -qF 'could not check' \
  && ok "ui-ux not installed: a card's exemption is recorded with no note" \
  || bad "ui-ux not installed: a card's exemption is recorded" "code=$code err=<$err>"
for l in "[$(row code-review@m local /elsewhere true),$(row ui-ux@m local /elsewhere true)]" \
         "[$(row code-review@m user "" false),$(row ui-ux@m user "" false)]" \
         "[$(row code-review-extra@m user "" true),$(row ui-ux@m local "$REPO_P/sub" true)]" \
         '[]'; do
  list "$l"; skip --card 06 --exempt no-reviewer-installed
  [ "$code" = 0 ] && [ -f "$RV/rv-exempt-06.json" ] && ok "recorded when no matching enabled install is listed here: $l" \
    || bad "recorded when no matching enabled install is listed here: $l" "code=$code err=<$err>"
done

# 3) the check cannot run: recorded, and stderr says it was not checked.
rm -f "$STUB/claude"; skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'could not check that no reviewer is installed (no claude CLI in PATH); recorded unchecked' \
  && ok "no claude in PATH: fails open, recorded, with a note" || bad "no claude in PATH: fails open with a note" "code=$code err=<$err>"
stub "echo \"error: unknown option '--json'\" >&2; exit 1"; skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'gave no JSON list' \
  && ok "a CLI without --json: fails open, recorded, with a note" || bad "a CLI without --json: fails open with a note" "code=$code err=<$err>"
stub "echo 'code-review@m  1.0.0  enabled'"; skip --card 07 --exempt no-reviewer-installed
[ "$code" = 0 ] && [ -f "$RV/rv-exempt-07.json" ] && printf '%s' "$err" | grep -qF 'gave no JSON list' \
  && ok "a CLI printing a text list: fails open, recorded, with a note" || bad "a CLI printing a text list: fails open with a note" "code=$code err=<$err>"

# 4) leaf is not checked; a discretionary skip is recorded and says how the report names it.
list "$both"; skip --card 08 --exempt leaf
[ "$code" = 0 ] && [ "$(jq -r .exempt "$RV/rv-exempt-08.json" 2>/dev/null)" = leaf ] && [ -z "$(printf '%s' "$err" | grep -E 'refused|could not check')" ] \
  && ok "--exempt leaf is recorded unchecked, whatever is installed" || bad "--exempt leaf is recorded unchecked" "code=$code err=<$err>"
skip --card 09 --reason "context pressure"
[ "$code" = 0 ] && [ "$(jq -r .reason "$RV/rv-skip-09.json" 2>/dev/null)" = "context pressure" ] \
  && printf '%s' "$err" | grep -qF 'on its own line, Skipped: 09 — <why>' && ! printf '%s' "$err" | grep -qF 'under Skipped:' \
  && ok "a --reason skip is recorded and asks for its own Skipped: 09 line" || bad "a --reason skip asks for its own line" "code=$code err=<$err>"
skip --card 10 --exempt nothing-installed
[ "$code" = 3 ] && [ ! -e "$RV" ] && ok "an unknown --exempt value is a usage error" || bad "an unknown --exempt value is a usage error" "code=$code"

exit $rc
