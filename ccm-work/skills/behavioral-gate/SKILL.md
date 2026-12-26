---
name: behavioral-gate
description: Use during run completion (and the tracks merged-branch final gate) — actually runs the produced artifact: test suite via a real runner plus a smoke of each shell entrypoint, not just re-linting.
disable-model-invocation: true
---

# Behavioral gate

A green run should mean the produced code *works*, but "whatever the repo defines" is often,
for a freshly generated subtree, a static linter (JSON shape, frontmatter, line budgets)
that never executes a single line of the new code. So an SSRF guard that fails open, a
documented flag that is a silent no-op, and a test suite that collects zero tests all pass
a fully green suite. At completion this gate **runs the artifact**, and refuses to certify
code it could not exercise.

## The three-gate defense

This gate is the completion-time layer of a three-part defense against green-that-proves-
nothing; it is deliberately not the whole thing:

1. **Author-time (`ccm-work:verify-teeth`).** Blocks a weak Verify *line* before code
   exists — the cheap first filter.
2. **Per-card runtime (negative-control, in `task-execution`).** On a range run
   no card gets one: the close's teeth-lens red-team round stands in. On a per-card
   run it proves each card with a
   resolvable target and an automatable verify — on every dispatch path (inline, delegated,
   parallel-group, and tracks, plus the crew fix-loop re-check on directly-dispatched
   cards) — goes RED against a targeted feature disable,
   that the check discriminates. The residual exempt classes (manual/visual verify lines, an
   unresolvable `--target`) are skipped on the user's yes, not proven here, and lean on this gate.
3. **Completion runtime (this gate).** Runs the whole produced artifact once at the end —
   the suite is non-empty, the code executes, entrypoints and their flags actually do
   something.

Layers 1–2 are per-card and can be skipped; none substitutes for the others.

## Where it runs

- **Serial completion protocol** — as an added gate alongside the full check suite, never
  replacing it. The suite catches lint/type/build regressions; this catches "the new code
  never ran."
- **Tracks merged-branch final gate** — on the merged run branch, so the integrated result
  of all tracks is exercised, not just re-linted (see `track-orchestration`).

Invoke the shipped script (the authoritative logic) in background Bash with `timeout: 7200000`, or CLI 2.1.285+ may stop it at 30 minutes:

```
"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/behavioral-gate.sh" --isolate --changed "<the run's touched files>" \
  [--entrypoint <bin> ...] [--differential 'flag::with::without' ...]
```

`--isolate` is the isolation: the script makes a worktree of HEAD under the repo's
gitignored `.cc-artifacts/task-runner/iso/`, where a container mounting the repo sees it,
checks it exists and is not the live tree, and refuses with exit 3 otherwise. It links
`vendor`/`node_modules`, builds `.env` from the tree's own `.env.example`, `.env.dist` or
`.env.sample` (else an empty one, so a loader walking up never reaches the live `.env`), and
removes the worktree on exit. Commit first, because it tests HEAD. Never hand-build the checkout
with `cd /tmp/…;` chains, and never copy or `key:generate` a `.env`: a failed `cd` sends
the rest of the chain into the live repo. Laravel takes test env from `phpunit.xml`, and
`--isolate` exports `APP_KEY` for the process only. `--in-place` is for a caller that is
already in a disposable copy. With neither flag, the script refuses inside a registered
run's live tree.

## What it does

1. **Classify.** Resolve a test runner for the touched-file languages. If none resolves and
   only non-executable/doc types were touched, exit 0 labeled `no-executable-surface` — an
   honest lint-only run, not a failure. A shell script is not a doc type: a shell-only diff (`.sh` files,
   docs at most) needs `--runner '<harness>::<empty-regex>'` or ends `no-behavioral-coverage`. A `.sh` beside a file
   whose runner resolves (a `.py` with pytest) is not run by the gate: the verdict is that suite's, so cover the
   script there or add a `--runner` for it. Otherwise the run needs behavioral coverage. The
   classifier is objective (runner detection + file type), never author discretion, so a run
   cannot dodge the gate by declaring its untested code "lint-only".
