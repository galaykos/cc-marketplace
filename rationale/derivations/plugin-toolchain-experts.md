# toolchain-experts scripts: the comment text moved out of the code (2026-10-28)

> Moved 2026-11-12: the plugin merged into code-review 0.37.0. The script is now
> `plugins/code-review/scripts/detect-analyzers.sh`; its pointer still names this file and the
> heading below, which keep the path it had when the text moved. Why: 
> `rationale/marketplace-necessity-review-2026-11-12.md` § 2.

The text below was moved verbatim on 2026-10-28 from the file named in the `##` heading, with only each comment's `# ` leader (and the indentation before it) removed; the lines the file kept are not repeated here. Three of the lines under "The script_body array shapes" were awk comments inside the awk program, not shell comments. A pointer by name was left in the file's header, `# Why, limits, history: rationale/derivations/plugin-toolchain-experts.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/toolchain-experts/scripts/detect-analyzers.sh

### Header

```text
detect-analyzers.sh — report which static analyzers a project ACTUALLY has,
how to invoke them, what they suppress, and how strictly they are configured.
Usage: detect-analyzers.sh [project-root]   (default: .)

WHY THIS EXISTS. rationale/stack-skill-baselines.md measured four
best-practice checklists for these same stacks at zero-to-negative delta
against a blind control: restating public documentation is what a model
already does. What a blind model has no route to is the project's OWN
configuration — which analyzer is authoritative, what its baseline already
forgives, and which rules are switched off. This script emits that, so an
expert agent grades against the project instead of against memory.

Output lines, one record per line, stable and greppable:
  analyzer  <lang> <tool> <config|-> <baseline|-> <invocation>
  formatter <lang> <tool> <config>            # reported, never graded
  strictness <tool> <key> <value>             # the config-gap evidence
  ci <workflow> <tool>                        # tool named in a CI workflow
  none      <reason>

Exit 0: at least one analyzer detected. Exit 1: none — the caller must say so
and stop, NOT fall back to a remembered checklist. Exit 2: bad usage.

HONEST LIMITATION. Detection is by config-file presence and manifest
grep — it does not resolve monorepo workspaces, per-package configs below the
root, or a tool invoked only through a wrapper script it cannot read. A tool
reported here may still fail to run (missing vendor/, node_modules/); the
caller runs it and reports the real exit code. Absence of a `ci` line means
"not found by grep in .github/workflows", never "not enforced".
```

### vue-tsc, astro check and svelte-check

```text
vue-tsc supersedes tsc when the project has .vue single-file components:
plain tsc cannot parse them, so reporting tsc here would send the caller
at a command that fails for a reason unrelated to the code under review.
svelte-check and `astro check` are the same case for .svelte and .astro:
measured 2026-09-22, a SvelteKit project carrying svelte-check in
devDependencies was reported as `npx tsc --noEmit`, which parses none of
its components. Does NOT catch a project mixing two of these frameworks
(Astro with a Svelte integration reports astro only, the first branch
that matches), a framework with no branch here (it still falls through to
plain tsc), or a JS-only project whose config is jsconfig.json.
```

### tsconfig is JSONC

```text
tsconfig.json is JSONC, and the file tsc scaffolds is ~100 lines of
COMMENTED-OUT flags with explanatory text. Grepping it raw reports those
as enabled — measured 2026-09-15 against a real project, where this
claimed noUncheckedIndexedAccess and exactOptionalPropertyTypes were on
when `tsc --showConfig` resolves both as absent. For a detector whose
entire job is naming what the checker CANNOT see, a false "covered" is
worse than no record at all, so strip comments before matching.
```

### Flags implied by strict

```text
Flags `strict: true` turns on implicitly. Reporting these as `absent`
when strict is on would send a reader hunting null-safety gaps that are
already covered; reporting the NON-implied ones as covered would hide
the real ones. The split is the content.
```

### Flags not implied by strict

```text
NOT implied by strict — these stay off unless named explicitly, which is
what makes them the highest-value gap in an otherwise-strict project.
```

### react-hooks/exhaustive-deps

```text
The single highest-value config gap in a React codebase: the rule that
catches stale-closure and missing-dependency bugs is frequently present
but demoted to a warning, so CI stays green while the defect ships.
```

### react/button-has-type

```text
A typeless <button> inside a <form> submits it. Measured 2026-09-25: a "Try with …"
button in a composer also saved the post, found only by a reviewer reading code.
Reported only where eslint-plugin-react is configured — `absent` there is the gap.
```

### The CI cross-check

```text
Which of the above CI actually runs. A repo can carry three configs and
enforce one; the enforced one is the authoritative rubric, and nothing but
the workflow file says which it is.

