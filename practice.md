# Practice: prompts and plugins

This file is for people who installed plugins from this marketplace and want to know what to
type. It shows example prompts and slash commands, says which plugin to reach for when, and
walks through [creating tasks](#creating-tasks) and the [common workflows](#workflows).
The examples assume a web app built with Claude Code: Laravel with Inertia, React or Vue, and
the CRM and SaaS screens that come with it. Each plugin's `README.md` under `plugins/` holds
the detail.

Two things to know first:

- A slash command is written `/<plugin>:<command>`, and it must be the first thing in the
  message. Text before it turns the whole message into plain text.
- Some entries are skills, not commands. A skill loads when the request matches it, so the
  examples mostly ask for those in words. You can also type one, such as `/design-kit:design`.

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
| Start coding work, size unknown | `/code-architecture:work` | Picks quick (done inline), spec or program, says why, then starts. For a program it prints the `/overseer:start` line for you to type. `--explain` prints the route only. |
| A small, clear change | Type it straight in | No command needed. The hooks and skills below still apply. |
| A vague idea | `/taskmaster:brainstorm` | Shapes the idea into an approved design doc, then hands off to `/taskmaster:task`. It can also end with a recorded "not building" and why. |
| A feature with open questions | `/taskmaster:task` | Batched clarifying questions, mockups for visual choices, a spec, then task cards. See [Creating tasks](#creating-tasks). |
| Check a spec or a card set | `/taskmaster:redteam`, `/taskmaster:coverage` | Hunt a spec for holes. Check that every success criterion has a card, and that no card proves something the spec never asked. |
| Run a set of task cards | `/task-runner:run` | One card at a time, scope locked, at most three fix cycles per card, full suite at the end. `/task-runner:plan` shows the plan first. |
| A whole product over many sessions | `/overseer:start` | A milestone roadmap, each milestone on its own branch. `/overseer:resume` and `/overseer:status` pick it up later. |
| Choose between designs | `/approaches:compare` | 2-3 structurally different approaches, a trade-off table, a pick and a kill-trigger. `/approaches:opinions` for reworking existing code. |
| Stuck, or about to do something irreversible | `/approaches:consult` | A second opinion from an agent that sees only the facts. Advice only. |
| Plan the files before coding | `/code-architecture:plan` | Which files change, what each unit owns, the interfaces. |
| Fix a bug | `/debugging:debug` | Reproduce, find the root cause with evidence, then fix. `--diagnose` stops at the cause and changes nothing. |
| Review a change | `/code-review:review` | One pass over a diff, path, branch or PR with every installed stack rubric. Severity-sorted findings. |
| Ship a branch | `/git-workflow:finish` | Full suite, then a review, a drift check and a secret scan, then PR, keep or discard, with cleanup. Merging locally is offered only when the base is not the default branch. |
| "Are we done?" | Ask "what's left before I merge?" | git-workflow's `where-we-stand` skill lists unpushed commits, stashes, worktrees, open PRs and their merge order. |
| Clear out merged branches | `/git-workflow:clean-gone` | Lists local branches whose remote is gone, asks once, skips dirty ones. `--dry-run` only lists. |
| Design a screen before code | `/design-kit:design`, or ask for "three directions for <screen>" | Draws numbered artboards on one local page. You pick one, press Send pick, and the edits come back. It may first offer Claude Code's own `/design`, which uploads to claude.ai. |
| See a design in your own components | `/design-kit:in-codebase` | Renders the pick with the project's real components on its dev server, then removes the scratch files. |
| Write down the design system | `/design-kit:system` | Reads tokens, fonts and components from the repo, a URL or a brand folder. Later designs and decks start from it. |
| Slides or a shareable page | `/design-kit:slides`, `/design-kit:artifact` | An HTML deck with speaker notes (PDF and PPTX on request), or one self-contained page. |
| Build a screen | `/ui-ux:build` | Builds or restyles a component or layout with the stack's UI skills. |
| The same markup in many files | `/ui-ux:reuse` | Finds repeated markup in React, Vue, Svelte or Blade, you pick, and it extracts shared components and updates every call site. |
| Animation you own | `/craft-layer:motion` | `list`, `add reveal counter` copies small zero-dependency effects into the project, `tokens` collects scattered durations and easings into tokens. |
| A page that must look designed | `/craft-layer:craft` | Creative direction, research, theme, build and motion in one chain. Needs ui-ux and ui-libraries. |
| Theme | `/ui-ux:theme` | Light and dark colour tokens, contrast-checked, on a live preview URL. |
| Accessibility | `/ui-ux:audit` | WCAG 2.2 AA, one line per violation with the fix. Give it a running page's URL to add a rendered axe pass. |
| An API you own | `/api-design:review`, `/api-design:scaffold` | Review routes or an OpenAPI spec, or preview the contract of endpoints that do not exist yet. Scaffold Laravel routes, FormRequests, API Resources and controller actions from an approved spec. |
| A third-party API | `/api-design:check` | Checks that current official docs back the integration before code is written. |
| Database | Edit the migration, then `/code-review:review <path>` | The review loads the SQL rules, plus MariaDB rules when that engine is detected. |
| Security | `/security:review` | Injection, XSS, CSRF, IDOR and secrets on a diff or path. `/secret-scanning:scan` sweeps for committed secrets. Before code exists, ask to "threat-model this feature". |
| What a shell command would do | `/command-guard:check "<command>"` | Classifies a command without running it. `--settings` checks your Claude Code settings for risky entries. |
| Tests | Ask for the change "test-first" | testing's `tdd` skill: red, green, refactor. The test rubric also runs inside `/code-review:review`. |
| Flaky tests | `/testing:flake-hunt` | Repeated runs in fixed and random order, sorted into order-dependent, non-deterministic or broken. |
| Performance | `/resilience:review --concern performance` | Hotspots and cache correctness. A finding without a number is marked suspected; the fix step measures before and after. Other concerns: `failure`, `errors`, `concurrency`, `observability`, `events`. |
| Docker | `/devops:init` | Generates `docker-compose.yml` from the project's manifests, plus a `Dockerfile` when no official image fits, then boots and smoke-tests it. `/devops:review` reviews them and CI. |
| Dependencies | `/stack-scan:audit` | Vulnerabilities, outdated packages and licences, report-only. `/stack-scan:report` shows what is installed. |
| Docs out of date | `/api-design:drift` | README claims, changelog gaps, stale examples, dead links. |
| Rollout | `/approaches:rollout` | Flag strategy, exposure stages, rollback trigger and path. |
| Research | `/ultra-deep-research:research` | Parallel web searches, sources ranked, claims attacked, a cited report saved to disk. `--standard` keeps it on the cheaper path. |
| Look back at past sessions | `/hindsight:harvest` | Mines past transcripts for repeated friction and proposes rules, applied only on approval. |
| Shorter or plainer replies | `/candor:level` | `lite`, `full` or `ultra` set the length of chat replies; `off` stops. Code and checks are not shortened. |
| See where a run or program stands | `/task-board` (task-runner) | A pane with milestones, cards and what waits on you. It opens by itself when a run starts. |
| Usage at a glance | `/hud` (session-hud) | A pane with context, rate limits, cost and time. |
| Find your way in a big repo | `/brain:brain` | Prints the codebase map. `/brain:brain index` builds or refreshes it. |
| Set up plugins for a repo | `/stack-scan:suggest` | Reads the manifests, suggests plugins in three tiers, installs the picks. `/all-plugins:install` installs everything instead. |
| Update plugins | `/plugin-updater:update-plugins` | Updates this folder's installs and your user-scope ones. `--dry-run` only lists what is behind. |

## Creating tasks

A task here is a **card**: one Markdown file that a fresh session can carry out without this
conversation. taskmaster writes the cards and task-runner runs them. Everything lands in one
folder, which belongs in your `.gitignore`:

```text
.cc-artifacts/taskmaster/
  specs/2026-12-20-clients-export.md          what was decided, and the success criteria
  tasks/2026-12-20-clients-export/
    00-INDEX.md                               order, dependencies, status: start here
    01-add-the-filter-scope.md
    02-filter-the-export.md
```

### Where to start

| You have | Type | You get |
|---|---|---|
| A rough idea | `/taskmaster:brainstorm <idea>` | An approved design doc, then the offer to continue into cards |
| A goal with open questions | `/taskmaster:task <description>` | Questions, a spec, then cards |
| A design or spec you wrote | `/taskmaster:task <path to the file>` | The same, asking only about what the file leaves open |
| A bug that touches auth, money or stored data | `/debugging:debug --diagnose <symptom>`, then `/taskmaster:task` with the diagnosis | A proven cause first, then cards. Without `--diagnose`, debugging also applies its fix |
| A few small jobs, already decided | `/task-runner:run` with the list in the message | The jobs run one at a time, with no cards written |
| A whole product | `/overseer:start <product>` | A roadmap, with a card set for each larger milestone |
| No idea which | `/code-architecture:work --explain <ask>` | The route and why, with nothing started |

### Write the request

One deliverable per run. Say who needs it and why, name the limits that matter, point at the
code to copy, and say what is out of scope. Leave the rest to the questions.

```text
/taskmaster:task Let sales staff export the clients list to CSV, with the filters they have on
screen. They paste it into a monthly report. Some accounts have 80,000 clients, so it must not
time out. Follow the invoices export if it fits. Out of scope: Excel files, scheduled exports.
Done when the CSV has the same rows as the filtered list.
```

Too thin: `/taskmaster:task add export`. It works, but you pay for it in questions. Too much:
naming the classes, the queue and the file layout. Those get settled with the code in view.

### What you will be asked

1. **The detail level.** *Guided* cards fix the goal, the limits and the checks, and the worker
   picks the implementation. *Exact* cards prescribe the edits. Take exact for money, auth,
   stored data and public APIs, guided for most other work.
2. **The open questions**, in batches, each with a recommended answer. Known bugs of what you
   are building, such as a double submit or an empty list, show up here as rows you can accept.
3. **The mockup level**, once, when the work has a screen: full mockups, ASCII only, or none.
4. **The approach**, when there are two really different ways to build it.
5. **The holes a red-team found** in the spec, when the spec is big or risky enough to get one.
6. **"Cards are ready. Start execution now?"** Pick "Stop here" to read them first. When the
   coverage check found gaps, the same choice reads "Apply, stop here".

### What a good card looks like

```markdown
# 02 — Filter the clients export by the current list filters

<card id="02">
<goal>the CSV holds exactly the rows the user sees (spec goal: sales share the filtered list)</goal>

<facts>
<file path="app/Http/Controllers/ClientExportController.php" line="18" mode="edit">exports every client</file>
<file path="tests/Feature/ClientExportTest.php" mode="create"/>
<current>Client::query()->orderBy('name')->cursor()</current>
<target>the export runs the same filter scope as the index page</target>
<reuse path="app/Models/Client.php" symbol="scopeFilter">the index page already filters through this</reuse>
</facts>

<must>
<change>apply Client::filter($request->validated()) before the cursor; keep the column order</change>
<skill name="laravel:laravel-best-practices"/>
</must>

<must-not>
<file path="app/Models/Client.php" reason="card 01 owns the scope; change it there"/>
</must-not>

<proof>
<criterion ref="C2">with status=active in the URL, the CSV has active clients only</criterion>
<verify>php artisan test --filter=ClientExportTest → passes, including test_export_applies_status_filter</verify>
</proof>

<depends-on>01</depends-on>
<agent>api</agent>
</card>
```

Five things to check in each card before you run it:

- **One sitting.** More than about five files, or a title that needs "and", means two cards.
- **`<criterion>` describes behaviour** you could watch, not the code change.
- **`<verify>` is one exact command** that would fail if the feature were missing. "Tests pass"
  is not enough; a named test is.
- **`<must-not>` gives a reason.** A limit with no reason gets argued away.
- **`<depends-on>` is complete.** A card that quietly needs another one will fail.

### Change, add or check cards

Ask in plain words. Each card and index Claude edits is linted as it is saved, and a broken one
comes back to be fixed.

```text
Split card 03 in the clients-export set: the job goes first, the download button second.
Add a card after 02 to the clients-export set: log who exported what, and when.
/taskmaster:coverage .cc-artifacts/taskmaster/tasks/2026-12-20-clients-export/
/taskmaster:redteam .cc-artifacts/taskmaster/specs/2026-12-20-clients-export.md
```

Run `/taskmaster:coverage` after any change to the set. It finds a success criterion that lost
its card, and a card that proves something nobody asked for. When the goal itself changes, say
so and let Claude change the spec first: cards that disagree with their spec are drift.

### Run the cards

| You want | Type |
|---|---|
| See the order and what can run in parallel | `/task-runner:plan <index>`. It then offers to run; on a `goal` or `goal-lean` set it starts by itself |
| Run the set | `/task-runner:run <index>`; with no argument it takes the newest set |
| Pick up where a run stopped | The same command again, on the same branch |
| Run a single card in a fresh session | `claude "$(cat <folder>/02-*.md)"` in the shell, then ask Claude to mark the card done in the index |
| A reviewer on every card as well as at the end | `/task-runner:run <index> --per-card`, on a set that has not started |
| Independent milestones side by side | `/task-runner:run <index> --tracks` |
| A few small jobs with no cards | `/task-runner:run` and the list, as below |

```text
/task-runner:run
1. Rename "Customer" to "Client" in the sidebar and breadcrumbs. Check: ClientNavTest passes.
2. Add a phone column to the clients table. Check: ClientIndexTest covers it.
3. Sort the deals list by close date. Check: DealIndexTest covers the order.
```

Started on the default branch of a repo with a remote, a run first moves to a new branch named
after the card set, with your uncommitted changes, and tells you. Say so if you want it to stay
on `main`.

The index's Status column is the only progress record: `pending`, `in_progress`, `done`,
`parked`, `blocked` or `skipped`. A parked card carries its reason, and the failing output when
its fixes failed. A parked card counts as closed, so a new run does not retry it by itself. Fix
what it names, then pick "Retry parked tasks now" at the end of the run, or run the set again and
say which card to retry.

### Hands-off runs

The first word after a taskmaster command changes the run:

| First word | Questions | Cost |
|---|---|---|
| none | Asked | Standard |
| `ultra` | Asked | Higher: stronger reviewers, and a red-team every time |
| `goal-lean` | Answered for you and logged | Standard |
| `goal` | Answered for you and logged | Higher, as `ultra` |

```text
/taskmaster:task goal-lean Add a "last contacted" filter to the clients list. Follow the status filter.
```

A hands-off run goes through to a green test suite and stops there. It never merges or opens a
PR. Every answer it picked is in `.cc-artifacts/taskmaster/goal-ledger-<slug>.md`: read that
before the diff.

## Workflows

Each row is a chain. Every step also works alone, and most end by offering the next one.
`/task-runner:run` makes a branch when you start it on the default one. For other work, make the
branch first: `/git-workflow:finish` stops when the work sits on the default branch.

| Workflow | Steps |
|---|---|
| Small change | Type it in → `/code-review:review` when it matters → commit |
| Feature | `/taskmaster:task` → `/task-runner:run` → `/git-workflow:finish` |
| Unclear feature | `/taskmaster:brainstorm` → `/taskmaster:task` → `/task-runner:run` → `/git-workflow:finish` |
| Bug | `/debugging:debug` → regression test → `/git-workflow:finish` |
| Red CI | `/debugging:debug CI is red on PR 123` → fix → push |
| Screen | `/design-kit:system` once → `/design-kit:design` → `/ui-ux:build` → `/ui-ux:audit` → `/ui-ux:reuse` once a few pages exist |
| New API | `/api-design:review <the endpoints you want>` → approve the contract, pick "Stop here" → `/api-design:scaffold <the approved page>` → `/code-review:review` |
| Third-party integration | `/api-design:check <library>`, pick "Stop here" → `/taskmaster:task` → `/task-runner:run` → `/resilience:review --concern failure` |
| Change to a big table | Ask for "expand, migrate, contract, with a rollback" → `/code-review:review <migration>` → `/approaches:rollout` |
| Whole product | `/overseer:start <product>` → `/overseer:status` any time → `/overseer:resume` in each new session → you merge each milestone's branch |
| Rework of old code | `/approaches:opinions` → `/taskmaster:task` → `/task-runner:run` |
| Risky release | `/security:review` → `/approaches:rollout` → `/git-workflow:finish --to pr` |
| Review comments on a PR | Ask "go through the open review comments on PR 123" → fixes → you approve the replies |
| Several PRs into one | Ask "combine PRs 12, 13 and 14 into one PR" |
| New repo | `/stack-scan:report` → `/stack-scan:suggest` → `/reload-plugins` → `/brain:brain index` |
| Monthly upkeep | `/stack-scan:audit` → `/code-review:review --debt` → `/api-design:drift repo` → `/git-workflow:clean-gone` → `/hindsight:harvest` |

## Jobs that need no plugin

Claude does these well on its own, once asked. Each prompt below was run five times on a small test app on
2026-12-20 with every plugin switched off (Opus 5.5, one wording and one app each; shortened here), and left
no gap for a plugin to fill. Time and cost are per run.

| Job | What to type | Result |
|---|---|---|
| Find what a change reaches | "I changed the MoneyInput field (see git diff). Which URLs do I have to open to see every screen that can show it?" | All 23 affected pages of 78, none wrong, 5 of 5 runs. 26 s, $0.50 |
| Check a page in every state | "Check the invoices page in a real browser, in every state a user can meet it in, on a desktop and on a phone. Tell me what is broken or missing. Do not fix anything." | 6 or 7 of 7 planted faults, 5 of 5 runs. 3 min, $0.70. An empty date was the one it missed |
| Keep a walk as a test | "Walk through this in a real browser: create an invoice, find it in the list, mark it paid. Then keep that walk as a Playwright test." | The test passed five replays and caught three planted breaks, 5 of 5 runs. 80 s, $0.37 |
| See it as a newcomer | "Use the app as someone who has never seen it: you run a small agency and want to bill a client. Tell me where a newcomer would get stuck, worst first." | 5 or 6 of 6 planted traps, 5 of 5 runs. 90 s, $0.50 |
| A page with all your components | "Add a development-only page at /__gallery that shows every shared component in every variant, size and state. It should stay useful as we add components." | All components and states, gone in production, new files picked up, 5 of 5 runs. 5 min, $1.30 |
| Motion between lists and pages | "When the filter changes, rows that stay should glide, rows that leave should leave smoothly. The total should grow out of the row into the invoice page and back. No new packages; keyboard, reduced motion and fast clicking must keep working." | All of it worked in Chrome, 5 of 5 runs. 8 min, $1.90 |

Name a port when an app has to run, and say whether source files may change. overseer asks for the
kept walk and the newcomer's pass in every milestone it accepts.

## Worked examples

### 1. A small change, typed straight in

```text
On the Clients index page, sort the table by last contact date, newest first.
Keep the current filters and pagination. Leave the CSV export alone.
Done when tests/Feature/ClientIndexTest.php covers the new order, php artisan test
passes, and /clients shows the new order in the browser.
```

No command. code-architecture's `coding-entry` skill is meant to load here and decide in one
line whether the work stays inline. skill-router tells Claude to load the Laravel and Inertia
skills as files are edited, when the laravel plugin is installed. candor sends the turn back if
it claims "done" with nothing run after the last edit, and ui-ux asks for a browser check when
a `.tsx` or `.vue` file changed.

When the size is unclear, ask for the route first:

```text
/code-architecture:work --explain add a "last contacted" filter and a bulk "assign owner" action to the clients list
```

It prints the lane (quick, spec or program), why, and the steps ahead, and runs nothing.
Drop `--explain` to start. `--lane quick` overrides the pick.

### 2. A vague feature: brainstorm, then cards

```text
/taskmaster:brainstorm a client portal where customers log in, see their invoices and open
support requests. Not sure yet whether it is a separate app or part of the main one.
```

Brainstorm asks one question at a time, explores 2-3 approaches and writes a design doc for
approval. It writes no code until then. On approval it offers to continue into
`/taskmaster:task`, which reads the code, asks batched questions, shows mockups for visual
choices, and writes a spec and task cards under `.cc-artifacts/taskmaster/`. It ends by asking
whether to start execution. [Creating tasks](#creating-tasks) covers each step.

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
verdict, then offers to run them. `/task-runner:run` runs each card's verify command, parks a card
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

For a red CI run, name the PR. It reads the failing job's log through `gh` first:

```text
/debugging:debug CI is red on PR 123
```

### 5. A review

```text
/code-review:review
/security:review app/Http/Controllers/ClientPortal/
```

`/code-review:review` reviews the staged changes, else the working tree against the default
branch, and also takes a path, a branch or a PR number. It loads every installed stack skill
the change touches in one pass and ends with a verdict and an offer to apply the fixes through
task-runner's executor. Add `/security:review` when the change touches auth, uploads or user
input. `/code-review:review --debt` is a different job: it counts skipped tests, suppressions and
old TODOs in the whole repo and compares them with the last baseline.

### 6. Finishing a branch

```text
/git-workflow:finish --to pr
```

It runs the project's full check suite, and a red suite stops it there. On green it runs
`/code-review:review`, a drift check against what was asked and a secret scan, each when its
plugin is installed. It shows the results with the diffstat and the commits, then opens the PR.
The default branch is reached by PR only. `--to` answers the destination question in advance, but
every check still runs, and a critical finding or a confirmed secret stops it and asks. Without
`--to`, the command asks.

### 7. A CRM screen: directions, build, audit

```text
Draft three local directions for the client detail page: contact card, deal history, open tasks
and a notes feed. Real content, no lorem ipsum. No code yet.
```

design-kit's `design` skill draws the directions as numbered artboards on one local page with
adjustment knobs. Pick one, press **Send pick** above the board, and tell Claude to read it. The
word "local" matters: without it, Claude may first offer Claude Code's own `/design`, which
uploads the brief and the project content it uses to claude.ai. Then build the pick:

```text
/ui-ux:build the client detail page from artboard 2, using the existing shadcn components in
resources/js/components/ui. Done when it renders at 375, 768 and 1280 px wide with no console errors.
```

```text
/ui-ux:audit resources/js/pages/clients/show.tsx
/ui-ux:audit http://localhost:8000/pricing
```

The first audit reads the code. The second also renders the page and runs axe on it, when the
project has axe-core and Playwright or Puppeteer. It opens the page signed out, so use it on
pages that need no login. Once several pages exist, `/ui-ux:reuse resources/js`
finds the markup they repeat and turns your picks into shared components.

`/ui-ux:build` hands the work to the `ui-ux-engineer` agent with the shadcn, Tailwind and token
skills. If the app has no theme yet, run `/ui-ux:theme warm slate with an amber accent, dense
tables, light and dark` first; it serves candidate themes on a live preview URL and applies one
only after a yes. `/ui-ux:audit` lists WCAG 2.2 AA violations with fixes.

### 8. A landing page that must not look like a template

```text
/craft-layer:craft a landing page for a CRM aimed at small recruiting agencies. One primary
action: start a free trial.
```

craft-layer chains creative direction, design research, `/ui-ux:theme`, motion choices with
reduced-motion fallbacks, the build, and `/craft-layer:audit`. It asks you to pick the concept,
then keeps going. Add the word `guided` to decide the page section by section, or run
`/craft-layer:sections` on a page whose concept and colours already exist: it settles the choices
and leaves the build to you. `ultra` as the first word turns guided on and buys live research
and a red-team, at a higher cost. It needs ui-ux and ui-libraries installed.

For a few effects and no full redesign, install them one by one:

```text
/craft-layer:motion add reveal counter
```

The code is copied into the project and is yours to edit. `/craft-layer:motion list` shows all of
them.

### 9. An API from an OpenAPI spec

```text
/api-design:review docs/openapi.yaml
/api-design:scaffold docs/openapi.yaml
```

The review checks resource naming, status codes, problem+json errors, pagination and
versioning. Once the spec is approved, scaffold generates Laravel routes, FormRequests, API
Resources and controller actions from it, and shows a diff for a file that already exists. With
no spec yet, describe the endpoints, and the command drafts the contract as a page with example
payloads for you to approve first:

```text
/api-design:review design endpoints to list, create and archive client notes, paginated
```

For a third-party API, check the docs before any code:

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
rounds in a row find nothing new, up to a cap, and costs more. With no flag it picks the depth
itself and says which, so add `--standard` when the cheaper pass is enough.

### 12. A hindsight harvest

```text
/hindsight:harvest 10 since 7 days
```

hindsight's `harvest` skill ranks past transcripts by friction, mines each with a read-only
agent, and proposes CLAUDE.md rules, memory entries, checks and skill ideas. A proposal needs
evidence from at least two sessions, and nothing is applied without approval. The number is how
many transcripts to mine, five when you leave it out. It reads only this project unless asked
for all projects, and only transcripts still on disk. "What keeps going wrong in past sessions?"
starts it too.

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

The report shows what is actually installed, from lockfiles and images. `/devops:init` proposes
a service plan, then writes `docker-compose.yml`, and a `Dockerfile` only when no official image
can run the project. It boots and smoke-tests what it wrote, and never replaces an existing file
without showing a diff. In an empty repo, name the stack:
`/stack-scan:suggest --full --stack laravel,inertia,react`.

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
| command-guard | Blocks commands that destroy data for good (`migrate:fresh`, `DROP DATABASE`, `docker compose down -v`, `git push --force`). Asks before production-facing ones, or a loss git cannot restore. | `CLAUDE_DESTRUCTIVE_GUARD=off`. `deny-only` keeps the blocks and drops the asks; `ask` turns the blocks into asks |
| command-guard | Asks before Claude edits its own settings, hooks or strictness file. | `CC_CONFIG_GUARD=off` |
| secret-scanning | Refuses a file write, or a shell heredoc or `echo` into a file, that carries a high-confidence secret. Warns afterwards when a script run put one on disk. | `CC_SECRET_SCAN=off` |
| secret-scanning | Refuses a commit or push whose added lines hold a secret. | `CC_SECRET_COMMIT_SCAN=off` |
| secret-scanning | Marks a secret typed or pasted into the prompt box and asks before sending it (Claude Code 2.1.291 or newer). | `CC_SECRET_PROMPT=off` |
| secret-scanning | Names a secret that shows up in a tool's output, by its kind and never its value. | `CC_SECRET_OUTPUT_SCAN=off` |
| candor | Sends the turn back when the final message claims "done" with nothing run since the last edit, cites a file line or quote that does not exist, claims to have read files it never opened, or reverses under pushback with no check in between. Also when a manifest changed without its lockfile, or a task run stops before its final checks. | `CC_CANDOR_GATE=warn` or `off` for all of it; `CC_EVIDENCE_GATE`, `CC_COVERAGE_GATE`, `CC_LOCKFILE_GATE` and `TASK_RUNNER_STOP_GATE` for one clause each |
| candor | Adds five working moves before the first edit of a session and of each subagent. | `CC_PREAMBLE=off` |
| ask-ledger | Sends the turn back once when the final message does not account for each new thing the prompt named: as named, substituted, omitted or pending. | `CC_ASK_LEDGER=off` |
| ui-ux | Sends the turn back once when a UI file changed and was not checked in a browser. Only warns when no browser tool is set up. | `CC_UI_CHECK=warn` or `off` |
| ui-ux, taskmaster | Asks before a mockup is published to claude.ai instead of served on your machine, every time, and before the first other HTML page of a session. | `CC_PREVIEW_GUARD=off` |
| ui-ux | Names the default indigo, violet or purple accent when a UI write uses it. | `CC_PALETTE=off` |
| testing | Refuses a skip or only marker added to a test with no reason on its line, and a rewrite that empties a test file. A same-line reason passes. | `CC_PROTECT_TESTS=off` |
| testing | Names test blocks that may not earn their place: no assertions, near-copies, reaching into private members. | `CC_TEST_SHAPE=off` |
| code-review | Refuses a write whose comments restate the code, leave code commented out or pass the density ceiling, and one that replaces code with `// ... existing code ...`. Each at most twice per file, then it only warns. | `CC_COMMENT_GUARD=off`; `CC_ELISION_GUARD=off` |
| code-review | Suggests an independent review once enough unreviewed or sensitive code has changed. | `CC_REVIEW_NUDGE=off` |
| git-workflow | Refuses a commit, merge, tag or PR carrying a `Co-Authored-By: Claude` trailer or a "Generated with Claude Code" line. | `CLAUDE_AI_TRAILER=allow` |
| git-workflow | Asks before `gh pr merge` while the PR's checks are pending or failing. | `CC_MERGE_CHECKS=off` |
| devops | Refuses a GitHub workflow write that hands secrets or a write token to untrusted code, or puts text a stranger can type, such as a PR title, into a `run:` step. | `CC_WORKFLOW_GUARD=off` |
| database | Notes a written migration or script that drops, truncates or mass-deletes data, or takes a risky lock. | `CC_DB_GUARD=off` |
| security | Warns after a write adds a known-dangerous line, such as `eval`, shell-string exec, an empty `$guarded`, `{!! $var !!}`, `v-html` or a secret behind a `VITE_` prefix. | `CC_SECURITY_SCAN=off` |
| debugging | Notes a commit that adds a `[DEBUG-` probe line. Names `/debugging:debug` when a prompt reads like a stuck loop, or fix commits pile up on one file. | `CC_PROBE_GUARD=off`; `CC_REMIND=off` |
| taskmaster | On a work-shaped prompt, asks for one clarifying round before the first edit, or one line on why the task is trivial. An opt-in gate blocks the first code write until then. | `CC_REMIND=off`; the gate is on only with `CC_CLARIFY_GATE=block` |
| taskmaster | Checks each card, index and spec as it is saved, and sends a broken one back to be fixed. | `CC_TASKMASTER_LINT=off` |
| task-runner | Asks one question when a narrow ask turned into a wide change. Notes when a session's subagent dispatches pass 20, then at each doubling. | `CC_DRIFT=off`; `CC_SPAWN_CAP=<number>` or `off` |
| skill-router | Tells Claude to load the matching best-practice skill after a matching file is edited. Claude can still pass it over. | The plugin's own "Reminder hooks" option under `/config`; `CC_REMIND=off` mutes every plugin's |
| api-design | One line to verify current docs first when a prompt asks to build an integration. | `CC_REMIND=off` |
| stack-scan | Refuses `npx skills add` with `--all` or `--global`. Asks before `claude plugin install` with no `--scope`, and before `npm audit fix --force`. | None; disable the plugin |
| design-kit | Says when a pick sent from a design board has not been read yet. | `CC_DESIGN_KIT_PICK=off` |
| plugin-updater | Updates installed plugins in the background, once a day per folder, and reports in one line next session. | `CC_PLUGIN_UPDATER_AUTO=off`; `CC_PLUGIN_UPDATER_HINT=off` also hides the count of outdated ones |

Almost every guard fails open, so a broken install is as quiet as a clean one. `/skill-doctor`
and the read-only checks in `README.md`, "Is any of this actually working?", tell the two apart.
Two guards fail closed: command-guard blocks the call when its script cannot start or times out
(Claude Code 2.1.295 or newer), and secret-scanning refuses the writes it scans when its pattern
file is missing or broken. Turning a guard off is not a fix.

**When nobody is there to answer**, as with `claude -p` or a headless agent, an ask counts as a
refusal. For those runs, keep the blocks and drop the asks in the project's
`.claude/settings.json`:

```json
{ "env": { "CLAUDE_DESTRUCTIVE_GUARD": "deny-only" } }
```

To let one safe command through for good, add a pattern to `.claude/destructive-guard-allow`, one
per line, such as `^php artisan migrate:fresh --env=testing$`. Claude cannot write that file, so
edit it yourself.

## Habits that work

- **Say what "done" means, then let a check prove it.** candor refuses a completion claim when
  nothing ran after the last edit. Naming what was not verified, and the command that would
  verify it, passes.
- **Review before merge.** `/git-workflow:finish` runs `/code-review:review` itself, so run the
  review on its own only when you merge another way. Fix the critical and high findings first.
  git-workflow asks before `gh pr merge` while checks are still out.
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
  for one run, and research's `--ultra` runs extra rounds. Both cost more. `goal-lean` is
  hands-off at the normal cost.
- **Read the cards before a long run.** Reading the index and the `<must-not>` lines is cheaper
  than a run that built the wrong thing. Run `/taskmaster:coverage` after any edit.
- **Put new names that matter in quotes or capitals.** ask-ledger tracks a name such as "Laravel
  Reverb" and makes the final message say what became of it. It skips plain lowercase words,
  quoted phrases longer than three words, and names your repo already contains.
- **Say "local" when a design must stay on your machine.** design-kit then skips the offer to
  draft on claude.ai.
- **Set the comment ceiling if your project wants docblocks.** code-review's hook does not read
  `CLAUDE.md`. Put `COMMENT_DISCIPLINE_CEILING_TENTHS` in the settings `env` block,
  or docblock-heavy files get refused.
- **Run a suspected flake more than five times.** `/testing:flake-hunt --runs 20`: a test that
  fails once in 50 runs almost never shows up in the default five.
