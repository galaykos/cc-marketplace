# Amending a frozen spec

Read this when a run finds that the spec is wrong: a card was mis-specified because the spec was
(task-runner's `task-execution` § Hard cards). The main session does it, never a worker. One
line per amendment, no report page.

## Whose call it is

An amendment asks nothing, with one exception. It **takes a criterion away or weakens one, or goes
against a decision the user made** (a Decisions row, `## Data Model`, `## Visual contract`): that
is the user's, under the rules that already say so (coverage-check § The resolution gate's
own-question findings; task-cards' "deviation needs re-approval"). Ask before touching the spec.
Hands-off (`Goal: true`) or headless, nobody can agree to it: the spec stays as it is and the card
parks `needs-user`.

## Steps

1. **Correct the spec in place**, in the section that is wrong, so it stops saying the old thing.
2. **Add one dated line** under `## Amendments`, the spec's last section (make it the first time):

   ```markdown
   ## Amendments

   - 2026-12-10: C3 returns 422, not 400; why: the form library sends 422; cards: 03, 05
   - 2026-12-10: C5 dropped; why: the user dropped CSV export; cards: 06
   ```

   `cards:` lists the cards it reaches, or `none`. A second amendment, the same day too, is a new
   line at the end: an earlier line is never edited or merged.
3. **Never renumber a criterion.** A new one takes the next number never used. A dropped one keeps
   its line and id, `C5. dropped 2026-12-10: <its old text>`, so a card that cites it names an id
   that exists (`card-set-lint.sh` FAILs a cited id the spec lacks). Its cards:
   `grep -l 'ref="C5"' <cards dir>/[0-9]*.md`.
4. **Lint the spec again**: `bash "<taskmaster root>/scripts/spec-ledger-lint.sh" --spec <file>` until exit 0.
5. **Check its coverage row again**, that row alone, in the index's `## Coverage`: correct its text,
   and its `Covered by` when the cards changed. A new criterion gets a row, and a card through
   task-cards when none proves it. A dropped one loses its row, or the run's close reports it as
   not delivered; below the table write `Dropped: C5 (2026-12-10).` An index with no
   `## Coverage` gets none now.

A dropped criterion leaves a `done` card `done`, its cite too: taking out what it built is a new
card, only when the user asks for it. A card that proves nothing else and has not run is
`skipped` (`card-status.sh --to skipped --detail "C5 dropped, 2026-12-10"`).

## Standing

| Rule | Standing |
|---|---|
| A line's form, in a spec that has the section | **NOTE**, the exit unchanged: `spec-ledger-lint.sh` `amendment-form`, run by hand (the lint on write drops NOTE lines) |
| A cited id the spec no longer numbers | **gate**: `card-set-lint.sh` `criterion-unknown`. It does not flag a card citing a dropped id, and WARNs `criterion-gap` when none cites it |
| That an amendment was made, is true, and reached its coverage row | **recorded** |
