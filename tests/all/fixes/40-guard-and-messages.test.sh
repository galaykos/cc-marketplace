#!/usr/bin/env bash
# G: ccm-guard and the prompt, Stop and tool messages of all four plugins.
. "$(dirname "$0")/setup.sh"

g="$T/g"; mkdir -p "$g/home" "$g/tmp"
# g_hook <script> <payload> [VAR=value ...]: one hook run in a clean environment.
g_hook() { local s=$1 in=$2; shift 2; printf '%s' "$in" | env -i PATH="$PATH" HOME="$g/home" TMPDIR="$g/tmp" CLAUDE_PROJECT_DIR="$P" CLAUDE_PLUGIN_ROOT="$(dirname "$(dirname "$s")")" "$@" bash "$s" 2>/dev/null; }
g_n=0
# g_say <script> <prompt> [VAR=value ...]: what a prompt hook prints on a session's first prompt.
g_say() { local s=$1 p=$2 id="g-$$-$RANDOM-$RANDOM"; shift 2; g_hook "$s" "$(jq -cn --arg p "$p" --arg c "$P" --arg i "$id" '{hook_event_name:"UserPromptSubmit",session_id:$i,transcript_path:("/nowhere/"+$i+".jsonl"),cwd:$c,prompt:$p}')" "$@"; }
g_names() { g_say "$guard/parts/ask-ledger/hooks/ledger.sh" "$1" | jq -r '.hookSpecificOutput.additionalContext' | sed -n 's/.*the request names \(.*\)\. Your final reply.*/\1/p'; }

out="$(g_names 'add dark mode that should look like Linear and a Contact Us form for Acme Coffee')|$(g_names 'build an app like Tinder but with Stripe')|$(g_names 'write a client for Stripe, PayPal and Adyen')|$(g_names "I'd like Paddle, build the checkout")|$(g_names 'build an app like Airbnb with Supabase and Stripe')"
[ "$out" = 'Contact Us, Acme Coffee|Stripe|Stripe, PayPal, Adyen|Paddle|Supabase, Stripe' ] && ok || bad "the ledger skips comparisons and keeps a two-word name whole" "$out"
out="$(g_names 'fix the API README')$(g_names 'add the banner by Friday December 5')$(g_names 'fix the PR Claude made')"; [ -z "$out" ] && ok || bad "two words that are no names do not make one" "$out"
mkdir -p "$P/g-ledger" && printf 'zebrafish\nquokka\n' > "$P/g-ledger/words.txt" && git -C "$P" add -N g-ledger/words.txt
out="$(g_names 'fix the Zebrafish Quokka page')|$(g_names 'fix the Zebrafish Wombat page')|$(g_names 'rename it to "Zebrafish Quokka"')"
[ "$out" = '|Zebrafish Wombat|Zebrafish Quokka' ] && ok || bad "a joined name the repo has word by word is not new" "$out"

# G23: what an earlier reply said is unknown without a transcript.
g_stop() { local s=$1 id=$2 tp=$3 m=$4; g_hook "$s" "$(jq -cn --arg i "$id" --arg t "$tp" --arg c "$P" --arg m "$m" '{hook_event_name:"Stop",session_id:$i,transcript_path:$t,cwd:$c,stop_hook_active:false,last_assistant_message:$m}')"; }
g_turn() { local id="g23-$RANDOM-$RANDOM" tp; tp="$g/$id.jsonl"; [ "$1" = none ] || printf '{"type":"user","message":{"role":"user","content":"x"}}\n' > "$tp"
  g_hook "$guard/parts/ask-ledger/hooks/ledger.sh" "$(jq -cn --arg i "$id" --arg t "$tp" --arg c "$P" '{hook_event_name:"UserPromptSubmit",session_id:$i,transcript_path:$t,cwd:$c,prompt:"add a Stripe checkout"}')" >/dev/null
  g_stop "$guard/parts/ask-ledger/hooks/gate.sh" "$id" "$tp" "$2" | jq -r '.reason // empty'; }
