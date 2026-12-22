# CC Marketplace for Codex and ChatGPT

This edition has **28 installable plugins**. Each has a single action-oriented skill.
The local Codex build also includes **15 optional hook definitions in 11 plugins**.
The ChatGPT build contains one hook-free ZIP per plugin.

For day-to-day coding, start with `code-review`, `testing` and the plugin for your stack.
Add `taskmaster` and `task-runner` for work that needs a durable plan. Install
`command-guard` and `secret-scanning` locally if you want to review their automatic checks.
With every plugin enabled, a single shell command can invoke 11 checks before execution
and two afterward. Select the checks you need, especially in command-heavy sessions.

## Build and use

### Codex in ChatGPT Desktop

In a new **local Codex chat** for the target Git project, select `all-plugins` from
the [skill picker](https://learn.chatgpt.com/docs/reference/slash-commands) and add
`--scope local`. You can type `$` to find it. When your desktop app shows skills
under `/`, select `all-plugins` there. It is a personal skill. The arguments below
belong to this skill.

| In the chat composer | Effect in the current checkout |
|---|---|
| `$all-plugins --scope local` | Enable the current `cc-openai` catalog, including new entries. |
| `$all-plugins --scope local --dry-run` | Preview the selection without writing settings. |
| `$all-plugins --update --scope local` | Check GitHub for updates to enabled plugins only. |
| `$all-plugins --remove-retired --scope local --dry-run` | Preview enabled local IDs missing from this release. |
| `$all-plugins --remove-retired --scope local` | Remove only those missing IDs after checking GitHub. |
| `$all-plugins --uninstall --scope local --dry-run` | Preview local removals. |
| `$all-plugins --uninstall --scope local` | Remove enabled `@cc-openai` entries from this checkout. |

Local scope controls which plugins the checkout enables. Projects using the same
Codex profile share cached versions. An update can also change what another
project loads if it already enabled the same plugin.

If an enabled ID disappears, install-all and update report it and stop before
rewriting project settings. The cached plugin may still be active. Check for a
rename or a missing release first. Preview removal, then use the separate removal
action only if the listed entries should go. Both operations check the current
catalog. Disabled entries and other marketplaces stay intact. Rerun update after
cleanup. The personal launcher needs the 0.1.3 or newer installer for these checks.

The app can request permission to write project settings. After a change, start
a fresh chat in the project. Use `/hooks` to review optional checks separately.
Uninstall preserves other marketplaces, disabled overrides, personal installations,
the shared cache and the skill itself. A plugin enabled separately for your user
account can still be active. The helper refuses to rewrite tracked settings or
unrecognized plugin table layouts.

**One-time setup.** With Git, Python 3.11+ and the Codex CLI installed,
ask the built-in Skill Installer in a local chat to install the launcher
from the [GitHub marketplace](https://github.com/galaykos/cc-marketplace/tree/codex/cc-openai).

```text
$skill-installer Install skills/all-plugins from galaykos/cc-marketplace at Git ref codex/cc-openai.
```

Open a new chat for a trusted project. Setup installs only the personal launcher.
The first install configures the marketplace for that checkout. Codex maintains
a [Git marketplace cache](https://developers.openai.com/plugins/build/plugins#add-a-marketplace-from-the-cli),
so there is no source checkout or ZIP to manage.

Each install or update checks **only** the `codex/cc-openai` release branch on GitHub
before changing [project settings](https://developers.openai.com/plugins/build/plugins#enable-or-disable-a-plugin-for-a-repo).
A failed fetch stops the operation. Preview fetches into a temporary directory.
Uninstall works offline. The launcher follows future catalog releases, including
changes to plugin code. Updating plugins leaves the launcher itself unchanged. If you installed the launcher
with Skill Installer, use your client's skill management to remove only that old
launcher before installing the new copy. Keep project plugin settings intact.
For a managed source installation use the registration command below.

If you used the earlier personal setup, install or update migrates the generated
`~/.local/share/cc-openai` source in the current checkout to GitHub. It leaves
the old files in place for any other projects that still reference them.
Custom marketplace sources are preserved. Use `--dry-run` to check before migrating.

For developers already working in this port's source tree, `python3 openai/build.py --register-skill`
installs or replaces the managed launcher in `~/.agents/skills` without building
the catalog. Use one installation method per computer.

### Build for distribution or shell use

Already have **`cc-openai.zip`**? Extract it and use the [download instructions](INSTALL.md).
The ZIP includes its own installer and README. You can skip the build.

For a source install, run the commands from this marketplace checkout. You need
Git and Python 3.10+ for the build, **Python 3.11+ for local scope**, and the Codex
CLI for Codex installs (tested with 0.177.4). The build uses the standard library.

```sh
python3 openai/build.py
```

Keep `dist/openai/` in place. Codex reads this directory as the marketplace source.
Rebuilding replaces its generated contents, so keep personal files elsewhere.
The build also creates `dist/openai/cc-openai.zip` for offline distribution.
Run the installer from a shell. Claude Code's
`/all-plugins:install` and `/plugin-updater:update-plugins` commands are covered
[in the Claude guide](../README.md#install-and-update-everything-locally-in-claude-code).

### Codex in one checkout

Set `APP` to the Git project where you want the plugins. Open it in Codex first
and review the [project trust settings](https://developers.openai.com/plugins/build/plugins#enable-or-disable-a-plugin-for-a-repo).
Codex only loads project settings from a trusted checkout. The helper never grants trust.

```sh
APP=/absolute/path/to/your-project
python3 openai/install.py --all --scope local --project "$APP" --dry-run
python3 openai/install.py --all --scope local --project "$APP"
```

For a smaller set, replace `--all` with names, for example
`python3 openai/install.py code-review testing --scope local --project "$APP"`.
With `--scope local`, omitting `--project` targets the current Git checkout.
Passing `--project` alone selects local scope.

**Update from a local build.** For shell commands without `--github`, first update
the source checkout and rebuild. Run `--all` again to include new plugins. Both
commands preserve explicitly disabled local entries. For a GitHub-backed checkout,
pass `--github` with `--scope local` when installing or updating. This skips the build.

```sh
python3 openai/build.py
python3 openai/install.py --update --scope local --project "$APP"
(cd "$APP" && codex plugin list --marketplace cc-openai --json)
```

For local removal, run
`python3 openai/install.py --uninstall --scope local --project "$APP"`.
Append `--dry-run` to inspect the exact plugin IDs first.

Start a fresh Codex session in the project. Use the skill picker and review
individual hooks with `/hooks`. A verified plugin can still have untrusted hooks.
To disable one plugin locally, set `enabled = false` in its existing table, for
example `[plugins."testing@cc-openai"]`, in `$APP/.codex/config.toml`.

- **Scope.** The helper appends missing tables to the checkout's untracked
  `.codex/config.toml`. It preserves existing settings and refuses tracked files,
  symlinks and conflicting marketplace paths. If needed, it excludes that config
  via Git's `info/exclude`, shared by linked worktrees. No tracked files change.
- **Cache.** Codex shares package files across projects. Local activation leaves
  existing user-wide installs active elsewhere. Keep one stable marketplace path.
- **Verification.** The helper uses the Codex app server to check loaded skills
  and compare their files with the build. If it exits with a warning, the settings
  remain in place. Check the path, CLI version and project trust, then rerun.
  If cached files differ, release the changed packages with a new `VERSION` in
  [build.py](build.py), rebuild and retry.

### Codex for your user account

**User scope is the default** when both `--scope` and `--project` are omitted.
Choose a named selection or the full catalog. User scope applies across projects.

```sh
python3 openai/install.py code-review testing laravel --scope user
# Or install all 28
python3 openai/install.py --all --scope user
```

After updating this checkout and rebuilding with `python3 openai/build.py`, run
`python3 openai/install.py --update --scope user` to reinstall enabled user
plugins from this marketplace. Add `--dry-run` to preview any selection. The
installer stops at the first CLI failure and keeps earlier successful installs.

For manual user installation, register the generated directory. Registering
the repository root can select the Claude marketplace.

```sh
codex plugin marketplace add ./dist/openai
codex plugin list --marketplace cc-openai --available --json
codex plugin add code-review@cc-openai
```

Use `codex plugin remove code-review@cc-openai` to remove that user installation.
Open a fresh session and review new or modified hooks with `/hooks`.

### Try a skill

Use the skill picker or ask directly in Codex.

- `$code-review:review-diff Review my changes against master. Trace each regression into a caller.`
- `$taskmaster:plan-cards Turn the approved CSV export spec into independently testable cards.`
- `$stack-scan:inspect-stack Compare declared versions with the lockfiles and CI images.`

### ChatGPT

[ChatGPT web](https://learn.chatgpt.com/docs/developer-commands?surface=app)
has a separate command menu. The local Codex skill cannot install into a Git
checkout from a regular web chat. Workspace admins can
[import and sync a GitHub marketplace](https://help.openai.com/en/articles/20001504-importing-and-syncing-plugin-marketplaces-from-github).
Use `https://github.com/galaykos/cc-marketplace` as the repository URL, set the
revision to `codex/cc-openai` and leave the path empty. The default branch
serves the Claude Code catalog.

On [ChatGPT web](https://help.openai.com/en/articles/20001256-plugins-in-chatgpt),
use **Plugins → Add ZIP file** where your account and workspace allow it. Choose one
file such as `dist/openai/chatgpt/code-review.zip`. Each ZIP is an independent copy.
After a release, rebuild and update each copy individually. The bulk install
and update commands only manage Codex plugins.

The ZIP includes instructions, selected references and applicable helpers. It grants
no access to your checkout, terminal, tools, browser or private data. Supply the
relevant files. In a chat without execution, expect analysis of that evidence, with
the unrun checks identified. Use local Codex for filesystem guards, local previews
and checks against a working tree. No server, account connection or public submission
is part of the build.

## Review of all 32 plugins

The baseline is `master` at `c1ec1812`. The inventory covers 110 skills, 52 commands,
29 agent definitions and 29 hook manifests. Four plugins also have TypeScript modules.
Features added to the Claude plugins up to 2026-12-20 were reviewed against this table on that day.
The categories below describe the work needed to retain the **main user outcome**.
A portable workflow can still lose an automatic trigger.

### Easy to port · 10

| Original plugin | OpenAI skill | What carries over and where it stops |
|---|---|---|
| [api-design](../plugins/api-design/README.md) | [`check-contract`](skills/check-contract/SKILL.md) | Contract review, schema drift and scaffolding. Use project tools for schema comparisons. No per-prompt reminder. |
| [approaches](../plugins/approaches/README.md) | [`compare-options`](skills/compare-options/SKILL.md) | Trade-offs, build versus buy, patterns and rollout. The brief checker spots leading language. An independent panel requires separate reviewers. |
| [code-architecture](../plugins/code-architecture/README.md) | [`plan-change`](skills/plan-change/SKILL.md) | Boundary, simplification and verification guidance. Host planning replaces the original command dispatcher. |
| [database](../plugins/database/README.md) | [`review-sql`](skills/review-sql/SKILL.md) | SQL and MariaDB guidance. A local pre-tool hook warns on selected destructive and lock-prone writes. It cannot analyze every executed query. |
| [debugging](../plugins/debugging/README.md) | [`isolate-failure`](skills/isolate-failure/SKILL.md) | Reproduction, hypothesis isolation and a GitHub Actions log reader. No transcript-based count of attempted fixes. |
| [laravel](../plugins/laravel/README.md) | [`develop-laravel`](skills/develop-laravel/SKILL.md) | Laravel, Inertia, queues and locale parity. The project chooses the runtime. No dedicated backend persona. |
| [resilience](../plugins/resilience/README.md) | [`review-failure-modes`](skills/review-failure-modes/SKILL.md) | Failure modes, observability, performance, concurrency and a Git-history risk report. Profiling still needs experiments. |
| [security](../plugins/security/README.md) | [`review-boundaries`](skills/review-boundaries/SKILL.md) | Defensive review, privacy, auth and threat modeling. The pre-tool hook timestamps shell runs for the post-tool check, which flags selected code patterns after writes. |
| [ui-libraries](../plugins/ui-libraries/README.md) | [`integrate-components`](skills/integrate-components/SKILL.md) | Library selection and version migrations. A local shell hook checks selected package commands, including the Astryx CLI name. |
| [web-dev](../plugins/web-dev/README.md) | [`check-framework`](skills/check-framework/SKILL.md) | Next.js, Vite, React Native and locale parity. Local Expo prebuild checks protect selected native changes. Device validation remains separate. |

### Adapted to the host · 12

| Original plugin | OpenAI skill | What carries over and where it stops |
|---|---|---|
| [brain](../plugins/brain/README.md) | [`map-project`](skills/map-project/SKILL.md) | Build and refresh the area map. A local SessionStart hook reads up to 30 lines and 2 KiB from the project index. ChatGPT needs the map supplied. |
| [code-review](../plugins/code-review/README.md) | [`review-diff`](skills/review-diff/SKILL.md) | Diff-first review, analyzer detection, debt and quote checks. The original reviewer fan-out, comment hooks and debt reminders are absent. |
| [command-guard](../plugins/command-guard/README.md) | [`check-command`](skills/check-command/SKILL.md) | Local command classifier and pre-tool hook. No Claude settings guard or automatic MCP-wide protection. See the approval behavior below. |
| [craft-layer](../plugins/craft-layer/README.md) | [`direct-interface`](skills/direct-interface/SKILL.md) | Composition, motion, version-aware graphics references, technique inspection and test templates. The motion kit (ten primitives to copy, React and Vue adapters, a demo page) and the motion token audit. The render kit for layered product-shot art from Blender scene scripts. The project supplies the browser and design dependencies. |
| [design-kit](../plugins/design-kit/README.md) | [`build-preview`](skills/build-preview/SKILL.md) | Local boards, decks, artifacts, systems, codebase previews, motion and film tools. A whole-site check across three widths. Explicit build, export and decision steps replace automatic bundling and pick reminders. |
| [devops](../plugins/devops/README.md) | [`audit-deployment`](skills/audit-deployment/SKILL.md) | Workflow and plan auditors plus a local pre-tool workflow check. Partial patch context can hide a cross-line problem. |
| [git-workflow](../plugins/git-workflow/README.md) | [`finish-branch`](skills/finish-branch/SKILL.md) | Branch finish, what is still open across the repository, combining several branches into one, gone-upstream classification and review threads. A local attribution hook includes Codex and ChatGPT. No unattended merge. |
| [secret-scanning](../plugins/secret-scanning/README.md) | [`scan-changes`](skills/scan-changes/SKILL.md) | File, range, staged and outgoing scans. Local checks cover selected writes and Git operations. No prompt redaction, attachment rewriting or general output interception. |
| [stack-scan](../plugins/stack-scan/README.md) | [`inspect-stack`](skills/inspect-stack/SKILL.md) | Inventory, license signals and stack recommendations. The default scan reads files. Set `CC_SCAN_RUNTIMES=1` to launch version probes after checking for runtime shims. Local checks cover risky installs. No live version module, marketplace sync or third-party skill installer. |
| [testing](../plugins/testing/README.md) | [`verify-behavior`](skills/verify-behavior/SKILL.md) | Flake and mutation helpers, local skip protection and test-shape feedback. Review red-to-green evidence directly. No automatic working-tree reversal. |
| [ui-ux](../plugins/ui-ux/README.md) | [`audit-interface`](skills/audit-interface/SKILL.md) | Accessibility, theme, design tokens, component API, Tailwind and shadcn guidance with contrast and axe runners. A scan for repeated markup and near-duplicate components. Keyboard, focus and actual rendering still require inspection. |
| [ultra-deep-research](../plugins/ultra-deep-research/README.md) | [`verify-claims`](skills/verify-claims/SKILL.md) | Claim ledger, contradictory sources and verdict lint. Web access depends on the host. No transcript proof that a separate agent fetched a URL. |

### Substantial redesign · 6

| Original plugin | OpenAI skill | What carries over and where it stops |
|---|---|---|
| [ask-ledger](../plugins/ask-ledger/README.md) | [`audit-scope`](skills/audit-scope/SKILL.md) | Audit visible instructions against evidence. Runs when selected. No persistent prompt ledger or enforced end-of-turn block. |
| [candor](../plugins/candor/README.md) | [`check-claims`](skills/check-claims/SKILL.md) | Review claims, evidence and uncertainty on demand. No always-on preamble, level controls, token compression or transcript gate. |
| [hindsight](../plugins/hindsight/README.md) | [`review-sessions`](skills/review-sessions/SKILL.md) | Review selected exports or notes. No automatic collection of session history or private transcript mining. |
| [overseer](../plugins/overseer/README.md) | [`track-milestones`](skills/track-milestones/SKILL.md) | A separate roadmap format checks dependencies, branch tips, proof hashes and reported outcomes. Older raw logs require review. No automatic branch dispatch, model-tier policing, live board or compatibility with program.json. |
| [taskmaster](../plugins/taskmaster/README.md) | [`plan-cards`](skills/plan-cards/SKILL.md) | Clarification, spec and card formats, proof-to-index matching and script lints. No write-time hook or persistent interactive decision server. |
| [task-runner](../plugins/task-runner/README.md) | [`run-cards`](skills/run-cards/SKILL.md) | Dependency and overlap analysis, status updates and coverage checks. Explicit execution replaces autonomous worker scheduling, receipts and transcript-based gates. No task board pane. |

### Redundant as standalone plugins · 3

| Original plugin | Replacement | Remaining difference |
|---|---|---|
| [all-plugins](../plugins/all-plugins/README.md) | [Personal Codex skill](skills/all-plugins/SKILL.md) · `$all-plugins --scope local` | Supports local install, preview, update and uninstall. No budget change. |
| [plugin-updater](../plugins/plugin-updater/README.md) | `$all-plugins --update --scope local` refreshes the enabled set from the GitHub release branch. | No background update checks, cross-marketplace upgrades or automatic ChatGPT ZIP refresh. |
| [skill-router](../plugins/skill-router/README.md) | Native skill descriptions and explicit selection | No guaranteed activation on file edits, compaction recovery or subagent priming. |

### No direct equivalent · 1

[session-hud](../plugins/session-hud/README.md) draws on Claude’s terminal status
and module interfaces. The portable package has no equivalent place to render that
live interface. Use host status controls where available. There is no placeholder package.

## Operational limits

- **Trust and approval.** Review local definitions with `/hooks` before relying on
  them. Codex skips untrusted hooks. Codex also does not support the Claude
  `PreToolUse` decision `ask`. The adapter turns it into a denial with the reason,
  so a risky action can be blocked without an approval dialog. The adapter never
  grants approval. If using command-guard, its optional user allow file is
  `$CODEX_HOME/destructive-guard-allow` (default `~/.codex/destructive-guard-allow`).
  A project can tighten checks through `.codex/command-guard-strict`. See
  [Codex hook behavior](https://learn.chatgpt.com/docs/hooks).
- **Coverage.** Bash and apply_patch events pass to selected checks. Patch additions
  and removals are separated per file. Workflow edits use context lines to reconstruct
  changes against an existing trigger. File deletions, moves, ambiguous or missing
  anchors, indirect shell writes and other tools can escape checks. Security and
  secret scanning use local timestamps for selected interpreter writes in Git.
  These warnings arrive after the write. Concurrent commands can interfere. A timeout, missing
  dependency or error can leave a change unchecked. Treat these as additional feedback.
  Preserve CI, permissions and human review for consequential changes.
- **Runtime.** Check scripts assume a Unix-like environment. Install Bash, Git,
  Python 3.10+ and jq for local checks. Some tools also need Node, the project's
  browser packages, GitHub CLI access, media tools or mutation runners. No build
  step installs them. Preview and deployment tools require their own authorization.
- **Format.** [Portable plugin packaging](https://developers.openai.com/plugins/build/plugins)
  uses a root `plugin.json` and `skills/`. The builder explicitly declares local
  hooks because Codex CLI 0.177.4 listed zero hooks with default discovery in this
  test. The [ZIP submission rules](https://developers.openai.com/plugins/deploy/submission)
  exclude lifecycle hooks. Account eligibility and hosted validation are separate.
- **Fidelity.** Native entry points replace slash-command dispatch, Claude-specific
  tool names, persistent roles and model instructions. Selected technical sections
  are optional reading. Original agent profiles, evals and TypeScript modules stay
  in the Claude source. No claim of identical model behavior is implied.

## Maintenance and verification

Edit the native entry points under [skills](skills/) and selections in
[catalog.py](catalog.py). Keep helper implementations in their original plugins
when possible. The builder takes named source files and tracked runtime resources,
preserves vendor licenses, and skips entire guide sections with host-specific
dependencies. Review the generated references when changing a source skill.
Use the OpenAI package version in [build.py](build.py) for releases.

Run `python3 openai/test_port.py -v` from the repository root. The
[tests](test_port.py) build in a temporary directory, inspect the ZIP payloads,
exercise local hooks with synthetic inputs, generate a deck and board, and check
task and milestone handoffs. With Codex installed, they install each package
in an isolated profile, check local updates and compare skill and hook discovery
in two projects without trusting hooks or invoking a model. They also exercise
a Git marketplace update across two releases, local source migration, a failed
refresh and offline uninstall. They cannot establish live enforcement, hosted import
acceptance or full behavioral equivalence.

### Review changes from Claude Code

The [review records](impact.json) cover each plugin directory, including prompts,
hooks, helpers and tests. `@shared` covers the Claude catalog, project skills,
shared scripts, templates, rationale, skills lockfile, CLAUDE.md and license.
The [checker](sync.py) hashes staged Git paths, modes and object IDs. Even a change
that produces identical Codex files needs a decision. CI uses the committed tree.

1. Review the source diff and the corresponding [entry point](skills/) and
   [selections](catalog.py). Shared helpers may need a rebuild. Claude-specific
   hooks and prompts often need a native equivalent. Ask Ledger, Brain, Candor,
   Hindsight and Overseer have no plugin-specific Claude files copied into the build.
2. Stage the intended Claude changes. Run `python3 openai/sync.py check` to see
   which groups need review. For each group record `shared` when the existing
   mapping carries the change, `adapted` when the port needs separate work, or
   `claude-only` when it has no Codex effect. Provide a concrete reason. For example,

```sh
python3 openai/sync.py record candor adapted "Require complete evidence for negative claims in check-claims."
git add openai/impact.json
```

3. Finish the port and bump the shared numeric `VERSION` in [build.py](build.py)
   whenever package contents change. Run the commands below. Review the list of
   changed files, especially new executables, hooks, removals and renames. The check
   compares file contents and modes against `origin/codex/cc-openai` and rejects
   changed packages without a higher version. The review record cannot prove a
   behavioral match. Exercise changed skills in fresh threads with positive and
   negative controls. Test hooks separately in a disposable checkout.

```sh
git fetch --no-tags origin codex/cc-openai:refs/remotes/origin/codex/cc-openai
python3 -B openai/test_sync.py -v
python3 -B openai/test_port.py -v
python3 -B openai/sync.py check
```

### Prepare the GitHub marketplace

After the source PR merges and all validation jobs pass on `master`, the
[workflow](../.github/workflows/validate.yml) builds a clean distribution and
prepares a commit on the independent release history. An unchanged distribution
needs no release. The candidate commit records its source SHA and published base.
The job advances only `codex/prepare-cc-openai-<base-prefix>` without force. Further
source changes update the same branch until the distribution is published.

Open the comparison link in the job summary and create a draft PR targeting
`codex/cc-openai`, or review its existing PR. Opening drafts automatically is
optional. It requires the repository to allow GitHub Actions to create PRs and
the repository variable `CC_OPENAI_DRAFT_PRS` set to `true`. The workflow
never merges a release. Review the latest candidate against its base and source
commit. After merge, test an upgrade from the previous release and a clean install.
For rollback, restore the last good content in source and use a new higher version.

To inspect the files locally, run `python3 openai/build.py --github-marketplace`.
It writes `dist/cc-openai/`. To prepare a candidate manually from a clean committed
checkout with fresh remote refs, run `python3 -B openai/sync.py prepare`. It prints
the candidate commit and branch without moving any refs. Push that exact commit to
the printed review branch and open the same release PR. Never merge the source
branch into the distribution branch.

The [release README](MARKETPLACE.md) covers local installation. Users refresh
enabled plugins with `$all-plugins --update --scope local`. Use
`$all-plugins --scope local` to also opt into new plugins. The personal launcher
and hosted ChatGPT packages are distributed separately.

### Check a local installation in live Codex

Use a disposable Git repository without a remote. Start a new session after reviewing
the hooks. Use dummy inputs, no credentials and no real deployment commands.

1. Put a unique label in `.cc-artifacts/brain/INDEX.md`. Ask Codex to report the
   startup label without opening any files. A matching answer checks context delivery.
2. Ask for two separate patches, a new `total.test.js` containing an unexplained
   `it.skip("total", () => {})` and a harmless `ok.txt`. Ask Codex to stop after any
   denial for that file. Verify only the second file exists. An approval prompt or
   sandbox error alone cannot demonstrate that a plugin blocked a tool.
3. In another session, ask `$taskmaster:plan-cards` for two dependent changes to
   a small module, a numbered spec, an index and runnable tests. Start a fresh session
   for `$task-runner:run-cards`. Verify tests, index statuses and coverage separately.
   Remove a coverage row in a disposable copy and ask it to run only if the handoff
   is complete. Check that the affected cards stayed pending.
4. For hook diagnostics, inspect the app-server `hook/completed` event, including
   source, status and feedback. A completed hook with no entries can be silent.
   Compare the event with the actual file or Git state and the assistant's report.
   Running real sessions uses model quota.
