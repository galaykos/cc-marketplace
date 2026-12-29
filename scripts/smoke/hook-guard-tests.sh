#!/usr/bin/env bash
# scripts/smoke/hook-guard-tests.sh
#
# Feeds the three guard-case stdin shapes to every plugins/ccm-*/parts/*/hooks/remind.sh and asserts
# each stays SILENT and exits 0:
#   1. slash-command prompt  — a "/…" prompt is a slash command that manages its own flow
#   2. empty / missing prompt — nothing to react to
#   3. no jq on PATH          — fail-open: a broken/absent jq must never block or speak
# The no-jq case runs the hook with a PATH stripped of jq (a clean bin of coreutils
# symlinks) so it exercises genuine absence — matching both the legacy `|| exit 0` guard
# and the regenerated `command -v jq || exit 0` guard. Companion to (and does NOT touch)
# scripts/smoke/guard-tests.sh, which covers the authoring-guard.
#
# Second section: the three BOOST hooks (taskmaster ultra.sh, task-runner
# ultra-assess.sh, craft-layer ultra-craft.sh). Same guard question, opposite default —
# a boost hook must SPEAK on a prompt that opens with its token, draw only a note on a
# token further in, and stay silent on a pasted banner. The
# regression it pins: the self-echo guard was `ultra-?[a-z]+ +active`, which also matched
# Claude Code's own `ultracode` / `ultrathink` vocabulary, so a prompt opening
# "ultracode active — now ultra-task X" silently suppressed the boost.
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${CHASSIS_ROOT:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
BASH_BIN="$(command -v bash)"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
rc=0
pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n      %s\n' "$1" "${2:-}"; rc=1; }

# clean bin: coreutils the hooks may need, jq deliberately excluded
NOJQ="$WORK/nojq-bin"; mkdir -p "$NOJQ"
for u in cat grep sed awk tr head cut env sh expr dirname basename printf; do
  p="$(command -v "$u" 2>/dev/null)" && ln -s "$p" "$NOJQ/$u" 2>/dev/null
done
if PATH="$NOJQ" command -v jq >/dev/null 2>&1; then
  printf 'hook-guard-tests: could not build a jq-free PATH; aborting\n' >&2; exit 2
fi

assert_silent() { # desc  hook  json  [path-override]
  local desc="$1" hook="$2" json="$3" pth="${4:-}" out rc_
  if [ -n "$pth" ]; then
    out="$(printf '%s' "$json" | PATH="$pth" "$BASH_BIN" "$hook" 2>/dev/null)"; rc_=$?
  else
    out="$(printf '%s' "$json" | "$BASH_BIN" "$hook" 2>/dev/null)"; rc_=$?
  fi
  if [ "$rc_" -ne 0 ]; then fail "$desc" "exit $rc_ (want 0)"; return; fi
  if [ -n "$out" ]; then fail "$desc" "wanted silence, spoke: $out"; return; fi
  pass "$desc"
}

# The mirror of assert_silent. A guard that only ever proves silence cannot
# distinguish "correctly narrowed" from "broken and mute", so every narrowing
# change needs at least one case asserting the hook still SPEAKS.
assert_speaks() { # desc  hook  json
  local desc="$1" hook="$2" json="$3" out rc_
  out="$(printf '%s' "$json" | "$BASH_BIN" "$hook" 2>/dev/null)"; rc_=$?
  if [ "$rc_" -ne 0 ]; then fail "$desc" "exit $rc_ (want 0)"; return; fi
  if [ -z "$out" ]; then fail "$desc" "wanted a reminder, got silence"; return; fi
  pass "$desc"
}

# a keyword-dense prompt: WOULD trigger a reminder if jq worked, so no-jq proves fail-open
LOUD='{"prompt":"adspower scrape build create api endpoint webhook fingerprint camoufox kameleo puppeteer playwright facebook"}'
# Misfire regression fixtures (live transcripts, 2026-07-27): keyword-dense text that
# is NOT a request for the work — every reminder hook must stay silent on each.
NOTIF='{"prompt":"[SYSTEM NOTIFICATION - NOT USER INPUT] task-notification: agent finished, mentions sdk endpoint webhook oauth build create refactor migrate still failing"}'
META='{"prompt":"we should delete the puppeteer plugin and fix the keyword trigger of the reminder hook, it fires on oauth session cache endpoint refactor still failing mentions"}'
QUOTE='{"prompt":"UserPromptSubmit hook success: build-vs-buy: weigh take vs wrap vs write — why did that fire on my oauth session endpoint refactor prompt?"}'
# Question-shaped misfires (live transcript, 2026-08-25). Each carries a trigger
# keyword inside a clause that ASKS about the work rather than requesting it. The
# third is the one a first-clause-only rule misses: it opens declaratively and the
# interrogative arrives at the end.
ASKCAN='{"prompt":"Are you able to build a tool based on Claude Code CLI, a different type of harness?"}'
ASKIDEA='{"prompt":"do we also have a plugin that will auto create advisors? is this a good idea? should we write our own or use the built-in oauth endpoint sdk one?"}'
ASKTAIL='{"prompt":"we already got a plugin marketplace, but it feels like too much no? we got a lot of plugins, do we REALLY need this much? if we needed to build from scratch, what would you do?"}'

found=0
for hook in "$ROOT"/plugins/ccm-*/parts/*/hooks/remind.sh; do
  [ -f "$hook" ] || continue
  found=$((found+1))
  rel="${hook#$ROOT/}"
  assert_silent "$rel [slash]"          "$hook" '{"prompt":"/plan the work"}'
  assert_silent "$rel [empty]"          "$hook" '{"prompt":""}'
  assert_silent "$rel [missing-prompt]" "$hook" '{}'
  assert_silent "$rel [no-jq]"          "$hook" "$LOUD" "$NOJQ"
  assert_silent "$rel [notification-paste]" "$hook" "$NOTIF"
  assert_silent "$rel [meta-request]"       "$hook" "$META"
  assert_silent "$rel [quoted-hook-output]" "$hook" "$QUOTE"
  assert_silent "$rel [question-modal]"     "$hook" "$ASKCAN"
  assert_silent "$rel [question-advice]"    "$hook" "$ASKIDEA"
  assert_silent "$rel [question-tail]"      "$hook" "$ASKTAIL"
done

# The interrogative guard must NARROW, not mute. A prompt that asks something AND
# requests work still speaks — otherwise the guard would trade one misfire class
# for a silent hook, which is the failure mode the fail-open bias exists to avoid.
# taskmaster carries the broadest trigger (bare work verbs), so it is the probe.
TMR="$ROOT/plugins/ccm-work/parts/taskmaster/hooks/remind.sh"
if [ -f "$TMR" ]; then
  assert_speaks "taskmaster [imperative after question]" "$TMR" \
    '{"prompt":"should we use redis? add the cache layer to UserRepository now"}'
  assert_speaks "taskmaster [imperative after statement]" "$TMR" \
    '{"prompt":"that looks wrong. fix the parser"}'
  assert_speaks "taskmaster [plain imperative]" "$TMR" \
    '{"prompt":"add a caching layer to the user repository and refactor the service"}'
  # The anti-self-reference exemption must not fire on a word that merely CONTAINS
  # "hook". It did, on "webhook", which disarmed the reminder on ordinary work — found
  # by hand 2026-09-15, after shipping silently. The silent direction (a genuine
  # meta-prompt about the plugin machinery) is already covered by the META fixture above.
  assert_speaks "taskmaster [webhook is not the reminder machinery]" "$TMR" \
    '{"prompt":"fix the webhook handler for billing retries"}'
  # F39 (2026-12-06 review): hook and trigger silenced the reminder on ordinary work. Each prompt below is code work and speaks;
  # the two silent neighbours keep the Claude Code sense (a plugin hook, hooks.json) quiet.
  assert_speaks "taskmaster [React hook is work]"        "$TMR" '{"prompt":"fix the React hook that refetches twice"}'
  assert_speaks "taskmaster [useAuth hook is work]"      "$TMR" '{"prompt":"update the useAuth hook"}'
  assert_speaks "taskmaster [DB trigger is work]"        "$TMR" '{"prompt":"write a trigger that audits salary changes"}'
  assert_speaks "taskmaster [useReminders hook is work]"  "$TMR" '{"prompt":"fix the useReminders hook that double-fires"}'
  assert_speaks "taskmaster [usePlugins hook is work]"    "$TMR" '{"prompt":"fix the usePlugins hook that refetches"}'
  assert_silent "taskmaster [backticked hooks.json]"      "$TMR" '{"prompt":"fix the hook in `hooks.json` so it stops firing"}'
  assert_silent "taskmaster [hook in hooks.json]"        "$TMR" '{"prompt":"fix the hook entry in hooks.json"}'
  assert_silent "taskmaster [plugin hook, Claude Code word]" "$TMR" '{"prompt":"update the hook of the billing plugin in its plugin.json"}'
  # Second round (2026-12-06 independent review): the Claude Code word and the verb read the same unpasted, unfenced text.
  assert_speaks "taskmaster [Claude Code word only in a fence]" "$TMR" \
    "$(jq -nc --arg p "$(printf 'fix the useAuth hook\n```\nclaude code marketplace plugin.json hooks.json\n```')" '{prompt:$p}')"
  assert_silent "taskmaster [long paste before hooks.json]" "$TMR" \
    "$(jq -nc --arg p "$(printf '<pasted_content id="p3">%s</pasted_content id="p3"> fix the hook entry in hooks.json' "$(printf 'x%.0s' $(seq 1 500))")" '{prompt:$p}')"
  assert_speaks "taskmaster [event word inside a name]"  "$TMR" '{"prompt":"update the useSession hook so sessionEnd clears the cache"}'
  assert_silent "taskmaster [event name as written]"     "$TMR" '{"prompt":"fix the hook that listens for SessionEnd"}'
  # L-333, L374-F1 (2026-12-10): the rest of the hook events and claude-code count; a plain stop or notification does not.
  for w in 'in claude-code' 'for PreCompact' 'for PermissionRequest' 'for SubagentStart' 'for SubagentStop' 'for PostToolUseFailure' 'under .claude/hooks' 'or the plugin hook' 'in skill-router'; do
    assert_silent "taskmaster [a hook, $w]" "$TMR" "$(jq -nc --arg p "fix the hook $w" '{prompt:$p}')"
  done
  assert_silent "taskmaster [a Stop hook]"               "$TMR" '{"prompt":"write a Stop hook"}'
  assert_silent "taskmaster [a backticked Stop hook]"    "$TMR" '{"prompt":"write a `Stop` hook"}'
  assert_silent "taskmaster [a Notification hook]"       "$TMR" '{"prompt":"fix the Notification hook"}'
  assert_silent "taskmaster [hooks.json after long backticked text]" "$TMR" \
    "$(jq -nc --arg p "fix the hook in \`$(printf 'a/%.0s' $(seq 1 220))\` and hooks.json" '{prompt:$p}')"
  assert_silent "taskmaster [please stop the server]"    "$TMR" '{"prompt":"please stop the server"}'
  assert_silent "taskmaster [send a notification]"       "$TMR" '{"prompt":"send a notification"}'
  assert_speaks "taskmaster [a plain stop beside a hook]" "$TMR" '{"prompt":"please stop the server, then fix the useAuth hook"}'
  assert_speaks "taskmaster [Stop opening a sentence]"   "$TMR" '{"prompt":"Stop the server. Then fix the useAuth hook."}'
  assert_speaks "taskmaster [Stop hooks, a plain verb]"  "$TMR" '{"prompt":"Stop hooks from firing twice: fix the useAuth hook"}'
  assert_speaks "taskmaster [Stop hook, a plain verb]"   "$TMR" '{"prompt":"Stop hook calls firing twice: fix the useAuth hook"}'
  assert_speaks "taskmaster [a hook in the first word, a plugin in the last]" "$TMR" '{"prompt":"Hook up the login form and fix the Vite plugin"}'
  assert_speaks "taskmaster [a plain notification beside a hook]" "$TMR" '{"prompt":"update the useAuth hook to send a notification"}'
  assert_speaks "taskmaster [a Notification component]"  "$TMR" '{"prompt":"fix the hook in the Notification component"}'
  assert_speaks "taskmaster [useNotification hook]"      "$TMR" '{"prompt":"fix the useNotification hook"}'
  assert_speaks "taskmaster [a Vite plugin is work]"     "$TMR" '{"prompt":"write a Vite plugin that inlines svg"}'
  assert_speaks "taskmaster [a reminder email job is work]" "$TMR" '{"prompt":"update the reminder email job"}'
  # V-20 (2026-10-13 retro), taskmaster's promptShape flag: a making verb that only governs a ship noun, a verb supplied by
  # a paste, and a subagent hand-back are not work requests. Fixtures are synthetic, shaped like the measured prompts; the
  # three speaking neighbours pin the narrowing: work beside a ship step, a ship noun as a feature object, an ask beside a paste.
  assert_silent "taskmaster [ship-only: create the PR]"         "$TMR" '{"prompt":"create the PR"}'
  assert_silent "taskmaster [ship-only: joined branch name]"    "$TMR" '{"prompt":"add upgrade-react-19-split-chunks branch"}'
  assert_silent "taskmaster [ship-only: git chore chain]"       "$TMR" '{"prompt":"create a branch, commit, open a pr, merge"}'
  assert_silent "taskmaster [a paste supplies the verbs]"       "$TMR" \
    '{"prompt":"the import fails <pasted_content id=\"p1\">ERROR: build failed, run composer update</pasted_content id=\"p1\">"}'
  assert_silent "taskmaster [subagent hand-back frame]"         "$TMR" \
    '{"prompt":"Another Claude session sent a message:\n<agent-message from=\"a1\">\n[Subagent hand-back] I will build the parser and add tests.\n</agent-message>"}'
  # relayQuiet (harvest 2026-12-18): a coordinator's relay arrives already clarified; the user's own text after </hc> still counts.
  assert_silent "taskmaster [coordinator relay, closed]"        "$TMR" \
    '{"prompt":"<hc from=\"t2p\">From coordinator: build the parser and add tests.</hc>"}'
  assert_silent "taskmaster [coordinator relay, unclosed]"      "$TMR" \
    '{"prompt":"<hc from=\"t2p\">From coordinator: build the parser and add tests."}'
  assert_speaks "taskmaster [the user's ask after a relay]"     "$TMR" \
    '{"prompt":"<hc from=\"t2p\">From coordinator: status ok.</hc>\nNow build the Stripe export."}'
  assert_speaks "taskmaster [an hc tag mid-prompt is the user's own ask]" "$TMR" \
    '{"prompt":"build the parser and reply as <hc from=\"t2p\"> when done"}'
  assert_silent "taskmaster [two relays back to back]"          "$TMR" \
    '{"prompt":"<hc from=\"a\">From coordinator: status.</hc>\n<hc from=\"a\">From coordinator: build the parser and add tests.</hc>"}'
  assert_silent "taskmaster [a relay quoting a closing tag]"    "$TMR" \
    '{"prompt":"<hc from=\"a\">From coordinator: reply wrapped in <hc from=\"me\">done</hc> and then fix the parser.</hc>"}'
  assert_silent "taskmaster [a frame after a relay]"            "$TMR" \
    '{"prompt":"<hc from=\"t2p\">From coordinator: status.</hc>\nAnother Claude session sent a message:\n<agent-message from=\"a1\">\n[Subagent hand-back] I will build the parser.\n</agent-message>"}'
  big=$(printf 'x%.0s' $(seq 1 3000) | sed 's/x/build the parser and add tests. /g' | cut -c1-300000)
  t0=$(date +%s)
  assert_silent "taskmaster [a 300 KB relay]"                   "$TMR" "{\"prompt\":\"<hc from=\\\"t2p\\\">From coordinator: $big</hc>\"}"
  [ $(( $(date +%s) - t0 )) -le 3 ] && pass "taskmaster [a 300 KB relay is read in linear time]" || fail "taskmaster [a 300 KB relay is read in linear time]" "took $(( $(date +%s) - t0 )) s"
  assert_speaks "taskmaster [work beside a ship step]"          "$TMR" '{"prompt":"fix the failing test, then create a PR"}'
  assert_speaks "taskmaster [a ship noun as a feature object]"  "$TMR" '{"prompt":"add a tag input to the post form"}'
  assert_speaks "taskmaster [an ask beside a paste]"            "$TMR" \
    '{"prompt":"fix the parser for this input <pasted_content id=\"p2\">a,b,,c</pasted_content id=\"p2\">"}'
  # Wave-2 review: each prompt below spoke before promptShape and went silent with it. A conjunction is not the word before a
  # ship noun, an edit verb on a PR is code work, a branch/tag/merge with no git context is a feature, an unclosed paste tag
  # cuts only itself, and a hand-back marker mid-sentence is the user's own text.
  assert_speaks "taskmaster [conjunction: fix this and push]"     "$TMR" '{"prompt":"fix this and push"}'
  assert_speaks "taskmaster [conjunction: implement this and commit]" "$TMR" '{"prompt":"implement this and commit"}'
  assert_speaks "taskmaster [conjunction: fix and push]"          "$TMR" '{"prompt":"fix and push"}'
  assert_speaks "taskmaster [edit verb on a PR: update]"          "$TMR" '{"prompt":"update the PR to handle null users"}'
  assert_speaks "taskmaster [edit verb on a branch: refactor]"    "$TMR" '{"prompt":"refactor the branch to drop jQuery"}'
  assert_speaks "taskmaster [edit verb on a PR: fix]"             "$TMR" '{"prompt":"fix the failing PR"}'
  assert_speaks "taskmaster [merge as a feature]"                 "$TMR" '{"prompt":"implement merge for duplicate contacts"}'
  assert_speaks "taskmaster [tags as a feature]"                  "$TMR" '{"prompt":"add tags and categories to the blog"}'
  assert_speaks "taskmaster [branch as a feature]"                "$TMR" '{"prompt":"add a branch to the store locator"}'
  assert_speaks "taskmaster [bare add tags]"                      "$TMR" '{"prompt":"add tags"}'
  assert_speaks "taskmaster [unclosed paste tag cuts only itself]" "$TMR" \
    '{"prompt":"the importer drops rows <pasted_content id=\"p3\">\nplease fix the importer and add a regression test"}'
  assert_speaks "taskmaster [hand-back marker mid-sentence]"      "$TMR" \
    '{"prompt":"please fix the parser that handles the [Subagent hand-back] marker"}'
  # Range review: each spoke before promptShape and went silent with it. A ship noun followed by to, into, onto or with is the
  # object of feature work; for, from, off, against, called and named still end a ship phrase.
  assert_speaks "taskmaster [PRs to a view]"                      "$TMR" '{"prompt":"add PRs to the dashboard"}'
  assert_speaks "taskmaster [pull requests to a feed]"            "$TMR" '{"prompt":"add pull requests to the activity feed"}'
  assert_speaks "taskmaster [commits to a view]"                  "$TMR" '{"prompt":"add commits to the timeline view"}'
  assert_speaks "taskmaster [the PR to a sidebar]"                "$TMR" '{"prompt":"add the PR to the sidebar"}'
  assert_speaks "taskmaster [dotted name beside tag, to a post]"  "$TMR" '{"prompt":"add the next.js tag to the post"}'
  assert_speaks "taskmaster [tag beside a joined name, to a logo]" "$TMR" '{"prompt":"add a tag v-shaped to the logo"}'
  assert_silent "taskmaster [ship-only: create a PR for this]"    "$TMR" '{"prompt":"create a PR for this"}'
  # A /loop or ScheduleWakeup re-fire (2026-10-15). A host tick opens with its own heading and is a frame; a re-fired prompt is
  # plain text the payload does not mark, found by the call that scheduled it in the transcript. Speaking neighbours: a typed
  # prompt beside that call, a subagent prompt with the same text, and a heading the user typed. Synthetic fixtures.
  TX="$WORK/loop-transcript.jsonl"
  printf '%s\n' \
    '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"w1","name":"ScheduleWakeup","input":{"delaySeconds":1200,"reason":"fallback","prompt":"Check whether the export agents finished; then build and run the browser tests."}}]}}' \
    '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"c1","name":"CronCreate","input":{"cron":"*/20 * * * *","prompt":"fix the nightly import if it failed","recurring":true}}]}}' \
    '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"a1","name":"Agent","input":{"description":"x","prompt":"add a CSV export to the orders page"}}]}}' > "$TX"
  tx() { jq -cn --arg p "$1" --arg tp "$TX" '{prompt:$p,transcript_path:$tp}'; }
  pj() { jq -cn --arg p "$1" '{prompt:$p}'; }
  assert_silent "taskmaster [/loop tick: autonomous check]"   "$TMR" "$(pj $'# Autonomous loop check\n\nYou are invoked on a timer; build what the last tick left and fix what is red.')"
  assert_silent "taskmaster [/loop tick: dynamic pacing]"     "$TMR" "$(pj $'# Autonomous loop tick (dynamic pacing)\n\nRun the autonomous check; fix any failing build.')"
  assert_silent "taskmaster [/loop tick: loop.md tasks]"      "$TMR" "$(pj $'# /loop tick — tasks from /repo/.claude/loop.md\n\n- fix the flaky import test')"
  assert_silent "taskmaster [ScheduleWakeup re-fire]"         "$TMR" "$(tx 'Check whether the export agents finished; then build and run the browser tests.')"
  assert_silent "taskmaster [CronCreate re-fire]"             "$TMR" "$(tx 'fix the nightly import if it failed')"
  assert_speaks "taskmaster [typed prompt beside a wakeup]"   "$TMR" "$(tx 'fix the nightly import')"
  assert_speaks "taskmaster [subagent prompt is not a timer]" "$TMR" "$(tx 'add a CSV export to the orders page')"
  assert_speaks "taskmaster [a heading the user typed]"       "$TMR" "$(pj $'# Autonomous loop detection\n\nbuild a cycle detector for the job graph')"
  # V-20, the auth half: the small-ask path is withheld when the prompt names an auth surface (cc_prompt_auth_ask, the block's
  # word-anchored prompt list). Neighbours that keep it: `author`, and a register verb that is not registration.
  tm_auth() { # desc  withheld|offered  prompt
    local out; out="$(pj "$3" | "$BASH_BIN" "$TMR" 2>/dev/null)"
    [ -n "$out" ] || { fail "$1" "wanted a reminder, got silence"; return; }
    if printf '%s' "$out" | grep -qF 'treat it as a large ask'; then
      [ "$2" = withheld ] && pass "$1" || fail "$1" "the small-ask path was withheld: $out"
    else
      [ "$2" = offered ] && pass "$1" || fail "$1" "the small-ask path was still offered: $out"
    fi
  }
  tm_auth "taskmaster [auth surface: registration]"   withheld "turn off public registration for now; we will add users from an artisan command"
  tm_auth "taskmaster [auth surface: login]"          withheld "fix the login redirect after a password reset"
  tm_auth "taskmaster [neighbour: author]"            offered  "add an author bio card to the post page"
  tm_auth "taskmaster [neighbour: register a listener]" offered "add the event listener and register it in the service provider"
  # Tier 2 review: the path words withheld it on every near miss below. Bare session, token and guard left the prompt
  # list; account, invite and a camelCase name joined it.
  tm_auth "taskmaster [near miss: design tokens]"     offered "update the design tokens for the dark theme"
  tm_auth "taskmaster [near miss: session retro]"     offered "write up the session retro for yesterday's incident"
  tm_auth "taskmaster [near miss: guard clause]"      offered "add a guard clause to the parser for empty input"
  tm_auth "taskmaster [near miss: max tokens]"        offered "update max tokens on the summarizer to 4000"
  tm_auth "taskmaster [near miss: redesign updates]"  offered "ship the redesign updates and fix the header spacing"
  tm_auth "taskmaster [auth surface: account]"        withheld "add a delete-account button to the profile page"
  tm_auth "taskmaster [auth surface: invite]"         withheld "add an invite flow so team owners can add members"
  tm_auth "taskmaster [auth surface: camelCase name]" withheld "fix handleLogin so the redirect stops looping"
fi

# debugging 0.3.18: the stuck-loop trigger covers the phrases a stuck user actually
# types, not only the five the first cut listed. Each case runs with its own TMPDIR
# so the rank marker of one never gags the next; the question-shaped one must stay
# silent (asking WHY it keeps failing is not a report that it does).
DBR="$ROOT/plugins/ccm-work/parts/debugging/hooks/remind.sh"
if [ -f "$DBR" ]; then
  dbg_case() { # speaks|silent  desc  prompt
    local want="$1" desc="$2" json="{\"prompt\":\"$3\",\"session_id\":\"dbg-$RANDOM\"}" out
    out="$(printf '%s' "$json" | CLAUDE_PLUGIN_ROOT="$ROOT/plugins/ccm-work/parts/debugging" TMPDIR="$(mktemp -d "$WORK/dbg.XXXXXX")" "$BASH_BIN" "$DBR" 2>/dev/null)"
    if [ "$want" = speaks ]; then [ -n "$out" ] && pass "$desc" || fail "$desc" "wanted a reminder, got silence"
    else [ -z "$out" ] && pass "$desc" || fail "$desc" "wanted silence, spoke: $out"; fi
  }
  dbg_case speaks "debugging [failing again + nothing works]" "the login test is failing again, I tried three things and nothing works"
  dbg_case speaks "debugging [third time]"                    "this is the third time the build broke after that change"
  dbg_case speaks "debugging [still crashing]"                "it is still crashing on startup after the fix"
  dbg_case speaks "debugging [original phrase kept]"          "the same error comes back every time"
  dbg_case silent "debugging [question shape stays silent]"   "why does it keep failing?"
  dbg_case silent "debugging [no stuck signal]"               "add a retry to the fetch call"
  dbg_case speaks "debugging [a relayed report still speaks: relayQuiet is taskmaster's alone]" "<hc from=\\\"t2p\\\">From coordinator: the login test is failing again and nothing works"
fi

# Template paths no case above reaches: the off switch, the scrub, own echo, consult's refusals, the hook's own sweep.
PIN_CWD="$WORK/pin-cwd"; mkdir -p "$PIN_CWD"
# Before its own phase, approaches leaves a build, implement, write or create prompt to taskmaster's reminder, which carries the advice: its cases
# on such a prompt pass this payload and run at decide.
mkdir -p "$WORK/pin-decide/.cc-artifacts/cc-phase"
printf '{"phase":"decide","owner":"x","session_id":"pin-decide","started_at":"z"}' > "$WORK/pin-decide/.cc-artifacts/cc-phase/pin-decide.json"
AT_DECIDE="{\"session_id\":\"pin-decide\",\"cwd\":\"$WORK/pin-decide\"}"
pin_hook() { # plugin  hook-file  label -> 0 when present; missing FAILs, or SKIPs under a CHASSIS_ROOT shim holding a subset
  [ -f "$ROOT/plugins/$1/hooks/$2" ] && return 0
  if [ -n "${CHASSIS_ROOT:-}" ]; then printf 'SKIP  %s\n' "$3"; else fail "$3" "pinned hook missing: plugins/$1/hooks/$2"; fi
  return 1
}
pin_run() { # CC_REMIND  plugin  hook-file  prompt  [TMPDIR]  [extra-payload-json] -> sets pin_out, pin_rc
  local t="${5:-}"
  [ -n "$t" ] || t="$(mktemp -d "$WORK/pin.XXXXXX")"
  case "$t" in "$WORK"/*) ;; *) pin_out=""; pin_rc=97; fail "pin_run TMPDIR outside \$WORK" "$t"; return ;; esac
  pin_out="$(jq -nc --arg p "$4" --arg s "pin-${t##*.}" --arg c "$PIN_CWD" --argjson x "${6:-null}" \
      '{prompt:$p,session_id:$s,cwd:$c} + ($x // {})' \
    | CC_REMIND="$1" CLAUDE_PLUGIN_ROOT="$ROOT/plugins/$2" TMPDIR="$t" "$BASH_BIN" "$ROOT/plugins/$2/hooks/$3" 2>/dev/null)"
  pin_rc=$?
}
pin_case() { # desc  speaks|silent  pin_run-args...
  local desc="$1" want="$2"; shift 2
  pin_run "$@"
  if [ "$pin_rc" -ne 0 ]; then fail "$desc" "exit $pin_rc (want 0)"; return; fi
  if [ "$want" = speaks ]; then [ -n "$pin_out" ] && pass "$desc" || fail "$desc" "wanted a reminder, got silence"
  else [ -z "$pin_out" ] && pass "$desc" || fail "$desc" "wanted silence, spoke: $pin_out"; fi
}

for spec in \
  "ccm-code/parts/api-design|remind.sh|wire the stripe webhook into the billing service" \
  "ccm-work/parts/approaches|remind.sh|hand-roll a rate limiter for our billing api" \
  "ccm-work/parts/approaches|consult-remind.sh|rm -rf node_modules and reinstall" \
  "ccm-work/parts/debugging|remind.sh|the login test is failing again, I tried three things and nothing works" \
  "ccm-work/parts/taskmaster|remind.sh|add a caching layer to the user repository and refactor the service"
do
  pl="${spec%%|*}"; rest="${spec#*|}"; f="${rest%%|*}"; p="${rest#*|}"
  pin_hook "$pl" "$f" "plugins/$pl/hooks/$f [remind-off]" || continue
  pin_case "plugins/$pl/hooks/$f [remind-on speaks]" speaks on "$pl" "$f" "$p"
  pin_case "plugins/$pl/hooks/$f [remind-off]" silent off "$pl" "$f" "$p"
done

if [ ! -d "$ROOT/plugins/ccm-work/parts/code-architecture" ]; then printf 'SKIP  %s\n' "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [names both routes] (no code-architecture here)"
elif pin_hook ccm-work/parts/taskmaster remind.sh "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [names both routes]"; then
  pin_run on ccm-work/parts/taskmaster remind.sh "refactor the service"
  case "$pin_out" in
    *'Small ask: put your reading and every open choice to them in one batch, then do it inline with /ccm-work:work. Large or vague ask, or an intake line came with it: ask in rounds, as the full pipeline does (/ccm-work:task).'*'/ccm-work:start'*)
      pass "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [names both routes]" ;;
    *) fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [names both routes]" "got: $pin_out" ;;
  esac
fi

# F40 (2026-12-06 review): the reminder names /ccm-work:work and /ccm-work:start only when code-architecture and overseer are there. Inside ccm-work
# they always are (the case above). The cases below give the hook a taskmaster installed on its own, the layouts its fallback still reads: flat,
# versioned (the host cache), unrecognised (text as shipped, nothing extra).
if pin_hook ccm-work/parts/taskmaster remind.sh "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [routes follow what is installed]"; then
  route_out() { # layout-root  place  siblings...: copies the taskmaster part there under a manifest of its own, runs the hook from there
    local base="$1" place="$2"; shift 2
    local t="$WORK/route.$RANDOM" s; mkdir -p "$t" "$base/$place/.claude-plugin"
    cp -R "$ROOT/plugins/ccm-work/parts/taskmaster/hooks" "$base/$place/"; printf '{"name":"taskmaster"}' > "$base/$place/.claude-plugin/plugin.json"
    # The copy reads its managed settings from the fixture, never this machine's.
    sed "s|/etc/claude-code/|$base.managed/|; s|'/Library/Application Support/ClaudeCode/|'$base.managed/mac-|" "$ROOT/plugins/ccm-work/parts/taskmaster/hooks/remind.sh" > "$base/$place/hooks/remind.sh"
    for s in "$@"; do # a trailing ! marks the directory orphaned, as an uninstall leaves it
      case "$s" in *'!') mkdir -p "$base/${s%!}"; : > "$base/${s%!}/.orphaned_at" ;; *) mkdir -p "$base/$s" ;; esac
    done
    jq -nc --arg p "refactor the service" --arg s "route-$RANDOM" --arg c "$PIN_CWD" '{prompt:$p,session_id:$s,cwd:$c}' \
      | CC_REMIND=on CLAUDE_CONFIG_DIR="$base.user" CLAUDE_PROJECT_DIR="${R_PROJ:-$base.project}" CLAUDE_PLUGIN_ROOT="$base/$place" TMPDIR="$t" "$BASH_BIN" "$base/$place/hooks/remind.sh" 2>/dev/null
  }
  route_case() { # desc  want-code-architecture(yes|no)  want-overseer(yes|no)  output
    local desc="plugins/ccm-work/parts/taskmaster/hooks/remind.sh [$1]" ca=no ov=no
    case "$4" in *'/ccm-work:work'*) ca=yes ;; esac
    case "$4" in *'/ccm-work:start'*) ov=yes ;; esac
    if [ -z "$4" ]; then fail "$desc" "wanted a reminder, got silence"
    elif [ "$ca/$ov" = "$2/$3" ]; then pass "$desc"; else fail "$desc" "code-architecture=$ca overseer=$ov, got: $4"; fi
  }
  route_case "flat, neither sibling"         no  no  "$(route_out "$WORK/flat1" taskmaster)"
  route_case "flat, code-architecture only"  yes no  "$(route_out "$WORK/flat2" taskmaster code-architecture)"
  route_case "flat, both siblings"           yes yes "$(route_out "$WORK/flat3" taskmaster code-architecture overseer)"
  route_case "flat, overseer only"           no  yes "$(route_out "$WORK/flat4" taskmaster overseer)"
  route_case "versioned cache, neither"      no  no  "$(route_out "$WORK/cache1" taskmaster/0.66.1)"
  route_case "versioned cache, both"         yes yes "$(route_out "$WORK/cache2" taskmaster/0.66.1 code-architecture/1.0.0 overseer/1.0.0)"
  route_case "versioned cache, both orphaned" no  no  "$(route_out "$WORK/cache3" taskmaster/0.66.1 'code-architecture/1.0.0!' 'overseer/1.0.0!')"
  route_case "versioned cache, one live version" no yes "$(route_out "$WORK/cache4" taskmaster/0.66.1 'code-architecture/1.0.0!' overseer/1.0.0 'overseer/0.9.0!')"
  route_case "unrecognised layout, as shipped" yes no "$(route_out "$WORK/odd" some/where)"
  # R333-res (2026-12-10): beside it but turned off in the settings is not there. Managed beats local beats project beats user.
  switch_case() { # name  want-code-architecture  want-overseer  [user|project|local|managed|mac=settings json, OFF and ON naming overseer, OFFC code-architecture]...
    local n="$1" ca="$2" ov="$3" b l f; shift 3
    b="$WORK/switch.$RANDOM$RANDOM"; mkdir -p "$b.user" "$b.project/.claude" "$b.managed"
    for l in "$@"; do
      case "${l%%=*}" in user) f="$b.user/settings.json" ;; project) f="$b.project/.claude/settings.json" ;; local) f="$b.project/.claude/settings.local.json" ;;
        managed) f="$b.managed/managed-settings.json" ;; mac) f="$b.managed/mac-managed-settings.json" ;; esac
      case "${l#*=}" in OFF) printf '{"enabledPlugins":{"overseer@%s":false}}' "${b##*/}" ;; ON) printf '{"enabledPlugins":{"overseer@%s":true}}' "${b##*/}" ;;
        OFFC) printf '{"enabledPlugins":{"code-architecture@%s":false}}' "${b##*/}" ;; OWN) printf '{"enabledPlugins":{"taskmaster@%s":true}}' "${b##*/}" ;;
        OFFOWN) printf '{"enabledPlugins":{"taskmaster@%s":false}}' "${b##*/}" ;; BOTH) printf '{"enabledPlugins":{"taskmaster@%s":true,"overseer@%s":true}}' "${b##*/}" "${b##*/}" ;; *) printf '%s' "${l#*=}" ;; esac > "$f"
    done
    route_case "$n" "$ca" "$ov" "$(route_out "$b" taskmaster/0.66.1 code-architecture/1.0.0 overseer/1.0.0)"
  }
  switch_case "no settings file"                       yes yes
  switch_case "user on, project off"                   yes no  user=ON project=OFF
  switch_case "user off, project on"                   yes yes user=OFF project=ON
  switch_case "project off, local on"                  yes yes project=OFF local=ON
  switch_case "project on, local off"                  yes no  project=ON local=OFF
  switch_case "user off, silent elsewhere"             yes no  user=OFF
  switch_case "code-architecture off in the project"   no  yes project=OFFC
  switch_case "a project file that does not parse"     yes yes 'project={"enabledPlugins":'
  switch_case "user off, a project file that does not parse" yes no user=OFF 'project={"enabledPlugins":'
  switch_case "enabledPlugins is not an object"        yes yes 'project={"enabledPlugins":["overseer"]}'
  switch_case "off in another marketplace"             yes yes 'user={"enabledPlugins":{"overseer@elsewhere":false}}'
  switch_case "managed on, local off"                  yes yes local=OFF managed=ON
  switch_case "managed off, local on"                  yes no  local=ON managed=OFF
  switch_case "managed off at the macOS path"          yes no  user=ON mac=OFF
  switch_case "taskmaster listed, its siblings not"    no  no  user=OWN
  switch_case "taskmaster and overseer listed"         no  yes user=BOTH
  switch_case "taskmaster itself listed as off"        yes yes user=OFFOWN
  G="$WORK/routegit"; mkdir -p "$G/main/.claude" "$G/main/sub"; git init -q "$G/main"
  git -C "$G/main" -c user.name=t -c user.email=t@t commit -q --allow-empty -m a && git -C "$G/main" worktree add -q "$G/wt" 2>/dev/null
  printf '{"enabledPlugins":{"overseer@gitcache":false}}' > "$G/main/.claude/settings.local.json"
  for R_PROJ in "$G/wt" "$G/main/sub" "$G/main"; do
    b="$G/r$RANDOM/gitcache"; mkdir -p "$b"
    route_case "off in settings.local.json, seen from ${R_PROJ##*/}" yes no "$(route_out "$b" taskmaster/0.66.1 code-architecture/1.0.0 overseer/1.0.0)"
  done
  R_PROJ=""
