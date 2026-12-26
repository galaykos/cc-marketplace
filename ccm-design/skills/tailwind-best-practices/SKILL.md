---
name: tailwind-best-practices
description: Use when writing or reviewing Tailwind CSS — utility classes, class order, `@apply`, arbitrary values, dark mode, `tailwind.config.js` vs v4's CSS-first `@theme`/`@custom-variant`/`@source`, and the v4 utility renames (`shadow-sm`, `rounded`, `outline-none`, `ring`, `bg-opacity-*`). Colour values are shadcn-theming; scales are design-tokens.
---

> Last verified: 2026-09-26 — https://tailwindcss.com/docs/upgrade-guide — npm:tailwindcss@4.3

## Resolve the major from the CSS, not from `package.json` alone

Read the entry stylesheet before advising. It is the only signal that cannot lie:

- `@import "tailwindcss";` → **v4**. `@tailwind base/components/utilities;` → **v3**.
- **A `tailwind.config.js` on disk does NOT mean v3.** v4 no longer detects it; a v4
  project can still load one with `@config "../../tailwind.config.js";`. Grep for
  `@config` before concluding anything from the file's existence.
- Build wiring moved: v4 uses `@tailwindcss/postcss`, `@tailwindcss/vite`, or
  `@tailwindcss/cli`. A `tailwindcss` entry in a PostCSS plugin list is v3 wiring.

## The v3 answers that land nowhere on v4

Each row is a remedy the corpus still recommends and v4 does not have. Recommending
one produces a confident edit that changes nothing — the expensive failure here.

| The v3 answer | On v4 |
|---|---|
| `tailwind.config.js` → `theme.extend` | not read unless `@config` names it; tokens live in `@theme { --color-brand: … }` in CSS |
| `darkMode: 'class'` in the config | `@custom-variant dark (&:where(.dark, .dark *));` in CSS — data-attribute form: `@custom-variant dark (&:where([data-theme=dark], [data-theme=dark] *));` |
| `content: [...]` globs | automatic detection; `.gitignore`d files, `node_modules`, binaries, CSS files and lockfiles are skipped. Add a path with `@source "../node_modules/@acme/ui";` |
| `safelist: [...]` in the config | unsupported key; use `@source inline("underline")`, with variants as `@source inline("{hover:,focus:,}underline")` |
| `corePlugins` / `separator` | unsupported keys — no replacement, drop the requirement |
| `theme('screens.xl')` in CSS | `theme(--breakpoint-xl)`, or read the variable directly: `var(--color-red-500)` |
| `.btn` under `@layer components`/`utilities`, used as `hover:btn` | `@utility btn { … }` — v4 uses native cascade layers, so a class under `@layer` is plain CSS and takes no variants |
| `plugins: [require("@tailwindcss/typography")]` in the config | `@plugin "@tailwindcss/typography";` in CSS (a package name or a local path) |
| `bg-[--brand]` variable shorthand | `bg-(--brand)` — brackets no longer imply `var()` |

**`@apply` in a second file silently produces nothing on v4.** A CSS module, a
`<style>` block in a `.vue`/`.svelte` file, or any stylesheet other than the entry one
is compiled on its own and knows no utilities. It needs an explicit reference:

```css
@reference "../../app.css";
h1 { @apply text-2xl font-bold; }
```

Without it the rule compiles clean and the element is unstyled — no error to grep for.

## The renames, and which are loud

`outline-none` → `outline-hidden`, `flex-shrink-*` → `shrink-*`, `flex-grow-*` →
`grow-*`, `overflow-ellipsis` → `text-ellipsis`, `decoration-slice`/`-clone` →
`box-decoration-slice`/`-clone`, and every `*-opacity-*` utility
(`bg-opacity-50`) → the modifier form (`bg-black/50`). These are loud: the old name
generates no CSS, so the effect is visibly absent.

**The scale shift is the quiet one.** v4 renamed the bare and `-sm` steps of five
families, so a v3 class string still compiles and renders a DIFFERENT value:

| v3 | v4 |
|---|---|
| `shadow-sm` / `shadow` | `shadow-xs` / `shadow-sm` |
| `rounded-sm` / `rounded` | `rounded-xs` / `rounded-sm` |
| `blur-sm` / `blur` | `blur-xs` / `blur-sm` |
| `drop-shadow-sm` / `drop-shadow` | `drop-shadow-xs` / `drop-shadow-sm` |
| `backdrop-blur-sm` / `backdrop-blur` | `backdrop-blur-xs` / `backdrop-blur-sm` |
| `ring` (3px) | `ring-3`; bare `ring` is now 1px |

