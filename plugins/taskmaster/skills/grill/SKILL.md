---
name: grill
description: Use when a task request is vague, large, or open to multiple interpretations — before any plan, spec, or code: batched clarifying-question rounds against an ambiguity ledger until every requirement is CLEAR or explicitly ASSUMED.
---

## The core rule

No plan, no spec, no implementation code while the ambiguity ledger holds an UNKNOWN
row or an unconfirmed ASSUMED row. Interrogation is the deliverable of this phase.
The cheapest bug is the one killed as a wrong assumption before a line existed.

**Standing is split and that sentence hides it:** "no spec" is a **gate**
(`scripts/spec-ledger-lint.sh` blocks an UNKNOWN row); "no implementation code" is
**unenforceable** by default (`hooks/clarify-gate.sh` ships off, opt-in via
`CC_CLARIFY_GATE=block`); round count and question quality are **agent-graded**.

Scale to blast radius: a one-file bugfix earns zero to two questions; a feature that
crosses module boundaries earns full rounds. Every question must be able to change
what gets built — if any answer leads to the same code, delete the question.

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
  user something the codebase answers (a prompt the code contradicts excepted, below)
  — it burns trust and attention.
- "Only the user can answer" entries seed the first question round.
- Hard constraints (versions, configs, CI gates) become CLEAR rows that bound the
  option sets you offer.
- A user statement the code contradicts is CLEAR neither way: one UNKNOWN row quoting
  both — the prompt's words and the file:line — asked in the first question round, never
  resolved silently. With no user to ask (headless, Goal, at the cap) it becomes ASSUMED
  naming the side taken and both quotes (recorded: no lint compares prompt and code).
- An overseer brief (`/taskmaster:task <brief>`: a file with `## Acceptance` and a `Verify: range`
  line) relays the user's own statements: each acceptance line becomes a CLEAR row, Source
  `brief`; ask only about what the brief leaves open. Its `Verify: range`, `Milestone:` and
  `Tracks:` lines are copied, never asked (`../task-cards/references/index-markers.md`). Agent-graded.
- A brainstorm design doc (`/taskmaster:task <doc>`) pre-answers the rows it settles, Source
  `design doc`: CLEAR, or ASSUMED when its first line is `Status: not approved` (a headless
  brainstorm nobody reviewed), so they reach the assumption list for a veto. Agent-graded.
- Agent tool unavailable (subagent, non-interactive)? Read it yourself even when the repo is
  large, then derive the statement from that — never from the raw words alone. Only fresh eyes are lost.

## The ambiguity ledger

Maintain one table for the whole interrogation and reprint it, updated, after every
round so the user always sees what is settled and what still blocks:

| # | Item | Current understanding | Status | Source |
|---|------|----------------------|--------|--------|
| 1 | Auth method | Session-based, reuse existing middleware | CLEAR | config/auth.php:14 |
| 2 | Who can delete | Assumed: owner only | ASSUMED | default, round 2 |
| 3 | Bulk-action UX | ? | UNKNOWN | — |

Statuses: **CLEAR** (user said it, or code proves it, and neither contradicts the other), **ASSUMED** (a default was
chosen and named, awaiting confirmation), **UNKNOWN** (blocks implementation).
A volunteered starting point — expertise, how settled the thinking is, code
familiarity — becomes a ledger row; calibrate: an expert's silence is a
decision, a newcomer's silence is a gap.

## Persist and resume

After reprinting the ledger each round, also write it — the raw + upgraded statement pair
plus the table — to `.cc-artifacts/taskmaster/ledger-<slug>.md` (`<slug>` a kebab of the task), so
an interrupted interrogation is not lost. With no `.gitignore` in that directory, write one holding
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
  catalog, and make each bug that can happen here a row with a recommended default, riding
  round 1's Accept-all list. Each becomes a success criterion.
