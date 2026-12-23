# Changelog

All notable changes to the approaches plugin. Started at 0.7.0; earlier versions
have no entries rather than invented ones.

## 0.14.11 — 2026-12-22

- consult: the note on what watches a composed command names permission rules and auto mode, since command-guard was removed. <!-- removed-ok -->

## 0.14.10 — 2026-12-22

- `/advisor` is named as deprecated: it turns off starting in January 2027. Standing: recorded.
- The consult skill says which subagents cannot dispatch the consultant: those whose `tools:` leaves the Agent tool out. Standing: recorded.

## 0.14.9 — 2026-12-19

- **A headless run of `/approaches:compare`, `/approaches:opinions` or approach-deliberation ends at the pick.** With no one to answer, it prints the pick, the runner-up and the kill-trigger and stops before any plan or code, instead of waiting on a question. Inside a round taskmaster's grill or brainstorm runs, it hands the pick back as an ASSUMED row naming the runner-up and the kill-trigger, and that pipeline continues, as its headless path does for every question. `CC_AUTOPROCEED` is now checked with `printenv`; it was named but never read. `/approaches:compare` asks its one question once; the skill's approval and the command's hand-off were two. Standing: recorded.
- **`/approaches:opinions` reads `references/blind-panel.md` before the first dispatch.** It said the file was already in context once the skill loaded. It is not, so the panel could run without its roster and dispatch contract. Standing: recorded.
- **Each opinion-lens take ends in a file-level sketch.** The synthesis sets aside a take that names no file it read, and the lens was never asked to name one. Standing: agent-graded; the synthesis reads it, no script does.
- **The double-run marker's exits are stated.** `mark-deliberated.sh` refuses anything but a lowercase kebab-case slug with exit 3; the skill now says so, so a refused slug is not read as "not decided yet". No jq, no project root or an unwritable marker directory now exit 4, not 3, so the skill no longer has you fix a slug that is fine: it says the guard is off and deliberates. Standing: gate for the script (`mark-deliberated.test.sh`, a no-jq case), recorded for the skill text.
- **`/approaches:consult` run inside a subagent hands the brief back** to its caller instead of printing "no advice returned". The brief is written to `.cc-artifacts/approaches/consult-brief-<n>.txt` beside the history file, and the dispatch names `approaches:consultant`. Standing: recorded.
- **`/approaches:rollout` prints the whole plan**: the flag and its removal date, the compatibility window, the migration steps, then the stage table with bake time and who advances each stage. A change that needs no rollout plan gets one line. **`/approaches:pattern`** asks for the problem when run with nothing. Standing: recorded.
- Smaller fixes: pattern-selection's Template Method idiom calls its injected step; `strategies.md` drops its copy of the skill's worked example; build-vs-buy points "spike it" at `strategies.md`, gives a recorded verdict a revisit trigger and names `/security:review`; rollout-planning names the database plugin's skills as database:sql-best-practices and database:mariadb-best-practices, which `scripts/validate.sh`'s handoff check resolves; `lane.tsv`'s comment no longer says no co-fire blessing exists for the two commands it blesses. Standing: recorded.
- **Text you type after the Create PR button gets the build-vs-buy reminder.** The button's prompt opens with the app's own steps, the reminder read only its first 400 characters, and the whole prompt passed as a ship request, so "also implement a rate limiter for our billing api" typed after it drew nothing. What follows `</create-pr-command>` is now judged on its own; the button alone still reads as a ship request. Standing: gate — `scripts/smoke/hook-guard-tests.sh`, the approaches Create PR cases, which now also hold 0.14.8's entry.
- **The consult skill and the README date `/advisor` correctly.** They said it was "extended in 2.1.300" (0.11.3); 2.1.300 only brought it to Claude Platform on AWS, and it was there by 2.1.117. Standing: recorded.
- **Lane rows for /approaches:compare, /approaches:opinions, /approaches:pattern, /approaches:rollout, pattern-selection and rollout-planning.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.14.8 — 2026-12-18

