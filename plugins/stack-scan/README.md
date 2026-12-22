# stack-scan

Know what is actually installed, keep it healthy, and find what to add. One manifest
pass feeds three commands. `/stack-scan:report` inventories the stack from
composer/npm/yarn/pnpm/bun manifests and lockfiles, runtime pins, and docker/CI images.
It prints a required-vs-installed table with drift, missing-lock, and EOL flags.
`/stack-scan:audit` runs the dependency hygiene pass from the same manifests:
vulnerabilities, outdated packages, and licences against the project's distribution
mode. It also checks images: `FROM` and compose/k8s `image:` tags go through `trivy`
when installed, or an EOL tag check otherwise. So an infra-only repo is audited rather
than turned away. `/stack-scan:suggest` reads the manifests once more. It suggests
**every** cc-plugins-marketplace plugin in three tiers, then installs your picks. Tier 1
is stack-matched, citing the evidence file and key. Tier 2 is the curated any-project
core; tier 3 is the universal remainder. `--skills` turns the same detection outward.
It searches [skills.sh](https://www.skills.sh), Vercel Labs' open agent-skills
directory, for third-party skills the marketplace does not cover.

Doctrine: constraint is a wish, lock is a fact — lock beats manifest, runtime beats
lock, and every version claim cites its source. Suggestions cite evidence the same way:
every stack-matched row names the manifest line that earned it, and nothing installs
without your pick unless you passed `--yes`. Only you start `/stack-scan:suggest`: it sets
`disable-model-invocation: true`, so the model cannot run it from its description. Asked
which plugins fit, the model uses the `plugin-scout` skill, which asks before any install.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install stack-scan@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `/stack-scan:report` | Produce the required-vs-installed table plus red flags (multiple lockfiles, drift, EOL majors, docker-vs-local divergence) |
| `/stack-scan:audit` | Audit composer/npm dependencies — vulnerabilities, outdated packages, and dependency licences against the project's distribution mode, severity-sorted with a fix lane per finding, plus container base-image tags (`trivy` when on PATH, otherwise an EOL check stated as a tag check, never a CVE scan); report-only, ends by offering the patch-lane fixes as a choice. Dockerfile and compose judgment beyond the tag is `/devops:review` |
| `/stack-scan:suggest [path] [--yes] [--all] [--full] [--stack a,b,c] [--persist \| --global]` | Detect the stack, print the numbered three-tier inventory covering every marketplace plugin, then offer the plugins you pick — one question set for the signal-backed and core rows plus a door into the remainder (`--all` pages every row explicitly), or auto-install tier-1 + core picks (`--yes`), or install the whole stack-relevant set after one plan confirm (`--full`, with `--stack a,b,c` for a stack the manifests do not show yet), at project scope (`--persist`) or machine-wide user scope (`--global`) |
| `/stack-scan:suggest --sync [--persist] [--yes]` | Reconcile this project's enabled set, scope by scope, with tier 1 + the core: install what is missing at local scope (`--persist`: project), offer to remove extras and redundant local copies, leave user scope alone and print the one command that empties it once every project is synced |
| `/stack-scan:suggest --skills [query]` | Search skills.sh for third-party skills matching the detected stack (or the query) — one provenance table (source repo, installs, evidence, overlap with installed plugins), a picker, a preview of each pick's SKILL.md, then `npx skills add` per confirmed pick. Explicit picks only; no auto-install flag exists in this mode |

```bash
/stack-scan:report
/stack-scan:audit                         # audits composer.json, package.json and container base-image tags
/stack-scan:suggest                       # scans your manifests, suggests a set, installs your picks
/stack-scan:suggest --yes                 # stack-matched tier plus the any-project core, without asking
/stack-scan:suggest --full                # everything relevant to the detected stack, leaves only, after a plan and one confirm
/stack-scan:suggest --full --stack laravel,inertia,react   # greenfield: name the stack the manifests do not show yet
/stack-scan:suggest --persist             # project scope: teammates who clone get the same set
/stack-scan:suggest --sync                # install what this project lacks here, offer removing what it does not need
/stack-scan:suggest --skills              # third-party skills on skills.sh for the detected stack
/stack-scan:suggest --skills terraform    # skip detection, search this instead
```

Run the report once per session in an unfamiliar repo. The inventory feeds the
version-aware review plugins (laravel, database, web-dev), taskmaster's
context-scout, devops's compose generator, and the suggest command's own detection
(as version truth, never as a replacement for the manifest signal table).

## Skills

| Skill | Reach for it when |
|---|---|
| `installed-versions` | Before version-dependent advice: what the lockfile, runtime binary, and container image actually say |
| `package-hygiene` | Managing dependencies already in the project — semver constraint strategy, lockfile discipline, security-audit triage, licence checks, patch/minor/major upgrade lanes. Whether to add one is approaches' build-vs-buy |
| `plugin-scout` | "Which plugins should I install", a repo without plugins, right after cloning — the three-tier marketplace suggestion behind `/stack-scan:suggest`; flag semantics in `skills/plugin-scout/references/flags.md`, the picker contract in `references/picker.md`, the tier-3 relevance pass in `references/relevance.md` |
| `vercel-skills-scout` | "Search skills.sh", "is there a community skill for X", or the marketplace has no plugin for the stack — the `--skills` mode; API shape, URL formats and the preview fallback order in `skills/vercel-skills-scout/references/mechanics.md` |

## Suggesting plugins: the three tiers

In a Laravel + Inertia repo `/stack-scan:suggest` suggests laravel (tier 1, with its
composer.json evidence), then the any-project core — code-review, debugging, testing,
git-workflow, and the rest of `skills/plugin-scout/references/any-core.md` — then
lists the remaining catalog as numbered rows you can take by number, name or range,
minus whatever is already installed. Where this marketplace has no plugin for your
stack (Terraform, i18n, Django), the scout says so and routes you to `--skills`
instead of padding the list. One Terraform slice is covered and the scout still
routes the rest: **devops** ships `scripts/plan-audit.sh`, a `terraform show -json`
plan reader that exits 2 when a plan destroys a stateful resource. That is a
mechanism, not a terraform rubric. For terraform skills the scout prints HashiCorp's own,
with the `--skills` search as fallback.

Tier 3 is defined by subtraction, so a relevance pass lifts a handful of remainder
plugins that actually fit, each with a one-line **reason** rather than evidence. It
adds no questions, never auto-installs, and says "nothing stands out" rather than
padding.

**Everything for a stack.** `--full` installs every marketplace leaf that is any-stack
or matches the detected stack and skips what is bound to a stack the repo does not
have. The stack→plugin table is
`skills/plugin-scout/references/stack-relevance.md`. Nothing installs until you
confirm: the flag prints a plan first — the install list, what is already installed,
every exclusion with its reason and the `--stack` token that would include it, the
hook-bearing plugins by event, any MCP server the set adds, and the listing cost.
`--full --yes` skips the confirm.

**The listing cap.** Claude Code budgets the skill listing it sends the model at
`contextWindowTokens x bytesPerToken x skillListingBudgetFraction` (default fraction
0.01): **30,000 chars** on a 1M window, the default for current models, and 6,000 on a 200k one. A full stack
set costs on the order of 35,000 chars over its skill and command entries, so the host
silently reduces entries to name-only — no error, no log. What that does NOT do is stop a
skill firing: removing a description outright measured 47/50 vs 47/50
(`rationale/2026-09-15-listing-eviction-probe.md`, one model, n=50 per arm). Firing dropped
only where eight adjacent skills contested one territory, so the cost of a big install is
OVERLAP, not bytes. The plan still prints the set's cost against both caps and the smallest
fraction that fits, e.g. `{ "skillListingBudgetFraction": 0.06 }`; it never writes it and
never trims the set. Standing of the figures: **recorded** — recompute with
`bash scripts/context-budget.sh` in the marketplace repo before trusting them.

**Picking, and why it is one call.** Offering every eligible row as an explicit checkbox
costs one blocking AskUserQuestion call per 15 rows in every repo, so the default offers the rows a signal
or the core list earned and puts the remainder behind one door — every row still prints
in the numbered inventory and stays pickable by number, name or range, or through the
unbounded `scripts/pick.sh` TTY picker. `--all` restores exhaustive paging.

**After installing.** Nothing installed during a run is active in that session until
you run `/reload-plugins` (or restart Claude Code); the summary says so and names the
hooks a `--yes` run installed that can stop work (`secret-scanning`, `command-guard`,
`candor`'s Stop gate).

**Per project, not per machine.** `--sync` is the mode for a machine that installed
everything at user scope. User scope enables a plugin in every repo, so the picker
marks it installed everywhere and offers nothing. `--sync` reads the three settings
files separately, through `scripts/sync-plan.sh`, and installs this project's set at
local or project scope. Use project scope for a repo worked in git worktrees: local
scope is recorded per path, so a worktree starts bare. It never touches user scope.
Its last line is the one command that empties user scope, to run once every project
you use is synced. A project with no plugin from this marketplace bootstraps from the
shell with `claude plugin install stack-scan@cc-plugins-marketplace --scope local`, then
`/stack-scan:suggest --sync --yes`. Contract and row classes:
`skills/plugin-scout/references/sync.md`. Standing: **gate** for the scope
classification (`scripts/__tests__/sync-plan.test.sh`), **recorded** for the
detection that feeds it and for asking before any change.

**Beyond this marketplace.** The inventory closes with one block of plugins from
Anthropic's own `claude-plugins-official` directory — only the vendor-agnostic ones that
carry a mechanism nothing here ships — each with the plugin here it overlaps and its
install command printed rather than run. Table, exclusions and recount command:
`skills/plugin-scout/references/official-complements.md`. Three outside tools follow when
the work calls for them — rtk (shell-output filter; its engine is BUSL-1.1, not open
source), NVIDIA's SkillSpector (a skill scanner) and designlang (a live site's design
tokens) — each with its licence as read on 2026-10-29, printed, never installed:
`skills/plugin-scout/references/outside-tools.md`.

## Suggesting third-party skills: the trust model

skills.sh ranks by install count. Popularity is not review: a skill is arbitrary
instruction text injected into future sessions, and this plugin vouches for none of it.
Consequences, all deliberate:

- **No auto-install in `--skills` mode.** `--yes` exists in plugin mode because its
  tier-1 picks are curated in-marketplace; passing it beside `--skills` aborts. Headless
  runs print commands, never execute them.
- **Provenance on every row** — source repo, installs, URL — so you judge the source,
  not the rank.
- **Preview before install** — the picked skill's SKILL.md is fetched and shown before
  `npx -y skills add` runs, project-level, never `--global`, `--skill '*'` or `--all`. Two commands, not one:
  `--skill` takes the display name `npx -y skills add <owner>/<repo> -l` prints, and the
  skills.sh `skillId` exits 0 without installing, so every install is confirmed with
  `npx -y skills ls`.
- **SkillSpector before install, when you have it** — with NVIDIA's `skillspector` on
  PATH, `scripts/skill-vet.sh` scans each pick statically, and a `CAUTION` or
  `DO_NOT_INSTALL` verdict, or a scan that could not run, asks again; without it, one line
  offers it and the install goes on. Gate: `scripts/__tests__/skill-vet.test.sh`, with a
  stub scanner.
- Suggests and installs skills.sh skills only; auditing, updating and removal are `npx
  skills update` / `remove`. Never touches `.claude/settings.json`; skills.sh tracks its
  installs in `skills-lock.json`. The search API is unofficial; on failure the mode stops
  and points at browsing the site rather than scraping it.

Standing, per this marketplace's has-teeth convention: all of the above but the
SkillSpector script and the install guard below is recorded — no script gates it. Gated by name only: catalog freshness
(`generate.sh --check`, which renders `skills/plugin-scout/references/catalog.md`),
plugin names in the suggestion tables (`pc_scout_names`). The shipped scripts are
the exception — real harnesses, run on every PR: `scripts/__tests__/pick.test.sh` (the
picker's parser), `scan.test.sh` (the report's mechanical pass),
`licence-scan.test.sh` (the licence lane, including its exit-3 unresolvable path) and
`skill-vet.test.sh` (the SkillSpector step: absent, verdict, not scanned, symlinks, layouts).

## Install guard

A `PreToolUse` hook on Bash, `hooks/install-guard.sh`, holds three install rules this
plugin's skills state:

- **Denies** `skills add`, `install` or `i` (through `npx`, `bunx`, `pnpx`, `pnpm dlx`,
  `yarn dlx`, `bun x`, `npm exec` or a bare `skills`) with `-g`/`--global`, `--skill '*'`
  or `--all`: each widens one picked third-party skill into a machine-wide or whole-repo
  install. A user who wants one runs the command themselves.
- **Asks** before `claude plugin install`, `uninstall`, `enable` or `disable` with no
  `-s`/`--scope`: install and uninstall then act at user scope, machine-wide, and enable
  and disable at a scope the CLI auto-detects (`claude plugin <verb> --help`, 2.1.330).
- **Asks** before `npm audit fix --force` (or `-f`), which takes every semver-major upgrade
  in one step.

It reads the command at a command position, through wrappers (`sudo`, `env`, `VAR=1`,
`bash -c`, `eval`) and heredocs a shell reads, and stays silent on the same words in an
`echo`, a `grep` or a heredoc written to a file. Not caught: a command in a variable,
alias, function or script, the `/plugin` slash command, and anything you run yourself.
Fails open: no `jq`, unparseable input or any error is silent. No off switch: the asks are
answered per call, and the deny guards a rule the skill states as absolute; disable the
plugin to lift it. Standing: **gate** for the verdicts (`scripts/__tests__/install-guard.test.sh`:
the deny, ask and must-stay-silent rows, the JSON shape, fail-open); it fires only where
the plugin is installed.

## Mods (Claude Code ≥ 2.1.291)

Since 0.12.0 the plugin ships a hooks module, `hooks/pins.ts`, the only entry under
`modules` in `hooks/hooks.json`. When any skill loads — this marketplace's or another's —
and its text carries a `Last verified:` stamp naming an npm package (`npm:next@16.3`) or a
composer one (`composer:laravel/framework@13`), the module looks the package up and
prepends one line per installed package before the model reads the skill:

```text
Installed in this project, read by stack-scan when this skill loaded:
- next 15.2.1: older than the 16.3 this skill was checked against, so advice for 16.3 may name APIs this project does not have.
```

- **Where it looks.** `node_modules/<pkg>/package.json` in the session's directory and each
  directory above it up to the repository root, nearest first, as Node resolves a package.
  For a package none has, the lockfile of the same directories, nearest first: a
  directory's lockfile is the first present of `package-lock.json` (version 2 or 3, its
  hoisted `node_modules/<pkg>` entry only), `pnpm-lock.yaml` (v6 or v9) and `yarn.lock` (v1
  or berry), and the others there are not read. The line is marked `(lockfile;
  node_modules not read)`. Every file is read at most once per skill load. **Gate** —
  `tests/pins.test.ts`.
