# plugin-updater

Keeps the Claude Code plugins of the folder you are working in current: its project and local
installs plus your user-scope ones, from every marketplace. Claude Code updates one install at a
time, so 40 plugins is 40 manual updates per folder. Once a day per folder, at the start of a
session, this plugin runs `claude plugin update` in the background for each of those installs that
is behind, one after another. The next session shows you one line saying what changed or what needs
you. **It never touches another project folder unless you pass `--all` or `--project`.**

Install it once, at user scope, so it runs whichever project you open:

```bash
claude plugin install plugin-updater@cc-plugins-marketplace -s user
```

## In the background

At each new session (not a resume or compaction), the session-start hook:

1. **Reports the last background run once**, if it left anything to say, as one line to you (a
   `systemMessage`, never model context):

   ```
   plugin-updater, background run in /home/you/app: updated 12, need you 1, failed 2. /plugin-updater:update-plugins --last shows the log. Restart running sessions to load the updates.
   ```

   A run that did not finish says so, with the same pointer to its log.
2. **Starts a run when one is due**: when this folder's last completed run is older than the
   interval (24 hours by default). The run covers the session's folder and user scope, never
   another project folder. It is detached, so the hook returns at once and the session never waits
   for it. A lock keeps two sessions from starting two runs.

"The session's folder" is the nearest folder at or above the session's working directory that has
an install recorded; with none, only user scope is updated.

The run state, the lock and the log live in the plugin's data directory, `${CLAUDE_PLUGIN_DATA}`
(`~/.claude/plugins/data/plugin-updater-cc-plugins-marketplace/`).

| `/config` option | Environment variable | Default | Effect |
| --- | --- | --- | --- |
| Update in the background | `CC_PLUGIN_UPDATER_AUTO` | on | Off: no background runs; the startup line only counts the folder's outdated installs. |
| Hours between background runs | `CC_PLUGIN_UPDATER_INTERVAL` | 24 | Minimum hours from a folder's last completed run; 0 runs at every session start. |
| Outdated-installs line | `CC_PLUGIN_UPDATER_HINT` | on | With background runs off, the line counting outdated installs. |

With background runs off, the startup line reads JSON files and the `.git` entries of each project
folder and the folders above it, nothing else. It never refreshes a marketplace, so it knows only the releases the clones on disk have.

## On demand

```bash
/plugin-updater:update-plugins --dry-run   # list what is outdated; updates nothing
/plugin-updater:update-plugins             # update this folder's and your user-scope installs, now
/plugin-updater:update-plugins --all       # every project folder on this machine
/plugin-updater:update-plugins --all --prune   # also uninstall plugins their marketplace removed
/plugin-updater:update-plugins --last      # the log of the run the startup line reported
```

Or from a shell, with the same flags:

```bash
bash ~/.claude/plugins/marketplaces/cc-plugins-marketplace/plugins/plugin-updater/scripts/update-all.sh --dry-run
```

| Flag | Effect |
| --- | --- |
| `--all` | Every project folder, not only the current one. Never used by the background run. |
| `--prune` | Uninstall each matched install whose plugin its marketplace removed (`renames` maps it to `null`), instead of trying to update it. Also matches such installs recorded for a linked git worktree of the folder: `/plugin` appears to count those as the folder's own (inferred from the CLI 2.1.330 bundle), so that one of them makes its marketplace update say "1 plugin failed to update". Its data directory is kept while another install of the plugin remains. Never used by the background run. Not the CLI's own `claude plugin uninstall --prune`, which removes unused dependencies and is never passed. |
| `--dry-run` | List the installs that would be updated, checked or (with `--prune`) uninstalled, and why. Changes no install. |
| `--last` | Print the log of the background run the last startup line reported, headed with its time, and name a newer run in one line. Before any run was reported, the newest log. |
| `--no-refresh` | Skip `claude plugin marketplace update`; compare against the clones as they are. Without it, a dry run also refreshes them. |
| `--scope user\|project\|local` | Only that scope, and the CLI's built-ins as skipped. Repeatable. |
| `--project PATH` | Only installs whose project folder is `PATH`, in place of the current folder; no user scope but the CLI's built-ins, as skipped. Repeatable. |
| `--plugin NAME` | Only that plugin, as `name` or `name@marketplace`. Repeatable. |

Exit codes: **0** done, **1** at least one install failed or needs you, **2** a precondition is
missing (`python3`, the `claude` CLI, a readable `claude plugin list --json`) or another run holds
the lock.

## What a run does

1. Refreshes every marketplace (`claude plugin marketplace update`), unless `--no-refresh`.
2. Reads the installs from `claude plugin list --json` and keeps the current folder's and the
   user-scope ones (all of them under `--all`).
3. Works out each plugin's latest version from its marketplace clone under
   `~/.claude/plugins/marketplaces/`: the plugin's own `plugin.json` when its source is a path inside
   the clone, else the marketplace entry's `version`. The plugin's own file wins when both are set,
   as it does for the host.
4. Runs `claude plugin update <id> --scope <scope> --json` for each install that is behind, or whose
   latest version cannot be read (a remote source, a plugin versioned by commit, one missing from
   the manifest). It runs from the install's project folder (your home folder for user scope), with
   no terminal on stdin, one at a time: every update rewrites the same `installed_plugins.json`.
