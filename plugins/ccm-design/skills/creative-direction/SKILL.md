---
name: creative-direction
description: Use when a website, homepage, landing page, SaaS, CRM or app must not look generic ("looks like every AI site", "make it feel premium", "it's boring") or a redesign has no idea behind it, and no concept is chosen yet — work type, one divergent concept, voice, content depth, palette direction. Runs before design-research, never instead of it.
---

## What this decides

This skill is the CREATIVE FRONT END of a craft build: it decides the distinctive
CONCEPT and the substance targets before `design-research` mines references (mining is
convergent — it averages toward the category norm). It is a **pure router**: every
subsystem's decision logic lives in a reference file; this body only routes, states the
seam, and holds the reuse boundaries. It settles, with the user:

- the **offer contract** (what the build sells) → `references/offer-contract.md`
- the **work-type archetype** and its dials → `references/archetypes.md`
- the **concept** (via the `creative-director` agent) → below
- the **content-depth budget** (anti-thinness) → `references/content-depth.md`
- the **palette DIRECTION** (not values) → `references/palette-strategy.md`
- what a build must **diverge from** (anti-sameness) → `references/sameness-fingerprint.md`
- the **MOVES taxonomy** it reasons from → `references/moves-taxonomy.md`
- the **editorial voice**, made buildable → `references/voice-contract.md`

It does NOT generate tokens/palettes (`/ccm-design:theme`, `design-tokens`, `shadcn-theming`)
or mine references (`design-research`). It produces DIRECTION + a concept; those tools
own values and mining.

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2–4 options,
each with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list
the open questions with their options and stop. Only a hands-off mode typed in this request, or passed
on by the command that called this one, decides without them. The references below say what to ask and when.

## The seam — runs before design-research

Loaded with no craft run open, for a page the user wants built: ask which run they want, and start
only that one — `/ccm-design:craft` (concept, tokens, art, motion, build and audit; the most time and
the most questions), `/ccm-design:build` (the page alone, quicker, no concept stage), or a concept
to look at with nothing built. `/ccm-design:craft` calls this skill as step 0 and owns the seam: it
classifies the archetype, dispatches the `creative-director` agent, then passes the concept the user
picked (and its divergence record) as an INPUT into the `design-research` briefs. `design-research`
mines by its own method and takes the concept as an input that biases the theme brief + build task. The
concept never reaches the build except through those briefs, so the command must thread
it; a concept generated and dropped is the failure this seam exists to prevent.

## Pin the offer contract before the concept

A distinctive page that never says what the product is, who buys it, what it costs, or what
to click has failed the commission. Before the archetype, pin ONE product under its real
name, the audience, the one primary action, the route list and route horizon, the page
length, the MODE (`one-shot` asks in batches, `guided` section by section), the AMBITION (a leading
`maximal`/`standard`/`restrained` token pins it outright — `references/ambition-tiers.md` owns the
floors it adds), and what is not shipping. A row the user stated is settled; a row you read out of
the brief is a question to them before the concept (`references/offer-contract.md` Part 1a). When the
brief admits several products, ask which one rather than building all of them.
The concept's metaphor is a design language, not a rebrand. A long scroll is legitimate when
DECLARED, and then carries its own rules. Slots, scope rule, and teeth live in
`references/offer-contract.md`; the craft audit checks it.

## Decide the archetype first

Classify the brief into one work-type archetype — creative/portfolio, marketing/campaign,
product/SaaS, editorial/content, or app/CRM — because every downstream dial (density,
motion energy, spine bias, depth target, palette mood) is archetype-keyed. Ambiguous or
multi-type → ask which one leads, the nearest match recommended. For a brief matching none
(e-commerce, docs, web3, game, community) the recommendation is the `general` fallback. The dial-set
and the classification rule live in `references/archetypes.md`.

## Generate the concept — dispatch the creative-director agent

The concept is DIVERGENT reasoning, so it is an agent, not a checklist: dispatch the
`creative-director` agent (`agents/creative-director.md`). It drafts N concepts before scoring any, one from the low-probability tail —
each a central metaphor, an editorial voice, and ONE signature interaction — seeded by the
anti-corpus differential (each must break K sameness-fingerprint defaults on K DIFFERENT
axes — K scales with the pinned ambition, `restrained` 1 / `standard` 2 / `maximal` 3), scores them on
distinctiveness × brief-fit × feasibility (feasibility includes a usability floor), and
returns a ranked fork set of 2–3 candidates plus a **structured divergence record** per candidate, which the audit later checks for the pick. The
agent owns the rubric; this skill only says WHEN to run it and WHAT it feeds.

**The main thread draws before it dispatches; the agent cannot.** It has `Read, Grep, Glob`
— no shell to hash a seed, no Write to record a draw — and three runs that left both to it
got an improvised seed. So the caller reads the run log for what to exclude, seeds from the first field of
`printf '%s' "$brief$(date +%F)" | cksum`, draws per
`references/concept-deck.md`, writes the five draw lines into `craft/divergence-record.md`,
and puts the draw, that seed, the lens carry and the archetype in the dispatch. The agent works inside the
draw, returns text, and opens motion skills only for a creative/portfolio or
marketing/campaign archetype. Standing: agent-graded — `pc_agent_tool_fit` fails an agent
body or a reference it reads that tells the agent itself to hash or write, never a dispatch
that leaves the draw out.

## Content depth — kill thinness

Award-grade pages are substantial and specific, not skeletal. The per-archetype budget
(section-count range + copy-volume guidance + a typed-slot specificity rule) lives in
`references/content-depth.md`, with the rule that prices, limits, figures and names come from the
user. It is checked by the craft audit, not enforced here.

