---
name: audit-interface
description: "Build or audit a responsive interface, accessible interaction, design token system, shadcn theme or Tailwind migration."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Inspect the existing primitives, typography, spacing, breakpoints, theme entry and Tailwind major.
Use semantic tokens for surfaces, ink, focus, accents and state. Check pairs across light, dark and
high contrast, including overlays, hover and disabled states. Avoid rebuilding library interaction
logic.

Trace the primary task from loading through success, empty and failure states. Check keyboard order,
focus return, labels, status announcements, zoom, touch targets, narrow layouts, text expansion and
reduced motion. Test an actual dialog or menu while open. Capture screenshots only where useful.

For local checks use `CRAFT_TOKEN_SOURCE=path/to/tokens.css node "$S/scripts/contrast.mjs"` and
`node "$S/scripts/axe-run.mjs" <url-or-html-file>` with the project's browser and axe dependencies.
Record unsupported colors or missing dependencies as unmeasured. Automated checks cannot establish
full WCAG conformance. Prioritize by affected task, with a reproduction and concrete fix.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [a11y audit](references/a11y-audit.md)
- [design tokens](references/design-tokens.md)
- [motion best practices](references/motion-best-practices.md)
- [shadcn best practices](references/shadcn-best-practices.md)
- [shadcn theming](references/shadcn-theming.md)
- [tailwind best practices](references/tailwind-best-practices.md)
- [choreography](skills/motion-best-practices/references/choreography.md)
- [bases](skills/shadcn-best-practices/references/bases.md)
- [registries](skills/shadcn-best-practices/references/registries.md)
