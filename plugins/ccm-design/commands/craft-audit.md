---
description: Audit a crafted web app's motion and asset gates, delegating a11y and performance to their owning tools
argument-hint: [path-or-scope] [--hands-off]
---

Audit the craft gates for the target in `$ARGUMENTS` (if empty, ask which path or scope first). Load the
`motion-tiers` skill for the tier taxonomy and its budgets. This command MEASURES, RESOLVES and REPORTS;
the `craft-reviewer` agent owns the gate checks — dispatch to it, never restate its check list here.

**Ask first.** Installing the audit's tooling and fixing, dropping or waiving a finding are the user's
calls: ask with AskUserQuestion, 2–4 options, each with what it gains and costs, one marked (Recommended)
with why. No answer or nobody there: report, list the open questions and stop. Only a hands-off mode typed
in this request, or passed on by the command that called this one, decides without them. It never
waives a finding. A `· hands-off` saved in the contract's `Mode` row records how the build ran and switches
nothing on here. Strip the flag from `$ARGUMENTS`; what is left is the scope.

1. **Detect what shipped.** Grep the scope for each animation tier's imports and entry points (Framer
   Motion/`motion`, anime.js, Three.js/R3F/`<canvas>`, sprite sheets, the Vector tier —
   `lottie-web`/`@lottiefiles/*`/`@dotlottie/*`/`@rive-app/*`, `.lottie`/`.riv`), the sibling engines
   (scroll-orchestration/Lenis, and the surfaces motion-tiers routes: View Transitions, pointer
   effects, 2D physics, postprocessing/shaders), every shipped visual/font ASSET — committed files and third-party
   refs from source (absolute-URL `@font-face`/`@import`/`<link>`/`url()`/`<use href>`, inline
   `data:`/oversized `<svg>`, URL-fetched `.lottie`/`.riv`/`.glb`/font) — every `component-source:`
   marker, and the provenance manifest.

   Then the motion no tier owns, each with the checks it owes: hosted and shader canvases (Spline
   `@splinetool/*`/`<spline-viewer>`, Unicorn Studio `unicornstudio`/`data-us-project`, Paper Shaders
   `@paper-design/shaders*`, OGL `ogl`, Pixi `pixi.js`/`@pixi/*`) owe the 3D row's lazy load, static
   fallback and reduced-motion still; springs and auto-animation (`@react-spring/*`/`react-spring`,
   `@formkit/auto-animate`) owe a reduced-motion path; carousels (`swiper`, `embla-carousel*`,
   `@splidejs/*`) owe a pause control and no auto-advance under reduce; route swappers (`@barba/core`,
   `swup`/`@swup/*`) owe the `page-transitions.md` checks; AOS (`aos`, `data-aos`) owes content visible
   without JS — its stylesheet hides the fade, zoom and flip variants until its script runs — and a
   reduced-motion path, agent-graded by the reviewer; an autoplaying or looping `<video>` owes a pause
   control and a stop under reduce.

   If nothing animates but assets shipped, still run the asset/licence gates. Only when there is neither
   motion nor a shipped asset do you stop — and that stop covers the motion CEILING gates and asset gates
   ONLY. The offer-contract, content-depth and anti-sameness gates read page CONTENT, and the SIGNATURE
   gate is a motion FLOOR whose whole purpose is a build with too LITTLE motion, so all four run on a
   fully static build. Never report "nothing animates" as a clean motion table.