- **Detail level** → always one question: *Guided* (cards fix goal, rules, interfaces, criteria;
  the worker picks the implementation) or *Exact* (cards prescribe edits and values). Recommend
  Exact for money, auth, stored data, migrations, public contracts, else Guided; no user → that
  rule, ASSUMED. The spec header records `Detail: guided|exact` (`spec-ledger-lint.sh`: a bad value is a **gate**, a missing line a WARN).

A site, landing page, app, dashboard, screens or design system to build or redesign adds a
creative round before any technical pick: audience and buyer; the one message the first
screen must land; 2-3 references liked, one disliked; the art medium (3D renders, screenshots,
photos, illustration) and the tools installed for it; voice; what done and marketable mean;
look first or plumbing first. Agent-graded; `hooks/intake.sh` sends back an all-technical
first batch once (gate).

## Question mechanics

- Batch through `AskUserQuestion`: up to 4 questions per round, each single-topic.
  A question whose answer depends on another question still open in this round
  belongs to a LATER round — ask the unblocked frontier, then what it unlocks
  (agent-graded; the ledger lint cannot see round order).
  Multiple-choice beats open-ended — options are answers the user only has to
  recognize, not compose. Put your recommended option first, labeled
  "(Recommended)", and use `multiSelect` when choices are not mutually exclusive.
- Open round 1 by listing every open row with its recommended default, then one question:
  *Accept all recommended* / *Walk through them*. Accept makes each defaulted row CLEAR
  (source: user, accepted default); ask only the rows with no defensible default.
- Offer concrete options, never "flexible/it depends" filler. Wrong-but-concrete
  options provoke corrections; vague options provoke shrugs.
