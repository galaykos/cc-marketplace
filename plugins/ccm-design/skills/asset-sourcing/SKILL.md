---
name: asset-sourcing
description: Use when a landing page, marketing site or web-app surface needs hero or feature art or another visual asset — a rendered 3D product shot (headless Blender render kit), illustration or imagery, an icon system, SVG/vector, a 3D model, a font, or background video — deciding build, render, source or commission, format, bundle cost and licence/provenance. Never names a vendor.
---

## What this decides

This skill owns WHERE an award-grade visual asset comes from — build it in code,
source an open one, or commission it — and pins the format, bundle cost, and licence
of that choice. It does not author the asset, re-teach a runtime, or theme it. Those
jobs belong to neighbours:

- Sprite-sheet / raster-frame authoring:
  `../motion-tiers/references/sprite.md`; background video
  playback: `../motion-tiers/references/video.md`.
- Lottie-vs-Rive vector-motion playback + budget:
  `../motion-tiers/references/vector.md`.
- Three.js / R3F 3D correctness: `../threejs-best-practices/SKILL.md`; the Tier-3 bundle budget:
  `../motion-tiers/references/tier-budgets.md`.
- Token / `currentColor` theming of an asset:
  `ccm-design:design-tokens`.
- Typeface-as-motion and variable-font selection:
  `../motion-tiers/references/kinetic-typography.md`.
- Modal mechanics: enter/exit and its reduced-motion form in `../motion-best-practices/SKILL.md`
  § CSS transitions and entry/exit effects; focus containment and return in
  `../a11y-audit/SKILL.md` § Keyboard and § Focus management.
- Dialog / focus-order a11y of an overlay: `/ccm-design:audit`.

The net-new value here is the source decision, the categorical taxonomy, and the
licence/provenance gate — nothing this skill routes to owns those.

## Ask before anything is built, bought or installed

Where an asset or a section comes from is the user's pick. It decides what the page looks like, what
it costs, and whose licence it ships under. Ask with AskUserQuestion, one question per asset or block,
2–4 options, each with what it gains and costs (money, licence duty, weight, time), one marked
(Recommended) with why. Put up to four in a call, the hero first. Installing a package or registry
block, buying, commissioning, generating with an AI tool, rendering, and shipping a stand-in each need
that answer; so does leaving an asset out. No answer or nobody there: leave the asset undone, list the
open questions and stop. Only a hands-off mode typed in this request, or passed on by the command that
called this one, decides without them, and it never spends money. A subagent returns the question with its options instead of picking.

Not asked: a component library the target already ships, a format or budget rule below, an asset the
user already named.

## Classify the asset

Answer in order; the first kind that matches says which reference frames the options:

1. An **icon** or a whole icon system (nav glyphs, action affordances, a set)? →
   `references/iconography.md`.
2. A flat **vector** — logo, diagram, line-art, decorative SVG? →
   `references/vector-3d.md` (SVG half).
3. A real **3D** model, product viewer, or AR object (glTF / GLB / USDZ)? →
   `references/vector-3d.md` (3D half) — budget + correctness hard-cited to threejs.
4. **Illustration or photographic imagery** — a hero, spot art, a content photo? →
   `references/illustration-imagery.md`; for product or object art on a marketing surface, "Render
   it" below is one of the options.
5. **Animated overlay content** — a Lottie / animated-SVG / short video living inside
   a modal? → `references/animated-modals.md` (owns SOURCING the content; cites modal
   mechanics by path).
6. A **font** / typeface? → motion-tiers' `references/kinetic-typography.md` (+ `variable-fonts.md`)
   selects it; its LICENCE runs through the gate below.
7. Background or inline **video**? → `../motion-tiers/references/video.md` owns playback; its
   LICENCE runs through the gate below.

Every kind then passes the two cross-cutting gates before it ships.

## Per-kind one-liner

- **Icon** — a SYSTEM, not a pack: one stroke / grid / optical-size / corner /
  metaphor language, delivered as inline-SVG, SVG-sprite, or icon-font; `currentColor`
  for theming.
- **Vector** — hand-author or optimise SVG (SVGO), inline-vs-file by reuse; the source
  decision runs on the six axes.
