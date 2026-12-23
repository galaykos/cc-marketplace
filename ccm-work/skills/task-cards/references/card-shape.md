# Card shape — standing of each rule

Template: the SKILL body. Tags name what the author DECIDED; attributes carry the
evidence (a forbidden file's why, an interface's consumer, an edited file's line). It
earns its place at authoring time only, via the **gate** rows (why:
`rationale/2026-09-26-taskmaster-prose-derivations.md`).

**Gate** below means gate on write: `parts/taskmaster/hooks/lint-on-write.sh` runs the row's lint on every
Write, Edit or MultiEdit of a card (`tasks/<set>/[0-9]*.md` holding a `<card>` or `**Verify:**` line,
or named by `00-INDEX.md`), of `00-INDEX.md` (`card-set-lint.sh` only, and not while ccm-work's
registered run of this session names that index; a run file that names no session silences it in every session) or of a spec (`specs/*.md` holding `## Ambiguity ledger`, or not named `*-design.md`) under
`.cc-artifacts/taskmaster/`, and a FAIL comes back to the model as block feedback carrying the
lint's own line. The write stands. The residual: a file written through Bash is linted only when
someone runs the lint by hand (gate when run); a model can ignore the feedback; a card edited after
its index is checked against the set only when the index is next written; with no `jq`, or with
`CC_TASKMASTER_LINT=off`, nothing runs.

## What has teeth

| rule | standing |
|---|---|
| `<goal>`, `<facts>`, `<must>`, `<proof>`, `<depends-on>`, `<agent>` present | **gate** — `card-shape-lint.sh` `missing-section` |
| exactly one `<verify>`, on one line | **gate** — `verify-count` / `verify-multiline` |
| `<proof>` has at least one `<criterion>` with text | **gate** — `no-criterion` |
| a `<criterion>`'s `ref` is one spec criterion id, `ref="C<n>"` | **gate** — `criterion-ref` |
| each `<facts>` `<file>` has `mode`; `mode="edit"` has `line` | **gate** — `file-mode` / `file-line` |
| each `<must-not>` element has a non-empty `reason` | **gate** — `must-not-reason` |
| every `<interface>` has `consumer` | **gate** — `interface-consumer` |
| every `<interface>` has `kind` from `payload event factory state route component signature` | **gate** — `interface-kind` |
| every `<reuse>` has a non-empty `path` and `symbol` | **gate** — `reuse-shape` |
| every `<invariant>` has `id="I<n>"` and opens and closes on one line | **gate** — `invariant-id` |
| a `<reuse>` path exists (or a sibling card creates it) / its `symbol` appears in that file | **gate** / **WARN** — `card-paths-lint.sh` `reuse-missing` / `reuse-symbol` |
| an `<invariant>` id exists in the spec's `## Shared state & invariants` and its text equals that row's Invariant cell | **gate** — `card-set-lint.sh` `invariant-unknown` / `invariant-drift` (spec path read from `00-INDEX.md`; no spec found → NOTE, unchecked) |
| a spec invariant no card cites | **WARN** — `card-set-lint.sh` `invariant-orphan` |
| an id a card cites, `<criterion ref="C3"/>` or `<criterion ref="C3">text</criterion>` in `<proof>`, is one the spec's `## Success criteria` numbers (`C3. …`) | **gate** — `card-set-lint.sh` `criterion-unknown` (spec found as for an invariant; no spec found → NOTE, unchecked; a set whose cards cite none is not checked) |
| a numbered spec criterion no card cites / an id numbered twice / cards that cite none while others do | **WARN** / **WARN** / **NOTE** — `card-set-lint.sh` `criterion-gap` / `criterion-dup` / `criterion-uncited` |
| the card proves the criterion it cites | **agent-graded** — coverage-check; a wrong but existing id passes every lint |
| a card that touches shared state carries its `<invariant>`; the `<reuse>` is the right code to extend | **agent-graded** — spec-redteam and the reviewer; no lint knows what a diff will touch |
| every `<skill>` has `name` | **gate** — `skill-name` |
| `<agent>` value is in the closed vocabulary | **gate** — `agent-vocabulary`, list read from `agent-tags.md` at run time |
| the `<verify>` text names an assertion | **gate** on write, a denylist (gate when run by hand) — `verify-teeth-lint.sh` blocks known-weak forms; a pass means "not obviously toothless", never proven teeth |
| a UI card's `<verify>` is more than types/lint/build/grep | **WARN** — `verify-teeth-lint.sh` `ui-static-only` |
| a UI card has one `<walk surface="/route" widths="1280,375">state</walk>` in `<proof>` | **agent-graded** for presence; the group-close walk reads it (ccm-work `skills/task-execution/references/ui-walk.md`) |
| a `<walk>` surface is not a media file (`.png`, `.glb` …) | **gate** — `card-shape-lint.sh` `walk-surface` |
| a look check on a render goes in `<change>`: render to PNG, Read it, state what it shows | **agent-graded** — Read views images only (video/audio/3D: render first) |
| a card needing a browser names its driver in `<verify>`/`<walk>` (Playwright MCP, a `playwright` dep) | **agent-graded** — "browser smoke" alone once sent a worker to an uninstalled host extension |
| a framework card names a skill at all (not empty, not `none`) | **gate** — `skills-stamp-lint.sh` `framework-card-no-skill` |
| the skill a card names is one an installed plugin ships | **WARN** — `skills-stamp-lint.sh` `unreachable-skill` |
| no unreplaced template token (`__B__`, `{{CARD_ID}}`); a `mode="edit"` file exists; a path `<verify>` runs exists or this/a sibling card creates it | **gate** — `card-paths-lint.sh` `placeholder` / `edit-missing` / `verify-target-missing` (retro 2026-11-05: cards halted on all three) |
| set order: real acyclic `<depends-on>`; every producer precedes its consumers | **gate** — `card-set-lint.sh` |
| a bare `<skill>` stamp shadowed by a same-named project skill (`.claude/skills/<name>`, a plugin's, a known Laravel Boost twin) | **WARN** — `skills-stamp-lint.sh` `shadowed-skill` (prints the `plugin:skill` stamp) |
| a limit is proved by lowering it in the test, not exceeding a production-sized constant | **agent-graded** — spec-redteam and the reviewer; no lint reads a criterion's size |
| a `<criterion>` describes behaviour, not the diff | **agent-graded** — coverage-check reads it; no script can |
| a `guided` card's `<change>` opens `Direction (…):` with no edit list | **agent-graded** — `spec-ledger-lint.sh` reads only the spec's `Detail:` |
| a `reason` is true; the `<change>` is the right change | **agent-graded** — spec-redteam and the reviewer |
| the lints ran at all | **gate** on write for a Write, Edit or MultiEdit (`parts/taskmaster/hooks/lint-on-write.sh`; the set-wide `card-set-lint.sh` runs only when `00-INDEX.md` is written); **recorded + observed** for a Bash write — `parts/taskmaster/hooks/card-lint-observe.sh` warns once per run (main thread) on a card with no record |

`<file>`, `<interface>`, `<reuse>`, `<invariant>`, `<skill>`, `<verify>`, `<walk>`, `<agent>` are one per line — the
scripts grep them. `<change>`, `<current>`, `<target>`, `<criterion>`, `<rule>` may span lines.

## Legacy cards

A card with no `<card>` wrapper and a `**Verify:**` line is the pre-0.45.0 bold-label
shape. All four linters accept it: the shape lint NOTEs and exits 0; the other
three read the bold line when no element exists, so in-flight sets keep running.
task-cards never emits it; dropping the branch is a later release's call.
