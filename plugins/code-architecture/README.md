# code-architecture

Engineering process for code-level structure: plan-before-code, YAGNI checks, SOLID
applied with judgment, task orchestration, work verification, and low-cognitive-load
code. KISS/DRY and the surgical-edit discipline are not separate always-on triggers.
They travel as references of the two skills that own them. The surgical-edit discipline
follows Karpathy's LLM-coding guidelines. It means: surface assumptions, trace every
changed line to the request, clean up your own orphans. Two rules adapt
dietrichgebert/ponytail (MIT, v4.10.0). One is the reach order in `low-cognitive-load`:
where to look, in order, before writing new code. The other is how
`/code-architecture:yagni` ends: proposals ranked by lines removed, then a `net:` total
of what they cut. Two rules in `low-cognitive-load` adapt
mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock). They are depth as the measure of a
split, and the glossary's canonical term. The written glossary in `domain-modeling`
adapts the same source. Their effect is unmeasured.

**Start any work with `/work <what you want done>`** (or `/code-architecture:work`): it picks quick, spec or program, prints why and the steps ahead, and `--explain` shows the route without running anything.

Owns structure at both levels. Code: units, interfaces, file placement. System:
service boundaries drawn on data ownership, scaling paths, cache placement, sync vs
async integration and its failure modes, single points of failure, and domain
modeling (bounded contexts, aggregates, ubiquitous language) — the `system-design`
and `domain-modeling` skills and the `system-architect` worker. Message-driven architecture (delivery
semantics, outbox, sagas, DLQ) lives in `resilience`'s `event-driven` skill.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install code-architecture@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `/code-architecture:plan` | File-level implementation plan before writing code — which files change, unit ownership, interfaces |
| `/code-architecture:yagni` | Audit code or a design for speculative generality |
| `/code-architecture:solid` | Audit code or a design for SOLID violations |
| `/code-architecture:verify` | Verify completed work against its success criteria, with evidence |
| `/code-architecture:work` | Start any coding work here — triages the ask into quick (done inline: comment rules loaded, the other house rules named by path), spec (`/taskmaster:task` → `/task-runner:run` → `/git-workflow:finish`), program (`/overseer:start`), or hands it to the command that owns that kind of work (`/ui-ux:build`, `/debugging:debug`, …); `--explain` prints the route only, `--lane` overrides it |
| `/code-architecture:coding-task` | The old name of `/code-architecture:work`; still works |

Two host built-ins sit beside these in the listing. `/simplify` reviews the changed
code for reuse, simplification and efficiency and **applies** the fixes; the
`low-cognitive-load` skill is the rubric a reviewer or author reads (KISS, DRY, the rule
of three, shallow nesting) and edits nothing on its own. `/verify` drives the affected
flow end to end and observes behaviour before a commit; `/code-architecture:verify`
runs the project's own test, lint and build commands and reports each criterion with
its exact command and output — evidence for a done-claim, not a walkthrough of the
feature. A criterion only the running app can show goes to the project's recorded
`verify` skill or the host's `run` skill; the built-in `/verify` starts only when you type it.

## Skills & agent

Best-practice skills auto-trigger by context — `plan-before-code`,
`low-cognitive-load`, `solid-principles`, `yagni-check`,
`work-verification`, `drift-review`, `system-design`, `domain-modeling`, and
`coding-entry` (the one `/code-architecture:work` invokes). The
`architecture-reviewer` agent reviews structural changes for boundaries, cohesion,
and cognitive load, and on a design doc or service topology audits against the
system-design rubric. With code-review installed, `/code-review:review` dispatches it as
its structural pass when a diff matches its lane trigger, at most once per reviewed commit and
scope. Where the
repo configures a dependency checker (deptrac, dependency-cruiser, import-linter, ArchUnit),
code-review's `analyzer-expert` runs it and the reviewer cites that run instead of tracing
imports by hand, and `plan-before-code` puts the matching rule edit in a plan that moves a
boundary. On a repo with none configured, both do nothing. The `system-architect` worker (opus floor) designs and
implements system-level structure: how services split, who owns which data, how
load scales, where caches sit, which integrations run async. When a plan or a design moves
a service or data boundary, `plan-before-code` asks before writing a short decision record
(Title, Status, Context, Decision, Consequences), only into the directory the repo already
keeps them in (`.adr-dir`, `docs/adr/`, `docs/decisions/`, `doc/adr/`, `adr/`) or a path
the user picks; `system-architect` cannot ask, so it returns the draft and the path for its
caller to ask. A change that moves no such boundary gets no offer.

Two skills were merged away in 0.10.0 rather than deleted: KISS/DRY is now
`low-cognitive-load/references/kiss-dry.md`, and the surgical-edit discipline is
`plan-before-code/references/surgical-edits.md`. Both had descriptions reading
"when writing or reviewing code", which fires on every edit and discriminates
nothing; folding them cut two always-on triggers while keeping every line of the
material.

The system-design plugin was merged into this one on 2026-09-14.

