#!/usr/bin/env bash
# Fixtures for the card-lint observability path: the run record the four per-card linters
# write (scripts/card-lint-record.sh) and the hook that reads it back
# (hooks/card-lint-observe.sh).
#
# WHY THIS EXISTS. The claim being tested is a negative one — "a card set that
# reached the runner unlinted is no longer silent" — and a negative claim needs BOTH
# branches or it proves nothing: a hook that warns unconditionally passes the warn
# case, and a hook that is broken and prints nothing passes the silent case. So the
# two run against the same fixture, differing only in whether the linters were
# actually invoked.
#
# THE PAYLOAD CARRIES transcript_path, ON PURPOSE. A harness that sends only
# session_id grades the FALLBACK branch of every context-keyed hook — the marketplace
# records that as the sole reason three broken hooks shipped behind a green suite.
# Case 4 is the load-bearing one: two transcripts under ONE session id must each get
# the warning, because a subagent shares its parent's session and is exactly where a
# card gets implemented.
set -u
unset CLAUDE_PROJECT_DIR   # a live session exports it; the state root would resolve there
cd "$(dirname "$0")/../../../.." || exit 1
TM=plugins/taskmaster
H=$TM/hooks/card-lint-observe.sh
rc=0
pass() { echo "PASS: $1"; }
bad()  { echo "FAIL: $1"; rc=1; }

[ -x "$H" ] || { echo "FAIL: hook not executable at $H"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not found"; exit 0; }

FX=$(mktemp -d) || exit 1
trap 'rm -rf "$FX"' EXIT INT TERM HUP
# Isolate the one-shot markers: without a scratch TMPDIR these fixtures pass once
# and fail on every re-run.
mkdir -p "$FX/tmp"
export TMPDIR="$FX/tmp"

# --- fixture: a card set that reached handoff --------------------------------
# active-run.json is shaped exactly as task-runner/commands/run.md step 1 writes it
# for a taskmaster-index run: that file carrying an index_path IS the handoff.
REPO="$FX/repo"
SET="$REPO/.cc-artifacts/taskmaster/tasks/2026-08-31-demo"
RUN="$REPO/.cc-artifacts/task-runner/active-run.json"
mkdir -p "$SET" "$REPO/.cc-artifacts/task-runner" "$REPO/src"
git -C "$REPO" init -q   # a real project root, so case 11's subdirectory cwd resolves to it
git -C "$REPO" symbolic-ref HEAD refs/heads/master   # the branch the run below names, whatever init.defaultBranch says
printf '# Index\n\n| Card | Status |\n' > "$SET/00-INDEX.md"
cat > "$SET/01-alpha.md" <<'EOF'
# 01 — alpha

- **Verify:** `pytest -k rejects_bad_host asserts 422`
- **Skills to apply:** none
EOF
cat > "$SET/02-beta.md" <<'EOF'
# 02 — beta

- **Verify:** `jest -t "refund path" asserts throw`
- **Skills to apply:** none
EOF
jq -nc --arg i "$SET/00-INDEX.md" \
  '{slug:"2026-08-31-demo",base:"deadbeef",branch:"master",index_path:$i}' \
  > "$RUN"

fire() { # $1 transcript_path, $2 cwd, $3 session_id, $4 agent_id -> additionalContext (empty = silent)
  jq -nc --arg t "$1" --arg c "$2" --arg s "${3:-sess-shared}" --arg a "${4:-}" \
    '{hook_event_name:"PostToolUse",tool_name:"Edit",session_id:$s,transcript_path:$t,
      cwd:$c,tool_input:{file_path:"src/x.ts",old_string:"a",new_string:"b"},
      tool_response:{filePath:"src/x.ts",success:true}}
     + (if $a == "" then {} else {agent_id:$a,agent_type:"ccm-work:task-executor"} end)' \
  | bash "$H" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null
}

# --- 1. WARN BRANCH: cards reached the run with no record --------------------
out=$(fire "$FX/t/main.jsonl" "$REPO")
if [ -n "$out" ]; then pass "warn branch: unlinted card set is no longer silent"
else bad "warn branch: silent on a card set with zero lint records"; fi
for want in "01-alpha.md" "02-beta.md" "card-shape" "verify-teeth" "skills-stamp" "card-paths" "2 of 2"; do
  if printf '%s' "$out" | grep -qF "$want"; then pass "warning names '$want'"
  else bad "warning missing '$want' (got: $out)"; fi
done