- The Create PR button's prompt counts as a ship request in the reminder's ship test. Standing: gate — `scripts/smoke/hook-guard-tests.sh`.

## 0.14.7 — 2026-12-10

- **The reminder stays quiet on more edits of Claude Code's own hooks.** A prompt to change a `Stop`, `SubagentStop`, `SubagentStart`, `PreCompact`, `Notification` or `PermissionRequest` hook, a plugin hook, or a hook under `claude-code` or `.claude/hooks` drew it, and so did one naming `hooks.json` past 400 characters of backticked text. A plain "stop" or "notification" beside a React hook is still work, and it speaks. Standing: gate — `scripts/smoke/hook-guard-tests.sh`. `/approaches:consult`'s reminder reads the same words.

## 0.14.6 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_REMIND` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.14.5 — 2026-12-06

- **The approaches reminder speaks on prompts that touch a React hook, a DB trigger, a Vite plugin or a reminder job.** Example prompts that now get it: "write a login hook" and "write a cache trigger". It skipped any prompt where `plugin`, `hook`, `reminder` or `trigger` followed fix, update, write and the like, taking it for a prompt about Claude Code's own machinery. Those four nouns now silence it only with a Claude Code word in the prompt. A word beside it means Claude Code: `claude code`, `reminder hook`, `.claude-plugin`, `plugin.json`, `/plugin`, `marketplace`, `hooks.json`, `.claude/settings`, or one of the event names `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `SessionStart`, `SessionEnd` in exactly that case. The word is read in the same text as the verb: pastes and fenced blocks removed, the first 400 characters, backticked words kept. The reminder still fires only on this plugin's own trigger words. A prompt such as "uninstall the puppeteer plugin" with no such word now gets it. Standing: gate (`scripts/smoke/hook-guard-tests.sh`).

## 0.14.4 — 2026-11-23

- **The consult brief gives absolute paths and a history file.** Field 4 lists absolute paths; for a stuck debug, `git log -p -3` for those paths goes to `.cc-artifacts/approaches/consult-history-<n>.txt`, named in the brief and kept out of brief-lint's scan. The consultant has no shell and could not read history before. Standing: recorded.
- **The blind panel cites only delegation-contracts' prompt and return sections.** Its evidence section tells an agent to run verify commands, which the Read/Grep/Glob lenses cannot. Standing: recorded.

## 0.14.3 — 2026-11-21

- The plugin description no longer calls `/approaches:consult` a "stronger-model" opinion: it runs at or above the session tier, so from an opus or fable session it is the same model.
- **Blind-panel synthesis weighs grounding, not count.** `references/blind-panel.md` step 1: blind dispatch removes anchoring, not shared errors. Four lenses on one model family are not four independent confirmations. One NLI preprint measured nine judges from seven families at about two effective votes (arXiv 2605.29800), and errors correlate across providers (Kim et al., ICML 2025). A lens citing a repo fact the others missed outweighs a 3–1 majority, and alignment is reported as a count of grounded takes, never as consensus. Standing: agent-graded.
- **Consult says what the consultant is.** It runs at or above the session tier: the same model from an opus or fable session, so its independence is the blind brief and a fresh context, not a stronger model (SKILL, README, `lane.tsv`). The consultant checks claims the code can settle and takes quoted runtime output as given, since it can run nothing. `brief-lint.sh` running before dispatch is labelled recorded, and the nudge is said to see the user's prompt only, not a command the model composes (command-guard's `destructive-guard.sh` sees those). Standing: recorded.

## 0.14.2 — 2026-11-17

