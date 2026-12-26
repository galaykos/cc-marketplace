# Build vs source vs commission — the decision

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

This reference owns the core decision the router points every asset kind at: given a
need, WHERE does the asset come from, and under what terms. It scores six axes and ends in a question
to the user: two to four of the five categorical source classes, one recommended. It names no vendors, no
marketplaces, and no packs — only categories and the criteria that pick between them.

The router (`../SKILL.md`) has already classified the KIND (icon, vector, 3D,
illustration/imagery, animated-overlay content, font, video) and sent the licence and
format specifics to the per-kind references. This file is kind-agnostic: the same six
axes and five classes apply whatever the asset is.

## The six axes

Score every candidate source against all six. No single axis decides alone; a source
wins when it is acceptable on every axis and best on the ones that matter for the
surface. Show the scores that separate the options in the question to the user, and record the
scoring with their pick so the craft audit can check it.

1. **Budget** — the human/time and money cost to obtain the asset at the required
   quality. Building in code is cheap for simple shapes and expensive for rich
   illustration; commissioning is the inverse. State the cost, do not hand-wave it.
2. **Licence** — can this asset ship, under what obligations (attribution, share-alike,
   licence-text bundling, ToS limits)? The full licence-class taxonomy and the
   machine-findable provenance requirement live in `licence-discipline.md`; this axis
   only asks "is the licence acceptable AND declarable" — an undeclarable licence
   fails here before any other axis matters.
3. **Format** — does the source yield the right format for the kind (SVG for icons and
   vector, glTF/GLB for 3D, AVIF/WebP for imagery, an open font format), with the
   fallback the kind requires? A source that only offers a wrong or lossy format is a
   format-axis failure even if it is free and permissively licensed.
4. **Perf / bundle** — the shipped weight and runtime cost, against the budgets in
   `../../motion-tiers/references/tier-budgets.md`: the 3D bundle (tier 3), sprites and rendered
   art (tier 4), Lottie and Rive files (tier 5). A font answers to the KB ceiling in its spec
   (`../../creative-direction/references/type-strategy.md`). A source over its budget fails this
   axis. This plugin sets no cap for polygons, textures or photos: measure those, record the
   number, and never quote a cap as if one existed.
5. **Fidelity** — does the asset meet the award-grade quality bar for the surface
   (crispness, consistency with the rest of the system, art direction)? A cheap,
   correctly-licensed, well-formatted asset that looks generic still fails fidelity.
6. **Uniqueness** — is a bespoke asset REQUIRED here, or is a shared/common one
   acceptable? A hero, a brand mark, a signature illustration, or a distinctive icon
   system usually must be unique; a utility glyph rarely does. **Uniqueness feeds the
   existing anti-sameness gate**: a default stock hero or a default icon set is a
   fingerprint default — a same-as-everyone choice the anti-sameness reviewer flags,
   not a neutral one. High uniqueness pushes the decision toward build-in-code or
   commission; low uniqueness admits a shared open source.

The axes interact: a high-uniqueness, high-fidelity need with a modest budget points at
commission or build-in-code; a low-uniqueness utility need with a tight budget points at
build-in-code or an open-source library. Licence and format are gates — fail either and
the source is out regardless of the other four.

## When the answer is COMMISSION, say so and stop

This decision can return an answer the craft flow cannot execute. Commissioned
illustration, a bespoke type sculpture, a photoreal 3D scene with no Blender to render it —
these are what the top of the field is actually built from, and no orchestration layer
produces them. A product or object shot leaves that list when
`bash "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/render-kit/find-blender.sh"` prints a Blender: the render kit
makes it build-in-code at rendered fidelity (`render-kit.md`). The honest failure mode is not
admitting it: the axes get re-run until they yield something build-in-code can satisfy, and
the result is recorded as a decision when it was a capitulation.

So when the axes point at commission, tell the user and ask what ships meanwhile:

- **commission it** — the artwork the page needs; money and lead time, and the build waits or leaves
  the slot open;
- **a first-party stand-in** — the page is complete today; it looks simpler than the real thing;
- **leave the slot out** — nothing to replace later; the page loses that moment.

Then:

- **Record commission as the answer**, in the asset plan and the provenance manifest,
  even when the user picked a stand-in for now. The gap is
  the useful information — it tells whoever picks this up what the page is missing.
- **Name the substitute as a substitute.** A first-party mark standing in for
  commissioned artwork is a stand-in, and the divergence record should not
  claim it as a design choice.
- **A build whose every asset resolves to first-party has probably hit this ceiling
  rather than reasoned its way to a position.** Check whether the brief truly needed no
  imagery, or whether nothing here could have produced any. Both are legitimate; only one
  is a design decision.

**And when the contract pinned `maximal`, that check has teeth instead of being a note.** An
asset plan resolving to first-party-and-nothing-shipped satisfies the licence gate — the
manifest is complete and honest — and fails the asset-posture floor in
`../../creative-direction/references/ambition-tiers.md`, because a brief asking for reach
asked for the one thing emptiness cannot deliver. Only the user can waive the floor; the divergence
record carries the reason and their words.

