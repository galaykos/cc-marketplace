#!/usr/bin/env bash
# Harness for hooks/intake.sh: replays Acme v1's first prompt and first AskUserQuestion batch (verbatim, 2026-12-18) as real payloads.
# Load-bearing: the prompt names the intake set; the batch is sent back once, then noted once; and the neighbours stay silent:
# a bug fix, a dashboard endpoint, a feature inside an existing app, a CI failure naming the site, a re-ask as is, a batch with an audience question, no build prompt, a batch
# that is not the first, a later phase. Tool results never reach jq (a jq shim records its input).
set -u
unset CLAUDE_PROJECT_DIR CC_INTAKE CC_REMIND CLAUDE_PLUGIN_OPTION_CC_INTAKE CLAUDE_PLUGIN_OPTION_CC_REMIND
here=$(cd "$(dirname "$0")" && pwd)
H="$here/../../hooks/intake.sh"
S="$here/../phase-sentinel.sh"
export CLAUDE_PLUGIN_ROOT="$here/../.."

pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export TMPDIR="$T/tmp"; mkdir -p "$TMPDIR" "$T/projects"
R="$T/repo"; mkdir -p "$R"; git -C "$R" init -q; R=$(cd "$R" && pwd)
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }

V1_PROMPT=$(jq -rn '"This is a fresh folder that will be the Website for acme.example our app that we work on at \napp-repo folder, look at milestones to see what type of app it is. we also worked on logo design for it by /design \n\ntheme files for app are at metronic.\n\nWe want to achieve couple of things.\n\n1. Create a unified design for both website and later on to the app itself when we finish\n2. System design / Design language\n\n\nSo lets first talk about the website, keep in mind the app will be at domain app.acme.example so it is separate. we want the website to be built with SSR, and it will be hosted via Cloudflare workers so mainly static. with robots.txt, seo taken into account etc..\n\nLets plan accordingly"')
V1_BATCH=$(jq -c . <<'JSON'
{
 "questions": [
  {
   "question": "Which framework should the acme.example marketing site use (pre-rendered to static HTML, served from Cloudflare Workers)?",
   "header": "Framework",
   "multiSelect": false,
   "options": [
    {
     "label": "Astro (Recommended)",
     "description": "Static by default, zero JS, React islands can reuse ReUI components, MDX content, first-class Cloudflare adapter for the odd dynamic route."
    },
    {
     "label": "React Router v7",
     "description": "Full React app with build-time prerender; closer to the app's mental model but ships more JS per page."
    },
    {
     "label": "Next.js via OpenNext",
     "description": "Familiar ecosystem, but heavier on Workers and more moving parts for a mostly static site."
    }
   ]
  },
  {
   "question": "What should the website's main call-to-action do at launch?",
   "header": "Launch CTA",
   "multiSelect": false,
   "options": [
    {
     "label": "Waitlist / early access",
     "description": "Email capture handled by a Worker endpoint (stored in D1 or sent to the app); signup stays closed."
    },
    {
     "label": "Open sign-up",
     "description": "CTAs link straight to app.acme.example/register; no form backend on the website."
    }
   ]
  },
  {
   "question": "Where should the shared design system (tokens, later shared brand components) live so both website and app use it?",
   "header": "DS home",
   "multiSelect": false,
   "options": [
    {
     "label": "In this repo (Recommended)",
     "description": "packages/tokens in a pnpm workspace here; app-repo consumes it as a git dependency or GitHub Packages module."
    },
    {
     "label": "Separate repo",
     "description": "A dedicated acme-design repo consumed by both; cleaner ownership, one more repo to maintain."
    },
    {
     "label": "Copy into each project",
     "description": "One canonical tokens file copied into both repos (shadcn-style); simplest, but can drift."
    }
   ]
  },
  {
   "question": "Which languages should the website support at launch?",
   "header": "Languages",
   "multiSelect": false,
   "options": [
    {
     "label": "English only (Recommended)",
     "description": "Ship in English; structure routes so i18n with hreflang can be added later."
    },
    {
     "label": "Multi-language from day one",
     "description": "Locale-prefixed routes and hreflang from the start; tell me which languages."
    }
   ]
  }
 ]
}
JSON
)
# v1's batch with its Languages question swapped for the audience question it never asked; it names servers and hosting too.
AUDIENCE_BATCH=$(printf '%s' "$V1_BATCH" | jq -c '.questions[3] = {question:"Who is the primary visitor: developers who already rent VPS servers, or founders who want off platform hosting bills?", header:"Audience", multiSelect:false, options:[{label:"Developers", description:"Already run servers."},{label:"Founders and small teams", description:"Want off platform bills without DevOps."}]}')
FIX_PROMPT='fix the checkout button on the landing page, it throws a TypeError on click'

