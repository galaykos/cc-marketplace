# Iconography — icons as a system, not a pack

An icon set is a SYSTEM decision, not a download. Award-grade sites read as coherent because their
icons share one grid, one weight, one metaphor. This file decides the SYSTEM; it names no specific
pack (kill-trigger).

## Choose the set as a system (consistency axes)

Compare icon systems on these axes, then ask the user which one ships, two or three with licence and
look:

- **Stroke width** — one weight across the set, related to your type/UI weight.
- **Grid + optical size** — a shared px grid (16 / 20 / 24); icons optically balanced at ship size.
- **Corner + terminal style** — rounded vs sharp, consistent joins.
- **Metaphor + coverage** — one visual language, with enough coverage that you never mix two sets.
- **Fill vs stroke** — one is the rule for the set; a mixed set reads as borrowed.

A single off-the-shelf set used untouched is a sameness-fingerprint default
(`../../creative-direction/references/sameness-fingerprint.md`) — so offer it customised in
weight/grid, or with the brand-defining marks commissioned, and say what each costs.

## Deliver: icon-font vs inline-SVG vs SVG-sprite

- **Inline SVG (default)** — themeable via `currentColor`, no extra request, per-icon tree-shake.
  Best for a curated handful.
- **SVG sprite** (`<use href>`) — one cached file for many icons; good for a large in-app set.
- **Icon font** — legacy / wide reuse; ships the whole set, has a11y traps (maps glyphs to text),
  and a font licence (often SIL-OFL — see `licence-discipline.md`). Prefer SVG unless a font is
  mandated.

## Colour: technique only

Icons inherit text colour via `currentColor` — a colour-INHERITANCE technique, so an icon tints
with its context for free. Deriving the theme's token VALUES (which colour, which surface) is not
decided here — the roles are `ccm-design:theming-system`, the values `/ccm-design:theme`. This file only says "inherit, don't hardcode."

## Accessibility

A meaningful icon needs an accessible name (`aria-label` / `<title>`); a decorative icon is
`aria-hidden`; an icon-only control always needs a name. Full a11y → `/ccm-design:audit`.

## Licence

Every third-party icon set / icon font is under the licence gate (`licence-discipline.md`) — record
its class + source; an icon font's SIL-OFL obliges shipping the licence text + Reserved Font Name.
