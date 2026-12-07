# Dependency rules: what the checker run must report

Read by `code-review`'s `analyzer-expert` when the detector printed a dependency checker and the diff holds source it covers: `*.php` (deptrac), `*.js`, `*.ts` and their variants (dependency-cruiser), `*.py` (import-linter), `*.java`, `*.kt` (ArchUnit).
The step order is `analyzer-triage`'s; this file adds what is specific to these tools.

## Steps, as they apply here

1. `bash "${CLAUDE_PLUGIN_ROOT}/scripts/detect-analyzers.sh" .` — no deptrac, dependency-cruiser,
   import-linter or archunit record means the repo enforces no boundary rule: say so in one line
   and stop here. Never install a checker or write its config to have something to run.
2. Read the `ci` records. ArchUnit's rules are tests, so its record reads `via-tests`: a Maven or
   Gradle step whose goal runs the test suite. A filter or exclude in the build file can still
   skip the rule classes; check before calling them enforced.
3. Read the baseline before running anything: deptrac's `deptrac.baseline.yaml` (a
   `skip_violations` map, imported from the main config), dependency-cruiser's
   `.dependency-cruiser-known-violations.json`, ArchUnit's freeze store (`archunit_store/` or the
   `freeze.store.default.path` the detector printed), import-linter's per-contract `ignore_imports`.
4. Run the printed invocation, unless CI already passed it on this HEAD (the skill's step 4).
   dependency-cruiser's `<source dirs>` placeholder means no `src`, `lib` or `app` exists: take
   the paths from the package.json script that runs it, never from one that writes a baseline.
   ArchUnit's `FreezingArchRule` writes its store: it re-records every violation under
   `freeze.refreeze=true`, records a new frozen rule's violations as known, and shrinks the
   store when one is fixed. The Maven invocation passes `-Darchunit.freeze.refreeze=false` and
   `-Darchunit.freeze.store.default.allowStoreUpdate=false`, so the run writes nothing; a failure
   reading "Updating frozen violations is disabled" means the diff fixed a frozen violation or
   added a frozen rule, and only what follows "new violations were reported" is new. Gradle
   takes no system property for the test JVM from the command line: there, with
   `strictness archunit freeze.refreeze true` printed, do not run it (it would pass by recording
   the diff's violations), report the gap and the command instead; otherwise compare
   `git status --porcelain` on the store before and after. A changed store is a baseline write:
   report it and leave keeping or discarding it to the user.
5. Triage into new violation / baselined or skipped / config gap.

## What only this run can report

- **A unit no rule names.** deptrac prints an `Uncovered` count, and `--report-uncovered` lists
  the classes; a file outside every dependency-cruiser `from` path or import-linter contract is
  never checked. When the diff adds or moves a module, name the new units no rule covers: the
  checker passes them by not looking.
- **A cycle rule that cannot fail.** `strictness dependency-cruiser no-circular warn` (what
  `--init` writes): only `error` violations set the exit code, so a new cycle ships with CI green.
  `absent` is worse.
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

- [ ] The detector ran; no checker record meant one line and a stop.
- [ ] The baseline or freeze store was read BEFORE the run, and its count is in the report.
- [ ] Every violation cites the rule, layer or contract name the tool printed.
- [ ] New or moved units no rule covers are named.
- [ ] Nothing was edited; a freeze store a Gradle run rewrote is reported for the user to keep or discard.

Output: findings one line each — `path:line — severity — rule-id — problem — fix` —
severity-ordered, then a `Config gaps` block, then one line per checker naming its config, its
exit code, its baselined count and its uncovered count where it prints one.
