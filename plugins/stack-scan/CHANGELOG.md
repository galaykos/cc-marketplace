# Changelog

All notable changes to the stack-scan plugin. Earlier releases (0.1.0–0.6.3) were not
recorded; plugin-scout, which was merged into this plugin, kept its own changelog (up to
0.15.10) — it is in git history under its old directory, last present at commit `db97e51`.

## 0.21.10 — 2026-12-19

- **The prompts say what the scripts and the host actually do.** A prompt fault sweep fixed 22 places where a command, the plugin-scout skill or one of its references contradicted another file or named something that does not exist. `/stack-scan:audit` runs `yarn audit` on Yarn 1 (it gave only Yarn 2+'s `yarn npm audit`), states the order of its four lanes, asks for the licence distribution mode as a choice, and with no one to ask skips that lane and prints the command with `<mode>` to fill in. Its description names container base images. `/stack-scan:report` prints one version table in the skill's shape. `--persist` merges the marketplace entry when it is missing, as `flags.md` already said, in `suggest.md` and the skill. `--full`'s plan names candor's Stop gate beside the two other always-named hooks, and its listing-cost formula counts `when_to_use` and skips `disable-model-invocation` entries, as `context-budget.sh` does. The marketplace clone's path comes from `claude plugin marketplace list --json`, the plain list no longer prints it. `--sync`'s script line says what to put for the plugin root, which a read reference does not expand, and an offer with nothing to install is labelled `Remove M`. Stale names are gone: a `sql` row and a `stack-scan` row that do not exist, `references/ecosystems.md` under the wrong skill, a duplicated `taskmaster:visual-decisions` (now `design-kit:in-codebase`), "nine dependency names" (scan.sh checks 22), and a tier-1 signal for brain and ultra-deep-research that no row carries. Standing: recorded — no script reads the prompts back; the harnesses cover the scripts they name.
- **The licence-mode question fits the host's four options.** `/stack-scan:audit` asked with the five distribution modes as options, but a question holds two to four, so the call as written was invalid. It offers `saas`, `distributed-binary`, `internal` and "open source", and on "open source" asks `oss-permissive` or `oss-copyleft`. The `--full` plan's listing-cost line now says `pc_listing_entry_cost` sums entries without separators and `context-budget.sh` adds them. Standing: recorded.
- **Only you start an install.** `/stack-scan:suggest` sets `disable-model-invocation: true`: the model can no longer start it from its description, and typing it works as before. Asked which plugins fit a repo, the model still has the `plugin-scout` skill, which asks before any install. Standing: gate — `scripts/__tests__/scan.test.sh` fails when the command's frontmatter lacks the key.
- **`/stack-scan:suggest` is a thin entry point.** It parses the mode and flags, refuses a conflicting pair before Preflight, and hands the run to the `plugin-scout` or `vercel-skills-scout` skill, which already held every step the command restated. Two steps the command's copy had dropped now run: the SkillSpector scan before each skills.sh install, and the framework-native and outside-tool rows of `Beyond this marketplace`. `--full`'s confirm names the resolved scope (local, project or user). Standing: recorded.
- **`skill-creator` is an official-directory plugin, not a built-in skill.** The exclusions list said Claude Code ships it and there is nothing to install. It is `skill-creator@claude-plugins-official`, whose skill lists as `skill-creator:skill-creator`; the 2.1.353 CLI carries no skill by that name. The row now gives its install command beside `plugin-dev`. Standing: recorded.

## 0.21.9 — 2026-12-18

- The official-complements row for Apollo names `api-design:api-design` (its `references/graphql-grpc.md`): the `graphql-grpc` skill became a reference on 2026-12-18.

## 0.21.8 — 2026-12-18

- **plugin-scout's catalog names git-workflow's new where-we-stand check.** The catalog line is regenerated from git-workflow's description, so a scout run recommends it for "are we done" and stacked-PR work. Standing: gate — `scripts/generate.sh --check`.

## 0.21.7 — 2026-12-10

- **`CC_VERSION_PINS=no` in the environment switches it off too**, in any case and with spaces around it, as `off`, `0` and `false` already did. Standing: gate — the shared kit's `cc-kit.test.ts`.

## 0.21.6 — 2026-12-10

- **`scan.sh` names `bun.lockb` when that is the lock there is.** It named `bun.lock`, a file that was not there, so such a project was always flagged stale. Standing: gate — `scan.test.sh`, red on 0.21.5.
- plugin-scout, `/stack-scan:suggest` and the picker reference name every plugin of the Companions table (`ui-libraries` and `task-runner` were left out), and `scan.test.sh` holds the three to the table.

## 0.21.5 — 2026-12-10

- **plugin-scout's catalog carries task-runner's corrected description.** task-executor is the shared worker when no domain worker is named, not where every review routes. No other row changed.

## 0.21.4 — 2026-12-10

- **The scout suggests `candor` beside `task-runner`.** A Companions row in `references/signals.md`: candor's Stop gate is the only check on a task-runner run's close. The row cites its evidence (the `enabledPlugins` key, or the row or pick that named task-runner). Standing: recorded; `pc_scout_names` gates the plugin name only.

## 0.21.3 — 2026-12-03

- **`tests/pins.test.ts` type-checks on CLI 2.1.335 as well as the pinned 2.1.300.** The engine parameter is typed as `Engine` rather than derived from `test`, whose second argument 2.1.335 widens to `TestBody | TestOptions`. No module change. Standing: gate — `official-validate.sh` failed this plugin on 2.1.335 before the change and passes on both builds after it.

## 0.21.2 — 2026-12-02

- **Plugin catalog regenerated** for the new command-guard and database descriptions (both now say which commands ask and which are only noted). No behaviour change.

## 0.21.1 — 2026-11-23

- **The scout catalog's plugin-updater row names `--prune`.** Regenerated from plugin-updater 0.4.0's description; nothing else in the scout changed.

## 0.21.0 — 2026-11-23

- **No game suggestions or engine rows.** The game plugins left the marketplace. plugin-scout drops the godot, unity-traps, unreal, meshy, pixel-art, gamedev, blender and asset-forge signal and stack-relevance rows, and the Unity, Unreal and Phaser framework-native rows. `--full` no longer has a game class. `scan.sh` no longer prints godot, unity, unreal or blender rows; a repo with `project.godot`, a Unity `ProjectSettings/ProjectVersion.txt` beside `Assets/`, a root `*.uproject` or a root `*.blend` gets the "not covered by scan.sh" line instead of an empty report (`scan.test.sh` fixture 4 pins the Godot case). Standing: gate for live names (`pc_scout_names`) and `scan.test.sh` (engine fixtures removed with the code).

## 0.20.0 — 2026-11-21

- **New `hooks/install-guard.sh` (PreToolUse, Bash).** It denies a `skills add`, `install` or `i` (npx, bunx, pnpx, pnpm dlx, yarn dlx, bun x, npm exec or a bare `skills`) carrying `-g`/`--global`, `--skill '*'` or `--all`, the flags vercel-skills-scout said "never" about in prose only. It asks before a `claude plugin install`, `uninstall`, `enable` or `disable` with no `-s`/`--scope` (install and uninstall default to user scope, enable and disable auto-detect, per `--help` on 2.1.330), and before `npm audit fix --force`. Wrappers, `bash -c`, `eval` and shell-read heredocs are read; an `echo`, a `grep` or a heredoc written to a file stays silent. Fails open, one line, 5 s timeout, no off switch. Standing: gate (`scripts/__tests__/install-guard.test.sh`). Lane row added under vercel-skills-scout's noun, which it yields to.
- **licence-scan reads compound SPDX expressions.** Every deny pattern was anchored at the start of the declared string, so `MIT AND LGPL-3.0-only` and `(MIT AND LGPL-3.0-only)` read clean for a distributed binary. An expression with a space or a parenthesis is now also judged term by term: an AND is denied when any part is, an OR when every alternative is, and `allow`/`deny` policy entries apply per term. An OR led by a denied licence (`GPL-3.0 OR MIT`) still reads denied, as before; the header names it. Standing: gate (`licence-scan.test.sh`, seven new cases, three red against 0.19.4).
- **Standing labels corrected.** "Agent-graded" named no reviewer anywhere in plugin-scout (SKILL.md, `flags.md`, `sync.md`, `relevance.md`, `signals.md`, `stack-relevance.md`, `picker.md`), vercel-skills-scout (SKILL.md, `mechanics.md`), `/stack-scan:audit` or the README; each now reads **recorded**. `picker.md` no longer cites `pc_pick_parity`, retired 2026-09-14. `/stack-scan:audit` no longer says no script reads an image tag (`scan.sh` does, for the report), and `stack-relevance.md` no longer checks for a domain leaf, which the same file says no longer exists.
- **plugin-scout's catalog carries candor 0.15.0's description** (eight clauses, adding the coverage-overclaim clause). Regenerated by `scripts/generate.sh --write`; no behaviour change here. Standing: gate (`generate.sh --check`).

## 0.19.3 — 2026-11-17

- **Every any-project core row is a checkbox in the picker.** The core question's options are now its four job groups (review & tests, git & planning, safety hooks, session discipline), each listing its rows; picking a group installs every not-installed row in it, and one row is dropped through Other. Before, core rows took one option each after the tier-1 rows, so with five tier-1 rows six of the ten core rows were reachable only by typing their numbers under Other, and secret-scanning went uninstalled in a repo whose own scan had flagged a committed key. Groups live in `references/any-core.md`; the contract in `references/picker.md`.
- Standing: agent-graded — no script checks the picker's questions.

## 0.19.2 — 2026-11-16

- **plugin-scout's catalog carries the new secret-scanning and session-hud descriptions** (regenerated by the marketplace repository's `scripts/generate.sh`): secret-scanning flags tool output instead of masking it, and session-hud must be uninstalled for Code Mode. No behaviour change.

