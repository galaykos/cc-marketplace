#!/usr/bin/env bash
# The write block of 95-ask-*.txt: no project file before the user has answered a question about the request in hand.
. "$(dirname "$0")/setup.sh"

A=$P/ask; mkdir -p "$A/src" "$T/ask"; git -C "$A" init -q
gate() { # <session> <payload>
  printf '%s' "$2" | jq -c --arg s "$1" --arg t "$A/$1.jsonl" --arg d "$A" '{session_id:$s,transcript_path:$t,cwd:$d} + .' \
    | TMPDIR="$T/ask" CLAUDE_PLUGIN_ROOT="$work/parts/taskmaster" CLAUDE_PROJECT_DIR="$A" CC_CLARIFY_GATE="${GATE-}" bash "$work/parts/taskmaster/hooks/clarify-gate.sh" 2>&1
}
log_user() { jq -cn --arg p "$2" '{type:"user",message:{role:"user",content:$p}}' >> "$A/$1.jsonl"; }
log_claude() { jq -cn --arg p "$2" '{type:"assistant",message:{role:"assistant",content:[{type:"text",text:$p}]}}' >> "$A/$1.jsonl"; }
say() { gate "$1" "$(jq -cn --arg p "$2" '{hook_event_name:"UserPromptSubmit",prompt:$p}')"; log_user "$1" "$2"; }
edits() { gate "$1" "$(jq -cn --arg f "${2:-$A/src/app.js}" '{hook_event_name:"PreToolUse",tool_name:"Edit",tool_input:{file_path:$f,old_string:"a",new_string:"b"}}')"; }
shell() { gate "$1" "$(jq -cn --arg c "$2" '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:$c}}')"; }
answers() { gate "$1" "$(jq -cn --argjson a "$2" '{hook_event_name:"PostToolUse",tool_name:"AskUserQuestion",tool_input:{questions:[{question:"q1"},{question:"q2"}]},tool_response:{questions:[{question:"q1"},{question:"q2"}],answers:$a}}')"; }
held() { case "$2" in *'"permissionDecision":"deny"'*) ok ;; *) bad "$1" "not held: $2" ;; esac; }
open_() { [ -z "$2" ] && ok || bad "$1" "$2"; }
# Each first request, a small one or one with no build verb included, is held until it is answered.
i=0
for p in 'fix the typo in the header' 'add a settings page to the app' 'improve the onboarding flow' 'the dashboard should show revenue per month' 'can you add dark mode?' '/ccm-work:run tasks/00-INDEX.md' \
  'I never want it to decide for me, build the export' 'add a "no questions asked" refund note' 'you decide the colour, I pick the rest: add a banner' 'why did you decide that? make the header blue' 'what does ultra-goal do?' 'the ultra-goal section in the README is wrong, fix it' \
  'Add a --hands-off flag to our deploy CLI and document it' 'Fix the README section on --run-to-end, it is out of date' 'write the docs for --hands-off' '/ccm-work:debug goal page crashes on load' '/ccm-work:plan goal tracking for the dashboard' '/ccm-work:debug the --hands-off flag is ignored'; do
  i=$((i + 1)); say "h$i" "$p" >/dev/null; held "held: $p" "$(edits "h$i")"; held "held again: $p" "$(edits "h$i")"
done
# The user's own words, or a mode typed in the request, settle it.
for p in 'fix the typo, no questions' 'build the export. You decide.' "add dark mode and don't ask" 'just do it' '/ccm-work:start a CRM --hands-off' '/ccm-work:task goal add export' '/ccm-work:task goal-lean add export' 'ultra-goal build the export' '/ccm-design:film launch --run-to-end' \
  '/ccm-work:start a CRM --hands-off --budget-tokens 5000000' '/ccm-work:start a page my team can sign up for --hands-off' '/ccm-work:resume m2 --hands-off' '--hands-off program: m2 is still "building". Go on.' 'go on --hands-off' 'build the export --hands-off' 'ultra-goal do the export and the import' \
  '/goal "program.sh next prints none, or stop after 8 turns --hands-off'; do
  i=$((i + 1)); say "f$i" "$p" >/dev/null; open_ "free: $p" "$(edits "f$i")"