out="$(g_turn none 'Added. Stripe: as named.')|$(g_turn none 'Added it.' | grep -c 'does not say what happened to Stripe')|$(g_turn kept 'Added. Stripe: as named.' | grep -c 'does not restate the ask')"
[ "$out" = '|1|1' ] && ok || bad "no transcript: no block for the Reading line, still one for a name" "$out"
printf '{"type":"user","message":{"role":"user","content":"x"}}\n' > "$g/kept.jsonl"; printf 'one line\n' > "$P/g-one.ts"
g_cite() { g_stop "$guard/parts/candor/hooks/gate.sh" "c-$RANDOM" "$1" "$2" | jq -r '.reason // empty' | grep -c 'cites a location that does not exist'; }
out="$(g_cite "$g/gone.jsonl" 'It is in deep/ghost.ts:12.')|$(g_cite "$g/kept.jsonl" 'It is in deep/ghost.ts:12.')|$(g_cite "$g/gone.jsonl" 'It is in g-one.ts:900.')"
[ "$out" = '0|1|1' ] && ok || bad "no transcript: a file not found here is not called invented" "$out"

R1="$work/parts/taskmaster/hooks/remind.sh"; IN="$work/parts/taskmaster/hooks/intake.sh"
out=$(g_say "$R1" 'build a landing page for my bakery'); case "$out" in *'or an intake line came with it: ask in rounds'*'the user types /ccm-work:start'*) ok ;; *) bad "the reminder agrees with the intake line" "$out" ;; esac
out="$(g_say "$R1" 'build a rate limiter for checkout' | grep -c 'a library or service may already do')$(g_say "$R1" 'add a wishlist to the shop' | grep -c 'a library or service may already do')$(g_say "$R1" 'write a page for our existing payment provider' | grep -c 'a library or service may already do')$(g_say "$work/parts/approaches/hooks/remind.sh" 'build a rate limiter for checkout' | grep -c .)$(g_say "$work/parts/approaches/hooks/remind.sh" 'hand-roll a csv parser' | grep -c '^ccm-work: before writing')"
[ "$out" = 10001 ] && ok || bad "the commodity advice rides the winning reminder, once" "$out"
out="$(g_say "$R1" 'ultra-task build a rate limiter')"; case "$out" in *'small, clear ask'*) bad "a boosted ask keeps the library advice alone" "$out" ;; *'a library or service may already do'*) ok ;; *) bad "a boosted ask keeps the library advice alone" "$out" ;; esac
out=$(g_say "$work/parts/approaches/hooks/remind.sh" '<hc from="c">x</hc>'$'\n''implement a session cache'); [ -z "$out" ] && ok || bad "the user's words after a relay draw the advice from one hook" "$out"
out="$(g_say "$R1" 'ultra-goal build a todo app')$(g_say "$IN" 'ultra-goal build a todo app')"
case "$out" in *'small, clear ask'* | *'ask in rounds'*) bad "a hands-off run is not told to ask" "$out" ;; *'Do not ask'*'goal ledger'*) ok ;; *) bad "a hands-off run is not told to ask" "$out" ;; esac
g_ask() { printf '%s\n' "$(jq -cn --arg p "$1" '{type:"user",message:{role:"user",content:$p}}')" > "$g/ask.jsonl"; rm -rf "$g"/tmp/cc-intake-*
  g_hook "$IN" "$(jq -cn --arg t "$g/ask.jsonl" --arg c "$P" '{hook_event_name:"PreToolUse",session_id:"ga",transcript_path:$t,cwd:$c,tool_name:"AskUserQuestion",tool_use_id:"t1",tool_input:{questions:[{question:"Which framework?",header:"Stack",options:[{label:"Next.js"}]}]}}')" | grep -c '"deny"'; }
out="$(g_ask 'landing page for a gym pls')$(g_ask 'ultra-goal build a landing page')$(g_ask 'site for debugging')"; [ "$out" = 100 ] && ok || bad "a technical batch is sent back on a verbless ask, not on a hands-off run" "$out"

CR1="$work/parts/approaches/hooks/consult-remind.sh"; miss=""
g_log=$(printf '<pasted_content id="1">\nfailed third time, running rm -rf ./cache\n</pasted_content id="1">')
for p in "$g_log" "$g_log"$'\nfix this' 'Another Claude session sent a message: I ran rm -rf dist' '[Subagent hand-back] tried everything' '<system-reminder>force-push is blocked</system-reminder>'; do [ -z "$(g_say "$CR1" "$p")" ] || miss="$miss[$p]"; done
[ -n "$(g_say "$CR1" 'drop table old_orders')" ] || miss="$miss[typed]"; [ -z "$miss" ] && ok || bad "the consult line reads only what the user typed" "$miss"

