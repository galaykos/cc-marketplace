# Dispatch selection — S-card batching and the recommended mechanism

Read expands no variables: a `parts/…` path on this page is under this plugin's folder, the one that holds
the `skills/` directory this file is in.

Two computations `parallel-planning` runs once levels, disjoint groups, and the critical
path are known. Both are recommendations: the user picks, per the rules at the end.

## S-card batching — the BATCH verdict

A lone S task is INLINE (delegating one S task spends more on spawn than on work).
That is right for ONE S task and wrong for a *cluster* of them: the spawn tax a single
delegation cannot justify is amortized when one agent runs several disjoint S-cards.

Form batches per level, after disjoint grouping:

1. **Group by resolved worker.** Take the level's file-disjoint S-cards and group them by
   the worker their `Agent:` tag resolves to (`task-execution/references/routing.md`).
   Mixed-tag S-cards are **never** co-batched — a batch dispatches to ONE worker, so
   mixing tags would silently discard per-card specialist routing. Same-tag (or all
   `generic`) only.
2. **Threshold.** A same-worker disjoint group of **≥3** S-cards becomes a BATCH. A group
   of 1–2 stays INLINE (too small to amortize a spawn).
3. **Cap.** One batch holds at most **8 S-members** (S weight 1 each → weight ≤8 ≈ one L).
   A larger cluster splits into multiple batches of ≤8.
4. **Never spans levels.** All members share one dependency level; a batch is disjoint
   from every other concurrent unit in that level.

### The concurrency gate — the win exists only concurrently

A batch runs its members **sequentially** inside one agent. Sequential-in-a-subagent is
**slower** than sequential-in-the-main-thread (it adds a spawn plus a per-card re-verify
on return). The speedup is real ONLY when the batch runs **concurrently with a sibling
dispatch** at the same level. Therefore:

- Fire BATCH only when the level has **≥2 concurrent units** — two or more batches, or a
  batch alongside a delegate group. Their implementations overlap; wall-clock ≈ the
  largest concurrent unit.
- A **lone** batch (the only work at its level, no sibling dispatch) stays **INLINE** — a
  single agent booting to run cards sequentially is strictly slower than running them
  inline. Do not batch it just because ≥3 S-cards exist.

### Arithmetic

Critical path for a batched level = the summed weight of its **largest concurrent unit**
(largest batch or delegate group), not the level's total. State what each batch runs
concurrently with. A batched level clears the ≥1.5× delegate bar only via that concurrency
— never on "amortized spawn" alone.

### Output

    Level 0: tasks 01-06 — 6 disjoint S (generic) — BATCH ×2, 2 agents (3 each, concurrent)
    Level 0: tasks 01-03 — 3 disjoint S (generic) — INLINE (lone batch, no concurrent sibling)

## The `Dispatch:` recommendation

`parallel-planning` emits one run-level recommendation:

    Dispatch: default            # the task-execution path
    Dispatch: workflow-tracks    # the --tracks path

- `default` — the `task-execution` serial spine. Its per-level `INLINE` / `DELEGATE` /
  `BATCH` verdicts already decide where subagents run **within** it; "subagent-parallel vs
  serial-inline" is emergent from those verdicts, not a separate mechanism.
- `workflow-tracks` — recommend when **≥2 dependency-independent, file-disjoint milestones**
  are track-eligible (the existing `track-orchestration` eligibility rule, `references/
  eligibility.md`). Otherwise `default`.

| Graph shape | `Dispatch:` |
|-------------|-------------|
| ≥2 independent, file-disjoint, track-eligible milestones | `workflow-tracks` |
| Everything else (flat list, single milestone, shared-file milestones) | `default` |

## How the runner honors this

The plan shows the verdicts; the user picks how the cards run, in the start round of a plain
`/ccm-work:run` (`task-execution/references/run-start.md` § Ask first) or in step 4 of
`/ccm-work:dry-run`. One question, "How should these cards run?", with the options that apply:

- **"One after the other"**: each card is checked before the next starts, and on a per-card run each gets
  its own review. The slowest; no extra agents.
- **"Delegate as planned"**, when a level says DELEGATE or BATCH: name the levels, the agent count and the
  estimated speedup. Every agent is billed and reads the repository again, and on a per-card run a
  delegated group's cards get no review of their own (a batch's do).
- **"Milestones side by side in worktrees"**, when the recommendation is `workflow-tracks`: name the
  milestones. The fastest for independent milestones and the most agents; needs a branch of its own and a
  clean tree, and makes temporary worktrees and branches that go once they are merged.

Mark the one the arithmetic supports (Recommended), with its number. When every level is INLINE there is
nothing to pick: the plan names the coupling. No answer: nothing is delegated and no card starts.

- **Hands-off** (`task-execution/references/boost-execution.md` § Who turns it on): take the recommended one
  and log it.
- **Preconditions (every case):** `workflow-tracks` engages only with a **non-base run
  branch + clean tree + per-milestone `Files:` sets**. One unmet: do not offer it, and say which is missing.
  One that fails after the pick is asked again, as one after the other or as planned; hands-off downgrades to
  `default`. Either way record it with
  `parts/task-runner/scripts/reduction-record.sh --kind dispatch --id <milestone|run> --reason "<why>"` and
  name it in the run report: the completion gate blocks a report that omits it.

Override + boundaries:

- **Explicit flags win.** A user `--tracks[=N]` forces tracks under
  `track-orchestration`'s own preconditions, which ask or refuse on a base branch or a dirty tree.
- **`--crew` is orthogonal** — a quality flag, not a dispatch flag; it never affects the
  `Dispatch:` computation and is honored independently.
