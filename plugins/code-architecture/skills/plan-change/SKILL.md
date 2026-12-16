---
name: plan-change
description: "Evaluate system boundaries, simplify a design or plan a change across modules, services or data owners."
---

Trace a real input through validation, state changes, failure handling and consumers. Mark which
component owns each invariant and which changes must commit together. Compare the proposed seam to
nearby examples when available. For a review or plan, propose fixes without changing files.
Only fix related convention drift during an authorized implementation.

Prefer the smallest unit that can enforce the invariant. Separate policy from I/O when tests or a
second integration need it. A second service needs a reason to own data or scale independently, plus
a credible failure and migration story. Before caching, name the invalidation source and allowed
staleness.

For a plan, put contract decisions before dependents, sequence expand/backfill/contract across mixed
releases and attach one observable result to each slice. For a review, identify the concrete change
or failure that the structure makes hard. Show the smallest simplification and the regression test
protecting it.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [domain modeling](references/domain-modeling.md)
- [low cognitive load](references/low-cognitive-load.md)
- [solid principles](references/solid-principles.md)
- [system design](references/system-design.md)
- [yagni check](references/yagni-check.md)
