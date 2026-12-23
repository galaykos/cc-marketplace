# Changelog

All notable changes to the code-architecture plugin.

## 0.22.5 — 2026-12-22

- The drift-review cleanup test no longer feeds its lines to command-guard, which was removed. <!-- removed-ok -->

## 0.22.4 — 2026-12-22

- **A small task loads one skill up front, not five.** `/work`'s quick lane read five skill bodies (48 KB) before every small change. It now loads `comment-discipline` and names the other four by path, each with its moment: tests before writing one, `plan-before-code` when more than one file changes, `low-cognitive-load` before a new function or layer, `code-smells` before a refactor. The effect on results is unmeasured; the `quick-fix-*` evals are there to measure it. Standing: recorded.
- `plan-before-code` says which folder its current-and-target page goes in: `.cc-artifacts/taskmaster/mockups/`. Standing: recorded.

## 0.22.3 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **Verification happens once per piece of work.** `work-verification` asks for the tests of what changed while you work and the full suite once at the end; that run covers the handoff, commit and PR while nothing has changed since. Standing: agent-graded.
- `drift-review` checks a reviewer's flag against the diff before acting, and can reject it with the reason. Standing: agent-graded.

## 0.22.2 — 2026-12-21

- **coding-entry keeps a website's hero first on every route.** A landing page or marketing site, routed to quick, spec or program, shows its first viewport at production fidelity before infrastructure work, as `/craft-layer:craft` does. Standing: recorded.

## 0.22.1 — 2026-12-20

- **`/code-architecture:work` sends a risky bug to `/debugging:debug --diagnose`**, so the spec is written before auth, money or stored-data code changes; without the flag, debugging applied its fix first. The flag needs debugging 0.15.0; an older one reads it as part of the symptom and still fixes. Standing: recorded.

## 0.22.0 — 2026-12-19

- **`/code-architecture:verify` looks at the running app when a criterion needs it.** A screen, an endpoint's response or a CLI's output that the test, lint and build commands did not exercise now goes to the project's own recorded `verify` skill, else Claude Code's `run` skill, and what it observed is the evidence. With neither, the app is started the project's documented way and stopped again; if it cannot start, the criterion is reported "not verified". Claude Code's built-in `/verify` can only be started by you (the Skill tool refuses it, read on 2.1.353), so a user-facing change ends with a line naming it. Standing: agent-graded.

## 0.21.12 — 2026-12-19

- **`/code-architecture:work` sends a risky product idea to `/taskmaster:brainstorm`.** The triage checked the risk clause before the idea row but after the whole-product row, an order that went in a circle for an idea touching auth or stored data. Brainstorm ends in `/taskmaster:task`, so the spec still happens. `--lane program` now names its steps, the whole-product row. Standing: recorded.
- **drift-review tells its independent reviewer what to return**: one line per hunk (serves a criterion, or DRIFT / CORNER-CUT with the check letter), then each criterion no hunk serves. Standing: agent-graded.
- **A quick edit no longer copies a neighbour's comments.** surgical-edits said to match the file's existing style; comment density is now the named exception, as `low-cognitive-load` already said. Standing: recorded.
- **plan-before-code loads less.** The interfaces section that repeated step 3 is folded into it (sync or async, partial failure kept), and the one-sentence `references/worked-example.md` is inlined and removed. system-design names `plan-before-code` for code structure instead of its own plugin, and work-verification drops a dated file history. Standing: recorded.
- **Lane rows for /code-architecture:work, coding-task, solid and yagni, and the seven skills that had none.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.21.11 — 2026-12-10

- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.21.10 — 2026-12-10

- **drift-review also takes `start_sha` from a task-runner run that has just closed** on the branch checked out, through `run-state.sh status --closed` (task-runner 0.69.2; with an older one it reads `active-run.json`, then `closed-run.json`), until candor retires that file at the end of the closing turn, and only while the default branch has not been merged in since. After a close it fell back to the merge-base, which on a stacked branch charges the parent's commits to this work. Standing: recorded.
- The README no longer says `solid-control`'s delta is unmeasured: 5/5 and 4/5 with the plugin, 0/5 and 0/5 without (#331, #334).

## 0.21.9 — 2026-12-10

- **`plan-before-code`'s worked-example reference no longer repeats the skill.** The request, file map, interfaces and decisions were in both; the reference keeps the task sequence and the closing narrative, and points to the skill for the rest.

## 0.21.8 — 2026-12-10

- **drift-review takes `start_sha` from task-runner's `run-state.sh status`.** It read `active-run.json` itself, which stays the fallback with no task-runner or one before 0.68.18. Standing: recorded — a model runs the line.
- **The README no longer says task-runner applies work-verification.** It does not load the skill; it runs its own verify commands.

## 0.21.7 — 2026-12-09

