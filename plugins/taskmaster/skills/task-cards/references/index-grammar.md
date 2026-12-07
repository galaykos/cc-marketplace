# `00-INDEX.md` grammar

Read this when writing or editing a card set's `00-INDEX.md`. taskmaster writes the index;
task-runner, candor and overseer read it. Every reader parses only the form below, so a line
written another way is not read at all, and nothing says so at run time.

## Layout, top to bottom

1. **Header**: every line above the first table. The title, the spec path, the
   `## Upgraded statement` section (task-cards `SKILL.md` "Output layout") and the markers.
2. **The card table**: the first table in the file.
3. **Milestones**, when the set has them: a heading per milestone with its `Files:` and
   `Cards:` lines.
4. **`## Coverage`**, which coverage-check writes.

## The card table

- Its header row names a `Card` column (or `#`) and a `Status` column. Case, spaces,
  backticks and `*` around a header are ignored. The other columns (title, depends-on,
  agent, parallel group) are for people; no script reads them.
- One row per card, each line opening with `|`. The table ends at the first line that does
  not. A card id is digits only, of any width: `1`, `01` and `100` are cards, and `01`
  is card `1`. Ids are unique.
- One card table per index. With milestones, every card still goes in this table and each
  milestone names its cards on its `Cards:` line: task-runner reads no second table.

## The status cell

It opens with one word of task-runner's status vocabulary, the `STATUSES` line of
`task-runner/scripts/card-status.sh` (the list lives there, not here). The word is followed
by nothing, a space, `(` or `:`, and free text may follow: `done (a1b2c3d) — note`.
taskmaster writes `pending`; after that only `card-status.sh` writes the cell. What each
word counts as (open, closed, done) is task-runner's to say, in its task-execution skill.

## Markers

A marker is a header line written exactly as below, from its first character. Readers take
markers only from the header: a marker below the first table, indented, bulleted, quoted
with `> ` or in another letter case is not read. A header line that opens with `Ultra:`,
`Goal:`, `Verify:`, `Milestone:` or `Tracks:` in any case is taken as a marker, so prose
starting that way is quoted with `> `.

| Marker | Exact form | Written by | Read by |
|---|---|---|---|
| boost | `Ultra: true (model=auto, effort=xhigh)` | task-cards under `ULTRA-TASK` or `ULTRA-GOAL` | candor clause 4, overseer `program.sh`, task-runner (prose) |
| hands-off | `Goal: true (model=auto, effort=xhigh) — …` or `Goal: true (boost=off) — …` | task-cards in Goal mode | candor, overseer, task-runner (prose) |
| range | `Verify: range` | task-cards, copied from a brief or the spec header; task-runner `/task-runner:run` after its review-mode question | candor clause 4, task-runner (prose) |
| overseer milestone | `Milestone: <id>`, one token | task-cards, copied from an overseer brief or the spec header | overseer `program.sh` dispatch check, overseer resume |
| tracks | `Tracks: true` | task-cards, copied from an overseer brief or the spec header | taskmaster's handoff (`commands/task.md` step 9) |

A run is boosted when an `Ultra: true` or `Goal: true` marker does not hold `boost=off`.
When each marker is written: `index-markers.md`.

## Milestones

- Heading `### Milestone <id> — <title>` (any level from `##`), `<id>` one token. This id
  names a slice of the card set. The overseer milestone the whole set serves is the
  `Milestone:` marker, a different thing.
- Under the heading, each from its first character: `Files: <path>, <dir>/` (the
  normalized set, `milestone-file-sets.md`) and `Cards: <id>, <id>`. Both are required:
  without `Files:` `--tracks` runs the milestone serially, and without `Cards:`
  task-runner's `plan-overlap.sh` cannot order it against the others.
- With milestones, each card row is on exactly one `Cards:` line.

## `## Coverage`

The heading is exactly `## Coverage`. Its table has a `Success criterion` column and a
`Covered by` column. coverage-check writes it (`coverage-check/SKILL.md`); task-runner's
`coverage-close.sh` reads it at close.

## What checks it

| Rule | Standing |
|---|---|
| Every rule above, on a written index | **gate on write**: `scripts/index-lint.sh` on each Write or Edit of `00-INDEX.md` (`hooks/lint-on-write.sh`), and in task-cards' lint step. Its header lists what it misses: a marker-like line below the table whose value differs (`Verify: npm test`), a table inside a code fence |
| The readers read one index alike | **gate** in CI: `scripts/__tests__/index-grammar.test.sh` feeds one fixture to the lint and to every reader script |
| The lint's status words equal `card-status.sh`'s | **gate**: the same harness |
| A marker belongs there (copied, never decided at card time) | **agent-graded** |
| An index written through Bash, or edited during its own run | not linted on write: the hook sees Write and Edit only, and stands down while the run owns the index |
