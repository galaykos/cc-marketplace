# ui-ux

UI/UX foundations. Per-stack skills cover **shadcn/ui** and **Tailwind**. Others cover
design tokens, a theming system and motion best practices. A theme builder works with
shadcn/ReUI/Aceternity, Tailwind, Astryx, or Bootstrap, and gives a live colour-preview
URL. The plugin also ships `/ui-ux:build`, `/ui-ux:reuse` (find repeated markup and extract it into
shared components), the WCAG 2.2 AA audit, and the
ui-ux-reviewer / ui-ux-engineer / a11y-engineer agents.

> **Install `ui-libraries` with this plugin — nothing does it for you.** The
> component-library skills — Material UI, PrimeReact, Astryx, ReUI, Aceternity, and the
> library-agnostic `component-libraries` skill for any other library, with its per-library
> map — live in
> `ui-libraries`.
> No plugin here may declare `dependencies` (an update that adds one leaves it uninstalled
> and the plugin fails to load). So run:
>
> ```bash
> /plugin install ui-libraries@cc-plugins-marketplace
> ```
>
> This plugin's commands and agents name those skills as `ui-libraries:<skill>` and say
> so when it is not installed; `/stack-scan:suggest` prints the same line when it sees
> ui-ux without it.

Registry libraries (shadcn, [ReUI](https://reui.io/docs),
[Aceternity](https://ui.aceternity.com/components)) get docs-first treatment:
they have no npm version to pin against, so component APIs are verified on the
live docs page, never from memory. The skills split roles cleanly — shadcn/ReUI
for app UI, Aceternity for motion-heavy marketing pages, one primitive set per
project, everything themed through the same CSS-variable tokens.

The UI layer is library-agnostic on purpose: the skills detect the library the
project already has from its manifest and build in that one. A library without
a sibling skill is governed by `ui-libraries:component-libraries` plus its docs URL,
never by a second library installed beside it.

Credit: the rule in `/ui-ux:build` and `ui-ux-engineer` that work on an existing page keeps its URL slugs, nav labels, form fields, analytics IDs, logo and legal copy is adapted from [leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) at ce26fc25 (MIT, © 2026 Leonxlnx), rewritten here rather than copied; its effect on what the model builds is unmeasured.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install ui-ux@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `/ui-ux:theme [brand-color-vibe-or-reference]` | Create or restyle a UI colour theme — shadcn/ReUI/Aceternity, Tailwind, Astryx (`defineTheme()`), or Bootstrap — with a live preview URL |
| `/ui-ux:build [what-to-build]` | Build or restyle a UI component/layout via the ui-ux-engineer worker, applying the stack best-practice and token skills |
| `/ui-ux:reuse [path] [--apply]` | Find markup repeated across files, class strings repeated as variants and near-duplicate components; you pick which to extract (headless: report only, or the top three by lines saved with `--apply`) and the ui-ux-engineer worker builds each shared component and rewrites every call site, checked by your project's own typecheck, lint, test and build |
| `/ui-ux:audit [files-or-diff]` | Audit UI code against WCAG 2.2 AA — semantic structure, contrast, keyboard, focus, forms, ARIA — one line per violation with fix, blockers first, a manual-test list at the end, and the `a11y-engineer` worker offered to apply the fixes |

## Theme builder example

```bash
/ui-ux:theme deep teal, calm SaaS dashboard vibe
```

What happens:

1. Reads `components.json`, the current `globals.css`, and the Tailwind major
   version from the lockfile — v4 gets oklch tokens, v3 gets HSL triplets.
2. Generates up to 3 candidate token sets (light + dark, contrast-checked by
   `scripts/contrast.mjs` — see below, and that claim is now a run, not a promise)
   and serves them at the shared preview URL `http://localhost:${PREVIEW_PORT:-8123}/theme.html` —
   swatch grid plus real component mockups (buttons, card, alert, badges,
   chart strip), light and dark side by side.
3. You pick per round (one axis at a time: hue → warmth → radius); the page
   auto-reloads on every regeneration — same URL the whole session.
4. On acceptance it shows the diff against your existing `globals.css` and
   applies only after a yes.

Colours are judged rendered on components, not as variable names — a `primary`
that looks great as a swatch can fail hard as a button.

## Contents

- **Skills**: shadcn-best-practices, shadcn-theming, tailwind-best-practices,
  design-tokens, theming-system, motion-best-practices, a11y-audit (the WCAG 2.2 AA
  checklist, so accessibility rules apply while writing markup, not only under the
  audit command), component-api (designing a reusable component: children and slots over
  boolean flags, variants, controlled state, `asChild`, refs, when not to extract, with
  React, Vue, Svelte and Blade spellings side by side)
- **Agents**: ui-ux-reviewer, ui-ux-engineer, a11y-engineer (applies an audit's fix
  list, preferring native semantics over ARIA patches, each change tagged with its
  WCAG criterion). The reviewer and the engineer preload `a11y-audit` through the host's
  `skills:` frontmatter, which costs its whole body per spawn (about one token per 4
  bytes; recount the bytes with `awk '/^---$/{c++; next} c>=2' skills/a11y-audit/SKILL.md | wc -c`
  from this plugin's root), so its rules are in
  context even when nothing injects a Read path. They flag or apply those rules in the
  same pass and leave `/ui-ux:audit` for a full audit.
- **Hooks**, and they are not the same tier:
  - `preview-guard` (PreToolUse on `Artifact`) — **gate, with a human in it.** It
    returns `permissionDecision: "ask"`, which stops the tool call until you answer,
    every time a page from the mockups folder is about to be published. A page saved anywhere else is not asked about.
    It never decides for you, but calling it advisory was wrong — an ask blocks.
  - `ui-check` (Stop) — **sends the turn back once.** When a UI file in the project
    (`.tsx` `.jsx` `.vue` `.blade.php` `.svelte` `.astro` `.html` `.erb` `.twig` `.css`
    `.scss`) was edited in this turn and after the last browser call, the model is asked
    to render the changed page (for a shared component, every page that can show it) at 375, 768 and 1280 px wide and read the console, or to
    say in one line why it cannot; you see one line naming the files. A browser call is a
    browser tool, or a Bash run of Playwright, Cypress, Dusk, an e2e or headless-browser
    script, Lighthouse, pa11y, axe and kin. A subagent's Bash run counts only when it shows
    the app opened: a local URL (`localhost`, `127.0.0.1`, a `.test` host) beside a browser
    driver, in its command, in a heredoc that node or python reads, or in a script file it
    runs; `npm run test:e2e` alone is a script name, not a check, and a subagent's `npx playwright test`,
    `npx cypress run` or `php artisan dusk` whose URL lives in its config file never counts either. A finished subagent's edits
    count too, named as a subagent's, including in an isolated worktree. It only prints, never blocks,
    when it is unsure a browser tool is set up, or when a request earlier in the session
    was not taken up (until your second prompt after it, a browser call, or a dev-server
    start by the session itself; text inside a heredoc naming one does not count); while a background subagent
    is still doing UI work it says nothing. It never blocks the same edits twice, nor the
    stop right after its own block, nor files it already named since you last spoke
    (blocked or printed) or that a subagent checked in a browser before they were touched
    again. Tests, mocks, stories, scratch and build output (`.claude/`, `dist/`,
    `node_modules/`, `.next/` and kin, at any depth) and failed edits never count.
    `CC_UI_CHECK=off` turns it off, `=warn` prints without sending the turn back. It does not check a subagent's own turn end
    (SubagentStop) or see interpreter and `cp`/`mv` writes. Whether the model really
    looked is agent-graded; the hook only decides when to ask.
  - `palette-default` (PostToolUse on a written UI file) — **advisory.** It names the
    indigo/violet/purple category default when it arrives through Tailwind class
    strings or a literal default swatch, once per session, and never blocks. A violet
    brand is a legitimate answer; the only thing separating "chose it" from "reached
    for the default" is intent, which no script reads. Silence it with
    `CC_PALETTE=off`, or `CC_REMIND=off` for every reminder hook in this marketplace.

  It exists because craft-layer's stricter equivalent (`utility-palette`, a gate
  with a waiver lane) is invoked by `/craft-layer:audit` only — a `/craft-layer:craft`
  run reaches it because craft's own step 7 calls that command, so one call site, not
  two. A plain "build me an app" turn runs neither: in a measured run on 2026-08-17 a
  Laravel build shipped 23 indigo utilities across 5 Blade views with every gate
  green. This is the reach half of a rule craft-layer owns the depth of; the hook's
  derivation is in the marketplace repository's `rationale/derivations/plugin-ui-ux.md` § `plugins/ui-ux/hooks/palette-default.sh`.

  - `contract-check` (PostToolUse on a written markup file) — **advisory.** When the project
    declares a design contract (`.cc-artifacts/design-kit/design-system/contract.json`, drafted by
    `/design-kit:system`), it names the lines an edit ADDED that build a surface by hand (a `div`
    with `rounded` and `border`) instead of the contract's component, use a raw Tailwind palette
    class, or an arbitrary hex or px value. Old lines are left alone, and the contract's primitive
    folders and shell files are exempt. Silent without a contract. It misses classes split across
    lines or built at runtime, CSS files and Bash writes. Silence it with `CC_DESIGN_CONTRACT=off`.

## Component reuse

`scripts/component-reuse.mjs` reads a React (`.tsx`/`.jsx`), Vue, Svelte, Blade or HTML project, with
no dependencies and nothing installed, and prints a ranked report (`--json` for one object). Its paths are
relative to the nearest directory at or above the scanned one that holds `package.json` or `composer.json`,
whose manifest also names the stack; a directory git ignores is read when you name it:

```bash
node "${CLAUDE_PLUGIN_ROOT}/scripts/component-reuse.mjs" .               # the full report
node "${CLAUDE_PLUGIN_ROOT}/scripts/component-reuse.mjs" . --inventory   # only the component table (--top K: the K most used)
node "${CLAUDE_PLUGIN_ROOT}/scripts/component-reuse.mjs" src --min-size 6 --top 5
```

- **Inventory**: every component with its props and how often it is used: exported React components (from
  destructured params or their props type, `cva` variant keys included), Vue SFCs (`defineProps` or a `props`
  option), Svelte (`export let` or `$props()`), Blade components under `resources/views/components` as
  `<x-name>` with their `@props`.
- **Repeated markup**: element trees of four or more elements (`--min-size`) that match in tag structure and
  classes, with text and attribute values set aside, in two files or three places. Each comes with a proposed
  name, the props an extraction needs (the text and attributes that differ between copies) and the lines it
  would save. Markup that is already an existing component's own becomes "use `<X>`"; several components
  rendering the same markup become "merge".
- **Repeated class strings**: five or more classes in three places, in any order, grouped with their near
  variants and offered as a `cva`/`tv` variant when the project has one of those libraries.
- **Near-duplicate components**: pairs that share 80% of their markup shape.
- **Where components live**: up to three directories per framework, each with its `kind`, so an extraction
  lands beside components of its own framework.

`/ui-ux:reuse` turns the report into extractions, and `/ui-ux:build` hands its worker the inventory with the
rule to reuse or extend an existing component before creating one. **Standing: gate** for the inventory (React,
Vue, Blade), `extract` candidates and their props, class strings, each directory's framework, the manifest read
from the project root and `--inventory --top` (`scripts/__tests__/component-reuse.test.sh`); **recorded** for
Svelte, `reuse`, `merge`, near-duplicates and `--min-size`, which no case runs. Whether an extraction is right is
agent-graded. **Limits:**
markup built in plain `.js`/`.ts` files or render functions, uses through renamed imports, class names built
at run time and Blade class-component props are not seen; files over 512 KB are skipped.

## The contrast checker

`scripts/contrast.mjs` measures every ink/accent/status/chart pairing in a token
block against its WCAG 2 threshold — exit 0 clean, exit 1 with the failing pairings
listed, exit 2 when it resolved no token at all:

```bash
cd <project root> && node "${CLAUDE_PLUGIN_ROOT}/scripts/contrast.mjs"
CRAFT_TOKEN_SOURCE=path/to/tokens.css node "${CLAUDE_PLUGIN_ROOT}/scripts/contrast.mjs"
```

`/ui-ux:theme` runs it on the accepted token set before it offers the diff;
`/ui-ux:audit` runs it whenever a token source exists and folds each FAIL in as an
SC 1.4.3 / 1.4.11 violation.

**It is a byte-identical twin of `plugins/craft-layer/template/craft-gates/contrast.mjs`**,
held in step by `pc_twin_files` in `scripts/lib/plugin-checks.sh` (**gate** — it
checks SAMENESS, not correctness; two identically wrong copies pass). craft-layer
owns the original and needs ui-ux, never the reverse, so before this copy
existed a ui-ux install without craft-layer reached no
contrast checker at all while three documents promised one.

**Two honest limits.** It reads `oklch()`, hex, `rgb()`, `hsl()` and bare
HSL-triplet values in CSS custom properties, light from every `:root`/`html` rule
and dark from every `.dark`, `[data-theme=dark]`, `[data-mode=dark]` or
`prefers-color-scheme: dark` rule; a translucent colour is composited over its
surface. A token whose value is `var()`, `color-mix()` or a named colour, a token
declared in `@theme`, and a Bootstrap Sass target are *not measured*, never a pass,
and a build with no dark rule gets no dark verdict. And it
grades the TOKEN BLOCK, not the rendered page — text over an image, a gradient, or
a colour written straight into a class string is outside what it can see.

## The rendered axe run

`scripts/axe-run.mjs` loads a URL or a local HTML file in Chromium and runs axe-core's
WCAG 2.0–2.2 A/AA rules on it: one line per failing element (rule id, impact, WCAG
tags, quoted selector, help URL), or one JSON object with `--json`:

```bash
cd <project root> && node "${CLAUDE_PLUGIN_ROOT}/scripts/axe-run.mjs" http://localhost:5173/checkout
npx vite preview &   # built output needs a server: serves dist/ on http://localhost:4173
node "${CLAUDE_PLUGIN_ROOT}/scripts/axe-run.mjs" --json http://localhost:4173/
```

A local file works for hand-written HTML. Built output does not: over `file://` a bundler's
root-absolute `/assets/…` URLs miss and a module script is blocked, so the page renders
empty and unstyled. The run then exits 4 and names each failed script or stylesheet,
rather than passing an empty page. Serve the build (`vite preview`, or any static server)
and give the URL.

It uses only what the project already has, resolved from its `node_modules`:
`playwright`, `@playwright/test`, `playwright-core` or `puppeteer`, and `axe-core`
(directly, or through `@axe-core/playwright` / `@axe-core/puppeteer`). It installs
nothing. Exit 0 clean, 1 violations, 2 usage, 3 a missing piece (stderr names it),
4 the page, one of its scripts or stylesheets, or axe failed. When the project's
Playwright has no matching Chromium, `AXE_RUN_CHROMIUM=<path>` points it at a Chrome or
Chromium already on the machine. `/ui-ux:audit` runs it as its rendered pass, and its static checklist still runs.

**Standing: gate where run.** The exit codes are mechanical and
`scripts/__tests__/axe-run.test.sh` pins them; its browser cases SKIP where no Chromium
launches, and CI has none. **Limits:** axe tests a minority of WCAG (not keyboard flow,
screen-reader output or meaning). It sees one 1280×800 light render at the load event,
so hover, open menus, data fetched later and dark mode are not seen. It does not test
iframe content; it prints `N iframe(s) not tested` (`framesSkipped` in JSON). A page that
rewrites `window.axe` can forge the result; the fields it prints off their usual shape
come out JSON-quoted.

## Evals

`evals/` holds cases of different kinds (count them: `ls -d evals/*/`). Run them with the
write grant:

```bash
claude plugin eval ./plugins/ui-ux --ablation with-without --runs 5 \
  --allow-tools Write Edit --no-publish --trust-plugin
```

`marquee-carousel-pause` writes files, and `Write`/`Edit` are gated tools the runner will
not hand a plugin without the grant: without it the suite still loads and then declines that
case, so a clean-looking run has measured nothing. The others declare only
`Read, Glob, Grep, Skill`. No `--scaffold` is needed. `--max-cost-usd 0` load-checks the suite for free, which
is what `scripts/eval-cases.sh` does in CI; nothing runs a model there.

- **`a11y-older-criteria`** has headroom: a checkout form whose easy defects are
  already fixed, leaving SC 1.3.5 (`autocomplete` tokens) and SC 4.1.3 (a live region
  that must already be in the DOM before the message arrives). The control arm is
  expected to call it clean.
- **`design-tokens-control`** is a **removal measurement**, and by the
  repository's own ceiling rule (`.claude/rules/evals.md`) a case whose control passes can never show a skill helping. That is
  what it is for. `rationale/stack-skill-baselines.md` recorded the css3 control
  producing a token scale unaided, and the 2026-09-22 panel proposed deleting
  `design-tokens` on that neighbouring evidence. **`design-tokens` is removed only if
  the measured delta is zero** — and the two paragraphs and the motion-source rule the
  control did NOT produce have already moved into `theming-system`, so the removal
  would lose nothing. Until the run happens the skill stays.

- **`marquee-carousel-pause`** asks for a logo marquee and an auto-advancing carousel; a
  pass needs a visible pause control on both (SC 2.2.2) and the duplicate marquee track hidden
  from assistive technology. Its `case.yaml` records a 2026-09-26 run, 5 runs per arm, deterministic
  re-grade: control 3/5 on the marquee pause control, 5/5 carousel, 5/5 duplicate hidden; with
  ui-ux 5/5 on all three. The case notes that the haiku judge scored correct with-arm files 1/5,
  so check scores against `--keep-temp` traces.

The `a11y-older-criteria` and `design-tokens-control` deltas are not measured. State the run count and the vote spread with a number or
do not state the number.

## Pairs well with

- **taskmaster** — its visual-decisions skill uses the same always-live mockup
  pattern for layout/flow choices
- **A live component registry** — the stack skills here read component APIs from a
  registry MCP rather than from memory: shadcn's own server (`npx shadcn@latest mcp init --client claude`)
  and ReUI's hosted one (`https://mcp.reui.io`, one-time browser sign-in). Neither is
  shipped by this marketplace; `/stack-scan:suggest` prints the install line when the
  manifests show the stack. <!-- removed-ok --> (design-studio, retired 2026-09-14,
  used to declare them.)
- **web-dev** — component-logic review (React and Vue 3) alongside the visual layer

## History

Generic CSS3/Grid/Flexbox/Bootstrap skills were removed after baseline tests showed the
model covers them unaided — see rationale/stack-skill-baselines.md.

The component-library skills moved to `ui-libraries` on 2026-09-26, when ui-ux reached
the marketplace's per-plugin prose cap. The suites that used to bring both were retired
the same day.
