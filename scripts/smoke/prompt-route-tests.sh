#!/usr/bin/env bash
# scripts/smoke/prompt-route-tests.sh
#
# The skill-router's tool-fit check (hooks/route-prompt.sh).
#
# SCOPE, stated up front so nobody reads this harness as more than it is: the hook
# does not choose a command. It injects the rules for judging and points at the host's
# own command listing; the routing verdict is the MODEL's, and a judgment cannot be
# asserted by a shell test. What is gated here is the mechanism around the judgment —
# that the directive carries the discipline that keeps it from nagging; that every
# guard silences the hook; that it costs its tokens once per session (once more on a design pivot). Which command
# the model then picks is recorded (no reviewer grades it), per CLAUDE.md's has-teeth convention. Do not
# add a test here that claims otherwise.
#
# The hook BUILT a 60-row catalog until 2026-09-22, and the assertions that measured
# it (row count, entries resolving, installed-scoping, per-repo stack filtering) were
# removed with it — see the two paragraphs below marking where they stood.
#
# Half B calls the two gates that keep the mechanism honest — pc_route_prompt_literals
# (no literal command token in the hook) and pc_route_prompt_greps (no fifth routing
# pattern growing back in shell) — on planted copies, and checks validate.sh's wiring.
#
# Half C is the reminder hooks, not this one, and is here because it is the other
# half of a single change: the work-shaped gate was widened to let symptom phrasing
# through, and a moment nothing owns is not worth reaching.
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${CHASSIS_ROOT:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
cd "$ROOT" || exit 2
BASH_BIN="$(command -v bash)"

SR="plugins/skill-router"
HOOK="$ROOT/$SR/hooks/route-prompt.sh"
[ -f "$HOOK" ] || { printf 'prompt-route-tests: no %s\n' "$HOOK" >&2; exit 2; }

WORK="$(mktemp -d)" || exit 2
HB="$WORK/route-prompt.sh.bak"
cp "$HOOK" "$HB" || exit 2
cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

rc=0
pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n      %s\n' "$1" "${2:-}"; rc=1; }

NOJQ="$WORK/nojq-bin"; mkdir -p "$NOJQ"
for u in cat grep sed awk tr head cut env sh expr dirname basename printf mkdir find cksum; do
  p="$(command -v "$u" 2>/dev/null)" && ln -s "$p" "$NOJQ/$u" 2>/dev/null
done
if PATH="$NOJQ" command -v jq >/dev/null 2>&1; then
  printf 'prompt-route-tests: could not build a jq-free PATH; aborting\n' >&2; exit 2
fi

# Every call needs its OWN session id and TMPDIR: the hook injects once per session,
# so a shared session would silence every case after the first. The counter lives in a
# FILE, not a variable — run_hook is called inside $( ), and a variable incremented in a
# subshell never reaches the parent (which is exactly how the first draft of this
# harness reported three false silences).
COUNTER="$WORK/n"; printf '0' > "$COUNTER"
run_hook() { # run_hook <prompt> <root> [env...] -> hook stdout
  local prompt="$1" root="$2"; shift 2
  local n; n=$(( $(cat "$COUNTER") + 1 )); printf '%s' "$n" > "$COUNTER"
  local box="$WORK/box-$n"; mkdir -p "$box"
  # HOST-SHAPED PAYLOAD: transcript_path is sent, and it is load-bearing.
  # route-prompt.sh keys its pending-signal flush on `.transcript_path //
  # .session_id` — the same key route.sh writes — so a payload carrying only
  # session_id grades the FALLBACK branch and this harness would report green on
  # a hook that never finds its state file. That is exactly how the writer/reader
  # key mismatch shipped: every assertion here passed while the flush was dead.
  # `pc_harness_payload` fails this file if the field goes away again.
  local tp="$box/transcript-sess-$n.jsonl"; printf '%s' "${SEED_TX:+$SEED_TX$'\n'}" > "$tp"
  printf '%s' "$prompt" | jq -Rs --arg s "sess-$n" --arg tp "$tp" \
      '{prompt:., session_id:$s, transcript_path:$tp}' \
    | env TMPDIR="$box" CLAUDE_PLUGIN_ROOT="$root" "$@" "$BASH_BIN" "$HOOK" 2>/dev/null
}

want_fires() { # desc  prompt
  local out; out="$(run_hook "$2" "$ROOT/$SR")"
  [ -n "$out" ] && pass "$1" || fail "$1" "wanted the catalog, hook stayed silent"
}
want_silent() { # desc  prompt  [env...]
  local desc="$1" prompt="$2"; shift 2
  local out; out="$(run_hook "$prompt" "$ROOT/$SR" "$@")"
  [ -z "$out" ] && pass "$desc" || fail "$desc" "wanted silence, spoke ${#out} bytes"
}

printf '== half A: when it fires ==\n'
want_fires "work-shaped: build"    "build a landing page for a B2B marketing agency"
want_fires "work-shaped: fix"      "fix the crash on checkout submit"
want_fires "work-shaped: review"   "review my diff before I push"
want_fires "names a tool"          "run taskmaster: create a marketing landing page"

# SYMPTOM PHRASING. Nine realistic incident prompts were run against the gate as it
# stood; these seven were dropped and only `fix …` / `debug …` got through. Asserted
# one by one, not as a batch: a batch that goes red names none of the phrasings that
# regressed, and each of these is a different shape (question, state, status code,
# comparative, past tense, imperative, adverb-tailed).
want_fires "symptom: why is … broken" "why is the checkout page broken"
want_fires "symptom: is down"         "production is down"
want_fires "symptom: 500s"            "users are seeing 500s on login"
want_fires "symptom: got slow"        "this query got really slow after the last release"
want_fires "symptom: regressed"       "something regressed in the cart total"
want_fires "symptom: investigate"     "investigate the memory leak"
want_fires "symptom: keeps failing"   "the payment webhook keeps failing intermittently"
# The weak tier must still reach real symptoms after the state-verb bound below.
want_fires "weak tier: are failing"   "the tests are failing on CI"
want_fires "weak tier: went down"     "the site went down after the deploy"
want_fires "weak tier: am stuck"      "i am stuck on this migration"

printf '== half A: guards ==\n'
want_silent "not work-shaped"     "what time does the standup start"
# THE OTHER DIRECTION, and the reason it exists: the symptom tier above was first
# written with `down`, `slow`, `broken`, `leak` and `stuck` matching bare, which
# made `scroll down and tell me what you see` and `the meeting ran slow today`
# work-shaped. A regex matching everything passes every want_fires above, so a
# gate asserted in one direction only is half-asserted. These pin the state-verb
# bound: each carries a weak token with NO state verb in front of it.
want_silent "weak tier: scroll down"  "scroll down and tell me what you see"
want_silent "weak tier: ran slow"     "the meeting ran slow today"
want_silent "weak tier: slow down"    "lets slow down and talk about scope first"
want_silent "chat: acknowledgement"   "thanks, that looks good"
want_silent "chat: question about code" "what does this function do"
want_silent "chat: question about history" "who wrote this file"
# V-16 (2026-10-13 retro): the check fired on a question, a hands-off ask and chat naming an error or a crash.
# Each fixture is synthetic, in the shape of a measured prompt; the work-shaped neighbours below still fire.
want_silent "question: ?-ended error report" "the VM manager will not start and shows errors?"
want_silent "question: hands-off ask"        "quick question first, don't work on anything yet: why is the nightly import slow"
want_silent "chat: bare error"               "that error message in the log is from the old version"
want_silent "chat: bare crash"               "the crash report from yesterday is in the channel"
want_fires  "symptom: keeps crashing"        "the worker keeps crashing on startup"
want_fires  "work: fix the crash"            "fix the crash in the export job"
want_fires  "work: a negated detail is still work" "fix the login bug but don't touch the API"
want_silent "question: measured error report" "GNOME boxes doesn't work, for some reason, I get errors?"
# Wave-2 review: each fired before V-16 and went silent with it. An error after a state verb or `throw` is an incident; a
# hands-off phrase about another object is a constraint; a polite request or a why-diagnosis ending in `?` is an ask.
want_fires  "symptom: getting an error"      "I'm getting an error when saving the profile form"
want_fires  "symptom: throws errors"         "the export throws errors for large files"
want_fires  "work: hands-off names another object" "build the export job; do not work on the legacy importer"
want_fires  "work: please don't change … in a path" "Please don't change anything in vendor/ — implement the hook in app/"
want_fires  "request: can you fix …?"        "can you fix the login bug?"
want_fires  "request: could you add …?"      "could you add pagination to the users endpoint?"
want_fires  "request: why is … returning 500s?" "why is the checkout returning 500s?"
want_fires  "request: failing, can you take a look?" "the tests are failing, can you take a look?"
# Range review: each fired before V-16 and went silent with it. A `?`-ended prompt naming a strong-tier word, or asking why,
# someone or for an idea, is an ask; a hands-off clause silences only when no strong-tier word stands outside it.
want_fires  "request: why isn't … passing?"     "why isn't the build passing after the refactor?"
want_fires  "request: why doesn't … finish?"    "why doesn't the deploy finish?"
want_fires  "request: why won't … load?"        "why won't the page load after the deploy?"
want_fires  "request: is it possible to add …?" "is it possible to add pagination to the users endpoint?"
want_fires  "request: would it be possible to fix …?" "would it be possible to fix the login bug?"
want_fires  "request: any chance you could add …?" "any chance you could add dark mode?"
want_fires  "request: broken, can someone look?" "the checkout is broken, can someone look?"
want_fires  "request: failing — any idea?"      "tests are failing after the merge — any idea?"
want_fires  "request: fix it, ok?"              "fix it, ok?"
want_fires  "request: an incident question naming a strong symptom" "what's causing the 500s?"
want_fires  "work: refactor, but don't touch anything yet in …" "Refactor the importer, but don't touch anything yet in the exporter"
want_fires  "work: fix first, don't work on it until …" "Fix the failing parser tests first and don't work on it until they pass"
want_fires  "work: implement …, never work on that" "implement the hook in app/, never work on that"
# Tier 2 review: a strong-tier noun outside the hands-off clause re-fired the check; only an ask counts there, a match opening a
# clause or following to, please, a modal or a conjunction.
want_silent "question: hands-off beside a question naming a noun" "I got a question about the deploy, don't work on it"
want_silent "question: hands-off first, a question naming a noun" "don't work on anything yet, I have a question about the test setup"
want_fires  "work: I need you to build …, but don't change anything yet" "I need you to build the export, but don't change anything yet"
want_fires  "work: don't work on it yet, but plan …" "don't work on it yet, but plan the migration to Postgres"
# A paste is reference: verbs only inside it do not make the prompt work, nor does it push typed text out of the 400-char head.
want_silent "paste: verbs only inside a paste" 'FYI only, no action: <pasted_content id="1">npm ERR! build failed while we deploy to staging</pasted_content> that is from the CI run last night'
want_fires  "paste: an ask after a long paste" "$(printf '<pasted_content id="2">%0500d</pasted_content>\nfix the importer' 0)"
want_fires  "paste: a paste alone is read whole" '<pasted_content id="3">npm ERR! build failed while we deploy to staging</pasted_content>'
want_silent "slash prompt"        "/taskmaster:task build a landing page"
want_silent "meta: about the hook" "disable the router hook that injects the catalog"
want_silent "own output echoed"   "[skill-router] If the user named a tool and a listed command fits the ask better, ask once which to use."
want_silent "CC_ROUTE=off"        "build a landing page" CC_ROUTE=off
want_silent "CC_REMIND=off"       "build a landing page" CC_REMIND=off
# A /loop or ScheduleWakeup re-fire (2026-10-15): a host tick is a frame; a re-fired prompt is found by the call that scheduled
# it in the transcript (SEED_TX seeds run_hook's transcript). A typed prompt beside that call is still the user's.
want_silent "/loop tick: dynamic pacing" "$(printf '# Autonomous loop tick (dynamic pacing)\n\nRun the autonomous check; fix the failing build.')"
SEED_TX='{"type":"assistant","message":{"content":[{"type":"tool_use","id":"w1","name":"ScheduleWakeup","input":{"delaySeconds":1200,"reason":"fallback","prompt":"check whether the import agents finished, then fix the failing build"}}]}}'
want_silent "ScheduleWakeup re-fire" "check whether the import agents finished, then fix the failing build"
want_fires  "typed prompt beside a wakeup" "fix the failing build"
SEED_TX=""

box="$WORK/nojq-box"; mkdir -p "$box"
out=$(printf '{"prompt":"build a landing page","session_id":"nojq"}' \
  | env TMPDIR="$box" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" PATH="$NOJQ" "$BASH_BIN" "$HOOK" 2>/dev/null); jrc=$?
if [ "$jrc" -eq 0 ] && [ -z "$out" ]; then pass "no-jq fail-open"; else fail "no-jq fail-open" "exit $jrc, out: ${out:0:60}"; fi

# once per session: same session id, same TMPDIR — the catalog is context-resident
# after the first injection, so a second copy is pure waste.
box="$WORK/once"; mkdir -p "$box"
J='{"prompt":"build a landing page","session_id":"once"}'
o1=$(printf '%s' "$J" | env TMPDIR="$box" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" "$BASH_BIN" "$HOOK" 2>/dev/null)
o2=$(printf '%s' "$J" | env TMPDIR="$box" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" "$BASH_BIN" "$HOOK" 2>/dev/null)
[ -n "$o1" ] && pass "first prompt injects" || fail "first prompt injects" "silent"
[ -z "$o2" ] && pass "second prompt yields" || fail "second prompt yields" "injected twice"

# The re-fire test reads the whole transcript, so it runs only once the check would speak: a later work prompt in the session
# greps no transcript, and a re-fire that came first leaves the marker for the next typed ask.
box="$WORK/once-tx"; mkdir -p "$box/bin"; tp="$box/transcript.jsonl"; log="$box/grep.log"
printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"w3","name":"ScheduleWakeup","input":{"delaySeconds":900,"reason":"fallback","prompt":"then fix the failing build"}}]}}' > "$tp"
printf '#!/bin/bash\nprintf "%%s\\n" "$*" >> "$GREP_LOG"\nexec %s "$@"\n' "$(command -v grep)" > "$box/bin/grep"; chmod +x "$box/bin/grep"
tx_hook() { jq -cn --arg p "$1" --arg tp "$tp" '{prompt:$p,session_id:"once-tx",transcript_path:$tp}' \
  | env TMPDIR="$box" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" PATH="$box/bin:$PATH" GREP_LOG="$log" "$BASH_BIN" "$HOOK" 2>/dev/null; }
o1=$(tx_hook "then fix the failing build"); o2=$(tx_hook "build a landing page"); : > "$log"; o3=$(tx_hook "add a pricing page")
[ -z "$o1" ] && [ -n "$o2" ] && pass "a re-fire first leaves the marker for the typed ask" \
  || fail "a re-fire first leaves the marker for the typed ask" "re-fire ${#o1} bytes, typed ask ${#o2} bytes"
[ -s "$log" ] && ! grep -qF -- "$tp" "$log" && [ -z "$o3" ] && pass "a later work prompt reads no transcript" \
  || fail "a later work prompt reads no transcript" "transcript grepped $(grep -cF -- "$tp" "$log" 2>/dev/null) time(s), ${#o3} bytes"

# UNWRITABLE TMPDIR MUST STILL INJECT. The dedup above and this case are the two
# outcomes of one failed `mkdir`, and the hook used to answer both with `exit 0`:
# marker exists (suppress, correct) and marker CANNOT exist (suppress, wrong — the
# catalog is then lost on every prompt of every session, silently). Only the pair
# pins the behaviour; asserting the dedup alone passes on the broken version, which
# is why it is asserted here and not left to the case above. route.sh:156 is the
# doctrine being enforced: an unwritable state dir must not swallow the payload.
ro="$WORK/ro"; mkdir -p "$ro"; chmod 500 "$ro" 2>/dev/null
if mkdir "$ro/probe" 2>/dev/null; then
  rmdir "$ro/probe" 2>/dev/null
  printf 'SKIP: TMPDIR still writable after chmod 500 (running as root?) — fail-open case not graded\n'
else
  oro=$(printf '{"prompt":"build a landing page","session_id":"ro"}' \
    | env TMPDIR="$ro" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" "$BASH_BIN" "$HOOK" 2>/dev/null)
  [ -n "$oro" ] && pass "unwritable TMPDIR still injects (fail open)" \
    || fail "unwritable TMPDIR still injects (fail open)" "marker write failed and the catalog went with it"
fi
chmod 700 "$ro" 2>/dev/null

# A plain FILE squatting the marker path must SUPPRESS, not inject-forever: with
# `[ -d ]` it fell through both branches and 9 KB re-injected on every prompt.
# Suppression (not injection) is asserted because the state is unusable — one
# lost catalog beats a per-prompt payload — and the fail-open case above already
# pins the genuinely-vacant-path behaviour.
sq="$WORK/squat"; mkdir -p "$sq"
sqj='{"prompt":"build a landing page","session_id":"squat"}'
touch "$sq/cc-route-catalog-$(printf '%s' squat | cksum | cut -d' ' -f1)"
osq=$(printf '%s' "$sqj" | env TMPDIR="$sq" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" "$BASH_BIN" "$HOOK" 2>/dev/null)
[ -z "$osq" ] && pass "file squatting the marker suppresses (no per-prompt re-injection)" \
  || fail "file squatting the marker suppresses" "injected ${#osq} bytes past a squatted marker"

# A design pivot (2026-12-21, acme review R3): after an engineering-framed first prompt the hook stayed silent for the rest of a
# 26-hour build, so the user's three look judgements below, verbatim, drew no line and no craft command was named. Each runs in its
# own session after a first work prompt took the catalog marker: it speaks the scoped line once, and a second pivot stays silent.
in_session() { # box prompt -> hook stdout; host-shaped payload, one session per box
  jq -cn --arg p "$2" --arg tp "$1/transcript.jsonl" --arg c "$1" \
      '{hook_event_name:"UserPromptSubmit",prompt:$p,session_id:"pivot",transcript_path:$tp,cwd:$c,permission_mode:"default"}' \
    | env TMPDIR="$1" CLAUDE_PLUGIN_ROOT="$ROOT/$SR" "$BASH_BIN" "$HOOK" 2>/dev/null
}
FIRST="build the marketing site with SSR, SEO and Cloudflare deploys, plan accordingly"
PIVOTS=("You are rushing to deploy, the site looks empty and generic" \
        "in terms of design, not quite there I think, lets design pages first at /design we also want some custom graphics, and motion" \
        "I think more in 4, we can polish it more, also the font is ugly, some of it screams AI")
for i in 0 1 2; do
  box="$WORK/pivot-$i"; mkdir -p "$box"
  o0=$(in_session "$box" "$FIRST"); o1=$(in_session "$box" "${PIVOTS[$i]}"); o2=$(in_session "$box" "${PIVOTS[$(( (i + 1) % 3 ))]}")
  if [ -n "$o0" ] && printf '%s' "$o1" | grep -qF 'The user is judging the look' \
     && printf '%s' "$o1" | grep -qF 'otherwise say nothing about commands' && [ -z "$o2" ]; then
    pass "design pivot $((i + 1)) speaks once after the first prompt"
  else
    fail "design pivot $((i + 1)) speaks once after the first prompt" "first ${#o0} bytes; pivot: ${o1:-<silence>}; second pivot ${#o2} bytes"
  fi
done
# A look word needs a UI noun: a CI log is not the look, nor is code that reads or looks like a template. A work prompt with no look word is no pivot.
for i in 1 2 3 4; do
  case $i in 1) p="fix the failing test in waitlist.ts" ;; 2) p="the CI log is ugly" ;;
    3) p="it reads a template from disk and crashes" ;; 4) p="this looks like a template literal bug" ;; esac
  box="$WORK/pivot-neg-$i"; mkdir -p "$box"
  o0=$(in_session "$box" "$FIRST"); o1=$(in_session "$box" "$p")
  [ -n "$o0" ] && [ -z "$o1" ] && pass "no pivot: $p" || fail "no pivot: $p" "first ${#o0} bytes, then spoke: ${o1:-<silence>}"
