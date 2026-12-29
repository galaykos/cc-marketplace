---
name: code-redteam
description: Use when a /ccm-work:run run closes and its code must be red-teamed before trust: the test-teeth lens once on every range run; on a boosted (ultra/goal) run the full panel, three blind refuters plus a completeness critic, at each milestone and at the end. It attacks the shipped code, not the spec or cards. An ad-hoc diff: /ccm-code:review.
---

# Code Red-Team

The ultra/goal boost red-teams the *input* — the spec and the task cards — hard, then
ships the *output* code unexamined. A card that verified green locally can still carry a
subtle defect the per-card verify never exercised. This skill closes that gap: it points
an independent adversarial panel at the produced diff, the same way the ultra-assess boost
red-teams its own findings before returning them.

## What this skill composes — do not reimplement

This skill only supplies the target (the code diff), the lenses, and the reopen rule. Read
`ccm-work:verification-panels` and reuse it wholesale:

- **Refuter voting** — N independent skeptics, each told to REFUTE, diverse lenses.
- **Completeness-critic** — a closing pass asking only "what defect was never looked for?"
- **Loop-until-dry** — repeat rounds until two consecutive rounds surface nothing new, capped at 3 rounds whichever comes first (the cap is owned by that skill, not re-derived here).

Do not re-derive the voting, independence, or dedup discipline here. If you find yourself
writing panel logic, stop — it exists in that skill; this one only wires it to the code.

## The target: the produced code diff

The panel attacks code, not prose. Get the exact slice from the harness:

```
"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/code-redteam-diff.sh" --base <base-ref> [--paths <glob>...]
```

`--base` prints `git diff <ref>..HEAD`. The base is INCREMENTAL: each milestone-boundary
pass uses `--base <previous-boundary-ref>` — the ref recorded when the previous boundary
pass ran (run-start for the first milestone) — so the panel attacks only the NEW
milestone's diff instead of re-reading code an earlier boundary already cleared. Record
`git rev-parse HEAD` at each boundary as the next pass's base. The single FINAL completion
pass keeps the run-start ref as its base — one whole-run backstop sweep so nothing slips
between boundaries or through a cross-milestone interaction. Scope with `--paths` when only
part of the tree was in play. Feed that diff, verbatim, to every refuter. Never let a
refuter reason about the spec instead of the code; the whole point is to examine the
deliverable the input-side red-team skipped.

## The N=3 refuter panel — diverse lenses

On a range run with no boost, spawn one refuter with lens 3 below, its prompt
opening `RT-LENS: teeth-<HEAD12>`, for one round (task-execution
`references/range-verification.md` § At close). The three-lens panel, the critic and the
repeat rounds are for a boosted run.

On a boosted run, spawn exactly three blind refuters over the diff, independent (no refuter sees another's
verdict), each handed the same diff but a DIFFERENT attack lens.

**N is fixed** while `verification-panels` sizes N to radius — that skill's one blessed
exception, not an invention: N is the lens count, so 2 deletes a lens, and a small diff
still hides what that lens alone hunts. `reduction-record.sh --kind redteam` records a
degraded run (no dispatch mechanism at all — see § Inline fallback), never a sized-down panel.

**Coverage markers.** Each refuter's prompt opens with `RT-LENS: <lens>`, the critic's
with `RT-CRITIC: <ref>`. `parts/task-runner/hooks/rv-observe.sh` records those dispatches; ccm-guard's Stop gate
(clause 4) refuses a clean stop on a boosted run whose panel is short — three lenses and one critic,
or a recorded degradation. A call counts as one agent: one carrying an `RT-LENS` line is that lens,
so keep lens markers out of the critic's prompt (standing: recorded). The count itself: gate.

**Tier — the caller supplies it.** This skill never reads `00-INDEX.md`; the caller
(`task-execution`, or `track-orchestration` on the tracks path) passes the **already
resolved** `(model, effort)` in, so `auto` is resolved before it reaches here per
task-execution's `references/boost-execution.md`. Dispatch the refuters **and** the
completeness-critic with those values as `model:` and `effort:` parameters on either path;
pass `effort:` to the Agent tool only if it lists that parameter (`verification-panels`
`references/dispatch-tier.md`, which owns this rule). Absent a supplied tier, run native rather than guessing.

The lenses:

1. **Correctness** — does this code do what the card claimed? Hunt off-by-one, wrong
   branch, unhandled return, broken invariant, silent data loss.
2. **Security** — injection, unvalidated input, secret exposure, unsafe deserialization,
   auth/authz gaps, path traversal in exactly these changed lines.
3. **Does-the-test-have-teeth** — would the verify command actually FAIL if the code were
   wrong? Hunt asserts that can't fire, mocks that swallow the real path, a test that
   passes against a deliberately broken implementation.