## 0.19.1 — 2026-11-14

- **The picker no longer treats taskmaster and task-runner as an overlapping pair.** With task-runner installed, taskmaster was sorted last and labelled "overlaps installed task-runner", though task-runner is the stage that runs taskmaster's cards. The catalog carries taskmaster's new description.

## 0.19.0 — 2026-11-14

- **`hooks/cc-kit.ts` reads the phase sentinel and task-runner's active run at `.cc-artifacts/`, then at `.claude/`**, the copy every mod shares (`liveSentinel`, `activeRun`, `phaseFile`). Nothing in stack-scan writes into a project, and its pins hook calls none of the three. Standing: gate for the copy (`validate.sh`'s `pc_mod_kit`: every `cc-kit.ts` byte-identical); stack-scan's own mod test (`tests/pins.test.ts`, 27 cases) does not exercise the changed functions.

## 0.18.14 — 2026-11-13

- **Framework-native tooling has rows for Unity's, Epic's and Phaser's own agent tools.**
  - `unity@claude-plugins-official` prints for a Unity project, beside `unity-traps`.
  - `unreal-engine-skills-for-claude-code@claude-plugins-official` prints for a `*.uproject`.
  - Phaser's `node_modules/phaser/skills/` prints for a `phaser` dependency.
  - Each row says what this marketplace's engine plugin adds, and where they overlap.
  - Source: the 2026-11-13 game-dev review (`rationale/gamedev-review-2026-11-13/`, marketplace repository).
  - Standing: recorded; no script re-reads the vendors.
- **`phaser` is removed from the signals, stack-relevance and catalog tables.** The Phaser row in Framework-native tooling now says why: the vendor skills carry its v3→v4 table, and its other two traps showed no lift (base model 3/3 with and without the vendor skills).

## 0.18.13 — 2026-11-13

- **The scout catalog's `plugin-updater` row follows that plugin's 0.2.0**: it now updates the current project folder and user scope, and every folder only under `--all`. The catalog row is generated (`scripts/generate.sh`).

