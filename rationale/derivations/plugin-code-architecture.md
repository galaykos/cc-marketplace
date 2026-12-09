# code-architecture: derivations of what its scripts do

The `##` headings name files under `plugins/code-architecture/`; each file's header carries a pointer to its heading, `# Why, limits, history: rationale/derivations/plugin-code-architecture.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day each entry was written.

## plugins/code-architecture/scripts/phase.sh

Written 2026-12-08 when the script shipped (backlog P03, WP7), not moved from code. Standing: `gate` for the copy (`pc_shared_blocks` holds its `cc_phase_writer` block to `templates/blocks/phase-writer.md`, and task-runner's `scripts/__tests__/phase.test.sh` holds the whole file equal to task-runner's copy but for its pointer line).

- **What it is.** The same script in task-runner, git-workflow and code-architecture: the state-root, phase-file and phase-writer blocks, then one line calling `cc_phase_run` with this plugin's root and every argument unchanged. Without taskmaster (or with one before 0.56.0) the block's fallback writes or clears the same file the commands used to write by hand (round 2, 2026-12-09). No taskmaster for the project: it runs nothing, prints nothing and exits 0, for a write and a clear alike. Why the resolver is a block and what it decides: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.
- **Why a script per plugin.** Plugins install alone and cannot source each other, and a command body cannot carry a function a gate reads, so each plugin that writes a sentinel through taskmaster ships this copy.
- **Caller.** `commands/work.md`, the quick lane's `build` write and its clear. Before 0.21.6 the command described the resolution in prose for the model to run (sibling path, the CLI's `installPath`, this marketplace's newest, the cache-wide `find | sort -V`) and wrote the JSON by hand when none was found or the one run left no per-session file.
- **Proof.** `scripts/__tests__/phase.test.sh`: a round trip through the source-checkout writer, silence with no taskmaster, and work.md naming this script for the write and the clear and spelling no JSON (red on the 0.21.5 text).

## plugins/code-architecture/scripts/__tests__/drift-review-cleanup.test.sh

Written 2026-12-09 for backlog P10 (F49, the drift-review half; code-review's `rv/` half was #356). Standing: `gate` for what the two lines remove; `recorded` for a session running them.

- **What shipped that made it exist.** `skills/drift-review/SKILL.md` step 0 said "Nothing is persisted" while step 2 wrote `.cc-artifacts/code-architecture/rv/diff-<short HEAD>.patch` for the independent reviewer and nothing ever removed it. In one checkout code-review's matching `rv/` had reached 13 MB (#356), so the same shape here was a disk leak with a false sentence beside it.
- **Why a day, not 14 days.** code-review keeps its `arch-*.md` files for reuse across reviews of one commit; drift-review reuses nothing, so the sweep only has to tell an interrupted run's leftover from another session's live review in the same checkout. A review that has not returned after a day is taken as dead. The delete after the reviewer returns removes the common case at once; the sweep catches the run that stopped between writing and deleting.
- **Why `-exec rm -f` and not `-delete`.** command-guard's destructive-guard asks before `find -delete` and lets `-exec rm -f` and a literal `rm -f -- <file>` through, checked here against the guard itself when it sits beside this plugin (the `-delete` form is the control).
- **Proof.** 17 checks; against 0.21.6's SKILL.md the harness exits 1 at once ("carries no rv/ sweep line"). Cases: 3-day and 25-hour patches swept, 23-hour and fresh kept, other names, the `.gitignore`, a symlink and a symlinked `rv/` kept, no `.cc-artifacts` at all a silent exit 0, the delete taking only this run's patch and a second delete silent, an interrupted run cleaned by the next run, and the two guard cases.

## plugins/code-architecture/scripts/__tests__/decision-record.test.sh

Written 2026-12-09 for backlog P10 (WP24 / Q6, pick CA-Q3 (a) narrowly: a MADR-lite record only when a service or data boundary moves, asked first, written only where the repo keeps records or at a path the user names). Standing: `gate` for what the directory line prints; `recorded` for the boundary test, the question and the write, which only a live session shows.

- **Why a line and not prose.** "Where the repo already keeps decision records" is a lookup a model can get wrong by guessing `docs/adr/` into a repo that has none, which is the one outcome the pick forbids. The line makes the lookup a command whose output the harness can check: `.adr-dir` (adr-tools' record of a custom directory) first, then `docs/adr`, `docs/decisions` (MADR's default), `doc/adr` (adr-tools' default), `adr`; nothing printed means the repo keeps none. It runs from the repo root in a subshell, so it leaves the caller's directory alone, and ends in `:` so finding nothing is exit 0, not a red tool call.
- **Proof.** 16 checks; against 0.21.6's SKILL.md the harness exits 1 at once ("carries no decision-record directory line"), and against 0.21.6's `system-architect.md` the citation check fails. Cases: `docs/adr/`, `docs/decisions/`, neither (nothing printed, nothing made), both (`docs/adr` first), `doc/adr`, `adr`, `.adr-dir` winning and falling through when its directory is missing, a file named `docs/adr`, a subdirectory start, the cwd unchanged, and a non-git directory.
- **Limits.** Records kept anywhere else (`docs/architecture/decisions`, a wiki) are not found; the question then offers a path and the user may name theirs.

## plugins/code-architecture/scripts/__tests__/solid-control-regex.test.sh

Written 2026-12-09 for backlog P10 (L-334, the independent review of #334 on 2026-12-06: six grader gaps). Standing: `gate` for the regex grader; the four llm graders have no harness, since only a paid run with a judge exercises them, and none is planned (CA-Q1 = keep).

- **Why node first.** The eval runner is Claude Code, a Node program, and the review that found the gaps checked the pattern with its RegExp. python3's `re` reads this pattern the same way for ASCII input, so it is the fallback; with neither the harness prints SKIP.
- **What it pins.** A `TaxPolicy`-shaped definition fails the grader after an indent, a diff `+`, a quote `>` or a `>>>` prompt (the last three were the review's "diff-prefixed class lines pass", widened to the two other prefixes a pasted sketch carries), in snake_case (0.21.x's CHANGELOG called the regex blind to it; it never was) and in capitals; prose, inline code in a sentence, a `TaxCalculator`, a `def`, a diff's removed line and a bullet do not. It also pins the blind spot the case's description now names: a definition inside a fence fails even when the prose around it declines.
- **Proof.** 16 checks; 4 fail against 0.21.6's `case.yaml` (the `+`, indented `+`, `>` and `>>>` lines).
