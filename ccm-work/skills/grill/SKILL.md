---
name: grill
description: Use when a task request is vague, large, or open to multiple interpretations — before any plan, spec, or code: batched clarifying-question rounds against an ambiguity ledger until every requirement is CLEAR or handed over by the user.
---

## The core rule

No plan, no spec, no implementation code while the ambiguity ledger holds an UNKNOWN
row. Interrogation is the deliverable of this phase.

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options, each with
what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list the open questions
and stop. Only a hands-off mode typed in this request decides without them.

Theirs: scope, behaviour, design, copy, data, packages, architecture, cost, deletions, skipped checks. Not
asked: names inside the code, facts the repo answers, mechanical settings (ports, temp paths), anything they
already said for this request.

Standing: "no spec" is a **gate** (`parts/taskmaster/scripts/spec-ledger-lint.sh` blocks an UNKNOWN row).
"No implementation code" is a **gate** unless `cc_clarify_gate` is `off` (default `block`):
`parts/taskmaster/hooks/clarify-gate.sh` blocks project writes until the user has answered a question
about this request or said there is nothing to ask. Round count and question quality are **agent-graded**.

Scale to blast radius: a one-file bugfix earns one or two questions; a feature that crosses module
boundaries earns full rounds. With nothing open, ask the user to confirm your reading. Every other question
must be able to change what gets built; delete one that cannot.

## Step 0 — read the repo before asking

