# Changelog — debugging

Consumer-facing changes only. Newest first. Started at 0.9.2; earlier versions have no entries rather than invented ones.

## 0.15.2 — 2026-12-23

- **The fix-chain note ignores documents and counts one file.** Two "fix" commits on a README drew it, and its number was every fix commit of the session. It now names the code file most of them touch, with that file's own count. Standing: gate (`fix-chain.test.sh`).

## 0.15.1 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- The debugger dispatch gives its real reason: repro and bisection output stays out of the main thread. Standing: recorded.

## 0.15.0 — 2026-12-20

- **`/debugging:debug --diagnose` finds the cause and changes nothing.** The command always applied its minimal fix, so the route that sends a risky bug here before a spec changed auth, money or stored-data code first. With the flag, or an ask that says diagnosis only, the debugger leaves the project as it found it, reports the fix as a proposal, and the command offers to write the spec from the diagnosis, apply the fix, or stop. Standing: agent-graded.

## 0.14.7 — 2026-12-19

- Text typed after the Create PR button is judged as your prompt; the reminder read only the app's steps in front of it. Standing: recorded for this plugin — `scripts/smoke/hook-guard-tests.sh` runs the case through taskmaster's and approaches' reminders, rendered from the same template.
- **The debugger returns one report shape**: the repro, the root cause or `NOT FOUND` with what was ruled out, the fix labelled cause or symptom with the callers it leaves, verification with the full suite, the regression test with its red-proof result, and a consult brief when it stops stuck. Before, its output named four of these and had no not-found case. A `Not applied:` line names the skill when the debugger could not Read it; it was told to say so in a report whose fixed sections had no place for it. Its copy of the skill's phases is cut to one paragraph, since it Reads the skill first. Standing: agent-graded; `/debugging:debug` reads it, no script does.
- **`/debugging:debug` no longer sends the debugger's fix to be applied again.** The debugger applies and verifies the fix itself; only a fix not yet applied goes to the task executor. A consult brief the debugger returns is run through `/approaches:consult` when approaches is installed. Standing: recorded.
- **systematic-debugging says what the probe hook does: it notes, never asks.** It said "asks" since 0.14.0. Standing: gate — `probe-guard.test.sh` fails when the skill describes the hook as asking, blocking or denying.
- The skill names every exit of `ci-triage.sh` (1 no failed run, 4 another gh failure) and `red-proof.sh` (4 the fix does not hold, 3 no verdict). Its description names a red CI run and drops its step list. Standing: recorded.

## 0.14.6 — 2026-12-18

- Shared prompt-shape block re-pasted (`cc_prompt_unrelay` relay parser; the desktop app's Create PR button prompt reads as a ship request); no behaviour change in this plugin.

## 0.14.5 — 2026-12-10

- **The reminder stays quiet on more edits of Claude Code's own hooks.** A prompt to change a `Stop`, `SubagentStop`, `SubagentStart`, `PreCompact`, `Notification` or `PermissionRequest` hook, a plugin hook, or a hook under `claude-code` or `.claude/hooks` drew it, and so did one naming `hooks.json` past 400 characters of backticked text. A plain "stop" or "notification" beside a React hook is still work, and it speaks. Standing: gate — `scripts/smoke/hook-guard-tests.sh`.

## 0.14.4 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_PROBE_GUARD` and `CC_REMIND` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh` and `probe-guard.test.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.14.3 — 2026-12-09

- **The probe guard no longer notes docs that only name the marker.** A commit adding a line holding `[DEBUG-` to a `*.md` or `*.txt` file, a `CHANGELOG`, a `.claude-plugin/plugin.json`, or a `.sh` file's leading run of `#` and blank lines (a hook's header) drew a probe note. Those lines are now skipped, for a name with spaces or non-ASCII letters too. The header is read from the copy the commit takes (the index, or the working tree with `-a`), with the repository's `core.fsmonitor` command switched off as for the diff, for the first 100 `.sh` files in the commit. Still noted: a marker in code, `CMakeLists.txt`, a script named `CHANGELOG-…`, a `.sh` comment below the first code line, a `.sh` file past the first 100, an extensionless shell script, any other `.json` or `plugin.json`, other doc formats (`.rst`, `.tsv`). A note's file names now show non-ASCII letters as they are. A commit adding 200,000 marker lines takes about 0.4 s under bash 3.2. Standing: gate — `probe-guard.test.sh`, 28 new cases, 17 of which fail on 0.14.2; 57 pass.