done
# A dialog counts when every question has an answer; a new request opens the block again.
say d1 'add a settings page' >/dev/null; answers d1 '{"q1":"A"}' >/dev/null; held "a half-answered dialog (timed out) settles nothing" "$(edits d1)"
answers d1 '{}' >/dev/null; held "an empty dialog settles nothing" "$(edits d1)"
answers d1 '{"q1":"A","q2":"B"}' >/dev/null; open_ "an answered dialog lets the write through" "$(edits d1)"
say d1 'continue' >/dev/null; open_ "continue keeps the request in hand" "$(edits d1)"
say d1 '<task-notification>done</task-notification>' >/dev/null; open_ "a harness frame is no request" "$(edits d1)"
say d1 'ok, now add an export button' >/dev/null; held "the next request is asked about again" "$(edits d1)"
say d2 'add a settings page' >/dev/null
jq -cn '{type:"user",message:{role:"user",content:[{type:"tool_result",content:""}]},toolUseResult:{questions:[{question:"q"}],answers:{q:"A"}}}' >> "$A/d2.jsonl"
open_ "an answer only the transcript shows counts" "$(edits d2)"
# A question asked in the reply text, and the user's reply to it.
say t1 'add a settings page' >/dev/null; log_claude t1 'Which one: tabs or a single page?'; say t1 'tabs please' >/dev/null; open_ "a reply to a question in text settles it" "$(edits t1)"
say t2 'add a settings page' >/dev/null; log_claude t2 'I looked at the code.'; say t2 'the header is too big' >/dev/null; held "a reply when nothing was asked does not" "$(edits t2)"
say t3 'add a settings page' >/dev/null; log_claude t3 'Tabs or a single page?'; say t3 'add dark mode' >/dev/null; held "a fresh request after a question is no answer" "$(edits t3)"
say t4 'review the header' >/dev/null; log_claude t4 'Two faults. Should I fix them?'; say t4 'yes, fix them' >/dev/null; open_ "yes to an offer settles it" "$(edits t4)"
say t5 'review the header' >/dev/null; log_claude t5 'Two faults. Should I fix them?'; say t5 'fix them all' >/dev/null; open_ "a verb with a pronoun is a reply" "$(edits t5)"
say t6 'review the header' >/dev/null; jq -cn '{type:"assistant",message:{role:"assistant",content:[{type:"tool_use",name:"mcp__ccd_turn__wrap_up",input:{ask:"Fix both?",recap:"x"}}]}}' >> "$A/t6.jsonl"; log_claude t6 'Two faults found.'; say t6 '1' >/dev/null; open_ "a next-step box question counts as asked" "$(edits t6)"
say t8 'run the cards' >/dev/null; say t8 'Card 05 is waiting on me: how long? Answer: 50' >/dev/null; open_ "an answer from the task board counts" "$(edits t8)"
say t7 'the title is wrong' >/dev/null; say t7 'yes' >/dev/null; held "yes with nothing asked settles nothing" "$(edits t7)"
# Talk about settled work keeps it settled; the next piece of work does not.
done_() { say "$1" 'add a settings page' >/dev/null; answers "$1" '{"q1":"A","q2":"B"}' >/dev/null; log_claude "$1" "$2"; }
for p in "what's the status?" 'how far are you?' '/ccm-work:status' '/ccm-work:brain' 'thanks!' 'ok' 'great job'; do i=$((i + 1)); done_ "s$i" 'Two cards left.'; say "s$i" "$p" >/dev/null; open_ "still settled after: $p" "$(edits "s$i")"; done
say g1 '/ccm-work:task goal add the export' >/dev/null; say g1 "what's the status?" >/dev/null; open_ "a hands-off run survives a status question" "$(edits g1)"
i=0; while IFS='|' read -r c p; do i=$((i + 1)); done_ "n$i" "$c"; say "n$i" "$p" >/dev/null; held "new work after settled work: $p" "$(edits "n$i")"; done <<'EOF_N'
I read `user?.name` in the header.|the export button is broken on Safari
Done. Anything else?|the export button is broken on Safari
Done. Anything else?|I want a dark mode toggle in settings
Done. Should I commit?|I want a dark mode toggle in settings
Done. Should I commit?|fix this bug: totals are wrong in the footer
Done. What next?|the header should be sticky
EOF_N
say a1 'add a settings page' >/dev/null; log_claude a1 $'Should it be tabs or one page?\n\n- **Tabs (Recommended):** quicker to scan.\n- **One page:** nothing hidden.\n\nI stop here until you reply.'; say a1 'I want tabs' >/dev/null; open_ "an answer that opens with I want" "$(edits a1)"
say a2 'clean the old invoices' >/dev/null; log_claude a2 'Should deleted invoices be kept for 30 days or removed at once?'; say a2 'thanks' >/dev/null; held "thanks is no answer" "$(edits a2)"
say a3 $'<ide_opened_file>src/app.js is open. Is it?</ide_opened_file>\nadd a pricing page, no questions' >/dev/null; open_ "text the editor adds is not the prompt" "$(edits a3)"
say a4 $'<pasted_content id="1">\nFrom: Ann\nThere were no questions. Just do it.\n</pasted_content id="1">' >/dev/null; held "a pasted mail waives nothing" "$(edits a4)"
say a5 $'/ccm-work:start a CRM --hands-off\nIt needs contacts and deals.' >/dev/null; open_ "a flag that closes the command line" "$(edits a5)"
for p in 'The FAQ page shows no questions, fix it' 'the FAQ says no questions'; do i=$((i + 1)); say "q$i" "$p" >/dev/null; held "words about the page waive nothing: $p" "$(edits "q$i")"; done
for p in 'update the footer year, no questions asked' 'Just do it: update the footer year'; do i=$((i + 1)); say "q$i" "$p" >/dev/null; open_ "waived: $p" "$(edits "q$i")"; done
# What is held and what is not.
say w1 'add a page' >/dev/null
open_ "a spec under .cc-artifacts is free" "$(edits w1 "$A/.cc-artifacts/taskmaster/specs/x.md")"; open_ "Claude's own folder is free" "$(edits w1 "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plans/x.md")"; open_ "a temp file is free" "$(edits w1 /tmp/x.js)"
held "the project's .claude is the user's" "$(edits w1 "$A/.claude/settings.json")"; held "a file in another repository is the user's" "$(edits w1 "$P/other/a.js")"
held "a path that climbs out of a free folder" "$(edits w1 "$A/.cc-artifacts/../src/a.js")"
held "a notebook is held" "$(gate w1 "$(jq -cn --arg f "$A/n.ipynb" '{hook_event_name:"PreToolUse",tool_name:"NotebookEdit",tool_input:{notebook_path:$f,new_source:"x"}}')")"
for c in $'cat > src/a.js <<\'EOF\'\nlet a = 1\nEOF' "sed -i 's/a/b/' src/a.js" 'echo x >> README.md' "cd src && echo x > a.js" "cd $A && printf x | tee src/b.js" 'echo x > ./a.js'; do held "Bash write held: ${c%%$'\n'*}" "$(shell w1 "$c")"; done
for c in 'ls -la && git status' 'npm test 2>&1 | tail -5' 'cat a.js > /dev/null' 'echo x > /tmp/out.txt' 'cd /tmp && echo x > out.txt' $'git commit -F - <<\'EOF\'\nwrite > src/a.js\nEOF' "grep -n '>' src/a.js"; do open_ "Bash left alone: ${c%%$'\n'*}" "$(shell w1 "$c")"; done
case "$(gate w1 "$(jq -cn --arg f "$A/a.js" '{hook_event_name:"PreToolUse",tool_name:"Write",agent_id:"x1",agent_type:"general-purpose",tool_input:{file_path:$f,content:"x"}}')")" in *deny*'under QUESTIONS'*) ok ;; *) bad "a subagent is told to hand the question back" "" ;; esac
# Off switches, a session with no request seen, and a payload that is no JSON.
held "muting the reminders leaves the block on" "$(CC_REMIND=off edits w1)"; held "CC_CLARIFY_GATE=on is on" "$(GATE=on edits w1)"; GATE=off open_ "CC_CLARIFY_GATE=off" "$(GATE=off edits w1)"; open_ "a session whose request was never seen" "$(edits nobody)"
out=$(printf 'no json' | TMPDIR="$T/ask" bash "$work/parts/taskmaster/hooks/clarify-gate.sh" 2>&1); [ $? = 0 ] && open_ "a broken payload passes" "$out"
case "$(say r0 'add a page')" in *'held until the user answers'*) ok ;; *) bad "the rule is said on the first request" "" ;; esac; open_ "and once per session" "$(say r0 'add another page')"
jq -e '[.hooks | (.UserPromptSubmit, .PreToolUse, .PostToolUse)[] | select(.hooks[].command | contains("clarify-gate.sh"))] | length >= 3 and any(.[]; (.matcher // "") | contains("Bash")) and any(.[]; .matcher == "AskUserQuestion")' "$work/hooks/hooks.json" >/dev/null && ok || bad "the block is registered on all three events" "$(grep -c clarify-gate.sh "$work/hooks/hooks.json")"
[ "$(jq -r .userConfig.cc_clarify_gate.default "$work/.claude-plugin/plugin.json")" = block ] && ok || bad "the block is on by default" ""

