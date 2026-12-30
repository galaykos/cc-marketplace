#!/usr/bin/env bash
# Smoke tests for ask-ledger/hooks/ledger.sh — the UserPromptSubmit hook that destructures
# a work-shaped prompt into the things it names and keeps a session ledger. Each case is a
# branch a one-character edit could remove while the happy path stays green: the trigger,
# the three extraction kinds, the clause-start exclusion, dedupe and merge across prompts,
# the substring collapse, the existing-identifier filter, the off switch, fail-open.
#
# The `run()` cases below pass cwd=/tmp deliberately: /tmp is not a git work tree, so the
# existing-identifier filter is inert there and every extraction case reads the raw
# extractor. Cases 14-16 supply a real fixture repo and are the only ones that exercise it.
set -u
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HOOK="$ROOT/plugins/ask-ledger/hooks/ledger.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available"; exit 0; }
[ -f "$HOOK" ] || { echo "FAIL: $HOOK not found"; exit 1; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export TMPDIR="$TMP"
rc=0
run() { # $1 prompt, $2 session → prints the ledger entries comma-joined after the call
  jq -n --arg pr "$1" --arg s "$2" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),cwd:"/tmp",prompt:$pr}' \
    | env -u CC_ASK_LEDGER bash "$HOOK" >/dev/null 2>&1
  key=$(printf '/nowhere/%s.jsonl' "$2" | cksum | cut -d' ' -f1)
  [ -f "$TMP/cc-ask-ledger-$key/entries" ] && paste -sd, - < "$TMP/cc-ask-ledger-$key/entries"
}
ctx() { jq -n --arg pr "$1" --arg s "$2" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),prompt:$pr}' | env -u CC_ASK_LEDGER bash "$HOOK" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext // empty'; }
check(){ if [ "$2" = "$3" ]; then echo "PASS: $1"; else echo "FAIL: $1 — got: ${2:-<none>} want: ${3:-<none>}"; rc=1; fi; }

check "1 proper nouns, quoted term, digit token with its word" \
  "$(run 'create a Laravel + React project with 2D Sprites, Digimon themed, and a "digimon" library' s1)" "digimon,2D Sprites,Laravel,React"
check "1b a quoted phrase of four-plus words is not a name; a short quoted one is" \
  "$(run 'fix the "checkout total" and review what may "take usage without any result"' s1b)" "checkout total"
check "2 a clause-start capital is not a name" "$(run 'Build the parser. Then add tests for Stripe webhooks.' s2)" "Stripe"
check "3 a question with a making verb writes no ledger" "$(run 'how do I add Redis caching?' s3)" ""
check "4 a slash command writes no ledger" "$(run '/ccm-work:task build a Redis cache' s4)" ""
held() { if [ -e "$TMP/cc-ask-ledger-$(printf '/nowhere/%s.jsonl' "$1" | cksum | cut -d' ' -f1)/free" ]; then echo held; else echo gone; fi; }
check "4b a hands-off mark holds for its request, and the next plain one clears it" \
  "$(run '/ccm-work:task --hands-off build a Stripe checkout' s4b; held s4b; run 'add a Paddle checkout' s4b >/dev/null; held s4b)" "held
gone"
check "5 a later work prompt appends without duplicates" "$(run 'now redo the sprites as Agumon and Gabumon, still Laravel' s1)" "digimon,2D Sprites,Laravel,React,Agumon,Gabumon"
check "6 names inside code spans are ignored" "$(run 'fix the build; the error mentions `Vite` and ```Webpack```' s6)" ""
check "7 stoplist words are not names" "$(run 'implement it on Monday and update the README, then Also the API' s7)" ""
check "8 the context line names the entries and the gate shape" "$(ctx 'build a Stripe checkout' s8 | grep -c 'Stripe.*as named')" "1"
out=$(jq -n '{prompt:"build a Stripe checkout",session_id:"s9",transcript_path:"/nowhere/s9.jsonl"}' | CC_ASK_LEDGER=off bash "$HOOK" 2>/dev/null)
check "9 CC_ASK_LEDGER=off is silent" "$out" ""
out=$(printf 'not json' | bash "$HOOK" 2>/dev/null; echo "rc=$?")
check "10 malformed payload fails open" "$out" "rc=0"
check "11 a harness-injected notification writes no ledger" "$(run '<system-reminder>
[SYSTEM NOTIFICATION - NOT USER INPUT]
<task-notification><result>Done. Add worked pairs: NULL, WHERE, Pagination. FAIL 0, WARN 2.</result></task-notification>
</system-reminder>' s11)" ""
check "12 a Stop-hook relay writes no ledger" "$(run 'Stop hook feedback:
[gate.sh]: ccm-guard: the ask named Stripe and the final message does not account for it. Add one line.' s12)" ""
check "13 a real ask that quotes a marker mid-sentence still writes a ledger" "$(run 'Fix candor so the Stop hook feedback: line it prints names the Stripe webhook that failed' s13)" "Stop,Stripe"
check "13b a subagent hand-back writes no ledger" "$(run 'Another Claude session sent a message:
<agent-message from="ac61f13cc0e92d08a">
[Subagent hand-back] The text below is the final report of a subagent this session delegated to.
  RV-CARD 08: Add the PopoverContent fix. NOT merge-ready until Card 09 lands.
