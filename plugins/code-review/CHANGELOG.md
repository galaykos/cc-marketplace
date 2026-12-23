# Changelog — code-review

Consumer-facing changes only. A version bump with nothing here is a number; this
file is what makes an upgrade readable. Newest first.

## 0.39.15 — 2026-12-23

- **A plugin template copied into a project draws no comment warning.** Copying craft-layer's render kit with `cp` was read as comments written in this session. The same file from anywhere else, or changed after the copy, still draws it. Standing: gate (`scripts/smoke/comment-discipline-hook-tests.sh`).

## 0.39.14 — 2026-12-22

- References to the removed command-guard plugin are gone from the review command, analyzer-triage and a scan.sh comment. No rule changed. <!-- removed-ok -->

## 0.39.13 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **The built-in `/code-review` gets only the correctness pass.** Since 2.1.328 it leaves cleanups to `/simplify`, so `/code-review:review` runs the smell, convention, comment and history passes itself. Standing: agent-graded.
- Changes to money, PII or irreversible operations always get the full pass. Standing: agent-graded.
- Reference pages with runnable commands say what `${CLAUDE_PLUGIN_ROOT}` stands for, since a page that is read does not expand it. Standing: recorded.

## 0.39.12 — 2026-12-20

- **`/code-review:review` reads the whole branch in a clone whose `origin/HEAD` is unset or names a renamed branch.** With nothing staged and no argument it compares with `origin/HEAD`; where a clone never had that ref, or it still named a branch renamed on the remote, the review silently covered only the last commit. It now tries `origin/main` and `origin/master` first. A repository with no remote named `origin` still gets its last commit; name the branch or a range there. Standing: gate for the lookup (`review-base.test.sh` runs it from the command); agent-graded for running it.

## 0.39.11 — 2026-12-20

- **The `code-smells` skill reports smells as `medium`**, the severity `/code-review:review` defines for them. It said `minor`, which is not on that scale, so a smell line could not be sorted with the rest. Standing: agent-graded.
- The README documents `/code-review:review --debt` and says what `verbosity.sh` checks.

## 0.39.10 — 2026-12-19

- **A subagent gets its own comment-guard budget and conventions reminder.** Inside a subagent the host sends the main session's `transcript_path`, so the conventions reminder, the two-deny budgets of the comment and elision guards and the density warn and deny bounds were shared with the session that spawned the subagent: one writing code after its parent had spent them got no reminder, deny or warning. Each is keyed on the context now, the payload's `agent_id` included. Standing: gate — `conventions-hook.test.sh`, `elision-guard.test.sh` and the repository's `scripts/smoke/comment-density-tests.sh`, one case each, red on the old key.
- **The marketplace description is under 700 characters** (869 bytes before). The skills list, the twice-per-file bound and `vue-tsc` are named in this README only. Standing: recorded — `validate.sh` warns past 700.
- **Only committed code excuses a ported comment.** A comment the repository held above the same code counted even when the file holding it was one this session wrote, left untracked or changed since the last commit, so a comment let through once excused every later copy. Only what the last commit holds counts now, read from the commit itself: a file edited since still excuses the comments it held there, and the file being written still counts for a restore. The search reads git objects only, so it no longer runs the repository's clean filters or fsmonitor hook. Standing: gate — `elision-guard.test.sh`, three cases.
- **The code under a ported comment has to name something.** The match took the next non-blank line, so a comment held anywhere above a `}` excused the same comment above any other `}`. It takes the next line that names something now: a bare `}`, `*/` or `});`, a closing keyword (`end`, `fi`, `done`, `else`) and a bare `return` are passed over. Standing: gate — `elision-guard.test.sh`.
- **A Javadoc example ends at its own closer.** A `{@code` block ended at the first line starting with `}`, so a nested block closed it early and the code after it was denied as commented-out code, and a `<pre>` block ended at a `</code>` inside it. `{@code` ends at the `}` that balances it now, `<pre>` at `</pre>`, `<code>` at `</code>`. Standing: gate — `elision-guard.test.sh`, two cases.
- **An app's own `fixtures/` can touch auth again.** The review reminder never named a path under any `fixtures/` as auth, so a Django `accounts/fixtures/auth_users.json`, which `loaddata` loads in production with its password hashes, went unnamed. Only a `fixtures/` inside `tests/`, `test/`, `spec/`, `specs/`, `__tests__/`, `cypress/`, `e2e/` or `playwright/` (Cypress's own default), and `__fixtures__/`, `testdata/`, `test-data/` and `src/test/resources/`, are exempt now. Standing: gate — `review-debt.test.sh`, two cases.
- **The `planted-bugs-staged-diff` scaffold runs on macOS.** Its one `sed -i` failed under BSD sed, so `--scaffold` stopped before the INC-2291 commit; it writes through a temporary file now and builds the same trees. Standing: recorded — no harness runs the scaffold; checked once under a `sed` that refuses `-i`.
- **Lane rows for code-smells and reuse-hygiene.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.39.9 — 2026-12-18

- **A restore or a port is not new comment noise.** A comment line the target file already holds, or one a file in the repository holds directly above the same next non-blank line as in the write, no longer counts for the comment deny, and `density.sh` leaves such prose out of the ratio. The same comment above other code still counts. Standing: gate — `comment-discipline-hook-tests.sh`.
- **Code examples in comments are not commented-out code:** `<pre>`, `<code>` and `{@code` blocks, four-space-indented code in a doc block, a fence in any comment, and a backticked span inside `/** */`. A `/** */` line of five or more plain words ending on a word and `;` is prose. One usage line in a doc block passes; two do not.
- **The comment denies name the switch first:** `CC_COMMENT_GUARD=off` in the settings env, or the comment guard option in /config; an inline prefix on a Bash command does not reach the hook.
- **A fixture is never "touches auth".** Paths under `fixtures/`, `__fixtures__/`, `testdata/`, `test-data/` or `src/test/resources/` still count toward the eight files. Standing: gate — `review-debt.test.sh`.
- **Eval case `planted-bugs-staged-diff`:** a staged change with three planted bugs and two correct decoys, graded per bug plus a false-positive grader, with and without the plugin. Not measured yet: Bash inside `claude plugin eval` needs a host where its sandbox starts.
- Shared prompt-shape block re-pasted (`cc_prompt_unrelay` relay parser; the desktop app's Create PR button prompt reads as a ship request); no behaviour change in this plugin.

## 0.39.8 — 2026-12-18

- **`/code-review:review` follows the project's REVIEW.md.** The host's Code Review reads `REVIEW.md` as merged; this command's own passes (the stack fan-in, the comment, history and structural passes, the refute checklist) did not. It now reads `git show <base>:REVIEW.md` once, from before the change (the `<sha>` of a range scope, else the merge base with `origin/HEAD`; never the copy on the branch under review), and the file binds the merged findings of every pass: a check it asks for is run, a finding kind it rules out dropped, a cap on nits kept. Its text goes into the patch file under `# REVIEW.md (base)`, so the code-reviewer agent and every refuter, which cannot run git, judge by the same copy. From the claude.dev post of 2026-12-16. Standing: agent-graded; the text is pinned by `scripts/__tests__/command-rules.test.sh`.

## 0.39.7 — 2026-12-18

- **A wrapped line of a doc comment is prose.** Inside `/** */`, a line holding a code token such as `KEY=value` was read as commented-out code whenever it did not end with a period, so the second line of a wrapped sentence was denied (a KDoc line ending "…JSON do, and an"). A line ending on a word with five plain lowercase words before it is now prose, unless a keyword opens it (`if`, `for`, `return`, `val`, `fun` and the like); `for (const row of rows) {`, a commented `const total = …;` and `if (user != null) return user.name else return default` are still code. Found by replaying the real write from a 2026-12-08 session, which the current hook still denied. Standing: gate — `scripts/smoke/comment-discipline-hook-tests.sh`, three cases.

## 0.39.6 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_COMMENT_GUARD`, `CC_CONVENTIONS`, `CC_ELISION_GUARD`, `CC_REMIND` and `CC_REVIEW_NUDGE` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.
- **Under busybox (Alpine), a file an interpreter wrote within a second of the previous tool call is seen.** busybox's `find -newer` compares whole seconds and missed it; bash's own file comparison is used there. bash older than 5 on busybox still misses it. Standing: gate — `route.test.sh` in skill-router.

## 0.39.5 — 2026-12-10

- **`/code-review:review` runs its generic pass once.** The host's built-in `code-review` can run in the background, and its findings could arrive after the command had begun the same pass itself. It now waits for them; if both have started, the set of findings complete first is used and neither runs again. Where the built-in fails, or a headless run would end before it returns, the command does the pass itself. Standing: recorded; `command-rules.test.sh` pins the text.
- **It offers no fixes to a user who ruled them out**, in the request, in a brief it points to, or in a review that handed its scope here. Standing: recorded; the same pins.

## 0.39.4 — 2026-12-10

- **An abandoned task-runner run no longer silences the review reminder.** `hooks/review-debt.sh` went silent while `active-run.json` existed, so a crashed run muted it for good. When task-runner is installed, its `run-state.sh` decides: a run idle over 24 h or registered for another branch, by any session, does not silence it; any other run does. Without task-runner, with one before 0.68.18, or when the script fails, the file's existence silences it, as before. Standing: gate — `review-debt.test.sh` (another branch's run) and task-runner's `run-state.test.sh` (each state).

## 0.39.3 — 2026-12-09

- **CI credit for every analyzer comes from what a workflow runs.** `detect-analyzers.sh` credited phpstan, psalm, phpcs, rector, pint, tsc, vue-tsc, svelte-check, astro check, eslint, biome, oxlint, stylelint, pa11y, lighthouse-ci, axe and prettier whenever a workflow's text held the name, so `phpstan.neon` in a `paths:` filter, a step `name:`, a cache key, an `echo`, `composer require phpstan/phpstan`, `command -v`, setup-php's `tools:` or a matrix value earned a `ci … direct` record. Each now needs the command word of a `run:` value (`direct`) or of a composer or npm script one reaches (`via-script`), the reading the dependency checkers got in 0.39.1, or a `uses:` action from a closed map (`via-action`, a new label, when no run or script earns the credit): `php-actions/phpstan`, `oskarstark/phpstan-ga` (also as `docker://`), `psalm/psalm-github-actions` (also `docker://ghcr.io/psalm/psalm-github-actions`), `php-actions/phpcs`, `aglipanci/laravel-pint-action`, `EPMatt/reviewdog-action-tsc`, `reviewdog/action-eslint`, `sibiraj-s/action-eslint`, `mongolyy/reviewdog-action-biome`, `oxc-project/oxlint-action`, `reviewdog/action-stylelint` and `treosh/lighthouse-ci-action`, with or without `with:` inputs. A setup-only action (`biomejs/setup-biome`) earns nothing; a later `biome ci` run earns its own `direct`. `analyzer-triage` says which inputs decide what a `via-action` step enforces (the reviewdog actions default to `fail_level: none` and `filter_mode: added`, a `level:` or `configuration:` input overrides the root config, pint-action checks only with `testMode: true`, oxlint-action and sibiraj-s/action-eslint lint a pull request's changed files unless `all-files: true`), and its CI-green skip now needs those inputs set.
- **The command-word reader knows more wrappers**, so moving these tools off raw text keeps the common runs: composer's `@php`, `composer exec`, `cross-env`, `node …/bin/<tool>`, `timeout`, `xargs` with its count flags, `npx -p <pkg>`, `php -d` and `-c`, `pnpm --filter <pkg>`, `npm -w` and `yarn --cwd` before `exec`, `yarn workspace <name>`, bare `bun <tool>`, `php8.3`, `xvfb-run`, `corepack`, `docker exec`, `docker compose exec` and `run`, and the shell keywords `if`, `then`, `do` and `!`. A quoted assignment (`NODE_OPTIONS="--max-old-space-size=8192 --trace-warnings" tsc`) and a command substitution (`out="$(vendor/bin/phpstan analyse)"`) no longer hide the tool after them, nor does a `${{ … }}` expression in a path, an assignment or a flag's value (one that stands for the wrapper still does); a composer `@script` reference, with or without arguments, is followed (0.39.1 read none of them); a script name an `echo`, `printf` or `git` command only mentions is not; and a name after a separator inside a quoted string (`grep -E 'phpstan|psalm'`) or after a comma inside one word (`--tools=phpstan,psalm`, a brace glob) earns nothing. So do `sh -c` and `bash -c` strings, the word after an unknown wrapper's ` -- ` (`dotenv -e .env -- eslint .`, `lerna exec -- eslint`), `composer run` and `run-script` with flags, `composer -d <dir>` (read from that directory's manifest), `npm run-script`, a `docker://` image named for the tool and another repository's reusable workflow named for it (both `via-action`). Still not credited, and named in the script's header: a variable holding the wrapper (`$PHP vendor/bin/phpstan`), `docker run`, `make`, `concurrently`, `npm-run-all`, a matrix command, another action's inputs (a retry action's `command:`), a local action, and any action outside the map.
- **A run the script cannot read is now `mentioned`, not silent.** When no record credits a configured tool but a workflow, or a script its text reaches, still names it outside comments, `name:` values and `paths:` filters, or runs a `make`, `just`, `task`, `turbo` or `nx` target named for it, the script prints `ci <workflow> <tool> mentioned`: `make phpstan`, `docker run … phpstan`, a matrix value, a local action, and also an install or an `echo`. It credits nothing: `analyzer-triage` opens the workflow before grading, never lowers a finding on it and never takes it as proof of a run. The dependency checkers get it too. A target with another name (`make lint`) still earns no record. `analyzer-triage` now checks for an unread wrapper tool by tool, not only when no tool has a record.
- **Fixes in the same reading.** A job whose id is `run` was taken for a `defaults: run:` block and skipped whole; a command in a trailing `# comment` was read as a run; `npx pa11y-ci`, the invocation the detector prints, now credits pa11y (the old pattern refused the hyphen); a Lighthouse CI run reads `ci … lighthouse-ci`, the analyzer record's name (was `lhci`); `npx @lhci/cli` and `npx @axe-core/cli` count; `biome format`, which runs no lint rule, no longer credits biome (`check`, `ci` and `lint` do).
- **`/code-review:review`'s rv/ sweep runs from the repository root.** The line read `.cc-artifacts/code-review/rv` relative to the shell's directory, so from a subdirectory it missed the root's patches. It now runs in `$(git rev-parse --show-toplevel)`; outside a git work tree it fails with git's error and removes nothing. The command says to write the patch and the saved structural pass at that root too.
- Standing: gate. `detect-analyzers.test.sh` 136 → 262 checks, 71 of them red against 0.39.1. Three of 0.39.1's cases (installing a dependency checker or naming its config is not a run) now forbid a crediting record instead of any record, since `mentioned` may name the tool; `rv-sweep.test.sh` 14 → 17, the subdirectory and outside-a-work-tree cases red against 0.39.1.

## 0.39.2 — 2026-12-09

- **The structural row quotes code-architecture's trigger whole.** The "module" narrowing moved into code-architecture 0.21.7's `lane.tsv` trigger, which `review.md` quotes, so the line the dispatch reads and the line its owner declares are one text, held equal by `scripts/__tests__/review-trigger-parity.test.sh`. The narrowing itself is unchanged: a new file inside an existing directory, or a test file, does not dispatch the structural pass by itself. Standing: gate for the parity; agent-graded for the dispatch.

## 0.39.1 — 2026-12-09