done
# The two markers are separate: a pivot before any work prompt speaks, and the first work prompt still gets the general line.
box="$WORK/pivot-first"; mkdir -p "$box"
o1=$(in_session "$box" "${PIVOTS[2]}"); o2=$(in_session "$box" "$FIRST")
printf '%s' "$o1" | grep -qF 'The user is judging the look' && printf '%s' "$o2" | grep -qF 'If the user named a tool' \
  && pass "a pivot before any work prompt leaves the general line for the first one" \
  || fail "a pivot before any work prompt leaves the general line for the first one" "pivot: ${o1:-<silence>}; work: ${o2:-<silence>}"

printf '== half A: directive content ==\n'
# THE CATALOG IS GONE, and with it the three assertions that measured it: line count,
# every entry resolving to a command file, and installed-scoping. route-prompt.sh no
# longer builds a 60-row copy of the host's own listing (5,071 of 6,784 chars, a
# truncated duplicate that grew with every plugin added —
# rationale/specialist-panel-2026-09-22.md #38); it points at the listing instead. An
# assertion that a catalog has 20+ rows is now a test that the defect is still there.
# What survives is the half that was never about the rows: the anti-nag discipline,
# which is the reason this hook may speak at all.
cat_out="$(run_hook "build a landing page for a B2B marketing agency" "$ROOT/$SR")"
for phrase in "named a tool" "fits the ask better" "ask once" \
              "If none was named and one clearly fits, name it in one line after any open questions" \
              "otherwise say nothing about commands" '`goal-lean`' '`Goal: true`' \
              "pick the better fit, say so, and add it to the run's decision log"; do
  printf '%s' "$cat_out" | grep -qF "$phrase" \
    && pass "directive carries: $phrase" || fail "directive carries: $phrase" "missing"
