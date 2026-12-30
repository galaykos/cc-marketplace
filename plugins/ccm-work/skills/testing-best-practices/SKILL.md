---
name: testing-best-practices
description: Use when writing, fixing or reviewing tests in any stack — what to test and how much, Pest/PHPUnit, Vitest/Jest with testing-library and msw, Playwright/Dusk e2e, what to mock, coverage, a test that fails only sometimes, only in the full suite or only on some dates. Also when asked to write the test first (TDD, red-green-refactor).
---

## Guides in this skill

When the task fits a row, read that guide first. What this page says about skipping is about its own subject and
does not bind a guide. A `references/...` path inside a guide is relative to that guide's own folder.

| When | Guide |
|---|---|
| Test-first work: red, green, refactor | `references/tdd/guide.md` |

## What to test

Behavior at public boundaries — the HTTP response, the return value, the
emitted event, the persisted row — never private methods, internal state, or
which collaborator got called. The contract: a refactor that preserves
behavior must not break a test. Corollaries:

- One logical assertion focus per test. Several `expect` lines are fine when
  they describe one outcome (status + payload shape); three unrelated behaviors
  under one name are three tests hiding a failure each.
- Test names are specs: `it rejects expired coupons at checkout`, not
  `test_coupon_2`. A red name should say what broke before the body is read.
- Unhappy paths first in review: validation failures, authorization denials,
  empty collections, boundary values. The happy path was manually run anyway.
- Prove a limit by lowering it in the test (configure or inject a cap of 3, write 4),
  never by exceeding a production-sized constant: seeding 100,001 rows to prove a
  100,000-row cap ran a workstation out of memory twice.
- A guard test needs three things, or a planted bug walks past it. Assert HOW the code
  refuses (the error, the status, or the state left unchanged), not only that it did
  not succeed: a silent no-op passes "did not succeed". Assert every field the step
  changes, not only the total. And feed the guard zero, a negative, a fraction and one
  past each side of the limit: with only typical values, deleting the guard stays green.
  Standing: **agent-graded**.

## Pyramid pragmatics

Many millisecond unit/feature tests at the bottom, a handful of e2e at the top.
An e2e test earns its seconds only when integration itself is the risk:
signup-to-first-value, checkout-and-payment, login/SSO. Everything else belongs
a layer down, where failure output names the cause instead of "element not
found". In Laravel the workhorse is the feature test — real HTTP kernel,
container, test database; reserve unit tests for pure logic (money math,
parsers, date rules). Do not unit-test controllers against mocked requests:
integration is that layer's entire job. One rule, proved at two layers, is one
proof and one duplicate — `references/proportionality.md` § duplicate-layer.

## PHP: Pest / PHPUnit

- `RefreshDatabase` is the default: migrate once, wrap each test in a
  transaction. It cannot cover a second connection or code that commits —
  those need `DatabaseTruncation`, as does Dusk, whose browser process
  cannot see inside another process's open transaction.
- Model factories over manual inserts: `Order::factory()->paid()->has(...)`
  reads as intent, survives schema drift, and centralizes defaults in
  states. A `DB::table(...)->insert([...19 columns...])` block is a finding.
- Fake the framework's own edges — `Queue::fake()`, `Mail::fake()`,
  `Storage::fake()`, `Http::fake()` — then assert with `Mail::assertQueued`
  and friends. Mocking mailer/queue internals couples the test to plumbing
  the fake already isolates.
- Scope `Event::fake([OrderShipped::class])` to the events under test; a
  blanket fake silently disables the model observers the code relies on.
- Case tables go in Pest datasets (`->with([...])`) or `#[DataProvider]`,
  not copy-pasted test methods that drift apart one edit at a time.

## JS/TS: Vitest / Jest

- Query the accessible surface: `getByRole('button', {name: /save/i})`,
  `getByLabelText` — fall back to `data-testid` only when no accessible
  handle exists, which is itself an a11y finding.
- Assert what the user sees, not the mechanism: no reaching into component
  state, spying on internal handlers, or snapshotting whole trees (a
  300-line snapshot gets approved by reflex, which asserts nothing).
- Network via `msw` at the fetch boundary — the real client code runs, and
  handlers double as API documentation. Mocking `axios`/`fetch` module-wide
  tests the stub, not the client.
- Async UI through `await findByText(...)` / `waitFor`, never bare timeouts.
- Fake timers: advance with `vi.advanceTimersByTimeAsync`, restore in
  teardown, and never combine frozen timers with a pending real-network
  wait — the response callback is queued behind time that no longer passes.

## E2E: Playwright / Dusk

- Selectors by role/label/text (`getByRole`, `dusk="..."` attributes), never
  CSS chains like `.card > div:nth-child(2)` that break on a class rename.
