# Range verification — `Verify: range` in the index

Read this when `00-INDEX.md` carries a `Verify: range` line above its card table (ccm-work's
`task-cards/references/index-grammar.md`), or when the run has no index and was started without
`--per-card` or `--crew`. An overseer milestone brief carries the line and
ccm-work's task-cards copies it into the index; `/ccm-work:run` writes it itself before the
first card of every serial run (not `--tracks`) started without `--per-card` or `--crew`, at any size and without asking
(`run-start.md` § Review mode). A `--tracks` run on an index that already carries it follows this page too, as
`track-orchestration/SKILL.md` § An index that already carries `Verify: range` says.
An index without the line is a per-card run. This page is the procedure; ccm-work's
`range-verify.md` points here. Scripts named here are this plugin's (`<plugin root>/parts/task-runner/scripts/`).

## Why

Under the per-card model one unchanged tree was verified six to seven times per milestone
(worker verify, runner re-verify, negative control, per-card reviewers and their re-verify,
range review, behavioral gate, ccm-work's accept suite, `ccm-work:finish`), and none of
the repeats changed an outcome. Per-card reviewers also passed cards "merge-ready" that the
range review then found critical.

## Per card

1. The worker runs the card's verify through the receipt recorder, never bare, the whole command as one argument:
   `bash <plugin root>/parts/task-runner/scripts/check-receipt.sh run --name card-<id> -- bash -c '<verify command>'`
   (write a `'` inside it as `'\''`). Unquoted, the shell splits `a && b` and only `a` is recorded.
   Put that line in the worker prompt with the plugin root resolved to an absolute path.
2. The runner's re-verify is `check-receipt.sh check --name card-<id> --cmd '<verify command>'`,
   the command itself without the `bash -c`.
   `fresh:` is the evidence; `stale:` (the tree moved, the command differs, the log is not
   `exit 0`) means re-run it yourself, as on a plain run.
3. No negative control and no reviewer pass for the card. Write nothing to `nc/` or `rv/`
   for it: ccm-guard's clause 4 reads the marker and owes neither per card.
4. Scope lock, the three-cycle ceiling and halt-with-evidence are unchanged.

## At close (once per run)

Before it, the questions that waited (`run-close.md`, its first section).

1. The whole-range review, exactly as on a plain run: `/ccm-code:review <start>..HEAD`
   with `RV-RANGE: <head>`. Critical/high findings that hold against the code go back through the fix loop
   (three cycles); a rejected one is named in the report with the reason.
2. ONE code-redteam round over the range with the does-the-test-have-teeth lens always
   included; its prompt opens `RT-LENS: teeth-<head 12 chars>`. That lens replaces the
   per-card negative controls. Add the correctness and security lenses when the index is
   boosted (`Ultra:`/`Goal:` without `boost=off`); then the full panel rules apply.
3. The full suite ONCE at HEAD through the recorder: `check-receipt.sh run --name suite -- bash -c '<whole suite>'`.
   Once over the range, so an index with milestones runs no suite at a milestone's close; its
   milestone review (`reviewer-routing.md` § Milestone review) still runs, when the milestone's
   last card lands, because the close review looks only for what spans them.
   Overseer's accept and `ccm-work:finish` reuse that receipt while it is fresh.
4. `behavioral-gate.sh` as ccm-guard's clause 4 asks.

Standing: the marker read and the teeth-lens record are **gate** (ccm-guard `parts/candor/hooks/gate.sh`,
clause 4, when ccm-guard is installed); running the receipt instead of a bare verify is
**agent-graded**; that the receipt was not written by hand is **unenforceable**
(`check-receipt.sh` names that miss).
