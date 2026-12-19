# Changelog — plugin-updater

Consumer-facing changes only. Newest first.

## 0.4.5 — 2026-12-19

- **The marketplace description is under 700 characters** (720 bytes before); which switch is a `/config` option is in this README's options table. Standing: recorded — `validate.sh` warns past 700.
- **A folder nested inside another git repository is skipped, no longer failed every run.** A local install recorded for a folder with no `.git` of its own inside another repository (a test fixture such as `<repo>/src/test/resources/fixtures/projects/laravel-app`) cannot be updated from there: `claude plugin update` updates the enclosing repository's install instead, and `claude plugin uninstall` disables the plugin in that repository. One `--all` run reported 43 of them as failed, exit 1. They now show under Skipped, one row per folder with its count, get no CLI call, are never pruned, and the startup line counts them "in nested folders". An install the CLI answers with another install's version ("it reports X, this one records Y") is listed under Skipped with both versions too, instead of failing the run. Standing: gate — `scripts/__tests__/update-all.test.sh` (the 0.4.4 script fails 9 of its checks, the skipped count under `--scope local` among them).

## 0.4.4 — 2026-12-18

- **`--last` shows the run the startup line told you about.** The session-start line says "--last shows the log", and in the same hook call the next background run started and truncated that log, so its failed and needs-you lines were gone before anyone could read them. The reported run's log is now kept as `reported-run.log` until another run is reported, however many runs come between; `--last` prints it headed with its time and names a newer run in one line. A startup hook reports a run only while it holds the run lock, reading the state again under it, so two sessions starting together report once and never copy the next run's empty log; a run flushes its log before it writes the state that makes it reportable. Before any run was reported, `--last` prints the newest log as before. Gap-hunt probe PU1 is closed. Standing: gate — `scripts/__tests__/update-all.test.sh` (the probe's two inputs and each clause; the script as it stood fails three).

## 0.4.3 — 2026-12-10

- **A dry run no longer says "Every matched install is current." when it skipped some.** It now prints
  "Nothing to update: 1 current, 5 skipped." Standing: gate (`scripts/__tests__/update-all.test.sh`).
- **`--project` and `--scope` no longer hide the CLI's built-ins.** They count and show under Skipped there too, outside
  the "matched" count; no other user-scope install is touched. The built-ins row now counts installs ("5 install(s)", was "5 plugin(s)"), so it
  agrees with the Skipped total. An id that is just `builtin`, with no `@`, is no longer taken for one. Standing:
  gate (the same harness).
- The skill reports built-ins as a count: they have no folder to list.

## 0.4.2 — 2026-12-06

- **The CLI's own plugins are skipped, so a run no longer ends "failed 7".** `claude plugin list --json` shows them as
  `<name>@builtin`; there is no marketplace to update from, and each `claude plugin update` failed with `not_found`, exit 1.
  They now show as one row under Skipped with their own reason, in dry runs and under `--prune` too, which never uninstalls
  them. A run whose only outdated installs are built-ins exits 0. Standing: gate (`scripts/__tests__/update-all.test.sh`;
  removing the skip fails 14 of its checks).

## 0.4.1 — 2026-11-23

- **`--prune` also uninstalls removed plugins recorded for the folder's linked git worktrees.** 0.4.0 skipped them,
  and `/plugin` kept saying "1 plugin failed to update": the host appears to count a worktree's installs as the
  main checkout's (inferred from the CLI 2.1.330 bundle). Each is uninstalled from its own worktree folder. Another repository's worktrees, and a worktree's
  other installs, are not touched; updates still skip worktrees. Standing: gate (`scripts/__tests__/update-all.test.sh`).
- **A reported uninstall is checked.** After the uninstalls the run reads `claude plugin list --json` again and counts
  an install still listed there as failed. Standing: gate (the same harness).
- The README said `claude plugin uninstall` from a worktree acts on the main checkout's install. On CLI 2.1.330 it
  removes the worktree's own record; corrected.

## 0.4.0 — 2026-11-23

- **New flag: `--prune` uninstalls plugins their marketplace removed.** Without it, such an install fails every run
  with `not_found`. With it, each matched install whose plugin the marketplace's `renames` maps to `null` gets
  `claude plugin uninstall <id> --scope <scope>`, run from its own folder. It combines with `--all`, `--project`,
  `--scope`, `--plugin` and `--dry-run`. The plugin's data directory is kept while another install of it remains
  (`--keep-data`). Worktree, orphaned and `managed` installs are still skipped, and the background run never prunes.
  Without `--prune`, a dry run counts the installs that will fail this way and names the flag. Standing: gate
  (`scripts/__tests__/update-all.test.sh`, 25 new checks; two mutations of the prune code fail 12 and 2 of them).

## 0.3.0 — 2026-11-21

- **New hook: `accept-guard` denies a model's `claude plugin update` or `install` with `-y`, `--yes` or
  `--accept-command`.** Those flags accept a changed marketplace-declared command no person has seen, and the
  CLI's help suggests `-y` whenever stdin is not a terminal, which is always so for the Bash tool. The deny tells
  the model to hand you the command without the flag for your own terminal. It reads through quotes, `VAR=` and
  wrapper prefixes, `plugins`/`i`, a shell's `-c` string, `eval` and a heredoc a shell reads; it misses a script
  file, a variable, an alias, `$( )` and MCP shell tools. No off switch: commands you type yourself never pass
  through it. Standing: gate (`scripts/__tests__/accept-guard.test.sh`, 37 checks).
- The README's "What has teeth" table gains that row, and one labelling the on-demand rules that rest on the skill
  alone (no `--all`/`--project` unless you typed it, no update calls of the model's own) as **recorded**.

## 0.2.0 — 2026-11-13

- **A run now stays in the folder you are in.** `/plugin-updater:update-plugins` and the
  session-start background run update the current project folder's installs and your user-scope
  ones, nothing else. 0.1.0 updated every project folder on the machine from whichever session
  happened to start first. `--all` brings that back for one on-demand run; the background run never
  uses it. The daily interval is now kept per folder, and the report line names the folder.
  Standing: gate (`scripts/__tests__/update-all.test.sh`).

## 0.1.0 — 2026-11-13

- **First release.** Updates every installed plugin in every scope and project folder, one at a
  time. At session start, once a day by default, the hook starts the run detached and the next
  session shows one line on what it updated or what needs you. `/plugin-updater:update-plugins`
  runs it on demand, with `--dry-run`, `--last`, `--no-refresh`, `--scope`, `--project` and
  `--plugin`. It never passes `-y` or `--accept-command`. It skips orphaned entries, linked git
  worktrees and `managed` installs. `/config` options: background runs, the interval, and the
  outdated-installs line. Standing: gate (`scripts/__tests__/update-all.test.sh`).
