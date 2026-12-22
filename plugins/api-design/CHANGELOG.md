# Changelog — api-design

Consumer-facing changes only. Newest first. Started at 0.11.4; earlier versions have no entries rather than invented ones.

## 0.13.3 — 2026-12-22

- The contract preview page is written to `.cc-artifacts/taskmaster/mockups/api.html`. The skill named the file and not the folder, and the publish guard of taskmaster and ui-ux now asks only about pages in that folder. Standing: recorded.

## 0.13.2 — 2026-12-22

- `/api-design:review` findings carry a severity and a CONFIRMED or PLAUSIBLE label. Standing: agent-graded.

## 0.13.1 — 2026-12-19

- Text typed after the Create PR button is judged as your prompt; the reminder read only the app's steps in front of it. Standing: recorded for this plugin — `scripts/smoke/hook-guard-tests.sh` runs the case through taskmaster's and approaches' reminders, rendered from the same template.
- **The `api-design` skill's listing names GraphQL, gRPC and stale docs again.** After 0.13.0 folded `graphql-grpc` and `docs-upkeep` into references, no listed description named either, so a GraphQL or gRPC schema, or a README left untrue by a change, reached those rules only through `/api-design:review`, `/api-design:drift` or skill-router. A `when_to_use` now names them, and the description is shorter so the listing stays its size (329 bytes against 332). Standing: recorded — whether a prompt fires the skill is the model's routing, which no test measures; the 500-character limit on the pair is a gate (`scripts/validate.sh`).
- **Lane rows for /api-design:scaffold.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.13.0 — 2026-12-18

- **The `graphql-grpc` and `docs-upkeep` skills are now references of `api-design`:** `skills/api-design/references/graphql-grpc.md` and `references/docs-upkeep.md`, every rule kept. Both read 0 invocations 2026-10-04..12-18. `/api-design:review` and `/api-design:drift` read them by path, `*.graphql` and `*.proto` route to `api-design`, and the skill listing has two fewer entries (always-on 339 → 245 tokens).
- The Create PR button's prompt counts as a ship request in the reminder's ship test.

## 0.12.6 — 2026-12-10

- **The reminder stays quiet on more edits of Claude Code's own hooks.** A prompt to change a `Stop`, `SubagentStop`, `SubagentStart`, `PreCompact`, `Notification` or `PermissionRequest` hook, a plugin hook, or a hook under `claude-code` or `.claude/hooks` drew it, and so did one naming `hooks.json` past 400 characters of backticked text. A plain "stop" or "notification" beside a React hook is still work, and it speaks. Standing: gate — `scripts/smoke/hook-guard-tests.sh`.

## 0.12.5 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_REMIND` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.12.4 — 2026-12-06

- **The api-design reminder speaks on prompts that touch a React hook, a DB trigger, a Vite plugin or a reminder job.** Example prompts that now get it: "fix the oauth hook that refetches twice". It skipped any prompt where `plugin`, `hook`, `reminder` or `trigger` followed fix, update, write and the like, taking it for a prompt about Claude Code's own machinery. Those four nouns now silence it only with a Claude Code word in the prompt. A word beside it means Claude Code: `claude code`, `reminder hook`, `.claude-plugin`, `plugin.json`, `/plugin`, `marketplace`, `hooks.json`, `.claude/settings`, or one of the event names `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `SessionStart`, `SessionEnd` in exactly that case. The word is read in the same text as the verb: pastes and fenced blocks removed, the first 400 characters, backticked words kept. The reminder still fires only on this plugin's own trigger words. A prompt such as "uninstall the puppeteer plugin" with no such word now gets it. Standing: gate (`scripts/smoke/hook-guard-tests.sh`).

## 0.12.3 — 2026-11-23

- **The scaffold and review fix dispatches carry their inputs.** The worker gets the absolute paths of the files to create, the spec or approved `api.html`, and `${CLAUDE_PLUGIN_ROOT}/skills/api-design/SKILL.md`; before it got "the mapping" and no rubric. Standing: recorded.

