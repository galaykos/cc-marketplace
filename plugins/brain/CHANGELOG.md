# Changelog — brain

Consumer-facing changes only. Newest first. Started at 0.4.6; earlier versions have no entries rather than invented ones.

## 0.6.1 — 2026-12-22

- **A small map refresh waits for your task.** With 1–5 files changed since the map was built, the session-start hint told Claude to refresh it before other work, on resume and after compaction too. It now asks for the refresh once your task is done. Standing: gate for the text (`inject-hook.test.sh`); the order is recorded.
- Plain wording instead of capitals and repeated rules. Standing: recorded.

## 0.6.0 — 2026-12-19

- **`decisions.md` records the picked shape, its reason and its kill-trigger.** The approaches plugin's marker has carried `shape`, `why` and `kill_trigger` since its `mark-deliberated.sh` took those flags, but the indexer still read the marker as task, by and at only and wrote `_not in marker — fill in_` in all three slots. It now copies each field the marker holds, and writes the placeholder only for one it lacks. `/brain index <area>` with a name the map does not list returns `no such area` and the known names instead of creating an area, which only `--full` does; `/brain index decisions` is the exception and builds the ledger even before the map has its line; the command dispatches the indexer as `brain:indexer` and passes `all` on as `--full`. Standing: recorded — no script reads what the indexer writes.
- **Lane rows for /brain:brain.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.5.4 — 2026-12-10

- **A session in a symlinked directory finds the project's map.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the map was looked for one or more directories above the repository. It is now looked for at the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. Standing: gate — `route.test.sh` in skill-router.

## 0.5.3 — 2026-12-10

- **A delegated task-runner run counts as a run.** The SessionStart hook offers the map refresh, rather than ordering it, while a run's scope lock would flag the write. It looked for `scope.json` alone, and a delegated run's workers write `scope-<id>.json`. With task-runner installed its `run-state.sh` names a live run's locks, so a leftover file from an earlier registration no longer counts; without it, or for a run that is not live, any scope file on disk does. Standing: gate — `inject-hook.test.sh` (`scope-<id>.json`) and task-runner's `run-state.test.sh` (the leftover file, each state).

## 0.5.2 — 2026-11-23

- **The indexer writes the map at the repo root from any subdirectory.** It resolves the root once and runs every command as `git -C <root>` with absolute paths. Before, a session started in a subdirectory built a map where the SessionStart hook never reads. Standing: recorded.

## 0.5.1 — 2026-11-21

- **Standing labels say what holds them.** The indexer's `## Notes` carry-over and decisions entries, and its `.cc-artifacts/brain/`-only write boundary, were labelled agent-graded with no reviewer behind them; `agents/indexer.md` and the README now say **recorded**, and the README names that the indexer holds Write, Edit and Bash with no hook on its writes. The README's "oriented immediately … no more re-scouting" now says the effect is unmeasured. No behaviour change.

## 0.5.0 — 2026-11-14

- **The map moved from `brain/` to `.cc-artifacts/brain/`**, the one folder a project gitignores for what plugins write during development. `/brain index` writes only there. A map built before this version still works: the SessionStart hook reads `brain/INDEX.md` until `.cc-artifacts/brain/` exists, and the next `/brain index` copies `brain/` into it once and never touches `brain/` again. A commit that changes only either folder is not drift. Standing: gate for the hook (`scripts/__tests__/inject-hook.test.sh`, 16 cases, three of them the fallback); agent-graded for the indexer's copy.
- **The map is no longer described as committed.** Ignored with the rest of `.cc-artifacts/`, it is local to each clone; the README says how a team tracks it instead. The staleness hint reads the commit the map was built against, so it works either way.
- **Two markers from other plugins are read from both places.** The approaches marker: `.cc-artifacts/approaches/deliberated.json`, else `.claude/approaches/deliberated.json`. The task-runner `scope.json` that turns the self-heal back into an offer: under `.cc-artifacts/task-runner/` or `.claude/task-runner/`. Standing: gate for the hook (`inject-hook.test.sh` cases 5 and 5b); agent-graded for the marker.

## 0.4.6 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/inject.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-brain.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).
