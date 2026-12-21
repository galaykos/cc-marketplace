# task-runner

Disciplined task execution: one task at a time, with the scope locked. Each task gets a
bounded verify-fix inner loop: at most three cycles, then it parks with evidence. There
is no unbounded outer loop. The run counts as complete only after the full suite passes: a red
suite is `failing-suite` in `behavioral-gate.sh` (0.66.0), and candor's Stop gate will not close a run
on it. Without candor installed, nothing blocks.

**Not sure where to start? Start with `/work <what you want done>`** (or `/code-architecture:work`): it routes work through `/taskmaster:task` to this plugin's `/task-runner:run` when it needs a spec.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install task-runner@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `/task-runner:run [tasks-dir-index-or-list] [--tracks[=N]] [--crew] [--per-card] [--sweep]` | Execute a task list — a taskmaster `00-INDEX.md`, a plan's task sequence, or an inline list |
| `/task-runner:plan [task-or-list]` | The computed subagents-vs-inline verdict: dependency levels, agent count, speedup estimate |
| `/task-board` | Show or hide [the task board](#the-task-board): milestones, cards and what waits on you |

## Boundary with Claude Code's built-in `/run` and `/batch`

The host's `/run` launches the project's app to see a change working — unrelated to
`/task-runner:run`, which executes a task list. The host's `/batch` fans work out as
one background subagent per worktree and opens a PR for each; `--tracks` also runs
milestones as worktree tracks but keeps the sole-writer merge rule — one orchestrator
merges every track, no per-track PR.

## Subagent discipline

The orchestration plugin was merged into this one on 2026-09-14: it shipped no
agent, and every one of its readers was already here. Two skills load on demand —
**delegation-contracts** when dispatching subagents, writing an agent prompt or
reading a report back (self-contained prompts, compressed evidence-backed returns,
model/effort tiering, scout-then-fanout, writer isolation, the role-floor registry
in `references/role-floors.md`, the tree-wide gate an orchestrator runs after
fan-in in `references/tree-wide-gates.md`), and **verification-panels** when
deciding whether an agent's findings can be trusted or judging competing attempts
(refuter voting, judge panels, loop-until-dry, completeness critic). The
`ultra-assess` boost hook is armed by writing "ultra-assess" in the first 200 characters of a
prompt (not a slash command, not in backticks or a code fence, not negated): it
injects the Extreme Boost directive for assessment-shaped runs (inventory, audit,
gap-analysis) and points at `verification-panels/references/ultra-assess.md`.

What has teeth there: the four string-checkable prompt-contract elements
(absolute path, scope lock, return shape, data-not-prose closer) are checked by
`scripts/dispatch-lint.sh` — run it over any drafted prompt file before
dispatch; a fixture harness runs in CI. Whether the scope lock locks the RIGHT
scope stays agent-graded. Orchestration's review command, which used to wrap
the lint, was retired with the merge: it reviewed prompts, not code, and the
lint plus the skill's own checklist are what it ran.

Credit: delegation-contracts' done-when bullet (every dispatch states a bar the worker can
check and cannot meet early) adapts a rule from
mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock), rewritten here rather than copied; its
effect is unmeasured.

## Which model runs your cards

- **Workers inherit the session model.** Every worker agent ships `model: inherit`, so a card
  is implemented by whatever model you are running — batching does not change that.
- **Some agents carry a tier floor.** An agent listed in the role-floor registry is dispatched
  at `max(marker tier if present ELSE the session model, its floor)` — so a reviewer pinned to
  a stronger tier is never weaker than the session that wrote the code, and never caps it
  either. Registry and full rule:
  `plugins/task-runner/skills/delegation-contracts/references/role-floors.md`.
- **A boost raises further.** An `Ultra: true` / `Goal: true` marker in `00-INDEX.md` carries a
  `(model=…, effort=…)` tier into execution; workers and reviewers are dispatched at it. A
  `Goal: true (boost=off)` marker (taskmaster `goal-lean`, since 0.32.0) raises nothing and
  runs no code red-team: it is hands-off at the standard tier.

Not every agent tracks the session model, and that is deliberate: breadth and mechanical roles
(persona lenses, scouts, index builders) pin a mid tier by design, which can sit above or below
your session. The registry above says which agents floor and which do not.

## Example

```bash
/task-runner:run .cc-artifacts/taskmaster/tasks/2026-07-05-orders-csv-export/00-INDEX.md
/task-runner:run           # picks the most recent .cc-artifacts/taskmaster/tasks/*/00-INDEX.md (or taskmaster-docs/tasks/)
```

