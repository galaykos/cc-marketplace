# Practice: prompts and plugins

This file is for people who installed plugins from this marketplace and want to know what to
type. It shows example prompts and slash commands, and says which plugin to reach for when.
The examples assume a web app built with Claude Code: Laravel with Inertia, React or Vue, and
the CRM and SaaS screens that come with it. Each plugin's `README.md` under `plugins/` holds
the detail.

Two things to know first:

- A slash command is written `/<plugin>:<command>`, and it must be the first thing in the
  message. Text before it turns the whole message into plain text.
- Some entries are skills, not commands. A skill loads when the request matches it, so the
  examples ask for those in words.

## Writing a good prompt

Current models do best with a short brief, not a script. Say what you want and why. Say what
is out of scope. Say what "done" means as something that can be checked: a test that passes,
a command that exits 0, a page that works at a given URL. Point at existing code if you know
where it is. Then leave the steps to Claude, and do not pre-answer design questions: the
clarifying round asks the ones that matter, with the code in view. Plain sentences work
better than ALL-CAPS rules, and a reason ("sales staff export this to Excel") carries further
than an order.

A short shape that works:

```text
<What to build or change, in one or two sentences.>
Why: <who needs it and what for>.
Out of scope: <what to leave alone>.
Done when: <a test, a command, or a page that shows it works>.
```

## Which plugin when

| Job | Reach for | What it does |
|---|---|---|
| Start coding work, size unknown | `/code-architecture:work` | Picks quick (done inline), spec or program, says why, then starts. `--explain` prints the route only. |
| A small, clear change | Type it straight in | No command needed. The hooks and skills below still apply. |
| A vague idea | `/taskmaster:brainstorm` | Shapes the idea into an approved design doc, then hands off to `/taskmaster:task`. |
| A feature with open questions | `/taskmaster:task` | Batched clarifying questions, mockups for visual choices, a spec, then task cards. |
| Run a set of task cards | `/task-runner:run` | One card at a time, scope locked, at most three fix cycles per card, full suite at the end. `/task-runner:plan` is the dry run. |
| A whole product over many sessions | `/overseer:start` | A milestone roadmap, each milestone on its own branch. `/overseer:resume` and `/overseer:status` pick it up later. |
| Choose between designs | `/approaches:compare` | 2-3 structurally different approaches, a trade-off table, a pick and a kill-trigger. `/approaches:opinions` for reworking existing code. |
| Plan the files before coding | `/code-architecture:plan` | Which files change, what each unit owns, the interfaces. |
| Fix a bug | `/debugging:debug` | Reproduce, find the root cause with evidence, then fix. |
| Review a change | `/code-review:review` | One pass over a diff, path, branch or PR with every installed stack rubric. Severity-sorted findings. |
| Ship a branch | `/git-workflow:finish` | Full suite first, then PR, keep or discard, with cleanup. |
| Design a screen before code | Ask for "three directions for <screen>" | design-kit's `design` skill draws artboards on one local page. You pick and send edits back. |
| Build a screen | `/ui-ux:build` | Builds or restyles a component or layout with the stack's UI skills. |
| A page that must look designed | `/craft-layer:craft` | Creative direction, research, theme, build and motion in one chain. Needs ui-ux and ui-libraries. |
| Theme | `/ui-ux:theme` | Light and dark colour tokens, contrast-checked, on a live preview URL. |
| Accessibility | `/ui-ux:audit` | WCAG 2.2 AA, one line per violation with the fix. |
| An API you own | `/api-design:review`, `/api-design:scaffold` | Review routes or an OpenAPI spec. Scaffold Laravel routes, FormRequests and API Resources from an approved spec. |
| A third-party API | `/api-design:check` | Checks that current official docs back the integration before code is written. |
| Database | Edit the migration, then `/code-review:review <path>` | The review loads the SQL rules, plus MariaDB rules when that engine is detected. |
| Security | `/security:review` | Injection, XSS, CSRF, IDOR and secrets on a diff or path. `/secret-scanning:scan` sweeps for committed secrets. |
| Tests | Ask for the change "test-first" | testing's `tdd` skill: red, green, refactor. The test rubric also runs inside `/code-review:review`. |
| Flaky tests | `/testing:flake-hunt` | Repeated runs in fixed and random order, sorted into order-dependent, non-deterministic or broken. |
| Performance | `/resilience:review --concern performance` | Hotspots and cache correctness. The skill behind it measures before and after. |
| Docker | `/devops:init` | Generates `docker-compose.yml` and a `Dockerfile` from the project's manifests. `/devops:review` reviews them and CI. |
| Dependencies | `/stack-scan:audit` | Vulnerabilities, outdated packages and licences, report-only. `/stack-scan:report` shows what is installed. |
| Docs out of date | `/api-design:drift` | README claims, changelog gaps, stale examples, dead links. |
| Rollout | `/approaches:rollout` | Flag strategy, exposure stages, rollback trigger and path. |
| Research | `/ultra-deep-research:research` | Parallel web searches, sources ranked, claims attacked, a cited report saved to disk. |
| Look back at past sessions | Ask for "a hindsight harvest" | hindsight's `harvest` skill mines past transcripts for repeated friction and proposes rules, applied only on approval. |
| Find your way in a big repo | `/brain:brain` | Prints the codebase map. `/brain:brain index` builds or refreshes it. |
| Set up plugins for a repo | `/stack-scan:suggest` | Reads the manifests, suggests plugins in three tiers, installs the picks. |