for f in "$work/parts/taskmaster/hooks/preview-guard.sh" "$design/parts/ui-ux/hooks/preview-guard.sh"; do
  mkdir -p "$P/.cc-artifacts/taskmaster/mockups"; : > "$P/.cc-artifacts/taskmaster/mockups/a.html"
  out=$(g_hook "$f" "$(jq -cn --arg f "$P/.cc-artifacts/taskmaster/mockups/a.html" --arg c "$P" '{hook_event_name:"PreToolUse",cwd:$c,tool_name:"Artifact",tool_input:{file_path:$f}}')" | jq -r '.hookSpecificOutput.permissionDecision + " " + .hookSpecificOutput.permissionDecisionReason')
  case "$out" in ask*'ccm-work and ccm-design each have this guard'*) ok ;; *) bad "${f#"$T"/} names both guards" "$out" ;; esac
done

mkdir -p "$g/prog/.cc-artifacts/overseer"; printf '{"goal":"x","milestones":[{"id":"m1","title":"a","status":"todo"}]}' > "$g/prog/.cc-artifacts/overseer/program.json"
out=$(g_hook "$work/parts/overseer/hooks/announce.sh" "$(jq -cn --arg c "$g/prog" '{cwd:$c}')"); case "$out" in *'The user types /ccm-work:resume'*) ok ;; *) bad "the open program line leaves the command to the user" "$out" ;; esac

mkdir -p "$P/.cc-artifacts/design-kit/boards"; : > "$P/.cc-artifacts/design-kit/boards/b.html"; printf '{"v":2,"board":"b.html","picked":2}\n' > "$P/.cc-artifacts/design-kit/decisions.jsonl"
out=$(g_say "$design/parts/design-kit/hooks/unread-pick.sh" ok | sed -n 's/.*\. \x60\(bash .*\) decision --latest --consume\x60.*/\1/p'); f=$(eval "set -- $out"; printf '%s' "${2:-}")
[ -n "$f" ] && [ -f "$f" ] && ok || bad "the pick notice prints a dk.sh that exists" "$out"; rm -rf "$P/.cc-artifacts/design-kit"

miss=""; sums=""
for f in "$IN" "$design/parts/craft-layer/hooks/look-first.sh" "$design/parts/craft-layer/hooks/render-nudge.sh"; do
  awk '/^cc_build_ask\(\) \{/ { p = 1 } p && /^cc_build_ask_seen\(\) \{/ { exit } p' "$f" > "$g/ask.sh"; sums="$sums$(cksum < "$g/ask.sh")
"
  got=$(. "$g/ask.sh"; while IFS= read -r p; do cc_build_ask "${p#* }" && w=+ || w=-; [ "$w" = "${p%% *}" ] || printf '[%s]' "$p"; done <<'ASKS'
+ landing page for a gym pls
+ new marketing site for our saas
+ a portfolio site with my photos
+ website for my store
+ one-page site for an italian restaurant
+ redesign the homepage
- page for the retry logic
- a table with users
- site for debugging
- app for testing the queue
- landing page for a typo fix
- site with my broken header
- website for my client is down
- site for my client 404s on /about
- app for my client times out
- new app for my dad freezes on login
- website for my store: rename the cart
- app for our drivers keeps logging me out
- the site for our saas
- site for our docs returns 404
- app with a white screen
- landing page for our app crashes on Safari
- check landing page for a typo
- test site for our staging server
- deploy site for my client
- what about a site for our saas
- app for an api endpoint
ASKS
)
  miss="$miss$got"
done
[ -z "$miss" ] && [ "$(printf '%s' "$sums" | sort -u | wc -l)" -eq 1 ] && ok || bad "a verbless surface ask is an ask, its neighbours are not, alike in the three copies" "$miss $sums"

