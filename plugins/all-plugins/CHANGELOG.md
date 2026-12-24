# Changelog — all-plugins

Consumer-facing changes only. Newest first. Started at 0.7.1; earlier versions have no entries rather than invented ones.

## 0.9.2 — 2026-12-24

- **Leaves the four `ccm-*` plugins alone.** The marketplace now lists them beside the plugins they are built from. Install, uninstall and list skip them, because with both sets on every hook runs twice. The plugins-off notice counts `ccm-work` and `ccm-design` as the plugins they contain. Standing: gate — `all-plugins.test.sh`.

## 0.9.1 — 2026-12-22

- **The plugins-off notice shows on the right prompts.** The check for "asks to build or redesign a site or app" misread seven kinds of prompt. It now catches "Build a Next.js landing page", "Create a clean, modern landing page" and "make a website for…", and ignores a negated ask ("Don't redesign the page"), a design for something that is no product surface ("a design for the retry queue"), "the app migrations", "the new design breaks the app" and "Build the iOS app". On 120 prompts written by an independent agent it raised no false alarm and missed 20 of 45 asks (22 before). Standing: gate — taskmaster's `scripts/__tests__/build-ask.test.sh`.

## 0.9.0 — 2026-12-21

- **Says when the design and planning plugins are off.** The first prompt that asks to build or redesign a website, landing page, app, dashboard or design system names any of taskmaster, craft-layer, design-kit, code-architecture and approaches that are not enabled for this project (read from `claude plugin list --json`), and how to turn them on. Once per session; silent when they are on and for other prompts. Off: `CC_ALL_PLUGINS_NOTICE=off` or the `cc_all_plugins_notice` option. Standing: gate for the hook's verdicts, recorded for Claude passing the line on.

## 0.8.2 — 2026-12-20

- The plugin description says the full listing is about 6x the default budget at 200k, the figure `scripts/context-budget.sh` prints now (6.29x); it said ~7.6x, measured when the game plugins were in the marketplace. Standing: recorded.

## 0.8.1 — 2026-12-10

- **`CC_ALL_PLUGINS_HINT=false`, `0` or `no` hides the startup line too**, in any case; only `off` did. Standing: gate — `all-plugins.test.sh`.

## 0.8.0 — 2026-12-03

- **`install --budget` keeps room for skills from outside this marketplace and never buys less than leaving the key unset.** The fraction now covers the listing x 1.05 plus 18,000 chars (Claude Code's own skills, project and user skills, other marketplaces took 12,415 chars of one measured 50,472-char listing), and is lifted to the server-set minimum the host caches in `~/.claude.json` when that is larger. Since CLI 2.1.335 that minimum (60,000 chars on the account measured, capped at 100,000) applies only while the key is unset, so 0.7.11 wrote 0.07 and cut a 200k session from 60,000 to 42,000 chars. Today's value is 0.10. Standing: gate — four new harness cases fail against 0.7.11, and the expected fractions moved from 0.02 to 0.05.

## 0.7.11 — 2026-11-23

- **`install` installs every leaf again; the game-plugin opt-in is gone.** The game plugins (godot, unity-traps, unreal, gamedev, blender, asset-forge, meshy, pixel-art) left the marketplace, so the `skip (opt-in: game plugin …)` row and its exclusion list are removed. Standing: gate — `all-plugins.test.sh` drops the opt-in and gamedev-keyword cases with the code they pinned.

## 0.7.10 — 2026-11-21

- **`install` skips `asset-forge`, a game plugin it was installing into every project.** It prints the same `skip (opt-in: game plugin, /stack-scan:suggest installs it in a game repo)` row. Standing: gate — the harness now reads every plugin in this repo whose `plugin.json` carries the `gamedev` keyword and fails unless `install` skips it; that case and the `asset-forge` row fail against 0.7.9.
- **`--budget --scope user` writes the user settings file under `CLAUDE_CONFIG_DIR` when it is set,** the file the CLI and the startup hint read; it wrote `~/.claude/settings.json` regardless, and `uninstall` reverted that file. Standing: gate — three harness cases, which fail against 0.7.9.

## 0.7.9 — 2026-11-13

- **`phaser` is no longer in the game-plugin opt-in list.** The plugin was removed on 2026-11-13.

## 0.7.8 — 2026-11-12

- **`pixijs` left the marketplace, so it is no longer in the opt-in game list.** `install` prints one fewer `skip (opt-in: game plugin …)` row.

## 0.7.7 — 2026-11-10

- **prompt-coach left the marketplace, so its skip row is gone.** `install` no longer prints `skip (opt-in: bills a model call per prompt)`; the game plugins are the only leaves it leaves out. The harness's opt-in cases now drive a game plugin.

## 0.7.6 — 2026-11-02

- **`install` skips `unity-traps`, the renamed `unity`.** It prints the same
  `skip (opt-in: game plugin, /stack-scan:suggest installs it in a game repo)` row. Standing: gate
  for the godot row and the skip count (`scripts/__tests__/all-plugins.test.sh`); the unity-traps
  row itself is not pinned.

## 0.7.5 — 2026-10-31

- **`install` also skips `blender`, `meshy` and `pixel-art`,** the three new game plugins, with the same `skip (opt-in: game plugin, /stack-scan:suggest installs it in a game repo)` row.
- The README's listing figures are re-measured with them in the marketplace: about 45,700 entry-chars, 7.6x the 200k cap; `--budget` still writes 0.08. The plugin description says ~7.6x.

## 0.7.4 — 2026-10-29

- **`install` skips the six game plugins again.** godot, unity, unreal, phaser, pixijs and gamedev are back in the marketplace and print as `skip (opt-in: game plugin, /stack-scan:suggest installs it in a game repo)`; install one by name. bevy, defold, ebitengine and roblox were removed from the marketplace. Standing: gate — `scripts/__tests__/all-plugins.test.sh` pins the godot skip row and the skip count.
- The README's listing figures are re-measured with the six back: about 44,400 entry-chars, 7.4x the 200k cap, and `--budget` writes 0.08 instead of 0.07. The plugin description says ~7.4x instead of ~6x.

## 0.7.3 — 2026-10-28

- **The `/all-plugins:install` and `/all-plugins:uninstall` descriptions now read in short, plain sentences.** Same scopes, flags and exit codes; both commands still run only when typed.

## 0.7.2 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/all-plugins.sh`: each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.7.1 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/hint.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-all-plugins.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).
