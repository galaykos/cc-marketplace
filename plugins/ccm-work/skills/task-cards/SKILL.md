---
name: task-cards
description: Use after a spec exists, or to "break this down into tasks" / "split the spec into cards" — one-sitting single-prompt cards, self-contained for a fresh session with zero context, in a dependency-ordered index with parallel groups.
---

## What a card is

A card is the smallest unit of work that is independently verifiable AND passes the
**fresh-session test**: a new Claude session, given only the card text, can execute
it without this conversation, the spec open in another tab, or tribal knowledge.
If a card needs "as discussed" or "like we said earlier", it fails the test —
inline the discussion's conclusion instead.

## Card template

Role tags inside a `.md` file: the H1 is for humans, the tags name what the author
decided about each sentence, attributes carry the evidence. Standing of every rule:
`references/card-shape.md`.

```markdown
# NN — <imperative title, no "and">

<card id="NN">
<goal>one line tying this card to the spec's goal</goal>

<facts>
<file path="src/billing/invoice.ts" line="88" mode="edit">totals computed inline</file>
<file path="src/billing/__tests__/invoice.test.ts" mode="create"/>
<current>quote what exists today</current>
<target>what exists after this card</target>
<convention>service classes live in `app/Services`</convention>
<reuse path="app/Support/Money.php" symbol="Money::sum">totals already round half-even here</reuse>
</facts>

<must>
<change>exact edits at file level — create X, extract Y into Z, wire A to B</change>
<interface consumer="04" kind="signature">the signature or data shape card 04 reads</interface> <!-- jargon-ok -->
<invariant id="I2">the spec row's Invariant cell, verbatim</invariant>
<contract section="Data Model"/>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<file path="src/billing/discounts.ts" reason="card 05 owns it; the tempting fix is not this card's"/> <!-- jargon-ok -->
<rule reason="card 04 imports this signature">rename or add parameters</rule> <!-- jargon-ok -->
<rule reason="the user decides what this card leaves open">settle a gap, a contradiction or a choice the user would notice: leave that part undone and return it under QUESTIONS, with the options and what each costs</rule>
</must-not>

<proof>
<criterion ref="C3">observable behaviour, binary checkable</criterion>
<verify>npm test -- invoice → all pass, including new test <name></verify>
</proof>

<depends-on>02, 03</depends-on>
<agent>backend</agent>
</card>
```

One `<skill>` per skill, `name="none"` when none; the executing session Reads each
before implementing. Stamp a marketplace skill as `plugin:skill`: a bare name loses to a
same-named project skill (Laravel Boost ships its own `laravel-best-practices`), so workers
read that copy instead; `skills-stamp-lint.sh` warns (never blocks) when a project skill
shadows a bare stamp. `<agent>`: one tag from `references/agent-tags.md`, `generic` when
files span >1 domain. `<contract>` only when the spec has that binding section. Every card carries
the QUESTIONS rule as written: a card pasted into a fresh session has no other place to say it.

## Detail level

The spec's `Detail:` sets what `<change>` prescribes; absent → `exact`: edits, names, values.
`guided` → `<change>` opens `Direction (implementation is yours within must-not):` with the aim
and settled decisions, no edit list; it frees the code's structure, never a choice the user would notice. Files, `<interface>`, `<contract>` and criteria stay exact
at both levels, and each known-bug criterion lands on the card building that kind.

## Sizing rules

- One card = one prompt = one sitting. When in doubt, split.
- Split when: more than ~5 files touched, more than ~300 changed lines expected,
  or the title needs "and". Exception: purely mechanical sweeps (a rename across
  40 files) stay one card while the whole sweep lands green in one commit. When it cannot,
  sequence it: an expand card adds the new form beside the old (`<verify>`: its own test); one card
  per batch (package, directory), each depending on it, moves callers (`<verify>`: their named tests
  plus a zero count of the old form in that batch); a contract card after every batch deletes the
  old form (`<verify>`: a zero count repo-wide plus the named tests). Batches obey the group and milestone
  rules below; recorded: no lint reads ordering intent.
- Every card ends verifiable. "Part 1: types only" is valid ONLY if something checks it
  (compiles, tests pass); an unverifiable first half is one card pretending to be two.
- The split test is one sitting: hold the card against one the same person shipped in a
  single sitting. Anything bigger is split or spiked before it enters the index. No size is
  recorded; task-runner sizes cards itself when it batches.

