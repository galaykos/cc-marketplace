---
name: check-command
description: "Classify a proposed shell command for data loss, irreversible Git changes or deployment risk before execution."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Inspect from the intended working directory. Resolve the real target, current branch, tracked and
untracked work, destination account and recovery path. Separate read-only inspection from mutation.
For pipelines and wrappers inspect each stage, including what consumes standard input.

For a local classification, pass the command as one literal argument. Never expand variables,
evaluate shell input or include credentials. For example,

    bash "$S/scripts/destructive-guard.sh" --check 'php artisan migrate:fresh'

This invokes the classifier only. Exit 0 means no matched concern, 1 requests review and 2
identifies a blocked pattern. A variable, alias, external script or unrecognized option can hide a
destructive operation. Review the command even if it passed. Redact sensitive arguments.

With the local hook enabled, the outer shell check can flag the proposed text before `--check`
starts. Use its reason as the result. “Review required” indicates the review tier. Report that
the hook stopped the preview, so there is no CLI exit code. Do not retry or disable the hook.
If a different command or guard was flagged, leave the proposal unclassified.

Explain the affected scope and propose a reversible preview if available. Honor the host's approval
policy. A classification grants no authority to run the command. This skill alone cannot intercept
execution.