2. **Own-tests.** Run the resolved runner non-interactively in that worktree, under a hard
   timeout (`BEHAVIORAL_GATE_TIMEOUT`, default 1800 s) within `BEHAVIORAL_GATE_TOTAL` (6600 s, inside the
   host's 2 h; a run it cuts is `unverifiable-suite`; where the host sets no limit, CLI 2.1.288+ outside `-p`,
   SDK, CI and cloud, raise it, e.g. `14400`; ccm-guard's stop hold (a gate) follows the deadline the script writes). Apply per-runner **empty-detection**
   (see `references/runners.md`): an empty or zero-collected suite is `empty-suite` (exit 2),
   not a pass. A runner that exposes no empty signal **fails closed** for a code-producing
   run — silence is never a pass. A suite that ran tests and exited non-zero is `failing-suite`
   (exit 2) whatever count it printed, a coverage
   threshold or a linter chained after the suite included: the log then says no failing test
   was named and quotes the line naming fail, error or a threshold, else the last line
   (standing: gate). So is a red run behind a wrapper (a package.json script, `--runner`,
   `--runner-for`) that exits 0, when the output holds the runner's own red summary (standing: gate).
3. **Zero-check.** A run that needs coverage but ships no runnable own-test exits 2
   `no-behavioral-coverage`, with or without `--entrypoint`: a `--help` smoke proves the binary starts, not that
   the change works, so it adds to a suite and never stands in for one. An opaque-only diff (a `.sh`, or a type no
   runner resolves, docs at most) needs `--runner` (standing: gate).
4. **Entrypoint smoke.** Each shell-executable entrypoint is invoked in its declared
   non-destructive form and asserted non-error (`entrypoint-error` on crash). For each
   declared affordance, a **differential** check runs the entrypoint with and without the
   flag and asserts the observable output differs — a no-effect flag is `dead-affordance`
   (exit 2). "Assert not error" alone cannot catch a no-op flag; the differential can.
5. **Honest report.** A markdown command/skill entrypoint is not shell-executable; the gate
   reports `not-shell-smokable → routed to B2/review` and continues — never a silent pass.

## Exit contract

| Exit | Meaning | Completion action |
|------|---------|-------------------|
| 0 | covered (every suite ran tests and exited 0), or honest `no-executable-surface` | gate passes |
| 2 | `failing-suite` / `empty-suite` / `no-behavioral-coverage` / `unverifiable-suite` / `entrypoint-error` / `dead-affordance` | block completion (one recorded exit, below) |
| 3 | usage | fix the invocation |

## No runner in the project: the recorded exit

`no-behavioral-coverage` has one exit that is not "write the tests": a changed language has
**no test runner in the project at all** — React files in a repo with no JS runner, say. A
measured run with ~40 such files could close only by deleting `active-run.json`. Closing
without that proof is the user's call (task-execution `references/run-close.md` § Both completion
gates): add a runner and tests, or close with the new code never run. No answer: record nothing, and
the run stays open. On their yes to closing, against the HEAD the gate ran on:

1. `"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/reduction-record.sh" --kind coverage --id bg-$(git rev-parse HEAD | cut -c1-12) --reason "<which files, why no runner>"`
   — inside a registered run, a PreToolUse hook (`rv-consent.sh`) notes the record to the user
   and to you as it is written. It does not block, so the asking is yours.
2. Close the run with `parts/task-runner/scripts/close-run.sh` (task-execution `references/run-close.md` § The close), as for a green gate.
3. Name `bg-<HEAD12>` and its reason in the closing report.

ccm-guard's completion gate accepts `no-behavioral-coverage` only with that record for that
HEAD. It is a disclosed reduction, not a pass: the new code never ran. A project that HAS
a runner, and changed code with no tests for it, is not this case — write the tests, or
declare `--runner` (`--runner-for <lang>` replaces a built-in one). Standing: gate (with ccm-guard installed) for the record; the reason is
model-authored and unchecked.

## Worked example

A run generates a plugin whose `test` script is `vitest run` over a directory with no test
files. Vitest exits 0 ("no test files found"), so the repo's full suite is green and the run
reports 13/13 cards done. The behavioral gate classifies the run as needing coverage (`.ts`
files touched, a runner resolves), runs the suite, applies empty-detection, sees zero
collected tests, and exits 2 `empty-suite`. Completion is blocked with the artifact path —
the false-green is caught before the run closes.

## Under ultra-goal (hands-off)

A behavioral-gate failure **parks-and-stops** — it is never auto-taken. A hands-off run does
not close on a green that the gate contradicts; the failing label + artifact path is
surfaced for the operator.

## Enforcement — the Stop hook, and the honest residual

The completion protocol runs this gate, and `parts/task-runner/scripts/close-run.sh` writes the pass to
`.cc-artifacts/task-runner/gate-pass.json` once the verdict for HEAD allows it. ccm-guard's **Stop
hook** (clause 4 of its `parts/candor/hooks/gate.sh`, so the gate has teeth only with ccm-guard
installed) reads that record: for a run that registered itself
(`.cc-artifacts/task-runner/active-run.json`, written at run start per task-execution `references/run-start.md`), it
refuses a clean stop unless a gate pass is recorded for the current HEAD — a hard block
unless `TASK_RUNNER_STOP_GATE=warn` is set. Per-card negative controls (layer 2
above) are counted there too: with records in `.cc-artifacts/task-runner/nc/`
(`negative-control.sh --record-dir` writes `nc-pass-*` mechanically, documented skips
`nc-skip-*` plus a `coverage-nc-*` reduction the closing report must name), fewer records
than done cards refuses the clean stop.

Standing: gate for what it reads, unenforceable for the rest — the hook is a *records*
check, never executes the produced tests, and fails open for a run that writes no
`active-run.json` or no `nc/`; a record could be forged (`rv-consent.sh` notes a hand-written rv/, rt/, bg/ or nc/ record, never blocks it), a skip reason is
model-authored, and a non-index run records no card counts, so card-completeness never
fires for it. It closes the honest-but-forgetful skip, not deliberate evasion. (Honest
limitation law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)