tx() { printf '%s' "$T/projects/$1.jsonl"; }
# tx_user <session> <text>, tx_ask <session> <tool_use_id> <input>, tx_denied <session> <tool_use_id>: records as the host writes them.
tx_user() {
  jq -cn --arg s "$1" --arg p "$2" --arg c "$R" \
    '{parentUuid:null, isSidechain:false, userType:"external", cwd:$c, sessionId:$s, version:"2.1.353", type:"user",
      message:{role:"user", content:$p}, uuid:"u-1", timestamp:"2026-12-18T17:49:00.000Z"}' >> "$(tx "$1")"
}
tx_ask() {
  jq -cn --arg s "$1" --arg id "$2" --argjson i "$3" --arg c "$R" \
    '{parentUuid:"u-1", isSidechain:false, userType:"external", cwd:$c, sessionId:$s, version:"2.1.353", type:"assistant",
      message:{model:"claude-opus-5-5", id:"msg_1", type:"message", role:"assistant",
               content:[{type:"tool_use", id:$id, name:"AskUserQuestion", input:$i}], stop_reason:"tool_use"},
      uuid:"a-1", timestamp:"2026-12-18T17:52:00.000Z"}' >> "$(tx "$1")"
}
tx_denied() {
  jq -cn --arg s "$1" --arg id "$2" --arg c "$R" \
    '{parentUuid:"a-1", isSidechain:false, userType:"external", cwd:$c, sessionId:$s, version:"2.1.353", type:"user",
      message:{role:"user", content:[{type:"tool_result", tool_use_id:$id, is_error:true, content:"denied by hook"}]},
      uuid:"u-2", timestamp:"2026-12-18T17:52:01.000Z"}' >> "$(tx "$1")"
}
prompt() { # session text
  jq -cn --arg s "$1" --arg p "$2" --arg c "$R" --arg t "$(tx "$1")" \
    '{session_id:$s, transcript_path:$t, cwd:$c, permission_mode:"default", hook_event_name:"UserPromptSubmit", prompt:$p}' | bash "$H"
}
ask() { # session tool_use_id input
  jq -cn --arg s "$1" --arg id "$2" --argjson i "$3" --arg c "$R" --arg t "$(tx "$1")" \
    '{session_id:$s, transcript_path:$t, cwd:$c, permission_mode:"default", hook_event_name:"PreToolUse",
      tool_name:"AskUserQuestion", tool_input:$i, tool_use_id:$id}' | bash "$H"
}
silent() { if [ -z "$2" ]; then ok "$1"; else bad "$1 (got: $2)"; fi; }
marker() { ls -d "$TMPDIR"/cc-intake-"$1"-* >/dev/null 2>&1; }

# UserPromptSubmit
out=$(prompt s1 "$V1_PROMPT")
miss=""
for w in 'audience and buyer' 'one message the first screen' 'liked and one disliked' 'art medium' 'Blender' 'voice' 'marketable' 'look first or plumbing first' 'Technical picks'; do
  printf '%s' "$out" | grep -qF "$w" || miss="$miss [$w]"
done
if [ -n "$out" ] && [ -z "$miss" ] && marker told; then ok "v1 first prompt names the intake set, marker on disk"; else bad "v1 first prompt names the intake set (missing:$miss; got: $out)"; fi
silent "a second build prompt in the same session is silent (once per session)" "$(prompt s1 'redesign the landing page with more motion')"
silent "a bug-fix prompt is silent" "$(prompt s2 "$FIX_PROMPT")"
silent "the nearest neighbour, an endpoint for the dashboard, is silent" "$(prompt s2 'build a CSV export endpoint for the dashboard')"
silent "CC_INTAKE=off silences the prompt line" "$(CC_INTAKE=off prompt s3 "$V1_PROMPT")"
bash "$S" write build --owner taskmaster:task --session s4 --cwd "$R" 2>/dev/null
silent "a session whose phase is past shape is silent" "$(prompt s4 "$V1_PROMPT")"

# PreToolUse AskUserQuestion: the session's first batch after the build prompt; the transcript already holds the call.
tx_user s5 "$V1_PROMPT"; tx_ask s5 toolu_01LvX5ieGGWsoQ5PdUcRDw1Q "$V1_BATCH"
out=$(ask s5 toolu_01LvX5ieGGWsoQ5PdUcRDw1Q "$V1_BATCH")
if printf '%s' "$out" | jq -e '.hookSpecificOutput.permissionDecision == "deny"
     and (.hookSpecificOutput.permissionDecisionReason | test("audience") and test("art medium") and test("look first") and test("a feature inside an existing app") and test("CC_INTAKE=off"))' >/dev/null 2>&1 \
   && marker sent; then ok "v1's first batch after v1's prompt is sent back, naming the missing areas"; else bad "v1's first batch is sent back (got: $out)"; fi
