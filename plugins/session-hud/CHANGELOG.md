# Changelog

All notable changes to the session-hud plugin.

## 0.3.3 — 2026-12-10

- **`no` switches a segment or the subagent rows off too**, in any case and with spaces around it, as `off`, `0` and `false` already did (`CC_HUD_HINT`, `CC_HUD_STATUS`, `CC_HUD_TURN`, `CC_HUD_PIN`, `CC_HUD_SUBAGENTS`). Standing: gate — `subagent-statusline.test.sh` and the shared kit's `cc-kit.test.ts`.

## 0.3.2 — 2026-11-21

- **A code comment in `hooks/hud.tsx` no longer says a throw in a `tool.call` hook fails the call closed.** The host skips a failed hook and each of this module's hooks has a `.catch` that replays its `next`, so a throw only leaves the figures stale. No behaviour change. Standing: recorded.

## 0.3.1 — 2026-11-16

- **Documented as Code Mode incompatible.** The README and the plugin description say the module hooks tool calls, which Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`) refuses to start with, so the plugin must be uninstalled for Code Mode; its options do not stop the module loading. No behaviour change. Standing: recorded.

## 0.3.0 — 2026-11-14

- **The shared mod kit reads plugin state from `.cc-artifacts/` first.** `hooks/cc-kit.ts` `phaseFile` and `liveSentinel` read `.cc-artifacts/cc-phase/<session>.json`, and `activeRun` reads `.cc-artifacts/task-runner/active-run.json`; each falls back to the old `.claude/` path when the new one holds nothing, and never writes there. The HUD itself calls none of the three, so nothing it draws changes. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.2.3 — 2026-11-12

- **The shared mod kit reads only this session's phase sentinel.** `hooks/cc-kit.ts` `liveSentinel` reads `.claude/cc-phase/<session>.json` (taskmaster 0.56.0) through the new `phaseFile`. A sentinel naming no session, or another session's, no longer counts. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.2.2 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/subagent-statusline.sh`: each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.2.1 — 2026-10-26

- **The subagent-row test no longer flakes on a second boundary.** `scripts/__tests__/subagent-statusline.test.sh` fixed its "now" once, while `subagent-statusline.sh` reads `date +%s` on each call, so a run that crossed a second read `6s` where it expected `5s` (CI, 2026-10-26). The test now puts a frozen `date` on the script's PATH; the script is unchanged. Proven by a mutation: skewing that clock one second fails three assertions. Standing: gate — the harness runs in CI.

## 0.2.0 — 2026-10-25

- **The hint line and the turn line are off by default** (`cc_hud_hint`, `cc_hud_turn`; `CC_HUD_HINT`, `CC_HUD_TURN`). A `statusLine` you wired yourself already shows context, limits, cost, time and branch, and two copies of them is noise; the `/hud` pane and the subagent rows, which no status line can show, stay on. Turn either line back on in `/config`. Gate: `tests/hud.test.ts`, "draws no hint line and no turn line by default".
- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally.

## 0.1.2 — 2026-10-15

- **The turn line counts the whole turn across a subagent's turn.** Since Claude Code 2.1.299 a subagent's or teammate's turn raises `turn.start` too, and the module took a new cost and context baseline on every one, so a turn whose subagent started midway showed `$0.03` where it had spent `$0.08`. A `turn.start` carrying `agentId` now leaves the baseline and the footers alone. On 2.1.291–2.1.298 a subagent's turn raises no `turn.start`, so nothing changes there. Standing: gate — `tests/hud.test.ts` "counts the whole turn's cost across a subagent's turn start", red against 0.1.1.
- **The README says the subagent row's type needs 2.1.293.** The host sends `agentType` from 2.1.293; on 2.1.291–2.1.292 the row leaves the type out and shows the rest. Standing: gate — `scripts/__tests__/subagent-statusline.test.sh` "no agentType (CLI below 2.1.293): the row drops the type".

## 0.1.1 — 2026-10-15

- The shared mod kit (`hooks/cc-kit.ts`) is synced to the copy that reads the branch with `git symbolic-ref -q HEAD`. This plugin does not call the changed function (`activeRun`), so nothing it does changes.

## 0.1.0 — 2026-10-08

- First release: a hooks module (`hooks/hud.tsx`, Claude Code 2.1.291 or newer) and a default `subagentStatusLine`, all drawn without a `settings.json` edit.
- **Hint line.** Context %, the rate-limit windows with reset countdowns, cost, session time and git branch at the end of the hint line under the prompt (`cc_hud_hint`, `cc_hud_segments`).
- **Status line.** The same segments as a status line, off by default because the engine prefixes it with `⚠` (`cc_hud_status`).
- **Turn line.** A turn's output tokens, cost and context growth under its closing line (`cc_hud_turn`).
- **`/hud` pane.** The context by category, the compaction point, the rate-limit windows and the session.
  - Opt-in pin (`cc_hud_pin`): the pane reopens after a hand close.
  - Refusing a close does not keep a pane open on 2.1.294, which is why it reopens instead (`rationale/2026-10-08-mods-ui-survey-and-pane-probe.md`).
- **Subagent rows** (`cc_hud_subagents`).
  - Each row shows the subagent's type, model, effort, tokens and context %, age and label.
  - The rows find their script through a pointer file the module writes, because the command gets no `${CLAUDE_PLUGIN_ROOT}` (measured on 2.1.294).
