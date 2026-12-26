---
name: delegation-contracts
description: Use when spawning subagents, delegating via Task/Agent, writing an agent prompt, planning a fan-out, or reading a subagent report — prompt contracts, evidence-backed compressed returns, model/effort tiering. Owns HOW to phrase and verify the dispatch; WHAT to split is ccm-work:plan-before-code, and pricing parallel execution is ccm-work:parallel-planning.
---

# Delegation Contracts

A subagent knows only what its prompt says, and you know only what its
report says. Both are contracts — write them like APIs.

## Prompt contract

A dispatched prompt executes in a fresh context. The subagent has not
seen the conversation, the plan, or the previous card — everything it
needs must travel inside the prompt itself:

- **Absolute paths.** The agent's working directory resets between
  calls; a relative path is a coin flip. Name every file in full.
- **The task boundary.** State what to touch AND what not to touch —
  the scope lock. "Fix the parser in src/parse.py; do not modify tests
  or any other file" beats "fix the parser" every time.
- **Constraints and conventions.** Line budgets, naming rules, voice,
  formats the repo enforces. If a validator will reject it, the prompt
  must say so — the agent cannot infer house rules it has never seen.
- **The open choices.** A subagent cannot ask the user, so it never settles a choice. Paste:
  "A gap, contradiction or choice the user would notice is not yours: leave that part undone
  and return it under `QUESTIONS`, with the options and what each costs." What comes back
  there goes to the user as asked, with your recommendation; never answer it yourself.
- **The required return shape.** Say exactly what the final message
  must contain: format, per-item structure, length cap.
- **The done-when.** A bar the agent can check and cannot meet early:
  "every caller of parse() listed with path and line, past the length cap
  a count of the rest", not "find the callers". A vague bar is where a
  worker stops short. Standing: recorded — this plugin's
  `parts/task-runner/scripts/dispatch-lint.sh` looks for one only in a design, visual or copy prompt.
- **The closing instruction.** The final message is data for the
  orchestrator, not prose for a human. Say so explicitly, or you get
  an essay.

The test: paste the prompt into a fresh session with zero history. If
it cannot be executed as-is, the contract is broken — fix the prompt,
not the agent. Then lint it: `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/dispatch-lint.sh" <file>`
(stdin with no file) exits 1 naming each missing part it can see in the text — an absolute
path, a scope lock, a return shape, the closing data instruction. Standing: gate where run;
whether the scope is the right one, the constraints and the done-when stay judgment.
On a design, visual or copy prompt it also wants the user's own words, who it is for, a
reference and a done-when a reviewer can check (a fork inherits the first two), and flags fixed
copy, a typeface or medium the user never named, a ban list of four or more and a dictated
section list. `parts/task-runner/hooks/dispatch-check.sh` runs those checks on every Agent dispatch and sends the
first failing one in a session back once, then notes once (`CC_DISPATCH_LINT=off`).

A brief for an outside tool (design canvas, Codex, an image, 3D or video generator) follows
`references/external-brief.md`; `parts/task-runner/scripts/brief-lint.sh` scores it. What the
user has not chosen is asked before the brief goes out.

## Compressed returns

A subagent's report is consumed by an orchestrator deciding what to do
next, not a human enjoying narrative. Demand compression in the prompt:

- One line per finding — no paragraph per item.
- `file:line` pointers so every claim is jump-to-able.
- Verbatim quotes over paraphrase — a quote survives scrutiny; a
  paraphrase smuggles in interpretation.
- No prose introductions, no "I began by...", no summary of the
  summary.
- An explicit length cap, stated in the prompt, not hoped for.

In-repo exemplars to copy:

- **context-scout** — fixed 5-section report, one line per fact with its `path:line`.
- **code-reviewer** — ``path:line — severity — problem — fix — quote: `…` `` per finding.
- **transcript-miner** — typed one-liners, each with a verbatim quote
  and a confidence tag.

## Evidence-required returns

No claim without evidence: command output for anything checkable, a
verbatim quote for anything read. "Tests pass" is an assertion; the
last ten lines of the test run is evidence.

Put the verify commands INSIDE the prompt. The agent runs them and
returns their raw output; the orchestrator re-runs only what it
doubts — and always doubts a report that blames a sibling's file for
a failed check without quoting the output line that names it — a
worker's own output can name its own file. An agent that reports
"done" without evidence has not
finished — it has stopped. Send it back with the verify commands or
run them yourself, but never merge an evidence-free "done" into your
plan state.

## Model and effort tiering

Not every stage deserves the same brain:

- **Mechanical stages** — rename sweeps, format checks, inventory
  scans, grep-and-list — get low effort and cheaper models. The prompt
  defines the task; intelligence adds only cost and latency.
