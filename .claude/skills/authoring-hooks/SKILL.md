---
name: authoring-hooks
description: Use when writing or editing hooks.json or hook scripts — event choice (UserPromptSubmit, SessionStart, Pre/PostToolUse, Stop, SubagentStart/Stop, SessionEnd), matchers, ${CLAUDE_PLUGIN_ROOT}, one-shot state and marker files, testing a hook against the real payload, when NOT to hook.
---

## Anatomy

A plugin registers its hooks in one JSON file. The script, and the row that says what
it owns (`repo-gates` § Lanes), sit in the part of the plugin they belong to:

    plugins/<plugin>/hooks/hooks.json
    plugins/<plugin>/parts/<part>/hooks/<name>.sh
    plugins/<plugin>/parts/<part>/lane.tsv

The JSON file declares event → matcher → command. The top level is a "hooks"
object keyed by event name; each event holds an array of matcher groups;
each group holds a "hooks" array of command entries:

    {
      "hooks": {
        "<EventName>": [
          {
            "matcher": "<optional tool-name pattern>",
            "hooks": [
              { "type": "command",
                "command": "CLAUDE_PLUGIN_ROOT=\"${CLAUDE_PLUGIN_ROOT}/parts/<part>\" \"${CLAUDE_PLUGIN_ROOT}/parts/<part>/hooks/<name>.sh\"",
                "timeout": <seconds> }
            ]
          }
        ]
      }
    }

Reference scripts through ${CLAUDE_PLUGIN_ROOT}, never absolute paths —
the plugin installs at a path you do not control — and QUOTE it inside the
command, as above: the command runs through a
shell, so an install path with a space splits into several words, and
`claude plugin validate --strict` rejects the unquoted form from CLI 2.1.282
(gate: `official-validate.sh`, pinned there). Every referenced script must
exist and be executable (chmod +x).

This marketplace's validator (scripts/validate.sh, the hooks.json check) enforces both
rules mechanically: hooks.json must parse as JSON, and every
${CLAUDE_PLUGIN_ROOT} command it references must resolve to an
executable file.

## Choosing the event

- UserPromptSubmit — fires on every prompt the user submits, and also when a
  scheduled task fires, a background subagent reports back or another session
  sends a message. Use for per-prompt context injection: reminders, routing
  nudges, short state summaries.
- SessionStart — fires once when a session begins. Use for one-time
  setup context: environment facts, project state, standing rules.
- PreToolUse — fires before a matched tool call runs. Use to guard:
  warn on or block dangerous commands before the tool acts.
- PostToolUse — fires after a matched tool call. Use to react: lint the
  file just written, record the command just run.
- Stop — fires when the model tries to finish its turn. Use for
  completion gates: refuse "done" until verification evidence exists.
- SubagentStart — fires before a spawned agent's first prompt; additionalContext
  lands in the worker, nothing can block. Use to hand a worker the same preamble
  its parent got (ccm-guard's `parts/candor/hooks/preamble.sh`, probed on 2.1.276).
- SubagentStop — the same moment as Stop for a spawned agent's turn. Use to hold
  a worker to the gate its parent is held to (ccm-guard wires `parts/candor/hooks/gate.sh` to both).
- SessionEnd — fires after the last model turn; nothing printed reaches
  the model. Use for ledgers and cleanup (ccm-work's session stats,
  ccm-guard's surfaced-signal ledger).

The host documents more events than this tree uses — recount the tree with
`jq -r '.hooks // {} | keys[]' plugins/*/hooks/hooks.json | sort -u` and the host in
the hooks doc's event table (code.claude.com/docs/en/hooks). Reach for
another only with its real payload in hand.

Matchers: set "matcher" to a tool-name pattern ("Bash", "Edit|Write") so
PreToolUse/PostToolUse fire only for those tools; omit it and the hook
fires for every tool. SessionStart matches on its source — `startup`,
`resume`, `clear`, `compact`, `fork` — so a hook can fire only after a
compaction has emptied the model's context (ccm-work and ccm-guard
each ship a `"matcher": "compact"` group). SessionEnd matches on why the
session ended (`clear`, `resume`, `logout`, `prompt_input_exit`, `other`);
SubagentStop on the agent type. UserPromptSubmit and Stop take no matcher
(code.claude.com/docs/en/hooks, matcher table) — note the extra nesting
stays either way: each event maps to groups, each group to a "hooks" array.

## A real example

The entry of one reminder in `plugins/ccm-code/hooks/hooks.json`, the rest left out:

    {
      "hooks": {
        "UserPromptSubmit": [
          {
            "hooks": [
              { "type": "command",
                "command": "CLAUDE_PLUGIN_ROOT=\"${CLAUDE_PLUGIN_ROOT}/parts/api-design\" \"${CLAUDE_PLUGIN_ROOT}/parts/api-design/hooks/remind.sh\"",
                "timeout": 10 }
            ]
          }
        ]
      }
    }

Each part of a plugin keeps its hooks and scripts in `parts/<part>/`, and the command points the
script's own `${CLAUDE_PLUGIN_ROOT}` there. `timeout` is required — `pc_hook_timeout` fails the build without it
(**gate**). Size it to what the script does rather than to a house
default: 5s for a jq-only classifier, 10s for git or find work, 15s
where it shells out to the network, a package manager or node. A hook
runs inside the user's turn, so the number is your claim about how long
you may hold it. On SessionEnd a larger number buys nothing: hooks share a
1.5-second budget, and a plugin hook's `timeout` does not raise it. What a KILLED
hook does is not gated and varies by event — decide it, and say so.

The hook scripts in this repo share a discipline worth copying — fail open,
filter hard, print at most one short line:

    #!/bin/bash
    # Fail open: never block the prompt.
    {
      input=$(cat)
      prompt=$(printf '%s' "$input" | jq -r '.prompt // empty') || exit 0
      case "$prompt" in "/"*) exit 0 ;; esac  # slash commands opt out
      # ...narrow trigger test here...
      echo "one short, actionable reminder"
    } 2>/dev/null
    exit 0

