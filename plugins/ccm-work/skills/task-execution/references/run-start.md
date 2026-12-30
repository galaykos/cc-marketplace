# Run start — `/ccm-work:run` step 1

Before the first card of a run. Scripts and pages below are this plugin's; Read expands no variables, so
`${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SESSION_ID}` here mean the plugin root and session id `commands/run.md` names.

## Ask first: branch, review mode, dispatch

Load the tasks and their order/dependencies and show the run plan: order, parallel groups, verify
command per task, and any reviewer plugin or card skill that is not installed. Then, before the
registration and the first card, ask what is still open below in ONE AskUserQuestion round, each its
own question:

- **Branch**, when HEAD is on the default branch. "New branch `<name>` (Recommended)": uncommitted
  changes come along and the work can go through a pull request; one more branch to merge. "Stay on
  `<default>`": nothing to merge later, but every card's commit lands there unreviewed and
  `/ccm-work:finish` has no destination to offer. With no remote no pull request can be opened:
  recommend staying. On any other branch the run stays there, and the plan names it.
- **Review mode**: § Review mode.
- **Dispatch**, when `parallel-planning` finds something to delegate: the options in
  `skills/parallel-planning/references/dispatch-selection.md` § How the runner honors this.
- **A card skill that is not installed**: "Install `<plugin>` first": its rules reach the card's
  worker. "Go on without it": starts at once, and the card is written without the framework's rules.
- **A `Goal:` or `Ultra:` marker** the user did not ask for in this run: hands-off and the boost, one question
  each, in `boost-execution.md` § Who turns it on. The answer can change those lines before you register.

A flag typed with the command, or words in the request that settle one (`--stay`, `--per-card`,
`--tracks`, "inline, on a branch called nav"), is the answer: do not ask that one again. A resumed run
keeps its branch and review mode. With nothing left open, ask "Start with this plan?", start / change
something / stop, unless the user already said in this conversation to run these cards ("Run now",
"start m2"). No answer, or nobody there: print the open questions with
their options, register nothing, start no card and stop. A hands-off run takes each recommended option
and logs it.

## After the answers, go straight on

The plan needs no second approval: continue into the first task in the SAME turn that got the
answers, with the tool call in the same message. Inside a live run a turn ends through a TOOL, never
through prose: a question for the user → the section below;
blocked → park the task with a reason. Prose that announces the next task and then
ends the turn ("starting card 01 now") binds nothing — the run reads live, is dead, <!-- jargon-ok -->
and the user waits on a turn that already ended. The one exception is waiting on workers:
in an interactive session they run in the background, so when nothing else can move until
one reports, say in a line what you wait for and end the turn. Its completion notification
starts the next one, and ccm-guard's completion clause allows that stop.

## Questions wait, cards go on

A question only the user can answer stops its card, not the run. Park the card and take the next one that does
not depend on it:
`bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/card-status.sh" --index <00-INDEX.md> --card NN --to parked --reason needs-user --detail "<question>? <option>: <gains, costs> (recommended: <why>) / <option>: <gains, costs>"`.
The task board shows the question at once, and the user can answer it there while you work. Such a question is
any choice the card, the spec and the repository leave open or contradict, a file the card does not list, a
different approach, a new package, and every entry under `QUESTIONS` in a worker's return.

- Ask with `AskUserQuestion` (which is not a stop) right away only when the answer changes a card already done or
  running, or when no other card can start. Then ask every parked question with it, four to a call.
- An answer that arrives while you work: add it to the card as one dated line, set the card `--to pending` and run
  it in its turn.
- A dependent marked `blocked` goes back to `pending` with the card it waited on.
- Questions still open when the last other card is done are asked before the close (`references/run-close.md`).
- A question left open stays open: never answer it yourself, as an assumption or a default. Headless, the card
  stays parked and the report carries the question. Hands-off, take the recommended option, log it and go on,
  except where `boost-execution.md` says the run halts.

Standing: agent-graded.

## Registration

