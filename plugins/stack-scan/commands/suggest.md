---
description: Scan manifests, suggest every marketplace plugin in three tiers, install the picks. `--yes` auto-installs tiers 1-2; `--full` installs everything stack-relevant after one confirm. `--all` pages every row; `--persist` or `--global` sets scope; `--sync` reconciles the project's enabled set by scope. `--skills [query]` searches skills.sh for third-party skills instead, explicit picks only, never auto.
argument-hint: [path] [--yes] [--all] [--full] [--stack a,b,c] [--persist | --global] [--sync] | --skills [query]
disable-model-invocation: true
---

Parse $ARGUMENTS, then hand the run to a skill of this plugin. Empty arguments: plugin
mode on the repository root.

## Parse

1. **`--skills` first.** Present: the rest of $ARGUMENTS is a free-text skills.sh query,
   possibly empty, and the run is skills mode. Beside `--yes`, `--full`, `--all`,
   `--stack`, `--persist`, `--global` or `--sync` it aborts with one line: skills.sh content
   is unvetted, so that side has no auto-install or scope flag, a rule of the
   `vercel-skills-scout` skill and not an omission.
2. **Plugin mode otherwise.** Take `--yes`, `--all`, `--full`, `--persist`, `--global`,
   `--sync` and `--stack <tokens>` (also `--stack=<tokens>`; the token after `--stack` is
   consumed first). What remains is the scan path, the repository root when nothing remains.
3. **Abort before Preflight**, so before the marketplace-add prompt can fire, with one line:
   - `--persist` with `--global`: ask for exactly one of them.
   - A bare `--stack`, an empty token, or a token outside the token column of the
     `plugin-scout` skill's `references/stack-relevance.md`: print the accepted list. A
     positional argument that is itself a token (`--stack laravel, react`) gets the hint
     `did you mean --stack laravel,react`, never the scan root.
   - `--sync` beside `--global`, `--full`, `--all` or `--stack`: sync works on this
     project's scopes only.

   Every other combination runs. Where a flag does nothing beside another (`--all` under
   `--yes` or `--full`, `--stack` without `--full`), the skill's `references/flags.md`
   says so, and the run says so too rather than dropping it silently.

## Run

- **Plugin mode:** invoke the `plugin-scout` skill from this plugin with the parsed flags
  and path, and follow it end to end: Preflight, Detection, Report, Install, Flags.
  `--full` swaps the inventory and picker for its plan (`references/flags.md`); `--sync`
  swaps Report and Install for `references/sync.md`.
- **Skills mode:** invoke the `vercel-skills-scout` skill from this plugin. A non-empty
  query replaces its Detection; every other step runs as the skill says.
