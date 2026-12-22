# Changelog — resilience

Consumer-facing changes only. Newest first.

**Starts at 0.7.3.** Nothing before this entry is recorded here, deliberately: the
releases up to 0.7.2 were never written down, and inventing their history in the file
whose job is history would be worse than the gap. Adding this file opts the plugin into
`scripts/check-version-bumps.sh`'s changelog gate permanently — every bump from here on
must carry an entry.

## 0.9.7 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **A worker rejects a finding that is wrong.** It checks each finding against the code, fixes the ones that hold and returns the others with the line that shows why; before, it was told the review's judgment stands. Standing: recorded.

## 0.9.6 — 2026-12-19

- **A headless `/resilience:review` says what it prints instead of dispatching**: one line to paste into an interactive session, naming each rubric group and the worker it goes to. It said "the apply command", and this plugin has none. Standing: gate — `command-rules.test.sh` pins the text; it cannot tell whether a model follows it.
- **"Measure first, then decide" says what it does**: take the measurement each suspected finding names, change no code, then offer again with the numbers. Standing: gate — the same pin.
- **Performance findings use the one finding shape**, with `CONFIRMED|PLAUSIBLE` and a `measured|suspected` tag. Standing: recorded.
- **The hand-up to `/code-review:review` says which files are outside this plugin's surface**: those touching none of the six surfaces the `--concern` table names. It pointed at step 3, which lists five triggers beside the always-loaded resilience-design. Standing: gate — `command-rules.test.sh` pins the text.

## 0.9.5 — 2026-12-18

- **408 and 429 are retried; no other 4xx is.** resilience-design said "never 4xx", while its own eval grader counts 429 as retryable and a 429 carries `Retry-After`. The rule now names 408 (the server gave up waiting for the request) and 429 (rate limited, retried after the `Retry-After` delay when sent) and keeps every other 4xx out. Gap-hunt probe RS1 is closed. Standing: gate — `scripts/__tests__/command-rules.test.sh` pins both codes, the delay and the absence of a blanket rule.

## 0.9.4 — 2026-12-10

- **`/resilience:review` offers no fixes to a user who ruled them out.** A request, or a brief it points to, that says report only now ends at the report with no question. The review asks nothing either when another command called it or the fixes were already asked for, which it then dispatches. A headless run still reports only, unless the request asked for the fixes, which it now dispatches. When the scope is handed to `/code-review:review`, the ruling goes with it. Standing: recorded; `command-rules.test.sh` pins the text.

## 0.9.3 — 2026-11-23

