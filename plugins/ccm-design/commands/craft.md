---
description: Create or redesign a website, homepage, landing page or crafted web app end to end — concept, tokens, sections, art, motion, build and audit in one run.
when_to_use: Use when the user asks for a whole site or page whose look matters ("make me a website for my bakery", "redo our homepage"). One component or a restyle: /ccm-design:build.
argument-hint: [product-idea] [--hands-off]
---

# /ccm-design:craft

Turn a product idea into a distinctive, animated, informative web app. This command **orchestrates** —
it writes no framework build logic itself; each step hands off to the command or skill that owns it, in
order, carrying each output into the next. `$ARGUMENTS` is the product idea; if nothing survives the
strips below, ask for a one-line idea and the target stack.

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2–4 options, each
with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list the
open questions with their options and stop. `one-shot` and `guided` both ask. Only a hands-off mode
typed in this request (`--hands-off` here), or passed on by the command that called this one, decides
without them. Strip that flag before step 1, write `· hands-off` on the contract's `Mode` row as the
record of this run, and pass `--hands-off` to every command this chain runs. At each
question take the recommended option, mark it (`(inferred ← …)` on the contract, `source: auto` on the
fork and in the ledger) and list every pick in the final report. It never waives a failed gate, never
approves a change to a recorded value and never spends money.

## Boost — `ultra-craft`

<!-- boost-preamble:start -->
BOOSTED when `$ARGUMENTS` opens with `ultra-craft`, `ultracraft` or a bare `ultra`, or when the user typed
`ultra-craft` / `ultracraft` as an order elsewhere in this command's own arguments. A token the user did
not type, one the idea only talks about ("a page about ultra-craft"), and a bare `ultra` belonging to
another command — `/caveman ultra` ahead of this call — never fire it. When boosted, apply `${CLAUDE_PLUGIN_ROOT}/skills/ultra-craft/SKILL.md`: `Ambition`
pins `maximal` and `Mode` pins `guided` rather than being read, `Boost: ultra-craft` is stamped into
the contract, step 1's research is LIVE and dated, the reference board is confirmed before step 2,
`creative-director` and `craft-reviewer` dispatch at the boosted tier, and step 8 runs. The token is
SCOPE — strip it before step 1. Print the skill's ⚡ banner first.
<!-- boost-preamble:end -->

## Steps

