---
description: Read and build the project brain codebase map — /ccm-work:brain prints the map, /ccm-work:brain <area> prints one area, /ccm-work:brain index refreshes changed areas (--full rebuilds all).
argument-hint: "[area | index [--full|<area>]]"
---

# /ccm-work:brain

Read or build the **brain map** — a terse `.cc-artifacts/brain/INDEX.md` table of contents (one
line per area, injected at session start) plus per-area `.cc-artifacts/brain/<area>.md` detail
files (files, key classes, meaning) loaded on demand. A map built before 2026-11-14 is in
`brain/`: while `.cc-artifacts/brain/` does not exist, read it there; the next `/ccm-work:brain index`
copies it over.

Parse the first token of `$ARGUMENTS` and act:

## `index` — build or refresh (reserved word)

Dispatch the **indexer** agent (`subagent_type: ccm-work:indexer`, this plugin's `agents/indexer.md`)
with a prompt naming the mode the argument after `index` implies, as the indexer reads it
(`--full`, `<area>`, or none):

- **no argument** → **incremental** (default): the indexer diffs what changed since the map's
  `built:` hash and re-indexes only the affected areas. If no map exists yet, it bootstraps
  a full build instead.
- **`--full`** (or `all`, passed on as `--full`) → full rebuild: re-pick areas and rewrite everything. Use after adding
  a whole new subsystem — this is the only mode that discovers new areas.
- **`<area>`** → rebuild just that one area.

Report the indexer's summary (mode, areas refreshed, any unassigned new files it suggests
`--full` for, `built:` hash).

`index`, `--full`, and `all` are reserved — never treated as area names. `decisions` is
reserved the other way: it is an area name, but the indexer never re-picks it from the code.

## `<area>` — print one area

Any other non-empty argument is an area name:

- Print that area's **`<area>.md` detail file** (files, key classes, meaning) — this is
  where the depth lives.
- If no detail file exists but the area appears in `INDEX.md`, print its one-line entry
  and note no detail file was built (suggest `/ccm-work:brain index <area>`).
- If the area is unknown (no detail file and no `INDEX.md` line), print `no such area: <area>`
  followed by the known area names (the `- <area>` lines in `INDEX.md`).
- `/ccm-work:brain decisions` takes exactly this path: it prints `decisions.md`, the append-only
  ledger of approach picks the indexer copies from `.cc-artifacts/approaches/deliberated.json`
  (ccm-work plugin) on every `/ccm-work:brain index`.

## empty — print the whole map

No argument:

- Print `INDEX.md`.
- If it does not exist, tell the user to run `/ccm-work:brain index` to initialize the map.

## Hard rule

Read the map and (via the indexer) the codebase only. **Never modify, move, or delete
any file outside `.cc-artifacts/brain/`.** This command surfaces and builds the map; it does not touch
source, docs, or sibling plugins.
