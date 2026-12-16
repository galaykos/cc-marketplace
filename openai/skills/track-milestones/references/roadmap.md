# Roadmap format

Keep the roadmap as JSON. Preserve decisions and record each milestone's
acceptance conditions, branch, dependencies and status. For example,

```json
{
  "goal": "Ship invoice exports",
  "decisions": ["First release uses CSV"],
  "milestones": [
    {"id": "rows", "branch": "export-rows", "depends": [], "status": "active",
     "acceptance": "Only authorized rows are exported"},
    {"id": "download", "branch": "export-ui", "depends": ["rows"], "status": "queued",
     "acceptance": "A download opens with the original column order"}
  ]
}
```

Use queued, active, blocked or done. For done, add the full tested commit
as `revision` and a nonempty `evidence` object mapping project-relative proof
file paths to lowercase SHA-256 digests. Capture evidence after testing the
clean revision. Keep proof files unique per milestone and outside versioned
code. Inspect each result against the acceptance condition before recording it.

The read-only checker requires a local branch at the recorded revision and
unchanged proof files. It exits nonzero on a failed check. For valid graphs it still
lists independent work as `ready`, invalid completions as `review` and dependent work
as `waiting`. Recheck after rebasing. Missing branches, changed
evidence, missing prerequisites and cycles need reconciliation. The checker
cannot detect fabricated evidence or a dirty checkout in another worktree.