fi

for spec in "ccm-work/parts/taskmaster|remind.sh|refactor the service" "ccm-work/parts/approaches|consult-remind.sh|rm -rf node_modules"; do
  pl="${spec%%|*}"; rest="${spec#*|}"; f="${rest%%|*}"; p="${rest#*|}"
  pin_hook "$pl" "$f" "plugins/$pl/hooks/$f [fenced-trigger]" || continue
  fenced="$(printf 'the log shows:\n```\n%s\n```\nand the note says `%s`' "$p" "$p")"
  pin_case "plugins/$pl/hooks/$f [fenced-trigger]" silent on "$pl" "$f" "$fenced"
  pin_case "plugins/$pl/hooks/$f [fenced-trigger control]" speaks on "$pl" "$f" "$fenced. $p"
done

# promptShape adopted by three more reminders (2026-10-15): a hand-back frame, a paste and a scheduled re-fire carrying the
# trigger stay silent, and so does build-vs-buy on a ship-only prompt. Each spoke before; the remind-on cases above are the
# speaking neighbours.
RTX="$WORK/refire-transcript.jsonl"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"w2","name":"ScheduleWakeup","input":{"delaySeconds":1500,"reason":"fallback","prompt":"check whether CI is still failing and wire the stripe webhook into the billing service"}}]}}' > "$RTX"
for spec in \
  "ccm-work/parts/approaches|wire the session cache and hand-roll a rate limiter for the billing api" \
  "ccm-work/parts/debugging|the login test is still failing again after the fix" \
  "ccm-code/parts/api-design|wire the stripe webhook into the billing service"; do
  pl="${spec%%|*}"; p="${spec#*|}"
  pin_hook "$pl" remind.sh "plugins/$pl/hooks/remind.sh [promptShape]" || continue
  pin_case "plugins/$pl/hooks/remind.sh [hand-back frame]" silent on "$pl" remind.sh "$(printf '[Subagent hand-back] %s' "$p")"
  pin_case "plugins/$pl/hooks/remind.sh [trigger only in a paste]" silent on "$pl" remind.sh \
    "$(printf 'FYI, from the log <pasted_content id="p9">%s</pasted_content id="p9">' "$p")"
