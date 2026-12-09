# code-architecture: derivations of what its scripts do

The `##` headings name files under `plugins/code-architecture/`; each file's header carries a pointer to its heading, `# Why, limits, history: rationale/derivations/plugin-code-architecture.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day each entry was written.

## plugins/code-architecture/scripts/phase.sh

Written 2026-12-08 when the script shipped (backlog P03, WP7), not moved from code. Standing: `gate` for the copy (`pc_shared_blocks` holds its `cc_phase_writer` block to `templates/blocks/phase-writer.md`, and task-runner's `scripts/__tests__/phase.test.sh` holds the whole file equal to task-runner's copy but for its pointer line).

- **What it is.** The same script in task-runner, git-workflow and code-architecture: the state-root, phase-file and phase-writer blocks, then one line calling `cc_phase_run` with this plugin's root and every argument unchanged. Without taskmaster (or with one before 0.56.0) the block's fallback writes or clears the same file the commands used to write by hand (round 2, 2026-12-09). No taskmaster for the project: it runs nothing, prints nothing and exits 0, for a write and a clear alike. Why the resolver is a block and what it decides: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.
- **Why a script per plugin.** Plugins install alone and cannot source each other, and a command body cannot carry a function a gate reads, so each plugin that writes a sentinel through taskmaster ships this copy.
- **Caller.** `commands/work.md`, the quick lane's `build` write and its clear. Before 0.21.6 the command described the resolution in prose for the model to run (sibling path, the CLI's `installPath`, this marketplace's newest, the cache-wide `find | sort -V`) and wrote the JSON by hand when none was found or the one run left no per-session file.
- **Proof.** `scripts/__tests__/phase.test.sh`: a round trip through the source-checkout writer, silence with no taskmaster, and work.md naming this script for the write and the clear and spelling no JSON (red on the 0.21.5 text).
