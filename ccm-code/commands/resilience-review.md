---
description: Review code or a design for runtime-quality gaps. Covers failure modes (timeouts, retries, degradation), error handling, concurrency hazards, observability, performance hotspots, cache correctness, event-driven delivery. One line per finding; --concern narrows to one rubric.
argument-hint: [path-diff-or-design-doc] [--concern failure|errors|concurrency|observability|performance|events|all]
---

Review the target in $ARGUMENTS against the rubrics below — audit it, do not rewrite it.

Parse `--concern <name>` (also `--concern=<name>`) out of $ARGUMENTS first; the remainder
is the target. The names and the skill each loads:

| `--concern` | skill | what it audits |
|---|---|---|
| failure | `resilience-design` | timeouts, retries with backoff and idempotency, circuit breaking, degradation, backpressure, delivery semantics at every process boundary |
| errors | `error-handling-design` | empty or over-broad catches, swallowed exceptions, message-string branching, missing cause chains, internals leaking to users |
| concurrency | `concurrency-safety` | check-then-act races, missing idempotency on retried paths, unguarded parallel writes, locks without TTL or fencing |
| observability | `resilience-design`, its `references/observability-design/guide.md` | unstructured logs, missing correlation IDs, secrets in logs, silent catch blocks, cardinality bombs, dishonest health checks |
| performance | `performance-tuning` | N+1 queries, missing indexes, chatty I/O, payload and bundle size, render-blocking resources, Core Web Vitals, cache invalidation / stampede / staleness |
| events | `resilience-design`, its `references/event-driven/guide.md` | broker and topic design, schema versioning, outbox, sagas, DLQ, consumer idempotency |

An unknown name aborts with one line printing that list. `--concern all` loads every rubric.

1. Determine scope from the target — a file, directory, diff/branch reference, or design
   document. If empty, default to recent changes (`git diff` against the merge
   base); when nothing differs, ask which commits to read, recommending the last one
   (no answer: say so and stop).

   **Diff risk score, inform only.** When the scope is a diff (a branch, a ref, or the
   default recent changes), run `bash "${CLAUDE_PLUGIN_ROOT}/parts/resilience/scripts/diff-risk.sh"` from the
   repository and print its table before the findings. It scores each touched file from
   its git history: reverts, fixes, and a fix soon after a change. It reads the checked-out
   HEAD and working tree, so add `--base <ref>` only with the base side of the target
   (`<ref>` of `<ref>..HEAD` or `<ref>...HEAD`, or a bare commit sha); the checked-out
   branch and the default take no flag. When the target is another branch, or a range
   ending at one, skip the score and print `Not checked: diff risk (target not checked out)`.
   Read the top-scored files with extra care in the deep pass.
   The score never blocks, never skips the triage below and never changes which rubrics
   step 3 loads; a non-zero exit prints its one line and the review goes on. Standing:
   **recorded** for the extra care, which no check reads back.

2. Run a triage pass before the deep read. The short lane is a conjunction: a change that
   is single-file AND purely mechanical (a rename, a move, a format) AND clear of every
   risk clause below may stop at a one-line verdict that says the deep pass did not run. Ask:
   stop there (Recommended: a mechanical change leaves a second read little to find) or run the
   deep pass. Any doubt is the deep pass, and so is no answer. Treat the change as risky and
   take the deep pass when it touches auth, data, migrations, concurrency, hot paths,
   queries, caching or the render path, OR spans more than 5 files, OR exceeds 300
   changed lines (a NEW file counts its full length as changed).

   **Ask when the scope is wider than these rubrics.** If the resolved scope contains
   files outside them (a file that touches none of the six surfaces the
   `--concern` table names), ask which review they want: the WHOLE scope through
   `/ccm-code:review` (Recommended: one pass that loads every matching stack skill, with the
   rubrics here the diff selects, and reports nothing twice; it takes longer), or only these
   rubrics here, with the other files named under `Not checked`. On the first, hand the scope
   over with anything the user said about fixes, and stop; never run both, which is what
   produces duplicate findings. No answer, headless, or called by another command: these
   rubrics, as asked. An explicit `--concern` skips the question: the user picked the rubric.