- **`hooks/remind.sh` ignores desktop-app events.** A `<ci-monitor-event>` (Auto-fix's CI report), a `<side-sessions-event>` or a bare `<cross-session-message>` prompt is now a harness frame in the shared prompt-shape block, so it no longer draws this hook's prompt-time reminder. Standing: gate for the block's byte-identity (`validate.sh`); the frame case is exercised in ask-ledger's `ledger-hook.test.sh` 17a–17b.

## 0.14.1 — 2026-11-14

- approach-deliberation's defer rule says grill and brainstorm run this deliberation, not always the panel: from taskmaster 0.61.0 brainstorm takes the slate by default, as grill does.

## 0.14.0 — 2026-11-14

- **The deliberation marker moved to `.cc-artifacts/approaches/deliberated.json`** (was `.claude/approaches/deliberated.json`), the folder every marketplace plugin now writes its project artifacts to. When the new folder does not exist and `.claude/approaches/` does, `mark-deliberated.sh` and `compact-recovery.sh` copy its contents over once, then use only the new folder; the old one is never changed. The approach-deliberation skill names the new path.
- **Both reminder hooks read the phase sentinel at `.cc-artifacts/cc-phase/<session>.json`, else the older `.claude/cc-phase/<session>.json`**, and sweep expired sentinels in both. Regenerated from the shared phase-file and phase-guard blocks.
- Standing: gate (`mark-deliberated.test.sh` and `compact-recovery.test.sh`, each with an old-path-only case; the phase blocks by the marketplace repository's `scripts/smoke/hook-guard-tests.sh`).

## 0.13.1 — 2026-11-12

- **Both reminder hooks read only this session's phase sentinel** (`.claude/cc-phase/<session>.json`, written by taskmaster 0.56.0's `phase-sentinel.sh`). Another session in the same repo can no longer silence them or move their rank key. Before, a decide phase declared by session B let `remind.sh` speak for session A after a better-ranked voice had already spoken. Regenerated from the shared phase-guard block. Standing: gate (the marketplace repository's `scripts/smoke/hook-guard-tests.sh`, two-session rank-key case).

## 0.13.0 — 2026-11-07

- **One script writes and reads the deliberation marker.** New `scripts/mark-deliberated.sh`. `write --task <slug>` writes `.claude/approaches/deliberated.json` at the project root, with optional `--shape`, `--why` and `--kill-trigger` fields that `/brain index` can copy. `check --task <slug>` exits 0 when an unexpired marker names that task. The `approach-deliberation` skill's double-run guard now calls it instead of having the model hand-write JSON. Slugs are kebab-case, and quotes are refused. Standing: agent-graded for the call; gate for the script (`scripts/__tests__/mark-deliberated.test.sh`, 10 cases, including a round trip through `hooks/compact-recovery.sh`).

## 0.12.4 — 2026-10-28

- **The `rollout-planning` skill's description now reads in short, plain sentences.** Same trigger and plan contents; it keeps the words the model matches it on.

## 0.12.3 — 2026-10-28

### Changed
- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/brief-lint.sh`; `hooks/consult-remind.sh`, `hooks/remind.sh` (generated hooks): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.12.2 — 2026-10-28

### Changed
- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/compact-recovery.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-approaches.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.12.1 — 2026-10-26

### Changed
- **Both reminders are plainer.** The build-vs-buy reminder now reads "before writing this by hand, check whether a library or service already does it; if one fits, use it", replacing the take/wrap/write wording. The consult reminder now says when the command helps: "for an irreversible step or a third try at a failing fix, a blind second opinion can help (/approaches:consult)"; it used to say only that one was available "if the moment warrants one". It stays advisory, and triggers are unchanged.

## 0.12.0 — 2026-10-26

### Changed
- **The pick elevates UX, DX and AX without breaking anything.** `approach-deliberation`'s trade-off table gains a UX · DX · AX column — the end user, the developer who maintains the change, and the agent that reads, edits and runs it next — and the pick must lift all three while existing behaviour, public contracts, data and green tests survive, or name the breakage in the option. A candidate that buys one at another's cost is surfaced as the user's trade, not settled in the reasoning. The blind panel's synthesis holds the same bar. Standing: agent-graded — the user reads the table and the option before approving; no script scores it.

## 0.11.3 — 2026-10-15

### Changed
- **The consult skill and the README name the overlap with Claude Code's `/advisor`** (extended in 2.1.300). Consult keeps the blind facts-only brief, the consultant's own read-only repo investigation, and the irreversible-command nudge. The Admission question is stated as open: no control-arm run has shown the blind brief beating the anchored advisor, and if it does not, only the nudge earns its place. Standing: recorded. Doc only; no behaviour changed.
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** The consult skill's `brief-lint.sh` line passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.11.2 — 2026-10-15

### Fixed
- **The build-vs-buy reminder needs the verb and the capability in one clause, and stays silent once the provider is chosen.** `hooks/remind.sh` fired on a making verb anywhere in the prompt's head plus a capability noun anywhere else, so "build the refund command … X is our payment gateway" drew a nudge to weigh buying a payment provider the user had already bought; the model ignored it. The noun must now sit within 40 characters of the verb with no `.,;:!?` between them, must start a word (`form` and `performance` no longer match `orm`) and end one, plural and inflected forms aside (`payments`, `authorize`, `oauth2`, `queueing`, `slugify`), so `author`, `sluggish` and `cached` no longer match, and a head naming `our`/`existing`/`current` … `gateway`, `provider`, `processor`, `vendor` or `sdk` stays silent (`our own` is not a provider: "roll our own payment gateway" still speaks). Residuals: a provider named only by its brand ("using Stripe") still draws the nudge; a verb and noun split by a comma inside one request ("build a proper, production auth") are now missed; so is a noun with a suffix the list does not spell (`date libraries`, `uuidv4`, `pdfmake`). Standing: gate — eleven cases in the marketplace repository's `scripts/smoke/hook-guard-tests.sh` ("plugins/approaches/hooks/remind.sh [verb and noun in two sentences]" and three other silent cases fail against 0.11.1; the three "noun opening a word" cases spoke before the end anchor, and "a plural noun" speaks).
- **The blind panel skips sequencing-only questions and marks unread takes.** `references/blind-panel.md`: when the shape is settled and only the order of its steps is open, write 2-3 orderings inline instead of convening four lenses (they converged 4 of 4 in a real session, for an extra approval round). Synthesis marks a lens whose result reports zero tool uses, or whose take names no file it read, `ungrounded`, and does not count it toward convergence. Standing: agent-graded.
- **The build-vs-buy reminder stays silent on harness frames, pastes, ship-only prompts and `/loop` re-fires.** `hooks/remind.sh` now renders with the shared `templates/blocks/prompt-shape.md` (`promptShape`), the way taskmaster's reminder already did. A subagent hand-back or a `/loop` tick is not the user's ask. Verbs inside a `<pasted_content>` paste no longer count. "create a PR for the session cache rework" asks to ship. A prompt equal to a ScheduleWakeup or CronCreate call's prompt in the transcript is a timer re-delivering an earlier ask. `hooks/consult-remind.sh` keeps it off, because a paste may hold the destructive command the user asks to run. Residual: a capability named only inside a paste no longer nudges. Standing: gate. `scripts/smoke/hook-guard-tests.sh` pins approaches "hand-back frame", "trigger only in a paste" and "ship-only prompt", each of which spoke before. The re-fire check is the template's own and is pinned on the debugging and api-design hooks.

## 0.11.1 — 2026-10-03

- Two instructions stop asking for comments the comment rule forbids. pattern-selection puts the why for keeping the simple version in the PR or commit message, with a one-line comment only where a reader would otherwise "fix" it back into the pattern (code-review's comment-discipline keep-case, when code-review is installed). approach-deliberation's explain-first strategy writes the README section, the public contract or the commit message first — never a docstring that restates the behaviour.
- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/compact-recovery.sh`, `hooks/remind.sh` and `hooks/consult-remind.sh` keep each function's contract and limits in a few lines, and the reminder hooks their off-switch; the derivations and history moved to the marketplace repository's `rationale/`. `compact-recovery.sh` parses to the same code as before, compared by bash's own parser with comments ignored. The two reminder hooks name their steps as functions where comments stood (`is_machinery_prompt`, `is_about_hooks`, `is_own_echo`, `is_question_only`, `claim_rank`, `best_rank`, `sweep_stale_markers`), so their code did change and the parse comparison does not cover them. Their off-switch, refusal and stale-marker paths are pinned by cases in the marketplace repository's `scripts/smoke/hook-guard-tests.sh` that passed before the change and pass after it, and a differential run of the old against the new hooks over CC_REMIND × phase-sentinel × TMPDIR-marker matrices found 0 divergences in 263,500 old/new pairs across the marketplace's five reminder hooks, these two among them (stdout, exit status and marker state compared). bash 5 and hooks firing in parallel were not tested.

## 0.11.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_remind`, under `/config` (or `/plugin configure approaches`), each with today's default. The environment variable (`CC_REMIND`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.10.3 — 2026-09-25

- The approach-deliberation skill names the double-run marker's place, `.claude/approaches/deliberated.json` at the repo root, where `hooks/compact-recovery.sh` now reads it; a marker written from a subdirectory was invisible to the hook.

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

### Fixed
- **Hooks read their state at the project root, not wherever the shell had `cd`'d to.**
  A hook payload's `cwd` follows the model's `cd` (finding 2 of
  `rationale/2026-09-25-session-plugin-usage-review.md`, in the marketplace repository).
  `compact-recovery` looked for `.claude/approaches/deliberated.json` under that cwd, so a
  compaction after `cd app/Models` announced nothing; it now reads the marker at the root
  (the git root, else `CLAUDE_PROJECT_DIR` when the cwd is under it, else the cwd) and
  names its absolute path. The two reminder hooks (`remind.sh`, `consult-remind.sh`,
  regenerated from the shared template) read the phase sentinel `.claude/cc-phase.json`
  at the same root, so a phase declared at the root is honoured from a subdirectory.
  The compact-recovery harness gained a subdirectory-cwd case.

## 0.10.2 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** the consult nudge on an irreversible command is advisory in its own words ("a blind second opinion is available if the moment warrants one") instead of "stop", matching consult/SKILL.md; approach-deliberation and pattern-selection drop merge history and the mandatory catalog read. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.10.0

### Removed
- **The `estimation` skill and `/approaches:size` are gone.** They were <!-- removed-ok -->
  measured-zero shape 2 verbatim (`rationale/measured-zero-shapes.md` §2): a checklist
  with no mechanism, no `Standing:` line and no eval case, whose only side effect was an
  append to `taskmaster-docs/estimation-ledger.md` — a ledger with exactly one grep hit in
  the whole marketplace, the instruction to write it. All three downstream citations
  (taskmaster's `task-cards`, `/taskmaster:task`, its README) were conditional on the
  plugin being installed, so nothing breaks that was not already the majority path.
  taskmaster now states the S/M/L/XL anchor rule inline in `task-cards` instead.
  **The delta was never measured** — this is a removal on shape and on a dead artifact,
  not on a control-arm result; `rationale/stack-skill-baselines.md` (2026-09-22) records
  what a measurement would have had to show. `pc_removed_refs` now fails the build on
  either name so a future doc cannot route a reader to them.

## 0.9.0

### Added
- **`hooks/compact-recovery.sh` gives `.claude/approaches/deliberated.json` a 120-minute
  mtime TTL, and deletes the marker when it expires.** Nothing anywhere deleted this file
  and nothing bounded its age, so one abandoned deliberation announced itself on every
  compaction of every future session in that project — "written by prose, read by one
  hook, deleted by nobody". Same number and same mechanism as the shared phase sentinel
  (`templates/blocks/phase-guard.md`), deliberately: mtime, because portable shell cannot
  parse ISO-8601 and the file is rewritten whenever a new deliberation lands. Expiring
  early costs a re-deliberation; expiring late re-asserts a decision the session has moved
  past, so it errs toward forgetting. Three harness cases (3 h expires and unlinks, 1 h
  does not). The header's staleness limitation now says what the TTL does and does not
  remove: a marker inside the window from an abandoned task still announces exactly like
  a live one.

### Fixed
- **`hooks/remind.sh` and `hooks/consult-remind.sh` start `#!/bin/bash`, not
  `#!/usr/bin/env bash`.** The fail-open guarantee these hooks assert in their own headers
  has to hold under a stripped PATH, where `env bash` itself exits 127 — a guard that
  cannot start is a guard that allows, and the exit code it never produced looks to the
  host exactly like an allow. Rendered from `templates/reminder-hook.sh.tmpl`, not edited
  here; `pc_hook_shebang` reads the claim back and fails the build now that every shipped
  hook agrees with it.

## 0.8.1

### Fixed
- **Both reminder hooks' phase-guard comment cited a harness line number that had moved.**
  It pointed at `chassis-template-tests.sh:113` for the leaked-extraGuard assertion; the
  assertion is at 126, and 113 is an unrelated uninstall check. It now cites the assertion
  by name (`hook(plain): no extraGuard when null`), which does not drift. Comment only.

## 0.8.0

### Changed
- **`estimation` and `rollout-planning` catch their own vocabulary now.** "estimate", "how <!-- removed-ok -->
  long will this take" and "S/M/L/XL" were all absent from the estimation description, and <!-- removed-ok -->
  "rollout", "feature flag", "canary" and "migration sequencing" were absent from the
  rollout one — every one of them a phrase a user opens with, and every one of them already
  in the body being routed to. Triggers only; no behaviour changed.
- **`/approaches:compare`, `:opinions` and `:size` show their arguments in the slash menu.**
  All three took input and shipped no `argument-hint`.

### Fixed
- **`compact-recovery.sh` cited a line number that had moved.** It pointed at
  `approach-deliberation`'s SKILL.md:40 for "Check the MARKER, never memory"; the line was
  44. It now cites the heading, which does not drift.

## 0.7.3

### Fixed
- **`approach-deliberation` no longer fires on every multi-file change.** Its description claimed primacy ("FIRST") and its body triggered on "spans multiple files", while its own `lane.tsv` had always said "two-plus viable shapes". The wide reading collided head-on with `code-architecture:coding-entry`, which sends small mechanical work straight to the edit — so an ordinary three-file change got "proceed now" and "stop for a slate" in one turn.
- **The reminder no longer goes silent on the word "webhook".** The anti-self-reference guard matched `hook` inside `webhook`, so `fix the webhook handler` disarmed the nudge on exactly the API-integration prompts it exists for.

## 0.7.1

### Fixed
- **`consult-remind` no longer outranks `debugging`'s nudge on the repeated-attempt
  phrases.** Its own README said those phrases belong to debugging and its lane yields to
  `systematic-debugging`, while its arcRank of 10 beat debugging's 20 and took them. The
  ranks are swapped; rank now backs what the lane and the README always claimed.
- The Commands table is labelled for what it is: five command files plus two skills
  (`build-vs-buy`, `consult`) invoked the same way.
## 0.7.0

### Added
- **fresh-take merged in** (2026-09-14 consolidation plan §3.1): the `consult` skill
  behind `/approaches:consult`, the blind `consultant` agent, `scripts/brief-lint.sh`
  with its harness, and the irreversible-command reminder as a second chassis
  reminder hook, `hooks/consult-remind.sh` (`approaches:consult-remind`, phase `any`).
  The nudge line reads "approaches:" instead of "fresh-take:" and names the new
  command; regex, rank and phase are unchanged. `lane.tsv` gains rows for the agent
  and the skill (the skill yields the stuck moment to `debugging:systematic-debugging`).
- `scripts/generate.sh`: reminder-hook chassis objects accept an optional `file`
  (default `hooks/remind.sh`) so one plugin can carry two reminder hooks.