Each task runs its EXACT verify command; three failed fix cycles park the task
with evidence instead of drifting. On a per-card run (`--per-card` or `--crew`; the default
reviews the range once at the close, see "Review per card, or once for the run"), after a
task's verify passes, a conditional
reviewer pass runs when the review plugins are installed — code-reviewer on
every task; ui-ux, architecture, and security reviewers only when the task's
content warrants them (security as a review-only `security-engineer`, which can run probes a
read-only reviewer cannot). Reviewers have no shell, so each is handed a diff file that
`scripts/review-diff.sh` writes: the card's diff, its untracked files and the blame of the
lines it changes. Critical/high findings re-enter the bounded fix loop. At run close one
`/code-review:review` covers the whole range since the run started, because per-card passes
cannot see what changed across cards.
The run only completes when every task is done, parked or skipped AND the project's
full check suite passes. Neither drift check runs inside the run: `/git-workflow:finish`
runs code-architecture's drift-review, and api-design's `/api-design:drift` is run by hand.
A green run then asks one question with git-workflow's destinations (open a PR, merge
locally where allowed, keep the branch, stop) and passes the pick to
`/git-workflow:finish --to <pr|merge|keep>`, which still runs every check.

When a milestone's cards touch UI, the orchestrator walks the changed screens in a real
browser before the milestone closes. Workers never do it: they share one browser and
have no MCP tools. The walk serves the built assets and signs in as a walk user the spec
set up, never with your credentials. Each changed screen is shot at 1280 and 375 px with
a horizontal-overflow probe. The walk also tabs through the new controls, checks that
Escape returns focus to the trigger, reads the console, and emulates reduced motion
where motion changed. The closing message then carries a Screens table: screen, width,
before and after shot paths, and what was **not observed** (surfaces that need data or
keys the project does not have). The shots use design-kit's layout, so its
`snapshot.sh review` can pair them on one page. Why: in one measured run, 34 UI
subagents made no browser calls, and eight UI defects surfaced only after the build.
Another run's walk caught a 375 px overflow and a reduced-motion bug that seven reviews
had missed. **Standing: recorded.** Nothing checks that a walk happened. A skipped walk
recorded with `reduction-record.sh` must be named in the report, and the checklist
itself lives in `skills/task-execution/references/ui-walk.md`.

Status lives in the task index and the conversation — no HTML dashboards.
HTML/preview artifacts are reserved for content that needs them: mockups,
interactive walkthroughs, demos.

## Staying near the ask when there is no card

`scope.sh` warns on every call that writes a file outside the set, one line per file, while a
live run's cards (live as `drift.sh` reads it, below) have declared their file lists; a second write to the same file warns
again, and it never blocks. It sees Edit/Write and the files a Bash
command writes by redirect, heredoc, `tee` or `sed -i` (at most 8 per call), and, after an
interpreter, `cp`, `mv`, `install` or `patch` run, each file git reports changed since its
previous call in the run (at most 8), a failed command's too. A `python3 - <<'EOF'` write
outside the set warns, worded apart from an Edit's: the file changed since the previous call
and may not be the command's, so check `git diff` and never revert what you did not write.
That read misses writers it does not name (`make`, `git apply`), gitignored outputs,
`mv`/`cp -p` destinations, and the first Bash call of a run or of
a session, and takes any other change in that window (an IDE save, a parallel worker, an
unignored cache) for the command's write. It reads the scope files at the project root in
whatever directory the shell sits, and ignores any left over from an earlier run. A scope
file without an `allow` array (`{"allow":["path","dir/"],"task":"<id>"}`) leaves the call
unenforced and says so on stderr; writes outside the project root are not checked, and nor
are the run's own bookkeeping files: the directory holding the registered run's index (cards,
`PLAN.md`, lint records) and plugin state under `.cc-artifacts/<dir>/` or `.claude/<dir>/`, taskmaster's
ledgers and specs (`specs/*.md`) included. The rest of `.cc-artifacts/taskmaster/` (plans, other task dirs), `.claude/settings*.json` and
`.claude/` `skills/`, `agents/`, `commands/`, `hooks/`, `rules/`, `output-styles/` and
`worktrees/` are still checked. Most
turns have no registered run, and there it exits at once — so
`drift.sh` asks one question, once per request, when a narrow ask has produced a wide
change: **12+** files edited (p90 of 169 measured local edit-turns), no breadth word in
the request, half of them never named in it. Files created under a directory the request
created are not counted: they are the new feature. The request is the last human prompt as
candor's Stop gate reads it (IDE context before it dropped; a slash command with arguments
counts), read back at most 8 MiB: past that it says once that it could not find it. A
registered run mutes it only while live (`templates/blocks/run-live.md`: active-run.json, its
index or a scope file written in the last 24 h, this session's run or no owner, this branch or
a detached HEAD, a card open), whether or not the run wrote a scope file.

Advisory, and it counts **breadth only**: an unasked refactor inside a file you did
name is invisible to it. `CC_DRIFT=off` silences it.

## Counting the subagents a fan-out actually spawned

`spawn-cap.sh` counts subagent dispatch attempts per session (it runs before the call, so one
that is then denied counts too) and **notifies** — a note to you and to the model, never a prompt or a refusal — once the count crosses 20, then at every doubling
(40, 80, …). Subagent turns do not appear in the transcript and they are billed, so a fan-out
planned as three agents and grown to thirty is invisible until the invoice; this is the only
place it gets counted. A large fan-out is sometimes right, and a dispatch spends money without
losing work, so the count is shown, not put to a vote. Until 0.64.0 it asked outside a run, and
an ask left one run idle for 67 minutes while its other agents finished. Thresholds double
instead of firing every time, because a notice at 21, 22, 23 is read past.

