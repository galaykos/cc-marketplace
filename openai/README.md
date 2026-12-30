# CC Marketplace for Codex and ChatGPT

This edition has **four installable plugins with 27 skills**. The local Codex build also
includes **14 optional hook definitions**. The ChatGPT build contains one hook-free ZIP
per plugin.

| Plugin | Skills | Optional local hooks |
|---|---|---|
| [ccm-work](../plugins/ccm-work/README.md) | `compare-options`, `map-project`, `plan-change`, `isolate-failure`, `finish-branch`, `review-sessions`, `track-milestones`, `run-cards`, `plan-cards`, `verify-behavior`, `verify-claims` | 4: the area map at session start, AI attribution lines, skipped tests, test shape |
| [ccm-code](../plugins/ccm-code/README.md) | `check-contract`, `review-diff`, `review-sql`, `audit-deployment`, `develop-laravel`, `review-failure-modes`, `review-boundaries`, `inspect-stack`, `check-framework` | 6: SQL writes, workflow edits, risky code patterns (two hooks), risky installs, Expo prebuild |
| [ccm-design](../plugins/ccm-design/README.md) | `direct-interface`, `build-preview`, `integrate-components`, `audit-interface` | 1: package commands |
| [ccm-guard](../plugins/ccm-guard/README.md) | `audit-scope`, `check-claims`, `scan-changes` | 3: secrets in writes, in Git operations and in files a command wrote |

