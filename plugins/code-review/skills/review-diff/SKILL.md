---
name: review-diff
description: "Review a diff, branch or pull request for actionable regressions, verify quoted evidence and triage static analyzer findings."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Establish the requested base and scope first. For a branch use its merge base with the intended
target. For working changes include staged, unstaged and relevant untracked files. Follow changed
contracts into unchanged callers, failure handling, persistence, authorization and tests. Separate
new defects from existing debt.

Use `bash "$S/scripts/detect-analyzers.sh" .` for configured analyzers. Prefer the project's own
checks and pin a report to the reviewed revision. Use `bash "$S/scripts/debt-scan.sh" --check` only
with an existing debt baseline. For comment review flag claims contradicted by behavior, missing
non-obvious invariants and comments likely to drift. Avoid speculative style requests.

Lead with findings in descending impact. For each, show the location, trigger, failure and minimal
fix. For disputed citations use a temporary report with lines like the following and run
`bash "$S/scripts/quote-check.sh" --root . report.md` (add `--ref <sha>` for a commit).

    src/cache.ts:47 — high — tenant key omitted — quote: `cache.get(id)`

The checker tests nearby text. Verify the causal link separately. If clean, say what was covered and
which execution paths remain untested. Keep review-only requests read-only.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [code smells](references/code-smells.md)
- [reuse hygiene](references/reuse-hygiene.md)
