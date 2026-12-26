---
description: Hunt and CLASSIFY flaky tests — repeated runs across fixed and randomized order, set-diffed into order-dependent / non-deterministic / broken, each with its fix lane.
argument-hint: [--runs N] [--shuffle "<runner flag>"] [--seed N] [--baseline FILE] [--update-baseline]
---

Hunt flaky tests in this project. Resolve the test command first from what the
repo actually uses — `package.json` scripts, `composer.json` scripts, a Makefile
target, `pytest`, `go test ./...`. When several fit (unit and browser suites, say),
ask which, with what each covers and how long it runs; headless, run the one CI runs and name it.

Then run `bash "${CLAUDE_PLUGIN_ROOT}/parts/testing/scripts/flake-hunt.sh" --cmd "<that command>"`
with $ARGUMENTS appended. Always pass `--shuffle` with the runner's own
randomize flag — without it the single most common flake class, order dependence,
is not tested at all:

| Runner | `--shuffle` value | Seed flag the script adds |
|---|---|---|
| vitest | `--sequence.shuffle` | `--sequence.seed=N` |
| jest | `--randomize` | `--seed=N` |
| pytest (with pytest-randomly) | `-p randomly` | `--randomly-seed=N` |
| go test | `-shuffle=on` | `-shuffle=N` (replaces `on`) |
| PHPUnit / Pest | `--order-by=random` | `--random-order-seed=N` |
| RSpec | `--order random` | `--order rand:N` (replaces `random`) |

Failing test names are read from vitest/jest, pytest, go test and PHPUnit/Pest output. A red run
that names no test (RSpec, cargo, `node --test`, a crash) is judged by its exit code, per axis:
NON-DETERMINISTIC (exit 2) when some fixed runs are red, BROKEN (exit 3) when every fixed run is,
ORDER-DEPENDENT (exit 2) when only shuffled runs are red, and "the shuffled axis did not run, or
fails in every order" (exit 3) when every shuffled run is. Exit 2 wins over 3; such a run is never
written to a baseline or excused by one.

For these values every shuffled run gets its own seed, printed on its line, and a
failing shuffled run prints its replay command. `--seed N` (append it to the
arguments) replays exactly that order in every shuffled run: when it fails every
time, the order alone reproduces it, and that seed is the repro to fix against.
Any other `--shuffle` value runs verbatim with no seed, and the report must say
the failing order cannot be replayed.

Report the script's classification verbatim — the classes are the deliverable, not
the count. Three lanes, three different fixes, and guessing between them is the
failure this command exists to end:

- **order-dependent** — shared state between tests. Fix isolation, not the test.
- **non-deterministic** — clock, network or concurrency. Freeze time, stub the
  network, delete the sleep.
- **broken** — failed every run. Not flaky. Read the failure.

Then ask, per flake (AskUserQuestion, four to a call), and change nothing before the answer:
"Fix it (Recommended)" — the lane above, with the files it touches / "Quarantine it" — the suite is
quiet at once and that behavior is untested until the date the user names / "Leave it" — it keeps
failing now and then. Headless: report only. Dispatch the picked fixes down
`ccm-work:test-engineer → ccm-work:task-executor → inline`.

Two things must appear in the report even when nothing is found, because their
absence is what turns a clean run into a false assurance: the N used (a 1-in-50
flake almost never shows at N=5), and whether `--shuffle` was actually passed.
When an order-dependent flake is found, the report also carries its seed.
Never report quarantine as the fix. A flake the user chose to quarantine carries the owner
and date they named in the skip's reason; when that date comes, ask whether to fix or delete it. With neither, quarantine is
deletion wearing a nicer word.
