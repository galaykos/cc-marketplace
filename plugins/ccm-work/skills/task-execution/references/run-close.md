# Run close — `/ccm-work:run` steps 4 and 5

When every card is done, parked or skipped, follow this page in order. Scripts and pages below are this plugin's; Read
expands no variables, so `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SESSION_ID}` here mean the plugin root and session id
`commands/run.md` names.

## First: the questions that waited

A card parked `needs-user`, with the user there: ask every such question (`AskUserQuestion`, four to a call), add each
answer to its card as one dated line, set the card and those `blocked` by it `--to pending` and run them. Then start this
page. A question the user leaves open stays parked. Headless, or parked by a hands-off run: name the questions in the report.
`close-run.sh --check` below lists the ones still open.

## Before the review: the dry run

First `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/close-run.sh" --check --session "${CLAUDE_SESSION_ID}"`, which reads the index
alone and changes nothing. Exit 1 names what the close below would refuse; fixing it can take a commit, which would make the
review and both gates stale, so fix it now. It also lists the criteria `Not delivered so far:`.

## The whole-range review

Then the **whole-range review**: invoke `/ccm-code:review <start_sha>..HEAD` (Skill
tool; `start_sha` is in `active-run.json`) with `RV-RANGE: <first 12 of HEAD>` in its
arguments and a lens for knowledge duplicated across cards. The review observer records
that marker, and ccm-guard's clause 4 requires the record at the closing HEAD. Required:
per-card passes never substitute, because they cannot see what changed across cards.
With milestones, each already had its milestone review, so this pass looks for what spans
them. ONE pass: a critical/high finding that holds against the code and that a card's own criteria and files cover is
unfinished card work, as are its `[duplication]`/`[convention]` mediums: fix them through the bounded fix loop and re-run
their verify commands. Every other finding waits for § The findings you did not fix. A commit after the review moves
HEAD, so mark a pass over `<reviewed head>..HEAD`, the fix commits only, with the new HEAD; it
checks the fixes, it does not hunt again. **A new critical/high in that mark stops the loop:**
list the open findings with the pass that introduced each and ask the user, per finding: fix it, leave it open, or
revert the fix that caused it (hands-off or headless: name each in the report on its own `Open finding:` line and close
the run as halted). Fixes that keep re-breaking mean the
diagnosis is wrong, not the fix. Standing: agent-graded, because no script reads finding severity across passes.
Skipping this review is the user's call: ask, with what it saves and what stays unreviewed. On their yes record it with
`parts/task-runner/scripts/review-skip.sh --card range-<HEAD12> --reason "<their answer>"`, and the report names it on its
own line, `Skipped: range-<HEAD12> — <why>`. No answer: run the review. With no ccm-code installed it cannot run:
`--exempt no-reviewer-installed`, and the report says that no review of the whole range ran.

## The red-team round

Under `Verify: range`, or with no index and neither `--per-card` nor `--crew`, next run one round of the `code-redteam`
skill over `<start_sha>..HEAD` with its test-teeth lens, the prompt opening `RT-LENS: teeth-<HEAD12>`. A boosted run owes
the full panel here instead (`boost-execution.md`). It comes before the gates because its fixes are commits, which make the
suite receipt and the behavioral-gate verdict stale; mark those commits with the new HEAD as above. A diff of docs and data
files alone needs no round.

## The findings you did not fix

Before the gates, since a fix is a commit, show every finding of the run that is still open: the ones you hold to be wrong,
with the line that contradicts them, the ones outside the cards' files or criteria, and the mediums and lows. One line
each, numbered. Then ask two multi-select questions over the list (past four findings the user types the numbers): which
to fix now, and which to drop; one picked in neither stays on the backlog, and the question says so. Fixing costs a loop <!-- jargon-ok -->
and a fresh mark pass; leaving one costs what the finding says. A picked one goes through the bounded loop. No answer: none is dropped, and each stands in the report on its own
`Open finding:` line. Hands-off: fix nothing more, put them on the backlog and log it. <!-- jargon-ok -->

## Both completion gates

Then run BOTH completion gates, never one alone:
- the full project check suite (catches lint/type/build regressions), run after the run's
  last commit through
  `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/check-receipt.sh" run --name suite -- bash -c '<whole suite>'`.
  The whole suite goes in as ONE argument: unquoted, the shell splits `a && b` and only `a`
  is recorded. It records the pass at this commit so `/ccm-work:finish` can reuse it; a
  commit after it makes the receipt stale. A failed run stays recorded when another command passes: after a mistyped
  first command, run the real suite with `--replaces-failed "<why>"`, which records both. AND
