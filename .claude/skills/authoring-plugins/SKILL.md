---
name: authoring-plugins
description: Use when assembling or restructuring a Claude Code plugin — layout, plugin.json, marketplace registration, versioning, README/CHANGELOG, validation gates.
---

## Layout

A plugin is a directory under plugins/ with one required manifest and
any mix of content directories:

    plugins/<name>/
      .claude-plugin/plugin.json   required manifest
      skills/<skill>/SKILL.md      knowledge loaded on contextual triggers
      agents/<agent>.md            delegated personas for the Agent tool
      commands/<command>.md        explicit user-invoked slash actions
      hooks/hooks.json             mechanical event handlers + scripts
      README.md                    optional, recommended once non-trivial

Every content directory is optional; ship only the kinds the plugin
actually needs. An empty scaffold directory is clutter, not foresight (Admission law).

## plugin.json

Four core keys — name, version, description, author:

    {
      "name": "<name>",
      "version": "0.1.0",
      "description": "<one sentence: what it does and when it fires>",
      "author": { "name": "<who>", "email": "<where>" }
    }

- name must equal the directory name under plugins/ and the marketplace
  entry name — the validator cross-checks all three
  (scripts/validate.sh, the marketplace-entry check).
- New plugins start at 0.1.0.
- Never declare `dependencies`. Measured on CLI 2.1.283 (2026-09-26): a
  fresh install pulls them in, but an update that ADDS one leaves it
  uninstalled and the plugin then fails to load — so a companion added
  later disables every existing install. `validate.sh` fails the key
  (`pc_plugin_dependencies`, which carries the measurement); the four
  meta-bundles were retired for it.
- Add no extra keys beyond `userConfig`; the manifest is a registration record.
  `userConfig` declares a plugin's off-switches as `/config` options — each one
  mirrors an env var the hooks read through `cc_option`, carries today's default,
  and is never `required` (a required option forces a prompt at install).

## Registration

Every directory under plugins/ must be listed in
.claude-plugin/marketplace.json — validators reject orphan dirs
(scripts/validate.sh, the orphan-directory check). The entry shape:

    {
      "name": "<name>",
      "source": "./plugins/<name>",
      "description": "<same story the plugin.json tells>"
    }

Add the marketplace entry in the same change that creates the
directory. A plugin directory committed without its entry fails
validation immediately, and a "register it later" plan leaves the tree
broken for everyone in between. Creation and registration are one
atomic step.

## Companions and install paths (the rider validation cannot catch)

There are no bundles. Users install through `all-plugins` (every plugin, at the time they run
it) or `/stack-scan:suggest` (a picked set from repo evidence). So a new plugin is
not done when its files pass validation:

- **The README leaf count** is gated (`validate.sh`); keep it in step.
- **A companion is prose, never a manifest key.** If the plugin needs another to
  work (craft-layer needs ui-ux and ui-libraries), say so near the top of its README
  with the exact `claude plugin install <name>@cc-plugins-marketplace` line, and add
  the pair to plugin-scout's companion rows
  (`plugins/stack-scan/skills/plugin-scout/references/signals.md`). Nothing checks
  the prose is true; `pc_scout_names` checks only that the names are live.
- **Scout reachability.** A plugin earned by a manifest signal needs a
  `signals.md` row, or it only ever appears in tier 3.

Do this in the same change as the addition. "Add the companion notice later" is the
same broken-tree trap as skipping marketplace registration.

## Composition: pick the smallest artifact

Each artifact kind answers a different question — choose by trigger,
not by habit:

- Skills carry knowledge and judgment. They fire contextually when the
  dispatcher matches their description; the model decides relevance.
- Agents are delegated personas: a system prompt plus tool set that
  runs a whole subtask and reports back. Use when work benefits from
  isolation, not just knowledge.
- Commands are actions the user starts by name. The model can start one from its
  description too, unless the file sets `disable-model-invocation: true`
  (authoring-commands, "Frontmatter").
- Hooks are mechanical guarantees bound to events. Use only when
  missing even one firing is unacceptable; they run without judgment.

Prefer the smallest artifact that does the job: a skill before an
agent, an agent before a command-plus-hook apparatus. A plugin whose
every feature is a hook is usually a skill wearing armor; a plugin
with one command and no knowledge is usually a shell alias. This is
the Admission law — `authoring-skills`, "The four laws".

## Release hygiene

- Bump the plugin's version on every functional change — skills, agents,
  commands, hooks. Edits to only the plugin-root README.md, CHANGELOG.md or
  ROADMAP.md are exempt. An unchanged version number on changed content
  makes installs undiagnosable.
- A plugin that ships a `CHANGELOG.md` gets an entry for every new version
  (`scripts/check-version-bumps.sh`, gate); one without it draws a WARN.
  The root `CHANGELOG.md` records marketplace releases.
- Keep one README table row per plugin in the marketplace root README,
  so the catalog reads at a glance without opening directories.
- Keep plugin.json description and marketplace description telling the
  same story; drift between them confuses discovery.

## Validation gates

Run bash scripts/validate.sh before committing. It enforces, among
other rules:

- every marketplace entry resolves to a directory with a valid
  plugin.json whose name matches (scripts/validate.sh, the marketplace-entry check);
- every plugins/ directory is registered — no orphans
  (scripts/validate.sh, the orphan-directory check);
- every SKILL.md has matching name, a description, and a body within the
  16,000-byte ceiling (scripts/validate.sh, the SKILL.md body-budget check);
- every doc string shaped like /<plugin>:<command> names a registered
  plugin (scripts/validate.sh, the command-reference check);
- every hooks.json parses and its scripts are executable
  (scripts/validate.sh, the hooks.json check).

Treat a red validator as a broken build, not a suggestion.

## Failure modes

- Orphan directories. A plugin dir without a marketplace entry fails
  validation and is invisible to installs — worst of both worlds.
- Name mismatches. Directory says one thing, plugin.json another,
  marketplace a third; the validator flags it, but the fix is one
  name chosen once and propagated everywhere.
- Dangling command references. Docs mentioning a
  /<plugin>:<command> for a plugin that was renamed or never
  registered fail the reference check and mislead readers.
- Versions never bumped. Ten content changes at 0.1.0 means no one —
  including you — can tell which behavior any install actually has.
- Kitchen-sink plugins. Unrelated skills bundled under one name force
  users to install everything to get anything; split by audience (Admission law).