So `shadow-sm` copied from a v3 answer into a v4 file is not an error, it is a
one-step-lighter shadow, and `ring` is a third of the width it used to be. Flag these
by NAME when a diff mixes eras; no build output will.

Three more defaults changed without a rename, so v3 markup compiles and behaves differently:

- **`border` and `ring` default to `currentColor`** (v3: a light gray border, a blue ring). A bare
  `border` now draws in the text colour. Pair every `border-*`, `divide-*` and `ring-*` with a colour
  utility, or add the upgrade guide's base-layer rule that restores the v3 border colour.
- **`hover:` applies only under `@media (hover: hover)`.** On a touch-only device a hover-revealed
  control (row actions, a card's menu) never appears on tap; give it a visible or `focus-within:` route.
- **Stacked variants read left to right**: v3's `first:*:pt-0` is v4's `*:first:pt-0`.

Standing: recorded — no check reads a class string for these.

## Migrating v3 → v4

1. **Ask the user for the browser floor first.** v4 (the current major) targets Safari 16.4+,
   Chrome 111+ and Firefox 128+; a product whose visitors use older browsers stays on v3.4 (the
   `v3-lts` npm tag). Not migrating is one of the answers.
2. **On their yes, run `npx @tailwindcss/upgrade` on a new branch** (it needs Node 20+). It updates dependencies,
   moves the config into CSS and rewrites template classes; then review the diff and the rendered
   pages for the quiet rows above, which compile clean either way.
3. **Check the second stylesheets**: every CSS module and `<style>` block using `@apply` needs its
   `@reference` line.

Standing: recorded — the order is advice; the upgrade tool is the only automated step.

## What holds on both majors

- **Complete class strings only.** The compiler scans source text, so
  `` className={`bg-${color}-600`} `` generates nothing. Use a lookup map of whole
  strings (`{ blue: "bg-blue-600 hover:bg-blue-500" }`). On v4 the escape for a string
  that genuinely cannot be static is `@source inline(...)`, not a config safelist.
- **A repeated arbitrary value is a missing token.** `w-[137px]` once is a one-off;
  twice is `@theme` (v4) or `theme.extend` (v3). The scales themselves are
  `design-tokens`; the colour values are `shadcn-theming`.
- **Class order belongs to the formatter.** Do not review or sort it by hand: hand-sorting is the
  noisy-diff source, not the fix. A project without `prettier-plugin-tailwindcss` gets the offer
  to add it (order settles itself; the first run touches many files).

## RTL: logical utilities, not physical ones

`ml-`/`pl-`/`left-`/`text-left` mirror nothing when the direction flips; the logical
forms mirror for free. `ml-*`/`mr-*` → `ms-*`/`me-*`, `pl-*`/`pr-*` → `ps-*`/`pe-*`,
`left-*`/`right-*` → `start-*`/`end-*`, `text-left` → `text-start`, same shape for
`rounded-l-*` and `border-l-*` — and `dir` on `<html>`, without which none of it
mirrors. Physical utilities stay only where the direction is physical.

## Defer rule

- Colour values, ramps, light/dark token blocks → `shadcn-theming` (it owns the v3 HSL
  vs v4 oklch split; do not restate it here).
- Spacing, type, radius, elevation and motion SCALES → `design-tokens`.
- Component structure in `components/ui/` → `shadcn-best-practices`; any other
  library → `ccm-design:component-libraries`.
- Contrast, focus visibility and target size → `/ccm-design:audit`.

## Anti-patterns

Named for citing in a review; each rule is stated once above.

- **Config-file advice to a v4 project** — a `darkMode`, `content:` or `safelist` edit
  with no `@config` line in the CSS.
- **Unreferenced `@apply`** — in a `<style>` block or CSS module, silently producing nothing.
- **Mixed-era scale names** — v3 `shadow`/`rounded`/`ring` left in a v4 file.
- **Colourless `border`** — a bare `border` or `ring` on v4, drawn in the text colour.
- **`@apply` clusters** standing in for a component.
- **Physical-direction utilities** — `ml-`/`left-`/`text-left` in an RTL-capable app.

Config keys, variant syntax and utility names move between majors; check
https://tailwindcss.com/docs for the installed one rather than recalling either.
