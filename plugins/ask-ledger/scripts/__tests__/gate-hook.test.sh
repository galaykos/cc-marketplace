#!/usr/bin/env bash
# Smoke tests for ask-ledger/hooks/gate.sh — the Stop gate that refuses a final message
# without an accounting line per ledgered name. Branches: no ledger → silent; every name
# accounted → silent; one missing → a JSON block naming it; the four statuses all count; a
# case-insensitive match; one block per name per ask; the off switch; fail-open; an accounted
# name is not owed by later turns unless a later prompt names it again.
set -u
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HOOK="$ROOT/plugins/ask-ledger/hooks/gate.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available"; exit 0; }
[ -f "$HOOK" ] || { echo "FAIL: $HOOK not found"; exit 1; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export TMPDIR="$TMP"
rc=0
ledger() { # $1 session, then names
  s="$1"; shift; key=$(printf '/nowhere/%s.jsonl' "$s" | cksum | cut -d' ' -f1)
  mkdir -p "$TMP/cc-ask-ledger-$key"; printf '%s\n' "$@" > "$TMP/cc-ask-ledger-$key/entries"
}
hook() { # payload on stdin, env assignments as args → "<systemMessage> <reason> rc=N" on one line; a JSON block (exit 0) is rc=2, a bare exit 2 rc=exit2
  local o e="" r
  o=$(env "$@" bash "$HOOK" 2>/dev/null); r=$?
  if [ "$r" = 0 ] && [ -n "$o" ]; then
    if printf '%s' "$o" | jq -e '.decision=="block" and (.reason|length>0) and (.systemMessage|length>0)' >/dev/null 2>&1; then
      r=2; e=$(printf '%s' "$o" | jq -r '.systemMessage, .reason')
    elif printf '%s' "$o" | jq -e '(has("decision")|not) and (.systemMessage|length>0)' >/dev/null 2>&1; then
      e=$(printf '%s' "$o" | jq -r .systemMessage)
    else r=stdout; fi
  elif [ "$r" = 2 ]; then r=exit2; fi
  printf '%s%src=%s' "$e" "${e:+
}" "$r" | tr '\n' ' '
}
run() { # $1 session, $2 final message → "<stderr> <reason> rc=N"
  jq -n --arg s "$1" --arg m "$2" '{hook_event_name:"Stop",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),stop_hook_active:false,last_assistant_message:$m}' \
    | hook -u CC_ASK_LEDGER
}
check(){ case "$2" in *"$3"*) echo "PASS: $1";; *) echo "FAIL: $1 — got: $2"; rc=1;; esac; }
is(){ if [ "$2" = "$3" ]; then echo "PASS: $1"; else echo "FAIL: $1 — got: $2 want: $3"; rc=1; fi; }
prompt() { # $1 session, $2 prompt → runs ledger.sh as the UserPromptSubmit before a Stop
  jq -n --arg s "$1" --arg pr "$2" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),cwd:"/tmp",prompt:$pr}' \
    | env -u CC_ASK_LEDGER bash "$ROOT/plugins/ask-ledger/hooks/ledger.sh" >/dev/null 2>&1
}

check "1 no ledger: silent" "$(run s0 'done')" "rc=0"
ledger s1 Laravel "2D Sprites" Digimon
check "2 all accounted: silent" "$(run s1 $'Laravel: as named\n2D Sprites: as named\nDigimon: substituted → invented mascots, my hedge, not asked')" "rc=0"
ledger s1b Laravel "2D Sprites" Digimon
r=$(run s1b $'Laravel: as named\n2D Sprites: as named')
check "3 one missing blocks (JSON decision on stdout, exit 0)" "$r" "rc=2"
ledger s1d Laravel Digimon
sm=$(jq -n '{hook_event_name:"Stop",session_id:"s1d",transcript_path:"/nowhere/s1d.jsonl",stop_hook_active:false,last_assistant_message:"Laravel: as named"}' \
  | env -u CC_ASK_LEDGER bash "$HOOK" 2>/dev/null | jq -r .systemMessage)