0. **Offer contract, then creative direction.** Apply the `creative-direction` skill. Its references
   OWN the detail below — read them; this step sequences them and does not restate them.

   **Upgrade the brief first**, then settle the contract, per `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/offer-contract.md`: Part 1a
   holds the `Raw brief:` / `Upgraded brief:` pair, the inference marks and how a marked row becomes a
   question, Parts 5–7 hold page length, mode and ambition + route horizon, and Part 8 holds the RUN
   STAMP. Sharpening is not rewriting: where an upgrade and the raw line disagree, the raw line wins.
   **Detect an existing site** for the `Redesign` row: routes, pages or content already in the target,
   or on a live site the brief names, make this a redesign, and the user picks its mode
   (`${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/redesign-preservation.md` owns the modes and which one to
   recommend). Generator output is not a site: a
   starter page or kit, demo routes, auth scaffolding (Breeze or Jetstream's `/login` and
   `/register`, create-next-app's layout). **Show the contract, then ask about every row still marked
   `(inferred ← …)`, before any project file is written.** A target with no stack yet gets that question
   in the same round. If the brief admits several products or directions, ASK which one — building all of
   them is the failure this step exists to stop, and a boosted brief that also asks for conventional or
   cheap is two orders, so ASK which wins there too. Mode and ambition words are
   SCOPE: strip them from the idea before step 1. Carry the pinned ambition tier onto the build task
   and into the audit — a tier living only in a scope sentence binds nothing.

   **Then read the project memory** — `<project>/.cc-artifacts/craft-layer/run-log.md`; its last 5 rows are what
   this run must differ from. Create `<project>/.cc-artifacts/craft-layer/` with a `.gitignore` holding only `*`
   when absent; it holds what must OUTLIVE the session (run log, `waivers.json`, `shots/`,
   `preserve.json`, `layout-floors.json`) and is not
   the `craft/` working area. A project from before 2026-11-14 keeps them in `<project>/.craft-layer/`: before
   reading or writing one, copy across each the new dir lacks, and never touch the old dir —
   `for f in run-log.md waivers.json preserve.json; do [ -e .cc-artifacts/craft-layer/$f ] || [ ! -e .craft-layer/$f ] || cp -p .craft-layer/$f .cc-artifacts/craft-layer/; done`.
   **On a `keep-brand` or `new-look` redesign, write
   `<project>/.cc-artifacts/craft-layer/preserve.json`** before the draw: the concrete values the target ships now
   (`routes`, `anchors`, `nav`, `forms` with fields in order, `analytics`, `logo`, `legal`), stamped
   with the date and the target's HEAD or file hashes, plus `approved` — one
   `{"item","change","approvedAt"}` per value the user agrees to change, `item` as
   `<key>:<recorded value>`, `[]` until one is — shape and sources in `redesign-preservation.md`. **Then DRAW the starting constraint** per `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/concept-deck.md`:
   one option per axis, seeded from `printf '%s' "$brief$(date +%F)" | cksum` and excluding the options
   the log's last 5 rows used. You never pick an option by taste; the fork below shows the draw, and the
   user may redraw an axis or set one. An absent, empty or
   malformed log excludes nothing: warn and carry on. You draw and record it, not the agent: it has
   no shell and no Write, so the dispatch carries the draw, the seed, the lens carry and the archetype.

   **Opt-in live moves pass** — only when the user asked for live or fresh move research. You run
   it, before the dispatch, through the `ultra-deep-research` skill per `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/moves-taxonomy.md`
   § Opt-in live per-brief research pass, and the dispatch carries its distilled move categories.
   Not installed, failed or empty: ask whether to retry, go on with the cached taxonomy, or stop.

   **Then dispatch `creative-director`** for the DIVERGENT fork set — 2–3 ranked candidates, each a
   central metaphor, an editorial voice, one signature interaction — breaking the
   sameness-fingerprint defaults and clearing the usability floor. On a redesign the dispatch carries
   the contract's `Redesign:` and `Brand echo:` lines. The agent ranks; the CONCEPT FORK
   below is where the user picks. Carry the picked concept and its divergence record into step 1, with the archetype's
   content-depth target and the palette-strategy mood. The metaphor is a design LANGUAGE, not a
   rebrand. **What it rules OUT goes into `craft/divergence-record.md`** on the three fixed
   `Banned genus:` / `Banned register:` / `Banned vocabulary:` keys, whose format and match semantics
   `concept-deck.md` owns — a ban left in the record's narrative reaches no builder and no gate.
   **Then run the CONCEPT FORK**, at every tier including `one-shot`, per that same reference, the
   editorial voice and the content source their own questions in the call. On a redesign the mode was
   settled with the contract; after the pick, each never-change value the picked candidate would alter
   is a question of its own, and each approval lands in `preserve.json`'s `approved`. A mode the user
   changes later is written back to `preserve.json` and the contract, `Brand echo:` added on entering
   `keep-brand` and removed on leaving it. A recorded value the user did not approve changing is kept,
   on every run.

   **Finally, persist** the contract, divergence record and content source at
   `craft/offer-contract.md`, `craft/divergence-record.md` and `craft/content-source.md`, under the
   run's working area — `.cc-artifacts/taskmaster/` when the project has a taskmaster docs area (an
   older `taskmaster-docs/` counts, but is never written), else session scratch; never the shipped tree. Persist AFTER the archetype is classified or the Archetype row ships
   empty, and write the content source even when nothing was found: `source: none-located` is a
   recorded DECISION, `invented-by-request` is the one for copy the user ordered made up, and an absent artifact is indistinguishable from a run that never asked. Every
   artifact carries the Part 8 `Run:` stamp BYTE-IDENTICAL on its first line, the build task
   included; `craft-stamp` fails on disagreement.

1. **Research → briefs.** Run `/ccm-design:research <the idea, mode words stripped>` — never
   `$ARGUMENTS` verbatim, or "guided" gets researched as part of the product. It reads the step-0
   artifacts, settles the mined direction with the user and returns both briefs WITHOUT handing off
   (this chain owns steps 2 and 6). Detect the target stack here if not already known.

   **Finish the content source before either brief is written**, so both carry the client's own words
   instead of averaging toward the category. When the brief named a site, or the fork surfaced one,
   RETRIEVE it. A 403, 5xx or empty document ESCALATES to a real browser when one is available — the
   ladder in `${CLAUDE_PLUGIN_ROOT}/skills/ultra-craft/references/research-mandate.md` under "When a fetch fails" **binds at
   every tier**, boosted or not. **Every brief-named URL, repo path and attached file gets a row** in
   that artifact's Sources table with its `Method` and date, fetched or failed; a named source with no
   row is a finding at every tier, because a brief-named URL is a supplied input rather than research —
   ambition buys mining DEPTH, not whether the run read what the user handed it. Ask only
   about slots the fork's copy answer did not settle, such as ones the user's own copy turns out to lack:
   they paste the words, leave a visible `{{lorem}}` or order them invented. API and schema facts
   never substitute for marketing copy, which is how a sales page ships reading as documentation. On a
   boosted run the mining is LIVE per the research mandate, and `craft/reference-board.md` is persisted,
   shown and confirmed by the user before step 2.

