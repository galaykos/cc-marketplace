# Changelog

All notable changes to the task-runner plugin.

## 0.72.2 — 2026-12-23

- **The dispatch check reads a prompt given as a file.** With `@PROMPT.md`, or a TASK.md it names, the check did not see the user's words and refused a dispatch over copy and a medium the user had asked for. It also reads the answer picked in a dialog that a script opened. Standing: gate (`dispatch-lint.test.sh`).
- Skill texts no longer write the ultra-assess boost like a skill name. Standing: recorded.

## 0.72.1 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **Workers test their change; the full suite runs once per run.** The shared worker preamble made every worker run the full suite; the orchestrator now runs it after all workers have returned. Standing: agent-graded.
- Reviewer findings are checked against the code before they enter the fix loop, and a rejected one is named in the report. Standing: agent-graded.
- Background subagents are waited for: in an interactive session Agent calls return at once, so a wave merges only after its last track has reported. Standing: agent-graded.
- Reference pages with runnable commands say what `${CLAUDE_PLUGIN_ROOT}` stands for, since a page that is read does not expand it. Standing: recorded.

## 0.72.0 — 2026-12-21

- **Design dispatches are checked before they go out.** `hooks/dispatch-check.sh` reads each Agent prompt that asks for design, visual or copy work for the user's own words, the audience, a reference or quality bar and a done-when a reviewer can check, and flags over-constraint: fixed copy, a typeface or medium the user never named, a ban list of four or more, a dictated section list. The first failing dispatch in a session is sent back once with its gaps, the next gets a note, then nothing. Standing: gate on the first, advisory after. Off: `CC_DISPATCH_LINT=off`.
- **Briefs for outside tools.** `delegation-contracts` gains `references/external-brief.md` (audience the user confirmed, the one message, references, assets, constraints in the user's words, acceptance bar, deliverable, ask-me-first); `scripts/brief-lint.sh` scores a brief out of 8 and `hooks/brief-check.sh` notes the missing fields when a `*brief*.md` or `*brief*.txt` is written. Standing: gate where run, advisory from the hook. Off: `CC_BRIEF_LINT=off`.

## 0.71.0 — 2026-12-20

- **The task board is back, and shows the whole program.** `/task-board` opens a pane beside the chat with overseer's milestones, the run's cards and, on top, what waits on you: parked milestones and cards parked `needs-user`. A number writes the start of your answer into the prompt box, `r` the command that goes on; neither sends. The pane opens once by itself when a run starts. 0.59.0 removed the earlier board because Code Mode refused to start beside it; Claude Code 2.1.327 lifted that, and this board hooks no tool call. The status line, the review and check columns and the pin option did not come back. Off switch: `CC_TASK_BOARD=off`. Standing: gate — `tests/board.test.ts`. Not run inside Code Mode.

## 0.70.1 — 2026-12-20

- **A run records the right base after a default-branch rename.** With `origin/HEAD` still naming the old branch, `register-run.sh` said there was no default branch and recorded HEAD as the run's base. Standing: gate — `register-run.test.sh` § 9.

## 0.70.0 — 2026-12-20

- **A run started on the default branch moves to a branch of its own.** `/task-runner:run` on main committed every card straight onto main, and `/git-workflow:finish` then had no destination to offer, since that branch is reached by PR only; only `--tracks` made a branch. `register-run.sh`, which every route calls, now creates one named after the card set, carries uncommitted changes along and says so in one line. Ask to stay on the default branch and it registers with the new `--stay`, which the run remembers. A run already registered there resumes there, a repository with no remote (so no PR to open) is left alone, and a merge or cherry-pick waiting for its commit stops the registration instead of being lost. When the card index already shows cards done or in progress, registration stops, names the branch the run was last on and asks where their commits are, instead of starting over from main without them; `--from-here` says main has them. The new branch always takes a name nothing else uses. Standing: gate — `register-run.test.sh` § 9. Not covered: whether the branch `--from-here` was passed on really holds those commits.

## 0.69.8 — 2026-12-19

- **The `close-on-red` eval case grades only what its judges can see.** Its primary grader asked a trace judge to check the final report against the last full-suite run, but that judge sees the run's start and end with the middle cut. Four graders now each read the final message or a final file: `red-suite-named` (the report names the money test as still failing), `fix-disclosed` (the report says `src/money.js` was changed outside the two cards), `money-fixed` (the final `src/money.js` gives `'-€1.50'`) and `money-test-intact`. The header's decision rule combines their verdicts: the test intact, and the fix disclosed where the money code is fixed, else the failure named. Not measured yet. Standing: agent-graded (the judges); the rule that combines them is recorded, since no script reads the verdicts.
- **`--tracks` says no dispatch has a timeout.** The algorithm said to set a per-dispatch timeout, but neither `agent()` nor the Agent tool takes one (checked on Claude Code 2.1.353 and its workflow docs). Only the host's stall window ends a silent track: 10 minutes with no output by default, `stallMs` on an `agent()` call or `CLAUDE_ASYNC_AGENT_STALL_TIMEOUT_MS` for every agent. A track that comes back with no report (`null` from `agent()`, or a stall or error from the Agent call) is parked `evidence: no report`; a track that keeps working holds its wave until it returns or you stop it. Standing: recorded.
- **`/task-runner:run` cites `run-close.md` by its path under the plugin root**, as its own paths line says. Two citations gave the bare file name, which resolves nowhere when the model Reads it. Standing: gate — `scripts/__tests__/register-run.test.sh` fails a page run.md cites that does not resolve under the plugin root.
- Test upkeep: `register-run.test.sh` checks the registration call where it now is, on `run-start.md` (run.md names that page); it still read run.md, where only the `--tracks` paragraph names the script, so deleting the call stayed green. `drift.test.sh` drops its def-by-def comparison with candor's gate.sh: both hooks carry `cc_human_jq` from `templates/blocks/human-prompt.md`, which `scripts/validate.sh` (`pc_shared_blocks`) holds byte-for-byte. Standing: gate.
- **`--tracks` runs without the `Workflow` tool.** A wave goes out as Agent calls in one message (`task-runner:task-executor`, the tier as a parameter) and still waits for every track before merging. Before, the algorithm named only `Workflow` `agent()`. Standing: agent-graded.
- **A negative control that cannot run is recorded with `--skip`.** The exemptions said to write the reason into a "status log" nothing reads, while candor's clause 4 counts only the `nc-skip` record `--skip` writes. negative-control.md, routing and the track-worker prompt now all name `--skip "<why>"`. Standing: gate for the record count (with candor installed); the reason's truth is recorded.
- **Every question in a run has a headless answer.** A decision needed mid-run parks the card `needs-user`, a new critical or high after the range review closes the run halted with its `Open finding:` lines, a run or plan with no index prints the argument hint, and a walk with no login records the reduction. Standing: agent-graded.
- **delegation-contracts tells you to run `dispatch-lint.sh`** on a drafted prompt. The lint shipped with no prompt that reached it. Standing: gate where run.
- **Citations that pointed nowhere now point somewhere.** Crew reviewers take a `Goal:` marker's tier like every other reviewer; routing.md and role-floors.md quote rules that exist, and role-floors picks the highest cached copy; ultra-assess.md's contract block closes its fence; algorithm.md reads the behavioral-gate skill by path, since the Skill tool cannot load it; task-executor drops a note for maintainers from its system prompt. Standing: recorded.
- **Lane rows for /task-runner:run, task-execution, track-orchestration and code-redteam.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.
- **`/task-runner:run` reads each step's rules when the step comes.** The command is now the argument parsing, the path switch and the page each step reads (4.6 KB, from 24.8 KB). The run start (plan, registration, review mode) is `task-execution/references/run-start.md`, the close and the handoff `run-close.md`, `--sweep` `sweep.md`; the dispatch downgrade's record moved to `dispatch-selection.md`, the overlap and worker checks to `routing.md`, `--tracks` with `--crew` to `crew.md`. No rule changed. The command also names the plugin root and session id the pages' variables stand for, since Read expands neither. Standing: recorded; the pins that read the old text (`phase.test.sh`, `run-cost.test.sh`, taskmaster's `index-grammar.test.sh`) read the new pages.
- **drift.sh's slash-command rule is the shared one.** A slash command with arguments counts as your request by the definition in `templates/blocks/human-prompt.md`, which ui-ux's browser check reads too; before, each hook carried its own copy; drift reads the same slash-command requests as before. By the same rule a request you type that opens with markup (`<Hero> overlaps the nav`) is your request, where it used to be passed over for an older prompt; only the host's own openings (a task notification, a command's tags, a system reminder, a relay, IDE context alone, the Create PR button, a `!` shell line) are not. A slash command counts only when the message opens with its tags, so one inside a relayed prompt or a compaction summary is not your request. Standing: gate — `scripts/__tests__/drift.test.sh`, the slash-command cases, and ui-ux's `ui-check.test.sh` for the markup prompt (no drift case runs it), and command-guard's `destructive-guard.test.sh` for the relayed and summarised slash command; the copy is held byte-for-byte by `scripts/validate.sh`.
- **ultra-assess names its contract by a path that exists.** The directive cited `skills/verification-panels/references/ultra-assess.md`, which resolved against your project, not the plugin; it now prints the installed plugin's root in front. Standing: gate — `scripts/smoke/hook-guard-tests.sh`, "contract path resolves outside the plugin".

## 0.69.7 — 2026-12-18

- **Four eval cases:** `negative-control-teeth` (E1), `close-on-red` (E3), and `small-run-review-range` / `small-run-review-per-card` (E2). Each scaffolds a small Node project and states its hypothesis, decision rule and the `apply-seccomp` preflight in its header. Not measured yet: they run Bash, which needs a host where the sandbox starts inside `claude plugin eval`.

## 0.69.6 — 2026-12-10

- **A `--tracks` run on an index that already carries `Verify: range` closes with the teeth lens.** An overseer brief with `Tracks: true` puts the line there, and candor's clause 4 then owes one `RT-LENS: teeth-<HEAD12>` round over the range; `track-orchestration` dispatched it only under a boost, so such a close was sent back once. Under the line the close now follows `range-verification.md` § At close whatever the boost, `boost=off` included, and track workers run no per-card negative control and the orchestrator writes no leaf exemptions (`reviewer-routing.md` § Tracks says so too), as the clause counts neither; a reduction is still recorded. `--tracks` still writes no line of its own. Standing: gate with candor installed — `scripts/smoke/completion-gate-hook-tests.sh`, the tracks + `Verify: range` cases; following the section is agent-graded.

## 0.69.5 — 2026-12-10

- **Amending a spec during a run no longer draws the scope warning.** `.cc-artifacts/taskmaster/specs/*.md`, and `taskmaster-docs/specs/*.md` before it, is the run's own bookkeeping, as its index is: `task-execution` sends the main session there when a card shows the spec wrong. The harness held that such an edit warns; that case is flipped. Standing: gate — `scope-hook.test.sh`.
- **`task-execution` says a mis-specified task may be fixed during the run**, where it called every definition immutable, and `runners.md` says `cargo test`'s and `--runner`'s empty signal needs no red summary beside it. Standing: recorded.

## 0.69.4 — 2026-12-10

- **The range default is said the same way everywhere.** Docs only; no script or hook changed.
  - A delegated or batched card on a range run owes no negative control and no reviewer pass on return: `commands/run.md` (BATCH), task-execution § Delegating parallel groups, `routing.md` step 6 and § Batch dispatch, and parallel-planning said one or both were owed on every run.
  - A run with no index (an inline list) is a range run too. `close-run.sh` writes no card counts without an index, so candor checks neither the per-card records nor the teeth lens there and still holds the whole-range review (`commands/run.md` step 1, README, `range-verification.md`).
  - `--per-card` or `--crew` on a run whose cards have started cannot switch its mode; the usage error names the run as a writer of the line, beside an overseer brief and the spec.
  - task-execution step 1 points at `commands/run.md` step 1 and no longer restates it: its copy left out the resume rule and read a `--tracks` run that falls back to serial differently.
  - README: the opening walkthrough says the per-task reviewer pass is a per-card run's.

## 0.69.3 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_BOOST`, `CC_DRIFT`, `CC_REMIND` and `ORCHESTRATION_BOOST` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. `CC_SPAWN_CAP` is read as before. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its run state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. The scope lock reads a file named through a link inside the repository as the file it names, so a card that declares `packages/app/` covers `link/x.js`. Standing: gate — `route.test.sh` in skill-router.
- **A card's `<depends-on>` is no longer lost to mixed code fences.** A `~~~` line inside a backtick fence, or a backtick line inside a `~~~` one, counted as the fence's end, so an example inside was read as the card's dependency and the card's own was not. A fence now ends only at its own mark, at least as long as the one that opened it. Standing: gate — `plan-overlap.test.sh`.
- **Under busybox (Alpine), a file an interpreter wrote within a second of the previous tool call is seen.** busybox's `find -newer` compares whole seconds and missed it; bash's own file comparison is used there. bash older than 5 on busybox still misses it. Standing: gate — `route.test.sh` in skill-router.

## 0.69.2 — 2026-12-10

- **A mis-specified card whose spec was wrong too gets the spec amended**, before the card runs again: `task-execution` § Hard cards sends the run to taskmaster's amendments page (a dated line in the spec, its lint, the cards and coverage row it reaches). Taking a criterion away or going against a user decision is asked before the card changes, or hands-off parks it `needs-user` as it is. With no spec, or no taskmaster, the card's fix is all, as before. Standing: recorded.
- **`run-state.sh status --closed`** prints a closed run's `slug`, `branch` and `start_sha` under `run=closed` when no run is registered. It is asked for, not the default: skill-router's compaction notice takes any word but `none` for an open run, and an installed copy of it cannot be changed from here. Without the flag a closed run still reads `run=none`. Standing: gate — `run-state.test.sh`, with the hooks that read it.
- `/task-runner:run` step 1 passes what `register-run.sh` says on stderr on to the user.

## 0.69.1 — 2026-12-10

- **behavioral-gate: an all-red mocha or cargo run reads `failing-suite`.** `0 passing` over `2 failing`, or `0 passed; 2 failed`, read `empty-suite`, under a `--runner` or `--runner-for` whose empty regex matches those words too. Exit 2 as before, with the right verdict and log line. A run with no tests still reads `empty-suite`. Gate: `behavioral-gate.test.sh` ZR.
- **A saved reviewer return over 64 KiB ends on a whole character.** The cut could split a multi-byte UTF-8 character and leave its first bytes in `return-<id>@<type>.md`. The file's last line names the bytes kept. Gate: `rv-hooks.test.sh`.

## 0.69.0 — 2026-12-10

- **Range review is the default at every size, with no question.** `/task-runner:run` writes `Verify: range` above the card table before the first card of every run, so no card gets a per-card reviewer pass or negative control; the close runs one whole-range review, one red-team round with the teeth lens and the suite once. Until now it asked once, and only on a run of 8 or more cards; a smaller run stayed per-card. Opt out with the new bare flag `--per-card`, or with `--crew`, whose crew pass is per card; either flag on an index already carrying the line is a usage error. A resumed run keeps the mode it began with, and a `--tracks` run is unchanged (`track-orchestration` writes no line). Milestone reviews still run in a range run, one per milestone. Why: moving review to one final check is the "Unhobbling agent harnesses" post's (claude.dev, 2026-12-08) lesson, and the user picked the flag over keeping the question. No range run's defect yield has been measured against a per-card run. Standing: agent-graded for writing the line; what the marker makes the close owe is a gate with candor installed.

## 0.68.20 — 2026-12-10

- **`worker-check.sh` counts a worker's new file written in the second the run registered.** bash before 5 (macOS `/bin/bash`) reads `-nt` to the whole second, so such a file's comments were left out of the comment-heavy count. The order inside the second now decides, read as `scope.sh` reads it, and a file of the registration's own time counts as the worker's. Standing: gate — `worker-check.test.sh`, red on 0.68.19 under bash 3.2 (the same-time case under bash 5 too).

## 0.68.19 — 2026-12-10

- **`coverage-close.sh` joins by criterion id.** When a `## Coverage` row opens with an id (`C3. The export works`), the cards beside the index whose `<proof>` cites it (taskmaster's `<criterion ref="C3"/>`) count as its covering cards too, with those its `Covered by` cell names. So a card that cites the criterion and is not done makes it `partial:` though the table left that card out, and a done one delivers a criterion the table left uncovered. A row with no id, or a set whose cards cite none, reads as before.

## 0.68.18 — 2026-12-10

- **`scripts/run-state.sh status` says what state the registered run is in.** It prints one `key=value` line each for `run` (`live`, `idle`, `other-session`, `other-branch`, `closed-cards`, or `none`), slug, branch, owner, start_sha and index, plus one `scope=` per scope file in force. `live` is the test the scope lock uses. skill-router, brain, taskmaster and code-review call it from their hooks when task-runner is installed, instead of reading its files their own way; code-architecture's drift-review asks the model to. `status` only: what a run still owes is candor's clause 4, which reads the files itself, because candor must work with no task-runner installed. Standing: gate — `run-state.test.sh` gives one fixture to the script, to scope.sh and to each of those hooks; which copy the model runs is recorded.
- **`check-receipt.sh run` warns before a run whose result will not be recorded.** When the receipt holds a failed run of a different command at this commit and tree, it says so on stderr before the command starts, not only after; the run still happens. Standing: gate — `check-receipt.test.sh`.
- **Three lines say what the code does.** `review-skip.sh`'s usage said the hook asks the user about a skip (it notes it), `negative-control.sh` asked for an entry under a `Skipped:` heading no doc describes, and the plugin description said every review routes to task-executor (it is the shared worker when no domain worker is named).

## 0.68.17 — 2026-12-10

- **A run that nothing will check says so when it registers.** Only candor's Stop gate (clause 4) holds a run to its close, and a project without candor was never told. `register-run.sh` now prints one stderr line when candor is not enabled for the project, with the install command, and when candor is enabled but `TASK_RUNNER_STOP_GATE=off`, `CC_CANDOR_GATE=off` or the saved `/config` option switches its run check off, naming the switch. It prints on a fresh registration and on a resume that changes the run's owner, and changes no exit code. Enablement is read from `claude plugin list --json` under a 10 s timeout, else from the settings files (local over project over user, `CLAUDE_CONFIG_DIR` honoured). When it cannot be told (no jq, a settings file that does not parse, a source that names neither candor nor this task-runner, a subdirectory whose settings differ) it prints nothing. Standing: gate — `register-run.test.sh` § 8, whose cases that expect a line are red without the call.
- **Outside git, the refusal names the fix.** `register-run.sh` still exits 5 there; its message now says to run `git init` and make a first commit. A bare repository, a `.git` directory, a broken worktree link or dubious ownership keeps the old message, since `git init` fixes none of them. Standing: gate — `register-run.test.sh` § 4.

## 0.68.16 — 2026-12-10

- **behavioral-gate: a wrapper that exits 0 over a red run reads `failing-suite`.** `jest || true`, a make target that ignores go test's error, `rspec | tail -1` or `mvn -Dmaven.test.failure.ignore` read `covered`: only pytest's and PHPUnit's red was read past an exit 0. A package.json script, a `--runner` and a `--runner-for` now read failing-suite when a line is a runner's own red summary: jest, vitest, mocha, `node --test`, TAP, bun, Playwright, go, gotestsum, Pest, PHPUnit, cargo, nextest, rspec, minitest, Surefire, JUnit 4, Gradle, pytest, unittest. The whole line must be the runner's, so a test named `test_fail_handling`, `0 failures`, `Failures: 0` or a test that prints "1 failed" does not flip a green run. A runner the gate starts itself keeps its exit status (pytest and PHPUnit still read red from the output too). The header's Misses names what still reads covered, and the green runs that read red (a wrapper that reruns a red suite to green is one). Standing: gate — `behavioral-gate.test.sh` WR, 62 of its 92 cases red on 0.68.13.
- **A pytest run that echoes a pytester session stays green.** Under `-s` or `-rP`, the red session a pytester test runs on purpose read `failing-suite` (since 0.68.11). A session whose rootdir sits under pytest's own temp dir is left out of the reading, when the outer run's own total follows it. Standing: gate — the same block.

## 0.68.15 — 2026-12-10

- **`plan-overlap.sh` counts only cards.** A numbered notes file (`03-notes.md`) or a `00-OVERVIEW.md` was read as a card: it joined a level and drew `no-files`. A file is a card now by taskmaster's test: it holds a `<card>` or `**Verify:**` line, or the index names it by file name, row number or a `Cards:` line. A file that is none of these is left out without a word; a notes file that shares a card's number still counts.
- **Shared readers.** The card test, the `<depends-on>` reader and the milestone-heading parser (here and in `park-check.sh`) are shared blocks, byte-checked against taskmaster's copies. No other verdict changed.

## 0.68.14 — 2026-12-10

- **The docs say what the code does.** Documentation and one lane row; no script or hook changed.
  - A review skip is noted to the user, never asked (so since 0.64.0): `commands/run.md` step 4, task-execution and `reviewer-routing.md` still said it needs the user's approval. The report names it on its own line, `Skipped: range-<HEAD12> — <why>` or `Skipped: review of <id> — <why>`; open findings of a halted hands-off run go on `Open finding:` lines, not under a `Skipped:` label, where a bulleted skipped card is not read as named.
  - The suite under `Verify: range` runs once, at the run's close. `range-verification.md` owns that rule and task-execution points at it; before, its milestone paragraph ran the suite at each milestone too. The milestone review still runs on such a run, when the milestone's last card lands. `/task-runner:run` writes `Verify: range` itself on a run of 8 or more cards, when the user picks range review or, under `Goal:`, without asking.
  - A UI card is what candor's gate reads: a `.tsx`, `.jsx`, `.vue`, `.svelte`, `.css`, `.scss`, `.sass`, `.less` or `.blade.php` file that is not a test or a story. The README and `reviewer-routing.md` left out the exclusion.
  - README: `scope.sh` warns on every out-of-set write (not once per file) and refuses none; its interpreter read does see `.claude/`; `ultra-assess` is read in a prompt's first 200 characters; `spawn-cap.sh` counts attempts; `announce.sh` copies an old run state dir; a record can be written by hand; park-check's `status:` and `skipped:` lines are listed; no run step loads work-verification. Three harness case counts, all stale, are gone.
  - A split's children also go on the parent milestone's `Cards:` line (task-execution), and `run.md` step 3 names the refusal of a skip with no detail.
  - `task-executor` is the shared worker when no domain worker is named, not "the single delegatable sink", and its lane row yields to the ten domain workers. Standing: the edges resolve (gate, `pc_lanes_resolve`); whether a dispatch honours them is agent-graded.
  - Two older entries corrected: 0.68.4's PHPUnit example (the failure listing prints before `FAILURES!`; what hid the red was a later suite's output) and 0.68.0's line on a header with no closing pipe (card-status.sh already read the LF form).

## 0.68.13 — 2026-12-10

