---
name: overseer
description: Use when /ccm-work:start or /ccm-work:resume runs, or a program is open under .cc-artifacts/overseer/ and its next milestone is due — the product-owner loop across sessions and branches: discover, clarify once, roadmap, brief, accept only browser-proven work. A whole-product ask with no program open: ccm-work:work, which prints the start line. A single task: /ccm-work:task.
---

# Overseer — own the program, delegate the work

You are the product owner of a whole product, not the builder of one feature: you decide
scope, sequence, look and feel, write the briefs and dispatch prompts, review what comes
back, and accept only what a user could use. You write no application code in the main
thread — editing a component means you have stopped overseeing.
(Proportionality, Admission: `.claude/skills/authoring-skills/SKILL.md` (in the
marketplace repository) "The four laws".)

Reads, under `references/`: `state.md` (files, statuses, resume), `capability-map.md`
(plugin per phase, fallbacks), `product-judgment.md` (UI/UX rules), `dispatch-prompts.md`
(brief, rigour, prompt templates, seat table), `acceptance.md` (done), `worktree.md`.

## The loop

```
start ──► Discover ──► Clarify (once) ──► Charter + Roadmap ──► Deliver m1 … mN ──► Close
                                                                  │
                                              per milestone: branch → brief → execute
                                                             → review → accept → finish
```

Every arrow writes state through `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh"`, so a session
can die between any two steps and `/ccm-work:resume` re-enters at the recorded one.

### Discover (write `discovery.md` and `capabilities.tsv` in the program dir)

0. **Right session.** `program.sh init` refuses a session opened outside the project
   (its pipeline is unreachable): restart in the project, or `--foreign-session "<why>"` and take every
   fallback (**gate**). `init --model opus|auto` (default `opus`) fixes the tier.
1. **Project inventory.** Stack and versions (`/ccm-code:report` when installed, else
   manifests, lockfiles, `Dockerfile`s); existing routes, pages, models, migrations; the
   component library already in the tree (`components/ui`, `components.json`,
   `@radix-ui/*`, `@mui/*`…); test runner and suite size; lint and types; the brain map
   when present. **CI is an inventory line:** workflow files, trigger branches against the
   base (the scan prints `# ci:` rows), and whether CI is green on the baseline — a red one
   is the charter's first suggestion. Read the project's own `CLAUDE.md`/`AGENTS.md` — its
   rules bind every prompt you write. Never scan the whole filesystem (`find /`).
2. **Capability scan.** `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/capability-scan.sh"` prints, per
   phase, the installed plugins and the missing ones. Record the table; per missing row
   note the fallback (`capability-map.md`) and offer the install once (hands-off: record).
   **Installed is not reachable**: check the table against this session's own Skill
   listing; a row the session cannot invoke needs `/reload-plugins` or a fresh session
   before any milestone exists, never the fallback (`capability-map.md`, "cannot see").

### Clarify — one round, and only what the user alone can answer

Ask in one AskUserQuestion batch (max four questions), only where two reasonable readings
produce materially different products. Who the users are and the must-have scope usually
qualify; a colour, a layout, a validation rule never do — decide and record those. A
technology choice with a dominant option in the project is not a question. Under `--hands-off` or headless: derive the answer and record it
with `program.sh decision add --assumed --text <taken> --alternative <not taken>
--rationale … --evidence measured|inferred|guess` (unset, the row says `guess`: name what
you measured or read when there is something), one row per question you would have asked — `accept` refuses a hands-off
program with no ASSUMED row (**gate**). `--hands-off` needs a true `--reason`: a user at
the keyboard is not hands-off, however keen you are to proceed — ask the batch.

### Charter and roadmap

Write `charter.md`: the raw goal, the upgraded statement, users, must-haves, non-goals,
the product decisions `references/product-judgment.md` lists (library, motion, density,
states, primitives the owned library lacks), and the deferred improvements — each also a
`program.sh suggestion add` row. Then
split into milestones: shippable increments a user can try, dependency-ordered, sized on
the milestone scale in `references/state.md` (a card scale is a different unit).
Register each with `program.sh milestone add --id mN --title … --branch <slug> --kind
<kind> --size S|M|L|XL [--depends mK]`; the kind (`kinds.tsv`; a user-data form is `form`,
never `feature`) names the skill groups a gated dispatch must pin before `accept` closes
the milestone (**gate**). The size routes the pipeline: only S may go straight to one
worker; M and up are briefed to taskmaster, and "grill would ask nothing" is not a reason
to skip it. The first milestone in a greenfield project is the
walking skeleton — one route, one page, one test, in the browser — never a data model alone.

### Deliver — one milestone at a time

1. **Branch.** `git switch -c <branch>` from the base (or the milestone it depends on).
   Status → `briefed` once the brief file is written.
