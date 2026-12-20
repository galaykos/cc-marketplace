# testing

Testing best practices: the test pyramid and what to actually test. Pest/PHPUnit and
Vitest/Jest idioms, and Playwright/Dusk e2e discipline. Factories and fixtures, mocking
boundaries, flaky-test causes and coverage traps.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install testing@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `testing:review` — **retired in 0.10.0** | `/code-review:review` loads `testing-best-practices` for any diff touching tests or untested production code, in one pass with every other matching rubric. The rubric did not change; one listing entry did |
| `/testing:flake-hunt [--runs N] [--shuffle "<runner flag>"] [--seed N] [--baseline FILE] [--update-baseline]` | Hunt and classify flaky tests — repeated runs in fixed and randomized order, set-diffed into order-dependent / non-deterministic / broken, each with its fix lane. `--baseline FILE` exits 2 only on a flake not already in that file; `--update-baseline` rewrites it |

**Agent**: `test-engineer` writes tests, fixtures and coverage-gap reports; `/testing:flake-hunt`
sends its fix list there.

## Scripts

| Script | Reach for it when |
|---|---|
| `scripts/red-proof.sh --test "<cmd>" --files <paths…>\|--commit <sha>` | Proving a regression test guards its fix: reverts the fix, the test must fail, restores the fix byte-for-byte (timeout and interrupt included), the test must pass. Exit 0 proven, 1 passes without the fix, 4 fails with it, 5 could not restore (with recovery commands) |
| `scripts/mutation-lens.sh [--base <ref>]` | Asking whether the changed code's tests would notice a broken line: runs the project's own Infection, Stryker or mutmut on the changed files only and lists surviving mutants. Never installs a tool; exit 3 names the config that would enable one |
| `/testing:flake-hunt … --seed N` | Replaying the exact random order of a failing run; the seed is printed with every randomized failure |

## Hook

| Hook | Event | What it does | Standing |
|------|-------|--------------|----------|
| `protect-tests.sh` | `PreToolUse` on a write to a test path, including a Bash heredoc/echo written to one | Denies a skip/exclusive marker added with no reason on its line (`it.skip`, `test.only`, `xit`, Pest's `})->skip()` / `->only()` / `->skipOnCi()` / `->onlyOn…()` / `->todo()` / `beforeEach()->skip()`, also on the line after `})` in a `.php` file, `@pytest.mark.skip`, `markTestSkipped`, `t.Skip(`, `#[ignore]`, `@Disabled`; a paren-less `pending "…"` only in a Ruby file), and a rewrite that leaves a test file with no tests. A same-line reason comment (`// skip: flaky on CI, #1421`) is accepted — that is the mechanism — and so, since 0.20.0, is a skip whose own message is its reason (`->skip('needs redis')`, `markTestSkipped('Redis extension required')`, `t.Skip("needs docker")`, a bats `skip "…"`); a test's name (`it.skip('adds')`), an empty message or one stand-in word (`todo`, `wip`, `placeholder`) is not. A method defined as `pending` is not Jasmine's skip. An Edit that drops assertion lines or rewrites an assertion's expected literal draws a note to you and the model (a `systemMessage`, never a decision; an ask in interactive modes before 0.19.0), once per file per context: a later weakening of a file already noted there passes silently. `CC_PROTECT_TESTS=off` disables it | **gate** — `permissionDecision: "deny"`; fixtures in `scripts/__tests__/protect-tests.test.sh`. Does NOT block a test weakened rather than skipped (an Edit doing it is only noted), a Pest `->skip(` whose argument is on the next line or an expression condition (`->skip($onCi)`), nor a Bash write through an interpreter, `cp`/`mv`, a `{ …; } > f` group or a path held in a variable (the hook header lists every gap) |
| `test-shape.sh` | `PostToolUse` on `Edit\|Write\|MultiEdit` of a test path | Reads the written test file's **body** and names blocks that may not earn their place: assertion-free blocks, three-or-more near-identical blocks differing only in a literal, and reflection reaches into a non-public member. At most 4 findings per file, 3 files per context. | advisory |

It reports locations, never a verdict, and it deliberately does **not** score a
test count or a test:code ratio — there is no correct ratio, so a threshold would
fire on legitimately dense work and wave through a bloated suite sitting under it.
That reasoning is on the record in
`testing-best-practices/references/proportionality.md` (it was also in the `lean`
plugin's `cost-model` skill until that plugin was removed on 2026-09-14) <!-- removed-ok -->;
naming three specific
shapes at a line is a different claim from scoring a number.

Silence it with `CC_TEST_SHAPE=off`, or `CC_REMIND=off` for every advisory nudge
in this marketplace.

## Example

```bash
/code-review:review tests/Feature/OrderExportTest.php   # loads testing-best-practices
/code-review:review        # reviews the current diff, test rubric folded in
```

The skill also auto-triggers when writing or refactoring tests, keeping advice
pinned to the test stack actually installed (Pest vs PHPUnit, Vitest vs Jest —
resolved from lockfiles, not assumed).

A second skill, **tdd**, carries the workflow: red-green-refactor with
"fail for the right reason" verification, one behavior per cycle, and the
red-green regression proof for bug fixes (test must fail on unfixed code —
revert-fail-restore when the fix already exists). Taskmaster card acceptance
criteria double as the test list.

## Pairs well with

- **task-runner** — its verify commands are only as good as the tests behind them
- **security** — findings often land as regression tests