- the **behavioral-gate** on the run's changed files —
  `"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/behavioral-gate.sh" --isolate --changed "<the run's
  touched files>" [--entrypoint <bin>] [--differential 'flag::with::without']
  [--runner '<cmd>::<empty-output-regex>'] [--runner-for <lang> '<cmd>::<empty-output-regex>']`,
  run from the repo root after committing, in background Bash with `timeout: 7200000`:
  a foreground call ends by 10 minutes, a background one by 30 unless told more (CLI
  2.1.285+; from 2.1.288 in `-p`, SDK, CI and cloud only), and neither stop leaves a verdict.
  `--isolate` builds, verifies and removes its own worktree of HEAD, under the repo's
  gitignored `.cc-artifacts/task-runner/iso/`, and never touches
  the live `.env`; do not hand-build a checkout (`git worktree add`, `cd /tmp/…`,
  `cp .env…`, `key:generate`) — that improvisation destroyed a live `.env` once. Without
  `--isolate` the gate refuses to run in a registered run's live tree. The gate resolves a
  runner for py, js/ts, go, php, rust, ruby and java/kotlin on its own; for any other
  language pass `--runner` with the suite command and the output that means it ran
  nothing (`skills/behavioral-gate/references/runners.md`), or the run cannot close. A
  suite that runs only in a container replaces the built-in with `--runner-for <lang>`
  (`--runner` adds, and the failing host runner still decides); the isolated tree is
  `$BG_TREE_REL` from the repo root (so `/app` must mount the repo root), single-quoted
  so the gate expands it, and the suite needs its own `timeout`, because the gate's cap
  kills the `docker exec` client, not the suite inside the container:
  `--runner-for php 'docker exec -w "/app/$BG_TREE_REL" app timeout 1700 vendor/bin/pest::No tests found'`.
  The replacement must still print that language's test count, or a sibling runner's
  (`skills/behavioral-gate/references/runners.md`), or the verdict is `unverifiable-suite`. Under
  `--isolate` the verdict record lands in the live repo's `.cc-artifacts/task-runner/bg`, which
  the Stop hook reads; `--record-dir` overrides it. The repo suite may be a
  static linter that never executes the new code; the behavioral-gate is what proves
  it ran. A green suite alone does not close the run.
- **No runner in the project** — `no-behavioral-coverage` because a changed language
  has no test runner here at all (React files in a repo with no JS runner) is the one
  red verdict with a recorded exit, and taking it is the user's call. Ask: "Add a test runner and
  tests for these files": proves the code runs, a new dev package and more work; "Close without":
  done now, and nothing has executed those files. On "Close without" run
  `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/reduction-record.sh" --kind coverage --id bg-<first 12 chars of HEAD> --reason "<which files, why no runner>"`
  for the HEAD the gate ran on, then close the run below as for a green gate.
  ccm-guard's Stop gate accepts that verdict only with that record for that HEAD. Code
  whose runner exists but has no tests is not this case: write the tests.
- **No suite that can pass** — the project has none, it was red before this run, it rewrites files git sees, or it holds an
  authored test the user chose to keep failing (`crew.md` § Fix loop). That last choice is already the answer; for the others ask the
  same way (make the suite pass first, more work outside the cards / close without a green suite, so nothing shows what the
  run broke), and on "close without" record it for this HEAD,
  `--kind suite --id suite-<first 12 chars of HEAD> --reason "<which, and why>"`.
  The behavioral-gate has no such exit: a red test there is `failing-suite`. Leave the tests that cannot pass, and only
  those, out of the command it runs, with `--runner-for <lang>`, and name each one in the report.
  A suite this run broke is not this case: fix it.
- **No answer to either:** record nothing. The run stays open, and the reply carries the question.

## The close

Then close the run with ONE call, from the repo root, after both gates:
`bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/close-run.sh" --session "${CLAUDE_SESSION_ID}"`. It counts
the cards through `card-status.sh`, runs `coverage-close.sh` and `park-check.sh` on the registered index, checks the
suite receipt (`check-receipt.sh check --name suite`) and the behavioral-gate record for HEAD (or the reduction recorded for either),
and only then writes `.cc-artifacts/task-runner/gate-pass.json` itself (the counts it read from the index, never yours),
renames `active-run.json` to `closed-run.json`, clears this session's phase sentinel and runs `run-cost.sh`. Never
write either file or rename the run file yourself: a hand-written one draws a note, and ccm-guard's Stop gate sends back a pass
close-run.sh did not write. Its exit:
- **1, not closable yet**: no pass is written, one naming HEAD is removed, and a `closed-run.json` is active again. Fix each
  line it prints, then run it again (it re-runs coverage-close and park-check). `index:` — the index is gone, or its card
  table has no numbered row. `status:` — a cell with no status word (`complete`, `merged`, `✅` in an index an older release wrote):
  write the card's true status with the `card-status.sh` call the line names; never copy it into `Not delivered:`.
  `open:` — finish, park or (the user dropped it) skip the card. `unclassified:` — a card parked on no stated reason: make
  its smallest step and run its verify now, then park it with what that showed, or close it. `split-orphan:` — an index
  error to fix. `suite:` or `behavioral gate:` — that gate is not green for HEAD: run it, or fix what it
  reports; a gate `still running` is waited for, never started again. A `suite:` line naming a command that was not the
  suite is replaced with `--replaces-failed`, as above.
