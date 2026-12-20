# approaches

This plugin weighs solution approaches before non-trivial implementation. It sets out 2-3
structurally different approaches and compares their trade-offs. Then it commits to
one, with a stated kill-trigger: the condition that would make you drop it. A change that
reworks existing code can instead get a blind opinion round. Four `opinion-lens`
personas argue it in parallel: Standards Purist, Quality-over-Speed,
Pragmatist-Minimalist and Skeptic-Investigator. A strategy catalog backs the choice,
each strategy mapped to the risk it beats:

| Strategy | The risk it beats |
| --- | --- |
| tracer bullet | the parts might not connect |
| walking skeleton | the project might never deploy |
| spike | unknown tech or API |
| strangler fig | a legacy replacement stalls |
| inversion | high stakes, unclear failure routes |
| Polya | a genuinely hard problem, stuck |

`/approaches:consult` gives a blind second opinion at or above the session tier when you are stuck or
about to do something irreversible.
Claude Code's `/advisor` (present by 2.1.117; on Claude Platform on AWS since 2.1.300) overlaps it: a server-side stronger model
consulted from inside the session's conversation. Consult keeps three things the advisor
does not do: a blind, facts-only brief (`scripts/brief-lint.sh` rejects leaning phrasing when the skill runs it; nothing forces the run),
a read-only investigation of the repo by the consultant itself, and the
irreversible-command nudge. Whether the consult agent earns its place is open: no control-arm
run has shown a blind brief beating the anchored advisor on the same stuck moment. If one
shows it does not, the consult agent is a duplicate and only the nudge earns its place.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install approaches@cc-plugins-marketplace
```

## Commands and skill entries

Four of these are `commands/*.md`; `build-vs-buy` and `consult` are SKILLS invoked
the same way (`/approaches:<skill>`), which is why they carry no command file. The
row shape is identical to a reader and the distinction matters only when editing.

| Entry | What it does |
|---------|--------------|
| `/approaches:compare [task]` | Compare 2-3 structurally different approaches to a task — trade-off table, pick, kill-trigger — before any implementation |
| `/approaches:opinions [task]` | Deliberate a task's shape as a blind panel — four parallel opinion-lens personas argue it, synthesized inline to one pick + kill-trigger — before any implementation |
| `/approaches:build-vs-buy [capability]` | Build-vs-buy check before implementing a capability — existing-solution search, health table, take/wrap/write verdict |
| `/approaches:rollout [feature-description]` | Rollout plan for a feature about to ship — flag strategy, compatibility window, exposure stages, rollback trigger and path |
| `/approaches:pattern [problem-description]` | Suggest (or reject) a design pattern for a described problem |
| `/approaches:consult [topic]` | A blind second opinion at or above the session tier, at a key moment — stuck debugging (from the second failed cycle) or an imminent irreversible action. Facts-only brief, `scripts/brief-lint.sh` rejects leaning phrasing when run (recorded that it runs; nothing forces the run); returns a Take, Risks and one Alternative. Advice only — never blocks, gates or edits |

## Example

```bash
/approaches:compare add rate limiting to the public API
/approaches:opinions migrate the session store from files to Redis
```

## Hooks

| Event | Script | Does |
| --- | --- | --- |
| `UserPromptSubmit` | `hooks/remind.sh` | build-vs-buy nudge when one clause of the prompt carries a making verb and a commodity-capability noun, silent when it names the provider already chosen ("our payment gateway"); `decide` phase, stands down once the arc has moved on |
| `UserPromptSubmit` | `hooks/consult-remind.sh` | one advisory line naming `/approaches:consult` on an irreversible-command token (`rm -rf`, `reset --hard`, `drop table`, `migrate:fresh`, `force push`, `delete all`) or a repeated-attempt phrase; `any` phase — a guard, not a step. On the repeated-attempt phrases `debugging`'s reminder outranks this one (arcRank 10 against 20), so where both match, the debugging nudge is the one guaranteed to speak — matching the lane edge that has `consult` yield to `systematic-debugging` |
| `SessionStart` (compact) | `hooks/compact-recovery.sh` | re-injects the deliberation marker after a compaction so a settled shape is not re-deliberated |

The consult nudge only suggests the command; it may repeat on later matching
prompts, and ignoring it is always legitimate. The consult itself dispatches a
subagent at or above the session tier — a spend decision, which is why this plugin is installed by
name rather than in any any-project default.

`CC_AUTOPROCEED=on` lets a deliberation take its own pick without asking. It is off unless you
set it, and a hands-off `goal` run does the same.

## Pairs well with

- **code-architecture** — hands the chosen approach to a file-level plan before coding
- **taskmaster** — deliberation steps aside when the grill/brainstorm pipeline already owns the task
- **debugging** — owns the stuck moment at three failures; `/approaches:consult` is the cheap exit one cycle earlier

## History

The `build-vs-buy`, `estimation`, `rollout`, and `design-patterns` plugins were
merged into this one: their skills (build-vs-buy, rollout-planning,
pattern-selection) now ship here, their commands live on above, and
build-vs-buy's UserPromptSubmit reminder hook moved over intact — it now nudges
toward `/approaches:build-vs-buy`. Nothing was dropped in the merge itself; the
`estimation` skill and its `size` command were removed later, on 2026-09-22.

The fresh-take plugin was merged into this one on 2026-09-14: `/approaches:consult` composes a
facts-only brief and dispatches the blind `consultant` agent (at or above the session tier,
read-only) at the two key moments — stuck after repeated failed fixes, or one
keystroke from something irreversible — and its `hooks/consult-remind.sh` nudge
on irreversible-command tokens came with it. Both are `decide`-phase blind second
opinions, the same shape as the opinion panel; the plugin boundary carried nothing.