2. **MEASURE what the reviewer cannot.** It is Read/Grep/Glob and can see no byte size. You have Bash:
   collect the numbers its budget gates need and inject them as facts.

   - Per-asset gzipped and raw sizes for every sprite/image/font/3D/Lottie file; per-chunk gzipped size
     for the built bundle when a `dist/`/`build/` output exists.
   - **A scrubbed frame sequence** — caps in `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/tier-budgets.md`,
     and nothing else checks them: TOTAL bytes across every frame (not the per-frame size, which always
     looks fine), the FRAME COUNT, and whether the poster frame ships EAGER — a real `<img>`, not lazy
     and not canvas-only, because it is the no-JS state and the LCP candidate. No sequence → nothing to
     measure, not a failure.
   - **CONTRAST RATIOS** — resolve the accent/ink/surface token values and compute WCAG
     relative-luminance ratios per pairing per theme. A value only resolvable at runtime is
     `not measured` for that pairing, never guessed.
   - **NARROW VIEWPORT**, if you can drive a browser. A body scrolling horizontally at phone width is a
     layout defect, and layout is this audit's job — not `/ccm-design:audit`'s and not `/ccm-code:resilience-review --concern performance`'s,
     so it otherwise falls between them and nobody checks it. Compare `document.body.scrollWidth` against
     `documentElement.clientWidth` and name the overflowing element; the usual cause is structural, a
     grid or flex item defaulting to `min-width: auto` so one wide child pushes the page instead of
     scrolling inside itself. Also read the copy for direction words a reflow makes false. No browser →
     `not measured`.
   - **THE SERVED HTML, not the browser's.** `curl -s <url>` — or the SSR/prerender output — must already
     contain the headline, body copy and primary CTA text. An SPA shell serves an empty root and fills it
     from JS, and every browser-run check passes anyway: perfect screenshot, complete a11y tree, green
     suite, page still blank to any crawler that does not execute JS.
     `curl -s <url> | grep -ci "<a distinctive headline word>"` returning 0 is a FAIL, not a note, and it
     fails the whole page. Configured is not running; only the response body settles it. No reachable
     URL → `not measured`.

   Anything unmeasurable — no build output, no toolchain, an unresolvable colour — is injected as
   `not measured` for that item, and the reviewer reports it that way rather than asserting a verdict.

3. **Resolve the persisted artifacts BY RUN STAMP.** Glob `**/craft/offer-contract.md`,
   `divergence-record.md`, `build-task.md`, `content-source.md`, `section-ledger.md` and
   `reference-board.md` across the project AND the session working area, and list
   `.cc-artifacts/taskmaster/craft/` and an older `taskmaster-docs/craft/` by path: a glob can skip a
   dot-dir or a gitignored one. **When a glob matches more than
   one file, never take the first hit.** Each opens with
   `Run: <instant> · <product-slug> · <absolute project root>`. Drop every match whose project field is
   not the target. One candidate left wins; several, and the strictly NEWEST instant wins, but only when
   the run's other artifacts carry that same stamp. Everything else — two sharing an instant, one stamped
   while a sibling is not, stamps disagreeing — is UNDECIDABLE: report `not checked (ambiguous craft
   artifacts: <n> matched — <path> <stamp>, …)`, list every candidate, grade nothing from any of them. A
   single unstamped candidate is used and reported `stamp absent (pre-stamp artifact)`. Disagreeing
   stamps are additionally ONE finding naming the file an earlier run left behind
   (`${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/offer-contract.md` Part 8).