RP="$guard/parts/skill-router/hooks/route-prompt.sh"; miss=""
for p in 'hook up mailchimp to the signup form' 'get rid of the pointless comments' 'swap the logo' 'can you move this to postgres' 'bump axios to 1.9' 'rename OrderService to CheckoutService' 'please delete the old banner' 'fix the useAuth hook'; do [ -n "$(g_say "$RP" "$p")" ] || miss="$miss[silent: $p]"; done
for p in 'the update is live' 'rename is done' 'what changed' 'move on' 'swap in progress' 'the change log' 'please update me when it is done' 'move forward with option 2' 'change nothing, just tell me what you think' 'fix the ccm-guard hook that blocks my commit'; do [ -z "$(g_say "$RP" "$p")" ] || miss="$miss[spoke: $p]"; done
for f in "$R1" "$work/parts/debugging/hooks/remind.sh" "$work/parts/approaches/hooks/remind.sh" "$CR1" "$code/parts/api-design/hooks/remind.sh"; do [ -z "$(g_say "$f" 'fix the ccm-work hook: it is still failing for the third time, tried everything, write an oauth cache')" ] || miss="$miss[${f#"$T"/}]"; done
[ -z "$miss" ] && ok || bad "the command line opens on change verbs, and no reminder on work on these plugins" "$miss"

out=$(python3 -I -c 'import importlib.util,sys; s=importlib.util.spec_from_file_location("u",sys.argv[1]); m=importlib.util.module_from_spec(s); s.loader.exec_module(m); print(m.report_line({"completed":1,"updated":3}))' "$updater/parts/plugin-updater/scripts/plugin_updates.py" 2>&1)
case "$out" in 'ccm-updater, background run'*) ok ;; *) bad "the update report names ccm-updater" "$out" ;; esac
out=$(g_say "$guard/parts/candor/hooks/mode.sh" 'hello there' CC_TERSE=wenyan-full); case "$out" in *"the terse-output skill's references/wenyan.md"*) ok ;; *) bad "the wenyan line says whose file it names" "$out" ;; esac
out="$(bash "$guard/parts/candor/scripts/candor-scan.sh" --session-file "$g/kept.jsonl" 2>&1; bash "$guard/parts/secret-scanning/scripts/scan-range.sh" "$P/g-one.ts" 2>&1)"; miss=""
for f in $(printf '%s\n' "$out" | grep -oE '[a-z/-]*hooks/[a-z.]+'); do [ -f "$guard/$f" ] || miss="$miss $f"; done; [ -z "$miss" ] && [ "$(printf '%s\n' "$out" | grep -c 'hooks/')" -ge 2 ] && ok || bad "the scans print paths that exist" "$miss $out"
grep -q 'only when it is installed' "$guard/parts/skill-router/hooks/compact-capsule.sh" && bad "ccm-guard does not ask whether it is installed" "compact-capsule.sh" || ok

miss=""
g_pre() { g_hook "$1" "$(jq -cn --arg f "$P/$2" --arg t "$3" --arg c "$P" '{hook_event_name:"PreToolUse",session_id:"g22",transcript_path:"/nowhere/g22.jsonl",cwd:$c,tool_name:"Write",tool_input:{file_path:$f,content:$t}}')" | jq -r '.hookSpecificOutput | .permissionDecisionReason // .additionalContext // empty'; }
mkdir -p "$P/src"; printf 'export const a = 1\n' > "$P/src/g-el.ts"
case "$(g_pre "$code/parts/code-review/hooks/scan.sh" src/g-n.ts $'// increment the counter\ncounter++\n')" in 'ccm-code comment-discipline: '*) ;; *) miss="$miss scan" ;; esac
case "$(g_pre "$code/parts/code-review/hooks/scan.sh" src/g-el.ts $'// ... existing code ...\nexport const b = 2\n')" in 'ccm-code elision-guard: '*) ;; *) miss="$miss elision" ;; esac
case "$(g_pre "$code/parts/database/hooks/guard.sh" migrations/g.sql $'DROP TABLE users;\n')" in 'ccm-code destructive-SQL guard: '*) ;; *) miss="$miss sql" ;; esac
for f in density verbosity; do grep -qE "printf ['\"]comment-discipline" "$code/parts/code-review/hooks/$f.sh" && miss="$miss $f"; done
[ -z "$miss" ] && ok || bad "code messages name ccm-code" "$miss"
rm -rf "$P/g-ledger" "$P/g-one.ts" "$P/src/g-el.ts" "$P/.cc-artifacts/taskmaster/mockups"; git -C "$P" reset -q 2>/dev/null

finish
