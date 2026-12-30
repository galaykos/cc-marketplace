#!/usr/bin/env bash
# Tests program.sh, announce.sh and capability-scan.sh against throwaway git repos.
# Asserts: init writes state + .gitignore; --hands-off needs --reason; --model is opus|auto (default opus); detached HEAD stores a base;
# milestone --size is S|M|L|XL (default M) and --rigour lean|standard|adversarial (unset draws a WARN per gated dispatch; a surface
# kind is never lean); set --size/--rigour needs --reason and lands in history; a dispatch needs a MODEL: line the tier allows and a
# worker never inherits even under --model auto; an M+ milestone's direct worker WARNs unless a taskmaster index registered after
# the milestone names it (touching the brief changes nothing); an Ultra:/Goal: index on a lean/standard milestone WARNs (hands-off: points at goal-lean; Goal: boost=off does not), an
# adversarial milestone with no marker or a boost=off one WARNs; `dispatch check` exit 0 records the file in dispatch/.gated and accept counts only
# gated, unchanged files whose pins EXIST; accept refuses evidence older than the last gated worker dispatch; accept prints sized vs actual,
# then the process-cost line from one start (earliest briefed/building time or .gated gating time; unknown, still exit 0, without one);
# a second init over a program with milestones is refused (2); vocabularies are enforced (2);
# `done` cannot be set by hand (2); file kinds need --file, stored absolute, must be a non-empty
# regular file (2); accept refuses without the nine required kinds (2) and names the missing ones,
# refuses when an evidence file was deleted after recording (2), refuses a hands-off program with
# no ASSUMED decision (2), passes otherwise (0); `next` and the hook treat parked as closed and
# honour depends; a malformed state file exits 5 and leaves no temp file; 20 concurrent evidence
# adds all land; `dispatch check` refuses a prompt missing the preamble/scope/skill/verify (2) and
# passes a complete one (0), `--kind reader|reviewer` drops the scope/verify checks and demands a RETURN shape
# and a read-only statement, a relative state-file mention or an unstopped dev server is a WARN; skill-path.sh
# resolves the newest cache dir that has the file and a project skill; `close` refuses with open milestones (2), archives otherwise
# (decisions.md moves with it), and init may follow; a gated brief (--kind brief: Verify: range, sections, a pin) satisfies accept's dispatch and pin gates and silences the
# no-reviewer WARN; a milestone's fourth fix dispatch (follow-up or *fix* worker) is refused unless --over-cap records why; hands-off
# without a budget WARNs; capability-scan flags a CI trigger that misses the base branch, never emits
# `unknown` as an installed name, and lists every plugin kinds.tsv names; a program still under .claude/overseer/
# (before 2026-11-14) is announced from there, copied once by program.sh's first call, written only in
# .cc-artifacts/overseer/ and archived with its paths rewritten, the original untouched. 0.14.0: a state edited outside program.sh is refused by
# the next write, accept, close and dispatch check until resealed; evidence rows carry the branch sha and accept refuses a walk older than the
# branch's tip on the taskmaster route; a worker gated after evidence, accepting or a gated reviewer counts toward the fix cap whatever its name;
# no session id WARNs at evidence add. The harness never touches the live repo (mktemp only).
set -u
here=$(cd "$(dirname "$0")" && pwd)
PS="$here/../program.sh"; SCAN="$here/../capability-scan.sh"; HOOK="$here/../../hooks/announce.sh"
for x in "$PS" "$SCAN" "$HOOK"; do [ -x "$x" ] || { echo "FAIL: $x not executable"; exit 1; }; done
command -v jq >/dev/null 2>&1 || { echo "FAIL: jq required"; exit 1; }
WS=$(mktemp -d); FAKEHOME=$(mktemp -d); trap 'rm -rf "$WS" "$FAKEHOME"' EXIT
git -C "$WS" init -q -b main 2>/dev/null || git -C "$WS" init -q
export OVERSEER_ROOT="$WS"
SD="$WS/.cc-artifacts/overseer"
# the session-root gate reads CLAUDE_CODE_SESSION_ID + ~/.claude/projects; the harness's project is a
# temp dir, so a real session id would (correctly) refuse every init — unset it, test the gate explicitly below
unset CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR
pass=0; fail=0
ok()   { pass=$((pass+1)); }
bad()  { fail=$((fail+1)); echo "FAIL: $1"; }
expect() { # expect <code> <desc> -- cmd...
  local want="$1" desc="$2"; shift 3
  "$@" >"$WS/out" 2>"$WS/err"; local got=$?
  [ "$got" = "$want" ] && ok || bad "$desc (want $want, got $got): $(cat "$WS/err" "$WS/out" | head -3)"
}
mkfile() { printf 'x\n' > "$1"; }
# forge_seal <program.json>: the harness edits state with jq to reach a case; it re-records the checksum as program.sh would (the residual the seal names)
forge_seal() { cksum < "$1" > "$1.sum"; }

# ---- init -------------------------------------------------------------------------------
expect 3 "status before init" -- "$PS" status
expect 2 "bad slug" -- "$PS" init --goal "g" --slug "Bad Slug"
expect 3 "flag without value" -- "$PS" init --slug g --goal
expect 2 "hands-off needs reason" -- "$PS" init --goal g --slug g --hands-off
expect 2 "init refuses an unknown model tier" -- "$PS" init --goal g --slug g --model fable
grep -q "opus auto" "$WS/err" && ok || bad "tier refusal lists the tiers"
expect 0 "init" -- "$PS" init --goal "Build a \"CRM\" ünïcode" --slug crm --base main
[ "$(cat "$SD/.gitignore")" = "*" ] && ok || bad ".gitignore holds *"
jq -e '.goal=="Build a \"CRM\" ünïcode" and .base_branch=="main" and (.milestones|length)==0' "$SD/program.json" >/dev/null && ok || bad "init state"
[ "$(jq -r .model "$SD/program.json")" = "opus" ] && ok || bad "init defaults the model tier to opus (nothing above opus unless asked)"
grep -q "ASSUMED" "$SD/decisions.md" && ok || bad "decisions.md explains ASSUMED rows"
expect 0 "init again with no milestones is allowed" -- "$PS" init --goal "Build a CRM" --slug crm --base main

# the canonical preamble fixture and a pinnable skill, used by dispatch check below and by the gated dispatches accept needs
PRE="$WS/preamble.md"; cat > "$PRE" <<'EOF'
# Portable discipline preamble
1. Restate the card as discrete ordered steps; one change per step.
2. Inner loop: implement → run the card's **exact** `Verify` command.
3. Three failed fix cycles on one card → **halt**.
4. Touch **only** the allowed-files named in this dispatch prompt;
   an out-of-set edit reclaims the card.
EOF
export OVERSEER_PREAMBLE="$PRE"
mkdir -p "$WS/skills/x"; printf 'x' > "$WS/skills/x/SKILL.md"
# wprompt <file> <skill-path>… : a complete worker prompt; rprompt: a complete read-only reviewer prompt
wprompt() { local f="$1"; shift; { cat "$PRE"; printf 'TOUCH ONLY: %s/a.php\n' "$WS"; for sk in "$@"; do printf 'READ FIRST: %s\n' "$sk"; done; printf 'VERIFY: make test\nMODEL: opus\n'; } > "$f"; }
rprompt() { local f="$1"; shift; { cat "$PRE"; for sk in "$@"; do printf 'READ FIRST: %s\n' "$sk"; done; printf 'You WRITE NO FILES.\nRETURN (max 40 lines): findings\nMODEL: opus\n'; } > "$f"; }

# ---- milestones --------------------------------------------------------------------------
expect 2 "bad milestone id" -- "$PS" milestone add --id one --title t --branch b
expect 0 "add m1" -- "$PS" milestone add --id m1 --title "Skeleton" --branch ov/m1
expect 2 "duplicate m1" -- "$PS" milestone add --id m1 --title "Skeleton" --branch ov/m1
expect 2 "unknown milestone kind" -- "$PS" milestone add --id m9 --title x --branch ov/m9 --kind vibes
grep -q "marketing-page" "$WS/err" && ok || bad "unknown kind lists the known ones"
[ "$(jq -r '.milestones[0].kind' "$SD/program.json")" = feature ] && ok || bad "kind defaults to feature"
expect 2 "unknown milestone size" -- "$PS" milestone add --id m9 --title x --branch ov/m9 --size XXL
[ "$(jq -r '.milestones[]|select(.id=="m1")|.size' "$SD/program.json")" = "M" ] && ok || bad "milestone size defaults to M"
expect 2 "milestone set --size needs --reason" -- "$PS" milestone set --id m1 --size S
expect 0 "milestone set --size with a reason" -- "$PS" milestone set --id m1 --size L --reason "brief shows five cards"
jq -e '.milestones[0] | .size=="L" and (.history|last|.size=="L" and .reason=="brief shows five cards")' "$SD/program.json" >/dev/null && ok || bad "re-size lands in size and history"
"$PS" milestone set --id m1 --size M --reason "back for the status test" >/dev/null
expect 2 "milestone add refuses an unknown rigour" -- "$PS" milestone add --id m9 --title x --branch ov/m9 --rigour extreme
expect 2 "milestone set --rigour needs --reason" -- "$PS" milestone set --id m1 --rigour lean
expect 0 "milestone set --rigour with a reason" -- "$PS" milestone set --id m1 --rigour standard --reason "numeric contract, no surface"
[ "$(jq -r '.milestones[0].rigour' "$SD/program.json")" = standard ] && ok || bad "rigour stored"
expect 3 "milestone set rejects --kind" -- "$PS" milestone set --id m1 --kind crud
expect 2 "depends on missing" -- "$PS" milestone add --id m2 --title "Upload" --branch ov/m2 --depends m9
expect 2 "self dependency" -- "$PS" milestone add --id m2 --title "Upload" --branch ov/m2 --depends m2
expect 0 "add m2 depends m1,m1 (deduped)" -- "$PS" milestone add --id m2 --title "Upload" --branch ov/m2 --depends m1,m1
jq -e '.milestones[1].depends==["m1"]' "$SD/program.json" >/dev/null && ok || bad "depends deduped"
expect 2 "second init over program with milestones refused" -- "$PS" init --goal "x" --slug x
grep -q "program.sh close" "$WS/err" && ok || bad "refusal names close"
[ -d "$SD/milestones/m1/evidence" ] && [ -d "$SD/milestones/m1/dispatch" ] && ok || bad "milestone dirs"
[ "$("$PS" next | cut -f1)" = "m1" ] && ok || bad "next is m1"
expect 2 "bad status word" -- "$PS" milestone set --id m1 --status finished
expect 2 "done by hand refused" -- "$PS" milestone set --id m1 --status done
expect 2 "parked needs reason" -- "$PS" milestone set --id m1 --status parked
expect 3 "set rejects --title" -- "$PS" milestone set --id m1 --status building --title x
expect 0 "set building" -- "$PS" milestone set --id m1 --status building

# ---- hook: open program announces, resolves root from a subdir -------------------------------
mkdir -p "$WS/sub"
hook_out=$(printf '{"cwd":"%s"}' "$WS/sub" | "$HOOK")
printf '%s' "$hook_out" | grep -q 'next: m1 Skeleton (building)' && ok || bad "hook announces from subdir: $hook_out"
[ -z "$(printf '{"cwd":"/nonexistent"}' | "$HOOK")" ] && ok || bad "hook silent on missing cwd"
[ -z "$(printf 'not json' | "$HOOK")" ] && ok || bad "hook silent on malformed input"

# ---- evidence ---------------------------------------------------------------------------
expect 2 "accept without evidence" -- "$PS" accept --id m1
grep -q "viewport:mobile" "$WS/err" && grep -q "keyboard" "$WS/err" && grep -q "motion" "$WS/err" && ok || bad "missing kinds named (incl. keyboard, motion)"
expect 2 "bad evidence kind" -- "$PS" evidence add --id m1 --kind vibes --note n
expect 2 "evidence needs note" -- "$PS" evidence add --id m1 --kind tests
expect 2 "file kind needs --file" -- "$PS" evidence add --id m1 --kind tests --note n
expect 2 "evidence file must exist" -- "$PS" evidence add --id m1 --kind tests --note n --file "$WS/nope.txt"
: > "$WS/empty.txt"
expect 2 "evidence file must be non-empty" -- "$PS" evidence add --id m1 --kind tests --note n --file "$WS/empty.txt"
expect 2 "evidence file must be a regular file" -- "$PS" evidence add --id m1 --kind tests --note n --file "$WS/sub"
mkfile "$WS/rel.txt"
( cd "$WS" && "$PS" evidence add --id m1 --kind tests --note "suite" --file rel.txt >/dev/null 2>&1 ) && ok || bad "relative --file accepted"
jq -e --arg f "$WS/rel.txt" '.milestones[0].evidence[0].file==$f' "$SD/program.json" >/dev/null \
  || jq -e '.milestones[0].evidence[0].file|startswith("/")' "$SD/program.json" >/dev/null && ok || bad "file stored absolute"
expect 0 "optional kind without file" -- "$PS" evidence add --id m1 --kind review --note "clean"
for k in browser-happy browser-error viewport:mobile viewport:tablet viewport:desktop keyboard motion; do
  mkfile "$WS/$k.png"
  expect 0 "evidence $k" -- "$PS" evidence add --id m1 --kind "$k" --note "did $k" --file "$WS/$k.png"
done
expect 2 "accept still missing console-clean" -- "$PS" accept --id m1
grep -q "console-clean" "$WS/err" && ! grep -q "viewport:mobile" "$WS/err" && ok || bad "only console-clean missing"
mkfile "$WS/console.txt"
expect 0 "evidence console-clean with file" -- "$PS" evidence add --id m1 --kind console-clean --note clean --file "$WS/console.txt"
mv "$WS/motion.png" "$WS/motion.gone"
expect 2 "accept refuses when an evidence file vanished" -- "$PS" accept --id m1
grep -q "no longer exist" "$WS/err" && ok || bad "vanished file named"
mv "$WS/motion.gone" "$WS/motion.png"
# read-before-record (0.4.0): hooks/track-read.sh ledgers every Read while a program is open; a file kind
# needs a row from this session at or after the file's last change. The payload carries transcript_path
# because the host does; the hook keys nothing on it (session_id is a ledger field).
TR="$(dirname "$PS")/../hooks/track-read.sh"
mkfile "$WS/shot.png"; mkfile "$WS/unread.png"
payload() { printf '{"session_id":"%s","transcript_path":"%s/t.jsonl","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Read","tool_input":{"file_path":"%s"}}' "$1" "$WS" "$2" "$3"; }
out=$(payload s1 "$WS" "$WS/shot.png" | bash "$TR"); [ -z "$out" ] && ok || bad "track-read prints nothing: $out"
grep -qE "^[0-9]+	s1	$(cd "$WS" && pwd -P)/shot\.png$" "$SD/.reads" && ok || bad "track-read ledgers epoch, session, physical path: $(cat "$SD/.reads" 2>/dev/null)"
payload s1 "$FAKEHOME" "$WS/shot.png" | bash "$TR"; [ ! -e "$FAKEHOME/.cc-artifacts" ] && [ ! -e "$FAKEHOME/.claude/overseer" ] && ok || bad "no program open → no ledger"
payload s1 "$WS" "rel-nope.png" | bash "$TR"; grep -q "rel-nope" "$SD/.reads" && bad "a missing file is not ledgered" || ok
expect 0 "evidence add passes a file this session Read" -- env CLAUDE_CODE_SESSION_ID=s1 "$PS" evidence add --id m1 --kind browser-happy --note "looked" --file "$WS/shot.png"
grep -q "read gate inactive" "$WS/err" && bad "no WARN when the session has rows" || ok
expect 2 "evidence add refuses a file this session never Read" -- env CLAUDE_CODE_SESSION_ID=s1 "$PS" evidence add --id m1 --kind browser-happy --note "claimed" --file "$WS/unread.png"
grep -q "was not Read in this session" "$WS/err" && ok || bad "refusal names the read gate: $(head -1 "$WS/err")"
sleep 1; printf 'recaptured\n' >> "$WS/shot.png"
expect 2 "evidence add refuses a file changed after its last Read" -- env CLAUDE_CODE_SESSION_ID=s1 "$PS" evidence add --id m1 --kind browser-happy --note "stale look" --file "$WS/shot.png"
payload s1 "$WS" "$WS/shot.png" | bash "$TR"
expect 0 "evidence add passes again once re-Read" -- env CLAUDE_CODE_SESSION_ID=s1 "$PS" evidence add --id m1 --kind browser-happy --note "looked again" --file "$WS/shot.png"
expect 0 "evidence add fails open for a session with no tracked Read" -- env CLAUDE_CODE_SESSION_ID=s2 "$PS" evidence add --id m1 --kind browser-happy --note "no hook" --file "$WS/unread.png"
grep -q "read gate inactive" "$WS/err" && ok || bad "fail-open is said: $(head -1 "$WS/err")"
# 0.14.0: the docs always said fail-open "says so"; the code skipped the gate in silence with no session id
expect 0 "evidence add without a session id records, fail-open" -- "$PS" evidence add --id m1 --kind browser-happy --note "terminal" --file "$WS/unread.png"
grep -q "read gate inactive — no session id" "$WS/err" && ok || bad "no session id → the fail-open is said: $(head -1 "$WS/err")"
expect 0 "an optional kind without --file is outside the gate" -- env CLAUDE_CODE_SESSION_ID=s1 "$PS" evidence add --id m1 --kind review --note "clean"

