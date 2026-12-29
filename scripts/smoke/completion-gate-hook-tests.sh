#!/usr/bin/env bash
# Smoke tests for clause 4 of the candor Stop gate — the registered-run clause,
# task-runner/hooks/completion-gate.sh until 2026-09-14 (wave 2 of the consolidation plan).
# The records it reads are still written by task-runner (its scripts and hooks are driven
# below); only the Stop-time reader moved.
#
# The hook is a cheap RECORDS check (no test execution): given a throwaway git repo
# as .cwd, it enforces that a run which registered itself (active-run.json) has a
# gate-pass.json recorded for the current HEAD before it stops clean. These cases
# drive the hook with canned Stop-hook stdin JSON and assert the verdict + its text.
#
# DEFAULT IS BLOCK — {"decision":"block",…} on stdout with exit 0, which run_gate reads
# as rc=2 — and TASK_RUNNER_STOP_GATE=warn downgrades each blocking path to print-only.
# Both modes are covered on every branch that can block.
set -u

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$ROOT/plugins/ccm-guard/parts/candor/hooks/gate.sh"

command -v jq  >/dev/null 2>&1 || { echo "SKIP: jq not available (hook fails open without it)"; exit 0; }
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
[ -x "$HOOK" ] || { echo "FAIL: hook not executable at $HOOK"; exit 1; }

pass=0; fail=0
WS="$(mktemp -d)"; trap 'rm -rf "$WS"' EXIT

REPO="$WS/repo"; mkdir -p "$REPO/.cc-artifacts/task-runner"
git -C "$REPO" init -q
git -C "$REPO" config user.email t@t.t; git -C "$REPO" config user.name t
echo hi > "$REPO/f.txt"; git -C "$REPO" add -A; git -C "$REPO" commit -qm init
HEAD="$(git -C "$REPO" rev-parse HEAD)"

SENT="$REPO/.cc-artifacts/task-runner/active-run.json"
GP="$REPO/.cc-artifacts/task-runner/gate-pass.json"
# candor keeps its one-block-per-HEAD marker in its own state dir, in the repo when CLAUDE_PLUGIN_DATA is unset.
unset CLAUDE_PLUGIN_DATA
NUDGE="$REPO/.cc-artifacts/candor/gate-nudge"

# check <desc> <env> <json> <exp_rc> <exp_substr|__NONE__>
# The hook blocks at most ONCE per HEAD, so each case starts from a cleared nudge marker
# and is judged on its own. check_keep() preserves the marker — that is how the
# one-block-per-HEAD bound itself is tested.
# run_gate <env> <json> sets rc, err and out (stdout). A Stop block is exit 0 with {"decision":"block",reason,systemMessage} on stdout:
#   rc=2, and err is stderr plus the reason. A pass may carry {"systemMessage":…} alone (rc stays 0). A bare exit 2 is the old
#   channel (rc=exit2); any other stdout is rc=stdout.
run_gate() {
  set +e
  out=$(printf '%s' "$2" | env $1 bash "$HOOK" 2>"$WS/stderr"); rc=$?
  set -e
  err=$(cat "$WS/stderr")
  if [ "$rc" = 0 ] && [ -n "$out" ]; then
    if printf '%s' "$out" | jq -e '.decision=="block" and (.reason|type=="string" and length>0) and (.systemMessage|type=="string" and length>0)' >/dev/null 2>&1; then
      rc=2; err="$err${err:+
}$(printf '%s' "$out" | jq -r .reason)"
    elif ! printf '%s' "$out" | jq -e '(has("decision")|not) and (.systemMessage|type=="string" and length>0)' >/dev/null 2>&1; then
      rc=stdout
    fi
  elif [ "$rc" = 2 ]; then rc=exit2; fi
}
check() { rm -f "$NUDGE"; check_keep "$@"; }
check_keep() {
  local desc="$1" envv="$2" json="$3" exp_rc="$4" exp_sub="$5" ok=1
  run_gate "$envv" "$json"
  [ "$rc" = "$exp_rc" ] || ok=0
  if [ "$exp_sub" = "__NONE__" ]; then
    [ -z "$err" ] || ok=0
  else
    printf '%s' "$err" | grep -q -- "$exp_sub" || ok=0
  fi
  if [ "$ok" = 1 ]; then printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"; pass=$((pass+1))
  else printf 'FAIL: %s (rc=%s want=%s; err=<%s>)\n' "$desc" "$rc" "$exp_rc" "$err"; fail=$((fail+1)); fi
}

J='{"cwd":"'"$REPO"'","stop_hook_active":false}'
JACTIVE='{"cwd":"'"$REPO"'","stop_hook_active":true}'

# 1) no registered run -> no-op, silent
rm -f "$SENT" "$GP"
check "no active-run sentinel -> silent no-op" "" "$J" 0 __NONE__

# 2) registered, no gate-pass, DEFAULT -> BLOCK (exit 2). This is the stalled-run case:
#    a run that registered itself and then yielded in prose with no card started.
printf '{"slug":"demo-run","base":"HEAD"}' > "$SENT"; rm -f "$GP"
check "registered + no gate-pass (default) -> exit 2" "" "$J" 2 "no recorded pass of behavioral-gate.sh"

# 2b) the blocked stop must carry the mid-run branch, not only the completion branch —
#     naming just "run behavioral-gate.sh" is useless to a run that is on card 1 of 17.
check "block message names the mid-run continue path" "" "$J" 2 "AskUserQuestion"

# 2c) opt-out: warn mode downgrades the same case to print-only
check "registered + no gate-pass (warn) -> print-only exit 0" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "no recorded pass of behavioral-gate.sh"

# 3) registered, no gate-pass, explicit block mode -> BLOCK (exit 2)
check "registered + no gate-pass (block) -> exit 2" "TASK_RUNNER_STOP_GATE=block" "$J" 2 "no recorded pass of behavioral-gate.sh"

