---
description: Build or restyle a UI component/layout via ui-ux-engineer, using stack best-practice and token skills
argument-hint: [what-to-build] [--hands-off]
---

Build the UI described in $ARGUMENTS (if empty, ask what to build and where). This is
the explicit entry point to the ui-ux-engineer worker — a build verb to complement
/ccm-design:theme; review runs through the /ccm-code:review fan-in.

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2–4 options, each
with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list the open
questions with their options and stop; nothing that depends on them is built. Only a hands-off mode typed in
this request, or passed on by the command that called this one, decides without them: it takes the
recommended option, and the step 5 return lists what it took. Strip the flag from the request.

**A decided spec in $ARGUMENTS binds.** When the request carries decided lines —
`Composition:`, `Graphic system:`, `Signature:`, `Copy voice:`, `Banned vocabulary:`,
`Spine regions:`, `Decided:`, `Locks:`, `Motion:`, `Ambition:` — they outrank every
default in the skills below, and they are carried into the worker dispatch verbatim
rather than summarised. Those lines are the only channel by which a decided art
direction reaches this command; a build that silently resolves them back to the stack
default has discarded the decision and produced the generic result the caller ran a
concept stage to avoid. When a decided line and a best-practice default conflict, the
decided line wins and the conflict is reported — not quietly resolved toward the
convention. Two decided lines that contradict each other are a question to the user.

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

   **Ask every open choice before dispatching** — the worker cannot ask. Open is anything the user
   would see, use or pay for that the request, a decided line or the project does not settle: a layout
   with two good shapes, the copy, the data and states to show, a package, a palette, the look, how
   finished it should be. One question per choice, up to four in a call. With nothing open, say in one
   line what you will build and where, and ask the user to confirm it. A build task from
   `/ccm-design:craft` was confirmed there.
   With a `components.json`, run `npx --no shadcn info --json` here; when it reports missing
   packages, ask before running `npx shadcn@latest info --json`, and
   paste the output, or the refusal, into the dispatch. A package the build would add is installed only
   after the user picked it. With colors in play and no palette
   decided, settle it with the user first — `shadcn-theming`'s candidate pick and the yes on
   its token diff, run here or through `/ccm-design:theme` — and pass the result as decided.
   Standing: recorded — nothing checks the dispatch.

   **An existing target keeps what users and systems rely on.** On a page or component
   that already exists, do not change its URL slugs or anchors, primary nav labels,
   form field names or their order, analytics event IDs, the logo/wordmark, or legal
   and consent copy unless the request asks; name any such change in the step 5 return.
   Standing: agent-graded on a craft run (craft-reviewer against `preserve.json`);
   recorded on a standalone build — no reviewer here reads it back.

   **Copy that explains the layout is a layout defect.** The build adds no tagline, helper text or
   secondary label of its own. When a new screen needs one to make sense, fix the hierarchy, grouping
   or primary label instead of adding the line. Copy that already ships stays: the worker lists the
   lines it would cut, with why, and step 5 asks about them. Never propose cutting an input's visible
   label, a format or constraint the field needs before input (WCAG 3.3.2), error text, units, or the
   copy the paragraph above keeps. A
   decided `Copy voice:` line outranks this. Standing: agent-graded — `ui-ux-reviewer`
   flags it when dispatched.

   **No decided lines → settle the look.** A project whose tokens and components already set a look
   keeps it. Where none is set, ask with the choices above: the library's plain defaults (quick and
   familiar, looks like stock), or a look of its own without the five habits below (more distinct, more
   to review). With no art direction the model falls back on a few house styles, and "avoid a generic
   look" only swaps one default for another; a list of named patterns works. So when $ARGUMENTS carries
   no `Banned vocabulary:` or `Signature:` line, the dispatch names these five as left out unless the
   user picked the plain defaults, the request asks for one OR the project's existing tokens or
   components already use it (a `rounded-full` button variant, a warm surface token — step 1's build-in-what-
   the-project-has rule outranks this list): a cream or off-white page background, an
   italic accent word in headings, numbered `01 / 02 / 03` section labels, monospace
   labels with no data argument, pill-shaped buttons as the one silhouette. These are the
   MODEL's fallbacks, not a framework's — stock Bootstrap or untouched shadcn is a
   different generic, and step 1 already owns it. Also hand
   the worker the absolute Read path
   `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/sameness-fingerprint.md`, the fuller
   registry the five belong to. Standing: recorded — the worker may still pick them.

   **Polish is a choice with a cost.** Ask it with the others: a finished result (type, spacing, imagery
   and states worked out, at 15–40% more output tokens by Anthropic's measurement) or a plain first
   version (cheaper, something to react to). For the first, the dispatch carries one plain sentence, for
   example "Make the result look better than a plain first version: finish the type, spacing, imagery
   and states." Opus 5.6 keeps visual work simple unless the prompt asks for more. On a build
   task from `/ccm-design:craft` the user answered this there: send the sentence only if they picked it.
   Standing: recorded.

   **An explicit conventional look is a decided direction.** When the request literally asks
   for a conventional, standard, default or plain look, says "keep it simple", or names a
   conventional reference ("like a standard admin template"), build with the project's
   library defaults on purpose and drop the look and polish questions, the leave-out list, the
   sameness-fingerprint handoff and the polish sentence. "Clean" or "minimal" alone is not that
   request. With no component library, the defaults are the project's existing styles and tokens; with none of those, plain semantic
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
     options for grids, charts and the other product-layer libraries).

4. Keep accessibility in view while building: semantic elements, labels, focus order —
   then recommend `/ccm-design:audit` on the result for a thorough pass (a11y remediation is
   the audit command's and `a11y-engineer`'s, not this build step's).

5. Return the changed files with a one-line rationale each. Put the worker's `QUESTIONS` to the user as
   asked, with their options and costs, and never answer one here: the part a question covers stays undone
   until the user answers, then goes back to the worker. Offer the copy cuts and anything else it
   found beyond the request; the user picks. Then offer the reviewer twin as a selectable choice
   (AskUserQuestion): "Run /ccm-code:review on the result now (Recommended)" / "Skip" —
   a standalone build otherwise ships self-graded. Standing: agent-graded — the
   fan-in's reviewers read in a fresh context with a Checked/Not-checked inventory, but
   `ui-ux-reviewer` is `model: inherit`, so it is a second read by the same model
   family, not an outside measurement. The outside signals are the browser render this
   plugin's `ui-check` Stop hook asks for and the axe run in `/ccm-design:audit`. Nobody
   there to answer: skip the question and name the review as not run.

6. When the build maps to real files, proceed via the ui-ux-engineer; if the request is
   still a visual decision between options (not yet decided), route to
   `ccm-work:visual-decisions` when ccm-work is installed — its ladder picks the rung, a
   shell mockup first and the real-component rung only when a shell cannot carry the
   decision — else draw ASCII options inline and ask — so the user picks on concrete mockups without dead-ending
   on a missing command. In a hands-off run the decided lines above bind, and what they leave
   open takes the recommended option, listed as taken. For a choice of look, recommend the most
   committed reading consistent with those lines. The most conventional one is wrong there: it produces the
   stacked, centred document `ccm-design`'s composition gate exists to fail. An explicit
   conventional-look request (step 3) is not that default but a decided direction: honour it,
   and recommend the committed reading only for what it leaves open.