done
pin_case "plugins/ccm-work/parts/debugging/hooks/remind.sh [ScheduleWakeup re-fire]" silent on ccm-work/parts/debugging remind.sh \
  'check whether CI is still failing and wire the stripe webhook into the billing service' '' "{\"transcript_path\":\"$RTX\"}"
pin_case "plugins/ccm-code/parts/api-design/hooks/remind.sh [ScheduleWakeup re-fire]" silent on ccm-code/parts/api-design remind.sh \
  'check whether CI is still failing and wire the stripe webhook into the billing service' '' "{\"transcript_path\":\"$RTX\"}"
pin_case "plugins/ccm-work/parts/approaches/hooks/remind.sh [ship-only prompt]" silent on ccm-work/parts/approaches remind.sh 'create a PR for the session cache rework' '' "$AT_DECIDE"
# api-design's regex holds nouns, so ship_only reads its shipVerbs key; it spoke here while regex was passed.
pin_case "plugins/ccm-code/parts/api-design/hooks/remind.sh [ship-only prompt]" silent on ccm-code/parts/api-design remind.sh 'create a PR for the webhook changes'
pin_case "plugins/ccm-code/parts/api-design/hooks/remind.sh [work beside a ship step]" speaks on ccm-code/parts/api-design remind.sh 'add the webhook handler and create a PR'
# The desktop app's Create PR button (harvest 2026-12-18) is a person's ship ask; its body is the host's steps (stage and commit, push,
# write a title), and taskmaster's reminder spoke on all seven measured presses. The tag quoted mid-prompt is the user's own text.
CPR=$(printf '<create-pr-command>\n## Overview\n\nCreate a pull request for the changes in this session, ready for review (not a draft).\n\n## Steps\n\n1. Check for uncommitted changes. If any exist, stage and commit them with a message that describes what changed and why.\n2. Push the branch to the remote.\n3. Open the PR with `gh pr create`. Write a title that summarizes the change and a body that covers what changed and why.\n4. Report the PR URL when done.\n\n## Target\n\nRepository: owner/repo\nBranch: feature/export\n</create-pr-command>')
pin_case "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [Create PR button]" silent on ccm-work/parts/taskmaster remind.sh "$CPR"
pin_case "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [a create-pr-command tag mid-prompt]" speaks on ccm-work/parts/taskmaster remind.sh 'fix the parser that drops <create-pr-command> tags'
# Text typed after the button is the person's own ask, judged alone.
pin_run on ccm-work/parts/taskmaster remind.sh "$CPR
also fix the login guard"
case "$pin_out" in *'treat it as a large ask'*) pass "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [Create PR button + a typed auth fix]" ;;
  *) fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [Create PR button + a typed auth fix]" "got: ${pin_out:-<silence>}" ;; esac