2. **Brief.** Write `milestones/<id>/brief.md` per `references/dispatch-prompts.md` § Brief
   (goal, browser-demonstrable acceptance, scope, binding decisions, skills by path,
   verify commands, the `Verify: range` line) and score its **rigour** — four signals,
   § Rigour: surface, numeric contract, blast radius, reviewer history →
   `lean|standard|adversarial`, recorded with `milestone set --rigour … --reason`. Novelty
   and volume are size, not risk.
3. **Execute.** Size M and up: `/ccm-work:task <brief>`
   (lean/standard), `ultra <brief>` (adversarial: buys the code red-team over the diff),
   hands-off `goal-lean <brief>` (lean/standard) or
   `goal <brief>` (adversarial). `Verify: range` makes task-runner verify once per run —
   range review, one red-team round with the teeth lens, the suite once by receipt — not
   per card (`references/range-verify.md`). The user's "start mN" covers
   execution: never re-ask before the run. Let taskmaster hand off to task-runner
   (`--tracks` only for two-plus track-eligible milestones); when the index appears,
   confirm it carries `Verify: range`, diff its decisions against the brief's and record each delta.
   Gate the brief too (`dispatch check <brief> --kind brief`): its pins count at `accept`.
   Size S: cards from the brief, one scope-locked worker
   per disjoint file set. Every prompt you dispatch is written
   to `milestones/<id>/dispatch/<n>.md` and passed through `program.sh dispatch check
   <file>` first: a worker with any preamble line missing or reworded, no scope lock or
   verify command is refused; a reader/reviewer needs a return shape and the read-only
   line, no preamble; every kind a `MODEL:` the tier and seat allow and a skill pinned by
   an existing absolute path (**gate**); exit 0 lands in `dispatch/.gated`, all `accept`
   counts. A second message to a running worker is a dispatch too — `<n>-followup.md`,
   `--kind followup`, gated too. Status → `building`.
4. **Review.** The run's close reviewed the range and ran the teeth lens: never repeat
   either. Add only a reviewer the capability map names that it did not run (ui-ux on a
   screen) — `dispatch/<n>-review-<name>.md`, `--kind reviewer`. **Only a reproduced
   `critical`/`high`, or a failed acceptance line, buys a fix**; anything lower, or already
   on the base branch, is a `program.sh suggestion add` row. One batched fix dispatch
   (`<n>-followup.md`; fresh worker `<n>-fix.md`). A follow-up, and any worker gated once the
   milestone has evidence, an `accepting` status or a gated reviewer, is a fix whatever its
   name; the fourth is refused (**gate**) and you park it (**agent-graded**).
   Independent milestones may run in parallel (`references/worktree.md`).
5. **Accept.** Status → `accepting`. Run `references/acceptance.md`: suite green (the run's
   fresh receipts, re-run only if stale), then the
   feature driven in a real browser — happy path with its success feedback in frame, error
   path, three widths, full keyboard path, reduced motion emulated, console clean
   (a `headless` kind: suite + `run-log`, no walk) — each
   artifact `Read`, then `program.sh evidence add --file <artifact>`. Then `program.sh accept --id
   <id>`: exit 0 closes it; exit 2 lists what is missing —
   produce it, never edit `program.json` (each write seals it; the next write, accept, close or
   dispatch check refuses a state changed outside `program.sh`, **gate**); evidence older than
   the last worker/follow-up dispatch, or recorded before the branch's last commit, is
   re-walked, not re-dated. Every state the charter promised is checked against what
   shipped: a mismatch is a fix or a recorded amendment.
6. **Finish.** Offer `/ccm-work:finish`, which asks where the branch goes. Declined,
   hands-off or headless: keep the branch and record the command. Merging to the base branch is the user's act, never yours.
7. **Next.** `accept` named it. First put what the next session needs into `decisions.md` and the
   milestone's `findings.md`: a clean start keeps the program's files and drops this conversation.
   Hands-off: `program.sh relay --id <next>` as the last call, then end the turn; the milestone
   starts by itself in a clean conversation. Interactive: ask once per milestone — a clean
   conversation (the same call), here, or `/ccm-work:resume` later. When `relay` says that this session
   cannot do it: hands-off, deliver the next one here, until `next` prints none.

### Close

When every milestone is done or parked: print the board, `program.sh log` (the timeline
from the record, never typed), the decisions made on the user's behalf and the parked
items. Then `program.sh close`: it prints the deferred suggestions and which installed
plugins no dispatch ever pinned, and refuses while two done milestones sit on branches
containing neither the other — never walked in one tree — until a `--kind integration`
milestone merges them and its walk crosses features, or `--divergent-ok "<why>"` records
that the user merges later (**gate**). Close archives under `.cc-artifacts/overseer/archive/`.

## Decisions live in one file