- **Verify and judge stages** — reviews, adversarial checks,
  acceptance judgments — get high effort. This is where cutting
  corners is expensive: a lazy judge approves broken work.
- **When unsure, inherit.** The session default exists for a reason; guessing a tier is worse than not setting one.
- **A pin on a Reasoning-class agent is a floor, not a ceiling** — dispatch it at `max(session model, its pin)`, never below the session; registry and rule in `references/role-floors.md`.

Tiering is per-stage, not per-run: one pipeline can dispatch a cheap
scout, mid-tier workers, and an expensive judge.

## Scout then fan out

Never fan out on a guessed work-list. A cheap read-only scout goes
first: it discovers the actual work-list — files, sites, targets —
and returns it as a list. That list defines the fan-out: one worker
per item, each worker's scope lock drawn from the scout's output, not
from the orchestrator's assumptions.

Blind fan-out fails in both directions: workers collide on files the
orchestrator did not know overlapped, and work is missed because
nobody was assigned the file the orchestrator did not know existed.
The scout costs one cheap dispatch and buys a correct partition.

Repos with a brain map (`.cc-artifacts/brain/INDEX.md`, older projects `brain/INDEX.md`): hand readers that path as an orientation prior — they verify touched areas themselves; stale map ⇒ trust code.

## Parallel writers

Reads parallelize freely; writes need proof of disjointness.

- Parallel agents that WRITE must have mutually disjoint file sets —
  proven disjoint from the scout's work-list, not assumed.
- When disjointness cannot be proven, isolate: give each writer its
  own worktree and merge afterward. Feature-branch worktree lifecycle
  lives in ccm-work:branch-completion (worktree-isolation guide).
- Read-only agents never need isolation — spawn as many as the work
  supports.
- **A cross-cutting property needs ONE tree-wide gate, run by the orchestrator after fan-in** — N scoped greps verify it nowhere, and a tree-wide command run mid-fan-out reports on a sibling's half-saved file, not on the runner's diff: `references/tree-wide-gates.md`.

The failure mode is silent: two writers touch one file, the second write clobbers the first, and no error is raised anywhere. (Honest limitation and Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Skill priming (authoring-time)

A delegated implementer writes stack code in a fresh context: none of the skills you
loaded, no `Skill` tool in a marketplace worker (a general-purpose delegate has one,
but is not told which skill applies), and a project-CWD glob misses an installed skill (CWD is the
user's project; skills live under `~/.claude/plugins/…`). A marketplace agent can still
self-locate one as a fallback, by the plugin-root rule in its own body (canonical wording:
`.claude/skills/authoring-agents/SKILL.md` in the marketplace repository, "Reaching a skill
from an agent"); a general-purpose delegate carries no such rule. Orchestrator priming stays
first: the orchestrator resolves and injects the path — for each
skill a card names in a `<skill name="…"/>` element, and each `bestpractices-skill:` in
frontmatter:

1. **Resolve** dir `<name>`'s installed `SKILL.md` — same-plugin
   `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md`, else the `installPath` of the plugin's
   enabled row in `claude plugin list --json` (user scope or THIS project's `projectPath`)
   + `/skills/<name>/SKILL.md`, else the cache dir whose VERSION segment sorts highest
   (`~/.claude/plugins/cache/*/<plugin>/*/skills/<name>/SKILL.md`, `sort -V` on that
   segment alone — `find ~/.claude/plugins/cache … | sort -V | tail -1` over the full path
   can pick an older version or another marketplace's copy; ccm-work's `parts/overseer/scripts/skill-path.sh` is the
   worked implementation), else repo `plugins/*/skills/<name>/SKILL.md` (dev). A name marked
   `(X guide)`, or a miss, is the file `skills/*/references/X/guide.md` in the same places. On miss:
   skip, never error.
2. **Inject**: `Read <abs-path> before writing; it is the authoritative best-practice
   source for this stack.`

The delegate Reads the file by abs path (CWD-proof) — the canonical skill stays the
single source of truth. Miss-floor: a card touching stack files but naming no skill gets
`Read any *-best-practices skill matching the touched files`; `/ccm-code:review` backstops.

## Portable discipline preamble

Execution discipline (halt / exact-verify / scope / defer / full-suite / evidence / code-shape / cost) is a
property of the dispatch, not the worker — a delegated specialist has no `Skill` tool
and cannot load an execution skill. Canonical text: `references/discipline-preamble.md`;
the orchestrator Reads it and pastes it **verbatim** into every dispatch, and it
**overrides the worker's own default procedure**.

## Anti-patterns

Each breaks a rule above: a context-dependent prompt; a prose-essay return; an evidence-free "done"; blind
fan-out; two writers on one file; one model for every stage. And **re-doing delegated work yourself**:
dispatching a search, then running it inline.

Who owns which fan-out rule: `references/fleet-and-apply.md`.