- **Composer.** A `composer:<vendor>/<package>@<major>[.<minor>]` stamp reads
  `vendor/composer/installed.json` (composer 1 or 2) in the same directories, then
  `composer.lock` (`packages` and `packages-dev`), marked `(lockfile; vendor not read)`.
  **Gate** — the composer cases in the same file.
- **One version or none.** Only a whole semver is taken, after one leading `v` for
  composer, and only its `major.minor.patch` is printed (`16.3.0-rc.1` reads `16.3.0`), so
  a lockfile from a cloned repository cannot carry words into the skill. pnpm's root
  importer decides, else the one `packages` version for the name; yarn's entries naming the
  package must agree. Several versions, a `workspace:` or `link:` entry, a git URL or an
  alias give no line, and `next-auth` or `@scope/next` never answers for `next`. A file over
  the 4 MiB a plugin may read is skipped. A package found nowhere gets no line, and a skill
  with no installed stamped package is left exactly as it was. **Gate** — the lockfile
  cases in the same file. The fixtures follow what pnpm 8 and 9 and yarn 1 and 4 wrote on
  2026-10-25; that check was by hand, once. **Recorded.**
- **Drift** is judged at the precision the stamp names: a stamp of `16` ignores minors,
  `16.3` does not. **Gate** — "drift is judged at the precision the stamp names".