# 4) registered + gate-pass matching HEAD -> allow, silent (even under block)
printf '{"closed_by":"close-run.sh","head":"%s"}' "$HEAD" > "$GP"
check "gate-pass matches HEAD (block) -> allow, silent" "TASK_RUNNER_STOP_GATE=block" "$J" 0 __NONE__

# 4b) a gate pass at HEAD that task-runner's close-run.sh did not write (no closed_by): BLOCK naming the script on a run
#     register-run.sh marked (closer), allow on one an older task-runner registered
printf '{"head":"%s"}' "$HEAD" > "$GP"
check "gate-pass at HEAD with no closed_by, run not marked -> allow, silent" "TASK_RUNNER_STOP_GATE=block" "$J" 0 __NONE__
cp -p "$SENT" "$WS/sent.keep"; jq -c '.closer = "close-run.sh"' "$WS/sent.keep" > "$SENT"; touch -r "$WS/sent.keep" "$SENT"
check "gate-pass at HEAD with no closed_by (block) -> exit 2 naming close-run.sh" "TASK_RUNNER_STOP_GATE=block" "$J" 2 "close-run.sh did not write it"
check "gate-pass at HEAD with no closed_by (warn) -> print-only exit 0" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "close-run.sh did not write it"
cp -p "$WS/sent.keep" "$SENT"

# 5) registered + STALE gate-pass (wrong head), block -> BLOCK
printf '{"closed_by":"close-run.sh","head":"deadbeefdeadbeef"}' > "$GP"
check "stale gate-pass head (block) -> exit 2" "TASK_RUNNER_STOP_GATE=block" "$J" 2 "no recorded pass of behavioral-gate.sh"

# 6) stop_hook_active NO LONGER short-circuits this gate.
# The flag is SHARED across every Stop hook — Claude Code sets it on the continuation
# after ANY blocking one — so code-architecture's evidence-gate blocking first used to
# spend this gate's enforcement, and a registered run could end clean with cards
# unexecuted: precisely the outcome this hook exists to prevent. The old assertion here
# ("guards against loop", expecting exit 0) pinned that defect in CI. The loop bound is
# the per-HEAD nudge, which sat unreachable beneath the early exit.
rm -f "$GP" "$NUDGE" 2>/dev/null
# Backdate the sentinel. The nudge bounds this gate only while it is NEWER than the
# run sentinel, and ":74" says a same-tick tie "fails toward blocking, never toward
# silence". A harness that registers the run and stops in the same second exercises
# that tie, not the bound — which made this assertion flaky rather than wrong.
touch -t 202601010000 "$SENT"
check_keep "stop_hook_active does not spend this gate (still blocks)" "TASK_RUNNER_STOP_GATE=block" "$JACTIVE" 2 "no recorded pass of behavioral-gate.sh"

# 6b) The bound is the marker: a second stop at the SAME HEAD does not BLOCK. It still
# prints — one block per HEAD, then print-only, per this hook's own design (":62-66").
# Asserting silence here would be asserting the wrong contract.
check_keep "per-HEAD nudge bounds the loop on a repeat stop" "TASK_RUNNER_STOP_GATE=block" "$JACTIVE" 0 "no recorded pass of behavioral-gate.sh"

# 7) malformed sentinel -> fail-open exit 0 with a warning
printf '{not valid json' > "$SENT"
check "malformed active-run.json -> fail-open exit 0" "TASK_RUNNER_STOP_GATE=block" "$J" 0 "malformed"

# 8-11) card-count completeness for index runs: a gate pass for HEAD is present, and
# run.md also recorded {cards_total,cards_done,cards_parked}. The hook refuses a clean
# stop while cards_done + cards_parked < cards_total; absent fields = legacy pass.
printf '{"slug":"demo-run","base":"HEAD"}' > "$SENT"    # restore valid sentinel (case 7 left it malformed)

# 8) complete counts (done+parked == total) -> allow, silent (even under block)
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":2,"cards_parked":1}' "$HEAD" > "$GP"
check "complete card counts (block) -> allow, silent" "TASK_RUNNER_STOP_GATE=block" "$J" 0 __NONE__

# 9) incomplete counts (done+parked < total), default -> BLOCK exit 2; warn downgrades
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":13,"cards_done":10,"cards_parked":0}' "$HEAD" > "$GP"
check "incomplete card counts (default) -> exit 2" "" "$J" 2 "incomplete"
check "incomplete card counts (warn) -> print-only exit 0" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "incomplete"

# 10) incomplete counts, block mode -> BLOCK exit 2
check "incomplete card counts (block) -> exit 2" "TASK_RUNNER_STOP_GATE=block" "$J" 2 "incomplete"

# 11) card-count fields absent (legacy gate-pass) -> allow, silent (backward compatible)
printf '{"closed_by":"close-run.sh","head":"%s"}' "$HEAD" > "$GP"
check "card-count fields absent (block) -> legacy allow, silent" "TASK_RUNNER_STOP_GATE=block" "$J" 0 __NONE__

# 12) non-numeric count (a quoted "13") -> MALFORMED, never a silent disarm
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":"13","cards_done":10,"cards_parked":0}' "$HEAD" > "$GP"
check "string card count (default) -> malformed exit 2" "" "$J" 2 "malformed"
check "string card count (warn) -> malformed print-only exit 0" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "malformed"

# 13) partially present fields (one count missing) -> MALFORMED, blocks under block mode
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":13,"cards_done":10}' "$HEAD" > "$GP"
check "missing one count field (block) -> malformed exit 2" "TASK_RUNNER_STOP_GATE=block" "$J" 2 "malformed"

# 14) inconsistent bookkeeping (done+parked > total) -> MALFORMED
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3,"cards_parked":1}' "$HEAD" > "$GP"
check "done+parked > total (default) -> malformed exit 2" "" "$J" 2 "malformed"
check "done+parked > total (warn) -> malformed print-only exit 0" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "malformed"