- **3D** — glTF / GLB with Draco / meshopt, USDZ for AR; lazy-loaded and budget-gated —
  the numbers live in Tier-3 + threejs, not here.
- **Illustration / imagery** — custom-vs-open art direction, one visual language,
  AVIF / WebP delivered with a `<picture>` art-direction fallback.
- **Animated overlay** — build-vs-source the overlay motion (hand-code vs a shipped
  Lottie / `.riv` / video); reduced-motion + no-jank enter/exit are mandatory.
- **Font** — selection defers to motion-tiers' `kinetic-typography.md`; the gate carries its licence
  (SIL-OFL obliges shipping the licence text + Reserved-Font-Name).
- **Video** — playback, poster, preload, pause control and encode are owned by
  `motion-tiers` `references/video.md`; this skill decides the source, and the gate
  carries its licence.

## The source decision (six axes)

WHICH of the five source classes to offer and recommend is worked out in
`references/sourcing-decision.md` on six axes — budget · licence · format · perf/bundle · fidelity · **uniqueness** —
across build-in-code · open-source-lib · asset-marketplace · commission · AI-assisted.
The uniqueness axis feeds the EXISTING anti-sameness gate: a default stock hero or a
default icon set is a fingerprint default, not a neutral choice.

## Render it — product-shot art for a marketing surface

Offer this lane for hero, feature or tile art on a marketing page whenever
`bash "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/render-kit/find-blender.sh"` prints a Blender. It is build-in-code
(class 1) at rendered fidelity: procedural geometry, PBR materials and studio light in a scene
script, Cycles to transparent PNG, WebP out. The options to put beside each other:

- **render it** — first-party 3D art that can move; adds a scene script and image files to the repo
  and several minutes of work (measured figures: `references/render-kit.md`);
- **SVG or CSS art** — light and quick, in the page's own code; reads flatter beside a render;
- **the user's own photo or artwork** — the real product; they have to supply it;
- **no hero art** — type and layout carry the page; right when the concept argues for it.

Once the user picks the render:

- **Model from the brand.** The accent hex and logo SVG are scene arguments; start from
  `"${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/render-kit/examples/hero-dock.py"`. The kit ships code, never art.
- **Layer what moves.** `kit.render_layers()` renders each moving group through one camera, the
  back layer carrying the front layers' shadows; `layer-motion.css` stacks and moves them.
- **Look before it ships.** Draft at `--size 400 --samples 32`, Read every PNG, fix light and
  materials, render full size, Read again: clean bevels, distinct materials, one soft shadow inside
  the frame, nothing clipped, the accent true to its hex.
- **Budget and provenance.** `render.sh` flags a WebP over the eager figure and records each one
  `origin: first-party` with the scene script as its source: keep the scene and `kit.py` in the project.
- **No Blender:** leave the option out and tell the user why, so they can install one if they want the
  render. Never download or install it unasked.

API, layering, art-direction checks and the page side: `references/render-kit.md`. **Standing:**
find-blender's order and the WebP layers with their manifest records are `gate`
(a test in the marketplace repository; the render half SKIPs in CI, which has no Blender); the
look is `agent-graded`.

## The component decision (four classes)

A SECTION is not an asset, and it has its own sourcing decision:
`references/component-sourcing.md`, six axes across first-party · registry block adapted ·
registry block as-is · installed library. It always runs — an installed library resolves it
immediately rather than suppressing it, and anything else is a question to the user — and the
signature interaction is always
first-party, because a block published for general reuse cannot carry the one move that is
this brief's alone. A sourced block declares itself with a greppable `component-source:`
marker keyed to a manifest record; an UNMARKED one is invisible to the gate, which that
file states rather than papers over.

## Cross-cutting checks (agent-graded, two slices gated)

**Standing: `agent-graded`**, except two slices `"${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/craft-gates/divergence.mjs"` reads (`gate`
where run): `asset-manifest` (every HEAVY asset has a record with a source and licence-class) and
`poster-first` (hero video, canvas or 3D arrives on a poster or still). The rest is the reviewer's,
and a run that never dispatches the audit ships it unchecked. Both apply on top of the routed kind:

- **Licence / provenance gate** (INDEX-THIN — the schema lives in
  `references/licence-discipline.md`). Every build that ships a non-code visual or
  font asset carries a machine-findable provenance record per asset (licence-class +
  source); an all-in-code build still ships the manifest, asserting "no third-party
  assets". A missing manifest, an orphan asset, or an empty / `unknown` licence value
  is the finding — the gate checks declaration completeness + schema, not legal truth.
  Full licence classes, the obligations, and the manifest shape:
  `references/licence-discipline.md`.
  **A complete manifest is not automatically a discharged asset plan.** When the contract
  pinned `maximal`, a manifest declaring first-party-and-nothing-shipped passes THIS gate and
  fails the asset-posture floor — different questions, and the second one is why a build that
  was asked for reach can ship no imagery with every gate green
  (`../creative-direction/references/ambition-tiers.md`; the escape is build-in-code
  generative imagery, not commission — see `references/sourcing-decision.md`).
- **Reduced-bundle + reduced-motion fallback** — every asset kind ships a lighter path
  (static poster, lower-fidelity format, or an in-code fallback) AND a reduced-motion
  path. These reuse the EXISTING sprite / webgl budgets and motion-tier fallback rules —
  no new budget numbers are invented here.

## References

- `references/sourcing-decision.md` — build-vs-source-vs-commission on the six axes +
  the five categorical source classes and their selection criteria.
- `references/licence-discipline.md` — the licence / provenance gate: licence classes,
  what each obliges, and the machine-findable manifest requirement.
- `references/component-sourcing.md` — where a SECTION comes from: the four component
  classes, the `component-source:` marker the orphan scan reads, and an explicit table of
  which of its rules are gates and which are recorded-but-unenforced.
- `references/iconography.md` — icons as a system: consistency axes + icon-font vs
  inline-SVG vs SVG-sprite + `currentColor` theming + a11y.
- `references/vector-3d.md` — SVG/vector sourcing (SVGO, inline-vs-file) + 3D-model
  sourcing (glTF / GLB, Draco / meshopt, USDZ); all perf numbers cited to Tier-3.
- `references/illustration-imagery.md` — illustration + imagery art-direction
  (custom-vs-open, AVIF / WebP, `<picture>`), feeding the "no default stock hero".
- `references/animated-modals.md` — sourcing the animated overlay CONTENT; cites modal
  mechanics + `/ccm-design:audit` by path.
- `references/render-kit.md` — rendering product-shot art with headless Blender: setup, the
  `kit.py` API, matched-camera layers, the art-direction checks, budget, provenance, page markup.

## Anti-patterns

- **Naming a vendor** — a commercial asset vendor, marketplace, stock site, or a named
  icon pack. Open formats / standards (glTF, GLB, AVIF, WebP, SVG, USDZ) and open tools
  / runtimes (SVGO, Draco, meshopt, Lottie, Rive) ARE fine to name; a vendor is the
  kill-trigger. Carve-out: a **hosted 3D scene or shader runtime** — a scene file and player
  served from the authoring tool's origin — is a SOURCED asset even when the team built the
  scene, with plan and licence terms (watermark tier, commercial-use clause, who hosts the
  file); its record names host, plan and watermark. Name it here only by that category; the
  named runtimes live in `../motion-tiers/references/hosted-runtimes.md`.
- **Shipping an asset** — this skill decides sourcing; it never ships an actual icon
  set, model, or image. Ship an asset and it has become a catalog — stop and re-scope
  to categories + selection criteria.
- **Re-teaching a neighbour** — copying motion-tiers, Vector-tier, threejs, or
  design-tokens content in here instead of citing it by path; any restated budget
  NUMBER or re-taught API is a finding.
- **A shipped asset with no provenance** — a third-party or AI-assisted asset with no
  machine-findable licence + source record; the licence gate fails it.
- **A default posing as a choice** — a stock hero or a stock icon set shipped as the
  "neutral" default; the uniqueness axis flags it as a sameness fingerprint.
- **Told afterwards** — a render, a paid asset, a new package or a stand-in the user learns about from
  the finished page.
