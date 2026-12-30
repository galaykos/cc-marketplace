# Index markers — `Ultra:`, `Goal:`, `Verify:`, `Milestone:` and `Tracks:`

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

Read this when a run is boosted, or when the brief that opened it (or the spec header) carries
`Verify: range`, `Milestone:` or `Tracks:`. On any other run none of it applies. Each marker's
exact form and place, and who reads it: `index-grammar.md`.

## `Verify: range` — copied, never decided here

When the brief `/ccm-work:task` was given (overseer writes one per milestone), or the spec
header, carries a line `Verify: range`, write exactly `Verify: range` above the card table of
`00-INDEX.md`, unprefixed, beside any `Ultra:`/`Goal:` line. Grill copies the line into the
spec header (`commands/task.md` step 5), so a later cards session without the brief still
sees it. task-runner then verifies per run, not per card (its task-execution skill,
`references/range-verification.md`), and ccm-guard's clause 4 reads the same line. Never add it on
your own judgment: whether per-card review is bought is the user's call.
`/ccm-work:run` also writes it, at the start of a run, when the user picks one review of the whole
range over a review per card (its `commands/run.md` step 1).
Overseer re-checks the index for it after task-cards (**agent-graded**); ccm-guard reads it (**gate**).

## `Ultra:` and `Goal:`

Under `ULTRA-TASK ACTIVE` (see the `ultra` skill), also write an exact `Ultra: true
(model=auto, effort=xhigh)` line above the card table of `00-INDEX.md`, copying the directive's
`model`/`effort` VERBATIM: the tier is FIXED (`ultra/SKILL.md` § Fixed tier, hardcoded in both
hook directives), and the literal `auto` lets a fresh execution session re-resolve it, so the
run inherits the boost at the same tier. Under `ULTRA-GOAL ACTIVE` (the `ultra` skill's Goal mode), FIRST run
`"${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/goal-ledger-check.sh" --slug <slug>` — exit 2 blocks the stamp
(an unaudited goal run may not hand itself off); then write BOTH lines, each with the same
literal tier: the `Ultra: true (model=auto, effort=xhigh)` line above, because goal implies the
boost, and an exact `Goal: true (model=auto, effort=xhigh)` line. A goal index always carries both, whether or
not an `ultra-task` token was typed too. Both markers go above the card table of `00-INDEX.md`,
beside the `## Upgraded statement` section when the SKILL body's unconditional rule
wrote one.

Under `ULTRA-GOAL ACTIVE (boost=off)` (goal-lean): the same ledger check first, then write
exactly `Goal: true (boost=off)` and NO `Ultra:` line — there is no tier to carry, and an `Ultra:`
line would buy the code red-team the caller declined.

A `Goal:` marker records how the cards were made. It does not switch a later run hands-off: a request
that opens this index without typing a hands-off token is asked once (`ultra/SKILL.md` § Triggers).

## `Milestone:` and `Tracks:` — copied from an overseer brief

An overseer brief carries `Milestone: <id>`, and `Tracks: true` when the user chose to have the
milestones run as concurrent tracks. Copy each verbatim into the header, as with `Verify: range`.
`Milestone:` is how overseer finds this index for its milestone; `Tracks: true` makes the
handoff offer `/ccm-work:run --tracks` (`commands/task.md` step 9). Never add either on your
own judgment. Standing: the copy is **agent-graded**; the form is **gate on write** (`index-lint.sh`).

## The upgraded statement is NOT here

Writing `## Upgraded statement` is unconditional, so it lives in `SKILL.md` "Output layout"
beside its blockquote-prefix rule; only the `Ultra:`/`Goal:` markers are boosted-only.
