# CC Marketplace for Codex

This branch distributes the **cc-openai** catalog for local Codex projects.
The [default branch](https://github.com/galaykos/cc-marketplace) hosts the Claude Code marketplace.

## Get the all-plugins skill

In a local Codex chat, ask the built-in Skill Installer to install the launcher once.

```text
$skill-installer Install skills/all-plugins from galaykos/cc-marketplace at Git ref codex/cc-openai.
```

You need Git, Python 3.11+ and Codex CLI with Git marketplace support.
Open a new chat for a trusted Git checkout, select `$all-plugins` and specify an action.

| Chat input | Effect in this checkout |
|---|---|
| `$all-plugins --scope local --dry-run` | Preview the current GitHub catalog using a temporary cache. |
| `$all-plugins --scope local` | Fetch the catalog and enable all plugins, including new ones. |
| `$all-plugins --update --scope local` | Refresh enabled plugins from this branch. |
| `$all-plugins --remove-retired --scope local --dry-run` | Preview enabled local IDs missing from this release. |
| `$all-plugins --remove-retired --scope local` | Remove only those missing IDs after checking GitHub. |
| `$all-plugins --uninstall --scope local` | Remove only enabled `@cc-openai` project entries. Works offline. |

Local scope controls which plugins the checkout enables. Projects using the same
Codex profile share cached versions. An update can also change what another
project loads if it already enabled the same plugin.

If an enabled ID disappears, install-all and update report it and stop before
rewriting project settings. The cached plugin may still be active. Check for a
rename or a missing release first. Preview removal, then use the separate removal
action only if the listed entries should go. Both operations check the current
catalog. Disabled entries and other marketplaces stay intact. Rerun update after
cleanup. The personal launcher needs the 0.1.3 or newer installer for these checks.

The launcher uses Codex's [Git marketplace support](https://developers.openai.com/plugins/build/plugins#add-a-marketplace-from-the-cli).
Codex maintains its own cache. No source checkout or manual ZIP download is required.
The launcher is installed separately and is not overwritten by plugin updates.

The app can ask for permission to access GitHub and write project settings.
Review this branch before installing. A Git-backed marketplace follows future changes.
Use a fresh chat after changes and review optional hooks with `/hooks`.

## Scope and removal

The installer edits an untracked `.codex/config.toml` at the Git root and uses
Git's local exclude file when needed. It refuses tracked settings, conflicting
sources and unsafe edits. It migrates the previous generated personal source
at `~/.local/share/cc-openai` when installing or updating. Explicitly disabled
plugins stay disabled. Uninstall preserves other marketplaces, user-wide
installations, the source declaration, shared caches, and the launcher.

Add `--dry-run` to preview removal. Install and update require GitHub access.
If the fetch fails, the project configuration stays unchanged.
