# Extreme Boost at execution time

Read this when `00-INDEX.md` carries an `Ultra: true` or `Goal: true` marker, or the user typed a
hands-off word; any other run skips it. A `Goal: true (boost=off)` marker (ccm-work's `goal-lean`) is a standard
run plus the autonomy paragraph below: read ONLY § Who turns it on and the "hands-off" sentences.

## Who turns it on

A run is hands-off, so that Claude decides and logs, only when the user asked for it in the request being
worked on: `--hands-off` typed with `/ccm-work:run`; `goal`, `goal-lean` or `ultra-goal` typed for the
`/ccm-work:task` run that wrote these cards and handed them over in this conversation; or a program the user
started or resumed with `--hands-off` in this conversation, or whose relay typed that flag. A `Goal:` marker in an
index does not do it alone, and neither does a run with nobody there. For a marker nobody asked for in this run,
ask once, in the start round: "This index is marked hands-off. Run it that way?"

- **"Ask me as you go (Recommended)"**: every choice comes to you; the run waits when only you can go on.
- **"Hands-off"**: it runs to the end without you; you read afterwards, in the goal ledger, what was picked.

The answer settles autonomy alone. An `Ultra:` line, or a `Goal:` line without `boost=off`, that nobody asked for in
this run is its own question in the same round, because the boost costs more:

- **"Normal tier (Recommended)"**: workers on the session model; the checks of the review mode the user picks run
  either way.
- **"Keep the boost"**: opus or higher for workers and reviewers, and the full red-team panel; billed on top.

On "Normal tier", before you register the run, take the `Ultra:` line out of the index and write a boosted `Goal:`
line as `Goal: true (boost=off)`: this page and ccm-guard's clause 4 go by those lines, not by the answer. A word the
user typed in this conversation, or a rigour they picked for the milestone, already answers it. No answer to
either question: no card starts (`run-start.md` § Ask first).

## The rules

**Extreme Boost:** when `00-INDEX.md` carries an `Ultra: true` or `Goal: true` marker, dispatch the reviewer, delegated worker, and **code-redteam** panel agents with the
resolved `model:` override — excluding `opinion-lens` — so the boost reaches execution even in a fresh session; code-redteam never reads the index itself, so pass it the
resolved `(model, effort)`. A batch carries no tier override of its own — it dispatches like any other card (`references/routing.md` § Batch dispatch). Read BOTH markers:
tier from `Ultra:` when present, ELSE from `Goal:` (a lone `Goal:` still escalates workers — goal implies the boost — UNLESS the `Goal:` line carries `boost=off`: then no
marker sets a tier, workers inherit the session model, the code-redteam panel does not run (a range run's one teeth round at close still does), and the announcement of a hands-off run is `▷ Standard run (hands-off) — workers inherit the session
model (<model>) · effort: <effort> · boost: off`). A trailing
`(model=…, effort=…)` sets the tier — `model=auto` resolves HERE, to the executing session's model or opus, whichever is higher (haiku<sonnet<opus<fable); a malformed one
falls to the marker's legacy default (`Ultra:`→opus/xhigh, `Goal:`→opus/xhigh). Announce the tier once at run start, boosted or not: `⚡ Ultra run — workers
model=<marker-model>→<resolved>, effort=<effort>` / `▷ Standard run — workers inherit the session model (<model>) · effort: <effort>` (standard `<effort>` =
`$CLAUDE_EFFORT` when the harness exposes it — `echo ${CLAUDE_EFFORT:-inherit}` — else the literal `inherit`). Marker `effort` applies on the `Workflow` path, and on
the Agent tool only when it lists an `effort` parameter. Delegated stack implementers also get delegation-contracts § Skill priming (resolve+inject `Read <abs-path>` per `<skill>` element).
Under the marker, ALSO run the **code-redteam** pass (its skill) over the produced diff — at each serial milestone boundary and once before completion (in `--tracks`:
once on the merged branch) — routing confirmed findings to reopen the targeted card under a fresh budget. **In a hands-off run** (§ Who turns it on): take the
recommended option of each question and log it in the goal ledger (none yet: `parts/taskmaster/scripts/goal-ledger-check.sh --init --slug <slug>` makes it).
The run plan is shown, then execution goes on without waiting; post-run "Retry parked" is bounded to at most ONE auto-retry, and only on forward progress (a task
moved parked→done), else surface the parked list and stop. Halt-with-evidence, the park of a card whose correction takes a criterion away or goes against a user decision, the full-suite completion gate (`run-close.md`'s pair: the suite and the
behavioral-gate), and a paid external call's cost confirmation (always asked) are unchanged and never suppressed.

## Why it lives here and not in the `ultra` skill

`ccm-work:ultra` owns the boost CONTRACT — what a boosted run promises. This
file is the execution-side binding: which dispatches carry the resolved tier, what
a malformed marker falls back to, and what a hands-off run may decide. Two different
questions, and the runner must answer the second without loading the first.
