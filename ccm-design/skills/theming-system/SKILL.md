---
name: theming-system
description: Use when a concept must become a coherent token SYSTEM — surface/ink/accent tiers, the three-role accent split, a reserved status palette, a theme-derived chart palette, light/dark duality — as ROLES and derivation rules for /ccm-design:theme. Never ships a colour, hex, or token value.
---

## What this decides

This skill owns HOW a concept becomes a coherent token SYSTEM — the surface/ink/accent
tiers, the three-role accent split (display · fill · text/mark), a reserved status palette, a chart palette
tied to the theme, and a light/dark duality — derived as ROLES and rules that are correct
by construction. It does NOT generate the values, re-teach a ramp, or ship a theme. Those
jobs belong to neighbours:

- `/ccm-design:theme` — generates the token VALUES and the live preview from the theme brief
  this skill fills; it owns value generation, this skill owns the coherent direction.
- the `design-tokens` skill — the token SCALES (spacing, radius, type,
  the numeric ramps a value is stepped along); this skill sets ROLES on top, not scales.
- the `shadcn-theming` skill — the palette + dark-mode GENERATION
  mechanics (accent lightening, the elevation shadow↔border flip, card-above-background).
- `dataviz` (an external host skill, cited by NAME only — it is not in this repo) — the
  categorical/sequential chart-colour rules and the runnable palette validator.
- `ccm-design:design-research` — mines the mood into a theme
  brief; theming-system derives the coherent SYSTEM that brief carries into generation.

The net-new value here is the derivation: turning a concept + its mood into a token SYSTEM
of roles and contrast rules, so a build passes the existing accent-contrast gate
(`parts/ui-ux/scripts/contrast.mjs`, run by `/ccm-design:theme` and `/ccm-design:audit`) and the
`dataviz` validator BY CONSTRUCTION rather than in an audit. This skill adds no checker.

Where it applies: the derivation lands in the theme brief `design-research` emits at the
craft flow's research step, so the token-system direction is CARRIED into `/ccm-design:theme`
with no new command step — the vehicle is a token-system-direction slot in that brief, not
dead docs. Reach for this whenever a concept needs to become a coherent, contrast-correct
token system rather than a recoloured default.

## Derive the system, in order

Take each step in turn; each routes to the reference that owns its derivation:

1. **Name the tiers** — surfaces (base/raised/sunken/line), ink (primary/secondary/
   tertiary), accent (display + fill + text/mark), each a TIER with a ROLE, and map the
   concept's mood to their RELATIONSHIPS (chroma, contrast step, warmth). → `references/token-tiers.md`.
2. **Reserve status, derive chart** — a reserved status palette (good/warn/serious/critical,
   never reused for a data series) plus a chart palette DERIVED from the theme ramps, not
   bolted on; defer categorical/validator rules to `dataviz`. → `references/status-and-chart-palette.md`.
   **This runs before the accent** because status is a fixed semantic ladder the product
   inherits and the accent is free — the free thing is constrained by the fixed one. Deriving
   the accent first and reserving status after is how an accent ends up sitting between two
   status roles, which no amount of lightness work later can fix.
3. **Derive the accent** — first constrain the HUE (separation from every reserved status
   role, a viable step for all three accent tiers, forced-colours survival, not a category
   default), then derive the STEPS: on a light ground a darker step for small text and marks
   and a darker fill for text set on it; on a dark ground the relationship inverts. This is
   the single home of the accent split. → `references/accent-system.md`.
4. **Ask about the modes, then design each one** — light and dark both, or one polarity, is the
   user's pick; every mode that ships is stepped from the ramps (never `invert()` an
   auto-flip); state when they are derived and how the duality enters the direction, and
   cite `shadcn-theming` for the generation mechanics. → `references/light-dark-duality.md`.
5. **Hand off the concept** — pack the token-system direction (metaphor · voice · mood →
   role relationships) into the slot the theme brief carries into `/ccm-design:theme`, so the
   generated system EXPRESSES the concept, not a recoloured default. → `references/concept-to-tokens.md`.
6. **Ask about the interchange format** — whether the generated system is also written in the
   W3C DTCG token format (it can reach Figma, a second platform or a second brand; one more file to
   keep in step) or stays CSS only. The direction records the answer and, on a yes, which roles map
   to which token groups. → `references/token-interchange.md`.

Standing: recorded — one pipeline, concept → roles → values → stack; the neighbour
list above is the whole split. The craft flow drives this skill through
`/ccm-design:research` and `/ccm-design:craft`.

## The two seam rules

Both apply to this skill and every reference it routes to:

