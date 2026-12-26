# The page contract

What every artifact page holds before `dk.sh bundle`, what it may use, and the checklist to run.
*Standing: agent-graded. The session applies it; `dk.sh check` gates only what its checks
find.*

## What a page must have

- **A title and one h1.** `<title>` and a single `<h1>` that name what the page is about.
- **A summary first.** Two to four sentences or a short list under the h1: the finding, the decision
  asked for, the number that matters. Detail follows it.
- **Landmarks.** `<main>` around the content (the shell has it), a `<section>` with a heading for
  each part, `<header>` or `<nav>` only when the page has one.
- **The shell's tokens.** Colours, type, radius and spacing from `assets/page-shell.html`'s `:root`,
  or the project's design system: `var(--ink)`, `var(--accent)`, never a colour the shell does not
  define.
- **Contrast.** Text at 4.5:1 against its background, large text and the marks a reader must see at
  3:1.
- **A print and a dark scheme that hold.** The shell's `prefers-color-scheme: dark` tokens and its
  print rule; nothing legible in one scheme only.
- **No remote assets.** Every image, font, style and script inlined or beside the source; a host the
  page needs shows as a `network:` line, is kept only when the user agreed to it, and the reply names it.
- **Text as text.** No words inside an image; a chart's or a diagram's labels are SVG text.
- **Numbers formatted and dated.** A unit on every number, thousands grouped, one precision per
  column, and "as of <date and time>" with the command or source that produced them. Never chart a
  number this session did not pull.

## What a page may use

- **Saved state** (`localStorage`, kept by the preview server): `references/patterns.md` "6. Saved state".
- **Live data** (a command declared with `dk.sh data add`): `references/patterns.md` "7. Live data".
- **Actions** (the page asks to send one through `fetch('/_action')`): `references/patterns.md` "5. Bring-back".
- **Notes** (the viewer's Notes button): nothing to build; the user leaves them.

## Charts

No chart library ships, and none is loaded from a host: draw a chart as inline SVG.

- An `<svg viewBox="…" role="img">` with a `<title>`, its bars, line or dots from the data, its axes
  and labels as `<text>`, its colours from the shell's tokens.
- A `<table>` with the same numbers beside or under it, the units in its headers.
- Read the `dataviz` skill when the host has it, before choosing a chart's form and colours.
- No `<canvas>` chart: `dk.sh check` and a screen reader see nothing in one.

## Component pages

A `.tsx` or `.jsx` file, or a folder holding `index.tsx`, is compiled at `dk.sh bundle` by the
project's own esbuild (never installed by design-kit). The component mounts itself into `#root`,
which the shell provides; a first line `// title: …` names the page. It imports from the project
alone: its CSS becomes a style; its images (`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`, `.svg`,
`.avif`, `.ico`, `.bmp`) and fonts (`.woff`, `.woff2`, `.ttf`, `.otf`, `.eot`) become data URLs;
the `.json` and `.txt` files it imports are inlined too, so import only what you would publish, and
no other kind of asset. An import from a URL fails the bundle. With no esbuild in the project the
bundle stops and says so: ask whether to add it to the project (a dev dependency; the component stays
as written) or write the page as HTML (nothing to install; the component is rewritten). An HTML page's `<script type="module">` is never
compiled: each import it holds is printed as `unresolved-import:`, so inline that code or write the
page as a component.

## Interactions

- Every control reachable by keyboard, in reading order, with a visible focus ring.
- Motion only behind `prefers-reduced-motion: no-preference`; nothing moves by itself past 5 s.
- Each control named by its visible text or a label.

## Before dk.sh bundle

1. One h1, a summary under it, landmarks.
2. Every number with its unit, and an as-of date with its source.
3. Every chart and diagram an inline SVG with text labels and a caption: a chart and a hand-built
   diagram in a `<figure>` with a `<figcaption>`; a rendered Mermaid figure has none and counts as
   captioned by its source kept in `<details>` and the sentence before the fence saying what it
   shows; every chart with its table.
4. No remote asset the reply does not name.
5. Read the page once in dark and once printed; `dk.sh check` renders light and dark.
