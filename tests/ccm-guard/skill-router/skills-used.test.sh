#!/usr/bin/env bash
# skills-used.test.sh — runs hooks/skills-used.sh against real-shaped transcripts: Code Mode's virtual Skill and Read calls, stop summaries, meta entries,
#   a queued message, a compaction, a subagent transcript; and checks hooks.json registers it on Stop. Each numbered case names what it asserts.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/scripts/__tests__/skills-used.test.sh
set -u
# A live session may export either; each would decide every case below.
unset CC_SKILLS_USED CLAUDE_PLUGIN_OPTION_CC_SKILLS_USED
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
SR="$ROOT/plugins/skill-router"
HOOK="$SR/hooks/skills-used.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available (hook fails open without it)"; exit 0; }

pass=0; fail=0
WS="$(mktemp -d)"; trap 'rm -rf "$WS"' EXIT
ok()  { pass=$((pass+1)); }
bad() { echo "FAIL $1"; fail=$((fail+1)); }

# --- transcript lines, shaped like 2.1.353's ---------------------------------------
n=0
tick() { n=$((n+1)); T=$(printf '2026-01-01T00:%02d:%02d.000Z' $((n/60)) $((n%60))); }
human() { tick; jq -cn --arg t "$T" --arg c "$1" '{parentUuid:null,isSidechain:false,promptId:"p",type:"user",message:{role:"user",content:$c},uuid:"u",timestamp:$t,origin:{kind:"human"},sessionId:"s"}'; }
skill() { # $1 skill, $2 tool_use id — a virtual call Code Mode records for tools.Skill
  tick; jq -cn --arg t "$T" --arg s "$1" --arg id "$2" '{isSidechain:false,type:"assistant",uuid:"a",timestamp:$t,message:{model:"<synthetic>",role:"assistant",stop_reason:"tool_use",type:"message",content:[{type:"tool_use",id:$id,name:"Skill",input:{skill:$s}}]},isVirtual:true,sessionId:"s"}'; }
skill_api() { # $1 skill, $2 id — a model-issued call, text block first
  tick; jq -cn --arg t "$T" --arg s "$1" --arg id "$2" '{isSidechain:false,type:"assistant",uuid:"a",timestamp:$t,message:{model:"claude-opus-5-5",role:"assistant",type:"message",content:[{type:"text",text:"Loading it."},{type:"tool_use",id:$id,name:"Skill",input:{skill:$s,args:"x"}}]},sessionId:"s"}'; }
readf() { # $1 file_path, $2 id
  tick; jq -cn --arg t "$T" --arg p "$1" --arg id "$2" '{isSidechain:false,type:"assistant",uuid:"a",timestamp:$t,message:{model:"<synthetic>",role:"assistant",type:"message",content:[{type:"tool_use",id:$id,name:"Read",input:{file_path:$p}}]},isVirtual:true,sessionId:"s"}'; }
result() { # $1 id, $2 true|false is_error
  tick; jq -cn --arg t "$T" --arg id "$1" --argjson e "$2" '{isSidechain:false,type:"user",message:{role:"user",content:[{type:"tool_result",tool_use_id:$id,content:(if $e then "Unknown skill: x" else "Launching skill" end),is_error:$e}]},uuid:"r",timestamp:$t,toolUseResult:{success:($e|not)},sessionId:"s"}'; }
say() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"assistant",uuid:"a",timestamp:$t,message:{role:"assistant",type:"message",content:[{type:"text",text:"Done."}]},sessionId:"s"}'; }
agent_call() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"assistant",uuid:"a",timestamp:$t,message:{role:"assistant",type:"message",content:[{type:"tool_use",id:"toolu_ag",name:"Agent",input:{description:"d",prompt:"p",subagent_type:"general-purpose"}}]},sessionId:"s"}'; }
stopsum() { tick; jq -cn --arg t "$T" '{parentUuid:"x",isSidechain:false,type:"system",subtype:"stop_hook_summary",hookCount:1,hookInfos:[{command:"x",durationMs:20}],hookErrors:[],preventedContinuation:false,stopReason:"",hasOutput:false,level:"suggestion",timestamp:$t,uuid:"y",sessionId:"s"}'; }
skillbody() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"user",isMeta:true,message:{role:"user",content:[{type:"text",text:"Base directory for this skill: /x\n\n# body"}]},uuid:"m",timestamp:$t,sessionId:"s"}'; }
feedback() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"user",isMeta:true,message:{role:"user",content:"Stop hook feedback:\n[ccm-guard] This turn says the work is done, but no command ran after the last edit."},uuid:"f",timestamp:$t,sessionId:"s"}'; }
handback() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"user",isMeta:true,message:{role:"user",content:"Another Claude session sent a message:\n<agent-message from=\"a1\">report</agent-message>"},origin:{kind:"peer"},uuid:"h",timestamp:$t,sessionId:"s"}'; }
queued() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"attachment",attachment:{type:"queued_command",prompt:"also check the footer",isMeta:false},uuid:"q",timestamp:$t,sessionId:"s"}'; }
compacted() { tick; jq -cn --arg t "$T" '{isSidechain:false,type:"user",isCompactSummary:true,isVisibleInTranscriptOnly:true,message:{role:"user",content:"This session is being continued from a previous conversation that ran out of context."},uuid:"c",timestamp:$t,sessionId:"s"}'; }
sidechain_skill() { tick; jq -cn --arg t "$T" --arg s "$1" '{isSidechain:true,agentId:"a9",type:"assistant",uuid:"a",timestamp:$t,message:{role:"assistant",type:"message",content:[{type:"tool_use",id:"toolu_sc",name:"Skill",input:{skill:$s}}]},sessionId:"s"}'; }

CACHE_TESTING="/home/u/.claude/plugins/cache/mkt/ccm-work/0.20.2/skills/testing-best-practices/SKILL.md"
REPO_GRILL="/home/u/src/cc-marketplace/plugins/ccm-work/skills/grill/SKILL.md"
PROJECT_HOOKS="/home/u/src/cc-marketplace/.claude/skills/authoring-hooks/SKILL.md"
MKT_SLIDES="/home/u/.claude/plugins/marketplaces/mkt/plugins/ccm-design/skills/slides/SKILL.md"