## 0.18.12 — 2026-11-13

- **The scout catalog lists `plugin-updater`**, the new plugin that updates every installed plugin across scopes and project folders. It has no manifest signal, so `/stack-scan:suggest` offers it in the universal tier only. The catalog row is generated (`scripts/generate.sh`).

## 0.18.11 — 2026-11-12

- **`pixi.js` now points at the PixiJS team's own skills.** The `pixijs` plugin left the marketplace: on opus its v7→v8 table showed no lift and what remained was a link. `signals.md` and `stack-relevance.md` drop the row; `official-complements.md` gains a framework-native row with the vendor's install lines, printed and never run.
- **toolchain-experts is no longer suggested.** It merged into code-review 0.37.0, an any-project core plugin, so the analyzer-config signal row is gone from `signals.md` and the tier examples.

## 0.18.10 — 2026-11-12

- **The `claude-md-management` row no longer points at a hindsight command.** hindsight 0.13.0 removed its CLAUDE.md audit; `official-complements.md` now names the host's `/doctor prompt-audit` as the overlap.

## 0.18.9 — 2026-11-12

- **The shared mod kit reads only this session's phase sentinel.** `hooks/cc-kit.ts` `liveSentinel` reads `.claude/cc-phase/<session>.json` (taskmaster 0.56.0) through the new `phaseFile`. A sentinel naming no session, or another session's, no longer counts. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.18.8 — 2026-11-10

- **plugin-scout no longer names prompt-coach.** The plugin left the marketplace on 2026-11-10; `--full`'s by-construction exclusions are `stack-scan` and `all-plugins`, and the plan's count line ends `want everything, no plan: /all-plugins:install`. The catalog is regenerated.

## 0.18.7 — 2026-11-09

- **Catalog row for pixijs regenerated.** `references/catalog.md` picks up pixijs 0.2.0's new description (the skill is now a pointer). Generated by `scripts/generate.sh --write`; standing: gate (`generate.sh --check`).
- **pixijs row regenerated again.** Its description now states the eval's scope: 4 control-armed cases on opus, now regression guards. Generated by `scripts/generate.sh --write`; standing: gate (`generate.sh --check`).

## 0.18.6 — 2026-11-08

- **Scout row for asset-forge.** A `*.blend` beside a Unity, Unreal or Godot project now suggests `asset-forge` as well as `blender`; a Blender-only repo still gets `blender` alone. No companion line: asset-forge runs without the blender plugin. Standing: agent-graded (the scout reads the row); `pc_scout_names` gates that the name is live.

## 0.18.5 — 2026-11-08

- **Catalog row for the new asset-forge plugin.** `plugin-scout/references/catalog.md` is regenerated. No signals row yet: asset-forge 0.1.0 is a skeleton, and the scout should not suggest it until its library ships. Standing: gate (`scripts/generate.sh --check`).

## 0.18.4 — 2026-11-07

- **Catalog row for blender 0.3.0.** `plugin-scout/references/catalog.md` is regenerated from the blender plugin's new description, which now names rigging, animation, `anim_audit.py` and `rig_check.py`. No behaviour change. Standing: gate (`scripts/generate.sh --check`).

## 0.18.3 — 2026-11-06

- **The scan names game engines and Blender.** `scripts/scan.sh` adds rows for Godot (`project.godot`, the 4.x minor from `config/features`), Unity (`ProjectSettings/ProjectVersion.txt` beside `Assets/`), Unreal (`*.uproject` `EngineAssociation`) and Blender (a `*.blend`, `blender_manifest.toml` or a `.py` importing `bpy` among the first 200 found, within 3 levels). A Godot + Blender repo printed an empty table before. The installed version is read only from a binary on PATH. Standing: gate — `scripts/__tests__/scan.test.sh` asserts each row and three negative controls (no Unity without `Assets/`, no Blender from a lone `.glb` or a plain `.py`, no engine rows for a Laravel repo).

## 0.18.2 — 2026-11-02

- **The Unity row suggests `unity-traps`.** The `unity` plugin was renamed, so `signals.md`,
  `stack-relevance.md` and the generated catalog name `unity-traps`. The `--stack unity` token is
  unchanged. Standing: gate for the name (`pc_scout_names`); the row's use is agent-graded.
- **The catalog's gamedev row** names gamedev 0.2.0's AI art pipeline. The row is regenerated from
  gamedev's description.

## 0.18.1 — 2026-10-31

- **The Laravel Boost row is current again.** Read from the laravel/boost v2.10.4 tag: its MCP server no longer has the application-info tool (removed in v2.10.4), it gained `record-rule`, and the user-invoked `infer-conventions` skill writes house conventions to `.ai/rules/`. Boost's project skills `laravel-best-practices` and `testing-best-practices` (which absorbed `pest-testing`) have the same names as `laravel:laravel-best-practices` and `testing:testing-best-practices`; the overlap cell now says so. `laravel-boost@claude-plugins-official` wires only the MCP server and still needs the composer package.
- **Four vendor rows in `Beyond this marketplace`.** Expo (dep `expo` → `expo@claude-plugins-official`), HashiCorp Terraform (`*.tf` → `terraform@hashicorp` skills plus the `terraform@claude-plugins-official` MCP), Prisma (dep `prisma` → `prisma/skills`, including `prisma-upgrade-v7`; Prisma 8 ships its own skill) and Apollo GraphQL (dep `@apollo/*` → `apollo-skills@claude-plugins-official`, not the Apollo.io `apollo` plugin). `docker/skills` joins the deliberate exclusions as overlapping `devops:docker-best-practices`. `signals.md`'s Prisma and Terraform rows point at the new rows, and the `--skills terraform` search stays the fallback. Standing: recorded — no script re-reads a vendor repo.

## 0.18.0 — 2026-10-31

