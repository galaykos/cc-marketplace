---
name: track-orchestration
description: Use when /ccm-work:run is invoked with --tracks[=N] — independent milestones as concurrent worktree-per-milestone tracks in dependency waves, merged by a sole-writer orchestrator. Not for serial runs (task-execution).
---

## What this is

The `--tracks` execution mode. One main-thread orchestrator (this skill) runs the
**independent milestones** of a `00-INDEX.md` as concurrent tracks — each a subagent in
its own git worktree — to cut wall-clock. The serial one-card-at-a-time path
(`task-execution`) is the default; `--tracks` is opt-in.

Read `references/algorithm.md` for the step-by-step algorithm and the exact git and
dispatch commands, and `references/eligibility.md` for how milestone independence is
computed. This file is the contract those references implement.
Every `parts/…` path in this skill and its references is under `${CLAUDE_PLUGIN_ROOT}`.

## The contract

- **Sole index writer.** Only this orchestrator writes `00-INDEX.md`. Track-workers
  never write it, and it never travels into a worktree (it lives in gitignored
  `.cc-artifacts/taskmaster/`, older projects `taskmaster-docs/`). Per-track/per-card
  status is written by the orchestrator **between waves** — a wave is a blocking batch, so
  status cannot update mid-wave; race-freedom comes from the single sequential orchestrator,
  not from locking.
- **Strict dependency waves, not rolling.** Fan-out is fork-join: a Workflow `agent()`
  batch returns when all its tracks have. Without that tool, one message of Agent calls starts
  the wave in the background, and you wait for every track's completion notification.
  Milestones therefore run in waves — launch
  every currently-launchable eligible milestone (deps already merged) as ONE batch,
  await the whole batch, merge the greens, then compute the next wave. There is no
  merge-on-green-mid-flight.
- **Milestone-level eligibility.** A whole milestone is track-eligible or it is not
  (never split its cards — that inverts dependencies). Non-eligible milestones — those
  that share a file with another candidate, touch a shared/registry file, hold a card
  tagged `asset` or naming an MCP tool (`mcp__…`; track workers hold no MCP tools), or
  still have an unmet dependency — run **serially in the main tree by the orchestrator**, in
  dependency order, interleaved with the waves.
