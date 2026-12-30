---
name: all-plugins
description: Enable, refresh or uninstall CC Marketplace plugins in the current Git checkout on explicit request. Use for all-plugins with local scope, including previews, updates and removal.
---

# CC Marketplace for the current project

Use the active project's working directory. The default action and `--scope local` both select this checkout. Run the installer below with the active checkout as the working directory. Replace `<skill-dir>` with the absolute folder containing this SKILL.md. The script uses Codex's Git marketplace refresh for `galaykos/cc-marketplace`, branch `codex/cc-openai`.

```sh
python3 -I "<skill-dir>/scripts/install.py" --github --all --scope local
```

- For `--update`, replace `--all` with `--update` to refresh only enabled entries.
- `--update` and `--all` replace the plugin names of earlier releases themselves. A new plugin is on if any old one of its group was on in this project, through its own settings or the account's, otherwise it is written as `enabled = false`. Do not edit these entries by hand. Repeat each `moved:`, `removed:`, `kept off here:` and `still running here from your account:` line of the output to the user, and say that a new plugin brings its whole group.
- If any other enabled ID is missing from the catalog, the installer stops and changes nothing. Report the unresolved entries and stop. Do not assume a rename or remove them automatically. For an explicit `--remove-retired` request, replace `--all` with `--remove-retired`. This checks GitHub and removes only enabled local entries missing from that catalog. It also takes out old plugin names without adding the new ones, so run `--update` first. Include `--dry-run` for a preview.
- This skill is a separate copy that plugin updates do not touch, and one from before release 1.0.0 refuses the move to the new names. To update everything, the user first reinstalls the launcher skill: remove the old copy with the client's skill management, then `$skill-installer Install skills/all-plugins from galaykos/cc-marketplace at Git ref codex/cc-openai.` After that, run `$all-plugins --update --scope local` in a new chat.
- Local scope controls enablement. Updating shared cached packages can also affect other projects that already enabled them.
- For `--uninstall`, replace `--all` with `--uninstall`. Remove only local enablements from `cc-openai`. This action is offline. Leave user installations, disabled settings, other marketplaces and shared files intact.
- For `--dry-run`, append `--dry-run` and leave the checkout unchanged.
- If the user asks a question, answer it without installing. If the target is ambiguous or there is no Git checkout, ask which local project to use. This skill only supports local scope. For plugins installed for the user account, point to the account section of the [release README](https://github.com/galaykos/cc-marketplace/tree/codex/cc-openai).
- Keep project trust, hook approvals and user-wide plugin settings intact. Install and update switch the legacy personal cc-openai source to GitHub. If the sandbox blocks GitHub access or the required writes, request permission for the same scoped command. If the marketplace is missing or conflicts with a configured source, report the issue and stop. Do not use stale packages or substitute another source.
- Report the verified count and target. Distinguish a preview or saved settings from successful verification. After removal, report the count and recommend a fresh project chat. After installation, tell the user to open a fresh project chat and review optional hooks with `/hooks`.
