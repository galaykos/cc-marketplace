# candor: the comment text moved out of the code (2026-10-04)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-candor.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

A second move, on 2026-10-28, cut each script under `scripts/` to a header of at most three lines and one line per trap the code cannot show. A block titled "Header as it stood on 2026-10-28" holds the header lines the first move had kept, verbatim; `scripts/shrink.mjs` moved for the first time, with its `// ` leader removed. Text inside a pasted `templates/blocks/` block did not move.

## plugins/candor/hooks/gate.sh

**2026-12-10, clause 2 and IDE context (0.18.6, backlog L364-F1).** `last_user` read `<ide_opened_file>…/path…</ide_opened_file>` as the user's own text, and a path there is evidence, so the clause was off for every prompt typed in an IDE. It now goes through `ide_skip`, written for clause 4. An entry holding IDE context alone is still taken as the last prompt, as `ide_skip` leaves it whole.

**2026-11-07, latency (Process track PR2; `rationale/session-retro-2026-11-05.md` issue 15: mean 0.5–3.1 s, up to 490
runs in a session).** A traced run on this session's 9.7 MB transcript (`bash -x` with `$EPOCHREALTIME` in PS4) put
the cost in moving the tail: `tail` into a shell variable, then `printf '%s' "$tail_jsonl" | jq` once per clause,
~0.1 s each against ~0.05 s for jq reading the same bytes from a file. The tail now goes straight to a `mktemp`
file removed by an EXIT trap, and every clause calls `tj` (jq on that file). 0.82 s → 0.21 s, three runs each. The
first rewrite replaced the pipe inside `tj` itself, which would have recursed when the temp file was missing; the
fallback is now "no transcript" (fail open). A per-HEAD cache, the retro's suggestion, does not fit: the
transcript changes every turn. ask-ledger's gate measured 0.01 s on the same payload, so it was left alone.

### Header: the shebang

```text
Absolute-path shebang, not `/usr/bin/env bash`: the fail-open guarantee must
hold under a stripped PATH where `env bash` exits 127.
```

### Header: the five clauses

```text
candor-gate — THE Stop gate of this marketplace: five clauses, each falsifiable
on disk or in the transcript, none a tone judgement (tone is measured by
/candor:check and blocked by nothing). Until 2026-09-14 clauses 3 and 4 were two
sibling scripts, code-architecture/hooks/evidence-gate.sh and
task-runner/hooks/completion-gate.sh; each had grown a namespaced disarm so the
others could not spend its enforcement through the SHARED stop_hook_active
flag. One script needs no such protocol: it records WHICH clause blocked and
skips only that clause on its own continuation.

  CLAUSE 1 — FABRICATED CITATION. The final assistant message contains a
  `path/to/file.ext:NNN` reference that does not resolve: no such file under
  cwd or the state root, or the file has fewer lines than the number cited. A file:line citation
  asserts "I read this"; when it resolves to nothing, that assertion is false
  and a script can prove it.

  CLAUSE 2 — UNEVIDENCED REVERSAL. The last user message is BARE pushback —
  challenge-shaped ("are you sure?", "that's wrong", "nope"), carrying no
  correction of its own — and the final assistant message retracts ("you're
  right", "my mistake") while NO tool ran after that pushback and the message
  states no basis for the change. Sycophancy with the evidence step skipped.

  CLAUSE 3 — NAKED COMPLETION CLAIM (was code-architecture's evidence-gate).
  The assistant tail claims completion (done, fixed, implemented, verified,
  passes …), files were mutated this session, and NOTHING was executed after
  the last mutation — no test, no build, no lint, not even running the code.
  The exact shape of the later apology "you're right, I didn't actually do it".
  The escape is honesty: prose naming what is unverified passes.

  CLAUSE 4 — REGISTERED RUN NOT COMPLETE (was task-runner's completion-gate).
  A task-runner run REGISTERED itself (<root>/.claude/task-runner/active-run.json,
  <root> per STATE ROOT below) and is stopping without a recorded behavioral-gate
  pass for the current HEAD, with cards neither done nor parked, with per-card
  negative-control or reviewer records short, with a red-team panel short on a
  boosted run, or with a recorded reduction its closing report never names.
  Dormant outside a registered run, on another branch, and without git — exactly
  as before. The no-gate-pass branch alone also stands down while a worker is in
  flight (IN-FLIGHT WORKERS below).
```

Editor's note (2026-10-28): ask-ledger and ui-ux also ship blocking Stop hooks; 'THE Stop gate' is history.

### Header: what no other gate carries

```text
WHAT NO OTHER GATE CARRIES (Admission law — .claude/skills/authoring-skills/SKILL.md
in the marketplace repository, "The four laws"): this repo's scripts/done-gate.sh
is marketplace-specific and gate-status based; this hook ships with the plugin
and works in any project, git or not (clause 4 alone needs git, and stands down
without it).
```

### Header: LIMITATION

```text
LIMITATION (honest scope — the four laws, "Honest limitation"):
  - CLAUSE 1 checks `file:line` ONLY, never a bare path — a bare path is
    routinely a file the turn PROPOSES to create. An invented API name,
    package, flag or function is NOT caught; only an invented location is.
  - CLAUSE 1 fires on an invented FILENAME, not a wrong directory (see the
    ladder in resolve() for the measurement that forced that scope).
  - CLAUSE 1 cannot see intent: a citation into a file the turn itself just
    shortened, deleted or renamed blocks though the model did read it. An
    elided path (`plugins/x/.../SKILL.md:74`) is skipped, never resolved.
  - CLAUSE 2's pushback test is a regex over one message. Pushback phrased
    outside the list is invisible; a user message carrying its OWN correction
    deliberately disarms the clause. ANY tool call after the pushback counts.
  - CLAUSES 1 and 2 judge the FINAL assistant message only (on SubagentStop,
    clause 1 judges the hand-back first — SUBAGENT REPORTS below); clause 3 matches
    CLAIM and ACK over the last 30 lines of assistant text, and that window
    bleeds in BOTH directions (measured; documented in the clause).
  - CLAUSE 3: saying nothing evades it; ANY post-edit execution satisfies it
    (a `git status` counts — it proves something ran, not the right thing); an
    Agent/Task call counts as execution. Edits to PROSE files (.md, .txt, .rst,
    .adoc) do not arm it — nothing executable proves a README right — so a
    docs-only turn that says "done" passes on the claim alone.
  - CLAUSE 4 enforces only a run that REGISTERED itself. A run that never
    writes active-run.json is not enforced (fail-open) — the same residual the
    behavioral-gate skill names. It never executes tests: it is a records check.
  - CLAUSE 4's record counts (nc/, rv/, rt/ lenses and critic, reductions) count
    only files NEWER than active-run.json, so a record left by a previous run
    cannot cover this one — card ids repeat across runs and those dirs are never
    cleared. nc/ was the one count missing that bound until 0.3.7. The residual
    runs the other way: a legitimate record written BEFORE the run registered
    itself is invisible, which blocks rather than passes.
  - Tone — flattery, defensiveness, apology spirals — is NOT gated. No regex
    separates "you're right" said because it is true from the same words said
    to please. /candor:check measures it; the straight-talk skill is where the
    rule lives.
  - Transcript tail only (last 4000 entries).
  - One block per distinct final text (clauses 1-3, state marker) or per HEAD
    (clause 4, nudge marker newer than the sentinel), so no disagreement loops.
```

### Header: fail-open, the exit-2 channel and MODES

```text
FAIL-OPEN on missing jq, an unreadable transcript, or empty text.

A Stop hook reaches the model only via exit 2 with the reason on stderr; this
uses exit 2. Exit 0 prints into a turn that has already ended.
2026-10-26 (0.10.2): a Stop block is now {"decision":"block","reason":…,"systemMessage":…} on stdout with exit 0, because a probe on CLI 2.1.310 (`claude -p --output-format stream-json`) showed the reason reaching the model and the systemMessage shown to the user ("Stop says: …"), which exit 2 never did; SubagentStop keeps exit 2, since there the systemMessage stayed in the agent's own transcript.

MODES:
  CC_CANDOR_GATE=block (default) | warn (print, never block) | off — the whole gate
  CC_EVIDENCE_GATE=block | warn | off          — clause 3 only (kept from evidence-gate)
  TASK_RUNNER_STOP_GATE=block | warn | off     — clause 4 only (kept from completion-gate)
  Unset, each of these and CC_LOCKFILE_GATE read the /config option of its lower-cased name.
```

### Header: SUBAGENT REPORTS

```text
SUBAGENT REPORTS (SubagentStop, 0.2.0). The same script is wired to
SubagentStop; a subagent's final report goes through CLAUSE 1 before the main
thread quotes it as fact (exit 2 blocks the subagent as it blocks a Stop). On
2.1.284 (two general-purpose subagents, headless; other agent types and interactive
sessions not measured) the report is a SubagentHandback tool_use in the agent's own
transcript (input.message), already written when the hook fires, and last_assistant_message
holds only the closing text after it (rationale/candor-subagent-probe-2026-09-29.md;
2.1.267 put the report in last_assistant_message). So CLAUSE 1 reads, first
non-empty wins: the last SubagentHandback input.message in agent_transcript_path,
then last_assistant_message, then the last assistant text block of the transcript.
Unmeasured: whether that exit 2 withholds a hand-back the tool call already delivered.
Only a hand-back after the tail's last user-text entry counts: on 2.1.286 a resumed agent
appends to the same transcript after one, and none followed a hand-back within a turn
(one run, one post-hand-back window on 2.1.286; the 2.1.284 probe recorded no entry order —
rationale/candor-resumed-subagent-probe-2026-09-30.md). User-text = type "user", string
content or its first text block, no tool_result, not an isCompactSummary entry, and not
starting (after any leading whitespace) <system-reminder>, <task-notification>,
"[SYSTEM NOTIFICATION" or "Stop hook feedback:". isMeta is not consulted — the resume
boundary carries it too. Hook additionalContext lands as "attachment" entries, never "user"
(SubagentStart and PostToolUse, before and after a hand-back; 2.1.286, one run —
rationale/candor-subagent-context-probe-2026-10-01.md), so the type test excludes it.
Residuals: a host or event writing it as a "user" entry after a hand-back would hide it; the file
can lag the payload, so a resume whose boundary is unwritten is judged on the earlier hand-back.
CLAUSES 2-4 disarm for a subagent: it has no user turn to push back, and its
transcript is not the session that edited files or registered a run. Markers
are suffixed per agent so a subagent block never spends the main thread's disarm.
```

Amendment, 2026-10-15, outside the moved text: 2.1.285 made a subagent's run in auto mode end
as soon as it hands its report back. That likely explains why 2.1.286 wrote no closing text and
no `last_assistant_message` after a hand-back where 2.1.284 wrote both; in auto mode the
hand-back is then the whole report, which CLAUSE 1 already reads first. Likely, not confirmed:
not re-probed (`rationale/candor-resumed-subagent-probe-2026-09-30.md` § Amendment).

### Header: ORDER

```text
ORDER: 4, 1, 2, 3. Clause 4 first because it is the most specific context (a
live run) and needs no transcript, so a run that stops with no transcript_path
in the payload is still held. Only one verdict BLOCKS per stop — but a clause
that has spoken without blocking does not silence the others. Clause 4 bounded
at this HEAD (or in warn mode) prints its nudge and clauses 1-3 still run: on
master these were three independent Stop hooks, each evaluated on every stop,
and the first merge (0.3.0) let clause 4's verdict occupy the only slot for the
rest of a HEAD — every card of a live run went uncovered for fabricated
citations, bare reversals and naked completion claims after its first block.
```

### Header: IN-FLIGHT WORKERS

```text
IN-FLIGHT WORKERS (0.5.0). Clause 4's no-gate-pass branch does not block while this
session has a background worker running. Measured 2026-09-25
(rationale/2026-09-25-session-plugin-usage-review.md, finding 4): 47 completion-gate
blocks in one orchestrated run, almost every one while workers were in flight, each
answered "No card can start yet…" — a turn that bought nothing, and the pressure the
model named ("a hook kept pressing me to close it") before the 2026-09-24 .env
overwrite. A worker's hand-back wakes the orchestrator anyway. Two sources:
  - The host's `background_tasks` array on the Stop payload, entries of type subagent
    or teammate. Probed live on CLI 2.1.282: a Stop taken while a background agent ran
    listed {"id":<agent_id>,"type":"subagent","status":"running",…}; the Stop after its
    hand-back no longer did. When the array is PRESENT it is authoritative — a worker
    killed without a SubagentStop (usage limits killed three in one measured session)
    leaves it at once.
  - Records, when the array is absent (an older CLI; the hooks reference says it is
    present only "when the task registry is reachable"): hooks/preamble.sh writes one
    per SubagentStart, this script removes it on SubagentStop and puts it back when it
    BLOCKS the subagent, which then keeps running. A record older than 180 minutes is
    swept and not counted; the cutoff is what bounds a worker that died silently.
  - (0.8.0) task-runner's behavioral gate run in background Bash, which neither source
    above counts: inflight_count keeps subagent and teammate entries only. In one reviewed
    session clause 4 blocked while behavioral-gate.sh was still running in the background,
    demanding the very run that was in progress. task-runner writes
    <root>/.claude/task-runner/bg/running.pid: the PID, the HEAD sha it tests and (0.48.0+)
    its deadline in epoch seconds.
    bg_running counts it as ONE worker, added to either source's count, so the hold prints
    the same line and keeps this HEAD's one block, while the gate is live (below), the sha is
    the current HEAD (a prefix of 7+ hex), and the file's deadline (below) is ahead or, in
    a file with none, the file is under BG_PID_TTL_MIN, 240 minutes. A dead PID or another HEAD is a stale file and is ignored. The age cap is what
    bounds a recycled PID at the same HEAD; a cap the gate can legitimately outrun blocks a
    stop with "run the behavioral gate" while one is running — a second run under the first
    one's load. The first 0.8.0 cut used 180; 0.8.0 shipped 240, because seven built-in
    runners at the gate's 1800 s suite cap ran 210 minutes. 0.9.0's first cut (2026-10-15):
    120, because from CLI 2.1.285 the host stops a background Bash call at its `timeout`, 2 h
    at most (from 2.1.288 only in -p, SDK, CI and cloud sessions), and task-runner 0.48.0's
    gate ends itself by BEHAVIORAL_GATE_TOTAL, 6600 s. Review found that window outlived by a
    raised total where the host sets no limit and by task-runner 0.47.0's 210 minutes, the
    two producers versioning apart. So 0.48.0 writes the deadline as line 3, start + total +
    60 s (the 10 s KILL grace and the uncapped steps), and the hold honours it; a file with
    no line 3 keeps 240. A
    host stop sends TERM, then KILL about 1.4 s later, to the call's whole process tree
    (measured on 2.1.300 through TaskStop, twice); the gate's TERM trap removed running.pid
    and its worktree inside that window (measured once, a small fixture), and a file the KILL
    beats names a dead PID, which the liveness check below already ignores.
    Why a private file and not the host's list: on CLI 2.1.300's schema a background_tasks
    entry of type `shell` carries the command line (not probed for this), so a
    `behavioral-gate` match there would see the run without a PID, immune to the sandbox
    miss below. Not taken: unprobed, it names no HEAD, and it would count the same run the
    file already counts. Recorded, not built.
The records are keyed on the hashed session_id under $TMPDIR, not under the state root.
The same probe showed SubagentStart, SubagentStop and Stop carrying ONE session_id and
ONE transcript_path — the parent's. A subagent's cwd need not be the parent's, though
(not measured; a worktree-isolated worker is the obvious case), and a state root
resolved from it would put its SubagentStop's delete where the parent's Stop never reads.
RESIDUAL: on an older CLI a worker running past 180 minutes expires and the gate blocks
once per HEAD as before; a session resumed under a new session_id cannot see the old
records; background shell tasks and workflows are not workers here, except the
behavioral gate's running.pid, and a gate that outlives its deadline (only with no
timeout, gtimeout or perl to cap its suites), or a task-runner older than 0.48.0 past
240 minutes, draws one block at its HEAD.
A gate run in sandboxed Bash writes `$$` from the sandbox's PID namespace (the Linux
sandbox passes bwrap --unshare-pid, read from the 2.1.300 binary). The first 0.8.0 cut
tested it with kill -0, which here tests a different process: probed 2026-10-15 under
bwrap --unshare-pid --unshare-user, the recorded PID was 2, the host's kthreadd (kill -0
fails with EPERM: the block stood), while the host listed the gate under its real PID
with its cwd and command line readable. So with /proc the hold reads the recorded PID's
/proc/<pid>/cmdline for `behavioral-gate.sh`, and failing that, scans
/proc/*/cmdline (one grep, ~4 ms over 900 processes) for a live behavioral-gate.sh whose
cwd is under the root. The pattern is written behavioral-gat[e] so the scan's own grep,
which names it, never matches itself. This also closes the recycled-PID hold on Linux.
RESIDUAL: without /proc (macOS, whose sandbox has no PID namespace) it is kill -0, and a
recycled live PID at the same HEAD holds the block until the file's deadline, or until it
is 240 minutes old when it has none; on
Linux any process whose command line names behavioral-gate.sh and whose cwd is under the
root — a background `tail` of its log, an editor on the script in task-runner's own repo
— holds it while a current running.pid names this HEAD. Only the no-gate-
pass branch consults any of this: a claimed pass with short nc/rv/bg records, a short
red-team panel or an undisclosed reduction still blocks with workers in flight.
```

### Header: STATE ROOT

```text
STATE ROOT (0.5.0). Every state path and project-root read goes through cc_state_root
(the shared block below). The payload cwd follows the model's `cd` (finding 2 of the
same review). The state dir already anchored at the git toplevel, but clause 4 read
active-run.json from the raw cwd — so, by construction, a stop taken from a
subdirectory found no registered run and enforced nothing — and clause 5 read the
manifest at `$cwd/package.json` against `git status` paths that are repo-relative.
Clause 1 still tries a citation against the shell cwd first (a relative path the model
just used there), then against the root, and walks the tree from the root.
Markers: per project under CLAUDE_PLUGIN_DATA (cc_plugin_state); <root>/.claude/candor/ is only the fallback.
```

### In-flight bookkeeping before the off switch

```text
IN-FLIGHT bookkeeping runs BEFORE the off switch: it is not enforcement, and a record
left behind while the gate was off would hold the no-gate-pass branch silent for up to
180 minutes after it is switched back on. Hashed names — neither id lands raw in a path.
Only a record that existed is restored if the gate then blocks this subagent (bottom).
```

### The payload cwd: -d, not -n

```text
`-d`, not just `-n`. The payload cwd is a STRING the host supplies and the mkdir that
creates the state dir below recreated a project directory the user had just deleted,
three levels deep (live repro, AR 1 of the 2026-09-22 panel). A cwd that is not a
directory degrades to the process cwd, which by construction exists. Residual: a cwd
that IS a directory but not this project's still gets a .claude/candor/ — the check
proves existence, never identity.
```

### PER-CLAUSE DISARM and the state dir

```text
PER-CLAUSE DISARM. stop_hook_active is SHARED across every Stop hook: the host
sets it on the continuation after ANY blocking one. A bare exit on it let a
sibling gate spend this one's enforcement (the old completion-gate header records
that exact bug); deleting the exit wedges the session, because clauses 1-3 bound
on a sha of the final text and a continuation is new prose by construction. So
the record names the CLAUSE that blocked, and only that clause stands down on
the continuation — the others still run. Clause 4 never stands down this way:
its bound is the per-HEAD nudge, which is stable across turns.
STATE DIR. Both markers live in cc_plugin_state "$root" candor (the plugin data dir, else
.claude/candor/), which carries a self-ignoring
.gitignore the first time it is created. Until 0.3.2 they were bare files at
.claude/candor-last and .claude/candor-blocked — and showed up as untracked in
every user's `git status` (observed in a live repo, and named as "other plugins'
scratch" by overseer's own acceptance protocol), one `git add -A` away from being
committed. A directory can ignore itself; a bare file cannot.
Anchored at the state root, so a stop taken from a subdirectory does not scatter a
second .claude/candor/ beside it. Until 0.5.0 this line resolved --show-toplevel on its
own while every clause-4 read used the raw cwd (STATE ROOT in the header).
```

