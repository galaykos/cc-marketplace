# Changelog

## 0.17.3 — 2026-12-24

- `skill-path.sh` prints, and `program.sh` accepts as a pin, a skill that a merged plugin ships as a guide. No change for the plugins here, which ship none. Standing: gate (`ccm-build-tests.sh`).

## 0.17.2 — 2026-12-22

- The capability map and scan no longer list command-guard, which was removed; the guard row names auto mode and permission deny rules. <!-- removed-ok -->

## 0.17.1 — 2026-12-22

- **Resume keeps evidence recorded at the branch tip** instead of repeating the whole acceptance walk. `program.sh accept` already refuses evidence from another commit. Standing: gate for the refusal; keeping it is agent-graded.
- The Direction prompt template passes its own `dispatch check`; its wrapped read-only line made the check refuse it. Standing: recorded.
- The printed headless `/goal` line carries `--permission-mode auto`; a `-p` run in the default mode is denied its edits. Standing: recorded.
- The fallback preamble leaves the full suite to the orchestrator. Plain wording instead of capitals and repeated rules. Standing: recorded.

## 0.17.0 — 2026-12-20

- **Every milestone keeps its walk as a test.** The brief template asks for the main path as a browser test in the project's own suite, failing with the feature broken, where Playwright or Pest's browser plugin is installed. Later milestones then re-run it with the suite. Accepted walks were thrown away: the protocol called a generated spec the last resort. Asked for such a test, plain Claude left one that passed 5 of 5 replays and caught all three planted breaks in 5 of 5 runs, for about $0.37. Standing: recorded — taskmaster turns the line into a criterion; no script checks the test exists.
- **A newcomer's pass at acceptance.** When a milestone changes how a user gets something done, one reader who knows only who the user is, what they want and the URL tries it in a browser and says where someone new gets stuck. In the same kind of check plain Claude named 5 or 6 of 6 planted traps in 5 of 5 runs, for about $0.50. Standing: agent-graded. Neither step has been run inside a live program yet.

## 0.16.0 — 2026-12-19

- **The browser tester template passes the gate it is sent through.** `dispatch-prompts.md`'s acceptance-walk template had no `MODEL:`, `RETURN`, read-only line or skill path, so `program.sh dispatch check --kind reader` refused it as written (four misses). It now carries all four, walks the path by keyboard and again with reduced motion emulated, returns one line per acceptance line and width, and names an agent type that holds browser tools. Screenshots stay where the browser tool saves them until the overseer moves them into the evidence folder, as `acceptance.md` step 7 says. Standing: gate — `program.test.sh` feeds the template, with only its model and skill path filled in, to `dispatch check`; the old template fails it.
- **Every step can be carried out, headless included.** `/overseer:start` opens the record with `program.sh init --goal --slug` before Discover, which writes into it (no prompt named the call or its two required flags, and `--hands-off` was passed to an init the next step would have repeated). With no goal and no one to ask, it prints its usage and stops. `/overseer:resume` points at `references/state.md` § Resume, branches a `queued` milestone before briefing it, and with no one to ask leaves a parked milestone parked and takes the next. `MODEL: inherit` means passing no `model:` to the Agent call, which has no `inherit` value. A worker prompt with no task-runner preamble to paste names the nine numbered clauses `dispatch check` counts instead. The capability map names taskmaster's `experience-walkthrough` skill. Standing: recorded.
- **A write under `.claude/` is described as the host handles it.** `state.md` said Claude Code refuses it, while `worktree.md` puts milestone worktrees under `.claude/worktrees/`. The host protects `.claude/` (a Write prompts in default and acceptEdits mode, goes to the classifier in auto mode, is denied under `dontAsk`) and exempts `.claude/worktrees/`: on Claude Code 2.1.353 under `dontAsk`, Write and Edit inside a worktree there and `git worktree add .claude/worktrees/<name>` ran, and a Write to `.claude/notes/` was denied. Both pages say so now, and the worktree location stays. The capability map's install offer names `/stack-scan:suggest --full` as a command the user types, since stack-scan 0.21.10 keeps the model from starting it. Standing: recorded.
- **Three prompt slips fixed after review.** The model-per-seat rule said to leave out `model:` when the agent's frontmatter "pins it", and its own example (`task-executor` pins `inherit`) read as that exemption; it now says "pins that same model", so any other seat value is passed. The capability map's understand row listed `/stack-scan:suggest`, which the model cannot start since stack-scan 0.21.10; it names the `plugin-scout` skill. The browser tester template names a skill for a project without ui-ux, this plugin's own `SKILL.md` with its `acceptance.md` keyboard and motion rows, so `dispatch check` has an existing path to accept, and gives the `browser_run_code_unsafe` fallback for a Playwright MCP without `browser_emulate_media`. Standing: recorded; `program.test.sh` still feeds the template to `dispatch check --kind reader`.

## 0.15.8 — 2026-12-18

- `kinds.tsv` and the capability map name craft-layer's `motion-tiers` and api-design's `api-design` skill where they named skills folded into references on 2026-12-18 (`interaction-fx`, `graphql-grpc`).

## 0.15.7 — 2026-12-14

- **A resumed session reads `charter.md` and `decisions.md` before its first brief.** `program.sh resume` prints only the last decision, so a promise amended in an earlier session, or an instruction the user gave mid-program, could miss the next brief. A standing instruction from the user is now a `decision add` row, and the brief template carries an "Amended since the charter" line. Standing: recorded — nothing checks the read or the row.

## 0.15.6 — 2026-12-10

- `range-verify.md`: `/task-runner:run` (0.69.0) writes `Verify: range` on every serial run (not `--tracks`) started without `--per-card` or `--crew`, not only on a run of 8 or more cards. Docs only.

## 0.15.5 — 2026-12-10

- **`program.sh dispatch check` reads the newer of two card indexes written in one second.** Under bash before 5 (macOS `/bin/bash`), whose `-nt` reads whole seconds, the index `find` listed first was read, so the rigour WARN could speak of the older one's boost marker. Standing: gate — `program.test.sh`, red on 0.15.4 under bash 3.2.
- `model-gate.sh`'s header names the exception to failing open: an agent type whose frontmatter default cannot be read denies a call that passes no model, unless the line says `MODEL: inherit`. Comment only; no behaviour changed. Standing: recorded.

## 0.15.4 — 2026-12-10

- `range-verify.md` says when `/task-runner:run` writes `Verify: range` itself: on a run of 8 or more cards, when the user picks range review or, under `Goal:`, without asking. It read as if any `Goal:` run got the line. Docs only.

