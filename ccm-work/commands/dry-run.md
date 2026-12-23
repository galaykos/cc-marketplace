---
description: Dry-run parallelization plan — dependency levels, parallel groups, subagent count, speedup estimate, inline-vs-delegate verdict. No execution.
argument-hint: [index-path | tasks-dir | plan-doc | inline-list]
---

Run the parallel-planning skill from this plugin on $ARGUMENTS (a taskmaster
`00-INDEX.md`, a tasks directory, a plan document, or an inline list; default:
the most recent `.cc-artifacts/taskmaster/tasks/*/00-INDEX.md`, or an older project's `taskmaster-docs/tasks/`;
none: ask for the list, headless print the argument hint and stop).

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
4. Do not execute yet. Offer the next step as a selectable choice
   (AskUserQuestion): "Run now with this plan (Recommended)" / "Stop here".
   On "Run now", first register the run —
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/register-run.sh" --index <00-INDEX.md> --session "${CLAUDE_SESSION_ID}"`
   (an inline list: `--slug <name>`; `--stay` and an exit 5: `skills/task-execution/references/run-start.md` § Registration); unregistered, the review observer and ccm-guard's
   completion clause stay silently off — then proceed exactly as `/ccm-work:run <list>`
   would from its step 1, using the computed run-level machinery (the `Dispatch:` pick — `default` or, at this
   confirmation, `workflow-tracks`) with the per-level `INLINE`/`DELEGATE`/`BATCH`
   verdicts as the within-run schedule. Print the bare command only when headless.

**Goal marker** — when the list's `00-INDEX.md` carries `Goal: true` (hands-off),
the step-4 AskUserQuestion is auto-taken to the computed
verdict ("Run now with this plan"): register the run as above, then proceed exactly as
`/ccm-work:run <list>` would, no prompt. Halts and the completion gate still surface.
