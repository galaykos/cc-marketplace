# ccm-work

Plan, run and finish work: clarify a task, write a spec and task cards, run them with checks, debug, test, research, and finish the branch. Also runs whole products milestone by milestone.

## Install

```
/plugin install ccm-work --marketplace galaykos/cc-marketplace
```

With the marketplace already added: `/plugin install ccm-work@cc-plugins-marketplace`. Do not keep one of the old plugins listed below enabled beside it: every hook would run twice.

On a 200k context window Claude Code keeps every skill's name in view but drops the descriptions of the ones you use least. If a skill you expect does not load, set `"skillListingBudgetFraction": 0.08` in `settings.json` to keep them all, for about 8,000 tokens of context. `/doctor` shows the result.

Outside auto mode Claude Code asks before it reads a plugin's guide or reference file, and `claude -p` refuses the read. This rule in `~/.claude/settings.json` allows it:

```json
{ "permissions": { "allow": ["Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"] } }
```

Made from these older plugins: taskmaster, task-runner, overseer, approaches, code-architecture, git-workflow, debugging, testing, brain, hindsight, ultra-deep-research. Its files are edited here now; [ARCHIVE.md](https://github.com/galaykos/cc-marketplace/blob/master/ARCHIVE.md) says what changed with the move and how to bring an old one back.

## Asking first

Claude does not decide or assume for you. Every choice that affects you comes to you first: scope, behaviour, design, copy, data, packages, architecture, deletions, skipped checks. Each question gives two to four options, says what each gains and costs, and marks one as recommended with the reason. No answer means no work on what depends on it.

- **With `ccm-work` on, no project file is written until you have answered a question about the request.** A small fix asks you to confirm the reading. Turn it off with `cc_clarify_gate`.
- **To skip the questions for one request,** say so in it: "no questions", "just do it" or "you decide".
- **To hand every choice over,** type a hands-off mode in the request: `--hands-off`, `--run-to-end`, or `goal` as the first word after a command that takes it. Claude then decides and logs each choice. A mention, an old marker file or a run with nobody there does not switch it on.

## Commands

| Name | Arguments | What it does |
|---|---|---|
| `/ccm-work:brain` | `[area \| index [--full\|<area>]]` | Read and build the project brain codebase map |
| `/ccm-work:brainstorm` | `[ultra\|goal\|goal-lean] [idea]` | Shape a fuzzy idea into an approved design doc, then hand off to the /ccm-work:task pipeline |
| `/ccm-work:clean-gone` | `[--dry-run]` | Remove local branches whose upstream is [gone], worktrees first |
| `/ccm-work:coding-task` | `[what you want built]` | Old name of /ccm-work:work |
| `/ccm-work:compare` | `[task]` | Compare 2-3 structurally different approaches to a task |
| `/ccm-work:coverage` | `[ultra\|goal\|goal-lean] [tasks-dir-or-slug]` | Verify a task-card set covers its spec's success criteria |
| `/ccm-work:debug` | `[--diagnose] [error-message-stack-trace-or-symptom]` | Debug an error or symptom systematically |
| `/ccm-work:dry-run` | `[index-path \| tasks-dir \| plan-doc \| inline-list]` | Dry-run parallelization plan |
| `/ccm-work:finish` | `[branch] [--to pr\|merge\|keep]` | Finish a development branch |
| `/ccm-work:flake-hunt` | `[--runs N] [--shuffle "<runner flag>"] [--seed N] [--baseline FILE] [--update-baseline]` | Hunt and CLASSIFY flaky tests |
| `/ccm-work:opinions` | `[task]` | Deliberate the change shape as a blind panel |
| `/ccm-work:plan` | `[feature-or-change]` | Produce a file-level implementation plan before writing code |
| `/ccm-work:redteam` | `[ultra\|goal\|goal-lean] [spec-path-or-slug]` | Red-team a frozen /ccm-work:task spec |
| `/ccm-work:research` | `<topic or question> [--ultra\|--standard]` | Run a deep, multi-source, fact-checked research pass |
| `/ccm-work:resume` | `[milestone-id] [--hands-off]` | Resume the open overseer program in this session from its persisted state |
| `/ccm-work:run` | `[tasks-dir-index-or-list] [--branch <name> \| --stay] [--tracks[=N]] [--crew] [--per-card] [--sweep] [--hands-off]` | Execute a task list with scope lock, bounded verify-fix loops, and a full-suite completion gate |
| `/ccm-work:start` | `[product-goal] [--hands-off] [--program] [--model opus\|auto] [--budget-tokens <n>]` | Start an overseer program |
| `/ccm-work:status` | `[--json]` | Print the overseer program board |
| `/ccm-work:task` | `[ultra\|goal\|goal-lean] [task-description-or-brief]` | Grill a task to zero ambiguity, decide visuals with mockups, then emit a spec and single-prompt task cards |
| `/ccm-work:taskmaster` | `[ultra\|goal\|goal-lean] [task-description-or-brief]` | Shorthand for /ccm-work:task |
| `/ccm-work:verify` | `[task-or-change]` | Verify completed work against success criteria with evidence |
| `/ccm-work:work` | `[what you want done] [--explain] [--lane quick\|spec\|program]` | Start any coding work here |
| `/task-board` |  | Show or hide the pane with milestones, cards and what waits on you |

Claude Code has its own `/debug`, `/plan`, `/resume`, `/run`, `/status`, `/verify`: type the `ccm-work:` prefix for the one here.

## Skills

| Name | What it does |
|---|---|
| `ccm-work:approach-deliberation` | Use before file-level planning when the shape of a change is still open |
| `ccm-work:behavioral-gate` | Use during run completion (and the tracks merged-branch final gate) |
| `ccm-work:branch-completion` | Use when the work on a branch is done and needs a destination ("open a PR", "merge it", "ship this branch"), when PR review comments need answering or acting on, when several branches or PRs should become one, when the next milestone stacks on a branch not yet merged, or when two pieces of work must not share a checkout |
| `ccm-work:code-redteam` | Use when a /ccm-work:run run closes and its code must be red-teamed before trust: the test-teeth lens once on every range run |
| `ccm-work:coding-entry` | Use before the first edit of ad-hoc coding work typed straight into a session |
| `ccm-work:consult` | Use when a session is stuck after repeated failed fix attempts, before an irreversible action (destructive command, schema drop, force-push, history rewrite), or when the user wants a second opinion on a fix that keeps failing or on a risky step |
| `ccm-work:coverage-check` | Use after task-cards splits a spec into cards |
| `ccm-work:delegation-contracts` | Use when spawning subagents, delegating via Task/Agent, writing an agent prompt, planning a fan-out, or reading a subagent report |
| `ccm-work:drift-review` | Use when work under a declared task is about to be called done (done, finished, wrap-up, scope creep, cut corners, drift) |
| `ccm-work:erd` | Use during a grill/brainstorm round only, when the requirement ledger touches persistent data (two-plus entities, a relation change, a schema shape to settle) |
| `ccm-work:experience-walkthrough` | Use after the per-screen visual decisions of a /ccm-work:task run, when the clarified task spans a whole experience (several screens, states or a cross-screen flow) |
| `ccm-work:grill` | Use when a task request is vague, large, or open to multiple interpretations |
| `ccm-work:harvest` | Use when /ccm-work:harvest runs or the user asks what keeps going wrong across PAST sessions |
| `ccm-work:low-cognitive-load` | Use when writing or reviewing code for readability, or asked to clean up a function or make it easier to follow |
| `ccm-work:overseer` | Use when /ccm-work:start or /ccm-work:resume runs, or a program is open under .cc-artifacts/overseer/ and its next milestone is due |
| `ccm-work:parallel-planning` | Use before executing any task list of three-plus tasks, or when asked to parallelize one |
| `ccm-work:plan-before-code` | Use before writing any non-trivial code, AFTER the approach shape is settled |
| `ccm-work:spec-redteam` | Use after grill writes a spec and before task-cards, when blast radius warrants |
| `ccm-work:system-design` | Use when shaping system-level structure, before or during implementation |
| `ccm-work:systematic-debugging` | Use when asked to debug, or facing a bug, crash, stack trace, failing test, red CI run or unexpected behavior, BEFORE proposing or applying a fix |
| `ccm-work:task-cards` | Use after a spec exists, or to "break this down into tasks" / "split the spec into cards" |
| `ccm-work:task-execution` | Use when executing a list of defined tasks (/ccm-work:task cards, a plan's sequence) |
| `ccm-work:testing-best-practices` | Use when writing, fixing or reviewing tests in any stack |
| `ccm-work:track-orchestration` | Use when /ccm-work:run is invoked with --tracks[=N] |
| `ccm-work:ultra` | Use when a prompt or a /ccm-work:task run opens with Extreme Boost ("ultra-task") or boost + hands-off ("ultra-goal") |
| `ccm-work:ultra-deep-research` | Use when a question needs a deep, fact-checked answer with the latest data |
| `ccm-work:verification-panels` | Use when deciding whether agent findings can be trusted, verifying subagent output, planning a review fan-out, judging competing solutions, or when discovery may stop too early |
| `ccm-work:verify-teeth` | Use after coverage-check in the task-cards tail |
| `ccm-work:visual-decisions` | Use during requirement clarification when a choice is visual or structural |
| `ccm-work:where-we-stand` | Use when the user asks whether the work is done or what is left before merging |
| `ccm-work:work-verification` | Use before claiming work done, fixed, or that it works and the tests pass |

## Guides

These were skills of their own and now open from the skill beside them. Ask in plain words, or name the skill and what you want:
`/ccm-work:low-cognitive-load YAGNI audit of app/Services`.

| Guide | Opens from | For |
|---|---|---|
| build-vs-buy guide | `ccm-work:approach-deliberation` | A generic capability: auth, queues, search, CSV, payments, validation |
| pattern-selection guide | `ccm-work:approach-deliberation` | Weighing or naming a design pattern |
| rollout-planning guide | `ccm-work:approach-deliberation` | Shipping a user-facing or data-touching change in stages |
| solid-principles guide | `ccm-work:low-cognitive-load` | A SOLID audit of classes, interfaces or module boundaries |
| yagni-check guide | `ccm-work:low-cognitive-load` | Code or a design that looks premature or over-engineered |
| domain-modeling guide | `ccm-work:system-design` | Bounded contexts, aggregates, entities, domain events |
| review-exchange guide | `ccm-work:branch-completion` | Acting on review comments, or asking for a review |
| worktree-isolation guide | `ccm-work:branch-completion` | Work that needs its own worktree |
| tdd guide | `ccm-work:testing-best-practices` | Test-first work: red, green, refactor |

## Agents

| Name | What it does |
|---|---|
| `ccm-work:architecture-reviewer` | Use PROACTIVELY after structural, module, or API changes |
| `ccm-work:consultant` | Spawned by /ccm-work:consult |
| `ccm-work:context-scout` | Delegate when a /ccm-work:task interrogation starts in a large or unfamiliar codebase |
| `ccm-work:debugger` | Use PROACTIVELY when handed a bug, failing test, or unexpected behavior to investigate |
| `ccm-work:indexer` | Spawned by /ccm-work:brain index to scan the codebase and (re)build the brain map in .cc-artifacts/brain/ |
| `ccm-work:opinion-lens` | Spawned by approach-deliberation's blind panel, four in parallel |
| `ccm-work:researcher` | Use PROACTIVELY as one shard of an ultra-deep-research fan-out |
| `ccm-work:spec-adversary` | Spawned by the spec-redteam skill to attack a frozen /ccm-work:task spec for holes before it becomes cards |
| `ccm-work:task-executor` | Use PROACTIVELY when a review's fix-list or a defined task/card list needs APPLYING |
| `ccm-work:test-engineer` | Use PROACTIVELY to author tests |
| `ccm-work:transcript-miner` | Spawned by the /ccm-work:harvest fan-out, one miner per selected session or subagent transcript |
| `ccm-work:verifier` | Use PROACTIVELY in an ultra-deep-research run to adversarially refute one load-bearing claim |

## Hooks

41 hooks on 7 events, in `hooks/hooks.json`. Most only add a note. These can hold a tool call or a turn:

| What | When | Turn it off with |
|---|---|---|
| A new skip or only marker in a test file with no reason, or a write that removes every test | refused | `cc_protect_tests` |
| A commit, tag or PR text with a Claude trailer | refused | `CLAUDE_AI_TRAILER=allow` |
| A project write while `/ccm-work:brainstorm` is still settling the design | refused | ends with the brainstorm |
| A spec, card or card index that fails its lint | sent back | `cc_taskmaster_lint` |
| In an open program, a dispatch that would run on another model than its file names | refused | ends with the program |
| On a build or redesign request, a first question batch that asks only technical picks | once a session | `cc_intake` |
| A design, visual or copy subagent prompt with gaps | once a session | `cc_dispatch_lint` |
| A research agent's report that cites a page it never opened | twice an agent | none |
| `gh pr merge` while a check is pending or failing | asks | `cc_merge_checks` |
| Publishing a local mockup page as a remote artifact | asks | `cc_preview_guard` |
| A write to a project file before you have answered a question about the request, or said there is nothing to ask | refused | `cc_clarify_gate` |

## Options

Set one under `/config`, or with its environment variable, which wins. When an old plugin moved here, the options saved for the first one that moved are kept: set those of the others again.

| Option | Variable | Default | What it does |
|---|---|---|---|
| `cc_boost` | `CC_BOOST` | `on` | Boost hooks that raise model and effort when a prompt opens with an ultra- word: on or off. Here it covers these parts: taskmaster, task-runner. |
| `cc_brief_lint` | `CC_BRIEF_LINT` | `on` | Score a written file named *brief*.md or *brief*.txt against the brief template for outside tools and note its missing fields, once per session: on or off. |
| `cc_cardlint` | `CC_CARDLINT` | `on` | Say when a card set reaches execution without its author-time linters having run: on or off. |
| `cc_clarify_gate` | `CC_CLARIFY_GATE` | `block` | Refuse every project write until the user has answered a question about the request, or said there is nothing to ask: block or off. |
| `cc_dispatch_lint` | `CC_DISPATCH_LINT` | `on` | Check a design, visual or copy subagent prompt for the user's words, the audience, a reference, a checkable done-when and over-constraint; the first failing one in a session is sent back once, the next gets a note: on or off. |
| `cc_drift` | `CC_DRIFT` | `on` | Nudge when a turn touches files well beyond the request, outside a task-runner run: on or off. |
| `cc_intake` | `CC_INTAKE` | `on` | On a prompt to build or redesign a site, landing page, app or design system (a page, screen or dashboard only when redesigned or rebuilt, the home or marketing page, a whole one, or in a fresh folder or from scratch), name the taste-and-intent questions to ask first, and send back once a first question batch that asks only technical picks: on or off. |
| `cc_later` | `CC_LATER` | `on` | Remember a comment that puts work off until a tag, a date or a PR, and say at the session start when it is due: on or off. |
| `cc_merge_checks` | `CC_MERGE_CHECKS` | `on` | Ask before gh pr merge while the pull request's checks are pending or failing: on or off. |
| `cc_preview_guard` | `CC_PREVIEW_GUARD` | `on` | Ask before a page from the mockups folder is published as a remote artifact instead of served locally: on or off. |
| `cc_probe_guard` | `CC_PROBE_GUARD` | `on` | Note a git commit whose staged lines add a [DEBUG- probe tag: on or off. |
| `cc_protect_tests` | `CC_PROTECT_TESTS` | `on` | Refuse an edit that adds a skip or only marker to a test, or empties a test file: on or off. |
| `cc_relay` | `CC_RELAY` | `on` | Start the next milestone of a program in a cleared conversation without anyone typing, and go on with a hands-off milestone that stops half way: on or off. |
| `cc_remind` | `CC_REMIND` | `on` | Reminder hooks that add guidance to the session: on or off. Here it covers these parts: taskmaster, task-runner, approaches, debugging, testing. |
| `cc_skill_log` | `CC_SKILL_LOG` | `on` | Log each skill invocation to a machine-local ledger under ~/.claude/hindsight: on or off. |
| `cc_spawn_cap` | `CC_SPAWN_CAP` | `20` | Notify once a session's subagent dispatches pass this count, then at every doubling: a number or off. Inside a registered run the first notice comes at this count or 3 per card in the run's index, whichever is higher. |
| `cc_task_board` | `CC_TASK_BOARD` | `on` | The /task-board pane with milestones, cards and what waits on you, opened by itself when a run starts: on or off. |
| `cc_taskmaster_lint` | `CC_TASKMASTER_LINT` | `on` | Lint each card, index and spec written with Write or Edit, returning a FAIL as feedback: on or off. |
| `cc_test_shape` | `CC_TEST_SHAPE` | `on` | Name the blocks in a written test file that do not earn their place: on or off. |
| `orchestration_boost` | `ORCHESTRATION_BOOST` | `on` | The ultra-assess prompt boost that raises model and effort: on or off. |
| `taskmaster_boost` | `TASKMASTER_BOOST` | `on` | The ultra-task and ultra-goal prompt boosts that raise model and effort: on or off. |
| (variable only) | `CLAUDE_AI_TRAILER` | `unset` | `allow` lets a commit or PR carry a Claude trailer. |

## Evals

`evals/` holds paid test prompts for whoever maintains this plugin; nothing runs them by itself. The first command only checks, for free, that they load. The second runs each case with and without the plugin:

```bash
claude plugin eval ./plugins/ccm-work --max-cost-usd 0 --no-publish --trust-plugin
claude plugin eval ./plugins/ccm-work --ablation with-without --runs 5 --allow-tools Write Edit Bash --scaffold --no-publish --trust-plugin
```

`--allow-tools` grants the tools a case asks for; without it such a case measures nothing. `--scaffold` builds the folder a case works in; without it the case runs on the folder you are in. Results of earlier runs, where a case has any, are in the README or CHANGELOG of the older plugin it came from: `git show old-plugins:plugins/<name>/README.md`, or `CHANGELOG.md` in the same folder.