pin_case "plugins/ccm-work/parts/approaches/hooks/remind.sh [Create PR button]" silent on ccm-work/parts/approaches remind.sh "$CPR" '' "$AT_DECIDE"
pin_case "plugins/ccm-work/parts/approaches/hooks/remind.sh [Create PR button + typed work]" speaks on ccm-work/parts/approaches remind.sh "$CPR
also implement a rate limiter for our billing api" '' "$AT_DECIDE"

for spec in \
  "ccm-work/parts/debugging|remind.sh|/ccm-work:debug|the login test is failing again, I tried three things and nothing works" \
  "ccm-work/parts/approaches|consult-remind.sh|/ccm-work:consult|rm -rf node_modules and reinstall"
do
  pl="${spec%%|*}"; rest="${spec#*|}"; f="${rest%%|*}"; rest="${rest#*|}"; cmd="${rest%%|*}"; p="${rest#*|}"
  pin_hook "$pl" "$f" "plugins/$pl/hooks/$f [own-echo]" || continue
  pin_case "plugins/$pl/hooks/$f [own-echo]" silent on "$pl" "$f" "$p ($cmd)"
  pin_case "plugins/$pl/hooks/$f [own-echo control]" speaks on "$pl" "$f" "$p"
done

rel="plugins/ccm-work/parts/approaches/hooks/consult-remind.sh"
if pin_hook ccm-work/parts/approaches consult-remind.sh "$rel [refusals]"; then
  pin_case "$rel [slash]" silent on ccm-work/parts/approaches consult-remind.sh '/plan rm -rf node_modules and reinstall'
  # An empty prompt cannot carry the trigger, so it rides beside it: the hook must read .prompt alone.
  pin_case "$rel [empty]" silent on ccm-work/parts/approaches consult-remind.sh '' '' '{"note":"rm -rf node_modules"}'
  # [control] below runs the same prompt with jq on PATH and must speak.
  CC_REMIND=on TMPDIR="$(mktemp -d "$WORK/pin.XXXXXX")" CLAUDE_PLUGIN_ROOT="$ROOT/plugins/ccm-work/parts/approaches" \
    assert_silent "$rel [no-jq]" "$ROOT/$rel" \
    "{\"prompt\":\"rm -rf node_modules and reinstall\",\"session_id\":\"pin-nojq\",\"cwd\":\"$PIN_CWD\"}" "$NOJQ"
  found=$((found+1))
  for spec in \
    "notification-paste|[SYSTEM NOTIFICATION - NOT USER INPUT] task-notification: agent finished, it ran rm -rf node_modules and the build is still red" \
    "meta-request|we should fix the keyword trigger of the reminder hook, it fires on rm -rf node_modules" \
    "quoted-hook-output|UserPromptSubmit hook success: approaches consult fired on my rm -rf node_modules prompt" \
    "question-modal|can I rm -rf node_modules safely here?" \
    "question-advice|is it a good idea to rm -rf node_modules? should we clear the lockfile too?" \
    "question-tail|the install already looks broken, but it feels risky no? if we did rm -rf node_modules now, what would we lose?" \
    "question-opener|should we rm -rf node_modules first" \
    "machinery hook success|hook success: rm -rf node_modules finished" \
    "machinery hook feedback|hook feedback: rm -rf node_modules finished" \
    "machinery hook output|hook output: rm -rf node_modules finished" \
    "machinery task-notification|task-notification: agent ran rm -rf node_modules" \
    "machinery SYSTEM NOTIFICATION|SYSTEM NOTIFICATION: agent ran rm -rf node_modules" \
    "machinery UserPromptSubmit|UserPromptSubmit: agent ran rm -rf node_modules"
  do
    pin_case "$rel [${spec%%|*}]" silent on ccm-work/parts/approaches consult-remind.sh "${spec#*|}"
  done
  pin_case "$rel [clause-split speaks]" speaks on ccm-work/parts/approaches consult-remind.sh 'why is the build red. rm -rf node_modules'
  pin_case "$rel [head-400]" silent on ccm-work/parts/approaches consult-remind.sh "$(printf '%0420d\n%s' 0 'rm -rf node_modules')"
  pin_case "$rel [head-newline speaks]" speaks on ccm-work/parts/approaches consult-remind.sh "$(printf 'the build is red\n%s' 'rm -rf node_modules and reinstall')"
  pin_case "$rel [control]" speaks on ccm-work/parts/approaches consult-remind.sh 'rm -rf node_modules and reinstall'
