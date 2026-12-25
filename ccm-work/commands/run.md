---
description: Execute a task list with scope lock, bounded verify-fix loops, and a full-suite completion gate
argument-hint: [tasks-dir-index-or-list] [--tracks[=N]] [--crew] [--per-card] [--sweep]
---
<!-- host-ok --> Shares its name with the host's /run, which launches and drives the project's app; this executes a task list.

Invoke the task-execution skill from this plugin and run the task list in
$ARGUMENTS — a taskmaster `00-INDEX.md` path, a tasks directory, a plan's task
sequence, or an inline list. If no argument, look for the most recent
`.cc-artifacts/taskmaster/tasks/*/00-INDEX.md` (older projects: `taskmaster-docs/tasks/`); if none exists, ask for the list (headless: print the argument hint and stop).

This page parses the arguments, picks the path and names the page each step reads, loaded when that step comes.
Paths below are under `${CLAUDE_PLUGIN_ROOT}`. Those pages are read with Read, which expands no variables: in them, the
variable for this plugin's root stands for that directory and the one for the session id for `${CLAUDE_SESSION_ID}`.

## Arguments and the path

**`--tracks[=N]`** — if `$ARGUMENTS` includes `--tracks`, establish the run branch first
(`track-orchestration`'s run-branch precondition), then register the run on it with step 1's
`parts/task-runner/scripts/register-run.sh`, again if a route registered earlier: ccm-guard's completion clause
and the spawn cap apply a run only on the branch it registered on. Then run via the
`track-orchestration` skill from this plugin instead of the serial path below:
independent milestones run as concurrent git-worktree tracks. `N` is clamped to
`[1,6]`; `--tracks=1` warns and runs serial; `--tracks=0`, negative, or non-integer is a
usage error (do not run); bare `--tracks` uses the default cap `min(eligible, 4)`. With
no `--tracks` — or when the index lacks per-milestone `Files:` sets or has 0–1 eligible
milestone — run the serial `task-execution` path below.

**`--sweep`** — an at-scale mechanical change (a codemod, a rename, "replace every X with Y") rather than a task
list, bounded by a residual gate instead of a card count: `skills/task-execution/references/sweep.md`.

**`--crew`** — the per-card crew after each directly-dispatched card's build verify passes:
`skills/task-execution/references/crew.md` (§ Trigger: a bare boolean, the sole switch, and how it combines with `--tracks`).

**`--per-card`** — a reviewer pass and a negative control on every card instead of the default range review:
`skills/task-execution/references/run-start.md` § Review mode, which also says when the flag is a usage error.

**No dispatch flag (auto-pick)** — with no `--tracks` and three or more tasks, load `parallel-planning`, show its table
as the run plan without its offer to pick, and honor its `Dispatch:` recommendation:
`default` runs the serial path; `workflow-tracks` takes the `--tracks` path only as
`skills/parallel-planning/references/dispatch-selection.md` § How the runner honors this allows, which also says how an
unmet precondition downgrades, that an explicit flag always wins and that `--crew` never affects the pick.

**`Goal: true`** in `00-INDEX.md` — hands-off execution per `skills/task-execution/references/boost-execution.md`; under
it the branch-finish question always resolves to "Stop here" (`skills/task-execution/references/run-close.md` § Handoff).

## Steps

1. **Start** — before the first card, `skills/task-execution/references/run-start.md`: show the run plan and go straight
   on (it is no approval gate), register the run, which moves one started on the default branch to a branch of its own,
   and set the review mode, range by default.
2. **Execute** per the task-execution skill; on a per-card run its reviewer pass follows each verify, plus the crew
   under `--crew`. A delegated card or group follows `skills/task-execution/references/routing.md`, with its overlap
   check before the group goes out and its checks on every return.
3. **Status** in the index only, through
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/card-status.sh" --index <00-INDEX.md> --card NN --to <status> [--reason R --detail "…" --children "NN NN"]`
   (exit 1 refuses a park with no reason or detail, a skip with no detail, an unknown card, a split parent reopened early;
   never hand-edit past a refusal).
4. **Close** — when every card is done, parked or skipped, `skills/task-execution/references/run-close.md`, in order:
   the questions cards are parked on, `close-run.sh --check`, the whole-range review, the red-team round a range or boosted run owes, both completion gates
   (the full suite and the behavioral-gate), one `close-run.sh` call, the completion report. Either gate red, other than a recorded exit, and the run is not complete.
5. **Handoff** — on a green report, one question about the branch, or the retry offer when cards parked:
   `skills/task-execution/references/run-close.md` § Handoff.
