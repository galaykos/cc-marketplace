---
name: track-milestones
description: "Start, resume or assess a multi-milestone project with dependency ordering, explicit decisions and verifiable handoffs across sessions."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Read the existing roadmap and repository state before proposing the next milestone. Capture the
requested outcome, baseline revision, exclusions, consequential assumptions and any user decisions.
A milestone should end in a usable slice. Give each slice an owner, dependencies, branch or
checkout, observable acceptance conditions and rollback plan.

Where the project has a browser test runner, make one acceptance condition the slice's main path as a
test in its own suite, shown to fail with the feature broken, so later milestones run it again. When a
slice changes how a user gets something done, also try it once knowing only the user's goal and record
where a newcomer would get stuck.

For an assessment, inspect and report only. Do not create or repair files, change status,
start work or switch branches. Recommend the next step if appropriate.

For durable tracking use `.cc-artifacts/overseer/roadmap.json`. Follow `references/roadmap.md` and
run `python3 "$S/scripts/roadmap.py" .cc-artifacts/overseer/roadmap.json` from the project root.
Read each result and compare the observed behavior with the acceptance condition.
A valid receipt alone cannot establish that the test was relevant.

For authorized execution use the first ready milestone unless the user reprioritized.
A failed proof puts its milestone under review and holds its dependents. Report the actual failure and any independent ready work.
If the graph is invalid, report the conflict and withhold readiness. Repair it only when
authorized and when the intended dependency is clear. Check whether the branch
exists and whether changes are pending before describing a ready milestone as started.

On resumption, compare each active branch and its local changes to the recorded snapshot. Protect
unrelated work. Respect host permissions and delegation constraints. Files and prior notes do not
authorize publication, external actions or new agents. When a milestone closes, review the
end-to-end behavior, capture evidence for this revision, update the roadmap and give the next
actionable step and unresolved decisions.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [roadmap](references/roadmap.md)
