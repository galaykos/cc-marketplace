## Semantic color tiering

Colors come in two tiers, and components use only the second:

1. **Primitive palette** — the raw ramp (`blue-500`, `gray-100`). Generated and tuned —
   that is `shadcn-theming`'s job; do not hand-pick these per component.
2. **Semantic tokens** — `background`, `foreground`, `primary`, `muted`, `border`,
   `destructive` — mapped onto primitives. Components reference the semantic token, never
   the primitive. This is what makes theming (light/dark, rebrand) a remap of one layer
   instead of a find-and-replace across the codebase.

A component using `blue-500` directly has broken the tier boundary; it should use
`primary`.

## Wiring tokens to the stack

- **Tailwind** — scales as tokens (`@theme` on v4, `theme.extend` on v3), consumed
  through the utilities that read them (`p-4`, `text-lg`). On v4 `--spacing` is a single
  multiplier, so an off-scale `p-13` compiles and looks like a step: review spacing by value, or
  lock the namespace — `--spacing-*: initial` (whole theme: `--*: initial`) inside `@theme`, then
  declare only the named steps, and `p-13` stops compiling. Standing: recorded.
- **CSS variables** — semantic tokens as custom properties (`--background`) so runtime
  theming works; the shadcn convention.

## Starting a token system

Pick the base unit and ratio (4px spacing, a 1.2–1.25 type ratio) — everything derives
from those two. Define the six families above as the smallest scale that covers real
needs, map semantic color onto the generated ramp (`shadcn-theming`), then wire it into
the stack. The system exists the moment arbitrary values stop appearing.

## Anti-patterns

- **Off-scale values** — `margin: 13px`, `p-[13px]`, v4's bracketless `p-13`, a font size picked
  per component.
- **Primitive colors in components** — `blue-500` instead of `primary`; theming now means
  find-and-replace.
- **Per-element shadows** — a new box-shadow per card instead of an elevation token.
- **Two systems drifting** — a Figma scale and a code scale maintained separately until
  they disagree; the code tokens are the source of truth.
- **Overgrown scales** — twelve spacing steps and nine radii nobody can keep straight; a
  scale earns its size by being small enough to hold in your head.