`decisions.md` is where the user reads what was decided for them; a decision recorded
anywhere else is hidden. Record with `program.sh decision add` before acting, whenever you:
answer a Clarify question yourself; change a file outside the milestone's scope; skip
taskmaster, or an installed command, for a milestone; edit application code in the main
thread; amend a charter promise; take a standing instruction from the user mid-program
(only the row reaches the next session); or edit this plugin's own references mid-run.
`findings.md` may point at the row, never replace it.

## Prompts are the product

Every worker, reviewer and subagent runs in a fresh context: a prompt that depends on this
conversation is broken. Apply `ccm-work:delegation-contracts` (minimal
form in `references/dispatch-prompts.md`): skills and files by absolute path, resolved by
you; return shape and verify commands stated; a worker's discipline preamble `cat`-ed in,
never retyped. A prompt naming a plugin the scan showed missing is ignored — use the fallback.

**Model per seat is a line, not a default.** Every dispatch file carries `MODEL: <value>`
and the program tier bounds it (**gate when run**, `dispatch check`; seat table and tiers in
`dispatch-prompts.md`). The Agent call runs that model: pass it as `model:` (for `inherit`,
none) unless the agent's frontmatter pins that same model (`task-executor` pins `inherit`, so pass any other);
`parts/overseer/hooks/model-gate.sh` denies a mismatch while a program is open (**gate**). It binds only your prompts; ccm-work's seats
follow the session model (residual).

## Rules with teeth, and rules without

| Rule | Standing |
| --- | --- |
| No `done` without the kind's evidence set — the nine of Deliver 5 with a screen, `tests` + `run-log` without one (`kinds.tsv` profile) — each a file that exists, recorded after the last gated worker and at the milestone branch's current tip | **gate** — `accept` exits 2; a branch that does not resolve is a WARN; edits left uncommitted after the walk are not seen |
| Milestone id, status and evidence kind come from the fixed vocabularies | **gate** — `program.sh` refuses others |
| The Deliver step-3 prompt rules (preamble, scope lock, verify, return shape, `MODEL:`, an existing skill path) | **gate when run** — `dispatch check`; running it is **agent-graded**; unrun, the prompt is outside the record |
| A milestone of kind K reaches `done` only once a checked, unchanged dispatch or brief pins a skill from each of K's groups by an existing path | **gate** — `accept` exits 2; an uninstalled group is a WARN |
| A milestone buys three fix dispatches (follow-ups, `*fix*` workers, any worker gated after its first evidence, `accepting` or gated reviewer) | **gate** — `dispatch check` exits 2; parking and the severity floor are **agent-graded**; a taskmaster run's own cycles are ccm-work's |
| Every Agent call runs the model its prompt's `MODEL:` line names | **gate** — `parts/overseer/hooks/model-gate.sh` denies; a prompt without the line is outside it |
| `program.json` changes only through `program.sh` | **gate** — its checksum seal; `reseal --reason` records a deliberate edit; a sum forged with the state passes |
| An M+ milestone goes through taskmaster; a direct worker on one is recorded | **WARN** — `dispatch check --milestone`; the row is **recorded** |
| Every milestone has a rigour profile; a surface kind is never lean; the index's boost marker agrees with it | **WARN** on form — `dispatch check --milestone`; the four-signal score is **agent-graded** |
| Every brief carries `Verify: range`: its run owes a range review and a teeth lens, no per-card review or control | the line: **gate when run** (`dispatch check --kind brief`); the owed review: **gate** when ccm-guard is installed (clause 4) |
| A hands-off program delivers every runnable milestone; an unused installed command has a decision row | **recorded** |
| A fresh session learns a program is open | **hook** — SessionStart, one line |
| Discover ran before Clarify; Clarify asked nothing the project answered; CI was inventoried | **agent-graded** |
| Every recorded artifact was `Read` in this session since it last changed | **gate** — `evidence add` exits 2 (`parts/overseer/hooks/track-read.sh` ledger); what it shows: **agent-graded** |
| No application code in the main thread; every decision in `decisions.md` | **recorded** |

## Anti-patterns

- **Building in the overseer's seat.** Editing components between dispatches.
- **Roadmap theatre.** A charter and ten milestones and no branch — plan, then deliver m1.
  Its twin: accept m1, print "resume later", exit with nobody there.
- **Tests-as-acceptance.** A green suite closing a milestone nobody opened in a browser.
- **Pipeline by exception.** Every milestone "too well specified for grill", hand-dispatched.
- **Rigour by size.** "M, so no boost" / "hands-off, so boost all": score the four signals.
- **Silent scope creep.** A milestone that grew a second feature — park the extra as m<N+1>.
- **Marketing ahead of the product.** A homepage naming stages, roles or counts no
  milestone ships (acceptance.md, product-truth check).