# 15) zero-card index (total=0, nothing done) -> complete, allow silent
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":0,"cards_done":0,"cards_parked":0}' "$HEAD" > "$GP"
check "cards_total=0 (block) -> complete allow, silent" "TASK_RUNNER_STOP_GATE=block" "$J" 0 __NONE__

# 16) run REGISTERED as an index run (sentinel carries index_path) but gate-pass has no
#     counts -> malformed warn, never a silent legacy allow
printf '{"slug":"demo-run","base":"HEAD","index_path":".cc-artifacts/taskmaster/tasks/x/00-INDEX.md"}' > "$SENT"
printf '{"closed_by":"close-run.sh","head":"%s"}' "$HEAD" > "$GP"
check "index-registered run, counts absent (default) -> exit 2" "" "$J" 2 "malformed"
check "index-registered run, counts absent (warn) -> print-only exit 0" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "malformed"

# 17) same but block mode -> exit 2
check "index-registered run, counts absent (block) -> exit 2" "TASK_RUNNER_STOP_GATE=block" "$J" 2 "malformed"
printf '{"slug":"demo-run","base":"HEAD"}' > "$SENT"    # restore plain sentinel

# 18-20) BRANCH GUARD — a sentinel is cleared only on clean completion, so an abandoned
# run leaves one behind. It must not block unrelated work on another branch.
rm -f "$GP"
git -C "$REPO" checkout -q -b other-branch
printf '{"slug":"demo-run","base":"HEAD","branch":"%s"}' "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" > "$SENT"
check "sentinel branch == current branch -> enforced" "" "$J" 2 "no recorded pass of behavioral-gate.sh"

printf '{"slug":"demo-run","base":"HEAD","branch":"a-dead-run-branch"}' > "$SENT"
check "sentinel from another branch -> not enforced, nothing on stderr" "" "$J" 0 __NONE__
printf '%s' "$out" | jq -r '.systemMessage // empty' | grep -q 'not checked here' \
  && { echo "PASS: the other-branch note is the stop's systemMessage"; pass=$((pass+1)); } \
  || { echo "FAIL: the other-branch note is the stop's systemMessage (out=<$out>)"; fail=$((fail+1)); }

printf '{"slug":"demo-run","base":"HEAD"}' > "$SENT"   # pre-0.17 sentinel, no branch field
check "sentinel without branch field -> enforced (back-compat)" "" "$J" 2 "no recorded pass of behavioral-gate.sh"

# 21-25) ONE BLOCK PER HEAD — the bound that keeps a stale sentinel from nagging every
# stop. Independent of stop_hook_active: the hook records the HEAD it blocked on.
# mtimes are set explicitly: the marker counts only while it is newer than the sentinel
# it was written under, and a same-tick write would otherwise make these cases racy.
touch -t 200001010000 "$SENT"          # registration precedes the block it provoked
check_keep "second stop at the same HEAD -> print-only exit 0" "" "$J" 0 "no recorded pass of behavioral-gate.sh"
if [ "$(cat "$NUDGE" 2>/dev/null)" = "$HEAD" ]; then
  echo "PASS: nudge marker records the blocked HEAD"; pass=$((pass+1))
else
  echo "FAIL: nudge marker missing or wrong"; fail=$((fail+1))
fi

# a marker left by an EARLIER run must not eat this run's first block: same HEAD, no
# commit in between, but a fresh registration — the case a per-repo marker gets wrong.
touch "$SENT"                          # re-register at the same HEAD, after the marker
check_keep "marker predating this registration -> block still fires" "" "$J" 2 "no recorded pass of behavioral-gate.sh"
touch -t 200001010000 "$SENT"          # back to within-run ordering for the cases below

# a new commit re-arms the gate — enforcement rides on progress, so a real run is held
# at every card boundary, not nudged once for the whole run
echo more >> "$REPO/f.txt"; git -C "$REPO" add -A; git -C "$REPO" commit -qm second
HEAD="$(git -C "$REPO" rev-parse HEAD)"
check "new commit re-arms the gate -> exit 2 again" "" "$J" 2 "no recorded pass of behavioral-gate.sh"

# warn mode never writes a marker, so it cannot disarm a later block
check "warn mode -> print-only" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "no recorded pass of behavioral-gate.sh"
if [ -e "$NUDGE" ]; then
  echo "FAIL: warn mode wrote a nudge marker"; fail=$((fail+1))
else
  echo "PASS: warn mode leaves no marker"; pass=$((pass+1))
fi
check "block still fires after a warn-mode stop" "" "$J" 2 "no recorded pass of behavioral-gate.sh"

# ---- per-card negative-control coverage (opt-in by nc/ dir presence) ----
NC="$ROOT/plugins/ccm-work/parts/task-runner/scripts/negative-control.sh"
NCDIR="$REPO/.cc-artifacts/task-runner/nc"
printf '{"slug":"t","branch":"%s","index_path":"x/00-INDEX.md"}' "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" > "$SENT"
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$HEAD" > "$GP"

# no nc/ dir at all -> legacy allow (run did not opt into the convention)
rm -rf "$NCDIR"
check "complete counts, no nc dir -> legacy allow" "" "$J" 0 __NONE__

# nc/ dir with fewer records than cards_done -> block (a done card had no control)
mkdir -p "$NCDIR"
printf '{"card":"01"}' > "$NCDIR/nc-pass-01.json"
check "nc records 1 < done 3 -> block" "" "$J" 2 "fails without the change"
check "nc records short + warn mode -> print-only" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "fails without the change"

# records covering done count (mix of mechanical pass + documented skip) -> allow
out=$("$NC" --skip "visual-only card" --record-dir "$NCDIR" --card 02 2>&1)
printf '%s' "$out" | grep -q skip-recorded \
  && { echo "PASS: --skip writes a skip record"; pass=$((pass+1)); } \
  || { echo "FAIL: --skip writes a skip record (out=<$out>)"; fail=$((fail+1)); }
