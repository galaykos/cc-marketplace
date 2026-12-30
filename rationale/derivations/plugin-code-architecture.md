# code-architecture: derivations of what its scripts do

The `##` headings name files under `plugins/code-architecture/`; each file's header carries a pointer to its heading, `# Why, limits, history: rationale/derivations/plugin-code-architecture.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day each entry was written.

## plugins/code-architecture/scripts/phase.sh

2026-12-30: the search for a separate taskmaster plugin and the fallback writer went, and the script runs `../../taskmaster/scripts/phase-sentinel.sh` alone: ccm-work ships that writer beside it, so no later step could run. What follows is what stood before; why: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.

Written 2026-12-08 when the script shipped (backlog P03, WP7), not moved from code. Standing: `gate` for the copy (`pc_shared_blocks` holds its `cc_phase_writer` block to `templates/blocks/phase-writer.md`, and task-runner's `scripts/__tests__/phase.test.sh` holds the whole file equal to task-runner's copy but for its pointer line).

- **What it is.** The same script in task-runner, git-workflow and code-architecture: the state-root, phase-file and phase-writer blocks, then one line calling `cc_phase_run` with this plugin's root and every argument unchanged. Without taskmaster (or with one before 0.56.0) the block's fallback writes or clears the same file the commands used to write by hand (round 2, 2026-12-09). No taskmaster for the project: it runs nothing, prints nothing and exits 0, for a write and a clear alike. Why the resolver is a block and what it decides: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.
- **Why a script per plugin.** Plugins install alone and cannot source each other, and a command body cannot carry a function a gate reads, so each plugin that writes a sentinel through taskmaster ships this copy.
- **Caller.** `commands/work.md`, the quick lane's `build` write and its clear. Before 0.21.6 the command described the resolution in prose for the model to run (sibling path, the CLI's `installPath`, this marketplace's newest, the cache-wide `find | sort -V`) and wrote the JSON by hand when none was found or the one run left no per-session file.
- **Proof.** `scripts/__tests__/phase.test.sh`: a round trip through the source-checkout writer, silence with no taskmaster, and work.md naming this script for the write and the clear and spelling no JSON (red on the 0.21.5 text).

## plugins/code-architecture/scripts/__tests__/drift-review-cleanup.test.sh

