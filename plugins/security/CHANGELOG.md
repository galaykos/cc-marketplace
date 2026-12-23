# Changelog — security

Consumer-facing changes only. Newest first. Started at 0.12.6; earlier versions have no entries rather than invented ones.

## 0.13.8 — 2026-12-23

- **A fixed shell command draws no warning.** `execSync('npx next build')` has no input to inject; a built or interpolated command still warns. Standing: gate (`write-scan.test.sh`).

## 0.13.7 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **A worker rejects a finding that is wrong.** It checks each finding against the code, fixes the ones that hold and returns the others with the line that shows why; before, it was told the review's judgment stands. Standing: recorded.
- **A first-party SPA uses a session cookie.** `api-auth` recommended Sanctum opaque tokens for it, against Laravel's own docs; tokens are for mobile apps and scripts. Standing: recorded.

## 0.13.6 — 2026-12-19

- **`/security:review` prints the severity it sorts by.** Findings were `path:line — problem — fix` while the ordering and the self-refute pass both read a severity the line never carried. A finding is now `path:line — severity — problem; who can exploit it and how — fix`, with `PLAUSIBLE` after the severity when the self-refute pass kept a doubted one. Standing: gate — `scripts/__tests__/command-rules.test.sh`, a text pin; it cannot tell whether a model follows it.
- **A headless review says what "bare instructions" means**: each fix printed as an instruction a later run can apply, and nothing dispatched. Standing: gate — the same text pin.
- **The secret-scanning fold says how to reach it**: invoke `secret-scanning:scan` through the Skill tool, as the host-skill fold already did. Standing: recorded.
- **`threat-modeling` has an output shape.** One table row per threat: boundary or asset, STRIDE letter, abuse case, likelihood × impact, disposition, and the control or who accepted it and why — the column `/security:review` audits. Standing: recorded.
- **`data-privacy` states the GDPR deadline as the regulation does**: one month, extendable by two for complex requests, where it said 30 days; CCPA's 45 days beside it. Standing: recorded.
- **`security-engineer`'s first step no longer repeats the worker preamble** above it; it keeps the input-to-sink trace. Standing: recorded.
- **A subagent gets the write-scan warning the main session already had.** The hook warned once per transcript, and inside a subagent the host sends the main session's transcript, so a worker writing the same sink in the same file heard nothing. The state now also keys on the subagent's id. Standing: gate — `scripts/__tests__/write-scan.test.sh`.
- **Lane rows for threat-modeling, api-auth and data-privacy.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.13.5 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_REMIND` and `CC_SECURITY_SCAN` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.
- **Under busybox (Alpine), a file an interpreter wrote within a second of the previous tool call is seen.** busybox's `find -newer` compares whole seconds and missed it; bash's own file comparison is used there. bash older than 5 on busybox still misses it. Standing: gate — `route.test.sh` in skill-router.

## 0.13.4 — 2026-12-10

- **`/security:review` offers no remediation to a user who ruled it out.** A request, or a brief it points to, that says report only now ends at the report with no question. The review asks nothing either when another command ran it or the fixes were already asked for, which it then dispatches. A headless run still prints bare instructions, unless the request asked for the fixes, which it now dispatches. Standing: recorded; `command-rules.test.sh` pins the text.

## 0.13.3 — 2026-11-23

- **security-engineer reaches the rubric skills without a dispatcher.** When no dispatch injects a skill's Read path, the worker now Reads this plugin's skills at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` and another plugin's from its `installPath` in `claude plugin list --json`, falling back to the plugin cache. Only skills matching the detected stack are read, and one it cannot find or is denied is named in its return as not applied. Before, a direct dispatch with no skill-router evidence ran without its rubric and said nothing. A literal `CLAUDE_PLUGIN_ROOT` inside a skill it Reads is read as that skill's plugin root, so scripts a skill names resolve. Standing: recorded; `pc_agent_skill_reach` checks the body names each skill, not that the agent reads it.

## 0.13.2 — 2026-11-21

- **`/security:review`'s short lane is a conjunction**: single-file AND mechanical AND no security-relevant surface, or the full audit (same fix as code-review 0.38.2).
- **`/security:review`'s self-refute pass drops or downgrades a `critical` finding only on a cited contradiction**: a line or command output (the guard, binding or middleware that blocks the path, a semgrep or audit result), named in the note. A doubt with no citation keeps the finding at its severity, marked `PLAUSIBLE`. Why: a same-model second look with no outside signal flips true findings as readily as false ones (Huang et al., ICLR 2024), so the pass could argue a real critical away.
- Standing: recorded (the reviewing model follows it; nothing reads a review's notes back).

## 0.13.1 — 2026-11-16

- **`security-engineer` checks before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.13.0 — 2026-11-14

- **The write scan's marker with no plugin data dir moves to `.cc-artifacts/security/`** (was `.claude/security/`), through the shared plugin-state block in `hooks/write-scan.sh`. It starts fresh: the first Bash call after the upgrade only sets the marker.
- Standing: gate for the path (`templates/blocks/plugin-state.md`, held byte-identical by `pc_shared_blocks`); no test of this plugin asserts the fallback location.

## 0.12.9 — 2026-11-08

- **`/security:review` runs semgrep when it is already installed.** On a full audit it runs `semgrep scan --json` over the scope: offline with the project's own `.semgrep.yml` or `.semgrep/` rules, otherwise with the public `p/default` ruleset, which it downloads from semgrep.dev without sending code. `--config auto` is never used, because it sends the project URL and needs metrics on. Each hit becomes a finding ranked by the review's exploitability triage and merged with a manual finding on the same line. When semgrep is not installed, the coverage line says so and the review goes on. It never installs semgrep. Standing: recorded — nothing checks the run happened.
- The `security-review` skill names the semgrep route too, so `/code-review:review`'s skill fan-in reaches it. Its command carries `--disable-version-check`, as `/security:review`'s does, so the run makes no version call.

## 0.12.8 — 2026-10-31

- **The write scan no longer warns on prose.** The five rows with no file-type gate (`mass-assignment-open`, `blade-unescaped`, `client-bundle-secret`, `raw-sql-interpolation`, `raw-html-sink`) skipped no doc file, so a Markdown report quoting `{!! $x !!}` drew `blade-unescaped`. Every row now skips `.md`, `.mdx`, `.txt` and `.rst`, and every row but `client-bundle-secret` also skips `.json`, `.yaml`, `.yml` and `.lock`: a CI workflow, a compose file or `eas.json` sets build env there, so a public-prefixed secret in one still warns. Residual: that row still warns on a JSON or YAML file that only names such a variable. `write-scan.test.sh` pins each row silent in a `.md` and warning in its code file; six of those cases fail against 0.12.7.

## 0.12.7 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/write-scan.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.12.6 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/write-scan.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-security.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).