The escape from that floor is **build-in-code**, not commission. Class 1 covers generative
and procedural imagery — canvas, shaders, programmatic SVG systems, sprite systems, and a
rendered 3D product shot from the render kit when `find-blender.sh` prints a Blender — which
is authored art direction this flow can actually execute, at a fidelity hand-authoring a rich
illustration never reaches. Commission stays the honest answer for character illustration,
bespoke type sculpture, and photoreal 3D when no Blender is found, and stays unexecutable.
Reading the floor as pressure to re-run the axes until they yield commission is backwards: it
is pressure to notice that class 1 was available and nobody reached for it.

## The five source classes

The taxonomy is CATEGORICAL. These are the only source classes; a specific vendor,
marketplace, stock site, or named pack is never the answer — the class is.

### 1. build-in-code

The asset is authored as code/markup in the repo — an SVG hand-written or generated,
a shape drawn with CSS/Canvas/WebGL, a 3D primitive composed in the scene graph.
- **Offer when** uniqueness is high, the shape is simple-to-moderate, exact control and
  themeability matter, and there must be zero third-party licence surface. Icons,
  logos, diagrams, simple decorative vector, and geometric 3D favour this class.
- **Licence** — first-party by definition; the provenance manifest records it as
  `origin: first-party`, no external licence-class.
- **Cost/risk** — engineering time; rich illustration or organic 3D is expensive or
  infeasible to hand-author at award-grade fidelity.

### 2. open-source-lib

The asset (or the runtime that plays it) comes from an openly-licensed library or an
open, redistributable asset collection — used categorically, never named here.
- **Offer when** uniqueness is low, a well-formatted open asset exists at the required
  fidelity, and its licence is permissive/declarable. Utility icon sets, common vector
  shapes, and open runtimes for vector motion (Lottie/Rive) fit here.
- **Licence** — `permissive` / `public-domain/CC0` / `CC-BY`; attribution obligations
  and licence-text bundling (e.g. SIL-OFL fonts) are enforced by `licence-discipline.md`.
- **Cost/risk** — near-zero cost, but sameness risk (see the uniqueness axis) and a
  provenance obligation that must be declared.

### 3. asset-marketplace

A licensed asset is obtained through a commercial asset marketplace as a CATEGORY —
this file names no specific marketplace and ships nothing from one.
- **Offer when** an open-source asset does not exist at the fidelity required, the need
  is not unique enough to justify commissioning, and the user is ready to pay for a
  clearly-licensed asset. Mid-fidelity illustration, imagery, and 3D models fit here.
  Name the price; the user buys it, never the run.
- **Licence** — typically `commercial`; the licence terms and any per-seat/redistribution
  limits are recorded per `licence-discipline.md`, and the licence must be shippable.
- **Cost/risk** — money + the sameness risk of a widely-sold asset (uniqueness axis);
  the kill-trigger forbids naming the marketplace or shipping the asset from this skill.

### 4. commission

A bespoke asset is commissioned from a human creator (illustrator, 3D artist,
type designer, motion designer).
- **Offer when** uniqueness AND fidelity are both high and no build-in-code path reaches
  the bar — signature illustration, a brand-defining 3D object, a custom typeface.
- **Licence** — `commissioned`; the deliverable's rights/usage terms are recorded and
  must permit the intended shipping.
- **Cost/risk** — highest money and lead-time cost; reserved for assets that carry the
  surface's identity.

### 5. AI-assisted

The asset is generated or substantially derived with an AI tool.
- **Offer when** it accelerates a first-party asset AND the tool's terms permit the use;
  name the tool, its price and its terms, and treat output as provenance-uncertain until verified.
- **Licence** — `AI-assisted`: provenance-uncertain / ToS-bound. Record the tool and its
  terms per `licence-discipline.md`; never assume the output is unencumbered.
- **Cost/risk** — provenance and rights uncertainty, plus a real sameness/quality risk;
  the fidelity and uniqueness axes still apply.

## Selection criteria (summary)

Each line names the class to recommend; the user picks.

- Product or object art at render fidelity, `find-blender.sh` prints a Blender →
  **build-in-code** through the render kit (`render-kit.md`).
- High uniqueness + high fidelity, infeasible to hand-author → **commission**.
- High uniqueness + moderate complexity, controllable in code → **build-in-code**.
- Low uniqueness, open asset exists at fidelity, declarable licence → **open-source-lib**.
- Mid fidelity, no open asset, unique-enough to pay but not to commission → **asset-marketplace**.
- Accelerating a first-party asset, tool terms permit → **AI-assisted** (record provenance).
- Any class → the licence must be acceptable AND declarable, and the format + existing
  perf budget must be met, or the class is out on a gate axis.

## Kill-trigger boundary (binding)

**Allowed:** open formats / standards / techniques (glTF, GLB, AVIF, WebP, SVG, USDZ)
and de-facto open tools / runtimes (SVGO, Draco, meshopt, Lottie, Rive) — the latitude
motion-tiers takes with Framer / anime / Three.js. **Kill-trigger:** a commercial asset
VENDOR / MARKETPLACE / stock site, a named ICON PACK, or shipping an actual asset.

Naming a category (`asset-marketplace`, `commission`) is required and correct; naming a
specific vendor, marketplace, stock site, or pack, or committing an actual icon set,
model, or image into a plugin, means this framework has become a catalog — stop and
re-scope to categories + selection criteria.
