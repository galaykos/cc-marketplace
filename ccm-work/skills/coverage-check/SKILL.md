---
name: coverage-check
description: Use after task-cards splits a spec into cards. Verifies every spec success criterion has a card and no card proves what the spec never asked. Holds the execution handoff until findings resolve (agent-graded; no script enforces it).
---

## Where this sits

Standing: the INVOCATION is `recorded` — nothing schedules or observes it (the card-lint
observer reads the four per-card linters' records, never this skill's); the resolution hold
below is `agent-graded`. Runs at the tail of `task-cards`, once `00-INDEX.md` and the
cards are written, before the execution handoff. It checks task-cards' own output,
documents against documents, in the main thread; `work-verification` and `task-runner`
check delivered code later.

## What it checks

One correspondence: the spec's `## Success criteria` against every card's
`<proof>` criteria (`<criterion>` elements; `**Acceptance criteria:**` on a legacy card). The relationship is many-to-many — one criterion may
take several cards to satisfy, one card may serve several criteria. Match by
meaning, never by string equality: a criterion is covered when at least one
card's acceptance criteria would, if met, make that criterion true.

One half is mechanical when the spec numbers its criteria (`C1.`) and cards cite them
(`<criterion ref="C1"/>`): `card-set-lint.sh` FAILs a cited id the spec does not number and WARNs
on a numbered criterion no card cites (`criterion-gap`). Meaning stays yours: a cite is the
author's claim, so a cited criterion can be a GAP and an uncited one covered. A cite you overrule is a
**WRONG CITE**, a finding like the others: left on the card, `coverage-close.sh` counts it as delivering.

A second correspondence, when the spec has a `## Visual contract` section: each
binding visual/creative entry against the card(s) that build that surface. A
staged decision with no conforming card is a GAP; a card that alters a named
surface against the contract is drift. Keep it distinct from the criteria check —
a decision is not a success criterion.

**A spec amended mid-run** gets only its amended rows checked again: follow `../grill/references/amendments.md`.

## The two directions, and drift

Walk the correspondence both ways — one direction misses half the failures:

- **Forward — coverage.** For each success criterion, find the card(s) whose criteria
  satisfy it. None → a **GAP**: scope the spec promised that the cards silently dropped.
  Named only in a card's `<must>` or prose, never in its `<criterion>`/`<verify>` → a
  **PLACEMENT**, not a GAP: the card does the work and nothing proves it.
- **Reverse — traceability.** For each card, find the criteria it serves. None → an
  **ORPHAN**: work the spec never asked for.
- **Drift.** A card whose criteria assert behavior traceable to no spec criterion and no
  spec decision is scope creep — flag it with the orphans. (Setup for a criterion the card
  does not itself prove is not drift; ask which criterion it serves first.)

## The coverage matrix

The result is presented in the main thread and persisted into `00-INDEX.md` as a
`## Coverage` section so it travels with the run. A markdown table, then the
exceptions:

```
## Coverage

| Success criterion            | Covered by | Status  |
| ---------------------------- | ---------- | ------- |
| C1. Editing .sql nudges once | 03, 06     | covered |
| C2. Absent plugin → no nudge | 03         | covered |
| C3. Session index primes …   | —          | GAP     |

Orphans / drift: 07 (adds a metrics endpoint — no criterion or decision).
Accepted gaps: none.
Recommended: C3 → Add a card (none touches the index) · 07 → Drop the card (nothing asks for it).
```

No HTML, no separate file — the index is the single run view. A row opens with the spec's id for
its criterion, when it has one: ccm-work's `coverage-close.sh` then also counts the cards that
cite it. The section goes above `## Pipeline` when the index has one.

## Build the matrix

Build it in the main thread; dispatch no subagent. Read the documents themselves, cold
and end to end, before matching anything: the spec's `## Success criteria` (and
`## Visual contract` when present), then every card file in the cards directory, whole.
Match against what those files say, never against the conversation, the ledger, a
summary or your memory of writing the cards: the author knows what a card was meant to
prove, and the card that does not say it is what this check exists to catch. Walk both
directions, write the `## Coverage` block, then add the `Recommended:` line (a
resolution and a why per finding) and resolve every finding. Standing: `recorded` —
nothing checks which files were read.

## The resolution gate

Standing: **agent-graded — no script enforces this**; the hold is judged in-thread.
Do not proceed to the handoff while any finding is unresolved.

**Ask first.** What happens to each finding is the user's choice: you recommend, they pick, and no card or
spec line changes before that. Only a hands-off mode typed in this request decides without them.

Present the matrix with its `Recommended:` line, each pick one of these options:

- **PLACEMENT or WRONG CITE** → *Correct the card*: move the behaviour into its `<criterion>` and extend its
  `<verify>` to detect it (a limit: lowered in the test, task-cards § Acceptance criteria rules), or take the
  cite off / *Leave it*: recorded in `## Coverage` as unproven. When no command the card can run would detect
  the behaviour, it is a GAP.
- **GAP** → *Add a card* (hand the authoring to the task-cards skill — never
  write the card here) / *Fold into an existing card* (name it) / *Reclassify the
  criterion as a non-goal* (move it to the spec's non-goals) / *Accept as a known
  gap* (record it in the `## Coverage` section with a reason).
- **ORPHAN or DRIFT** → *Tie the card to a criterion* (name it) / *Add the missing
  criterion to the spec* (the card was right, the spec was thin) / *Drop the card*.
- **Staged-decision GAP or drift** (`## Visual contract`) → *Add or point a card*
  at the surface / *Defer the surface* (move it to non-goals, re-approval) /
  *Accept as covered elsewhere* (record it in `## Coverage`).

Ask with AskUserQuestion, four questions a batch, until each finding has an answer:

- **Own question** for each GAP, ORPHAN, DRIFT and staged-decision finding: its options, each with what it
  gains and costs, the recommended first, marked (Recommended) with why. An added card names its files and size.
- **Card corrections** (PLACEMENT, WRONG CITE) share `multiSelect` questions, one option per correction; the
  question says that an unpicked one is left as it is. A lone correction gets its own question.
- **Starting the run is a separate question**, asked after the card lints by `/ccm-work:task`'s handoff.
- **Nobody answers** (headless, a closed dialog): write the matrix with `Open:` in place of
  `Recommended:`, put the questions with their options in the reply, and hold the handoff.
- **Goal mode**: take each recommendation and name each on one `Taken without the user:` line below the
  matrix, beside its goal-ledger entry.

Loop until every finding is resolved or explicitly accepted by the user: re-check only the edited cards, at
most twice (zero findings ends it sooner). One still open after the second goes to the user as its own
question; unanswered, it holds the handoff. Then write the final
`## Coverage` section — including accepted gaps and their reasons — and continue.

## Clean pass

When both directions map with no finding, say so in one line, write
the clean `## Coverage` matrix into `00-INDEX.md`, and go on to the handoff, which asks before running.

## Anti-patterns

- **Authoring cards here.** "Add a card" hands off to task-cards; splitting is its judgment.
- **String-matching criteria.** A criterion and the line that satisfies it rarely share words.
- **Proceeding on an unresolved gap,** or resolving one without the user.
- **Flagging a non-goal as a gap.** `## Non-goals` are not criteria.
- **Re-litigating a gap the user accepted.** Recorded with a reason, it is settled for the run.
- **Matching from memory.** The cards as you wrote them, or a summary of them, instead of the files.