done

printf '== half C: the incident moment has an owner ==\n'
# These four cases exercise plugins/*/hooks/remind.sh, not the hook this file is
# named for. Each hook gets its OWN TMPDIR: reminder hooks share one per-prompt
# mkdir marker, so a shared sandbox would measure scheduling order instead of the
# trigger, which is the exact confusion this split was made to remove.
DBG="$ROOT/plugins/debugging/hooks/remind.sh"
FT="$ROOT/plugins/approaches/hooks/consult-remind.sh"   # fresh-take's reminder until 2026-09-14

run_remind() { # run_remind <hook> <prompt> -> hook stdout
  local hook="$1" prompt="$2"
  local n; n=$(( $(cat "$COUNTER") + 1 )); printf '%s' "$n" > "$COUNTER"
  local box="$WORK/rbox-$n"; mkdir -p "$box"
  local tp="$box/transcript-rsess-$n.jsonl"; : > "$tp"
  printf '%s' "$prompt" | jq -Rs --arg s "rsess-$n" --arg tp "$tp" \
      '{prompt:., session_id:$s, transcript_path:$tp}' \
    | env TMPDIR="$box" "$BASH_BIN" "$hook" 2>/dev/null
}

if [ -f "$DBG" ] && [ -f "$FT" ]; then
  STUCK="the login test is still failing"
  out="$(run_remind "$DBG" "$STUCK")"
  printf '%s' "$out" | grep -qF '/debugging:debug' \
    && pass "debugging fires on the stuck moment and names its command" \
    || fail "debugging fires on the stuck moment" "wanted /debugging:debug, got: ${out:-<silence>}"
  out="$(run_remind "$FT" "$STUCK")"
  [ -z "$out" ] && pass "the consult reminder yields the stuck moment to debugging" \
    || fail "the consult reminder yields the stuck moment" "both hooks still claim it: $out"

  # The destructive branch is KEPT, deliberately. command-guard is PreToolUse and so
  # fires only once the model has already composed the call; this is the only signal
  # that reaches the user before the proposal exists. Its MESSAGE moved, not its
  # trigger — deleting the branch would have been the cheaper edit and the wrong one.
  out="$(run_remind "$FT" "rm -rf node_modules")"
  if [ -n "$out" ]; then
    pass "the consult reminder still fires on a destructive token"
    printf '%s' "$out" | grep -qF 'stronger-model' \
      && fail "destructive line is re-pointed" "still sells a stronger-model take: $out" \
      || pass "destructive line no longer sells a stronger-model take"
    printf '%s' "$out" | grep -qF 'a blind second opinion can help (/approaches:consult).' \
      && pass "destructive line stays advisory and names its command" \
      || fail "destructive line stays advisory" "got: $out"
  else
    fail "the consult reminder still fires on a destructive token" "the sole pre-proposal signal is gone"
  fi
