# CC Marketplace for Codex

This branch distributes the **cc-openai** catalog for local Codex projects: four plugins,
`ccm-work`, `ccm-code`, `ccm-design` and `ccm-guard`, with 27 skills.
If you have plugins from an earlier release, start with [Update](#update).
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
| `$all-plugins --scope local` | Fetch the catalog and enable all plugins, including new ones. Moves old plugin names. |
| `$all-plugins --update --scope local` | Refresh enabled plugins from this branch. Moves old plugin names. |
| `$all-plugins --remove-retired --scope local --dry-run` | Preview enabled local IDs missing from this release. |
| `$all-plugins --remove-retired --scope local` | Remove only those missing IDs after checking GitHub. |
| `$all-plugins --uninstall --scope local` | Remove only enabled `@cc-openai` project entries. Works offline. |

Local scope controls which plugins the checkout enables. Projects using the same
Codex profile share cached versions. An update can also change what another
project loads if it already enabled the same plugin.

The launcher uses Codex's [Git marketplace support](https://developers.openai.com/plugins/build/plugins#add-a-marketplace-from-the-cli).
Codex maintains its own cache. No source checkout or manual ZIP download is required.

The app can ask for permission to access GitHub and write project settings.
Review this branch before installing. A Git-backed marketplace follows future changes.
Use a fresh chat after changes and review optional hooks with `/hooks`.

## Update

1. **First reinstall the launcher skill.** Your installed launcher is a separate copy that plugin
   updates do not touch, and one from before release 1.0.0 refuses the move to the new plugin
   names. Remove the old `all-plugins` skill with your client's skill management, keep the
   project plugin settings, then run the [Skill Installer line](#get-the-all-plugins-skill) again.
2. In a new chat for the project, run `$all-plugins --update --scope local`. Add `--dry-run`
   to preview it.
3. Open a fresh chat and review the hooks again with `/hooks`. Repeat steps 2 and 3 in
   each project.

### Plugins from an earlier release

Release 1.0.0 folds 27 plugins into four. Each skill keeps its name and gets the new plugin in
front, for example `$ccm-code:review-diff`.

| New plugin | Holds the old plugins |
|---|---|
| `ccm-work` | approaches, brain, code-architecture, debugging, git-workflow, hindsight, overseer, task-runner, taskmaster, testing, ultra-deep-research |
| `ccm-code` | api-design, code-review, database, devops, laravel, resilience, security, stack-scan, web-dev |
| `ccm-design` | craft-layer, design-kit, ui-libraries, ui-ux |
| `ccm-guard` | ask-ledger, candor, secret-scanning |
| none | command-guard |

Update and install-all replace the old entries in the project's `.codex/config.toml` in one
write and print each step, for example `moved: code-review, security → ccm-code`.

- Codex lays the project's settings over your account's, so the move reads both. A new plugin is
  on if any old one of its group was on in this project. If all of them were off, it is written
  as `enabled = false`. You get the whole group, including the parts you had turned off.
- Disabled old entries are replaced like the others, except while your account still has that
  old plugin. Without the entry it would run here again, so it stays and the output names it
  after `kept off here:`. The next update after the account has moved removes it.
- An old plugin of your account that the project has no entry for keeps running beside the new
  one. The output names it after `still running here from your account:`.
- The output says `removed: command-guard, it has no successor`.
- An old launcher that refuses the move suggests `--remove-retired`. Do not use that here:
  it takes out the old plugins and adds nothing.

If any other enabled ID disappears, install-all and update report it and stop before
rewriting project settings. The cached plugin may still be active. Check for a
rename or a missing release first. Preview removal, then use the separate removal
action only if the listed entries should go. Both operations check the current
catalog. Other marketplaces and the disabled entries of current plugins stay intact.
Rerun update after cleanup.

### Plugins installed for your user account

Move your projects first, because the move in a project reads the old plugins of the account.
The launcher changes one checkout only. For account-wide plugins, use a checkout of the
[default branch](https://github.com/galaykos/cc-marketplace) and Python 3.11+:

```sh
python3 openai/build.py
python3 openai/install.py --update --scope user
```

With old plugins installed it changes nothing and prints
`Old plugins are installed. Nothing changed. Run these commands to move your account.`
followed by the `codex plugin remove` and `codex plugin add` commands. Paste them and the
account has moved. If it reads `cc-openai` from another folder, the list first switches it to
this build. `--all` and naming plugins do the same, the latter for the old ones of their groups only.

If your account reads `cc-openai` from this branch, the list starts with the command that
refreshes it. Paste it too: without it the old plugins are removed and the new ones are not found.

## Scope and removal

The installer edits an untracked `.codex/config.toml` at the Git root and uses
Git's local exclude file when needed. It refuses tracked settings, conflicting
sources and unsafe edits. It migrates the previous generated personal source
at `~/.local/share/cc-openai` when installing or updating. A current plugin you
disabled stays disabled, unless an old plugin of its group is on. For old names see [the move](#plugins-from-an-earlier-release).
Uninstall preserves other marketplaces, user-wide installations, the source
declaration, shared caches, and the launcher.

Add `--dry-run` to preview removal. Install and update require GitHub access.
If the fetch fails, the project configuration stays unchanged.