</agent-message>' s13b)" ""
check "13c a bare agent-message tag writes no ledger" "$(run '<agent-message from="a0d31354dca16ebac">Build the Stripe adapter next.</agent-message>' s13c)" ""
check "13d a hand-back frame under a harness note writes no ledger" "$(run 'Note: relayed.
[Subagent hand-back] Create PopoverContent for Card 03.' s13d)" ""
check "18a a relay tag's attribute value is not a name (harvest 2026-12-18: t2p)" \
  "$(run '<hc from="t2p">Build the Stripe export next.</hc>' s18a)" "Stripe"
check "18b a capital opening a parenthetical clause is not a name (harvest: Standing)" \
  "$(run 'fix the theme flash (Standing yes: keep it as the original) and add Lottie animations' s18b)" "Lottie"
check "18c a name alone in parentheses still is one" "$(run 'build the site (Laravel) with Tailwind' s18c)" "Laravel,Tailwind"
check "18e names listed in parentheses stay names" "$(run 'add the importer (Laravel, Vue) and update the guide' s18e)" "Laravel,Vue"
check "18f a comparison in prose is not a tag" "$(run 'fix the check so count<limit and limit>0 holds for Stripe' s18f)" "Stripe"
check "18d plural acronyms are not names (harvest: PRs)" "$(run 'update the PRs and fix the APIs, then add Sentry' s18d)" "Sentry"
check "18g a Markdown heading is a section title, not a name (harvest: Overview, from the app's Create PR prompt)" "$(run '<create-pr-command>
## Overview

Create a pull request for the changes in this session, ready for review (not a draft).

## Steps

1. Check for uncommitted changes. If any exist, stage and commit them with a message that describes what changed and why.
2. Push the branch to the remote.

## Target

Base branch: main
</create-pr-command>' s18g)" ""
check "18h the first word of a quoted line opens its clause (harvest: Every, Moving, Owner)" "$(run 'fix these review findings:
> Every missing record shows a blank page.
> Moving the retry below the lock resets the counter.
> Owner column wraps at 768 px, and add a Stripe export' s18h)" "Stripe"
check "18k a name opening a bullet is still a name" "$(run 'build these:
- Stripe checkout
- Paddle refunds' s18k)" "Stripe,Paddle"
check "18i a name in the body under a heading still ledgers" "$(run '## Payments

add a Stripe checkout' s18i)" "Stripe"
check "18j a dash mid-clause is not a list marker" "$(run 'fix the export - Stripe broke it' s18j)" "Stripe"
check "17a a desktop-app CI event writes no ledger (shared prompt-shape list)" \
  "$(run '<ci-monitor-event>"Auto-fix pull requests" is watching owner/repo PR #105 and detected the following. Fix and push.
Failing checks: ci (php 8.4), ultra</ci-monitor-event>' s17a)" ""
check "17b a cross-session message without the relay line writes no ledger" \
  "$(run '<cross-session-message from="local_1" from-name="Domains area">Build the Navigation levels change.</cross-session-message>' s17b)" ""