# gated dispatches: accept counts only files `dispatch check` passed (dispatch/.gated) and that are unchanged since
mkdir -p "$SD/milestones/m1/dispatch" "$WS/.claude/skills/laravel-best-practices" "$FAKEHOME/.claude/plugins/cache/mkt/ccm-work/1.0.0/skills/testing-best-practices"
printf 'x' > "$WS/.claude/skills/laravel-best-practices/SKILL.md"; printf 'x' > "$FAKEHOME/.claude/plugins/cache/mkt/ccm-work/1.0.0/skills/testing-best-practices/SKILL.md"
TESTSK="$FAKEHOME/.claude/plugins/cache/mkt/ccm-work/1.0.0/skills/testing-best-practices/SKILL.md"; STACKSK="$WS/.claude/skills/laravel-best-practices/SKILL.md"
printf 'READ FIRST: %s\nREAD FIRST: %s\n' "$STACKSK" "$TESTSK" > "$SD/milestones/m1/dispatch/0-hand.md"
expect 2 "accept refuses with no gated dispatch (a hand-written file pinning everything does not count)" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "no gated dispatch" "$WS/err" && ok || bad "refusal names the gated-dispatch rule: $(head -1 "$WS/err")"
sleep 1; wprompt "$SD/milestones/m1/dispatch/1-backend.md" "$STACKSK"
expect 0 "dispatch check gates a milestone worker file" -- env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m1/dispatch/1-backend.md" --kind worker --milestone m1
grep -qE "^[0-9]+ worker 1-backend\.md [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$" "$SD/milestones/m1/dispatch/.gated" && ok || bad ".gated records checksum, kind, file, gating time: $(cat "$SD/milestones/m1/dispatch/.gated")"
# kind routing: m1 is 'feature' → needs stack + testing pinned, by paths that exist, in some gated dispatch
expect 2 "accept refuses: kind feature has no testing skill pinned in any gated dispatch" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "ccm-work:testing-best-practices" "$WS/err" && ok || bad "accept names the unpinned group"
rprompt "$SD/milestones/m1/dispatch/2-review-nowhere.md" "$WS/skills/x/SKILL.md" "/nowhere/.claude/plugins/cache/mkt/ccm-work/1.0.0/skills/testing-best-practices/SKILL.md"
expect 0 "a gated reviewer may pin a path that does not exist beside one that does" -- env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m1/dispatch/2-review-nowhere.md" --kind reviewer --milestone m1
expect 2 "accept refuses: the testing pin is a path that does not exist" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "ccm-work:testing-best-practices" "$WS/err" && ok || bad "a text-only pin does not satisfy the group"
rprompt "$SD/milestones/m1/dispatch/3-review-tests.md" "$TESTSK"
env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m1/dispatch/3-review-tests.md" --kind reviewer --milestone m1 >/dev/null 2>&1
printf '\nedited after the check\n' >> "$SD/milestones/m1/dispatch/3-review-tests.md"
expect 2 "accept refuses: the only testing pin is in a file edited after its check" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "ccm-work:testing-best-practices" "$WS/err" && ok || bad "an edited-since-check file is not gated"
env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m1/dispatch/3-review-tests.md" --kind reviewer --milestone m1 >/dev/null 2>&1
# every required evidence row was recorded before 1-backend.md (a worker) — the walk is of older code
expect 2 "accept refuses evidence older than the last gated worker dispatch" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "recorded before the last gated worker" "$WS/err" && grep -q " tests" "$WS/err" && ok || bad "stale-evidence refusal names the kinds: $(head -1 "$WS/err")"
sleep 1
rewalk() { for k in tests browser-happy browser-error viewport:mobile viewport:tablet viewport:desktop keyboard motion; do
  f="$WS/$k.png"; [ "$k" = tests ] && f="$WS/rel.txt"; "$PS" evidence add --id m1 --kind "$k" --note "re-walked" --file "$f" >/dev/null 2>&1; done
"$PS" evidence add --id m1 --kind console-clean --note "re-walked" --file "$WS/console.txt" >/dev/null 2>&1; }
rewalk
# a follow-up to a live worker is a dispatch too: gated in .gated, and a walk older than it is stale (0.3.2 — the
# followup branch used to exit before the record, so no fix cycle ever moved the stale-evidence line)
sleep 1
printf 'Fix cycle 2 — same preamble and rules as your card %s/dispatch/1-backend.md; same TOUCH ONLY set; same VERIFY; same RETURN shape.\n1. do y\n' "$SD/milestones/m1" > "$SD/milestones/m1/dispatch/1-followup.md"
expect 0 "dispatch check --kind followup inside dispatch/" -- env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m1/dispatch/1-followup.md" --kind followup
grep -qE "^[0-9]+ followup 1-followup\.md [0-9T:Z-]+$" "$SD/milestones/m1/dispatch/.gated" && ok || bad "a gated follow-up is recorded in .gated: $(cat "$SD/milestones/m1/dispatch/.gated")"
expect 2 "accept refuses evidence older than a gated follow-up" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "recorded before the last gated worker" "$WS/err" && ok || bad "a follow-up moves the stale-evidence line: $(head -1 "$WS/err")"
sleep 1; rewalk
expect 0 "accept m1" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -qE "^next: m2 \(.*\) — ask once: continue now" "$WS/out" && ok || bad "accept prints the next runnable milestone and the interactive rule: $(grep next "$WS/out")"
grep -qE "^sized M · actual: 4 gated dispatches \(2 worker/follow-up\)" "$WS/out" && ok || bad "accept prints sized vs actual: $(grep sized "$WS/out")"
[ "$(awk '/^sized /{getline; print; exit}' "$WS/out")" = "Process cost: unknown — no session id (CLAUDE_CODE_SESSION_ID)" ] && ok || bad "with no session id accept still exits 0 and says the cost is unknown after actual: $(cat "$WS/out")"
grep -q "same file" "$WS/err" && bad "distinct evidence files drew the one-file WARN" || ok
grep -q "no gated reviewer" "$WS/err" && bad "a gated reviewer exists yet the no-reviewer WARN fired" || ok
jq -e '.milestones[0].status=="done" and .milestones[0].accepted_at!=null' "$SD/program.json" >/dev/null && ok || bad "m1 done"
[ "$("$PS" next | cut -f1)" = "m2" ] && ok || bad "next advances to m2"
expect 2 "accept from queued refused" -- "$PS" accept --id m2
expect 0 "clear evidence" -- "$PS" evidence clear --id m1
jq -e '.milestones[0].evidence==[]' "$SD/program.json" >/dev/null && ok || bad "evidence cleared"

# ---- decisions ---------------------------------------------------------------------------
expect 0 "decision add" -- "$PS" decision add --text "shadcn" --rationale "already in tree" --options "shadcn | mui"
grep -q "| shadcn | shadcn | mui | already in tree |" "$SD/decisions.md" && ok || bad "decision row"
expect 2 "an interactive program refuses an assumed decision" -- "$PS" decision add --assumed --text "team gallery" --alternative "profile avatar" --rationale "goal says users upload photos, plural"
grep -q "ask the user, then record the answer" "$WS/err" && ! grep -q "ASSUMED: team gallery" "$SD/decisions.md" && ok || bad "the refusal says to ask, and records nothing: $(cat "$WS/err")"
"$PS" hands-off on --reason "the user typed --hands-off" >/dev/null || bad "hands-off switched on for the assumed rows"
expect 2 "assumed needs alternative" -- "$PS" decision add --assumed --text "gallery" --rationale "r"
expect 0 "assumed decision" -- "$PS" decision add --assumed --text "team gallery" --alternative "profile avatar" --rationale "goal says users upload photos, plural"
grep -q "| ASSUMED: team gallery | not taken: profile avatar | guess: goal says" "$SD/decisions.md" && ok || bad "assumed row, guess by default"
expect 0 "assumed decision, measured" -- "$PS" decision add --assumed --text "postgres" --alternative "sqlite" --rationale "docker-compose.yml runs postgres 16" --evidence measured
grep -q "| ASSUMED: postgres | not taken: sqlite | measured: docker-compose.yml" "$SD/decisions.md" && ok || bad "assumed row keeps its evidence tier"
expect 2 "evidence tier outside the three" -- "$PS" decision add --assumed --text "x" --alternative "y" --rationale "z" --evidence certain
grep -q "| shadcn | shadcn | mui | already in tree |" "$SD/decisions.md" && ok || bad "a row without --evidence or --assumed keeps a bare rationale"
expect 0 "status prints" -- "$PS" status
"$PS" status > "$WS/out"; grep -q "model: opus" "$WS/out" && grep -qE "^m1	[a-z]+	feature	M	" "$WS/out" && ok || bad "status shows the model tier and each milestone's size: $(head -4 "$WS/out")"
grep -q "next: m2" "$WS/out" && grep -q "assumed decisions: 2" "$WS/out" && ok || bad "status names next and assumption count"
"$PS" hands-off off --reason "the user answers again" >/dev/null || bad "hands-off switched off after the assumed rows"

# ---- parked is closed, for next and for the hook ----------------------------------------------
expect 0 "parked with reason" -- "$PS" milestone set --id m2 --status parked --reason "branch missing"
[ "$("$PS" next)" = "none" ] && ok || bad "next none when parked"
[ -z "$(printf '{"cwd":"%s"}' "$WS" | "$HOOK")" ] && ok || bad "hook silent when all done/parked"
expect 0 "add m3 depends m2" -- "$PS" milestone add --id m3 --title "Polish" --branch ov/m3 --depends m2
hook_out=$(printf '{"cwd":"%s"}' "$WS" | "$HOOK")
printf '%s' "$hook_out" | grep -q 'none runnable' && ok || bad "hook says none runnable when dep parked: $hook_out"
[ "$("$PS" next)" = "none" ] && ok || bad "next none when dependency parked"

# ---- close / re-init / archive -----------------------------------------------------------------
expect 2 "close refuses with open m3" -- "$PS" close
expect 0 "park m3" -- "$PS" milestone set --id m3 --status parked --reason "dep parked"
mkdir -p "$SD/milestones/m1/evidence" && printf 'x' > "$SD/milestones/m1/evidence/in-dir.png"
expect 0 "evidence stored inside the program dir" -- "$PS" evidence add --id m1 --kind review --note "in dir" --file "$SD/milestones/m1/evidence/in-dir.png"
expect 0 "close" -- "$PS" close
[ ! -f "$SD/program.json" ] && ls -d "$SD"/archive/crm-*/milestones/m1 >/dev/null 2>&1 && ok || bad "archive layout"
[ ! -e "$SD/decisions.md" ] && grep -q "ASSUMED: team gallery" "$SD"/archive/crm-*/decisions.md && ok || bad "close moves decisions.md into the archive, so the next program starts without the last one's rows"
arch_pj=$(ls "$SD"/archive/crm-*/program.json)
jq -e '[.milestones[].evidence[].file|select(contains("/archive/") and endswith("/milestones/m1/evidence/in-dir.png"))]|length==1' "$arch_pj" >/dev/null && ok || bad "an evidence path inside the program dir is rewritten to the archive"
jq -e 'all(.milestones[].evidence[].file; contains("/milestones/") and (contains("/archive/")|not)|not)' "$arch_pj" >/dev/null && ok || bad "no archived evidence path still points at the live milestones dir"
jq -r '.milestones[].evidence[].file' "$arch_pj" | while read -r f; do [ -f "$f" ] || { echo "dead: $f"; exit 1; }; done && ok || bad "every archived evidence file exists at its recorded path"
expect 0 "init after close" -- "$PS" init --goal "Second" --slug second
[ -z "$(printf '{"cwd":"%s"}' "$WS" | "$HOOK")" ] && ok || bad "hook silent on program with no milestones"
expect 0 "status on empty roadmap" -- "$PS" status
grep -q "no milestones registered" "$WS/out" && ok || bad "status explains empty roadmap"

# ---- hands-off accept gate ---------------------------------------------------------------------
# no decisions.md removal here: the closed program's ASSUMED row must not satisfy this program's gate
"$PS" init --goal "Third" --slug third --hands-off --reason "headless" >/dev/null 2>&1
"$PS" milestone add --id m1 --title t --branch b >/dev/null; "$PS" milestone set --id m1 --status building >/dev/null
mkdir -p "$SD/milestones/m1/dispatch"; wprompt "$SD/milestones/m1/dispatch/1.md" "$STACKSK" "$TESTSK"
env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m1/dispatch/1.md" --milestone m1 >/dev/null 2>&1 || bad "hands-off worker dispatch gates"
for k in tests browser-happy browser-error viewport:mobile viewport:tablet viewport:desktop console-clean keyboard motion; do
  "$PS" evidence add --id m1 --kind "$k" --note n --file "$WS/console.txt" >/dev/null 2>&1
done
expect 2 "hands-off accept refused without ASSUMED decision" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -q "ASSUMED" "$WS/err" && ok || bad "refusal names ASSUMED"
"$PS" decision add --assumed --text a --alternative b --rationale c >/dev/null
expect 0 "hands-off accept passes with ASSUMED decision" -- env HOME="$FAKEHOME" "$PS" accept --id m1
grep -qE "^next: none runnable — program.sh close" "$WS/out" && ok || bad "hands-off accept with nothing left prints the close hint: $(grep next "$WS/out")"
grep -q "every evidence row points at the same file" "$WS/err" && ok || bad "nine kinds behind one file draws the WARN: $(cat "$WS/err")"
grep -q "no gated reviewer dispatch" "$WS/err" && ok || bad "no reviewer dispatch draws the WARN"
"$PS" status > "$WS/out"; grep -q "hands-off (headless)" "$WS/out" && ok || bad "status shows hands-off reason"