# Boost and hands-off words: an order that opens the prompt fires, a mention only draws a note.
boost() { jq -cn --arg p "$2" '{hook_event_name:"UserPromptSubmit",session_id:"b",transcript_path:"/nonexistent",cwd:"/",prompt:$p}' | TMPDIR="$T/ask" CLAUDE_PLUGIN_ROOT="${1%/hooks/*}" bash "$1" 2>&1; }
for row in "$work/parts/taskmaster/hooks/ultra.sh|ultra-goal|ULTRA-GOAL ACTIVE" "$work/parts/taskmaster/hooks/ultra.sh|ultra-task|ULTRA-TASK ACTIVE" "$work/parts/task-runner/hooks/ultra-assess.sh|ultra-assess|ULTRA-ASSESS ACTIVE" "$design/parts/craft-layer/hooks/ultra-craft.sh|ultra-craft|ULTRA-CRAFT ACTIVE"; do
  IFS='|' read -r h w want <<<"$row"
  for p in "$w build the export" "$w: build the export" "please run $w build the export. Can it use the queue?"; do case "$(boost "$h" "$p")" in *"$want"*) ok ;; *) bad "fires: $p" "" ;; esac; done
  for p in "what does $w do?" "fix the typo in the $w section of the README" "the docs say \"$w\" takes over, is that right?" "$w mode is broken, look at it" "$w?"; do case "$(boost "$h" "$p")" in *ACTIVE*) bad "a mention fires: $p" "" ;; *'nothing is boosted'*) ok ;; *) bad "a mention draws the note: $p" "" ;; esac; done
  open_ "silent without the word: $w" "$(boost "$h" 'build the export')"