- A code fact found missing mid-round is a lookup, not a question: brief `context-scout`
  with that one question (plus Step 0's map path and staleness line) in the background and
  read its answer from the report, hold
  back only the rows that wait on it, and keep asking the others. A fact outside the code
  (an installed version, a service's state), or no Agent tool → read it inline before the
  next round. A row whose lookup was cut off reads "lookup pending" in its Source, and
  Resume re-dispatches it (recorded: the Source names what the lookup read).
- Example-driven disambiguation: when words stay ambiguous, offer 2–3 concrete input →
  output examples ("user submits X, sees Y / sees Z — which?") and ask which is correct.
- Visual decisions — switch to the `visual-decisions` skill from this plugin when
  the user must pick between options that look or flow differently (layout variants,
  component placement, user flows, architecture topology, data shapes); not for
  text-native tradeoffs, even on UI tasks. Use Step 0's visual surface
  as the prior. The skill asks its own fidelity consent on first use —
  never build a mockup before that gate; on a "no mockups" answer, present the
  choice as plain multiple-choice instead. Colour on the user's own content is explored on a layout or creative pass's Palette switcher; the picked palette seeds
  `/ui-ux:theme`, which still decides and writes the theme and stays the command for a colour decision with no mockup. Either way the options render on the local preview server —
  never stand one up with the built-in Artifact tool, which skips both skills.
- Data models — switch to the `erd` skill when the ledger touches persistent data (two-plus
  entities, any relation change); the approved model lands in the spec's Data Model section.
- UI behind sign-in or data → a **Walk access** row (agent sign-in, seeded states); a
  composite widget, drag or live region → an **Interaction contract**. Both:
  `references/visual-contract.md`, no staged pick needed.
- "You decide" / "whatever you think": convert the row to ASSUMED with your named
  default and move on — but never silently. The user approves the assumption list
  at the end even if they delegated every call.
- "Not mine to answer" and a named third party holds it (another team, a vendor,
  legal): ask for the recipient and what the answers must settle, write the
  questionnaire per `references/questionnaire.md`, and convert the row to ASSUMED with
  a named default whose Source is that file. The spec's Accepted assumptions lists it
  as `awaiting <recipient> — <file>`. When the answers return: update that one row in
  the spec's `## Ambiguity ledger (final)`, edit the spec in place, re-run
  `spec-ledger-lint.sh`, and re-cut the cards the row reaches. With no user (headless,
  Goal, at the cap) no file is written; the default names the third party who holds
  the answer (recorded: the lint accepts the ASSUMED row and never opens the file).
- Converge, don't loop: 2–4 rounds scaled to blast radius, broad then narrow. At the
  cap, or the first round that closes no new UNKNOWN, stop asking — convert remaining
  UNKNOWNs to ASSUMED with named defaults and route to Stopping (assumption list for veto). (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Big tasks: slice before grilling

When the task is a whole experience or crosses several subsystems (an
onboarding funnel, a multi-view feature), one flat ledger explodes by round 2:

- Round 1 becomes decomposition: propose the slices (screens, flows, capabilities) and confirm the list first.
- The ledger gains a Slice column; grill slice by slice in priority order — depth-first beats breadth-first.
- Cross-slice contracts (data one screen collects that another consumes) get
  their own ledger rows — they are the rows a per-slice view would miss.
- Multi-screen slices: after their visual decisions land, run
  experience-walkthrough — accepted picks become a clickable demo, walked before the spec freezes.

## Stopping and handoff

Stop when every row is CLEAR, or ASSUMED with the user having seen and accepted the
assumption list, or the user says "enough". Then:

1. Decide the implementation approach when the settled requirements admit two or more
   structurally different implementations (new module vs extend, sync vs async, rewrite vs
   strangler) and the task is not mechanical. approaches plugin installed → follow
   `approaches:approach-deliberation`: its inline slate by default, its blind panel
   (`references/blind-panel.md`) only for rework of existing code. It owns the mechanism
   choice and the proceed rule (surface the pick for approval; never self-approve it). WRITE its marker after, through its `mark-deliberated.sh write`, never by
   hand: unwritten, the double-run guard is unarmed and `/approaches:opinions` re-litigates
   the settled pick. Absent → 2–3 inline and pick. Skip mechanical or single-approach tasks,
   or when an upstream brainstorm design already recorded the approach.
2. Write the spec to `.cc-artifacts/taskmaster/specs/YYYY-MM-DD-<slug>.md`: raw + upgraded statement pair,
   goal, decisions (CLEAR rows with sources), accepted assumptions, approach with rejected
   alternatives and kill-trigger, non-goals, success criteria numbered `C1.`, `C2.` … (the ids cards cite; never
   renumber one once cards exist; a spec a run finds wrong: `references/amendments.md`), `## Shared state & invariants` and `## Module map`
   (the plan check's, `references/contracts.md`), and the converged ledger as `## Ambiguity ledger (final)`; run `"${CLAUDE_PLUGIN_ROOT}/scripts/spec-ledger-lint.sh" --spec <file>` (blocks
   UNKNOWN/missing/empty ledger, a sourceless CLEAR row, a spec with no success criteria)
   until exit 0. Every behavior-bearing CLEAR row must ALSO
   appear as a success criterion: coverage-check walks criteria only, so a decision left in
   Decisions alone vanishes from every card on a clean pass (agent-graded). Staged visual/creative picks → follow
   `references/visual-contract.md` to bind them as `## Visual contract`.
3. Red-team the spec when its blast radius warrants — run the `spec-redteam` skill to
   attack the frozen spec for holes and resolve each before cards; trivial specs skip.
4. Invoke the `task-cards` skill from this plugin to split the spec into single-prompt task cards.

Do not skip the written spec even when the ledger is short — the spec is what makes
each task card self-contained later.

## Headless fallback

No `AskUserQuestion` (subagent, non-interactive): mark each open row ASSUMED with a named
default, proceed, and print the numbered assumption list prominently for a later veto.
A dialog closed by its idle timeout (`askUserQuestionTimeout`; the result says the user may be away) answered only what was selected: every other question in it is ASSUMED, Source `timeout`, never CLEAR (agent-graded).

## Anti-patterns

- Double-barreled questions ("should it paginate and cache?") — one topic each.
- Generic template questions detached from this task or this repo.
- Accepting a vague answer on a scope-critical row: respond with 2–3 concrete
  options or examples instead of repeating the question louder.
- Padding rounds to look thorough: measure an interrogation by the code it changed or prevented.
