---
name: new-hook
description: Scaffold hooks/hooks.json plus an executable hook script for a chosen event.
argument-hint: [hook-name] [purpose]
disable-model-invocation: true
---

Scaffold a new hook from $ARGUMENTS. Steps:

1. Parse $ARGUMENTS for the hook name (kebab-case) and a one-line purpose.
   Ask for whichever is missing before writing anything.
   First, warn: a hook is a mechanical guarantee that runs every time,
   costs latency, and cannot use judgment. Prefer a skill unless the
   behavior must be enforced unconditionally (blocking a tool call,
   injecting context on every prompt). Confirm a hook is really wanted.
2. Ask 2–3 scoping questions before generating:
   - Which event? One of: UserPromptSubmit, SessionStart, PreToolUse,
     PostToolUse, Stop, SubagentStart, SubagentStop, SessionEnd (authoring-hooks,
     "Choosing the event", says which fits).
   - For an event that takes a matcher, which one? PreToolUse/PostToolUse match a
     tool name (e.g. `Bash`, `Write|Edit`, or empty for all tools); SessionStart
     and SessionEnd match the values authoring-hooks lists; SubagentStart and
     SubagentStop match the agent type.
   - Target location. In a plugin/marketplace repo (repo root contains
     `.claude-plugin/`): an entry in `plugins/<plugin>/hooks/hooks.json` plus
     `plugins/<plugin>/parts/<part>/hooks/<name>.sh`, referenced via
     `${CLAUDE_PLUGIN_ROOT}` — ask which plugin and part. In a plain project
     repo: a hooks entry in `.claude/settings.json` plus
     `.claude/hooks/<name>.sh`, referenced via `$CLAUDE_PROJECT_DIR`. State
     which one applies. `<hooks-dir>` below is the script's folder.
3. Write hooks.json from this template (merge into the existing file if one
   already exists — never clobber other hooks):

   ```json
   {
     "hooks": {
       "<Event>": [
         {
           "matcher": "<matcher, omit key for events without one>",
           "hooks": [
             {
               "type": "command",
               "command": "CLAUDE_PLUGIN_ROOT=\"${CLAUDE_PLUGIN_ROOT}/parts/<part>\" \"${CLAUDE_PLUGIN_ROOT}/parts/<part>/hooks/<name>.sh\"",
               "timeout": 10
             }
           ]
         }
       ]
     }
   }
   ```
4. Create the script and make it executable — this step is mandatory; this
   marketplace's validator fails any hooks.json whose referenced script is
   missing or not executable:

   ```bash
   cat > <hooks-dir>/<name>.sh <<'EOF'
   #!/bin/bash
   # TODO: what it catches and what it misses, in at most three lines.
   {
     input=$(cat)   # hook payload arrives as JSON on stdin
     # TODO: hook logic. Print nothing unless the trigger matches. To block a
     # PreToolUse call, print a deny decision as JSON on stdout
     # (hookSpecificOutput: hookEventName "PreToolUse", permissionDecision "deny",
     # permissionDecisionReason).
   } 2>/dev/null
   exit 0
   EOF
   chmod +x <hooks-dir>/<name>.sh
   ```

   In a plugin, a UserPromptSubmit or Stop hook, and any hook that can deny, also
   needs a row in `plugins/<plugin>/parts/<part>/lane.tsv`; the validator fails
   without it (format: `repo-gates`, "Lanes").
5. Print the targeted verification:

   ```bash
   jq empty <hooks.json or settings.json from step 2> && echo json-ok
   test -x <hooks-dir>/<name>.sh && echo script-executable
   ```
6. Offer the next step as a selectable choice (AskUserQuestion): "Load the
   authoring-hooks skill and finish the hook logic now (Recommended)" /
   "Skip — I'll finish the script myself". On yes, load the skill and
   continue; plain text only when headless. Deeper rules live there —
   event semantics, matchers, exit codes, and when NOT to use a hook.
