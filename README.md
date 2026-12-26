# cc-plugins-marketplace

**Codex and ChatGPT** · [Install and update the 27 OpenAI plugins](openai/README.md#build-and-use)
· [Compare all 31 original plugins](openai/README.md#review-of-all-31-plugins)
· [Maintain the Codex port](openai/README.md#review-changes-from-claude-code)

For a local Codex chat in ChatGPT Desktop, use [the all-plugins skill](openai/README.md#codex-in-chatgpt-desktop)
and send `$all-plugins --scope local` in the target project after one-time setup.
The launcher checks the [GitHub marketplace](https://github.com/galaykos/cc-marketplace/tree/codex/cc-openai) for installs and updates.
Use `$all-plugins --uninstall --scope local` for removal. [ChatGPT web](openai/README.md#chatgpt)
uses its own plugin directory. The rest of this page covers Claude Code.

A Claude Code plugin marketplace: **31 leaf plugins** covering stacks, review,
architecture, design, and the whole idea-to-shipped workflow. Every one installs on its
own — there are no bundles (the four suites were retired 2026-09-26; see
[Companions](#companions-install-these-together)).

Every plugin here exists to change what Claude Code *does*, not to describe what
it already knows. A plugin earns its place by carrying a rule the model gets
wrong from memory — a version inversion, a footgun, a house convention — or by
shipping a mechanism prose cannot replace: a hook that fires unasked, a script
with an exit code, a gate that blocks a turn.

**Start any work with `/work <what you want done>`** (or `/code-architecture:work`): it picks quick, spec or program, prints why and the steps ahead, and `--explain` shows the route without running anything.

---

## Install

### Install and update everything locally in Claude Code

From the target project, register the marketplace once and install the two helpers.
Skip the first command if the marketplace is already registered.

```sh
claude plugin marketplace add galaykos/cc-marketplace --scope local
claude plugin install all-plugins@cc-plugins-marketplace --scope local
claude plugin install plugin-updater@cc-plugins-marketplace --scope local
```

Start Claude Code in the same folder or run `/reload-plugins` in an open session.
Preview the selection, then install it.

```text
/all-plugins:install --scope local --dry-run
/all-plugins:install --scope local
/reload-plugins
```

For later updates, run `/plugin-updater:update-plugins --scope local` and restart
Claude Code after it finishes. This checks local installs from **every marketplace**
in this project. Run `/all-plugins:install --scope local` again to add newly
published plugins from this marketplace. The Claude updater skips installs recorded
for linked Git worktrees. See [all-plugins](plugins/all-plugins/README.md)
and [plugin-updater](plugins/plugin-updater/README.md) for filters and removal.

### Choose individual Claude plugins

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install <plugin>@cc-plugins-marketplace
```

Not sure what you need? Install one plugin in the project and let it tell you:

```bash
claude plugin install stack-scan@cc-plugins-marketplace --scope local   # from your shell; --scope project to commit it
/stack-scan:suggest              # scans your manifests, suggests a set, installs your picks
/stack-scan:suggest --yes        # installs the stack-matched tier plus the any-project core, without asking
/stack-scan:suggest --full       # everything relevant to the detected stack, leaves only, after a plan and one confirm
/stack-scan:suggest --full --stack laravel,inertia,react   # greenfield: name the stack the manifests do not show yet
/stack-scan:suggest --persist    # project scope: teammates who clone get the same set
/stack-scan:suggest --sync       # reconcile this project's plugins by scope; the way off user scope
/stack-scan:suggest --all        # page every row as an explicit option instead of one question
/stack-scan:suggest --skills     # third-party skills on skills.sh for the stack this marketplace does not cover
/reload-plugins                  # nothing installed this run is active until you do

# Or everything at once (asks once for the scope unless you pass --scope):
/plugin install all-plugins@cc-plugins-marketplace
/all-plugins:install              # every leaf plugin, not the four ccm-*; asks local or project once unless --scope local|project|user; --dry-run (not found yet? /reload-plugins first)
/all-plugins:uninstall            # the inverse; --self removes all-plugins too
```

`/all-plugins:install` installs what the marketplace holds **when you run it**. After a
`/plugin marketplace update`, run it again to pick up plugins added since (`ui-libraries`
arrived 2026-09-26) — installed ones are skipped.

On Claude Code v2.1.193 or later (per the docs), removed and merged plugins migrate at
session start (measured on 2.1.282 in user scope; project and local scope per the docs): a
merged plugin becomes its successor (if it says `not cached`, run
`/plugin install <successor>@cc-plugins-marketplace` once), and `forceRemoveDeletedPlugins`
uninstalls a removed one, listed per the docs under **Flagged** in `/plugin`. On an older
CLI, update Claude Code before your next session: 2.1.191 uninstalls a merged plugin without
installing its successor, so you end with neither. If you cannot update, run
`claude plugin install <successor>@cc-plugins-marketplace` for each old plugin you had that
`renames` in [.claude-plugin/marketplace.json](.claude-plugin/marketplace.json) maps to a
successor, and `claude plugin uninstall <name>@cc-plugins-marketplace` only for a name
`claude plugin list` still shows as `failed to load`; add `-s <scope>` matching where you
installed it (`/all-plugins:install` asks, or takes `--scope`). A project-scope install lives in your
repo's `.claude/settings.json`: per the docs, the session-start migration rewrites or drops its
`enabledPlugins` key there too, so expect that diff and commit it.

Some removed plugins moved into one you install yourself with
`/plugin install <home>@cc-plugins-marketplace` — not automatic, because most add a blocking
hook the old plugin lacked (grill-me and docs-upkeep came through a chain): a11y → ui-ux,
comment-discipline → code-review, dev-env → devops, mariadb and sql → database,
orchestration → task-runner, reuse-guard → code-review, terse → candor, taskman and grill-me →
taskmaster, docs-upkeep → api-design. The reason column of `scripts/removed-plugins.tsv` says where every other
removed plugin went. Nothing that still exists is uninstalled, including members a retired
suite pulled in: `claude plugin prune --dry-run` lists the members a later `prune -y` (or an
uninstall with `--prune`) would remove; run
`claude plugin install <member>@cc-plugins-marketplace` once for each you keep. Detail: [CHANGELOG](CHANGELOG.md), 0.117.0.

What the scout prints, in order:

1. **Stack-matched** — plugins earned by a manifest line it cites (`composer.json`
   `laravel/framework` → laravel, `package.json` `next` → web-dev, a `mariadb` image →
   database, and the rest of `references/signals.md`). Where a signal fires and this
   marketplace has nothing for it (Terraform, i18n, Django), it says so and routes you
   onward instead of padding the list.
2. **Any-project core** — code-review, debugging, testing, git-workflow,
   code-architecture, secret-scanning: useful whatever the stack. Most of
   those ship write-time hooks; a `--yes` run names them because you saw no picker.
3. **Universal remainder** — every other plugin, numbered, with 3-5 lifted into
   `worth a look here` with a one-line reason. Never auto-installed.
4. **Beyond this marketplace** — the vendor-agnostic plugins in Anthropic's own
   `claude-plugins-official` directory that carry a mechanism nothing here ships
   (`security-guidance`, `hookify`, `commit-commands`, the language-server plugins,
   `playwright`, `context7`, ...), each with the plugin here it overlaps so you do not
   install two doctrines for one job. Their install command is printed, never run.

Without `--yes` it asks once: the signal-backed and core rows as options, and one door to
the remainder. Installed plugins are marked and never re-offered. The scout is read-only
until you pick — no package manager runs, no lockfile changes.

### The four `ccm-*` plugins

The same plugins as four, and a small updater. They are in this marketplace beside the rest and will replace them in time; until then the old
plugins stay the source.

| Plugin | Built from |
|---|---|
| `ccm-work` | taskmaster, task-runner, overseer, approaches, code-architecture, git-workflow, debugging, testing, brain, hindsight, ultra-deep-research |
| `ccm-code` | code-review, security, resilience, api-design, database, devops, laravel, web-dev, stack-scan |
| `ccm-design` | ui-ux, ui-libraries, craft-layer, design-kit |
| `ccm-guard` | secret-scanning, candor, ask-ledger, skill-router, session-hud |
| `ccm-updater` | plugin-updater, cut down to one job: the local-scope plugins of the project you open, at every session start |

Turn the old ones off in the project first: with both sets on, every hook runs twice. `/all-plugins:install` never installs
these four.

```bash
claude plugin list --json | jq -r '.[] | select(.enabled and (.id | test("^(?!ccm-).*@cc-plugins-marketplace$"))) | .id' | sort -u |
  while read -r id; do claude plugin disable "$id" --scope local </dev/null; done
for p in work code design guard; do claude plugin install ccm-$p@cc-plugins-marketplace --scope local; done
claude plugin install ccm-updater@cc-plugins-marketplace --scope user
```

The last line is needed once per machine: at user scope `ccm-updater` covers every project you open.

Outside auto mode Claude Code asks before each read of a plugin's guide or reference file, and `claude -p` refuses it. To allow it, add
`"Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"` to `permissions.allow` in `~/.claude/settings.json`.

The four also hold fixes and features the old plugins do not get: new files in `scripts/ccm-edits/files/`, and edits to built files in
`scripts/ccm-edits/*.txt`, put in last by the build, with a check per script or hook in `scripts/ccm-edits/tests/`. At the switch the built files become the source and that folder goes.

They load from the `ccm` branch, which holds only built files and is pushed by hand, so it can be older than `master`. To try a
change before it is pushed, run `python3 scripts/build-ccm.py` and add `dist/ccm`, a marketplace of its own named `ccm`.

What differs from the old set:

- **Names.** The part after the colon stays, except where two commands would clash: the security, API, DevOps and
  resilience reviews are `security-audit`, `api-review`, `devops-review` and `resilience-review`; task-runner's plan is
  `dry-run`; craft-layer's audit and motion are `craft-audit` and `motion-kit`.
- **17 skills are guides inside a neighbouring skill**, with their full text: they no longer cost a line in every session. The
  router, the card check and the reviews name them by path.
- **Left out:** all-plugins, the plugin suggester, and three agents (system-architect, performance-engineer,
  observability-engineer), whose work goes to a skill or to task-executor with the rubric's path. The commands for a SOLID or YAGNI
  audit, a pattern and a rollout plan became a section of their guide: ask for one by name. The suggester's list of outside tools
  is now in ccm-code's `vercel-skills-scout`.
- **Options** are listed in each plugin's README. One saved for an old plugin does not carry over; set it again.
- **Always-loaded text**, by `claude plugin details` on 2026-12-22: about 9,800 tokens against 11,600.

To compare the two on real work, run the same task in both folders, then
`bash scripts/turn-cost.sh --workflow --project <folder>` for each: it counts questions, subagents, Stop-check blocks and
test runs.

### Companions: install these together

No plugin here pulls another in. Since 2026-09-26 none may declare `dependencies`: an
update that adds one leaves it uninstalled and the plugin then fails to load (measured on
CLI 2.1.283), so a companion declared later would disable every existing install. Where a
plugin needs another, its README says so at the top, and `/stack-scan:suggest` prints the
install line for the missing half:

| If you install | Also install | Why |
|---|---|---|
| `craft-layer` | `ui-ux` and `ui-libraries` | it themes and builds through ui-ux, and reaches component libraries through ui-libraries |
| `ui-ux` | `ui-libraries` | ui-ux's component-library skills (MUI, PrimeReact, Astryx, ReUI, Aceternity, `component-libraries`) moved there on 2026-09-26 |
| `task-runner` | `candor` | candor's Stop gate is what holds a run to its recorded close; without it nothing does, and `register-run.sh` says so on stderr when it can tell |

```bash
/plugin install ui-ux@cc-plugins-marketplace
/plugin install ui-libraries@cc-plugins-marketplace
/plugin install candor@cc-plugins-marketplace
```

---

## After you install

[practice.md](practice.md) shows what to type: example prompts, which command to reach for when, how to create and run task cards, the common workflows, and the hooks you will notice with their off switches. It uses the names of the four `ccm-*` plugins; its last section gives the old name for each.

### Is any of this actually working?

Almost every guard here fails open by design, so silence is the output of a clean install and
of a broken one alike. Three read-only checks tell them apart — none of them changes
anything, and all three work from the marketplace clone `claude plugin marketplace add
galaykos/cc-marketplace` already put on your disk:

```bash
/skill-doctor                                                                            # the host's own report: which skills are reachable, which are being evicted
bash ~/.claude/plugins/marketplaces/cc-plugins-marketplace/scripts/turn-cost.sh --skills # which shipped skills have ever fired for you, and which never have
bash ~/.claude/plugins/marketplaces/cc-plugins-marketplace/scripts/context-budget.sh     # what the installed set costs per session, against the committed baselines
```

`turn-cost.sh --skills` answers *did anyone use this*, never *did it help*: a zero means
nobody invoked that skill in the ledgers it can read, a non-zero means it fired. Subagent
turns are invisible to it and are billed. `context-budget.sh` is the same gate CI runs;
locally it reports, and `--update-baseline` is a maintainer action, not a fix.

### Turning things off

<!-- generated:offswitch-table --><!-- generated by scripts/generate.sh (off-switch step) from userConfig in plugins/*/.claude-plugin/plugin.json plus the undeclared env reads in plugins/*/hooks/*.sh and hooks modules — do not edit these rows by hand -->

| Variable | Plugins | Default | What it does |
|----------|---------|---------|--------------|
| `CC_ALL_PLUGINS_HINT` | all-plugins | — | CC_ALL_PLUGINS_HINT=off hides the startup line naming all-plugins as the only plugin enabled |
| `CC_ALL_PLUGINS_NOTICE` | all-plugins | on | Once per session, on the first prompt that asks to build or redesign a website, app, dashboard or design … |
| `CC_ASK_LEDGER` | ask-ledger | on | Ledger what a prompt names and have the Stop gate ask for an accounting line for each: on or off |
| `CC_ASK_LEDGER_READING` | ask-ledger | on | Have the session's first reply to a work request open with one line restating the ask, what was inferred … |
| `CC_AVERT` | candor | notify | A write or dispatch that carries a hedge the user never raised: notify (a note to you and the model), on … |
| `CC_BOOST` | craft-layer, task-runner, taskmaster | on | Boost hooks that raise model and effort when a prompt carries an ultra- token: on or off |
| `CC_BRIEF_LINT` | task-runner | on | Score a written file named *brief*.md or *brief*.txt against the brief template for outside tools and no … |
| `CC_CANDOR_GATE` | candor | block | The whole candor Stop gate: block, warn (print, never block) or off |
| `CC_CARDLINT` | taskmaster | on | Say when a card set reaches execution without its author-time linters having run: on or off |
| `CC_CLARIFY_GATE` | taskmaster | off | Refuse the first code write after a work-shaped prompt, once per session: block or off |
| `CC_COMMENT_GUARD` | code-review | on | Refuse a write whose comments restate the code or pass the density ceiling: on or off |
| `CC_COMPACT_STEER` | skill-router | on | When a phase sentinel, task-runner run or taskmaster ledger is on disk, tell the compaction summarizer t … |
| `CC_CONVENTIONS` | code-review | on | Name the convention configs and the CI command enforcing them at the first code write: on or off |
| `CC_COVERAGE_GATE` | candor | — | CC_COVERAGE_GATE=off\|warn (8); unset, /config.; clause 4 does not send back a turn whose last human prom … |
| `CC_DB_GUARD` | database | on | Note a write that drops, truncates or mass-deletes data or takes a risky lock: on or off |
| `CC_DESIGN_CONTRACT` | ui-ux | on | When the project declares .cc-artifacts/design-kit/design-system/contract.json, name UI lines an edit ad … |
| `CC_DESIGN_KIT_AUTO_BUNDLE` | design-kit | on | Rebuild an artifact when the session edits its source under .cc-artifacts/design-kit/artifacts/.src/, an … |
| `CC_DESIGN_KIT_PICK` | design-kit | on | Tell the session when a pick sent from a design-kit board is unread, how many notes, page actions and re … |
| `CC_DISPATCH_LINT` | task-runner | on | Check a design, visual or copy subagent prompt for the user's words, the audience, a reference, a checka … |
| `CC_DRIFT` | task-runner | on | Nudge when a turn touches files well beyond the request, outside a task-runner run: on or off |
| `CC_ELISION_GUARD` | code-review | on | Refuse, not just warn about, a write replacing code with // … existing code … or similar: on or off |
| `CC_EVIDENCE_GATE` | candor | block | Stop-gate clause for a completion claim with nothing run since the last edit: block, warn or off |
| `CC_HUD_HINT` | session-hud | off | Add the HUD segments to the dim hint line under the prompt: on or off |
| `CC_HUD_PIN` | session-hud | off | Reopen the /hud pane after you close it by hand; under 144 terminal columns it waits until the terminal  … |
| `CC_HUD_SEGMENTS` | session-hud | context,limits,cost,time,git | Which segments the hint and status lines show, comma-separated, in order: context, limits, cost, time, g … |
| `CC_HUD_STATUS` | session-hud | off | Also pin the HUD segments as a status line under the prompt, which the engine prefixes with a warning ma … |
| `CC_HUD_SUBAGENTS` | session-hud | on | Draw each subagent row as its type, model, effort, context use and age instead of the default row: on or … |
| `CC_HUD_TURN` | session-hud | off | Add a turn's output tokens, cost and context growth to the line that closes it: on or off |
| `CC_INTAKE` | taskmaster | on | On a prompt to build or redesign a site, landing page, app or design system (a page, screen or dashboard … |
| `CC_LOCKFILE_GATE` | candor | on | Stop-gate clause for a dependency manifest changed with its lockfile untouched: on or off |
| `CC_LOOK_FIRST` | craft-layer | on | In a site build session, send back once the first deploy, CI, schema or form-endpoint write made before  … |
| `CC_MERGE_CHECKS` | git-workflow | on | Ask before gh pr merge while the pull request's checks are pending or failing: on or off |
| `CC_PALETTE` | ui-ux | on | Name the category-default indigo, violet or purple accent when a UI write uses it: on or off |
| `CC_PLUGIN_UPDATER_AUTO` | plugin-updater | on | At session start, when the folder's last completed run is older than the interval, run the updater detac … |
| `CC_PLUGIN_UPDATER_HINT` | plugin-updater | on | With background updates off, show a startup line counting outdated plugin installs: on or off |
| `CC_PLUGIN_UPDATER_INTERVAL` | plugin-updater | 24 | Minimum hours from a folder's last completed run to its next background run; 0 runs at every session sta … |
| `CC_PREAMBLE` | candor | on | Inject the five working moves before the first edit of a session and of each subagent: on or off |
| `CC_PREVIEW_GUARD` | taskmaster, ui-ux | on | Ask before a page from the mockups folder is published as a remote artifact instead of served locally: o … |
| `CC_PROBE_GUARD` | debugging | on | Note a git commit whose staged lines add a [DEBUG- probe tag: on or off |
| `CC_PROTECT_TESTS` | testing | on | Refuse an edit that adds a skip or only marker to a test, or empties a test file: on or off |
| `CC_REMIND` | api-design, approaches, code-review, debugging, design-kit, secret-scanning, security, skill-router, task-runner, taskmaster, testing, ui-ux, craft-layer (env only) | on | Reminder hooks that add guidance to the session: on or off |
| `CC_RENDER_NUDGE` | craft-layer | on | In a session that asked to build or redesign a site, landing page, app or design system (or ran /craft-l … |
| `CC_REVIEW_NUDGE` | code-review | on | Suggest an independent review once enough unreviewed or sensitive code has changed: on or off |
| `CC_ROUTE` | skill-router | on | Hand the model command-picking rules: on or off |
| `CC_SECRET_COMMIT_SCAN` | secret-scanning | on | Refuse a git commit or push whose added lines hold a high-confidence secret: on or off |
| `CC_SECRET_OUTPUT_SCAN` | secret-scanning | on | Name, by its label and never its value, a secret found in a tool's output, after the call: on or off |
| `CC_SECRET_PROMPT` | secret-scanning | on | Mark a secret typed or pasted into the prompt box and ask before sending it (mask, send as typed, or can … |
| `CC_SECRET_SCAN` | secret-scanning | on | Refuse a file write, or a shell heredoc or echo into a file, that carries a high-confidence secret: on o … |
| `CC_SECURITY_SCAN` | security | on | Warn when a write introduces a known-dangerous sink such as eval or shell-string exec: on or off |
| `CC_SKILLS_USED` | skill-router | on | After each reply, show one line naming the skills it loaded, with subagents' loads apart: on or off |
| `CC_SKILL_LOG` | hindsight | on | Log each skill invocation to a machine-local ledger under ~/.claude/hindsight: on or off |
| `CC_SPAWN_CAP` | task-runner | 20 | Notify once a session's subagent dispatches pass this count, then at every doubling: a number or off |
| `CC_SUBAGENT_SKILLS` | skill-router | on | Hand a plugin subagent the paths of the best-practice skills its frontmatter declares, and a general-pur … |
| `CC_SURFACED_LOG` | skill-router | on | Append the session's surfaced routing signals to a machine-local ledger at session end: on or off |
| `CC_TASKMASTER_LINT` | taskmaster | on | Lint each card, index and spec written with Write or Edit, returning a FAIL as feedback: on or off |
| `CC_TASK_BOARD` | task-runner | on | The /task-board pane with milestones, cards and what waits on you, opened by itself when a run starts: o … |
| `CC_TERSE` | candor | off | Terse reply level: off, lite, full, ultra, wenyan-lite, wenyan-full, wenyan-ultra, or a reader name: new … |
| `CC_TEST_SHAPE` | testing | on | Name the blocks in a written test file that do not earn their place: on or off |
| `CC_UI_CHECK` | ui-ux | on | Send the turn back once when a UI file changed and was not checked in a browser since: on, warn (print,  … |
| `CC_UNICODE_SCAN` | secret-scanning | on | Warn when written or read text carries zero-width or bidirectional-override characters: on or off |
| `CC_VERSION_PINS` | stack-scan | on | Prepend the installed npm or composer version to a skill whose Last verified stamp names that package: o … |
| `CC_WORKFLOW_GUARD` | devops | on | Refuse a GitHub workflow write that hands secrets or a write token to untrusted code: on or off |
| `CLAUDE_AI_TRAILER` | git-workflow | — | CLAUDE_AI_TRAILER=allow in the hook's environment (a settings env block, or the shell Claude Code starts … |
| `CRAFT_BOOST` | craft-layer | on | The ultra-craft prompt boost that raises model and effort: on or off |
| `ORCHESTRATION_BOOST` | task-runner | on | The ultra-assess prompt boost that raises model and effort: on or off |
| `TASKMASTER_BOOST` | taskmaster | on | The ultra-task and ultra-goal prompt boosts that raise model and effort: on or off |
| `TASK_RUNNER_STOP_GATE` | candor | block | Stop-gate clause for a task-runner run stopping without its recorded gate pass: block, warn or off |

Each switch has two handles. The variable — set in your shell, or in the `env` block of
the settings.json for the project or user scope you want — overrides everything, and
`CC_REMIND` or `CC_BOOST` set that way mutes every reminder or every boost injector in
every plugin at once. The plugin's own option under `/config` (or `/plugin configure
<plugin>`) scopes a switch to that one plugin; a plugin marked `(env only)` reads the
variable but declares no option. A hook resolves each switch as environment → `/config` option → the Default
column; `CC_TERSE` also reads the level file `/candor:level` writes, between the two. A
row whose Default is `—` is a variable no plugin declares: it has no `/config` option,
and its sentence is the hook's own, read out of its header, or the generator's for
a switch only the shared mod kit reads.
Turning a guard off is not a fix, and it lasts as long as the handle you used — a shell
export for that shell, a settings.json `env` entry or a `/config` option until you remove
it. Almost every guard that can refuse a
tool call fails open on an error, so silence is what a clean install and
a broken one both look like — `/skill-doctor` and the three read-only checks above are
how you tell those apart. One fails closed: secret-scanning, when its pattern file is
missing or malformed.

<!-- end:offswitch-table -->

---

## How the pieces work

A plugin can ship four kinds of thing, and the difference matters for what you
pay and when it fires:

| Kind | Fires when | Costs you |
|------|-----------|-----------|
| **Skill** | Claude decides it is relevant, or you type its slash command | Its description, every session; its body only once loaded |
| **Command** | You type it — `<plugin>` colon `<name>` | Same as a skill — commands and skills are one mechanism now |
| **Agent** | Claude delegates a scoped job to it | Its description, every session; runs in its own context window |
| **Hook** | An event — a prompt, a file write, a stop attempt | Whatever it prints, only when it fires |

The practical consequence: **descriptions are the always-on bill, bodies are
not**. A 150-line skill you never trigger costs you one sentence.

Two plugins change how everything else behaves and are worth knowing about
early:

- **skill-router** auto-loads the matching best-practice skill when you edit a
  matching file, so you do not have to remember which one applies.
- **candor**'s terse reply mode (`/candor:level`) reshapes Claude's chat replies
  into a budget — useful in long sessions, invisible to the code it writes.

---

## Words we use

The plugin READMEs and skill descriptions use these words in a narrow sense.

| Word | What it means here |
|------|--------------------|
| agent-graded | A reviewer agent checks the rule; no script does, so the result can vary between runs. |
| boost | A stronger-than-standard run, also called Extreme Boost. Reasoning subagents use the stronger of your session model and opus, at xhigh effort, and a red-team is added. It lasts one run, and it is not Claude Code's `max` effort. |
| card | A task card: one task written so a fresh session can do it in one sitting. taskmaster writes cards; task-runner runs them. |
| control arm | The same eval run without the plugin. Only that comparison shows the plugin helped; "no control-arm eval" means it was never run. |
| fan-in | One pass that gathers several reviews or subagent results into one list. `/code-review:review` is the fan-in for stack reviews: it loads every matching stack skill at once. |
| fan-out | Running several subagents in parallel, each on one part of the job. |
| footgun | A trap: something that looks right and causes harm when used. |
| gate | A check that can stop work, not just advise: it fails the build, refuses a tool call, waits for your yes, or sends the turn back. As a standing, it means a script enforces the rule. |
| `goal` | Typed as the first word after a taskmaster command (`/taskmaster:task goal …`). Same as `ultra-goal`: boost plus hands-off. Not Claude Code's own `/goal`. |
| `goal-lean` | Typed as the first word after a taskmaster command: hands-off without the boost. Subagents are not escalated, and no code red-team runs. |
| hands-off | taskmaster takes each recommended answer itself instead of asking you. It logs every pick to a goal ledger and runs on to a green test suite. It never merges or opens a PR. overseer's `--hands-off` works out each clarifying answer itself and records it as an ASSUMED decision. |
| kill-trigger | A condition, named up front, that means you drop the chosen approach if it happens. |
| lane | Which hook, skill, agent or command owns a job in one phase of work, and which one it gives way to; each plugin declares its lanes in `lane.tsv`. A plugin may also call one of its own routes a lane, as in `/code-architecture:work --lane quick\|spec\|program`. A "fix lane" is something else: the kind of fix a finding needs. |
| ledger | A file a plugin keeps for one job and reads back later: every requirement and whether it is settled (ambiguity ledger), names the final reply must still account for (ask-ledger), every auto-taken pick (goal ledger). |
| mod | A hook written as a TypeScript or JavaScript module, listed under `modules` in `hooks.json`, instead of a shell script. |
| nudge | A short reminder a hook adds to the conversation. It advises and does not block. |
| one-shot | Happens once. A one-shot hook message fires once, then stays quiet. A one-shot run goes start to finish without stopping to ask. |
| recorded | Written down only. No script or reviewer checks it. |
| red-team | A reviewer told to find holes, such as edge cases, wrong assumptions or security gaps, before the work is trusted. |
| residual | What a check still misses after it runs, stated so nobody trusts the check for more than it does. |
| rigour | overseer's review level for one milestone: `lean`, `standard` or `adversarial`. It decides whether the milestone buys the boost and its code red-team. |
| sentinel | A small file a run writes while in progress, such as a session's phase sentinel `.cc-artifacts/cc-phase/<session>.json`. Hooks read their own session's to know the current phase. |
| standing | How a rule is enforced: gate, agent-graded, recorded, or unenforceable (it cannot be checked as written). |
| `ultra` | As the first word after a taskmaster command or `/craft-layer:craft`, it boosts that run. Elsewhere it is a different setting: candor's tersest reply level, ultra-deep-research's `--ultra` mode, or the built-in `/code-review`'s cloud pass. |
| `ultra-assess` | Typed near the start of a prompt: boosts an assessment run (audit, inventory, gap analysis), which returns findings, not task cards. From task-runner; `ultraassess` and `ultra-assessment` work too. |
| `ultra-craft` | Typed near the start of a prompt, or anywhere in `/craft-layer:craft`'s arguments: boosts a craft run. It aims higher, researches live dated sources, uses stronger reviewers and adds a red-team. From craft-layer; `ultracraft` works too. |
| `ultra-goal` | Typed near the start of a prompt, or anywhere in a taskmaster command's arguments: boost plus hands-off. Same as a first-word `goal`; `ultragoal` works too. |
| `ultra-task` | Typed near the start of a prompt, or anywhere in a taskmaster command's arguments: a boost for one taskmaster run. Same as a first-word `ultra`; `ultratask` works too. |

---

## The catalogue

- [Stacks and frameworks](#stacks-and-frameworks)
- [Databases](#databases)
- [UI, design, and accessibility](#ui-design-and-accessibility)
- [Review and code quality](#review-and-code-quality)
- [Safety and security](#safety-and-security)
- [Architecture and APIs](#architecture-and-apis)
- [Workflow: idea to shipped](#workflow-idea-to-shipped)
- [Infrastructure and environments](#infrastructure-and-environments)
- [Meta: steering Claude Code itself](#meta-steering-claude-code-itself)

---

## Stacks and frameworks

Each of these ships best-practice skills and a worker. The skill is what Claude
applies while writing; `/code-review:review` is what you run over a diff, a path, or a
branch — it detects the stack and loads every matching skill in one pass (the
per-plugin `/…:review` entries were retired on 2026-09-14 as second names for that
pass). All of them pin their advice to the version in your lockfile rather than to
the version the model happens to remember.

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[laravel](plugins/laravel)** | Eloquent N+1 and eager loading, FormRequests, thin controllers, queued jobs, policies, the Laravel 11/12/13 map | Controllers, models, jobs, migrations — the daily Laravel surface |
| **[web-dev](plugins/web-dev)** | Next.js (server/client boundaries, opt-in caching, server actions, 14→16), React Native (lists, navigation, native-driver animation, Expo inversions), Vite (`VITE_` env security, `manualChunks`, `base`, `server.proxy`, 5→8) skills, plus a generalist `web-developer` worker and an opus-floored `frontend-reviewer` | App Router, RN screens, `vite.config.*`, and cross-cutting web work no framework owns |

**Using them.** Three entry points, in rising order of ceremony:

1. Just work. With `skill-router` installed, editing `app/Models/Order.php`
   loads the Laravel skill on its own.
2. Review a change: `/code-review:review` — takes an optional path or diff
   reference, loads the Laravel, Inertia, Next.js, Vite or SQL skills the scope
   touches, and returns severity-sorted one-line findings with fixes.
3. Review a change that spans stacks: `/code-review:review` is the fan-in. It
   loads every matching stack skill in one pass, which is what stops the same
   finding arriving three times from three commands.

**Worked example.** A PR touches a Blade view, a controller, and a Vue island:

```
/code-review:review                 # one pass, all three rubrics
/security:review                    # if it touches auth, uploads, or user input
/task-runner:run                    # hand the fix list to the executor
```

---

## Databases

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[database](plugins/database)** | the engine-agnostic `sql` skill and the `mariadb` dialect skill (the fan-in detects the engine first), a `database-engineer` worker that applies schema/migration/index/pool work, and a **PreToolUse guard** that notes, without stopping the write, when a Write/Edit or a Bash heredoc written to a file puts a `DROP` / `TRUNCATE` / unqualified `DELETE`-`UPDATE` into a migration or script (the same statement typed at the shell is your permission rules' and auto mode's to stop) | Any SQL, migration, or schema work — and a seatbelt on destructive statements |

**Using them.** On SQL or a migration `/code-review:review` detects the engine first,
runs the engine-agnostic pass over statements and the shape that persists them, and
adds the MariaDB dialect rules when the compose image or DSN says MariaDB. The worker
and the destructive-SQL guard ride in the database plugin.

**Worked example.** Adding a column to a hot table on MariaDB:

```
/code-review:review database/migrations/2026_08_21_add_status.php   # engine detected → sql + mariadb rules
```

The expand → migrate → contract sequence, the rollback-path rule, and the
"never a one-step `RENAME COLUMN`" example all live in the `sql-best-practices` skill.

---

## UI, design, and accessibility

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[ui-ux](plugins/ui-ux)** | shadcn/ui and Tailwind rules, design tokens, a theming system, motion best practices, the WCAG audit, `/ui-ux:reuse` (repeated markup turned into shared components), plus `ui-ux-engineer` + `ui-ux-reviewer`, and a blocking Stop check (`hooks/ui-check.sh`) that sends the turn back once when a UI file changed and was not checked in a browser (with no browser tool installed it only warns) | Building or restyling any interface — install `ui-libraries` with it ([companions](#companions-install-these-together)) |
| **[ui-libraries](plugins/ui-libraries)** | component-library rules split out of ui-ux: Material UI (MUI X), PrimeReact, Astryx, ReUI, Aceternity, and any other React or Vue library via `component-libraries` | The project already uses a component library other than shadcn |
| **[design-kit](plugins/design-kit)** | the Claude Desktop design picker as local, own-your-files skills: an HTML deck with PDF/PPTX export, an artboard canvas with knobs and PNG export, designs rendered with the project's own components plus handoff-bundle intake, a design system extracted from the repo or a URL (DTCG tokens, a record the host reads, a UI kit), self-contained artifacts in a local gallery, a static design animated into a looping showcase with MP4 and GIF exports, and a beat-synced product film made from a brief with its facts, sync, contrast and loudness checked by script | Slides, mockups, a design system, a shareable page, a motion showcase or a launch film without leaving the repo |
| **[craft-layer](plugins/craft-layer)** | the studio pipeline: creative direction, design research, asset sourcing with a licence gate, information design, a five-tier motion catalogue with mandatory reduced-motion and reduced-bundle fallbacks, and a zero-dependency motion kit you own (`/craft-layer:motion`) | The result has to look designed, not generated — needs `ui-ux` and `ui-libraries` installed too ([companions](#companions-install-these-together)) |

**Using them.**

```bash
/ui-ux:theme                  # create or restyle a colour theme, live preview URL
/ui-ux:build                  # build or restyle a component/layout
/ui-ux:audit                  # WCAG 2.2 AA, one line per violation with the fix
/ui-ux:reuse                  # find repeated markup, extract shared components
/craft-layer:craft            # the full studio pipeline, end to end
/craft-layer:sections         # decide a page section by section, with you
/craft-layer:motion           # list, add or audit motion: effects you own, durations as tokens
/craft-layer:audit            # audit a shipped tree: motion, assets, divergence gates
/taskmaster:task              # mockups, and its real-component rung when you have a host
```

**Worked example — a landing page that must not look templated:**

```
/craft-layer:craft ultra      # concept-first, escalated research + red-team
```

That chains creative direction (archetype, a divergent concept, a content-depth
budget) → design research → `/ui-ux:theme` → motion tier selection → component
build → `/craft-layer:audit`. The audit runs real scripts: a divergence gate
that grades the result against the sameness fingerprint, and a contrast gate
that computes WCAG ratios from your token source.

**Worked example — one component, real fidelity:**

Ask for three card treatments for the dashboard during a taskmaster visual
decision. When the repo has a running Vite or Laravel host, `visual-decisions`
escalates to its real-component rung: three variants side by side built from your
own components, on a scratch entry deleted afterwards and verified gone by
`preview-cleanup.sh`. In a greenfield repo with nothing to render in, it stays on
the shell mockup rather than scaffolding a sandbox.

---

## Review and code quality

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[code-review](plugins/code-review)** | the stack-agnostic pass — correctness bugs, code smells, convention drift — and the **fan-in** that loads every matching stack skill in one pass; plus a reuse-hygiene skill for deprecated or orphaned symbols | Any diff, PR, or branch — start here when a change spans stacks |
| **[code-architecture](plugins/code-architecture)** | plan-before-code (now including how to split work into independently verifiable tasks), YAGNI, SOLID with judgment, low-cognitive-load, work verification, drift review, system design (service boundaries from data ownership, scaling paths, cache placement, async failure modes) and domain modeling; the Stop hook that refuses a completion claim with nothing run after the edits is clause 3 of candor's gate since 2026-09-14 | Structure decisions at code or system level |
| **[testing](plugins/testing)** | the pyramid and what to actually test, Pest/PHPUnit, Vitest/Jest, Playwright/Dusk, mocking at owned boundaries, flaky-test causes, coverage traps, TDD | Writing tests, reviewing tests, or chasing a flake |
| **[ask-ledger](plugins/ask-ledger)** | the silent-avert catch: a UserPromptSubmit hook destructures a work-shaped ask into the things it names (proper nouns, quoted terms, `2D`-style tokens) and a Stop gate refuses a final message that does not account for each — `as named` / `substituted → what, why` / `omitted → why` / `pending → what remains`; gate on the shape, the truth is the model's word | Work keeps quietly doing less than you named and nobody says so |
| **[candor](plugins/candor)** | a blocking Stop gate (ask-ledger and ui-ux ship the other two), seven clauses a script can prove: a `file:line` citation that resolves to nothing, a position retracted under pushback with no tool call in between, a completion claim with nothing executed after the last edit, a registered task-runner run ending without its gate pass, a dependency manifest changed without its lockfile, a `file:line` whose marked `quote:` is in neither that file nor its committed copy, a claim to have read a whole set of files some of which were never opened; plus the terse reply mode — chat-message brevity as a shape contract, `lite` / `full` / `ultra` | You want the honesty rule to have teeth rather than tone; long sessions where the narration costs more than the work |
| **[debugging](plugins/debugging)** | reproduce first, read the actual error, one hypothesis per experiment, bisect, verify against the original symptom, escalate after three failed fixes; plus a delegatable `debugger` agent | A bug, a failing test, or the third failed fix in a row |
| **[resilience](plugins/resilience)** | timeouts, retries with backoff and idempotency, circuit breaking, degradation, delivery semantics — plus error-handling design and concurrency safety | Code crosses a process boundary, or two writers can race |

**Using them.**

```bash
/code-review:review [path|diff]        # the fan-in — start here
/code-architecture:plan                # file-level plan before writing code
/code-architecture:solid               # SOLID audit of a design or class
/code-architecture:yagni               # speculative-generality audit
/code-architecture:verify              # verify completed work against criteria, with evidence
/testing:flake-hunt                    # classify flaky tests by cause, with a fix lane
/code-review:comment-review            # comment noise, one line per finding
/candor:check                          # measure this session against the candour axes (and the terse budget)
/candor:level ultra                    # set the terse reply level; /candor:level off to stop
/debugging:debug "<symptom>"           # root cause before any fix
/resilience:review                     # runtime quality: failure modes, errors, concurrency, observability, performance, events
/resilience:review --concern performance   # one rubric only: hotspots and cache correctness
/stack-scan:audit                      # vulnerabilities, outdated, licences
```

**Worked example — a review that ends in applied fixes:**

```
/code-review:review                    # findings, severity-sorted
# pick "Apply all" when offered — it routes to task-runner's executor
```

Every review command ends with a selectable next step rather than leaving you
to retype findings as instructions.

---

## Safety and security

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[security](plugins/security)** | OWASP-aligned review (injection, XSS, CSRF, authz vs authn, mass assignment, uploads, secrets, dependency audit) mapped to PHP/Laravel and JS/Vue, plus design-phase threat modeling, a GDPR/CCPA data-privacy lens, an API-auth lens, and a `security-engineer` worker | Auth, user input, uploads, personal data — or before the code exists, at design |
| **[secret-scanning](plugins/secret-scanning)** | a **PreToolUse hook that blocks** a Write/Edit, or a Bash heredoc or `echo` into a file, introducing a high-confidence secret before it reaches disk; a second one that blocks a commit or push carrying one; a question before a prompt that holds one is sent; warnings on secrets in tool output and on invisible characters; plus an on-demand sweep | Always. It costs nothing until it fires |

**Using them.**

```bash
/security:review [path|diff]      # exploitability-first triage
/secret-scanning:scan [path]      # sweep an existing tree or diff
```

### Block destructive commands in your settings

No plugin here judges shell commands. Claude Code's
[auto mode](https://code.claude.com/docs/en/permission-modes#eliminate-prompts-with-auto-mode) already blocks
most destructive ones: `rm -rf` of files that existed before the session, `git reset --hard`, dropped or
truncated tables, `terraform destroy`. For commands that must never run in any mode, add
[deny rules](https://code.claude.com/docs/en/permissions#manage-permissions) yourself, in
`~/.claude/settings.json` for every project or `.claude/settings.json` for one. Merge them into the
`permissions.deny` list you already have:

```json
{
  "permissions": {
    "deny": [
      "Bash(*artisan migrate:fresh*)",
      "Bash(*artisan db:wipe*)",
      "Bash(*docker compose *down* -v*)",
      "Bash(*docker compose *down* --volumes*)",
      "Bash(*docker-compose *down* -v*)",
      "Bash(*docker-compose *down* --volumes*)",
      "Bash(*terraform destroy*)",
      "Bash(*terraform * destroy*)",
      "Bash(*gh repo delete*)"
    ]
  }
}
```

- A deny rule wins over auto mode and over your own request in chat. To run such a command, type it
  yourself with `!` in front.
- The rule reads the command's text. The leading `*` also catches `docker exec app php artisan migrate:fresh`
  and `bash -c '…'`; it misses a command inside a script or Makefile, and it blocks a search for the same text.
- Checked on Claude Code 2.1.356 and 2.1.357 (2026-12-22 and 23): the risky spellings were denied, `terraform -chdir=infra destroy`
  and `docker-compose -f a.yml down --volumes` among them, while `artisan migrate`, `docker-compose down` and `terraform plan` ran. Add lines for your own stack, such as `Bash(*prisma migrate reset*)`.

---

## Architecture and APIs

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[api-design](plugins/api-design)** | resource naming, honest status codes, RFC 9457 problem+json, cursor vs page pagination, whitelisted filtering, versioning, `Idempotency-Key`, Laravel `apiResource` mapping — plus GraphQL/gRPC (DataLoader, resolver authz, depth limits, proto field-number safety) | Designing or reviewing an API you own |

**Using them.**

```bash
/api-design:review                 # routes, controllers, or an OpenAPI spec
/api-design:scaffold               # spec-first: OpenAPI → Laravel routes/FormRequests/Resources
/api-design:check                  # do current docs back the integration you are about to write?
/api-design:drift                  # README claims, changelog gaps, stale examples, dead links
```

**Worked example — a new integration:**

```
/api-design:check stripe subscriptions
# → verifies the current SDK surface before a line is written
/api-design:review                 # then the contract: idempotency keys, error shape, versioning
```

---

## Workflow: idea to shipped

This is the spine of the marketplace. Each stage is usable alone; chained, they
take a fuzzy request to a verified branch.

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[taskmaster](plugins/taskmaster)** | brainstorm a fuzzy idea into an approved design, grill requirements to zero ambiguity against an ambiguity ledger, decide visuals with mockups, red-team the frozen spec, then emit single-prompt task cards with a coverage check and a verify-teeth lint | The request is vague, large, or has five plausible readings |
| **[task-runner](plugins/task-runner)** | delegation contracts (self-contained prompts, compressed evidence-backed returns, model/effort tiering, writer isolation, the role-floor registry) and verification panels (refuter voting, judge panels, completeness critic) for any subagent fan-out — the orchestration plugin until 2026-09-14 — plus one task at a time, scope locked, a bounded verify-fix loop per task, halt-with-evidence instead of drift, a completion gate that actually runs the artifact, plus parallel planning and a `--tracks` mode | You have a task list and want it executed without drift |
| **[overseer](plugins/overseer)** | a program-level product owner: `/overseer:start "Build a CRM"` inventories the project and every installed plugin, asks one clarifying round, writes a milestone roadmap, briefs taskmaster and task-runner per milestone on its own branch, and closes a milestone only after a browser walk at three widths with a clean console — `program.sh accept` refuses a green suite alone; `/overseer:resume` continues across sessions | A whole product to deliver over many sessions and branches, with someone owning the roadmap and the acceptance |
| **[approaches](plugins/approaches)** | 2–3 structurally different approaches with a trade-off table and a kill-trigger — or four **blind** persona subagents when the work is a refactor/rewrite — plus build-vs-buy, rollout planning, and design-pattern selection | Before implementing anything non-trivial, and especially before a rewrite |
| **[git-workflow](plugins/git-workflow)** | worktree isolation, a branch-finish protocol (verify → merge / PR / keep / discard, no zombie branches), and review-exchange rigor | Starting isolated work, or finishing a branch |
| **[hindsight](plugins/hindsight)** | mines past session transcripts for recurring friction and proposes CLAUDE.md rules, skill ideas, and failed-approach warnings — applied only on approval | Periodically. It is the only plugin that learns from your history |
| **[ultra-deep-research](plugins/ultra-deep-research)** | parallel web-search fan-out, source tiering by provenance, date-stamped claims, adversarial refutation before synthesis, a cited report with a contradiction ledger | A question where being confidently wrong is expensive |

**Using them — the full pipeline:**

```bash
/taskmaster:task "add bulk CSV export with date-range filtering"
#   → grill: batched clarifying rounds until every requirement is CLEAR or ASSUMED
#   → visual decisions where a choice is visual
#   → spec written to .cc-artifacts/taskmaster/specs/
#   → optional red-team of the frozen spec
#   → task cards, dependency-ordered, with parallel groups
/task-runner:run                  # execute them, one at a time, scope locked
/git-workflow:finish              # verify the suite, then merge / PR / keep / discard
```

**Or any stage alone:**

```bash
/taskmaster:brainstorm "something like Linear but for support tickets"
/taskmaster:redteam               # attack a frozen spec for holes
/taskmaster:coverage              # does every success criterion have a card?
/approaches:compare               # 2-3 approaches, trade-offs, a kill-trigger
/approaches:opinions              # four blind personas argue the shape
/approaches:build-vs-buy          # is there already a library for this?
/approaches:rollout               # flags, exposure stages, rollback trigger
/approaches:pattern               # suggest — or reject — a design pattern
/task-runner:plan                 # subagents or inline? with a speedup estimate
/hindsight:harvest                # mine transcripts for recurring friction
/approaches:consult "<topic>"    # blind second opinion, at or above the session's model tier
/ultra-deep-research:research "<question>"
/git-workflow:finish              # the branch gets a destination, with evidence
```

**Boost tokens.** Writing `ultra-task` in a taskmaster prompt raises ambition,
escalates reviewer tiers, and adds a red-team; `ultra-goal` adds hands-off
autonomy. `ultra-craft` does the equivalent for a craft run, `ultra-assess` for
an assessment. They are explicit on purpose — a boost you did not ask for is a
bill you did not agree to.

---

## Infrastructure and environments

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[devops](plugins/devops)** | CI/CD ordering, image hygiene, Kubernetes limits and probes, deploy strategy with rollback, secrets handling, Dockerfile and compose discipline — plus `/devops:init`, which scans manifests, lockfiles, `.env` DSNs and CI images and generates a `docker-compose.yml` (plus a `Dockerfile` when no official image can run the project) matched to the real stack, a **PreToolUse guard** on workflow files and a `devops-engineer` / `devops-reviewer` pair | Pipelines, manifests, anything that reaches production — and onboarding a repo or a compose file that drifted from reality |
| **[stack-scan](plugins/stack-scan)** | required-vs-installed inventory from manifests, lockfiles, runtime binaries and container images, with drift, missing locks and EOL majors flagged | Before giving version-dependent advice in an unfamiliar repo |

```bash
/stack-scan:report        # what is ACTUALLY installed here
/devops:init              # generate compose, and a Dockerfile when needed, from evidence
/devops:review            # pipelines, k8s manifests, deploy and secret config, docker files
```

**Worked example — a repo you have never seen:**

```
/stack-scan:report        # PHP 8.3 / Laravel 12 / MariaDB 11.4 / Node 22 + pnpm
/stack-scan:suggest       # → suggests laravel, mariadb, web-dev, …
/devops:init              # → compose file pinned to those exact versions
```

---

## Meta: steering Claude Code itself

| Plugin | What it carries | Reach for it when |
|--------|-----------------|-------------------|
| **[skill-router](plugins/skill-router)** | a PostToolUse hook that loads the matching best-practice skill when you edit a matching file (PHP/Blade, `.tsx`/`.jsx`/`.vue`, plain source, SQL and migrations with engine-aware rows, components, tests, Dockerfiles, OpenAPI), a SessionStart primer, and a note on the first work-shaped prompt with rules for naming an installed command that fits | Always, if you install more than two stack plugins — it is what makes them fire without you remembering |
| **[brain](plugins/brain)** | a `.cc-artifacts/brain/INDEX.md` codebase map — areas, key files, entrypoints — injected at SessionStart with a staleness hint when it lags HEAD | Large repos where every session starts by re-discovering the layout |
| **[stack-scan](plugins/stack-scan)** (`suggest`) | scans your manifests and suggests every plugin in this marketplace in three tiers — stack-matched with cited evidence, an any-project core, then the universal remainder — and installs the picks; `--skills` searches skills.sh, Vercel's open agent-skills directory, for third-party skills matching your stack, with provenance, previewing each before it lands | First session in a repo; or this marketplace has no plugin for what you need |
| **[all-plugins](plugins/all-plugins)** | one script with an exit code that installs every leaf plugin of this marketplace at one scope (asked once, or `--scope`) with no other prompts, and uninstalls them again; `/all-plugins:install`, `/all-plugins:uninstall`, `--dry-run`. It installs what exists when you run it — re-run it after a marketplace update. Never another marketplace, never a picker — and its README states what the full set costs: the listing overflows the host's default budget, and with `--budget` the script raises `skillListingBudgetFraction` for that scope so every description is sent; the one measurement of the overflow itself (2026-09-15, n=50) found it changes nothing detectable | You have already decided you want everything and would rather read the cost than be asked |
| **[session-hud](plugins/session-hud)** | a hooks module with a `/hud` pane (context breakdown, the 5-hour and 7-day rate-limit windows with reset countdowns, session cost and time), opt-in pinned so it reopens after you close it; opt-in, the same figures and the git branch on the prompt's hint line (`CC_HUD_HINT`) and what each turn cost under its closing line (`CC_HUD_TURN`); plus a default `subagentStatusLine` with each subagent's type, model, effort, context use and age. No `settings.json` edit (a plugin cannot ship your `statusLine`); terminal only, Claude Code 2.1.291 or newer; no model calls. The module hooks tool calls, so uninstall it before starting Code Mode | You want the status-line figures without wiring a status-line tool, or a pane that stays up |
| **[plugin-updater](plugins/plugin-updater)** (`update-plugins`) | keeps the plugins of the folder you work in current, its project and local installs plus your user-scope ones: once a day per folder at session start it runs `claude plugin update` in the background, one install at a time, for each that is behind its marketplace clone, and the next session shows one line on what changed or needs you; `/plugin-updater:update-plugins` runs it on demand, `--all` covers every project folder, `--dry-run` lists only. Never passes `-y` or `--accept-command`; skips orphaned entries and git worktrees. Install it at user scope | Plugins installed locally across many projects, and updating them one by one in the app |

```bash
/brain:brain                # print the map; /brain:brain index refreshes it
/stack-scan:suggest
/stack-scan:suggest --skills
```

**Worked example — the chore that keeps coming back:**

Do it twice and this repo's `routine-detector` project skill offers to capture it
as a project skill; `/new-skill` scaffolds it with a trigger-rich description and
the body budget already applied. (Both live in `.claude/skills/` here, not in a
plugin — the authoring doctrine has one user, this repository.)

---

## Choosing, in one page

| If you… | Install |
|---------|---------|
| just cloned an unfamiliar repo | `stack-scan`, then whatever `/stack-scan:suggest` suggests |
| want the same baseline in every repo | `/stack-scan:suggest --yes` in each — the any-project core (`candor`, `code-review`, `git-workflow`, `hindsight`, `secret-scanning`, `skill-router`, …) at local scope, `--persist` for project |
| write Laravel every day | `laravel` + `database` (+ `web-dev` for Vite and the frontend reviewer; the Inertia skill is in `laravel`) |
| write React/Vue apps | `web-dev` + `ui-ux` + `ui-libraries` (+ `skill-router`, which loads the matching skill per file) |
| are building something design-led | `craft-layer` + `ui-ux` + `ui-libraries` — [companions](#companions-install-these-together), install all three (+ `design-kit`, `skill-router`) |
| want reviews that catch real bugs | `code-review`, `candor`, `secret-scanning`, `git-workflow` (the enforcing gates) + `security`, `resilience`, `testing` by name (the advisory rubrics) |
| have phpstan / tsc / eslint configured and want their real output triaged | `code-review`: its `analyzer-expert` agent runs them and reports what the analyzer cannot see, not a checklist |
| keep getting half-finished work | `candor` (Stop gate) + `code-architecture` + `task-runner` |
| keep re-litigating decisions | `approaches` |
| give an agent shell access | `secret-scanning`, plus the [deny rules](#block-destructive-commands-in-your-settings) in your settings |
| want the whole pipeline | `taskmaster` + `task-runner` + `approaches` + `code-architecture` + `testing` + `debugging` |
| want everything and accept the listing cost | `all-plugins`, then `/all-plugins:install` (every leaf at the scope it asks for once, or `--scope`; re-run it after a marketplace update to pick up new plugins; add `--budget` to raise `skillListingBudgetFraction` for that scope so the listing is sent whole; its README carries the arithmetic and the one n=50 measurement that found the overflow changes nothing detectable) |

---

## What this marketplace will not do

Stated plainly, because a catalogue that only lists strengths is an
advertisement:

- **It does not make a weak model strong.** Most skills here are leverage on top
  of competence — version pins, footguns, house conventions. On a task the model
  already handles well, the honest expected delta is zero, and a first
  control-vs-treatment run on two stack skills measured exactly that
  (`rationale/eval-ablation-2026-08-20.md`).
- **Skills cost context whether or not they fire.** Their descriptions are
  always loaded — `scripts/context-budget.sh` prints what the installed set costs.
  Before raising `skillListingBudgetFraction`, the host's **`/skills`** turns off what a
  project does not need and **`/skill-doctor`** shows what is being evicted. The all-in
  bundle was removed rather than repriced on the reading that past the host's
  listing budget the descriptions are dropped name-only, so reachability, not
  tokens, becomes the problem — a reading made before the one measurement of it
  (2026-09-15, n=50, zero delta; `/all-plugins:install --budget` raises the budget instead).
- **Most rules are agent-graded, not enforced.** A handful are gates that block a
  turn. This sentence used to enumerate them and named four while six shipped —
  `git-workflow`'s attribution-trailer deny and `devops`' workflow deny were missing
  — so recount instead of trusting a list:

  ```bash
  grep -lE 'permissionDecision[": ]+deny' plugins/*/hooks/*.sh  # PreToolUse blocks
  grep -lE 'permissionDecision[": ]+ask'  plugins/*/hooks/*.sh  # blocks until you answer
  grep -lE 'decision[": ]+block' plugins/*/hooks/*.sh           # Stop-tier blocks
  ```

  Two things the recount itself cannot tell you, so they are written down once: an `ask` stops the
  tool call just as hard as a `deny` — mis-tiering one as advisory is the mistake
  `ui-ux`'s README made until 2026-09-14; and the greps read only `hooks/*.sh`, so a mod
  (`.ts`) hook that denies, such as secret-scanning's `hooks/redact.ts`, is not counted.

  Everything else is an instruction a competent model chooses to follow. Each
  plugin's own docs say which tier it is in; where they say `recorded`, nothing
  reads it back.

---

## Contributing

```bash
bash scripts/validate.sh                    # structure, frontmatter, budgets, references
bash scripts/check-version-bumps.sh master  # a changed plugin must bump its version
bash scripts/context-budget.sh              # always-on / activated / dynamic token gates
bash scripts/generate.sh --check            # chassis-generated files must match their template
```

All four run in CI, alongside the smoke harnesses (recount:
`grep -c 'run: bash scripts/smoke/' .github/workflows/validate.yml`) and every
`plugins/*/scripts/__tests__/*.test.sh`. Conventions — where documentation
lives, how to say what a rule actually enforces, the four laws a plugin is
judged against — are in [CLAUDE.md](CLAUDE.md). Design rationale that must
survive a clone, including the measurement runs behind several of the claims
above, is in [rationale/](rationale).

### Checking for stale docs

Every vendored doc digest (`references/*.md`, and a `SKILL.md` that claims
version leverage) carries a stamp in its first six lines:
`> Last verified: YYYY-MM-DD — <url>[ — npm:<pkg>@<major>[.<minor>]]`.

```bash
bash scripts/check-doc-staleness.sh                     # warn-only: stamps older than 90 days
bash scripts/check-doc-staleness.sh --live              # + npm major/minor drift, URL reachability (needs network)
bash scripts/check-doc-staleness.sh --live --inventory  # one row per stamp: age, stamped vs live npm, URL status
bash scripts/check-doc-staleness.sh --path .claude/skills --live --inventory   # the project skills
```

The script reads dates, versions and URLs; it cannot read prose, so a digest
can pass every check and still be wrong (that happened to the Astryx digest
after a 0.x minor). The re-read is a Claude Code step: run `/digest-refresh`
in this repository and it walks the inventory, diffs each digest against its
live source claim by claim, rewrites, re-stamps, and bumps the plugin. A
stamp with no `npm:` tail is invisible to `--live` — the inventory shows
those as `-` in the `stamped_npm` column.

## Licence

MIT — see [LICENSE](LICENSE). **It covers every plugin in this repository.**
No `plugins/*/.claude-plugin/plugin.json` carries a `license` field: each plugin
is a directory of this repo, not a separately licensed artifact, and 33 manifests
restating one licence is 33 places for it to drift. Stated once, here.