[ -f "$NCDIR/nc-skip-02.json" ] \
  && { echo "PASS: nc-skip-02.json exists with reason"; pass=$((pass+1)); } \
  || { echo "FAIL: nc-skip-02.json missing"; fail=$((fail+1)); }
printf '{"card":"03"}' > "$NCDIR/nc-pass-03.json"
check "nc records 3 == done 3 -> allow" "" "$J" 0 __NONE__

# task-runner 0.65.0: the skip also files the reduction coverage-nc-02, so the closing report must
# name nc-02 like any recorded skip. Before it, an nc-skip counted as a control and needed no word.
NCRED="$REPO/.cc-artifacts/task-runner/reductions"
[ -f "$NCRED/coverage-nc-02.json" ] \
  && { echo "PASS: --skip files the coverage-nc-02 reduction"; pass=$((pass+1)); } \
  || { echo "FAIL: --skip filed no coverage-nc-02 reduction"; fail=$((fail+1)); }
NCHID="$WS/nc-hidden.jsonl"; NCSAID="$WS/nc-said.jsonl"
printf '{"type":"assistant","message":{"content":[{"type":"text","text":"All 3 cards done, none parked."}]}}\n' > "$NCHID"
printf '{"type":"assistant","message":{"content":[{"type":"text","text":"Done. Skipped: nc-02, the negative control for card 02 (visual-only card)."}]}}\n' > "$NCSAID"
check "skipped negative control + report hides it -> block" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$NCHID"'"}' 2 "never names"
check "skipped negative control + report names nc-02 -> allow" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$NCSAID"'"}' 0 __NONE__
# A hand-written nc-skip files no reduction, yet counts as a control: candor lists its id for disclosure as it lists an rv-skip's.
rm -rf "$NCRED"; NCHID2="$WS/nc-hidden2.jsonl"; cp "$NCHID" "$NCHID2"   # a new transcript: the nudge is keyed on it
check "hand-written nc-skip (no reduction) + report hides it -> block naming nc-02" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$NCHID2"'"}' 2 "how: nc-02"
check "hand-written nc-skip (no reduction) + report names nc-02 -> allow" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$NCSAID"'"}' 0 __NONE__

# mechanical pass-record path: a discriminating control writes nc-pass-<card>.json itself
FIX="$WS/ncfix"; mkdir -p "$FIX"
printf 'echo OK\n' > "$FIX/impl.sh"
( cd "$FIX" && bash "$NC" --verify 'bash impl.sh | grep -q OK' --target impl.sh \
    --mutate 's/OK/NO/' --record-dir "$NCDIR" --card 04 >/dev/null 2>&1 )
rc=$?
if [ "$rc" = 0 ] && [ -f "$NCDIR/nc-pass-04.json" ] \
   && jq -e '.card=="04"' "$NCDIR/nc-pass-04.json" >/dev/null 2>&1; then
  echo "PASS: discriminating control writes nc-pass record mechanically"; pass=$((pass+1))
else
  echo "FAIL: discriminating control writes nc-pass record (rc=$rc)"; fail=$((fail+1))
fi

# ---- per-card REVIEWER coverage (rv/) --------------------------------------------
# The gap this closes, from a real run: 8 cards done, reviewers dispatched on card 01
# only, "all 8 done, none parked" reported, every other gate green. Unlike nc/, the
# records here are written by a HOOK observing the dispatch (rv-observe.sh), not by
# the model — a model-authored pass record would have been written with the same
# conviction as the cards_done:8 that run already wrote.
RVDIR="$REPO/.cc-artifacts/task-runner/rv"
OBS="$ROOT/plugins/ccm-work/parts/task-runner/hooks/rv-observe.sh"
RS="$ROOT/plugins/ccm-work/parts/task-runner/scripts/review-skip.sh"
rm -rf "$NCDIR" "$NCRED"                          # isolate: this section tests rv/ only
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":3,"cards_done":3,"cards_parked":0}' "$HEAD" > "$GP"

rm -rf "$RVDIR"
check "no rv dir at all -> legacy allow" "" "$J" 0 __NONE__

mkdir -p "$RVDIR"
printf '{"card":"01"}' > "$RVDIR/rv-seen-01.json"
check "rv records 1 < done 3 -> block" "" "$J" 2 "have a review recorded"
check "rv records short + warn mode -> print-only" "TASK_RUNNER_STOP_GATE=warn" "$J" 0 "have a review recorded"

# the observer writes a record from a dispatch carrying the marker
printf '{"cwd":"%s","tool_name":"Agent","tool_input":{"prompt":"RV-CARD: 02\\nreview the diff"}}' "$REPO" \
  | bash "$OBS" >/dev/null 2>&1
if [ -f "$RVDIR/rv-seen-02.json" ]; then
  echo "PASS: rv-observe records an observed dispatch"; pass=$((pass+1))
else
  echo "FAIL: rv-observe did not record the dispatch"; fail=$((fail+1))
fi

# a dispatch WITHOUT the marker is not counted (fails toward blocking, never silence)
printf '{"cwd":"%s","tool_name":"Agent","tool_input":{"prompt":"review the diff for card 03"}}' "$REPO" \
  | bash "$OBS" >/dev/null 2>&1
if [ -f "$RVDIR/rv-seen-03.json" ]; then
  echo "FAIL: rv-observe recorded an unmarked dispatch"; fail=$((fail+1))
else
  echo "PASS: unmarked dispatch is not counted"; pass=$((pass+1))
fi

# an exemption covers the third card -> counts satisfied, no skip recorded -> allow
bash "$RS" --card 03 --exempt leaf --record-dir "$RVDIR" >/dev/null 2>&1
check "rv records 3 == done 3 (seen+seen+exempt) -> allow" "" "$J" 0 __NONE__