check "17c a capitalised hyphen compound is a name, not the verb fix" "$(run 'Turn on Auto-fix' s17c)" ""
check "17d a lowercase fix beside it is still an ask" "$(run 'fix the Stripe webhook and turn on Auto-fix' s17d)" "Stripe,Auto-fix"
check "13n a task notification carrying attributes writes no ledger (shared prompt-shape list)" \
  "$(run '<task-notification id="t42"><result>Add the Pagination fix. FAIL 0.</result></task-notification>' s13n)" ""
check "13o an opening paste tag with no close cuts only itself, not the ask after it" "$(run 'build the Stripe adapter <pasted_content id="u7">
and the Paddle one, with the same retry policy' s13o)" "Stripe,Paddle"
check "13p a hand-back marker quoted mid-sentence is the user's ask" \
  "$(run 'Build the Stripe adapter; the relay prints [Subagent hand-back] before each report' s13p)" "Stripe"
# 13e-13g: a capital I glued to the next word is the pronoun with a missing space, not a
# name (2026-10-07: `Iinstalled` ledgered and blocked two later turns); I-names stay.
check "13e a glued I before a verb is not a name" \
  "$(run 'create a git branch, we got the new coach plugin, lets check if it works,  Iinstalled it' s13e)" ""
check "13f a glued I is dropped, the real name beside it kept" "$(run 'fix the build, Ithink the Stripe key is stale and Ineed it today' s13f)" "Stripe"
check "13g names that merely start with I still ledger" "$(run 'add Inertia and Ionic support' s13g)" "Inertia,Ionic"
# 13h-13m: a paste is reference, not the ask, and an in-word apostrophe is not a quote
# (2026-10-13: paste ids, log tokens and `t or didn` ledgered; every block a false positive).
check "13h a paste's id and log body are not names, nor is its verb the ask" "$(run 'moved the base image to the new release <pasted_content id="b7e2">Err:3 http://mirror.example InRelease
  NO_PUBKEY 9C1D2E3F4A5B6C7D
Reading package lists... run apt-get update first</pasted_content id="b7e2">' s13h)" ""
check "13i a question with a pasted dialog writes no ledger" \
  "$(run "question, which scopes do I add by hand? at <pasted_content id=\"d9a0\">Manually add scopes. Then click 'Add to table'.</pasted_content id=\"d9a0\">" s13i)" ""
check "13j the span between two contractions is not a quoted name" "$(run "fix the toggle so it says whether it doesn't or didn't save" s13j)" ""
check "13k ask text on the paste's own line still ledgers, the paste's names do not" "$(run "build a \"pixel\" theme with a Stripe checkout like this <pasted_content id=\"e1f0\">Acme Billing dialog
Confirm 'Pay now'</pasted_content id=\"e1f0\">" s13k)" "pixel,Stripe"
check "13l a quoted name beside a contraction ledgers" "$(run "add Stripe's checkout to the 'pro plan' page, it doesn't exist yet" s13l)" "pro plan"
check "13m an apostrophe inside a quoted name stays as typed; possessives are not names" \
  "$(run "fix the \"Stripe's checkout\" flow, use Laravel's queue, That's the fix" s13m)" "Stripe's checkout"
# 13q-13t: a /loop or ScheduleWakeup re-fire is not a new ask (2026-10-15). A host tick is a
# frame; a re-fired prompt is matched to the call that scheduled it in the transcript.
check "13q a host /loop tick writes no ledger" "$(run '# Autonomous loop tick (dynamic pacing)

Run the autonomous check; add the Stripe retry if the Paddle job failed.' s13u)" ""
TXL="$TMP/loop-transcript.jsonl"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"w1","name":"ScheduleWakeup","input":{"delaySeconds":1200,"reason":"fallback","prompt":"Continue: add the Stripe refund flow once the Paddle reviewer reports."}}]}}' > "$TXL"
runtp() { # $1 prompt, $2 transcript → the ledger entries for that transcript's context
  jq -n --arg pr "$1" --arg tp "$2" '{hook_event_name:"UserPromptSubmit",session_id:"sl",transcript_path:$tp,cwd:"/tmp",prompt:$pr}' \
    | env -u CC_ASK_LEDGER bash "$HOOK" >/dev/null 2>&1
  key=$(printf '%s' "$2" | cksum | cut -d' ' -f1)
  [ -f "$TMP/cc-ask-ledger-$key/entries" ] && paste -sd, - < "$TMP/cc-ask-ledger-$key/entries"
}
check "13r a ScheduleWakeup re-fire writes no ledger" "$(runtp 'Continue: add the Stripe refund flow once the Paddle reviewer reports.' "$TXL")" ""
check "13s a typed ask beside the scheduled call still ledgers" "$(runtp 'add the Stripe refund flow' "$TXL")" "Stripe"
# 13u-13ac: non-deliverables ledgered in real sessions (retro 2026-11-05 issue 12). Each quote got a
# work verb where the extract cut it off, because the bare quote is not work-shaped.
check "13u a file name and a milestone label are not names" \
  "$(run 'Read CLAUDE.md and continue with Milestone 0, then fix the M0 build' s13u)" ""