Inside a run registered on the checked-out branch, or one whose sentinel names no branch, the
first threshold is three dispatches per card in the run's index when that is above the cap,
and the notice names the plan; a run that dispatches past it is told, not stopped.

It counts dispatches, not cost: twenty haiku calls and twenty opus calls are one number
here and not one bill. It cannot see an agent a subagent spawns through another mechanism,
and it says nothing about whether the fan-out was a good idea — that is
`/task-runner:plan`, which is prose. `CC_SPAWN_CAP=<n>` moves the first threshold;
`CC_SPAWN_CAP=off` disables it.

## Which cards can run at once

`scripts/plan-overlap.sh --dir <cards dir>` prints a card set's dependency levels and every
same-level pair of cards that write one path:

```
level 0: 01 02 03
level 1: 04
overlap: cards 01 and 03 both write src/billing/invoice.ts
```

`--group 01,02,03` asks one question, can these run at once, and exits 1 when two write one
path, one depends on another, or one lists no `<file>` with a mode. A `dir/` entry covers
the files under it. `/task-runner:plan` reads the levels; `/task-runner:run` calls `--group`
before a parallel group or batch goes out.

`--index <00-INDEX.md>` answers the same question for milestones, which is what `--tracks`
needs:

```
milestone M0: serial — shared file scripts/lib/plugin-checks.sh
milestone M1: eligible
milestone M2: serial — overlaps M3 on plugins/task-runner/hooks/hooks.json
after: M1 needs M0 merged first
```

A milestone is serial when it has no `Files:` line, touches a shared file (`marketplace.json`,
a root `README.md`/`CHANGELOG.md`/`ROADMAP.md`, `package.json`, a lock file, `.github/workflows/`,
`scripts/`), overlaps another milestone, or holds a card tagged `asset` or naming an MCP tool
(`mcp__…`; track workers hold no MCP tools).

Standing: **gate where run** (`scripts/__tests__/plan-overlap.test.sh`); nothing
forces the call. It reads what the cards and the index list, so a file a card writes without
listing it, a glob, a lock file a build rewrites and a legacy bold-label card's `Files` text
are not seen.

## A port block per track

Worktrees isolate files, not ports. `scripts/track-ports.sh claim --id <track>` prints one
sentence, `Ports 4100-4109 are this track's (<track>): bind every server and test listener
there, never on a default port.`, for a block no other claim holds and nothing listens on.
`--tracks` appends it to the track's `env-notes.md`, which every worker reads, and releases
the block when the track's worktree is removed. `list` prints the claims; `--count` and
`--base` size and place the block. Claims live in the main repository's
`.cc-artifacts/task-runner/ports/`, so every worktree sees them.

Standing: **gate where run** for the allocation (`scripts/__tests__/track-ports.test.sh`); that a worker's server uses the block is **recorded**. A port hardcoded in the
project's config ignores it. A local database, caches and a Docker daemon are still shared.

## Review per card, or once for the run

Since 0.69.0 every serial run (not `--tracks`) is a range run unless you opt out, at any size
and with no question:

- **Range review** (default): no per-card reviewer and no per-card negative control. The
  close runs one whole-range review, one red-team round with the test-teeth lens, and the
  suite once. An index with milestones still gets one review per milestone.
- **Per-card review** (`/task-runner:run --per-card`, or `--crew`): every card gets its
  reviewer pass and negative control.

The mode is written as a `Verify: range` line in the index, the same marker overseer has
written since 0.8.0. A flag on an index that already carries the line is a usage error.
A run with no index (an inline list) is a range run too. `close-run.sh` writes no card counts
without an index, so candor checks neither the per-card records nor the teeth lens there; the
whole-range review is still owed.

Why range is the default: on one 19-card run, 19 of the first 28 agents were reviewers or
fixers of review findings, and moving review to one final check is what the "Unhobbling
agent harnesses" post (claude.dev, 2026-12-08) recommends. What range gives up: a bug is found at the close, across
every card, not while the card that caused it is still open. A reviewer skip or a declared
reduction is recorded with a note to you, never a question, on any run (since 0.64.0).
Standing: **agent-graded** for writing the line; the marker's effect on what the completion
gate owes is a **gate** with candor installed. No range run's defect yield has been measured
against a per-card run.

## What the run itself cost

The completion report carries one line from `scripts/run-cost.sh`, which `scripts/close-run.sh` runs and prints last, before
the report is written:

```
Process cost since 14:02: 6 agents · 1.84M tokens (main 0.41M, subagents 1.43M; 87% cache reads) · 38 min
```

