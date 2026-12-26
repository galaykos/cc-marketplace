---
name: section-decisions
description: Use when a craft build should be decided section by section with the user instead of generated in one shot — staged treatments per spine slot, picks recorded in the section ledger the build and audit read.
---

## What this decides

A `one-shot` craft build asks about the contract, the concept and the plan, but
not about each section, so a misread section shows only in the finished page. This skill
inserts the checkpoint: the user picks each section's TREATMENT before it is
built. It settles, with the user:

- the **agenda** — which sections come up for decision, and in what order → below
- the **round structure** and its batching → `references/decision-rounds.md`
- what a valid **option set** is (and is not) → below
- the **section ledger** the picks land in → `references/section-ledger.md`

It does NOT author mockups, run preview servers, generate palettes, or invent a
catalogue of section designs. Those belong to the surfaces in Reuse, and to the
concept the user already picked at the concept fork.

**Ask first.** Every treatment is the user's pick: ask with AskUserQuestion, 2–4 options, each with
what it gains and costs, one marked (Recommended) with why. No answer or nobody there: print the open
agenda with its options and stop. Only a hands-off mode typed in this request, or passed on by the
command that called this one, decides without them.

## The agenda is derived, never invented

The offer contract (`../creative-direction/references/offer-contract.md`) already
enumerates what a page owes: plain-language what, audience, problem, how-it-works,
price, proof, objection, primary CTA. That IS the agenda — one decision per spine
slot, in spine order, so a section can never be decided that the contract did not
ask for and no slot can be quietly skipped.

Two adjustments, both contract-driven: `content-depth.md` sets how many sections
the archetype owes, so a slot may resolve into more than one section; and on a
`long-scroll` build the agenda gains an ORDER-AND-RHYTHM decision, because
sequence and section-shape variety are where long pages fail (Part 5).

**Plus exactly one non-conversion slot: the CONCEPT SECTION.** `slot: concept`, offered in
Round 1 like any other, carrying the concept's central metaphor as a section in its own
right — a manifesto, a specimen wall, an archive, a colophon, one full-bleed statement.
An agenda derived purely from the offer contract makes every page a conversion funnel,
because no memorable section answers a sales slot. This one slot admits such a section
without reintroducing sprawl:
the ledger already admits `order-and-rhythm` and `signature` as non-spine values. A build
that ships no concept section is not a finding — declining it is a legitimate pick — but it
must have been OFFERED, and the ledger records which way it went.

Inventing agenda items BEYOND that — a decision for a section neither the contract nor the
concept slot asks for — is the sprawl this rule exists to stop.

## Rounds, not an interrogation

Eight slots asked one at a time is an exhausting flow that gets abandoned halfway,
which is worse than one-shot: the user ends up owning half the page. Decisions are
therefore BATCHED into rounds — structure settled across the page before any
single section's treatment — with a point after six exchanges where the user says
whether to go on or which open rows to hand over. A row nobody handed over stays
open. The round shapes, the batching rule, that checkpoint, and what happens with
no staging surface live in `references/decision-rounds.md`.

## Options must be structurally different

Two or three options per decision: the question dialog holds at most four options beside the
user's own free-text answer, and each one must be a page a reader could tell apart in words.
They must differ in STRUCTURE — what the section is, how it argues — not in decoration. Three shades of the same stacked
block is a fake choice that costs the user a decision and returns nothing.

Each option carries: a one-line description of the shape, the one-line tradeoff,
and what the pick LOCKS downstream (a component, an instrument, a data need).
Options are reasoned from the MOVE CATEGORIES in
`../creative-direction/references/moves-taxonomy.md` and constrained by the
concept's metaphor, voice, and signature interaction — an option that contradicts
the concept is not on the menu. Never ship a named-design catalogue; generate
against the brief.

## Staging — reuse, never re-teach

This skill decides WHAT to ask. How an option is drawn belongs to surfaces that
already own it, in fidelity order:

| Need | Owned by |
| --- | --- |
| Consent gate, fidelity ladder, ASCII + shell HTML mockups | `ccm-work:visual-decisions` |
| Each option as an artboard on one local board, text editable, the pick read back | `/ccm-design:design`, one board per decision (`references/decision-rounds.md` § Staging on a design-kit board) |
| Real project components on a live server | the real-component rung of `ccm-work:visual-decisions` |
| Colour or theme IS the decision | `/ccm-design:theme` |
| Validating the ASSEMBLED page after the picks | `ccm-work:experience-walkthrough` |

Every one is optional. When none is installed, decisions degrade to plain
multiple-choice questions with written option descriptions — the agenda, the
rounds, and the ledger all still work. Do not re-implement a mockup pipeline
here.

## The section ledger

Picks are worthless if the build does not read them. Each decision appends to a
section ledger — slot, chosen option, what it locks, and the one-line why — which
`design-research`'s build task carries into `/ccm-design:build`, and which the craft
audit reads to check the built page against what was actually chosen. Schema,
location, and the conformance rule: `references/section-ledger.md`.

A ledger written and never threaded is the same failure as a concept generated
and dropped.

## Boundary against taskmaster

Standing: recorded — taskmaster clarifies REQUIREMENTS; this decides SECTION TREATMENT
for a scope the offer contract already pinned. When a taskmaster spec or a `## Visual
contract` section exists, CONSUME it: treat the user's decisions in it as settled and ask
only about what it left open or marked ASSUMED. An ASSUMED row whose `Source` starts with
`delegated` or `hands-off` is settled too.

## Reuse — never duplicate

| Concern | Owned by |
| --- | --- |
| Which sections a page owes | `creative-direction` (`offer-contract.md`) |
| How many sections, how deep | `creative-direction` (`content-depth.md`) |
| The concept the options must honor | `creative-direction` + the creative-director agent |
| MOVE categories the options are reasoned from | `creative-direction` (`moves-taxonomy.md`) |
| Drawing an option | `ccm-work:visual-decisions` (shell, or its real-component rung), or a `/ccm-design:design` board |
| Building the picked section | `/ccm-design:build` |
| Checking the built page against the ledger | `/ccm-design:craft-audit` |

## References

- `references/decision-rounds.md` — round shapes, batching rule, the checkpoint after six exchanges,
  handing rows over, runs with nobody there, and staging a round on a design-kit board.
- `references/section-ledger.md` — ledger schema, where it lives, how the build
  task carries it, and the audit's conformance rule.

## Anti-patterns

- **Invented agenda** — decisions for sections the offer contract never asked
  for; the agenda is derived from the spine, not brainstormed.
- **Fake options** — two or three variants of one structure, so the user spends
  a decision and the page gains nothing.
- **One-at-a-time interrogation** — eight ungrouped questions; batch into rounds.
- **Tired means yes** — taking a cap, a silence or a short answer as leave to decide the rows still
  open.
- **Re-teaching mockups** — authoring an HTML/ASCII pipeline here instead of
  routing to the surfaces that own it.
- **Ledger dropped** — picks recorded, then a build that ignores them.
- **Second taskmaster** — re-interrogating requirements a spec already settled.