# --- 2. one-shot per transcript ----------------------------------------------
if [ -z "$(fire "$FX/t/main.jsonl" "$REPO")" ]; then pass "one-shot: silent on the second edit of the same transcript"
else bad "one-shot: repeated within one transcript"; fi

# --- 3. the key is DERIVED from transcript_path, never raw in a path ---------
# cksum of "<transcript_path>|<index_path>" — the marker name must be digits only,
# and no path anywhere under TMPDIR may contain a component of the transcript path.
mk=$(ls -d "$TMPDIR"/cc-cardlint-warned-* 2>/dev/null | head -1)
if printf '%s' "$(basename "${mk:-}")" | grep -qE '^cc-cardlint-warned-[0-9]+$'; then
  pass "marker key is a cksum hash, not a pasted path"
else bad "marker key is not a hash: ${mk:-<none>}"; fi
if [ -z "$(find "$TMPDIR" -name '*main.jsonl*' -o -name '*t?main*' 2>/dev/null)" ]; then
  pass "raw transcript_path never appears in a created path"
else bad "raw transcript_path leaked into a path under TMPDIR"; fi

# --- 4. the one-shot is keyed per transcript: a second transcript under one session id
if [ -n "$(fire "$FX/t/second.jsonl" "$REPO" sess-shared)" ]; then
  pass "a second transcript warns under the same session id"
else bad "second transcript silenced by the first's marker — session-keyed"; fi

# --- 4b. MAIN THREAD ONLY: a subagent payload (agent_id set) stays silent, on a
# fresh transcript so the one-shot cannot be what silences it.
if [ -z "$(fire "$FX/t/subagents/a1.jsonl" "$REPO" sess-shared agent-a1)" ]; then
  pass "subagent payload (agent_id) is silent: linting is the orchestrator's job"
else bad "warned inside a subagent"; fi

# --- 5. the linters leave a record -------------------------------------------
# Run them the way skills/task-cards/SKILL.md says to, per card.
for card in "$SET/01-alpha.md" "$SET/02-beta.md"; do
  bash "$TM/scripts/card-shape-lint.sh" --card "$card" >/dev/null 2>&1
  bash "$TM/scripts/verify-teeth-lint.sh" --card "$card" >/dev/null 2>&1
  bash "$TM/scripts/skills-stamp-lint.sh" --card "$card" >/dev/null 2>&1
done
log="$SET/.lint-records/01-alpha.md.log"
if [ -r "$log" ] \
   && grep -q "$(printf '\tcard-shape\tpass\t')" "$log" \
   && grep -q "$(printf '\tverify-teeth\tpass\t')" "$log" \
   && grep -q "$(printf '\tskills-stamp\tpass\t')" "$log"; then
  pass "each linter leaves a run record beside the card"
else bad "no run record at $log"; fi

# A BLOCKING run records too — the record says the lint ran, not that the card is good.
weak="$FX/weak/03-weak.md"
mkdir -p "$FX/weak"
printf '# 03\n\n- **Verify:** `npm test`\n- **Skills to apply:** none\n' > "$weak"
bash "$TM/scripts/verify-teeth-lint.sh" --card "$weak" >/dev/null 2>&1
wrc=$?
if [ "$wrc" -eq 2 ] && grep -q "$(printf '\tverify-teeth\tblock\t')" "$FX/weak/.lint-records/03-weak.md.log" 2>/dev/null; then
  pass "a blocked lint still records (verdict: block, exit 2 preserved)"
else bad "blocking run left no record or changed the exit code (rc=$wrc)"; fi

# spec-ledger records against its spec (written, deliberately not graded by the hook).
spec="$FX/spec/design.md"
mkdir -p "$FX/spec"
printf '# Spec\n\n## Ambiguity ledger (final)\n\n| # | Item | Current understanding | Status | Source |\n|---|---|---|---|---|\n| 1 | scope | one repo | CLEAR | user |\n\n## Success criteria\n\n- it works\n' > "$spec"
bash "$TM/scripts/spec-ledger-lint.sh" --spec "$spec" >/dev/null 2>&1
if grep -q "$(printf '\tspec-ledger\tpass\t')" "$FX/spec/.lint-records/design.md.log" 2>/dev/null; then
  pass "spec-ledger-lint records against the spec"
else bad "spec-ledger-lint left no record"; fi

