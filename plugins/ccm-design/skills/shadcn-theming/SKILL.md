---
name: shadcn-theming
description: Use when creating or restyling a UI colour theme — shadcn/ReUI/Aceternity CSS variables, Tailwind semantic tokens, Astryx `defineTheme()` tuples, or Bootstrap Sass variables: light + dark, contrast checks, live preview on one localhost URL.
---

> Last verified: 2026-09-26 — https://ui.shadcn.com/docs/theming — npm:tailwindcss@4

## A theme is a token set, not sprinkled colors

Colour pipeline here: `design-tokens` (SCALES) → `theming-system` (ROLES) → this skill (VALUES).

shadcn/ui theming lives entirely in CSS custom properties — a `:root` block for light
and a `.dark` block for dark. Components consume tokens (`bg-primary`,
`text-muted-foreground`); never literal colors. Creating or changing a
theme therefore means writing ONE token set — never editing `components/ui/*`
files to recolor them, never scattering hex values through pages.

## The token inventory

Every surface token ships with a readable partner — the pairing rule is the
spine of the system:

- Surfaces: `background`, `card`, `popover`, `secondary`, `muted`, `accent` —
  each with its `-foreground`.
- Action: `primary` / `primary-foreground` (the brand carrier), and `destructive`.
  - shadcn's current default theme has no `destructive-foreground`. Every current
    style draws destructive actions as `destructive` text on a 10% tint of itself.
  - So the pair to check is `destructive` against `background` and `card`, in both
    modes. The preview's alert renders exactly that.
  - The preview still reads `destructive-foreground` for its solid button, so fill it
    there. Write it to the project only when the project's CSS or components already
    read it. Legacy `new-york` puts `text-white` on a solid `bg-destructive`, and
    v3-era themes and tweakcn ship the token.
  - Standing: recorded.
- Chrome: `border`, `input`, `ring` (usually follows primary), `radius`.
- Data: `chart-1` … `chart-5` — hues spread around the wheel, same perceived
  lightness, so any subset still reads as one family.
- Shell: the `sidebar-*` group when the app has one.

A theme that skips a `-foreground` inherits one that was tuned for another
surface — that is where unreadable buttons come from.

## Pin the stack before generating anything

DETECT first, ask only what the repo cannot answer — a theme aimed at the wrong
vocabulary is written to a file the project never reads:

- `components.json` with `cssVariables: true` → shadcn names (ReUI and
  Aceternity ride the same variables — nothing extra to do). The exception is when
  the global stylesheet holds `--p-primary-*` / `--p-surface-*` tokens or imports
  `tailwindcss-primeui`. That is PrimeReact's Tailwind mode, installed through the
  shadcn CLI, and it reads `--p-*` names. Writing `--primary` there does nothing.
- A tweakcn theme or any `registry:style` item is a theme SOURCE, not a stack. Put
  its values into the preview as a candidate and check them like any other.
  `references/token-vocabularies.md` says what it writes beyond colour.
- `bootstrap` in package.json, or a `.scss` importing `bootstrap/scss/bootstrap`
  → Bootstrap: Sass `$variables`, `[data-bs-theme="dark"]`, no `-foreground`
  pairing. Read `references/token-vocabularies.md` before emitting anything.
- `tailwindcss` and no `components.json` → Tailwind with no semantic layer yet;
  the theme creates it, so say that rather than implying you are editing it.
- `@astryxdesign/core` in dependencies → Astryx: the preview decides colour,
  but the values land in a `defineTheme()` file as light/dark tuples, per
  `ccm-design:component-libraries (astryx-best-practices guide)` — do not write `globals.css` variables it never reads.
- Signals for two stacks at once (a live migration) is the one case to ask
  outright which target this theme is for.

Standing: recorded. No script reads these signals; the `--p-*` and tweakcn rows
were checked against primereact.dev and tweakcn's registry on the stamp date.

