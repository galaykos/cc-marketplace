# ccm-updater

Updates the local-scope plugins of the project you open, at every session start and when you ask. Nothing else.

## Install

```
/plugin install ccm-updater --marketplace galaykos/cc-marketplace
```

With the marketplace already added: `/plugin install ccm-updater@cc-plugins-marketplace`. Do not keep one of the old plugins listed below enabled beside it: every hook would run twice.

Made from these older plugins: plugin-updater. Its files are edited here now; [ARCHIVE.md](https://github.com/galaykos/cc-marketplace/blob/master/ARCHIVE.md) says what changed with the move and how to bring an old one back.

## What it does

Open a project and it updates the plugins installed there at local scope, whichever marketplace they came from, in the background. The next session loads them and says in one line how many were updated. `/reload-plugins` loads them sooner.

- **Only the project you open, only local scope.** Plugins at user or project scope, and other projects, stay as they are.
- **Install it once, at user scope,** and it covers every project you open: `claude plugin install ccm-updater@cc-plugins-marketplace --scope user` in a terminal. There it does not update itself, for it only touches local scope: turn on auto-update for the marketplace (`/plugin` in a terminal, Marketplaces), or run `claude plugin update ccm-updater@cc-plugins-marketplace`. Installed at local scope in a project, it covers that project, itself included.
- **Right now:** ask "update my plugins", or type `/ccm-updater:update-plugins`. `--dry-run` lists what is behind, `--last` shows the last background run.
- **It never accepts a changed install command.** It names that plugin and leaves it to you.
- A git worktree and a folder inside another repository are skipped: Claude Code would update the main checkout's plugins instead. It needs `python3`.


## Skills

| Name | What it does |
|---|---|
| `ccm-updater:update-plugins` | Use when the user asks to update the plugins of this project or why one is old |

## Hooks

1 hook on 1 event, in `hooks/hooks.json`. None can hold a tool call or a turn.


## Options

Set one under `/config`, or with its environment variable, which wins. When an old plugin moved here, the options saved for the first one that moved are kept: set those of the others again.

| Option | Variable | Default | What it does |
|---|---|---|---|
| `cc_plugin_updater_auto` | `CC_PLUGIN_UPDATER_AUTO` | `on` | At session start, update the local-scope plugins of the project you open in the background and report it at the next session start: on or off. |
| `cc_plugin_updater_interval` | `CC_PLUGIN_UPDATER_INTERVAL` | `0` | Minimum hours from a project's last completed run to its next background run; 0 runs at every session start. |
