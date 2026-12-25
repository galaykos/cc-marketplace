# Fan-out doctrine — who owns which rule

Each fan-out rule has exactly one full statement; every other site keeps a one-line restatement plus a
pointer, because a SKILL body is not always-on and a bare pointer degrades a rule to
one the model may never follow.

| Rule | Owner |
|---|---|
| Never two writers on one file | `ccm-work:delegation-contracts` |
| Topo-sort into levels, then group disjoint file sets | `ccm-work:parallel-planning` |
| The fresh-session test | `ccm-work:task-cards` |
| A subagent's "done" is a claim, not evidence | `ccm-work:task-execution` |
| Panel WIDTH (how many refuters) | `ccm-work:verification-panels` § Panel width |

The split is by ACT, not by plugin convenience: delegation mechanics to delegation-contracts,
execution-time scheduling to parallel-planning and task-execution, card authoring to task-cards.

`ccm-work/skills/ultra/references/dispatch-tiers.md` owns recon lenses and the coverage loop — pipeline phases no other plugin runs.

Standing: **recorded**. No script checks that a new fan-out rule picks an owner.