else
  fail "incident-moment hooks present" "missing $DBG or $FT"
fi

printf '== half B: the route-prompt gates ==\n'
# PLANT INTO A COPY, NEVER THE LIVE TREE. The previous version appended to the real
# plugins/skill-router/hooks/route-prompt.sh and restored it with cp; a killed run, a
# timeout or two overlapping runs left the plant on disk, and the restore once silently
# reverted a completed feature. The two gates are pc_route_prompt_literals and
# pc_route_prompt_greps (scripts/lib/plugin-checks.sh), called here on copies under
# $WORK; validate.sh's wiring of them is checked by text. The end-to-end run — validate.sh
# printing both FAIL strings on a planted mirror — is scripts/smoke/validate-fixtures/parity-check.sh.
. "$ROOT/scripts/lib/plugin-checks.sh" || exit 2

LIT="$WORK/route-prompt-literal.sh"
cp "$HOOK" "$LIT" && printf 'echo /taskmaster:task\n' >> "$LIT"
out=$(pc_route_prompt_literals "$LIT"); grc=$?
[ "$grc" -eq 1 ] && [ "$out" = "/taskmaster:task" ] && pass "literal command token" \
  || fail "literal command token did not fire" "wanted rc 1 and /taskmaster:task, got rc $grc: $out"