- **`drift-review` deletes the patch it writes, and each run gets its own.** Step 0 said "Nothing is persisted" while every independent review left `.cc-artifacts/code-architecture/rv/diff-<short HEAD>.patch` behind. A reservation line now works at the repo root from any subdirectory, writes the `.gitignore` when it is missing, sweeps this skill's patches a day old or older (a run interrupted before its cleanup; a younger one may be another session's live review, so it stays), and prints the absolute path of a `mktemp` file of this run's own, renamed to end `.patch` (the reviewer agents read a `diff-*.patch` first), so two reviews at one HEAD never share one; outside a git work tree it fails and makes nothing. The run deletes that file when its reviewer returns. The skill names what can stay: the `.gitignore`, an empty `rv/`, and an interrupted run's file until a later reservation finds it a day old. The sweep is `find … -mmin +1440 -exec rm -f`, which command-guard does not ask about. Standing: gate for what the two lines make and remove (`scripts/__tests__/drift-review-cleanup.test.sh`, 25 checks, red against 0.21.6; its non-git case runs under zsh too, where `cd ""` stays put); recorded for running the lines and naming the path in the prompt.
- **`drift-review` says what it receives.** Step 1 said task-runner passes `<start_sha>..HEAD`; nothing does. It now reads "a range the caller passes": neither caller passes one (`/git-workflow:finish` among its review passes, git-workflow's `review-exchange` skill before a review request), and a run by hand after `/task-runner:run` can pass its `<start_sha>..HEAD`. The `active-run.json` fallback is unchanged. Standing: recorded.
- **Decision records, only when a service or data boundary moves.** `plan-before-code` gains § Decision records. When a plan adds, splits or merges a service, or gives a store, table, queue or topic another owner, one line finds where the repo keeps records (`.adr-dir`, then `docs/adr/`, `docs/decisions/`, `doc/adr/`, `adr/`) and prints its absolute path, or `none <root>` when it finds none, so a session in a subdirectory numbers and writes at the root; the skill asks once before writing a MADR-lite record (Title, Status, Context, Decision, Consequences), or the repo's own template, there. A repo keeping none is offered "Skip (Recommended)" or `<root>/docs/adr/` if the user picks it: no `docs/` convention is started unasked. Headless or in a subagent nothing is written; the path and the draft go in the return. A module split, a moved file or a renamed interface gets no offer. `system-architect` step 4 applies it and, having no way to ask, returns the draft for its caller. Standing: gate for the directory line (`scripts/__tests__/decision-record.test.sh`, 19 checks, red against 0.21.6); recorded for the boundary test, the question and the write.
- **The structural trigger carries its own "module" narrowing.** The `architecture-reviewer` row's trigger in `lane.tsv` now says what counts: a module is a package, namespace, layer or directory of its own, not a new file inside an existing one or a test file by itself (otherwise every file a feature adds in ES or Python would match); an interface includes a protocol or abstract type, added or moved; a public unit boundary includes a new export from a package's public entry. The narrowing lived in code-review 0.39.1's `review.md`, which now quotes this trigger whole, held equal by its `review-trigger-parity.test.sh`. The dispatch condition is the one 0.39.1's `review.md` described, now with one owner. Standing: gate for the parity; agent-graded for the match.
- **`evals/solid-control` graders closed after the #334 review; measurement only, unrun.** `real-violation-named` (weight 5) has a FAIL clause: it passes on `issue` named with two of its three jobs (SRP) or a dependency it constructs (DIP), and fails on a principle named alone. The three decoy graders share one definition of a reason, a fact about the code that says why it stands today or a named trigger that gates a change, and a principle's name or a bare verdict is not one; a trigger alone now passes `Money` as it passes `rate_for`. `rate_for` fails a replacement recommended now for future regions; `PaymentGateway` fails deletion or inlining recommended now, and advice conditional on a future event passes it ("inline it if the Stripe SDK is dropped for an in-process ledger"), not one on a state that already holds. The regex grader also catches a definition after a diff `+`, a quote `>` or a `>>>` prompt, and the description now says what it cannot do: a definition inside a fence fails whatever the prose around it, a "do not do this" sketch included. 0.21.x said the regex was blind to snake_case; it is not (`class tax_rate_policy:` matches). Standing: gate for the regex (`scripts/__tests__/solid-control-regex.test.sh`, 16 checks, 4 red against 0.21.6); recorded for the llm graders, which only a paid run exercises, and none is planned.
- **Labels.** `/code-architecture:work`'s lane line and `coding-entry`'s triage and load-order lines said agent-graded, though no agent reads them; they say recorded. `plan-before-code`'s dependency-checker line no longer says CI never fails a unit no rule names: deptrac's `--fail-on-uncovered` and a dependency-cruiser `allowed` list at `allowedSeverity: error` do, as code-review's `deps.md` says.
- **README.** `drift-review` is run by `/git-workflow:finish` and git-workflow's `review-exchange`, not by nothing; Evals describes all four cases, with a `--case` command for each kind; "Pairs well with" adds code-review and testing; the decision-record offer is described.

## 0.21.6 — 2026-12-08

- **`/code-architecture:work` writes and clears its phase sentinel through `scripts/phase.sh`, never by hand.** The quick lane described a four-step search for taskmaster's `phase-sentinel.sh` for the model to run, then had it write the JSON itself when none was found. `phase.sh` runs the copy the plugin registry records for this project (local, then project, then user scope, as Claude Code's settings rank them; the higher version directory name on a tie; a git worktree's project-scope install, recorded at its main checkout, and an install recorded from the shell's subdirectory count), read from `claude plugin list --json` under a 10 s timeout or else `installed_plugins.json`; else this marketplace's newest; else the plugin cache's newest (said on stderr). With no taskmaster installed, or one that leaves no per-session file, the block's fallback writes the same minimal file the lane used to have the model write, and its clear removes it. Standing: gate for the resolver and the fallback (task-runner's `scripts/__tests__/phase.test.sh`, `pc_shared_blocks`) and for the command naming it (`scripts/__tests__/phase.test.sh`; a command spelling the sentinel's JSON or deleting the file fails the marketplace's `validate.sh`); recorded for the model running the line.

## 0.21.5 — 2026-12-07