If you have plugins from an earlier release, such as `code-review`,
[move them first](#move-from-the-old-plugins).

For day-to-day coding, start with `ccm-code` and `ccm-work`. Install `ccm-guard` locally
if you want to review its automatic secret checks.
With every plugin enabled, a single shell command can invoke 10 checks before execution
and two afterward. Select the checks you need with `/hooks`, especially in
command-heavy sessions.

## Build and use

### Codex in ChatGPT Desktop

In a new **local Codex chat** for the target Git project, select `all-plugins` from
the [skill picker](https://learn.chatgpt.com/docs/reference/slash-commands) and add
`--scope local`. You can type `$` to find it. When your desktop app shows skills
under `/`, select `all-plugins` there. It is a personal skill. The arguments below
belong to this skill.

| In the chat composer | Effect in the current checkout |
|---|---|
| `$all-plugins --scope local` | Enable the current `cc-openai` catalog, including new entries. Moves old plugin names. |
| `$all-plugins --scope local --dry-run` | Preview the selection without writing settings. |
| `$all-plugins --update --scope local` | Check GitHub for updates to enabled plugins only. Moves old plugin names. |
| `$all-plugins --remove-retired --scope local --dry-run` | Preview enabled local IDs missing from this release. |
| `$all-plugins --remove-retired --scope local` | Remove only those missing IDs after checking GitHub. |
| `$all-plugins --uninstall --scope local --dry-run` | Preview local removals. |
| `$all-plugins --uninstall --scope local` | Remove enabled `@cc-openai` entries from this checkout. |

Local scope controls which plugins the checkout enables. Projects using the same
Codex profile share cached versions. An update can also change what another
project loads if it already enabled the same plugin.

Install-all and update replace the plugin names of earlier releases with the new
ones ([the move](#move-from-the-old-plugins)). If any other enabled ID disappears,
they report it and stop before rewriting project settings. The cached plugin may
still be active. Check for a rename or a missing release first. Preview removal,
then use the separate removal action only if the listed entries should go. Both
operations check the current catalog. Other marketplaces and the disabled entries of
current plugins stay intact. For the disabled entry of an old name see the move. Rerun
update after cleanup. The move needs a personal launcher from release 1.0.0 or later.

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
Run the installer from a shell. Installing in Claude Code is covered
[in the Claude guide](../README.md#install).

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
`python3 openai/install.py ccm-code ccm-work --scope local --project "$APP"`.
With `--scope local`, omitting `--project` targets the current Git checkout.
Passing `--project` alone selects local scope.

**Update from a local build.** For shell commands without `--github`, first update
the source checkout and rebuild. Run `--all` again to include new plugins. Both
commands leave a current plugin off that you disabled in the project, and [move old plugin
names](#move-from-the-old-plugins), disabled ones too. For a GitHub-backed checkout,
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
example `[plugins."ccm-work@cc-openai"]`, in `$APP/.codex/config.toml`.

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
python3 openai/install.py ccm-code ccm-work --scope user
# Or install all four
python3 openai/install.py --all --scope user
```

After updating this checkout and rebuilding with `python3 openai/build.py`, run
`python3 openai/install.py --update --scope user` to reinstall enabled user
plugins from this marketplace. Add `--dry-run` to preview any selection. The
installer stops at the first CLI failure and keeps earlier successful installs.
Plugins from an earlier release need [the move](#move-from-the-old-plugins) first.

For manual user installation, register the generated directory. Registering
the repository root can select the Claude marketplace.

```sh
codex plugin marketplace add ./dist/openai
codex plugin list --marketplace cc-openai --available --json
codex plugin add ccm-code@cc-openai
```

Use `codex plugin remove ccm-code@cc-openai` to remove that user installation.
Open a fresh session and review new or modified hooks with `/hooks`.

### Try a skill

Use the skill picker or ask directly in Codex.

- `$ccm-code:review-diff Review my changes against master. Trace each regression into a caller.`
- `$ccm-work:plan-cards Turn the approved CSV export spec into independently testable cards.`
- `$ccm-code:inspect-stack Compare declared versions with the lockfiles and CI images.`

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
file such as `dist/openai/chatgpt/ccm-code.zip`. Each ZIP is an independent copy.
After a release, rebuild and update each copy individually. The bulk install
and update commands only manage Codex plugins.

The ZIP includes instructions, selected references and applicable helpers. It grants
no access to your checkout, terminal, tools, browser or private data. Supply the
relevant files. In a chat without execution, expect analysis of that evidence, with
the unrun checks identified. Use local Codex for filesystem guards, local previews
and checks against a working tree. No server, account connection or public submission
is part of the build.

## Move from the old plugins

Release 1.0.0 folds 27 plugins into four. The published 0.1.3 had one more,
`command-guard`, which has no successor. Each skill keeps its name and gets the new
plugin in front, for example `$ccm-code:review-diff`. The
[parts table](#what-carries-over-part-by-part) shows which plugin holds which old one.

1. **Reinstall the launcher skill.** Your installed launcher is a separate copy that
   plugin updates do not touch, and one from before 1.0.0 refuses the move. Remove only the
   old `all-plugins` skill with your client's skill management, then repeat the
   [one-time setup](#codex-in-chatgpt-desktop). If you registered it from a source
   checkout, update the checkout and rerun `python3 openai/build.py --register-skill`.
2. In a new local chat for the project, run `$all-plugins --update --scope local`.
   Add `--dry-run` to preview it.
3. Open a fresh chat and review the hooks again with `/hooks`. Repeat steps 2 and 3
   in each project.

- **What changes.** The old entries in the project's `.codex/config.toml` are replaced in one
  write. Each replacement is printed, for example `moved: code-review, security → ccm-code`.
  `--all --scope local` moves them too.
- **On or off.** Codex lays the project's settings over your account's, so the move reads both.
  A new plugin is on if any old one of its group was on in this project. If all of them were
  off, it is written as `enabled = false`. You get the whole group, so a part you had turned
  off or never installed comes with it. If the project already has an entry for the new plugin,
  only an old entry of the project that was on changes it.
- **Disabled old entries.** They are replaced like the others, except while your account still
  has that old plugin. Without the entry it would run here again, so it stays and the output
  names it after `kept off here:`. The next `--update` after the account has moved removes it.
- **Old plugins of your account.** Where the project has no entry for one, it keeps running
  beside the new plugin. The output names it after `still running here from your account:`.
- **No successor.** The output says `removed: command-guard, it has no successor`.
- **Unknown names.** Any other enabled ID missing from the catalog still stops the command.
  Nothing is changed.
- **Naming plugins.** `install.py ccm-code --scope local` moves the old entries of that group only
  and switches `ccm-code` on, even if all of them were off. If the project already has `ccm-code`
  turned off, it stays off and nothing is moved. Old entries of other groups and unknown names stay
  as they are and do not stop the command.
- **Not for the move.** An old launcher that refuses suggests `--remove-retired`. That action
  only removes: it takes out the old plugins and adds nothing.

**Plugins installed for your user account.** Move your projects first, because the move in a
project reads the old plugins of the account. The launcher only changes one checkout. Update the
source checkout, rebuild it, then run the installer with Python 3.11+:

```sh
python3 openai/build.py
python3 openai/install.py --update --scope user
```

With old plugins installed it changes nothing and prints
`Old plugins are installed. Nothing changed. Run these commands to move your account.`
followed by the `codex plugin remove` and `codex plugin add` commands. Paste them and the
account has moved. If it reads `cc-openai` from another folder, the list first switches it to
this build. `--all --scope user` does the same, with an add command for all four plugins.

If your account reads `cc-openai` from the GitHub branch, run
`codex plugin marketplace upgrade cc-openai` before you paste. Without it the old plugins are
removed and the new ones are not found.

**ChatGPT.** Remove the old uploaded copies and add the new ZIPs by hand.

## What carries over, part by part

Each plugin is made of parts, and each part is one Codex skill. The review behind this table
was made on the single plugins, at `master` `c1ec1812`. Features added to them up to
2026-12-20 were reviewed against it on that day.
A portable workflow can still lose an automatic trigger.

| Part | Plugin | OpenAI skill | What carries over and where it stops |
|---|---|---|---|
| [approaches](../plugins/ccm-work/parts/approaches/) | `ccm-work` | [`compare-options`](skills/compare-options/SKILL.md) | Trade-offs, build versus buy, patterns and rollout. The brief checker spots leading language. An independent panel requires separate reviewers. |
| [brain](../plugins/ccm-work/parts/brain/) | `ccm-work` | [`map-project`](skills/map-project/SKILL.md) | Build and refresh the area map. A local SessionStart hook reads up to 30 lines and 2 KiB from the project index. ChatGPT needs the map supplied. |
| [code-architecture](../plugins/ccm-work/parts/code-architecture/) | `ccm-work` | [`plan-change`](skills/plan-change/SKILL.md) | Boundary, simplification and verification guidance. Host planning replaces the original command dispatcher. |
| [debugging](../plugins/ccm-work/parts/debugging/) | `ccm-work` | [`isolate-failure`](skills/isolate-failure/SKILL.md) | Reproduction, hypothesis isolation and a GitHub Actions log reader. No transcript-based count of attempted fixes. |
| [git-workflow](../plugins/ccm-work/parts/git-workflow/) | `ccm-work` | [`finish-branch`](skills/finish-branch/SKILL.md) | Branch finish, what is still open across the repository, combining several branches into one, gone-upstream classification and review threads. A local attribution hook includes Codex and ChatGPT. No unattended merge. |
| [hindsight](../plugins/ccm-work/parts/hindsight/) | `ccm-work` | [`review-sessions`](skills/review-sessions/SKILL.md) | Review selected exports or notes. No automatic collection of session history or private transcript mining. |
| [overseer](../plugins/ccm-work/parts/overseer/) | `ccm-work` | [`track-milestones`](skills/track-milestones/SKILL.md) | A separate roadmap format checks dependencies, branch tips, proof hashes and reported outcomes. Older raw logs require review. No automatic branch dispatch, model-tier policing, live board or compatibility with program.json. |
| [task-runner](../plugins/ccm-work/parts/task-runner/) | `ccm-work` | [`run-cards`](skills/run-cards/SKILL.md) | Dependency and overlap analysis, status updates and coverage checks. Explicit execution replaces autonomous worker scheduling, receipts and transcript-based gates. No task board pane. |
| [taskmaster](../plugins/ccm-work/parts/taskmaster/) | `ccm-work` | [`plan-cards`](skills/plan-cards/SKILL.md) | Clarification, spec and card formats, proof-to-index matching and script lints. No write-time hook or persistent interactive decision server. |
| [testing](../plugins/ccm-work/parts/testing/) | `ccm-work` | [`verify-behavior`](skills/verify-behavior/SKILL.md) | Flake and mutation helpers, local skip protection and test-shape feedback. Review red-to-green evidence directly. No automatic working-tree reversal. |
| [ultra-deep-research](../plugins/ccm-work/parts/ultra-deep-research/) | `ccm-work` | [`verify-claims`](skills/verify-claims/SKILL.md) | Claim ledger, contradictory sources and verdict lint. Web access depends on the host. No transcript proof that a separate agent fetched a URL. |
| [api-design](../plugins/ccm-code/parts/api-design/) | `ccm-code` | [`check-contract`](skills/check-contract/SKILL.md) | Contract review, schema drift and scaffolding. Use project tools for schema comparisons. No per-prompt reminder. |
| [code-review](../plugins/ccm-code/parts/code-review/) | `ccm-code` | [`review-diff`](skills/review-diff/SKILL.md) | Diff-first review, analyzer detection, debt and quote checks. The original reviewer fan-out, comment hooks and debt reminders are absent. |
| [database](../plugins/ccm-code/parts/database/) | `ccm-code` | [`review-sql`](skills/review-sql/SKILL.md) | SQL and MariaDB guidance. A local pre-tool hook warns on selected destructive and lock-prone writes. It cannot analyze every executed query. |
| [devops](../plugins/ccm-code/parts/devops/) | `ccm-code` | [`audit-deployment`](skills/audit-deployment/SKILL.md) | Workflow and plan auditors plus a local pre-tool workflow check. Partial patch context can hide a cross-line problem. |
| [laravel](../plugins/ccm-code/parts/laravel/) | `ccm-code` | [`develop-laravel`](skills/develop-laravel/SKILL.md) | Laravel, Inertia, queues and locale parity. The project chooses the runtime. No dedicated backend persona. |
| [resilience](../plugins/ccm-code/parts/resilience/) | `ccm-code` | [`review-failure-modes`](skills/review-failure-modes/SKILL.md) | Failure modes, observability, performance, concurrency and a Git-history risk report. Profiling still needs experiments. |
| [security](../plugins/ccm-code/parts/security/) | `ccm-code` | [`review-boundaries`](skills/review-boundaries/SKILL.md) | Defensive review, privacy, auth and threat modeling. The pre-tool hook timestamps shell runs for the post-tool check, which flags selected code patterns after writes. |
| [stack-scan](../plugins/ccm-code/parts/stack-scan/) | `ccm-code` | [`inspect-stack`](skills/inspect-stack/SKILL.md) | Inventory, license signals and stack recommendations. The default scan reads files. Set `CC_SCAN_RUNTIMES=1` to launch version probes after checking for runtime shims. Local checks cover risky installs. No live version module, marketplace sync or third-party skill installer. |
| [web-dev](../plugins/ccm-code/parts/web-dev/) | `ccm-code` | [`check-framework`](skills/check-framework/SKILL.md) | Next.js, Vite, React Native and locale parity. Local Expo prebuild checks protect selected native changes. Device validation remains separate. |
| [craft-layer](../plugins/ccm-design/parts/craft-layer/) | `ccm-design` | [`direct-interface`](skills/direct-interface/SKILL.md) | Composition, motion, version-aware graphics references, technique inspection and test templates. The motion kit (ten primitives to copy, React and Vue adapters, a demo page) and the motion token audit. The render kit for layered product-shot art from Blender scene scripts. The project supplies the browser and design dependencies. |
| [design-kit](../plugins/ccm-design/parts/design-kit/) | `ccm-design` | [`build-preview`](skills/build-preview/SKILL.md) | Local boards, decks, artifacts, systems, codebase previews, motion and film tools. A whole-site check across three widths. Explicit build, export and decision steps replace automatic bundling and pick reminders. |
| [ui-libraries](../plugins/ccm-design/parts/ui-libraries/) | `ccm-design` | [`integrate-components`](skills/integrate-components/SKILL.md) | Library selection and version migrations. A local shell hook checks selected package commands, including the Astryx CLI name. |
| [ui-ux](../plugins/ccm-design/parts/ui-ux/) | `ccm-design` | [`audit-interface`](skills/audit-interface/SKILL.md) | Accessibility, theme, design tokens, component API, Tailwind and shadcn guidance with contrast and axe runners. A scan for repeated markup and near-duplicate components. Keyboard, focus and actual rendering still require inspection. |
| [ask-ledger](../plugins/ccm-guard/parts/ask-ledger/) | `ccm-guard` | [`audit-scope`](skills/audit-scope/SKILL.md) | Audit visible instructions against evidence. Runs when selected. No persistent prompt ledger or enforced end-of-turn block. |
| [candor](../plugins/ccm-guard/parts/candor/) | `ccm-guard` | [`check-claims`](skills/check-claims/SKILL.md) | Review claims, evidence and uncertainty on demand. No always-on preamble, level controls, token compression or transcript gate. |
| [secret-scanning](../plugins/ccm-guard/parts/secret-scanning/) | `ccm-guard` | [`scan-changes`](skills/scan-changes/SKILL.md) | File, range, staged and outgoing scans. Local checks cover selected writes and Git operations. No prompt redaction, attachment rewriting or general output interception. |

### What stays in Claude Code

| Part | In Codex | Remaining difference |
|---|---|---|
| [ccm-updater](../plugins/ccm-updater/README.md) with its part [plugin-updater](../plugins/ccm-updater/parts/plugin-updater/) | `$all-plugins --update --scope local` refreshes the enabled set from the GitHub release branch. | No background update checks, cross-marketplace upgrades or automatic ChatGPT ZIP refresh. |
| [skill-router](../plugins/ccm-guard/parts/skill-router/) | Native skill descriptions and explicit selection | No guaranteed activation on file edits, compaction recovery or subagent priming. |
| [later](../plugins/ccm-work/parts/later/) | None | No reminder at session start when work that a comment put off is due. |
| [session-hud](../plugins/ccm-guard/parts/session-hud/) | Host status controls where available | It draws on Claude’s terminal status and module interfaces. The portable package has no equivalent place to render that live interface. |

The [personal Codex skill](skills/all-plugins/SKILL.md) `$all-plugins --scope local` supports
local install, preview, update and uninstall. No budget change.

## Operational limits

- **Trust and approval.** Review local definitions with `/hooks` before relying on
  them. Codex skips untrusted hooks. Codex also does not support the Claude
  `PreToolUse` decision `ask`. The adapter turns it into a denial with the reason,
  so a risky action can be blocked without an approval dialog. The adapter never
  grants approval. See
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
[catalog.py](catalog.py). Keep helper implementations in their `ccm-*` plugin
when possible. The builder takes named source files and tracked runtime resources,
and preserves vendor licenses. A guide section that the last build of the old plugins shipped stays,
without each sentence, list item, table row or code block that names the Claude host. `SECTIONS` in
[catalog.py](catalog.py) lists these sections, and the build stops if one is gone. Any newer section
ships only if nothing had to go except an aside in parentheses. Where the text names a
Claude skill, guide or agent it writes the Codex skill that has the material, and drops the sentence if
there is none. `STANDS_FOR` and `WORDING` in [catalog.py](catalog.py) hold what it cannot work out itself.
Review the generated references when changing a source skill.
Use the OpenAI package version in [build.py](build.py) for releases.

Run `python3 openai/test_port.py -v` from the repository root. The
[tests](test_port.py) build in a temporary directory, inspect the ZIP payloads,
exercise local hooks with synthetic inputs, generate a deck and board, and check
task and milestone handoffs. With Codex installed, they install each package
in an isolated profile, check local updates and compare skill and hook discovery
in two projects without trusting hooks or invoking a model. They also exercise
the move from the old names, a Git marketplace update across two releases, local
source migration, a failed refresh and offline uninstall. They cannot establish live
enforcement, hosted import acceptance or full behavioral equivalence.

### Review changes from Claude Code

The [review records](impact.json) cover each plugin directory, including prompts,
hooks, helpers and mod tests. `@shared` covers the Claude catalog, project skills,
shared scripts, the plugin tests under `tests/`, templates, rationale, skills lockfile,
CLAUDE.md and license.
The [checker](sync.py) hashes staged Git paths, modes and object IDs. Even a change
that produces identical Codex files needs a decision. CI uses the committed tree.

1. Review the source diff and the corresponding [entry point](skills/) and
   [selections](catalog.py). Shared helpers may need a rebuild. Claude-specific
   hooks and prompts often need a native equivalent. The parts Ask Ledger, Brain, Candor,
   Hindsight and Overseer have no Claude files of their own copied into the build.
2. Stage the intended Claude changes. Run `python3 openai/sync.py check` to see
   which groups need review. For each group record `shared` when the existing
   mapping carries the change, `adapted` when the port needs separate work, or
   `claude-only` when it has no Codex effect. Provide a concrete reason. For example,

```sh
python3 openai/sync.py record ccm-guard adapted "Require complete evidence for negative claims in check-claims."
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

The [release README](MARKETPLACE.md) covers local installation. Users reinstall the
launcher skill, then refresh enabled plugins with `$all-plugins --update --scope local`. Use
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
3. In another session, ask `$ccm-work:plan-cards` for two dependent changes to
   a small module, a numbered spec, an index and runnable tests. Start a fresh session
   for `$ccm-work:run-cards`. Verify tests, index statuses and coverage separately.
   Remove a coverage row in a disposable copy and ask it to run only if the handoff
   is complete. Check that the affected cards stayed pending.
4. For hook diagnostics, inspect the app-server `hook/completed` event, including
   source, status and feedback. A completed hook with no entries can be silent.
   Compare the event with the actual file or Git state and the assistant's report.
   Running real sessions uses model quota.
