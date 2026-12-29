#!/usr/bin/env bash
# preview-guard-tests.sh — the Artifact preview guard, in taskmaster and its ui-ux twin: the copies are identical save the `# TWIN:` line, an
# .html from a mockups folder is asked about every time, and every other publish is silent. Misses: how the host shows the ask.
# bash 3.2 compatible. Accumulates failures, one exit at the end.
set -u
cd "$(dirname "$0")/../.." || exit 1

T=plugins/ccm-work/parts/taskmaster/hooks/preview-guard.sh
U=plugins/ccm-design/parts/ui-ux/hooks/preview-guard.sh
fail=0
note() { echo "FAIL: $1" >&2; fail=1; }

command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not present"; exit 0; }
[ -f "$T" ] || { echo "FAIL: missing $T" >&2; exit 1; }
[ -f "$U" ] || { echo "FAIL: missing $U" >&2; exit 1; }
unset CC_PREVIEW_GUARD CLAUDE_PLUGIN_OPTION_CC_PREVIEW_GUARD

WORK=$(mktemp -d) || exit 1
trap 'rm -rf "$WORK"' EXIT INT TERM HUP
P="$WORK/proj"
mkdir -p "$P/.cc-artifacts/taskmaster/mockups/v2" "$P/.cc-artifacts/taskmaster/cards" "$P/taskmaster-docs/mockups" "$P/app"

if ! diff <(grep -v '^# TWIN:' "$T") <(grep -v '^# TWIN:' "$U") >/dev/null 2>&1; then
  note "twins diverge beyond the TWIN-pointer line (change one, change both)"
fi
grep -qE '^# TWIN: plugins/(ccm-design/parts/)?ui-ux/hooks/preview-guard\.sh ' "$T"    || note "$T missing/incorrect TWIN pointer to ui-ux"
grep -qE '^# TWIN: plugins/(ccm-work/parts/)?taskmaster/hooks/preview-guard\.sh ' "$U" || note "$U missing/incorrect TWIN pointer to taskmaster"

run() { # guard-file file_path cwd -> stdout
  printf '{"tool_input":{"file_path":"%s"},"cwd":"%s","session_id":"s1"}' "$2" "$3" | bash "$1"
}
asks() { # label guard-file file_path cwd
  local out; out=$(run "$2" "$3" "$4")
  printf '%s' "$out" | jq -e '.hookSpecificOutput.permissionDecision == "ask" and (.hookSpecificOutput.permissionDecisionReason | test("mockup or theme preview"))' >/dev/null 2>&1 \
    || note "$2: $1 must ask (got: ${out:-nothing})"
}
silent() {
  local out; out=$(run "$2" "$3" "$4")
  [ -z "$out" ] || note "$2: $1 must be silent (got: $out)"
}

for G in "$T" "$U"; do
  asks "a page in .cc-artifacts/taskmaster/mockups" "$G" "$P/.cc-artifacts/taskmaster/mockups/theme.html" "$P"
  asks "the same page again in the session" "$G" "$P/.cc-artifacts/taskmaster/mockups/theme.html" "$P"
  asks "a page in a subfolder of the mockups folder" "$G" "$P/.cc-artifacts/taskmaster/mockups/v2/a.htm" "$WORK"
  asks "a page in an older project's taskmaster-docs/mockups" "$G" "$P/taskmaster-docs/mockups/a.html" "$P"
  asks "a relative path from the project root" "$G" ".cc-artifacts/taskmaster/mockups/a.html" "$P"
  asks "a relative path from inside the mockups folder" "$G" "a.html" "$P/.cc-artifacts/taskmaster/mockups"
  asks "a path that reaches the mockups folder through .." "$G" "../mockups/a.html" "$P/.cc-artifacts/taskmaster/cards"
  out=$(cd "$P" && printf '{"tool_input":{"file_path":".cc-artifacts/taskmaster/mockups/a.html"}}' | bash "$OLDPWD/$G")
  [ -n "$out" ] || note "$G: a relative path with no cwd in the payload must be read from the hook's own folder"
  silent "a path that leaves the mockups folder through .." "$G" "../../../app/report.html" "$P/.cc-artifacts/taskmaster/mockups"
  silent "a report in a project that has a mockups folder" "$G" "$P/app/report.html" "$P/app"
  silent "a page elsewhere under a mockup's name" "$G" "$P/app/current.html" "$P"
  silent "a mockups folder that is not taskmaster's" "$G" "$P/design/mockups/a.html" "$P"
  silent "a markdown file in the mockups folder" "$G" "$P/.cc-artifacts/taskmaster/mockups/notes.md" "$P"
  out=$(printf '{"tool_input":{"file_path":"%s"},"cwd":"%s"}' "$P/.cc-artifacts/taskmaster/mockups/a.html" "$P" | CC_PREVIEW_GUARD=off bash "$G")
  [ -z "$out" ] || note "$G: CC_PREVIEW_GUARD=off must be silent (got: $out)"
done

if [ "$fail" -eq 0 ]; then echo "preview-guard smoke: PASS"; else echo "preview-guard smoke: FAIL"; fi
exit "$fail"
