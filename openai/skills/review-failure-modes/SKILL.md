---
name: review-failure-modes
description: "Design or review failure handling, concurrency, event delivery, observability and performance against a concrete workload."
---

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
