#!/usr/bin/env bash
# Smoke tests for ask-ledger/hooks/gate.sh — the Stop gate that refuses a final message
# without an accounting line per ledgered name. Branches: no ledger → silent; every name
# accounted → silent; one missing → a JSON block naming it; the four statuses all count, substituted and
# omitted only beside `(you approved)`; a case-insensitive match; one block per name per ask; the off switch; fail-open; an accounted
# name is not owed by later turns unless a later prompt names it again; the Reading line (14).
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
prompt() { # $1 session, $2 prompt → runs ledger.sh as the UserPromptSubmit before a Stop; the Reading line is off, section 14 tests it
  jq -n --arg s "$1" --arg pr "$2" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:("/nowhere/"+$s+".jsonl"),cwd:"/tmp",prompt:$pr}' \
    | env -u CC_ASK_LEDGER CC_ASK_LEDGER_READING=off bash "$ROOT/plugins/ask-ledger/hooks/ledger.sh" >/dev/null 2>&1
}

check "1 no ledger: silent" "$(run s0 'done')" "rc=0"
ledger s1 Laravel "2D Sprites" Digimon
is "2 all accounted: silent" "$(run s1 $'Laravel: as named\n2D Sprites: as named\nDigimon: substituted → invented mascots, the artwork is licensed (you approved)')" "rc=0"
ledger s1a Laravel "2D Sprites" Digimon
r=$(run s1a $'Laravel: as named\n2D Sprites: as named\nDigimon: substituted → invented mascots, my hedge, not asked')
check "2a a substitution with no yes from the user is sent back" "$r" "ccm-guard sent the turn back: the reply swaps or drops Digimon without your yes."
check "2b and the block tells the model to ask" "$r" 'That is their choice: ask with AskUserQuestion, with keeping it as named and each alternative as options'
ledger s1b Laravel "2D Sprites" Digimon
r=$(run s1b $'Laravel: as named\n2D Sprites: as named')
check "3 one missing blocks (JSON decision on stdout, exit 0)" "$r" "rc=2"
ledger s1d Laravel Digimon
sm=$(jq -n '{hook_event_name:"Stop",session_id:"s1d",transcript_path:"/nowhere/s1d.jsonl",stop_hook_active:false,last_assistant_message:"Laravel: as named"}' \
  | env -u CC_ASK_LEDGER bash "$HOOK" 2>/dev/null | jq -r .systemMessage)
is "3b the block tells the person why in one plain line" "$sm" "ccm-guard sent the turn back: the reply does not say what happened to Digimon."
check "4 the block names the missing entry" "$r" "what happened to Digimon"
check "4b the block asks for the answer's verdict before the name lines" "$r" "Restate the answer's one-line verdict first, then one line per name"
ledger s1c Laravel "2D Sprites" Digimon
is "5 omitted counts, case-insensitive" "$(run s1c $'laravel: OMITTED → out of scope (You Approved)\n2d sprites: as named\ndigimon: as named')" "rc=0"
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
check "6a it tells the person in one line what it drops" "$r" "ccm-guard: after one block the reply still does not say what happened to Stripe;"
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
check "6g and its line for the person names the name already asked about" "$r" "ccm-guard: after one block the reply still does not say what happened to Stripe;"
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
is "11b the retry owes only the names the block listed" "$(run s11 'Digimon: substituted → invented mascots, the artwork is licensed (you approved)')" "rc=0"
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

# --- 14 the Reading line (2026-12-21). Acme v1's first turn restated repo facts and planned infra first, never the
#     ask; the user corrected that reading twice. Fixtures: v1's first prompt and its first turn's text, verbatim. ---
V1_PROMPT=$'This is a fresh folder that will be the Website for acme.example our app that we work on at \napp-repo folder, look at milestones to see what type of app it is. we also worked on logo design for it by /design \n\ntheme files for app are at metronic.\n\nWe want to achieve couple of things.\n\n1. Create a unified design for both website and later on to the app itself when we finish\n2. System design / Design language\n\n\nSo lets first talk about the website, keep in mind the app will be at domain app.acme.example so it is separate. we want the website to be built with SSR, and it will be hosted via Cloudflare workers so mainly static. with robots.txt, seo taken into account etc..\n\nLets plan accordingly'
IFS= read -r -d '' V1_REPLY <<'EOF'
I've written the plan to [PLAN.md](PLAN.md), with your four answers in section 8. Nothing has been built or set up yet.