# The FAIL string embeds this list; the inline gate joined it with `$(echo $prompt_lits)`.
printf 'echo /zeta:run /alpha:go\n' >> "$LIT"
out=$(pc_route_prompt_literals "$LIT"); grc=$?
[ "$grc" -eq 1 ] && [ "$out" = "/alpha:go /taskmaster:task /zeta:run" ] && pass "several tokens: sorted, one line, single spaces" \
  || fail "several tokens: sorted, one line, single spaces" "wanted rc 1 and '/alpha:go /taskmaster:task /zeta:run', got rc $grc: $out"

# a fifth prompt-matching grep = a routing table regrowing in shell
FIFTH="$WORK/route-prompt-fifth.sh"
cp "$HOOK" "$FIFTH" \
  && printf '%s\n' 'printf '"'"'%s'"'"' "$head" | grep -qiE "landing page" && exit 0' >> "$FIFTH"
out=$(pc_route_prompt_greps "$FIFTH"); grc=$?
[ "$grc" -eq 1 ] && [ "$out" = "5" ] && pass "extra prompt pattern" \
  || fail "extra prompt pattern did not fire" "wanted rc 1 and 5, got rc $grc: $out"

lout=$(pc_route_prompt_literals "$HOOK"); lrc=$?
gout=$(pc_route_prompt_greps "$HOOK"); grc=$?
[ "$lrc" -eq 0 ] && [ -z "$lout" ] && [ "$grc" -eq 0 ] && [ -z "$gout" ] && pass "clean hook is clean" \
  || fail "clean hook is clean" "literals rc $lrc: $lout; greps rc $grc: $gout"