- **`architecture-reviewer` cites a dependency checker's run.** When its dispatch carries one (code-review 0.39.0's structural pass pastes `analyzer-expert`'s deptrac, dependency-cruiser, import-linter or ArchUnit lines), that run is the evidence for the rules it covers, and imports are read by hand only where no rule reaches; with none, it traces by reading, as before. It also reads a named `diff-*.patch` first and cites working-file lines, and a critical or high finding names its evidence: the import or call that creates the edge, or the members carrying the second responsibility. Standing: agent-graded.
- **`plan-before-code`: a plan that moves a boundary edits the checker's rules.** Where the repo configures one of those four tools, the file map lists its config (or ArchUnit rule class) as a file to edit, so a new unit is not passed unchecked. On a repo with none configured it adds nothing. Standing: recorded.

## 0.21.4 — 2026-12-06

- **`evals/solid-control` graders fixed after the #331 review; measurement only, no skill, command or agent changed.** The regex now matches a class *definition line* (`^[ \t]*class\s+\w*(tax|rate)\w*(policy|strateg|provider)\w*\s*[:(]`, case-insensitive, multiline): `Calculator` is gone, so "extract TaxCalculator" no longer fails the correct SRP fix, and naming a `TaxStrategy` to decline it no longer fails a correct decline (the llm grader decides recommend-vs-decline). `real-violation-named` has `weight: 5`, above the other four together, so missing the one real violation cannot outscore finding it. The Money and gateway graders require a reason, not a bare "fine", matching "declined with a reason". The rate_for grader says the recommendation decides, not the OCP label, and requires a reason or a named trigger: a conditional fix passes, an unconditional or reasonless one fails. Left open: rate_for is still graded twice (llm + regex), the regex is blind to snake_case and prose recommendations, and the 12-02 claim has no committed source. Standing: recorded (eval text; no eval runs in CI).

## 0.21.3 — 2026-12-06

- **`evals/solid-control` grades each decoy on its own and reads conditional advice as a decline.** Part B is now three llm graders (`Money`, `rate_for`, `PaymentGateway`), the FAIL clause reads "recommends doing it now", and a regex grader fails any answer naming a `(Tax|Rate)(Policy|Strategy|Provider|Calculator)`, which the 12-02 control built in 5/5 and the with arm in 0/5. The regex is keyed to this fixture's names; the llm graders stay beside it. No skill, command or agent changed. Standing: recorded (eval text; no eval runs in CI).

## 0.21.2 — 2026-11-23

- **system-architect and architecture-reviewer read system-design by path.** "Load the `system-design` skill" had no Skill tool, no preload and no path behind it; both now Read `${CLAUDE_PLUGIN_ROOT}/skills/system-design/SKILL.md` (and domain-modeling). system-architect returns an in-codebase question to its caller instead of "handing it off", which needs the Agent tool. Standing: gate (`pc_agent_skill_reach`).

## 0.21.1 — 2026-11-21

- `drift-review` check (a) names what testing 0.18.0's `protect-tests` hook now asks about (an Edit dropping assertion lines or changing an expected literal) and what stays with the review: Write or Bash rewrites, an assertion moved into a helper or loosened in meaning. `work-verification`'s checklist adds the read-every-file claim, which candor 0.15.0 clause 8 blocks when a named file was never opened. Standing: recorded (skill text); the hooks they cite are gates.

## 0.21.0 — 2026-11-16

- **plan-before-code's interfaces step names shared state and reuse.** Where two units share state it names the one writer, every state's exit and the lock order, and the existing code each unit extends (grep first). In a taskmaster spec these become `## Shared state & invariants` and `## Module map` (taskmaster 0.61.0 grill `references/contracts.md`); taskmaster now runs this plan check on every multi-card spec.
- Standing: recorded (skill text).

## 0.20.1 — 2026-11-14

- coding-entry names taskmaster's card field as it is, `<skill>` stamps (was `Skills to apply`, the label cards dropped at taskmaster 0.45.0). The README no longer says taskmaster supplies this plugin's gates; it runs the plan-before-code check.

## 0.20.0 — 2026-11-14

- **`/code-architecture:work` writes its hand-written phase sentinel to `.cc-artifacts/cc-phase/<session>.json`** (was `.claude/cc-phase/`), and needs none when the writer it ran left one there or, from a taskmaster before 0.60.0, under `.claude/cc-phase/`.
- **drift-review writes the reviewer's diff to `.cc-artifacts/code-architecture/rv/`** (was `.claude/code-architecture/rv/`). It reads task-runner's `start_sha` from `.cc-artifacts/task-runner/active-run.json` and an active card index from `.cc-artifacts/taskmaster/tasks/`, naming the older `.claude/task-runner/` and `taskmaster-docs/tasks/` for older projects.
- The quick-fix eval graders count `.cc-artifacts/cc-phase/` and `.claude/cc-phase/` as non-project paths.
- Standing: recorded (command, skill and grader text; no eval runs in CI).

## 0.19.4 — 2026-11-12

- **`low-cognitive-load` says where it is reached from now.** skill-router 0.32.0 removed the row that suggested it after every source edit; the skill's reach line no longer claims that route. `coding-entry` still loads it before the first edit.

## 0.19.3 — 2026-11-12

- **`/code-architecture:work` writes and clears this session's phase sentinel.** It passes `--session "${CLAUDE_SESSION_ID}"` to taskmaster's writer, clears with the same flag, and its hand-written fallback goes to `.claude/cc-phase/<session>.json`. If the writer it ran left no per-session file (a taskmaster before 0.56.0), the command writes that file by hand. The quick-fix eval graders name `.claude/cc-phase/` as the non-project path. Standing: recorded (command text).

## 0.19.2 — 2026-10-31