3. Choose the rubrics. With `--concern`, load that one skill from this plugin and nothing
   else; for a rubric that is a guide, Read `${CLAUDE_PLUGIN_ROOT}/skills/resilience-design/references/<guide>/guide.md`. Without it, load `resilience-design` always, then add each other skill whose
   surface the scope actually touches — catch blocks or custom error types load
   `error-handling-design`; shared state, retried operations or locks load
   `concurrency-safety`; log, metric, span or health-check calls add
   the `observability-design` guide; queries, caches, bundles or the render path load
   `performance-tuning`; producers, consumers, brokers or outbox tables add
   the `event-driven` guide. Name the
   loaded set in the Checked line of step 6; a rubric not loaded is `Not checked`, with
   the reason being that its surface is absent from the scope. Apply each loaded skill's
   checklist across the scope — cite the skill's rubric, do not restate it here.

4. Report findings one line each, sorted by severity (critical, high, medium, low):
   `locator — severity — [CONFIRMED|PLAUSIBLE] problem — fix` — the locator is
   `path:line`, or the section/heading for a design-doc review. Mark a finding
   `CONFIRMED` only with a traced call path, an executed check, or a reproduction; absent
   the ability to execute, findings stay `PLAUSIBLE` — that is acceptable, not a
   failure. No finding without evidence and a concrete fix; no praise, no padding.

   **Performance findings carry one extra field.** This is a static review: flag a
   performance finding as **measured** only if a real number backs it; otherwise mark it
   **suspected** and name the measurement that would confirm it —
   `locator — severity — [CONFIRMED|PLAUSIBLE] measured|suspected problem — measurement (the
   number, or the one that would confirm it) — fix`. Never
   assert a win without a before/after number.

5. Defer, do not duplicate. SQL statement and index idioms and framework-idiom review →
   `/ccm-code:review`, the fan-in that loads the SQL, Laravel, Next.js,
   React Native and Vite skills for whatever the diff touches; infra-layer observability wiring
   (collectors, dashboards, deploy config) → `/ccm-code:devops-review`; the service-boundary
   decision behind an event → ccm-work's `system-design` skill. Recommend
   each; do not run it from here.

6. Close with a coverage inventory and a self-refute pass. State `Checked: …` (the
   rubrics loaded and the surfaces read) and `Not checked: … (why)` so it is explicit
   what was covered, what was clean, and what was skipped — not only what broke. Then
   run one adversarial self-refute pass over every critical finding. Drop or downgrade one
   only on a cited line or command output that contradicts it, named in the note; a doubt
   with no citation keeps it, as `PLAUSIBLE`. Same-model second thoughts with no outside
   signal flip true findings too (Huang et al., ICLR 2024).

7. **When findings exist, settle what gets fixed.** Take the first line that fits:
   - **Fixes are ruled out**: the request, or a brief the user pointed you to, says report
     only, change nothing or no fixes. Stop at the report and ask nothing. The user's latest
     word counts.
   - **Another command called this review**, as `/ccm-design:craft-audit` does: hand it the
     findings and ask nothing, since the caller makes the one offer.
   - **Fixes were already asked for**: that is the answer; dispatch them as below. Ask only
     about a fix with more than one way.
   - **Headless or non-interactive**: report only and print the apply command instead of
     dispatching. That command is the one line the user can paste into an interactive
     session, naming each rubric group and the worker the chain below sends it to.
   - **Anything else: the user picks.** AskUserQuestion, multiSelect, one finding per option,
     worst first, up to 4 questions of 4 a call and further calls for the rest, one slot a
     call being "Stop, fix nothing more". Each option says what the fix changes and what
     leaving it costs, with (Recommended) and why on the ones you would fix. A fix with more
     than one way (what people see while a dependency is down, how old a cached value may be)
     gets its own question. What is not picked stays open in the report.
     With suspected performance findings, first ask "Measure first" (Recommended: take the
     measurement each finding names, changing no code, then pick with the numbers beside them)
     / "Pick now, without numbers".

   Standing: recorded. To fix, dispatch the picked findings down the static chain, grouped by
   rubric: `ccm-work:task-executor` if installed → inline. A `QUESTIONS` list in its return
   goes to the user with its options; never answer it yourself. Give each group the absolute path of its rubric,
   observability's being `${CLAUDE_PLUGIN_ROOT}/skills/resilience-design/references/observability-design/guide.md`, and ask
   the performance group for a before and an after number for each fix, or "not measured" and why. Never leave the user to retype
   findings as instructions.

You may close by recommending an ultra-assess re-run (ccm-work's, only when that
plugin is installed) when the change was large or high-risk — recommend it only,
never self-execute it.