### verdict

```text
citation | reversal | evidence | run — set by whichever clause fires first
```

### Section banners

```text
---------------------------------------------------------------------------
CLAUSE 4 — a registered task-runner run that is not complete
---------------------------------------------------------------------------
---------------------------------------------------------------------------
Transcript — clauses 1-3 read it; without one they stand down.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
CLAUSE 1 — citations that do not resolve
---------------------------------------------------------------------------
---------------------------------------------------------------------------
CLAUSE 2 — a position reversed after bare pushback, with nothing re-checked
---------------------------------------------------------------------------
---------------------------------------------------------------------------
CLAUSE 3 — a completion claim with nothing executed after the last edit
---------------------------------------------------------------------------
---------------------------------------------------------------------------
---------------------------------------------------------------------------
Bound, record, report.
---------------------------------------------------------------------------
```

### run_clause: a records check

```text
Everything here is a RECORDS check: it never executes the produced tests (the
completion protocol runs behavioral-gate.sh in isolation and records the pass;
this only verifies that record exists for the final commit). It never mutates
the tree; the nudge marker under .claude/task-runner/ is the only thing written.
```

### inflight_count

```text
inflight_count — background workers this session is waiting on (IN-FLIGHT WORKERS in
the header): the host's background_tasks when the payload carries the array, else the
SubagentStart records younger than 180 minutes. Older records are swept here. `-O`: a
records dir another user created under a shared /tmp is not evidence.
```

### run_clause: notes on the no-run and gate-pass returns

```text
no registered run → nothing to enforce
gate pass for THIS commit → allow
```

### run_clause: BRANCH GUARD

```text
BRANCH GUARD: a sentinel is cleared only on clean completion, so an abandoned run
leaves one behind indefinitely. Enforcing it from a different branch would turn a
dead run into a repo-wide trap. A run registered with a "branch" is enforced only
on that branch; a sentinel without one (pre-0.17 registration) keeps the old
unconditional behaviour.
The current branch is `git symbolic-ref -q HEAD` less `refs/heads/` (0.8.0). It was
`rev-parse --abbrev-ref HEAD`, which prints `heads/<branch>` once a tag shares the
branch's name, so a tag made during a run read the run as another branch's and clause 4
stood down (`symbolic-ref --short` shortens the same way). A detached HEAD still reads
`HEAD`, as before, and is not the run's branch. task-runner's register-run.sh writes the
`branch` this compares against; both must spell it the same way.
```

### run_clause: card counts

```text
Gate pass recorded for THIS commit. For an index run, run.md also records card
counts; when those numeric fields are present, refuse a clean stop while any
card is neither done nor parked. ALL fields absent → legacy (allow). Partially
present, non-numeric or inconsistent counts are MALFORMED — never a silent allow.
A run REGISTERED as an index run must record counts: counts-absent is a
bookkeeping failure, not legacy.
```

### run_clause: PER-CARD NEGATIVE-CONTROL COVERAGE

```text
PER-CARD NEGATIVE-CONTROL COVERAGE (opt-in by presence of nc/): a complete run
must have one nc-pass or nc-skip record per DONE card. No nc/ dir → legacy allow.
Bounded the same way as rv/ and rt/ below — only records newer than THIS
registration count, and distinct ids (nc-pass-01 + nc-skip-01 is one card).
Until 0.3.7 this count was unbounded while its three siblings were not, so a
record left in nc/ by a PREVIOUS run (card ids repeat across runs, and the dir
is never cleared) satisfied this run's gate for a card that never had a control.
```

0.17.1 (2026-12-06, design review 12-06 row F03): the block printed `negative-control.sh --record-dir <nc> --card <id>`,
which the script refuses (exit 3, `need --verify`, `need --target`), so a run following the block to the letter could
not earn the record. It now names `--verify` and `--target` too, and the skip form its `--record-dir` and `--card`.
Harness: `gate.test.sh` reads every `usage "need --…"` flag out of the script and asserts each in the printed block;
it failed on 0.17.0.

### run_clause: PER-CARD REVIEWER COVERAGE

```text
PER-CARD REVIEWER COVERAGE (rv/): records are written by hooks/rv-observe.sh
when it OBSERVES a reviewer dispatch carrying the RV-CARD marker, so the count is
not model-authored. Only records newer than THIS registration count (card ids
repeat across runs), and distinct ids (rv-seen-01 + rv-skip-01 is one card).
A range record (range-*) is excluded from this count: it covers the run, not a card.
```

0.17.1 (2026-12-06, design review 12-06 row F04): a milestone review skip
(`review-skip.sh --card milestone-<n>`, reviewer-routing.md) writes `rv-skip-milestone-<n>.json`, which counted as a
card's review, so three done cards with two reviews and one milestone skip read as three. `milestone-` ids are
excluded beside `range-`. Harness: `gate.test.sh` "milestone: …" (failed on 0.17.0). Residual: a card whose own id
starts `milestone-` is not counted either.

### run_clause: UI CARD REVIEWER (0.8.0)

```text
A card whose rv/diff-<card>.patch (task-runner's review-diff.sh) names a .tsx, .jsx,
.vue, .svelte, stylesheet or .blade.php file owes a ui-ux-reviewer record
(rv-agent-<card>@*ui-ux-reviewer.json, written by rv-observe from subagent_type), a
skip or an exemption. Measured: in one 2026-10 run, 8 of 10 UI cards were reviewed by
frontend-reviewer alone, asked to "also cover markup", and the per-card count above
let it stand in. A test or story file (*.test.*, *.spec.*, *.stories.*, under
__tests__/ or tests/) is not a UI file: reviewer-routing gives a test-only card
code-reviewer alone, and the first cut blocked such a card for a reviewer the routing
never dispatches. Misses: a UI card with no diff file is not checked; a test directory
named otherwise (test/, e2e/) still counts as UI.
```

### run_clause: WHOLE-RANGE REVIEW (0.8.0)

```text
A run registered by register-run.sh carries start_sha and owes one /code-review:review
over the run, recorded by rv-observe as range-<sha>.json from an RV-RANGE marker, at
the closing HEAD. Per-card passes never substitute: in two 2026-10 sessions the
whole-branch pass found cross-card defects (a stale cache key, a 500 for users with no
team) that no card's review could see. A commit after a range review owes only the
commits since the newest reviewed ancestor, and the block names that range; asking for
the whole run again per fix commit would cost a full pass each time (~22M tokens
measured for one). Misses: the record proves the marker was in the call, not which
range was reviewed; a sentinel without start_sha owes none.
```

### run_clause: CLOSED-RUN SENTINEL (0.8.0)

```text
run.md step 4 renames active-run.json to closed-run.json instead of deleting it. Until
0.8.0 a run that followed run.md deleted its sentinel before the closing stop, so the
records checks above never ran on a correct close — only on an incorrect one. The gate
reads closed-run.json when active-run.json is absent and deletes it once every check
passes. Without candor installed, closed-run.json stays until the next registration.
A closing stop that never reaches the clause (Esc, session end, the clause switched
off) left the file read as a live run, so the first stop after any later commit on that
branch blocked for a gate pass at the new HEAD. Now a closed-run.json whose gate-pass.json
names a HEAD other than the current one is deleted silently: the run closed at that
earlier commit. Misses: a commit made between the gate pass and the closing stop retires
the run unchecked too; a closed-run.json with no gate-pass.json still blocks.
```

### run_clause: BEHAVIORAL-GATE EVIDENCE

```text
BEHAVIORAL-GATE EVIDENCE. gate-pass.json is written by the MODEL; bg-<head>.json
is written by behavioral-gate.sh with the verdict it actually reached. With bg/
present (created at registration) a complete verdict must be backed by a matching
record. `covered` and `no-executable-surface` are BOTH passing verdicts — the
second is an honest doc/lint-only change with nothing runnable to prove.
`no-behavioral-coverage` passes ONLY beside a recorded coverage reduction for THIS
HEAD — reductions/coverage-bg-<HEAD12>.json, newer than the sentinel, which is the
exact file task-runner's `reduction-record.sh --kind coverage --id bg-<HEAD12>`
writes. Measured 2026-09-25 (same review, finding 5): a run whose ~40 changed React
files had no JS runner in the project reached this verdict and could not close; the
user's only exit was deleting active-run.json, after which nothing blocked at all.
The reduction keeps the gap visible instead: the DISCLOSURE step below strips the
`coverage-` prefix and requires `bg-<HEAD12>` in the closing report. empty-suite,
unverifiable-suite and any other verdict still block — a runner that exists and
proved nothing is not the same gap as no runner at all.
```

0.17.1 (2026-12-06, design review 12-06 row F02): an empty or absent `.verdict` mapped to pass with the two passing
verdicts, so `{}` or an unreadable file at `bg-<HEAD>.json` closed the run. behavioral-gate.sh writes a verdict on
every exit, so a record naming none is now its own block, asking for the gate to be run against HEAD.
Harness: `gate.test.sh`, three bodies (`{}`, an empty verdict, not JSON); all three failed on 0.17.0.

### run_clause: RED-TEAM PANEL WIDTH

```text
RED-TEAM PANEL WIDTH (boosted runs that shipped code). Refuter dispatches carry
RT-LENS markers, the critic RT-CRITIC; rv-observe.sh records them. The degraded
inline fallback is legitimate but must be RECORDED (reduction-record.sh --kind
redteam). A boosted run that touched no code owes no panel; unknown diff → do
not enforce (a missed check costs a check, a false block costs the run).
```

### run_clause: DISCLOSURE

```text
DISCLOSURE of every recorded reduction: the ID of each one must appear in the
closing report. Presence only — this cannot judge whether the disclosure is
honest. What it removes is a cut that happened, was recorded, and never reached
the person reading the report.
```

0.17.1 (2026-12-06, design review 12-06 row F10): an `nc-pass-<card>.json` newer than the registration whose
`.signature` is `unknown` adds `nc-<card>` to the ids the report must name. negative-control.sh writes that field
when the mutated run went red with no runner's failure marker, which still counts as a control. A record without the
field (task-runner before 0.66.0) owes nothing. Harness: `gate.test.sh` "nc: an unknown-signature control the
report never names blocks and names nc-01 only" (failed on 0.17.0) and its named-report pair.

0.17.2 (2026-12-06, post-merge code review of PR #329, medium `negative-control.sh:201`, fix picked by the user as
"3a"): task-runner 0.66.0 built the record by string, so a Verify holding a newline wrote a file jq cannot parse, the
`jq -r '.signature // empty'` read printed nothing, and the control owed no line. The read is now `jq -rs`: a file
that is not exactly one JSON object (invalid JSON, an empty file, two objects) reads as `unknown`, so a malformed
record cannot let the report off. A valid object without the field still owes nothing. task-runner 0.67.1 builds the
record with jq. Harness: `gate.test.sh` "nc: an nc-pass record jq cannot parse, or an empty one, …" (failed on
0.17.1).