- Auto-waiting assertions (`expect(locator).toBeVisible()`, `waitForText`) over
  sleeps. Every `sleep(2)` is a flake under load and two wasted seconds
  otherwise; disable animations in the test environment rather than waiting them out.
- Fresh state per test: new browser context/session, seed through factories or
  an API call — not by clicking through the UI to arrange preconditions, which
  makes every test transitively depend on every screen it crosses. Reserve
  UI-driven setup for the one test whose subject IS that flow.

## Mocking discipline

Mock at architectural boundaries you own — the payment-gateway port, the clock,
the outbound HTTP client — and run the real thing everywhere inward. Never mock
the class under test or its value objects. A test that stubs five collaborators
to assert a sixth was called verifies wiring, not behavior: it passes when the
code is wrong and fails when it is refactored — the exact inverse of useful.
When a unit needs that many stubs, the design wants fewer dependencies, not a
better mocking library.

## Determinism

- Freeze the clock: `Carbon::setTestNow()` / `$this->travel()` in Laravel,
  `vi.useFakeTimers()` + `vi.setSystemTime()` in Vitest. Any test that
  computes "now" twice can straddle a second, a month boundary, or DST.
  Injection seams, teardown, DST/leap/ISO-week fixtures, TTL at T±1, zone pinning: `references/clock.md`.
- Seed randomness: Faker with a fixed seed, seeded RNG where code rolls
  dice. A generator that "sometimes" collides on unique emails is a flake
  on a delay timer.
- Order independence: every test builds and owns its state. If the suite only
  passes in file order, shared state is the bug — run shuffled (PHPUnit
  `--order-by=random`, Vitest `sequence.shuffle`) to keep it honest.

## Flaky tests

Root causes are finite: real time, real network, shared mutable state, order
dependence, animation and render races. Each has a fix above — frozen clock, msw or
`Http::fake`, per-test state, shuffled order, auto-waiting assertions. The day a flake appears, ask the
user: fix it now (Recommended: the suite keeps its proof), or quarantine it, with the owner and date
they give in the skip's reason. A quarantine contains it and fixes nothing, and the behaviour goes
unchecked; on the date ask again, fix or delete. Never skip or delete a test on your own. A
retried-until-green test is a
deleted test with extra steps: it still spends CI minutes, can no longer fail,
and teaches the team that red does not mean broken. `/ccm-work:flake-hunt`
classifies a suite's flakes into order-dependent / non-deterministic / broken.

## Coverage traps

Line coverage is a floor, not a target: it proves code ran, not that anything
was checked. Chasing a percentage manufactures assertion-free tests that execute
code and verify nothing. Watch for untested branches in review instead, and
test the suite's teeth on what changed:

    bash "${CLAUDE_PLUGIN_ROOT}/parts/testing/scripts/mutation-lens.sh" [--base <ref>] [--max-seconds N]

It runs the project's own Infection, Stryker or mutmut 3 on the files changed vs
the base (default: the merge-base with the default branch) and prints each survivor
as `path:line — mutator — what survived`, plus the score. A survivor is a missing
assertion with an address: write the test that kills it, or say why the mutant is
equivalent; never weaken the mutator config to clear one. Exit 3 means no tool it can
run: report the config or the reason it names; installing a tool is the owner's call.
Standing: gate where run (exit 1 on a survivor); nothing makes it run.

Too MUCH suite is the other trap, and nothing measures it: every gate around you
pushes test count up and none pushes back. `references/proportionality.md` names
the shapes fat takes, what to protect whatever the ratio says, and why the
delete list is the owner's call.

## Assert behavior, never source text

A test that opens a source file and checks it contains a string is a grep
with a green tick. It passes on code that never runs, breaks on a rename
that changed nothing, and its real subject is the file's spelling.

    // no — passes even if the guard never executes, or the file is dead
    expect(file_get_contents($path))->toContain("prefers-reduced-motion");

    // yes — the guard runs and the outcome is observed
    matchMedia.mock({ reduce: true });
    render(page);
    expect(element.getAnimations()).toHaveLength(0);

The tell: would the assertion still pass if the feature were deleted and
replaced by a comment containing the same words? Then it tests nothing. This
is the dominant failure mode when a suite is written to accompany work rather
than check it — the tests narrate the diff, and are green before the feature
exists. Where behavior genuinely cannot be exercised (build config, a
deploy-only path), assert the OUTPUT of running the thing — the built
artifact, the process exit code — never the input that describes it.

## Anti-patterns

- Asserting implementation: private state, call counts on internals,
  full-tree snapshots nobody reads.
- Mocking the ORM or query builder instead of using the test database.
- Sleeps standing in for waits, in any layer.
- Test interdependence: fixtures mutated across tests, suites that fail
  under shuffle.
- Assertion-free "coverage tests" and tests named `test_it_works`.
- Auto-retry as policy instead of a quarantine list with owners.
- One e2e per user story while the domain logic underneath sits untested.
