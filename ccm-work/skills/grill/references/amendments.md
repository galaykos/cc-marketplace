# Amending a frozen spec

Read this when a run finds that the spec is wrong: a card was mis-specified because the spec was
(ccm-work's `task-execution` § Hard cards). The main session does it, never a worker. One
line per amendment, no report page. `<root>` below is ccm-work's: `parts/taskmaster` under the folder
two above the loaded coverage-check skill's.

## Whose call it is

Settle this before touching the spec or a card. An amendment that **takes a criterion away, all or
part of it, or goes against a decision the user made** (a Decisions row, `## Data Model`,
`## Visual contract`) is the user's, under the rules that already say so: coverage-check § The
resolution gate, task-cards' "deviation needs re-approval". The card parks `needs-user` with the
question, spec and card stay as they are, and the run asks when no other card can start
(`task-execution`'s `references/run-start.md` § Questions wait, cards go on). Hands-off (`Goal: true`)
or headless, nobody can agree to it, and it stays parked.

Any other amendment asks nothing, a new criterion included: the resolution gate's question about
adding one is for cards not yet running.

## Steps

1. **Correct the spec in place**, in the section that is wrong, so it stops saying the old thing.
   Never renumber a criterion. A new one takes the next number never used. A dropped one keeps its
   line and id, `C5. dropped 2026-12-10: <its old text>`, so a card that cites it names an id that
   exists.
2. **Add one dated line** under `## Amendments`, the spec's last section (make it the first time):

   ```markdown
   ## Amendments

   - 2026-12-10: C3 returns 422, not 400; why: the form library sends 422; cards: 03, 05
   - 2026-12-10: C5 dropped; why: the user dropped CSV export; cards: 06
   ```

   `cards:` lists the cards it reaches, or `none`: those named in the criterion's `Covered by`
   cell, those that cite it (`grep -l 'ref="C5"' <cards dir>/[0-9]*.md`) and those that copy a
   changed `<invariant>` row. A second amendment, the same day too, is a new line at the end: an
   earlier line is never edited or merged.
3. **Bring each of those cards into line.** It reads no spec, so an old one builds the old thing:
   - not `done`: correct its `<criterion>`, `<verify>` and `<invariant>`; take a dropped criterion
     out, and when it proved nothing else, set it skipped: `bash "<plugin root>/parts/task-runner/scripts/card-status.sh"
     --index <00-INDEX.md> --card 06 --to skipped --detail "C5 dropped, 2026-12-10"`.
   - `done`, and the new text asks for something else: it stays `done`; a new card, the next number,
     brings the code up to date, with its row in the card table and, with milestones, on a `Cards:`
     line. A dropped criterion leaves it `done`, cite and all: taking out what it built is a new
     card only when the user asks.
   A new criterion no card proves gets a new card the same way. Run a new or changed card's own
   lints (task-cards § After the index, step 2), never a second whole coverage-check.
4. **Lint again**, each until exit 0: `bash "<root>/scripts/spec-ledger-lint.sh" --spec <file>`, and
   `bash "<root>/scripts/card-set-lint.sh" --dir <cards dir>`, which FAILs a cited id the spec lacks
   and a stale `<invariant>` copy.
5. **Check its coverage row again**, that row alone, in the index's `## Coverage`: its text, and in
   `Covered by` every card that now proves it, the new one included. A new criterion gets a row. A
   dropped one loses its row, or the run's close reports it as not delivered; below the table
   write `Dropped: C5 (2026-12-10).` An index with no `## Coverage` gets none now.

## Standing

| Rule | Standing |
|---|---|
| A line's form, in a spec that has the section | **NOTE**, the exit unchanged: `spec-ledger-lint.sh` `amendment-form`, run by hand (the lint on write drops NOTE lines) |
| A cited id the spec no longer numbers; a stale `<invariant>` copy | **gate where run**: `card-set-lint.sh`, step 4. It does not flag a card citing a dropped id, and WARNs `criterion-gap` when none cites it |
| That an amendment was made, is true, and reached its cards and coverage row | **recorded** |
