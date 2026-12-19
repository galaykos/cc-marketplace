# The blind panel — four personas, one round

Read this when the deliberation runs as a BLIND PANEL rather than an inline
candidate slate. The SKILL body decides which; this file is the mechanism.

**Do not convene it when only sequencing is open** — the shape is settled and the
question left is the order of its steps (one jump or stepwise, which module first).
Write 2-3 orderings inline instead. Four lenses on an ordering converged 4 of 4 in
a real session and bought nothing but an extra approval round. Standing:
agent-graded.

## The personas — fixed, non-configurable

Four voices, always the same four — two push for more work (Purist, Quality), two
restrain it (Pragmatist, Skeptic). No adding, swapping, or renaming per task:
each round covers the same four blind spots.

- **Standards Purist** — argues the idiomatic, ecosystem-convention approach:
  framework defaults, community patterns, boring technology. Treats every
  deviation from industry norms as a cost that must be justified, not a style
  preference.
- **Quality-over-Speed** — argues the durable approach: tests first, the deeper
  refactor over the patch, paying down adjacent debt while the files are open.
  Accepts slower delivery as the explicit price.
- **Pragmatist-Minimalist** — argues the smallest reversible change that solves
  the stated problem: fewest files, least new abstraction, ship and iterate.
  Treats every added layer or "while we're here" as cost that must earn its
  place. The counterweight to Quality-over-Speed — banks speed-to-signal and easy
  rollback, not durability.
- **Skeptic-Investigator** — questions the premise itself: is the rewrite needed,
  is the old code actually broken, what claims are unverified? Lists the unknowns
  and proposes a spike or investigation when the evidence for any plan is thin.

## Blind-dispatch contract

Spawn the `opinion-lens` agent (`subagent_type: approaches:opinion-lens`) four times in parallel — one persona brief per
dispatch, all four in a single message so they run concurrently and blind to one
another, so no shared prior survives the blind. Each dispatch carries EXACTLY
three things:

1. The task description, verbatim from the user.
2. The repo path.
3. That persona's brief — and only that persona's.

Never include: a sibling's take, a main-thread draft plan, or the other persona
names. A dispatch that hints at what the others might say — or at what the main
thread already prefers — has broken the blind and bought three copies of one
opinion at triple the price.

Each take returns in a fixed shape:

- **`approach:`** — at most 5 lines, with a one-line file-level sketch.
- **`top risk:`** — the one thing most likely to sink this approach.
- **`would change my mind if:`** — the evidence that would flip this take.

No dissent field. A blind agent cannot dissent from takes it never saw;
disagreement is computed at synthesis, never reported by a persona.

When the task-runner plugin is installed, phrase the dispatches per its
delegation-contracts skill's "Prompt contract" and "Compressed returns" sections
only — its evidence rules have a writing agent run verify commands, which a lens
cannot; otherwise the contract above suffices.

## Synthesis — inline, main thread

1. Build the convergence table, one row per persona:

   | Persona | Approach | Top risk | Verdict |
   |---------|----------|----------|---------|

   Verdict is one of: aligned / detail divergence / structural divergence /
   **ungrounded** — the lens's result reports zero tool uses, or its `approach:`
   names no file it read. An ungrounded take argued from the prompt alone: it
   does not count toward convergence, so four aligned takes with one ungrounded
   are three-way agreement, and four ungrounded ones are no evidence at all.
   Standing: agent-graded; nothing counts the tool calls but the reader.
   Blind dispatch removes anchoring, not shared errors. Four lenses on one model family
   share training data and blind spots, so "4 of 4 aligned" is not four independent
   confirmations. In one preprint (NLI tasks), nine judges from seven families carried
   about two votes' worth of information (Kohli 2026, https://arxiv.org/abs/2605.29800).
   Errors correlate across providers, more so for stronger models (Kim et al., ICML 2025,
   https://arxiv.org/abs/2506.07962). Weigh by grounding, not count. A lens that cites a
   repo fact the others missed outweighs a 3–1 majority. Report alignment as a count of
   grounded takes, never as consensus. Standing: agent-graded.
2. Synthesize ONE pick — what was taken from whom, what was given up. Same output
   shape as the inline slate, so downstream handling is identical, and the same
   step-4 bar: it elevates UX, DX and AX without breaking anything. With
   plan-before-code (code-architecture) installed the pick honors its scope lock —
   debt arguments never widen the change.
3. Then the body's proceed rule and kill-trigger apply unchanged. A **structural
   split** — plans differing in file-level shape, different modules created,
   different migration topology — is surfaced as competing options rather than
   resolved by the synthesizer.

One round is a hard cap — no re-dispatch, no tie-breaker agents, no rebuttal pass.

## No inline fallback — the rule that makes this a mechanism and not a style

If subagents are unavailable, **skip the panel entirely and run the inline slate
instead**. Role-playing the quartet in the main thread reintroduces exactly the
correlated-opinion failure the panel exists to kill: one model in four hats is one
opinion, bought four times.
