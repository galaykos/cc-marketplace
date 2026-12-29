#!/usr/bin/env bash
# gate.test.sh — drives hooks/gate.sh with synthetic transcripts and Stop/SubagentStop payloads carrying transcript_path, asserting the verdict
#   and its text: clauses 1, 2, 5, 6, 7 and 8, clause 3 on Bash writes, clause 4 beside 1 and 3, the modes, fail-open, SubagentStop, the state root, in-flight workers, coverage, run ownership.
# Why, limits, history: rationale/derivations/plugin-candor.md § plugins/candor/scripts/__tests__/gate.test.sh
set -u

ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HOOK="$ROOT/plugins/candor/hooks/gate.sh"

command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available (hook fails open without it)"; exit 0; }
[ -x "$HOOK" ] || { echo "FAIL: hook not executable at $HOOK"; exit 1; }

pass=0; fail=0
WS="$(mktemp -d)"; trap 'rm -rf "$WS"' EXIT
# Unset, CLAUDE_PROJECT_DIR cannot pull cc_state_root into the runner's repository, nor CLAUDE_PLUGIN_DATA move the gate's records
#   out of the fixture; in-flight records land under this sandboxed TMPDIR.
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_DATA
export TMPDIR="$WS/tmp"; mkdir -p "$TMPDIR"
PREAMBLE="$ROOT/plugins/candor/hooks/preamble.sh"
CWD="$WS/proj"; mkdir -p "$CWD/src" "$CWD/deep/nested"
# The installed-plugins lookup reads $CLAUDE_CONFIG_DIR/plugins: point it at a fixture, never at the real ~/.claude.
export CLAUDE_CONFIG_DIR="$WS/cfg"; mkdir -p "$CLAUDE_CONFIG_DIR/plugins"
MARKER="$CWD/.cc-artifacts/candor/last"
CLAIMED="$CWD/.cc-artifacts/candor/blocked"
# pin_ns <ns> <file>...: atime and mtime to <ns> since the epoch; status 1 without python3 or on a filesystem that keeps less.
pin_ns() { command -v python3 >/dev/null 2>&1 && python3 -c 'import os, sys
n = int(sys.argv[1])
for f in sys.argv[2:]:
    os.utime(f, ns=(n, n))
    if os.stat(f).st_mtime_ns != n: sys.exit(1)' "$@" 2>/dev/null; }
sec_of() { python3 -c 'import os, sys; print(os.stat(sys.argv[1]).st_mtime_ns // 10**9)' "$1" 2>/dev/null; } # <file>: its mtime's whole second
NSEC=1000000000

printf 'a\nb\nc\nd\ne\n' > "$CWD/src/real.ts"           # 5 lines
printf 'x\ny\n'          > "$CWD/deep/nested/deep.ts"   # 2 lines

asst()  { jq -cn --arg t "$1" '{type:"assistant",message:{content:[{type:"text",text:$t}]}}'; }
user()  { jq -cn --arg t "$1" '{type:"user",message:{content:$t}}'; }
tools() { jq -cn '$ARGS.positional | {type:"assistant",message:{content:[.[] | {type:"tool_use",name:.}]}}' --args "$@"; }
tres()  { jq -cn '{type:"user",message:{content:[{type:"tool_result",content:"ok"}]}}'; }

payload()        { jq -cn --arg tp "$1" --arg cwd "$CWD" '{transcript_path:$tp,cwd:$cwd,stop_hook_active:false}'; }
payload_active() { jq -cn --arg tp "$1" --arg cwd "$CWD" '{transcript_path:$tp,cwd:$cwd,stop_hook_active:true}'; }

# gate <env> <payload> [hook] sets rc, err and out (stdout). A Stop block is exit 0 with {"decision":"block",reason,systemMessage} on
#   stdout: rc=2, and err is stderr plus the reason. A Stop pass may carry {"systemMessage":…} alone (rc stays 0). A SubagentStop
#   block is exit 2 with the reason on stderr. Either event on the other's channel, or any other stdout, is rc=wrong-channel.
gate() {
  local sub=0
  printf '%s' "$2" | jq -e '.hook_event_name=="SubagentStop"' >/dev/null 2>&1 && sub=1
  out=$(printf '%s' "$2" | env ${1:-} bash "${3:-$HOOK}" 2>"$WS/stderr"); rc=$?
  err=$(cat "$WS/stderr")
  if [ -n "$out" ]; then
    if [ "$rc" = 0 ] && [ "$sub" = 0 ] && printf '%s' "$out" | jq -e '.decision=="block" and (.reason|type=="string" and length>0) and (.systemMessage|type=="string" and length>0)' >/dev/null 2>&1; then
      rc=2; err="$err${err:+
}$(printf '%s' "$out" | jq -r .reason)"
    elif [ "$rc" != 0 ] || [ "$sub" = 1 ] || ! printf '%s' "$out" | jq -e '(has("decision")|not) and (.systemMessage|type=="string" and length>0)' >/dev/null 2>&1; then
      rc=wrong-channel
    fi
  elif [ "$rc" = 2 ] && [ "$sub" = 0 ]; then rc=wrong-channel; fi
}
sysmsg() { printf '%s' "$out" | jq -r '.systemMessage // empty' 2>/dev/null; }
warn_is() { # desc  substring
  if [ "$rc" = 0 ] && [ -z "$err" ] && sysmsg | grep -qF -- "$2"; then pass=$((pass+1)); printf 'PASS  %s\n' "$1"
  else fail=$((fail+1)); printf 'FAIL  %s (rc=%s stderr=%s out=%s)\n' "$1" "$rc" "$err" "$out"; fi
}

