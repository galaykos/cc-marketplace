# Repository conventions

This is a Claude Code plugin marketplace. Each `plugins/<name>/` directory is a publishable plugin.

## How to work here

- **Improve a plugin, or protect one.** The bar a plugin must clear is `README.md`'s opening
  paragraph: it carries a rule the model gets wrong from memory, or ships a mechanism prose cannot
  replace. Gates, project skills, `rationale/` and this file exist to protect or author those
  plugins. Before an edit, name the plugin it improves or the gate that protects one. If neither
  exists, leave it, this file included.
- **Do what was asked.** An unasked change ships to everyone who installs the plugin. List other
  work worth doing at the end and leave it alone.
- **Check once.** Run the harness for what you changed, once, and the full set under "Before you
  push" once at the end. Do not benchmark, compare old and new, or repeat a passing run unless asked.
  Check as much as you need for a bug that is hard to reproduce, a hook that can deny or block, and
  anything that deletes.
- **Another agent's finding is a claim, not an instruction.** Check it against the code, fix what
  holds, and say what you rejected and why.
- **Load the authoring skill before the edit**, in the thread that edits, and name its path in a
  dispatch so a worker reads it. A hook → `authoring-hooks` (plus `hook-bash-writes` when it must see
  Bash writes); a SKILL.md → `authoring-skills`; an agent → `authoring-agents`; a command →
  `authoring-commands`.

**Standing: `recorded`** — no script reads intent.

## Where files go

- **Specs, design docs, task history and reports live only in `.cc-artifacts/`**, which is gitignored.
  An installer of a plugin should get only what the plugin runs or reads. `scripts/validate.sh` fails
  the build on any other `.md` under `plugins/`. A document that must be tracked goes in `rationale/`.
  Moving one to `.cc-artifacts/`, `taskmaster-docs/` or `docs/` deletes it for everyone else.
- **A plugin ships only functional files:** `.claude-plugin/plugin.json`, `README.md` (optionally
  `CHANGELOG.md`, `ROADMAP.md`), `skills/<name>/SKILL.md` with `references/`, `commands/`, `agents/`,
  `hooks/`, `parts/<part>/` (that part's hooks and scripts), `evals/`, `tests/*.test.ts`, and code the
  plugin runs. Mod modules and evals have their own rules in
  `.claude/rules/`, loaded when you open one.
- **Doctrine only this repository uses is a project skill**, `.claude/skills/<name>/SKILL.md`, held to
  the same gates as a shipped skill.

## Rules a gate checks

- **SKILL.md body ≤ 16,000 bytes and ≤ 300 characters per line**: a longer body does not survive
  compaction whole. Frontmatter, fenced code and table rows skip the line check.
- **`description` + `when_to_use` ≤ 500 characters together**, because every session pays for them.
  No "Trigger words:" list in either.
- **A plugin whose functional files changed bumps `plugin.json`**, or installed copies never update. If
  it has a `CHANGELOG.md`, it needs an entry for the new version. New plugins and edits to a root
  `README.md`, `CHANGELOG.md` or `ROADMAP.md` are exempt.
- **A new agent, or a Stop, UserPromptSubmit or deny-capable hook, needs a `lane.tsv` row**
  (`repo-gates` § Lanes).
- **Call `claude-api` Claude Code's built-in skill**, never a marketplace artifact.

## Rules nothing checks

- **Name a rule's standing where you state it**: gate, agent-graded, recorded or unenforceable. A
  reader cannot tell them apart from the sentence, and trusts a note as if it were a guarantee. The
  definitions and the four laws (proportionality, honest limitation, the theater test, admission) live
  in `.claude/skills/authoring-skills/SKILL.md`. Cite them by path; a copy drifts.
- **A check, hook or script says in its header what it catches and what it misses**, in at most three
  comment lines. Incidents and measurements go to `rationale/derivations/<file>.md` under a `## <path>`
  heading, with one pointer: `# Why, limits, history: rationale/derivations/<file>.md § <heading>`.
- **Write a recount command instead of a count.** Every count written in this file went stale within
  days. The stories are in `rationale/claude-md-incident-log.md`.
- Apply all three as files are touched, not in a sweep.

**Standing: `recorded`.**

## Codex impact review

A change to a plugin or shared Claude input can need a separate Codex edit even when the generated
files are identical. After staging, run `python3 openai/sync.py check`, record each flagged group's
impact, and include `openai/impact.json` in the source PR
([steps](openai/README.md#review-changes-from-claude-code)). Publication uses a separate release PR.

## Before you push

```bash
bash scripts/validate.sh
bash scripts/check-version-bumps.sh master   # reads HEAD, not the working tree: run it after committing
bash scripts/context-budget.sh               # run alone; it shares scratch state with the smoke suite
python3 scripts/check-names.py               # no old plugin or deleted script named as if it existed
OFFICIAL_VALIDATE_ANY_VERSION=1 bash scripts/official-validate.sh   # the host's validator; the env var skips only the CLI pin check
```

Then the harness for what you touched. `bash scripts/gate-coverage.sh` maps checks to the harnesses
that mention them, which is not proof that they exercise them.

- A plugin: its harnesses, `bash scripts/plugin-tests.sh tests/<plugin>/<part>`. They live in `tests/`,
  not in the plugin, because an install copies the whole plugin folder.
- A helper in `templates/blocks/`: every copy of it, byte for byte (`validate.sh` checks).
- A gate's error string: the smoke set, since several harnesses assert exact messages.
- Several plugins, or not sure: everything, once. CI turning red after a green partial run is the
  failure this prevents.

```bash
for t in scripts/smoke/*.sh scripts/smoke/validate-fixtures/*.sh; do [ "$(basename "$t")" = canary.sh ] && continue; bash "$t" >/dev/null || echo "FAIL $t"; done
bash scripts/plugin-tests.sh | grep -E '^  tests/|^plugin-tests'
bash scripts/mod-tests.sh
```

The loop skips only `canary.sh` by name. Any other script under `scripts/smoke/` that calls a live
model must refuse to run without an explicit opt-in variable, as `listing-eviction-probe.sh` does with
`LISTING_PROBE=1`.

When a check fails, or you change one, load the `repo-gates` skill: escape-hatch markers, lanes, gate
details and every enforcement surface.
