# ccm-design

Design and build interfaces: themes, components, accessibility, component libraries, crafted landing pages with motion and rendered art, and local design boards, decks, films and artifacts.

Built by `scripts/build-ccm.py` from: ui-ux, ui-libraries, craft-layer, design-kit. Edit those plugins, not this folder.

## Commands

| Name | What it does |
|---|---|
| `/ccm-design:audit` | Audit UI code against WCAG 2.2 AA |
| `/ccm-design:build` | Build or restyle a UI component/layout via ui-ux-engineer, using stack best-practice and token skills |
| `/ccm-design:craft-audit` | Audit a crafted web app's motion and asset gates, delegating a11y and performance to their owning tools |
| `/ccm-design:craft` | Create a crafted web app (CRM, SaaS, landing page) end to end by chaining the marketplace's UI and motion surfaces |
| `/ccm-design:motion-kit` | List the craft-layer motion kit, install its primitives into this project, or audit the project's durations and easings into tokens |
| `/ccm-design:research` | Turn a product or reference into buildable design direction |
| `/ccm-design:reuse` | Find markup to turn into shared components in a React, Vue, Svelte or Blade app, pick which to extract, then have ui-ux-engineer build each and update every call site |
| `/ccm-design:sections` | Decide a crafted page section by section with the user |
| `/ccm-design:theme` | Create or restyle a UI colour theme (shadcn/ReUI/Aceternity CSS variables, Tailwind, Astryx `defineTheme()`, or Bootstrap Sass) with a live preview URL for the colours |

## Skills

| Name | What it does |
|---|---|
| `ccm-design:a11y-audit` | Use when writing or reviewing UI markup, styles, or interactions |
| `ccm-design:artifact` | Use when session output is easier to look at than to read |
| `ccm-design:asset-sourcing` | Use when a landing page, marketing site or web-app surface needs hero or feature art or another visual asset |
| `ccm-design:component-api` | Use when designing, extracting or reviewing a reusable UI component in React, Vue, Svelte or Laravel Blade |
| `ccm-design:component-libraries` | Use when building or reviewing UI on a React, Vue or Svelte component library |
| `ccm-design:creative-direction` | Use before a craft build to fight generic, thin results on a landing page, SaaS, CRM, or app |
| `ccm-design:design` | Use when drafting UI directions for a screen, flow, landing page or feature before any code |
| `ccm-design:design-research` | Use when starting or restyling a UI/app build and reference designs must become buildable direction |
| `ccm-design:design-tokens` | Use when building or reviewing design-system foundations |
| `ccm-design:film` | Use when asked to make a video from a brief rather than from an existing design |
| `ccm-design:in-codebase` | Use when a design must be rendered with the project's OWN components on its OWN dev server |
| `ccm-design:information-design` | Use when designing or reviewing data-dense CRM, SaaS, or admin surfaces |
| `ccm-design:motion` | Use when asked to animate a static design |
| `ccm-design:motion-best-practices` | Use when writing or reviewing UI animation |
| `ccm-design:motion-tiers` | Use when picking HOW to animate a web-app surface |
| `ccm-design:reui-best-practices` | Use when building or reviewing ReUI (reui.io) components or blocks |
| `ccm-design:scroll-orchestration` | Use when adding smooth scroll, scroll-linked reveals, scrub, pin, or parallax |
| `ccm-design:section-decisions` | Use when a craft build should be decided section by section with the user instead of generated in one shot |
| `ccm-design:shadcn-best-practices` | Use when building or reviewing shadcn/ui components |
| `ccm-design:shadcn-theming` | Use when creating or restyling a UI colour theme |
| `ccm-design:slides` | Use when asked for a deck, slides, a presentation, a pitch or a talk from a brief, notes or a repo |
| `ccm-design:system` | Use when a project needs its design system written down from what actually exists |
| `ccm-design:tailwind-best-practices` | Use when writing or reviewing Tailwind CSS |
| `ccm-design:theming-system` | Use when a concept must become a coherent token SYSTEM |
| `ccm-design:threejs-best-practices` | Use when building or reviewing Three.js or R3F code |
| `ccm-design:ultra-craft` | Use when a craft run is EXPLICITLY boosted |

## Agents

| Name | What it does |
|---|---|
| `ccm-design:a11y-engineer` | Use PROACTIVELY when applying accessibility fixes to markup or components |
| `ccm-design:craft-reviewer` | Use PROACTIVELY when auditing a crafted web app's motion and asset gates |
| `ccm-design:creative-director` | Spawned by the craft flow (the creative-direction skill) to generate divergent creative concepts |
| `ccm-design:ui-ux-engineer` | Use PROACTIVELY to implement UI work |
| `ccm-design:ui-ux-reviewer` | Use PROACTIVELY after modifying markup or styles ONLY |

## Hooks

12 hooks on 4 events, in `hooks/hooks.json`. Each can be turned off under `/config` or with the environment variable its option names.