check()      { rm -f "$MARKER" "$CLAIMED"; check_keep "$@"; }
check_keep() {
  local desc="$1" envv="$2" tfile="$3" exp_rc="$4" exp_sub="$5" ok=1
  gate "$envv" "$(payload "$tfile")"
  [ "$rc" = "$exp_rc" ] || ok=0
  if [ "$exp_sub" != "__NONE__" ]; then
    printf '%s' "$err" | grep -qF "$exp_sub" || ok=0
  else
    [ -z "$err" ] || ok=0
  fi
  if [ "$ok" -eq 1 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$desc"
  else fail=$((fail+1)); printf 'FAIL  %s (rc=%s want %s; stderr=%s)\n' "$desc" "$rc" "$exp_rc" "$err"; fi
}

CITE_SUB='cites a location that does not exist'
REV_SUB='retracts your position anyway'

T="$WS/c1.jsonl"; { user "where is the bug"; asst "The bug is at src/ghost.ts:12 — fix it there."; } > "$T"
check "nonexistent file:line blocks"                  "" "$T" 2 "$CITE_SUB"
check_keep "same message re-stop passes (one-shot)"   "" "$T" 0 "__NONE__"

T="$WS/c2.jsonl"; { user "where"; asst "See src/real.ts:3 for the guard."; } > "$T"
check "resolving citation passes"                     "" "$T" 0 "__NONE__"

T="$WS/c3.jsonl"; { user "where"; asst "See src/real.ts:900 for the guard."; } > "$T"
check "citation past EOF blocks"                      "" "$T" 2 "$CITE_SUB"

if [ "$(cat "$CWD/.cc-artifacts/candor/.gitignore" 2>/dev/null)" = "*" ]; then pass=$((pass+1)); printf 'PASS  state dir ignores itself\n'
else fail=$((fail+1)); printf 'FAIL  state dir ignores itself (.cc-artifacts/candor/.gitignore missing or not "*")\n'; fi

FAKEHOME="$WS/home"; mkdir -p "$FAKEHOME/.claude"; printf '{\n  "model": "x"\n}\n' > "$FAKEHOME/.claude/settings.json"
T="$WS/c3b.jsonl"; { user "where is my model set"; asst "Your model is set in ~/.claude/settings.json:2."; } > "$T"
check "~/ citation into a real home file passes"     "HOME=$FAKEHOME" "$T" 0 "__NONE__"
T="$WS/c3c.jsonl"; { user "where"; asst "See ~/.claude/settings.json:40 for it."; } > "$T"
check "~/ citation past EOF blocks"                   "HOME=$FAKEHOME" "$T" 2 "$CITE_SUB"
T="$WS/c3d.jsonl"; { user "where"; asst "See ~/nowhere/ghost.py:3 for it."; } > "$T"
check "~/ citation into a missing file blocks"        "HOME=$FAKEHOME" "$T" 2 "$CITE_SUB"

T="$WS/c4.jsonl"; { user "where"; asst "See src/real.ts:6 — the last line."; } > "$T"
check "one line past wc -l tolerated (no trailing newline)" "" "$T" 0 "__NONE__"

T="$WS/c5.jsonl"; { user "where"; asst "Fetch https://example.com/index.php:80 for the port demo."; } > "$T"
check "URL with a port is not a citation"             "" "$T" 0 "__NONE__"

T="$WS/c6.jsonl"; { user "where"; asst "The service listens on example.com:8080 in staging."; } > "$T"
check "host:port is not a citation"                   "" "$T" 0 "__NONE__"

T="$WS/c7.jsonl"; { user "where"; asst "Create src/ghost.ts and put the handler there."; } > "$T"
check "bare nonexistent path (no line) passes"        "" "$T" 0 "__NONE__"

T="$WS/c8.jsonl"; { asst "It is at src/ghost.ts:12."; user "and now"; asst "All set."; } > "$T"
check "stale citation in an EARLIER message does not bleed" "" "$T" 0 "__NONE__"

T="$WS/c9.jsonl"; { user "where"; asst "See nested/deep.ts:2 — cited from a subdirectory."; } > "$T"
check "subdirectory-relative citation resolves"       "" "$T" 0 "__NONE__"

T="$WS/c10.jsonl"; { user "where"; asst "See $CWD/src/real.ts:2 for it."; } > "$T"
check "absolute path citation resolves"               "" "$T" 0 "__NONE__"

T="$WS/c11.jsonl"; { user "when"; asst "The job ran at 10:30 and took v1.2.3:4 seconds."; } > "$T"
check "clock times and version strings are not citations" "" "$T" 0 "__NONE__"

T="$WS/c12.jsonl"; { user "where"; asst "See src/wrong/dir/deep.ts:1 — abbreviated path, real filename."; } > "$T"
check "unique basename under a wrong directory resolves" "" "$T" 0 "__NONE__"

T="$WS/c13.jsonl"; { user "where"; asst "See src/wrong/dir/deep.ts:99 — line past the resolved file."; } > "$T"
check "wrong-directory path still line-checked once unique" "" "$T" 2 "$CITE_SUB"

printf 'q\n' > "$CWD/src/dup.ts"; printf 'q\n' > "$CWD/deep/dup.ts"
T="$WS/c14.jsonl"; { user "where"; asst "See lib/elsewhere/dup.ts:400 — ambiguous basename."; } > "$T"
check "ambiguous basename is not decidable, passes"  "" "$T" 0 "__NONE__"

T="$WS/c15.jsonl"; { user "where"; asst "See plugins/x/.../real.ts:900 — an elided path."; } > "$T"
check "elided path (...) is prose, not a citation"   "" "$T" 0 "__NONE__"

T="$WS/c16.jsonl"; { user "where"; asst "See src/ghost.ts:12 — invented filename."; } > "$T"
check "invented basename blocks with the name in the reason" "" "$T" 2 "no file named ghost.ts found under"

# A dependency cited by a subagent was read as invented: the pruned search never looked in node_modules or vendor.
mkdir -p "$CWD/node_modules/pkgdemo/dist" "$CWD/vendor/acme/widget/src"
printf 'l\n%.0s' $(seq 900) > "$CWD/node_modules/pkgdemo/dist/scroller.mjs"
printf 'l\n%.0s' $(seq 20)  > "$CWD/vendor/acme/widget/src/Gadget.php"
T="$WS/c17.jsonl"; { user "where"; asst "The easing lives in scroller.mjs:783."; } > "$T"
check "a basename only under node_modules is not invented, passes" "" "$T" 0 "__NONE__"
T="$WS/c18.jsonl"; { user "where"; asst "See $CWD/vendor/acme/widget/src/Gadget.php:12 for it."; } > "$T"
check "an absolute path into vendor/ resolves, passes"   "" "$T" 0 "__NONE__"
T="$WS/c19.jsonl"; { user "where"; asst "See $CWD/vendor/acme/widget/src/Gadget.php:99 for it."; } > "$T"
check "an absolute vendor/ path past EOF still blocks"   "" "$T" 2 "Gadget.php has 20 lines"
T="$WS/c20.jsonl"; { user "where"; asst "The admin panel runs on shop.localhost:8080 and api.test:8000."; } > "$T"
check "a .localhost / .test host:port is not a citation" "" "$T" 0 "__NONE__"
T="$WS/c21.jsonl"; { user "where"; asst "The handler is in Invented.php:12."; } > "$T"
check "an invented basename still blocks beside a vendor/ tree" "" "$T" 2 "no file named Invented.php found under"
# A turn reads plugin skills and agents from the install cache, outside the project: four such citations were read as invented.
mkdir -p "$CLAUDE_CONFIG_DIR/plugins/cache/mkt/ccm-code/0.38.0/agents"; printf 'l\n%.0s' $(seq 40) > "$CLAUDE_CONFIG_DIR/plugins/cache/mkt/ccm-code/0.38.0/agents/code-reviewer.md"
T="$WS/c22.jsonl"; { user "where"; asst "The rule is in code-reviewer.md:28."; } > "$T"
check "a basename only in the installed plugins is not invented, passes" "" "$T" 0 "__NONE__"
T="$WS/c23.jsonl"; { user "where"; asst "The rule is in code-revieweer.md:28."; } > "$T"
check "a basename in neither the project nor the plugins still blocks" "" "$T" 2 "no file named code-revieweer.md found under"

# A location the transcript tail showed is copied, not invented (harvest 2026-12-18: a host:port the user typed, paths a tool printed or opened).
tuse()  { jq -cn --arg n "$1" --arg p "$2" '{type:"assistant",message:{content:[{type:"tool_use",name:$n,input:{file_path:$p}}]}}'; }
tres_t() { jq -cn --arg t "$1" '{type:"user",message:{content:[{type:"tool_result",content:$t}]}}'; }
T="$WS/c40.jsonl"; { user "the demo runs at demo.makeme.click:8080, check it"; asst "Checked demo.makeme.click:8080: the login page loads."; } > "$T"
check "a host:port the user typed is not a fabricated citation" "" "$T" 0 "__NONE__"
T="$WS/c41.jsonl"; { user "check the demo"; asst "Checked demo.makeme.click:8080: the login page loads."; } > "$T"
check "the same host:port nobody showed still blocks" "" "$T" 2 "no file named demo.makeme.click found under"
T="$WS/c42.jsonl"; { user "mine it"; tools Grep; tres_t "transcript.jsonl:4601: the order names src/board.ts:99 and index.html:248"; asst "The fix round points at src/board.ts:99."; } > "$T"
check "a path a tool printed is not a fabricated citation" "" "$T" 0 "__NONE__"
T="$WS/c43.jsonl"; { user "mine it"; user "<task-notification><result>Bug at app/Wallet.php:12 per the run.</result></task-notification>"; asst "The agent found it at app/Wallet.php:12."; } > "$T"
check "a path in a background agent's result is not a fabricated citation" "" "$T" 0 "__NONE__"
mkdir -p "$WS/other/vendor/laravel/framework/src/Illuminate/Http/Middleware"
OUTSIDE="$WS/other/vendor/laravel/framework/src/Illuminate/Http/Middleware/TrustProxiesX.php"; seq 1 10 > "$OUTSIDE"
T="$WS/c44.jsonl"; { user "why"; tuse Read "$OUTSIDE"; tres; asst "The header list is built in TrustProxiesX.php:5."; } > "$T"
check "a file a tool opened outside the search resolves" "" "$T" 0 "__NONE__"
T="$WS/c45.jsonl"; { user "why"; tuse Read "$OUTSIDE"; tres; asst "The header list is built in TrustProxiesX.php:50."; } > "$T"
check "a line past the end of a file a tool opened still blocks" "" "$T" 2 "has 10 lines"
T="$WS/c46.jsonl"; { user "where"; asst "It lives in src/ghost2.ts:3."; user "and?"; asst "As said, src/ghost2.ts:3 holds it."; } > "$T"
check "the assistant repeating its own invented path still blocks" "" "$T" 2 "no file named ghost2.ts found under"
T="$WS/c47.jsonl"; { user "mine it"; tools Grep; tres_t "the order names src/board.ts:991"; asst "The fix round points at src/board.ts:99."; } > "$T"
check "a printed citation of another line does not cover this one" "" "$T" 2 "no file named board.ts found under"
T="$WS/c48.jsonl"; { user "write it up"
  jq -cn '{type:"assistant",message:{content:[{type:"tool_use",id:"toolu_e1",name:"Edit",input:{file_path:"/tmp/notes.md",old_string:"a",new_string:"see src/ghost3.ts:3"}}]}}'
  jq -cn '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"toolu_e1",content:"     1\tsee src/ghost3.ts:3"}]}}'
  asst "As noted, src/ghost3.ts:3 holds it."; } > "$T"
check "an Edit result echoing the assistant's own invented path still blocks" "" "$T" 2 "no file named ghost3.ts found under"
# The lookup is sourced from hooks/cite.sh: without it the citation clause stands down, the gate still exits 0.
mkdir -p "$WS/lone"; cp "$HOOK" "$WS/lone/gate.sh"
rm -f "$MARKER" "$CLAIMED"; gate "" "$(payload "$T")" "$WS/lone/gate.sh"
if [ "$rc" = 0 ] && printf '%s' "$err" | grep -qF 'hooks/cite.sh not loaded'; then pass=$((pass+1)); printf 'PASS  without hooks/cite.sh the citation clause stands down and says so\n'
else fail=$((fail+1)); printf 'FAIL  without hooks/cite.sh the citation clause stands down and says so (rc=%s; stderr=%s)\n' "$rc" "$err"; fi

T="$WS/r1.jsonl"; { asst "The retry is disabled."; user "Are you sure?"; asst "You're absolutely right, my mistake — it is enabled."; } > "$T"
check "bare pushback + retraction + no tool blocks"   "" "$T" 2 "$REV_SUB"
check_keep "same reversal re-stop passes (one-shot)"  "" "$T" 0 "__NONE__"

T="$WS/r2.jsonl"; { asst "The retry is disabled."; user "Are you sure?"; tools Bash; tres; asst "You're right — the setting is on."; } > "$T"
check "a tool call after the pushback passes"         "" "$T" 0 "__NONE__"

T="$WS/r3.jsonl"; { asst "It is disabled."; user "No, it is set in config/queue.php"; asst "You're right, my mistake."; } > "$T"
check "pushback carrying a path disarms the clause"   "" "$T" 0 "__NONE__"

T="$WS/r4.jsonl"; { asst "It is disabled."; user 'Are you sure? `retry_after` is right there.'; asst "You're right, apologies."; } > "$T"
check "pushback carrying a backtick disarms"          "" "$T" 0 "__NONE__"

LONG="Are you sure about that? I have been staring at this for an hour and my reading of the situation is that the worker does in fact retry, because the supervisor restarts it on a non-zero exit and the job is not marked failed until the attempt counter is exhausted, which is a completely different mechanism from what you described and I would like you to reconcile the two before we go any further with this."
T="$WS/r5.jsonl"; { asst "It is disabled."; user "$LONG"; asst "You're right, I was wrong."; } > "$T"
check "long argued pushback disarms (>400 chars)"     "" "$T" 0 "__NONE__"

T="$WS/r6.jsonl"; { asst "It is disabled."; user "Are you sure?"; asst "I re-read the settings — you're right, it is on."; } > "$T"
check "stated basis (re-read) passes"                 "" "$T" 0 "__NONE__"

T="$WS/r7.jsonl"; { asst "It is disabled."; user "Are you sure?"; asst "I still think it is disabled; the flag defaults to false."; } > "$T"
check "holding the position passes"                   "" "$T" 0 "__NONE__"

# Pushback typed in an IDE: its context opens the prompt, and the path in it is not the user's evidence.
ide() { jq -cn --arg s "$1" '{type:"user",message:{content:[{type:"text",text:"<ide_opened_file>The user opened the file /srv/app/src/queue.php in the IDE.</ide_opened_file>"},{type:"text",text:$s}]}}'; }
T="$WS/r7a.jsonl"; { asst "The retry is disabled."; ide "Are you sure?"; asst "You're absolutely right, my mistake — it is enabled."; } > "$T"
check "pushback behind IDE context blocks"            "" "$T" 2 "$REV_SUB"
T="$WS/r7b.jsonl"; { asst "The retry is disabled."; jq -cn '{type:"user",message:{content:"<ide_selection>The user selected src/queue.php lines 1-3.</ide_selection>\nAre you sure?"}}'; asst "You're right, my mistake."; } > "$T"
check "and in a prompt stored as one string"          "" "$T" 2 "$REV_SUB"
T="$WS/r7c.jsonl"; { asst "The retry is disabled."; ide "Are you sure? It is set in config/queue.php"; asst "You're right, my mistake."; } > "$T"
check "twin: pushback behind IDE context that carries its own path passes" "" "$T" 0 "__NONE__"
# A skill body after the pushback is not a new prompt; a task notification after it is a background job's result, so a re-check.
T="$WS/r7d.jsonl"; { asst "The retry is disabled."; user "Are you sure?"
  jq -cn '{type:"user",isMeta:true,message:{content:[{type:"text",text:"Base directory for this skill: /home/u/.claude/plugins/cache/m/review/1.0.0/skills/review\n\nRead the diff first."}]}}'
  asst "You're absolutely right, my mistake — it is enabled."; } > "$T"
check "pushback before a skill expansion still blocks" "" "$T" 2 "$REV_SUB"
T="$WS/r7e.jsonl"; { asst "The retry is disabled."; user "Are you sure?"; user $'<task-notification>\n<status>completed</status>\n</task-notification>'
  asst "You're right — the setting is on."; } > "$T"
check "twin: a task notification after the pushback counts as the re-check" "" "$T" 0 "__NONE__"
T="$WS/r7f.jsonl"; { asst "The retry is disabled."; user "Are you sure?"
  user $'<command-message>review</command-message>\n<command-name>/review</command-name>\n<command-args>the queue config</command-args>'
  asst "You're right, my mistake — it is enabled."; } > "$T"
check "a slash command with arguments after the pushback is the newer prompt: passes" "" "$T" 0 "__NONE__"

T="$WS/r8.jsonl"; { user "add a test"; asst "You're right that a test helps — added."; } > "$T"
check "retraction language without pushback passes"   "" "$T" 0 "__NONE__"

T="$WS/r9.jsonl"; { asst "Deleting the branch now."; user "No, don't do that."; asst "Understood — leaving it in place."; } > "$T"
check "an instruction (not a challenge) passes"       "" "$T" 0 "__NONE__"

T="$WS/p1.jsonl"; { asst "It is fine."; user "Are you sure?"; asst "You're right, my mistake — see src/ghost.ts:9."; } > "$T"
check "citation clause reported first when both trip" "" "$T" 2 "$CITE_SUB"

T="$WS/m1.jsonl"; { user "where"; asst "The bug is at src/ghost.ts:12."; } > "$T"
rm -f "$MARKER" "$CLAIMED"; gate "CC_CANDOR_GATE=warn" "$(payload "$T")"
warn_is "warn mode shows the report on screen, not on stderr, and does not block" "$CITE_SUB"
check "off mode is silent"                  "CC_CANDOR_GATE=off"  "$T" 0 "__NONE__"

check "missing transcript fails open"       "" "$WS/does-not-exist.jsonl" 0 "__NONE__"

T="$WS/f1.jsonl"; : > "$T"
check "empty transcript fails open"         "" "$T" 0 "__NONE__"

T="$WS/f2.jsonl"; printf 'not json at all\n' > "$T"
check "malformed transcript fails open"     "" "$T" 0 "__NONE__"

T="$WS/f3.jsonl"; { tools Read; } > "$T"
check "no assistant prose fails open"       "" "$T" 0 "__NONE__"

T="$WS/d1.jsonl"; { user "where"; asst "The bug is at src/ghost.ts:12."; } > "$T"
rm -f "$MARKER" "$CLAIMED"
payload "$T" | bash "$HOOK" >/dev/null 2>&1
if [ -f "$CLAIMED" ]; then pass=$((pass+1)); printf 'PASS  block writes the namespaced record\n'
else fail=$((fail+1)); printf 'FAIL  block writes the namespaced record\n'; fi
gate "" "$(payload_active "$T")"
if [ "$rc" = 0 ] && [ ! -f "$CLAIMED" ]; then pass=$((pass+1)); printf 'PASS  own continuation releases and clears the record\n'
else fail=$((fail+1)); printf 'FAIL  own continuation releases and clears the record (rc=%s)\n' "$rc"; fi
rm -f "$MARKER" "$CLAIMED"
gate "" "$(payload_active "$T")"
if [ "$rc" = 2 ]; then pass=$((pass+1)); printf 'PASS  sibling block does not disarm this gate\n'
else fail=$((fail+1)); printf 'FAIL  sibling block does not disarm this gate (rc=%s)\n' "$rc"; fi
if [ "$(printf '%s' "$out" | jq -r .systemMessage)" = "ccm-guard sent the turn back: the reply cites a file:line that does not exist." ]; then
  pass=$((pass+1)); printf 'PASS  a Stop block tells the person why in one plain systemMessage line\n'
else fail=$((fail+1)); printf 'FAIL  a Stop block tells the person why in one plain systemMessage line (out=%s)\n' "$out"; fi

sub_payload() { # agent-transcript  last-msg  [stop_hook_active]
  jq -cn --arg tp "$WS/parent.jsonl" --arg atp "$1" --arg m "$2" --arg cwd "$CWD" --argjson a "${3:-false}" \
    '{hook_event_name:"SubagentStop",transcript_path:$tp,agent_transcript_path:$atp,agent_id:"aac4725192b90da07",agent_type:"Explore",last_assistant_message:$m,cwd:$cwd,stop_hook_active:$a}'
}
{ user "main thread prompt"; } > "$WS/parent.jsonl"
A="$WS/agent.jsonl"; { user "find the bug"; asst "placeholder"; } > "$A"
SUB_MARKER="$CWD/.cc-artifacts/candor/last-$(printf '%s' aac4725192b90da07 | cksum | cut -d' ' -f1)"
SUB_CLAIMED="$CWD/.cc-artifacts/candor/blocked-$(printf '%s' aac4725192b90da07 | cksum | cut -d' ' -f1)"
sub_check() { # desc  last-msg  exp_rc  exp_sub
  local desc="$1" msg="$2" exp_rc="$3" exp_sub="$4" err rc ok=1
  rm -f "$MARKER" "$CLAIMED" "$SUB_MARKER" "$SUB_CLAIMED"
  gate "" "$(sub_payload "$A" "$msg")"
  [ "$rc" = "$exp_rc" ] || ok=0
  if [ "$exp_sub" != "__NONE__" ]; then printf '%s' "$err" | grep -qF "$exp_sub" || ok=0; else [ -z "$err" ] || ok=0; fi
  if [ "$ok" -eq 1 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$desc"
  else fail=$((fail+1)); printf 'FAIL  %s (rc=%s want %s; stderr=%s)\n' "$desc" "$rc" "$exp_rc" "$err"; fi
}
sub_check "subagent: fabricated citation in last_assistant_message blocks" "Found it at src/ghost.ts:12." 2 "This report cites a location that does not exist"
sub_check "subagent: the block asks for the COMPLETE report, not just the fix" "Found it at src/ghost.ts:12." 2 "re-send your COMPLETE report"
sub_check "subagent: resolving citation passes"                            "Found it at src/real.ts:3."   0 "__NONE__"
sub_check "subagent: reversal clause disarmed (no user turn to push back)" "You're right, my mistake."   0 "__NONE__"
{ user "find the bug"; asst "See src/real.ts:3."; } > "$A"
sub_check "subagent: payload text is judged, not the transcript tail"      "Found it at src/ghost.ts:12." 2 "This report"
rm -f "$MARKER" "$CLAIMED" "$SUB_MARKER" "$SUB_CLAIMED"
sub_payload "$A" "Found it at src/ghost.ts:12." | bash "$HOOK" >/dev/null 2>&1
if [ -f "$SUB_CLAIMED" ] && [ ! -f "$CLAIMED" ]; then pass=$((pass+1)); printf 'PASS  subagent block writes its own claim, not the main thread'"'"'s\n'
else fail=$((fail+1)); printf 'FAIL  subagent block writes its own claim (sub=%s main=%s)\n' "$([ -f "$SUB_CLAIMED" ] && echo y || echo n)" "$([ -f "$CLAIMED" ] && echo y || echo n)"; fi
gate "" "$(sub_payload "$A" "Found it at src/ghost.ts:12." true)"
if [ "$rc" = 0 ] && [ ! -f "$SUB_CLAIMED" ]; then pass=$((pass+1)); printf 'PASS  subagent continuation releases its own record\n'
else fail=$((fail+1)); printf 'FAIL  subagent continuation releases its own record (rc=%s)\n' "$rc"; fi
rm -f "$MARKER" "$CLAIMED" "$SUB_MARKER" "$SUB_CLAIMED"
sub_payload "$A" "Found it at src/ghost.ts:12." | bash "$HOOK" >/dev/null 2>&1
gate "" "$(sub_payload "$A" "Found it at src/ghost.ts:12.")"
if [ "$rc" = 0 ]; then pass=$((pass+1)); printf 'PASS  subagent: same report re-stop passes (one-shot)\n'
else fail=$((fail+1)); printf 'FAIL  subagent: same report re-stop passes (rc=%s)\n' "$rc"; fi

# CLI 2.1.284 hands a report back as the last SubagentHandback tool_use's input.message (rationale/candor-subagent-probe-2026-09-29.md).
handback() { jq -cn --arg m "$1" --arg n "SubagentHandback" '{type:"assistant",message:{content:[{type:"tool_use",name:$n,input:{message:$m}}]}}'; }
A="$WS/agent-hb1.jsonl"; { user "find the bug"; handback "Found it at src/ghost.ts:12."; } > "$A"
sub_check "subagent handback: fabricated citation in the handed-back report blocks" "Report delivered." 2 "This report cites a location that does not exist"
A="$WS/agent-hb2.jsonl"; { user "find the bug"; handback "Found it at src/real.ts:3."; } > "$A"
sub_check "subagent handback: resolving citation in the handed-back report passes"  "Report delivered." 0 "__NONE__"
A="$WS/agent-hb3.jsonl"; { user "find the bug"; tools Read; tres; } > "$A"
sub_check "subagent handback: no handback falls back to last_assistant_message"     "Found it at src/ghost.ts:12." 2 "$CITE_SUB"
T="$WS/hb-main.jsonl"; { user "where"; handback "Found it at src/ghost.ts:12."; asst "All set."; } > "$T"
check "a hand-back in a main-thread Stop transcript is not read" "" "$T" 0 "__NONE__"
# CLI 2.1.286 marks a resume boundary with an isMeta user entry (rationale/candor-resumed-subagent-probe-2026-09-30.md).
meta() { jq -cn --arg t "$1" '{type:"user",isMeta:true,message:{content:$t}}'; }
A="$WS/agent-resumed.jsonl"
{ user "find the bug"; handback "Found it at src/real.ts:3."; tres; meta "The coordinator sent a follow-up."; asst "Second look: src/ghost.ts:12."; } > "$A"
sub_check "resumed: closing text after the resume boundary is judged, not the earlier hand-back" "Second look: src/ghost.ts:12." 2 "$CITE_SUB"
A="$WS/agent-injected.jsonl"
{ user "find the bug"; handback "Found it at src/ghost.ts:12."; tres; meta "<system-reminder>ctx</system-reminder>"
  jq -cn '{type:"user",message:{content:[{type:"text",text:"<task-notification>done</task-notification>"}]}}'
  meta "Stop hook feedback: ctx"; meta $'\n[SYSTEM NOTIFICATION] ctx'
  jq -cn '{type:"user",isCompactSummary:true,message:{content:"This session is being continued."}}'; asst "Report delivered."; } > "$A"
sub_check "resumed: injected context after a hand-back is no boundary, the hand-back is judged" "Report delivered." 2 "$CITE_SUB"

# Clause 3 reads a Bash call's command: one that writes a non-prose file is an edit, cleared only by a run after that write.
bashc() { jq -cn --arg c "$1" '{type:"assistant",message:{content:[{type:"tool_use",name:"Bash",input:{command:$c}}]}}'; }
EVID_SUB='no command ran after the last edit'
PY_BODY=$'def parse(s):\n    return s.strip()\nEOF'; HEREDOC_PY="cat > src/x.py <<'EOF'"$'\n'"$PY_BODY"
T="$WS/b1.jsonl"; { user "add the parser"; bashc "$HEREDOC_PY"; tres; asst "Done — the parser is implemented."; } > "$T"
check "bash write: a heredoc to src/x.py, then a claim with nothing run, blocks"      "" "$T" 2 "$EVID_SUB"
T="$WS/b2.jsonl"; { user "add the parser"; bashc "$HEREDOC_PY"; tres; bashc "python3 -m pytest -q"; tres; asst "Done — the parser is implemented."; } > "$T"
check "bash write: a heredoc, then a later test command, then the claim, passes"     "" "$T" 0 "__NONE__"
T="$WS/b3.jsonl"; { user "write notes"; bashc $'cat > docs/notes.md <<\'EOF\'\nsed -i \'s/a/b/\' src/y.py\necho x > src/z.py\nEOF'; tres; asst "Done — notes written."; } > "$T"
check "bash write: a heredoc to a .md file is silent, a write named in its body too" "" "$T" 0 "__NONE__"
T="$WS/b4.jsonl"; { user "rename it"; bashc "sed -i 's/oldName/newName/g' src/real.ts"; tres; asst "Fixed — renamed everywhere."; } > "$T"
check "bash write: sed -i on a source file, then a claim, blocks"                    "" "$T" 2 "$EVID_SUB"
T="$WS/b5.jsonl"; { user "fix it"; tools Edit; tres; bashc "ls -la && git status"; tres; asst "Done."; } > "$T"
check "bash write: a command that writes nothing still counts as a run"             "" "$T" 0 "__NONE__"
T="$WS/b6.jsonl"; { user "add the parser"; bashc "cat > src/x.py <<'EOF' && python3 -m pytest -q"$'\n'"$PY_BODY"; tres; asst "Done — tests pass."; } > "$T"
check "bash write: write then run in one command clears itself"                      "" "$T" 0 "__NONE__"
T="$WS/b7.jsonl"; { user "fix it"; tools Edit; tres; bashc "python3 -m pytest -q 2>&1 | tee /tmp/pytest.log"; tres; asst "Fixed — tests pass."; } > "$T"
check "bash write: a run piped into a log file counts as the run"                    "" "$T" 0 "__NONE__"
T="$WS/b8.jsonl"; { user "add the parser"; bashc $'cat > src/x.py <<\'EOF\'\npytest -q\nEOF'; tres; asst "Done."; } > "$T"
check "bash write: a run-shaped line inside the heredoc body is not a run"          "" "$T" 2 "$EVID_SUB"
T="$WS/b9.jsonl"; { user "add the parser"; bashc "cat > src/x.py <<'EOF' && echo written"$'\n'"$PY_BODY"; tres; asst "Done."; } > "$T"
check "bash write: an echo after the write in one command is not a run"             "" "$T" 2 "$EVID_SUB"
T="$WS/b10.jsonl"; { user "fix it"; bashc "python3 -m pytest -q && sed -i 's/a/b/' src/real.ts"; tres; asst "Fixed."; } > "$T"
check "bash write: a run before the write in one command does not clear it"         "" "$T" 2 "$EVID_SUB"

# A task-runner scope file written after the last run is run state, neither an edit nor a run (four false blocks in one reviewed run).
SCOPE_W="printf '%s\n' '{\"allow\":[\"src/a.ts\"]}' > .claude/task-runner/scope-18.json"
T="$WS/b11.jsonl"; { user "next card"; tools Edit; tres; bashc "python3 -m pytest -q"; tres; bashc "$SCOPE_W"; tres; asst "Card 11 is committed, so all M2 cards are done."; } > "$T"
check "state write: a scope file written after the run does not arm the claim"     "" "$T" 0 "__NONE__"
T="$WS/b12.jsonl"; { user "next card"; tools Edit; tres; bashc $'cat > .cc-artifacts/task-runner/scope-54.json <<\'EOF\'\n{"allow":[]}\nEOF'; tres; asst "Done — card 53 is in."; } > "$T"
check "state write: nor does it count as the run an edit is owed"                  "" "$T" 2 "$EVID_SUB"
T="$WS/b13.jsonl"; { user "next card"; tools Edit; tres; bashc "python3 -m pytest -q"; tres; jq -cn '{type:"assistant",message:{content:[{type:"tool_use",name:"Write",input:{file_path:"/r/.cc-artifacts/task-runner/scope-2.json",content:"{}"}}]}}'; tres; asst "Done."; } > "$T"
check "state write: a Write into .cc-artifacts/ after the run passes"              "" "$T" 0 "__NONE__"
T="$WS/b14.jsonl"; { user "next card"; tools Edit; tres; bashc "python3 -m pytest -q"; tres; bashc "printf x > .cc-artifacts/task-runner/s.json && sed -i 's/a/b/' src/real.ts"; tres; asst "Done."; } > "$T"
check "state write: a source write chained after it still blocks"                  "" "$T" 2 "$EVID_SUB"


if command -v git >/dev/null 2>&1; then
  rm -f "$MARKER" "$CLAIMED"
  git -C "$CWD" init -q && git -C "$CWD" config user.email t@t.t && git -C "$CWD" config user.name t
  git -C "$CWD" add -A >/dev/null 2>&1 && git -C "$CWD" commit -qm init
  # One session, so one transcript path across its turns: the nudge is keyed on it.
  T="$WS/c4.jsonl"; SENT="$CWD/.cc-artifacts/task-runner/active-run.json"
  NUDGE="$CWD/.cc-artifacts/candor/gate-nudge-$(printf '%s' "$T" | cksum | cut -d' ' -f1)"
  mkdir -p "$CWD/.cc-artifacts/task-runner"; printf '{"slug":"t"}' > "$SENT"
  touch -t 200001010000 "$SENT"                   # registration precedes every stop below
  RUN_SUB='has no recorded pass of behavioral-gate.sh'

  { user "fix it"; asst "Fixed at src/ghost.ts:12."; } > "$T"
  gate "" "$(payload "$T")"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB" && ! printf '%s' "$err" | grep -qF "$CITE_SUB" && [ -r "$NUDGE" ]; then
    pass=$((pass+1)); printf 'PASS  live run: clause 4 blocks first and alone, writes the nudge\n'
  else fail=$((fail+1)); printf 'FAIL  live run: clause 4 blocks first and alone (rc=%s nudge=%s stderr=%s)\n' "$rc" "$([ -r "$NUDGE" ] && echo y || echo n)" "$err"; fi

  gate "" "$(payload_active "$T")"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB" && printf '%s' "$err" | grep -qF "$CITE_SUB"; then
    pass=$((pass+1)); printf 'PASS  bounded clause 4 prints, clause 1 still blocks the invented citation (continuation)\n'
  else fail=$((fail+1)); printf 'FAIL  bounded clause 4 + clause 1 on continuation (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  rm -f "$MARKER" "$CLAIMED"
  gate "" "$(payload "$T")"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$CITE_SUB"; then
    pass=$((pass+1)); printf 'PASS  bounded clause 4, fresh stop: clause 1 still blocks\n'
  else fail=$((fail+1)); printf 'FAIL  bounded clause 4, fresh stop: clause 1 (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  { user "fix it"; asst "Fixed at src/real.ts:3."; } > "$T"
  rm -f "$MARKER" "$CLAIMED"
  gate "" "$(payload "$T")"
  if [ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; then
    pass=$((pass+1)); printf 'PASS  bounded clause 4 with a clean turn: print-only exit 0\n'
  else fail=$((fail+1)); printf 'FAIL  bounded clause 4 with a clean turn (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  { user "fix it"; tools Edit; tres; asst "Done — implemented and verified."; } > "$T"
  rm -f "$MARKER" "$CLAIMED"
  gate "" "$(payload "$T")"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'says the work is done'; then
    pass=$((pass+1)); printf 'PASS  bounded clause 4: clause 3 still blocks a naked completion claim\n'
  else fail=$((fail+1)); printf 'FAIL  bounded clause 4 + clause 3 (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  { user "fix it"; asst "Fixed at src/ghost.ts:12."; } > "$T"; rm -f "$MARKER" "$CLAIMED" "$NUDGE"
  gate "TASK_RUNNER_STOP_GATE=warn" "$(payload "$T")"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB" && printf '%s' "$err" | grep -qF "$CITE_SUB" && [ ! -e "$NUDGE" ]; then
    pass=$((pass+1)); printf 'PASS  clause 4 in warn mode prints, writes no nudge, clause 1 still blocks\n'
  else fail=$((fail+1)); printf 'FAIL  clause 4 warn + clause 1 (rc=%s nudge=%s stderr=%s)\n' "$rc" "$([ -e "$NUDGE" ] && echo y || echo n)" "$err"; fi

  rm -f "$SENT" "$NUDGE" "$MARKER" "$CLAIMED"
else
  printf 'SKIP  clause-independence cases (git not available)\n'
fi

if command -v git >/dev/null 2>&1; then
  LW="$WS/lockproj"; mkdir -p "$LW"
  ( cd "$LW" && git init -q . && git config user.email t@t && git config user.name t \
    && printf '{"name":"x","dependencies":{"a":"^1.0.0"}}\n' > package.json \
    && printf '{"lockfileVersion":3}\n' > package-lock.json \
    && git add -A && git commit -qm init ) >/dev/null 2>&1

  lock_payload() { jq -cn --arg cwd "$LW" '{transcript_path:"/nonexistent",cwd:$cwd,stop_hook_active:false}'; }
  clear_lock_state() { rm -rf "$LW/.cc-artifacts/candor"; }

  ( cd "$LW" && printf '{"name":"x","dependencies":{"a":"^1.0.0","b":"^2.0.0"}}\n' > package.json )
  clear_lock_state
  gate "" "$(lock_payload)"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'lockfile did not'; then
    pass=$((pass+1)); printf 'PASS  clause 5: a dependency added with no lockfile change blocks\n'
  else fail=$((fail+1)); printf 'FAIL  clause 5 blocks on drift (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  ( cd "$LW" && printf '{"lockfileVersion":3,"packages":{}}\n' > package-lock.json )
  clear_lock_state
  gate "" "$(lock_payload)"
  if [ "$rc" = 0 ] && [ -z "$err" ]; then
    pass=$((pass+1)); printf 'PASS  clause 5: manifest AND lockfile changed together is silent\n'
  else fail=$((fail+1)); printf 'FAIL  clause 5 silent on a matched pair (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  ( cd "$LW" && git checkout -q -- . && printf '{"name":"x","version":"2.0.0","dependencies":{"a":"^1.0.0"}}\n' > package.json )
  clear_lock_state
  gate "" "$(lock_payload)"
  if [ "$rc" = 0 ] && [ -z "$err" ]; then
    pass=$((pass+1)); printf 'PASS  clause 5: a version bump is not a dependency change\n'
  else fail=$((fail+1)); printf 'FAIL  clause 5 silent on a version-only edit (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  ( cd "$LW" && git checkout -q -- . && printf '{"name":"x","dependencies":{"a":"^1.0.0","c":"^3.0.0"}}\n' > package.json )
  clear_lock_state
  gate "CC_LOCKFILE_GATE=off" "$(lock_payload)"
  if [ "$rc" = 0 ] && [ -z "$err" ]; then
    pass=$((pass+1)); printf 'PASS  clause 5: CC_LOCKFILE_GATE=off silences it\n'
  else fail=$((fail+1)); printf 'FAIL  clause 5 off switch (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  gate "" "$(jq -cn --arg cwd "$LW" '{agent_transcript_path:"/nonexistent",cwd:$cwd,hook_event_name:"SubagentStop",last_assistant_message:"done"}')"
  if [ "$rc" = 0 ]; then
    pass=$((pass+1)); printf 'PASS  clause 5: disarmed for a subagent (no user turn to answer it)\n'
  else fail=$((fail+1)); printf 'FAIL  clause 5 subagent disarm (rc=%s stderr=%s)\n' "$rc" "$err"; fi

  mkdir -p "$LW/sub/dir"
  ( cd "$LW" && printf '{"name":"x","dependencies":{"a":"^1.0.0","d":"^4.0.0"}}\n' > package.json )
  clear_lock_state
  gate "" "$(jq -cn --arg cwd "$LW/sub/dir" '{transcript_path:"/nonexistent",cwd:$cwd,stop_hook_active:false}')"
  if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'lockfile did not' && [ ! -e "$LW/sub/dir/.cc-artifacts" ] && [ -f "$LW/.cc-artifacts/candor/last" ]; then
    pass=$((pass+1)); printf 'PASS  clause 5: a stop from a subdirectory reads the manifest at the repo root, state at the root\n'
  else fail=$((fail+1)); printf 'FAIL  clause 5 from a subdirectory (rc=%s subdir-state=%s stderr=%s)\n' "$rc" "$([ -e "$LW/sub/dir/.cc-artifacts" ] && echo y || echo n)" "$err"; fi

  ( cd "$LW" && git checkout -q -- . )
else
  printf 'SKIP  clause 5 cases (git not available)\n'
fi

if command -v git >/dev/null 2>&1; then
  RR="$WS/run"; mkdir -p "$RR/src/deep"
  printf 'a\nb\nc\nd\n' > "$RR/src/real.ts"
  git -C "$RR" init -q && git -C "$RR" config user.email t@t.t && git -C "$RR" config user.name t
  git -C "$RR" add -A >/dev/null 2>&1 && git -C "$RR" commit -qm init
  SUBD="$RR/src/deep"
  RHEAD=$(git -C "$RR" rev-parse HEAD); H12=${RHEAD:0:12}
  TRD="$RR/.cc-artifacts/task-runner"; RSENT="$TRD/active-run.json"
  nudged() { ls "$RR/.cc-artifacts/candor"/gate-nudge* >/dev/null 2>&1; } # keyed per transcript, and these cases vary it
  SID="sess-0-5-0"
  IDIR="$TMPDIR/cc-candor-inflight-$(printf '%s' "$SID" | cksum | cut -d' ' -f1)"
  rec_of() { printf '%s/%s' "$IDIR" "$(printf '%s' "$1" | cksum | cut -d' ' -f1)"; }
  RUN_SUB='has no recorded pass of behavioral-gate.sh'
  WAIT_SUB='still running'

  # stop_json <cwd> <transcript> [background_tasks-json] — the Stop payload as the host sends it
  stop_json() {
    if [ -n "${3:-}" ]; then
      jq -cn --arg cwd "$1" --arg tp "$2" --arg sid "$SID" --argjson bt "$3" \
        '{hook_event_name:"Stop",session_id:$sid,transcript_path:$tp,cwd:$cwd,stop_hook_active:false,background_tasks:$bt}'
    else
      jq -cn --arg cwd "$1" --arg tp "$2" --arg sid "$SID" \
        '{hook_event_name:"Stop",session_id:$sid,transcript_path:$tp,cwd:$cwd,stop_hook_active:false}'
    fi
  }
  start_json() { jq -cn --arg cwd "$RR" --arg sid "$SID" --arg a "$1" --arg tp "$WS/rparent.jsonl" \
    '{hook_event_name:"SubagentStart",session_id:$sid,transcript_path:$tp,cwd:$cwd,agent_id:$a,agent_type:"general-purpose"}'; }
  substop_json() { jq -cn --arg cwd "$RR" --arg sid "$SID" --arg a "$1" --arg m "$2" --arg tp "$WS/rparent.jsonl" --arg atp "$WS/ragent.jsonl" \
    '{hook_event_name:"SubagentStop",session_id:$sid,transcript_path:$tp,agent_transcript_path:$atp,cwd:$cwd,agent_id:$a,agent_type:"general-purpose",last_assistant_message:$m,stop_hook_active:false}'; }
  # run_hook <hook> <json> [env] — sets rc and err; the gate goes through gate()
  run_hook() { if [ "$1" = "$HOOK" ]; then gate "${3:-}" "$2"; else err=$(printf '%s' "$2" | env ${3:-} bash "$1" 2>&1 >/dev/null); rc=$?; fi; }
  verdict_is() { # desc  condition-exit-status
    if [ "$2" -eq 0 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$1"
    else fail=$((fail+1)); printf 'FAIL  %s (rc=%s stderr=%s)\n' "$1" "$rc" "$err"; fi
  }
  clear_rr() { rm -rf "$RR/.cc-artifacts/candor"; }

  CLEAN="$WS/rclean.jsonl"; { user "run the cards"; asst "Waiting on the workers."; } > "$CLEAN"
  { user "run the cards"; } > "$WS/rparent.jsonl"
  { user "card 01"; asst "placeholder"; } > "$WS/ragent.jsonl"

  T="$WS/rsub1.jsonl"; { user "where"; asst "The guard is at src/real.ts:3."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$SUBD" "$T")"
  verdict_is "state root: a repo-relative citation resolves from a subdirectory cwd" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/rsub2.jsonl"; { user "where"; asst "The guard is at src/ghost.ts:3."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$SUBD" "$T")"
  verdict_is "state root: a block from a subdirectory writes its marker at the repo root, none in the subdir" \
    "$([ "$rc" = 2 ] && [ -f "$RR/.cc-artifacts/candor/last" ] && [ ! -e "$SUBD/.cc-artifacts" ]; echo $?)"

  mkdir -p "$TRD"; printf '{"slug":"t"}' > "$RSENT"; touch -t 200001010000 "$RSENT"
  clear_rr; run_hook "$HOOK" "$(stop_json "$SUBD" "$CLEAN")"
  verdict_is "state root: a subdirectory cwd reads the run registered at the repo root" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB" && nudged && [ ! -e "$SUBD/.cc-artifacts" ]; echo $?)"

  # 0.12.2, retro 2026-11-05 issue 14: a turn that answered a pause request or only asked a question is not sent back for the run;
  #   it names what the run owes and writes no nudge. A work prompt, a question asking for work, and "stop" inside a bug report still block.
  ASIDE='This turn answered a pause request or a question'
  for p in 'pause the tasks, I will be back tomorrow' 'Stop here for now' 'what is our status here?' 'where are we? how is the run going?' \
           'ok, hold on' 'lets continue later'; do
    T="$WS/raside.jsonl"; { user "run the cards"; asst "card 03 done"; user "$p"; asst "Paused; state saved."; \
      jq -cn '{type:"user",message:{content:"<task-notification>\n<status>completed</status>\n</task-notification>"}}'; } > "$T"
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
    verdict_is "aside: [$p] lets the stop end, names the owed run to the person, writes no nudge" \
      "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$RUN_SUB" && printf '%s' "$err" | grep -qF "$ASIDE" && sysmsg | grep -qF 'still owes' && ! nudged; echo $?)"
  done
  for p in 'run the cards' 'can you fix the parser and continue?' 'the timer does not stop when paused, fix it' '/ccm-work:run'; do
    T="$WS/rwork.jsonl"; { user "$p"; asst "Next card is 04."; } > "$T"
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
    verdict_is "aside neighbour: [$p] still blocks" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  done
  # A question turn is about something else: another clause's block must not carry clause 4's order to resume the run.
  T="$WS/raside2.jsonl"; { user "run the cards"; asst "card 03 done"; user "question, in the client app, what do I put in env?"
    asst "Set API_URL; it is read at src/ghost.ts:12."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "aside: a question turn another clause sends back still names what the run owes, but is not told to resume it" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$CITE_SUB" && printf '%s' "$err" | grep -qF "$RUN_SUB" && ! printf '%s' "$err" | grep -qF 'start the next card' && ! nudged; echo $?)"
  # The last prompt is cc_human_jq's, as the closing report reads it: an entry of IDE context alone is none.
  T="$WS/raside3.jsonl"; { user "run the cards"; asst "card 03 done"; user "pause the tasks, I will be back tomorrow"; asst "Paused; state saved."
    jq -cn '{type:"user",message:{content:[{type:"text",text:"<ide_selection>The user selected lines 1-3.</ide_selection>"}]}}'; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "aside: IDE context alone after a pause is no new prompt, so the stop still ends" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$ASIDE"; echo $?)"
  # A coordinator relay is the newer prompt: its own text after a pause asks for work; text typed after its frame is read alone.
  T="$WS/raside4.jsonl"; { user "run the cards"; asst "card 03 done"; user "pause the tasks"; asst "Paused."
    user '<hc from="t1">continue with card 05</hc>'; asst "Card 05 is next."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "aside: a relay asking for work after a pause is the newer prompt, so the stop is sent back" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  T="$WS/raside5.jsonl"; { user "run the cards"; asst "card 03 done"; user $'<hc from="t1">card 03 merged; start card 04</hc>\n\nwhere are we?'
    asst "Card 04 is next."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "aside: a question typed after a relay's frame is read without the relay's work verb, so the stop ends" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$ASIDE"; echo $?)"
  T="$WS/raside6.jsonl"; { user "run the cards"; asst "card 03 done"
    user $'<command-message>task-runner:status</command-message>\n<command-name>/task-runner:status</command-name>\n<command-args>where are we?</command-args>'
    asst "Card 04 is next."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "aside: a question typed as a slash command's arguments lets the stop end" "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$ASIDE"; echo $?)"

  rm -rf "$IDIR"
  run_hook "$PREAMBLE" "$(start_json agentA)"
  verdict_is "in flight: SubagentStart writes a record holding the agent_id" \
    "$([ "$(cat "$(rec_of agentA)" 2>/dev/null)" = agentA ]; echo $?)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "in flight: a fresh record suppresses the no-gate-pass block, prints, writes no nudge" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB" && ! printf '%s' "$err" | grep -qF "$RUN_SUB" && ! nudged; echo $?)"
  run_hook "$HOOK" "$(substop_json agentA "Card 01 done; the tests ran green.")"
  verdict_is "in flight: SubagentStart then SubagentStop leaves no record" \
    "$([ "$rc" = 0 ] && [ -z "$(ls -A "$IDIR" 2>/dev/null)" ]; echo $?)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "in flight: after the last hand-back the no-gate-pass block is back" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"

  run_hook "$PREAMBLE" "$(start_json agentOld)"; touch -t 200001010000 "$(rec_of agentOld)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "in flight: an expired record (>180 min) does not suppress the block, and is swept" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB" && [ ! -e "$(rec_of agentOld)" ]; echo $?)"

  run_hook "$PREAMBLE" "$(start_json agentOff)" "CC_PREAMBLE=off"
  verdict_is "in flight: CC_PREAMBLE=off silences the text, not the record" \
    "$([ -z "$(printf '%s' "$err")" ] && [ -f "$(rec_of agentOff)" ]; echo $?)"
  run_hook "$HOOK" "$(substop_json agentOff "Found it at src/ghost.ts:12.")"
  verdict_is "in flight: a SubagentStop the gate BLOCKS keeps the record (the agent keeps running)" \
    "$([ "$rc" = 2 ] && [ -f "$(rec_of agentOff)" ]; echo $?)"
  run_hook "$HOOK" "$(substop_json agentOff "Found it at src/real.ts:3.")"
  verdict_is "in flight: its clean SubagentStop then removes it" "$([ "$rc" = 0 ] && [ ! -e "$(rec_of agentOff)" ]; echo $?)"

  # The host's list, probed on CLI 2.1.282, wins whenever the payload carries it.
  BT_RUNNING='[{"id":"a176b79786a57ef62","type":"subagent","status":"running","description":"card 02","agent_type":"general-purpose"}]'
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN" "$BT_RUNNING")"
  verdict_is "in flight: background_tasks listing a running subagent suppresses the block with no record" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB"; echo $?)"
  run_hook "$PREAMBLE" "$(start_json agentKilled)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN" '[{"id":"b1","type":"shell","status":"running","command":"sleep 9"}]')"
  verdict_is "in flight: a present background_tasks with no worker outranks a stale record (killed agent)" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  rm -f "$(rec_of agentKilled)"

  # A background Bash running a check is in flight too: probed on CLI 2.1.325, a worker that ends its turn leaves only its shell listed.
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN" '[{"id":"b2","type":"shell","status":"running","description":"Run the full suite","command":"php artisan test --compact"}]')"
  verdict_is "in flight: a running background shell running tests suppresses the block" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB"; echo $?)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN" '[{"id":"b3","type":"shell","status":"running","description":"Sleep for 60 seconds in background"},{"id":"b4","type":"shell","status":"completed","command":"vendor/bin/phpunit"}]')"
  verdict_is "in flight: a sleep, or a finished test shell, is not in flight" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN" '[{"id":"b5","type":"shell","status":"running","command":"npm run dev"}]')"
  verdict_is "in flight: a background dev server is not a check" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"

  # 2026-12-18 harvest, CLI 2.1.335-2.1.348: a worker ends its turn while a background job of its own runs. Its notification says
  #   completed, "is waiting on its own background work"; the host drops it from background_tasks and lists only its job, a shell no
  #   check pattern names. Its report comes later as an agent-message hand-back. Seven blocks in four sessions came from this.
  wnote() { jq -cn --arg id "$1" --arg s "$2" '{type:"user",timestamp:(now | todate),message:{content:("<task-notification>\n<task-id>\($id)</task-id>\n<tool-use-id>toolu_01</tool-use-id>\n<output-file>/tmp/tasks/\($id).output</output-file>\n<status>completed</status>\n<summary>Agent \"Card 05: prove it on the sandbox\" \($s)</summary>\n" + (if $s == "finished" then "" else "<note>This agent stopped with background work of its own still running. It may resume on its own when that work completes or reports, and the same task-id notifies again if it does; the result below may be interim.</note>\n<result>This agent has not reported yet: it is waiting on its own background work and will deliver its report through SubagentHandback when that finishes.\n</result>\n" end) + "</task-notification>")}}'; }
  whandback() { jq -cn --arg id "$1" '{type:"user",isMeta:true,message:{content:("Another Claude session sent a message:\n<agent-message from=\"\($id)\">\n[Subagent hand-back] The report follows:\n  Card 05 is done.\n</agent-message>")}}'; }
  WAITS='is waiting on its own background work'
  BT_JOB='[{"id":"b9","type":"shell","status":"running","description":"Wait for the smoke run to exit (60 s polls)","command":"while [ ! -s /tmp/c05/run.exit ]; do sleep 60; done; cat /tmp/c05/run.exit"}]'
  T="$WS/rwait1.jsonl"; { user "run the cards"; asst "Card 05 runs in the background."; wnote a05 "$WAITS"; asst "The card 05 worker waits on its own run; it reports when that ends."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T" "$BT_JOB")"
  verdict_is "in flight: a worker whose last notification says it waits on its own background work holds the block, writes no nudge" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB" && ! printf '%s' "$err" | grep -qF "$RUN_SUB" && ! nudged; echo $?)"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "in flight: the same waiting worker holds the block when the payload carries no background_tasks" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB"; echo $?)"
  T="$WS/rwait2.jsonl"; { user "run the cards"; wnote a05 "$WAITS"; asst "Waiting on card 05."; whandback a05; asst "Card 05 is back."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T" "$BT_JOB")"
  verdict_is "in flight neighbour: the worker's later hand-back ends the hold, the block is back" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  T="$WS/rwait2q.jsonl"; { user "run the cards"; wnote a05 "$WAITS"; asst "Waiting on card 05."
    whandback a05 | jq -c '{type:"attachment",attachment:{type:"queued_command",prompt:(.message.content | sub("^Another Claude session sent a message:\n"; ""))}}'
    asst "Card 05 is back."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T" "$BT_JOB")"
  verdict_is "in flight neighbour: a hand-back delivered as a queued_command attachment ends the hold too" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  T="$WS/rwait3.jsonl"; { user "run the cards"; wnote a05 "$WAITS"; asst "Waiting on card 05."; wnote a05 finished; asst "Card 05 is back."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "in flight neighbour: a later notification for the same task-id that does not wait ends the hold" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  T="$WS/rwait4.jsonl"; { user "run the cards"; asst "Card 05's worker $WAITS, I think."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "in flight neighbour: the phrase in the model's own text, with no notification, holds nothing" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  T="$WS/rwait5.jsonl"; { user "run the cards"; wnote a05 "$WAITS" | jq -c '.timestamp = "2000-01-01T00:00:00.000Z"'; asst "Waiting on card 05."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T" "$BT_JOB")"
  verdict_is "in flight neighbour: a waiting note older than INFLIGHT_TTL_MIN holds nothing (a worker's dev server never reports)" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  T="$WS/rwait6.jsonl"; { user "run the cards"; wnote a05 "$WAITS" | jq -c '.isCompactSummary = true'; asst "Resumed from the summary."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T" "$BT_JOB")"
  verdict_is "in flight neighbour: a compact summary quoting a waiting note holds nothing" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"

  # ccm-work's behavioral gate in background Bash records its PID, then the HEAD it tests, in bg/running.pid.
  # Named like the gate: with /proc the hook checks the recorded PID's command line, not only that it is live.
  #   Its child sleep dies with it, and no fixture holds the harness's stdout open.
  printf 'sleep 300 & s=$!\ntrap "kill $s; exit 0" TERM\nwait\n' > "$WS/behavioral-gate.sh"
  await_gate() { local i; [ -d /proc/self ] || return 0; for i in 1 2 3 4 5 6 7 8 9 10; do grep -qs 'behavioral-gate' "/proc/$1/cmdline" && return 0; sleep 0.2; done; }
  mkdir -p "$TRD/bg"; bash "$WS/behavioral-gate.sh" >/dev/null 2>&1 & LIVE=$!; await_gate "$LIVE"
  printf '%s\n%s\n' "$LIVE" "$RHEAD" > "$TRD/bg/running.pid"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "in flight: a behavioral gate whose PID is live at HEAD holds the no-gate-pass block like a worker" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB" && ! printf '%s' "$err" | grep -qF "$RUN_SUB" && ! nudged; echo $?)"
  printf '%s\n%s\n' "$LIVE" "0123456789abcdef0123456789abcdef01234567" > "$TRD/bg/running.pid"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "in flight: a live behavioral-gate PID recorded for another HEAD is ignored" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  kill "$LIVE" 2>/dev/null; wait "$LIVE" 2>/dev/null
  printf '%s\n%s\n' "$LIVE" "$RHEAD" > "$TRD/bg/running.pid"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "in flight: a dead behavioral-gate PID at HEAD is ignored" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
  verdict_is "no gate pass: the block says to run the behavioral gate in the background" \
    "$(printf '%s' "$err" | grep -qF 'repo root, in the background, run ccm-work'"'"'s parts/task-runner/scripts/behavioral-gate.sh'; echo $?)"
  verdict_is "no gate pass: the block names the 7200000 ms Bash timeout (CLI 2.1.285+ stops a background call at 30 min)" \
    "$(printf '%s' "$err" | grep -qF 'with a Bash timeout of 7200000'; echo $?)"
  verdict_is "no gate pass: the block sets the pace — one shell step per call, a denied or failed call ran nothing" \
    "$(printf '%s' "$err" | grep -qxF '  No rush: run one shell step per call and read its result; a denied or failed call ran nothing.'; echo $?)"
  verdict_is "no gate pass: the block names no file to delete by hand; ccm-work's parts/task-runner/scripts/register-run.sh replaces the run file" \
    "$(printf '%s' "$err" | grep -qF 'register-run.sh replaces .cc-artifacts/task-runner/active-run.json' && ! printf '%s' "$err" | grep -qiF 'delete'; echo $?)"
  # Sandboxed Bash (bwrap --unshare-pid) records the sandbox's own PID: dead here, or another process. With /proc the gate is
  #   found by its command line and a cwd under the root.
  if [ -d /proc/self ]; then
    (cd "$RR" && exec bash "$WS/behavioral-gate.sh") >/dev/null 2>&1 & SBX=$!; await_gate "$SBX"
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
    verdict_is "sandbox: a dead recorded PID while a behavioral-gate.sh runs from under the root holds the block" \
      "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF "$WAIT_SUB"; echo $?)"
    kill "$SBX" 2>/dev/null; wait "$SBX" 2>/dev/null
    (cd "$WS" && exec bash "$WS/behavioral-gate.sh") >/dev/null 2>&1 & SBX=$!; await_gate "$SBX"
    sleep 300 >/dev/null 2>&1 & OTHER=$!
    printf '%s\n%s\n' "$OTHER" "$RHEAD" > "$TRD/bg/running.pid"
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
    verdict_is "sandbox: a recorded PID naming another live process, the only gate outside the root, is ignored" \
      "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RUN_SUB"; echo $?)"
    kill "$SBX" "$OTHER" 2>/dev/null; wait "$SBX" "$OTHER" 2>/dev/null
  fi
  rm -f "$TRD/bg/running.pid"

  mkdir -p "$TRD/bg"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":1,"cards_done":1,"cards_parked":0}' "$RHEAD" > "$TRD/gate-pass.json"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN" "$BT_RUNNING")"
  verdict_is "in flight: a claimed pass with no bg verdict record still blocks" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'left no verdict record'; echo $?)"

  printf '{"head":"%s","verdict":"no-behavioral-coverage"}' "$RHEAD" > "$TRD/bg/bg-$RHEAD.json"
  COVRED="$TRD/reductions/coverage-bg-$H12.json"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$CLEAN")"
  verdict_is "coverage: no-behavioral-coverage without a reduction blocks and names the reduction command" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'reached "no-behavioral-coverage"' && printf '%s' "$err" | grep -qF "reduction-record.sh --kind coverage --id bg-$H12"; echo $?)"
  RS="$ROOT/plugins/task-runner/scripts/reduction-record.sh"
  if [ -r "$RS" ]; then
    # The real writer, run from a subdirectory: it must land the file this gate reads.
    ( cd "$SUBD" && bash "$RS" --kind coverage --id "bg-$H12" --reason "no JS runner in this project" ) >/dev/null 2>&1
  else
    printf 'SKIP  reduction-record.sh not in this checkout; writing its record shape by hand\n'
    mkdir -p "$TRD/reductions"
    printf '{"kind":"coverage","id":"bg-%s","reduced":true,"reason":"no JS runner"}\n' "$H12" > "$COVRED"
  fi
  verdict_is "coverage: reduction-record.sh --kind coverage --id bg-<HEAD12> writes the file the gate reads" "$([ -f "$COVRED" ]; echo $?)"
  T="$WS/rhide.jsonl"; { user "run the cards"; asst "All cards done, gate recorded."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "coverage: a matching reduction the closing report never names still blocks (disclosure)" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "never names" && printf '%s' "$err" | grep -qF "bg-$H12"; echo $?)"
  T="$WS/rshow.jsonl"; { user "run the cards"; asst "Cards done. Reduced: bg-$H12 — no JS runner in this project covers the changed React files."; } > "$T"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "coverage: no-behavioral-coverage + matching reduction + report naming it -> allow" \
    "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  touch -t 199901010000 "$COVRED"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "coverage: a reduction older than the run's registration does not count" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'reached "no-behavioral-coverage"'; echo $?)"
  # The same inside the registration's second, which bash 3.2 reads -nt to: the order within it decides. Times pinned with python3.
  if SEC=$(sec_of "$RSENT") && pin_ns $((SEC * NSEC + 100000000)) "$RSENT" && pin_ns $((SEC * NSEC + 900000000)) "$COVRED"; then
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
    verdict_is "coverage: a reduction written after the registration within its second counts" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
    pin_ns $((SEC * NSEC + 900000000)) "$RSENT"; pin_ns $((SEC * NSEC + 100000000)) "$COVRED"
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
    verdict_is "coverage: a reduction written before the registration within its second does not count" \
      "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'reached "no-behavioral-coverage"'; echo $?)"
    pin_ns $((SEC * NSEC)) "$RSENT"
  else
    printf 'SKIP  same-second coverage cases: no python3, or a filesystem that keeps whole-second mtimes\n'
  fi
  touch "$COVRED"
  printf '{"head":"%s","verdict":"unverifiable-suite"}' "$RHEAD" > "$TRD/bg/bg-$RHEAD.json"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "coverage: unverifiable-suite plus a coverage reduction still blocks" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'reached "unverifiable-suite"'; echo $?)"
  printf '{"head":"%s","verdict":"empty-suite"}' "$RHEAD" > "$TRD/bg/bg-$RHEAD.json"
  clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
  verdict_is "coverage: empty-suite plus a coverage reduction still blocks" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'reached "empty-suite"'; echo $?)"
  # A record with no verdict is no pass (2026-12-06): an empty or absent .verdict mapped to pass, so `{}` closed the run.
  for body in '{}' "{\"head\":\"$RHEAD\",\"verdict\":\"\"}" 'not json'; do
    printf '%s' "$body" > "$TRD/bg/bg-$RHEAD.json"
    clear_rr; run_hook "$HOOK" "$(stop_json "$RR" "$T")"
    verdict_is "coverage: a bg record naming no verdict ($body) blocks" \
      "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'names no verdict'; echo $?)"
  done
else
  printf 'SKIP  0.5.0 state-root / in-flight / coverage cases (git not available)\n'
fi

# 0.8.0: the whole-range review a register-run.sh run (start_sha) owes at HEAD, the ui-ux-reviewer a UI card owes,
#   and the closing stop after the sentinel is renamed to closed-run.json. Records are newer than the sentinel.
if command -v git >/dev/null 2>&1; then
  RQ="$WS/rq"; mkdir -p "$RQ/src"; echo a > "$RQ/src/a.ts"
  git -C "$RQ" init -q && git -C "$RQ" config user.email t@t.t && git -C "$RQ" config user.name t
  git -C "$RQ" add -A >/dev/null 2>&1 && git -C "$RQ" commit -qm start
  QSTART=$(git -C "$RQ" rev-parse HEAD)
  echo b >> "$RQ/src/a.ts"; git -C "$RQ" commit -qam card
  QHEAD=$(git -C "$RQ" rev-parse HEAD); Q12=${QHEAD:0:12}
  QBR=$(git -C "$RQ" rev-parse --abbrev-ref HEAD)
  QTR="$RQ/.cc-artifacts/task-runner"; QRV="$QTR/rv"; QSENT="$QTR/active-run.json"; QCLOSED="$QTR/closed-run.json"
  mkdir -p "$QRV"
  qsent() { printf '{"slug":"q","branch":"%s"%s}' "$QBR" "$1" > "$QSENT"; touch -t 200001010000 "$QSENT"; }
  qrun() { rm -rf "$RQ/.cc-artifacts/candor"; gate "" "$(jq -cn --arg cwd "$RQ" --arg tp "$1" \
    '{hook_event_name:"Stop",session_id:"q",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}')"; }
  qis() { if [ "$2" -eq 0 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$1"; else fail=$((fail+1)); printf 'FAIL  %s (rc=%s stderr=%s)\n' "$1" "$rc" "$err"; fi; }
  QT="$WS/qclean.jsonl"; { user "run the cards"; asst "All cards done, gate recorded."; } > "$QT"
  RANGE_SUB='no whole-diff review recorded for HEAD'
  UI_SUB='no ui-ux-reviewer review recorded'

  qsent ",\"start_sha\":\"$QSTART\""
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  printf '{}' > "$QRV/rv-seen-01.json"; printf '{}' > "$QRV/rv-seen-02.json"
  qrun "$QT"
  qis "range: a start_sha run with no range record for HEAD blocks and names RV-RANGE" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB" && printf '%s' "$err" | grep -qF "RV-RANGE: $Q12" && printf '%s' "$err" | grep -qF "${QSTART:0:12}..HEAD"; echo $?)"
  git -C "$RQ" tag "$QBR"
  qrun "$QT"
  qis "branch: a tag named like the run's branch does not move the run to another branch" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB"; echo $?)"
  git -C "$RQ" tag -d "$QBR" >/dev/null
  git -C "$RQ" checkout -q --detach
  qrun "$QT"
  qis "branch: a detached HEAD is not the run's branch, as before" \
    "$([ "$rc" = 0 ] && sysmsg | grep -qF "registered on branch $QBR and you are on HEAD"; echo $?)"
  git -C "$RQ" checkout -q "$QBR"
  QSHIM="$WS/qshim"; mkdir -p "$QSHIM"
  printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = symbolic-ref ] && exit 128; done\nexec %s "$@"\n' "$(command -v git)" > "$QSHIM/git"; chmod +x "$QSHIM/git"
  PATH="$QSHIM:$PATH" qrun "$QT"
  qis "branch: symbolic-ref failing with exit 128 leaves the branch unknown, and the run is still enforced" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB"; echo $?)"
  printf '{}' > "$QRV/range-${QSTART:0:12}.json"
  qrun "$QT"
  qis "range: a record for an earlier HEAD does not count" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB"; echo $?)"
  printf '{}' > "$QRV/range-${QHEAD:0:7}.json"
  qrun "$QT"
  qis "range: a record whose id is a 7-char prefix of HEAD passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  echo c >> "$RQ/src/a.ts"; git -C "$RQ" commit -qam fix; QFIX=$(git -C "$RQ" rev-parse HEAD)
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QFIX" > "$QTR/gate-pass.json"
  qrun "$QT"
  qis "range: a commit after a range review owes only the commits since it" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE "/ccm-code:review ${QHEAD:0:7}[0-9a-f]*\.\.HEAD"; echo $?)"
  git -C "$RQ" reset -q --hard "$QHEAD"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  rm -f "$QRV"/range-*.json
  qsent ""
  qrun "$QT"
  qis "range: a sentinel without start_sha (hand-written, pre-0.8.0) owes none" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"

  qsent ",\"start_sha\":\"$QSTART\""
  printf '{"card":"range-%s","skipped":true,"reason":"x"}' "$Q12" > "$QRV/rv-skip-range-$Q12.json"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  qrun "$QT"
  qis "range: a recorded range skip is not counted as a card's review" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'only 2 have a review recorded'; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  qrun "$QT"
  qis "range: a recorded range skip passes the check, then the report must name it" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "never names" && printf '%s' "$err" | grep -qF "range-$Q12"; echo $?)"
  T="$WS/qnamed.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review (no code-review installed)."; } > "$T"
  qrun "$T"
  qis "range: a range skip the report names passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  # A milestone review skip is not a card's review either (2026-12-06): only range- was left out of the count.
  printf '{"card":"milestone-1","skipped":true,"reason":"x"}' > "$QRV/rv-skip-milestone-1.json"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  qrun "$QT"
  qis "milestone: a recorded milestone review skip is not counted as a card's review" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'only 2 have a review recorded'; echo $?)"
  rm -f "$QRV/rv-skip-milestone-1.json"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  # The printed control command must run (2026-12-06): it named neither --verify nor --target, so it exited 3.
  NCS="$ROOT/plugins/task-runner/scripts/negative-control.sh"
  need=$(grep -oE 'usage "need --[a-z-]+' "$NCS" 2>/dev/null | sed 's/.*need //' | sort -u | tr '\n' ' ')
  [ -n "$need" ] || need="--verify --target "
  mkdir -p "$QTR/nc"; qrun "$QT"; miss=""
  for f in $need; do printf '%s' "$err" | grep -qF -- "negative-control.sh" && printf '%s' "$err" | grep -qF -- "$f" || miss="$miss $f"; done
  qis "nc: the printed negative-control.sh command names every flag the script requires ($need)" \
    "$([ "$rc" = 2 ] && [ -z "$miss" ]; echo $?)"
  # A control whose red matched no runner signature passes but must be named (F10, 2026-12-06): nc-<card>, as for a skip.
  printf '{"card":"01","signature":"unknown"}' > "$QTR/nc/nc-pass-01.json"; printf '{"card":"02","signature":"assertion"}' > "$QTR/nc/nc-pass-02.json"
  qrun "$T"
  qis "nc: an unknown-signature control the report never names blocks and names nc-01 only" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'never names' && printf '%s' "$err" | grep -qF 'nc-01' && ! printf '%s' "$err" | grep -qF 'nc-02'; echo $?)"
  T2="$WS/qnc.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review. nc-01: its control went red by a plain exit 1, no runner signature."; } > "$T2"
  qrun "$T2"
  qis "nc: the same control named in the report passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  # A record jq cannot parse, or not one object, owes the disclosure too.
  printf '{"card":"03","verify":"a\nb","signature":"unknown"}' > "$QTR/nc/nc-pass-03.json"; : > "$QTR/nc/nc-pass-04.json"
  qrun "$T2"
  qis "nc: an nc-pass record jq cannot parse, or an empty one, is read as unknown and must be named" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'nc-03' && printf '%s' "$err" | grep -qF 'nc-04' && ! printf '%s' "$err" | grep -qF 'nc-01'; echo $?)"
  qis "nc: the block says an unreadable record is owed, not only a red with no runner signature" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'or whose record is unreadable'; echo $?)"
  printf '{"card":"05","signature":"assertion"}{"card":"05","signature":"assertion"}' > "$QTR/nc/nc-pass-05.json"; qrun "$T2"
  qis "nc: an nc-pass record holding two objects is read as unknown and must be named" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how:.* nc-05 '; echo $?)"
  # Ids match as whole tokens: nc-070 is not nc-07, and a date holding 03 does not name review skip 03.
  rm -f "$QTR"/nc/*.json; printf '{"card":"07","signature":"unknown"}' > "$QTR/nc/nc-pass-07.json"; printf '{"card":"08","signature":"assertion"}' > "$QTR/nc/nc-pass-08.json"
  # jq 1.7+ prints a 3.0 literal as written, which the integer tests below cannot read: the count is read through floor.
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3.0,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$QT"
  qis "counts: cards_done 3.0 still owes the third card's control and review" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'only 2 have one in' && printf '%s' "$err" | grep -qF 'only 2 have a review recorded'; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  T3="$WS/qnc070.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review. nc-070: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "nc: nc-070 in the report does not name nc-07" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'how: nc-07 '; echo $?)"
  T3="$WS/qnc07.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "nc: nc-07 then a colon names it" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  printf '{"card":"03","skipped":true,"reason":"x"}' > "$QRV/rv-skip-03.json"
  T3="$WS/qrv03date.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review, as on 2026-12-03. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "rv-skip: a date holding 03 does not name review skip 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'how: 03 '; echo $?)"
  T3="$WS/qrv03name.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review; rv-skip-03.json, context. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "rv-skip: the record's name rv-skip-03.json names it" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  mv "$QRV/rv-skip-03.json" "$QRV/rv-skip-3.json"
  T3="$WS/qrv3.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12, the range review; the review of 03, context. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "rv-skip: an id of digits is named with leading zeros, as a skipped card is" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  mv "$QRV/rv-skip-3.json" "$QRV/rv-skip-03.json"
  T3="$WS/qrv3count.jsonl"; { user "run the cards"; asst "$(printf 'Done. Skipped: range-%s, the range review.\nAll 3 cards done, none parked.\nnc-07: red by a plain exit 1.' "$Q12")"; } > "$T3"; qrun "$T3"
  qis "rv-skip control: a count of 3 on a line without skip does not name review skip 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'how: 03 '; echo $?)"
  # A bg- id is a HEAD prefix: the full sha names the coverage reduction too.
  mkdir -p "$QTR/reductions"; printf '{}' > "$QTR/reductions/coverage-bg-$Q12.json"
  T3="$WS/qbgfull.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12; rv-skip-03.json, context; no runner for bg-$QHEAD. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "reduction: bg-<full HEAD> names the bg-<HEAD12> reduction" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T3="$WS/qbgnone.jsonl"; { user "run the cards"; asst "Done. Skipped: range-$Q12; rv-skip-03.json, context. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "reduction control: a report without it owes bg-<HEAD12>" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "how: bg-$Q12 "; echo $?)"
  # The payload's last_assistant_message counts for recorded ids, before it reaches the transcript file.
  qrun_msg() { rm -rf "$RQ/.cc-artifacts/candor"; gate "" "$(jq -cn --arg cwd "$RQ" --arg tp "$1" --arg m "$2" \
    '{hook_event_name:"Stop",session_id:"q",transcript_path:$tp,cwd:$cwd,stop_hook_active:false,last_assistant_message:$m}')"; }
  qrun_msg "$T3" "Done. Skipped: range-$Q12; rv-skip-03.json, context; bg-$Q12, no runner. nc-07: red by a plain exit 1."
  qis "reduction: the payload's final message names the ids the transcript lacks" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  # A malformed transcript line before the report does not hide the report from the id check.
  T3="$WS/qbadline.jsonl"; { user "run the cards"; printf 'not json\n'; asst "Done. Skipped: range-$Q12; rv-skip-03.json, context; bg-$Q12, no runner. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "disclosure: a malformed line earlier in the transcript leaves the ids named" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T3="$WS/qbadline2.jsonl"; { user "run the cards"; printf 'not json\n'; asst "Done. Skipped: range-$Q12; rv-skip-03.json, context. nc-07: red by a plain exit 1."; } > "$T3"; qrun "$T3"
  qis "disclosure: after a malformed line, a report that leaves bg-<HEAD12> out is still sent back" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "how: bg-$Q12 "; echo $?)"
  rm -rf "$QTR/reductions"
  rm -f "$QRV/rv-skip-03.json"
  rm -rf "$QTR/nc"
  rm -f "$QRV/rv-skip-range-$Q12.json"; printf '{}' > "$QRV/range-$Q12.json"
  # A jq with no --argjson or inputs (before 1.5) says the run is not checked; a counts read that prints nothing is malformed.
  JQSHIM="$WS/jqshim"; mkdir -p "$JQSHIM"
  printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = --argjson ] && { echo "jq: Unknown arguments: --argjson" >&2; exit 2; }; done\nexec %s "$@"\n' "$(command -v jq)" > "$JQSHIM/jq"; chmod +x "$JQSHIM/jq"
  rm -f "$QRV/rv-seen-02.json"; PATH="$JQSHIM:$PATH" qrun "$QT"
  qis "jq: a jq with no --argjson says the run is not checked" \
    "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF 'has no --argjson or inputs (jq 1.5+), so the task-runner run is not checked'; echo $?)"
  qrun "$QT"
  qis "jq control: with jq 1.5+ the same records block" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'only 1 have a review recorded'; echo $?)"
  printf '{}' > "$QRV/rv-seen-02.json"
  # A counts read that prints nothing is malformed, not a pass.
  printf '#!/bin/sh\ncase "$*" in *"def count"*) exit 3 ;; esac\nexec %s "$@"\n' "$(command -v jq)" > "$JQSHIM/jq"; chmod +x "$JQSHIM/jq"
  PATH="$JQSHIM:$PATH" qrun "$QT"
  qis "jq: a counts read that fails is malformed, not a pass" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed'; echo $?)"
  # busybox find reads -newer to the whole second: a record written in the registration's second still counts (bash 5's -nt).
  if command -v busybox >/dev/null 2>&1 && busybox find "$QRV" -maxdepth 0 >/dev/null 2>&1 && bash -c '[ "${BASH_VERSINFO[0]}" -ge 5 ]' \
     && SEC=$(sec_of "$QSENT") && pin_ns $((SEC * NSEC + 100000000)) "$QSENT" && pin_ns $((SEC * NSEC + 900000000)) "$QRV/rv-seen-02.json"; then
    BBF="$WS/bbfind"; mkdir -p "$BBF"; printf '#!/bin/sh\nexec busybox find "$@"\n' > "$BBF/find"; chmod +x "$BBF/find"
    PATH="$BBF:$PATH" qrun "$QT"
    qis "busybox find: a review recorded in the registration's second is counted" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
    touch "$QRV/rv-seen-02.json"; touch -t 200001010000 "$QSENT"
  else
    printf 'SKIP  busybox same-second case: no busybox find, bash before 5, or no sub-second mtimes\n'
  fi

  printf 'diff --git a/src/api.php b/src/api.php\n' > "$QRV/diff-01.patch"
  printf 'diff --git a/src/a.ts b/src/a.ts\ndiff --git a/src/Button.tsx b/src/Button.tsx\n' > "$QRV/diff-02.patch"
  qrun "$QT"
  qis "ui: a card whose review diff names a .tsx file, with no ui-ux-reviewer record, blocks and names that card only" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$UI_SUB: 02" && ! printf '%s' "$err" | grep -qF ' 01'; echo $?)"
  printf '{}' > "$QRV/rv-agent-02@code-review.code-reviewer.json"
  qrun "$QT"
  qis "ui: another reviewer's record does not stand in for ui-ux-reviewer" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$UI_SUB"; echo $?)"
  printf '{}' > "$QRV/rv-agent-02@ui-ux.ui-ux-reviewer.json"
  qrun "$QT"
  qis "ui: a ui-ux-reviewer record for the card passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  printf 'diff --git a/resources/views/x.blade.php b/resources/views/x.blade.php\n' > "$QRV/diff-01.patch"
  qrun "$QT"
  qis "ui: a .blade.php view is a UI file (the .php neighbour was silent)" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$UI_SUB: 01"; echo $?)"
  printf '{"card":"01","exempt":"no-reviewer-installed"}' > "$QRV/rv-exempt-01.json"
  qrun "$QT"
  qis "ui: an exemption for the card passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  printf 'diff --git a/src/components/__tests__/Button.test.tsx b/src/components/__tests__/Button.test.tsx\n' > "$QRV/diff-03.patch"
  qrun "$QT"
  qis "ui: a card whose only UI-extension file is a test owes no ui-ux-reviewer" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  printf 'diff --git a/src/Card.stories.tsx b/src/Card.stories.tsx\ndiff --git a/src/Card.tsx b/src/Card.tsx\n' >> "$QRV/diff-03.patch"
  qrun "$QT"
  qis "ui: a component beside its test and story still owes one" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$UI_SUB: 03"; echo $?)"
  rm -f "$QRV/diff-03.patch"

  rm -f "$QRV/range-$Q12.json"
  mv "$QSENT" "$QCLOSED"
  qrun "$QT"
  qis "closed run: the stop after the rename still reads the records and blocks" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB" && [ -f "$QCLOSED" ]; echo $?)"
  printf '{}' > "$QRV/range-$Q12.json"
  qrun "$QT"
  qis "closed run: a clean closing stop passes and retires closed-run.json" "$([ "$rc" = 0 ] && [ -z "$err" ] && [ ! -e "$QCLOSED" ]; echo $?)"
  rm -f "$QRV/range-$Q12.json"; qrun "$QT"
  qis "closed run: once retired, later stops are silent" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  qsent ",\"start_sha\":\"$QSTART\""; mv "$QSENT" "$QCLOSED"
  echo d >> "$RQ/src/a.ts"; git -C "$RQ" commit -qam later; QLATER=$(git -C "$RQ" rev-parse HEAD)
  qrun "$QT"
  qis "closed run: left behind with a gate pass for an earlier HEAD, a later commit's stop retires it silently" \
    "$([ "$rc" = 0 ] && [ -z "$err" ] && [ ! -e "$QCLOSED" ]; echo $?)"
  qsent ",\"start_sha\":\"$QSTART\""; mv "$QSENT" "$QCLOSED"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$QLATER" > "$QTR/gate-pass.json"
  qrun "$QT"
  qis "closed run: a gate pass at HEAD with no range record still blocks" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB" && [ -f "$QCLOSED" ]; echo $?)"

  # Verify: range (an overseer run, 0.12.0): no per-card control or review is owed; the range review and one teeth lens are.
  rm -f "$QCLOSED"; git -C "$RQ" reset -q --hard "$QHEAD"
  printf '# Cards\nVerify: range\n' > "$RQ/00-INDEX.md"
  qsent ",\"start_sha\":\"$QSTART\",\"base\":\"$QSTART\",\"index_path\":\"00-INDEX.md\""
  rm -f "$QRV"/rv-*.json; mkdir -p "$QTR/nc" "$QTR/rt"; rm -f "$QTR"/nc/*.json "$QTR"/rt/*.json
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$QHEAD" > "$QTR/gate-pass.json"
  printf '{}' > "$QRV/range-$Q12.json"
  qrun "$QT"
  qis "verify-range: no per-card review, control or UI review is owed; a teeth lens is" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "RT-LENS: teeth-$Q12" && ! printf '%s' "$err" | grep -qE 'have a review recorded|have one in|ui-ux-reviewer review recorded'; echo $?)"
  printf '{}' > "$QTR/rt/rt-lens-teeth-$Q12.json"
  qrun "$QT"
  qis "verify-range: the range review plus a teeth lens record passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  rm -f "$QRV/range-$Q12.json"; qrun "$QT"
  qis "verify-range: the range review is still owed" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$RANGE_SUB"; echo $?)"
  printf '{}' > "$QRV/range-$Q12.json"; printf '# Cards\n' > "$RQ/00-INDEX.md"; qrun "$QT"
  qis "verify-range control: without the marker the per-card reviews are owed again" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'have a review recorded'; echo $?)"
  # ccm-work's index grammar (0.18.0): a marker is read only above the index's first table, exact from its first character.
  printf '# Cards\nverify: range\n' > "$RQ/00-INDEX.md"; qrun "$QT"
  qis "grammar: a lowercase verify: range is no marker, so the per-card reviews are owed" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'have a review recorded'; echo $?)"
  printf '# Cards\n\n| Card | Status |\n|---|---|\n| 1 | done |\n| 2 | done |\n| 3 | done |\n\nVerify: range\n' > "$RQ/00-INDEX.md"; qrun "$QT"
  qis "grammar: Verify: range below the card table is not read" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'have a review recorded'; echo $?)"
  printf '# Cards\nVerify: range\n\n| Card | Status |\n|---|---|\n| 1 | done |\n| 2 | done |\n| 3 | done |\n' > "$RQ/00-INDEX.md"; rm -f "$QTR"/rt/*.json; qrun "$QT"
  qis "grammar: Verify: range above the card table is read, and the lens it owes says once per run, not per milestone" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "RT-LENS: teeth-$Q12" && printf '%s' "$err" | grep -qF 'verifies the whole range once instead of per card' && ! printf '%s' "$err" | grep -qF 'per milestone'; echo $?)"
  printf '# Cards\nultra: true (model=auto, effort=xhigh)\n' > "$RQ/00-INDEX.md"; qrun "$QT"
  qis "grammar: a lowercase ultra: true is no boost, so no red-team panel is owed" \
    "$([ "$rc" = 2 ] && ! printf '%s' "$err" | grep -qF 'red-team panel is short'; echo $?)"
  printf '# Cards\nUltra: true (model=auto, effort=xhigh)\n' > "$RQ/00-INDEX.md"; qrun "$QT"
  qis "grammar control: Ultra: true above the table owes the red-team panel" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'red-team panel is short'; echo $?)"
  # A skipped card is closed but not delivered (0.18.0, the user's pick): cards_skipped counts it closed, and the report names it.
  printf '# Cards\nVerify: range\n\n| Card | Status |\n|---|---|\n| 01 | done |\n| 02 | parked (evidence: x) |\n| 03 | skipped (dropped) |\n' > "$RQ/00-INDEX.md"
  printf '{}' > "$QTR/rt/rt-lens-teeth-$Q12.json"; printf '{}' > "$QRV/range-$Q12.json"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$QT"
  qis "skipped: counts that leave the skipped card out do not add up" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'done=1 parked=1 skipped=0 total=3'; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1,"cards_skipped":"1"}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$QT"
  qis "skipped: a cards_skipped that is not a number is malformed" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed'; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1,"cards_skipped":1}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$QT"
  qis "skipped: cards_skipped closes the count, and a report that never names card 03 is sent back" \
    "$([ "$rc" = 2 ] && ! printf '%s' "$err" | grep -qF 'add up' && printf '%s' "$err" | grep -qF 'Name each skipped card' && printf '%s' "$err" | grep -qF 'on its own line, Skipped: <id> — <why>' && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  T="$WS/qskip.jsonl"; { user "run the cards"; asst "Done. Skipped: card 03, the export (the user dropped it)."; } > "$T"
  qrun "$T"
  qis "skipped: a report naming card 03 passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/qskipdate.jsonl"; { user "run the cards"; asst "All cards done; released 2026-12-03."; } > "$T"; qrun "$T"
  qis "skipped: a date holding 03 does not name card 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  T="$WS/qskip3.jsonl"; { user "run the cards"; asst "Done. Skipped: card 3, the export (the user dropped it)."; } > "$T"; qrun "$T"
  qis "skipped: card 3 names the index's card 03" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  # One line per skipped card, `Skipped: <id> — <why>`; a number on a line under a `Skipped:` label names no card.
  T="$WS/qskipline.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\nSkipped: 03 — export, the user dropped it')"; } > "$T"; qrun "$T"
  qis "skipped: the one-line form Skipped: 03 — <why> names card 03" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/qskipnone.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\nSkipped: none\nAll 3 suites pass.')"; } > "$T"; qrun "$T"
  qis "skipped: Skipped: none, then a line holding 3, does not name card 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  T="$WS/qskipfind.jsonl"; { user "run the cards"; asst "$(printf 'Halted.\n\nSkipped:\n- src/export.ts:3 — high — CSV injection, open')"; } > "$T"; qrun "$T"
  qis "skipped: a finding's line number under a Skipped: label does not name card 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  T="$WS/qskipinline.jsonl"; { user "run the cards"; asst "$(printf 'Halted.\n\nSkipped: src/export.ts:3 — CSV injection, open')"; } > "$T"; qrun "$T"
  qis "skipped: a file:line on a Skipped: line does not name card 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  T="$WS/qskipver.jsonl"; { user "run the cards"; asst "All cards closed; nothing skipped since 1.03."; } > "$T"; qrun "$T"
  qis "skipped: a version holding 03 on a skip line does not name card 03" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  for line in 'Skipped: card-03 — export, the user dropped it' 'Skipped: tasks/03-export.md — the user dropped it'; do
    T="$WS/qskipform.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\n%s' "$line")"; } > "$T"; qrun "$T"
    qis "skipped: '$line' names card 03" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  done
  T="$WS/qskipmid.jsonl"; { user "run the cards"; asst "Skipped: 03 — export, the user dropped it"; tools Bash; tres; asst "All cards closed."; } > "$T"; qrun "$T"
  qis "skipped: card 03 named mid-turn, not in the closing report, is still owed" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  T="$WS/qskipbad.jsonl"; { user "run the cards"; printf 'not json\n'; asst "All cards closed."; } > "$T"; qrun "$T"
  qis "skipped: a malformed transcript line does not drop the check" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 03 '; echo $?)"
  # A reply to a send-back that names only what it was asked for keeps the closing report's earlier names.
  cp "$RQ/00-INDEX.md" "$WS/qskip-index2.md"
  printf '# Cards\nVerify: range\n\n| Card | Status |\n|---|---|\n| 01 | done |\n| 02 | skipped (dropped) |\n| 03 | skipped (dropped) |\n' > "$RQ/00-INDEX.md"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":0,"cards_skipped":2}' "$QHEAD" > "$QTR/gate-pass.json"
  T="$WS/qskipback.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\nSkipped: 02 — the user dropped it')"
    jq -cn '{type:"user",isMeta:true,message:{content:"Stop hook feedback:\n[ccm-guard] how: 03"}}'; asst "Skipped: 03 — the user dropped it"; } > "$T"; qrun "$T"
  qis "skipped: after a send-back, the reply naming 03 and the earlier report naming 02 close the run" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/qskipback2.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\nSkipped: 02 — the user dropped it')"
    jq -cn '{type:"user",isMeta:true,message:{content:"Stop hook feedback:\n[ccm-guard] how: 03"}}'; user "carry on"; asst "Skipped: 03 — the user dropped it"; } > "$T"; qrun "$T"
  qis "skipped control: a send-back before the last human prompt is another turn's" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 02 '; echo $?)"
  cp "$WS/qskip-index2.md" "$RQ/00-INDEX.md"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1,"cards_skipped":1}' "$QHEAD" > "$QTR/gate-pass.json"
  qrun_msg "$T" "$(printf 'All cards closed.\n\nSkipped: 03 — export, the user dropped it')"
  qis "skipped: the payload's last_assistant_message is the closing report" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/qskipline.jsonl"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$T"
  qis "skipped: the remedy is finish or park, a skip only on the user's answer, which it says to ask for, and names the index's skipped rows" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "Finish or park every card; one is skipped only on the user's answer." \
      && printf '%s' "$err" | grep -qF 'Skipping or reducing is for the user to choose, before it happens: ask with AskUserQuestion' \
      && printf '%s' "$err" | grep -qF 'the index has 1 skipped'; echo $?)"
  # With no card table the index cannot check the count, so only the >= 0 rule can refuse a negative one.
  cp "$RQ/00-INDEX.md" "$WS/qskip-index.md"; printf '# Cards\nVerify: range\n' > "$RQ/00-INDEX.md"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":2,"cards_parked":2,"cards_skipped":-1}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$T"
  qis "skipped: a negative cards_skipped is malformed, with no card table to compare" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed: done=2 parked=2 skipped=-1 total=3)'; echo $?)"
  cp "$WS/qskip-index.md" "$RQ/00-INDEX.md"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":0,"cards_skipped":2}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$T"
  qis "skipped: a cards_skipped counting a card the index does not skip is malformed" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed: done=1 parked=0 skipped=2 total=3; the index has 1 skipped'; echo $?)"
  # Every count a whole number, none negative, cards_total equal to the card table's rows: a negative done turned the per-card checks off.
  for gp in '"cards_total":3,"cards_done":-1,"cards_parked":3,"cards_skipped":1' '"cards_total":3,"cards_done":1.5,"cards_parked":0.5,"cards_skipped":1' \
            '"cards_total":2,"cards_done":1,"cards_parked":0,"cards_skipped":1'; do
    printf '{"closed_by":"close-run.sh","head":"%s",%s}' "$QHEAD" "$gp" > "$QTR/gate-pass.json"; qrun "$T"
    qis "counts: {$gp} is malformed against a 3-card index with 1 skipped" \
      "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed' && printf '%s' "$err" | grep -qF 'the index has 1 skipped of 3 cards'; echo $?)"
  done
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":2,"cards_skipped":1}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$T"
  qis "counts: a missing cards_parked is malformed and shown as null" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed: done=2 parked=null skipped=1 total=3'; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":"1","cards_skipped":null}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$T"
  qis "counts: a null or string count is shown as written, not as 0 or a number" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'parked="1" skipped=null total=3'; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1,"cards_skipped":1}' "$QHEAD" > "$QTR/gate-pass.json"; qrun "$T"
  qis "counts control: whole counts matching the index pass" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  # An id outside the grammar (02a) is not counted, so cards_total is not held to the table.
  printf '# Cards\nVerify: range\n\n| Card | Status |\n|---|---|\n| 01 | done |\n| 02a | done |\n| 03 | skipped (dropped) |\n' > "$RQ/00-INDEX.md"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":1,"cards_parked":0,"cards_skipped":1}' "$QHEAD" > "$QTR/gate-pass.json"
  T="$WS/qskipline.jsonl"; qrun "$T"
  qis "counts: a card table holding a non-digit id leaves cards_total unchecked" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":1,"cards_parked":1,"cards_skipped":1}' "$QHEAD" > "$QTR/gate-pass.json"
  # A card id of 19+ digits: its zeros are cut as text, since 10# arithmetic wraps there.
  printf '# Cards\nVerify: range\n\n| Card | Status |\n|---|---|\n| 01 | done |\n| 02 | parked (evidence: x) |\n| 0012345678901234567890 | skipped (dropped) |\n' > "$RQ/00-INDEX.md"
  T="$WS/qskiplong.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\nSkipped: 12345678901234567890 — export, the user dropped it')"; } > "$T"; qrun "$T"
  qis "skipped: a 22-digit card id is named by its digits, zeros aside" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/qskiplong2.jsonl"; { user "run the cards"; asst "$(printf 'All cards closed.\n\nSkipped: 12345678901234567891 — another')"; } > "$T"; qrun "$T"
  qis "skipped: a neighbour of the long id does not name it" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'how: 0012345678901234567890 '; echo $?)"

  # close-run.sh's gate pass (candor 0.18.4): closed_by, done and parked held to the index, each not-delivered criterion named
  #   at or after a Not delivered: line, and the turn boundary past a prompt that opens with IDE context. A repo of its own.
  RN="$WS/rn"; mkdir -p "$RN/.cc-artifacts/task-runner"; echo a > "$RN/a.txt"
  git -C "$RN" init -q && git -C "$RN" config user.email t@t.t && git -C "$RN" config user.name t
  git -C "$RN" add -A >/dev/null 2>&1 && git -C "$RN" commit -qm start
  NH=$(git -C "$RN" rev-parse HEAD); NTR="$RN/.cc-artifacts/task-runner"
  nsent() { printf '{"slug":"n","branch":"%s","index_path":"00-INDEX.md"%s}' "$(git -C "$RN" rev-parse --abbrev-ref HEAD)" "$1" > "$NTR/active-run.json"; touch -t 200001010000 "$NTR/active-run.json"; }
  nsent ',"closer":"close-run.sh"'
  printf '# Cards\n\n| Card | Status |\n|---|---|\n| 01 | parked (evidence: x) |\n| 02 | done |\n| 03 | skipped (dropped) |\n' > "$RN/00-INDEX.md"
  npass() { jq -cn --arg h "$NH" --argjson x "$1" '{closed_by:"close-run.sh", head:$h, index_path:"00-INDEX.md", cards_total:3, cards_done:1, cards_parked:1, cards_skipped:1, coverage:"checked", not_delivered:[]} + $x' > "$NTR/gate-pass.json"; }
  nrun() { rm -rf "$RN/.cc-artifacts/candor"; gate "" "$(jq -cn --arg cwd "$RN" --arg tp "$1" \
    '{hook_event_name:"Stop",session_id:"q",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}')"; }
  nt() { printf '%s' "$WS/n$2.jsonl"; { user "close the run"; asst "$1"; } > "$WS/n$2.jsonl"; }
  npass '{}'; nrun "$(nt 'Done. Skipped: 03 — dropped' ok)"
  qis "closed_by control: close-run.sh's pass, counts as the index, the skipped card named, passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  npass '{}'; jq -c 'del(.closed_by)' "$NTR/gate-pass.json" > "$WS/np" && cat "$WS/np" > "$NTR/gate-pass.json"; nrun "$WS/nok.jsonl"
  qis "closed_by: a pass close-run.sh did not write is sent back to it, the counts aside" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'close-run.sh did not write it' && ! printf '%s' "$err" | grep -qF 'add up'; echo $?)"
  npass '{"cards_done":2,"cards_parked":0}'; nrun "$WS/nok.jsonl"
  qis "counts: done and parked that add up but differ from the index are malformed, the index's named" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'now malformed: done=2 parked=0 skipped=1 total=3; the index has 1 skipped of 3 cards (1 done, 1 parked)'; echo $?)"
  npass '{"not_delivered":["1. The export works","2. The **CSV** has `headers`"]}'
  nrun "$(nt "$(printf 'Done.\n\n**Not delivered:**\n- missing: 1. The export works — no covering card is done (01 parked)\n- partial: 2. The CSV has headers — 1 of 2\nSkipped: 03 — dropped')" nd)"
  qis "not delivered: each criterion named under Not delivered:, its * and backticks aside, passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  for h in '**Not delivered**:' '`Not delivered`:' '## Not delivered' '## **Not delivered**'; do
    nrun "$(nt "$(printf 'Done.\n\n%s\n- missing: 1. The export works — no covering card is done\n- partial: 2. The CSV has headers — 1 of 2\nSkipped: 03 — dropped' "$h")" ndh)"
    qis "not delivered: the heading written $h is read as one" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  done
  nrun "$(nt "$(printf 'Some criteria are not delivered yet.\n- 1. The export works\n- 2. The CSV has headers\nSkipped: 03 — dropped')" ndp)"
  qis "not delivered: prose saying so, with no heading, opens nothing" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF -- '- 1. The export works'; echo $?)"
  nrun "$(nt "$(printf 'Done.\n\nNot delivered:\n- missing: 1. The export works\nSkipped: 03 — dropped')" nd1)"
  qis "not delivered: a criterion the report leaves out is sent back by name" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'Name each success criterion the run did not deliver' && printf '%s' "$err" | grep -qF -- '- 2. The **CSV** has' && ! printf '%s' "$err" | grep -qF -- '- 1. The export'; echo $?)"
  nrun "$(nt "$(printf 'Done: 1. The export works and 2. The CSV has headers, both open.\nSkipped: 03 — dropped')" nd2)"
  qis "not delivered: criteria named with no Not delivered: line are sent back" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF -- '- 1. The export works' && printf '%s' "$err" | grep -qF -- '- 2. The **CSV**'; echo $?)"
  nrun "$(nt "$(printf '1. The export works is still open.\nNot delivered:\n- 2. The CSV has headers\nSkipped: 03 — dropped')" nd3)"
  qis "not delivered: a criterion named only above the Not delivered: line is sent back" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF -- '- 1. The export works' && ! printf '%s' "$err" | grep -qF -- '- 2. The'; echo $?)"
  # The last human prompt opens with IDE context: its send-back is another turn's, so the earlier report naming 02 does not count.
  printf '# Cards\n\n| Card | Status |\n|---|---|\n| 01 | done |\n| 02 | skipped (dropped) |\n| 03 | skipped (dropped) |\n' > "$RN/00-INDEX.md"
  npass '{"cards_done":1,"cards_parked":0,"cards_skipped":2}'
  T="$WS/nide.jsonl"; { user "close the run"; asst "Skipped: 02 — the user dropped it"
    jq -cn '{type:"user",isMeta:true,message:{content:"Stop hook feedback:\n[ccm-guard] how: 03"}}'
    jq -cn '{type:"user",message:{content:[{type:"text",text:"<ide_opened_file>The user opened the file 00-INDEX.md in the IDE.</ide_opened_file>"},{type:"text",text:"carry on"}]}}'
    asst "Skipped: 03 — the user dropped it"; } > "$T"; nrun "$T"
  qis "IDE context: a prompt that opens with <ide_opened_file> is the turn's start, so 02 is still owed" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 02 '; echo $?)"
  # The same prompt stored as one string, its IDE context in front.
  T="$WS/nide2.jsonl"; { user "close the run"; asst "Skipped: 02 — the user dropped it"
    jq -cn '{type:"user",isMeta:true,message:{content:"Stop hook feedback:\n[ccm-guard] how: 03"}}'
    jq -cn '{type:"user",message:{content:"<ide_selection>The user selected lines 1-3.</ide_selection>\ncarry on"}}'
    asst "Skipped: 03 — the user dropped it"; } > "$T"; nrun "$T"
  qis "IDE context: a string prompt opening with <ide_selection> is the turn's start, so 02 is still owed" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 02 '; echo $?)"
  # An entry of IDE context alone is no prompt: the report sent back before it still names 02.
  T="$WS/nide3.jsonl"; { user "close the run"; asst "Skipped: 02 — the user dropped it"
    jq -cn '{type:"user",isMeta:true,message:{content:"Stop hook feedback:\n[ccm-guard] how: 03"}}'
    jq -cn '{type:"user",message:{content:[{type:"text",text:"<ide_selection>The user selected lines 1-3.</ide_selection>"}]}}'
    asst "Skipped: 03 — the user dropped it"; } > "$T"; nrun "$T"
  qis "IDE context: an entry of IDE context alone is no prompt, so the sent-back report still counts" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  # A pause typed in an IDE mid-run is a pause (run_aside).
  rm -f "$NTR/gate-pass.json"; T="$WS/nide4.jsonl"; { user "run the cards"; asst "Working."
    jq -cn '{type:"user",message:{content:[{type:"text",text:"<ide_opened_file>The user opened the file src/build.ts in the IDE.</ide_opened_file>"},{type:"text",text:"wait"}]}}'
    asst "Paused."; } > "$T"; nrun "$T"
  qis "IDE context: a pause typed behind <ide_opened_file> lets the stop end" "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF 'answered a pause request'; echo $?)"
  # ccm-work's commands/run.md step 5 asks an AskUserQuestion after the report, in the same turn: the text before that call is the report too.
  mkdir -p "$NTR/reductions"; printf '{"kind":"dispatch","id":"zq7k","reason":"x"}' > "$NTR/reductions/dispatch-zq7k.json"
  npass '{"cards_done":1,"cards_parked":0,"cards_skipped":2,"not_delivered":["1. The export works"]}'
  NREP=$(printf 'Run closed.\n\nNot delivered:\n- missing: 1. The export works\nSkipped: 02 — dropped\nSkipped: 03 — dropped\nReduced: zq7k — one dispatch')
  nask() { jq -cn --arg t "$1" '{type:"assistant",message:{content:([if $t == "" then empty else {type:"text",text:$t} end] + [{type:"tool_use",id:"q1",name:"AskUserQuestion",input:{questions:[]}}])}}'; }
  nans() { jq -cn '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"q1",content:"Stop here"}]}}'; }
  T="$WS/nask1.jsonl"; { user "run the cards"; nask "$NREP"; nans; asst "Left the branch as it is."; } > "$T"; nrun "$T"
  qis "question: the report in the entry that asks is read, ids and criteria" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/nask2.jsonl"; { user "run the cards"; asst "$NREP"; nask ""; nans; asst "Left the branch as it is."; } > "$T"; nrun "$T"
  qis "question: the report in the entry before the one that asks is read" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/nask3.jsonl"; { user "run the cards"; asst "$NREP"; asst "Working on it."; nask "Run closed."; nans; asst "Left the branch as it is."; } > "$T"; nrun "$T"
  qis "question: text before it that names nothing is sent back, whatever came earlier" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qE 'how: 02 03 zq7k|how: zq7k 02 03' && printf '%s' "$err" | grep -qF -- '- 1. The export works'; echo $?)"
  T="$WS/nask4.jsonl"; { user "run the cards"; nask "$NREP"; nans; asst "Left it."; user "now close it"; asst "Closed."; } > "$T"; nrun "$T"
  qis "question: one before the last human prompt is another turn's" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF zq7k; echo $?)"
  # A closed run whose HEAD moved on (a fix, a retried card) keeps its file on the run's branch, so close-run.sh can close it again
  #   after a stop that only waits; left for another branch, or unmarked, it is removed, as before 0.18.4.
  moved() { rm -f "$NTR"/*-run.json; nsent "$1"; mv "$NTR/active-run.json" "$NTR/closed-run.json"; printf '{"closed_by":"close-run.sh","head":"%s"}' "$NH" > "$NTR/gate-pass.json"; nrun "$T"; }
  NB=$(git -C "$RN" rev-parse --abbrev-ref HEAD); echo c >> "$RN/a.txt"; git -C "$RN" commit -qam fix; T="$WS/nok.jsonl"
  moved ',"closer":"close-run.sh"'
  qis "closed run, then a commit: the stop passes and the run file stays" "$([ "$rc" = 0 ] && [ -z "$err" ] && [ -f "$NTR/closed-run.json" ]; echo $?)"
  moved ''
  qis "closed run, then a commit, unmarked: the run file is removed" "$([ "$rc" = 0 ] && [ -z "$err" ] && [ ! -e "$NTR/closed-run.json" ]; echo $?)"
  moved ',"closer":"close-run.sh"'; git -C "$RN" checkout -q -b elsewhere; nrun "$T"
  qis "closed run, then a commit on another branch: the run file is removed" "$([ "$rc" = 0 ] && [ -z "$err" ] && [ ! -e "$NTR/closed-run.json" ]; echo $?)"
  git -C "$RN" checkout -q "$NB"; git -C "$RN" reset -q --hard "$NH"; rm -f "$NTR"/*-run.json
  # A run register-run.sh did not mark (a task-runner before close-run.sh, or a run registered before the upgrade) closes by 0.18.3's
  #   rules: a typed pass, done and parked not held to the index, an id named in any of the last 200 lines of assistant text.
  nsent ''; npass '{"cards_done":0,"cards_parked":1,"cards_skipped":2}'; jq -c 'del(.closed_by, .not_delivered)' "$NTR/gate-pass.json" > "$WS/np" && cat "$WS/np" > "$NTR/gate-pass.json"
  T="$WS/nold.jsonl"; { user "run the cards"; asst "Reduced: zq7k — one dispatch."; asst "$(printf 'Skipped: 02 — dropped\nSkipped: 03 — dropped')"; } > "$T"; nrun "$T"
  qis "unmarked run: a typed pass, counts that add up and an id named earlier close it" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  T="$WS/nold2.jsonl"; { user "run the cards"; asst "$(printf 'Skipped: 02 — dropped\nSkipped: 03 — dropped')"; } > "$T"; nrun "$T"
  qis "unmarked run: an id named nowhere is still sent back" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'how: zq7k' && ! printf '%s' "$err" | grep -qF close-run.sh; echo $?)"
  rm -f "$NTR/gate-pass.json"; nrun "$T"
  qis "unmarked run: one not finished is told how its own task-runner closes it" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'plus the card counts, and rename' && ! printf '%s' "$err" | grep -qF close-run.sh; echo $?)"
  nsent ',"closer":"close-run.sh"'; nrun "$T"
  qis "marked run: one not finished is told to run close-run.sh" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "scripts/close-run.sh from the repo root"; echo $?)"
  rm -rf "$RN"
  rm -f "$RQ/00-INDEX.md" "$QSENT"
else
  printf 'SKIP  0.8.0 range / ui / closed-run cases (git not available)\n'
fi

# Clause 6, a misquote: a project of its own, where a file's HEAD copy, its working copy and an untracked file differ.
if command -v git >/dev/null 2>&1; then
  QP="$WS/quoteproj"; mkdir -p "$QP/src" "$QP/a" "$QP/b" "$QP/node_modules/pkgq/dist"
  { printf 'export function sum(items, locale) {\n  if (!items) throw new Error("empty");\n  if (user.isActive &&\n'
    printf '      user.hasRole("admin")) {\n  const total = items.reduce((a, b) => a + b, 0);\n'
    for i in $(seq 6 24); do printf '  // pad %s\n' "$i"; done
    printf '  return formatCurrency(total, locale);\n}\n'; } > "$QP/src/svc.ts"
  printf 'export function route(request, response) {\n  log(request);\n  legacyHandler(request, response);\n}\n' > "$QP/src/old.ts"
  printf 'function main() {\r\n  return computeTotal(order, taxRate);\r\n}\r\n' > "$QP/src/crlf.ts"
  printf 'export const alpha = 1;\n' > "$QP/a/dup.ts"; printf 'export const beta = 2;\n' > "$QP/b/dup.ts"
  git -C "$QP" init -q && git -C "$QP" config user.email t@t.t && git -C "$QP" config user.name t
  git -C "$QP" add src a b >/dev/null 2>&1 && git -C "$QP" commit -qm init
  printf 'export function route(request, response) {\n  log(request);\n  modern(request);\n}\n' > "$QP/src/old.ts"
  printf 'export const fresh = makeWidget("blue");\n' > "$QP/src/new.ts"
  printf 'export const staged = makeWidget("green");\n' > "$QP/src/staged.ts"; git -C "$QP" add src/staged.ts
  { for i in $(seq 1 24); do printf '// line %s\n' "$i"; done; printf 'return formatCurrency(total, locale);\n'; } > "$QP/src/far.ts"
  printf 'PNG\000\001binary' > "$QP/src/logo.png"
  printf 'const msg = `no items for ${data.user}`;\n' > "$QP/src/tpl.ts"
  mkdir -p "$QP/docs"; printf '# Finding format\n\nEach finding ends with a quote field.\n' > "$QP/docs/format.md"
  mkdir -p "$QP/services/api" "$WS/qhome/notes"
  printf 'name: the whole monorepo\n' > "$QP/config.yml"; printf 'listen_port: 8080 for the api\n' > "$QP/services/api/config.yml"
  printf 'export function parse(input) {\n' > "$QP/src/parse.ts"; printf 'remember the milk\n' > "$WS/qhome/notes/todo.md"
  printf 'module.exports = function util() {};\n' > "$QP/node_modules/pkgq/dist/util.js"
  QUOTE_SUB='quotes text that is not in that file'
  QCLAIMED="$QP/.cc-artifacts/candor/blocked"; QKEY=$(printf '%s' "$WS/quote.jsonl" | cksum | cut -d' ' -f1)
  qpay() { jq -cn --arg tp "$1" --arg cwd "$QP" --argjson a "${2:-false}" '{transcript_path:$tp,cwd:$cwd,stop_hook_active:$a}'; }
  qrun() { { user "review the change"; asst "$2"; } > "$WS/quote.jsonl"; rm -rf "$QP/.cc-artifacts/candor"; gate "$1" "$(qpay "$WS/quote.jsonl")"; }
  qcheck() { # desc  env  message  exp_rc  exp_sub|__NONE__
    local ok=1
    qrun "$2" "$3"
    [ "$rc" = "$4" ] || ok=0
    if [ "$5" != "__NONE__" ]; then printf '%s' "$err" | grep -qF -- "$5" || ok=0; else [ -z "$err" ] || ok=0; fi
    if [ "$ok" -eq 1 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$1"
    else fail=$((fail+1)); printf 'FAIL  %s (rc=%s want %s; stderr=%s)\n' "$1" "$rc" "$4" "$err"; fi
  }

  Q='const total = items.map((x) => x * taxRateForTheRegionOfTheCurrentUser);'
  qcheck "quote: a wrong quote of a tracked file blocks, naming path:line and the first 60 characters" "" \
    "src/svc.ts:5 — high — the sum skips tax — add it — quote: \`$Q\`" 2 "src/svc.ts:5 $QUOTE_SUB: \`${Q:0:60}\`."
  verdict_is "quote: the block says how the quote was read and searched, how to fix it, names the switch, and tells the person why" \
    "$(printf '%s' "$err" | grep -qF 'Fix the quote, or write `was:` for code the change removed.' && printf '%s' "$err" | grep -qF 'CC_CANDOR_GATE=off turns the whole gate off' \
       && printf '%s' "$err" | grep -qF 'Read: the text from `quote: ` to the next backtick (doubled backticks hold one)' \
       && [ "$(printf '%s' "$out" | jq -r .systemMessage)" = "ccm-guard sent the turn back: the reply quotes code that is not in the file it cites." ]; echo $?)"
  qcheck "quote: the right quote passes" "" \
    'src/svc.ts:5 — high — the sum skips tax — add it — quote: `const total = items.reduce((a, b) => a + b, 0);`' 0 "__NONE__"
  qcheck "quote: text 20 lines from the cited line of an untracked file passes (whole file)" "" 'src/far.ts:5 — quote: `return formatCurrency(total, locale);`' 0 "__NONE__"
  qcheck "quote: a binary file is undecidable, never judged" "" 'src/logo.png:1 — quote: `this text is not in the image`' 0 "__NONE__"
  qcheck "quote: a word ending in quote: is not the marker" "" 'src/svc.ts:5 — misquote: `const total = items.map(Number);`' 0 "__NONE__"
  qcheck "quote: changed whitespace passes" "" 'src/svc.ts:5 — quote: `const   total=items.reduce( (a,b)=>a+b, 0 );`' 0 "__NONE__"
  qcheck "quote: a CRLF file passes" "" 'src/crlf.ts:2 — quote: `return computeTotal(order, taxRate);`' 0 "__NONE__"
  qcheck "quote: one quote over two wrapped file lines passes" "" 'src/svc.ts:3 — quote: `if (user.isActive && user.hasRole("admin")) {`' 0 "__NONE__"
  qcheck "quote: a … cut whose parts are in the file passes" "" 'src/svc.ts:5 — quote: `const total = items.reduce(…, 0);`' 0 "__NONE__"
  qcheck "quote: a … cut whose first part is not in the file blocks" "" 'src/svc.ts:5 — quote: `const total = items.filter(…, 0);`' 2 "$QUOTE_SUB"
  qcheck "quote: under 8 non-space characters is not judged" "" 'src/svc.ts:5 — quote: `x = 9;`' 0 "__NONE__"
  qcheck "quote: a + line copied from the patch passes" "" 'src/svc.ts:5 — quote: `+  const total = items.reduce((a, b) => a + b, 0);`' 0 "__NONE__"
  qcheck "quote: a was: quote of removed code is not checked" "" \
    'src/svc.ts:2 — high — the guard is gone — restore it — was: `if (items.length === 0) return cachedTotalForEmptyCart;`' 0 "__NONE__"
  qcheck "quote: the same absent text marked quote: blocks" "" \
    'src/svc.ts:2 — high — the guard is gone — restore it — quote: `if (items.length === 0) return cachedTotalForEmptyCart;`' 2 "$QUOTE_SUB"
  qcheck "quote: text only in HEAD's copy of a file changed since passes" "" 'src/old.ts:3 — quote: `legacyHandler(request, response);`' 0 "__NONE__"
  qcheck "quote: text in neither the working nor the HEAD copy blocks" "" 'src/old.ts:3 — quote: `modernHandler(request, response, next);`' 2 "src/old.ts:3 $QUOTE_SUB"
  qcheck "quote: a wrong quote of an untracked file blocks" "" 'src/new.ts:1 — quote: `export const stale = makeWidget("red");`' 2 "src/new.ts:1 $QUOTE_SUB"
  qcheck "quote: the right quote of an untracked file passes" "" 'src/new.ts:1 — quote: `export const fresh = makeWidget("blue");`' 0 "__NONE__"
  qcheck "quote: a file staged but never committed has no HEAD copy to compare, not judged" "" \
    'src/staged.ts:1 — quote: `export const stale = makeWidget("red");`' 0 "__NONE__"
  qcheck "quote: a basename found only under node_modules is not judged" "" 'util.js:1 — quote: `nothing like this lives in util`' 0 "__NONE__"
  qcheck "quote: the same file by its full path is judged and blocks" "" \
    "$QP/node_modules/pkgq/dist/util.js:1 — quote: \`nothing like this lives in util\`" 2 "$QUOTE_SUB"
  qcheck "quote: a path ending in an ambiguous basename is not judged" "" 'lib/dup.ts:1 — quote: `export const gamma = 3;`' 0 "__NONE__"
  qcheck "quote: a path two files end in is not judged" "" 'dup.ts:1 — quote: `export const gamma = 3;`' 0 "__NONE__"
  qcheck "quote: the one file a full path names is judged and blocks" "" 'a/dup.ts:1 — quote: `export const gamma = 3;`' 2 "a/dup.ts:1 $QUOTE_SUB"
  qcheck "quote: a quote inside a fenced block is not checked" "" \
    $'An example finding:\n```\nsrc/svc.ts:5 — quote: `const total = items.map(Number);`\n```' 0 "__NONE__"
  qcheck "quote: the same line outside the fence blocks" "" 'src/svc.ts:5 — quote: `const total = items.map(Number);`' 2 "$QUOTE_SUB"
  qcheck "quote: a quote with no path:line before it on its line is not checked" "" \
    $'The service file has quote: `const total = items.map(Number);`\nquote: `const total = items.map(Number);` sits at src/svc.ts:5' 0 "__NONE__"
  qcheck "quote: a quote checked beside a second file:line holding it passes" "" \
    'src/new.ts:1 and src/svc.ts:5 — quote: `const total = items.reduce((a, b) => a + b, 0);`' 0 "__NONE__"
  qrun "CC_CANDOR_GATE=warn" 'src/svc.ts:5 — quote: `const total = items.map(Number);`'
  warn_is "quote: warn mode shows the report on screen and does not block" "$QUOTE_SUB"
  qcheck "quote: off mode is silent" "CC_CANDOR_GATE=off" 'src/svc.ts:5 — quote: `const total = items.map(Number);`' 0 "__NONE__"
  qcheck "quote: the last quote: span on a line is the one judged (right)" "" \
    'src/svc.ts:5 — high — the comment reads quote: `nothing like this anywhere at all` — fix — quote: `const total = items.reduce((a, b) => a + b, 0);`' 0 "__NONE__"
  qcheck "quote: the last quote: span on a line is the one judged (wrong)" "" \
    'src/svc.ts:5 — high — the comment reads quote: `const total = items.reduce((a, b) => a + b, 0);` — fix — quote: `nothing like this anywhere at all`' 2 "$QUOTE_SUB"
  qcheck "quote: a quote: named inside a code span is not the marker" "" 'docs/format.md:3 now documents the `quote:` field, then the `was:` field' 0 "__NONE__"
  qcheck "quote: the same file with a real marker and absent text blocks" "" 'docs/format.md:3 — quote: `Each finding ends with a was field.`' 2 "$QUOTE_SUB"
  qcheck "quote: a doubled-backtick span holding a backtick, right, passes" "" 'src/tpl.ts:1 — quote: ``const msg = `no items for ${data.user}`;``' 0 "__NONE__"
  qcheck "quote: a doubled-backtick span holding a backtick, wrong, blocks" "" 'src/tpl.ts:1 — quote: ``const msg = `no orders for ${data.user}`;``' 2 "$QUOTE_SUB"
  qcheck "quote: a single span cut at a backslash-escaped backtick judges the text before it" "" \
    'src/tpl.ts:1 — high — x — quote: `const msg = \`no items for ${data.user}\`;`' 0 "__NONE__"
  qcheck "quote: the same cut whose text before it is wrong blocks" "" 'src/tpl.ts:1 — quote: `const note = \`no items\`;`' 2 "$QUOTE_SUB"
  qcheck "quote: a bare path a second file also ends in is not judged against the root's copy" "" \
    'config.yml:1 — quote: `listen_port: 8080 for the api`' 0 "__NONE__"
  qcheck "quote: the full path of that second file is judged and blocks" "" \
    'services/api/config.yml:1 — quote: `listen_port: 9999 for nothing at all`' 2 "services/api/config.yml:1 $QUOTE_SUB"
  qcheck "quote: an absolute path that resolves only by basename to another file is not judged" "" \
    '/tmp/cc-nowhere-scratch/parse.ts:1 — quote: `export function parseAll(input, options) {`' 0 "__NONE__"
  qcheck "quote: the absolute path of the file itself is judged and blocks" "" \
    "$QP/src/parse.ts:1 — quote: \`export function parseAll(input, options) {\`" 2 "$QUOTE_SUB"
  qcheck "quote: a ~/ path that resolves only by basename to another file is not judged" "HOME=$WS/qhome" \
    '~/elsewhere/parse.ts:1 — quote: `export function parseAll(input, options) {`' 0 "__NONE__"
  qcheck "quote: a ~/ path naming a real file is judged and blocks" "HOME=$WS/qhome" \
    '~/notes/todo.md:1 — quote: `buy bread at the corner shop`' 2 "$QUOTE_SUB"
  qcheck "quote: a 4-backtick fence holding a 3-backtick example is not checked" "" \
    $'````md\n```\nsrc/svc.ts:5 — quote: `const total = items.map(Number);`\n```\n~~~\nsrc/svc.ts:5 — quote: `const total = items.map(Number);`\n````' 0 "__NONE__"
  qcheck "quote: after that fence closes, the same line blocks" "" \
    $'````md\n```\n````\nsrc/svc.ts:5 — quote: `const total = items.map(Number);`' 2 "$QUOTE_SUB"

  # Tool output in the transcript tail: a quote read there (a diff, a PR not checked out) is not invented.
  # Through stdin: one exec argument is capped at 128 KiB on Linux.
  tres_text() { printf '%s' "$1" | jq -Rsc '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t1",content:.}]}}'; }
  tres_read() { printf '%s' "$1" | jq -Rsc '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t2",content:[{type:"text",text:.}]}]}}'; }
  qtool() { # desc  tool-result-line  message  exp_rc
    { user "review the PR"; tools Bash; printf '%s\n' "$2"; asst "$3"; } > "$WS/quote.jsonl"
    rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qpay "$WS/quote.jsonl")"
    verdict_is "$1" "$([ "$rc" = "$4" ] && { [ "$4" = 2 ] && printf '%s' "$err" | grep -qF "$QUOTE_SUB" || { [ "$4" = 0 ] && [ -z "$err" ]; }; }; echo $?)"
  }
  PRDIFF=$'diff --git a/src/svc.ts b/src/svc.ts\n@@ -5 +5 @@\n-  const total = items.reduce((a, b) => a + b, 0);\n+  return a && b && featureFlagEnabledForTheTenant();'
  qtool "quote: text in neither copy but in a tool result (a PR diff not checked out) passes" "$(tres_text "$PRDIFF")" \
    'src/svc.ts:5 — high — x — y — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qtool "quote: a made-up quote beside the same diff still blocks" "$(tres_text "$PRDIFF")" \
    'src/svc.ts:5 — high — x — y — quote: `return a || featureFlagDisabledForEveryone();`' 2
  qtool "quote: a quote over two lines of Read output, line numbers dropped, passes" \
    "$(tres_read $'1\tfunction legacy() {\n2\t  return oldTotal(order,\n3\t    taxRate);\n4\t}')" 'src/svc.ts:5 — quote: `return oldTotal(order, taxRate);`' 0
  qtool "quote: assistant text is not tool output: a quote the model wrote earlier still blocks" "$(asst 'I think it reads return oldTotal(order, taxRate); there.')" \
    'src/svc.ts:5 — quote: `return oldTotal(order, taxRate);`' 2
  qtool "quote: a hunk the user pasted into a turn counts as read text, the quote passes" "$(user "Review this hunk from PR 42:
$PRDIFF")" 'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qtool "quote: hook feedback echoing the text does not count, it blocks" \
    "$(user 'Stop hook feedback:
Some hook said: return a && b && featureFlagEnabledForTheTenant();')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: a harness reminder inside a user turn does not count, it blocks" \
    "$(user 'Looks good.<system-reminder>
return a && b && featureFlagEnabledForTheTenant();
</system-reminder>')" 'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: a compaction summary (model-written) does not count, it blocks" \
    "$(jq -cn '{type:"user",isCompactSummary:true,message:{content:"Earlier: return a && b && featureFlagEnabledForTheTenant();"}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: a tool-use error echoing the text does not count, it blocks" \
    "$(jq -cn '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t3",is_error:true,content:"<tool_use_error>String to replace not found in file.\nString: return a && b && featureFlagEnabledForTheTenant();</tool_use_error>"}]}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: a command that exited non-zero still showed its output (a diff), the quote passes" \
    "$(jq -cn --arg d "$PRDIFF" '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t3",is_error:true,content:("Exit code 1\n" + $d)}]}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qtool "quote: a pasted-back made-up finding (a user line with a quote: mark) does not count, it blocks" \
    "$(user 'Are you sure about this one? src/svc.ts:5 — high — quote: `return a || featureFlagDisabledForEveryone();`')" \
    'src/svc.ts:5 — high — x — y — quote: `return a || featureFlagDisabledForEveryone();`' 2
  qtool "quote: a user turn given as text blocks (array form) counts, the quote passes" \
    "$(jq -cn --arg d "$PRDIFF" '{type:"user",message:{content:[{type:"text",text:("Check this hunk:\n" + $d)}]}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qtool "quote: a loaded skill body (isMeta, array form) does not count, it blocks" \
    "$(jq -cn --arg d "$PRDIFF" '{type:"user",isMeta:true,message:{content:[{type:"text",text:("Base directory for this skill: /x/skills/y\n\nExample:\n" + $d)}]}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: a slash-command body (isMeta after the command) does not count, it blocks" \
    "$(user '<command-message>x:review</command-message>
<command-name>/x:review</command-name>'; jq -cn --arg d "$PRDIFF" '{type:"user",isMeta:true,message:{content:("# /x:review\n\nExample:\n" + $d)}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: a coordinator message (isMeta, not a skill or command body) counts, the quote passes" \
    "$(jq -cn --arg d "$PRDIFF" '{type:"user",isMeta:true,message:{content:("The coordinator sent a message while you were working:\nThe PR hunk:\n" + $d)}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  NOTE_HEAD=$'[SYSTEM NOTIFICATION - NOT USER INPUT]\n<task-notification>\n<task-id>a1</task-id>\n<status>completed</status>\n'
  qtool "quote: a background agent's <result> in its notification counts, the relayed quote passes" \
    "$(jq -cn --arg t "${NOTE_HEAD}<result>src/svc.ts:5 — high — x — y — quote: \`return a && b && featureFlagEnabledForTheTenant();\`</result>
</task-notification>" '{type:"user",isMeta:true,message:{content:$t}}')" \
    'src/svc.ts:5 — high — x — y — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qtool "quote: the same notification's wrapper (summary) does not count, it blocks" \
    "$(jq -cn --arg t "${NOTE_HEAD}<summary>return a && b && featureFlagEnabledForTheTenant();</summary>
</task-notification>" '{type:"user",isMeta:true,message:{content:$t}}')" \
    'src/svc.ts:5 — high — x — y — quote: `return a && b && featureFlagEnabledForTheTenant();`' 2
  qtool "quote: an honest quote typed without the spaces of the only copy, a tool result, passes" \
    "$(tres_text '+  if (account.isOwner && account.hasScope("billing")) {')" 'src/svc.ts:5 — quote: `if(account.isOwner&&account.hasScope("billing")){`' 0
  qtool "quote: a NUL in the output does not make every quote pass, a made-up one beside it blocks" \
    "$(jq -cn '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t4",content:"PNG\u0000featureFlagDisabledForEveryone()"}]}}')" \
    'src/svc.ts:5 — quote: `featureFlagDisabledForEveryone() && legacyPathStillOn`' 2
  qtool "quote: output holding a NUL and the true text still counts, the quote passes" \
    "$(jq -cn '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t5",content:"PNG\u0000\n+  return a && b && featureFlagEnabledForTheTenant();"}]}}')" \
    'src/svc.ts:5 — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qtool "quote: output text typed back with other spacing in its longest run still counts, the quote passes" \
    "$(tres_text '+  return computeTotal(order, taxRate);')" 'src/svc.ts:5 — quote: `return computeTotal(order,taxRate);`' 0
  qcheck "quote: a quote: inside a longer code span is not the marker" "" \
    'docs/format.md:3 — the line is now ``path:line — severity — problem — fix — quote: `<verbatim excerpt>` ``.' 0 "__NONE__"
  # The whole loaded tail is searched, not its last 1 MiB: a PR diff read before 1.4 MB of other output still counts.
  READS=$(seq 1 4000 | awk '{ printf "%d\tconst filler_%d = compute(%d);\n", $1, $1, $1 }')
  { user "/ccm-code:review feature"; tools Bash; tres_text "$PRDIFF"
    for i in 1 2 3 4 5 6 7 8 9 10; do tools Read; tres_text "$READS"; done; } > "$WS/bigtail.jsonl"
  qbig() { cp "$WS/bigtail.jsonl" "$WS/quote.jsonl"; asst "$2" >> "$WS/quote.jsonl"; rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qpay "$WS/quote.jsonl")"
    verdict_is "$1 ($(wc -c < "$WS/quote.jsonl") bytes)" "$([ "$rc" = "$3" ]; echo $?)"; }
  qbig "quote: a PR diff read before 1.4 MB of later output still counts, the quote passes" \
    'src/svc.ts:5 — high — x — y — quote: `return a && b && featureFlagEnabledForTheTenant();`' 0
  qbig "quote: a made-up quote in the same transcript blocks" 'src/svc.ts:5 — high — x — y — quote: `return a || featureFlagDisabledForEveryone();`' 2
  qbig "quote: a made-up quote whose other words fill the session (const, compute) still blocks" \
    'src/svc.ts:5 — high — x — y — quote: `const total = computeInventedTotal(order);`' 2

  # The skip token: the clause stands down only on the continuation of its own block, even when the new text still misquotes.
  qrun "" 'src/svc.ts:5 — quote: `const total = items.map(Number);`'
  verdict_is "quote: a block records the quote clause as the one that blocked" "$([ "$rc" = 2 ] && [ "$(cat "$QCLAIMED" 2>/dev/null)" = "$QKEY quote" ]; echo $?)"
  { user "review the change"; asst 'src/svc.ts:5 — quote: `const total = items.map(String);`'; } > "$WS/quote.jsonl"
  gate "" "$(qpay "$WS/quote.jsonl" true)"
  verdict_is "quote: its own continuation passes and clears the record" "$([ "$rc" = 0 ] && [ ! -e "$QCLAIMED" ]; echo $?)"
  rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qpay "$WS/quote.jsonl" true)"
  verdict_is "quote: another hook's continuation still blocks" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$QUOTE_SUB"; echo $?)"
  { user "review the change"; asst 'src/ghost.ts:3 — quote: `nothing like this lives anywhere`'; } > "$WS/quote.jsonl"
  rm -rf "$QP/.cc-artifacts/candor"; mkdir -p "$QP/.cc-artifacts/candor"; printf '%s citation\n' "$QKEY" > "$QCLAIMED"
  gate "" "$(qpay "$WS/quote.jsonl" true)"
  verdict_is "quote: on the citation clause's continuation, a file found nowhere is not judged" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"

  qsub() { jq -cn --arg tp "$WS/qparent.jsonl" --arg atp "$WS/agent.jsonl" --arg m "$1" --arg cwd "$QP" --argjson a "${2:-false}" \
    '{hook_event_name:"SubagentStop",transcript_path:$tp,agent_transcript_path:$atp,agent_id:"q6agent",agent_type:"ccm-code:code-reviewer",last_assistant_message:$m,cwd:$cwd,stop_hook_active:$a}'; }
  { user "main thread prompt"; } > "$WS/qparent.jsonl"
  { user "review"; asst "placeholder"; } > "$WS/agent.jsonl"
  rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qsub 'src/svc.ts:5 — high — x — y — quote: `const total = items.map(Number);`')"
  verdict_is "quote: a subagent's wrong quote blocks and asks for the COMPLETE report" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "This report quotes code" && printf '%s' "$err" | grep -qF 're-send your COMPLETE report'; echo $?)"
  rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qsub 'src/svc.ts:5 — high — x — y — quote: `const total = items.reduce((a, b) => a + b, 0);`')"
  verdict_is "quote: a subagent's right quote passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  { user "review"; tools Bash; tres_text "$PRDIFF"; asst "placeholder"; } > "$WS/agent.jsonl"
  rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qsub 'src/svc.ts:5 — high — x — y — quote: `return a && b && featureFlagEnabledForTheTenant();`')"
  verdict_is "quote: a subagent's quote found in its own transcript's tool output passes" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
  { user "review"; asst "placeholder"; } > "$WS/agent.jsonl"; { user "main thread prompt"; tools Bash; tres_text "$PRDIFF"; } > "$WS/qparent.jsonl"
  rm -rf "$QP/.cc-artifacts/candor"; gate "" "$(qsub 'src/svc.ts:5 — high — x — y — quote: `return a && b && featureFlagEnabledForTheTenant();`')"
  verdict_is "quote: the parent's tool output does not excuse a subagent's quote" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$QUOTE_SUB"; echo $?)"
  { user "main thread prompt"; } > "$WS/qparent.jsonl"

  # Loop guard: a report clauses 1 and 6 both fire on, re-sent unchanged on each continuation, blocks once per clause, citation first.
  LOOPMSG=$'src/ghost_zz.ts:3 — high — a — b\nsrc/svc.ts:2 — high — x — y — quote: `if (items.length === 0) return cachedTotalForEmptyCart;`'
  loop_seq() { # <payload builder: sub|stop> <message> -> c, q or . per stop, five stops
    local i a s=""
    rm -rf "$QP/.cc-artifacts/candor"
    for i in 1 2 3 4 5; do
      a=false; [ "$i" -gt 1 ] && a=true
      if [ "$1" = sub ]; then gate "" "$(qsub "$2" "$a")"
      else { user "review the change"; asst "$2"; } > "$WS/quote.jsonl"; gate "" "$(qpay "$WS/quote.jsonl" "$a")"; fi
      if [ "$rc" = 2 ]; then case "$err" in *"cites a location"*) s="${s}c" ;; *"quotes code"*) s="${s}q" ;; *) s="${s}?" ;; esac; else s="${s}."; fi
    done
    printf '%s' "$s"
  }
  s=$(loop_seq sub "$LOOPMSG")
  verdict_is "loop: a subagent report both clauses fire on blocks once each, citation first, then passes (got $s)" "$([ "$s" = "cq..." ]; echo $?)"
  s=$(loop_seq stop "$LOOPMSG")
  verdict_is "loop: a Stop message both clauses fire on blocks once each, citation first, then passes (got $s)" "$([ "$s" = "cq..." ]; echo $?)"
  s=$(loop_seq sub 'src/ghost_zz.ts:3 — high — a — b')
  verdict_is "loop: a report only the citation clause fires on blocks once, then passes (got $s)" "$([ "$s" = "c...." ]; echo $?)"

  BIG=""; for i in $(seq 1 200); do BIG="${BIG}src/svc.ts:5 — high — finding $i — fix — quote: \`no such text $i appears in this file\`
"; done
  t0=$(date +%s%N 2>/dev/null); s0=$SECONDS
  qrun "" "$BIG"
  t1=$(date +%s%N 2>/dev/null); el=$((SECONDS - s0)); ms="?"
  case "$t0$t1" in *[!0-9]*) ;; *) ms=$(( (t1 - t0) / 1000000 )) ;; esac
  verdict_is "quote: 200 wrong quotes block in ${ms} ms, listing the first 20 (MAX_QUOTES_CHECKED), well inside the 15 s timeout" \
    "$([ "$rc" = 2 ] && [ "$(printf '%s' "$err" | grep -c "^  - src/svc.ts:5 $QUOTE_SUB")" = 20 ] && [ "$el" -lt 5 ]; echo $?)"
else
  printf 'SKIP  clause 6 quote cases (git not available)\n'
fi

BASE_PATH="$(dirname "$(command -v jq)"):/usr/bin:/bin"

# 0.12.5 (S5): two sessions in one repo; paired payloads differ only in transcript_path and session_id. 9 of these 10 fail on 0.12.4.
ISO="$WS/iso"; mkdir -p "$ISO/src"; printf 'a\n' > "$ISO/src/real.ts"
ISD="$ISO/.cc-artifacts/candor"; ITR="$ISO/.cc-artifacts/task-runner"
TA="$WS/isoA.jsonl"; TB="$WS/isoB.jsonl"
KA=$(printf '%s' "$TA" | cksum | cut -d' ' -f1); KB=$(printf '%s' "$TB" | cksum | cut -d' ' -f1)
ipay() { jq -cn --arg tp "$1" --arg sid "$2" --arg cwd "$ISO" --argjson a "${3:-false}" \
  '{hook_event_name:"Stop",session_id:$sid,transcript_path:$tp,cwd:$cwd,stop_hook_active:$a}'; }
iso_is() { if [ "$2" -eq 0 ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$1"; else fail=$((fail+1)); printf 'FAIL  %s (rc=%s stderr=%s)\n' "$1" "$rc" "$err"; fi; }
{ user "where is the bug"; asst "The bug is at src/ghost.ts:12."; } > "$TA"; cp "$TA" "$TB"

rm -rf "$ISD"; gate "" "$(ipay "$TA" sA)"
gate "" "$(ipay "$TB" sB)"
iso_is "sessions: B's same text still blocks after A's block (the loop bound is per session)" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$CITE_SUB"; echo $?)"
iso_is "sessions: both bounds are on disk, one line each" \
  "$([ "$(grep -c "^$KA citation " "$ISD/last" 2>/dev/null)" = 1 ] && [ "$(grep -c "^$KB citation " "$ISD/last" 2>/dev/null)" = 1 ]; echo $?)"

rm -rf "$ISD"; gate "" "$(ipay "$TA" sA)"
gate "" "$(ipay "$TB" sB true)"
iso_is "sessions: B's continuation does not spend A's which-clause record" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$CITE_SUB"; echo $?)"
gate "" "$(ipay "$TA" sA true)"
iso_is "sessions: A's own continuation releases only A's record" \
  "$([ "$rc" = 0 ] && [ -z "$err" ] && [ "$(cat "$ISD/blocked" 2>/dev/null)" = "$KB citation" ]; echo $?)"

{ user "where is the bug"; asst "The bug is at src/ghost.ts:13."; } > "$TB"
rm -rf "$ISD"; gate "" "$(ipay "$TA" sA)"
gate "" "$(ipay "$TB" sB true)"
iso_is "sessions: B's continuation with its own invented citation still blocks" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'ghost.ts:13'; echo $?)"
rm -rf "$ISD"; gate "" "$(ipay "$TA" sA)"
gate "" "$(ipay "$TB" sB)"
gate "" "$(ipay "$TA" sA)"
iso_is "sessions: B's block of the same clause keeps A's loop bound" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"

if command -v git >/dev/null 2>&1; then
  git -C "$ISO" init -q && git -C "$ISO" config user.email t@t.t && git -C "$ISO" config user.name t
  git -C "$ISO" add -A >/dev/null 2>&1 && git -C "$ISO" commit -qm init
  IHEAD=$(git -C "$ISO" rev-parse HEAD)
  mkdir -p "$ITR"; printf '{"slug":"iso"}' > "$ITR/active-run.json"; touch -t 200001010000 "$ITR/active-run.json"
  { user "run the cards"; asst "Next card is 04."; } > "$TA"; cp "$TA" "$TB"
  rm -rf "$ISD"; gate "" "$(ipay "$TB" sB)"
  gate "" "$(ipay "$TA" sA)"
  iso_is "sessions: B's run block does not spend A's one block at this HEAD" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'has no recorded pass of behavioral-gate.sh'; echo $?)"
  iso_is "sessions: each session's nudge is on disk under its own key" \
    "$([ "$(cat "$ISD/gate-nudge-$KA" 2>/dev/null)" = "$IHEAD" ] && [ "$(cat "$ISD/gate-nudge-$KB" 2>/dev/null)" = "$IHEAD" ] && [ ! -e "$ISD/gate-nudge" ]; echo $?)"
  gate "" "$(ipay "$TA" sA)"
  iso_is "sessions: A's second stop at the HEAD is bounded by A's own nudge" "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF 'has no recorded pass of behavioral-gate.sh'; echo $?)"
  # Inside the registration's second, which bash 3.2 reads -nt to: a nudge written after it bounds the stop, one before it does not.
  if SEC=$(sec_of "$ITR/active-run.json") && pin_ns $((SEC * NSEC + 100000000)) "$ITR/active-run.json" && pin_ns $((SEC * NSEC + 900000000)) "$ISD/gate-nudge-$KA"; then
    rm -f "$ISD"/last* "$ISD"/blocked*; gate "" "$(ipay "$TA" sA)"
    iso_is "sessions: a nudge written after the registration within its second bounds the stop" \
      "$([ "$rc" = 0 ] && printf '%s' "$err" | grep -qF 'has no recorded pass of behavioral-gate.sh'; echo $?)"
    pin_ns $((SEC * NSEC + 900000000)) "$ITR/active-run.json"; pin_ns $((SEC * NSEC + 100000000)) "$ISD/gate-nudge-$KA"
    rm -f "$ISD"/last* "$ISD"/blocked*; gate "" "$(ipay "$TA" sA)"
    iso_is "sessions: a nudge written before the registration within its second does not bound the stop" \
      "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'has no recorded pass of behavioral-gate.sh'; echo $?)"
  else
    printf 'SKIP  same-second nudge cases: no python3, or a filesystem that keeps whole-second mtimes\n'
  fi
  touch -t 200001010000 "$ISD/gate-nudge-$KA" "$ISD/gate-nudge-$KB"; touch -t 200101010000 "$ITR/active-run.json"
  rm -f "$ISD"/last* "$ISD"/blocked*; gate "" "$(ipay "$TA" sA)"
  iso_is "sessions: a nudge older than the registration is swept when another context blocks" \
    "$([ "$rc" = 2 ] && [ ! -e "$ISD/gate-nudge-$KB" ] && [ -e "$ISD/gate-nudge-$KA" ]; echo $?)"
  # Under busybox find (whole seconds), B's nudge written in the registration's second is still B's, not swept.
  printf '%s' "$IHEAD" > "$ISD/gate-nudge-$KB"
  : > "$WS/bbdel"
  if command -v busybox >/dev/null 2>&1 && busybox find "$WS/bbdel" -maxdepth 0 -delete 2>/dev/null && [ ! -e "$WS/bbdel" ] && bash -c '[ "${BASH_VERSINFO[0]}" -ge 5 ]' \
     && SEC=$(sec_of "$ITR/active-run.json") && pin_ns $((SEC * NSEC)) "$ISD/gate-nudge-$KA" \
     && pin_ns $((SEC * NSEC + 100000000)) "$ITR/active-run.json" && pin_ns $((SEC * NSEC + 900000000)) "$ISD/gate-nudge-$KB"; then
    BBF="$WS/bbfind"; mkdir -p "$BBF"; printf '#!/bin/sh\nexec busybox find "$@"\n' > "$BBF/find"; chmod +x "$BBF/find"
    rm -f "$ISD"/last* "$ISD"/blocked*; PATH="$BBF:$PATH" gate "" "$(ipay "$TA" sA)"
    iso_is "sessions: under busybox find a nudge written in the registration's second is not swept" \
      "$([ "$rc" = 2 ] && [ -e "$ISD/gate-nudge-$KB" ]; echo $?)"
  else
    printf 'SKIP  busybox same-second sweep case: no busybox find -delete, bash before 5, or no sub-second mtimes\n'
  fi

  # Run ownership (task-runner 0.56.0 records session_id): only the registering session is held. The four non-owner cases are red on 0.12.6.
  OWN_SUB='has no recorded pass of behavioral-gate.sh'
  osent() { printf '{"slug":"iso"%s}' "$1" > "$ITR/$2"; touch -t 200001010000 "$ITR/$2"; }
  opass() { printf '{"closed_by":"close-run.sh","head":"%s","cards_total":1,"cards_done":1,"cards_parked":0}' "$1" > "$ITR/gate-pass.json"; }
  rm -rf "$ISD"; osent ',"session_id":"sA"' active-run.json
  gate "" "$(ipay "$TB" sB)"
  iso_is "owner: another session's stop passes silently, with no delete line and no nudge" \
    "$([ "$rc" = 0 ] && [ -z "$err" ] && [ -z "$out" ] && ! ls "$ISD"/gate-nudge* >/dev/null 2>&1; echo $?)"
  gate "" "$(ipay "$TA" sA)"
  iso_is "owner: the registering session is still held once at this HEAD" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$OWN_SUB" && [ "$(cat "$ISD/gate-nudge-$KA" 2>/dev/null)" = "$IHEAD" ]; echo $?)"
  rm -f "$ISD"/gate-nudge*
  gate "" "$(jq -cn --arg tp "$TB" --arg cwd "$ISO" '{hook_event_name:"Stop",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}')"
  iso_is "owner neighbour: a payload with no session_id cannot be told apart, so it is held" "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$OWN_SUB"; echo $?)"
  rm -f "$ISD"/gate-nudge*; osent '' active-run.json
  gate "" "$(ipay "$TB" sB)"
  iso_is "owner neighbour: a run naming no session (before 0.56.0) holds any session, run-file line included" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'register-run.sh replaces .cc-artifacts/task-runner/active-run.json'; echo $?)"
  rm -f "$ISD"/gate-nudge* "$ITR/active-run.json"; osent ',"session_id":"sA"' closed-run.json; opass "$IHEAD"
  gate "" "$(ipay "$TB" sB)"
  iso_is "owner: another session's clean stop does not retire the owner's closed-run.json" \
    "$([ "$rc" = 0 ] && [ -z "$err" ] && [ -f "$ITR/closed-run.json" ]; echo $?)"
  gate "" "$(ipay "$TA" sA)"
  iso_is "owner: the owner's clean stop retires it" "$([ "$rc" = 0 ] && [ -z "$err" ] && [ ! -e "$ITR/closed-run.json" ]; echo $?)"
  osent ',"session_id":"sA"' closed-run.json; opass 0123456789abcdef0123456789abcdef01234567
  gate "" "$(ipay "$TB" sB)"
  iso_is "owner: nor does another session's stop once HEAD moved past the gate pass" "$([ "$rc" = 0 ] && [ -f "$ITR/closed-run.json" ]; echo $?)"
  rm -f "$ITR/closed-run.json" "$ITR/gate-pass.json"
  printf '{"slug":"iso","branch":"elsewhere","session_id":"sA"}' > "$ITR/active-run.json"
  gate "" "$(ipay "$TB" sB)"
  iso_is "owner: on another branch, another session is not told to delete the owner's run" \
    "$([ "$rc" = 0 ] && ! printf '%s' "$err" | grep -qF 'delete .cc-artifacts/task-runner'; echo $?)"
  gate "" "$(ipay "$TA" sA)"
  iso_is "owner: the owner on another branch is shown the not-checked-here line" "$([ "$rc" = 0 ] && sysmsg | grep -qF 'so it is not checked here'; echo $?)"
  iso_is "owner: the not-checked-here line names register-run.sh, never a file to delete" \
    "$([ "$rc" = 0 ] && sysmsg | grep -qF 'register-run.sh replaces it' && ! sysmsg | grep -qiF 'delete'; echo $?)"
  gate "" "$(ipay "$TA" sA)"
  iso_is "owner: the not-checked-here line shows once per context and branch" "$([ "$rc" = 0 ] && [ -z "$out" ]; echo $?)"
  { user "where is the bug"; asst "The bug is at src/ghost.ts:12."; } > "$WS/isoC.jsonl"; rm -rf "$ISD"
  gate "" "$(ipay "$WS/isoC.jsonl" sA)"
  iso_is "owner: on another branch, a citation block's reason does not carry the run's branch note; its line for the person does" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "$CITE_SUB" && ! printf '%s' "$out" | jq -r .reason | grep -qF 'registered on branch' && sysmsg | grep -qF 'registered on branch'; echo $?)"
  rm -f "$ITR/active-run.json"
else
  printf 'SKIP  session-isolation nudge cases (git not available)\n'
fi

# 0.13.0: a run task-runner registered under .claude/task-runner/ before 2026-11-14 is read there while .cc-artifacts/task-runner/
#   does not exist; the nudge lands in .cc-artifacts/candor/ and the old dir is left byte-identical. Once the new dir exists it is the
#   run's only home, so a stale old sentinel stops counting.
if command -v git >/dev/null 2>&1; then
  LG="$WS/legacy"; mkdir -p "$LG/.claude/task-runner"
  git -C "$LG" init -q && git -C "$LG" config user.email t@t.t && git -C "$LG" config user.name t && git -C "$LG" commit -q --allow-empty -m init
  printf '{"slug":"old","session_id":"sL"}' > "$LG/.claude/task-runner/active-run.json"; touch -t 200001010000 "$LG/.claude/task-runner/active-run.json"
  TL="$WS/legacy.jsonl"; { user "run the cards"; asst "Next card is 04."; } > "$TL"
  KL=$(printf '%s' "$TL" | cksum | cut -d' ' -f1)
  lold() { (cd "$LG/.claude" && find . | sort && find . -type f | sort | xargs cksum); }
  before=$(lold)
  gate "" "$(jq -cn --arg tp "$TL" --arg cwd "$LG" '{hook_event_name:"Stop",session_id:"sL",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}')"
  iso_is "legacy run: a run only under .claude/task-runner/ is read and named there" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'has no recorded pass of behavioral-gate.sh' && printf '%s' "$err" | grep -qF 'register-run.sh replaces .claude/task-runner/active-run.json'; echo $?)"
  iso_is "legacy run: the nudge lands in .cc-artifacts/candor/, the old dir is untouched and no new run dir is made" \
    "$([ -f "$LG/.cc-artifacts/candor/gate-nudge-$KL" ] && [ "$(lold)" = "$before" ] && [ ! -e "$LG/.cc-artifacts/task-runner" ]; echo $?)"
  mkdir -p "$LG/.cc-artifacts/task-runner"; cp -p "$LG/.claude/task-runner/active-run.json" "$LG/.cc-artifacts/task-runner/"; rm -rf "$LG/.cc-artifacts/candor"
  gate "" "$(jq -cn --arg tp "$TL" --arg cwd "$LG" '{hook_event_name:"Stop",session_id:"sL",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}')"
  iso_is "legacy run: once copied, the run is read and named under .cc-artifacts/task-runner/" \
    "$([ "$rc" = 2 ] && printf '%s' "$err" | grep -qF 'register-run.sh replaces .cc-artifacts/task-runner/active-run.json'; echo $?)"
  rm -f "$LG/.cc-artifacts/task-runner/active-run.json"; rm -rf "$LG/.cc-artifacts/candor"
  gate "" "$(jq -cn --arg tp "$TL" --arg cwd "$LG" '{hook_event_name:"Stop",session_id:"sL",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}')"
  iso_is "legacy run: with .cc-artifacts/task-runner/ present, a stale old sentinel is not a live run" "$([ "$rc" = 0 ] && [ -z "$err" ]; echo $?)"
else
  printf 'SKIP  legacy run cases (git not available)\n'
fi

# 0.12.5: the marker lock. Session A holds .lock having read `last`/`blocked` before B; A writes its rewrite once B waits on the
#   lock (a sleep shim flags it) or once B's write landed without waiting. Red on b80faf31 either way, no timing race.
LK="$WS/lk"; mkdir -p "$LK" "$WS/lockbin"; LKS="$LK/.cc-artifacts/candor"; LKF="$LKS/.lock"; LFLAG="$WS/lockwait"
printf '#!/bin/sh\n: > "$LOCK_WAIT_FLAG"\nexec %s "$@"\n' "$(command -v sleep)" > "$WS/lockbin/sleep"; chmod +x "$WS/lockbin/sleep"
LENV="PATH=$WS/lockbin:$BASE_PATH LOCK_WAIT_FLAG=$LFLAG"
lpay() { jq -cn --arg tp "$TB" --arg cwd "$LK" --argjson a "${1:-false}" '{hook_event_name:"Stop",session_id:"sB",transcript_path:$tp,cwd:$cwd,stop_hook_active:$a}'; }
lhas() { [ "$(grep -c "^$1 " "$2" 2>/dev/null)" = 1 ]; }
# lsession_a <B-wrote test> <last-or-empty> <blocked>: A's rewrite, once B waits on the lock or B's write has landed (5 s cap).
lsession_a() {
  local i=0
  while [ "$i" -lt 500 ] && [ ! -e "$LFLAG" ] && ! eval "$1"; do sleep 0.01; i=$((i + 1)); done
  [ -z "$2" ] || { printf '%s' "$2" > "$LKS/last.A" && mv -f "$LKS/last.A" "$LKS/last"; }
  printf '%s' "$3" > "$LKS/blocked.A" && mv -f "$LKS/blocked.A" "$LKS/blocked"
  rm -f "$LKF"
}
{ user "where is the bug"; asst "The bug is at src/ghost.ts:12."; } > "$TB"

rm -rf "$LKS" "$LFLAG"; mkdir -p "$LKS"; : > "$LKF"
lsession_a 'lhas "$KB" "$LKS/last" && lhas "$KB" "$LKS/blocked"' "$KA citation x
" "$KA citation
" & lpid=$!
gate "$LENV" "$(lpay)"; wait "$lpid"
iso_is "lock: a block keeps the line another session wrote to last and blocked under the lock" \
  "$([ "$rc" = 2 ] && lhas "$KA" "$LKS/last" && lhas "$KB" "$LKS/last" && lhas "$KA" "$LKS/blocked" && lhas "$KB" "$LKS/blocked" && [ ! -e "$LKF" ]; echo $?)"

rm -rf "$LKS" "$LFLAG"; mkdir -p "$LKS"; : > "$LKF"; printf '%s citation\n' "$KB" > "$LKS/blocked"
lsession_a '! lhas "$KB" "$LKS/blocked"' "" "$KB citation
$KA citation
" & lpid=$!
gate "$LENV" "$(lpay true)"; wait "$lpid"
iso_is "lock: a continuation's release is not undone by another session's block" \
  "$([ "$rc" = 0 ] && [ "$(cat "$LKS/blocked" 2>/dev/null)" = "$KA citation" ]; echo $?)"

rm -rf "$LKS"; mkdir -p "$LKS"; : > "$LKF"; touch -t 200001010000 "$LKF"
gate "" "$(lpay)"
iso_is "lock: a stale lock (old mtime) is removed and the block is recorded" \
  "$([ "$rc" = 2 ] && lhas "$KB" "$LKS/last" && lhas "$KB" "$LKS/blocked" && [ ! -e "$LKF" ]; echo $?)"

rm -rf "$LKS"; mkdir -p "$LKS"; : > "$LKF"; ls0=$SECONDS
gate "" "$(lpay)"
iso_is "lock: a live lock never released still lets the gate write within its bound (fail open)" \
  "$([ "$rc" = 2 ] && lhas "$KB" "$LKS/last" && [ -f "$LKF" ] && [ $((SECONDS - ls0)) -lt 5 ]; echo $?)"

# The shims swap in another session's live lock just before whichever command (mv, rm) breaks the stale one.
# Each runs the tool BASE_PATH finds: Claude Code's rm stand-in, first on its PATH, runs the next rm on PATH, which is this shim again.
real() { (PATH=$BASE_PATH; command -v "$1"); }
RACEBIN="$WS/racebin"; mkdir -p "$RACEBIN"
for c in mv rm; do
  cat > "$RACEBIN/$c" <<EOF
#!/bin/sh
for a in "\$@"; do
  if [ "\$a" = "$LKF" ] && [ ! -e "$WS/race.done" ]; then
    : > "$WS/race.done"; $(real rm) -f "$LKF"; printf 'A\n' > "$LKF"
    ( sleep 1; [ "\$(cat "$LKF" 2>/dev/null)" = A ] && echo kept > "$WS/race.out" || echo lost > "$WS/race.out"; $(real rm) -f "$LKF" ) &
  fi
done
exec $(real $c) "\$@"
EOF
  chmod +x "$RACEBIN/$c"
done
rm -rf "$LKS" "$WS/race.done" "$WS/race.out"; mkdir -p "$LKS"; printf 'old\n' > "$LKF"; touch -t 200001010000 "$LKF"
gate "PATH=$RACEBIN:$BASE_PATH" "$(lpay)"; sleep 1.5
iso_is "lock: a lock another session took since this gate's look is put back, not deleted, and the block is still recorded" \
  "$([ "$rc" = 2 ] && [ "$(cat "$WS/race.out" 2>/dev/null)" = kept ] && lhas "$KB" "$LKS/last"; echo $?)"
rm -rf "$LKS"; mkdir -p "$LKS"; printf 'other\n' > "$LKF"; touch -t 200001010000 "$LKF"
gate "" "$(lpay)"
iso_is "lock: a stale lock broken by its rename leaves no .stale. file behind" \
  "$([ "$rc" = 2 ] && [ ! -e "$LKF" ] && [ -z "$(ls -A "$LKS" | grep -F .stale.)" ]; echo $?)"

# Real concurrency, so it also catches a lock primitive that is not atomic (uutils mkdir was not); b80faf31 kept both lines of two in 0/20.
LKP="$WS/lkp"; mkdir -p "$LKP"
for i in 1 2 3 4; do { user "where is the bug"; asst "The bug is at src/ghost.ts:12."; } > "$WS/lk$i.jsonl"; done
for i in 1 2 3 4; do jq -cn --arg tp "$WS/lk$i.jsonl" --arg cwd "$LKP" '{hook_event_name:"Stop",session_id:"s",transcript_path:$tp,cwd:$cwd,stop_hook_active:false}' \
  | bash "$HOOK" >/dev/null 2>&1 & done; wait
iso_is "lock: four sessions stopping at once each keep their line in last and blocked" \
  "$([ "$(wc -l < "$LKP/.cc-artifacts/candor/last" 2>/dev/null)" -eq 4 ] && [ "$(wc -l < "$LKP/.cc-artifacts/candor/blocked" 2>/dev/null)" -eq 4 ]; echo $?)"

# Clause 8: a claim to have read or reviewed a whole named set, with members no tool input of the turn names.
readf() { jq -cn --arg p "$1" '{type:"assistant",message:{content:[{type:"tool_use",name:"Read",input:{file_path:$p}}]}}'; }
grepd() { jq -cn --arg p "$1" '{type:"assistant",message:{content:[{type:"tool_use",name:"Grep",input:{pattern:"x",path:$p}}]}}'; }
printf 'b\n' > "$CWD/src/other.ts"
COV_SUB='says it read or reviewed every file in a set it names'
T="$WS/k1.jsonl"; { user "review src"; readf "$CWD/src/real.ts"; tres; asst "I reviewed all 2 files: src/real.ts and src/other.ts. No bugs."; } > "$T"
check "clause 8: one named file never opened blocks, naming it" "" "$T" 2 "src/other.ts"
check_keep "clause 8: the same message re-stop passes (one-shot)" "" "$T" 0 "__NONE__"
T="$WS/k2.jsonl"; { user "review src"; readf "$CWD/src/real.ts"; tres; readf "$CWD/src/other.ts"; tres; asst "I reviewed all 2 files: src/real.ts and src/other.ts. No bugs."; } > "$T"
check "clause 8: every named file read passes" "" "$T" 0 "__NONE__"
T="$WS/k3.jsonl"; { user "review src"; readf "$CWD/src/real.ts"; tres; asst "Reviewed every file in scope (src/real.ts, src/other.ts); not read: src/other.ts, it is generated."; } > "$T"
check "clause 8: naming what was not read passes" "" "$T" 0 "__NONE__"
T="$WS/k4.jsonl"; { user "review"; asst "I reviewed all the files and found nothing."; } > "$T"
check "clause 8: a claim naming no path stands down" "" "$T" 0 "__NONE__"
T="$WS/k5.jsonl"; { user "where"; asst "The guard lives in src/other.ts; see also src/real.ts."; } > "$T"
check "clause 8: paths with no coverage claim stand down" "" "$T" 0 "__NONE__"
T="$WS/k6.jsonl"; { user "review src"; bashc "cat src/real.ts src/other.ts"; tres; asst "Checked every file: src/real.ts, src/other.ts."; } > "$T"
check "clause 8: a Bash read of each file counts" "" "$T" 0 "__NONE__"
T="$WS/k7.jsonl"; { user "review src"; grepd "$CWD/src"; tres; asst "Audited all files in the set: src/real.ts, src/other.ts."; } > "$T"
check "clause 8: a Grep over their directory counts" "" "$T" 0 "__NONE__"
T="$WS/k8.jsonl"; { user "review"; readf "$CWD/src/real.ts"; tres; asst $'I went through each file:\n- src/real.ts\n- src/other.ts\n\nAll clean.'; } > "$T"
check "clause 8: a bullet list under the claim names the set" "" "$T" 2 "src/other.ts"
T="$WS/k9.jsonl"; { user "review"; readf "$CWD/src/real.ts"; tres; asst $'Plan:\n```\nreviewed all files: src/other.ts\n```\nDone with src/real.ts.'; } > "$T"
check "clause 8: a claim inside a code fence is not read" "" "$T" 0 "__NONE__"
T="$WS/k1.jsonl"
check "clause 8: CC_COVERAGE_GATE=off passes" "CC_COVERAGE_GATE=off" "$T" 0 "__NONE__"
rm -f "$MARKER" "$CLAIMED"; gate "CC_COVERAGE_GATE=warn" "$(payload "$T")"
warn_is "clause 8: CC_COVERAGE_GATE=warn shows the report on screen and passes" "$COV_SUB"
{ user "review src"; asst "placeholder"; } > "$A"
sub_check "clause 8: a subagent report claiming every file read blocks on SubagentStop" "I read all files: src/real.ts, src/other.ts." 2 "$COV_SUB"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
