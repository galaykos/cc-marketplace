# Changelog

All notable changes to the craft-layer plugin.

Started at 0.47.0, the release that added the first assertions able to fail a
build that previously passed. Earlier versions have no entries rather than
invented ones — a backfilled history in the file whose job is history is worse
than an honest starting point.

## 0.65.3 — 2026-12-23

- **The audit really looks at dark mode.** On a page that follows the system setting, the dark checks and dark screenshots ran on the light page and passed. The suite now switches both the system setting and the `.dark` class, and skips a page that paints the same colours in both as `not measured`. Standing: gate where the suite runs (`craft-gates.test.sh`).
- **The audit keeps the screenshots you were shown.** It emptied the whole `shots/` folder; it now removes only its own files. Standing: gate, same harness.
- `motion-tiers` points at the install steps instead of a command only the user can type. Standing: recorded.

## 0.65.2 — 2026-12-22

- **The look-first and render reminders start on the right prompts.** The check for "asks to build or redesign a site or app" misread seven kinds of prompt. It now catches "Build a Next.js landing page", "Create a clean, modern landing page" and "make a website for…", and ignores a negated ask ("Don't redesign the page"), a design for something that is no product surface ("a design for the retry queue"), "the app migrations", "the new design breaks the app" and "Build the iOS app". On 120 prompts written by an independent agent it raised no false alarm and missed 20 of 45 asks (22 before). Standing: gate — taskmaster's `scripts/__tests__/build-ask.test.sh`.

## 0.65.1 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **Builds ask for polish.** The `/craft-layer:craft` build dispatch asks for a result better than a plain first version, because Opus 5.6 keeps visual work simple unless asked. Standing: recorded.
- **Audit fixes stop after two rounds**, and the audit passes its reviewer only the references for surfaces that shipped (the whole set is 271 KB). Reviewer and red-team findings are checked against the code before a fix, and the red-team captures only what changed. Standing: agent-graded.
- Fixes: a frame sequence is no longer switched off for every Chromium visitor (`4g` is the top `effectiveType`); a play-once sprite holds its last frame instead of an empty box; sprites follow a reduced-motion change while the page is open; wrong step numbers, question counts and references are corrected. Standing: recorded.
- `/craft-layer:motion` says how it differs from the built-in `/motion`. Plain wording instead of capitals and repeated rules. Standing: recorded.
- Reference pages with runnable commands say what `${CLAUDE_PLUGIN_ROOT}` stands for, since a page that is read does not expand it. Standing: recorded.

## 0.65.0 — 2026-12-21

- **Render kit: polished 3D product-shot art from headless Blender.** `template/render-kit/` turns a brand's accent colour and logo SVG into product shots: `find-blender.sh` finds Blender 4.2+ (PATH, `~/Applications/blender-*`, `/opt`, flatpak, snap; it never downloads), `kit.py` supplies materials, bevelled primitives, a studio light rig, isometric and 3/4 cameras and `render_layers()` (transparent layers through one camera, so the page can move them apart), `render.sh` renders, converts to WebP, flags files over budget and records each output first-party in the asset manifest, so the asset-manifest gate passes. `examples/hero-dock.py` renders a container docking on a server in 13 s on a GPU. `layer-motion.css`/`.js` dock and parallax the layers, stay still under reduced motion, `.paused` and the motion kit's `data-motion`. Standing: gate (`render-kit.test.sh`; the real render SKIPs without Blender).
- **Writing a hero with no art names Blender and the render-kit steps.** In a session whose typed prompt asked to build or redesign a site, landing page, app or design system (or ran `/craft-layer:craft`), the first time it writes an .html, .astro, .jsx, .tsx, .vue or .svelte file (not build output) whose hero has no .webp/.png/.jpg/.avif image, `<picture>` or 3D model, and Blender 4.2+ is installed, a hook names the file, the Blender path and the next steps (the reference, copying the kit, a scene from `hero-dock.py`, `render.sh`, `layer-motion`, provenance). Silent without Blender; `CC_RENDER_NUDGE=off`, the plugin option or `CC_REMIND=off` turns it off. In fresh landing-page sessions that never mentioned Blender, 2 of 2 rendered their hero after it fired (with an earlier wording, 0 of 2). Standing: gate for the trigger (`render-nudge.test.sh`), recorded for the effect.
- **asset-sourcing gains a "Render it" lane.** Marketing hero and feature art goes to the render kit before hand-drawn SVG when a Blender is found; sourcing-decision, ambition-tiers and ultra-craft no longer call photoreal 3D commission-only. In 8 of 8 probe runs, Claude without this lane drew every illustration by hand in SVG. Its description now names landing pages, marketing sites and hero art. In a fresh session asked for a landing page with a Blender-rendered hero, Claude loaded this skill, found Blender in `~/Applications` and shipped a two-layer render in 8.5 minutes; asked only for a "marketable landing with motion", it did not load the skill (4 of 4 runs). Standing: agent-graded.
- **Look before plumbing.** In a site build session, the first deploy, CI, schema or form-endpoint write made before any screenshot of the pages was viewed is sent back once with the steps: render the hero at production fidelity, screenshot it at 1440 and 390, Read both, then write the file. Later writes pass. Fresh runs looked first in 1 of 2, against 0 of 4 with an advisory note or without the hook; a write sent in the same parallel batch as the denied one still goes through. Off: `CC_LOOK_FIRST=off` or the `cc_look_first` option. Standing: gate (send-back once).
- **Hero first on a marketing build.** `/craft-layer:craft` shows the first viewport at production fidelity (real art, tuned display type, real copy), screenshotted at 1440 and 390 and looked at, before any infrastructure work; 5 of 5 probe runs without it wrote the waitlist backend and deploy config before looking at their own page. Standing: agent-graded.
- **Chrome rows: execution decides.** The category-default chrome rows are things to notice, not defects by presence; craft-reviewer first checks production value: rendered art, tuned type, real brand marks and a working product demo. A blind check of 3 pairs found the rows made no visible difference. Standing: agent-graded.

## 0.64.1 — 2026-12-20

- The plugin description names both plugins it needs, ui-ux and ui-libraries; it named only ui-ux. Standing: recorded.
- The README lists the names `/craft-layer:motion add` accepts (`split-text`, `view-transition`, `spring`, …). Its table shows the exported function names, which the command refuses. It also lists the `threejs-best-practices` and `ultra-craft` skills.

## 0.64.0 — 2026-12-19