# --- driver ---------------------------------------------------------------------------
RC=0
run() { # transcript_path [env...] — prints hook stdout; RC holds the exit code
  local tp="$1"; shift
  local out
  out=$(jq -cn --arg tp "$tp" '{session_id:"s",transcript_path:$tp,cwd:"/tmp",permission_mode:"default",hook_event_name:"Stop",stop_hook_active:false}' \
    | env "$@" bash "$HOOK" 2>/dev/null); RC=$?
  printf '%s' "$out"
}
expect() { # case-label transcript expected-line [env...]; expected "" means silent
  local label="$1" tp="$2" want="$3"; shift 3
  local out got
  out=$(run "$tp" "$@"; printf '\t%s' "$RC")
  RC=${out##*$'\t'}; out=${out%$'\t'*}
  got=$(jq -r '.systemMessage // empty' <<<"$out" 2>/dev/null)
  if [ "$RC" -ne 0 ]; then bad "$label: exit $RC"; return; fi
  if [ -z "$want" ]; then
    [ -z "$out" ] && ok || bad "$label: expected silence, got: $out"
  else
    [ "$got" = "$want" ] && ok || bad "$label: expected [$want], got [$out]"
  fi
}

# 0. hooks.json registers the script on Stop with a timeout, and it is executable.
jq -e '.hooks.Stop[]?.hooks[]? | select(.command | contains("hooks/skills-used.sh")) | .timeout' "$SR/hooks/hooks.json" >/dev/null 2>&1 \
  && ok || bad "0 hooks.json has no Stop entry for skills-used.sh with a timeout"
[ -x "$HOOK" ] && ok || bad "0 hook missing or not executable at $HOOK"

# 1. Skill calls this turn: one line, plugin:skill, in load order.
F="$WS/c1.jsonl"
{ human "build the landing page"; skill ccm-design:asset-sourcing repl_1; result repl_1 false
  skill_api ccm-work:grill toolu_2; result toolu_2 false; say; } > "$F"
expect "1 two Skill calls" "$F" "skills used: ccm-design:asset-sourcing, ccm-work:grill"

# 2. A SKILL.md Read maps from its path; a bare built-in skill keeps its name; a references/ read is not a load.
F="$WS/c2.jsonl"
{ human "go"; readf "$CACHE_TESTING" repl_r1; result repl_r1 false; readf "$REPO_GRILL" repl_r2; result repl_r2 false
  readf "$PROJECT_HOOKS" repl_r3; result repl_r3 false; skill code-review repl_s1; result repl_s1 false
  readf "/home/u/src/cc-marketplace/plugins/ccm-work/skills/grill/references/ledger.md" repl_r4; result repl_r4 false
  readf "$MKT_SLIDES" repl_r5; result repl_r5 false; say; } > "$F"
expect "2 path mapping" "$F" "skills used: ccm-work:testing-best-practices, ccm-work:grill, authoring-hooks, code-review, ccm-design:slides"

# 3. The same skill loaded three ways is listed once.
F="$WS/c3.jsonl"
{ human "go"; skill ccm-work:grill repl_1; result repl_1 false; skill ccm-work:grill repl_2; result repl_2 false
  readf "$REPO_GRILL" repl_3; result repl_3 false; say; } > "$F"
expect "3 dedupe" "$F" "skills used: ccm-work:grill"

# 4. A load in a previous turn only: silent, whether that turn ended with a stop or was interrupted.
F="$WS/c4.jsonl"
{ human "first"; skill ccm-work:grill repl_1; result repl_1 false; say; stopsum; human "second"; say; } > "$F"
expect "4a previous turn, stopped" "$F" ""
F="$WS/c4b.jsonl"
{ human "first"; skill ccm-work:grill repl_1; result repl_1 false; human "second, after Esc"; say; } > "$F"
expect "4b previous turn, interrupted" "$F" ""
F="$WS/c4c.jsonl"
{ human "first"; skill ccm-work:grill repl_1; result repl_1 false; say; stopsum; human "second"; skill ccm-work:testing-best-practices repl_2; result repl_2 false; say; } > "$F"
expect "4c only this turn's load" "$F" "skills used: ccm-work:testing-best-practices"

# 5. Subagent loads in this span come from their own transcripts, shown apart; one stamped before the span is left out.
F="$WS/c5.jsonl"; SUB="$WS/c5/subagents"; mkdir -p "$SUB"
{ human "first"; say; stopsum; human "delegate it"; agent_call; } > "$F"
sub_entries() { # agent transcript: one load stamped before any span, then a prompt and two loads stamped now
  jq -cn '{isSidechain:true,agentId:"a1",type:"assistant",timestamp:"2025-12-31T23:00:00.000Z",message:{role:"assistant",content:[{type:"tool_use",id:"repl_o",name:"Skill",input:{skill:"old:skill"}}]}}'
  tick; jq -cn --arg t "$T" '{isSidechain:true,agentId:"a1",type:"user",timestamp:$t,message:{role:"user",content:"[task] do it"},promptId:"p2"}'
  tick; jq -cn --arg t "$T" '{isSidechain:true,agentId:"a1",type:"assistant",timestamp:$t,isVirtual:true,message:{role:"assistant",content:[{type:"tool_use",id:"repl_s",name:"Skill",input:{skill:"ccm-work:testing-best-practices"}}]}}'
  tick; jq -cn --arg t "$T" '{isSidechain:true,agentId:"a1",type:"assistant",timestamp:$t,isVirtual:true,message:{role:"assistant",content:[{type:"tool_use",id:"repl_r",name:"Read",input:{file_path:"/home/u/.claude/plugins/cache/mkt/ccm-code/0.12.0/skills/laravel-best-practices/SKILL.md"}}]}}'
}
sub_entries > "$SUB/agent-a1.jsonl"
printf '{"agentType":"general-purpose"}\n' > "$SUB/agent-a1.meta.json"
say >> "$F"
expect "5a subagent only" "$F" "skills used: none (+ subagents: ccm-work:testing-best-practices, ccm-code:laravel-best-practices)"
F="$WS/c5b.jsonl"; mkdir -p "$WS/c5b/subagents"
{ human "first"; say; stopsum; human "delegate it"; skill ccm-design:craft repl_m; result repl_m false; agent_call; } > "$F"
sub_entries > "$WS/c5b/subagents/agent-a1.jsonl"
say >> "$F"
expect "5b main and subagent" "$F" "skills used: ccm-design:craft (+ subagents: ccm-work:testing-best-practices, ccm-code:laravel-best-practices)"
F="$WS/c5c.jsonl"
{ human "go"; sidechain_skill ccm-code:review; skill ccm-work:testing-best-practices repl_1; result repl_1 false; say; } > "$F"
expect "5c an isSidechain entry in the main file counts as a subagent's" "$F" "skills used: ccm-work:testing-best-practices (+ subagents: ccm-code:review)"
F="$WS/c5d.jsonl"; mkdir -p "$WS/c5d/subagents"
sub_entries > "$WS/c5d/subagents/agent-a1.jsonl"
{ human "first"; say; stopsum; human "next"; say; } > "$F"
expect "5d a subagent that loaded before this span: silent" "$F" ""

# 6. No skill loaded: silent.
F="$WS/c6.jsonl"
{ human "what time is it"; say; } > "$F"
expect "6 no skill" "$F" ""

# 7. Off switches; CC_REMIND does not mute a report; always prints none.
F="$WS/c1.jsonl"
expect "7a CC_SKILLS_USED=off" "$F" "" CC_SKILLS_USED=off
expect "7b /config option false" "$F" "" CLAUDE_PLUGIN_OPTION_CC_SKILLS_USED=false
expect "7c the variable beats the option" "$F" "skills used: ccm-design:asset-sourcing, ccm-work:grill" CC_SKILLS_USED=on CLAUDE_PLUGIN_OPTION_CC_SKILLS_USED=false
expect "7d CC_REMIND=off still reports" "$F" "skills used: ccm-design:asset-sourcing, ccm-work:grill" CC_REMIND=off
expect "7e always, nothing loaded" "$WS/c6.jsonl" "skills used: none" CC_SKILLS_USED=always

# 8. A Skill call or Read that failed loaded nothing.
F="$WS/c8.jsonl"
{ human "go"; skill design repl_1; result repl_1 true; readf "$REPO_GRILL" repl_2; result repl_2 true; skill ccm-work:testing-best-practices repl_3; result repl_3 false; say; } > "$F"
expect "8 failed calls left out" "$F" "skills used: ccm-work:testing-best-practices"

# 9. A stop another hook sent back: the next stop reports only what loaded after it.
F="$WS/c9.jsonl"
{ human "go"; skill ccm-work:grill repl_1; result repl_1 false; say; stopsum; feedback; skill ccm-work:testing-best-practices repl_2; result repl_2 false; say; } > "$F"
expect "9a after a sent-back stop" "$F" "skills used: ccm-work:testing-best-practices"
F="$WS/c9b.jsonl"
{ human "go"; skill ccm-work:grill repl_1; result repl_1 false; say; stopsum; feedback; say; } > "$F"
expect "9b nothing new after a sent-back stop" "$F" ""

# 10. Meta entries, a hand-back, a queued message and a compaction do not start a turn.
F="$WS/c10.jsonl"
{ human "go"; skill ccm-work:grill repl_1; result repl_1 false; skillbody; handback; queued; compacted; skill ccm-work:testing-best-practices repl_2; result repl_2 false; say; } > "$F"
expect "10 mid-turn entries are not prompts" "$F" "skills used: ccm-work:grill, ccm-work:testing-best-practices"

# 11. Fails open: a missing transcript, no transcript_path, a torn last line, no jq.
expect "11a missing transcript" "$WS/nope.jsonl" ""
out=$(printf '{"session_id":"s","hook_event_name":"Stop"}' | bash "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok || bad "11b no transcript_path: rc $rc out [$out]"
F="$WS/c11.jsonl"
{ human "go"; skill ccm-work:testing-best-practices repl_1; result repl_1 false; printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"torn'; } > "$F"
expect "11c a torn last line" "$F" "skills used: ccm-work:testing-best-practices"
mkdir -p "$WS/nojq"
out=$(printf '{}' | env PATH="$WS/nojq" /bin/bash "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok || bad "11d no jq: rc $rc out [$out]"

# 12. A long session: 30,000 earlier lines with a load among them; the hook reads this turn's and stays inside its timeout.
F="$WS/c12.jsonl"
big=$(result toolu_f false)
{ human "first"; skill ccm-work:grill repl_1; result repl_1 false
  i=0; while [ $i -lt 30000 ]; do printf '%s\n' "$big"; i=$((i+1)); done
  say; stopsum; human "second"; skill ccm-work:testing-best-practices repl_2; result repl_2 false; say; } > "$F"
start=$(date +%s)
expect "12 large transcript" "$F" "skills used: ccm-work:testing-best-practices"
el=$(( $(date +%s) - start ))
[ "$el" -le 4 ] && ok || bad "12 took ${el}s against a 5s timeout"

echo "skills-used: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
