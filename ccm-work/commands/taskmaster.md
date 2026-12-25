---
description: Shorthand for /ccm-work:task.
argument-hint: [ultra|goal|goal-lean] [task-description-or-brief]
disable-model-invocation: true
---

Alias of `/ccm-work:task`. Read `${CLAUDE_PLUGIN_ROOT}/commands/task.md` and
execute it with $ARGUMENTS verbatim — same pipeline, same boost preamble, same steps.
Read expands no variables: in that file the plugin-root variable stands for
`${CLAUDE_PLUGIN_ROOT}`, the session-id variable for `${CLAUDE_SESSION_ID}` and the
arguments variable for the text above.