2. **Tokens.** Pass the theme brief to `/ccm-design:theme` for design tokens (light/dark) with a live
   colour preview. The brief carries a `ccm-design:theming-system`-derived token-system direction (roles, not
   values — shape per `concept-to-tokens.md`). Do not hand-roll palettes.

3. **Section decisions — only when the contract declares `guided`.** Apply `section-decisions` (or
   `/ccm-design:sections`): derive the agenda from the contract's spine slots, run the batched rounds
   (Shape → Treatment → Signature) with the cap and the exits in `decision-rounds.md`, staging options
   through `ccm-work:visual-decisions` /
   the real-component rung of `ccm-work:visual-decisions` when installed. Fold each row's choice and locks
   into the build task. A row nobody answered stays open and stops the run here, before the build. A
   hands-off run takes the recommended option and writes `source: auto`. `one-shot` skips this
   step and writes no ledger: the user picked that mode knowing section treatments follow the concept.

4. **Asset plan, then component plan — both BEFORE the build.** Apply `asset-sourcing`: classify what
   the concept needs and score build, source and commission for it (`sourcing-decision.md`). The scores
   become options in the plan question at the end of step 5. Once the user has picked,
   write the provenance manifest into the project at an accepted name (`ASSETS` / `CREDITS` /
   `PROVENANCE` / `THIRD-PARTY-NOTICES`) — `licence-discipline.md` owns its shape. An all-in-code
   build still owes a first-party declaration; the licence gate runs on static builds too, and at
   `maximal` an all-first-party manifest satisfies that gate while FAILING the asset-posture floor.

   **Then components** (`${CLAUDE_PLUGIN_ROOT}/skills/asset-sourcing/references/component-sourcing.md`): four classes over conventional furniture, with
   three bindings that reference does not let you skip. It always runs — a target already shipping a
   component library resolves immediately to `installed library`, a constraint recorded, never a
   licence for a second one. The signature section is always first-party. And a sourced block ships a
   one-line `component-source:` marker keyed to the same manifest, because the licence gate cannot
   otherwise SEE a pasted component. Carry what the user picked onto the build task's
   `Components / provenance:` line and route each adapted block through the matching
   best-practice skill (`ccm-design:shadcn-best-practices`, `ccm-design:reui-best-practices`, else
   `ccm-design:component-libraries`, which holds the MUI, PrimeReact, Astryx and Aceternity guides),
   so it is restyled to THIS build's tokens rather than shipped in its registry's dialect.