check "13v beside them a real name still ledgers" "$(run 'Read CLAUDE.md, then add Stripe to M0' s13v)" "Stripe"
check "13w hex fragments of a session id or path are not names; a digit-letter token still is" \
  "$(run 'fix what broke in …/77eb…/notes.md for session 8aca-4f10 and add 2D Sprites' s13w)" "2D Sprites"
check "13x a filler word after a digit token is not part of it" "$(run 'make a 3D etc model' s13x)" "3D"
check "13y MCP is not a name; the service beside it is" "$(run 'I connected MCP to Higgsfield, now make the hero image' s13y)" "Higgsfield"
check "13z the alternative after an or is not ledgered, the first offer is" \
  "$(run 'make the sprites: use Kenney packs, or generate with Comfy' s13z)" "Kenney"
check "13z2 without a comma, an and-clause after the offer is new work and still ledgers" \
  "$(run 'make the sprites: use Kenney packs or generate with Comfy and add Stripe' s13z2)" "Kenney,Stripe"
check "13aa a plus-joined stack is three names, not one" "$(run 'set up Laravel+InertiaJS+React and build the dashboard' s13aa)" "Laravel,InertiaJS,React"
check "13ab named features still ledger" "$(run 'add Leveling and Gacha systems' s13ab)" "Leveling,Gacha"
check "13ac a rename target ledgers" "$(run 'rename the plugin to unity-traps' s13ac)" "unity-traps"

# --- 14-16 the existing-identifier filter (2026-09-22). A name the repo already carries
#     is code to be REPAIRED, not a thing to be delivered; ledgering it made the Stop gate
#     demand an accounting line for every class the ask happened to mention. ---
if command -v git >/dev/null 2>&1; then
  FX="$TMP/fixture"; mkdir -p "$FX/app"
  git -C "$FX" init -q 2>/dev/null
  printf '# Acme\nA Laravel + Inertia app.\n' > "$FX/README.md"
  printf '<?php\nuse App\\Models\\Invoice;\nclass OrderController {}\n' > "$FX/app/OrderController.php"
  printf '{"dependencies":{"@inertiajs/react":"^2.0","react":"^19.0"}}\n' > "$FX/package.json"
  git -C "$FX" add -A >/dev/null 2>&1
  git -C "$FX" -c user.email=t@t -c user.name=t commit -qm init >/dev/null 2>&1
  runat() { # $1 prompt, $2 session, $3 cwd
    jq -n --arg pr "$1" --arg s "$2" --arg c "$3" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),cwd:$c,prompt:$pr}' \
      | env -u CC_ASK_LEDGER bash "$HOOK" >/dev/null 2>&1
    key=$(printf '/nowhere/%s.jsonl' "$2" | cksum | cut -d' ' -f1)
    [ -f "$TMP/cc-ask-ledger-$key/entries" ] && paste -sd, - < "$TMP/cc-ask-ledger-$key/entries"
  }
  check "14 identifiers the repo already carries are not ledgered" \
    "$(runat 'Fix the eager loading in OrderController so Invoice loads under Inertia' s14 "$FX")" ""
  check "15 case does not save an existing name (Laravel vs laravel)" \
    "$(runat 'update the Laravel config' s15 "$FX")" ""
  check "16 a name the repo has never heard of still ledgers" \
    "$(runat 'add a Stripe checkout to OrderController' s16 "$FX")" "Stripe"
  check "16b a plus-joined stack the repo already runs is dropped part by part" \
    "$(runat 'set up Laravel+InertiaJS+React and build the dashboard' s16b "$FX")" ""
else
  echo "SKIP: 14-16 existing-identifier filter (git not available)"
fi
exit $rc