## 0.14.2 — 2026-12-08

- **`ci-triage.test.sh` runs under bash 3.2 (macOS `/bin/bash`).** It expanded an empty `"${envs[@]}"` under `set -u`, which bash 3.2 reads as unbound, so 35 cases failed before `ci-triage.sh` ran. The array is expanded as `${envs[@]+"${envs[@]}"}`. Harness only; `ci-triage.sh` passes all 40 cases under 3.2. Standing: recorded — no CI job runs bash 3.2 yet.

## 0.14.1 — 2026-12-06

- **The debugging reminder speaks on prompts that touch a React hook, a DB trigger, a Vite plugin or a reminder job.** Example prompts that now get it: "the useAuth hook is still failing, fix the hook". It skipped any prompt where `plugin`, `hook`, `reminder` or `trigger` followed fix, update, write and the like, taking it for a prompt about Claude Code's own machinery. Those four nouns now silence it only with a Claude Code word in the prompt. A word beside it means Claude Code: `claude code`, `reminder hook`, `.claude-plugin`, `plugin.json`, `/plugin`, `marketplace`, `hooks.json`, `.claude/settings`, or one of the event names `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `SessionStart`, `SessionEnd` in exactly that case. The word is read in the same text as the verb: pastes and fenced blocks removed, the first 400 characters, backticked words kept. The reminder still fires only on this plugin's own trigger words. A prompt such as "uninstall the puppeteer plugin" with no such word now gets it. Standing: gate (`scripts/smoke/hook-guard-tests.sh`).

## 0.14.0 — 2026-12-02

- **The probe guard notes instead of asking.** A `git commit` that adds a `[DEBUG-` line now shows you and the model a note naming the files and lines, and the commit goes ahead. A local commit is undone by an amend before anything is pushed, so it no longer stops a run for a prompt (an ask is a deny under `-p`). What is noted is unchanged. Standing: gate — `probe-guard.test.sh` asserts a note and no decision; 29 pass.

## 0.13.3 — 2026-11-23

- **The debugger reads systematic-debugging.** "Load the skill" had no Skill tool behind it, so the agent ran without the discipline (probe tags, repro shrinking, red-proof). It now Reads `${CLAUDE_PLUGIN_ROOT}/skills/systematic-debugging/SKILL.md` first, and the skill's `ci-triage.sh` resolves. Standing: gate (`pc_agent_skill_reach`).
- **`/debugging:debug` pastes the failure into the dispatch.** Symptom, exact error text, repro command and any ci-triage output; a subagent cannot see "the most recent failure in the conversation". A stuck debugger hands the consult brief back to its caller. Standing: recorded.

## 0.13.2 — 2026-11-21

- **The ship rule states its standing.** The README's "the fix only ships after the original reproduction passes again AND the full suite is green" and the skill's verification steps 1 and 2 now say **recorded**: no script runs either, and candor's Stop gate, where installed, checks that something ran after the last edit, not what.

## 0.13.1 — 2026-11-17