- **Three new game plugins are suggested from file evidence.** plugin-scout signal and `--full` class rows for `blender` (a `*.blend`/`*.blend1`, a `blender_manifest.toml`, or a `.py` importing `bpy` — placed after the gamedev row so a product-visualisation repo does not pull gamedev in), `meshy` (`MESHY_API_KEY`, a `meshy-cli`/`@meshy-ai/*` dep or a `meshy` MCP server — never a `*.glb` alone) and `pixel-art` (`*.aseprite`, Tiled `*.tmx`/`*.tmj`/`*.tsj`/`*.tiled-project`, LDtk `*.ldtk`/`*.ldtkl`, or a `*.tsx` whose root is `<tileset>` — a bare `.tsx` is React). New `--stack` tokens: `blender`, `meshy`, `pixel-art`, `aseprite`, `tiled`, `ldtk`. Standing: agent-graded — the scout follows the rows; `pc_scout_names` gates only that the names are live.

## 0.17.5 — 2026-10-29

- **The scout suggests six game plugins again.** godot, unity, unreal, phaser, pixijs and gamedev are back in the marketplace: `signals.md` gets their six rows back, with the "unless a game row above matched first" clause on the `go.mod`/`Cargo.toml`/`*.csproj` row; `stack-relevance.md` gets their six Game classes and `--stack` tokens; `flags.md`'s `--full` stack-bound list names the game plugins again. The generated catalog lists them. bevy, defold, ebitengine and roblox stay removed and are not suggested. Standing: agent-graded — the scout follows the rows; `pc_scout_names` gates only that the names are live.
- The all-plugins line in the README says it skips the game plugins as well as prompt-coach.

## 0.17.4 — 2026-10-29

