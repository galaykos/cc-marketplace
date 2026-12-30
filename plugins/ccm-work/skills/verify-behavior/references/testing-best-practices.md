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