# ---- malformed state / write failure ---------------------------------------------------------
cp "$SD/program.json" "$WS/good.json"
printf '{"milestones": [' > "$SD/program.json"
expect 5 "malformed state exits 5" -- "$PS" milestone add --id m2 --title t --branch b
[ -z "$(ls "$SD"/program.json.tmp.* 2>/dev/null)" ] && ok || bad "no temp file left behind"
cp "$WS/good.json" "$SD/program.json"

# ---- concurrency ---------------------------------------------------------------------------
"$PS" milestone add --id m2 --title t --branch b >/dev/null
for i in $(seq 1 20); do "$PS" evidence add --id m2 --kind a11y --note "n$i" >/dev/null 2>&1 & done; wait
n=$(jq '[.milestones[]|select(.id=="m2")|.evidence[]]|length' "$SD/program.json")
[ "$n" = "20" ] && ok || bad "20 concurrent evidence adds landed (got $n)"
[ ! -e "$SD/program.json.lock" ] && ok || bad "lock released"

# ---- detached HEAD ----------------------------------------------------------------------------
W2=$(mktemp -d); git -C "$W2" init -q -b main 2>/dev/null || git -C "$W2" init -q
git -C "$W2" -c user.name=t -c user.email=t@t commit -q --allow-empty -m i && git -C "$W2" checkout -q --detach
OVERSEER_ROOT="$W2" "$PS" init --goal g --slug g >/dev/null 2>&1
[ "$(jq -r .base_branch "$W2/.cc-artifacts/overseer/program.json")" = "main" ] && ok || bad "detached HEAD base defaults to main"
rm -rf "$W2"

# ---- dispatch check ----------------------------------------------------------------------------
printf 'Do the thing.\nVERIFY: make test\n' > "$WS/p1.md"
expect 2 "dispatch check refuses bare prompt" -- "$PS" dispatch check "$WS/p1.md"
grep -q "preamble clause" "$WS/err" && grep -q "TOUCH ONLY" "$WS/err" && grep -q "skill pinned" "$WS/err" && ok || bad "dispatch check names every miss"
{ cat "$PRE"; printf 'TOUCH ONLY: %s/a.php\nREAD FIRST: %s/skills/x/SKILL.md\nVERIFY: make test\n' "$WS" "$WS"; } > "$WS/p2-nomodel.md"
expect 2 "dispatch check refuses a prompt with no MODEL: line" -- "$PS" dispatch check "$WS/p2-nomodel.md"
grep -q "no MODEL: line" "$WS/err" && ok || bad "refusal names the missing MODEL line"
{ cat "$WS/p2-nomodel.md"; printf 'MODEL: opus\n'; } > "$WS/p2.md"
expect 0 "dispatch check passes complete prompt" -- "$PS" dispatch check "$WS/p2.md"
{ cat "$WS/p2-nomodel.md"; printf 'MODEL: inherit\n'; } > "$WS/p2-inherit.md"
expect 2 "tier opus refuses MODEL: inherit" -- "$PS" dispatch check "$WS/p2-inherit.md"
grep -q "above the program tier 'opus'" "$WS/err" && ok || bad "refusal names the tier"
{ cat "$WS/p2-nomodel.md"; printf 'MODEL: sonnet\n'; } > "$WS/p2-sonnet.md"
expect 0 "tier opus allows a model below opus" -- "$PS" dispatch check "$WS/p2-sonnet.md"
# 0.8.0: the templates read as sentences, and `MODEL: opus.` was refused in two real runs
{ cat "$WS/p2-nomodel.md"; printf 'MODEL: opus.\n'; } > "$WS/p2-period.md"
expect 0 "a sentence-ending period after the model is not part of its name" -- "$PS" dispatch check "$WS/p2-period.md"
{ cat "$WS/p2-nomodel.md"; printf 'MODEL: opu.\n'; } > "$WS/p2-typo.md"
expect 2 "control: a misspelt model with a period is still refused" -- "$PS" dispatch check "$WS/p2-typo.md"
grep -q "MODEL: opu is above" "$WS/err" && ok || bad "the refusal names the model without its period: $(head -1 "$WS/err")"
# tier auto: a seat may inherit the session model — a separate program, initialised with --model auto
W5=$(mktemp -d); git -C "$W5" init -q -b main 2>/dev/null || git -C "$W5" init -q
OVERSEER_ROOT="$W5" "$PS" init --goal g --slug g --model auto >/dev/null 2>&1
[ "$(jq -r .model "$W5/.cc-artifacts/overseer/program.json")" = "auto" ] && ok || bad "init stores --model auto"
expect 2 "tier auto still refuses MODEL: inherit on a worker" -- env OVERSEER_ROOT="$W5" "$PS" dispatch check "$WS/p2-inherit.md"
grep -q "for a worker seat" "$WS/err" && ok || bad "refusal says the seat, not only the tier: $(cat "$WS/err")"
{ cat "$PRE"; printf 'READ FIRST: %s/skills/x/SKILL.md\nYou WRITE NO FILES.\nRETURN (max 40 lines): a document\nMODEL: inherit\n' "$WS"; } > "$WS/p5-inherit.md"
expect 0 "tier auto allows MODEL: inherit on a reader" -- env OVERSEER_ROOT="$W5" "$PS" dispatch check "$WS/p5-inherit.md" --kind reader
OVERSEER_ROOT="$W5" "$PS" status | grep -q "model: auto" && ok || bad "status shows model: auto"
rm -rf "$W5"
sed 's/one change per step/one change per step, roughly/' "$WS/p2.md" > "$WS/p3.md"
expect 2 "dispatch check refuses a reworded clause" -- "$PS" dispatch check "$WS/p3.md"
sed 's/an out-of-set edit reclaims the card/an out-of-set edit is fine/' "$WS/p2.md" > "$WS/p3b.md"
expect 2 "dispatch check refuses a reworded SECOND line of a clause" -- "$PS" dispatch check "$WS/p3b.md"
grep -q "preamble clause 4" "$WS/err" && ok || bad "refusal names the clause: $(cat "$WS/err")"
awk 'NR==5{printf "%s ", $0; next} NR==6{sub(/^ +/, ""); print; next} {print}' "$WS/p2.md" > "$WS/p3c.md"
expect 0 "a reflowed clause (same words, one line) still passes" -- "$PS" dispatch check "$WS/p3c.md"
sed "s#$WS/skills/x/SKILL.md#/nonexistent/SKILL.md#" "$WS/p2.md" > "$WS/p4.md"
expect 2 "dispatch check refuses a skill path that does not exist" -- "$PS" dispatch check "$WS/p4.md"
expect 3 "dispatch check on missing file" -- "$PS" dispatch check "$WS/nope.md"
# reader kind: no scope/verify needed, RETURN + "write no file" needed
{ cat "$PRE"; printf 'READ FIRST: %s/skills/x/SKILL.md\nYou WRITE NO FILES.\nRETURN (max 40 lines): a document\nMODEL: opus\n' "$WS"; } > "$WS/p5.md"
expect 0 "dispatch check --kind reader passes a read-only prompt" -- "$PS" dispatch check "$WS/p5.md" --kind reader
expect 2 "dispatch check (worker) refuses the same read-only prompt" -- "$PS" dispatch check "$WS/p5.md"
{ cat "$PRE"; printf 'READ FIRST: %s/skills/x/SKILL.md\nRETURN: findings\n' "$WS"; } > "$WS/p6.md"
expect 2 "dispatch check --kind reviewer needs the read-only statement" -- "$PS" dispatch check "$WS/p6.md" --kind reviewer
expect 2 "dispatch check rejects an unknown kind" -- "$PS" dispatch check "$WS/p2.md" --kind boss
# the preamble is worker discipline: a reviewer/reader prompt carries none (0.3.2 — the gate used to demand "run the
# full check suite" verbatim in a prompt that also had to say "you write no file"); the SKILL's reviewer template is the fixture
printf 'Review the diff `git diff main...ov/m1` against %s/skills/x/SKILL.md.\nYou are read-only: you write no file and run no command that changes the tree.\nMODEL: opus\nOne line per finding. RETURN `CLEAN` when none.\n' "$WS" > "$WS/p7r.md"
expect 0 "dispatch check --kind reviewer passes the SKILL's template with no preamble" -- "$PS" dispatch check "$WS/p7r.md" --kind reviewer
expect 0 "dispatch check --kind reader passes with no preamble" -- "$PS" dispatch check "$WS/p7r.md" --kind reader
# dispatch-prompts.md's browser tester template is the fixture, with only MODEL and the skill path filled in: a template the gate refuses is sent reworded or not at all
awk '/^## Browser tester/{f=1} f&&/^```$/{n++; if(n==2) exit; next} f&&n==1' "$here/../../../../skills/overseer/references/dispatch-prompts.md" \
  | sed -e 's#^MODEL: <[^>]*>#MODEL: opus#' -e "s#^READ FIRST: <[^>]*>#READ FIRST: $WS/skills/x/SKILL.md#" > "$WS/p7w.md"
