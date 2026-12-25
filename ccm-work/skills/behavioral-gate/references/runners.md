# Per-runner empty-detection

An empty suite that exits 0 is the canonical false-green, and runners signal "no tests"
differently. `behavioral-gate.sh` is authoritative; this mirrors it. **Fail-closed:** no
positive "N ran and passed" signal is a failure, not a pass, and unparseable output is exit
2. Every run is capped (SKILL.md step 2): a hang is a verdict, not a block. A red run fails even when a
wrapper (a package.json script, `--runner`, `--runner-for`) exits 0 over the runner's own red summary. The
script's header lists the reds it misses.

## A suite that runs only in a container

Replace the built-in runner with `docker exec` and the container's name from `docker ps`:

```
--runner-for php 'docker exec -w "/app/$BG_TREE_REL" <container> timeout 1700 vendor/bin/pest::No tests found'
--runner-for js 'docker exec -w "/app/$BG_TREE_REL" <container> timeout 1700 npx vitest run::No test files found'
```

- `/app` stands for the folder where the container mounts the repo root. The single quotes leave
  `$BG_TREE_REL`, the isolated tree, for the gate to expand.
- `docker compose exec` finds no running service there: compose names a project after the folder it
  runs in, and the gate runs in the isolated tree. It works when the compose file sets `name:`.
- The `timeout` runs inside the container, because the gate's own cap ends the client and not the suite.

## The table

| Runner | Empty signal | Detection |
|---|---|---|
| `pytest` | exit **5** | exit 5 ⇒ `empty-suite` |
| `node --test` | `tests 0`, no counts, exits 0 | parse executed counts, not `tests N` |
| `jest` | exit 1 "No tests found" **unless** `--passWithNoTests` | that flag masks the signal ⇒ `unverifiable-suite` |
| `vitest` | exits 0 "no test files found" | "no test files" / 0 collected |
| `go test ./...` | `no test files`, exits 0 | covered first: a real result line beats a no-test package |
| `package.json` script (opaque) | no parseable count | fail closed — never a silent pass |
| `vendor/bin/pest`, else `phpunit` | `No tests executed` / `No tests found` | covered needs `OK (N tests`, a non-zero `Tests:`, or `FAILURES!` |
| `cargo test` | `0 passed` on **every** target and no red summary | covered first (one line per target); `error[E…]` ⇒ `unverifiable-suite` |
| `bundle exec rspec`, else `rspec` | `0 examples` | empty first — one summary line per run |
| `./gradlew test --rerun-tasks`, else `./mvnw test`, else system `gradle`/`mvn` (wrappers first) | `Tests run: 0`, `:test NO-SOURCE`, `did not discover any tests` | covered needs `Tests run: N≥1` or `N tests completed`, else the weak row below; `:test UP-TO-DATE` ⇒ `unverifiable-suite` |
| `--runner '<cmd>::<empty-regex>'` | the caller's regex and no red summary | escape for a language with no row; the gate still owns not-started (126/127/signal) and timeout (124); a regex `grep -E` cannot read, or one matching an empty line and ordinary text (`.*`), is a usage error (exit 3); a broad one that misses an empty line (`.`) is accepted and reads every run with output empty |
| `--runner-for <lang> '<cmd>::<empty-regex>'` | the caller's regex, then the row's | the same regex refusals as `--runner` (exit 3). REPLACES the row's runner, e.g. a suite only a container runs; `--runner` only adds one. Needs the row's count or a sibling's: `Ran N tests` (unittest, bun), minitest `N runs,`, nextest `N tests run:`, gotestsum `DONE N tests`, a line opening `N passed` (Playwright), pytest `-qq`'s progress line (an `F` or `E` there reads red); never the weak row |

**The one weak row.** A green `gradle test` prints no counts, only `BUILD SUCCESSFUL`
(9.7.1, 2026-09-22), so it falls back to *sources exist and the task did not fail*. Past it:
a `--tests` filter, or `failOnNoDiscoveredTests=false` (true by default on 9, so there that
property detects empty, not this gate). `--rerun-tasks` is needed because the gate runs from
a copied checkout carrying `build/`, where a plain `gradle test` executes nothing.

## Adding a runner

Extend `behavioral-gate.sh` and add a row. `--runner`'s residual is the caller's — a regex
that never matches turns an empty suite green and nothing here can tell — so state the
regex in the run report.