The preview is the same in every case — it decides COLOUR, not component look.
Never present it as "how your app will look"; the skeleton is generic HTML, not
your stack's components.

## Pin the format to the installed stack

Read before generating — the lockfile beats memory:

- `components.json`: `cssVariables` must be true for token theming;
  `baseColor` names the neutral scale the project started from. Then take
  `project.tailwindVersion` and `project.tailwindCss` from `npx --no shadcn info --json`
  before inferring them below; `shadcn-best-practices` (base section) says when to ask first.
- Tailwind v4 (package.json/lockfile): tokens mapped via `@theme inline` in
  globals.css, with no tailwind.config colour block. New projects write `oklch()`.
  A project upgraded along shadcn's v4 path keeps full `hsl(…)` values, so the v4
  signal is `@theme inline`, not the colour function. Write new values in the
  function the file already uses.
- Tailwind v3: tokens as bare HSL triplets (`--primary: 222 47% 11%`) consumed by
  `hsl(var(--primary))` mappings in `tailwind.config`.

Suggesting oklch to a v3 project (or config edits to a v4 one) produces a theme
that silently does nothing. Standing: recorded. These are the model's own
detection rules, checked against the shadcn theming and Tailwind v4 docs.

## Building the palette

- App shells start from the neutral base; a marketing or signature surface needs a
  deliberate GROUND — neutral base + swapped `primary` IS the accent swap. Ground and hue
  the user did not name are candidates for their pick, never settled by you.
- Express the brand as `primary` in oklch: the user's hue, then lightness ≤ ~0.55
  (light mode) so a white foreground reaches 4.5:1 — greens need ~0.50, and 0.60
  measures 3.6–4.4:1 on any hue; `ring` follows primary.
- Chroma ≤ 0.03 binds dense data surfaces; a hero ground follows the brief instead.
- Contrast floors: 4.5:1 for body text on its surface, 3:1 for large text and UI
  boundaries — check every pair, both modes, before showing anything. Standing:
  gate where run — `/ccm-design:theme` step 5 runs `parts/ui-ux/scripts/contrast.mjs` (exit 1 a pair
  fails, 2 not measured) on oklch, hex, rgb and hsl tokens; agent-graded for a
  `var()`, `color-mix()` or Sass value, which it prints as not measured, and for muted text
  on `muted` and the `sidebar-*` pairs, which it does not list.

## Dark mode is a second design, not an inversion

- Background near-black but not black: oklch lightness ~0.13–0.16 keeps depth.
- Accents LIGHTEN and often drop a little chroma in dark mode — the same
  primary that worked on white vibrates on near-black.
- Elevation flips from shadows to borders/lighter surfaces; `card` sits a step
  above `background`, not equal to it.

## The live theme preview

The decision aid the whole skill exists for — colours are judged rendered, not
as variable names:

