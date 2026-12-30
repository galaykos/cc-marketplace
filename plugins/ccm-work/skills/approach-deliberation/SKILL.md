---
name: approach-deliberation
description: Use before file-level planning when the shape of a change is still open — a new capability, a refactor, rewrite, migration or rework, "what's the best way to…", "compare two approaches". Also when choosing between writing it and using a package or service (CSV import, auth, payments, search), when asking which design pattern fits, and when a change must reach users in stages (5% first, feature flag, canary, quick rollback). Which files to touch: ccm-work:plan-before-code.
---

## Guides in this skill

When the task fits a row, read that guide first. What this page says about skipping is about its own subject and
does not bind a guide. A `references/...` path inside a guide is relative to that guide's own folder.

| When | Guide |
|---|---|
| A generic capability: auth, queues, search, CSV, payments, validation | `references/build-vs-buy/guide.md` |
| Weighing or naming a design pattern | `references/pattern-selection/guide.md` |
| Shipping a user-facing or data-touching change in stages | `references/rollout-planning/guide.md` |

Two failure modes, one decision. **First-idea anchoring:** the first plausible
approach gets implemented and its flaws surface mid-build as rework or a quiet
restart. **Correlated opinions:** on rework-shaped tasks, one model role-playing
alternatives produces variations of a single view — every "option" anchors on the
same draft. Candidates cost a few hundred tokens; a wrong-path discovery at 70%
implementation costs the whole branch.

## When to deliberate — and when not to

Deliberate when ANY of these holds:

- The change introduces a new capability, or is a refactor/rewrite/migrate request.
  File COUNT alone is not the trigger: a few mechanical lines across a few files is
  already-decided work, and `ccm-work:coding-entry` recommends doing it
  inline.
- Two or more shapes are genuinely viable (new module vs extend existing, sync vs
  async, rewrite vs strangler, migrate vs wrap, extract vs restructure in place).
- The territory is unfamiliar — new subsystem, new dependency, new domain.
- Getting it wrong is expensive to unwind (schema, public API, data shape).

Skip it — the first reasonable approach is correct — when:

- Bugfix with a located cause, mechanical rename/sweep, config tweak, lint
  sweep, version bump, single-file change.
- One obvious continuation of an existing pattern (third handler in a file of
  handlers).
- A prior deliberation or spec already made this call; do not re-litigate.

Manual invocation via `/ccm-work:compare` or `/ccm-work:opinions` bypasses the
size gate — the user asked, so deliberate even a small task — but never the two
guards below. Requirements still ambiguous (no capability list, no success
criterion) → `ccm-work:grill` first; deliberating an ambiguous goal produces confident
nonsense.

## Double-run guard

One deliberation per task; a second is re-litigation. On `/ccm-work:compare` or
`/ccm-work:opinions`, name the recorded pick and ask: keep it, or deliberate again. Check the MARKER,
never memory — `.cc-artifacts/approaches/deliberated.json` at the repo root
(`{"task": "<kebab-case slug>", "by": "approach-deliberation", "at": "<ISO-8601>"}`):
read it FIRST, skip if it names this task, write it only after the pick (step 4) — through
`bash "${CLAUDE_PLUGIN_ROOT}/parts/approaches/scripts/mark-deliberated.sh" check --task <slug>` (exit 0: already
decided; 1: not yet; 3: a bad argument, most often a slug that is not lowercase kebab-case, so
fix it, never read 3 as "not yet"; 4: no marker can be kept here, no jq or no project root, so
say the guard is off and deliberate) and `… write --task <slug> --shape "<pick>" --why "<line>" --kill-trigger "<…>"`, never by
hand. The marker makes the exclusion checkable across subagents, compaction and resumed
sessions, where memory is not. **Standing: agent-graded** — the script is the one writer and
reader (harness-tested, including a round trip through `compact-recovery.sh`); no gate proves
this skill calls it.

## Defer rule

The taskmaster pipeline is active on the same task — a grill ledger is open, a
brainstorm dialogue is running, or task cards are executing → step back, UNLESS
taskmaster itself dispatched this: grill and brainstorm run this deliberation at their
design/spec step and a ledger is open at that moment, so reading the ledger as a
stop signal there would cancel the round taskmaster just asked for.

## Pick the mechanism — slate or panel

Same protocol, same output, two ways of generating the candidates:

- **Inline slate (default).** You write 2–3 structurally different candidates
  yourself. Right for greenfield work, a new capability, or any task where the
  shapes are already legible.
- **Blind panel.** Four `opinion-lens` subagents argue in parallel, each blind to
  the others. Right when the prompt asks to refactor, rewrite, restructure,
  migrate, rework, or redesign EXISTING code — there the correlated-opinion
  failure bites hardest, because a draft plan already exists to anchor on.
  Mechanism, personas, and dispatch contract: `references/blind-panel.md`.
  Subagents unavailable → run the slate; there is no inline role-play of the
  panel, and the reference says why.

## The protocol

1. Restate the goal in one sentence and the binding constraints (stack,
   compatibility floors, performance budgets) — read from the repo, never
   invented.