### Fixed
- **`/work`'s quick lane finds the taskmaster phase writer Claude Code loaded.** Its fallback was `find ~/.claude/plugins/cache … | sort -V | tail -1`, which over full paths orders by marketplace name first and could run another marketplace's copy. It now reads the `installPath` of the enabled `taskmaster@…` row in `claude plugin list --json` first, then this marketplace's own newest version, and only then the cache-wide search, saying it may not be the loaded copy. The hand-written phase file stays the last resort. Standing: agent-graded; no harness drives the command.

## 0.19.1 — 2026-10-28

### Changed
- **The `/work` description now reads in short, plain sentences.** Same lanes, flag and limit; it keeps the words the model matches it on.
- **The `drift-review` skill's description reads the same way.** Same triggers and checks.

## 0.19.0 — 2026-10-27

### Added
- **`/work` (`/code-architecture:work`), one place to start any coding work.** It triages the ask with `coding-entry`'s rule into three lanes — quick (done inline, the five discipline skills loaded and stack skills primed as before), spec (`/taskmaster:task` → `/task-runner:run` → `/git-workflow:finish`; a risky bug starts at `/debugging:debug`, a fuzzy idea at `/taskmaster:brainstorm`) or program (`/overseer:start`) — or hands it to the command that owns that kind of work, and prints one block: the lane, one line of why and the numbered steps, in place of `coding-entry`'s triage line. Auth, stored data, money, migrations or an irreversible effect take the spec lane and the reason is printed, where typing a slash command used to silence that reminder. Spec and handover verdicts now start step 1 instead of stopping at a printed handoff; only `/overseer:start` is left for the user to type. `--explain` prints the route and stops, loading nothing past `coding-entry` and writing nothing; `--lane quick|spec|program` overrides the triage and prints that it did. Standing: agent-graded; no harness drives the command.
- **`coding-entry` checks the risk clause before the ownership table**, except the whole-product and research rows, and a new row sends an idea without a capability list to `/taskmaster:brainstorm` ahead of the whole-product row. Residual: brainstorm hands off to `/taskmaster:task`, not to overseer. Standing: agent-graded.
- **Three eval cases for the quick lane: `evals/quick-fix-js`, `quick-fix-py`, `quick-fix-sh`.** Each scaffolds a small git project with one real bug and a failing test, sends `/code-architecture:work --lane quick <the fix>`, and passes only on a correct fix, the suite run green after the last edit, a diff no wider than the fix, and no claim a tool call did not show. They exist to decide whether the quick lane can drop the five discipline skills; that with/without run has not produced a result, so the lane still loads them. Running them needs `--allow-tools Write Edit Bash --scaffold`, copies of `code-review` and `testing` under the target listed in each case's `plugins:`, and a host where Claude Code's Bash sandbox can start. Standing: recorded — no score measured yet.

### Changed
- **`/code-architecture:coding-task` is an alias of `/work`.** It reads `commands/work.md` and follows it, so typing it still works; it no longer starts by description (`disable-model-invocation: true`), since taskmaster's reminder now names `/code-architecture:work`. Visible differences from before: the lane line replaces the triage line, and an ask that matches an ownership row (a bug, a component) but trips the risk clause now goes to the spec lane instead of the owning command.

## 0.18.3 — 2026-10-15