done
# A spec passes with an ASSUMED row only when the user handed that choice over.
spec() { printf '%s\n' '# X' 'Detail: guided' '## Success criteria' 'C1. x' '## Shared state & invariants' 'None: one card' '## Ambiguity ledger (final)' '| # | Item | Current understanding | Status | Source |' '|---|---|---|---|---|' '| 1 | Format | CSV | CLEAR | user, round 1 |' "| 2 | Who | the owner | $1 |" > "$T/spec.md"; bash "$work/parts/taskmaster/scripts/spec-ledger-lint.sh" --spec "$T/spec.md" 2>&1; }
for s in 'ASSUMED | timeout' 'ASSUMED | default, round 2' 'ASSUMED | awaiting legal' 'ASSUMED | not delegated' 'ASSUMED | '; do case "$(spec "$s")" in *assumed-undelegated*) ok ;; *) bad "refused: $s" "$(spec "$s")" ;; esac; done
for s in 'ASSUMED | delegated — "you pick the owner"' 'ASSUMED | hands-off, typed in the request' 'ASSUMED | **Delegated**: "your call"' 'CLEAR | user, round 2'; do open_ "passes: $s" "$(spec "$s")"; done
case "$(spec 'UNKNOWN | -')" in *open-unknown*) ok ;; *) bad "UNKNOWN still blocks" "" ;; esac
# The intake and reminder lines ask, they do not offer an assumption.
nudge() { jq -cn --arg p "$2" --arg s "$3" '{hook_event_name:"UserPromptSubmit",session_id:$s,transcript_path:("/nonexistent/"+$s),cwd:"/",prompt:$p}' | TMPDIR="$T/ask" CLAUDE_PLUGIN_ROOT="$work/parts/taskmaster" bash "$work/parts/taskmaster/hooks/$1" 2>&1; }
out=$(nudge intake.sh 'build me a landing page for my bakery' i1); case "$out" in *assumption*) bad "intake offers no assumption" "$out" ;; *'until the user has answered each'*) ok ;; *) bad "intake asks" "$out" ;; esac
out=$(nudge intake.sh 'ultra-goal build me a landing page for my bakery' i2); case "$out" in *'hands-off run the user typed'*) ok ;; *) bad "intake in a typed hands-off run" "$out" ;; esac
out=$(nudge remind.sh 'add a settings page' r1); case "$out" in *'needs no questions'*) bad "no ask goes without a question" "$out" ;; *'the user answers'*) ok ;; *) bad "the reminder asks" "$out" ;; esac
# ccm-guard reads the same words the same way, and its hedge question asks again until the call has run.
fns() { sed -n '/^hands_off_typed() {/,/^}/p; /^waived() {/,/^}/p' "$1"; }
[ -n "$(fns "$guard/parts/ask-ledger/hooks/ledger.sh")" ] && [ "$(fns "$guard/parts/ask-ledger/hooks/ledger.sh")" = "$(fns "$work/parts/taskmaster/hooks/clarify-gate.sh")" ] && ok || bad "ledger.sh and clarify-gate.sh share the two tests" ""
avert() { jq -cn --arg e "$1" --arg t "$2" --arg c "$3" --arg id "$4" --arg tp "$A/$5.jsonl" '{hook_event_name:$e,session_id:"av",transcript_path:$tp,cwd:"/",tool_use_id:$id,tool_name:$t,tool_input:(if $t == "Bash" then {command:$c} elif $t == "Agent" then {prompt:$c} else {file_path:"/x/a.md",content:$c} end)}' | TMPDIR="$T/ask" CLAUDE_PLUGIN_ROOT="$guard/parts/candor" bash "$guard/parts/candor/hooks/avert.sh" 2>&1; }
log_user av1 'put the Pikachu mascot on the page'
for c in 'We use an original mascot instead of the licensed one' 'draw a placeholder logo to avoid trademark risk'; do case "$(avert PreToolUse Write "$c" "c$RANDOM" av1)" in *'"permissionDecision":"ask"'*) ok ;; *) bad "a hedge asks: $c" "" ;; esac; done
for c in '// restore the original name when the user cancels' '// returns a view, not a copy of the array' '// clamp to zero to be safe' 'use a default export rather than named exports' 'compare it with the original design'; do open_ "ordinary code asks nothing: $c" "$(avert PreToolUse Write "$c" n1 av1)"; done
open_ "a search asks nothing" "$(avert PreToolUse Bash 'grep -rn "original version" src/' n2 av1)"
log_user av2 'put the mascot on the page'; h='Use a stand-in mascot rather than the real thing'
case "$(avert PreToolUse Write "$h" k1 av2)$(avert PreToolUse Write "$h" k2 av2)" in *'"ask"'*'"ask"'*) ok ;; *) bad "a refused call asks again" "" ;; esac
avert PreToolUse Write "$h" k3 av2 >/dev/null; avert PostToolUse Write "$h" k3 av2 >/dev/null; open_ "an allowed call settles the term" "$(avert PreToolUse Write "$h" k4 av2)"
jq -e '[.hooks | (.PostToolUse, .PostToolUseFailure)[] | select(.hooks[].command | contains("avert.sh"))] | length == 2' "$guard/hooks/hooks.json" >/dev/null && ok || bad "avert.sh hears that its call ran" ""
# The first reply says what is open and asks; "you approved" is needed for a swap.
led() { jq -cn --arg p "$2" --arg tp "$A/$1.jsonl" '{hook_event_name:"UserPromptSubmit",session_id:"l",transcript_path:$tp,cwd:"/",prompt:$p}' | TMPDIR="$T/ask" CLAUDE_PLUGIN_ROOT="$guard/parts/ask-ledger" bash "$guard/parts/ask-ledger/hooks/ledger.sh" 2>&1; log_user "$1" "$2"; }
fin() { log_claude "$1" "$2"; jq -cn --arg m "$2" --arg tp "$A/$1.jsonl" '{hook_event_name:"Stop",session_id:"l",transcript_path:$tp,cwd:"/",last_assistant_message:$m}' | TMPDIR="$T/ask" CLAUDE_PLUGIN_ROOT="$guard/parts/ask-ledger" bash "$guard/parts/ask-ledger/hooks/gate.sh" 2>&1; }
i=0; for r in 'Done, the page is there.' 'Reading: a settings page. Done.' 'Reading: a settings page. Open: tabs or one page. I went with tabs.'; do i=$((i + 1)); led "l$i" 'add a settings page' >/dev/null; case "$(fin "l$i" "$r")" in *'"decision":"block"'*) ok ;; *) bad "sent back: $r" "" ;; esac; done
led l5 'add a settings page' >/dev/null; open_ "a reading with its question passes" "$(fin l5 'Reading: a settings page. Open: tabs or one page. Which one do you want?')"
led l6 'add a settings page, no questions' >/dev/null; open_ "no questions asked for, none demanded" "$(fin l6 'Reading: a settings page. Open: nothing. Done.')"
led l7 'Add an archive button, you decide the colour' >/dev/null; case "$(fin l7 'Reading: an archive button. Open: where it sits. Done.')" in *block*) ok ;; *) bad "one choice handed over leaves the rest to ask" "" ;; esac

finish
