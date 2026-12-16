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
- If enabled IDs disappear, report the unresolved entries and stop. Do not assume a rename or remove them automatically. For an explicit `--remove-retired` request, replace `--all` with `--remove-retired`. This checks GitHub and removes only enabled local entries missing from that catalog. Include `--dry-run` for a preview.
- Local scope controls enablement. Updating shared cached packages can also affect other projects that already enabled them.
- For `--uninstall`, replace `--all` with `--uninstall`. Remove only local enablements from `cc-openai`. This action is offline. Leave user installations, disabled settings, other marketplaces and shared files intact.
- For `--dry-run`, append `--dry-run` and leave the checkout unchanged.
- If the user asks a question, answer it without installing. If the target is ambiguous or there is no Git checkout, ask which local project to use. This skill only supports local scope.
- Keep project trust, hook approvals and user-wide plugin settings intact. Install and update switch the legacy personal cc-openai source to GitHub. If the sandbox blocks GitHub access or the required writes, request permission for the same scoped command. If the marketplace is missing or conflicts with a configured source, report the issue and stop. Do not use stale packages or substitute another source.
- Report the verified count and target. Distinguish a preview or saved settings from successful verification. After removal, report the count and recommend a fresh project chat. After installation, tell the user to open a fresh project chat and review optional hooks with `/hooks`.
