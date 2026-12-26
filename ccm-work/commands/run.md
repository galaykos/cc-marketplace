---
description: Execute a task list with scope lock, bounded verify-fix loops, and a full-suite completion gate
argument-hint: [tasks-dir-index-or-list] [--branch <name> | --stay] [--tracks[=N]] [--crew] [--per-card] [--sweep] [--hands-off]
---
<!-- host-ok --> Shares its name with the host's /run, which launches and drives the project's app; this executes a task list.

Invoke the task-execution skill from this plugin and run the task list in
$ARGUMENTS — a taskmaster `00-INDEX.md` path, a tasks directory, a plan's task
sequence, or an inline list. If no argument, look at the `.cc-artifacts/taskmaster/tasks/*/00-INDEX.md` sets
(older projects: `taskmaster-docs/tasks/`) that still have open cards: with one, name it in the start round; with more,
ask which to run, each with its open cards and date. None: ask for the list (headless: print the argument hint and stop).

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options, each with what it
gains and costs, one marked (Recommended) with why. No answer or nobody there: list the open questions and stop. Only a
hands-off mode typed in this request decides without them.

This page parses the arguments, picks the path and names the page each step reads, loaded when that step comes.
Paths below are under `${CLAUDE_PLUGIN_ROOT}`. Those pages are read with Read, which expands no variables: in them, the
variable for this plugin's root stands for that directory and the one for the session id for `${CLAUDE_SESSION_ID}`.

## Arguments and the path

**`--branch <name>` / `--stay`** — the answer to the branch question, passed on to `register-run.sh` in step 1.

**`--tracks[=N]`** — if `$ARGUMENTS` includes `--tracks`, establish the run branch first
(`track-orchestration`'s run-branch precondition; which branch is the start round's question), then register the run on it with step 1's
`parts/task-runner/scripts/register-run.sh`, again if a route registered earlier: ccm-guard's completion clause
and the spawn cap apply a run only on the branch it registered on. Then run via the
`track-orchestration` skill from this plugin instead of the serial path below:
independent milestones run as concurrent git-worktree tracks. `N` is clamped to
`[1,6]`; `--tracks=1` warns and runs serial; `--tracks=0`, negative, or non-integer is a
usage error (do not run); bare `--tracks` uses the default cap `min(eligible, 4)`. With
no `--tracks` and no pick for it, run the serial `task-execution` path below. When `--tracks` was asked for and the
index lacks per-milestone `Files:` sets or has 0–1 eligible milestone, say why it cannot run and ask: run the cards one
after the other, or stop and change the card set first.

**`--sweep`** — an at-scale mechanical change (a codemod, a rename, "replace every X with Y") rather than a task
list, bounded by a residual gate instead of a card count: `skills/task-execution/references/sweep.md`.

**`--crew`** — the per-card crew after each directly-dispatched card's build verify passes:
`skills/task-execution/references/crew.md` (§ Trigger: a bare boolean, the sole switch, and how it combines with `--tracks`).

**`--per-card`** — a reviewer pass and a negative control on every card besides the review of the whole range:
`skills/task-execution/references/run-start.md` § Review mode, which also says when the flag is a usage error.

**No dispatch flag** — with no `--tracks` and three or more tasks, load `parallel-planning` and show its table
as the run plan, without that skill's own question. When it finds something to delegate, its verdicts are a
recommendation: the user picks once, in the start round, per `skills/parallel-planning/references/dispatch-selection.md` § How the runner honors this, which also says what
an unmet precondition does, that an explicit flag always wins and that `--crew` never affects the pick.

**`--hands-off`** — you decide and log each choice. A `Goal: true` line in `00-INDEX.md` does not switch that on by itself:
`skills/task-execution/references/boost-execution.md` § Who turns it on. In a hands-off run
the branch-finish question always resolves to "Stop here" (`skills/task-execution/references/run-close.md` § Handoff).

## Steps

1. **Start** — before the first card, `skills/task-execution/references/run-start.md`: show the run plan, ask branch,
   review mode and dispatch in one round, each its own question unless a flag answered it, register the run with the
   answers, and go straight on.
2. **Execute** per the task-execution skill; on a per-card run its reviewer pass follows each verify, plus the crew
   under `--crew`. A delegated card or group follows `skills/task-execution/references/routing.md`, with its overlap
   check before the group goes out and its checks on every return.
3. **Status** in the index only, through
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/card-status.sh" --index <00-INDEX.md> --card NN --to <status> [--reason R --detail "…" --children "NN NN"]`
   (exit 1 refuses a park with no reason or detail, a skip with no detail, an unknown card, a split parent reopened early;
   never hand-edit past a refusal).
4. **Close** — when every card is done, parked or skipped, `skills/task-execution/references/run-close.md`, in order:
   the questions cards are parked on, `close-run.sh --check`, the whole-range review, the red-team round a range or boosted run owes, the question about the findings left, both completion gates
   (the full suite and the behavioral-gate), one `close-run.sh` call, the completion report. Either gate red, other than a recorded exit, and the run is not complete.
5. **Handoff** — on a green report, one question about the branch (none in an overseer program), or the retry offer when cards parked:
   `skills/task-execution/references/run-close.md` § Handoff.
