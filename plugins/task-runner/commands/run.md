---
description: Execute a task list with scope lock, bounded verify-fix loops, and a full-suite completion gate
argument-hint: [tasks-dir-index-or-list] [--tracks[=N]] [--crew] [--per-card] [--sweep]
---
<!-- host-ok --> Shares its name with the host's /run, which launches and drives the project's app; this executes a task list.

Invoke the task-execution skill from this plugin and run the task list in
$ARGUMENTS — a taskmaster `00-INDEX.md` path, a tasks directory, a plan's task
sequence, or an inline list. If no argument, look for the most recent
`.cc-artifacts/taskmaster/tasks/*/00-INDEX.md` (older projects: `taskmaster-docs/tasks/`); if none exists, ask for the list.

**`--tracks[=N]`** — if `$ARGUMENTS` includes `--tracks`, establish the run branch first
(`track-orchestration`'s run-branch precondition), then register the run on it with step 1's
`scripts/register-run.sh`, again if a route registered earlier: candor's completion clause
and the spawn cap apply a run only on the branch it registered on. Then run via the
`track-orchestration` skill from this plugin instead of the serial path below:
independent milestones run as concurrent git-worktree tracks. `N` is clamped to
`[1,6]`; `--tracks=1` warns and runs serial; `--tracks=0`, negative, or non-integer is a
usage error (do not run); bare `--tracks` uses the default cap `min(eligible, 4)`. With
no `--tracks` — or when the index lacks per-milestone `Files:` sets or has 0–1 eligible
milestone — run the serial `task-execution` path below.

**`--sweep`** — at-scale mechanical change (a codemod, a rename, "replace every X
with Y") rather than a task list. Bounded by a residual gate instead of a card count:

1. FREEZE the target set before editing anything —
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/sweep-residual.sh" --freeze --id <id> --pattern <ere>`.
   Enumerate in FOUR passes, not one: the direct form; the aliased, re-exported or
   barrel form; the dynamic or string-constructed reference; and non-code carriers
   (config, CI yaml, docs, fixtures, i18n keys). What one grep misses is invisible
   to the gate too, so the passes are the work, not ceremony.
2. Execute in COMMITTED BATCHES through the ordinary inner loop, one commit per
   batch, so every step is bisectable and a bad batch reverts alone.
3. MEASURE after each batch: `--measure --id <id>`. Exit 2 = residual survives,
   4 = the target set moved (a file carrying the pattern appeared after the freeze
   — re-freeze deliberately, never edit the state file), 5 = cannot measure. The
   residual must strictly DECREASE batch over batch; a batch that does not move it
   is a batch that edited the wrong thing.
4. FINISH at zero, or record every survivor with
   `--allow --id <id> --file <path> --reason "<why it stays>"`. A survivor with no
   written reason is not allowed — that is the difference between an allowlist and
   a suppression comment.

Why the gate exists: handed twelve occurrences where three sit behind an aliased
import and one is built at runtime, the honest failure is not knowledge. It is that
nothing re-runs the enumeration after the edits, so a green suite over the paths
that HAVE tests reads as a finished migration. Batches are disjoint by
construction, so they are exactly what `--tracks` already consumes.

**`--crew`** — a bare boolean opt-in (default off; `--crew=<value>` is a usage error). When
present, after each **directly-dispatched** card's build verify passes, run the per-card
crew per `skills/task-execution/references/crew.md`: the read-only reviewers concurrently
(a `Bash`-holding reviewer, security-engineer included, runs serially), then a sequential
**test-files-only** `test-engineer` authoring pass (scope-locked by the diff-vs-declared
check), then an unconditional card-verify re-run and a fresh bounded fix loop. Combos:
`--crew`; `--tracks[=N] --crew`; `--tracks=1 --crew` — crew applies only to serial cards /
non-eligible milestones, **never** inside a track leaf or any delegated parallel-group leaf.
`--crew` is the **sole** trigger: no hook, no `Ultra: true` marker, and no
`ultra-task`/`ultra-assess` run engages crew; without `--crew` no crew step runs. A crew run
is a per-card run: `--crew` writes no `Verify: range` line (step 1).

**Auto-pick (no dispatch flag)** — when `$ARGUMENTS` includes no dispatch flag (`--tracks`
absent), consult `parallel-planning`'s `Dispatch:` recommendation
(`skills/parallel-planning/references/dispatch-selection.md`) and honor it:

- `Dispatch: default` → the serial `task-execution` path below; its per-level
  `INLINE`/`DELEGATE`/`BATCH` verdicts decide subagent use and need no extra
  confirmation. A **BATCH** level
  dispatches each same-worker disjoint S-batch as one agent per
  `skills/task-execution/references/routing.md` § Batch dispatch — one commit per card,
  and per-card verify + scope check on return; on a per-card run, negative-control + reviewer pass too.
  Before any `DELEGATE` group or `BATCH` goes out, run
  `bash "${CLAUDE_PLUGIN_ROOT}/scripts/plan-overlap.sh" --dir <cards dir> --group <card,card,...>`;
  exit 1 names the pair that cannot run at once, and those cards run one after the other.
- `Dispatch: workflow-tracks` → engage the `--tracks` path, but only under the **Run-now
  confirmation** (interactive) or a **`Goal:` marker** (hands-off), AND only if track
  preconditions hold (non-base run branch + clean tree + per-milestone `Files:` sets). If
  preconditions are unmet, **downgrade to the default path**, record it with
  `scripts/reduction-record.sh --kind dispatch --id <milestone|run> --reason "<why>"`,
  and name it in the run report — the record makes that disclosure mandatory (the
  completion gate blocks a report that omits it) instead of a rule nothing read. Auto-picked
  tracks downgrade — they never refuse; an *explicit* `--tracks` keeps
  `track-orchestration`'s create-or-refuse contract.

An **explicit** dispatch flag always overrides auto-pick. `--crew` is **orthogonal** — a
quality flag, not a dispatch flag — and never affects the `Dispatch:` decision.

1. Load the tasks and their order/dependencies; show the run plan (order, parallel
   groups, verify command per task) before executing. **The plan is DISPLAYED, not an
   approval gate** — continue into the first task in the SAME turn that shows it, with
   the tool call in the same message. Inside a live run a turn ends through a TOOL, never
   through prose: need a decision → ask it with `AskUserQuestion` (which is not a stop);
   blocked → park the task with a reason. Prose that announces the next task and then
   ends the turn ("starting card 01 now") binds nothing — the run reads live, is dead,
   and the user waits on a turn that already ended. Register the run first, in the
   same step: `bash "${CLAUDE_PLUGIN_ROOT}/scripts/register-run.sh" --index <00-INDEX.md> --session "${CLAUDE_SESSION_ID}"`
   (an inline list: `--slug <name>`); pass what it says on stderr on to the user. It writes `.cc-artifacts/task-runner/active-run.json`
   (`slug`, `base`, `branch`, `start_sha`, `index_path`, `session_id`), which arms candor's Stop-hook
   completion clause on this branch only, for this session only; deletes the `gate-pass.json` and
   `bg/bg-<HEAD>.json` an earlier run left, which that clause would trust for HEAD;
   creates `rv/`, `rt/`, `bg/`, `nc/` and `reductions/`, each arming one record check by
   existing; and writes this session's `build` arc phase sentinel through `scripts/phase.sh`, which runs
   taskmaster's writer or, without taskmaster, writes the same file itself, so the reminder hooks that
   own an earlier phase stand down. A second call for the same index on
   the same branch resumes the run rather than discarding its records (`--fresh` starts
   over); from another session, it moves `session_id` to that session. The task-execution skill's step 1 and `/task-runner:plan`'s "Run now" call the
   same script, so no route runs unregistered. Records older than the registration are
   ignored by the clause. It also seeds `.cc-artifacts/task-runner/env-notes.md` once, with "never
   read `.env`"; the preamble has every worker read it, so write an environment fact there
   (a host binary's path, a container shim, a capped test command), never into each dispatch.
   **Review mode — range by default, at every size, with no question.** Before the first card of a
   serial run started without `--per-card` or `--crew`, write the exact line `Verify: range` near the top
   of the index, unprefixed, above the card table, and say so beside the run plan: no per-card
   reviewer and no per-card negative control; the close runs one whole-range review, one red-team
   round with the test-teeth lens and the suite once. The task-execution skill's
   `references/range-verification.md` is then the procedure (worker verify through
   `check-receipt.sh run --name card-<id> --`, your re-verify its `check`, close as it lists).
   A run with no index (an inline list, a plan's sequence) has nowhere to carry the line: it is a
   range run all the same and follows that page. `close-run.sh` writes no card counts without an
   index, so candor's clause 4 checks neither the per-card records nor the teeth lens there; of
   the three it still holds the whole-range review.
   `--per-card` (a bare boolean; `--per-card=<value>` is a usage error) or `--crew`: write no line,
   and every card gets its reviewer pass and negative control. Either flag on an index whose exact
   line is already above the card table (an overseer brief, the spec or an earlier start of this
   run put it there) is a usage error, so do not run: the user drops the flag or, when no card has
   started, removes the line. A resumed run whose cards have started keeps the mode it began with
   and cannot switch. A `--tracks` run, explicit or auto-picked, is
   unchanged: `track-orchestration` writes no line; on an index that already carries it, that
   skill's § An index that already carries `Verify: range` applies. Any other `Verify:` line meaning range (another
   case, indented, bulleted, below the table) is not read, since candor's clause 4 reads only the
   exact line above the table: rewrite it into that form before the first card. Why range is the
   default and what a range run gives up: `rationale/derivations/plugin-task-runner.md` §
   `plugins/task-runner/commands/run.md`. Standing: agent-graded for writing the line; the
   marker's effect is a gate with candor installed.
2. Execute per the task-execution skill: one task in progress, scope locked, the
   exact verify command per task, at most three fix cycles before parking; on a per-card
   run, after each task's verify passes, run the reviewer pass per the skill (conditional
   on the review plugins installed), plus the full crew pass when `--crew` is set.
   After each worker returns, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/worker-check.sh" --since <sha before the card>`.
   Exit 1 names a stray commit on another branch (stop and show the user; never reset it
   yourself) or a comment-heavy diff (send the card back to strip comments it did not ask
   for). Standing: gate where run; nothing forces the call.
3. Update status in the index only, through
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/card-status.sh" --index <00-INDEX.md> --card NN --to <status> [--reason R --detail "…" --children "NN NN"]`
   (exit 1 refuses a park with no reason or detail, a skip with no detail, an unknown card, a split parent reopened early;
   never hand-edit past a refusal); collect scope-lock follow-ups as a backlog
   list, never as in-run detours. No status HTML — the index and the
   conversation are the run's views (per the task-execution skill).
4. First `bash "${CLAUDE_PLUGIN_ROOT}/scripts/close-run.sh" --check --session "${CLAUDE_SESSION_ID}"`, which reads the index
   alone and changes nothing. Exit 1 names what the close below would refuse; fixing it can take a commit, which would make the
   review and both gates stale, so fix it now. It also lists the criteria `Not delivered so far:`.
   Then the **whole-range review**: invoke `/code-review:review <start_sha>..HEAD` (Skill
   tool; `start_sha` is in `active-run.json`) with `RV-RANGE: <first 12 of HEAD>` in its
   arguments and a lens for knowledge duplicated across cards. The review observer records
   that marker, and candor's clause 4 requires the record at the closing HEAD. Required:
   per-card passes never substitute, because they cannot see what changed across cards.
   With milestones, each already had its milestone review, so this pass looks for what spans
   them. ONE pass: fix its critical/high findings and its `[duplication]`/`[convention]` mediums
   through the bounded fix loop and re-run their verify commands. A commit after the review moves
   HEAD, so mark a pass over `<reviewed head>..HEAD`, the fix commits only, with the new HEAD; it
   checks the fixes, it does not hunt again. **A new critical/high in that mark stops the loop:**
   list the open findings with the pass that introduced each and ask the user (hands-off: name
   each in the report on its own `Open finding:` line and close the run as halted). Fixes that keep re-breaking mean the
   diagnosis is wrong, not the fix. Standing: agent-graded, because no script reads finding severity across passes. A skip is
   recorded, noted to the user and never asked, with
   `scripts/review-skip.sh --card range-<HEAD12> --reason "<why>"`, and the report names it on its
   own line, `Skipped: range-<HEAD12> — <why>` (no code-review installed:
   `--exempt no-reviewer-installed`, which owes no line).
   Then run BOTH completion gates, never one alone:
   - the full project check suite (catches lint/type/build regressions), run after the run's
     last commit through
     `bash "${CLAUDE_PLUGIN_ROOT}/scripts/check-receipt.sh" run --name suite -- bash -c '<whole suite>'`.
     The whole suite goes in as ONE argument: unquoted, the shell splits `a && b` and only `a`
     is recorded. It records the pass at this commit so `/git-workflow:finish` can reuse it; a
     commit after it makes the receipt stale. A failed run stays recorded when another command passes: after a mistyped
     first command, run the real suite with `--replaces-failed "<why>"`, which records both. AND
   - the **behavioral-gate** on the run's changed files —
     `"${CLAUDE_PLUGIN_ROOT}/scripts/behavioral-gate.sh" --isolate --changed "<the run's
     touched files>" [--entrypoint <bin>] [--differential 'flag::with::without']
     [--runner '<cmd>::<empty-output-regex>'] [--runner-for <lang> '<cmd>::<empty-output-regex>']`,
     run from the repo root after committing, in background Bash with `timeout: 7200000`:
     a foreground call ends by 10 minutes, a background one by 30 unless told more (CLI
     2.1.285+; from 2.1.288 in `-p`, SDK, CI and cloud only), and neither stop leaves a verdict.
     `--isolate` builds, verifies and removes its own worktree of HEAD, under the repo's
     gitignored `.cc-artifacts/task-runner/iso/`, and never touches
     the live `.env`; do NOT hand-build a checkout (`git worktree add`, `cd /tmp/…`,
     `cp .env…`, `key:generate`) — that improvisation destroyed a live `.env` once. Without
     `--isolate` the gate refuses to run in a registered run's live tree. The gate resolves a
     runner for py, js/ts, go, php, rust, ruby and java/kotlin on its own; for any other
     language pass `--runner` with the suite command and the output that means it ran
     nothing (`skills/behavioral-gate/references/runners.md`), or the run cannot close. A
     suite that runs only in a container replaces the built-in with `--runner-for <lang>`
     (`--runner` adds, and the failing host runner still decides); the isolated tree is
     `$BG_TREE_REL` from the repo root (so `/app` must mount the repo root), single-quoted
     so the gate expands it, and the suite needs its own `timeout`, because the gate's cap
     kills the `docker exec` client, not the suite inside the container:
     `--runner-for php 'docker exec -w "/app/$BG_TREE_REL" app timeout 1700 vendor/bin/pest::No tests found'`.
     The replacement must still print that language's test count, or a sibling runner's
     (`skills/behavioral-gate/references/runners.md`), or the verdict is `unverifiable-suite`. Under
     `--isolate` the verdict record lands in the live repo's `.cc-artifacts/task-runner/bg`, which
     the Stop hook reads; `--record-dir` overrides it. The repo suite may be a
     static linter that never executes the new code; the behavioral-gate is what proves
     it ran. A green suite alone does NOT close the run.
   - **No runner in the project** — `no-behavioral-coverage` because a changed language
     has no test runner here at all (React files in a repo with no JS runner) is the one
     red verdict with a recorded exit: run
     `bash "${CLAUDE_PLUGIN_ROOT}/scripts/reduction-record.sh" --kind coverage --id bg-<first 12 chars of HEAD> --reason "<which files, why no runner>"`
     for the HEAD the gate ran on, then close the run below as for a green gate.
     candor's Stop gate accepts that verdict only with that record for that HEAD. Code
     whose runner exists but has no tests is not this case: write the tests.
   - **No suite that can pass** — the project has none, it was red before this run, or it rewrites files git sees: record
     that for this HEAD the same way, `--kind suite --id suite-<first 12 chars of HEAD> --reason "<which, and why>"`.
     A suite this run broke is not this case: fix it.
   Then close the run with ONE call, from the repo root, after both gates:
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/close-run.sh" --session "${CLAUDE_SESSION_ID}"`. It counts
   the cards through `card-status.sh`, runs `coverage-close.sh` and `park-check.sh` on the registered index, checks the
   suite receipt (`check-receipt.sh check --name suite`) and the behavioral-gate record for HEAD (or the reduction recorded for either),
   and only then writes `.cc-artifacts/task-runner/gate-pass.json` itself (the counts it read from the index, never yours),
   renames `active-run.json` to `closed-run.json`, clears this session's phase sentinel and runs `run-cost.sh`. Never
   write either file or rename the run file yourself: a hand-written one draws a note, and candor sends back a pass
   close-run.sh did not write. Its exit:
   - **1, not closable yet**: no pass is written, one naming HEAD is removed, and a `closed-run.json` is active again. Fix each
     line it prints, then run it again (it re-runs coverage-close and park-check). `index:` — the index is gone, or its card
     table has no numbered row. `status:` — a cell with no status word (`complete`, `merged`, `✅` in a run started before 0.68.10):
     write the card's true status with the `card-status.sh` call the line names; never copy it into `Not delivered:`.
     `open:` — finish, park or (the user dropped it) skip the card. `unclassified:` — a card parked on no stated reason: make
     its smallest step and run its verify now, then park it with what that showed, or close it. `split-orphan:` — an index
     error to fix. `suite:` or `behavioral gate:` — that gate is not green for HEAD: run it, or fix what it
     reports; a gate `still running` is waited for, never started again. A `suite:` line naming a command that was not the
     suite is replaced with `--replaces-failed`, as above.
   - **2**: no registered run, a `closed-run.json` left by another session or an unrelated commit, or the run is another session's or branch's;
     the line says what to do.
   - **0, closed**: copy the lines it prints into the closing report as printed. `Cards:` the counts. `Coverage:` checked, or
     not checked and why (no `## Coverage` table, coverage-close's exit 3, or no taskmaster index): then say so, and do not
     call coverage a gate for this run. `Not delivered:` each success criterion with no done card (`missing:`), only some
     (`partial:`) or none at all (`uncovered:`); the run still closes. Then each skipped card on its own line, `Skipped: <id> — <why>`,
     closed but not delivered. Each parked card with its reason (group them by reason, task-execution § Hard cards). A
     `Reduced: bg-<HEAD12>` or `Reduced: suite-<HEAD12>` line when that exit was taken. Last, the `Process cost` line, what the run itself cost.
   Standing: **gate** (`scripts/__tests__/close-run.test.sh`) for what close-run.sh computes and refuses; with candor installed,
   clause 4 sends back a stop whose gate pass close-run.sh did not write, whose counts differ from the index, or whose
   closing report leaves out a `Not delivered:` criterion or a skipped card (**gate**; a line naming them for another reason
   also passes). Whether criteria are delivered is not gated: a `missing:` line only has to be named. That this step calls
   the script is agent-graded; candor's check for its `closed_by` closes that gap.
   Then print the completion report: the table (task / status / verify command / evidence), close-run.sh's lines, the
   follow-up backlog, and every recorded reduction by id and reason. When cards touched UI, the report also carries one Screens table (screen · width · before · after · not observed) per `skills/task-execution/references/ui-walk.md`, whose walk is also the `--evidence` for that no-runner record.
   The rename, not a delete: the stop after the report is where candor's clause 4 reads
   the records (reviewer, control, range, disclosure), and it retires `closed-run.json`
   when they hold. The review observer and the skip-consent note still treat it as the run,
   so a review that block asks for is recorded; every other hook reads only
   `active-run.json`, so the run reads as ended at once. Without candor nothing retires
   the closed file, and the next registration deletes it. close-run.sh run again, at the same HEAD or after a later
   commit (a fix after a send-back, a retried card), closes the same run again, its records still counting, and
   reopens it (`closed-run.json` back to `active-run.json`) when a card is open again.
   If either gate is RED, other than a recorded exit, the run is not complete: close-run.sh refuses it, and no done
   report is printed. A run may not report complete while any card is neither done, parked nor skipped.

5. Handoff — on a green completion report, if the git-workflow plugin is
   installed, ask ONE AskUserQuestion, "The run passed. What should happen to the
   branch?", offering finish's destinations directly, each with what it does:
   "Open a PR (Recommended)" — push the branch and open a pull request for review;
   "Merge locally" — merge into the base branch here, no review; "Keep the branch" —
   leave it open with a note on what is missing; "Stop here" — nothing more now,
   finish it later with `/git-workflow:finish`. Offer "Merge locally" only where
   finish's destination protocol allows it: the base is not the default branch
   (git-workflow's `branch-completion` skill, "The default branch is PR-only"); when
   unsure, leave it out. On a destination, invoke
   `/git-workflow:finish --to <pr|merge|keep>` (Skill tool): it skips only its own
   destination question, still runs every check, stops on a red suite, a critical
   finding or a confirmed secret, and asks again when the pick is not allowed there.
   Pass `--to` only when git-workflow is 0.13.3 or later (`version` in its
   `.claude-plugin/plugin.json`); with an older one, invoke `/git-workflow:finish`
   without it. Discard is never offered here; it stays behind `/git-workflow:finish`
   without `--to`. Standing: agent-graded. If tasks were parked, offer instead:
   "Retry parked tasks now" (then step 4 again, its close-run.sh call included) / "Stop here" — one offer, not both. Headless: print the
   exact next command.

**Goal marker** (`Goal: true` in `00-INDEX.md`) — hands-off
execution per the task-execution skill. The step-1 run plan is displayed, then execution
proceeds without waiting. The step-5 green branch-finish gate is
EXEMPT from take-Recommended — under Goal it ALWAYS resolves to "Stop here" regardless of
which option is labeled Recommended (never auto-run branch merge/PR). The parked "Retry
parked tasks now" offer is bounded to one auto-retry on forward progress (a task moved
parked→done), else auto-take "Stop here" and surface the parked list. What Goal never
suppresses (halts, the full-suite + behavioral-gate completion gate, a paid call's cost
confirmation) is listed once, in `skills/task-execution/references/boost-execution.md`, whose
"full-suite completion gate" is step 4's pair: the suite and the behavioral-gate.