Each refuter is prompted to disprove the code's fitness, with "defect present" as the
tie-break when uncertain — the adversarial framing from verification-panels. Identical
lenses share blind spots; the three lenses above are chosen so a defect one lens is blind
to, another catches.

## Discovery, not majority vote

This is a DISCOVERY task, so the arithmetic is different from a single contested claim:

- **Any evidence-backed refuter defect is a finding.** A real defect surfaced by only 1 of
  the 3 refuters is NOT voted away — the other two were simply looking through a different
  lens. Absence of a second vote is not counter-evidence.
- **Majority voting applies only to adjudicating one contested claim** — when refuters
  disagree about whether a specific named defect is real, spawn a refuter round on THAT
  claim and let the majority-refute rule from verification-panels settle it.
- **Dedup against everything SEEN** every round, via the harness:

  ```
  ... | code-redteam-diff.sh --dedup <seen-findings-file>
  ```

  It removes any finding whose `file:line` plus normalized title already appears in the
  seen file, printing only novel findings. SEEN means seen, not accepted — carry every
  finding forward, refuted ones included, or a refuted defect resurfaces each round and the
  loop never converges (verification-panels § loop-until-dry).

## Confirmed findings reopen cards — fresh budget

The panel's vote is not the last word: open the cited lines first. A confirmed critical or high
defect that a card's own files and criteria cover is unfinished work, not a note in a report: it
reopens the specific card(s) whose code carries it. Every other finding, whether a medium, a low or one
the cited lines disprove, waits for the user before the close (task-execution
`references/run-close.md` § The findings you did not fix); you drop none. Crucially, reopening grants a **fresh, bounded 3-cycle budget** — the reopened
card does NOT inherit the per-card cycle ceiling it already spent producing the defective
code. Red-team is a distinct phase; its findings buy a new bounded attempt, not a
zero-budget dead end. That fresh budget is itself capped at three cycles so no unbounded
loop opens: three failed fix cycles on the reopened card halts it with the evidence, same
as any other task.

Map each finding to the narrowest card that owns the touched lines. One that spans no single card's
scope would be a new card, and adding work to the run is the user's call: propose it with its files,
its size and what leaving it out costs, and append it only on their yes. Never a silent edit.

## Inline fallback — only with NO dispatch mechanism

The fallback trigger is **no dispatch mechanism at all** — neither the `Workflow` tool nor
the Agent tool (`verification-panels` § A panel verdict is a claim about process owns this;
do not re-derive it). A missing `Workflow` tool is NOT the trigger: the Agent tool is a real
dispatch path, so with it present the three refuters and the critic spawn as separate agents
and the panel is real, tiered as above.

With no mechanism at all (headless, cron, a refused budget), do not skip the red-team by your own choice. Run one inline
single-agent code-redteam pass over the same diff from the harness: one agent walks the
three lenses in sequence, records evidence-backed defects, and dedups them via
`--dedup`. A code red-team always runs — but the degraded pass is NOT the panel and must
not be reported as one: no "refuters", no "panel", no "verified". Its report header says
**"inline heuristic pass — single model, uncorroborated"** (the independence that makes
refutation mean something did not exist). A skipped red-team is a silent regression,
never an option; an unlabeled degraded one is a false claim, equally never an option.

Closing the run on that pass is a lowered check, so the user decides: accept the inline pass (the
run closes; nobody independent looked) or leave the run open until agents can be dispatched. On
their yes, or in a hands-off run, record it: `parts/task-runner/scripts/reduction-record.sh --kind redteam --id <ref>
--reason "<why>"`. That record is what lets the gate accept a short panel, and what makes
the report's disclosure mandatory rather than optional. No answer: the run stays open.

## When it fires

This pass is wired and active whenever `00-INDEX.md` carries an `Ultra:`/`Goal:` marker
(not a `Goal: true (boost=off)` one — goal-lean declined the boost, and the completion gate
does not count a panel for it):
task-execution runs it at each milestone boundary with `--base <previous-boundary-ref>`
(only the new milestone's diff), and once before the completion gate with the run-start
ref as the whole-run backstop; track-orchestration runs it once on the merged branch. On a
range run with no boost, `boost=off` included, it runs once, at close, with the test-teeth
lens alone. On a per-card run with no boost it does not run: each card had its negative control.

## Anti-patterns

Each breaks a rule above: red-teaming the spec while the code ships unexamined; majority-voting
a 1-of-3 evidence-backed defect away; deduping in memory instead of via `--dedup` against the
seen file; reopening a card at zero budget; letting "panels unavailable" mean no red-team ran.