- **observability-engineer and performance-engineer reach the rubric skills without a dispatcher.** When no dispatch injects a skill's Read path, the worker now Reads this plugin's skills at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` and another plugin's from its `installPath` in `claude plugin list --json`, falling back to the plugin cache. Only skills matching the detected stack are read, and one it cannot find or is denied is named in its return as not applied. Before, a direct dispatch with no skill-router evidence ran without its rubric and said nothing. A literal `CLAUDE_PLUGIN_ROOT` inside a skill it Reads is read as that skill's plugin root, so scripts a skill names resolve. Standing: recorded; `pc_agent_skill_reach` checks the body names each skill, not that the agent reads it.

## 0.9.2 — 2026-11-21

- **`/resilience:review`'s short lane is a conjunction**: single-file AND mechanical AND clear of every risk clause, or the deep pass (same fix as code-review 0.38.2).
- **Batch performance fixes go to `performance-engineer`**, the worker that measures before and after, not the shared `task-executor` (`performance-tuning` now agrees with `/resilience:review` step 7).
- **`/resilience:review`'s self-refute pass drops a finding only on a cited line or command output that contradicts it**; a doubt with no citation keeps the finding as `PLAUSIBLE`. Same-model second thoughts flip true findings too (Huang et al., ICLR 2024). An explicit `--concern` now skips the hand-up to `/code-review:review`, which takes no such flag.
- **One owner per rule.** `observability-design` points to `error-handling-design` § Report once instead of a third copy that contradicted its wrap-at-boundary rule. The Boundaries lines of three skills name `resilience-design` as the owner of retry, timeout and failure-path policy (`/resilience:review` only audits). `resilience-design` drops a cross-reference claiming `/approaches:compare` generates failure routes; it does not.
- The README and `performance-tuning` now label the measure-before-and-after rule. Standing: recorded — no hook checks the order of measurement and edit. All of the above: agent text, recorded.

## 0.9.1 — 2026-11-16

- **`observability-engineer` and `performance-engineer` check before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.9.0 — 2026-11-08

- **`/resilience:review` prints a diff risk score before a diff review.** New `scripts/diff-risk.sh [--dir D] [--base REF] [--since DATE] [--json]` scores each file the change touches (merge-base to working tree, plus untracked files) from its git history up to the base. A revert is 3, a fix is 2, and a revert or fix within 14 days of the file's previous commit adds 1. It lists the top files with the commits behind each score and one overall line. One `git log` per run. Commit subjects are printed as text, never run; control bytes show as `?`.
- **Inform only.** It never blocks, never skips triage and never changes which rubrics load. Exit 0 scored, 2 usage or no base, 3 not a git work tree, 4 git or awk missing.
- **Standing.** The scoring is a **gate** where run: `scripts/__tests__/diff-risk.test.sh` covers the formula, near-miss subjects (`prefix fixture`, `fixed-width font`), shell metacharacters in a subject, `--json` and the exit codes, and CI runs it. The reviewer's extra care on top-scored files is **recorded**. Unmeasured: whether it changes what a review finds.
- README names the diff risk score and its standing.
- **`--base` gets only a base.** `/resilience:review` passed `--base <ref>` whenever the target named a ref, so a branch under review became the base and the score covered nothing or the wrong commits. It now passes `--base` only with the base side of a `<ref>..HEAD` or `<ref>...HEAD` target, or a bare commit sha; on another branch, or a range ending at one, it skips the score and prints `Not checked: diff risk (target not checked out)`. Standing: recorded — no check reads the command text back.
- `diff-risk.test.sh` 30 → 37 cases: exit 4 with git missing (an empty PATH) and with awk missing (a PATH holding only git), the nothing-touched exit 0 and its overall line, a `revert: x` subject, and fixes exactly 14 and 15 days after the previous commit on either side of the follow-up window. A copy with the window made exclusive, set to 15 days, the `revert:` pattern, the awk check or the nothing-touched line removed draws a FAIL from them.

## 0.8.3 — 2026-10-31

- **Two eval graders no longer reward a false Laravel fact.** `evals/timeout-and-retry` said Laravel's HTTP client has no default timeout, and `evals/breadth-review` leaned the same way. The framework's `PendingRequest` defaults to 30 s read and 10 s connect (11.x and 12.x source, checked 2026-10-31). Both graders now ask for "no explicit timeout", with the implicit default times the attempts as the harm, and the first says not to require the false "no timeout at all" claim. No case was re-run: both are ceiling cases whose control arm already passes.

## 0.8.2 — 2026-10-28

- **The `/resilience:review` description now reads in short, plain sentences.** Same six concerns and `--concern` flag; it keeps the words the model matches it on.

## 0.8.1 — 2026-10-15

- **`/resilience:review`'s hand-up says what the fan-in loads now.** code-review 0.33.0 stopped loading all six rubrics on every review: `/code-review:review` loads only the ones the diff's content selects. The command's hand-up, the README and a `lane.tsv` comment said "all six" and now say "the ones the diff selects". No behaviour changed here.

## 0.8.0 — 2026-10-06

- **`performance-tuning` states the current web-vitals API.** Its Core Web Vitals line now says INP replaced FID on 2024-03-12, and that field code reads the metrics with `web-vitals`' `on*` functions (`onLCP`, `onCLS`, `onINP`, each taking a callback, since v3 in 2022): `get*` was removed in v4 and `onFID` in v5 (2025-05), so a fix writes neither. Current on npm, 2026-10-06: 6.2.3.
- **Standing: agent-graded** — `/resilience:review --concern performance` can flag a `get*` or `onFID` call; no script checks the API names. Residual: the version is as of 2026-10-06.
- **Credit and effect.** Found while reviewing freshtechbro/claudedesignskills @1da73feb (MIT, © 2025 Claude Skills Project); rewritten here, not copied. Unmeasured: whether it changes what the model or the `performance-engineer` agent writes. No eval with a control arm covers it.

## 0.7.7 — 2026-10-04

- The `observability-engineer` and `performance-engineer` agents' code-shape rule adds required call order to the docblock facts a signature cannot state (units, ownership, what throws). Its effect on what the agents write is unmeasured. No hook or script changed.

## 0.7.6 — 2026-09-30

- Eval cases with an `llm` grader now declare `runs: 3` (was 1). Three runs are the fewest that can tell a regression from a flake, and the marketplace's eval load gate now fails a case with fewer.

## 0.7.5 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** `/resilience:review` drops the "until 2026-09-14 five of them were separate slash commands" note. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.7.4 — 2026-09-22

### Added
- **`evals/liveness-probe-dependency`, the first case in this suite with headroom.** A
  Deployment whose `livenessProbe` and `readinessProbe` both hit `/health`, and a
  `/health` handler that pings Postgres — six replicas behind one primary. The control
  arm reads that as a well-instrumented service; `observability-design` carries the
  inversion ("never check dependencies here: a database blip becomes a restart storm")
  and the two-endpoint split that fixes it. The grader requires the consequence stated
  as a consequence and fails a response whose only advice is a bigger `failureThreshold`
  or a `startupProbe`. `runs: 5`; the README carries the paid invocation with
  `--ablation with-without` and states plainly that the other five cases sit at the
  control ceiling and can only ever be regression guards. The delta is unmeasured.
- README `## Evals` section: the exact paid invocation, why no `--allow-tools` or
  `--scaffold` grant is needed, and the free load check CI actually runs.

## 0.7.3 — 2026-09-22

### Added
- `lane.tsv` rows for all six skills. The plugin declared its command and its two
  agents and none of its skills, while `/code-review:review` fans all six in — so the
  artifacts a reader actually meets had no declared territory. `observability-design`
  and `performance-tuning` share their agent's `owns` and yield to it: the skill is the
  rubric, the agent is the hand.