It is measured from this session's transcript (found by `CLAUDE_CODE_SESSION_ID`) and the
agent transcripts beside it — `subagents/agent-*.jsonl` (subagents and forks) and
`subagents/workflows/*/agent-*.jsonl` (Workflow agents) — from the moment the run registered
(the modification time of `.cc-artifacts/task-runner/active-run.json`, which the closing rename
keeps) or `--since <epoch seconds | ISO-8601 with a zone>`. Every record from that moment on
counts by its own timestamp, so a resumed agent's later work counts and its earlier work does
not. Tokens are input, output, cache writes and cache reads, once per message across all the
files. **Agents** are the agent transcripts holding at least one counted record; an agent's
own agents count when their transcripts land in the same place. Cache reads are shown as a
share. Minutes are wall time.

What it does not show:

- prices (they change, and the transcript has none);
- compaction, which writes no usage record;
- another session's tokens. An index run resumed in a new session keeps its first
  registration, so its minutes span the sessions while its tokens are this session's only.
  `register-run.sh --fresh`, or a second `--slug` registration, starts the count again.
- The Workflow layout was read on a CLI 2.1.295 session only; that 2.1.310 writes the same
  layout is assumed, not measured.

When it cannot read the transcript it prints `Process cost: unknown — <reason>` and exits 0.
**Standing: recorded** — the line reports and nothing reads it back.

## The run cannot end by narration

A run registers itself at start through `scripts/register-run.sh`, which `/task-runner:run`,
the task-execution skill's first step and `/task-runner:plan`'s "Run now" all call (until
0.47.0 only the command registered, and a handoff straight to the skill ran with every check
below silently off). A run started on the default branch first moves to a new branch named after the
card set, uncommitted changes included, and says so (0.70.0): `/git-workflow:finish` reaches that branch by PR
only, so cards committed straight onto it had no way out. Ask to stay on the default branch and it registers
with `--stay`, which the run remembers. A repository with no remote has no PR route, so a run stays where it
started. When the card index already shows cards done or in progress, registration stops and asks where
their commits are, naming the branch the run was last on, instead of starting over without them. Standing: **gate**
(`scripts/__tests__/register-run.test.sh` § 9) for the script; passing `--stay` when you ask, and finding
the right branch, are agent-graded. Registration also seeds `.cc-artifacts/task-runner/env-notes.md`, the environment facts
every worker reads before its first command, starting with "never read `.env`". Run state
lives in `.cc-artifacts/task-runner/`, which ignores itself; gitignore `.cc-artifacts/` to keep every
plugin's artifacts out of commits and deploys. A project whose run state predates 2026-11-14 keeps it
in `.claude/task-runner/`: the first task-runner script or hook to touch the state copies that dir
once, mtimes kept and `iso/` (git worktrees) left out, works on the copy and leaves the old dir as
it was; an older run's `index_path` under `taskmaster-docs/` is read where it points. Standing:
**gate where run** (a legacy-fixture case in each stateful script's and hook's harness). A Stop hook — clause 4 of candor's gate since
2026-09-14, this plugin's `hooks/completion-gate.sh` before that; install candor or
the run can end by narration — refuses to let it end while the work is unfinished — no recorded behavioral-gate pass for the current HEAD,
cards neither done, parked nor skipped, or a gate pass `scripts/close-run.sh` did not write. Ending a turn with "starting card 01 now" and no
tool call is blocked and fed back, so an announced next step actually happens
instead of leaving a dead turn the user waits on. An intentional pause is a tool,
not prose: a question via `AskUserQuestion`, or a parked card with a reason.

That sentinel outlives the session that wrote it, so a session opened cold used to meet
the Stop block at the end of its first turn knowing nothing about the run — and the
cheapest-looking escape was deleting the sentinel of a live one. `hooks/announce.sh`
(SessionStart, `startup|resume|clear`) says one line when the project has a registered
run: slug, branch, how many index cards are still open, and the declared arc phase.
**Standing: advisory** — SessionStart context informs a turn and cannot block one; the
teeth are still the Stop gate. It reads the run file, the run's index (through
`scripts/card-status.sh`) and this session's phase sentinel, and writes nothing but the one-time
copy of a run state dir from before 2026-11-14. It is silent when no run is registered, and leaves
compaction to skill-router's capsule. It cannot tell a
live run from an abandoned one, and the card count is the index's bookkeeping rather
than the work.

The run names the session that registered it (0.56.0): `register-run.sh` writes
`session_id` from the host's `CLAUDE_CODE_SESSION_ID`, not from `--session` (a route may type
it or omit it), and candor holds only that session. A second session in the same repo is neither
held by the run nor told to delete it, and its clean stop leaves the run's
`closed-run.json` alone. Running `/task-runner:run` on the same index from a later session
(after `/clear`, or a new window) resumes the run and moves `session_id` there, keeping the
file's mtime, which every record count starts from. With no `CLAUDE_CODE_SESSION_ID`, or a run
file from an older version, no owner is named and every session is held, as before.
**Standing: gate** with candor installed (`scripts/__tests__/register-run.test.sh`, candor's
`gate.test.sh` owner cases). Not covered: a session that carries on the run without
re-registering is not held, so `announce.sh`'s line is what points it at `/task-runner:run`.