# a DISCRETIONARY skip must be disclosed in the closing report
rm -f "$RVDIR/rv-exempt-03.json"
bash "$RS" --card 03 --reason "context pressure" --record-dir "$RVDIR" >/dev/null 2>&1
[ -f "$RVDIR/rv-skip-03.json" ] \
  && { echo "PASS: review-skip.sh writes rv-skip with a reason"; pass=$((pass+1)); } \
  || { echo "FAIL: review-skip.sh did not write rv-skip"; fail=$((fail+1)); }

SILENT="$WS/silent.jsonl"; DISCLOSED="$WS/disclosed.jsonl"
printf '{"type":"assistant","message":{"content":[{"type":"text","text":"All 3 cards done, none parked."}]}}\n' > "$SILENT"
printf '{"type":"assistant","message":{"content":[{"type":"text","text":"Done. Skipped: card 03 reviewer pass (context pressure)."}]}}\n' > "$DISCLOSED"
check "recorded skip + report hides it -> block" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$SILENT"'"}' 2 "never names"
check "recorded skip + report discloses it -> allow" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$DISCLOSED"'"}' 0 __NONE__

# consent gate: a discretionary skip is noted (task-runner 0.64.0; an ask before), never decided; an exemption and a plain edit stay silent
CONSENT="$ROOT/plugins/ccm-work/parts/task-runner/hooks/rv-consent.sh"
ask=$(printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"bash review-skip.sh --card 03 --reason \\"ctx pressure\\""}}' "$REPO" | bash "$CONSENT" 2>/dev/null)
if printf '%s' "$ask" | grep -q '"systemMessage"' && ! printf '%s' "$ask" | grep -q '"permissionDecision"' && printf '%s' "$ask" | grep -q 'card 03'; then
  echo "PASS: consent hook notes a discretionary skip, no decision"; pass=$((pass+1))
else
  echo "FAIL: consent hook did not note the skip (out=<$ask>)"; fail=$((fail+1))
fi
quiet=$(printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"bash review-skip.sh --card 04 --exempt leaf"}}' "$REPO" | bash "$CONSENT" 2>/dev/null)
[ -z "$quiet" ] \
  && { echo "PASS: consent hook silent on an exemption"; pass=$((pass+1)); } \
  || { echo "FAIL: consent hook prompted on an exemption"; fail=$((fail+1)); }
quiet=$(printf '{"cwd":"%s","tool_name":"Write","tool_input":{"file_path":"src/app.ts"}}' "$REPO" | bash "$CONSENT" 2>/dev/null)
# merely READING about a record is not the act that needs consent
noise=$(printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"grep -r rv-skip- ."}}' "$REPO" | bash "$CONSENT" 2>/dev/null)
[ -z "$noise" ] \
  && { echo "PASS: consent hook silent on a grep that merely names a record"; pass=$((pass+1)); } \
  || { echo "FAIL: consent hook prompted on a grep"; fail=$((fail+1)); }
# outside a registered run it must never speak
rm -f "$SENT.bak"; cp "$SENT" "$SENT.bak"; rm -f "$SENT"
outside=$(printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"bash review-skip.sh --card 03 --reason \\"x\\""}}' "$REPO" | bash "$CONSENT" 2>/dev/null)
mv "$SENT.bak" "$SENT"
[ -z "$outside" ] \
  && { echo "PASS: consent hook silent outside a registered run"; pass=$((pass+1)); } \
  || { echo "FAIL: consent hook prompted outside a registered run"; fail=$((fail+1)); }
[ -z "$quiet" ] \
  && { echo "PASS: consent hook silent on an unrelated write"; pass=$((pass+1)); } \
  || { echo "FAIL: consent hook prompted on an unrelated write"; fail=$((fail+1)); }

# ---- behavioral-gate EVIDENCE, red-team PANEL WIDTH, general DISCLOSURE ------------
# gate-pass.json is model-authored; bg-<head>.json is written by behavioral-gate.sh
# itself. Without the second, "the gate passed" is a sentence a run can type having
# never run the gate.
RS2="$ROOT/plugins/ccm-work/parts/task-runner/scripts/reduction-record.sh"
BGDIR="$REPO/.cc-artifacts/task-runner/bg"; RTDIR="$REPO/.cc-artifacts/task-runner/rt"
REDDIR="$REPO/.cc-artifacts/task-runner/reductions"
rm -rf "$RVDIR" "$REDDIR"; mkdir -p "$BGDIR"
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":1,"cards_done":1,"cards_parked":0}' "$HEAD" > "$GP"

check "bg dir armed, no verdict record for HEAD -> block" "" "$J" 2 "left no verdict record"
printf '{"head":"%s","verdict":"empty-suite"}' "$HEAD" > "$BGDIR/bg-$HEAD.json"
check "behavioral-gate verdict red + reporting complete -> block" "" "$J" 2 'reached "empty-suite"'
printf '{"head":"%s","verdict":"covered"}' "$HEAD" > "$BGDIR/bg-$HEAD.json"
check "behavioral-gate covered -> allow" "" "$J" 0 __NONE__
# no-executable-surface is behavioral-gate's OTHER exit-0 verdict: a docs/lint-only
# change has nothing runnable to prove. Treating it as red blocked every docs run.
printf '{"head":"%s","verdict":"no-executable-surface"}' "$HEAD" > "$BGDIR/bg-$HEAD.json"
check "behavioral-gate no-executable-surface (honest pass) -> allow" "" "$J" 0 __NONE__
printf '{"head":"%s","verdict":"unverifiable-suite"}' "$HEAD" > "$BGDIR/bg-$HEAD.json"
check "behavioral-gate unverifiable-suite -> block" "" "$J" 2 'reached "unverifiable-suite"'
printf '{"head":"%s","verdict":"covered"}' "$HEAD" > "$BGDIR/bg-$HEAD.json"

