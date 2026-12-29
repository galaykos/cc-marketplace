# Orchestration recipes

Two engines, same discipline. Pick by depth; both end in the same cited report.

## Standard — portable parallel-Agent fan-out

Runs anywhere, no opt-in. One round of shards, one refutation pass.

1. **Decompose** the question into 4–8 facets. Write them down.
2. **Fan out** — spawn one `researcher` (`subagent_type: ccm-work:researcher`) per facet in a *single* message (parallel
   tool calls) so they run concurrently. Each prompt is self-contained: the facet, the
   parent question for context, and any domain constraints (region, timeframe,
   language). The `researcher` agent file already carries the accuracy rules and the
   return shape below — do not re-paste them.
3. **Collect** the claim lists. Merge into one ledger keyed by claim; note which facet
   and which sources back each.
4. **Corroborate** — mark every load-bearing claim `confirmed` only if ≥2 independent
   Tier-1/2 sources support it and they do not trace to one origin.
5. **Refute** — spawn `verifier` agents (`subagent_type: ccm-work:verifier`, parallel) over the load-bearing claims. Drop
   or downgrade what a refuter breaks, once its `REASON` holds against the quote (SKILL step 4).
6. **Synthesize** the report and write the file.

### researcher return shape (bound by `agents/researcher.md`; shown for the merge step)

```
FACET: <the sub-question>
CLAIMS:
- claim: <one atomic fact>
  quote: "<verbatim sentence from the source>"
  url: <page actually fetched>
  date: <publication date or "undated">
  tier: <1|2|3|4>
UNVERIFIED: <leads that could not be confirmed, and what was missing>
NOT_FOUND: <what was searched for with no result>
QUESTIONS: <choices the facet left open, with options, or "none">
```

## Ultra — Workflow loop-until-dry

Use when the trigger is `ultra-deep-research`, `--ultra` is passed, or the user picked it when
asked — and the Workflow tool is available. If it is not, say so and ask: the
standard path with 2–3 extra gap rounds, or stop.

Shape the script as a **pipeline** (no barrier between facets) so a facet can be in
refutation while another is still searching:

```
pipeline(
  facets,
  facet   => agent(researcherPrompt(facet), {schema: CLAIMS, phase: 'Search',
                                             agentType: 'ccm-work:researcher'}),
  claims  => parallel(rankByDependence(claims.loadBearing).slice(0, 8).map(c => () =>
               parallel([1, 2, 3].map(() => () =>                 // 3-vote refuter panel per load-bearing claim
                 agent(refutePrompt(c), {schema: VERDICT, phase: 'Refute',
                                         agentType: 'ccm-work:verifier'})))
                 .then(votes => ({...c, verdict: reduceRefutePanel(votes)})))),
)

// agentType is NOT optional here. Step 2 above says "spawn one `researcher`" and step 5
// "spawn `verifier` agents" — on the Agent path that resolves to this plugin's shipped
// agents and their contracts (source tiers, verbatim-quote rule, refute-by-default,
// never-fabricate-a-URL). A Workflow `agent()` call WITHOUT agentType spawns the generic
// workflow subagent instead: the prompt still arrives, the agent's own system prompt does
// not, and the run reads as if the panel ran. The two paths must dispatch the same agent.

// slice(0, 8) x 3 votes = the 24-dispatch/round cap (see Cost discipline). Never a silent
// truncation: log() the deferred count and carry those claims as `unconfirmed` in the report.

// reduceRefutePanel — three VERDICT objects in, one outcome out; every split is defined.
// Votes are the verifier's structured returns, so tally on v.VERDICT. The reducer is the
// enforcement point for BOTH halves of the verifier's confirmed-gate: a 'confirmed' vote
// counts only with FETCH evidence (verbatim quote + retrieval timestamp) AND a named
// CORROBORATION source. 'contested' is reserved for actual disagreement — weak or
// unreadable evidence lands 'unconfirmed', never as a fabricated contradiction.
function reduceRefutePanel(votes) {
  const n = t => votes.filter(v => v.VERDICT === t).length
  const evidenced = votes.filter(v => v.VERDICT === 'confirmed'
    && v.FETCH && v.FETCH.includes('retrieved')
    && v.CORROBORATION && !/^(none|n\/?a|no)\b/i.test(v.CORROBORATION)).length
  if (n('refuted') >= 2)                       return 'refuted'      // majority-refute kills the claim
  if (evidenced >= 2 && n('refuted') === 0
      && n('contested') === 0)                 return 'confirmed'    // ≥2 fully-evidenced confirms, zero dissent
  if (n('refuted') > 0 || n('contested') > 0)  return 'contested'    // a real disagreement signal exists
  return 'unconfirmed'                                               // weak / unverifiable — not a contradiction
}
```

Then loop-until-dry: a completeness-critic `agent` inspects the merged ledger for thin
facets / unconfirmed claims / stale dates and returns the next round's facets. Repeat
until two consecutive rounds add nothing, **capped at 3 rounds**, or `budget.remaining()`
is low — the cap is the enforceable ceiling, the other two are quality/advisory. The refute
stage above already fans each load-bearing claim to a 3-vote panel and folds the votes
through `reduceRefutePanel`: majority-refute kills the claim; a confirm-majority counts
only votes carrying BOTH fetch evidence and a named corroboration source; splits with a
genuine disagreement signal land contested; weak or unreadable-evidence splits (including
an all-unverifiable panel) land `unconfirmed` — unreadable is not disagreement.

Barrier only where a stage genuinely needs *all* prior results — deduping the ledger
before the final synthesis, or early-exit when a round finds zero claims. Everything
else stays in the pipeline.

## Cost discipline

Fan-out width tracks the depth the user picked: a quick factual scan is 3–4 shards and one refuter; a
contested market/technical audit is 6–8 shards and the full 3-vote panel. The
single-refuter shortcut is a quick-scan/standard-depth allowance only — an ultra-depth
load-bearing claim always runs the 3-vote panel above, never one refuter. Do not run
panel theater on trivia, and do not single-pass a decision that matters. Say, in the
report, how wide you actually went — silent narrow coverage reads as thoroughness it
isn't.

**A spent search budget is not a refutation.** WebSearch has a per-session budget, and a
wide fan-out can spend it before the refute stage ends. A verifier that reports it could
not search could not find a second source or hunt counter-evidence. Carry its claim as
`unconfirmed` (or the panel's reduced verdict, whichever is weaker), and say in the
report's Confidence & coverage which votes ran without search. Do not start a gap round
that needs search on a spent budget; name the gaps instead.

**The refute stage is capped at 24 verifier dispatches per round** — claims × votes, so
24 single-refuter claims at standard depth or 8 claims × 3 votes at ultra. Facets are
bounded 4–8 and rounds at 3, but nothing bounded the load-bearing claim count, which left
`3 × C` open on an unbounded `C`. When more claims qualify than the cap allows, rank by how
much the report's answer leans on each, verify down the ranking until the cap is reached,
and **name the deferred count in the report** — an unverified claim carried as `unconfirmed`
is honest, one silently skipped is not.
