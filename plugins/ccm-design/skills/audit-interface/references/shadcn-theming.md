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

## Dark mode is a second design, not an inversion

- Background near-black but not black: oklch lightness ~0.13–0.16 keeps depth.
- Accents LIGHTEN and often drop a little chroma in dark mode — the same
  primary that worked on white vibrates on near-black.
- Elevation flips from shadows to borders/lighter surfaces; `card` sits a step
  above `background`, not equal to it.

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
  theme is applied, offer as a selectable choice: "Review the flagged
  components now (Recommended)" / "Skip".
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
