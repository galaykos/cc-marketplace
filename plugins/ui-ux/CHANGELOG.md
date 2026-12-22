# Changelog — ui-ux

Consumer-facing changes only. Newest first. Started at 0.18.0, the release that
added this plugin's first PostToolUse hook; earlier versions have no entries
rather than invented ones.

## 0.36.3 — 2026-12-22

- **Publishing an HTML page no longer asks, unless it comes from the mockups folder.** In a project with a mockups folder every publish of any `.html` file asked, and elsewhere the first one of a session did. Now only a page under `.cc-artifacts/taskmaster/mockups` (or an older `taskmaster-docs/mockups`) asks, every time. Lost with it: a mockup saved anywhere else, `theme.html` or `current.html` included, publishes with no ask. Standing: gate — `scripts/smoke/preview-guard-tests.sh`.

## 0.36.2 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **A worker rejects a finding that is wrong.** It checks each finding against the code, fixes the ones that hold and returns the others with the line that shows why; before, it was told the review's judgment stands. Standing: recorded.
- **`/ui-ux:build` asks for polish** when no conventional or plain look was asked for, because Opus 5.6 keeps visual work simple otherwise. Standing: recorded.
- The accent split has three roles: display, fill and text or mark. A fill that carries light text gets its own darker step. Standing: recorded.
- `/ui-ux:reuse` runs the full test and build commands once, after the last pick. Standing: agent-graded.

## 0.36.1 — 2026-12-20

- **The browser check asks for every page a shared component reaches.** Its message said "the changed page", which names nothing when the change is a button or a field. Asked that way, plain Claude listed all 23 affected URLs of a 78-page test app, and no wrong one, in 5 of 5 runs. Standing: gate that it asks once (`ui-check.test.sh`); which pages get opened is agent-graded.

## 0.36.0 — 2026-12-19

