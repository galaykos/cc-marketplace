---
name: analyzer-triage
description: Use when grading PHP, TypeScript, JavaScript, React, Vue or CSS code against the project's own static analysis, lint or typecheck — phpstan, psalm, tsc, vue-tsc, eslint, biome, stylelint — before reporting any defect: which config CI enforces, what the baseline forgives, and which rules are switched off. Also when that output needs triage, or a project has no analyzer.
---

The rule this skill exists for: **grade against the project's configuration, never
against a remembered checklist.** Four best-practice checklists for these exact
stacks were measured at zero-to-negative delta against a blind control and then
removed after baseline testing (`rationale/stack-skill-baselines.md`,
`rationale/measured-zero-shapes.md`). What survives measurement is a decision
procedure whose ORDER is the content, and manifest-reading behaviour. That is all
this skill carries.

## The order is the rule

Each step's output is the next step's input. Running them out of order produces a
confident report about the wrong config.

### 1. Detect before grading

    bash "${CLAUDE_PLUGIN_ROOT}/scripts/detect-analyzers.sh" [project-root]

Exit 1 means no analyzer is configured. **Say so and stop.** Do not substitute a
remembered rubric — that substitution is the measured-negative shape. The useful
report in that case is one line naming what is missing and the cheapest thing to
add, not a list of style opinions.

What each tool family's config can hide is in `references/`, one file per language
(`php.md`, `ts.md`, `react.md`, `vue.md`, `ui.md`), plus `deps.md` for a dependency checker
(deptrac, dependency-cruiser, import-linter, ArchUnit) in any of them. Read only the ones the diff
needs. A dependency checker is reported only when its rules file exists (for ArchUnit, a test that
imports it). None reported means none of these four is configured, never that no boundary rule
runs: a Pest `arch()` test, eslint-plugin-boundaries or `@nx/enforce-module-boundaries` inside
eslint, or PHPat can enforce one the detector cannot see. It is never a reason to install one.

### 2. Establish which config is authoritative — BEFORE reading any of them

A repo can carry three analyzer configs and enforce one. The `ci` records name the
workflow files that invoke each tool. Grade against the enforced one; a finding from
an unenforced config is a *suggestion*, and must be labelled as one.