expect 0 "the browser tester template passes dispatch check --kind reader" -- "$PS" dispatch check "$WS/p7w.md" --kind reader
expect 2 "dispatch check (worker) still refuses a prompt with no preamble" -- "$PS" dispatch check "$WS/p7r.md"
grep -q "preamble clause" "$WS/err" && ok || bad "worker refusal names the preamble"
# followup kind: a message to a live worker — no preamble text, but it must say the preamble binds,
# keep TOUCH ONLY / VERIFY / RETURN and name the dispatch file it continues
printf 'Fix cycle 3 — same preamble and rules as your card %s/dispatch/3-fix-1.md; same TOUCH ONLY set plus b.php; same VERIFY; same RETURN shape.\n1. do x\n' "$WS" > "$WS/p8.md"
expect 0 "dispatch check --kind followup passes a complete follow-up" -- "$PS" dispatch check "$WS/p8.md" --kind followup
expect 2 "dispatch check (worker) refuses the same follow-up (no preamble text)" -- "$PS" dispatch check "$WS/p8.md"
printf 'Fix cycle 3 — three more items, same TOUCH ONLY, same VERIFY, same RETURN.\n1. do x\n' > "$WS/p9.md"
expect 2 "dispatch check --kind followup refuses one that neither names the preamble nor the dispatch file" -- "$PS" dispatch check "$WS/p9.md" --kind followup
grep -q "preamble still applies" "$WS/err" && grep -q "dispatch file it continues" "$WS/err" && ok || bad "followup refusal names both misses"
# --milestone: WARN per unpinned group of the milestone's kind; uninstalled group is a different WARN
"$PS" milestone add --id m4 --title Board --branch ov/m4 --kind board >/dev/null 2>&1
expect 0 "dispatch check --milestone passes with warnings" -- env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4
grep -q "kind board" "$WS/err" && grep -q "not installed" "$WS/err" && ok || bad "kind WARNs name the kind and the uninstalled groups: $(head -3 "$WS/err")"
grep -q "m4 has no rigour profile" "$WS/err" && ok || bad "an unset rigour WARNs on every gated dispatch: $(grep rigour "$WS/err")"
# size routes the pipeline: an M milestone with no taskmaster index registered after it that names it WARNs on a direct worker; S does not
grep -q "size M: m4 is briefed to taskmaster" "$WS/err" && ok || bad "direct worker on an M milestone WARNs about the skipped pipeline: $(grep size "$WS/err")"
mkdir -p "$SD/milestones/m4"; printf 'brief' > "$SD/milestones/m4/brief.md"; sleep 1; mkdir -p "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-m40-other"; printf '# m40 other\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-m40-other/00-INDEX.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "size M" "$WS/err" && ok || bad "a newer index for ANOTHER milestone (m40) must not cover m4"
mkdir -p "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing"; printf '# m4 landing — task index\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing/00-INDEX.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "size M" "$WS/err" && bad "index registered after m4 whose heading names m4 still WARNs" || ok
grep -q "marker" "$WS/err" && bad "an index without a marker on an unset-rigour milestone draws a marker WARN" || ok
mkdir -p "$WS/taskmaster-docs/tasks"; mv "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing" "$WS/taskmaster-docs/tasks/"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "size M" "$WS/err" && bad "an index taskmaster wrote under taskmaster-docs/tasks/ before 2026-11-14 still counts" || ok
mv "$WS/taskmaster-docs/tasks/2026-09-12-landing" "$WS/.cc-artifacts/taskmaster/tasks/"; rm -r "$WS/taskmaster-docs"
touch "$SD/milestones/m4/brief.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "size M" "$WS/err" && bad "amending the brief after the index must not revive the pipeline-skipped WARN" || ok
# rigour vs the index marker: a boosted index on a lean/standard milestone WARNs; an unboosted one on adversarial WARNs
"$PS" milestone set --id m4 --rigour standard --reason "one novel signal" >/dev/null
printf '# m4 landing — task index\n\nUltra: true (model=auto, effort=xhigh)\nGoal: true (model=auto, effort=xhigh)\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing/00-INDEX.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
# this program is hands-off (init Third above): the WARN names the residual, not a wrong token
grep -q "brief /ccm-work:task goal-lean" "$WS/err" && ok || bad "boosted index on a standard hands-off milestone points at goal-lean: $(grep -i rigour "$WS/err")"
printf '# m4 landing — task index\n\nGoal: true (boost=off) — requires task-runner >=0.32.0\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing/00-INDEX.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "marker" "$WS/err" && bad "a Goal: boost=off index on a standard milestone must not WARN" || ok
grep -q "briefed to taskmaster" "$WS/err" && bad "a Goal: boost=off index still proves the pipeline ran" || ok
printf '# m4 landing — task index\n\nUltra: true (model=auto, effort=xhigh)\nGoal: true (model=auto, effort=xhigh)\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing/00-INDEX.md"
W6=$(mktemp -d); git -C "$W6" init -q -b main 2>/dev/null || git -C "$W6" init -q
OVERSEER_ROOT="$W6" "$PS" init --goal g --slug g >/dev/null 2>&1; OVERSEER_ROOT="$W6" "$PS" milestone add --id m1 --title t --branch b --rigour standard >/dev/null
mkdir -p "$W6/.cc-artifacts/taskmaster/tasks/2026-09-12-m1-x"; printf '# m1 x\nUltra: true (model=auto, effort=xhigh)\n' > "$W6/.cc-artifacts/taskmaster/tasks/2026-09-12-m1-x/00-INDEX.md"
env HOME="$FAKEHOME" OVERSEER_ROOT="$W6" "$PS" dispatch check "$WS/p2.md" --milestone m1 2> "$WS/err" >/dev/null
grep -q "code red-team was bought where the profile says not to" "$WS/err" && ok || bad "boosted index on a standard interactive milestone WARNs: $(grep -i rigour "$WS/err")"
rm -rf "$W6"
grep -q "briefed to taskmaster" "$WS/err" && bad "the marker WARN must not also claim the pipeline was skipped" || ok
grep -q "no rigour profile" "$WS/err" && bad "a set rigour still draws the unset WARN" || ok
"$PS" milestone set --id m4 --rigour adversarial --reason "money maths" >/dev/null
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "marker" "$WS/err" && bad "boosted index on an adversarial milestone must not WARN" || ok
printf '# m4 landing — task index\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing/00-INDEX.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "carries no Ultra: marker" "$WS/err" && ok || bad "unboosted index on an adversarial milestone WARNs: $(grep -i marker "$WS/err")"
printf '# m4 landing — task index\n\nGoal: true (boost=off)\n' > "$WS/.cc-artifacts/taskmaster/tasks/2026-09-12-landing/00-INDEX.md"
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m4 2> "$WS/err" >/dev/null
grep -q "never goal-lean" "$WS/err" && ok || bad "a Goal: boost=off index on an adversarial milestone WARNs: $(grep -i marker "$WS/err")"
# ccm-work's index grammar (0.15.0): an index names its milestone by a `Milestone: <id>` marker above its first table, and a boost
#   marker is read there only, exact from its first character.
W7=$(mktemp -d); git -C "$W7" init -q -b main 2>/dev/null || git -C "$W7" init -q
OVERSEER_ROOT="$W7" "$PS" init --goal g --slug g >/dev/null 2>&1; OVERSEER_ROOT="$W7" "$PS" milestone add --id m1 --title t --branch b --rigour adversarial >/dev/null
T7="$W7/.cc-artifacts/taskmaster/tasks"; mkdir -p "$T7/2026-12-07-refunds"
idx7() { { printf '# Refunds — cards\n\n## Upgraded statement\n\n> Refunds never go negative.\n> Admins see each refund.\n\n'; printf '%s\n' "$@"; printf '\n| Card | Status |\n|---|---|\n| 1 | pending |\n'; } > "$T7/2026-12-07-refunds/00-INDEX.md"; }
d7() { env HOME="$FAKEHOME" OVERSEER_ROOT="$W7" "$PS" dispatch check "$WS/p2.md" --milestone m1 2> "$WS/err" >/dev/null; }
idx7 'Ultra: true (model=auto, effort=xhigh)' 'Milestone: m1'; d7
grep -q "briefed to taskmaster" "$WS/err" && bad "an index naming m1 by its Milestone: marker past line 5 still draws the pipeline WARN" || ok
grep -q "marker" "$WS/err" && bad "an Ultra: index on an adversarial milestone draws a marker WARN: $(cat "$WS/err")" || ok
idx7 'goal: true (model=auto, effort=xhigh)' 'Milestone: m1'; d7
grep -q "carries no Ultra: marker" "$WS/err" && ok || bad "a lowercase goal: true is no boost marker: $(grep -i marker "$WS/err")"
idx7 'Milestone: m1'; printf '\nUltra: true (model=auto, effort=xhigh)\n' >> "$T7/2026-12-07-refunds/00-INDEX.md"; d7
grep -q "carries no Ultra: marker" "$WS/err" && ok || bad "an Ultra: line below the card table is no boost marker: $(grep -i marker "$WS/err")"
idx7 'Milestone: m1'; sleep 1; mkdir -p "$T7/2026-12-07-m1-retry"
printf '# m1 retry\nUltra: true (model=auto, effort=xhigh)\nMilestone: m2\n\n| Card | Status |\n|---|---|\n| 1 | pending |\n' > "$T7/2026-12-07-m1-retry/00-INDEX.md"; d7
grep -q "carries no Ultra: marker" "$WS/err" && ok || bad "a newer index whose path names m1 but whose Milestone: marker names m2 does not stand for m1: $(grep -i marker "$WS/err")"
# Two indexes of m1 in one second, which bash 3.2 reads -nt to: the newer within it wins, whichever find lists first. Times pinned with python3.
# pin_ns <ns> <file>...: atime and mtime to <ns> since the epoch; status 1 without python3 or on a filesystem that keeps less.
pin_ns() { command -v python3 >/dev/null 2>&1 && python3 -c 'import os, sys
n = int(sys.argv[1])
for f in sys.argv[2:]:
    os.utime(f, ns=(n, n))
    if os.stat(f).st_mtime_ns != n: sys.exit(1)' "$@" 2>/dev/null; }
sec_of() { python3 -c 'import os, sys; print(os.stat(sys.argv[1]).st_mtime_ns // 10**9)' "$1" 2>/dev/null; } # <file>: its mtime's whole second
NSEC=1000000000
I7="$T7/2026-12-07-refunds/00-INDEX.md"; J7="$T7/2026-12-07-refunds-again/00-INDEX.md"; mkdir -p "${J7%/*}"
idx7 'Milestone: m1'; printf '# again\n\nUltra: true (model=auto, effort=xhigh)\nMilestone: m1\n\n| Card | Status |\n|---|---|\n| 1 | pending |\n' > "$J7"
if SEC=$(sec_of "$J7") && pin_ns $((SEC * NSEC + 100000000)) "$J7" && pin_ns $((SEC * NSEC + 900000000)) "$I7"; then
  d7; grep -q "the card index $I7 carries no Ultra: marker" "$WS/err" && ok || bad "same second: the newer index, with no marker, is read: $(cat "$WS/err")"
  pin_ns $((SEC * NSEC + 900000000)) "$J7"; pin_ns $((SEC * NSEC + 100000000)) "$I7"
  d7; grep -q "marker" "$WS/err" && bad "same second: the newer index, with the marker, is read: $(cat "$WS/err")" || ok
else
  echo "SKIP: same-second card indexes: no python3, or whole-second mtimes"
fi
rm -rf "$W7"
rm -rf "$WS/.cc-artifacts/taskmaster"
"$PS" milestone add --id m5 --title Small --branch ov/m5 --size S >/dev/null 2>&1
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m5 2> "$WS/err" >/dev/null
grep -q "size S" "$WS/err" && bad "an S milestone WARNs on a direct worker" || ok
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p5.md" --kind reader --milestone m4 2> "$WS/err" >/dev/null
grep -q "briefed to taskmaster" "$WS/err" && bad "a reader dispatch draws the size WARN" || ok
"$PS" milestone add --id m7 --title Login --branch ov/m7 --kind auth --rigour lean >/dev/null 2>&1
env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m7 2> "$WS/err" >/dev/null
grep -q "kind auth is never lean" "$WS/err" && ok || bad "a lean surface kind WARNs: $(grep -i lean "$WS/err")"
# a file under milestones/<id>/dispatch/ names its milestone without --milestone, and is recorded in .gated
mkdir -p "$SD/milestones/m5/dispatch"; cp "$WS/p2.md" "$SD/milestones/m5/dispatch/9.md"
expect 0 "dispatch check derives the milestone from the file's path" -- env HOME="$FAKEHOME" "$PS" dispatch check "$SD/milestones/m5/dispatch/9.md"
grep -q "m5 has no rigour profile" "$WS/err" && ok || bad "path-derived milestone draws the milestone WARNs: $(cat "$WS/err")"
grep -qE "^[0-9]+ worker 9\.md [0-9T:Z-]+$" "$SD/milestones/m5/dispatch/.gated" && ok || bad "path-derived dispatch is recorded in .gated"
[ ! -f "$WS/.gated" ] && ok || bad "a prompt outside a dispatch dir is not recorded"
expect 2 "dispatch check --milestone unknown id" -- "$PS" dispatch check "$WS/p2.md" --milestone m77
# dense card WARN: the fixture preamble clauses + 20 items
{ cat "$WS/p2.md"; for i in $(seq 1 20); do printf '%s. do thing %s\n' "$i" "$i"; done; } > "$WS/p10.md"
expect 0 "dense card still passes" -- "$PS" dispatch check "$WS/p10.md"
grep -q "dense card" "$WS/err" && ok || bad "dense card WARN"
expect 0 "twelve items is not dense" -- "$PS" dispatch check "$WS/p2.md"
grep -q "dense card" "$WS/err" && bad "false dense WARN on a normal card" || ok
{ cat "$WS/p2.md"; printf 'Apply the findings in findings.md and read decisions.md first.\nThen run npm run dev to check.\n' ; } > "$WS/p7.md"
expect 0 "dispatch check passes with warnings" -- "$PS" dispatch check "$WS/p7.md"
grep -q "findings.md is mentioned without an absolute path" "$WS/err" && grep -q "decisions.md is mentioned" "$WS/err" && grep -q "dev server" "$WS/err" && ok || bad "dispatch check warns on relative state files and an unstopped dev server: $(cat "$WS/err")"
# skill-path resolver: cache fallback picks the newest dir that HAS the file; missing → 1
SP="$here/../skill-path.sh"
FAKEHOME=$(mktemp -d); mkdir -p "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.9.0/skills/s" "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.10.0/skills/other" "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.2.0/skills/s"
printf x > "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.9.0/skills/s/SKILL.md"; printf x > "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.2.0/skills/s/SKILL.md"
got=$(HOME="$FAKEHOME" PATH=/usr/bin:/bin bash "$SP" pl s 2>/dev/null)
[ "$got" = "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.9.0/skills/s/SKILL.md" ] && ok || bad "skill-path picks 0.9.0 (newest dir with the file, not 0.10.0): $got"
HOME="$FAKEHOME" PATH=/usr/bin:/bin bash "$SP" pl s 2>&1 >/dev/null | grep -q "newest cache dir 0.9.0" && ok || bad "skill-path names the route it used"
expect 1 "skill-path missing skill exits 1" -- env HOME="$FAKEHOME" PATH=/usr/bin:/bin bash "$SP" pl nope
mkdir -p "$FAKEHOME/proj/.claude/skills/s"; printf x > "$FAKEHOME/proj/.claude/skills/s/SKILL.md"
[ "$(HOME="$FAKEHOME" PATH=/usr/bin:/bin bash "$SP" project s --project "$FAKEHOME/proj")" = "$FAKEHOME/proj/.claude/skills/s/SKILL.md" ] && ok || bad "skill-path resolves a project skill"
# CLI route: the list carries every project's rows; only THIS project's (or a user-scope) row may win
FAKEBIN=$(mktemp -d); mkdir -p "$FAKEHOME/here" "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.10.0/skills/s"; printf x > "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.10.0/skills/s/SKILL.md"
cat > "$FAKEBIN/claude" <<EOS
#!/bin/sh
cat <<'J'
[{"id":"pl@mkt","version":"0.10.0","scope":"local","enabled":true,"installPath":"$FAKEHOME/.claude/plugins/cache/mkt/pl/0.10.0","projectPath":"$FAKEHOME/elsewhere"},
 {"id":"pl@mkt","version":"0.9.0","scope":"local","enabled":true,"installPath":"$FAKEHOME/.claude/plugins/cache/mkt/pl/0.9.0","projectPath":"$FAKEHOME/here"},
 {"id":"pl@mkt","version":"0.2.0","scope":"user","enabled":true,"installPath":"$FAKEHOME/.claude/plugins/cache/mkt/pl/0.2.0"}]
J
EOS
chmod +x "$FAKEBIN/claude"; JQDIR=$(dirname "$(command -v jq)")
got=$(HOME="$FAKEHOME" PATH="$FAKEBIN:$JQDIR:/usr/bin:/bin" bash "$SP" pl s --project "$FAKEHOME/here" 2>/dev/null)
[ "$got" = "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.9.0/skills/s/SKILL.md" ] && ok || bad "skill-path CLI route picks THIS project's row (0.9.0), not another project's newer 0.10.0: $got"
got=$(cd "$FAKEHOME/here" && HOME="$FAKEHOME" PATH="$FAKEBIN:$JQDIR:/usr/bin:/bin" bash "$SP" pl s 2>/dev/null)
[ "$got" = "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.9.0/skills/s/SKILL.md" ] && ok || bad "skill-path CLI route resolves the project from the cwd: $got"
got=$(cd "$FAKEHOME" && HOME="$FAKEHOME" PATH="$FAKEBIN:$JQDIR:/usr/bin:/bin" bash "$SP" pl s 2>/dev/null)
[ "$got" = "$FAKEHOME/.claude/plugins/cache/mkt/pl/0.2.0/skills/s/SKILL.md" ] && ok || bad "skill-path CLI route falls to the user-scope row outside any listed project, never another project's: $got"
rm -rf "$FAKEHOME" "$FAKEBIN"

# ---- capability-scan: CI mismatch, no unknown sentinel ------------------------------------------
W3=$(mktemp -d); git -C "$W3" init -q -b master 2>/dev/null || git -C "$W3" init -q
mkdir -p "$W3/.github/workflows"; printf 'on:\n  push:\n    branches: [main]\n  pull_request:\n    branches: [main]\njobs: {}\n' > "$W3/.github/workflows/tests.yml"
out=$(PATH=/usr/bin:/bin HOME="$W3" "$SCAN" --root "$W3" 2>/dev/null)
printf '%s' "$out" | grep -q "does not trigger on base 'master'" && ok || bad "scan flags CI branch mismatch: $out"
printf '%s' "$out" | grep "^# install" | grep -q "playwright" && bad "scan still lists playwright as installable" || ok
js=$(PATH=/usr/bin:/bin HOME="$W3" "$SCAN" --root "$W3" --json 2>/dev/null)
printf '%s' "$js" | jq -e '(.phases|map(.installed[])|index("unknown"))==null and .cli_available==false and (.ci[0].triggers_on_base==false)' >/dev/null && ok || bad "scan --json: no unknown, ci parsed: $js"
# accept trusts capabilities.tsv for "installed": a plugin kinds.tsv names but the scan never lists reads as uninstalled, and its group stops gating
scanned=$(printf '%s' "$js" | jq -r '.phases[] | .installed[], .missing[]' | sort -u)
for p in $(grep -v '^#' "$here/../../kinds.tsv" | cut -f2 | tr ' |' '\n\n' | grep ':' | cut -d: -f1 | grep -vx project | sort -u); do
  printf '%s\n' "$scanned" | grep -qx "$p" && ok || bad "capability-scan lists $p, which kinds.tsv requires"
done
rm -rf "$W3"

# ---- session-root gate ------------------------------------------------------------------------
SESS=deadbeef-0000; ENC_OTHER="-Users-someone-other-project"; ENC_HERE=$(printf '%s' "$WS" | sed 's#[^A-Za-z0-9]#-#g')
mkdir -p "$FAKEHOME/.claude/projects/$ENC_OTHER"; printf '{}\n' > "$FAKEHOME/.claude/projects/$ENC_OTHER/$SESS.jsonl"
rm -f "$SD/program.json"
expect 2 "init refused from a session opened in another project" -- env HOME="$FAKEHOME" CLAUDE_CODE_SESSION_ID="$SESS" "$PS" init --goal g --slug g
grep -q "transcript dir -Users-someone-other-project" "$WS/err" && grep -q "foreign-session" "$WS/err" && ok || bad "refusal names the session's project and the override: $(head -2 "$WS/err")"
expect 0 "init with --foreign-session records the reason" -- env HOME="$FAKEHOME" CLAUDE_CODE_SESSION_ID="$SESS" "$PS" init --goal g --slug g --foreign-session "simulation from the marketplace"
[ "$(jq -r .foreign_session_reason "$SD/program.json")" = "simulation from the marketplace" ] && ok || bad "foreign reason stored"
"$PS" milestone add --id m1 --title t --branch b >/dev/null
expect 0 "dispatch check --milestone on a foreign program passes with a WARN" -- env HOME="$FAKEHOME" "$PS" dispatch check "$WS/p2.md" --milestone m1
grep -q "foreign session" "$WS/err" && ok || bad "foreign session WARN on dispatch"
rm -f "$SD/program.json"; mkdir -p "$FAKEHOME/.claude/projects/$ENC_HERE"; printf '{}\n' > "$FAKEHOME/.claude/projects/$ENC_HERE/$SESS.jsonl"; rm -rf "$FAKEHOME/.claude/projects/$ENC_OTHER"
expect 0 "init allowed when the session's project is this root" -- env HOME="$FAKEHOME" CLAUDE_CODE_SESSION_ID="$SESS" "$PS" init --goal g --slug g
expect 0 "init fail-open when the session id has no transcript" -- env HOME="$FAKEHOME" CLAUDE_CODE_SESSION_ID="unknown-id" "$PS" init --goal g --slug g

# ---- history, log, suggestions, close divergence, plugins-used ----------------------------------
W2=$(mktemp -d); git -C "$W2" init -q -b main 2>/dev/null || git -C "$W2" init -q
git -C "$W2" -c user.email=t@t -c user.name=t commit -q --allow-empty -m base
git -C "$W2" branch ov/a; git -C "$W2" branch ov/b
git -C "$W2" -c user.email=t@t -c user.name=t commit -q --allow-empty -m tip-a && git -C "$W2" branch -f ov/a HEAD && git -C "$W2" checkout -q main
git -C "$W2" checkout -q ov/b && git -C "$W2" -c user.email=t@t -c user.name=t commit -q --allow-empty -m tip-b && git -C "$W2" checkout -q main
P2() { env OVERSEER_ROOT="$W2" "$PS" "$@"; }
P2 init --goal g2 --slug g2 >/dev/null
expect 0 "add a (board)" -- env OVERSEER_ROOT="$W2" "$PS" milestone add --id m1 --title A --branch ov/a --kind board
expect 0 "add b" -- env OVERSEER_ROOT="$W2" "$PS" milestone add --id m2 --title B --branch ov/b
[ "$(jq -r '.milestones[0].history[0].status' "$W2/.cc-artifacts/overseer/program.json")" = queued ] && ok || bad "history starts at queued"
P2 milestone set --id m1 --status building >/dev/null; P2 milestone set --id m2 --status building >/dev/null
jq -e '.milestones[0].history|length==2 and .[1].status=="building"' "$W2/.cc-artifacts/overseer/program.json" >/dev/null && ok || bad "history records set"
expect 0 "suggestion add" -- env OVERSEER_ROOT="$W2" "$PS" suggestion add --text "pagination on the index" --from m1
grep -q "pagination on the index" "$W2/.cc-artifacts/overseer/suggestions.md" && ok || bad "suggestion row written"
expect 0 "log" -- env OVERSEER_ROOT="$W2" "$PS" log
grep -q "status → building" "$WS/out" && grep -q "suggestion" "$WS/out" && head -1 "$WS/out" | grep -q "^at" && ok || bad "log lists status changes and suggestions in order: $(head -3 "$WS/out")"
P2 decision add --text "keep vanilla css" --rationale "one screen" >/dev/null
expect 0 "log again" -- env OVERSEER_ROOT="$W2" "$PS" log
grep -qE "^20[0-9]{2}-[0-9]{2}-[0-9]{2}T[0-9:]+Z	-	decision keep vanilla css$" "$WS/out" && grep -qE "^20[0-9]{2}-[^	]+	m1	suggestion pagination on the index$" "$WS/out" && ok || bad "log parses decision and suggestion rows into at/milestone/event: $(grep -E 'decision|suggestion' "$WS/out")"
# force both done through the state file (accept needs nine evidence files; the divergence gate is what is under test)
jq '(.milestones[]) |= (.status="done" | .history = [{status:"queued",at:"2026-01-01T00:00:00Z"},{status:"building",at:"2026-01-01T00:05:00Z"},{status:"done",at:"2026-01-01T01:00:00Z"}])' "$W2/.cc-artifacts/overseer/program.json" > "$W2/pj" && mv "$W2/pj" "$W2/.cc-artifacts/overseer/program.json"
forge_seal "$W2/.cc-artifacts/overseer/program.json"
expect 0 "status shows wall time" -- env OVERSEER_ROOT="$W2" "$PS" status
grep -q "55 min" "$WS/out" && ok || bad "wall column (want 55 min): $(sed -n 4,6p "$WS/out")"
expect 2 "close refuses divergent done branches" -- env OVERSEER_ROOT="$W2" "$PS" close
grep -q "ov/a<->ov/b" "$WS/err" && grep -q "integration" "$WS/err" && ok || bad "refusal names the pair and the integration route: $(head -2 "$WS/err")"
printf 'phase\tinstalled\tmissing\nbuild\tccm-work,ccm-code,ccm-design\t-\nguard\tccm-guard\t-\n' > "$W2/.cc-artifacts/overseer/capabilities.tsv"
mkdir -p "$W2/.cc-artifacts/overseer/milestones/m1/dispatch/.claude/candor" "$W2/.cc-artifacts/overseer/milestones/m1/dispatch/.cc-artifacts/candor"; printf 'READ: /x/.claude/plugins/cache/mkt/ccm-design/1.0.0/skills/a11y-audit/SKILL.md\nAGENT: ccm-code:code-reviewer\n' > "$W2/.cc-artifacts/overseer/milestones/m1/dispatch/1.md"; printf 'x' > "$W2/.cc-artifacts/overseer/milestones/m1/dispatch/.claude/candor/last"; printf 'x' > "$W2/.cc-artifacts/overseer/milestones/m1/dispatch/.cc-artifacts/candor/last"
expect 0 "close --divergent-ok passes and records" -- env OVERSEER_ROOT="$W2" "$PS" close --divergent-ok "user merges after review"
grep -q "closed with divergent done branches" "$W2"/.cc-artifacts/overseer/archive/g2-*/decisions.md && ok || bad "divergent-ok decision row, archived with the program"
grep -q "installed per the scan: 4" "$WS/out" && grep -q "pinned in a dispatch: 2" "$WS/out" && grep -q "never pinned: ccm-guard ccm-work · skills pinned: a11y-audit" "$WS/out" && ok || bad "plugins-used line counts AGENT lines too, and names the pinned skills: $(grep 'plugins' "$WS/out")"
[ ! -d "$W2"/.cc-artifacts/overseer/archive/g2-*/milestones/m1/dispatch/.claude ] && [ ! -d "$W2"/.cc-artifacts/overseer/archive/g2-*/milestones/m1/dispatch/.cc-artifacts ] && ok || bad "foreign hook scratch dirs (.cc-artifacts/ and the older .claude/) pruned from the archive"
grep -q "deferred suggestions (1)" "$WS/out" && grep -qx "  m1: pagination on the index" "$WS/out" && ok || bad "suggestions printed at close without a trailing pipe: $(grep -A1 'deferred' "$WS/out")"
ls "$W2"/.cc-artifacts/overseer/archive/g2-*/suggestions.md >/dev/null 2>&1 && ok || bad "suggestions.md archived"
# integration kind lifts the gate
P2 init --goal g3 --slug g3 >/dev/null
P2 milestone add --id m1 --title A --branch ov/a >/dev/null; P2 milestone add --id m2 --title B --branch ov/b >/dev/null; P2 milestone add --id m3 --title I --branch main --kind integration >/dev/null
jq '(.milestones[]) |= (.status="done")' "$W2/.cc-artifacts/overseer/program.json" > "$W2/pj" && mv "$W2/pj" "$W2/.cc-artifacts/overseer/program.json"
forge_seal "$W2/.cc-artifacts/overseer/program.json"
expect 0 "close passes with a done integration milestone" -- env OVERSEER_ROOT="$W2" "$PS" close
rm -rf "$W2"

# ---- a project root with a space (0.3.2: word-split file lists and a space-free pin regex made accept impossible) ----
W8="$(mktemp -d)/my proj"; mkdir -p "$W8/.claude/skills/stacky"; printf 'x' > "$W8/.claude/skills/stacky/SKILL.md"
git -C "$W8" init -q -b main 2>/dev/null || git -C "$W8" init -q
env OVERSEER_ROOT="$W8" "$PS" init --goal g --slug g >/dev/null 2>&1
env OVERSEER_ROOT="$W8" "$PS" milestone add --id m1 --title t --branch ov/m1 --rigour standard >/dev/null 2>&1; env OVERSEER_ROOT="$W8" "$PS" milestone set --id m1 --status building >/dev/null 2>&1
S8="$W8/.cc-artifacts/overseer/milestones/m1/dispatch"; mkdir -p "$S8"
{ cat "$PRE"; printf 'TOUCH ONLY: %s/a.php\nREAD FIRST: %s/.claude/skills/stacky/SKILL.md\nREAD FIRST: %s\nVERIFY: make test\nMODEL: opus\n' "$W8" "$W8" "$TESTSK"; } > "$S8/1.md"
expect 0 "dispatch check pins a project skill under a path with a space" -- env OVERSEER_ROOT="$W8" HOME="$FAKEHOME" "$PS" dispatch check "$S8/1.md" --kind worker --milestone m1
grep -q "no gated dispatch for m1 pins" "$WS/err" && bad "spaced root: kind groups read from the gated file: $(cat "$WS/err")" || ok
{ printf 'READ FIRST: %s/.claude/skills/stacky/SKILL.md\nYou WRITE NO FILES.\nRETURN: findings\nMODEL: opus\n' "$W8"; } > "$S8/2-review-x.md"
env OVERSEER_ROOT="$W8" HOME="$FAKEHOME" "$PS" dispatch check "$S8/2-review-x.md" --kind reviewer >/dev/null 2>&1
sleep 1
for k in tests browser-happy browser-error viewport:mobile viewport:tablet viewport:desktop keyboard motion console-clean; do
  f="$W8/$k.txt"; mkfile "$f"; env OVERSEER_ROOT="$W8" "$PS" evidence add --id m1 --kind "$k" --note n --file "$f" >/dev/null 2>&1; done
expect 0 "accept passes under a project root with a space" -- env OVERSEER_ROOT="$W8" HOME="$FAKEHOME" "$PS" accept --id m1
rm -rf "$(dirname "$W8")"

# ---- evidence profiles: a milestone kind with no screen (kinds.tsv column 4) --------------------
# the required evidence set used to be one global list of nine browser kinds, so an audit, research
# or CLI/library milestone could never satisfy accept — there is no viewport to walk — and every one
# of them ended parked. accept now reads the required set from the milestone kind's profile.
W9=$(mktemp -d); git -C "$W9" init -q -b main 2>/dev/null || git -C "$W9" init -q
mkdir -p "$W9/.claude/skills/proj"; printf 'x' > "$W9/.claude/skills/proj/SKILL.md"
PROJSK="$W9/.claude/skills/proj/SKILL.md"; S9="$W9/.cc-artifacts/overseer"
# the home whose plugin cache holds the testing skill fixture: an uninstalled group is a WARN,
# so the library case below can only prove its REFUSAL with testing installed and unpinned
H9="${TESTSK%%/.claude/plugins/*}"
P9() { env OVERSEER_ROOT="$W9" HOME="$H9" "$PS" "$@"; }
P9 init --goal "audit this repo" --slug prof >/dev/null 2>&1
expect 0 "milestone add --kind audit" -- P9 milestone add --id m1 --title "Gate audit" --branch ov/m1 --kind audit --size S
expect 0 "milestone add --kind library" -- P9 milestone add --id m2 --title "CLI flag" --branch ov/m2 --kind library --size S
P9 milestone set --id m1 --status building >/dev/null
expect 2 "accept refuses a headless milestone with no evidence" -- P9 accept --id m1
grep -q "evidence profile headless" "$WS/err" && grep -q "run-log" "$WS/err" && ok || bad "the refusal names the profile and run-log: $(head -1 "$WS/err")"
grep -qE "viewport|browser-happy|keyboard" "$WS/err" && bad "a headless milestone was asked for browser evidence: $(head -1 "$WS/err")" || ok
expect 2 "run-log is a file kind: no --file is refused" -- P9 evidence add --id m1 --kind run-log --note "ran it"
expect 2 "run-log --file must exist" -- P9 evidence add --id m1 --kind run-log --note "ran it" --file "$W9/nope.txt"
: > "$W9/empty.log"
expect 2 "run-log --file must be non-empty" -- P9 evidence add --id m1 --kind run-log --note "ran it" --file "$W9/empty.log"
mkdir -p "$S9/milestones/m1/dispatch"; wprompt "$S9/milestones/m1/dispatch/1.md" "$PROJSK"
expect 0 "audit worker dispatch gates on the stack pin alone" -- P9 dispatch check "$S9/milestones/m1/dispatch/1.md" --kind worker --milestone m1
sleep 1; mkfile "$W9/suite.txt"; mkfile "$W9/run.txt"
expect 0 "evidence add --kind run-log" -- P9 evidence add --id m1 --kind run-log --note "./gate.sh --check, exit 0" --file "$W9/run.txt"
expect 0 "evidence add --kind tests on a headless milestone" -- P9 evidence add --id m1 --kind tests --note "suite + lint" --file "$W9/suite.txt"
expect 0 "accept closes an audit milestone on tests + run-log alone" -- P9 accept --id m1
grep -q "ccm-work:testing-best-practices" "$WS/err" && bad "kind audit demanded a testing pin it does not declare: $(head -1 "$WS/err")" || ok
grep -q "same file" "$WS/err" && bad "two distinct files drew the one-file WARN" || ok
jq -e '.milestones[]|select(.id=="m1")|.status=="done"' "$S9/program.json" >/dev/null && ok || bad "the audit milestone is done"
# library is headless too, but its row declares the testing group: the evidence set and the skill
# groups are separate gates, and a headless profile lifts neither
P9 milestone set --id m2 --status building >/dev/null
mkdir -p "$S9/milestones/m2/dispatch"; wprompt "$S9/milestones/m2/dispatch/1.md" "$PROJSK"
P9 dispatch check "$S9/milestones/m2/dispatch/1.md" --kind worker --milestone m2 >/dev/null 2>&1
sleep 1
P9 evidence add --id m2 --kind tests --note "suite" --file "$W9/suite.txt" >/dev/null 2>&1
P9 evidence add --id m2 --kind run-log --note "npx tool --help" --file "$W9/run.txt" >/dev/null 2>&1
expect 2 "a library milestone with both evidence kinds still needs its testing pin" -- P9 accept --id m2
grep -q "ccm-work:testing-best-practices" "$WS/err" && ok || bad "the unpinned group is named on a headless kind too: $(head -1 "$WS/err")"
rprompt "$S9/milestones/m2/dispatch/2-review.md" "$TESTSK"
P9 dispatch check "$S9/milestones/m2/dispatch/2-review.md" --kind reviewer --milestone m2 >/dev/null 2>&1
expect 0 "accept closes a library milestone once the testing group is pinned" -- P9 accept --id m2
# the headless set does not leak into a kind that HAS a screen
expect 0 "add a feature milestone" -- P9 milestone add --id m3 --title "Clients list" --branch ov/m3 --kind feature --size S
P9 milestone set --id m3 --status building >/dev/null
expect 0 "run-log is recordable on a ui-profile milestone" -- P9 evidence add --id m3 --kind run-log --note "artisan test" --file "$W9/run.txt"
P9 evidence add --id m3 --kind tests --note "suite" --file "$W9/suite.txt" >/dev/null 2>&1
expect 2 "a feature milestone is still refused without the browser evidence" -- P9 accept --id m3
grep -q "evidence profile ui" "$WS/err" && grep -q "browser-happy" "$WS/err" && grep -q "viewport:mobile" "$WS/err" && grep -q "motion" "$WS/err" && ok || bad "the ui profile still demands the nine: $(head -1 "$WS/err")"
grep -q " run-log" "$WS/err" && bad "run-log was demanded of a ui-profile milestone" || ok
# run-log is a FILE kind, so the read-before-record gate covers it like any screenshot: a captured
# run nobody opened proves as little as a screenshot nobody opened
mkfile "$W9/unread.log"
payload s9 "$W9" "$W9/run.txt" | bash "$TR"
expect 0 "run-log passes the read gate for a file this session Read" -- env OVERSEER_ROOT="$W9" HOME="$H9" CLAUDE_CODE_SESSION_ID=s9 "$PS" evidence add --id m3 --kind run-log --note "looked" --file "$W9/run.txt"
expect 2 "run-log is refused for a file this session never Read" -- env OVERSEER_ROOT="$W9" HOME="$H9" CLAUDE_CODE_SESSION_ID=s9 "$PS" evidence add --id m3 --kind run-log --note "claimed" --file "$W9/unread.log"
# a profile word kinds.tsv does not define is refused at milestone add — a typo would silently fall
# back to the nine browser kinds, which is the failure this column exists to fix
PLUG="$W9/plug"; mkdir -p "$PLUG/scripts"; cp "$PS" "$PLUG/scripts/program.sh"; cp "$here/../../kinds.tsv" "$PLUG/kinds.tsv"
printf 'ghost\tstack\ta kind whose profile word is a typo\thedless\n' >> "$PLUG/kinds.tsv"
expect 2 "milestone add refuses a kind whose kinds.tsv profile is not a profile" -- env OVERSEER_ROOT="$W9" HOME="$H9" bash "$PLUG/scripts/program.sh" milestone add --id m8 --title t --branch b --kind ghost
grep -q "ui headless" "$WS/err" && ok || bad "the refusal names the known profiles: $(head -1 "$WS/err")"
printf 'ghost2\tstack\ta kind added at runtime with a real profile\theadless\n' >> "$PLUG/kinds.tsv"
expect 0 "a kinds.tsv row carrying a valid profile is accepted (the column is data, not hard-coded)" -- env OVERSEER_ROOT="$W9" HOME="$H9" bash "$PLUG/scripts/program.sh" milestone add --id m9 --title t --branch b --kind ghost2
rm -rf "$W9"

# ---- the process-cost line after accept --------------------------------------------------------------
# accept computes one start, the earliest of the milestone's briefed and building times and the gating times `dispatch check` stores in
# .gated, and uses it for both the `actual:` minutes and the cost line. How the transcript is counted is task-runner's
# scripts/__tests__/run-cost.test.sh, on the same block; here only which start accept passes.
W10=$(mktemp -d); git -C "$W10" init -q -b main 2>/dev/null || git -C "$W10" init -q
mkdir -p "$W10/.claude/skills/proj"; printf 'x' > "$W10/.claude/skills/proj/SKILL.md"; S10="$W10/.cc-artifacts/overseer"
H10="$W10/home"; T10="$H10/.claude/projects/-p"; mkdir -p "$T10/s10/subagents"
P10() { env OVERSEER_ROOT="$W10" HOME="$H10" TZ=UTC "$PS" "$@"; }
A10() { env CLAUDE_CODE_SESSION_ID=s10 OVERSEER_ROOT="$W10" HOME="$H10" TZ=UTC "$PS" accept --id "$1"; }
ready() { # ready <id>: one gated worker dispatch, then both headless evidence kinds
  mkdir -p "$S10/milestones/$1/dispatch"; wprompt "$S10/milestones/$1/dispatch/1.md" "$W10/.claude/skills/proj/SKILL.md"
  P10 dispatch check "$S10/milestones/$1/dispatch/1.md" --kind worker --milestone "$1" >/dev/null 2>&1
  sleep 1; mkfile "$W10/$1-tests.txt"; mkfile "$W10/$1-run.txt"
  P10 evidence add --id "$1" --kind tests --note n --file "$W10/$1-tests.txt" >/dev/null 2>&1
  P10 evidence add --id "$1" --kind run-log --note n --file "$W10/$1-run.txt" >/dev/null 2>&1
}
at() { jq --arg id "$1" --arg st "$2" --arg at "$3" '(.milestones[]|select(.id==$id)|.history[]|select(.status==$st)|.at) = $at' "$S10/program.json" > "$S10/pj" && mv "$S10/pj" "$S10/program.json"; forge_seal "$S10/program.json"; }
gat() { # gat <id> [<time>]: rewrite the milestone's .gated rows to carry <time>, or no time (a row written before 0.7.4)
  local g="$S10/milestones/$1/dispatch/.gated"; awk -v t="${2:-}" '{print $1, $2, $3 (t == "" ? "" : " " t)}' "$g" > "$g.tmp" && mv "$g.tmp" "$g"; }
rec10() { printf '{"type":"assistant","timestamp":"%s","message":{"id":"%s","model":"m","content":[],"usage":{"input_tokens":%s}}}\n' "$@"; }
# main thread: 09:00 1,000 · 09:45 2,000 · 10:15 4,000 tokens; one agent: 10:20 8,000
{ rec10 2026-01-01T09:00:00Z a 1000; rec10 2026-01-01T09:45:00Z b 2000; rec10 2026-01-01T10:15:00Z c 4000; } > "$T10/s10.jsonl"
rec10 2026-01-01T10:20:00Z x 8000 > "$T10/s10/subagents/agent-x.jsonl"
P10 init --goal g --slug cost >/dev/null 2>&1
for m in m1 m2 m3 m4 m5; do P10 milestone add --id "$m" --title t --branch "ov/$m" --kind audit --size S >/dev/null; done
cost_after_actual() { awk '/^sized /{getline; print; exit}' "$WS/out"; }

P10 milestone set --id m1 --status briefed >/dev/null; P10 milestone set --id m1 --status building >/dev/null
at m1 queued 2026-01-01T08:00:00Z; at m1 briefed 2026-01-01T10:00:00Z; at m1 building 2026-01-01T10:30:00Z
ready m1
grep -qE '^[0-9]+ worker 1\.md [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' "$S10/milestones/m1/dispatch/.gated" && ok || bad "dispatch check stores the gating time in .gated: $(cat "$S10/milestones/m1/dispatch/.gated")"
expect 0 "accept m1 with a session transcript" -- A10 m1
cost_after_actual | grep -qE '^Process cost since 2026-01-01 10:00: 1 agent · 12k tokens \(main 4k, subagents 8k; 0% cache reads\) · [0-9]+ min$' \
  && ok || bad "briefed 10:00 is the start, not queued 08:00 nor building 10:30 nor the gating time (now), on the line after actual: $(cat "$WS/out")"

# a dispatch gated before the brief: the stored gating time is the start, for the cost line AND the actual: minutes
P10 milestone set --id m2 --status briefed >/dev/null; P10 milestone set --id m2 --status building >/dev/null
at m2 briefed 2026-01-01T10:00:00Z; at m2 building 2026-01-01T10:30:00Z
ready m2; gat m2 2026-01-01T09:30:00Z
expect 0 "accept m2" -- A10 m2
grep -qE '^Process cost since 2026-01-01 09:30: 1 agent · 14k tokens \(main 6k, subagents 8k;' "$WS/out" && ok || bad "a dispatch gated before the brief is the start: $(cat "$WS/out")"
am=$(sed -n 's/^sized .* · \([0-9][0-9]*\) min$/\1/p' "$WS/out"); cm=$(sed -n 's/^Process cost since .* · \([0-9][0-9]*\) min$/\1/p' "$WS/out")
[ -n "$am" ] && [ -n "$cm" ] && [ $((cm - am)) -ge 0 ] && [ $((cm - am)) -le 1 ] && ok || bad "actual: minutes ($am) and the cost line's ($cm) count from one start"

# a building row and no briefed one: building is the start; a file mtime is never read for it
P10 milestone set --id m3 --status building >/dev/null; at m3 building 2026-01-01T09:40:00Z
ready m3
TZ=UTC touch -t 202601010900.00 "$S10/milestones/m3/dispatch/1.md"
expect 0 "accept m3" -- A10 m3
grep -qE '^Process cost since 2026-01-01 09:40: 1 agent · 14k tokens' "$WS/out" && ok || bad "a building-only row is the start; the dispatch file's 09:00 mtime is not: $(cat "$WS/out")"

# no briefed or building row (queued straight to accepting): the earliest gating time is the start
P10 milestone set --id m4 --status accepting >/dev/null; at m4 queued 2026-01-01T08:00:00Z
ready m4; gat m4 2026-01-01T09:30:00Z
expect 0 "accept m4" -- A10 m4
grep -qE '^Process cost since 2026-01-01 09:30: 1 agent · 14k tokens' "$WS/out" && ok || bad "the gating time is the start when no briefed or building row exists: $(cat "$WS/out")"
grep -q '^Process cost' "$WS/err" && bad "the process-cost line went to stderr" || ok

# a .gated row written before 0.7.4 (no time) still gates; with no other time the cost is unknown and accept exits 0
P10 milestone set --id m5 --status accepting >/dev/null
ready m5; gat m5
expect 0 "accept m5 reads an old .gated row" -- A10 m5
[ "$(cost_after_actual)" = "Process cost: unknown — m5 has no briefed, building or gated-dispatch time recorded" ] && ok || bad "no start recorded is unknown, exit 0: $(cat "$WS/out")"
grep -qE '^sized S · actual: 1 gated dispatches \(1 worker/follow-up\) · .* · - min$' "$WS/out" && ok || bad "no start: actual: minutes read '-': $(grep sized "$WS/out")"
rm -rf "$W10"

# ---- resume: five plain lines from the state files, each case beside a control ------------------------
W11=$(mktemp -d); S11="$W11/.cc-artifacts/overseer"
P11() { env OVERSEER_ROOT="$W11" "$PS" "$@"; }
R11() { env OVERSEER_ROOT="$W11" "$PS" resume > "$WS/out" 2> "$WS/err"; echo $? > "$WS/code"; }
L() { sed -n "$1p" "$WS/out"; }
five() { # five <case>: exit 0, exactly five lines, none over 100 characters (code points, not bytes), stderr empty
  [ "$(cat "$WS/code")" = 0 ] && [ "$(wc -l < "$WS/out" | tr -d ' ')" = 5 ] && [ "$(jq -R length "$WS/out" | sort -n | tail -1)" -le 100 ] && [ ! -s "$WS/err" ] \
    && ok || bad "$1: want exit 0 and five lines of at most 100 characters: $(cat "$WS/code" "$WS/out" "$WS/err")"; }
setst() { jq --arg id "$1" --arg st "$2" '(.milestones[]|select(.id==$id)|.status) = $st' "$S11/program.json" > "$S11/pj" && mv "$S11/pj" "$S11/program.json"; forge_seal "$S11/program.json"; }

R11
[ "$(cat "$WS/code")" = 0 ] && [ "$(wc -l < "$WS/out" | tr -d ' ')" = 1 ] && grep -q "No overseer program here" "$WS/out" && grep -q "/ccm-work:start" "$WS/out" && [ ! -s "$WS/err" ] \
  && ok || bad "no program: one line naming /ccm-work:start, exit 0: $(cat "$WS/code" "$WS/out" "$WS/err")"
P11 init --goal "Build a CRM" --slug crm --base main >/dev/null 2>&1
R11; five "an empty roadmap"
grep -q "No overseer program" "$WS/out" && bad "control: an initialised program still says there is none" || ok
[ "$(L 1)" = "Program: Build a CRM — 0/0 milestones done" ] && ok || bad "line 1 on an empty roadmap: $(L 1)"
[ "$(L 2)" = "Now: no milestones yet, the roadmap has not been written" ] && [ "$(L 3)" = "Next: write the roadmap — /ccm-work:start" ] && ok || bad "an empty roadmap points at /ccm-work:start: $(L 2) / $(L 3)"

P11 milestone add --id m1 --title Skeleton --branch ov/m1 >/dev/null; P11 milestone add --id m2 --title Upload --branch ov/m2 --depends m1 >/dev/null
P11 milestone add --id m3 --title Polish --branch ov/m3 --depends m2 >/dev/null
R11; five "queued"
[ "$(L 2)" = "Now: m1 Skeleton — not started, branch ov/m1" ] && [ "$(L 3)" = "Next: start m1 — write its brief" ] && ok || bad "queued: $(L 2) / $(L 3)"
grep -qE "check the workers|run accept" "$WS/out" && bad "control: a queued milestone drew another status's next step" || ok
P11 milestone set --id m1 --status briefed >/dev/null; R11; five "briefed"
[ "$(L 2)" = "Now: m1 Skeleton — brief written, work not started, branch ov/m1" ] && [ "$(L 3)" = "Next: check the workers or dispatch the brief for m1" ] && ok || bad "briefed: $(L 2) / $(L 3)"
P11 milestone set --id m1 --status building >/dev/null; R11; five "building"
[ "$(L 2)" = "Now: m1 Skeleton — being built, branch ov/m1" ] && [ "$(L 3)" = "Next: check the workers or dispatch the brief for m1" ] && ok || bad "building: $(L 2) / $(L 3)"
grep -q "start m1" "$WS/out" && bad "control: a building milestone is told to start" || ok
# resume-prints: a brief written for the old plugins draws one line per old command on stderr; the five lines and the brief stay as they were
mkdir -p "$S11/milestones/m1"; printf 'Then run /taskmaster:task on it.\n' > "$S11/milestones/m1/brief.md"; cp "$S11/milestones/m1/brief.md" "$WS/brief"; cp "$WS/out" "$WS/plain"; R11
[ "$(cat "$WS/err")" = "program.sh: this program was written for the old plugins: /taskmaster:task is now /ccm-work:task" ] && cmp -s "$WS/plain" "$WS/out" && cmp -s "$WS/brief" "$S11/milestones/m1/brief.md" \
  && ok || bad "resume names the new command: $(cat "$WS/err")"
rm -rf "$S11/milestones/m1"; R11; five "control: with no old command, resume says nothing more"
P11 milestone set --id m1 --status accepting >/dev/null; R11; five "accepting"
[ "$(L 2)" = "Now: m1 Skeleton — being checked for acceptance, branch ov/m1" ] && [ "$(L 3)" = "Next: run accept for m1 — program.sh accept --id m1" ] && ok || bad "accepting: $(L 2) / $(L 3)"
grep -q "check the workers" "$WS/out" && bad "control: an accepting milestone is told to check the workers" || ok
# a milestone in progress is "now" even when an earlier one could start; with none in progress, the runnable one is
P11 milestone add --id m4 --title Export --branch ov/m4 >/dev/null; setst m1 queued; setst m4 building; R11
[ "$(L 2)" = "Now: m4 Export — being built, branch ov/m4" ] && ok || bad "the milestone in progress is now, not the runnable queued one: $(L 2)"
setst m4 queued; R11
[ "$(L 2)" = "Now: m1 Skeleton — not started, branch ov/m1" ] && ok || bad "control: with nothing in progress, the next runnable milestone is now: $(L 2)"

# decisions and suggestions: the newest row, counts and paths; missing files are named
P11 decision add --text "older pick" --rationale r >/dev/null; P11 decision add --text "newest pick" --rationale r >/dev/null
P11 suggestion add --text "a" >/dev/null; P11 suggestion add --text "b" >/dev/null; R11; five "decisions and suggestions"
[ "$(L 4)" = "Last decision: newest pick" ] && ok || bad "line 4 is the newest decision row: $(L 4)"
grep -q "older pick" "$WS/out" && bad "control: an older decision row was printed" || ok
[ "$(L 5)" = "Open: 2 suggestions, 0 parked milestones — .cc-artifacts/overseer/suggestions.md, program.json" ] && ok || bad "line 5 counts and places: $(L 5)"
mv "$S11/decisions.md" "$S11/decisions.bak"; mv "$S11/suggestions.md" "$S11/suggestions.bak"; R11; five "no decisions.md, no suggestions.md"
[ "$(L 4)" = "Last decision: none, .cc-artifacts/overseer/decisions.md is missing" ] && ok || bad "a missing decisions.md is named: $(L 4)"
[ "$(L 5)" = "Open: no suggestions file yet, 0 parked milestones — .cc-artifacts/overseer/program.json" ] && ok || bad "a missing suggestions.md is named: $(L 5)"
mv "$S11/decisions.bak" "$S11/decisions.md"; mv "$S11/suggestions.bak" "$S11/suggestions.md"

# parked, a milestone that cannot start, and all closed
setst m4 done; P11 milestone set --id m1 --status parked --reason "branch missing" >/dev/null; R11; five "parked"
[ "$(L 1)" = "Program: Build a CRM — 1/4 milestones done (1 parked)" ] && ok || bad "line 1 counts parked: $(L 1)"
[ "$(L 2)" = "Now: nothing can start, m2 waits on m1 (parked)" ] && [ "$(L 3)" = "Next: retry what m2 waits on, or park m2" ] && ok || bad "a milestone waiting on a parked one: $(L 2) / $(L 3)"
grep -q "1 parked milestone —" "$WS/out" && ok || bad "line 5 counts one parked milestone: $(L 5)"
setst m1 done; setst m2 done; setst m3 parked; R11; five "all closed"
[ "$(L 2)" = "Now: nothing open, every milestone is done or parked" ] && [ "$(L 3)" = "Next: close the program — program.sh close" ] && ok || bad "all done or parked: $(L 2) / $(L 3)"
setst m3 done; R11
[ "$(L 1)" = "Program: Build a CRM — 4/4 milestones done" ] && grep -q "0 parked milestones" "$WS/out" && ok || bad "control: with none parked, no parked count on line 1: $(L 1)"

# long text is shortened to 100 characters at a word; multibyte text that fits is printed whole
long=$(printf 'word%.0s ' $(seq 1 60)); P11 decision add --text "$long" --rationale r >/dev/null
jq --arg g "$long" --arg t "$long" --arg b "ov/m5-$(printf 'x%.0s' $(seq 1 50))" '.goal = $g | .milestones += [{id:"m5",title:$t,branch:$b,status:"building",depends:[]}]' "$S11/program.json" > "$S11/pj" && mv "$S11/pj" "$S11/program.json"
R11; five "long goal, title, branch and decision"
L 1 | grep -qE '^Program: word( word)*… — 4/5 milestones done$' && L 2 | grep -qE '^Now: m5 word( word)*… — being built, branch ov/m5-x{50}$' && L 4 | grep -qE '^Last decision: word( word)*…$' \
  && ok || bad "long text is cut at a word with …, the branch kept whole: $(cat "$WS/out")"
uni=$(printf 'déjà vu %.0s' 1 2 3 4 5 6 7 8); uni="${uni% }"   # 63 characters, 79 bytes; line 1 leaves the goal 69
jq --arg g "$uni" '.goal = $g' "$S11/program.json" > "$S11/pj" && mv "$S11/pj" "$S11/program.json"; R11
[ "$(L 1)" = "Program: $uni — 4/5 milestones done" ] && ok || bad "control: a multibyte goal under the limit is not cut (characters, not bytes): $(L 1)"

# a corrupt program.json: the lines name it, lines 4-5 still read their own files, never a jq error
cp "$S11/program.json" "$WS/good11.json"
for junk in '{"milestones": [' '{"goal":"g","milestones":[1]}'; do
  printf '%s' "$junk" > "$S11/program.json"; R11; five "corrupt program.json ($junk)"
  [ "$(L 1)" = "Program: unreadable, .cc-artifacts/overseer/program.json is not valid JSON with a milestones list" ] && L 4 | grep -q "^Last decision: word" \
    && grep -q "^Open: 2 suggestions, parked milestones unknown" "$WS/out" && ok || bad "corrupt state is named line by line ($junk): $(cat "$WS/out")"
  grep -qi "jq: error" "$WS/out" "$WS/err" && bad "a jq error reached the reader ($junk)" || ok
done
cp "$WS/good11.json" "$S11/program.json"; R11
grep -q "unreadable" "$WS/out" && bad "control: a valid program.json reads as unreadable" || ok
expect 3 "resume takes no arguments" -- env OVERSEER_ROOT="$W11" "$PS" resume m1
rm -rf "$W11"

# ---- the stack group reads this project's installs, not the machine-wide cache (0.8.0) -----------
# a Unity project with no project skills, on a machine whose cache holds ccm-code for another
# project: accept demanded a stack pin nothing here could satisfy (retro 2026-11-05, c5294305).
W12=$(mktemp -d); H12=$(mktemp -d); git -C "$W12" init -q -b main 2>/dev/null || git -C "$W12" init -q
for s in ccm-work/1.0.0/skills/testing-best-practices ccm-code/1.0.0/skills/laravel-best-practices; do
  mkdir -p "$H12/.claude/plugins/cache/mkt/$s"; printf 'x' > "$H12/.claude/plugins/cache/mkt/$s/SKILL.md"; done
TS12="$H12/.claude/plugins/cache/mkt/ccm-work/1.0.0/skills/testing-best-practices/SKILL.md"
P12() { env OVERSEER_ROOT="$W12" HOME="$H12" "$PS" "$@"; }
P12 init --goal "unity game" --slug u >/dev/null 2>&1
P12 milestone add --id m1 --title t --branch ov/m1 --kind library --size S --rigour lean >/dev/null 2>&1
P12 milestone set --id m1 --status building >/dev/null 2>&1
mkdir -p "$W12/.cc-artifacts/overseer/milestones/m1/dispatch"; wprompt "$W12/.cc-artifacts/overseer/milestones/m1/dispatch/1.md" "$TS12"
P12 dispatch check "$W12/.cc-artifacts/overseer/milestones/m1/dispatch/1.md" --kind worker --milestone m1 >/dev/null 2>&1
sleep 1; mkfile "$W12/suite.txt"; mkfile "$W12/run.txt"
P12 evidence add --id m1 --kind tests --note n --file "$W12/suite.txt" >/dev/null 2>&1
P12 evidence add --id m1 --kind run-log --note n --file "$W12/run.txt" >/dev/null 2>&1
printf '{"require":{"laravel/framework":"^12.0"}}' > "$W12/composer.json"
expect 2 "control: a laravel tree with no scan owes the stack group (ccm-code is in the cache)" -- P12 accept --id m1
grep -q "stack" "$WS/err" && ok || bad "control refusal names the stack group: $(head -1 "$WS/err")"
printf 'phase\tinstalled\tmissing\tfallback\nverify\tccm-work\t-\t-\n' > "$W12/.cc-artifacts/overseer/capabilities.tsv"
expect 0 "accept passes when the scan shows ccm-code is not installed for this project" -- P12 accept --id m1
printf 'phase\tinstalled\tmissing\tfallback\nbuild\tccm-code\t-\t-\nverify\tccm-work\t-\t-\n' > "$W12/.cc-artifacts/overseer/capabilities.tsv"
rm -f "$W12/composer.json"
P12 milestone add --id m3 --title t3 --branch ov/m3 --kind library --size S --rigour lean >/dev/null 2>&1
P12 milestone set --id m3 --status building >/dev/null 2>&1
mkdir -p "$W12/.cc-artifacts/overseer/milestones/m3/dispatch"; wprompt "$W12/.cc-artifacts/overseer/milestones/m3/dispatch/1.md" "$TS12"
P12 dispatch check "$W12/.cc-artifacts/overseer/milestones/m3/dispatch/1.md" --kind worker --milestone m3 >/dev/null 2>&1
sleep 1; P12 evidence add --id m3 --kind tests --note n --file "$W12/suite.txt" >/dev/null 2>&1
P12 evidence add --id m3 --kind run-log --note n --file "$W12/run.txt" >/dev/null 2>&1
expect 0 "ccm-code installed for this project (user scope) is still not owed by a tree with no laravel/framework" -- P12 accept --id m3
printf '{"require":{"laravel/framework":"^12.0"}}' > "$W12/composer.json"
P12 milestone add --id m2 --title t2 --branch ov/m2 --kind library --size S --rigour lean >/dev/null 2>&1
P12 milestone set --id m2 --status building >/dev/null 2>&1
mkdir -p "$W12/.cc-artifacts/overseer/milestones/m2/dispatch"; wprompt "$W12/.cc-artifacts/overseer/milestones/m2/dispatch/1.md" "$TS12"
P12 dispatch check "$W12/.cc-artifacts/overseer/milestones/m2/dispatch/1.md" --kind worker --milestone m2 >/dev/null 2>&1
sleep 1; P12 evidence add --id m2 --kind tests --note n --file "$W12/suite.txt" >/dev/null 2>&1
P12 evidence add --id m2 --kind run-log --note n --file "$W12/run.txt" >/dev/null 2>&1
expect 2 "a laravel tree whose scan lists ccm-code keeps the stack group owed" -- P12 accept --id m2
rm -rf "$W12" "$H12"

# ---- token budget: dispatch check refuses once this session's spend reaches it --------------
W13=$(mktemp -d); H13=$(mktemp -d); git -C "$W13" init -q -b main 2>/dev/null || git -C "$W13" init -q
P13() { env OVERSEER_ROOT="$W13" HOME="$H13" "$PS" "$@"; }
expect 2 "init refuses a zero token budget" -- P13 init --goal g --slug b --budget-tokens 0
expect 0 "init with a token budget" -- P13 init --goal g --slug b --budget-tokens 1000
[ "$(jq -r .budget_tokens "$W13/.cc-artifacts/overseer/program.json")" = 1000 ] && ok || bad "init records budget_tokens"
P13 status | grep -qF "token budget: 1000 (this session and those that relayed to it)" && ok || bad "status prints the budget"
P13 milestone add --id m1 --title t --branch ov/m1 --kind library --size S --rigour lean >/dev/null 2>&1
P13 milestone set --id m1 --status building >/dev/null 2>&1
mkdir -p "$W13/.cc-artifacts/overseer/milestones/m1/dispatch" "$H13/.claude/projects/p"
mkdir -p "$W13/sk"; printf 'x\n' > "$W13/sk/SKILL.md"
D13="$W13/.cc-artifacts/overseer/milestones/m1/dispatch/1.md"; wprompt "$D13" "$W13/sk/SKILL.md"
sleep 1
rec13() { printf '{"timestamp":"%s","message":{"id":"%s","model":"m","usage":{"input_tokens":%s,"output_tokens":0}}}\n' "$(date -u +%Y-%m-%dT%H:%M:%S.000Z)" "$1" "$2" >> "$H13/.claude/projects/p/sess-b.jsonl"; }
rec13 a 400
expect 0 "under budget: dispatch passes" -- env CLAUDE_CODE_SESSION_ID=sess-b OVERSEER_ROOT="$W13" HOME="$H13" "$PS" dispatch check "$D13" --kind worker --milestone m1
rec13 b 2000
expect 2 "budget spent: dispatch refused" -- env CLAUDE_CODE_SESSION_ID=sess-b OVERSEER_ROOT="$W13" HOME="$H13" "$PS" dispatch check "$D13" --kind worker --milestone m1
grep -q "token budget 1000 spent" "$WS/err" && ok || bad "refusal names the budget"
expect 0 "no session id: spend unreadable, dispatch passes with a WARN" -- env -u CLAUDE_CODE_SESSION_ID OVERSEER_ROOT="$W13" HOME="$H13" "$PS" dispatch check "$D13" --kind worker --milestone m1
grep -q "spend is unreadable" "$WS/err" && ok || bad "unreadable spend WARNs"
expect 2 "budget refuses a non-number" -- P13 budget --tokens lots
expect 0 "budget off" -- P13 budget --tokens off
expect 0 "budget off: dispatch passes again" -- env CLAUDE_CODE_SESSION_ID=sess-b OVERSEER_ROOT="$W13" HOME="$H13" "$PS" dispatch check "$D13" --kind worker --milestone m1
rm -rf "$W13" "$H13"

# ---- convergence: a gated brief carries the pins on the taskmaster route; a milestone buys three fix dispatches ----
W14=$(mktemp -d); H14=$(mktemp -d); git -C "$W14" init -q -b main 2>/dev/null || git -C "$W14" init -q
P14() { env OVERSEER_ROOT="$W14" HOME="$H14" "$PS" "$@"; }
S14="$W14/.cc-artifacts/overseer"
expect 0 "hands-off init without a budget still starts" -- P14 init --goal g --slug c --hands-off --reason "headless"
grep -q "hands-off with no token budget" "$WS/err" && ok || bad "hands-off with no budget WARNs"
P14 decision add --assumed --text a --alternative b --rationale r >/dev/null 2>&1
P14 milestone add --id m1 --title t --branch ov/m1 --kind library --size M --rigour lean >/dev/null 2>&1
P14 milestone add --id m2 --title t --branch ov/m2 --kind library --size S --rigour lean >/dev/null 2>&1
P14 milestone set --id m1 --status building >/dev/null 2>&1
mkdir -p "$W14/.claude/skills/proj" "$W14/sk" "$S14/milestones/m1" "$S14/milestones/m2/dispatch"
printf 'x\n' > "$W14/.claude/skills/proj/SKILL.md"; printf 'x\n' > "$W14/sk/SKILL.md"
printf 'suite ok\n' > "$W14/t.txt"; printf 'run ok\n' > "$W14/r.txt"
P14 evidence add --id m1 --kind tests --note n --file "$W14/t.txt" >/dev/null 2>&1
P14 evidence add --id m1 --kind run-log --note n --file "$W14/r.txt" >/dev/null 2>&1
expect 2 "accept without any gated file" -- P14 accept --id m1
grep -q "gate the brief instead" "$WS/err" && ok || bad "the no-dispatch refusal names the brief gate"
B14="$S14/milestones/m1/brief.md"
brief14() { printf '# m1\n## Acceptance\n- [ ] x\n## Scope\nTouch: a\n## Skills to read\n- %s\n## Verify\nmake test\n%s\n' "$1" "$2" > "$B14"; }
brief14 "$W14/sk/SKILL.md" ""
expect 2 "a brief without Verify: range is refused" -- P14 dispatch check "$B14" --kind brief
grep -q "Verify: range" "$WS/err" && ok || bad "brief refusal names the missing line"
expect 2 "--kind brief refuses a file that is not a milestone brief" -- P14 dispatch check "$W14/t.txt" --kind brief
brief14 "$W14/sk/SKILL.md" "Verify: range"
expect 0 "a complete brief gates" -- P14 dispatch check "$B14" --kind brief
grep -q "pins stack" "$WS/err" && ok || bad "a brief missing a kind group WARNs: $(cat "$WS/err")"
grep -qE '^[0-9]+ brief \.\./brief\.md [0-9T:Z-]+$' "$S14/milestones/m1/dispatch/.gated" && ok || bad "the brief is recorded in .gated"
grep -q "no literal 'Milestone: m1' line" "$WS/err" && ok || bad "a brief with no Milestone: line WARNs (0.15.0): $(cat "$WS/err")"
expect 2 "accept still refuses a group the brief does not pin" -- P14 accept --id m1
grep -q "never send a reviewer only to carry a pin" "$WS/err" && ok || bad "unpinned refusal points at the brief"
brief14 "$W14/.claude/skills/proj/SKILL.md" $'Verify: range\nMilestone: m1'
expect 2 "an edited brief is no longer gated" -- P14 accept --id m1
expect 0 "the brief gates again" -- P14 dispatch check "$B14" --kind brief
grep -q "Milestone: m1" "$WS/err" && bad "a brief carrying Milestone: m1 still WARNs: $(cat "$WS/err")" || ok
expect 0 "accept on the taskmaster route: a gated brief, no dispatch of the ccm-work's own" -- P14 accept --id m1
grep -q "no gated reviewer" "$WS/err" && bad "a gated brief still drew the no-reviewer WARN" || ok
fu14() { printf 'Fix cycle — same preamble and rules as your card %s/dispatch/1.md; same TOUCH ONLY set; same VERIFY; same RETURN shape.\n1. %s\n' "$S14/milestones/m2" "$1" > "$S14/milestones/m2/dispatch/$1"; }
for n in 1-followup.md 2-followup.md; do fu14 "$n"; expect 0 "fix dispatch $n within the cap" -- P14 dispatch check "$S14/milestones/m2/dispatch/$n" --kind followup; done
wprompt "$S14/milestones/m2/dispatch/3-fix.md" "$W14/sk/SKILL.md"
expect 0 "a worker named *fix* is the third fix dispatch" -- P14 dispatch check "$S14/milestones/m2/dispatch/3-fix.md" --kind worker
fu14 4-followup.md
expect 2 "the fourth fix dispatch is refused" -- P14 dispatch check "$S14/milestones/m2/dispatch/4-followup.md" --kind followup
grep -q "spent its 3 fix dispatches" "$WS/err" && grep -q "parked" "$WS/err" && ok || bad "cap refusal says to park: $(cat "$WS/err")"
grep -q "4-followup" "$S14/milestones/m2/dispatch/.gated" && bad "a refused fix dispatch was recorded" || ok
wprompt "$S14/milestones/m2/dispatch/5-fix-b.md" "$W14/sk/SKILL.md"
expect 2 "a fourth fix sent as a worker is refused too" -- P14 dispatch check "$S14/milestones/m2/dispatch/5-fix-b.md" --kind worker
expect 0 "re-checking a counted fix dispatch is not a new cycle" -- P14 dispatch check "$S14/milestones/m2/dispatch/2-followup.md" --kind followup
wprompt "$S14/milestones/m2/dispatch/6-card.md" "$W14/sk/SKILL.md"
expect 0 "a worker that is not a fix is outside the cap" -- P14 dispatch check "$S14/milestones/m2/dispatch/6-card.md" --kind worker
expect 0 "--over-cap passes the fourth" -- P14 dispatch check "$S14/milestones/m2/dispatch/4-followup.md" --kind followup --over-cap "user asked"
grep -q "over the cap of 3 on m2: 4-followup.md | - | user asked" "$S14/decisions.md" && ok || bad "--over-cap writes a decision row"
rm -rf "$W14" "$H14"

# ---- a program opened before 2026-11-14 under .claude/overseer/: read there, copied once, the original untouched ----
W15=$(mktemp -d); git -C "$W15" init -q -b main 2>/dev/null || git -C "$W15" init -q
P15() { env OVERSEER_ROOT="$W15" "$PS" "$@"; }
OLD15="$W15/.claude/overseer"; NEW15="$W15/.cc-artifacts/overseer"
P15 init --goal "Old CRM" --slug old >/dev/null 2>&1; P15 milestone add --id m1 --title Skeleton --branch ov/m1 >/dev/null
mkdir -p "$NEW15/milestones/m1/evidence"; printf 'x' > "$NEW15/milestones/m1/evidence/shot.png"
P15 evidence add --id m1 --kind review --note "in dir" --file "$NEW15/milestones/m1/evidence/shot.png" >/dev/null
mkdir -p "$W15/.claude"; mv "$NEW15" "$OLD15"; rmdir "$W15/.cc-artifacts"; printf '1\ts0\t/x\n' > "$OLD15/.reads"
jq '(.milestones[].evidence[].file) |= sub("/\\.cc-artifacts/overseer/"; "/.claude/overseer/")' "$OLD15/program.json" > "$W15/pj" && mv "$W15/pj" "$OLD15/program.json"
forge_seal "$OLD15/program.json"
snap15() { (cd "$OLD15" && find . -type f -exec cksum {} + | sort); }
before15=$(snap15)
hook_out=$(printf '{"cwd":"%s"}' "$W15" | "$HOOK")
printf '%s' "$hook_out" | grep -q 'program "Old CRM" open' && ok || bad "announce reads a program still only in .claude/overseer/: $hook_out"
mkfile "$W15/r.txt"; payload s15 "$W15" "$W15/r.txt" | bash "$TR"
[ ! -e "$W15/.cc-artifacts" ] && [ "$(snap15)" = "$before15" ] && ok || bad "track-read writes nowhere while the program is only in .claude/overseer/"
expect 0 "status reads a program opened under .claude/overseer/" -- P15 status
grep -q "program: Old CRM" "$WS/out" && grep -qE "^m1	queued	" "$WS/out" && ok || bad "the old program's board: $(head -4 "$WS/out")"
[ -s "$NEW15/program.json" ] && [ -f "$NEW15/decisions.md" ] && [ -f "$NEW15/.gitignore" ] && [ -f "$NEW15/.reads" ] && [ -f "$NEW15/milestones/m1/evidence/shot.png" ] \
  && ok || bad "the first call copies the whole old dir: $(cd "$NEW15" 2>/dev/null && find . | sort | tr '\n' ' ')"
expect 0 "a write after the copy" -- P15 milestone set --id m1 --status building
[ "$(jq -r '.milestones[0].status' "$NEW15/program.json")" = building ] && [ "$(jq -r '.milestones[0].status' "$OLD15/program.json")" = queued ] && ok || bad "the write lands in .cc-artifacts/overseer/, not .claude/overseer/"
P15 decision add --text "kept the old table" --rationale r >/dev/null
grep -q "kept the old table" "$NEW15/decisions.md" && ! grep -q "kept the old table" "$OLD15/decisions.md" && ok || bad "decisions append to the copy only"
payload s15 "$W15" "$W15/r.txt" | bash "$TR"; grep -q "	s15	" "$NEW15/.reads" && ok || bad "track-read ledgers into the copy once it exists"
[ "$(snap15)" = "$before15" ] && ok || bad ".claude/overseer/ is byte-for-byte untouched after reads, writes and a ledgered Read"
jq '.goal = "stale"' "$OLD15/program.json" > "$W15/pj" && mv "$W15/pj" "$OLD15/program.json"
P15 status > "$WS/out" 2>&1; grep -q "program: Old CRM" "$WS/out" && ok || bad "copied once, never refreshed from .claude/overseer/: $(head -1 "$WS/out")"
printf '{"cwd":"%s"}' "$W15" | "$HOOK" | grep -q 'program "Old CRM" open' && ok || bad "once the copy exists announce reads only it"
[ "$(P15 resume | tail -1)" = "Open: no suggestions file yet, 0 parked milestones — .cc-artifacts/overseer/program.json" ] && ok || bad "resume names the new dir: $(P15 resume | tail -1)"
P15 milestone set --id m1 --status parked --reason "test" >/dev/null
expect 0 "close a copied program" -- P15 close
arch15=$(ls "$NEW15"/archive/old-*/program.json)
jq -r '.milestones[].evidence[].file' "$arch15" | grep -q "/archive/old-[^/]*/milestones/m1/evidence/shot.png$" && ok || bad "a row recorded before the copy is rewritten into the archive: $(jq -c '[.milestones[].evidence[].file]' "$arch15")"
jq -r '.milestones[].evidence[].file' "$arch15" | while read -r f; do [ -f "$f" ] || exit 1; done && ok || bad "every archived evidence file of a copied program exists"
[ -z "$(printf '{"cwd":"%s"}' "$W15" | "$HOOK")" ] && ok || bad "after close, the open program left in .claude/overseer/ is never announced"
W16=$(mktemp -d); env OVERSEER_ROOT="$W16" "$PS" resume >/dev/null 2>&1
[ ! -e "$W16/.cc-artifacts" ] && ok || bad "control: resume with no program anywhere creates nothing"
rm -rf "$W15" "$W16"

# ---- 0.14.0: program.json changes only through program.sh — every write seals its checksum ------------------
W17=$(mktemp -d); git -C "$W17" init -q -b main 2>/dev/null || git -C "$W17" init -q
P17() { env OVERSEER_ROOT="$W17" "$PS" "$@"; }; J17="$W17/.cc-artifacts/overseer/program.json"
P17 init --goal g --slug seal >/dev/null 2>&1; P17 milestone add --id m1 --title t --branch ov/m1 >/dev/null 2>&1
[ "$(cksum < "$J17")" = "$(cat "$J17.sum")" ] && ok || bad "init and every write leave the state's checksum in program.json.sum"
expect 0 "control: a write through program.sh passes the seal" -- P17 milestone set --id m1 --status building
jq '.milestones[0].status = "done"' "$J17" > "$W17/pj" && mv "$W17/pj" "$J17"
expect 2 "a status edited into program.json outside program.sh is refused by the next write" -- P17 milestone set --id m1 --status accepting
grep -q "changed outside program.sh" "$WS/err" && grep -q "program.sh reseal --reason" "$WS/err" && ok || bad "the refusal names the edit and the reseal: $(head -1 "$WS/err")"
expect 2 "accept refuses an edited state" -- P17 accept --id m1
grep -q "changed outside program.sh" "$WS/err" && ok || bad "accept's refusal is the seal, not another gate: $(head -1 "$WS/err")"
expect 2 "close refuses an edited state" -- P17 close
grep -q "changed outside program.sh" "$WS/err" && ok || bad "close's refusal is the seal, not another gate: $(head -1 "$WS/err")"
mkdir -p "$W17/sk"; printf 'x\n' > "$W17/sk/SKILL.md"; wprompt "$W17/d.md" "$W17/sk/SKILL.md"
expect 2 "dispatch check refuses while the state is edited" -- P17 dispatch check "$W17/d.md"
expect 0 "status still prints an edited state" -- P17 status
grep -q "WARN .* changed outside program.sh" "$WS/err" && ok || bad "status WARNs on an edited state: $(head -1 "$WS/err")"
expect 3 "reseal needs --reason" -- P17 reseal
expect 0 "reseal records why" -- P17 reseal --reason "repaired a typo by hand"
grep -q "program.json edited outside program.sh, resealed | - | repaired a typo by hand |" "$W17/.cc-artifacts/overseer/decisions.md" && ok || bad "reseal writes a decisions.md row"
expect 0 "after a reseal the next write passes" -- P17 suggestion add --text s
expect 0 "a sealed state reseals to nothing" -- P17 reseal --reason again
grep -q "nothing to reseal" "$WS/out" && ok || bad "reseal on a matching state says so: $(cat "$WS/out")"
rm -f "$J17.sum"; jq '.goal = "older program"' "$J17" > "$W17/pj" && mv "$W17/pj" "$J17"
expect 0 "a program from before 0.14.0 (no checksum yet) is sealed by its first write" -- P17 milestone add --id m2 --title t --branch ov/m2
[ -f "$J17.sum" ] && ok || bad "the first write of an unsealed program seals it"
P17 milestone set --id m1 --status parked --reason r >/dev/null 2>&1; P17 milestone set --id m2 --status parked --reason r >/dev/null 2>&1
expect 0 "close of a sealed program" -- P17 close
[ ! -e "$J17.sum" ] && ok || bad "close leaves no checksum behind for the next init"
rm -rf "$W17"

# ---- 0.14.0: evidence is tied to the milestone branch's tip, on the taskmaster route too ------------------
# Before 0.14.0 the only stale-evidence line was "newer than the last gated worker/follow-up", and on the taskmaster
# route the only gated file is the brief — so a walk recorded before the run's last commit still passed.
W18=$(mktemp -d); H18=$(mktemp -d); git -C "$W18" init -q -b main 2>/dev/null || git -C "$W18" init -q
git -C "$W18" -c user.email=t@t -c user.name=t commit -q --allow-empty -m base; git -C "$W18" branch ov/m1
P18() { env OVERSEER_ROOT="$W18" HOME="$H18" "$PS" "$@"; }; S18="$W18/.cc-artifacts/overseer"
P18 init --goal g --slug sha >/dev/null 2>&1
P18 milestone add --id m1 --title t --branch ov/m1 --kind library --size M --rigour lean >/dev/null 2>&1; P18 milestone set --id m1 --status building >/dev/null 2>&1
mkdir -p "$W18/.claude/skills/proj" "$S18/milestones/m1"; printf 'x\n' > "$W18/.claude/skills/proj/SKILL.md"
printf '# m1\n## Acceptance\n- [ ] x\n## Scope\nTouch: a\n## Skills to read\n- %s\n## Verify\nmake test\nVerify: range\n' "$W18/.claude/skills/proj/SKILL.md" > "$S18/milestones/m1/brief.md"
P18 dispatch check "$S18/milestones/m1/brief.md" --kind brief >/dev/null 2>&1
printf 'suite ok\n' > "$W18/t.txt"; printf 'run ok\n' > "$W18/r.txt"
P18 evidence add --id m1 --kind tests --note n --file "$W18/t.txt" >/dev/null 2>&1; P18 evidence add --id m1 --kind run-log --note n --file "$W18/r.txt" >/dev/null 2>&1
[ "$(jq -r '.milestones[0].evidence[0].sha' "$S18/program.json")" = "$(git -C "$W18" rev-parse ov/m1)" ] && ok || bad "evidence add stores the branch sha: $(jq -c '.milestones[0].evidence[0]' "$S18/program.json")"
git -C "$W18" checkout -q ov/m1 && git -C "$W18" -c user.email=t@t -c user.name=t commit -q --allow-empty -m "run's last fix" && git -C "$W18" checkout -q main
expect 2 "taskmaster route: a walk recorded before the branch's last commit is refused" -- P18 accept --id m1
grep -q "not recorded at ov/m1's current tip" "$WS/err" && grep -q " tests" "$WS/err" && grep -q " run-log" "$WS/err" && ok || bad "the refusal names the tip and the kinds: $(head -1 "$WS/err")"
sleep 1; P18 evidence add --id m1 --kind tests --note n --file "$W18/t.txt" >/dev/null 2>&1; P18 evidence add --id m1 --kind run-log --note n --file "$W18/r.txt" >/dev/null 2>&1
expect 0 "control: re-recorded at the tip, the same milestone is accepted" -- P18 accept --id m1
grep -q "does not resolve" "$WS/err" && bad "a resolving branch drew the unresolved-branch WARN" || ok
rm -rf "$W18" "$H18"

# ---- 0.14.0: the fix cap counts a fix worker whatever its file is called --------------------------------
W19=$(mktemp -d); H19=$(mktemp -d); git -C "$W19" init -q -b main 2>/dev/null || git -C "$W19" init -q
P19() { env OVERSEER_ROOT="$W19" HOME="$H19" "$PS" "$@"; }; D19="$W19/.cc-artifacts/overseer/milestones/m1/dispatch"
P19 init --goal g --slug cap >/dev/null 2>&1; P19 milestone add --id m1 --title t --branch ov/m1 --kind library --size S --rigour lean >/dev/null 2>&1
mkdir -p "$W19/sk"; printf 'x\n' > "$W19/sk/SKILL.md"
for n in 1-card.md 2-card.md; do wprompt "$D19/$n" "$W19/sk/SKILL.md"; printf 'card %s\n' "$n" >> "$D19/$n"; expect 0 "card worker $n before any review is not a fix" -- P19 dispatch check "$D19/$n" --kind worker; done
sleep 1; rprompt "$D19/3-review-a.md" "$W19/sk/SKILL.md"; expect 0 "a gated reviewer" -- P19 dispatch check "$D19/3-review-a.md" --kind reviewer; sleep 1
expect 0 "re-checking an unchanged card worker after the review is not a fix" -- P19 dispatch check "$D19/1-card.md" --kind worker
for n in 4-polish.md 5-tidy.md 6-again.md; do wprompt "$D19/$n" "$W19/sk/SKILL.md"; printf 'items %s\n' "$n" >> "$D19/$n"; expect 0 "worker $n after a gated reviewer counts as a fix, within the cap" -- P19 dispatch check "$D19/$n" --kind worker; done
wprompt "$D19/7-last.md" "$W19/sk/SKILL.md"
expect 2 "a fourth fix worker with no fix in its name is refused" -- P19 dispatch check "$D19/7-last.md" --kind worker
grep -q "spent its 3 fix dispatches" "$WS/err" && grep -q "4-polish.md" "$WS/err" && ok || bad "the cap names the renamed fixes it counted: $(head -1 "$WS/err")"
printf 'changed after the review\n' >> "$D19/2-card.md"
expect 2 "a card worker rewritten after the review is a fix too" -- P19 dispatch check "$D19/2-card.md" --kind worker
expect 0 "control: re-checking a counted fix dispatch is not a new cycle" -- P19 dispatch check "$D19/5-tidy.md" --kind worker
rm -rf "$W19" "$H19"

echo "program.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