- **deptrac before 0.19 gets an invocation it can run.** `detect-analyzers.sh` passed `--config-file` to every deptrac, an option 0.18 and earlier do not have. It now reads deptrac's version from `composer.lock`, else `vendor/composer/installed.json` (`qossmic/deptrac-shim`, `qossmic/deptrac`, `deptrac/deptrac`, `sensiolabs-de/*`): before 0.19 the config goes as an argument (`analyse depfile.yaml`), 0.19 and later get `--config-file`. With neither entry a `depfile.*` config, the pre-0.19 default name, gets the argument form; `deps.md` says to rerun with `--config-file` when a newer deptrac rejects it.
- **The ArchUnit run on Gradle is told not to write the freeze store.** Gradle hands no `-D` to its forked test JVM, so the review could not stop a run from re-recording violations and had to skip it under `freeze.refreeze=true`. The printed Gradle invocation now prefixes `JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Darchunit.freeze.refreeze=false -Darchunit.freeze.store.default.allowStoreUpdate=false"`, which the test JVM inherits and which keeps any value the shell already sets. Checked once, not gated: on Gradle 9.9.3 / JDK 21 (`gradle:jdk21-alpine`), a one-rule ArchUnit fixture with `freeze.refreeze=true` and a new violation, run through a daemon started without the variable, failed the frozen rule and left the store unchanged under the printed invocation, and passed and rewrote the store without the prefix. The harness gates only the printed string (standing for the route: recorded); `deps.md` still has the agent compare the store before and after, for a build that replaces the test task's environment or sets its own `systemProperty`.
- **A rule class Maven never runs is named.** Surefire selects only `Test*`, `*Test`, `*Tests` and `*TestCase` unless a pom names its own includes, so `mvn verify` skipped a class such as `ArchitectureRules` while CI read as enforcing it. The detector prints `strictness archunit outside-surefire-includes <Class>` for a rule file whose rule class (the one carrying `@AnalyzeClasses`, else the one holding `@Test`) matches none of those names, nor failsafe's `IT*`, `*IT`, `*ITCase` when a pom binds `maven-failsafe-plugin` outside `<pluginManagement>`, and no pom names an `<include>`. Rules only failsafe runs earn `via-tests` only from a `verify`, `install` or `deploy` goal without `-DskipITs`; when every rule file is outside, no Maven step earns it.
- **CI credit for a dependency checker or ArchUnit is read from `run:` values only.** Other keys (a step's `name:`, setup-php's `tools:`, a cache `path:`, `working-directory:`) and `#` lines no longer count; a `run:` value written over several lines (folded `>`, literal `|` with `\` continuations, a plain multi-line value) or in a flow mapping (`{ run: … }`) is read as one command, so `-DskipTests` on the next line withholds the `via-tests` credit. A dependency checker counts only as the command word of a command, after assignments and a wrapper (`npx`, `bunx`, `pnpm exec`, bare `pnpm` or `yarn`, `npm exec|run`, `uv|poetry|pipx|pdm|hatch run`, `python -m`, `php`, `env`, `sudo`, `pre-commit run`'s hook id, `tox -e`'s env name): `npx dependency-cruiser@16`, `pre-commit run import-linter` and `deptrac;` count, while `composer install|bin|require`, a pip, pipenv or conda install, `docker pull`, `chmod`, an `echo` argument, a config file name in a `paths:` filter and a `defaults: run:` mapping do not. A checker run inside a shell `-c` string, `docker run`, `make` or a script file is not seen. A word after bare `composer`, `pnpm` or `yarn` that is the tool's own command (`composer require`, `pnpm add`) never queues a script, while a name after `run` always does (`npm run validate`, `composer run-script check`).
- **`/code-review:review` clears its own scratch.** Before it writes the reviewer patch it removes its `diff-*.patch` and `arch-*.md` files in `.cc-artifacts/code-review/rv/` that are 14 days old or older (13 MB had piled up in one checkout); other names, symlinks and a symlinked `rv/` are left alone. The line uses `find … -mmin +20160 -exec rm -f`: command-guard asks before `find -delete`, and BSD find rounds `-mtime` up a day. Standing: gate for what the line removes and for command-guard letting it run (`scripts/__tests__/rv-sweep.test.sh` runs it from the command file); running it is agent-graded.
- **The structural row's trigger is held to code-architecture's.** `scripts/__tests__/review-trigger-parity.test.sh` fails when the trigger `review.md` quotes differs from `code-architecture/lane.tsv`'s for its reviewer. The row now reads "module" as a package, namespace, layer or directory of its own, so a new file in an existing directory or a test file does not dispatch the reviewer by itself (in ES and Python every new file is a module); a new interface, protocol or abstract type, or a new export from a package's public entry, still does. When the host built-in ran the generic pass, `Not checked:` now says nothing checked speculative generality, instead of naming a cue that did not run.
- Docs: `deps.md` names the cases where a checker does fail on an uncovered unit (deptrac's `--fail-on-uncovered`, dependency-cruiser's `allowed` at `allowedSeverity: error`); `analyzer-triage` lists dependency-cruiser's baseline reporter (`--output-type baseline`) and ArchUnit's `allowStoreCreation` among the writers to ask about, and says command-guard's config-guard notes rather than asks, pointing at command-guard's README for what it reads; `deps.md` names the rerun for a deptrac that rejects either invocation form, and a Gradle test task's own `systemProperty` or `jvmArgs` as what can beat the overrides. The detector's section banners are gone. Harness: `detect-analyzers.test.sh` 80 → 136 checks, 33 of them red against 0.39.0, including negative fixtures for dependency-cruiser and import-linter installed with no rules file.

## 0.39.0 — 2026-12-07

- **`/code-review:review` runs a structural pass.** The fan-in named no code-architecture agent, though its own text calls such an omission a defect in that file, and `code-reviewer` and the review deferred structure and YAGNI to an architecture reviewer nothing dispatched. A diff matching code-architecture's lane trigger for its reviewer ("adds or moves a module, an interface, or a public unit boundary, or a design doc / service topology was drafted or changed") now dispatches `code-architecture:architecture-reviewer` with the same patch file and prompt rules as the other reviewers; it shows in the `- [ ]` checklist and its findings enter the verdict as `[PLAUSIBLE]`, citing the import or call that creates the edge, without the correctness refute pass, whose failing-input form and "stylistic call" row would drop a design finding. At most once per reviewed commit and scope: the return is saved to `.cc-artifacts/code-review/rv/arch-<short tip>.md`, the tip being the commit under review (HEAD, or a branch or PR head that is not checked out), under a first line recording tip, scope and tree. A later review reuses it only when all three match and both trees are clean; anything else dispatches again, so a review of another PR from the same checkout, or after uncommitted fixes, never inherits stale findings. The short lane no longer takes a move across directories, packages or namespaces. code-architecture not installed: `Not checked:` says structure was not reviewed. `/code-architecture:yagni` is not dispatched; it stays the user's to run. Standing: agent-graded.
- **The analyzer run finds a configured dependency checker.** `scripts/detect-analyzers.sh` reports deptrac (`deptrac.php`, `deptrac.yaml`, `depfile.yaml`; baseline `deptrac.baseline.yaml`), dependency-cruiser (`.dependency-cruiser.*`; `--ignore-known` when `.dependency-cruiser-known-violations.json` exists; the severity of the cycle rule, found by `to: { circular: true }` whatever its name and read from its own object, `warn` when it states none, as `--init` writes it, and `inherited` under `extends`), import-linter (`[importlinter]` in `setup.cfg` or `.importlinter`, `[tool.importlinter]` in `pyproject.toml`; `ignore_imports`) and ArchUnit (test classes, by declared name, in files importing `com.tngtech.archunit` with `@AnalyzeClasses` or `@Test`, run per class through Maven with refreeze and store updates off, or each Gradle project's test task; every module's `archunit.properties` and its module-relative freeze store; `freeze.refreeze` and `archRule.failOnEmptyShould`), plus a `ci … archunit via-tests` record for a Maven phase or Gradle task that runs the tests. A checker counts only with its rules file, so a repo with none configured gets no record and nothing runs; the skill says that means none of the four, not that no boundary rule exists. A checker is run even on a green CI, since only its run lists the units no rule covers. The script parses under macOS's bash 3.2 (`case` patterns inside `$(…)` take a leading `(`). The fan-in's analyzer row sends a checker to `analyzer-expert`, which reads the new `analyzer-triage/references/deps.md`. Standing: gate — `detect-analyzers.test.sh` 47 → 80 checks; 11 of the first 19 fail against 0.38.3, 9 of the next 10 against the PR's first commit, and 3 of the last 4 against its second (the fourth, a Gradle `via-tests` record, and a rewritten severity case fail only against a broken detector). The bash 3.2 case runs only where a `bash:3.2` image is already present, so CI skips it.
- Labels: `code-reviewer`'s deferral and the review's Structural/YAGNI line now point at the dispatched structural pass, or say no structural pass ran. `analyzer-triage` says command-guard's `config-guard` names none of the checkers' baseline flags, so that rule stays agent-graded for them.

## 0.38.3 — 2026-11-23

- **code-reviewer's history pass says when it was skipped.** With no blame sections in the patch the closing line reads `history pass skipped — no blame`; the "Grep over the transcript's diff context" fallback is gone, since no caller passes a transcript. Standing: recorded.
- **analyzer-expert resolves commands its references name.** A literal `CLAUDE_PLUGIN_ROOT` in an analyzer-triage reference is read as this plugin's root. Standing: recorded.

## 0.38.2 — 2026-11-21

- **The short lane is a conjunction in both commands.** `/code-review:review` and `/code-review:comment-review` read "a trivial, single-file, or purely mechanical change earns a one-line verdict", so a 400-line single-file change could end unread, and any single-file `comment-review` target was skipped. Both now take the one-line verdict only for a change that is single-file AND purely mechanical AND under the 5-file, 300-line thresholds, as the `code-reviewer` agent already did; `comment-review` on a path is always the deep pass. Standing: agent-graded.
- **`[CONFIRMED]` says what it carries.** In `/code-review:review` it means a fresh-context reader with Read, Grep and Glob only could not refute the finding; it ran nothing, and the review now says so. `comment-review`'s self-refute drops or downgrades a critical finding only on a cited line or command output that contradicts it; an uncited doubt keeps it as `PLAUSIBLE`. Standing: agent-graded.
- **`comment-review` hands up when the ask is wider than comments**, a bug, smell or convention review of the same scope, instead of on files "outside this plugin's surface", which never decided anything. The ultra-assess suggestion is offered only when task-runner is installed.
- Labels and routes: the debt ratchet's "never `--update-baseline` to go green" rule is `recorded` (was `unenforceable`; no hook asks before it, though one could); the review-debt nudge's README standing is gate for when it fires (`review-debt.test.sh`), not "advisory"; `analyzer-triage`'s UI reference sends motion review to `ui-ux`'s motion-best-practices skill directly, since the review fan-in does not route motion; `comment-discipline` no longer claims every worker agent carries a "Code shape" section.


- **`hooks/review-debt.sh` ignores desktop-app events.** A `<ci-monitor-event>` (Auto-fix's CI report), a `<side-sessions-event>` or a bare `<cross-session-message>` prompt is now a harness frame in the shared prompt-shape block, so it no longer draws this hook's prompt-time reminder. Standing: gate for the block's byte-identity (`validate.sh`); the frame case is exercised in ask-ledger's `ledger-hook.test.sh` 17a–17b.

## 0.38.0 — 2026-11-14

- **`/code-review:review` writes the reviewer diff to `.cc-artifacts/code-review/rv/diff-<short HEAD>.patch`** (was `.claude/code-review/rv/`), with the `*` `.gitignore` in `.cc-artifacts/code-review/`. Claude Code refuses a Write under `.claude/`; `.cc-artifacts/` is the one folder every marketplace plugin now writes its project artifacts to.
- **Hook state with no plugin data dir moves to `.cc-artifacts/code-review/` and `.cc-artifacts/comment-discipline/`** (was `.claude/…`): review base, seen, fired and credit files, deny and density markers, bash-effects markers, through the shared plugin-state block in `conventions.sh`, `density.sh`, `review-debt.sh`, `scan.sh` and `verbosity.sh`. They start fresh, so a context's review base is re-recorded on its next prompt. The `$HOME/.claude/comment-discipline/` ledgers do not move.
- **`review-debt.sh` stays silent during a task-runner run in `.cc-artifacts/task-runner/`**, else in `.claude/task-runner/` while the new dir does not exist, and counts no file under `.cc-artifacts/`.
- Standing: gate (`review-debt.test.sh`, with an old-path-only run case; `cwd-guard.test.sh`; `elision-guard.test.sh`; the marketplace repository's comment-discipline smoke harnesses); agent-graded that a reviewer dispatch names the diff path.

## 0.37.0 — 2026-11-12

- **New: the `analyzer-expert` agent, the `analyzer-triage` skill and `scripts/detect-analyzers.sh`, merged in from toolchain-experts.** That plugin left the marketplace. If you had it installed, this plugin now carries it; uninstall the old one.
- **Five expert agents became one.** `php-expert`, `ts-expert`, `react-expert`, `vue-expert` and `ui-expert` are gone. `analyzer-expert` reads one reference per language in the diff, under `skills/analyzer-triage/references/`, holding the same checks word for word. A `.tsx` edit used to match three agent descriptions. Standing: agent-graded; whether one agent triggers as reliably as five is not measured.
- **`/code-review:review` dispatches `analyzer-expert` from this plugin**, so the analyzer run no longer depends on a second install.

## 0.36.0 — 2026-11-10

- **The prompt-box review suggestion is removed.** `hooks/suggest.ts` offered `/code-review:review` after a turn that edited three or more code files. On the owner's machine its counter read 11 shown, 0 accepted. The plugin ships no hooks module now; the unreviewed-changes reminder, which speaks to the model, is unchanged, and `CC_SUGGEST` no longer does anything here.

## 0.35.0 — 2026-11-08

- **Critical and high findings are re-checked in a fresh context.** `/code-review:review` no longer refutes its own `critical` and `high` findings in the context that raised them: it dispatches the `code-reviewer` agent once per such finding, all in one message, with the finding, the patch file and the false-positive checklist, and asks it to prove the finding wrong against the working file. A refuted finding is dropped, or downgraded with a note when only its severity fails; a confirmed one opens its problem clause with `[CONFIRMED]`. `medium` and `low` findings, a refuter that answers neither way, and every finding when the agent cannot be dispatched (headless) get the checklist in the review's own context and open with `[PLAUSIBLE]`; `ReportFindings`' `verdict` carries the same label. Cost: one agent run per critical or high finding. Standing: agent-graded.
- **The unreviewed-changes reminder credits what a review saw, and says each thing once.** A review (a reviewer agent, a `code-review:review` or `security:review` call, the host's built-in `code-review`, or typing one of those) now records the content of every changed file, untracked and uncommitted included, and a file stays out of the count until its content changes: committing the reviewed work, a branch switch, a pull or a merge no longer brings it back. In the 2026-11-08 session four reminders charged a reviewed, just-merged branch again after `git switch master` and a fast-forward pull. The reminder also names a set of files at most once per base, plain or ship, so a ship prompt after a plain line over the same files, or a switch back to the same base, repeats nothing; until now a ship prompt always repeated a plain line once. A background reviewer is credited at launch, with the content it was handed. Residual: a review is still recognised by name, so a reviewer handed one file credits the whole range, and work nudged on a branch and then merged may be named once more against the trunk's base. Pinned in `scripts/__tests__/review-debt.test.sh` by seven cases red against 0.34.5, among them "merged and pulled after a background reviewer: only the file changed since counts" and "9 files reviewed by the host's code-review while untracked, then committed". Standing: gate.
- **The `code-reviewer` agent has a refute mode.** A dispatch that opens with `Refute check` gets exactly one line back, `CONFIRMED — <evidence>` or `REFUTED — <reason>`, with no triage, passes, finding rows or closing verdict; `/code-review:review`'s refute prompt now opens with that phrase. A refuter that answers with neither word, or returns nothing, leaves its finding `[PLAUSIBLE]` and does not make the review `incomplete`, which now names only a dispatched reviewer other than a refuter. Standing: agent-graded.
- **Fixes to the reminder's once-per-range record and review credit.** A review now clears what the reminder already named, so a review of uncommitted work, where the base does not move, no longer silences a later auth change from that base (0.34.5 spoke there). The record also keys on the set of counted files, so different work of the same size from the same base, such as a second branch off the same commit, is named; the same set, or fewer files than the most named from that base, stays silent. A file name git prints quoted (one holding `"`, `\` or a control character), a submodule and a symlink are never credited, so a change to one after a review counts; a deletion the review saw stays credited. The state files are written whole and renamed into place, so the refute pass's concurrent reviewer launches cannot leave a half-written base. Residual: unreviewed work smaller than the most already named from the same base stays silent until it tops that count or a review clears it. Pinned in `scripts/__tests__/review-debt.test.sh` by four cases red against the first 0.35.0 build, among them "a review at HEAD == base: the file edited since speaks again, the one unchanged stays credited" and "9 other files from the same base, the same count". Standing: gate.
- **`comment-discipline`'s enforcement detail moved to `references/enforcement.md`.** The skill body keeps a short standing summary and the `COMMENT_DISCIPLINE_CEILING_TENTHS` knob; every deny shape, exemption, warning and Bash residual moved unchanged. The body is 162 lines and 9,350 bytes, from 197 and 13,959. Standing: gate (the body budget in the marketplace's `validate.sh`).

## 0.34.5 — 2026-11-05

- **The unreviewed-changes reminder no longer counts art, media or binaries.** Images, 3D models, Unity assets (`.meta`, `.mat`, `.controller`, `.anim`, `.prefab`, `.unity` and similar), audio, video, fonts, archives and compiled binaries are left out of the count and the "touches auth" list, in any letter case. A diff with no code or config file left says nothing. This answers issue 6 of the 2026-11-05 session retro, where Unity and Blender sessions drew the line for hundreds of art files. Pinned in `scripts/__tests__/review-debt.test.sh` by "art only: 10 binaries and Unity assets, guard in their names", "ship prompt with only art changed and untracked" and "8 code files beside 13 art files count as 8".
- **`guard` is an auth surface only as a word.** `Guard.php`, `guard.ts`, `src/guards/`, `admin.guard.ts` and a camelCase part such as `JwtGuard.php` still count; `SM_Env_GuardPost.cs`, `Fx_Guardian.cs`, `upg_guardpost.ts` and `safeguard.ts` no longer do. Every other auth word is unchanged. Residual: a guard class with a camelCase suffix, such as `TenantGuardTest.php`, no longer counts unless another auth word or an `auth/` directory is in its path. Same retro issue; pinned by "GuardPost, Guardian and guardpost in code paths are not auth" beside "guard as a word, a plural or a camelCase part is still auth". Standing: gate.

## 0.34.4 — 2026-10-29

- **A quoted finding is checked against the file before the verdict.** A finding line gains a fifth field, ``quote: `<excerpt>` ``, copied from the working file; `critical` and `high` findings must carry one. `/code-review:review` pipes its findings to the new `scripts/quote-check.sh`, which prints `ok`, `mismatch`, `missing-quote`, `unquoted`, `removed`, `undecidable` or `unparsed` per finding and exits 1 on a mismatch or a missing quote, 2 on an `unparsed` critical or high line; the review fixes the quote or the citation, adds a missing quote (a stack or dispatched reviewer's four-field finding is never dropped for format), drops a finding only when its code does not hold what it claims, and runs it again. The line's last `quote:` is checked; it matches when it is within 3 lines of the cited line, or of a cited range, with ASCII whitespace and no-break spaces dropped (one leading `+` or `-` from a patch line is forgiven; `…` or `...` marks a cut; a table cell's `\|` is read as `|` when the quote fails as typed; under 8 non-space characters is not judged). Severity words are read in any case, and `[high]`, a heading, a list of locations (`,` or `and`), a bold, backticked or Markdown-linked location, an en-dash range (`6–8`), a trailing `(symbol)` and a path holding `[ ]` (`app/blog/[slug]/page.tsx`) parse. An `unparsed` line is echoed only up to its `quote:`, so the quote never reaches the check's output. A missing, ambiguous, binary or over-1 MiB file is undecidable and fails nothing. For a PR or branch that is not checked out the review passes `--ref <target>`, and the quote is also looked for in `git show <target>:<path>`. A finding about deleted code quotes it as a trailing ``was: `…` `` field, which counts as a quote and is never checked (`removed`). The match rule is the byte-locked `templates/blocks/quote-match.md` in the marketplace repository. Residual: a true quote that proves nothing, a quote found elsewhere in the 7-line window, any `was:` quote, a file edited since the review that is not passed as `--ref`, and a medium or low line not in the finding shape. Standing: gate — `scripts/__tests__/quote-check.test.sh`, each case that must fire beside one that must not; whether a review runs it is agent-graded.
- **An unfinished review says `incomplete`.** The verdict gains `incomplete`, naming what is missing, when a pass `Checked:` lists as applied did not run, a dispatched reviewer returned nothing, or the quote check could not run (any exit other than 0 or 1); it never sits beside merge-ready. `Checked:` is now stated after the quote check and carries its last line. The `code-reviewer` agent closes the same way when a pass it owed did not run (5b without a diff and the short lane are not owed) or a file could not be read. Standing: agent-graded.
- **Every applied finding ends fixed or contested.** After an apply pick, the review closes each applied finding in a table, `| path:line | fixed | <changed path:line> |` or `| path:line | contested | <reason> |`, and `quote-check.sh --close` exits 1 while a row is neither or a finding has no row. Residual: the evidence column is taken on trust. Standing: gate for `--close` (same harness); agent-graded for whether the review runs it.
- **The review reads the changed code's tests as well as its callers.** `/code-review:review` and the `code-reviewer` agent grep the test files for the changed symbols. Standing: agent-graded.

## 0.34.3 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/debt-scan.sh`; `hooks/conventions.sh`, `hooks/density.sh`, `hooks/review-debt.sh`, `hooks/scan.sh`, `hooks/verbosity.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.34.2 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/conventions.sh`, `hooks/density.sh`, `hooks/paths.sh`, `hooks/review-debt.sh`, `hooks/scan.sh`, `hooks/verbosity.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-code-review.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.34.1 — 2026-10-26

- **The unreviewed-changes reminder no longer mentions per-card reviews.** It said "Per-card reviews do not cover cross-card changes" to users who never ran task-runner. It now says how many changed files have no review, the command to run and `CC_REVIEW_NUDGE=off`; an auth path reads "(touches auth: …)". When it fires is unchanged. Gate: `review-debt.test.sh` pins both texts and fails on "per-card".

## 0.34.0 — 2026-10-25

- **Next-step suggestion counts.** Each suggestion the prompt box reports shown adds one to `suggest.<transition>.shown`, and your next prompt adds `.accepted` (it sent the suggested command) or `.passed`, in this plugin's own `$.store` key `outcomes`; counts only, never text. `scripts/mod-outcomes.sh` in the marketplace repository prints them. Standing: gate for the counting (kit tests), recorded for what a count means.
- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally.

## 0.33.1 — 2026-10-15

- **`Checked:` names the level and finding limit the host's `code-review` ran at.** The built-in reuses the effort level you last typed (since Claude Code 2.1.223) and keeps a typed `--max-findings` (since 2.1.288) until `--max-findings default`, so a `/code-review low --max-findings 3` from last week silently sized the generic pass of `/code-review:review`. The command still passes neither, on purpose: the saved choice is yours, and this command has no level argument to replace it with. What changed is that `Checked:` now reads `host built-in (level high, limit 10)`, or `(level and limit inherited)` when the built-in names neither; type `/code-review <level>` or `--max-findings default` to change what it inherits. Passing a value from here would not have overwritten your choice: on 2.1.300 the host saves both only from a typed `/code-review`, never from a Skill-tool call (read from the CLI bundle, not run). On 2.1.223–2.1.287 only the level is saved and the limit is the built-in's default. Standing: recorded — nothing reads a review's output back.
- **A subagent's turn no longer resets the review suggestion's file count.** Since Claude Code 2.1.299 a subagent's or teammate's turn raises `turn.start` too, and the suggestion cleared its per-turn count on every one, so a main-loop turn that edited two code files, dispatched a subagent and edited a third drew no `/code-review:review` offer. A `turn.start` carrying `agentId` is now passed through and the main loop's count kept. On 2.1.291–2.1.298 a subagent's turn raises no `turn.start`, so nothing changes there. Standing: gate — `tests/suggest.test.ts` "keeps the turn's count across a subagent's turn start", red against 0.33.0.
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/code-review:review`'s `debt-scan.sh` line passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.33.0 — 2026-10-14

- **`/code-review:review` prints its fan-in as a checklist and `Checked:` accounts for every item.** In a real session the review delegated the generic pass, loaded none of the stack or resilience skills, and said the per-card reviewers had covered them; those reviewers had loaded none of those rubrics. Before the pass the command now prints one `- [ ] plugin:skill` line per installed skill or agent the fan-in selected, and `Checked:` names each as applied or puts it under `Not checked:` with why; an earlier review counts only if it loaded that same skill. Resilience is no longer a blanket six: each skill loads when the diff's content selects it (a process-boundary call, a try/catch or error type, a shared write, lock, retry or transaction, a log, metric, trace or health check, a query or I/O in a loop, a cache or payload size, a broker or event schema), and a diff with none loads none. `Checked:` opens with the generic-pass branch that ran, `host built-in` or `inline`, as its first token: one session dispatched `code-reviewer` in place of the built-in with nothing recording it. Residual: whether the model prints the checklist and honours it is unchecked. Standing: recorded — nothing reads a review's output back.
- **The review-debt nudge speaks at a ship prompt, before the merge.** It judged the diff once per commit, so in a real session a money diff that was still uncommitted when the user asked for a PR and a merge drew no nudge; it fired only after the merge, and the review it then prompted found a critical bug already on master. Now a prompt whose first 400 characters outside code fences say commit, push, merge, PR or pull request is judged at once, untracked files included, with a line opening "Before this ships" that names `/code-review:review <base>`. It repeats only when the count has grown since the last ship line. A prompt the harness wrote (a system reminder, task notification, Stop hook feedback, subagent hand-back or another session's message, by the frame test of the byte-locked `templates/blocks/prompt-shape.md` that skill-router, ask-ledger and taskmaster share) is not read for a ship verb; the hand-back marker makes a frame only where a line opens with it, so a ship prompt quoting it mid-sentence still gets the line. Residual: a ship verb is matched as a word, so "push notifications" counts and "land it" does not; a harness frame with another prefix is still read; a ship verb inside a code fence or past 400 characters is not read; untracked files count only at a ship prompt. Standing: gate — `scripts/__tests__/review-debt.test.sh` cases "uncommitted + untracked auth file at a ship prompt, same HEAD", "ship prompt after the plain nudge, same HEAD" and "the slash form /commit is a ship verb" fire, and "pre-commit is not commit", "merge-base is not merge", "push_notifications is not push", "a path holding merge is not merge", "ship verb inside a code fence", "ship verb past 400 characters", "task notification naming a merge", "Stop hook feedback naming a commit" and the five "harness frame naming a ship verb" cases stay silent, while "a hand-back marker quoted mid-sentence is the user's ship prompt" fires. `review-debt.sh` carries the re-pasted block (its question test now takes the caller's verb ERE; `to`/`into`/`onto`/`with` no longer end a ship phrase) and calls `cc_prompt_frame`, plus `cc_prompt_auth_surface` since the entry below.
- **Registration and sign-up paths are an auth surface, and the word list lives in the block taskmaster's reminder shares.** The auth-surface words moved from `review-debt.sh` into the byte-locked prompt-shape block as `cc_prompt_auth_surface`, beside the narrower word-anchored list taskmaster's work-shaped reminder reads on the prompt to withhold its "trivial, skip the questions" escape: a real session took that escape on a prompt disabling registration, and review later found the gap it left. The list gained `registration` and `sign-up` (`signup`, `sign_up`), since without them neither hook names a registration controller; sign-up counts only after a non-letter or as a camelCase part (`UserSignUpController`), so `DesignUpdatesController` and `AssignUploadsToFolder` do not. The block also brings the `/loop` tests, which this hook does not call: a re-fired prompt that says push still gets the ship line. Residual: a `Register.vue` outside an `Auth/` directory, an invite controller and a sign-up glued to a lowercase prefix (`presignup.tsx`) do not count. Standing: gate. `review-debt.test.sh` "a registration controller nudges as an auth surface" was silent before and "DesignUpdatesController and AssignUploadsToFolder are not sign-up" fired before; "a service registry is not registration" stays silent and "a camelCase SignUp controller nudges as an auth surface" fires; `pc_shared_blocks` holds the copies byte-identical.
- **A branch switch no longer charges that branch's commits to the session.** The base was reset only when it stopped being an ancestor of HEAD, so after a `git switch` to a branch built on it, a real session was told 162 of that branch's existing files had no review. The base now records its branch; on a change it moves to the commit the switch landed on (the HEAD reflog's newest checkout entry newer than the base), else to HEAD, so commits made after the switch, including on a branch created in the same turn, still count. Residual: switching away and back starts the count again; without a HEAD reflog the base moves to HEAD and drops commits made on the new branch before the next prompt. Standing: gate — cases "switched to a branch built on the base: its 10 files are not this session's", "a commit after the switch is counted alone" and "new branch and 8 commits in one turn: counted from the branch point".
- **Both nudge lines say per-card reviews do not cover cross-card changes.** A real session declined the nudge citing per-card reviews, while whole-branch passes in the same review found defects no card's review could see. Standing: the wording is pinned by the "9 committed code files nudge" case; whether the model then runs the review is agent-graded.
- **`/code-review:review` hands a dispatched reviewer the diff as a file.** `code-reviewer`, `architecture-reviewer`, `frontend-reviewer` and `ui-ux-reviewer` have Read, Grep and Glob only, yet were told to review "the diff" and, for history, to read a blame excerpt no dispatcher supplied; they re-read whole files and judged against memory. The command now writes the diff, untracked files and `git blame` for modified hunks to `.claude/code-review/rv/diff-<short HEAD>.patch`, names it in the prompt with "cite line numbers from the working file", and never tells such an agent to run git; `code-reviewer` reads a named patch first and takes its history pass from the patch's blame. The command also reads a bare `<sha>` as everything since it, working tree included, and an `RV-RANGE: <sha>` token (task-runner 0.47.0's run-close marker) as a marker, not scope. Standing: agent-graded — nothing checks that a dispatch named the file.
- **A prose line in a docblock is no longer refused as commented-out code.** In a real session `scan.sh` denied ` * Site => [server, repository, last deploy failed].` inside `/** */` — `Site =>` read as an assignment — and the worker turned tuples into keyed arrays and changed method signatures to get past it. Inside a docblock a code-shaped line now counts as code only with a token prose does not use (`;`, a `$var`, `->`, a call, an `=` assignment, a control-flow header such as `for (…`, a leading `import`, `export` or `return` with a brace, a trailing `{` or `[`) and not as a period-ended sentence of three or more lowercase words. Residual: commented-out code written as such a sentence passes; a plain `/* */` block and `//` lines are judged as before. Standing: gate — `scripts/smoke/comment-discipline-hook-tests.sh` "docblock: Shop => [owner, warehouse, last sync failed]. is prose…", "…draws no warning either" and "a period-ended sentence holding an = is prose" are red against 0.32.1; "$total = sum($rows); inside /** */ is still denied", "// $x = foo(); outside a docblock is still denied" and six "docblock: … inside /** */ is commented-out code" cases with no semicolon (`import { legacyFetch } from "./legacy"`, `while (queue.length) {`) pin the true positives.
- **`density.sh` judges an Edit or a Bash write only when it adds prose.** 7 of 11 warnings in reviewed sessions followed edits that added no comment line — a 3-line prop edit was told about the whole file's existing density. After an `Edit` or `MultiEdit` the file is measured only when it holds more prose comment lines than the same file with each `new_string` swapped back to its `old_string`, so a line added inside a Python docstring, a `/* */` block without `*` leaders or a Ruby `=begin` block counts; past 256 KB, or when a `new_string` is empty or not on disk, the `new_string`s are counted against the `old_string`s, a fragment opening inside a docblock read as one. After a Bash command, only a target the command wrote a prose comment line to (heredoc bodies, and echo/printf arguments with their redirects, flags and quotes dropped), or a redirect whose text no echo, printf or heredoc spells (`{ echo …; } >> f`, a generator), which is measured whole. A `Write` keeps the whole-file ratio. The count runs after the three-warning cap and the per-file dedup, so a spent session starts no awk for it. Residual: `sed -i`, `perl -i` and printf's substituted text are never measured now; a `new_string` that also appears above the edit is swapped back there. Standing: gate — `comment-density-tests.sh` "added: …" cases; six are red against 0.32.1, and "…inside an existing Python docstring…", "…no * leaders…", "…Ruby =begin…", the three echo cases, the `{ echo; echo; }` group and "a fourth Edit adding prose after three warnings starts no awk" pin the rest. The harness's other on-disk `Edit` and Bash cases now add a comment line, and `cwd-guard.test.sh`'s density probe is a `Write`.
- **An interface is not judged for comment volume.** An interface has no bodies, so its docblocks — summaries, why-clauses, contract facts — breach any ratio; in a reviewed session a worker deleted a real why-clause from one to pass. In PHP, TypeScript, Java, Kotlin, C#, Swift, Go, Scala, Dart and Groovy, a file is now skipped by both lanes when it declares an `interface`, an `abstract class`, a Swift `protocol` or a Go `type X interface`, every other line outside comments is an import, package or namespace line, an annotation, a type alias or an enum, and no declaration holds a body (`)` then `{`, a Kotlin `) =`, a C# or Dart `=>`, a `get`, `set` or `init` accessor's `{` or `=>`, a `static {` initializer — a C# abstract class of block-bodied accessors and a Java one with a static block read as all-abstract until a range review). A component, function or class beside the interface makes it an implementation file, judged as before; a brace-less language declares nothing, so a Python `protocol = "tcp"` is judged. The file is read one line at a time and left at the first other line. Typed `@param`/`@return`/`@throws`/`@var` lines were already not prose (since 0.26.0); a golden case now pins it. Residuals: a Python ABC is judged; a member typed `(): { … }` reads as a body, so that file is judged; an arrow function assigned to an abstract class's property reads as no body; the lines a typed tag's text wraps onto still count as prose. Standing: gate — "contract: …" cases; the three interface cases are red against 0.32.1, "its twin with method bodies is still refused", "an interface beside 12 expression-bodied components…", the Kotlin, C#, Python, Ruby and block-comment cases pin the true positives ("a C# abstract class with block-bodied accessors and a Java abstract class with a static block are refused…" red against the first cut), and "a 3.8 MB interface is read whole on both lanes within 5 s each" the cost.
- **The in-command `cd` test drops heredoc bodies with the shared scan.** `hooks/paths.sh` carried its own one-line body awk, also copied into three other plugins. That awk opened a body at a `<<` inside quotes or after a `#`, read one heredoc per line, cut a delimiter at its first non-word character and dropped an unterminated body to the end. To make up for this it counted any `cd` anywhere once a `<<` sat in quotes, after `\` or in `$((`. It now calls `cc_strip_heredoc_bodies cd` (`templates/blocks/heredoc-bodies.md`, command-guard's scanner), which also keeps a body this shell runs (`. /dev/stdin <<EOF`, `source`, `eval`), so a `cd` there counts and one in a body `bash <<EOF` runs does not. That scan keeps every line after a `<<` it cannot place, and those lines are judged like the rest, so a `cd` inside a quoted string there is text again. Verdict change, measured on 2,611 distinct `<<` Bash commands from local transcripts: 2 commands with a `cd` inside a single-quoted argument and a real heredoc later now read as holding no `cd`, so their relative targets resolve against the payload cwd. Standing: gate — `pc_shared_blocks` holds the copy byte-identical; comment-density-tests, comment-discipline-hook-tests and `cwd-guard.test.sh` pass unchanged.
- **The comment hooks and the conventions pointer see files an interpreter wrote.** In four reviewed sessions 40–85% of code writes went through `python3 - <<'EOF' … open(p, 'w')`, and `scan.sh`, `density.sh` and `conventions.sh` read only the files a command names. After a Bash command that runs python, node, php, ruby, perl, deno, bun, `cp`, `mv`, `install` or `patch`, their `PostToolUse` lanes now read the files git reports changed or untracked since that hook's previous call, through the byte-locked `templates/blocks/bash-write-effects.md` (at most 8, `MAX_BASH_EFFECTS`), and feed each code file no target named to the logic a `Write` gets: `scan.sh` judges what the run added — the whole file when `HEAD` lacks it, else the `+` lines of `git diff -U0 HEAD`; `density.sh` measures the file only once it holds more prose lines than its `HEAD` copy, so a run that changed code in a file already over the ceiling is not told about the file's existing density; `conventions.sh` fires its one-shot on a code file. Every call a lane sees, an `Edit` or a command that wrote nothing included, dates the hook's own marker, and `conventions.sh` dates it with its one-shot spent too, since another context reads the same marker. Latency, a `ls -la && git status` call on a 2,786-file repo, 20 runs, median (max), before → after: `density.sh` 8.3 (9.2) → 14.7 (16.0) ms, `scan.sh` 8.4 (9.1) → 14.7 (15.2) ms, `conventions.sh` 8.9 (9.8) → 15.1 (16.5) ms, its one-shot spent 7.7 (8.1) → 14.8 (15.6) ms; the `PreToolUse` lanes are unchanged (8.4 → 8.4, 8.5 → 8.7 ms). A matching run that wrote nothing costs 17.7–18.0 ms, a python heredoc writing three `.php` files 62.7 (`density.sh`), 42.6 (`scan.sh`) and 23.9 ms (`conventions.sh`). A range review's second round on the block, folded in: a command that exits non-zero fires `PostToolUseFailure`, so all three hooks are registered on it for Bash and answer in that event's envelope (a red `python3 … && npm test` read nothing before, and the next call dated its writes away); `cat gen.py | python3` and `python3;ls` count; the marker holds the session's cksum and another session's reads as none; a `$HOME` root and `status.showUntrackedFiles=no` read nothing; a `.claude/` path is not skipped by the block (plugin state stays out by its dir's `*` `.gitignore`), so the hooks' own path exemption decides it as for a Write; a state dir made without a `.gitignore` gets one; one `find` over git's list, capped after it (30,000 untracked files: `scan.sh` 282 → 57 ms), and the regex under `LC_ALL=C` (`echo '<150 kB base64>' | base64 -d > logo.png`: `scan.sh` 244 → 21 ms, `density.sh` 243 → 21 ms); a command with a line over 8 kB is still not parsed for targets, but its effects are read (a python heredoc carrying a 40 kB data line was dropped whole); `conventions.sh` with its one-shot spent reads no effects (a matching call 17.9 → 13.3 ms). Re-measured on a synthetic 2,786-file repo, before → after that round, median (max): the non-matching call `density.sh` 11.5 (11.9) → 12.7 (13.2), `scan.sh` 11.6 (11.9) → 12.9 (13.3), `conventions.sh` 11.7 (12.0) → 13.0 (13.3) ms, the `PreToolUse` lanes unchanged (8.3 → 8.4, 8.9 → 8.7 ms); a matching run that wrote nothing 17.7–18.1 → 22.3–23.0 ms. Residual: no deny sees these writes; a writer named through another word (`npx prettier`, `make`), gitignored files, a repo with no git, a submodule's files, a `mv` or `cp -p` destination, a file written then reverted, the first such run of each session (and, with two sessions in one repo at once, any after the other's call), files past the eighth (counted before the hooks skip a non-code file) and a file over 1 MiB (`scan.sh`) or 256 kB (`density.sh`) are missed; a `run_in_background` command's hooks run at its launch, so its writes are read only by the next matching call; a file an IDE or a parallel agent changed since the hook's previous call is read as the run's write, and a change uncommitted since `HEAD` as what the run added, so a comment an earlier `Edit` added can draw a second warning; with parallel contexts a write is lost when another context's call ends while the command runs. Standing: gate — `comment-density-tests.sh` "effects: …" (the python write, the prose line added to a committed file and the marker case are red against 0.32.1; "a committed file over the ceiling whose code a python run changed is not judged on its existing density" is red against a whole-file read), `comment-discipline-hook-tests.sh` "effects: …" (three red against 0.32.1; "a committed noisy comment is not judged when a python run changes another line" red against a whole-file read), `conventions-hook.test.sh` "a code file a python heredoc wrote fires" and the marker case (red against 0.32.1); "a file an Edit wrote before the run…" in all three and "a code file written before a spent context's last call" are red against a hook that dates its marker on Bash calls only, or only while its one-shot is unspent. The round's cases — `comment-density-tests.sh` "effects: a failed python run…", "…another session dated…", "…a 40 kB data line…", `comment-discipline-hook-tests.sh` the same three, `conventions-hook.test.sh` "a spent context's matching run reads no effects", "a failed python run…", the registration and "a python run in a session that did not date the marker" — are 10 assertions red against 0.33.0's first cut.

- **A registered run on a branch that shares a tag's name reads as active (2026-10-15).** The shared mod kit read the branch with `rev-parse --abbrev-ref HEAD`, which prints `heads/<branch>` when a tag has the same name, so the review suggestion treated the run as absent and offered a review mid-run. It now reads `symbolic-ref -q HEAD`, as task-runner records it: exit 1 is a detached HEAD, any other git failure leaves the branch unknown and the run active, and a sentinel naming no branch matches.

## 0.32.1 — 2026-10-14

- **`/code-review:review` states the `ReportFindings` `short_summary` limit: 60 characters.** The field mapping named every other field and left this one out, so in a real session the review wrote a longer summary, the tool rejected the call with an InputValidationError, and the findings had to be emitted again. The mapping now says a `short_summary` is at most 60 characters. Residual: a model can still write a longer one, and nothing re-reads the call before it is sent. Standing: recorded — prose in `commands/review.md`, no harness drives a live review.

## 0.32.0 — 2026-10-09

- **The `/code-review:review` suggestion waits for a turn that edited three or more code files.** It used to appear after any single code edit, once per commit. In the real sessions measured on 2026-10-09, the two reviews typed after a suggestion-shaped turn followed turns that edited 7 and 5 files, and the 17 turns that edited one or two files drew none; three keeps both and drops the rest. A file edited twice counts once, and the count starts afresh each turn. The review-debt nudge for the model is unchanged.

## 0.31.1 — 2026-10-07

- **"Blocked at most twice per file" holds under parallel writes on Ubuntu 26.04.** `scan.sh`'s comment and elision denies and `density.sh`'s ceiling deny claimed each try with `mkdir`, assuming it fails when a sibling call got there first. Ubuntu 26.04's `/usr/bin/mkdir` (uutils coreutils 0.10.0) exits 0 when it loses that race, so two parallel writes to one file could both spend the same try: 20 at once were denied three times in 8 of 60 rounds (comment deny), 4 of 40 (ceiling) and 2 of 40 (elision), against 0 with GNU `mkdir`. Each try is now a file bash creates with noclobber (`O_CREAT|O_EXCL`), and after the change all three measured 0 over the cap. A `.d1`/`.d2` directory left by 0.31.0 in a running session still counts as a spent try. Standing: gate — each harness runs the hook against a `mkdir` that reports success and creates nothing, and fails if a third write is denied; that proves the claim no longer trusts `mkdir`, not that `O_EXCL` holds on every filesystem.
- Not changed: the residual stated in both hooks — the bound is spent on a deny, which does not prove the write landed.

## 0.31.0 — 2026-10-06

- **`/code-review:review` is offered in the prompt box after a code edit, on Claude Code 2.1.291 or later.** A hooks module, `hooks/suggest.ts`, listed under `modules` in `hooks/hooks.json` beside the classic hooks, suggests `/code-review:review` (Tab accepts it) at the end of a main-loop turn that ran a `Write`, `Edit`, `MultiEdit` or `NotebookEdit` without a refusal or an error, on a file inside the repository that is not `.md`, `.mdx`, `.txt` or `.rst` (any case) and not under a `docs/` directory of the repository. Silent for edits made while a task-runner run is registered on the current branch and when one registers before the turn ends, while a phase sentinel under two hours old that this session holds or that names no session is live, and outside git or before the first commit. Once shown, it is not offered again for the same HEAD in the session; one the host did not show is offered again at the next turn end. The review-debt nudge is unchanged and still fires: it speaks to the model, this speaks to you. Off: `CC_SUGGEST=off` (environment only; it also silences taskmaster's, task-runner's and git-workflow's next-step suggestions; Claude Code's own is not suppressed). With mods off, below 2.1.287, on 2.1.288-2.1.290 or with the switch off it offers nothing; on 2.1.287 with mods on its `tool.call` hook still registers, and that CLI's bug breaking Bash and file search in worktree subagents (fixed in 2.1.288) applies even with `CC_SUGGEST=off`: upgrade the CLI or turn mods off. `hooks/cc-kit.ts` is a byte copy of the marketplace's shared mod kit. 17 cases in `tests/suggest.test.ts` run under `claude plugin test`.
- Not covered: the outside-git and first-commit silences have no test; another plugin's suggestion at the same turn end replaces this one, and Claude Code's own is not suppressed. Unmeasured: whether the suggestion gets more diffs reviewed.

## 0.30.0 — 2026-10-05

- **A write that would lose code to a placeholder comment is refused.** `scan.sh`'s `PreToolUse` lane denies a `Write`, an `Edit` or `MultiEdit`, or a Bash heredoc that replaces the file (`cat > f`, `tee f` without `-a`), over an existing governed file with a non-blank line only when both hold: a non-blank line of the replaced text (the file on disk, or the `old_string`s) is gone from the new text, and a new placeholder comment appears — `// ... existing code ...`, `{/* ... existing JSX ... */}` in a `.tsx`, `<!-- ... rest of the template -->` in a `.vue`. Over such a file a pure addition draws neither a refusal nor a warning. An `Edit` needs two comparisons to agree — the whole file after the edits against the file on disk (CRLF line ends normalised), and the `new_string`s against the `old_string`s; on disagreement there is neither a refusal nor a warning, and over 1 MiB or when the file holds no copy of an `old_string` the second comparison decides alone. A placeholder is a comment body, brackets enclosing the whole body aside, that an ellipsis opens (no name glued to it) or closes, and that holds nothing but a listed phrase and then filler once every ellipsis, bracket, `,`, `;` and `:` is set aside — after an opening ellipsis any listed phrase (a `the` allowed first), otherwise a code noun starting the body (`existing code`, `rest of the file`, `remaining methods`, `logic unchanged`, `other fields` and their siblings; `same as above`, `omitted`, `previous code` and `keep (the) existing (code)` count only after an opening ellipsis); filler is `unchanged`, `remain(s)`/`stay(s)` + `(the) same` or `unchanged`, `as before`/`above`/`is`, `here`, `goes here`, `omitted`, `elided`, `kept`, `for brevity`, `intact`, `if needed` and `as needed`, bracketed or not, and nothing else — so `// ...existing code...` and `// rest of the code remains the same ...` count and `// Other fields are omitted...` does not; a doc-comment line (`/** */`, `///`, `//!`, a docstring) never counts. The README gives the full list. The reason starts `elision-guard:`, names the placeholder line, says to re-read the file and write it whole or use `Edit`, and ends with its switch (plus the Bash suffix on a heredoc). The path exemptions do not apply, a generated marker does, a `Write` over a file over 1 MiB is not compared, an appending heredoc is never judged, and neither are doc-example lines or text inside multi-line strings (JS/TS/Vue/Svelte template literals, Go raw strings, Python and Kotlin/Java/Swift/Scala/Groovy/Dart/C# triple quotes, shell quoted strings and heredoc bodies). Standing: gate.
- **Its own switch and its own budget.** `CC_ELISION_GUARD=off`, or the new `/config` option `cc_elision_guard`, turns the deny into a warning; `CC_COMMENT_GUARD=off` leaves it on. Two denies per file per session on a budget of its own; a call that trips it and a comment deny prints the elision reason alone and spends only the elision budget, so one file can draw up to four `scan.sh` refusals across the two.
- **A warning when a placeholder gets through.** A placeholder in a new or empty file, an ellipsis-only comment, a write past the two-deny bound and any write with the deny off draw a one-shot `PostToolUse` warning naming the line, from a marker the `PreToolUse` lane leaves; `CC_REMIND=off` silences it and leaves the deny on. Standing: the emission is pinned by `scripts/__tests__/elision-guard.test.sh`; its effect is unmeasured.
- **Still missed.** Placeholder wording outside the list; a placeholder trailing code on its line; a markup comment spanning lines; an ellipsis glued to a name with no closing ellipsis (`// ...existing code`, `...$rest`); an ellipsis neither opening nor closing the body (`// keep ... existing code`, `// existing code ...;`) or bracketed (`// [...] existing code`, `// existing code (...)`); one closing it after no code noun (`// omitted ...`); a closing ellipsis after a `the` (`// The rest of the code remains the same...`); a listed phrase not at the body start (`// ... and the rest of the file`) or followed by anything but filler (`// ... rest of the file is unchanged ...`); any line of a doc comment; a placeholder inside a multi-line string; every line after an unbalanced backtick or a `$(( 1 << y ))` up to the next one, or after a `/\/*` regex read as an opening block comment; a placeholder added where no line is removed; an `Edit` adding a placeholder line the file already holds; an `Edit` whose `new_string` opens by closing a template literal and then adds a placeholder; a `Write` over a file over 1 MiB; and after two denies the write lands with only a warning, so code can still be lost. Read as comments, so their text can be refused or warned: PHP `<<<` and Ruby `<<~` heredocs, Rust raw and C# verbatim strings, Elixir and Julia `"""`, Perl `<<EOT`, Lua `[[ ]]`, C++ `R"(`, plain multi-line strings in Rust, PHP and Ruby. Standing: recorded.
- **One stated refusal.** A write that removes a line is refused for placeholder-shaped text inside a string the tracker misreads — a PHP `<<<` body, a template literal after a `/\/*` regex. It is pinned by a harness case ("misread string with a removed line is a stated refusal") and occurred in neither the samples nor the replays below.
- **`density.sh`'s refusal names the knob for a heavier house style.** It now says "A project that states a heavier house style sets COMMENT_DISCIPLINE_CEILING_TENTHS in its settings env (5 for 0.5:1)." before its bound sentence; the rest of the message, its ending included, is unchanged.
- **Docs that had drifted from the hooks.** The short rule's threshold is 50 non-blank lines — the counter never counted blank ones — in the README, `comment-discipline`, `lane.tsv` and `density.sh`'s header; `comment-discipline`'s closed keep list names an example for a genuinely non-obvious call, which its docblock section and the `code-reviewer` agent already allowed; the plugin description no longer reads as two denies per file in all; it says two for each deny; the README says `CC_COMMENT_GUARD=off` switches off the comment denies, not every deny; the `scan` lane row names the elision deny. The always-on budget, measured for this plugin alone, stays at 384 tokens: the plugin description is not part of that surface.
- **Credit and effect.** The elision deny is adapted from leonxlnx/taste-skill's output-skill (commit ce26fc25, MIT, © 2026 Leonxlnx), rewritten, nothing pasted. Unmeasured: whether it changes what the model writes. No eval with a control arm covers it.

### Measured on real code

On 2026-10-05, with `scan.sh`'s own counter on the grammar this release ships:

| sample | files | matches | genuine placeholders | false positives | ellipsis-only (warn only) |
|---|---|---|---|---|---|
| the plugin author's repositories | 14,584 | 3 | 3 | **0** | 2 |
| system and standard-library code | 1,992 | 0 | 0 | **0** | 8 |

The system sample's one committed placeholder, a "(rest of the file remains the same until …)" comment in a Homebrew package's C source, matched until the phrase had to start the body and only filler could follow it; it is missed now. Replay: 4,758 pairs of consecutive real git revisions across 80 of the author's repositories, each revision sent as a `PreToolUse` `Write` over its predecessor on disk under default settings, drew **0** elision denies (45 more pairs, over 2 MB or holding a 5,000-character line, were skipped; none reached the 15 s timeout). An independent review replayed 13,182 real `Edit`s and 5,326 `Write`s from session transcripts across 69 repositories with **0** allow → deny under default settings; it ran on the grammar before the last three tightenings (an unquoted ellipsis at the start or end of the body; doc-comment lines and closing ellipses; a listed phrase first and only filler after it), and they only removed matches. Every false refusal the reviews reproduced — template-literal, triple-quoted, shell-string and Go/Kotlin raw-string text, `...$name`, an `Edit` starting inside a string, a quoted or mid-sentence ellipsis, a doc-comment usage line, a TODO or prose sentence holding a listed phrase (`// Other fields are omitted...`, `// ... remaining cases return null`) — was narrowed out with a pinned case; none occurred in either sample.

### Cost

Measured on the build before the final rule (file cksum 3895726106; the phrase-then-filler rule was not re-timed) against 0.29.0's (master `e50113f3`):

| hook run | 0.29.0 | 0.30.0 | added |
|---|---|---|---|
| `PreToolUse` Bash call that writes nothing | 19 ms | 19 ms | +1 ms |
| `PostToolUse` `Write` of a one-line `.ts`, no warning pending | 43 ms | 64 ms | +22 ms |
| `PreToolUse` short `Write` adding a placeholder over a 1 MiB plain `.ts` at the cap | 42 ms | 297 ms | +255 ms |
| the same, a full-file `Write` (1,048,427 bytes) | 322 ms | 671 ms | +349 ms |
| `PreToolUse` `Edit` replacing one line with a placeholder in that file | 43 ms | 812 ms | +768 ms |
| short `Write` over a 1 MiB backtick-dense `.ts` | 44 ms | 786 ms | +742 ms |
| the same, a full-file `Write` (1,048,496 bytes) — the worst case measured | 252 ms | 1,633 ms | +1,381 ms |

Median of 20 runs per arm, arms interleaved, `/bin/bash` 3.2.57 and BSD awk on one macOS machine; "added" is the run's own median added time, so it can differ by 1 ms from the two medians' difference. The hook timeout is 15 s. Not timed: a write holding no ellipsis, which skips the comparison; a `Write` over a file over 1 MiB, which is not compared; an `Edit` on a backtick-dense 1 MiB file. Standing: these figures are **recorded**.

## 0.29.0 — 2026-10-05

- **`scan.sh` stops refusing code it read as a comment.** Its comment leaders were the same for every file type, so any line starting `*`, `#`, `//` or `-- ` was a comment: a shell `*)` case arm, C's `**pp = 0;`, `* sizeof(int));` or `#  endif`, Python's `**kwargs):` or `// count)`, and a Markdown `* item` in a heredoc were refused as commented-out code or as a restatement. A leader now counts only where the file's language has it (the README has the table), and a `*`-led line only inside a block opened by a line starting `/*`; the block closes at its `*/` and at the end of each `MultiEdit` edit and each heredoc. Allowed now: `*)`, `*.blade.php) key=blade ;;` and `*/.claude/worktrees/*/*)` in shell; `**pp = 0;`, `*++p = c;` and `* sizeof(int));` in C; `**pp = nil` in Go; `**r = 5;` in Rust; `**kwargs):` and `// count)` in Python; `* foo=bar` in a heredoc; `/*!40101 SET @A=@@B */;` in SQL; a `/* … */` or a `*/` followed by code on the same line. Still refused: `// const old = compute(counter);`, ` * const old = compute(x);` inside `/** */` with no `@example`, `# install curl` in a Dockerfile and `# build the app` in a Makefile. A comment is compared with the same line 0.28.0 compared it with.
- **Example code in a doc comment is not commented-out code.** Inside `/** */` the lines after `@example` up to the next tag, the lines of a fenced code block in any doc comment, and Rust `///` / `//!` lines are judged neither as commented-out code nor as a restatement.
- **Three refusals of docblock tags that carry a fact, removed.** A tag whose type the signature may not state (`@param list<User> $users`, `@param non-empty-string $name`, a class) is not dead. A typed tag that only repeats its name (`@param int $id`) is dead only when the signature below it types the parameter too; above `function f($id)` it is the one place the type is written. A bare `@return` or `@param` whose description wraps onto the next docblock line, the JDK's style, is not empty.
- **A TODO with an owner, ticket or URL is left alone.** `TODO(ana):` now rescues a TODO the way a ticket or URL does, and a rescued TODO is not judged any further: `// TODO #1: sort todos by date` above the line it names was refused as a restatement, and `// TODO(BILL-412): drop once v2 rollout completes (see ADR-7)` as commented-out code — the rescue now runs before the code check. Dockerfile parser directives (`# syntax=`, `# escape=`, `# check=`) are exempt.
- **Six new warnings, and no new refusal.** `PostToolUse` names twelve categories instead of six: `docblock tag padding (restates its name or type)`, `docstring restating the signature` (Python), `commented-out markup` (one-line `<!-- -->`, `{{-- --}}` and `{/* */}` in Vue, Svelte, PHP, Blade, JSX and TSX), `comment paragraph (one line is the budget)` (three or more `//` or `#` prose lines in a row), `section marker` (`//region`, `// MARK:`, `// Step 1:`) and `authorship stamp (git blame holds this)`. Lowercase `todo` / `fixme` at a comment's start join `bare TODO`; `updated:`, `new:` and `changed:` join change-narration. The deny lane refuses only the three categories it named before, every existing message string is unchanged, and the keep-cases and the `shortcut:` form stay silent. The README lists what each warning catches and spares.
- **One pass instead of a re-scan per comment.** Each comment walked forward to its restatement target, so a run of comments cost the square of its length; one backward pass now finds every target, and each target line is tokenised once.
- **`debt-scan.sh` counts a line holding a NUL byte once.** GNU grep, as on Linux, read a mid-line NUL as a line break and counted the line twice; every category now greps with `-a`, as the trigger-less `shortcut:` list already did. The five older rows are unchanged on every existing fixture.
- **Three fixes found before release.** Under a UTF-8 locale such as `en_US.UTF-8` the generated-file check did not strip a byte-order mark, so a generated file opening with one had its comments judged by both hooks and could be refused; `debt-scan.sh --age` skipped the markers of a file holding a NUL byte, and now reads only the source files the counts read, so a binary file adds no row; and the `code-smells` and `reuse-hygiene` skills pointed at a file only the marketplace repository holds.
- **Unmeasured: whether any of this changes what the model writes.** No eval with a control arm covers it.
- **Shared-block comments cut to contract and limits; behaviour unchanged.** The shared blocks in `scan.sh`, `density.sh`, `verbosity.sh`, `review-debt.sh` and `conventions.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. Each hook parses to the same code as before, compared by bash's own parser with comments ignored.

### Measured on real code

Each sampled file was written whole, as one `PreToolUse` and one `PostToolUse` `Write`, through 0.28.0's `scan.sh` and through this release's, on 2026-10-04.

| sample | files | refused by 0.28.0 | refused now | allow → deny | deny → allow |
|---|---|---|---|---|---|
| the plugin author's repositories | 14,584 | 1,376 | 889 | **0** | 487 |
| system and standard-library code | 1,992 | 576 | 501 | **0** | 75 |

The author's repositories: 96 of them, at most 400 files each in a seeded random order (seed 1), counted only — no file was read by a person, so how many of the 487 were false refusals is unknown. Deny → allow by file type: PHP 425, JS/TS 50, Blade 6, shell 3, Dockerfiles and Makefiles 2, Vue/Svelte 1; CSS, Kotlin, Python and SQL unchanged.

System code: the Python and Ruby standard libraries, the JDK sources and the macOS SDK's C headers (400 files each), Homebrew packages' C sources (253) and system shell scripts (139). Deny → allow: shell 41, C headers 19, C sources 8, Java 4, Python 3, Ruby 0. A reviewer read the 72 files the run before the last fixes freed: 66 were false refusals — shell `*)` and glob case arms (35 files), C `#  endif`-style directives (18), C dereference statements (5), wrapped doc tags (4), bullets in Python docstrings (3), a `/* */` followed by code (1) — and 6 were true refusals lost, all comments of a DTrace program held in a shell string. Across those 72 files 0.28.0 flagged 203 lines: 188 were misread code, 15 real comments. The final run, after the last fixes, freed 3 more Java files.

Files drawing each new warning (a whole-file `Write` is the warning's worst case; an `Edit` is judged on the text it adds):

| warning | author's repositories | system code |
|---|---|---|
| comment paragraph | 1,030 (7.1%) | 560 (28.1%): Python 186 of 400, Ruby 166 of 400, shell 50 of 139 |
| docblock tag padding | 15 (0.1%) | 44 (2.2%): Java 41 of 400 |
| docstring restating the signature | 0 | 13 (0.7%) |
| commented-out markup | 21 (0.1%) | 0 (no markup file in the sample) |
| section marker | 12 (0.1%) | 11 (0.6%) |
| authorship stamp | 0 | 0 |
| any warning, 0.28.0 → now | 1,590 → 1,919 | 897 → 1,076 |

No run reached the hook's 15 s timeout in either release.

### Cost

| `PreToolUse` `Write` of a `.ts` file | verdict in both releases | 0.28.0 | 0.29.0 |
|---|---|---|---|
| 4,000 code lines, a run of 4,000 `//` comments, 4,000 code lines | refused: 1,500 restating, 500 banners, 500 bare TODOs | 9.64 s | 0.25 s |
| 12,000 lines alternating a comment and the line it restates | refused: 6,000 restating | 0.54 s | 0.53 s |
| one 200 kB line (`// ` and 200,000 `x`) | allowed | 0.11 s | 0.10 s |

Wall clock of one `/bin/bash` hook run, median of 3 runs per release, on one macOS machine; 0.29.0 also adds one `comment paragraph` warning to the first row. Standing: these figures are **recorded**.

### Still missed

The README lists each: an `Edit` that starts inside a docblock; the comments of a program embedded in a heredoc or a shell string in a `.sh` file (the 6 lost refusals above); restatement in Rust `///` lines; the `*` lines of a block opened mid-line; MySQL `#` comments in `.sql`; multi-line markup comments; Ruby `=begin` blocks; a Python docstring that is not the first statement after a `def` or `class`; `.html`, `.erb`, `.twig` and `.astro` files, still judged by neither hook; a typed tag whose signature is not in the added text. `// new: set the total` above `total = 0` is now a change-narration warning, no longer a restatement refusal. A tag a linter requires (doclint, checkstyle, eslint-plugin-jsdoc, darglint) can draw the padding warning. Still refused as in 0.28.0: example code in a Javadoc `<pre>{@code …}`, a Doxygen `\code` block or a Go tab-indented doc example. Still warned as before: `# -*- coding: utf-8 -*-` as a `section banner`. BusyBox awk gives different output from the other awk builds on 5 test inputs; a comment run split across `MultiEdit` edits can warn as one paragraph; a `#` line inside a heredoc or a Python string counts toward a paragraph; a markup comment that restates its neighbour is not judged.

## 0.28.0 — 2026-10-03

- **A smell for names that hide what a unit does.** `code-smells` gains "Mysterious name": the body must be opened to learn what a symbol holds or does (`obj`, `info2`, `doStuff`); the fix is a rename, and when no truthful name exists, the unit does two jobs — split it, then name the halves. Standing: agent-graded, like the rest of the catalog. Where the host's built-in review runs the smell pass, the catalog only filters its findings, so this row adds none there.
- **A test before reasoning moves into a decision record.** `comment-discipline` no longer routes every displaced design rationale to "the ADR": a decision record is earned only when all three hold — costly to reverse, a surprise to a reader who lacks the history, a real alternative rejected — otherwise the PR or nowhere. The routing table defers to the same test. Standing: recorded.
- **Required call order is a contract fact.** It joins units, ownership and thrown conditions wherever the skill and this README list what a one-line docblock may state, and in the list `density.sh`'s refusal gives.
- **A repo's prose standards doc is a convention source.** `conventions.sh` names `CONTRIBUTING.md`, `.github/CONTRIBUTING.md`, `docs/CONTRIBUTING.md`, `CODING_STANDARDS.md`, `docs/CODING_STANDARDS.md` and `STYLEGUIDE.md` when present, on their own `standards:` line after any `configs:` line — paths only, never their contents. A repo with only such a doc now gets the hint, without the CI paragraph. `/code-review:review`'s convention pass (inline, and the filter over the built-in's findings) and the `code-reviewer` agent read the doc, and a finding drawn from a stated rule names its file and the rule. On the built-in branch the doc only filters the built-in's convention findings, so it adds none there. The doc is a source for naming, structure and idiom only; comment volume and docblock style stay with CLAUDE.md and the hook env. Not detected: other names, and lowercase variants on a case-sensitive filesystem. Standing: the hook line is gated by its harness; the review half is agent-graded.
- **The conventions harness runs from an installed copy.** `scripts/__tests__/conventions-hook.test.sh` finds the hook relative to itself instead of from the repository root.
- **Credit and effect.** These rules adapt mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock), rewritten, nothing pasted. Their effect on what the model writes is unmeasured: no eval with a control arm covers them.
- **The review grades the comments a diff adds.** `/code-review:review` and the `code-reviewer` agent gain a comment pass: each added comment is judged against `comment-discipline`'s keep-cases and kill-cases, a finding quotes the comment and names its kill-case, and comment findings are `low`. The command runs the pass on both branches, itself on the built-in one, which does not read this plugin's comment rule, and loads the skill. The agent loads no skill, so it carries a closed list inline — kept, one line each: why-not-the-obvious, an external constraint or upstream bug with a link or ticket, a deliberate no-op, a contract fact the signature cannot state, an example for a non-obvious call, a TODO carrying a ticket ID, the `shortcut:` form; killed: what the next line does, a signature-restating docblock, change narration, a why longer than one line, commented-out code, banners; a comment claiming behaviour the code lacks is `high` — and, handed a path or branch rather than a diff, skips the pass and says so in its closing line. A house style the project's CLAUDE.md states overrides either; volume and ratio stay with the hooks. The agent no longer defers comment volume to a `comment-discipline` plugin that no longer exists, and the skill's "the `code-reviewer` agent's call" is now true. Standing: agent-graded; no eval measures the pass.

## 0.27.0 — 2026-10-03

- **A smell for hand-rolled code the shelf already ships.** `code-smells` gains "Reinvented shelf": hand-rolled code, or a dependency imported for one call, doing what the standard library, the platform or an already-installed dependency ships; the fix names the function or feature that replaces it. Reach: the catalog is applied when `/code-review:review` runs its smell pass inline, and loaded by code-architecture's `coding-entry` when that plugin is installed. Where Claude Code's built-in review runs the smell pass, the catalog only filters its findings, so this row adds none there.
- **One form for a deliberate shortcut.** `comment-discipline`'s first keep-case states it: `shortcut: <the limit>; revisit when <trigger>`, both halves on one line; without the trigger it is a bare TODO. Standing: graded by `/code-review:comment-review`, recorded otherwise. `scan.sh` neither denies nor validates the form, and the `shortcut:` prefix defeats its restatement check unless the next line holds the word, so a restatement written as a shortcut escapes the deny.
- **`debt-scan.sh` counts a sixth category, `shortcuts`:** comment-led `shortcut:` markers (`#`, `//`, `--`, `/*`) in the same file types as the other five. Below the table, every run lists the markers without a `; revisit when` trigger (path:line and the marker cut at 120 characters, at most 40, then `+N more`); the list is reported, never ratcheted. A baseline written by 0.26.0 or earlier has no `shortcuts` key: the row prints `-` and cannot fail until `--update-baseline` records it. Not counted: a ` * shortcut:` docblock line, a capitalised `Shortcut:` or `SHORTCUT:` (the form is lowercase), and file types the scan does not read (`.sh`, `.sql`, `.css`); counted: a string literal holding `// shortcut:`.
- **Credit and effect.** The smell, the shortcut form and its count adapt rules from dietrichgebert/ponytail v4.10.0 (MIT), rewritten, nothing pasted. Their effect on what the model writes is unmeasured: no eval with a control arm covers them.

## 0.26.0 — 2026-10-03

- **A stricter comment limit: `density.sh` refuses a file over 0.3 prose comment lines per code line, compared exactly, now also on short files and on more file types — expect refusals 0.25.0 did not give.** Until this release the limit was 0.4:1 over every line starting `//`, `/*`, `*`, `#` or `--`, the compare truncated (0.49 passed), files under 50 lines were never judged, and shell, SQL, CSS, SCSS, Less, Lua, Elixir, Perl, Julia, R, Groovy, Terraform and GraphQL files were not judged at all. Who is affected: a project that writes its why-comments as paragraphs, and most of all one that documents every public API in prose (PEP 257 docstrings, Javadoc), where a third or more of existing files of 50+ lines measure over the limit (tables below). Such a project sets `COMMENT_DISCIPLINE_CEILING_TENTHS=5` in its settings `env`; at 0.5 still 13% of the Python, 22% of the Ruby and 30% of the JDK files measured are refused.
- **What the override restores, and what it does not.** `COMMENT_DISCIPLINE_CEILING_TENTHS=4` brings back the 0.4:1 number only: the newly judged file types, the short-file rule, the exact compare and the prose-only count stay. `0` switches off the ceiling, the short rule and the deny, and keeps the sibling warning for files of 50+ lines. `CC_COMMENT_GUARD=off` switches the denies off for the session and leaves the warnings on; `CC_REMIND=off` silences the warnings.
- **The count is prose lines, per language.** A Python docstring, `<!-- -->` in Vue, Svelte and Blade, Blade `{{-- --}}`, JSX `{/* */}`, the bare lines of a `/* */` block, Ruby `=begin`, Perl POD and Elixir `@doc` now count; Rust `#[derive]`, C `#include` / `#define`, PHP `#[Attribute]`, a JS `#private` field and C# `#region` no longer do. A comment line is not prose when it is a delimiter alone, a tool directive, an editor or encoding line in its whole shape (`-*- coding: utf-8 -*-`, a `vim:` modeline, `# encoding: utf-8` in the first two lines of a Python or Ruby file), `clang-format off` / `on`, a doc tag whose operand is a type (`@param int $x`, `@throws RuntimeException`, a shape such as `array{id: int}` until it closes or its block ends), a line of the file's first comment block when that block names a licence, or a `|`-led line of a Laravel-style config box; an untyped `@param name text` is prose. A line holding only a PHP open or close tag, in any letter case, is neither code nor prose, so a PHP file of comments alone is never refused. The README lists every rule and what the counter cannot tell apart.
- **Short files.** Under 50 lines, or with fewer than 8 code lines, a file is over the limit with at least 5 prose lines, a code line and more prose than code (or than the ceiling, once a project raises it past 1:1); the refusal reads "the ceiling is 1.0:1", and the warning after an edit names the same 1.0:1 limit. A file with no code line is never over. The rule holds on every lane: the `Write` deny, the heredoc deny and the warning after an edit.
- **Unchanged:** every message format, two denies per file per hook, three warnings per session, and the sibling test, whose 0.3 floor now equals the default ceiling, so siblings decide only where a project raised it. In a message the first count is now the prose count, and a printed ratio is rounded up to the next tenth, so a refusal never prints the limit's own number. Dockerfiles and Makefiles are left to `scan.sh`: a comment per instruction is idiomatic there.
- **Fixed:** siblings are matched by language, so a Blade view is compared with Blade views and a PHP class with PHP files; a sibling whose name holds a non-ASCII byte, a quote or a backslash is read; a file name holding a newline no longer gets an empty refusal. A comma-decimal locale no longer prints `0,7:1`. `scan.sh` and `density.sh` read one list of judged file types.
- **New limits, each keeping the hook inside its 10 s timeout:** `density.sh` judges at most 40 truncating heredocs to judged files per Bash command before it runs; any past the 40th is judged by neither of its lanes, as the after-command measurement reads only the first three targets (`scan.sh` still judges them). A line over 4,000 bytes is one code line, unread; when it sits inside an open comment block, string or heredoc, or holds a token that may open or close one, the rest of the file counts as code — a missed comment, never a false refusal. A sibling over 256 kB (a tracked symlink by its target's size) is left out of the median and does not count toward the three siblings needed. The ceiling is read as at most 10000 tenths (1000.0:1).

### How many existing files the new limit refuses

Files of 50 lines or more, one denominator per row; the 0.3 column is the shipped default.

| files | of 50+ lines | 0.25.0 rule | at 0.2 | **at 0.3 (default)** | at 0.4 | at 0.5 |
|---|---|---|---|---|---|---|
| all | 9,528 | 8.4% | 9.4% | **5.2%** | 3.2% | 2.3% |
| PHP | 4,423 | 14.5% | 13.5% | **7.5%** | 4.9% | 3.6% |
| JS / TS | 4,277 | 3.6% | 6.1% | **3.2%** | 1.8% | 1.2% |
| Vue / Svelte | 261 | 0.8% | 1.9% | **1.1%** | 0.8% | 0.4% |
| Blade | 315 | 0.0% | 0.3% | **0.3%** | 0.3% | 0.0% |
| CSS / SCSS / Less | 191 | not judged | 8.4% | **6.8%** | 5.8% | 4.7% |
| Kotlin | 27 | 18.5% | 48.1% | **18.5%** | 14.8% | 7.4% |
| shell | 7 | not judged | 28.6% | **0.0%** | 0.0% | 0.0% |
| SQL | 5 | not judged | 20.0% | **0.0%** | 0.0% | 0.0% |
| other (Swift, Python, Ruby) | 22 | 0.0% | 0.0% | **0.0%** | 0.0% | 0.0% |

"Not judged": 0.25.0 did not measure that file type, so it has no share to compare. The 0.2 to 0.5 columns include the short rule's 2 refusals among files of 50+ lines (those with fewer than 8 code lines). Per repository (the 71 with 20 or more such files) the median share refused is 2.8% under 0.25.0, 1.8% at 0.2, 0.5% at 0.3 and 0.0% at 0.4 and 0.5. The short rule refuses 40 of all 19,496 files (0.2%). The Kotlin, shell and SQL rows are too small to generalise from.

Sample: 95 of the plugin author's git repositories (108 found; 8 left out for sharing a root commit with this marketplace or an earlier repository, 4 without a commit, 1 with no judged file), at most 400 tracked files per repository in a seeded random order (seed 1), of the file types the hooks judge, without `node_modules/`, `vendor/`, `dist/`, `.claude/`, a root `build/`, files over 2 MB or holding a line over 5,000 characters, 20 files carrying a generated marker, and 28 Dockerfiles and Makefiles (neither release judges their volume). 19,496 files, measured 2026-10-03 with the counter this release ships: PHP 9,527, TSX 5,450, TS 2,055, Blade 786, JS 570, Vue 358, CSS 335, Svelte 204, shell 41, Kotlin 36, SCSS 28, Swift 28, MJS 22, JSX 20, SQL 20, CJS 9, Python 4, Less 2, Ruby 1. The sample holds almost no Python or Ruby, and no Go, Rust, Java or C. The measuring scripts are not shipped.

### Other stacks

The default was set at 0.3, not 0.2, after code in languages the author's repositories lack was measured: up to 400 files per row in a seeded random order (seed 1), on macOS, 2026-10-03, refused by the ratio rule among files of 50 lines or more.

| code | files | of 50+ lines | at 0.2 | **at 0.3 (default)** | at 0.4 | at 0.5 |
|---|---|---|---|---|---|---|
| Python standard library | 400 | 307 | 50.5% | **34.2%** | 21.2% | 13.0% |
| Ruby standard library | 400 | 264 | 53.0% | **35.2%** | 27.3% | 21.6% |
| JDK sources (`src.zip`) | 400 | 353 | 49.3% | **39.1%** | 32.6% | 29.5% |
| C headers (macOS SDK) | 400 | 223 | 35.0% | **26.9%** | 23.3% | 20.6% |
| C sources (Homebrew packages) | 253 | 240 | 26.7% | **12.9%** | 5.0% | 2.5% |
| system shell scripts | 139 | 99 | 21.2% | **15.2%** | 6.1% | 5.1% |

Each count was checked line by line against a reference reader over the same files:

- **Python** (`tokenize` and `ast`): none of the 32,130 lines counted as comments is anything else; 457 of 19,945 docstring lines are missed (408 in docstrings in plain, non-triple quotes such as `"Doc."`, 17 on the `def` line, 32 more in triple-quoted ones).
- **Ruby** (Ripper): 50 of 23,953 lines counted as comments are not (41 inside regex literals, 9 inside `%{}` strings), in 4 files, and no comment line is missed. Taking every such line as prose, at most one file's verdict at 0.3 changes.
- **Java** (a comment scanner): identical on all 41,778 comment lines.
- **C** (a comment scanner): no false comment line; 38 of 27,590 header comment lines and 4 of 18,578 source comment lines are missed.
- **Shell** (the shell's own parser): 28 of 8,358 lines counted as comments sit inside a string or heredoc (26 in single-quoted programs passed to another tool), in 18 files, and no verdict at 0.3 changes; 2 scripts that do not parse were left out.
- **Go and Rust** are proven on test fixtures only.

### The false-refusal risk

A reviewer read 126 refusals at 0.2 from a separate sample — 10,324 files from 112 repositories, counted by an earlier version of the counter, not the sample behind the table above — and about 58% were why-explanations written as paragraphs. That is the rule's target — a why-comment is one line — but it means most refusals land on comments their author meant to keep, and the model is asked to cut them down. The rest were vendored or compiled files, tutorial-style comments, docblocks and config explanations. At the shipped 0.3 the share of the author's existing files refused falls to about 5%. Of the 31 short-file refusals in that separate sample, 24 were why-docblocks on single-purpose files (an enum, a constants file, an exception); the README lists them as refused by design.

- **Unmeasured: whether the stricter limit changes what the model writes.** No eval with a control arm covers it.

### Cost

Medians of 20 runs per row, interleaved with the 0.25.0 hooks on the same payload, each hook executed directly with the payload on stdin. On a judged file the difference is the per-language counter; on a file the hooks do not judge, `density.sh` now checks the file type before anything else, which is why the Markdown `Edit` got faster. The bounds held: +25 ms for a 12,000-line file, +2 ms for a Bash call that writes nothing. The refused 12,000-line `Write` was measured again on the shipped hooks after the last counter fixes; the other rows were measured before them.

| call (`density.sh` unless named) | 0.26.0 against 0.25.0 |
|---|---|
| Bash call that writes nothing | +0.4 ms (26.0 against 25.6 ms) |
| 80-line `Write` (10 prose, 70 code) | +1.4 ms |
| 12,000-line `Write` that passes (2,000 prose, 10,000 code) | +17.0 to +17.1 ms |
| 12,000-line `Write` that is refused (4,000 prose, 8,000 code) | +20.0 to +20.4 ms; +22 ms on the shipped hooks |
| 12,000-line heredoc that passes | +12.6 ms |
| 12,000-line heredoc that is refused | +14.0 ms |
| `Edit` of a Markdown file (not judged), `density.sh` before / after the call | 14.6 / 20.4 ms against 15.2 / 36.0 ms |
| the same `Edit`, `scan.sh` before / after the call | +0.6 / +0.4 ms |

Host: Apple M4 Pro, macOS 27.0.1, `/bin/bash` 3.2.57, awk version 20200816, jq 1.8.1, load average 3 to 5. Standing: these figures are **recorded**; the 5-second bounds the marketplace's CI holds on large shapes are unchanged.

## 0.25.0 — 2026-10-02

- **The comment denies now reach files they used to skip, so expect refusals you did not get before.** `scan.sh` and `density.sh` judge a heredoc written through Bash (`cat > f <<EOF`, `cat >> f <<EOF`, `tee f <<EOF`, `cat <<EOF | tee f`) as a `Write` of its body. They judge `migrations/` in every project, and `scripts/*.sh`, `templates/` and `plugins/*/hooks/` in any project that is not a plugin-marketplace repository (one whose root holds `.claude-plugin/marketplace.json`) — a shell script by `scan.sh` only; `density.sh` does not measure `.sh`. `build/` is exempt only at the project root, no longer at any depth. Until now a heredoc write, a deploy script, a template component, a WordPress plugin's hook file and a migration all landed with no comment check. The switches are unchanged: `CC_COMMENT_GUARD=off` for the denies, `CC_REMIND=off` for the warnings.
- **What each hook does on Bash.** `scan.sh` judges every `cat` / `tee` heredoc, append or not, and the first file that trips draws the one verdict. `density.sh` denies only a heredoc that replaces the file (`>`, `tee` without `-a`); after the command it warns on the first of up to three on-disk targets over the limit, whatever wrote them (`sed -i`, `echo >`, a generator). A Bash verdict is the existing message followed by ` Written by a Bash command: <file>.`; the messages for `Write`, `Edit` and `MultiEdit` are unchanged.
- **Generated-file markers are anchored.** Any "generated by" substring in the first five lines used to switch both denies off, so `// This is not generated by a tool` exempted a file. A line must now hold `@generated` or `<auto-generated`, or begin, after its comment leader, with a marker form (`Code generated`, `Generated by`, `Auto-generated`, `This file was generated`, `Do not edit` and their variants; the README lists them).
- **Two denies per file per hook, shared by a `Write` and a heredoc.** `scan.sh` and `density.sh` each keep their own count, so one file can draw four refusals in a session. A relative Bash target is resolved to the absolute path a `Write` would name before the count is keyed, so a `Write` and a heredoc to one file spend the same two.
- **Still escapes (the README has the full list):** interpreter writes, a heredoc fed to anything but `cat` / `tee`, `echo` / `printf` and `sed -i` / `perl -i` content, `cp` / `mv`, a path held in a variable, a relative target in a command holding `cd`, `cat` behind a wrapper or with a file operand, on-disk targets past `density.sh`'s first three, a command over 32 kB made of very long lines; and a heredoc in a function never called is judged as if it ran.
- **Unmeasured: whether these rules change what the model writes.** No eval with a control arm covers them. The harnesses show the hooks fire on the shapes above, not that the code a session produces carries fewer comments.

### Cost on every Bash call

Both hooks now start on every Bash call, before and after it. A call that writes no file exits at the first check. `ls -la && git status`, 20 runs per row, against a 50 ms bar:

| hook | event | median | max |
|---|---|---|---|
| scan.sh | PreToolUse | 18.4 ms | 19.7 ms |
| scan.sh | PostToolUse | 18.3 ms | 19.2 ms |
| density.sh | PreToolUse | 18.4 ms | 19.9 ms |
| density.sh | PostToolUse | 18.4 ms | 19.3 ms |

Worst case as specified: one command of 3,004 lines (155 kB) holding a 3,000-line `cat > src/a/one.ts <<'EOF'` heredoc and two `sed -i` edits, all three targets on disk in directories of 25 committed siblings, a fresh session per run so no sibling baseline is cached. Nothing in it trips, so every line is read. Slowest of 5 runs:

| hook | event | wall time | timeout |
|---|---|---|---|
| scan.sh | PreToolUse | 163 ms | 15 s |
| scan.sh | PostToolUse | 128 ms | 15 s |
| density.sh | PreToolUse | 126 ms | 10 s |
| density.sh | PostToolUse | 550 ms | 10 s |

The slowest shape found is a different one: 120 one-line `cat` heredocs in one 6.5 kB command took 2.7 s in `scan.sh` on each event and 2.5 s in `density.sh` before the call (0.13 s after it), three runs each. That is inside the timeouts and far over the 50 ms bar.

Host: `Darwin 27.0.0 arm64` (`uname -srm`), Apple M4 Pro, `/bin/bash` 3.2.57, jq 1.8.1, load average about 4.8. Each run executes the hook directly with the payload on stdin:

```bash
env -i PATH="$PATH" HOME="$tmp/home" perl -MTime::HiRes=time -e 'open STDIN, "<", shift or die; open my $o, ">&", \*STDOUT; open STDOUT, ">", "/dev/null"; my $t = time; system(shift); printf $o "%.1f\n", (time - $t) * 1000' payload.json hooks/scan.sh
```

`payload.json` is `{"hook_event_name":"PreToolUse","tool_name":"Bash","session_id":"lat","cwd":"<a git project>","tool_input":{"command":"ls -la && git status"}}`, with the event and the command swapped per row. Standing: these figures are **recorded**. The marketplace's CI holds both hooks on both events under 5 s for three large shapes — a 12,000-line heredoc, a 200 kB single line, and 100 command lines of 8,000 characters (`scripts/smoke/comment-discipline-hook-tests.sh`, **gate**). On the 120-heredoc shape it holds `density.sh` on `PreToolUse` only (`scripts/smoke/comment-density-tests.sh`); no case holds `scan.sh`, the slowest hook there, or `density.sh` after the call, so those figures stay **recorded**. Nothing holds the 50 ms bar.

## 0.24.2 — 2026-10-01

- **`conventions.sh` reads a write after a lone `&`:** the shared `cc_bash_write_targets` block now ends a command at a lone `&`, so a write after one is read (`echo x & sed -i s/a/b/ f.json` used to return nothing) and words after one are no longer taken for `sed`/`perl`/`tee` operands; `cmd |& tee f` is read; a `-`-led file after `sed … --` or `perl -i` is returned. So a code file edited by the command after a backgrounded one now gets the conventions check.
- Still not read: a `>& file` redirect, a bare `-x` operand with no `/` or `.` in it, and operands after a `&` inside `$(( ))` or `${ }` (that `&` ends the command). Over-read, harmless: a `-`-led argument to a perl script that contains `/` or `.`.

## 0.24.1 — 2026-10-01

- **`conventions.sh` reads `sed -i` edits correctly:** the shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect (`sed -i … tsconfig.json 2>/dev/null` used to yield `2>/dev/null`), and recognises GNU `--in-place[=SUF]` and BSD `-I`. So a code file edited with a trailing `2>/dev/null`, or the first of several files, now gets the conventions check.
- Still not read: a globbed operand (`tests/*.js`), a `\` line continuation, sed or perl reached through another word (`gsed`, `/usr/bin/sed`, `xargs`, `find -exec`), and a dot-named file right after a bare `-i` when another file follows (read as BSD's backup suffix).

## 0.24.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_comment_guard`, `cc_conventions`, `cc_remind`, `cc_review_nudge`, under `/config` (or `/plugin configure code-review`), each with today's default. The environment variable (`CC_COMMENT_GUARD`, `CC_CONVENTIONS`, `CC_REMIND`, `CC_REVIEW_NUDGE`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.
- **Hook state moved out of your repo.** When the host sets `CLAUDE_PLUGIN_DATA`, the comment-discipline and review-debt markers (the `$HOME` ledgers are unchanged) live under `${CLAUDE_PLUGIN_DATA}/<project-key>/comment-discipline/` and `code-review/` instead of `.claude/comment-discipline/` and `code-review/`. An existing in-repo dir is left in place and stays ignored (it carries its own `.gitignore`); delete it by hand if you like. Without the variable, nothing moves.

## 0.23.0 — 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

### Added
- **A review-debt nudge (`hooks/review-debt.sh`, advisory).** On a user prompt in a git
  repo, when the diff since this session's last review (or its first prompt) reaches 8
  code files, or touches one auth-surface path, the model gets one line: the count, up to
  three such paths, `/code-review:review <base>..HEAD`, "or say in one line why not", and
  the off switch. It fires at most once per commit and again only when the count grows. A
  reviewer agent, a `code-review:review` / `security:review` call or a typed review command
  resets the count, and it is silent under a task-runner run. `CC_REVIEW_NUDGE=off` turns
  it off. Why: one measured inline session shipped about 40 items (auth guard,
  impersonation, API tokens) with zero reviews, while a sibling session's reviewers caught
  bugs that tests had passed.
- **`conventions.sh` sees files written through Bash.** It matched Write/Edit only, and in
  one measured session 233 of 238 writes were `cat > file <<EOF`. It now also fires when a
  Bash command writes an existing code file under the project root. The one-shot is
  unchanged.

### Fixed
- **Hook state lives at the project root, not the shell's cwd.** `verbosity.sh`,
  `density.sh` and `scan.sh` kept state under the payload `cwd`. The hook headers said
  that was the directory the session started in, but it follows the model's `cd`. In one
  measured session the "shown once per session" verbosity warning fired three times and a
  `.claude/` directory was left in each subdirectory. `scripts/__tests__/cwd-guard.test.sh`
  now replays that walk, and against the old hooks it also shows each `cd` giving a file a
  fresh deny budget. All three hooks moved together to `.claude/comment-discipline/` at the git
  toplevel (else `CLAUDE_PROJECT_DIR`), and `conventions.sh` reads configs there. Any
  `.claude/comment-discipline/` directories already left in subdirectories are yours to
  delete. Nothing reads them any more.

## 0.22.2 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** `hooks/verbosity.sh` no longer tells the model to cut narration of steps — that update-suppressor makes Opus 5.5 / Fable 5.1 under-narrate; it now names what user-facing text is wanted. review.md and comment-discipline drop dated history. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.22.1

### Changed
- **A `critical` or `high` finding says how to show it fails.** The prose line's problem
  clause now carries the input or state that produces the wrong output — the content
  `ReportFindings`' `failure_scenario` already required, so the prose line stops being the
  poorer copy on hosts without the tool. Format unchanged (`path:line — severity — problem
  — fix`); the fan-in still merges on it. From the Opus 5.5 playbook's review prompt
  (claude.dev, 2026-09-22): "give the file and line, why it's wrong, and how to show it
  fails".

## 0.22.0

### Added
- **The two comment DENIES have an off switch, and every refusal names it.**
  `scan.sh` and `density.sh` read `CC_REMIND` on their advisory lane only, so the
  `PreToolUse` block — the one that actually stops a write — could be silenced by nothing
  and told the blocked reader nothing. Both now read `CC_COMMENT_GUARD=off` on the deny
  lane and name it in the deny reason; the advisory messages name `CC_REMIND`. The two
  lanes switch separately on purpose: turning the block off leaves the finding visible.
  Documented in the README (panel finding UX 1; `pc_offswitch_named` reports the file, not
  the branch, so which message carries the name stays agent-graded).

## 0.21.1

### Changed
- **`commands/comment-review.md` is hand-maintained now, not generated.** It was the only
  file in the marketplace rendered by the review-command chassis — a 24-line template,
  four partials and nine opt-out justifications producing one artifact, which is more
  prose in the machinery than in the thing it made. The rendered output is inlined
  verbatim (the `generated from templates/...` header is gone); nothing else about the
  command changed. `.chassis.json` keeps the entry as a plain opt-out note, and its lane
  row moved from the generated block into the hand rows of `lane.tsv`.

## 0.21.0

### Added
- **`conventions.sh` reads five more CI formats.** It swept `.github/workflows/` and nothing else, so every GitLab, CircleCI, Jenkins, Azure Pipelines and Bitbucket repo got the configs half of the message and no `CI runs:` line — while the same message told the reader that whatever CI invokes is the standard. `.gitlab-ci.yml`, `.circleci/config.yml`, `Jenkinsfile`, `azure-pipelines.yml` and `bitbucket-pipelines.yml` are now read with the prefix each format uses for a shell command. Its header names what still escapes: any other runner, a composite or reusable workflow, a command built from a variable, and anything past the first hit.

### Fixed
- **A deleted project directory is no longer recreated by a hook.** `verbosity.sh`, `density.sh` and `scan.sh` took the payload's `cwd` on trust and ran `mkdir -p "$cwd/.claude/comment-discipline"` — which rebuilds every missing parent. A session outlives the directory it started in, and a deleted project came back three levels deep holding nothing but hook state. All three now require the directory to exist. `scripts/__tests__/cwd-guard.test.sh` reproduces the old behaviour and keeps it closed.

## 0.20.1

### Fixed
- **The stack fan-in roster omitted the CSS and accessibility analyzers.** It named phpstan/psalm/phpcs and tsc/eslint/biome/vue-tsc, so toolchain-experts' `ui-expert` — the agent whose whole job is running stylelint, pa11y, axe and lighthouse-ci — sat in no dispatch path from this command. The analyzer row now names those four tools and the agent that owns them, which by this file's own rule ("a plugin that ships a review command and is not named here is a defect in this file") it should have from the start.

## 0.20.0

### Changed
- **`reuse-hygiene` now fires on the words you actually type.** Its description promised "the deep pass" without naming what the deep pass is, so "find the unused exports in this module" or "run knip on this repo" routed nowhere. It now names unused exports, export-aware orphan detection, and the three tools it shells out to (knip, vulture, deadcode) — all of which its body already documented.
- **`/code-review:review` shows its arguments in the slash menu.** It was the only command here with no `argument-hint`, so the UI gave no sign that a path, a PR number, a branch, or `--debt` is accepted.

### Fixed
- **The README documented three of the four hooks this plugin ships.** `conventions.sh` — the `PostToolUse` one-shot that emits the paths of your formatter/linter configs and the CI command that invokes them — was described only in this changelog, so an installer had no way to learn it exists, what it emits, or that `CC_CONVENTIONS=off` silences it alone. Also fixed the closing verdict: the README called the middle verdict `merge-after-blockers` while the command and the agent that emit it both say `merge-after-criticals`.

## 0.19.1

### Fixed
- **A co-firing deny no longer costs you the comment check.** `scan.sh` and `density.sh` recorded their once-per-file bound when they DENIED — but a deny does not mean the write landed. Any sibling PreToolUse hook denying the same call (testing's test guard, secret-scanning, command-guard) blocked it too, the bound was already spent, and the next edit of that file went through unchecked. Measured with all 31 marketplace plugins installed; unreachable with this plugin alone, which is how it survived. The bound is now two denies per file, which survives one co-firing deny and bounds a loop exactly as before, and it is kept in atomic `mkdir` markers rather than a counter file — the read-modify-write version let two parallel subagents editing one file both read the same count and exceed the cap. Residual, stated in the hook: the bound is still spent on a DENY, so two co-firing siblings can exhaust it. **Every shipped statement of the bound now says two, not one** — the two hook headers, both LIMITATION blocks, this plugin's description, its README, frontend-suite's, and the comment-discipline skill's has-teeth block. That last one was missed on the first sweep and caught on the second. They all still said "once per file per session" after the behaviour changed, which understated the cost of a false positive by exactly half in the blocks a reader consults to price one.
- **`/code-review:review` stops dropping findings CI never catches.** Its refute list dropped anything a linter or type-checker "would report", on the premise that CI runs those. In a repo with a configured-but-unenforced analyzer, CI runs nothing and the finding was dropped anyway. The row now requires the tool to be one CI ACTUALLY runs, and points at toolchain-experts' analyzer-triage, which reads the workflow to decide.
- **`toolchain-experts` added to the fan-in roster.** The roster calls itself the contract and says an unnamed review plugin is a defect in that file; the letter of it excused a plugin shipping review AGENTS and no review command, so toolchain-experts was missing for the 12 days it existed.
- **`comment-discipline`'s description named an override that does not exist.** It promised a house style in CLAUDE.md overrides the default; neither hook parses CLAUDE.md. The real lever is `COMMENT_DISCIPLINE_CEILING_TENTHS`, which the skill body already documented.

## 0.19.0

### Fixed
- **The fan-in now reaches two rubrics that claimed it already did.** `resilience`'s
  `event-driven` skill (which arrived in 0.6.0) and `laravel`'s `inertia-best-practices`
  were named by their own plugins as loaded by this command and were not in its load
  list: a broker-touching diff lost the delivery/ordering rubric, and a Laravel+Inertia
  diff lost the Inertia rubric because an Inertia page is a `.vue`/`.tsx` file the
  language row sends nowhere. Both are now loaded, Inertia gated on the manifest.
- **`CC_REMIND=off` works on every advisory this plugin ships.** The README promised it
  marketplace-wide while only `conventions.sh` read it; `scan.sh`, `density.sh` and
  `verbosity.sh` ignored it. They honour it now in their WARN lanes only — a PreToolUse
  deny is not an advisory, and an env var must not turn a block into a pass.

### Changed
- **MCP file writes reach the comment-discipline detectors.** Nothing here; see
  `secret-scanning` 0.6.0 for the same change to the write guards.
## 0.18.3

### Changed
- **`.claude/comment-discipline/` ignores itself.** The directory now writes a self-ignoring `.gitignore` (`*`) the first time a hook creates it. Plugin state under the user's `.claude/` showed up as untracked in `git status` in every repo without a hand-written ignore line — observed live, and named by overseer's acceptance protocol as "other plugins' scratch" — one `git add -A` away from being committed. One harness assertion per plugin. Written by `scan.sh`
  (deny markers), `density.sh` and `verbosity.sh` (per-session state).
- Hook comments no longer cite the removed `lean` plugin's hook as a pattern source;
  the idiom is cited from `hooks/conventions.sh`. No behaviour change.

## 0.18.2

### Changed
- README no longer names terse-crew as a `code-reviewer` dispatcher — that skill was <!-- removed-ok -->
  dropped with the terse merge into candor (2026-09-14). Prose only.

## 0.18.1

### Changed
- The fan-in list no longer names `payments` or `llm-app`; both plugins were removed
  from the marketplace on 2026-09-14. A `hooks/density.sh` comment no longer cites the
  removed lean plugin's hook as its pattern source; behaviour unchanged.

## 0.18.0

### Fixed
- **The fan-in now names every rubric the per-stack commands hand up to.** Every
  generated review command tells the model "the aggregator reaches this plugin's
  rubric too" — and for testing, devops, api-design, craft-layer (three.js),
  payments and llm-app the fan-in list never named their skills, so a mixed diff
  with tests silently lost the test rubric. The stack fan-in list now carries all
  of them, with the file or content shape that triggers each, and states that a
  review command not named there is a defect in this file.
- **The resilience deferral loop is closed.** The concern-axis rule said resilience
  owns failure-mode, error-handling, concurrency, observability and performance
  findings and this review "does not duplicate" them, while every `/resilience:*`
  command hands its whole scope back to this one — a loop in which nobody ran the
  rubric. The fan-in now LOADS resilience's skills in the same pass and reports each
  finding once under the owning skill; when resilience is absent, step 2 keeps it.

## 0.17.0

### Changed
- **`/code-review:review` delegates its generic pass to the host's built-in
  `/code-review` skill** (Claude Code 2.1.259+) when the session has it, and keeps
  the scope resolution, the hunk read, the history pass, the stack fan-in and the merge; without the built-in
  it runs the generic pass inline as before. Output contract unchanged.
- The `code-reviewer` agent is **kept**, deliberately: it is the dispatchable
  reviewer that task-runner's reviewer pass, terse-crew, orchestration's fleet <!-- removed-ok -->
  routing and every per-stack review command yield to, and a host skill cannot be
  spawned as a subagent. The 2026-09-03 marketplace review had planned to delete
  it; the plan was wrong and is recorded as declined there.

## 0.16.3

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.16.2

### Changed
- The generated lane block from 0.16.1 is now the marketplace-wide form: the same
  `# generated:start` … `# generated:end` markers every plugin's `lane.tsv` carries,
  rendered by the sweep that gave the eight suites their first `lane.tsv`. No row of
  this plugin changed; no behaviour change for a user of the plugin.

## 0.16.1

### Changed
- `lane.tsv`'s row for `/code-review:comment-review` is now rendered by
  `scripts/generate.sh` from the `lane` key on its `.chassis.json` object (a
  `# generated:start` … `# generated:end` block) instead of being typed by hand.
  Same territory, same trigger; `generate.sh --check` now fails if the two drift.
  No behaviour change for a user of the plugin.

## 0.16.0

### Changed
- **The self-refute pass covers `high` as well as `critical`, and has a checklist.**
  `/code-review:review` and the `code-reviewer` agent now refute each finding against
  a six-row false-positive taxonomy — pre-existing, silenced, tooling-caught,
  intentional, senior-reviewer nit, unstated style preference — and drop a match
  rather than downgrade it. Ported from the official `code-review` plugin's rubric
  and its false-positive list; the numeric 0-100 confidence score was not ported, the
  marketplace-wide `CONFIRMED`/`PLAUSIBLE` verdict already carries that distinction.
- **History pass.** When a diff edits or removes existing lines, the review reads the
  blame of the touched hunks and reports any reversal of a line a bug-fix or
  workaround commit added, naming that commit. Additions-only diffs skip it.

## 0.15.0

### Changed
- **The default is no comment.** `comment-discipline` now states an absolute default
  — code speaks for itself; a comment is one line for a fact the code cannot show; a
  docblock exists only for what the signature cannot state — and names the one override:
  a house style stated in the project's `CLAUDE.md`. "Match the surrounding file's
  comment density" is gone from the skill and from every worker agent's preamble.
- **`scan.sh` denies a third category.** A docblock tag that repeats the signature
  (`@param $id The id`, `@return void`) is now denied on the `PreToolUse` lane, same
  one-per-file-per-session bound as restatement and commented-out code.
- **`density.sh` has a ceiling and a deny lane.** The comment-to-code limit is now
  min(2x the committed siblings' median, 0.4:1); a file with no committed siblings
  is judged against the ceiling instead of skipped; the sibling floor dropped from
  0.8 to 0.3. On `PreToolUse` the hook denies a whole `Write` over the ceiling, once
  per file per session. Override per project with `COMMENT_DISCIPLINE_CEILING_TENTHS`
  in settings `env` (10 for 1:1, 0 for the sibling test only).
- Warning and deny messages changed; anything asserting the old "judged against the
  surrounding code, not a constant" wording must update.

## 0.14.1

### Added
- **comment-discipline merged in.** The `comment-discipline` skill, <!-- removed-ok -->
  `/code-review:comment-review` (was `/comment-discipline:review`), and the three <!-- removed-ok -->
  write-time hooks (scan, density, verbosity) ship here. Hook behaviour, messages, and
  the `.claude/comment-discipline/` state paths are unchanged. The absorbed plugin's
  own changelog history stays in git history under its old directory. <!-- removed-ok -->

## 0.13.4

### Changed
- The fan-in's defer list names resilience for observability and performance findings; <!-- removed-ok -->
  both plugins merged into resilience on 2026-09-02.

## 0.13.3

### Changed
- `reuse-hygiene` names stack-scan's package-hygiene for yanked or deprecated packages;
  the packages plugin merged into stack-scan on 2026-09-02. <!-- removed-ok -->

## 0.13.2

### Changed
- **The stack fan-in loads database's sql and mariadb skills** for `.sql` files and
  migrations; the two plugins merged into database on 2026-09-02. Same signals,
  same finding format.

## 0.13.1

### Changed
- **The stack fan-in names web-dev's skills where it used to name three plugins.**
  `nextjs`, `react-native` and `vite` merged into `web-dev` (2026-09-02); the skills
  keep their names, so the fan-in loads `web-dev`'s `nextjs-best-practices`,
  `react-native-best-practices` and `vite-best-practices` under the same file and
  manifest signals as before. No finding format or severity change.

## 0.13.0

### Added
- **`/code-review:review` emits through `ReportFindings` when the host provides it.**
  Claude Code ships a typed findings tool whose usage rule waits for an active
  code-review instruction to ask for it; this command is that instruction. Findings
  now go out both ways — the typed array for the host UI, and the existing
  `path:line — severity — problem — fix` prose, unchanged, because the prose format
  is what the stack fan-in merges on. Absent the tool, nothing changes.
- **A stated boundary against Claude Code's built-in `/code-review`** in the README.
  The names collide and the deliverables genuinely differ: the built-in is deeper on
  one diff (effort levels, `ultra`, `--comment`, `--fix`), this plugin is the fan-in
  across every installed stack review, plus the `--debt` lane. The plugin already
  stated its boundary against the built-in `simplify`; this closes the larger gap.

## 0.12.6

### Changed
- **Meta-prose compressed to a one-line standing tag.** Sections narrating this
  skill's relationship to its siblings — boundary tours, "what this is NOT" lists,
  and in places the repository's own drift history — are replaced by a `Standing:`
  line on the rule they qualify. No actionable rule changed, and every named
  cross-skill reference was preserved: those names are what make the skills they
  point at reachable, and a re-scan confirmed none was orphaned.

## 0.12.5

### Changed
- **Every hook entry now declares a `timeout`.** `conventions.sh` 15s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.12.4

### Changed
- **The debt ratchet names its standing**: `unenforceable` against the model
  itself — `--update-baseline` is runnable by any session, so the command now
  states the line can be reset by the session that crossed it, and forbids
  running it to green a red report. The gate that would block that write does
  not exist yet.
- **Stack fan-in routing** no longer names removed plugins (react, php, vue3,
  livewire); `.tsx`/`.jsx`/`.vue` now fall to the baseline pass, laravel rides
  composer.json, and the sql lane pairs with mariadb only.

## 0.12.3

### Changed
- No behaviour change. `conventions.sh` was already correct — it hashes the
  context key through `cksum` before that key becomes a filename, which is what
  keeps its one-shot working when the host sends a `transcript_path` (an
  absolute path). Nothing had ever tested that: every case in its harness sent
  `session_id` only, so the branch that runs in production never executed. Three
  sibling hooks in this marketplace lacked the same hashing and shipped broken
  behind an equally green suite. The harness now proves the hook still speaks and
  still bounds its one-shot under a path-shaped key, and `pc_harness_payload`
  fails the build if that coverage is ever removed.

## 0.12.2

### Fixed
- **One-shot markers now key on `transcript_path`, falling back to `session_id`.**
  PostToolUse is the only hook channel that reaches subagents at all, and a subagent
  shares its parent's `session_id` while getting its own transcript — so a
  session-keyed marker the parent already claimed deduped the worker's nudge away.
  The advisory was structurally silent in the one context where most fan-out code is
  written. `scripts/lib/plugin-checks.sh`'s new `pc_context_key` gates it.

## 0.12.1 — 2026-08-16

### Added
- **`lane.tsv`** — `code-reviewer` declares `stack-agnostic-diff-review` and the
  deference edges it already documented in prose (architecture, security, frontend and
  UI reviewers). `terse:terse-reviewer` declares the same territory and yields to this <!-- removed-ok -->
  one, so the two no longer both claim a diff with nothing arbitrating.

## 0.12.0 — 2026-08-15

### Changed
- **`code-reviewer` now triages before the deep read**, on the same thresholds
  `commands/review.md` already used. The command had the triage; the agent did not — and
  the agent is the one dispatched automatically, on every task's diff, with no condition
  (`task-runner`'s execution skill and its reviewer-routing reference both say *always*).
  It ships `model: opus` / `effort: xhigh`, so a 20-line mechanical change was drawing a
  full neighbourhood read that the same plugin's command would have answered in one line.

  The short lane is a **conjunction**: single-file AND purely mechanical AND under the
  thresholds (5 files / 300 changed lines). Any doubt on any clause takes the full pass,
  and since this agent has no `Bash`, a dispatch naming a path rather than a diff counts
  as doubt. The full pass is mandatory regardless of size on auth, data, migrations,
  concurrency, **money, PII, and irreversible operations** — the last three are new here,
  added so this list, `coding-entry`'s risk clause and `lean:cost-model`'s blast-radius
  trigger name the same set.

  Two deliberate limits on the saving. The short lane closes with `not reviewed —
  mechanical, below triage threshold`, never `merge-ready`: a verdict on an unread diff
  would be a claim the agent did not earn. And it **never** drops the per-criterion lines
  that `task-runner`'s reviewer dispatch injects — that audit is the review's floor, and
  a return without it is re-dispatched, which would have cost more than the full pass.

  **Upgrade note.** Automated per-task reviews of mechanical diffs get shorter and now
  say so explicitly. Thresholds are restated here rather than only referenced, so they
  can drift from `commands/review.md`; nothing checks that they agree.

### Added
- One rule: **a finding that would not change what the author does next is not a
  finding.** Review output is itself a cost, and the marketplace had no statement of that
  anywhere. This is the theater test applied to findings rather than to gates.

## 0.11.0 — 2026-08-14

### Fixed
- **`scripts/debt-scan.sh` now counts Pest skips.** `P_SKIP` covered PHPUnit's
  `markTestSkipped`/`markTestIncomplete` but not Pest's chained `->skip()` /
  `->todo()`, which is the idiomatic form in Pest — so a Pest suite's quarantined
  tests counted **zero** while the same project's PHPUnit-style skips counted
  normally. Pest is not fringe in this marketplace: it ships `php` and `laravel` <!-- removed-ok -->
  plugins, and `testing`'s flake-hunt runner table lists Pest by name.

  **Upgrade note.** `skipped_tests` will RISE on any Pest project the first time
  this version runs, so an existing `.claude/debt-baseline.json` may fail
  `--check` on a tree nobody changed. That is the ratchet reporting debt it
  previously could not see, not new debt — re-run `--update-baseline` once to
  re-level, and read the delta as a one-off correction.

### Added
- **Per-runner skip fixtures** in `scripts/__tests__/debt-scan.test.sh`. The
  aggregate assertion was satisfied by a single `it.skip` in one TypeScript
  fixture, which is precisely how the Pest gap survived a green harness — nothing
  ever asked whether a PHP suite's skips were visible at all. Seven runners
  (Pest ×2, PHPUnit, vitest, pytest, go, JUnit) are now each asserted in an
  isolated tree.

## 0.10.0 — 2026-08-02

### Added
- **`hooks/conventions.sh`** — a PostToolUse hook that fires once per session, on
  the first code write, naming the PATHS of the files defining this project's
  conventions (`.editorconfig`, formatter, linter, pre-commit) plus the CI command
  that enforces them. It emits locations, never a summary of their contents: a
  distilled checklist injected before the model reads the source measurably
  narrows the review. Silence it with `CC_CONVENTIONS=off`, or `CC_REMIND=off` for
  every advisory nudge in this marketplace.
- **`scripts/debt-scan.sh`** and a `--debt` lane on `/code-review:review` — five
  language-agnostic debt categories (suppressions, skipped tests, bare markers,
  deprecated-symbol references, feature flags) counted against a committed
  `.claude/debt-baseline.json`. `--check` exits 2 when any category GREW;
  `--update-baseline` accepts growth deliberately. `--age` resolves first-seen
  dates by git pickaxe, which turns "340 TODOs" into "11 older than two years".

### Changed
- `/code-review:review`'s apply pick now names a dispatch target
  (`task-runner:task-executor if installed → inline`). It was the flagship
  fan-in command and the only one whose apply pick named nothing, so findings
  died in chat while 31 chassis siblings routed theirs.
- `code-smells` now states its boundary with Claude Code's built-in `simplify`
  skill, which covers overlapping ground and applies fixes. Use the host skill for
  a quick cleanup pass; use this one when the question is which smell, and whether
  it is a smell at all.

### Notes
- The debt scanner counts OCCURRENCES, not severity. It answers "is this getting
  worse", never "is this bad".