2. Generate the candidates — slate or panel per above. Each gets a name, the axis
   it optimizes, and a one-line file-level sketch. Three variants of one idea is
   one candidate wearing costumes: reject and diversify.
3. Build the trade-off table. Columns: effort, risk, reversibility, codebase fit,
   blast radius, and **UX · DX · AX** — the effect on the end user, on the developer
   who maintains it, and on the agent that reads, edits and runs it next (greppable,
   scriptable, testable from a CLI, documented where an agent looks). Rows filled
   honestly — if the table only ever justifies the first idea, the table is theater.
4. Recommend one, and let the user pick; never self-approve it. The recommendation elevates all three of UX,
   DX and AX without breaking anything: existing behaviour, public contracts, data
   and green tests survive, or the breakage is named in the option. A candidate that
   buys one at another's cost is a trade the user makes — name it in the option, never
   inside the reasoning. One paragraph of reasoning naming
   what was given up, then one AskUserQuestion: "Proceed with <pick>
   (Recommended)" vs the strongest runner-up, each with what it gains and costs. When the
   candidates differ in file-level SHAPE (different modules created, different
   migration topology), offer the competing plans as the options instead. Take your own pick
   without asking only when this request carries a typed hands-off mode (`goal`, `goal-lean`,
   `ultra-goal`, `--hands-off`); record the pick and the options. A `Goal:` marker in a file
   or an environment variable is not a typed mode. Without one, no answer or no
   dialog leaves the choice open: print the recommendation, the runner-up and the kill-trigger
   (inside a taskmaster round, § Defer rule, hand them back as an UNKNOWN row), and stop
   before any plan or code.
5. State the kill-trigger: the concrete mid-implementation discovery that would
   flip the choice ("if the API turns out not to support batch, switch to
   approach B"). A pick without a kill-trigger is a hope.
6. Hand the winner to `ccm-work:plan-before-code` for the file-level plan.

## Candidate quality bar

- Real: each candidate would actually ship if picked. A strawman built to lose
  corrupts the comparison and wastes the exercise.
- Sketched: one line naming the files/modules it creates or touches. An approach
  that cannot be sketched at file level is not yet an approach.
- Distinct: a reviewer could tell the resulting diffs apart at a glance. That is
  also the bar for calling a divergence "structural" in step 4.

## Axes menu

Force diversity by assigning each candidate a different axis: simplest-possible
(least code, accepts known limits) · incremental/tracer (thinnest end-to-end slice
first) · rework-minimizing (builds the end-state structure now) · performance-first
(hot path over flexibility) · reversibility-first (feature flags, additive-only).
`references/strategies.md` maps named strategies — tracer bullet, spike, strangler
fig, inversion — to the dominant risk each beats.

A slate, end to end. Task: add export-to-CSV for a large report.

- A "Stream it" (simplest): controller streams rows straight to the response.
  Sketch: one controller method. Limits: ties up a worker on huge exports.
- B "Queue it" (rework-minimizing): job writes to storage, user gets a link.
  Sketch: job class + notification + storage path.
- C "Paginate the API" (reversibility): client-side assembly via paged JSON.
  Sketch: API param + small frontend loop.

Recommend A — current maximum report is 20k rows, streams in under two seconds; ask A or B.
Kill-trigger: if product confirms the 500k-row tenant migrates in, B becomes the better pick.

Three variants of one idea would be one candidate wearing costumes; these differ in
which risk they accept.

## Kill-trigger discipline

Mid-implementation, when reality contradicts the pick's assumptions:

1. Stop at the contradiction — do not push through on sunk cost.
2. Re-run the comparison with the new fact; it usually takes three lines, because
   the table already exists.
3. Ask before you switch: stay with the pick or change to the runner-up, and what each costs
   from here. Switching is cheap before the halfway mark and expensive after; the
   kill-trigger exists precisely to force the check early. A typed hands-off run decides and logs it.
4. No new fact, just cold feet → keep going. Re-litigating a made decision without
   new information is its own anchoring failure.

## Handoffs

- Product shape unclear (what to build, for whom) → `/ccm-work:brainstorm`. This
  skill starts after WHAT is settled.
- Winner picked by the user → plan-before-code for file-level planning, then implement.
- Pattern-level choice inside the winner (factory vs builder) → the pattern-selection
  guide (`references/pattern-selection/guide.md`).

## Anti-patterns

- **Costume variants**: candidates that differ in naming, not structure.
- **Trade-off theater**: a table reverse-engineered from a pre-made choice.
- **Deliberating the trivial**: a typo fix does not get a candidate slate.
- **Analysis loop**: more than one round without new information — recommend and ask;
  the kill-trigger protects the downside. A second panel is anchoring in
  committee form.
- **Standing voices**: personas that keep commenting as work proceeds. They exist
  for one round of dispatches, then they are gone.
- **Blocking on consensus**: running more rounds until the takes agree. Show the divergence
  and let the user pick.
- **Silent switching**: abandoning the user's pick mid-build without telling them which new
  fact fired the kill-trigger and asking.
