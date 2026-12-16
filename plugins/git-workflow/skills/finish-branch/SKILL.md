---
name: finish-branch
description: "Prepare an isolated branch, check review feedback, finish a change or classify local branches with gone upstreams."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Confirm the requested starting ref and inspect worktree ownership and local changes. Use the
project's worktree manager when configured. Verify the resulting HEAD against the requested base
before editing. Keep unrelated work intact.

Before finishing, compare the exact change to its target and verify the final tree. Resolve feedback
against code and tests. With authorized GitHub CLI access,
`bash "$S/scripts/review-threads.sh" --pr <number> --unresolved-only` reports inline threads. Exit 1
here means no open thread, higher codes mean the lookup failed. Check summary comments separately.

For cleanup, `bash "$S/scripts/gone-branches.sh"` classifies local branches against available refs.
Inspect what an apparent squash merge actually included. An absent upstream can reflect stale refs.
Protect worktrees, unmerged commits and untracked files. Only publish, merge, delete or remove
checkouts within explicit scope.