4. **RUN THE SCRIPT GATES — they are Bash, so they are yours, not the reviewer's.** Run them from the
   PLUGIN, never a copy: a vendored gate is a snapshot with no freshness signal, and a stale gate reports
   green with authority. `gates.spec.ts` needs `@playwright/test` + `@axe-core/playwright` + a Chromium
   download in the target's tree. When they are missing and a server is reachable, ask before installing:
   install them (the browser gates, the finish pass and the shots run; the project gains two dev packages
   and a browser download) or go without (those rows read `not measured`). No reachable server: do not ask
   and do not install. Name what was installed in step 8 as the audit's own tooling: nothing in
   the project imports it, so a later review reads it as a dead dependency.

   ```
   cd <project> && CLAUDE_PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}" \
     CRAFT_CONTRACT=<…/craft/offer-contract.md> CRAFT_DIVERGENCE_RECORD=<…/craft/divergence-record.md> \
     CRAFT_BUILD_TASK=<…/craft/build-task.md> CRAFT_CONTENT_SOURCE=<…/craft/content-source.md> \
     CRAFT_TOKEN_SOURCE=<the CSS holding the tokens> \
     node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/craft-gates/divergence.mjs"
   cd <project> && CRAFT_TOKEN_SOURCE=<the CSS holding the tokens> \
     node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/craft-gates/contrast.mjs"
   cd <project> && BASE_URL=<the dev server> CRAFT_EXPECT_TITLE=<the contract's product name> \
     CRAFT_PRIMARY_ACTION=<the contract's primary action text> NODE_PATH=<project>/node_modules \
     npx playwright test --config "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/craft-gates/playwright.config.ts"
   cd <project> && CRAFT_EXPECT_TITLE=<the contract's product name> NODE_PATH=<project>/node_modules \
     node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/craft-gates/finish-lint.mjs" --url <the dev server>
   ```

   **`finish-lint.mjs` is the finish pass, on the same Chromium.** It flags dead controls (`href="#"`,
   `javascript:void`, an `<a>` with no href, a `#id` no element carries, a button nothing handles),
   placeholder copy (lorem ipsum, a `TODO:`/`TBD:`/`FIXME(` marker, "Coming soon", "Placeholder", a lone
   "Untitled", John/Jane Doe), an empty list or table with no empty, loading or error text in its section,
   and a Tab stop whose focus changes nothing visible; its source half flags a file that fetches and maps
   the fetched list with no such branch (a Next.js `loading`/`error` file counts as one). Standing: **gate**
   where run. A control whose click handler is delegated to `document`, `window` or `body` (Bootstrap's
   data API, jQuery `.on(document, …)`) is reported dead — a false positive: offer a waiver for that
   target in step 10. It misses: one 1280x800 viewport; a dead button
   from a library that always passes handlers (MUI `ButtonBase`, AntD `Button`), which reads live; closed
   shadow roots and iframe contents; focus-ring contrast and size; a phrase split across inline elements; a
   list fetched in another file. Exit 1 is a FINDING, waivable by the user under the rule name (`dead-control`, `placeholder-copy`, `stateless-collection`, `focus-ring`); 2 is `not
   measured` (no URL, the page did not load or did not finish within `--timeout`, default 120 s,
   `CRAFT_EXPECT_TITLE` unmatched); 3 and 4 name the missing
   playwright package or Chromium, and are `not measured` too. `--json` prints the report as one object.

   **`contrast.mjs` is not optional and it is not covered by the Playwright suite.**
   `gates.spec.ts` disables axe's `color-contrast` rule (axe cannot parse `oklch()`
   and false-positives on every modern-colour build) and names this script as the
   gate of record in its place. Until this run executes it, contrast is graded by
   nothing — the suite's disabled rule plus an unrun script is a hole, not a
   division of labour. Exit 1 is a FINDING; exit 2 (`not measured`, no token
   source found) is a FAILURE here by the script's own contract, not a skip.

   **`voice-contract` and the `voice NEVER` rows need the same `CRAFT_BUILD_TASK` path `spine-register`
   does.** Both read the build task's `Voice:` line; omit the path and the voice gate reports
   `no build task resolved` — a SKIP, which is the one state here that is NOT a finding. A build task
   that resolved and carries no `Voice:` line IS one (exit 1), and the fix is step 5 writing the line,
   never deleting the artifact (`${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/voice-contract.md` carries the standing table).

   Pass the paths step 3 resolved: `divergence.mjs` resolves `craft/…` relative to the PROJECT ROOT while
   the craft flow persists to the run's working area — the session scratch on a project with no
   taskmaster docs area, outside the project. Omit them and `spine-register` and `craft-stamp` both report
   `not checked` on the ordinary case, which reads as a clean run rather than an ungraded one.
   `CLAUDE_PLUGIN_ROOT` keeps both corpora live rather than the frozen snapshots it prints without it.
   `CRAFT_TOKEN_SOURCE` is required whenever the tokens are not where the gates look — `contrast.mjs`
   treats a missing token source as a FAILURE, and `divergence.mjs` exits 2 at the token resolution, so
   its five token-dependent assertions (`accent-default-band`, `hue-repeat`, `font-anti-corpus`,
   `font-repeat`, `draw-repeat`) never run; the source-only ones print first and their verdicts
   stand. `CRAFT_EXPECT_TITLE` is the only thing proving the server on that port is THIS build; the
   suite runs inside the target and cannot read the contract, and without it reports `IDENTITY NOT
   MEASURED` and captures anyway — carry that phrase into the `Visual:` line rather than dropping it.
   `CRAFT_PRIMARY_ACTION` names the CTA whose position the suite's layout-floors test measures; unset or
   unmatched, it falls back to the hero's first link or button. That test writes
   `<project>/.cc-artifacts/craft-layer/layout-floors.json` and never fails on a value — the floors are judged, not
   gated. Note the instant you start the suite: step 8 dates the file against it.
   **Neither `--config` nor `NODE_PATH` is optional, and both fail in opposite directions.** Playwright
   has no `--spec` flag, so a bare `npx playwright test` scans the PROJECT's own testDir, finds no
   craft gate and exits 0 having run nothing — a `not checked` wearing a green. `--config` points at
   the config shipped beside the spec, which pins the plugin dir as the testDir and the project's
   `.cc-artifacts/craft-layer/` as the output dir. But Node then resolves the spec's `@playwright/test` and
   `@axe-core/playwright` imports from the PLUGIN, which has no `node_modules`, and the run dies with
   MODULE_NOT_FOUND before the first test — `NODE_PATH` is what points it back at the project. Both
   symptoms, for diagnosis: bare → `Error: No tests found`; `--config` alone → MODULE_NOT_FOUND;
   both set → the suite runs and writes shots into `<project>/.cc-artifacts/craft-layer/shots/`.

   **What the suite's reduced-motion trigger sees — standing `gate` for what it samples, and only that.**
   Under `prefers-reduced-motion: reduce` it fails the build on: a CSS keyframe animation whose keyframes
   move something, or a CSS transition that runs on a moving property at load or while the pointer rests
   on one of the first 40 controls (a transition list that only names `transform` moves nothing) ·
   any `Element.animate()`/WAAPI animation whose keyframes move (Motion's accelerated path), recorded
   from before the first page script, so a finished entrance still counts · an element whose computed
   transform keeps changing with the page at rest (a rAF tween or loop — GSAP, Motion's JS path,
   anime.js, SVG-DOM Lottie, a JS marquee) or changes at two-plus stops of a stepped scroll walk
   (ScrollTrigger scrub, parallax, CSS scroll-driven) · a `<canvas>` still changing across three frames
   400ms apart (three.js/R3F, Lottie/Rive canvas, Spline, shader presets) · Lenis smoothing a wheel
   scroll, or `scroll-behavior: smooth` · a looping or >5s `<video>` still playing with no `controls`
   and no pause button beside it. It does NOT see: motion that starts only after an interaction
   (click, drag, focus, a hover past those 40 controls, a carousel arrow — an auto-advancing
   carousel is caught only when a slide change lands inside a sample window); a scroll container
   other than the window; `top`/`left`/
   `margin` animated by JS; tweens under ~250ms; canvases past the first four; closed shadow roots,
   and open ones for the transform walk (the video and canvas checks pierce them); anything inside an
   iframe; elements past the first 1,500 on screen at a scroll stop;
   a pause button the heuristic cannot name; and whether the reduced state is a GOOD still frame — that
   stays with the reviewer and the opened shots. Opacity-only change passes by design: a fade is the
   recommended substitute. The fixture proof (in the marketplace repository) runs only where a local Playwright can launch Chromium; CI installs
   none, so in CI that proof SKIPs and the JS/canvas half is `recorded` there.

   **The suite's `cpu throttle` test** fails when the p95 frame time under a 4x CPU throttle, at rest and
   scrolling, is over the budget in `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/tier-budgets.md`; its line prints the p95.
   Standing: **gate** where the suite runs; it slows the CPU only, so GPU cost is not measured.

   Carry the verdicts into the table: **exit 1 is a FINDING** for the user to rule on in step 10. A waiver
   they give goes into `<project>/.cc-artifacts/craft-layer/waivers.json` (an older project's
   `.craft-layer/` files copied across first, as `/ccm-design:craft` step 0 does) in the shape
   `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/register-corpus.md` § Waivers shows, their own words
   in `approved_by_user`; `divergence.mjs` and `finish-lint.mjs` ignore an entry without them. `contrast.mjs`
   and the browser suite read no waivers: list a finding of theirs the user accepted in the report, with
   their words · **exit 2 is `not measured`, EXCEPT from
   `contrast.mjs`, where the script's own contract makes it a FAILURE** (see above — a contrast gate
   that cannot see the build has not cleared it) · a gate never run is `not checked`. None of the four
   is a pass.