## Worked examples

### 1. A small change, typed straight in

```text
On the Clients index page, sort the table by last contact date, newest first.
Keep the current filters and pagination. Leave the CSV export alone.
Done when tests/Feature/ClientIndexTest.php covers the new order, php artisan test
passes, and /clients shows the new order in the browser.
```

No command. code-architecture's `coding-entry` skill is meant to load here and decide in one
line whether the work stays inline, and skill-router loads the Laravel and Inertia skills as files are edited. candor sends
the turn back if it claims "done" with nothing run after the last edit, and ui-ux asks for a
browser check when a `.tsx` or `.vue` file changed.

When the size is unclear, ask for the route first:

```text
/code-architecture:work --explain add a "last contacted" filter and a bulk "assign owner" action to the clients list
```

It prints the lane (quick, spec or program), why, and the steps ahead, and runs nothing.
Drop `--explain` to start.

### 2. A vague feature: brainstorm, then cards

```text
/taskmaster:brainstorm a client portal where customers log in, see their invoices and open
support requests. Not sure yet whether it is a separate app or part of the main one.
```

Brainstorm asks one question at a time, explores 2-3 approaches and writes a design doc for
approval. It writes no code until then. On approval it offers to continue into
`/taskmaster:task`, which reads the code, asks batched questions, shows mockups for visual
choices, and writes a spec and task cards under `.cc-artifacts/taskmaster/`. It ends by asking
whether to start execution.

A clear feature can skip brainstorm and go straight to the pipeline:

```text
/taskmaster:task Add CSV export to the orders page. Users export the current filtered view
with a date range. Large order sets must work. Follow the existing export pattern if one exists.
```

### 3. Running the cards

```text
/task-runner:plan .cc-artifacts/taskmaster/tasks/<date>-client-portal/00-INDEX.md
/task-runner:run .cc-artifacts/taskmaster/tasks/<date>-client-portal/00-INDEX.md
```

`/task-runner:plan` prints dependency levels, parallel groups and an inline-or-subagents
verdict, and runs nothing. `/task-runner:run` runs each card's verify command, parks a card
after three failed fix cycles, reviews the whole range at the close, and completes only when
the full suite passes. It then offers a PR, a local merge, keeping the branch or stopping,
through `/git-workflow:finish`. Install candor beside task-runner: its Stop gate is what holds
a run to that close. With no argument, `/task-runner:run` picks the newest card index.

### 4. A bug