- **One worktree + one branch per track.** Named `<run-branch>-track-<slug>` where
  `<slug>` is a git-ref-safe milestone slug. The orchestrator creates the worktree and
  its `<wt>/.cc-artifacts/task-runner/` directory before dispatch. (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Track-worker dispatch

Each track-worker is a leaf subagent. Its dispatch prompt carries:

- the milestone's card **text** inline (workers never read the gitignored index),
- the worktree **absolute path**, and the rule that a subagent's cwd resets between bash
  calls — so **every command must be pinned** (`git -C <wt> …` or absolute paths),
- the delegation-contracts **discipline preamble** verbatim,
- the instruction to run its cards **inline** — no per-card specialist routing (a leaf
  cannot spawn sub-workers or see the agent registry; per-card routing is a serial-mode
  feature only), and **never** to write `00-INDEX.md`,
- the instruction that each card runs the **per-card negative-control** before it is
  reported done — `task-execution`'s inner-loop step 3 gate (`task-execution/references/
  negative-control.md`, same script and standard exemptions). The merged-branch final gate
  (below) is a run-level backstop, not a per-card teeth check, so the control must run
  inside each track (not under `Verify: range`: § An index that already carries it),
- under ultra, the `model` and `effort` (Agent tool: only when it lists `effort`, CLI 2.1.292+) from the index
  marker — read BOTH, tier from `Ultra:` when present ELSE from `Goal:` (a lone `Goal:`
  still escalates; an older index may carry `Goal:` alone; `Goal: true (boost=off)` sets
  no tier and fires no red-team, bar the range teeth lens (§ An index that already carries
  `Verify: range`) — autonomy only), resolved per
  task-execution/SKILL.md's rule and passed as `agent()` parameters, never as prompt prose.
  The same resolved tier is passed into the **code-redteam** pass this path fires at the
  merge gate — that skill never reads the index, so an unpassed tier runs it native.

The worker **commits** its milestone's work to its track branch and returns a compact
evidence report: touched files, verify evidence, and the commit sha — or a park reason.
A worker that comes back with no report (`null` from `agent()`, or a stall or error from the
Agent call) is parked with `evidence`. No dispatch has a wall-clock timeout, only the host's
stall window (`references/algorithm.md` §2 step 3), so a worker that keeps working holds its wave.

## Status the orchestrator writes

Between waves, the orchestrator writes each track milestone's state on one `Status:` line
directly under its milestone heading in `00-INDEX.md`, from the line's first character,
replacing the one it wrote before. This list is the line's vocabulary; a serial milestone gets
no `Status:` line, its cards' cells carry its progress. The per-track lifecycle is:

- `Status: queued` — eligible, waiting for a free slot or an unmet dependency to merge.
- `Status: running(worktree)` — dispatched to a track-worker in its worktree this wave.
- `Status: merged (<sha>)` — its branch merged clean into the run branch; written only once
  the merge commit exists (`references/algorithm.md` § Merge step 3), never at the wave's end.
- `Status: parked (<reason>: <which>)` — the worker's own park reason, or `evidence` for a
  merge conflict, an undeclared overlap or no report; retained for inspection and listed in the
  backlog.

A track state never goes in a card's Status cell: there announce and scope count it open,
coverage-close and park-check name it (exit 1), and index-lint FAILs it. Each card's cell keeps
the card vocabulary, written through `parts/task-runner/scripts/card-status.sh`: a merged milestone's cards
`done` once its merge commit exists, a parked track's cards `parked` with the same reason as its
`Status:` line (the worker's, or `evidence` for a conflict, an overlap or no report).

## Merge, park, and partial failure

- Before merging a green track, diff its worktree's **actually-touched** files
  (`git -C <wt> diff --name-only`) against the milestone's declared file-set. Any
  undeclared file overlapping another track → **park** the track (do not merge).
- A textual merge conflict → **park** with the conflicting files as evidence; never
  auto-resolve (a conflict means the disjoint guarantee was violated — surface it).
- Partial failure: merge the greens, run the serial milestones, run the final gate on
  the merged result, and report parked/timed-out tracks (and dependents blocked behind
  them) as a follow-up backlog. If the merged set is empty or a parked root cascades the
  whole graph, report the run **failed / no-op** — never a green completion.

## Coverage records on this path

The completion gate (ccm-guard's clause 4, when installed) counts per-card reviewer
records against done cards, and the tracks
path is where they are easiest to forget: a track worker is a leaf and dispatches no
reviewers at all (`task-execution/references/reviewer-routing.md` § Tracks). So the ORCHESTRATOR records
them — the worker cannot:

- every card executed inside a track leaf → `parts/task-runner/scripts/review-skip.sh --card <id> --exempt leaf`
- every card the orchestrator reviews itself on the serial milestones → the reviewer
  dispatch carries `RV-CARD: <id>` and is observed automatically
- any reduction forced by preconditions — a downgraded dispatch, a degraded red-team →
  `parts/task-runner/scripts/reduction-record.sh --kind <dispatch|redteam> --id <ref> --reason "<why>"`,
  which also makes naming it in the report mandatory
- the per-card **negative-control** records, which the gate counts the same way: the leaf
  RUNS the control but must be told to write it to the MAIN repo's
  `.cc-artifacts/task-runner/nc` by absolute path, because that dir is gitignored and a
  worktree-local record merges nowhere (`references/algorithm.md` § Dispatch item 6)

Without these records a tracks run blocks at completion having done nothing wrong. Records
written before the run registered are ignored. Under `Verify: range` the leaf exemptions, RV-CARD
reviews and negative-control records are not owed (below); a reduction is still recorded.

## An index that already carries `Verify: range`

`--tracks` writes no `Verify: range` line (task-execution `references/run-start.md` § Review mode), but an overseer brief or
the spec can put the exact line above the card table. ccm-guard's clause 4 then reads the run as
a range run: no per-card control or review is owed, and, when the range changed code, a teeth
lens over the range is. So:

- **No per-card records.** Leave the control out of each track-worker's prompt
  (`references/algorithm.md` § Dispatch item 6); the worker still runs each card's verify,
  commits and reports. Run serial milestones per the task-execution skill's
  `references/range-verification.md` § Per card. Write nothing to `nc/` or `rv/` for any
  card, leaf exemptions included: the clause counts no per-card `nc/` or `rv/` record under the line.
- **The close follows range-verification § At close**, in its order, before `close-run.sh`: the
  whole-range review; ONE code-redteam round over the range whose teeth refuter's prompt
  opens `RT-LENS: teeth-<HEAD12>`, boosted, unboosted or `boost=off` (a boost adds its
  correctness and security lenses and the completeness critic: the full panel); the suite once
  by receipt; the behavioral gate.

Standing: the teeth-lens record is a **gate** with ccm-guard installed (clause 4 blocks the close
of a range that changed code without it, or a recorded red-team reduction); the rest of this
section is **agent-graded**.

## Final gate and the red-gate protocol

After all tracks merged and serial milestones ran, run one full project check suite on
the merged run branch, through `parts/task-runner/scripts/check-receipt.sh run --name suite` (the close reads its receipt). Disjoint files do **not** prevent semantic breakage, and each
track's in-worktree green was verified against a base that lacked the other tracks — so
per-track green is stale after merge. Therefore:

- Before it, the whole-range review (`task-execution` § Completion protocol, item 2).
- **Retain** every track branch and worktree until the final gate is green.
- On a **red** final gate over cleanly merged tracks, do **not** auto-rollback: report
  the failure and **preserve** the run branch + all track branches + worktrees so the
  user can bisect which track's change broke integration.
- Only after a **green** final gate, close the run with `parts/task-runner/scripts/close-run.sh` (task-execution
  `references/run-close.md` § The close; `references/algorithm.md` § 3). On its exit 0: delete merged track branches, remove their
  worktrees, then hand off to `ccm-work:finish` on the single run branch.

## Preconditions, cleanup, and degradation

- **Run branch.** Tracks require a dedicated non-base run branch and a clean main tree.
  If invoked on a protected/base branch (master/main) or a dirty tree, create or require
  a run branch first, or refuse with guidance — track merges must never land on a base
  branch and must reach the `ccm-work:finish` gate.
- **Ownership + liveness.** Write a `.cc-artifacts/task-runner/tracks-run-<id>.lock` marker.
  Worktrees live under `.claude/worktrees/`. Cleanup and orphan detection touch **only**
  worktrees/branches in this run's `<run-branch>-track-*` namespace, cross-checked
  against `git worktree list`; foreign worktrees and any other live run's worktrees are
  never targeted. Parked/dirty worktrees are retained (never `--force`-removed) so
  evidence survives. The guard is one-directional: it stops this run touching another
  owner's trees, not the reverse. Name the run's live track worktrees in the
  halt/handoff report: the harness's `ExitWorktree` keep-or-remove prompt covers
  `.claude/worktrees/` too, and the user cannot otherwise tell which trees a mid-flight run needs.
- **Degradation / kill-trigger.** If the index lacks per-milestone `Files:` sets, or
  0–1 milestone is eligible, warn and fall back to the serial `task-execution` path. If
  worktree/merge orchestration proves flaky in practice, `--tracks` degrades to a
  warning + serial run — the default path is always available.
