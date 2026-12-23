# ccm-work

Plan, run and finish work: clarify a task, write a spec and task cards, run them with checks, debug, test, research, and finish the branch. Also runs whole products milestone by milestone.

Built by `scripts/build-ccm.py` from: taskmaster, task-runner, overseer, approaches, code-architecture, git-workflow, debugging, testing, brain, hindsight, ultra-deep-research. Edit those plugins, not this folder.

## Commands

| Name | What it does |
|---|---|
| `/ccm-work:brain` | Read and build the project brain codebase map |
| `/ccm-work:brainstorm` | Shape a fuzzy idea into an approved design doc, then hand off to the taskmaster pipeline |
| `/ccm-work:clean-gone` | Remove local branches whose upstream is [gone], worktrees first |
| `/ccm-work:coding-task` | Old name of /ccm-work:work |
| `/ccm-work:compare` | Compare 2-3 structurally different approaches to a task |
| `/ccm-work:coverage` | Verify a task-card set covers its spec's success criteria |
| `/ccm-work:debug` | Debug an error or symptom systematically |
| `/ccm-work:dry-run` | Dry-run parallelization plan |
| `/ccm-work:finish` | Finish a development branch |
| `/ccm-work:flake-hunt` | Hunt and CLASSIFY flaky tests |
| `/ccm-work:opinions` | Deliberate the change shape as a blind panel |
| `/ccm-work:plan` | Produce a file-level implementation plan before writing code |
| `/ccm-work:redteam` | Red-team a frozen taskmaster spec |
| `/ccm-work:research` | Run a deep, multi-source, fact-checked research pass |
| `/ccm-work:resume` | Resume the open overseer program in this session from its persisted state |
| `/ccm-work:run` | Execute a task list with scope lock, bounded verify-fix loops, and a full-suite completion gate |
| `/ccm-work:start` | Start an overseer program |
| `/ccm-work:status` | Print the overseer program board |
| `/ccm-work:task` | Grill a task to zero ambiguity, decide visuals with mockups, then emit a spec and single-prompt task cards |
| `/ccm-work:taskmaster` | Shorthand for /ccm-work:task |
| `/ccm-work:verify` | Verify completed work against success criteria with evidence |
| `/ccm-work:work` | Start any coding work here |

## Skills

| Name | What it does |
|---|---|
| `ccm-work:approach-deliberation` | Use before file-level planning of a non-trivial change |
| `ccm-work:behavioral-gate` | Use during run completion (and the tracks merged-branch final gate) |
| `ccm-work:branch-completion` | Use when implementation on a development branch is finished and the work needs a destination, when several branches or PRs should be combined into one PR, or when the next milestone is stacked on a branch not yet merged |
| `ccm-work:code-redteam` | Use during a boosted (ultra/goal) task-runner run only, when it produced code and the diff must be red-teamed before trust |
| `ccm-work:coding-entry` | Use before the first edit of ad-hoc coding work typed straight into a session |
| `ccm-work:consult` | Use when a session is stuck after repeated failed fix attempts, or before an irreversible action (destructive command, schema drop, force-push, history rewrite) |
| `ccm-work:coverage-check` | Use after task-cards splits a spec into cards |
| `ccm-work:delegation-contracts` | Use when spawning subagents, delegating via Task/Agent, writing an agent prompt, planning a fan-out, or reading a subagent report |
| `ccm-work:drift-review` | Use when work under a declared task is about to be called done (done, finished, wrap-up, scope creep, cut corners, drift) |
| `ccm-work:erd` | Use during a grill/brainstorm round only, when the requirement ledger touches persistent data (two-plus entities, a relation change, a schema shape to settle) |
| `ccm-work:experience-walkthrough` | Use after per-screen visual decisions in a taskmaster run only, when the clarified task spans a whole experience (multiple screens, states, or a cross-screen flow) |
| `ccm-work:grill` | Use when a task request is vague, large, or open to multiple interpretations |
| `ccm-work:harvest` | Use when /ccm-work:harvest runs or the user asks what keeps going wrong across PAST sessions |
| `ccm-work:low-cognitive-load` | Use when writing or reviewing for readability or simplicity |
| `ccm-work:overseer` | Use when /ccm-work:start or /ccm-work:resume runs, or a program is open under .cc-artifacts/overseer/ |
| `ccm-work:parallel-planning` | Use before executing any task list of three-plus tasks, or when asked to parallelize one |
| `ccm-work:plan-before-code` | Use before writing any non-trivial code, AFTER the approach shape is settled |
| `ccm-work:spec-redteam` | Use after grill writes a spec and before task-cards, when blast radius warrants |
| `ccm-work:system-design` | Use when shaping system-level structure, before or during implementation |
| `ccm-work:systematic-debugging` | Use when asked to debug, or facing a bug, crash, stack trace, failing test, red CI run or unexpected behavior, BEFORE proposing or applying a fix |
| `ccm-work:task-cards` | Use after a spec exists, or to "break this down into tasks" / "split the spec into cards" |
| `ccm-work:task-execution` | Use when executing a list of defined tasks (taskmaster cards, a plan's sequence) |
| `ccm-work:testing-best-practices` | Use when writing or reviewing tests in any stack |
| `ccm-work:track-orchestration` | Use when /ccm-work:run is invoked with --tracks[=N] |
| `ccm-work:ultra` | Use when a taskmaster run EXPLICITLY asks for Extreme Boost ("ultra-task") or boost + hands-off ("ultra-goal") |
| `ccm-work:ultra-deep-research` | Use when a question needs a deep, fact-checked answer with the latest data |
| `ccm-work:verification-panels` | Use when deciding whether agent findings can be trusted, verifying subagent output, planning a review fan-out, judging competing solutions, or when discovery may stop too early |
| `ccm-work:verify-teeth` | Use after coverage-check in the task-cards tail |
| `ccm-work:visual-decisions` | Use during requirement clarification when a choice is visual or structural |
| `ccm-work:where-we-stand` | Use when the user asks whether the work is done or what is left before merging |
| `ccm-work:work-verification` | Use before claiming work done, fixed, or that it works and the tests pass |

## Agents

| Name | What it does |
|---|---|
| `ccm-work:architecture-reviewer` | Use PROACTIVELY after structural, module, or API changes |
| `ccm-work:consultant` | Spawned by /ccm-work:consult |
| `ccm-work:context-scout` | Delegate when a taskmaster interrogation starts in a large or unfamiliar codebase |
| `ccm-work:debugger` | Use PROACTIVELY when handed a bug, failing test, or unexpected behavior to investigate |
| `ccm-work:indexer` | Spawned by /brain index to scan the codebase and (re)build the brain map in .cc-artifacts/brain/ |
| `ccm-work:opinion-lens` | Spawned by approach-deliberation's blind panel, four in parallel |
| `ccm-work:researcher` | Use PROACTIVELY as one shard of an ultra-deep-research fan-out |
| `ccm-work:spec-adversary` | Spawned by the spec-redteam skill to attack a frozen taskmaster spec for holes before it becomes cards |
| `ccm-work:task-executor` | Use PROACTIVELY when a review's fix-list or a defined task/card list needs APPLYING |
| `ccm-work:test-engineer` | Use PROACTIVELY to author tests |
| `ccm-work:transcript-miner` | Spawned by the /ccm-work:harvest fan-out, one miner per selected session or subagent transcript |
| `ccm-work:verifier` | Use PROACTIVELY in an ultra-deep-research run to adversarially refute one load-bearing claim |

## Hooks

37 hooks on 7 events, in `hooks/hooks.json`. Each can be turned off under `/config` or with the environment variable its option names.