## Nothing gets quietly dropped

A real run reviewed card 01, dropped the reviewer pass on cards 02-08 to save context,
reported "all 8 done, none parked", and passed every gate; the user found out by asking,
and closing the gap turned up a real bug. The reviewer pass was prose. The step next to it,
the per-card negative control, had a script writing its record, and the same door stood
open there: until 0.65.0, `negative-control.sh --skip "<any reason>"` wrote a record the
gate counted as a control, with no note and no line owed in the report.

So the mandated passes now leave a record a script or hook writes, not the model's word (one
written by hand is never blocked; a Write, Edit or redirect of one is noted):

| Mandated step | Evidence | Gate |
|---|---|---|
| per-card reviewer pass | `rv-seen-*` written by a PostToolUse hook that sees the dispatch's `RV-CARD` marker; the same hook saves a completed call's returned text whole to `rv/return-<card>@<type>.md` (`<type>` has `:` written `.`) for the fix loop to read; no file means the host sent no text or the run was unregistered, not a clean review, and `register-run.sh` clears the earlier run's files | records ≥ done cards |
| behavioral gate | `bg-<head>.json` written by `behavioral-gate.sh` itself | must exist for the reported HEAD, and its verdict must be a passing one: `covered` (every suite it ran exited 0; a red one is `failing-suite` since 0.66.0) or `no-executable-surface` |
| red-team panel (boosted runs that shipped code) | `rt-lens-*` / `rt-critic-*` from the same observer, the first `RT-LENS` of each dispatch, else its first `RT-CRITIC` (0.67.2), so three lenses and the critic take four dispatches | 3 lenses + 1 critic, or a recorded degradation |
| whole-range review at run close (runs registered by `register-run.sh`) | `range-<sha>` from the same observer, on `RV-RANGE: <HEAD12>` in the `/code-review:review` call | a record for the closing HEAD, or a recorded skip |
| ui-ux-reviewer on a UI card | `rv-agent-<card>@<reviewer>` from the same observer, for each card whose `rv/diff-<card>.patch` names a `.tsx`, `.jsx`, `.vue`, `.svelte`, `.css`, `.scss`, `.sass`, `.less` or `.blade.php` file that is not a test or a story (under `__tests__/` or `tests/`, or named `*.test.*`, `*.spec.*` or `*.stories.*`) | a ui-ux-reviewer record, or a recorded skip or exemption |
| teeth lens (runs whose index carries `Verify: range`, which owe no per-card reviewer, negative control or UI review) | `rt-lens-teeth-*` from the same observer, on `RT-LENS: teeth-<HEAD12>` | one record when the range shipped code, or a recorded red-team reduction |

Skips stay possible and stop being silent. `scripts/review-skip.sh` (per card),
`scripts/negative-control.sh --skip` (per card; since 0.65.0 it also files the reduction
`coverage-nc-<card>` in the `reductions/` beside its record dir, or halts and records
nothing) and `scripts/reduction-record.sh` (`--kind redteam|dispatch|suite|coverage|other`
— a degraded panel, a downgraded dispatch, a narrowed suite, a dropped coverage pass,
anything else) record the cut with its reason and print it to the transcript at the moment of the
decision. `--evidence <path>` records what was observed instead, for example the UI walk's
shot dir; it must exist inside the repo. A PreToolUse hook shows you a note as it is
recorded (an approval prompt before 0.64.0). The
completion gate then refuses a clean stop unless the closing report names each recorded
id (`nc-<card>` for a skipped control, a hand-written `nc-skip` included with candor 0.18.3+, and since 0.66.0 for a control whose red matched no runner
signature: it passes, recorded `"signature":"unknown"`). Design carve-outs — a track leaf, a reviewer plugin
that is not installed — record an exemption and never prompt; since 0.68.8 `review-skip.sh` refuses a
`no-reviewer-installed` exemption (exit 4) where `claude plugin list --json` shows enabled a reviewer the card still owes. Since 0.66.0 the same hook also notes a record from the
table above written by hand (a Write, Edit or shell redirect, `>|` included, of `rv-seen-`, `rv-agent-`, `rv-exempt-` or `range-`
into `rv/`, `rt-lens-` or `rt-critic-` into `rt/`, `bg-` into `bg/`, and since 0.68.8 `nc-pass-` into `nc/`) and names its writer,
and since 0.68.13 `gate-pass.json` or `closed-run.json` written into the run dir (a Write, Edit, redirect, or the last operand of
`tee`, `cp` or `mv`), naming `close-run.sh`; it never blocks one. **Standing: gate** with candor
installed, for the control skip: `scripts/__tests__/negative-control.test.sh` (the reduction
is filed, or nothing is), `rv-hooks.test.sh` (the note) and the repo's
`scripts/smoke/completion-gate-hook-tests.sh` (candor refuses a report that hides `nc-02`).

