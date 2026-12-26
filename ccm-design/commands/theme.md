---
description: Create or restyle a UI colour theme (shadcn/ReUI/Aceternity CSS variables, Tailwind, Astryx `defineTheme()`, or Bootstrap Sass) with a live preview URL for the colours
argument-hint: [brand-color-vibe-or-reference] [--hands-off]
---

Build a UI theme for this project from $ARGUMENTS (a brand color, a vibe like
"warm editorial", or a reference site). Invoke the `theming-system` skill for the
role DIRECTION (metaphor→surfaces, voice→type, mood→chroma), then `shadcn-theming`
for the VALUES, and follow both exactly. Loading only the value skill discards the
derivation at the stage that writes the numbers, which is how a concept becomes an
accent swap.

**Ask first.** Every colour choice and the write itself are the user's: ask with AskUserQuestion, 2–4
options, each with what it gains and costs, one marked (Recommended) with why. No answer or nobody there:
leave the preview up, list the open questions and stop; no theme file is written. Only a hands-off mode
typed in this request, or passed on by the command that called this one, decides without them: it takes
the recommended option and lists what it took. Strip the flag from the direction.

1. Resolve the STACK before anything else — detect, do not ask blind. Read
   `components.json` (cssVariables, baseColor), `package.json`/lockfile for
   `bootstrap` vs `tailwindcss`, any `.scss` importing `bootstrap/scss/bootstrap`,
   the current `globals.css` token blocks, and the Tailwind major version; when
   `/ccm-code:report` already ran in this session, reuse its table. Collect every
   signal before deciding — not a first-match cascade, or a migration resolves
   to whichever rule you happened to check first. `components.json` +
   `tailwindcss` is ONE signal (shadcn is Tailwind-based), not two. Then:
   - exactly one signal → state the detected stack in one line and continue;
   - two genuinely different ones (Bootstrap + Tailwind), or none at all → ask via
     AskUserQuestion which target this theme is for: shadcn / ReUI / Aceternity
     (shadcn CSS variables) · Tailwind semantic tokens · Bootstrap (Sass
     `$variables`).
   The skill's `references/token-vocabularies.md` holds the per-stack mapping,
   the Bootstrap traps (`-rgb` companions, `[data-bs-theme="dark"]`, no
   `-foreground` pairing), and the detection rules. Read it for anything but
   plain shadcn. `@astryxdesign/core` in the manifest is an Astryx project: the
   preview still decides the colours, but the write target is the project's
   `defineTheme()` file (light/dark tuples), not `globals.css` — follow the
   `ccm-design:component-libraries (astryx-best-practices guide)` theming section for the write.
2. If $ARGUMENTS is empty, ask for direction in one round: brand color or hue
   family, light/dark priority, and any reference the user wants to echo. Whether the
   theme ships both modes is also asked, unless the request says: both (users can switch;
   every later screen is designed and checked twice) or one. A project that ships one mode
   today keeps one until the user says otherwise.
3. Generate up to 3 candidate token sets (light + dark each, contrast-checked),
   write `.cc-artifacts/taskmaster/mockups/theme.html`, reuse-or-start the shared preview
   server (port `${PREVIEW_PORT:-8123}`), and give the user the stable URL.
   Creating `.cc-artifacts/taskmaster/mockups/`, drop a `.gitignore` holding `*` into it if
   one is not there — this page is scratch and belongs in no commit, and nothing else
   ignores this folder: ccm-work's grill writes its own `.gitignore` one level up, and
   that one holds only its ledger patterns.
   Build and serve the page per `shadcn-theming` §"The live theme preview"
   (the `theme-shell.html` starter, viewport control, light and dark side by
   side). It decides COLOUR, not component look — say so rather than implying
   the page shows the user's app. Never publish the preview as a remote
   artifact; the decision lives on the local URL.
4. Iterate per the skill's protocol: one axis per round, picks via
   AskUserQuestion, regenerate in place so the open tab reloads itself.
5. **Measure the contrast before the diff.** Write the accepted token set to a CSS
   file, with only the block of each mode the user picked: `:root` and `.dark` for both,
   `:root` alone for one (the preview scratch dir is fine). Then run
   `cd <project root> && CRAFT_TOKEN_SOURCE=<that file> node "${CLAUDE_PLUGIN_ROOT}/parts/ui-ux/scripts/contrast.mjs"`.
   Exit 1 prints every pairing below its WCAG 2 threshold — fix those steps and
   re-run, then show each accepted colour the fix moved, old beside new, for a yes.
   Exit 2 means it resolved no token and measured nothing, which is not a pass either. It reads `oklch()`, hex, `rgb()`, `hsl()`
   and bare HSL-triplet values in CSS custom properties, so a Bootstrap Sass target
   will exit 2 and a `var()` or `color-mix()` token prints as not measured: say those
   tokens were judged by reading and NOT measured, rather than repeating this command's
   own "contrast-checked" claim over an unmeasured build.
6. On acceptance: show the diff against the real target for the detected stack —
   `globals.css` (plus `tailwind.config` mappings on v3), or the Sass partial
   holding `$variables` before the Bootstrap import; no block for a mode the user did not pick — then offer the write as a
   selectable choice (AskUserQuestion): "Apply this theme now (Recommended)" /
   "Skip — keep the preview only"; write only on the first option. Kill the
   preview server only if this flow started it (other flows share it), then
   report the final token block and where it was written.
