---
name: erd
description: Use during a grill/brainstorm round only, when the requirement ledger touches persistent data (two-plus entities, a relation change, a schema shape to settle). A mermaid erDiagram approved before any migration exists, bound into the spec's Data Model section.
---

## When the model earns a diagram (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

Fire only when the requirement ledger implies persistent data with structure:
two-plus entities, or any change to a relation between existing ones — a new
foreign key, a cardinality flip, a join table, an ownership move. Below that
threshold — a single flat table, a new column, a config value — stay silent;
prose or a payload table carries the decision fine.

The trigger reads the ledger, not the prompt: "add tags to posts" implies two
entities and a relation, so it fires; "add a bio field to users" does not.

## Consent gate — shared with visual-decisions

`visual-decisions` owns the fidelity consent question; whichever skill reaches the gate
first ASKS it, in that skill's exact wording, and the answer holds all session — reuse it,
never re-ask. erd's only delta: on **No mockups**, present the model as a mermaid code
block in chat plus the approve/amend question — no server, no SVG, no ASCII art.

## Flow

1. **Draft the model from the ledger.** Entities with key attributes only —
   primary keys, foreign keys, and the discriminators that decide row identity
   (status, type, deleted_at). Never every column: the diagram settles shape,
   not storage. Relations carry cardinality (1-1, 1-N, N-M) taken from ledger
   rows. Where the ledger is silent on a cardinality, an optional side, what a
   delete does, or which feature writes an entity, add an UNKNOWN row and ask it
   before drawing: options with what each allows and what changing it later costs.
2. **Check for a structural fork.** Most models have one defensible shape;
   render those as a single ERD. A genuine fork exists when the ledger supports
   two-plus shapes with different implementation costs:
   - normalized vs denormalized
   - join table vs JSON column
   - single-table inheritance vs polymorphic association
   - hard delete vs soft delete
   On a fork, render 2–3 variant ERDs at equal fidelity and ask the pick via
   `AskUserQuestion`: one option per variant letter with what it gains and costs,
   one marked (Recommended) with why. A mix answer gets ONE merged variant and
   one re-ask; still no pick after two passes: ask whether to go on or which
   open point the user hands over.
3. **Approve or amend.** Show the picked model together with its ownership and
   lifecycle lines (§ The spec artifact) and ask: approve as-is, or name the amendment. Amendments re-render and re-ask; loop until an explicit
   approval lands. No approval, no spec section: with nobody to answer, the model's
   row stays UNKNOWN; put the draft and the question in the reply and stop (grill
   § When nobody answers). In Goal mode take the most defensible model, ASSUMED,
   Source `hands-off`.
4. **Write the spec section.** Embed the approved model as `## Data Model` in
   the spec (format below) and record the approval as a CLEAR ledger row with
   the diagram file or chat message as its source.

## Preview rendering

Full-mockups tier: hand-built inline SVG in crow's-foot notation, written to
the shared preview server's reserved `diagram.html` slot in `.cc-artifacts/taskmaster/mockups/`.
Server mechanics are visual-decisions' own, reused as-is:

- Before every pass run `bash "${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/preview.sh"`: it starts the shared
  server when none runs, replaces one older than the plugin's, and prints its URL. The lower rungs and the
  port-busy rule are `../visual-decisions/SKILL.md` § Preview — one live URL for the
  whole session; follow it verbatim rather than a copy here, which is how the rungs
  drifted apart before.
- Write every pass to `diagram.html`, with a 🗂 favicon as an inline SVG data
  URI so it is findable among the sibling preview tabs — the user's open tab
  sees each revision in place. The slot is per-purpose: never overwrite
  `current.html` or the other reserved files.

The SVG may be produced two ways, and the ban is on the RUNTIME include, never
on the tool: compile the approved mermaid `erDiagram` with a local mermaid CLI
(`mmdc -i model.mmd -o model.svg`) and inline the result when that CLI exists —
same author-time rung visual-decisions already sanctions for topology — else
hand-build it. Either way the shipped page holds a rect-and-text SVG and zero
script: no mermaid.js, no external assets, no fetched fonts, nothing animated.
It renders in any tab, needs no network, and never re-parses at view time.

Quick-ASCII tier: box-drawing entities with relation arrows, straight in chat:

```
+------------+       +---------------+       +----------+
|   User     |1     N|   Order       |N     1|  Coupon  |
|------------|-------|---------------|-------|----------|
| id PK      |       | id PK         |       | id PK    |
| email      |       | user_id FK    |       | code     |
+------------+       | status        |       +----------+
                     +---------------+
```

## SVG layout rules

- Left-to-right layers following relation direction: parents and owners on the
  left, children and dependents to the right — a reader scans ownership the
  way the data flows.
- Crow's-foot markers on the edges carry cardinality; label an edge with the
  relation's verb when it disambiguates ("user *places* order").
- Key attributes inside the entity box, PK/FK tagged; discriminators listed,
  everything else omitted.
- Above ~10 entities, split into per-subdomain diagrams — one per bounded
  cluster, rendered as separate passes. Never one mega-diagram: past ten
  entities the edges cross and the picture stops answering questions.

## The spec artifact — Data Model section

The approved model lands in the spec as a `## Data Model` section containing:

- A mermaid `erDiagram` code block — GitHub- and IDE-native, renders in the
  repo, diffs like text. The mermaid block is the durable form; the SVG and
  ASCII previews were throwaway approval aids.
- One line per entity below the block: **ownership** (which feature writes it)
  and **lifecycle** (created / updated / deleted by what), as the user approved
  them with the model.

````
## Data Model

```mermaid
erDiagram
    USER ||--o{ ORDER : places
    ORDER }o--|| COUPON : redeems
```

- USER — owned by auth; created at signup, soft-deleted by the GDPR job.
- ORDER — owned by checkout; created at purchase, never deleted.
````

State it in the spec: this section is a **binding contract**. Standing:
**recorded** — no lint reads `## Data Model` or compares a card against it, so the
contract binds by convention and review, not by a gate. Implementation
task cards that touch persistence must conform to the approved erDiagram; a
deviation discovered mid-card goes back through model re-approval, never into
silent schema drift.

## Defer — what this skill refuses to do

- SQL, DDL, or migration files — the approved model is the deliverable; schema
  code belongs to the ccm-code plugin at implementation time.
- Reverse-engineering an existing schema into a diagram — out of scope; this
  skill draws models that do not exist yet.
- Layout variants, user flows, architecture topology — the visual-decisions
  skill; erd draws entities and relations, nothing else.

## Anti-patterns

- Every-column entity dumps — a 30-attribute box buries the keys that decide
  the shape; the diagram is structure, not a data dictionary.
- mermaid.js (or any external asset) loaded BY the preview — mermaid is the
  spec format and a fine author-time compiler; a runtime include is neither.
- Re-asking fidelity consent when visual-decisions already asked this session.
- One mega-diagram past ~10 entities instead of per-subdomain splits.
- Generating DDL or migrations "since the model is approved" — implementation
  starts after the cards.
- Firing on a single flat table or a column addition — below threshold the
  skill stays silent.
- Rendering variants when no structural fork exists — variant theater spends
  the user's attention on a non-decision.