- **2**: no registered run, a `closed-run.json` left by another session or an unrelated commit, or the run is another session's or branch's;
  the line says what to do.
- **0, closed**: copy the lines it prints into the closing report as printed. `Cards:` the counts. `Coverage:` checked, or
  not checked and why (no `## Coverage` table, coverage-close's exit 3, or no card index): then say so, and do not
  call coverage a gate for this run. `Not delivered:` each success criterion with no done card (`missing:`), only some
  (`partial:`) or none at all (`uncovered:`); the run still closes. Then each skipped card on its own line, `Skipped: <id> — <why>`,
  closed but not delivered. Each parked card with its reason (group them by reason, task-execution § Hard cards). A
  `Reduced: bg-<HEAD12>` or `Reduced: suite-<HEAD12>` line when that exit was taken. Last, the `Process cost` line, what the run itself cost.

Standing: **gate** for what close-run.sh computes and refuses; with ccm-guard installed,
clause 4 sends back a stop whose gate pass close-run.sh did not write, whose counts differ from the index, or whose
closing report leaves out a `Not delivered:` criterion or a skipped card (**gate**; a line naming them for another reason
also passes). Whether criteria are delivered is not gated: a `missing:` line only has to be named. That this step calls
the script is agent-graded; ccm-guard's check for its `closed_by` closes that gap.

## The report

Then print the completion report: the table (task / status / verify command / evidence), close-run.sh's lines, the
follow-up backlog, and every recorded reduction by id and reason. A backlog item that must wait for a release, a date or a
PR goes on the later list too, which names it at the session start when it is due:
`python3 "${CLAUDE_PLUGIN_ROOT}/parts/later/scripts/later.py" add "<what>" --when "after v2.0" --from "<slug>"` (`--who you` when it is the user's to do). When cards touched UI, the report also carries one Screens table (screen · width · before · after · not observed) per `skills/task-execution/references/ui-walk.md`, whose walk is also the `--evidence` for that no-runner record.
The rename, not a delete: the stop after the report is where ccm-guard's clause 4 reads
the records (reviewer, control, range, disclosure), and it retires `closed-run.json`
when they hold. The review observer and the skip-consent note still treat it as the run,
so a review that block asks for is recorded; every other hook reads only
`active-run.json`, so the run reads as ended at once. Without ccm-guard nothing retires
the closed file, and the next registration deletes it. close-run.sh run again, at the same HEAD or after a later
commit (a fix after a send-back, a retried card), closes the same run again, its records still counting, and
reopens it (`closed-run.json` back to `active-run.json`) when a card is open again.
If either gate is RED, other than a recorded exit, the run is not complete: close-run.sh refuses it, and no done
report is printed. A run may not report complete while any card is neither done, parked nor skipped.

## Handoff

An index with a `Milestone:` line belongs to an overseer program: ask nothing about the branch here. The overseer accepts
the milestone first and asks at its Finish step, so go on with its Accept step. Only the retry offer below still applies.

On any other green completion report, ask one AskUserQuestion, "The run passed. What should happen to the
branch?", offering finish's destinations directly, each with what it does:
"Open a PR (Recommended)" — push the branch and open a pull request, so somebody can review
it before it lands; it waits for that review and for CI;
"Merge locally" — merge into the base branch here, then delete this branch and its worktree;
done at once, no review; "Keep the branch" — leave it open with a note on what is missing;
nothing is lost and nothing ships; "Stop here" — nothing more now,
finish it later with `/ccm-work:finish`. Offer "Merge locally" only where
finish's destination protocol allows it: the base is not the default branch
(ccm-work's `branch-completion` skill, "The default branch is PR-only"); when
you cannot tell, leave it out and say why. On a destination, invoke
`/ccm-work:finish --to <pr|merge|keep>` (Skill tool): it skips only its own
destination question, still runs every check, stops on a red suite, a critical
finding or a confirmed secret, and asks again when the pick is not allowed there.
Discard is never offered here; it stays behind `/ccm-work:finish`
without `--to`. Standing: agent-graded. If tasks were parked, offer instead:
"Retry parked tasks now" (a fresh attempt at each; then this page again from the top, its close-run.sh call included) / "Stop here"
(the parked list stays as it is) — one offer, not both. A card parked `needs-user` is retried only with its answer. Headless: print the
exact next command.

In a hands-off run this branch-finish question is exempt from take-Recommended: it always resolves to "Stop here",
whichever option is labeled Recommended (never auto-run a branch merge or PR). The "Retry parked tasks now" offer follows
`boost-execution.md`'s one auto-retry on forward progress.
