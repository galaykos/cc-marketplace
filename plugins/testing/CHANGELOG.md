# Changelog

All notable changes to the testing plugin.

Started at 0.8.0, the release that added this plugin's first hook. Earlier
versions have no entries rather than invented ones — a backfilled history in the
file whose job is history is worse than an honest starting point.

## 0.20.3 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **A worker rejects a finding that is wrong.** It checks each finding against the code, fixes the ones that hold and returns the others with the line that shows why; before, it was told the review's judgment stands. Standing: recorded.
- The TDD loop runs the tests for the code you touched at each step, not the whole suite. Standing: agent-graded.

## 0.20.2 — 2026-12-20

- **`mutation-lens.sh` finds its base after a default-branch rename.** An `origin/HEAD` still naming the old branch stopped it with "HEAD and origin/master share no commit". Standing: gate — `mutation-lens.test.sh`.

## 0.20.1 — 2026-12-20

- **One rule for quarantining a flaky test.** The skill said to quarantine a flake the day it appears and `/testing:flake-hunt` said never to quarantine as the fix. Both now say the same thing: quarantine contains a flake, with an owner and a date in the skip's reason, and by that date it is fixed or deleted. Standing: agent-graded.

## 0.20.0 — 2026-12-19

- **A subagent gets its own weakened-assertion notes and test-shape findings.** `protect-tests.sh`'s once-per-file note and `test-shape.sh`'s bound of 4 findings per file and 3 files were keyed on `transcript_path`, which inside a subagent is the main session's, so a subagent editing a file its parent had been told about heard nothing. Both add the payload's `agent_id` to the key now. Standing: gate — `protect-tests.test.sh` (its subagent case now sends what the host sends: the main session's `transcript_path` plus `agent_id`) and `test-shape.test.sh`, one case each, red on the old key.
- **A skip whose own message is its reason now goes through.** `protect-tests.sh` denied `->skip('needs redis')`, `$this->markTestSkipped('Redis extension required')` under an `if`, `t.Skip("needs docker")`, `@Disabled("…")`, `pending('…')` and a bats or minitest `skip "…"`, though each states why; 5 of the denies in the 2026-12-18 harvest were these. A skip that carries its reason as its message is now a documented skip. Still denied: a test's name is no reason (`it.skip('adds')`, `xit`, `describe.skip`, `.only`), nor is an empty message, one made of punctuation, or one stand-in word (`todo`, `wip`, `placeholder`, `tbd`…); `pending "adds" do` in RSpec is an example's name. The reason is not judged for truth. Standing: gate — `scripts/__tests__/protect-tests.test.sh`; 4 cases fail on 0.19.5.
- **A method defined as `pending` is not a skip.** 0.19.5 exempted calls such as `->pending()`; a definition (`public function pending(): int` with its brace on the next line, `def pending(self):`, a class's `pending(): number {`) under `tests/` still denied. A call to a `pending` the file itself defines (`pending(q)`) still reads as Jasmine's. Standing: gate — same harness; 2 cases fail on 0.19.5.
- **Lane rows for /testing:flake-hunt, tdd and testing-best-practices.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.19.5 — 2026-12-18

- **A method named `pending` is not a skip.** `->pending()`, `.pending()`, `::pending()` (a factory state or a query scope) no longer read as Jasmine's skip call, so a test file using one is no longer denied, through Write or a Bash heredoc. `()=>pending('not ready')` still denies. Standing: gate — `scripts/__tests__/protect-tests.test.sh`.
- **The "Is the test wrong, or the code?" note fires at most once per file per context.** Old transcripts showed up to four repeats for one file in a session. Standing: gate — same harness.

## 0.19.4 — 2026-12-18

- **flake-hunt no longer calls a flaky suite clean when it cannot name the failing test.** Every run's exit code was saved and never read: a suite red one run in three under RSpec, cargo or `node --test`, whose failure lines flake-hunt does not parse, was reported "no flakes detected", exit 0. A red run that names no test is now judged by exit code, per axis: NON-DETERMINISTIC (exit 2) when some fixed runs are red, BROKEN (exit 3) when every one is, ORDER-DEPENDENT (exit 2) when only shuffled runs are red, and "the shuffled axis did not run, or fails in every order" (exit 3) when every shuffled run is; 2 wins over 3 and both print. Such a run never enters a baseline and is never excused by one. A failure line whose bracketed duration changes between runs (`adds (3 ms)`, `adds (4 ms)`) is one test, while a name ending in a time (`TestTimeout/1s`, `test_wait[5s]`) keeps it. An unnamed crash under shuffle beside a named red test is ORDER-DEPENDENT, and a `--seed` replay red in every shuffled run is the repro, exit 2, not a rejected flag. "no flakes detected" is never printed over a red run. Gap-hunt probe TE1 is closed. Standing: gate — `scripts/__tests__/flake-hunt.test.sh` (the probe's nine inputs and each clause; the script as it stood fails twelve).

## 0.19.3 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_PROTECT_TESTS`, `CC_REMIND` and `CC_TEST_SHAPE` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.

## 0.19.2 — 2026-12-09

- **testing-best-practices names the three ways a planted bug walks past a guard test.** Assert how the code refuses (the error, the status or the unchanged state), not only that it did not succeed; assert every field a step changes; feed the guard zero, a negative, a fraction and one past each side of the limit. Why: an outside test of DeadInternetStudios/100x-engineer-skill's property checks planted 92 single-edit defects and 7 survived, 4 because a silent no-op counted as a refusal, 2 because the exposing value was never tried and 1 because no check named a field the step changed (its `docs/verification.md`). Standing: agent-graded; `mutation-lens.sh` survivors point at the same gaps where it runs.

## 0.19.1 — 2026-12-09

- **A `--skip "…"` flag in a test file is no longer read as a skip.** `protect-tests.sh` denied a line such as `run_case --skip "visual-only card"` in a `.test.sh` harness, taking the flag for bats' or minitest's bare `skip "…"`, so harnesses carried a `# reason:` tail on each such line. A bare `skip` right after a `-` (`--skip "x"`, go test's `-skip "TestX"`) is now a flag, in an Edit, a Write and a Bash heredoc or echo; so is `--pending "x"` in a Ruby file, which the RSpec `pending "…"` rule read the same way. A bats `skip "…"`, RSpec's `pending "…"`, `@pytest.mark.skip`, `it.skip(`/`test.skip(` and Pest's `->skip()` still deny, also on a line holding such a flag. Standing: gate — `protect-tests.test.sh`, 12 new cases, 5 of which fail on 0.19.0; 101 pass.

## 0.19.0 — 2026-12-02

- **A weakened assertion is noted in every mode.** `protect-tests.sh` asked in default, acceptEdits and plan modes when an Edit dropped assertion lines or rewrote an expected literal, and noted it in the others. It now notes it in all of them: a `systemMessage` to you and the same text to the model, and the edit goes ahead. git restores the old assertion, and the ask stalled runs left alone. A skip marker with no reason and an emptied test file are still denied. Standing: gate — `protect-tests.test.sh` asserts the note and no decision in four modes; 89 pass.

## 0.18.1 — 2026-11-23

- **test-engineer reaches the rubric skills without a dispatcher.** When no dispatch injects a skill's Read path, the worker now Reads this plugin's skills at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` and another plugin's from its `installPath` in `claude plugin list --json`, falling back to the plugin cache. Only skills matching the detected stack are read, and one it cannot find or is denied is named in its return as not applied. Before, a direct dispatch with no skill-router evidence ran without its rubric and said nothing. A literal `CLAUDE_PLUGIN_ROOT` inside a skill it Reads is read as that skill's plugin root, so scripts a skill names resolve. Standing: recorded; `pc_agent_skill_reach` checks the body names each skill, not that the agent reads it.

## 0.18.0 — 2026-11-21

- **`protect-tests.sh` now asks before an Edit weakens an assertion.** When an Edit or MultiEdit to a test file drops assertion lines (`expect(`, `assert`, `->assert…(`, `self.assert…`, `t.Error/Fatal`, `require./assert.X(`, `.should`, `XCTAssert…`), or keeps an assertion line but rewrites its expected literal (string, number, boolean or null), the hook asks whether the test or the code is wrong. It never denies, because a changed expectation is often the right fix. Under `auto`, `bypassPermissions` and `-p` (any mode other than default, acceptEdits or plan) it warns through `systemMessage` and `additionalContext` instead: an unanswered ask idles a background run and is a deny under `-p`. Why: on deliberately impossible tasks GPT-5 special-cased the tests in 54% of runs (ImpossibleBench, arXiv 2510.20270), and METR found that telling a model not to cheat barely moved its hacking rate (metr.org, 2025-06-05). Re-indenting or renaming the subject stays silent. Standing: gate (ask); `protect-tests.test.sh`, 10 new cases. Misses: a weakening written by Write or Bash, an assertion moved into a helper, a looser matcher (`toBe` → `toBeTruthy`).

## 0.17.2 — 2026-11-17

- **`red-proof.sh`: two runs at once no longer both revert the fix.** Ubuntu 26.04 ships uutils coreutils, whose `mkdir` is not atomic under a race: two concurrent calls on one path both succeeded 10 times in 400 here, so a mkdir lock let two holders in. The lock is now a file bash creates under noclobber (`set -C`, O_EXCL in the shell itself): 0 double holders in 400. Before, both runs reverted and restored the same files at once, so one reported the test passing without the fix. A `.git/red-proof/.lock` directory from an older copy is still read for its pid and broken when that pid is dead.
- Standing: gate (`red-proof.test.sh`, concurrent runs).

## 0.17.1 — 2026-11-16

- **`test-engineer` checks before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.17.0 — 2026-11-14

- **`test-shape.sh` keeps its one-shot markers under `.cc-artifacts/testing/`** when the host passes no plugin data dir (was `.claude/testing/`), through the shared plugin-state block. They start fresh. `.git/red-proof` does not move.
- Standing: gate (`test-shape.test.sh` asserts the markers land in `.cc-artifacts/testing/` behind a `*` `.gitignore`).

## 0.16.1 — 2026-11-11

- **The test-shape harness no longer fails by chance.** Five checks that a block was NOT flagged matched a bare `L<n>` anywhere in the hook's output, which quotes the temp directory's random name; a name holding `L9` failed "Go t.Fatalf counts as an assertion" in CI on master. They now match the label as the hook prints it (`L9 — `). No change to the hook or to what it flags.

## 0.16.0 — 2026-11-10

- **The flake-hunt suggestion is removed.** `hooks/suggest.ts` offered `/testing:flake-hunt` when one test command both passed and failed with no change between. On the owner's machine it was never shown once between 2026-10-25 and 2026-11-10, and the sibling suggestions were accepted 0 times of 16 shown. The plugin ships no hooks module now; the classic hooks are unchanged, `/testing:flake-hunt` still runs when typed, and `CC_SUGGEST` no longer does anything here.

## 0.15.0 — 2026-11-08

- **Mutation lens on the changed files.** New `scripts/mutation-lens.sh [--dir .] [--base <ref>] [--max-seconds N]` runs the project's own Infection, Stryker or mutmut 3 on the files changed vs the base (default: the merge-base with the default branch) and prints each surviving mutant as `path:line — mutator — what survived`, plus the score. Untested lines count as survivors, labelled. It never installs a tool: with none configured it exits 3 and names the config that would enable one. Exit 0 none survived, 1 survivors, 2 usage, 4 the tool failed or ran past the cap. `testing-best-practices` now says how to run it and what to do with a survivor, in place of the line that only named the tools. Standing: gate where run; `scripts/__tests__/mutation-lens.test.sh`, 57 checks with fake tools; each tool's output shape was checked against a real run (Infection 0.35.9, Stryker 10.1.1, mutmut 3.8.1). mutmut 2 is detected and not run.
- **red-proof: does the test guard the fix?** New `scripts/red-proof.sh --test "<cmd>" (--files <paths…> | --commit <sha>) [--timeout N]` reverts the fix in the working tree, runs the test (it must fail), restores the fix and checks it is byte-identical, untracked files included, then runs the test again (it must pass). The index is never touched. A hung test is killed at `--timeout` with its process group, and a signal to the script restores the fix before it exits. Exit 0 proven, 1 the test passed without the fix, 2 usage, 3 nothing reverted (or interrupted and restored), 4 the test failed with the fix, 5 could not restore cleanly: the backup stays under `.git/red-proof/` and the exact restore commands are printed. With `--commit`, paths that look like tests are kept. Standing: gate where run; `scripts/__tests__/red-proof.test.sh`, 93 checks, among them a hanging test, a SIGTERM mid-run and untracked files.
- **A failing shuffled order can be replayed.** `/testing:flake-hunt` gives each shuffled run its own seed through the runner's seed flag (PHPUnit/Pest `--random-order-seed`, Jest `--seed`, Vitest `--sequence.seed`, pytest-randomly `--randomly-seed`, go `-shuffle=N`, RSpec `--order rand:N`), prints the seed on the run's line and a replay command for a failing run; `--seed N` replays that order in every shuffled run. Another `--shuffle` value runs as before, with no seed. Standing: gate; `scripts/__tests__/flake-hunt.test.sh`, 13 new checks.
- The `tdd` skill points at `red-proof.sh` for the revert-then-restore proof; the README lists the new scripts and `--seed`.
- **red-proof cannot lose a fix to a second run, a reused pid or a deleted copy.** One run per repository: an atomic lock (`mkdir`) in `.git/red-proof/`, held to exit; a lock whose holder is dead is taken over. A backup marked reverted is checked before any pid, always prints its restore commands and exits 5; red-proof no longer advises deleting a backup. The backed-up paths are listed in memory, so a copy deleted mid-run fails verification with exit 5 instead of reading as "absent before". The reverted marker is cleared as soon as the restore is verified, so a kill during the green run no longer offers an old backup over newer edits. `--commit` builds its patch with `git diff-tree`, which no `diff.noprefix` or `diff.context` setting reaches, and reads file names NUL-separated, so a tab or a quote in a name no longer leaves the file unreverted. What the test leaves running in its process group is killed when it exits. The default `--timeout` is 50 s (was 600), so both runs fit Claude Code's 2-minute Bash timeout; with the fix reverted, an interrupt kills the test without the 1 s grace. Standing: gate where run; the 93 checks above include two concurrent runs, SIGINT and SIGHUP, a backup copy deleted mid-run, a `--commit` that adds, deletes, renames and chmods with a binary, `diff.noprefix=true`, `diff.context=0` and an odd file name.
- **mutation-lens stops a tool gently and refuses Stryker `inPlace`.** At `--max-seconds` or on an interrupt the tool's process group gets SIGINT, 10 s, SIGTERM, 2 s, then SIGKILL (was SIGTERM, 3 s, SIGKILL, and an immediate SIGKILL on an interrupt), and the report names the files to `git diff`. A Stryker config with `inPlace: true` is not run (exit 3 when no other tool runs): it mutates the sources themselves, and a run cut short can leave a mutant in them. A renamed and edited file is in scope (`--no-renames`). mutmut runs only with a `[tool.mutmut]` table or `setup.cfg [mutmut]`, as Infection runs only with its config. Standing: gate where run; cases in the 57 checks above.
- **flake-hunt's generated seeds stay within `--seed`'s range**, 1 to 999,999,999; before, about 7% of printed replay commands were refused. `/testing:flake-hunt`'s argument hint and README row now show `[--seed N]`. Standing: gate; a harness case feeds the largest of 60 generated seeds back through `--seed`.

## 0.14.3 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/flake-hunt.sh`; `hooks/protect-tests.sh`, `hooks/test-shape.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain. `--help` of `scripts/flake-hunt.sh` no longer prints the history prose; usage, flags and exit codes are unchanged.

## 0.14.2 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/protect-tests.sh`, `hooks/test-shape.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-testing.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.14.1 — 2026-10-26

- **The skipped-test deny is shorter; what it denies is unchanged.** It says what was blocked and why in one sentence, then the same-line reason that lets a skip through and `CC_PROTECT_TESTS=off`. Gate: `protect-tests.test.sh` pins the text.

## 0.14.0 — 2026-10-25

- **The flake-hunt suggestion counts every main-loop call that could change the code as a change.** Until now only a successful `Write`, `Edit`, `MultiEdit` or `NotebookEdit` did, so the commonest loop, fail → fix through `Bash` or a subagent → pass, read as a flake. Now anything but a read-only tool or a test run counts: a `Bash` command, an MCP tool, an `Agent` dispatch, and a test command chained after another step (`sed -i … && npm test`); `cd`/`export`/`echo` steps and a pipe after the run do not. Cost: a real flake with such a call between its runs is not offered. Gate: `tests/suggest.test.ts`, three new cases, each red against 0.13.3.
- **Next-step suggestion counts.** Each suggestion the prompt box reports shown adds one to `suggest.<transition>.shown`, and your next prompt adds `.accepted` (it sent the suggested command) or `.passed`, in this plugin's own `$.store` key `outcomes`; counts only, never text. `scripts/mod-outcomes.sh` in the marketplace repository prints them. Standing: gate for the counting (kit tests), recorded for what a count means.
- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally.

## 0.13.3 — 2026-10-15

### Fixed
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/testing:flake-hunt`'s `flake-hunt.sh` line passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.13.2 — 2026-10-14

### Changed
- **`testing-best-practices`: prove a limit by lowering it, never by exceeding a
  production-sized constant.** A task asked a worker to prove a 100,000-row cap; it seeded
  100,001 rows, the query ran away and the machine ran out of memory twice. The rule now sits
  under "What to test": configure or inject a small cap (3) and write one past it (4).
  Standing: agent-graded, prose the model reads; no hook or harness checks a test's size.

### Fixed
- **`protect-tests` no longer reads a quoted word after `pending` as a skip outside Ruby.**
  The paren-less arm matched `pending '<x>'` in any test path, so a bash harness whose stub
  took a mode string (`stub_checks pending 'build'`) was denied as a skipped test. Paren-less
  `pending "…"` is RSpec's alone, so that arm now reads `*.rb` files only; `pending(` (Jasmine,
  Jest, RSpec), `xit(`, `xit "…" do` and paren-less `skip "…"` still deny everywhere.
- **Pest's chained skip is now read.** `})->skip()` and `test('…')->only()` passed silently:
  the `.skip(` arm wants a dot, and Pest chains with `->`. Both now deny without a same-line
  reason, also past chained calls (`})->with([1, 2])->skip()`, `})->group('slow')->only()`).
  A Collection or query builder spells the same methods, so `->only` must have empty
  parentheses and `->skip(` must carry Pest's own argument: none, a quoted reason, a closure
  or `true`/`false` (`->skip(2)`, `->skip(count($header))`, `->skip(self::OFFSET)` and
  `->only(['id'])` stay silent). Pest's named helpers have no Collection twin, so they deny
  with any argument: `->skipOnCi()`, `->skipLocally()`, `->skipOnWindows()`,
  `->skipOnPhp('>=8.0.0')`, `->onlyOnLinux()`, `->todo()`, and the file-level
  `beforeEach()->skip()`; a Collection's `->skipWhile(…)` stays silent. Residual: Pest's own skip message does not count as the
  reason (a same-line comment does), and missed are an argument on the next line, a
  condition spelled as an expression (`->skip($onCi)`), `it('x', fn () => …)->skip()`, and a
  chained call whose argument holds parentheses.
- Standing: gate. `protect-tests.test.sh` gains twenty-two cases (69); "bash harness: a stub's
  quoted pending mode is not a skip", "bash harness: a line-leading pending call is not a
  skip", "Pest })->skip() denies", "Pest test('…')->only() denies", "Pest })->skip('reason')
  denies", "Pest })->skip(fn () => …) denies", "Pest })->skip(true, …) denies", "Pest
  })->with([…])->skip() chain denies", "Pest })->group('slow')->only() chain denies" and the
  seven named-helper cases ("Pest })->skipOnCi(); denies" … "Pest beforeEach()->skip();
  denies") fail against the hook before this change.
- **A Pest skip on the line after `})` is read (2026-10-15).** A chain split after the closure
  puts `->skip()`, `->only()` or a named helper on a line that opens with `->`, and it passed
  silently. In a `.php` test file that line is now read with the same argument shapes, so a
  Collection's `->skip(2)` on a continuation line stays silent; a scheduler's
  `->skip(fn () => …)` there denies (a same-line reason comment clears it). Standing: gate.
  `protect-tests.test.sh` gains four cases (75): "Pest ->skip() on the line after }) denies"
  and "Pest ->with([…]) then ->skipOnCi() on the next lines denies" fail before; "a
  Collection's ->skip(2) on a continuation line is not a Pest skip" and "a continuation-line
  ->skip() outside a .php file is not read as Pest" stay silent.
- **On Bash, the in-command `cd` test drops heredoc bodies with the shared scan.** The test
  used a one-line awk, also copied into three other plugins. That awk opened a body at a `<<`
  inside quotes or after a `#`, read one heredoc per line, cut a delimiter at its first
  non-word character and dropped an unterminated body to the end. It now calls
  `cc_strip_heredoc_bodies cd` (`templates/blocks/heredoc-bodies.md`, command-guard's
  scanner). That scan keeps every line after a `<<` it cannot place (inside `${ }` or `$[ ]`
  too), and every line of a body whose terminator is indented, blank-padded or missing, so a
  `cd` there now skips relative targets (a miss, never a wrong file). Mode `cd` also keeps a
  body this shell runs, so `. /dev/stdin <<'EOF'` holding `cd packages/api`, then
  `echo "it.skip('x')" > a.test.js`, no longer judges `<cwd>/a.test.js`, the wrong file; a
  `cd` in a body a named subshell runs (`bash <<EOF`) still moves nothing, and nor does one
  in the body of a second heredoc on one line. No verdict change on 2,611 distinct `<<` Bash
  commands from local transcripts, and the cd test reads the same on all 1,111 that hold a
  `cd` word. Standing: gate — `pc_shared_blocks` holds the copy byte-identical;
  `protect-tests.test.sh` gains two cases (71) and "cd: a cd in a body sourced into this
  shell skips a relative target" fails before; `test-shape.test.sh` passes unchanged.

## 0.13.1 — 2026-10-14

### Fixed
- **Pest's `test()->` helper no longer opens a test block in `test-shape`.** In Pest,
  `test()` with no argument returns the running test case, so a `test()->account` line in a
  `beforeEach` or a test body was read as a new test: the file split into hollow blocks and
  the hook reported assertion-free tests that asserted. A `test(`/`it(`/`describe(`/`context(`
  opener now needs an argument on the same line. Residual: an opener whose title starts on
  the next line (`it(` alone on its line) is no longer seen. Harness case 5e in
  `test-shape.test.sh` pins it ("silent on Pest's test()-> helper" fails against 0.13.0);
  its sibling keeps `test('…'`, `it("…"` and `test(title,` opening.

## 0.13.0 — 2026-10-08

- **A flake-hunt suggestion (Claude Code ≥ 2.1.291).** A hooks module, `hooks/suggest.ts`, offers `/testing:flake-hunt` in the idle prompt box (Tab accepts, nothing runs until you send it) at the end of a turn in which one test-runner command has both passed and failed in this session with no successful `Write`/`Edit`/`MultiEdit`/`NotebookEdit` between, once per command per session, silent under a live phase sentinel and `CC_SUGGEST=off`. `hooks/cc-kit.ts` is a byte copy of the shared mod kit. Six cases in `tests/suggest.test.ts`. Not seen: an edit made through `Bash`; a non-zero exit as a live CLI reports it.

## 0.12.3 - 2026-10-05

- **Hook comments cut to contract and limits; behaviour unchanged except `protect-tests`' `cd` fix below.** The shared blocks in `hooks/protect-tests.sh` and `hooks/test-shape.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. Both hooks parse to the same code as before, compared by bash's own parser with comments ignored, apart from the fix below.
- **`protect-tests` no longer refuses a test write after a `cd` it did not recognise.** After `if cd t; then`, `builtin cd t`, `CDPATH= cd t` or zsh's `chdir t` it resolved a relative `cat > foo.test.js` against the session's directory and read a skip kept in `t/foo.test.js` as new. Any `cd`, `chdir` or `pushd` word outside a heredoc body, a quoted one included, now skips relative targets: a miss, never a wrong file.
- The `test-engineer` agent's code-shape rule adds required call order to the docblock facts a signature cannot state (units, ownership, what throws). Its effect on what the agent writes is unmeasured.

## 0.12.2 - 2026-10-01

- The shared Bash-write parsers end a command at a lone `&`. Text a command writes after a backgrounded one is now read (`sleep 1 & echo "<text>" > f` was skipped), and a heredoc body is no longer judged as the content of a file a later command on the same line writes (in `cat <<EOF & echo done > log.txt` the body was attributed to `log.txt`). `protect-tests` carries both updated blocks.
- Not read: text in a command that a `&` inside `$(( ))` or `${ }` ends early.

## 0.12.1 - 2026-10-01

- `protect-tests` carries the updated shared Bash-write parser: the shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect (`sed -i … tsconfig.json 2>/dev/null` used to yield `2>/dev/null`), and recognises GNU `--in-place[=SUF]` and BSD `-I`.
- What the guard judges on Bash is unchanged: heredoc bodies and `echo`/`printf` text. The result of a `sed -i` edit is still not read.

## 0.12.0 - 2026-09-30

- **Off-switches are now `/config` options:** `cc_protect_tests`, `cc_remind`, `cc_test_shape`, under `/config` (or `/plugin configure testing`), each with today's default. The environment variable (`CC_PROTECT_TESTS`, `CC_REMIND`, `CC_TEST_SHAPE`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.
- **Hook state moved out of your repo.** When the host sets `CLAUDE_PLUGIN_DATA`, the test-shape one-shot markers live under `${CLAUDE_PLUGIN_DATA}/<project-key>/testing/` instead of `.claude/testing/`. An existing in-repo dir is left in place and stays ignored (it carries its own `.gitignore`); delete it by hand if you like. Without the variable, nothing moves.

## 0.11.2 - 2026-09-29

### Fixed
- **`protect-tests` never saw a test file written through Bash.** The host steers writes through Bash (`cat > f <<EOF`), and the matcher named only the write tools, so a heredoc adding `it.skip(` to a test file was never judged. The matcher now includes `Bash`: each heredoc body or `echo`/`printf` argument text whose pipeline writes a test path is judged exactly as a Write of that path. Old text is the file on disk; new text is the written text for `>`, and the file on disk plus the written text for `>>`/`tee -a`, so an append never reads as emptying the file. Text fed to a command that writes no file (`node - <<EOF`, `pytest <<EOF`) is not read. The two extractors are the shared blocks `templates/blocks/bash-write-targets.md` and `bash-write-chunks.md`, pasted verbatim.
- Chunks of one command compose per target, so `echo "// generated" > a.test.ts && cat >> a.test.ts <<EOF` is judged on the file it leaves, not as an emptying. A `~/` target expands to `$HOME`.
- NOT caught on Bash, also listed in the hook header: interpreter writes (python `open()`, php `file_put_contents`), `cp`/`mv`/`install` of a prepared test file, `{ …; } > f` groups, a path held in a variable, a here-string, printf format substitution, `sed -i`/`perl -i` edits, a second heredoc opened on one line, any target after a pipeline's first, emptying with no chunk text (`: > a.test.ts`, `truncate -s0`), a file written across several calls, a relative target in a command holding a `cd` (skipped rather than resolved wrongly), and a `>>` inside a quoted echo string. `rm` of a test file stays command-guard's.
- Latency, measured on `git status && ls -la src | grep foo`: non-write Bash: 16.6 ms median, 19.5 ms max (20 runs). A Bash call with no write target exits before any chunk is read.
- The README's assertion count went stale (24 stated, 30 real) and is replaced by a pointer to the harness.

## 0.11.1 - 2026-09-25

### Changed
- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

## 0.11.0

### Fixed
- **`test-shape` detected nothing in Python, Go or Ruby.** The path glob admitted `*_test.py`, `*_test.go` and `*_spec.rb`; the block-opener vocabulary matched only JS and PHP, so all three found zero test blocks and the hook stayed silent — the same output a clean file produces, which is why nobody noticed. `is_opener()` now reads `def test…`, `func Test…` and RSpec's paren-less `it "…" do`, and the assertion vocabulary gains pytest's bare `assert` statement, Go's `t.Error`/`t.Fatal` and testify's `require.`/`assert.`, and RSpec's `expect { }`/`is_expected`/`should` forms. Declared skips in those languages live in the block BODY or on the decorator line above rather than on the opener, so exclusions are now tested against every line of a block; Go's `TestMain` is excluded outright. The header's LIMITATION section now separates the two vocabularies and says which failure each produces — a missing OPENER dialect reads as *no test file*, a missing ASSERTION dialect reads as assertion-free — and names the dialects still absent (JUnit, Rust, C++, Elixir).
- **`protect-tests` let every paren-less Ruby skip through.** `xit "adds" do`, `pending "…"` and a bare `skip "…"` are how RSpec, minitest and bats spell a skip, and every Ruby arm of the matcher required a `(`. They deny now when followed by a quote; `items.skip 2` still does not, and the same-line-reason escape still clears them.
- **A payload `cwd` that no longer exists is no longer rebuilt.** `test-shape` ran `mkdir -p` on it, recreating a deleted project tree to hold its own state file. It now requires `[ -d "$cwd" ]` and resolves its state dir through `git rev-parse --show-toplevel`, so one repository gets one bound instead of one per working directory.

## 0.10.3

### Fixed
- **`flake-hunt --help` documented a class the script never emits.** Its header taught
  `leaky` ("passes alone, fails in the full suite") as the third shape, while the script
  classifies into `BROKEN` / `NON-DETERMINISTIC` / `ORDER-DEPENDENT` — the same
  invented-taxonomy defect 0.8.3 fixed in the README, still live in the file `--help`
  prints. A user reading `--help` looked for a class no run can produce.
- **The no-shuffle hint gave the opposite pytest flag to the command's own table.** The
  script suggested `"-p no:randomly" inverted`, which DISABLES randomization;
  `/testing:flake-hunt`'s runner table says `-p randomly`. The script now matches the table.
- `--update-baseline` is a real flag and was documented nowhere. The README row and the
  command's `argument-hint` now name it, alongside what `--baseline FILE` actually does
  (exit 2 only on a flake that is not already in the file).

## 0.10.2

### Changed
- **`protect-tests` is now declared in `lane.tsv`.** It can deny a tool call, and until now the marketplace's territory gate could not see it — 14 hooks could return a permission verdict and only 3 were declared.

## 0.10.1

### Fixed
- **`protect-tests` denied ordinary code in two languages it deliberately covers.** An
  unanchored `.skip(` matched `list.stream().skip(1)` in a `*Test.java` and
  `items.iter().skip(2)` in a `*_test.rs`; a first fix that allowed trailing letters
  after the keyword still matched `iter` inside `items.iter()`. The pattern now requires
  a word-bounded test keyword (`it`, `test`, `describe`, `context`, …) with optional
  chained calls, which still catches `it.each([1]).skip(`.
- **The documented escape hatch failed when it was used.** A reasoned new skip was
  denied if the same hunk carried a pre-existing unreasoned marker through unchanged,
  because every marker line in the new text was judged rather than only the added ones.
- The README documents the hook, its standing and `CC_PROTECT_TESTS`; the 0.10.0
  changelog section was duplicated.
## 0.10.0

### Added
- **`protect-tests`, a PreToolUse guard against fake green.** It denies an edit that
  adds a skip or exclusive marker to a test file with no reason on the same line
  (`.skip`, `.only`, `.todo`, `xit`, `xdescribe`, `@pytest.mark.skip`,
  `markTestSkipped`, `t.Skip(`, `#[ignore]`, `@Disabled`, `@Ignore`), and an edit that
  rewrites a test file into one with no tests left. Skipping the failing test is the
  best-documented way a run reports success it did not earn, and it is invisible in a
  summary: the suite passes and the count quietly drops. The reason requirement is the
  whole mechanism — a quarantined flake has one (`it.skip('…') // skip: flaky on CI,
  #1421`, which this allows), a fake-green skip does not. It does not catch a test
  weakened rather than skipped; that stays agent-graded. `CC_PROTECT_TESTS=off`
  disables it; `scripts/__tests__/protect-tests.test.sh` drives 24 cases — including
  the regression a branch review caught before merge: an unanchored `.skip(` matched
  `list.stream().skip(1)` in Java and `items.iter().skip(2)` in Rust, denying ordinary
  edits in two languages this hook deliberately covers.

### Removed
- **`/testing:review` is retired.** `/code-review:review` loads `testing-best-practices`
  for any diff touching tests or untested production code, in one pass with every other
  matching rubric — the fan-in this command handed its whole scope to anyway. The rubric
  did not change; one listing entry did. `/testing:flake-hunt` stays: it runs a suite
  repeatedly and classifies failures, which no fan-in does.

## 0.9.2

### Changed
- **`.claude/testing/` ignores itself.** The directory now writes a self-ignoring `.gitignore` (`*`) the first time a hook creates it. Plugin state under the user's `.claude/` showed up as untracked in `git status` in every repo without a hand-written ignore line — observed live, and named by overseer's acceptance protocol as "other plugins' scratch" — one `git add -A` away from being committed. One harness assertion per plugin. (`hooks/test-shape.sh`.)
- A header comment no longer cites the removed `lean` plugin's hook. No behaviour change.

## 0.9.1

- `README.md` and the `hooks/test-shape.sh` header no longer point at the `lean` plugin's
  `cost-model` skill as a live source — that plugin was removed from the marketplace on
  2026-09-14; `testing-best-practices/references/proportionality.md` carries the same
  refusal of a count/ratio threshold. No behaviour change.

## 0.9.0

### Added
- `testing-best-practices/references/clock.md` — the clock as an injected boundary
  and what each global freeze does NOT reach (`Carbon::setTestNow` vs `time()`, the DB's
  own `CURRENT_TIMESTAMP`; Vitest fake timers vs `queueMicrotask`, and `waitFor` not
  detecting them), per-test teardown, DST / month-end / leap-day / ISO-week / epoch
  boundaries as named fixtures, why `sleep` is never a synchronisation primitive and
  the replacement per wait shape, TTL assertions at T−1 / T / T+1 with whole-second
  freezes, and CI zone pinning plus the hostile-zone second run. Cited from the
  "Determinism" section in one line; loaded only when the skill fires. Written from
  training knowledge, not a live re-read — its stamp says so.

## 0.8.10

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.8.9

### Changed
- `lane.tsv` rows for this plugin's chassis-generated artifacts are now rendered by
  `scripts/generate.sh` from `lane` keys on its `.chassis.json` objects (a
  `# generated:start` … `# generated:end` block) instead of being typed by hand —
  same territory, trigger and yields_to; `generate.sh --check` fails if the two drift.
  `/testing:review` had no lane row before: it now declares `test-code-review`
  (phase review, yields to `code-review:code-reviewer`) — a new row, not a lift.
  No behaviour change for a user of the plugin.

## 0.8.8

### Changed
- **Worker agents default to no comment.** The "Code shape" section no longer says
  "match the surrounding file's comment density". The default is no comment; a comment
  is one line for a fact the code cannot show, a docblock that repeats the signature is
  deleted, and only a house style stated in the project's CLAUDE.md overrides it. The
  matching hooks (deny lanes and the 0.4:1 ceiling) ship in code-review.

## 0.8.7

### Changed
- **`tdd` names the tautology tell and the seam rule.** A test whose assertion
  recomputes the expected value the way the code does passes by construction and
  red-before-green never catches it; expected values come from an independent source.
  The test list now names the seam each behavior is tested at, confirmed with the
  user in ad-hoc work and taken from the card's `Verify` line in a taskmaster run.
  Both drawn from a 2026-09-02 review of mattpocock/skills; unmeasured.

## 0.8.6

### Fixed
- **The flaky-cause → fix mapping is restored.** `d69678a` compressed six sections
  to stay at the 150-line ceiling and its message claimed "no rule was dropped";
  four things went, and this was the substantive one — the only text pairing each of
  the five root causes with its remedy (frozen clock, msw or `Http::fake`, per-test
  state, shuffled order, auto-waiting assertions). Also restored: "animation and"
  render races in the cause list, "not a better mocking library" as the rebuttal to
  the obvious wrong response, and "rather than waiting them out".

## 0.8.5

### Changed
- **Every hook entry now declares a `timeout`.** `test-shape.sh` 15s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.8.4

### Changed
- **`test-engineer` regenerated from the shared worker template**: reviewer
  findings are now confirmed against the code before any change lands — the
  template previously forbade re-opening the review without distinguishing
  verification of the finding from re-litigation of it.

## 0.8.3

### Fixed
- The `/testing:flake-hunt` row added to the README in 0.8.2 described a command
  that does not exist: it advertised `[files-or-diff]` when the script takes
  `[--runs N] [--shuffle "<flag>"] [--baseline FILE]` and exits 3 on a bare path,
  and it invented a four-class taxonomy ("order dependence, shared state, timing,
  isolation-halt") where the command classifies into three (order-dependent /
  non-deterministic / broken). "isolation-halt" appeared nowhere else in the
  plugin. A user following that row got exit 3 and never saw the listed classes.

## 0.8.2

### Fixed
- The README Commands table and the plugin.json description both omitted
  `/testing:flake-hunt`, which has shipped since 2026-08-02 with its own script
  and CI harness. A user reading either surface could not discover it. Both now
  name it.

## 0.8.1

### Fixed
- **The assertion vocabulary missed whole dialects**, so correct tests were reported
  as "no assertion: the block runs code and proves nothing" — chai should-style
  (`user.name.should.equal(...)`) and ava/tape/node:test (`t.is`, `t.throws`). The
  hook's own LIMITATION admitted only the narrower project-helper case, so the
  residual as written was smaller than the real one. Found by an adversarial audit
  on 2026-08-18. Both dialects added, two silence fixtures pin them, and the
  limitation now says plainly that a dialect absent from the list reads as
  assertion-free and the fix is to add it — not to widen to any function call.

## 0.8.0

### Added
- **`hooks/test-shape.sh`** — a `PostToolUse` advisory that reads a written test
  file's **body**. Until now nothing in this marketplace did: every mechanism
  touching test redundancy read a surrogate instead — the card's Verify line as
  text, the runner's collected count (which only reports at zero), the
  comment:code ratio, or a reviewer's judgment of prose, whose own reference file
  opens "Standing: agent-graded. No script measures this." A suite of twenty
  assertion-free blocks therefore passed every gate the repo ships, and each gate
  was correct to pass it.

  It names three shapes at a `path:line`, each a text fact rather than a judgment:
  a test block with no assertion token; three or more blocks that are identical
  once digit runs and quoted strings are blanked; and a block reaching a
  non-public member by reflection. At most 4 findings per file and 3 files per
  context, keyed on the transcript so a subagent gets its own budget.

  **Standing: advisory** — `additionalContext` is not a blocking key and the hook
  exits 0 on every path. There is deliberately **no** test-count or test:code
  ratio threshold: `lean`'s `cost-model` skill and
  `testing-best-practices/references/proportionality.md` both refuse one on the
  record, because there is no correct ratio — a number fires on legitimately
  dense work and waves through a bloated suite sitting under it. Naming a
  specific shape at a line is a different claim from scoring a count.

  Silence with `CC_TEST_SHAPE=off`, or `CC_REMIND=off` for every advisory nudge
  in this marketplace.

  Known gaps, stated in the hook header rather than left for a reader to find: it
  cannot see test count growing faster than behaviour count (one file, no diff —
  that stays agent-graded); it cannot see the same rule proved at three layers,
  because those blocks live in different files and each asserts something real;
  an assertion hidden in a helper named neither `assert` nor `expect` reads as
  assertion-free; and its own token cost is unmetered, because
  `scripts/context-budget.sh` measures the dynamic channel with a synthetic
  `Edit` that never targets a test path.

- **`scripts/__tests__/test-shape.test.sh`** — 14 cases, picked up by the shared
  CI step. The silence cases carry as much weight as the findings: an advisory
  that always fires is noise a reader learns to skip. Two false positives were
  found and fixed while writing it — `describe()`/`context()` have no assertion
  by construction and were flagging every correctly written Vitest file on its
  outermost line, and the last block in a file absorbs its class's closing braces,
  so the Nth of N identical tests never joined its own duplicate group.