## Context rules

- Every `<file>` names its `mode`; an edited file names its `line`. The shape lint
  refuses a bare path — the executor trusts the card, not its memory of the repo.
- Quote current behavior rather than describing it from memory.
- Shapes crossing card boundaries go in `<interface>` (`consumer`, `kind`): two cards that each "know" half
  disagree. A spec invariant the card touches is copied as `<invariant id>`; its module's map rows as `<reuse>`.
- A card touching a binding spec section — `## Data Model`, `## Visual contract` —
  carries `<contract section="…"/>` and conforms; deviation needs re-approval.
- Cards implement the spec's chosen approach and respect its kill-trigger; a card that
  silently picks another shape reopens a settled decision.
- A question the spec does not answer while you cut a card goes to the user first (grill
  § Question mechanics) and into the spec, then into the card; never as your pick.
- Repo conventions go in `<convention>` — the fresh session has not read the scout report.
- Every `<must-not>` entry carries a `reason`. "Out of scope" with no why is the line an
  eager implementer argues past.
- `<skill>`: stamp the stack skills relevant to each card from the `/ccm-code:report` inventory
  taken at pipeline step 1 (read manifests when ccm-code is absent). delegation-contracts
  § Skill priming injects a Read-by-path into the dispatch, since a worker whose `tools:` omits `Skill` cannot load one.
- A card that CREATES a unit (module, class, service, boundary) also stamps
  `ccm-work:approach-deliberation (pattern-selection guide)`, so the shape pick is deliberate and reviewable. Not on
  edit-in-place cards — it is a decision aid, not a checklist.

## Acceptance criteria rules

- Criteria describe observable behavior, never the change itself. "Deleting a
  project soft-deletes its tasks" — not "code for soft-delete is added".
- When the spec numbers its criteria (`C1.`), cite each one the card proves: `ref` on the criterion that
  proves it, or a bare `<criterion ref="C4"/>` for a second id the same text proves. No id in the spec →
  no `ref`. A bare cite never stands alone: the worker and the reviewer have no spec open.
- Each criterion is binary: passes or fails, no "works well".
- Prove a limit by lowering it in the test (configure or inject a cap of 3, write 4), never by exceeding a production-sized constant: seeding 100,001 rows to prove a 100,000-row cap ran a workstation out of memory twice.
- `<verify>` is ONE line, an exact command with **teeth**: a named assertion that fails if the
  feature is absent — verify-teeth blocks compile/existence/require-only, `|| true`, bare "suite passes".

## UI cards

- Spec has UI → the FIRST UI card builds the sign-in and seeders its Walk access row settled
  (grill `references/visual-contract.md`); later UI cards depend on it. Already in the repo → no card.
- Each UI card carries one `<walk>` line (surface, 1280/375, state) for the group-close walk:
  `references/card-shape.md`. A `<verify>` of types/lint/grep alone draws a `ui-static-only` WARN; name a component or browser test when the repo has a runner.
  A card needing a browser names its driver as installed (Playwright MCP, a `playwright` dependency), never just "browser".

## Ordering and parallelism

- Topologically order by `<depends-on>`; number cards in that order.
- Mark parallel groups — cards with no mutual dependency that touch disjoint
  files. Within a group, put the riskiest card first so failures surface early.