```text
/debugging:debug Saving a client with no company fails with SQLSTATE[23000]: Column
'company_id' cannot be null. It started after yesterday's migration. Clients without a
company must stay allowed.
```

debugging reproduces first, reads the first error, and tests one hypothesis at a time,
handing a long bisect to its `debugger` agent. The reproduction is meant to become a
regression test, and after three failed fixes it stops and questions the diagnosis instead of
trying a fourth. With no argument it debugs the latest failure in the conversation.

### 5. A review

```text
/code-review:review
/security:review app/Http/Controllers/ClientPortal/
```

`/code-review:review` reviews the staged changes, else the working tree against the default
branch, and also takes a path, a branch or a PR number. It loads every installed stack skill
the change touches in one pass and ends with a verdict and an offer to apply the fixes through
task-runner's executor. Add `/security:review` when the change touches auth, uploads or user
input.

### 6. Finishing a branch

```text
/git-workflow:finish --to pr
```

It runs the project's full check suite, and a red suite stops it there. On green it shows the
diffstat, ahead and behind counts and the commits, then opens the PR. The
default branch is reached by PR only. `--to` answers the destination question in advance; every
check still runs. Without it, the command asks.

### 7. A CRM screen: directions, build, audit

```text
Draft three directions for the client detail page: contact card, deal history, open tasks
and a notes feed. Real content, no lorem ipsum. No code yet.
```

design-kit's `design` skill draws the directions as artboards on one local page with
adjustment knobs. Pick one in the viewer and send it back. Then build it:

```text
/ui-ux:build the client detail page from direction B, using the existing shadcn components in
resources/js/components/ui. Done when it renders at 375, 768 and 1280 px wide with no console errors.
```

```text
/ui-ux:audit resources/js/Pages/Clients/Show.tsx
```

`/ui-ux:build` hands the work to the `ui-ux-engineer` agent with the shadcn, Tailwind and token
skills. If the app has no theme yet, run `/ui-ux:theme warm slate with an amber accent, dense
tables, light and dark` first; it serves candidate themes on a live preview URL and applies one
only after a yes. `/ui-ux:audit` lists WCAG 2.2 AA violations with fixes.

### 8. A landing page that must not look like a template

```text
/craft-layer:craft a landing page for a CRM aimed at small recruiting agencies. One primary
action: start a free trial.
```

craft-layer chains creative direction, design research, `/ui-ux:theme`, the build, motion
choices with reduced-motion fallbacks, and `/craft-layer:audit`. `/craft-layer:sections`
decides the page section by section with you instead. `ultra` as the first word buys live
research and a red-team, at a higher cost. It needs ui-ux and ui-libraries installed.

### 9. An API from an OpenAPI spec

```text
/api-design:review docs/openapi.yaml
/api-design:scaffold docs/openapi.yaml
```

The review checks resource naming, status codes, problem+json errors, pagination and
versioning. Once the spec is approved, scaffold generates Laravel routes, FormRequests and API
Resources from it. For a third-party API, check the docs before any code:

```text
/api-design:check stripe subscriptions
```

It finds the installed SDK version in the lockfile and checks the code against current docs.
When it finds no docs, it asks for a URL instead of writing from memory.

### 10. A whole product over many sessions

```text
/overseer:start "Build a CRM for a small sales team: clients, deals in a pipeline, and
follow-up tasks with reminders"
```

overseer inventories the project and the installed plugins, asks one round of questions, and
writes a charter and a milestone roadmap. It delivers each milestone on its own branch through
taskmaster and task-runner. A milestone with a screen closes only after a browser walk at
375, 768 and 1280 px with a clean console, so install a browser tool such as the official
`playwright` plugin. In a later session, `/overseer:resume` continues and `/overseer:status`
prints the board. overseer never merges or opens a PR itself. In a brand-new project, open one
throwaway session (or run `/reload-plugins`) before `/overseer:start`, so the project's
plugins are loaded.

### 11. A research question

```text
/ultra-deep-research:research Laravel Reverb vs Pusher vs Ably for live notifications in a
multi-tenant SaaS: pricing model, connection limits, self-hosting
```

