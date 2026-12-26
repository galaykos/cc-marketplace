# Capability map — which installed plugin runs which phase

`parts/overseer/scripts/capability-scan.sh` prints this table filled in for the current project: one row
per phase, the installed plugins that cover it, and the ones missing. The scan unions
three sources, because each alone lies: `claude plugin list --json` filtered to `user`
scope or this project's path (the CLI is machine-wide and would count a plugin installed
in another repo), plus `enabledPlugins` from `.claude/settings.json`,
`.claude/settings.local.json` and `~/.claude/settings.json` (a hand-edited or `--persist`
entry the CLI does not always report). Without the `claude` CLI the scan prints `unknown`
and the install commands — it never guesses. It also prints one `# ci:` row per workflow
file with the branches it triggers on, flagged when the base branch is not among them.

**The scan cannot see the session.** Installed and enabled is not the same as invocable:
a project's first-ever session registers its `enabledPlugins` and loads only user-scope
ones (a restart can multiply the reachable slash commands several times over), and the scan
reads the same settings files the CLI just registered from. The Discover step therefore
compares the table against the session's own Skill listing; a row the session cannot
invoke is `unreachable`, and the remedy is `/reload-plugins` (interactive) or a fresh
session (headless) before any milestone is registered — anything softer quietly
hand-dispatches work an installed plugin owns. Standing: agent-graded.

| Phase | Preferred (cc-plugins-marketplace) | Also counts | Fallback when nothing is installed |
| --- | --- | --- | --- |
| understand | `ccm-code` (`/ccm-code:report`), `ccm-work` (`/ccm-work:brain`, the map) | — | read manifests and lockfiles yourself; `find` the routes, pages, models, tests |
| shape | `ccm-work` (grill, visual-decisions, erd, experience-walkthrough; `/ccm-work:compare`, `/ccm-work:opinions`), `ccm-design` (`/ccm-design:theme`, `/ccm-design:build`) | official `frontend-design` | write the spec yourself from the brief: goal, criteria, non-goals, ASCII wireframe; no mockup server |
| decide | `ccm-work` (approach-deliberation, with its build-vs-buy guide) | — | one paragraph per option with what it gains and costs, then ask; the pick and its kill-trigger go to `decisions.md` |
| plan | `ccm-work` (task-cards, coverage-check, verify-teeth, plan-before-code) | — | write cards yourself: one file set, one verify command, one done-criterion each |
| build | `ccm-work` (`/ccm-work:run`, `--tracks`, task-executor, test-engineer), `ccm-code` (backend-engineer, web-developer, database-engineer, security-engineer; devops-engineer for the `infra` kind), `ccm-design` (ui-ux-engineer, the component-libraries skill; `/ccm-design:craft`, a per-milestone build tool for a crafted surface — a landing or marketing page; it consumes a spec, it never owns the program) | project `.claude/skills/*` | dispatch general-purpose workers with the discipline preamble; one per disjoint file set |
| verify | `ccm-work` (testing-best-practices, work-verification, drift-review, behavioral-gate) | official `playwright` (not a marketplace plugin — the scan never lists it as installable), `claude-in-chrome` MCP | run the suite yourself; browser via Playwright MCP, Chrome MCP, or `npx playwright` — see acceptance.md |
| review | `ccm-code` (`/ccm-code:review`, the fan-in, which loads the stack skills the diff touches; `/ccm-code:security-audit`, `/ccm-code:resilience-review --concern <name>`, `/ccm-code:api-review`), `ccm-design` (`/ccm-design:audit`, ui-ux-reviewer) | — | one read-only reviewer subagent with the diff, `path:line — severity — problem — fix` |
| ship | `ccm-work` (`/ccm-work:finish`, the `branch-completion` skill and its worktree-isolation guide) | official `commit-commands` | offer three spelled-out destinations via AskUserQuestion — merge locally (into the base branch, no review), push and open a PR (for review), keep the branch open (leave it, come back); no answer: keep and print the command |
| guard | `ccm-guard` (secret scanning, the claim gate) | auto mode and `permissions.deny` rules, for destructive commands | none — say in the charter that no secret or claim guard is active |

Rules:

- **Preferred beats fallback, fallback beats silence.** A phase with nothing installed is
  run inline by the overseer per the last column and recorded as `fallback` in
  `capabilities.tsv`; the charter names each fallback so the user can install the plugin
  and resume at full strength.
- **Offer installs once.** Interactive: one AskUserQuestion listing the missing preferred
  plugins with `/plugin install <name>@cc-plugins-marketplace`, commands the user types: the model can start
  neither. Hands-off: record the commands in the charter, use
  the fallback, move on. Never run an install unasked, and remind that `/reload-plugins`
  is needed before a fresh install is active.
