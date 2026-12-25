# `00-INDEX.md` grammar

Read this when writing or editing a card set's `00-INDEX.md`. taskmaster writes the index;
the run scripts, ccm-guard and overseer read it. Every reader parses only the form below, so a line
written another way is not read at all, and nothing says so at run time.

## Layout, top to bottom

1. **Header**: every line above the first table. The title, the spec path, the
   `## Upgraded statement` section (task-cards `SKILL.md` "Output layout") and the markers.
2. **The card table**: the first table in the file.
3. **Milestones**, when the set has them: a heading per milestone with its `Files:` and
   `Cards:` lines, and during a `--tracks` run its `Status:` line.
4. **`## Coverage`**, which coverage-check writes.
5. **`## Pipeline`**, optional, last.

## The card table

- Its header row names a `Card` column (or `#`) and a `Status` column. Case, spaces,
  backticks and `*` around a header are ignored. The other columns (title, depends-on,
  agent, parallel group) are for people; no script reads their text.
- No cell of the card table or of `## Coverage` holds a `|`, in backticks or escaped `\|` included: every
  reader splits a row at each `|`, so a `|` in a title moves the `Status` column one cell right. The lint
  FAILs a `\|` (`pipe-escape`) and a row with more cells than its header (`cell-count`); a bare `|` in a
  row that also lacks a cell passes, its count being even.
- One row per card, each line opening with `|`. The table ends at the first line that does
  not. A card id is digits only, of any width: `1`, `01` and `100` are cards, and `01`
  is card `1`. Ids are unique.
- One card table per index. With milestones, every card still goes in this table and each
  milestone names its cards on its `Cards:` line: task-runner reads no second table.
- Below the card table, no table but `## Coverage` has a row whose first cell is a bare number,
  and no indented row opens with one: a card row there, headerless or indented, is read by no one.
  Number such rows another way (`W1`).

## The status cell

It opens with one word of ccm-work's status vocabulary, the `STATUSES` line of
`ccm-work/parts/task-runner/scripts/card-status.sh` (the list lives there, not here). The word is followed
by nothing, a space, `(` or `:`, and free text may follow: `done (a1b2c3d) — note`.
taskmaster writes `pending`; after that only `card-status.sh` writes the cell. What each
word counts as (open, closed, done) is ccm-work's to say, in its task-execution skill.
No other word is a status: `complete`, `merged`, `✅` or a track state is not done.
`coverage-close.sh` and `park-check.sh` name such a cell with its card and exit 1.

## Markers

A marker is a header line written exactly as below, from its first character, once. Readers
take markers only from the header: a marker below the first table, indented, bulleted, in
bold, without its colon, quoted with `> ` or in another letter case is not read. The lint
FAILs a header line opening with `Ultra:`, `Goal:`, `Verify:`, `Milestone:` or `Tracks:`
in any case, indented, bulleted or in bold, or with `ultra true`, `goal true`, `tracks true`
or `verify range` alone, that is not the exact form; prose starting that way is quoted with `> `.

| Marker | Exact form | Written by | Read by |
|---|---|---|---|
| boost | `Ultra: true (model=auto, effort=xhigh)` | task-cards under `ULTRA-TASK` or `ULTRA-GOAL` | ccm-guard clause 4, overseer `program.sh`, task-runner (prose) |
| hands-off | `Goal: true (model=auto, effort=xhigh) — …` or `Goal: true (boost=off) — …` | task-cards in Goal mode | ccm-guard, overseer, task-runner (prose) |
| range | `Verify: range` | task-cards, copied from a brief or the spec header; `/ccm-work:run` before the first card of any serial run (not `--tracks`) started without `--per-card` or `--crew`, without asking | ccm-guard clause 4, task-runner (prose) |
| overseer milestone | `Milestone: <id>`, one token | task-cards, copied from an overseer brief or the spec header | overseer `program.sh` dispatch check, overseer resume |
| tracks | `Tracks: true` | task-cards, copied from an overseer brief or the spec header | ccm-work's handoff (`commands/task.md` step 9) |

