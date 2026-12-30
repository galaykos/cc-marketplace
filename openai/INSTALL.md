# CC Marketplace for Codex

Extract the entire ZIP, including the hidden `.agents` directory. Keep the
`cc-openai` folder in a permanent location. You need the Codex CLI (tested with
0.177.4), Git and Python 3.11+ for project installs. The commands below run from
the folder **containing** `cc-openai`. No build or source checkout is required.

## Install in one project

Open your target Git project in Codex and review its trust prompt. Codex only
loads project settings in trusted checkouts. Set `APP` to the project path,
preview the selection, then install all four plugins with their 27 skills.
If you have plugins from an earlier release, go to [Update](#update) instead.

```sh
APP=/absolute/path/to/your-project
python3 cc-openai/install.py --all --scope local --project "$APP" --dry-run
python3 cc-openai/install.py --all --scope local --project "$APP"
(cd "$APP" && codex plugin list --marketplace cc-openai --json)
```

For a smaller set, replace `--all` with names such as `ccm-code ccm-work`.
Open a fresh session in the project. Review optional hooks individually with
`/hooks`. Try `$ccm-code:review-diff Review my working tree for regressions.`

The installer appends missing settings to the project's untracked
`.codex/config.toml` and adds a local Git exclusion if needed. It refuses to
edit tracked or linked settings. Codex shares its plugin cache across projects.
Existing user-wide installs stay active elsewhere. To disable a plugin in this
project, set `enabled = false` in its existing `[plugins."name@cc-openai"]` table.

## Update

**First reinstall the launcher skill, if you use `$all-plugins`.** An installed launcher is
a separate copy that no plugin update touches, and one from before release 1.0.0 refuses the
move to the new plugin names. Remove the old `all-plugins` skill with your client's skill
management, keep the project plugin settings, and install it again in a local Codex chat:

```text
$skill-installer Install skills/all-plugins from galaykos/cc-marketplace at Git ref codex/cc-openai.
```

Then open a new chat for each project that gets its plugins from GitHub and run
`$all-plugins --update --scope local`. The rest of this section is for projects that use
this folder.

Extract the new ZIP separately, then replace the old `cc-openai` directory with
the new one at the same path. Keep your own files outside that folder. Run the
following to refresh the enabled plugins in this project.

```sh
python3 cc-openai/install.py --update --scope local --project "$APP"
```

Run `--all` again to pick up new plugins. Both commands leave a current plugin off that you
disabled in the project, unless an old plugin of its group is on there: that switches it on.
For old names see [below](#plugins-from-an-earlier-release).
Restart your session and review changed hooks.
If verification fails, check the marketplace path, project trust and CLI version.
A cache mismatch requires a release with an updated plugin version.

Local scope selects plugins per checkout. Projects using the same profile share
cached package versions.

### Plugins from an earlier release

Release 1.0.0 folds the 27 old plugins into `ccm-work`, `ccm-code`, `ccm-design` and
`ccm-guard`. `--update` and `--all` replace the old project entries in one write and print
each step, for example `moved: code-review, security → ccm-code`.

- Codex lays the project's settings over your account's, so the move reads both. A new plugin is on
  if any old one of its group was on in this project. If all of them were off, it is written
  as `enabled = false`. You get the whole group, including the parts you had turned off.
- Disabled old entries are replaced like the others, except while your account still has that old
  plugin. Without the entry it would run here again, so it stays and the output names it after
  `kept off here:`. The next `--update` after the account has moved removes it.
- An old plugin of your account that the project has no entry for keeps running beside the new one.
  The output names it after `still running here from your account:`. Move your projects first,
  then [your account](#install-across-projects).
- `command-guard` has no successor. The output says `removed: command-guard, it has no successor`.
- Naming plugins, for example `ccm-code` in place of `--update`, moves the old entries of that group
  only and switches `ccm-code` on, even if all of them were off. If the project already has
  `ccm-code` turned off, it stays off and nothing is moved.
- Add `--dry-run` to see all this without a change. Review the hooks again afterwards.

If another enabled ID is missing, the installer stops and changes nothing. Check for a rename or an
incomplete distribution. Preview removal before applying it and rerun update. This action only
removes, so do not use it for the old plugins above.

```sh
python3 cc-openai/install.py --remove-retired --scope local --project "$APP" --dry-run
python3 cc-openai/install.py --remove-retired --scope local --project "$APP"
```

## Uninstall from one project

```sh
python3 cc-openai/install.py --uninstall --scope local --project "$APP" --dry-run
python3 cc-openai/install.py --uninstall --scope local --project "$APP"
```

This removes only enabled `@cc-openai` plugin entries from the project. It leaves
other marketplaces, disabled overrides, the marketplace source, the user profile
and shared cache intact. Start a fresh project chat after removal.

## Install across projects

User scope is the default if you omit both `--scope` and `--project`.
To install across projects, run `python3 cc-openai/install.py --all --scope user`.
After replacing the download, run `python3 cc-openai/install.py --update --scope user`
to refresh enabled user plugins. You can preview either command with `--dry-run`.

With plugins from an earlier release installed, `--update --scope user` changes nothing. It prints
`Old plugins are installed. Nothing changed. Run these commands to move your account.` and
the `codex plugin remove` and `codex plugin add` commands. Paste them and the account has moved.
If the account reads `cc-openai` from another folder, the list first switches it to this one.
If it reads `cc-openai` from GitHub, the list starts with the command that refreshes it.
`--all --scope user` does the same, with an add command for all four plugins. So does naming
plugins, for the old ones of their groups only.
This check needs Python 3.11+.

ChatGPT uses separate, individual plugin ZIPs. Use this bundle with local Codex.
