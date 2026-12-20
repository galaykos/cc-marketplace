# craft-layer

Create unique, high-craft, animated, **informative** web apps: CRMs, SaaS dashboards,
landing pages. It works on real projects across **React, Tailwind, Vite, Vue, Next,
Nuxt, and Laravel** (Inertia). On Livewire it covers mounting motion only, not Livewire
itself. `craft-layer` turns an idea into a crafted app by combining the marketplace's
existing UI and motion skills. It adds only what they lack. An offer contract pins what
the page sells. Creative direction starts from a concept. An optional guided loop decides
the page section by section. A playbook turns research into a brief. Asset sourcing comes
with a licence gate. A token system is derived from the concept. A tiered system makes
the motion **decisions**. It also adds sprite guidance, information design, and a craft
**audit**.

> **craft-layer needs `ui-ux` and `ui-libraries` installed beside it — nothing installs
> them for you.** It themes through `/ui-ux:theme` and builds through `/ui-ux:build`, which
> loads the component-library skills (Aceternity, ReUI, MUI, PrimeReact, Astryx,
> `component-libraries`) from `ui-libraries`. No plugin here may declare `dependencies`
> (an update that adds one leaves it uninstalled and the plugin fails to load). Install
> them now:
>
> ```bash
> /plugin install ui-ux@cc-plugins-marketplace
> /plugin install ui-libraries@cc-plugins-marketplace
> ```
>
> It also gets better with `design-kit` (pre-build artboards and an extracted token record)
> and `skill-router` (the matching skill loads per file) — optional, see [Install](#install):
> `/plugin install design-kit@cc-plugins-marketplace`,
> `/plugin install skill-router@cc-plugins-marketplace`.

Credit: the redesign modes and never-change list (`creative-direction/references/redesign-preservation.md`), the category-default tells added to `sameness-fingerprint.md` on 2026-10-05 and the layout floors `craft-reviewer` judges are adapted from [leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) at ce26fc25 (MIT, © 2026 Leonxlnx), rewritten here rather than copied; upstream's figures are unverified, and their effect on what the model builds is unmeasured.

## Vocabulary

Eight words below carry load in every section that follows, and none of them means
here what it means in ordinary design talk. One clause each; the owning reference is
the authority, and the clause is a pointer, not a summary.

| Term | In one clause | Owned by |
| --- | --- | --- |
| **spine** | the eight questions a visitor asks that the page owes an answer to — slots with owners, not prescribed sections, and which of them are owed is archetype-keyed | `skills/creative-direction/references/offer-contract.md` |
| **archetype** | which of five kinds of thing this build is (creative/portfolio, marketing/campaign, product/SaaS, editorial/content, app/CRM), picked once and keying the spine, the depth budget and the motion ceiling | `skills/creative-direction/references/archetypes.md` |
| **draw** | one option pulled per axis from the concept deck under an exclusion window, never picked — the starting CONSTRAINT the concept works inside, not a description of the page | `skills/creative-direction/references/concept-deck.md` |
| **move** | a CATEGORY of craft device (hero archetype, scroll device, transition…) with a when-it-earns-its-cost rule; the concrete move is derived from the brief, never chosen off a list | `skills/creative-direction/references/moves-taxonomy.md` |
| **genus** | the recognisable KIND of artifact a page imitates — a technical drafting sheet, a boarding pass, a lab notebook; the level above register and vocabulary, and the one a `Banned genus:` line rules out for a run | `skills/creative-direction/references/concept-deck.md` |
| **concept deck** | the positive generator the draw comes from: five axes of STRATEGY, deliberately naming no typeface, product, vendor or colour, so it cannot decay into a catalog | `skills/creative-direction/references/concept-deck.md` |
| **register gate** | `divergence.mjs`'s `spine-register` check — the shipped copy in each buyer-facing spine slot is graded against a corpus of registers that slot must not be written in, scoped by the build task's `Spine regions:` line | `skills/creative-direction/references/register-corpus.md` |
| **section ledger** | the artifact carrying a guided run's per-section picks from the user to `/ui-ux:build` and then to the audit — the section-level sibling of taskmaster's visual contract | `skills/section-decisions/references/section-ledger.md` |

## The craft flow

`/craft-layer:craft <idea>` chains the whole path — it writes no framework code itself,
it orchestrates existing surfaces:

0. **creative-direction** — pin the offer contract (ONE product under its real name, the
   audience, the one primary action, the route list and route horizon, the page length, the
   mode, the **ambition tier**, the
   offer-spine slots the page owes), then generate a divergent concept (central metaphor,
   editorial voice, one signature interaction) that breaks the sameness defaults, before
   anything visual is decided.
1. **`/craft-layer:research`** — mine reference designs + interaction/layout patterns,
   emit a theme brief and a build task, biased toward the concept.
2. **`/ui-ux:theme`** — generate design tokens (light/dark) + live preview from the brief;
   `ui-ux:theming-system` derives the coherent token-system direction the brief carries.
3. **section-decisions** *(guided mode only)* — decide the page section by section with the
   user: the spine slots become a batched agenda, each section is offered as 2–3 structurally
   different treatments, and the picks land in a section ledger the build and audit read.
   Also runnable standalone as **`/craft-layer:sections`**. Skipped on `one-shot`.
4. **asset-sourcing** — decide where each visual asset comes from
   (build-vs-source-vs-commission) and record provenance under a licence gate, before the
   build. Same step, second decision: where each COMPONENT comes from — first-party ·
   registry block adapted · registry block as-is · installed library — so conventional
   furniture (nav, footer, pricing, FAQ, testimonial, form) is not rewritten from scratch
   while the signature section always is. A sourced block carries a greppable
   `component-source:` marker the licence gate reads; an unmarked one is invisible to it,
   which the reference states plainly instead of claiming a gate it does not have.
5. **motion routing** — DECIDE the motion, **before** the build, starting from the concept's
   ONE signature interaction: which section owns it, which skill implements it, what tier it
   costs. craft-layer writes no animation code itself — it resolves the build task's `Motion:`
   and `Signature:` lines. Route each surface to its owner (`motion-tiers` for the base
   tier and, through its routing table, page transitions, kinetic type, pointer effects, 2D
   physics and WebGL effects; `scroll-orchestration` for scroll-driven motion),
   then fold in the cross-cutting decisions: reduced-motion + reduced-bundle fallbacks, the
   **cumulative** motion budget, **RTL** effect-mirroring vs LTR-islands, and
   **accent-vs-surface contrast**.
6. **`/ui-ux:build`** — build components/layout in ONE pass (carrying the ledger's choices
   when step 3 ran, the asset plan, and step 5's resolved motion), applying `design-tokens`
   and `information-design`.
7. **`/craft-layer:audit`** — verify the craft gates (the signature interaction actually
   shipped, ambition conformance, offer contract, content depth, ledger
   conformance, per-tier + cumulative budget, reduced-motion, contrast, licence + asset-fit,
   hero posters, frame time under a 4x CPU throttle, the finish pass (dead controls, placeholder
   copy, bare empty states, invisible focus), the newer-skill gates; delegating full a11y +
   performance). It measures asset and chunk
   sizes itself before dispatching, and any gate it cannot measure is reported
   `not measured` rather than guessed — then routes the findings to a worker: without asking on a
   craft run, as an offer standalone, not at all when you ruled fixes out.
   **The run is not complete until this step ran**, and its report leads with the coverage
   it achieved: `Gates: <n> checked · <n> not checked · <n> not measured`, then
   `Triggers fired:` and `Visual:` lines. A green project suite is not this step — it proves the code is correct and proves nothing
   about whether the signature shipped or the contract was honored, which is the way this
   chain most often ends one step early.

## What the run writes outside your app


Working files, at fixed names so a later session — or a standalone
`/craft-layer:audit` — can find them by glob. They live in the taskmaster docs area,
`.cc-artifacts/taskmaster/craft/`, when the project has one (an older `taskmaster-docs/craft/` is
still read, never written), otherwise the session scratch area, and **never** in the shipped tree:

| File | Written by | Read by |
| --- | --- | --- |
| `craft/offer-contract.md` | step 0, after the archetype is classified | the audit's scope, length, mode and content-depth gates |
| `craft/divergence-record.md` | step 0, once the concept exists | the audit's anti-sameness gate and the plain-language what-line check |
| `craft/content-source.md` | step 0/1, from the copy that already exists | step 1's briefs, the build, and the audit's content-fidelity gate |
| `craft/section-ledger.md` | step 3 (guided only) | `/ui-ux:build` via the build task, and the audit's conformance gate |
| `craft/reference-board.md` | step 1 at the `ultra-craft` boost, echoed to you before any file is written | the audit's boost-evidence gate, and step 2's concept work |
| `craft/build-task.md` | step 5, once its six lines resolve | `/ui-ux:build` at step 6, and the audit's signature, named-escalation, ambition, banned-vocabulary, buyer-REGISTER and VOICE gates (`Spine regions:` is the register gate's only input; `Voice:` is the voice gate's) |

Missing any of them is not a failure — the gates that need them report `not checked` rather
than passing or failing a build that simply never saved one.

Fixed names are findable and collidable in the same move: a second craft run in one session
writes the same paths, and an abandoned run leaves its files exactly where the next audit
globs. So every one of them opens with a RUN STAMP — `Run: <YYYY-MM-DDTHH:MMZ> ·
<product-slug> · <absolute project root>`, computed once at step 0 and copied byte-identical
onto each artifact. When a glob matches more than one file the audit resolves it by that
stamp — a match stamped to another project is dropped, the newest agreeing stamp wins, and an
undecidable set is reported with every candidate rather than silently picking the first hit.
Artifacts whose stamps disagree are a finding: `divergence.mjs`'s `craft-stamp` assertion
fails when they do, when one is stamped to a different project, or when one carries no stamp
while a sibling does. Artifacts written before this rule carry none, and a lone unstamped one
is used and reported as such.

One file DOES land in the project: the asset **provenance manifest**, written at step 4 under
one of the names the licence gate globs for — `ASSETS`, `CREDITS`, `PROVENANCE`, or
`THIRD-PARTY-NOTICES`. A manifest at any other path reads as absent to the gate. An
all-in-code build still owes one, as a first-party declaration.

A second thing lands in the project, and it is deliberately not one of the manifest names above:
`.cc-artifacts/craft-layer/`, carrying a `.gitignore` holding `*`. It is git-invisible, and it is the only
craft artifact that must OUTLIVE the session — a run log in session scratch has no memory to
offer the next run, which is the whole point of it. It holds `run-log.md` (the project memory),
`waivers.json` (see the divergence gate below), and `shots/` — the audit's captured screenshots,
two per breakpoint at 390/768/1280 in light and dark. Versions before 2026-11-14 used `.craft-layer/`:
the gates still read its run log and waivers while the new files are absent, a run copies them
across before writing, and nothing deletes or writes the old directory.


## Modes, ambition, and boost

- **Mode** — `guided` asks at each decision point; `one-shot` takes the
  recommendation and keeps going. **`one-shot` is the default**; `guided` is
  entered by saying so ("guided", "section by section", "ask me as you go") or by
  running `/craft-layer:sections`. A `one-shot` run still carves out exactly one
  exchange — the concept fork
  (`skills/creative-direction/references/offer-contract.md` Part 6).
- **Ambition tier** — how far the concept reaches: `restrained`, `standard`
  (the default), `maximal`. Sets how many sameness-fingerprint defaults the
  concept must break. The three tokens are the only ones that pin the row —
  `skills/creative-direction/references/ambition-tiers.md` owns them.
- **Boost** — `/craft-layer:craft ultra-craft …` pins ambition `maximal` and mode
  `guided`, mandates live dated research echoed as a reference board before any
  file is written, escalates the concept and review tiers, and red-teams the
  shipped tree. `ultra` as the FIRST token of this command's own args does the
  same; another command's `ultra` never fires it.

The reasoning behind these gates — why motion is decided before the build, why two
runs no longer look alike, what "award-grade" does and does not mean — is in
`rationale/craft-layer-design.md`, which does not ship with the plugin.

### Award-grade scoring

The creative-director scores candidates against the only published award rubric in this
field: **Design 40% · Usability 30% · Creativity 20% · Content 10%** — usability outweighs
creativity by design, and substance is scored at all. The agent cites this note as its
source; when the rubric moves, fix and re-date it here first.

> Last verified: 2026-08-11 — https://www.awwwards.com/about-evaluation/

## Skills

- **creative-direction** — the concept-first anti-sameness layer: generates a divergent
  concept (metaphor, editorial voice, one signature interaction), drafts its candidates before scoring any,
  and records a divergence the audit checks; owns the offer-contract, ambition-tier,
  content-depth and sameness-fingerprint checks. **Of those four, only sameness-fingerprint
  has a script behind it.** `template/craft-gates/divergence.mjs` is the entire scripted
  surface: it reads the registry's type families and copy register LIVE from
  `skills/creative-direction/references/sameness-fingerprint.md` and encodes the hue band and
  the repeat window, plus `craft-stamp` and `spine-register` — one slice each of the offer
  contract. Standing: **gate** for what that file asserts; **agent-graded** for everything
  else these four own — the ambition tier's K, the content-depth budget, the offer spine's
  slot coverage, and the registry's spine and vocabulary-move lists — where
  `/craft-layer:audit` reads the reference and judges, and no script fails a build over it.
- **section-decisions** — the guided-build checkpoint: derives a decision agenda from the
  offer contract's spine slots (never an invented one), batches it into three capped rounds,
  offers 2–3 structurally different treatments per section, and records the picks in a
  section ledger the build task carries and the audit checks for conformance. Owns the
  agenda, the rounds, and the ledger; routes all option-drawing to `taskmaster:visual-decisions`,
  the real-component rung of `taskmaster:visual-decisions`, `/design-kit:design` artboards and
  `/ui-ux:theme`, each optional.
- **design-research** — a repeatable method to mine reference designs and patterns and
  emit briefs in the exact form `/ui-ux:theme` and `/ui-ux:build` consume.
- **theming-system** — MOVED to the `ui-ux` plugin (2026-07-27); it sits beside
  `design-tokens` and `shadcn-theming`, which own the same concern. The craft flow
  still uses it: `/craft-layer:research` and `/craft-layer:craft` invoke
  `ui-ux:theming-system` to derive the token-system direction the brief carries.
- **asset-sourcing** — build-vs-source-vs-commission for icons, SVG/vector, 3D models,
  animated overlays, and illustration/imagery: a categorical source taxonomy plus a hard,
  audited licence/provenance gate; reuses motion-tiers tier 4 + the Vector tier. It also owns
  the COMPONENT decision — four classes over conventional furniture, the signature always
  first-party, the origin recorded per block — with an explicit table of which of its rules
  are gates and which are recorded-but-unenforced.
- **motion-tiers** — the tier decision system, named for the JOB rather than the package
  that currently does it: **UI state / layout** (Framer Motion), **Timeline / SVG**
  (anime.js), **3D / WebGL** (Three.js/R3F), **Sprites**, and **Vector** (Lottie / Rive)
  — each with when-to-use, a perf budget, a `prefers-reduced-motion` fallback, a
  reduced-bundle fallback, and a per-framework tool binding. A superseded package is then
  a fact to re-verify, not a taxonomy to rewrite. Its routing table sends five surfaces to
  references it carries: **page transitions** (View Transitions, shared elements across
  React/Next/Nuxt/Astro, reduced-motion + unsupported-browser fallback), **kinetic
  typography** (split-text reveals, variable-font axes, phrase cross-fades), **pointer
  effects** (custom cursor, magnetic, tilt, drag: the a11y rules and one rAF pointer loop),
  **2D physics** (matter.js: real-physics-vs-spring, a body cap, a keyboard route), and
  **WebGL effects** (postprocessing + custom shaders on Tier 3: the GPU-cost decision, a pass
  budget, a static fallback).
- **information-design** — hierarchy, data density, tables/dashboards, and when to reach
  for data-viz — for the data-dense CRM/SaaS targets.
- **scroll-orchestration** — the smooth-scroll substrate (Lenis) + scroll-driven
  animation contract; references `gsap.md` for ScrollTrigger and CSS scroll-driven as
  the reduced-bundle path. Its `references/scroll-acts.md` owns the scroll ACT — a pinned
  scene, a scrubbed frame sequence, a scroll-revealed panel — with the frame budget, the
  three states each act owes, and the rule that a sequence the visitor can only watch
  advance is an entrance reveal with more frames.
- **threejs-best-practices** — scenes, renderers, shaders, react-three-fiber and drei, glTF/GLB
  loading, disposal and GPU leaks, for Tier 3.
- **ultra-craft** — the boost protocol behind `ultra` and `ultra-craft` (see Modes, ambition,
  and boost).

## Commands

- **`/craft-layer:craft`** — the idea→app orchestrator (chain above). Add `guided` to decide
  the page section by section as part of the same prompt.
- **`/craft-layer:sections`** — the guided section-decision loop standalone: for a page whose
  concept and tokens already exist, or to re-decide one section later. Decides; builds nothing.
- **`/craft-layer:research`** — run the design-research playbook standalone.
- **`/craft-layer:audit`** — audit a project against the craft gates.
- **`/craft-layer:motion`** — list the motion kit, install primitives into the project, or audit
  its motion values into tokens (below).

## Motion kit

Ten motion primitives a project installs and owns: zero-dependency ES modules with JSDoc types and
one `index.d.ts` (`template/motion-kit/core/`), thin React hooks and components (`react/`), Vue
directives, components and composables (`vue/`), and a gallery page with a reduced-motion switch
(`demo/index.html`; serve the `motion-kit` folder, then open `/demo/`).

| Primitive | What it does |
| --- | --- |
| `reveal` | enters on scroll into view; the content stays visible until the script runs |
| `stagger` | brings a container's items in order on one observer, a token step apart, capped |
| `counter` | counts to a number with `Intl.NumberFormat`; no reflow, screen readers hear the final value once |
| `marquee` | seamless loop with a visible pause; copies hidden from screen readers and Tab; still under reduced motion |
| `magnetic` | pulls a control toward a nearby pointer; off on touch; keyboard focus gets the same emphasis |
| `tilt` | bounded 3D tilt with an optional glare; off on touch |
| `splitText` | word or character reveal that keeps the text whole for screen readers |
| `startTransition` | view transitions with shared-element naming, queued updates and an instant fallback |
| `animateSpring` | closed-form spring for any number, retargetable mid-flight, exportable as a CSS `linear()` |
| `scrollProgress` | scroll- or view-linked animation on native timelines, a passive listener elsewhere |

Each takes `(element, options)` and returns its cleanup. It reads your `--motion-duration-*` and
`--motion-ease-*` tokens (or ui-ux's `--duration-*`, `--ease-in`, `--ease-out`) before its
defaults, follows `prefers-reduced-motion` the moment it changes (`setMotionPreference()` serves
a site toggle), pauses loops off screen and in hidden tabs, writes only `translate`, `rotate`,
`scale` and opacity, and never moves the scroll. The contract, every option and when a library
tier is the better pick: `skills/motion-tiers/references/motion-kit.md`.

`/craft-layer:motion add <primitive...>` takes the names `list` prints: `reveal`, `stagger`,
`counter`, `marquee`, `magnetic`, `tilt`, `split-text`, `view-transition`, `spring`,
`scroll-progress`, and `tokens` for the shared helpers alone. It detects React, Vue, Svelte or plain pages, TypeScript or
JavaScript, and the folder (`src/lib`, `lib`, `utils`, Laravel's `resources/js`). It copies each
primitive with exactly the modules it imports, its adapter and its type declarations
(`scripts/motion-kit.mjs`, which never overwrites a file you changed without your yes: keep yours
and the rest still installs, or replace it), maps the kit's tokens onto yours or adds a token block, and prints a usage snippet per primitive. `/craft-layer:motion tokens` runs
`scripts/motion-tokens.mjs`: every duration, delay, easing, spring and `@keyframes` across CSS,
SCSS, Less, Tailwind classes, Motion, GSAP, anime.js, WAAPI, Vue and Svelte; how many distinct
values the project ships and where; a token scale mapped onto the kit's; and the replacement per
file and line in a form its library reads, which the command applies on your yes. The craft flow names a kit primitive on its
`Motion:` line for any effect the kit covers and installs it before the build.

Standing: **gate** for the spring solver, token reading, split-text naming, the reduced-motion
path, the installer's closure and the audit (`scripts/__tests__/motion-kit.test.sh`); the demo
page's clean load runs only where Playwright launches, which CI does not; stack detection, type
stripping and the craft flow's preference are **recorded**.

## Agents

- **creative-director** — read-only agent that generates and scores divergent creative
  concepts (metaphor, editorial voice, signature interaction) and returns the winner plus a
  divergence record the craft audit checks.
- **craft-reviewer** — read-only reviewer for the craft gates (signature-interaction shipped,
  offer contract, content depth,
  anti-sameness, section-ledger conformance, reduced-motion per tier, lazy + static-fallback
  3D, per-tier budgets, sprite/asset budgets, licence + asset-fit, accent-vs-surface
  contrast). Cites the sizes and ratios the audit measured for it, and reports `not measured`
  rather than guessing when it has none. Delegates a11y → `/ui-ux:audit` and performance →
  `/resilience:review --concern performance`.

## Reuse map

craft-layer **references, never re-teaches**, these existing skills:

| Concern | Owned by |
| --- | --- |
| Design-token scales | `plugins/ui-ux/skills/design-tokens` |
| Palette / theme value generation (craft-layer's own `ui-ux:theming-system` derives the token-system DIRECTION; these own the VALUES) | `plugins/ui-ux/skills/shadcn-theming` + `/ui-ux:theme` |
| Motion library idioms (Framer, GSAP, anime.js) | `plugins/ui-ux/skills/motion-best-practices` (+ `references/animejs.md`) |
| GSAP timelines | `plugins/ui-ux/skills/motion-best-practices/references/gsap.md` |
| Spring/tween alternative (`motion-tiers/references/physics-motion.md` cites it, to decide when NOT to use physics) | `plugins/ui-ux/skills/motion-best-practices` |
| View Transitions API (`motion-tiers/references/page-transitions.md` cites it) | `plugins/ui-ux/skills/motion-best-practices` |
| Three.js / R3F correctness (`motion-tiers/references/webgl-effects.md` cites it) | `skills/threejs-best-practices` in this plugin; `/code-review:review` loads it when the diff imports `three` |
| One-writer-per-property (the motion-tiers references cite it) | `plugins/craft-layer/skills/motion-tiers/references/gotchas.md` |
| RTL / BiDi base rules (the four-rule floor plus the motion decisions + LTR-islands) | `plugins/craft-layer/skills/motion-tiers/references/rtl-bidi.md` |
| Option staging for guided builds — consent gate, ASCII + shell HTML mockups (section-decisions decides WHAT to ask, never how to draw it) | `plugins/taskmaster/skills/visual-decisions` |
| Real-component option previews on a live server | the real-component rung of `taskmaster:visual-decisions` |
| Validating the ASSEMBLED page after the section picks | `plugins/taskmaster/skills/experience-walkthrough` |
| Requirement clarification into a spec + cards (section-decisions consumes a spec, never re-interrogates it) | `plugins/taskmaster` |
| Full WCAG accessibility (craft checks only accent-vs-surface contrast itself) | `/ui-ux:audit` |
| Performance / Lighthouse (optional external delegation) | `/resilience:review --concern performance` requires the `resilience` plugin; skipped if not installed |
| Chart form / color | the `dataviz` skill (external host skill, not in this repo) |
| Pre-build artboards a user picks a direction from, and the project's extracted `.cc-artifacts/design-kit/design-system/` token record a run should start from (an older project's `design-system/`) | `plugins/design-kit` — `/design-kit:design` and `/design-kit:system`; install it by name, skipped if not installed |

## Install

Install it with its companions — no plugin pulls another in (see the notice at the top):

```bash
/plugin install craft-layer@cc-plugins-marketplace
/plugin install ui-ux@cc-plugins-marketplace
/plugin install ui-libraries@cc-plugins-marketplace
```

- **`ui-ux` — required.** craft-layer writes no build logic itself; `/ui-ux:theme` owns token
  generation (step 2) and `/ui-ux:build` owns the build (step 6). Without it the chain has no
  step 2 and no step 6.
- **`ui-ux` — required for the audit, too.** `/craft-layer:audit` delegates the full
  accessibility pass to `/ui-ux:audit` unconditionally; craft-layer checks only
  accent-vs-surface contrast itself.
- **`ui-libraries` — required with ui-ux.** `/ui-ux:build` names the component-library
  skills as `ui-libraries:<skill>`; without the plugin a build on Aceternity, ReUI, MUI,
  PrimeReact, Astryx or any other library runs without its rules.
- **`design-kit`, `skill-router` — recommended, not required.** design-kit supplies the
  artboards and the design-system record above; skill-router loads the matching stack
  skill per file. Every step runs without them.
- **`resilience` (performance review) — genuinely optional.** `/resilience:review --concern performance` is explicitly skipped when the
  plugin is absent.
- **`taskmaster` — optional.** It stages guided-mode options at higher fidelity (and
  the real-component rung of `taskmaster:visual-decisions` above it, when the project has a runnable host); without them
  decisions degrade to written multiple-choice and every gate still runs.

## Evals

`evals/` holds control-arm probes from the 2026-09-25 design-capability corpus
(`rationale/2026-09-25-design-capability-corpus/`): each case names a rule the base model
is expected to get wrong from memory, and a new artifact for that rule ships only if the
no-plugin arm fails it. Run them with the write grant — the cases write files, and
`Write`/`Edit` are gated tools the runner will not hand a plugin without it:

```bash
claude plugin eval ./plugins/craft-layer --ablation with-without --runs 5 \
  --allow-tools Write Edit --no-publish --trust-plugin
```

Without the grant the suite still loads and then declines the case, so a clean-looking run
has measured nothing. State the run count and vote spread with any delta.

## History

The craft suite that used to bring `craft-layer`, `ui-ux` and `ui-libraries` was retired on
2026-09-26.