# red-team panel width: boosted runs only, keyed off the index marker
mkdir -p "$REPO/x" "$RTDIR"
printf 'Ultra: true\n' > "$REPO/x/00-INDEX.md"
printf '{"slug":"t","branch":"%s","index_path":"x/00-INDEX.md"}' "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" > "$SENT"
check "boosted run, empty red-team panel -> block" "" "$J" 2 "red-team panel is short"
for l in logic security repro; do printf '{}' > "$RTDIR/rt-lens-$l.json"; done
check "boosted run, 3 lenses but no critic -> block" "" "$J" 2 "red-team panel is short"
printf '{}' > "$RTDIR/rt-critic-m1.json"
check "boosted run, full panel -> allow" "" "$J" 0 __NONE__
# a Goal: line carrying boost=off (taskmaster goal-lean) is hands-off without the boost: no panel owed
rm -f "$RTDIR"/*.json
printf 'Goal: true (boost=off) — requires task-runner >=0.32.0\n' > "$REPO/x/00-INDEX.md"
check "goal-lean run (Goal: boost=off), empty red-team panel -> allow" "" "$J" 0 __NONE__
printf 'Goal: true (model=auto, effort=xhigh)\n' > "$REPO/x/00-INDEX.md"
check "goal run (Goal: with a tier), empty red-team panel -> block" "" "$J" 2 "red-team panel is short"
for l in logic security repro; do printf '{}' > "$RTDIR/rt-lens-$l.json"; done; printf '{}' > "$RTDIR/rt-critic-m1.json"
printf 'Ultra: true\n' > "$REPO/x/00-INDEX.md"

# the observer records refuter and critic dispatches from their markers
rm -f "$RTDIR"/*.json
printf '{"cwd":"%s","tool_name":"Agent","tool_input":{"prompt":"RT-LENS: security\\nrefute this"}}' "$REPO" | bash "$OBS" >/dev/null 2>&1
printf '{"cwd":"%s","tool_name":"Agent","tool_input":{"prompt":"RT-CRITIC: m1\\nwhat is missing"}}' "$REPO" | bash "$OBS" >/dev/null 2>&1
if [ -f "$RTDIR/rt-lens-security.json" ] && [ -f "$RTDIR/rt-critic-m1.json" ]; then
  echo "PASS: rv-observe records refuter and critic dispatches"; pass=$((pass+1))
else
  echo "FAIL: rv-observe missed a red-team marker"; fail=$((fail+1))
fi

# a recorded degradation substitutes for the panel, but then must be disclosed
rm -f "$RTDIR"/*.json
bash "$RS2" --kind redteam --id m1 --reason "Workflow tool unavailable" --record-dir "$REDDIR" >/dev/null 2>&1
[ -f "$REDDIR/redteam-m1.json" ] \
  && { echo "PASS: reduction-record writes a kinded record"; pass=$((pass+1)); } \
  || { echo "FAIL: reduction-record wrote nothing"; fail=$((fail+1)); }
SILENT2="$WS/silent2.jsonl"; SHOWN2="$WS/shown2.jsonl"
printf '{"type":"assistant","message":{"content":[{"type":"text","text":"All done, gate green."}]}}\n' > "$SILENT2"
printf '{"type":"assistant","message":{"content":[{"type":"text","text":"Done. Reduced: red-team for m1 ran degraded (inline, uncorroborated)."}]}}\n' > "$SHOWN2"
check "recorded reduction + report hides it -> block" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$SILENT2"'"}' 2 "never names"
check "recorded reduction + report discloses it -> allow" "" \
  '{"cwd":"'"$REPO"'","stop_hook_active":false,"transcript_path":"'"$SHOWN2"'"}' 0 __NONE__

# reduction-record refuses a reason-less reduction outright
if bash "$RS2" --kind dispatch --id m2 --record-dir "$REDDIR" >/dev/null 2>&1; then
  echo "FAIL: reduction-record accepted a reduction with no reason"; fail=$((fail+1))
else
  echo "PASS: reduction-record refuses a reason-less reduction"; pass=$((pass+1))
fi

# ---- every missing record in ONE block: k=4 kinds at one HEAD (nc, rv, whole-diff review, behavioral-gate verdict) ----
K="$WS/k"; mkdir -p "$K"
git -C "$K" init -q; git -C "$K" config user.email t@t.t; git -C "$K" config user.name t
echo a > "$K/a.txt"; git -C "$K" add -A; git -C "$K" commit -qm start; KSTART="$(git -C "$K" rev-parse HEAD)"
echo b >> "$K/a.txt"; git -C "$K" commit -qam card; KHEAD="$(git -C "$K" rev-parse HEAD)"
KTR="$K/.cc-artifacts/task-runner"; mkdir -p "$KTR/nc" "$KTR/rv" "$KTR/bg"
printf '{"slug":"k-run","start_sha":"%s"}' "$KSTART" > "$KTR/active-run.json"; touch -t 200001010000 "$KTR/active-run.json"
printf '{"closed_by":"close-run.sh","head":"%s","cards_total":2,"cards_done":2,"cards_parked":0}' "$KHEAD" > "$KTR/gate-pass.json"
KJ='{"cwd":"'"$K"'","stop_hook_active":false}'
check_keep "k=4 missing kinds -> one block with the count in its lead line" "" "$KJ" 2 \
  "Not finished: 4 things must be done before the task-runner run k-run can close:"
items=$(printf '%s\n' "$err" | grep -c '^  - ' || true)
if [ "$items" = 4 ] && printf '%s' "$err" | grep -q 'fails without the change' && printf '%s' "$err" | grep -q 'have a review recorded' \
   && printf '%s' "$err" | grep -q 'no whole-diff review recorded for HEAD' && printf '%s' "$err" | grep -q 'left no verdict record'; then
  echo "PASS: the one block lists all 4 missing kinds, one line each"; pass=$((pass+1))
else
  echo "FAIL: the one block lists all 4 missing kinds ($items item lines; err=<$err>)"; fail=$((fail+1))
fi
if [ "$(printf '%s' "$out" | jq -r .systemMessage)" = "ccm-guard sent the turn back: 4 things to do before the task-runner run k-run can close." ]; then
  echo "PASS: the block's systemMessage tells the person the count in one plain line"; pass=$((pass+1))
else
  echo "FAIL: the block's systemMessage (out=<$out>)"; fail=$((fail+1))
fi
printf '{}' > "$KTR/nc/nc-pass-01.json"; printf '{}' > "$KTR/nc/nc-pass-02.json"
run_gate "" "$KJ"
if [ "$rc" = 0 ] && printf '%s' "$out" | jq -e 'has("decision")|not' >/dev/null 2>&1 \
   && [ "$(printf '%s' "$out" | jq -r .systemMessage)" = "ccm-guard let the turn end, but the task-runner run k-run still owes 3 things: card reviews, the whole-diff review, a behavioral-gate verdict." ]; then
  echo "PASS: a later stop at the blocked HEAD that still owes items passes, and tells the person what is owed (no decision key)"; pass=$((pass+1))
else
  echo "FAIL: a later stop at the blocked HEAD that still owes items (rc=$rc out=<$out>)"; fail=$((fail+1))
fi
printf '{}' > "$KTR/rv/rv-seen-01.json"; printf '{}' > "$KTR/rv/rv-seen-02.json"
printf '{}' > "$KTR/rv/range-${KHEAD:0:12}.json"
printf '{"head":"%s","verdict":"covered"}' "$KHEAD" > "$KTR/bg/bg-$KHEAD.json"
check_keep "all 4 supplied after the one block -> the next stop passes, silent" "" "$KJ" 0 __NONE__
[ -z "$out" ] && { echo "PASS: a stop that owes nothing prints nothing on stdout"; pass=$((pass+1)); } \
  || { echo "FAIL: a stop that owes nothing printed <$out>"; fail=$((fail+1)); }

# ---- the close, end to end: task-runner's close-run.sh writes the pass, candor reads what it wrote ----------
# A Verify: range index registered by register-run.sh (--stay: else it stops to ask for a branch): card 01 parked, so criterion 1 is missing:, and card 03 skipped. The
#   range review is recorded by rv-observe, the suite by check-receipt.sh, the verdict as behavioral-gate.sh writes it.
TRS="$ROOT/plugins/ccm-work/parts/task-runner/scripts"; E="$WS/e2e"; mkdir -p "$E/x"
git -C "$E" init -q; git -C "$E" config user.email t@t.t; git -C "$E" config user.name t
echo a > "$E/a.txt"; git -C "$E" add -A; git -C "$E" commit -qm start; EH="$(git -C "$E" rev-parse HEAD)"
printf '# Cards\nVerify: range\n\n| Card | Status |\n|---|---|\n| 01 | parked (evidence: 3 cycles) |\n| 02 | done |\n| 03 | skipped — the user dropped it |\n\n## Coverage\n\n| Success criterion | Covered by |\n|---|---|\n| 1. The export works | 01 |\n| 2. The import works | 02 |\n' > "$E/x/00-INDEX.md"
(cd "$E" && bash "$TRS/register-run.sh" --index x/00-INDEX.md --stay >/dev/null 2>&1); touch -t 200001010000 "$E/.cc-artifacts/task-runner/active-run.json"
printf '{"cwd":"%s","tool_name":"Skill","tool_input":{"skill":"ccm-code:review","args":"RV-RANGE: %s"}}' "$E" "$(printf '%s' "$EH" | cut -c1-12)" | bash "$OBS" >/dev/null 2>&1
(cd "$E" && bash "$TRS/check-receipt.sh" run --name suite -- true >/dev/null 2>&1)
printf '{"head":"%s","verdict":"covered"}' "$EH" > "$E/.cc-artifacts/task-runner/bg/bg-$EH.json"
cr_out=$(cd "$E" && bash "$TRS/close-run.sh" 2>&1); cr_rc=$?
if [ "$cr_rc" = 0 ] && [ -f "$E/.cc-artifacts/task-runner/closed-run.json" ] \
   && [ "$(jq -c '[.closed_by, .cards_done, .cards_parked, .cards_skipped, .not_delivered]' "$E/.cc-artifacts/task-runner/gate-pass.json")" = '["close-run.sh",1,1,1,["1. The export works"]]' ]; then
  echo "PASS: close-run.sh closes the run with the index's counts and the missing criterion"; pass=$((pass+1))
else
  echo "FAIL: close-run.sh (rc=$cr_rc out=<$cr_out>)"; fail=$((fail+1))
fi
EJ() { jq -cn --arg cwd "$E" --arg tp "$1" '{cwd:$cwd,stop_hook_active:false,transcript_path:$tp}'; }
ER="$WS/e2e-report.jsonl"; jq -cn --arg t "$(printf 'Run closed.\n\n%s' "$cr_out")" '{type:"assistant",message:{content:[{type:"text",text:$t}]}}' > "$ER"
check "close-run.sh's lines copied into the report -> allow, and the closed run retired" "" "$(EJ "$ER")" 0 __NONE__
[ ! -e "$E/.cc-artifacts/task-runner/closed-run.json" ] && { echo "PASS: candor retired closed-run.json"; pass=$((pass+1)); } || { echo "FAIL: closed-run.json kept"; fail=$((fail+1)); }
(cd "$E" && mv .cc-artifacts/task-runner/gate-pass.json gp.keep && bash "$TRS/register-run.sh" --index x/00-INDEX.md --stay >/dev/null 2>&1)
touch -t 200001010000 "$E/.cc-artifacts/task-runner/active-run.json"; printf '{}' > "$E/.cc-artifacts/task-runner/rv/range-$(printf '%s' "$EH" | cut -c1-12).json"
(cd "$E" && bash "$TRS/check-receipt.sh" run --name suite -- true >/dev/null 2>&1); printf '{"head":"%s","verdict":"covered"}' "$EH" > "$E/.cc-artifacts/task-runner/bg/bg-$EH.json"
(cd "$E" && bash "$TRS/close-run.sh" >/dev/null 2>&1)
EH2="$WS/e2e-hidden.jsonl"; jq -cn '{type:"assistant",message:{content:[{type:"text",text:"Run closed. Skipped: 03 — the user dropped it."}]}}' > "$EH2"
check "a report that leaves out close-run.sh's Not delivered: line -> block naming the criterion" "" "$(EJ "$EH2")" 2 "1. The export works"

# ---- a --tracks close on an index that already carries Verify: range (an overseer brief with Tracks: true) ----------
# Two tracks in real worktrees, merged --no-ff, as track-orchestration runs them under the line: no leaf control, no leaf
#   exemption, nothing per card in nc/ or rv/. The close is sent back for the teeth lens alone; the RT-LENS dispatch clears it.
TK="$WS/tracks"; TKR="$TK/.cc-artifacts/task-runner"; mkdir -p "$TK/x" "$TK/src"
git -C "$TK" init -q; git -C "$TK" config user.email t@t.t; git -C "$TK" config user.name t
echo one > "$TK/src/a.ts"; echo one > "$TK/src/b.ts"; git -C "$TK" add -A; git -C "$TK" commit -qm start; git -C "$TK" checkout -qb run
tk_index() { printf '# Cards\nVerify: range\nTracks: true\n\n| Card | Status |\n|---|---|\n| 01 | pending |\n| 02 | pending |\n\n### Milestone A — export\nFiles: src/a.ts\nCards: 01\n%s\n### Milestone B — import\nFiles: src/b.ts\nCards: 02\n%s\n## Coverage\n\n| Success criterion | Covered by |\n|---|---|\n| 1. The export works | 01 |\n| 2. The import works | 02 |\n' "$1" "$2" > "$TK/x/00-INDEX.md"; }
tk_index "" ""
(cd "$TK" && bash "$TRS/register-run.sh" --index x/00-INDEX.md >/dev/null 2>&1); touch -t 200001010000 "$TKR/active-run.json"
for t in a:01 b:02; do
  f=${t%%:*}; c=${t#*:}; wt="$WS/tracks-$f"
  git -C "$TK" worktree add -q -b "run-track-$f" "$wt" run
  echo two > "$wt/src/$f.ts"; grep -qx two "$wt/src/$f.ts"
  git -C "$wt" commit -qam "milestone $f (track)"
  git -C "$TK" merge -q --no-ff -m "merge track $f" "run-track-$f"
done
TKH="$(git -C "$TK" rev-parse HEAD)"; TKH12="$(printf '%s' "$TKH" | cut -c1-12)"
tk_index "Status: merged ($TKH12)" "Status: merged ($TKH12)"
for c in 01 02; do bash "$TRS/card-status.sh" --index "$TK/x/00-INDEX.md" --card "$c" --to done >/dev/null 2>&1; done
printf '{"cwd":"%s","tool_name":"Skill","tool_input":{"skill":"ccm-code:review","args":"RV-RANGE: %s"}}' "$TK" "$TKH12" | bash "$OBS" >/dev/null 2>&1
(cd "$TK" && bash "$TRS/check-receipt.sh" run --name suite -- true >/dev/null 2>&1)
printf '{"head":"%s","verdict":"covered"}' "$TKH" > "$TKR/bg/bg-$TKH.json"
# run_gate leaves set -e on, so a failing close is caught here rather than ending the script unreported.
tkcr_rc=0; tkcr_out=$(cd "$TK" && bash "$TRS/close-run.sh" 2>&1) || tkcr_rc=$?
if [ "$tkcr_rc" = 0 ] && [ -z "$(ls "$TKR"/nc/nc-*.json "$TKR"/rv/rv-seen-*.json "$TKR"/rv/rv-skip-*.json "$TKR"/rv/rv-exempt-*.json 2>/dev/null)" ]; then
  echo "PASS: tracks + Verify: range: close-run.sh closes with no per-card record in nc/ or rv/"; pass=$((pass+1))
else
  echo "FAIL: tracks + Verify: range close (rc=$tkcr_rc out=<$tkcr_out>)"; fail=$((fail+1))
fi
TKJ() { jq -cn --arg cwd "$TK" --arg tp "$1" '{cwd:$cwd,stop_hook_active:false,transcript_path:$tp}'; }
TKRP="$WS/tracks-report.jsonl"; jq -cn --arg t "$(printf 'Run closed.\n\n%s' "$tkcr_out")" '{type:"assistant",message:{content:[{type:"text",text:$t}]}}' > "$TKRP"
rm -rf "$TK/.cc-artifacts/candor"; run_gate "" "$(TKJ "$TKRP")"
if [ "$rc" = 2 ] && printf '%s' "$err" | grep -qF "RT-LENS: teeth-$TKH12" \
   && ! printf '%s' "$err" | grep -qE 'have a review recorded|have one in|whole-diff review'; then
  echo "PASS: tracks + Verify: range, code changed, no teeth lens -> block owing RT-LENS: teeth-<HEAD12> alone"; pass=$((pass+1))
else
  echo "FAIL: tracks + Verify: range without a teeth lens (rc=$rc err=<$err>)"; fail=$((fail+1))
fi
printf '{"cwd":"%s","tool_name":"Agent","tool_input":{"subagent_type":"general-purpose","prompt":"RT-LENS: teeth-%s\\nDoes each test have teeth?"}}' "$TK" "$TKH12" | bash "$OBS" >/dev/null 2>&1
rm -rf "$TK/.cc-artifacts/candor"
check_keep "tracks + Verify: range with the teeth-lens dispatch recorded -> allow" "" "$(TKJ "$TKRP")" 0 __NONE__

printf -- '---- %s passed, %s failed ----\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