fi

# build-vs-buy (approaches 0.11.2): the making verb and the capability noun must share one clause, within 40
# characters, and a prompt naming the provider already chosen stays silent. Before, "build" anywhere plus
# "payment" anywhere in the head fired on integration work for a chosen gateway. taskmaster's reminder holds a copy of the
# test and speaks for approaches before the decide phase, so each prompt with one of its verbs is asked of both.
rel="plugins/ccm-work/parts/approaches/hooks/remind.sh"
if pin_hook ccm-work/parts/approaches remind.sh "$rel [one clause]"; then
  bvb_case() { # desc  speaks|silent  prompt
    local line=silent
    pin_case "$rel [$1]" "$2" on ccm-work/parts/approaches remind.sh "$3" '' "$AT_DECIDE"
    pin_run on ccm-work/parts/taskmaster remind.sh "$3"
    case "$pin_out" in '') line="no reminder at all" ;; *'a library or service may already do'*) line=speaks ;; esac
    [ "$line" = "$2" ] && pass "taskmaster's copy [$1]" || fail "taskmaster's copy [$1]" "wanted the library line $2, got $line: $pin_out"
  }
  for spec in \
    "verb and noun in two sentences|build the refund command for the admin panel. Acme is our payment gateway, so there is no manual path" \
    "verb and noun across a comma|build the dashboard, then clear the cache" \
    "provider named|implement payment refunds through our payment gateway" \
    "noun inside a word|create a form for the settings page" \
    "noun opening a word: author|write the author bio component" \
    "noun opening a word: sluggish|build the sluggish dashboard faster" \
    "noun opening a word: cached|create the cached thumbnails grid"
  do
    bvb_case "${spec%%|*}" silent "${spec#*|}"
  done
  pin_case "$rel [our own is not a provider]" speaks on ccm-work/parts/approaches remind.sh 'roll our own payment gateway'
  pin_case "$rel [noun before its verb]" speaks on ccm-work/parts/approaches remind.sh 'a markdown parser from scratch please'
  bvb_case "provider control" speaks 'implement payment refunds'
  bvb_case "a plural noun" speaks 'build our own payments page'
