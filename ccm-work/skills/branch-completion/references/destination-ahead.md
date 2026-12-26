# A destination picked ahead: `--to`

`/ccm-work:finish --to pr|merge|keep` carries a destination the user already
picked; ccm-work's run handoff passes it after its one end-of-run question. It
answers the destination question and nothing else.

- **Every check still runs**: the scratch check, the suite (a fresh receipt may
  stand in), the review passes, the post-merge suite, and both halts in "The
  default branch is PR-only".
- **A red suite stops** before any destination, as without `--to`.
- **A finding stops the `--to` path**: an unresolved or rejected `critical` review finding, or
  a **confirmed** `/ccm-guard:scan` hit (the scan labels hits confirmed or
  suspected, never critical). Show it and ask the destination question, where the
  waiver rule applies.
- **A fix voids `--to`.** The user picks which findings of a review or drift-review get
  fixed, as without `--to`. Once one is, the diff is not the one they picked a destination
  for: run the suite again, receipt check first, show the new diff and ask the destination
  question.
- **A pick the protocol does not offer falls back to asking**: `merge` when the
  base is the default branch, or any value but `pr`, `merge` or `keep`. Say so in
  the report.
- **Discard is never pre-chosen.** `--to discard` falls back to asking, and
  discard keeps its type-the-branch-name step.
- **Headless ignores it**: report and touch nothing, as without `--to`.

Standing: recorded — no script reads the flag.
