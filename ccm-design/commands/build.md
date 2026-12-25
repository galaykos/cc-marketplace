---
description: Build or restyle a UI component/layout via ui-ux-engineer, using stack best-practice and token skills
argument-hint: [what-to-build]
---

Build the UI described in $ARGUMENTS (if empty, ask what to build and where). This is
the explicit entry point to the ui-ux-engineer worker — a build verb to complement
/ccm-design:theme; review runs through the /ccm-code:review fan-in.

**A decided spec in $ARGUMENTS binds.** When the request carries decided lines —
`Composition:`, `Graphic system:`, `Signature:`, `Copy voice:`, `Banned vocabulary:`,
`Spine regions:`, `Decided:`, `Locks:`, `Motion:`, `Ambition:` — they outrank every
default in the skills below, and they are carried into the worker dispatch verbatim
rather than summarised. Those lines are the only channel by which a decided art
direction reaches this command; a build that silently resolves them back to the stack
default has discarded the decision and produced the generic result the caller ran a
concept stage to avoid. When a decided line and a best-practice default conflict, the
decided line wins and the conflict is reported — not quietly resolved toward the
convention.

1. Detect the stack from the repo (shadcn, ReUI, Aceternity, Astryx, Material UI, PrimeReact, Tailwind,
   Bootstrap, plain CSS3, Grid/Flexbox, React/Vue) so the right best-practice skill and
   token conventions apply. Any other component library — headless or styled — is governed
   by `ccm-design:component-libraries` and its `references/library-map.md`. A component library or
   registry already present in the tree is a detection signal, not a suggestion — build in
   the one the project has rather than beside it; the UI layer is library-agnostic and no
   skill here gets to pick a second one.
   Then list the components the app already has: from the project root run
   `node "${CLAUDE_PLUGIN_ROOT}/parts/ui-ux/scripts/component-reuse.mjs" <app root> --inventory --top 40` (it reads only)
   and paste its table, the 40 most used, into the step 3 dispatch with the same command minus `--top 40`, its
   plugin root written out, which lists the rest, and this rule: reuse or extend an existing component before
   creating a new one; name any new component and why no existing one fit. A decided `Signature:` or
   `Composition:` surface stays first-party, as the worker's furniture rule says. No components found, or the
   script failed: say so in the dispatch. `/ccm-design:reuse` is the pass that extracts what is already repeated.
   Standing: recorded. Nothing checks the worker kept the rule.

2. When the stack is shadcn, ReUI or Aceternity and a registry MCP is connected
   (shadcn's own server, or ReUI's hosted `mcp.reui.io` — load its tools via
   ToolSearch), query it before proposing or writing any component: real current
   names, props, and install commands come from the registry, never from memory —
   reciting a remembered component API is the exact failure a registry MCP exists to
   stop. No server connected: the fallback is the library's own docs URL in
   `ccm-design:component-libraries` (`references/library-map.md`), never recall.
   Unavailable → say so and verify against the live docs URL instead. Paste what the
   registry or docs returned (names, props, install commands) into the step 3 dispatch
   verbatim: the worker holds no MCP tool, so a result left here never reaches it.
   **Any** registry block follows `${CLAUDE_PLUGIN_ROOT}/skills/shadcn-best-practices/references/registries.md`,
   not only a ReUI or Aceternity one. That covers an `@namespace/item` from the CLI's
   directory, a `components.json` `registries` entry, or a registry URL. The reference
   supplies `view`/`--dry-run` before `add`, `{style}` matched to the base, keys through env
   headers, and the duplicate-package check. Inject its Read path into the step 3 dispatch.
   Standing: recorded. No gate checks that the dispatch carries it.

