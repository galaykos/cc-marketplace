## Installation and imports

- Core: `@mui/material` plus the Emotion peers (`@emotion/react`,
  `@emotion/styled`). Icons are a separate package (`@mui/icons-material`).
  Advanced components (Data Grid, Date Pickers, Charts, Tree View) live in
  `@mui/x-*` and are versioned apart, with a paid tier for some.
- Import one level deep, never deeper: `import Button from '@mui/material/Button'`
  or `import { Button } from '@mui/material'`. Deep private paths
  (`@mui/material/Button/ButtonBase`) were removed in v7; `styles` helpers come
  from `@mui/material/styles`.
- Next.js App Router needs `@mui/material-nextjs` (App Router cache provider) so
  Emotion styles stream correctly; do not hand-roll the registry.

## Styling and customisation

- Order of preference: theme `components` overrides for repeated changes →
  `styled()` for a reusable variant → `sx` for a one-off at the usage site.
  A `sx` block copy-pasted onto five instances is a theme override in disguise.
- `slotProps` and `slots` customise inner parts (`input`, `paper`,
  `transition`, `backdrop`); the `*Props`/`*Component` props they replaced were
  deleted across v7–v9. System shorthand props (`mt={2}` on `Box`, `Stack`,
  `Typography`) are gone in v9 — put them in `sx`.
- Layout: `Grid` is a 12-column flexbox layout with `size={{ xs: 12, md: 6 }}`
  (v7+); `GridLegacy` existed for one major and is removed in v9. `Stack` for
  1-D flow, `Box` as the styled `div`.
- Pigment CSS (zero-runtime) remains alpha and opt-in; Emotion is the default
  and the safe assumption unless the project already wires Pigment.

## Review checklist

- Installed majors resolved for `@mui/material` AND `@mui/x-*`; APIs checked
  against the docs for those majors.
- Imports one level deep; icons from `@mui/icons-material`.
- Tokens in the theme; no repeated `sx` literals that belong in `components`.
- `cssVariables` on; `theme.vars` + `applyStyles` instead of `palette.mode`
  branches; both colour schemes rendered.
- `slotProps`/`slots` over class-selector reach-ins; no removed `*Props` props.
- No second design system on the same surface without the user's recorded decision.