Before asking the user anything, find what the repo already answers. Read the files that answer it yourself;
dispatch `context-scout` with the raw task description only when that would take more than a
handful of reads (a large or unfamiliar codebase). Reading it yourself, gather what later steps
take from the scout's report, in its shapes (`../../agents/context-scout.md`, sections 6 and 7):
reuse candidates (grep the task's nouns and verbs; one `path:line symbol` line each), the visual
surface (`None` for a backend-only task) and, when it is not `None`, the theme-tokens table. Where
a later step names the scout's report or one of its sections, it means these facts. Fold the
facts, yours or its report, into the ledger, then derive an upgraded task statement from the raw
prompt plus those facts per `references/prompt-upgrade.md` — sharpen the objective, name implied constraints, never
reinterpret scope. Boosted runs bind this step differently: `../ultra/references/dispatch-tiers.md`.
Every scout dispatch also carries the brain map's absolute path when one exists
(`.cc-artifacts/brain/INDEX.md`, older projects `brain/INDEX.md`) and any
`brain map is behind HEAD` line this session showed: a subagent never sees SessionStart output.

- "Already answered by code" facts become CLEAR rows with evidence. Never ask the
  user something the codebase answers (a prompt the code contradicts excepted, below).
- "Only the user can answer" entries seed the first question round.
- Hard constraints (versions, configs, CI gates) become CLEAR rows that bound the
  option sets you offer.
- A user statement the code contradicts is CLEAR neither way: one UNKNOWN row quoting
  both — the prompt's words and the file:line — asked in the first question round, never
  resolved silently (recorded: no lint compares prompt and code).
- An overseer brief (`/ccm-work:task <brief>`: a file with `## Acceptance` and a `Verify: range`
  line): an acceptance line ending in `(user)` becomes a CLEAR row, Source `brief`; any other is
  UNKNOWN and asked, as is what the brief leaves open. Its `Verify: range`, `Milestone:` and `Tracks:`
  lines are copied, never asked (`../task-cards/references/index-markers.md`). Agent-graded.
- A brainstorm design doc (`/ccm-work:task <doc>`) pre-answers the rows it settles, Source
  `design doc`: CLEAR when the user approved it. First line `Status: not approved`: each of its
  choices is an UNKNOWN row, asked with the doc's version as one option. Agent-graded.
- Agent tool unavailable (subagent, non-interactive)? Read it yourself even when the repo is
  large, then derive the statement from that — never from the raw words alone.

## The ambiguity ledger

Maintain one table and reprint it, updated, after every round, so the user sees what is settled
and what still blocks:

| # | Item | Current understanding | Status | Source |
|---|------|----------------------|--------|--------|
| 1 | Auth method | Session-based, reuse existing middleware | CLEAR | config/auth.php:14 |
| 2 | Who can delete | Owner only | ASSUMED | delegated, round 2: "you pick who can delete" |
| 3 | Bulk-action UX | ? | UNKNOWN | — |

Statuses: **CLEAR** (user said it, or code proves it, and neither contradicts the other), **ASSUMED** (you filled
it in because the user handed that choice over), **UNKNOWN** (everything else; blocks the spec). An ASSUMED row's
Source starts with `delegated`, quoting the user's words, or with `hands-off`, in a hands-off run they typed;
`spec-ledger-lint.sh` blocks any other (`assumed-undelegated`).
A volunteered starting point — expertise, how settled the thinking is, code familiarity — becomes a ledger
row and sets how you word the questions. Silence settles nothing, an expert's included: the row stays UNKNOWN.

## Persist and resume

After reprinting the ledger each round, also write it — the raw + upgraded statement pair
plus the table — to `.cc-artifacts/taskmaster/ledger-<slug>.md` (`<slug>` a kebab of the task). With no `.gitignore` in that directory, write one holding
`/ledger-*.md` and `/goal-ledger-*.md`: taskmaster ignores only its own ledgers; ignoring the whole folder is the project's call. At grill start, an unfinished
`ledger-*.md` there, or in `.claude/taskmaster/` (older projects), offers Resume / Start fresh; Resume reuses the
stored statement (never re-derived), loads the table, continues from the first
UNKNOWN row — no re-scout (a "lookup pending" row's one lookup excepted), no re-asking
resolved rows. Delete when the spec is written.

## Question dimensions

Walk ten dimensions; skip any the scout or the prompt already settled: outcome,
scope in, scope out, actors, inputs and outputs, constraints, edge cases and failure
behavior, success criteria, integration points, priority and sequencing. Three of
them are not generic — they are the spec sections downstream keys off, so a
dimension left unwalked is a section left empty:

- **Scope out** → the spec's `## Non-goals`; coverage-check refuses to demand cards for them.
- **Success criteria** → the spec's `## Success criteria`; `spec-ledger-lint.sh` blocks a spec
  without that heading, and coverage-check walks criteria ONLY — never Decisions.
- **Constraints** → CLEAR rows that bound every option set you offer, sourced from
  lockfiles and configs, never from memory of what a version supports.

Two more, every run, settled in round 1 (agent-graded; no lint sees the walk):

- **Known bugs** → name the kinds the task builds (a signup page: form, state-swapping action,
  network call), read them in `${CLAUDE_PLUGIN_ROOT}/agents/spec-adversary.md` § Known-bug
  catalog, and make each bug that can happen here an UNKNOWN row. One with several sensible behaviours gets
  its own question; the "handle it or not" ones may share `multiSelect` questions, one option per bug with its
  cost, and the question says that an unticked bug goes to Non-goals. Each one handled becomes a success criterion.
- **Detail level** → always one question: *Guided* (cards fix goal, rules, interfaces, criteria;
  the worker picks the implementation) or *Exact* (cards prescribe edits and values). Recommend
  Exact for money, auth, stored data, migrations, public contracts, else Guided. The spec header records `Detail: guided|exact` (`spec-ledger-lint.sh`: a bad value is a **gate**, a missing line a WARN).

A site, landing page, app, dashboard, screens or design system to build or redesign adds a
creative round before any technical pick: audience and buyer; the one message the first
screen must land; 2-3 references liked, one disliked; the art medium (3D renders, screenshots,
photos, illustration) and the tools installed for it; voice; what done and marketable mean;
look first or plumbing first. Agent-graded; `parts/taskmaster/hooks/intake.sh` sends back an all-technical
first batch once (gate).

## Question mechanics

- Batch through `AskUserQuestion`: up to 4 questions per round, each single-topic.
  A question whose answer depends on another question still open in this round
  belongs to a LATER round — ask the unblocked frontier, then what it unlocks
  (agent-graded).
  Multiple-choice beats open-ended. Each option says what it gains and what it costs; the
  one you recommend comes first, labeled "(Recommended)" with the reason. Use `multiSelect`
  when choices are not mutually exclusive.
- Open round 1 by listing every open row, so the user sees how much is left, and ask whether the upgraded
  statement is right. Each row gets its own answer: never offer one option that accepts several.
- Offer concrete options, never "flexible/it depends" filler: even a wrong one draws a correction.
- A code fact found missing mid-round is a lookup, not a question: brief `context-scout`
  with that one question (plus Step 0's map path and staleness line) in the background and
  read its answer from the report, hold
  back only the rows that wait on it, and keep asking the others. A fact outside the code
  (an installed version, a service's state), or no Agent tool → read it inline before the
  next round. A row whose lookup was cut off reads "lookup pending" in its Source, and
  Resume re-dispatches it (recorded: the Source names what the lookup read).
- Words still ambiguous: offer 2–3 concrete input → output examples ("user submits X, sees Y /
  sees Z — which?") and ask which is correct.
- Visual decisions — switch to the `visual-decisions` skill from this plugin when
  the user must pick between options that look or flow differently (layout variants,
  component placement, user flows, architecture topology, data shapes); not for
  text-native tradeoffs, even on UI tasks. Use Step 0's visual surface
  as the prior. The skill asks its own fidelity consent on first use —
  never build a mockup before that gate; on a "no mockups" answer, present the
  choice as plain multiple-choice instead. A colour decision with no mockup is
  `/ccm-design:theme`. Options render on the local preview server, never through the built-in Artifact
  tool, which skips both skills.
- Data models — switch to the `erd` skill when the ledger touches persistent data (two-plus
  entities, any relation change); the approved model lands in the spec's Data Model section.
- UI behind sign-in or data → a **Walk access** row (agent sign-in, seeded states); a
  composite widget, drag or live region → an **Interaction contract**. Both:
  `references/visual-contract.md`, no staged pick needed.
- "You decide" / "whatever you think" about a row hands over that row and no other: ASSUMED, Source
  `delegated` with their words. Show what you filled in when you reprint the ledger.
- "Not mine to answer" and a named third party holds it (another team, a vendor,
  legal): follow `references/questionnaire.md`. It writes them a questionnaire, then asks the user whether
  to wait for the answer (the row stays UNKNOWN) or go on with a named default (ASSUMED, `delegated`).
- Converge, don't loop: 2–4 rounds scaled to blast radius, broad then narrow. After the fourth, or
  the first round that closes no new UNKNOWN, show the open rows and ask: another round, or which rows
  the user hands over or puts out of scope. A row they do not name stays UNKNOWN. (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Big tasks: slice before grilling

When the task is a whole experience or crosses several subsystems (an
onboarding funnel, a multi-view feature), one flat ledger explodes by round 2:

- Round 1 becomes decomposition: propose the slices (screens, flows, capabilities) and confirm the list first.
- The ledger gains a Slice column after `#` (Source stays last: the lint reads the last cell); grill slice by
  slice in priority order — depth-first beats breadth-first.
- Cross-slice contracts (data one screen collects that another consumes) get
  their own ledger rows — they are the rows a per-slice view would miss.
- Multi-screen slices: after their visual decisions land, run
  experience-walkthrough — accepted picks become a clickable demo, walked before the spec freezes.

## Stopping and handoff

Stop when every row is CLEAR, or ASSUMED because the user handed it over. "Enough" ends the rounds, not
the open rows: show those and ask which they hand over or put out of scope. One left open holds the spec. Then:

1. Settle the implementation approach when the requirements admit two or more
   structurally different implementations (new module vs extend, sync vs async, rewrite vs
   strangler) and the task is not mechanical. Follow
   `ccm-work:approach-deliberation`: its inline slate by default, its blind panel
   (`references/blind-panel.md`) only for rework of existing code. It asks the user for the
   pick; never approve it yourself. WRITE its marker after, through its `mark-deliberated.sh write`, never by
   hand: unwritten, the double-run guard is unarmed and `/ccm-work:opinions` re-litigates
   the settled pick. Skip mechanical or single-approach tasks,
   or when an upstream brainstorm design already recorded the approach.
2. Write the spec to `.cc-artifacts/taskmaster/specs/YYYY-MM-DD-<slug>.md`: raw + upgraded statement pair,
   goal, decisions (CLEAR rows with sources), accepted assumptions, approach with rejected
   alternatives and kill-trigger, non-goals, success criteria numbered `C1.`, `C2.` … (the ids cards cite; never
   renumber one once cards exist; a spec a run finds wrong: `references/amendments.md`), `## Shared state & invariants` and `## Module map`
   (the plan check's, `references/contracts.md`), and the converged ledger as `## Ambiguity ledger (final)`; run `"${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/spec-ledger-lint.sh" --spec <file>`
   until exit 0. Every behavior-bearing CLEAR or ASSUMED row must ALSO
   appear as a success criterion: coverage-check walks criteria only, so a decision left in
   Decisions alone vanishes from every card on a clean pass (agent-graded). Staged visual/creative picks → follow
   `references/visual-contract.md` to bind them as `## Visual contract`.
3. Red-team the spec — run the `spec-redteam` skill to attack the frozen spec for holes; the user
   resolves each before cards, and on a trivial spec says whether to skip it.
4. Invoke the `task-cards` skill from this plugin to split the spec into single-prompt task cards.

Write the spec even when the ledger is short: it is what makes each task card self-contained.

## When nobody answers

No `AskUserQuestion` (subagent, non-interactive), a closed dialog, or one that ran into its idle timeout
(`askUserQuestionTimeout`; the result says the user may be away): only what was selected is an answer, every
other row stays UNKNOWN. Write the ledger, put the open questions with their options in the reply (a subagent
returns them), and stop: no spec, no cards. Only a typed hands-off mode goes on: there an open row
becomes ASSUMED, Source `hands-off`, by `../ultra/SKILL.md` § Goal mode (agent-graded).

## Anti-patterns

- Double-barreled questions ("should it paginate and cache?") — one topic each.
- Generic template questions detached from this task or this repo.
- Accepting a vague answer on a scope-critical row: respond with 2–3 concrete
  options or examples instead of repeating the question louder.
- Filling a row in because the user was slow, vague, away or tired of questions.
- Padding rounds to look thorough: measure an interrogation by the code it changed or prevented.
