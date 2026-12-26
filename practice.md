# Practice: prompts and plugins

This file is for people who installed the four `ccm-*` plugins and want to know what to type. It
shows example prompts and slash commands, says which command to reach for when, and walks through
[creating tasks](#creating-tasks) and the [common workflows](#workflows). The examples assume a web
app built with Claude Code: Laravel with Inertia, React or Vue, and the CRM and SaaS screens that
come with it. Each plugin's own `README.md` lists every command, option and guide. Still on the old
plugins? [Old and new names](#old-and-new-names) translates.

| Plugin | What it is for |
|---|---|
| `ccm-work` | Plan, build, debug, test, research and ship: from a question to a merged branch |
| `ccm-code` | Review code, and the rules for security, APIs, databases, Docker, Laravel, React, Next.js and React Native |
| `ccm-design` | Screens, themes, landing pages, motion, decks, films and accessibility |
| `ccm-guard` | Works on its own: keeps secrets out, checks claims, points Claude at the right skill |
| `ccm-updater` | Updates the local-scope plugins of the project you open, at every session start |

They work alone, but some steps hand over to another of the four, so install all of them
([how](#13-setting-up-the-plugins)).

Four things to know first. The fourth has [its own part](#claude-asks-you-decide):

- A slash command is written `/<plugin>:<command>`, and it must be the first thing in the
  message. With text before it, nothing runs directly: Claude only reads the name as permission and
  decides for itself.
- Some entries are skills, not commands. A skill loads when the request matches it, so the
  examples mostly ask for those in words. You can also type one, such as `/ccm-design:design`.
- Claude Code has commands of its own called `/debug`, `/design`, `/init`, `/motion`, `/plan`,
  `/resume`, `/review`, `/run`, `/security-review`, `/slides`, `/status`, `/theme` and `/verify`.
  Type the whole name, such as `/ccm-work:debug`, to get the one described here.

### Claude asks, you decide

Every choice that affects you comes to you first: scope, behaviour, design, copy, data, packages,
architecture, deletions and skipped checks. Each question has two to four options that say what you
gain and what it costs, with one marked as recommended and why. With `ccm-work` on, no project file
is written until you have answered a question about the request. For a small fix that is one
question: is this what you meant?

| You want | Say, in the request |
|---|---|
| No questions for this one | "no questions", "just do it" or "you decide" |
| Claude to pick one thing | "you pick the colour": it still asks about the rest |
| A run without you | `--hands-off`, or `goal` after `/ccm-work:task`: see [Hands-off runs](#hands-off-runs) |
| The write block off | `cc_clarify_gate` under `/config`, or `CC_CLARIFY_GATE=off` |

Nobody there to answer? Claude lists its questions and stops. A scheduled job or `claude -p` that
should change files needs one of the first or third row in its prompt.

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

## Which command when

| Job | Reach for | What it does |
|---|---|---|
| Start coding work, size unknown | `/ccm-work:work` | Picks quick (done inline), spec or program, says why, then starts. For a program it prints the `/ccm-work:start` line for you to type. `--explain` prints the route only. |
| A small, clear change | Type it straight in | No command needed. Claude asks one question to confirm it, unless you add "no questions". |
| A vague idea | `/ccm-work:brainstorm` | Shapes the idea into an approved design doc, then hands off to `/ccm-work:task`. It can also end with a recorded "not building" and why. |
| A feature with open questions | `/ccm-work:task` | Batched clarifying questions, mockups for visual choices, a spec, then task cards. See [Creating tasks](#creating-tasks). |
| Check a spec or a card set | `/ccm-work:redteam`, `/ccm-work:coverage` | Hunt a spec for holes. Check that every success criterion has a card, and that no card proves something the spec never asked. |
| Run a set of task cards | `/ccm-work:run` | One card at a time, scope locked, at most three fix cycles per card, full suite at the end. `/ccm-work:dry-run` shows the plan first. |
| One replacement across the whole repo | `/ccm-work:run --sweep <replace every X with Y>` | Lists every place first, aliases and config included, edits in committed batches, and ends when none is left or each one left has a written reason. |
| A whole product over many sessions | `/ccm-work:start` | A milestone roadmap, each milestone on its own branch and in its own clean conversation. `/ccm-work:resume` and `/ccm-work:status` pick it up later. |
| Choose between designs | `/ccm-work:compare` | 2-3 structurally different approaches, a trade-off table, a pick and a kill-trigger. `/ccm-work:opinions` for reworking existing code. |
| Stuck, or about to do something irreversible | `/ccm-work:consult` | A second opinion from an agent that sees only the facts. Advice only. |
| Plan the files before coding | `/ccm-work:plan` | Which files change, what each unit owns, the interfaces. |
| Fix a bug | `/ccm-work:debug` | Reproduce, find the root cause with evidence, then fix. `--diagnose` stops at the cause and changes nothing. |
| Review a change | `/ccm-code:review` | One pass over a diff, path, branch or PR with every installed stack rubric. Severity-sorted findings. |
| Code that is hard to follow or over-built | `/ccm-work:low-cognitive-load <path>` | A readability pass. Add "YAGNI audit" or "SOLID audit" to get that one. |
| Prove that work is finished | `/ccm-work:verify` | Runs the project's tests and lint and gives pass or fail per success criterion, with the command and its output. |
| Ship a branch | `/ccm-work:finish` | Full suite, then a review, a drift check and a secret scan, then PR, keep or discard, with cleanup. Merging locally is offered only when the base is not the default branch. |
| A hotfix while a feature is half done | Ask "do this hotfix in its own worktree" | Gives it a second folder with its own dependencies and a baseline test run. Your unfinished work stays where it is. |
| "Are we done?" | Ask "what's left before I merge?" | The `where-we-stand` skill of ccm-work lists unpushed commits, stashes, worktrees, open PRs and their merge order. |
| Clear out merged branches | `/ccm-work:clean-gone` | Lists local branches whose remote is gone, asks once, skips dirty ones. `--dry-run` only lists. |
| Design a screen before code | `/ccm-design:design`, or ask for "three directions for <screen>" | Draws numbered artboards on one local page. You pick one, press Send pick, and the edits come back. It may first offer Claude Code's own `/design`, which uploads to claude.ai. |
| See a design in your own components | `/ccm-design:in-codebase` | Renders the pick with the project's real components on its dev server, then removes the scratch files. |
| Write down the design system | `/ccm-design:system` | Reads tokens, fonts and components from the repo, a URL or a brand folder. Later designs and decks start from it. |
| Slides or a shareable page | `/ccm-design:slides`, `/ccm-design:artifact` | An HTML deck with speaker notes (PDF and PPTX on request), or one self-contained page. |
| A short product film | `/ccm-design:film` | Storyboard, frames, music and checks for a launch or product video, rendered on your machine. |
| Build a screen | `/ccm-design:build` | Builds or restyles a component or layout with the stack's UI skills. |
| The same markup in many files | `/ccm-design:reuse` | Finds repeated markup in React, Vue, Svelte or Blade, you pick, and it extracts shared components and updates every call site. |
| Animation you own | `/ccm-design:motion-kit` | `list` shows them, `add reveal counter` copies small zero-dependency effects into the project, `tokens` collects scattered durations and easings into tokens. |
| Animate a design | `/ccm-design:motion <Figma link or image>` | A looping page from the exact design, exported as MP4 and GIF. Needs Node with Playwright's Chromium and ffmpeg. |
| A page that must look designed | `/ccm-design:craft` | Creative direction, research, theme, build and motion in one chain. Add `guided` to decide section by section. |
| Theme | `/ccm-design:theme` | Light and dark colour tokens, contrast-checked, on a live preview URL. |
| Accessibility | `/ccm-design:audit` | WCAG 2.2 AA, one line per violation with the fix. Give it a running page's URL to add a rendered axe pass. |
| Every page at every width | Ask "use ccm-design's `in-codebase` skill to check every page of http://localhost:8000" | Walks up to 30 pages at 1440, 768 and 390 px. Reports HTTP and console errors, sideways scroll, broken links and serious accessibility faults. |
| What a change did to a screen | Ask "take ccm-design snapshots of /pricing before and after, then review them" | Before, after and a pixel-difference picture per page on one local page. It measures; you judge. |
| An API you own | `/ccm-code:api-review`, `/ccm-code:scaffold` | Review routes or an OpenAPI spec, or preview the contract of endpoints that do not exist yet. Scaffold Laravel routes, FormRequests, API Resources and controller actions from an approved spec. |
| A third-party API | `/ccm-code:check` | Checks that current official docs back the integration before code is written. |
| Database | Edit the migration, then `/ccm-code:review <path>` | The review loads the SQL rules, plus MariaDB rules when that engine is detected. |
| Security | `/ccm-code:security-audit` | Injection, XSS, CSRF, IDOR and secrets on a diff or path, plus tokens and personal data. `/ccm-guard:scan` sweeps for committed secrets. Before code exists, ask to "threat-model this feature". |
| A customer wants their data deleted or exported | `/ccm-code:security-review GDPR check of <path>` | Personal data, consent, retention, deletion and export. |
| Tests | Ask for the change "test-first" | Red, green, refactor, from the TDD guide in ccm-work's testing skill. The test rubric also runs inside `/ccm-code:review`. |
| Flaky tests | `/ccm-work:flake-hunt` | Repeated runs in fixed and random order, sorted into order-dependent, non-deterministic or broken. |
| Performance | `/ccm-code:resilience-review --concern performance` | Hotspots and cache correctness. A finding without a number is marked suspected; the fix step measures before and after. Other concerns: `failure`, `errors`, `concurrency`, `observability`, `events`. |
| Docker | `/ccm-code:init` | Generates `docker-compose.yml` from the project's manifests, plus a `Dockerfile` when no official image fits, then boots and smoke-tests it. `/ccm-code:devops-review` reviews them and CI. |
| Dependencies | `/ccm-code:audit` | Vulnerabilities, outdated packages and licences, report-only. `/ccm-code:report` shows what is installed. |
| Docs out of date | `/ccm-code:drift` | README claims, changelog gaps, stale examples, dead links. |
| Rollout | Ask "how do we roll this out in stages?" | Flag strategy, exposure stages, rollback trigger and path, from the rollout guide in ccm-work's `approach-deliberation`. |
| Research | `/ccm-work:research` | Parallel web searches, sources ranked, claims attacked, a cited report saved to disk. `--standard` keeps it on the cheaper path. |
| Look back at past sessions | `/ccm-work:harvest` | Mines past transcripts for repeated friction and proposes rules, applied only on approval. |
| Shorter or plainer replies | `/ccm-guard:level` | `lite`, `full` or `ultra` set the length of chat replies; `off` stops. Code and checks are not shortened. |
| See where a run or program stands | `/task-board` | A pane with milestones, cards and what waits on you. It opens by itself when a run starts. Answer a waiting question there while the run goes on. |
| Put work off until a release, a date or a merged PR | Ask "remind me to drop this column after v2.0" | One list per repository. A new session names a row once it is due. A comment such as `TODO: drop once v2.0 is tagged` goes on it by itself. Ask "what did we put off?" to see it. |
| Usage at a glance | `/hud` | A pane with context, rate limits, cost and time. |
| Find your way in a big repo | `/ccm-work:brain` | Prints the codebase map. `/ccm-work:brain index` builds or refreshes it. |
| Find a skill, MCP server or plugin made by others | `/ccm-code:vercel-skills-scout`, or ask "is there a skill people use for Filament?" | Matches skills.sh and a kept list of outside tools to your stack, vets a pick before it goes in, and installs nothing without a yes. |
| Update plugins | Nothing, with `ccm-updater` on; for right now ask "update my plugins" or type `/ccm-updater:update-plugins` | Updates the local-scope plugins of the project you have open. `--dry-run` only lists what is behind. |

## Creating tasks

A task here is a **card**: one Markdown file that a fresh session can carry out without this
conversation. `/ccm-work:task` writes the cards and `/ccm-work:run` runs them. Everything lands in
one folder, which belongs in your `.gitignore`:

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
| A rough idea | `/ccm-work:brainstorm <idea>` | An approved design doc, then the offer to continue into cards |
| A goal with open questions | `/ccm-work:task <description>` | Questions, a spec, then cards |
| A design or spec you wrote | `/ccm-work:task <path to the file>` | The same, asking only about what the file leaves open |
| A bug that touches auth, money or stored data | `/ccm-work:debug --diagnose <symptom>`, then `/ccm-work:task` with the diagnosis | A proven cause first, then cards. Without `--diagnose`, it also applies its fix |
| A few small jobs, already decided | `/ccm-work:run` with the list in the message | The jobs run one at a time, with no cards written |
| A whole product | `/ccm-work:start <product>` | A roadmap, with a card set for each larger milestone |
| No idea which | `/ccm-work:work --explain <ask>` | The route and why, with nothing started |

### Write the request

One deliverable per run. Say who needs it and why, name the limits that matter, point at the
code to copy, and say what is out of scope. Leave the rest to the questions.

```text
/ccm-work:task Let sales staff export the clients list to CSV, with the filters they have on
screen. They paste it into a monthly report. Some accounts have 80,000 clients, so it must not
time out. Follow the invoices export if it fits. Out of scope: Excel files, scheduled exports.
Done when the CSV has the same rows as the filtered list.
```

Too thin: `/ccm-work:task add export`. It works, but you pay for it in questions. Too much:
naming the classes, the queue and the file layout. Those get settled with the code in view.

### What you will be asked

1. **The detail level.** *Guided* cards fix the goal, the limits and the checks, and the worker
   picks the implementation. *Exact* cards prescribe the edits. Take exact for money, auth,
   stored data and public APIs, guided for most other work.
2. **The open questions**, in batches, each with options, what each costs, and one recommended.
   Known bugs of what you are building, such as a double submit or an empty list, are asked here
   too. What you leave unanswered stays open, and no cards are cut on it.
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
<skill name="ccm-code:laravel-best-practices"/>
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
/ccm-work:coverage .cc-artifacts/taskmaster/tasks/2026-12-20-clients-export/
/ccm-work:redteam .cc-artifacts/taskmaster/specs/2026-12-20-clients-export.md
```

Run `/ccm-work:coverage` after any change to the set. It finds a success criterion that lost
its card, and a card that proves something nobody asked for. When the goal itself changes, say
so and let Claude change the spec first: cards that disagree with their spec are drift.

### Run the cards

| You want | Type |
|---|---|
| See the order and what can run in parallel | `/ccm-work:dry-run <index>`. It then asks how to run it |
| Run the set | `/ccm-work:run <index>`; with no argument it asks which set when several are open |
| Pick up where a run stopped | The same command again, on the same branch |
| Run a single card in a fresh session | `claude "$(cat <folder>/02-*.md)"` in the shell, then ask Claude to mark the card done in the index |
| Skip the start questions | Add the answers: `--branch <name>` or `--stay`, `--per-card`, `--tracks` |
| A reviewer on every card as well as at the end | `/ccm-work:run <index> --per-card`, on a set that has not started |
| Independent milestones side by side | `/ccm-work:run <index> --tracks` |
| A few small jobs with no cards | `/ccm-work:run` and the list, as below |

```text
/ccm-work:run
1. Rename "Customer" to "Client" in the sidebar and breadcrumbs. Check: ClientNavTest passes.
2. Add a phone column to the clients table. Check: ClientIndexTest covers it.
3. Sort the deals list by close date. Check: DealIndexTest covers the order.
```

A run starts with one round of questions: which branch, one review at the end or one per card,
and one after the other or side by side.

The index's Status column is the only progress record: `pending`, `in_progress`, `done`,
`parked`, `blocked` or `skipped`. A parked card carries its reason, and the failing output when
its fixes failed. A parked card counts as closed, so a new run does not retry it by itself. Fix
what it names, then pick "Retry parked tasks now" at the end of the run, or run the set again and
say which card to retry.

### Hands-off runs

The first word after `/ccm-work:task`, `brainstorm`, `coverage` or `redteam` changes the run:

| First word | Questions | Cost |
|---|---|---|
| none | Asked | Standard |
| `ultra` | Asked | Higher: stronger reviewers, and a red-team every time |
| `goal-lean` | Answered for you and logged | Standard |
| `goal` | Answered for you and logged | Higher, as `ultra` |

```text
/ccm-work:task goal-lean Add a "last contacted" filter to the clients list. Follow the status filter.
```

A hands-off run goes through to a green test suite and stops there. It never merges or opens a
PR. It is hands-off only in the request where you typed the word: running the same cards in a
later session asks you once whether to go on that way. Every answer it picked is in `.cc-artifacts/taskmaster/goal-ledger-<slug>.md`: read that
before the diff.

## Workflows

Each row is a chain. Every step also works alone, and most end by offering the next one.
`/ccm-work:run` asks for a branch when you start it on the default one. For other work, make the
branch first: `/ccm-work:finish` stops when the work sits on the default branch.

| Workflow | Steps |
|---|---|
| Small change | Type it in → `/ccm-code:review` when it matters → commit |
| Feature | `/ccm-work:task` → `/ccm-work:run` → `/ccm-work:finish` |
| Unclear feature | `/ccm-work:brainstorm` → `/ccm-work:task` → `/ccm-work:run` → `/ccm-work:finish` |
| Bug | `/ccm-work:debug` → regression test → `/ccm-work:finish` |
| Red CI | `/ccm-work:debug CI is red on PR 123` → fix → push |
| Screen | `/ccm-design:system` once → `/ccm-design:design` → `/ccm-design:build` → `/ccm-design:audit` → `/ccm-design:reuse` once a few pages exist |
| New API | `/ccm-code:api-review <the endpoints you want>` → approve the contract, pick "Stop here" → `/ccm-code:scaffold <the approved page>` → `/ccm-code:review` |
| Third-party integration | `/ccm-code:check <library>`, pick "Stop here" → `/ccm-work:task` → `/ccm-work:run` → `/ccm-code:resilience-review --concern failure` |
| Change to a big table | Ask for "expand, migrate, contract, with a rollback" → `/ccm-code:review <migration>` → ask for a staged rollout plan |
| Whole product | `/ccm-work:start <product>` → `/ccm-work:status` any time → after each milestone, pick a clean conversation, or `/ccm-work:resume` in a later session → you merge each milestone's branch |
| Rework of old code | `/ccm-work:opinions`, and answer its question with your pick plus "write cards for it with /ccm-work:task" → `/ccm-work:run` |
| Risky release | `/ccm-code:security-audit` → ask for a staged rollout plan → `/ccm-work:finish --to pr` |
| Review comments on a PR | Ask "go through the open review comments on PR 123" → fixes → you approve the replies |
| Several PRs into one | Ask "combine PRs 12, 13 and 14 into one PR" |
| New repo | `/ccm-code:report` → `/ccm-code:init` when it needs Docker → `/ccm-work:brain index` |
| Monthly upkeep | `/ccm-code:audit` → `/ccm-code:review --debt` → `/ccm-code:drift repo` → `/ccm-work:clean-gone` → `/ccm-work:harvest` |

## Jobs that need no plugin

Claude does these well on its own, once asked. Each prompt below was run five times on a small
test app on 2026-12-20 with every plugin switched off (Opus 5.5, one wording and one app each;
shortened here), and left no gap for a plugin to fill. Time and cost are per run.

| Job | What to type | Result |
|---|---|---|
| Find what a change reaches | "I changed the MoneyInput field (see git diff). Which URLs do I have to open to see every screen that can show it?" | All 23 affected pages of 78, none wrong, 5 of 5 runs. 26 s, $0.50 |
| Check a page in every state | "Check the invoices page in a real browser, in every state a user can meet it in, on a desktop and on a phone. Tell me what is broken or missing. Do not fix anything." | 6 or 7 of 7 planted faults, 5 of 5 runs. 3 min, $0.70. An empty date was the one it missed |
| Keep a walk as a test | "Walk through this in a real browser: create an invoice, find it in the list, mark it paid. Then keep that walk as a Playwright test." | The test passed five replays and caught three planted breaks, 5 of 5 runs. 80 s, $0.37 |
| See it as a newcomer | "Use the app as someone who has never seen it: you run a small agency and want to bill a client. Tell me where a newcomer would get stuck, worst first." | 5 or 6 of 6 planted traps, 5 of 5 runs. 90 s, $0.50 |
| A page with all your components | "Add a development-only page at /__gallery that shows every shared component in every variant, size and state. It should stay useful as we add components." | All components and states, gone in production, new files picked up, 5 of 5 runs. 5 min, $1.30 |
| Motion between lists and pages | "When the filter changes, rows that stay should glide, rows that leave should leave smoothly. The total should grow out of the row into the invoice page and back. No new packages; keyboard, reduced motion and fast clicking must keep working." | All of it worked in Chrome, 5 of 5 runs. 8 min, $1.90 |

Name a port when an app has to run, and say whether source files may change. `/ccm-work:start`
programs ask for the kept walk when Playwright or Pest's browser plugin is installed, and for the
newcomer's pass when a milestone changes how a user gets something done.

## Worked examples

### 1. A small change, typed straight in

```text
On the Clients index page, sort the table by last contact date, newest first.
Keep the current filters and pagination. Leave the CSV export alone.
Done when tests/Feature/ClientIndexTest.php covers the new order, php artisan test
passes, and /clients shows the new order in the browser.
```

No command. ccm-work's `coding-entry` skill is meant to load here and decide in one line whether
the work stays inline. ccm-guard names the skills that fit the repo when the session starts, and
points at the Laravel and Inertia ones as files are edited. It sends the turn back if it claims
"done" with nothing run after the last edit, and ccm-design asks for a browser check when a `.tsx`
or `.vue` file changed.

When the size is unclear, ask for the route first:

```text
/ccm-work:work --explain add a "last contacted" filter and a bulk "assign owner" action to the clients list
```

It prints the lane (quick, spec or program), why, and the steps ahead, and runs nothing.
Drop `--explain` to start. `--lane quick` overrides the pick.

### 2. A vague feature: brainstorm, then cards

```text
/ccm-work:brainstorm a client portal where customers log in, see their invoices and open
support requests. Not sure yet whether it is a separate app or part of the main one.
```

Brainstorm asks one question at a time, explores 2-3 approaches and writes a design doc for
approval. It writes no code until then. On approval it offers to continue into
`/ccm-work:task`, which reads the code, asks batched questions, shows mockups for visual
choices, and writes a spec and task cards under `.cc-artifacts/taskmaster/`. It ends by asking
whether to start execution. [Creating tasks](#creating-tasks) covers each step.

A clear feature can skip brainstorm and go straight to the pipeline:

```text
/ccm-work:task Add CSV export to the orders page. Users export the current filtered view
with a date range. Large order sets must work. Follow the existing export pattern if one exists.
```

### 3. Running the cards

```text
/ccm-work:dry-run .cc-artifacts/taskmaster/tasks/<date>-client-portal/00-INDEX.md
/ccm-work:run .cc-artifacts/taskmaster/tasks/<date>-client-portal/00-INDEX.md
```

`/ccm-work:dry-run` prints dependency levels, parallel groups and an inline-or-subagents
verdict, then offers to run them. `/ccm-work:run` runs each card's verify command, parks a card
after three failed fix cycles, reviews the whole range at the close, and completes only when
the full suite passes. It then offers a PR, a local merge, keeping the branch or stopping,
through `/ccm-work:finish`. Keep ccm-guard installed beside it: its Stop gate is what holds a run
to that close. With no argument, `/ccm-work:run` picks the newest card index.

### 4. A bug

```text
/ccm-work:debug Saving a client with no company fails with SQLSTATE[23000]: Column
'company_id' cannot be null. It started after yesterday's migration. Clients without a
company must stay allowed.
```

It reproduces first, reads the first error, and tests one hypothesis at a time, in its `debugger`
agent unless one read settles it. The reproduction is meant to become a
regression test, and after three failed fixes it stops and questions the diagnosis instead of
trying a fourth. With no argument it debugs the latest failure in the conversation.

For a red CI run, name the PR. It reads the failing job's log through `gh` first:

```text
/ccm-work:debug CI is red on PR 123
```

### 5. A review

```text
/ccm-code:review
/ccm-code:security-audit app/Http/Controllers/ClientPortal/
```

`/ccm-code:review` reviews the staged changes, else the working tree against the default branch,
and also takes a path, a branch or a PR number. It loads every installed stack skill the change
touches in one pass and ends with a verdict and an offer to apply the fixes through ccm-work's
executor. A change to auth, uploads or user input gets the security rules in the same pass; run
`/ccm-code:security-audit` for a deeper look at that part alone. `/ccm-code:review --debt` is a
different job: it counts skipped tests, suppressions and old TODOs in the whole repo and compares
them with the last baseline.

### 6. Finishing a branch

```text
/ccm-work:finish --to pr
```

It runs the project's full check suite, and a red suite stops it there. On green it runs
`/ccm-code:review`, a drift check against what was asked and a secret scan, each when its
plugin is installed. It shows the results with the diffstat and the commits, then opens the PR.
The default branch is reached by PR only. `--to` answers the destination question in advance, but
every check still runs, and a critical finding or a confirmed secret stops it and asks. Without
`--to`, the command asks.

### 7. A CRM screen: directions, build, audit

```text
Draft three local directions for the client detail page: contact card, deal history, open tasks
and a notes feed. Real content, no lorem ipsum. No code yet.
```

ccm-design's `design` skill draws the directions as numbered artboards on one local page with
adjustment knobs. Pick one, press **Send pick** above the board, and tell Claude to read it. The
word "local" matters: without it, Claude may first offer Claude Code's own `/design`, which
uploads the brief and the project content it uses to claude.ai. Then build the pick:

```text
/ccm-design:build the client detail page from artboard 2, using the existing shadcn components in
resources/js/components/ui. Done when it renders at 375, 768 and 1280 px wide with no console errors.
```

```text
/ccm-design:audit resources/js/pages/clients/show.tsx
/ccm-design:audit http://localhost:8000/pricing
```

The first audit reads the code. The second also renders the page and runs axe on it, when the
project has axe-core and Playwright or Puppeteer. It opens the page signed out, so use it on
pages that need no login. Once several pages exist, `/ccm-design:reuse resources/js`
finds the markup they repeat and turns your picks into shared components.

`/ccm-design:build` hands the work to the `ui-ux-engineer` agent with the shadcn, Tailwind and token
skills. If the app has no theme yet, run `/ccm-design:theme warm slate with an amber accent, dense
tables, light and dark` first; it serves candidate themes on a live preview URL and applies one
only after a yes. `/ccm-design:audit` lists WCAG 2.2 AA violations with fixes.

### 8. A landing page that must not look like a template

```text
/ccm-design:craft a landing page for a CRM aimed at small recruiting agencies. One primary
action: start a free trial.
```

It chains creative direction, design research, `/ccm-design:theme`, motion choices with
reduced-motion fallbacks, the build, and `/ccm-design:craft-audit`. It asks you to pick the concept,
then keeps going. Add the word `guided` to decide the page section by section, or run
`/ccm-design:sections` on a page whose concept and colours already exist: it settles the choices
and leaves the build to you. `ultra` as the first word turns guided on and buys live research
and a red-team, at a higher cost.

For a few effects and no full redesign, install them one by one:

```text
/ccm-design:motion-kit add reveal counter
```

The code is copied into the project and is yours to edit. `/ccm-design:motion-kit list` shows all of
them.

### 9. An API from an OpenAPI spec

```text
/ccm-code:api-review docs/openapi.yaml
/ccm-code:scaffold docs/openapi.yaml
```

The review checks resource naming, status codes, problem+json errors, pagination and
versioning. Once the spec is approved, scaffold generates Laravel routes, FormRequests, API
Resources and controller actions from it, and shows a diff for a file that already exists. With
no spec yet, describe the endpoints, and the command drafts the contract as a page with example
payloads for you to approve first:

```text
/ccm-code:api-review design endpoints to list, create and archive client notes, paginated
```

For a third-party API, check the docs before any code:

```text
/ccm-code:check stripe subscriptions
```

It finds the installed SDK version in the lockfile and checks the code against current docs.
When it finds no docs, it asks for a URL instead of writing from memory.

### 10. A whole product over many sessions

```text
/ccm-work:start "Build a CRM for a small sales team: clients, deals in a pipeline, and
follow-up tasks with reminders"
```

It inventories the project and the installed plugins, asks until nothing that affects you is open,
and shows you a charter and a milestone roadmap to approve. Then it delivers each milestone on its own branch: through
`/ccm-work:task` and `/ccm-work:run`, or with one worker when the milestone is small. A milestone
with a screen closes only after a browser walk at 375, 768 and 1280 px with a clean console, so
install a browser tool such as the official `playwright` plugin. After each milestone it asks
whether to start the next one in a clean conversation; the roadmap, decisions and findings are in
files, so nothing you agreed on is lost. In a later session, `/ccm-work:resume` continues and
`/ccm-work:status` prints the board. It never merges or opens a PR itself. In a brand-new project, open one throwaway session (or run `/reload-plugins`) before
`/ccm-work:start`, so the project's plugins are loaded.

To let it run while you are away, end the line with `--hands-off --budget-tokens 5000000`. It takes
its own answers, writes each one down as ASSUMED, and goes from milestone to milestone with nobody
typing. Keep that terminal open and use auto mode, or it stops at the first permission question.

### 11. A research question

```text
/ccm-work:research Laravel Reverb vs Pusher vs Ably for live notifications in a
multi-tenant SaaS: pricing model, connection limits, self-hosting
```

It runs parallel web searches, ranks sources by where they come from, and tries to refute
each key claim before it is used. The report lands inline and in
`.cc-artifacts/ultra-deep-research/<topic>-<date>.md`, with confidence per section, a ledger
of sources that disagree, and what it could not verify. `--ultra` keeps going until two
rounds in a row find nothing new, up to a cap, and costs more. With no flag it picks the depth
itself and says which, so add `--standard` when the cheaper pass is enough.

### 12. Learning from past sessions

```text
/ccm-work:harvest 10 since 7 days
```

The `harvest` skill ranks past transcripts by friction, mines each with a read-only
agent, and proposes CLAUDE.md rules, memory entries, checks and skill ideas. A proposal needs
evidence from at least two sessions, and nothing is applied without approval. The number is how
many transcripts to mine, five when you leave it out. It reads only this project unless asked
for all projects, and only transcripts still on disk. "What keeps going wrong in past sessions?"
starts it too.

### 13. Setting up the plugins

In a shell, once per project folder:

```bash
claude plugin marketplace add galaykos/cc-marketplace
for p in work code design guard; do claude plugin install ccm-$p@cc-plugins-marketplace --scope local; done
```

And once per machine, so that each project you open keeps its plugins current:

```bash
claude plugin install ccm-updater@cc-plugins-marketplace --scope user
```

`--scope local` means this folder only; `--scope user` means every project on this machine. Before
Claude Code 2.1.339, run `/reload-plugins` in open sessions. Turn the old plugins off in the same
folder first, or every hook runs twice: `README.md`, "The four `ccm-*` plugins", has the command.

Two settings can matter, both in `~/.claude/settings.json`:

- **Outside auto mode**, Claude Code asks before each read of a plugin's guide, and `claude -p`
  refuses it. This allows it:
  `"permissions": { "allow": ["Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"] }`.
- **On a 200k context window**, Claude Code keeps every skill's name in view but drops the
  descriptions of the ones you use least. In this repository's one test Claude still picked the
  right skill as often by name alone, so change it only when a skill you expect does not load:
  `"skillListingBudgetFraction": 0.08` keeps them all, for about 8,000 tokens of context.

In a repo seen for the first time, two commands help:

```text
/ccm-code:report
/ccm-code:init
```

The report shows what is actually installed, from lockfiles and images. `/ccm-code:init` proposes
a service plan, then writes `docker-compose.yml`, and a `Dockerfile` only when no official image
can run the project. It boots and smoke-tests what it wrote, and never replaces an existing file
without showing a diff.

## Hooks that act on their own

Hooks run on events: a prompt, a file write, a shell command, the end of a turn. These are the
ones a user will notice. Each switch is an environment variable: set it in the shell before
starting Claude Code, or in the `env` block of the project or user `settings.json`. Most also
have an option under `/config`. Putting one in front of a
single command does not work. `CC_REMIND=off` mutes
every reminder hook of the four at once. Each plugin's own `README.md` lists all its options and
everything that can stop a tool call or a turn.

| Plugin | What it stops or says | Off switch |
|---|---|---|
| ccm-guard | Refuses a file write, or a shell heredoc or `echo` into a file, that carries a high-confidence secret. Warns afterwards when a script run put one on disk. | `CC_SECRET_SCAN=off` |
| ccm-guard | Refuses a commit or push whose added lines hold a secret. | `CC_SECRET_COMMIT_SCAN=off` |
| ccm-guard | Marks a secret typed or pasted into the prompt box and asks before sending it (Claude Code 2.1.291 or newer). | `CC_SECRET_PROMPT=off` |
| ccm-guard | Names a secret that shows up in a tool's output, by its kind and never its value. | `CC_SECRET_OUTPUT_SCAN=off` |
| ccm-guard | Sends the turn back when the final message claims "done" with nothing run since the last edit, cites a file line or quote that does not exist, claims to have read files it never opened, or reverses under pushback with no check in between. Also when a manifest changed without its lockfile, or a task run stops before its final checks. | `CC_CANDOR_GATE=warn` or `off` for all of it; `CC_EVIDENCE_GATE`, `CC_COVERAGE_GATE`, `CC_LOCKFILE_GATE` and `TASK_RUNNER_STOP_GATE` for one clause each |
| ccm-guard | Adds six working moves, asking you first among them, before the first edit of a session and of each subagent. | `CC_PREAMBLE=off` |
| ccm-guard | Sends the turn back once when the final message does not account for each new thing the prompt named: as named, substituted, omitted or pending. A swap or a cut counts only with your yes. |
| ccm-guard | Asks before a write, command or dispatch that does less than you named for a reason you never gave, such as a made-up mascot "to be safe". | `CC_AVERT=notify` or `off` | `CC_ASK_LEDGER=off` |
| ccm-guard | Tells Claude to load the matching best-practice skill after a matching file is edited. Claude can still pass it over. | The plugin's own "Reminder hooks" option under `/config`; `CC_REMIND=off` mutes every plugin's |
| ccm-updater | Updates the local-scope plugins of the project you open, in the background at every session start, and says in one line next time how many it updated. | `CC_PLUGIN_UPDATER_AUTO=off` |
| ccm-guard | Names, when a session starts, the skills that fit the repo, and asks Claude to check the skill list before it answers a question too. | None; disable the plugin |
| ccm-guard | Has the first reply to a work request open with a `Reading:` line that restates the ask and says what is still open, followed by the questions, and sends it back once when either is missing. | `CC_ASK_LEDGER_READING=off` |
| ccm-work | Refuses a skip or only marker added to a test with no reason on its line, and a rewrite that empties a test file. A same-line reason passes. | `CC_PROTECT_TESTS=off` |
| ccm-work | Names test blocks that may not earn their place: no assertions, near-copies, reaching into private members. | `CC_TEST_SHAPE=off` |
| ccm-work | Refuses a commit, merge, tag or PR carrying a `Co-Authored-By: Claude` trailer or a "Generated with Claude Code" line. | `CLAUDE_AI_TRAILER=allow` |
| ccm-work | Asks before `gh pr merge` while the PR's checks are pending or failing. | `CC_MERGE_CHECKS=off` |
| ccm-work | Notes a commit that adds a `[DEBUG-` probe line. Names `/ccm-work:debug` when a prompt reads like a stuck loop, or fix commits pile up on one file. | `CC_PROBE_GUARD=off`; `CC_REMIND=off` |
| ccm-work | Refuses every write to a project file until you have answered a question about the request, said "no questions", or typed a hands-off mode. Subagents are held too. | `CC_CLARIFY_GATE=off` |
| ccm-work | On a work-shaped prompt, tells Claude to put its reading and every open choice to you first: one batch for a small ask, rounds for a large one. | `CC_REMIND=off` |
| ccm-work | Checks each card, index and spec as it is saved, and sends a broken one back to be fixed. | `CC_TASKMASTER_LINT=off` |
| ccm-work | Asks one question when a narrow ask turned into a wide change. Notes a session's 20th subagent dispatch (in a run, 3 per card when that is more), then each doubling. | `CC_DRIFT=off`; `CC_SPAWN_CAP=<number>` or `off` |
| ccm-work | On a prompt to build or redesign a site, landing page or app, names the taste and intent questions to ask first, and sends back once a question batch that asks only technical picks. | `CC_INTAKE=off` |
| ccm-work | Sends a design, visual or copy prompt for a subagent back once when it lacks your words, the audience, a reference or a checkable end. | `CC_DISPATCH_LINT=off` |
| ccm-work | Clears the conversation before a milestone of a program and starts it: by itself with `--hands-off`, from the first one on, else when you pick it. Asks a hands-off milestone that stops half way to go on, at most five times without progress. Anything you type, and Esc, ends both. | `CC_RELAY=off` |
| ccm-work | Sends one notification when a card starts to wait on a question from you. | `CC_TASK_BOARD=off` |
| ccm-work | Names at the session start the put-off work that is due now, and again after a week while it is. | `CC_LATER=off` |
| ccm-code | Refuses a write whose comments restate the code, leave code commented out or pass the density ceiling, and one that replaces code with `// ... existing code ...`. Each at most twice per file, then it only warns. | `CC_COMMENT_GUARD=off`; `CC_ELISION_GUARD=off` |
| ccm-code | Suggests an independent review once enough unreviewed or sensitive code has changed. | `CC_REVIEW_NUDGE=off` |
| ccm-code | Refuses a GitHub workflow write that hands secrets or a write token to untrusted code, or puts text a stranger can type, such as a PR title, into a `run:` step. | `CC_WORKFLOW_GUARD=off` |
| ccm-code | Notes a written migration or script that drops, truncates or mass-deletes data, or takes a risky lock, and tells Claude to ask you about it. | `CC_DB_GUARD=off` |
| ccm-code | Warns after a write adds a known-dangerous line, such as `eval`, shell-string exec, an empty `$guarded`, `{!! $var !!}`, `v-html` or a secret behind a `VITE_` prefix. | `CC_SECURITY_SCAN=off` |
| ccm-code | One line to verify current docs first when a prompt asks to build an integration. | `CC_REMIND=off` |
| ccm-code | Refuses `npx skills add` with `--all` or `--global`. Asks before `claude plugin install` with no `--scope`, and before `npm audit fix --force`. | None; disable the plugin |
| ccm-code | Asks before `expo prebuild` would wipe native folders with uncommitted work. | None; disable the plugin |
| ccm-design | Sends the turn back once when a UI file changed and was not checked in a browser. Only warns when no browser tool is set up. | `CC_UI_CHECK=warn` or `off` |
| ccm-design | Names the default indigo, violet or purple accent when a UI write uses it. | `CC_PALETTE=off` |
| ccm-design | Says when a pick sent from a design board has not been read yet. | `CC_DESIGN_KIT_PICK=off` |
| ccm-design | While a site is being built, sends back once the first deploy, CI or schema write made before any screenshot was looked at. | `CC_LOOK_FIRST=off` |
| ccm-design, ccm-work | Asks before a page from the mockups folder is published to claude.ai instead of served on your machine, every time. | `CC_PREVIEW_GUARD=off` |

Almost every guard fails open, so a broken install is as quiet as a clean one. `/skill-doctor`
and the read-only checks in `README.md`, "Is any of this actually working?", tell the two apart.
Three do not. ccm-work sends a card back when its lint crashes, and while a `/ccm-work:start`
program is open it refuses a subagent whose model it cannot read. ccm-guard refuses the writes it
scans for secrets when its pattern file is missing or broken. Turning a guard off is not a fix.

**When nobody is there to answer**, as with `claude -p` or a headless agent, an ask counts as a
refusal, and a request that would change files ends in questions unless its prompt says "no
questions" or carries a hands-off mode.

**Destructive shell commands** are not a plugin's job here. Auto mode blocks most of them, and
`README.md`, "Block destructive commands in your settings", has the deny rules to paste for the ones
that must never run.

## Habits that work

- **Say what "done" means, then let a check prove it.** ccm-guard refuses a completion claim when
  nothing ran after the last edit. Naming what was not verified, and the command that would
  verify it, passes.
- **Review before merge.** `/ccm-work:finish` runs `/ccm-code:review` itself, so run the
  review on its own only when you merge another way. Fix the critical and high findings first.
  ccm-work asks before `gh pr merge` while checks are still out.
- **Run the full checks before finishing a branch.** `/ccm-work:finish` runs the whole
  suite and stops on red. It offers no destination for broken work.
- **Look at UI changes in a browser.** Render the page at 375, 768 and 1280 px and read the
  console. ccm-design's Stop check asks for this, and a `/ccm-work:start` program accepts no screen
  milestone without it.
- **Reproduce before fixing.** After three failed fixes, stop and question the diagnosis
  rather than try a fourth. `/ccm-work:debug` works that way.
- **Check what exists before building.** For a generic capability (auth, queues, CSV, payments),
  the build-vs-buy guide in ccm-work's `approach-deliberation` looks for a library first. For a
  third-party API, `/ccm-code:check` reads the current docs before code is written.
- **Measure before optimising.** `/ccm-code:resilience-review --concern performance` wants a
  number before and after the change, not a guess.
- **One deliverable per `/ccm-work:task` run, and a boost only when the stakes justify it.** Two
  goals in one run share one question list. `ultra` and `goal` raise model and effort for one run,
  and research's `--ultra` runs extra rounds. Both cost more. `goal-lean` is hands-off at the
  normal cost.
- **Read the cards before a long run.** Reading the index and the `<must-not>` lines is cheaper
  than a run that built the wrong thing. Run `/ccm-work:coverage` after any edit.
- **Put new names that matter in quotes or capitals.** ccm-guard tracks a name such as "Laravel
  Reverb" and makes the final message say what became of it. It skips plain lowercase words,
  quoted phrases longer than three words, and names your repo already contains.
- **Say "local" when a design must stay on your machine.** ccm-design then skips the offer to
  draft on claude.ai.
- **Set the comment ceiling if your project wants docblocks.** ccm-code's hook does not read
  `CLAUDE.md`. Put `COMMENT_DISCIPLINE_CEILING_TENTHS` in the settings `env` block,
  or docblock-heavy files get refused.
- **Run a suspected flake more than five times.** `/ccm-work:flake-hunt --runs 20`: a test that
  fails once in 50 runs almost never shows up in the default five.

## Old and new names

The part after the colon stays the same for most commands. Only the plugin name changes:

| Old plugins | Now |
|---|---|
| taskmaster, task-runner, overseer, approaches, code-architecture, git-workflow, debugging, testing, brain, hindsight, ultra-deep-research | `ccm-work` |
| code-review, security, resilience, api-design, database, devops, laravel, web-dev, stack-scan | `ccm-code` |
| ui-ux, ui-libraries, craft-layer, design-kit | `ccm-design` |
| secret-scanning, candor, ask-ledger, skill-router, session-hud | `ccm-guard` |
| plugin-updater | `ccm-updater` |

These changed more than that:

| Old | Now |
|---|---|
| `/security:review` | `/ccm-code:security-audit` |
| `/api-design:review` | `/ccm-code:api-review` |
| `/devops:review` | `/ccm-code:devops-review` |
| `/resilience:review` | `/ccm-code:resilience-review` |
| `/task-runner:plan` | `/ccm-work:dry-run` |
| `/craft-layer:audit` | `/ccm-design:craft-audit` |
| `/craft-layer:motion` | `/ccm-design:motion-kit` |
| `/approaches:pattern`, `/approaches:rollout` | Ask in words: "which pattern fits here", "how do we roll this out in stages" |
| `/code-architecture:solid`, `/code-architecture:yagni` | Ask in words: "check this against SOLID", "is this over-engineered" |
| `/testing:tdd`, `/git-workflow:worktree-isolation`, `/security:data-privacy`, `/ui-libraries:mui-best-practices` and 13 more old skills | Guides now. Ask in words, or type the skill that holds them, such as `/ccm-work:testing-best-practices`: "Guides" in each plugin's `README.md` |
| `/stack-scan:plugin-scout` | `/ccm-code:vercel-skills-scout` |
| `/stack-scan:suggest`, `/all-plugins:install`, `/all-plugins:uninstall` | Gone: there are only four to install |