5. **Motion — settle it BEFORE the build.** This step settles it with the user; step 6 implements. Motion decided after
   a layout is committed can only be retrofitted onto markup not built for it, which is how a page
   ends up with nothing but fade-and-rise reveals: the effects needing STRUCTURE — a pinned scroll
   act, a WebGL hero, a shared-element transition, a physics stage — must be in the build task or they
   cannot ship at all.

   **Start from the signature.** Read `craft/divergence-record.md` and make the concept's ONE
   signature interaction the first motion decision: which section owns it, which skill implements it,
   which tier it costs. It is the page's motion FLOOR and the only motion decision the audit checks by
   name. The tier picker takes the CHEAPEST tier that fits, so nothing reaches for anime.js, Three.js,
   physics or the Vector tier unless proposed here. **At `maximal`** the four reach floors are in
   `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/ambition-tiers.md`; one of them the picker cannot satisfy by itself and so must be named here —
   at least one surface takes a tier the picker would NOT have chosen, marked
   `<surface>: <tier> (escalated ← <reason>)`. Without that named departure a `maximal` build clears
   three cheap capabilities and ships as `standard`. Buy reach with LAZY loading; the cumulative budget
   does not move for ambition. A floor the brief does not want is waived only when the user picks that in
   the plan question: the divergence record carries the reason and their words.

   **Resolve six lines on the build task:**

   - `Motion:` — a named tier per surface plus fallbacks; at `maximal`, one `(escalated ← …)`
   - `Signature:` — the move, its section, its owning skill and that skill's absolute SKILL.md path
     (`${CLAUDE_PLUGIN_ROOT}/skills/<skill>/SKILL.md`), so the worker can Read it
   - `Ambition:` — the pinned tier; at `maximal`, which surface carries the graphic system, which
     capabilities make the three, and which carries the escalation
   - `Banned vocabulary:` — copied VERBATIM from the divergence record, `none` written out when
     nothing was ruled off. The only line not decided here: a step-0 ruling carried to the people who
     write the markup, who see no other part of the record.
   - `Spine regions:` — which REGION answers which offer-spine slot, as `<slot>=#<anchor>` pairs over
     the contract's eight slots. **On one line, never wrapped**: `spine-register` reads the line the
     key is on and nothing else, so every pair after a wrap is lost silently. Let the line be long. It
     resolves at every tier — `one-shot` writes no ledger to carry it; a `guided` run copies the
     ledger's `slot` + `section` columns.
   - `Voice:` — the editorial voice picked at the fork, made buildable, four dimensions separated by `·`: person
     and address · sentence-length band in words · what it does with fragments, questions and
     imperatives · 2–3 `NEVER "<literal>"` items, the exact strings THIS product does not say. Same
     lane and same one-line shape as `Banned vocabulary:`, and drawn from the concept deck's editorial
     voice rather than invented here. Shape, the four dimensions and the standing split:
     `${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/voice-contract.md`. **Standing: `gate` for the line and for
     at least one NEVER** (`divergence.mjs`'s `voice-contract` assertion FAILs a resolved build task
     without them, and `copy-register` greps the literals in shipped copy); the voice ITSELF — person,
     band, fragment rules — is **agent-graded**, the reviewer's read. An adjective is not a value: a
     `Voice:` line reading "confident and human" clears no dimension.

   Reach for the owning skill per call — each references its library by path, never re-teach. **Tier**
   (the base per-surface choice) → `motion-tiers`: Framer Motion, anime.js, Three.js/R3F, sprites
   (tier 4), or the Vector tier (Lottie/Rive). **Scroll-driven** → `scroll-orchestration`; a
   scroll ACT's budget and three required states are in `${CLAUDE_PLUGIN_ROOT}/skills/scroll-orchestration/references/scroll-acts.md`, and a
   play-forward sequence is an entrance, not a signature. Five surfaces route to a file under
   `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/`: **route / page transitions** → `page-transitions.md` ·
   **focal / variable-font type** → `kinetic-typography.md` · **pointer micro-interactions** →
   `interaction-fx.md` · **real 2D physics** → `physics-motion.md` · **postprocessing / shaders** →
   `webgl-effects.md`. **Data-dense surfaces** → `information-design`. **A kit primitive before
   hand-rolled code:** a surface whose effect the motion kit covers (reveal, stagger, counter,
   marquee, magnetic, tilt, split text, view transition, spring, scroll progress) names it on the
   `Motion:` line as `kit:<primitive>`, unless the catalog in
   `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/motion-kit.md` says a library tier wins for that surface.

   Then fold in the cross-cutting decisions: each tier's `prefers-reduced-motion` and reduced-bundle
   fallback; the **cumulative** motion-JS budget, one heavy engine eager and the rest lazy
   (`${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/tier-budgets.md`); on an RTL target, mirror direction-bearing motion while
   keeping charts, numerals and code as LTR islands (`${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/rtl-bidi.md`); and an accent that clears
   contrast on every surface it lands on.

   **Ask the plan before anything is installed, bought or built.** Use AskUserQuestion, one question per
   open choice, up to four in a call, as many calls as it takes:
   - each asset's source, with its licence and cost, and the typeface when step 2 did not settle it;
   - each block taken from a registry, and each new package or hosted runtime, with weight and terms;
   - the motion of each surface that has more than one good answer, the section that owns the signature
     when neither the concept nor the ledger says, and the surface that takes the escalated tier;
   - how finished this build should be: polished (type, spacing and states worked past a plain first
     version, at 15–40% more output tokens by Anthropic's measurement) or a plain first version to react to;
   - any floor to waive.

   What the user did not pick is not installed and not built. **Then persist `craft/build-task.md`** beside the other
   artifacts, carrying step 0's `Run:` stamp BYTE-IDENTICAL — a task stamped to a different run is one
   a previous run left behind, and the audit fails it rather than reading it as this build's.

6. **Build.** Pass the build task — the section ledger's choices when step 3 ran, step 4's
   `Assets / provenance:` and `Components / provenance:` lines, and step 5's six lines — to
   `/ccm-design:build`, applying `design-tokens` and, for data-dense CRM/SaaS surfaces,
   `information-design`. **Kit primitives land first:** install the `kit:` primitives the user agreed to in
   step 5, which the `Motion:` line names, per `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/motion-kit.md` § Install before the dispatch, which then carries the folder and
   a usage snippet per primitive; a builder hand-writing an observer reveal or a marquee loop for a
   `kit:` surface is a finding. Standing: recorded. When step 0 wrote `preserve.json`, the dispatch also carries its `approved`
   entries, each `item` → `change`, as the explicit asks: `ui-ux-engineer` applies those and keeps every
   other recorded value. ONE pass: layout and motion land together, because the signature and the
   scroll device are structural, not decoration applied afterwards. A section assigned to a registry
   block is restyled to this build's tokens IN THAT SAME PASS and ships its `component-source:` marker.

   **Polish, when the user picked it in step 5**, goes into the dispatch as one plain sentence such as
   "Make the result look better than a plain first version, inside these constraints." The lines above are
   limits and bans, and Opus 5.6 keeps visual work simple unless the prompt asks for more. Not picked: leave
   the sentence out. Standing: recorded.

   **Hero first on a marketing build:** the first deliverable shown is the first viewport at production fidelity —
   the art the user picked, tuned display type, real copy — shot at 1440 and 390 and Read, before any infrastructure phase
   (deploy config, waitlist backend, CI, legal pages). Standing: agent-graded; `parts/craft-layer/hooks/look-first.sh` sends back (denies) the
   first deploy, CI, schema or form-endpoint write made before any image was viewed, once per session; a second write passes.

   **Each region `Spine regions:` names ships its anchor** — the `id` goes on the element HOLDING that
   slot's copy, not on a wrapper or a self-closing component invocation, or the register gate addresses
   nothing and reports the slot unchecked. The three BUYER regions — plain-what, audience, problem —
   answer a buyer's question, so an endpoint or schema fact standing in for the answer is a finding
   there, while the same disclosure is exactly what `how it works` and `objection` are FOR
   (`${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/register-corpus.md`). **Every dispatch carries the `Banned vocabulary:` line**; a section built
   before the line existed is re-checked, not assumed clean.

   **Tailwind v4.1+: the run's own notes stay out of the CSS.** v4 scans every file git does not ignore,
   so a plan file under `.cc-artifacts/` ships the utilities its prose names (`fixed`, `static`). When
   the entry CSS imports `tailwindcss` in either quote style, or will once this build writes it, and `git check-ignore -q .cc-artifacts/x` fails, the
   dispatch asks for `@source not "<path from that CSS file to .cc-artifacts>";` under the import. Add
   nothing on v3 (`@tailwind` directives or a `content` list; it has no `@source`), on an import whose
   `source(…)` leaves that folder out, or on v4.0, where the line fails the build. Standing: recorded.

7. **Audit — the run is NOT complete until this has run.** Run `/ccm-design:craft-audit` on the result. Its
   step 10 asks which findings to fix, drop or waive and dispatches what the user picks, in at most two
   fix rounds. List every other failed gate as open, also when the user ruled a fix round out. That
   command OWNS the audit — the gate suite and its inputs, opening the captured shots, the three consequences, the four-line coverage
   report (`Gates:` / `Triggers fired:` / `Visual:` / `Floors:`), and appending the run log. Do not restate its rules here or run its gates from this step.

   One thing belongs to THIS step, because it is a property of step 6's fan-out rather than an audit
   gate: **the banned-vocabulary grep runs once, tree-wide, after every builder has returned** — not
   during, and not once per agent. During a fan-out the result is about a sibling's half-saved file;
   per agent it is green over a subset while the ban is checked nowhere
   (`ccm-work:delegation-contracts` `references/tree-wide-gates.md`). `Banned vocabulary: none`,
   or no line at all, reports `not checked` — never a pass.

8. **Red-team the result AND the fixes — BOOSTED runs only.** Attack the shipped tree against the
   persisted contract and divergence record: blind refuters each told to REFUTE that the run honored
   what it pinned, N=3 as a CEILING sized to blast radius, composing
   `ccm-work:verification-panels` when installed; no Workflow tool means ONE inline pass, labeled
   `inline heuristic pass — single model, uncorroborated`. The three rules the panel owes are in
   `${CLAUDE_PLUGIN_ROOT}/skills/ultra-craft/references/red-team-contract.md`. Show what the panel found; the user
   picks what gets fixed. An unboosted run skips this entirely. (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Notes

- Reuse over rebuild: this command re-teaches nothing — token, motion-library and R3F detail live in
  `design-tokens`, `motion-best-practices` and `threejs-best-practices`. It sequences them.
- Natural stop points after step 2 (tokens), step 3 (sections) and step 6 (built); any step's command
  runs standalone. Recommend `guided` for a broad brief: a few exchanges up front beat discovering
  at the audit that a whole build answered the wrong question.