3. Dispatch the `ui-ux-engineer` worker with the request, instructing it to apply this
   plugin's relevant skills: the matching stack best-practice skill (`shadcn-best-practices`,
   `tailwind-best-practices` or `reui-best-practices`; for any other library
   `component-libraries`, plus that library's guide when it is MUI, PrimeReact, Astryx,
   Aceternity, Magic UI or React Bits), `design-tokens` for
   spacing/type/radius/elevation/motion
   from the scale (no magic numbers), and `shadcn-theming` when colors are in play. Inject
   their Read paths: `${CLAUDE_PLUGIN_ROOT}/skills/design-tokens/SKILL.md` and
   `${CLAUDE_PLUGIN_ROOT}/skills/component-api/SKILL.md` always, and
   `${CLAUDE_PLUGIN_ROOT}/skills/shadcn-theming/SKILL.md` with colors in play. The stack
   skill is at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md`. A library guide is at
   `${CLAUDE_PLUGIN_ROOT}/skills/component-libraries/references/<name>/guide.md`, where `<name>` is
   the library plus `-best-practices`: mui, primereact, astryx or aceternity (the last covers
   Magic UI and React Bits too).
   When the request names a registry block to adapt, `references/registries.md` (step 2)
   governs the install. That registry's own rules govern the block too when they exist: the ReUI
   skill, or the Aceternity guide, which also covers Magic UI and React Bits blocks. Either
   way the block is restyled to the project's own tokens rather than shipped in the
   registry's defaults.
   Layout, responsive breakpoints, spacing rhythm, and element hierarchy are its job.

   **Settle what a skill would ask the user before dispatching** — the worker cannot ask.
   With a `components.json`, run `npx --no shadcn info --json` here; when it reports missing
   packages, ask via AskUserQuestion before running `npx shadcn@latest info --json`, and
   paste the output, or the refusal, into the dispatch. With colors in play and no palette
   decided, settle it with the user first — `shadcn-theming`'s candidate pick and the yes on
   its token diff, run here or through `/ccm-design:theme` — and pass the result as decided.
   Headless: no `@latest` run and no new palette, both named in the dispatch and the step 5
   return. Standing: recorded — nothing checks the dispatch.

   **An existing target keeps what users and systems rely on.** On a page or component
   that already exists, do not change its URL slugs or anchors, primary nav labels,
   form field names or their order, analytics event IDs, the logo/wordmark, or legal
   and consent copy unless the request asks; name any such change in the step 5 return.
   Standing: agent-graded on a craft run (craft-reviewer against `preserve.json`);
   recorded on a standalone build — no reviewer here reads it back.

   **Copy that explains the layout is a layout defect.** Cut taglines, helper text and
   secondary labels from what this build makes or restyles. When a screen needs one to
   make sense, fix the hierarchy, grouping or primary label instead of adding the line.
   Never cut an input's visible label, a format or constraint the field needs before
   input (WCAG 3.3.2), error text, units, or the copy the paragraph above keeps. A
   decided `Copy voice:` line outranks this. Standing: agent-graded — `ui-ux-reviewer`
   flags it when dispatched.

   **No decided lines → name the defaults to leave out.** With no art direction the
   model falls back on a few house styles, and "avoid a generic look" only swaps one
   default for another; a list of named patterns works. When $ARGUMENTS carries no
   `Banned vocabulary:` or `Signature:` line, the dispatch names these five as left out
   unless the request asks for one OR the project's existing tokens or components already
   use it (a `rounded-full` button variant, a warm surface token — step 1's build-in-what-
   the-project-has rule outranks this list): a cream or off-white page background, an
   italic accent word in headings, numbered `01 / 02 / 03` section labels, monospace
   labels with no data argument, pill-shaped buttons as the one silhouette. These are the
   MODEL's fallbacks, not a framework's — stock Bootstrap or untouched shadcn is a
   different generic, and step 1 already owns it. Also hand
   the worker the absolute Read path
   `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/sameness-fingerprint.md`, the fuller
   registry the five belong to. Standing: recorded — the worker may still pick them.

   **Ask for polish in the dispatch.** One plain sentence, for example "Make the result look
   better than a plain first version: finish the type, spacing, imagery and states." Opus 5.6
   keeps visual work simple unless the prompt asks for more. Anthropic measured a large
   difference from one such line, at 15–40% more output tokens. Standing: recorded.

   **An explicit conventional look is a decided direction.** When the request literally asks
   for a conventional, standard, default or plain look, says "keep it simple", or names a
   conventional reference ("like a standard admin template"), build with the project's
   library defaults on purpose and drop the leave-out list above, the sameness-fingerprint
   handoff and the polish sentence included. "Clean" or "minimal" alone is not that request. With no component library, the
   defaults are the project's existing styles and tokens; with none of those, plain semantic
   HTML in the project's CSS approach. Standing: recorded — no reviewer reads it back.

   Two conditional injections ride the same dispatch — the worker has no Skill tool, so
   a skill not injected here never reaches it:
   - **Motion.** When the request or target files carry animation signals — the same list
     the review fan-in detects (`framer-motion`/`motion`/`gsap`/`animejs` imports,
     `@keyframes`, `transition-*`/`animate-*` utilities, `animation-timeline`,
     `@starting-style`, `document.startViewTransition`), a `transition:` or `animation:`
     declaration, an `el.animate()` call, or a decided `Motion:` line that names any movement
     (a new page has no file to read a signal from) — inject the Read path to
     `${CLAUDE_PLUGIN_ROOT}/skills/motion-best-practices/SKILL.md` plus, when a library is in use, its
     digest beside it (`references/motion.md` | `gsap.md` | `animejs.md`), as an absolute path.
   - **Data-dense surfaces.** When the target is a dashboard, data table, admin/CRM
     screen, or settings surface, inject the
     absolute Read paths to the `information-design` skill, under
     `${CLAUDE_PLUGIN_ROOT}/skills/information-design/` (SKILL.md +
     `references/dense-ui-patterns.md` + `references/product-packages.md`, the package
     selector for grids, charts and the other product-layer libraries).

4. Keep accessibility in view while building: semantic elements, labels, focus order —
   then recommend `/ccm-design:audit` on the result for a thorough pass (a11y remediation is
   the audit command's and `a11y-engineer`'s, not this build step's).

5. Return the changed files with a one-line rationale each, and note any visual decision
   that was assumed rather than specified — surface it for confirmation rather than
   silently choosing. Then offer the reviewer twin as a selectable choice
   (AskUserQuestion): "Run /ccm-code:review on the result now (Recommended)" / "Skip" —
   a standalone build otherwise ships self-graded. Standing: agent-graded — the
   fan-in's reviewers read in a fresh context with a Checked/Not-checked inventory, but
   `ui-ux-reviewer` is `model: inherit`, so it is a second read by the same model
   family, not an outside measurement. The outside signals are the browser render this
   plugin's `ui-check` Stop hook asks for and the axe run in `/ccm-design:audit`. Headless:
   skip the question and name the review as not run.

6. When the build maps to real files, proceed via the ui-ux-engineer; if the request is
   still a visual decision between options (not yet decided), route to
   `ccm-work:visual-decisions` when ccm-work is installed — its ladder picks the rung, a
   shell mockup first and the real-component rung only when a shell cannot carry the
   decision — else decide via ASCII options inline — so the choice is made on concrete mockups without dead-ending
   on a missing command. Headless: take the decided lines above as binding, resolve what
   they leave open to the most committed reading consistent with them, and note every
   assumption. The most conventional reading is the wrong default here: it produces the
   stacked, centred document `ccm-design`'s composition gate exists to fail. An explicit
   conventional-look request (step 3) is not that default but a decided direction: honour it,
   and apply the committed reading only to what it leaves open.
