---
description: Resume the open overseer program in this session from its persisted state
argument-hint: [milestone-id] [--hands-off]
disable-model-invocation: true
---

First run `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" resume` and show its output to the user
as printed, before anything else: five lines (program, now, next, last decision, open items).
When it prints the one line saying there is no program, stop there and point to
`/ccm-work:start` (do not invent one).

Then invoke the `overseer` skill from this plugin and continue the program recorded under
`.cc-artifacts/overseer/` (a program from before 2026-11-14: `.claude/overseer/`, which
`program.sh` copies over on its first call). Read it with `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" status`.
Strip a trailing `--hands-off` from `$ARGUMENTS` before reading the milestone id.

**Who decides in this session.** Settle it before anything below:

- `--hands-off` in this request (typed by the user, or put there by the program's own relay): you decide,
  and log each choice as the skill says. When the board does not say `hands-off`, first run
  `program.sh hands-off on --reason "typed: <the request that carries the flag>"`.
- No flag, and the board says `hands-off (…)`: ask once, with AskUserQuestion. "Go on with questions
  (Recommended)" — you are here to answer, so every choice is yours, and work waits whenever one is
  open; then run `program.sh hands-off off --reason "<their answer>"`. "Go on hands-off" — it runs to
  the last milestone without you, and you read in `decisions.md` what was chosen. No answer or nobody
  there: print `/ccm-work:resume` and `/ccm-work:resume --hands-off` as the two ways on, and stop.
- No flag, and no `hands-off` on the board: the skill's **Ask first** rule binds every step.

1. Reconcile state with git per the skill's `references/state.md` § Resume — does each milestone's
   branch exist, is it merged, is a task-runner index still open for it. The board's
   `model:` tier binds every dispatch this session writes; it is not re-chosen on resume.
   Read `charter.md`, `decisions.md` and the `findings.md` of the last closed milestone: after a clean
   start they are all that is left of the earlier conversation.
2. Pick the milestone: `$ARGUMENTS` when it names an id, else
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" next`.
3. When the board shows `0/0 done` (a program with no milestones), the roadmap step never
   ran: take the skill's **Discover** step with the recorded goal and go on from there
   (Clarify, Charter and roadmap). A `charter.md` already there is a draft nobody approved: show it
   and ask. When `decisions.md` holds the user's yes to it, register its milestones instead. Only the user can start `/ccm-work:start`.
4. Re-enter the **Deliver** loop at that milestone's recorded status: `queued` → branch and
   brief, `briefed` → execute, `building` → continue or re-run execution, `accepting` → finish
   acceptance, keeping the evidence that still holds at the branch tip (`references/state.md`
   § Resume, item 5), `parked` → surface the reason and ask whether to retry (hands-off:
   leave it parked and take `program.sh next`).