- **Off.** `CC_VERSION_PINS=off` (or `0`, `false`, `no`), or the `/config` option
  `cc_version_pins`. Below CLI 2.1.291, with mods off in the host, or under an
  organization's `allowManagedModsOnly`, no line is added. A failure while reading leaves
  the skill's text as it was. **Gate** — the off, floor and failure cases in the same file.
- **Cost.** One added line per installed stamped package, in a channel this marketplace's
  `context-budget.sh` cannot meter: the text a mod puts into a skill is never measured.
  **Unenforceable** — the meter runs no mod.

Residuals, stated:

- **Only what the SKILL.md body says.** A stamp in a skill's `references/` file is read
  through a tool call later, not when the skill loads, so it gets no line. **Recorded.**
- **Not read.** `bun.lock` and `bun.lockb`, pnpm lockfile v5 and older, npm lockfile
  version 1, and a composer `vendor-dir` other than `vendor`. A Yarn Plug'n'Play install has
  no `node_modules`, so it is read through `yarn.lock` only. **Recorded.**
- **Line rules, not YAML.** `pnpm-lock.yaml` and `yarn.lock` are read line by line, in the
  layout pnpm and yarn write; a file in any other layout (hand-edited, flow style) is not
  modelled and untested. **Recorded.**
- **Monorepos.** A session started at the repository root reads the root's copy, not a
  workspace's. A workspace's non-hoisted `package-lock.json` entry
  (`apps/web/node_modules/<pkg>`) and a pnpm importer other than the root (`apps/web`) are
  not read. **Recorded.**
- **Never seen live.** Proven in the test kit, with the engine's `skill.prompt` stubbed.
  **Recorded.**

## Pairs well with

- **taskmaster** — hard constraints for the interrogation come from this inventory
- **devops** — `/devops:init` reuses the report instead of re-scanning
- **approaches** (build-vs-buy skill) — decides whether a dependency should be added at all
- **security** — broader security review beyond the dependency audit surface
- **all-plugins** — the other install path: every plugin, no
  picker, no stack filter.
  The suites that sat between the two were retired 2026-09-26; where two plugins must
  travel together (`craft-layer` with `ui-ux` and `ui-libraries`), the scout prints the
  companion's install line under its report

## History

The two scouts were separate plugins (`plugin-scout`, `vercel-skills-scout`) until
2026-09-14; they merged into this one because all three commands read the same
manifests, and the per-plugin boundary forced two byte-identical picker scripts.