# The inline gate's `grep -c … || echo 0` turned a zero count into "0\n0" and a false FAIL.
NOGREP="$WORK/route-prompt-nogrep.sh"
grep -v 'printf .%s. "\$head" | grep' "$HOOK" > "$NOGREP"
left=$(grep -F '"$head" | grep' "$NOGREP")
if [ -n "$left" ]; then
  fail "a hook with no prompt grep is clean" "the copy still greps \$head in a form the grep counter does not count: $left"
else
  out=$(pc_route_prompt_greps "$NOGREP"); grc=$?
  [ "$grc" -eq 0 ] && [ -z "$out" ] && pass "a hook with no prompt grep is clean" \
    || fail "a hook with no prompt grep is clean" "wanted rc 0 and no output, got rc $grc: $out"
fi

# Joined across `\` continuations, so each call's own exit status must feed the err()
# carrying its unchanged message, with the variable that call assigned.
wiring=$(grep -v '^[[:space:]]*#' "$ROOT/scripts/validate.sh" \
  | awk '{ l = $0; if (buf != "") sub(/^[[:space:]]+/, "", l)
           if (sub(/[[:space:]]*\\$/, "", l)) { buf = buf l " "; next }
           print buf l; buf = "" }')
if printf '%s\n' "$wiring" | grep -qF 'prompt_lits=$(pc_route_prompt_literals "$RP") || err "skill-router route-prompt.sh carries literal command token(s): $prompt_lits — the catalog is built from installed plugins, never hardcoded"' \
   && printf '%s\n' "$wiring" | grep -qF 'head_greps=$(pc_route_prompt_greps "$RP") || err "skill-router route-prompt.sh matches the prompt $head_greps times — at most 4 (two narrowing refusals + the look test + the work gate); a fifth is a routing table regrowing in shell"'; then
  pass "validate.sh wiring carries both messages"
