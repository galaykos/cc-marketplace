---
name: compare-options
description: "Compare implementation approaches, build versus buy, design patterns or rollout strategies where switching cost or uncertainty matters."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Frame the irreversible decision first. Pin the invariant, the current failure, the cost ceiling and
the earliest signal that could prove an option wrong. Inspect existing extension points and a real
caller before adding a new abstraction.

Keep the simplest viable extension as the baseline. Compare structurally different options against
the same workload, failure behavior, migration cost, ownership and rollback criteria. Price
integration, data export and exit costs for a dependency. Reject a pattern unless an observed
variation would use it.

For a second opinion, remove the favored answer from the brief. When local tools are available, run
`bash "$S/scripts/brief-lint.sh" brief.md` to catch leading phrases. A clean brief can still omit
material facts. If independent review is unavailable, label your own counterargument as such.

Recommend a path when the evidence supports it and give its strongest objection. Otherwise
name the deciding unknown. Run a cheap probe only within scope. Keep recommendations read-only.
Name the measurable condition for switching. For a rollout specify cohort, comparison window,
stop threshold, owner and a reversal that works with both data formats.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [build vs buy](references/build-vs-buy.md)
- [pattern selection](references/pattern-selection.md)
- [rollout planning](references/rollout-planning.md)
- [catalog](skills/pattern-selection/references/catalog.md)
