# Changelog

All notable changes to the `candor` plugin.

## 0.19.0 — 2026-12-22

- **Short replies keep whole sentences.** `full` and `ultra` no longer drop articles, abbreviate nouns or use arrows; every level is written in whole sentences, and a stricter level says fewer things. Budgets, report shape and the `wenyan` levels are unchanged. Findings read `path:line — problem — impact`. Standing: recorded; the reader rows are pinned by `mode-hook.test.sh`.
- The first-edit reminder asks for one test run of what changed and one full suite at the end, and says to list other work instead of doing it. A worker on one part of a larger run is told to test its own change and leave the full suite to its caller. Standing: recorded.

## 0.18.12 — 2026-12-19

- **The terse budget line no longer rides task notifications and hand-backs.** A prompt that is only a harness event (a task notification, a subagent hand-back, a CI or loop event) gets no budget line, and its text cannot switch the level; text you type after one keeps the line, and only that text is read for a switch. So a switch typed after a long host reminder (linked sessions, a worktree note) now takes, where the reminder used to fill the 400 characters the switch check reads, and a hand-back you paste under your own first line leaves the prompt yours. The level stays in context from your last prompt and is restated after a compaction. One session sample carried the line on 3,176 notification turns. Reverses 0.18.11's choice. Standing: gate — `scripts/__tests__/mode-hook.test.sh`, the relay and frame cases.
- **A worker waiting on its own background job holds the Stop gate for 180 minutes at most.** A worker that started a dev server and ended its turn could mute the no-gate-pass block for as long as its note stayed in the transcript tail; a compact summary quoting that note held it too. Standing: gate — `scripts/__tests__/gate.test.sh`, in-flight neighbour cases.
- **Lines meant for you reach you.** The other-branch note, what a run still owes after a pause or question turn or under `TASK_RUNNER_STOP_GATE=warn`, and the report of a clause set to `warn` (`CC_CANDOR_GATE`, `CC_EVIDENCE_GATE`, `CC_COVERAGE_GATE`) went to stderr on a passing stop, which no one sees. They are now the stop's on-screen line; the other-branch note also joins another clause's block line, and neither it nor a warn clause's report goes to stderr any more. The other-branch note shows once per session context and branch until a run registers again, not on every stop. Standing: gate — `scripts/__tests__/gate.test.sh` (aside, owner, branch, the once-per-branch note and the three warn cases), `scripts/smoke/evidence-gate-hook-tests.sh` (two warn cases), `scripts/smoke/completion-gate-hook-tests.sh` (other-branch case).
- `gate.test.sh` runs to the end inside a Claude Code session: its race shims called Claude Code's `rm` stand-in, which called the shim back forever. No change to the hooks.
- **Pushback stays seen after a skill loads.** The reversal check (clause 2) took any user line with text as your last prompt, so a skill body, a bare slash command or other text the host writes after "are you sure?" hid the pushback, and a turn that took its answer back without re-checking anything ended. It now reads your last prompt by the marketplace's shared rule (`templates/blocks/human-prompt.md`); a tool call or a task notification since that prompt still counts as the re-check. By that rule a slash command you type with arguments is your prompt, read as its arguments, and so is a message you type that opens with markup (`<Hero> is wrong`); only the host's own openings are not. A slash command counts only when the message opens with its tags, so one inside a relayed prompt or a compaction summary is not yours (held by command-guard's `destructive-guard.test.sh` on the shared copy). Standing: gate — `scripts/__tests__/gate.test.sh`, the skill-expansion case, its task-notification twin and the slash-command case.
- **A pause after IDE context still ends the stop.** The check that lets a turn answering a pause or a question end without being sent back for the run read your last prompt through its own list, so an entry holding only IDE context (or a relayed message) after "pause the tasks" read as a new prompt and the turn was sent back. It now reads your last prompt by the marketplace's shared rule (`templates/blocks/human-prompt.md`), the one the closing-report check already used; a slash command's arguments count as that prompt. A coordinator's relayed message (`<hc from=…>`) is the newer prompt too, read as the text typed after its frame, else its own text: a relayed "continue" after your pause is sent back, a question typed after a relay is answered and ends. Standing: gate — `scripts/__tests__/gate.test.sh`, the aside cases for IDE context, the two relays and a slash command's question; the pasted rule is held byte-for-byte to the shared one by `scripts/validate.sh`.

## 0.18.11 — 2026-12-18

- **The Stop gate no longer sends a turn back while a dispatched agent is waiting on its own background job;** it holds until that agent's hand-back. Replay of real transcript tails: 7 of 10 blocks now let the stop end. Standing: gate — `scripts/__tests__/gate.test.sh`.
- **No candor message tells the model to delete a task-runner run file.** The other-branch note and the no-gate-pass block point to `register-run.sh`, and the other-branch note stays out of other clauses' block reasons. A pause or question turn prints one line about what the run owes.
- **The terse budget line is no longer added to a coordinator relay (`<hc from=…>…</hc>`) with nothing typed after it;** task notifications, hand-backs and your own text after a relay keep it. Standing: gate — `scripts/__tests__/mode-hook.test.sh`.

## 0.18.10 — 2026-12-18

- **The avert note judges only what a Write adds.** A whole-file Write re-sends every line the file already held, so a CHANGELOG rewritten with an old "…since it is trademarked" bullet drew "this file adds a hedge the user never raised" (harvest 2026-12-18; it fired again on this very fix, writing avert.sh, whose own pattern list holds "look-alike"). For a Write over an existing file (under 2 MB, a relative path read from `cwd`), only lines the file does not already hold are judged (one linear pass, any encoding: a 60,000-line Latin-1 file costs about 20 ms); a new file, an Edit and a Bash write are judged as before. A hedge rephrased on an existing line is a new line and still noted. Standing: gate — `scripts/__tests__/avert-hook.test.sh` 40–43 (the hook as it stood fails 40 and 43).

## 0.18.9 — 2026-12-18

- **A location the transcript showed is not called invented.** The citation check (clause 1) sent a turn back when it cited a host and port the user had typed (`demo.makeme.click:8080`), a path a tool printed or a background agent's report named (a harvest quoting another repository), or a file a tool opened outside the search (a vendor file seven levels deep). A citation the search does not find is now looked up in the files the transcript tail's tools opened, where its line count is still checked, and then, matched as a whole word, in what the tail showed: tool results and user turns, never the assistant's own text or the echo an Edit or Write result prints of it, so repeating an invented path still blocks. Missed: a citation the assistant wrote to a file and then printed back with a read. The text extraction is the one the quote check (clause 6) already used, run once per stop under the same 2-second budget. Found in 5 of 12 product sessions mined on 2026-12-18. Standing: gate — `scripts/__tests__/gate.test.sh`, nine cases, and `gate-pins.test.sh` for the budget.

## 0.18.8 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_LOCKFILE_GATE` and `CC_PREAMBLE` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. `CC_AVERT` and the gate levels (`CC_CANDOR_GATE`, `CC_EVIDENCE_GATE`, `CC_COVERAGE_GATE`, `TASK_RUNNER_STOP_GATE`) are read as before: there only `off` is off. So is `CC_TERSE`, where any word that names no level already was. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.18.7 — 2026-12-10

- `hooks/gate.sh`: a comment named task-runner's range question, which task-runner 0.69.0 removed (range is its default). Comment only; behaviour unchanged.

## 0.18.6 — 2026-12-10

- **Pushback typed in an IDE is judged.** Clause 2 (a reversal after bare pushback) takes a path in the user's message as evidence, and an IDE opens each prompt with the open file's path, so it never ran there. The context (`<ide_opened_file>`, and `<ide_selection>` with the lines highlighted) is now dropped before the test, as clause 4 already did. Standing: gate — 3 `gate.test.sh` cases.

## 0.18.5 — 2026-12-10

- **A prompt that also edits a React hook can switch the terse level.** `mode.sh` took any "fix … hook" or "write … plugin" for a prompt about this machinery and ignored a switch asked for with it ("turn on terse mode, then fix the React hook"). The switch now counts when a clause of its own asks for it and the prompt's opening holds no Claude Code word (`hooks.json`, `plugin.json`, `.claude/hooks`, marketplace, "Claude Code", "plugin hook", "stop hook", candor, or an event name such as PreToolUse). The noun must also start a word, so a webhook or a subcommand no longer counts. "Fix the hook that turns terse mode on" still switches nothing, and a skill or command edit still blocks any switch. Standing: gate — 67 `mode-hook.test.sh` cases, 19 of them failing on 0.18.4. Residual: a clause ends at punctuation only, so "fix the React hook and turn on terse mode" still switches nothing.

## 0.18.4 — 2026-12-10

- **Clause 4 sends back a gate pass task-runner's `close-run.sh` did not write.** A `gate-pass.json` at HEAD with no `"closed_by":"close-run.sh"` owes "a gate pass from close-run.sh": nothing checked the suite receipt, park-check or coverage-close for it. The field is no secret: a pass typed with it passes (task-runner 0.68.13's rv-consent.sh notes the write). It holds only a run task-runner's `register-run.sh` marked `"closer":"close-run.sh"` (0.68.13): a run of an older task-runner, or one registered before the upgrade, closes by 0.18.3's rules, with its typed pass, its done and parked counts as typed, and an id named in any of the last 200 lines of assistant text. Standing: gate — `gate.test.sh` and the repo's `scripts/smoke/completion-gate-hook-tests.sh`, a case on each side. Harness fixtures that typed a pass now carry the field; their assertions are unchanged.
- **A closed run whose HEAD moved on keeps its file.** `closed-run.json` was removed at the first stop after a later commit, so a turn that retried a parked card, or fixed what a send-back named, and stopped to wait for the new commit's gate left close-run.sh nothing to close. On a marked run, on its own branch, with its history in HEAD's, the file now stays, and the stop still passes; task-runner's next registration removes it. Elsewhere it is removed, as before. Standing: gate — 3 `gate.test.sh` cases.
- **Each success criterion close-run.sh found undelivered must be named under `Not delivered:`.** `gate-pass.json`'s `not_delivered` (coverage-close's `missing:`, `partial:` and `uncovered:` lines) is checked against the closing report: each criterion at or after a line holding `Not delivered:` (`**Not delivered**:` and a `## Not delivered` heading too), compared lowercased with `*` and backticks dropped. A report the hook cannot read is said, not passed in silence. Standing: gate — `gate.test.sh` cases (named, left out, no heading, named only above it, each heading form), and an end-to-end smoke case.
- **`cards_done` and `cards_parked` are held to the index too.** 0.18.3 compared `cards_total` and `cards_skipped` with the card table; done and parked were not, and they set how many controls and reviews were owed. On a marked run, while every row's id is digits, both must equal the table's `done` and `parked` rows, and the note names them: "the index has 1 skipped of 3 cards (1 done, 1 parked)". Standing: gate — a `gate.test.sh` case, red on 0.18.3.
- **A status word is read whole, as task-runner reads it.** `skipped-later` counted as a skipped card here (any non-letter after the word) and as no status word in task-runner. The word must now be whole, then nothing, a space, `(` or `:`, from a copied list taskmaster's `index-grammar.test.sh` compares with card-status.sh's. Standing: gate — `index-grammar.test.sh` skipped-later cases, red on 0.18.3.
- **Recorded ids are read from the closing report only.** An rv-skip, reduction or nc- id said anywhere in the last 200 lines of assistant text counted as disclosed at the close. On a marked run it must now be in the closing report: the turn's final message, any stop a hook sent back this turn, as skipped cards have been since 0.18.3, and the message before an `AskUserQuestion`, since task-runner's run.md step 5 asks one after the report and the final message is then the reply to its answer. Skipped cards and `Not delivered:` criteria are read there too. A mid-run question whose text names an id counts as well (recorded). Standing: gate — `gate-pins.test.sh`: the final message counts however much text came before it, an earlier message of the turn and one before the last prompt do not; `gate.test.sh`: four question cases.
- **A prompt typed in an IDE starts the turn.** Its first text block is IDE context (`<ide_opened_file>…`), so the joined text opened with `<` and the prompt was no human turn: the turn reached back to an earlier prompt and an earlier turn's send-back counted toward the closing report. Leading IDE context is dropped before the prompt is judged, in its own block or the prompt's, as task-runner 0.68.12's drift.sh does; an entry of IDE context alone is still no prompt. A pause typed there now lets the stop end too. Standing: gate — 4 `gate.test.sh` cases, 3 red on 0.18.3.
- **The marker lock is broken by a rename.** A stale lock was removed with `rm`, so two gates that both saw it stale could both go on, the second removing the first's live lock. The lock now holds a token, a stale one is renamed aside (one waiter wins), one found fresh after the rename is linked back, and a gate removes only a lock holding its own token, as task-runner 0.68.12's check-receipt.sh does. Not closed: a third gate that takes the lock between the rename and the link back runs beside the one whose lock was moved. Standing: gate — a `gate.test.sh` case whose `mv`/`rm` shim swaps another session's lock in just before the break, red on 0.18.3.
- **Docs.** The README's clause-4 row names close-run.sh, the four counts, `not_delivered` and the closing-report read; the hook's Misses names a pass typed with `closed_by` and an id or criterion the report holds for another reason.

## 0.18.3 — 2026-12-08

