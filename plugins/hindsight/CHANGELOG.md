# Changelog — hindsight

Consumer-facing changes only. Newest first. Started at 0.12.2; earlier versions have no entries rather than invented ones.

## 0.14.7 — 2026-12-22

- Picked ideas become a brief ready to paste as a prompt, naming what to create and where; before, they were handed to a `/new-skill` command most projects do not have. Standing: agent-graded.
- The host's limit on running subagents is current: 64 from CLI 2.1.349. Standing: recorded.

## 0.14.6 — 2026-12-19

- **A harvest with no one to ask writes nothing and re-offers next time.** The apply gate asked through AskUserQuestion with no headless path, so a scheduled or `-p` harvest had no rule for its proposals, and marking the transcripts mined would hide them from the next harvest. Headless, it now applies nothing, points to the saved report, and leaves the transcripts unmarked so the next interactive harvest offers them again. The fan-out names the miner by its dispatch name, `hindsight:transcript-miner`, and a miner given a missing, empty or unreadable transcript returns `coverage | none: <reason>` as its first line, the shape the digest reads, instead of a free-form line. Standing: recorded — no script checks how the skill or the miner is followed.
- **The miners go out in waves the host accepts.** The fan-out said the host rejects launches past 20 running subagents. The documented rule is a default floor of 20 subagents running at once per session, moved by `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`, with `/subtask` forks and resumed subagents taking slots too. The harvest now sends waves of at most 20 less what the session already runs, and a launch refused with `Concurrent subagent limit reached` goes into the next wave: before, it counted as a failed miner, so its transcript went unmined that harvest. Standing: recorded.
- **Lane rows for the harvest skill.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.14.5 — 2026-12-18

- **A second profile's sessions are harvested.** With `CLAUDE_CONFIG_DIR` pointing at another profile, `select.sh` looked only under `~/.claude/projects`: it found none of the active profile's transcripts, refused to mark them, and still offered the default profile's. It now reads and marks `${CLAUDE_CONFIG_DIR:-~/.claude}/projects`; the ledger stays in `~/.claude/hindsight/`, and a row whose transcript belongs to another profile is kept but not offered. The harvest skill names that folder for the read, the `/add-dir` hint and the memory entries it writes (`memory/` sits inside the same `projects/<slug>` folder, so a work profile's findings land in the work profile's memory). The transcript miner counts a hook's firings by its attachment records, not by how often its text occurs: the 2026-12-18 harvest reported a skill-router nudge "after every write, 16 hits", and the transcript held each firing once as an attachment and again in API request records (3 occurrences per firing; the hook had fired once per skill per context). Standing: agent-graded. A trailing slash or a symlinked spelling of `CLAUDE_CONFIG_DIR` names the same profile, and the summary line counts the rows of another profile it did not offer. Gap-hunt probe HS1 is closed. Standing: gate — `scripts/__tests__/select.test.sh` (the probe's five inputs, each clause, a trailing slash, a symlinked spelling; the script as it stood fails four).

## 0.14.4 — 2026-12-14

- **A correction that reverses an existing rule replaces it.** Harvest only ever appended: a preference the user had since reversed got a second entry beside the first, in CLAUDE.md or in memory, and the next session read both. It now proposes the replacement (old and new quoted) or the removal, and a memory entry whose fact already lives in a tracked file, an issue or a PR is written as a pointer. Standing: agent-graded — no script compares a proposal with what is already written.

## 0.14.3 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_SKILL_LOG` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.

## 0.14.2 — 2026-11-23

- **A transcript a miner could not read is not marked mined.** Harvest warns before the fan-out that miners read `~/.claude/projects/`, outside the project, and suggests `/add-dir`; a miner reports a denied read as `denied: <error>`, and that transcript stays unmarked. Before, a denial looked like an empty transcript and was never offered again. Checked live 2026-11-23 (CLI 2.1.330, default mode): a subagent Read outside the project was denied, and the same Read succeeded with the directory added by `--add-dir`; `/add-dir` itself was not driven. Standing: recorded.

## 0.14.1 — 2026-11-21

- **`friction_events` stops counting the assistant's own prose.** `hooks/collect.sh` counts "rejected" only on `tool_result` lines, so a reply saying "the PR was rejected" no longer ranks a session higher. Standing: gate — `collect.test.sh` "agent friction" fails against the 0.14.0 hook. The README no longer claims the count only undercounts: two errors on one line count once, and a tool result that merely quotes "rejected" still counts.
- **Each miner's return opens with a `coverage` line** (`full`, or what was sampled), and the digest reports transcripts mined as full vs sampled.
- **The apply gate offers a category's top three by distinct-session count**, since a question holds four options and one is "Skip this category"; the rest are listed as candidates.
- **A compliance gap seen in two or more sessions with a mechanical signal also goes to the check destination**, not only to the report. Standing: agent-graded for the last three, as for the rest of the synthesis.

## 0.14.0 — 2026-11-14

- **Picked warnings go to `.cc-artifacts/hindsight/anti-patterns.md`**, not `.claude/hindsight/anti-patterns.md`. Claude Code refuses a Write into `.claude/` as a sensitive path, and `.cc-artifacts/` is the one folder a project gitignores for what plugins write during development. When only the old folder exists, the harvest copies it over once before the first pick and never touches it. The README says how a team tracks the file instead of ignoring it, and the proposed CLAUDE.md pointer may replace one that names the old path. Standing: agent-graded — the skill tells the model to copy, no script checks it.
- **Brain notes and the existing-coverage check use the brain map's new home, `.cc-artifacts/brain/`** (brain 0.5.0). A map still in `brain/` is read there, and copied over once before the first note is written. Standing: agent-graded.
- Unchanged: the ledger, reports and skill-use log stay under `~/.claude/hindsight/<slug>/`, outside the project.

## 0.13.0 — 2026-11-12

- **Removed: `/hindsight:claude-md` and its stale-reference script.** No logged use in 40 days on the maintainer's machine. For auditing a CLAUDE.md use the host's `/doctor prompt-audit` (Claude Code 2.1.283+).
- **Removed: the outcome check and `applied.jsonl`.** The before-and-after table opened every harvest. Its one real output graded six rules applied together as six identical "worsened" rows, so it could not tell rules apart. An existing `applied.jsonl` is ignored; delete it if you like. The harvest report has four sections now.
- **New: `scripts/select.sh` ranks the candidates and marks them mined.** Both were prose steps the model was asked to do by hand, and the marking was unreliable: on the maintainer's machine one harvest marked its sessions and the next marked almost none, so mined sessions were offered again. One row per conversation now: a resumed session used to count twice, and a forked session was offered beside its parent. Standing: gate in the marketplace repository (`scripts/__tests__/select.test.sh`, 31 cases).
- **New: `since N days` and `all projects`.** A harvest can take a date window. Other projects are read only when you ask for every project in so many words; the default is still the current one. Standing: recorded.
- **`hooks/skill-use.sh` no longer claims the harvest reads its log.** Nothing in this plugin does; the README says who does and how to turn it off.

## 0.12.4 — 2026-10-28

- **The `harvest` skill's description now reads in short, plain sentences.** Same triggers and outputs; it keeps the words the model matches it on.

## 0.12.3 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/claude-md-check.sh`, `scripts/outcome.sh`; `hooks/skill-use.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.12.2 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/collect.sh`, `hooks/skill-use.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-hindsight.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).