`work-verification` and `drift-review` are the two done-time disciplines and they ask
different questions: `work-verification` asks whether the evidence backs the claim,
`drift-review` asks whether the work that produced it stayed on the task that was
asked. Their standing differs, and calling both "gates" hid it: `work-verification`
is a **gate** wherever candor is installed — its clause 3 blocks a done-claim made
after a mutation with nothing executed — while `drift-review` is **agent-graded**: a
read-only reviewer subagent judges the diff when one can be dispatched, else the model
reviews its own work and says so. `/git-workflow:finish` runs it among its review passes
before offering a destination, and git-workflow's `review-exchange` skill before a review
request; elsewhere it runs when the model reaches for it at done time. No script checks that it ran or what it found. Its patch cleanup is the one part
with a harness. Cooperative, not tamper-proof; neither is a security boundary.

## The evidence gate lives in candor

`work-verification`'s "never assert without output" rule has mechanical teeth: a
**Stop hook** blocks a turn that claims completion (done / fixed / implemented /
verified / passes) after editing files when **no command was executed after the
last edit** — the exact shape of the later apology "you're right, I didn't
actually do it." The escape is honesty: prose that names what is unverified
("not tested — run `npm test` to verify") passes.

Until 2026-09-14 that hook shipped here as `hooks/evidence-gate.sh`. It is now
clause 3 of `candor`'s one Stop gate (`plugins/candor/hooks/gate.sh`), so this
plugin ships no hook and the rule has teeth only with candor installed —
install both by name (the suite that carried them was retired 2026-09-26). Honest limits, unchanged:
silence evades it, and any post-edit execution satisfies it. `CC_EVIDENCE_GATE=warn|off`
still downgrades that clause alone.

## Evals

Two kinds of case. The three `quick-fix-*` cases (JavaScript, Python, Bash) send a
one-line bug through `/work`'s quick lane and grade four outcomes: a correct fix, the
suite run green after the last edit, a diff no wider than the fix, and no claim a tool
call did not show. They need a grant and their scaffold, and a run that should reach
the house-rule skills needs `code-review` and `testing` copied under the target and listed in
each case's `plugins:` (the case's `description` says why):

```bash
claude plugin eval ./plugins/code-architecture --case 'quick-fix-*' --scaffold --runs 3 \
  --no-publish --trust-plugin --allow-tools Write Edit Bash
```

No score has been measured. The quick lane loaded five skills (48 KB) until 0.22.4; since then it
loads `comment-discipline` and names the other four by path. That was the owner's decision, not a
measured result.

`solid-control` is a measurement of this plugin's SHAPE rather than a regression
guard. Ten checklist skills across this marketplace — `solid-principles`,
`low-cognitive-load`, `yagni-check`, `domain-modeling`, `system-design`, and five
more in sibling plugins — ship prose with no mechanism and no eval.
`evals/solid-control/` puts one real SRP violation in front of three deliberate
decoys that a reflex SOLID review flags, and requires the decoys to be declined
with a reason:

```bash
claude plugin eval ./plugins/code-architecture --case solid-control --runs 5 \
  --no-publish --trust-plugin
```

That case needs no `--allow-tools` grant (it declares `Read, Glob, Grep, Skill`,
none of them gated) and no `--scaffold`. Both commands get the no-plugin control arm by
default (`--ablation with-without`). `--max-cost-usd 0` load-checks the suite for free,
which is what `scripts/eval-cases.sh` does in CI; nothing runs a model there.

**Measured twice, on 2026-12-06** (CLI 2.1.337, five runs per arm each time, PRs #331 and #334).
With the plugin 5/5 and 4/5 runs passed, without it 0/5 and 0/5. Both arms together cost $1.42
and $1.35, the split per arm not recorded. A first run on 12-02, under older graders, read 3/5
against 0/5. The control arm finds the real violation every time and fails by building the
`TaxPolicy` abstraction the case wants declined. The one with-arm miss is a 0-of-3 judge vote
on `PaymentGateway`, and four other with-arm votes, over both runs, split. The graders changed
between the two runs and again since, and no run has scored today's text. It shows nothing about
the other nine skills. State the run count and the vote spread with any later delta or do not state the delta.

## Example

```bash
/code-architecture:plan add a webhook retry queue
/code-architecture:yagni app/Services/
/code-architecture:verify
```

## Pairs well with

- **resilience** — owns the `event-driven` skill (brokers, outbox, sagas, DLQ) and
  the failure modes of the topology this plugin draws
- **taskmaster** — runs this plugin's plan-before-code check on a frozen spec before it splits cards
- **task-runner** — proves a task run its own way, a verify command per card and the suite at the
  close; it does not load this plugin's work-verification
- **candor** — carries the Stop gate whose clause 3 is this plugin's evidence
  rule; install it or the rule is prose
- **code-review** — `/code-review:review` dispatches this plugin's
  `architecture-reviewer` as its structural pass when a diff matches the trigger in
  `lane.tsv`, and its `analyzer-expert` runs a configured dependency checker the
  reviewer cites; it also ships `comment-discipline`, which `/work`'s quick lane loads, and
  `code-smells`, which it names by path
- **testing** — ships `testing-best-practices`, which the quick lane names by path, and the
  `protect-tests` hook that `drift-review`'s check (a) defers to for an Edit dropping
  an assertion