A run is boosted when an `Ultra: true` or `Goal: true` marker does not hold `boost=off`.
task-cards writes the tier `model=auto, effort=xhigh`; a tier set by hand, `(model=haiku)` or
`(model=<m>, effort=<e>)` (ccm-work's role-floors lever), is read too. A parenthesis of
another shape right after `true`, or `boost=off` on `Ultra:`, is malformed; text after the tier is a
note every reader ignores. An `Ultra:` line beside
`Goal: true (boost=off)` conflicts: goal-lean writes none, and every reader takes it as a boost. When each marker is written: `index-markers.md`.

## Milestones

- Heading `### Milestone <id> — <title>` (any level from `##`), `<id>` one token. This id
  names a slice of the card set. The overseer milestone the whole set serves is the
  `Milestone:` marker, a different thing. Every reader takes any `##` heading holding
  `milestone ` (or `Milestone `) as a milestone, so `## Plan by milestone (overview)` is one, and the
  lint FAILs it (`milestone-heading`).
- Under the heading, each from its first character: `Files: <path>, <dir>/` (the
  normalized set, `milestone-file-sets.md`) and `Cards: <id>, <id>`. Both are required:
  without `Files:` `--tracks` runs the milestone serially, and without `Cards:`
  ccm-work's `plan-overlap.sh` cannot order it against the others.
- With milestones, each card row is on exactly one `Cards:` line. When a card is split, its
  children go on a `Cards:` line as they are appended: the parent's milestone's by convention
  (recorded); on some line (park-check.sh, at close).
- Optional, under the heading from its first character: `Status: <state>`, written only by
  ccm-work's `--tracks` orchestrator, which owns the states (its track-orchestration
  `SKILL.md`): `queued`, `running(worktree)`, `merged (a1b2c3d)`,
  `parked (evidence: conflict in src/a.ts)`, one line per milestone. A track state never goes
  in a card's `Status` cell. The lint checks the line's form; no reader script reads it.

## `## Coverage`

The heading is exactly `## Coverage`. Its table has a `Success criterion` column and a
`Covered by` column. coverage-check writes it (`coverage-check/SKILL.md`); ccm-work's
`coverage-close.sh` reads it at close. A row may open with the spec's id for its criterion
(`C3. The export works`): coverage-close then also counts the cards whose `<proof>` cites
`<criterion ref="C3"/>`, beside those its `Covered by` cell names.

## `## Pipeline`

What each phase before execution did, written last by task-cards, so a phase that did not run
shows. One line per phase, in this order, `ran` or `skipped`, then what came of it or why not.
`scout` is grill's Step 0 whoever read the repo: the main thread's read logs `ran` too.

```markdown
## Pipeline

- scout: ran — 9 CLEAR rows from the code
- questions: ran — 2 rounds, 7 questions, 1 ASSUMED
- red-team: skipped — one-file change
- coverage: ran — 1 GAP fixed, none accepted
- lints: ran — 4 cards, 0 FAIL
```

A phase an earlier session may have run and this one did not see is `skipped — not in this session`.
A later coverage-check or lint run edits its own line. An index without the section is as good.

## What checks it

| Rule | Standing |
|---|---|
| Every rule above but `## Pipeline`'s, on a written index | **gate on write**: `parts/taskmaster/scripts/index-lint.sh` on each Write or Edit of `00-INDEX.md` (`parts/taskmaster/hooks/lint-on-write.sh`), and in task-cards' lint step. What it does not catch is the `Misses:` line of its header |
| The readers read one index alike | **gate** in the marketplace repository's CI: one fixture goes to the lint and to every reader script |
| The lint's status words equal `card-status.sh`'s | **gate**: the same harness |
| A split child on some `Cards:` line; a status outside the vocabulary | **gate where run**: `park-check.sh` and `coverage-close.sh` at close, which a run's own edits reach. The parent's milestone is **recorded** |
| `## Pipeline`'s form | **NOTE**, the exit unchanged: `index-lint.sh` run by hand (the lint on write drops NOTE lines). No script reads the section, or whether a line is true |
| A marker belongs there (copied, never decided at card time) | **agent-graded** |
| An index written through Bash, or edited during its own run | not linted on write: the hook sees Write and Edit only, and stands down while the run owns the index |
