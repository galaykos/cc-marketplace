# Changelog

All notable changes to this marketplace are documented here. The version below
is the marketplace `metadata.version`; individual plugins carry their own
version in their `plugin.json`.

## [0.134.0] - 2026-12-29

- **Five plugins instead of 36.** `ccm-work`, `ccm-code`, `ccm-design`, `ccm-guard` and `ccm-updater` are now the only plugins here, at
  version 1.0.0, and their files in `plugins/` are edited directly.
- **Old installs move by themselves.** After the marketplace is refreshed, the next session start swaps each old plugin for the one that
  holds it now; a plugin you switched off stays off. A project that had only `laravel` gets all of `ccm-code`. Needs Claude Code 2.1.193.
  taskmaster, task-runner, overseer, approaches, code-architecture, git-workflow, debugging, testing, brain, hindsight and
  ultra-deep-research are in `ccm-work`; code-review, security, resilience, api-design, database, devops, laravel, web-dev and stack-scan
  in `ccm-code`; ui-ux, ui-libraries, craft-layer and design-kit in `ccm-design`; secret-scanning, candor, ask-ledger, skill-router and
  session-hud in `ccm-guard`; plugin-updater in `ccm-updater`. all-plugins is gone.
- **The old plugins can be brought back.** `ARCHIVE.md` names the last commit that holds them and the steps; `practice.md` lists old and
  new command names.
- The Codex edition has the same four groups, and its installer moves old entries.

## [0.133.0] - 2026-12-26

- **`ccm-updater` keeps a project's plugins current, and does nothing else.** Open a project and it updates the plugins installed there at
  local scope, from any marketplace, in the background; the next session loads them and says how many were updated. Install it once at user scope and
  it covers every project you open. "Update my plugins" or `/ccm-updater:update-plugins` runs it at once. `CC_PLUGIN_UPDATER_AUTO=off`.
  `ccm-guard` no longer updates plugins or counts outdated ones (`cc_plugin_updater_hint` is gone); it still refuses a command that accepts unread plugin changes.
- **The `ccm-*` plugins ask, they do not decide.** Every choice that affects you comes with options, what each gains and costs, and one
  recommended. With `ccm-work` on, no project file is written until you have answered a question about the request; "no questions" in the
  request skips it, `cc_clarify_gate` turns it off. Hands-off modes work only when typed. `CC_AUTOPROCEED` is gone.
  `rationale/ask-first-2026-12-26.md`.
  Gates: `scripts/ccm-edits/tests/95-ask-first.sh` and `96-updater.sh`.

## [0.132.0] - 2026-12-25

- **Three new features in `ccm-work`**, in the `ccm-*` build only:
  - **Each milestone starts in a clean conversation.** After a milestone, `/ccm-work:start --hands-off` clears the conversation and starts
    the next one with nobody typing; otherwise Claude offers it. A hands-off milestone that stops half way is asked to go on, and a
    token budget counts every session of the program. Needs a terminal and Claude Code 2.1.333; elsewhere it works as before.
    `CC_RELAY=off`.
  - **A question stops its card, not the run.** That card waits, the task board shows the question, you get a notification, and the
    cards that do not depend on it go on. What is still open is asked together before the run closes.
  - **Put-off work comes back when it is due.** A comment such as `TODO: drop once v2.0 is tagged` goes on a list, and a new session names
    it once that release (or a later one) is tagged, its date has come or its PR is merged. `CC_LATER=off`.
- `ccm-work`: a program could not close a milestone in a plain Node project while `ccm-code` was installed, because it asked for a
  framework skill that no such project has.
- `practice.md` uses the names of the `ccm-*` plugins.
  Gates: `scripts/ccm-edits/tests/90-features.sh` with two mod tests. `scripts/build-ccm.py` can now add new files.

## [0.131.0] - 2026-12-25

- **A full review of the four `ccm-*` plugins, more than 150 fixes.** They are in the `ccm-*` build only (`scripts/ccm-edits/`); the old
  plugins are unchanged. The ones you would notice:
  - **Skills load when they should.** Descriptions use the words people type ("review my diff", "split billing into a service",
    "charged twice"), and a line at session start asks Claude to check the skill list before it answers a question. The file nudge
    now covers workspaces, `compose.yaml`, GitLab CI, Terraform, Prisma and test files, and no longer spends the MUI nudge on
    `package.json`.
  - **Fewer false stops.** The ask ledger no longer wants an account of "look like Linear", or of a missing `Reading:` line when a
    session keeps no transcript. A SHA-pinned action with a version comment, and a Dockerfile stage, are no longer flagged.
  - **Broken steps work.** On Next.js `/ccm-design:in-codebase` opened a 404, and its cleanup left a line in your stylesheet. The film
    loudness check could not pass on the plugin's own music. Two guides gave commands that could not run. A run's full suite no
    longer runs again at `/ccm-work:finish`.
  - **Current facts** for React Native 0.89, Expo SDK 58, Vite 8, Inertia 3.11 live props, pgvector 1.0, Postgres 18 and MariaDB images.
  - Each README lists the guides, the arguments of every command and what can stop a tool call or a turn.
  Gates: `scripts/smoke/ccm-edits-tests.sh` (new) and `scripts/smoke/ccm-build-tests.sh`.

## [0.130.0] - 2026-12-24

- **The four `ccm-*` plugins no longer lose what the old ones do.** A comparison of both sets found text and lookups that still
  asked for the old plugins. MUI, PrimeReact, Astryx, Aceternity and MariaDB rules surface again; the observability and events
  reviews open their rubric; steps no longer take a fallback because an old plugin or version is missing; a program begun on the
  old plugins keeps its skill check; messages name plugins and paths that exist. The SOLID, YAGNI, pattern and rollout steps, the
  list of outside tools and a table of every option are back. `scripts/build-ccm.py` refuses a build where one of these returns.
  Gate: `scripts/smoke/ccm-build-tests.sh`. skill-router 0.36.2, overseer 0.17.3, taskmaster 0.69.5.

## [0.129.0] - 2026-12-24

- **ccm-work, ccm-code, ccm-design and ccm-guard are in this marketplace.** Install them as `ccm-work@cc-plugins-marketplace`
  and so on; they load from the `ccm` branch. Nothing changes for existing installs, and `/all-plugins:install` skips them:
  use one set or the other in a project. README.md, "The four `ccm-*` plugins". all-plugins 0.9.2, stack-scan 0.21.15.

## [0.128.0] - 2026-12-22

- **A four-plugin edition to try beside the current one.** `scripts/build-ccm.py` builds ccm-work, ccm-code, ccm-design and
  ccm-guard into `dist/ccm`, a marketplace of its own; nothing here changes for existing installs. README.md, "Trial: the
  same plugins as four". Gate: `scripts/smoke/ccm-build-tests.sh` installs the build into a scratch profile and drives it.
- **Faults a real landing-page run showed.** craft-layer's audit switches to dark mode for real and keeps the screenshots it
  showed; the dispatch check reads a prompt given as a file; five false alarms are gone. Details are in the changelogs of
  code-review, craft-layer, debugging, secret-scanning, security, task-runner and taskmaster.
- **command-guard removed.** Claude Code's auto mode judges destructive commands itself, and the plugin's prompts
  replaced its silent verdicts with a click. README.md, "Block destructive commands in your settings", has the
  `permissions.deny` rules to paste. No successor: `renames` maps it to `null`, so installs drop it at session start.
  Gone with it: the check for a `cd` into a missing folder, the ask before Claude edits its own settings, and
  `/command-guard:check`. The Codex edition drops it too.

## [0.127.0] - 2026-11-02

Game plugins: Unity's plugin can load beside ours, and the art checkers start running on their own.

- **unity → unity-traps 0.3.0 (renamed)** — Unity's official plugin (Unity-Technologies/unity-agent-plugin) is
  also named `unity`. `renames` maps `unity` to `unity-traps`, so existing installs migrate. The README recommends
  installing Unity's plugin alongside: ours carries the traps and the offline `.meta`/GUID checker, theirs carries
  breadth and the Unity CLI. stack-scan 0.18.2, skill-router 0.30.1, all-plugins 0.7.6, gamedev 0.1.2 and
  pixel-art 0.1.1 name the new plugin. Standing: gate for the ledger (`pc_renames_ledger`) and live names
  (`pc_scout_names`). The two plugins loaded together in one `claude -p` session (CLI 2.1.316, `--plugin-dir`).
- **unity-traps 0.3.1** — "Driving the Editor" leads with the Unity CLI used through Unity's plugin. It marks the
  `com.unity.ai.assistant` MCP server deprecated (manual notice since 2.18.0-pre.2) and keeps CoplayDev's MCP for
  Unity as the pre-6.0 alternative. Read 2026-11-02. Standing: recorded.
- **The art checkers run on their own: unity-traps 0.4.0, meshy 0.2.0, blender 0.2.0, pixel-art 0.2.0.** Each
  plugin gains a warn-only hook that runs its checker when its file kind lands, and adds what it finds once per
  context:
  - `.meta` moves and deletes under `Assets/`;
  - `.glb`/`.gltf` downloads, at 15,000 triangles and 2,048 px;
  - written `bpy` scripts, against the project's Blender version;
  - sprite sheets and Tiled/LDtk maps.

  meshy and pixel-art bracket a Bash or MCP call between PreToolUse and PostToolUse, so a `curl -o` or an
  `aseprite -b` export is seen. Standing: gate where each hook fires, by the new CI step
  `scripts/smoke/game-checker-hooks-tests.sh` (48 cases). CLAUDE.md's CI count is now 52 named steps, 50 fail-capable.
- **gamedev 0.2.0** — a new `asset-pipeline` skill takes a Higgsfield concept through Meshy image-to-3D, remesh and
  rig, Blender QA and export, and Unity import. Each handoff gets a budget and a checker. Credit caps use only
  documented commands; Higgsfield has no native cap, and `max_credits`/`batch`/`jobs wait` are not in its docs or CLI.
  Character consistency comes from references rather than seeds. Sources: `rationale/gamedev-asset-pipeline-2026-11-02.md`.
- **Visual done-gate: unity-traps 0.5.0, candor 0.11.0.** The unity skill now asks for a camera or scene capture
  and an error-free console read before scene, prefab or gameplay work is called done. candor's Stop gate gains
  clause 7, which sends that claim back when neither ran after the last Unity change and the `unity` CLI or a Unity
  MCP tool was available. Standing: gate (15 harness cases); agent-graded where no route exists.
- **Control-arm evals: unity-traps 0.5.1, blender 0.2.1, meshy 0.2.1.** Five new cases ran 5 times per arm, with and
  without the plugin, for $4.57 in total:
  - unity-traps' Unity 6.6 dictionary-serialization fact is the one measured effect: 5/5 with the plugin, 0/5
    without, +1.00;
  - the Rigidbody, Blender 5.x and Meshy cases pass without the plugin, so they are regression guards;
  - Cinemachine 3 scored 4/5 with the plugin and 5/5 without; five runs cannot tell that from a flake.

  Record: `rationale/gamedev-evals-2026-11-02.md`.
- **Branch review fixes.** A review of the branch found 20 issues, 2 high and 10 medium, and all 20 are fixed. Two
  high bugs in candor's clause 7 were reproduced: a Skill load hid a Unity change, and a write plus capture in one
  call was blocked anyway. The rest cover the unity hook missing moves from inside `Assets/`, blender's GNU-only sed,
  candor's "six clauses" description, and standing rows that over-claimed.

## [0.126.0] - 2026-10-31

A web search for third-party Claude Code plugins, skills and MCP servers covering game development, Unity,
Blender, pixel art, 2D, 3D, Meshy and Higgsfield (~65 candidates), plus four user-named repositories, folded in
under this repo's admission bar. Prose is rewritten, never copied; every kept fact was re-read against a primary
source. Mapping, verdicts and what was dropped: `rationale/gamedev-art-import-2026-10-30.md`. Nothing here is
measured against a control arm.

- **blender 0.1.0 (new)** — Blender 5.x Python API removals and renames, the headless trap (a Python error exits 0
  unless `--python-exit-code` comes before `--python`, re-measured on Blender 5.2.3), FBX/glTF export rules for
  Unreal, Unity and Godot; `check_bpy_scripts.py` (stdlib AST scan, runs without Blender) and `blender_qa.py`
  (mesh QA inside Blender, adapted from [EL4CTEO/blender-skills](https://github.com/EL4CTEO/blender-skills)
  @71d031d, MIT — upstream exited 0 on a failed check). Standing: gate for the checker's harness (22 cases; the
  in-Blender ones skip where `BLENDER_EXE` is unset, as in CI); recorded for the prose.
- **meshy 0.1.0 (new)** — Meshy AI 3D generation traps from Meshy's own MIT repos and docs: reconcile an unknown
  create, never resubmit; running tasks cannot be cancelled; files expire after 3 days; free-plan output is
  Meshy-owned under CC BY 4.0 (Terms §3.2, which the pricing page contradicts). `inspect_glb.py` checks triangle,
  texture and required-extension budgets (9 cases). Higgsfield's official plugin is an install pointer only: it
  runs a closed-source CLI on paid credits.
- **pixel-art 0.1.0 (new)** — Aseprite CLI export (option order, the `json-hash` default, tag and trim drift),
  finishing AI-generated pixel art, Tiled GID flip bits and tilesets Phaser skips with only a warning, LDtk `__`
  fields and stale auto-layer tiles; `check_sprite_sheet.py` and `check_tilemaps.py` (26 cases).