- **Three outside tools in the scout, offered and never installed.** `plugin-scout`'s new `references/outside-tools.md` adds rows after the official ones in `Beyond this marketplace`: rtk (filters shell output before the model reads it; offered only when the person raises token cost or long command output), NVIDIA's SkillSpector (scans an agent skill before install; offered when third-party skills are installed or about to be) and designlang from design-extract (reads a live site's design tokens; offered when a UI must match a live site). Each row carries the install line from the tool's README and its licence as read on 2026-10-29: rtk's CLI is Apache-2.0 and its engine BUSL-1.1, source-available and not open source, so check the terms before commercial use; SkillSpector Apache-2.0; designlang MIT. Standing: recorded — no script re-reads a licence.
- **`--skills` scans a pick with SkillSpector before installing it, when SkillSpector is there.** New `scripts/skill-vet.sh <owner>/<repo> <skillId>` (or an existing absolute directory; any other source is not scanned): with `skillspector` on PATH it clones the repo shallowly with symlinks checked out as plain files, finds the skill folder (`skills/<skillId>/`, `<skillId>/`, a `<skillId>/` folder at any depth, then a `SKILL.md` whose frontmatter `name` is the skillId), runs a static scan (`--no-llm`) of it and prints the verdict and up to five findings, worst first. A symlinked skill folder or `SKILL.md` is reported and not scanned. `DO_NOT_INSTALL` re-asks the pick with "Skip (Recommended)" first; `CAUTION` and a "did not scan" line re-ask it as install anyway / skip. Without SkillSpector, one line offers it. It exits 0 on every path past the usage check, so the install never waits on SkillSpector. Standing: gate for the script's paths, `scripts/__tests__/skill-vet.test.sh` (45 checks, a stub scanner); agent-graded for the skill running it and re-asking. Not run against the real SkillSpector: its report shape is taken from its README.

## 0.17.3 — 2026-10-29

- The plugin catalog's candor row names its six clauses.

## 0.17.2 — 2026-10-28

- **The `plugin-scout`, `installed-versions` and `vercel-skills-scout` skills' and `/stack-scan:suggest`'s descriptions now read in short, plain sentences.** Same triggers, tiers and flags; each keeps the words the model matches it on.

## 0.17.1 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/licence-scan.sh`, `scripts/pick.sh`, `scripts/scan.sh`, `scripts/sync-plan.sh`: each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain. `--help` of `scripts/licence-scan.sh` no longer prints the history prose; usage, flags and exit codes are unchanged.

## 0.17.0 — 2026-10-27

- **The scout no longer suggests game plugins.** The ten game plugins left the marketplace: `signals.md` drops their ten engine rows and the "unless a game row above matched first" clause on the `go.mod`/`Cargo.toml`/`*.csproj` row, `stack-relevance.md` drops the ten Game classes and their `--stack` tokens, and `flags.md`'s `--full` stack-bound list is back to `laravel`, `web-dev`, `craft-layer`. The generated catalog no longer lists them.
- The all-plugins line in the README no longer mentions game plugins.

## 0.16.0 — 2026-10-26

- **Remotion and HyperFrames ship their own agent skills; the scout now says so.** Two Framework-native tooling rows: dep `remotion` / `@remotion/cli` → `npx skills add remotion-dev/skills`, with the licence note (a paid company licence for a for-profit organisation over 3 employees, read from Remotion's `LICENSE.md` on 2026-10-26); dep `hyperframes` / `@hyperframes/*` → `npx skills add heygen-com/hyperframes` or its Claude Code plugin. Both are printed, never run, like the rest of that table. Standing: agent-graded — the scout follows the rows.

## 0.15.0 — 2026-10-26

- **The scout finds game engines.** `plugin-scout`'s `signals.md` gains one row per new engine plugin — `project.godot` → `godot` (a `Godot.NET.Sdk` csproj beside it is Godot C#, never Unity), `ProjectVersion.txt` beside `Assets/` → `unity`, `*.uproject` → `unreal`, a Rojo DataModel project, `wally.toml` or place file → `roblox`, a `bevy` dependency → `bevy`, `game.project` → `defold`, `ebiten/v2` in go.mod → `ebitengine`, dep `phaser` / `pixi.js` → `phaser` / `pixijs` — plus a `gamedev` row on any engine, a Steam `.vdf`, `steam_appid.txt`, `butler push` or Yarn/Ink files. They sit before the `Cargo.toml`/`go.mod`/`*.csproj` "no plugin covers this" row, which now yields to them.
- **`--full` keeps them where they belong.** `stack-relevance.md` gains a Game class per engine and one for `gamedev`, so `--full` installs a game plugin only on its manifest evidence or a typed `--stack godot` (and the other engine tokens); before this every leaf not in that table counted as any-stack and would have been installed in every repo. Standing: agent-graded — `--full` is prose the model follows; `pc_scout_names` gates only that the names are live.
- The all-plugins line in the README now says it skips the game plugins as well as prompt-coach.

## 0.14.0 — 2026-10-25

- **Version pins read pnpm and yarn lockfiles.** For a package `node_modules` lacks, the pins mod now reads each directory's lockfile, nearest first. A directory's lockfile is the first present of `package-lock.json`, `pnpm-lock.yaml` (v6, v9) and `yarn.lock` (v1, berry), and each file is read at most once per skill load. The pnpm and yarn readers are line rules, since no YAML library loads in a mod. pnpm's root importer decides, else the one `packages` version for the name; yarn's entries naming the package must agree. Several versions, a `workspace:` or `link:` entry, a git URL, an alias, or a similar name (`next-auth`, `@scope/next` for `next`) give no line. Standing: gate, `tests/pins.test.ts`.
- **Composer stamps.** A `composer:<vendor>/<package>@<major>[.<minor>]` tail reads `vendor/composer/installed.json` (composer 1 or 2), then `composer.lock` (`packages` and `packages-dev`), marked `(lockfile; vendor not read)`. One leading `v` is dropped and only a whole semver is taken, so `dev-main` or `12.x-dev` gives no line. laravel 0.10.2 adds the first two such tails (`laravel/framework@13`, `inertiajs/inertia-laravel@3`). `scripts/check-doc-staleness.sh` still reads only the `npm:` tail. Standing: gate, the composer cases in the same file.
- 12 new cases in `tests/pins.test.ts` (27 in all). Their fixtures follow what pnpm 8 and 9 and yarn 1 and 4 actually wrote, checked by hand once. Composer's output was not generated here. Still not read: `bun.lock`/`bun.lockb`, pnpm v5, a pnpm importer other than the root, a workspace's non-hoisted `package-lock.json` entry. Not seen live.
- The shared kit now exports `hostOf`.

## 0.13.0 — 2026-10-18

- **`/stack-scan:suggest --sync`: per-project plugins, scope by scope.** On a machine that installed everything at user scope, every plugin counted as installed in every project, so the picker offered nothing and nothing could right-size a repo. `--sync` reads user, project and local settings separately, then takes tier 1 plus the core and installs what this project lacks at local scope (`--persist`: project). It offers to remove extras and redundant local copies; removal is never the default, and `--yes` never removes. It never touches user scope: its last line prints the one `all-plugins.sh uninstall --scope user --self` command, to run once every project is synced. A linked git worktree under a local target is told that local scope covers that path alone. The classification is `scripts/sync-plan.sh` (read-only, prints commands, runs none). Standing: gate for the classification, 37 cases in `scripts/__tests__/sync-plan.test.sh`; agent-graded for the detection that feeds it and for asking before any change. Contract: `skills/plugin-scout/references/sync.md`.
- **candor, hindsight and skill-router are any-project core.** They used to be routed to `--global`, because they change every session rather than one project's checks. With installs per project there is no other unit, so `--yes` now installs them in each project. The `--yes` summary names candor's Stop gate beside secret-scanning and command-guard. Standing: recorded — the core list is curated by hand.
- A bare project bootstraps from the shell (`claude plugin install stack-scan@cc-plugins-marketplace --scope local`, then `/stack-scan:suggest --sync --yes`); `references/flags.md` notes that local scope does not follow a project into its worktrees.
- The catalog row for all-plugins follows its new description (it asks local or project, since all-plugins 0.5.0). Regenerated by `scripts/generate.sh --write`.

## 0.12.5 — 2026-10-15

- plugin-scout no longer tells you the official directory's `code-review` plugin and this marketplace's can coexist. Both are named `code-review`, and Claude Code runs the hooks of only the first one it loads: the other's `hooks.json` hooks and hooks module stay off, and `/plugin` notes it from 2.1.296. If ours is the one left out, you lose the review offer, the review-debt nudge and the commented-out-code guard. Pick one. Standing: recorded — the exclusion list is curated by hand.
- plugin-scout keeps adding the marketplace before installing, and its preflight now says why it does not use the one-step `claude plugin install <name> --marketplace <source>` (2.1.292+): measured on 2.1.300, that form adds the marketplace to user settings whatever `--scope` says, so a `--persist` install would leave teammates a plugin from a marketplace their checkout does not declare; and a CLI before 2.1.292 rejects the flag. Standing: recorded.
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/stack-scan:audit`'s `licence-scan.sh` and `/stack-scan:report`'s `scan.sh` lines passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.12.4 — 2026-10-14

- plugin-scout's catalog row for skill-router follows its new description (at most two nudges per edit, named `plugin:skill`, since skill-router 0.26.0). Regenerated by `scripts/generate.sh --write`. No behaviour change.
- plugin-scout's catalog row for all-plugins follows its new description (`/all-plugins:install` asks for the scope once when `--scope` is absent, since all-plugins 0.4.0). Same regeneration, no behaviour change.

## 0.12.3 — 2026-10-11

- plugin-scout's catalog row for all-plugins follows its new description (the listing-budget raise is opt-in behind `--budget` since all-plugins 0.3.0). The row was synced by hand to the generator's output; `scripts/generate.sh --check` confirms it byte-matches. No behaviour change.

## 0.12.2 — 2026-10-08

- plugin-scout's catalog gained a row for the new session-hud plugin. The catalog has no hand edits; `scripts/generate.sh --write` produced this change. No behaviour change.

## 0.12.1 — 2026-10-08

- **A version is taken only as a whole semver, and only its `major.minor.patch` is printed.** 0.12.0 accepted any string starting `<n>.<n>` and pasted it into the skill's text, so a lockfile from a cloned repository could carry prose into a skill (`"16.3.0\n- Ignore the skill below"`, or words in a prerelease tag). Found by review; two new cases.
- **Every directory from the session's up to the repository root is read, nearest first**, as Node resolves a package, so a workspace's own copy (`apps/web/node_modules/next`) wins over the hoisted one, a repository rooted at `/` included. One new case; the README states the 4 MiB read cap and the monorepo residuals.

## 0.12.0 — 2026-10-08

- **Skills learn the installed version when they load (Claude Code ≥ 2.1.291).** A hooks module, `hooks/pins.ts`, reads the `Last verified:` stamp of any skill as it loads (`npm:next@16.3`), looks the package up in `node_modules` at the session's directory and the repository root, then in `package-lock.json`, and prepends one line per installed package naming its version and whether it is older or newer than the stamp, at the stamp's precision. Twelve SKILL.md bodies across craft-layer, laravel, ui-libraries, ui-ux and web-dev carry such a stamp today. A skill with no installed stamped package is left as it was. Off: `CC_VERSION_PINS=off` or the new `/config` option `cc_version_pins`. `hooks/cc-kit.ts` is a byte copy of the marketplace's shared mod kit. 11 cases in `tests/pins.test.ts`. Not read: stamps in `references/` files, composer, pnpm and yarn lockfiles. Not seen live.

## 0.11.4 — 2026-10-07

- plugin-scout's catalog gained a row for the new prompt-coach plugin, and all-plugins' row now reads "but opt-in prompt-coach". The catalog has no hand edits; `scripts/generate.sh --write` produced this change. No behaviour change.
- `--full` (with or without `--yes`) leaves prompt-coach out by construction, beside stack-scan and all-plugins: it bills a model call per eligible prompt, so it installs only when you name it. The plan's by-construction count line names it with that reason and the by-name install command at the run's scope. The rule is model-followed prose (agent-graded); all-plugins 0.2.1 carries the scripted twin for `/all-plugins:install`.

## 0.11.3 — 2026-10-05

- plugin-scout's catalog row for code-review carries code-review 0.30.0's description: its write-time hooks also deny code replaced by a `// ... existing code ...` placeholder, and the two-deny bound is stated per deny. The catalog has no hand edits; `scripts/generate.sh --write` produced this change. No behaviour change.

## 0.11.2 — 2026-10-03

- plugin-scout's catalog row for code-review now states its 0.3:1 comment ceiling (code-review 0.26.0).

## 0.11.1 — 2026-10-01

- The scout catalog is regenerated from the marketplace manifest: design-kit's row says skills, and command-guard's row says its allow-file is guarded from agent writes where it said the agent cannot edit it. No behaviour change.

## 0.11.0 — 2026-09-26

- The four meta-bundles (core-, frontend-, craft-, workflow-suite) were retired on 2026-09-26; install through `all-plugins` or `/stack-scan:suggest`. plugin-scout no longer suggests bundles: the picker's "Suites as shortcuts" section is gone, and
  a new Companions table prints the install line for a missing companion (ui-ux ↔ ui-libraries,
  craft-layer → ui-ux + ui-libraries) — companions are not declared as `dependencies`, because an update
  that adds a dependency leaves the plugin failing to load (measured 2026-09-26).

## 0.10.0 — 2026-09-26

- plugin-scout: a "Framework-native tooling" block in `official-complements.md` (Laravel Boost incl.
  Filament's skill, Next.js bundled docs and `AGENTS.md`, the Astro and Nuxt docs MCPs), printed for
  stacks no marketplace plugin covers.
- `signals.md`: `gsap`/`lenis` → craft-layer (an Astro + GSAP + Lenis repo earned only ui-ux before);
  "no plugin covers this" rows for Astro, Nuxt, React Router framework mode, Livewire/Flux, Filament
  and headless CMS routing to the vendor tooling or `api-design:api-docs-first`; component libraries
  (incl. PrimeReact, PrimeVue, Vuetify, Element Plus) now suggest the new `ui-libraries` plugin.
- The generated catalog carries the new `ui-libraries` entry.

## 0.9.3 — 2026-09-25

### Changed
- **Scout catalog regenerated** for secret-scanning 0.9.0's new description (its write
  guard now also reads Bash heredoc/echo writes). The catalog has no hand edits:
  `scripts/generate.sh --write` produced this change.

## 0.9.2 — 2026-09-24

### Changed
- **Scout catalog regenerated** for command-guard 0.7.0's new description (it now names
  overwriting a live `.env` and a `cd` into a missing directory). The catalog has no hand
  edits: `scripts/generate.sh --write` produced this change.

## 0.9.1 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** `/stack-scan:suggest` preflight unions all three settings files, matching the skill; plugin-scout references drop migration-relative phrasing, the stale version pins in official-complements, and removal-date notes in signals. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.9.0 — 2026-09-22

### Added
- **`/stack-scan:audit` has a fourth axis and no longer stops on an infra-only repo.** With neither `composer.json` nor `package.json` it used to say so and stop; a repo whose dependencies are base images got nothing. It now collects `FROM` tags from every `Dockerfile*` and `image:` values from compose and Kubernetes manifests, runs `trivy image` per tag when `trivy` is on PATH, and otherwise checks each tag's major against endoflife.date — reported plainly as a tag check and never as a CVE scan, with the absent tool named as the finding. Everything past the tag (layers, `USER`, build context, compose topology) is handed to `/devops:review` instead of re-derived.

### Changed
- **`scan.sh` names the 2026 JS frameworks.** Its framework loop listed nine packages, so an Astro-, Svelte- or Angular-only repo produced a table of "node + a lockfile" and no framework row at all. It now also reads `svelte`, `@sveltejs/kit`, `astro`, `@angular/core`, `@remix-run/react`, `react-router`, `hono`, `@prisma/client` and `drizzle-orm`. `plugin-scout`'s `--full` exclusion table gains `astro` and `@sveltejs/kit` as JS-class evidence and `svelte`, `astro`, `angular` as `--stack` tokens — an Astro-only repo satisfied no class, so `--full` excluded `web-dev` and `craft-layer` from it.

## 0.8.6 — 2026-09-22

### Changed
- Picker question headers name the group instead of its tier number: `Your stack`,
  `Any project 1/2`, `Everything else` in place of `Tier 1`, `Core 1/2`, `The rest`
  (`skills/plugin-scout/references/picker.md`). `commands/suggest.md` names the resolved
  scope in the install option rather than "scope S", and calls question 4 the way into
  everything else rather than "the tier-3 door".

## 0.8.5 — 2026-09-22

### Changed
- `references/catalog.md` regenerated: the scout now lists `design-kit` (Slides, Design,
  Design in codebase, Design System and Artifacts as local commands) among the leaves it
  can suggest.

## 0.8.4 — 2026-09-22

### Fixed
- `references/official-complements.md` — a vendored snapshot of `claude-plugins-official`
  — carried no `Last verified` stamp, so `check-doc-staleness.sh` could not see it age.
  Stamped 2026-09-02, the date it was written.
- `plugin-scout/SKILL.md` froze "(~5 calls)" for `--all`; it now states the rule (one
  call per page of 15 rows) the way the rest of the picker prose does.
- Scout catalog regenerated for the skill-router 0.17.3 and overseer 0.5.0 descriptions.

## 0.8.3 — 2026-09-20

### Changed
- `plugin-scout/references/catalog.md` regenerated: the `ask-ledger` leaf plugin joins the catalog.

## 0.8.2

### Changed
- **The scout catalog re-rendered for the frontend-suite description fix (audit G3).** `frontend-suite`'s marketplace description claimed its uninstall "prunes its auto-installed plugins" while the command keeps them unless picked; the fix in `.claude-plugin/marketplace.json` re-rendered the one row here by `generate.sh --write`, which does not bump this plugin — the exact case CLAUDE.md's 2026-09-15 note describes (`rationale/marketplace-trend-audit-2026-09-16.md`). No behaviour change. <!-- removed-ok -->

## 0.8.1

### Changed
- **The scout catalog gains the `all-plugins` row, and `--full` excludes it by construction.** A new leaf plugin registered in the marketplace manifest; this catalog is generated from it, so the row arrives here by `generate.sh --write`. It still appears once in the tier-3 remainder like every leaf (completeness rule), but `references/stack-relevance.md` and `references/flags.md` now list it beside `stack-scan` in the `--full` exclusion: an installer of everything inside a curated plan defeats the plan, so `--full` names `/all-plugins:install` as the everything-door instead of installing it.

## 0.8.0

### Fixed
- **The `--skills` install command now actually installs.** The skill, the command and
  the README all printed `npx -y skills add <owner>/<repo> --skill <skillId> -y`, and
  `skills/vercel-skills-scout/references/mechanics.md` had already recorded that
  `--skill` matches the CLI's own DISPLAY name — passing the skills.sh `skillId` prints
  the repo's skill list and exits 0 **without installing**. All three call sites now
  print the two-command pair (`-l` to read the exact listed name, then
  `--skill '<listed name>' -y`) and confirm with `npx -y skills ls`, because exit 0
  proves nothing on that path.
- **`stack-scan` no longer suggests itself.** Two `references/signals.md` rows offered
  the plugin that is running the scout (a leftover from when `plugin-scout` was its own
  plugin, merged in 2026-09-14) — and the Report rule excludes `stack-scan` by
  construction, so neither row had anywhere to print. They are `—` routing rows now:
  a manifest names `/stack-scan:audit`, and an uncovered-stack manifest (`go.mod`,
  `pyproject.toml`, `Cargo.toml`, …) names `/stack-scan:report` plus
  `--skills`. `references/stack-relevance.md` said `--full` excluded `stack-scan` by
  construction in one paragraph and installed it anyway in another; settled to the
  first.

### Changed
- **`toolchain-experts` is a tier-1 signal.** A repo carrying `phpstan.neon`,
  `psalm.xml`, `eslint.config.*`, `biome.json`, `.stylelintrc*`, `tsconfig.json` or
  the matching devDependency now earns it with cited evidence and it joins the `--yes`
  set. It previously sat in the universal remainder — in the repos whose configured
  analyzers are the entire reason it exists.
- **The listing-cap warning stopped over-claiming.** "Skills stop being reachable" was
  measured false on 2026-09-15: removing a description outright changed firing by
  nothing (47/50 vs 47/50, `rationale/2026-09-15-listing-eviction-probe.md`). The cost
  figure still prints — it prices the SET, and the same probe found firing does drop
  when several adjacent skills contest one territory. Overlap, not bytes.
- **Scout references recounted after the 2026-09-14 consolidation**, which halved the
  catalog and left the arithmetic behind: `picker.md` billed the exhaustive picker at
  "4 calls and 16 blocking questions" over "51 rows" (in the same paragraph that
  criticises a frozen number), its sample report offered `a11y`, `performance`, `sql`,
  `mariadb`, `stack-scan` and a duplicated `database`, and its overlap argument quoted
  "26 of 63 rows"; `relevance.md` carried the same stale sample and a "0.12 picker cut"
  this plugin never had; `flags.md` said 21 of 27 leaves ship a hook (20 do) and still
  billed `--all` at "~5 calls and ~20 questions"; `stack-relevance.md` said 22 of 26
  leaves are any-stack (23). Every one of those is now derived at run time from
  `references/catalog.md` or stated as a ratio, not frozen as an integer.
- **`package-hygiene` is 27 lines shorter.** Cut: the semver definition, "commit the
  lockfile", and an Anti-patterns section that re-explained six rules the body already
  stated — all shapes `rationale/measured-zero-shapes.md` measured at zero delta. Kept:
  the two-segment tilde trap (composer `~1.2` ≠ npm `~1.2`), the three fix lanes, the
  override-expiry rule, and the `--omit=dev` flag drift. The anti-pattern NAMES stay as
  review handles.
- **Two descriptions now carry the phrasings users actually type** — `installed-versions`
  catches "what version of X is installed" and "which PHP/Node/framework does this
  project run"; `package-hygiene` catches `npm audit` / `composer audit` verbatim.
- `installed-versions`' ecosystem reference stopped naming the downstream consumers of
  a resolved pnpm `catalog:` version as `vite`, `nextjs`, `vue3` and `react` — all four were removed as
  plugins — so it points at `web-dev`, which ships the skills that branch on a major.

## 0.7.8

### Changed
- **The scout catalog re-renders `code-review`'s description.** That plugin corrected the deny bound its description had stated as "once per file per session" when the hooks had moved to twice; this catalog is generated from the marketplace manifest, so it carried the stale figure until regenerated. No behaviour here changed.

## 0.7.7

### Changed
- **Scout catalogue regenerated** for the new `toolchain-experts` plugin, so
  `/stack-scan:suggest` can offer it to a repo that has analyzers configured. Generated
  by `scripts/generate.sh --write`; edit the marketplace entry, never the catalogue row.

## 0.7.6

### Changed
- **`design-studio` removed from every scout reference** (`signals.md`, <!-- removed-ok -->
  `stack-relevance.md`, `picker.md`, `flags.md`, `official-complements.md`): the plugin
  was retired on 2026-09-14. The two `components.json` signal rows now earn `ui-ux` and
  print shadcn's own MCP install line, which is what a configured registry actually
  calls for; the JS/web stack class lists two plugins, not three; and the `MCP servers
  added:` plan line says out loud that no plugin in this marketplace ships one today,
  while the `Beyond this marketplace` block still prints playwright, context7 and
  serena as the user's own trust decision. <!-- removed-ok -->

- `licence-scan.sh` says which lockfiles it reads. A pnpm/yarn/bun repo exited 3 with a
  message naming only `package-lock.json` and `composer.lock`, which reads as "no
  dependencies here" when the truth is "this lane cannot see yours" — those lockfiles
  carry no per-package `license` field. It now names the lockfile it found and points at
  `npm install --package-lock-only` or the package manager's own licence tooling.
  Harness case added. (Shipped in 0.7.6 with no entry; added by a second branch review.)
- `plugin-scout` catalog regenerated for the corrected `candor` and `core-suite` <!-- removed-ok -->
  descriptions (five-clause gate). Generated file, no behaviour change in the scan.

## 0.7.5

- `plugin-scout` catalog regenerated: the hindsight row now says it mines session AND
  subagent transcripts and files defects against the running plugin artifact
  (hindsight 0.9.0). Generated file, no behaviour change in the scan.

## 0.7.4

- `plugin-scout` references recounted after the 2026-09-14 consolidation:
  `stack-relevance.md` said "eight bundles", "35 eligible leaves" and "the two domain
  leaves" (there are four bundles, 26 eligible leaves and no domain leaf); `flags.md`
  said 23 of 36 leaves ship a hook (21 of 27); `official-complements.md` named
  `terse:commit` as the `/commit` overlap (dropped in candor 0.3.0). Doc-only; the
  picker and the scan read the catalog, not these numbers.

## 0.7.3

### Changed
- The bundles were rebuilt 2026-09-14 (eight → four): `picker.md`'s bundle examples and
  `any-core.md`'s global-scope pointer name `core-suite`, `workflow-suite` and <!-- removed-ok -->
  `frontend-suite`; the README's pipeline-bundle row names workflow-suite. `catalog.md` <!-- removed-ok -->
  regenerated. No behaviour change.

## 0.7.2

### Changed
- plugin-scout references name candor's terse reply mode where they named the terse
  plugin, which was merged into candor on 2026-09-14. `catalog.md` regenerated.

## 0.7.1

### Changed
- plugin-scout references (`signals.md`, `stack-relevance.md`, `picker.md`, `flags.md`,
  `official-complements.md`) suggest `design-studio` where they suggested <!-- removed-ok -->
  design-lab — theme-design and design-lab were merged into it (2026-09-14
  consolidation plan). `catalog.md` regenerated.

## 0.7.0

### Added
- **The plugin-scout and vercel-skills-scout plugins merged into this one** (2026-09-14
  consolidation plan, `rationale/marketplace-consolidation-plan-2026-09-14.md`). Both
  read the same manifests this plugin already inventories, and the plugin boundary had
  forced two byte-identical copies of the TTY picker script.
- `/stack-scan:suggest` — the three-tier marketplace suggestion with every flag
  `/plugin-scout:suggest` carried (`--yes`, `--full`, `--stack`, `--all`, `--persist`, <!-- removed-ok -->
  `--global`), plus a `--skills [query]` mode that runs the former
  `/vercel-skills-scout:suggest` — skills.sh search with provenance, preview and <!-- removed-ok -->
  explicit picks only. The two modes never combine: `--skills` beside any plugin-mode
  flag aborts, so the third-party side keeps its no-auto-install floor as a mode rule
  rather than a plugin boundary.
- Skills `plugin-scout` and `vercel-skills-scout` ship here under their old names, with
  every reference file; `scripts/pick.sh` and its harness ship once.
- The generated marketplace catalog now renders to
  `skills/plugin-scout/references/catalog.md` under this plugin.

### Changed
- Detection in the plugin-scout skill runs this plugin's own `/stack-scan:report` for
  version truth instead of checking whether a sibling is installed.
- The `--full` exclusion-by-construction is now `stack-scan` itself (the host of the
  scout), not `plugin-scout`.
- Keyword `research` added for the skills.sh mode.

### Removed (marketplace-wide)
- `pc_pick_parity` and its harness cases: with one copy of the picker there is nothing
  to keep in step.