is "3b the block tells the person why in one plain line" "$sm" "ask-ledger sent the turn back: the reply does not say what happened to Digimon."
check "4 the block names the missing entry" "$r" "what happened to Digimon"
check "4b the block asks for the answer's verdict before the name lines" "$r" "Restate the answer's one-line verdict first, then one line per name"
ledger s1c Laravel "2D Sprites" Digimon
check "5 omitted counts, case-insensitive" "$(run s1c $'laravel: OMITTED → out of scope\n2d sprites: as named\ndigimon: as named')" "rc=0"
# 5p unfinished work: `pending` accounts for a name and clears it, so the next stop owes nothing (one long run repeated
#    "<name>: in progress" on 71 replies when no status fitted).
ledger s5p "provider login"
is "5p pending accounts for an unfinished name" "$(run s5p 'Cards 05-08 are queued. provider login: pending → cards 05-08 build it')" "rc=0"
is "5q a pending name is not owed on the next stop" "$(run s5p 'Card 05 committed.')" "rc=0"
ledger s5r "provider login"
check "5r 'in progress' is still not a status" "$(run s5r 'provider login: still in progress')" "what happened to provider login"
# 6 one block per name per ask (harvest 2026-12-18): a word no reply can account for drew a second block in a row.
ledger s2 Stripe
run s2 'no accounting' >/dev/null
r=$(run s2 'still none')
check "6 the stop after a block passes" "$r" "rc=0"
check "6a it tells the person in one line what it drops" "$r" "ask-ledger: after one block the reply still does not say what happened to Stripe;"
is "6b the names a give-up warned about are not warned about again next turn" "$(run s2 'a later turn')" "rc=0"
# 6c-6e the two-block limit is per ask: the count never reset, so after two blocks anywhere in a session
#    every later ask only drew the give-up warning (review 2026-11-21).
ledger s2 Digimon
check "6c a new ask after a give-up is blocked again" "$(run s2 'no accounting')" "what happened to Digimon, which"
ledger s6d Stripe
run s6d 'no accounting' >/dev/null
is "6d a retry that accounts for every name passes" "$(run s6d 'Stripe: as named')" "rc=0"
ledger s6d Stripe
check "6e a later ask of the same name gets its own block after an accounted one" "$(run s6d 'no accounting')" "what happened to Stripe, which"
prompt s6f 'build a Stripe checkout'
run s6f 'no accounting' >/dev/null
prompt s6f 'also add Paddle refunds'
r=$(run s6f 'none')
check "6f a turn cut off after its block: the next ask blocks on its own names only" "$r" "what happened to Paddle, which"
check "6g and its line for the person names the name already asked about" "$r" "ask-ledger: after one block the reply still does not say what happened to Stripe;"
out=$(jq -n '{hook_event_name:"Stop",session_id:"s3",transcript_path:"/nowhere/s3.jsonl",last_assistant_message:"x"}' | hook CC_ASK_LEDGER=off)
check "7 CC_ASK_LEDGER=off is silent" "$out" "rc=0"
out=$(printf 'not json' | hook)
check "8 malformed payload fails open" "$out" "rc=0"
ledger s4 React
T="$TMP/s4.jsonl"; printf '%s\n' '{"type":"assistant","uuid":"a1","message":{"role":"assistant","content":[{"type":"text","text":"working"}]}}' '{"type":"assistant","uuid":"a2","message":{"role":"assistant","content":[{"type":"text","text":"React: as named"}]}}' > "$T"
out=$(jq -n --arg t "$T" '{hook_event_name:"Stop",session_id:"s4",transcript_path:$t}' | hook -u CC_ASK_LEDGER)
check "9 without last_assistant_message the transcript's final assistant text is read" "$out" "rc=0"

# --- 10-12 an accounted name is settled (2026-10-08). The ledger was session-cumulative, so
#     `Iinstalled`, accounted `as named` in the turn that named it, was demanded again at the
#     end of later turns ("PR + Merge", "resume the survey") and blocked two of them. ---
ledger s10 Iinstalled
is "10a the turn that names it accounts for it" "$(run s10 'Iinstalled: as named — prompt-coach 0.1.0')" "rc=0"
is "10b a later turn that never named it owes no line" "$(run s10 'Merged; CI green.')" "rc=0"
ledger s11 Laravel Digimon
r=$(run s11 'Laravel: as named')
check "11a a partial accounting blocks on the missing name only" "$r" "what happened to Digimon, which"
is "11b the retry owes only the names the block listed" "$(run s11 'Digimon: substituted → invented mascots, my hedge')" "rc=0"
prompt s12 'build a Stripe checkout'
is "12a a prompt-ledgered name accounted in its turn passes" "$(run s12 'Stripe: as named')" "rc=0"
prompt s12 'check if CI is done and merge'
is "12b the next turn owes nothing" "$(run s12 'Merged.')" "rc=0"
prompt s12 'now add Stripe refunds to the checkout'
check "12c a later prompt that names it again owes it again" "$(run s12 'Refunds added.')" "what happened to Stripe, which"

# --- 13 an interim reply while this session's background agents run is not the final one
#     (retro 2026-11-05 issue 12: "work isn't finished, background jobs running" was blocked). ---
runbg() { # $1 session, $2 final message, $3 background_tasks JSON
  jq -n --arg s "$1" --arg m "$2" --argjson bt "$3" '{hook_event_name:"Stop",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),stop_hook_active:false,last_assistant_message:$m,background_tasks:$bt}' \
    | hook -u CC_ASK_LEDGER
}
ledger s13 unity-traps
is "13a a running background subagent lets an interim reply end" \
  "$(runbg s13 "Work isn't finished, background jobs running." '[{"id":"a1","type":"subagent","status":"running","description":"scout"}]')" "rc=0"
check "13b the name is still owed once no agent runs" "$(runbg s13 'All done.' '[]')" "what happened to unity-traps, which"
ledger s13c unity-traps
check "13c a background shell alone does not defer the demand" \
  "$(runbg s13c 'Waiting on the dev server.' '[{"id":"b1","type":"shell","status":"running","description":"npm run dev"}]')" "what happened to unity-traps, which"
ledger s13d unity-traps
is "13d a running background shell that runs the suite defers the demand" \
  "$(runbg s13d 'The suite is running.' '[{"id":"b2","type":"shell","status":"running","command":"php artisan test --compact"}]')" "rc=0"
ledger s13e unity-traps
check "13e a finished test shell does not" \
  "$(runbg s13e 'All done.' '[{"id":"b3","type":"shell","status":"completed","command":"vendor/bin/phpunit"}]')" "what happened to unity-traps, which"
prompt s13f 'build a Stripe checkout'
run s13f 'no accounting' >/dev/null
runbg s13f 'Still working.' '[{"id":"a1","type":"subagent","status":"running","description":"checkout"}]' >/dev/null
prompt s13f 'now fix the Stripe checkout'
check "13f a block whose retry waited on a subagent: a prompt naming it again gets a new block, not the drop" "$(run s13f 'none')" "what happened to Stripe, which"
exit $rc