With the answers in, register the run before the first card:
`bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/register-run.sh" --index <00-INDEX.md> --session "${CLAUDE_SESSION_ID}"`
plus `--branch <name>` or `--stay` as the user answered the branch question (an inline list: `--slug <name>`); pass
what it says on stderr on to the user. It writes `.cc-artifacts/task-runner/active-run.json`
(`slug`, `base`, `branch`, `start_sha`, `index_path`, `session_id`), which arms ccm-guard's Stop-hook
completion clause on this branch only, for this session only; deletes the `gate-pass.json` and
`bg/bg-<HEAD>.json` an earlier run left, which that clause would trust for HEAD;
creates `rv/`, `rt/`, `bg/`, `nc/` and `reductions/`, each arming one record check by
existing; and writes this session's `build` arc phase sentinel through `parts/task-runner/scripts/phase.sh`, which runs
the phase-file writer, so the reminder hooks that
own an earlier phase stand down. A second call for the same index on
the same branch resumes the run rather than discarding its records (`--fresh` starts
over); from another session, it moves `session_id` to that session. `--branch` makes that branch from
HEAD and moves the run to it, uncommitted changes included; `--stay` keeps to the default branch, and
the run remembers it. Project instructions that say to work on the default branch are that answer too.

**Exit 5, "neither --branch nor --stay was given":** the branch question was not answered. Ask it; never
pick one to get past the message.

**Exit 5, "cards in this index are already done or in progress":** their commits may be on another
branch. Look for them: the branch the message names, or `git branch -a --contains <sha>` with a sha from
the index's `done (<sha>)` cells. On another branch that is not merged → `git switch` to it, bring it up
to its remote (`git merge --ff-only`), register again. Already on the default branch, squash-merged PRs
included → register again with `--from-here` and the branch answer. Cannot tell → ask the user; headless, stop with
the message.
**Exit 5, "is taken here":** ask for another name, or whether the branch that exists was meant.
**Exit 5, "could not move this run":** git printed why, often a merge or rebase under way. Ask the user
to finish or abort it; never drop it (`git merge --quit`, `git reset`) to get past the message.

The task-execution skill's step 1 and `/ccm-work:dry-run`'s "Run now" call the
same script, so no route runs unregistered. Records older than the registration are
ignored by the clause. It also seeds `.cc-artifacts/task-runner/env-notes.md` once, with "never
read `.env`"; the preamble has every worker read it, so write an environment fact there
(a host binary's path, a container shim, a capped test command), never into each dispatch.

## Review mode — range or per card, the user's pick

Two options, unless a flag or the index already answered:

- **"Range (Recommended)"**: one whole-range review, one red-team round with the test-teeth lens and the
  suite once, all at the close. The fewest billed reviews, and the repeats it saves changed no outcome
  (`range-verification.md` § Why); a fault in an early card shows only at the end.
- **"Per card"** (`--per-card`): a reviewer pass and a negative control on every card, and the range
  review at the close. A fault shows before the next card builds on it; at least one more billed review
  per card. Name in the option what it cannot cover: a reviewer that is not installed, cards that run
  side by side (no review of their own), and each card whose control cannot run (`negative-control.md`
  § Exemptions). The pick settles those skips for the cards it names.

**On range**, write the exact line `Verify: range` near the top of the index, unprefixed, above the card
table. The task-execution skill's `references/range-verification.md` is then the procedure (worker
verify through `check-receipt.sh run --name card-<id> --`, your re-verify its `check`, close as it
lists). A run with no index (an inline list, a plan's sequence) has nowhere to carry the line and
follows that page all the same. `close-run.sh` writes no card counts without an
index, so ccm-guard's clause 4 checks neither the per-card records nor the teeth lens there; of
the three it still holds the whole-range review.
**On per card**, or with `--per-card` (a bare boolean; `--per-card=<value>` is a usage error) or
`--crew`: write no line. An index whose exact line is already above the card table (an overseer
brief, the spec or an earlier start of this run put it there) has its answer: name it in the plan and
do not ask. Either flag on such an index is a usage error, so do not run: the user drops the flag or,
when no card has started, removes the line. A resumed run whose cards have started keeps the mode it
began with and cannot switch. With `--tracks` the pick is the same; under the line,
`track-orchestration` § An index that already carries `Verify: range` applies. Any other `Verify:` line meaning range (another
case, indented, bulleted, below the table) is not read, since ccm-guard's clause 4 reads only the
exact line above the table: rewrite it into that form before the first card. Standing: agent-graded for
asking and for writing the line; the marker's effect is a gate with ccm-guard installed.