# The re-ask changed its batch (Languages dropped) and is still all technical: it passes with a note.
REASK_BATCH=$(printf '%s' "$V1_BATCH" | jq -c '.questions |= .[0:3]')
tx_denied s5 toolu_01LvX5ieGGWsoQ5PdUcRDw1Q; tx_ask s5 toolu_02 "$REASK_BATCH"
out=$(ask s5 toolu_02 "$REASK_BATCH")
if printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision == null) and (.hookSpecificOutput.additionalContext | test("audience"))' >/dev/null 2>&1; then
  ok "the re-ask, changed but still all technical, passes with a note"; else bad "the re-ask passes with a note (got: $out)"; fi
tx_ask s5 toolu_03 "$V1_BATCH"
silent "a third all-technical batch is silent" "$(ask s5 toolu_03 "$V1_BATCH")"
# The deny's way out: "a compile, a fix or a feature inside an existing app: say so in one line and re-ask as is". That re-ask gets no note.
tx_user s5b "$V1_PROMPT"; tx_ask s5b toolu_10 "$V1_BATCH"
ask s5b toolu_10 "$V1_BATCH" >/dev/null
tx_denied s5b toolu_10; tx_ask s5b toolu_11 "$V1_BATCH"
silent "the batch re-asked as is (the deny's way out) passes with no note" "$(ask s5b toolu_11 "$V1_BATCH")"

tx_user s6 "$V1_PROMPT"; tx_ask s6 toolu_04 "$AUDIENCE_BATCH"
silent "a batch with an audience question is silent" "$(ask s6 toolu_04 "$AUDIENCE_BATCH")"
tx_user s7 "$FIX_PROMPT"; tx_ask s7 toolu_05 "$V1_BATCH"
silent "no build prompt in the transcript is silent" "$(ask s7 toolu_05 "$V1_BATCH")"
tx_user s8 "$V1_PROMPT"; tx_ask s8 toolu_06 "$AUDIENCE_BATCH"; tx_user s8 'Start Phase 0'; tx_ask s8 toolu_07 "$V1_BATCH"
silent "a batch that is not the first after the build prompt is silent" "$(ask s8 toolu_07 "$V1_BATCH")"

# A feature inside an existing app is not a product-surface build: no prompt line, and no send-back after it.
silent "a feature page in an existing app, 'create a settings page', is silent" "$(prompt s9 'create a settings page')"
silent "a feature in an existing app, 'build the admin dashboard', is silent" "$(prompt s10 'build the admin dashboard')"
tx_user s11 'build the admin dashboard'; tx_ask s11 toolu_08 "$V1_BATCH"
silent "the first all-technical batch after 'build the admin dashboard' is not sent back" "$(ask s11 toolu_08 "$V1_BATCH")"
tx_user s16 "make a website for my cousin's bakery, 3 pages, warm colors"; tx_ask s16 toolu_12 "$V1_BATCH"
printf '%s' "$(ask s16 toolu_12 "$V1_BATCH")" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1 \
  && ok "the first all-technical batch after 'make a website' is sent back" || bad "the batch after 'make a website' is sent back"
silent "a CI failure naming the site, 'the CI fails to build the site, fix it', is silent" "$(prompt s13 'the CI fails to build the site, fix it')"
out=$(prompt s14 'This is a fresh folder. Build the site from scratch.')
[ -n "$out" ] && ok "'build the site' in a fresh folder is a product build, not a compile" || bad "'build the site' from scratch speaks (got nothing)"
out=$(prompt s15 'We want a full website, marketable, with motion design. Build it now.')
[ -n "$out" ] && ok "'We want a full website' names the intake set (want/need before a surface)" || bad "'We want a full website' speaks (got nothing)"

# Tool results are dropped before jq: a long session's Read and Bash output would otherwise be parsed line by line.
mkdir -p "$T/shim"; JQ=$(command -v jq)
printf '#!/bin/bash\ncase " $* " in *" -cR "*) tee -a "%s" | "%s" "$@" ;; *) exec "%s" "$@" ;; esac\n' "$T/jq-in" "$JQ" "$JQ" > "$T/shim/jq"; chmod +x "$T/shim/jq"
tx_user s12 "$V1_PROMPT"
jq -cn --arg s s12 '{type:"user", sessionId:$s, message:{role:"user", content:[{type:"tool_result", tool_use_id:"toolu_r", content:"src/pages/index.astro"}]}}' >> "$(tx s12)"
tx_ask s12 toolu_09 "$V1_BATCH"
out=$(PATH="$T/shim:$PATH" ask s12 toolu_09 "$V1_BATCH")
if [ "$(printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null)" = deny ] && [ -s "$T/jq-in" ] && ! grep -q tool_result "$T/jq-in"; then
  ok "a tool_result record never reaches jq, and the batch is still sent back"; else bad "tool_result records dropped before jq (jq read: $(grep -c tool_result "$T/jq-in" 2>/dev/null) tool_result lines; got: $out)"; fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
