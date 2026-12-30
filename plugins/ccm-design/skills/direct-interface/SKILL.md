---
name: direct-interface
description: "Design and audit distinctive product interfaces, art direction, motion, typography, assets, WebGL and scroll behavior. Add ready motion effects or collect motion tokens."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Start with the user's task, the information they must compare and the dominant action. Decide what
needs to be visible in the first viewport. Pick a composition, type hierarchy and material or
imagery treatment grounded in the product. Use actual content and the project's primitives.

For a reference, describe the visual mechanism that creates the effect. An authorized saved page can
be inspected with `python3 "$S/scripts/technique-fingerprint.py" --file page.html`. Treat signatures
as clues. Record source, license and permitted use for assets. Before drawing product or object art
for a marketing hero, feature or tile by hand, read `references/render-kit.md`: Blender scene
scripts render layered WebP shots from the brand's accent and logo.

Give each motion a job. Reserve expensive 3D or scroll scenes for a moment where they explain
something. Define the static first frame, cancellation and focus behavior, reduced-motion path and a
low-power fallback. Dispose GPU resources and stop work offscreen.

Before writing a reveal, counter, marquee, magnetic button, tilt, split heading, spring or view
transition by hand, read `references/motion-kit.md`. `node "$S/scripts/motion-kit.mjs" list` names ten
primitives the project can copy and own. `node "$S/scripts/motion-tokens.mjs" <project>` finds
scattered durations and easings and proposes tokens. Show either plan before changing files.

For implementation, adapt only relevant checks from `template/craft-gates/` to the project's own
browser tests. Inspect their dependencies and configuration before use. Review real captures at
narrow and wide widths, slow loading and reduced motion. Audit hierarchy, layout shifts, legibility,
keyboard use and cost alongside visual distinctiveness.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [css scroll driven](references/css-scroll-driven.md)
- [effect pipeline](references/effect-pipeline.md)
- [interaction fx](references/interaction-fx.md)
- [kinetic typography](references/kinetic-typography.md)
- [motion kit](references/motion-kit.md)
- [page transitions](references/page-transitions.md)
- [physics motion](references/physics-motion.md)
- [product packages](references/product-packages.md)
- [render kit](references/render-kit.md)
- [threejs best practices](references/threejs-best-practices.md)
- [tier budgets](references/tier-budgets.md)