## 0.15.3 — 2026-12-09

- **An assumed decision says what it rests on.** `program.sh decision add --assumed` takes `--evidence measured|inferred|guess` and writes the tier at the head of the rationale; left unset it writes `guess`, so a reading nobody checked says so in `decisions.md`. Rows without `--assumed` are unchanged unless `--evidence` is given, and any other tier exits 2. Why: DeadInternetStudios/100x-engineer-skill's decision log stores an empty evidence column as "guess, no evidence yet" and states measured things as facts only. Standing: gate for the format (`program.test.sh`, 4 new checks, 460 pass); whether the tier is true is the model's word.

## 0.15.2 — 2026-12-08

- **`model-gate.sh`'s header no longer says it fails open on any error.** A bash that cannot parse the script exits 2, and the host reads exit 2 from a PreToolUse hook as a block. That is how 0.14.0 to 0.15.0 refused every Agent and Task call on macOS. The header now says it fails open on a run-time error or a kill, and that a parse failure blocks the call. Comment only; no behaviour changed. Standing: recorded.
- The 0.15.1 entry no longer reads as if CI ran `model-gate.test.sh` under bash 3.2. It passed once there.

## 0.15.1 — 2026-12-07

- **`model-gate.sh` parses under macOS's `/bin/bash` (bash 3.2).** Its agent-file lookup ran a `case` inside `$(…)` with arms written `*:*)` and `*)`. bash 3.2 closes a `$(…)` at the first such `)`, so the hook never parsed: it exited 2 with `syntax error near unexpected token ';;'` on stderr before reading its payload. The hook runs on PreToolUse for `Agent|Task`, and the host reads exit 2 there as a block. So on macOS, from 0.14.0, every Agent and Task call was refused with that error as the tool's error, in every project, whether or not a program was open. Linux, whose `/bin/bash` is 4 or later, was not affected. The arms now read `(*:*)` and `(*)`; nothing else changed. Reproduced with bash 3.2.57 in the `bash:3.2` image, not on a macOS host. Standing: gate — the repo's CI step "bash 3.2 parse check" runs `bash -n` under bash 3.2 on every tracked `.sh`; `model-gate.test.sh` (19 cases) passed once under bash 3.2.57 in the `bash:3.2` image on 2026-12-07 (recorded; CI runs it under bash 5).

## 0.15.0 — 2026-12-07

- **A milestone's card index is found by its `Milestone: <id>` line.** `dispatch check --milestone` (the pipeline-skipped WARN and the rigour WARN) took the newest index whose path or first five lines held the id as a word, so an index with an upgraded statement above its markers was missed and an index of another milestone whose path held the id was taken. It now takes an index whose `Milestone: <id>` line above its first table names the milestone; an index with no such line is matched as before. The brief template carries `Milestone: <id>` beside `Verify: range`, and `dispatch check --kind brief` WARNs without it. Resume (`state.md`) reads the same line. Standing: gate — `program.test.sh` (7 cases, 5 failing on 0.14.1).
- **The boost marker is read by taskmaster's grammar.** `Ultra:`/`Goal:` count only above the index's first table, exact from their first character, as candor reads them; `head -40` and `Goal:true` with no space are gone. Standing: gate — `program.test.sh`; taskmaster's `index-grammar.test.sh` checks overseer and candor read one index alike.
- **The range procedure is task-runner's (the user's pick).** `range-verify.md` keeps overseer's part — every brief carries `Verify: range`, the brief gate, the receipt reuse — and points at task-runner's `task-execution/references/range-verification.md` for the per-card and close steps instead of restating them. It no longer says "a plain run never has the line": `/task-runner:run` writes it after its range question. Docs only.
- **Docs.** `dispatch-prompts.md`: add `Tracks: true` to a brief to run its milestones as tracks, hands-off included, instead of stopping taskmaster's handoff at "Stop here".

## 0.14.1 — 2026-11-23

- **The reviewer seat reads a patch file.** The orchestrator writes `git -C <root> diff <base>...<branch>` to a `.patch` beside the dispatch and names it; a read-only reviewer has no shell to run git. Worker briefs list browser-only DONE WHEN lines as untested for the acceptance walk. Standing: recorded.

## 0.14.0 — 2026-11-21

Fixes from the thinking-disciplines follow-up review, each re-verified in the code first.