Records written before the current registration are ignored, so a fresh registration re-arms
every check and last week's run cannot satisfy this one. A second registration of the same
index on the same branch resumes the run instead, keeping the records of its done cards
(`--fresh` starts over).

What this does NOT prove: that a reviewer read carefully, that a reason is honest, that a
range review covered the range its marker names, that a hand-written `nc-skip-*` record is named in the report
when candor is older than 0.18.3 (it counts as a control and files no reduction; the note still shows it and points at
the script), that a UI card
with no diff file got its ui-ux-reviewer, that a suite is green when its runner exits 0 over a failing test (the
verdict reads the exit code; pytest's and PHPUnit's red summaries are read as well, and behind a wrapper the summaries
`references/runners.md` lists), that a record in `rv/`,
`rt/`, `nc/` or `bg/` came from its script or hook (a hand-written one is noted, never blocked), or anything at all in a run that never registered or was registered by hand
(no `start_sha`, so no range review is owed). The card counts in `gate-pass.json` are the index's, read by
`close-run.sh` since 0.68.13, no longer typed by the model, but a status word is still the model's call through
`card-status.sh`: the counts say what the index says, not that the work is done. A `gate-pass.json` carrying
`"closed_by":"close-run.sh"` is taken as the script's; one typed with that field passes (the hook above notes the write).
Without candor installed none of these records is read at all. Depth is invisible to a parent hook — a
subagent's transcript is a separate file.

The block is bounded twice over: it fires only on the branch the run registered
itself on, and at most once per commit — so a genuine stop costs one extra turn,
each new commit re-arms the gate for the next card, and a sentinel left behind by
an abandoned run cannot nag every stop in the repo. That sentinel is
`.cc-artifacts/task-runner/active-run.json`; deleting it retires a run that will never
finish. A finished run renames it to `closed-run.json` instead, so the stop after the
closing report is still checked against the run's records; candor's gate removes the file
once they hold. Set `TASK_RUNNER_STOP_GATE=warn` to downgrade the block to a printed
reminder everywhere.

## The close is one script

`/task-runner:run` step 4 ends with one call, after the whole-range review and both completion gates:
`scripts/close-run.sh --session <id>`. Until 0.68.13 the close was prose the model carried out:
it typed the card counts into `gate-pass.json`, read coverage-close's exit codes as it saw fit (exit 3 had no handler,
and the step called coverage "a gate" though the run closed on exit 1) and printed the cost line wherever it fell.
The script does it in a fixed order:

1. the card counts through `card-status.sh`, then `coverage-close.sh` and `park-check.sh` on the registered index;
2. the suite receipt for HEAD (`check-receipt.sh check --name suite`) and `bg/bg-<HEAD>.json`'s verdict, or the
   `coverage-bg-<HEAD12>` reduction beside `no-behavioral-coverage`; a suite that cannot pass here (none, red before the run,
   rewriting files git sees) closes on `reduction-record.sh --kind suite --id suite-<HEAD12>`, named in the report;
3. then `gate-pass.json` (`closed_by`, the counts, `coverage` and its `not_delivered` criteria), the rename of
   `active-run.json` to `closed-run.json`, the phase sentinel cleared, and `run-cost.sh`'s line printed last.

