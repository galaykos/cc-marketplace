# Run start — `/ccm-work:run` step 1

Before the first card of a run. Scripts and pages below are this plugin's; Read expands no variables, so
`${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SESSION_ID}` here mean the plugin root and session id `commands/run.md` names.

## The plan is displayed, not approved

Load the tasks and their order/dependencies; show the run plan (order, parallel
groups, verify command per task) before executing. **The plan is DISPLAYED, not an
approval gate** — continue into the first task in the SAME turn that shows it, with
the tool call in the same message. Inside a live run a turn ends through a TOOL, never
through prose: need a decision → ask it with `AskUserQuestion` (which is not a stop; headless, park the task `needs-user`);
blocked → park the task with a reason. Prose that announces the next task and then
ends the turn ("starting card 01 now") binds nothing — the run reads live, is dead,
and the user waits on a turn that already ended. The one exception is waiting on workers:
in an interactive session they run in the background, so when nothing else can move until
one reports, say in a line what you wait for and end the turn. Its completion notification
starts the next one, and ccm-guard's completion clause allows that stop.

## Registration

Register the run first, in the same step:
`bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/register-run.sh" --index <00-INDEX.md> --session "${CLAUDE_SESSION_ID}"`
(an inline list: `--slug <name>`); pass what it says on stderr on to the user. It writes `.cc-artifacts/task-runner/active-run.json`
(`slug`, `base`, `branch`, `start_sha`, `index_path`, `session_id`), which arms ccm-guard's Stop-hook
completion clause on this branch only, for this session only; deletes the `gate-pass.json` and
`bg/bg-<HEAD>.json` an earlier run left, which that clause would trust for HEAD;
creates `rv/`, `rt/`, `bg/`, `nc/` and `reductions/`, each arming one record check by
existing; and writes this session's `build` arc phase sentinel through `parts/task-runner/scripts/phase.sh`, which runs
ccm-work's writer or, without taskmaster, writes the same file itself, so the reminder hooks that
own an earlier phase stand down. A second call for the same index on
the same branch resumes the run rather than discarding its records (`--fresh` starts
over); from another session, it moves `session_id` to that session. Started on the default branch, a
fresh registration first moves the run to a new branch named after the card set (uncommitted changes
come along) and says so on stderr, with no question: `/ccm-work:finish` offers no destination to
cards committed straight onto that branch. Add `--stay` only when the user or the project's own
instructions say to work on the default branch; the run remembers it. With no remote there is no PR to
open, so the run stays.

**Exit 5, "cards in this index are already done or in progress":** their commits may be on another
branch. Look for them: the branch the message names, or `git branch -a --contains <sha>` with a sha from
the index's `done (<sha>)` cells. On another branch that is not merged → `git switch` to it, bring it up
to its remote (`git merge --ff-only`), register again. Already on the default branch, squash-merged PRs
included → register again with `--from-here`. Cannot tell → ask the user; headless, stop with the message.
**Exit 5, "could not move this run":** git printed why, often a merge or rebase under way. Ask the user
to finish or abort it; never drop it (`git merge --quit`, `git reset`) to get past the message.

The task-execution skill's step 1 and `/ccm-work:dry-run`'s "Run now" call the
same script, so no route runs unregistered. Records older than the registration are
ignored by the clause. It also seeds `.cc-artifacts/task-runner/env-notes.md` once, with "never
read `.env`"; the preamble has every worker read it, so write an environment fact there
(a host binary's path, a container shim, a capped test command), never into each dispatch.

## Review mode — range by default, at every size, with no question

Before the first card of a serial run started without `--per-card` or `--crew`, write the exact line `Verify: range` near the top
of the index, unprefixed, above the card table, and say so beside the run plan: no per-card
reviewer and no per-card negative control; the close runs one whole-range review, one red-team
round with the test-teeth lens and the suite once. The task-execution skill's
`references/range-verification.md` is then the procedure (worker verify through
`check-receipt.sh run --name card-<id> --`, your re-verify its `check`, close as it lists).
A run with no index (an inline list, a plan's sequence) has nowhere to carry the line: it is a
range run all the same and follows that page. `close-run.sh` writes no card counts without an
index, so ccm-guard's clause 4 checks neither the per-card records nor the teeth lens there; of
the three it still holds the whole-range review.
`--per-card` (a bare boolean; `--per-card=<value>` is a usage error) or `--crew`: write no line,
and every card gets its reviewer pass and negative control. Either flag on an index whose exact
line is already above the card table (an overseer brief, the spec or an earlier start of this
run put it there) is a usage error, so do not run: the user drops the flag or, when no card has
started, removes the line. A resumed run whose cards have started keeps the mode it began with
and cannot switch. A `--tracks` run, explicit or auto-picked, is
unchanged: `track-orchestration` writes no line; on an index that already carries it, that
skill's § An index that already carries `Verify: range` applies. Any other `Verify:` line meaning range (another
case, indented, bulleted, below the table) is not read, since ccm-guard's clause 4 reads only the
exact line above the table: rewrite it into that form before the first card. Why range is the
default and what a range run gives up: `rationale/derivations/plugin-task-runner.md` §
`plugins/task-runner/commands/run.md`. Standing: agent-graded for writing the line; the
marker's effect is a gate with ccm-guard installed.