## 0.12.2 — 2026-11-21

- **`/api-design:review`'s self-refute pass drops or downgrades a finding only on a cited line or command output that contradicts it.** A doubt with no citation keeps the finding, marked `PLAUSIBLE`. Standing: recorded.
- **`/api-design:review` dispatches PHP fixes to `laravel:backend-engineer` first when it is installed**, as `/api-design:scaffold` already did, then `web-dev:web-developer`, `task-runner:task-executor`, inline. web-developer's own lane is for a stack no framework plugin covers.
- **`/api-design:scaffold`'s validation round-trip cites both sides.** Each constraint names the spec's `path:line` and the rule's `file:line`, and the step says a clean round-trip is not proof the endpoint validates. Standing: recorded.
- `docs-upkeep`'s rename check no longer greps `CHANGELOG.md`, whose required rename line always matched, so the check could never pass.
- The README and `lane.tsv` no longer say `/api-design:drift` joins task-runner's completion gate: nothing calls it, so run it by hand.

## 0.12.1 — 2026-11-17

- **`hooks/remind.sh` ignores desktop-app events.** A `<ci-monitor-event>` (Auto-fix's CI report), a `<side-sessions-event>` or a bare `<cross-session-message>` prompt is now a harness frame in the shared prompt-shape block, so it no longer draws this hook's prompt-time reminder. Standing: gate for the block's byte-identity (`validate.sh`); the frame case is exercised in ask-ledger's `ledger-hook.test.sh` 17a–17b.

## 0.12.0 — 2026-11-14

- **The reminder hook reads the phase sentinel at `.cc-artifacts/cc-phase/<session>.json`, else the older `.claude/cc-phase/<session>.json`**, and sweeps expired sentinels in both. Regenerated from the shared phase-file and phase-guard blocks; this plugin writes nothing else into a project. Standing: gate (the marketplace repository's `scripts/smoke/hook-guard-tests.sh`).

## 0.11.7 — 2026-11-12

- **The reminder hook reads only this session's phase sentinel** (`.claude/cc-phase/<session>.json`, written by taskmaster 0.56.0's `phase-sentinel.sh`). Another session in the same repo can no longer silence it or change its rank key. Regenerated from the shared phase-guard block. Standing: gate (the marketplace repository's `scripts/smoke/hook-guard-tests.sh`).

## 0.11.6 — 2026-11-08

- **`/api-design:review` runs `oasdiff breaking` on a changed OpenAPI spec when oasdiff is already installed.** It runs `oasdiff breaking --format json <base>:<spec> <spec>` from the repository root. The `<ref>:<path>` form needs oasdiff 1.11.11 or later, and an older oasdiff compares a `git show` copy instead, for single-file specs only. It never passes `--fetch` or `--open`. Each breaking change becomes a finding at its spec line, ERR ranked above WARN, with the fix taken from the skill's Versioning section. When oasdiff is not installed, the coverage line says so and the review goes on. It never installs oasdiff. Standing: recorded — nothing checks the run happened.
- The `api-design` skill names the oasdiff route too, so `/code-review:review`'s skill fan-in reaches it.

## 0.11.5 — 2026-10-31

- **A reused `Idempotency-Key` with a different payload is now 422, not 409.** The `api-design` skill said 409. IETF `draft-ietf-httpapi-idempotency-key-header-08` (2026-10-22, an Internet-Draft, not an RFC) says 422 for a changed payload, 409 for a duplicate still in flight, and 400 for a missing required key. The skill now also says to claim the key with an atomic unique insert, never a lookup then an insert, and points to the resilience plugin's `concurrency-safety`.
- **A first eval case, `evals/idempotency-mismatch`.** It has not been run, and its control arm is unmeasured. If a run without the plugin passes, the case cannot measure the skill and should be deleted.

## 0.11.4 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/remind.sh` (generated hook): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.
