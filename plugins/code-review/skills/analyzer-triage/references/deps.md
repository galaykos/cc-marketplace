# Dependency rules: what the checker run must report

Read by `code-review`'s `analyzer-expert` when the detector printed a dependency checker and the diff holds source it covers: `*.php` (deptrac), `*.js`, `*.ts`, `*.tsx`, `*.jsx`, `*.vue` and their module variants (dependency-cruiser), `*.py` (import-linter), `*.java`, `*.kt` (ArchUnit).
The step order is `analyzer-triage`'s; this file adds what is specific to these tools.

## Steps, as they apply here

1. Work only from the dependency-checker records the detector printed. Never install a checker
   or write its config to have something to run.
2. Read the `ci` records. ArchUnit's rules are tests, so its record reads `via-tests`: a Maven or
   Gradle step whose goal runs the test suite. A filter or exclude in the build file can still
   skip the rule classes; check before calling them enforced. Maven's surefire selects only
   `Test*`, `*Test`, `*Tests` and `*TestCase` unless a pom names its own `<includes>`, so
   `strictness archunit outside-surefire-includes <Class>` is a rule class `mvn verify` never runs
   (the printed `-Dtest=` run does run it): its rules are not enforced by that step, and when
   every rule class is outside, no Maven step earns `via-tests`. A pom naming
   `maven-failsafe-plugin` outside `<pluginManagement>` runs `IT*`, `*IT` and `*ITCase` under
   `verify`, so those count as inside, and only a `verify`, `install` or `deploy` step without
   `-DskipITs` earns them `via-tests`.
3. Read the baseline before running anything: deptrac's `deptrac.baseline.yaml` (a
   `skip_violations` map, imported from the main config), dependency-cruiser's
   `.dependency-cruiser-known-violations.json`, ArchUnit's freeze store (`archunit_store/` or the
   `freeze.store.default.path` the detector printed), import-linter's per-contract `ignore_imports`.
4. Run the printed invocation even when CI passed it on this HEAD: the skill's step 4 skip does
   not apply here, because a green run says nothing about the units no rule covers, which only
   this run lists, and the structural pass cites this run.
   dependency-cruiser's `<source dirs>` placeholder means no `src`, `lib` or `app` exists: take
   the paths from the package.json script that runs it, never from one that writes a baseline.
   deptrac reads its config only as an argument before 0.19 (`analyse depfile.yaml`), either way
   in 0.19, and only through `--config-file` from 0.20. The detector takes the version from
   composer.lock; with no entry there, a `depfile.*` config gets the argument form. A run that
   rejects the argument ("Too many arguments", "No arguments expected") or stops on a missing
   `deptrac.yaml` is a newer deptrac: rerun it with `--config-file=<config>`. One that rejects the
   option ("The "--config-file" option does not exist") is older than 0.19: rerun it with the
   config as the argument.
   ArchUnit's `FreezingArchRule` writes its store: it re-records every violation under
   `freeze.refreeze=true`, records a new frozen rule's violations as known, and shrinks the
   store when one is fixed. Both invocations set `archunit.freeze.refreeze=false` and
   `archunit.freeze.store.default.allowStoreUpdate=false`, so the run writes nothing: Maven as
   `-D` flags, which surefire hands to the test JVM, and Gradle through `JAVA_TOOL_OPTIONS`, which
   the forked test JVM inherits (the printed form appends to any value the shell already sets;
   checked once on Gradle 9.9.3, while the harness gates only the printed text). A
   failure reading "Updating frozen violations is disabled" means the diff fixed a frozen violation
   or added a frozen rule, and only what follows "new violations were reported" is new. A Gradle
   build that replaces the test task's `environment` drops the variable, and a test task's own
   `systemProperty` or `jvmArgs` for an `archunit.freeze.*` key beats it (the JVM reads the
   variable first), so read the build file for both and compare `git status --porcelain` on the
   store before and after the Gradle run. A changed store is a
   baseline write: report it and leave keeping or discarding it to the user.
5. Triage into new violation / baselined or skipped / config gap.

## What only this run can report

- **A unit no rule names.** deptrac prints an `Uncovered` count, and `--report-uncovered` lists
  the classes; a file outside every dependency-cruiser `from` path or import-linter contract is
  never checked. When the diff adds or moves a module, name the new units no rule covers: the
  checker passes them by not looking, unless the config fails on them (deptrac's
  `--fail-on-uncovered` in the CI step; a dependency-cruiser `allowed` list with `allowedSeverity`
  `error`, whose `not-in-allowed` violations set the exit code).
- **A cycle rule that cannot fail.** `strictness dependency-cruiser no-circular warn` reads the
  rule whose `to` holds `circular: true`, whatever its name (`--init` writes it at `warn`): only
  `error` violations set the exit code, so a new cycle ships with CI green. `absent` (no such
  rule) is worse; `inherited` means the config `extends` a preset, so read the preset.
- **Rules that pass by being switched off.** `strictness archunit freeze.refreeze true` re-records
  every violation and reports success, the same as never having frozen the rules;
  `archRule.failOnEmptyShould false` lets a rule whose `that()` clause matches no class pass.
  `strictness import-linter ignore_imports present` means a kept contract still exempts the
  imports it lists; quote any that touch the diff.
- **Baseline volume.** Say the count, and whether an entry covers a file in this diff.
- **Unenforced config.** No `ci` record: findings are advisory in this repo. Label them as such.

## Defer rules

- Whether the boundaries are the right ones — cohesion, direction, YAGNI → `code-architecture`'s
  architecture-reviewer, which cites this run for the rules it covers.
- A plan that moves a boundary edits the matching rule → `code-architecture`'s plan-before-code.
- Applying any fix, or adding a rule → `task-runner`'s task-executor. You produce the list.

## Before finishing

- [ ] Only checkers the detector printed were run, each even on a green CI.
- [ ] The baseline or freeze store was read BEFORE the run, and its count is in the report.
- [ ] Every violation cites the rule, layer or contract name the tool printed.
- [ ] New or moved units no rule covers are named.
- [ ] Nothing was edited; a freeze store a run rewrote is reported for the user to keep or discard.

Output: findings one line each — `path:line — severity — rule-id — problem — fix` —
severity-ordered, then a `Config gaps` block, then one line per checker naming its config, its
exit code, its baselined count and its uncovered count where it prints one.

## Standing

**Agent-graded** for every rule on this page: the run on a green CI, never installing a checker,
the freeze-store handling and naming the uncovered units. No script checks that an agent read the
baseline or kept the store. The detector's records are a **gate**
(`scripts/__tests__/detect-analyzers.test.sh`).