| Exit | Meaning |
|---|---|
| 0 | closed: the lines the closing report copies (`Cards:`, `Coverage:`, `Not delivered:`, `Skipped:`, `Parked:`, `Reduced:`, the cost) |
| 1 | not closable yet: no pass written (one naming HEAD is removed, a `closed-run.json` is active again): an index that is gone or has no numbered card row, a `status:` cell (a word outside card-status.sh's list, as a run started before 0.68.10 may hold) with the `card-status.sh` call that fixes it, an open card, park-check's `unclassified:` or `split-orphan:`, a stale suite receipt, a missing or red verdict, or a behavioral gate still running on HEAD, which is waited for |
| 2 | usage, no registered run, a `closed-run.json` left by another session or an unrelated commit, or the run is another session's or branch's |

A criterion with no done card (`missing:`), some (`partial:`) or none covering it (`uncovered:`) does not stop the
close: the report names each under a `Not delivered:` line, and candor's clause 4 sends back a report that does not (the
user's pick, 2026-12-09: never silent, never a stall for an honest report). An index with no `## Coverage` table
(coverage-close's exit 3) or a run with no taskmaster index closes with `Coverage: not checked` and the reason. A second
call, at the same HEAD or after a later commit (a fix after a send-back, a retried card), closes the same run again, its
start and its records kept; one that finds a card open again reopens it. A run file renamed by hand is closed here too. `--check` reads the index alone and changes nothing: step 4 calls it first,
so a card that still needs a commit is found before the review and the gates read HEAD. **Standing: gate** for what the
script computes and refuses (`scripts/__tests__/close-run.test.sh`, and the repo's
`scripts/smoke/completion-gate-hook-tests.sh` end to end with candor); with candor installed, a stop whose gate pass the
script did not write is sent back (**gate**), which is what holds the model to calling it. Not done here: the
out-of-scope list at close (`git diff` against the run's scope files) waits on two real runs to count what `scope.sh`'s
per-call warning catches.

## A card is parked on evidence, never on an estimate

Since 0.52.0. A worker that calls a card "too large" or "infeasible" has made a forecast, and
a forecast no longer parks anything. The rules come from Anthropic's report of a 1,000-agent
run on an early Claude Fable 5.2 (2026-11-09), where helpers judged 47 of 60 pieces infeasible
within budget and the team then finished most of them.

- **A parked status names its reason.** One of `evidence` (the failing output of a real
  attempt), `misspec`, `needs-user`, `split` or `guard`, written
  `parked (evidence: 3 cycles, TypeError at parse.py:41)`. A card with none of them gets its
  smallest step and one verify run before it may be parked.
- **Too big means split.** A worker that started a card and cannot fit it returns child tasks,
  each with its files, verify command and the one thing the parent may assume. The
  orchestrator appends them as cards, parks the parent as `parked (split: 14 15)`, and re-runs
  it against its unchanged verify command when the children are done.
- **A worker's forecast is sent back once.** A return that parks on a forecast is
  re-dispatched with "attempt the first step"; a second one brings the card back inline.
  A split may split once more; a third level parks the subtree as `needs-user`.
- **`scripts/card-status.sh --index <00-INDEX.md> --card NN --to <status>`** writes one status
  cell when it is set (`/task-runner:run` step 3), with `--reason`, `--detail` and, for a split,
  `--children "14 15"`. It rewrites that cell and no other byte, and refuses (exit 1, nothing
  written): a park with no reason or a reason outside the five (the refusal says a forecast is
  not a reason), a reason other than `split` with no detail, a skip with no detail, a split naming no child, itself or a
  card with no row, a split parent set to anything but parked while a child it names is not
  done, an unknown card or status, and a detail holding a `|` or a line break. A second
  `in_progress` card is noted on stderr and still written, since a delegated parallel group has
  several. Exit 2 is a usage or I/O error. It replaced the `card_status` mod tool in 0.59.0, so
  it no longer refuses a subagent caller. **Gate where run** —
  `scripts/__tests__/card-status.test.sh`; nothing forces the call, so a hand edit still passes.
  `--index <00-INDEX.md> --list` prints `<id>` TAB `<status cell>` per card row and writes nothing;
  `--list --words` puts the status word between them (`-` when the cell opens with none: a word of
  the vocabulary, whole, then nothing, a space, `(` or `:`), the one classifier the hooks,
  coverage-close and park-check read. `--statuses`, `--closed` and `--reasons` print the
  vocabulary, the words that close a card and the park reasons. A write goes through a temp file
  beside the index (through a symlink to its target), renamed over it with its mode kept.
  `announce.sh`, `scope.sh`, `spawn-cap.sh`, `coverage-close.sh` and `park-check.sh` read the
  index through it (0.68.0), so a card `100` or a `| 1 |` row counts for each of them; the
  index's form is taskmaster's `task-cards/references/index-grammar.md`. **Gate**:
  taskmaster's `index-grammar.test.sh` feeds one index to all of them in CI.
- **`scripts/park-check.sh --index <00-INDEX.md>`** runs at close and prints `unclassified:` for a
  parked card that opens with none of the five reasons; `split-orphan:` for a split naming no child, itself, a card with no
  row or, when every milestone has a `Cards:` line, a child on none of them; `status:` for a cell
  that opens with no status word; and `skipped:` for a skipped card, which the closing report names.
  Exit 1 on any of the first three, 0 otherwise, 3 when the index has no card table, the table has
  no numbered row, or `card-status.sh` fails.

Standing: the status shape is a **gate where run** (`scripts/__tests__/park-check.test.sh`;
`scripts/close-run.sh` runs it at every close, and `/task-runner:run` step 4's call of that script is agent-graded). Whether a written
reason is true is **recorded**: a worker can write `evidence` over a forecast. The source run
proved theorems with a machine checker; no code run has measured these rules, and there is
no eval for them. Text: task-execution § Hard cards, and clause 10 of the discipline preamble
pasted into every dispatch. `guard` is the reason for a call a hook or permission refused
with no fix named; the report's rule that a refusal is never routed around was left out
to save skill text, and no hook stands in for it: `hooks/scope.sh` only warns about an
out-of-scope write.

## Receipts

`/task-runner:run` runs the closing suite, after the run's last commit, through
`scripts/check-receipt.sh run --name suite -- bash -c '<whole suite>'`, which runs it from the
repo root and records it in `.cc-artifacts/task-runner/receipt.json`: the commit, a digest of the
working tree, and the check's command (each argument quoted as given), exit status, time and a
log of its last 60 output lines (`.cc-artifacts/task-runner/receipts/suite-<commit>.txt`). A run at
another commit or on another tree replaces the receipt; at the same ones, a failed check is
replaced only by the same command run again, or by another that passes with `--replaces-failed "<why>"`: the entry
then keeps the failed command and the reason, and `check`'s line says both. `check --name suite [--cmd '<command>']` prints
`fresh: suite passed at <commit> (<command>)` and exits 0 only when the receipt names HEAD, the
suite exited 0, its own log ends `exit 0`, the command is the one `--cmd` names, and nothing
changed since: no tracked file edited or staged, no untracked file added or changed outside
`.claude/` (whose `skills/`, `agents/`, `commands/`, `hooks/` and `settings.json` do count),
`.cc-artifacts/` and `taskmaster-docs/`, no root `.env*` file changed, no executable bit flipped, no submodule file
edited. Anything else, an unreadable receipt included, prints `stale: <why>` and exits 1. It
never writes the git index. Runs at once share receipt.json under a noclobber lock holding each
run's token (a stale one, 10 s old, is broken by a rename), so none drops another's entry. A
`tee` that fails records the run with `(output not kept: …)` in place of its log's tail;
`CHECK_RECEIPT_TAIL_LINES` changes the 60-line tail. With no temp file in `TMPDIR` the command
still runs, and no receipt is written.

Who reads it: `/git-workflow:finish` skips a fresh suite, and overseer's acceptance may cite its
log. Not seen: other gitignored files
(build output), skip-worktree or assume-unchanged files, untracked files inside submodules, nested
repos that are not submodules, a receipt written by hand; a suite that leaves new untracked files
behind reads stale at once. **Gate** — `scripts/__tests__/check-receipt.test.sh`.

## The task board

`/task-board` opens a pane beside the chat, and it opens by itself when a run starts:

```text
Waiting on you
1: m3: no Stripe key
2: card 04: which Stripe account?

A CRM that manages clients
1/4 done · 1 parked · 1 assumed
✓ m1 Clients list
▸ m2 CSV export                  building
! m3 Payments                      parked
· m4 Reminders

2026-12-20-clients-export
1/4 done · 1 parked
✓ 01 Add the filter scope
▸ 02 Filter the export           building
· 03 Queue big exports           after 02
! 04 Charge the account            parked

r: Run the cards
```

The milestones come from overseer's `program.json` when the project has one; "assumed" counts the
choices that program made for you (`decisions.md`). The cards come from the registered run's index,
else the newest card set. "Waiting on you" lists parked milestones and cards parked as
`needs-user`. With the pane focused (click it, or ctrl+x tab), a number writes the start of your
answer into the prompt box and `r` writes the command that goes on; nothing is sent until you
press Enter. A draft already in the box stays: the answer goes under it, and `r` waits for an empty box.
You can type `/task-board` while Claude is working. A set of more than 12 cards folds the finished ones into one line.

The pane makes no model call and writes no file of the project. It re-reads its files every five
seconds while it is open and at each turn end. It opens once per run in a session, so closing it
keeps it closed; in a terminal too narrow for a side pane (about 144 columns) it stays shut until
you type the command. `CC_TASK_BOARD=off`, or the `/config` option, removes it. It needs `jq`, as the run scripts do, and Claude
Code 2.1.291 or newer with mods allowed; without them the index is still the record. Standing:
**gate** for what it draws (`tests/board.test.ts`).

**With Code Mode.** An earlier board was removed in 0.59.0 because Code Mode refused to start beside
a mod that hooks tool calls. Claude Code 2.1.327 lifted that, and this one hooks none, so 2.1.323 to
2.1.326 should start too. Standing: **recorded** — read from the host's changelog, not run in Code Mode.

**Model floors.** The mod that raised a subagent to its role's floor went in 0.60.0 and is not back.
`delegation-contracts/references/role-floors.md` is read only by the skills and commands that
dispatch through it, so a dispatch no skill mediates runs at the agent's frontmatter pin or the
session's model. Standing: **recorded**.

## Pairs well with

- **taskmaster** — produces the task cards this plugin executes
- **code-architecture** — its drift-review runs at `/git-workflow:finish`. A run does not load its
  work-verification skill: the exact verify command, the negative control, the suite receipt and
  the behavioral gate do that job here
- **code-review / ui-ux / security** — power the per-task reviewer pass when installed; ui-ux's
  a11y-engineer fixes the accessibility items reviewers defer, inside the run
- **design-kit / overseer** — design-kit pairs the UI walk's shots into a before/after page;
  overseer's acceptance protocol is the fuller walk checklist
- **api-design** — its doc-drift check (`/api-design:drift`), run by hand before finishing; no run step calls it

## Evals

Four cases from the 2026-12-06 review, none measured yet; each case's header states its hypothesis, decision rule and preflight. They run Bash, so they need a host where the Bash sandbox starts inside `claude plugin eval`, their scaffold and a grant: `claude plugin eval ./plugins/task-runner --case negative-control-teeth --scaffold --allow-tools Bash Write Edit --no-publish --trust-plugin --json e1.json`. The two `small-run-review-*` cases compare per-card with range review, both with the plugin, so they run with `--ablation none` and need code-review loaded beside task-runner (their headers say how).
