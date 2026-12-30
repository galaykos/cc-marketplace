---
name: design-research
description: Use when starting or restyling a UI/app build and reference designs must become buildable direction — mines live sites, pattern galleries, and brand assets for patterns and token direction feeding /ccm-design:theme and /ccm-design:build. Does not generate palettes or token scales itself.
---

# Design research

Design research is the front-half of a craft build: it turns reference designs and
real product patterns into two briefs the existing build tools already consume — a
theme brief for `/ccm-design:theme` and a component/layout task for `/ccm-design:build`. It
invents no new file format; every artefact it emits is a plain string one of those
commands reads. Its output is DIRECTION, not tokens: it decides what to build and how
it should feel, then hands generation to the tools that own it.

## Mine before you brief

Never write a brief from a single screenshot or a colour alone. A brief carrying only a
hue produces a recoloured default; craft lives in the PATTERNS — how a hero stacks, how
a card reveals, how a table breathes. Collect the sources first, extract both patterns
and token direction, then write. The full method is in `references/mining-method.md`.

## Source checklist — where to look

Pull from three lanes, not one:

- **Live products in the same category** — the 2–4 interfaces THIS audience already
  compares the target against. The brief names them; this file does not, because a
  roster here becomes the house look every build converges on. Walk flows and states,
  not just the landing hero.
- **Pattern galleries** — Mobbin, Godly, Land-book, Refactoring UI, Page Flows,
  UI Sources — for a spread of ONE pattern (pricing tables, empty states, onboarding),
  so you borrow a convention rather than copy a page.
- **The target's own brand assets** — existing marketing site, logo, brand guide,
  product screenshots, app-store listing. The brand already made colour and type
  decisions; honour them before inventing new ones.

Capture each source as a URL plus one line on WHY it earns a place — the specific
pattern or feel you are borrowing — so every brief line traces back to evidence.

## Extract PATTERNS and token direction

Every source yields two kinds of finding; capture BOTH or the brief is colour-only.

**Interaction & layout patterns** (the craft, carried into the build task):

- Layout skeleton — grid columns, hero composition, nav shape, content density.
- Component patterns — card anatomy, table/list density, form rhythm, empty states.
- Interaction — hover/focus affordances, disclosure, scroll behaviour, transitions.
- Motion — what animates, entrance vs micro-interaction, the overall energy. Judge it from
  the running page: fingerprint each motion reference's stack, capture it under reduced
  motion, record a short scroll clip. Watching a PUBLIC third-party page read-only is
  allowed; forms, sign-ins, paywalls and bot challenges stay off-limits
  (`references/mining-method.md` §2a).

**Token direction** (adjectives handed to generation, not values decided here):

- Colour — brand hue family, warmth, light/dark priority, surface chroma.
- Type — serif/sans/mono mix, display-vs-body contrast, weight range.
- Spacing & density — airy vs compact, the base rhythm.
- Radius & elevation — sharp vs soft, flat vs shadowed.
- **Accent contrast (a constraint, not just a vibe)** — the accent must clear contrast on
  every SURFACE *and* SIZE, so one bright display accent rarely suffices. The DERIVATION of
  that split (display vs fill vs text/mark, and the contrast step each role needs) is owned by
  `ccm-design:theming-system` (its `references/accent-system.md`); the brief only
  SURFACES the constraint and hands it forward — it restates no thresholds. Generation stays
  `/ccm-design:theme`; verification is a craft gate (`/ccm-design:craft-audit`).

Record direction as adjectives and references, never as hex or px — `/ccm-design:theme` and
the token scales own the exact numbers. The extraction worksheet is in
`references/mining-method.md`.

## Concept input — bias the briefs toward a concept

When the craft flow runs `creative-direction` first, this skill receives a CONCEPT
(central metaphor · editorial voice · one signature interaction) + its divergence record.
Mining is unchanged — the concept STEERS it: elaborate the metaphor and voice through the
extracted patterns, prefer patterns that express the concept, and honour the divergence
record (break the sameness-fingerprint defaults it names rather than reaching for them).
Both briefs must read as ONE concept, not a generic direction with a concept bolted on.
With no concept supplied, mine and brief without one.

## Emit two briefs

Fill the annotated templates in `references/brief-templates.md`; each names the command
that consumes it.

1. **Theme brief → `/ccm-design:theme`** — one freeform string blending brand colour, a vibe
   ("warm editorial", "high-contrast fintech"), and any reference site the palette
   should echo. This IS the `[brand-color-vibe-or-reference]` argument the command
   takes; it then runs its own stack detection, palette generation, and live preview.
   Hand it intent — never hex values or a token file.
2. **Build task → `/ccm-design:build`** — a component/layout task naming what to build,
   where, and which extracted PATTERNS to apply (grid, card anatomy, density, motion
   energy). This IS the `[what-to-build]` argument; the worker applies `design-tokens`
   and the stack best-practice skill. The theme brief carries colour; the build task
   carries structure and interaction.

Keep the two consistent: the vibe in the theme brief and the patterns in the build task
must describe one product, not two.

## When to preview

A brief encodes a decision, and the decision is the user's. When it is still open — two layout
directions, two motion energies — stage it before committing. Route the undecided fork to
the real-component rung of `ccm-work:visual-decisions`, which renders the
options with the project's own components, or ask it in words: 2–4 options, each with what it gains
and costs, one marked (Recommended) with why. Direction the user already gave goes straight to the
briefs. No answer: leave the fork open, name it in the brief, and stop before the build. Only a
hands-off mode typed in this request, or passed on by the command that called this one, decides
without them.

## Reuse map

| Concern | Owned by |
| --- | --- |
| Token scales (spacing/type/radius/elevation/motion) | `ccm-design:design-tokens` |
| Palette / theme generation, contrast tooling, dark mode | `ccm-design:shadcn-theming` |
| Accent-contrast derivation + verification | DERIVED by `ccm-design:theming-system` (`accent-system.md`), VERIFIED by `/ccm-design:craft-audit` |
| Palette + live preview from the theme brief | `/ccm-design:theme` |
| Component/layout build from the build task | `/ccm-design:build` |

Token DIRECTION belongs in the brief; token VALUES belong to those skills.

## References

- `references/mining-method.md` — the source checklist and extraction worksheet in full.
- `references/brief-templates.md` — fill-in templates for the theme brief and the build
  task, each annotated with its consuming command.
- `../creative-direction/references/redesign-preservation.md` — restyling an existing site: the
  mode, the audit before touching, and what never changes without asking.

## Anti-patterns

- **Colour-only brief** — a hue with no patterns; yields a recoloured default, not craft.
  Capture layout and interaction or do not brief.
- **Inventing a format** — a JSON "token-intent" file nothing reads. The only outputs are
  the `/ccm-design:theme` string and the `/ccm-design:build` task.
- **Deciding token values** — hand-picking hex/px in the brief instead of direction; that
  is `design-tokens` and `shadcn-theming`'s job.
- **Single source** — one screenshot mined for everything; use three lanes or it is
  copying, not researching.
- **Re-teaching the reuse skills** — restating scales or palette rules here instead of
  linking their paths.
- **Previewing the decided** — staging a direction the user already chose, or briefing one still
  open as if it were settled; preview only genuine forks.
