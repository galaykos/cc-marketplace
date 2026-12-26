---
description: Finish a development branch — full-suite verify with state evidence, then merge/PR/keep/discard with cleanup.
argument-hint: [branch] [--to pr|merge|keep]
---

Finish the development branch named in $ARGUMENTS (or the current branch if none
is named) using the branch-completion skill from this plugin. Invoke the skill
first. If a branch was named and is not checked out, switch to it (or its
worktree) before doing anything else. `--to pr|merge|keep` in $ARGUMENTS is not a
branch name: it answers the destination question ahead of time (below).

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options,
each with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list
the open questions and stop. A hands-off mode never picks a destination here.

Write this session's arc phase sentinel first, with ccm-work's writer and never by hand —
`bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/phase.sh" write ship --owner ccm-work:finish --session "${CLAUDE_SESSION_ID}"`.
`phase.sh` runs `parts/taskmaster/scripts/phase-sentinel.sh`. The sentinel is what makes
prompt-channel reminder hooks that own an earlier phase stand down while the branch is
being finished; a clarify-the-requirements nudge on a merge decision is noise.
**Clear it before this command returns — `bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/phase.sh" clear --session "${CLAUDE_SESSION_ID}"`
— on every path: merge, PR, keep, discard, and the red-suite stop below.** Never write or delete the
file yourself. A TTL bounds a leaked sentinel, but the clear is this command's responsibility.

Before the gate, run `bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/scratch-ignore.sh" --check`.
Exit 1 means a marketplace plugin's scratch (a mockup dir, preview state, a scratch
entry) sits on disk unignored and would ride into the branch as `??` noise. Show the
rows it printed and ask via AskUserQuestion: "Add the managed block to .gitignore
(Recommended)" runs `scratch-ignore.sh --apply` and stages `.gitignore`; "Leave it"
continues. `.cc-artifacts/` holds what plugins write since 2026-11-14; the other rows
are what older versions wrote. Rows marked `left to you` (the brain/, design-system/ and
research/ dirs older versions wrote) are per-project
state the script never touches — name them in the report, decide nothing.

Run the project's full check suite as the gate — a red suite stops here with
the failures reported; no destination options for broken work. First run
`bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/receipt-fresh.sh" --name suite --root "<the branch's worktree>" --cmd "<the full suite command you would run>"`.
Reuse only when it prints `fresh: …`, exits 0, and its `<head7>` equals
`git rev-parse --short=7 <branch>`: the suite already passed there on this exact tree, so
do not run it again, put `Reused: suite passed at <head7> (<cmd>)` in the report, followed by that line's
`; it replaced the failed run of …` words when it has them, and use the receipt log that line names (`.cc-artifacts/task-runner/receipts/suite-<HEAD12>.txt` in that
worktree, or `.claude/task-runner/…` from a task-runner before 2026-11-14) as the suite output tail. Anything else (`stale: …`, another exit, another
head) runs the suite.

On green, before offering any destination, run the review passes that exist in
this installation — each only if its plugin is installed, none of them fatal on
absence. A pass whose plugin is missing is a `Skipped: <pass> — <reason>` line in the report.
Leaving out one that is installed is the user's call: ask, and write their answer on that line.
Start drift-review and the scan with "Run from /ccm-work:finish: return the findings and ask nothing.",
since the one question about all findings comes below, after the three:

- `/ccm-code:review` on the branch diff — correctness, smells, convention drift.
  Per-card reviews from a task-runner run do not substitute for it: each saw one card's
  diff, so a defect spanning cards, or an edit made after its card's review, reached
  none of them. A branch pass after a run found exactly those.
- `ccm-work:drift-review` on the whole diff — did the work stray from what
  was actually asked, are there weakened tests, left-in stubs, skipped criteria.
- `/ccm-guard:scan` on the diff — a credential reaching a PR is the one
  finding that cannot be fixed by a later commit.

These three passes, bar one the user left out, and the post-merge suite always run: a receipt stands in only for
the suite before them.

A green suite is evidence the code RUNS, not that it should merge; without this
step those three are named nowhere in the path between finishing work and
shipping it. Check each finding against the code, then show the list: every finding, whether
it holds, and the line that contradicts it when it does not. Change nothing yet. What a pass returned as
not reviewed for want of an answer (drift-review with no criteria) is asked first, and that pass runs again. Ask, numbered
when there are more than four: which to fix now (more work, and the suite runs again) and which to
drop; one picked in neither stays open and is named in the report. Fix only what was picked; after a
fix, run the suite again (the receipt check first) and show the new diff.
A `critical` one that holds drops "merge locally" and "push and open a PR" from the offered set
until it is resolved, or the user explicitly waives it on the record — record the
waiver text in the report, not just the choice. A secret-scan hit is never dropped as wrong
by you: the user says what it is.

Then gather the state evidence the skill specifies (diffstat against the base,
ahead/behind counts, commit list, suite output tail), present it together with
the review results, and use AskUserQuestion. The four destinations, each offered
with what it does and costs rather than its label alone: **merge locally** — merge into the
base branch here, then delete this branch and its worktree; done at once, no review;
**push and open a PR** — push the branch and open a pull request, so it can be reviewed first;
it lands later, and the branch stays until then; **keep the branch open** — leave it as it is and
come back to it; nothing ships and it drifts from the base; **discard the work** — delete the
branch and its worktree and lose the commits. Which
of the four apply — and the default-branch-is-PR-only rule that removes "merge
locally" when the base is the default branch — comes from the skill's destination
protocol: apply it from there, do not re-derive it here. Execute the chosen protocol from the skill end
to end, including post-merge re-verification, worktree removal, and branch
deletion where the protocol calls for them — discard only after the user types
the branch name back.

**`--to pr|merge|keep`** skips this question and nothing else: everything above runs
as without it, then the named destination's protocol runs — `pr` push and open a PR,
`merge` merge locally, `keep` keep the branch open — post-merge suite and the skill's
two halts (HEAD is the default branch, PR impossible) included. A red suite still
stops before any destination. An unresolved or rejected `critical` finding, or a **confirmed**
secret-scan hit, stops the `--to` path: show it and ask as above, where the waiver
rule applies. The findings question is asked on this path too, and a fix voids `--to`: the diff is
no longer the one the user picked a destination for, so show it and ask the destination. A `--to` the destination protocol does not offer here (`merge` when the
base is the default branch), or any other value, `discard` included, is not applied:
say so and ask as above. Discard is never reached through `--to`. Standing:
recorded — no script reads the flag.

Headless fallback: if AskUserQuestion is unavailable or the session is
non-interactive, report the verification result, the state evidence, and the
applicable options with the exact commands each would run — omitting any
local-merge or push onto the default branch (PR-only) — and take no destructive
action: no merge, no push, no branch deletion, no worktree removal. `--to` changes
none of this.