5. **CAPTURE and OPEN the images — at EVERY tier, not just a boosted run.** A DOM assertion proves an
   element exists, carries the right text and computes the right colour. It cannot see text running off
   its viewBox, two annotations landing on each other, or a fixed rail covering the column beneath —
   the defects a reader meets first and a query never meets at all. The suite writes two PNGs per
   breakpoint (390, 768, 1280, light and dark; a dark one skipped as `not measured` means both modes painted the same) into `<project>/.cc-artifacts/craft-layer/shots/`. READ each and
   describe what is visible, hunting: text CLIPPED at a container or viewBox edge, OVERLAPPING labels,
   truncation ellipses, fixed elements covering content, any element whose rendered position differs
   from where the markup implies. Inject the shot paths into step 6 so the reviewer opens them too.
   Anything found in an image IS a finding. **When a capture will not save, retry with an ABSOLUTE PATH
   inside an allowed root before concluding the capability is unavailable** — a tool that refuses one
   path is not a tool that cannot write. Only then `Visual: NOT CAPTURED (<reason>)`: reported, never
   blocking, never implied by silence.

6. **Dispatch `craft-reviewer`** with the step-2 measurements, the step-3 artifacts, the step-4
   `divergence.mjs` stdout verbatim plus each step-4 gate's exit code (the reviewer has no Bash, and its
   scripted-half rows report those verdicts), the step-5 shot
   paths, and absolute Read paths to the references its checks cite. **Pass only the ones this
   build can be checked against.** The whole list is 271 KB, and a reference for a surface that did
   not ship finds nothing: leave out `page-transitions.md`, `webgl-effects.md`, `interaction-fx.md`,
   `physics-motion.md`, `scroll-acts.md` and the Three.js skill when step 1 found no such surface,
   `redesign-preservation.md` when the contract is no redesign, and `section-ledger.md` with no
   ledger. Name each one left out and why, so its rows read `not applicable`, not `not checked`.
   The list:
   `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/` `tier-budgets.md`,
   `gotchas.md`, `page-transitions.md`, `framework-seams.md`, `webgl-effects.md`, `interaction-fx.md`,
   `physics-motion.md` ·
   `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/` `sameness-fingerprint.md`, `content-depth.md`, `offer-contract.md`,
   `ambition-tiers.md`, `content-source.md`, `concept-deck.md`, `moves-taxonomy.md`, `type-strategy.md`,
   `register-corpus.md`, `voice-contract.md`, `redesign-preservation.md` · `<project>/.cc-artifacts/craft-layer/preserve.json` (an older
   project's `.craft-layer/preserve.json` when that is absent)
   and `<project>/.cc-artifacts/craft-layer/layout-floors.json` — each named absent when missing, and a floors file
   step 8's stamp rule rejects passed as `not measured`, never as a path · `${CLAUDE_PLUGIN_ROOT}/skills/scroll-orchestration/references/scroll-acts.md` ·
   `${CLAUDE_PLUGIN_ROOT}/skills/asset-sourcing/references/` `licence-discipline.md`, `component-sourcing.md` ·
   `${CLAUDE_PLUGIN_ROOT}/skills/section-decisions/references/section-ledger.md` plus the ledger when one exists ·
   `${CLAUDE_PLUGIN_ROOT}/skills/threejs-best-practices/SKILL.md` · and, when the
   contract's archetype is `app/CRM` or the target has a logged-in data-dense half,
   `${CLAUDE_PLUGIN_ROOT}/skills/information-design/references/app-craft-floors.md`.

   The agent's prompt carries what it checks and what each missing input makes `not checked`. Two things
   this step still tells it: which artifacts resolved and which are absent with the reason, and that a
   missing input is `not checked` — never a pass, never a fail, never inferred from how the page reads.
   The floors file is the one exception: absent or rejected, its rows are `not measured`, not `not checked`.
   Collect its `path:line — severity — problem — fix` lines.

7. **Delegate what this audit does not own** — do not re-implement: full accessibility →
   `/ccm-design:audit <scope>` (the accent-vs-surface contrast pre-check stays a craft gate; a11y owns the
   comprehensive pass); performance / Core Web Vitals → `/ccm-code:resilience-review --concern performance <scope>`, skipped when
   the `ccm-code` plugin is absent. Same scope, without the hands-off flag; collect both verdicts. Neither delegate asks its own
   fix question, `/ccm-code:resilience-review`'s closing offer included: step 10 makes the one offer.

8. **Report — lead with COVERAGE, of gates AND of triggers.**

   ```
   Gates: <n> checked · <n> not checked · <n> not measured
   Triggers fired: <list> · not fired: <list>
   Visual: <n> shots opened          (or: Visual: NOT CAPTURED (<reason>))
   Floors: measured <stamp.started>  (or: Floors: not measured (<reason>))
   ```

   The floors file is `not measured` when it is absent, when its `stamp.started` is earlier than the
   instant this run started the suite, or when its `stamp.baseUrl` is not this run's `BASE_URL` — a file
   an earlier run or another server left behind reads as this build's floors and is neither. Standing:
   agent-graded — this audit applies the rule; a test in the marketplace repository
   restates it and
   proves the stamp carries what it needs, and no gate reads the audit's verdict.

   A GATE is a defect type — wrong contrast, missing spine slot, absent signature. A TRIGGER is the
   condition that SURFACES a fault: viewport, motion preference, colour mode, zoom, input device. Gate
   coverage can improve forever while the trigger set never changes, and a defect reachable only under an
   unfired trigger stays invisible however careful the review was. The default set: **default viewport ·
   narrow viewport · 200% zoom · light · dark · reduced-motion · forced-colours · keyboard-only · 4x CPU
   throttle · capture at 390/768/1280**. Fire what you can and NAME what you did not.

   When anything is unchecked, say in one sentence WHICH inputs were missing. A sheet of `not checked`
   rows reads as a clean audit at a glance and is the opposite: an audit whose coverage is mostly
   unchecked is not a verdict on the build, only on what was available to check.

   **Dropped artifacts are a FINDING, not `not checked`.** Absent working files mean "no input" only when
   the build never ran the craft flow. When the target shows it DID — a provenance manifest, a section
   ledger, a token system with the flow's role tiers, or the user saying so — a missing contract,
   divergence record or build task is a run that decided its contract and threw it away. The build task
   belongs on that list for a sharper reason than symmetry: without it the signature gate and reach floor
   4 both report `not checked`, so a discarded build task is a floor waived by omission, the one waiver
   route the reach floors do not grant. One finding naming the missing file, with the gates that needed
   it `not checked` underneath. Never fail a build that plainly never ran the flow.

   **A green project suite is not this audit.** The likeliest failure is a build ending with the target's
   own tests, typecheck or lint passing and the run reading that as done. That proves the code is
   correct. It proves nothing about whether the signature shipped, the contract was honored, or the
   divergence record's claims are true of what was built.

   Then the consolidated table: craft gates, then the delegated results. Both delegates are STATIC
   reviews, not Lighthouse runs, so present Performance ≥ 90 / Accessibility ≥ 95 as the bar their
   findings are read against — never a measured score, never a hard CI gate. A row whose delegate was
   skipped or whose input was `not measured` says so. Order findings by severity and name the owning tool
   for each delegated line.

9. **Append the run log.** After the audit runs, append ONE row to `<project>/.cc-artifacts/craft-layer/run-log.md`
   (copied from an older project's `.craft-layer/` first, as above; created with its header when missing) and trim to the last 5:
   `| date | brief-slug | hue-family | type-strategy | spine | signature | draw |`, where `draw` holds
   the five drawn deck options joined by ` / `. A row is appended only AFTER the audit runs, so a failed
   or abandoned run appends nothing; the trim keeps the memory a window, not an archive; a malformed log
   is treated as EMPTY and warned about, never fatal. This is what the next run's `draw-repeat` grades
   against — an unwritten row makes the next run repeat this one.

10. **Ask what happens to each finding.** First check every agent-graded finding against the file it
    cites; one that does not hold is shown as rejected, with the line that proves it. Then, first match wins:
    - **The user ruled fixes out**: their request, or a brief it told you to follow, says report only,
      change nothing or no fix round. Report only, ask nothing. Their latest word counts.
    - **The user already asked for the fixes**: no question about fixing, dispatch below. What you would
      drop or waive is still asked.
    - **A hands-off mode was typed in this request, or passed on by the command that called this one** (never
      read from the contract's `Mode` row): dispatch below for every finding that holds, build no added feature, waive
      nothing, and list what you fixed and what you left.
    - **Nobody there to answer**: report only, and print the exact `/ccm-design:audit` and
      `/ccm-code:resilience-review --concern performance` commands to rerun.
    - **Otherwise** ask which findings to fix, with AskUserQuestion `multiSelect`. One option is one
      finding, or the findings that share one cause and one fix. It says what the fix changes and what
      leaving it costs; mark the ones you would fix (Recommended) with why, and give each question a
      `None of these` option. What does not fit goes into the next question.

    Two kinds of finding always get a question of their own. A `question` row from the reviewer adds a
    feature or changes behaviour: ask whether to build it, with its cost. A finding you would waive: fix it,
    leave it open, or waive it, one question per finding. What the user did not pick stays open in the report.

    Standing: recorded. The auditing agents are read-only, so route accepted fixes to
    `ccm-design:ui-ux-engineer` for markup, style, motion and component work, and to
    `ccm-work:task-executor` when installed, else inline, for the rest: build config, manifests,
    content files. Accessibility findings go to
    `ccm-design:a11y-engineer`; performance findings to `ccm-work:task-executor` when installed, else inline, with the absolute path of
    ccm-code's `performance-tuning` skill and a request for a before and an after number for each fix, or "not measured" and why. A worker's `QUESTIONS` go to the user as asked, never answered here. Each fix
    dispatch names, per finding, the skill that owns it; a craft finding also carries the absolute
    `${CLAUDE_PLUGIN_ROOT}/skills/<skill>/SKILL.md` and the absolute step-6 Read paths its check cites —
    none of these workers can load a skill by name.

    After a fix round lands, re-run the step-4 script gates (divergence, contrast, the gate
    suite) once on the changed scope before reporting done — a fix is verified by the gate that failed,
    never by the fixer's word. Two rounds at most: a gate still failing after the second is reported
    open with its output. A fix that cannot be gate-checked (prose, copy) is named as unverified.