- **unity 0.2.0** — `references/2d.md`: URP ships its own Pixel Perfect Camera (never add the Built-in package),
  atlas and import settings that blur, Light2D normal maps, `Rigidbody2D.linearVelocity`; Editor-MCP and
  Unity-official-plugin install pointers. Rules from [scenario-labs/skills](https://github.com/scenario-labs/skills)
  @5d68b48 (MIT), re-verified on the 6000.3 manual.
- **stack-scan 0.18.0, skill-router 0.30.0, all-plugins 0.7.5** — the three new plugins are suggested from file
  evidence, routed at edit time, and stay opt-in for `/all-plugins:install` like the other game plugins.
- MCP servers (Blender, Aseprite, Tiled, LDtk, Meshy, Unity Editor) are install lines in each README, never a
  bundled `.mcp.json`. Not imported: the four named repositories' content (generic, broken, or BUSL-1.1), Unity's
  official plugin (Unity Companion License), every NO-LICENSE repository, and Blender Lab's GPL-3.0 MCP beyond a
  pointer.

## [0.125.0] - 2026-10-29

Nineteen steps, run 2026-10-26 to 2026-10-29, to make the plugins clearer, calmer and quicker to use. Each step
is one stacked pull request, #224 to #241 and the one carrying this entry; the plan and its before-and-after
numbers are in `rationale/improvement-plan-2026-10-26.md`. Plugin versions named below are the ones this release ships.

- **Four game-development plugins removed:** bevy, defold, ebitengine and roblox. Nothing replaces them; uninstall
  them if you have them. godot, unity, unreal, phaser, pixijs and gamedev stay (skill-router 0.29.3, stack-scan
  0.17.5 and all-plugins 0.7.4 keep their rows, scout signals and opt-in skip).
- **One place to start coding work: `/work`** (code-architecture 0.19.1). It picks a quick, spec or program lane;
  `/code-architecture:coding-task` still works and does the same.
- **Hook messages say what happened and what to do, in fewer words**, across 16 plugins. The text hooks add to each
  prompt fell from 1,202 to 808 tokens.
- **candor's Stop check lists everything a run still owes in one block** instead of one item per turn (candor 0.10.7).
- **One passing suite run per commit is reused** by task-runner 0.49.9, git-workflow 0.13.6 and overseer's accept,
  instead of being run again.
- **taskmaster asks at two checkpoints** (taskmaster 0.50.6): red-team holes and coverage findings come as one batch
  each, to accept as recommended or walk through; a blocker still gets its own question.
- **ui-ux checks UI in a browser before the turn ends** (ui-ux 0.32.2): a UI file changed and not looked at in a
  browser since sends the turn back once. `CC_UI_CHECK=warn` only prints; `off` turns it off.
- **Comments cut to what a reader needs** in scripts, hooks, plugin scripts, shared blocks and templates; behaviour
  unchanged, and the history kept in `rationale/derivations/`.
- **One vocabulary:** a "Words we use" glossary in the README, plain README openings and skill descriptions, and a
  check that warns on a term the glossary does not define.
- **For maintainers:** CLAUDE.md went from 446 to 199 lines; its reference material is now the `repo-gates` project skill.
- **Review findings quote the code, and the quote is checked** (code-review 0.34.4); candor's Stop check blocks a
  quote found in neither the cited file nor its committed copy (candor 0.10.7).
- **What a run cost, beside its result:** a process-cost line after `/task-runner:run` (task-runner 0.49.9) and
  overseer's milestone accept (overseer 0.7.5), which also gains a five-line resume (`/overseer:resume`).
- **`/candor:level newcomer`, `expert` or `on-call`** sets replies for who is reading (candor 0.10.7).
- **Vetted outside tools in the scout** (stack-scan 0.17.5): rtk (its engine is BUSL-1.1, not open source), NVIDIA's
  SkillSpector and designlang, offered with licences read on 2026-10-29 and never installed; `--skills` runs
  SkillSpector on a pick before install when it is on PATH.

## [0.124.0] - 2026-10-26

Three more inputs reviewed in full; mapping and verdicts in `rationale/video-taste-import-2026-10-26.md`.
Nothing imported is measured against a control arm.

- **design-kit 0.12.0 — `/design-kit:film`**, a product film from a brief (HyperFrames, Remotion or a
  hand-rolled `seek(t)` page; music, sfx or voice; X, 16:9, 9:16), implementing a "Motion Studio" brief the user
  supplied, with pipeline facts from the 703 prompts in
  [yihui-dev/awesome-opus5-5-videos](https://github.com/yihui-dev/awesome-opus5-5-videos) @92aee2f (none reproduced).
  `scripts/film.py` checks it by script: facts tracing, holds, beat sync, contrast, palette, safe area, overlaps,
  probes, loudness, pops; a synthesized beat grid and a beat detector. Standing: gate for `film.test.sh`'s 19 cases,
  of which the 5 ffmpeg ones skip where ffmpeg is absent and were not run here. design-kit:motion's X MP4 now opens
  on the loaded frame, since X uses frame 0 as the thumbnail.
- **stack-scan 0.16.0** — plugin-scout points at Remotion's and HyperFrames' own agent skills, with Remotion's
  company-licence threshold (over 3 employees).
- **craft-layer 0.59.1** — one sameness tell from [madebymustafa/design-taste](https://github.com/madebymustafa/design-taste)
  @c4a6bff (MIT): cards nested inside cards. Its genre packs prescribe what `sameness-fingerprint.md` lists as
  category defaults, and its craft skills restate ui-ux, craft-layer and resilience, so nothing else was imported.
- **skill-router 0.28.1** — routes `**/.design-kit/film/**` to the film skill.

## [0.123.0] - 2026-10-26

Two external skill repositories reviewed in full and folded in under this repo's admission bar, plus two house
rules. What was kept, cut, verified and dropped, skill by skill, is in `rationale/gamedev-design-import-2026-10-26.md`.
Nothing imported is measured against a control arm.

- **Ten new game plugins, one per engine plus an engine-agnostic one** — `godot`, `unity`, `unreal`, `roblox`,
  `bevy`, `defold`, `ebitengine`, `phaser`, `pixijs`, `gamedev` — distilled from
  [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills)
  @184b72b (Apache-2.0): 76 upstream skills became 17, keeping only inverted version facts, footguns, hard platform
  limits and six checker scripts with their tests (`check_godot_project.py`, `check_unity_project.py`,
  `check_defold_project.py`, `check_ebitengine.py`, `check_steam_build.py`, `asset_report.py`; 171 test cases, each
  suite CI-globbed). Genres, generic disciplines, pygame, LÖVE and the router were cut. Plugins shipping a copied
  script carry `LICENSE` and `NOTICE`. Standing: gate for the scripts' harnesses; recorded for the prose.
- **design-kit 0.11.0 — `/design-kit:motion`,** migrated from `design-to-motion` in
  [elayadesign/ai-design-skills](https://github.com/elayadesign/ai-design-skills) @a2735a3 (MIT). Its sibling
  `landing-page-design` was not imported: craft-layer's offer contract already carries its strategy half, and its
  visual half (Geist mandated, Inter banned, no gradients, fixed hexes, invented copy) contradicts house doctrine.
- **Copy that explains the layout is a layout defect** — ui-ux 0.31.0 (`/ui-ux:build`, `ui-ux-engineer`,
  `ui-ux-reviewer`), design-kit's design skill, craft-layer 0.59.0's `information-design`: cut taglines, helper text
  and secondary labels, fix the hierarchy instead; input labels, required formats (WCAG 3.3.2), errors, units and
  legal copy stay. Standing: agent-graded through `ui-ux-reviewer`; recorded elsewhere.
- **approaches 0.12.0 — the pick elevates UX, DX and AX without breaking anything.** The trade-off table gains a
  UX · DX · AX column, and a candidate that trades one for another is surfaced as the user's call. Standing:
  agent-graded.
- **Installs stay per project.** `all-plugins` 0.6.0 skips the game plugins like prompt-coach (gate: its harness);
  stack-scan 0.15.0 adds a scout row and a `--full` Game class per engine; skill-router 0.28.0 routes engine files
  only beside the engine's own manifest. craft-layer also gains the three.js facts the import surfaced.
- **Repository:** `gamedev` joins the keyword taxonomy; 18 owns nouns join the lane vocabulary; the context-budget
  baselines gain the ten new plugins only (always-on total 12,254 of the 12,800 ceiling).

## [0.122.0] - 2026-10-06

Design and motion facts found while reviewing [freshtechbro/claudedesignskills](https://github.com/freshtechbro/claudedesignskills)
@1da73feb (MIT, © 2025 Claude Skills Project), each re-verified against npm, the package source or the vendor's docs on 2026-10-06 and rewritten
here, not copied; credited in the plugin CHANGELOGs, not the READMEs. No skill, plugin or description was added. The
skill-by-skill mapping, every re-verified fact and the phrase-overlap check are in `rationale/design-skills-fold-2026-10-06.md`.

- **ui-ux 0.30.0 — motion 14 and the motion traps.** motion 14.0.0 stamps and `framer-motion-3d`'s replacements; five
  ScrollTrigger traps; anime.js 4.4's breaking changes and its free `splitText()`/`scrambleText()`; an animated counter
  renders its final value; React Bits, Magic UI and jsrepo install facts in `registries.md`; `/ui-ux:build` takes an
  explicit conventional look as a decided direction. Standing: agent-graded through `ui-ux-reviewer` for the motion and
  registry rules; recorded for the conventional-look rule.
- **craft-layer 0.57.0 — three.js, glTF and runtime facts.** `THREE.Timer`, `PCFSoftShadowMap`, fiber's React-minor cap,
  `invalidate()` under demand rendering, Text3D's `height`/`depth`; a new compressed-glTF reference; postprocessing's moving
  bound on three; dotLottie's and Rive's runtime WASM in the tier-5 budget with self-hosting and CSP; lottie-react 3, Spline
  2.0.71, Vanta; Locomotive 5 and ScrollSmoother; a route-swapper section; AOS and vanilla-tilt. Standing: recorded;
  agent-graded for the reviewer and audit rows.
- **ui-libraries 0.3.0 — Magic UI and React Bits under Aceternity's rules,** with two library-map rows; the skill's
  description is unchanged. Standing: agent-graded.
- **skill-router 0.24.0 — `jsrepo add` routes shadcn's skill, Magic UI and React Bits installs also route Aceternity's,
  a `locomotive-scroll` import routes scroll-orchestration.** Standing: gate (`route.test.sh`).
- **resilience 0.8.0 — web-vitals' `on*` API,** `onFID` removed in v5, INP in place of FID. Standing: agent-graded.
- **Repository — three staleness-detection gaps recorded, not built,** in `scripts/check-doc-staleness.sh`'s header and the
  `digest-refresh` project skill: `--live` runs only by hand (CI runs the age check alone), `npm:` is the only stamp tail
  read, and a versioned docs URL is never probed for the next version. A scheduled check would be detect-only.
- **Unmeasured:** whether any of these facts changes what the model writes, builds or installs. No eval with a control arm
  covers them. No context-budget baseline moved.

## [0.121.0] - 2026-10-05

Four pieces of [leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) at ce26fc25 (MIT, © 2026 Leonxlnx),
rewritten here rather than copied and credited in the READMEs of code-review, craft-layer, ui-ux and ui-libraries, plus
the review fixes from #192. The skill-by-skill mapping, the conflicts left on this marketplace's side and the
measurements are in `rationale/taste-skill-fold-2026-10-05.md`.

- **code-review 0.30.0, stack-scan 0.11.3 — a write that would lose code to a placeholder comment is refused.** `scan.sh`
  denies a `Write`, an `Edit`/`MultiEdit` or an overwriting Bash heredoc (`cat > f`, `tee f` without `-a`) over an existing
  file only when both hold: a non-blank line of the replaced text (the file on disk, or the `old_string`s) is gone from the
  new text, AND a new placeholder comment appears (`// ... existing code ...`, `{/* ... existing JSX ... */}`,
  `<!-- ... rest of the template -->`): a comment an ellipsis opens or closes that holds a listed phrase and then only
  filler such as `unchanged`, `remains the same`, `remain unchanged` or `goes here`, so a TODO or a prose sentence around a listed phrase does not count. For an `Edit` two comparisons must agree that the placeholder is new — the whole file
  after the edits against the file on disk, and the `new_string`s against the `old_string`s; over 1 MiB, or when the file
  holds no copy of an `old_string`, the old/new comparison decides alone. A pure addition, a new file,
  an appending heredoc and a `Write` over a file over 1 MiB are never refused; a placeholder in a new or empty file and an
  ellipsis-only comment warn. Its own switch, `CC_ELISION_GUARD=off` or the `/config` option `cc_elision_guard`, turns
  off the deny only — the warning stays — and `CC_COMMENT_GUARD=off` leaves it on; two denies per file per session on a budget of its own. Measured on
  2026-10-05 with the hook's own counter: owner corpus files=14584 matches=3 genuine=3 false-positives=0, system corpus
  files=1992 matches=0 genuine=0 false-positives=0 (its one committed placeholder, "(rest of the file remains the same
  until …)", is a miss: "until …" is not filler), a replay of 4,758 pairs of consecutive real git revisions drew 0
  denies, and ellipsis-only comments warned in 2 owner and 8 system files. Added time, median of 20 runs: +1 ms on a Bash
  call that writes nothing (19 ms → 19 ms), +22 ms on a `PostToolUse` `Write` with no warning pending, and +1,381 ms
  (252 ms → 1,633 ms) on the worst case measured, a full-file `Write` over a 1 MiB backtick-dense `.ts`. Still missed, as
  stated in code-review's CHANGELOG: wording outside the pinned list, an ellipsis glued to a name or bracketed, a listed
  phrase not at the body start or followed by anything but filler, a placeholder trailing code, a doc-comment line, a placeholder
  inside a multi-line string, an `Edit` whose `new_string` opens by closing a template literal; and after two denies per
  file the write lands with only a warning, so code can still be lost. One stated refusal, pinned and seen in neither
  sample: placeholder-shaped text inside a string the tracker misreads, in a write that removes a line. Standing:
  **gate** — `plugins/code-review/scripts/__tests__/elision-guard.test.sh` runs in CI's plugin-harness step. stack-scan's scout catalog carries code-review's new description.
- **craft-layer 0.56.0, ui-ux 0.29.0 — a redesign keeps what users and systems rely on.** `/craft-layer:craft` detects an
  existing site and defaults to `keep-brand` unless the brief asks for a new look, records the concrete URL slugs, anchors,
  nav labels, form fields, analytics IDs, logo and legal copy in `<project>/.craft-layer/preserve.json`, and asks before
  changing any of them inside the concept fork's existing call; `craft-reviewer` checks the build against the file. A
  kept brand's echoed accent and families no longer fail the accent and font gates. `/ui-ux:build` and `ui-ux-engineer`
  carry the never-change rule for any existing page. Standing: agent-graded, except the `Brand echo:` exemption (gate).
- **craft-layer 0.56.0 — nine more category-default tells and seven layout floors.** Scroll cues, decorative status dots,
  version footers, city/time/weather strips, pills over photographs, invented photo credits, a hairline under every list
  row, grey-track progress bars and poetic section labels join the sameness fingerprint (agent-graded; the worded scroll
  cue is a copy-lexicon gate row). The craft audit measures headline lines, CTA position, nav lines, section polarity and
  empty grid cells into `layout-floors.json`, and `craft-reviewer` judges seven floors against the concept's argument —
  report-only, never failing the audit alone; the fixture proof runs locally and SKIPs in CI, which has no Chromium.
- **ui-libraries 0.2.0, skill-router 0.23.1 — an organisation's own service uses its official design system.** For a
  GOV.UK service, a US federal `.gov` site, a Shopify app, an IBM product or an Atlassian app, `component-libraries` makes
  the official package required, above "do not install one unasked"; a lookalike brief never installs a restricted
  system. `library-map.md` gains GOV.UK Frontend, USWDS, Polaris, Carbon and Atlassian rows with versions and use
  restrictions read from the official sources on 2026-10-05; skill-router routes their quoted imports. ui-libraries'
  always-on baseline moved +37 tokens (408 → 445), the only baseline this release moved. Standing: agent-graded
  (`component-libraries` §1); the library-map restrictions recorded; the router row pinned by `route.test.sh`.
- **Review fixes from #192 — code-review 0.30.0; candor and command-guard doc-only, not bumped.** `density.sh`'s refusal
  names `COMMENT_DISCIPLINE_CEILING_TENTHS` for a heavier house style, its ending unchanged; the 50-line short rule says
  non-blank lines everywhere it is stated; `comment-discipline`'s keep list names an example for a genuinely non-obvious
  call; candor's README says the preamble is bounded in bytes; command-guard's 0.8.4 notes claim only verdicts that
  differ between 0.8.3 and 0.8.4; `scripts/smoke/hook-guard-tests.sh` runs its no-jq case on all five reminder hooks.
- **Unmeasured:** whether any of these rules changes what the model writes, builds or installs. No eval with a control
  arm covers them.

## [0.120.0] - 2026-10-05

- **code-review 0.25.0 — the comment hooks judge Bash heredocs and installers' own scripts.** `scan.sh` and
  `density.sh` now run on `Bash` and judge a `cat` / `tee` heredoc as a `Write` of its body: two denies per file
  per hook, shared by a `Write` and a heredoc. `migrations/` is judged in every project; `scripts/*.sh`, `templates/` and `plugins/*/hooks/` are exempt
  only inside a plugin-marketplace repository, and `build/` only at the project root. **An installer now sees comment
  denies on files that were skipped until this release.** A generated-file marker must be an anchored form, not any
  "generated by" substring. Not judged: interpreter writes, `echo` / `printf` and `sed -i` content, `cp` / `mv`, a
  path held in a variable; the plugin's README has the full list. Each hook start costs about 18 ms on a Bash call
  that writes nothing, four starts per call (Darwin arm64, 20 runs; the plugin's CHANGELOG has the tables).
  Standing: **gate** — `scripts/smoke/comment-discipline-hook-tests.sh` and `comment-density-tests.sh` are CI steps.
  Unmeasured: whether these rules change what the model writes; no eval with a control arm covers them.
- **code-review 0.26.0 — a stricter comment ceiling, 0.3 prose comment lines per code line, counted per language and compared
  exactly, now also on short files and on shell, SQL and CSS; stack-scan 0.11.2 carries the new figure in plugin-scout's catalog.**
  A project that documents every public API raises it with `COMMENT_DISCIPLINE_CEILING_TENTHS` (at 5, still 13% to 30% of the
  Python, Ruby and JDK library files measured are refused); 4 restores only the old number.
- **code-architecture 0.17.0, code-review 0.27.0, debugging 0.6.0 — rules folded from dietrichgebert/ponytail v4.10.0 (MIT), rewritten,
  nothing pasted:** a reach order before new code, ranked proposals and a `net:` close for `/code-architecture:yagni`, a
  "Reinvented shelf" smell, a counted `shortcut:` comment form, and a bug fix that weighs every caller of the function it touches. code-architecture's and
  code-review's CHANGELOGs have the detail; the effect on what the model writes is unmeasured.
- **code-review 0.28.0, code-architecture 0.18.0, debugging 0.7.0, git-workflow 0.10.0, hindsight 0.12.0, taskmaster 0.47.0,
  task-runner 0.43.0 — rules folded from mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock), rewritten, nothing pasted:** a
  mysterious-name smell; a three-condition test before a decision record; a repo's CONTRIBUTING or coding-standards doc named
  as a convention source (naming, structure, idiom — never comment volume); depth and a written glossary; a repro that asserts
  the reported symptom, is shrunk, weighs rival explanations and lands at a replaying seam; PR evidence and a reversibility
  line; a proposed lint/CI check as a harvest destination; expand–migrate–contract cards; a contradicted prompt, a background
  lookup and a third-party questionnaire in grill; a done-when in every dispatch. Each plugin's README credits the source; the
  effect on what the model writes is unmeasured.
- **The comment rule reaches further — candor 0.6.3, skill-router 0.23.0, approaches 0.11.1, design-kit 0.9.3, security 0.12.3;
  code-review 0.28.0 and code-architecture 0.18.0 amended:** candor's first move ends "Add no code comment unless it states
  what the code cannot; a CLAUDE.md house style wins", reaching every subagent; the system-architect agent gets a Code shape;
  `.php`, `.tsx`, `.jsx` and `.vue` edits route `low-cognitive-load`; `/code-review:review` and the `code-reviewer` agent grade
  the comments a diff adds; `density.sh`'s deny names call order; five places in approaches, design-kit and security stop asking
  for a comment the rule forbids. Only candor's dynamic token baseline moved (+22). The effect on what the model writes is
  unmeasured.
- **code-review 0.29.0 — the comment hook reads leaders per language, stops refusing code it misread, runs in one pass, warns
  on six more shapes.** `//`, `/* */`, `#` and `-- ` count only where the file's language has them, and a `*`-led line only
  inside a `/*` block, so shell `*)` arms, C pointer statements, Python's `**kwargs):` and example code after `@example`, in a fence or in Rust `///` are
  no longer refused. Written whole, 889 of 14,584 files from the author's repositories are refused instead of 1,376, and 501
  of 1,992 system and standard-library files instead of 576, with no file newly refused in either. A write holding a run of 4,000
  comments takes 0.25 s instead of 9.64 s. Padded tags, restating docstrings, commented-out markup, comment paragraphs, region
  markers and authorship stamps warn and never deny; the deny categories and every message string are unchanged. code-review's
  CHANGELOG has the tables and what is still missed; the effect on what the model writes is unmeasured.
- **Shared blocks and chassis templates: comments cut to contract and limits, reminder steps named — api-design 0.11.1,
  approaches 0.11.1, ask-ledger 0.3.1, brain 0.4.3, candor 0.6.3, code-review 0.29.0, command-guard 0.8.4, craft-layer 0.55.1,
  database 0.11.3, debugging 0.7.0, design-kit 0.9.3, devops 0.9.3, git-workflow 0.10.0, hindsight 0.12.0, laravel 0.10.1,
  resilience 0.7.7, secret-scanning 0.10.3, security 0.12.3, skill-router 0.23.0, task-runner 0.43.0, taskmaster 0.47.0,
  testing 0.12.3, ui-ux 0.28.1, web-dev 0.10.2.** Each source file keeps one source line and one pointer. The six
  `templates/blocks` files keep, per function, a contract, a constraint and (in five of the six) a `Misses:` line; the
  reminder and boost hook templates keep their fail-open line, off-switch lines and at most one why-line per step. Every cut
  line moved verbatim to `rationale/derivations/templates-and-blocks.md`. A scripted literal swap re-pasted the blocks into 44
  hand carriers and `generate.sh --write` regenerated 8 hooks and 10 agents. bash's own parser, comments ignored, reads the 44
  carriers and the 3 boost hooks as the same code as before at that step (the plugin-code bullet below then refactored 11 of them;
  bash 3.2; a pure reformat would also read SAME — a line diff of those 47 files shows every changed line is a full-line
  comment or blank). The reminder template names its seven steps as functions; `scripts/smoke/hook-guard-tests.sh` pinned their off-switch, refusal and stale-marker paths first and passes on
  the 5 regenerated reminder hooks, and a differential run of the old against the new hooks over CC_REMIND × phase-sentinel ×
  TMPDIR-marker matrices found 0 divergences in 263,500 old/new pairs (stdout, exit status and marker state compared); bash 5
  and hooks firing in parallel were not tested. The worker template and its 10 agents add required call order to the
  docblock facts a signature cannot state, a prompt change whose effect is unmeasured. git-workflow's branch-completion
  scratch table cites carriers by name, not line. No context baseline moved.
- **Plugin code: comments cut to contract and limits, derivations to `rationale/`, banners named behind pins (8 plugins) —
  skill-router 0.23.0, ui-ux 0.28.1, craft-layer 0.55.1, candor 0.6.3, command-guard 0.8.4, secret-scanning 0.10.3,
  security 0.12.3, taskmaster 0.47.0.** 45 shell files (hooks, scripts, tests, eval scaffolds; taskmaster only its preview-guard twin)
  keep a contract line per file, plus off-switch and `Misses:` lines where it reads one or had a residual; every cut line
  moved verbatim to
  `rationale/derivations/plugin-<name>.md`, seven new files an install does not contain. 11 hooks now name what a comment
  explained: `MARKER_TTL_MIN` and `MAX_BASH_TARGETS` where they swept markers or capped Bash targets, candor `gate.sh`'s clause
  functions and six constants, skill-router `route.sh`'s steps, command-guard `destructive-guard.sh`'s families. Each path was
  pinned first by new tests (10 `*-pins.test.sh` files) that passed on the old and the new code, and a run of the old against
  the new hooks found 0 divergences in 1,807 input pairs across the 11 (output, exit status and every file left behind
  compared). The other 34 changed files parse to the same code as before (bash 3.2's parser, comments ignored). Limits now
  written down, behaviour unchanged: command-guard's unanchored allow-file lines, a plain `rm` of a config and an MCP
  `apply_patch`; skill-router's `CC_ROUTE=off` also stops the next-prompt flush. Not tested: bash 5, and hooks firing in
  parallel. The JS, TS, Python and PowerShell files in these plugins are untouched. No version and no context baseline moved.
- **command-guard 0.8.4, secret-scanning 0.10.3 — guard gaps closed: destructive-guard judges a command run through `env`,
  behind any git global option, and a `git clean` whose `-n` is `-e`'s argument; secret-scanning scans `NotebookEdit`
  cells.** `env rm -rf /`, `env -i terraform destroy`, `git -P push --force` and `git clean -fdx -e -n` used to pass and now
  get their bare form's verdict. `scan.sh` denies a secret in a notebook cell as it denies one in a `Write` (a cell delete is
  not scanned), and `unicode-scan.sh` reads the notebook a `NotebookEdit` wrote. False refusals removed on the way:
  `sudo -u bob grep "rm -rf /" f` was denied and passes, `git clean --exclude=foo -f` was denied and asks, and
  `git clean -fdx --dry` was denied and is read as the dry run it is. Stricter on the way: `git clean -f -x` and
  `git clean --force -x` are denied where they asked, `sudo -n git clean -fdx` where it passed, quoted prose that spells the
  `-x` form (`gh pr create --body "run git clean -f -x to reset"`) where it asked, and `env -i bash -c 'echo "rm -rf /"'`,
  as `bash -c 'echo "rm -rf /"'` already was; command-guard's CHANGELOG has the full list. Still refused, as before: a wrapper
  named by path other than `env` (`/usr/bin/sudo -u bob grep "rm -rf /" f`) and a reader behind an unlisted wrapper option
  (`sudo -R /x grep "rm -rf /" f`). Still missed: a `-C`/`-c` value holding a space, `env -S'…'` with the string glued on, an
  unlisted wrapper option whose value names a reader, and `bash -c "git -P push"`; command-guard's CHANGELOG has the list.
  Standing: **gate** — `destructive-guard-pins.test.sh`, `scan-hook.test.sh` and `unicode-scan.test.sh` run in CI's
  plugin-harness step. No context baseline moved.
- **Gap fixes before merge:** code-review's generated-file check strips a BOM under a UTF-8 locale and `debt-scan.sh --age` reads what its counts read; testing's protect-tests skips relative targets in any command holding a `cd` word, quoted included;
  command-guard reads `--e`/`--ex` as `--exclude`, prints its own `--version` and finds devops's `plan-audit.sh` on an install; candor and skill-router pins run from an install; `/task-runner:run` deletes stale gate passes (recorded); docs corrected in candor, skill-router, code-review, code-architecture, secret-scanning, web-dev and git-workflow.

## [0.119.0] - 2026-10-01

Follow-ups to 0.118.0's hook work. Each plugin named below that keeps a CHANGELOG carries its own entry
(security and git-workflow keep none).

- **A write after a lone `&` is read.** The shared Bash-write parsers did not end a command at a lone `&`, so
  `echo x & sed -i s/a/b/ f.json` returned no written file and the guards stayed silent, while words after a `&`
  could be read as `sed`/`tee` operands and draw a false ask. Both blocks now end a command there; a `&` that is
  part of `&&`, `&>`, `>&`, `<&` or `|&`, or quoted, is not a lone one. `cmd |& tee f` is read, and a `-`-led
  file after `sed … --` or `perl -i` is returned. The content guards now read text written after a backgrounded
  command, and no longer judge a heredoc body as the content of a file a later command on the same line writes.
  Patch releases: code-review, command-guard, database, devops, secret-scanning, security, skill-router,
  task-runner, testing. Still not read: a `>& file` redirect, a bare `-x` operand, and a command a `&` inside
  `$(( ))` or `${ }` ends early. Standing: **gate** — `scripts/smoke/bash-write-targets-tests.sh` runs both case
  tables against each template and every copy.
- **command-guard 0.8.3 — a write to its allow-file through a differently-cased Write/Edit path is denied.** The
  check matched the file's name case-sensitively; on a case-insensitive filesystem a differently-cased path names
  the same file. The match is now case-insensitive for ASCII letters. Found by reading, not seen exploited. Not
  caught on the write path: an MCP write tool other than the two matched by name, `NotebookEdit`'s
  `notebook_path`, and a non-ASCII spelling the filesystem folds to the name.
- **Two descriptions say what is true.** design-kit's calls its five entries skills (0.9.1). command-guard's
  says its allow-file is "guarded from agent writes" where it said the agent "cannot edit" it. The marketplace
  manifest, the root README and stack-scan's scout catalog (0.11.1) carry the same strings.
- **candor 0.6.2** — no behaviour change: the SubagentStop gate's header states what a probe measured about
  hook-injected context in a subagent's transcript (it lands as attachments, never as a user entry; 2.1.286, one
  run), in place of an unknown.
- **git-workflow 0.9.2** — branch-completion's scratch inventory no longer claims a `.gitignore` drop for
  `taskmaster-docs/` that no skill makes, and its line citations follow the edits above.
- Not in this release: design-kit's hand-off from a chat pick to the in-codebase skill still leaves the board's
  text edits unread. Three attempts each exposed a further problem; it needs a design pass across both skills,
  the unread-pick notice and `dk.sh`.

## [0.118.0] - 2026-10-01

Hook work since 0.117.0. Each plugin named below that keeps a
CHANGELOG carries its own entry with the detail (security and git-workflow keep none); this is what an
installer notices.

- **Write guards see files written through Bash (PR #185).** The host steers file writes through Bash
  (`cat > f <<EOF`, `tee`, `>>`, `sed -i`), and five guards matched the write tools only: command-guard's
  config-guard, security's write-scan, database's destructive-SQL guard, devops' workflow-guard and testing's
  protect-tests. Each now also matches `Bash` and judges the files or text such a command writes. Not caught, in
  every one: interpreter writes (python `open()`, php `file_put_contents`), `cp`/`mv`/`install` destinations,
  `{ …; } > f` groups and a path held in a variable.
- **candor judges a subagent's hand-back (PR #185).** A subagent's report is its `SubagentHandback` call, not its
  closing text; the SubagentStop gate now reads that report.
- **Every declared off-switch is a `/config` option (PR #186).** Each off-switch a plugin declares is also a
  plugin option under `/config` (or `/plugin configure <plugin>`), with the same default. The environment variable still
  overrides its option. **An interactive `/plugin install` now shows a Configure dialog for these options. It is
  optional and does not block the install: Esc keeps the defaults. `claude plugin install` from a shell never
  prompts.**
- **Hook state moved out of your repo (PR #186).** When the host sets `CLAUDE_PLUGIN_DATA`, candor, code-review,
  skill-router, testing and ui-ux keep their markers under `${CLAUDE_PLUGIN_DATA}/<project-key>/<plugin>/`
  instead of `.claude/<plugin>/`. An existing in-repo directory is left in place; without the variable nothing
  moves.
- **`scripts/run-evals.sh` (PR #186)** runs one plugin's eval suite against a no-plugin control arm under a cost
  cap, behind `RUN_EVALS=1`. Maintainer path: no CI step runs an eval with it; its plumbing harness is a CI step.
- **`sed -i` and `perl -i` through Bash are read correctly.** The shared parser ten hooks carry took the LAST word
  of such a command as the file, so `sed -i 's/a/b/' tsconfig.json 2>/dev/null` named `2>/dev/null`. It now
  returns every file the command edits, never a redirect word, and recognises GNU `--in-place[=SUF]` and BSD
  `-I`. Patch releases: code-review, command-guard, database, devops, secret-scanning, security, skill-router,
  task-runner, testing. Still not read: a globbed operand, a `\` line continuation, sed or perl reached through
  another word (`gsed`, `xargs`, `find -exec`), and a dot-named file right after a bare `-i` when another file
  follows. Standing: **gate** — `scripts/smoke/bash-write-targets-tests.sh` runs one case table against the
  template and every copy, as its own CI step.
- **command-guard 0.8.1 — two splitter bypasses closed (PR #187).** A backslash inside single quotes, on every
  platform, and a blank line under macOS's awk each let a command run unjudged behind a segment led by a reader.
  Its own CHANGELOG entry has the detail.
- **command-guard 0.8.2 — reading its allow-file is no longer blocked.** A Bash command that names the allow-file
  passes when every part of it is a pure read (`cat`, `head`, `tail`, `wc`, `grep`, `stat`, `ls`, `file`, `diff`,
  `cmp`, or a read-only `git log`/`show`/`diff`/`blame`/`grep`/`ls-files`/`cat-file`), redirecting only to
  `/dev/null` or a descriptor. Everything else naming it is denied. Two rules got stricter: the reader list is
  closed, so `less`, `more`, `jq`, `yq`, `rg`, `sort`, `uniq`, `tree`, `echo` and `printf` naming the file used
  to pass and are now denied (use `cat` or `grep`); and a chained step that is not itself a pure read
  (`cat <file> || echo none`) now denies the whole command.
- **candor 0.6.1 — the level commands and the badge see the `cc_terse` option.** `/candor:level`, `/candor:check`,
  `scripts/measure.sh` and the statusline reported a level set only through `/config` as unset while the hooks
  applied it. They now resolve it the way the hooks do. Not seen by them: an option saved through a `--settings`
  file, a managed drop-in, or a symlinked settings file. A resumed subagent that ends without a new hand-back is
  now judged on its closing text instead of the earlier hand-back.
- **git-workflow 0.9.1** re-points the line citations in branch-completion's scratch inventory to where these
  edits moved them. No behaviour change.
- **design-kit's README calls its five entries skills** (they stopped being commands in 0.8.0). Doc-only, no
  release.

## [0.117.0] - 2026-09-29

On Claude Code 2.1.193 or later, stale installs of removed or merged plugins now clean themselves up.
`marketplace.json` gains a `renames` map and `forceRemoveDeletedPlugins: true`: at the next session start Claude
Code moves an install of a merged plugin to the plugin that absorbed it and uninstalls one whose plugin is gone,
with no command to run. The flag is a standing policy: any plugin this marketplace drops later is uninstalled at
its users' next session start.

- **Update Claude Code to 2.1.193 or later before your next session.** `renames` needs 2.1.193 (documented);
  2.1.191 ignores the map but honours the flag. Measured on 2.1.191: a plugin mapped to a successor is uninstalled
  and the successor is **not** installed, so you end with neither; a `null` one is uninstalled. If you cannot
  update, install each successor yourself — the 20 non-`null` pairs in `renames`. Where a removed plugin still
  shows `failed to load` on a CLI whose flag did not fire (2.1.81 did not, in an unauthenticated session),
  0.116.0's `claude plugin uninstall <name>@cc-plugins-marketplace` still applies.
- **What happens to an old install on 2.1.193 or later.** `renames` has 81 entries. 20 name the plugin that
  absorbed the old one (`nextjs` → `web-dev`, `fresh-take` → `approaches`, …): the install is replaced by its
  successor, and if the successor is already installed you keep one copy, not two. 61 are `null`: no successor is
  installed for you, and the old install is uninstalled. Measured on 2.1.282 in user scope, unauthenticated `-p`
  sessions (project, local and managed: documented, not measured). The old cache directory is left on disk. Per
  the docs the rewrite and the uninstall also edit project settings, so a team's committed `.claude/settings.json`
  `enabledPlugins` changes at its first session start on 2.1.193 or later: commit that diff.
- **Some `null` plugins have a home you install yourself:** `/plugin install <home>@cc-plugins-marketplace`. It is
  not automatic because a successor is installed without asking, and these homes register a blocking hook (a Stop
  gate or a PreToolUse deny/ask) the old plugin lacked — `a11y` → `ui-ux`, `comment-discipline` → `code-review`,
  `dev-env` → `devops`, `mariadb` and `sql` → `database`, `orchestration` → `task-runner`, `reuse-guard` →
  `code-review`, `terse` → `candor`, `taskman` → `taskmaster` — or because the move went through a chain:
  `grill-me` → `taskmaster`, `docs-upkeep` → `api-design`. The reason column of `scripts/removed-plugins.tsv` says where every other removed plugin went.
- **Retired suites (0.116.0).** Measured on 2.1.282, including a replay with the real `core-suite`: the flag
  uninstalls the suite at session start and keeps the members it installed, installed and enabled. But `claude
  plugin prune --dry-run` lists those auto-installed members as no longer needed, so a later `claude plugin prune
  -y` would remove them. Run `claude plugin install <member>@cc-plugins-marketplace` once for each member you want
  to keep; it marks the member manually installed and prune leaves it alone.
- **If a session reports `Plugin "<name>" not cached`,** run `/plugin install <successor>@cc-plugins-marketplace`
  once. The docs give that advice for git-hosted marketplaces such as this GitHub one; measured on a local git
  server with 2.1.282, the window closed at the next session start. GitHub hosting was not measured.
- **One ledger for removals: `scripts/removed-plugins.tsv`.** One row per plugin git history deleted — name,
  successor or `null`, date, which removed-reference list holds the name, and why. The `renames` map is generated
  from it, and `pc_removed_refs` now reads its name lists from it instead of two hardcoded lists. A successor is
  named only when one plugin absorbed the removed one and registers no blocking hook the removed one lacked,
  because the host installs a successor without asking. Standing: chain resolution is **gate** — `claude plugin
  validate --strict` at the pinned 2.1.282 fails a `renames` chain that does not resolve; the map matching the
  ledger and no `renames` key naming a still-listed plugin are **gate** too (the renames-ledger check below). The
  successor rule is **recorded**.
- **design-kit 0.8.0 — the five slash entries are now the skills themselves.** `slides`, `design`, `in-codebase`,
  `system` and `artifact` each shipped as a command and a skill of one name, and the command hid the skill's
  description. The command files are gone; `/design-kit:<name> <args>` works unchanged and the listing shows each
  skill's own "Use when" line. A skill's Entry section is for starting a new deck, board, render, extraction or
  artifact, and tells the model to skip it on a mid-task load (**recorded** — nothing checks it).
- **taskmaster 0.45.5 — `/taskmaster:brainstorm` is the command alone.** The brainstorm skill was folded into its
  command, which now carries every section; the hand-off still runs `/taskmaster:task` with the design doc. The
  plugin no longer lists two brainstorm entries.
- **`pc_removed_refs` reads the ledger.** Its two plugin-name lists now come from `scripts/removed-plugins.tsv`
  (prose_match `plug`, `moved`, `both` or `no`); a before/after run over 1,160 probe files flagged exactly the same
  lines. An unreadable, empty or malformed ledger fails closed, naming its path and line. Standing: **gate**
  (parity-check.sh).
- **Command/skill shadow gate.** validate.sh fails when one plugin ships `commands/<n>.md` and
  `skills/<n>/SKILL.md` — the listing keeps only the command's description, which is how six pairs shipped with the
  skills' triggers invisible. Escape: `<!-- shadow-ok: <why> -->` in the command, with a real reason. Standing:
  **gate**.
- **`remove-plugin.sh` records every removal.** It appends the ledger row (prose_match `no`) and the `renames`
  entry, names a successor only under `--merge-into` when the host adds no blocking hook, never rewrites existing
  entries, and validates `marketplace.json` before deleting anything. Standing: **recorded** (maintainer script, no
  harness).
- **README: stale installs migrate on their own.** The hand-uninstall paragraph is replaced by what happens on
  2.1.193+, what to do on an older CLI, where absorbed plugins went, and how to keep retired-suite members.
- **Renames-ledger gate.** validate.sh fails when the ledger and `renames` disagree, a key names a live plugin, a
  chain dangles or cycles, or either file is unreadable; the string `"null"` is rejected. Standing: **gate**
  (renames-ledger-tests.sh, parity-check.sh).

## [0.116.0] - 2026-09-26

The four meta-bundles are retired: `core-suite`, `frontend-suite`, `craft-suite`, `workflow-suite`. Two install
paths remain — `all-plugins` (every plugin; re-run it after a marketplace update, it installs what exists when
it runs) and `/stack-scan:suggest` (a set picked from the repo's own manifests).

- **Why.** On this maintainer's machine the current suites had 1 install across every project against 7 for
  `all-plugins`; their original reason, staying under the skill-listing budget, measured zero delta
  (`rationale/2026-09-15-listing-eviction-probe.md`); and every leaf change rippled into suite manifests,
  READMEs, budgets and generated tables.
- **New gate `pc_plugin_dependencies`:** no plugin may declare `dependencies`. Measured on CLI 2.1.283 with a
  throwaway marketplace: a fresh install pulls declared dependencies in, but an update that ADDS one does not
  install it, and the plugin then fails to load (`Dependency "…" is not installed`). Companions (ui-ux ↔
  ui-libraries, craft-layer → ui-ux + ui-libraries) are loud README notices and a plugin-scout Companions table
  instead.
- Bundle-only machinery removed from `validate.sh`, `plugin-checks.sh`, `generate.sh` (bundle table, no-suite
  list, suite-uninstall chassis and template), `context-budget.sh` and `remove-plugin.sh`; one harness that rode
  on the suite template was rehomed. The retired names join the removed-reference check.
- Existing suite installs: the suite plugins stop updating; their members stay installed and keep working.
  `claude plugin uninstall <suite>@cc-plugins-marketplace` (without `--prune`) removes the leftover record.

## [0.115.0] - 2026-09-26

Design capability corpus → plugin capability. A 1,530-site corpus (detected stack, rendered
light/dark look, 3,068 screenshots) and 500 stack-pinned web-app ideas
(`rationale/2026-09-25-design-capability-corpus/`) were reviewed in nine tracks, turned into a
69-step plan, and executed. Five new artifacts were probed first against a no-plugin control arm;
two were built, three were not (`rationale/2026-09-26-design-corpus-probes.md`).

- **New plugin `ui-libraries`** — ui-ux had reached the 160,000-byte per-plugin prose cap, so MUI,
  Astryx, ReUI, Aceternity and `component-libraries` moved there (skill names now
  `ui-libraries:<skill>`), plus a new **`primereact-best-practices`** for the PrimeReact 11 rewrite and
  licence (probe: control 1/5 → 5/5). Every suite carrying ui-ux carries it; a standalone ui-ux install
  should add it.
- **Reach (skill-router 0.21.0).** Library skills fire inline at the first file that uses them,
  subagents included; R3F and Lenis route to their real owners; new routes for Rive/Lottie/Spline,
  charts and grids, interaction libraries, Tailwind v4 CSS, `components.json` and `shadcn add`.
  craft-suite now carries skill-router — it had no file routing at all.
- **Currency.** three.js/R3F on WebGPU, shadcn's Base UI base and registries, Tailwind v4, MUI X
  majors, Inertia v3 and starter kits, Next.js 16.3, Lenis, CSS scroll-driven, page transitions,
  Motion and GSAP — each checked against live docs.
- **App surfaces (craft-layer 0.54.0).** Product-on-the-front-door, console, CRM, AI, live, spatial and
  scheduling references; the product-in-hero proof convention allowed with its clichés flagged; new
  hero categories; `hosted-runtimes.md`; `webgl-first-site.md`; `data-3d.md`; a reduced-motion gate that
  sees JS, canvas and video motion.
- **Accessibility (ui-ux 0.27.0).** Keyboard drag-and-drop, tree/grid, timer and SC 2.2.2 pause
  contracts in `a11y-audit` (probe: marquee pause control 3/5 → 5/5); interaction contracts carried into
  taskmaster cards and the task-runner UI walk.
- **Not built, measured:** an Astro skill (control 5/5), a rich-text skill (control 5/5 SSR-safe), a
  carousels reference (the one-line rule covers it). LLM-judge scores disagreed with the written files
  on three cases; the recorded numbers are a deterministic re-grade of the files.

## [0.114.0] - 2026-09-25

Session plugin-usage review: four real sessions registered in `~/.claude/sessions/` were
reduced to digests and every Skill/Agent call, hook injection and Stop block was checked
against the plugin that should have fired. The findings, their evidence and what shipped
for each are in `rationale/2026-09-25-session-plugin-usage-review.md`.

- **Bash writes are visible to the per-edit hooks.** The host steers file writes through
  Bash heredocs; one session wrote 233 of 238 main-thread files that way, and every
  Edit/Write-matched hook missed them, including the only secret-denying write guard.
  A shared `cc_bash_write_targets` block (`templates/blocks/bash-write-targets.md`) now feeds
  skill-router's routing, task-runner's scope-lock, code-review's conventions one-shot,
  secret-scanning's write guard (heredoc and echo/printf bodies) and its unicode scan.
- **Hook state lives at the project root.** The payload `cwd` follows the model's `cd`; one
  session re-fired a "once per session" warning three times and left a `.claude/` dir in
  every directory it visited, one committed to a work repo. A shared `cc_state_root` block
  (`templates/blocks/state-root.md`) replaces every `$cwd/.claude` in 13 plugins, the
  phase-sentinel writer and the reminder template. New gates: `pc_state_root` (no raw
  `$cwd/.claude` in a hook; escape `# state-root-ok:`) and `pc_shared_blocks` (every copy
  of a shared block byte-identical), each with both fixture arms.
- **ask-ledger 0.2.2** stops ledgering subagent hand-backs; **candor 0.5.0** stops blocking
  an orchestrator that is correctly waiting on background workers (47 forced turns in one
  run) and gives a run with no JS test runner an honest, disclosed exit.
- **code-review 0.23.0** adds an advisory review-debt nudge: an inline session that ships
  8+ files, or any auth-surface file, with no reviewer since gets one line naming
  `/code-review:review <base>..HEAD` (`CC_REVIEW_NUDGE=off`).
- **UI output.** task-runner 0.41.0: an orchestrator browser walk when a UI card group
  closes (1280/375, overflow probe, keyboard and Escape focus return, console, reduced
  motion) and a Screens table in the closing report. taskmaster 0.45.2: the grill settles
  walk access and a narrow-width field per screen, and UI cards carry a `<walk>` line; a
  `ui-static-only` WARN marks type-check-and-grep verifies on UI cards. ui-ux 0.26.3 and
  web-dev 0.9.3 preload `ui-ux:a11y-audit` into the UI reviewers and worker (`skills:`
  frontmatter, probed live), about 1.8k tokens per spawn.
- task-runner's skill prose stayed under the 160,000 B corpus ratchet by moving dated
  derivations to `rationale/2026-09-25-task-runner-prose-derivations.md`; no rule changed.
- **Hook commands quote `${CLAUDE_PLUGIN_ROOT}`** in all 22 plugins with hooks; the CI pin
  for `official-validate.sh` moved to CLI 2.1.282, whose `--strict` rejects the bare form.
  Every hooks.json reader in `scripts/lib/plugin-checks.sh` strips the quotes, and a new
  fixture proves each draws the same findings either way (quoting first blinded
  `pc_lanes_coverage`, caught before merge).
- **skill-router** injects stack-filtered skill Read paths into plugin subagents on
  SubagentStart and primes from the project root; **design-kit 0.6.0** anchors
  `.design-kit/` at the root and shoots behind a login with `snapshot.sh --storage-state`;
  **toolchain-experts 0.3.2** reports `react/button-has-type`; code-redteam's dedup rule
  matches verification-panels'.
- **Unmeasured:** no control arm shows any of this changes an outcome; the walk, the
  walk-access row and the nudge are `recorded`/advisory, not gates.

## [0.113.3] - 2026-09-22

Session review: eight specialised agents mined 44 Claude Code session transcripts
(2026-08-21 to 2026-09-21) and the git history for reversals, rework and drift, then
every item with residue at HEAD was verified by hand and fixed. Only residue was
touched; process friction with nothing left in the tree is reported, not patched.

- **`check-version-bumps.sh` changelog coverage anchored to a `##` heading.** It was a
  bare substring match, so a bundle that inherited its predecessor's changelog
  (core-suite from always-on-suite, workflow-suite from taskmaster-suite) passed six
  unreleased versions vacuously — measured by running the grep by hand. Both inherited
  tails now sit under an "Inherited history" heading as `###` entries the gate cannot
  mistake for a release; core-suite's duplicate `## 0.1.1` heading is gone with it.
- **CLAUDE.md pre-push block runs `official-validate.sh` with
  `OFFICIAL_VALIDATE_ANY_VERSION=1`.** Seven sessions hit `claude 2.1.27x is not the
  pinned 2.1.273` and worked around it by hand; the env var was never written down.
- **CLAUDE.md escape-hatch table lists every marker the checks honour** — six were
  missing (`false-standing-ok`, `co-fire-ok`, `prime-ok`, `dispatch-ok`, `handoff-ok`,
  `scout-name-ok`), open since the 2026-09-16 trend audit.
- **CLAUDE.md and `turn-cost.sh` no longer claim "both ledgers were empty in every
  project"** — measured false on 2026-09-01 (records existed under the projects where
  plugins are used) and left in place for three weeks.
- **CLAUDE.md** "All three suites have now been executed" dated to 2026-09-14 (five
  suites exist now, two unrun); the "9-29 lines" header range dropped (the file
  falsified it at both ends); `pc_version_stamp`'s header no longer cites
  `validate.sh:559-561` (now the bundle-dependency gate).
- **`pc_deference_edges` strips whitespace from comma-split `yields_to` tokens** and
  `generate.sh` treats an empty `yieldsTo` as absent — both flagged 2026-09-04, both
  latent since.
- **Plugins:** task-runner 0.36.6 (worker writes per-task scope file, dangling
  reference path), database 0.9.3 / laravel 0.9.3 (two-skill rubric line rendered as one
  name — template fixed), ui-ux 0.24.3 (MUI stamp unparseable to the staleness checker),
  stack-scan 0.8.4 (unstamped vendored snapshot, last frozen picker integer, catalog),
  skill-router 0.17.3 (Livewire route promised 27 days after the skill was deleted),
  devops 0.6.10 / resilience 0.7.2 (ultra-assess recommendation names its owner).
- **overseer 0.5.0 — non-UI programs can close.** Per-kind evidence profiles; `audit` and
  `library` kinds accept on a suite tail plus a captured run log instead of browser
  evidence. Every milestone of the 2026-09-16 self-audit had parked on this.
- **security 0.10.1** gains the SSRF section a reviewer asked for on 2026-08-27;
  **database 0.9.3** gets its worked SQL pairs back (the reason the SKILL cap was raised
  that day); **web-dev 0.8.1** refreshes the expo digest from 54 to 57 against live docs
  (13 claims corrected, including SDK 57's `prebuild` clean-by-default inversion).
- **CLAUDE.md narration moved out.** Fifteen sentences telling the story of the file's
  own past mistakes (14% of its prose) now live in
  `rationale/claude-md-incident-log.md`; the rules they wrapped stay, plus one standing
  rule: numbers in this file rot, recount them.
- **Stale-content sweep before merge.** `rationale/per-leaf-cost-2026-08-25.md` (uncited,
  its own first line said recount instead) and `templates/blocks/docs-unreachable.md` (the
  navigator chassis it served is gone) deleted; seven pre-consolidation rationale docs
  carry a Superseded header; README's three stale counts fixed (five write-time hooks, 33
  manifests, `ask-ledger` in the no-suite list); taxonomy orphans resolved — resilience
  adopts `performance` and `observability`, api-design 0.9.2 adopts `docs`, `navigator`
  deleted. **ui-ux 0.24.4** refreshes the Astryx digest 0.5 → 0.6.2 (live minor drift).
- **ask-ledger 0.1.1** no longer mines subagent notifications and Stop-hook relays as the
  user's ask (it blocked two turns of this very review on names from a report).
- Eight `evals/*/case.yaml` (overseer, resilience, web-dev) carry `timeout_seconds: 900`;
  code-review's README names the docblock-heavy-project gap of the density deny.
- **Repo hooks carry timeouts**; `eval-cases.sh` names the grader-key gap it measured on
  2026-09-18; the `authoring-hooks` project skill documents `SubagentStart`, the eighth
  event the tree ships; README tells installers why `N plugins failed to update` appears
  after a removal wave (asked for on 2026-08-27, recurred twice).

## [0.113.2] - 2026-09-17

- **`eval-cases.sh` now checks `schema_version`** — the item 0.113.1 left open, closed in
  its own release because 0.113.1 had already merged. It predates the audit rather than
  regressing from it, but it is the gate's own subject: the runner's `ms(e)` (2.1.273) requires the key to be
  a STRING and then parseInts the text before the first `.`, so both an absent key and an
  unquoted `1.0` — a YAML float, not a string — load ZERO cases while the suite looks
  maintained. That is the 2026-09-14 bug reached by a third route, and nothing in this repo
  saw it. Three assertions added; the shipped suites all carry a quoted `"1.0"` and were
  never affected. The runner's third condition, major ≤ the binary's ceiling (`1` on
  2.1.273), is deliberately NOT modelled — that constant moves with the CLI, and copying
  it into a gate is how `CLAUDE.md`'s own stale-count rule gets broken again.

## [0.113.1] - 2026-09-17

**Regression review of the 0.113.0 audit branch** (audit §3I). Every gate, all 27 smoke
harnesses and all 47 plugin harnesses were green; the four findings below came from
reading the diff against the shipped CLI binary rather than from a red build, and three
of them were latent — wrong today, reachable tomorrow.

- **The rewritten eval gate rejected a layout the runner loads.** `scripts/eval-cases.sh`
  had traded a recursive `find` for a walk of `evals/*/`, so a nested case
  (`evals/<group>/<case>/case.yaml`) drew two FAILs: the parent as "not a case", and the
  suite as loading zero. The runner's own usage line globs `<eval dir>/**/case.yaml or
  prompt.md + graders/*.md` (`claude plugin eval --help`, 2.1.273) — cases nest. The walk
  is recursive again and stops at the first directory carrying a case definition, so a
  case's own `resources/`, `mocks/` and `graders/` are never mistaken for cases; a branch
  that bottoms out with no case definition anywhere on it is still the scratch-dir FAIL.
  Four new assertions in `scripts/smoke/eval-case-tests.sh` cover the nested case, that it
  is COUNTED rather than merely tolerated, that the schema check still reaches it at depth,
  and that a dead branch still fails.
- **The listing cost model dropped the join the CLI renders.** `wWe` in the 2.1.273 binary
  returns `` `${description} - ${whenToUse}` `` and truncates that joined string at 1,536, so
  the 3-char `" - "` is charged. All four copies of the walk — `pc_listing_entry_cost`,
  `context-budget.sh`'s `plugin_desc_bytes`, `validate.sh`'s 500-char linter and
  `all-plugins.sh`'s shipping-alone copy — concatenated with no separator. Inert today (no
  artifact declares `when_to_use:`), which is exactly why it would have shipped in four
  places at once.
- **`CLAUDE.md` still documented the pre-audit cap.** The gate measures
  `description + when_to_use` against 500 and its FAIL names both keys; the file that is the
  stated home for that number said `description:` alone. An author adding a `when_to_use:`
  would have read a FAIL naming a key the convention never mentions is charged.
- **task-runner `lane.tsv`'s `spawn-cap` trigger understated its own hook** — "an Agent
  dispatch" against a hook and a `hooks.json` matcher that both read `Agent|Task`. The
  0.113.0 rewrite fixed the threshold half of that row and broke the tool-set half.

Still open, and NOT a regression — it predates the audit: `eval-cases.sh` does not check
`schema_version`, which the runner requires (`missing required field schema_version`). A
case.yaml without it passes the gate and loads zero cases in the runner, which is the exact
failure the gate exists to catch. All eight shipped cases carry it. (Closed in 0.113.2.)

## [0.113.0] - 2026-09-16

**Fixes from the marketplace trend audit** (`rationale/marketplace-trend-audit-2026-09-16.md`,
CLI 2.1.273): inventory every artifact, compare against what the host ships today, and name
each place a gate or doctrine file states something the host or the tree itself falsifies.
Executed as four scope-locked workers on disjoint file sets plus one integration pass; the
finding ids below are the audit's.

**Finish-time review (audit §3H).** The host's `/code-review` on the branch found two gate bugs in the fixes themselves and both were fixed before the PR: `eval-cases.sh` had rejected the doc's combined case shape (`prompt.md` + graders + a context-only `case.yaml`), and `validate.sh`'s taskmaster/task-runner skip had exempted those plugins from every `pc_*` check, not only the jargon one — so `pc_host_overlap` had never walked `task-runner:run`. Also: grader frontmatter parsed with PyYAML in both shapes, presence-only `type:` in both, top-level case dirs only, a stray-dir message that no longer tells a half-scaffolded plugin to delete itself, one `pc_listing_fields` source for the three in-repo listing walks, the Trigger-words lint over `when_to_use` too.

- **The eval root cause was misnamed, and the gate encoded the wrong one (A1, A2).**
  `scripts/eval-cases.sh` failed any `prompt.md` + `graders/*.md` under `evals/` as "the
  DEAD shape the runner rejects". The shape is valid — a `prompt.md` beside a grader with
  `type: regex` frontmatter loaded and scored 1.00 on 2.1.273. What the two dead suites
  shipped was a grader with no frontmatter at all. The gate now accepts both shapes and
  fails a `graders/*.md` whose frontmatter carries no `type:` from the runner's set;
  `scripts/smoke/eval-case-tests.sh` pins both directions; CLAUDE.md's sentence names the
  CLI version the measurement ran on and what was actually malformed.
- **Commands are skills, and the doctrine now says so (B1, D1, D2).** The host merged
  custom commands into skills: a command is model-invocable by default and its description
  sits in the same listing. `authoring-commands` rewrites its frontmatter section around the
  shared skill fields and when a command carries `disable-model-invocation: true`. Fourteen
  entries — twelve commands and two pipeline-internal skills — carry it now: the four suite `uninstall`s (via
  `templates/suite-uninstall.md.tmpl`), `all-plugins:install/uninstall`,
  `overseer:start/resume/status`, `candor:level/check`, `taskmaster:taskmaster`, and the
  pipeline-internal `verify-teeth` and `behavioral-gate` skills — each a side-effect or
  pipeline entry nothing invokes by description. Both meters (`context-budget.sh` and
  `pc_listing_entry_cost`) now skip a flagged entry's description, which is why nine
  always-on baseline keys drop in this release; what the host does with the flag on a
  command rests on its doc sentence (T2) and is labelled recorded.
- **The host-overlap gate walks commands (C1, C2, C3).** `pc_host_overlap` walked skills
  only, on the argument that a command is namespaced at the call site; under the merge it
  competes on its description exactly as a skill does, and three shipped commands collided
  unseen — `task-runner:run`, `devops:init`, `code-architecture:verify`. Each carries
  `<!-- host-ok -->` and a README boundary line; the roster gains the five built-ins that
  shipped since the last refresh; `scripts/smoke/rules-overlap-tests.sh` inverts its
  commands-are-out-of-scope assertion. `ultra-deep-research` gains a Boundary section with
  the host's `/deep-research`; task-runner, devops and code-architecture READMEs gain one
  sentence each on `/run`, `/batch`, `/init`, `/simplify`, `/verify`; taskmaster's README
  separates its `goal` token from the host's `/goal` Stop-hook loop.
- **Doctrine the tree already contradicted (B2, B3).** `authoring-hooks` adds the
  SessionStart matcher vocabulary two shipped hooks already use and the SessionEnd and
  SubagentStop events three plugins already ship; `authoring-agents` names `floor`,
  `floor-reason` and `bestpractices-skill` as repo-only keys the host ignores.
- **Chassis and generator strings (G1, G2, G3).** taskmaster's `ultra.sh` still said
  "fan-out only when the Workflow tool is present"; the chassis message now carries the
  owner rule (no dispatch mechanism at all), re-rendered by `generate.sh --write`.
  `generate.sh`'s bundle-table string said `0.04` for workflow-suite where the bundle's own
  README measured `0.05`; `--check` was green with both copies of the wrong number agreeing.
  frontend-suite's description claimed its uninstall "prunes its auto-installed plugins"
  while the command keeps them unless picked; corrected in both manifests, which re-rendered
  one row of stack-scan's scout catalog.
- **Validator pin and root README (G4, G5, G8, G10, G11).** `official-validate.sh` and CI
  pin CLI 2.1.273, the version every measurement since 2026-09-14 ran on, after a 32/32
  strict pass. The README's `all-plugins` row and its listing paragraph no longer assert
  the pre-probe "skills lose autonomous dispatch" claim; the database row says its guard
  reads Write/Edit, not the shell; the smoke-harness count is a recount command; the
  no-suite leaf list gains `toolchain-experts` and `all-plugins`.
- **Stray-directory gate (E1).** An ignored `plugins/<x>/` holding only hook scratch drew
  three FAILs about a plugin that does not exist; `validate.sh` now reports it as one
  stray directory to delete, with a fixture harness as a new CI step
  (`scripts/smoke/validate-fixtures/stray-dir-check.sh`).
- **Per-plugin minors.** task-runner: `scope.sh` warns, it does not enforce (B4);
  `spawn-cap`'s lane row matches the hook (G12); `code-redteam` and taskmaster's `erd`,
  `experience-walkthrough` lead with their gating clause (D5); taskmaster's `ultra` and
  `spec-redteam` say "either dispatch mechanism" (G6). devops-reviewer and
  ultra-deep-research's researcher/verifier name the standing of their read-only claim and
  why WebSearch/WebFetch are granted (E4). skill-router's `route.sh` drops a limitation
  closed on 2026-08-16 (G13). `validate.sh` caps and meters `description + when_to_use`
  together and names the host's 1,536/1,024 caps (D3); its lane-coverage strings name
  deny-capable Pre/PostToolUse hooks (G9); `context-budget.sh`'s header numbers are
  recounted (E2).
- **Plugin bumps.** all-plugins 0.1.0 -> 0.1.1, candor 0.3.7 -> 0.3.8, code-architecture
  0.16.0 -> 0.16.1, core-suite 0.1.7 -> 0.1.8, craft-suite 0.7.7 -> 0.7.8, devops
  0.6.8 -> 0.6.9, frontend-suite 0.14.6 -> 0.14.7, overseer 0.4.8 -> 0.4.9, skill-router
  0.17.1 -> 0.17.2, stack-scan 0.8.1 -> 0.8.2, task-runner 0.36.2 -> 0.36.3, taskmaster
  0.43.2 -> 0.43.3, ultra-deep-research 0.7.0 -> 0.7.1, workflow-suite 0.2.6 -> 0.2.7.
  Per-plugin detail lives in each plugin's `CHANGELOG.md` where one exists.

## [0.112.0] - 2026-09-16

**Everything at once, as a script rather than a bundle.** New plugin `all-plugins` (0.1.0):
`/all-plugins:install` installs every leaf plugin of this marketplace at one scope (local
by default) with zero prompts, `/all-plugins:uninstall` removes them again (`--self` takes
the plugin with it), and both are thin relays over `scripts/all-plugins.sh` — exit 0 done,
1 a plugin failed (the `FAIL` lines are the report), 2 a precondition missing (the stderr
line names the fix). `--dry-run` prints the plan; `--scope project|user` moves it.

- **This is the want the deleted `everything` bundle served, and it is shipped with the
  reason that bundle was removed stated up front, not enforced by a gate it cannot
  reach.** A bundle is subject to `pc_listing_declaration`; a leaf that installs leaves
  is not. So the plugin's README carries the measurement instead, both halves of it:
  with every leaf installed the host's skill listing overflows its budget ~6.6x at 200k
  and the overflow goes name-only (`rationale/2026-08-31-token-cost-review.md`); whether
  a name-only skill fires less was measured 2026-09-15 at zero delta, 47/50 vs 47/50,
  n=50, triggering only (`rationale/2026-09-15-listing-eviction-probe.md`). The first
  cut of this entry restated the pre-probe "autonomous dispatch is lost" claim the
  0.110.x entries below had already retired; corrected before merge.
- **The listing budget is part of the job.** `install` finishes by computing the leaves'
  entry cost (`pc_listing_entry_cost`'s rule) and writing `skillListingBudgetFraction`
  into the scope's settings file at the smallest 0.01 step that covers it at the 200k
  floor — 0.07 today; a cap, so a 1M window pays no more. Never lowers a covering value,
  keeps every other key, refuses invalid JSON with the value to set on stderr. `uninstall`
  removes the key only when it still holds the script's own value; `--no-budget` skips
  both. Asked for as "do what is needed to not go over" and answered with the one lever
  that keeps everything installed: the name+4 floor alone is 71% of the 200k cap, so
  trimming descriptions cannot get there.
- **Leaves only, this marketplace only, no prompts, no reload.** It reads the plugin
  list from `marketplace.json` and skips every manifest with a `dependencies` key; it
  never picks for you — `/stack-scan:suggest` is the curated path and the README says so.
- **The script is the artifact with teeth**: a shim-driven harness under
  `scripts/__tests__/` pins the exit codes and the leaves-only list, CI-globbed with every
  other plugin harness. The commands' "relay, never substitute your own install loop" is
  instruction text and labelled agent-graded.
- The root README's leaf count moves to 28 and its Install section gains the
  three-line "everything" block; the generated bundle-table sentence now says no
  *bundle* installs them together and names `all-plugins` as the script that does.
- `stack-scan` 0.8.0 -> 0.8.1: its generated scout catalog gained the new row (the
  catalog rides the plugin's own version, by `generate.sh`'s rule), and `--full` now
  excludes `all-plugins` by construction beside `stack-scan` itself — an installer of
  everything inside a curated plan defeats the plan, so the plan names
  `/all-plugins:install` as the everything-door instead.

## [0.111.0] - 2026-09-15

**Every leaf and bundle swept by eleven parallel agents, one prompt, disjoint write sets.**
The prompt (kept in the gitignored working area, not shipped) asked each worker for the same
pass in the same order: routing audit of every description, truth audit of every path,
flag, count and claim against disk, contradiction audit inside the plugin, cuts of lines
matching `rationale/measured-zero-shapes.md`, hooks driven with host-shaped stdin, has-teeth
labels, then a version bump and a changelog entry where one exists. Twenty-seven leaves and
four bundles bumped; every shipped harness passes before and after; four always-on baselines
moved on purpose (approaches, code-architecture, code-review, secret-scanning) to buy
trigger vocabulary the descriptions lacked, and the rest moved by ±3 tokens or fell.

**The defects that mattered were mechanisms, not prose.** taskmaster's documented preview
path was never cleaned up (`design-preview.html` written, `*__design-preview__*` removed —
reproduced, every happy path orphaned a file). secret-scanning's skill told the model the
shipped guard denies `AKIAIOSFODNN7EXAMPLE` and offered literal-splitting as the escape;
measured, that write is released by the placeholder exemption and splitting is the move the
guard exists to catch. skill-router's `route.sh` ignored `CC_REMIND=off` while nine READMEs
promised it silences every nudge; one rules regex could never match (`\b@reui`) and one needed an argument (`.lock(\b`).
task-runner's three consumers of the panel fallback keyed on a `Workflow` tool that needs an
explicit opt-in, so every ordinary session silently ran one single-model pass. brain's drift
hint printed "0 files changed" beside a warning that the map was behind. api-design's
reminder documented `endpoint` as a trigger (not in the regex) and omitted `library` (in it).
testing's `flake-hunt.sh --help` taught a class the script cannot emit.

**Paired manifest fixes the workers could not make.** `plugin.json` must byte-match
`marketplace.json`, and the workers were scoped to their plugin. Five descriptions were
false or silent about a shipped hook and are corrected in both files: laravel's worker does
not receive the review's fix list; database's guard covers migration-DSL drops, lock hazards
and NoSQL twins, not only DROP/TRUNCATE; command-guard ships `config-guard`; secret-scanning
ships `unicode-scan`; ultra-deep-research has had a local-corpus engine since 2026-08-02.

### Fixed
- Per-plugin detail lives in each plugin's `CHANGELOG.md` where one exists (approaches,
  candor, code-architecture, code-review, command-guard, core-suite, craft-layer, database,
  devops, overseer, secret-scanning, skill-router, stack-scan, task-runner, testing, ui-ux,
  ultra-deep-research, workflow-suite). Plugins without one carry the change only in the
  diff, by the rule that a changelog is not backfilled.
- Chassis regenerated for laravel, task-runner and ui-ux after their manifests changed.

**Follow-up in the same release, after a review of the branch.** The five `plugin.json`
descriptions over the 700-char guideline were trimmed in both files with no claim removed.
candor's clause-4 negative-control count now filters on the run sentinel like its siblings
(a stale record from a previous run satisfied the gate; measured). command-guard's harness
scopes its git-status snapshot to its own directory. The phase-guard template cites its
smoke assertion by name. `rationale/` live-routing cites moved off the retired
`claude-authoring` path. A contradiction audit then found taskmaster and craft-layer still
keying the inline fallback on a missing `Workflow` tool — the rule task-runner fixed one
side of in 0.110.0 — and both now state the owner's rule: no dispatch mechanism at all.
Four bundle READMEs re-measured their listing figures after the description growth
above; workflow-suite now recommends `0.05`, since `0.04` is 165 chars short.

### Not fixed, deliberately
- taskmaster (1,228 B) and ui-ux (184 B) sit under their corpus ratchets by less than one
  paragraph. The next substantive addition to either is a split-or-retire decision.
- Three shape-#2 skill families (security's api-auth/data-privacy/threat-modeling,
  code-architecture's solid/yagni/low-cognitive-load, craft-layer's threejs performance
  checklist) were flagged by their workers as canonical doctrine and left: cutting them
  needs a control arm, not a sweep.
- Dated review documents under `rationale/` still cite the retired `claude-authoring`
  path as history; rewriting them would falsify the record they exist to keep.

## [0.110.0] - 2026-09-15

**Fixes from a six-agent audit of "can all 31 plugins be installed globally, always on."**
The verdict was DEGRADED, not blocking, on every axis — and the degradation is concentrated
in defects that are *unreachable with one plugin installed*, which is how they survived.
One arithmetic fact framed the audit, and then measurement removed it. Installing all 31
costs several times the host's skill-listing budget at a 200k window; over budget the CLI
reduces entries to name-only. Every artifact in this repo that mentions that — four bundle
READMEs, the listing channel, `pc_listing_declaration` — asserted the consequence was that
skills "silently stop being reachable". **Measured 2026-09-15: they do not.** Stripping a
skill's description changed how often it fired by nothing — 47/50 against 47/50 name-only,
across five conditions from one installed skill up to 226, and in the hardest condition the
name-only arm scored higher. Write-up, limits and a re-runnable harness:
`rationale/2026-09-15-listing-eviction-probe.md`, `scripts/smoke/listing-eviction-probe.sh`.

**The install was also run end to end, not only reasoned about.** Nine sessions — no plugins,
all 31 at master, all 31 at this branch — built the same graded tic-tac-toe engine with hooks
enabled. All 9 scored 1.00 with zero denied commands and zero tool errors, so a full install
does not break ordinary work; it costs about +65% per session and doubles cache reads on a task
that uses none of it. The one defect that run found was the `--git-dir` bypass below, and it was
found by the deterministic companion rather than by the model sessions:
`rationale/2026-09-15-always-on-regression-simulation.md`.

**A review of this branch then found the defects the run could not.** Eight adversarial
dimensions over the 92-file diff, every finding verified by two independent lenses. Fourteen
survived and are fixed here: the path-qualified-git bypass above, a `--prune` that deleted the
plugins a user had just chosen to keep, a probe harness that reproduced a different experiment
than the one its own write-up reported, a run count that was wrong in five files, four
statements of a deny bound that still said "once" after it became twice, a vocabulary gate that
skipped the last row of any file without a trailing newline, and a deny-channel test that called
an exit-2 denier harmless.

**A second pass then verified the 29 findings the first one dropped at its cap.** Eleven were
already fixed, never real, or pre-existing; ten more fell to an independent skeptic. Eight survived
and are also fixed here — a fifth statement of the deny bound inside `comment-discipline`'s own
has-teeth block, a fixture count in a hook comment that was never the harness's, a budget
recommendation whose safety margin was smaller than one unit of the precision it printed at, and
four harness gaps: the deny-capable arm of `pc_lanes_coverage`, `pc_phase_guard`, the anti-self-
reference regex, and the legacy-marker upgrade path. Every new fixture was checked in both
directions — each one fails when the code it covers is reverted.

The cap itself is the lesson worth keeping: reporting "14 findings, 0 refuted" while 29 sat
unexamined describes the instrument, not the branch.

**Do not raise `skillListingBudgetFraction` on the strength of a listing figure, and do not
trim descriptions to fit one.** What DID cost firing was overlap: eight skills contesting one
territory took both arms from 100% to ~75%. That is the real argument for fewer artifacts, and
it is a different argument than the one this marketplace has been making.

Nothing was deleted on the strength of n=50 on one model. The gate and the README advice stay;
their claims are now re-tiered to say what is measured and what is assumed.

### Added
- **A measured answer to whether listing eviction matters** —
  `rationale/2026-09-15-listing-eviction-probe.md` plus
  `scripts/smoke/listing-eviction-probe.sh`, a re-runnable control/treatment harness.
  Deliberately not a CI step: it needs a live model, the same reason `canary.sh` is not one.
- **`scripts/context-budget.sh` now prints the whole-marketplace listing row.** Every row
  in that channel answered "if you installed only this one thing" — the all-31 figure
  existed in no tooling here, and two independent audits had to recompute it by hand.
  The row names the required `skillListingBudgetFraction` and what it costs per turn.
- **`pc_twin_files`** — a file declaring itself a TWIN must still be byte-identical to its
  partner. The `preview-guard.sh` pair's correctness depends on it: both hash the same
  session id to the same marker, which is what leaves exactly one asker.
- **`scripts/lane-vocabulary.txt` + `pc_lanes_vocabulary`** — an `owns` noun must be
  declared. `pc_lanes_territory` compares `owns` as a string, so twelve review-phase
  agents passed it green by each inventing a unique noun while contending for one `.tsx`
  diff. This does not merge them; it makes inventing a noun a reviewed act. The catch is
  social, and the check's header says so.
- **`pc_lanes_coverage` now gates deny-capable tool-channel hooks.** It covered only
  `UserPromptSubmit` and `Stop`, leaving the most contended surface in the marketplace
  undeclared: 14 hooks can return a `permissionDecision` and only 3 had a lane row. All
  14 are now declared, including the first genuine `# lane-cofire-ok:` blessing in the repo.

### Fixed
- **A co-firing deny no longer costs another plugin's enforcement.** code-review's write
  guards spent their once-per-file bound when they denied, but a sibling hook denying the
  same call means the write never landed. Bound is now two denies per file.
- **`git-workflow`'s AI-attribution guard stops denying text that merely mentions a
  trailer.** It required both regexes to match anywhere in the command string, so a
  heredoc writing a JSON fixture was denied with no git command running. The git verb must
  now sit at a command position. **And it now sees git's global options, and git
  spelled with a path.** Only `-c`/`-C` were allowed between `git` and the verb, so
  `--git-dir`, `--work-tree`, `--no-pager`, `-P`, `--namespace` and `--exec-path` all
  reached a real commit unguarded — and the new command-position anchor lists no `/`, so
  `/usr/bin/git commit`, `./bin/git commit` and `/opt/homebrew/bin/gh pr create` stopped
  being seen at all. Both hid the same way: the old loose prefix caught them by accident,
  matching the `/` in a path or the literal `.git` inside `--git-dir=/repo/.git`, so the
  one form anybody tested passed. Across 7,938 generated must-deny commands master
  bypasses 60.5% and this branch 0%; across 44 must-allow commands this branch falsely
  denies none. Fixture count is not recorded here — run the harness.
- **Five deny/ask hooks gained an off-switch** (`secret-scanning`, `devops`,
  `database`, both `preview-guard` twins). They had none; the only escape was uninstalling.
- **`command-guard`'s `config-guard` honours `CLAUDE_DESTRUCTIVE_GUARD=deny-only`**, which
  core-suite's README had promised buys the click-free half.
- **Bundle uninstall defaults to KEEPING what it cannot prove it installed.** The `auto`
  marker was present on 40 of 725 install records on one real machine; the old default
  aimed the removal list at hand-installed plugins.
- **Three artifacts shipped this repository's `.gitignore` as a universal fact.**
  `.claude/taskmaster/` now ignores itself, the way task-runner's state dir already did.
- **`pc_host_overlap`'s host roster was 44 days stale** — it missed the host's own
  `code-review`, `security-review`, `run`, `init`, `loop` and `schedule` skills.
- **Four `yields_to` edges pointed at artifacts with no lane row**, so the deference could
  never be evaluated. All four targets are now declared.
- **Contradictions between artifacts that only collide when both are installed:**
  `approach-deliberation` vs `coding-entry` on whether a small multi-file change needs a
  slate; `comment-discipline`'s description vs its own hooks on where the override lives;
  `verification-panels` vs `taskmaster:ultra` on when a blind panel is real;
  `/code-review:review` dropping findings on the premise that CI runs analyzers it does
  not; `toolchain-experts` missing from the roster that calls itself the contract.
- **The README called candor's Stop clauses "five" and listed four.**

### Not fixed, deliberately
- **73 of 103 skills are unrouted** in `skill-router`. This is a metric artifact, not a
  gap: the router triggers on file paths, and the top five contributors (craft-layer,
  taskmaster, code-architecture, task-runner, approaches — 42 of the 73) are prompt-shaped
  by design, which `rules.tsv:74-78` already documents for craft-layer.
- **24 commands and 63 skills still carry no lane row.** Every review-shaped command and
  every deny-capable hook now does; the rest is incremental adoption, not a sweep.
- **`config-guard` still exempts this repository.** Deliberate — it is keyed on
  `marketplace.json` so a consumer repo vendoring a plugin is still guarded.

## [0.109.0] - 2026-09-15

**A stack-expert team that runs the analyzer instead of reciting one.** New plugin
`toolchain-experts` (0.1.0): five read-only reviewers for PHP, TypeScript/JavaScript,
React, Vue and CSS, each of which RUNS the project's configured static analysis and
triages the real output.

- **Built against this repository's own negative result, not around it.** The obvious
  version of this plugin already existed and was removed after baseline testing
  (`rationale/stack-skill-baselines.md`): the TypeScript, JavaScript and Vue 2 idiom
  checklists each scored Δ 0 against a blind control, and the React doctrine checklist
  scored NEGATIVE — five findings, every one a subset of the control's twelve, while the
  control alone caught a state-overwrite logic bug, a missing fetch abort and an
  undefined-prop crash. The checklist narrowed the review.
- **So every artifact here is one of the four shapes that has not measured zero**
  (`rationale/measured-zero-shapes.md`): a mechanism with an exit code
  (`scripts/detect-analyzers.sh`), a decision procedure whose ORDER is the content (the
  `analyzer-triage` skill), manifest-reading behaviour, and installation-specific
  knowledge.
- **The headline output is the analyzer's blind spot** — which config CI actually
  enforces, how many defects the baseline already forgives, and which rules are switched
  off: `strict: false` hiding every null-safety defect, `react-hooks/exhaustive-deps`
  demoted to a warning so stale closures ship through a green build, a plain typecheck
  that silently skips every single-file Vue component. None of that is derivable from
  memory, which is the whole argument for the plugin existing.
- **Exit 1 when no analyzer is configured**, and the agents are instructed to report that
  and stop. The fallback-to-checklist path is the measured-negative behaviour; the exit
  code is what closes it.
- **Read-only.** All five agents are `Read, Grep, Glob, Bash`. Fixes route to the workers
  that already exist — `task-runner`'s task-executor, `laravel`'s backend-engineer,
  `web-dev`'s web-developer, `ui-ux`'s a11y-engineer. Component logic stays with
  `web-dev`'s frontend-reviewer; the WCAG judgment pass stays with `/ui-ux:audit`.
- **Three defects in the mechanism were found by running it on a real project, not by
  review.** (1) It grepped `tsconfig.json` raw — JSONC — and read COMMENTED-OUT flags as
  enabled, claiming `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes` were on
  where `tsc --showConfig` resolves both absent. For a detector whose deliverable is
  naming what the checker cannot see, a false "covered" is the worst reachable output.
  (2) It printed `npx eslint . --format=unix`, which exits non-zero on every ESLint 9
  project — the formatter was removed from core — so the one command it emitted could
  not be run. (3) It grepped CI workflows for tool names and reported zero enforcement
  for a repo whose `composer ci:check` chains through npm scripts to four enforced tools.
  All three are fixed, each pinned by a fixture built from the real case; the suite is 33
  assertions. A fourth was cosmetic and in the harness itself: a `grep` needle starting
  with `-` was parsed as an option, so one refutation silently tested nothing.
- **Standing, stated rather than implied: recorded, not measured.** The claim that these
  five beat a blind control has not itself been ablated. A plugin whose README opens with
  an ablation table owes that admission. What IS measured is narrower and worth separating:
  the mechanism's output was checked against `tsc --showConfig` on a real project and now
  matches it.
- `stack-scan` 0.7.7: the generated scout catalogue picks up the new plugin.

## [0.108.2] - 2026-09-15

**A measurement withdrawn, and the two rules that paid for it.** 0.106.0 recorded
`resilience`/timeout-and-retry at Δ −1.00 over three runs. Four diagnostic cases were
written to explain it and the suite re-run at 3 runs per case, both arms — 30 agent
runs, $10.13, CLI 2.1.272.

- **The −1.00 did not replicate.** Same case, same prompt, same judge: the with-plugin
  arm passed 2 of 3 (P/P/P, F/F/F, P/P/P), putting the case at −0.33. Three agreeing runs
  were too few to tell a regression from a flake. The 0.106.0 entry now carries a
  withdrawal note and `rationale/marketplace-endgame-review-2026-09-14.md` §8 wave D an
  amendment; `CLAUDE.md` no longer advertises a NEGATIVE delta it cannot support.
- **The hypothesis it was recorded under is disconfirmed.** `breadth-review` was written
  so that a skill trading depth for coverage would WIN it. It scored 0 — the base model
  names four-plus of the six hazards unaided.
- **What replaced it: every case is at the ceiling.** The control arm passes all five,
  including `retry-amplification`, written so "add exponential backoff" is the trap and
  the real finding is load multiplication at 2,000 rps. The base model produced that
  argument 3/3. A case whose control arm passes is a regression guard, not a measurement;
  it can never show a plugin helping. `resilience` on this rubric is therefore **not
  measured** — which is not "it helps" and not the 0.106.0 reading either.
- `resilience` 0.6.4 ships the four cases anyway, as regression guards, and the suite is
  now the only one here with a replication behind it.

**Two new CI steps, and neither runs a model.** `scripts/eval-cases.sh` asserts every
shipped suite LOADS — the failure that actually happened on 2026-09-14, when two suites
resolved to zero cases and looked maintained for weeks. It catches the dead
`prompt.md` + `graders/` shape, a missing or empty `graders` key, an empty prompt, a
name that does not match its directory, and a suite directory with no case at all. It
costs nothing and needs no credential; running the evals is a separate paid decision and
stays one. `scripts/smoke/eval-case-tests.sh` is its fixture harness, 12 assertions over
a synthetic tree — the first draft of it invoked the repo's own copy of the gate and so
tested the real `plugins/` directory, passing every assertion for the wrong reason.

`CLAUDE.md` gains the ceiling rule and the run-count rule in its eval-surface paragraph,
and its CI step count moves 34/33/32 → 36/35/34.

## [0.108.1] - 2026-09-15

A second read-only review, after the `master` merge. Five defects, two of them in the
merge itself — which is the point: a correct branch and a correct master can still
produce a wrong result, and no gate models a merge.

- **Both budget baselines kept stale numbers that passed.** Where both lines had moved a
  key, the resolution took ours and dropped master's delta; the right rule is additive,
  since the two changes are independent. Three keys sat 4 tokens below measured — inside
  the gate's tolerance, so CI was green on a baseline that lied. The `design-studio` key
  came back from master's side for a plugin this branch retired; nothing reads it, and a
  baseline listing 793 always-on tokens for a plugin that ships none is exactly the
  `5192047a` failure this file's own conventions name. Four keys corrected by hand; every
  per-plugin delta is 0 now.
- **`core-suite` 0.1.1 — the bundle that ships `candor` still called its gate
  "four-clause".** 0.108.0 fixed that word in candor's own README, description and hook
  table; the bundle description, which is always-on text a user reads before installing,
  was not in that sweep. `lane.tsv`'s comment carried it too.
- **`candor` 0.3.5 — the description announced five clauses and listed four.** 0.108.0
  changed the count and not the enumeration, so clause 5 (lockfile drift) was absent from
  the one surface that introduces the gate.
- **`stack-scan` 0.7.6 shipped a `licence-scan.sh` change with no changelog line.** The
  entry-exists gate passed because 0.7.6 existed, not because it was complete. Entry
  added, plus the harness case it should have had: a pnpm-only repo must exit 3 with a
  message that names the lockfile it found, because "nothing found" and "I cannot read
  yours" are different facts.
- A changelog citation pointed at an entry that never named its subject.

## [0.108.0] - 2026-09-15

**A read-only review of the branch, before merge, found nine defects in it — one a
blocker in a guard shipped hours earlier.** All four gates, the host validator, the full
smoke set and all 43 harnesses had passed; every one of these lives in territory no gate
models.

- `candor` 0.3.4 — **clause 5 never stood down.** It was missing the `$skip` term every
  other clause carries, so it re-blocked its own continuation and the escape its message
  offers was unreachable: a turn that hit it could not be finished. It also armed on ANY
  line change in a non-JSON manifest, so a `version` bump in `pyproject.toml` or a
  comment in a `Gemfile` blocked a Stop — the exact false fire its header promised could
  not happen. And the README, description and hook table all still said "four clauses"
  about a gate that now has five.
- `testing` 0.10.1 — **`protect-tests` denied ordinary code.** An unanchored `.skip(`
  matched `list.stream().skip(1)` in Java and `items.iter().skip(2)` in Rust, two
  languages the hook deliberately covers. The documented escape hatch also failed in the
  one situation where it is used: a reasoned new skip beside an unchanged unreasoned one.
- `craft-layer` 0.50.1 — its description shipped a sentence fragment left by the
  `/craft-layer:review` removal, and that text renders in the install listing.
- Six shipped files cited a `ui-ux:real-preview` skill that exists nowhere. The gate
  could not see them: `pc_removed_refs` guards the PLUGIN half of `plugin:artifact` and
  these were the artifact half. `real-preview` and `design-session` are in the
  removed-SKILL list now, which fails the build on the next one.
- Doc debris: a duplicated changelog section, a duplicated README row, and three bundle
  READMEs still claiming an uninstall "prunes the plugins it auto-installed" while the
  same files' own uninstall sections say it cannot tell an auto-install from a hand one.

Marker collision in `spawn-cap` closed (mkdir-based, retries instead of undercounting).
One nit documented rather than fixed: a skip marker inside a string literal denies, and
guessing code from string with a line regex is how a guard becomes decoration.

Merged `master` at 0.104.0 (hindsight 0.9.0) on the way in. Both lines minted a
0.104.0; master's shipped first, so this branch's five entries were renumbered up one
minor — what was 0.104.0-0.107.0 here is 0.105.0-0.108.0 above. `stack-scan` lands at 0.7.6 for
the same reason — both lines minted 0.7.5. `hindsight` is 0.9.1 for a different one:
master released 0.9.0 while this branch was on 0.8.1, so its work is kept and this
branch's one-line edit rides on top.

## [0.107.1] - 2026-09-15

Self-review of the branch, before merge. Two defects found in my own work:
`command-guard`'s allow-file matcher was widened to the MCP write tools while the
script still gated on the four host names — the matcher fired and the script exited,
which is silent coverage on the one file that disarms the guard. And `craft-suite`'s
description carried the design-studio retirement note in always-on listing bytes,
which is exactly the defect `devops` 0.6.6 fixed (0.105.0 here): history belongs in a
changelog, not in text the CLI sends every session.

## [0.107.0] - 2026-09-14

**Two of the three shipped eval suites had never run.** `resilience` and `web-dev`
used a case shape the runner rejects on CLI 2.1.270 (`invalid case.yaml: graders:
Required`, 0 cases loaded); only `overseer` ever executed, and nothing runs any suite
in CI, so nothing said so. Both converted to `case.yaml`; `CLAUDE.md`, which
documented the dead shape as functional, corrected.

With the runner working, the first control-armed numbers this repo has beyond the
2026-08-20 hand measurement: `web-dev`/caching-inversion scores Δ 0 (both arms pass —
the base model already knows the Next 15 inversion), and `resilience`/timeout-and-retry
scores **Δ −1.00 across three independent runs** — the plugin arm fails the case the
no-plugin baseline passes, and raising the turn ceiling from 8 to 25 does not change
it. That is recorded, not acted on: one case is not a verdict on a plugin. Details in
`rationale/marketplace-endgame-review-2026-09-14.md` §8 wave D.

> **Withdrawn 2026-09-15 (0.108.2).** The −1.00 did not replicate: 30 runs across five
> cases put the same case at −0.33, the with-plugin arm passing 2 of 3. Three agreeing
> runs were too few to tell a regression from a flake. The corrected record, and the
> ceiling problem that replaced it, are in that section's amendment.

## [0.106.0] - 2026-09-14

**Five new guards, each one a mechanism nothing in this marketplace or the surveyed
community collections carried, and each one driven by a harness.**

- `testing` **protect-tests** — denies a skip or exclusive marker added to a test with
  no reason on its line, and a rewrite that empties a test file. Skipping the failing
  test is how a run reports success it did not earn, and the dropped count is invisible
  in a summary.
- `command-guard` **config-guard** — asks before the agent edits settings, a hooks
  file, a hook script, a plugin manifest or a lint/type/test config. Editing the gate
  is the cheapest way past it.
- `candor` **clause 5** — blocks a Stop when a manifest's dependency map changed and
  its lockfile did not. The next clone resolves different versions and CI blames
  whoever ran it.
- `task-runner` **spawn-cap** — asks at 20 subagent dispatches, then at each doubling.
  Subagent turns are invisible in the transcript and are billed; nothing counted them.
- `secret-scanning` **unicode-scan** — warns on zero-width, bidi-override and Unicode
  tag characters in files this session wrote or read. The one rule here whose subject
  the model cannot see.

Three more were designed and **declined rather than shipped**: a Stop-time diff review
and a red-before-green TDD gate both need `type: "agent"` hooks, which the host ships
as experimental with no documented output schema — a gate whose verdict format is
unverified may be a silent no-op, and no synthetic payload can drive it. A desktop
notification carries no rule. Reasons in
`rationale/marketplace-endgame-review-2026-09-14.md` §8.

Also fixed: `scripts/smoke/validate-fixtures/parity-check.sh` plants two lines in a
shipped README and restores them on exit — but `trap EXIT` does not run on SIGKILL, so
a timed-out run left them behind and they reached a commit. It now traps INT/TERM/HUP
and strips known debris before taking its backup.

## [0.105.0] - 2026-09-14

**design-studio retired; the marketplace is 26 leaves and 4 bundles.** Its browser
design session measured one real invocation across every project it was installed in,
and its bundled component-registry MCP measured none — while costing 793 always-on
tokens, five listing entries and 140 KB of server code. The two parts that carried a
mechanism survive: the real-component preview is now a rung of
`taskmaster:visual-decisions` (`references/real-components.md`), with
`preview-cleanup.sh` and its harness moved to taskmaster, and live registry lookups
route to the registries' own servers — shadcn's (`npx shadcn@latest mcp init`) and
ReUI's hosted `mcp.reui.io` — named in ui-ux's stack skills. What you lose: pointing
and dragging on a canvas, the four lookalike skins, and one install delivering the MCP
servers.

`craft-suite` is two members (craft-layer, ui-ux). `ui-ux` also re-tiers its two
hooks: `preview-guard` returns `permissionDecision: "ask"`, which blocks a tool call
until a human answers, so the README's "both advisory" was wrong about one of them.

Recount: `ls -d plugins/*/ | wc -l` → 30.

## [0.104.0] - 2026-09-14

**hindsight 0.9.0 sees subagents.** The SessionEnd hook now writes one ledger row per
subagent transcript the session spawned (`kind:"agent"`, `agent_type` from the sibling
`.meta.json`) — the channel `turn-cost.sh` calls invisible. `/hindsight:harvest` ranks
and mines agent rows alongside sessions, reports friction per `agent_type`, files a
finding whose evidence is an agent row as a **defect against that plugin's artifact**
rather than a new idea, and tiers every proposal's evidence: *defect* (one transcript
quote), *recurrence* (≥2 sessions, control arm still owed), *outcome* (correlational).
`outcome.sh` skips agent rows so a fan-out does not count as ninety sessions.
`collect.sh` gains a fixture harness. stack-scan 0.7.5 is the regenerated catalog row.

## [0.103.0] - 2026-09-14

**A product review of every plugin as installed: hooks driven with real payloads,
guards classified over a command corpus, the Stop gate fed synthetic transcripts.**
No new process; every change removes a wrong verdict, a false block, or untracked
noise. What was found and what each fix proves is in the per-plugin changelogs;
this entry is the installer's view.

- **command-guard 0.6.0 — a safety gap and three false prompts.** `git push -f`
  (the commonest force-push spelling) was *allowed*: the deny regex could not match
  `-f` as the first word after `push`. git global options bypassed every git rule
  (`git -C /path push --force`, `git -c … reset --hard`) — the form an agent uses
  whenever it works outside its cwd. Both deny now. `git clean -n`/`--dry-run` no
  longer asks (it is the preview the ask tier itself recommends); `git checkout .`,
  `checkout -f`, `restore --source … .` and `crontab -r` join the ask tier; the
  `DELETE FROM` reason no longer claims a WHERE check the rule never made. 30 new
  classification assertions.
- **candor 0.3.2 — two Stop-gate false blocks.** A `~/…:NN` citation was read as
  `/…` and blocked as fabricated; it now resolves under `$HOME`. A docs-only turn
  ("Fixed the typo in README.md" after one `.md` edit) blocked until *any* command
  ran — a turn spent on ceremony, since nothing executable proves prose right; prose
  extensions no longer arm clause 3. Gate state moved into `.claude/candor/`.
- **secret-scanning 0.5.0 — a deny with no exit.** The unbounded deny refused AWS's own
  documentation key (`AKIAIOSFODNN7EXAMPLE`) and `.env.example` placeholder lines on
  every retry, with no allow-file; the only ways through were a heredoc around the
  guard or uninstalling it. A matched value that announces itself as a placeholder
  (ends in `EXAMPLE`, one repeated character, a placeholder word) is released; the
  variable name is never consulted, and a placeholder beside a real key still denies.
- **skill-router 0.16.0 — `@base` marker.** Editing `tailwind.config.js`,
  `eslint.config.mjs`, `.eslintrc.js`, `global.d.ts` or `app.min.js` told the model
  to load two design-principle skills (~14.6 KB) and review a tool config against
  SOLID. A `!@base~<ERE>` alternative on the `*.js`/`*.ts` rows suppresses those
  shapes; source files route as before. Backward-compatible with an older `route.sh`.
- **State hygiene across seven plugins** (candor, code-review 0.18.3, skill-router,
  task-runner 0.34.4, testing 0.9.2, ui-ux 0.22.3, and `/task-runner:run`'s
  registration step): every state directory a hook writes under the user's
  `.claude/` now carries a self-ignoring `.gitignore`. Observed live: a user repo
  with eight hand-written ignore lines for plugin state and still two untracked
  entries in `git status`; overseer's own acceptance protocol names the same files
  as "other plugins' scratch". One harness assertion per plugin. Residual: state the
  MODEL writes from skill prose (`.claude/taskmaster/`, `.claude/approaches/`,
  `.claude/cc-phase.json`) is not covered; task-runner's is, via a prose line at
  registration plus the hooks that fire on a run's first edit.
- **database 0.8.3** — the destructive-SQL guard now asks on Laravel's
  `Schema::drop*(` (the spelling of `DROP TABLE` it was blind to).
- **debugging 0.3.18** — the stuck-loop reminder recognises *failing again*, *nothing
  works*, *still crashing*, *third time*; questions stay silent. Its README now
  documents that it ships a hook at all, and the `CC_REMIND=off` switch.
- Hook comments in six plugins no longer cite the removed `lean` plugin's hook as a
  pattern source.

**Reviewed and left alone, recorded here so nobody re-derives it:** the taskmaster
clarify reminder fires on "fix the typo in the README" (its own one-line "trivial"
escape is the designed cost); the skill-router tool-fit catalog costs ~1.6k tokens once
per session; skill BODIES loaded by routing rules remain the unmetered channel the
budget script names; every bundle is OVER the 200k skill-listing floor as documented.
Nothing here claims a measured speed or quality gain — the evidence is verdict tables
and harness cases, not sessions.

## [0.102.0] - 2026-09-14

**The consolidation: 37 leaves and 8 bundles become 27 leaves and 4 bundles.** The
plan, the lens reviews, the measurements and the per-wave records are in
`rationale/marketplace-consolidation-plan-2026-09-14.md`; this entry is the
installer's view. Every removed name but one is in `pc_removed_refs`' lists, so a
stale reference fails the build; `lean` is deliberately outside them (the check's
header says why — its name is an English word), so a stale `lean` pointer is a
review catch, not a gate catch.

- **Removed outright:** `payments`, `llm-app` (their skill bodies were the shape
  measured at zero), `lean` (its PostToolUse fired on every edit with no filter; the
  host's `/simplify` covers it).
- **Merged, names retired — install the target:** `system-design` → `code-architecture`
  (`event-driven` → `resilience`); `plugin-scout` + `vercel-skills-scout` → `stack-scan`
  (`/stack-scan:suggest`, `--skills` for skills.sh); `theme-design` + `design-lab` →
  `design-studio` (`/design-studio:init|export|preview`); `terse` → `candor`
  (`/candor:level`, `/candor:check`; the crew agents and the commit and compress
  commands dropped); `fresh-take` → `approaches` (`/approaches:consult`);
  `orchestration` → `task-runner` (both skills, the lint, the `ultra-assess` boost hook).
- **One Stop gate.** `candor/hooks/gate.sh` carries four clauses: the two it had, the
  evidence-at-claim clause that was `code-architecture/hooks/evidence-gate.sh`, and the
  registered-run clause that was `task-runner/hooks/completion-gate.sh`. `CC_EVIDENCE_GATE`
  and `TASK_RUNNER_STOP_GATE` still downgrade their clause alone.
- **Review entries.** `/code-review:review` is the one review surface and loads every
  installed rubric; `/web-dev:review`, `/laravel:review`, `/database:review`,
  `/ui-ux:review` and four of `resilience`'s five review commands are retired
  (`/resilience:review [--concern]` remains).
- **Bundles, 8 → 4.** `core-suite` (was `always-on-suite`, with `code-review` from
  `quality-suite`) and `workflow-suite` (was `taskmaster-suite`, absorbing `process-suite`
  and `quality-principles-suite`; fifteen members, `skillListingBudgetFraction: 0.04` at
  200k) are new names; `frontend-suite` is unchanged and `craft-suite` keeps its name
  (its two design members became one, `design-studio`); `php-suite` is
  gone — `laravel`, `web-dev` and `code-review` are install-by-name. An installed retired
  bundle: run its own `uninstall` command, then install the successor.
- **Lanes.** Every plugin's `lane.tsv` now declares the `plan`, `ship` and `verify`
  phases where it does that work (code-architecture, task-runner, git-workflow,
  taskmaster); `plan` had no row anywhere before.
- **Declined on measurement, recorded in the plan:** one PostToolUse envelope per
  plugin (§4.3), one UserPromptSubmit aggregator (§4.4), worker agents 10 → 7 (§4.6:
  two of the four carry refusal constraints the section's own test keeps; the saving is
  ~150 always-on tokens on an install no bundle produces), and `overseer` →
  `taskmaster` (§3.1: the on-invoke corpus ratchet, `scripts/plugin-corpus-baseline.json`,
  would need ~50 KB cut from taskmaster's prose — a wave-4 ablation decision, not a
  packaging one). `overseer` stays a leaf.

## [0.101.0] - 2026-09-11

**New plugin `overseer` (0.1.0)** — a program-level product owner for long,
multi-session, multi-branch builds. `/overseer:start "<goal>"` inventories the
project and the installed plugins in every scope (`scripts/capability-scan.sh`),
asks one clarifying round, writes a charter and a milestone roadmap, then delivers
each milestone on its own branch by briefing taskmaster and task-runner with
skill-pinned dispatch prompts. `scripts/program.sh accept` is the gate: a
milestone closes only with nine file-backed evidence kinds recorded — tests,
browser happy-path, browser error-path, three viewports, console-clean, keyboard
and reduced-motion — and `dispatch check` refuses a prompt whose discipline
preamble is reworded or that pins no existing skill path. `/overseer:resume`
continues in a fresh session; a SessionStart hook announces an open program.
Hardened by two recorded simulations before landing. Joins no bundle.

## [0.100.0] - 2026-09-03

**`claude-authoring` removed from the marketplace — demoted to project skills.**
The authoring doctrine (four laws, has-teeth, skill/agent/hook/plugin authoring,
routine-detector, project-skill-suggester, the five `new-*` scaffolds) has one
user, this repository, so it now lives as tracked project skills under
`.claude/skills/` and is no longer installable. An existing installer should
`claude plugin uninstall claude-authoring@cc-plugins-marketplace`; nothing else
depended on it. Sixteen plugins re-point their doctrine citations to
`.claude/skills/authoring-skills/SKILL.md (in the marketplace repository)` — prose
only. Also in this release: `pc_rules_owner` (a router rule's owner must ship its
skill), `pc_deference_edges` (a "defers to <plugin>" claim needs a lane edge),
generated lane rows for every chassis artifact, and `claude plugin validate
--strict` as the last CI step (`scripts/official-validate.sh`). Full record:
`rationale/marketplace-standard-review-2026-09-03.md`.

## [0.99.0] - 2026-09-03

**plugin-scout 0.15.0 — `--full`, the stack-aware mass installer.**
`/plugin-scout:suggest --full` installs every marketplace leaf that is any-stack or
matches the detected stack — leaves only, never a suite — and skips just what is
bound to a stack the repo does not have, per the new
`references/stack-relevance.md` (four classes, a domain-bound rule for `payments`
and `llm-app`, a fired-signal-always-wins rule so `--full` never installs less than
`--yes`). It prints a plan first — exclusions with reasons and the `--stack` token
that includes them, hooks by event, MCP servers local/remote, and the set's
skill-listing cost against the 6,000 / 30,000-char caps with the
`skillListingBudgetFraction` lever — then one confirm; `--full --yes` skips it.
`--stack a,b,c` names a stack the manifests do not show yet. On a Laravel +
Inertia + React app nothing is stack-mismatched: no Vue or Nuxt plugin exists to
skip, and Next.js and React Native are skills inside `web-dev`, so it excludes only
the two domain leaves. The contract sentences that said tier 3 never installs are
qualified with `--full` across the skill's references.

- `pc_scout_names` now reads `references/stack-relevance.md`'s `Plugin` column, with
  three fixtures in `scripts/smoke/scout-names-tests.sh`.
- always-on baseline: `plugin-scout` 156 → 157, `always-on-suite` 1701 → 1702.
  always-on-suite's listing now sits at 5,999 chars against the 6,000-char floor,
  so its README gained the `skillListingBudgetFraction` section the other
  over-floor bundles carry — the next description byte would otherwise fail
  `pc_listing_declaration` naming the bundle, not the plugin that grew.

## [0.98.0] - 2026-09-02

**design-lab 0.2.0 — the shadcn-studio sandbox is gone; the UI layer is library-agnostic.**
`/design-lab:stage`, the `studio` and `deep-staging` skills, the vendored Vite +
shadcn `template/` and its cleanup script are removed. A sandbox that ships one
component library renders components the project does not have, so it decides
nothing about a project on MUI, Astryx, a registry, or vanilla Tailwind — and the
usage ledgers showed the pair fired in four attributed turns against zero for
`deep-staging`. `/design-lab:preview` (`real-preview`) is the one renderer: detection
now accepts any UI library dep, variants import components the way the app does,
and a greenfield or host-less stack falls back to `taskmaster:visual-decisions`
instead of scaffolding. The variant-substance rules deep-staging carried (lane,
depth matrix of states, serves/trades/breaks) survive as
`real-preview/references/variant-depth.md`; the dataviz cheat-sheet moves beside it.

- Consumers re-pointed: `ui-ux` 0.19.5 (`/ui-ux:build`), `craft-layer` 0.48.4
  (craft, sections, section-decisions, README), `taskmaster` 0.41.5 (brainstorm,
  visual-decisions), `plugin-scout` 0.13.13 (catalog + the components.json signal
  row), the craft-suite / frontend-suite / taskmaster-suite READMEs.
- `stack-scan` 0.6.2: the licence-scan transitivity harness read the studio's
  lockfile as its real-data fixture; that lockfile is now frozen under
  `scripts/__tests__/fixtures/transitive-mpl/` so the twelve-MPL assertion still runs.
- always-on baseline: `design-lab` 738 → 599 tokens, hand-applied.

**ui-ux 0.20.0 — Material UI and a library-agnostic component-libraries skill.**
`mui-best-practices` (v9 stable, v8 skipped, CSS-variables theming, `slotProps`,
MUI X pinned separately, Base UI as the headless sibling) and `component-libraries`
— the floor for any React component library without a sibling skill: detect from
the manifest, build in what the project has, copy-in vs dependency ownership,
tokens through the library's theme channel, the a11y contract of headless
primitives, and `references/library-map.md` covering Base UI, Radix, React Aria,
Ark UI, Headless UI, Ariakit, Mantine, Chakra, Ant Design, HeroUI, Reshaped,
Untitled UI, Kibo, daisyUI. Review/build commands, both agents and `lane.tsv`
route to them; `skill-router` gains an `@mui/*` digest rule; `plugin-scout`
0.13.14 adds the component-library dependency signal.
- craft-suite 0.4.1: description drops "a shadcn staging sandbox" (stale since
  design-lab 0.2.0). frontend-suite now overflows the 6,000-char floor listing
  budget (~6,400) and declares it in its README like craft-suite does.
**React and Vue 3 as first-class app stacks on Laravel + Inertia.** `web-dev`
0.6.7: `frontend-reviewer` grades React and Vue 3 in their own vocabulary
(`computed` vs `watch`, reactivity unwrapping, `defineProps`/`defineEmits` on one
side; derived state, effect deps, keys on the other) and treats Inertia page props
as the server state; no idiom skill is added, per the measured-zero record.
`skill-router` 0.14.11 routes `*.vue` and `*.jsx` to `a11y-audit`. `ui-ux` 0.20.1:
`component-libraries` covers Vue libraries (Reka UI, shadcn-vue, PrimeVue, Vuetify,
Element Plus, Naive UI, Quasar, Nuxt UI).
- always-on baselines hand-applied: `ui-ux` 739 → 968, `craft-suite` 2675 → 2765,
  `frontend-suite` 1534 → 1763 (activated 1566 → 1795), `taskmaster-suite`
  4031 → 4260 (activated 4063 → 4292); then `web-dev` 360 → 378, `ui-ux` 969,
  `frontend-suite` 1782 (activated 1814), `taskmaster-suite` 4261 (activated 4293), `php-suite` 1043.

## [0.97.0] - 2026-09-02

**Consolidation: 52 leaf plugins to 36, 10 bundles to 8** — one plugin per install
unit, one commit per merge, every absorbed skill keeping its name. The shape, the
bundle-cost measurements, and the seven proposed merges deliberately NOT made (each
with its recorded reason) are in `rationale/2026-09-02-web-dev-merge.md`.

| Keeper | Absorbed |
|---|---|
| `web-dev` 0.6.x | nextjs, react-native, vite → `/web-dev:review`; `frontend-reviewer` pins `model: opus` as a role floor |
| `laravel` 0.7.x | inertia → `/laravel:review` loads Inertia when the manifests show it |
| `database` 0.6.x | sql, mariadb → `/database:review` (engine detected first); `db-suite` removed |
| `devops` 0.6.x | dev-env → `/devops:init`, Docker rubric inside `/devops:review` |
| `stack-scan` 0.6.x | packages → `/stack-scan:audit` |
| `ui-ux` 0.19.x | a11y → `/ui-ux:audit` + `a11y-engineer` |
| `craft-layer` 0.48.x | threejs → `/craft-layer:review` |
| `api-design` 0.7.x | api-docs-first → `/api-design:check`, `/api-design:drift` + the reminder hook |
| `resilience` 0.3.x | observability, performance → `:observability-review`, `:performance-review`, two workers |
| `code-review` 0.14.x | comment-discipline → `/code-review:comment-review` + three write-time hooks |
| `design-lab` 0.1.0 (new) | design-preview, shadcn-studio, registry-source; `product-suite` removed |

- Bundles re-pointed: `frontend-suite` 8 → 3 members, `php-suite` 5 → 2,
  `craft-suite` 7 → 3, `quality-principles-suite` 9 → 5, `quality-suite` 8 → 7,
  `process-suite` swaps api-docs-first for api-design. Baselines hand-applied and
  arithmetic-checked per merge.
- `skill-router` 0.14.x: every routing row and the SessionStart primer name the new
  owners; the catalog relevance filter asserted both ways for web-dev.
- `scripts/lib/plugin-checks.sh`: `pc_removed_refs` learns the fourteen moved plugin
  names in plugin forms only (`/vite:review`, `plugins/vite`, `**vite**`, "vite plugin")
  with a boundary that keeps package names legal; `pc_pick_parity` stays (its second
  plugin stays too).
- Five rules adopted from a review of `mattpocock/skills` — `debugging` 0.3.14
  (tagged probes, credentials out of the transcript), `taskmaster` 0.41.2 (grill's
  frontier rule), `testing` 0.8.7 (tautology tell, named seams), `git-workflow` 0.4.1
  (conflicts by intent, never `--abort`). Recorded, unmeasured.

## [0.96.1] - 2026-08-31

**Fifteen review findings fixed** — a high-effort review of the day's branch
confirmed 15 defects; all are addressed here. The substantive ones:

- `scripts/turn-cost.sh` no longer hangs on a flag missing its value, bounds
  `--project` at a path boundary, computes a real p90 (the old index equalled
  MAX for n≤10), uses one median in both output modes, rejects non-numeric
  values instead of crash-then-exit-0, and `--help` prints the header only.
- `skill-router` 0.14.3: a plain FILE squatting the once-per-session marker no
  longer re-injects the ~9 KB catalog on every prompt; squat case harnessed.
- `context-budget.sh`: the documented `LISTING_FRACTION` override now works and
  takes the CLI's own unit (0.01/0.02/0.03 — the old integer-percent variable
  crashed on exactly the values the bundle READMEs teach); the NEAR band covers
  both sides of the cap (100–103% no longer prints a confident OVER); and the
  entry-cost walk is ONE shared helper (`pc_listing_entry_cost`) used by both
  the gate and the channel — the two by-value copies disagreed by their
  separator models, so every bundle README's "recompute" step failed.
- `pc_listing_declaration` is now harnessed (watched fail, clear, bless, and
  pass-under-floor in `hook-budget-tests.sh`) and counts with pinned `LC_ALL=C`
  — deterministic bytes, ~1% above the CLI's chars, conservative for a floor.
- The removed-artifact guard learns the backtick-name + "bundle(s)" shape that
  let six shipped docs keep offering the deleted `everything` bundle; all six
  rerouted, historical changelog lines blessed.
- Superseded-cap prose swept: taskmaster-suite README/CHANGELOG, plugin-scout's
  "installs most of the universal tier" claim (now 2 of 8 core picks, and says
  so), claude-authoring's two docs, CLAUDE.md's channel table, the bundle
  table's mixed 4-vs-3 bytes/token conversion, and the rationale doc's
  subagent-starvation claim (wrong; superseded in place with the evidence).

## [0.96.0] - 2026-08-31

**The listing cap measured, and the four over-floor bundles made to say so.**

The skill-listing budget is not the ~15,000-char constant this marketplace had
been designing against — it is a formula, read out of CLI 2.1.251:
`contextWindowTokens x bytesPerToken x skillListingBudgetFraction` (default
0.01; 3 bytes/token on current models). That is **6,000 chars on the default
200k window and 30,000 on the 1M tier** — the same install can be broken on one
and fine on the other, and only the bundle can warn the user.

- Four bundles overflow the 200k floor: `taskmaster-suite` (~15.4k),
  `craft-suite` (~8.7k), `process-suite` (~8.3k), `quality-principles-suite`
  (~7.9k). Each now declares the requirement in its README and names the fix:
  `skillListingBudgetFraction` 0.02 (0.03 for taskmaster-suite) in the
  project's settings.json, or the 1M tier. The fraction is a ceiling, not a
  purchase — under budget it changes nothing.
- **New gate `pc_listing_declaration`**: a bundle over the 6,000-char floor
  without that declaration fails the build. Watched fail on all four before the
  declarations were written. It gates the string's presence, not its numbers.
- `context-budget.sh`'s listing channel now computes the real formula (both
  budgets printed per row), costs entries the way the CLI does
  (`name + 4 + min(desc,1536)`), and no longer compares bytes to a char cap.
- No members were cut and no leaves were touched: all 52 leaf plugins fit the
  200k floor individually — the overflow is a property of bundling, so the
  honest fix is declaration plus the host's own lever, not deleting a third of
  each bundle.

## [0.95.0] - 2026-08-31

**`taskmaster-suite` cut from 32 members to 10**, and the listing channel that
measures it corrected to count the unit it claims to.

The bundle was 156 description-bearing artifacts and 29,100 chars against a
~15,000-char skill listing — 2.0x — so roughly half of it arrived name-only, the
surviving half varying between identical reloads, and the pipeline core was as
exposed as anything else. It now ships the pipeline and only what it dispatches
into: taskmaster, task-runner, orchestration, code-architecture, approaches,
stack-scan, skill-router, ui-ux, testing, security. The other 22 are still
shipped and still work — install them directly.
See `plugins/taskmaster-suite/CHANGELOG.md` for the full list and the reasoning.

**A measurement bug found at the margin, worth more than the cut.**
`context-budget.sh`'s listing channel compared `wc -c` **bytes** against a cap
documented in **chars**. On this em-dash-heavy corpus that is a ~3% inflation:
the trimmed suite read 15,016 bytes — OVER — against 14,581 chars, under. The
channel now counts characters, the unit the host's own docs state.

It also stops claiming precision it does not have. Which unit the host counts is
**unverified**, so an install within 3% of the cap now reports **`NEAR (N% of
cap, no headroom)`** instead of a verdict. The trimmed suite lands there at
**99%** — it fits today, and one new skill in any member puts it over. Reporting
that is the point; a cut that looked clean and was one commit from stale would
have been the same failure this marketplace keeps writing about.

Also: an `OVER` status now says on every run that it is a **reachability**
warning and never a cost one — the host drops the overflow, so it is never
charged, and the fix is fewer artifacts rather than shorter descriptions.

## [0.94.0] - 2026-08-31

**The `everything` meta-bundle removed.** It advertised all 52 leaf plugins in
one install and could not deliver them: 224 description-bearing artifacts,
43,936 chars of description, against a host skill listing whose **~15,000-char
absolute default binds before the documented 1%-of-context fraction**. About
three quarters of its catalogue arrived name-only, and *which* three quarters
varied between identical reloads.

The removal is argued on **reachability, not cost**.
`rationale/2026-08-31-token-cost-review.md` measured the always-on surface at
**~1% of a session's spend** against **61.8% for cache reads**, and showed that
description text above the listing cap is *dropped by the host and therefore not
charged* — so trimming it saves approximately nothing, and a bundle that
overshoots the cap is a dispatch defect wearing a cost defect's clothes. The
prior run had already measured description-trimming at 1.8–2.8%; the only route
under the cap was ever fewer artifacts.

Consequences worth knowing:

- **A gate was rehomed, not lost.** `validate.sh`'s README leaf-count check lived
  inside `if [ -f "$EV" ]` and would have died silently with the bundle. It is now
  unconditional. Removing an artifact can remove a gate riding on it, and nothing
  warns you — that is the transferable lesson.
- **What is genuinely gone:** nothing now asserts that a new leaf plugin joins
  *any* bundle. There is no aggregate install to omit it from, so the old failure
  mode is retired rather than unguarded, but a leaf that belongs in a themed suite
  and is left out is now a WARN nobody writes.
- **`everything` joined the removed-artifact denylist** (`pc_removed_refs`), which
  matches reference shapes only — bare "everything" is ordinary English and appears
  ~200 times in shipped prose. Watched fail before shipping.
- **The README's cap figure was wrong and is corrected.** It claimed ~10k tokens at
  1M context; this repo's own live observation
  (`marketplace-necessity-review-2026-08-26.md`) recorded ~19,949 chars stripped at
  1M. A bigger window does not buy the catalogue back.

Install a themed `*-suite`, or the leaves you want.

## [0.93.0] - 2026-08-26

**Nine measured-zero stack plugins removed: php, postgresql, vue3, nuxt,
node-backend, livewire, mysql, i18n, react.**

Executes the conclusion `rationale/marketplace-necessity-review-2026-08-26.md`
drew from evidence already on record: per-version idiom maps ablated to zero
delta twice (`rationale/measured-zero-shapes.md`), and the surviving defence —
manifest/lockfile-reading behaviour — ablated to zero on 2026-08-20
(`rationale/eval-ablation-2026-08-20.md`), with every blind control reading
`composer.json` unprompted. The nine cost ~1,700 always-on tokens against a
host skill-listing budget the catalogue overshoots several-fold; the necessity
review's addendum records the listing being evicted live, nondeterministically,
in an ordinary session.

Kept deliberately, each with its reason on record: `nextjs`, `react-native`,
`mariadb` (inverted-advice survivors), `threejs` (load-bearing for
`craft-layer`/`craft-suite`), `sql` (the engine-agnostic floor `database`'s
chassis binds to), `laravel`, `inertia`, `vite`, `packages` (ships a real
licence-scan mechanism). The `everything` bundle stays installable at 52
leaves.

Fallout, all gated: bundle memberships shrank (`everything` 61→52, `php-suite`
6→4, `db-suite` 5→3, `frontend-suite` 12→8, `product-suite` 3→2, each bumped);
`database`'s worker re-pointed to `sql`+`mariadb`; `web-dev`'s agents and
`laravel`'s worker re-pointed to surviving skills; `skill-router` lost 32
rules/blessing lines and its manifest-priming branches for the removed skills;
READMEs and the catalog regenerated.

## [0.92.0] - 2026-08-18

**New plugin: `candor` 0.1.0 — candour as a mechanism, not a pep talk.**

A plugin that only said *do not hallucinate, do not flatter, do not fold under
pressure* would be the shape this marketplace has already measured at zero
(`rationale/measured-zero-shapes.md`, shape 2: canonical-doctrine checklists — the
treatment's findings were a strict subset of a blind control's, and the control
additionally caught a real logic bug). So `candor` ships the two clauses a script
can prove and is explicit that everything else is measured, not enforced.

`hooks/gate.sh` is a blocking `Stop` hook with two clauses. **Fabricated citation:**
the final assistant message cites `path/file.ext:NNN` that resolves to no file under
`cwd`, or to a line past the file's end — a `file:line` reference asserts "I read
this", and when it resolves to nothing that assertion is false on disk.
**Unevidenced reversal:** the last user message is challenge-shaped pushback
carrying no correction of its own, the final message retracts, and no tool ran in
between — sycophancy with the evidence step skipped, decidable from transcript
order rather than tone. Modes `CC_CANDOR_GATE=block|warn|off`; fails open on
missing `jq`, an unreadable transcript, or empty text; one block per distinct final
message. Both clauses judge the final message ALONE — the sibling gate in
`code-architecture` documents a measured window-bleed defect from matching a claim
and its escape over a rolling window in both directions, and a single-message
window cannot bleed.

What it does NOT carry, stated because a gate reads stronger than it is: only
`file:line` is checked and never a bare path (a bare path is routinely a file the
turn proposes to create), so an invented API, package or flag is caught by nothing
here — only an invented location. Any tool call counts as re-checking, so a `git
status` satisfies clause 2. Pushback detection is a regex over one message, and a
user message carrying its own evidence disarms the clause on purpose: agreeing with
a correction that arrived with evidence is reading, not sycophancy.

`/candor:check` runs `scripts/candor-scan.sh` over the session transcript and prints
six counts — the two gated axes plus flattery openers, apologies, defensive
phrasing and emotional intensifiers — and always exits 0. Those four are ungated
deliberately: no regex separates "you're right" said because it is true from the
same words said to please, and a gate that cannot tell them apart trains the model
to drop the phrase rather than the behaviour. Standing: **recorded**.

The `straight-talk` skill is six orderings rather than sentiments — evidence before
claim, the disagreement before the concession, a reversal treated as a finding
needing its own evidence, "I don't know" shipped with the command that settles it,
scope honesty stated when decided rather than in a footnote, correction without
performance — and carries its own standing table naming which two have teeth and
which four do not. Completion-claim territory is yielded to
`code-architecture:evidence-gate` in `lane.tsv` rather than duplicated.

64 author-time cases across three harnesses (`plugins/candor/scripts/__tests__/`),
run in CI through the shared `plugins/*/scripts/__tests__/*.test.sh` step. The
third, `install.test.sh`, carries the install shape nothing else here tests: it
copies the plugin to a temp directory, resolves the hook by expanding
`${CLAUDE_PLUGIN_ROOT}` from `hooks/hooks.json` the way the host does, fails if
that path resolves back inside this repository, and drives it against a consumer
project that is not a git repository with full-shape transcript entries.

Two false-positive classes were found by running the scan over 47 real session
transcripts (~3.8k assistant messages) and were closed before release. The
citation resolver gained a basename fallback, because the common real shape is an
ABBREVIATED path (`craft-layer/asset-sourcing/SKILL.md` for a file at
`plugins/craft-layer/skills/asset-sourcing/SKILL.md`), not an invented one — so
only a basename existing nowhere counts as fabrication, and a real filename under
a wrong directory now passes silently. The `defensive` axis dropped the bare
`you asked for` pattern, which produced 4 hits on one 719-message transcript and
every one was a neutral back-reference. The scan also resolves citations against
the transcript's own recorded `cwd` rather than the shell's, and prints that root:
pointing it at a session that ran elsewhere previously reported 78 real paths as
missing.

**everything 0.25.0, quality-suite 0.11.0 —** both gain `candor` as a dependency;
`quality-suite`'s description names it, since a bundle that claims a set must
contain it.

## [0.91.0] - 2026-08-14

Three defects closed from a full 69-plugin audit. Both executable-layer findings
were invisible to a green run — each lived in a rule whose own harness exercised
only the shape that already worked.

**secret-scanning 0.4.0 — the generic deny rule was lowercase-only.** The
`assigned secret literal` tier, the catch-all that exists precisely to cover what
the six provider patterns miss, matched case-sensitively. `SECRET=`, `API_KEY=`,
`TOKEN=` and `PASSWORD=` passed while their lowercase twins denied on identical
values — and environment variables, which is where an assigned literal actually
lives (`.env`, compose `environment:`, Actions `env:`, k8s, Dockerfile `ENV`), are
uppercase by convention. Fixing the case exposed a second, independent defect in
the same rule: the trigger word had to sit immediately before the operator, so the
canonical `AWS_SECRET_ACCESS_KEY=` missed on the intervening `_ACCESS_KEY`. Both
are closed — a `detect_i` twin plus a `([_-][A-Za-z0-9]+)*` separator tail scoped
to env-var naming, so `tokenizerConfig` stays clean. The provider patterns stay
case-SENSITIVE on purpose: `AKIA` and `AIza` are literal prefixes and `-i` would
loosen them toward prose. Harness grows 14 → 23 rows, including the camelCase
rejections that hold the widening.

**code-review 0.11.0 — debt-scan could not see Pest skips.** `P_SKIP` covered
PHPUnit's `markTestSkipped` but not Pest's chained `->skip()`/`->todo()`, so a Pest
suite's quarantined tests counted zero while the same project's PHPUnit-style skips
counted normally. **Upgrade note:** `skipped_tests` will RISE on Pest projects at
first run, so an existing `.claude/debt-baseline.json` may fail `--check` on a tree
nobody touched — that is the ratchet reporting debt it previously could not see.
Re-run `--update-baseline` once to re-level. Seven per-runner skip fixtures added,
each asserted in an isolated tree, because the aggregate assertion was satisfied by
one `it.skip` in one TypeScript file — which is exactly how the gap survived.

**craft-layer 0.46.1 —** `motion-tiers` omitted `references/reduced-motion.md` from
its own `## References` index while six sibling skills cite that file by relative
path. A reader loading the skill and working from its index never reached the shared
gate mechanism. Added first in the list; the `gotchas.md` entry was compressed by one
line to hold the 150-line body ceiling at exactly 150.

Audit scope and method, including what it did NOT establish: `taskmaster-docs/`
(working area) and the integration simulation's own results file.

## [0.90.0] - 2026-08-11

Delivery-layer overhaul from the full marketplace review (D1-D11), plus the
scope-aware suite uninstall rewrite.

- **New bundle `craft-suite`** — the creative-build studio (craft-layer,
  design-preview, shadcn-studio, registry-source, threejs + required
  companions ui-ux, a11y) split out of frontend-suite, which drops from
  ~3.3k to ~1.4k always-on tokens for ordinary frontend work.
- **testing moved** from quality-suite to quality-principles-suite; both
  membership rules now state their tier honestly (prose, not script-checked).
- **skill-router delivery fixed**: inline nudges ship as one PostToolUse
  `additionalContext` envelope (previously dead stdout the model never saw);
  plain `.ts`/`.js`/`.py` edits route to low-cognitive-load +
  solid-principles; migrations co-fire database-design; low-confidence
  signals flush on the next prompt instead of SessionEnd; nudges name the
  SKILL.md path so subagent contexts can act on them.
- **Clarify-before-code is the default**: taskmaster's reminder became a
  lottery-exempt priority directive (wider verbs, no length cap), with an
  opt-in once-per-session PreToolUse clarify gate (`CC_CLARIFY_GATE=block`).
- **Nothing decided unilaterally**: approaches' opinion-round and
  approach-deliberation surface their pick via AskUserQuestion by default
  (`CC_AUTOPROCEED=on` / hands-off goal runs opt out).
- strategy-catalog demoted to approach-deliberation's
  `references/strategies.md`; task-orchestration's delegation overlap cut
  with description discriminators both ways.
- **Model-tier scoping convention** (authoring-skills): All models vs
  Compensation (worker-tier) markers + skip-clauses, tiered on the
  role-floors ladder; worked example in plan-before-code.
- **Suite `:uninstall` commands rewritten** to work on real machines:
  scope-aware discovery via `claude plugin list --json`, removal set computed
  from the bundle's own manifest (auto-install markers are commonly absent,
  so `--prune` alone removes nothing), explicit confirmation, per-scope
  uninstalls.
- Seven plugin descriptions de-jargoned; WARN-tier plugin.json description
  linter; four-laws glosses in CLAUDE.md; DYNAMIC_CEILING 2600 → 2800
  (reviewed raise covering the deliberate delivery-channel spends).

## [0.89.0] - 2026-07-27

**New bundle `product-suite`** (payments, i18n, llm-app): the product-domain
disciplines — each a domain skill plus a review command — get a suite parent
instead of living un-suited; ~0.3k always-on tokens. The three remaining
un-suited leaves are now standalone **by declaration**: `node-backend`
(tier-1 signal is its distribution path), `fresh-take` (hook + stronger-model
consult are per-install opt-ins), `ultra-deep-research` (token cost chosen
per install) — each README carries a "Suite membership" section naming the
standing (recorded).

**plugin-scout 0.4.0.** Installs are now repo-scoped, never user-global:
default `--scope local` (gitignored `.claude/settings.local.json`),
`--persist` switches to `--scope project` and verifies the settings shape the
CLI leaves behind. The tier-1 signal table drops the `vue2`, `typescript`,
and `javascript` rows — those plugins were removed in the baseline-tested
stack kills (rationale/stack-skill-baselines.md, commit bb8f2d2, which
shipped without a changelog entry) but the table still suggested them, so
scout could recommend an install that
fails; vue ^2 / ambiguous vue majors now get a report line instead of a
suggestion. `frontend-suite` 0.7.1 stops advertising JavaScript/TypeScript
members it no longer has.

## [0.88.0] - 2026-07-27

**Three plugins removed: `playwright`, `puppeteer`, `automation-builder`.** The
browser-automation trio was un-suited (installable only individually or via
`everything`), sink/source-only in the marketplace's composition graph, and its
keyword reminder hooks were the most frequent misfire source. Removal via
`scripts/remove-plugin.sh`; the `navigator` chassis kind, its template, its
sample fixture, and the `proceed-closer` block leave with the only two plugins
that used them. `everything` drops 14,424 → 14,084 always-on description tokens
(66 leaf plugins). References to the `@playwright/test` npm library in
craft-layer's gates and the testing chassis are untouched — the library is not
the plugin.

## [0.87.0] - 2026-07-27

A debloat that started as a review and ended up rewriting the gates that caused the
bloat. `everything` drops 14,694 → 14,424 always-on description tokens.

**The 100-line SKILL.md floor is gone.** It failed the build for a skill that said its
piece in 60 lines, so bodies were padded up to clear it: 58 of 139 skills sat pinned to
a budget edge, 35 of them at 100–109. The 150-line ceiling stays. Every one of the 11
sites that taught the floor was updated, including the scaffolder and a frozen string in
a CI smoke harness.

**Gates that lied now tell the truth.** `validate.sh`'s leaf-count check was a vacuous
no-op — its regex could not match README's own wording, so it shipped the exact 72-vs-69
drift it was written to catch. `CLAUDE.md` said "run all four" against 19 CI steps, and
listed a warn-only script as blocking. A `rationale/` directory now exists, because
`CLAUDE.md` sent tracked docs to a location that was gitignored.

**A typo no longer trips three gates.** Doc-only plugin changes stop demanding a semver
bump; the description budget gains a stated 2-token tolerance (scaled for bundles, which
sum their members); the jargon denylist stops rejecting "credit card 16 digits", "the
backlog of user stories" and "finding #2 in the OWASP report", and finally has fixture
coverage in both directions.

**The four laws.** Proportionality, honest limitation, the theater test, and admission
were each independently re-derived across the marketplace under different subject
headings — proportionality at 18 sites in 5 plugins, honest limitation in four mutually
unaware vocabularies. They are stated once now, in the `authoring-skills` skill
`CLAUDE.md` already designated as the home, and 34 files cite them instead of each
owning a private copy. Zero new always-on tokens.

**craft-layer 2,177 → 1,849 tokens, 16 → 13 skills.** `sprite-motion` folded into
`motion-tiers` (it self-declared as that skill's tier 4 in its own first line);
`motion-sequencing` deleted (its own text said theatre.js went inactive in Aug 2023);
`theming-system` moved to `ui-ux`, beside the two skills that already owned the same
concern; 471 lines of design essay moved out of the plugin to `rationale/`.

**Boost hooks stop firing on quotations.** A pasted log or "don't use ultra-goal here"
used to inject the directive — for `ultra-goal`, a full hands-off autonomy contract.
Hooks now ignore quoted spans, look only at the opening 200 characters, refuse negated
mentions, and refuse their own banner echoed back. `CC_BOOST=off` disables every boost
hook; per-plugin switches disable one each.

**New gates.** Chassis preserve-blocks, so a generated file can differ by one region
without opting out of generation entirely. A corpus-based content co-fire check for
`skill-router` — the existing pattern-equality test was structurally incapable of seeing
content-row collisions, and one ordinary React component fires four content skills at
once. Opt-outs must now name the file they exempt; one entry used to exempt all four
chassis-shaped kinds.

Merged: `agent-conventions` into `authoring-agents` (both fired on "write me a new
reviewer agent" and neither referenced the other). Trimmed: `database-design` to cite
`sql` rather than restate it — the merge was dropped because `plugins/database` ships a
destructive-SQL guard hook that `plugins/sql` does not.

## [0.86.0] - 2026-07-27

Three ambient-hook plugins retired, and a fresh-eyes debloat of the craft-layer surfaces.
Both halves came from one complaint: too many folders appearing inside projects, and a
`/craft-layer:craft` that had grown to trip over its own rules.

### Removed — HARD DELETE, and it will break installs

**`compaction-advisor`, `intent-guard` and `reuse-guard` are gone from this marketplace.**
There is no deprecation window. Anyone with them installed gets a resolution failure on their
next marketplace refresh and must uninstall manually:

```
/plugin uninstall compaction-advisor
/plugin uninstall intent-guard
/plugin uninstall reuse-guard
```

They were removed for one shared reason: each registered hooks that wrote a dedicated
`.claude/<plugin>/` directory into **every project they ran in**, and two of the three also
fired on every turn or every edit. `intent-guard` was the heaviest object in the marketplace
by ambient cost — three hook events, one on `UserPromptSubmit`, one on `PostToolUse` for
`Edit|Write|MultiEdit|NotebookEdit|Bash|Agent`, one on `Stop`. `reuse-guard` ran a repo-wide
`grep -rlEI` on a 10-minute TTL on every edit. `compaction-advisor` shipped no skill and no
command at all — 144 lines of turn-counter whose entire output was one advisory line at turn
50.

**Two capabilities survived, as skills in the plugin that already owned the adjacent seam:**

- `drift-review` → **`code-architecture`**. Reviews the whole diff for a unit of work against
  the declared task, for drift and cut corners, at the moment work is called done. It now
  derives its diff base from `git merge-base` instead of a state file, and takes the task from
  the invoking context instead of `intent.json`.
- `reuse-hygiene` → **`code-review`**. The pre-reuse check that a symbol is not deprecated or
  orphaned, with the former Tier-2 pass (dead-code tool shellout, export-aware orphan
  detection, deprecated-reference report) absorbed into the skill body.

**Three commands were NOT ported and are gone**: `/intent-guard:intent`,
`/intent-guard:status` and `/reuse-guard:check`. The first two existed only to read and write
the state directory that no longer exists; the third's capability lives in the
`reuse-hygiene` skill body rather than in a command of its own.

Any `.claude/intent-guard/`, `.claude/reuse-guard/` or `.claude/compaction-advisor/`
directory left in one of your projects is now orphaned and safe to delete.

### Changed — `hindsight` keeps its capability and stops creating a folder

`hindsight` (0.2.0) was **kept** — it is `SessionEnd`-only, costs nothing per turn, and its
transcript-mining capability has no other owner here (it already absorbed the retired
`retrospective` plugin). Its machine-local state moved out of the project tree:
`ledger.jsonl` and `reports/` now live at `$HOME/.claude/hindsight/<slug>/`, where `<slug>`
is the same one Claude Code uses for `~/.claude/projects/`.

`anti-patterns.md` deliberately stays project-local at
`<project>/.claude/hindsight/anti-patterns.md` — it is team-shared, a committed CLAUDE.md
pointer resolves to it, and it is written only on an explicit approval pick. So there is now
nothing to gitignore for this plugin.

**Existing project-local ledgers are not migrated.** Harvest falls back to ranking raw
transcripts from `~/.claude/projects/<slug>/`, which is the same path it already used for
pre-install history, so the first harvest after upgrading still has data.

### Changed — craft-layer debloat (0.39.0)

The three surfaces a craft run loads went from **1531 lines to 582** (~62%):
`commands/craft.md` 598 → 204, `commands/audit.md` 431 → 184,
`agents/craft-reviewer.md` 502 → 194.

Guards were **removed, not merely compressed**, and the record of which is
`taskmaster-docs/craft-guard-inventory.md` — a row per guard with what enforced it (gate /
agent-graded / recorded / unenforceable) and a keep/cut verdict. That file lives in a
gitignored working area, so if the record should ship it needs a tracked home outside
`plugins/` (repo convention: documentation never lives inside a plugin).

Most of the reduction came from removing duplication rather than rules: `craft.md` restated
the audit in full, `audit.md` restated the reviewer's check list in full, and
`craft-reviewer.md`'s 350-line procedure restated its own 97-line checklist. Each now has one
owner.

Behaviour that actually changed:

- **The ambition token is gone.** A leading `maximal` / `standard` / `restrained` no longer
  pins the contract row. It ate the first word of a product genuinely called "Maximal
  Fitness" — a bug the command documented rather than fixed — to pin a row the prose already
  infers. Ambition is read from the brief.
- **Progressive `build-NN-*.png` shots during the build are gone.** They duplicated the
  audit's capture path for an in-flight view nothing graded.
- **Prose-only ceremony is gone** — echo mandates and `(inferred ← …)` marks that no gate and
  no later step read back. The brief pair and the inference marks still bind, because
  `creative-direction/references/offer-contract.md` Part 1a owns them and the command points
  there.

Two corrections found by reading the gate scripts rather than the prose:

- **`CRAFT_TOKEN_SOURCE` was missing from the documented audit invocation**, although
  `contrast.mjs` treats a missing token source as a hard FAILURE and three `divergence.mjs`
  assertions cannot resolve without it. It is now in the command block.
- **`audit.md` said to copy the gate suite into the project**, directly contradicting
  `craft.md`'s never-vendor rule. Both now say run the plugin's copy.

Only one of the five build-task lines is actually a gate input: `divergence.mjs` parses
`Run:` and `Spine regions:` and nothing else. `Motion:`, `Signature:`, `Ambition:` and
`Banned vocabulary:` are agent-graded — kept, and now labelled honestly.

### Fixed — documentation that was false before this change

- The root README described `intent-guard` as holding "turn completion (Stop gate)". Its
  `summary.sh` emitted no decision field of any kind and never held a turn. The row is gone
  with the plugin.
- `quality-suite`'s README listed `intent-guard`, which its `plugin.json` never depended on.

## [0.85.0] - 2026-07-27

Marketplace review from the consumer's side — what someone actually gets when they install
from here — plus the README's missing MCP documentation.

- **`registry-source` was missing from `frontend-suite`** (now 19 deps, v0.6.0). It was in
  `everything` only, so anyone installing the frontend category got `craft-layer` and `ui-ux`
  — both of which now instruct a run to enumerate a registry before picking from it — with no
  tool to do it. The same describe-don't-deliver bug the ReUI MCP entry fixed, one level up.
- **`component-sourcing.md` pointed at a manual `npx shadcn@latest mcp init` and never named
  `registry-source`** — the plugin in this marketplace that ships the capability. Now names it
  first, with the manual route as the fallback.
- **README gains an MCP servers section.** It had one incidental mention of MCP and no
  installation path, while a plugin here ships two servers. Documents both, the transports,
  the browser-sign-in auth, why a server rather than a rule, why a cache rather than a bundled
  copy, and the credential boundary.
- **Stale counts corrected**: 69 → 72 leaf plugins, `everything` ~12.3k → ~14.7k tokens,
  `frontend-suite` 17 → 19, `quality-suite` 15 → 16, and the `frontend-suite` bundle row now
  lists what it actually contains rather than a subset from several versions ago.

## [0.84.1] - 2026-07-27

**registry-source** 0.2.0 — the plugin now ships ReUI's own MCP server alongside the local one.

- **A marketplace has to DELIVER a capability, not describe one.** ReUI's hosted server
  (`mcp.reui.io` — live search, real component APIs, exact install commands) is the right way
  to read that registry, and it was first set up by hand with `claude mcp add`, which reaches
  exactly nobody who installs this marketplace. Caught by the user with the question that
  states the whole bug: *"this is a marketplace — how will he install MCP also?"* A plugin
  shipping `.mcp.json` is the delivery mechanism; a README line saying "you could also add…"
  is not.
- **No credential is held anywhere in this repo.** The entry is unauthenticated until the user
  runs `/mcp` → `reui` → **Authenticate**, a browser sign-in they complete themselves — the
  same reason the local server refuses to carry a licence key. Until then it reports `Needs
  authentication` and the local server still answers for Aceternity, shadcn and Magic UI, so
  nothing is blocked on it. Headless environments add a personal token locally, never committed.
- Anyone who added `reui` by hand should `claude mcp remove reui` once this plugin is
  installed, or the same server is declared twice.

## [0.84.0] - 2026-07-27

New plugin: **registry-source** 0.1.0 — an MCP server that reads component registries from
the source, because two skills already forbade working from memory and a run breached both
anyway, three times in one session.

- **The rules existed and did not fire.** `ui-ux/skills/reui-best-practices` says "never write
  ReUI API details from memory"; `aceternity-best-practices` says "do not reconstruct the
  component from memory". A run still estimated a registry at "~60 components" against an index
  holding **270**, read a 401 on a paid install endpoint as proof the components were
  unavailable, then read the vendor's marketing page as proof the endpoint was open. None of it
  was disobedience — recall does not feel like breaking a rule, it feels like knowing something,
  and the moment a check would have helped is the moment it feels least necessary. Prose cannot
  fire there; a tool in the tool list can, because it makes fetching cheaper than remembering.
- **A cache, deliberately not a scraped copy.** Scraping the registries once into a tidy file
  puts the same bug one layer out, and this repo proved it twice: the hand-written inventory in
  `aceternity-best-practices/references/aceternity.md` was five days old and said "100+" against
  an actual 270, and the gate copied into a built project was already older than the plugin that
  shipped it. So every answer carries `source`, `fetched_at`, `from` and `stale` beside the data
  — same bytes on disk as a scraped copy, opposite epistemics. No cache and no network returns
  *unreachable*, never a plausible reconstruction.
- **`heavy` flags bundle cost before install** — `three`, `@react-three/*`, `three-globe`,
  `cobe`, `@tsparticles/*`, `simplex-noise`. A registry index is the only place a build learns
  what a block COSTS before installing it, which is what craft-layer's ambition floor 1 and its
  "house motion must not satisfy a reach floor" clause both turn on.
- **On the gated registry.** `reui.io/r/*` answers `Authentication required … Bearer
  YOUR_LICENSE_KEY`. The server does not hold, request, forge or route a licence key, and points
  at that project's own MIT repository instead — the licence working as written, not a
  workaround. A paywall on a convenience API is a fact about paying for tooling; the LICENSE file
  is the fact about the code.
- Dependency-free: raw JSON-RPC over stdio, node built-ins only, so there is no npm step and
  nothing to rot against an SDK.

## [0.83.0] - 2026-07-25

New plugin: **comment-discipline** 0.1.1 — the marketplace had no owner for comment volume.
The coverage that existed was three riders on other topics: one bullet in `code-review`'s
code-smells ("comment as deodorant"), a drift line in `docs-upkeep`, and a clever-code aside
in `code-architecture`. Nothing answered "should this comment exist at all", and nothing fired
while code was being written.

- **The framing is information routing, not comment counting.** A comment is a fact filed in
  the one place nothing checks — names are read at every call site, types are checked, tests
  fail when they lie, and a comment drifts in silence. The skill's load-bearing artifact is a
  routing table sending each kind of fact to the artifact that cannot lie about it, so the
  information survives instead of being deleted.
- **A closed keep-case list**: why-not-the-obvious-way, external constraints carrying a link or
  ticket, intentional-silence markers (empty catch, deliberate fallthrough), TODOs with a ticket
  ID, and contract facts a signature cannot state (units, ownership, throw conditions).
- **`/comment-discipline:review`** audits a path or diff against that rubric, one line per finding.
- **A warn-only `PostToolUse` hook** flags high-confidence cases in the text an edit adds —
  restatement of the next line, section banners, commented-out code, bare TODOs, docblock tags
  repeating the signature. Fail-open, never blocks, silent in the common case.
- Joins `quality-suite` (0.4.0) and `everything` (0.17.10).

## [0.82.0] - 2026-07-25

craft-layer 0.15.0 — anti-corpus registry refresh, the upkeep `sameness-fingerprint.md` owes at
each release. Until now every entry was SELF-repetition: what craft-layer itself had produced
lately, retired by the recency window. That misses the bigger source of sameness — the look
generated pages converged on across the wider web, which readers now identify as machine-made
about as fast as they see it, and which no amount of not-repeating-ourselves avoids.

- **Four vocabulary entries added**: the oversized-type hero used as a default opening rather
  than an earned typographic hero; the ambient WebGL floating-objects / cursor-reactive
  background that carries no argument; scrollytelling adopted as the default page STRUCTURE
  rather than because the sequence is the argument; and the generated-web composition itself —
  gradient hero, one geometric sans, a four-card grid.
- **One palette entry added**: the purple/violet gradient. `palette-strategy.md` now carries it
  into the theme brief explicitly ("not the violet-gradient default"), because that is precisely
  where generation goes when nothing pushes it elsewhere — hoping it wanders is not a strategy.
- **The registry now distinguishes two kinds of sameness, because they age differently.**
  Self-repetition retires on the recency window. A CATEGORY default does not: it arises from a
  feedback loop outside this plugin (the web holds more generic pages than distinctive ones,
  models reproduce the most frequent pattern, that output returns to the web, the next model
  trains on it), so it leaves the registry only when the category itself moves — a judgement
  made at refresh time, entered with its reason so a later refresh can tell.
- **Named the consequence** so the concept step can act on it: landing in the category default
  is worse than landing in a merely conventional design, because it reads as unauthored rather
  than as restrained. The escape hatch is unchanged — an explicitly requested conventional
  design remains a valid justification — but "conventional" and "generated-looking" are not the
  same request, and the gate should not confuse them.

No gate logic changed. The registry is data the creative-director diverges from and the audit
compares against; refreshing it changes what counts as sameness, not how sameness is measured.

## [0.81.0] - 2026-07-25

craft-layer 0.14.0 — the plugin taught anime.js, Three.js, Framer Motion, Lottie/Rive and
sprites well, and the chain never reached for any of them. Every motion rule was a CEILING —
per-tier budgets, the cumulative budget, reduced-motion paths, reduced-bundle fallbacks, lazy 3D
— so a page with no animation at all passed every motion gate cleanly, and the audit reported it
as a clean table. Three defects, fixed together.

- **Motion is decided BEFORE the build (steps 5 and 6 swapped).** Motion used to be decided after
  `/ui-ux:build` had already committed a layout, then handed back as a second pass. A retrofit can
  only add what markup built without it can accept — fade-and-rise reveals — so the structural
  effects (a pinned scroll act, a WebGL hero surface, a shared-element route transition, a physics
  stage) were unreachable by construction. Step 5 now decides motion and resolves the build task's
  `Motion:` and `Signature:` lines; step 6 builds once with both in hand.
- **The signature interaction now survives to the build.** The concept named ONE signature move at
  step 0 and the word appeared nowhere in the motion step, in `motion-tiers`, or in the reviewer —
  the same evaporation step 0 warns about, untreated one step later. Step 5 now starts from the
  persisted divergence record and assigns the move a section, an owning skill, and a tier; the
  build task carries it on a new `Signature:` line; the section ledger gains a `signature` row
  (written even when the Signature round is skipped as unambiguous, as `source: auto`).
- **A motion FLOOR in the audit (craft-reviewer gate 14).** The reviewer now greps the owning
  section for the named mechanism. A record naming a signature the build implements nowhere is a
  finding — the only gate that fails a page for too LITTLE motion. Entrance reveals never count
  toward it; implemented on the wrong section is a separate lower-severity finding. No divergence
  record persisted → `not checked`, never a pass, matching every other input-missing gate. The
  audit's "nothing animates → stop" shortcut no longer swallows it: the signature gate, like the
  offer-contract, content-depth and anti-sameness gates, runs on a fully static build.
- **The tier picker's bias made explicit** (`motion-tiers`): cheapest-that-fits is right for every
  ordinary surface and wrong for the one carrying the signature, which is picked by what the MOVE
  needs. That sentence is what makes the heavier tiers reachable at all.

## [0.80.0] - 2026-07-25

craft-layer 0.13.1 — the craft chain could clear every motion, contrast, licence and depth gate
and still ship a page that never says what the product is. It had no commercial contract: nothing
asked what is sold, to whom, for how much, or whether a run ships one product or three. Diagnosed
against a real generated landing page, then fixed at the flow level and hardened across three
blind review passes.

- **Offer contract (new, `creative-direction/references/offer-contract.md`).** Pinned before the
  concept and echoed to the user before any file is written: ONE product under its REAL name, the
  audience, the archetype, the ONE primary action, the exact route list, the page length, the
  mode, and what is not shipping. When the brief admits several products or directions it ASKS
  which one — presenting options and then building all of them is a finding, not a compromise —
  and a token/kit showcase is not a site route unless asked for. The concept's metaphor is a
  design LANGUAGE, not a rebrand: a concept-invented wordmark in `<title>`/hero fails.
- **The offer spine.** Eight slots every marketing page owes — plain-language what, audience,
  problem, how-it-works, price, proof, objection, one repeated CTA verb. Spec sheets and method
  disclosure are supporting material; a page built only of specs has skipped every other slot,
  which is how a dense build reads as uninformative. The plain-language check is mechanical, not a
  matter of taste: the h1 is checked against the divergence record's own metaphor vocabulary.
- **Proof is slotted, never deleted.** Refusing to fabricate a testimonial is right; deleting the
  region to avoid it is a second failure and the one that costs the sale. Two failure modes on the
  far side of that fix are now gated too — the *disclosure stack* (chip AND banner AND confessional
  lede AND an operator-addressed headline, so a region meant to build belief announces four times
  that it is unfinished; the budget is one marker per figure plus one footnote) and the *empty
  placeholder grid* (a logo slot has no plausible sample value that is not an invented company —
  cut the sub-block, keep the region).
- **Capability claims — a third numeral class.** Between offer numerals the design decides (price,
  tiers, step counts) and aggregate metrics it obviously cannot (GMV, user counts) sat coverage,
  integrations, supported platforms, SLAs, compliance certifications, retention windows. They read
  like offer terms, only the business knows them, and a visitor can ACT on "SOC 2 certified" or
  "covers your city". They ship as `{{capability:*}}` slots. The test: could the DESIGN decide
  this, or only the business?
- **Long-scroll is a declared decision.** `standard` or `long-scroll` in the contract; long is
  legitimate, undeclared length is not. On long-scroll the depth anchors become a FLOOR and four
  rules apply instead — spine answered in the opening third, CTA recurring on one verb, section
  shapes varied, wayfinding past ~8 sections and lazy below-fold instruments.
- **Guided builds (new skill `section-decisions` + `/craft-layer:sections`).** The chain was
  one-shot: a one-line brief in, a whole site out, first review at the end. Now the contract
  declares a mode — pinned by ASKING for it in any words, no flag — and a guided run derives its
  agenda from the spine slots (never an invented list), batches it into three capped rounds
  (Shape → Treatment → Signature), offers 2–3 structurally different treatments per section, and
  records every pick in a section ledger the build task carries and the audit checks for
  conformance. "Decide the rest for me" at every exchange; headless auto-decides and marks each
  row. All option-drawing routes to surfaces that already own it (taskmaster's visual-decisions,
  design-preview, shadcn-studio, /ui-ux:theme), each optional — with none installed, decisions
  degrade to written multiple-choice and every gate still runs. A taskmaster spec is CONSUMED,
  never re-interrogated.
- **Gates that could not actually run, fixed.** The contract was only spoken and the divergence
  record is returned by an agent that writes no files, so the contract, content-depth and
  anti-sameness gates had nothing to compare against. Both now persist at fixed names
  (`craft/offer-contract.md`, `craft/divergence-record.md`, `craft/section-ledger.md`) that the
  audit globs for; an absent artifact is reported `not checked`, never passed and never failed.
  The anti-sameness threshold, previously unfalsifiable, is stated as counts.
- **Measurement made real.** craft-reviewer is Read/Grep/Glob and cannot see a file's bytes, a
  chunk's gzipped weight, a contrast ratio or what lands above the fold — yet it was told to check
  all four. `/craft-layer:audit` now measures asset sizes, bundle weights and WCAG ratios in the
  main thread and injects them; the reviewer cites an injected number or reports `not measured` and
  falls back to the structural check. Estimating and presenting it as a verdict is forbidden.
- **Chain gaps closed.** The asset manifest was a plan with no writer and no channel, so every
  clean run ended with a licence finding nobody was assigned to prevent (now written at step 4, at
  a fixed accepted filename, carried on the build task). `/craft-layer:research` hand-off fired
  mid-chain, letting a guided run build before a single section was decided. The concept could
  never reach that command. `theming-system` was advertised as a stage no step applied. Step 6
  named skills but no executor. The audit's fix offer routed to a plugin with no writer. Injected
  Read paths were relative to the command file rather than the agent's cwd. Tier 5 (Vector) had no
  budget row.
- **Docs.** Both READMEs document the offer contract and the five failures it prevents, both
  modes with runnable examples, long-scroll, the working files a run leaves and where, the
  provenance manifest names, and which companions are genuinely required (`ui-ux`, `a11y`) versus
  optional.

## [0.79.0] - 2026-07-24

craft-layer 0.10.0 — gate hardening from a fresh 3-reviewer pass on the merged plugin (ultra-task,
red-teamed by 3 blind adversaries to 19 resolved holes). Two gates closed their blind spots:

- **Licence gate → remote/inline/URL-fetched assets.** The provenance gate was file-anchored, so a
  hotlinked CDN webfont, a `data:`/base64-inlined SVG or font, or a URL-fetched Lottie/Rive/glTF shipped
  unprovenanced and green. The reviewer procedure now greps SOURCE for absolute-URL, inline (keyed by a
  provenance marker), and URL-fetched third-party refs — each needs a manifest record unless declared
  first-party — and the manifest's first field generalizes `path`→`ref` (file | remote URL | inline).
  Honest limit declared: build-injected / framework-by-name / string-built refs are out of a
  source-grep's reach.
- **New repo gate: internal-jargon leak guard.** `validate.sh` now blocks leaked taskmaster dev-jargon
  (dangling card/finding/smoke-test references, "the backlog") in shipped plugin files (references
  included), excluding the taskmaster + task-runner plugins where that vocabulary is legitimate; a
  `jargon-ok` line marker escapes a deliberate quote.

Plus: the frontend-suite "every surface" claim softened (performance review marked an optional external
delegation), physics-motion + motion-sequencing surfaced in the description, the at-cap page-transitions
description trimmed for headroom, and one ambiguous cross-skill citation normalized.

## [0.78.0] - 2026-07-24

craft-layer 0.9.0 — new **theming-system** capability (award-grade Part C; from the theming-system
brainstorm + spec, red-teamed to 11 resolved holes). A derivation-router skill that owns what was a
thin adjective string: turning a concept into a **coherent token SYSTEM** by construction — surface/ink/
accent tiers as roles, the **display-vs-text/mark accent split** (Finding #5) as its single owner, a
reserved status palette, a chart palette tied to the theme, and a **light/dark duality** stepped from
ramps (not auto-flipped). It emits ROLES + contrast rules and defers value generation to `/ui-ux:theme`,
`design-tokens`, `shadcn-theming`, and `dataviz`. Consolidates accent-contrast ownership out of
design-research + creative-direction + palette-strategy (four restatement sites reduced to pointers),
and threads a token-system-direction slot into the theme brief so the derivation reaches
`/ui-ux:theme`. Mechanism only — ships no colour, hex, or token value. No new audit gate: the existing
accent-contrast gate + the dataviz validator verify what the skill now makes correct by construction.

## [0.77.0] - 2026-07-24

craft-layer 0.8.0 — new **asset-sourcing** capability (award-grade Part B; from the asset-sourcing
brainstorm + spec, red-teamed to 25 resolved holes). A decision-router skill that owns what nothing
in the plugin owned: where award-grade visual assets come from. It decides
**build-vs-source-vs-commission** for icons, SVG/vector, 3D models, animated-overlay content, and
illustration/imagery across six axes (budget · licence · format · perf · fidelity · uniqueness) with
a **categorical** source taxonomy (build-in-code · open-source-lib · asset-marketplace · commission ·
AI-assisted) — never a vendor catalog, never shipped assets. Adds a **hard, audited licence gate**: a
required provenance manifest (`path` · `origin` · enumerated `licence-class` · `source`) that a
read-only reviewer checks for existence + completeness + schema (not legal truth), running even on a
static asset-only build. Six references (sourcing-decision, licence-discipline, iconography, vector-3d,
illustration-imagery, animated-modals), each citing sprite-motion / Vector-tier / threejs / Tier-3 /
design-tokens / kinetic-typography by path, not re-teaching them. Wired into `/craft-layer:craft` as a
new step-3 asset-plan (before Build) and `/craft-layer:audit` as licence + asset-fit gates; the
"uniqueness" axis feeds the existing anti-sameness gate via two new fingerprint entries (default stock
imagery / default icon set). Heavy cascade: context-budget baseline reseeded, catalog regenerated,
plugin-scout bumped.

## [0.76.0] - 2026-07-24

craft-layer 0.7.2 — decision-guidance hardening (Part A of the award-grade pass), from
reviewing smoke-test #8 (the Fairweather light-theme dog-shelter build — landing + analytics
dashboard, which validated the 0.7.1 content-depth offer-vs-claim rule live). Two refinements
to existing principles, no new capabilities:

- **Accent contrast now covers SIZE, not just surface.** The rule framed contrast as surface
  variance (a light section vs a dark one); a light-theme build exposed the *size* case — a
  bright accent that clears ≥3:1 at display size fails ≥4.5:1 as small text and ≥3:1 as a thin
  chart mark. Encoded (single source: `design-research`'s token-direction; referenced by
  `palette-strategy`) that a light theme needs a **darker accent step for small text and marks,
  distinct from the bright display/fill accent**; `craft-reviewer` step 6 + `/craft-layer:audit`
  now verify small-text/mark accents resolve to that darker step.
- **Content-depth claim metrics gain a manifestation rule.** The offer-vs-claim rule correctly
  forbids fabricated claim numbers (ship `{{metric:*}}` slots) but governed source presence only
  — so honest builds rendered raw `{{mustache}}` and looked unfinished. Added to
  `content-depth.md` (+ reviewer step 10 + audit): a claim renders as a **labeled illustrative
  sample** — a plausible value + a visible "sample" marker + a `data-metric`/comment source tag
  — never raw mustache (unfinished) and never an unmarked invented literal (dishonest). Honest
  AND finished; the audit greps the sample pattern instead of the braces.

Light cascade: reference + skill-body + agent + command bodies only, no description or leaf
changes (no baseline reseed, no catalog/plugin-scout churn).

## [0.75.0] - 2026-07-24

craft-layer 0.7.1 — decision-guidance hardening (principles, not new capabilities), from
reviewing smoke-test #7 (the STRIKE neon "sign-shop" build — first live exercise of the
0.7.0 creative-direction gates, which passed anti-sameness). Two net-new build-decision rules
the audit caught the build missing:

- **WebGL failure fallback needs an error boundary.** `webgl-3d.md` already required
  capability/Save-Data gating and claimed "a failed load leaves the fallback showing" — but
  never said *how*: a lazy `import()` reject or a lost WebGL context throws during render, and
  without an error boundary that throw unmounts the tree (blank page); a `Suspense`/loading
  fallback does not catch it. Encoded in `motion-tiers/references/webgl-3d.md` (two-render
  contract + checklist), the `craft-reviewer` WebGL + webgl-effects gates, and
  `/craft-layer:audit`.
- **Content-depth: offer numerals vs claim metrics.** The specificity rule accepted "a concrete
  numeral", which let a *fabricated* aggregate (GMV, user/creator counts) pass as substance —
  contradicting the "never fabricate" anti-pattern. Now split: offer numerals (price, fee,
  step counts — facts the design defines) count; claim/aggregate metrics MUST ship as
  `{{metric:*}}` slots, never invented literals, and the `≥N-distinct-slot` floor is scoped to
  entity/claim-bearing sections so an honest offer-heavy page isn't forced to invent slots.
  Encoded in `creative-direction/references/content-depth.md`, the `craft-reviewer`
  content-depth gate, and `/craft-layer:audit`.

Light cascade: reference + agent + command bodies only, no description or leaf changes (no
baseline reseed, no catalog/plugin-scout churn).

## [0.74.0] - 2026-07-24

craft-layer 0.7.0 — new **creative-direction** capability (net-new, from the §E brainstorm):
a front end that makes each build distinct and substantial instead of a recoloured default.
Adds a `creative-direction` skill (a pure router over five references — work-type archetype
dial-set, per-archetype content-depth anchors with a typed-slot specificity rule, the
anti-corpus sameness-fingerprint registry, a palette-strategy direction layer, and a
MOVES-category taxonomy with an opt-in live pass that reuses ultra-deep-research) and a
`creative-director` agent (pinned model: opus) that generates N blind concepts — metaphor ·
voice · one signature interaction — seeded by the anti-corpus differential, scored on
distinctiveness × brief-fit × feasibility (with a usability floor), returning the winner plus
a structured divergence record. Wired into `/craft-layer:craft` as step 0 (before
design-research, which gains a concept input) and enforced by two new `/craft-layer:audit`
gates: anti-sameness (divergence record vs the fingerprint) and content-depth (archetype
anchors + typed slots). Mechanism + principles, never templates or an idea catalog. Heavy
cascade: context-budget baseline reseeded, catalog regenerated, plugin-scout bumped.

## [0.73.0] - 2026-07-24

craft-layer 0.6.0 — decision-guidance hardening (principles, not new capabilities), from
reviewing smoke-test #6 (a WebGL/scroll landing build). Two net-new build-decision rules:
an **off-screen WebGL render-loop pause** — an animated (time-/scroll-driven) Tier-3
surface must stop rendering when it leaves the viewport (`frameloop→never` / unmount), not
merely dispose on unmount; encoded once in `motion-tiers/references/webgl-3d.md` with
pointers from motion-tiers, webgl-effects, and the audit gate (craft-reviewer + audit
command). And a **SPA route-change scroll resync** — at the scroll-orchestration ×
page-transitions seam, a collapsing pin-spacer desyncs native scroll from the smooth-scroll
instance, so a route change must hard-reset native scroll AND force-resync the smooth-scroll
instance in a rAF, then `ScrollTrigger.refresh()`; encoded once in
`motion-tiers/references/gotchas.md` with pointers from scroll-orchestration and
page-transitions. Guidance-only: no new skills, no description changes (context-budget
baseline, plugin-scout catalog, and plugin-scout version all unchanged).

## [0.72.0] - 2026-07-24

craft-layer 0.5.0 — decision-guidance hardening (principles, not new capabilities), driven
by reviewing the smoke-test builds. Net-new decision guidance: an **RTL/BiDi** rule (new
`motion-tiers/references/rtl-bidi.md` — which motion effects mirror vs the LTR-islands like
charts, numerals, and code; reuses the i18n plugin's base rules), a **cumulative
motion-bundle** budget + lazy-load-non-hero rule in tier-budgets, the **fallback-safe
reveal** as the default choice, an **accent-vs-surface contrast** craft gate (design-research
decision + audit check, with full a11y still delegated), audit **done-ness gates** for the
five newer skills (page-transitions, webgl-effects, interaction-fx, physics-motion,
motion-sequencing), and a `/craft-layer:craft` **orchestrator** that now routes across all
11 skills. Guidance-only: no new skills, no description changes.

## [0.71.0] - 2026-07-24

craft-layer 0.4.0 — LOW-tier package capabilities. Two new skills: `physics-motion`
(matter.js 2D physics — the real-physics-vs-spring decision, gravity/collision/drag-inertia,
a one-world/rAF/body-cap budget, a keyboard route, and a settled/static reduced-motion
fallback; a motion source, not a tier) and `motion-sequencing` (theatre.js declarative
multi-track choreography — the GSAP-timeline-vs-theatre decision, sheets driven by time or
scroll, DOM + 3D-camera sync, a dev-only editor→runtime workflow, and a reduced-motion
jump-to-final). Plus a three.js-vs-OGL lightweight-WebGL decision note folded into
`webgl-effects`. Locomotive Scroll was rejected — it contradicts the Lenis single-scroll
contract. Each references existing gsap / scroll-orchestration / threejs-best-practices /
motion-best-practices material by path. Tools + decisions, not design templates.

## [0.70.0] - 2026-07-24

craft-layer 0.3.0 — MED-tier award capabilities. Three new native-first skills:
`page-transitions` (View Transitions API decision + shared-element route choreography
across React/Next/Nuxt/Astro + fallback), `webgl-effects` (postprocessing + custom
shaders as an effect layer on Tier 3 — GPU-cost decision, scroll/pointer uniforms,
budget, static/reduced-motion fallback), and `interaction-fx` (pointer micro-interactions
— custom cursor, magnetic, tilt, drag — with a11y rules and one rAF loop). Each references
existing motion-best-practices / threejs-best-practices / motion-tiers material by path
rather than re-teaching it. Tools + decisions, not design templates.

## [0.69.0] - 2026-07-24

craft-layer 0.2.0 — award-grade capabilities. A new `scroll-orchestration` skill
(Lenis smooth-scroll substrate + ScrollTrigger; native CSS scroll-driven as the
reduced-bundle path), a new `kinetic-typography` skill (variable-font axis animation +
split-text reveals), and a new motion-tiers **Tier 5 — Vector (Lottie/Rive)**. Each
references the existing motion-best-practices / motion-tiers gotchas material by path
rather than re-teaching it. Tools + decisions, not design templates.

## [0.68.0] - 2026-07-23

Enforcement-parity and subtraction release, driven by a fresh whole-marketplace
review: prose that wore a mechanism's name is now either mechanically enforced or
honestly labeled, and the boost layer lost its speculative surface.

### Added

- `spec-ledger-lint.sh` (+ tests): grill's core rule — no spec while the ambiguity
  ledger holds an UNKNOWN row — is now a bash gate. Grill embeds the converged
  ledger into the spec as `## Ambiguity ledger (final)`; task-cards lints it
  before splitting.
- validate.sh README-listing gate: every plugin must be listed in the top-level
  README plugin tables (9 plugins had shipped invisible to the catalog).
- validate.sh boost-preamble parity gate: the five taskmaster commands carry one
  byte-identical boost preamble, and every trigger token the ultra hook greps for
  must be named in it — the twice-implemented trigger logic can no longer diverge
  silently.
- CI now runs the taskmaster author-time lint tests (verify-teeth, skills-stamp,
  spec-ledger) — they existed but were executed nowhere.
- context-budget.sh now also meters SessionStart hook stdout (sandboxed,
  empty-project lower bound) and lists per-prompt hook plugins as not metered.

### Changed

- **Boost layer collapsed** (taskmaster 0.32.0): the `ultra-goal` skill and hook
  merged into the single `ultra` skill/hook (Goal mode section); the
  `-<model>[-<effort>]` suffix grammar is removed — bare `ultra-task`/`ultra-goal`
  tokens only, fixed tier `model=auto, effort=xhigh`. Markers, task-runner
  contract, and mode names are unchanged; legacy suffixed tokens still trigger at
  the fixed tier. The ANSI banner is now plain text. ultra-assess (orchestration
  0.7.0) drops its mirrored suffix grammar the same way.
- The five taskmaster command preambles are single-sourced between
  `boost-preamble` markers with per-command Goal clauses (≈1.3k chars saved per
  command file).
- Panel honesty (orchestration 0.7.0, task-runner 0.19.0): "panel", "refuters",
  and "verified" may only be claimed when separate agents actually ran; every
  inline fallback is reported as "inline heuristic pass — single model,
  uncorroborated" (verification-panels doctrine + code-redteam + ultra-assess +
  ultra degradation sections, and both boost hooks).
- parallel-planning speedup output is labeled "(heuristic, unmeasured)" — invented
  weights rank plans, they do not predict wall-clock.
- README: 9 missing plugins added to the tables (nextjs, nuxt, node-backend,
  brain, compaction-advisor, fresh-take, reuse-guard, shadcn-studio,
  ultra-deep-research); bundle token numbers refreshed (everything ~12.3k,
  taskmaster-suite ~8.6k); always-on definition now names the hook-output bounds.
- CLAUDE.md pre-push list gains `generate.sh --check` (CI ran it; the documented
  local flow did not).

### Fixed (journey-simulation follow-up, same release)

Three simulated user journeys (small fix / medium feature / large hands-off run)
were dry-run traced against this release; their findings:

- `task.md`/`taskmaster.md` step 5 synced to grill's Stopping section — the
  embedded `## Ambiguity ledger (final)`, the spec-ledger-lint invocation, and
  the approach decision were missing from the command entry points (regression
  in this release's own seam); grill declared the owning authority.
- `behavioral-gate` skill had the Stop-hook polarity backwards ("reminder by
  default") — corrected to match the hook: hard block by default,
  `TASK_RUNNER_STOP_GATE=warn` opts out.
- skill-router is now a dependency of frontend-suite (0.5.0), quality-suite
  (0.3.0), and process-suite (0.3.0) — suite users previously got none of the
  edit-time skill routing.
- skill-router rules.tsv routes `*.tsx` to typescript-best-practices (the `*.ts`
  glob never matched `.tsx`, so the most on-point rubric for React+TS files
  never fired).
- `a11y:audit` and `frontend-reviewer` gained a triviality triage short-circuit
  (tiny logic-only diffs get a one-line verdict, not a full rubric walk).
- `scope.sh` documents its inline-only coverage (delegated cards use per-card
  scope files enforced by the return check, not this hook); routing.md points
  tier-marker parsing at its real home; taskmaster.md step 3 regained the
  visual-safety guidance task.md carried; the ultra banner section states the
  one-banner-per-phase rule.

### Added (remaining-pool follow-up, same release)

- **Review fan-in arbiter** (code-review 0.3.0): `/code-review:review` is now the
  routing fan-in for the overlapping review surfaces — it detects the stacks in
  the changed files and loads every installed matching best-practice skill in ONE
  pass, naming uninstalled ones, instead of sending the user to pick among six
  commands.
- **`goal-ledger-check.sh`** (+ tests): goal mode's audit precondition is bash —
  `--init` creates and append-probes the ledger at activation; task-cards must
  pass the check (entries present) before stamping `Goal: true`.
- **Per-card negative-control records**: `negative-control.sh --record-dir --card`
  writes `nc-pass-<card>.json` mechanically on a discriminating control (and
  `--skip "<reason>"` records documented non-runs); the completion-gate Stop hook
  now refuses a clean stop when done cards outnumber nc records (opt-in by
  presence of the `nc/` dir; legacy runs unaffected). The "per-card control
  unenforced" residual narrows to deliberate forgery.
- **Stamp reachability probe** (warn-only): `skills-stamp-lint.sh` warns when a
  stamped skill's plugin is not installed in the plugin cache; routing.md
  requires the runner to surface `degraded: card runs framework-blind` instead
  of proceeding silently.
- Swept the last name-style `ultra-goal` skill references (task-cards,
  prompt-upgrade) to the merged `ultra` skill's Goal mode.

## [0.67.0] - 2026-07-23

The Artifact preview-guard now confirms before a remote publish, and the twins are
guarded against drift. Prompted by an overstep: a for-the-user brief was published to a
remote host unbidden, and the guard's WEAK tier only printed an ignorable note.

- **taskmaster 0.31.9 · ui-ux 0.10.2** — `preview-guard.sh` (the twin PreToolUse hook on
  the Artifact tool): the WEAK tier (any non-mockup `.html`) escalates from an advisory
  `additionalContext` note to `permissionDecision: "ask"`. The message is localhost-first —
  render on the `${PREVIEW_PORT:-8123}` preview server (or a local file), never a remote
  host; publish remotely only if someone who cannot reach the machine must open it. STRONG
  (mockup) keeps its ask; NONE (non-`.html`) stays silent. Decision is `ask`, not `deny`,
  because the guard ships to every installer — a hard block would break legitimate remote
  sharing; the human decides per publish.
- **preview-guard twin-parity guard** — the two copies carry a "change one, change both"
  contract that nothing enforced, and already differed by their (necessary) self-pointer
  line. New `scripts/smoke/preview-guard-tests.sh` asserts the twins are identical save
  that one `# TWIN:` line, and drives each guard through all three tiers with exact
  decision + message. Wired as a CI step. Negative controls: diverging one twin's logic or
  breaking the WEAK message both turn the smoke red.

## [0.66.0] - 2026-07-23

Backlog close: B3 and every N-item that was a real defect. Truthfulness, drift, and the
one latent template gap.

- **taskmaster 0.31.8** —
  - **N5** (five known-false tiering claims): the boost lands on reachable *reasoning*
    subagents, not all of them — breadth/mechanical stay native. Added the missing
    "reasoning" qualifier to the `ultra`/`ultra-goal` banners and the `task`/`taskmaster`/
    `brainstorm` command directives. `hooks/ultra.sh` already said "REASONING subagents …
    recon scouts and opinion-lens stay NATIVE" — verified correct, left untouched; that
    reconciles the backlog's "five" against its six-site list.
  - **B3** (coverage-check misclassified): `dispatch-tiers.md` listed "coverage-check
    sweep" as a boosted Reasoning dispatch, but the skill dispatches only a read-only
    matrix build (mechanical) and keeps the gap-judgment in the main thread. Split the
    ladder entry — matrix build → Mechanical/native, gap-judgment → Reasoning — so the
    table stops implying a boosted dispatch that does not exist.
  - **N4** (residual tier prose): `dispatch-tiers.md` kept its own copy of the exemption
    roster. Replaced with a pointer to `role-floors.md` as the source of truth.
  - **N1** (fan-out never consulted the budget): the recipe counts bound wall-clock, not
    tokens. Added a `budget.remaining()` gate to the fan-out sizing doctrine — D2's cost
    concern answered at the unit that has a real handle (`Workflow`'s
    `budget.total`/`spent()`/`remaining()`), not a total-agent cap.
- **orchestration 0.6.5** — N5 banner + README "reasoning subagents"; N1 `budget.remaining()`
  gate added to the ultra-assess phases (skill-side prose; the verbatim `ULTRA-ASSESS
  ACTIVE` contract the hook mirrors was left byte-identical).
- **task-runner 0.18.7** — N4: `reviewer-routing.md` dropped its "(today: …)" reviewer
  enumeration for a pointer to the registry. N8 (found this run): the same file's three
  `SKILL.md:NN-NN` line citations — the same brittle class as N3, one already ~2 lines
  stale — became section descriptors (`SKILL.md` § Extreme Boost, the fix-loop rule, the
  manual-check rule). No `.md/.sh/.json:NN` line citation remains anywhere in `plugins/`.
- **claude-authoring 0.4.8** — N3: `authoring-hooks`/`authoring-plugins` cited
  `scripts/validate.sh:NN-MM` line ranges, all five stale (some by ~40 lines). Replaced
  every citation with a stable check-name descriptor ("the hooks.json check", "the
  marketplace-entry check", …) so the class cannot rot again.
- **chassis template (N2)** — `templates/worker-agent.md.tmpl` gained an optional
  `{{#if floor}}floor: {{floor}}{{/if}}` slot and `generate.sh` defaults `floor` to "".
  A future chassis agent that pins a non-`inherit` model can now emit its own `floor: none`
  exemption instead of being unsatisfiable against the role-floor gate. Latent today (all
  worker-agents ship `inherit`); every existing agent re-renders byte-identical.

## [0.65.0] - 2026-07-23

Backlog C1 closed, and the fan-out width it exposed.

- **orchestration 0.6.4** — `ultra-deep-research:verifier` joins the role-floor registry at
  `sonnet`. C1 is decided, not deferred: it is one agent per claim told to break it under
  ordered provenance rules — the same shape as `spec-adversary`, so Reasoning class, so a
  row. The floor is the agent's own pin reinterpreted, not a raise; `max(session, sonnet)`
  only stops it capping there. Two worked cases added covering a sub-`opus` floor.
  `researcher` stays unfloored and now says why in the registry: a breadth shard, N in
  parallel, one facet each, extraction against a verbatim-quote gate. Producer and auditor
  land in different classes because the work differs.
- **ultra-deep-research 0.2.4** — `verifier` drops `floor: none` and its OPEN reason string.
  Separately, the refute stage is now **capped at 24 verifier dispatches per round**
  (claims × votes). Facets were bounded 4–8 and rounds at 3, but the load-bearing claim
  count `C` was bounded nowhere, leaving `3 × C` open — the same one-axis-capped defect
  0.64.0 fixed for the loop. Overflow claims rank by answer-dependence, carry as
  `unconfirmed`, and the deferred count gets a slot in the report template. Stated in all
  four places the refute stage is sized.

## [0.64.0] - 2026-07-23

The last uncapped discovery loop, and a correction to a claim shipped in 0.63.0.

- **ultra-deep-research 0.2.3** — its loop-until-dry re-derived `verification-panels`' pattern
  without citing it, so it did not inherit the 3-round cap added in 0.63.0. It is now capped
  in all **three** places the exit condition is stated (`SKILL.md`, `references/orchestration.md`,
  `commands/research.md`) — the spec named only two, and capping two of three is exactly the
  drift being fixed. The cap is stated as the enforceable ceiling; two-dry stays the quality
  exit and the budget check stays advisory.
- **orchestration 0.6.3** — `role-floors.md` carried a false citation introduced in 0.63.0: it
  claimed `claude-authoring` documented `verifier`'s sonnet pin as deliberate, but 0.63.0's own
  `authoring-agents` rewrite removed that text, leaving the citation circular and dead. The
  underlying rationale was also wrong — **`--ultra` selects the Workflow engine and raises the
  vote count; it changes no agent's model**, so `verifier` runs `sonnet` on both paths with no
  escalation lever. Both `role-floors.md` and the agent's own `floor-reason:` now say the
  question is **open**, not settled.

`verifier`'s tier is deliberately NOT changed here. The earlier decision to leave it exempt
rested on the falsified rationale above, so re-deciding it silently would be worse than
leaving it open. It stays exempt with an honest reason and is surfaced for a decision.

## [0.63.0] - 2026-07-23

Role-floor registry gate — `role-floors.md` was prose, so nothing checked its rows against
agent frontmatter and nothing caught a new agent shipped with a `model:` pin that no one
classified. That staleness is the shape of every defect this series has fixed.

`scripts/validate.sh` gains a blocking gate with **nine frozen FAIL strings**, and
`scripts/smoke/validate-fixtures/role-floors-check.sh` proves each one fires across four
planted-violation runs, wired as a CI step. The gate asserts both directions: a registry row
must match its agent's frontmatter and resolve to a real file, and every agent pinning a real
tier must be **classified** — either a row (floored) or `floor: none` + a non-empty
`floor-reason:` (deliberately unfloored). A row *and* `floor: none` together is an error,
since nine consumer sites read "has a row" as "is floored".

**Exemptions live in agent frontmatter, not the registry.** An earlier design put them in
`role-floors.md`; a red-team found that this would make all nine of those consumer sites floor
the five breadth agents — the exact defect the registry exists to prevent. So the registry
stays floors-only and byte-unchanged, and **no consumer file changed**.

- **approaches 0.3.8 · brain 0.2.5 · hindsight 0.1.6 · ultra-deep-research 0.2.2** — the five
  breadth/mechanical sonnet pins (`opinion-lens`, `indexer`, `transcript-miner`, `researcher`,
  `verifier`) declare `floor: none` with a stated reason. No `model:` or `effort:` value
  changed. Exemptions print on every validate run (`== role-floor exemptions ==`), so one
  nobody sees is not one nobody revisits.
- **claude-authoring 0.4.7** — `authoring-agents` documents the classification contract where
  an author will hit it, and replaces its enumeration of the current roster with the *rule* for
  picking a tier. The enumeration was a third copy of the assignment; the registry is the
  roster now.

Gate implementation notes, because each was a near-miss: check 6 skips `model: inherit` (an
earlier draft would have failed all 18 inherit agents — the whole repo red); membership uses
`grep -qxF`, not `case`, where a key containing `*` would glob-match in pattern position; the
loops use `done < <(…)` because `err()`'s `fail=1` dies in a pipeline subshell, which would
print FAILs while exiting 0.

## [0.62.0] - 2026-07-23

Tiering docs truth — shipped text that stated the wrong thing about which model a subagent
runs at. No dispatch behavior changes in this release.

- **task-runner 0.18.6** — `agents/task-executor.md` no longer advertises a downward tier
  override. `afe358f` removed the batch down-tier from `routing.md` but left the worker
  agent's own file asserting the dispatcher "may override it downward — Agent tool
  `model: haiku`, or `opts.effort: 'low'` — for mechanical batches". A live contradiction in
  shipped text, in the file that agent reads about itself, missed by the red-teams on both
  commits that produced it. `README.md` gains a "Which model runs your cards" section — it
  previously carried zero tier prose.
- **taskmaster 0.31.7** — the standard-run status line is now true in all four session tiers.
  It claimed subagents inherit the session model; a floored judge is raised above it and a
  breadth pin can sit either side of it. The replacement states the **rule** rather than an
  outcome, because the floor has a documented degraded path (registry unresolved) where it is
  not applied — and the line prints before that probe. `spec-redteam`'s blast-radius gate no
  longer contradicts the run-ALWAYS contract: it names both `ULTRA-TASK ACTIVE` and
  `ULTRA-GOAL ACTIVE` (goal injects the latter, and goal is hands-off, so no user is present
  to catch a wrong skip), and the no-Workflow branch is now evaluated first so a zero-bullet
  boosted run gets one inline adversary instead of falling into a Workflow-gated section.

Deferred, deliberately: the `dispatch-tiers.md` coverage-check ladder row was pulled from this
wave. That row is the only place assigning a tier to coverage-check's matrix subagent, so
relabelling it would change dispatch behavior rather than wording. It moves with `card-verify`,
which carries the identical defect in the same table cell.

## [0.61.0] - 2026-07-23

Role-tier floors and red-team panel parity — four shipped behaviors that contradicted
written contracts.

A `model:` pin in agent frontmatter was a **ceiling as well as a floor**. `ultra`'s boost
already computed `max(marker tier, frontmatter tier)`, but the unboosted path applied no
override at all, so frontmatter was final: in a session above opus, five Reasoning-class
judges ran a tier *below* the code they were judging. The fix is one idea — when no marker
is present, the session model takes the marker's place in that same `max()`.

- **orchestration 0.6.2** — new `delegation-contracts/references/role-floors.md`: the
  registry of agents whose pin is a floor (`code-reviewer`, `architecture-reviewer`,
  `system-design-reviewer`, `system-architect`, `spec-adversary`), the two-class resolution
  rule, the cross-plugin probe order, and the residual it does **not** cover (main-thread
  PROACTIVE auto-dispatch, which no skill mediates). Breadth/mechanical pins
  (`opinion-lens`, `indexer`, `transcript-miner`, `researcher`) carry no floor by design.
  `verification-panels`' loop-until-dry gains a **3-round cap** alongside its two-dry exit —
  the owner was the only uncapped one, while every consumer that stated a bound stated both.
  `/orchestration:review` gains item 8, a **fan-out width check**: the command built to audit
  fan-outs previously had no item asking how many agents a stage spawns.
- **task-runner 0.18.5** — `task-execution` applies the floor at the site that actually sets
  `model:`, boosted or not; `reviewer-routing` gains the unboosted half of its Ultra item;
  `routing.md`'s "no tier override" is reconciled as *the worker is unfloored*, not *dispatch
  never passes `model:`*. `code-redteam` picks up the panel round cap from its owner.
- **taskmaster 0.31.6** — `spec-redteam` gains the ultra-gated blind **panel** its callers
  already promised (it shipped a single adversary while three lines advertised N=3), sized
  2–3 by its own existing blast-radius gate, with the inline single-adversary fallback
  unchanged; `spec-adversary` dispatch now carries the floor. The three N=3 lines in `ultra`
  and `/taskmaster:redteam` now read as ceilings, matching `ultra`'s own
  "counts are CEILINGS" rule. `dispatch-tiers.md` states the floor as the converse of its
  "never downgrades below frontmatter" invariant.
- **system-design 0.3.3** — `/system-design:review` floors `system-architect` and
  `system-design-reviewer` at `max(session model, opus)` on its standalone dispatch path.

Deferred to their own specs: the anti-drift `validate.sh` gate + smoke fixture + CI step;
banner truthfulness across six status lines; `ultra-deep-research`'s independently-derived
uncapped loop; and `ultra-deep-research:verifier`'s sonnet pin (documented as deliberate,
and it fans three votes per load-bearing claim).

## [0.60.0] - 2026-07-23

Model/effort tier uniformity — propagate the role-based dispatch tiering from `bf9bb3a`
to the ~12 call sites it never reached.

- **taskmaster 0.31.5** — `grill` and `brainstorm` no longer dispatch `context-scout` at a
  hardcoded `model: opus`; it is a Mechanical role and now runs NATIVE with no override,
  and the fixed "3-lens" recon count is replaced by a pointer to the blast-radius ceilings
  table. `spec-adversary` raised to `effort: xhigh` — it is the named Reasoning-class
  exemplar, and on the inline fallback path (the only form `spec-redteam` documents) the
  boost could not raise effort at all, so a boosted red-team ran at exactly the unboosted
  tier. `ultra`'s Exclusions section no longer justifies the unreachable set with the false
  claim that reaching it "would mean editing those plugins" — the boost is a dispatch-time
  parameter — and the set is now enumerated by agent file path. The resolved tier is stated
  as a FLOOR, `max(marker tier, frontmatter tier)`, so an explicit low pin can decline to
  raise an agent but never lowers it below its shipped tier.
- **task-runner 0.18.4** — `code-redteam` carried no tier anywhere: the phase that exists
  only because a run is boosted was the one phase the boost never reached. Tier provenance
  is now explicit (the caller passes the already-resolved values; `model:`+`effort:` on the
  Workflow panel, `model:` only on the inline fallback, which has no effort knob). Batch
  dispatch no longer carries a tier override at all: it previously forced `haiku`/`sonnet` +
  `effort: low` on every run, boosted or not, so a batch was written by a weaker model than
  the session had chosen. The cited rule (delegation-contracts § Model and effort tiering) is
  sound for rename sweeps and format checks, where the prompt fully defines the task — but
  batches are selected by card SIZE and file-disjointness, never by a mechanicalness test, so
  three S-sized `security` cards satisfied every batching condition and none of the rule's.
  The `effort` half was inert on the default path regardless — the plain Agent tool has no
  `effort` parameter. Batching is now purely a parallelism mechanism; it never changes which
  model writes the code, and `dispatch-tiers.md`'s "never downgrades an agent below its
  frontmatter" invariant holds with no exception anywhere in the system. The
  `--tracks` path stated its tier as prose inside the worker's prompt, which sets nothing;
  it is now an `agent()` parameter, reads BOTH markers (a `Goal:`-only index previously lost
  the tier entirely), and prints a run-start banner after the index is read. The banner no
  longer hardcodes `model=auto→`, which misreported an explicit down-pin as an escalation.
- **claude-authoring 0.4.6** — the marketplace's only tier registry was wrong three ways and
  so certified the mismatches instead of catching them: it claimed `spec-adversary` pinned
  opus/xhigh (it shipped opus/high), asserted "every other agent ships `model: inherit`"
  while `consultant` shipped `model: opus`, and swept `verifier` — a Reasoning-class refuter
  — into the sonnet breadth bucket. Now matches the shipped frontmatter of all twelve agents
  it names.
- **fresh-take 0.1.2** — `consultant` promised an "independent stronger-model second opinion"
  while hardcoding `model: opus` across nine surfaces: stronger only from haiku or sonnet,
  the session's own model from opus, and strictly weaker from fable. Now ships
  `model: inherit`, with the caller applying an active upward override at the dispatch site
  (`commands/consult.md` step 3) — the session model or opus, whichever is higher.
- **plugin-scout 0.2.9** — `references/catalog.md` regenerated for fresh-take's description.
  `generate.sh` renders this file but deliberately does not self-bump plugin-scout.

## [0.59.0] - 2026-07-23

Conflict-audit follow-ups — three more co-installed-plugin fixes.

- **brain 0.2.4** — `hooks/inject.sh` no longer issues its "run `/brain index` now,
  before other work; no need to ask" imperative while a task-runner run is active
  (`.claude/task-runner/scope.json` present). During a run, HEAD advances per card, so
  the imperative fired routinely and the map write it demanded was then flagged as
  out-of-scope by task-runner's scope-lock hook — two hooks issuing opposite orders on
  the same edit. It now falls back to the passive "offer `/brain index`" wording during
  a run.
- **task-runner 0.18.3** — `track-orchestration`'s `algorithm.md` now proves
  `.claude/worktrees/` is git-ignored (appending to `.gitignore` and committing when it
  is not) BEFORE the first `git worktree add`, and promotes the pre-edit baseline from
  "optionally" to mandatory — both required by the `git-workflow:worktree-isolation`
  skill it cites but previously contradicted (in-tree worktrees flooding `git status`;
  a pre-existing red test misattributed to a track).
- **shadcn-studio 0.3.3, design-preview 0.1.3** — the studio harness's Vite server now
  binds `SHADCN_STUDIO_PORT` (default 8124) instead of the shared `PREVIEW_PORT`. Under a
  `PREVIEW_PORT=<n>` override (meant to relocate the shared mockup server) the studio bound
  the same port, and taskmaster/ui-ux shared-server reuse/kill logic could then serve or
  kill the wrong server. The port registry (design-preview README) and studio's own README
  are synced to the dedicated variable.

## [0.58.0] - 2026-07-23

Conflict-audit medium fixes — dead-end handoffs, gitignore-wholesale breakage,
and a misleading bundle-equivalence hint.

- **Unguarded cross-plugin handoffs** — three more "Recommended" picks that dead-end
  on a command the shipping bundle doesn't install, now gated with inline fallbacks:
  api-design 0.4.4 (`scaffold` dispatches `backend-engineer` down the chain
  laravel→task-runner→inline instead of a bare missing agent), approaches 0.3.7
  (`compare` guards the code-architecture plan continuation and the /taskmaster:brainstorm
  offer, inline plan otherwise), ui-ux 0.10.1 (`build` routes to shadcn-studio/design-preview
  when installed, else taskmaster's visual-decisions mockup path, else ASCII inline).
- **Gitignore-wholesale breakage** — compaction-advisor 0.1.3 and hindsight 0.1.5 no
  longer tell users to ignore `.claude/` (or `.claude/hindsight/`) wholesale. compaction-advisor
  narrows to `.claude/compaction-advisor/` and warns that plugin-scout's `--persist` writes a
  team-shared `.claude/settings.json` there; hindsight narrows to the transient ledger + reports
  and keeps `anti-patterns.md` tracked so its committed CLAUDE.md pointer resolves for teammates
  (the harvest skill now states that requirement).
- **plugin-scout 0.2.8** — the "taskmaster-suite installs the universal set" hint (SKILL + README)
  now says "MOST of the universal set (see its README for deliberate exclusions — secret-scanning,
  intent-guard, reuse-guard)", instead of claiming a whole tier the suite covers only ~71% of,
  which had users believing write-blocking security hooks were active when none installed.

## [0.57.0] - 2026-07-23

Conflict-audit HIGH fixes — two co-installed-plugin defects that could break a run.

- **database 0.3.12** — the destructive-SQL `PreToolUse` guard (`hooks/guard.sh`) now
  exempts documentation surfaces (`*.md`, `*.mdx`, `*.markdown`, `*.txt`, `*.rst`, and
  anything under `taskmaster-docs/`). A taskmaster card that merely QUOTES a migration
  executes nothing, but the guard was raising a `permissionDecision:"ask"` on every such
  Write — a prompt storm during card generation, and under a headless / `ultra-goal`
  hands-off run with no one to answer, a stalled pipeline. Real `.sql`, code, and
  migration-path writes still gate exactly as before.
- **hindsight 0.1.4, rollout 0.1.4, estimation 0.2.3** — three "Recommended" handoffs
  dead-ended on an uninstalled command in the `process-suite` bundle (which ships these
  plugins without their targets): hindsight → `/claude-authoring:new-skill`, rollout →
  `/security:review`, estimation → `/taskmaster:task`. Each offer is now gated on the
  target being installed, with an explicit inline fallback (scaffold brief / auth-money-PII
  checklist / inline card-split) so the path never dead-ends. Same fix shape flagged for
  approaches:compare and api-design:scaffold — those remain in the backlog.

## [0.56.0] - 2026-07-23

Role-based dispatch tiering for the Extreme Boost modes — stop flat-escalating
every subagent to the top model.

- **taskmaster 0.31.4** — the `ultra` skill and `hooks/ultra.sh` now tier by role
  instead of per-run: the boost (`model:<model>` + `effort:<effort>`) lands on the
  REASONING roles (red-team, coverage, card-verify, synthesis), while mechanical
  and breadth roles (recon `context-scout` lenses, `opinion-lens`) stay NATIVE — the
  same no-override treatment `opinion-lens` already had, widened to a class. Fan-out
  counts (recon 3, red-team N=3, coverage cap 3) become CEILINGS sized to blast
  radius, not quotas to always fill. New `skills/ultra/references/dispatch-tiers.md`
  carries the role ladder and the small/medium/large sizing table. This aligns ultra
  with `orchestration:delegation-contracts`' existing rule — tiering is per-stage,
  not per-run; its first anti-pattern is "uniform model for every stage."
- **orchestration 0.6.1** — the `ultra-assess` twin gets the same treatment: readers
  are tiered by their lens's work (enumerate/locate = native, analytical/judgment =
  boosted) rather than a flat "selected model/effort"; the red-team panel is a ceiling
  sized to blast radius (2 voters small, N=3 default), not a per-finding ×3 quota.
- Mandatory red-team and coverage still ALWAYS run — sizing tunes their N, never drops
  a phase. `ultra-goal` inherits the change (it implies the full ultra boost).
- Both boost skills' loop-until-dry stop rule now matches `verification-panels`' canonical
  "two consecutive dry rounds" (still capped at 3), instead of stopping at the first dry
  round — a max-thoroughness mode must not terminate discovery one round earlier than the
  standard mechanism it cites. (Conflict audit finding, orchestration+taskmaster.)

## [0.55.0] - 2026-07-22

Removes the retrospective plugin and every orphaned ADR-file offer.

- **Removed: retrospective** — deleted from the marketplace, the `everything`
  bundle (70 → 69 plugins), `process-suite` (13 → 12), and `taskmaster-suite`
  (38 → 37). Its three sinks are covered with harder evidence by **hindsight**,
  which mines actual session transcripts across sessions instead of asking the
  model to self-report on the run it just finished.
- **Dropped every offer to write an ADR file**, orphaned since decision-records
  left in [0.52.0]: approaches 0.3.6 (`/approaches:opinions` step 7,
  `/approaches:compare` handoff option, opinion-round companion bullet),
  rollout 0.1.3 (`/rollout:plan` step 4 and the skill's handoff line),
  build-vs-buy 0.2.3 (step 5 now records the verdict inline), docs-upkeep 0.1.3
  (superseding-ADR write-offer becomes a report-only drift finding). Read-only
  checks against decision docs a project already keeps are untouched.
- **taskmaster 0.31.3, claude-authoring 0.4.5** — stale references to the dead
  ADR side-offer removed from the ultra-goal contract (skill + hook banner) and
  the authoring-skills handoff example.
- **estimation 0.2.2, hindsight 0.1.3, plugin-scout 0.2.7, everything 0.17.8,
  process-suite 0.2.4, taskmaster-suite 0.11.1** — retro handoffs re-routed or
  dropped, catalog row regenerated, bundle deps and README counts synced.

## [0.54.0] - 2026-07-22

Removes the anti-detect browser plugins and the Meta platform navigator.

- **Removed: adspower, camoufox, kameleo, meta-api** — deleted from the
  marketplace and the `everything` bundle (74 → 70 plugins).
- **automation-builder 0.3.0** — now a Playwright/Puppeteer-only planner;
  anti-detect decision branch, trigger keywords, and cross-references removed.
- **playwright 0.2.1, puppeteer 0.1.3** — anti-detect browser sections and
  `/adspower:check`/`/kameleo:check` routing removed; `connectOverCDP` /
  `puppeteer.connect` stay documented as generic attach-to-running-Chrome
  patterns.
- **plugin-scout 0.2.6, api-docs-first 0.2.4, api-design 0.4.3,
  claude-authoring 0.4.4, everything 0.17.7** — catalog rows, meta-api
  deferrals, routing-table row, and stale references cleaned up.

## [0.53.0] - 2026-07-21

Maintenance pass: 2026 currency, taskmaster-suite composition, principle-skill
reconciliation. All version substitutions live-verified against official
release/EOL pages (evidence in the PR description).

- **taskmaster-suite 0.11.0** — adds `ui-ux` (38 deps). This deliberately
  reverses [0.48.0]'s drop of ui-ux: without it, the pipeline's closed
  agent-tag set silently degrades visual cards to the generic
  executor/reviewer, which proved worse than the stack-agnostic purity the
  drop bought. design-preview was evaluated and rejected (red-team finding:
  it is a Vite+React-only optional escalation with the same "when installed"
  wiring as the excluded shadcn-studio). The description and README stop
  claiming "every stack-agnostic capability" and "No framework- or
  dialect-specific plugins"; a "What's excluded, and why" section now states
  the inclusion test.
- **a11y 0.3.0** — audits target WCAG 2.2 AA (the W3C Recommendation since
  Oct 2023): the 2.2 criteria join the checklist, 24×24px stated as the AA
  floor alongside the 44px recommendation, Focus Appearance correctly
  labeled AAA (recommend, never flag at AA). Echoes updated in
  taskmaster-suite / frontend-suite / quality-suite READMEs and the
  regenerated plugin-scout catalog.
- **Currency sweep** — dev-env example tags to php:8.5-fpm / node:24.13-alpine /
  postgres:18.4 / redis:8.8-alpine / mysql:9.7 (now truly exact-minor);
  meta-api Graph examples v23.0 → v25.0; mysql README aligned to the
  9.7 LTS (2026-04) reality, ending its contradiction with the skill;
  nuxt EOL phrasing date-anchored ("Nuxt 3 EOL: 2026-07-31"); "Livewire 3"
  headlines → "Livewire 3/4" across five READMEs; stack-scan and taskmaster
  fictional examples moved to the PHP 8.5 / Laravel 13 / Node 24 era.
  node-backend's currency block verified correct and left unchanged; vue3
  left at 3.5 (3.6/Vapor still rc as of 2026-07-21).
- **Principle reconciliation** — extraction threshold: rule of three is
  canonical, with a shared "knowledge, not text" second-caller exception
  mirrored in simplicity-principles and surgical-coding; dead-code advice
  context-split (dedicated cleanup deletes — code-smells; passing through
  mentions without deleting — surgical-coding) with mutual cross-references,
  including reuse-hygiene's missing surgical-coding seam; low-cognitive-load
  and yagni-check reconcile their options-object stances; opinion-round's
  synthesis now honors surgical-coding's scope lock; ultra-assess names its
  "red-team ALWAYS" as a deliberate override of verification-panels' cost
  gate and flags its inline fallback as degraded mode.

## [0.52.0] - 2026-07-20

### Removed

- **automations-suite** bundle: pure meta-bundle deleted; its six member plugins
  (playwright, puppeteer, adspower, kameleo, camoufox, automation-builder) stay
  standalone and install individually. 7 bundles remain.
- Four single-skill plugins folded into thematic hosts (77 → 73 leaves):
  **data-privacy** → security, **api-auth** → security, **graphql-grpc** →
  api-design, **event-driven** → system-design. Skills keep their names under
  the host (`security:data-privacy`, `security:api-auth`,
  `api-design:graphql-grpc`, `system-design:event-driven`); each host's review
  command now applies the merged skill as a lens.
- **decision-records** removed (73 → 72 leaves): write-only in practice — zero
  ADRs recorded since the 0.45.0 retarget and twelve offers skipped in the
  wave2 run. ADR capture survives as plain-file offers (project ADR dir,
  docs/adr/ by convention) in taskmaster, approaches, build-vs-buy, rollout,
  and docs-upkeep; process-suite is now 13 plugins.

### Changed

- Always-on description surface cut ~12.7% (14,548 → ~12,700 est tokens):
  trimmed the ten heaviest plugins' description sets and brought all ten
  >500-char descriptions under the cap; enumerations/procedures live in skill
  bodies, trigger sentences stay.
- Five co-fire trigger overlaps split token-neutrally: reviewer trio
  (code-reviewer / frontend-reviewer / ui-ux-reviewer), approaches ↔
  code-architecture planning sequence, hindsight ↔ retrospective, concurrency ↔
  payments/event-driven idempotency, performance ↔ database ↔ sql slow-query
  lenses.
- **task-runner** 0.16.1 speed levers: mechanical BATCH/S-card dispatches carry
  an explicit down-tier override (model/effort) in the dispatch call; read-only
  reviewers run concurrently in the baseline pass (was `--crew`-only); reviewer
  dispatches demand compressed returns (one line per finding, capped);
  code-redteam milestone boundaries attack only the new milestone's diff.
- **taskmaster** 0.29.2: coverage-check dispatches its matrix build to a
  read-only subagent (fresh eyes, smaller main context); inline fallback kept.

### Added

- **brain** 0.2.3 self-healing small drift: when ≤5 files changed since the
  map's `built:` stamp, the session-start hint instructs the model to run the
  incremental `/brain index` immediately (auto from the user's seat); larger
  drift stays an explicit offer. Hook remains write-nothing, fail-open.
- **brain** 0.2.2 produce→consume→refresh loop: taskmaster's context-scout and
  orchestration's delegation-contracts now use a committed `brain/INDEX.md` as
  an orientation prior (verify-then-trust-code, never a stale map over greps);
  git-workflow branch-finish offers `/brain index` when the map's `built:`
  stamp is behind the merged result; the session-start "no map yet" hint is
  size-gated to repos with ≥200 tracked files.
- **threejs** 0.1.x (new plugin, 72 → 73 leaves; added to frontend-suite):
  WebGPURenderer-first Three.js practices (WebGL2 fallback, TSL shaders),
  react-three-fiber/drei, glTF/Draco/KTX2 asset pipelines, disposal/GPU-leak
  discipline, draw-call performance; `/threejs:review`.
- **ui-ux** 0.7.10: 2026-currency pass over the stack skills — shadcn
  (Base UI default base since Jul 2026, Radix/React Aria selectable; oklch +
  `@theme` example), Tailwind (v4 CSS-first `@theme` as the primary pattern,
  `@custom-variant` dark mode), ReUI (Base UI-first foundations, paid-tier
  block warning), Motion (`animateView`, `motion-v` Vue, `spring()`→CSS
  export), Bootstrap (5.3 CSS-var runtime theming + v6 `@use` note),
  design-tokens v4 wiring — plus a GSAP depth reference
  (motion-best-practices/references/gsap.md: timelines, ScrollTrigger,
  SplitText 3.15).
- **ui-ux** 0.7.9: astryx-best-practices skill — Astryx, Meta's open-source
  agent-ready React design system (@astryxdesign/core, StyleX, 150+
  components, ten themes, JSON component manifest + MCP server). Beta-aware,
  docs-first navigator style.
- `scripts/remove-plugin.sh` — dry-run-by-default helper that removes or merges
  a plugin and updates every shared touchpoint (marketplace.json, everything
  deps, catalog regen, baseline, README counts) with a residual-reference
  report.
- Blocking per-leaf context-budget gate: `scripts/context-budget.sh` measures
  all 72 leaves + 7 bundles, prints a TOTAL line, exits 1 on growth over the
  committed baseline; enforced as a dedicated CI step.
- Description linter in `scripts/validate.sh`: fails any description over 500
  chars or carrying a literal "Trigger words:" list.

## [0.51.0] - 2026-07-17

### Added

- **playwright** 0.2.0: live-MCP-session auth guidance — new `## Auth in live
  MCP sessions` section in playwright-patterns (pre-authenticated storage state
  by default: `codegen --save-storage` / `storageState({path})` capture, loaded
  via `--storage-state`+`--isolated` or `--user-data-dir`; user-in-the-loop
  login as fallback; the state file is never read into the model's context),
  an MCP row in the playwright-docs link map, MCP trigger phrasing in the
  patterns description, and a README "Authenticated sessions" note.

## [0.50.0] - 2026-07-15

### Added

- **skill-router** 0.2.0: optional `stack_marker` 6th column in `rules.tsv` —
  `<manifest>~<ERE>` (`!` negates, `-`/empty none) sniffed from the session cwd so
  stack-exclusive pairs stop co-firing on one edit: vue2/vue3 on `*.vue`,
  php/laravel on `*.php`, react/react-native on `*.tsx`/`*.jsx`, livewire gated to
  `composer.json` containing `livewire/livewire`. Fail-open preserved: absent or
  unreadable manifest, malformed marker, or a bad regex (grep exit ≥ 2) fires the
  rule; reads are regular-file-only and capped at 64 KiB. Complementary
  same-pattern pairs (a11y alongside react on `*.tsx`, livewire alongside laravel
  on `*.blade.php`) declared via pairwise `# co-fire-ok:` directives. New coverage
  rows: `next.config.*`→nextjs, `nuxt.config.*`→nuxt, `vite.config.*`→vite,
  `*.graphql`/`*.proto`→graphql-grpc, `**/workflows/**`→devops-practices.
- **Overlap gate**: `pc_rules_overlap` in `scripts/lib/plugin-checks.sh`, wired
  into `scripts/validate.sh` — two high-confidence glob rows sharing a pattern
  must be marker-discriminated or `# co-fire-ok:`-allowlisted; markers route.sh
  would ignore don't count as discriminators. Fixture
  `scripts/smoke/validate-fixtures/rules-collision.tsv` +
  `scripts/smoke/rules-overlap-tests.sh` prove the gate fails on an unresolved
  collision.
- **Marker fallback chains**: `||`-separated marker alternatives, tried in
  order — the first decisive alternative wins; absent/unreadable manifests and
  malformed alternatives are skipped, and no decisive alternative fires. The
  vue rows check the installed `node_modules/vue/package.json` version first
  (authoritative), then the declared `package.json` range, so
  `workspace:*`/`latest` and loose ranges (`>=2.0.0` installed as 3.x) resolve
  to the actually-installed major. CRLF-terminated rules.tsv rows are
  tolerated (trailing `\r` stripped from the last field) in both route.sh and
  the overlap gate.
- **Route-marker smoke tests**: `scripts/smoke/route-marker-tests.sh` (20
  asserts: match/suppress/absent-manifest/negation/malformed-regex/5-column
  compatibility/fail-open), both new suites added to CI in
  `.github/workflows/validate.yml`.

## [0.49.1] - 2026-07-14

### Changed

- Preview-server doc sweep: ui-ux 0.7.5 (shadcn-theming now documents the
  serve.py-first chain with localhost-bound static fallbacks) and
  design-preview 0.1.2 (port registry names serve.py as the preferred first
  rung). taskmaster 0.24.1 clarifies dated-ledger-file → `current.html` copy in
  shell-authoring. plugin-scout 0.2.1 aligns the report-exclusion wording with
  the tier-2 rule (all bundles, not just two). `context-budget.sh` WARNs now go
  to stderr and the single-line description assumption is documented.

## [0.49.0] - 2026-07-14

### Added

- **taskmaster 0.24.0 — live mockups**: the shared static preview gains a real
  push lane — new `visual-decisions/assets/serve.py` (stdlib, threaded static
  server + SSE `/events`, localhost-only by default with `--lan` opt-in) sits
  first in the launch chain; the shell auto-reloads over SSE and degrades to
  the existing polling on any plain static server. Shell v2: per-variant state
  toggles (`data-state="populated|empty|loading|error"`, only provided states
  shown, v1 mockups render unchanged), per-frame focus/zoom, side-by-side
  compare unchanged (max 3 variants).
- **Example machinery**: 5 curated starter patterns (landing, dashboard,
  crud-form, onboarding-flow, settings — multi-state, realistic data,
  token-driven) under `visual-decisions/references/starters/`; a
  `shell-authoring.md` reference (variant markup, state matrix, realistic-data
  discipline); accepted picks are saved to a per-repo gallery
  (`taskmaster-docs/mockups/gallery/` + INDEX.md). Brainstorm gains an opt-in,
  post-divergence offer of up to 2 matching starters/gallery entries as
  reference material (anti-anchoring contract preserved).
- Fallback server rungs now bind localhost explicitly (`--bind 127.0.0.1` /
  `php -S 127.0.0.1:`) in visual-decisions and erd docs.

## [0.48.0] - 2026-07-14

### Changed

- **taskmaster-suite 0.10.0**: drops `ui-ux` (38→37 dependencies, ~9.3k→~8.5k
  always-on tokens) per the 2026-07-14 suite cost review — the bundle is now
  genuinely stack-agnostic and its "No framework- or dialect-specific plugins"
  claim holds. UI-tagged task cards fall back to the generic executor; the
  ui-ux reviewer pass is skipped unless ui-ux is installed (it remains a leaf
  plugin and a member of `everything` and `frontend-suite`).
  **Migration note**: existing taskmaster-suite installs keep ui-ux on disk —
  removing it from the dependency list does not uninstall it, and a later
  `--prune` will not remove it either; uninstall manually if unwanted.
- frontend-suite 0.4.3: README catches up with membership — `nextjs`/`nuxt`
  in the opening line and bullet list, stale "Vue 2/3" wording removed.
- process-suite 0.2.2 / quality-suite 0.2.2: descriptions now name their
  member plugins `intent-guard` / `secret-scanning`.

### Added

- **plugin-scout 0.2.0**: five new tier-1 detection signals (`nextjs`, `nuxt`,
  `node-backend` via express/fastify/@nestjs/core, `vite`, `javascript`) —
  these stop being suggested as "universal" in every project. Two new flags on
  `/plugin-scout:suggest`: `--yes` auto-installs tier-1 signal-backed picks
  only (install picker skipped; marketplace-add trust prompt preserved;
  ambiguous signals install nothing; tier-2 never auto-installs; note:
  auto-installed plugins may ship hooks). `--persist` writes the set installed
  this run into the project's committed `.claude/settings.json`
  (`enabledPlugins` + `extraKnownMarketplaces`, jq-merged, create-if-missing,
  abort on invalid JSON) and prints a notice that committing it auto-installs
  for anyone who clones and accepts the trust prompt. Full semantics:
  `plugins/plugin-scout/skills/plugin-scout/references/flags.md`.
- **Report-only context-budget gate**: `scripts/context-budget.sh` prints each
  bundle's always-on description-token surface (chars/4) versus the committed
  `scripts/context-budget-baseline.json` at the end of every `validate.sh`
  run, WARNing on growth without ever failing the build
  (`--update-baseline` refreshes). Baseline seeded from this release's
  post-change state, so this wave's own growth is recorded here rather than
  as WARNs.

## [0.47.1] - 2026-07-14

### Changed

- Install guidance reworked from a suite cost review: root README bundle lane
  now leads with per-use-case category suites, adds a per-bundle always-on
  context cost table (chars/4 estimates), positions `everything` as a
  zero-setup convenience (~14k tokens of always-on context per session), adds
  the previously missing `automations-suite` to the bundle lists, and states
  the recommended default (process-suite globally, category suites
  per-project, `/plugin-scout:suggest` when unsure). taskmaster-suite's "no
  framework/dialect plugins" claim qualified (it bundles ui-ux's per-stack UI
  skills).
- `everything` 0.17.4: README plugin count fixed (74 → 77 with stale-resistant
  phrasing); themed list gains the missing `nextjs`, `nuxt`, `node-backend`.

## [0.47.0] - 2026-07-14

### Added

- New stack plugins: `nextjs` (App Router/RSC/caching, version-aware 14-16),
  `nuxt` (Nuxt 4.x idioms, Nitro, data fetching), `node-backend` (Express 5 /
  NestJS 11 / Fastify 5, one skill, worker override to web-dev). All three in
  `everything`; nextjs+nuxt join `frontend-suite`.
- `ui-ux` gains `motion-best-practices` (Motion, GSAP, CSS/scroll-driven
  animations, View Transitions, hard prefers-reduced-motion rule) wired into
  `/ui-ux:review` detection and both ui-ux agents.
- Worker-agent chassis: optional operatingProcedure/domainChecklist/deferRule
  slots; 8 hand-written engineer agents migrated onto the template (web-dev,
  laravel, database, security, testing, devops, performance, ui-ux) with
  domain content preserved; validate.sh now gates declared agentFile headers.
- Reviewer skill-wiring: frontend-reviewer and ui-ux-reviewer declare
  `bestpractices-skill` lists with the worker priming contract.

### Changed

- Content refresh across 16 stack skills verified against July-2026 stables:
  MySQL 9.7 LTS / 8.0 EOL, MariaDB 11.8 LTS / 12.x rolling, Laravel 13,
  Livewire 4, Inertia v3, React Compiler 1.0, RN New-Arch-only since 0.82,
  ES2025/ES2026 corrections, TS 5.9-7.0 timeline, Vite 8 Rolldown default,
  Node 22/24 baselines; vue2 EOL badge confirmed untouched.
- ui-ux-engineer viewport claim reworded to markup-level responsive checks
  (W2 finding 15).
- Marketplace descriptions refreshed in parity: laravel (10/11/12/13),
  livewire (3/4), inertia (v1/v2/v3), mysql (8.4 + 9.7 LTS).

## [0.46.0] - 2026-07-14

### Added

- README.md for all 31 plugins that shipped without one (a11y, api-docs-first,
  approaches, automations-suite, build-vs-buy, claude-authoring, code-review,
  concurrency, database, db-suite, decision-records, design-patterns, devops,
  docs-upkeep, error-handling, estimation, everything, frontend-suite,
  observability, orchestration, packages, performance, php-suite, process-suite,
  quality-suite, resilience, retrospective, rollout, system-design,
  taskmaster-suite, web-dev) — every command/skill/agent/hook claim grounded in
  the plugin's actual files; bundle READMEs list their dependencies and
  uninstall command.

### Changed

- validate.sh README-presence gate flipped from warn-only to hard-fail: a
  plugin without a README.md now fails CI.
- vue2 marked EOL in both description surfaces (legacy-maintenance only) and
  dropped from frontend-suite's bundle (vue3 stays; vue2 remains installable
  standalone). plugin-scout catalog regenerated.
- CHANGELOG 0.44.0 entry now credits the two plugins that landed in its window
  (reuse-guard, compaction-advisor); compaction-advisor reset.sh comment updated
  to the remind.sh name; visual-decisions SKILL compressed to 146/150 lines for
  headroom.

## [0.45.0] - 2026-07-14

Marketplace hardening wave 2. Description/dependency/version rot is now CI-impossible,
the opt-out review payload reaches 6 more reviews, the navigator family is stamped as
the 5th chassis, a machine-readable keywords taxonomy covers all 82 plugins, and the
preview surface is unified behind one wired port convention.

### Added

- **governance gates** (hard-fail unless noted): description-parity (every plugin's
  marketplace.json `.description` == its plugin.json), rules.tsv skill-token
  resolution, all-bundle dependency resolution across the 8 bundles, strict
  semver-increase on version bumps, CHANGELOG-parity (CHANGELOG top entry ==
  marketplace `metadata.version`), README-presence (warn-only), and a new
  `scripts/smoke/hook-syntax-tests.sh` (`bash -n` over `plugins/*/hooks/*.sh`,
  `scripts/*.sh`, `scripts/smoke/*.sh`, `scripts/lib/*.sh`). CHANGELOG 0.37.0–0.43.0
  skeletons backfilled; a manual `git tag v<version> && git push --tags` release step
  documented; `canary.sh`/`guard-tests.sh` disposition recorded.
- **navigator chassis** (5th chassis): `templates/navigator-check.md.tmpl` plus
  `docs-unreachable` and `proceed-closer` blocks, a `render_navigator()` arm in
  `scripts/generate.sh`, and a `navigator.json` smoke case. The 5 navigator plugins
  (adspower, camoufox, kameleo, playwright, puppeteer) now stamp `commands/check.md`
  from their `.chassis.json`; the header gate covers `commands/check.md` and the
  hand-authored check.md owners carry optout coverage.
- **keywords[] taxonomy**: a controlled vocab in `scripts/taxonomy.txt`, a validated
  `keywords` array on all 82 plugin.json (hard gate: present, non-empty, ⊆ vocab), and
  a generated plugin-scout catalog (`references/catalog.md`) replacing the
  hand-maintained universal-set enumeration.
- **shadcn-studio Node floor**: `engines: {"node": ">=20.19"}` in the template's
  `package.json` — the real Vite 8 floor, now mechanically verifiable.

### Changed

- **6 opt-out reviews** (code-review, performance, api-design, ui-ux, security,
  system-design) adopt the triage gate + coverage closer in each command's native
  vocab, with apply-lane options reworded per command; orchestration stays a permanent
  opt-out. Paired reviewer agents untouched.
- **preview unification**: every shared static-mockup server command is wired to
  `python3 -m http.server "${PREVIEW_PORT:-8123}" -d taskmaster-docs/mockups` with a
  normalized php/npx fallback chain; shadcn-studio's Vite port becomes
  `Number(process.env.PREVIEW_PORT) || 8124`; all four `:8123` mockup producers plus
  their consumers move to `taskmaster-docs/mockups/`; the design-preview README carries
  the full consumer registry. shadcn-studio's Node-floor prose corrected from 18 to
  20.19.
- **navigator regeneration** normalizes the docs-unreachable wording and proceed verb;
  the `anti-?detect` alternation is dropped from the 3 product navigators' reminder
  regexes (automation-builder keeps the generic term) and their `remind.sh` hooks are
  regenerated.
- **scope-lock** (`scope.sh`) now emits loud stderr warnings — still exit 0 — on
  missing `jq` and malformed `scope.json`; all other exit-0 paths stay silent.

### Fixed

- **skill-router phantom skill**: the non-existent `ui-ux-stack` target removed from
  rules.tsv / prime.sh / route.sh, locked by the resolution gate.
- **discovery & prose drift**: intent-guard and compaction-advisor marketplace
  descriptions reconciled to their plugin.json; laravel drops the stale "sql" claim
  from both surfaces; opinion-lens prose aligned to its sonnet pin; ui-ux-engineer's
  visual-verification claim reworded to code inspection.
- **ADR path retarget**: all eight `taskmaster-docs/adr` references across
  decision-records retargeted to `docs/adr`.
- **hooks & guards**: compaction-advisor `nudge.sh` renamed to `remind.sh` (bespoke
  turn-counter, optout-marked); reuse-guard `scan.sh` early-exits on files > 200 KB;
  the database guard gains lock-hazard detection for non-`CONCURRENTLY` index creation
  and rewrite-ALTERs.

## [0.44.0] - 2026-07-13

Fable review engine + deterministic chassis generators. Per-plugin `.chassis.json`
manifests + `templates/` + `scripts/generate.sh` stamp full standalone copies of the
templated review/uninstall/reminder cohort, and a CI regenerate-and-diff `--check` gate
makes chassis drift impossible — a hand-edit of any generated file now fails CI.

### Added

- **chassis system**: `scripts/generate.sh` (bash+jq template stamper) + `templates/`
  (review-command, suite-uninstall, reminder-hook, worker-agent) + per-plugin
  `.chassis.json` manifests. `--write` stamps and patch-bumps each changed plugin once;
  `--check` byte-diffs regenerated output against the tree and exits non-zero on any
  drift (content or hook mode bit), and validates that every stamped dispatch chain
  resolves to a real worker agent. Wired into CI as an **enforcing** gate (was
  report-only) alongside new `scripts/smoke/template-engine-tests.sh`,
  `chassis-template-tests.sh`, and `hook-guard-tests.sh`. `scripts/validate.sh` gains a
  generated-header gate: every chassis-shaped file (`commands/review.md`,
  `commands/uninstall.md`, `hooks/remind.sh`) must carry the stamp or declare an
  `optout` manifest entry.

- **reuse-guard plugin** (new, landed in the 0.44.0 window, `cdc371f`): warn-only
  two-tier reuse-hygiene guard — a PostToolUse hook flags edits that build on
  deprecated/dead symbols.
- **compaction-advisor plugin** (new, landed in the 0.44.0 window, `b82efeb`):
  advice-only /compact nudge — a UserPromptSubmit turn-counter prints one line
  every 50 turns; never runs /compact itself.

### Changed

- **30 stamped review commands** now carry the unified Fable payload — four blocks: a
  **triage** gate (trivial/single-file/mechanical → one-line verdict; risky → deep
  pass), **evidence tiers** (`CONFIRMED`/`PLAUSIBLE`, format `locator — severity —
  [tier] problem — fix`, severity-sorted), a **coverage closer** (`Checked: … / Not
  checked: … (why)`) with one adversarial **self-refute** pass per critical finding,
  and an **apply-lane** offering **Apply all / Apply critical+high only / Report only**
  that dispatches the finding list down a static stamped chain
  (`<worker> → task-runner:task-executor if installed → inline`). Headless runs report
  only and print the apply command. postgresql/sql/mysql/mariadb keep their
  engine-version preambles; sql keeps its engine-handoff extra apply option; dev-env
  keeps its audit-only safety option.
- **api-docs-first**: reminder regex narrowed to
  `\b(sdk|endpoint|integrat\w*|webhook|oauth|graphql)\b` — the bare `api` and `restful`
  triggers are dropped, eliminating false reminders on unrelated prompts.
- **approaches**, **build-vs-buy**: keyword-reminder hook renamed `nudge.sh` →
  `remind.sh` and normalized to the shared reminder-hook shape (shebang line 1,
  generated header line 2, slash+empty+jq fail-open guards, one keyword-matched
  message). compaction-advisor's turn-counter `nudge.sh` is a different shape and stays
  untouched.
- **11 reminder hooks** (adspower, api-docs-first, automation-builder, camoufox,
  kameleo, meta-api, playwright, puppeteer, taskmaster, approaches, build-vs-buy) are
  stamped from one template with messages normalized to the template shape; taskmaster
  keeps its thin-prompt guard via `extraGuard`.
- **8 suite uninstalls** stamped identical modulo the bundle parameter; the
  taskmaster-suite divergence is gone.
- **observability** (observability-engineer), **a11y** (a11y-engineer): the two worker
  agents are regenerated with skill-pointer bodies (the restated checklist replaced by
  a pointer to the best-practice skill) plus a three-strikes kill-trigger; exact
  name/filename/tools/model/bestpractices-skill preserved so the routing/crew sync gates
  stay green.
- **laravel** 0.3.2: backend-engineer's "route their fixes to" claim corrected — the
  php and laravel review commands route fixes to backend-engineer; sql routes to
  database-engineer.

## [0.43.0] - 2026-07-11

### Added

- **ultra-deep-research**: new deep-research harness plugin; **intent-guard**:
  mid-run intent-vs-action attestation plugin; Phase 6 enforcement hooks
  (secret-scanning, destructive-SQL guard, scope-lock, build-vs-buy); Phase 7
  domain plugins (event-driven, payments, api-auth, data-privacy) with a
  threat-modeling skill. (Backfilled skeleton — see git log around this bump.)

## [0.42.0] - 2026-07-09

### Changed

- Richer serves/trades/breaks option rationale in the visual-decisions passes
  (Piece 5/5). (Backfilled skeleton.)

## [0.41.0] - 2026-07-09

### Changed

- **taskmaster**: the durable visual contract is carried into the spec and cards
  (Piece 4/5). (Backfilled skeleton.)

## [0.40.0] - 2026-07-09

### Changed

- **shadcn-studio**: staging lanes, depth matrix, and dataviz (Piece 3/5).
  (Backfilled skeleton.)

## [0.39.0] - 2026-07-09

### Changed

- **taskmaster**: always-on staging area in brainstorm (Piece 2/5). (Backfilled
  skeleton.)

## [0.38.0] - 2026-07-09

### Added

- **shadcn-studio**: new greenfield interactive shadcn staging plugin
  (Piece 1/5). (Backfilled skeleton.)

## [0.37.0] - 2026-07-07

### Added

- **brain**: new codebase-map plugin (Phase 1a tracer). (Backfilled
  skeleton.)

## [0.36.0] - 2026-07-07

### Changed

- **taskmaster** 0.17.0: grill now enforces convergence instead of relying on the user to call "enough". It stops adding rounds at a soft cap (~4, scaled to blast radius) or the first round that closes no new UNKNOWN, then converts remaining UNKNOWN rows to ASSUMED with named defaults and routes them into the existing Stopping assumption-list gate (accept/veto) — the interactive analogue of the headless fallback. A runaway interrogation that keeps spawning UNKNOWNs now terminates on its own; the user still sees and can veto every parked assumption (Track E3)

## [0.35.0] - 2026-07-07

### Added

- **taskmaster** 0.16.0: new `spec-redteam` skill + `spec-adversary` agent + `/taskmaster:redteam` command — a blast-radius-gated adversarial review of a frozen spec, between spec-freeze and task-cards. When the spec warrants it (≥3 success criteria, crosses modules, touches a security/auth/data/external surface, or carries unconfirmed ASSUMED rows), a single **blind** `spec-adversary` agent (opus, read-only) is dispatched with only the spec path — never the grill conversation — and attacks it across four lenses: missing edge cases, unstated assumptions (verified against the codebase via grep), conflicting or underspecified requirements, and failure/security gaps. Each returned hole is resolved through a blocking gate (amend the spec / accept as a known risk / dismiss as a non-issue) before cards are cut; minor-only findings are waved through. Wired into grill's handoff and `task.md` before the plan-check. Closes the gap where nothing attacked the spec's own soundness — opinion-round argues the approach, coverage-check trusts the criteria, grill asks the user; the fresh-context adversary finds what neither the user nor the model thought to ask (Track D)

## [0.34.0] - 2026-07-07

### Changed

- **taskmaster** 0.15.0: grill now persists its ambiguity ledger to a gitignored `.claude/taskmaster/ledger-<slug>.md` after each round (a `Task:` header plus the table), and at grill start offers Resume / Start fresh when an unfinished ledger is found — so an interruption mid-interrogation (context loss, crash, session end) resumes from the ledger with the context-scout findings and every answered row intact, instead of re-scouting and re-asking from scratch. The working file is deleted when the spec is written. Closes the pipeline's only ephemeral pre-execution state — execution already resumes from `00-INDEX.md`, but grill's ledger previously lived only in the conversation (Track E1)

## [0.33.0] - 2026-07-07

### Added

- **taskmaster** 0.14.0: new `coverage-check` skill + `/taskmaster:coverage` command — a spec↔card traceability gate. At the tail of task-cards (after the index is written, before the execution handoff) it cross-checks the spec's `## Success criteria` against every card's `**Acceptance criteria:**` in both directions: a criterion no card satisfies is a GAP (dropped scope), a card that serves no criterion is an ORPHAN, a card asserting behavior in no criterion or decision is DRIFT (added scope). It blocks the handoff until each finding is resolved (add a card — deferred to task-cards — / fold / reclassify as non-goal / accept-with-reason for gaps; tie / add-criterion / drop for orphans) or explicitly accepted, and persists a `## Coverage` matrix into `00-INDEX.md`. Closes the pipeline's worst silent failure: a card set that quietly misses a requirement or drifts from the spec, shipped straight into execution. An independent verifier — it checks documents against documents, distinct from work-verification / task-runner which check delivered code

## [0.32.0] - 2026-07-07

### Added

- **claude-authoring** 0.3.0: new `project-skill-suggester` skill — proactive, task-content-driven suggestion of a repository-specific project skill or agent. At the task-cards stage it clusters the freshly split cards and, when three or more lean on the same not-yet-captured repo knowledge (a house convention, an internal API/helper, one subsystem's rules) that no existing skill covers, offers once to scaffold it — deferring the artifact-type choice to `routine-detector`'s shape table and the scaffolding to `/claude-authoring:new-skill`|`new-agent`, and honoring the same consent etiquette (explicit yes, one suggestion per run, a decline is final). Fills the whitespace the three post-hoc detectors leave: routine-detector needs three occurrences over time, hindsight needs two sessions, retrospective runs after a milestone — none inspect a single in-flight task

### Changed

- **taskmaster** 0.13.0: `task-cards` skill wires the new suggester in — after the index is written and before the task-runner handoff, it invokes `project-skill-suggester` on the finished card set when claude-authoring is installed (silent otherwise); mirrors the estimation/approaches/ADR installed-guarded handoff pattern

## [0.31.0] - 2026-07-07

### Added

- **skill-router** 0.1.0: new plugin — file-aware skill auto-routing. A `PostToolUse` hook (`Edit|Write|MultiEdit`) matches the edited file against a declarative `rules.tsv` and injects a directive to load the relevant best-practice skill: high-confidence path/extension signals (sql, ui-ux, a11y, testing, dev-env, packages) fire inline once per signal per session; low-confidence content signals (concurrency, error-handling, security, resilience) accumulate into a `SessionEnd` digest instead of interrupting. A `SessionStart` hook primes a repo-tailored skill index sniffed directly from manifests — stack-scan is a conversational skill with no hook-readable output, so the primer does its own detection. Fail-open throughout (any error or missing `jq` exits silently, never blocks an edit); rules filtered to installed plugins via a sibling-directory check; per-session dedup state at `.claude/skill-router/` (gitignored). Closes the gap where ~50 suite skills fired only when the model happened to notice their description trigger. Design + spec + task cards under `taskmaster-docs/` (Track A of a taskmaster-suite improvement brainstorm)

### Changed

- **taskmaster-suite** 0.8.0, **everything** 0.10.0: skill-router added to bundle dependencies

## [0.30.0] - 2026-07-06

### Changed

- **taskmaster-suite** 0.7.0: error-handling, concurrency, observability, and plugin-scout added to bundle dependencies — closing a drift gap. The suite bundles "every stack-agnostic capability" and already carried 10 of 13 quality-suite plugins; the first three (all 0.1.0, added after taskmaster-suite last bumped at 0.5.0) were backfilled into everything 0.7.0 and quality-suite but missed here — application-level and language-agnostic, matching the suite's stack-agnostic scope. plugin-scout (stack-agnostic marketplace scout, already in process-suite) joins alongside its sibling stack-scan
- **frontend-suite** 0.3.0: design-preview added to bundle dependencies — Vite+React real-component visual decisions, a frontend-category plugin previously reachable only via everything

### Fixed

- **laravel** 0.2.1, **javascript** 0.1.1, **vite** 0.1.1: skill bodies brought within the 100-150 line validator budget by unwrapping hard-wrapped prose to one line per paragraph (matching the php/js house style) — laravel 203→150 (also merged the redundant tail of Common mistakes), javascript and vite 151→150. No technical content removed; `scripts/validate.sh` now passes clean

## [0.29.0] - 2026-07-06

### Added

- **javascript** 0.1.0: new plugin — vanilla (non-TypeScript) JavaScript best practices: version-aware ES feature floors (ES2020–ES2024) resolved from engines/browserslist/lockfile, strict equality and coercion traps, ESM vs CommonJS interop, async correctness and the event loop, this-binding and closures/leaks, immutability, error handling, boundary validation, number precision/BigInt, prototype-pollution safety. Includes /javascript:review
- **vite** 0.1.0: new plugin — Vite best practices: VITE_-prefix env security (secrets never shipped to client bundles), dep pre-bundling, code splitting and manualChunks, base for sub-path deploys, dev server.proxy, define stringify pitfalls, import.meta.glob, asset handling, build.target alignment, SSR, library mode, plugin order, HMR guards; version-pinned to the locked vite version and vite.config. Includes /vite:review
- **README.md** for 11 stack plugins that lacked one (php, laravel, react, react-native, vue2, vue3, livewire, sql, mysql, mariadb, postgresql) — install / commands / example / pairs-well-with, mirroring the typescript/inertia template

### Changed

- **laravel** 0.2.0: skill gains a version-awareness pair of sections (know-the-version + a doc-verified per-version leverage map for Laravel 10/11/12) and a mass-assignment security section ($fillable vs $guarded, the $request->all() OWASP trap, casts()/API-Resource notes); two new Common-mistakes bullets; plugin.json and marketplace descriptions synced
- **frontend-suite** 0.2.0: javascript and vite added to bundle dependencies
- **php-suite** 0.2.0: vite added to bundle dependencies (Laravel's default asset bundler)
- **everything** 0.9.0: javascript and vite added to bundle dependencies

## [0.28.0] - 2026-07-06

### Added

- **automations-suite** 0.1.0: new plugin suite for browser automation and anti-detect browsing — five per-tool navigator plugins, a cross-tool planner, and a shared worker agent, bundled by the `automations-suite` meta-bundle
- **playwright** 0.1.0: new plugin — Playwright navigator: current API from live docs (playwright.dev), link map (locators, auto-wait, network interception, storageState auth, test runner, trace, connectOverCDP), robust-automation patterns, and driving an anti-detect browser over CDP. Includes /playwright:check
- **puppeteer** 0.1.0: new plugin — Puppeteer navigator: current API from live docs (pptr.dev), waits, request interception, puppeteer-extra stealth, and attaching to an anti-detect browser via browserWSEndpoint. Includes /puppeteer:check
- **adspower** 0.1.0: new plugin — AdsPower Local API navigator: profile lifecycle, start/stop browser, the CDP/WebSocket handoff to a driver, rate limits and status codes. Includes /adspower:check
- **kameleo** 0.1.0: new plugin — Kameleo Local API/SDK navigator: fingerprint → profile → start flow, connecting a driver over CDP, fingerprint configuration. Includes /kameleo:check
- **camoufox** 0.1.0: new plugin — Camoufox navigator: current Python usage (camoufox.com), launch options (humanize, geoip, os, proxy, config), and the Playwright-Firefox integration it exposes. Includes /camoufox:check
- **automation-builder** 0.1.0: new plugin — browser-automation planner and worker: a think-process skill (tool choice → sequenced plan) plus a browser-automation-engineer agent that scaffolds and runs automations. Includes /automation-builder:build

### Changed

- **everything** 0.8.0: playwright, puppeteer, adspower, kameleo, camoufox, automation-builder added to bundle dependencies (six new leaf plugins)

## [0.27.0] - 2026-07-06

### Added

- **taskmaster** 0.11.0: new `erd` skill — spec-time data-model diagrams (mermaid erDiagram in the spec's Data Model section, inline-SVG approval preview via the shared diagram.html slot); pointer hooks in grill, visual-decisions, and task-cards; Data Model section is a binding contract for implementation cards. README row synced

## [0.26.0] - 2026-07-06

### Changed

- **approaches** 0.2.0: new opinion-round skill — three parallel blind opinion-lens subagents (Standards Purist, Quality-over-Speed, Skeptic-Investigator) argue refactor-shaped tasks independently; inline synthesis converges to one pick + kill-trigger in a single round, auto-proceeding unless the split is structural; UserPromptSubmit nudge hook (fail-open, non-blocking) and /approaches:opinions manual command

## [0.25.0] - 2026-07-06

### Changed

- **taskmaster** 0.10.0: pipeline wires companions in — code-architecture plan check on the spec before card-splitting and a decision-records ADR offer, both installed-guarded (grill handoff mirrors the offer); task cards carry a "Skills to apply" field stamped from the stack-scan inventory and are sized via the estimation plugin when installed
- **task-runner** 0.5.0: conditional reviewer pass after each task's verify passes (code-reviewer always; ui-ux/architecture/security reviewers by task content) — blocker/major findings re-enter the bounded fix loop under the same 3-cycle cap; docs-upkeep drift check joins the completion gate
- validator: hard trigger-surface gates — skill descriptions must carry "Use when/before/after/during" phrasing, agent descriptions need PROACTIVELY or an explicit sub-dispatch marker ("Spawned by")

## [0.24.0] - 2026-07-05

### Added

- **observability** 0.1.0: new plugin — application observability with judgment: structured JSON logs with correlation IDs, log-level semantics, log hygiene (no secrets/PII, bounded payloads), RED/USE metrics without cardinality bombs, trace-context propagation, symptom-based alerting, liveness-vs-readiness health checks. Includes /observability:review
- **error-handling** 0.1.0: new plugin — language-agnostic error-handling discipline: fail fast on programmer errors, handle operational errors where you can act, no swallowed exceptions, wrap-and-rethrow with cause chains, typed errors over message-string matching, one report per failure, operator-grade messages, user-facing vs internal split. Includes /error-handling:review
- **concurrency** 0.1.0: new plugin — application-level concurrency safety: check-then-act races, optimistic vs pessimistic locking, idempotency keys for retried operations, queue-consumer dedup under at-least-once delivery, distributed locks with TTL + fencing, async parallel-write pitfalls, transaction limits. Includes /concurrency:review
- **frontend-suite**, **php-suite**, **db-suite**, **quality-suite**, **process-suite** 0.1.0: five category bundles — schema-native one-command install per README category, each with its own /`<bundle>`:uninstall prune command. A plugin may appear in several bundles; bundles never contain other bundles
- **code-architecture** 0.6.0: new solid-principles skill (SOLID applied with judgment — detection cue, fix, and when-NOT counterweight per principle) and /code-architecture:solid review command

### Changed

- **everything** 0.7.0: design-preview, observability, error-handling, concurrency added to bundle dependencies (now 51 — every non-bundle plugin)
- Boundary sharpening — overlap-cluster descriptions now name their deferrals in both directions: **dev-env** 0.3.2 ↔ **devops** 0.1.1 (local dev environments vs CI/CD + production), **api-design** 0.3.2 ↔ **api-docs-first** 0.2.1 ↔ **meta-api** 0.2.1 (own APIs vs third-party docs vs Meta platform), **code-architecture** ↔ system-design (code-level structure vs system topology), code-review → framework review plugins (already stated; README row synced)

## [0.23.0] - 2026-07-05

### Added

- **design-preview** 0.1.0: new plugin — real-component visual decisions for Vite + React: candidate variants rendered with the project's own components on its dev server via a scratch HTML entry, strict consent + verified cleanup; falls back to taskmaster's shell mockups. Includes /design-preview:preview

### Changed

- **taskmaster** 0.9.0: theme-aware mockup shell with content primitives, motion decision passes, live-preview infra unified on one server with per-purpose files
- **api-design** 0.3.1, **code-architecture** 0.5.2, **dev-env** 0.3.1: live-preview integration mentions (contract-preview artifact, current-vs-target diagrams, topology diagram before YAML)

## [0.22.0] - 2026-07-05

### Added

- **orchestration** 0.1.0: new plugin — subagent orchestration discipline. delegation-contracts skill (self-contained prompt contracts with scope locks, compressed evidence-backed return formats, model/effort tiering per stage, scout-then-fanout, isolation rules for parallel writers) and verification-panels skill (cost-gated refuter voting, judge panels over independent attempts, loop-until-dry discovery, completeness-critic passes). Both auto-trigger from context. Includes /orchestration:review (report-only audit of fan-out plans and drafted agent prompts)

### Changed

- **everything** 0.6.0, **taskmaster-suite** 0.5.0: orchestration added to bundle dependencies
- **task-runner** 0.4.1, **code-architecture** 0.5.1, **taskmaster** 0.5.1, **git-workflow** 0.1.1: one-line delegation pointers to the orchestration plugin (parallel-planning, task-execution, task-orchestration, task-cards, worktree-isolation skills)

## [0.21.0] - 2026-07-05

### Added

- **packages** 0.1.0: new plugin — composer/npm dependency hygiene: semver constraint strategy (caret default, exact-pin cases, composer ~ vs npm ~ trap), lockfile discipline (commit always, npm ci/composer install in CI, regenerate on conflict), security-audit triage with fix lanes, and patch/minor/major upgrade lanes. Includes /packages:audit (report-only)

### Changed

- **everything** 0.5.0, **taskmaster-suite** 0.4.0: packages added to bundle dependencies

## [0.20.0] - 2026-07-05

### Changed

- **everything** 0.4.0: dependencies now include plugin-scout — added to the marketplace in 0.16.0 but never picked up by the bundle, leaving "installs every plugin" one plugin short

## [0.19.0] - 2026-07-05

### Added

- **hindsight** 0.1.0: new plugin — cross-session self-improvement loop. A SessionEnd hook appends per-session friction stats (turns, errors, best-effort friction events) to a gitignored project-local ledger (`.claude/hindsight/ledger.jsonl`); `/hindsight:harvest` ranks unmined sessions by friction score (fallback: direct transcript listing covers pre-install history), fans out a transcript-miner agent per session, applies a ≥2-session recurrence gate, and proposes CLAUDE.md rules, skill/plugin ideas, and failed-approach warnings — applied only on explicit approval; each report is also saved to `.claude/hindsight/reports/`

### Changed

- **everything** 0.3.0, **taskmaster-suite** 0.3.0: hindsight added to bundle dependencies

## [0.18.0] - 2026-07-05

### Changed

- **task-runner** 0.4.0: dropped the live run-board HTML — a status table duplicates what the task index and the conversation already show and goes stale when regeneration is forgotten. New rule in the task-execution skill ("No status theater"): HTML/localhost artifacts are reserved for content that earns the medium — mockups, interactive walkthroughs, behavior-proving demos, brainstorm canvases; command, README, and marketplace description updated to match

## [0.17.0] - 2026-07-05

### Changed

- Model-tier convention for agents — model now matches the cost of a wrong answer: **code-architecture** 0.5.0 (architecture-reviewer), **code-review** 0.2.0 (code-reviewer), and **system-design** 0.2.0 (system-architect) switch judgment-heavy agents from `model: sonnet` to `model: opus`; **taskmaster** 0.5.0 drops context-scout from `effort: xhigh` to `effort: high` (mechanical recon); **claude-authoring** 0.2.0 documents the tier table (opus/sonnet/haiku by wrong-answer cost), the orthogonal effort knob, and the per-invocation dispatch override in the authoring-agents skill

## [0.16.0] - 2026-07-05

### Added

- **plugin-scout** 0.1.0: new plugin — scans the current project's manifests (composer.json, package.json, tsconfig.json, .env, docker files) and suggests marketplace plugins in two tiers: stack-matched with per-row evidence, and the universal always-useful set; marks already-installed plugins via `claude plugin list`, reuses stack-scan's inventory when installed, and installs picked plugins via `claude plugin install <name>@cc-plugins-marketplace` after an AskUserQuestion confirm (headless: prints the commands). Includes /plugin-scout:suggest

## [0.15.0] - 2026-07-05

### Changed

- **everything** 0.2.0, **taskmaster-suite** 0.2.0: self-cleaning uninstall — each bundle ships /everything:uninstall and /taskmaster-suite:uninstall, which confirm via a selectable choice, then run `claude plugin uninstall <bundle> --prune -y` so the bundle and its auto-installed dependencies go in one step (the /plugin menu's uninstall does not prune); bundle descriptions now say so
- README: bundle uninstall instructions — --prune flag, standalone `claude plugin prune`, and the /plugin-menu-does-not-prune gotcha

## [0.14.0] - 2026-07-05

### Added

- **web-dev** 0.1.0: web-developer worker agent — generalist web implementation (routing, REST/API integration, forms and validation, state management, SSR/CSR trade-offs, accessibility baseline); stack-agnostic, defers to per-framework review plugins
- **system-design** 0.1.0: system-architect worker agent — service boundaries, data modeling, scaling paths, caching layers, sync vs async decisions with documented trade-offs; complements code-architecture's code-level scope
- **devops** 0.1.0: devops-engineer worker agent — CI/CD pipeline design, Dockerfile/compose, Kubernetes manifests, deploy strategies with stated rollback paths, observability, secrets discipline
- **database** 0.1.0: database-engineer worker agent — schema design, additive migrations, indexing strategy, query optimization, connection pooling; defers dialect review to sql/mysql/mariadb/postgresql
- **performance** 0.1.0: performance-engineer worker agent — measure-first profiling, bundle size, caching, Core Web Vitals, N+1 elimination, load testing; before/after evidence required
- **claude-authoring** 0.1.0: authoring guides for skills, agents, hooks, and plugins; routine-detector skill that proposes capturing repetitive work as a project skill; /claude-authoring:new-skill, /claude-authoring:new-agent, /claude-authoring:new-hook, /claude-authoring:new-plugin scaffold commands
- **code-review** 0.1.0: stack-agnostic review — /code-review:review command, proactive code-reviewer agent, code-smells skill (bloaters/couplers/change-preventers/dispensables + when-not-a-smell judgment); defers structure to code-architecture, depth to security, idioms to per-stack plugins
- **approaches** 0.1.0: approach-deliberation skill (2-3 structurally different candidates, honest trade-off table, pick with kill-trigger — kills first-idea anchoring), strategy-catalog skill (tracer bullet, walking skeleton, spike, strangler fig, inversion, Polya, simplest-thing, top-down/bottom-up, explain-first — each mapped to the risk it beats), /approaches:compare command
- **decision-records** 0.1.0: ADR skill with template, status lifecycle (proposed/accepted/superseded), immutable-history rule, and reading discipline (standing ADRs bind, revisit-when reopens); /decision-records:new
- **retrospective** 0.1.0: evidence-first retro protocol with three sinks (CLAUDE.md candidates proposed never silently written, skill suggestions via routine-detector, process tweaks); /retrospective:run
- **build-vs-buy** 0.1.0: gate-zero check for generic capability — shelf order (stdlib → installed deps → registry), candidate health table, take/wrap/write verdict, never-hand-roll list, wrap-thinness discipline; /build-vs-buy:check
- **rollout** 0.1.0: per-feature rollout planning — flag discipline with removal dates, backward-compat windows, expand-migrate-contract sequencing, staged exposure with gate metrics, rollback path stated before ship; /rollout:plan
- **resilience** 0.1.0: failure-mode design at every integration point — explicit timeouts with budget propagation, idempotency-first retries with backoff+jitter, circuit breaking, graceful degradation, bounded queues, delivery semantics; /resilience:review
- **docs-upkeep** 0.1.0: documentation drift prevention — drift catalog (README, changelog, API docs, config, ADR links), same-change rule, one-place-per-fact placement ladder, freshness signals; /docs-upkeep:check
- **estimation** 0.1.0: S/M/L/XL sizing with reference-class anchors, uncertainty multipliers, split triggers, size-to-done rule, estimate-vs-actual retro loop; weights align with task-runner parallel-planning; /estimation:size
- **a11y** 0.1.0: WCAG 2.1 AA audit — semantics-first, ARIA first-rule, keyboard operability, focus management, contrast ratios, forms, media, touch targets; /a11y:audit
- **everything** 0.1.0: meta-bundle — one install auto-installs all 43 plugins via the dependencies field
- **taskmaster-suite** 0.1.0: meta-bundle — taskmaster workflow plus the 30 stack-agnostic plugins (task pipeline, approach deliberation, decision records, retrospectives, build-vs-buy, rollout, resilience, docs upkeep, estimation, a11y, engineering discipline, UI/UX, code review, worker agents); excludes framework/dialect plugins

### Changed

- Suite-wide handoff-offer audit (43 findings across 3 review passes, all fixed): every command or skill that ends with a logical next step — apply the review fixes, run the engine-specific review, implement the approved plan/contract, record the ADR, finish the branch, run the retro — now offers it as a selectable choice (AskUserQuestion) instead of leaving a command to type; bare commands remain only for headless runs. Minor bumps: react 0.2.0, react-native 0.2.0, vue2 0.2.0, vue3 0.2.0, php 0.2.0, laravel 0.2.0, livewire 0.2.0, sql 0.2.0, mysql 0.2.0, mariadb 0.2.0, postgresql 0.2.0, typescript 0.2.0, inertia 0.3.0, code-architecture 0.4.0, design-patterns 0.2.0, api-docs-first 0.2.0, meta-api 0.2.0, stack-scan 0.2.0, api-design 0.3.0, dev-env 0.3.0
- **decision-records** (within 0.1.0): ADRs live at taskmaster-docs/adr/ — all suite output (specs, tasks, ADRs) under the one taskmaster-docs/ root
- **taskmaster** 0.4.0: pipeline outputs move from docs/ to taskmaster-docs/ (specs and task cards) — no collision with a project's own docs/ or superpowers' docs/plans; brainstorm skill now offers the grill continuation instead of auto-running it
- **claude-authoring** (within 0.1.0): authoring-skills guide gains the handoff-offer convention — completed skills/commands offer the logical next command as a selectable choice (AskUserQuestion), never homework to type; bare commands only when headless. Applied across task-runner:plan, approaches:compare, build-vs-buy:check, retrospective:run, rollout:plan, resilience:review, estimation:size, a11y:audit
- **task-runner** 0.3.0: parallel-planning skill + /task-runner:plan — computes the subagents-vs-inline decision from the task list itself (dependency levels, disjoint-file groups, critical path, ≥1.5x adjusted-speedup gate, ≤6-agent cap, replan rules); recommendation is optional, user picks the mode
- **ui-ux** 0.4.0: ui-ux-engineer worker agent — implements layouts, responsive breakpoints, spacing/color systems, element placement alongside the existing ui-ux-reviewer
- **testing** 0.3.0: test-engineer worker agent — authors and runs unit/integration/e2e tests, coverage-gap analysis, fixtures and boundary-only mocking
- **security** 0.2.0: security-engineer worker agent — implements defensive fixes: auth flows, OWASP remediations, headers/CSP, dependency-audit remediation

## [0.13.0] - 2026-07-05

### Added

- **code-architecture** 0.3.0: surgical-coding skill — always-on discipline for everyday edits outside the pipeline, adapted from Andrej Karpathy's LLM-coding guidelines (multica-ai/andrej-karpathy-skills, MIT): surface assumptions and competing interpretations before coding, every changed line traces to the request, the orphan rule (delete your own orphans incl. tests, flag pre-existing dead code instead), simplicity floor, vague-ask → verifiable-goal transformation with step→verify plans

## [0.12.0] - 2026-07-05

Superpowers parity batch — ports the remaining high-value workflows from obra/superpowers (MIT) into the suite, rewritten in house voice, so the marketplace stands alone without it.

### Added

- **taskmaster** 0.3.0: brainstorm skill + `/taskmaster:brainstorm` — fuzzy idea → approved design doc (one question at a time, decomposition of oversized ideas, 2–3 explored approaches, sectional approval, spec self-review, user gate), then approval-gated handoff into the grill pipeline with the design pre-seeding the ledger
- **debugging** plugin: systematic-debugging skill + `/debugging:debug` — root cause before any fix; reproduce → first error → what changed → one falsifiable hypothesis → smallest experiment; bisection; three-failed-fixes stop rule mirroring task-runner's park rule
- **git-workflow** plugin: worktree-isolation, branch-completion (full-suite gate → evidence → merge/PR/keep/discard with cleanup), and review-exchange (self-review before requesting; verify feedback technically before implementing) + `/git-workflow:finish`
- **testing** 0.2.0: tdd skill — red-green-refactor with fail-for-the-right-reason verification, red-green regression proof for bug fixes (revert-fail-restore), test-list burn-down, taskmaster acceptance criteria as the test list

### Covered without porting

writing-plans/executing-plans (taskmaster cards + task-runner), verification-before-completion (task-runner evidence discipline), dispatching-parallel-agents/subagent-driven-development (task-runner parallel groups + re-verification)

## [0.11.0] - 2026-07-05

### Added

Interactive artifacts across the suite — closing "how it works" vs "how it should work" gaps with things you can look at and click:

- **code-architecture** 0.2.0: structural plans render a current-vs-target architecture diagram (two SVG panels, current drawn from code evidence with file citations) on the live preview URL; target approved before the task sequence
- **task-runner** 0.2.0: live run board — auto-reloading HTML view of the task index (statuses, current task, evidence tails, backlog), regenerated at every status flip; the index stays the single source of truth
- **dev-env** 0.2.0: topology diagram before YAML — proposed services, connections, ports, and volumes as SVG alongside the service-plan table
- **api-design** 0.2.0: contract preview artifact — proposed endpoints with real example payloads and problem+json error bodies as a live page, approved before implementation

## [0.10.1] - 2026-07-05

### Changed

- **taskmaster** 0.2.1: pipeline no longer ends by printing a command — when task-runner is installed it asks "Start execution now?" and on approval invokes the task-execution skill on the fresh `00-INDEX.md` directly; manual `/task-runner:run` remains the fallback (decline, headless, or task-runner absent)

## [0.10.0] - 2026-07-05

### Added

- **taskmaster** 0.2.0: scales to whole experiences — new experience-walkthrough skill assembles accepted visual picks into one interactive clickable demo (screens, state toggles, failure exits) on the live preview URL and walks the user through it with a task script before the spec freezes; grill gains big-task slicing (decompose into screens/flows, per-slice grilling, cross-slice contract rows); task-cards gains milestone grouping (independently shippable checkpoints with their own full-suite verify)

## [0.9.0] - 2026-07-05

### Added

- **ui-ux** 0.3.0: ReUI (reui.io) and Aceternity UI (ui.aceternity.com) skills — registry install discipline, owned-code rules, token/theme alignment, motion dependency and performance budgets, reduced-motion accessibility; both docs-first (no npm version to pin — the live docs page is the source of truth). `/ui-ux:review` now detects and reviews both.

## [0.8.0] - 2026-07-05

### Added

- **meta-api** plugin: Meta (Facebook) developer platform navigator — always-current Graph API version from the changelog, predefined doc-link map per product (Graph, Pages, Instagram, WhatsApp, Messenger, Marketing), platform conventions (tokens, fields, cursor pagination, error codes, webhooks), required-permissions answers with Standard/Advanced access and App Review awareness (`/meta-api:check` + reminder hook)

## [0.7.1] - 2026-07-05

### Changed

- **inertia** 0.2.0: adapter-aware — advice now pins to the installed adapter (`@inertiajs/vue3`, `@inertiajs/react`, or `@inertiajs/svelte`) and matches its idiom instead of assuming Vue

## [0.7.0] - 2026-07-05

### Added

- **ui-ux** 0.2.0: shadcn-theming skill and `/ui-ux:theme` command — design a shadcn/ui token set (light + dark, contrast-checked) and iterate on one always-live preview URL showing swatches and real component mockups; applies to `globals.css` only after a confirmed diff
- ui-ux plugin README

## [0.6.0] - 2026-07-05

### Added

- **testing** plugin: test pyramid, Pest/PHPUnit and Vitest/Jest idioms, Playwright/Dusk e2e discipline, mocking boundaries, flaky-test causes (`/testing:review`)
- **security** plugin: OWASP-aligned defensive review mapped to PHP/Laravel and JS/Vue (`/security:review`)
- **typescript** plugin: strict-mode discipline, narrowing over assertions, runtime validation at boundaries (`/typescript:review`)
- **inertia** plugin: Inertia.js best practices for Laravel + Vue (`/inertia:review`)
- **api-design** plugin: REST resource naming, status codes, pagination, versioning, RFC 9457 errors (`/api-design:review`)
- **dev-env** plugin: scan dependencies and generate a matching docker-compose.yml + Dockerfile (`/dev-env:init`), audit existing docker files (`/dev-env:review`)
- `/taskmaster` shorthand command (alias of `/taskmaster:task`)
- MIT LICENSE
- GitHub Actions workflow running `scripts/validate.sh` on push and PR
- Cross-reference check in `scripts/validate.sh`: `/plugin:command` mentions must resolve to a listed plugin
- Per-plugin READMEs with usage examples (taskmaster, task-runner, stack-scan, and all six new plugins); root README slimmed to summaries + links
- This changelog

### Changed

- taskmaster pipeline runs stack-scan inventory first when installed; final output names `/task-runner:run` when available

## [0.5.0] - 2026-07-04

### Added

- Database plugins: sql, mysql, mariadb, postgresql
- task-runner plugin: disciplined task execution with bounded verify-fix loops
- stack-scan plugin: required-vs-installed version inventory

### Changed

- Renamed grill-me plugin to taskmaster; documented the taskmaster workflow suite (stack-scan + taskmaster + task-runner + code-architecture)
- README install instructions point at github.com/galaykos/cc-marketplace

## [0.4.0] and earlier

- Initial plugins: ui-ux, react, react-native, vue2, vue3, php, laravel, livewire, code-architecture, design-patterns, api-docs-first, grill-me
