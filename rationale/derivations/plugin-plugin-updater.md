# plugin-updater: why each file exists and what it was measured against (2026-11-13)

Written when the plugin shipped. Each `##` heading is the path a file's header points at with
`# Why, limits, history: rationale/derivations/plugin-plugin-updater.md § <path>`. Standing:
`recorded`. No gate reads this file. Its figures are as measured on the date above, on CLI 2.1.323.

## plugins/plugin-updater/scripts/plugin_updates.py

Origin: a one-off batch run on 2026-11-13 by two throwaway scripts. One compared `claude plugin
list --json` with each marketplace clone's manifest. The other ran `claude plugin update <id> --scope
<scope> --json` for every install that was behind or unresolvable, from the install's folder. 420
installs, 415 of them at local scope across about 16 folders. That run made 273 calls: 159 updated,
98 already current, 14 failed `not_found` (plugins the marketplace had removed: `renames` maps them
to null), 2 skipped (a folder that no longer exists).

- **Latest version.** The plugin's own `plugin.json` wins over the marketplace entry's `version` when
  both are set (host docs, plugins-reference "Metadata precedence", read 2026-11-13). A bare source
  resolves under `metadata.pluginRoot`; a `./` source resolves from the clone root. A remote source
  (github, url, git-subdir) has no local plugin.json, so only an entry `version` resolves it; with
  none, the host uses a commit sha and the script calls `update` to ask.
- **`claude plugin list --json --available` is not used**: it leaves installed plugins out.
- **One at a time**: every update rewrites `~/.claude/plugins/installed_plugins.json`.
- **stdin is /dev/null, never `-y` / `--accept-command`**: `--json` still shows a changed
  marketplace-declared command and refuses without `-y` when stdin is not a terminal. Accepting
  it is the person's call, so the script reports it under "Need you".
- **Linked git worktrees are skipped.** In the batch run, 93 calls made from folders under
  `.claude/worktrees/` returned `up_to_date` with an `oldVersion` equal to the main checkout's
  install (e.g. all-plugins 0.7.8), while `claude plugin list --json` still recorded those worktree
  installs at their old versions (all-plugins 0.2.0). Run from a linked worktree, the CLI resolves
  local scope to the main checkout. The worktree entries cannot be updated this way, so the script
  lists them as skipped instead of counting them current. The `oldVersion` guard in `run_one`
  catches the same mismatch for any other folder the CLI maps elsewhere.
- **`claude` binary**: the one on PATH, else `CLAUDE_CODE_EXECPATH` (set in Desktop sessions, whose
  hook PATH may lack the CLI). A missing CLI is checked in Python, so a background run still
  records its failure for the next session to report.
- **Current folder by default (0.2.0, same day).** 0.1.0 updated every folder. Its first on-demand
  run, from this repository, matched 421 installs and rewrote 17 in ten other project folders,
  work repositories among them. The user's correction: only the current repo. So a run keeps
  installs with no project folder (user, managed) and those of one folder: the nearest folder at or
  above the working directory that `claude plugin list --json` records an install for. The walk up
  exists because the Bash tool's working directory drifts below the project root and
  `CLAUDE_PROJECT_DIR` is not exported to it (checked 2026-11-13). The hook takes the folder from
  the payload's `cwd` and passes it as `--cwd`. `--all` is the old behaviour, on demand only.
  `last-run.json` keeps `done`, a completion time per folder (`*` for an `--all` run), so a run in
  one folder does not hold back another's for a day.
- **Residual of that rule.** A run filtered by `--plugin` or `--scope` still marks its folder done
  for the interval. In a linked worktree session only user scope is updated.
- **Residual.** The worktree mapping is inferred from those 93 results, not from CLI source. If a
  later CLI updates worktree entries in place, the skip turns needless; delete it then.
- **`--prune` (0.4.0, 2026-11-23).** The marketplace removed eight game plugins; `forceRemoveDeletedPlugins`
  plus a `claude plugin marketplace update` left all 12 local installs of them in place (checked that day
  against `claude plugin list --json`). Earlier removals (phaser, prompt-coach, toolchain-experts) were still
  installed too, each failing every run with `not_found`. `--prune` uninstalls only what `classify` reads as
  removed (`renames` maps the name to `null`): a renamed plugin is the host's migration to make, and a name
  missing without a `renames` entry could be a clone that has not fetched yet. It skips `managed`
  installs and orphaned entries (a missing folder is no cwd to run from). `--keep-data` is passed while
  `claude plugin list --json` still records another install of the id. The background run never passes `--prune`: uninstalling is a
  choice the person types.
- **`--prune` in worktrees (0.4.1, 2026-11-23).** 0.4.0 left them out, on the belief that a worktree uninstall acts
  on the main checkout as the update does. The day it merged, `/plugin` still said "Updated 1 marketplace · 1 plugin
  failed to update" in this repository after a `--prune` run. Read from the CLI 2.1.330 bundle: that update walks
  every id in `installed_plugins.json` and keeps an id with an install whose `projectPath` is the session's folder,
  or resolves to the same repository root. Of the ids that matched here only toolchain-experts was gone from the
  marketplace, recorded for three worktrees, which fits the count of one. The helper that resolves a path to its
  root was not read, so that the worktrees match is inferred. Measured in an isolated config directory (CLI 2.1.330,
  one repository, one linked worktree, `renames` null): `update` from either folder fails `not_found`; `uninstall
  --scope local` from the worktree removes the worktree's record and leaves the main checkout's, from the main
  checkout removes only its own, and from either fails `not_installed_at_scope` when only the other is recorded. The
  success line carries `"outcome":"ok"`, and the data directory stayed while a second install was recorded, with or
  without `--keep-data`. A settings file's `enabledPlugins` entry for the removed id goes too, but any `claude plugin`
  command does that (the host's rename migration), not the uninstall. Update from a worktree was not re-measured on
  2.1.330, so that skip stays. The list re-read after the uninstalls exists because the update skip was learnt from
  93 calls the CLI reported as fine while the record did not move.
- **CLI built-ins are skipped (0.4.2, 2026-12-06).** CLI 2.1.337 lists seven of its own plugins in `claude plugin list --json`
  as `<name>@builtin`, version `unknown`, scope `user`, and keeps them out of `installed_plugins.json`. With no marketplace
  clone, `classify` read them as unresolved, each became a job, and `claude plugin update` answered `not_found`: the
  `--prune` run of 2026-12-06 exited 1 with "failed 7", as a background run of 2026-12-02 had. The key is the `@builtin`
  suffix alone: `claude plugin marketplace add` of a local marketplace named `builtin` is refused ("reserved for built-in
  plugins", CLI 2.1.337, isolated config directory), so no marketplace added on that CLI can carry it. `version == "unknown"` is not
  added: a built-in could one day report a real version. Residual: the reservation was measured on one CLI version, and a
  built-in listed under another suffix would again fail `not_found`.
- **Built-ins in filtered runs (0.4.3, 2026-12-10).** `--project` and `--scope project|local` dropped the built-ins, since
  they are user scope with no folder, so the same machine reported seven skipped in one run and none in the next.
  `wanted` now lets a user-scope built-in past both filters (it can only end up skipped) and leaves `--plugin` alone. A
  dry run with nothing to do prints "Every matched install is current." only when nothing was skipped. Recorded residual: a
  marketplace literally named `builtin`, added before the CLI reserved the name or by a CLI that does not, would have
  every install of it skipped as a built-in and never updated or pruned. Telling the two apart would need the known-marketplaces
  file, for a name CLI 2.1.337 refuses.
- **Folders nested inside another repository (0.4.5, 2026-12-19).** An `--all` run on CLI 2.1.353 matched 6417 installs
  and reported 44 failed, each "the CLI checked another install (it reports X, this one records Y)", so every run exited
  1. 43 sat in two folders with no `.git` of their own under `project-harness` (`src/test/resources/fixtures/projects/laravel-app`,
  `build/resources/test/core-sample-project`); `git -C <folder> rev-parse --show-toplevel` names `project-harness` for
  both, and each reported version was that repository's install. Measured in an isolated config directory (CLI 2.1.353,
  a repository and a subfolder of it, a local marketplace): `install --scope local` from the subfolder records the
  subfolder as `projectPath` but writes `enabledPlugins` to the repository's `.claude/settings.local.json`; `update`
  from the subfolder answers "updated ... for scope local (<repository>)", moves the repository's record and leaves the
  subfolder's; `uninstall` from the subfolder removes the subfolder's record and empties the repository's
  `enabledPlugins`, after which `claude plugin list --json` shows the repository's install `enabled: false`. So
  those installs are skipped before any call and never pruned, as orphans are. `in_another_repo` walks up for a `.git`
  entry instead of running git, so the startup line stays free of subprocesses; it differs from git where git would stop
  (`GIT_CEILING_DIRECTORIES`, a filesystem boundary, a broken `.git`). The 44th was `app-builder`, a main checkout whose
  linked worktree's record of the same plugin, at the reported version, comes first in `installed_plugins.json` (inferred,
  not measured, to be the record the CLI picks); that one still gets its call, and the `oldVersion` guard now lists it under
  Skipped with both versions. Residual: a run no longer exits 1 for such an
  install, and the startup line does not count it, so it is visible only in the run's log.

## plugins/plugin-updater/scripts/update-all.sh

Entry point the skill and a shell share. It checks `python3` on PATH (exit 2 if missing),
then runs the Python under `-I` so nothing in the working folder can shadow a
standard-library module.

## plugins/plugin-updater/hooks/session-start.sh

SessionStart, `startup` only. The first design (2026-11-13, morning) only counted outdated installs.
The requesting session then widened it the same day: the user's goal is never to update plugins by
hand, so the hook starts the update run itself. Since 0.2.0 that run covers the session's folder and
user scope only.

- **Detached, never in-line.** A run makes one CLI call per install (about a second each; 273 calls
  in the batch run). So the hook takes the lock, starts `update-all.sh --background --owns-lock` with
  `start_new_session` and its output in `last-run.log`, and exits. stdout is not the hook's pipe, so
  the host has nothing to wait for. The harness checks the hook returns before a 3 s fake refresh
  ends. Whether the host ever kills a hook's detached child was not tested under the host.
- **Due** (per folder since 0.2.0) means the last *completed* run (exit 0 or 1, not interrupted) is older than
  `CC_PLUGIN_UPDATER_INTERVAL` hours (24). A run that exits 2 records no completion, so the next
  session retries it; the lock keeps that to one at a time.
- **Lock**: `run.lock/` under the data directory, created with `mkdir` (atomic), holding the pid.
  It is held for its first 60 s whatever the pid says (the hook's pid hands over to the child's). After
  that it is stale when the pid is dead, and after 6 h in any case. The on-demand skill passes
  `--data-dir "${CLAUDE_PLUGIN_DATA}"` so it shares the lock (host docs: the variable resolves in
  skill bodies and is exported to hooks, not to the Bash tool).
- **Report once.** A background run leaves `last-run.json` with `reported: false`. The next session
  prints one line and sets it true. Orphaned and worktree entries are in the line because the
  requesting session asked for them; they recur each run until cleaned up by hand. Nested folders (0.4.5) join them.
- **Off switch.** `CC_PLUGIN_UPDATER_AUTO=off` turns back to the check-only line. That line reads
  `installed_plugins.json`, `known_marketplaces.json`, each clone's manifests and each project
  folder's `.git` entry (since 0.4.5 also those of the folders above it): 25 ms on the 2026-11-13 machine (420 installs, 3 marketplaces). Before the
  worktree skip it counted 90 installs outdated on a machine where every updatable install was
  current.

## plugins/plugin-updater/scripts/__tests__/update-all.test.sh

A shim `claude` on PATH answers `plugin list` from a fixture and logs every call, with a mkdir
lock that records PARALLEL if two updates overlap. The hook cases run `session-start.sh` directly
and wait for the detached run to write its state. Mutation-checked on 2026-11-13: adding `-y` to
the update call fails 2 cases, and removing the worktree skip fails 7.
2026-12-19 (0.4.5 review): the `--scope project|local` case was renamed "counted as skipped" while it asserted only the
built-ins' row text, which the `--project` case above it already checks. It now asserts each scope's skipped count,
5 under project and 6 under local, where mism's other-install answer joins the built-ins. Against the 0.4.4 scripts
the harness fails 9 checks, this one among them.

## plugins/plugin-updater/hooks/accept-guard.sh

Added in 0.3.0 (2026-11-21) from the thinking-disciplines follow-up review of plugin-updater. The skill said
"neither flag is yours to pass either" about `-y` and `--accept-command`, and only prose held the model to it,
while the script prints a hand-run `claude plugin update` line for every "Need you" install. The CLI's help, read on
2.1.330, invites the shortcut: `--json` says "pass -y when not interactive", and `-y` is "required when stdin or
stdout is not a TTY", which is always true of the Bash tool. Both flags accept a marketplace-declared command (a
changed install command, or the headersHelper that fetches the archive) that no person has seen, so the hook denies
rather than asks: the command is for the user's own terminal, where the CLI shows it and prompts.

It is a deny with no off switch on purpose. The rule has no legitimate model-side exception, and the user is never
blocked, since a command they type in their own terminal does not pass through the hook. An off switch would also
add a row to the root README's generated off-switch table.

Reading: jq pulls the command and the hook exits unless it holds `claude` and `plugin` (about 3 ms a call on the
fast path, 15 ms when python runs, 21 runs each on the author's machine). Python's `shlex` then splits it into
segments on `; & | ( )` and newlines, after dropping each heredoc body whose opener line names no shell, `eval` or
`source`. A segment counts when its first word is the CLI (by basename, or `@anthropic-ai/claude-code` through npx),
a `VAR=` assignment or a wrapper (sudo, env, timeout, xargs, npx and the like), and its words after the CLI read
`plugin|plugins` then `update|install|i`; any later word before `--` that is `-y`, `--yes`, `--accept-command`
(spaced or `=`) or a short cluster holding `y` denies. A shell's `-c` string and `eval`'s words are read the same
way, three levels deep. An unbalanced quote or any exception prints nothing.

Residual: the flag in a script file, a variable or an alias; the command inside `$( )`; a heredoc body piped to a
shell on a later line; an MCP shell tool (the matcher is `Bash`); and a `grep claude plugin update -y`-shaped line
after a wrapper, which would over-deny.

## plugins/plugin-updater/scripts/__tests__/accept-guard.test.sh

Added with the hook. 17 spellings must deny, 14 neighbours must stay silent: the flagless command the script itself
runs, other subcommands, `--` before the flag, and text that only names the flag (a commit message, `echo`, `grep`,
a heredoc nothing runs). Plus the reason's wording, one line of output, fail-open on garbage, on an unbalanced quote
and with no python3 on PATH, and the hooks.json entry run through `/bin/sh -c` as the host runs it.

## plugins/plugin-updater/.claude-plugin/plugin.json

2026-12-19 (0.4.5): the description was 720 bytes, over `validate.sh`'s 700-character guideline (WARN only). "Each switch is a /config option." moved out; the README's options table already lists every switch with its `/config` name. marketplace.json and the stack-scan catalog carry the same string (description parity, a gate; `generate.sh` catalog step).

## ccm-updater (2026-12-26)

The owner could not find how to update a local-scope plugin in the desktop app: its docs list install, enable, disable and uninstall, and no update. `claude plugin marketplace update` refreshes the list and leaves installed plugins as they are. Asked for "a simple plugin like ccm-updater" with that one job, they chose from options:

- **A plugin of its own, taken out of `ccm-guard`.** One copy to maintain, and no guards needed to get updates. The guard on `--yes` and `--accept-command` stays in `ccm-guard` (`BORROWED` in `scripts/build-ccm.py`): it is a guard, and here it would run on every Bash call.
- **Every session start.** plugin-updater's 24 hours meant a release could take a day to arrive. A project with no local plugin starts no run.
- **Local scope of the open project, plugins of every marketplace.** At user scope it does not update itself. Auto-update of the marketplace does, and that is off by default for one that is not Anthropic's.
- **One lock, log and report per project.** With one lock for all, the second of two projects opened together was dropped, and one project's start printed the other's result. It does not wait for other updaters: 48 of 48 parallel `claude plugin update` calls were recorded correctly (CLI 2.1.358).
- **Not counted, not repeated.** The line that counted outdated installs is gone: the `ccm-*` plugins come from a git source whose version the list does not show, so it never counted them. A result that repeats the last one with nothing updated stays quiet.

The code is plugin-updater's with `scripts/ccm-edits/96-updater.txt` on top: it already knew worktrees, nested repositories, stale locks and changed commands. `plugins/plugin-updater` is unchanged.
