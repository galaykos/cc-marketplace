---
name: task-execution
description: Use when executing a list of defined tasks (/ccm-work:task cards, a plan's sequence) — one task at a time, scope locked, bounded implement-verify-fix loop per task, status tracking, halt-with-evidence instead of drifting.
---

## The contract

One task in progress at any moment. Its definition — the files, the change, the acceptance
criteria, the verify command — is the whole world until it passes or is formally parked.
Starting task N+1 while task N is unverified is the root of "90% done" projects that don't work.

## Step 1: register the run

However this skill was reached, the orchestrator (never a delegated worker) runs, before the
first task, `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/register-run.sh" --index <00-INDEX.md> --session "${CLAUDE_SESSION_ID}"`
(an inline list: `--slug <name>`; the user wants the default branch: `--stay`). Unregistered, the review observer and ccm-guard's completion
clause are silently off. A repeat call for one index resumes it. Then, before the first card,
apply `references/run-start.md` § Review mode: range is the default.

## Scope lock

- Touch only files the task lists (plus files the verify command itself demands, e.g. a
  missing test fixture). Wanting to IMPROVE an unlisted file is a signal, not an errand:
  record a follow-up task in the index/backlog, continue. But evidence the current change
  BREAKS an unlisted file is a mis-scoped/blast-radius signal → halt-with-evidence or flag the orchestrator, never a silent follow-up (detection points in `references/routing.md`).
- "While I'm here" is banned. Adjacent dead code, tempting refactors, unrelated
  bugs — record, do not touch. The diff should read as exactly that task, nothing else.
- If the task is mis-specified (wrong file, impossible criterion), do not silently
  reinterpret it — halt, state the mismatch, fix the definition, then execute the corrected task.
- A card's `<facts>` are a snapshot from the day it was written. Where one disagrees with the code
  today (a moved path, a changed signature, a `<current>` quote that no longer matches, a convention
  the tree dropped), the code is right: work from the code and name each stale fact in the report.
  If the disagreement changes what `<must>`, `<must-not>` or a `<criterion>` asks for, that is the
  mis-specified case above (recorded).

## The inner loop (bounded, Ralph-style)

Per task, loop — but with a hard ceiling:

1. Implement the change the task describes. Inline, first Read every `<skill>` SKILL.md the card names.
2. Run the task's verify command — the exact command, not a cheaper stand-in.
3. Pass → on a range run, flip. On a per-card run, run the negative-control gate before flipping (`references/negative-control.md`)
   with `--record-dir .cc-artifacts/task-runner/nc --card <cardId>` — the pass record lands
   mechanically, and the completion gate (ccm-guard's clause 4, when installed)
   refuses a clean stop when done cards outnumber nc records: `discriminating` → flip; `vacuous`/`invalid-control` → back into this
   loop (no teeth); exit 5 → halt, or `--mutate` when `--auto` found no edit (that page). Manual/visual: `--skip "<reason>"`, same flags; it files a reduction whose id, `nc-<cardId>`, the closing report must name.
4. Fail → diagnose from the actual output, fix, go to 2.
5. **Three failed fix cycles → halt the task.** Before halting, make ONE bounded dispatch to
   `ccm-work:debugger` if installed, its prompt saying "diagnosis only, edit nothing" (the agent
   holds Write and Edit), and attach its diagnosis to the evidence — three failures
   mean the DIAGNOSIS is wrong, not the fix, and a fourth attempt from this thread repeats the
   same wrong premise. No new loop: the halt happens either way. Report
   what was tried, the exact failing output, and the hypothesis. A fourth blind attempt is where
   corruption starts: deleted assertions, weakened criteria, hallucinated fixes.

Never make the loop pass by weakening the check: no skipping tests, no editing acceptance
criteria, no swapping the verify command, no `|| true`. The check is the task; gaming it is
failing it silently.

## Reviewer pass (per task)

On a per-card run (`--per-card` or `--crew`; `references/run-start.md`), after the task's verify command passes — before its status flips — run a conditional reviewer pass on a **directly-dispatched** card's diff (a parallel-group/track leaf gets none — `references/reviewer-routing.md`):

- **code-reviewer** (ccm-code plugin): every task's diff, no condition.
- **ui-ux-reviewer** (ccm-design plugin): only when the diff touches UI files — components, styles, templates.
- **architecture-reviewer** (ccm-work plugin): only structural tasks — new modules, boundary or API changes.
- **security review** (ccm-code plugin): only on tasks touching auth, input validation, or dependencies — a review-only `security-engineer`.

Each fires only if its plugin is installed; a missing reviewer is not a failure, but it is
never silent — record it with `parts/task-runner/scripts/review-skip.sh --card <id> --exempt
no-reviewer-installed`. A reviewer pass dropped for any other reason is a DISCRETIONARY skip:
record it with `--reason "<why>"` (noted to the user, never asked) and name it in the completion
report on its own line, `Skipped: review of <id> — <why>`. The completion gate (ccm-guard's clause 4 — when installed; without it this paragraph is prose) counts reviewer records against done cards and
refuses a clean stop when they are short or when a recorded skip went undisclosed.
**Concurrent by default:** the resolved read-only reviewers dispatch as ONE concurrent batch over the card's diff file; a `Bash`-holding reviewer (security-engineer)
runs serially outside it (`references/reviewer-routing.md` § Concurrent dispatch, § Diff delivery — baseline behavior, not `--crew`-gated). Plus the card's
`Agent:` tag adds a primed domain reviewer per `references/reviewer-routing.md`, augmenting the four above (dedup duplicates; a tag route may suppress the baseline gate
it subsumes, e.g. security); the opt-in `--crew` flag additionally runs a sequential test-only `test-engineer` authoring pass per `references/crew.md`.

**Announce the tier once at run start, boosted or not.** Standard:
`▷ Standard run — workers inherit the session model (<model>) · effort: <effort>`.
The boosted form and its marker parsing: `references/boost-execution.md`.

**Role-tier floor:** `references/reviewer-routing.md` § Role-tier floor.

**Upgraded statement:** when `00-INDEX.md` carries a `## Upgraded statement` blockquote
(the `> `-prefixed section task-cards writes), read it as binding context for every task
— it sharpens the shared goal, never a license to widen, drop, or reinterpret a card;
cards stay the sole scope authority, and halt-with-evidence applies as written. No such section → nothing extra to read.

**Extreme Boost:** an `Ultra: true` / `Goal: true` marker in `00-INDEX.md` escalates
the reviewer, worker and code-redteam dispatches, adds a code-redteam pass over the
produced diff, and under `Goal:` auto-takes the pipeline gates (a `Goal:` carrying
`boost=off` auto-takes only: no escalation, no panel). Tier resolution, the
malformed-marker fallback, the run-start announcement, and what Goal never suppresses:
`references/boost-execution.md`.

**Range verification (the default):** under `Verify: range` in `00-INDEX.md`, or with no index and
neither flag, the worker verifies via
`parts/task-runner/scripts/check-receipt.sh run --name card-<id> --`, your re-verify is its `check`, and a card gets
no negative control or reviewer pass. Close adds one code-redteam round (`RT-LENS: teeth-<head12>`)
and runs the suite once, by receipt. The procedure is this skill's `references/range-verification.md`.

Check each critical/high finding against the code (read the reviewer's saved return, Glob `rv/return-<card>@*.md`, not the summary in context).
One that holds sends the task back into the fix loop; one that does not is rejected, with the reason in the report. Each such round counts toward the SAME three-cycle ceiling as verify failures (under `--crew`, the crew loop
uses its own fresh budget) — so the reviewer pass cannot loop unboundedly. Medium/low findings go to the follow-up backlog, except `[duplication]`/`[convention]` mediums, fixed in the card (`references/reviewer-routing.md` § Card-contract inject); after a reviewer-driven fix,
re-run the verify command before re-review. Accessibility findings and `/ccm-design:audit` deferrals are the exception: they
close in the run, fixed or recorded (`references/reviewer-routing.md` § UI diffs).

## UI card groups: walk at close

When a milestone (else the run) whose diff touches UI closes, the ORCHESTRATOR — never a worker (no MCP tools) — walks
the changed screens from built assets, signed in through the spec's walk access, never the user's credentials: 1280 and
375 with an overflow probe, keyboard, console, reduced motion. One Screens table closes it; a skipped walk is recorded.
Procedure: `references/ui-walk.md`. Standing: recorded.

## No unbounded outer loop

The infinite outer loop of the Ralph pattern is not adopted: self-looping amplifies drift.
The outer loop is the task list itself: finite, ordered, visible. A halted task stays halted until its definition is fixed — never silently retried.
When every task is done, parked or skipped, the run ENDS with a report, no self-restart.

## Sequencing and status

- Execute in index order, respecting `<depends-on>`; parallel groups (and disjoint
  same-worker S-card batches) may be delegated ONLY if file sets are disjoint — else serial.
- Status lives in one place (the index `00-INDEX.md`; set it with `parts/task-runner/scripts/card-status.sh`, run command step 3): pending → in_progress (exactly one) → done | parked (reason: detail) | skipped. Task definitions stay immutable during the run, bar a mis-specified one being fixed.
  `skipped` is a card deliberately not built (the user dropped it, or a decision made it moot), never a hard card (that parks on
  evidence): closed, so progress and the close count it finished, but not delivered, so its criteria stay in `Not delivered:`.
  Write it with `--to skipped --detail "<why it was dropped>"`; card-status.sh refuses a skip with no detail.
  The cell starts with that word (`done (<sha>) — note`); readers parse only the first word.
- A parked task never blocks unrelated tasks; dependency-blocked tasks are marked `blocked` (`card-status.sh --to blocked --detail "by <id>"`), not attempted anyway.
- DEVIATION LEDGER: execution departing from the task/plan — different approach, extra
  file, an unmentioned edge case — gets one line at the task's status entry: what
  deviated, why. Unwritten deviations resurface as review surprises. Standing: recorded.

## No status theater

Write no status dashboard, run board or progress page: the index is the single
record, and a written page goes stale. The user's `/task-board` pane only re-reads it. HTML artifacts
are for content that earns the medium (mockups, walkthroughs); a table a message can carry is
not a file. Status is written only to the index. Standing: recorded.

## Drift tripwires

Stop and re-read the current task the moment any of these appears:

- An edit touching a file the task does not list.
- Rewriting the goal in softer words than the acceptance criteria use.
- Running a different verify command than specified — "faster" or "basically equivalent".
- Working on something because it is interesting, not because it is the task.
- Attempt-churn: ~30 minutes (or one context-refill) in a cycle with no new information — a failed cycle.

## Delegating parallel groups

Only the main `/ccm-work:run` orchestrator routes and delegates; a delegated worker
is a leaf that executes and never re-routes. Per card the runner follows
`references/routing.md` steps 1-6: resolve the tag's worker, arm its scope file, paste the
discipline preamble, dispatch, then on return the scope check, its own re-verify and, on a per-card
run, the negative-control. A subagent's "done, tests pass" is a claim; the runner's own verify (plus,
on a per-card run, that teeth check) is the evidence. One failed re-verification sends the task back; a second reclaims it inline.

## Hard cards: park on evidence

A forecast ("too large", "infeasible") parks nothing. Preamble clause 10 binds you too.

- A parked status opens with its reason: `evidence` (a real attempt's failing output), `misspec`, `needs-user`, `split`
  or `guard` (a refused call, no fix named), as `parked (evidence: 3 cycles, <line>)`. A return parked on a forecast is
  re-dispatched once with "attempt the first step"; a second is the second strike.
- A **split**: check the children's files are disjoint, append each as the next-numbered card and, where the
  index has milestones, to the parent's milestone `Cards:` line, mark the parent `parked (split: <numbers>)`, re-run it against its unchanged verify once they close. A third level of splits parks `needs-user`.
- **The spec was wrong too** (a mis-specified card of a set that has one): taking a criterion away, all or part of it,
  or going against a user decision is theirs: ask before touching the card, or hands-off or headless park it `needs-user` as it is.
  Else fix the card and, before it runs, load `ccm-work:coverage-check` and follow the amendments page it names: a
  dated line in the spec, its lint, the cards and coverage row it reaches. No spec,
  or no such page: the card's fix is all. Standing: recorded.
- At close, `parts/task-runner/scripts/park-check.sh --index <index>` lists parks with no reason (gate where run; a reason's truth is
  recorded); each gets its first attempt.

## Evidence format

Evidence recorded per task is literal: the exact command as run, its exit code, and
the last relevant output lines. Manual checks ("dialog renders centered") are recorded as
manual, with what was observed; "Verified ✓" alone is not evidence.

## Milestone close (serial path)

An index with milestones runs milestone by milestone in index order (a parallel group never spans
two), and the project's full check suite runs when a milestone's last card lands, before the next
starts: a milestone is sold as shippable alone, and per-card checks miss what cards break in each
other. Red → the bounded loop on the card that broke it, or halt. Green → one milestone review (`references/reviewer-routing.md` § Milestone review). Side-by-side milestones are
`--tracks`. Under `Verify: range` the milestone
review follows the last card and the suite runs at the run's close only (`references/range-verification.md`). Standing: recorded — `plan-overlap.sh --dir` levels the whole set, blind to milestones.

## Completion protocol

The run is complete only when:

1. Every task is done, parked-with-reason, or `skipped` and named in the report — none skipped silently.
2. One **whole-range review**, before the gates: `/ccm-code:review <start_sha>..HEAD` with `RV-RANGE: <HEAD12>` in its
   arguments (`start_sha` is in `active-run.json`; `references/run-close.md`). Per-card passes never substitute: they cannot
   see what changed across cards. A skip is a `review-skip.sh --card range-<HEAD12>` record and a `Skipped:` line.
3. The project's full check suite passes at the end (local passes can compose into a global
   failure) AND the **behavioral-gate** actually runs the produced code (`parts/task-runner/scripts/behavioral-gate.sh
   --isolate --changed <run's files>` in background Bash, `timeout: 7200000`, never a hand-built checkout) — the repo suite may be a static linter that never runs new code.
   `/ccm-work:run` runs neither drift check: `/ccm-work:finish` runs **ccm-work:drift-review** (diff vs. what was ASKED; no suite checks that); run `/ccm-code:drift` by hand.
4. The final report is a table: task / status / verify command / evidence line, plus the
   parked list grouped by reason, one line per skipped card, `Skipped: <id> — <why>`, and the follow-up backlog
   collected by the scope lock, plus every UI group's Screens table.
