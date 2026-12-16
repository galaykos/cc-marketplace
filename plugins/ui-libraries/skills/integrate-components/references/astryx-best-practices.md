## Installation and imports

- Install set: `@astryxdesign/core @stylexjs/stylex @astryxdesign/theme-<name> @astryxdesign/cli`
  (the getting-started page puts the CLI in `dependencies`), then `npx astryx init`, which
  runs the CLI just installed. Three global CSS imports are mandatory (`reset.css`,
  `astryx.css`, the theme's `theme.css`) in the documented `@layer` order — a
  screen that "renders unstyled" is nearly always a missing import.
- Subpath imports, never a barrel: `@astryxdesign/core/Button`,
  `@astryxdesign/core/Layout` for the stack/grid primitives, `Theme` from
  `@astryxdesign/core`, `defineTheme` / `useTheme` from
  `@astryxdesign/core/theme`. The CLI prints the exact import for the
  installed version.
- `astryx doctor` before debugging a setup by hand; `astryx upgrade --list`
  before a version bump — codemods exist for the breaking changes.

## Component and template selection

- Before composing, run the docs' own order: `astryx template --list` →
  `astryx template <name> --skeleton` → `astryx component <Name>`. A template
  (`login-split`, `settings-sidebar`, `ai-chat`, `shell-side-nav`, …) is an
  owned-code starting layout; pick the closest one before laying out a page
  from primitives.
- Browse the eleven categories (Action, Chat, Container, Content, Feedback &
  Status, Form Controls, Layout, Navigation, Overlay, Table & List, Utility)
  and pick the closest component before composing a custom one. Hand-rolling
  a dialog, menu, bottom sheet or table next to the shipped one is the
  classic failure.
- Utilities and hooks are part of the system (`VisuallyHidden`, the focus
  and theme hooks listed by `astryx hook`) — reach for them before writing
  bespoke a11y or theme plumbing.
- Deep customisation goes through `astryx swizzle <Component>`, which copies
  the source into the project as owned code. That is the sanctioned eject;
  editing `node_modules` is not. Swizzled source is raw StyleX: with no StyleX
  compiler it renders unstyled and silent (Next.js App Router needs an SWC
  transform, not the Babel plugin).

## Review checklist

- React ≥ 19 and the installed `@astryxdesign/core` version stated; props
  checked against the CLI or docs for that version — no from-memory props.
- Three global CSS imports present, `@layer` order intact.
- Existing component, hook or template used where one exists; custom
  compositions justified in the diff; swizzled copies named as such.
- Subpath imports; no barrel, no deep private-path imports.
- One root `Theme`; dark mode via token tuples, both modes verified.
- Overrides at usage sites in the documented order; nothing patched in
  library output; no `!important`, no hardcoded values.
- No second design system on the same surface without a recorded decision.

## Anti-patterns

- **React 18 adoption** — the peer range is 19+; there is no compat build.
- **Missing CSS trio** — components render unstyled, then get "fixed" with
  hardcoded values.
- **Hand-rolled twins** — a modal, menu, table or wizard beside the shipped
  component or template.
- **Class-toggled dark mode** — a `dark` class or `data-theme` attribute on
  a system that switches by token tuples.
- **Compiled-CSS patching** — editing library output instead of `xstyle`,
  the bridge, `className`, or `swizzle`.
- **Two design systems, one view** — Astryx + shadcn mixed without a boundary
  or a recorded decision.