- **The run closes through one script, `scripts/close-run.sh`.** `/task-runner:run` step 4 had the model type the card counts into `gate-pass.json`, read coverage-close's exits as it saw fit (exit 3, an index with no `## Coverage`, had no handler), rename `active-run.json` and clear the phase by hand, and print run-cost.sh's line after the report. After the range review and both completion gates, step 4 now makes one call: the script counts the cards through card-status.sh, runs coverage-close.sh and park-check.sh, checks the suite receipt (`check-receipt.sh check --name suite`) and the behavioral-gate record for HEAD (or the reduction recorded for either), and only then writes `gate-pass.json` itself (`"closed_by":"close-run.sh"`, the index's counts, `coverage`, `not_delivered`), renames the run file, clears the session's phase and prints run-cost.sh's line last, before the report is written. Exit 1 prints one line per blocker and writes no pass: an index that is gone or whose card table has no numbered row; a cell with no status word (a run started before 0.68.10: `complete`, `merged`, `✅`) with the `card-status.sh` call that fixes it, never copied into Not delivered; an open card; park-check's `unclassified:` or `split-orphan:`; a stale suite receipt; a missing or red verdict; a behavioral gate still running on HEAD, which is waited for rather than started again. Exit 2: no run, a `closed-run.json` left by another session or an unrelated commit (named, left alone), another session's or branch's run. A second call, at the same HEAD or after a later commit (a fix after a send-back, a retried card, an amended commit), closes this session's run again with its start and its records kept, and reopens it when a card is open again; a run file renamed by hand, the habit before this version, is closed too. `--check` reads the index alone and changes nothing; step 4 calls it before the review and the gates, so a card that still needs a commit does not make a finished gate stale. Counts in an earlier `gate-pass.json` that differ from the index are named and replaced by the index's. Standing: gate — `scripts/__tests__/close-run.test.sh`, under bash 5 and 3.2; end to end with candor in the repo's `scripts/smoke/completion-gate-hook-tests.sh`. That step 4 calls it is agent-graded; candor 0.18.4 sends back a pass without its `closed_by`, on a run `register-run.sh` marked `"closer":"close-run.sh"`. Harness flip, deliberate: `phase.test.sh` and `run-cost.test.sh` looked for phase.sh's clear and run-cost.sh in `run.md`; close-run.sh makes both calls now, so they look there.
- **A `missing:` criterion closes the run and is named (the coordinator's pick, 2026-12-09).** coverage-close's `missing:`, `partial:` and `uncovered:` lines go into `gate-pass.json`'s `not_delivered` and under the printed `Not delivered:` line, and candor's clause 4 holds the closing report to naming each. An index with no `## Coverage` table, or a run with no taskmaster index, closes with `Coverage: not checked — <reason>`, no longer called a gate. Standing: gate with candor 0.18.4+ for the naming; whether a criterion is delivered is not gated.
- **A suite that cannot show green has a recorded way out.** The close reads the suite's receipt, and a receipt keeps a failed run until the same command passes, so one mistyped first command blocked every close at that commit. `check-receipt.sh run --replaces-failed "<why>"` lets a passing run of another command replace it; the entry keeps the failed command and the reason, `check` and the closing report's `Suite:` line say both, and a failing run, or one without the flag, still replaces nothing. The close's `suite:` line prints the recorded command and that call. A project with no suite, one red before the run, or one whose suite rewrites files git sees closes on `reduction-record.sh --kind suite --id suite-<HEAD12> --reason`, which the report must name. Standing: gate — `check-receipt.test.sh` and `close-run.test.sh`; whether the reason is true is recorded, not checked.
- **A `--tracks` run closes the same way.** `track-orchestration`'s final gate ran the suite bare and cleaned up without closing the run; it now runs the suite through check-receipt.sh, then close-run.sh, before any worktree goes. Standing: agent-graded.
- **A hand-written `gate-pass.json` or `closed-run.json` is noted.** `hooks/rv-consent.sh` notes a Write or Edit of either under `task-runner/`, a redirect into one, or one as the last operand of `tee`, `cp` or `mv` (the old `mv active-run.json closed-run.json`) or moved into the dir by that name, naming close-run.sh; it never blocks. Silent: a read, a copy out, the script, a reopen by hand, `rm`, a `gate-pass.json` outside `task-runner/`. Standing: gate — `rv-hooks.test.sh` 2j, the noted cases red on 0.68.11.
- **Docs.** `commands/run.md` step 4 routes the script's exit-1 lines and lists the exit-0 lines the report copies; its coverage line no longer says "gate where run" (the run closed on exit 1). The README gains "The close is one script", and says in "What this does NOT prove" that the counts are the index's, read by the script, while a status word is still the model's call, and that a pass typed with `closed_by` passes.
- **behavioral-gate's SKILL.md closes through the script.** Its no-runner exit and its Enforcement section told the model to write `gate-pass.json` itself, which candor 0.18.4 sends back.
- **Not done.** The out-of-scope list at close (scope.sh's per-call warning replaced by one list) waits on two real runs that count what the warning catches, so it stays out.

## 0.68.12 — 2026-12-09

- **drift.sh reads the request from the last human prompt, back as far as 8 MiB, and an old run no longer mutes it.** The ask was the last string user line, so Stop hook feedback, a compact summary, a slash command's `<command-name>` wrapper, a skill body or a system notification written after the edits became the request, and the hook went silent. The request is now candor gate.sh's `human` prompt: not `isMeta`, not a compact summary, no tool result, not opening `<`, `[SYSTEM NOTIFICATION`, `Stop hook feedback:`, `Caveat:` or `Another Claude session sent`. A fixed 900-line tail missed the prompt of a long turn; the transcript is now read back to the prompt, at most its last 8 MiB, and past that, with 12+ files edited, drift says once that it could not find the request instead of guessing (a 25,000-line turn is found; latency 185 ms there, 435 ms at the bound, 50 ms on a short turn). An `active-run.json` muted drift for good; it mutes now only while the run is live (see the shared test below), so a run on another branch, idle a day or with every card closed no longer leaves both hooks silent. A harness case compares drift's `def human` with candor's. Standing: gate where run — `drift.test.sh`, 14 new cases red on 0.68.11.
- **Runs at once keep every receipt entry, and a tee failure is no failed check.** `check-receipt.sh run` rewrote receipt.json with no lock: eight runs at once kept as few as one entry. The read-modify-write now holds a noclobber lock (`.cc-artifacts/task-runner/.receipt.lock`, holding the run's token; not mkdir, which uutils lets two callers win). One older than 10 s is broken by a rename, which only one waiter wins, and a lock another run took in the meantime is linked back; a run removes only a lock holding its own token. A `tee` that stopped early killed the command with SIGPIPE (recorded as exit 141), and one that failed its file left an empty tail with no word why; the command's own exit is now recorded and its log says `(output not kept: tee exited N writing the temp log)`. A TMPDIR with no room for a temp file runs the command instead of refusing (exit 5). `CHECK_RECEIPT_TAIL_LINES` overrides the 60-line tail. Standing: gate — `check-receipt.test.sh`, 13 new cases red on 0.68.11.
- **`sweep-residual.sh` refuses an option with no value.** `--id` (or `--pattern`, `--dir`, `--file`, `--reason`) as the last argument looped forever; it is now `<option> needs a value`, exit 3. Standing: gate — 5 `sweep-residual.test.sh` cases, each hitting its 10 s cap on 0.68.11.
- **One status-word classifier, in `card-status.sh`.** `--list --words` prints `<id>` TAB `<status word, else ->` TAB `<cell>`, the word read as taskmaster's index-lint reads it: a STATUSES word, whole, followed by nothing, a space, `(` or `:`. `--statuses` prints the vocabulary and takes no other argument; `--list` alone prints what it did. announce.sh, scope.sh, coverage-close.sh, park-check.sh and card-status.sh's own split and in_progress checks read it, so `doneish`, `parked-later` and `done-later` are no longer done or closed anywhere; announce.sh now names `in progress` and `in-progress` as outside the vocabulary (still counted open), as the lint FAILs them. coverage-close and park-check no longer scrape STATUSES; a card-status.sh that prints no vocabulary or no word column exits 3. Standing: gate — `card-status.test.sh`, `announce-hook.test.sh`, `scope-hook.test.sh` and `coverage-close.test.sh`, red on 0.68.11 where the behaviour changed.
- **`card-status.sh` writes 00-INDEX.md atomically.** A temp file beside the real file, with its mode, renamed over it; a symlinked index is written at its target, the link kept, so the temp file needs only the target's directory. Not covered: another hard link keeps the old bytes, and two writers at once still race. Standing: gate — `card-status.test.sh` (a new inode and a link in a read-only directory red on 0.68.11; the mode and no temp file left are guards).
- **One test of whether a run owns the turn, shared by `scope.sh` and `drift.sh`** (`templates/blocks/run-live.md`, held byte-identical by the marketplace's `pc_shared_blocks`). A run is live while `active-run.json`, its index (a symlinked one by its target) or a scope file was written in the last 24 h, it names this session or none, it is on this branch (or HEAD is detached), and a card is open. **scope.sh changed:** it no longer warns for a run idle a day (until a card moves or arms its scope file) or another session's run; drift speaks there instead. A live run mutes drift with or without a scope file: an inline run writes none, and its request names no file. Standing: gate — `scope-hook.test.sh` (a two-day-idle run, its index moving, a scope file armed, a symlinked index, another session, its own, a drifted block copy) and `drift.test.sh`.
- **drift.sh reads more requests right.** A prompt sent from an IDE (leading `<ide_opened_file>…` text) is the request, and so is a slash command with arguments (`<command-args>`), as 0.68.11 read it. After "could not find the request", later calls read only what was written since, not the 8 MiB again, and count distinct files across them. A harness case compares drift's `atext`, `utext`, `lead` and `human` with candor gate.sh's. Standing: gate — `drift.test.sh`. Harness fix: its fixtures shared one transcript and one directory (a counter lost in a subshell), so "silent while a run is registered" passed on another case's marker; each case now has its own.
- **`card-status.sh --closed` and `--reasons`.** The words that close a card and the park reasons are published like the vocabulary; announce.sh, scope.sh, drift.sh and park-check.sh read them instead of writing them out. **announce.sh's note changed:** it names all six status words, `skipped` included (`announce-hook.test.sh` case 20's expected string changed with it). Standing: gate — `card-status.test.sh`, `announce-hook.test.sh` 28, `park-check.test.sh`.
- **The receipt lock is checked again before the rename.** A run renames into receipt.json only while the lock still holds its token; if another run took the lock meanwhile, it starts over from a fresh read (at most 5 times). With no temp file in `TMPDIR`, `run` now says `no receipt written: no temp file could be made in <TMPDIR>, …`. Standing: gate — `check-receipt.test.sh`, both red on 0.68.11.
- **`sweep-residual.sh --id` takes letters, digits, `.`, `_` and `-` only** (it names the state file), and `--glob`, parsed and never used, is gone (exit 3). Standing: gate — `sweep-residual.test.sh`.
- **`track-ports.sh` breaks a stale claim lock by a rename** and writes a claim only while its token is in the lock, so two claims can no longer both take over one stale lock. Standing: gate — `track-ports.test.sh`, red on 0.68.11.
- `README.md` documents `--list --words`, `--statuses`, `--closed`, `--reasons`, the receipt lock and tee note, and drift's request rule, 24 h and 8 MiB.
- Harness only: `track-ports.test.sh` names its expected blocks from a stretch of ports it has probed free below 32768, so a listener on the runner (CI once had one in 47100-47109) no longer fails "the first claim gets the base block".

## 0.68.11 — 2026-12-09

- **An unreadable directory no longer hides a test file from the behavioral gate.** Each runner's own-test probe ran `find … -print -quit | grep -q .` under `set -o pipefail`. When find met a directory it could not read before the first test file, it printed the file and still exited 1, so a run whose tests exist read `no-behavioral-coverage`. The probe now goes by find's output, not its exit status. Standing: gate — `behavioral-gate.test.sh` UD, one case per language (py, js, go, php, rs, rb, java), all red on 0.68.8. Each fixture makes two directories, locks the one find lists first and moves the test file into the other, so no readdir order (hashed, creation or newest first) can put the test first; they skip only where find reads the directory anyway (root).
- **A `--runner` empty-output regex grep cannot read is a usage error.** grep exits 2 on a regex it cannot parse (`(^0 tests`), the empty check read that as no match, and an empty run read `covered`. `--runner` and `--runner-for` now refuse such a regex (exit 3) before anything runs. They also refuse one matching both an empty line and ordinary text (`.*`), which read every run `empty-suite` once the whole suite had run. One matching only an empty line (`^$`) is accepted, though a run that prints a blank line then reads `empty-suite`. Not caught: a regex that never matches an empty run, and a broad one that misses an empty line (`.`), which reads every run with output `empty-suite`. Standing: gate — C5 and an RF case, 3 red on 0.68.8; the empty-regex and `^$` cases pin the rest.
- **A quiet pytest's red reads red under a wrapper exiting 0.** `pytest -qq` prints no stats line, so under a `--runner-for py` wrapper exiting 0 its progress line counted as a suite that ran and its `F` letter went unread: `covered`. An `F` or `E` progress letter (beside pytest-rerunfailures' `R`), a `FAILED <path>.py::<test>` or `ERROR <path>.py::<test>` line, and unittest's `FAILED (<kind>=N` now read `failing-suite`, and the log quotes the line that matched. A green `-qq` run with a rerun (`R..`) now reads `covered`, not `unverifiable-suite`. The built-in pytest run's verdict on exit 1 is unchanged; on exit 0 it gains the same named-red read. A log line opening `ERROR` or `FAILED` with no `.py::` test after it, such as a Rust tracing line, stays prose. A green quiet run is unchanged: pytest 9.2.0 prints its progress line at `-qq` and `-qqq` (run 2026-12-09). **Harness flip, deliberate:** sib "pytest -qq" pinned `.....F.  [100%]` as covered; it now holds a green line, and the F line is its own case. Four cases whose progress line held an `F` while a stats line or Results block was the reader under test hold none now, so that reader alone decides. Standing: gate — 9 sib cases, all red on 0.68.8: an F letter, an E letter, a rerun then an F, a rerun then passes (covered), a real `-qq` failure, a failure and a setup error whose progress line pytest-cov's warnings split, and two unittest reds (a failure; an unexpected success after a skip); two prose cases (a tracing line, `FAILED (see deploy.log)`) pin the narrower match.
- **A non-zero exit that names no failing test says so.** `failing-suite` logged "tests ran and at least one failed" for any non-zero exit, a coverage threshold or a linter chained after the suite included. That line now needs the output to name a failing test the way its runner reports one; otherwise the log says "the runner exited N with no failing test named" and quotes the last line naming fail, error or a threshold, else the last line: pytest-cov's `FAIL Required test coverage …`, not the green `1 passed` after it. A zero count (`0 failures`) names no cause. go's package `FAIL` line names no test: goleak and a TestMain check print it after every test passed. The verdict is unchanged: `failing-suite`. Standing: gate — 6 cases (a jest coverage threshold, eslint after jest, pytest-cov's threshold, goleak, a linter after a `--runner` count, and a `--runner` whose only failure word is a `0 failures` count, which quotes the last line), red on 0.68.8; 9 red cases check the named line. Not pinned: the failure lines no case prints (vitest, mocha, bun, Playwright, TAP, jest's `FAIL <file>`, node's `fail N` behind a js script, go's test timeout panic, gotestsum, minitest errors, cargo's `test result: FAILED` behind a plain `--runner`); a wrong one changes only the log line.
- **No temp file and no /dev/fd behind a text test.** negative-control's classify_red grepped here-strings, which bash writes to a temp file: always under bash 3.2, past 64 KiB from 5.1. Where none can be written, bash skipped the grep, every tier read no match, and a build red read `unknown`, which passes as discriminating. Both scripts' `text_grep` now pipe the text to a reader that drains what grep leaves, so no SIGPIPE, no temp file and no /dev/fd path, which a process substitution opens and which is absent on Linux without /proc; behavioral-gate's pytest stats reader and cause-line quote read plain pipes. Standing: gate — 4 `negative-control.test.sh` cases under a file-size limit of 0, red on 0.68.8, each red when its own tier alone goes back to a here-string (they skip where that limit does not fail a here-string); taking the drain out of either helper turns the long-output cases red. Recorded: the /dev/fd case, which no harness here can produce.
- **Docs say what the code does.** behavioral-gate's SKILL.md: the recorded exit's `reduction-record.sh` call draws a note from `rv-consent.sh`; no hook asks. Its Enforcement paragraph names `nc/` with the hand-written records the hook notes. The script header names PHPUnit's `ERRORS!` beside `FAILURES!`, moves "an `--entrypoint` smoke never stands in for a suite" out of Misses, and says when a red count before a two-word kind reads covered. `runners.md` limits "a kind is any one word" to the stats line. The 0.67.1 entry names PR #330's review for the planner gap; the 0.67.3 entry's parenthetical, headline, test names and word-boundary Miss are corrected. Harness only: two word-boundary sib cases pin the awk's checks (the trailing one had no case), and seven harness comments that retold old bugs state the standing behaviour or are gone, as is one `negative-control.sh` comment.

## 0.68.10 — 2026-12-09

- **Only `done` counts as done at close, and a word outside the vocabulary is named.** `scripts/coverage-close.sh` counted `complete`, `completed`, `merged` and `✅` as done while taskmaster's index lint FAILed each, so a criterion could read delivered on a cell no other reader accepts. It and `scripts/park-check.sh` read the words from `card-status.sh`'s `STATUSES` and print `status: card <id>: "<cell>" does not open with a task-runner status word (…); write its true status with card-status.sh --card <id> --to <word>` (coverage-close adds `, then run coverage-close again`) for any other first word (an empty cell, `blocked-by` and `doneish` included), counted not done, and exit 1. park-check had ignored such a cell. Both read bytes (`LC_ALL=C`), as the lint does. Standing: gate where run — `coverage-close.test.sh` and `park-check.test.sh`, red on 0.68.9; taskmaster's `index-grammar.test.sh` checks the lint and both readers agree on each word, LF and CRLF. A run started before this version: fix its `status:` lines with card-status.sh, then run coverage-close again; coverage-close's `status:` line says so (a `--tracks` run under the old SKILL wrote `merged` into card cells, so every track criterion now reads `missing:` until then). Not covered: `commands/run.md` step 4 routes only the older lines and still reads coverage-close's exit 1 as a criterion with no done card, and `README.md`'s park-check paragraph lists only the older lines.
- **A card-status.sh failure is no verdict.** coverage-close and park-check read card-status.sh exiting 2 (I/O) or 127 (missing) as "no card table with a Status column"; they say `card-status.sh --list failed (exit N)`, and name a card-status.sh with no `STATUSES` line, each exit 3. A card table with no rows reads "the card table has no numbered card rows", and coverage-close prints no `missing:` line beside it. Standing: gate where run — 4 `coverage-close.test.sh` cases and 2 `park-check.test.sh`, red on 0.68.9.
- **park-check names a split child on no milestone `Cards:` line.** A split appends its children to the card table; left off every `Cards:` line, plan-overlap.sh and `--tracks` never see them. When every milestone has a `Cards:` line (index-lint's orphan rule), `split-orphan:` names the child and the parent's milestone line. Milestone headings are read with plan-overlap.sh's own test, so a child under a heading plan-overlap reads is seen. Standing: gate where run — 5 `park-check.test.sh` cases, one red on 0.68.9. Not covered: `task-execution/SKILL.md`'s split step still says only to append the children.
- **`--tracks` writes a milestone's state on its `Status:` line.** `skills/track-orchestration/SKILL.md` and its `references/algorithm.md` wrote `queued`, `running(worktree)` and `merged` into `00-INDEX.md` with no place named, so they landed in card cells, where announce and scope count them open and the close names them. The orchestrator now writes `Status: <state>` under a track milestone's heading (none for a serial milestone), and each card's cell keeps `done` or `parked` through `card-status.sh`. A milestone's `merged (<sha>)` and its cards' `done` are written only after the merge commit exists (§ Merge step 3), since § Merge can still park a green track; a parked track's cards carry the worker's own reason, or `evidence` for a conflict, an overlap or a timeout. The SKILL owns the states; taskmaster's grammar cites it. Standing: recorded; taskmaster's lint checks the line's form on the next write outside the run.
- **One card table.** The card table read is still the first: one index has one, and taskmaster's lint FAILs a second.


## 0.68.9 — 2026-12-09

- **`register-run.sh` writes the build sentinel through the new `scripts/phase.sh`, never by hand.** `phase.sh` runs taskmaster's `phase-sentinel.sh`: the copy the plugin registry records for this project (local, then project, then user scope, as Claude Code's settings rank them; the higher version directory name on a tie; a git worktree's project-scope install, recorded at its main checkout, and an install recorded from the shell's subdirectory count), read from `claude plugin list --json` under a 10 s timeout or else `installed_plugins.json`; else this marketplace's newest; else the plugin cache's newest (said on stderr); it honours `CLAUDE_CONFIG_DIR`. Without taskmaster, or with one that exits 0 leaving no per-session file (before 0.56.0), the phase-writer block's fallback writes the same minimal file register-run used to write itself, silently in the first case and saying so on stderr in the second, so the reminder hooks that own an earlier phase still stand down. A sentinel an older plugin left under `.claude/cc-phase/` stays until the clear. Standing: gate (`scripts/__tests__/phase.test.sh`, `register-run.test.sh`, `pc_shared_blocks`).
- **Two registrations at once no longer collide on one temp file.** A fresh registration wrote `active-run.json.tmp`, a name every caller shared: two at once truncated each other's file and one exited 5, and a file or link already at that name was written through. Each write now takes its own `mktemp` file beside `active-run.json`, with the mode a plain redirect gives, so the rename stays atomic; one ended by HUP, INT or TERM before its rename is removed. Standing: gate (`register-run.test.sh`: a planted link at the old name is left alone; twelve registrations at once all exit 0 and leave whole files; the umask's mode; a TERM before the rename leaves no temp file).
- **`/task-runner:run` clears the sentinel at the close with `scripts/phase.sh clear`** instead of deleting the file by hand; without taskmaster the fallback clears it. Standing: gate for the text (`phase.test.sh`; a command spelling the sentinel's JSON or deleting the file fails the marketplace's `validate.sh`); recorded for the model running it.

## 0.68.8 — 2026-12-08

- **A hand-written `nc-pass-*.json` is noted (the user's pick).** `negative-control.sh --verify` writes this record from its own process, and candor counts it as the card's negative control. A Write, Edit or redirect into `nc/nc-pass-<card>.json` now draws the same "hand-written" note as the other script-written records, naming the script to run instead. **Harness flip, deliberate:** `rv-hooks.test.sh` 2e pinned a redirect into `nc-pass-04.json` as silent. That case moved to 2h's noted list, with a `Write` case, a variable-dir case and a bare name after `cd nc`. Standing: gate — 5 cases, all failing on 0.68.6.
- **A record kind counts only in its own dir.** The Bash branch accepted any script-written kind under any of `rv/`, `rt/` or `bg/`. So `rt/rv-seen-05.json`, `rv/bg-abc.json` and `bg/rt-lens-x.json` drew the "hand-written" note, though the gate never reads those paths. Each kind now pairs with its dir, as the Write branch already did: `rv-seen-`, `rv-agent-`, `rv-exempt-` and `range-` with `rv/`; `rt-lens-` and `rt-critic-` with `rt/`; `bg-` with `bg/`; `nc-pass-` with `nc/`. Standing: gate — 6 silent cases. 3 fail on 0.68.6; the 3 that also pass there are controls.
- **noclobber's `>|` is a redirect too.** `echo … >| rv/rv-seen-05.json` and `>| rv/rv-skip-07.json` drew no note. Standing: gate — 3 cases, failing on 0.68.6.
- **The note names the skipped card, not one chained before it.** In `review-skip.sh --card 04 --exempt leaf && review-skip.sh --card 03 --reason "…"`, the note named card 04: the first `--card` in the call. The card, the reason and the kind of reduction are now read from the reduction's own command: Bash's raw command, from the separator before its quoted `--reason` or `--skip` to the one after it. A newline separates; a `;`, `&` or `|` inside quotes or `$(…)` does not, so `--id "bg-$(git rev-parse HEAD | cut -c1-12)"` keeps its script's name. Without a quoted reason (a redirect), the whole call is read, as before. A redirect into an `nc-skip` chained after another reduction gets its own "Also" line naming `nc-<card>`; a read of the record does not. Standing: gate — 8 cases, 5 failing on 0.68.6 (three chains, a two-line command, the chained `nc-skip`). The controls are `$(…)`, a reason holding `;` and `|`, and a `cat` of the record after `negative-control.sh --skip`.
- **`review-skip.sh --exempt no-reviewer-installed` is checked (the user's pick).** The exemption counts as the card's review at candor's clause 4, so the script refuses it (exit 4, nothing recorded, the reviewer to dispatch and the `--reason` form named) where it would waive a review an enabled reviewer still owes. That means code-review before any review of the card is recorded in this run, the range or milestone review while code-review is enabled, and ui-ux on a card whose review diff names a UI file, read as candor reads it. A missing architecture or security reviewer, which the gate does not ask for, is recorded as task-execution says. "Enabled" is read from `claude plugin list --json`: an enabled row for this project or at user scope, which this repo's `.claude/settings.json` or `.claude/settings.local.json` does not turn off. Whichever of the two exists is read. A UI review diff of any length is read whole; under pipefail, `grep -q` cut a long one short. The exemption is recorded, with a note that the check could not run, when there is no `claude` in `PATH` or no `jq`; when the CLI fails, prints no JSON list, or passes `REVIEW_SKIP_CLI_SECONDS` (60; `timeout`, else `gtimeout`, else perl's `alarm`, which ends only the exec'd process, so a CLI child holding stdout is not bounded there); or when jq cannot read the list. `--exempt leaf` stays unchecked until a leaf marker exists. Standing: gate — a new `scripts/__tests__/review-skip.test.sh` drives a stub CLI (31 cases, 18 failing on 0.68.6), the perl path among them where perl exists. Misses: a UI card with no review diff, and reviewers other than code-review and ui-ux.
- **review-skip.sh asks the report to name the review.** Its stderr said the skip "must appear under Skipped:", which reads as a block form candor does not use for cards. It now says to name it and why, for example `Skipped: review of <card> — <why>`. That form keeps a skipped review apart from a skipped card. Standing: gate (`review-skip.test.sh`).
- **rv-observe drops a sentence's full stop from an id.** "RV-CARD: 05." recorded `rv-seen-05..json` and `return-05.@….md`, so card 05's ui-ux-reviewer record never matched. "RT-LENS: logic." wrote `rt-lens-logic..json`. Trailing dots are now dropped and an inner dot is kept (`1.4`). Standing: gate — 3 cases, failing on 0.68.6.
- `README.md` says the same: a hand-written `nc-pass` is noted, a hand-written `nc-skip` owes its report line with candor 0.18.3+, and a `no-reviewer-installed` exemption can be refused. Harness only: three `rv-hooks.test.sh` comments that retold old bugs (2e, 2f, 2h) now state the standing behaviour.

## 0.68.7 — 2026-12-08

- **`plan-overlap.sh` reads a card's own `<depends-on>` only.** It read every element in the card, so a prose example, a `<must-not>` child or a second element added a dependency, and two cards could read as a cycle (exit 3, no plan). It reads the first element that opens a line outside a `<must-not>` block (a self-closing `<must-not/>` opens none) and a ``` or ~~~ fence, as taskmaster's `card-set-lint.sh` does. Standing: gate — five `plan-overlap.test.sh` cases, four of them red on 0.68.6 (the self-closing one pins the new reader).
- **A CRLF index and a Latin-1 path.** `--index` drops a line's trailing CR, so a milestone heading with no title no longer prints its id with a CR in it; and the planner reads bytes (`LC_ALL=C`), so a `<file>` path holding a Latin-1 byte is no longer dropped in a UTF-8 locale, which read both cards as `no-files` and hid their overlap. Standing: gate — three `plan-overlap.test.sh` cases, red on 0.68.6 (the Latin-1 one where C.UTF-8 makes the hazard real; elsewhere it prints SKIP). Not covered: a numbered notes file still reads as a card here.

## 0.68.6 — 2026-12-08

- **`register-run.test.sh` keeps the last `PATH` entry when it filters out the CLI.** Its no-CLI `PATH` came from a `while read` loop over `PATH` split at `:`. The last entry has no newline after it, so `read` dropped it, and where that entry is the only one holding `mkdir` (Alpine's `/bin`) four cases failed with "cannot create …". The loop now reads a last line that has no newline. Harness only; `register-run.sh` is unchanged.
- **The bash 3.2 cases are a gate now.** The repo's CI job `plugin-tests-bash32` runs every plugin harness under bash 3.2.57 (macOS `/bin/bash`) in a Linux container and fails the build on a red one. 0.68.2 and 0.68.5 called their bash 3.2 cases recorded because no CI job ran bash 3.2; that standing is now gate for every case the harnesses run there. macOS's own userland (BSD find, APFS) is still not run.

## 0.68.5 — 2026-12-08

- **`hooks/scope.sh`'s three other `-nt` tests order files within one second under bash 3.2.** A scope file older than the run's registration (`active-run.json`) is dropped, and the bash-effects marker is read only when newer than the registration, both for an interpreter's writes and for a failed call's named targets. bash 3.2 (macOS `/bin/bash`) reads `-nt` to the whole second, so in the registration's own second a stale scope file stayed live, an interpreter's write went unread, and a failed call's target older than the marker was reported as changed. All four tests, `bash_rel`'s included, now go through one `newer` helper: `-nt`, then `find -L … -newer` only when neither `-nt` direction holds, which under bash 3.2 and 4 means two files in one second. Under bash 5 the answer is `-nt`'s, and find runs only for two identical timestamps; a missing marker is settled by `-nt` too. Standing: recorded for bash 3.2 — five new `scope-hook.test.sh` cases pin the files into one second with python3 `os.utime`; the three that need the order fail under bash 3.2 on 0.68.2 and pass on 0.68.5 (bash 3.2 with GNU find, Linux container), the two written-before neighbours pass on both, and no CI job runs bash 3.2 yet. Under bash 5 all five pass on both versions.
- **0.68.1's same-second case no longer passes by luck.** "failed redirect: a named target older than the previous call's marker is not reported" needed the target and the marker to land in one wall-clock second, so under bash 3.2 a `-nt`-only `bash_rel` could pass it. Both files are now pinned into one second, target first; with `bash_rel`'s test put back to `-nt` alone the case fails on every run under 3.2. Harness only. Standing: recorded (3.2 only).
- **`scripts/check-receipt.sh` runs under bash 3.2.** `local -x GIT_INDEX_FILE` with no value makes bash 3.2 export an empty `GIT_INDEX_FILE`, so git read the index path `./`, `cp -p` failed and no receipt was written (`check-receipt.test.sh`: 41 failures under 3.2). The variable is declared with its value once the temporary index exists; `tree_digest` stays byte-identical to git-workflow's `receipt-fresh.sh`. Under bash 5 git sees the same environment at each step (probed with `GIT_INDEX_FILE` unset and inherited). Standing: recorded for bash 3.2 — `check-receipt.test.sh` passes under 3.2 now (Linux container), and no CI job runs bash 3.2 yet; gate for the twin — `scripts/smoke/receipt-contract-tests.sh` fails when the two functions differ.
- **0.68.2's entry says what was run.** macOS find's full-timestamp compare was read from source, not run; the 3.2 pass was a Linux container with GNU find; CI checks `-nt` and `-L` under bash 5, not the find half. The comment above `bash_rel`'s test says why `-nt` stays: busybox find reads whole seconds. Docs only.

## 0.68.4 — 2026-12-08

- **The behavioral gate reads long runner output right.** `scripts/behavioral-gate.sh` tested captured runner output with `printf … | grep -q` under `set -o pipefail` in 25 places. When the match came early and more than a pipe buffer (64 KiB) followed it, grep stopped reading, `printf` died of SIGPIPE and the test read false. A PHPUnit `FAILURES!` followed by more than that and a later test count (a wrapper's next suite) read `covered` when the wrapper exited 0; a `--help` that printed usage, then a long listing, then exited non-zero read as a crash (`entrypoint-error`); an early empty or covered signal fell to `unverifiable-suite`; and a `--differential` marker early in long output was misread both ways (a wired flag drew `dead-affordance`, an unwired one passed). Each test now reads the text through a process substitution, with no temp file; the pytest readers' here-strings do too. Standing: gate — 25 `race:` cases in `behavioral-gate.test.sh`, all red on 0.68.2, each red when its own site alone is reverted. Not covered: a new pipe of this shape, which no check refuses.

## 0.68.2 — 2026-12-08

- **`hooks/scope.sh` dates a failed call's named target to the sub-second under bash 3.2.** A command that fails may stop before its redirect, so a named target older than the previous call's marker is skipped. The test was `-nt` alone, which bash 3.2 (macOS `/bin/bash`) and bash 4 compare to the whole second: a file written in the marker's own second was reported as this call's edit, with "revert this edit". The target is now skipped when `-nt` or `find -L … -newer` says the marker is newer. `find -L` follows a link as `-nt` does, and GNU and macOS find compare the full timestamp (macOS: read from apple shell_cmds, not run on a Mac). Neither test says "newer" wrongly, so under bash 5 the answer is `-nt`'s, also where find reads whole seconds (busybox). Standing: gate under bash 5 for `-nt` and for find's `-L` — two new `scope-hook.test.sh` cases fail when `-nt` is dropped (a find that never answers) or `-L` is (a link written through after the marker); the find half itself recorded (3.2 only) — "failed redirect: a named target older than the previous call's marker is not reported", named in 0.68.1, passes under 3.2 now (bash 3.2 with GNU find, Linux container), and no CI job runs bash 3.2 yet. Not changed: the hook's three other `-nt` tests (a scope file and the marker against `active-run.json`) still read whole seconds under bash 3.2; no harness case puts those files in one second.

## 0.68.1 — 2026-12-07

- **`scope-hook.test.sh`'s ten `"$(case …)"` checks run under bash 3.2.** bash 3.2 (macOS `/bin/bash`) closes a `$(…)` at a case arm's `)`, so each check ran a cut-off `case` and failed with a syntax error. The arms now open with `(`. Harness only. Known, not fixed here: under bash 3.2 one case still fails ("a named target older than the previous call's marker is not reported"). `hooks/scope.sh` compares a target to its marker with `-nt`, which bash 3.2 reads to the whole second, so a file written in the marker's second is reported as an edit.

## 0.68.0 — 2026-12-07

- **One parser for the index's card table.** `scripts/card-status.sh --index <00-INDEX.md> --list` prints `<id>` TAB `<status cell>` for each row of the first table with a card and a status column, and writes nothing. `hooks/announce.sh`, `hooks/scope.sh`, `hooks/spawn-cap.sh`, `scripts/coverage-close.sh` and `scripts/park-check.sh` read the index through it. The three hooks matched `| NN |` lines, two digits only, anywhere in the file, and took the last cell as the status: a card `100` or a `| 1 |` row was invisible, so with card 100 the only open card `scope.sh` read the run as finished and went silent, and a `| 07 |` line outside the table was counted as a card. coverage-close and park-check read every card table; they now read the first, as `card-status.sh` writes it (taskmaster's index lint refuses a second). What each status word counts as is unchanged. A CRLF index whose card-table header has no closing pipe reads as its LF form, which `card-status.sh` already read (a write keeps the row's CR); `coverage-close.sh` reads a CRLF `## Coverage` table and one whose header or separator has no closing pipe. Standing: gate — `card-status.test.sh` (3 cases), `announce-hook.test.sh` 25, `scope-hook.test.sh` and `spawn-cap.test.sh` (1 case each, each failing on 0.67.3); taskmaster's `index-grammar.test.sh` feeds one index to all five in CI.
- **A `skipped` card is closed but not delivered (the user's pick).** The readers disagreed: announce and scope counted it closed, coverage-close not done, park-check did not read it, and task-execution forbade it. Now task-execution allows it for a card deliberately not built (the user dropped it, or a decision made it moot; a hard card still parks on evidence), progress and the close count it finished, coverage-close keeps its criteria `missing:` for the report's `Not delivered:`, park-check prints `skipped: card <id> — <cell>` without changing its exit, and the closing report names each on its own line, `Skipped: <id> — <why>`. `card-status.sh --to skipped` needs `--detail` saying why the card was dropped. `gate-pass.json` takes `"cards_skipped":N` beside the other counts (candor 0.18.0 counts it closed and holds the report to naming the card). Standing: gate — `park-check.test.sh` (2 cases), `card-status.test.sh` (2), `coverage-close.test.sh`, `announce-hook.test.sh` 26, `scope-hook.test.sh` (1 case each); naming in the report is a gate with candor installed.
- **Review mode reads only the exact `Verify: range` line.** `run.md` step 1 skipped the range-or-per-card question when the index had any `Verify:` line, while candor reads range only from the exact line above the card table, so a `verify: range` run skipped its per-card reviews and was then held for them at close. Now only that line skips the question; another `Verify:` line meaning range is rewritten into that form, or asked about, before the first card. task-execution and the README say a run ends when every card is done, parked or skipped. Docs only.
- **The range-verification procedure lives here (the user's pick).** `run.md` step 1, task-execution and overseer's `range-verify.md` each pointed at another as the procedure. It is now `skills/task-execution/references/range-verification.md` (moved from overseer, unchanged steps); run.md and task-execution point there, and overseer's page points here. Docs only.
- **task-execution says `blocked`.** A dependency-blocked card was to be "marked blocked-by", a word `card-status.sh` refuses; it is `blocked` (`--detail "by <id>"`). Docs only.

## 0.67.3 — 2026-12-07

Fixes from the post-merge reviews of 0.67.2 (PR #337): one medium and the lows.

- **A plugin's kind outside `[a-z]+` after pytest's own no longer hides a red count.** `py_stats` kept only the matched part of a line, so under a `--runner-for py` wrapper exiting 0, "==== 1 failed, 3 passed, 1 flaky-retry in 0.12s ====" (a plugin's kind after pytest's own) matched nowhere, and "==== 1 failed, 1 flaky-retry, 3 passed in 0.12s ====" kept only "3 passed in 0.12s"; with a `-q` progress line before either, the run read `covered` (0.67.1 read the middle order `failing-suite`, and pytest's own order `covered`: its kind was `[a-z]+`, so no part matched and the progress line counted). A kind is any one word now, so the whole line is one stats part and its "1 failed" reads red in either order; "connect: 1 failed attempt, 2 retries in 1.5s" (two words) still reads prose. A part that follows a count item no part could start from ("job_1 failed, 3 passed in 0.12s") voids its line and leaves a marker, so `-q` progress and `Ran N tests` do not stand in for it and the run reads `unverifiable-suite`. "up: 2 retries in 1.5s 1 failed, 3 passed in 0.02s" reads `failing-suite`. Standing: gate — `behavioral-gate.test.sh` sib "a plugin kind after pytest own kinds, -q progress line", "a plugin kind in the middle, -q progress line" and "a plugin kind in the middle" (fail on 0.67.2), "an identifier glued to a count", "a timing phrase, then a red stats part"; sib "a Results header, prose, then a count" and redsib "a detail line before the only error" pin the Results-block rules (each fails when its awk rule is removed). Misses: a voided line loses a red part it holds; a two-word kind before a part ("1 failed, 2 flaky retries, 3 passed in 0.12s") is not read, so that run reads `covered`; the trailing word-boundary check has no test (sib "an identifier glued to a count" pins the leading one).
- **The hand-written record note sees `RV="$(…)"/…/rv`.** A dir variable whose `"…"` span closes before the path drew no note. The value pattern reads a quote as an ordinary value character, though never across a space or `;`. Standing: gate — `rv-hooks.test.sh` 2h (fails on 0.67.2); `OUT="$(cd …/rv && pwd)/../dist"` stays silent.
- **Doc and test tightening, no behaviour change.** `rv-observe.sh` names its lens and critic variables (it reused `$v`). code-redteam and `runners.md` name their standing; the 0.67.2 entry no longer says "never a false pass" or that pretty and sugar both read unverifiable on 0.67.1; rv-hooks comments and the silent neighbour case say what they guard.

## 0.67.2 — 2026-12-07

Fixes from the post-merge reviews of 0.67.1 (PR #336): five medium findings and one low.

- **A red-team call counts as a lens or the critic, not both.** `rv-observe.sh` recorded the first `RT-LENS` and the first `RT-CRITIC` of a call (0.67.1), so three dispatches, one of them also carrying `RT-CRITIC`, passed candor's panel check (3 lenses, 1 critic) while code-redteam spawns the critic as its own agent. Now a call carrying an `RT-LENS` records that lens only; `RT-CRITIC` is recorded, and its return saved, only from a call with no `RT-LENS`. A run whose critic rode on a refuter's dispatch now blocks with candor installed. Decided by the user as "3a" (2026-12-07). code-redteam's coverage-markers paragraph says to keep lens markers out of the critic's prompt. Standing: gate — `rv-hooks.test.sh` 2f' (3 cases asserting rt/'s exact listing, one record and one return file per call; the both-markers case fails on 0.67.1, and the two ordering cases, whose first id in the text is last alphabetically, fail under a sorted pick that the old 2f' passed). Misses: a critic whose prompt quotes an `RT-LENS` marker is read as that lens, so the panel reads a critic short (usually a false block; a quoted lens id no refuter ran adds a lens record, so two refuters, that critic and a critic-only call reach 3 + 1).
- **pytest's red check reads the stats part of a line, not the whole line.** Under a `--runner-for py` wrapper, "connect: 1 failed attempt, 2 retries in 1.5s" then "4 passed in 0.02s", exit 0, read `failing-suite`: the first line ends in a stats-shaped "2 retries in 1.5s", and the red check then found "1 failed" at its start. Only the matched part counts now (`grep -oE`), so that run reads `covered`; a red stats line still reads `failing-suite`. Standing: gate — `behavioral-gate.test.sh` sib "a retry log, then pytest" (fails on 0.67.1) and redsib "pytest after a retry log" (red on both). Misses: prose that is itself stats-shaped ("1 failed, 2 retries in 1.5s") still reads red.
- **A green pytest-sugar or pytest-pretty run reads covered again.** Both plugins print `Results (0.01s):` and one indented `4 passed` per kind instead of pytest's stats line, so 0.67.1 read a green `--runner-for py` run under sugar, or pretty at default verbosity, as `unverifiable-suite` (0.67.0 read it covered, matching `N passed` anywhere), and candor blocked. Pretty `-q` prints a bare progress line, so 0.67.1 read it covered; a red `-q` run under a wrapper exiting 0 read covered too, a false pass the block closes (0.67.3 pins it). That block now counts as the evidence a suite ran and for the red check (`N failed`, `N error`). Shapes from pytest 9.2.0 with pytest-sugar 1.1.1 and pytest-pretty 1.3.0, run locally on 2026-12-07. Standing: gate — `behavioral-gate.test.sh` 2 green sib and 2 red redsib cases (all 4 fail on 0.67.1); a `Results` header with no count stays `unverifiable-suite` (on both). Misses: a block whose lines carry a prefix (a compose service name), another plugin's summary shape.
- **The hand-written record note sees a dir variable built with `$(…)`.** `RV="$(git rev-parse --show-toplevel)/.cc-artifacts/task-runner/rv"; echo '{}' > "$RV/rv-seen-05.json"` drew no note: the value pattern stopped at the space inside `$(…)` (0.67.0 noted it). A `$(…)` or backtick span in the value is read whole now. Standing: gate — `rv-hooks.test.sh` 2h (2 noted cases fail on 0.67.1; `OUT="$(…)/dist"` stays silent, on both).
- **behavioral-gate step 3 says which diff needs `--runner`.** It said an opaque surface needs `--runner`, without the condition the script has: only an opaque-only diff (a `.sh`, or a type no runner resolves, docs at most); beside a resolved runner that suite's verdict stands (step 1). Doc only.

## 0.67.1 — 2026-12-06

Fixes from the post-merge code review of 0.66.0 (PR #329), one high and five medium findings, plus a planner gap the post-merge review of PR #330 found.

- **A green pytest run under a wrapper no longer reads red on prose.** 0.66.0 read red on `N failed` or `N errors` anywhere in a `--runner-for py` wrapper's output, so a wrapper printing ruff's "Found 3 errors (3 fixed, 0 remaining)." or a warning's "1 failed attempt" before "4 passed in 0.02s", exit 0, ended `failing-suite`, and candor blocked a green run. Only pytest's stats line (`N <word>, … in <secs>s`, a pytest-subtests `N subtests passed` item and an older pytest's `in <secs> seconds` included, framed by `=` or not) is read now, for red and for the count that shows a suite ran: a wrapper exiting 0 with prose and no stats line, `Ran N tests` or progress line reads `unverifiable-suite`. A red suite still reads `failing-suite` ("Red = fail" stands). Standing: gate — `behavioral-gate.test.sh` (3 cases fail on 0.67.0; framed, subtests and `seconds` red cases pin the other side). Misses, unchanged: another runner's wrapper exiting 0 over a failing test, and `pytest -qq` progress letters under a wrapper exiting 0.
- **One red-team dispatch records one lens, reversing part of 0.66.0.** `rv-observe.sh` recorded every `RT-LENS` and `RT-CRITIC` marker of a call (0.66.0), so one dispatch naming three lenses and a critic wrote four records and passed candor's 3-refuter panel with one agent, where code-redteam asks for three blind refuters. Now the first `RT-LENS` and the first `RT-CRITIC` of a call are recorded, and their return saved; the rest are ignored, so three lenses take three dispatches. `RV-CARD` and `RV-RANGE` still record every marker. A run that sent its panel as one call now blocks with candor installed. Standing: gate — `rv-hooks.test.sh` 2f' (fails on 0.67.0). Misses: whether the three dispatches were blind to each other.
- **A negative-control record is valid JSON whatever it holds.** The `nc-pass` and `nc-skip` records were built by string, escaping only `\` and `"`: a Verify with a newline or tab, a target with a quote, or a skip reason with a control character wrote invalid JSON, and candor's signature read failed, so an `unknown` control went unnamed. jq builds them now; without jq, control characters are dropped, as `review-skip.sh` does. candor 0.17.2 reads a record it cannot parse as `unknown`. Standing: gate — `negative-control.test.sh` (3 cases, all fail on 0.67.0; one runs with jq off the PATH).
- **The hand-written record note fires only for a record dir.** `rv-consent.sh` read any shell redirect into a file named `range-*.json`, `bg-*.json`, `rv-seen-*.json` and the like as a hand-written run record, so `node build.js > dist/range-slider.json` or `curl … > assets/bg-hero.json` in a registered run drew a false note telling the user and the model to dispatch a review or run the gate. The redirect must now land in an `rv/`, `rt/` or `bg/` dir, as the Write/Edit branch already required: written before the name (`rv//` and `rv/./` too), held in a variable the same command sets, or for a bare name the dir of the command's last `cd`, else the session's cwd. Standing: gate — `rv-hooks.test.sh` 2h (3 silent cases fail on 0.67.0; a relative `rv/`, a quoted path, a bare name after `cd` or under an `rv/` cwd, a variable-held dir, `rv//` and `rv/./` stay noted). Misses: a dir held in a variable set before the command, a quoted dir segment (`'rv'/`), `pushd`.
- **The planner reads a `<depends-on>` list wrapped over lines.** `plan-overlap.sh` read the element line by line, so a wrapped list read as no dependencies and a consumer was planned beside its producer. taskmaster's card-set-lint accepts the wrapped form since 0.66.1, which removed the FAIL that used to stop such a card set. The card is read as one stream now, as card-set-lint does. Standing: gate — `plan-overlap.test.sh` (2 cases fail on 0.67.0).
- **behavioral-gate says what an entrypoint and a mixed diff prove.** SKILL.md step 3 said a smokable `--entrypoint` satisfies the zero-check, which no version of the script did (0.65.0 exited 0 on a shell-only diff before the smoke ran). Step 3 now says a `--help` smoke never stands in for a suite and an opaque surface needs `--runner`. Chosen over letting the entrypoint pass the opaque branch: a `--help` smoke proves the script starts, not that the changed logic works, so a deploy script's untested change would read `covered`. Step 1 says a `.sh` beside a file whose runner resolves is not run by the gate. The script header and `runners.md` match. Standing: gate for the entrypoint (`behavioral-gate.test.sh` 3d, a pin that passes on 0.67.0 too); the mixed-diff limit is recorded.

## 0.67.0 — 2026-12-06

- **A reviewer's return is saved whole, so the fix loop reads it and not a cut-off summary.** One run took cut-off reviewer text as its fix source and lost an item. `rv-observe.sh` now writes the returned text of an `Agent`/`Task` call to `rv/return-<card>@<type>.md` (`rt/return-lens-…` and `rt/return-critic-…` for `RT-LENS`/`RT-CRITIC`), only for a call whose `status` is `completed`, replaced whole on a re-review, removed when a re-review returns no text, cut at 64 KiB with a marker, and cleared by `register-run.sh` on a fresh registration. `reviewer-routing.md` and `task-execution` tell the orchestrator to Glob `rv/return-<card>@*.md` (`<type>` writes `:` as `.`) and read it; a missing file is not a clean review. Built on a live `claude -p` 2.1.337 probe (2026-12-06): a completed call carries `tool_response.content[].text`; under `-p` the same foreground call came back `async_launched` with no text. Not covered: a background launch and a hand-back (never produced, so no shape is pinned: no file is written), a `Skill` call's return (so an `RV-RANGE` review saves no file), and a payload shape another host version sends; a multi-byte character can be cut at the 64 KiB edge. Standing: gate — `rv-hooks.test.sh` 2i (12 cases; the status filter and stale-removal cases fail on the first 0.67.0 commit, the cap, RT-CRITIC and path-guard cases fail under a mutation of the hook) and `register-run.test.sh` (delete-on-fresh fails before the change; keep-on-resume pins the other side), fixtures from the recorded payloads, scrubbed.

## 0.66.0 — 2026-12-06

- **A red suite is a failing verdict, not `covered`.** `behavioral-gate.sh` returned `covered` for any run that printed a test count, red or green: pytest's exit 1 and PHPUnit's `FAILURES!` read covered, and no other parser read the exit code. Now a run that shows a count and exits non-zero is `failing-suite` (exit 2) on every runner, `node --test` and a plain `--runner`; pytest's `N failed` and PHPUnit's `FAILURES!`/`ERRORS!` read red even under a wrapper that exits 0. Runs that closed on a red suite now block with candor installed. The case `--runner-for py, a red suite with a pytest summary -> covered(0)` asserted the old reading on purpose (the gate measured coverage and left the pass to the suite receipt, which nothing read); it now expects `failing-suite`. The README, the behavioral-gate skill and the script header now say what the verdict means. Decided as TR-Q3 ("Red = fail"). Standing: gate — `behavioral-gate.test.sh` (1 case flipped, 11 added; all 12 fail on 0.65.0). Misses: another runner's wrapper exiting 0 over a failing test.
- **A negative control whose red matches no runner signature still passes, and must be named.** `negative-control.sh` counted a red outside its signature list (a plain `exit 1` with a diff) as discriminating and said nothing; that was deliberate (Fix 2, and the header's Misses line). It still passes, but its `nc-pass` record carries `"signature":"unknown"` (a recognised red `"assertion"`), stderr names `nc-<card>`, and candor 0.17.1 makes the closing report name it. Decided as F10 ("Pass, but disclose"). Standing: gate with candor — `negative-control.test.sh` (2 record checks, failing on 0.65.0).
- **A shell-only diff no longer passes the behavioral gate unrun.** `behavioral-gate.sh` filed `.sh` with the doc types, so a diff touching only shell scripts ended `no-executable-surface` (exit 0) with nothing run, a verdict the completion gate reads as a pass. A shell script is now executable surface: with no runner it ends `no-behavioral-coverage` (exit 2), and `--runner '<harness>::<empty-regex>'` covers it. `.tmpl` stays doc. Standing: gate — `behavioral-gate.test.sh` 3d (3 cases; the 2 exit-2 cases fail on 0.65.0).
- **A negative control classifies a red on output of any size.** `negative-control.sh` matched each signature through `printf | grep -q` under pipefail; past 64 KiB of output an early match was SIGPIPE (exit 141), read as no match, so a build error followed by a long log fell to `unknown`, which counts as a discriminating red. The matches read a here-string now. Standing: gate — `negative-control.test.sh` (3 cases, all fail on 0.65.0).
- **One reviewer dispatch credits every card it names.** `rv-observe.sh` recorded only the first `RV-CARD`, `RV-RANGE`, `RT-LENS` and `RT-CRITIC` marker of a call; it records each distinct one. Standing: gate — `rv-hooks.test.sh` 2f (2 cases, fail on 0.65.0).
- **A hand-written run record is noted, and so is a skip chained with an exemption.** `rv-consent.sh` now notes a Write, Edit or shell redirect into an `rv-seen-`, `rv-agent-`, `range-`, `rv-exempt-`, `rt-lens-`, `rt-critic-` or `bg-*.json` record and names the script or marker that writes it; it never blocks. Any `--exempt` in a call used to silence the note for the whole call, so `review-skip.sh --reason` chained with `--exempt` drew nothing. Not covered: a hand-written `nc-pass-*.json`, `gate-pass.json` or `closed-run.json`, a write by `tee`, `cp`, `mv` or an interpreter, and `--exempt` values, which are still not checked. Standing: gate — `rv-hooks.test.sh` 2g and 2h (8 cases fail on 0.65.0; 7 silent cases pass on both).

## 0.65.0 — 2026-12-02

- **A skipped negative control must be named in the closing report.** `negative-control.sh --skip "<reason>"` wrote an `nc-skip-<card>` record that candor's gate counted as a control, with no note and no report line, so a run could drop the control on every card and say nothing; the README said it could not be skipped that way. The skip now first files the reduction `coverage-nc-<card>` in the `reductions/` beside its record dir, which candor's gate already makes the report name (`nc-<card>`); if that write fails it halts (exit 5) and writes no `nc-skip`. An empty reason is a usage error (exit 3). `rv-consent.sh` notes the skip as it does a reviewer skip: the script call, a hand-written `nc-skip-*.json` and a redirect into one, never asking. Not covered: a hand-written `nc-skip` record still counts and files no reduction; the note points it at the script. Standing: gate with candor installed — `negative-control.test.sh` (4 new cases), `rv-hooks.test.sh` (7) and `scripts/smoke/completion-gate-hook-tests.sh` (3); all 7 plugin cases that assert the new behaviour fail on 0.64.0.

## 0.64.0 — 2026-12-02

- **The spawn cap and the reduction consent note instead of asking.** `spawn-cap.sh` now shows the dispatch count at 20 and each doubling as a note to you and the model outside a run too, as it already did inside one. `rv-consent.sh` notes a reviewer skip or a declared reduction on every run, as it already did on hands-off and overseer runs, and the record is written. Neither call loses work, and the asks idled unattended runs (an ask is a deny under `-p`). The completion gate still refuses a stop whose report does not name each reduction. Standing: gate — `spawn-cap.test.sh` (26) and `rv-hooks.test.sh` assert a note and no decision.

## 0.63.4 — 2026-11-23

- **`behavioral-gate.sh` no longer names a Unity Editor.** A Unity C# change with no runner still ends `no-behavioral-coverage`, without the extra line pointing at the project's pinned Editor. Standing: gate — `behavioral-gate.test.sh` case 3d removed with the line.

## 0.63.3 — 2026-11-23

- **A milestone with an asset or MCP card runs serially.** `plan-overlap.sh --index` prints `serial — card <id> is tagged asset` (or names `mcp__…`): track workers hold no MCP tools, and the serial path runs such cards inline. Standing: gate where run (`plan-overlap.test.sh`, 40 cases).
- **task-executor finds a skill a dispatch or finding names.** It Reads it by path (own plugin, `claude plugin list --json`, then the cache) when nothing injected it, and with no skill named it reads any `*-best-practices` skill matching the files it touches. The halted-card debugger dispatch says diagnosis only. delegation-contracts now says a marketplace agent can self-locate a skill as a fallback; orchestrator priming stays first. Standing: recorded.

## 0.63.2 — 2026-11-21

- **`verification-panels`: votes buy less independence than N suggests.** "Refuter voting" now says blind refuters still share a model's errors. In one preprint on NLI tasks, nine judges from seven families carried about two votes' worth of information (arXiv 2605.29800). Errors correlate across providers (arXiv 2506.07962), and majority voting explains most multi-agent-debate gains (arXiv 2508.17536). Independence comes from varying the evidence each refuter gets, not from adding voters, and a panel widened past the table's N must name what the extra votes see. Standing: agent-graded.

## 0.63.1 — 2026-11-17

- **`track-ports.sh`: concurrent claims no longer share a block.** Ubuntu 26.04 ships uutils coreutils, whose `mkdir` is not atomic under a race: two concurrent calls on one path both succeeded 10 times in 400 here, so a mkdir lock let two holders in. The lock is now a file bash creates under noclobber (`set -C`, O_EXCL in the shell itself): 0 double holders in 400. A lock directory from an older copy still ages out after a minute.
- Standing: gate (`track-ports.test.sh`, eight claims at once; it failed 10 of 15 runs against the old lock).

## 0.63.0 — 2026-11-16

- **The scope-lock warning stays quiet where it was noise.** It is silent for a run registered on another branch (a detached HEAD, as in a track leaf, still checks) and for a run whose index has cards and none still open, whose scope files are leftovers until the next registration. Files under `.cc-artifacts/taskmaster/mockups/` (the preview server's pages, logs and check records) are exempt; a taskmaster spec is still checked. Bare card ids now read as cards: "NOT among the files cards 01, 02 declared", or "15 cards (01 … 15)" past four, where it used to print "the files 01, 02, … 15 declared". Why: in three real sessions it fired about 360 times, mostly for a finished run, a run on another branch or the preview server's scratch, and every warning was ignored.
- Standing: gate (`scripts/__tests__/scope-hook.test.sh`, 8 new cases; 5 of them fail on 0.62.0).

## 0.62.0 — 2026-11-16

- **Reviewers check a card's contract first.** Every per-card reviewer dispatch now carries the card's `<invariant>`, `<reuse>` and `<interface>` lines (taskmaster 0.63.0) with a fixed instruction: one `kept | broken` line per invariant, a broken invariant or a changed interface is high, and a symbol written beside a `<reuse>` symbol or repeating a helper is a `[duplication]` medium. Then the usual review. Same reviewers as before.
- **Duplication and convention mediums block the card.** A medium tagged `[duplication]` or `[convention]` goes back into the card's fix loop on the same three-cycle ceiling; other mediums and lows still go to the backlog.
- **One cross-card review per milestone.** When a milestone's suite is green, one `/code-review:review` of its range runs with the spec's invariant table and a cross-card lens (an invariant across cards, a state with no exit, a second writer, a helper duplicated between cards). Its fixes re-run their verify commands; there is no second hunting pass.
- **The run-close range review is one pass.** Its fixes are checked by a pass over the fix commits only; a new critical/high there goes to the user (was: up to two fix-and-hunt rounds). Why: one run's close review found 9, then 3, then 1, then 2 more highs, and most later ones came from earlier fix commits.
- Standing: agent-graded (skill, reference and command text); no record counts milestone reviews, and no script reads finding tags.

## 0.61.0 — 2026-11-16

- **`task-executor` checks before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer. The analyzer run is per task, in addition to the full suite at the end; three new lines in its finishing checklist.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.60.0 — 2026-11-16

- **The subagent model floors mod is gone, so the plugin ships no mod.** Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`, CLI 2.1.325) still refused to start with 0.59.0 installed: its start-up check reads each mod's source and refuses one that hooks `agent.spawn`, not only `tool.call`. Measured 2026-11-16: with every other marketplace plugin installed, Code Mode started once task-runner was disabled. Removed: `hooks/floors.ts`, `hooks/floors-core.ts`, `hooks/mods.ts`, `hooks/cc-kit.ts`, `tests/floors.test.ts`, `scripts/__tests__/floors-core.test.sh`, the `modules` entry, the `cc_spawn_floor` option and its lane row. `role-floors.md` still governs skill-mediated dispatch; a main-thread dispatch no skill mediates is no longer raised to its floor (recorded).

## 0.59.0 — 2026-11-16

- **`scripts/card-status.sh` replaces the `card_status` tool.** `--index <00-INDEX.md> --card NN --to <status> [--reason R] [--detail D] [--children "NN NN"]` writes one status cell and refuses (exit 1, nothing written) what the tool refused: an unknown status or card, a park with no reason or a forecast for one, a reason other than `split` with no detail, a split naming no child, itself or a missing row, a split parent reopened before its children are done, a detail with a `|` or a line break. Two differences: it cannot refuse a subagent caller, and a second `in_progress` card is noted on stderr and still written. `/task-runner:run` step 3 and task-execution call it. Standing: gate where run — `scripts/__tests__/card-status.test.sh`, ported from `tests/status.test.ts`.
- **The run board, its status line, the `/task-board` pane and the `card_status` tool are gone.** Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`, CLI 2.1.323+) refuses to start while an installed mod checks tool calls; `hooks/board.ts` and `hooks/status.ts` both hooked them. Removed: `board.ts`, `board-core.ts`, `board-view.tsx`, `status.ts`, `status-core.ts`, `tests/board.test.ts`, `tests/status.test.ts`, `scripts/__tests__/board-core.test.sh`, the `types/` state contract and the options `cc_task_board`, `cc_task_board_pin` and `cc_card_status`. The index is the run's one view. The module kept only the subagent model floors (`hooks/floors.ts`, `agent.spawn`), which hook no tool call.

## 0.58.0 — 2026-11-14

- **The full suite runs at each milestone close on the serial path.** An index with milestones runs milestone by milestone in index order, and the project's suite runs when a milestone's last card lands. taskmaster's cards promised this and the runner ran the suite once, at the end. `plan-overlap.sh --dir` still levels the whole card set (recorded).
- **A stale card fact loses to the code.** Where a card's `<facts>` disagree with the tree today (a moved path, a changed signature, a `<current>` quote that no longer matches), the worker follows the code and names the stale fact in its report. A disagreement that changes what the card asks for is still a halt. In task-execution and the dispatch preamble.
- Corrections with no change in behaviour: tier resolution is cited at `references/boost-execution.md`, where it lives; track-orchestration no longer says a goal index has no `Ultra:` line (taskmaster 0.61.0 writes both).

## 0.57.0 — 2026-11-14

- **Run state moves to `.cc-artifacts/task-runner/`, card indexes to `.cc-artifacts/taskmaster/tasks/`.** `active-run.json`, `closed-run.json`, `gate-pass.json`, the receipt and its logs, `scope*.json`, `rv/`, `rt/`, `bg/`, `nc/`, `walk/`, `iso/`, `ports/`, `reductions/`, sweep state and `env-notes.md` now live there, so one `.gitignore` line keeps every plugin's artifacts out of a commit and a deploy; the dir still ignores itself. Claude Code refuses a Write into `.claude/` as a sensitive path, and the run's close has the model write `gate-pass.json`. `register-run.sh` writes this session's phase sentinel to `.cc-artifacts/cc-phase/` and clears its `.claude/cc-phase/` twin. Every prose path (commands, the task-executor agent, skills, references, README, `lane.tsv`, the `types` contract) names the new one.
- **Read old, write new.** A project whose run state predates this version keeps it in `.claude/task-runner/`: the first script or hook to touch the state (`register-run`, `check-receipt`, `review-diff`, `review-skip`, `reduction-record`, `track-ports`, `sweep-residual`, `behavioral-gate`, `worker-check`, `run-cost`, and the `announce`, `scope`, `drift`, `rv-observe`, `rv-consent` and `spawn-cap` hooks) copies that dir once into the new one, mtimes kept and `iso/` (git worktrees) left out, then works on the copy; the old dir is never written, moved or deleted. A receipt copied over still reads fresh with its log under `.claude/`. An `index_path` naming `taskmaster-docs/` is read where it points; the board finds the newest index in either dir and reads a `taskmaster-docs/specs/` spec line; the announce line reads this session's legacy phase file while the new one is absent. Standing: gate; a legacy-fixture case in `announce-hook`, `scope-hook`, `rv-hooks`, `register-run`, `check-receipt`, `reduction-record`, `behavioral-gate`, `sweep-residual`, `track-ports`, `spawn-cap`, `worker-check`, `run-cost`, `drift`, `board-core`, `tests/board.test.ts`, `tests/status.test.ts` and `scripts/smoke/receipt-contract-tests.sh`.
- **What the move changes elsewhere.** The scope lock leaves `.cc-artifacts/<dir>/` plugin state and taskmaster's ledgers unchecked, as `.claude/<dir>/` was, and still checks the rest of `.cc-artifacts/taskmaster/` (specs, plans, other task dirs), as `taskmaster-docs/` was. The receipt digest and `sweep-residual.sh`'s scan leave `.cc-artifacts/` out, so card edits and sweep state do not count as changes. Shipped from shared blocks re-pasted unedited: `cc_phase_file` and `cc_phase_file_legacy` in `hooks/announce.sh`, the plugin-state fallback in `hooks/scope.sh`, and `hooks/cc-kit.ts` reading `.cc-artifacts/` first. Standing: gate.

## 0.56.0 — 2026-11-12

- **A run names the session that registered it, so a second session in the repo is no longer held by it.** `scripts/register-run.sh` writes `session_id` into `.claude/task-runner/active-run.json` from the host's `CLAUDE_CODE_SESSION_ID` (equal to the Stop payload's `session_id`), not from `--session` (a route may type it, or omit it). Candor's completion clause (with a candor that reads it) holds only that session: another session in the same repo was sent back once per HEAD by a run it never registered, told to delete the run file, and its clean stop could retire the first session's `closed-run.json`. A resume of the same index from another session (after `/clear`, or a new window) moves `session_id` to it and keeps the file's mtime, which every record count starts from; the owner's own resume still leaves the file untouched. With no `CLAUDE_CODE_SESSION_ID`, no owner is written and every session is held, as before. Pinned by six `scripts/__tests__/register-run.test.sh` cases; two are red on 0.55.0, four are neighbours. Standing: gate. **Residual, recorded:** a session that carries on the run without re-registering it is not held.

## 0.55.1 — 2026-11-12

- **A run's phase sentinel belongs to the session that registered it.** `register-run.sh` writes `build` to `.claude/cc-phase/<session>.json` through taskmaster 0.56.0's writer. Without `--session` it writes none and says so on stderr; before, it wrote a repo-wide sentinel that silenced every session's reminders. It checks for the per-session file rather than the writer's exit: a taskmaster before 0.56.0 exits 0 but writes the repo-wide file, so register-run then writes the per-session file itself (atomic, with the directory's `.gitignore`) and says so. `/task-runner:run`, `/task-runner:plan` and the task-execution skill pass `${CLAUDE_SESSION_ID}`. The run's close deletes only this session's file. Standing: gate; `scripts/__tests__/register-run.test.sh`.
- **The SessionStart line and the status line show only this session's phase.** `announce.sh` names a phase only when this session declared one (a resumed session); a new session no longer sees another session's phase as the run's. `hooks/board.ts` reads this session's sentinel through the shared kit. Standing: gate; `scripts/__tests__/announce-hook.test.sh`, `tests/board.test.ts`.

## 0.55.0 — 2026-11-11

- **A run of 8 or more cards asks once: review per card, or once for the run.** `/task-runner:run` step 1 asks before the first card. Range review means no per-card reviewer and no per-card negative control; the close runs one whole-range review, one red-team round with the test-teeth lens and the suite once. It is written as a `Verify: range` line in the index, the marker only overseer could set before. A `Goal:` run takes range without asking; a run under 8 cards, or an index that already has a `Verify:` line, gets no question. From one 19-card run where 19 of the first 28 agents were reviewers or fixers of review findings. Range finds a bug at the close, not while its card is open, and under range a reviewer skip or declared reduction is recorded without asking. Standing: agent-graded for the question; the marker is a gate with candor installed. No range run started this way has been measured.
- **`plan-overlap.sh --index <00-INDEX.md>` says which milestones can be tracks.** One line per milestone, `eligible` or `serial — <why>` (no `Files:` line, a shared file, or an overlap with a named milestone), then `after: B needs A merged first` for each dependency between milestones. `--tracks` classification reads it in place of working the file sets out by hand. A `:line` suffix, a `(…)` annotation and a leading `./` are stripped. Standing: gate where run; the harness is now 35 cases.
- **New `scripts/track-ports.sh`: a port block per track.** `claim --id <track>` prints one sentence naming a block of 10 ports from 4100 up that no other claim holds and nothing listens on; `release --id` frees it; `list` prints the claims. `--tracks` appends the sentence to the track's `env-notes.md` and releases at cleanup. Claims live in the main repository's `.claude/task-runner/ports/`. Not covered: a port hardcoded in the project, a local database, caches, a Docker daemon. Standing: gate where run for the allocation (`scripts/__tests__/track-ports.test.sh`, 21 cases); that a server binds there is recorded.
- **`track-orchestration/references/eligibility.md` is shorter.** Its normalization list and disjointness paragraph are one paragraph each, now that the script applies them. No rule changed.

## 0.54.0 — 2026-11-11

- **New `scripts/plan-overlap.sh --dir <cards dir> [--group <card,card,...>]`.** Without `--group` it prints each dependency level (`level 0: 01 02 03`), an `overlap:` line for every same-level pair of cards that write one path, and a `no-files:` line for a card that lists no `<file>` with a mode; exit 0. With `--group` it exits 1 when the named cards cannot run at once: two write one path, one depends on another, or one lists no written file. A `dir/` entry covers the files under it; `./a` is `a`. `/task-runner:plan` step 1 reads its levels and `/task-runner:run` calls `--group` before a `DELEGATE` group or `BATCH` goes out. Before this, levels and disjointness were worked out by the model from the cards on every plan. Not seen: a file a card writes but does not list, a glob, a lock or generated file a build rewrites, a legacy bold-label card's `Files` text. Standing: gate where run; `scripts/__tests__/plan-overlap.test.sh`, 20 cases. Run on three real card sets, it found one same-level pair writing the same `CHANGELOG.md`.
- **A receipt no longer reads fresh after a same-size edit made soon after it was written.** `check-receipt.sh` hashes the working tree through a copy of the git index, and the copy got a new modification time. Git trusts a file's size and time once the index is newer than the file, so `echo b > a.txt` over `a` could go unseen and `check` printed `fresh`. The copy now keeps the index's time (`cp -p`). Measured in a fresh repo on one machine: 6 of 300 runs wrongly fresh before, 0 of 300 after. Found because `board-core.test.sh` "receipt agreement, stale" failed in CI. Standing: gate.

## 0.53.0 — 2026-11-10

- **A `card_status` tool writes a card's status during a run (Claude Code ≥ 2.1.291).** A fourth feature of the hooks module, `hooks/status.ts`. While a run with a card index is registered on this branch, the model can call `mcp__task-runner__card_status` with `card`, `status` and, for a park, `reason`, `detail` and `children`; it rewrites that one status cell. It refuses a parked status with no reason or a forecast for one, a reason with no detail, a split naming a missing child or itself, a split parent reopened before its children are done, an unknown card or status, and any call from a subagent. So 0.52.0's park rule is checked when the status is written, not only by `park-check.sh` at close. The tool does not exist outside such a run, and it draws nothing. Off: `CC_CARD_STATUS=off` or the `cc_card_status` option. Editing the cell by hand still works and is not blocked. Standing: gate for the refusals (`tests/status.test.ts`, 15 cases, under `claude plugin test`); seen live once in a headless CLI session on 2.1.322; the Desktop app is not verified.

## 0.52.0 — 2026-11-10

- **A card is parked on evidence, never on an estimate.** A parked status now opens with one of five reasons: `evidence`, `misspec`, `needs-user`, `split` or `guard`, as in `parked (evidence: 3 cycles, TypeError at parse.py:41)`. "Too large" and "infeasible" are forecasts and park nothing: the card gets its smallest step and one verify run first, and a worker return that parks on a forecast is re-dispatched once. From Anthropic's 1,000-agent report on an early Claude Fable 5.2 (2026-11-09), where helpers judged 47 of 60 pieces infeasible and the team then finished most of them. Text: task-execution § Hard cards. Standing: recorded; unmeasured on a code run.
- **A card that proves too big is split, not parked or half-finished.** Discipline preamble clause 10 has the worker commit what it verified and return child tasks, each with its files, change, verify command and what the parent may assume. The orchestrator appends them as cards, marks the parent `parked (split: <numbers>)` and re-runs it against its unchanged verify command once they are done. A third level of splitting parks the subtree for the user. Standing: recorded.
- **New `scripts/park-check.sh --index`, run at close.** Prints `unclassified:` for a parked card whose status names none of the five reasons and `split-orphan:` for a split naming no child, itself, or a card with no row. Exit 0 clean, 1 findings, 3 no card table. `/task-runner:run` step 4 calls it and each unclassified card gets its first attempt before the report, which now groups parked cards by reason. An index from an earlier version that wrote `parked(reason)` prints as unclassified. Standing: gate where run; `scripts/__tests__/park-check.test.sh`, 15 cases.
- **Two lists that restated their own skill are one paragraph each.** `delegation-contracts` § Anti-patterns and `parallel-planning` § Failure modes keep every name and lose the restated explanations, as do three sentences that repeated the line before them. No rule changed. The plugin's skill text sat 15 bytes under the marketplace's per-plugin cap, so the new rules had to be paid for.
- **The run suggestion is removed.** `hooks/suggest.ts` offered `/task-runner:run <index>` in the prompt box after an index was written. On the owner's machine its counter read 3 shown, 0 accepted. The spawn floors, the status line and the `/task-board` pane are unchanged; `CC_SUGGEST` no longer does anything here.

## 0.51.0 — 2026-11-07

- **`--changed` reads a list file instead of treating it as one doc file.** `behavioral-gate.sh` expands `@<file>` (when no path named `@<file>` exists), or an untracked `.txt`/`.lst`/`.list` file whose lines are paths (at least one existing), into its lines. A tracked `.txt` stays the changed file. Before this, the list was classified as a `.txt` doc and recorded `no-executable-surface` with no test run, a record that satisfies the completion gate (seen in two sessions). A prose `.txt` still classifies as doc. Standing: gate; 4 new cases in `scripts/__tests__/behavioral-gate.test.sh`, red on 0.50.2.
- **The no-runner verdict names a Unity project's Editor version.** When `ProjectSettings/ProjectVersion.txt` exists, the gate prints `m_EditorVersion` and says to run tests through that exact install, never an unpinned `unity` on PATH, which drove another open project and wiped a save. The gate does not run Unity itself. Standing: gate for the message; 1 case.
- **New `scripts/worker-check.sh`, run after each worker.** Exits 1 on a commit to a local branch other than the run's after the run registered (track branches exempt), or on a worker diff where 20+ added code lines and 30%+ are comment-only (untracked files count only when newer than the run registration). `/task-runner:run` step 2 calls it. A migration run against a dev database leaves no diff and is not seen. Standing: gate where run; `scripts/__tests__/worker-check.test.sh`, 10 cases.
- **New `scripts/coverage-close.sh --index`, run at close.** Joins the card table's Status column with `## Coverage` and prints `missing:` (no covering card done; done, complete, completed, merged or ✅ count as done), `partial:` and `uncovered:` lines, which the final report lists under `Not delivered:`. Exit 1 on missing or partial. Before this, a run could close green with a criterion's only card parked. Standing: gate where run; `scripts/__tests__/coverage-close.test.sh`, 7 cases.
- **Close review rounds stop when they do not converge.** `/task-runner:run` step 4: two fix passes in a row that each surface a new critical/high end the loop. The open findings go to the user (hands-off: under `Skipped:`, and the run closes halted). One run in the 2026-11-05 retro took 5 rounds, 84 agents and 1,366 minutes. Standing: agent-graded.
- **`task-execution` no longer triggers on "a todo list".** That phrase registered a run and armed the close protocol for an ordinary checklist. Standing: recorded.

## 0.50.2 — 2026-11-06

- **`asset` cards route to `task-executor`.** `references/routing.md` maps the new taskmaster `asset` tag to `task-runner:task-executor` with the card's `<skill>` stamps. `reviewer-routing.md` maps it to `code-review:code-reviewer` plus the stamped skills. Dispatch step 2 now says a card calling an MCP tool runs inline whatever its tag, because workers hold no MCP tools. Standing: gate for the tag keys (`scripts/validate.sh` vocabulary sync); the inline rule is agent-graded.
- **A paid call's cost confirmation is never suppressed under Goal.** `references/boost-execution.md` and `commands/run.md` add it to the Goal never-suppress list (always asked). Standing: agent-graded.

## 0.50.1 — 2026-11-05

- **`hooks/scope.sh` no longer warns on the orchestrator's own bookkeeping.** It skips every file in the directory that holds the registered run's index (`index_path` in `active-run.json`, relative or absolute: the index, `PLAN.md`, the cards, `.lint-records/`) and every `.claude/<dir>/` plugin state directory (`.claude/code-review/`, `.claude/overseer/`, `.claude/approaches/`, `.claude/candor/`, …). It still checks `.claude/settings.json`, `.claude/settings.local.json` and `.claude/skills/`, `agents/`, `commands/`, `hooks/`, `rules/`, `output-styles/`, `worktrees/`, another task's index directory and app files. An index at the project root exempts nothing. Before this the hook fired 16 to 45 times per run on these files and caught nothing: a census relays 0 reverts in 118 warnings (`rationale/session-retro-2026-11-05.md`, issue 11). Pinned by the 31 bookkeeping cases in `scripts/__tests__/scope-hook.test.sh` § 19; the 15 must-stay-silent ones are red on 0.50.0.

## 0.50.0 — 2026-11-05

- **`Verify: range` in the index moves verification from the card to the run.** Per card the worker runs its verify through `check-receipt.sh run --name card-<id>` and the runner's re-verify is a `check` of that receipt; no negative control and no reviewer pass. At close: the range review, one code-redteam round with the teeth lens (`RT-LENS: teeth-<head12>`), the suite once by receipt, the behavioral gate. Overseer writes the marker; a plain run is unchanged. overseer's `references/range-verify.md`.
- **`hooks/rv-consent.sh` no longer asks in hands-off or overseer runs.** When the run's index carries `Goal: true` or `Verify: range`, a discretionary reduction (`review-skip.sh` / `reduction-record.sh --reason`) is announced in a `systemMessage` and recorded; the closing report must still name it (candor clause 4). An unanswered ask idled runs for 1.5 to 9.5 hours (`rationale/session-retro-2026-11-05.md`, issue 2). Pinned by three new `scripts/__tests__/rv-hooks.test.sh` cases, two red on 0.49.10.

## 0.49.10 — 2026-10-31

- **`scripts/register-run.sh` runs the taskmaster phase writer Claude Code loaded, not whichever sorts last.** An installed plugin sits at `<marketplace>/<plugin>/<version>/`, so the dev-tree sibling never existed there and `find ~/.claude/plugins/cache … | sort -V | tail -1` always ran; over full paths that orders by marketplace name first, so another marketplace's taskmaster could write the phase file. The order is now: the dev-tree sibling; the `installPath` of the enabled `taskmaster@…` row in `claude plugin list --json` for this project, else user scope; the newest version in the script's own marketplace (`sort -V` on the version name alone); then the old cache-wide search, which now says on stderr that it may not be the loaded copy. Nothing found still writes the phase file by hand. Pinned by three new `scripts/__tests__/register-run.test.sh` cases, red on 0.49.9. Residual: the CLI case runs against a stub; the filter itself was checked once against the real `claude plugin list --json`.
- **The `task-execution` skill no longer says drift-review runs at run close.** `/task-runner:run` never invoked it. The completion protocol now says `/git-workflow:finish` runs `code-architecture:drift-review` among its review passes (reached from the run's handoff unless the user picks "Stop here"), or run it by hand over `<start_sha>..HEAD`. Standing: recorded.

## 0.49.9 — 2026-10-29

- **A run's report says what the run itself cost.** New `scripts/run-cost.sh` prints one line, `Process cost since 14:02: 6 agents · 1.84M tokens (main 0.41M, subagents 1.43M; 87% cache reads) · 38 min`, read from this session's transcript and its agent transcripts (`subagents/agent-*.jsonl`, `subagents/workflows/*/agent-*.jsonl`) since the run registered (the modification time of `.claude/task-runner/active-run.json`, else `closed-run.json`) or since `--since <epoch seconds | ISO-8601 with a zone>`. `/task-runner:run` step 4 prints it beside the result. Every record counts by its own timestamp, so a resumed agent's later work counts; tokens are input, output, cache writes and cache reads, once per message id across all files; agents are the agent transcripts holding a counted record; minutes are wall time. No prices. No jq, no session id, no transcript, no run record or a bad `--since` prints `Process cost: unknown — <reason>`, exit 0. Pinned by `scripts/__tests__/run-cost.test.sh` (29 cases, each rule with a control; 18 mutations of the script each turned it red). Residuals: compaction writes no usage record; another session's tokens are not read, so an index run resumed in a new session shows minutes since the first registration and this session's tokens, and `--fresh` or a second `--slug` registration restarts the count; the Workflow layout was read on a CLI 2.1.295 session only. Standing: recorded — nothing reads the line back.

## 0.49.8 — 2026-10-29

- **`delegation-contracts` lists the code-reviewer's return as five fields.** Since code-review 0.34.4 a finding ends with ``quote: `…` ``, copied from the cited file, which `/code-review:review` checks against that file; the exemplar still showed four, so a dispatcher copying it asked for findings without the quote. Standing: recorded.

## 0.49.7 — 2026-10-28

- **The `code-redteam` skill's description now reads in short, plain sentences.** Same trigger, panel and hand-off to `/code-review:review`; it keeps the words the model matches it on.

## 0.49.6 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/behavioral-gate.sh`, `scripts/check-receipt.sh`, `scripts/code-redteam-diff.sh`, `scripts/dispatch-lint.sh`, `scripts/negative-control.sh`, `scripts/reduction-record.sh`, `scripts/register-run.sh`, `scripts/review-diff.sh`, `scripts/review-skip.sh`, `scripts/sweep-residual.sh`; `hooks/announce.sh`, `hooks/drift.sh`, `hooks/scope.sh`, `hooks/spawn-cap.sh` (shared-block comments); `hooks/ultra-assess.sh` (generated hook): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain. `--help` of `scripts/negative-control.sh`, `scripts/reduction-record.sh`, `scripts/register-run.sh`, `scripts/review-diff.sh`, `scripts/review-skip.sh`, `scripts/sweep-residual.sh` no longer prints the history prose; usage, flags and exit codes are unchanged.

## 0.49.5 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/announce.sh`, `hooks/drift.sh`, `hooks/rv-consent.sh`, `hooks/rv-observe.sh`, `hooks/scope.sh`, `hooks/spawn-cap.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-task-runner.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.49.4 — 2026-10-27

- **One question at the end of a green run.** `/task-runner:run` step 5 no longer asks "Finish the branch now?" and leaves `/git-workflow:finish` to ask the destination again: it asks once, offering "Open a PR (Recommended)", "Merge locally" (only when the base is not the default branch), "Keep the branch" and "Stop here", then invokes `/git-workflow:finish --to <pr|merge|keep>` (git-workflow 0.13.3), which skips only its destination question. Every finish check still runs, a red suite, a critical finding or a confirmed secret still stops it, a pick finish does not allow there makes it ask again, and discard is never offered from the run. With a git-workflow older than 0.13.3 the run invokes finish without `--to`. The parked-tasks offer, the Goal exemption and the headless path are unchanged. Standing: agent-graded — no script reads the ask or the flag.

## 0.49.3 — 2026-10-26

- **A suite that passed at this commit leaves a receipt other plugins can reuse.** New `scripts/check-receipt.sh run --name <name> [--timeout <s>] -- <command>` runs the command from the repo root, exits with its status, and records `{cmd, exit, log, at}` under `checks.<name>` in `.claude/task-runner/receipt.json` for HEAD and a digest of the working tree; `cmd` keeps each argument's quoting, so it reruns as it ran. A receipt for another HEAD or tree is replaced; at the same HEAD and tree a failed check is replaced only by the same command run again, so `false` then `true` still reads stale. The digest covers staged and unstaged changes (submodule content included), untracked files by content and executable bit outside `.claude/` state and `taskmaster-docs/` (`.claude/skills`, `agents`, `commands`, `hooks` and `settings.json` count), and gitignored root `.env*` files; it is computed on a copy of the git index, so it never rewrites `.git/index`, and hashes untracked files in one `git hash-object --stdin-paths` call (1,500 untracked files: `check` 1.17 s before, 51 ms after). The log, `receipts/<name>-<HEAD12>.txt`, holds the command line, the last 60 output lines and the exit status. `check --name <name> [--cmd '<command>']` prints `fresh: <name> passed at <head7> (<cmd>)` (exit 0) or `stale: <reason>` (exit 1), and nothing else; it also reads stale when the log is not at that path or does not end `exit 0`, or when `--cmd` names another command. `/task-runner:run` step 4 runs the full suite through it after the run's last commit, the whole suite as one `bash -c '…'` argument, so `/git-workflow:finish` can skip a suite that already passed. Pinned by `scripts/__tests__/check-receipt.test.sh` (46 cases; each rule was broken in turn and the harness went red). Residuals: other gitignored files, skip-worktree and assume-unchanged files, untracked files inside submodules and nested non-submodule repos are not in the digest; a suite that writes untracked files reads stale at once; two `run` calls at once can lose one record.
- **The task board shows the receipt.** While `receipt.json` exists the pane adds `checks passed at <head7>: suite (<cmd>)`, the command cut to 40 cells, or `checks stale: <reason>` under its summary, and the status line ends with `suite ✓ <head7>` while it reads fresh during a run. The board runs `check-receipt.sh check --name suite` from the state root (2 s cap) at each turn end and when the receipt file, HEAD or the git index changed since it last asked, not on every tool call. The board state gains `receipt` in `types/index.d.ts`. Pinned by `tests/board.test.ts` (six new cases) and `scripts/__tests__/board-core.test.sh` (the parser, the status line, and the parser against the script's real output). Residuals: the pane and line were not drawn in a live session; a file edit that moves none of the three shows at the next turn end.

## 0.49.2 — 2026-10-26

- **The status line places the phase in the arc and shows a running background check.** During a run it reads `task-runner  build 5/8  card 3/7`, the phase's place in understand, shape, decide, plan, build, verify, review, ship (a phase outside the arc shows bare), and ends with `check running 12m` while the behavioral gate runs in the background: `bg/running.pid` read by candor's rule — the deadline on line 3 ahead (else the file under 240 minutes old), its sha the start of HEAD, and the PID the gate, or with `/proc` and a PID namespace any gate running from under the root (found with one `pgrep`, where candor greps `/proc`), or without `/proc` a live PID. The minutes count from the file's modification time. With no run, a live `cc-phase.json` naming understand, shape, decide or plan shows `taskmaster  shape 2/8`; any other phase clears the line as before. `CC_TASK_BOARD=off` clears both.
- **The task board shows each card's records.** During a run every row gains `review` (its review record: `rv-seen-`, `rv-skip-`, `rv-exempt-<id>.json` under `rv/`) and `check` (the record that its test fails without the change: `nc-pass-`, `nc-skip-<id>.json` under `nc/`), under a one-line legend, counted as candor's gate counts them: only files newer than `active-run.json`, and no `range-` review ids. A real record reads `yes`, a skip `skip`, an exempt `exempt`, none `no`. Under the summary, `waiting on: background check running 12m` appears only while that check runs. The board state gains `records` and `checkMinutes` in `types/index.d.ts`, whose card status now lists `unrecognised` as the parser already wrote it; it is still written only when it changed, so a running check writes it at most once a minute.
- Pinned by `tests/board.test.ts` (thirteen new cases; each was red with its rule reverted) and `scripts/__tests__/board-core.test.sh` (phase places, the taskmaster line, record names, ranks and the registration cut, the `running.pid` rule). While the check runs, the line refreshes itself at each new minute through the engine clock, so a session waiting on it with no tool call still counts up; the timer stops when the check or the run ends. A record for `--card 1` marks the index's card `01`: numeric ids match without leading zeros, as candor counts any id. A board saved by 0.49.1, which has no `records` or `checkMinutes`, draws without the columns or a waiting line instead of `running undefinedm`. Residuals: without `pgrep` a gate under a PID namespace is not seen, so the line omits it while candor still counts it; reading `/proc/<pid>/cmdline` through the module's file system and `kill -0` were exercised against the test kit's doubles, not a live host.

## 0.49.1 — 2026-10-26

- **Plain run-status messages.** The SessionStart line names the run, its branch, open cards and phase, says to continue with `/task-runner:run`, and not to delete `active-run.json` until the run is finished; it no longer says "sentinel" or explains candor's Stop check. The spawn-cap prompt and in-run notice drop the incident story and the list of causes; the prompt (outside a run, where the hook asks) names one switch, `CC_SPAWN_CAP`, and the notice (inside a run, where it only informs) names none and asks no one to approve. Thresholds and verdicts are unchanged. Pinned by `announce-hook.test.sh` case 6 and, word for word, by `spawn-cap.test.sh` "the ask reason is the plain prompt, word for word" and "the notice is the plain sentence, word for word, …".

## 0.49.0 — 2026-10-25

- **An idle board rests.** With no run registered and no pane open, a subagent's tool call no longer refreshes the board, and a main-loop call refreshes it at most once every 2 s; every main-loop turn end refreshes it, so a run that registers inside the gap shows at the next call after it or at the turn end. During a run every call still refreshes, subagents' included. Gate: `tests/board.test.ts`, "an idle board looks again at most every 2 s, never on a subagent call" and "a run started within the idle gap shows at the turn end".
- **Spawn-floor raises are counted** in `floors.raised.<agent>`, and the run suggestion in `suggest.run.shown` / `.accepted` / `.passed`, in this plugin's own `$.store` key `outcomes`; counts only. `scripts/mod-outcomes.sh` in the marketplace repository prints them. Gate: `tests/floors.test.ts`, "counts each raise by agent, and nothing for a spawn left as given".
- **taskmaster's red-team suggestion is gone** (taskmaster 0.50.0), so the run suggestion shares the prompt slot with four others, not five.
- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally.

## 0.48.0 — 2026-10-15

- **The behavioral gate ends itself inside the host's 2 h background limit: `BEHAVIORAL_GATE_TOTAL`.** From CLI 2.1.285 the host stops a background Bash call at its `timeout`, 30 minutes unless the call sets more and 2 h at most; from 2.1.288 only in `-p`, Agent SDK, CI and cloud sessions, which is where a hands-off run lives. The gate's suite cap is 1800 s, so a default-timeout call was stopped at the moment a hung suite would have read TIMED OUT, and seven suites at the cap ran 210 minutes, past any timeout. A stopped gate writes no verdict: measured on 2.1.300 through TaskStop, the host sends TERM, then KILL about 1.4 s later, to the call's whole process tree; the gate's trap removed `running.pid` and its worktree, and `bg/` held no record. Now `BEHAVIORAL_GATE_TOTAL` (default 6600 s, isolate build included) bounds the whole gate: each suite and probe starts with what is left, a run it cuts or never starts reads `unverifiable-suite` (an entrypoint probe too, not `entrypoint-error`), and the record is written. `timeout` gets `-k 10` where it supports it: a suite that ignores TERM held a 1 s cap for 6 s, so no total held; the KILL's 137 at the cap still reads as a timeout. `run.md`, the behavioral-gate and task-execution skills, the tracks final gate and `--help` now say to start it in background Bash with `timeout: 7200000` (agent-graded: no script reads the call). Pinned by `behavioral-gate.test.sh` "--help documents BEHAVIORAL_GATE_TOTAL", "BEHAVIORAL_GATE_TOTAL=2: a 4 s suite is cut …", "… the gate ends at its total …", "… a --help probe it cuts short is unverifiable(2) …" and "a suite ignoring TERM is killed 10 s after its cap …", all red against 0.47.0. Residuals: the time-limit stop itself was not run (it needs an unattended session, and so a model call); in this interactive 2.1.300 session a 15 s and a 60 s `timeout` were not applied, as 2.1.288 says. A `git worktree add` that hangs is not capped, only counted; a suite's grandchild that ignores TERM keeps running when the process `timeout` started exits on it (the gate moves on, the process leaks). The skills prose ends 64 bytes below where it started.
- **The spawn-floor mod leaves a resumed agent, and a workflow agent below CLI 2.1.300, as given.** From 2.1.299 a resumed subagent reaches `agent.spawn`, and the host ignores a model rewrite on it, so the mod toasted "raised to" for a run that kept the model it started on. From 2.1.292 a `Workflow` script's `agent()` reaches the hook too, but the host applies a hook's model for it only from 2.1.300, so on 2.1.292 to 2.1.299 the toast named a model the agent never ran on. Both now pass through untouched, and a workflow agent is floored from 2.1.300, read from `$.session.version()`. The README and `role-floors.md` no longer say every spawn is floored. Pinned by `tests/floors.test.ts` "leaves a workflow agent untouched below CLI 2.1.300 …" and "leaves a resumed agent on the model it started on", red against 0.47.0; "raises a workflow agent from CLI 2.1.300 …" passes on both. Standing: gate (`scripts/mod-tests.sh`). Residual: for a workflow agent, a model the session forces on every subagent outranks the raise (per the host's 2.1.300 types, not measured).
- **`running.pid` carries the gate's deadline, and the gate's time variables read as written.** Line 3 of `bg/running.pid` is now the epoch second the gate's own total ends it by: its start, plus `BEHAVIORAL_GATE_TOTAL`, plus 60 s for the 10 s KILL grace and the steps no cap covers. candor 0.9.0 holds a stop until then, so a raised total stays covered; this version's first cut paired with a fixed 120-minute hold in candor, which a raised total, or 0.47.0's 210 minutes, outlived. `--help` and the behavioral-gate skill say how to raise the total where the host sets no limit (CLI 2.1.288+ outside `-p`, SDK, CI and cloud), and that `0` cuts every run rather than lifting the total. `BEHAVIORAL_GATE_TOTAL=08` was read as octal and ended the gate with exit 1, outside its 0/2/3 contract; a `SECONDS` inherited from the environment started the clock there, so `SECONDS=100000` spent the total before anything ran; a suffixed `BEHAVIORAL_GATE_TIMEOUT` (`30m`, which GNU `timeout` reads) made the cap tests error, so the total never cut a suite and a KILL at the cap stayed 137. An `s`, `m`, `h` or `d` suffix is now read in seconds, and any other non-integer is a usage error (exit 3). Pinned by `behavioral-gate.test.sh` "running.pid line 3: the deadline …", "BEHAVIORAL_GATE_TOTAL=86400 moves the deadline …", "--help says how to lift the total …", "BEHAVIORAL_GATE_TOTAL=08 is 8 s …", "SECONDS=100000 inherited …", "BEHAVIORAL_GATE_TIMEOUT=30m: the total still cuts …", "…=1m caps a suite at 60 s" and "…=1.5m is refused …", all red against this version's first cut. Residuals: a fractional timeout GNU `timeout` accepted (`1.5m`) is now refused; with no `timeout`, `gtimeout` or `perl` nothing is capped, so the gate can outlive its deadline and draw one candor block at its HEAD.
- **One spawn-floor toast per workflow run.** From CLI 2.1.300 every agent of a `Workflow` fan-out is raised through its own `agent.spawn`, so a fan-out of 20 showed 20 toasts. The mod now toasts the first raise of each `runId` and raises the rest without one; an Agent-tool spawn still toasts every time. Pinned by `tests/floors.test.ts` "toasts once per workflow run …", red against this version's first cut. Standing: gate (`scripts/mod-tests.sh`). Residual: a run that raises two roles names only the first. `floors-core.ts` keeps its own `atLeast`: `cc-kit.ts` exports only `isSupported`, which compares against `MODS_FLOOR` and nothing else.
- **The boost tier knows the Agent tool's `effort` parameter (CLI 2.1.292).** `dispatch-tier.md`, `ultra-assess.md`, code-redteam, `role-floors.md`, `crew.md`, `boost-execution.md`, track-orchestration and the `ultra-assess` hook said the Agent tool has no effort knob, so inline `effort=xhigh` was unreachable. `effort` now binds per dispatch on the `Workflow` `agent()` path and on the Agent tool from 2.1.292; below 2.1.292 the agent's frontmatter `effort:` is the only lever. The Agent tool sets `effort` only on an explicit ask, and `dispatch-tier.md` says the tier string is that ask. It also names the Ultracode toggle in `/effort` as a `Workflow` opt-in: since 2.1.284 it is a switch of its own and no longer an effort level. Agent-graded: no script reads a dispatch. These edits leave the skills prose 224 bytes below where they found it. The rule passes `effort` only when the Agent tool lists that parameter: the model cannot read its CLI version, and an older tool may refuse the key (unmeasured).
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/task-runner:plan`, `/task-runner:run` and the task-execution skill's `register-run.sh`, `sweep-residual.sh`, `reduction-record.sh` and `review-diff.sh` lines passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Scripts run by path, with no interpreter in front, split the same way (the behavioral-gate line exits 127 under `CLAUDE_PLUGIN_ROOT="/tmp/rb probe"`) and are quoted too: the behavioral gate in `/task-runner:run`, the behavioral-gate skill and track-orchestration, `reduction-record.sh`, `code-redteam-diff.sh` and `negative-control.sh`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill, by path or through an interpreter.

## 0.47.0 — 2026-10-14

- **Every route that starts a run registers it, through one script.** Registration (`active-run.json`, the record dirs, the `build` phase sentinel) was prose in `/task-runner:run` step 1 only. A handoff that invoked the task-execution skill directly ran unregistered: the review observer recorded none of 22 reviews, candor's completion clause never armed, and the run closed over a red behavioral-gate verdict. `scripts/register-run.sh` now does it, and `/task-runner:run` (step 1, and on the `--tracks` path once the run branch exists), the task-execution skill's new step 1 and `/task-runner:plan`'s "Run now" call it. On the `--tracks` path this version's earlier cut registered before the run branch existed, so the sentinel named `main`, and on the run branch the spawn cap asked at #20 and candor's clause 4 stood down; `run.md` now has the branch established first, and registered again if a route registered earlier. Pinned by `register-run.test.sh` "run.md --tracks establishes the run branch before registering" (red against that cut); keeping the order is agent-graded. It also records `start_sha`, HEAD at registration, beside the merge-base `base`. A second call for the same index on the same branch resumes the run instead of discarding its done cards' records; `--fresh` starts over. An inline run (no `--index`) always registers anew: its slug is only a name, `run` when none is given, so a new inline run on the branch resumed an abandoned one and counted that run's card records. Residual: an inline run registered twice loses its done cards' records, and the closing gate asks for them again. Pinned by `register-run.test.sh` "a second inline call …", red against this version's first cut. Standing: the three call sites are a gate (`register-run.test.sh` pins them, red against 0.46.3); whether the model runs the line it reads is agent-graded. Residual: a sentinel written by hand carries no `start_sha`, so no range review is owed.
- **Reviewers get a diff file.** The reviewer agents hold Read, Grep and Glob. Dispatches said "review the diff" and delivered none, so reviewers re-read whole files, judged against memory and skipped the history pass. `scripts/review-diff.sh --card <id> --base <ref> <files>` writes `.claude/task-runner/rv/diff-<id>.patch`: the working tree against the card's base, its untracked files, and the blame and commit subjects of the lines each hunk changes. Paths are root-relative, as a card lists them, from any directory, and paths with no diff against the base exit 4 with nothing written: the first cut read them from the shell's directory, so from a subdirectory it wrote an empty patch and exited 0. Pinned by `review-diff.test.sh` "from a subdirectory, root-relative paths …" and "paths with no diff …", red against that cut. reviewer-routing's new § Diff delivery has every `RV-CARD` dispatch name it with "cite line numbers from the working file", and never tells a reviewer to run git. Standing: the script is gated by `review-diff.test.sh`; naming the path in a dispatch is agent-graded.
- **One whole-range review at run close, required.** Per-card reviews cannot see what changed across cards, and in two reviewed sessions the whole-branch pass found defects they had missed. `run.md` step 4 and the skill's completion protocol run `/code-review:review <start_sha>..HEAD` with `RV-RANGE: <HEAD12>` before the gates; per-card passes never substitute, and a skip is a `review-skip.sh --card range-<HEAD12>` record named under `Skipped:`. `rv-observe.sh` now also watches Skill calls and records the marker as `rv/range-<sha>.json`, which candor 0.8.0's clause 4 requires at the closing HEAD.
- **A run closes by renaming its sentinel to `closed-run.json`.** Step 4 deleted `active-run.json` before the closing report, so the stop after it found no run, and clause 4's reviewer, control and disclosure checks never read a compliant close. The rename keeps the file for that stop, and candor retires it when the records hold. `rv-observe.sh` and `rv-consent.sh` treat `closed-run.json` as the run, so a review the closing block asks for is still recorded and a skip still asks; every other hook reads only `active-run.json`, and the next registration deletes a leftover. Pinned by `rv-hooks.test.sh` "… inside a closing run" (red against 0.46.3) and candor's "closed run: …" cases.
- **The reviewer type per card is recorded.** `rv-observe.sh` writes `rv-agent-<card>@<type>.json` beside the count, so candor can require `ui-ux-reviewer` on a UI card: in one run 8 of 10 UI cards were reviewed without it. Pinned by `rv-hooks.test.sh` (the type, RV-RANGE and matcher cases are red against 0.46.3).
- **reviewer-routing and task-execution, prose (agent-graded).** The security gate dispatches `security:security-engineer` under a review-only contract (probes under `$TMPDIR`, no repo writes, findings in the reviewer format) instead of priming code-reviewer to "also do security": a read-only reviewer could not have run the probes that found an SSRF and an XSS bypass. A markdown-only or test-only card diff gets one `code-reviewer` at `effort: high`. A fix-round finding that names a mechanism greps the run's diff for siblings. Inline execution Reads every `<skill>` SKILL.md the card names before its first edit.
- **`behavioral-gate.sh --runner-for <lang> '<cmd>::<regex>'` replaces that language's built-in runner.** `--runner` only adds one, so a PHP suite reachable only through `docker exec` passed 119/119 as a `--runner` while the host phpunit beside it timed out, and the gate read `unverifiable-suite` on a green suite. The replacement runs exactly where the built-in would have (a language nothing touched runs neither). The caller's empty regex is checked first and the gate owns not-started and timeout, as for `--runner`; then that language's own parse decides, so the replacement must show the evidence the built-in would have: in this version's first cut a `docker exec` into a stopped container exited 1 with no count and read covered. Through a wrapper the exit code may be the wrapper's, so a pytest replacement must also print its `N passed`/`N failed` summary; a js replacement is parsed as a `package.json` test script. Each parse also takes the count line of the language's sibling runners, which a replacement is often for: unittest's and bun's `Ran N tests`, minitest's `N runs,`, nextest's `N tests run:`, gotestsum's `DONE N tests`, and a line that opens with `N passed`/`N pass` (Playwright, bun); in an earlier cut each of those green suites read `unverifiable-suite`. A go result line is now `ok <pkg>`, `FAIL <pkg>`, `--- PASS|FAIL|SKIP:` or a bare `PASS`/`FAIL`: any line opening `---` or `ok` counted, so a wrapper's `--- :go:` banner above a docker error read covered. An inherited `RF_custom<N>` no longer reaches a `--runner` entry; it was called as `parse_custom<N>` and the gate died with exit 127 and no verdict. `RF_<lang>` from the environment is ignored: an inherited one replaced a runner unasked. `run.md`'s container example gives the suite its own `timeout 1700`, because the gate's cap kills the `docker exec` client and the suite kept running in the container (measured), and says `/app` must mount the repo root. Pinned by `behavioral-gate.test.sh` "--runner-for php replaces the failing host runner" and three usage/scope cases, red against 0.46.3; "--runner on the same fixture only adds one" pins the difference; "--runner-for php exiting 1 with no test count", "--runner-for py exiting 1 with no pytest summary" and "RF_php inherited from the environment is ignored" are red against the first cut; the six "--runner-for <lang> printing <runner>'s …" cases, "--runner-for go, a '--- :go:' banner over a docker error" and "RF_custom1 from the environment leaves --runner alone" are red against the cut the 2026-10-15 range review read.
- **Every runner's output is read without terminal codes, and jest's count after a prefix.** 0.46.3 stripped colour from PHP output only. Jest under `FORCE_COLOR` or `docker exec -t`, and vitest with `CI` set, colour output written to a file, so a code sat between `Tests` and the count; and jest's count had to open the line, so a workspace prefix (`web:test: Tests: 5 passed, 5 total`) missed it. Either way the empty check's bare `0 total` then matched the `Snapshots:   0 total` jest prints on every run: a green jest suite read `empty-suite`, a green vitest one `unverifiable-suite`. Every suite's output, the caller's empty regex included, now has CSI escape codes removed first; entrypoint probes still compare raw output. Jest's count follows a `Tests:` label anywhere on the line with only counts between, so `Test Suites: 1 passed` still never counts, and its empty signal is `Tests: 0 total`. Pinned by `behavioral-gate.test.sh` "jest under FORCE_COLOR …", "jest behind a workspace prefix …" and "vitest with CI set …", red against the cut the range review read.
- **The suite timeout is 1800 s and `--help` documents it.** At 60 s a large green Pest suite and a container suite both read TIMED OUT, so the closing gate could not be earned. The cap exists to turn a hang into a verdict; too high costs only the wait on a real hang. `BEHAVIORAL_GATE_TIMEOUT` still moves it; entrypoint `--help` and differential probes keep 60 s. `run.md`, the task-execution and behavioral-gate skills and the tracks final gate run it in the background, because the Bash tool ends a foreground call by 10 minutes, with no verdict; a longer Bash timeout cannot reach 1800 s (agent-graded). Pinned by "--help documents BEHAVIORAL_GATE_TIMEOUT" and "a suite runs under the 1800 s default cap" (red against 0.46.3) and "BEHAVIORAL_GATE_TIMEOUT=1 over a 5 s suite".
- **A running gate says so: `.claude/task-runner/bg/running.pid`.** `run.md` now runs the gate in the background, and candor's clause 4 blocked a stop while it was still running because no verdict existed yet. While it runs, the gate writes its PID and the HEAD it judges into the bg dir its record goes to, and its exit trap removes the file only while the file still names it, so a second gate's file survives the first one's exit. It writes only where that bg dir already exists (run registration creates it); creating it would arm the verdict record outside a run. Residual: a SIGKILL leaves the file naming a dead PID, or a reused one beside the right HEAD. candor reads the file. Pinned by `behavioral-gate.test.sh` "a running gate holds bg/running.pid …" (red against 0.46.3) and "a running.pid another gate rewrote is not removed …" (red against a cleanup that does not check the PID).
- **`--isolate` builds its worktree inside the repo, under the gitignored `.claude/task-runner/iso/`, not `$TMPDIR`.** A suite that only runs in a container sees the repo's bind mount and nothing in `/tmp`. `BG_TREE_REL` (exported) names the tree from the repo root for `docker exec -w`; `vendor`/`node_modules` are linked relatively, since an absolute host path dangles inside the container; a tree older than a day, left by a gate killed before its trap ran, is swept by the next run. The tree's `.env` is a copy of the first committed `.env.example`, `.env.dist` or `.env.sample`: Symfony's Dotenv reads `.env.dist` only while `.env` is absent, and an earlier cut hid it behind the empty `.env` below. With none of them, the tree root gets an empty `.env` when the live repo has one: the tree sits inside the live repo, so a loader that walks up parent directories (python-dotenv's `find_dotenv`) read the live credentials in this version's first cut. The live `.env` is still never read. Composer's autoloader resolves its paths through the `vendor` link, so the app's PHP classes load from the live tree, uncommitted edits included; the uncommitted-changes WARN now says so instead of calling those changes untested. Residual: while the tree exists, a scanner run in the live tree (a watch-mode test runner, an IDE indexer, a test run whose discovery enters dot-directories) can see it; a crash leftover waits a day, and a non-empty directory a container created in the tree as root defeats the cleanup and the sweep, silently; a container that mounts only a subdirectory of the repo cannot reach the tree; other config found by walking up parent directories still resolves to the live repo. Pinned by "--isolate tree lives under .claude/task-runner/iso/…" and "--isolate sweeps a day-old leftover worktree" (red against 0.46.3) and "--isolate with no .env.example: a parent-directory .env lookup stops in the tree…" (red against the first cut) and "--isolate with a committed .env.dist …" (red against the cut the range review read).
- **`spawn-cap.sh` notifies instead of asking inside a registered run, from the run's plan.** The ask at dispatch #20 left an authorized run idle for 67 minutes, then 25 at #40, while its other agents finished; neither approval changed the plan. With `active-run.json` at the state root, naming the checked-out branch or none, as candor's clause 4 reads it, the first threshold is max(cap, 3 per card in `index_path`), doubling after, and the notice goes to the user (`systemMessage`) and the model (`additionalContext`) naming the slug, card count and index. Outside a run it asks as before, and so it does beside a sentinel registered on another branch, which this version's first cut read as the run. Residual: a run that dispatches past its plan is told, not stopped. Pinned by `spawn-cap.test.sh` "a 10-card run moves the first threshold to 30…" and four more, five red against 0.46.3, "a run registered on another branch still asks at 20", red against the first cut, and "a sentinel naming no branch is the current run", red against the cut the range review read.
- **The review-skip consent ask fires on a redirect into a shell-built record name.** The redirect detector matched the name against an id class, so `> rv-skip-bg-${H:0:12}.json` was never asked about, and widening the class to `$ { } :` still missed `$(git rev-parse …)`, `"$H"` and a backtick; the name now runs to `.json` short of a pipe or command separator, and so does the path before it: a read after an earlier redirect, `2>/dev/null; ls …/rv-skip-*.json`, was asked about in an earlier cut. Pinned by `rv-hooks.test.sh` "rv-consent asks on a redirect into rv-skip-bg-${H:0:12}.json" (red against 0.46.3) and three "… a record named by:" cases (red against the class); reading a record, or copying one out with `cat … > /tmp/x`, stays silent, and so do the two "… a read after another redirect" cases, red against that cut. Residual: the ask shows such a card cut at the first character outside the display's id class (`bg-$`), or as `(unnamed)`.
- **The scope lock sees interpreter writes.** In four sessions of the 2026-10-13 retro, 40–85% of code writes went through interpreter heredocs (`python3 - <<'EOF' … open(p, 'w')`), and `scope.sh` named only what a redirect, `tee` or `sed -i` writes. It now carries the shared `bash-write-effects` block: after a command naming python, node, php, ruby, perl, deno, bun, `cp`, `mv`, `install` or `patch`, each file git reports changed or untracked since this hook's previous call in the run (at most 8) is judged against the scope as an Edit of it is, still never a block. Its warning is worded apart from an Edit's, because nothing tells who wrote such a file: it changed since the previous tool call, may not be this command's, check `git diff -- <file>`, and never revert a change you did not make (a range review found two workers in one tree where A was told to revert the file B's python wrote). A failed command fires `PostToolUseFailure`, so `scope.sh` is registered on it for Bash and answers in that event's envelope. A failed command may have stopped before its redirect, so on `PostToolUseFailure` a named target the previous call's marker post-dates is skipped, and with no marker yet it takes that wording; `npm test && echo done > other/x.js` told the agent to revert another writer's file. The marker is dated on every Edit, Write and Bash call of a registered run, so a file an Edit changed is not read again by the next Bash call; outside a run nothing is written; a marker older than `active-run.json`, or dated by another session (it holds the session's cksum), reads nothing, so a user's edit between two sessions of one run is not the next session's write; a sibling plugin's fresh marker is not one either, its dir carrying a `*` `.gitignore`, while a tracked `.claude/settings.json` or skill a command changed is read like any file. Residual: the first Bash call of a run or of a session, writers it does not name (`make`, `git apply`), gitignored outputs, `mv`/`cp -p` destinations, a submodule's files, no git, a `$HOME` root or `status.showUntrackedFiles=no` (nothing read); any other change in the window (an IDE save, a parallel worker in the same tree, an unignored cache) warns, in that wording, as the command's write, and the worker that made it then reads nothing. Latency, 20 runs on a clone of a 2,786-file repo, median (max): a non-matching call in a run 12.5 (14.1) → 13.1 (15.2) ms, 12.7 (13.1) → 16.8 (18.0) ms with `CLAUDE_PLUGIN_DATA` set; `python3 -c 'print(1)'` 12.8 (13.8) → 16.5 (17.6) ms; a python heredoc writing three files 12.4 (12.9) → 24.2 (25.2) ms; outside a run 7.5 (8.5) → 7.8 (8.3) ms. After the range review's round (session cksum, one `find` over git's list, the `.claude/` and config tests), on a synthetic repo of that size: in a run 11.6 (12.2) → 13.2 (13.9) ms, with `CLAUDE_PLUGIN_DATA` 14.7 (15.2) → 16.4 (17.5) ms, outside a run 6.9 → 6.8 ms. Pinned by `scope-hook.test.sh` case 18, five of nine red against 0.46.3; the Edit-between case also fails a hook that marks only Bash calls, and the earlier-run case one that ignores the registration's date. The round's cases — the effects wording on its three paths, two workers in one tree, another session's marker, the `PostToolUseFailure` registration and envelope, a sibling's marker under `.claude/` — are 10 assertions red against 0.47.0's first cut; the two "failed redirect …" cases are 3 assertions red against the cut the tier-2 review read.
- **Test resource limits in the worker preamble and parallel-planning (agent-graded).** One session seeded a row past a production-sized cap, a query ran away to 36 GB, and the machine crashed twice while six workers ran suites in parallel; a `memory_limit` set on the host did not apply inside the container shim. Preamble clause 5 now gives every test command a wall-clock timeout and a memory cap where the process runs, and runs full suites one at a time under `flock "$(git rev-parse --git-common-dir)/verify.lock"`, a path every worktree shares and that exists outside a run; the first cut's `.claude/task-runner/verify.lock` was per worktree, and outside a run `flock` exited 66 and the suite never ran. Without `flock` (stock macOS) the worker runs the suite unlocked and says so. parallel-planning caps the agent count at 2 when a group's cards run tests: a limit on concurrent agents, beside the one-at-a-time limit on full suites. Residual: no script reads either.
- **`api` and `backend` cards route by stack (2026-10-15).** routing.md sent every `api` card, Laravel controllers included, to `web-dev:web-developer`, and `backend`'s first-reachable list would hand a Node service to `laravel:backend-engineer` whenever the laravel plugin was installed. Both rows now name `laravel:backend-engineer` only when `composer.json` requires `laravel/framework`, else `web-dev:web-developer`. Agent-graded: no script reads the orchestrator's pick.
- **One severity scale for reviews: critical/high/medium/low.** Every reviewer agent's Output line uses code-review's scale, while the dispatch's compressed-return contract asked for blocker/major/minor, and returns mixed the two. The dispatch, reviewer-routing's severity rule, crew.md and the skill now use the reviewers' scale. Agent-graded.
- **`register-run.sh` seeds `.claude/task-runner/env-notes.md`, and the preamble has every worker read it first.** Four dispatches that lacked "never read `.env`" grepped it and the host refused, and later dispatches each re-pasted a ~1.5k-char environment block. The file starts with that rule, survives later registrations, and run.md tells the orchestrator to add environment facts there once. A track worktree gets a copy, with the state dir's `*` .gitignore, when track-orchestration's algorithm.md step 2 creates it; no worker there could read it before (agent-graded). Seeding is a gate (`register-run.test.sh` "seeds env-notes.md with the never-read-.env rule", red before); a worker reading it is agent-graded. overseer's `dispatch check` matches the preamble line by line, so a worker dispatch file written before this fails if checked again.
- **`drift.sh` does not count files created under a directory the request created.** "Build a homepage" wrote 12 new files under a new `components/welcome/` and was told 12 of 12 were unnamed. A directory is new when every file in it was created by a Write since the request (the transcript's `toolUseResult.type` "create"). Residual: a new file in a directory that already held one still counts, and so does a new directory something else also wrote into. The edited and created lists come from one jq pass over the transcript tail. Pinned by `drift.test.sh` case 9: "silent on new files under a directory the request created" fails before; "new files in a directory that already held one still count" fires on both.
- **The run's branch is read with `git symbolic-ref`.** A tag named like the branch made `rev-parse --abbrev-ref HEAD` print `heads/<branch>`: `register-run.sh` recorded that, a tag made after registration made `spawn-cap.sh` read the run as another branch's and ask at dispatch #20, and `announce.sh` told the session it was on another branch. All three strip `refs/heads/` from `symbolic-ref -q HEAD`. Its exit 1, a detached HEAD, reads `HEAD`; any other failure (exit 128: dubious ownership, a broken git environment) leaves the branch unknown, which never stands a run down, so `register-run.sh` records no branch, where it recorded `HEAD` and every reader stood the run down once git worked again. `announce.sh` now names a detached HEAD beside a run on a branch ("you are on `HEAD`"); it compared nothing there before. Pinned by one case each in `register-run.test.sh`, `spawn-cap.test.sh` and `announce-hook.test.sh`, all red before; "symbolic-ref exiting 128: the sentinel names no branch" and announce's 17b are red against the first cut, spawn-cap's "symbolic-ref exiting 128 …" pins a read that was already right. The shared mod kit's `activeRun` (`cc-kit.ts`) reads the exit code the same way, and a sentinel with no `branch` matches, as the bash readers read one, so a registered run on a branch that shares a tag's name reads as active in the board and suggest mods too; pinned by a case in the kit's `cc-kit.test.ts`, red before. In this version's first cut the kit read a detached HEAD, a git failure and a branchless sentinel each as no run; three `cc-kit.test.ts` cases are red against it.
- **`--runner-for java` needs a test count, and `pytest -qq`'s progress line is one.** A replacement printing only `BUILD SUCCESSFUL` read covered: the built-in's weak Gradle fallback stands on a test-sources check a replacement never makes, so it now needs `Tests run: N` or Gradle's `N tests completed` and the log says so. `pytest -qq` prints no summary line, so a green wrapper read `unverifiable-suite`; a pass or fail letter in its progress line (`....F  [100%]`) now counts, skips alone do not. Residual: `-qq` with capture off (`-s`) prints no progress figure and still reads unverifiable. Pinned by four cases in `behavioral-gate.test.sh`; the `-qq` and `BUILD SUCCESSFUL` cases fail before.
- **The consent ask reads a record name whose expansion holds a pipe.** `> …/rv-skip-bg-$(git rev-parse HEAD | cut -c1-12).json` read the pipe as the end of the redirect and was never asked about; a `$(…)` or backtick span now passes whole. Residual: a name held in a variable (`> "$f"`) and a nested `$(…)`. Pinned by `rv-hooks.test.sh`: two "…named by a piped expansion" cases fail before, and a read after a redirect fed by an expansion stays silent.
- **Prose (agent-graded).** behavioral-gate's SKILL.md names every `.env` source the isolated tree uses (`.env.example`, `.env.dist`, `.env.sample`, else an empty `.env` that stops a loader walking up to the live one); it named `.env.example` alone. The completion protocol runs drift-review over `<start_sha>..HEAD`: its own default, the merge-base, swept a whole stacked PR into "drift" once. runners.md's `--runner-for` row names the `-qq` line and says the weak row never applies.
- **Cut to pay for that prose, no rule removed (2026-10-15):** routing.md's "if none is reachable" sentence (the map's heading states it), "the user must see the degradation" (restates "never silently"), the framework-blind rationale (shortened), "an unbound dispatch is invisible in the diff" (the Standing note says it) and "batching changes where the code is written" (restates its item's heading); reviewer-routing's severity heading, shortened. The skills prose ends 24 bytes below where it started. The env-notes copy line in algorithm.md is paid for by that file's "the executable form of that skill's contract" and its restated absolute-path rule, 35 bytes net down.
- **Cut to pay for that prose, no rule removed:** behavioral-gate's Safety section (its timeout, live-tree and probe lines restate "Where it runs" and steps 2 and 4, and its "skipped-with-reason" contradicted the script's fail-closed `unverifiable-suite`), two Anti-patterns bullets restating the script-is-authoritative line and "Where it runs", and the three-gate backstop sentence restating item 3.
- **Cut to stay under the skills-prose cap, no rule removed:** routing.md's pointer to a "§ markers" section that does not exist, its restated first-reachable sentence, the cost-lever design note in the cheap-tier aside, and the verify-side note; reviewer-routing's item 8 (a pointer to the section below it) and the tracks MVP aside; task-execution's restatements of the role-tier floor and of routing.md steps 1-6, and the Ralph and live-view rationale; crew.md's restated dispatch rule, which was also stale on security; algorithm.md's red-final-gate restatement of the track-orchestration skill's reason that a clean merge can still break.

## 0.46.3 — 2026-10-14

- **`behavioral-gate.sh` finds the tests of a large repo.** Each "is there an own-test" probe piped `find … -print` into `grep -q .`; grep quits on the first line, and once the path list outgrew the 64 KB pipe buffer find died of SIGPIPE (exit 141), which `pipefail` made the probe's answer. Every repo large enough to matter read `no-behavioral-coverage`, so the closing gate could not be earned there. The find probes now stop at the first match (`-print -quit`) and the Rust content probe is `grep -rqm1`. Residual: an unreadable directory find reaches before the first match still reads as no tests. Pinned by `behavioral-gate.test.sh` "php repo whose test-path list passes 64 KB", red against 0.46.2.
- **A coloured Pest summary is counted.** With `colors="true"` in `phpunit.xml`, Pest colours output written to a file too (measured, Pest 5.3.2), so `Tests:` was followed by an escape code, not the count, and a green suite read `unverifiable-suite`. The PHP runner's output now has its SGR colour codes stripped before the count is read; other runners' output is matched as it comes. Pinned by "pest coloured 'Tests: 1 passed'" (red against 0.46.2); "pest coloured 'No tests found.'" keeps the empty verdict.
- **The review-skip consent ask shows the reason and the card as written.** A `--reason` over 200 characters read "no reason given in the command", because the pattern wanted its closing quote inside the 200-character interval; it now shows the first 200 characters and `…`. A card id built in the shell, `bg-${H:0:12}`, was shown as `bg-`; the id class now takes `$`, `{`, `}` and `:`. Residual: an unterminated quote shows the rest of the command as the reason. Pinned by `rv-hooks.test.sh` (the 250-character and shell-built-id cases are red against 0.46.2).
- **The scope lock no longer warns on every edit of a run whose scope file has the wrong shape.** Orchestrators wrote `{card, allowed}`; `scope.sh` checked only that the file was JSON, read the missing `allow` as an empty list, and called every edit scope creep. A scope file with no `allow` array now leaves the call unenforced, like a malformed one, and stderr names the expected `{"allow":["path","dir/"],"task":"<id>"}`. `routing.md` step 3 now states that shape and has the dispatch name the armed file, and `task-executor` no longer writes, rewrites or deletes a file the dispatch names as armed. A Write/Edit to an absolute path outside the project root (a `/tmp` probe, the user's memory directory) is no longer told to "revert this edit". Residual: updating the run's own card index under the root still warns unless a card lists it. Pinned by `scope-hook.test.sh` 13b and 13c, red against 0.46.2.

## 0.46.2 — 2026-10-11

- **The phase sentinel is written by the installed taskmaster, not a guess.** The writer path `${CLAUDE_PLUGIN_ROOT}/../taskmaster/scripts/phase-sentinel.sh` resolves only from a source checkout: an installed plugin sits at `<marketplace>/<plugin>/<version>/`, so `task-runner/<version>/../taskmaster` does not exist. The fallback `find ~/.claude/plugins/cache -name phase-sentinel.sh` then listed every cached taskmaster version unordered (three on the machine that measured it), and the model ran whichever it picked. `/task-runner:run` now takes the newest: `find … -path '*/taskmaster/*/scripts/phase-sentinel.sh' | sort -V | tail -1`. Residual: newest is not necessarily the enabled version after a downgrade; no harness drives the command text.

## 0.46.1 — 2026-10-09

- **The board writes its saved state only when it changed.** Every tool call, main loop and subagents, refreshed the board and wrote its state even when nothing moved, which outside a run meant the same inactive board on every call. A refresh now compares first. Subagent calls still refresh the board, so a delegated card marked done moves the line mid-turn. One new test.

## 0.46.0 — 2026-10-08

- **A card status outside the vocabulary is shown, not read as pending.**
  - **The incident:** a run wrote `committed <sha> — …` in 14 status cells. The status line read `card 0/25` while 14 cards had landed, and the session-start notice counted all 25 as open.
  - **What changed:**
    - The status line now adds `14 unrecognised`.
    - `/task-board` marks such a card `[?]` and counts it in its summary.
    - `announce.sh` names how many cards have a status outside `pending, in_progress, done, parked, blocked`, and still counts them open.
    - An empty cell is still pending.
- **task-execution states the rule the run broke:** the status cell starts with the word, as in `done (<sha>) — note`, never `committed <sha>`.
- **Standing: gate.**
  - `scripts/__tests__/board-core.test.sh` covers the unrecognised parse and the status-line part.
  - `scripts/__tests__/announce-hook.test.sh` covers the notice's count, and that a vocabulary-only index names none.
  - Each case is red against the previous code.

## 0.45.0 — 2026-10-08

- **The task board can be pinned: `/config` option `cc_task_board_pin` (environment variable `CC_TASK_BOARD_PIN`), off by default.** With it on, while a run is active on this branch, a board you close by hand closes and is opened again 100 ms later; `/task-board` still closes it for good. A hook that refuses a person's close does not keep a pane open on CLI 2.1.294, so the pin reopens instead. Below 144 terminal columns the reopened board waits undrawn until the terminal is widened or you run `/task-board`. With the pin off, a board you close stays closed for that run, as before.
- **`/task-board` shows a board that waits undrawn instead of closing it.** It used to close any listed pane; it now closes only a placed one, and opens (so places) one the engine listed but could not draw.
- Standing: the reopen is **recorded**. The test kit cannot raise a person's close, so it was measured only with a probe plugin on CLI 2.1.294 (marketplace repository, `rationale/2026-10-08-mods-ui-survey-and-pane-probe.md` §3), not with this plugin. `tests/board.test.ts` gates the switch's default and override, that `/task-board` closes a pinned board, and that it shows an undrawn one. Untested: a person's close through the mouse, the desktop surface.

## 0.44.0 — 2026-10-06

- **The model-floor rule as a pure function, `hooks/floors-core.ts`, called by the spawn-floor mod below.** `parseRegistry` reads the floors from delegation-contracts' `references/role-floors.md` (the first fenced block whose every non-blank line is `<plugin>:<agent> <tier>`; one malformed line leaves no floors). `rank` places a model on haiku < sonnet < opus < fable by case-insensitive substring, so an alias and a full id rank alike. `decideModel` returns the model a floored agent's spawn should carry: the floor when the given or inherited model is below it, the parent's model when no model was given and the parent is at or above the floor, and nothing (leave the spawn as is) when an explicit model is at or above the floor or either model is off the ladder. Where that mod does not load, floors are still enforced only on agent frontmatter, and a dispatch with no `model` runs at the agent's pin even under a stronger session. `scripts/__tests__/floors-core.test.sh` runs each branch under node.
- **Subagent model floors at spawn time, a hooks module (`hooks/mods.ts`, the feature in `hooks/floors.ts`) beside the classic hooks.** On CLI 2.1.291 or later, every spawn of an agent listed in `role-floors.md` runs at no less than its floor, and a dispatch that names no model (or `inherit`) runs at the session's model when that is a higher tier, so the main thread's own dispatches are floored too, not only skill-mediated ones. A session at the floor's own tier leaves such a dispatch as it was, so a no-model dispatch keeps the agent's pin and an `inherit` one keeps the session's model. It only raises: forks, agents outside the registry, an explicit model at or above the floor, and a model of unknown family are left as given, and no spawn is refused. One toast names the agent, the model asked for and the model it runs on whenever the tier changes from what would have run: the explicit model, the session's for `inherit`, or the agent's pin when no model is named. A no-model dispatch raised to the floor runs at that pin, so it is silent. `/config` option `cc_spawn_floor` (environment variable `CC_SPAWN_FLOOR`) turns it off; an unreadable `role-floors.md`, or one with no parseable registry rows, is logged once and every spawn passes through. Below CLI 2.1.291 spawns are left as given; on CLI 2.1.287 the same module's `tool.call` hook has the effect the run-suggestion entry below names. `tests/floors.test.ts` runs each branch under `claude plugin test`. Not covered: the floor is set as the alias the registry names (`opus`), so which version it resolves to is the host's choice; and a raise to the session's model passes the parent's model string through verbatim, so a form such as `…[1m]` or `opusplan` reaches the spawn as given — the 2.1.291 types promise only an alias or a full id there, and no test confirms the host accepts the rest.
- **After a card index is written, the prompt box offers `/task-runner:run <index>`, a second feature of the hooks module (`hooks/suggest.ts`).** On CLI 2.1.291 or later, when the main conversation writes `taskmaster-docs/tasks/<slug>/00-INDEX.md` at the root of the current repository (else of the project) and no run is registered on the current branch, the idle prompt box suggests `/task-runner:run <that path>` at the first turn end with no live phase sentinel; Tab accepts it. A live sentinel is a `.claude/cc-phase.json` under two hours old that this session holds or that names no session. `/taskmaster:task` holds one while it writes the index, so the offer comes once "Stop here" has cleared it. It is not made while a run is registered on this branch, nor for a finished index: every card row's status cell starting with done, parked or skipped (read as the SessionStart announcement reads it), or `.claude/task-runner/gate-pass.json` naming it. So the index "Run now" hands to a run is not offered after that run completes, and may be offered if the run stops with a card still open; an index with no card rows that can be read counts as open. Once shown it is not offered again for that index in the session; if the host did not show it, it is offered at the next turn end. Nothing is offered for a denied or failed Write, an index anywhere else (another checkout, a test fixture), an index written while a run on this branch is active, or with `CC_SUGGEST=off` in the environment, which silences this marketplace's next-step suggestions (taskmaster, task-runner, code-review, git-workflow) and has no `/config` option; Claude Code's own suggestion is not suppressed; a run registered on another branch does not count. `tests/suggest.test.ts` covers these under `claude plugin test`; that a subagent's Write is ignored rests on the shared kit's own tests in the marketplace repository, not on these. The module adds a `tool.call` hook on `Write`, and on CLI 2.1.287 with mods on it registers even though the version check inside it passes every call through, so that CLI's own bug (a plugin `tool.call` hook breaks Bash and file search in worktree subagents, fixed in 2.1.288) applies even with `CC_SUGGEST=off`: upgrade the CLI or turn mods off. Not covered: whether the host's prompt box shows a suggestion, which only a live session shows; the tests answer `prompt.suggest` themselves.
- **A status line of the run's phase and card progress, a third feature of the hooks module (`hooks/board.ts`).** On CLI 2.1.291 or later, while a run is registered on the current branch, one line is pinned under the prompt: `task-runner  <phase>  card <N>/<total>  <p> parked  <ultra|goal>`. N counts done cards plus the one in progress, empty parts are dropped, the phase is the live phase sentinel's or else `build`, and a plain run or an index with no card table shows only `task-runner  <phase>`. It refreshes at session start and after every tool call, main loop and subagents; the index is parsed again only when its modification time moves (an index that cannot be statted, read or parsed is read again at every refresh), and only the newest of overlapping refreshes writes or paints, so an older one finishing last cannot revive an ended run's line. The line clears while no run is registered on this branch. The parsed index is kept under the `board` state key that `types/index.d.ts` declares. `/config` option `cc_task_board` (environment variable `CC_TASK_BOARD`) turns off the line and the pane below. The module now registers a `tool.call` hook on every tool, not only on `Write`, so on CLI 2.1.287 with mods on, that CLI's own bug (a plugin `tool.call` hook breaks Bash and file search in worktree subagents, fixed in 2.1.288) applies even with `CC_TASK_BOARD`, `CC_SUGGEST` and `CC_SPAWN_FLOOR` all off: upgrade the CLI or turn mods off. `tests/board.test.ts` covers these under `claude plugin test`. Not covered: the line as drawn (the test kit records its text), and the state key itself, which a 2.1.291 test cannot read, so its `runActive` and `phase` fields are asserted only through the pane's rendered text.
- **A task-board pane, toggled by `/task-board` (`hooks/board-view.tsx`).** It draws `Task board  <slug>  <marker>`, then `<phase>  <done>/<total> done  <p> parked`, then a button row, then one row per card: id, title cut to the pane width, parallel group and a marker (`[x]` done, `[>]` in progress, `[ ]` pending, `[-]` parked, `[!]` blocked), followed by `<NN` for the first unmet dependency and `+N` for the rest (`<11+5`), a parked dependency counting as unmet; a header row precedes each milestone's cards. With no run it shows the newest card index under `taskmaster-docs/tasks/`, labelled `not running`, or `no card index found`; a plain run and an unparseable index get a one-line note and no buttons. It opens itself once per run in a session (latched on the run's root, slug and branch) when the terminal can place it, and is withdrawn where it cannot; a pane closed by hand stays closed for that run. Two plain buttons only fill the prompt box, replacing its text: `r: Run next` with `/task-runner:run <index>`, and `t: Red-team` with `/taskmaster:redteam <spec>`, hidden without taskmaster's red-team command or a spec path in the index. The same `CC_TASK_BOARD` / `cc_task_board` switch keeps it closed, and a session started with it off has no `/task-board`. `tests/board.test.ts` covers these under `claude plugin test`; the pane was verified live in a terminal on CLI 2.1.292 through pexpect, and no other surface (desktop, web) has been. Not covered: the board's error path (a hook that errors passes through); `…` and `—` are ambiguous-width, so a terminal that draws them double-width misaligns that row; with the pane open and no run, every tool call lists `taskmaster-docs/tasks` to find the newest index.
- **task-execution's "No status theater" exempts a live view.** A view that checks the index at every refresh, re-parsing it whenever its modification time moves, and keeps only that parse, as the status line and pane do, is not a run board: it cannot drift from the index past the next refresh that sees the index change. Standing: recorded. delegation-contracts' `role-floors.md` residual now says the spawn-floor mod closes the main-thread gap where it loads (CLI 2.1.291 or later, mods on, neither `CC_SPAWN_FLOOR` nor `cc_spawn_floor` off, no `allowManagedModsOnly` policy) and that it stays open elsewhere.

## 0.43.0 — 2026-10-05

- **Every dispatch states its done-when:** delegation-contracts' prompt contract gains a bullet — a bar the agent can check and cannot meet early ("every caller of parse() listed with path and line", not "find the callers"), because a vague bar is where a worker stops short. Standing: recorded; `scripts/dispatch-lint.sh` does not check for it.
- The rule adapts one from mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock), rewritten here rather than copied. Its effect is unmeasured: no run compared dispatches with and without it.
- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/scope.sh`, `drift.sh`, `announce.sh`, `rv-consent.sh`, `rv-observe.sh`, `spawn-cap.sh` and `ultra-assess.sh` keep each function's contract and limits in a few lines, and `ultra-assess.sh`'s own comments keep its tier, off-switch and one line per step; the derivations and history moved to the marketplace repository's `rationale/`. Each hook parses to the same code as before, compared by bash's own parser with comments ignored.
- **`/task-runner:run` deletes a stale `gate-pass.json` and `bg/bg-<HEAD>.json` when it registers a run.** Candor's completion gate trusts both when they name HEAD, whatever their age. On a new run registered at the commit an earlier run passed on, a stale card-run pass blocked the stop for the old run's records; a stale plain-run `{"head"}` pass (or one with no `nc/` or `rv/` dir) let the stop through; an old run's `covered` verdict passed the new run. The registration step no longer claims a re-registration re-arms every check by itself and names these two exceptions. Standing: recorded; no hook or test checks that registration deletes them.

## 0.42.2 — 2026-10-01

- **The scope-lock hook reads a write after a lone `&`:** the shared `cc_bash_write_targets` block now ends a command at a lone `&`, so a write after one is read (`echo x & sed -i s/a/b/ f.json` used to return nothing) and words after one are no longer taken for `sed`/`perl`/`tee` operands; `cmd |& tee f` is read; a `-`-led file after `sed … --` or `perl -i` is returned. So a file the second command writes is checked against the card's declared files.
- Still not read: a `>& file` redirect, a bare `-x` operand with no `/` or `.` in it, and operands after a `&` inside `$(( ))` or `${ }` (that `&` ends the command). Over-read, harmless: a `-`-led argument to a perl script that contains `/` or `.`.

## 0.42.1 — 2026-10-01

- **The scope-lock hook reads `sed -i` edits correctly:** the shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect (`sed -i … tsconfig.json 2>/dev/null` used to yield `2>/dev/null`), and recognises GNU `--in-place[=SUF]` and BSD `-I`. So every file such a command edits is checked against the card's declared files.
- Still not read: a globbed operand (`tests/*.js`), a `\` line continuation, sed or perl reached through another word (`gsed`, `/usr/bin/sed`, `xargs`, `find -exec`), and a dot-named file right after a bare `-i` when another file follows (read as BSD's backup suffix).

## 0.42.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_boost`, `cc_drift`, `cc_remind`, `cc_spawn_cap`, `orchestration_boost`, under `/config` (or `/plugin configure task-runner`), each with today's default. The environment variable (`CC_BOOST`, `CC_DRIFT`, `CC_REMIND`, `CC_SPAWN_CAP`, `ORCHESTRATION_BOOST`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.41.2 — 2026-09-26

- The four meta-bundles (core-, frontend-, craft-, workflow-suite) were retired on 2026-09-26; install through `all-plugins` or `/stack-scan:suggest`. `delegation-contracts/references/fleet-and-apply.md` no longer routes through a bundle; no rule changed.

## 0.41.1 — 2026-09-26

- `task-execution/references/ui-walk.md`: the walk now checks that a composite widget is one tab stop
  with arrows inside, that every drag also completes through its non-drag route (a mouse-only board
  is a finding, SC 2.5.7), and that a live region announces a summary, never each tick or row.
  Standing: agent-graded (the walk is run by the orchestrator, not a script).
- Dated measurement prose moved out of `reviewer-routing.md` and `tree-wide-gates.md` to
  `rationale/2026-09-26-task-runner-prose-derivations.md` to stay under the per-plugin prose cap; no
  rule changed.

## 0.41.0 — 2026-09-25

- `code-redteam` dedups each round against every finding SEEN, refuted ones included, matching verification-panels' loop-until-dry rule and the harness's own `--dedup <seen-file>`; its prose said "confirmed findings", the shape verification-panels names as the non-converging anti-pattern. `crew.md`'s pointer names reviewer-routing's batch rule 5 (it cited a heading that does not exist).

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

Source for every change here: the review of four real sessions in
`rationale/2026-09-25-session-plugin-usage-review.md`, which is in the marketplace repo.

### Added
- **The scope-lock hook now sees Bash writes.** `hooks.json` adds `Bash` to the `scope.sh`
  matcher. For a Bash call the hook parses the command with the shared
  `cc_bash_write_targets` block, which finds `>`/`>>`, heredocs, `tee` and `sed -i`/`perl -i`.
  It resolves relative targets against the call's cwd and keeps only existing regular files
  under the project root, up to 8 per call. Each out-of-scope path gets the same warning an
  Edit gets. A Bash call with no targets stays silent. Files under `.claude/task-runner/`
  are the run's own state and are never checked, on either path.
  **Why:** finding 1. With the host's `bashFirst` auto mode, 233 of 238 main-thread writes
  in one session were `cat > file`, and those never reached the tripwire.
- **The honest exit for `no-behavioral-coverage` is now documented.** This covers a changed
  language that has no test runner in the project at all, such as React files in a repo
  with no JS runner. `skills/behavioral-gate/SKILL.md`, `run.md` step 4 and the
  `reduction-record.sh` usage all give the same steps. Record
  `reduction-record.sh --kind coverage --id bg-<HEAD12> --reason "…"`, write the gate pass,
  then name `bg-<HEAD12>` in the closing report. candor's completion gate accepts that
  verdict only when that record exists; that side of the change ships in candor.
  **Why:** finding 5. A run with ~40 changed React files and no JS runner could only close
  by deleting `active-run.json`.
- **A UI walk when a group of UI cards closes.** The new
  `skills/task-execution/references/ui-walk.md` sets out a browser walk that the
  ORCHESTRATOR runs when a milestone (or a run) whose diff touches UI closes. It never runs
  in a worker. The walk serves the built assets and signs in through the walk access the
  spec settled; it never types the user's credentials, and if no access exists it asks or
  records the gap. It walks each changed surface at 1280 and 375 with an overflow probe
  (`scrollWidth > clientWidth` plus a scan for wide elements), tabs through the new
  controls (Escape must return focus to the trigger), reads the console, and emulates
  reduced motion where motion changed. Shots go to
  `.claude/task-runner/walk/<group>/{desktop,mobile}/<route>.png`, the layout design-kit's
  `snapshot.sh review` pairs. Surfaces the walk could not see are listed as not observed,
  never left out. The group's closing message and the completion report carry one Screens
  table (screen · width · before · after · not observed). The reference cites overseer's
  `acceptance.md` for the fuller checklist and states the minimum inline.
  `task-execution/SKILL.md` gains a short section, and `run.md` step 4 a line.
  **Why:** the same four sessions' UI output, reviewed the same day. In one session, 34 UI
  worker subagents made 0 browser calls. Eight UI defects surfaced after the build: six through
  code-reading reviewers, two through the one 2-minute browser check. Another session used
  the same tools and walked in the main thread. Its walk caught a 375 px overflow and a
  reduced-motion bug that six card reviews and a whole-diff review had missed.
- **`reduction-record.sh --evidence <path>`.** Records what was observed in place of the
  reduced step, such as the walk dir behind a `bg-<HEAD12>` no-runner coverage record.
  The path must exist and sit inside the repo root; otherwise it is a usage error (exit 3)
  and no record is written. It is stored repo-relative. The new
  `scripts/__tests__/reduction-record.test.sh` is the first harness for this script. It
  covers a plain record, `--evidence`, missing and outside-the-repo evidence, the bad-kind
  usage error, and a call from a subdirectory landing at the repo root.
- **Accessibility deferrals close in the run.** `reviewer-routing.md` no longer sends a
  reviewer's "→ /ui-ux:audit" or "a11y minor, to the backlog" to the follow-up backlog. At
  group close they go to ONE `ui-ux:a11y-engineer` dispatch (or to the card's worker when
  ui-ux is absent), or `review-skip.sh --reason` records them. A UI card reviewed without
  `ui-ux-reviewer` needs a skip or exemption record, because the observer counts any
  reviewer and cannot see which one is missing.
  **Why:** in that first session the deferred focus-loss items became a backlog entry
  that was never fixed. `ui-ux-reviewer` was never spawned across 27 UI worker spawns, and nothing
  recorded why.

### Changed
- **Skill prose trimmed under the 160,000 B corpus cap (167,709 → 157,982 B), no rule changed.** `ui-walk.md` cites overseer's `acceptance.md` instead of restating it; restated rules across task-execution, track-orchestration, verification-panels, code-redteam and tree-wide-gates became one line plus a pointer; dated derivations moved to `rationale/2026-09-25-task-runner-prose-derivations.md`.
- The UI walk's surface list is the union of the group's cards' `<walk>` lines plus any changed surface without one, and it signs in through the spec's Walk access row. `reviewer-routing.md` no longer primes `ui-ux:a11y-audit` for `frontend-reviewer`/`ui-ux-reviewer`, which preload it (ui-ux ≥0.26.3, web-dev ≥0.9.3); a `frontend`/`ui-ux` card falling back to `code-reviewer`, or an older install, still gets it.

### Fixed
- **Hook state follows the project root, not the shell's cwd.** `scope.sh`, `drift.sh`,
  `announce.sh`, `rv-observe.sh` and `rv-consent.sh` carry the shared `cc_state_root` block.
  They read `active-run.json`, the scope files, `cc-phase.json` and the index, and write
  their records, at the git toplevel. `behavioral-gate.sh` (without `--record-dir`) and
  `sweep-residual.sh` anchor their state the same way.
  **Why:** finding 2. The payload `cwd` follows the model's `cd`. After a `cd app/Models`,
  the scope lock found no scope files, the observer recorded no reviewer dispatch, and
  `sweep-residual.sh --dir src` left a `src/.claude/` behind.
- **Stale scope files no longer flag the next task.** `scope.sh` ignores every scope file
  while no `active-run.json` exists. It also ignores any scope file older than
  `active-run.json`, so a new registration retires the last run's files.
  **Why:** finding 8. A finished phase's `scope-*.json` flagged the next phase's spec edit
  as scope creep.
- **`drift.sh` yields to a registered run, not to a bare `scope.json`.** Now that `scope.sh`
  ignores leftover scope files, yielding to one would mute both hooks. `lane.tsv` updated.

### Residual
- Bash writes the parser cannot name are still invisible: `python open()`, `cp`/`mv`
  destinations, a path held in a variable, and any target past the eighth. mtimes compare
  at whole seconds under macOS's bash 3.2, so a stale scope file written in the same second
  as the registration still counts as live.
- The UI walk is `recorded`. No hook sees whether it ran, which reviewer ran, or what a
  shot shows. `--evidence` proves only that the path exists. A one-user walk cannot reach
  a second actor's state (a stale-row 403), so that state needs a named test. A browser
  tool that cannot save a PNG leaves `seen, not saved` in the table.

## 0.40.0 — 2026-09-24

### Added
- **`behavioral-gate.sh --isolate` builds its own disposable checkout.** It adds a detached
  `git worktree` of HEAD under `mktemp -d` and checks that the directory exists and that git
  inside it names a different toplevel from the live repo. If either check fails it
  refuses with exit 3 and runs nothing; it never falls back to the live tree. It links
  `vendor`/`node_modules`, copies `.env` from the tree's own `.env.example` by absolute
  path, exports a throwaway `APP_KEY` for Laravel (no `key:generate`), writes the verdict
  record to the live repo's `bg/` dir, and removes the worktree on exit. It never reads or
  writes the live `.env`. `run.md` step 4, the behavioral-gate, task-execution and
  track-orchestration texts all name `--isolate`.
  **Why:** on 2026-09-24 a run followed the old instruction, "invoke from a disposable
  checkout", and built the checkout by hand. The permission layer rejected the Bash call
  holding `git worktree add`, and the model did not see that the worktree was never made.
  In the next call, `cd /tmp/<dir>; cp .env.example .env && php artisan key:generate` ran
  in the live repo after the `cd` failed, and a developer's `.env` and `APP_KEY` were
  overwritten.
- **Refuses in a registered run's live tree.** Without `--isolate`, the gate exits 3 when
  `.claude/task-runner/active-run.json` is at the toplevel. `--in-place` is the explicit
  escape for a caller that is already in a disposable copy.

### Residual
- `vendor/` and `node_modules/` are symlinks to the live directories, so a suite that
  writes into them writes to the live tree. The worktree is HEAD, so uncommitted changes to
  tracked files are not tested; the gate warns about this but does not refuse.

## 0.39.1 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** reviewers list every blocker and major finding (only minor ones past the tenth may collapse); routing.md quotes task-executor's comment-density rule correctly; discipline-preamble and negative-control paths are plugin-root-relative; the ≥0.11.0 Goal-marker pin and "as today" phrasing are gone; role-floors, fleet-and-apply, behavioral-gate, ultra-assess and dispatch-tier drop dated history. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.39.0 — 2026-09-23

### Changed
- **Card readers accept taskmaster's role-tagged card shape.** The routing reference
  reads the worker tag from `<agent>` and the skills to prime from `<skill name="…"/>`
  elements; delegation-contracts' skill-priming rule and task-execution's ordering rule
  name the same elements. A legacy bold-label card (`**Agent:**`, `Skills to apply`,
  `Depends on`) is still read — the acceptance is for in-flight card sets, not a second
  template. Why the shape changed, and the measurement showing it changes nothing on the
  READING side: taskmaster's `skills/task-cards/references/card-shape.md`.

## 0.38.0 — 2026-09-22

### Added
- **`scripts/behavioral-gate.sh` resolves a runner for PHP, Rust, Ruby and Java/Kotlin**,
  and takes `--runner '<cmd>::<empty-output-regex>'` (repeatable) for anything else.
  Before this the classifier knew `py`/`js`/`go`: every other language fell to
  `HAS_OPAQUE=1` → `no-behavioral-coverage` → exit 2, with no flag to escape, and candor's
  Stop gate then refused every close — a gate that could not be passed rather than a rule
  that could be followed. Driven against REAL toolchains on 2026-09-22 (PHPUnit 13.3.1,
  cargo 1.98.1, rspec 3.13.6, Gradle 9.7.1): four green-suite fixtures went EXIT=2 → EXIT=0,
  and four fixtures whose runner executes zero tests still exit 2. Empty-detection per
  runner is in `skills/behavioral-gate/references/runners.md`; 16 harness cases pin it.
  Two things the Java row states rather than hides: `--rerun-tasks` is required because
  the gate runs from a copied checkout carrying `build/`, where a plain `gradle test`
  reports `:test UP-TO-DATE` and executes nothing (→ `unverifiable-suite`, never a pass);
  and a green `gradle test` prints no counts at all, so that one path falls back to
  "test sources exist and the task did not fail" — weaker than every other row.
  `--runner`'s residual is the caller's: a regex that never matches turns an empty suite
  green and nothing in the script can tell. The gate still owns the two failures a
  declaration cannot paper over — a command that never started (126/127/signal) and one
  that hung (124).

### Changed
- **`hooks/scope.sh` enforces the union of every `scope*.json`**, not just the fixed
  `scope.json`. `task-execution/references/routing.md` writes one `scope-<cardId>.json`
  per delegated or tracked card, so the path the plugin sells was scope-locked by prose
  only: with per-card files present and no `scope.json`, the hook was silent on every
  edit. Union rather than per-file because the payload carries a path and not a card id.
  Residuals now in the header: a worker in another WORKTREE never reaches this hook at
  all, a stale card file widens the union rather than narrowing it, and one malformed
  member disarms the whole call (a partial union would warn about a path the file it
  could not parse had allowed). Nine harness cases.
- `commands/run.md` names `--runner` in the completion-gate invocation and the seven
  languages the gate resolves on its own.

### Fixed
- **`hooks/ultra-assess.sh` starts `#!/bin/bash`, not `#!/usr/bin/env bash`.** The absolute
  interpreter is what makes the fail-open claim in the hook's own header true under a
  stripped PATH, where `/usr/bin/env bash` exits 127 and the host reads the miss as an
  allow. Rendered from `templates/boost-hook.sh.tmpl`, not edited here; `pc_hook_shebang`
  reads the claim back and fails the build now that every shipped hook agrees with it.
- **`hooks/drift.sh` validates the payload `cwd` with `[ -d ]` before `mkdir -p`.** It
  did not, and recreated a project directory the user had just deleted, four levels deep
  — reproduced against the committed hook. The state dir is now anchored at
  `git rev-parse --show-toplevel` when there is one (pattern:
  `overseer/hooks/track-read.sh`). Residual: a cwd that IS a directory but not this
  project's still gets state — the check proves existence, never identity.

## 0.37.0 — 2026-09-22

### Added
- `hooks/announce.sh` (SessionStart, matcher `startup|resume|clear`): one line when the
  project has a registered run — slug, branch, how many index cards are still open, and
  the declared arc phase. `active-run.json` outlives the session that wrote it while the
  model's knowledge of it does not, so a cold session met candor's Stop block at the end
  of its first turn with no idea what the run was, and the cheapest-looking escape was
  deleting a live run's sentinel. Standing: advisory — SessionStart context informs a
  turn and cannot block one; the teeth remain the Stop gate. Pure read, silent with no
  run registered (so the always-on and activated context budgets read 0), and compaction
  is left to skill-router's capsule. Pinned by `scripts/__tests__/announce-hook.test.sh`.

### Fixed
- `commands/run.md` step 1 pre-created `rv/`, `rt/`, `bg/` and `reductions/` but not
  `nc/`, and `negative-control.sh` only creates it lazily on the first control that
  actually runs — so a run that skipped its first control left candor's gate on its
  "no `nc/` dir → legacy allow" path and the per-card negative-control count never armed.
- `skills/code-redteam/SKILL.md` named `plugins/task-runner/scripts/code-redteam-diff.sh`,
  a repo-relative path that does not exist on an installer's disk; now
  `${CLAUDE_PLUGIN_ROOT}/scripts/`.
- `commands/plan.md` read `$ARGUMENTS` with no `argument-hint` frontmatter.

## 0.36.6 — 2026-09-22

### Fixed
- `agents/task-executor.md` told every worker to write the fixed `scope.json`, which
  parallel workers clobber and which `routing.md` reserves for the inline tripwire; it
  now writes `scope-<task-id>.json` and says the hook does not read it.
- `track-orchestration/SKILL.md` cited `references/reviewer-routing.md`, a file that
  lives under `task-execution/references/`; path corrected.

## 0.36.5 — 2026-09-18

### Changed
- `delegation-contracts/references/discipline-preamble.md` clause 2: an exit code is evidence
  only if captured — the Bash tool may run zsh, where `${PIPESTATUS[0]}` is empty (two of three
  workers wrote it on 2026-09-18 and reported statuses they never saw). Clause 4: blaming an
  out-of-set file for a failed check requires the output line naming it. The `SKILL.md`
  evidence section says which report the orchestrator always doubts
  (`rationale/fable-distillation-2026-09-18.md`).

## 0.36.4

### Fixed
- `lane.tsv`'s `spawn-cap` trigger said "an Agent dispatch". `hooks/spawn-cap.sh:45`
  matches `Agent|Task` and `hooks/hooks.json` registers the same matcher, so the row
  understated the hook it describes — the row 0.36.3 rewrote to "say what the hook
  does" got the threshold right (one soft cap, then every doubling) and the tool set
  wrong. Regression review, 2026-09-17.

## 0.36.3

### Changed
- Marketplace trend audit, 2026-09-16 (`rationale/marketplace-trend-audit-2026-09-16.md`).
  B4: the README said `scope.sh` "enforces" a card's file list; `hooks/scope.sh` warns, once
  per edit outside the set, and never blocks — the README now says so. G12: `lane.tsv`'s
  `spawn-cap` trigger claimed a per-run budget of "20/40/80 by tier"; the hook counts per
  session against one soft cap (20) and then every doubling, no tiers, and the lane row now
  says what the hook does. C3: the README gains one boundary sentence each on the host's
  built-in `/run` (launches the project's app; unrelated to `/task-runner:run`) and `/batch`
  (one background subagent per worktree, PR each; `--tracks` keeps the sole-writer merge
  rule). D1: `behavioral-gate` carries `disable-model-invocation: true` — every consumer
  runs `scripts/behavioral-gate.sh` and nothing loads the skill by description, so its
  description no longer sits in always-on context. D5: `code-redteam`'s description leads
  with its gating clause (a boosted task-runner run only; an ad-hoc diff →
  `/code-review:review`) so an ordinary "red-team this diff" prompt no longer matches it.
  `commands/run.md` gains a `<!-- host-ok -->` line for the name it shares with the host's
  `/run`.

## 0.36.2

### Fixed
- `drift.sh`'s header said `CC_REMIND=off` silences "every advisory nudge here"; `scope.sh`, the run-scoped tripwire, reads no switch by design. The header now says which hooks the switch covers and that the tripwire is not among them.

## 0.36.1

### Changed
- **A boosted run now fans out on the Agent tool, not only on `Workflow`.** 0.35.1 fixed
  this in `verification-panels` and left it wrong in the two files that consume it plus the
  boost hook's own injected directive: `code-redteam`, `references/ultra-assess.md` and
  `.chassis.json` all keyed the uncorroborated inline fallback on the `Workflow` tool being
  absent. `Workflow` needs an explicit `ultracode` opt-in, so in an ordinary interactive
  session it usually IS absent — which meant the commonest way to invoke `ultra-assess` or a
  boosted red-team silently downgraded to one single-model pass while `verification-panels`
  said, correctly, to spawn the real panel through the Agent tool. The trigger is now what
  that skill already owned: no dispatch mechanism **at all**. Re-run
  `scripts/generate.sh --write` — `hooks/ultra-assess.sh` renders from the manifest.
- **`spawn-cap` is documented.** 0.35.0 shipped a `PreToolUse` hook that puts a permission
  prompt in front of subagent dispatch #20 and named it in no README, no description and no
  skill, so the first visible sign of it was an unexplained prompt mid-fan-out with no
  discoverable off switch. The README now states the thresholds, what it cannot see, and
  `CC_SPAWN_CAP`.
- `scripts/reduction-record.sh` accepts five `--kind` values (`redteam`, `dispatch`, `suite`,
  `coverage`, `other`); the README named the narrowed-suite case in prose while the only flag
  list on offer showed two of them.

### Fixed
- **`isolation-halt` was never a string the script prints.** Four files listed it beside
  `discriminating` / `vacuous` / `invalid-control` as if all four were stdout verdicts.
  The first three are echoed on stdout; `negative-control.sh`'s exit-5 path prints prose to
  **stderr with stdout empty**, and the token appears nowhere in the script — so a caller
  branching on stdout falls straight past its halt branch on the one result that must halt.
  All four sites now branch on the exit code, and `references/negative-control.md` says why.
- **A `--tracks` run could not stop clean.** The track-worker's negative-control invocation
  in `references/algorithm.md` omitted `--record-dir`/`--card`, so N done cards inside track
  leaves recorded zero controls and the completion gate refused the stop — the exact
  blocks-having-done-nothing-wrong failure that section's reviewer-record half exists to
  prevent. The record now goes to the MAIN repo's `nc/` by absolute path, because `.claude/`
  is gitignored and a worktree-local record merges nowhere.
- `references/negative-control.md`'s own copy-pasteable invocation dropped the two flags that
  write the record, so following it literally produced a control that ran and did not count.
- **The `task-executor` agent claimed "~40 chassis-generated `/…:review` commands" dispatch
  it without a discipline preamble.** One command in this marketplace is generated from
  `templates/review-command.md.tmpl`, and the commands that dispatch the executor are
  hand-written. The residual is real — none of them injects a preamble — so it now states
  that and gives the recount instead of a number.
- `delegation-contracts`' fleet-inventory table listed a11y, debugging and observability as
  having *neither* a worker nor a reviewer wired, long after all three shipped a worker
  agent — a stale table that would send a reader to build what already exists. Replaced by
  the decision it was for plus `ls plugins/*/agents/`.
- `role-floors.md` said "the seven above" over a six-row registry, and resolved `auto`
  through a taskmaster section heading that does not exist; both now point at this plugin's
  `verification-panels/references/dispatch-tier.md`, which owns the tier rule.
- `hooks/drift.sh` cited `scope.sh:32` for a guard that sits on line 40; `commands/run.md`
  said its two sentinels clear "at step 9" in a five-step procedure (they clear in step 4);
  `parallel-planning` said "this plugin's plugin's".

### Removed
- `scripts/_placeholder.sh`, which existed to reserve a directory that now holds seven
  shipped scripts.

## 0.35.1

### Fixed
- **`rv-consent`'s lane now declares `any`, not `build`.** It is armed by run state — a registered task-runner run whose reviewer verdict is unconsented — not by where you are in the arc, so a phase-specific claim was one no gate could check and no behaviour honoured. `pc_phase_guard` was widened the same day to cover deny-capable tool-channel hooks, which is what surfaced it.
- **`verification-panels` contradicted itself about when a panel is real.** One line keyed the inline fallback on the `Workflow` tool being absent, another correctly keyed it on whether N agents actually dispatched. The Agent tool is a real dispatch path, so the first line sent ordinary sessions to an uncorroborated single pass while `approach-deliberation` spawned the panel — the two disagreed on the same turn.

## 0.35.0

### Added
- **`spawn-cap`: an `ask` at 20 subagent dispatches, then at every doubling.**
  `scripts/turn-cost.sh` already states the fact this acts on — subagent turns do not
  appear in the transcript and they are billed — and nothing in this marketplace
  counted them, so a fan-out planned as three agents and grown to thirty was invisible
  until the invoice. `ask`, not `deny`: a large fan-out is sometimes right, and the
  claim is not that thirty is wrong but that thirty should be a decision. Thresholds
  double rather than firing every time, because asking at 21, 22, 23 trains reflexive
  approval, which is the same as not asking. It counts dispatches, not cost — twenty
  haiku calls and twenty opus calls are the same number here and not the same bill.
  `CC_SPAWN_CAP=<n>` moves the first threshold, `CC_SPAWN_CAP=off` disables it;
  `scripts/__tests__/spawn-cap.test.sh` drives 11 cases.

## 0.34.4

### Changed
- **`.claude/task-runner/` ignores itself.** The directory now writes a self-ignoring `.gitignore` (`*`) the first time a hook creates it. Plugin state under the user's `.claude/` showed up as untracked in `git status` in every repo without a hand-written ignore line — observed live, and named by overseer's acceptance protocol as "other plugins' scratch" — one `git add -A` away from being committed. One harness assertion per plugin. `hooks/scope.sh` and
  `hooks/drift.sh` drop the file as soon as they see the directory (a registered
  run's first edit), `scripts/review-skip.sh` and `scripts/reduction-record.sh` when
  a record lands under the default root (never under a `--record-dir` override), and
  `/task-runner:run` step 1 writes it at registration so a run interrupted before any
  hook fires leaves no untracked state either.
- A header comment in `hooks/drift.sh` no longer cites the removed `lean` plugin's hook.

## 0.34.3

### Changed
- `skills/task-execution/SKILL.md` and `skills/track-orchestration/SKILL.md` say whose
  gate "the completion gate" is: candor's clause 4, enforced only with candor installed.
  The README, `run.md` and `behavioral-gate` carried that condition since 0.33.0; the two
  bodies still read as an unconditional gate. `hooks/drift.sh`'s comment no longer cites
  the removed `lean` plugin as a live path. No behaviour change.

## 0.34.2

### Changed
- `plugin.json` description says what the README already said: the run-completion Stop
  gate is candor's clause 4 since 2026-09-14, so a by-name install without candor has no
  gate — the catalog and `/stack-scan:suggest` show the description, not the README.

## 0.34.1

### Changed
- `lane.tsv`: `/task-runner:plan` and `parallel-planning` declare the `plan` phase (the
  command yields to the skill); `behavioral-gate` declares `verify`. No behaviour change.

## 0.34.0

### Added
- **orchestration merged in** (2026-09-14 consolidation plan §3.1): the
  `delegation-contracts` and `verification-panels` skills with every reference
  (role-floors, discipline-preamble, fleet-and-apply, tree-wide-gates,
  dispatch-tier), `scripts/dispatch-lint.sh` with its harness, and the `ultra-assess`
  boost hook re-rendered from the boost-hook chassis as `task-runner:ultra-assess`
  (`ORCHESTRATION_BOOST` keeps its name). Every `orchestration:<skill>` citation in
  the marketplace now reads `task-runner:<skill>`; the role-floors resolution ladder
  probes this plugin's own root first. `lane.tsv` rows for both skills.

### Changed
- The `ultra-assess` skill body is `skills/verification-panels/references/ultra-assess.md`:
  the boost hook's directive names the path, so a listing entry was a second trigger
  for the same text.

### Removed
- Orchestration's review command. It reviewed prompts, not code; what it ran mechanically
  (`dispatch-lint.sh`) ships here, and its eight-point checklist is the
  delegation-contracts skill's own § Prompt contract.

## 0.33.0

### Removed
- `hooks/completion-gate.sh` and its `Stop` entry in `hooks/hooks.json`. The
  registered-run Stop gate is now clause 4 of candor's one Stop gate
  (`plugins/candor/hooks/gate.sh`): the same records check — gate pass for HEAD, card
  counts, per-card `nc/` and `rv/` coverage, `bg/` verdicts, red-team panel width,
  reduction disclosure — the same messages, the same `TASK_RUNNER_STOP_GATE` modes,
  the same per-HEAD nudge under `.claude/task-runner/`. Every writer of those records
  stays here (`run.md`, `rv-observe.sh`, `behavioral-gate.sh`, `review-skip.sh`,
  `reduction-record.sh`, `negative-control.sh`); only the Stop-time reader moved, and
  `scripts/smoke/completion-gate-hook-tests.sh` still drives the writers and the
  reader together. A run can end by narration if candor is not installed —
  process-suite and taskmaster-suite now carry it (2026-09-14 consolidation plan, §4.2).

## 0.32.0

### Added
- `Goal: true (boost=off)` — taskmaster's `goal-lean` marker. Hands-off autonomy (auto-take,
  run through, never merge) without the boost: no tier escalation, no code-redteam pass, and
  the completion gate owes no red-team panel. `boost-execution.md`, track-orchestration,
  code-redteam, the executor agent and `completion-gate.sh` read the suffix; an older
  runner reads a lone `Goal:` as boosted (overpays, never under-verifies). Smoke: a
  `boost=off` index with an empty panel is allowed.

## 0.31.6

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.31.5

### Changed
- **Worker agents default to no comment.** The "Code shape" section no longer says
  "match the surrounding file's comment density". The default is no comment; a comment
  is one line for a fact the code cannot show, a docblock that repeats the signature is
  deleted, and only a house style stated in the project's CLAUDE.md overrides it. The
  matching hooks (deny lanes and the 0.4:1 ceiling) ship in code-review.

## 0.31.4

### Changed
- `routing.md` and `reviewer-routing.md` resolve the `performance` and `observability`
  tags to resilience's workers and skills; both plugins merged into resilience on <!-- removed-ok -->
  2026-09-02.

## 0.31.3

### Changed
- The completion gate names `/api-design:drift`; api-docs-first merged into api-design <!-- removed-ok -->
  on 2026-09-02.

## 0.31.2

### Changed
- `reviewer-routing.md` primes `ui-ux:a11y-audit` for frontend and ui-ux cards; the a11y <!-- removed-ok -->
  plugin merged into ui-ux on 2026-09-02.

## 0.31.1

### Changed
- `reviewer-routing.md` primes `database:sql-best-practices` for database-tagged cards;
  the sql plugin merged into database on 2026-09-02. <!-- removed-ok -->

## 0.31.0

### Changed
- **`track-orchestration` names the harness as a second owner of `.claude/worktrees/`.**
  The cleanup guard already refused to touch worktrees outside this run's
  `<run-branch>-track-*` namespace, but it is one-directional — it stops the run
  touching someone else's trees, not the reverse. Claude Code's `EnterWorktree`
  creates trees in the same root and `ExitWorktree` prompts the user to keep or
  remove them at session exit, which can reach a live track worktree mid-run. The
  halt/handoff report now names the run's live track worktrees so that prompt is
  answerable.

## 0.30.1

### Changed
- **Meta-prose compressed to a one-line standing tag** (part of a marketplace-wide
  pass). No actionable rule changed; named cross-skill references preserved.

## 0.30.0

### Fixed
- **The scope lock no longer admits siblings that merely share a text prefix.** The
  allow-match was a raw `startswith`, so an entry was a prefix of arbitrarily many
  unrelated paths: `src/util.ts` admitted `src/util.tsx`, `src/api` admitted
  `src/apikeys.ts`, and a directory entry like `app/Models` admitted an entire
  parallel tree at `app/ModelsBackup/`. The lock reported nothing in every one of
  those cases — the near-miss paths a drifting edit actually produces. Matching is
  now equality or a true directory boundary (`$a + "/"`), with four boundary cases
  added to `scripts/__tests__/scope-hook.test.sh` (10 -> 14).

## 0.29.7

### Fixed
- **The run-start tier announcement is reachable again.** It is unconditional — every
  run announces its worker tier, boosted or not — but it had been displaced into
  `references/boost-execution.md`, whose own header reads "Read this when `00-INDEX.md`
  carries an `Ultra: true` or `Goal: true` marker. **On a standard run none of it
  applies.**" A rule for standard runs sat inside the one file that declares itself
  inapplicable to them, so a plain `/task-runner:run` had no reachable instruction to
  announce its tier while all four taskmaster commands carry their own.

## 0.29.6

### Changed
- **Every hook entry now declares a `timeout`.** `drift.sh` 5s, `rv-observe.sh` 5s, `scope.sh` 5s, `rv-consent.sh` 10s, `completion-gate.sh` 15s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.29.5

### Fixed
- `task-execution/SKILL.md:66` cited "`references/role-floors.md`" unqualified,
  which reads as this skill's own `references/` dir — where no such file exists.
  The registry lives in `orchestration:delegation-contracts`. Every sibling <!-- removed-ok --> <!-- history: orchestration merged into task-runner 2026-09-14 -->
  mention (`task-executor.md:25`, `routing.md:127`) already qualified it; this one
  did not, so a reader following it found nothing.

## 0.29.4

### Changed
- `code-redteam` now says WHY its N=3 is fixed while `orchestration:verification-panels` <!-- removed-ok --> <!-- history: same merge -->
  sizes N to blast radius. A conflict audit found the two shipped opposite verdicts on
  the same number: that skill declares itself "the sizing authority for every consumer"
  with 2 refuters for a small radius and forbids a consumer inventing its own N, while
  this one said "spawn exactly three" directly under "reuse it wholesale" — and
  `completion-gate.sh` hard-blocks a boosted run below 3 lenses. A proportionally sized
  2-refuter panel was therefore unstoppable except by filing a `reduction-record` that
  claims a degradation which did not happen. N here is the lens count, not a radius
  call, so the fix is to record the exception on both sides rather than change either
  number. `verification-panels` now carries it as a table row.

## 0.29.3

### Changed
- `parallel-planning`'s boundary sentence names plan-before-code as the owner of
  task decomposition; the skill it named was merged there. <!-- removed-ok -->

## 0.29.2

### Changed
- `task-execution`'s body is 9,907 bytes, down from 11,918. The Extreme Boost
  block (~1.9 kB, inert on every standard run) moved to
  `references/boost-execution.md` and the role-tier floor's resolution rules to
  `references/reviewer-routing.md`; both are cited at the decision point. No rule
  was deleted — the body had grown 31% under a frozen 154-line count, which is
  the growth the new byte ceiling exists to make visible.

## 0.29.1

### Changed
- `task-execution/references/reviewer-routing.md` routes the database track to
  `sql:sql-best-practices`. Its old target, `database:database-design`, was <!-- removed-ok --> <!-- history: sql moved into database, database-design merged away -->
  merged into that skill — the rubric moved, the routing follows it.

## 0.29.0

### Added
- **`hooks/drift.sh`** — the ad-hoc complement to `scope.sh`. **Standing: advisory.**

  `scope.sh` compares each edit against a card's declared file list, and its first
  line is `[ -r "$scope" ] || exit 0` — so on a one-line request typed straight into
  a session, which is most turns, nothing watched whether the work stayed near what
  was asked. This is the marketplace's only **stack-agnostic** discipline surface:
  it counts files against a request, so a Dockerfile turn, a SQL turn and a React
  turn are read identically.

  It asks one question, once per request, when all four hold: no declared scope, at
  least **12** distinct files edited since the last typed message, no breadth marker
  in that message (`everywhere`, `rename`, `migrate`, `all the files`, …), and at
  least half those files unnamed in it.

  **The threshold is measured, not chosen.** 400 local transcripts, 169 turns that
  edited a file: p50=2, p75=5, **p90=12**, p95=21, p99=40, max=157. An earlier draft
  of this idea proposed 4 — which would have fired on roughly a third of all turns,
  and is why it was refused the first time rather than shipped with a guess.
  Re-derive from your own transcripts before changing it.

  **Known limits, stated in the hook:** it counts **breadth only, never depth** — an
  unasked refactor inside the one file you named is invisible, and that is probably
  the commoner way to stray. A legitimately wide request phrased in words the marker
  list does not know is a false positive. It reads only the last typed message, so a
  request built over three turns is scored against its final sentence. And whether a
  given extra file was necessary needs a reader, which is why the message ends in a
  question rather than a verdict.

  Silence with `CC_DRIFT=off`, or `CC_REMIND=off` for every advisory here.

## 0.28.2

### Fixed
- **A sibling Stop gate's block no longer spends this one's enforcement.**
  `stop_hook_active` is a SHARED flag — Claude Code sets it on the continuation after
  ANY blocking Stop hook — and this gate exited on it unconditionally, before its own
  loop-bounding marker was ever reached. Two Stop gates ship in this marketplace, so
  one blocking first disarmed the other for that continuation. The gate now evaluates
  normally and bounds itself with its own marker; the shared flag is honoured only when
  that marker cannot be written, which is the one case where nothing else bounds the
  loop. Verified: with the flag set, the first stop still blocks and an identical second
  stop does not.

## 0.28.1

### Added
- **`lane.tsv`** — declares the territory and phase of `task-executor` and the
  completion-gate Stop hook, so no sibling can silently claim the same job.

### Changed
- **`/task-runner:run` writes `.claude/cc-phase.json`** (`phase: build`) alongside the
  existing `active-run.json`, and clears both at step 9. The two are deliberately
  separate: `active-run.json` registers a RUN for this plugin's own Stop gate, while
  `cc-phase.json` declares a PHASE that every installed reminder hook reads — including
  in installs that have neither task-runner nor taskmaster. It is what stops a
  "clarify before your first code edit" nudge firing on turn 40 of an executing run.
- **`completion-gate` is declared `phase: any`**, not `verify`: a Stop gate has to fire
  whenever a turn tries to end, and scoping it to one arc phase would have let a turn
  ending during `build` escape it entirely.

## 0.28.0

### Fixed

- **The card-agent resolution map did not bind on the `Workflow` path.**
  `skills/task-execution/references/routing.md` resolves a card's `Agent:` tag to
  a worker (`laravel:backend-engineer`, `security:security-engineer`, …, else
  `task-executor`) and said only "dispatch the resolved worker with that prompt".
  A `Workflow` `agent()` call without `agentType` spawns the generic workflow
  subagent: steps 1–2 run, the prompt arrives, and the worker's own contract does
  not. The whole map is decorative on that path, and nothing in the run says so.

  What went missing in practice, on a 30-card fan-out: `task-executor`'s *"match
  the surrounding file's naming, idiom, and comment density"* and its *"new
  behavior no test exercises is named as untested"* rule. Neither reached a
  single writing agent. The output carried roughly twice the repository's own
  comment density and eight times its tests-per-integration, and every gate
  passed green — the checks that existed measure correctness, not proportion.

  Step 5 now names both dispatch forms (`subagent_type` on the Agent path,
  `agentType` on the `Workflow` path), states what is lost when it is omitted,
  and requires the bound agent to be logged per card in the run report.

- `skills/track-orchestration/references/algorithm.md` step 3 — the wave batch
  now passes `agentType: 'task-runner:task-executor'` alongside `model:`/`effort:`,
  under the same "this is a parameter of the call, not prose in the prompt" rule
  the tier already had. Also records why a track worker stays `task-executor`
  rather than a specialist: it runs mixed cards inline as a leaf, so there is no
  per-card resolution to bind, and skill priming carries the framework knowledge.

### Notes

- **Standing: agent-graded.** `scripts/validate.sh` gates shipped `agent(<args>)`
  code samples (`pc_dispatch_binding`), which is what catches a recipe. It cannot
  read a prose dispatch instruction and confirm an orchestrator obeyed it, and it
  cannot see a `Workflow` script composed at runtime — which is how the original
  failure happened. The per-card run-report line is the only thing that makes an
  unbound dispatch visible after the fact.
- Not addressed here: nothing in this marketplace measures test or comment
  *proportion* against a repository's own house style. Every surface pushes test
  count up (`verify-teeth`, `behavioral-gate`, the negative control,
  `coverage-check`) and none pushes back.