It runs parallel web searches, ranks sources by where they come from, and tries to refute
each key claim before it is used. The report lands inline and in
`.cc-artifacts/ultra-deep-research/<topic>-<date>.md`, with confidence per section, a ledger
of sources that disagree, and what it could not verify. `--ultra` keeps going until two
rounds in a row find nothing new, up to a cap, and costs more.

### 12. A hindsight harvest

```text
What keeps going wrong in past sessions on this project? Run a hindsight harvest over the
last 7 days.
```

hindsight's `harvest` skill ranks past transcripts by friction, mines each with a read-only
agent, and proposes CLAUDE.md rules, memory entries, checks and skill ideas. A proposal needs
evidence from at least two sessions, and nothing is applied without approval. It reads only
this project unless asked for all projects, and only transcripts still on disk.

### 13. Setting up plugins for a repo

```text
/stack-scan:suggest
/reload-plugins
```

stack-scan reads the manifests and prints three tiers: plugins matched to the stack, each with
the manifest line that earned it; an any-project core; and the rest. It is read-only until you
pick, and nothing is active until `/reload-plugins`. `--yes` installs the first two tiers
without asking, and `--persist` installs at project scope so teammates get the same set.
Install the companions together: ui-ux with ui-libraries, craft-layer with both, task-runner
with candor. In a repo seen for the first time, two more commands help:

```text
/stack-scan:report
/devops:init
```

The report shows what is actually installed, from lockfiles and images. `/devops:init`
proposes a service plan, then writes `docker-compose.yml` and a `Dockerfile` matched to it.

## Hooks that act on their own

Hooks run on events: a prompt, a file write, a shell command, the end of a turn. These are the
ones a user will notice. Each switch is an environment variable: set it in the shell before
starting Claude Code, or in the `env` block of the project or user `settings.json`. Most also
have an option under `/config`. A command string cannot set one, so
`CLAUDE_DESTRUCTIVE_GUARD=off php artisan migrate:fresh` does not work. `CC_REMIND=off` mutes
every reminder hook in the marketplace at once. The full list is the "Turning things off"
table in `README.md`.

