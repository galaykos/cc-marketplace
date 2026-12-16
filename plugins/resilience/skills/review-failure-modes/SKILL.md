---
name: review-failure-modes
description: "Design or review failure handling, concurrency, event delivery, observability and performance against a concrete workload."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Start with an observable promise such as a latency percentile under load or the maximum tolerated
delay between a commit and a consumer update. Trace one operation end to end. For a branch review,
`bash "$S/scripts/diff-risk.sh" --base <ref>` identifies files with historical fixes and reverts.
Use history to prioritize reading.

- Allocate a deadline across hops, cancellation and queue time. Bound retries at one layer and
  specify which failures are transient. Test duplicated side effects after a lost response.
- Trace overlapping writes, reordered messages and restarts. Keep idempotency records and effects
  atomic or use a durable outbox. Define reconciliation and dead-letter recovery.
- For performance, capture a representative baseline and compare the same distribution after the
  change. Include cold caches, partial outages and saturation.
- Specify a signal that distinguishes each failure from ordinary load. Use bounded metric labels and
  redact personal or secret data. Identify the effect users see and the operator action that
  recovers it.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [concurrency safety](references/concurrency-safety.md)
- [error handling design](references/error-handling-design.md)
- [event driven](references/event-driven.md)
- [observability design](references/observability-design.md)
- [performance tuning](references/performance-tuning.md)
- [resilience design](references/resilience-design.md)
