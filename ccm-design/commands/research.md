---
description: Turn a product or reference into buildable design direction — pattern mining handed to /ccm-design:theme and /ccm-design:build.
argument-hint: [product-or-reference] [--hands-off]
---

Invoke the `design-research` skill from this plugin and turn $ARGUMENTS (a product to
design, or a reference site/app to draw from) into buildable direction. If $ARGUMENTS is
empty, ask what product or reference to research before doing anything else.

**Ask first.** The direction is the user's: ask with AskUserQuestion, 2–4 options, each with what it
gains and costs, one marked (Recommended) with why. No answer or nobody there: report what was mined,
list the open questions with their options and stop. Only a hands-off mode typed in this request, or passed
on by the command that called this one, decides without them: it takes the recommended option and
says so in the brief. Strip the flag from the subject.

**Carry the concept when one exists.** `/ccm-design:craft` runs this as its step 1 after
generating a concept, so before mining, read `craft/divergence-record.md` and
`craft/offer-contract.md` from the run's working area when they are present (the craft flow
persists them there). They are inputs to step 1 below: the concept's metaphor, voice, and
signature interaction bias what mining elaborates and which defaults it breaks, and the
contract's spine slots say which sections the build task owes. Absent — a standalone run with
no prior craft step — mine unbiased and say so. A concept that never reaches these briefs
evaporates, which is the failure the craft flow's step 0 exists to prevent.

1. **Mine patterns and token direction.** Apply the `design-research` skill to pull from
   its three source lanes — live products in the same category, pattern galleries, and
   the target's own brand assets — and record, per source, BOTH the interaction/layout
   PATTERNS and the token DIRECTION (colour, type, spacing, radius, motion) as adjectives
   and references, never hex or px.
   Then **settle the direction with the user**, before either brief is written. Show what the
   sources point at and ask about each part nobody has chosen yet: colour mood, type, layout,
   density, motion energy. Each option names the source it comes from. What the request, the
   picked concept or the contract already says is not asked again. A choice easier to judge by
   eye than in words is staged first (step 4).
2. **Emit the theme brief.** Write one freeform string blending brand colour, a vibe, and any
   reference the palette should echo — this is `/ccm-design:theme`'s `[brand-color-vibe-or-reference]`
   argument. Hand it intent, not values; `/ccm-design:theme` runs its own stack detection, palette
   generation, and live preview.
   Then apply the `ccm-design:theming-system` skill to DERIVE the token-system-direction block the brief
   carries alongside that string, in exactly the shape and line set
   `ccm-design:theming-system`'s `references/concept-to-tokens.md` defines (it owns the contents — do not
   work from a summary of them). Roles and direction only, never a value. Carry the
   palette-strategy mood phrase and avoid-hues note in the brief too. Without this the block
   the brief claims to carry does not exist and `/ccm-design:theme` receives a bare vibe string.
3. **Emit the build task for `/ccm-design:build`.** Write a component/layout task naming what
   to build, where, and which mined PATTERNS to apply (grid, card anatomy, density, motion
   energy) — this is the `[what-to-build]` argument. Keep it consistent with the theme
   brief: the vibe and the patterns must describe one product, not two.
4. **Stage a choice words cannot settle.** For two layout directions or two motion energies,
   offer to show the options before the user picks: on the real-component rung of
   `ccm-work:visual-decisions`, or as inline ASCII options when ccm-work is not installed.
   Do not stage what is already picked.

When both briefs are ready:

- **Standalone invocation** — ask via AskUserQuestion: "Hand off to /ccm-design:theme and
  /ccm-design:build now (Recommended)" / "Report the briefs only".
- **Invoked as `/ccm-design:craft`'s step 1** — do not hand off, and do not ask about it. Report the
  two briefs and return; the craft chain runs `/ccm-design:theme` at its step 2 and `/ccm-design:build`
  at its step 6, with section decisions, the asset plan and the motion decisions in between.
  Building here would
  produce the page before the user has decided a single section.
- **Nobody there to answer** — report the mined direction, the open questions with their options
  and the exact next commands, and take no action unprompted.