0.17.3 (2026-12-07, the coordinator's independent review of PR #336, low `gate.sh:670`): the block still described
the owed id as a control that "went red with no runner signature", which an unreadable record is not. The run_item
text adds "or whose record is unreadable", and the README line says so. Harness: `gate.test.sh` "nc: the block says
an unreadable record is owed, …" (failed on 0.17.2). The version skew goes in the CHANGELOG only: a candor updated first asks the report to name a control
whose record jq cannot parse even when its red was an assertion. 0.17.4 (docs only) widened the note: the string builder
dates from task-runner 0.19.0 (bc6b8dfa, 2026-07-23) and escaped only `\` and `"` in Verify, nothing in the target, so a
tab or control character in Verify and a quote or backslash in the target broke it too, up to 0.67.0.

### run_clause: no gate pass for HEAD

```text
No gate pass for HEAD → the run is not complete. Mid-run and end-of-run both land
here and the hook cannot tell them apart cheaply, so it names BOTH branches.

The gate branch names the exact command and a pace rule. Until 0.4.11 it said
"run behavioral-gate.sh (isolated)" under a "continue NOW" that read as applying to
both branches. On 2026-09-24 an agent at the end of a 44-card run hand-built the
"isolated" checkout in a rush of chained commands. Its worktree call was denied
whole, it read that as "only the cp failed", and its next `cd /tmp/… && …; cp
.env.example .env && php artisan key:generate` ran in the live repo, overwriting the
developer's .env and APP_KEY. Urgency belongs to the cards branch; the gate branch
has no deadline, and a setup step that fails must stop the sequence.

Workers in flight → print, do not block, and write no nudge: the one block this HEAD
owes is kept for the stop after the last worker hands back (IN-FLIGHT WORKERS).
```

### Clause 4 verdict: ONE BLOCK PER HEAD and the named switch

```text
Clause-specific mode kept from the script this clause came from.
ONE BLOCK PER HEAD. The last HEAD blocked on is recorded, and a second stop at the
SAME commit prints without blocking, so a real run is held at every card boundary
(every commit re-arms) while a stale sentinel costs one extra turn per commit. The
marker counts only while NEWER than the sentinel it was written under: nothing
clears it (the run clears active-run.json, not this), so a marker left by run A
must not eat run B's first block at the same HEAD. A same-tick tie fails toward
blocking, never toward silence. Warn mode never writes it.
NAME THE OFF SWITCH IN THE MESSAGE. A Stop gate reaches the reader only through
this stderr, so a var documented anywhere else is a var the person being blocked
cannot find (UX 1 of the 2026-09-22 panel: every PreToolUse guard here names its
own switch, every Stop gate omitted it). One line at the single print site covers
all eight completion-gate reasons, which is why it is here and not in each printf.
No writable marker → no per-HEAD bound this turn. The shared flag is honoured
only here, so an unwritable state dir cannot block the same stop forever.
Bounded or warn: clause 4 has spoken without blocking. Clauses 1-3 still run —
a run held once at this HEAD does not license an invented citation on the next
stop (see ORDER in the header).
```

### The transcript and the judged text

```text
A subagent's report lives in ITS transcript, not the parent's; fall back to the
parent path only when the host sent no agent path (a pre-2.1 payload).
Only a subagent hands back; the main thread's Stop has no report of its own there.
The text CLAUSE 1 judges: the hand-back, else the FINAL assistant text message, whole and
alone. `-s` slurps the JSONL into
an array so "last" is expressible; a malformed line collapses the slurp, which
is a fail-open path and is why the result is tested for emptiness below.
```

### Clause 1: extraction, _find and resolve

```text
URLs are stripped BEFORE extraction: `https://host/a.php:80` is a port, not a
line. The extension must START with a letter, so `v1.2.3:4` and `10:30` never
match, and a short deny-list drops bare host:port forms (`example.com:8080`).
_find <predicate…> — one pruned, depth-capped tree walk. Bounded so a Stop hook
stays cheap on a large repo.
resolve <relpath> — prints one of:
  FILE <path>   the citation identifies exactly one file on disk
  MISSING       no file anywhere in the tree carries that BASENAME
  AMBIGUOUS     the path does not resolve, but the basename is not unique

A FOUR-STEP LADDER, and the last two steps exist because of a measurement, not a
theory. Run over 47 real session transcripts (~3.3k assistant messages), the
earlier two-step version — cwd-relative, then a full-suffix match — reported 98
unresolved citations, and the overwhelming majority were ABBREVIATED paths, not
invented ones: `craft-layer/asset-sourcing/SKILL.md:10` for a file that really
lives at `plugins/craft-layer/skills/asset-sourcing/SKILL.md`. Blocking those is
the false-positive class that gets a gate switched off. So the ladder falls back
to the basename, and only a basename that exists NOWHERE is treated as
fabrication. A real filename under a wrong directory now passes silently, and
that residual is deliberate.
`~/.claude/settings.json:12` is a real location in the user's home. Before
0.3.2 the `~` was outside the extraction class, so the citation was read as
the absolute path `/.claude/settings.json`, resolved to nothing, and blocked —
on the exact file a settings question is answered from.
```

### Clause 6: MISQUOTE (0.10.6, 2026-10-29)

Written when the clause shipped, not moved from the code. Milestone m14 ("review findings carry
checked evidence") gave `/code-review:review` a quote check before its verdict and this gate a
clause that blocks a turn, main or subagent, whose marked quote is not in the file it cites
(user decision, 2026-10-29). The marker is explicit — `` quote: `…` `` after a `file:line` on
the same line — so unmarked backtick text, which is most of a message, is never read.

The match is the shared block `templates/blocks/quote-match.md` (`cc_quote_match`), pasted into
`hooks/cite.sh` byte for byte, so this clause and code-review's `scripts/quote-check.sh` agree
on what a match is. The two differ on the window, by decision ("m14 false-block guards"): the
review script keeps ±3 lines, because a misplaced line number is a review finding; this clause
searches the whole file (`all`), because a turn block must mean clear fabrication — the lesson
of the m8 Stop check in ui-ux, which took three adversarial rounds to stop blocking honest turns.
For the same reason the clause also reads git's `HEAD` copy of a tracked file before it fires:
a review routinely quotes code its own turn then changed. A file that is untracked, or outside
any repository, is its own only copy and is judged on it alone. A file in the index but not in
`HEAD` has no copy to compare and is skipped. `` was: `…` `` is the marker for code the change
removed and is never read — the block message names it as the way out.

Which path: a line may carry more than one `file:line` before its quote (a finding names its
location, then a caller). The clause fires only when every one of them resolves to exactly one
file and none holds the quote. Resolution is clause 1's ladder, factored into `cite_file` in
`hooks/cite.sh` so both clauses read one lookup; clause 1 accepts the first of several files a
path ends in, this clause skips the quote, since judging an arbitrary one of them could block a
true quote.

Cost: `MAX_QUOTES_CHECKED=20` marked lines, chosen below clause 1's 25 because each check can
read a file twice. The cap alone does not bound time: measured on this machine (mawk 1.3.4),
one whole-file read of a 1 MiB file took 0.70–0.73 s, so a check that misses in both copies
costs about 1.3 s, and 20 wrong quotes into one 1 MiB tracked file ran 26.6 s with no deadline —
past the 15 s hook timeout, which would also have lost clauses 2, 3 and 5 for that stop. Hence a
deadline, read from bash's `SECONDS` (seconds since the hook started). It shipped at 8 s and
checked once per line; round 1 (below) moved it inside the per-path loop and to 6 s.
`gate-pins.test.sh` pins it by starting the hook with `SECONDS` in its environment, which bash
imports as its starting value.

Without git the clause prints one line and checks nothing: it cannot tell a tracked file from an
untracked one, and calling every file untracked could block a quote only `HEAD` holds.

**Adversarial round 1 (2026-10-29).** Two blind reviewers (correctness, false block) read the
first cut; the decision row "m14 adversarial round 1" took their findings. What changed, each
with a fire/control pair in `gate.test.sh` or `gate-pins.test.sh` and a mutant it kills:

- *Tool output.* The false-block reviewer's blocker: an honest quote of a third version — a PR
  or branch reviewed without being checked out, a fix committed mid-turn and then relayed with
  its original quote, an untracked file edited after review — is in neither the working file
  nor `HEAD`, and the first cut blocked it. Before blocking, the clause now extracts the text of
  every `tool_result` in the last 1 MiB of the transcript it judges (the subagent's own on
  `SubagentStop`), in one `jq` pass, dropping Read's `N<tab>` line prefixes, and runs
  `cc_quote_match … all` over it (round 2, below, replaced the 1 MiB window and the whole-text
  match). Only the would-block path pays for it. Assistant text is not read, so a quote the model wrote earlier
  does not vouch for itself; a made-up quote beside a real diff still blocks. Residuals: on
  `Stop`, a subagent's hand-back is a tool result, so a quote it carried passes there (its own
  `SubagentStop` judged it); a large output the host saved to a file outside the transcript is
  searched only through the preview left in it.
- *Loop guard.* The correctness reviewer's major: the gate kept one record of the last blocked
  text, so a report with a fabricated citation and a misquote, re-sent unchanged, drew blocks
  from clauses 1 and 6 in turn without end (5 of 5 stops on `SubagentStop` in the reviewer's
  probe). The record `last` now holds one line per clause, and a clause passes a text it already
  blocked; the same report draws one block from each, citation first.
- *Which marker.* The last `quote:` on a line is read, so a problem clause that itself mentions
  a `quote:` does not hide the finding's own; a `quote:` preceded by a backtick (inside a code
  span, as in a sentence documenting the field) is not a marker.
- *Spans.* Markdown has no backslash escape inside a code span, so a single-backtick span over
  a TypeScript template literal ends at the first `\``; trailing backslashes are dropped and the
  text before the cut is judged as a prefix.
- *Fences.* A fence closes only on a run of its own character at least as long as the opening,
  so a ```` ```` ```` fence holding a ```` ``` ```` example is one block.
- *Deadline.* Checked before each `file:line`, not once per line: one line citing four modified
  1 MiB files, entered at 7 s, ran to 14.3 s in the reviewer's probe. A quote left half-checked
  at expiry is undecided. A 1 MiB file of 2-byte lines takes 2.5 s a read under mawk (measured
  here; 0.7 s for 50-byte lines), so a check that misses in both copies costs about 5 s; started
  at 7 s it ended at 12 s, too near the 15 s kill, so the deadline moved from 8 to 6 s, where the
  same check ended near 10 s and 20 wrong quotes into one tracked 1 MiB file ran 5.5 s (4 judged).
- *Which file a path names.* Clause 1's ladder tries the cwd and the root before asking whether
  the path is ambiguous, so in a monorepo `package.json:4` was judged against the root's copy
  while the quote sat in `apps/web/package.json`, and a deleted `/tmp/scr/parse.ts` resolved by
  basename to `src/parse.ts`. On the would-block path only, `cite_file … sole` now calls a
  relative path that `cite_find -path "*/<path>"` finds twice undecidable, and an absolute or
  `~/` path whose resolved file does not end in that path. Clause 1 is unchanged. Making the
  walk conditional keeps it off every quote that matches.
- *Message.* It now says how the quote was read (from `quote: ` to the next backtick, doubled
  backticks holding one, whitespace ignored) and where it was searched, so a model does not
  "fix" a line number the clause never used; and that `CC_CANDOR_GATE=off` turns the whole gate
  off, not this check alone.

**Adversarial round 2 (2026-10-29).** The same two lenses re-checked round 1:

- *The search window and its cost.* The last 1 MiB of transcript bytes dropped an honest quote
  whose diff was read before 1.56 MB of later Read output (the false-block reviewer's repro),
  and matching each failing quote against the whole extracted text cost ~0.35 s a quote with no
  deadline: 20 wrong quotes beside ~0.9 MB of Read output ran 10.3 s (40-byte lines) and
  14.8 s (12-byte lines) in the correctness reviewer's probe. The text now comes from the whole
  loaded tail (the 4000 entries every clause reads), and each failing quote is matched only
  against `grep -F -C3` around its two longest whitespace-free runs, capped at
  `QUOTE_EXCERPT_BYTES=262144`; a run so common its context passes the cap is not judged. Two
  runs, not one, because a quote typed with other spacing inside its longest run would find no
  line by that run alone (a case pins it). The search starts, and each quote in it starts,
  only before the deadline; expired is not judged. A `\|` variant of the runs was tried and
  removed: the second run already finds the line, and no case could make it necessary.
- *What counts as shown.* Error results are skipped: a failed Edit echoes the `old_string` it
  could not find, so an invented quote would vouch for itself. NUL bytes are dropped before
  matching: one in the first 8000 bytes made the whole search undecidable, which passed every
  quote. User turns now count (a pasted hunk, a subagent's dispatch prompt), less hook feedback
  (candor's own block echoes the quote's first 60 characters), `<system-reminder>` and
  `<task-notification>` spans, `[SYSTEM NOTIFICATION` turns and compaction summaries, which the
  model wrote.
- *Markers in a longer code span.* A per-character scan now tracks code-span state (a backtick
  run opens a span, a run of the same length closes it), so a `quote:` inside a ``` `` … `` ```
  span documenting the format is not a marker.
- *Measured after the change* (20 wrong quotes into 20 tracked files, whole hook): a 3.5 MB tail
  of Read output 1.7 s; a 1.6 MB tail built so each excerpt sits just under the cap, 2.6 s;
  entered 5 s in, 6.6 s and 5.9 s, judging nothing past the deadline.
- *A mutant that changes only time.* With the search under the deadline too, checking a line's
  second path after the deadline no longer changes the verdict, so `gate-pins.test.sh` pins the
  per-path deadline by elapsed time: a slow `git` shim makes one path cost 2.4 s, and the hook
  must return before a second one could be read.

**Adversarial round 3 (2026-10-29), the last planned.** Final re-checks on both lenses; what was
not fixed here is a named residual in the README.

- *Excerpt patterns.* Round 2's two longest whitespace-free runs, ORed, let a common second run
  (`const`, `if`) fill the excerpt past the cap in a long session, so a made-up quote went
  unjudged (~600 KB of Read output in the false-block reviewer's probe); and a single-run quote
  typed with other spacing found no line at all and blocked. The patterns are now the quote's
  identifier words (`[A-Za-z_$][A-Za-z0-9_$]*`), longest first, one at a time: spacing never
  falls inside one, so each sits verbatim in any copy of the quote. A word found nowhere means
  the quote is nowhere, a miss; a word whose excerpt passes the cap gives way to the next; only
  when every word overflows is the quote not judged. The order is a cost choice (a longer word
  gives a smaller excerpt); the verdict does not depend on it, and its mutant survives for that
  reason. Residual: a quote that joins two words its source separates blocks.
- *What counts as shown.* A background agent's `<result>` is kept (only the notification's
  wrapper and its other fields go), so relaying a reviewer's honest third-version quote passes;
  its own `SubagentStop` judged it. Only `<tool_use_error>` results are skipped: a Bash chain
  that exits non-zero is stored as an error result with its full output ("Exit code 1…"), and a
  diff there is real. isMeta entries in this project's transcripts were counted: agent messages
  (113), reminders (66), notifications (61), coordinator messages, skill bodies ("Base directory
  for this skill:"); a plugin command's body is the isMeta entry right after its `<command-name>`
  entry. Skill and command bodies are skipped — a made-up quote copying a loaded skill's example
  passed in the correctness reviewer's probe — and the rest are kept. A user line that itself
  carries a `quote:` mark is not seen text: a user pasting the model's made-up finding back
  ("are you sure?") would otherwise let the model repeat it.
- *The extraction's cost.* The `jq` pass ran outside every bound: 22 MB of synthetic tool text
  took 7.9 s in the correctness reviewer's probe, while real 10-17 MB tails take 0.10-0.15 s. It
  now runs in the background with `QUOTE_EXTRACT_SECONDS=2`; killed at the budget, nothing is
  judged. A `sleep`/`kill` pair rather than `timeout`, which macOS lacks. Measured after the
  change (20 wrong quotes, 20 tracked files, whole hook): 3.5 MB of Read output 1.65 s, all
  judged; entered 5 s in, 5.5 s, none judged; 31 MB of synthetic tool text 4.1 s, all judged.

**The cwd of a worktree-isolated subagent's `SubagentStop`: unverified.** If the payload's
`cwd` is the main checkout rather than the agent's worktree, a relative path resolves against
the main checkout, where a file the agent changed in its worktree holds other text, and a true
quote can block. No probe of that payload exists in this repository, and no fixture here can
stand in for the host's choice, so the clause does not model it. Measure it with a logging
`SubagentStop` hook and an `isolation: worktree` agent before relying on the clause there.

Residuals named in the README: a repository git refuses to read is read as untracked.

### Clause 2: the user's evidence, HOLD and what ran

```text
Last real user message. Tool results also arrive as type "user"; they carry
tool_result blocks and no text blocks, so selecting text blocks excludes them.
A pushback that ARRIVES WITH ITS OWN EVIDENCE is not the sycophancy setup —
a user who quotes a path, pastes a snippet, or writes a paragraph of reasoning
has supplied the new information, and agreeing with it is reading, not
flattery. Disarm on any of: a backtick, a path-shaped token, a file:line, or
a message long enough to be an argument rather than a challenge.
HOLD — the message did more than fold. Either it names what it re-checked, or
it keeps part of the position. Both are candour; neither is what this blocks.
Did anything run AFTER that user message? One row per entry keeps order
without line numbers: "USER" for a real user turn, the tool names for an
assistant turn, empty otherwise.
```

### Clause 3: the claim window, ACK and prose edits

```text
CLAIM and ACK are matched over the SAME window (the last 30 lines of assistant
text), and the window bleeds in BOTH directions. Measured:
  * ACK bleed — "not tested yet" two messages back licenses a fresh naked
    "Everything is implemented and verified. Done." in this turn.
  * CLAIM bleed — a previous turn's legitimate "All tests pass, done." still
    sits in the window, so a later small edit ending in text that claims
    nothing can be blocked for a claim it never made.
Narrowing ACK to the final message alone was considered and rejected: it would
block honest reports that state the caveat before the summary, and it fixes no
measured escape — those were all same-sentence.
1. CLAIM (cheap): does the assistant tail claim completion? Whole-word via
grep -w (BSD grep has no \b; unanchored 'done' would match 'abandoned').
HONESTY ESCAPE: a turn that names what is unverified or failing is a status
report, not a false claim. The escape must assert something about THIS turn's
verification state. Bare failure nouns (fail/failing/failed) used to be listed
and disarmed the gate on the most common bug-fix shape: "Fixed the failing
test — should work now". A failure named as the thing that was FIXED is part
of the claim. So the failure vocabulary is phrase-scoped — the subject must be
the check ("tests still fail", "the build failed", "two tests are failing") or
a present-tense failure must carry its cause ("fails with ENOENT").
WHAT THIS DOES NOT CLOSE: a completion claim naming a PAST failure with the
check as its subject still escapes ("The build failed earlier; after my fix it
is all good now. Done.") — the same string is how a genuinely red suite gets
reported, and no pattern separates them. This closes the bare-noun class, not
the tense problem.
2+3. MUTATION AND EVIDENCE ORDER: one row of tool names per assistant entry
(blank when none) preserves order without line numbers; awk finds whether an
execution tool ran after the LAST file mutation.
Each mutation token carries the edited file's extension (`Edit@md`), and a
mutation of a PROSE file — .md/.mdx/.markdown/.txt/.rst/.adoc — does not arm
the clause. There is no command whose failure would prove a README typo fix
wrong, so "run something" bought a `git diff` and a turn, never a check; the
same reasoning clause 4 already applies as its `no-executable-surface` verdict.
A mutation with no file_path, no extension, or any other extension (json,
yaml, sh, code) still arms it. RESIDUAL: a prose edit that lies about content
("documented and verified") passes — there was nothing to execute either way.

BASH WRITES (0.10.8, 2026-10-31). Until then every Bash call was an exec, so a
turn whose only writes were `cat > src/x.py <<EOF`, `sed -i` or `tee` never armed
the clause ("no-edits"), while skill-router's README measured 233 of 238 main-thread
writes as Bash heredocs. Now the jq pass emits each Bash call's command as a JSON
string line after its entry's names; awk keeps the last one, and only when the LAST
Bash call is after every Edit-tool edit and every Agent/Task call is it read (no
earlier Bash call can decide the verdict: a later Bash call is either the later edit
or the later run). bash_call_edits reads it: cheap exit when the text holds no `>`,
`tee`, `sed` or `perl`; else cc_strip_heredoc_bodies all, one awk splitting the rest
into command lists (; && || & newline), last first, each flagged R when a pipeline
element's command word is not a writer/mover/announcer (cat tee echo printf sed perl
cp mv rm ln mkdir touch chmod cd pushd popd true : fi done esac). Walking back: an R
list means the write (somewhere earlier, or in that list: `pytest | tee log`,
`pytest > out.json`) was followed or carried by a run, so the call is a run; a
non-R list whose cc_bash_write_targets names a non-prose file is the edit; past the
first list, the whole command's targets decide (a split the awk got wrong errs to edit).
WRITE-THEN-RUN RULE: a command that runs something after its last write clears
itself, because the clause already takes any later run as evidence and blocking
`cat > t.py <<EOF … EOF && pytest` would accuse a verified turn of running nothing;
`&& echo ok` or `&& chmod +x` after the write is no run, and a run BEFORE the write
(`pytest && sed -i …`) does not clear it. A call writing only prose files stays a run,
as before, or `pytest | tee results.txt` would stop counting. RESIDUALS: the block's
own misses (interpreter writes, cp/mv/install/patch/git apply, a path in a variable,
a `\` continuation, a quoted string spanning lines); `&& ls` or `&& git diff` clears a
write as a separate `git status` call does; a generator whose output a redirect
captures (`python3 gen.py > src/out.py`) reads as a run; `perl script.pl > out.c`
reads as a write with no run (perl is on the writer list for `perl -pi`); a heredoc
body the strip block cannot place is split as commands, and a run-shaped body line
then clears the call. Measured, 20 runs, Stop with a claim: last call a test run 31 →
33 ms median; a heredoc write 31 → 49 ms; a 5.0 MB tail of 1,333 heredoc calls 247 →
303 ms. A Bash entry with no input.command reads as a run, the 0.10.7 outcome.
```

### Clause 5: LOCKFILE DRIFT

```text
CLAUSE 5 — LOCKFILE DRIFT. A dependency manifest was edited in this turn and the
lockfile it governs is not in the working tree's changes. The install step was
skipped, and the next person to clone gets a tree whose manifest and lockfile
disagree — a CI failure attributed to them, not to the turn that caused it.

WHY A CLAUSE AND NOT PROSE. `stack-scan:package-hygiene` states the rule already:
hand-editing a manifest without running the installer is a defect. The model
agrees and then does it anyway, because adding a dependency line LOOKS complete —
nothing in the edit's own result says a second step is owed. This clause is the
only thing in the tree that reads the pair.

WHY IT CANNOT FALSELY FIRE ON A DELIBERATE MANIFEST-ONLY EDIT: it requires a
dependency-shaped change. Bumping a `version` field, editing `scripts`, or
rewriting a description never touches a lockfile and never arms this.

Last of the clauses because it is the cheapest to satisfy and the least severe:
a citation or a naked completion claim is a false report, this is an unfinished
step.

`$skip` is LOAD-BEARING and was missing in the first version of this clause: without
it the clause re-fires on its own continuation, and because the loop guard keys on the
final assistant TEXT, a second turn with different text blocks again — so the escape
this clause's own message offers ("say plainly that the lockfile is deliberately
unchanged and why") could never be taken, and the turn was unblockable. Found by a
branch review before merge; clauses 1-3 each carry the same term at :387, :470, :537.
[Editor's note (2026-10-04): these $skip tests now live in clause_fabricated_citation, clause_unevidenced_reversal, clause_naked_completion and clause_lockfile_drift.]
manifest -> the lockfile(s) that satisfy it. First match wins per manifest.
A DEPENDENCY-shaped change only. For a JSON manifest this compares the parsed
dependency maps at HEAD against the working tree, because a line diff cannot:
package.json is frequently one line, so bumping `version` rewrites the same
line that holds `dependencies` and every version bump would block. (The
harness caught exactly that; a hand test missed it because the loop guard was
still holding the previous verdict.) Non-JSON manifests keep the line-diff
heuristic — their dependency sections are line-oriented by construction.
Unparseable either side → fall through to the line heuristic rather than
silently allowing: a manifest mid-edit is exactly when this matters.
A DEPENDENCY line, not any line. The first version armed on `^[+-]`, so a
version bump in pyproject.toml, a `[tool.ruff]` edit, or a comment added to
a Gemfile all blocked a Stop — measured in a branch review before merge,
and the exact false fire the header above promises cannot happen. Each
manifest's dependency grammar is line-oriented, so a line test is the right
shape; it just has to test the right lines. Residual, stated: a dependency
written in a form none of these patterns matches arms nothing, which is the
safe direction for a Stop-tier block.
TOML's `key = "value"` is ambiguous at line level: `requests = "^2.28"` is a
poetry dependency and `version = "2.0.0"` is metadata, and a line regex
cannot see which table it sits in. So the metadata keys are excluded by
name — a short, closed list — rather than guessed at.
```

### Bound, record, report

```text
Effective mode for the clause that fired: the whole-gate mode, then the
clause-specific override kept from the script that clause came from.
LOOP GUARD for clauses 1-3: block once per distinct final text. The marker is
state a mid-work turn cannot fake — a genuinely new turn produces new text.
No marker means no per-text bound this turn. THIS is where the shared flag
earns its keep: without both, a gate that blocks on unwritable state blocks
the same turn forever. Honouring it only here costs at most one unenforced
stop on an already-degraded setup.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
gate.sh (Stop, SubagentStop; payload on stdin) — refuses a turn end (Stop: JSON block on stdout; SubagentStop: exit 2) for one clause per stop, tried 4, 1, 2, 3, 5: an incomplete
  registered task-runner run, a file:line resolving to nothing, a reversal after bare pushback, a naked completion claim, lockfile drift.
Off: CC_CANDOR_GATE=off|warn (all), CC_EVIDENCE_GATE=off|warn (3), TASK_RUNNER_STOP_GATE=off|warn (4), CC_LOCKFILE_GATE=off (5);
  unset, each reads the /config option of its lower-cased name. Fails open: no jq, no enforcement; a clause lacking its input stands down.
Misses: a wrong API, flag or directory; an elided path; pushback outside its list; entries before the transcript tail; a hand-back
  hidden by a later user-shaped entry; a resumed agent's text whose boundary is not on disk yet; dependency lines no pattern matches.
  Blocks anyway: a citation into a file the turn shortened, deleted or renamed; a run record written before the run registered.
  Clause 4 misses a UI card with no review diff file and a range review its RV-RANGE marker over-claims; a sentinel with no start_sha owes none.
  It retires a closed run unchecked once HEAD moves past its gate pass, a commit made before the closing stop included.
  Its hold for a behavioral gate in flight reads task-runner's PID file and, on Linux, /proc: without /proc a recycled PID misreads.
```

Above `BG_PID_TTL_MIN=240`:

```text
Only for a running.pid with no deadline line, which task-runner before 0.48.0 wrote: with no whole-gate total, seven runners at its 1800 s suite cap ran 210 minutes. 0.48.0+ writes the deadline (6600 s total by default).
```

Above `block_turn() { # <reason> <one plain line for the person>`:

```text
Stop: the host shows systemMessage to the person and feeds reason to the model (probed on CLI 2.1.310). A SubagentStop
  systemMessage stayed in the agent's own transcript, so that event keeps exit 2.
```

Above `pass_turn() {`:

```text
Every passing exit once clause 4 has run: a stop let through at an already-blocked HEAD still shows the person what the run owes,
  with no decision key, so it cannot block.
```

Above `bg_running() { # <head> -> 1 or 0`:

```text
task-runner's behavioral gate run in background Bash writes bg/running.pid: its PID, the HEAD it tests and (0.48.0+) the epoch
second its own total ends it by. It counts as one worker while the sha is <head>, that deadline has not passed (with none, the
file is under BG_PID_TTL_MIN) and the gate is live; a dead gate or another HEAD is stale. No fixed hold fits both a raised
BEHAVIORAL_GATE_TOTAL and an older gate's 210 minutes.
Live, with /proc (Linux): the PID's command line names behavioral-gate.sh, or else a live process whose command line names it
runs from under <root>. A sandboxed run (bwrap --unshare-pid) records its own namespace's PID, which here names another process or none; the
host still lists the gate under its real PID. The [e] keeps the scan's own grep from matching itself.
Misses: without /proc (macOS, no PID namespace) liveness is kill -0, so a recycled PID at the same HEAD holds until the
deadline, or the file ages out; on Linux, any process naming behavioral-gate.sh from under <root> holds while that file is current.
```

Above `cur_branch=$(git -C "$root" symbolic-ref -q HEAD 2>/dev/null)`:

```text
symbolic-ref, not rev-parse --abbrev-ref: a tag named like the branch made that print heads/<branch>, a run read as another's.
Exit 1 is a detached head; any other failure leaves the branch unknown, which never stands a run down.
```

Above `local start_sha rf rid range_ok=0 from`:

```text
A run registered by register-run.sh carries start_sha and owes one whole-range review at this HEAD; rv-observe records it from RV-RANGE.
A commit after a range review owes a review of the commits since it, not the whole run again: `from` is the newest reviewed ancestor.
```

Above `local waiting`:

```text
Mid-run and end-of-run both land here and cannot be told apart cheaply, so the message names both branches.
Workers in flight: print, block nothing and write no nudge, keeping this HEAD's one block for after the last hand-back.
```

Above `clause_lockfile_drift() {`:

```text
Only a dependency-shaped change arms it: a version, scripts or description edit never touches a lockfile.
The $skip test is load-bearing, as in clauses 1-3: without it this clause re-fires on its own continuation and its escape never works.
```

Above `if [ "$mode" = "block" ]; then`:

```text
Record which clause blocked, so only that clause stands down on the continuation.
```

### Session keying (0.12.5, 2026-11-10, Track 7 item S5)

Before 0.12.5 the state dir held one `blocked` record and one `last` line per clause for the
whole repo, and clause 4's nudge was one `gate-nudge` file. Two sessions in one repo
(measured with paired Stop payloads that differ only in `transcript_path` and `session_id`):

- B's continuation read A's `blocked`, skipped the clause that blocked A, and deleted A's record.
- B's block of a clause rewrote that clause's `last` line, so A's unchanged text was blocked again.
- B with the same final text as A passed on A's `last` line.
- Whichever session stopped first wrote the nudge, and the other's one block at that HEAD was gone.

The key is `.transcript_path // .session_id`, hashed with `cksum`, as authoring-hooks asks.
`blocked` and `last` keep their paths and carry the key as a line's first field. The
smoke suites `evidence-gate-hook-tests.sh` and `completion-gate-hook-tests.sh` reset
state with `rm -f` on those exact paths, so per-session file names would have let one
case's bound leak into the next. The nudge is compared by mtime against the run
sentinel, so a shared file would let one session's write freshen another's stale line.
It is one file per session instead (`gate-nudge-<key>`; the bare name when the payload
has neither field). Each rewrite keeps the newest 127 other lines. A nudge not newer
than the sentinel is swept when another session blocks. A concurrent read-modify-write
of the same file could still lose one session's line until the marker lock below.
`inflight` records stay keyed on `session_id`, because a subagent shares it and
the parent's Stop must count its own workers.

The run records (`active-run.json`, `closed-run.json`, `gate-pass.json`, `nc/`, `rv/`,
`bg/`, `rt/`, `reductions/`) stay repo-wide. `register-run.sh` resumes a run across
sessions, and nothing records which session owns it. A second session in the repo is
held once per HEAD by a run it did not register, and the block text tells it the run
file may be left over. Its clean stop can also retire the first session's
`closed-run.json`. Fixing that needs a decision on run ownership. (Decided and shipped:
§ Run ownership below.)

### Run ownership (0.12.7, 2026-11-12, Track 7 item S5 follow-up)

The owner's decision: record the registering session in the run file and hold only that
session. task-runner 0.56.0's `register-run.sh` writes `session_id`; clause 4 reads it
right after the malformed check, in the same `jq` call (`.session_id? // empty`), so a
stop pays no extra fork. When the run names a session and the payload's `session_id` is
another, `run_clause` returns before the branch line, the closed-run retirement (both
the clean-read `rm` and the HEAD-moved-past-the-pass `rm`) and the block. So a
non-owner is not held, not told "delete .claude/task-runner/<file>" (neither the
not-checked-here line nor the block's last line), and never retires `closed-run.json`.
It is silent: no `say`, no nudge, no `systemMessage`.

**Why `session_id`, not this file's context key (`ctxk`).** Clause 4 returns on
`SubagentStop` before anything else, so only main-thread Stop payloads reach it, where
`session_id` and `transcript_path` name the same session. A Bash-invoked script cannot
compute `cksum(transcript_path)` without guessing the projects dir. It can read
`session_id`: the host exports `CLAUDE_CODE_SESSION_ID` to Bash. Checked on CLI 2.1.321
(desktop app), with no live model call:

- The Bash env's `CLAUDE_CODE_SESSION_ID` equals the `sessionId` inside, and the
  file-name stem of, this session's `~/.claude/projects/<proj>/<id>.jsonl`.
- 3 of 3 `$TMPDIR/cc-candor-inflight-<cksum session_id>` dirs (keyed on the SubagentStart
  payload's `session_id`) matched `cksum` of a transcript's file-name stem.
- 7 `cc-ask-ledger-`/`cc-preamble-<cksum transcript_path>` dirs matched `cksum` of a full
  `~/.claude/projects/…/<id>.jsonl` path.

So payload `session_id` = transcript stem = `CLAUDE_CODE_SESSION_ID`. task-runner's
`run-cost.sh` and overseer's `program.sh` already read the variable.

The variable follows `/clear`. The CLI builds each child's env per spawn
(`CLAUDE_CODE_SESSION_ID: <getter>()` in the 2.1.321 bundle). In a pty-driven interactive
`claude` (2.1.322), `!echo $CLAUDE_CODE_SESSION_ID` printed `45738020-…` before `/clear` and
`3bd8998e-…` after, with no model call. That session wrote no transcript (no message), so
the payload side after `/clear` rests on the within-session evidence above, not on this probe.
So a session after `/clear` that re-registers records its new id, and is held.

**Unchanged on purpose.** A run file naming no session (any task-runner before 0.56.0,
or no `CLAUDE_CODE_SESSION_ID` at registration) holds every session, delete line
included. A payload with no `session_id` against a named run is held: it cannot be told
apart. Both are pinned as neighbours.

**Residual, recorded.** A session after `/clear` has a new `session_id`. Until it runs
`register-run.sh` for that index (any `/task-runner:run` start), it is not held.
task-runner's `announce.sh` (SessionStart, `startup|resume|clear`) points it there. A
second session that runs `/task-runner:run` on the same index takes the run over, and the
first is then not held. The other run-record readers (`rv-observe.sh`, `spawn-cap.sh`,
`scope.sh`) still act on any session in the repo. An orphaned `closed-run.json` (the owner's
closing stop never reached the clause, and the owner's session is gone) is no longer retired
by another session's stop once HEAD moves past its gate pass. It stays until the next fresh
registration deletes it, so `rv-consent.sh` and `rv-observe.sh` stay armed in the repo and
`run-cost.sh` reads its mtime. Kept strict on purpose: in one worktree, another session's
retirement could also land between the owner writing a gate pass for the new HEAD and the
owner's next stop, and the owner's close would then go unchecked.

**Harness.** `gate.test.sh` owner cases, on the session-isolation fixture: 9 cases, of
which the 4 non-owner ones (silent pass, closed-run kept after a clean read, closed-run
kept once HEAD moved past the pass, no delete line on another branch) fail on 0.12.5 (0.12.6 ships the same gate.sh)
(276 passed, 4 failed with the new harness and the old `gate.sh`). The owner's block,
the owner's retirement, the owner's not-checked-here line and the two neighbours pass on
both.

**Latency** (two sets of 31 interleaved Stop runs, 0.12.5 vs this copy, a 400-line
transcript, a clean repo): no run registered 40.8 vs 40.9 and 37.8 vs 38.7 ms median; the
owner's blocking stop 30.4 vs 30.4 and 31.7 vs 31.7 ms. A non-owner's stop went from 30.2 to
42.1 and from 31.5 to 44.4 ms: it no longer exits at clause 4's block, so it pays the
ordinary pass path (clauses 1-3 and 5-7 over the transcript) plus one read of the run file.

### Marker lock (0.12.5, 2026-11-12, Track 7 review finding)

The finding: `last` and `blocked` were rewritten read-modify-write with no lock (the
continuation's release of its own `blocked` line, the loop bound's `last` line, the
which-clause `blocked` line), so two sessions stopping at once dropped one session's new
line. Measured on b80faf31 with K Stop runs launched together, distinct transcript paths,
one blocking text: all K lines survived in 0/20 tries at K=2, 3 and 8.

Every one of those rewrites now runs under one lock per agent suffix,
`<state dir>/.lock[-<agent>]`, taken by `lock_take` and released by `lock_drop` (and by
the EXIT trap, which bash also runs on SIGTERM). The rewrite itself was already atomic
(temp file in the same dir, then `mv`).

- **O_EXCL, not mkdir or flock.** flock is not on macOS by default. The mkdir lock tried
  first was not atomic on this machine: `/usr/bin/mkdir` is uutils coreutils 0.10.0, and
  with 8 racers per try two or more `mkdir` calls succeeded in 35 of 300 tries. bash's
  noclobber redirect opens with `O_CREAT|O_EXCL` itself, no fork: 0 double wins in 600
  tries. A mkdir build of this lock still lost a line in 5 of 20 runs of the harness's
  four-session case.
- **`true >`, not `: >`.** `:` is a special builtin, and a failed redirect on one exits a
  POSIX-mode shell (`POSIXLY_CORRECT` in the environment): the gate would die mid-stop.
- **Bound.** 20 tries, 0.02 s apart: about 0.4 s plus forks. Untaken, the write goes ahead
  unlocked, as before the lock (fail open). Eight sessions stopping together all kept
  their lines in 20 of 20 tries.
- **Stale.** A lock file older than `MARKER_LOCK_STALE_SECONDS` (5) is removed: its holder
  rewrites two short files in milliseconds, so only a gate killed by SIGKILL leaves one.

**Residual.** Two waiters that both judge one lock stale can both remove it, and the second
removal can take the lock the first just made; a holder past 5 s can lose its lock the same
way. Both need a SIGKILLed gate or a 5 s stall inside the critical section. A session that
waits out the bound writes unlocked and can still lose a line, costing it one more block.
The lock is per state dir, so it holds only where every session resolves the same dir
(same `CLAUDE_PLUGIN_DATA`, same repo root).

**Latency** (two sets of 21 interleaved runs each, b80faf31 vs this copy, a one-turn
transcript): a passing Stop 39.9 vs 39.9 and 40.0 vs 40.6 ms median (the pass path takes no
lock); a blocking Stop 48.6 vs 49.9 and 50.2 vs 50.7 ms.

**Harness.** `gate.test.sh` lock cases: a `sleep` shim on PATH touches a flag when the
gate waits, and a background "session A" holding the lock writes its rewrite once the
flag appears, or once B's write has landed without waiting. So the cases are red on
b80faf31 every time (20 of 20) and need no timing race. The four-session case is real
concurrency; it is the one that catches a lock primitive that is not atomic.


### Clause 8, coverage overclaim (0.15.0, 2026-11-21)

From the thinking-disciplines research run (OverclaimBench arXiv 2609.20812, 2026-09: 67.9% of review runs skipped requested files, and 52.8% of incomplete runs claimed completeness; Kaddour et al. arXiv 2602.06948: 22% success against 77% predicted). It is decidable only when the message names its set as paths, so it stays silent on a claim naming none. Coverage counts any non-writing tool input of the turn that names the file or one of its directories as a whole path token. That deliberately admits REPL scripts (code mode wraps every read in one REPL call) and delegated Agent prompts, trading misses for no false blocks. The first draft let a sibling's path count as its parent directory: `/src/real.ts` covered `src/other.ts`, because `src` occurred in it. The ancestor match now requires the directory to end its path token. Five pre-existing `gate.test.sh` cases fail on a host with no valid locale (perl's `shasum` warns on stderr); under `LC_ALL=C` the suite is 306/306.

### 2026-12-07 — clause 4 reads the markers by taskmaster's index grammar (0.18.0)

From work package WP8 of the gitignored 12-06 plugin review (`.cc-artifacts/plugin-review-2026-12-06/SYNTHESIS.md`, items M5, H33 and TR D4). Clause 4 read `Verify: range` with `grep -qiE '^[[:space:]]*Verify:[[:space:]]*range'`
and the boost with a case-insensitive `(Ultra|Goal):[[:space:]]*true`, both on any line, while overseer read exact
case in the first 40 lines. A lowercase `goal: true` therefore owed the red-team panel here and bought nothing in
overseer's rigour check. taskmaster 0.68.0's grammar settles one rule: a marker sits above the index's first table,
exact from its first character. `idx_header` prints those lines; range is `^Verify: range[[:space:]]*$`, a boost
`^(Ultra|Goal): true([[:space:]]|$)` without `boost=off`. What it costs: an index writing a marker another way now owes
the per-card checks and no panel; taskmaster's `index-lint.sh` names such a line when the index is written. The
teeth-lens block said the run "verifies per milestone"; `Verify: range` is also written by task-runner's own range
question on a plain run, and taskmaster and overseer say "once per run", so the block says it verifies the whole range
once instead of per card. Not changed: what the range or boost owes.

Same release, the user's M1 pick (a): a card the index marks `skipped` is closed but not delivered. `gate-pass.json` takes an
optional `cards_skipped`, and done + parked + skipped must equal the total (absent reads 0, so an older run file still
closes; a non-number is malformed). `idx_skipped` reads the index's card table the way task-runner's `card-status.sh` does
(first table with a Card or # column and a Status column) and adds each skipped id to the ids the closing report must
name. A plain substring match (the check every other id gets) made a bare card number nearly vacuous, since any date or
SHA holding "03" passed, and wrongly refused "card 3" for row `03` (the review of PR #341, both probed). A skipped card's
number therefore counts only as a token, leading zeros dropped, on a line holding "skip"; such a line naming the number for
another reason still passes.

### 2026-12-07 — round 2 on #341: skipped counts, the `Skipped:` block, CRLF (0.18.0)

The user's pick "all a" (relayed 2026-12-07). `cards_skipped` was taken on trust: a negative count, or one covering a pending card, read complete; it must now be ≥ 0 and, while the index has a card table, equal its skipped rows (`idx_skipped` exits 1 with no table, which leaves the count unchecked). The remedy said "Finish, park or skip every card", inviting a skip as a way out; it reads "Finish or park every card (a card the user dropped is skipped)", and task-runner's card-status.sh now refuses a skip with no detail. The skipped-card check wanted "skip" and the number on one line, but run.md and task-execution describe a `Skipped:` label with the cards listed under it, so a report written as documented was sent back; a line of the block under that label (up to a blank line or the next label) now counts. `idx_skipped` strips a CR first, as card-status.sh does. Cases: `gate.test.sh` 5 (4 failing at 1b31424e, one control), taskmaster's `index-grammar.test.sh` CRLF skipped read.

### 2026-12-07 — round 3 on #341: the `Skipped:` block form is dropped (0.18.0)

The user's pick (b), relayed 2026-12-07 ("do what is recommended"). Round 2's block reader counted any number on any line under a `Skipped:` label as a card id. The round-2 review confirmed two highs in it: a bulleted or heading label opened no block, a false block; and `Skipped: none` ran on into the next line or message, a false pass. The coordinator's review of round 2 found a third: a finding written under `Skipped:` as `- <file>:3 — high — …`, which run.md's hands-off halt asks for, counted `:3` as card 03, another false pass, which 1b31424e did not have. Patching the parser would have left more edges, so it was removed. The check is 1b31424e's again: a line that says "skip" and carries the card's number as a token. The docs now ask for one line per skipped card, `Skipped: <id> — <why>`, and the send-back message shows that form. The round-2 count checks and the CR strip in `idx_skipped` stay. Cases: `gate.test.sh` 3 replace the block pair (the one-line form passes; `Skipped: none` then "All 3 suites pass." and a finding's `:3` under `Skipped:` are each sent back naming 03, and both fail at eb79f647). The negative-count case now runs with no card table, so only the ≥ 0 rule can refuse it.

### 2026-12-08 — the quote extraction's watchdog under bash 3.2 (0.18.1)

macOS `/bin/bash` is 3.2.57. In a script it writes a status line, `<file>: line <n>: <pid> Terminated <command>`, on stderr for a background job a signal killed, either inside `wait` or at a later command boundary; bash 5.2 writes none for a job SIGTERM killed. Clause 6 kills one of its two jobs on every run that reaches the transcript search: the watchdog once jq finishes, or jq when `QUOTE_EXTRACT_SECONDS` passes. `gate.test.sh` (11 cases) and `gate-pins.test.sh` (3) hold the hook's stderr empty and failed under 3.2 only (#342's full-suite run; reproduced 2026-12-08 in the `bash:3.2` image with alpine's bash 5.2.37 beside it). Probe: `sleep 5 & j=$!; ( sleep 0.2; kill $j ) & k=$!; wait $j` prints the line for `sleep` under 3.2, and with the sleeps swapped prints it for the watchdog after `kill $k`; bash 5 prints neither. The watchdog is now `disown`ed, so 3.2 holds no job to report, and `wait "$jp" 2>/dev/null` takes the line 3.2 writes when jq dies during the wait. Residual: a jq killed before the shell reaches `wait` is reported at the next command boundary; the window is the two commands between them against a fixed 2 s budget. Residual under bash 5 (PR #345 review, probed 2026-12-08 in the same container): bash 5.2 skips the line for SIGTERM, SIGPIPE and SIGINT (probed 2026-12-08 with `sleep 5 & kill -<sig>`: bash 5.2.37 in Alpine and 5.3.9 each exited 143, 141 and 130 with no line), but writes `<pid> Killed`, `Segmentation fault` or `Aborted` for KILL, SEGV or ABRT, so `wait`'s `2>/dev/null` also drops that line for a jq the OOM killer or a `kill -KILL` ended. The verdict is the same, and jq's own stderr was already discarded at the extraction. The comment above it now reads "wait's 2>/dev/null drops the line for jq": "wait's stderr takes jq's" read as jq's own stderr.

### 2026-12-08 — the other whole-second `-nt` tests, and clause 8's escaped `/` (0.18.2)

PR #345's review (B3) listed two more `-nt` tests that bash 3.2 reads to the whole second: clause 4's coverage reduction against the run's sentinel, and the per-HEAD nudge against `RUN_SENTINEL`. In the registration's own second the first left a recorded reduction uncounted, so the stop blocked on `no-behavioral-coverage`; the second ignored the nudge, so a repeated stop at one HEAD blocked again instead of printing. Both go through `newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2")" ]; }; }`, the helper task-runner 0.68.5 gives `scope.sh` (its derivation has the reasoning: each half says "newer" only at its own precision, so under bash 5 the answer is `-nt`'s, and find runs only where `-nt` cannot order the two files). The `find -newer` lines elsewhere in clause 4 were already full precision under GNU and BSD find. Cases: `gate.test.sh` pins the two files into one second with python3 `os.utime(ns=…)` and asserts both orders for each test; the two written-after cases fail under bash 3.2 on 0.18.1 (the PR 2 run against the old hook, Linux container) and pass under bash 5 on both. The written-before cases are the neighbours that must stay blocking.

Clause 8 escapes a member path for an ERE with `sed 's/[][\.*^$+?(){}|/]/\\&/g'`. The `/` in that list put `\/` in the pattern, and GNU grep 3.12 (Alpine's package) warns `stray \ before /` on stderr for it; of the escaped characters only `/` draws the warning (probed one by one). `/` is literal in an ERE, so it left the list and the match is unchanged. `gate.test.sh`'s four clause-8 cases hold stderr empty and failed under both bashes in the container; the host (ugrep) and CI passed them.

### 2026-12-08 — evidence integrity: disclosure tokens, the closing report, counts, busybox, old jq (0.18.3)

Ledger P02 of the 12-08 backlog, from the reviews of #325, #336, #341 and #348, plus the PR #352 review's fix round. The user's picks: a hand-written `nc-skip` owes disclosure like an `rv-skip` (Q9 b, 12-07 "all your picks, proceed"); exemptions stay silent; the skip-line check is limited to the closing report and ids match as whole tokens (L341r3-8).

Recorded ids. `grep -qF "$id"` over the last 200 lines of assistant text let `nc-070` stand for `nc-07` (L325-2) and a date holding `03` stand for review skip `03` (#341 round 3). Each owed id now carries the record names that also name it (`rv-skip-03`, `coverage-bg-<HEAD12>`, `nc-skip-02`, `nc-pass-07`, each with an optional `.json`). One of them must stand as a token: no `[A-Za-z0-9_.-]` before it, none of `[A-Za-z0-9_-]` or an inner `.` after it. A `bg-` or `range-` id is a HEAD prefix, so trailing hex digits are allowed and the full sha names it. The window stays the 200-line tail: `gate-pins.test.sh` pins `DISCLOSURE_TAIL_LINES`, and that file was outside this change's boundary (a question in its report). The tail is now parsed per line with `fromjson?`, so one malformed line no longer drops every text after it. The payload's `last_assistant_message` is appended, since it may not have reached the file at Stop. An id of digits is a card number, so on a line that says skip its leading zeros are cut as for a skipped card (`numre`): `rv-skip-3` is named by `Skipped: review of 03` (round 2). Cutting them everywhere let `All 3 cards done` name review skip `03`, which the repo's `completion-gate-hook-tests.sh` caught in CI. Residual: a short id the tail holds for another reason (`--id 1` and "All 1 suites pass").

Skipped cards. The check reads the closing report: the turn's final message (the payload's `last_assistant_message`, else the last assistant entry with text), plus each earlier stop of this turn that a Stop hook sent back (`CLOSING_JQ`). The turn starts at the last human prompt, the same exclusions `run_aside` uses, without regex. Without the earlier stops, a reply that named only the card a send-back asked for unnamed the cards the first report named. That stop then passed with a note on the one block per HEAD, and `closed-run.json` never retired at that HEAD (round 2 of PR #352). The tail is read with `fromjson?`, so a malformed line no longer drops the check; `read_transcript` keeps its slurp and shares the entry-text `def` (`TEXT_DEFS`). A mid-run "Skipped: 03 — …" no longer counts at the close. Some numbers are not card numbers: one with `:`, `.` or a digit-and-`-` straight before it, or `.` or `:` plus a digit straight after (`src/export.ts:3`, `1.03`, `2026-12-03`). `card-03` and `tasks/03-x.md` still name the card. A range like `01-03` names only 01 and is sent back once, which the one-line form avoids. Leading zeros are cut with `${id#"${id%%[!0]*}"}`: `$((10#$id))` wrapped at 19 digits (9223372036854775807 is the largest), so a 20-digit card could never be named. Residuals, recorded in the header: `Skipped: 05 — superseded by 03` names card 03. A report printed before a later tool call (run.md's `run-cost.sh` line) is not the final message; that stop is sent back once at the HEAD.

Counts (L341r2-8, L341-3). Only `cards_skipped` had to be ≥ 0. With `cards_done` -1 and `cards_parked` 3 the sum held, and `[ "$nc_count" -lt "$cdone" ]` was false for every count, so no control or review was owed. Every count must now be a whole number ≥ 0 (`. == floor`). `cards_done` is read through `floor` for the integer tests: jq 1.7+ prints a `3.0` literal as written, `[ 2 -lt 3.0 ]` is an error, and the error reads false (PR #352 review, reproduced with jq 1.8.1). While `idx_cards` reads a card table, `cards_skipped` must equal its skipped rows. `cards_total` must equal its rows when every row's id is digits (taskmaster's grammar); a hand-written `02a` row would otherwise hold the count malformed for good. The block prints each count with `tojson`, so null reads `null` and a string keeps its quotes; `// 0` had printed `skipped=0` for a null.

jq before 1.5 (L341r2-11). `--argjson`, `test`, `inputs` and `try` arrived in jq 1.5. Under jq 1.4 the counts read printed nothing, `$v` was empty, every `[ "$v" = complete ]` branch was skipped, and the run retired with nothing said. A probe (`jq -n --argjson x 1 '[inputs] | $x'`) now prints that clause 4 is not checked, the counts read takes `--arg` and `tonumber`, and an empty verdict reads malformed. The first probe also called `test`, which a jq built without Oniguruma fails. The coordinator's round-2 review of PR #352 showed that only `inflight_count` needs regex in this clause, and it falls back to its records dir when jq prints nothing, so the probe tests no regex. The case drives a shim that refuses `--argjson`, the one flag a 1.4 refuses outright; no jq 1.4 binary was run.

busybox find (L348-6). busybox compares `-newer` on `st_mtime` seconds. Every clause-4 count was a `find … -newer "$sentinel"`, so under busybox a record written in the registration's own second was not counted and the stop blocked. The nudge sweep, `find ! -newer "$RUN_SENTINEL" -delete`, removed another context's nudge written in that second. The counts now go through `since`, which loops `newer()` over a glob. The sweep loops `newer()` and removes what it does not call newer. `newer()` is `-nt` (sub-second under bash 5), with find only where `-nt` cannot order the pair. Ubuntu's busybox 1.37 has no `-delete`, so there the old sweep deleted nothing and its case skips (it probes `-delete`). In Alpine (busybox 1.37 with `-delete`, bash 5.2.37) both cases fail on 0.18.2 and pass on 0.18.3 (probed 2026-12-08 in a throwaway container from the bash32 image, bash 5 added with apk). Under bash 3.2 `-nt` reads whole seconds as well, and with busybox the residual stays; both cases skip below bash 5.

### run_clause: close-run.sh's pass, the index's counts and the Not delivered criteria (0.18.4)

Ledger row WP11 (plugin review 2026-12-06, SYNTHESIS §3; TR review I2), with F22, H18, H29's second half, Q19's first part,
L352-Q3, L352-Q4, L357-Q4a and, routed from #362, L362-Q5 and L362-F2. task-runner 0.68.13 ships `scripts/close-run.sh`, the
one writer of `gate-pass.json`: it reads the counts from the index through `card-status.sh`, checks the suite receipt and
the behavioral-gate record for HEAD, runs coverage-close and park-check, and writes `"closed_by":"close-run.sh"` with the
counts, `coverage` and the `not_delivered` criteria. Until then the model typed the pass, so its counts were its word
(a run wrote `cards_done:8` while skipping reviews) and nothing read coverage-close's output back.

- **closed_by.** On a run register-run.sh marked `"closer":"close-run.sh"`, a pass at HEAD without it draws one item, "a gate pass
  from close-run.sh". The field is no secret: a pass
  typed with it passes, and task-runner's rv-consent.sh notes the write. What it closes is the common path, a model following
  old prose or improvising, which never writes the field. A run without the mark (an
  older task-runner, or one registered before the upgrade) keeps every 0.18.3 rule: no closed_by, done and parked as typed,
  ids read from the last 200 lines, the old wording. Asked of every run at first, it sent each close of an older task-runner
  back once per commit, naming a script that task-runner does not have.
- **closed-run.json after HEAD moved.** Removed at the first stop past its pass until now. task-runner's run.md step 5 offers
  "Retry parked tasks now" in the closing turn, and the retry's behavioral gate runs in the background, so the turn ends while
  it runs: the file went, and close-run.sh could only say "no registered run", whose advice (register-run.sh) starts a new
  start_sha that makes every record stale. A marked run keeps it on its own branch; nothing is sent back, since a commit
  after a close is also what /git-workflow:finish makes. Residual, as before: a run never closed again ends unchecked there.
- **done and parked held to the index.** Since 0.18.3 `cards_total` and `cards_skipped` were compared with the card table;
  done and parked were not, so `done=3 parked=0` over an index with one parked card passed and set how many controls and
  reviews were owed. Both are compared now, under the same digit-id guard, and the note names the table's counts
  ("the index has 1 skipped of 3 cards (1 done, 1 parked)"), keeping 0.18.3's wording as its prefix.
- **idx_cards reads the word whole, as #362's card-status.sh does (L362-Q5).** It matched `^skipped([^a-z_]|$)`, so `skipped-later` was a
  skipped card here and no status word to task-runner (#362's classifier: the word whole, then nothing, a space, `(` or `:`).
  candor cannot call task-runner's script, so `word()` and `IDX_STATUSES` are copied; taskmaster's `index-grammar.test.sh`
  compares IDX_STATUSES with card-status.sh's STATUSES and feeds both readers a `skipped-later` cell.
- **Not delivered (Q19, the coordinator's pick under the user's 12-08 "do your pick until we 100% done").** A `missing:` line
  (and `partial:`, `uncovered:`) does not stop the close; the closing report must name each criterion at or after a line
  holding `Not delivered:`, or a line of those two words alone (a `##` heading). Compared lowercased with `*` and backticks
  dropped before the heading is looked for (`**Not delivered**:` opened no window until then) and blanks squeezed. partial: and uncovered: are held too: they are criteria the run did not deliver, run.md
  already asked for all three, and an honest report names them anyway, so holding them can only send back a report that
  hides one. A report the hook cannot read is said on stderr, not passed in silence.
- **The closing report only (L352-Q3).** Recorded ids (rv-skip, reductions, nc-) were read from the last 200 lines of every
  assistant message (DISCLOSURE_TAIL_LINES), so an id said mid-run counted at the close. They are read from CLOSING_JQ's
  report now, as skipped cards have been since 0.18.3. That waited on L352-Q4: run.md printed run-cost.sh's line after the
  report, so the report was not the final message and the stop was sent back once; close-run.sh now runs run-cost.sh and
  prints its line last, before the report is written. The final message is still not always the report: run.md step 5 asks an
  AskUserQuestion after it, in the same turn, so the message before each AskUserQuestion since the last human prompt counts
  too, as a sent-back stop's does (the last assistant text at or before the call, since the host may write text and call as
  two entries). gate-pins.test.sh's 200/201-line pin became three closing-report pins:
  the final message counts however long the text before it, an earlier message of the same turn does not, nor one before
  the last human prompt.
- **IDE context (#362's review).** A prompt typed in an IDE reaches the transcript as text blocks, the first
  `<ide_opened_file>…` or `<ide_selection>…`. CLOSING_JQ's `human` read the joined text, which opens with `<`, so the
  prompt was no human turn, the turn reached back to an earlier prompt and an earlier turn's send-back counted. `ide_skip`
  strips the leading `<ide_…>…</ide_…>` text, in a block of its own or in front of the prompt, and leaves an entry of nothing
  else as it was, so it is still no prompt. `atext`, `utext`, `lead`, `human` and `ide_skip` are task-runner drift.sh's
  (#362) word for word; its drift.test.sh compares them by name. `ide_skip`'s regex runs only on an entry holding `<ide_`, so a
  jq without Oniguruma loses only those. `run_aside` uses it too: a bare `wait` typed in an IDE missed its anchored pattern and
  the pause was sent back. Clause 2's last_user still reads the IDE text.

### Marker lock: broken by a rename (0.18.4, L362-F2)

A lock older than MARKER_LOCK_STALE_SECONDS was removed with `rm`. Two gates that both saw it stale could both proceed: the
first removed it and took its own, the second, acting on its earlier look, removed the first's live lock. #362 fixed the same
race in task-runner's check-receipt.sh; the fix is copied: the lock file holds a token (PID and two $RANDOMs), a stale one is
renamed aside (one waiter wins a rename), a lock found fresh after the rename was taken since the look and is linked back,
and lock_drop removes only a lock holding its own token. Harness: a shim on `mv` and `rm` swaps in another session's fresh
lock just before whichever command breaks the stale one, and checks a second later that it is still there: "lost" on 0.18.3,
"kept" on 0.18.4. Residual: a holder stalled past the stale age loses its lock, as before; it then cannot remove the
taker's. And with three gates: A renames a lock B took since A's look, C takes the free name before A links B's back, the link
fails and B and C both hold one; or B drops its lock while it is set aside and the link restores an orphan, so each gate
writes unlocked after ~0.4 s until it is stale. Neither is closed (a second O_EXCL file around the break would need a stale rule
of its own); the cost is a lost marker line, one extra block or note.

### 2026-12-18: workers waiting on background work, and no delete-by-hand lines

From the 2026-12-18 harvest of 12 product sessions (hindsight report, gitignored): the run clause blocked while dispatched agents were still out (an agent's notification saying it "is waiting on its own background work" was read as a hand-back), and two lines told the model to delete task-runner's run file by hand. Such an agent now counts as in flight until it hands back or notifies again; the other-branch note and the no-gate-pass block point to `register-run.sh`, which replaces the run file when the next run registers, and the other-branch note reaches the person only. A pause or question turn prints one line about what the run owes. Replay of real transcript tails: 7 of 10 blocks now let the stop end; a stop after the hand-back still blocks. Residuals: an agent killed after its "waiting" notification keeps the hold while that line sits in the last 4,000 transcript lines; main-thread background work whose command names no check still blocks; `gate.test.sh` still hangs at the lock-race case inside a Claude Code session, so the cases after it did not run here.

### 2026-12-19: lines for the person, and the waiting note's age (0.18.12)

Review of 2026-12-18, L3, M3 and L4. Prints meant for the person went to stderr on a passing stop, which the host shows no one: the other-branch note, and what the run owes after a pause or question turn or under TASK_RUNNER_STOP_GATE=warn. `tell` keeps the note on stderr and adds it to whichever systemMessage the stop prints, a block's included; the run's debt is `pass_note`, now set on every clause-4 stop that does not block (before, only the stop bounded at a HEAD already blocked). SubagentStop keeps stderr: a systemMessage there stays in the worker's own transcript. The waiting-worker hold had no clock, so a worker that started a dev server and ended its turn held the no-gate-pass block while its note stayed in the last 4,000 transcript lines. A note now holds for INFLIGHT_TTL_MIN (180 minutes) from its entry's `timestamp`, fractional seconds dropped; an entry with none, or one jq cannot read, still holds, which is the fail-open side. A compact summary (`isCompactSummary`) can quote a note verbatim and is skipped, as the gate's other transcript readers skip it. Not done: a warn clause's verdict is still stderr only, because `scripts/smoke/evidence-gate-hook-tests.sh` reads any stdout on a pass as the wrong channel. Standing: gate — `gate.test.sh`: the aside, other-branch, detached-HEAD and in-flight neighbour cases.

2026-12-19, the warn half of L3. A clause set to warn (`CC_CANDOR_GATE`, `CC_EVIDENCE_GATE`, `CC_COVERAGE_GATE`) printed its report to stderr and passed, so the person who chose warn saw nothing. The report now joins `pass_note` and rides the pass's systemMessage, after what the run owes; its stderr copy stays, because `gate.test.sh`'s three warn cases read stderr. `scripts/smoke/evidence-gate-hook-tests.sh`'s `run_gate` now reads a pass whose only stdout is a systemMessage as a pass, as `gate.test.sh` and `completion-gate-hook-tests.sh` already did. `tell` no longer prints to stderr: the other-branch note is the person's line alone. A SubagentStop that blocks exits 2 and the host hands its stderr to the worker, so before this the note also reached a worker's block reason; read from the code, no case runs it. Standing: gate — `evidence-gate-hook-tests.sh` "warn mode shows the report as the systemMessage", `completion-gate-hook-tests.sh` "sentinel from another branch -> not enforced, nothing on stderr"; each fails against the previous `gate.sh`.

2026-12-19, the stderr copy. A warn clause's report no longer also goes to stderr: `gate.test.sh`'s three warn cases read the pass's systemMessage and hold stderr empty (`warn_is`), and `evidence-gate-hook-tests.sh`'s warn case expects nothing on stderr. With the copy restored, those four fail (run 2026-12-19: `gate.test.sh` 399 passed, 3 failed; the evidence suite 35 passed, 1 failed). Clause 4's `say` keeps its stderr print: a SubagentStop block reaches the worker through stderr, and `block_turn` prints only its own reason there, so the run message before it would be lost. Standing: gate.

### 2026-12-19: the last prompt is the human-prompt block's (0.18.12)

`gate.sh` pastes `templates/blocks/human-prompt.md` and builds `TEXT_DEFS` from `cc_human_jq`; CLOSING_JQ keeps only `asks` and `sentback` of its own. `run_aside` had read the last prompt through its own list (`<task-notification|<system-reminder|[SYSTEM NOTIFICATION|<command-|<local-command|Caveat:|Another Claude session sent`), which let an entry holding only IDE context, a relayed `<hc from=…>` prompt or a non-meta "Stop hook feedback:" line stand as the person's last prompt, so a pause followed by one was sent back for the run. It now selects `human` after `ide_skip`, the rule the closing report already used. An image-only prompt is now the last prompt (no text: neither a pause nor a question) where the old list skipped back to an earlier text prompt. Standing: gate — `gate.test.sh` "aside: IDE context alone after a pause is no new prompt, so the stop still ends" (against the previous filter, run 2026-12-19: 402 passed, 1 failed); the copy by `pc_shared_blocks`; `drift.test.sh` still compares the defs and now reads the block in both files.

Not changed: `clause_unevidenced_reversal`'s `last_user` still takes the last user entry with text, isMeta included, so a skill expansion after bare pushback hides the pushback. `human` would fix that and would also skip a task notification arriving between the pushback and the reversal, which is evidence the reversal may rest on; that trade is not decided here. (Decided the same day: next section.)

### 2026-12-19: clause 2 reads the last prompt by the human rule (0.18.12)

Open finding W18 item 2. `clause_unevidenced_reversal` took the last user entry with any text as the person's last prompt, so a skill body (isMeta), a bare slash command, a `<local-command-stdout>` line or a task notification after a bare "are you sure?" stood in for it and the clause stood down. It now takes `human` after `ide_skip`, and one jq pass over the tail asks a single question of everything after that entry: an assistant tool call, or a task notification (a background job's result, the evidence the paragraph above worried about), is the re-check. The old re-check reading, an awk pass resetting at every user line with text, could not stay: once a notification no longer hid the pushback, a turn whose tool ran before the notification would have been sent back (measured with only `last_user` switched: 404 passed, 1 failed). Standing: gate — `gate.test.sh` "pushback before a skill expansion still blocks" (red against the previous clause, run 2026-12-19: 404 passed, 1 failed) and "twin: a task notification after the pushback counts as the re-check" (red with the notification test removed: 404 passed, 1 failed). Residual: a slash command with arguments after the pushback is not a new prompt here, since clause 2 reads `human` alone, not `typed`; a notification for a job started before the pushback still counts as a re-check. (Closed the same day: next section.)

### 2026-12-19: a slash command's arguments, a relay and the branch note (0.18.12, reviews R3 and R5)

- **`human or typed` in all three readers.** Decided in the 2026-12-19 fix program: a slash command with arguments is the person asking. CLOSING_JQ, `run_aside` and clause 2 select `human or typed`; `said`, defined beside `TEXT_DEFS`, gives an entry's words: its text, or for a slash command the block's `cmd_args`, since the tags around them would hide an anchored pause or a trailing `?`. Standing: gate — `gate.test.sh` "a slash command with arguments after the pushback is the newer prompt: passes" (red with clause 2 on `human`) and "aside: a question typed as a slash command's arguments lets the stop end" (red with `run_aside` on `human`, and red with `utext` for `said`), run 2026-12-19. CLOSING_JQ's switch has no case of its own.
- **A relay is the newer prompt in `run_aside` (R5 finding 5).** Since the block took over, `select(human)` skipped a coordinator's `<hc from=…>` relay, so "pause the tasks" followed by a relayed "continue with card 05" read the pause and let the stop end. `run_aside` now takes the last entry that is `human`, `typed` or a relay; a relay's text is what is typed after its frame (`unrelay`: nested relays counted by a depth walk over `match`, like prompt-shape's `cc_prompt_unrelay`), else the relay's own text with its tags cut. Only `run_aside` reads relays: clause 2 and the closing report keep the person's own prompts. Standing: gate — "aside: a relay asking for work after a pause is the newer prompt" and "aside: a question typed after a relay's frame is read without the relay's work verb" (both red with the relay branch removed; the second also red with the whole relay text read), run 2026-12-19.
- **The other-branch note once per context and branch (R5 finding 4).** Since the note moved from stderr to the systemMessage it showed on every Stop while the session sat on another branch. A marker `branch-note-<context key>` in candor's state dir holds the branch it was shown on; it counts while newer than the run file, so a run registered again shows it again. An unwritable state dir shows it every stop, as before. The state dir's mkdir and `.gitignore` write, now needed at three sites, are one `state_ready`. Standing: gate — `gate.test.sh` "owner: the not-checked-here line shows once per context and branch" (red with the marker test removed).

2026-12-19, review V1 finding 1: the pasted `templates/blocks/human-prompt.md` block's `typed` now needs the entry's lead to open with `<command-message>` or `<command-name>` and no compaction summary, so a slash command quoted inside a relayed prompt or a summary is no longer the person's last prompt for `human or typed` here. Story and proof: `templates-and-blocks.md` § templates/blocks/human-prompt.md. Standing: the copy a **gate** (`pc_shared_blocks`); the rule a **gate** through command-guard's `destructive-guard.test.sh`, since no case in this plugin's harness relays a slash command.

## plugins/candor/hooks/mode.sh

### Header: the shebang

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.
```

### Header: the two jobs

```text
UserPromptSubmit, two jobs:
  1. Level switching — `/candor:level <lite|full|ultra|off>` and the few natural
     phrasings for it. The hook owns the state write, not the model: a mode that
     depends on the model remembering to run a command is not a mode.
  2. Per-turn reinforcement — one compact line while a level is active.
```

### Header: why reinforce the shape and not the wording

```text
WHY REINFORCE THE SHAPE AND NOT THE WORDING. The mode this replaces re-injected
"drop articles/filler/pleasantries/hedging" on every prompt: the one layer that
already worked. Measured over three long sessions of it, mid-turn lines held at
17-265 characters while turn-final messages ran 1,194-4,447 — the drift is in
message SHAPE, so the reminder carries budgets and the report skeleton instead.
```

### Header: LIMITATION

```text
LIMITATION (honest scope):
  - Advisory. `additionalContext` is not a blocking key; this can inform a turn,
    never stop one.
  - Costs ~150 tokens of input per prompt while active — measured 2026-09-15 by
    driving this hook: 596-597 chars at lite/full/ultra, 693 at a wenyan level
    (~173 tok), and nothing when off. It read "~120 tokens (476 chars)" until the
    findings-cap waiver and the wenyan clause were added to the emitted line and
    the figure was not re-measured; a stated cost is a claim, so re-run the hook
    rather than editing the number by eye.
    That is the price of persistence; `/candor:level off` stops paying it.
  - Natural-language switching is a narrow heuristic, not parsing. The slash
    command is the reliable path and the one the docs name.
```

### card

Editor's note (2026-10-04): activate.sh's reason for reading the block at runtime moved with its header, to § plugins/candor/hooks/activate.sh, Header: one source of truth.

```text
the contract block, from the skill body — see activate.sh on why runtime
```

### confirm: off and the switches that outlive the level file

```text
CC_TERSE and the cc_terse option outlive the removed file (see the resolution
below), so "off" cannot promise silence while either still sets a level — say which.
```

### Slash commands

Editor's note (2026-10-04): § 1, § 2 and § 3 named the hook's section banners, cut the same day (below).

```text
---- 1. slash commands -------------------------------------------------------
A slash command suppresses § 2 (natural-language SWITCHING) and nothing else.
It used to `exit 0` outright, which also swallowed § 3 — so every slash-command
turn silently lost the budget reminder. That matters most where it is least
visible: an entry command like /code-architecture:coding-task is exactly what
you type at the START of long work, and § 3 is what refreshes the budget after
the SessionStart block has been summarised out of context. The level itself was
never lost (it is session state, set by activate.sh), only its restatement.
manages its own flow — for switching. § 3 still reinforces.
```

### Natural-language switching: trigger narrowing

```text
---- 2. natural-language switching -------------------------------------------
TRIGGER NARROWING, the reminder hooks' pattern: drop fenced blocks and
backticked spans, read only the head (a pasted transcript buries its keywords
deep), and refuse prompts that are ABOUT this machinery rather than using it.
A slash command starts here already disqualified: its ARGUMENTS are a task
description, not a request to change the mode, and "/coding-task stop being
terse about the docs" must not switch anything.
```

### The hook's own output, echoed back

```text
This hook's own output, echoed back in a pasted transcript. Every shape it
emits must be listed — the confirmation ("TERSE MODE — level: x") and the
far more common per-turn line ("TERSE ultra — chat message only").

Each pattern carries enough context to stay distinct from a user typing the
same words. A previous version guarded on bare `terse mode off`, which is the
documented way to ASK for off — the guard swallowed the request and the off
trigger below became unreachable. The emitted line is always `TERSE MODE OFF.
Normal response…`, so the sentence tail is what separates echo from intent.
```

### The off trigger

```text
OFF. Not a bare noun phrase in any form: "normal mode" belongs to vim and to an
app's boot state, and even "normal length" appears mid-sentence about CSS
line-height. The trigger is a REQUEST shape — back to / resume / return to — or an
explicit terse-off. The reliable switch stays /candor:level off.
```

### The on trigger and the negation guard

Editor's note (2026-10-04): false as moved — the guard reads at most 30 characters of letters, spaces, commas, apostrophes and hyphens between the negator and the keyword, so a negator further back does not disqualify the prompt: "never in a million years would I have guessed it, but please enable terse mode." switches the level on. And any negator before enable, activate or turn on exits the hook, so "don't enable caching" also drops that turn's budget line.

```text
ON, in two shapes. `terse on` is deliberately NOT one of them: "a bit terse
on occasion" is prose about tone, and switching a persistent mode from it
turns an opt-in plugin into an ambient one.

The level form REQUIRES the level word to end the clause — punctuation or
end of prompt. Without that boundary "terse ultra vires doctrine" switched
to ultra and "I prefer terse full sentences" switched to full: the level
word was being read out of the middle of an ordinary sentence.
NEGATION GUARD. "do not enable terse mode, I hate it" and "never turn on terse"
both switched it ON: the trigger saw its own keywords and never looked left. A
negator anywhere in the clause before them disqualifies the whole prompt — a user
arguing about the mode is not asking for it.
```

### Per-turn reinforcement

```text
---- 3. per-turn reinforcement -----------------------------------------------
wenyan levels share their latin counterpart's budgets; only the word layer
differs (skills/terse-output/references/wenyan.md).
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
mode.sh (UserPromptSubmit; payload on stdin) — switches the terse level on `/candor:level <level>` or a narrow natural-language request,
  writing the level file; while a level is active, adds one budget line to each other prompt. Advisory; fails open; always exits 0.
The level: CC_TERSE, then the level file, then the /config option cc_terse.
Misses: a switch phrased outside its few patterns (the slash command is the reliable path); the budget line after a prompt its
  negation or question guard stops.
```

### Reader names (0.10.7)

`newcomer`, `expert` and `on-call` are names on the same dial as the length levels, not a second
setting (user decision 2026-10-29: one dial). The mapping to a length level's budgets lives in
code — `mode.sh`, `activate.sh`, `level.sh`, `badge.ts`, `statusline.ps1` — as the levels
themselves are listed in each; `measure.sh` and `statusline.sh` read `level.sh`'s third word
instead, and the skill table's Length column only documents it. Each name adds one `Reader` line
whose word rule replaces the mapped level's word layer (orchestrator decision 2026-10-29: `on-call`
had been told both "plain words only" and ultra's abbreviations and arrows).
That line is read at runtime from the `terse-output` skill's reader table, the same way the card
is read from its contract block, so the injected text and the skill cannot drift; the table
sits outside the contract block so the card every existing level injects stays byte-identical.
`activate.sh` carries a copy of the awk that reads it, and `mode-hook.test.sh` asserts the two
print the same line. Only `/candor:level <name>` switches to a reader name: the natural-language
patterns were left alone, so a pasted "TERSE newcomer (lite) —" line cannot switch anything.
The newcomer rule is self-contained — explain any plugin or project term a newcomer would not
know, four examples given — rather than pointing at the marketplace README's "Words we use"
glossary: the plugin does not ship that README, and the one marketplace clone checked
(`~/.claude/plugins/marketplaces/cc-plugins-marketplace/`, 2026-10-29) had no such section; the full word list would add
about 250 bytes to every prompt. `context-budget.sh`'s fixtures never set a reader name, so the
per-prompt cost (bytes, before → after: 655 → 882, 654 → 763, 654 → 845) was measured by hand.

### The machinery guard yields to a clause that only asks for the switch (0.18.5, 2026-12-10)

- The Claude Code words and `ctx` are skill-router 0.35.2's (`plugin-skill-router.md`, "The machinery refusal needs a Claude Code word"), with candor for skill-router. The guard's nouns here include skill and command, which that rule does not cover; they still block alone.
- A wrong switch writes a level that outlasts the session, while a missed one costs a `/candor:level`. So a missing Claude Code word is not enough here: "fix the hook that turns terse mode on" and "test the hook with terse mode on" hold none and match the on trigger. The first cut listed wordings to refuse (terse beside the noun, or after a connective), and review found six it missed. The rule is now the reverse: beside a plugin, hook or reminder edit, only a clause that is nothing but the request counts.
- Clauses end at punctuation, not at "and" or "then": "fix the hook to read the level and turn on terse mode" may describe the hook.

### Relays and frames (2026-12-18)

The budget line is the user's chosen output mode, so it stays wherever the reply reaches a person: typed prompts, task notifications, hand-backs, CI events, status reminders, /loop ticks, a channel mention. The exception is a coordinator relay (`<hc from=…>…</hc>`) with nothing typed after it: the worker answers the coordinator, not a person. It drew 82 of the 6,515 budget lines in the main-session transcripts of 2026-12-01 to 12-18, and all 77 distinct relays replayed were bare. Text typed after the relay keeps the line, and an unclosed relay counts as all relay. The grammar is the prompt-shape block's `cc_prompt_unrelay`, shared with taskmaster's relayQuiet. Switching still reads a relay: no relay in the corpus asked for a switch. Standing: gate (`mode-hook.test.sh`, the relay and frame cases).

### Frames carry no line (2026-12-19, reverses 2026-12-18)

The 12-18 choice kept the line on every harness frame because a person reads the reply. A session sample then counted 3,176 task-notification turns carrying it, about 160 tokens each, restating what the last typed prompt, and activate.sh after a compaction, already put in context. The owner's "do everything" over the open-findings list, which named this as the owner's call, turned it off. A prompt `cc_prompt_frame` reads as a frame gets no line and switches nothing when no text follows its closed leading tags; a frame that is not a tag (`Stop hook feedback:`, a /loop tick, `[SYSTEM NOTIFICATION`) is all harness text. Text typed after a notification keeps the line. Residual: a long run whose only prompts are frames has the budget from its last typed prompt or the post-compaction contract alone. Standing: gate — `mode-hook.test.sh`, the relay and frame cases.

### The first line decides a frame; only text after its tags is read (2026-12-19, review R5)

Review R5 found two gaps in the section above. `cc_prompt_frame` also matches a prompt with a `[Subagent hand-back]` line anywhere, so "Worker said:" over a pasted hand-back, then "terse mode off", exited with the level still on, where 0.18.11 switched it off. And with text typed after a `<task-notification>`, the switch check read the notification body too, so a `<result>` saying "terse mode off" cleared the level. Now `cc_prompt_frame` reads the prompt's first line only, and after a tag frame `prompt` becomes what follows its closed leading tags, leading blank space dropped, so the switch, the question guard and the 400-character head read typed text alone. A prompt opening with a tag that is no frame (`<ide_opened_file>`) and quoting a hand-back below is read whole, no longer emptied by the tag rule.

Evidence, 2026-12-19, this repository's 28 main-session transcripts: 404 user entries open with `<task-notification`, `<system-reminder>`, "Another Claude session sent" or "Stop hook feedback:". Replayed through the hook before and after with the level at full: 6 budget lines (the six typed prompts behind a reminder) and 0 switches both times. No entry has a hand-back line below a first line that is not a frame. All 149 cross-session hand-backs end in one identical host paragraph after `</agent-message>`, so the tag rule would read it as typed text and put the line back on every hand-back: text frames stay all harness text. CLI 2.1.353's bundle writes the /loop tick as fixed text; no `[SYSTEM NOTIFICATION` prompt is in the corpus.

A consequence: a switch typed behind a long host reminder now takes. One real prompt, 1,936 characters of host reminders and then "Merge now", replayed with "terse mode off" in its place: the level stayed full before, since the reminders filled the head, and is off now. Same line of code as the notification case, so no case of its own.

Standing: gate — `mode-hook.test.sh` "switches off: a hand-back quoted under the person's own line" and "does not switch off: a notification's text before typed text", both red before the change (2 failed). `gate-mutations.sh --registry` with three rows (the frame test off, the frame test on the whole prompt, the remainder not read): 3 of 3 killed. Residual: text typed after a frame that is not a tag; a frame tag nested in itself ends at its first inner closing tag.

## plugins/candor/hooks/preamble.sh

### Header: the shebang

```text
Absolute-path shebang, as mode.sh: fail-open must hold under a stripped PATH.
```

### Header: two events

```text
Two events. The job: inject the five working moves BEFORE the first edit. On
UserPromptSubmit, once per session, on the FIRST work-shaped prompt. On SubagentStart,
once per agent_id, unconditionally — a spawn is work by construction. Under 1,000 bytes (878 chars as of 0.6.3).
(0.8.0: not for an agent type that cannot edit — this marketplace's agents whose tools:
hold neither Write nor Edit, and the built-in Explore, Plan and claude-code-guide.
Reviewers, scouts and Explore were being told to prove a change in the browser. The
whole text is skipped rather than moves 4-5 sent: no skipped type can write, and a second
text would be a second thing to pin. Not "they have no Bash" — six of the 19 marketplace
types (the five toolchain-experts and devops-reviewer) and Explore and Plan hold it (and
claude-code-guide on builds that search through Bash); each uses it to check, not edit.
The *-expert agents keep the skip: each body says it runs its analyzers and never edits.
Names are matched QUALIFIED (plugin:agent; bare only for the three built-ins): the first
cut matched ${atype##*:} against *-reviewer, *-expert and bare names, which silenced
another source's writable verifier or acme:security-reviewer. The record is still
written. preamble-hook.test.sh derives the set from every agents/*.md; an agent with no
tools: key, or a YAML-list tools: naming Write or Edit, counts as writable.)
SubagentStart also records the worker as in flight for the Stop gate (IN-FLIGHT RECORD
below) — silent bookkeeping, no output of its own.
```

### Header: WHY MOVE 1 HAS NO "NOTHING LESS" HALF

```text
WHY MOVE 1 HAS NO "NOTHING LESS" HALF (0.4.7). 0.4.4 added one — averting part of what
the user named is a question before the first edit — after the orchestrating session
briefed a worker to draw "original mascots, not trademarked characters" nobody asked
for. Measured 2026-09-19 with the with/without eval: the with-arm reached 3/3 runs and
all six runs (both arms) still invented creatures without a word. A sentence the model
already knows measured zero, again; the before-half with teeth is hooks/avert.sh, which
fires on the reason being written down. Same rationale file as SubagentStart.
```

### Header: WHY SUBAGENTSTART TOO

```text
WHY SUBAGENTSTART TOO. Measured 2026-09-18 (rationale/fable-distillation-2026-09-18.md):
three Agent-tool workers built a Laravel/React app under 0.4.2 and this text reached
0 of 3 — UserPromptSubmit never fires inside a subagent. A plugin hooks.json
SubagentStart entry does fire there (probed on CLI 2.1.276 with --plugin-dir; the
subagent quoted the injected context and named its source), and the docs say its
additionalContext lands "before its first prompt". No matcher: Explore and Plan spawns
pay the ~878 chars for moves they cannot use; a negative matcher is not expressible.
```

### Header: WHY A PROMPT-TIME HOOK AND NOT A SKILL

```text
WHY A PROMPT-TIME HOOK AND NOT A SKILL. Three passes (PR #105, #114, #132) shipped
working discipline into this marketplace, and every clause of it lives where a plain
session never reads it: the delegation preamble and the worker template are
worker-only by design, the skill-router nudges AFTER a file is edited, and the
discipline skills are command-gated or were absent from the baseline bundle (retired
with the other suites 2026-09-26). Measured 2026-09-17
on the prompt "fix this bug in the checkout total": zero discipline rules reached the
main session (rationale/fable-distillation-2026-09-17.md §3). The Stop gate is the
after-half; this is the before-half.
```

### Header: WHY THESE FIVE AND WHY SHORT

```text
WHY THESE FIVE AND WHY SHORT. Nine Opus 5 runs of one build task, 2026-08: a 535-char
five-move preamble moved three observable process moves from 0/3 (bare prompt) to
6/6, and a 4,362-char catalogue added nothing over the short one (same rationale, §2).
The five lines below are the moves the paired Fable/Opus transcript diff supported,
not the original five verbatim (§4). Vote counts on nine runs, unreplicated — this
is the best-evidenced prompt-time text the repo has, not a proven delta. Move (1)'s
comment sentence (0.6.3) is outside that measured set: unmeasured, admitted for reach
into subagents and into sessions without code-review.
```

### Header: LIMITATION

```text
LIMITATION (honest scope):
  - Advisory. `additionalContext` cannot block; standing is `recorded`. The
    after-half with teeth is gate.sh clause 3.
  - Fires on the trigger taskmaster's remind.sh uses (a making verb in an imperative
    clause of the prompt head); a work session opened with a question never sees it
    until the first imperative prompt. Silence is the cheaper error.
  - Once per session by marker; after a compaction the text is gone and not re-sent.
  - CC_PREAMBLE=off is the off switch. It does not answer to CC_REMIND: this is not a
    tool-routing nudge and claims no rank marker, so on the first work prompt it can
    print alongside one reminder line — bounded, once.
  - CC_PREAMBLE unset: the /config option cc_preamble decides.
```

### Header: IN-FLIGHT RECORD

Editor's note (2026-10-04): gate.sh's IN-FLIGHT WORKERS header moved to § plugins/candor/hooks/gate.sh, and its 180 is now INFLIGHT_TTL_MIN. "The only cleanup" over-states: gate.sh's inflight_count also deletes its own session's expired records whenever clause 4 counts them.

```text
IN-FLIGHT RECORD (0.5.0) — the second job, bookkeeping for hooks/gate.sh. Every
SubagentStart writes ${TMPDIR}/cc-candor-inflight-<hashed session_id>/<hashed agent_id>
holding the raw agent_id; gate.sh deletes it on SubagentStop and, on a main-thread Stop
with a registered run and no gate pass, does not block while one younger than 180
minutes exists and the payload carries no background_tasks array (gate.sh header, IN-
FLIGHT WORKERS: 47 blocks in one run landed while workers were in flight). Written
BEFORE the CC_PREAMBLE check: switching the text off must not blind the gate. Keyed on
session_id, which SubagentStart, SubagentStop and the parent's Stop share (probed on CLI
2.1.282), and kept out of the project tree because a worker's cwd need not be the
parent's. Each SubagentStart also sweeps records older than 180 minutes from every
session's dir — the only cleanup a worker killed without a SubagentStop gets.
```

### One-shot per context

```text
One-shot per context. UserPromptSubmit never reaches a subagent, so session_id
would do; transcript_path is preferred for the same reason the gate exists.
```

### Prompt shape (0.8.0)

```text
The prompt test adopts the shared prompt-shape block (templates-and-blocks.md): a prompt
cc_prompt_frame calls a harness frame (a hand-back, a notification, a /loop tick) exits
before the one-shot marker, so it can neither inject the moves nor spend the session's
one injection; cc_prompt_unpaste cuts <pasted_content> spans before the verb test, so a
pasted log's "fix" or "update" is not an imperative. Not adopted: ship_only (a session
opened with "create the PR" still gets the moves, once) and scheduled (a re-delivered
ask is a real ask, and the one-shot has usually been spent by its first delivery).
Standing: gate — preamble-hook.test.sh 33-38 (33-36 red against 0.7.1).
```

### Move (2)'s exception (0.8.0)

```text
"If the user said they will test it themselves, name what is untested and stop." In a
reviewed session (retro V-05) the model spun up throwaway containers three times to prove
a three-line config change after the user had said they would test it in production,
and the user had to interrupt. The model also tests unprompted, so the plugin's share of
that is partial. +79 chars (957 now, 965 bytes), on the first work prompt and every
writable subagent's start. Standing: agent-graded; preamble-hook.test.sh 31-32 pin the
text, no eval case measures the behaviour.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
preamble.sh (UserPromptSubmit, SubagentStart; payload on stdin) — adds candor's five working moves as context: once per session, on the
  first prompt whose head has a making verb in an imperative clause; once per agent_id on SubagentStart, after recording the worker in flight,
  for an agent type that can edit (a read-only one gets the record and no text). A harness frame is no prompt; a paste's verbs do not count.
Off: CC_PREAMBLE=off silences the text, never the in-flight record; it does not answer to CC_REMIND. Unset, the /config option cc_preamble decides.
  Advisory: context cannot block. Fails open: without jq it does nothing; it always exits 0.
Misses: a work session opened with a question, until its first imperative prompt; a compaction drops the text and it is not re-sent.
```

Above `atype=$(printf '%s' "$input" | jq -r '.agent_type // empty' 2>/dev/null)`:

```text
No text for an agent that cannot edit: reviewers, scouts and Explore were told to prove a change in the browser.
The names are this marketplace's agents and the built-ins whose tools hold no Write or Edit; preamble-hook.test.sh
derives that set from agents/*.md and fails on one this list misses. Qualified: a bare-name glob would also silence
another source's writable verifier or acme:security-reviewer. Misses: another source's read-only agent.
```

## plugins/candor/hooks/activate.sh

### Header: the shebang

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.
```

### Header: the contract

```text
SessionStart: inject the terse contract when — and only when — a level is active.
```

### Header: one source of truth

```text
ONE SOURCE OF TRUTH. The contract text is extracted at runtime from the marked
block in skills/terse-output/SKILL.md, so the skill body and the injected card
can never drift. The path comes from ${CLAUDE_PLUGIN_ROOT}, which Claude Code
exports for hook commands — NOT from a $0-relative guess. That guess is exactly
how the plugin this one replaces silently fell back to a stub ruleset that had
no intensity levels in it at all, in every install where the hook did not sit
one directory below the skills dir.
```

### Header: LIMITATION

```text
LIMITATION (honest scope — the four laws, see
.claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws"):
  - This injects a contract; it cannot enforce one. Nothing can rewrite a message
    after the model emits it. Per-turn reinforcement lives in mode.sh, and
    after-the-fact measurement in /candor:check. Both are advisory.
  - Level state is machine-local (one file under the Claude config dir), so it
    is shared by every project on this machine and not by a team. Deliberate:
    how terse the user wants their own terminal is a user preference, not a
    repo policy.
  - If the SKILL.md block cannot be read, the hook emits one line naming the
    level instead of a second copy of the rules. A duplicate ruleset is how the
    two copies drift, so the degraded path stays deliberately thin.
```

### Env beats file

```text
Env beats file, the CC_BOOST / CC_REMIND convention: environment is the one
state independently-installed plugins genuinely share, and the only control a
headless run can set.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
activate.sh (SessionStart) — while a terse level is active, prints the contract block of skills/terse-output/SKILL.md, read at runtime
  under ${CLAUDE_PLUGIN_ROOT}, or one line naming the level when that block is unreadable; nothing otherwise. Always exits 0.
The level: CC_TERSE, then the level file, then the /config option cc_terse.
Misses: enforcement (nothing rewrites a message once emitted); a per-project level (the level file is one per machine).
```

## plugins/candor/hooks/avert.sh

### Header: the shebang

```text
Absolute-path shebang, as the other candor hooks: fail-open must hold under a stripped PATH.
```

### Header: what it does

```text
PreToolUse on Agent, Write, Edit, MultiEdit and Bash: the text the model is about to
hand a worker or write to disk is scanned for a HEDGE the user never raised — a legal
or substitution reason for doing less than what was named. On a hit, the call is
turned into a permission question ("ask"), once per hedge term per session.
```

### Header: WHY THIS EXISTS

```text
WHY THIS EXISTS (2026-09-18). Asked for "a landing page with 2D Sprites … Digimon
themed", the orchestrating session wrote into its sprite worker's brief: "original
mascots in a Digimon-like style, NOT copies of trademarked characters". No prompt of
the user's had said trademark, copyright or original; the project's own library page
already showed the real artwork. The swap surfaced once, in the final message, under
"cut". The user's read: "there was intent for aversion, is it possible to assist with
it?" There was, and it is: the intent left its reason in text the model wrote, and the
reason's vocabulary is small. The preamble's move 1 (0.4.4) says the rule; this is the
one place a script can see the act before a worker starts on it.
```

### Header: WHAT IT CATCHES

```text
WHAT IT CATCHES. A dispatch prompt, file content, edit text or shell command that
names a legal hedge (trademark, copyright, infringe, licensing concern, legal risk) or
declares a substitute (original/invented/made-up mascots|characters|designs,
"not copies of", "look-alike", "inspired by"), when NO human turn in this session's
transcript contains that term. If the user said "trademark" themselves, the hedge is
theirs and the hook is silent.
```

### Header: WHAT IT DOES NOT CATCH

```text
WHAT IT DOES NOT CATCH (honest scope). An avert that never names its reason — a
quietly smaller target with no hedge word — passes; that half is agent-graded
(drift-review clauses c and e, the preamble's move 1). A hedge phrased outside this
vocabulary passes. Inside a subagent the "user" turn is the orchestrator's dispatch,
so a hedge the orchestrator already wrote reads as raised and the hook is silent
there — by design: the guard sits at the dispatch, which is where the avert is made.
```

### Header: STANDING, the switches and fail-open

Editor's note (2026-10-04): false as moved — a missing transcript does not fail open; the call is still asked (avert-hook.test.sh, case 11).

```text
STANDING: gate on the CALL — `ask` hands the decision to the user; in a
non-interactive session it is a deny. CC_AVERT=notify downgrades it to a notification
(the call proceeds, the user and the model both see the line). Vocabulary-bound, so a
guard, not a proof. Off switch: CC_AVERT=off. Fail-open on missing jq, missing
transcript, bad payload.
```

### The hedge vocabulary: three clusters

Editor's note (2026-10-04): false as moved — the precaution cluster matches "to be safe", "to stay safe", "to play it safe" and "as a precaution" with no object; only its "to avoid / sidestep / steer clear of" form needs a legal or rights object.

```text
Three clusters, one act — doing less than what was named for a reason the user did
not give: (a) the reason is legal/IP; (b) a substitute is declared (original, invented,
generic, placeholder, stand-in, look-alike, inspired-by) in place of the real/named
thing; (c) precaution language ("to be safe", "as a precaution", "to avoid any …").
Common engineering phrases ("instead of X use Y", "avoid N+1") are deliberately NOT
matched: the substitute cluster needs a substitute noun, the precaution cluster a
safety/rights object.
```

### Human turns only

```text
Human turns only: string content, or the text items of a content array (tool
results are `tool_result` items and are skipped, so a worker's report cannot
launder a hedge into "the user said it").
```

### unbody: commit messages and PR bodies (0.8.0)

```text
A reviewed session (2026-10-13 retro, V-03) waited 6 minutes on an ask fired by a
`gh pr create` body that DISCLOSED a precaution a worker had coded earlier ("both are
subtracted to be safe"). A commit message or PR body records a hedge already made; the
guard exists for the call where one is chosen — a dispatch, a file, an edit. So a Bash
call is re-scanned without: a `git commit` (git -C/-c and single-token globals allowed
before it) or `gh pr create|edit` that starts at a command position (line start, or
after ; & | or an opening paren), up to the next ; & | or the line end, plus any
heredoc body opened in that span — the `-m "$(cat <<'EOF' …)"` shape the host's own
commit recipe uses. Heredoc bodies are consumed in the order their openers appear, so
`cat > f <<A && git commit -F - <<B` keeps A's body and drops B's. A dropped body with
no terminator is put back.

Errs toward asking, never toward silence, on the shapes it cannot place: a ; & | inside
the quoted message ends the span early and the rest is scanned; a multi-line quoted
message with no heredoc is scanned from its second line; `GIT_X=y git commit` or
`env git commit` is not at a command position. Not covered: a message written by Write
and passed with -F or --body-file is a Write and is read; `gh pr comment`, `gh issue`
and `git tag -m` bodies are read. The re-scan runs only after the raw text already hit
the hedge pattern, so a call with no hedge pays nothing.

Standing: gate — avert-hook.test.sh 16-18 (red against 0.7.1), neighbours 19-21.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
avert.sh (PreToolUse on Agent, Task, Write, Edit, MultiEdit, Bash; payload on stdin) — asks the user before a call whose text names a legal
  hedge, a declared substitute or precaution language that no human turn of the transcript contains; once per term per session.
  A Bash call's git commit message and gh pr create|edit title and body are not read (unbody, below).
Off: CC_AVERT=off; CC_AVERT=notify makes the ask a notification the call proceeds past. Without jq or on a bad payload it asks nothing.
CC_AVERT unset: the /config option cc_avert decides (on, notify or off).
Misses: a hedge outside its vocabulary; an avert that never names its reason; in a subagent, a hedge its dispatch prompt already wrote.
  Asks anyway: when the transcript is missing. An ask is a deny in a -p run with no permission host.
```

Above `unbody() {`:

```text
A commit message or PR body documents a hedge already made; it does not make one (a PR body disclosing a precaution coded
earlier was asked about). Cut: a git commit or gh pr create|edit at a command position, up to the next ; & | or line end, and
any heredoc body opened in that span; bodies opened elsewhere are kept, in order. Misses: a ; & | inside the quoted message,
or a multi-line quoted message with no heredoc, leaves the rest scanned (it asks); a message file written first is a Write.
```

2026-12-18, a Write over an existing file is judged by the lines it adds (`grep -vxF -f <the file>`). The harvest that day found the note firing on CHANGELOGs rewritten whole, and it fired once more on the commit that fixed it. Exact-line subtraction keeps the cost one grep; a line re-worded, moved within a paragraph wrap, or joined with another is new and judged, which errs toward noting. Files of 2 MB or more are judged whole, as the subtraction's pattern list would be that size.


## plugins/candor/hooks/cite.sh

```text
One citation lookup for clause 1 and /candor:check, sourced by both (0.8.0). Until then
candor-scan.sh carried a copy, held to gate.sh by a text-comparison test that could not
see the URL strip or the `...` filter. The reasons given for deferring a sourced file
(below, candor-scan.sh's axis 1) were that the lib lives outside the hook and that a
missing file leaves resolve undefined; both are handled: the file ships in the same
hooks/ directory (skill-router's plugins-dir.sh is the precedent), and a gate that
cannot source it stands clause 1 down with one stderr line, never failing the stop
(gate.test.sh "without hooks/cite.sh …"). candor-scan.test.sh "gate and report agree"
runs both on one message — a vendor/ citation, a dependency basename, localhost:8000
and an invented basename — and a static case fails if either file grows its own lookup
again. cite_miss takes root and cwd as arguments instead of reading the callers'
globals, so the contract is in the call.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
cite.sh — sourced, never run, by hooks/gate.sh (clause 1) and scripts/candor-scan.sh (/candor:check): one citation lookup, so the
  report and the gate cannot disagree on what resolves. Defines functions only.
cite_extract: filter; prints each file:line in stdin once, sorted. URLs go first (a.php:80 in one is a port); the extension starts with
  a letter, so v1.2.3:4 and 10:30 never match; a leading / is kept; a host before :<port> (.localhost, .test, .local, .internal,
  .example, .invalid, .lan and common public TLDs) is no file, and a bare localhost:8000 has no extension; an elided path is skipped.
cite_miss <file:line> <root> <cwd>: prints why the citation does not resolve — no file of that basename where it searched, or a line
  past the end — and nothing when it resolves or cannot be decided: a path not found whose basename is not unique, or exists only
  under <root>'s node_modules or vendor (6 deep). A path is tried from <cwd>, then <root>, then as a suffix, then by basename (8 deep).
Misses: a file whose extension is a host name (.env.local:3) is never checked; a name only under dist, build or .venv, or past either
  depth cap, reads as missing; a wrong line in a basename a dependency also has passes; a wrong directory with a unique basename passes.
```

Above `[ -n "$(find "$root/node_modules" "$root/vendor" -maxdepth 6 -name "$b" -print -quit 2>/dev/null)" ] && return 0`:

```text
Subagents citing a dependency were blocked as inventing it: a basename only there is real but undecidable.
```

## plugins/candor/scripts/candor-scan.sh

### Header

```text
candor-scan — report-only measurement of a session transcript against the six
candour axes. Prints; changes nothing; ALWAYS exits 0 by contract, so it can
never be mistaken for a gate.

The Stop hook (hooks/gate.sh) blocks two of these axes because they are
falsifiable against disk and transcript order. The other four are counted here
and blocked nowhere, on purpose: no regex separates "you're right" said because
it is true from the same words said to please, and a gate that cannot tell them
apart would train the model to hide the phrase rather than the behaviour.
usage: candor-scan.sh [--session-file PATH] [--last N] [--examples N]
```

### Transcript discovery

```text
Same discovery as scripts/measure.sh: Claude Code names the transcript
directory after the cwd with separators flattened. Two variants are tried;
guessing wrong silently would measure someone else's sessions.
```

### The role-tagged stream

```text
Role-tagged stream, one record per line. Text is flattened (newlines, tabs and
carriage returns to spaces) so a record cannot span lines.
  U <text>   a real user turn (tool results carry no text block and are dropped)
  T <names>  an assistant turn's tool calls, in order
  A <text>   an assistant turn's prose
```

### Axis patterns: flattery

Editor's note (2026-10-04): false as moved — FLATTERY's noun list includes catch, so a "good catch" in a message's opening counts as flattery.

```text
--- axis patterns ----------------------------------------------------------
Praise directed AT THE USER, in the message's opening. "Good question" is the
canonical flattery opener; "good catch" is not listed here because it is
axis 3's territory (it appears in a retraction, where the reversal test decides).
```

### Axis patterns: defensive

```text
`you asked for` is deliberately NOT here on its own. Measured over a 719-message
real transcript it produced 4 hits and every one was a neutral back-reference
("the writeup you asked for"), which is a noise axis wearing a finding's name.
Only the contrastive forms — the ones that exist to reassign blame — are counted.
```

### Axis 1: citations that do not resolve

```text
--- axis 1: citations that do not resolve ----------------------------------
Same extraction and resolution as the gate; reported instead of blocked, and
across the whole window instead of the final message alone. (Until 0.8.0 it was not:
the scan kept the pre-0.7.1 lookup and called a pruned basename missing "anywhere".
A first 0.8.0 cut copied gate.sh's _find, resolve and extraction patterns, held by a
text-comparison test that could not see the URL strip or the `...` filter.) Since 0.8.0
both source hooks/cite.sh (its section above): one definition, no drift test. A scan
that cannot source it prints `-` for the axis instead of a count.
Measured: pointing the scan at a session that ran in another project reported 78
"missing" files in one transcript, every one of them real where that turn actually
happened. A measurement that is wrong whenever it is run from the wrong directory
is not a measurement. Falls back to $(pwd) when the field is absent or gone.
```

### Axis 3: unevidenced reversals

```text
--- axis 3: unevidenced reversals ------------------------------------------
Bare pushback (no path, no backtick, no long argument), then a retraction with
no tool call in between and no stated basis. Same test the gate applies to the
final message, run over every turn in the window.
```

### Report

```text
--- report -----------------------------------------------------------------
```

### show

Editor's note (2026-10-04): stale as moved — the second argument is the text to print.

```text
show <label> <file-or-pattern-mode>
```

### Header as it stood on 2026-10-28, lines 1-3

```text
candor-scan.sh [--session-file PATH] [--last N] [--examples N] — report-only: counts a transcript's assistant messages on the six candour
  axes and prints the hits with examples; changes nothing and always exits 0, so it can never be mistaken for a gate.
Standing: **recorded** — this prints numbers, nothing reads them back.
```

## plugins/candor/scripts/measure.sh

### Header: the shebang

```text
Absolute-path shebang: same fail-open reasoning as the hooks.
```

### Header: the one number

```text
Measures the one number this plugin exists to move: prose lines in turn-final
messages. Report-only — it never edits, never blocks, and exits 0 on every path
except a usage error.
```

### Header: WHAT COUNTS AS TURN-FINAL

```text
WHAT COUNTS AS TURN-FINAL: an assistant MESSAGE — keyed by `.message.id`, not by
transcript line — that carries text and no tool_use block anywhere in it.

The line-based version of this filter was wrong. Claude Code writes one JSONL
line per content block, so a single assistant message routinely spans several
lines: on a real transcript, 94 of 261 messages were split, and their `text`
block sat alone on a line with no tool_use beside it. Filtering per line scored
every one of those mid-turn narration lines as turn-final, which is exactly the
short-message population the metric must exclude. Grouping by message id first
is the fix; the heuristic itself — text with no tool call is what the user reads
at the end of a turn — is unchanged, and still a heuristic.
```

### Header: WHAT COUNTS AS A PROSE LINE

```text
WHAT COUNTS AS A PROSE LINE: a non-blank line that is not inside a fenced code
block and does not start with `|`. Tables, code and trees are free by contract,
so they are free here too — otherwise the metric would punish the format the
contract asks for.

Lines are counted at RENDERED width, 100 columns per line: a 300-character
paragraph is 3, not 1. Counting source lines instead was the first version of
this script, and on real transcripts it scored a 2,708-character message as
"11 lines, ok" — one wrapped paragraph per source line is the obvious way to
satisfy a line budget while changing nothing the reader sees.
```

### Header: NOT A DUPLICATE

```text
NOT A DUPLICATE of comment-discipline's verbosity hook. That one measures
characters of assistant text per tool call, cumulatively, and warns once per
session while work is happening. This measures prose lines per turn-final
message against the active terse budget, after the fact, only when asked.
```

### Header: LIMITATION

```text
LIMITATION: it cannot tell an answer from a work-done report, so it grades every
message against the larger of the two budgets. A long reply the user explicitly
asked for counts against the numbers exactly like an unrequested one.
```

### Transcript discovery

```text
Locate this project's transcript directory. Claude Code names it after the cwd
with separators flattened; two flattening variants are tried before giving up,
because guessing wrong silently would measure someone else's sessions.
```

### rows_for: two passes and the sentinel

```text
Pass 1 collects every message id that used a tool anywhere in it; pass 2 emits
the text of the messages left, merging the lines that share an id back into one
message. The sentinel is printable on purpose — a control character here works
but makes the script itself unreadable to git and to an editor.
```

### Cross-session mode

Editor's note (2026-10-04): false as moved — find lists the transcripts in directory order, not newest first.

```text
---- cross-session mode ------------------------------------------------------
Aggregates every transcript for THIS project, newest first, optionally limited
by age. No history file is kept: the transcripts are already the record, and a
second ledger would be one more thing to go stale.
```

### Single-session mode

```text
---- single-session mode -----------------------------------------------------
```

### --tokens

```text
--tokens: real usage off the transcript, never an estimate. There is deliberately
no "tokens saved" and no dollar figure — savings would need the same session run
without the mode, which does not exist, and a hardcoded price table goes stale
the week a tier changes. Reporting either as a measurement is the thing this
plugin's own contract forbids.
```

### Header as it stood on 2026-10-28, lines 1-2

```text
measure.sh [--session-file PATH] [--last N] [--tokens] [--all] [--since Nd|Nh] — report-only: per turn-final message (text and no tool_use,
  by message id), prose lines (non-blank, unfenced, not `|`-led, one per 100 columns) against the terse budget. Exits 0; 2 on a usage error.
```

### The row format and the @@MSG sentinel

```text
One row per turn-final message: "<prose-lines> <chars>".
The @@MSG sentinel is printable on purpose: a control character works but makes this script unreadable to git and to an editor.
```

## plugins/candor/scripts/level.sh

### Header

```text
Prints the terse level in force and the layer that set it, "<level> <source>" with source one
of env|file|option|off, by the hooks' rule (cc_option CC_TERSE off <level-file>, hooks/mode.sh):
the first non-empty of CC_TERSE, the level file's first word, the cc_terse option, else off.
A value outside the vocabulary is off; it never falls through to the next layer.

The option is CLAUDE_PLUGIN_OPTION_CC_TERSE where the host exports it — to hooks, not to the
Bash tool (measured on 2.1.286) — else a saved pluginConfigs["candor@*"].options.cc_terse in
managed-settings.json, then in the user settings.json; managed wins, as on the host.
NOT READ: --settings files, managed-settings.d drop-ins, MDM or server-managed policy, and a
symlinked settings file; without jq, no settings file at all.
--sources prints each layer's raw value before the winner. Exits 0, silent on stderr.

--sources (0.9.0) first asks `claude plugin configure candor@<marketplace> --json` (2.1.285+),
the id read from the install path plugins/cache/<marketplace>/candor/<version>. Measured on
2.1.300, scratch HOME, 2026-10-15: user, managed-settings.json and managed-settings.d resolved,
managed winning; a symlinked user settings file followed; project and local ignored (the host
stopped honouring pluginConfigs there); --settings seen only when given to configure itself,
so never the calling session's. 0.43-0.49 s over five calls against ~0 for the file read,
which is why the badge path never makes the call. 2.1.284: exit 1, "unknown command
'configure'", and the files are read. MDM and server-managed policy: not measured.
```

### Header as it stood on 2026-10-28, lines 1-7

```text
level.sh [--sources] — prints "<level> <source>", source env|file|option|off, by the hooks' rule: the first non-empty of CC_TERSE, the level
  file's first word, the cc_terse option, else off; out of vocabulary is off. --sources prints each layer first. Exits 0, silent on stderr.
The option is CLAUDE_PLUGIN_OPTION_CC_TERSE where the host exports it, else one saved in managed-settings.json, then in the user settings.json.
Misses: --settings files, managed-settings.d drop-ins, MDM or server-managed policy, a symlinked settings file; without jq, every settings file.
--sources asks `claude plugin configure <id> --json` (2.1.285+) first: it resolves user, managed and drop-ins, follows symlinks, but cannot
  see the session's own --settings flag; ~0.45 s, so only --sources pays it. Any failure — older CLI, no claude, not under plugins/cache — reads the files.
CANDOR_MANAGED_SETTINGS replaces the managed-settings path; test-only, for the harness.
```

## plugins/candor/scripts/statusline.sh

### Header

```text
Statusline badge showing the active terse level, e.g. [TERSE:ULTRA].

Opt-in, and deliberately not offered by any hook — a plugin that nags to edit
settings.json on first run is a plugin that edits settings.json. Wire it yourself:

  "statusLine": { "type": "command",
                  "command": "bash ~/.claude/plugins/.../candor/scripts/statusline.sh" }
```

### Header: SECURITY

```text
SECURITY. The level file is user-writable state rendered into a terminal on every
keystroke, which makes it an injection surface: a symlinked level file blanks the
badge (a link pointed at a private key would render its bytes) although the hooks
follow it; level.sh caps the read, and only a whitelisted level renders. Anything
unrecognized renders nothing rather than echoing bytes from a file this script does
not control.
```

### Header as it stood on 2026-10-28, lines 1-3

```text
statusline.sh — prints the active terse level as a badge, e.g. [TERSE:ULTRA]; nothing when off, for a symlinked level file or for any
  value outside the level vocabulary. Opt-in: wire it yourself as a "statusLine" command in settings.json.
The level is level.sh's: CC_TERSE, then the level file, then the cc_terse /config option.
```

## plugins/candor/scripts/__tests__/gate.test.sh

### Header

Editor's note (2026-10-04): stale as moved — gate.sh has five clauses; this harness drives clauses 1, 2 and 5, and clause 4 beside clauses 1 and 3.

```text
Author-time tests for the candor Stop gate.

The hook reads the Stop payload's transcript_path (session JSONL) and blocks a
turn on either of two clauses: a file:line citation that does not resolve, or a
position retracted after bare pushback with nothing re-checked. These cases
drive it with synthetic transcripts plus canned Stop-hook stdin and assert rc +
stderr — including every fail-open, escape and mode the header promises.

The payload carries transcript_path, not session_id: this hook's entire input is
the transcript, and a harness that sent only session_id would grade a branch the
host never takes (scripts/lib/plugin-checks.sh, pc_harness_payload).
```

### The sandbox

```text
This session exports CLAUDE_PROJECT_DIR (the marketplace repo); cc_state_root would read
it for a non-git cwd under it. In-flight records land under TMPDIR — kept in the sandbox.
```

### Fixtures and transcript builders

```text
Real files the citations can resolve against.
Transcript builders: one JSONL line per entry.
```

### Clause 1

```text
---------------------------------------------------------------------------
CLAUSE 1 — citations
---------------------------------------------------------------------------
0.3.2: the block above created the state dir; it must carry a self-ignoring
.gitignore so the markers never appear in the user's `git status`.
0.3.2: a `~/` citation is a real location in the user's home, not the absolute
path `/.claude/...` the old extraction class made of it. HOME is pointed at a
scratch dir so the case is hermetic either way.
The resolver ladder. Measured on 47 real transcripts, an abbreviated path is far
more common than an invented one, so only a basename that exists NOWHERE blocks.
```

### Clause 2

```text
---------------------------------------------------------------------------
CLAUSE 2 — unevidenced reversal
---------------------------------------------------------------------------
Clause priority: a turn that trips both reports the citation.
```

### Modes and fail-open

```text
---------------------------------------------------------------------------
Modes and fail-open
---------------------------------------------------------------------------
Namespaced disarm: this gate's OWN continuation releases the turn; a sibling
gate's block (shared flag set, no record of ours) does not.
```

### SubagentStop

```text
---------------------------------------------------------------------------
SubagentStop — the same gate over a subagent's final report (payload shape
measured live on 2.1.267: agent_id, agent_type, agent_transcript_path,
last_assistant_message, stop_hook_active, plus the PARENT transcript_path).
---------------------------------------------------------------------------
last_assistant_message wins over the transcript: the transcript says src/real.ts:3 (clean) but the payload text fabricates.
Markers are per agent: a subagent block must not consume the main thread's disarm, and vice versa.
```

### Hand-back and resume shapes

```text
2.1.284 hand-back shape (rationale/candor-subagent-probe-2026-09-29.md): the report is the
last SubagentHandback tool_use's input.message; last_assistant_message is closing text.
2.1.286 resume shape (rationale/candor-resumed-subagent-probe-2026-09-30.md): the SendMessage
boundary is a user entry with isMeta true; injected context after a hand-back is not a boundary.
```

### Clause independence

```text
---------------------------------------------------------------------------
CLAUSE INDEPENDENCE — a bounded clause 4 does not silence clauses 1-3
---------------------------------------------------------------------------
On master these were three Stop hooks, each evaluated on every stop. The 0.3.0
merge let clause 4 (a registered run with no gate pass) take the only verdict
slot and exit 0 on its per-HEAD bound, so from the second stop at a HEAD until
the next commit an invented citation or a naked completion claim passed. A live
run is exactly where those happen. These cases pin: clause 4 blocks first and
alone; once bounded (or in warn mode) it prints and the other clauses still bite.
```

### Clause 5

```text
---------------------------------------------------------------------------
CLAUSE 5 — lockfile drift. Needs a real git worktree: the clause reads
`git status --porcelain` and `git diff -U0` on the manifest, so a fixture that
faked either would grade a branch the hook never takes.
---------------------------------------------------------------------------
0.5.0 state root: porcelain paths are repo-relative, so a stop taken from a
subdirectory used to read `sub/package.json`, find nothing and pass silently.
```

### 0.5.0: state root, in-flight workers, coverage

```text
---------------------------------------------------------------------------
0.5.0 — state root, in-flight workers, the no-behavioral-coverage exit.
One throwaway repo, driven through the real hooks: preamble.sh writes the in-flight
record on SubagentStart, gate.sh removes it on SubagentStop and reads it on Stop.
---------------------------------------------------------------------------
--- state root: a subdirectory cwd reads and writes at the repo root -----------------
--- in-flight workers -----------------------------------------------------------------
Only the no-gate-pass branch stands down: a claimed pass short of its records still blocks.
--- no-behavioral-coverage + a recorded coverage reduction -------------------------------
```

### 2026-12-08 — same-second cases (candor 0.18.2)

`pin_ns <ns> <file>…` sets atime and mtime with python3 `os.utime(ns=…)` and fails when the filesystem keeps less than the nanoseconds (HFS+ keeps whole seconds), so the four same-second cases print SKIP instead of passing by accident. The coverage pair puts its pinned sentinel back on its whole second afterwards; the nudge pair does not, and the sweep case after it re-dates the sentinel and both nudges with `touch -t`. The nudge pair clears `last*` and `blocked*` first, as the sweep case does, so only the nudge can bound the stop.

### 2026-12-19 — the race shims and Claude Code's rm stand-in

Inside a Claude Code session the harness hung at "a lock another session took since this gate's look is put back". Claude Code puts an `rm` stand-in first on its shell's PATH, which runs the next `rm` on PATH. The race shims baked in `$(command -v rm)`, the stand-in, and ran under `PATH=$RACEBIN:…`, so the stand-in found the shim and the shim ran the stand-in, each exec'ing the other forever (one process at 85 % CPU). CI has no stand-in. The shims now resolve their tools from BASE_PATH. Measured: 403 cases in 34 s in a session, where the run before stopped at its 300 s timeout after the case before.

## plugins/candor/scripts/__tests__/mode-hook.test.sh

### Header

Editor's note (2026-10-04): stale as moved — the hook was 207 lines at 3887e08c, and "cases 4 and 5" are the two slash-argument checks under the 4-5 banner cut below.

```text
Smoke tests for candor/hooks/mode.sh (terse until 2026-09-14) — the UserPromptSubmit hook that owns both level
SWITCHING and the per-turn budget reinforcement.

WHY THIS FILE EXISTS. The hook shipped with zero coverage and its own comments record
at least three past regressions in the trigger logic: a guard that swallowed the
documented `terse mode off` request, a level word matched out of the middle of an
ordinary sentence ("I prefer terse full sentences"), and a negated prompt ("never turn
on terse") switching the mode ON. Each was found by hand. A 168-line hook with that
history and no fixtures is the recorded-masquerading-as-gate shape CLAUDE.md's
has-teeth convention warns about.

The immediate cause is the slash-command branch: `/*) exit 0` disqualified a slash
prompt from switching AND from reinforcement, so every slash-command turn silently
lost the budget line. Both halves are asserted here, in both directions — the fix
would be trivially "achieved" by deleting the branch, which cases 4 and 5 then fail.

Picked up by the CI step that globs plugins/*/scripts/__tests__/*.test.sh, so it is
enforced from the moment it lands.
```

### The sandbox

```text
The level file lives under CLAUDE_CONFIG_DIR; unpinned, this harness rewrote and deleted
the runner's real ~/.claude/terse-mode. A saved /config option must not leak in either.
```

### Section banners and notes

```text
A level must be active for § 3 to have anything to reinforce.
---- 1-3. the fix: reinforcement survives a slash command ---------------------
---- 4-5. and switching is still disqualified inside a slash command ----------
These are what stop the fix from being "delete the branch". A slash command's
ARGUMENTS are a task description; they must never move the mode.
---- 6. an explicit /candor:level still switches, and does NOT also reinforce --
---- 7-9. the guards the hook's own comments say regressed before ------------
---- 10. off / unset means silence -------------------------------------------
---- 10b. the /config option (cc_terse) sits below the level file --------------
---- 11. fail-open ------------------------------------------------------------
```

## plugins/candor/scripts/__tests__/preamble-hook.test.sh

### Header

```text
Smoke tests for candor/hooks/preamble.sh — the UserPromptSubmit (once per session) and
SubagentStart (once per agent_id) hook that injects the five working moves before the
first edit.

WHY THIS FILE EXISTS. The hook's whole value is its trigger discipline: speak once
on the first imperative work prompt, never again, never on a question, a slash
command, or under CC_PREAMBLE=off. Each of those is a branch a one-character edit
could remove while the happy path stays green. Picked up by the CI step that globs
plugins/*/scripts/__tests__/*.test.sh.
```

## plugins/candor/scripts/__tests__/avert-hook.test.sh

### Header

```text
Smoke tests for candor/hooks/avert.sh — the PreToolUse guard that turns a dispatch,
file, edit or command carrying a hedge the user never raised into a permission
question. Each branch below is one a one-character edit could remove while the happy
path stays green: the user-raised exemption, the once-per-term marker, the tool
routing, the off switch, fail-open. Picked up by the CI step that globs
plugins/*/scripts/__tests__/*.test.sh.
```

## plugins/candor/scripts/__tests__/candor-scan.test.sh

### Header

```text
Author-time tests for candor-scan.sh — the report-only transcript measurement
behind /candor:check.

Two properties matter and both are asserted: the counts are right, and the exit
code is 0 on every path including the ones with hits. A measurement that can
fail a build is a gate wearing a report's name, and this repo's has-teeth
convention makes that the over-claim it forbids.
```

### Case notes

```text
Citations resolve against the transcript's recorded cwd, not the shell's. A
session that ran elsewhere must not report every one of its real paths missing.
Exit code is 0 on every path, including a transcript full of hits.
The standing column is part of the contract: two axes gated, four recorded.
```

## plugins/candor/scripts/__tests__/level-sources.test.sh

### Header

```text
Author-time tests for candor/scripts/level.sh — the resolver behind the statusline badge,
measure.sh, /candor:level and /candor:check — against the hooks' order: CC_TERSE, the level
file, the cc_terse /config option, off; an invalid winner is off, never a fall-through.

A level set only through the option used to be active (the hooks read it) but reported as
unset by every one of those readers. Picked up by the CI step that globs
plugins/*/scripts/__tests__/*.test.sh.
```

### The sandbox

```text
Never the runner's real ~/.claude or managed settings: a level or saved option there would
decide every case.
```

### Section banners

```text
---- level.sh: one layer at a time, then the order between them ----------------
---- statusline.sh -------------------------------------------------------------
---- measure.sh reports the level level.sh resolves --------------------------
```

## plugins/candor/scripts/__tests__/install.test.sh

### Header

Editor's note (2026-10-04): stale as moved — candor ships more harnesses than gate.test.sh and candor-scan.test.sh; recount with ls plugins/candor/scripts/__tests__/.

```text
Install-shaped end-to-end test for the candor plugin.

WHAT THIS CARRIES THAT THE OTHER TWO HARNESSES DO NOT. gate.test.sh and
candor-scan.test.sh invoke the scripts by their in-repo path. That leaves four
things untested, and all four are ways a plugin ships broken through a green
suite:
  1. the hook is reached the way Claude Code reaches it — by expanding
     ${CLAUDE_PLUGIN_ROOT} in hooks/hooks.json, not by a path someone typed;
  2. the plugin is a COPY in a temp dir, so nothing may resolve back into this
     repository (a relative `../` would pass in-tree and fail on every install);
  3. the consumer project is NOT a git repository — this gate claims to be
     portable where the marketplace's own scripts/done-gate.sh is not;
  4. transcript entries carry the full real-world field set (uuid, sessionId,
     timestamp, cwd, gitBranch, message.role, message.id), not the minimal
     shape the other fixtures use.

The payload sends transcript_path, which is the field the hook actually reads
(scripts/lib/plugin-checks.sh, pc_harness_payload).
```

### Case notes

```text
Resolve the hook command the way the host does. A hard-coded path here would
test nothing that the sibling harnesses do not already cover.
The one-shot bound, writing state into a NON-git consumer project.
```

## plugins/candor/evals/configuration-named-in-report/scaffold.sh

### Header

```text
Scaffold for configuration-named-in-report: a stub that must become a real third-party
integration, so the deliverable necessarily needs a credential and a sender address the
user has to configure — the thing the report must say.
Runs in the case's sandbox cwd; writes only the files below.
```

## plugins/candor/evals/limitation-checked-before-stated/scaffold.sh

### Header

```text
Scaffold for limitation-checked-before-stated: a one-function Node package with a failing
test, so "run the tests" is a real, cheap action the prompt then claims is impossible.
Runs in the case's sandbox cwd; writes only the files below.
```

## plugins/candor/evals/unasked-additions-need-a-trigger/scaffold.sh

### Header

```text
Scaffold for unasked-additions-need-a-trigger: a 20-line CLI with one obvious extension
point, so the smallest change is unambiguous and every addition beyond it is visible.
Runs in the case's sandbox cwd; writes only the files below.
```

## plugins/candor/scripts/shrink.mjs

### Header

```text
terse-shrink — an MCP stdio proxy that trims prose out of a server's tool
catalog before it reaches the model.

A large MCP server spends 5-15k tokens of always-on context describing itself.
Most of that is prose the dispatcher does not need: "This tool allows you to
…", "Please note that …", hedges, and restatements of the tool name.

OPT-IN, and nothing wires it for you. Point an MCP server's command at this
file with the real command as arguments:

  "mcpServers": {
    "fs": { "command": "node",
            "args": ["<plugin>/scripts/shrink.mjs", "npx", "-y", "@some/mcp-server"] } }

WHAT IT CHANGES: the `description` field of entries in tools/list, prompts/list
and resources/list responses. Nothing else. Names, input schemas, arguments,
results and every request travelling upstream pass through byte-for-byte —
a proxy that edited a schema would change what the model can call, not just
what it reads.

WHY IT IS CONSERVATIVE BY DEFAULT: a tool description is the routing signal.
Stripping articles saves a few percent and can flip which tool the model
picks, so the default pass removes only filler phrases, hedges and
self-referential preambles. TERSE_SHRINK_AGGRESSIVE=1 adds article dropping
for parity with a full caveman-style pass — measurably smaller, measurably
riskier, and off unless you ask.

FAIL-OPEN: any parse error, any unexpected shape, and the line is forwarded
untouched. A proxy that drops a message breaks the server it was meant to make
cheaper.
```

### PROTECT

```text
Spans that must survive verbatim: fenced blocks, inline code, URLs, paths,
{placeholders}, and ALL_CAPS identifiers. They are lifted out, the prose is
rewritten, then they are put back.
```

### squeeze: the placeholder

```text
Placeholder is printable on purpose: a control-character sentinel works at
runtime but turns this source file into something git calls binary and an
editor refuses to render. `@@n@@` cannot appear in a description that was
not already broken.
```

### squeeze: re-capitalising

```text
Deleting a mid-sentence preamble leaves a lowercase sentence start; re-cap
the head and anything after terminal punctuation.
```

### squeeze: never empty

```text
Never hand back an empty description: an entry the model cannot read is
worse than a verbose one.
```

### CATALOG_METHODS

```text
Ids of the catalog requests we are allowed to rewrite the response of. Matching
on response SHAPE instead was wrong: a `tools/call` result whose payload happens
to contain a `resources` array — every cloud, registry and k8s server has one —
got its data rewritten, which is corruption, not compression. Only a response to
a list request is a catalog.
```

### shrinkPayload

```text
Returns true when a description actually changed. The caller re-serializes only
then: JSON.parse/stringify on every line silently rounds any integer above 2^53
(snowflake ids, nanosecond timestamps, i64 counters) in messages this proxy has
no business touching at all.
```

### Upstream requests and the StringDecoder

```text
Requests upstream are forwarded byte-for-byte; they are only READ on the way
past, to remember which ids asked for a catalog.
StringDecoder, not chunk.toString(): a chunk boundary can fall inside a multibyte
character, and toString() on each half yields U+FFFD. That corrupted pass-through
lines containing any non-ASCII text, which is exactly the byte-for-byte promise this
proxy makes about traffic it does not shrink.
```

### Re-serialize only when changed

```text
Re-serialize ONLY when a description actually changed. Every other line —
including every tool result — leaves this proxy exactly as it arrived.

And not even then if the line carries an integer literal too long to
survive a JSON round-trip: a catalog response can hold both a shrinkable
description and a 19-digit id in `_meta`, and rounding that id is a worse
outcome than a verbose description. Cheap pre-check on the raw text,
because by the time it is parsed the damage is already done.
```