A `ci` record ends in `direct` (a `run:` value runs it), `via-action` (a `uses:` action in the
detector's closed map runs it), `via-script` or, for ArchUnit, `via-tests` (a Maven or Gradle
step whose goal runs the tests, which run its rules). Nothing else counts: a config name in a
`paths:` filter, a step `name:`, an install, an `echo`, a matrix value behind
`run: ${{ matrix.cmd }}` and a setup-only action (`biomejs/setup-biome`, setup-php's `tools:`)
earn no credit. Workflows usually do not name the
tool: `run: composer ci:check` can hide four analyzers two script levels down, so the
detector resolves composer and npm script chains to depth 4 and labels the reading.
Measured on a real Laravel project — grepping the workflow alone reported zero of its
four enforced tools.

A `via-action` step's `with:` inputs decide what it enforces: the reviewdog actions (eslint,
stylelint, tsc, biome) default to `fail_level: none`, so they never fail the step, and to
`filter_mode: added`, so with a `fail_level` set they still pass a finding on an unchanged line;
`laravel-pint-action` checks only with `testMode: true`, and `oxlint-action` and
`sibiraj-s/action-eslint` lint only a pull request's changed files unless `all-files: true`.
An input that names a level or a config (`php-actions/phpstan`'s `level:` and `configuration:`)
overrides the root config file: grade against the input. The map is `action_tool` in `scripts/detect-analyzers.sh`; an action outside it earns nothing.

A record ending in `mentioned` credits nothing: no record says CI runs that tool, but a workflow
names it by a route the detector cannot read (`make phpstan`, `docker run`, a matrix value, a
local action), or only installs or echoes it. Open the workflow before you grade. A `mentioned`
record never lowers a finding to a suggestion and never proves that CI runs the tool.

Judge each detected tool by itself: one with no crediting `ci` record is advisory in this repo,
whatever records the others have. Say that in the report — it changes what a finding obliges the
reader to do. Check for a wrapper the detector could not read (a shell script, a Makefile or other
task runner, `docker run`, a reusable workflow, a matrix command, an action outside its map)
before asserting it, tool by tool: the honest line is "no workflow I could read runs it".

### 3. Read the baseline — BEFORE running the tool

A baseline file is a list of defects the project has already decided to carry.
Re-reporting them is noise that buries the new ones, and "fixing" one silently
breaks the build for everyone whose baseline still lists it.

- phpstan: `phpstan-baseline.neon`, usually included from the main config.
- psalm: `psalm-baseline.xml`.
- eslint: `eslint-suppressions.json`, its bulk-suppressions file. Inline
  `eslint-disable` comments are the per-line equivalent — a disable carrying a
  reason is a decision; a bare one is undocumented debt.
- deptrac: `deptrac.baseline.yaml`, a `skip_violations` map imported from the main config.
- dependency-cruiser: `.dependency-cruiser-known-violations.json`, read through `--ignore-known`.
- ArchUnit: the `FreezingArchRule` store, `archunit_store/` unless `archunit.properties` moves it.
- import-linter: no file; each contract's `ignore_imports` list is the equivalent.

### 4. Run it, and report the real exit code

**Skip the run when CI already passed it on this HEAD** — re-running a green analyzer on
the same code found nothing twice in real sessions. A `ci` record other
than `mentioned` means only that a workflow step runs the tool, so skip only when all hold: the step that runs it (and, for `via-script`, the
scripts in its chain) is not advisory — no `continue-on-error: true` on the step or its job, no
`|| true`, and for `via-action` inputs that fail it on a finding in every file; the working tree is clean (`git status --porcelain` prints nothing — an uncommitted
config or whole-program input counts); and `gh run list --commit "$(git rev-parse HEAD)" --json
workflowName,event,status,conclusion` shows that workflow among the runs and every run
`completed` with conclusion `success`, so a failed `pull_request` run beside a green `push` one
blocks the skip. Report "CI ran <tool> on <short sha>: success" as its verdict. Steps 1-3 and 6
still run, because CI green says nothing about which rules are off. No `gh`, not authenticated,
offline, no run for this SHA, any run pending or failed, or a dirty tree: run it as below.
Residual: a job skipped by a path filter or an `if:`, and a step that passes the tool a narrower
path set than the files in scope, still read as a pass. Never skip a dependency checker: a green
run says nothing about the units no rule covers, which only the run lists (`references/deps.md`).

Run the exact invocation the detector printed. Never paraphrase the tool's verdict
from reading the source: the analyzer resolves types, config layering and plugin
rules that no read-through reproduces.

If it cannot run — missing `vendor/`, missing `node_modules/`, a version conflict —
report *that*, with the error. An unrunnable analyzer is a finding about the
project, not a licence to fall back to opinion.

**Empty output is not a clean run.** A non-zero exit with zero bytes on both stdout and
stderr is a crash, and it looks identical to success to anything that only reads text.
phpstan hitting PHP's default 128M memory limit exits 255 with no output; when the
project's memory flag lives only inside a composer script, the bare invocation "passes"
while checking nothing. Always pair the exit code with the output; when they disagree,
the exit code wins. If a tool exposes a verbose flag, a surprising count is the moment to
use it — some tools truncate details until `-v` is passed.

### 5. Triage every line into exactly three buckets

| Bucket | Meaning | What the reader owes it |
|---|---|---|
| **new defect** | The tool flags it and no baseline forgives it | Fix, or suppress that one line with a reason |
| **baselined debt** | Already suppressed | Nothing now — name the count, not the lines |
| **config gap** | The tool CANNOT see this class because a rule is off | The highest-value finding; see below |

**Never regenerate or extend a baseline to make findings disappear.** A baseline records
debt the project already decided to carry; a new finding in code under review is not debt
yet. Fix it, or suppress that one line with its reason. Writing entries is the user's
decision, so ask instead of running: phpstan `--generate-baseline` or `-b`
(`phpstan-baseline.neon`, or `.php`), psalm `--set-baseline` (`psalm-baseline.xml`), eslint
`--suppress-all` or `--suppress-rule` (`eslint-suppressions.json`), or a hand edit of any of
them, or deptrac `--formatter=baseline`, dependency-cruiser `--baseline` (or the deprecated
`depcruise-baseline`, or the `baseline` reporter, `--output-type baseline` / `-T baseline`),
ArchUnit `freeze.refreeze=true` or `freeze.store.default.allowStoreCreation=true`. Shrink-only runs drop fixed entries and
add none: psalm `--update-baseline`, eslint `--prune-suppressions`, dependency-cruiser
`--baseline-mode shrink-only`. An ArchUnit run can write its freeze store itself; the detector's
invocations set the overrides that forbid it on Maven and on Gradle (the Gradle route was checked once
on Gradle 9.9.3, not gated: standing recorded), and `references/deps.md` has the agent compare the
store before and after the run, and names what can still beat the overrides. rector and biome keep no baseline
file; biome's `lint --suppress` writes ignore comments in bulk, the same move.

### 6. Report the config gaps last, and loudest

This is the output a remembered checklist can never produce, because it depends on
files the model has not seen. The `strictness` records from step 1 are the evidence:

- `strictness tsconfig strict false` or `strict absent` — every null-safety and
  implicit-any defect in the diff is invisible to the type checker. Findings the
  reader believes are covered are not.
- `strictness phpstan level N` — levels are cumulative; a level-5 run does not check
  what level 6+ checks. Name the bug class the configured level cannot reach rather
  than the level number alone. `level max` is the installed version's highest level;
  `level unparsed` means the key exists and the detector could not read it.
- `strictness eslint react-hooks/exhaustive-deps warn` — the rule that catches stale
  closures and missing dependencies is present but demoted, so CI stays green while
  the defect ships. `off` is worse and reads identical in a passing build.
- `strictness psalm errorLevel N` — higher numbers are LOOSER; errorLevel 1 is
  strictest. Stating "errorLevel 3" without that direction misleads every reader.

A config gap is reported as a gap, never as a defect list: you are asserting the
analyzer is blind here, which is checkable, not that specific bugs exist, which is
not.

## Anti-patterns

- **Checklist fallback.** No analyzer found, so the report becomes generic advice.
  This is the shape that measured negative: it narrowed a review from twelve real
  findings to five. Report the absence instead.
- **Baseline blindness.** Running the tool before reading the baseline, then
  reporting suppressed debt as new. Wastes the reader's attention on decided
  questions.
- **Config laundering.** Grading against the strictest config in the repo when CI
  runs a looser one, and presenting the extra findings as build failures.
- **Paraphrasing the tool.** Reading the source and predicting what the analyzer
  would say. If the invocation is in the report, its output must be too.
- **Formatter findings.** Reporting spacing, quote style or import order as defects.
  A formatter owns those; the useful artifact is the config path, which the detector
  already printed on a `formatter` line. Findings there are noise with a rule id.
- **Silent tool substitution.** Running plain `tsc` on a project with single-file
  Vue components. It cannot parse them; the detector reports `vue-tsc` for exactly
  this reason.

## Standing

**Gate** for the detector's own contract — `scripts/__tests__/detect-analyzers.test.sh`
runs on every PR through the repo-wide plugin-harness glob, and asserts that an
analyzer-free project exits 1 rather than returning a checklist, that a dependency
checker is reported with its baseline only when its rules file exists, and that a `ci` record
that credits a tool comes only from a `run:` command word, a script it reaches, a mapped `uses:`
action or, for ArchUnit, a test goal, while a run it cannot read is `mentioned`.

**Agent-graded** for everything else on this page. No script can prove an agent read
the baseline before running the tool, or that it labelled an unenforced config's
findings as suggestions. Saying so is the point: the order is enforced by the
reader, not by the build. That includes the CI-green skip in step 4: no script checks
that an agent confirmed the run before skipping its own.

The never-regenerate rule in step 5 is agent-graded here too. Where the command-guard plugin is
installed, its `config-guard.sh` is a **gate for a note, not for the write**: it adds a
`systemMessage` the user sees on an edit to an existing baseline file or a Bash command that
writes baseline entries, and the write runs. Which files and flags it reads is in command-guard's
README, not restated here.