# --- 5b. three records are not four: card-paths-lint writes a record too, and before 0.61.0 the hook never read it.
out=$(fire "$FX/t/three-of-four.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '01-alpha.md (card-paths)' && printf '%s' "$out" | grep -qF '02-beta.md (card-paths)'; then
  pass "a set that skipped card-paths-lint warns, naming that lint alone"
else bad "skipped card-paths-lint went unseen (got: $out)"; fi
for card in "$SET/01-alpha.md" "$SET/02-beta.md"; do
  bash "$TM/scripts/card-paths-lint.sh" --card "$card" --root "$REPO" >/dev/null 2>&1
done
if grep -q "$(printf '\tcard-paths\t')" "$log"; then pass "card-paths-lint leaves a run record beside the card"
else bad "card-paths-lint left no record at $log"; fi

# --- 6. SILENT BRANCH: every card in the set now has a record ----------------
# Fresh transcript, so the one-shot from case 1 cannot be what produces the silence.
if [ -z "$(fire "$FX/t/after-lint.jsonl" "$REPO")" ]; then
  pass "silent branch: fully linted card set produces no warning"
else bad "silent branch: warned about a card set with complete records"; fi

# Half-linted is still a warning, and names only the card that is missing one.
cat > "$SET/03-gamma.md" <<'EOF'
# 03 — gamma

- **Verify:** `pytest -k gamma_rejects asserts 400`
- **Skills to apply:** none
EOF
bash "$TM/scripts/card-shape-lint.sh" --card "$SET/03-gamma.md" >/dev/null 2>&1
bash "$TM/scripts/verify-teeth-lint.sh" --card "$SET/03-gamma.md" >/dev/null 2>&1
bash "$TM/scripts/card-paths-lint.sh" --card "$SET/03-gamma.md" --root "$REPO" >/dev/null 2>&1
out=$(fire "$FX/t/partial.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '03-gamma.md (skills-stamp)' \
   && ! printf '%s' "$out" | grep -qF '01-alpha.md'; then
  pass "partial: names the card missing one linter, and only that card"
else bad "partial branch wrong (got: $out)"; fi

# --- 7. no registered run, no observation (the named fail-open) --------------
mkdir -p "$FX/bare"
if [ -z "$(fire "$FX/t/bare.jsonl" "$FX/bare")" ]; then pass "no active-run.json: silent"
else bad "fired without a registered run"; fi
jq -nc '{slug:"x",branch:"master"}' > "$RUN"
if [ -z "$(fire "$FX/t/noindex.jsonl" "$REPO")" ]; then pass "run without index_path: silent"
else bad "fired on a non-index run"; fi
jq -nc --arg i "$SET/00-INDEX.md" '{slug:"2026-08-31-demo",index_path:$i}' \
  > "$RUN"

# --- 8. off switches ----------------------------------------------------------
rm -f "$SET/.lint-records"/*.log
if [ -z "$(CC_CARDLINT=off fire "$FX/t/off1.jsonl" "$REPO")" ]; then pass "CC_CARDLINT=off silences"
else bad "CC_CARDLINT=off ignored"; fi
if [ -z "$(CC_REMIND=off fire "$FX/t/off2.jsonl" "$REPO")" ]; then pass "CC_REMIND=off silences"
else bad "CC_REMIND=off ignored"; fi

# --- 9. fail-open on malformed input -----------------------------------------
for badin in 'not json' '' '{}' '{"cwd":"/nope"}' '{"tool_name":"Edit"}'; do
  err=$(printf '%s' "$badin" | bash "$H" 2>&1 >/dev/null); st=$?
  if [ "$st" -eq 0 ] && [ -z "$err" ]; then pass "fail-open on [${badin:-<empty>}]"
  else bad "exit=$st stderr=[$err] on [${badin:-<empty>}]"; fi
done

# --- 10. a well-formed PostToolUse envelope, and never a blocking one --------
env_out=$(jq -nc --arg t "$FX/t/shape.jsonl" --arg c "$REPO" \
  '{hook_event_name:"PostToolUse",tool_name:"Edit",transcript_path:$t,cwd:$c}' | bash "$H" 2>/dev/null)
if printf '%s' "$env_out" | jq -e '.hookSpecificOutput.hookEventName=="PostToolUse"' >/dev/null 2>&1; then
  pass "PostToolUse envelope"
else bad "bad envelope: $env_out"; fi
if ! printf '%s' "$env_out" | jq -e '.hookSpecificOutput.permissionDecision // .decision' >/dev/null 2>&1; then
  pass "warns only — no permission decision in the output"
else bad "emitted a blocking decision: $env_out"; fi

# --- 11. SUBDIRECTORY cwd (finding 2, rationale/2026-09-25-session-plugin-usage-review.md)
# The payload cwd follows the model's `cd`. The registration sits at the repo root with a
# RELATIVE index_path, and the edit is made from src/: the hook must still find both, and
# must leave no .claude/ or .cc-artifacts/ under src/.
rm -f "$SET/.lint-records"/*.log
jq -nc '{slug:"2026-08-31-demo",index_path:".cc-artifacts/taskmaster/tasks/2026-08-31-demo/00-INDEX.md"}' \
  > "$RUN"
out=$(fire "$FX/t/subdir.jsonl" "$REPO/src")
if printf '%s' "$out" | grep -qF "01-alpha.md"; then pass "subdirectory cwd: root registration + relative index_path found"
else bad "subdirectory cwd: silent from src/ (got: $out)"; fi
if [ ! -e "$REPO/src/.claude" ] && [ ! -e "$REPO/src/.cc-artifacts" ]; then pass "subdirectory cwd: no .claude/ or .cc-artifacts/ under src/"
else bad "subdirectory cwd: a .claude/ or .cc-artifacts/ dir appeared under src/"; fi

# --- 12. ONLY CARDS COUNT: an NN-*.md beside the cards with no <card> wrapper and no
# **Verify:** line (probe results, notes) is not a card; a role-tagged card is.
rm -f "$SET/.lint-records"/*.log
jq -nc --arg i "$SET/00-INDEX.md" '{slug:"2026-08-31-demo",index_path:$i}' \
  > "$RUN"
printf '# Probe results\n\n| probe | result |\n|---|---|\n| ping | ok |\n' > "$SET/13-probe-results.md"
printf '# 04 — delta\n\n<card id="04">\n<goal>g</goal>\n</card>\n' > "$SET/04-delta.md"
out=$(fire "$FX/t/notcard.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '4 of 4' && ! printf '%s' "$out" | grep -qF '13-probe-results.md'; then
  pass "a non-card NN-*.md is not counted; a <card> file is"
else bad "card predicate wrong (got: $out)"; fi

# --- 13. A card set in the wrong shape (no <card>, no **Verify:**) the index names, by
# basename or by a table row's number, is still a card set that reached the run unlinted.
WRONG="$REPO/.cc-artifacts/taskmaster/tasks/2026-10-15-wrong"; mkdir -p "$WRONG"
printf '# Index\n\n| card | title | status |\n|---|---|---|\n| 01 | a | pending |\n\nThen [02-b.md](02-b.md).\n' > "$WRONG/00-INDEX.md"
printf '# 01 — a\n\nDo a.\n' > "$WRONG/01-a.md"; printf '# 02 — b\n\nDo b.\n' > "$WRONG/02-b.md"
printf '# notes\n' > "$WRONG/03-notes.md"
jq -nc --arg i "$WRONG/00-INDEX.md" '{slug:"wrong",index_path:$i}' > "$RUN"
out=$(fire "$FX/t/wrong.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '2 of 2' && ! printf '%s' "$out" | grep -qF '03-notes.md'; then
  pass "wrong-shape cards the index names are counted; an unnamed note is not"
else bad "wrong-shape cards the index names (got: ${out:-<silent>})"; fi

# --- 14. task-runner before 2026-11-14 registered the run under .claude/task-runner/: read
# it only while .cc-artifacts/task-runner/ is absent; once that dir exists the new path alone counts.
OLD="$REPO/.claude/task-runner/active-run.json"; mkdir -p "$REPO/.claude/task-runner"
rm -rf "$REPO/.cc-artifacts/task-runner"; rm -f "$SET/.lint-records"/*.log
jq -nc --arg i "$SET/00-INDEX.md" '{slug:"2026-08-31-demo",index_path:$i}' > "$OLD"
out=$(fire "$FX/t/oldrun.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '01-alpha.md'; then pass "old path: a run registered only under .claude/task-runner/ is read"
else bad "old path: silent on a run registered under .claude/task-runner/ (got: ${out:-<silent>})"; fi
mkdir -p "$REPO/.cc-artifacts/task-runner"; rm -f "$SET/.lint-records"/*.log
out=$(fire "$FX/t/oldrun.jsonl" "$REPO")
if [ -z "$out" ]; then pass "old path: ignored once .cc-artifacts/task-runner/ exists, so a run closed after the copy stays closed"
else bad "old path: a closed run came back from the old copy (got: $out)"; fi
jq -nc --arg i "$WRONG/00-INDEX.md" '{slug:"wrong",index_path:$i}' > "$RUN"
out=$(fire "$FX/t/bothrun.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '2026-10-15-wrong' && ! printf '%s' "$out" | grep -qF '01-alpha.md'; then pass "old path: the .cc-artifacts/ registration wins over the old one"
else bad "old path: the new registration wins (got: ${out:-<silent>})"; fi

# --- 15. card ids of any width (0.68.0, ccm-work's index grammar): files 1-a.md and 100-c.md that the index names as
# `| 01 |` and `| 100 |` are cards; the two-digit file glob before it saw neither and stayed silent.
WIDE="$REPO/.cc-artifacts/taskmaster/tasks/2026-12-07-wide"; mkdir -p "$WIDE"
printf '# Index\n\n| card | title | status |\n|---|---|---|\n| 01 | a | pending |\n| 100 | c | pending |\n' > "$WIDE/00-INDEX.md"
printf '# 1 — a\n\nDo a.\n' > "$WIDE/1-a.md"; printf '# 100 — c\n\nDo c.\n' > "$WIDE/100-c.md"
jq -nc --arg i "$WIDE/00-INDEX.md" '{slug:"wide",index_path:$i}' > "$RUN"
out=$(fire "$FX/t/wide.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '2 of 2' && printf '%s' "$out" | grep -qF '1-a.md' && printf '%s' "$out" | grep -qF '100-c.md'; then
  pass "a card file 1-a.md (row 01) and 100-c.md (row 100) are counted"
else bad "card ids of any width (got: ${out:-<silent>})"; fi

# --- 16. ONE CARD TEST, shared with lint-on-write.sh and card-set-lint.sh (scripts/card-read.sh): the index names a file by its
# whole name, so 1-a.md beside an index naming 11-a.md is notes, as are 03-notes.md and a 00- file holding a <card> line.
NEAR="$REPO/.cc-artifacts/taskmaster/tasks/2026-12-10-near"; mkdir -p "$NEAR"
printf '# Index\n\n| card | file | status |\n|---|---|---|\n| 11 | 11-a.md | pending |\n' > "$NEAR/00-INDEX.md"
printf '# 11 — a\n\nDo a.\n' > "$NEAR/11-a.md"; printf '# 1\n\nnotes only\n' > "$NEAR/1-a.md"
printf '# notes\n' > "$NEAR/03-notes.md"; printf '# Overview\n\n<card id="00">\n' > "$NEAR/00-OVERVIEW.md"
jq -nc --arg i "$NEAR/00-INDEX.md" '{slug:"near",index_path:$i}' > "$RUN"
out=$(fire "$FX/t/near.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '1 of 1 card(s)'; then pass "1-a.md beside an index naming 11-a.md, notes and a 00- overview are not counted"
else bad "whole file name only (got: ${out:-<silent>})"; fi
printf '\nThen _1-a.md_.\n' >> "$NEAR/00-INDEX.md"; printf '<card id="05">\n</card>\n' > "$NEAR/05.md"
out=$(fire "$FX/t/near2.jsonl" "$REPO")
if printf '%s' "$out" | grep -qF '3 of 3 card(s)'; then pass "twin: a file named in _italics_ and a card file with no dash (05.md) are counted"
else bad "a file named in italics, a card file with no dash (got: ${out:-<silent>})"; fi

# --- 17. A run ccm-work's parts/task-runner/scripts/run-state.sh calls another session's is not this edit's: silent; this session's still warns, and
# with the plugin alone (no task-runner, so no answer) both do. ccm-work's run-state.test.sh holds the other states.
jq -nc --arg i "$NEAR/00-INDEX.md" '{slug:"near",index_path:$i,session_id:"sess-other"}' > "$RUN"
if [ -z "$(fire "$FX/t/other1.jsonl" "$REPO")" ]; then pass "another session's run: silent"; else bad "another session's run drew a warning"; fi
if [ -n "$(fire "$FX/t/other2.jsonl" "$REPO" sess-other)" ]; then pass "twin: the session that registered it is warned"; else bad "the run's own session was not warned"; fi
mkdir -p "$FX/alone/taskmaster" "$FX/nohome"; cp -R "$TM/hooks" "$TM/scripts" "$FX/alone/taskmaster/"
out=$(H="$FX/alone/taskmaster/hooks/card-lint-observe.sh"; export HOME="$FX/nohome"; unset CLAUDE_CONFIG_DIR; fire "$FX/t/other3.jsonl" "$REPO")
if [ -n "$out" ]; then pass "with no task-runner installed, any registered run is read, as before"; else bad "with no task-runner installed, silent"; fi

exit "$rc"
