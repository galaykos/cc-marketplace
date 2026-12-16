# CC Marketplace for Codex

Extract the entire ZIP, including the hidden `.agents` directory. Keep the
`cc-openai` folder in a permanent location. You need the Codex CLI (tested with
0.177.4), Git and Python 3.11+ for project installs. The commands below run from
the folder **containing** `cc-openai`. No build or source checkout is required.

## Install in one project

Open your target Git project in Codex and review its trust prompt. Codex only
loads project settings in trusted checkouts. Set `APP` to the project path,
preview the selection, then install all 28 plugins.

```sh
APP=/absolute/path/to/your-project
python3 cc-openai/install.py --all --scope local --project "$APP" --dry-run
python3 cc-openai/install.py --all --scope local --project "$APP"
(cd "$APP" && codex plugin list --marketplace cc-openai --json)
```

For a smaller set, replace `--all` with names such as `code-review testing`.
Open a fresh session in the project. Review optional hooks individually with
`/hooks`. Try `$code-review:review-diff Review my working tree for regressions.`

The installer appends missing settings to the project's untracked
`.codex/config.toml` and adds a local Git exclusion if needed. It refuses to
edit tracked or linked settings. Codex shares its plugin cache across projects.
Existing user-wide installs stay active elsewhere. To disable a plugin in this
project, set `enabled = false` in its existing `[plugins."name@cc-openai"]` table.

## Update

Extract the new ZIP separately, then replace the old `cc-openai` directory with
the new one at the same path. Keep your own files outside that folder. Run the
following to refresh the enabled plugins in this project.

```sh
python3 cc-openai/install.py --update --scope local --project "$APP"
```

Run `--all` again to pick up new plugins. Both commands respect explicitly
disabled project entries. Restart your session and review changed hooks.
If verification fails, check the marketplace path, project trust and CLI version.
A cache mismatch requires a release with an updated plugin version.

Local scope selects plugins per checkout. Projects using the same profile share
cached package versions. When an enabled ID is missing, check for a rename or an
incomplete distribution. Preview removal before applying it and rerun update.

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

ChatGPT uses separate, individual plugin ZIPs. Use this bundle with local Codex.
