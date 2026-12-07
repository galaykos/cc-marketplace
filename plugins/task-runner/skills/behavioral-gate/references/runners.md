# Per-runner empty-detection

An empty suite that exits 0 is the canonical false-green, and runners signal "no tests"
differently. `behavioral-gate.sh` is authoritative; this mirrors it. **Fail-closed:** no
positive "N ran and passed" signal is a failure, not a pass, and unparseable output is exit
2. Every run is capped (SKILL.md step 2): a hang is a verdict, not a block. **Red is a fail (0.66.0):** a count
with a non-zero exit is `failing-suite` (exit 2), so each "covered" below needs exit 0 as well; pytest's
stats line (`1 failed, 2 passed in 0.12s`) and PHPUnit's `FAILURES!`/`ERRORS!` read red even under a wrapper that
exits 0; a `3 subtests passed` item and `in 0.12 seconds` end a stats line too. A linter's "Found 3 errors" printed before a green stats line is not a count, nor is prose with no stats line under a wrapper (0.67.1).
Only the matched part of a line counts, so "1 failed attempt" before a stats-shaped tail is prose; pytest-sugar's and
pytest-pretty's `Results (0.01s):` block, one indented `4 passed` per kind, stands in for the stats line (0.67.2). A kind is any one word (a plugin's kind after pytest's own: `1 failed, 3 passed, 1 flaky-retry in 0.12s` reads red); a part right after a count item no part could start from (`job_1 failed, 3 passed in 0.12s`) voids its line, and a `-q` progress line or `Ran N tests` no longer stands in for it (0.67.3). Misses: a voided line loses a red part it holds; a two-word kind before a part is not read. Standing: gate, `behavioral-gate.test.sh` sib py cases.

| Runner | Empty signal | Detection |
|---|---|---|
| `pytest` | exit **5** | exit 5 ⇒ `empty-suite` |
| `node --test` | `tests 0`, no counts, exits 0 | parse executed counts, not `tests N` |
| `jest` | exit 1 "No tests found" **unless** `--passWithNoTests` | that flag masks the signal ⇒ `unverifiable-suite` |
| `vitest` | exits 0 "no test files found" | "no test files" / 0 collected |
| `go test ./...` | `no test files`, exits 0 | covered first: a real result line beats a no-test package |
| `package.json` script (opaque) | no parseable count | fail closed — never a silent pass |
| `vendor/bin/pest`, else `phpunit` | `No tests executed` / `No tests found` | covered needs `OK (N tests`, a non-zero `Tests:`, or `FAILURES!` |
| `cargo test` | `0 passed` on **every** target | covered first (one line per target); `error[E…]` ⇒ `unverifiable-suite` |
| `bundle exec rspec`, else `rspec` | `0 examples` | empty first — one summary line per run |
| `./gradlew test --rerun-tasks`, else `./mvnw test`, else system `gradle`/`mvn` (wrappers first) | `Tests run: 0`, `:test NO-SOURCE`, `did not discover any tests` | covered needs `Tests run: N≥1` or `N tests completed`, else the weak row below; `:test UP-TO-DATE` ⇒ `unverifiable-suite` |
| `--runner '<cmd>::<empty-regex>'` | the caller's regex | escape for a language with no row; the gate still owns not-started (126/127/signal) and timeout (124) |
| `--runner-for <lang> '<cmd>::<empty-regex>'` | the caller's regex, then the row's | REPLACES the row's runner, e.g. a suite only a container runs; `--runner` only adds one. Needs the row's count or a sibling's: `Ran N tests` (unittest, bun), minitest `N runs,`, nextest `N tests run:`, gotestsum `DONE N tests`, a line opening `N passed` (Playwright), pytest `-qq`'s progress line; never the weak row |

**The one weak row.** A green `gradle test` prints no counts, only `BUILD SUCCESSFUL`
(9.7.1, 2026-09-22), so it falls back to *sources exist and the task did not fail*. Past it:
a `--tests` filter, or `failOnNoDiscoveredTests=false` (true by default on 9, so there that
property detects empty, not this gate). `--rerun-tasks` is needed because the gate runs from
a copied checkout carrying `build/`, where a plain `gradle test` executes nothing.

## Adding a runner

Extend `behavioral-gate.sh` and add a row. `--runner`'s residual is the caller's — a regex
that never matches turns an empty suite green and nothing here can tell — so state the
regex in the run report.