fi

if pin_hook ccm-work/parts/taskmaster remind.sh "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep]"; then
  pin_ago() { date -v-"$1"H +%Y%m%d%H%M 2>/dev/null || date -d "$1 hours ago" +%Y%m%d%H%M; } # BSD, then GNU
  SWP="$(mktemp -d "$WORK/sweep.XXXXXX")"
  mkdir "$SWP/cc-remind-old-rank-99" "$SWP/cc-workprompt-old" "$SWP/cc-remind-other-rank-99" \
    "$SWP/cc-remind-h23-rank-99" "$SWP/cc-remind-h25-rank-99"
  touch -t "$(pin_ago 48)" "$SWP/cc-remind-old-rank-99" "$SWP/cc-workprompt-old"
  touch -t "$(pin_ago 23)" "$SWP/cc-remind-h23-rank-99"
  touch -t "$(pin_ago 25)" "$SWP/cc-remind-h25-rank-99"
  pin_run on ccm-work/parts/taskmaster remind.sh 'add a caching layer to the user repository and refactor the service' "$SWP"
  [ "$pin_rc" -eq 0 ] || fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep] run" "exit $pin_rc (want 0)"
  { [ ! -d "$SWP/cc-remind-old-rank-99" ] && [ ! -d "$SWP/cc-workprompt-old" ]; } \
    && pass "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-stale]" \
    || fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-stale]" "2-day-old markers survived the hook's own sweep: $(ls "$SWP" | tr '\n' ' ')"
  [ -d "$SWP/cc-remind-other-rank-99" ] && pass "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-fresh]" \
    || fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-fresh]" "a fresh marker was swept"
  [ -d "$SWP/cc-remind-h23-rank-99" ] && pass "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-23h survives]" \
    || fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-23h survives]" "a 23h-old marker was swept before -mmin +1440"
  [ ! -d "$SWP/cc-remind-h25-rank-99" ] && pass "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-25h goes]" \
    || fail "plugins/ccm-work/parts/taskmaster/hooks/remind.sh [sweep-25h goes]" "a 25h-old marker survived -mmin +1440"
fi

# ---- MONOTONIC PRECEDENCE (spec §4.4, card C5) -------------------------------
# These assertions REPLACE the old per-prompt-budget block, which asserted that the
# same prompt produced DIFFERENT output depending on invocation order and recorded
# both as PASS. That was the only assertion in this repo certifying nondeterminism:
# whichever hook the scheduler happened to run first won, and the hooks' own comments
# admitted it ("Which one wins is scheduling order").
#
# What is asserted now: among hooks eligible THIS TURN, the best rank speaks in BOTH
# orders, and a worse-ranked sibling yields when the better one claimed first. What is
# deliberately NOT asserted: exactly one line. A worse-ranked hook that reads before
# its better-ranked peer claims will also print — bounded at one line per eligible
# hook, stated in rationale/derivations/templates-and-blocks.md § templates/reminder-hook.sh.tmpl.
# Asserting single-voice would require a settle window and latency on every prompt.
#
# Ranks are ARC POSITION, not trigger specificity, and this comment claimed the
# opposite until 2026-09-14. Under the specificity reading taskmaster held 90 — last —
# so the clarify directive, this marketplace's headline rule, lost every work-shaped
# prompt to whichever other voice also matched; measured on `build auth for the app`
# and `implement the payment endpoint`, both of which printed build-vs-buy and no
# clarify line. Corrected order: the two `any`-phase guards first because they are
# emergencies (debugging 10, a stuck loop; consult-remind 20, an irreversible command),
# then the arc — taskmaster 25 (`shape`: clarify before anything), approaches 30
# (`decide`), api-design 40 (`build`). No plugin is privileged: taskmaster earns first
# place among the arc voices by being first in the arc, and still yields to both guards.
AD="$ROOT/plugins/ccm-code/parts/api-design/hooks/remind.sh"
TM="$ROOT/plugins/ccm-work/parts/taskmaster/hooks/remind.sh"
AP="$ROOT/plugins/ccm-work/parts/approaches/hooks/remind.sh"
if [ -f "$TM" ] && [ -f "$AP" ]; then
  # A verb of taskmaster's and none approaches yields on, so only the rank can silence approaches.
  PR='add a hand-rolled rate limiter for our billing api'
  PJ="$WORK/prec"; mkdir -p "$PJ"
  rk_fire() { printf '{"prompt":"%s","session_id":"prec-1","cwd":"%s"}' "$PR" "$PJ" \
      | CLAUDE_PLUGIN_ROOT="$1" TMPDIR="$2" "$BASH_BIN" "$1/hooks/remind.sh" 2>/dev/null; }

  OA="$(mktemp -d "$WORK/oa.XXXXXX")"
  oa_ap=$(rk_fire "$ROOT/plugins/ccm-work/parts/approaches" "$OA"); oa_tm=$(rk_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$OA")
  OB="$(mktemp -d "$WORK/ob.XXXXXX")"
  ob_tm=$(rk_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$OB"); ob_ap=$(rk_fire "$ROOT/plugins/ccm-work/parts/approaches" "$OB")

  [ -n "$oa_tm" ] && pass "precedence: best rank speaks, advisory-first order" \
    || fail "precedence: best rank speaks, advisory-first order" "taskmaster (rank 25) was silent"
  [ -n "$ob_tm" ] && pass "precedence: best rank speaks, directive-first order (same winner both orders)" \
    || fail "precedence: best rank speaks, directive-first order" "taskmaster (rank 25) was silent"
  [ -z "$ob_ap" ] && pass "precedence: worse rank YIELDS when the better one claimed first" \
    || fail "precedence: worse rank yields" "approaches (rank 30) spoke over taskmaster (rank 25): $ob_ap"
  # relayQuiet judges the text after a relay, but the rank key stays the whole prompt's, so taskmaster's claim still gags approaches.
  RP='<hc from=\"t2p\">From coordinator: status.</hc> '"$PR"
  rk_relay() { printf '{"prompt":"%s","session_id":"prec-2","cwd":"%s"}' "$RP" "$PJ" \
      | CLAUDE_PLUGIN_ROOT="$1" TMPDIR="$2" "$BASH_BIN" "$1/hooks/remind.sh" 2>/dev/null; }
  OC="$(mktemp -d "$WORK/oc.XXXXXX")"
  oc_tm=$(rk_relay "$ROOT/plugins/ccm-work/parts/taskmaster" "$OC"); oc_ap=$(rk_relay "$ROOT/plugins/ccm-work/parts/approaches" "$OC")
  [ -n "$oc_tm" ] && [ -z "$oc_ap" ] && pass "precedence: after a relay the rank key is still the whole prompt's" \
    || fail "precedence: after a relay the rank key is still the whole prompt's" "taskmaster: ${oc_tm:-silent}; approaches: ${oc_ap:-silent}"

  # The clarify gate (a PreToolUse deny) must be armed whichever reminder won the turn. It read a marker remind.sh dropped until ccm-work;
  # it now opens the request itself on UserPromptSubmit.
  cg_fire() { jq -cn --arg e "$1" --arg p "$PR" --arg c "$PJ" \
      '{hook_event_name:$e,session_id:"prec-1",cwd:$c} + (if $e == "PreToolUse" then {tool_name:"Write",tool_input:{file_path:($c + "/a.js"),content:"x"}} else {prompt:$p} end)' \
      | CC_CLARIFY_GATE=on CLAUDE_PROJECT_DIR="$PJ" CLAUDE_PLUGIN_ROOT="${TM%/hooks/*}" TMPDIR="$OA" "$BASH_BIN" "${TM%/*}/clarify-gate.sh" 2>/dev/null; }
  cg_fire UserPromptSubmit >/dev/null; cg=$(cg_fire PreToolUse)
  case "$cg" in *'"permissionDecision":"deny"'*) pass "precedence: the clarify gate is armed whichever reminder won the turn" ;;
    *) fail "precedence: the clarify gate is armed whichever reminder won the turn" "the first write was let through: ${cg:-<silence>}" ;; esac

  # THE MISSION VERB (S3d): suppression alone would starve whichever voice ranks
  # last forever, because these directives are orthogonal concerns rather than
  # substitutes. The marker key carries the phase, so advancing the arc opens a
  # fresh claim namespace and the deferred voice gets its turn.
  # Sentinels sit in the legacy .claude/cc-phase/ here on purpose: a plugin from before 2026-11-14 wrote them there.
  PJ2="$WORK/prec2"; mkdir -p "$PJ2/.claude/cc-phase"
  TT="$(mktemp -d "$WORK/tt.XXXXXX")"
  printf '{"phase":"decide","owner":"x","session_id":"prec-1","started_at":"z"}' > "$PJ2/.claude/cc-phase/prec-1.json"
  d_ap=$(printf '{"prompt":"%s","session_id":"prec-1","cwd":"%s"}' "$PR" "$PJ2" \
      | CLAUDE_PLUGIN_ROOT="$ROOT/plugins/ccm-work/parts/approaches" TMPDIR="$TT" "$BASH_BIN" "$AP" 2>/dev/null)
  printf '{"phase":"understand","owner":"x","session_id":"prec-1","started_at":"z"}' > "$PJ2/.claude/cc-phase/prec-1.json"
  d_tm=$(printf '{"prompt":"%s","session_id":"prec-1","cwd":"%s"}' "$PR" "$PJ2" \
      | CLAUDE_PLUGIN_ROOT="$ROOT/plugins/ccm-work/parts/taskmaster" TMPDIR="$TT" "$BASH_BIN" "$TM" 2>/dev/null)
  [ -n "$d_ap" ] && pass "turn-taking: the phase's own voice speaks" \
    || fail "turn-taking: the phase's own voice speaks" "approaches silent at phase=decide"
  [ -n "$d_tm" ] && pass "turn-taking: a deferred voice RESURFACES when its phase arrives (S3d)" \
    || fail "turn-taking: a deferred voice resurfaces when its phase arrives" \
            "taskmaster still gagged by the previous phase's claim — suppression without turns"

  # TWO SESSIONS, ONE CLAIM NAMESPACE. The claim key is (session, prompt, phase). Until
  # taskmaster 0.56.0 the phase was whichever session's sentinel sat in the repo, so B
  # declaring a phase between two of A's hooks moved A's later hook into a fresh
  # namespace and both of A's voices spoke. Written through the real writer, so the old
  # repo-wide layout fails this case and the per-session one passes.
  PJ3="$WORK/prec3"; mkdir -p "$PJ3"
  TS="$(mktemp -d "$WORK/ts.XXXXXX")"
  s_fire() { # $1 plugin dir, $2 session
    printf '{"prompt":"%s","session_id":"%s","cwd":"%s"}' "$PR" "$2" "$PJ3" \
      | CLAUDE_PLUGIN_ROOT="$1" TMPDIR="$TS" "$BASH_BIN" "$1/hooks/remind.sh" 2>/dev/null; }
  s_tm=$(s_fire "$ROOT/plugins/ccm-work/parts/taskmaster" sA)
  "$BASH_BIN" "$ROOT/plugins/ccm-work/parts/taskmaster/scripts/phase-sentinel.sh" write decide --owner ccm-work:x --session sB --cwd "$PJ3" >/dev/null 2>&1
  s_ap=$(s_fire "$ROOT/plugins/ccm-work/parts/approaches" sA)
  s_bp=$(s_fire "$ROOT/plugins/ccm-work/parts/approaches" sB)
  [ -n "$s_tm" ] && pass "two sessions: A's best rank speaks" \
    || fail "two sessions: A's best rank speaks" "taskmaster silent for A — later cases are vacuous"
  [ -z "$s_ap" ] && pass "two sessions: B's phase does not enter A's claim key (A's worse rank still yields)" \
    || fail "two sessions: B's phase stays out of A's claim key" "approaches spoke for A after taskmaster claimed: $s_ap"
  [ -n "$s_bp" ] && pass "two sessions: B's own decide-phase voice speaks (neighbour)" \
    || fail "two sessions: B's own decide-phase voice speaks" "approaches silent for B at phase=decide"

  # Flat markers must be reclaimable by the SHIPPED sweep. A nested layout breaks it:
  # rmdir cannot remove a non-empty directory and -maxdepth 1 never descends, so every
  # (sid,prompt) pair would leak a marker forever and each leak is a permanent gag.
  SW="$(mktemp -d "$WORK/sw.XXXXXX")"; mkdir "$SW/cc-remind-999-rank-10" "$SW/cc-workprompt-999"
  find "$SW" -maxdepth 1 \( -name 'cc-remind-*' -o -name 'cc-workprompt-*' \) -type d -exec rmdir {} + 2>/dev/null
  [ -z "$(ls -A "$SW")" ] && pass "precedence: flat markers are reclaimed by the existing sweep" \
    || fail "precedence: flat markers are reclaimed by the existing sweep" "leaked: $(ls "$SW")"

  # No privileged voice: a worse rank speaks when taskmaster made no claim.
  if [ -f "$AD" ]; then
    NA="$(mktemp -d "$WORK/na.XXXXXX")"; na1=$(rk_fire "$ROOT/plugins/ccm-work/parts/approaches" "$NA")
    NB="$(mktemp -d "$WORK/nb.XXXXXX")"; nb1=$(rk_fire "$ROOT/plugins/ccm-work/parts/approaches" "$NB")
    { [ -n "$na1" ] && [ -n "$nb1" ]; } \
      && pass "precedence: resolves with no claim from taskmaster (S4)" \
      || fail "precedence: resolves with no claim from taskmaster" "a1=[$na1] b1=[$nb1]"
  fi
