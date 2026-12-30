---
name: authoring-agents
description: Use when writing or editing a subagent .md — frontmatter (name, description, tools, model, effort), the dispatch trigger (Delegate when, PROACTIVELY), tool scoping, worker vs reviewer.
---

## Anatomy

One agent is one markdown file:

    plugins/<plugin>/agents/<agent-name>.md

Frontmatter delimited by dash-fence lines, then a body that becomes the
agent's entire system prompt:

    ---
    name: <agent-name>
    description: Delegate when <situation> — <what it returns>.
    tools: Read, Grep, Glob
    model: inherit
    ---
    You are a <role> …

This marketplace's validator (scripts/validate.sh) rejects any agent file
missing one of the three required keys:

- `name:` — the agent's identifier.
- `description:` — the dispatch trigger (see below).
- `model:` — required here; workers default to `inherit` (the session model), pins are deliberate.

`effort:` is optional. An agent without it runs at the session's level, which is what most
agents should do; the validator only rejects a level the host does not know.

**An agent with a pinned model needs a classification too.** If `model:` is anything other than
`inherit`, the validator requires either a row in `ccm-work:delegation-contracts`
`references/role-floors.md` (the pin is a FLOOR — dispatch at `max(session, pin)`, never
below) **or** `floor: none` plus a non-empty `floor-reason:` in the frontmatter (the pin is
deliberate and must NOT track the session). A row and `floor: none` together is an error —
a row means floored. Exemptions are printed on every validate run, so they stay visible.

`floor`, `floor-reason` and `bestpractices-skill` (the rubric key of an agent that
works from best-practice skills) are repo-only keys the
host ignores. `scripts/validate.sh` reads all three, ccm-guard's
`subagent-skills.sh` the last one. The host's own
optional keys (`permissionMode`, `memory`, `omitClaudeMd`, `isolation`) are not used
here yet (code.claude.com/docs/en/sub-agents; `omitClaudeMd` is unmeasured, so a
read-only reviewer still inherits every CLAUDE.md).

`tools:` is optional — but omitting it grants ALL tools. Always list tools
explicitly; an unscoped agent is a standing permission grant nobody
reviewed.

## Model and effort tiers

Match `model:` to the cost of a wrong answer, not to prestige:

- `fable` — the top rung, and the one most often forgotten: the Agent tool's
  enum is `sonnet|opus|haiku|fable` and `validate.sh` accepts all four. Pin it
  only where an opus pin would CAP a stronger session — a reasoning role whose
  verdict must never be weaker than the code it judges. Note the trap this
  exists to close: `model:` is a ceiling as well as a floor, so an opus-pinned
  reviewer in a fable session reviews work written by a stronger model than
  itself. That is what `role-floors.md` computes; read it before pinning.
- `opus` — judgment-heavy and wrong-answer-expensive: review verdicts
  (architecture, code), system-design trade-offs, adversarial
  verification, security exploitability calls.
- `sonnet` — a deliberate pin for cheap checklist/breadth work (workers
  default to `inherit`, not a sonnet pin).
- `haiku` — mechanical locate/grep/report with no judgment in the output.

The ladder is `haiku < sonnet < opus < fable`, and it is the ladder
`role-floors.md` and `references/model-tier-scoping.md` both reason on. Most
agents should still ship `inherit`, which reaches fable by itself in a fable
session at no authoring cost — that is why the roster currently pins fable
nowhere, and it is a default rather than an oversight.

`effort:` sets how much the same model thinks, and its levels do not carry over
between models. Leave it out by default: the agent then follows the level the user
chose, and a pin overrides that choice in both directions. On Opus 5.6 the
code-reviewer found the same serious bugs at `medium` as at `xhigh`, in half the
time and at half the cost (`rationale/opus-5-6-alignment-2026-12-22.md`). Pin a
level only when you measured that the role needs it, or to hold a cheap fan-out
role at `low` or `medium` when the session runs higher.