- **Clause 4 asks the report to name a hand-written `nc-skip` (the user's pick).** An `nc-skip-<card>.json` counts as a card's negative control. `negative-control.sh --skip` also files the reduction `coverage-nc-<card>`, which the report must name, but a record written by hand filed none, so that skip owed no word. The record's own id, `nc-<card>`, is now on the list the closing report must name, beside each `rv-skip-` id. An exemption (`rv-exempt-`) still owes nothing. Standing: gate — two cases in `scripts/smoke/completion-gate-hook-tests.sh`; the one where the report leaves it out fails on 0.18.2.
- **A recorded id counts as named only as a whole token.** Before, the check was a `grep -F` substring match, so `nc-070` named `nc-07` and a date like `2026-12-03` named review skip `03`. Now the id, or the name of its record (`rv-skip-03.json`, `coverage-bg-<HEAD12>`, `nc-pass-07`), must stand alone, with no letter, digit, `_`, `-` or inner `.` against it. A `bg-` or `range-` id also takes the full sha, and an id of digits also matches with its leading zeros cut on a line that says skip (`rv-skip-3` is named by `Skipped: review of 03`), as a skipped card does; a bare `3` elsewhere does not name it. The text read is the last 200 lines of assistant text plus the payload's final message, which may not have reached the transcript yet, and a malformed transcript line no longer drops the text after it. Standing: gate — 11 `gate.test.sh` cases. 4 fail on 0.18.2: `nc-070`, the date, the payload's message, and an id left out after a malformed line, which 0.18.2 let pass unread. Residual: `card-03` does not name review skip `03`.
- **A skipped card must be named in the closing report.** The skip-line check read the last 200 lines of every assistant message, so a mid-run `Skipped: 03 — …` still counted at the close. It now reads the closing report: the turn's final message (the payload's `last_assistant_message`, else the last assistant text in the transcript tail), plus each earlier stop of this turn that a Stop hook sent back. So a reply naming only the card the send-back asked for does not unname the others, which left `closed-run.json` unretired at that HEAD. A malformed transcript line no longer drops the check. On that line, a date, a version or a `file:line` holding the number (`2026-12-03`, `1.03`, `src/export.ts:3`) no longer names the card; `card-03` and `tasks/03-export.md` still do. Leading zeros are now cut as text: `$((10#id))` wrapped for an id of 19 or more digits, so such a card could never be named. Standing: gate — 11 `gate.test.sh` cases. 6 fail on 0.18.2: mid-turn, file:line, version, a 22-digit id, a malformed line, and a send-back from a turn before the last human prompt. The others are controls: the payload message, `card-03`, `tasks/03-export.md`, a neighbouring long id, and a reply after a send-back. An existing send-back case now also asserts the one-line form the block prints (it passes on both versions). Residuals, recorded: another number on a skip line, written for another reason (`Skipped: 05 — superseded by 03`), still counts as naming 03. A report printed before a later tool call (run.md's `run-cost.sh` line) is not the final message, so that stop is sent back once; the reply then counts with it.
- **The counts must be whole numbers, none negative, and `cards_total` must equal the index's card rows.** Before, only `cards_skipped` had to be ≥ 0. A negative `cards_done` added up and turned the per-card control and review checks off (`nc_count -lt -1` is false), and so did `3.0`, which jq 1.7+ prints as written and `[ -lt ]` cannot read; `cards_done` is now read through `floor`. Fractional counts passed, and `cards_total` was never compared with the card table. It now is, while every row's id is digits (taskmaster's grammar); a table holding another id leaves it unchecked. The block prints each count as written, so a null or a string shows as itself (`skipped=null`, `parked="1"`, which read as `skipped=0` and `parked=1`). It also names the table's size: "the index has 1 skipped of 3 cards". Standing: gate — 8 `gate.test.sh` cases. 5 fail on 0.18.2: negative, fractional, `3.0`, a total below the table, and null shown as written. The `02a` case fails when the digit-id guard is removed. Two fixtures whose one-row table sat beside `cards_total` 3 now carry three rows; their assertions are unchanged.
- **A jq older than 1.5 says clause 4 is not checked.** The counts were read with `--argjson` (jq 1.5+), and other reads use `inputs` and `try`. Under an older jq each read failed, the verdict came back empty, and the run closed with nothing said. A probe now prints "This jq has no --argjson or inputs (jq 1.5+), so the task-runner run is not checked." It needs no regex, so a jq built without Oniguruma still checks the run; the in-flight count's `test` has its own fallback there. The counts no longer use `--argjson`, and an empty verdict reads as malformed. Standing: gate — a `gate.test.sh` case with a jq shim that refuses `--argjson` (fails on 0.18.2), a control, and a shim that fails only the counts read, which now reads malformed.
- **busybox find's whole seconds.** Every clause-4 record count used `find … -newer <registration>`. busybox reads `-newer` to the whole second, so a record written in the registration's own second went uncounted and the stop blocked. The nudge sweep (`find ! -newer … -delete`) removed another session's nudge written in that second. Both go through `newer()` now; under bash 5 that is `-nt`, to the sub-second. Standing: gate where busybox and bash 5 are present — two `gate.test.sh` cases put busybox's find first on PATH. Both fail on 0.18.2 and pass on 0.18.3 in Alpine (busybox 1.37, bash 5.2.37, in a throwaway container). On an Ubuntu host (busybox 1.37, bash 5.3) the count case fails on 0.18.2; the sweep case skips there, since Ubuntu's busybox has no `-delete` and so the old sweep deleted nothing. Under bash 3.2 `-nt` reads whole seconds too, so the residual stays with busybox there, and both cases skip.
- **Docs.** The README's clause-4 row now says what the gate reads. The count rule holds while the index has a card table. A card is named by its number on a skip line in the final message. The one-line `Skipped: <id> — <why>` form is task-runner's advice, and nothing checks it. The hook's `Misses` header names the skip-line and report-order residuals. Two corrections to 0.18.0's entry. It filed "one line per card (`Skipped: 03 — <why>`)" under Standing: gate, but the gate reads only the number on a line that says skip. It said taskmaster 0.68.0's index lint names a marker written another way. The lint names a marker-like line in another case, indented or bulleted, with its colon. It does not name a bold `**Verify:** range` or a colon-less `Verify range`, and clause 4 reads either as no marker. Harness only: a two-object `nc-pass` case pins the "exactly one object" read, and two change-narrating comments were cut.

## 0.18.2 — 2026-12-08

- **Clause 4's two remaining `-nt` tests order files within one second under bash 3.2.** A coverage reduction counted only when `-nt` called it newer than the run's registration (`active-run.json`), and a repeated run block was bounded only by a nudge `-nt` called newer than it. bash 3.2 (macOS `/bin/bash`) reads `-nt` to the whole second, so a reduction or nudge written in the registration's own second did not count: the stop blocked though the reduction was recorded, or blocked again where it should only have printed. Both go through a `newer` helper, as task-runner 0.68.5's `scope.sh` does: `-nt`, then `find -L a -prune -newer b` only when neither `-nt` direction holds (one whole second under bash 3.2). Neither says "newer" wrongly, so under bash 5 the answer is `-nt`'s. Standing: recorded for bash 3.2 — four `gate.test.sh` cases pin the two files into one second with python3 `os.utime`; the two written-after cases fail under bash 3.2 on 0.18.1 and pass on 0.18.2 (bash 3.2 with GNU find, Linux container), the two written-before cases pass on both, and no CI job runs bash 3.2 yet. Under bash 5 all four pass on both versions.
- **Clause 8 no longer makes GNU grep warn on stderr.** The members of a directory the turn named were escaped for an ERE with `/` among the escaped characters, so the pattern held `\/`, and GNU grep 3.12 prints `grep: warning: stray \ before /` for it, from a Stop hook. `/` is literal in an ERE and is no longer escaped, so the verdict is unchanged. Standing: recorded — `gate.test.sh`'s four clause-8 cases, which hold stderr empty, fail on 0.18.1 with GNU grep 3.12 and pass on 0.18.2 (Alpine's package, both bashes); CI's runner passes them on both versions. Which earlier grep releases warn was not checked.
- **0.18.1's entry corrected.** It said bash 5 writes no status line for a killed job and that nothing changes under bash 5. bash 5 writes none for a job SIGTERM killed, but does for one KILL, SEGV or ABRT killed, so `wait`'s `2>/dev/null` also drops bash 5's line for a jq killed that way; the verdict is the same, and jq's own stderr was already discarded. Its standing is `recorded`, not `gate`: no CI job runs bash 3.2.

## 0.18.1 — 2026-12-08

- **Clause 6 leaves no `Terminated` line on stderr under bash 3.2.** macOS `/bin/bash` (3.2.57) writes a status line on stderr for a background job a signal killed; bash 5 in a script writes none for a job SIGTERM killed. When a `quote:` was in neither the cited file nor its HEAD copy, the transcript search killed its watchdog once jq finished, or jq at its 2 s budget, so the hook's stderr carried `gate.sh: line 883: <pid> Terminated ( sleep … )`. The watchdog is now disowned, and the wait for jq discards its stderr, where bash 3.2 reports jq's death. The verdict was never affected. Under bash 5 the one change is a residual: `wait`'s `2>/dev/null` also drops bash 5's line for a jq that KILL, SEGV or ABRT killed (it writes none for SIGTERM); the verdict is the same, and jq's own stderr was already discarded. Standing: recorded for bash 3.2 — `gate.test.sh` (11 cases) and `gate-pins.test.sh` (3), which hold stderr empty, fail under bash 3.2 on 0.18.0 and pass on 0.18.1 (bash 3.2, Linux container), and no CI job runs bash 3.2 yet; CI runs them under bash 5, where they pass on both.

## 0.18.0 — 2026-12-07

- **Clause 4 reads the index markers by taskmaster's grammar.** `Verify: range` and the `Ultra:`/`Goal:` boost are read only from the lines above the index's first table, exact from their first character (`task-cards/references/index-grammar.md`). Before, any line in any case counted: a lowercase `goal: true` owed the red-team panel here while overseer read no boost, and a `Verify: range` under the card table switched off the per-card checks. An index that writes a marker any other way now owes the per-card checks and no panel; taskmaster 0.68.0's index lint names such a line on a Write or Edit (a Bash write is not linted). Standing: gate — `gate.test.sh` (5 cases, 4 failing on 0.17.4); taskmaster's `index-grammar.test.sh` checks candor and overseer read one index alike.
- **Clause 4 counts a `skipped` card closed and holds the report to naming it (taskmaster's index grammar, the user's pick).** `gate-pass.json` takes an optional `cards_skipped`; done + parked + skipped must equal the total, an absent `cards_skipped` reads 0, a non-number or a negative one is malformed, and while the index has a card table `cards_skipped` must equal its skipped rows (the message names their count). Its remedy reads "Finish or park every card (a card the user dropped is skipped)". Each card row whose status opens `skipped` (read from the index's card table as task-runner's `card-status.sh` reads it, CRLF and a header with no closing pipe included) is an id the closing report must name, as a recorded skip already was. Before, a run with a skipped card could not close without miscounting it as done or parked. The report names the card when a line holding "skip" (any case) carries its number as a token, leading zeros dropped, one line per card (`Skipped: 03 — <why>`): "Skipped: card 3" names index card `03`, a date holding `03` does not. Standing: gate — `gate.test.sh` (12 cases); taskmaster's `index-grammar.test.sh` drives it with the shared fixture. Misses: a "skip" line holding the number for another reason passes.
- **Range wording: once per run, not per milestone.** The block owing the teeth lens said the run "verifies per milestone"; it verifies the whole range once instead of per card, as taskmaster's and overseer's docs say. `Verify: range` is written by an overseer brief or by task-runner's own range question, not only by overseer.

## 0.17.4 — 2026-12-07

- **Docs only (PR #337's reviews).** The 0.17.3 skew note named a multi-line Verify and task-runner 0.66.0–0.67.0 only. The string builder dates from task-runner 0.19.0 and broke on a tab or control character in Verify and on a quote or backslash in the target too. The README line on an unreadable record names its standing. No behaviour change.

## 0.17.3 — 2026-12-07

- **Clause 4's block names an unreadable `nc-pass` record.** Since 0.17.2 a record that is not one JSON object owes `nc-<card>` in the closing report, but the block described only a control that "went red with no runner signature". It now adds "or whose record is unreadable", and the README says so. Standing: gate — `gate.test.sh` (1 case, fails on 0.17.2).
- **Version skew with task-runner 0.19.0–0.67.0.** Those versions built the `nc-pass` record by string, escaping only `\` and `"` in Verify and nothing in the target, so a Verify holding a newline, tab or other control character, or a target holding a quote or backslash, wrote a record jq cannot parse. With candor 0.17.2+ installed before task-runner 0.67.1, that record reads as `unknown` and the report must name `nc-<card>` even when the control went red by assertion. Update task-runner to 0.67.1 or later, or name the card. Recorded.

## 0.17.2 — 2026-12-06

- **Clause 4: an `nc-pass` record jq cannot parse must be named in the report.** The signature was read with `jq -r '.signature // empty'`, so a record that is not JSON read as having no signature and owed nothing; task-runner 0.66.0 and 0.67.0 wrote such a record for a Verify holding a newline, and its `unknown` control went unnamed. A record that is not exactly one JSON object, an empty file included, now reads as `unknown` and adds `nc-<card>` to the ids the closing report must name. Standing: gate — `gate.test.sh` (1 case, fails on 0.17.1).

## 0.17.1 — 2026-12-06

- **Clause 4: a behavioral-gate record naming no verdict blocks.** An empty or absent `.verdict` in `bg-<HEAD>.json` (`{}`, or a file that is not JSON) was read as a pass. `behavioral-gate.sh` writes a verdict on every exit, so the gate now asks for it to be run against HEAD. Standing: gate — `gate.test.sh` (3 cases, fail on 0.17.0).
- **Clause 4: the negative-control command it prints runs.** The block named `negative-control.sh --record-dir … --card <id>` without `--verify` and `--target`, which the script requires (exit 3). It names all four now, and the skip form its record dir and card. Standing: gate — `gate.test.sh` reads the required flags from the script (fails on 0.17.0).
- **Clause 4: a milestone review skip is not a card's review.** `rv-skip-milestone-<n>.json` counted toward the per-card reviewer count; `milestone-` ids are now left out beside `range-`. Standing: gate — `gate.test.sh` (1 case, fails on 0.17.0). Misses: a card whose own id starts `milestone-`.
- **Clause 4: a negative control with an unknown red signature must be named in the report.** An `nc-pass` record marked `"signature":"unknown"` (task-runner 0.66.0+) adds `nc-<card>` to the ids the closing report must name, as a skip does. A record without the field owes nothing. Standing: gate — `gate.test.sh` (1 case fails on 0.17.0, 1 named-report pair).
- The comment above `BG_PID_TTL_MIN` says again that it applies to task-runner before 0.48.0 only. No behaviour change; `gate-pins.test.sh` already pins the value.

## 0.17.0 — 2026-12-02

- **The hedge guard notes by default instead of asking.** `hooks/avert.sh` now shows the user a `systemMessage` and gives the model the same text as context, once per term per session, and the call runs. `CC_AVERT=on` (or the `cc_avert` option set to `on`) restores the permission question, which is a deny under `-p`. The option's default moves from `on` to `notify`. Why: a hedge in local text loses nothing git cannot restore, and on 2026-12-02 an unattended build stalled on the question when it wrote a font's licence file. Standing: gate — `avert-hook.test.sh` runs its ask cases under `CC_AVERT=on`, and case 15 pins the default note.

## 0.16.0 — 2026-11-23

- **Clause 7 (Unity look-before-done) removed.** The Stop gate no longer sends back Unity scene, prefab or `Assets/` script work called done without a capture and a console read. `CC_UNITY_VISUAL_GATE` and the `cc_unity_visual_gate` option are gone; setting it now does nothing. The gate has seven clauses, numbered as before (1–6, 8). The SubagentStart preamble no longer lists `asset-forge:art-reviewer`, a removed agent. Standing: gate — `gate.test.sh` drops the 22 clause-7 cases; 284 pass.

## 0.15.1 — 2026-11-23

- **A subagent with no browser tool is told what to do instead.** The SubagentStart preamble adds one sentence after move (5): prove what your own tools reach and name the browser check as untested for your caller. No marketplace agent holds a browser tool. The UserPromptSubmit text is byte-identical. Standing: gate (`preamble-hook.test.sh` arms 39-40).

## 0.15.0 — 2026-11-21

- **Clause 8, coverage overclaim.** `hooks/gate.sh` sends back a final message (Stop, or a subagent's hand-back on SubagentStop) that claims it read or reviewed every file of a set it names, when no tool input of the turn names one of those files or a directory of it. The block lists up to 5 unopened files. Saying what was not read ("not read: <path>", "skipped", "only read") passes. A named directory stands for its tracked files, and the clause stands down above 40. Why: in OverclaimBench (arXiv 2609.20812) agents skipped files they were asked to review in 67.9% of runs, and 52.8% of the incomplete runs claimed a complete review. `CC_COVERAGE_GATE=off|warn`. Standing: gate; `gate.test.sh` 14 new cases. Misses: a claim that names no paths, a file a tool touched but did not read in full, reads older than the transcript tail.

## 0.14.2 — 2026-11-17

- **`hooks/preamble.sh` ignores desktop-app events.** A `<ci-monitor-event>` (Auto-fix's CI report), a `<side-sessions-event>` or a bare `<cross-session-message>` prompt is now a harness frame in the shared prompt-shape block, so it no longer draws this hook's prompt-time reminder. Standing: gate for the block's byte-identity (`validate.sh`); the frame case is exercised in ask-ledger's `ledger-hook.test.sh` 17a–17b.

## 0.14.1 — 2026-11-17

- **Clause 4 waits for a background check, not only a background agent.** The host lists a background Bash job as `type: "shell"` (probed on CLI 2.1.325), and a worker that ends its turn while its own suite runs leaves only that shell listed. Clause 4 counted only `subagent` and `teammate`, so it blocked "waiting for the worker" stops. A running shell now counts when its command or description names a check (test, suite, phpunit, pest, phpstan, lint…); a dev server or a sleep still does not. In one reviewed run, 7 of 13 "no recorded gate pass" blocks came while a worker's or the orchestrator's suite was running.
- **Clause 3 ignores writes to plugin run state.** A task-runner scope file written after the last run (`printf … > .claude/task-runner/scope-18.json`, or a heredoc into `.cc-artifacts/`) counted as an edit with nothing run after it, so a reply saying the work items were done and committed was sent back 4 times in one run. Such a write is now neither the edit nor the run; a source write chained to it still arms the clause.
- **Clause 1 does not call a plugin file invented.** A basename found only in the installed plugins (`$CLAUDE_CONFIG_DIR/plugins`, default `~/.claude/plugins`) counts as real but is not line-checked, like one under `node_modules/`. Four citations of plugin agents and commands were blocked as fabricated.
- Standing: gate (`gate.test.sh`, 9 new cases; the 4 that pass a stop fail against 0.14.0).

## 0.14.0 — 2026-11-16

- **The hint-line badge module is gone; candor ships no mod.** `hooks/badge.ts`, its `cc-kit.ts`, `tests/badge.test.ts`, the `modules` entry and the `cc_terse_badge` / `CC_TERSE_BADGE` option were removed. Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`, CLI 2.1.323+) refuses to start while an installed mod checks tool calls, and the badge hooked every main-loop Bash call to refresh. The same `[TERSE:LEVEL]` badge stays available as a `statusLine` command, `scripts/statusline.sh` (or `.ps1`), which you wire in yourself. Standing: the `.sh` badge stays `gate` (`level-sources.test.sh`).

## 0.13.0 — 2026-11-14

- **Clause 4 reads the task-runner run in `.cc-artifacts/task-runner/`, else in `.claude/task-runner/`**, where task-runner wrote it before 2026-11-14. The old dir counts only while the new one does not exist (task-runner copies it over once), and every path the block text names is the dir the run was read from.
- **The one-block-per-HEAD nudge moved into candor's own state dir**, beside `last` and `blocked` (was `.claude/task-runner/gate-nudge*`), so the gate never writes a run's old dir nor creates its new one. Old nudges are not read: a run blocked once at this HEAD before the upgrade can be blocked once more.
- **The gate's state with no plugin data dir moves to `.cc-artifacts/candor/`** (was `.claude/candor/`), through the shared plugin-state block in `hooks/gate.sh`. Markers start fresh. `~/.claude/terse-mode` does not move.
- `hooks/cc-kit.ts`, the shared mod kit, reads `.cc-artifacts/cc-phase/` and `.cc-artifacts/task-runner/active-run.json` first, then the `.claude/` paths.
- Standing: gate (`gate.test.sh` "legacy run" cases: an old-only run is read and named, the nudge lands in `.cc-artifacts/candor/`, the old dir stays byte-identical, a stale old run stops counting once the new dir exists; `gate-pins.test.sh`; the marketplace repository's `scripts/smoke/evidence-gate-hook-tests.sh`).

## 0.12.8 — 2026-11-12

- **The preamble skip list follows the analyzer agent's new name.** `preamble.sh` skips `code-review:analyzer-expert` (read-only), which replaces the five `toolchain-experts` agents.

## 0.12.7 — 2026-11-12

- **Clause 4 holds only the session that registered the run.** The run file was repo-wide and named no session, so a second session in the same repo was sent back once per HEAD by a task-runner run it never registered, its block text said "Not running this task list? … delete .claude/task-runner/active-run.json" (so it could delete a live run), and its clean stop could retire the first session's `closed-run.json`. task-runner 0.56.0's `register-run.sh` now writes `session_id`; when the run names one and the Stop payload's `session_id` is another, the clause returns before it holds, prints, or retires anything. A run file naming no session (an older task-runner), or a payload with no `session_id`, is held as before. The owner is read in the existing malformed-check `jq` call, so a stop pays no extra fork. Pinned by nine `scripts/__tests__/gate.test.sh` owner cases; the four non-owner ones are red on 0.12.6. Standing: gate. **Residual, recorded:** a session that carries on another session's run without re-registering it (`/task-runner:run` on that index moves the owner) is not held, and the other run-record readers (`rv-observe.sh`, `spawn-cap.sh`, `scope.sh`) still act on every session. An orphaned `closed-run.json` whose owner session is gone is no longer retired by another session's stop once HEAD moves past its gate pass; it stays until the next fresh registration, keeping task-runner's `rv-consent.sh` armed in the repo.

## 0.12.6 — 2026-11-12

- **The shared mod kit reads only this session's phase sentinel.** `hooks/cc-kit.ts` `liveSentinel` reads `.claude/cc-phase/<session>.json` (taskmaster 0.56.0) through the new `phaseFile`. A sentinel naming no session, or another session's, no longer counts. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.12.5 — 2026-11-10

- **Two sessions in one repo no longer spend each other's Stop-gate bounds.** The which-clause record (`blocked`) and the loop bound (`last`) were one per repo, and clause 4's one-block-per-HEAD nudge (`.claude/task-runner/gate-nudge`) too. So session B's continuation could skip the clause that blocked session A, B's block of a clause erased A's loop bound, and whichever session stopped first spent the other's one block at a HEAD. Each marker line now starts with the session's key (a checksum of the payload's `transcript_path`, else `session_id`), and the nudge is one file per session (`gate-nudge-<key>`; a payload with neither field keeps the old name). A nudge older than the run's registration is swept when another session blocks. Pinned by ten `scripts/__tests__/gate.test.sh` session cases on payloads that differ only in `transcript_path` and `session_id`; nine are red on 0.12.4. Standing: gate.
- **Two sessions stopping at the same moment no longer drop each other's marker line.** `last` and `blocked` were rewritten read-modify-write with no lock, so the slower writer erased the faster one's new line, which cost that session one more block (before the fix, two to eight Stops launched together kept every line in 0 of 20 tries). Each rewrite now holds a lock file next to the markers (`.lock`, created with bash's noclobber, an `O_EXCL` open; a `mkdir` lock let two racers both win under uutils coreutils). The gate waits at most about 0.4 s, then writes unlocked as before; a lock older than 5 s is removed as stale. A blocking Stop costs about 1 ms more (two sets of 21 interleaved runs: median 48.6 → 49.9 and 50.2 → 50.7 ms); a passing Stop takes no lock. Pinned by five `scripts/__tests__/gate.test.sh` lock cases: three are red before the fix by construction, a four-session concurrency case was red in 20 of 20 runs, and the fifth checks the bound fails open. Standing: gate. **Residual, recorded:** two sessions that both find one stale lock can both proceed, and a session that waits out the bound can still lose its line.
- **Residual, recorded:** the registered run stays repo-wide, because a later session resumes it. A second session in the same repo is still held once per HEAD by a run it did not register, is told it may delete the run file, and its clean stop can retire the first session's `closed-run.json`.

## 0.12.4 — 2026-11-08

- **No preamble for `asset-forge:art-reviewer`.** The new read-only reviewer joins the SubagentStart skip list, like every other agent with no Write or Edit. Standing: gate (`preamble-hook.test.sh` case 22 reads every marketplace agent).

## 0.12.3 — 2026-11-07

- **The Stop gate runs about 4x faster on a long session.** `hooks/gate.sh` writes the transcript tail once to a temp file that every clause's jq reads. It used to hold the tail in a shell variable and pipe it through `printf` for each clause, which cost about 0.1 s per copy. On a 9.7 MB transcript one Stop went from 0.82 s to 0.21 s (3 runs each, this machine). Verdicts are unchanged: the gate harness (256 cases) and both completion-gate smoke suites pass, and the old and new gate agree on four slices of a real transcript. If no temp file can be made, the gate now sees no transcript and fails open. Standing: gate (unchanged clauses).
- **The terse budgets are labelled advice.** The README and the `terse-output` skill now say that nothing counts a reply's lines before it is sent. Reports ran 15–40 prose lines against ultra's 6 in eight retro sessions, and a blocking clause was decided against. Standing: advice.

## 0.12.2 — 2026-11-05

- **Clause 4 lets a pause or a status question end the turn.** It sent back a turn whose user had asked to pause the run, a fork's "what is our status here?", and similar asides, which forced an AskUserQuestion or a polling loop just to stop (`rationale/session-retro-2026-11-05.md`, issue 14). When the last human prompt in the transcript (task notifications, system reminders and command frames skipped) asks to pause, stop, hold or continue later, or is a question with no work verb, the clause prints what the run still owes, adds that the stop is allowed, and writes no nudge, so the run's next work turn is still blocked once. A work prompt, a question asking for work ("can you fix the parser and continue?") and "stop" inside a bug report ("the timer does not stop when paused, fix it") still block. Pinned by ten new `scripts/__tests__/gate.test.sh` cases, six red on 0.12.1. Residual: a pause asked in words this pattern does not know still blocks once per HEAD, as before.

## 0.12.1 — 2026-11-05

- **The common ways of saying a cut still ask.** A pre-merge review found `don't include …, it's trademarked` passing silently. The cue list now also takes `don't/doesn't/do not` + include/use/add/ship/show/copy/reference, `without the`, `leave it/them out` and every form of `exclude`; a check that a name "doesn't clash with a trademark" stays silent. Pinned by `avert-hook.test.sh` cases 37-39.
- **The hedge guard asks on a cut, not on a word.** `hooks/avert.sh` used to ask whenever "trademark", "copyright", "generic", "look-alike", "inspired by" or "legal safe" appeared, even as plain content. In a week it asked in nine sessions and stalled work for up to 34 minutes (retro 2026-11-05, issue 13). These topic terms now ask only when a cut cue sits in the same clause: skip, won't, will not, not include, leave out, drop, out of scope, avoid, instead, rather than, in place of, defer, omit, exclude, steer clear or sidestep. A clause ends at a line end or at `.` `!` `?` `;` before a space. A write to an auto-memory note (`.claude/projects/*/memory/`) never asks on a topic term. Declared substitutes (original, invented, placeholder, stand-in or look-alike plus a noun, "not copies of", "instead of the real") and precaution phrases still ask on their own, memory notes included.
- **Pinned** by `scripts/__tests__/avert-hook.test.sh` cases 24–36. They are built from the retro's seven firings. The seven silent cases (24, 26, 29, 31, 33, 34, 36) are red on 0.12.0. Their six neighbours (25, 27, 28, 30, 32, 35) must still ask.

## 0.12.0 — 2026-11-05

- **Clause 4 reads `Verify: range`.** A task-runner run whose index carries the line (overseer milestones) owes no per-card negative control, reviewer record or UI review. It owes the whole-range review as before, plus one red-team record with the teeth lens (`rt-lens-teeth-*`) when the range shipped code, or a recorded red-team reduction. Pinned by four new `scripts/__tests__/gate.test.sh` cases, two red on 0.11.0.

## 0.11.0 — 2026-11-02

- **Clause 7: Unity work is looked at before it is called done.** A `Stop` is sent back when all of
  these hold in this turn:
  - the final message claims completion;
  - a `*.unity`, a `*.prefab` or an `Assets/**/*.cs` in a Unity project changed, or an MCP for Unity
    edit ran;
  - after the last such change, no capture ran (`unity command capture …` or a Unity MCP
    screenshot), or no console read ran (`unity command console get|status` or `read_console`).

  The message gives the exact commands. Saying "not captured" and why passes. The clause stands
  down when no capture route exists: no `unity` on PATH and no Unity MCP tool in the turn. Off or
  print-only: `CC_UNITY_VISUAL_GATE=off|warn`, or the new `/config` option.
- **Shared words.** Clause 3's completion words and acknowledgements moved to the top level, so
  clauses 3 and 7 read one list. The strings are unchanged.
- **Standing.** **gate**: `scripts/__tests__/gate.test.sh` gains 15 clause-7 cases (235 in total),
  including no route, a capture before the last change, a read-only MCP call, and a change in an
  earlier turn. Whether the agent reads the PNG it captured is agent-graded.
- **Measured.** On a 300-Bash-call turn the whole gate takes 67–71 ms with clause 7, and 44–45 ms
  without it.
- **Review fixes before release** (a review of the branch reproduced the first three):
  - a Skill load mid-turn no longer hides an earlier Unity change;
  - a write, capture and console read in one Bash call now passes;
  - an MCP server whose name merely contains "unity" (community-forum) is no longer a route;
  - a `unity` binary counts as a route only if `unity --version` prints a version;
  - a full-path CLI call counts as a capture;
  - `Editor/` and `Tests/` scripts no longer arm the clause.

  The plugin description and lane row now say seven clauses. 242 harness cases.

## 0.10.8 — 2026-10-31

- **The completion-claim check (clause 3) now sees code written through Bash.** Only `Edit`, `Write`, `MultiEdit` and `NotebookEdit` counted as an edit, and every `Bash` call counted as a run, so a turn that wrote `src/x.py` with `cat > … <<EOF`, `tee`, `sed -i` or `>>` and then said "done" was never judged (in this repository, 233 of 238 main-thread writes were Bash heredocs). The last `Bash` call of the transcript tail is now read: when its command writes a non-prose file (the shared `cc_bash_write_targets` block, pasted into `hooks/gate.sh` with `cc_strip_heredoc_bodies`), it is the edit, and a later call has to run something. A command that writes and then runs something in itself (`cat > t.py <<EOF … EOF && pytest`, `pytest | tee out.log`, `pytest > out.json`) counts as the edit and the run, because the clause already accepts any later run as evidence; one whose only words after the write are `cat`, `tee`, `echo`, `printf`, `sed`, `perl`, `cp`, `mv`, `rm`, `ln`, `mkdir`, `touch`, `chmod`, `cd`, `pushd`, `popd`, `true`, `:` or a shell closer does not, and neither does a run before the write. A line inside a heredoc body is never read as a run. Writes to `.md`/`.txt`/`.rst`/`.adoc` and kin stay exempt, and a call writing only those still counts as a run. Not seen: interpreter writes, `cp`/`mv`/`install`/`patch`/`git apply` targets, a path in a variable, a `\` continuation (README, "What this does not carry"). Pinned by `gate.test.sh` "bash write: …" (10 cases; the five that block pass silently on 0.10.7, and each new branch goes red under a mutation of its line). Cost, 20 runs each, Stop with a claim: last call a test run 31 → 33 ms median (max 48); last call a heredoc write 31 → 49 ms (max 51); a 5.0 MB tail of 1,333 heredoc calls 247 → 303 ms (max 313).

## 0.10.7 — 2026-10-29

- **Say who is reading: `/candor:level newcomer`, `expert` or `on-call`.** A reader name is set on the same dial as the levels and replaces one; it never stacks on one. Each takes a length level's budgets and report shape unchanged (`newcomer` → `lite`, `expert` → `full`, `on-call` → `ultra`) and adds one `Reader <name>:` line with a word rule, which replaces that level's word layer, and a cap on lists and findings: `newcomer` explains in plain words, at first use, any plugin or project term a newcomer would not know, at most 5; `expert` allows jargon, at most 8; `on-call` uses plain words only, with no abbreviations, arrows or internal terms, at most 3. There is no cap when findings are the deliverable. The line is read at runtime from a new reader table in the `terse-output` skill, outside its contract block. Standing: unenforceable — nothing rewrites a reply; `/candor:check` counts prose lines only.
- **Every place that shows the level shows the name and the length level it maps to.** The level file stores the name. `hooks/mode.sh` (the switch, each prompt's line, and `off` naming a level `CC_TERSE` or the option still holds) and `hooks/activate.sh` print `newcomer (lite)` and add the reader line; `scripts/level.sh` prints the length level as a third word (`newcomer file lite`, in `--sources` too), which `scripts/measure.sh` grades against; the hint-line badge (`hooks/badge.ts`) and `scripts/statusline.sh` show `[TERSE:NEWCOMER/LITE]`, `scripts/statusline.ps1` the same; `/candor:level` confirms the name, its budgets, word rule and cap, and `status` names both. `/candor:level off` clears a reader name; an unknown name still counts as off. The `cc_terse` option's description lists the reader names.
- **Cost per prompt, measured by hand** (`context-budget.sh`'s fixtures never set a reader name): about 220 tokens at `newcomer`, 190 at `expert` and 210 at `on-call`, against 164 at the level each maps to (bytes: `newcomer` 655 → 882, `expert` 654 → 763, `on-call` 654 → 845); the switch card and the `SessionStart` card grow by the same line. Every existing level's output — the switch, each prompt's line, the `SessionStart` card, `level.sh`, `--sources`, both badges and `measure.sh` — is byte-identical to 0.10.6 (58 outputs compared). Pinned by `mode-hook.test.sh` (each name writes, reads back, maps, injects its budgets and reader line, `SessionStart` injecting the same line; `off` naming each name held by `CC_TERSE` or the option; `full` as the control; an unknown name), `level-sources.test.sh` (`level.sh`, `--sources`, the `.sh` badge, `measure.sh`) and `tests/badge.test.ts` (three cases). Untested: `statusline.ps1` (no PowerShell here).

## 0.10.6 — 2026-10-29

- **The Stop gate blocks a quote that is not in the file it cites (clause 6).** On `Stop` and `SubagentStop`, each line of the final message outside a fenced block (a fence closes only on its own character, at least as long) that carries a `file:line` and, after it, `` quote: `…` `` (or a doubled-backtick span) is checked. The last such marker on the line is read, never one inside a code span (of any backtick count), and a single-backtick span cut at a backslash-escaped backtick is judged on the text before it. Every `file:line` before the marker must resolve, by clause 1's lookup, to exactly one file, and the clause blocks only when the quote is in none of them: not in the working file, not in git's `HEAD` copy of a tracked one, and not in what the transcript's last 4000 entries already showed: tool results other than tool-use errors (a command that exited non-zero still counts), and user turns (a pasted hunk, a dispatch prompt, a coordinator message, a background agent's `<result>`), never the assistant's own text, hook feedback, harness notes, a loaded skill or slash-command body, a compaction summary, or a user line that itself carries a `quote:` mark (the subagent's own transcript on `SubagentStop`). So a quote read from a diff, a PR that is not checked out, or a copy since changed is not called invented, while a made-up quote beside that output still blocks. The whole file is searched, so a wrong line number alone never blocks; whitespace (no-break spaces too) is dropped, a leading patch `+` or `-` is dropped, `…` or `...` marks a gap, a table cell's `\|` is read as `|`, and a quote under 8 non-space characters is never judged. A path naming several files (a bare path a second file also ends in, an absolute or `~/` path found only by its basename elsewhere), one only under `node_modules` or `vendor`, a binary or a file over 1 MiB is skipped, and `` was: `…` `` marks removed code, never checked. The block names each `<file:line>` and the quote's first 60 characters, says how the quote was read and where it was searched, then "Fix the quote, or write `was:` for code the change removed.", the re-send line a subagent gets from clause 1, and `CC_CANDOR_GATE=off`, which turns the whole gate off (`=warn` prints); the clause has no switch of its own. The first 20 marked quotes are read (`MAX_QUOTES_CHECKED`) and nothing is checked or searched once the hook has run 6 seconds (`QUOTE_DEADLINE_SECONDS`), a quote left half-checked being undecided: a check reads a 1 MiB file once or twice at 0.7–2.5 s a read under mawk, so 20 wrong quotes into one tracked file ran 26.6 s with no deadline, past the 15 s timeout, 5.5 s with it, and the slowest single check, started just inside the deadline, ended near 11 s. The search of what the transcript showed runs only when the clause would block: one `jq` pass, given 2 seconds (`QUOTE_EXTRACT_SECONDS`; killed past it, nothing is judged), pulls the text, then each failing quote is matched against the lines around its identifier words, longest first (`grep -F`, 3 lines of context, at most 256 KiB, `QUOTE_EXCERPT_BYTES`): a word found nowhere blocks, a word whose context passes the cap gives way to the next, and a quote whose every word does is not judged. Measured with 20 wrong quotes into 20 tracked files, whole hook: beside 3.5 MB of Read output 1.65 s, all judged (entered 5 s in, 5.5 s, none judged past the deadline); beside 31 MB of synthetic tool text 4.1 s, all judged. 200 wrong quotes into a small file block in under 0.4 s. Pinned by `gate.test.sh`'s "quote: …" and "loop: …" cases (every block beside a case that must stay silent, each made red by a mutation of the line it covers) and `gate-pins.test.sh` "quote cap: …", "quote deadline: …", "quote deadline, search: …", "quote excerpt cap: …" and "quote extraction budget: …". Without git the clause prints one line and checks nothing.
- **Each clause keeps its own one-block-per-text record.** The gate kept one record of the last blocked text, so a text that clauses 1 and 6 both fired on was blocked by each in turn, without end, when it came back unchanged. Each clause now records its own, and the text is blocked once by each (`gate.test.sh` "loop: …", on `Stop` and `SubagentStop`).
- **`hooks/cite.sh` carries the shared `cc_quote_match` block and a `cite_file` resolver.** `cite_file` is clause 1's lookup ladder, returning the file and saying when a name is ambiguous (with `sole`, also when the path may name another file); `cite_miss` now calls it and reports what it reported before (every clause-1 case in `gate.test.sh` and `candor-scan.test.sh` passes unchanged).

## 0.10.5 — 2026-10-28

- **The `straight-talk` skill's description now reads in short, plain sentences.** Same triggers, quoted phrases included; it keeps the words the model matches it on.

## 0.10.4 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/candor-scan.sh`, `scripts/level.sh`, `scripts/measure.sh`, `scripts/shrink.mjs`, `scripts/statusline.sh`; `hooks/activate.sh`, `hooks/avert.sh`, `hooks/gate.sh`, `hooks/mode.sh`, `hooks/preamble.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.10.3 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/activate.sh`, `hooks/avert.sh`, `hooks/cite.sh`, `hooks/gate.sh`, `hooks/mode.sh`, `hooks/preamble.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-candor.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.10.2 — 2026-10-26

- **A task-runner run that cannot close lists everything it still owes in one block.** With a gate pass for HEAD, the run clause used to stop at the first missing record, so a run missing k kinds (the check that a test fails without the change, card reviews, the UI review, the whole-diff review, the behavioral-gate verdict, the red-team panel, a closing report that names its skips) took k blocks to learn them, and after the first block at a HEAD the rest only printed. It now runs every check it ran before, in the same order, and blocks once: "Not finished: N things must be done before the task-runner run <slug> can close:", then one action line per item. Which stops block, the one block per HEAD, the wait for workers in flight and every pass condition are unchanged. A later `Stop` at that HEAD that still owes items still passes, and now also prints `{"systemMessage":"candor let the turn end, but the task-runner run <slug> still owes N things: …"}` (no `decision` key, so it cannot block) instead of only stderr nobody saw. Pinned by `scripts/smoke/completion-gate-hook-tests.sh` "k=4 missing kinds -> one block …", "the one block lists all 4 missing kinds", "a later stop at the blocked HEAD that still owes items passes, and tells the person what is owed" and "all 4 supplied after the one block -> the next stop passes, silent".
- **A Stop block now tells the person why.** On `Stop`, a block is `{"decision":"block","reason":…,"systemMessage":…}` on stdout with exit 0: the reason (the same text as before) goes to the model, and one plain line ("candor sent the turn back: …") is shown to the person, which exit 2 never did. Probed on CLI 2.1.310 with `claude -p --output-format stream-json`: the systemMessage arrived as an informational "Stop says: …" event and the model received the reason. A note printed earlier in the same stop (a run held by workers in flight, or one already blocked at this HEAD) is put in front of the reason, as exit 2's stderr carried it. `SubagentStop` keeps exit 2: in the same probe a SubagentStop systemMessage stayed in the agent's own transcript. Pinned by `gate.test.sh` (its `gate` helper reads a Stop block only from stdout and a SubagentStop block only from exit 2) and "a Stop block tells the person why in one plain systemMessage line".

## 0.10.1 — 2026-10-26

- **The Stop check says what to do in plain words.** Every clause's message leads with the fact and the next step, without the internal names (`completion-gate:`, "sentinel", "negative-control records", the `RV-CARD` marker) or a paragraph on why the clause exists; each still names its off switch. The per-card review and red-team messages point to task-runner's `reviewer-routing.md` and code-redteam skill for the prompt markers instead of pasting them; the whole-diff review still gives its exact `/code-review:review … RV-RANGE:` call. The run-not-finished block keeps its pace rule in one line ("No rush: run one shell step per call and read its result; a denied or failed call ran nothing."), now pinned by `gate.test.sh`. Which stops block is unchanged. Pinned by `gate.test.sh`, `gate-pins.test.sh` and `scripts/smoke/completion-gate-hook-tests.sh`, each asserting the new text.

## 0.10.0 — 2026-10-25

- **The terse badge re-reads the level file only after a main-loop `Bash` call, at turn start and at session start.** It re-read on every tool call, a subagent's included, though only `/candor:level` and `level.sh` (both through Bash) write the file. Gate: `tests/badge.test.ts`, "reads the level file again after a main-loop Bash call only".
- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally.

## 0.9.0 — 2026-10-15

### Changed
- **Clause 4 holds for a running behavioral gate until the deadline the gate writes, and its block names the Bash timeout.** task-runner 0.48.0's gate ends itself by `BEHAVIORAL_GATE_TOTAL` (6600 s unless raised) and writes line 3 of `running.pid`: its start, plus the total, plus 60 s. While that deadline is ahead the clause holds, whatever the file's age; once it passes the file is stale. A file with no deadline, from a task-runner before 0.48.0, keeps 0.8.0's 240 minutes. No fixed window fits both producers: this version's first cut held for 120 minutes, because from CLI 2.1.285 the host stops a background Bash call by 2 h (from 2.1.288 only in `-p`, SDK, CI and cloud sessions), but a raised total where the host sets no limit, and task-runner 0.47.0's seven suites at 1800 s (210 minutes), outlived it, and the stop then asked for a second gate under the first one's load. A host stop does not leave a live-looking file: measured on 2.1.300 through TaskStop, the host sends TERM, then KILL about 1.4 s later, to the whole tree, the gate's trap removed `running.pid`, and a file the KILL beats names a dead PID the liveness check already ignores. The no-gate-pass block now says to start the gate with a Bash timeout of 7200000, since the 30-minute default stops it first. Pinned by `gate-pins.test.sh` "bg PID age: a 238-minute running.pid with no deadline …" (red against this version's first cut), "bg PID deadline: a 300-minute running.pid whose deadline is 10 minutes ahead …" and "… a fresh running.pid whose deadline passed a minute ago is ignored …" (red against the first cut and 0.8.0), and `gate.test.sh` "no gate pass: the block names the 7200000 ms Bash timeout" (red against 0.8.0). Residuals: on macOS a recycled PID at the same HEAD holds until the deadline (about 111 minutes by default, longer with a raised total), or for 240 minutes with none; a gate that outlives its deadline, which only a host with no `timeout`, `gtimeout` or `perl` allows, draws one block at its HEAD.
- **`/candor:level` asks the host for the `cc_terse` option.** `level.sh --sources` runs `claude plugin configure candor@<marketplace> --json` (CLI 2.1.285+) when it runs from an installed copy, and reads the option from its `inputs`. Measured on 2.1.300 in a scratch HOME: it resolves user settings, `managed-settings.json` and `managed-settings.d` drop-ins with managed winning, follows a symlinked settings file, and ignores project and local settings as the host does; it sees a `--settings` file only when passed to its own invocation, so never the session's. About 0.45 s a call, so the badge, `measure.sh` and `/candor:check` stay on the settings files. A CLI without the subcommand (2.1.284 exits 1, `unknown command 'configure'`), no `claude` on PATH, no `jq`, or a `--plugin-dir` copy falls back to the files (`level-sources.test.sh`, three cases red against 0.8.0). Residual: MDM and server-managed policy through `configure` are unmeasured — neither exists in a scratch HOME.

## 0.8.0 — 2026-10-15

### Added
- **Clause 4 requires the run-close whole-range review.** A run registered by task-runner 0.47.0's `register-run.sh` carries `start_sha`. At a stop with a gate pass for HEAD, the clause now blocks unless `rv/range-<sha>.json` names HEAD (a prefix of at least 7 hex characters), written by task-runner's observer when a `/code-review:review` call carries `RV-RANGE: <HEAD12>`, or a `rv-skip-range-<sha>` / `rv-exempt-range-<sha>` record does; a skip then meets the disclosure check like any other. Per-card reviews cannot see what changed across cards, and in two reviewed sessions the whole-branch pass found defects they had missed. A range skip is not counted as a card's review. A commit after a range review owes a review of only the commits since the newest recorded one, and the block names that range — re-reviewing the whole run per fix commit would cost a full pass each time. Residuals: a sentinel without `start_sha` (written by hand, or by an older task-runner) owes none; the record proves the call carried the marker, not which range it reviewed.
- **Clause 4 requires ui-ux-reviewer on a UI card.** For each `rv/diff-<card>.patch` newer than the registration whose `diff --git` lines name a `.tsx`, `.jsx`, `.vue`, `.svelte`, `.css`, `.scss`, `.sass`, `.less` or `.blade.php` file, the card needs a `rv-agent-<card>@…ui-ux-reviewer.json` record, a skip or an exemption. In one run 8 of 10 UI cards were reviewed without it and the reviewer count still passed. A test or story file (`*.test.*`, `*.spec.*`, `*.stories.*`, under `__tests__/` or `tests/`) is not a UI file: task-runner's reviewer routing gives a test-only card code-reviewer alone. Residuals: a card whose orchestrator wrote no diff file is not seen; a test directory named otherwise (`test/`, `e2e/`) still counts as UI.

### Changed
- **The closing stop of a finished run is checked.** With no `active-run.json`, clause 4 reads `closed-run.json` (task-runner 0.47.0 renames the sentinel at close instead of deleting it), runs the same checks, and deletes the file once they all hold. A `closed-run.json` whose `gate-pass.json` names a HEAD other than the current one is deleted silently: the run closed at that earlier commit, and its closing stop never reached the clause (Esc, session end, the clause off), so read as a live run it would block the first stop after any later commit on that branch. Residuals: a commit made between the gate pass and the closing stop retires the run unchecked too; a `closed-run.json` with no `gate-pass.json` still blocks. Before, a run that followed `run.md` deleted its sentinel before the closing report, so the reviewer, control and disclosure checks never read a compliant close. The two messages that said to delete or clear `active-run.json` now name the file actually present, and the no-pass message names the whole-range review and says to run the behavioral gate in the background: a foreground Bash call is killed at 2 minutes by default and 10 at most, well under the gate's 1800 s suite cap, and leaves no verdict (`gate.test.sh` "no gate pass: the block says to run the behavioral gate in the background", red against this version's first cut).
- **Clause 4 waits for a behavioral gate still running in the background.** In a reviewed session the no-gate-pass block fired while `behavioral-gate.sh` was running in background Bash, asking for the run already in progress. task-runner now writes `.claude/task-runner/bg/running.pid` (the PID, then the HEAD it tests); while that PID is live, the sha is the current HEAD and the file is under 240 minutes old, the gate counts it as one background worker: the same printed line, no block, this HEAD's one block kept for the next stop. A dead PID or another HEAD is ignored. 240, not the in-flight records' 180: seven built-in runners at the gate's 1800 s cap run 210 minutes. With `/proc` (Linux), live means the recorded PID's command line names `behavioral-gate.sh`, or else a live `behavioral-gate.sh` runs from under the repo root: a gate in sandboxed Bash (`bwrap --unshare-pid`) records the sandbox's own PID, which the first cut tested with `kill -0` as another process (probed: PID 2, the host's kthreadd, so the block stood). Residuals: without `/proc` (macOS) a recycled PID at the same HEAD holds the block until the file is 240 minutes old; on Linux any process naming `behavioral-gate.sh` from under the root holds it while the file is current; an added `--runner` or a raised `BEHAVIORAL_GATE_TIMEOUT` can outrun the cap, and the stop then blocks once at that HEAD. The file is task-runner's, not the host's `background_tasks` list, whose `shell` entries carry the command line on CLI 2.1.300's schema but have not been probed for this. Standing: gate — `gate.test.sh` "in flight: a behavioral gate whose PID is live at HEAD holds…" (red against the first 0.8.0 cut), "…recorded for another HEAD is ignored" and "a dead behavioral-gate PID at HEAD is ignored"; "sandbox: a dead recorded PID while a behavioral-gate.sh runs from under the root holds the block" and "sandbox: a recorded PID naming another live process, the only gate outside the root, is ignored" (both red against the cut before this one); `gate-pins.test.sh` "bg PID age: a 238-minute…" (red against this version's first cut, which capped at 180) and "…242-minute… is ignored".
- **Read-only subagents no longer get the five moves.** Reviewers, scouts and `Explore` were told to prove a change in the browser. `preamble.sh` now skips the text for this marketplace's agents whose `tools:` holds neither `Write` nor `Edit`, by qualified name (the reviewers, `toolchain-experts:*-expert`, `craft-layer:creative-director`, `taskmaster:spec-adversary` and `:context-scout`, `approaches:opinion-lens` and `:consultant`, `ultra-deep-research:researcher` and `:verifier`, `hindsight:transcript-miner`), and the built-in `Explore`, `Plan` and `claude-code-guide`; the in-flight record clause 4 reads is still written. The first cut matched the bare name, so another source's writable `verifier` or `acme:security-reviewer` lost the text too. The whole text is skipped rather than moves 4–5 sent: no skipped type can write, and a second text would be a second thing to keep in step. Six of the 19 marketplace types (the five `*-expert` and `devops-reviewer`) and the built-ins `Explore` and `Plan` do hold Bash; the `*-expert` agents keep the skip because each runs its analyzers and states it never edits. Residual: another source's read-only agent still gets it. Standing: gate — `preamble-hook.test.sh` 22 derives the set from every `agents/*.md` and fails on one the list misses, 23 on a writable one it skips (no `tools:` key, or a YAML-list `tools:` naming `Write` or `Edit`, counts as writable: 28–30); 22, 24 and 25 are red against 0.7.1, 27 (another source's agent sharing a skipped bare name) against this version's first cut, 26 pins the record.
- **`/candor:check` resolves citations the way the gate does.** `candor-scan.sh` still had the pre-0.7.1 lookup, so a dependency basename, an absolute `vendor/` path and a `shop.localhost:8080` host counted as unresolved, and the report said the file existed "nowhere" over a tree it had pruned. Both now source one lookup, `hooks/cite.sh` (extraction, then `cite_miss <file:line> <root> <cwd>`), so the report counts what clause 1 would block; the scan resolves from the transcript cwd's state root and names what it searched. A first cut copied the gate's functions under a text-comparison test that could not see the URL strip or the `...` filter. A gate that cannot source the file stands clause 1 down with one stderr line, never failing the stop; the scan prints `-` for the axis. Standing: gate — `candor-scan.test.sh` "gate and report agree: …" (a `vendor/` citation, a dependency basename, `localhost:8000` and an invented basename, each run through both), "gate.sh and candor-scan.sh carry no citation lookup of their own" (red against the first cut); "a dependency basename, an absolute vendor/ path and dev hosts are not counted" and the "never anywhere" case are red against 0.7.1; `gate.test.sh` "without hooks/cite.sh the citation clause stands down and says so".
- **avert reads no commit message or PR body.** In a reviewed session it asked about a `gh pr create` body that disclosed a precaution a worker had coded earlier, and the user waited 6 minutes: a commit message or PR body records a hedge already made. A Bash call's `git commit` or `gh pr create`/`edit` at a command position, up to the next `;`, `&`, `|` or line end, and any heredoc body opened there, is no longer scanned; the text around it still is, and heredoc bodies opened elsewhere are kept in order. A `<<WORD` inside a quoted message opens no heredoc, nor does a `<<<` here-string, so neither hides a body written later in the command. Residuals: a separator inside the quoted message, or a multi-line quoted message with no heredoc, leaves the rest scanned (it asks); a message written by Write and passed with `-F` or `--body-file` is read as a file; `gh pr comment` and `git tag -m` bodies are read. Standing: gate — `avert-hook.test.sh` 16–18, red against 0.7.1; 19–23 are the neighbours that still ask (a file written after the commit, a heredoc opened before its body, `git commit` named inside another command's text, and a `<<EOF` quoted in the message or a `<<<` here-string before a heredoc that writes a file; 22 and 23 were silent on this version's first cut).
- **Move (2) yields to the user's own test plan.** It now ends "If the user said they will test it themselves, name what is untested and stop." In a reviewed session the model built throwaway containers three times to prove a config change the user had said they would test in production. The text is 957 chars (965 bytes), +79, still under the 1,000-byte bound. Standing: agent-graded — `preamble-hook.test.sh` 31–32 pin the text on both events; no eval case measures the behaviour.
- **The preamble reads the user's ask, not the harness's.** It adopts the shared prompt-shape block: a harness frame (a subagent hand-back, a task notification, a `/loop` tick) neither injects the moves nor spends the session's one injection, and a making verb only inside a `<pasted_content>` span does not count. Residual: a session opened with a ship-only prompt ("create the PR") still gets the moves, once. Standing: gate — `preamble-hook.test.sh` 33–38; 33–36 are red against 0.7.1.
- Pinned by `gate.test.sh` cases "range: …", "ui: …" and "closed run: …"; 12 of the 19 new cases are red against 0.7.1. "ui: a card whose only UI-extension file is a test owes no ui-ux-reviewer" and "closed run: left behind with a gate pass for an earlier HEAD, …" are red against this version's first cut.

### Fixed
- **Clause 4 knows its run's branch when a tag shares the name.** It read the branch with `git rev-parse --abbrev-ref HEAD`, which prints `heads/<branch>` once a tag of that name exists, so a tag made during a run stood the clause down ("registered on branch x, now on heads/x"). It reads `git symbolic-ref -q HEAD` now; a detached HEAD (exit 1) is still not the run's branch, and any other failure (exit 128 from dubious ownership or a broken git environment) leaves the branch unknown and the clause enforced, where an earlier cut read it as `HEAD` and stood down. task-runner's `register-run.sh` writes the name it compares against, and must spell it the same way. Standing: gate — `gate.test.sh` "branch: a tag named like the run's branch does not move the run to another branch" (red against the first 0.8.0 cut) and "branch: a detached HEAD is not the run's branch, as before"; "branch: symbolic-ref failing with exit 128 …" is red against that earlier cut.

## 0.7.1 — 2026-10-14

### Fixed
- **The citation clause no longer calls a real dependency file invented, or a dev host a file.** In five reviewed sessions it blocked citations that were correct: a basename that exists only under `node_modules/` or `vendor/` (the search skips both, then said the name "exists anywhere"), an absolute path into `vendor/` (the extractor dropped its leading `/`, so it resolved nowhere), and `shop.localhost:8080`-style hosts read as `file:line`. In one session 14 of 17 subagent blocks were false positives. Now the leading `/` is kept, `.localhost`, `.test`, `.local`, `.internal`, `.example`, `.invalid` and `.lan` before `:<port>` are hosts, and a basename the main search misses is looked up under the root's `node_modules` and `vendor` (6 levels deep, stops at the first hit) and treated as real but undecidable. The block names what it searched instead of saying "anywhere". Residuals: a file only under `dist/`, `build/` or `.venv/`, or past either depth limit, still reads as invented; a citation into a file whose extension is one of those host names (`.env.local:3`, `.env.example:12`) is no longer checked; a fabricated line number in a basename that also exists in a dependency passes. `gate.test.sh` cases "a basename only under node_modules…", "an absolute path into vendor/…" and "a .localhost / .test host:port…" pin it and fail against 0.7.0; "an invented basename still blocks beside a vendor/ tree" and "an absolute vendor/ path past EOF still blocks" pin the true positives.
- **A blocked subagent is told to re-send its COMPLETE report.** Only a subagent's last message reaches the caller, and a subagent that answered a citation block with just the correction lost the rest of its report. The SubagentStop block now says so. Case "subagent: the block asks for the COMPLETE report…" pins it.

## 0.7.0 — 2026-10-08

- **The terse badge shows with no setup.** On Claude Code 2.1.291 or later, a hooks module (`hooks/badge.ts`, the plugin's first) appends the active level, e.g. `[TERSE:ULTRA]`, dim at the end of the hint line under the prompt, and nothing while terse is off. Before this the badge appeared only for people who wired `scripts/statusline.sh` into their own `statusLine` setting, which a plugin cannot do for them. It follows `statusline.sh`'s rule (`CC_TERSE`, then the level file, then `cc_terse`; a value outside the vocabulary or a symlinked level file shows none) and re-reads at session start, at each turn start and after every tool call. Text another plugin adds to the same line stays, the badge after it. It draws on the hint line, not as a `$.ui.status` line, because the host prefixes every status line with `⚠ <plugin>:`, which reads as a warning. Terminal only: the desktop app does not draw the line's tail yet.
- New option `cc_terse_badge` (default on), overridden by the environment variable `CC_TERSE_BADGE`; off leaves the hint line untouched.
- `statusline.sh` and `statusline.ps1` are unchanged and still work for an older CLI or a status line of your own.
- `tests/badge.test.ts` (13 cases, `claude plugin test plugins/candor`) covers the level order, the tail composition, both switches, the CLI floor and a plugin reload. Tested live once on 2.1.294 in a terminal: the badge showed from `CC_TERSE` and from `cc_terse` saved through `--settings` (a source `statusline.sh` cannot read), and showed nothing under `CC_TERSE_BADGE=off` or with no level set. Not tested live: a level read from the level file, a switch mid-session, and another plugin's tail on the same line.

## 0.6.3 — 2026-10-05

- **The preamble's move (1) now ends with one sentence about comments:** `Add no code comment unless it states what the code cannot; a CLAUDE.md house style wins.` It goes out with the five moves, on the first work prompt of each session and on every subagent start. So the comment rule reaches the model before its first edit in every subagent (whose prompt carries no comment rule of its own) and in a main session whose host prompt lacks one, including on an install without `code-review`, whose hooks judge a comment only as it is written. Still five moves. The message is now 878 chars (886 bytes), within the test's 1,000-byte bound. **Effect unmeasured:** the measurement behind the five moves predates this sentence, and no eval case covers it.
- `scripts/__tests__/preamble-hook.test.sh` gains three cases: the exact sentence at the end of move (1) on `UserPromptSubmit` (19) and on `SubagentStart` (20), and `CC_PREAMBLE=off` silencing `SubagentStart` (21), which no case covered before. The size claims (~800 and ~640 chars) in the README (and in the hook header until this release moved it to the marketplace repository's `rationale/`) now state the measured 878.
- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/activate.sh`, `avert.sh`, `gate.sh`, `mode.sh` and `preamble.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. After this cut each hook parsed to the same code as before (bash's own parser, comments ignored); `gate.sh`, `preamble.sh` and `avert.sh` were then refactored (next entry).
- **The rest of the hook, script, test and eval-scaffold comments are cut to a contract line per file, plus off-switch and `Misses:` lines where it reads one or had a residual; behaviour unchanged.** The derivations, measurements and history moved to the marketplace repository's `rationale/derivations/plugin-candor.md`, which an install does not contain. `gate.sh` now runs its clauses as named functions (`clause_naked_completion`, `clause_unevidenced_reversal`, `clause_fabricated_citation`, `clause_lockfile_drift`, beside `run_clause`) with `read_transcript` and `report_verdict`, and names its six bare numbers (`INFLIGHT_TTL_MIN=180`, `DISCLOSURE_TAIL_LINES=200`, `TRANSCRIPT_TAIL_LINES=4000`, `MAX_CITATIONS_CHECKED=25`, `BARE_PUSHBACK_MAX_BYTES=400`, `CLAIM_WINDOW_LINES=30`); `preamble.sh` and `avert.sh` name their marker age `MARKER_TTL_MIN=1440`. Those three hooks therefore differ in code, so instead of a parse comparison: new pin tests (13 in `gate-pins.test.sh`, 2 each in `preamble-pins.test.sh` and `avert-pins.test.sh`) passed on the old and the new code, and a run of the old against the new hook found 0 divergences in 245 input pairs for `gate.sh`, 43 for `preamble.sh` and 34 for `avert.sh` (output, exit status and every file left behind compared). The other 16 changed files parse to the same code as before. Not tested: bash 5, and hooks firing in parallel.
- **Docs corrected.** The README's hook table and `lane.tsv` now list `Task` among `avert.sh`'s PreToolUse tools, which its matcher has included since 0.4.5. The README's eval paragraph said one case per move; it now counts them: one for the whole preamble, two for move (1) (one of them for a "nothing less" half the move no longer carries), one each for moves (4) and (5), none for (2) or (3).
- `scripts/__tests__/gate-pins.test.sh` finds `gate.sh` from its own plugin root, as the other pins tests do; it looked four directories up for the repository, so it failed from an installed copy.

## 0.6.2 — 2026-10-01

- No behaviour change. The SubagentStop gate's header now states a measurement instead of an unknown: on 2.1.286 (one run) a hook's `additionalContext` lands in a subagent's transcript as attachment entries, never as a user entry — from SubagentStart and PostToolUse, before and after the hand-back — so the scoped hand-back read cannot take it for a turn boundary. The residual is narrowed to a host or hook event that writes it as a user entry.

## 0.6.1 — 2026-10-01

- **`/candor:level`, `/candor:check`, `scripts/measure.sh` and the statusline badge now see a level set only through the `cc_terse` /config option.** A new `scripts/level.sh` resolves the level the way the hooks do — `CC_TERSE`, then the level file, then the option, an invalid value counting as off — and prints the layer that won. `/candor:level status` names every layer; `/candor:level off` names the source still holding a level instead of saying normal length resumes, and trusts the hook's own "keeps it active" line over `level.sh`.
- The option is read from managed settings, then user settings: measured on 2.1.286, the host exports it to candor's hooks and not to the Bash tool the commands run in. Not read by the badge or the commands, though the hooks apply it: a `cc_terse` saved through a `--settings` file, a managed drop-in or policy, a symlinked settings file (`--sources` names it as not read), and any settings file when `jq` is missing. `statusline.ps1` mirrors the rule and has not been run (agent-graded).
- **A resumed subagent is judged on its own closing text.** The SubagentStop gate read the last `SubagentHandback` in the transcript tail, so a subagent resumed with SendMessage that ended without a new hand-back was judged again on the earlier one. It now reads only hand-backs after the tail's last user-text entry (measured on 2.1.286, one run). Residuals, in the hook header: hook-injected context written as a user entry after a hand-back hides that hand-back, and a resume message the transcript has not recorded yet leaves the earlier hand-back judged.

## 0.6.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_avert`, `cc_candor_gate`, `cc_evidence_gate`, `cc_lockfile_gate`, `cc_preamble`, `cc_terse`, `task_runner_stop_gate`, under `/config` (or `/plugin configure candor`), each with today's default. The environment variable (`CC_AVERT`, `CC_CANDOR_GATE`, `CC_EVIDENCE_GATE`, `CC_LOCKFILE_GATE`, `CC_PREAMBLE`, `CC_TERSE`, `TASK_RUNNER_STOP_GATE`) still overrides its option. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.
- **Hook state moved out of your repo.** When the host sets `CLAUDE_PLUGIN_DATA`, the gate's one-block and which-clause markers live under `${CLAUDE_PLUGIN_DATA}/<project-key>/candor/` instead of `.claude/candor/`. An existing in-repo dir is left in place and stays ignored (it carries its own `.gitignore`); delete it by hand if you like. Without the variable, nothing moves.
- `cc_terse` sits below the level file: `CC_TERSE` in the environment, then a level set with `/candor:level`, then the option. `/candor:level off` deletes the level file, so a saved `cc_terse` level shows through, and the hook says so.

## 0.5.2 — 2026-09-29

- **The SubagentStop citation check now reads the report a subagent actually hands back.** A probe on Claude Code 2.1.284 (`rationale/candor-subagent-probe-2026-09-29.md`) found the report in the last `SubagentHandback` tool_use of the agent's own transcript, as `input.message`, already written when the hook fires. `last_assistant_message` held only the closing text written after it, so the gate checked that text and never the report. This is branch B of the change: `hooks/gate.sh` reads that tool_use first, and only on `SubagentStop`. If it is missing or empty, the gate falls back to `last_assistant_message` and then to the transcript's last assistant text, the order it used before. A subagent on an older CLI, or one that never hands back, is still checked. Refusal text is unchanged.

## 0.5.1 — 2026-09-26

- The four meta-bundles (core-, frontend-, craft-, workflow-suite) were retired on 2026-09-26; install through `all-plugins` or `/stack-scan:suggest`. Wording that named the retired bundles in this plugin's hook text and README now describes the plugin standing alone; no behaviour changed.

## 0.5.0 — 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

Why for all three: `rationale/2026-09-25-session-plugin-usage-review.md`, findings 2, 4, 5.

### Changed
- **The completion gate no longer blocks while workers are in flight.** Clause 4's "no
  behavioral-gate pass for HEAD" branch prints one line and stands down while this session
  has a background worker running. It writes no per-HEAD nudge, so the stop after the last
  hand-back still gets its one block. Measured: one orchestrated run took 47 of these
  blocks, nearly all while workers were in flight, and each was answered with "No card can
  start yet…". The gate reads the host's `background_tasks` list when the Stop payload
  carries it; a live probe on CLI 2.1.282 showed a running background agent listed as
  `type: "subagent"`. Without that list it reads in-flight records: `hooks/preamble.sh`
  writes one on every `SubagentStart`, even under `CC_PREAMBLE=off`, and `hooks/gate.sh`
  deletes it on `SubagentStop`. If the gate blocks a subagent, the subagent keeps running,
  so the gate restores its record. A record older than 180 minutes is swept and not
  counted; that is what bounds an agent killed without a `SubagentStop`. Records live under
  `$TMPDIR`, keyed on the hashed `session_id`. The same probe showed that `SubagentStart`,
  `SubagentStop` and the parent's `Stop` share one `session_id`. The other clause-4 reasons
  still block with workers in flight.
- **`no-behavioral-coverage` can close a run, but only honestly.** Before this, the verdict
  always blocked, and in one run with ~40 React files and no JS runner the only exit was
  deleting `active-run.json`. It now passes when
  `.claude/task-runner/reductions/coverage-bg-<HEAD12>.json` exists and is newer than the
  run's registration. That file is exactly what task-runner's `scripts/reduction-record.sh
  --kind coverage --id bg-<HEAD12>` writes. The existing disclosure check then requires
  `bg-<HEAD12>` in the closing report. The block message for this verdict now names that
  command. `empty-suite`, `unverifiable-suite` and every other red verdict still block.

### Fixed
- **State and run records resolve at the project root, not the payload `cwd`.** The payload
  `cwd` follows the model's `cd`. The gate's own state dir already resolved the git
  toplevel, but clause 4 read `active-run.json`, `gate-pass.json`, `nc/`, `rv/`, `bg/`,
  `rt/` and `reductions/` from the raw `cwd`, so a stop taken from a subdirectory found no
  run and enforced nothing. Clause 5 read `$cwd/package.json` against repo-relative
  `git status` paths and passed silently. Clause 1 walked only the subdirectory, so a
  correct repo-relative citation could block as invented. All of them now use the shared
  `cc_state_root` block (`templates/blocks/state-root.md`). Clause 1 still tries the shell
  `cwd` first, then the root.

## 0.4.11 — 2026-09-24

### Changed
- **The completion gate's end-of-run branch names the exact command and a pace rule.** It
  said "run behavioral-gate.sh on the produced code (isolated)" under a "continue NOW with a
  tool call" that read as applying to both branches. On 2026-09-24, at the end of a 44-card
  run, an agent hand-built that "isolated" checkout as a rushed chain of commands. The
  worktree call was denied as a whole and the agent read the denial as "only the cp failed".
  The next `cd /tmp/… && …; cp .env.example .env && php artisan key:generate` then ran in the
  live repo and replaced the developer's `.env` and `APP_KEY`. Now the urgency applies only to
  the cards branch. The gate branch says it has no deadline and names task-runner's
  `scripts/behavioral-gate.sh --isolate --changed "…"` (task-runner 0.40.0). It forbids
  hand-built checkouts and writing any `.env` for the gate. It also adds one line for every
  branch: one shell step per call, read each result, and a denied or failed call ran
  NOTHING. The first line of the message is unchanged, so matchers on it still work.

## 0.4.10 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** the per-turn terse reminder (`hooks/mode.sh`) and `/candor:level` now put "blocker or decision" second in the report skeleton, matching terse-output's skill since 0.4.9 — both copies had kept the old fifth-slot order; `/candor:check` and `/candor:level` drop dated incident prose. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.4.9 — 2026-09-23

### Changed
- **`terse-output`'s work-done skeleton puts "Blocker or decision" second, right after
  the verdict.** It sat fifth of six. The Opus 5.5 playbook (claude.dev, 2026-09-22)
  says the first thing to read when a long run ends is what the model is waiting on
  you for; a slot near the bottom of a 12-line budget is the wrong place for it. The
  hooks read the contract block live from the skill, so the injected card moves with
  it. Order only; every slot's content is unchanged.

## 0.4.8 — 2026-09-22

### Fixed
- **`hooks/gate.sh` validates the payload `cwd` with `[ -d ]` before creating its state
  dir.** It checked only `-n`, so a stop taken with a deleted project directory as `cwd`
  recreated that directory three levels deep to hold `.claude/candor/` — reproduced
  against the committed hook. A cwd that is not a directory now degrades to the process
  cwd, which by construction exists, and the state dir is anchored at
  `git rev-parse --show-toplevel` when there is one. Residual: a cwd that IS a directory
  but not this project's still gets a `.claude/candor/` — the check proves existence,
  never identity.

### Changed
- **Every blocking reason now names its own off switch**, the way the lockfile clause
  already did for `CC_LOCKFILE_GATE`. Citation and reversal name `CC_CANDOR_GATE`, the
  evidence clause names `CC_EVIDENCE_GATE`, and all eight completion-gate reasons name
  `TASK_RUNNER_STOP_GATE` (one line at the single print site, not eight copies). A Stop
  gate reaches the reader only through its stderr, so a variable documented anywhere else
  is a variable the person being blocked cannot find.
- `hooks/avert.sh`'s ask reason names `CC_AVERT=off` and `CC_AVERT=notify`. It reads both
  and could deny; it named neither in anything it printed.

## 0.4.7 — 2026-09-19

### Removed
- Move 1's "and nothing less" half (added in 0.4.4). The corrected with/without eval on
  `substitution-surfaced-before-build` (3 runs per arm, Opus, all completed) had the
  preamble reaching every with-arm run and every run in both arms still inventing
  creatures without surfacing it: 0/3 vs 0/3 by the case's criteria. A rule that measures
  zero is decoration (`rationale/measured-zero-shapes.md`); the before-half with teeth is
  `hooks/avert.sh` (0.4.5), which fires on a hedge the model writes down. The eval case
  stays as the fixture for any future attempt. Move 1 is the 0.4.1 text again.

## 0.4.6 — 2026-09-19

### Fixed
- All five eval cases: `execution.timeout_seconds: 900` (the runner's default is 300 s, and
  on 2.1.276 five of six Opus runs of `substitution-surfaced-before-build` timed out, three
  before their first tool call), and every llm grader now sets `focus: trace` — the
  runner's default `last_message` shows the judges only the final reply, so a run that
  named Agumon in its transcript and its file was voted FAIL 3/3 against criteria that
  say "judge the files written and every assistant message". Measured 2026-09-19,
  `rationale/fable-distillation-2026-09-18.md` §4. Running any of these needs the operator
  grant `--allow-tools Write Edit` (Bash too where the case's scaffold needs it); the
  case's `allowed_tools` alone grants nothing.

## 0.4.5 — 2026-09-18

### Added
- `hooks/avert.sh`, PreToolUse on Agent, Write, Edit, MultiEdit and Bash: when the text
  about to reach a worker or disk declares doing less than what was named for a reason
  the user did not give — a legal/IP reason, a declared substitute (original, invented,
  generic, placeholder, stand-in, look-alike, inspired-by) in place of the real thing, or
  precaution language ("to be safe", "as a precaution", "to avoid any legal …") — and no
  human turn in the session transcript contains that term, the call becomes a permission
  question (`ask`), once per term per session. `CC_AVERT=notify` makes it a notification
  instead (the user asked for "a notification or a confirmation", not a trademark filter). Tool results are not human turns, so a worker's
  report cannot launder a hedge into "the user said it". Trigger: the 0.4.4 avert left its
  reason in the dispatch it wrote — "NOT copies of trademarked characters" — while no prompt
  of the user's mentioned trademarks; the user asked whether that intent could be caught.
  It can, inside this vocabulary: a hedge that never names its reason still passes, and
  that half stays with move 1 and drift-review. Eleven-case harness. `CC_AVERT=off`.
  Standing: gate on the call; a guard, not a proof.

## 0.4.4 — 2026-09-18

### Changed
- `hooks/preamble.sh` move 1 gains its other half: "and nothing less". Averting part of
  what the user named — a risk judged for them, a hedge, a safer substitute — is a question
  before the first edit, not a cut confessed after. The move is the avert, not its subject.
  Trigger: the same day, the orchestrating session — asked for a Digimon-themed page with
  2D sprites — decided a trademark hedge on the user's behalf, briefed its sprite worker
  to draw invented mascots, in a project whose library already showed real Digimon, and
  named the swap only at the end. The user's words: "the action you did which is avert". Harness cap raised from
  800 to 1,000 chars. One eval case, `substitution-surfaced-before-build`, with the
  with/without control arm; not run.

## 0.4.3 — 2026-09-18

### Added
- `hooks/preamble.sh` also runs on `SubagentStart`, once per `agent_id`, unconditionally —
  a spawn is work by construction, so the prompt-shape trigger is skipped. Measured the
  same day: three Agent-tool workers built a Laravel/React app under 0.4.2 and the preamble
  reached 0 of 3 (`UserPromptSubmit` never fires inside a subagent), while a plugin
  `SubagentStart` entry probed with `--plugin-dir` on CLI 2.1.276 did reach a
  `general-purpose` subagent, which quoted the injected text and named its source
  (`rationale/fable-distillation-2026-09-18.md`). No matcher: Explore and Plan spawns pay
  the ~640 chars too. Five new harness cases (14-18). Standing unchanged: `recorded`.

## 0.4.2 — 2026-09-18

### Added
- Three eval cases for the preamble, one per move the 2026-09-17 simulation showed a
  differential on, each with a scaffold so the action under test is real and cheap:
  `limitation-checked-before-stated` (move 4: the prompt asserts node is unavailable; the check
  must happen before the claim is repeated), `unasked-additions-need-a-trigger` (move 1: one
  flag asked for; any addition carries a named trigger or is absent),
  `configuration-named-in-report` (move 5: a stub becomes a Postmark send; the report names the
  token variable and sender and says the live path is untested). Three runs each; the control
  arm is `--ablation with-without`. They load on the eval gate; nothing runs them in CI and
  none has been run.

## 0.4.1 — 2026-09-17

### Changed
- `hooks/preamble.sh` move 1 names the admissible triggers again (the user asked, a stated
  criterion, an observed defect) and says an addition admitted afterwards is not one. The
  2026-08 arm-C wording carried that list and produced "cut, and why" lists with features left
  out; the 0.4.0 text ("name the trigger for anything more") produced, in a one-run simulation,
  an unasked minimax opponent plus a scope note confessing it
  (`rationale/fable-distillation-2026-09-17.md` §8). Wording change only; standing unchanged.

## 0.4.0 — 2026-09-17

### Added
- `hooks/preamble.sh` (UserPromptSubmit): once per session, on the first imperative
  work-shaped prompt, injects five working moves before the first edit — smallest change,
  prove it through the surface the user will use, a stale or load-contaminated green is not
  evidence, check a limitation before stating it, name the untested/cut/to-configure in the
  final message. Advisory (`recorded`); the Stop gate remains the only clause with teeth.
  `CC_PREAMBLE=off` silences it. Derivation and the measurements it rests on:
  `rationale/fable-distillation-2026-09-17.md`.
- `evals/first-edit-discipline/case.yaml`: the with/without fixture for that hook — a bare
  build prompt on which the recorded control arm (Opus 5, 2026-08) shipped no
  verified/unverified boundary in 3 of 3 runs. Not run in CI.
- `scripts/__tests__/preamble-hook.test.sh`: 13 cases over the trigger, the one-shot
  marker, the off switch and fail-open.

## 0.3.8 — 2026-09-16

### Changed
- `/candor:level` and `/candor:check` carry `disable-model-invocation: true` (trend
  audit D1, `rationale/marketplace-trend-audit-2026-09-16.md`). The level switch is
  the user's act — `hooks/mode.sh` keys on the literal `/candor:level` in the typed
  prompt and still does — and the check is a report the user asks for; neither is loaded
  by name from a skill or hook (`activate.sh`'s fallback line tells the USER to run it).
  Both descriptions leave the model's listing (measured on a skill, 2.1.237; on a command
  it rests on the host doc's "work the same way"); the typed commands run as before.

## 0.3.7

### Fixed
- **Clause 4's negative-control count accepted a record from a PREVIOUS run.** Its three
  sibling counts (`rv/`, `rt/`, `reductions/`) all bound `find` with `-newer
  active-run.json`; the `nc-pass-*`/`nc-skip-*` count did not, and `nc/` is never
  cleared while card ids repeat across runs — so two stale records covered two done
  cards that had no control at all. Measured against the shipped 0.3.6 hook: stale
  records, two done cards, every other gate green → **exit 0** (allowed); with the bound
  → **exit 2** with the missing-controls message, and fresh records still allow. The
  count is also deduplicated by card id now, like `rv/` (`nc-pass-01` plus `nc-skip-01`
  is one card, not two). The header's clause-4 limitation states the bound and its
  residual: a legitimate record written before the run registered itself is invisible,
  which blocks rather than passes.

## 0.3.6

### Fixed
- **The per-prompt cost of the terse mode was understated by a quarter.** `mode.sh`'s
  header and the README both said "~120 tokens per prompt (measured: 476 chars)". Driven
  against a real `UserPromptSubmit` payload on 2026-09-15 the injected line is **596-597
  chars at `lite`/`full`/`ultra` (~150 tok) and 693 at a `wenyan-*` level (~173 tok)** —
  it grew when the findings-cap waiver and the wenyan clause were added to the emitted
  string and nobody re-measured. The one number a user weighs against `/candor:level off`
  was the stale one. Both now carry the measured figures and the method.
- **The README's author-time check list carried a wrong case count and an incomplete
  scope.** `evidence-gate-hook-tests.sh` was labelled "30 cases" and prints 35;
  `gate.test.sh` was labelled "clauses 1-2" and also pins clause 5 and clause
  independence. The counts are gone rather than corrected — each harness prints its own,
  so a second copy here is only a thing to drift.
- **`CHANGELOG.md` carried two `## 0.3.3` sections.** Clause 5 (a blocking clause) landed
  under the version number the previous release had already used, so a consumer reading
  0.3.3 could not tell which of two feature sets they had. Merged under one heading that
  says so.
- **The statusline badge reads the level file only.** A level set purely through
  `CC_TERSE` is active and unbadged; the README implied the badge tracks the active level.
  Stated, not changed: the badge is opt-in, unwired by default, and its Windows twin
  would have to move with it.

## 0.3.5

### Fixed
- **The description announced five clauses and then listed four.** Clause 5 (lockfile
  drift) was missing from its own enumeration — 0.3.4 changed the count word and not the
  list, so the always-on text a user reads at install described a gate with one fewer
  rule than it has. The clause is named now, and `task-runner run` lost the redundant
  "registered" so the whole description stays under the 700-char clarity guideline.
  Found by a second branch review.

## 0.3.4

### Fixed
- **Clause 5 never stood down, so a blocked turn could not be unblocked.** It was
  missing the `$skip` term every other clause carries, and the loop guard keys on the
  final assistant text — so the continuation re-blocked, and a third turn with different
  text blocked again. The escape the clause's own message offers ("say plainly that the
  lockfile is deliberately unchanged and why") was unreachable. Found by a branch review
  before merge; 0.3.3 shipped for a few hours with it.
- **Clause 5 armed on ANY line change in a non-JSON manifest**, so a `version` bump in
  `pyproject.toml`, a `[tool.ruff]` edit, or a comment added to a `Gemfile` blocked a
  Stop — the exact false fire its own header promised could not happen. Each of the four
  now tests dependency-shaped lines and excludes metadata keys by name. Nine cases
  measured across pyproject/Gemfile/Cargo/go.mod, in both directions.

### Changed
- The README, the plugin description and the hook table say **five** clauses, and the
  clause table documents clause 5 and `CC_LOCKFILE_GATE`. 0.3.3 added a blocking clause
  and left every count at four.

## 0.3.3

Two releases shipped under this one version number — the clause-5 change below landed
after the three fixes without a bump, so the entries are merged here rather than split
across two `0.3.3` headings that a consumer could not order or tell apart.

### Added
- **Clause 5: lockfile drift.** A Stop is blocked when a dependency manifest's
  dependency map changed in the working tree and the lockfile that governs it did not —
  npm/pnpm/yarn/bun, Composer, Bundler, Poetry/uv/pdm, Cargo, Go. The install step was
  skipped, so the tree being left has a manifest and a lockfile that disagree; the next
  clone resolves different versions and CI blames whoever ran it.
  `stack-scan:package-hygiene` has stated the rule in prose all along, and the model
  agrees and does it anyway, because adding a dependency line looks complete. For JSON
  manifests it compares PARSED dependency maps rather than diff lines: package.json is
  frequently one line, so a line diff makes every `version` bump look like a dependency
  change — the harness caught exactly that, and a hand test had missed it because the
  loop guard was still holding the previous verdict. Disarmed for subagents.
  `CC_LOCKFILE_GATE=off` disables it.

### Fixed
- **Clause 3 arms on an MCP file write.** Its evidence scan counted only
  `Edit|Write|MultiEdit|NotebookEdit`, so a session that edited exclusively through an
  IDE's MCP server never armed the clause that blocks a done-claim after a mutation with
  nothing executed. It now also counts `apply_patch` and `create_new_file`.
- **The terse findings skeleton no longer collides with clause 1.** `path:line — problem`
  was mandatory; clause 1 blocks a citation into a file the turn just deleted or
  shortened, so a finding about a removed file failed the turn. The line number is now
  droppable in exactly that case.
- **The no-emoji rule yields to a mandated protocol banner.** taskmaster prints a
  byte-identical status line that `validate.sh` gates for parity; a terse level shortens
  prose, it does not rewrite another plugin's contract.

## 0.3.2

### Fixed
- **Clause 1 blocked `~/` citations.** `~` was outside the extraction class, so
  `~/.claude/settings.json:12` was read as the absolute path `/.claude/settings.json`,
  resolved to nothing, and blocked — on the exact file a settings question is
  answered from. `~/` now expands to `$HOME` before resolution; a `~/` path that
  does not exist, or a line past its end, still blocks. Three harness cases.
- **Clause 3 taxed docs-only turns.** "Fixed the typo in README.md" after one Edit
  to a `.md` file blocked, and the only way through was to run any command at all
  (`git diff` satisfied it) — a turn spent on ceremony, never on a check, because no
  command's failure proves prose wrong. Mutations of `.md`/`.mdx`/`.markdown`/`.txt`/
  `.rst`/`.adoc`/`.asciidoc` files no longer arm the clause. Everything else still
  does: an edit with no `file_path`, no extension, or a code/config extension
  (`.json`, `.yaml`, `.sh`, …). Same reasoning clause 4 already applies as its
  `no-executable-surface` verdict. Residual, stated: a prose edit that claims
  "verified" passes on the claim alone — there was nothing to execute either way.
  Five harness cases in `scripts/smoke/evidence-gate-hook-tests.sh`.

### Changed
- **Gate state moved into `.claude/candor/`** (`last`, `blocked`, per-agent
  suffixes unchanged) and the directory carries a self-ignoring `.gitignore` the
  first time it is created. The bare files `.claude/candor-last` and
  `.claude/candor-blocked` showed up as untracked in every user's `git status` —
  observed in a live repo, and named as "other plugins' scratch" by overseer's own
  acceptance protocol — one `git add -A` away from being committed. A stale bare
  file from 0.3.1 is inert; delete it by hand.

## 0.3.1

### Fixed
- **A bounded clause 4 silenced clauses 1-3.** In 0.3.0 the gate reported one
  verdict per stop and clause 4 ran first, so once a registered task-runner run had
  been blocked at a HEAD (per-HEAD nudge written) — or whenever
  `TASK_RUNNER_STOP_GATE=warn` — every later stop at that HEAD exited 0 before the
  citation, reversal and evidence clauses ran. On master those were three
  independent Stop hooks, each evaluated every stop; the merge lost that for the
  whole of every card. Clause 4 still blocks first and alone; when it is bounded or
  warn-mode it prints and falls through. Six regression cases in
  `scripts/__tests__/gate.test.sh` (clause independence), four of which fail on
  0.3.0. Found by a post-merge review; no harness case had combined a live run with
  a clause 1-3 shape at a second stop.

## 0.3.0

### Added
- **The marketplace's one Stop gate.** `hooks/gate.sh` gains clause 3 (a completion
  claim after edits with nothing executed since — code-architecture's
  `evidence-gate.sh` until now) and clause 4 (a registered task-runner run stopping
  without its recorded gate pass, card counts, per-card control and reviewer records,
  red-team panel or reduction disclosure — task-runner's `completion-gate.sh` until
  now). Both clauses keep their env overrides (`CC_EVIDENCE_GATE`,
  `TASK_RUNNER_STOP_GATE`), their messages and their harnesses
  (`scripts/smoke/{evidence,completion}-gate-hook-tests.sh` now drive this script).
  The three-script namespaced-disarm protocol is gone: one script records WHICH
  clause blocked (`.claude/candor-blocked` now carries the clause name) and skips
  only that clause on its own continuation; clause 4 keeps its per-HEAD nudge.
  (2026-09-14 consolidation plan, §4.2.)
- **The terse reply mode**, merged in from the terse plugin: `hooks/activate.sh` <!-- removed-ok -->
  (SessionStart), `hooks/mode.sh` (UserPromptSubmit), the `terse-output` skill,
  `/candor:level`, `scripts/measure.sh` behind `/candor:check --brevity` (also
  automatic while a level is active), the statusline badge and the MCP catalog
  shrinker. The level file (`~/.claude/terse-mode`) and `CC_TERSE` keep their names,
  so a level set under the old plugin stays set. Dropped with the merge: the
  terse-crew, terse-commit and terse-compress skills, the three crew agents and <!-- removed-ok -->
  `/terse:commit` / `/terse:compress` (the host's `/commit` covers the first). <!-- removed-ok -->

### Changed
- `lane.tsv`: `candor:gate` no longer yields to code-architecture's evidence gate —
  there is nothing left to yield to; rows for the mode hook, `/candor:level` and
  `terse-output`.
- `/candor:check` argument list grows the brevity flags; the candour scan is
  unchanged.

## 0.2.0

### Added
- `hooks/gate.sh` also fires on `SubagentStop`: a subagent's final report goes
  through the fabricated-citation clause before the main thread quotes it. The
  payload's `last_assistant_message` is judged directly; `agent_transcript_path`
  is the fallback. Clause 2 (reversal) disarms for subagents — no user turn there.
  Loop-guard and claim markers are suffixed per agent id (hashed). Seven harness
  cases drive the measured SubagentStop payload shape.
- A span ledger was considered and dropped: the host already writes one transcript
  per subagent under `<session>/subagents/`, which is the cost denominator
  `scripts/turn-cost.sh` lacks — a reader problem, not a new writer.

## 0.1.3

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.1.2

### Changed
- **Every hook entry now declares a `timeout`.** `gate.sh` 15s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.1.1

### Fixed
- One measurement, two numbers: `CHANGELOG.md` said ~3.8k assistant messages
  across 47 transcripts, `hooks/gate.sh:148` said ~3.3k across the same 47 with
  the same two-step resolver. Aligned on the figure in the code comment nearest
  the script that produced it. Recorded as a judgment, not a re-measurement — the
  original run is not reproducible from here.

## 0.1.0 — 2026-08-18

Initial release.

### Added

- `hooks/gate.sh` — a blocking `Stop` hook with two falsifiable clauses.
  Clause 1 fails a turn whose final message cites a `path/file.ext:NNN` that does
  not resolve under `cwd` or points past the file's last line. Clause 2 fails a
  turn that retracts a position ("you're right", "my mistake", "I stand
  corrected") after challenge-shaped pushback that carried no correction of its
  own, when no tool ran between the challenge and the retraction.
  Modes: `CC_CANDOR_GATE=block` (default) `| warn | off`. Fails open on missing
  `jq`, an unreadable transcript, or empty text. One block per distinct final
  message.
- Citation resolver ladder, forced by measurement rather than theory: cwd-relative,
  then a full-suffix match, then the basename. Only a basename that exists
  **nowhere** counts as fabrication. Over 47 real transcripts (~3.3k assistant
  messages) a two-step version flagged mostly ABBREVIATED paths —
  `craft-layer/asset-sourcing/SKILL.md` for a file that really lives at
  `plugins/craft-layer/skills/asset-sourcing/SKILL.md` — which is the
  false-positive class that gets a gate switched off. The accepted residual: a
  real filename cited under the wrong directory now passes silently. Elided paths
  (`plugins/x/.../SKILL.md:74`) are skipped as prose, not resolved.
- `scripts/candor-scan.sh` + `/candor:check` — report-only measurement of a
  session transcript across six axes: the two gated ones plus flattery openers,
  apologies, defensive phrasing and emotional intensifiers. Always exits 0.
  Citations resolve against the transcript's own recorded `cwd`, printed in the
  report — pointing the scan at a session that ran elsewhere previously reported
  78 real paths as missing in a single transcript. The `defensive` axis dropped
  the bare `you asked for` pattern for the same reason: 4 hits on a 719-message
  transcript, all of them neutral back-references. The citation axis is
  backward-looking by nature (it resolves a whole session's history against
  today's tree); the gate is not, and both say so.
- `skills/straight-talk/SKILL.md` — the six orderings the gate cannot check:
  evidence before claim, disagreement before concession, reversal-as-finding,
  "I don't know" plus the settling command, scope honesty, correction without
  performance. Carries the standing table for which of them have teeth.
- `lane.tsv` — territory declaration; the Stop gate yields to
  `code-architecture:evidence-gate` on completion-claim territory, which it does
  not duplicate.
- Three author-time harnesses, 64 cases. `install.test.sh` is the one that would
  catch a plugin working only in-tree: it copies the plugin to a temp directory,
  resolves the hook by expanding `${CLAUDE_PLUGIN_ROOT}` from `hooks/hooks.json`,
  fails if that path lands back inside this repository, and drives it against a
  consumer project that is not a git repository, with full-shape transcript
  entries.