Workflows rarely name the tool directly. `run: composer ci:check` hides
phpstan two levels down a composer script chain, and `npm run types:check`
hides tsc one level down package.json. Grepping the workflow alone reports
"not enforced" for a repo that enforces everything — measured against a real
Laravel + Inertia project on 2026-09-15, where the first version of this
script missed phpstan, tsc, eslint and prettier, all four of them enforced.
So resolve script references transitively, bounded at depth 4, and say which
reading produced each record.
```

### script_body

```text
script_body <manifest> <script-name> — print a script's definition text,
handling both the scalar ("lint": "eslint .") and array (composer) shapes.
```

### The script_body array shapes

```text
A bare "[" opens a multi-line array; anything else is the value itself,
which may be a scalar OR a single-line array. Both shapes ship in the
wild — the single-line one was missed until a fixture caught it.
```

### astro check and astro-check

```text
`astro check` is two words wherever a script invokes it, while the
analyzer record above names it astro-check; match both spellings rather
than rename the record. Bare `astro` is deliberately not a token: it
would label `astro build` as an analyzer step.
```

### Dependency checkers (2026-12-07, code-review 0.39.0)

```text
Why: the 2026-12-06 code-architecture review (§4 #7, N12) found no plugin detecting
deptrac, dependency-cruiser, import-linter or ArchUnit (grep over plugins/: 0 hits), so
architecture-reviewer's "dependency direction was actually traced" meant reading imports
by hand with Read/Grep/Glob, and a plan that moved a boundary never touched the rules
that enforce it.

Decisions, each read from the tool's own docs or source on 2026-12-07:
- A checker counts only with its rules file. A manifest entry alone configures no layer,
  contract or rule, and running a checker the repo does not configure was out of bounds.
  For ArchUnit there is no rules file: a test under */src/test/ importing
  com.tngtech.archunit is the configuration.
- deptrac: config deptrac.php (the current default), deptrac.yaml/.yml, depfile.yaml/.yml
  (before 0.19); baseline deptrac.baseline.yaml (depfile.baseline.yml before 0.20). The
  invocation passes --config-file explicitly and --report-uncovered, which lists the
  classes no layer collects; it does not change the exit code (--fail-on-uncovered does).
- dependency-cruiser: config names from doc/cli.md (--config defaults); only severity
  error sets the exit code ("exit code number of violations with severity error"), and
  src/cli/init-config/config-template.mjs writes no-circular at severity 'warn'. The
  known-violations file is read through --ignore-known.
- import-linter: setup.cfg, .importlinter, pyproject.toml are its default search, so the
  bare lint-imports is the invocation. No baseline file; ignore_imports is the equivalent.
- ArchUnit: default freeze store archunit_store (ViolationStoreFactory STORE_PATH_DEFAULT),
  relative to the test JVM's working directory, so per module. allowStoreUpdate defaults
  to true: a run that finds a frozen violation fixed rewrites the store. Maven gets
  -Dtest=<classes> -Dsurefire.failIfNoSpecifiedTests=false (user property since surefire
  2.12) so modules without the class pass; Gradle gets each class on its own project's
  test task, because a bare test --tests X fails in every subproject with no match.
- CI: no workflow names ArchUnit, so a Maven or Gradle step whose goal runs the tests is
  labelled via-tests, unless the line skips them (-DskipTests, maven.test.skip, -x test).

Review of #340 (2026-12-07), six confirmed highs fixed in one round:
- The via-tests regex took any substring after mvn/gradle, so `mvn -B spotless:check`,
  `mvn -B test-compile` and `uses: gradle/gradle-build-action@v2` credited CI. Now mvn
  must be followed by a whole lifecycle phase, gradle by a whole task name.
- no-circular's severity was the first one in the four lines after the name, the next
  rule's included. Now only the rule's own object counts, nested from/to removed, and a
  rule stating none reads warn (rules-reference.md: "If you leave it out
  dependency-cruiser will assume it to be warn"). An `extends` key is disclosed and a cycle
  rule not defined locally reads inherited, not absent.
- The ArchUnit run could write the freeze store during a review: FreezingArchRule stores
  and passes when the rule is not in the store or freeze.refreeze is true. Maven now passes
  -Darchunit.freeze.refreeze=false and
  -Darchunit.freeze.store.default.allowStoreUpdate=false; surefire promotes session user
  properties to the test JVM's system properties, and ArchUnit lets a system property
  override any archunit.properties key. With updates off, a save throws
  "Updating frozen violations is disabled". Gradle passes no such property from the
  command line, so deps.md has the agent skip a refreeze run there and report a store
  change as a baseline write for the user.
- The test filter used the file name; Kotlin need not match it. Now the declared top-level
  class or object names, and only files carrying @AnalyzeClasses or @Test, since a rule
  holder runs only through a test that includes it.
- A root ending in / left the find prefix unstripped (`:.:app:test`); the root is now
  normalised once at the top.

Independent review of #340 (coordinator, 2026-12-07), fixed in the last round:
- `case "$rel" in src/test/*) …` inside `pairs=$(…)` did not parse under bash 3.2.57
  (macOS /bin/bash): before 4.0 the first unmatched `)` ends the substitution, so
  `bash -n` exited 2 at that line and every repo, JVM or not, lost the JVM and CI sections.
  Case patterns now take a leading `(`. Checked with `docker run --rm -i bash:3.2 bash -n`;
  the harness runs that only where the image is already present.
- The cycle rule was found by the name no-circular; it is now the rule whose `to` holds
  `circular: true`, the second enclosing object back from that key.
- Only the alphabetically first archunit.properties was read, and freeze.store.default.path
  was printed root-relative. Each module with rule classes now contributes its own file
  (comma-joined in the config field) and its store path prefixed with the module, since
  Maven's and Gradle's test JVMs run in the module directory.
- Prose, agent-graded: the structural pass is keyed on the reviewed tip, scope and a clean
  tree (a review of another PR from the same checkout reused the first one's file); its
  findings skip the correctness refute pass; dependency checkers are never skipped on a
  green CI, because `--report-uncovered` and its peers list what a green run hides.

Not caught: a Gradle project whose path differs from its directory, a test filter or
surefire exclude that skips the rule classes in a via-tests step, a task named on a later
line than its command (gradle-build-action's `arguments:`), a dependency-cruiser config
holding braces inside strings or block comments around the cycle rule, a `circular: true`
in a comment ahead of the real rule, a second cycle rule (the first is read), a local no-circular
override of an extended preset that omits severity (reads warn; the merged rule keeps the
preset's), a TOML import-linter
contract written inline, and Python or JVM CI wrappers (tox, nox, make, pre-commit).
```

### Review lows (2026-12-09, code-review 0.39.1)

```text
From the independent review of #340 (lows 10-17) and the delegate's own lows.
- deptrac: --config-file is a global option from 0.19 (src/Console/Application.php at
  0.19.0); 0.18's AnalyseCommand takes the config only as the depfile argument, and 0.20
  made the option mandatory (docs/upgrade.md). The version comes from composer.lock (the
  first "version" after a deptrac package's "name"); with none, a depfile.* config, the
  default name before 0.19, gets the argument form, which 0.20-0.23 ignore and 0.24 rejects
  loudly rather than running the wrong config.
- Gradle: Test.environment "Defaults to the environment of this process", and the client
  sends its environment variables to the daemon (Gradle DSL and daemon docs, read
  2026-12-09), so JAVA_TOOL_OPTIONS reaches the forked test JVM. The record appends to the
  caller's value instead of replacing it. Not run against a real Gradle build here.
- surefire: default includes **/Test*.java, **/*Test.java, **/*Tests.java,
  **/*TestCase.java (test-mojo page). Any <include> in the root or module pom silences
  the outside-surefire-includes line, a miss when the include belongs to resources.
- CI: ci_commands joins each run: value (folded, literal with \ continuations, plain
  multi-line) and drops name: lines; the ArchUnit via-tests check and the three
  dependency checkers read it. Other tools still read the raw workflow text, so
  phpstan.neon in a paths filter still credits phpstan (pre-existing).
- dependency checkers match as a command word (deptrac[.phar], depcruise,
  dependency-cruiser, lint-imports) after install clauses (npm/pnpm/yarn/bun
  install|i|add, pip install, uv/poetry/pdm add, composer require) are cut.
- The section banners went (comment-discipline kill case).
```

### The PR's review round (2026-12-09, code-review 0.39.1)

```text
- CI credit for the dependency checkers and ArchUnit reads only run: values
  (ci_commands): other keys (setup-php tools:, a cache path:, working-directory:) and
  # lines credited deptrac before. Flow mappings ({ run: cmd }) are read up to the next
  , or }. The checkers' script queue starts from those values after dep_runs, and
  script_refs never queues a package manager's own command, so composer require no longer
  reads composer.json's "require" line as a script body.
- The command-word suffix allows @ ; & | ), so npx dependency-cruiser@16 and deptrac;
  count; import-linter is a word again (pre-commit run import-linter, tox -e
  import-linter), and pipx, uv tool and phive installs are cut with the others.
- outside-surefire-includes judges a rule file, not each name in it: a helper object
  beside ArchitectureTest is no rule class of its own. failsafe's IT*, *IT and *ITCase
  count as inside when a pom names maven-failsafe-plugin. When every rule file is
  outside, no Maven step earns via-tests.
- Raw text still decides the other 17 tools: a uses: action (php-actions/phpstan) is a
  run that lives outside run:, and moving those tools is a change of its own.
- A Gradle test task's systemProperty or jvmArgs beats JAVA_TOOL_OPTIONS (the JVM reads
  the variable before its command line); deps.md has the agent read the build file.
```

### Coordinator review, round 2 (2026-12-09, code-review 0.39.1)

```text
- script_refs dropped any script named like a package manager command however it
  was called, so npm run validate lost the via-script credit of every tool its script
  ran (a regression against 0.39.0, reproduced). The built-in filter now applies only
  to the word after bare composer, pnpm or yarn; a name after run, run-script or an
  "@" reference is always a script.
- The checkers match as the command word of a command (dep_cmds): assignments and
  wrappers are skipped (npx, bunx, pnpm exec, bare pnpm or yarn, npm exec|run, uv,
  poetry, pipx, pdm or hatch run, python -m, php, env, sudo, pre-commit run, tox -e),
  so arguments of composer install|bin, pip, pipenv or conda, docker pull, chmod and
  echo never count. A shell -c string, docker run, make and script files are not
  looked into. JSON keys and braces are cut from script bodies, and commas split
  commands, so a one-line composer.json reads as its values.
- An empty run: whose first deeper line is key: value (defaults: run: shell:) is a
  mapping, not a command.
- The deptrac version falls back to vendor/composer/installed.json (v1 list and v2
  {packages} shapes both keep "name" before "version").
- The outside-includes record names the rule class: the class after @AnalyzeClasses,
  else the one holding the first @Test, else the first declared type.
- failsafe counts only outside <pluginManagement>; rules only failsafe runs earn
  via-tests only from verify, install or deploy, and -DskipITs withholds it.
- The Gradle JAVA_TOOL_OPTIONS route, run once (2026-12-09) in gradle:jdk21-alpine
  (Gradle 9.9.3, JDK 21, sha256:923dc6af89d1…), one ArchUnit 1.3.0 rule frozen with
  allowStoreCreation, then a new violation and freeze.refreeze=true, the daemon
  started by the first run without the variable: the printed invocation failed
  aMustNotUseB and left archunit_store byte-identical; the same task without the
  prefix passed and rewrote the store. Not gated: the harness checks the printed text.
```

### CI credit from run: values and uses: actions (2026-12-09, code-review 0.39.3)

```text
Why: backlog L356-Q3 (#356 REPORT Q3). After 0.39.1 only the dependency checkers and
ArchUnit read run: values; the other 17 tools still grepped the raw workflow text, so
phpstan.neon in a paths: filter, a step name:, a cache key:, setup-php's tools:, an echo
or composer require phpstan/phpstan earned "ci <wf> phpstan direct". 71 of the 126 new
harness checks fail against 0.39.1.

Decisions:
- One reader for every tool: dep_cmds became cmd_words, which prints each command's
  command word and the word after it (astro check, biome ci). The direct, via-script and
  ArchUnit readings share ci_commands; no tool kept the raw reading for credit. It did lose
  real runs (make phpstan, docker run, a matrix value, a retry action's command:), so the
  old grep's reach came back as the weaker `mentioned` record (next item).
- Wrappers added, each a run #356's dep_cmds would have lost (checked by piping the
  commands through 0.39.1's dep_cmds: it printed "", cross-env, pnpm, node, timeout,
  typescript, composer, xdebug.mode=off, xargs, workspace, if and cli): composer's @php,
  composer exec, cross-env, node <path>/bin/<tool>[.js], timeout <duration>, xargs and its
  value flags, npx -p <pkg>, php -d/-c/-z, npm/pnpm/yarn/bun flags before the subcommand
  (--filter, -F, -C, --dir, --prefix, --cwd, --workspace, npm -w), yarn workspace <name>,
  shell keywords if then else elif do while until !. command -v/-V is a lookup, not a
  wrapper. @lhci/cli and @axe-core/cli are mapped to their binaries.
- A second read of the draft (2026-12-10) found runs it lost and false credits it kept, 15
  cases red against the draft. Lost: a quoted assignment before the tool
  (NODE_OPTIONS="--a --b" tsc: the dropped quotes left --a as the command word), a quoted
  $( … ), php8.3, bare bun, npm exec -w <name>, xvfb-run, corepack, docker exec and docker
  compose exec|run. Kept: grep -E 'phpstan|psalm' (a quoted | split), --tools=phpstan,psalm
  and {src,eslint} (a comma inside one word split). mask_quotes blanks separators in a
  run: value's quoted strings, not in script bodies, where JSON quotes wrap the whole
  command; a string after -c keeps its separators, so bash -c "cd x && phpstan" still counts.
- The PR's review (2026-12-10, two dispatched reviewers) found more lost runs, each with a
  case: a ${{ }} or ${ } expression split into words; a quoted assignment used as a flag's
  value deleted whole, so the flag ate the next word; text after a $( ) read as that
  command's arguments; composer's "@script" references, none
  followed, since script_refs' second grep found stdin already read by the first; a compose service named for its tool;
  yarn workspace <name> run; npx -w; a quoted flow-mapping run:. Two wrong records: a script
  name inside an echo, and via-action hiding a via-script that fails the build (the order is
  now direct, via-script, via-action). The reviewdog defaults were read from each action.yml.
- `mentioned` (round 2, 2026-12-10, the coordinator's review: the strict reading must not turn
  a run 0.39.2 credited into a silent "CI never runs it"). A configured tool with no
  crediting record in any workflow is searched for, with the old grep's word pattern, in
  each workflow's text less comments, name: values and paths:/paths-ignore: lists, plus the
  scripts that text reaches; a make/just/task/turbo/nx line matches inside a longer target
  too. name: values stay when the file reads matrix.name, which may run one. It is noisy on
  purpose (an install, an echo, setup-php's tools:): it means "open the workflow", and the
  skill never grades on it. 45 shapes were run through both scripts; every one 0.39.1
  credited now reads a credit or mentioned, except a comment, a name:, a paths: filter and
  a tool the project does not configure. Three #356 cases on dependency checkers now forbid
  a crediting record rather than any record.
- Two losses that review found: the single grep in script_refs matched "@composer before
  composer <script>, and an empty run: before a key: line was read as defaults: run: even
  when it was a job named run. Cut too: a trailing # comment; the JSON-key strip on shell text.
- uses: credit is a closed map (action_tool), labelled via-action, not direct: the
  action's inputs decide enforcement. Each entry read 2026-12-09 through gh api
  (repo exists, not archived, action.yml or README runs the tool): php-actions/phpstan
  (command defaults to analyse), oskarstark/phpstan-ga (docker image, README uses
  docker://oskarstark/phpstan-ga), psalm/psalm-github-actions (README uses
  docker://ghcr.io/psalm/psalm-github-actions[:tag]), php-actions/phpcs,
  aglipanci/laravel-pint-action (fixes unless testMode: true), EPMatt/reviewdog-action-tsc,
  reviewdog/action-eslint and reviewdog/action-stylelint (fail_level defaults to none),
  mongolyy/reviewdog-action-biome, oxc-project/oxlint-action (changed files on a PR unless
  all-files), sibiraj-s/action-eslint (changed files unless all-files),
  treosh/lighthouse-ci-action. Not mapped: php-actions/psalm, reviewdog/action-phpstan,
  rectorphp/rector-github-action, biomejs/biome-action, reviewdog/action-oxlint and
  actionsx/prettier do not exist (404); biomejs/setup-biome only installs;
  wearerequired/lint-action and super-linter pick tools from inputs; creyD/prettier_action
  formats with --write by default. A setup-only action earns nothing by itself.
- biome counts only as check, ci or lint: biome format runs no lint rule.
- pa11y matches pa11y and pa11y-ci: the old pattern refused the hyphen, so the detector's
  own printed invocation, npx pa11y-ci, never earned a record. The ci record for
  Lighthouse CI says lighthouse-ci, the analyzer record's name (was lhci).
- A matrix value behind run: ${{ matrix.cmd }} is not read (the brief's pick): a
  matrix holds commands and non-commands alike, and run: ${{ … }} names neither.
- ruff and mypy are not in the map: the detector reports neither tool.

Not credited (mentioned when the tool is named): docker run of an analyzer image, concurrently,
npm-run-all, a variable holding the wrapper, make, a local composite action, a
retry action's command: input, a heredoc's lines (read as commands), a separator inside a
script body's own escaped quotes (read as one), a wrapper flag's quoted value holding
spaces (xvfb-run -s "-screen 0"), a uses: line inside a run: | block (read as a step), a
biome or npm flag before the subcommand other than those listed, sudo or env flags with
values other than -u, -g, -C, --unset, --chdir, and a workflow that never triggers
(workflow_dispatch only) still reads as a run.

/code-review:review's rv/ sweep (same release): the line ran in the shell's directory,
so from a subdirectory it missed the root's rv/; it now runs in a subshell at
git rev-parse --show-toplevel, as #363 does for code-architecture's drift-review
patch line; outside a work tree it fails with git's error and removes nothing.
```
