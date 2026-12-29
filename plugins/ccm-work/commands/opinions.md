---
description: Deliberate the change shape as a blind panel — four parallel opinion-lens personas, one pick + kill-trigger — before implementation.
argument-hint: "[task]"
---

Run the `approach-deliberation` skill on $ARGUMENTS in its BLIND PANEL mechanism
(that skill's `references/blind-panel.md`). If $ARGUMENTS is empty, ask for a
one-paragraph task description first. Do not write implementation code.

1. Explicit invocation BYPASSES the skill's size gate — the user asked, so run
   the round even for smaller or single-file tasks.
2. The double-run guard still applies: if a deliberation already ran for this
   task — the marker names it — name the recorded pick and ask: keep it, or run the
   panel anyway with what is new.
3. The taskmaster defer rule still applies: if a taskmaster pipeline
   (grill/brainstorm/cards) is active on the same task, step back and let it
   finish.
4. Read `${CLAUDE_PLUGIN_ROOT}/skills/approach-deliberation/references/blind-panel.md`
   before the first dispatch (loading the skill does not load it), then run the panel
   exactly as it specifies — the persona roster, the blind-dispatch contract, the
   convergence table, the kill-trigger and the one-round cap are all owned there.
   Do not restate them here: the four persona names appear in several files, and a
   rename that misses one produces a panel with three personas and a typo.
5. Recommend one and let the user pick. Aligned or detail-divergent takes:
   one AskUserQuestion, "Proceed with <pick> (Recommended)" vs the strongest
   alternative, each with what it gains and costs. Structural split (takes disagree on the
   file-level shape): present the competing plans as the options instead. The skill's step 4 proceed
   rule (a hands-off mode typed in this request, no answer) applies unchanged.
