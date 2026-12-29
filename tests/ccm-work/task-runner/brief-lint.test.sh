#!/usr/bin/env bash
# Fixture tests for scripts/brief-lint.sh and hooks/brief-check.sh — v1's real v5-brief.md for the design canvas, and a complete brief.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
LINT="$HERE/../brief-lint.sh"
HOOK="$HERE/../../hooks/brief-check.sh"
FX="$HERE/fixtures"
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T"
unset CC_BRIEF_LINT CLAUDE_PLUGIN_OPTION_CC_BRIEF_LINT

ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

# v1's v5-brief: rich on facts, missing what the canvas needed (review E rubric: 4/9).
out=$(bash "$LINT" "$FX/v5-brief.txt" 2>&1); rc=$?
want_missing="audience the user confirmed|the job or one message|references with what to take from each|constraints in the user's own words|acceptance bar|an ask-first line"
got_missing=$(printf '%s\n' "$out" | sed -n 's/^brief-lint: missing \(.*\) — .*/\1/p' | paste -sd '|' -)
if [ "$rc" -eq 1 ] && grep -q 'score 2/8' <<<"$out" && [ "$got_missing" = "$want_missing" ]; then
  ok "v1 v5-brief: 2/8, flagged with exactly its six missing fields"
else bad "v1 v5-brief: 2/8, flagged with exactly its six missing fields" "rc=$rc $out"; fi

out=$(bash "$LINT" "$FX/brief-complete.txt" 2>&1); rc=$?
[ "$rc" -eq 0 ] && grep -q 'score 8/8' <<<"$out" && ok "a complete brief: 8/8, exit 0" || bad "a complete brief: 8/8, exit 0" "rc=$rc $out"

# The hook, on real-shaped PostToolUse payloads.
mkdir -p "$T/proj/design" "$T/proj/.cc-artifacts/approaches"
cp "$FX/v5-brief.txt" "$T/proj/design/v5-brief.md"
cp "$FX/brief-complete.txt" "$T/proj/design/home-brief.md"
cp "$FX/v5-brief.txt" "$T/proj/.cc-artifacts/approaches/consult-brief-1.txt"
cp "$FX/v5-brief.txt" "$T/proj/design/notes.md"
wrote() { # session file -> the hook's stdout
  jq -cn --arg s "$1" --arg t "$T/transcripts/$1.jsonl" --arg c "$T/proj" --arg f "$2" \
    '{session_id:$s, transcript_path:$t, cwd:$c, hook_event_name:"PostToolUse", tool_name:"Write",
      tool_input:{file_path:$f, content:"(written)"}, tool_response:{filePath:$f, success:true}}' | bash "$HOOK" 2>/dev/null
}
ctx() { printf '%s' "$1" | jq -r '.hookSpecificOutput.additionalContext // ""' 2>/dev/null; }

o1=$(wrote h1 "$T/proj/design/home-brief.md")
o2=$(wrote h1 "$T/proj/design/v5-brief.md")
o3=$(wrote h1 "$T/proj/design/v5-brief.md")
c=$(ctx "$o2")
tpl=$(printf '%s' "$c" | grep -o '/[^ ]*external-brief\.md')
case "$c" in
  *"v5-brief.md scores 2/8"*"audience the user confirmed"*"acceptance bar"*"an ask-first line"*)
    if [ -z "$o1" ] && [ -z "$o3" ] && [ -f "$tpl" ] && [ -d "$T/cc-brief-lint-$(printf '%s' h1 | cksum | cut -d' ' -f1)" ]; then
      ok "hook: a clean brief is silent and spends nothing; v5-brief gets one note naming its gaps and the template; then silent"
    else bad "hook: clean silent, one note, then silent" "o1=$o1 o3=$o3 tpl=$tpl"; fi ;;
  *) bad "hook: v5-brief gets one note naming its gaps" "$o2" ;;
esac

# Neighbours that must stay silent: a consult brief (approaches' own contract) and a file not named brief.
out=$(wrote h2 "$T/proj/.cc-artifacts/approaches/consult-brief-1.txt")
[ -z "$out" ] && ok "hook: approaches' consult brief is skipped" || bad "hook: approaches' consult brief is skipped" "$out"
out=$(wrote h2 "$T/proj/design/notes.md")
[ -z "$out" ] && ok "hook: a file not named brief is skipped" || bad "hook: a file not named brief is skipped" "$out"

out=$(CC_BRIEF_LINT=off wrote h3 "$T/proj/design/v5-brief.md")
[ -z "$out" ] && ok "CC_BRIEF_LINT=off: silent" || bad "CC_BRIEF_LINT=off: silent" "$out"
out=$(printf 'garbage' | bash "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "fail-open on malformed input" || bad "fail-open on malformed input" "rc=$rc out=$out"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