- **Project skills count.** A `.claude/skills/<name>/SKILL.md` in the target project (Laravel
  Boost ships several) is a build-phase source; pin it by absolute path in every worker
  prompt that touches its domain, the same as a marketplace skill.
- **Skipping a command you have is the user's choice.** Before you leave `/ccm-code:report`,
  `/ccm-design:audit` or `/ccm-work:finish` out where the table names it, say what the inline route
  saves and what it misses, and ask; one `decision add` row records the answer.
- **A missing stack plugin is a finding, not a blocker.** No `ccm-code` plugin in a Laravel
  repo: the worker prompt pins the project's own skill or, failing that, says "follow the
  conventions of sibling files" — and the charter's suggestions list carries the install.

## Routing by milestone kind (`kinds.tsv`, **gate** at accept)

Which phase a plugin covers is the table above; which skills a given milestone must pin is
`parts/overseer/kinds.tsv` in this plugin's folder, one row per kind. `milestone add --kind` records the
kind; `dispatch check --milestone <id>` WARNs for every group no gated dispatch has pinned
yet; `accept` refuses while one is still unpinned. The row's 4th column is the EVIDENCE
profile — `ui` (default) demands the nine-kind browser walk, `headless` demands `tests`
plus `run-log` for a kind with no screen (`acceptance.md`). A pin counts only from a file `dispatch
check` passed and unchanged since, and only by a path that exists. A group whose every
alternative is not installed is a WARN with the fallback, never a refusal — the run is
weaker and says so (the `stack` group is installed only when a project skill or a
laravel/web-dev skill really is).

| kind | must pin (one per group) | when |
| --- | --- | --- |
| feature | a stack skill · testing | anything no row below fits (the default) |
| marketing-page | creative-direction or section-decisions · a motion skill · a11y-audit · a styling skill | a page whose job is to sell |
| crud | stack · testing · a11y-audit · a styling skill | list/create/edit/delete of one resource |
| board | stack · testing · a11y-audit · information-design · a styling skill | drag, reorder, kanban, calendar — pointer AND keyboard paths; ccm-design's cursor effects (`motion-tiers` references) are not this |
| auth | stack · testing · security-review or api-auth | login, roles, permissions, tokens |
| form | stack · testing · a11y-audit · security-review or api-auth | a form collecting user data — contact, application, sign-up; never `feature` |
| api | stack · testing · api-design · api-auth or security-review | an HTTP or GraphQL surface |
| data-model | stack · a database skill · testing | schema, migrations, indexes |
| infra | a devops skill | CI, containers, deploy |
| game | stack · testing · a11y-audit · motion or motion-tiers | a game or motion-heavy interactive screen |
| integration | testing | merge the done branches and walk the product across them; `close` needs one when done branches diverge |
| audit | a stack skill | a read-only review, research or inventory pass — no testing group, nothing new is written; evidence profile `headless` |
| library | stack · testing | a non-UI code change: script, CLI, package, build step; evidence profile `headless` |

"stack" is any project skill under `.claude/skills/` or one of `ccm-code`'s `laravel-`, `inertia-`, `nextjs-`, `react-native-` and
`vite-best-practices`; its other skills do not count.
A kind the table lacks is `feature`
plus a decision row naming what you pinned and why — and a row to add here.

## App surfaces: the reference to pin beside the kind

A kind pins skills; the screen rules a builder gets wrong from memory sit one hop further,
in `ccm-design:information-design`'s references. When a milestone's screens include a
surface below, pin that reference by absolute path (the directory of the skill's
`skill-path.sh` result, plus `references/<file>`) in every worker prompt that builds it,
whatever the kind. Not installed: say so in the charter and pin nothing in its place.

| surface | pin | covers |
| --- | --- | --- |
| console / ops | `console-patterns.md` | log stream, deploy history and pipeline, resource meters, uptime strip, environment switcher, time-range control |
| CRM record | `crm-screens.md` | typed cells, view switcher, board column header, record page with activity timeline, three-pane inbox |
| AI | `ai-surfaces.md` | prompt composer, agent status, run log, agent ledger, citation panel |
| live | `live-surfaces.md` | live lists, timers, live charts, logs, chat: buffering, pause, one polite summary |
| spatial | `spatial-surfaces.md` | maps, canvas, node graphs, SVG plans, pins: each object also a focusable list row |
| scheduling | `scheduling-surfaces.md` | calendar, scheduler, Gantt: time zones, recurrence, drag-resize with a keyboard route |
| product on a sales page | `product-mock.md` | the product's own screen in a hero or section: which screen, frame, data |

**Standing: `recorded`.** `dispatch check` and `accept` read `kinds.tsv` only, so nothing
refuses a milestone that skipped these pins.