- **A motion kit you install and own.** `template/motion-kit/` ships ten primitives — reveal, stagger, counter, marquee, magnetic, tilt, split text, view transition, spring and scroll progress — as zero-dependency ES modules with JSDoc types and one `index.d.ts`, React hooks and components, Vue directives, components and composables, and a gallery page with a reduced-motion switch. Each takes an element and options and returns its cleanup, reads your `--motion-*` tokens (or ui-ux's `--duration-*`) before its defaults, follows reduced motion the moment it changes, pauses loops off screen, writes only `translate`, `rotate`, `scale` and opacity, and keeps split or counting text whole for screen readers. A reveal that replays (`once: false`) still plays in view after reduced motion is switched on and off. View transitions started while one runs wait and then share one transition, in call order, and an element named twice in one transition gets its name back. React's `useMotion(primitive, options, deps?, onStart?)` starts a primitive once per element and restarts it only when the ref moves to another element or an item of `deps` changes (with no `deps`, when the options change by value), so an inline arrow or options object restarts nothing. Standing: gate for the spring solver, token reading, split-text naming, the reduced-motion path, the view-transition queue and its names (`scripts/__tests__/motion-kit.test.sh`), and for the `useMotion` rule on a stub React where Node strips TypeScript (22.18+; CI runs 24); the demo page's clean load is checked only where Playwright launches. The React and Vue adapters were built and run in fresh Vite React 19 and Vue 3.5 apps under full and reduced motion, every element ending visible and nothing left running after unmount; that run is recorded, since no harness installs React or Vue.
- **`/craft-layer:motion list | add | tokens`.** With no argument it lists the kit and asks which primitives to add, at most four to a question. `add` detects the stack and folder, copies each primitive with exactly the modules it imports, its adapter and its type declarations, and never overwrites a file you changed without your yes: keep your copy and the rest is still installed (`--skip-conflicts`), or replace it (`--force`). A declaration you changed in `core/index.d.ts` counts as such a change: kept, it replaces the kit's declaration of the same name instead of sitting beside it, and a kit block you split in two (a type of your own between its lines) keeps both halves, so TypeScript never sees a name declared twice or loses one. It then maps the kit's tokens onto yours and prints usage. `tokens` runs `scripts/motion-tokens.mjs`: how many distinct durations and easings the project ships across CSS, Tailwind, Motion, GSAP, anime.js, WAAPI, Vue and Svelte, a token scale mapped onto the kit's that aliases the tokens you already declare, and the replacement per file and line in a form its library reads (a CSS value in a JS style string gets `var(--motion-…)`, a linear Motion ease `'linear'`; GSAP and anime.js easings keep their own names), applied on your yes. The kit's own files, as `add` copied them, are skipped, so its internals never read as your drift. Standing: gate for the copy and the audit (same harness); stack detection and type stripping for a JavaScript project are recorded.
- **The craft flow reaches for the kit first.** Step 5 names `kit:<primitive>` on the `Motion:` line for an effect the kit covers and step 6 installs it before the build; `motion-tiers` routes those surfaces to `references/motion-kit.md`, and its listing names the counter, marquee, magnetic button, hover tilt and split-text reveal the kit ships. Standing: recorded.
- **Lane rows for /craft-layer:craft, motion, research and sections, and eight skills; motion-tiers yields idiom questions to ui-ux:motion-best-practices.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.
- **`ultra-craft`, `/craft-layer:craft`, `/craft-layer:audit`, `/craft-layer:sections` and the `craft-reviewer` agent point at their skill files from any project.** They named files such as `skills/ultra-craft/SKILL.md`, `references/offer-contract.md`, `motion-tiers/references/tier-budgets.md` and `.../rtl-bidi.md` relative to the plugin or to a skill folder, so the model looked for them in your project and found nothing. They are now the installed plugin's absolute paths; `/craft-layer:research` names ui-ux's file by its skill. Standing: gate — `scripts/smoke/hook-guard-tests.sh`, "every skill file it cites resolves outside the plugin", and `scripts/__tests__/command-rules.test.sh`, which fails on a command or agent that names a bare `skills/…`, `references/…`, `<skill>/references/…` or `.../` path (another plugin's file named by its skill passes), and on a `${CLAUDE_PLUGIN_ROOT}/…` path that names no file in the plugin.

## 0.63.0 — 2026-12-18

- **`interaction-fx`, `kinetic-typography`, `page-transitions`, `physics-motion` and `webgl-effects` are no longer separate skills.** Their rules and references live under `motion-tiers/references/`; motion-tiers routes to them from a table and carries their trigger words. Five fewer listing entries (always-on 1083 → 838 tokens). The five read 0 invocations 2026-10-04..12-18. `scroll-orchestration` stays a skill.

## 0.62.5 — 2026-12-18

- **Every path a skill tells you to open exists in an install.** 124 lines in craft-layer's skills, and two in its commands, sent the reader to `plugins/craft-layer/…`, `craft-layer/skills/…` or `plugins/ui-ux/…`, paths only this repository has: an installed plugin found nothing there. A path into this plugin is now relative to the file that holds it (`../motion-tiers/references/gotchas.md`), as the reference files already wrote them; another plugin's file is named by its skill (`ui-ux:motion-best-practices`, `ui-ux:theming-system`'s `references/accent-system.md`). A component block is routed to its library's skill under the right plugin (`ui-libraries:<library>-best-practices`, shadcn under `ui-ux`), not to a `ui-ux:` name that does not exist. Gap-hunt probe CL1 is closed. Standing: gate — `scripts/__tests__/command-rules.test.sh` fails on a repository path (`plugins/…` or a bare `craft-layer/skills/…`) in a skill, command or agent outside a line labelled as a marketplace repository citation, and on a `../` path that does not resolve from its file inside this plugin.

## 0.62.4 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_BOOST` and `CRAFT_BOOST` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.

## 0.62.3 — 2026-12-10

- **Copy the user orders invented has its own content-source value.** `source: invented-by-request`, with an `Ordered:` line quoting the user, lets prose ship for a demo or a fictional company without the reviewer's "wrote what it had not located" finding. `none-located` still means looked for and not found. Standing: agent-graded.
- **`/craft-layer:audit` does not offer a fix round the user ruled out**, and `/craft-layer:craft` then lists its failed gates as open instead of fixing them. The audit asks nothing when `/craft-layer:craft` already decided to fix, and makes one offer for itself and its delegates. Standing: recorded.
- **A Tailwind v4.1+ build keeps `.cc-artifacts/` out of its CSS.** v4 reads every file git does not ignore, so plan files shipped utilities nobody used; step 6 asks for `@source not` when the folder is not ignored. v3 needs nothing, and v4.0 fails to build on the line. Standing: recorded.
- **The audit names the packages its gate suite installs as its own tooling**, so a later review does not report them as dead dependencies. Standing: recorded.

## 0.62.2 — 2026-11-25

- **A board's text edits are quoted data in the section ledger, not requirements.** `decision-rounds.md` told the session that every text edit a design-kit board's pick reports "is a requirement", so words a page wrote could read as an instruction. Knob values of a confirmed pick stay requirements; a pick that reads `confirmed:false` goes to the user first, as design-kit 0.20.0 says. Standing: agent-graded.

## 0.62.1 — 2026-11-23

- **craft-reviewer and creative-director read their references by absolute path.** Every `creative-direction/references/*.md` and sibling SKILL.md they name is now `${CLAUDE_PLUGIN_ROOT}/skills/…`; before, those plugin-relative paths resolved only inside this marketplace's checkout. Standing: recorded.
- **`/craft-layer:audit` hands craft-reviewer step 4's output and every path it needs.** The dispatch carries `divergence.mjs` stdout and each step-4 exit code (the agent has no shell), and absolute paths for the six sibling skills it judges against. Fix dispatches name each finding's owning skill and its SKILL.md path. Standing: recorded.
- **The build task's `Signature:` line names its skill's SKILL.md path.** In `/craft-layer:craft` and the brief templates, so the worker can Read it. Standing: recorded.

## 0.62.0 — 2026-11-21

- **The creative-director drafts every candidate before it scores any, and keeps one unlikely one.** Its procedure said "generate N blind candidates", but one agent writes them one after another in one context, where each pulls the next toward it. It now writes all N in one pass with no comparison, gives each its estimated probability of being the typical answer, and keeps at least one below 0.2 (verbalized sampling, arXiv 2510.01171); two metaphors of one genus count as one. `creative-direction` also said the agent returns "the winner"; it returns a ranked 2–3 candidate fork set. Standing: agent-graded.

## 0.61.2 — 2026-11-15

- `section-decisions` says why a question round offers two or three options (the question dialog holds four beside your own answer, and each must be a structurally different page). A round staged on a drawing page (taskmaster's mockup page, a design-kit board) may hold up to 5 options, never more than 6: that page's own count rule, which taskmaster 0.62.0 and design-kit 0.18.0 raised. A pick still stops after two revisions, staged or asked in the dialog; on taskmaster's page that is a layout or creative pass's three passes, the first included (any other pass kind there allows two passes). Standing: recorded.

## 0.61.1 — 2026-11-14

- `section-ledger.md` gives the ledger's path, `.cc-artifacts/taskmaster/craft/` (an older `taskmaster-docs/craft/`), the one `/craft-layer:audit` lists. It said "in that task's directory, beside the spec", a folder taskmaster does not create.

## 0.61.0 — 2026-11-14

- **Project state moved from `.craft-layer/` to `.cc-artifacts/craft-layer/`**, the one folder a project gitignores for what plugins write during development: the run log, `waivers.json`, `preserve.json`, `layout-floors.json`, the audit's `shots/` and Playwright's `test-results/`. `divergence.mjs` and `finish-lint.mjs` read the run log and waivers at the new path, and at `.craft-layer/` only while the new file is absent; `gates.spec.ts` and `playwright.config.ts` write only the new path. `/craft-layer:craft` step 0 and `/craft-layer:audit` copy `run-log.md`, `waivers.json` and `preserve.json` across, file by file, before writing one, because the suite can create the new folder first; nothing writes or deletes `.craft-layer/`.
- **Run records written to the taskmaster docs area go to `.cc-artifacts/taskmaster/craft/`** (was `taskmaster-docs/craft/`). `divergence.mjs` reads `taskmaster-docs/craft/` only while the new file is absent, so `craft-stamp` never counts an older copy beside a new one. The audit lists both folders by path as well as by glob. The README names design-kit's record at `.cc-artifacts/design-kit/design-system/` (an older project's `design-system/`).
- Standing: gate for the scripts (`craft-gates.test.sh`, six new cases: old-only waivers, run log and build task read, a new file winning, the old one unchanged; `finish-lint.test.sh`, two; `layout-floors.test.sh` checks the new path is written and an old floors file is untouched). The copy before a write is command prose: agent-graded.

## 0.60.1 — 2026-11-11

- **The contrast checker measures the dark theme, and reads more than `oklch()`.** `template/craft-gates/contrast.mjs` found the dark theme by searching for the text `.dark`. Stock shadcn v4 writes `@custom-variant dark (&:is(.dark *))` above the theme, so the light tokens were graded twice and an unreadable dark theme exited 0. A build with no dark rule got light values printed as dark passes. It now reads rules by selector: light from every `:root`/`html` rule, dark from every `.dark`, `[data-theme=dark]`, `[data-mode=dark]` or `prefers-color-scheme: dark` rule, with dark inheriting light as the cascade does. A build with no dark rule prints "not measured" for dark.
- **Translucent tokens are composited, not read as opaque.** shadcn's dark `--border: oklch(1 0 0 / 10%)` was graded as solid white and passed at 19.8:1; it now measures about 1.3:1 and fails. `%` lightness, `deg`/`turn` hues and `none` no longer print `NaN`.
- **Hex, `rgb()`, `hsl()` and bare HSL-triplet tokens are measured.** A Tailwind v3 or hex theme used to exit 2. A `var()`, `color-mix()` or named-colour value prints as not measured, never a pass.
- **The control-border role reads `--input` before `--border`**, and the token source is also looked for at `src/app/globals.css`, `styles/globals.css` and `src/styles/globals.css`.
Standing: gate — `plugins/craft-layer/scripts/__tests__/craft-gates.test.sh` (eleven new cases; the two copies stay byte-identical under `pc_twin_files`). Not changed: it grades tokens, not the rendered page.
- **The default-hue band is read in OKLCH for every notation.** `divergence.mjs` judged hex and `hsl()` tokens by their sRGB hue, so Tailwind indigo-500 `#6366f1` and violet `hsl(258 90% 66%)` passed `accent-default-band` while fuchsia `#d946ef` (322° in OKLCH) failed it; `utility-palette`'s hex path had the same flip. Hex, `rgb()`, `hsl()` and a bare `H S% L%` triplet now convert to OKLCH first, and a Tailwind v3 / shadcn triplet theme is graded instead of exiting 2. A token under 0.05 chroma is a tinted neutral and is not judged, so shadcn's zinc primary (286°, chroma 0.006) no longer fails. A hex or hsl token's printed hue and family now come from OKLCH too.
- **`hue-repeat` catches a back-to-back repeat.** The last run-log row was dropped as "this run's own" whenever its hue family matched, but `/craft-layer:audit` appends the row after the audit, so the dropped row was the previous run. It is now dropped only when it carries this run's draw, or the slug and date of the one `Run:` stamp on this project's artifacts; with neither, a note says the row could not be tied to a run.
- **`poster-first` grades a hero whose class sits on the motion element.** Every `hero` id or class is read, not the first, and a `<video class="hero-video">` or `<canvas id="hero-scene">` is graded inside the element around it; a `hero-title` h1 ahead of it no longer makes the check SKIP.
- **The all-caps eyebrow row skips table headers, labels and buttons**, so a CRM table with three caps `<th>` cells no longer fails `copy-register`.
- **`gates.spec.ts`'s reduced-motion CSS test reads what moves.** It failed any element whose transition list named `transform` (Tailwind's `transition`) and any finished opacity fade, and passed `transition: all` with a hover transform. It now fails a keyframe animation whose keyframes set a moving property and a transition that runs on one longer than a frame, at load or while the pointer rests on one of the first 40 controls. Misses: transitions started by focus, click or drag, and hover past those controls.
- **Heading count, plain tables and a 195px phone no longer fail unrelated tests.** The reduced-motion CSS and forced-colours tests wait for an h1 and assert the body renders, so two h1s or none no longer fail them; the keyboard test reads `role="grid"` and `role="listbox"` only, as `craft-reviewer.md` says; the phone zoom case runs at WCAG 1.4.10's 320px.
- **`finish-lint.mjs`:** `placeholder="Jane Doe"` is an example value, not a stand-in name; the source half no longer counts `.catch((error) => …)` or a destructured `isLoading` nothing reads as a state branch (`if (error)` still is). A click handler delegated to `document`, `window` or `body` is now documented as a false positive (the header and `audit.md` called it a miss); the code is unchanged, because the listener lookup cannot tell which controls a document listener serves.
- **The voice examples clear the voice gate.** `brief-templates.md` wrote the key as `Copy voice:` and `voice-contract.md` wrapped its example so every NEVER sat after the line the gate reads; both now write one `Voice:` line.
- **The browser harnesses run where a system Chrome launches.** `craft-gates.test.sh` and `layout-floors.test.sh` probed only Playwright's bundled Chromium and SKIPped; they now fall back to the `chrome` channel as `frame-time.test.sh` does. Two checks that could not fail now can: the coverage check asserts the coverage line and the green name the graded count, and the all-SKIP check, whose shape `divergence.mjs` cannot reach once tokens resolve, is gone.
Standing: gate — `craft-gates.test.sh` (new fixtures `fixture-motion-css.html` and `fixture-triggers.html`, each with a derived clean twin) and `finish-lint.test.sh`; every new case failed against the pre-change code except two that guard behaviour it already had (a re-run excluding its own stamped log row, and the coverage check, which a mutated over-claiming terminator fails). The browser cases run only where a Playwright launches Chromium or Chrome; CI installs none.

## 0.60.0 — 2026-11-09

- **A UI finish linter on the craft-gates Chromium driver.** `template/craft-gates/finish-lint.mjs --url <url> [--src <dir>] [--json] [--timeout <s>]` flags dead controls (`href="#"`, `javascript:void`, an `<a>` with no href, a `#id` no element carries, a button with no handler, form or popover target), placeholder copy (lorem ipsum, a `TODO:`/`TBD:`/`FIXME(` marker, "Coming soon", "Placeholder", a lone "Untitled", John/Jane Doe, Acme Inc), an empty list or table with no empty, loading or error text in its section, and a Tab stop whose focus changes no outline, shadow, border, background, colour or position on it, its labels or the siblings after it. A React handler on a parent counts, and a control still dead after network idle is read again 1.5 s later, so late hydration is not a finding. The Tab walk goes on through a date input's fields and an iframe's contents. A fixed toast viewport or a live region is not an empty list. Text from the page prints escaped. A source half flags a file that fetches and maps the fetched list with no such branch; a module literal is not one, and a Next.js `loading`/`error` file is a branch. Exit 1 findings (waivable in `.craft-layer/waivers.json` by rule name), 2 not measured (including a pass still running at `--timeout`, default 120 s), 3 no playwright package, 4 no Chromium that launches; it never installs either. `/craft-layer:audit` step 4 runs it. Standing: gate where run. Misses: one 1280x800 viewport, handlers delegated to `document` or `body`, library buttons that always pass handlers (MUI `ButtonBase`, AntD `Button`), closed shadow roots and iframes, focus-ring contrast. `scripts/__tests__/finish-lint.test.sh` drives `fixture-finish.html`: 25 defects found, every silent nearest neighbour left alone, a clean twin with zero findings, and a busy-looping page that ends at the timeout.
- **`divergence.mjs` gains `poster-first` and `asset-manifest`.** `poster-first` fails a hero `<video>` with no `poster` of its own, and a hero canvas, R3F `<Canvas>`, Spline, Unicorn Studio or `<model-viewer>` with no image or poster in the same hero; a CSS gradient or a logo is not a still. The tag is read whole past a JSX handler, and each element is graded once. `asset-manifest` fails a heavy asset (video, 3D, Lottie/Rive, or a local image or font of 100 KB or more) named in page source or a stylesheet with no provenance-manifest record carrying a source and licence-class. A record matches on a whole path tail, full path first. The licence-class must open with a fixed token, and NC, ND or non-commercial fails. Both are source-only, and a waiver names one element (kind or `file:line`) or one asset, so the others still fail. Standing: gate where run; whether the still is a real frame, and lighter assets, stay agent-graded.
- **Frame time under a 4x CPU throttle.** A new `gates.spec.ts` trigger samples rAF frames at rest and scrolling under `Emulation.setCPUThrottlingRate` 4 and fails a p95 over 50 ms (`motion-tiers/references/tier-budgets.md`; `frame-time.test.sh` fails when the two figures differ). CPU only: GPU cost is not measured. `playwright.config.ts` reads `CRAFT_BROWSER_CHANNEL` so a system Chrome can run the suite when the bundled Chromium is missing.
- **`motion-tiers` names Spline and Unicorn Studio in its description**, at the same 237 bytes (`prefers-` and `sprite-sheets` shortened). **`section-decisions` can stage a round on `/design-kit:design` artboards**: one board per decision, the read-back pick written to the ledger with a new optional `staged` field. Standing: recorded.

## 0.59.4 — 2026-10-31

- **`ultra-craft` no longer points installers at a file they do not have.** Its red-team step cited `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository for the proportionality law; an install contains no such path. The step now states the one rule it needs inline: size the panel to the blast radius, a count is a ceiling, not a quota (`skills/ultra-craft/SKILL.md`).

## 0.59.3 — 2026-10-28

- **The `physics-motion` and `page-transitions` skills' descriptions now read in short, plain sentences.** Same triggers and review gaps; both keep the words the model matches them on.

## 0.59.2 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/technique-fingerprint.py`, `template/craft-gates/contrast.mjs`, `template/craft-gates/divergence.mjs`, `template/craft-gates/playwright.config.ts`; `hooks/ultra-craft.sh` (generated hook): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.59.1 — 2026-10-26

- **One more sameness tell: cards nested inside cards** as the default container, where grouping, spacing or one rule would separate the content. Found while reviewing [madebymustafa/design-taste](https://github.com/madebymustafa/design-taste) @c4a6bff (MIT, © 2026 Mustafa); rewritten, not copied. Everything else on its never-list was already in `sameness-fingerprint.md`, and its ten genre packs prescribe palettes, faces and chrome that file lists as category defaults, so none was imported. Standing: agent-graded — `craft-reviewer` reads shipped markup against the list. Unmeasured.

## 0.59.0 — 2026-10-26

- **`information-design` names the captioned layout as an anti-pattern.** A tagline under the page title, helper text under every field, a secondary label restating a column header: cut them, and fix the ranking or grouping a screen needed them for. Units, a field's required format (WCAG 3.3.2), errors and the qualifying delta stay — they are data. Standing: recorded — no reviewer here reads it back.
- **three.js facts from the gamedev import.** `threejs-best-practices` gains: `await renderer.init()` before a direct `render()` on WebGPURenderer; `skeleton.dispose()` and r186's `Object3D.dispose()` in the disposal traversal; `HDRLoader` for the r180-deprecated `RGBELoader`; `scene.environmentIntensity` (r163), which overrides a material's `envMapIntensity` when the material has no `envMap` of its own; and the r183 `RoomEnvironment` move. `compressed-gltf.md` gains `KHR_meshopt_compression` (r183) and `DRACO_GLTF_CONFIG` / `setDecoderConfig` deprecated since r185. `effect-pipeline.md` gains `OutputPass` at the end of an `EffectComposer` chain (FXAA after it) and the GLSL ES ban on `uniform` initialisers. Read 2026-10-26 from three r183/r186 source, the migration guide and GLSL ES 3.20 §4.3. Standing: recorded. Unmeasured: no control-arm eval. Adapted from [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) @184b72b (Apache-2.0); rewritten, not copied.

## 0.58.1 — 2026-10-15

- **ultra-craft's `effort=xhigh` reaches inline dispatches from CLI 2.1.292.** The skill and its `ultra-craft` hook said `effort` was settable only on the Workflow `agent()` path; since 2.1.292 the Agent tool takes it per call, and the skill naming `xhigh` is the explicit ask that parameter waits for. Below 2.1.292 an inline dispatch still escalates the model only. Agent-graded: no script reads a dispatch. It is passed only when the Agent tool lists an `effort` parameter.
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/craft-layer:audit`'s two craft-gate `node` lines and design-research's `technique-fingerprint.py` line passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.58.0 — 2026-10-15

- **The concept fork asks for the editorial voice on its own, and a marketing/campaign concept no longer gets a restrained voice it was not asked for.** In a real run the brief was a marketing homepage, the recommended concept's voice was documentary and promised nothing, and the user kept the concept's signature move but rejected the voice; it took a second full build pass. Now `concept-deck.md` § The concept fork makes the voice its own question in the fork's one `AskUserQuestion` call, its options the candidates' voices (headless: the picked concept's), and the picked voice is the one the build task's `Voice:` line makes buildable. On a marketing/campaign archetype no candidate's voice breaks toward restraint or plainness unless the brief asks for restraint; a drawn `Documentary plainness` or `Stillness by design` binds the type setting or the motion, never the voice. `creative-director` and `/craft-layer:craft` cite the rule. On a redesign that makes four questions, the host's limit, so the never-change approvals ride in the mode question's options (each mode with and without the change list) instead of a fifth question; `redesign-preservation.md` and `/craft-layer:craft` say so. Residual: what counts as restraint is the agent's call. Standing: agent-graded — no gate reads a voice against the archetype.
- **The deck's worked draw is checked against the deck.** `concept-deck.md`'s worked example hard-codes each axis's option count, index, carry and option name, and nothing read them back, so an axis gaining an option would have left the example teaching the wrong draw. `scripts/__tests__/craft-gates.test.sh` now recomputes it: each n against its axis's option count, the arithmetic, the option at each index, the seed's `cksum` and the lens against `creative-director`'s list. Standing: gate — "concept-deck worked example: the shipped deck's example holds" passes, and "an axis gaining an option fails it" runs the check on a copy whose Axis 4 has an eighth option and requires the failure. It checks the example only, never a run's draw.

- **The main thread draws the concept deck; `creative-director` receives the draw.** `concept-deck.md` told its reader to "seed from a hash of the brief text plus today's date" and to write the draw into `craft/divergence-record.md`, and the agent that reads it has `Read, Grep, Glob` — no shell, no Write. Three of three mined runs improvised a seed. Now `/craft-layer:craft` and `creative-direction` compute the seed (`printf '%s' "$brief$(date +%F)" | cksum`, first field, when the run log is absent, empty or malformed), draw (the axes read as the digits of one mixed-radix number over their sizes, in deck order, so every combination is reachable; `concept-deck.md` works one seed through), write the five draw lines and pass the draw, the seed and the archetype in the dispatch. The agent works inside the draw, names an axis it cannot serve for the caller to redraw, takes its tie-break lens from the carry the draw leaves after its fifth axis when the log is absent, empty or malformed (`concept-deck.md` passes it with the seed and prints it in the worked example: 16178 mod 4, thesis carry; the seed's own `mod 4` is axis 1's index `mod 4`, so the lens would have followed the composition drawn; a dispatch without the carry leaves the agent to divide the seed by 32,256 with no shell), and returns the lens in its divergence record for the caller to persist.
- **`creative-director` opens motion skills only for a creative/portfolio or marketing/campaign archetype**; for the others it names the building skill from `archetype-recipes.md` unopened. One app refresh had read five motion skills, about 139k tokens, for a concept.
- **Standing:** agent-graded for both — nothing checks that a dispatch carried the draw or that the agent skipped a read. The marketplace's `pc_agent_tool_fit` check now fails an agent body, or a `references/` file it names, that tells a Bash-less agent to hash or a Write-less one to write a file; it named exactly the two concept-deck lines above. The optional live research pass moved to the main thread too: `/craft-layer:craft` step 0 runs it through `ultra-deep-research` before the dispatch, only when the user asks for it, and passes the findings, since the agent cannot invoke it. Residual: the deck still does not say how a draw is made when a run log exists.

## 0.57.0 — 2026-10-06

- **three.js and R3F version traps in `threejs-best-practices`**, read against three 0.186.1, `@react-three/fiber` 9.8.1 and `@react-three/drei` 10.7.9: take the loop's delta from `THREE.Timer` (`Clock` is deprecated since r183; R3F's own Clock warning is the library's); `PCFSoftShadowMap` is deprecated and R3F's boolean `shadows` still asks for it, so write `shadows="percentage"`; fiber has capped React's minor since 9.5 (9.8.1 peers `react >=19 <19.4`), drei 10 and `@react-three/postprocessing` 3 need React 19, and a React 18 app stays on fiber 8 + drei 9; under `frameloop="demand"` a GSAP tween or store write outside `useFrame` must call `invalidate()` on every update; drei's `<Text3D>` takes `height` while three's own `TextGeometry` reads only `depth` since r173.
- **Compressed glTF, new `threejs-best-practices/references/compressed-gltf.md`:** the decoder must match the file (the three GLTFLoader errors, quoted), `gltf-transform optimize` emits Meshopt by default, three r185+ resolves its Draco and KTX2 decoders through `import.meta.url` while drei's `useGLTF` fetches Draco from Google's gstatic host unless given a local path and wires no KTX2, `await renderer.init()` before `detectSupport` under WebGPU, and the KTX2 encode step's defaults and its KTX-Software 4.4 prerequisite.
- **`webgl-effects/references/effect-pipeline.md`:** pmndrs `postprocessing` caps three with an upper bound that moves per release (6.39.5: `< 0.187`); read its peer range before a three bump.
- **Vector runtimes weigh what they fetch.** `motion-tiers/references/tier-budgets.md`'s tier-5 row said dotLottie was about 50 KB gzipped; measured 2026-10-06 it is about 33 KB of JS plus a ≈ 480 KB WASM engine fetched from jsDelivr, and `@rive-app/canvas` fetches a ≈ 820 KB `rive.wasm` from unpkg. `vector.md` gains how to self-host both engines (`setWasmUrl`, `DotLottie.preload()`, `RuntimeLoader.setWasmUrl`, `@rive-app/canvas-single`), Rive's font CDN default, `isTouchScrollEnabled` (off, so a canvas with listeners can block touch scrolling), `useOffscreenRenderer`, Rive Events deprecated for data binding, lottie-react 3.0.0's rewritten API, and the renamed packages (`@lottiefiles/dotlottie-wc`, `@rive-app/react-*`, `react-webgl2`). `hosted-runtimes.md`'s CSP section names the hosts and directives those fetches need, its context-ceiling section names Rive's shared offscreen context, a dated note reads Spline 2.0.71 with the weight rows labelled as measured on 2.0.58 (the file's stamp is unchanged), and a note says not to start on Vanta.js (last published 2022, global `THREE`, no reduced-motion path; prefer a Paper Shaders preset). `framework-bindings.md` is stamped against motion 14.
- **Scroll and page transitions.** `scroll-orchestration/references/lenis-substrate.md`: Locomotive Scroll 5 is a Lenis wrapper — the v4 API is gone and a second Lenis beside it is a second scroll position. ScrollSmoother is named in the skill body and the reference as a transformed wrapper whose ScrollTrigger pins still work but whose `position: fixed` children do not; prefer Lenis, never both. `page-transitions/references/framework-seams.md` gains a route-swapper section (native cross-document view transitions first; Swup with its a11y and head plugins over Barba; `@barba/head` does not exist; ScrollTriggers killed and rebuilt across the swap; the container never hidden in CSS; zero duration under reduced motion), and the skill's no-new-dependency line now allows a route swapper on a multi-page site.
- **AOS, vanilla-tilt and anime.js text.** `motion-tiers/references/gotchas.md`: AOS 2.3.4 hides its fade elements in CSS with no JS gate and reads no reduced-motion preference. `interaction-fx/references/pointer-patterns.md`: vanilla-tilt's defaults (15°, a gyroscope path that never asks iOS for permission, no reduced-motion or hover gate, auto-init on `[data-tilt]`) and the settings that make it safe. `kinetic-typography/references/text-reveals.md` names anime.js's free `splitText()` and `scrambleText()` as the path on a project already using anime.js.
- **`craft-reviewer` and `/craft-layer:audit`** list AOS (`aos`, `data-aos`) as unowned motion graded against the reduced-motion row and content visible without JS; the reviewer's page-transitions row checks the route-swapper section when Barba or Swup ships, and the audit passes `gotchas.md` to the reviewer.
- **Standing:** recorded for every reference; agent-graded for the reviewer and audit rows. Residuals: versions are as of 2026-10-06; the Text3D facts, the decoder-path facts and the KTX2 encode step were read from source, not rendered or run; the Spline weight rows were not re-measured on 2.0.71; the WASM sizes are as the CDNs served them that day. `skills/` grew from 597,558 to 617,112 bytes of Markdown; craft-layer was already the one plugin over the corpus cap, so no gate sees the growth.
- **Credit and effect.** Found while reviewing freshtechbro/claudedesignskills @1da73feb (MIT, © 2025 Claude Skills Project); rewritten here, not copied. Unmeasured: whether any of this changes what the model builds. No eval with a control arm covers it.

## 0.56.0 — 2026-10-05

- **A redesign keeps what users and systems rely on.** `/craft-layer:craft` step 0 now detects an existing site in the target and pins the contract's new `Redesign` row: `keep-brand` unless the brief asks for a new look in its own words, `new-look` when the site is an earlier craft run's own output (unless its `preserve.json` records `keep-brand`), `greenfield` when there is no site. Generator output — a starter page or kit, demo routes, Breeze or Jetstream auth scaffolding, create-next-app's layout — is not a site. On `keep-brand` or `new-look` the run writes `<project>/.craft-layer/preserve.json` before the deck draw: the concrete routes, anchor ids, primary nav labels, form fields in order, analytics event ids, logo and legal/consent copy the target ships, stamped with the date and the target's HEAD (or file hashes), plus an `approved` list. The concept fork's one call confirms or changes the mode and asks approval for any recorded value a candidate would change — up to three questions, still one exchange; headless, the default stands and nothing is approved. `creative-director` receives the `Redesign:` and `Brand echo:` lines and keeps the echoed hue and family. `craft-reviewer` checks every recorded value still ships or has a matching `approved` entry; a changed value without one is reported "approval not recorded", and a category recorded without values is `not checked`. The rules live in the new `creative-direction/references/redesign-preservation.md`, which `creative-direction` and `design-research` point to. Standing: agent-graded — no script reads `preserve.json`. Residual: re-platforming a live site into an EMPTY target is classed `greenfield`, so nothing is recorded or checked.
- **A kept brand no longer fails the accent and font gates.** A `keep-brand` contract carries `Brand echo:` naming the kept accent value(s) and font families, and `divergence.mjs` excuses exactly those from `accent-default-band`, `font-anti-corpus`, `utility-palette` and `utility-font`: an accent within 15° OKLCH hue of an echoed colour, a family named whole-word in the echo. An echoed colour under 0.05 OKLCH chroma is a tinted neutral and excuses nothing. A violet accent or an Inter face the echo does not name still fails. Misses: 3-digit hex and named colours in the echo are not read; a family that is a whole word of a longer named one ("Inter" in "Inter Display") counts as echoed; a Tailwind colour utility is read at its family's 500-step hue, so a violet echo also excuses `purple-*`. Standing: gate — `scripts/__tests__/craft-gates.test.sh` pins both directions and runs in CI.
- **Nine more category-default tells** in `sameness-fingerprint.md`: decorative scroll cues, status dots that report no live state, version labels or build footers on a marketing page, city/time/weather strips worn as atmosphere, pills laid over photographs, invented photo credits, a hairline under every list row, progress bars on a filled grey track, poetic section labels ("Field notes"); generic step labels ("Step 1", "Phase 01") joined the `01 / 02 / 03` row. Standing: agent-graded, except the worded scroll cue ("Scroll to explore", "↓ scroll", "Keep scrolling"), now a copy-lexicon row that fails `copy-register` (gate). Functional hints ("Scroll to see more" over a wide table) and a real photographer's credit stay silent. Missed: an icon-only cue and a decorative cue worded like a functional hint; a "Scroll down" placed as a real instruction fires it — waive that with its reason.
- **Layout floors, measured and judged, never gated.** A new test in `template/craft-gates/gates.spec.ts` writes `<project>/.craft-layer/layout-floors.json` per breakpoint: the hero headline's rendered line count, whether the primary CTA lies in the first viewport (`CRAFT_PRIMARY_ACTION`, which `/craft-layer:audit` passes from the contract), the nav's line count at 1280, each `main` section's background polarity against the page's, and empty CSS-grid cells; a value it cannot find is `"not found"`, and the test passes whenever the page loads. The audit passes the file to `craft-reviewer` and adds a `Floors:` coverage line; a file absent, older than this run's suite start or from another `BASE_URL` is `not measured`. `craft-reviewer` judges seven floors against the concept's argument — headline ≤ 2 lines at 1280 and the CTA in the first viewport at every width, desktop nav on one line, no empty grid cells, no un-argued polarity inversion, no layout family twice in a row, at most two consecutive image+text splits, a stated mobile collapse — and an argued break passes; a floor finding never fails the audit on its own. Standing: agent-graded; the measurement is report-only. Its fixture proof, `scripts/__tests__/layout-floors.test.sh`, runs only where a Playwright Chromium launches and SKIPs in CI, which installs none.
- **Credit and effect.** The redesign protocol, the tells and the layout floors are adapted from [leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) at ce26fc25 (MIT, © 2026 Leonxlnx), rewritten here rather than copied; upstream's figures are unverified here. Unmeasured: whether any of this changes what the model builds. No eval with a control arm covers it.

## 0.55.1 — 2026-10-04

- **`hooks/ultra-craft.sh` comments cut to contract and limits; behaviour unchanged.** Its comments keep the tier, the off-switch and one line per step, and its shared block keeps its function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. The hook parses to the same code as before, compared by bash's own parser with comments ignored.
- **`scripts/__tests__/craft-gates.test.sh` and `technique-fingerprint.test.sh` comments cut to a contract and, where a residual existed, a `Misses:` line per file (neither reads an off-switch); behaviour unchanged.** The derivations and history moved to the marketplace repository's `rationale/derivations/plugin-craft-layer.md`, which an install does not contain. No code was refactored: both files parse to the same code as before, compared by bash's own parser with comments ignored. Not tested: bash 5.

## 0.55.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_boost`, `craft_boost`, under `/config` (or `/plugin configure craft-layer`), each with today's default. The environment variable (`CC_BOOST`, `CRAFT_BOOST`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.54.0 — 2026-09-26

- Seven app-surface references in `information-design`: product-mock (the product on the front
  door), console-patterns, crm-screens, ai-surfaces, live-surfaces, spatial-surfaces,
  scheduling-surfaces; nine selector rows in `product-packages.md`; numbers and disclosures in
  `dense-ui-patterns.md`; two contradictions with overseer resolved.
- creative-direction: the interface-specimen hero allowed as a proof convention with its generic
  executions flagged; fictional-but-specific mock data allowed; four new hero categories and
  "Interface specimen" on the concept deck; `archetype-recipes.md`; vertical registers and a
  mono-face filter; a dated sameness-fingerprint refresh. design-research: proof and disclosure
  exceptions, read-only viewing of public references, and `scripts/technique-fingerprint.py`
  (detects a reference site's stack and motion techniques).
- Motion and 3D: R3F-on-WebGPU trap and the post pipeline split by renderer (`RenderPipeline` since
  r183); new `data-3d.md`, `webgl-first-site.md`, `video.md` (single owner) and `hosted-runtimes.md`
  (Spline / Unicorn Studio / Paper Shaders — a control-arm probe found the base model already defers
  the runtime and honours reduced motion 5/5, but ships no static poster 0/5; the arm carrying this
  reference reached 1/5, so the poster rule is admitted but not yet effective — see
  `rationale/2026-09-26-design-corpus-probes.md`); the 3D arrival contract (poster-first, scene-first
  as a recorded exception); SC 2.2.2 pause controls; Lenis, CSS scroll-driven, page-transition (Astro
  native vs `<ClientRouter />`, React 19.3 `<ViewTransition>`), split-text and vector fixes.
- `/craft-layer:audit`'s reduced-motion gate now sees JS (WAAPI, scroll-sampled transforms), canvas,
  Lenis and video motion, not only CSS; fixtures prove each channel. It still skips where no
  Playwright is available (CI), and `audit.md` names what it cannot see.
- Livewire: `wire:ignore`, bundled Alpine, `livewire:navigated`; the README no longer overstates it.
- Review fixes before release: the video pause-control match uses word boundaries (a "Google Play"
  badge no longer counts as a pause button); detached or instantly cancelled WAAPI animations are
  ignored; a `scale`-property progress bar is exempt; visible canvases are chosen before the cap of
  four; open shadow roots are walked for video; `technique-fingerprint.py` reads unquoted attributes,
  skips malformed asset URLs, ignores library names in visible text, enforces a per-fetch deadline,
  holds `--max-bytes` exactly, and treats a malformed URL argument as a usage error (exit 2).
  Residual: a one-axis `translate`-driven progress bar is still reported (it looks like parallax).

## 0.53.3 — 2026-09-25

### Changed
- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

## 0.53.2 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** sixteen bodies and references drop past-tense incident stories and migration-relative phrasing; every rule and its reason stay. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.53.1

### Added
- **`sameness-fingerprint.md` gains the pill-shaped-button row.** The Opus 5.5 playbook
  (claude.dev, 2026-09-22) names five defaults the model falls back on with no design
  direction; four were already in the category-default chrome list and this was the
  fifth. Agent-graded like the rest of that list — no `divergence.mjs` assertion reads it.

## 0.53.0

### Added
- **A `Voice:` line on the build task, and a `voice-contract` assertion that reads it.**
  Brand voice was a slot name: "editorial voice" was defined only as a typographic role, and
  the marketplace's one operational rule about copy craft lived inside a per-section brief
  the audit never opens. `skills/creative-direction/references/voice-contract.md` now owns the
  four dimensions — person and address, a sentence-length band in words, what the copy does
  with fragments/questions/imperatives, and 2–3 literal `NEVER "<string>"` items — and
  `/craft-layer:craft` step 5 writes them onto `craft/build-task.md` as a sixth line beside
  `Banned vocabulary:`. Standing is split on purpose: the LINE's presence and at least one
  NEVER are a **gate** (`divergence.mjs` FAILs a resolved build task without them, SKIPs when
  no build task exists at all), the NEVER literals in shipped copy are graded by
  `copy-register`, and the voice itself — person, band, fragment rules — stays
  **agent-graded**, because nothing here counts a sentence.

### Fixed
- **`hooks/ultra-craft.sh` starts `#!/bin/bash`, not `#!/usr/bin/env bash`.** The fail-open
  promise the boost hooks make in their own headers has to survive a stripped PATH, where
  `/usr/bin/env bash` exits 127 before the hook runs a line — a guard that cannot start
  looks to the host exactly like a guard that allowed. Rendered from
  `templates/boost-hook.sh.tmpl`, not edited here; `pc_hook_shebang` reads the claim back
  and is a build failure now that every shipped hook agrees with it.
- **The sameness-fingerprint "gate" read 1,683 of the registry's 13,951 characters.**
  `copy-register`'s lexicon was six phrases frozen into `divergence.mjs`, and the only live
  read of `sameness-fingerprint.md` was its `### Type families` section. A page reproducing
  nine registry entries verbatim — magnetic CTA, glass-card grid, logo marquee,
  tilt-on-hover, ALL-CAPS eyebrows, `01 / 02 / 03` — cleared every assertion the gate could
  grade. The registry now carries a `copy-lexicon` block read LIVE (source, kind and date
  printed every run, frozen snapshot as the fallback), and it arms the three rows the
  registry's own note already named as mechanical: the tracked-out ALL-CAPS eyebrow, the
  middle-dot meta string (`A · B · C`) and the trailing `→`. Re-run of that probe: three
  FAILs, exit 1. Rows carry a `min` so a repetition tell needs repetition — one honest
  `Read more →` and one footer middle dot stay clean, and `craft-gates.test.sh` ships the
  control pair that proves it.
- **Four gates were sold where one is scripted.** `README.md` named the offer-contract,
  ambition-tier, content-depth and sameness-fingerprint "gates" without saying which has a
  script behind it; eight `(teeth)` / `gate` headings sat over prose a reviewing agent reads.
  Every one now names its standing: `gate` for what `divergence.mjs` asserts,
  `agent-graded` for the rest — in the README, `content-depth.md`, `offer-contract.md`,
  `content-source.md`, `section-ledger.md`, `asset-sourcing/SKILL.md`, `type-strategy.md`,
  `creative-direction/SKILL.md` and `sameness-fingerprint.md` itself, whose "How divergence
  is measured (teeth)" heading contradicted its own text forty lines above.

## 0.52.0

### Added
- **`template/craft-gates/playwright.config.ts` — the gate suite can now actually be run.**
  `commands/audit.md` step 4 said run from the plugin, never a copy, and then gave a bare
  `npx playwright test`. Playwright has no `--spec` flag, so that command scanned the
  PROJECT's testDir, found no craft gate and exited 0 — a gate never run, reported green.
  The config pins the spec's own directory as the testDir and the project's
  `.craft-layer/` as the output dir, so nothing is written into the installed plugin.
  Measured against a throwaway page on 2026-09-22: bare → `Error: No tests found`;
  `--config` alone → MODULE_NOT_FOUND; `--config` plus `NODE_PATH=<project>/node_modules`
  → 21 tests, 12 screenshots in `<project>/.craft-layer/shots/`.
- **A Vocabulary table in the README.** spine, archetype, draw, move, genus, concept deck,
  register gate and section ledger carried load on every page of the docs and none was
  defined where a reader meets it; `genus` was defined nowhere at all, and now is, in
  `concept-deck.md` beside the `Banned genus:` key that is the only place a run must name one.

### Fixed
- **`gates.spec.ts` told you to copy the gates into your project; `commands/audit.md` told
  you never to.** The header now carries the run-from-the-plugin invocation, including the
  `NODE_PATH` without which the spec's own imports resolve from a directory that has no
  `node_modules`.
- **Corpus freshness was the file's mtime, so the gate overstated it.** `divergence.mjs`
  printed `2026-09-16` for a register corpus whose own text says `Last verified: 2026-07-26`
  — 52 days — and would print the clone date in a fresh checkout. It now reads the corpus's
  own `verified:` line, and a corpus carrying no stamp is reported `<date> (unstamped, mtime)`
  rather than handed a date it never claimed. The anti-corpus registry is currently in that
  second state and now says so.

### Changed
- **The twelve `fixture-*.html` control pages moved to `scripts/__tests__/fixtures/`.** 64K
  shipped to every installer, inside the directory audit.md says to run from and never to
  copy, read by nothing but the harness beside which they now sit.

## 0.51.1

### Fixed
- **The boost hook keyed the inline red-team fallback on a missing `Workflow` tool.** The Agent tool is a real dispatch path, so in an ordinary interactive session the panel should spawn; only with no dispatch mechanism at all does the run fall to one inline pass. `ultra-craft.sh` (rendered from `.chassis.json`) and the `ultra-craft` skill now state the rule `task-runner:verification-panels` owns.

## 0.51.0

### Fixed
- **The README told you the wrong default mode.** It said "Default is guided" while
  `offer-contract.md` Part 6, the `creative-direction` skill and `register-corpus.md` all say
  **`one-shot` is the default**. Every brief that named no mode was documented as buying guided
  rounds and a section ledger it never asked for. The README now states `one-shot`, how to enter
  `guided`, and that `one-shot` still carves out the concept fork.
- **`creative-director` could not run the fork the flow requires.** Its procedure said "Return
  the winner" and its Output listed one `Concept`, while `concept-deck.md` § The concept fork
  requires the dispatch to return **2–3 candidates** for a human pick at every tier, `one-shot`
  included — the only exchange a `one-shot` run has. The agent now returns a ranked FORK SET
  with a divergence record per candidate; it ranks, the user picks. `/craft-layer:craft` step 0
  says the same.
- **The sprite ceiling disagreed with the gate that grades it.** `sprite.md` permitted a ~500KB
  hero sheet; `tier-budgets.md` — the declared source of truth, and the row the audit injects
  into `craft-reviewer` — capped a sheet at 150KB. A 400KB hero built to the authoring guide
  failed the audit. `tier-budgets.md` now carries the pair (≤ 150KB eager, ≤ 500KB lazy, over
  500KB switch to looping WebM/AV1) and `sprite.md` cites it instead of restating it.
- **`creative-direction`'s SKILL body taught the retired flat divergence floor** ("each must
  break ≥1 default"). `sameness-fingerprint.md` retired it by name; a concept generated from the
  skill body alone under-reached at `standard` and `maximal`. It now states K = 1/2/3.
- **`/craft-layer:audit` under-counted what a missing token source costs.** It said three
  `divergence.mjs` assertions cannot resolve without `CRAFT_TOKEN_SOURCE`; measured, the script
  exits 2 at the token resolution and **five** never run (`accent-default-band`, `hue-repeat`,
  `font-anti-corpus`, `font-repeat`, `draw-repeat`) while the seven source-only ones still print.
  Its exit-code table also carried a blanket "exit 2 is `not measured`" that contradicted its own
  `contrast.mjs` paragraph twenty lines above — exit 2 from `contrast.mjs` is a FAILURE.
- **`asset-sourcing` routed video to a contract that does not exist** ("motion-tiers tier 4 owns
  encode / poster / fallback"). Tier 4 is sprite-sheets; the only video material in motion-tiers
  is `sprite.md`'s sheet-vs-video crossover. Stated honestly now.
- Stale cross-references corrected: `craft-reviewer`'s contrast exception pointed at "step 6"
  (contrast is step 4) and cited a "done-ness mandate (step 8)" that exists in none of the four
  skills it names; `register-corpus.md` cited `craft-reviewer` "(step 11)"; `gates.spec.ts` and
  `fixture-sight.html` said `commands/craft.md` step 7 owns opening the shots, which that step
  explicitly disowns — it is `commands/audit.md` step 5. The README named an audit final line
  (`Craft audit: <ran | NOT RUN> · …`) the command never prints, listed `expressive` as an
  ambition tier when the only three tokens are `restrained`/`standard`/`maximal`, and omitted
  `shots/` from `.craft-layer/`. `red-team-contract.md` said "two rules" and "Both are binding"
  over three rules. `offer-contract.md` Part 7 said "Two rows" over three.

### Changed
- **Routing vocabulary the descriptions were missing.** `motion-tiers` owns Tier 5 but never
  said **Lottie/Rive**, so "should I use Lottie here?" did not reach it; `physics-motion` covers
  **rapier** in its reference but never named it; `threejs-best-practices` spent description
  budget on an instruction ("Resolve the locked rXXX revision before advising" — already the
  first line of its body and its first anti-pattern) instead of the words users type: **R3F**,
  **drei**, **glTF/GLB**. Net description bytes went DOWN.
- `scroll-acts.md` no longer restates the six frame-sequence caps it says live in
  `tier-budgets.md`; the over-cap remedy stays, because it is a design instruction, not a number.
- `tier-budgets.md` dropped its "Nine files refer to these tiers" count (actual: 12 citing it,
  15 naming a tier) for a recount command, and un-spliced its `Last verified` blockquote, whose
  opening sentence had a second block wedged mid-clause.

## 0.50.2

### Changed
- **`/craft-layer:audit` is now declared in `lane.tsv`**, so the review-phase territory gate can see it alongside the other review-shaped commands.

## 0.50.1

### Fixed
- **The plugin description shipped a sentence fragment.** Removing `/craft-layer:review`
  in 0.50.0 left "…behind and Three.js review through /code-review:review" in the text
  the CLI renders in its install listing. It now reads "behind `/craft-layer:craft`;
  Three.js review arrives through `/code-review:review`".

## 0.50.0

### Removed
- **`/craft-layer:review` is retired.** `/code-review:review` already loads
  `threejs-best-practices` when a diff imports `three` or `@react-three/fiber` — the
  fan-in this command handed its whole scope to. One listing entry fewer; the rubric is
  unchanged and reaches more diffs than a command nobody typed.

### Changed
- **Every `/design-studio:preview` reference is now the real-component rung of `taskmaster:visual-decisions`** (README, <!-- removed-ok -->
  `/craft-layer:craft`, `:sections`, `:research`, `design-research`,
  `section-decisions`): the design-studio plugin was retired on 2026-09-14 and its <!-- removed-ok -->
  preview skill moved into ui-ux. The install section drops it from the optional
  pairings and names ui-ux once, correctly, for both the theme/build chain and the
  accessibility delegation — the row that said `a11y` named a plugin removed on
  2026-08-26. `asset-sourcing`'s component-sourcing reference now names shadcn's and
  ReUI's own MCP servers instead of the bundled one. <!-- removed-ok -->

## 0.49.6

- `agents/craft-reviewer.md`: the performance defer line repeated
  `/resilience:review --concern performance` twice (a rename artifact from 0.49.4).
  Wording only.

## 0.49.5

### Changed
- Preview hand-offs name the real-component rung of `taskmaster:visual-decisions` and the registry MCP is
  design-studio's — theme-design and design-lab were merged into that plugin <!-- removed-ok -->
  (2026-09-14 consolidation plan). Fallback order is unchanged: a running design
  session, then the real-component preview, then taskmaster's shell mockup.

## 0.49.4

### Changed
- The performance delegation in `/craft-layer:audit`, `craft-reviewer` and the
  asset-sourcing reference now names `/resilience:review --concern performance`:
  resilience collapsed its five review commands into one on 2026-09-14. Same rubric,
  same optional-delegation rule (skipped when resilience is not installed);
  `lane.tsv` yields to `resilience:review`.

## 0.49.3

### Changed
- `hooks/ultra-craft.sh` is now rendered from `templates/boost-hook.sh.tmpl` via a
  `boost-hook` object in `.chassis.json`; its lane row moved into the manifest's
  generated block. Output is byte-identical for every invocation the guard
  harness drives; the only behavioural-line changes are the per-plugin off switch
  reading `CRAFT_BOOST` through an indirect expansion and the directive going out
  via a quoted heredoc, so the manifest text is the wire text.

## 0.49.2

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.49.1

### Changed
- `lane.tsv` rows for this plugin's chassis-generated artifacts are now rendered by
  `scripts/generate.sh` from `lane` keys on its `.chassis.json` objects (a
  `# generated:start` … `# generated:end` block) instead of being typed by hand —
  same territory, trigger and yields_to; `generate.sh --check` fails if the two drift.
  No behaviour change for a user of the plugin.

## 0.49.0

### Changed
- `sameness-fingerprint.md` gains two category-default hues (warm cream + serif +
  terracotta; near-black + acid accent) and a **Category-default chrome** subsection —
  ALL-CAPS eyebrows, middle-dot meta strings, single-word headline accents, numbered
  markers on non-sequences, trailing `→`, the identical-card kit, the broadsheet
  layout, per-section fade-slide-up — ported from the official `frontend-design`
  skill's calibration list and de-duplicated against the existing vocabulary. The
  creative-director diverges from it and the craft-reviewer reads against it;
  standing agent-graded, no divergence assertion reads the new subsection yet.

## 0.48.4

### Changed
- Every staging hand-off (`/craft-layer:craft`, `/craft-layer:sections`,
  `section-decisions`, README) names `/design-lab:preview` alone; `/design-lab:stage` <!-- removed-ok -->
  was removed from design-lab 0.2.0. Greenfield decisions degrade to
  `taskmaster:visual-decisions` as they already did without design-lab.

## 0.48.3

### Changed
- Every preview and staging hand-off names design-lab; design-preview, shadcn-studio and <!-- removed-ok -->
  registry-source merged into it on 2026-09-02.

## 0.48.2

### Changed
- The optional performance delegation names `/resilience:performance-review`; the
  performance plugin merged into resilience on 2026-09-02. <!-- removed-ok -->

## 0.48.1

### Added
- **threejs merged in.** `threejs-best-practices` is a craft-layer skill and <!-- removed-ok -->
  `/craft-layer:review` (chassis stack-review) is its review command; every in-plugin
  path that pointed at the old plugin now points here. The skill body is unchanged.

## 0.47.12

### Changed
- Every accessibility hand-off now names `/ui-ux:audit`; the a11y plugin merged into <!-- removed-ok -->
  ui-ux on 2026-09-02. The craft gates and the contrast pre-check are unchanged.

## 0.47.11

### Changed
- `asset-sourcing`'s component-sourcing reference no longer names the removed
  `everything` bundle as an install path; `craft-suite` remains. <!-- removed-ok -->

## 0.47.10

### Changed
- **Meta-prose compressed to a one-line standing tag.** Sections narrating this
  skill's relationship to its siblings — boundary tours, "what this is NOT" lists,
  and in places the repository's own drift history — are replaced by a `Standing:`
  line on the rule they qualify. No actionable rule changed, and every named
  cross-skill reference was preserved: those names are what make the skills they
  point at reachable, and a re-scan confirmed none was orphaned.

## 0.47.9

### Changed
- **`ultra-craft` names the owning copy of the dispatch-tier rule.** The rule is
  restored inline (0.47.8) because craft-layer does not depend on orchestration and the
  hook that carries it exits on slash prompts; this adds the provenance line pointing at
  `orchestration:verification-panels` `references/dispatch-tier.md`, which is where the <!-- removed-ok -->
  marketplace states it once. The original citation named § Panel width, which owns
  panel width N and states none of it.

## 0.47.8

### Fixed
- **`ultra-craft` regains the `auto` model-resolution rule** — `haiku < sonnet <
  opus < fable`, escalate never downgrade, `effort` settable only on the Workflow
  `agent()` path. Deleted at `8899d48` ("would not fit twice under the 150-line
  ceiling") and replaced by a pointer to `orchestration:verification-panels` § <!-- removed-ok -->
  Panel width. **That pointer never resolved**: the named section owns panel width
  N and contains no mention of `haiku`, `auto` or downgrading. Meanwhile the body
  at `:43` orders "substitute `<model>` with the RESOLVED tier, never the word
  `auto`" — unexecutable from this file. The hook carries the rule but exits early
  on slash prompts, and orchestration is not a declared craft-layer dependency, so
  on the documented `/craft-layer:craft ultra` path the rule reached the model from
  nowhere at all.
- **`scroll-orchestration` regains the `## Reveal with fallback` heading**, orphaned
  at `3c8e6d7`; its paragraph had been sitting under `## Choose the engine` behind a
  stray double blank, making a shipping requirement read as a caveat about CSS
  scroll-driven animation.
- **`creative-direction` no longer hard-codes a line number.** The router rule said
  "within 150 lines" and had already been edited once to track the gate; it now
  names the constraint by kind, so it stops going stale every time the cap moves.

## 0.47.7

### Changed
- **Every hook entry now declares a `timeout`.** `ultra-craft.sh` 5s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.47.6

### Added
- **`/craft-layer:audit` re-runs its script gates after an "Apply now" pick** —
  divergence, contrast, and the gate suite re-check the changed scope before the
  run reports done; a fix that cannot be gate-checked is named unverified. On
  unboosted runs fixes were previously taken on the fixer's word.

### Fixed
- **Removal fallout (i18n, react):** `rtl-bidi.md` now states its four-rule
  floor as the only shipped base rules rather than deferring to the removed <!-- removed-ok -->
  i18n plugin; the README reuse-map row points at that reference; <!-- removed-ok -->
  `product-packages.md` routes data-grid wiring to the chosen library's docs
  instead of the removed `react-data-grid` skill; a bolded react-verb line in <!-- removed-ok -->
  `vector.md` was reworded so the removed-artifact guard can hold the
  line without a marker.

## 0.47.5

### Fixed
- `motion-tiers/SKILL.md` shipped "Standing **recorded** — the mirror is manual and
  no gate checks the two agree" after this same branch added the gate that checks
  it. `pc_source_of_truth` fails CI when a KB figure in the SKILL is absent from
  `references/tier-budgets.md`. The marker now says what is true: KB figures are
  **gate**, prose agreement is **recorded** — nothing reads meaning. A skill telling
  a model the wrong enforcement tier about itself is the has-teeth defect this
  marketplace publishes a convention against.

## 0.47.4

### Changed
- WCAG SC 2.5.7 was stated in full three times — `physics-motion`,
  `interaction-fx`, and `a11y:a11y-audit`, which owns it. The two craft-layer <!-- removed-ok -->
  satellites now state the rule in one line and name the owner. Deliberately
  still STATE it rather than only pointing: craft-layer installs standalone, so a
  bare pointer would leave a legal accessibility criterion unreachable.
- `motion-tiers/references/reduced-motion.md` was titled "The reduced-motion gate
  — stated once". That was false: `ui-ux:motion-best-practices` also states it and
  owns the WHY, the CSS kill-switch and the subscription mechanism —
  `motion-tiers/SKILL.md` assigns that mechanism to it by name. Retitled and
  scoped to craft-layer. A file whose job is preventing restatement, claiming a
  uniqueness it did not have, was the sharpest form of its own problem.

## 0.47.3

### Fixed
- `motion-tiers/SKILL.md` told a React reader the Tier-1 reduced-bundle path is
  `animate()` from `motion/mini`. Its own declared SOURCE OF TRUTH,
  `references/tier-budgets.md`, reserves `motion/mini` for **vanilla** element
  tweens and names `LazyMotion` + `m.*` as the React path. Two files, opposite
  advice, one of them labelled the truth. The SKILL now matches the reference.
- `motion-tiers/references/rtl-bidi.md` pointed at `plugins/i18n` for the general <!-- removed-ok -->
  RTL rules and said "do not re-teach them here" — but `craft-suite` does not ship <!-- removed-ok -->
  i18n, so a craft-suite reader got a pointer to nothing. The file now carries a <!-- removed-ok -->
  four-rule floor (logical properties, `dir`, which icons mirror, LTR runs inside
  RTL) and defers to i18n when it IS installed.

### Note
- The manual SKILL↔reference mirror that produced the first defect is no longer
  unchecked: `pc_source_of_truth` in `scripts/lib/plugin-checks.sh` now fails any
  SKILL naming a reference as SOURCE OF TRUTH that carries a figure the reference
  lacks. Its honest limit: figures only — prose contradiction, which is what this
  defect actually was, stays agent-graded.

## 0.47.2

### Fixed
- **Eleven severed sentences, shipping since 2026-07-27.** Commit `3c8e6d7`
  ("prose strip — net -76 lines, no capability removed") deleted hard-wrapped
  CONTINUATION lines, which ends a sentence mid-clause. Nine of this plugin's
  files carried the damage on every load since: `scroll-orchestration` lost
  "engine drives it — then pins the contract and the budget", the clause naming
  what the skill decides; `webgl-effects` read "earns the GPU cost and" straight
  into "Three.js:"; `information-design` ended mid-sentence at "Cite the". Each
  sentence is repaired in the strip's own spirit — the author-facing "never
  restate" nagging stays deleted, the reader-facing scope claim is back. The
  commit message's "no capability removed" was false, and no gate here could
  tell a redundant line from the second half of a sentence.
- **`contrast.mjs` was invoked by nothing.** 183 lines and three test fixtures,
  with zero runnable call sites, while `template/craft-gates/gates.spec.ts`
  disables axe's `color-contrast` rule and names this script "the gate of record"
  in its place. Contrast was graded by nothing on every path. `/craft-layer:audit`
  step 4 now runs it beside `divergence.mjs`, and says why exit 2 is a failure
  rather than a skip.
- **Corrected the recorded call sites of `divergence.mjs`.** Three documents said
  it is invoked by "`/craft-layer:craft` step 7 and `/craft-layer:audit` step 4",
  which reads as two independent call sites. There is one: craft step 7 calls the
  audit COMMAND, and explicitly forbids running its gates itself.

## 0.47.1

### Fixed
- **`utility-palette` passed the exact default swatch written as an arbitrary hex
  class.** `bg-[#6366f1]` scored 238.7° in sRGB against a band calibrated in oklch
  (275–315°, where that same swatch is 277.1°), so the assertion returned PASS —
  while its PASS message affirmatively claimed "no in-band arbitrary hex". A gate
  making a false negative claim, and an inverted tier: it missed what the ui-ux
  **advisory** catches by literal list. Found by an adversarial audit on 2026-08-18.
  A `DEFAULT_SWATCHES` set now catches those nine values by name; the PASS message
  no longer asserts more than it checked; and the in-file limitation that claimed
  "the named-utility path catches an indigo hex literal's swatch" is corrected —
  names are not hexes. Any *other* in-band hex is still seen only where the two
  colour spaces agree, and that residual is now stated accurately.

## 0.47.0

### Added
- **`utility-palette` and `utility-font` assertions** in
  `template/craft-gates/divergence.mjs`. **Standing: gate** — both fail the run
  (exit 1) and both are waivable via `.craft-layer/waivers.json` with a reason,
  the same lane every other assertion here rides.

  **This can turn a build red that was green before**, and that is the point.
  `accent-default-band` decides the category-default hue from CSS custom
  properties only, and `font-anti-corpus` reads the token stylesheet plus its
  siblings. On a Tailwind/JSX build neither the palette nor the type passes
  through either input: the hue arrives as `from-indigo-500 via-purple-500
  to-violet-600` inside a `className`, and the family as
  `import { Inter } from 'next/font/google'`. A violet gradient hero set in Inter,
  over a `src/index.css` whose cleanly derived accent token no element ever
  referenced, cleared both — and the run printed "OK: the build clears the N
  divergence assertion(s) that could be graded".

  `utility-palette` reads named Tailwind colour utilities and arbitrary
  `[#rrggbb]` values out of the class strings `CLASS_RE` already extracts;
  `utility-font` reads `font-[...]`, `next/font/google` specifiers and
  `fonts.googleapis.com` family links against the anti-corpus text
  `loadAntiCorpus()` already returns.

  **If this newly fails your build**, the two honest options are to choose a hue
  and a typeface, or to record in `.craft-layer/waivers.json` why the default is
  the right answer here — a brand that genuinely is violet has been made to
  notice, which is the whole claim.

  The `indigo|violet|purple` family list is **derived from `DEFAULT_BAND`**, not
  chosen by taste: those three sit at ~277.1°/292.7°/303.9° oklch, inside the
  275–315° band, while blue-500 (~259.8°) and fuchsia-500 (~322.1°) fall outside.
  If the band ever moves, re-derive the list from the ramp rather than extending
  it by feel.

### Known limitation (unchanged behaviour, newly measured and stated)
- `toHue()` returns a hue in whichever space the value was written in, and oklch,
  hsl and hex are then all compared against one band. Tailwind's own
  indigo/violet/purple **hexes** read 238.7°/258.3°/270.7° in sRGB — below the
  275° floor — while the same swatches are 277.1°/292.7°/303.9° in oklch. So a
  token written `--accent: #6366f1` escapes `accent-default-band`, and the hex
  path of `utility-palette` fires only where the two readings agree
  (fuchsia/magenta-side values such as `#d946ef` at 292.2°). The named-utility
  path is what catches an indigo swatch in practice. Re-spacing the band or
  converting hex to oklch would change `accent-default-band`'s verdicts for every
  existing build, so this is recorded with its measurement instead of changed
  quietly.
- Neither assertion **ever runs on `/ui-ux:build`**. `divergence.mjs` is invoked
  by `/craft-layer:audit` step 4 and `/craft-layer:craft` step 7 and nowhere else,
  while ui-ux's own `build.md:75` calls itself the most reachable UI entry point
  in this marketplace. Closing this gap closes it on the craft path only.
- They count a hue and a family, not a composition: three equal cards, the ribbon
  on the middle one, and the centred hero stay uncounted.