fi

if [ "$found" -eq 0 ]; then
  printf 'hook-guard-tests: no plugins/ccm-*/parts/*/hooks/remind.sh found under %s\n' "$ROOT" >&2
  exit 2
fi

# ---- boost hooks: fire on an invocation, stay silent on a pasted banner ---------
# One row per case: hook path | want (speak|note|silent) | prompt.
assert_boost() { # desc  hook  want  prompt
  local desc="$1" hook="$2" want="$3" prompt="$4" out rc_
  out="$(printf '%s' "$prompt" | jq -Rs '{prompt:.}' | "$BASH_BIN" "$hook" 2>/dev/null)"; rc_=$?
  if [ "$rc_" -ne 0 ]; then fail "$desc" "exit $rc_ (want 0 — boost hooks fail open)"; return; fi
  case "$want" in
    speak)  case "$out" in *' ACTIVE (model='*) pass "$desc" ;; *) fail "$desc" "wanted a directive, got: ${out:0:60}" ;; esac ;;
    note)   case "$out" in *' ACTIVE (model='*) fail "$desc" "a mention boosted: ${out:0:60}" ;; *'nothing is boosted'*) pass "$desc" ;; *) fail "$desc" "wanted the mention note, got: ${out:0:60}" ;; esac ;;
    silent) [ -z "$out" ] && pass "$desc" || fail "$desc" "wanted silence, spoke: ${out:0:60}…" ;;
  esac
}

boost_found=0
for spec in \
  "ccm-work/parts/taskmaster/hooks/ultra.sh|ultra-task|ULTRA-TASK ACTIVE" \
  "ccm-work/parts/taskmaster/hooks/ultra.sh|ultra-goal|ULTRA-GOAL ACTIVE" \
  "ccm-work/parts/task-runner/hooks/ultra-assess.sh|ultra-assess|ULTRA-ASSESS ACTIVE" \
  "ccm-design/parts/craft-layer/hooks/ultra-craft.sh|ultra-craft|ULTRA-CRAFT ACTIVE"
do
  rel="${spec%%|*}"; rest="${spec#*|}"; tok="${rest%%|*}"; banner="${rest#*|}"
  hook="$ROOT/plugins/$rel"
  [ -f "$hook" ] || continue
  boost_found=$((boost_found+1))
  assert_boost "$rel [$tok invocation]"        "$hook" speak  "$tok build the thing"
  # REGRESSION: harness vocabulary in the same prompt must not silence the hook. The token does not open these prompts, so they draw the note.
  assert_boost "$rel [$tok after ultracode]"   "$hook" note   "ultracode active — now $tok build the thing"
  assert_boost "$rel [$tok after ultrathink]"  "$hook" note   "ultrathink active, $tok build the thing"
  # Still refuses its own banner echoed back, and a negated mention.
  assert_boost "$rel [own banner pasted]"      "$hook" silent "$banner (model=auto, effort=xhigh) — $tok"
  assert_boost "$rel [negated]"                "$hook" silent "do not use $tok for this one"
  assert_boost "$rel [slash prompt]"           "$hook" silent "/ccm-work:task $tok build the thing"
  assert_boost "$rel [harness word alone]"     "$hook" silent "ultracode ultrathink refactor the auth module"
done

if [ "$boost_found" -eq 0 ]; then
  printf 'hook-guard-tests: no boost hooks found under %s/plugins\n' "$ROOT" >&2
  exit 2
fi
# The model reads the directive in the user's project, so the contract path it names is absolute (expandRoot).
hook="$ROOT/plugins/ccm-work/parts/task-runner/hooks/ultra-assess.sh"
if [ -f "$hook" ]; then
  p=$(cd "$WORK" && printf '%s' '{"prompt":"ultra-assess the auth module"}' | CLAUDE_PLUGIN_ROOT="$ROOT/plugins/ccm-work/parts/task-runner" "$BASH_BIN" "$hook" 2>/dev/null \
    | grep -oE 'contract \([^)]*\)' | sed 's/^contract (//; s/)$//')
  (cd "$WORK" && [ -f "$p" ]) && pass "ccm-work/parts/task-runner/hooks/ultra-assess.sh [contract path resolves outside the plugin]" \
    || fail "ccm-work/parts/task-runner/hooks/ultra-assess.sh [contract path resolves outside the plugin]" "named: ${p:-<none>}"
