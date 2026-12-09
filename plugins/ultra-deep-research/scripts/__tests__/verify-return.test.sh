#!/usr/bin/env bash
# Harness for scripts/sources-check.sh and hooks/verify-return.sh. Load-bearing: a cited URL the agent never fetched
# blocks (exit 2, reason on stderr); a fetched one, a redirect target and a trailing-slash variant pass; other agent types
# and a third bad return pass through, so the gate cannot trap an agent.
set -u
here=$(cd "$(dirname "$0")" && pwd)
S="$here/../sources-check.sh"
H="$here/../../hooks/verify-return.sh"
[ -x "$S" ] && [ -x "$H" ] || { printf 'FAIL: scripts not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T"
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

TR="$T/agent.jsonl"
{
  jq -cn '{type:"assistant", message:{content:[{type:"tool_use", id:"t1", name:"WebFetch", input:{url:"https://example.org/report/", prompt:"p"}}]}}'
  jq -cn '{type:"user", message:{content:[{type:"tool_result", tool_use_id:"t1", content:"page text"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"tool_use", id:"t2", name:"WebFetch", input:{url:"http://old.example.com/a", prompt:"p"}}]}}'
  jq -cn '{type:"user", message:{content:[{type:"tool_result", tool_use_id:"t2", content:"REDIRECT DETECTED: The URL redirects to a different host. Redirect URL: https://new.example.com/a"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"tool_use", id:"t3", name:"WebSearch", input:{query:"q"}}]}}'
  jq -cn '{type:"user", message:{content:[{type:"tool_result", tool_use_id:"t3", content:"https://searched.example.net/only-a-snippet"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"tool_use", id:"t4", name:"WebFetch", input:{url:"https://ja.wikipedia.org/wiki/大阪", prompt:"p"}}]}}'
  jq -cn '{type:"user", message:{content:[{type:"tool_result", tool_use_id:"t4", content:"page text"}]}}'
} > "$TR"

src() { printf '%s\n' "$1" | bash "$S" --transcript "$TR"; }
src "claim: x
  url: https://example.org/report" >/dev/null; [ $? = 0 ] && ok "fetched URL passes (trailing slash ignored)" || bad "fetched URL"
src "  url: https://new.example.com/a." >/dev/null; [ $? = 0 ] && ok "redirect target in the WebFetch result passes" || bad "redirect target"
out=$(src "  url: https://searched.example.net/only-a-snippet"); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://searched.example.net/only-a-snippet' && ok "a URL seen only in WebSearch results is not fetched" || bad "search-only URL (rc=$rc out=$out)"
src "no urls here" >/dev/null 2>&1; [ $? = 2 ] && ok "a return with no cited URL is a usage exit" || bad "no URL"

VERIFIER_OK='CLAIM: Product X shipped in 2026
VERDICT: confirmed
FETCH: https://example.org/report — retrieved 2026-11-07T10:00Z — "Product X shipped in March 2026"
CORROBORATION: https://new.example.com/a'
VERIFIER_UNFETCHED='CLAIM: Product X shipped in 2026
VERDICT: confirmed
FETCH: https://invented.example.com/page — retrieved 2026-11-07T10:00Z — "made up"
CORROBORATION: https://new.example.com/a'
VERIFIER_CORRO_INVENTED='CLAIM: Product X shipped in 2026
VERDICT: confirmed
FETCH: https://example.org/report — retrieved 2026-11-07T10:00Z — "Product X shipped in March 2026"
CORROBORATION: https://invented.example.com/second-source'
VERIFIER_BADFORMAT='CLAIM: Product X shipped in 2026
VERDICT: confirmed
FETCH: https://example.org/report — retrieved 2026-11-07T10:00Z — "Product X shipped"
CORROBORATION: none found'

hook() { # <agent_type> <message> <agent_id>
  jq -cn --arg t "$1" --arg m "$2" --arg id "$3" --arg tp "$TR" \
    '{session_id:"s", transcript_path:"/x/main.jsonl", cwd:"/tmp", hook_event_name:"SubagentStop", stop_hook_active:false,
      agent_id:$id, agent_type:$t, agent_transcript_path:$tp, last_assistant_message:$m}' | bash "$H"
}
hook ultra-deep-research:verifier "$VERIFIER_OK" a1 2>/dev/null; [ $? = 0 ] && ok "a well-formed, fetched verdict stops" || bad "good verdict"
err=$(hook ultra-deep-research:verifier "$VERIFIER_UNFETCHED" a2 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'invented.example.com' && ok "an unfetched citation blocks with the URL on stderr" || bad "unfetched (rc=$rc err=$err)"
err=$(hook ultra-deep-research:verifier "$VERIFIER_BADFORMAT" a3 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'verdict-lint' && ok "confirmed with no corroboration blocks via verdict-lint" || bad "verdict-lint (rc=$rc err=$err)"
# CORROBORATION: is the second source that makes a verdict confirmed; it must be fetched like FETCH:.
out=$(src "$VERIFIER_CORRO_INVENTED"); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://invented.example.com/second-source' && ok "an unfetched CORROBORATION URL is not fetched" || bad "corroboration unfetched (rc=$rc out=$out)"
out=$(src "$VERIFIER_OK"); rc=$?
[ "$rc" = 0 ] && ok "a fetched CORROBORATION URL (a redirect target) passes" || bad "corroboration fetched (rc=$rc out=$out)"
out=$(src "CORROBORATION: https://example.org/report and https://invented.example.com/second-source"); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'invented.example.com' && ! printf '%s' "$out" | grep -q 'example.org/report' && ok "one unfetched URL among several on a CORROBORATION line is named alone" || bad "mixed corroboration (rc=$rc out=$out)"
out=$(src "CORROBORATION: https://searched.example.net/only-a-snippet"); rc=$?
[ "$rc" = 1 ] && ok "a CORROBORATION URL seen only in WebSearch results is not fetched" || bad "corroboration search-only (rc=$rc)"
src "FETCH: https://example.org/report — retrieved 2026-11-07 — \"q\"
CORROBORATION: none found" >/dev/null; [ $? = 0 ] && ok "CORROBORATION with no URL adds no citation" || bad "corroboration none found"
# A value wrapped onto the lines below its field is read up to a blank line or the next field line of either agent's format (a FETCH: or
#   CORROBORATION: value ends on the verifier's field names only), so a URL there is cited too.
out=$(src "$(printf '%s\n' 'CORROBORATION: an independent roundup (Tier-2),' '  https://invented.example.com/wrapped' 'COUNTER_EVIDENCE: none found')"); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://invented.example.com/wrapped' && ok "an unfetched URL wrapped below a CORROBORATION line is not fetched" || bad "wrapped corroboration (rc=$rc out=$out)"
src "$(printf '%s\n' 'CORROBORATION:' '  https://new.example.com/a')" >/dev/null; [ $? = 0 ] && ok "a fetched URL wrapped below an empty CORROBORATION: passes" || bad "wrapped fetched corroboration"
out=$(src "$(printf '%s\n' 'CORROBORATION: https://new.example.com/a' 'COUNTER_EVIDENCE: https://invented.example.com/counter' '' 'CORROBORATION: https://example.org/report' '' 'see also https://invented.example.com/prose')"); rc=$?
[ "$rc" = 0 ] && ok "a wrapped value stops at the next field line and at a blank line" || bad "wrap bounds (rc=$rc out=$out)"
out=$(src "CORROBORATION: [https://new.example.com/a], **https://example.org/report**, https://new.example.com/a?! (“https://example.org/report”…) https://new.example.com/a:"); rc=$?
[ "$rc" = 0 ] && ok "trailing brackets, emphasis, ?, !, :, a curly quote and an ellipsis are cut before the compare" || bad "trailing punctuation (rc=$rc out=$out)"
out=$(src 'FETCH: https://ja.wikipedia.org/wiki/東京 — retrieved 2026-11-07 — "q"'); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://ja.wikipedia.org/wiki/東京' && ok "a path ending in non-ASCII letters is compared whole, so a fetched sibling page does not cover it" || bad "non-ASCII path (rc=$rc out=$out)"
src 'CORROBORATION: “https://ja.wikipedia.org/wiki/大阪”…' >/dev/null; [ $? = 0 ] && ok "a fetched non-ASCII path in curly quotes before an ellipsis passes" || bad "curly-quoted non-ASCII path"
out=$(src "- url: https://invented.example.com/bulleted"); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://invented.example.com/bulleted' && ok "a bulleted url: line is cited" || bad "bulleted url (rc=$rc out=$out)"
for bullet in '- Xata (Tier-2):' '- Xata:'; do
  out=$(src "$(printf '%s\n' 'CORROBORATION:' "$bullet https://invented.example.com/bullet")"); rc=$?
  [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://invented.example.com/bullet' && ok "a URL in a bulleted source list under CORROBORATION: is cited ($bullet)" || bad "bulleted corroboration $bullet (rc=$rc out=$out)"
done
out=$(src "$(printf '%s\n' 'CORROBORATION: https://new.example.com/a' 'Counter-Evidence: https://invented.example.com/counter')"); rc=$?
[ "$rc" = 0 ] && ok "a drifted field label (Counter-Evidence:) ends a wrapped value" || bad "drifted label (rc=$rc out=$out)"
src "CORROBORATION: https://new.example.com/a|" >/dev/null; [ $? = 0 ] && ok "a fetched URL closing an unpadded table cell (a trailing |) passes" || bad "trailing pipe"
out=$(src "$(printf '%s\n' 'FETCH: https://example.org/report — retrieved 2026-11-07 — "q"' 'CORROBORATION:' '- Xata roundup' '  Tier: 2' '  https://invented.example.com/x')"); rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'not fetched this session: https://invented.example.com/x' && ok "a researcher label (Tier:) inside a CORROBORATION value does not end it, so the URL below is cited" || bad "researcher label in corroboration (rc=$rc out=$out)"
src "$(printf '%s\n' '  url: https://example.org/report' '  quote: "see https://invented.example.com/quoted"')" >/dev/null; [ $? = 0 ] && ok "a url: value still ends at the researcher's quote: field" || bad "url value bound"
out=$(src "$(printf '%s\n' 'CORROBORATION: https://new.example.com/a' 'COUNTER_EVIDENCE:https://invented.example.com/nospace')"); rc=$?
[ "$rc" = 0 ] && ok "a field label with no space after its colon ends a wrapped value" || bad "no-space label (rc=$rc out=$out)"
VERIFIER_WRAPPED='CLAIM: Product X shipped in 2026
VERDICT: confirmed
FETCH: https://example.org/report — retrieved 2026-11-07T10:00Z — "Product X shipped in March 2026"
CORROBORATION: a second outlet (Tier-2),
  https://invented.example.com/wrapped
COUNTER_EVIDENCE: none found'
err=$(hook ultra-deep-research:verifier "$VERIFIER_WRAPPED" w1 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'invented.example.com/wrapped' && ok "a verdict corroborated by an unfetched URL on a wrapped line blocks" || bad "hook wrapped corroboration (rc=$rc err=$err)"
err=$(hook ultra-deep-research:verifier "$VERIFIER_CORRO_INVENTED" c1 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'invented.example.com/second-source' && ok "a verdict corroborated by an unfetched source blocks with its URL" || bad "hook corroboration (rc=$rc err=$err)"
hook ultra-deep-research:researcher "  url: https://invented.example.com/page" r1 2>/dev/null; [ $? = 2 ] && ok "a researcher citing an unfetched page blocks" || bad "researcher"
hook general-purpose "  url: https://invented.example.com/page" g1 2>/dev/null; [ $? = 0 ] && ok "other agent types pass through" || bad "other agent"
hook ultra-deep-research:verifier "$VERIFIER_UNFETCHED" a4 2>/dev/null
hook ultra-deep-research:verifier "$VERIFIER_UNFETCHED" a4 2>/dev/null
hook ultra-deep-research:verifier "$VERIFIER_UNFETCHED" a4 2>/dev/null; [ $? = 0 ] && ok "a third bad return from one agent is let through" || bad "bound"
# Verifiers on current Claude Code return through a SubagentHandback tool_use; last_assistant_message is only the closing text.
HB="$T/handback.jsonl"
{ cat "$TR"
  jq -cn --arg m "$VERIFIER_BADFORMAT" '{type:"assistant", message:{content:[{type:"tool_use", id:"h1", name:"SubagentHandback", input:{message:$m}}]}}'
  jq -cn '{type:"user", message:{content:[{type:"tool_result", tool_use_id:"h1", content:"ok"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"text", text:"Report handed back."}]}}'
} > "$HB"
hookt() { # <transcript> <last_assistant_message> <agent_id>
  jq -cn --arg tp "$1" --arg m "$2" --arg id "$3" \
    '{session_id:"s", hook_event_name:"SubagentStop", agent_id:$id, agent_type:"ultra-deep-research:verifier", agent_transcript_path:$tp, last_assistant_message:$m}' | bash "$H"
}
err=$(hookt "$HB" "Report handed back." h1 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'verdict-lint' && ok "a malformed verdict inside a SubagentHandback blocks" || bad "handback lint (rc=$rc err=$err)"
HB2="$T/handback-ok.jsonl"
{ cat "$TR"; jq -cn --arg m "$VERIFIER_OK" '{type:"assistant", message:{content:[{type:"tool_use", id:"h2", name:"SubagentHandback", input:{message:$m}}]}}'; } > "$HB2"
hookt "$HB2" "" h2 2>/dev/null; [ $? = 0 ] && ok "a well-formed handback with empty closing text stops" || bad "good handback"
HB3="$T/handback-resumed.jsonl"
{ cat "$HB"; jq -cn '{type:"user", message:{content:"one more question"}}'; jq -cn '{type:"assistant", message:{content:[{type:"text", text:"Answered."}]}}'; } > "$HB3"
hookt "$HB3" "$VERIFIER_OK" h3 2>/dev/null; [ $? = 0 ] && ok "a hand-back from before a resume prompt is not judged again" || bad "resumed agent"
VERIFIER_ANNOTATED='CLAIM: Product X shipped in 2026
VERDICT: confirmed (with caveats below)
FETCH: https://example.org/report — retrieved 2026-11-07T10:00Z — "Product X shipped in March 2026"
CORROBORATION: https://new.example.com/a'
err=$(hook ultra-deep-research:verifier "$VERIFIER_ANNOTATED" a5 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'invalid VERDICT' && ok "an annotated VERDICT line blocks" || bad "annotated verdict (rc=$rc err=$err)"

VERIFIER_TWO='CLAIM: Product X shipped in 2026
VERDICT: confirmed
FETCH: https://example.org/report — "Product X shipped in March 2026"
CORROBORATION: https://new.example.com/a
CLAIM: Product Y shipped in 2026
VERDICT: confirmed
FETCH: https://example.org/report — retrieved 2026-11-07T10:00Z — "Product Y shipped in May 2026"
CORROBORATION: the vendor press release (Tier-1)'
err=$(hook ultra-deep-research:verifier "$VERIFIER_TWO" q3 2>&1 >/dev/null); rc=$?
[ "$rc" = 2 ] && printf '%s' "$err" | grep -q 'retrieval timestamp' && ! printf '%s' "$err" | grep -q 'warning' && ok "a return sent back for one block's violation does not carry another block's warning" || bad "warning forwarded (rc=$rc err=$err)"

out=$(printf 'not json' | bash "$H" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "malformed payload fails open" || bad "malformed (rc=$rc)"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
