# The old plugins

On 2026-12-29 the 31 small plugins of this marketplace became five: `ccm-work`, `ccm-code`, `ccm-design`, `ccm-guard` and
`ccm-updater`. This page says where each one went, what changes for you, and how to bring one back.

- **Last commit with the old plugins:** `6179f67c7799801dc2c08b25ba810f295f1764aa`
- **Tag on that commit:** [`old-plugins`](https://github.com/galaykos/cc-marketplace/tree/old-plugins/plugins)
- **Old and new command names:** [practice.md](practice.md#old-and-new-names)

| Old plugin | Last version | Now in |
|---|---|---|
| `all-plugins` | 0.9.2 | nothing: there are only five plugins to install |
| `api-design` | 0.13.3 | `ccm-code` |
| `approaches` | 0.14.11 | `ccm-work` |
| `ask-ledger` | 0.5.0 | `ccm-guard` |
| `brain` | 0.6.1 | `ccm-work` |
| `candor` | 0.19.0 | `ccm-guard` |
| `code-architecture` | 0.22.5 | `ccm-work` |
| `code-review` | 0.39.15 | `ccm-code` |
| `craft-layer` | 0.65.3 | `ccm-design` |
| `database` | 0.13.5 | `ccm-code` |
| `debugging` | 0.15.2 | `ccm-work` |
| `design-kit` | 0.26.2 | `ccm-design` |
| `devops` | 0.9.16 | `ccm-code` |
| `git-workflow` | 0.19.5 | `ccm-work` |
| `hindsight` | 0.14.7 | `ccm-work` |
| `laravel` | 0.11.5 | `ccm-code` |
| `overseer` | 0.17.3 | `ccm-work` |
| `plugin-updater` | 0.4.5 | `ccm-updater` |
| `resilience` | 0.9.7 | `ccm-code` |
| `secret-scanning` | 0.21.3 | `ccm-guard` |
| `security` | 0.13.8 | `ccm-code` |
| `session-hud` | 0.3.3 | `ccm-guard` |
| `skill-router` | 0.36.2 | `ccm-guard` |
| `stack-scan` | 0.21.15 | `ccm-code` |
| `task-runner` | 0.72.2 | `ccm-work` |
| `taskmaster` | 0.69.5 | `ccm-work` |
| `testing` | 0.20.3 | `ccm-work` |
| `ui-libraries` | 0.7.2 | `ccm-design` |
| `ui-ux` | 0.36.3 | `ccm-design` |
| `ultra-deep-research` | 0.9.6 | `ccm-work` |
| `web-dev` | 0.13.3 | `ccm-code` |

Each part keeps its old name as a folder inside the new plugin, for example `plugins/ccm-work/parts/taskmaster/`. Old changelogs
stay in git: `git show old-plugins:plugins/laravel/CHANGELOG.md`.

**Without a successor:** `/all-plugins:install` and `/all-plugins:uninstall`, the plugin suggester (`/stack-scan:suggest`), and
three agents: `system-architect`, `performance-engineer` and `observability-engineer`, whose rules are in the `ccm-work:system-design`,
`ccm-code:performance-tuning` and `ccm-code:resilience-design` skills. `/approaches:pattern`, `/approaches:rollout`,
`/code-architecture:solid` and `/code-architecture:yagni` are guides now: ask in words.

## What changes when an install moves

Claude Code 2.1.193 or later moves an old install by itself, at the first session start after the marketplace was refreshed. An old
plugin you switched off stays off.

- **You get the whole group.** A project that had only `laravel` gets all of `ccm-code`. A part you had left out or switched off comes
  back with its group. These can stop a write or a turn. Set the switch to `off` under `/config`, or as a variable in capitals
  (`CC_CLARIFY_GATE=off`). The two already in capitals are variables only.

  | What stopped you (old part) | Switch |
  |---|---|
  | a file change before you answered a question (taskmaster) | `cc_clarify_gate` |
  | a task card or spec that fails its check, first questions that are all technical (taskmaster) | `cc_taskmaster_lint`, `cc_intake` |
  | publishing a local mockup page (taskmaster, ui-ux) | `cc_preview_guard`, in `ccm-work` and in `ccm-design` |
  | a design or copy task for a subagent that leaves too much open (task-runner) | `cc_dispatch_lint` |
  | skipped or emptied tests (testing) | `cc_protect_tests` |
  | Claude trailers, merging with red checks (git-workflow) | `CLAUDE_AI_TRAILER=allow`, `cc_merge_checks` |
  | comments and elided code (code-review) | `cc_comment_guard`, `cc_elision_guard` |
  | risky GitHub workflows (devops) | `cc_workflow_guard` |
  | a UI change nobody looked at (ui-ux, craft-layer) | `cc_ui_check`, `cc_look_first` |
  | secrets in prompts, writes and commits (secret-scanning) | `cc_secret_prompt`, `cc_secret_scan`, `cc_secret_commit_scan` |
  | unproven claims, a run stopped early, a forgotten lockfile, files never opened (candor) | `cc_evidence_gate`, `task_runner_stop_gate`, `cc_lockfile_gate`, `CC_COVERAGE_GATE`; `cc_candor_gate` for all of it |
  | doing less than asked (candor) | `cc_avert` |
  | names from your request that the reply leaves out, a first reply that does not restate it (ask-ledger) | `cc_ask_ledger`, `cc_ask_ledger_reading` |

  No switch, only disabling the whole plugin: `stack-scan`, `web-dev`, `ui-libraries`, `ultra-deep-research`, the install guard of
  `plugin-updater` (in `ccm-guard`), `overseer` while a program is open, `taskmaster` during `/ccm-work:brainstorm`.
  The Hooks table in each plugin's README says what each one stops.
- **Two checks are stricter**, in a new install too. The table has their switches.
  - `cc_clarify_gate` was `off` and is `block`: no project file is written until you have answered a question about your request. A
    `claude -p` job is held the same way; write "no questions" in its prompt.
  - `cc_avert` was `notify` and is `on`: you are asked before a step that does less than you wanted, for a reason you never gave. Under
    `claude -p` that step is refused. `CC_AVERT=notify` only leaves a note, as before.
- **Saved options.** When several old plugins become one, the options saved for the first one that moved are kept. Set the others again.
- **Updates.** `plugin-updater` also updated account-wide and project-wide plugins. `ccm-updater` updates only those installed for the
  open project alone, at every session start instead of once a day (`cc_plugin_updater_interval`). For the rest, turn on auto-update for the marketplace (`/plugin`, Marketplaces) or run
  `claude plugin update <plugin>@<marketplace> --scope user`.
- **Plugins installed for a whole project** (`--scope project`): the name in `.claude/settings.json` changes, but in our test nothing was
  installed. Run `claude plugin install ccm-code@cc-plugins-marketplace --scope project` and commit the changed file.
- **On for your account, off in one project:** the new plugin does not know about the old "off". First start one session in a project
  where the plugin is on; that moves it. Then run `claude plugin disable ccm-code@cc-plugins-marketplace --scope local` in the project
  where you want it off. Too early, the command answers "already disabled" and changes nothing.
- **A plugin disappeared and nothing took its place:** Claude Code was older than 2.1.193. Update it and install the plugin from the
  table by hand.

There is no automatic way back. A fault in a new plugin is fixed in the new plugin.

## Bring one back

To read an old file, open the tag on GitHub or use `git show old-plugins:plugins/<name>/<file>`. To make an old plugin installable
again, run this in a clone of this repository. It needs `jq`.

```bash
name=laravel
git checkout old-plugins -- "plugins/$name"
git show old-plugins:.claude-plugin/marketplace.json > /tmp/old-marketplace.json
jq --arg n "$name" --slurpfile old /tmp/old-marketplace.json '.plugins += [$old[0].plugins[] | select(.name == $n)] | del(.renames[$n])' .claude-plugin/marketplace.json > /tmp/new-marketplace.json
mv /tmp/new-marketplace.json .claude-plugin/marketplace.json
awk -F '	' -v n="$name" '$1 != n' scripts/removed-plugins.tsv > /tmp/removed-plugins.tsv
mv /tmp/removed-plugins.tsv scripts/removed-plugins.tsv
```

The last three steps matter: as long as the old name is in `renames`, Claude Code turns the plugin into its successor again. After that,
`claude plugin install laravel@cc-plugins-marketplace` works from that clone (`claude plugin marketplace add <folder>`).

- Adding the folder points the whole marketplace at it, so the ccm-* plugins update from it too. To go back, delete
  `cc-plugins-marketplace` under `extraKnownMarketplaces` in `~/.claude/settings.json`, then run
  `claude plugin marketplace add galaykos/cc-marketplace`. The old plugin then turns into its successor again. Do not run
  `claude plugin marketplace remove`: it uninstalls every plugin of this marketplace.
- For everyone, putting it on `master` is not enough. `scripts/validate.sh` stays red until its row is out of `OLD` in
  `scripts/check-names.py`, the README table lists it, and its folder names no other old plugin or deleted build file,
  claims no lane its successor owns and holds no test harness; it prints each line to fix.
  `openai/test_port.py` fails until `openai/build.py`, `openai/install.py` and that test know the plugin.
- Installs that already moved stay on the new plugin. Whoever wants the old one installs it.
- The old plugin's hooks run beside the new ones, so most checks speak twice. Switch the part off in the new plugin.

Tried with `laravel` 0.11.5 on 2026-12-29.