Written 2026-12-09 for backlog P10 (F49, the drift-review half; code-review's `rv/` half was #356). Standing: `gate` for what the two lines make and remove; `recorded` for a session running them.

- **What shipped that made it exist.** `skills/drift-review/SKILL.md` step 0 said "Nothing is persisted" while step 2 wrote `.cc-artifacts/code-architecture/rv/diff-<short HEAD>.patch` for the independent reviewer and nothing ever removed it. In one checkout code-review's matching `rv/` had reached 13 MB (#356), so the same shape here was a disk leak with a false sentence beside it.
- **Why a reservation line, not a named file.** The first cut kept the `diff-<short HEAD>.patch` name and deleted it by that name. PR #363's review (host built-in, confirmed by a refuter) showed two reviews in one checkout at one HEAD share that file, so the first to finish deleted the patch the other's reviewer was still reading. `mktemp` gives each run its own file; the line prints its absolute path because Claude Code keeps the shell's directory across calls, and a session sitting in a subdirectory otherwise swept and deleted nothing (a finding the refuter dropped as pre-existing, closed here anyway).
- **Round 2 (the coordinator's review).** The reserved file is renamed to end `.patch`, because `code-reviewer` and `architecture-reviewer` start their step 0 only on a `diff-*.patch` name. The line takes the root as `top=$(git rev-parse --show-toplevel) && cd "$top"`: written as `cd "$(git rev-parse …)"`, a shell outside a work tree ran `cd ""`, which zsh (the Bash tool's shell on this machine) and bash 3.2 treat as staying put, so a stray `.cc-artifacts/` appeared in the cwd; bash 5.3 refuses `cd ""`, which is why a bash-only run missed it. The non-git case runs under zsh when it is installed and under bash 3.2 in CI's container.
- **Why a day, not 14 days.** code-review keeps its `arch-*.md` files for reuse across reviews of one commit; drift-review reuses nothing, so the sweep only has to tell an interrupted run's leftover from another session's live review. A review that has not returned after a day is taken as dead. The sweep takes `diff-*`, so an older version's `diff-<sha>.patch` goes too.
- **Why `-exec rm -f` and not `-delete`.** command-guard's destructive-guard asks before `find -delete` and lets `-exec rm -f` and a literal `rm -f -- '<file>'` through, checked here against the guard itself when it sits beside this plugin (the `-delete` form is the control).
- **Proof.** 25 checks; against 0.21.6's SKILL.md, and against the PR's first commit, the harness exits 1 at once ("carries no reservation line"). Cases: an absolute path under the root's `rv/` from a subdirectory of a repo whose path holds a space, nothing made in the subdirectory, the `.gitignore` written once and never rewritten, two reservations at one HEAD getting two files, the 3-day and 25-hour sweeps, the 23-hour and fresh keeps, other names, a symlink and a symlinked `rv/` kept, the delete taking only its file from a subdirectory and a second delete silent, an interrupted run cleaned by the next run, every reserved name ending `.patch`, a non-git directory (bash and zsh) and `.git/` making nothing, and the guard cases. Against round 1's text, 3 fail on the host (the `.patch` cases and zsh) and 4 under bash 3.2.

## plugins/code-architecture/scripts/__tests__/decision-record.test.sh

Written 2026-12-09 for backlog P10 (WP24 / Q6, pick CA-Q3 (a) narrowly: a MADR-lite record only when a service or data boundary moves, asked first, written only where the repo keeps records or at a path the user names). Standing: `gate` for what the directory line prints; `recorded` for the boundary test, the question and the write, which only a live session shows.

- **Why a line and not prose.** "Where the repo already keeps decision records" is a lookup a model can get wrong by guessing `docs/adr/` into a repo that has none, which is the one outcome the pick forbids. The line makes the lookup a command whose output the harness can check: `.adr-dir` (adr-tools' record of a custom directory) first, then `docs/adr`, `docs/decisions` (MADR's default), `doc/adr` (adr-tools' default), `adr`; nothing printed means the repo keeps none. It runs from the repo root in a subshell, so it leaves the caller's directory alone, and finding nothing prints `none <root>` with exit 0, not a red tool call. It prints an absolute path: the first cut printed `docs/adr` relative to the root, and PR #363's review (confirmed by a refuter) showed a session in `services/billing` would then number from its own empty `docs/adr` and write a misplaced 0001 there. Round 2 (the coordinator's review) found the same on the other branch: with nothing found the offer named `docs/adr` "at the repo root" while the line printed no root, so the line now prints `none <root>`.
- **Proof.** 19 checks; against 0.21.6's SKILL.md the harness exits 1 at once ("carries no decision-record directory line"), and against the PR's first commit 10 fail (each wants an absolute path), and against 0.21.6's `system-architect.md` the citation check fails. Cases: `docs/adr/`, `docs/decisions/`, neither (`none <root>`, nothing made, also from a subdirectory: 3 red against round 1), both (`docs/adr` first), `doc/adr`, `adr`, `.adr-dir` winning and falling through when its directory is missing, a file named `docs/adr`, `.adr-dir` holding an absolute path with a space, a subdirectory start, a repo path with a space, the cwd unchanged, and a non-git directory.
- **Limits.** Records kept anywhere else (`docs/architecture/decisions`, a wiki) are not found; the question then offers a path and the user may name theirs.

## plugins/code-architecture/scripts/__tests__/solid-control-regex.test.sh

Written 2026-12-09 for backlog P10 (L-334, the independent review of #334 on 2026-12-06: six grader gaps). Standing: `gate` for the regex grader; the four llm graders have no harness, since only a paid run with a judge exercises them, and none is planned (CA-Q1 = keep).

- **Why node first.** The eval runner is Claude Code, a Node program, and the review that found the gaps checked the pattern with its RegExp. python3's `re` reads this pattern the same way for ASCII input, so it is the fallback; with neither the harness prints SKIP.
- **What it pins.** A `TaxPolicy`-shaped definition fails the grader after an indent, a diff `+`, a quote `>` or a `>>>` prompt (the last three were the review's "diff-prefixed class lines pass", widened to the two other prefixes a pasted sketch carries), in snake_case (0.21.x's CHANGELOG called the regex blind to it; it never was) and in capitals; prose, inline code in a sentence, a `TaxCalculator`, a `def`, a diff's removed line and a bullet do not. It also pins the blind spot the case's description now names: a definition inside a fence fails even when the prose around it declines.
- **Proof.** 16 checks; 4 fail against 0.21.6's `case.yaml` (the `+`, indented `+`, `>` and `>>>` lines).

## plugins/code-architecture/skills/ (prompt fault sweep, 2026-12-19, 0.21.12)

Every command, agent, SKILL.md and reference the skills tell the model to read was read whole and each
path, skill, command, script and flag it names was checked against the tree. Faults fixed, the full list
with file:line in `.cc-artifacts/program-2026-12-19/prompt-sweep-task-runner.md` (gitignored):

- coding-entry's triage order was circular. The risk clause ran "before every row except the whole-product
  and research ones" while the idea row ran "before the whole-product row", so a vague idea touching auth
  had two readings (brainstorm, or taskmaster:task). The idea row joins the exemption: brainstorm ends in
  `/taskmaster:task`, so a risky idea still gets its spec.
- surgical-edits said "match the file's existing style"; low-cognitive-load, system-architect and the
  discipline preamble say never match comment density. The reference now names the exception.
- plan-before-code restated step 3 as a whole section, and its `references/worked-example.md` was one
  sentence pointing at a "fuller narrative" it did not hold; both were cut, the sentence inlined.
- drift-review's independent reviewer had no return shape; work.md's `--lane program` had no steps;
  system-design pointed code structure at "code-architecture", its own plugin since the 2026-09-14 merge.

No harness was added: each fix is prose a model reads, and a grep for the new sentence would pass with the
rule ignored, which is the theater test's failure. Standing: recorded.

## plugins/code-architecture/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. `/code-architecture:coding-task` yields to both `/work` and `coding-entry`, since the territory check reads every pair. solid-principles and yagni-check got nouns of their own and yield to architecture-reviewer, whose review covers both: one shared noun would have needed a blessing for every pair of the five artifacts. system-design shares `system-topology-design` with system-architect and yields to it, as resilience's rubric skills yield to their agents.