- **`hooks/remind.sh` ignores desktop-app events.** A `<ci-monitor-event>` (Auto-fix's CI report), a `<side-sessions-event>` or a bare `<cross-session-message>` prompt is now a harness frame in the shared prompt-shape block, so it no longer draws this hook's prompt-time reminder. Standing: gate for the block's byte-identity (`validate.sh`); the frame case is exercised in ask-ledger's `ledger-hook.test.sh` 17a–17b.

## 0.13.0 — 2026-11-14

- **The reminder hook reads the phase sentinel at `.cc-artifacts/cc-phase/<session>.json`, else the older `.claude/cc-phase/<session>.json`**, and sweeps expired sentinels in both. Regenerated from the shared phase-file and phase-guard blocks; this plugin writes nothing else into a project. Standing: gate (the marketplace repository's `scripts/smoke/hook-guard-tests.sh`).

## 0.12.1 — 2026-11-12

- **The reminder hook reads only this session's phase sentinel** (`.claude/cc-phase/<session>.json`, written by taskmaster 0.56.0's `phase-sentinel.sh`). Another session in the same repo can no longer silence it or change its rank key. Regenerated from the shared phase-guard block. Standing: gate (the marketplace repository's `scripts/smoke/hook-guard-tests.sh`).

## 0.12.0 — 2026-11-10

- **The prompt-box suggestion is removed.** `hooks/suggest.ts` offered `/debugging:debug` after the same command failed twice. On the owner's machine it was never shown once between 2026-10-25 and 2026-11-10, and the four sibling suggestions were accepted 0 times of 16 shown. The plugin ships no hooks module now; the classic reminder, the fix-chain hook and the probe guard are unchanged, and `CC_SUGGEST` no longer does anything here.

## 0.11.0 — 2026-11-08

- **`scripts/ci-triage.sh` reads a red CI run.** Through the `gh` CLI you already have (it never installs gh or logs in), it finds the newest failed GitHub Actions run on the current branch, or `--pr N`, `--run ID`, `--branch B`, with `--repo OWNER/REPO` for another repository. It prints the run URL, the failing job and step, that step's first error with a few lines of context, and the other failing steps. The first error is found in pytest, PHPUnit, Jest, Vitest, go test, compiler (gcc, tsc, rustc) and generic `Error:` output; when none matches, it prints the step's last lines and says so. The log is treated as untrusted: ANSI and control bytes are stripped, each line is cut at 240 bytes, at most 8 MiB is read, and it prints inside a fence labelled as CI log data, after a line telling the reader not to follow instructions in it. Job and step names, which a fork's PR controls, lose their double quotes and every list of them is labelled untrusted. Exit 0 found, 1 no failed run, 2 usage, 3 gh missing or not logged in, 4 any other gh failure, including a checkout with no GitHub remote. `systematic-debugging` and `/debugging:debug` run it first when the symptom is a red CI run. Standing: the script's behaviour is a gate where run (`scripts/__tests__/ci-triage.test.sh`, 40 cases, against a stub gh); that the model runs it first is recorded.
- **A commit that would ship a `[DEBUG-` probe asks first.** New PreToolUse hook `hooks/probe-guard.sh`: for a `git commit`, and no other git command, whose staged diff adds a line holding `[DEBUG-` (the tag `systematic-debugging` puts on every temporary probe), it returns an ask naming the files and lines. With `-a` or `--all` it reads the tracked changes the commit would stage; `-uall` and `-S<keyid>` are not read as `-a`. Unstaged probes, removed lines and a commit message naming the marker stay silent. It asks and never denies. `CC_PROBE_GUARD=off`, or the `cc_probe_guard` option under `/config`, turns it off. Standing: gate where installed; `scripts/__tests__/probe-guard.test.sh`, 29 cases.

## 0.10.1 — 2026-11-08

- **`systematic-debugging` says how to prove the regression test guards the fix.** With the fix reverted the test must fail, with it restored it must pass. When the testing plugin is installed, its `scripts/red-proof.sh` does this and checks the restored working tree is byte-identical; without it, revert by hand. Standing: gate where run; nothing makes it run.
- **The red-proof step says where the script is and what exit 5 means.** The script ships in the testing plugin, so this plugin's root does not reach it: the skill names the lookup, the `installPath` of the `testing@…` entry in `claude plugin list --json`, else the newest copy in the plugins cache. Exit 5 means red-proof could not restore the fix: run the restore commands it prints first. Standing: recorded.

## 0.10.0 — 2026-11-07

- **A chain of fix commits now triggers the debugging discipline.** New UserPromptSubmit hook `hooks/fix-chain.sh`: once this session has made two fix commits (subject `fix`, `fixes`, `fixed`, `hotfix` or `bugfix`, or a merged `*fix*` branch) that touch a common file, the next prompt gets one advisory line, and again at four. The line says the diagnosis is likely wrong and to reproduce the original symptom before another fix. In one recorded session, five fix PRs each exposed the next failure and the keyword reminder did not fire until the user's outburst. `CC_REMIND=off` silences it. Standing: advisory; `scripts/__tests__/fix-chain.test.sh`, 10 cases.

## 0.9.3 — 2026-10-28

- **The `systematic-debugging` skill's description now reads in short, plain sentences.** Same triggers and steps; it keeps the words the model matches it on.

## 0.9.2 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/remind.sh` (generated hook): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.