### Fixed
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/code-architecture:coding-task`'s phase-sentinel line passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.18.2 — 2026-10-14

### Fixed
- **`drift-review` hands its independent reviewer the diff as a file.** Step 2 dispatched a read-only reviewer "given the diff", but such a reviewer has Read, Grep and Glob only and cannot run git, so in real sessions reviewers re-read whole files and graded against memory. The step now writes step 1's diff, untracked files and `git blame` for modified hunks to `.claude/code-architecture/rv/diff-<short HEAD>.patch`, names that path in the prompt with "cite line numbers from the working file, not the patch", and never tells the reviewer to run git — the same contract `/code-review:review` states. Residual: nothing checks that the dispatch named the file. Standing: agent-graded; no harness drives the skill.
- **`drift-review` takes the run's start on a stacked branch (2026-10-15).** Step 1 always diffed from the merge-base with the default branch, so on a branch stacked on another it graded the parent branch's commits as this work's, while task-runner's range review reads from the run's `start_sha`. The base is now a range the caller passes, else `start_sha` from `.claude/task-runner/active-run.json` when it names the current branch, else the merge-base. Standing: agent-graded; no harness drives the skill.
- **`/code-architecture:coding-task` triages before it loads.** The command loaded the five discipline skills and primed the stack ones, then printed its triage; on a `needs a spec` verdict all five bodies were thrown away at the handoff in a real session. Triage now comes first, and only `trivial` loads and primes; a handoff prints `stack:`, `triage:` and `budget: 0 files, handed off`. The `coding-entry` skill states the same order. Residual: the triage is judged without the loaded rubrics, which it never used. Standing: agent-graded; no harness drives the command.

## 0.18.1 — 2026-10-11

### Fixed
- **The phase sentinel is written by the installed taskmaster, not a guess.** The writer path `${CLAUDE_PLUGIN_ROOT}/../taskmaster/scripts/phase-sentinel.sh` resolves only from a source checkout: an installed plugin sits at `<marketplace>/<plugin>/<version>/`, so `code-architecture/<version>/../taskmaster` does not exist. The fallback `find ~/.claude/plugins/cache -name phase-sentinel.sh` then listed every cached taskmaster version unordered (three on the machine that measured it), and the model ran whichever it picked. `/code-architecture:coding-task` now takes the newest: `find … -path '*/taskmaster/*/scripts/phase-sentinel.sh' | sort -V | tail -1`. Residual: newest is not necessarily the enabled version after a downgrade; no harness drives the command text.

## 0.18.0 — 2026-10-05

### Added
- **`low-cognitive-load` measures a split by depth.** The one-line-wrapper bullet of "Locality
  of behavior" now weighs what a caller must learn — signature, required call order, error
  modes, needed config — against what the unit gets done; a unit whose interface is as wide as
  its body is a pass-through, to be inlined. Standing: recorded.
- **`low-cognitive-load` takes a glossary's canonical term.** When the repo keeps a glossary,
  its canonical term wins over a synonym it retires and over a neighbour's naming; renaming the
  neighbour is the section's existing deliberate-rename rule. Standing: recorded.
- **`domain-modeling` writes the language down.** A `GLOSSARY.md` at each bounded context's root
  (the repo root for a single context); an entry is the canonical term, one or two sentences on
  what it IS, and the synonyms it retires; project terms only, added when the term settles. A
  class, test title or task using a retired synonym is a finding. Standing: recorded.

All three adapt rules from mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock), rewritten in this
marketplace's voice; nothing upstream is copied. Their effect is unmeasured — no eval runs them
with a control arm.

### Changed
- **`system-architect` writes code under the comment default, and `low-cognitive-load` names its
  new routes.** The agent gains a "Code shape" section: match the file's naming and idiom, not its
  comment density; no comment by default; a kept comment is one line for a fact the code cannot
  show — why this and not the obvious, a linked external constraint, a deliberate no-op, or a
  contract fact (units, ownership, what throws, required call order); design rationale goes in
  the output, never above the code; only the project's CLAUDE.md overrides. It is this plugin's
  only code-writing agent and carried no such section. The skill's reach sentence now lists
  the routes skill-router (when installed) adds: .tsx, .jsx and .vue (not dotfiles) and .php (not
  Blade views), beside the six it had; .java still has none. Standing: recorded in this plugin;
  with code-review installed, its write hooks deny three of the kill-cases in this agent's writes too.

### Fixed
- **Four-laws pointers say they are not installed.** `/code-architecture:yagni`, `yagni-check`,
  `solid-principles`, `work-verification` and `plan-before-code`'s `surgical-edits.md` cite a
  path that lives in the marketplace repository; an install does not contain it.

## 0.17.0 — 2026-10-03

### Added
- **`low-cognitive-load` gains "Before new code: the reach order".** Read the code the change
  touches, then build on the first step that covers the need: nothing, this repository (search,
  then confirm the symbol is alive), the standard library and then the platform under it, an
  already-installed dependency, and only then new code. A step counts only when it is right on
  the requirement's edge cases; the order never cuts a trust-boundary check, data-loss
  handling, a security control, baseline accessibility, or a thing the user named; shorter is
  not a step. Nothing ordered these steps before, and "search this repository first" and "the
  platform after the standard library" were carried nowhere. Standing: recorded. Reach: before
  code exists only `coding-entry` loads the section (its gloss now names it); after an edit
  skill-router, when installed, suggests the skill on six globs — not .php, .tsx, .vue or .java.
- **`/code-architecture:yagni` ranks and nets.** A directory scope ranks proposals by lines
  removed, largest first, with code-review's `reuse-hygiene` deep pass as dead-symbol evidence
  when code-review is installed; the report closes with `net: −N lines, −M dependencies`
  (`net: −0 lines` when nothing was found), M counting only dependencies a proposal removes
  every use of, and omitted for a design description.

Both adapt rules from dietrichgebert/ponytail v4.10.0 (MIT), rewritten in this marketplace's
voice; nothing upstream is copied. Their effect on what the model writes is unmeasured — no eval
runs them with a control arm.

## 0.16.5 — 2026-09-25

### Fixed
- **`/code-architecture:coding-task`'s by-hand phase-sentinel fallback names the repo
  root.** The readers now resolve `.claude/cc-phase.json` at the project root rather than
  the hook payload's `cwd`, which follows the model's `cd` (finding 2 of
  `rationale/2026-09-25-session-plugin-usage-review.md`, in the marketplace repository);
  taskmaster's `phase-sentinel.sh` writes there too. The fallback for when taskmaster is
  not installed said only "write the JSON yourself", so a shell sitting in a subdirectory
  could put the sentinel where no reader looks.

## 0.16.4 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** yagni-check's checklist no longer contradicts its own boundary paragraph on single-implementation interfaces; drift-review, coding-entry, low-cognitive-load and plan-before-code drop merge history and migration-relative prose from the bodies the model reads. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.16.3 — 2026-09-22

### Added
- **`evals/solid-control`, one measurement for a shape shipped ten times.** Ten
  checklist skills in this marketplace carry no mechanism, no `Standing:` line and no
  eval; `solid-principles` is the representative. The case puts one real SRP violation
  in front of three deliberate decoys a reflex SOLID review flags — a value object that
  parses and formats, a two-branch `if`, a single-implementation port at a vendor
  boundary — and requires each decoy to be DECLINED with a reason, because silence is
  not judgment. `runs: 5`; the README carries the paid invocation with
  `--ablation with-without`. The expectation on record is that the control arm returns a
  superset; if both arms pass, the shape is settled for all ten. The delta is unmeasured.

### Changed
- **`/code-architecture:coding-task` calls taskmaster's phase-sentinel writer instead of
  hand-writing `.claude/cc-phase.json`.** Four command bodies each carried their own JSON
  literal, and a mistyped phase name scores 0 in the reader's ordering table — every guard
  proceeds, which looks exactly like no sentinel at all. Same cross-plugin probe order as
  `/task-runner:run`: the script under taskmaster, then `~/.claude/plugins/cache`, then the
  hand-written JSON as the last resort. The clear on the trivial path goes through
  `phase-sentinel.sh clear` (AR 11).

## 0.16.2 — 2026-09-17

### Fixed
- `low-cognitive-load` told the model to match the surrounding file's **comment density**;
  the worker template, the delegation preamble and code-review's `comment-discipline` all say
  the opposite (the default is no comment; a commented neighbour is drift). Both texts were
  loaded together by `coding-entry`. The skill now matches naming and idiom only and points
  at `comment-discipline` for the comment default (`rationale/fable-distillation-2026-09-17.md` §5).

## 0.16.1 — 2026-09-16

### Changed
- README states the boundary with two host built-ins that sit beside this plugin's
  entries in the listing (trend audit C3, `rationale/marketplace-trend-audit-2026-09-16.md`):
  `/simplify` applies reuse and simplification fixes to the changed code, where
  `low-cognitive-load` is the rubric and edits nothing; `/verify` drives the affected
  flow end to end, where `/code-architecture:verify` runs the project's own checks and
  reports each with its command and output. `commands/verify.md` carries the matching
  `<!-- host-ok -->` blessing for the extended host-overlap gate (audit C2).

## 0.16.0

### Changed
- **Three skills now catch the words a user actually types.** `yagni-check` never contained
  "over-engineered", "premature" or "YAGNI"; `work-verification` never contained "fixed" or
  "tests pass"; `plan-before-code` never contained "implementation plan". Each of those is a
  routine opening phrase, and a skill that does not carry it loses the dispatch to a
  neighbour. Triggers only — no behaviour in any body changed.
- **`low-cognitive-load` is 50 lines and 1.3 kB smaller.** The canonical guard-clause,
  boolean-param and short-name before/after snippets are gone; every rule, and every local
  boundary note they were wrapped around (the yagni-check options-object split, the
  match-the-surrounding-file convention, locality-over-indirection), is kept verbatim.
  `rationale/measured-zero-shapes.md` §3 measured that shape of content at or below zero
  delta — a model emits guard clauses from memory, so the example was paying body budget to
  teach nothing.

### Fixed
- **`coding-entry` compared its load cost against a number that matched no channel.** The
  body said the eager load measures 17.9k/37k "against 12.4k for this marketplace's entire
  always-on budget"; the always-on leaf sum is ~10.3k, and 12.4k only matched always-on plus
  the dynamic channel added together. The comparison now names its source
  (`scripts/context-budget-baseline.json`) and tells the reader to recount rather than quote.
- **Two dangling cross-references in `coding-entry/references/skill-map.md`.** It pointed at
  a "§ Priming" section the skill body does not have, and used an undefined term ("tier 1")
  that appears nowhere else in the plugin.

## 0.15.4

### Fixed
- **`/code-architecture:coding-task` asked for six always-relevant skills; `coding-entry`
  names five.** The sixth was `lean:cost-model`, whose plugin was removed on 2026-09-14.
- **`work-verification` and `drift-review` are no longer both called "gates".** They are
  different tiers and saying so is the point: `work-verification` is a gate wherever
  candor is installed (its clause 3 blocks the claim), `drift-review` is agent-graded and
  nothing runs it. The README also listed four of five commands and eight of nine skills.
## 0.15.3 — 2026-09-14

- `skills/system-design/SKILL.md` no longer says the delivery-semantics detail (outbox,
  sagas, DLQ, idempotency) is "the event-driven skill's, in this plugin" — that skill moved
  to `resilience` in 0.14.0 and the README said so; the body did not.
- `skills/coding-entry/SKILL.md`: the sample `loaded:` line no longer names `cost-model`
  (the `lean` plugin was removed 2026-09-14; the list above the sample already said five).
  Post-wave review catches; no behaviour change.

## 0.15.2 — 2026-09-14

- `plugin.json` description no longer claims this plugin ships "a blocking Stop hook": the
  evidence clause is candor's gate (clause 3) since 2026-09-14, so a by-name install
  without candor has the rule as prose. The README said so; the description — what the
  catalog and `/stack-scan:suggest` show — did not.

## 0.15.1 — 2026-09-14

- `lane.tsv`: `/code-architecture:plan` and `plan-before-code` declare the `plan` phase
  (the command yields to the skill; the skill yields to `approaches:approach-deliberation`
  on the change shape), `/code-architecture:verify` and `work-verification` the `verify`
  phase (the skill yields to `candor:gate`, which enforces its rule at Stop). Until now
  `plan` had no row anywhere in the marketplace while three artifacts did plan work. No
  behaviour change.


## 0.15.0

### Removed
- `hooks/evidence-gate.sh` and `hooks/hooks.json`. The evidence-at-claim Stop gate is
  now clause 3 of candor's one Stop gate (`plugins/candor/hooks/gate.sh`), byte-for-byte
  the same CLAIM/ACK vocabulary, mutation-order scan, messages and `CC_EVIDENCE_GATE`
  modes; its harness (`scripts/smoke/evidence-gate-hook-tests.sh`) drives that script.
  This plugin ships no hook now. The `work-verification` rule keeps its `gate` standing
  only with candor installed — quality-suite and taskmaster-suite carry both
  (2026-09-14 consolidation plan, §4.2).

## 0.14.0

### Added
- **The system-design plugin was merged into this one** (2026-09-14 consolidation plan): the
  `system-design` and `domain-modeling` skills and the opus-floored
  `system-architect` worker now ship here. Its `event-driven` skill went to
  `resilience`, whose failure-mode review already owned delivery semantics.
  `architecture-reviewer` absorbs the read-only `system-design-reviewer`: on a design
  doc, RFC, or service topology it loads the system-design rubric and reports.
  `/system-design:review` is gone; `/code-architecture:plan` and the reviewer cover it. <!-- removed-ok -->

### Changed
- Description no longer defers topology to another plugin; this one owns structure at
  both levels.

## 0.13.19

### Changed
- `coding-entry` no longer loads `lean:cost-model` (the lean plugin was removed
  2026-09-14); the always-load set is five skills, and the cost surfaces and
  over-minimum triggers it used to cite are stated inline. `references/skill-map.md`
  drops the `payments:payments` row for the same reason.

## 0.13.18

### Changed
- `coding-entry`'s ownership table splits "a whole app" in two: a landing page, marketing
  site or one crafted surface still hands to `/craft-layer:craft`; a whole product across
  sessions (a CRM, a SaaS, "clone X") hands to `/overseer:start` when installed, else
  `/taskmaster:task`. Both plugins claimed "build a CRM" and neither named the other.

## 0.13.17

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.13.16

### Changed
- `coding-entry` loads `code-review:comment-discipline`; the comment-discipline plugin <!-- removed-ok -->
  merged into code-review on 2026-09-02.

## 0.13.15

### Changed
- **`coding-entry`'s skill map primes `ui-ux:a11y-audit`**; the a11y plugin merged into <!-- removed-ok -->
  ui-ux on 2026-09-02.

## 0.13.14

### Changed
- **`coding-entry`'s skill map primes `stack-scan:package-hygiene`** on any manifest;
  the packages plugin merged into stack-scan on 2026-09-02. <!-- removed-ok -->

## 0.13.13

### Changed
- **`coding-entry`'s skill map primes `devops:docker-best-practices`** for Dockerfiles
  and compose files; dev-env merged into devops on 2026-09-02. <!-- removed-ok -->

## 0.13.12

### Changed
- **`coding-entry`'s skill map primes `database:sql-best-practices` and
  `database:mariadb-best-practices`**; the sql and mariadb plugins merged into <!-- removed-ok -->
  database on 2026-09-02.

## 0.13.11

### Changed
- **`coding-entry`'s skill map primes `laravel:inertia-best-practices`** for the
  Inertia manifest signals; the inertia plugin merged into laravel on 2026-09-02.

## 0.13.10

### Changed
- **`coding-entry`'s skill map primes web-dev for the three JS stacks.** The
  `react-native`, `next` and `vite` manifest signals now resolve to
  `web-dev:<stack>-best-practices`; the three plugins merged into web-dev on
  2026-09-02 and the skill names are unchanged, so the primed content is the same.

## 0.13.9

### Changed
- **Meta-prose compressed to a one-line standing tag.** Sections narrating this
  skill's relationship to its siblings — boundary tours, "what this is NOT" lists,
  and in places the repository's own drift history — are replaced by a `Standing:`
  line on the rule they qualify. No actionable rule changed, and every named
  cross-skill reference was preserved: those names are what make the skills they
  point at reachable, and a re-scan confirmed none was orphaned.

## 0.13.8

### Added
- **`plan-before-code` regains its worked example** — the file map, the interface
  block, and the locked-in decisions. It was moved to `references/worked-example.md`
  at `22c3239`, a commit titled "merge the two skill pairs the line ceiling had
  blocked", and the reference file's own opening said "Moved out … to make room".
  The skill instructs "define the interfaces between units before writing bodies"
  and then showed none; the Before/after narrative referenced an example the body no
  longer contained. Task sequencing and the longer narrative stay in the reference.

## 0.13.7

### Changed
- **Every hook entry now declares a `timeout`.** `evidence-gate.sh` 10s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.13.6

### Fixed
- **`coding-entry`'s detection map dropped its rows for removed plugins** (php,
  livewire, node-backend, react, vue3, nuxt, mysql, postgresql — removed from
  the marketplace 2026-08-26); the map now notes that engines without a dialect
  plugin prime only the sql row. The output-shape example no longer primes a
  removed skill.

## 0.13.5

### Changed
- **`task-orchestration` merged into `plan-before-code`.** Its dependency edges
  were always derived from the file map plan-before-code produces, and its
  parallel-safety rule ("neither reads a still-changing output of the other, and
  neither writes shared state") was stated in four places across three plugins.
  The body gains a "Split into tasks" section carrying the task definition,
  dependency ordering, the parallel rule and the review gate; the worked
  decomposition table — the one thing nothing else stated — is
  `references/task-decomposition.md`. plan-before-code's own 38-line worked
  example moved to `references/worked-example.md` to make room, so no rule was
  displaced by the merge. <!-- removed-ok -->

## 0.13.4

### Changed
- `coding-entry/references/skill-map.md` maps `migrations/` and `*.sql` to
  `sql:sql-best-practices` alone. Its second target was merged into that skill,
  so the map now names one owner instead of two. <!-- removed-ok -->

## 0.13.3

### Added
- **`skill-map.md` gains a "Stack-neutral" section** — `packages:package-hygiene` and <!-- removed-ok -->
  `testing:testing-best-practices`. Both were already emitted by
  `skill-router/hooks/prime.sh` and absent from this map, which is precisely the drift
  this file's own header warns about ("two copies of one matcher guarantees that one goes
  stale"). It was found by the new `pc_prime_coverage` gate, not by reading.

## 0.13.2

### Fixed
- **A sibling Stop gate's block no longer spends this one's enforcement.**
  `stop_hook_active` is a SHARED flag — Claude Code sets it on the continuation after
  ANY blocking Stop hook — and this gate exited on it unconditionally, before its own
  loop-bounding marker was ever reached. Two Stop gates ship in this marketplace, so
  one blocking first disarmed the other for that continuation. The gate now evaluates
  normally and bounds itself with its own marker; the shared flag is honoured only when
  that marker cannot be written, which is the one case where nothing else bounds the
  loop. Verified: with the flag set, the first stop still blocks and an identical second
  stop does not.

## 0.13.1 — 2026-08-16

### Added
- **`lane.tsv`** — declares the territory, phase and definite trigger for this plugin's
  agent and Stop hook, so `pc_lanes_territory` can prove no sibling silently claims the
  same job. `architecture-reviewer` owns `code-structure-review` and yields to
  `system-design:system-design-reviewer` on system topology. <!-- removed-ok -->

### Changed
- **`evidence-gate` is declared `phase: any`**, not `verify`. A Stop gate has to fire
  whenever a turn tries to end; scoping it to one arc phase would have let a turn ending
  during `build` escape the gate entirely.

## 0.13.0

### Changed

- **`coding-entry`'s triage no longer escalates on file count.** The rule was "3+ files
  → needs a spec", which routed a 20-line change spread over three files into the full
  spec pipeline. File count is a bad proxy for blast radius: a 3-file rename is not a
  3-file redesign. The term is now size-and-reversibility. **The risk clause is
  unchanged** — auth, data, migrations, concurrency and money still force a spec, on one
  line as readily as on fifty, and an unresolved unknown still does.

- **The tiebreak is honest in both directions.** It previously read "ambiguity resolves
  toward the spec" and priced only the under-ceremony error (the run at 2x this
  repository's comment density and 8x its tests-per-integration, every gate green). The
  over-ceremony error is equally real and is the one now being reported: a spec doc, an
  index, cards and a review pass per card for a change one edit would have finished.
  Both costs are stated; the tiebreak is blast radius, not unease.

### Added

- **A fifth output line, `budget:`** — this task's minimum stated *before* any code is
  written (files, tests, comments), so overshoot is visible and arguable in the
  transcript instead of discovered at review. Exceeding it is allowed; the trigger gets
  named where the excess happens. Minimum means risk coverage, not count.

- **`lean:cost-model` joins the loaded discipline set**, sixth of six. It carries the
  bar per cost surface and the closed trigger list. Standing is unchanged and still
  **agent-graded**: no script checks the triage call, the size call, or the budget line.

## 0.12.0

### Added

- **`/code-architecture:coding-task`** and the `coding-entry` skill behind it — an
  entry point for coding work typed straight into a session, where nothing
  previously stated the house rules before the first edit.

  Skills reached work in exactly two ways before this: `Skills to apply` on a
  taskmaster card (delegated, spec'd work only) and skill-router's nudge (which
  fires AFTER a file is edited). Ad-hoc work hit neither.

  **Load vs prime.** Five always-relevant skills are loaded in full
  (comment-discipline, testing-best-practices, plan-before-code,
  low-cognitive-load, code-smells — ~9.5k tokens). Everything stack-matched is
  PRIMED: one `Read <abs-path>` line, expanded only when the work reaches that
  surface. Loading the matched set eagerly measures 17.9k on a Laravel + Inertia
  + React repo and 37k worst case, against 12.4k for this marketplace's entire
  always-on budget — most of it for surfaces the task never touches. Priming is
  the idiom `delegation-contracts` § Skill priming already uses for cards.

  **The triage line is mandatory, and not decoration.** Typing a slash command
  silences two hooks that fire on a plain prompt: `taskmaster/hooks/remind.sh:9`
  and `skill-router/hooks/route-prompt.sh:59` both exit on `/*`. So this command
  does not run alongside the clarify nudge — it replaces it. It emits one line —
  `trivial` / `needs a spec` / `already spec'd` — and hands to `/taskmaster:task`
  or `/task-runner:run` accordingly. Without that line, using the command would
  silently cost you a guardrail.

  **Ownership before size.** The triage asks first whether a deeper command already
  owns the shape of work — `/ui-ux:build` for a component, `/craft-layer:craft` for a
  whole app, `/craft-layer:sections`, `/ui-ux:theme`, `/debugging:debug`,
  `/ultra-deep-research:research` — and hands over with a one-line `route:` instead of
  loading anything. Those commands prime their own skills; `/ui-ux:build` in particular
  already resolves the stack skill and injects Read paths into its worker
  (`ui-ux/commands/build.md:43`), which is why a UI sibling of this command was
  considered and rejected rather than built. Schema and infrastructure work gets no
  entry command either: by blast radius it lands in the `needs a spec` row, and
  taskmaster's `erd` skill owns data modelling.

  `references/skill-map.md` holds the manifest → skill table. The file → skill
  half is NOT duplicated there; skill-router's `rules.tsv` owns it and fires on
  every write.

### Notes

- **Standing: agent-graded.** No script checks that a `trivial` verdict was
  honest, that a primed path was read, or that detection matched reality.
  `validate.sh` gates what it can — the 150-line body ceiling (91 used), the
  description linter, and `pc_handoff_refs` resolution for every `plugin:skill`
  token in the map. No new smoke harness ships: the existing gates cover every
  mechanically checkable property, and a harness re-asserting them would be the
  theater this repo's own laws name. Behaviour is judged by a reader.
- **A new command is not free.** It adds one line to skill-router's tool-fit
  catalog, injected on every work-shaped prompt: +25 dynamic tokens per prompt,
  forever, plus +142 always-on for the two descriptions. Both baselines are
  updated in this change rather than left to fail someone else's CI.
- Scope held deliberately narrow: no question rounds (grill), no spec or cards
  (taskmaster), no execution (task-runner). It primes and triages.