- **Ratio-is-a-rule, not a value.** A contrast ratio (`≥4.5:1` for small text, `≥3:1` for
  marks and large text) stays in the derivation — it is what makes the split reviewable.
  A colour value — a hex code, an `oklch`/`hsl`/`rgb` scalar, or a named colour used as a
  value — does not. The kill-trigger fires on values, never on ratios, and no other number
  belongs in the direction either.
- **Tiers name, accent-system derives.** `references/token-tiers.md` NAMES the accent roles
  (display + fill + text/mark, as tiers with roles). `references/accent-system.md` DERIVES the
  contrast STEPS between them (hue constraints first, then the split). Tiers name; accent-system derives —
  so the two files never duplicate or contradict the same accent.

## Hierarchy the scale cannot give

`design-tokens` owns the numeric scales a value is stepped along. Three rules about them
are ROLE rules — relationships, not steps — so they are derived here:

- **A UI scale is not a display scale.** A 1.25 type ratio topping out around 2.5× body
  produces a heading, not a display size, which is why a page built strictly from one
  reads as competent and forgettable. A hero, section opener or statement moment takes its
  largest step from a separate DISPLAY tier, set tight (line-height ~0.9–1.05) with
  negative tracking and fluid via `clamp()` so it holds at phone width. Marketing and
  editorial surfaces owe one unless the concept drew *Type recedes* or *Documentary
  plainness* (the concept deck's type-role axis); app shells and dense data surfaces
  legitimately do not — say which this is.
- **Scale membership is not hierarchy.** Every size being a legal step makes a page
  internally consistent and visually flat. Consistency is the floor; CONTRAST between
  steps is what the reader sees. State the display-to-body ratio the brief asked for, as
  a rule the way a colour ratio is, and check the built page against it.
- **One motion source, CSS and JS alike.** Duration and easing are published as CSS
  variables and JS animation libraries read the SAME ones — `getComputedStyle` or exported
  constants — so two components animated in different sessions land on the same curves,
  because the token is the only place a curve lives.

The static type CONTRACT the display tier meets once real fonts arrive — fluid `clamp()`,
`text-wrap`, optical sizing, WOFF2 subsetting, `font-display`, metric-compatible
fallbacks, the licence trap — is written once, in 
`${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/type-system.md`. Read it there rather than rebuilding it.

## The kill-trigger

If this skill emits a specific colour, a hex, an `oklch`/`hsl`/`rgb` scalar, or a named
theme, it has become a shipped theme — stop and re-scope to token TIERS + derivation RULES
(roles + relationships, not values). Contrast ratios are rules and stay; a starter palette,
an example hex, or a proper-noun theme name is the trigger. The mechanism ships a
theme-BUILDER and its rules, never a built theme.

## References

- `references/token-tiers.md` — the token-system SHAPE: surface/ink/accent tiers as ROLES,
  and how the concept's mood maps to the tier relationships (incl. the console register).
  NAMES the accent and signal roles.
- `references/accent-system.md` — the accent HUE constraints (status separation) + the three-role DERIVATION,
  the single owner of the darker-text-step / accent-fill split and its contrast steps.
- `references/light-dark-duality.md` — the DUALITY requirement: both modes stepped from the
  ramps (never auto-flip), where it applies, when to derive them, how it enters the direction;
  cites shadcn.
- `references/status-and-chart-palette.md` — the reserved status palette (net-new), the
  lifecycle axis, the categorical tag family, and the theme-derived chart palette; cites
  `dataviz` for categorical rules + the validator.
- `references/concept-to-tokens.md` — the handoff CONTRACT: the token-system-direction
  payload the theme brief carries into `/ccm-design:theme` so the system expresses the concept.
- `references/token-interchange.md` — the W3C DTCG serialization decision: what the format
  requires, how the tiers/split/duality/status map onto it, and the component-tier cost.

## Anti-patterns

- **Shipping a value, or stripping a ratio** — both break ratio-is-a-rule above: values
  are forbidden, ratios must survive. Either one is the kill-trigger.
- **Two accent owners** — deriving the split in `token-tiers.md` AND `accent-system.md`;
  tiers NAME the roles, accent-system DERIVES the steps — one home, no contradiction.
- **A bolted-on chart palette** — chart colours picked independent of the theme rather than
  derived from its ramps; the chart palette is part of the system, not an afterthought.
- **Re-teaching a neighbour** — restating `/ccm-design:theme` generation, `design-tokens` scales,
  `shadcn-theming` dark-mode mechanics, or `dataviz` colour rules instead of citing them.
- **A new coherence gate** — adding an audit checker for what this derives; the existing
  accent-contrast gate (`parts/ui-ux/scripts/contrast.mjs`) and the `dataviz` validator already verify it.
  This skill has no gate.
- **Folding this into design-research** — re-owning the coherent derivation inside the
  mining skill; design-research MINES and briefs, theming-system DERIVES the system it carries.