else
  fail "validate.sh wiring carries both messages" "a call is missing, commented out, or no longer feeds its unchanged err() message"
fi

# The live tree must be untouched by any of the above.
if cmp -s "$HOOK" "$HB"; then
  pass "live route-prompt.sh was never written to"
else
  fail "live route-prompt.sh was never written to" "the harness mutated the real tree"
fi

# ---- STACK RELEVANCE: retired with the catalog ------------------------------
# This block filtered a 60-row command catalog by repo evidence and asserted both
# directions plus the empty-repo trap (a glob-only predicate would have deleted every
# content-only plugin's command from every repository). route-prompt.sh no longer
# builds that catalog — it points at the host's own listing — so there is nothing left
# to filter and every one of those cases would now assert the absence of a feature
# rather than the presence of a behaviour. The trap they guarded is recorded here
# because it is the non-obvious half: a plugin with no glob rows is stack-NEUTRAL and
# must be kept, not dropped. Whoever reintroduces per-repo filtering re-reads this
# paragraph and `git show` for the cases.

if [ "$rc" -eq 0 ]; then
  printf '\nAll tool-fit check cases passed (mechanism only — the routing verdict is recorded; no reviewer grades it).\n'
else
  printf '\nSome tool-fit check cases FAILED.\n'
fi
exit $rc