## Type direction — derive a SPEC, not an adjective

Design carries the largest single weight (40%) in the only published award rubric, type is a large
part of it, and it is the field a build most often defaults into. This layer derives a typeface SPEC —
strategy, required axes and features, coverage, licence class, KB ceiling, and what the
anti-corpus disqualifies — which the theme brief carries and the audit reads back. It
never names a family: naming answers is a catalog, naming families to diverge from is the
fingerprint's job. The user picks the family from the ones that meet the spec. Eight filters,
hardest-cutting first, in `references/type-strategy.md`. Scales stay `design-tokens`; the static contract
(fluid sizing, `text-wrap`, loading, licence tiers) stays `../motion-tiers/references/type-system.md`.

## Palette direction — mood + don't-repeat, not colour

This skill contributes only the archetype→mood mapping and a don't-repeat-recent-hues
nudge (driven by the fingerprint's recent-hue list). Colour and accent DIRECTION stay in
`design-research` (the briefer); the accent-contrast DERIVATION is owned by `ccm-design:theming-system`.
Generation stays `/ccm-design:theme`. Detail: `references/palette-strategy.md`.

## Anti-sameness — what to diverge from

The `sameness-fingerprint` registry (`references/sameness-fingerprint.md`) is the
source-of-truth of the recurring spine, component vocabulary, and recent hues. Naming
those there is cataloguing what to DIVERGE FROM — the anti-corpus — not a prescription.
The audit fails a build on either of two counts: a divergence record that is empty or
contradicted by what shipped, or the recurring spine end-to-end with ≥3 named vocabulary moves
unbroken and nothing in the record justifying it. An absent record is `not checked`, and the
user's own request for a conventional design is a justification.
**Standing: that whole clause is `agent-graded`** — a reviewing agent counts the spine and
the moves. `gate` covers the slices `divergence.mjs` reads instead: the type families and
the copy register LIVE from the registry, plus the hue band, the repeat window, emoji as
icons, and the utility-layer palette and font. The registry's own section headings say
which is which, row by row.

## MOVES taxonomy — categories, cached + opt-in live

The agent reasons from a taxonomy of MOVE CATEGORIES (hero archetypes, scroll devices,
type treatments, motion signatures) with when-to-use — categories, never enumerated named
moves (that would be the forbidden catalog). Cached by default; an opt-in live per-brief
research pass is run by the main thread through `ultra-deep-research` before the dispatch
(the agent has no tool to run it), its findings passed in. Asked for and unavailable, it is a
question to the user, never a quiet switch to the cache.
Detail: `references/moves-taxonomy.md`.

## Reuse — never duplicate

| Concern | Owned by |
| --- | --- |
| Palette / theme generation, contrast tooling | `/ccm-design:theme`, `shadcn-theming` |
| Token scales (spacing/type/radius/elevation/motion) | `design-tokens` |
| Reference mining → theme brief + build task | `design-research` (this skill feeds it) |
| Colour / accent DIRECTION | `design-research` |
| Accent-contrast derivation | `ccm-design:theming-system` (`accent-system.md`) |
| Live research provenance / licence discipline | `ultra-deep-research` (opt-in) |
| Content-depth + anti-sameness VERIFICATION | `/ccm-design:craft-audit` (craft gate) |

Concept and DIRECTION belong here; values, mining, and generation belong to those.

## References

- `references/offer-contract.md` — deliverable scope, product identity, the offer-spine slots.
- `references/content-source.md` — ingesting copy that already exists: verbatim claims, legal blocks in full, visible `{{lorem}}` for copy still owed, the dated staleness rule.
- `references/redesign-preservation.md` — an existing site's redesign mode, which the user picks, and the values it never changes without asking, recorded in `preserve.json`.
- `references/ambition-tiers.md` — the reach tiers, their token + prose pinning vocabulary,
  the four `maximal` floors, and the ceilings that never move.
- `references/archetypes.md` — the work-type dial-set, classification rule, `general` fallback.
- `references/content-depth.md` — per-archetype section/word anchors + the typed-slot rule.
- `references/sameness-fingerprint.md` — the anti-corpus registry (spine, vocabulary, hues),
  seed + recency window + release-cadence upkeep.
- `references/palette-strategy.md` — archetype→mood + don't-repeat nudge; defers colour to
  design-research.
- `references/type-strategy.md` — the typeface SELECTOR: eight filters deriving a spec,
  the archetype→strategy table, and the never-name-a-family rule.
- `references/moves-taxonomy.md` — MOVE categories + when-to-use; the opt-in live pass and
  what to ask when it cannot run.
- `references/archetype-recipes.md` — each hero shape → its mechanism, the skills that build
  it, and its budget anchor; names no sites.
- `references/voice-contract.md` — the four voice dimensions, the build task's `Voice:` line,
  and which half of it a script grades.

## Anti-patterns

- **Concept dropped** — generating a concept the craft command never threads into the
  briefs; it evaporates and the build defaults.
- **Router carries logic** — inlining a rubric, dial semantics, or anchors into this body
  instead of its reference file; the body must stay a router — logic belongs in the
  reference it points at, whatever the current body budget happens to be.
- **Duplicating generation** — restating palette/token/mining rules here instead of routing
  to their owners.
- **Idea catalog** — enumerating named moves or a template per archetype; ship categories,
  dials, and registries, never a design.
- **Novelty for its own sake** — a concept that diverges but worsens usability; the agent's
  feasibility floor exists to reject it.
- **Concept before contract** — generating a metaphor with no product, audience, price, or
  CTA pinned; the build then sells nothing, however distinctive it looks.
