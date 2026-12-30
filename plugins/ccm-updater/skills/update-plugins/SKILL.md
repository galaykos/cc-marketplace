---
name: update-plugins
description: Use when the user asks to update the plugins of this project or why one is old — "update my plugins", "get the new ccm-work", "is my plugin up to date". Updates the local-scope installs of the open project and nothing else.
argument-hint: "[--dry-run] [--last]"
---

# Update this project's plugins

Run it from the session's folder, with `run_in_background: true`, and wait for it to finish:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/parts/plugin-updater/scripts/update-all.sh" --data-dir "${CLAUDE_PLUGIN_DATA}"
```

- Asked only whether something is behind: add `--dry-run`, which updates nothing. `outdated` names the newer
  version; `check` means the list does not show one, as for the `ccm-*` plugins, so only a real run can tell.
- Asked what the last background run did: `--last`.

It takes the local-scope installs of the nearest project folder at or above the working directory.
**Never add another flag yourself.** The script knows `--scope`, `--project`, `--all` and `--prune`,
which reach other scopes and projects or uninstall: pass one only when the user asked for exactly that.

Then tell the user:

1. What was updated, from which version to which, and that `/reload-plugins` or a new session loads it.
2. Every `Failed` and `Need you` line with its reason and the command the script printed. Never run that
   command yourself, and never pass `-y` or `--accept-command`: a changed install command is the user's to read.
3. Every `Skipped` line with its reason. A skip is no failure; a command it names is the user's to run too.

Exit 2 means another run is still going or `claude` is not on PATH; the line it printed says which.
Standing: recorded.