- Cards coupled through shared work-in-progress state are ordering bugs: merge them or move
  the shared piece into its own earlier card — a prefactor too, whose `<verify>` names the tests
  covering the moved code AND one assertion only the refactor makes true (a zero count at the
  old site, a test importing the new location), never a bare suite run (recorded). (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Milestones for big runs

Past ~10 cards, a flat list hides the shape of the work. Group cards into
milestones — each one independently shippable and verifiable:

- A milestone ends at a state worth having even if work stops there: "landing
  page live without signup", "export works for admins only".
- The index gains a milestone grouping; on a serial run each milestone closes with
  its own review, plus a full-suite verify on a `--per-card` run (under `Verify: range`
  the suite runs once, at the run's close) — milestone boundaries are
  where integration bugs surface.
- Order milestones by risk and value, not by architectural layer: "walking
  skeleton first" beats "all migrations, then all endpoints, then all UI". What gets
  delivered first is the user's choice: propose the list and order with why, and ask
  before writing the cards, unless the spec already settled it.
- Parallel groups stay within a milestone; different-milestone cards never interleave (serial mode).
- Each milestone's index entry is a `### Milestone <id> — <title>` heading with a normalized `Files:` set (`references/milestone-file-sets.md`, for `--tracks`) and a `Cards:` line naming its cards.

## Output layout

```
.cc-artifacts/taskmaster/tasks/YYYY-MM-DD-<slug>/
  00-INDEX.md
  01-extract-invoice-totals.md ...
```

`00-INDEX.md` holds: the spec path, ONE table (card / title / depends-on / agent /
parallel group / status, every status `pending`), and the run note — each card is executed
by pasting it into a fresh session or `claude "$(cat 01-*.md)"`. Its exact form — card ids, the one card table,
marker lines above it, milestone lines, `## Coverage` — is `references/index-grammar.md`: three
plugins parse it, and a line written another way is silently not read. task-runner sets the
status column as cards land; the index is the only file that mutates during execution, bar a mis-specified card or its spec being fixed.

**Upgraded statement — every run, boosted or not.** When the spec header carries the
labeled `**Upgraded statement:**` pair, copy it VERBATIM into a `## Upgraded statement`
section of `00-INDEX.md`: one Markdown blockquote, every line `> `-prefixed, ~8 lines at
most. task-execution reads that section on every run, so an index that omits it hands the
executor nothing where it looks. The `> ` prefix is load-bearing: marker parsing is exact-prefix,
so an unprefixed statement line beginning `Ultra:` or `Goal:` would be read as a tier
declaration. No labeled pair in the spec header (older or hand-written spec) → skip the
section entirely; never derive a statement at card time. Boosted runs stamp `Ultra:`/`Goal:`
markers beside it, and an overseer brief's `Verify: range` line is copied too — `references/index-markers.md`.

When cards are executed by subagents, the dispatch-prompt and return-format
contract is the ccm-work plugin's delegation-contracts skill.

## After the index — verify coverage, then suggest a skill

Once `00-INDEX.md` is written, before the task-runner handoff, in order:

1. **Verify coverage.** Invoke coverage-check: it cross-checks success criteria ↔ cards
   both ways, asks the user about each finding, and writes `## Coverage` into `00-INDEX.md`.
2. **Lint each card.** Every lint below lives in `${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/` — a bare name
   resolves nowhere in the user's project. Per card run `card-shape-lint.sh`,
   `verify-teeth-lint.sh`, `skills-stamp-lint.sh` and `card-paths-lint.sh`, each `--card <file>`; what each
   blocks is a gate row in `references/card-shape.md`.
   A `verify-teeth: <reason>` block → Read `../verify-teeth/SKILL.md` for that reason's fix; it is in no skill listing.
   Plus `card-set-lint.sh --dir <cards dir>` once (cross-card order), and `index-lint.sh --index <cards dir>/00-INDEX.md`
   once (the index grammar).
   Plus `spec-ledger-lint.sh --spec <spec>` once — an unconverged spec (open UNKNOWN, missing/empty ledger, an ASSUMED row nobody handed over) never becomes cards; route holes back to grill.
3. **Boosted run only: card-verify**, the builder check — `../ultra/references/dispatch-tiers.md` § Card-verify.
4. **Suggest a project skill.** The project or user has a `project-skill-suggester` skill (no plugin ships one) → it scans the card set (three+ cards on the same uncaptured repo knowledge → offer a skill); absent → skip silently.
5. **Log the pipeline.** End the index with `## Pipeline`: one line per phase, run or skipped
   (`references/index-grammar.md` § Pipeline), then run `index-lint.sh` once more: it NOTEs a line in
   another form, and on write nothing shows a NOTE. Recorded: nothing else reads the section.

## Anti-patterns

- Cards that only make sense in conversation order; hidden dependencies (card 04 quietly assumes card 02's helper → `<depends-on>`); criteria that restate the diff ("function X exists") instead of behavior. <!-- jargon-ok -->
- A `<must-not>` whose `reason` restates the prohibition: the lint sees a non-empty attribute, a reader an empty one.
- A "misc cleanup" card (leftovers become real cards or non-goals); splitting below verifiability.
- Duplicating the whole spec into every card. Context is what THIS card needs.
- Status inside a card — it lives only in `00-INDEX.md`, so cards stay re-runnable verbatim.
