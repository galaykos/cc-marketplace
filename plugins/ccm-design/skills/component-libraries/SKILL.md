---
name: component-libraries
description: Use when building or reviewing UI on a React, Vue or Svelte component library. Guides for Material UI (MUI, @mui/*), PrimeReact (and its v10 to v11 migration), Astryx, Aceternity UI, Magic UI and React Bits; rules for Base UI, Radix, Reka UI, React Aria, Ark, Headless UI, Bits UI, Mantine, Chakra, Ant Design, HeroUI, PrimeVue, Vuetify, Element Plus, and official design systems (GOV.UK, USWDS, Polaris, Carbon, Atlassian).
---

## Guides in this skill

When the task fits a row, read that guide first. What this page says about skipping is about its own subject and
does not bind a guide. A `references/...` path inside a guide is relative to that guide's own folder.

| When | Guide |
|---|---|
| Aceternity UI, Magic UI or React Bits | `references/aceternity-best-practices/guide.md` |
| Astryx (@astryxdesign/*) | `references/astryx-best-practices/guide.md` |
| Material UI (@mui/*) | `references/mui-best-practices/guide.md` |
| PrimeReact, or a v10 to v11 migration | `references/primereact-best-practices/guide.md` |

# Component libraries — the library-agnostic floor

The UI layer is not one library or one framework, and this skill does not pick one.
The guides listed above carry the idioms of MUI, PrimeReact, Astryx and Aceternity UI
(Magic UI and React Bits too). This skill carries what is true across all libraries, and
`references/library-map.md` says where to go for the rest.

## 1. Detect, then build in what the project has

- Read `package.json` and the lockfile before touching markup. The library is a
  dependency name, a registry file (`components.json`), or a `components/ui/`
  tree of owned code — see `references/library-map.md` for the signals.
- Build in the library the project has. Adding a second because a component "is
  easier" there is the top defect this skill exists to stop: two token
  vocabularies, two focus-ring styles, two a11y models on one surface.
- No library? A project with components of its own keeps building in them. With none to follow, ask
  before the first one: the project's own CSS or Tailwind (no dependency; every widget's keyboard and
  ARIA work is yours to write), or a library (that work comes with it; so do a dependency, its look
  and its licence). Name two or three from the map that fit. A decided `Stack:`/`Locks:` line in
  the dispatch is that answer.
- A toast stack, a draggable bottom drawer, a command menu or an animated number is easy to
  hand-build badly. Use what the manifest already has for that job. If nothing does, ask: the
  library the map's Single-purpose components section names for it (Sonner, cmdk,
  NumberFlow, or the project library's own Drawer), with its size and licence, or a hand-written
  one. One small library for one job is not a second component library. Install nothing the user
  did not pick; a subagent returns the question. Standing: **agent-graded**.
- The project IS an organisation's own service or platform app — said in the brief or
  evident in the repo: a GOV.UK domain (`gov.uk/myservice`, `myservice.service.gov.uk`,
  `myblog.blog.gov.uk` — not every `*.gov.uk` site), a US federal `.gov` site, a Shopify app's
  embedded admin UI (App Home), an IBM product, an Atlassian app? Its official package (GOV.UK
  Frontend, USWDS, Polaris, Carbon,
  Atlassian — the map's Organisation design systems rows) is the one to recommend, with the
  organisation's own rule as the reason. Ask before installing it. A repo already on a different
  library makes it a migration, which is the user's call too, never a second library added
  silently; a decided `Stack:`/`Locks:` line has already answered. Never recreate its CSS by hand; never import
  its tokens and override most of them. A lookalike brief — the look, not the
  organisation — never installs a restricted system (GOV.UK, the USWDS banner, Polaris,
  Atlassian); another UK public-sector site may use GOV.UK's patterns, never its crown,
  GDS Transport or brand colours. Standing: **agent-graded**. Credit: taste-skill
  (ce26fc25, MIT).

## 2. Owned code versus a dependency

Two ownership models, and the rules differ:

| Model | Examples | You may | You must not |
|---|---|---|---|
| **Copy-in / registry** | shadcn/ui, ReUI, Aceternity, Park UI, registry blocks | edit the component file, restyle to the project's tokens | re-fetch over local edits; reinstall to "fix" a diff |
| **npm dependency** | MUI, Mantine, Chakra, Ant Design, Astryx, the headless sets | configure the theme, override at the usage site, wrap | patch `node_modules`, fork a component to change one colour, reach into private classnames |

The registry model pins nothing in `package.json`: the version is whatever was
fetched. Record source and date in the file header — nothing else does.

## 3. Tokens through the library's own mechanism

- Every library has exactly one theme channel and `references/library-map.md`
  names it per library. Put the project's `ccm-design:design-tokens` values THERE — once —
  and consume them.
- A hardcoded hex, pixel radius or font-size on a component is a token fork.
  Fix at the theme, not at the instance.
- Dark mode is the library's switch, not a second stylesheet. Verify both
  schemes on every touched screen; most libraries ship symmetric tokens and
  most brand overrides break the symmetry.

## 4. Keep the accessibility contract intact

- A headless or well-built library ships roles, keyboard handling, focus
  management and `aria-*` wiring. Composition undoes it: a `div onClick`
  wrapped around a trigger, a custom close button outside the dialog's focus
  trap, `asChild`/`render`/`as-child` misuse that drops the semantic element.
- Prefer the library's polymorphic escape (`asChild`, `render`, `as`,
  `component`; `as-child`/`as` on Vue) over nesting two interactive elements.
- Never re-implement a primitive the library ships (menu, dialog, combobox,
  tooltip, tabs). Hand-rolled twins are where the WCAG failures live;
  `ccm-design:a11y-audit` is the checklist.
- RTL is the same failure one layer out: the library's components usually mirror,
  YOUR wrapper classes do not. Use logical utilities (`ms-`/`ps-`/`start-`,
  `ccm-design:tailwind-best-practices`) and set `dir` on `<html>`.

## 5. Composition over configuration

- Compound components (`Dialog.Root`/`.Trigger`/`.Content`, `Select.*`) are
  the library's public API; a wrapper that flattens them into twelve boolean
  props recreates the prop explosion headless libraries were built to escape.
- One wrapper per project-level concept (`AppDialog`, `FormField`) is fine when
  it encodes the project's tokens and defaults; wrap for consistency, not to
  hide the library.
- Variants: use the library's variant API (`variants` in the theme, `cva` for
  Tailwind sets, `data-*` attributes for headless) rather than className
  ternaries per call site.

## 6. Docs, registry and MCP — not memory

- Resolve the installed major and read that major's docs. Headless libraries in
  particular renamed APIs between 0.x and 1.0 — the map's Notes say which.
- When a registry MCP is connected (shadcn's `npx shadcn@latest mcp init --client claude`, ReUI's
  hosted `mcp.reui.io`) or a library ships its own MCP/JSON manifest, query it before
  writing a component. Unavailable → say so and cite the docs URL from
  `references/library-map.md`.

## Routing: which guide or skill owns what

The Notes column of `references/library-map.md` names it: the guides above for Aceternity,
Astryx, MUI and PrimeReact, `ccm-design:reui-best-practices` for ReUI,
`ccm-design:shadcn-best-practices` for shadcn and `ccm-design:tailwind-best-practices` for
daisyUI. Everything else — every other Vue and Svelte library, every unlisted one — is this
skill plus the docs URL there.

## Defer rule

- Scale VALUES (spacing, type, radius) → `ccm-design:design-tokens`; palette generation → `/ccm-design:theme`.
- WCAG audit → `/ccm-design:audit`; React logic → ccm-code's `frontend-reviewer`.
- Motion → `ccm-design:motion-best-practices`; dense data surfaces → `ccm-design:information-design`.

## Anti-patterns

- **Second library for one component** — the date picker from Mantine dropped
  into a shadcn app.
- **Installed, then mentioned** — a package the user first meets in the diff.
- **Instance-level tokens** — `style={{ color: '#4f46e5' }}` on a themed button.
- **Wrapper explosion** — `<Modal isDanger isLarge hideClose noPadding …>`.
- **Primitive twins** — a bespoke dropdown beside the library's Menu.
- **Registry re-fetch over edits** — overwriting a restyled copy-in component.
- **Memory over docs** — a 0.x API recited on a 1.x install.

Standing: **agent-graded** — nothing in this marketplace detects a second
library being installed or an instance-level token; the reviewer and the
`/ccm-code:review` fan-in's inventory are the only readers.
