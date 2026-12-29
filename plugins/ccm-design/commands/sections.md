---
description: Decide a crafted page section by section with the user — batched option rounds recorded in a section ledger.
argument-hint: [page-or-scope] [--hands-off]
---

# /ccm-design:sections

Run the guided section-decision loop for the page in `$ARGUMENTS` (if empty, ask
which page or scope is being decided). Apply the `section-decisions` skill from
this plugin and follow it exactly. This command settles sections with the user; it builds nothing.

**Ask first.** Every row of the agenda is the user's: ask with AskUserQuestion, 2–4 options, each with
what it gains and costs, one marked (Recommended) with why. No answer or nobody there: print the agenda
with the open rows and their options, and stop. Only a hands-off mode typed in this request, or
passed on by the command that called this one, decides without them: it takes the recommended option on
each row. Strip the flag from the scope.

Standalone entry point. Inside `/ccm-design:craft` this same loop runs as its
guided step — use this command to decide a page whose concept and tokens already
exist, or to re-decide one section later.

## Steps

1. **Load the contract and the concept.** Read the run's offer contract
   (`${CLAUDE_PLUGIN_ROOT}/skills/creative-direction/references/offer-contract.md` — product, audience,
   primary action, routes, length, mode) and the concept + divergence record. No
   contract yet: settle one with the user first per that reference, or offer
   `/ccm-design:craft`, which does it as step 0. Options that contradict the concept
   are not on the menu.

2. **Derive the agenda.** Turn the contract's spine slots into agenda items in
   spine order, expanded per `content-depth.md`'s archetype anchors, plus an
   order-and-rhythm item when the contract declares `long-scroll`, plus the one
   `concept` slot (the concept's metaphor as a section in its own right — offered
   in Round 1, declining it is a legitimate pick). Never add an item beyond those. Where the archetype's section ceiling sits below the
   spine's slot count, slots COMBINE rather than being dropped — the user says which in Round 1. Show the
   agenda before the first question so the user knows the length of what they are agreeing to.

3. **Consume what is already decided.** A taskmaster spec, a `## Visual contract`
   section, or an existing ledger for this run: fold the user's decisions into the ledger as
   settled rows and ask about what they left open. A spec row marked ASSUMED is open too,
   unless its `Source` starts with `delegated` or `hands-off`.

4. **Run the rounds** per `${CLAUDE_PLUGIN_ROOT}/skills/section-decisions/references/decision-rounds.md`
   — Shape (whole page, one exchange), Treatment (batched 3–4 sections per
   exchange, most consequential first), Signature (at most one) — with the cap and the
   exits that reference sets. A row the user did not answer or hand over stays open. Stage options
   through the surfaces that own staging — `ccm-work:visual-decisions` for the
   consent gate and mockups, the real-component rung of `ccm-work:visual-decisions` for real components, `/ccm-design:theme` when colour is the decision — and degrade
   to written multiple-choice when none is installed.

5. **Write the ledger** per `${CLAUDE_PLUGIN_ROOT}/skills/section-decisions/references/section-ledger.md`
   — one row per agenda item (`slot`, `section`, `choice`, `locks`, `why`,
   `source`), in the run's working area, never in the shipped tree. A hands-off run of this
   command on its own writes `Hands-off: typed` on the line under the ledger's `Run:` stamp, so the
   audit knows who made its `auto` rows.

6. **Thread it.** Inside `/ccm-design:craft`, amend the build task `design-research` wrote —
   adding each row's `Decided` + `Locks` lines — before it reaches `/ccm-design:build`, so the
   picks reach the build rather than sitting in a file. Standalone, with no build task in
   play, report the ledger path plus the `/ccm-design:build` invocation to construct from it.
   Either way, report the count of `user`, `delegated` and `auto` rows, the rows still open, and the
   next command to run.

## Notes

- Decides SECTION treatment, not requirements — a taskmaster spec is consumed,
  never re-interrogated.
- Every staging surface is optional; the agenda, rounds, ledger, and the audit's
  conformance gate work without any of them installed.
- `/ccm-design:craft-audit` checks the built page against the ledger when one exists.