**What I took from your repos**
- **The product:** from the milestone branches (m1 to m10) and the brief, Acme turns a customer's own server into a managed Docker host. They connect the server and GitHub, and Acme detects the stack, deploys with zero downtime, and offers one-click rollback.
- **The logo already tells the story:** your server is the dock and your apps are the containers. The colours are navy `#0D1B2A`, orange `#FF6A2B`, slate `#5B6B7D` and mist `#9FB0C3`.
- **The app doesn't use the brand yet:** its Metronic theme still runs on the default grey palette, and the brand only appears in the logo files.

**Things that shape the design system**
- **Re-theming the app is cheap.** The app's ReUI components read a fixed set of colour variables (like `--primary` and `--background`). If our tokens fill in those same names, the app re-themes by swapping one CSS file, with no component changes.
- **Brand orange can't be used for text.** It is only 2.9:1 against white in both directions, which fails accessibility. The rule is:
  - Orange buttons get navy labels (6.1:1).
  - Orange links and text use a darker orange.
  - Bright orange is for fills and accents only.
  - Red for errors and amber for warnings must stay clearly apart from the brand orange.
- **Dark mode should be navy-based, not grey.** That is the most visible brand improvement for the app.
- **Deployment status badges** (queued, building, live, failed, and so on), log viewers and terminal blocks get designed once. They show up as product shots on the website and for real in the app.

**Website**
- Astro pre-renders every page to static HTML, served from Cloudflare Workers.
- The only dynamic route is the waitlist sign-up: it runs on the Worker, stores entries in Cloudflare D1, and uses Turnstile against spam.
- SEO setup includes:
  - `robots.txt` and an auto-generated sitemap
  - canonical URLs and Open Graph tags on every page
  - share images generated at build time
  - structured data (JSON-LD) and RSS
  - quality checks in CI: Lighthouse scores, broken links, a Playwright smoke test
- Branch preview deploys are always marked noindex.
- Beyond the core pages, the plan adds `/deploy/<framework>` and `/compare/<competitor>` pages for search traffic.

**One fix needed in the app:** its `public/robots.txt` currently allows search engines to index everything on `app.acme.example`. It should block all crawling. I've put that in Phase 5.