- **New PreToolUse hook `hooks/model-gate.sh`: an Agent call runs the model its dispatch's `MODEL:` line names.** `dispatch check` read only the file, so the "the Agent call passes the same `model:`" rule had no check, and `task-runner:task-executor` (`model: inherit`) given no `model:` ran on the session model, as in simulation 3. While a program is open the hook denies a mismatch, counting the agent's frontmatter default when no `model:` is passed. A prompt with no line-start `MODEL:` is untouched. New `lane.tsv` row. Standing: gate (`scripts/__tests__/model-gate.test.sh`, 19 cases). Not tested: an Agent call inside a Code Mode REPL.
- **`accept` ties evidence to the milestone branch's tip, on every route.** On the taskmaster route the only gated file is the brief, so the stale-evidence check never ran and a walk recorded before the run's last commit was accepted. `evidence add` now stores the branch sha. `accept` refuses a required kind whose newest row carries another sha, including rows from before 0.14.0, which carry none. A branch that does not resolve is a WARN. Edits left uncommitted after the walk are not seen. Standing: gate.
- **`program.json` changes only through `program.sh`.** Each write records the state's checksum in `program.json.sum`. The next write, `accept`, `close` or `dispatch check` refuses a state changed outside the script (exit 2), and `status`/`next` WARN. `program.sh reseal --reason "<why>"` records a deliberate edit in `decisions.md`. A program without the file is sealed by its first write. A checksum forged with the state passes. Standing: gate.
- **The fix cap counts a fix worker whatever its file is called.** Any worker gated after the milestone's first evidence row, `accepting` status or gated reviewer counts, unless the same unchanged file was gated before. Parking after the refusal is now labelled agent-graded. Standing: gate on the count.
- **`evidence add` with no session id WARNs that the read gate is inactive.** It had been silent since 0.4.0, against its own comment and four docs. The harness case that asserted the silence now asserts the WARN.
- Docs: the `Verify: range` row names its two standings (`dispatch check --kind brief`, gate when run; candor's clause 4, gate when candor is installed). The token budget's fail-open WARN is stated in `start.md` and `dispatch-prompts.md`. `acceptance.md` names `browser_emulate_media` first for reduced motion. The README counts four eval cases, two measured once per arm. The README lists task-runner once. `program.sh`'s foreign-session usage line sits under `init`. The `milestone-verify` grader passes a brief the response adds `Verify: range` to. Harness `program.test.sh` 449 (+37).

## 0.13.0 — 2026-11-16

- **The program status line is gone; overseer ships no mod.** `hooks/status-line.ts`, `status-core.ts`, `cc-kit.ts`, `tests/status-line.test.ts`, `scripts/__tests__/status-core.test.sh`, the `modules` entry and the `cc_overseer_status` / `CC_OVERSEER_STATUS` option were removed. Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`, CLI 2.1.323+) refuses to start while an installed mod checks tool calls, and the line hooked every writing call to refresh. `/overseer:status`, `program.sh resume` and the SessionStart line still name the next milestone.

## 0.12.1 — 2026-11-14

- `dispatch-prompts.md` sends two-plus track-eligible milestones to `/task-runner:run --tracks`, as the skill body says (it said parallel groups), and says to run it yourself, since taskmaster's handoff never adds the flag. It lists all four triggers of taskmaster's spec red-team. The capability map names `approaches` `opinions`, not the removed `size` command.

## 0.12.0 — 2026-11-14

- **Program state moved from `.claude/overseer/` to `.cc-artifacts/overseer/`.** Claude Code refuses a Write into `.claude/` as a sensitive path, and that is where the skill told the model to write the charter, briefs and dispatch files. `.cc-artifacts/` is the one folder a project gitignores for what plugins write during development. `program.sh`, `hooks/track-read.sh` (`.reads`), `hooks/announce.sh`, the status line, the skill, its references, the commands, `lane.tsv` and the four eval scaffolds name the new directory. The inventory step names the brain map instead of `brain/INDEX.md`, which moved too (brain 0.5.0).
- **An open program from an earlier version keeps working.** While `.cc-artifacts/overseer/` does not exist, the SessionStart line and the status line read `.claude/overseer/`. The first `program.sh` call copies that whole directory over once and never touches the original; from then on only the new directory counts, so a closed program never brings the stale copy back. `close` rewrites evidence rows recorded before the copy to the archived files too. A Read made before that first call is not ledgered. Standing: gate — `scripts/__tests__/program.test.sh` (403 cases, 19 new: the copy, writes landing only in the copy, the original byte-for-byte unchanged, nothing announced from the old directory after close, archived paths) and `tests/status-line.test.ts` (16 tests, 2 new).
- **Task indexes count from `.cc-artifacts/taskmaster/tasks/` and the older `taskmaster-docs/tasks/`** for the size-routing WARN, and the Resume step names both. `close` prunes other plugins' `.cc-artifacts/` scratch dirs from the archive as well as `.claude/` ones. Standing: gate (`program.test.sh`).
- **The shared mod kit reads plugin state from `.cc-artifacts/` first.** `hooks/cc-kit.ts` `phaseFile`, `liveSentinel` and `activeRun` read `.cc-artifacts/cc-phase/<session>.json` and `.cc-artifacts/task-runner/active-run.json`, falling back to the `.claude/` paths and never writing there. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.11.2 — 2026-11-13

Three bugs found by the 2026-11-13 necessity review (`rationale/overseer-necessity-review-2026-11-13.md`, marketplace repository), each reproduced first.

- **`close` moves the program's `decisions.md`, `suggestions.md`, `charter.md`, `discovery.md` and `capabilities.tsv` into the archive instead of copying them.** Left in place, the closed program's ASSUMED row let the next `--hands-off` program pass `accept`'s "at least one ASSUMED decision" gate without asking or assuming anything itself. `resume` also showed the old program's last decision and suggestion count. The harness had worked around this by deleting `decisions.md` before its hands-off case; it no longer does, so that case now fails on 0.11.1. Standing: gate (`scripts/__tests__/program.test.sh`).
- **`capability-scan.sh` lists `devops` and `ui-libraries` in the build phase.** `accept` trusts the scan for which plugins are installed, and the scan never listed devops, so an `infra` milestone was never held to a devops skill pin. Its WARN also said devops was not installed when it was. A new harness case checks that the scan lists every plugin `kinds.tsv` names. Standing: gate.
- **`status-core.test.sh` names the node version it needs.** On node below 22.18 it now fails with "needs node 22.18+" instead of `ERR_UNKNOWN_FILE_EXTENSION`. CI runs node 24 and is unaffected.
- **`hooks/status-core.ts` checks the found milestone for `undefined` before reading it.** Claude Code 2.1.323's `plugin validate --strict` failed the plugin with TS2339 on `ms[i]`. The CI pin, 2.1.300, did not. Behaviour is unchanged (`status-core.test.sh` 14/14, `claude plugin test` pass).

## 0.11.1 — 2026-11-12

- **The shared mod kit reads only this session's phase sentinel.** `hooks/cc-kit.ts` `liveSentinel` reads `.claude/cc-phase/<session>.json` (taskmaster 0.56.0) through the new `phaseFile`. A sentinel naming no session, or another session's, no longer counts. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.11.0 — 2026-11-11

- **`/overseer:start` checks the size of the ask before it opens a program.** One feature, one screen, one bug or one refactor fits one spec: the command says why in one line and asks whether to hand it to `/taskmaster:task` (recommended) or run it as a program anyway. Headless or `--hands-off` it does not start; it prints `/taskmaster:task goal-lean <ask>` and `/overseer:start <ask> --program` and stops. `--program` skips the check. Until now nothing turned a single task away once the command was typed, so it got a discovery pass, a roadmap and a branch and acceptance walk per slice; one program took 1 h 42 m to reach its first card (`rationale/session-retro-2026-11-05.md` § 1). Standing: agent-graded; not yet run on a real ask.

## 0.10.0 — 2026-11-11

A program kept finding things to fix: any confirmed finding bought a fix cycle, each fix voided the whole acceptance walk, and "three cycles, then park" was prose that restarted in every phase.

- **Only a reproduced critical/high finding or a failed acceptance line buys a fix.** Anything lower, anything that also shows on the base branch, and a miss on a screen the milestone did not touch becomes a `program.sh suggestion add` row. The reviewer template now returns `BLOCKING` (max 10) and `LATER` (max 5) instead of up to 30 findings, and reviews only lines the diff changed. `console-clean` means no error the milestone introduced. Standing: agent-graded.
- **A milestone buys three fix dispatches, and `dispatch check` counts them.** Every follow-up and every worker file named `*fix*` counts, across review and acceptance. The fourth is refused (exit 2) with the instruction to park; `--over-cap "<why>"` passes it and writes the reason to `decisions.md`. Not counted: a fix sent under another name, and cycles inside a taskmaster run.
- **Acceptance triages once, before recording.** Protocol step 6 is new: finish the walk, the charter check, the product look and the console read, sort every finding in one pass, send all fixes as one dispatch, then walk again as a regression pass. The product look moved from the accept step to step 4, so it no longer runs after the evidence is recorded.
- **A gated brief carries the skill pins on the taskmaster route.** `dispatch check <brief> --kind brief` checks the `Verify: range` line, `## Acceptance`, `## Scope` and an existing skill path, and records the brief in `dispatch/.gated`. `accept` counts its pins and no longer warns about a missing reviewer when a gated brief exists. Until now an M+ milestone had no prompt of the overseer's own, so `accept` could only be satisfied by dispatching reviewers, and each returned findings.
- **Rigour signal 4 needs a reproduced critical/high that bought a fix dispatch**, not any major in the previous milestone's findings; a milestone that needed none resets it.
- **`init --hands-off` without `--budget-tokens` prints a WARN.** It still starts.

Not changed: every fix still makes all required evidence rows stale. The code did change, so the walk is repeated; the cap and the single batched dispatch bound how often.

## 0.9.0 — 2026-11-07

- **A token budget that `dispatch check` enforces.** `program.sh init --budget-tokens <n>` and `program.sh budget --tokens <n>|off` set `budget_tokens` in `program.json`. Once this session has spent that many tokens since the program began, `dispatch check` refuses every dispatch (exit 2). The refusal says to write what the milestone did not buy to `decisions.md` and ask the user to raise the budget (hands-off: park the milestone). `status` prints the budget. Spend comes from the shared process-cost block, which reads this session's transcripts only, so a fresh session counts from zero, and an unreadable spend WARNs instead of blocking. `/overseer:start` accepts `--budget-tokens <n>`. Standing: gate; 11 new cases in `scripts/__tests__/program.test.sh`.
- **`--hands-off` prints a `/goal` line that keeps the program going.** Before m1, `/overseer:start` prints `/goal <program.sh> next prints none …, or stop after <N> turns` for the user to run. The host's `/goal` evaluator starts another turn until `next` prints none, so a hands-off program no longer stops after m1 with nobody at the keyboard. A command cannot set a goal itself. Standing: recorded.

## 0.8.0 — 2026-11-05

- **Verification is per milestone, not per card.** Every brief now carries a `Verify: range` line; taskmaster copies it into the card index and task-runner then skips the per-card reviewer pass and negative control, and at close runs the range review, one red-team round with the does-the-test-have-teeth lens and the suite once by receipt. The Review step no longer repeats the range review or the teeth lens; accept's "suite first" reuses a fresh receipt for every command in the verify set, not only a one-command set. Why: one unchanged tree was verified six to seven times per milestone, and per-card reviews took 30-50 % of each card's time while passing cards the range review found critical (`rationale/session-retro-2026-11-05.md` § 1). Standing: candor's clause 4 reads the marker (**gate**); writing it and reusing receipts are **agent-graded**. Eval: `evals/milestone-verify`.
- **Rigour scores four signals, not six.** Novelty and volume are size, not risk: they rated every milestone of a 9-milestone game `adversarial`. The profile is now surface, numeric contract, blast radius and reviewer history (first milestone: 0); lean ≤ 1, standard 2, adversarial ≥ 3. `evals/hands-off-rigour` is updated to match.
- **The user's "start mN" covers execution.** The skill no longer re-asks "start execution now?" once the cards exist.
- **`dispatch check` accepts `MODEL: opus.`** The worker, direction and reviewer templates ended the `MODEL:` line with a period, so a prompt copied from them was refused as model `opus.` — once in the 10-26 retro session and again in the `overseer-test-1` live run. A trailing period is now dropped before the tier check, and the three templates no longer end that line with one. Pinned by two `scripts/__tests__/program.test.sh` cases (a misspelt `opu.` is still refused), red on the previous parser.
- **The `stack` skill group follows this project, not the machine.** `program.sh accept` treated a Laravel or web-dev skill anywhere in the plugin cache as installed, so a Unity milestone owed a stack pin it could never satisfy. Now laravel stands in for `stack` only when the root `composer.json` requires `laravel/framework`, web-dev only when the root has a `package.json`, and any plugin skill counts as installed only when the start-time scan (`capabilities.tsv`) lists the plugin for this project (the cache alone is the fallback with no scan, or one that read `unknown`). Residual: a stack app in a subdirectory now draws the uninstalled WARN instead of a refusal. Pinned by five new `scripts/__tests__/program.test.sh` cases, red on 0.7.5.

## 0.7.5 — 2026-10-29

- **`program.sh resume` says where a program stands in five plain lines.** Each line is at most 100 characters, read from `program.json`, `decisions.md` and `suggestions.md`: the goal and milestones done (parked ones counted when any); the milestone in progress, else the next one that can start, with its status in plain words and its branch; the next action that status calls for; the newest decision row; the count of suggestions and parked milestones and where they are. Long text is cut at a word. With no program it prints one line; a missing or invalid state file is named on the line that needed it; it writes nothing and exits 0. `/overseer:resume` runs it first and shows the lines before anything else. On demand only: the SessionStart hook is unchanged. Pinned by `scripts/__tests__/program.test.sh`.

## 0.7.4 — 2026-10-29

- **Accepting a milestone says what the process cost.** `dispatch check` now stores the gating time as a fourth field of each `dispatch/.gated` row (older rows without it still gate). `accept` computes one start, the earliest of the milestone's briefed and building times and those stored gating times, and uses it for the `actual:` minutes (until now: briefed or building only) and for a new line after it, `Process cost since <time>: <n> agents · <tokens> (main …, subagents …; <n>% cache reads) · <n> min`, read from this session's transcript and its agent transcripts (`subagents/agent-*.jsonl`, `subagents/workflows/*/agent-*.jsonl`). Every record counts by its own timestamp, once per message id across all files; agents are the agent transcripts holding a counted record. No prices. With no start or no readable transcript it prints `Process cost: unknown — <reason>`; accept's exit status is unchanged. Residuals: compaction writes no usage record; only the session that runs accept is read; the Workflow layout was read on a CLI 2.1.295 session only. Pinned by `scripts/__tests__/program.test.sh`. Standing: recorded — it reports and gates nothing.

## 0.7.3 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/capability-scan.sh`, `scripts/program.sh`, `scripts/skill-path.sh`: each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain. The usage text `scripts/program.sh`, `scripts/skill-path.sh` print on a missing or bad argument no longer carries the history prose; usage, flags and exit codes are unchanged.

## 0.7.2 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/announce.sh`, `hooks/track-read.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-overseer.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.7.1 — 2026-10-26

- **Acceptance can record a suite run that already passed instead of running it again.** `references/acceptance.md` Protocol step 1: only when the brief's verify set is one command and the milestone branch HEAD has a fresh receipt for exactly it (git-workflow's `scripts/receipt-fresh.sh --name suite --cmd "<it>"` or task-runner's `scripts/check-receipt.sh check --name suite --cmd "<it>"` prints `fresh:`) may the receipt's log file be the `tests` evidence; otherwise the verify set runs as before, one file with every tail. Standing: recorded — `program.sh accept` does not check where the `tests` file came from.

## 0.7.0 — 2026-10-25

- **The milestone line refreshes only after a main-loop `Bash`, `Write`, `Edit` or `MultiEdit` call.** A read-only call (`Read`, `Grep`, `Glob`) cannot change `program.json`, yet each one waited for a `git rev-parse`; now none does. An edit made outside the session shows at the next writing call. Gate: `tests/status-line.test.ts`, "leaves a read-only main-loop call to the next call that can write".
- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally.

## 0.6.4 — 2026-10-15

- **Scripts run by path take a quoted `${CLAUDE_PLUGIN_ROOT}`.** `/overseer:start`, `/overseer:resume`, `/overseer:status`, the overseer skill and its dispatch prompts ran `${CLAUDE_PLUGIN_ROOT}/scripts/program.sh`, `capability-scan.sh` and `skill-path.sh` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.6.3 — 2026-10-15

- The shared mod kit (`hooks/cc-kit.ts`) is synced to the copy that reads the branch with `git symbolic-ref -q HEAD`. This plugin does not call the changed function (`activeRun`), so nothing it does changes.

## 0.6.2 — 2026-10-09

- **The status line no longer refreshes on a subagent's tool calls.** Each refresh runs `git rev-parse`, so a subagent fan-out paid one git call per tool call for a line only the main loop's `program.sh` can move. The line now refreshes at session start and after each main-loop tool call. One new test.

## 0.6.1 — 2026-10-07

- `scripts/program.sh` no longer loses concurrent writes to `program.json`. Its state lock was a `mkdir` lock, and on hosts whose `mkdir` is uutils coreutils (Ubuntu 26.04's default) `mkdir` exits 0 even when it loses the race, so two writers held the lock at once. 20 concurrent `evidence add` calls all exited 0 but kept only 14-19 rows. The lock is now a file that bash itself creates exclusively (`set -C`), with no external binary in the race. Standing: gate, but only where `mkdir` is uutils. There, the harness's 20-concurrent-adds assertion fails against the old lock; on a GNU `mkdir` host the old lock held, so the assertion passes either way. The harness now also fails if a lock file of either kind is left behind.

## 0.6.0 — 2026-10-06

- **The next-milestone rule as a pure function, `hooks/status-core.ts`.** `nextMilestone` takes a parsed `program.json` and returns the milestone `program.sh`'s `NEXT_FILTER` selects: the first one that is neither done nor parked and whose every `depends` id is done. A parked dependency is never met. The result carries `k`, its 1-based position, and `n`, the milestone count. It returns null when no open milestone has every dependency done (one waiting on a parked milestone included) or the input is malformed. `overseerLine` renders `overseer  milestone <k>/<n>  <id> <title> (<status>)`. `scripts/__tests__/status-core.test.sh` reads `NEXT_FILTER` out of `program.sh` each time it runs and requires jq and the function to name the same milestone on every fixture. CI runs it in the plugin-harness step, so if the two drift apart the build fails.
- **A program status line, as a hooks module (Claude Code ≥ 2.1.291).** `hooks/status-line.ts`, listed under `modules` in `hooks/hooks.json` beside the classic hooks, pins `overseer  milestone <k>/<n>  <id> <title> (<status>)` under the prompt for the milestone `nextMilestone` names, and clears it when none is open (an open milestone waiting only on a parked one included), when `.claude/overseer/program.json` is gone or unreadable, or when the switch is off. It refreshes at session start and after every tool call, re-reading the file only when its modification time moved; each refresh runs one `git rev-parse` to find the repository root, so every tool call waits on it while the line is on. Off switch: `CC_OVERSEER_STATUS=off`, or the new `/config` option `cc_overseer_status`. With mods off, or on a CLI below 2.1.291, the classic hooks work as before. On CLI 2.1.287 with mods on, the module's `tool.call` hook still registers, and that CLI's bug (a plugin `tool.call` hook breaking Bash and file search in worktree subagents) applies even with the switch off: upgrade the CLI or turn mods off. `tests/status-line.test.ts` runs under `claude plugin test`; `hooks/cc-kit.ts` is a byte copy of the marketplace's shared mod kit.

## 0.5.6 — 2026-09-30

- Eval cases with an `llm` grader now declare `runs: 3` (was 1). Three runs are the fewest that can tell a regression from a flake, and the marketplace's eval load gate now fails a case with fewer.

## 0.5.5 — 2026-09-26

- `references/capability-map.md`: `board` (drag, reorder, kanban, calendar) now pins
  `craft-layer:information-design` plus `ui-ux:a11y-audit` instead of `interaction-fx` (cursor
  effects); a new "App surfaces" table maps console, CRM, AI, live, spatial, scheduling and
  product-on-the-front-door capabilities to the new `information-design` references. `kinds.tsv`'s
  `board` row requires `information-design` to match, and names `ui-libraries:component-libraries`
  after the ui-ux split. Standing: recorded (no gate reads the pins' fit).
- `references/product-judgment.md`: the two rules that contradicted craft-layer's app-craft floors now
  agree with them — no decorative table motion but one brief transition on a re-sort; undo for
  reversible actions, confirmation only for irreversible ones.

## 0.5.4 — 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

- `references/acceptance.md`'s list of other plugins' scratch directories names
  `.claude/code-review/`, the self-ignoring state dir code-review 0.23.0's review-debt nudge
  writes at the repo root — so an acceptance walk explains it instead of chasing it.

## 0.5.3 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** dispatch-prompts, acceptance, capability-map, worktree, the SKILL body and `/overseer:start` state their rules without the simulation-N attributions. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.5.2 — 2026-09-22

### Changed
- Dropped the three mentions of `/approaches:size` (the approaches plugin removed its estimation skill and that command the same day); the milestone scale is described on its own terms. <!-- removed-ok -->

## 0.5.1 — 2026-09-22

### Changed
- The Finish step's destination offer spells each option out instead of showing bare
  `merge / PR / keep`: what merging does, what opening a PR does, what keeping the
  branch means. Three sites carried the same unglossed triple — `skills/overseer/SKILL.md`,
  `references/capability-map.md`, `scripts/capability-scan.sh` — and a user reading a
  picker has no access to any of them.

## 0.5.0 — 2026-09-22

### Added
- **Headless evidence profile.** `kinds.tsv` takes an optional fourth column, `profile`
  (`ui`, the default for every existing row, or `headless`). `accept` resolves the
  required evidence from the milestone's kind: `ui` keeps the nine kinds; `headless`
  requires exactly `tests` plus the new file-kind `run-log` (captured command output,
  read-gated like every other file). New kinds `audit` (read-only review or research;
  `stack` only) and `library` (non-UI code: script, CLI, package). Before this, every
  milestone of a non-UI program ended `parked` — measured 2026-09-16 when overseer ran a
  program over this marketplace itself. Harness 251 → 279 assertions.
- `evals/*/case.yaml` carry `timeout_seconds: 900` (the 300 s default timed out 5 of 6
  runs on 2026-09-18).

## 0.4.9 — 2026-09-16

### Changed
- `/overseer:start`, `/overseer:resume` and `/overseer:status` carry
  `disable-model-invocation: true` (trend audit D1, `rationale/marketplace-trend-audit-2026-09-16.md`).
  Each is a pipeline entry the user starts by hand — start asks a clarifying round and
  writes state, resume re-enters recorded state, status reads the board — and nothing
  in this plugin loads one through the Skill tool; the `announce.sh` hook and the skill
  name `/overseer:resume` for the USER to type. The three descriptions leave the model's
  listing (measured on a skill, 2.1.237; on a command it rests on the host doc's "work the
  same way"); the typed commands run exactly as before.

## 0.4.8 — 2026-09-15

### Fixed
- `skills/overseer/SKILL.md`: the four-laws citation now says the path is **in the
  marketplace repository**, the form the other 17 citing skills already use. An
  installer of this plugin has no `.claude/skills/authoring-skills/SKILL.md` in their
  project, so the bare path read as a file they were missing.

### Changed
- `skills/overseer/SKILL.md`: three rows left the standing table because the same rule,
  with the same `(**gate**)` marker, is stated inline in the step that applies it —
  hands-off needs an ASSUMED row and a reason (Clarify), a dispatch's `MODEL:` must fit
  the tier (Prompts are the product), the session must be opened in the project
  (Discover 0). A fourth row keeps its standing and points at Deliver step 3 for the
  requirements instead of restating them. Body: 191 → 185 lines, 13,991 → 13,491 bytes;
  it had 9 bytes of headroom under the 14,000-byte gate, so the next word added anywhere
  would have failed the build. No rule was dropped, and the README's installer-facing
  table still lists every one.

## 0.4.7

### Changed
- **`shape`-phase capability map points at `ui-ux` instead of `design-studio`** <!-- removed-ok -->
  (`scripts/capability-scan.sh`, `references/capability-map.md`) — the plugin was
  retired on 2026-09-14 and the mockup escalation it named is now the real-component
  rung of `taskmaster:visual-decisions`. `dispatch check` resolves again on a machine without the old
  plugin installed. <!-- removed-ok -->

## 0.4.6 — 2026-09-14

- `references/capability-map.md`: the review row no longer names `ui-ux` review and the
  `laravel`/`web-dev` review commands, retired 2026-09-14 — the fan-in
  `/code-review:review` loads their skills, `ui-ux` keeps `audit`, `resilience` is one
  command behind `--concern`. The `capability-scan.sh` map row (plugin names only) was
  already right.

## 0.4.5 — 2026-09-14

- `scripts/capability-scan.sh`: the guard row no longer names `lean` (removed from the
  marketplace 2026-09-14) — 0.4.1 fixed the reference copy of the map and missed the
  script, so the scan kept suggesting `/plugin install lean`. Found by installing the
  branch into a fresh project; no gate reads a `.sh` for retired names, and `lean` is
  deliberately outside `pc_removed_refs` because it is also this plugin's rigour tier.

## 0.4.4 — 2026-09-14

- `lane.tsv`: the overseer skill yields to `candor:gate` where it yielded to
  `task-runner:completion-gate` — that hook is clause 4 of candor's Stop gate now.

## 0.4.3 — 2026-09-14

- `scripts/capability-scan.sh` and `references/capability-map.md`: the shape row
  lists design-studio in place of design-lab and theme-design, which were merged <!-- removed-ok -->
  into it. No behaviour change beyond the name.

## 0.4.2 — 2026-09-14

- `scripts/capability-scan.sh` and `references/capability-map.md`: the understand row
  no longer lists plugin-scout as a separate plugin — it merged into stack-scan, whose
  `/stack-scan:suggest` now carries the install offer. No behaviour change beyond the
  name.

## 0.4.1 — 2026-09-14

- `references/capability-map.md`: the guard row no longer lists `lean` (removed from
  the marketplace). No behaviour change.

## 0.4.0 — 2026-09-13

- **Read before you record.** A new PostToolUse hook, `hooks/track-read.sh`, ledgers every
  `Read` while a program is open (`.claude/overseer/.reads`: epoch, session, physical path;
  zero stdout). `evidence add --file X` now refuses a file no Read in this session touched
  since X last changed — a screenshot nobody opened proves nothing, and one re-captured
  after the look is unread again. The plugin's own "unenforceable — a file exists, not what
  it shows" row moves to **gate** for the looking; what it shows stays agent-graded. Lifted
  from the verify-gate in Anthropic's cwc-long-running-agents demo. Fail-open, said aloud:
  no session id (plain terminal) or no Read tracked for the session (hook not loaded) → a
  WARN and the row is recorded.
- First eval suite with a control arm (`evals/`, two `case.yaml`s with a scaffold that
  writes a real open program, so the skill's trigger is genuine): the hands-off rigour pick
  and the green-suite acceptance refusal. Measured 2026-09-13, one run per arm, haiku judge,
  `claude plugin eval plugins/overseer --scaffold --ablation with-without`: rigour pick
  with 1 / without 0 (delta +1; the skill fired); acceptance refusal with 1 / without 0
  (delta +1 — but the with-arm answered from the skill's DESCRIPTION, `Skill` called 0x,
  and offered to record "accepted without evidence" on request, which the body forbids).
  Two lessons the run bought: without a scaffold the skill never fired in the sandbox (no
  program on disk → answered from the catalog, delta 0), and a case that only asks for a
  judgment does not make the model load the body. One run each is a reading, not a
  statistic; the without arm is the control CLAUDE.md says no plugin had.
- Harness 251 (+15).

## 0.3.2 — 2026-09-13

Final post-merge review: a Fable branch review, a marketplace-wide conflict audit and a
web survey of comparable harnesses (`taskmaster-docs/overseer/final-review-2026-09-13-*`).

- **A follow-up is gated now.** `dispatch check --kind followup` exited before the
  `.gated` record, so no fix cycle ever moved the stale-evidence line that 0.3.0 claimed —
  the exact sim-4 case. It is recorded like a worker; `accept` refuses evidence older than
  it and prints `(N worker/follow-up)`.
- **A project path with a space can be accepted.** File lists were word-split and the pin
  regex stopped at a space, so a project under `…/my proj` could pin nothing and never
  accept. Lists are newline-safe; a lenient second pass reads a spaced path and the
  existence check drops any over-capture.
- **A reader/reviewer carries no preamble.** The gate demanded all nine worker clauses
  (implement, verify, run the full suite) verbatim inside a prompt that also had to say
  "you write no file"; the SKILL's own reviewer template failed it. Worker only now.
- The boost marker is read from the index's first 40 lines, not 12 (an upgraded-statement
  blockquote may sit above it).
- Conflicts with neighbours resolved: `--tracks` is for two-plus track-eligible milestones,
  not parallel groups (task-runner owns the flag); `worktree.md` now follows
  git-workflow's worktree-isolation (`.claude/worktrees/`, lockfile install, plain remove)
  and keeps only the Laravel/Vite additions; the `api` kind pins `graphql-grpc`, not
  `api-docs-first` (which disclaims own-API design); the size letters are declared a
  milestone scale, not `/approaches:size`'s card scale; <!-- removed-ok --> tier `opus` is stated as a cost cap
  overriding role-floors; lean drops the code red-team only (the spec red-team is
  taskmaster's gate); README no longer says `goal` alone for hands-off, or that `--model
  auto` is the only way any seat runs above opus.
- Harness 236 (+11). Neighbours: taskmaster 0.42.2 (ultra description no longer reads all
  three bare tokens as "no boost"), orchestration 0.16.10 (skill resolution via
  `claude plugin list --json`, not `find | sort -V`), code-architecture 0.13.18 (a whole
  product routes to `/overseer:start`, a crafted surface to craft).

## 0.3.1 — 2026-09-13

- **Hands-off no longer pays the boost by default.** taskmaster 0.42.1 adds `goal-lean`
  (autonomy without the boost, marker `Goal: true (boost=off)`, read by task-runner
  0.32.0). The rigour mapping for hands-off is now `goal-lean` for lean/standard and `goal`
  for adversarial; `dispatch check` reads `boost=off` as unboosted, points a boosted
  lean/standard hands-off index at `goal-lean`, and WARNs on an adversarial milestone whose
  index is `boost=off`. The 0.3.0 residual ("hands-off still pays") is closed for
  pipelines at those versions and stated for older ones. Harness 225 (+3).

## 0.3.0 — 2026-09-13

Simulation 4 (a home-loan landing page on the same Vite starter, headless, hands-off,
session and tier opus) was the first run to take the intended path end to end: taskmaster
briefed, task-runner executing, every dispatch gated, every seat at opus, zero app code
from the main thread, eleven evidence kinds from a real Chromium walk. It also stopped
after m1 of 3 and cost $76.60 / 125 min. A two-reviewer read of the plugin afterwards
(one Fable, one Opus, every finding re-verified by experiment) found the cost mispriced
and three "gate" rows that were not gates. This entry folds the unreleased 0.2.1.

- **The boost is priced right and bought per milestone.** 0.2.1 charged the per-card
  reviewers and the negative control to `goal`; they are task-runner's baseline, and the
  spec red-team runs on any standard run past three criteria or an ASSUMED row. What the
  `ultra`/`goal` marker adds is the code red-team, coverage loop-until-dry and tier
  escalation — 40 of simulation 4's 119 minutes, and where the real bugs came from. Each
  milestone now carries a **rigour profile** (`lean|standard|adversarial`) scored from six
  brief signals (`dispatch-prompts.md` § Rigour): `milestone add/set --rigour`, shown by
  `status`; `dispatch check --milestone` WARNs while unset, when a surface kind is lean,
  and when the card index's marker disagrees (boost on lean/standard; none on
  adversarial). Interactive: `/taskmaster:task ultra <brief>` is the boost without
  autonomy — the overseer never mentioned it before. Hands-off still pays the boost on
  every milestone (`goal` is both); the WARN names that residual instead of a wrong token.
- **Three gates are now gates.** `dispatch check` exit 0 records the file (checksum, kind)
  in `dispatch/.gated`; `accept` counts only gated, unchanged files, refuses a milestone
  with none, and a kind-group pin counts only by a path that exists (a hand-written
  `/nowhere/…/SKILL.md` closed an auth milestone before). The `stack` group is "installed"
  only when a project or laravel/web-dev skill really is (it always refused before). A
  worker never `MODEL: inherit`s, even under `--model auto` (the check read the tier and
  never the seat).
- **Evidence must postdate the last worker.** `accept` refuses a required row recorded
  before the newest gated worker/follow-up dispatch (the walk was of older code); WARNs
  when nine kinds share one file or no reviewer dispatch was gated. It prints `sized X ·
  actual: N dispatches · +A/−B lines · T min` so the next size guess has an anchor, and
  `milestone set --size --reason` corrects a wrong one (history keeps the row).
- **Preamble check reads every clause line**, whitespace-folded: clauses 2–9 span two to
  ten lines and only the first was compared. The canonical file is resolved through
  `skill-path.sh` (the enabled install), not `find | sort -V` across marketplaces.
- **The index-age check uses the milestone's registration time**, not the brief's mtime:
  amending the brief mid-milestone turned the boost WARN into a false "pipeline skipped".
- **Kinds:** new `form` (user-data forms: a11y + security groups — sim 4's m3 collected
  name/email/phone as `feature`, which required neither); retired
  `database:database-design` removed; <!-- removed-ok --> `integration` row added to the map's table.
- **The loop continues.** `start.md` step 5 and SKILL § Deliver 7: after Finish,
  `program.sh next` — hands-off delivers every runnable milestone; interactive asks once.
  `accept` prints the next runnable milestone and the rule at the decision point.
- **Installed is not reachable.** A project's first session registers `enabledPlugins`
  without loading them; Discover checks the scan against the session's own Skill list and
  reloads or restarts before any milestone exists.
- `usage` prints the whole header (dispatch check, close, log, suggestion were cut off);
  "no absolute path" is anchored (the string `and/or` satisfied it); `state.md` resume
  rule matches the index-must-name-the-milestone check; the direct-path reviewer template
  says what task-runner's richer form adds.
- Not done, with reasons in `dispatch-prompts.md` § Rigour: no cut to task-runner's
  reviewer routing or negative control (every card major in sim 4 came from the second or
  third reviewer; both are free); no budget input (the plugin has no cost channel); the
  brief-vs-spec drift check (three silent contradictions in sim 4) is agent-graded at
  Deliver 3, not scripted.
- Harness: 222 cases (+37).

## 0.2.0 — 2026-09-12

- **Model tier, chosen at start and persisted.** `/overseer:start "goal" [--model opus|auto]`
  → `program.sh init --model` (default `opus`), printed by `status`, honoured by `resume`.
  Every dispatch file carries a `MODEL:` line and `dispatch check` refuses one without it
  or above the tier: under `opus` no seat runs above opus; under `auto` judgment seats
  (direction, adversary, reviewer) may `inherit` the session model, workers stay at opus.
  Simulation 3 ran two thirds of its subagent turns on the session model because no
  dispatch said a model and every `inherit` agent followed the session. Stated residual:
  taskmaster's own seats follow the session model under `goal`; `claude --model opus`
  holds every seat.
- **Milestone size routes the pipeline.** `milestone add --size S|M|L|XL` (default `M`),
  shown by `status`. M and up are briefed to `/taskmaster:task goal`; only S may go to one
  direct worker, and `dispatch check --milestone` WARNs when a direct worker targets an M+
  milestone with no taskmaster card index newer than its brief. "The brief is so complete
  grill would ask nothing" is named as not a reason — all three simulations said it.
- SKILL: `--tracks` when the card index has parallel groups; no filesystem-wide scans in
  discovery (`find /` ran in simulation 3); "pipeline by exception" anti-pattern.
- README: a directory-marketplace symlink install is live, not a cache snapshot.
- Harness: 179 cases (tier refusal and default, size default and refusal, `MODEL:` missing /
  above tier / below tier / `inherit` under `auto`, size WARN on M with and without an
  index, none on S, none for a reader).

## 0.1.1 — 2026-09-12

- `scripts/skill-path.sh`: the CLI route took the first enabled install of a plugin across
  every project on the machine — `claude plugin list --json` is not cwd-scoped — so from a
  project holding taskmaster 0.41.9 it pinned another project's 0.41.7 (simulation 3 pinned
  ui-ux 0.20.3 against an installed 0.21.0). It now takes only a row whose `projectPath` is
  this project (`--project`, else the git toplevel, else the cwd) or a user-scope row; the
  harness drives the route through a fake `claude`.

## 0.1.0 — 2026-09-11

- New plugin: `/overseer:start`, `/overseer:resume`, `/overseer:status`; the `overseer`
  skill with references for state, capability map, product judgment, dispatch prompts and
  acceptance; `scripts/program.sh` (state machine with the seven-kind acceptance gate) and
  `scripts/capability-scan.sh` (installed plugins per phase across user/project/local scope);
  a SessionStart announcer hook; harness `scripts/__tests__/program.test.sh`.
- Hardened after the first simulation's review: nine required evidence kinds (`keyboard`,
  `motion` added), every required kind file-backed and re-checked at accept; `--hands-off`
  needs `--reason` and an ASSUMED decision before accept; `decision add --assumed
  --alternative`; `dispatch check` refuses a prompt with a reworded preamble, no scope lock,
  no verify or no existing skill path; `close` archives a finished program; parked counts as
  closed for `next`, the hook and `init`; state writes are locked and fail loudly (exit 5);
  detached HEAD defaults the base to `main`; the hook resolves the git toplevel from a
  subdirectory; the scan reports CI workflows against the base branch and no longer offers
  the official `playwright` plugin as a marketplace install.
- After the second simulation: `dispatch check --kind reader|reviewer` for read-only
  dispatches, WARNs for state files named without an absolute path and for a prompt that
  may start a dev server without stopping it; `scripts/skill-path.sh`; worker template gains
  STATE FILES, SIBLINGS and a DESIGN block, plus a direction template that sizes the engine
  before it writes a budget and carries the product vocabulary; acceptance adds the
  built-assets rule (kill dev servers, delete the hot file), the untracked-paths check,
  the product-truth check and the overseer's own look; `references/worktree.md`; the
  capability scan's CI branch parse works on BSD sed.
- After the review of simulation 2's record: `close` rewrites every evidence path in the
  archived `program.json` to the archive (the record used to point at 35 files that no longer
  existed there); `dispatch check --kind followup` for a second message to a live worker
  (two were sent ungated in simulation 2); the reference and state docs name both.
- Improvement plan 2, step 1: `kinds.tsv` routing table — `milestone add --kind`, `dispatch
  check --milestone` WARNs on unpinned groups and on a dense card, `accept` refuses while a
  group is unpinned (uninstalled groups WARN); `init` refuses a Claude session opened in
  another project unless `--foreign-session "<why>"` records it (both simulations ran that
  way unnoticed); the reviewer template states read-only and is saved as a dispatch.
- Improvement plan 2, step 1b: milestone `history` stamps and a wall-time column in
  `status`; `program.sh log` (timeline generated from the record); `suggestion add` and
  `suggestions.md` printed at close; `close` refuses divergent done branches without a done
  `integration` milestone (kinds.tsv row) or `--divergent-ok`; close prints installed
  plugins no dispatch pinned; brief carries "primitives to add first", worker template an
  OWNER line and a consumer check; product-judgment lists the starter's known defects;
  acceptance walks an integration milestone across features.
- After simulation 3 (first project-session run, headless): close prints suggestions without
  a stray pipe, counts `AGENT:` lines so an agent-only plugin is not reported as never used,
  and prunes other plugins' hook scratch dirs from the archive; `game` kind; the Vite starter's
  known defects; the keyboard-walk focus note in acceptance.