The script reads a JSON payload on stdin, exits 0 no matter what goes
wrong, and prints nothing unless its narrow trigger matches.

## Discipline

Hooks fire mechanically on every match — no judgment sits between the
event and your script. Design for that:

- Keep output short. Whatever a hook prints lands in context on every
  firing; a noisy hook taxes every single prompt in every session.
- Make silence the common case. Filter aggressively and print only when
  the trigger genuinely matches; most firings should emit nothing.
- Keep it fast. The script runs inline with the user's action; a slow
  hook is latency added to everything, forever.
- Keep it deterministic. Same input, same output — no network calls, nothing
  that makes firings unreproducible. One clock-dependent branch is allowed and
  shipped: a TTL expiring a LEAKED marker (every reminder hook sweeps
  `-mmin +1440`, and expires its phase sentinel at `-mmin +120`), because the
  alternative to a stale marker is a permanent gag. The rule is about the
  VERDICT, not wall time: a branch whose outcomes are "speak" and "speak later"
  is fine; one whose outcomes are "allow" and "deny" is not.
- Fail open. Wrap the body, swallow stderr, exit 0 on any error. A
  buggy hook must degrade to a no-op, never block the user.
- Ship each new pattern with a harness case from the nearest syntax it can misread that must
  stay SILENT (Tailwind's `truncate` beside SQL), next to the one that must fire — seven
  guards misread a neighbour in `rationale/session-retro-2026-10-13.md`. **Recorded.**
- Prefer `systemMessage` to `ask` in background workers and auto mode: an unanswered ask
  idled runs 16–67 minutes (same retro), and is a deny under `-p`. **Recorded.**

## One-shot state

A hook firing once per file or context remembers with a marker file.
Four rules; ignoring any of the first three can break the hook silently, and
ignoring the fourth keeps a test from noticing. Rules 2 and 4 are
**gates** — `pc_marker_key` and `pc_harness_payload` in
`scripts/lib/plugin-checks.sh`, wired blocking in `validate.sh`. Rules 1
and 3 are **agent-graded**: `pc_context_key` fails only a hook whose comments
promise one state per context and that never reads `agent_id`, blind to
a scope left unworded, and no script can see which branch a failed write should take.

- **Choose the key's scope: session or context** — inside a subagent the
  payload's `session_id` and `transcript_path` are both the parent's
  (hooks docs § SubagentStop; probed on 2.1.353,
  `rationale/derivations/plugin-skill-router.md` § 2026-12-19), and
  `agent_id` names the subagent. `.transcript_path // .session_id` is one
  key per session, its subagents included; add `.agent_id // ""` for one
  per context. The subagent's own transcript is
  `<transcript_path minus .jsonl>/subagents/agent-<id>.jsonl`, `<id>` being
  `agent_id` without any `agent-` prefix; of the documented inputs only
  SubagentStop's names it, as `agent_transcript_path`.
- **Hash it before it becomes a filename** — that value is an absolute
  path, so raw interpolation names a file whose parents never existed
  and every write fails silently. Pipe through `cksum`.
- **Decide what a failed write means** — withholding is usually right,
  and it means a broken marker turns the gate off with nothing saying so.
- **Test the payload the host really sends** — a harness supplying only
  `session_id` never runs the production branch.

Worked case: `references/one-shot-state.md`.

## When NOT to hook

If a skill description can trigger the behavior contextually, prefer
the skill. Hooks are for guarantees, skills for judgment:

- Guarantee — "this check must run on every matching event, no
  exceptions" — is a hook.
- Judgment — "when doing X, apply this knowledge" — is a skill; the
  dispatcher weighs relevance instead of firing blindly.

A hook that encodes judgment fires when it should not and pays its
context tax anyway. Reach for a hook only when missing even one firing
is unacceptable.

## Failure modes

- Non-executable script. The file exists but was never chmod +x; the
  hook silently does nothing and validation fails.
- Absolute paths instead of ${CLAUDE_PLUGIN_ROOT}. Works on the
  author's machine, breaks on every install.
- Output flooding. Multi-line dumps on UserPromptSubmit bury the
  user's actual prompt under boilerplate, every single time.
- Failing closed. A script whose internal error ends in exit 2 blocks the very
  action the user asked for. Any other non-zero exit is reported as a broken hook
  and the action goes ahead, except on WorktreeCreate and WorktreeRemove or with
  `onFailure: "block"`.
- Invalid JSON. A trailing comma in hooks.json disables every hook in
  the plugin at once; run jq empty on it before committing.