**Phases**
- **0:** tokens and the design-language doc.
- **1:** the site skeleton deploying to Workers, with the SEO setup.
- **2:** core pages and the waitlist.
- **3:** blog, changelog and the search-focused pages.
- **4:** docs.
- **5:** apply the tokens to the app.
EOF
V1_REPLY=${V1_REPLY%$'\n'}
V1_NAMES='Website, Design, SSR, Cloudflare: pending → plan only, nothing built yet'
V1_ASK='Which audience does the landing page speak to first: solo developers, or agencies running client servers?'
ask() { # $1 session, $2 prompt, then env assignments → ledger.sh's context line; the transcript is $TMP/<session>.jsonl
  local s="$1" p="$2"; shift 2
  jq -cn --arg p "$p" '{type:"user",uuid:"u1",message:{role:"user",content:$p}}' >> "$TMP/$s.jsonl"
  jq -n --arg s "$s" --arg t "$TMP/$s.jsonl" --arg pr "$p" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:$t,cwd:"/tmp",permission_mode:"default",prompt:$pr}' \
    | env -u CC_ASK_LEDGER "$@" bash "$ROOT/plugins/ask-ledger/hooks/ledger.sh" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext // empty'
}
turn() { # $1 session, then the turn's assistant texts in order; the last is the reply the Stop reads → the gate's verdict
  local s="$1" t; shift
  for t in "$@"; do jq -cn --arg t "$t" '{type:"assistant",uuid:"a",message:{role:"assistant",content:[{type:"text",text:$t}]}}' >> "$TMP/$s.jsonl"; done
  jq -n --arg s "$s" --arg tp "$TMP/$s.jsonl" --arg m "$t" --argjson bt "${BT:-[]}" '{hook_event_name:"Stop",session_id:$s,transcript_path:$tp,cwd:"/tmp",permission_mode:"default",stop_hook_active:false,last_assistant_message:$m,background_tasks:$bt}' \
    | hook -u CC_ASK_LEDGER
}
FOUND='Found the product brief (self-hosted deploy panel); now locating the logo work.'
PLAN='Brand, app stack and Metronic tokens reviewed; drafting the plan now.'
READ='Reading: a marketing site for acme.example and one design language for site and app; audience and look are open, so I ask about them before planning SSR, hosting or SEO.'
check "14a the session's first work-shaped prompt asks for a Reading line" "$(ask v1 "$V1_PROMPT")" 'open your first reply with `Reading: <the ask in one sentence'
r=$(turn v1 "$FOUND" "$PLAN" "$V1_REPLY"$'\n'"$V1_NAMES")
check "14b v1's first turn, names accounted but the ask never restated, is sent back for its Reading line" "$r" 'the first reply does not restate the ask in a Reading line. ccm-guard: your first reply to this request does not restate the ask.'
check "14c the stop after that block passes and says it drops the line" "$(turn v1 "$V1_REPLY")" 'it will not ask again this session. rc=0'
ask v1r "$V1_PROMPT" >/dev/null
is "14d the same turn with a Reading line opening its plan announcement and a question passes" "$(turn v1r "$FOUND" "$READ"$'\n'"$PLAN" "$V1_REPLY"$'\n'"$V1_NAMES"$'\n'"$V1_ASK")" "rc=0"
ask v1q "$V1_PROMPT" >/dev/null
check "14d2 a Reading line with no question to the user is sent back" "$(turn v1q "$FOUND" "$READ"$'\n'"$PLAN" "$V1_REPLY"$'\n'"$V1_NAMES")" 'the first reply asks you nothing about the request. ccm-guard: your first reply to this request asks the user nothing.'
is "14e a later work prompt in the same session owes no new line" "$(ask v1r 'Approve, build tokens')|$(turn v1r 'Phase 0 is done: the tokens package is built.')" "|rc=0"
is "14f a chat question owes nothing" "$(ask q1 'Did you understand what the product does before reading the headline?')|$(turn q1 'Yes: a panel that turns your own VPS into a Docker host.')" "|rc=0"
ask v1b "$V1_PROMPT" >/dev/null
r=$(BT='[{"id":"a1","type":"subagent","status":"running","description":"read the app milestones"}]' turn v1b "Reading the app milestones in the background."$'\n'"$V1_NAMES")
check "14g a first reply that only dispatched background agents still owes it" "$r" 'does not restate the ask in a Reading line'
is "14h CC_ASK_LEDGER_READING=off asks for no line" "$(ask v1o "$V1_PROMPT" CC_ASK_LEDGER_READING=off | grep -c Reading)|$(turn v1o "$V1_REPLY"$'\n'"$V1_NAMES")" "0|rc=0"
# 14i the Reading search reads only assistant lines: a long first turn's tool results never reach jq (a jq shim records its input).
mkdir -p "$TMP/shim"; JQ=$(command -v jq)
printf '#!/bin/bash\ncase " $* " in *" -rR "*) tee -a "%s" | "%s" "$@" ;; *) exec "%s" "$@" ;; esac\n' "$TMP/jq-in" "$JQ" "$JQ" > "$TMP/shim/jq"; chmod +x "$TMP/shim/jq"
ask v1t "$V1_PROMPT" >/dev/null
jq -cn --arg t "$READ" '{type:"assistant",uuid:"a",message:{role:"assistant",content:[{type:"text",text:$t}]}}' >> "$TMP/v1t.jsonl"
jq -cn '{type:"user",message:{role:"user",content:[{type:"tool_result",tool_use_id:"toolu_r",content:"src/pages/index.astro"}]}}' >> "$TMP/v1t.jsonl"
r=$(PATH="$TMP/shim:$PATH" turn v1t "$V1_REPLY"$'\n'"$V1_NAMES"$'\n'"$V1_ASK")
if [ "$r" = "rc=0" ] && [ -s "$TMP/jq-in" ] && ! grep -q tool_result "$TMP/jq-in"; then echo "PASS: 14i an earlier Reading line is found, and no tool_result line reaches jq"
else echo "FAIL: 14i Reading search reads assistant lines only — got: $r; jq read $(grep -c tool_result "$TMP/jq-in" 2>/dev/null) tool_result lines"; rc=1; fi

exit $rc