1. Never hand-write a theme page. Copy `assets/theme-shell.html` (relative to
   this skill's directory) to `.cc-artifacts/taskmaster/mockups/theme.html` and fill its
   SLOTs. Creating that directory, drop a `.gitignore` holding `*` in if one is not
   there — the page is scratch and nothing else ignores it. The starter already carries the component skeleton (every button
   variant, a card with form inputs, a destructive alert, badges, a swatch grid,
   a chart strip), the 🎨 favicon, the `Phone 375 / Tablet 768 / Full` viewport
   axis, and the auto-reload lane — so none of that can be forgotten and the
   chrome is never restyled. Starter unreadable (broken plugin cache) is the one
   case for hand-building; say so when it happens.
2. Fill token VALUES only, into `SLOT: candidate-tokens` — light scoped to the
   section id, dark to that section's `.ts-panel.dark`. For a second or third
   candidate, duplicate the `CANDIDATE-START`…`CANDIDATE-END` section and change
   only its id and label: panel markup stays byte-identical across candidates,
   or the pick stops being attributable to colour.
3. Light and dark are BOTH on screen, always — the starter ships no mode toggle
   by design. Judge colour by comparing the two panels, never by flipping
   between them. The viewport control is the axis that does move: check the
   palette at 375 too, where a card on `background` is the whole screen.
4. Serve it on the shared preview server at `${PREVIEW_PORT:-8123}`. ccm-work installed →
   start it only through ccm-work's launcher, `bash "<taskmaster>/scripts/preview.sh"`
   (`<taskmaster>` = `${CLAUDE_PLUGIN_ROOT}/../ccm-work/parts/taskmaster` in a source checkout, else `parts/taskmaster`
   under the `installPath` of ccm-work's row in `claude plugin list --json`): it reuses this docroot's server or
   starts one with push-reload, and a server started any other way makes ccm-work's own
   start fail on a busy port (exit 4). No ccm-work → reuse a live server
   (`lsof -ti :${PREVIEW_PORT:-8123}`), else
   start `python3 -m http.server "${PREVIEW_PORT:-8123}" --bind 127.0.0.1 -d .cc-artifacts/taskmaster/mockups`
   in background Bash with `timeout: 7200000` (no python3 →
   `php -S 127.0.0.1:${PREVIEW_PORT:-8123} -t .cc-artifacts/taskmaster/mockups`) —
   the stable URL is `http://localhost:${PREVIEW_PORT:-8123}/theme.html`.
5. Iterate by rewriting the token blocks in place, re-checking the port before each round:
   from CLI 2.1.285 a background call stops at its `timeout` (30 minutes by default; from
   2.1.288 in `-p`, SDK, CI and cloud sessions only), so nothing listening → start it again
   as in step 4, same port. When the theme is accepted,
   kill the server only if this flow started it — mockups, walkthroughs, and
   diagrams share it. Stale recovery: the launcher's `preview.sh --stop` for a server it started;
   `lsof -ti :${PREVIEW_PORT:-8123} | xargs kill` only for one this flow started by hand.

## Iteration protocol

- Up to 3 candidates per round, rendered as columns in the same page — never
  serial single reveals.
- One axis per round: hue first, then chroma/warmth, then radius. Ask for the
  pick via AskUserQuestion with a tradeoff line per candidate.
- Two rounds is the budget; a third means the direction question upstream was
  never answered — go back and ask it in words.

## Applying the theme

- Read the project's current `globals.css` first; show the token diff and get a
  yes before writing — never clobber a hand-tuned theme wholesale. No answer: the
  preview stays, nothing is written.
- A project that ships one mode today gets the second only when the user says so.
- Emit the full block of each mode the user picked, and no other: `:root` + `.dark` for
  both, `:root` alone for one (v4: the file's own colour function —
  oklch unless it already holds `hsl(…)` — with the `@theme inline` mapping
  already present; v3: HSL triplets, plus any missing `tailwind.config`
  mappings). Bootstrap instead takes Sass `$variables` BEFORE the import — a
  `--bs-*`-only theme leaves Sass-compiled components uncoloured.
- Non-token colors found during the work are not silent fixes — after the
  theme is applied, offer as a selectable choice: "Run the `ui-ux-reviewer`
  agent on the flagged components now (Recommended)" / "Skip".
- For sharing across projects, the same tokens can ship as a registry-style
  JSON theme object — offer it, don't force it.

## Anti-patterns

- Recoloring by editing `components/ui/*` source or compiled CSS output.
- Dark mode via `filter: invert()` or by copying light values verbatim.
- A `primary` whose `primary-foreground` fails 4.5:1 — the commonest broken theme.
- Chart colors improvised per page instead of `chart-*` tokens.
- Picking a theme from swatches alone — judge the preview, both modes.
- Opening a new preview file/port per iteration — one URL, always live.
- Publishing the preview as a remote Artifact instead of serving it locally —
  no viewport control, no push-reload, and the unreleased palette leaves the machine.