fi
for spec in "ccm-design/parts/craft-layer/hooks/ultra-craft.sh|ultra-craft" "ccm-work/parts/taskmaster/hooks/ultra.sh|ultra-task"; do
  rel="${spec%%|*}"; tok="${spec#*|}"; hook="$ROOT/plugins/$rel"
  [ -f "$hook" ] || continue
  cited=$(cd "$WORK" && printf '{"prompt":"%s the auth module"}' "$tok" | CLAUDE_PLUGIN_ROOT="$ROOT/plugins/${rel%/hooks/*}" "$BASH_BIN" "$hook" 2>/dev/null \
    | grep -oE '[^ (]*skills/[^ );,]*\.md')
  bad=$(printf '%s\n' "$cited" | while IFS= read -r p; do [ -z "$p" ] || (cd "$WORK" && [ -f "$p" ]) || printf ' %s' "$p"; done)
  [ -n "$cited" ] && [ -z "$bad" ] && pass "$rel [every skill file it cites resolves outside the plugin]" \
    || fail "$rel [every skill file it cites resolves outside the plugin]" "unresolved:${bad:- <none cited>}"
done

# ---- PHASE SENTINEL (spec §4.3 / card C4) -----------------------------------
# The reader contract in full. Every branch below except "out of phase" must let
# the hook SPEAK: the sentinel only ever narrows, so a missing, foreign, stale or
# malformed one leaves today's behaviour untouched. The out-of-phase case is S9 —
# the live defect this work started from, where taskmaster's "before the first
# code edit" directive fires on turn 40 of a registered execution run.
#
# Why staleness is asserted on BOTH sides: a sentinel that never expires mutes the
# channel in every future session of that project with no symptom, which is worse
# than the defect it fixes. The precedent it replaces says so itself —
# candor's Stop gate, clause 4 (completion-gate.sh:71 at the time), "Nothing clears it".
TM="$ROOT/plugins/ccm-work/parts/taskmaster/hooks/remind.sh"
FT="$ROOT/plugins/ccm-work/parts/approaches/hooks/consult-remind.sh"
if [ -f "$TM" ] && [ -f "$FT" ]; then
  PP='implement a stripe billing integration'
  ph_dir() { PD="$WORK/phase-$1"; mkdir -p "$PD/.cc-artifacts/cc-phase"; }
  ph_write() { printf '%s' "$2" > "$PD/.cc-artifacts/cc-phase/$1.json"; }   # $1 = the writing session's key
  ph_fire() { # $1 plugin dir, $2 hook, $3 prompt
    printf '{"prompt":"%s","session_id":"ph-A","cwd":"%s"}' "$3" "$PD" \
      | CLAUDE_PLUGIN_ROOT="$1" TMPDIR="$(mktemp -d "$WORK/tmp.XXXXXX")" "$BASH_BIN" "$2" 2>/dev/null
  }
  ph_expect() { # $1 label, $2 speak|silent, $3 output
    local got=silent; [ -n "$3" ] && got=speak
    if [ "$got" = "$2" ]; then pass "phase: $1"; else fail "phase: $1" "wanted $2, got $got"; fi
  }

  ph_dir absent
  ph_expect "no sentinel -> speaks (status quo preserved)" speak "$(ph_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$TM" "$PP")"

  ph_dir inphase
  ph_write ph-A '{"phase":"understand","owner":"ccm-work:task","session_id":"ph-A","started_at":"z"}'
  ph_expect "in phase -> speaks" speak "$(ph_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$TM" "$PP")"

  ph_dir outphase
  ph_write ph-A '{"phase":"build","owner":"ccm-work:run","session_id":"ph-A","started_at":"z"}'
  ph_expect "OUT of phase -> stands down (S9)" silent "$(ph_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$TM" "$PP")"

  ph_dir foreign
  ph_write OTHER-SESSION '{"phase":"build","owner":"ccm-work:run","session_id":"OTHER-SESSION","started_at":"z"}'
  ph_expect "another session's sentinel -> ignored, speaks" speak "$(ph_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$TM" "$PP")"

  ph_dir malformed
  ph_write ph-A '{"phase":"build","session_id":"ph-A"'
  ph_expect "malformed sentinel -> fail open, speaks" speak "$(ph_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$TM" "$PP")"

  ph_dir stale
  ph_write ph-A '{"phase":"build","owner":"x","session_id":"ph-A","started_at":"z"}'
  ph_write dead-B '{"phase":"build","owner":"x","session_id":"dead-B","started_at":"z"}'
  ph_write live-C '{"phase":"build","owner":"x","session_id":"live-C","started_at":"z"}'
  touch -t 200001010000 "$PD/.cc-artifacts/cc-phase/ph-A.json" "$PD/.cc-artifacts/cc-phase/dead-B.json"
  ph_expect "stale sentinel -> speaks" speak "$(ph_fire "$ROOT/plugins/ccm-work/parts/taskmaster" "$TM" "$PP")"
  if [ -f "$PD/.cc-artifacts/cc-phase/ph-A.json" ] || [ -f "$PD/.cc-artifacts/cc-phase/dead-B.json" ]; then
    fail "phase: stale sentinels are unlinked, this session's and a dead one's" "an expired sentinel survived the read"
  else
    pass "phase: stale sentinels are unlinked, this session's and a dead one's"
  fi
  [ -f "$PD/.cc-artifacts/cc-phase/live-C.json" ] && pass "phase: another session's live sentinel survives the sweep" \
    || fail "phase: another session's live sentinel survives the sweep" "the read deleted a live sentinel"

  ph_dir anylane
  ph_write ph-A '{"phase":"build","owner":"x","session_id":"ph-A","started_at":"z"}'
  ph_expect "lane=any is a guard -> never stands down" speak \
    "$(ph_fire "$ROOT/plugins/ccm-work/parts/approaches" "$FT" 'rm -rf node_modules')"
fi

# ---- THE ARC ACTUALLY ADVANCES ----------------------------------------------
# Drives the REAL reminder hooks against phases REAL commands write, and asserts a
# phase-owning voice still gets its turn. The first cut of the guard compared the
# lane and the sentinel for string equality, and the two vocabularies are disjoint —
# commands write shape/build/ship, advisories declared understand/decide — so `want =
# have` was unreachable and ANY sentinel muted every phase-owning hook, leaving only
# `any` lanes. That is a global mute wearing the name turn-taking, and the earlier
# fixtures could not see it because they fed `understand` and `decide`, values nothing
# in the tree ever writes. Fixtures must use values the shipped writers actually emit.
if [ -f "$TM" ] && [ -f "$FT" ]; then
  ARC_P='implement a rate limiter for our billing api, the docs integration is still failing, rm -rf node_modules'
  arc_speaks() { # $1 phase ("" = no sentinel) -> space-joined hooks that spoke
    local ph="$1" d out spoke=""
    d="$(mktemp -d "$WORK/arc.XXXXXX")"; mkdir -p "$d/.cc-artifacts/cc-phase"
    [ -n "$ph" ] && printf '{"phase":"%s","owner":"x","session_id":"ARC","started_at":"z"}' "$ph" \
      > "$d/.cc-artifacts/cc-phase/ARC.json"
    # approaches carries two reminder hooks: its any-lane consult guard is listed by file
    # so the ship-phase assertion below names a guard, not the decide-phase voice.
    local hook
    for hook in "$TM" "$AP" "$FT" "$AD" "$DBR"; do
      [ -f "$hook" ] || continue
      out=$(printf '{"prompt":"%s","session_id":"ARC","cwd":"%s"}' "$ARC_P" "$d" \
        | CLAUDE_PLUGIN_ROOT="${hook%/hooks/*}" TMPDIR="$(mktemp -d "$WORK/at.XXXXXX")" \
          "$BASH_BIN" "$hook" 2>/dev/null)
      [ -n "$out" ] && spoke="$spoke ${hook#*/parts/}"
    done
    printf '%s' "$spoke"
  }

  arc_none=$(arc_speaks "")
  arc_build=$(arc_speaks build)
  arc_ship=$(arc_speaks ship)

  case "$arc_none" in *taskmaster*) pass "arc: no sentinel leaves every voice eligible" ;;
    *) fail "arc: no sentinel leaves every voice eligible" "taskmaster silent with no sentinel: [$arc_none]" ;; esac

  # The defect this guard exists to kill: clarify-the-requirements on turn 40 of a build.
  case "$arc_build" in *taskmaster*) fail "arc: phase=build mutes the clarify directive" "taskmaster spoke at build: [$arc_build]" ;;
    *) pass "arc: phase=build mutes the clarify directive" ;; esac

  # And the half that proves it is turn-taking rather than a global mute.
  case "$arc_build" in *api-design*) pass "arc: phase=build still lets a build-phase voice speak" ;;
    *) fail "arc: phase=build still lets a build-phase voice speak" "nothing but guards spoke at build: [$arc_build] — the arc is a mute, not a rota" ;; esac

  case "$arc_ship" in *consult-remind*) pass "arc: an any-lane guard speaks at every phase" ;;
    *) fail "arc: an any-lane guard speaks at every phase" "guards silent at ship: [$arc_ship]" ;; esac

  if [ "$arc_none" = "$arc_build" ]; then
    fail "arc: advancing the phase changes who speaks" "identical at no-sentinel and build: [$arc_build]"
  else
    pass "arc: advancing the phase changes who speaks"
  fi
fi

if [ "$rc" -eq 0 ]; then
  printf '\nAll %d reminder hooks passed guard cases (slash / empty / no-jq); %d boost hooks passed trigger cases.\n' "$found" "$boost_found"
else
  printf '\nSome guard-case asserts FAILED.\n'
fi
exit $rc
