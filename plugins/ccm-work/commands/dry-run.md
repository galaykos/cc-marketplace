---
description: Dry-run parallelization plan — dependency levels, parallel groups, subagent count, speedup estimate, inline-vs-delegate verdict. No execution.
argument-hint: [index-path | tasks-dir | plan-doc | inline-list]
---

Run the parallel-planning skill from this plugin on $ARGUMENTS (a taskmaster
`00-INDEX.md`, a tasks directory, a plan document, or an inline list. Empty: the
`.cc-artifacts/taskmaster/tasks/*/00-INDEX.md` with open cards, or an older project's under
`taskmaster-docs/tasks/`; more than one, ask which, headless list them and stop; none: ask for the
list, headless print the argument hint and stop).

1. Build the dependency graph and per-task file sets from the list. For a directory of
   cards, run `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/plan-overlap.sh" --dir <cards dir>` and
   take its `level N:`, `overlap:` and `no-files:` lines as given.
2. Compute levels, parallel groups, critical path, and the speedup estimate
   per the skill's model — show the arithmetic, not just the verdict, and
   label every speedup figure `(heuristic, unmeasured)`.
3. Output the run-plan table (level / tasks / mode / agents / est. wall-clock)
   and the one-line verdict with its reason, plus the run-level **`Dispatch:`**
   recommendation (`{default, workflow-tracks}` — see
   `skills/parallel-planning/references/dispatch-selection.md`). `BATCH` levels
   and the `Dispatch:` line are part of the same computed plan.
4. Do not execute yet. Ask how to go on (AskUserQuestion), each option with what it
   gains and costs from the table: "Run now with this plan" / "Run now, one card after the
   other" / "Stop here" — nothing starts and the plan stays on screen. Mark the one the
   verdict supports (Recommended). In the same round ask every question of
   `skills/task-execution/references/run-start.md` § Ask first that is still open, except dispatch,
   which this one settles; each is its own question and counts only when the user picks a run.
   On a run, first register it —
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/register-run.sh" --index <00-INDEX.md> --session "${CLAUDE_SESSION_ID}"`
   plus `--branch <name>` or `--stay` as answered
   (an inline list: `--slug <name>`; an exit 5: `skills/task-execution/references/run-start.md` § Registration); unregistered, the review observer and ccm-guard's
   completion clause stay silently off — then proceed exactly as `/ccm-work:run <list>`
   would after its start round, using the picked machinery (`default`, or `workflow-tracks`
   when the plan had it and the user picked the plan) with the per-level `INLINE`/`DELEGATE`/`BATCH`
   verdicts as the within-run schedule. Print the bare command only when headless.

**Hands-off** — only when the user typed a hands-off word in this request is step 4 answered for them, with
the computed verdict: register the run as above and proceed as `/ccm-work:run <list>` would, no prompt; halts and
the completion gate still surface. A `Goal: true` line in the list's `00-INDEX.md` is not that:
`skills/task-execution/references/boost-execution.md` § Who turns it on.