| Plugin | What it stops or says | Off switch |
|---|---|---|
| command-guard | Blocks commands that destroy data for good (`migrate:fresh`, `DROP DATABASE`, `docker compose down -v`, `git push --force`). Asks before production-facing ones, or a loss git cannot restore. | `CLAUDE_DESTRUCTIVE_GUARD=ask`, `deny-only` or `off` |
| command-guard | Asks before Claude edits its own settings, hooks or strictness file. | `CC_CONFIG_GUARD=off` |
| secret-scanning | Refuses a write or shell command that puts a high-confidence secret on disk. | `CC_SECRET_SCAN=off` |
| secret-scanning | Refuses a commit or push whose added lines hold a secret. | `CC_SECRET_COMMIT_SCAN=off` |
| secret-scanning | Marks a secret typed or pasted into the prompt box and asks before sending it (Claude Code 2.1.291 or newer). | `CC_SECRET_PROMPT=off` |
| candor | Sends the turn back when the final message claims "done" with nothing run since the last edit, cites a file line that does not exist, or reverses under pushback with no check in between. | `CC_CANDOR_GATE=warn` or `off`; `CC_EVIDENCE_GATE` for the "done" clause alone |
| candor | Adds five working moves before the first edit of a session and of each subagent. | `CC_PREAMBLE=off` |
| ask-ledger | Sends the turn back until the final message accounts for each thing the prompt named: as named, substituted, omitted or pending. | `CC_ASK_LEDGER=off` |
| ui-ux | Sends the turn back once when a UI file changed and was not checked in a browser. Only warns when no browser tool is set up. | `CC_UI_CHECK=warn` or `off` |
| ui-ux | Names the default indigo, violet or purple accent when a UI write uses it. | `CC_PALETTE=off` |
| testing | Refuses a skip or only marker added to a test with no reason on its line, and a rewrite that empties a test file. A same-line reason passes. | `CC_PROTECT_TESTS=off` |
| testing | Names test blocks that may not earn their place: no assertions, near-copies, reaching into private members. | `CC_TEST_SHAPE=off` |
| code-review | Refuses a write whose comments restate the code or pass the density ceiling, and one that replaces code with `// ... existing code ...`. | `CC_COMMENT_GUARD=off`; `CC_ELISION_GUARD=off` |
| code-review | Suggests an independent review once enough unreviewed or sensitive code has changed. | `CC_REVIEW_NUDGE=off` |
| git-workflow | Refuses a commit, merge, tag or PR carrying a `Co-Authored-By: Claude` trailer or a "Generated with Claude Code" line. | `CLAUDE_AI_TRAILER=allow` |
| git-workflow | Asks before `gh pr merge` while the PR's checks are pending or failing. | `CC_MERGE_CHECKS=off` |
| devops | Refuses a GitHub workflow write that hands secrets or a write token to untrusted code. | `CC_WORKFLOW_GUARD=off` |
| database | Notes a written migration or script that drops, truncates or mass-deletes data, or takes a risky lock. | `CC_DB_GUARD=off` |
| security | Warns when a write adds a known-dangerous sink such as `eval` or shell-string exec. | `CC_SECURITY_SCAN=off` |
| debugging | Notes a commit that adds a `[DEBUG-` probe line. Names `/debugging:debug` when a prompt reads like a stuck loop. | `CC_PROBE_GUARD=off`; `CC_REMIND=off` |
| taskmaster | On a work-shaped prompt, asks for one clarifying round before the first edit, or one line on why the task is trivial. An opt-in gate blocks the first code write until then. | `CC_REMIND=off`; the gate is on only with `CC_CLARIFY_GATE=block` |
| task-runner | Asks one question when a narrow ask turned into a wide change. Notes when a session's subagent dispatches pass 20, then at each doubling. | `CC_DRIFT=off`; `CC_SPAWN_CAP=<number>` or `off` |
| skill-router | Loads the matching best-practice skill when a matching file is edited. | `CC_REMIND=off`; no switch for this alone, so disable the plugin |
| api-design | One line to verify current docs first when a prompt asks to build an integration. | `CC_REMIND=off` |
| plugin-updater | Updates installed plugins in the background, once a day per folder, and reports in one line next session. | `CC_PLUGIN_UPDATER_AUTO=off` |

Every guard fails open, so a broken install is as quiet as a clean one. `/skill-doctor` and
the read-only checks in `README.md`, "Is any of this actually working?", tell the two apart.
Turning a guard off is not a fix.

## Habits that work

- **Say what "done" means, then let a check prove it.** candor refuses a completion claim when
  nothing ran after the last edit. Naming what was not verified, and the command that would
  verify it, passes.
- **Review before merge.** Run `/code-review:review` on the branch, fix the critical and high
  findings, then finish. git-workflow asks before `gh pr merge` while checks are still out.
- **Run the full checks before finishing a branch.** `/git-workflow:finish` runs the whole
  suite and stops on red. It offers no destination for broken work.
- **Look at UI changes in a browser.** Render the page at 375, 768 and 1280 px and read the
  console. ui-ux's Stop check asks for this, and overseer accepts no screen milestone without it.
- **Reproduce before fixing.** After three failed fixes, stop and question the diagnosis
  rather than try a fourth. `/debugging:debug` works that way.
- **Check what exists before building.** For a generic capability (auth, queues, CSV, payments),
  approaches' build-vs-buy skill looks for a library first. For a third-party API,
  `/api-design:check` reads the current docs before code is written.
- **Measure before optimising.** resilience's performance skill wants a number before and
  after the change, not a guess.
- **One deliverable per taskmaster run, and a boost only when the stakes justify it.** Two goals
  in one run share one question list. `ultra` and `goal` raise model and effort
  for one run, and research's `--ultra` runs extra rounds. Both cost more.