5. Under `--prune`, runs `claude plugin uninstall <id> --scope <scope> --json` (`--keep-data` while another
   install of the plugin remains) for each install whose plugin its marketplace removed, from the same folder,
   then reads `claude plugin list --json` again: an install still listed there counts as failed.
6. Prints a summary: updated, uninstalled (with `--prune`), already current, skipped, failed, need you. A running session keeps
   the old plugins until it restarts or runs `/reload-plugins`.

## What it never does

- **It never accepts a marketplace-declared command.** It never passes `-y` or `--accept-command`,
  in the background or on demand. If a plugin's install command changed, the update is refused and
  listed under "Need you" with the command to run yourself, so you see it before it runs. The
  `accept-guard` hook holds the model to the same rule: a Bash `claude plugin update` or `install`
  (`plugins`, `i`) carrying `-y`, `--yes` or `--accept-command` is denied, and the model is told to
  hand you the command without the flag. The CLI's own help says to pass `-y` when not interactive,
  which is the shortcut this closes. It reads through quotes, `VAR=` and wrapper prefixes, a shell's
  `-c` string, `eval` and a heredoc a shell reads; it misses the flag in a script file, a variable,
  an alias, a `$( )` or an MCP shell tool. Your own terminal is not affected.
- **It never uninstalls anything unless you pass `--prune`**, and then only installs whose plugin
  the marketplace's `renames` maps to `null`. A renamed plugin, one missing from the manifest without a
  `renames` entry, or one whose marketplace has no clone is left alone. The background run never prunes.
- **It never updates another project folder on its own.** Only `--all` or `--project PATH`, typed
  by you, reaches past the current folder and user scope.
- **It never updates an orphaned entry**, an install whose project folder no longer exists.
- **It never updates an install recorded for a linked git worktree.** Run from a worktree folder,
  `claude plugin update --scope local` checks the main checkout's install, not the worktree's
  (CLI 2.1.323): 93 worktree installs reported `up_to_date` in one run while each still recorded
  its old version. `claude plugin uninstall` run from a worktree does remove that worktree's own
  record and leaves the main checkout's (CLI 2.1.330), so `--prune` uninstalls there. If the CLI reports `up_to_date` for a version other
  than the one an install records, the run lists it under "Skipped" with both versions, not as already current.
- **It never updates or uninstalls an install recorded for a folder nested inside another git
  repository**: one with no `.git` of its own, such as a test fixture under `<repo>/src/test/resources/`.
  Run from there, `claude plugin update` updates the enclosing repository's install and leaves this one
  as it was, and `claude plugin uninstall` removes this record but disables the plugin in the enclosing
  repository (CLI 2.1.353). Each run lists those folders under "Skipped" with their counts, `--prune` too.
- **It never updates a `managed` install**; policy sets those.
- **It never updates or uninstalls a CLI built-in.** The CLI lists its own plugins as `<name>@builtin`, with no marketplace to
  update from; `claude plugin update` answers `not_found`. Each run lists them in one
  row under "Skipped", with `--prune`, `--project` and any `--scope` too, and they do not count as failed. Only `--plugin` leaves out
  the ones it does not name.

`--prune` cannot remove an orphaned entry: its folder is gone, so there is nowhere to run the
uninstall from.

A plugin the marketplace has removed fails with `not_found`; its line carries the
`claude plugin uninstall` command to run in that folder, or run again with `--prune`.

## What has teeth

| Rule | Standing |
| --- | --- |
| Updates run one at a time, never with `-y` or `--accept-command`, never with a terminal on stdin | **gate**: `scripts/__tests__/update-all.test.sh` |
| A default run and the background run call `claude plugin update` only for the current folder and user scope | **gate**: the same harness |
| Updates skip orphaned, worktree, nested-folder, `managed` and `@builtin` installs, `--prune` never uninstalls a built-in, and `--project` or `--scope` still counts the built-ins as skipped; filters, exit codes and the lock hold | **gate**: the same harness |
| `--prune` uninstalls only installs whose plugin its marketplace removed, from their folder (a worktree of it included; another repository's, or a folder nested in one, never), keeping the data while another install remains, and reports one the CLI still lists as failed; without `--prune`, and in the background run, nothing is uninstalled | **gate**: the same harness |
| The session-start hook returns before the background run ends, starts no run while one holds the lock or before the folder's interval, and reports a run once | **gate**: the same harness |
| A model's Bash `claude plugin update`/`install` with `-y`, `--yes` or `--accept-command` is denied | **gate**: `scripts/__tests__/accept-guard.test.sh` |
| On demand, the model adds `--all` or `--project` only when you typed it, and runs no `claude plugin update` of its own to retry or finish a run | **recorded**: the skill says so; nothing reads it back |
| How the real CLI resolves a folder to an install, and the exact JSON it prints | **recorded**: the harness answers from fixtures; seen on CLI 2.1.323 |
| That the host lets a hook's detached child outlive the hook | **recorded**: the harness runs the hook script directly, not under the host |

Requires `python3` and the `claude` CLI (on `PATH`, else the one the session runs from).