- **`/ui-ux:reuse` finds what should be a component and extracts it.** `scripts/component-reuse.mjs` (Node, no dependencies) reads a React, Vue, Svelte, Blade or HTML project and lists every component with its props and use count, then ranks markup repeated across files (with a proposed name, the props an extraction needs and the lines it saves), repeated class strings as `cva`/`tv` variant candidates, and near-duplicate components. Markup that is already a component becomes "use `<X>`"; components rendering the same markup become "merge". The command shows the top candidates, you pick (headless: a report only, or with `--apply` the three that save the most lines, said so), and ui-ux-engineer builds each shared component in your component directory and rewrites every call site, checked by your own typecheck, lint, test and build. Scanning a subdirectory reads the stack from the project's manifest above it and prints paths from the project root; a directory git ignores is read when you name it; each component directory is listed with its framework, so a Vue extraction in a Laravel and Inertia app lands beside Vue components. On shadcn-ui's v4 app (445 files) the scan takes about 0.2 s. Standing: gate for the inventory (React, Vue, Blade), `extract` candidates and their props, class strings, directory frameworks, the root manifest and `--inventory --top` — `scripts/__tests__/component-reuse.test.sh`; recorded for Svelte, `reuse`, `merge`, near-duplicates and `--min-size`, which no case runs; the extraction is agent-graded; the headless rule is recorded, its text pinned by `command-rules.test.sh`.
- **New skill `component-api`.** Designing a reusable component: children and slots over boolean flags, compound parts, variant maps versus separate components, controlled and uncontrolled state, `asChild`/`as`/Base UI `render`, refs as props in React 19, headless logic under a styled shell, and when not to extract (three copies already in the app; markup you are writing, at its second use, as ui-ux-engineer's rules say). React, Vue, Svelte and Blade spellings side by side, with one card written four ways. Standing: recorded.
- **`/ui-ux:build` hands its worker the 40 most used components** (`--inventory --top 40`) and the command that lists the rest, with the rule to reuse or extend an existing component before creating one and to name any new one with the reason; a decided `Signature:` or `Composition:` surface stays first-party. It also injects `component-api`. Standing: recorded; `command-rules.test.sh` pins the text and the row cap.
- **ui-check: a subagent's real browser check answers a block, and a script name is not a check.** After a block, a subagent's browser call now re-arms the request like the session's own, so the next unchecked UI edit is asked about again instead of only printing. A subagent's Bash run counts as its check only when it shows the app opened: a local URL beside a browser driver, in the command, in a heredoc that node or python reads, or in a script file it runs (`node walk.mjs`); `npm run test:e2e` alone no longer marks every pending file checked. Text inside a heredoc that names vite or a browser no longer ends a declined request. Of the eight script runs judged per stop, those by an agent that edited a file before them go first, so a walk is not crowded out by script runs from agents that edited nothing. Standing: gate — `scripts/__tests__/ui-check.test.sh`.
- **Lane rows for /ui-ux:build, reuse and theme, and seven skills.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime. ui-ux-engineer yields a WCAG fix list to a11y-engineer, and the WCAG checklist and its worker are declared as co-firing with the stack rubrics on one markup edit.
- **ui-check: a bare slash command is not you asking.** `/plugin`, `/reload-plugins`, `/model` and other slash commands typed with no arguments, and a message relayed from another Claude session, no longer count as a new prompt. Before, each one dropped the UI edits made before it from the send-back and counted toward the second prompt that ends a declined request. A slash command with arguments still counts. The rule for "a message you typed", the slash command with arguments included, is now the marketplace's shared one (`templates/blocks/human-prompt.md`), which also reads every text block of a prompt instead of the first. A prompt you type that opens with markup (`<Hero> overlaps the nav`) is yours: only the host's own openings (a task notification, a command's tags, a system reminder, a relay, IDE context alone, the Create PR button, a `!` shell line) are not. A slash command counts only when the message opens with its tags, so one inside a relayed prompt or a compaction summary is not you asking. Standing: gate — `scripts/__tests__/ui-check.test.sh`, the bare slash command and markup-prompt cases, and command-guard's `destructive-guard.test.sh` for the relayed and summarised slash command on the same rule; the pasted rule is held byte-for-byte to the shared one by `scripts/validate.sh`.

## 0.35.7 — 2026-12-18

- **ui-check (Stop) sends a coordinator back at most once per unchecked file set in a turn chain.** Files already named since the person last spoke, or touched again after a subagent's browser check, only print. A subagent's browser call or dev-server start no longer re-arms a declined request; only the session's own, or the person's second prompt, does. Replays of two real coordinator runs: 6 → 2 and 11 → 7 blocks. Standing: gate — `scripts/__tests__/ui-check.test.sh`.

## 0.35.6 — 2026-12-18

- **The browser check stays out of IDE resources and task-runner runs.** HTML under `intentionDescriptions/`, `inspectionDescriptions/`, `postfixTemplates/` or `fileTemplates/` (an IntelliJ plugin's descriptions, shown inside the IDE) is no longer a UI edit; a server template under `src/main/resources/templates/` still is. When every listed edit is a subagent's and this session's task-runner run is live (task-runner's own `run-state.sh status`, read through the shared run-state block), the check prints one line instead of sending the turn back: the run's close walks the changed screens, and a block per subagent wave repeated that walk about 12 times in one run. The session's own UI edits still block, and so does any edit once the run is closed, idle for a day, another session's or another branch's. Found in 4 of 12 product sessions mined on 2026-12-18. Standing: gate — `scripts/__tests__/ui-check.test.sh`, six cases.

## 0.35.5 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_DESIGN_CONTRACT`, `CC_PALETTE`, `CC_PREVIEW_GUARD` and `CC_REMIND` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. `CC_UI_CHECK` already took them. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.35.4 — 2026-12-10

- **`/ui-ux:audit` does not offer a fix round the user ruled out.** Its closing question recommended applying the fixes even when the request said report only. It now reports without asking in that case and in a headless run. It asks nothing when another command runs the audit, which takes the findings back or, having already decided to fix, gets the fixes, and nothing when you already asked for the fixes. An interactive audit still offers the fix. Standing: recorded.
- **A new page's decided `Motion:` line gives the build worker the motion skill.** `/ui-ux:build` looked for animation in the target files, and a page not yet written has none. A CSS `transition:` or `animation:` declaration and `el.animate()` count too. Standing: recorded.
- **motion-best-practices names the CSS time-token trap.** Minifiers rewrite `600ms` to `.6s`, so a token read in JS with `parseFloat` runs a thousand times too short in production only. Standing: recorded.

## 0.35.3 — 2026-12-06

- **shadcn-theming no longer offers `npx serve` as a preview fallback.** It fetched unpinned code at run time and served the page unisolated; the ladder ends at `php -S`. The inlined viewport bar's comment in `theme-shell.html` now says what it shares with taskmaster's toolbar (markup, `data-vd-vw` contract, 375/768 rules) instead of claiming a byte-level copy; the bar's dark colours are its own. Standing: gate for the shared parts (taskmaster's `preview.test.sh`), recorded for the fallback ladder.

## 0.35.2 — 2026-11-23

- **ui-ux-engineer and a11y-engineer reach the rubric skills without a dispatcher.** When no dispatch injects a skill's Read path, the worker now Reads this plugin's skills at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` and another plugin's from its `installPath` in `claude plugin list --json`, falling back to the plugin cache. Only skills matching the detected stack are read, and one it cannot find or is denied is named in its return as not applied. Before, a direct dispatch with no skill-router evidence ran without its rubric and said nothing. A literal `CLAUDE_PLUGIN_ROOT` inside a skill it Reads is read as that skill's plugin root, so scripts a skill names resolve. Standing: recorded; `pc_agent_skill_reach` checks the body names each skill, not that the agent reads it.
- **ui-ux-engineer and ui-ux-reviewer can fetch live docs.** Both gain WebFetch, used only for the live-doc checks their motion, tailwind and shadcn skills require for version-sensitive literals; a blocked fetch leaves the claim marked unconfirmed. ui-ux-engineer returns a choice a skill says to ask the user to its caller. Standing: recorded.
- **ui-ux-reviewer reads its own skills by path.** tailwind, shadcn and motion best-practices are Read at `${CLAUDE_PLUGIN_ROOT}/skills/…`, a ui-libraries skill through the plugin cache; a shell command a rubric names is reported as not run. Standing: recorded.
- **`/ui-ux:build` hands the worker what it cannot fetch.** The dispatch now carries `design-tokens` and (with colours in play) `shadcn-theming` paths, absolute paths for registries, motion, sameness-fingerprint and information-design, and the registry query results verbatim. The `npx shadcn info` consent and the theming pick are settled with the user before dispatch. Standing: recorded.

## 0.35.1 — 2026-11-21

- **`preview-guard.sh` names the off switch that works**: the /config option `cc_preview_guard`, or `CC_PREVIEW_GUARD=off` in the environment Claude Code starts with. The old message offered the env var "for the session", which an export inside a Bash call cannot reach (the hook inherits Claude Code's environment, not the Bash tool's). Twin of taskmaster's copy.
- **`/ui-ux:audit` measures contrast on any token file the checker reads.** Step 5 ran `contrast.mjs` only for `oklch()` tokens in five named files and called every other colour space "not measured". The script reads hex, `rgb()`, `hsl()` and bare HSL triplets and tries its own list of token files, so a Tailwind v3 HSL theme was skipped for nothing. Step 5 now runs it whenever a token file exists and trusts its exit code.
- **After the a11y-engineer applies fixes, `/ui-ux:audit` re-runs its scripts.** The post-fix check was the same model re-reading its own fixes. It now re-runs axe-run, finish lint and `contrast.mjs` where they ran the first time, and re-reads the checklist only for what no script covers.
- **`/ui-ux:build` labels the offered review agent-graded.** `ui-ux-reviewer` is `model: inherit`, a second read by the same model family; the browser render `ui-check` asks for and the axe run are named as the outside signals.
- **theming-system names the real contrast gate.** `accent-system.md` said `craft-reviewer` verifies the accent ratios; that agent's own text leaves the arithmetic to the script. Verification now points at `scripts/contrast.mjs` (gate where run, shipped here) for the ratios and at `craft-reviewer` (agent-graded) for the structural half.
- README: the eval run command gains `--allow-tools Write Edit`, which `marquee-carousel-pause` needs, and that case is described; the stale token cost of the preloaded `a11y-audit` body is replaced by a recount command.
- Standing: recorded (command, skill and README text; no harness reads it).

## 0.35.0 — 2026-11-16

- **A design-contract check on UI edits.** New PostToolUse hook `contract-check.sh`: when the project declares `.cc-artifacts/design-kit/design-system/contract.json` (design-kit 0.19.0 drafts it), it names the lines an Edit or Write ADDED to a markup file that build a surface by hand (`rounded` + `border` on a `div`, `section`, `article`, `aside` or `li`) instead of the contract's component, use a raw Tailwind palette class, or an arbitrary hex or px value. Advisory, never blocks; old lines are left alone; the contract's `primitives` and `shell.owner` paths are exempt from the surface check; silent without a contract. Option `cc_design_contract` / `CC_DESIGN_CONTRACT=off`. Why: one real frontend held about 230 hand-built boxes against 7 uses of its own `Card`, and its restyle became a sweep across pages.
- `ui-ux-engineer` builds against the contract (surface component, semantic tokens, the shell owning frame geometry, tests by role or `data-test`); `ui-ux-reviewer` flags a line that breaks it as a `[convention]` medium, which task-runner 0.62.0 blocks in the card.
- Standing: gate for the hook's patterns (`scripts/__tests__/contract-check.test.sh`, 20 cases, 11 of them must-stay-silent); agent-graded for the engineer and reviewer text.
- Misses: a class split across lines or built at runtime, a surface made with other utilities (shadow and padding, no border), CSS and SCSS files, and writes made through Bash.

## 0.34.2 — 2026-11-16

- **`ui-ux-engineer` and `a11y-engineer` check before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.34.1 — 2026-11-14

- **The theme preview starts through taskmaster's launcher when taskmaster is installed.** shadcn-theming started `python3 -m http.server` on the shared port, which made taskmaster's own `preview.sh` fail on a busy port and move to another, and recovered with a `kill` that also ended a launcher-managed server. It now runs `preview.sh` and stops with `preview.sh --stop`.
- `/ui-ux:build` routes an undecided visual choice to `taskmaster:visual-decisions` and lets its ladder pick the rung. Both branches tested the same condition, so every choice went to the real-component rung. `/ui-ux:theme` describes grill's `.gitignore` as it is.

## 0.34.0 — 2026-11-14

- **The theme preview goes to `.cc-artifacts/taskmaster/mockups/theme.html`** (was `taskmaster-docs/mockups/`), the docroot taskmaster 0.60.0 serves. `/ui-ux:theme`, shadcn-theming and the theme-shell starter name it; an older theme page is not carried over.
- **The preview guard knows the new mockups folder.** A page under `.cc-artifacts/taskmaster/mockups/`, or such a folder at or above cwd, asks as a mockup; `taskmaster-docs/mockups` still counts.
- **Hook state kept in the project, when `CLAUDE_PLUGIN_DATA` is unset, moved to `.cc-artifacts/ui-ux/`** (was `.claude/ui-ux/`): `ui-check.sh` and `palette-default.sh` carry the regenerated shared plugin-state block. These are one-shot markers, so none is carried over: in a session begun on 0.33.x, the palette nudge or a browser-check block can come once more.
- Standing: gate (`ui-check.test.sh` and `palette-default.test.sh` for the state path; the marketplace repository's `scripts/smoke/preview-guard-tests.sh` for the guard); recorded for the command and skill text.

## 0.33.2 — 2026-11-12

- **`/ui-ux:audit` runs the project's style and accessibility tools through code-review's `analyzer-expert`.** toolchain-experts and its `ui-expert` agent left the marketplace; the same checks moved into code-review 0.37.0.

## 0.33.1 — 2026-11-11

- **The contrast checker measures the dark theme, and reads more than `oklch()`.** `scripts/contrast.mjs` found the dark theme by searching for the text `.dark`. Stock shadcn v4 writes `@custom-variant dark (&:is(.dark *))` above the theme, so the light tokens were graded twice and an unreadable dark theme exited 0. A build with no dark rule got light values printed as dark passes. It now reads rules by selector: light from every `:root`/`html` rule, dark from every `.dark`, `[data-theme=dark]`, `[data-mode=dark]` or `prefers-color-scheme: dark` rule, with dark inheriting light as the cascade does. A build with no dark rule prints "not measured" for dark.
- **Translucent tokens are composited, not read as opaque.** shadcn's dark `--border: oklch(1 0 0 / 10%)` was graded as solid white and passed at 19.8:1; it now measures about 1.3:1 and fails. `%` lightness, `deg`/`turn` hues and `none` no longer print `NaN`.
- **Hex, `rgb()`, `hsl()` and bare HSL-triplet tokens are measured.** A Tailwind v3 or hex theme used to exit 2. A `var()`, `color-mix()` or named-colour value prints as not measured, never a pass.
- **The control-border role reads `--input` before `--border`**, and the token source is also looked for at `src/app/globals.css`, `styles/globals.css` and `src/styles/globals.css`.
- **`shadcn-theming` no longer recommends a primary that fails.** It said lightness 0.55–0.65 lets a white foreground pass; measured, 0.60 gives 3.6–4.4:1. The rule is now ≤ ~0.55, about 0.50 for greens.- **`/ui-ux:build` routes PrimeReact to its own skill.** The stack list and the worker's skill list named ReUI, Aceternity, Astryx and Material UI but not PrimeReact, so a v11 project was built from `component-libraries` alone, which only points at the sibling skill. Standing: recorded.

Standing: gate — `plugins/craft-layer/scripts/__tests__/craft-gates.test.sh` (eleven new cases; the two copies stay byte-identical under `pc_twin_files`). Not changed: it grades tokens, not the rendered page.

## 0.33.0 — 2026-11-09

- **`/ui-ux:audit` renders the page and runs axe.** New `scripts/axe-run.mjs` loads a URL or a local HTML file in Chromium and runs axe-core's WCAG 2.0–2.2 A/AA rules: one line per failing element (rule id, impact, WCAG tags, quoted selector, help URL), or `--json`. It uses the project's own Playwright or puppeteer and axe-core (or `@axe-core/playwright` / `@axe-core/puppeteer`) and installs nothing. A missing piece is named on stderr with exit 3; `AXE_RUN_CHROMIUM` can name a Chrome or Chromium already on the machine when the project's Playwright has none that matches. Selectors and page text are printed quoted, as data, and an axe field off its usual shape (a page can rewrite `window.axe`) prints JSON-quoted. A failed script or stylesheet in the main frame exits 4 naming it, so built output opened as a file (`dist/index.html`, whose `/assets/…` and module script do not load over `file://`) is never passed as an empty page: serve it (`vite preview`) and give the URL. A `file://` URL with a host is a usage error, exit 2. Skipped iframes are counted: `N iframe(s) not tested`, `framesSkipped` in JSON. The audit's new step 3 folds the lines in tagged `(axe)` and sends incomplete rules and untested iframes to the manual list, on a clean run too; the static checklist still runs. Standing: gate where run (`scripts/__tests__/axe-run.test.sh` pins the exit codes; its browser cases SKIP without a launchable Chromium, the real-axe cases without an installed axe-core).
- **`/ui-ux:audit` runs craft-layer's finish linter when it is there.** Step 4 finds craft-layer's root (source checkout, then `claude plugin list --json`, then this marketplace's own copy, then the plugin cache, each versioned copy picked by `sort -V` on the version) and, when `template/craft-gates/finish-lint.mjs` exists, runs it and folds its findings in tagged `(finish)`. Its exits 2, 3 and 4 are reported as not run, with the reason, and the `FAIL` lines its source half printed are still folded in; without the file it says in one line that the lint did not run. Standing: agent-graded; no harness drives the command.
- **shadcn facts come from the CLI before the style prefix.** `shadcn-best-practices` (base section and `references/bases.md`) and `shadcn-theming` read `config.base`, `config.style`, `project.tailwindVersion` and `project.tailwindCss` from `npx --no shadcn info --json` when `components.json` exists, and infer from the `style` prefix only when that run fails or is declined. The bare name runs the project's own shadcn with no registry call; `--no` stops npx from downloading silently in a non-TTY shell. When shadcn is not installed, the skill says so and runs `npx shadcn@latest info --json` only once you agree. It names shadcn's own `shadcn` skill (`npx skills add shadcn/ui`), which fires on the same file. Standing: recorded.

## 0.32.3 — 2026-10-31

- **`shadcn-theming` no longer says the only contrast checker is craft-layer's.** This plugin ships `scripts/contrast.mjs`, and `/ui-ux:theme` step 5 runs it on the accepted token set. The skill's contrast line now names it: a gate for oklch() tokens, agent-graded for hex or HSL tokens the script cannot parse (`skills/shadcn-theming/SKILL.md`).

## 0.32.2 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/contrast.mjs`; `hooks/palette-default.sh`, `hooks/preview-guard.sh`, `hooks/ui-check.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.32.1 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/palette-default.sh`, `hooks/preview-guard.sh`, `hooks/ui-check.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-ui-ux.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.32.0 — 2026-10-27

- **UI work is checked in a browser before the turn ends.** A new Stop hook, `hooks/ui-check.sh`, reads the session transcript at each turn end. When a `.tsx`, `.jsx`, `.vue`, `.blade.php`, `.svelte`, `.astro`, `.html`, `.erb`, `.twig`, `.css` or `.scss` file in the project was edited (Edit, Write, MultiEdit, or a Bash `>`, `tee` or `sed -i` write) in this turn and after the last browser call, it sends the turn back once: render the changed page at 375, 768 and 1280 px wide and read the console, or say in one line why it cannot be checked in a browser. You see one line naming the files.
- **A finished subagent's UI edits count,** named as a subagent's, including one working in an isolated worktree under `.claude/worktrees/`. They are ordered by time with the session's own calls and survive the notification that reports the subagent done. While a background subagent is still doing UI work (its transcript changed in the last 30 minutes) the check says nothing and records nothing.
- **What counts as a browser check:**
  - a tool whose name holds `playwright`, `browser_`, `chrome`, `puppeteer` or `screenshot`, in any case;
  - a Bash run naming `playwright`, `puppeteer`, `cypress`, `dusk`, `browser`, `test-storybook`, `wdio`, `lighthouse`, `lhci`, `pa11y`, `e2e`, `chrom`, `--screenshot`, `--headless`, `backstop` or `axe`.

  Reading, writing, committing or installing something with such a name is not a check (`cat playwright.config.ts`, `npm i -D @playwright/test`, a heredoc that writes a spec file); quoted text is ignored.
- **What never counts as a UI edit:**
  - tests, mocks, e2e, specs and stories (`__tests__/`, `__mocks__/`, `test(s)/`, `e2e/`, `cypress/`, `spec/`, `playwright/`, `.test.`, `.spec.`, `.stories.`, `.story.`, `.cy.`, `setupTests.*`);
  - scratch and build output: any top-level dot-directory such as `.claude/`, `taskmaster-docs/`, and `dist/`, `build/`, `out/`, `coverage/`, `storybook-static/`, `node_modules/`, `.next/`, `.nuxt/` or `.svelte-kit/` at any depth;
  - files outside the project (`CLAUDE_PROJECT_DIR` when set);
  - an edit whose result was an error;
  - a relative Bash target after a `cd` or `pushd`.
- **It errs toward silence.**
  - It acts only on an edit strictly newer than the last one it acted on, and never on the stop right after its own block (`stop_hook_active`).
  - After a request that was not taken up, later edits only print, until a browser call, your second prompt since the request, or a dev-server start (`npm run dev`, `vite`, `next dev`, `php artisan serve` and kin).
  - When the session's tool list shows no browser tool, or (with no tool list) your settings enable none, it prints "no browser check was seen" and lets the turn end. Settings means `enabledPlugins` local over project over user, MCP servers minus disabled ones, and `.mcp.json` servers once approved.
  - It also prints instead of blocking when it cannot save its state, and stays silent when a session transcript line does not parse.
- **Off switch:** `CC_UI_CHECK=off` (or `false`, `0`, `no`, in any case), or `=warn` to print without sending the turn back; unset, the `/config` option `cc_ui_check` decides (default `on`).
- **Not seen:** a subagent's own turn end (SubagentStop is not hooked), interpreter, `cp` and `mv` writes, and a browser run through a tool or command holding none of those words. An edit later reverted still counts. Limits and measurements: the marketplace repository's `rationale/derivations/plugin-ui-ux.md` § `plugins/ui-ux/hooks/ui-check.sh`.
- **Cost:** median over 5 runs, depending on the session:

  | session | time |
  |---|---|
  | 2 MB transcript that ends in a block | 31.0 ms |
  | 1,000 UI edits | 66.8 ms |
  | 6,000 UI edits | 286.8 ms |
  | 50 MB transcript beside 100 finished subagent files (105 MB in all) | 227.6 ms |
  | no UI file in the transcript | 7.6 ms |
- **Standing:** the decision is mechanical (the hook decides; `plugins/ui-ux/scripts/__tests__/ui-check.test.sh` pins each case); whether the model then really renders the page at three widths is agent-graded — nothing reads the screenshots back.

## 0.31.0 — 2026-10-26

- **Copy that explains the layout is a layout defect.** `/ui-ux:build` and the generated `ui-ux-engineer` cut taglines, helper text and secondary labels from what a build makes or restyles; when a screen needs one to make sense, the fix is the hierarchy, grouping or primary label, not the line. `ui-ux-reviewer` flags such copy with the layout fix as the remedy. Carved out so nothing breaks: an input's visible label, a format or constraint the field needs before input (WCAG 3.3.2), error text, units, and the legal, consent and nav copy the existing-target rule keeps; a decided `Copy voice:` line outranks it. Standing: agent-graded — `ui-ux-reviewer` applies it when dispatched; no script reads copy.

## 0.30.2 — 2026-10-15

- **The theme preview survives the host's background limit.** From CLI 2.1.285 the host stops a background Bash call at its `timeout`, 30 minutes by default and 2 h at most (from 2.1.288 only in `-p`, SDK, CI and cloud sessions), so a preview server started there could die between rounds. shadcn-theming now starts its fallback server with `timeout: 7200000` and re-checks the port before each round, starting it again on the same port when nothing listens. Measured on 2.1.300 through TaskStop: a stop kills the call's whole tree, a `&`, `nohup` or `setsid` child included; only a process already re-parented (`setsid -f`, a double fork) survives, and that one outlives the session with no owner, so the skill does not detach. Agent-graded: no script reads the call.

## 0.30.1 — 2026-10-15

- **`ui-ux-engineer`'s code-level responsive check names two mechanical overflow causes.** In a real session the engineer reported a code-only breakpoint check, and the lead's browser sweep then found three views 122 to 573 px too wide at phone and tablet widths, from two causes a read of the markup could have caught. Step 4 now checks for both: a `grid` whose base classes set no `grid-cols-*` (add `grid-cols-1`, or `min-w-0` on long-text children), and an `sr-only` or `absolute` element inside an `overflow-*` wrapper that is not `relative` (make the wrapper `relative`). The browser sweep stays the proof. Standing: agent-graded — the lead's sweep is what catches a miss; no script reads the markup.

## 0.30.0 — 2026-10-06

- **Motion is current at 14.0.0.** `motion-best-practices` and `references/motion.md` now name motion 14.0.0 (2026-10-02), which breaks only internal APIs kept for framer-motion 13.0–13.4; the stamp tail moved to `npm:motion@14`. `framer-motion-3d` is named deprecated with its replacements (`threeEffect` from `motion/three`, `useFrame` damping, GSAP, `@react-spring/three` 10); `steps` is an imported function, not a named ease; `scroll()` binds to a native `ScrollTimeline` or `ViewTimeline` only for a WAAPI animation, while callbacks and JS-driven values track scroll on the main thread. motion.dev refused the connection that day, so these were read from motion's CHANGELOG and the 14.0.0 npm tarballs, and the bundle sizes there are marked upper bounds.
- **Animated counters render their final number.** A new section in `references/motion.md`: the final value goes in the server markup and counting is only an enhancement; a visible value is never reset to the start; the accessible text stays at the final value; nothing counts under reduced motion. Magic UI's NumberTicker and React Bits' CountUp break all four, and `MotionConfig` does not reach their `useSpring` value, so adapt the item or write the counter.
- **Five ScrollTrigger traps in `references/gsap.md`**, read against gsap 3.15.0: stacked `from()`/`fromTo()` tweens on one property, function values without `invalidateOnRefresh`, `containerAnimation` needing `ease: "none"` with no pin or snap, out-of-order mounts (`refreshPriority`, `ScrollTrigger.sort()`), and `scroll-behavior: smooth` shifting start and end.
- **anime.js 4.4 and 4.5 in `references/animejs.md`**, stamp `npm:animejs@4.5` because its minors break APIs: easing helpers are imported functions since 4.2; 4.4.0 passes the targets array, not the count, as a function value's third argument (a `stagger` `use` callback still gets a number in the shipped 4.4.0 and 4.5.0 code, whatever the release notes say) and renders transforms in a fixed order; the stagger `grid` order is `[cols, rows]`; `splitText()` and `scrambleText()` are free in core. `motion.md`'s Motion+ section no longer implies split or scrambled text needs a paid licence.
- **Registry facts in `shadcn-best-practices/references/registries.md`:** React Bits writes `components/<Name>.tsx`, its props are read from `npx shadcn@latest view …` and never from memory (CountUp takes `to`/`from`), and its motion items pin motion 12, so a dry run in a motion 14 project shows a caret range that never resolves to 14. Magic UI installs as `@magicui/<name>` into `components/ui/`, and its Globe declares `cobe@^0.6.4` against npm's cobe 2.0.1. A short jsrepo section: `jsrepo add` writes owned source, 3.x reads `jsrepo.config.ts` (the remembered `jsrepo.json` is 2.x), `add` needs a `paths` entry and has no `view` or dry run, and React Bits serves its items to jsrepo by URL.
- **`/ui-ux:build` takes an explicit conventional look as decided.** A request that literally asks for a conventional, standard, default or plain look, says "keep it simple", or names a conventional reference is built with the project's library defaults on purpose, without the leave-out list; "clean" or "minimal" alone is not that request. Headless, it is binding and the committed reading covers only what it leaves open. Step 3 now names Magic UI and React Bits blocks as governed by Aceternity's skill in ui-libraries.
- **Standing:** no script reads any of these rules back. The motion and registry rules are agent-graded: `ui-ux-reviewer` applies `motion-best-practices` and `shadcn-best-practices` when dispatched. The conventional-look rule is recorded — no reviewer reads it back. Residuals: every version is as of 2026-10-06; anime.js's `accessible` split option was read from source, not screen-reader tested; whether a request is "conventional" is the worker's judgment. `skills/` grew from 142,894 to 151,367 bytes of Markdown, under the 160,000-byte cap.
- **Credit and effect.** Found while reviewing freshtechbro/claudedesignskills @1da73feb (MIT, © 2025 Claude Skills Project); rewritten here, not copied. Unmeasured: whether any of this changes what the model builds. No eval with a control arm covers it.

## 0.29.0 — 2026-10-05

- **Work on an existing page keeps what users and systems rely on.** `/ui-ux:build` and the generated `ui-ux-engineer` agent now say: on a page or component that already exists, do not change its URL slugs or anchors, primary nav labels, form field names or their order, analytics event IDs, the logo/wordmark, or legal and consent copy unless the request asks, and name any such change in the return. A decided line in the dispatch (`Copy voice:`, `Banned vocabulary:`) is not that ask. There is no mode question here; craft-layer's `/craft-layer:craft` owns the redesign modes. Standing: agent-graded on a craft run, where `craft-reviewer` checks the build against craft-layer's `preserve.json`; recorded on a standalone build — no reviewer here reads it back.
- **Credit and effect.** The rule is adapted from [leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) at ce26fc25 (MIT, © 2026 Leonxlnx), rewritten here rather than copied. Unmeasured: whether it changes what the model builds. No eval with a control arm covers it.

## 0.28.1 — 2026-10-04

- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/palette-default.sh` and `hooks/preview-guard.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. After this cut both hooks parsed to the same code as before (bash's own parser, comments ignored); `preview-guard.sh` was then refactored (next entry).
- **The rest of the hook and test comments are cut to a contract line per file, plus off-switch and `Misses:` lines where it reads one or had a residual; behaviour unchanged.** The derivations and history moved to the marketplace repository's `rationale/derivations/plugin-ui-ux.md`, which an install does not contain. `preview-guard.sh` names its marker age `MARKER_TTL_MIN=1440`, so its code differs and instead of a parse comparison: 2 new pins for this copy in `scripts/__tests__/preview-guard-pins.test.sh` passed on the old and the new code, and a run of the old against the new hook found 0 divergences in 70 input pairs (output, exit status and every file left behind compared). `palette-default.sh` and its test parse to the same code as before. Not tested: bash 5, and hooks firing in parallel.
- The `ui-ux-engineer` and `a11y-engineer` agents' code-shape rule adds required call order to the docblock facts a signature cannot state (units, ownership, what throws). Its effect on what the agents write is unmeasured.

## 0.28.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_palette`, `cc_preview_guard`, `cc_remind`, under `/config` (or `/plugin configure ui-ux`), each with today's default. The environment variable (`CC_PALETTE`, `CC_PREVIEW_GUARD`, `CC_REMIND`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.
- **Hook state moved out of your repo.** When the host sets `CLAUDE_PLUGIN_DATA`, the palette-default markers live under `${CLAUDE_PLUGIN_DATA}/<project-key>/ui-ux/` instead of `.claude/ui-ux/`. An existing in-repo dir is left in place and stays ignored (it carries its own `.gitignore`); delete it by hand if you like. Without the variable, nothing moves.

## 0.27.1 — 2026-09-26

- The four meta-bundles (core-, frontend-, craft-, workflow-suite) were retired on 2026-09-26; install through `all-plugins` or `/stack-scan:suggest`. The README now says, at the top, that the component-library skills live in `ui-libraries` and
  gives the install command; the preview guard's twin rationale no longer depends on a bundle; lane rows,
  `/ui-ux:theme` and `contrast.mjs` comments updated. No behaviour changed.

## 0.27.0 — 2026-09-26

- **Split: the component-library skills moved to the new `ui-libraries` plugin** — `mui-best-practices`,
  `astryx-best-practices`, `reui-best-practices`, `aceternity-best-practices`, `component-libraries`.
  ui-ux had reached the 160,000-byte per-plugin prose cap. Every suite carrying ui-ux now carries
  ui-libraries; a standalone ui-ux install should add it by name. This plugin's commands and agents
  name the moved skills as `ui-libraries:<skill>`.
- `shadcn-best-practices`: the Radix vs Base UI base (`references/bases.md` — style-prefix detection,
  `render`/`nativeButton` vs `asChild`, `data-open:` variants, part names; `nativeButton={false}` never
  styles a link), a shared `references/registries.md` (the CLI's 382-entry directory with health,
  namespaced installs, auth headers, `view`/`--dry-run`/`--diff`), Recharts v3 and TanStack Table v9
  recipes, and `mcp init --client claude`.
- `shadcn-theming`: `destructive-foreground` no longer a required pair; `@theme inline` is the v4 signal;
  PrimeReact `--p-*` detection; tweakcn / `registry:style` as a theme source.
- `a11y-audit`: nine app-widget contracts a mouse walk and axe both pass (keyboard drag-and-drop with
  label-and-position announcements and a non-drag route, tree/treegrid, virtualized grids, SC 2.1.4,
  SC 2.2.1 holds, drop zones, slider `aria-valuetext`, matrix cells, `aria-sort`) and an SC 2.2.2 pause
  control for anything moving > 5 s. A control-arm probe (`evals/marquee-carousel-pause`, deterministic
  re-grade of the written files) measured the base model at 3/5 on the marquee pause control and the
  arm carrying this rule at 5/5 (`rationale/2026-09-26-design-corpus-probes.md`).
- `tailwind-best-practices` / `design-tokens`: v4's quiet defaults and a v3 → v4 migration block.
- `theming-system`: a categorical tag/stage role held apart from status, a lifecycle axis, a console
  register (relationships, not values), and the light/dark rule scoped to apps.
- `motion-best-practices`: `MotionConfig reducedMotion` does not stop scroll-linked motion; paid Motion+
  parts named; GSAP `ScrollTrigger.batch()` and its licence stated correctly.
- `/ui-ux:build` also injects craft-layer's `product-packages.md` and cites the registries reference.

## 0.26.3 — 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

### Fixed
- **`palette-default` nudges once per session again, not once per directory.** Its
  one-shot state lived under the hook payload's `cwd`, which follows the model's `cd`
  (finding 2 of `rationale/2026-09-25-session-plugin-usage-review.md`, in the marketplace
  repository), so every `cd` started a fresh one-shot and left a `.claude/ui-ux/` dir in
  that subdirectory. State now lives at the project root: the git root, else
  `CLAUDE_PROJECT_DIR` when the cwd is under it, else the cwd. The harness gained a
  subdirectory-cwd case.

### Changed
- **`ui-ux-reviewer` and `ui-ux-engineer` preload `a11y-audit` (`skills: [ui-ux:a11y-audit]`).**
  Their `bestpractices-skill:` key does nothing unless a dispatcher injects a Read path, so
  three reviewers spawned outside task-runner made 95–101 tool calls each and read no
  SKILL.md (finding 6 of `rationale/2026-09-25-session-plugin-usage-review.md`, in the
  marketplace repository). The host now injects the skill body at spawn. **Cost per spawn:
  the body is 7,140 bytes, about 1.8k tokens at 4 bytes/token (about 2.4k at 3), paid on
  every spawn and re-read from cache on each of the agent's turns.** `context-budget.sh`
  does not meter it. Only a11y-audit is preloaded, because it applies to every stack. The
  per-stack lists stay dispatcher-injected so that React Native or Next.js rules never
  land in a Laravel/Inertia project. A `/ui-ux:audit` deferral now covers only a full
  audit: a rule a11y-audit lists is flagged (reviewer) or applied (engineer) in the same
  pass. The engineer's line comes from a new optional `preloadSkills` chassis key, so no
  other generated agent changed. Measured on CLI 2.1.282, one haiku run per arm: both
  agents quoted the injected body verbatim with no tool calls, and `a11y-engineer`
  (no `skills:` line) did not. `claude plugin validate --strict` does not parse agent
  frontmatter, so it proves nothing here. Untested: whether reviews catch more with the
  skill preloaded (no with/without arm). Standing of the flag-don't-defer rule: recorded.

## 0.26.2 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** theming-system's seam rules lose the caps and the editor-facing "fresh session" framing; build.md, reui.md and aceternity.md drop past-version stories. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.26.1 — 2026-09-23

### Added
- **`/ui-ux:build` names the defaults to leave out when no decided lines arrive.** A
  bare build carried no art direction, so the worker got the model's house styles. The
  dispatch now names five patterns as left out unless asked for (cream background, italic
  accent word, `01 / 02 / 03` labels, monospace labels, pill buttons) or already in the
  project's own tokens or components — the list yields to the codebase, never overrides
  it — or hands the worker craft-layer's `sameness-fingerprint.md` when that plugin is
  installed. Per the
  Opus 5.5 playbook (claude.dev, 2026-09-22): "avoid a generic look" swaps one default
  for another; a list of named patterns works. Standing: recorded.

## 0.26.0 — 2026-09-22

### Added
- **The contrast checker `/ui-ux:theme` has always claimed now ships here.**
  `scripts/contrast.mjs` is a byte-identical twin of
  `plugins/craft-layer/template/craft-gates/contrast.mjs`, declared with the
  marketplace's twin marker and held in step by `pc_twin_files` (**gate** — it checks sameness, not
  correctness). craft-layer depends on ui-ux and not the reverse, so a bare `ui-ux`,
  `frontend-suite` or `workflow-suite` install reached NO contrast checker while this <!-- removed-ok -->
  command's description, the README and `shadcn-theming` all promised one. `/ui-ux:theme`
  step 5 now runs it on the accepted token set before offering the diff, and
  `/ui-ux:audit` runs it whenever a token source exists, folding each FAIL in as an
  SC 1.4.3 / 1.4.11 violation. It parses `oklch()` under `:root`/`.dark` only — a
  Tailwind v3 HSL-triplet or Bootstrap Sass target exits 2 and is reported as *not
  measured*, never as a pass.
- **First eval suite.** `evals/a11y-older-criteria` is a checkout form whose easy
  defects are already fixed, leaving SC 1.3.5 (`autocomplete` tokens) and SC 4.1.3 (a
  live region that must already be in the DOM before the message arrives) — the two
  criteria 0.25.0 added to `a11y-audit`, and the two a blind review omits.
  `evals/design-tokens-control` is the opposite kind of case, written down as such: a
  removal measurement with no headroom by design. Both are `runs: 5`; the README carries
  the paid invocation with `--ablation with-without`. Neither delta is measured.

### Fixed
- `hooks/palette-default.sh` validated its payload `cwd` with `-n` and then
  `mkdir -p "$cwd/.claude/ui-ux"`, which RECREATED a project directory the session had
  deleted, three levels deep. It now requires `-d` as well
  (`overseer/hooks/track-read.sh` is the shape it copies), with a fixture in
  `scripts/__tests__/palette-default.test.sh` that reproduces the resurrection on the
  old line and not on the new one.
- `hooks/preview-guard.sh` uses an absolute `#!/bin/bash` shebang. `env bash` itself
  exits 127 under a stripped PATH, which is precisely when a fail-open guard must still
  run; this hook can return a `permissionDecision`, so it is one of the two decision-capable
  hooks that carried the relative form. Its twin in taskmaster must match byte for byte.

### Changed
- `astryx-best-practices` carries a `Last verified` stamp with an
  `npm:@astryxdesign/core@0.6` tail, so `check-doc-staleness.sh --live` can see it at all
  — the skill's own frontmatter promises a pinned version and the plugin's corpus had no
  stamp to check. The minor, not the bare major, is the tail: on a 0.x package a minor is
  the breaking release. Paid for in bytes by dropping the **Beta APIs from memory**
  anti-pattern, which restated the Beta-discipline section above it verbatim; this
  plugin's on-invoke corpus had 63 B of headroom under `pc_plugin_corpus`'s 160,000 B cap
  before the stamp, and a stamp is not free. Recount, do not copy:
  `find plugins/ui-ux/skills -name '*.md' | xargs wc -c | tail -1`.
- `design-tokens`' display-tier paragraph, the scale-is-not-hierarchy rule, the
  motion-source line and the `type-system.md` pointer moved into `theming-system`, where
  they are stated as ROLE rules rather than scale steps. Nothing was deleted: the fold is
  what makes `evals/design-tokens-control` a decision rather than a loss — the skill is
  removed only if the measured delta is zero. The move is byte-neutral inside the plugin's
  corpus budget, paid for by trimming three restatements of neighbouring skills.

## 0.25.0 — 2026-09-22

### Added
- **`/ui-ux:audit` runs the project's own a11y and style tools before it judges.** New
  step 2 dispatches toolchain-experts' `ui-expert` — which runs `detect-analyzers.sh`,
  then stylelint/pa11y/axe/lighthouse-ci where the project configures them — and folds
  its findings in tagged `(tool)`, carrying its switched-off-rule list into the
  not-checkable-statically list. With that plugin absent, or no tool configured, the
  report says the tool pass was not run rather than letting silence read as a clean
  automated run. Until now `ui-expert` was dispatched by nothing: it exists to run
  those four tools and defers TO this command, and nothing reciprocated.
- **`a11y-audit` gains four older AA criteria** it was missing while covering all six
  new 2.2 ones: `autocomplete` tokens (SC 1.3.5), status messages via `role="status"` /
  `aria-live="polite"` (4.1.3), the dismissible/hoverable/persistent triad for content
  shown on hover or focus (1.4.13), and `lang` on `<html>` and on foreign-language
  passages (3.1.1, 3.1.2).
- **An RTL section in `tailwind-best-practices`** — the physical→logical utility map
  (`ml-`→`ms-`, `pl-`→`ps-`, `left-`→`start-`, `text-left`→`text-start`) and `dir` on
  `<html>`, plus the matching bullet in `component-libraries` §4. Nothing in this
  plugin mentioned a logical property before.
- **`/ui-ux:audit` declares `argument-hint`.** The README advertised `[files-or-diff]`
  and the slash menu showed nothing.

### Changed
- **`library-map.md`: Radix Themes, Park UI, Flowbite and a Svelte block.** A project
  importing `@radix-ui/themes` was answered by the headless Primitives row ("none —
  your CSS") when it has a full theme system (`<Theme accentColor grayColor radius
  scaling>`, `--accent-1..12`); it now has its own styled-table row and the Primitives
  row says which is which. Park UI (Ark UI + Panda, CLI copy-in) and Flowbite React
  (`createTheme`/`ThemeProvider`, Tailwind class strings, not CSS variables) added. A
  Svelte 5 block — Bits UI, shadcn-svelte, Melt UI's two packages, Skeleton — for an
  extension the router already routes. Re-stamped 2026-09-22 for those rows only; every
  other row still carries its 2026-09-02 reading and the stamp says so.
- **`/ui-ux:theme` and `shadcn-theming` drop a `.gitignore` holding `*` into
  `taskmaster-docs/mockups/`** when they create it. The preview page is scratch, and
  the only artifact that dropped that file was taskmaster's grill — which craft-suite <!-- removed-ok -->
  and frontend-suite do not ship. <!-- removed-ok -->
- **`design-tokens` points at the static type contract** (fluid `clamp()`,
  `text-wrap`, WOFF2 subsetting, metric-compatible fallbacks, the licence trap) at
  `plugins/craft-layer/skills/kinetic-typography/references/type-system.md` — until now
  reachable only through a skill whose description reads "use when animating type".
- **`lane.tsv`'s `a11y-audit` trigger names the nine file kinds the router routes**
  (tsx, jsx, vue, blade, svelte, astro, html, erb, twig), not four.

### Removed
- **Paid for every byte above in the same plugin.** ui-ux's on-invoke corpus had 216 B
  of headroom under the 160 KB per-plugin cap, so the additions above are net-zero:
  `component-libraries` lost its review checklist and its sibling-routing table (both
  restated `references/library-map.md`, which now carries them), `library-map` lost the
  Kibo UI and 21st.dev rows (their whole content was "a registry you treat as copy-in",
  which the section heading states) and the Vue/Svelte `Model` column (the theme-channel
  column already separates headless from styled), `a11y-audit` folded its worked example
  into one Semantics bullet, and `design-tokens` merged three anti-patterns that restated
  a rule from the same file. Corpus after: 159,937 B — 63 B of headroom, so the next
  addition to this plugin needs its own cut.

## 0.24.4 — 2026-09-22

### Changed
- `astryx-best-practices` refreshed from 0.5 to 0.6.2 against the live docs: `adaptations`
  and the full `defineTheme()` key set, data attributes preferred over bare classes (removal
  window 0.7.0), `astryx upgrade --apply`, 47 templates, the new CLI verbs, StyleX peer and
  the swizzle compile requirement, English as the only shipped locale. Net-negative in
  bytes: the plugin's on-invoke corpus sits 216 B under the 160 KB cap, so the digest lost
  its per-category name lists (the CLI prints them) to fit.

## 0.24.3 — 2026-09-22

### Fixed
- `references/mui.md`'s `Last verified` stamp put the npm tail before a parenthetical, so
  `check-doc-staleness.sh` reported it malformed on every run and `--live` never saw
  MUI. Tail moved last; the regex the same 2026-09-09 commit added now parses it.

## 0.24.2

### Fixed
- README promised `CC_REMIND=off` silences "every advisory in this marketplace"; it silences every reminder hook, and task-runner's scope tripwire is an advisory that deliberately reads no switch. Reworded to the promise that is true.

## 0.24.1

### Changed
- **`tailwind-best-practices` is now the v3/v4 inversion skill it should always have
  been.** Its body was a style-rule catalogue — class ordering, `@apply` vs components,
  mobile-first, `dark:`, `@layer components` — the shape `rationale/measured-zero-shapes.md`
  §3 measured at 0 or worse for the four ui-ux style-rule skills it got removed (named
  there, not here), and that this skill was never tested against. Replaced with
  the facts a v3-shaped memory gets WRONG on a v4 project, each re-read from
  tailwindcss.com on 2026-09-15 rather than recalled: `@import "tailwindcss"` for the
  `@tailwind` directives; the config file no longer auto-detected (`@config` opts back
  in), so `theme.extend`, `darkMode: 'class'`, `content:`, `safelist`, `corePlugins` and
  `separator` advice lands nowhere; `@custom-variant dark (&:where(.dark, .dark *))`;
  `@source` / `@source inline()`; `@tailwindcss/postcss` and `@tailwindcss/vite`;
  `@apply` in a `<style>` block or CSS module silently producing nothing without
  `@reference`; and the quiet one — `shadow-sm`, `rounded`, `blur`, `drop-shadow`,
  `backdrop-blur` and `ring` all renamed a step, so a v3 class string still compiles and
  renders a DIFFERENT value. The description now carries `tailwind.config.js`, `@theme`,
  `@custom-variant`, `@source` and the renamed utilities as trigger vocabulary; it used
  to say only "utility ordering, components vs @apply, responsive/dark variants, config
  tokens", which matched no phrasing a v4 problem is reported in. Body: 109 → 96 lines.
- **`/ui-ux:theme` and `shadcn-theming` now say Astryx.** Both handle it as a target
  with a structurally different write (`defineTheme()` tuples, not CSS variables) and
  neither description named it, so an Astryx project asking for a theme matched nothing.
  The README's two stack lists were at five targets for the same reason.
- **Descriptions cut where they recapped work instead of naming a trigger**
  (`component-libraries`, `astryx-`, `mui-best-practices`) — the always-on channel pays
  for every one, and the dispatcher only ever matches the trigger half. Net effect of
  every description change in this release: +3 chars.

### Fixed
- **`palette-default`'s header claimed "ui-ux ships in 10 bundles to craft-layer's 4".**
  The marketplace has four bundles in total, so the number was never reachable; the true
  counts are three and one. Replaced with the asymmetry that cannot drift — craft-layer
  DEPENDS on ui-ux — plus the recount command. The same sentence was in this file's
  0.22.x entry and is corrected there too.
- **Two `theming-system` references cited `shadcn-theming` by LINE RANGE, and all four
  citations were wrong** (`:74-82` for a section that starts at 80; `:24-25` and
  `:25-26`, in the same file, for one bullet at 26). They now cite the section and token
  row by name, which cannot go stale when the file above them grows.
- **`shadcn-best-practices` named Base UI the default base, then called the CLI's
  per-component dependency "its Radix dependency" 38 lines later.** The install rule is
  now base-agnostic.
- **The body measure had two different bounds in one plugin** — `design-tokens` said
  60–75 characters, `ui-ux-engineer`'s checklist said 45–75. `design-tokens` is now the
  single source at 45–75 and the agent cites it.
- **The `component-libraries` lane row triggered on React only** while the skill, its
  description and its `library-map.md` all cover Vue.
- **The test-case count in this file said 10; the harness has 11.**

### Removed
- Restated blocks, for corpus headroom against the 160,000 B per-plugin ratchet:
  `design-tokens`' "Reviewing a token system" checklist (a third statement of rules its
  scales section and anti-patterns already carry), and the restated halves of
  `shadcn-best-practices`' and `a11y-audit`' anti-pattern lists. ui-ux' on-invoke prose
  corpus: 159,890 → 159,816 B, so this release adds the Tailwind v4 content and still
  leaves more headroom than it started with.

## 0.23.1

### Fixed
- **`preview-guard` now has an off-switch**, `CC_PREVIEW_GUARD=off` — it previously had none, and with taskmaster also installed it asks twice on a strong signal.
- **The twin is now gated.** This file and taskmaster's copy are one guard shipped twice, and their correctness as a pair depends on byte-identity (both hash the same session id to the same marker, which is what leaves exactly one asker). A new `pc_twin_files` check fails the build if they drift.

## 0.23.0

### Changed
- **Registry lookups route to the registries' own MCP servers.** The stack skills used
  to name design-studio's bundled `registry-source` server; that plugin is gone, so <!-- removed-ok -->
  `shadcn-best-practices`, `component-libraries`, `reui`, `aceternity` and `/ui-ux:build`
  now name shadcn's own server (`npx shadcn@latest mcp init`), ReUI's hosted
  `mcp.reui.io` with its `claude mcp add` line, and Aceternity's raw
  `registry.json` — it publishes no server. The rule is unchanged and is the point:
  component APIs come from a registry, never from memory. What a user loses is one
  install delivering the servers; what they gain is a server its own maintainers ship.
  <!-- removed-ok -->
- **The real-component preview landed in taskmaster, not here.** design-studio's <!-- removed-ok -->
  `real-preview` was headed for this plugin; ui-ux's on-invoke prose corpus measured <!-- removed-ok -->
  159,517 B against a 160,000 B ratchet, so absorbing a 17 KB skill would have meant
  cutting 17 KB of skills people use to fund one measured at a single invocation.
  It is now the real-component rung of `taskmaster:visual-decisions`, the skill that
  already owns the mockup fidelity ladder. What a ui-ux-only install loses: the
  escalation above a shell mockup. `/ui-ux:build` names where it went.
- **The two hooks are tiered apart in the README.** It said "Both advisory";
  `preview-guard` returns `permissionDecision: "ask"`, which stops the tool call until
  a human answers — this repo's own vocabulary calls that a gate with a human in it.
  `palette-default` is the advisory one. Neither script changed; the sentence
  describing them did.

## 0.22.3

### Changed
- **`.claude/ui-ux/` ignores itself.** The directory now writes a self-ignoring `.gitignore` (`*`) the first time a hook creates it. Plugin state under the user's `.claude/` showed up as untracked in `git status` in every repo without a hand-written ignore line — observed live, and named by overseer's acceptance protocol as "other plugins' scratch" — one `git add -A` away from being committed. One harness assertion per plugin. (`hooks/palette-default.sh`.)

## 0.22.2

### Changed
- Every hand-off to the real-component preview and the registry MCP names
  `design-studio` — theme-design and design-lab were merged into it (2026-09-14 <!-- removed-ok -->
  consolidation plan). the real-component rung of `taskmaster:visual-decisions`, `/design-studio:init`; the <!-- removed-ok -->
  registry tools are unchanged. No behaviour change.

## 0.22.1

### Removed
- `/ui-ux:review`. The code-review fan-in already loads the matching ui-ux stack skill <!-- removed-ok -->
  and `a11y-audit` for any diff touching markup or utility classes, so the entry was a
  second name for the same pass (2026-09-14 consolidation plan). `ui-ux-reviewer`,
  `/ui-ux:audit`, `/ui-ux:build` and `/ui-ux:theme` are unchanged; `/ui-ux:build` now
  offers `/code-review:review` as its post-build step.

## 0.21.0

### Changed
- **`astryx-best-practices` rewritten against Astryx 0.5.4** (was a 0.3-era digest,
  last verified 2026-07-22). What changed upstream and now in the skill: the install
  set is four packages (`core`, `@stylexjs/stylex`, a `theme-<name>` package, `cli`),
  React 19+ is the peer range, three global CSS imports and a documented `@layer`
  order are mandatory, themes are `<Theme theme mode>` + `defineTheme()` with
  light/dark token tuples (no `dark` class), overrides go `xstyle` → Tailwind bridge
  → `className`/`style` → stable classes, `astryx swizzle` is the sanctioned eject,
  the Data Input category is now Form Controls, 40 CLI-installed page templates
  exist, and the agent surface is the CLI's `--json`/`--dense`/`manifest`, the
  generated `AGENTS.md`/`.claude/CLAUDE.md`, and a hosted MCP server.
  `references/astryx.md` carries the package/CSS/CLI/theme/template inventory
  (last verified 2026-09-09, stamped `npm:@astryxdesign/core@0.5` so
  `check-doc-staleness.sh --live` flags the next 0.x minor).
- `lane.tsv` declares `astryx-best-practices` (build, `astryx-idioms`), the same
  standing `mui-best-practices` already had.
- `/ui-ux:theme`, `shadcn-theming` and its `token-vocabularies.md` detect an Astryx
  project and route the theme WRITE to the `defineTheme()` file instead of
  `globals.css`; the colour preview is unchanged.
- `component-libraries/references/library-map.md` Astryx row names the theme
  channel and React 19 requirement correctly.

## 0.20.3

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.20.2

### Changed
- `lane.tsv` rows for this plugin's chassis-generated artifacts are now rendered by
  `scripts/generate.sh` from `lane` keys on its `.chassis.json` objects (a
  `# generated:start` … `# generated:end` block) instead of being typed by hand —
  same territory, trigger and yields_to; `generate.sh --check` fails if the two drift.
  No behaviour change for a user of the plugin.

## 0.20.1

### Changed
- `component-libraries` is framework-agnostic in name as well as rule: description
  and intro say React or Vue, and `references/library-map.md` gains a Vue 3 section
  (Reka UI, shadcn-vue, Headless UI and Ark UI Vue builds, PrimeVue, Vuetify, Element
  Plus, Naive UI, Quasar, Nuxt UI) plus the Inertia adapters as a non-library row.

## 0.20.0

### Added
- **`mui-best-practices`** — Material UI (`@mui/material`, `@mui/x-*`): lockfile-first
  version discipline (v7 and v9 removed APIs a v5 memory still recites; v8 was
  skipped), one-level imports, `createTheme` with `cssVariables`/`colorSchemes`,
  `theme.vars` + `applyStyles` over `palette.mode` branches, `useColorScheme` and
  `InitColorSchemeScript`, `slotProps` over class-selector reach-ins, Emotion default
  vs alpha Pigment CSS, Base UI as the headless sibling. `references/mui.md` carries
  the package family, theme API and per-major removals (last verified 2026-09-02).
- **`component-libraries`** — the library-agnostic floor for any React component
  library without a sibling skill: detect from the manifest and build in what the
  project has, copy-in vs npm-dependency ownership rules, tokens through the
  library's own theme channel, keep the a11y contract of headless primitives,
  composition over wrapper prop explosion, docs/registry/MCP over memory, and a
  routing table to the sibling skills. `references/library-map.md` maps Base UI,
  Radix, React Aria, Ark UI, Headless UI, Ariakit, Mantine, Chakra, Ant Design,
  HeroUI, Reshaped, Untitled UI, Kibo, daisyUI and more to signal, theme channel
  and docs URL, and records shadcn/ui's July 2026 Base UI default.

### Changed
- `/ui-ux:review` and `/ui-ux:build` detect MUI and route any other library to
  `component-libraries`; the review docs list gains https://mui.com/material-ui/.
- `ui-ux-engineer` / `ui-ux-reviewer` name the two new skills in their stack
  detection; `lane.tsv` declares both skills.

## 0.19.5

### Changed
- `/ui-ux:build` routes an undecided visual choice to `/design-lab:preview` only; <!-- removed-ok -->
  `/design-lab:stage` (the shadcn-only sandbox) was removed from design-lab 0.2.0
  because the UI layer is library-agnostic — shadcn, a registry, MUI, Astryx or
  vanilla Tailwind — and a sandbox that ships one library decides nothing about
  a project using another.

## 0.19.4

### Changed
- **Worker agents default to no comment.** The "Code shape" section no longer says
  "match the surrounding file's comment density". The default is no comment; a comment
  is one line for a fact the code cannot show, a docblock that repeats the signature is
  deleted, and only a house style stated in the project's CLAUDE.md overrides it. The
  matching hooks (deny lanes and the 0.4:1 ceiling) ship in code-review.

## 0.19.3

### Changed
- Registry and preview hand-offs name design-lab (`/design-lab:preview`, `/design-lab:stage`, <!-- removed-ok -->
  its `registry-source` MCP); design-preview, shadcn-studio and registry-source merged <!-- removed-ok -->
  into it on 2026-09-02.

## 0.19.2

### Changed
- `motion-best-practices` points Three.js work at craft-layer's `threejs-best-practices`;
  the threejs plugin merged into craft-layer on 2026-09-02. <!-- removed-ok -->

## 0.19.0

### Added
- **a11y merged in.** `/ui-ux:audit` (was `/a11y:audit`), the `a11y-audit` skill, and <!-- removed-ok -->
  the `a11y-engineer` worker ship here; `/ui-ux:review` keeps deferring the deep WCAG
  pass to the audit command, now one plugin over. Nothing in the audit's checklist or
  report format changed.

## 0.18.6

### Changed
- **Meta-prose compressed to a one-line standing tag.** Sections narrating this
  skill's relationship to its siblings — boundary tours, "what this is NOT" lists,
  and in places the repository's own drift history — are replaced by a `Standing:`
  line on the rule they qualify. No actionable rule changed, and every named
  cross-skill reference was preserved: those names are what make the skills they
  point at reachable, and a re-scan confirmed none was orphaned.

## 0.18.5

### Fixed
- **"Shipping any motion with no `prefers-reduced-motion` path" is back in
  `motion-best-practices` § Common mistakes**, deleted at `dfe8fcf`. The skill opens
  by arguing this is a hard accessibility rule because vestibular disorders make
  large motion physically harmful, and Common mistakes is the list a reviewer scans
  against a diff — the rule the skill opens with was absent from it. Six craft-layer
  skills cite this file as the owner of the reduced-motion mechanism.
- **Two double-loaded bullets split**: permanent `will-change` vs autoplaying loops,
  and View Transitions feature detection vs the GSAP Club-licence correction (free
  since 3.13). The licence item is a fact correction about the world, invisible
  appended to an unrelated bullet.
- **"(method names, options, version numbers)" restored** to the definition of a
  version-sensitive literal — the test deciding when the model must fetch live.

## 0.18.4

### Changed
- **Every hook entry now declares a `timeout`.** `palette-default.sh` 5s, `preview-guard.sh` 10s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.18.3

### Added
- **`/ui-ux:build` offers its reviewer twin** after returning changed files —
  "Run /ui-ux:review on the result now (Recommended)" / "Skip". A standalone
  build previously shipped self-graded even though the reviewer existed.

### Fixed
- **`shadcn-theming`'s "contrast gates are hard" claim names its standing**:
  agent-graded on the theme path — no script computes ratios there; the only
  mechanical checker is craft-layer's `contrast.mjs` under `/craft-layer:audit`.
- **Ghost-skill pointers removed** (css-grid/flexbox/css3 — removed 2026-08-20,
  still named by the generated engineer's procedure and astryx's defer rule);
  plain CSS is stated as baseline. astryx and shadcn skills no longer route to
  the removed react plugin's skills. <!-- removed-ok -->

## 0.18.1

### Fixed
- **`theming-system`'s opening sentence ended mid-clause** — "…or ship a theme.
  Those" followed by a blank line. Inherited from craft-layer's 2026-07-27 prose
  strip when the skill moved here, and shipped on every load since.
- **`hooks/palette-default.sh` recorded the wrong reach for the gate it stands in
  for.** It said `divergence.mjs` is "invoked only by `/craft-layer:craft` step 7
  and `/craft-layer:audit` step 4" — one call site described as two. The hook's
  own argument for existing is unchanged and still holds.

## 0.18.0

### Added
- **`hooks/palette-default.sh`** — a `PostToolUse` advisory that names the
  indigo/violet/purple category default when it reaches a UI file through Tailwind
  class strings (`bg-indigo-600`, `from-violet-500`) or a literal default swatch
  (`#6366f1`). One nudge per session, never per file.

  **Standing: advisory. It cannot block and will not.** A violet brand is a
  legitimate answer, and the only thing separating "chose it" from "reached for the
  default" is intent, which no script reads. craft-layer's stricter equivalent
  (`utility-palette`) can demand a written waiver because a craft run has a
  contract to record one in; a bare edit has nowhere to record consent, so blocking
  here would punish the legitimate case with no way to say so.

  **Why it exists:** craft-layer's gate runs only inside `/craft-layer:craft` step 7
  and `/craft-layer:audit` step 4. A plain "build me an app" turn runs neither. In a
  measured control/treatment run on 2026-08-17, a Laravel build shipped **23 indigo
  utilities across 5 Blade views** with every gate in this marketplace green,
  because none of them was on that path. craft-layer DEPENDS on ui-ux, so every
  craft-layer install already carries this hook while the reverse does not hold, and
  ui-ux additionally ships in bundles craft-layer is absent from — the reach half of a
  rule craft-layer owns the depth of. (This paragraph named "10 bundles to
  craft-layer's 4" until 2026-09-15; the marketplace has four bundles in total, so the
  number was never reachable. Recount, do not quote:
  `grep -l '"ui-ux"' plugins/*/.claude-plugin/plugin.json | grep -v '/ui-ux/'`.)

  Silence with `CC_PALETTE=off`, or `CC_REMIND=off` for every advisory nudge here.

  Known gaps, stated in the hook header: it counts a hue, never a composition
  (three equal cards, a ribbon on the middle one, a centred hero are the rest of
  the fingerprint and go undetected); it reads literal class strings only, so a
  palette behind `cn(...)` or a component prop is invisible; the hex list is the
  default swatches **by value**, because reading hue from hex is wrong at this band
  — sRGB puts `#6366f1` at 238.7°, far below the 275–315° those same swatches
  occupy in oklch; and its token cost is unmetered, because `context-budget.sh`
  probes the dynamic channel with a synthetic `Edit` that is not a UI file.

- **`scripts/__tests__/palette-default.test.sh`** — 11 cases. The first is the
  observed Blade regression verbatim: if it stops firing, the hook has lost the
  only failure it is known to catch. Four are silence cases, including hues just
  outside the band (`blue-500`, `fuchsia-500`) — without those the family list
  would be taste rather than a derivation from craft-layer's 275–315° band.