Frontmatter is the static default; the dispatcher can override per
invocation (the Agent tool's `model`, and from CLI 2.1.292 its `effort`). Set frontmatter for the
agent's typical difficulty and let the caller escalate the hard cases.

**Picking a tier.** Default to `inherit` — it tracks the session and needs no
classification. Pin a tier only for one of two reasons, and they are not the same
reason. A **Reasoning** role whose depth IS the deliverable (review, adversarial
check, acceptance judgment) pins the tier it must never drop below and takes a
`role-floors.md` row, so a stronger session raises it and a weaker one cannot lower
it. A **breadth or mechanical** role (persona lens, scout, index builder, fan-out
shard) pins the mid tier its work actually needs and takes `floor: none` with a
reason — escalating it multiplies cost for no depth. The current roster of both
lives in `role-floors.md` and its exemption rows; do not restate it here.

Effort is separate and is never floored: `context-scout` and `consultant`
ship `model: inherit` with an `effort:` of their own, and neither is a registry candidate.

## Description as dispatch trigger

The main thread decides whether to delegate from the description alone; the
body is never consulted at dispatch time.

- Say when delegation is worthwhile: "Delegate when <situation> — <what it
  returns>." The situation is one where a second context pays: many reads
  whose content the caller does not need, a blind second reader, work that
  runs beside the caller's. Work the main thread finishes in a handful of
  tool calls is not one.
- "Use PROACTIVELY when/for/after …" is the older form, still on most agents
  here. Reword an agent when you touch it, not in a sweep. `pc_frontmatter`
  (**gate**) accepts either, or `Spawned by` for an agent only another
  artifact dispatches. The word did not cause dispatch where it was measured;
  whether the new form dispatches more is unmeasured:
  `rationale/derivations/scripts-lib.md` § pc_frontmatter: agent dispatch trigger.
- Describe the situations that warrant dispatch — file types, events, task
  shapes — not the agent's virtues. "Expert in X" matches nothing; "Delegate
  when a structural change spans several modules" matches a moment in
  the workflow.
- Say what comes back — findings list, diff, file:line table — so the
  caller knows what to do with the result.

## Tool scoping

Grant the minimum the role needs:

- Reviewers get `Read, Grep, Glob` — they inspect and report; they must not
  be able to "helpfully" fix what they find.
- Workers add `Write, Edit, Bash` — they change files and must be able to
  run verification commands.
- Anything beyond those six needs a stated reason in the body. Web access,
  subagent spawning, and MCP tools are almost never needed and only widen
  the blast radius.
- Never instruct what the grant cannot do. A read-only agent told to run git, hash a
  seed or write a file improvises instead; the caller does that step and passes the
  result. **Gate** for the body and the references it names by path
  (`pc_agent_tool_fit`); a dispatch prompt or hook text is agent-graded.

## Reaching a skill from an agent

A subagent has no `Skill` tool unless `tools:` lists it, its frontmatter is not part of its
prompt, and no dispatch is guaranteed to inject a Read path. The host replaces
`${CLAUDE_PLUGIN_ROOT}` in an agent body (and a command body) with the installed plugin root;
it does not in a file the agent Reads, nor in the agent's Bash env. So an agent that works
from a skill carries the paragraph below in its body. `grep -l 'injected Read path:' plugins/*/agents/*.md`
lists the agents that do; of the workers, `debugger` and `indexer` do not.

```markdown
A skill this file names that applies to the stack you detected, and that reached you with
no injected Read path: Read `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` when that file
exists (this plugin's own). For another plugin's skill, take the `installPath` of its
enabled row in `claude plugin list --json` (this project's `projectPath`, else user scope)
plus `/skills/<name>/SKILL.md`; failing that, Glob `*/*/skills/<name>/SKILL.md` (else `*/*/skills/*/references/<name>/guide.md`) under
`${CLAUDE_PLUGIN_ROOT}/../..` and Read the match in the highest version directory (compare
numerically: 0.12.2 is above 0.11.10). Not found, or the read is denied: work without it
and name it in your return as not applied. In a skill file you Read, a literal
CLAUDE_PLUGIN_ROOT variable is not expanded; it stands for that skill's plugin root, the
directory holding its `skills/` folder.
```

A copy changes only its opening trigger (a skill the dispatch or a finding names) and what
its grant cannot do; never name a tool the `tools:` line lacks:

- **Bash and Glob** (the `-engineer` agents and `web-developer`): the paragraph as written.
  `task-executor` adds a step for a dispatch that names no skill.
- **Read, Grep, Glob**: drop the `claude plugin list --json` step, since there is no Bash;
  the own-plugin Read path, then the Glob fallback.
- **No Glob** (devops-reviewer: Read, Grep, Bash; transcript-miner: Read, Grep; verifier:
  WebSearch, WebFetch, Read): each own-plugin skill written out as
  `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md`, no cross-plugin lookup.

Keep the last sentence wherever a skill the agent reads runs a script by a plugin-root path.
Each plugin installs alone and an agent has no include, so each agent holds its own copy and
this section is the source the copies follow. Standing: **recorded** — no script compares a
copy with this text.

## Body pattern

Wording follows `.claude/skills/authoring-skills/SKILL.md` § Body structure, "Write for the current models".

The agent wakes with zero conversation context; the body must stand alone.
Structure it as:

1. Role line: "You are a <role> for <domain>." One sentence.
2. The outcome, the constraints and how the agent checks its result. Number
   steps only where order matters (a destructive or fragile sequence); a
   judgment task gets the goal, not a script.
3. Domain checklist — the specific things to look for or produce.
4. Defer rules to sibling plugins: if another plugin owns a rule set, name
   it and defer instead of copying the rules — duplicated rules drift.
5. Output-format rule — the exact shape of the final message, stated last
   so it is freshest when the agent writes its report.

## Worker vs reviewer

Keep the split hard; hybrid agents do both jobs badly.

- Reviewers emit findings, one per line:

      path:line — severity — problem — fix

  No praise, no rewrites, no scope creep into fixing what they found.
- Workers implement, then show verification evidence: the command they
  ran and its output. "Done" without output is not done.
- If a task needs both, dispatch two agents in sequence — worker then
  reviewer — not one agent with two personalities.

## Common failures

- Trigger overlap. A new agent whose description matches the same moments
  as an existing agent makes dispatch a coin flip. Diff your description
  against every installed agent's before adding one. Arbitration rules —
  name one surface, most-specific-wins — and the `-engineer`/`-reviewer`
  naming taxonomy: `references/naming-and-triggers.md`.
- Kitchen-sink agents. One agent covering three domains has a description
  too broad to dispatch precisely and a body too long to obey. One domain
  per agent; compose via sequential dispatch instead.
- A missing `model:` key — the one most often forgotten, because Claude Code
  treats it as optional. This marketplace's validator does not.
- Unscoped tools. An omitted `tools:` line reads like a default but is
  actually a grant of everything, including write and shell access for an
  agent that only needed to read.
- Bodies that assume context. Every path, convention, and constraint the
  agent needs must be in the body or the dispatch prompt — it cannot see
  the conversation that spawned it.
