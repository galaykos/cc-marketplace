# taskmaster

Task clarification that starts by asking you questions. It asks them in batches,
working through a list of what is still unclear (the ambiguity ledger). Visual
decisions get theme-aware shell mockups on a single always-live preview URL. They
render in the project's own colors when it can detect them, with compare modes and
tradeoff callouts. You choose once per session: full mockups, ASCII only, or none.
Then it writes a spec and task cards, each one runnable as a single prompt.

**Not sure where to start? Start with `/work <what you want done>`** (or `/code-architecture:work`): it sends work that needs a spec here and does small changes inline.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install taskmaster@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `/taskmaster:task <description>` | Run the full pipeline: interrogate → spec → task cards |
| `/taskmaster <description>` | Shorthand alias for the same pipeline |
| `/taskmaster:brainstorm <idea>` | Upstream of the pipeline: shape a fuzzy idea into an approved design doc (one question at a time, 2–3 explored approaches, sectional approval), then hand off to `/taskmaster:task`. It can also end with a recorded "not building" and its reason |
| `/taskmaster:redteam [spec]` | Run the spec red-team on its own: a blind adversary attacks a frozen spec, and each hole is amended, accepted or dismissed |
| `/taskmaster:coverage [cards]` | Run the coverage check on its own: every success criterion has a card, no card proves what the spec never asked |

Run it with a one-paragraph task description:

```bash
/taskmaster Add CSV export to the orders page with date-range filtering
```

Without arguments it asks for a description first. The pipeline then:

1. Runs the stack-scan inventory first when that plugin is installed, so
   constraints come from lockfiles instead of guesses
2. Dispatches the context-scout agent to scan the codebase before asking you anything
3. Asks batched clarifying questions until every item in the ambiguity ledger is
   resolved. Round 1 always asks the detail level (Guided: the worker picks the
   implementation; Exact: cards prescribe the edits) and lists the known bugs of what
   the task builds (a form's double submit, a list's empty state) as rows with
   recommended defaults, so each becomes a success criterion. Choices between options that look or flow differently are decided via
   shell-based mockups on a live preview URL — built from a shipped template with
   a sticky decision header, side-by-side/stacked/flip compare modes, and numbered
   callouts pairing tradeoff bullets to mockup regions, rendered in the project's
   own theme tokens when context-scout detects them (the first option, `Project`,
   of the page's Palette switcher, beside `Neutral`). A layout choice shows 3
   directions by default, all restyled at once by the page's palette, style and
   type switchers (see The mockup page below). Context-scout's visual-surface
   report decides what counts as visual,
   and a one-time fidelity question (full mockups / ASCII only / none) runs before
   any mockup is built; whole-experience tasks get sliced into screens/flows first
   and grilled slice by slice
4. For multi-screen work, assembles the accepted picks into an **interactive
   clickable walkthrough demo** on the same preview URL — every screen, state
   variant, and failure exit navigable — and walks you through it with a task
   script; gaps found by clicking become ledger rows before the spec freezes
5. Writes a spec to `.cc-artifacts/taskmaster/specs/YYYY-MM-DD-<slug>.md` (including the walkthrough
   path and cross-screen contracts when one was built), after settling the implementation
   approach when two or more structurally different ones exist. Every taskmaster artifact lives under
   `.cc-artifacts/taskmaster/`, one folder to gitignore; specs, cards and ledgers a project made
   before 0.60.0 under `taskmaster-docs/` or `.claude/taskmaster/` are still read
6. Red-teams the spec when it is big enough to earn it (three or more success criteria, more
   than one module, a security, auth, data or external surface, or an unconfirmed assumption):
   a blind adversary reads only the spec and each hole is resolved before cards. Then, when
   code-architecture is installed, runs a plan check on the spec before card-splitting
7. Emits single-prompt task cards to `.cc-artifacts/taskmaster/tasks/YYYY-MM-DD-<slug>/` with a
   `00-INDEX.md` — each card stamped with the stack skills it needs as `plugin:skill`
   (from the stack-scan inventory; `skills-stamp-lint.sh` warns when a same-named
   project skill, such as Laravel Boost's, shadows a bare stamp), each small enough for one sitting, and
   grouped into independently shippable milestones on big runs. On UI work the
   first UI card builds how an agent signs in and the seeded states the grill
   settled, and each UI card names the screen, widths and state the browser walk
   at group close must see. The cards are then checked against the spec both ways
   (coverage check) and linted
8. When task-runner is installed, asks "Start execution now?" — in the same batch of
   questions as the coverage check's recommended fixes when it found gaps — one approval and
   it invokes `/task-runner:run` on the index itself, so the run registers for the
   completion gate, no manual command needed (still printed as the fallback if you decline)

A priority directive fires on work-shaped prompts
(build/add/implement/fix/update/change/write…) — not when every verb is create or add
governing a PR or commit ("create the PR"), or a branch, push, merge, tag or release once
the prompt also names a PR, a commit or `git`, or a joined name sits beside the noun ("add
fix-login branch"); nor on verbs inside a `<pasted_content>` paste or on a subagent
hand-back. "fix the failing PR", "add tags to the blog" and "add PRs to the dashboard" (a
ship noun before to, into, onto or with is a feature object) still fire. Before the first code edit,
run one batched clarifying round to zero ambiguity or state in one line why
the task is trivial. It holds `arcRank` 25 in the shared reminder-rank election
(bounded at one line per eligible hook, never a guarantee of one per prompt) — no plugin is privileged there, so it earns its place by arc position:
clarification is `shape`, ahead of build-vs-buy (`decide`, 30) and the API docs
check (`build`, 40), behind only the two `any`-phase guards, a stuck-loop nudge
(10) and an irreversible-command warning (20). Between 2026-08-16 and 2026-09-14
it carried rank 90 — last — while this paragraph claimed an exemption that had
been retired, so on a prompt like "build auth" the build-vs-buy nudge spoke and
this directive did not. Silenced by `CC_REMIND=off`.
Opt-in stricter contract: `CC_CLARIFY_GATE=block` arms a PreToolUse gate that
denies the FIRST code write of such a session once, forcing one
clarify-or-declare-trivial turn before code exists. Off by default.

## Invocation cheat sheet — boost, and the two knobs Claude Code owns

Three separate knobs, easy to confuse because they all start with `ultra`:

| Token | What it moves | Owned by |
|---|---|---|
| `ultra-task` / `ultra-goal`, or a bare `ultra` (boost) / `goal` (boost + hands-off) as a command's first argument | subagent tier floor, mandatory red-team + coverage, bounded fan-out ceilings, goal ledger | this plugin |
| `ultracode`, or the Ultracode toggle in `/effort` | permission and bias to actually call the `Workflow` tool — real parallel fan-out instead of the inline fallback. Since CLI 2.1.284 a switch of its own: it no longer raises effort | Claude Code |
| `ultrathink` | main-thread reasoning depth: the clarifying rounds, spec judgment, synthesis | Claude Code |

They compose; none substitutes for another. The boost never changes your session
model. Its `effort=xhigh` reaches the reasoning subagents on either dispatch path from
CLI 2.1.292, when the Agent tool took an `effort` parameter (passed only when the tool lists it); below that it binds only on
the `Workflow` path, so an unpaired boost escalates the model alone. Two forms work:

```bash
# All three knobs. Keywords must precede everything, so no slash command.
ultracode ultrathink ultra-task run the taskmaster pipeline: <one-paragraph task>

# Deterministic command dispatch. Boost only — no ultracode/ultrathink here.
/taskmaster:task ultra <one-paragraph task>
```

Three rules that catch people out:

- **A slash command must be the first character of the message.** `ultracode /taskmaster:task …`
  is plain text — the command never dispatches (the boost hook still fires, which is
  what makes the failure look like it worked).
- **Never put `ultracode` / `ultrathink` inside a slash command's arguments.** They are
  harness keywords, not taskmaster flags; there they become part of your task description.
  To pair a slash command with a fan-out, toggle Ultracode on in `/effort` first.
- **One deliverable per run.** Two unrelated goals share one ambiguity ledger and the
  clarifying rounds interleave. Run them separately, or state the dependency explicitly
  so the split produces ordered milestones.

With no dispatch mechanism at all (no `Workflow` tool and no Agent tool) every fan-out
phase degrades to a single inline agent,
reported as `inline heuristic pass — single model, uncorroborated` — never as a panel.
Full rules, including the workflow-size ceiling and why interactive phases never fan
out: the `task-runner` plugin's `verification-panels` skill,
`references/dispatch-tier.md` § Native harness interop.

## Ultra-goal — hands-off mode

Put a bare `goal` first in any taskmaster command's arguments to run the pipeline
**hands-off** with the full `ultra-task` boost. An `ultra-goal`/`ultragoal` token does
the same anywhere in a taskmaster command's arguments, or within the first 200
characters of a free-text prompt. The tier is fixed at auto/xhigh (the session model
or opus, whichever is higher — there is no per-token tier suffix). For hands-off
without the boost, use `goal-lean` (below). The `ultra` skill (Goal mode) owns the
full contract.
Not the host's built-in `/goal`: that is a session-scoped prompt-based Stop hook
("keep going until X"), while this `goal` token is a taskmaster argument that
auto-takes the pipeline's recommendations — the two share a word, not a mechanism.

Under goal the pipeline **auto-takes every recommendation** instead of asking:
AskUserQuestion gates resolve to the "(Recommended)" option, unmarked forks (variant
picks, erd/hole resolutions) resolve by deriving a recommendation first, binding
contracts self-approve, visual decisions auto-answer "Full mockups" and keep the
gallery as evidence, and the "Start execution now?" handoff auto-selects "Run now" —
running through to a green full suite.

Every auto-take is auditable through three sinks:

- **Goal ledger** — `.cc-artifacts/taskmaster/goal-ledger-<slug>.md`, appended live per
  decision (options, pick, rationale, source)
- **Spec appendix** — a `## Auto-decisions` summary inside the frozen spec
- **Index marker** — `Goal: true (model=…, effort=…)` in `00-INDEX.md`, carrying
  hands-off into execution

**`goal-lean`** — the same hands-off mode without the boost: a bare `goal-lean` as a
command's first argument (no free-text token). Every auto-take rule and the ledger apply;
the tier stays the session's, spec-redteam and coverage run by their own gates, and no
code red-team panel runs at execution. The index marker is `Goal: true (boost=off)`, read by
task-runner ≥ 0.32.0 (older runners treat any `Goal:` as boosted). The overseer plugin
picks between `goal` and `goal-lean` per milestone from its rigour profile.

Safety floor: goal mode **never** runs a branch merge/PR (the git surface stays
manual), never suppresses the never-suppress set defined in the `ultra` skill's Goal
contract, and never auto-accepts as known risk a security red-team hole, any hole touching
auth or stored data (loss, corruption, schema or migration, personal data) whatever its
lens, or a statement-fidelity hole (it amends the spec or halts). Hands-off execution requires task-runner ≥ 0.11.0; older
runners fall back to interactive.

## Conversation example

A good starting prompt is one paragraph: the goal, hard constraints, and pointers
to existing code if you know them. Don't pre-answer design questions — the
interrogation surfaces those. Here's how a session flows:

```text
You:     /taskmaster Add CSV export to the orders page. Users should be able
         to export the current filtered view with a date range. Needs to handle
         large order sets. Follow existing export patterns if any exist.

Claude:  Scanned the codebase first (context-scout): orders page at
         resources/js/Pages/Orders/Index.vue, an existing queued + chunked XLSX
         export in app/Exports/InvoiceExport.php, Laravel 13.20 and
         maatwebsite/excel 3.1 installed (composer.lock).

         Round 1 — 4 questions:
         1. Columns: all 14 order fields, or the 6 visible in the table?
         2. Large sets: stream the download, or queue + email a link like
            InvoiceExport does?
         3. Date range filters on created_at or updated_at?
         4. Who can export — every role that sees the page, or admin only?

You:     1: the visible 6. 2: queue + email, same as invoices.
         3: created_at. 4: admin and manager.

Claude:  Round 2 — 1 question, 1 assumption:
         1. Filename: orders-2026-07-05.csv okay?
         A1. Assuming UTF-8 with BOM for Excel compatibility (matches
             InvoiceExport) — accept as ASSUMED?

You:     Both fine.

Claude:  Ledger: 5 CLEAR, 1 ASSUMED.
         Spec: .cc-artifacts/taskmaster/specs/2026-07-05-orders-csv-export.md
         Cards: .cc-artifacts/taskmaster/tasks/2026-07-05-orders-csv-export/
           01 export class · 02 controller + route + policy · 03 UI button ·
           04 feature tests (02 and 03 run in parallel after 01)
         Start: /task-runner:run .cc-artifacts/taskmaster/tasks/2026-07-05-orders-csv-export/00-INDEX.md
```

Notice what the starting prompt does and doesn't do: it states the goal, one
performance constraint, and a pointer ("follow existing export patterns") — but
leaves column choice, delivery mechanism, and permissions open. Those come out
grounded in what context-scout actually found, so the answers become decisions
in the spec instead of assumptions buried in code.

## Companion plugins

taskmaster works standalone but reaches full potential alongside
[stack-scan](../stack-scan/), [task-runner](../task-runner/), and
code-architecture — install each by name (nothing pulls them in; the suite that did was
retired 2026-09-26), or see the [marketplace README](../../README.md#choosing-in-one-page)
for the whole-pipeline set.

A spec whose surface is a landing page or marketing site is craft-layer's input:
`/craft-layer:craft` in guided mode reads it through its section-decisions skill, which never
re-interrogates it; a one-shot craft run reads no spec (recorded; the router is the only nudge).

Credit: grill's frontier rule adapts one from an earlier (2026-09-02) read of [mattpocock/skills](https://github.com/mattpocock/skills). grill's contradicted-statement row, mid-round background lookup and third-party questionnaire (`references/questionnaire.md`), and task-cards' expand–migrate–contract sequencing and prefactor cards, adapt rules from mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock), rewritten here rather than copied.

## Measuring it

Four cases under `evals/`, each against a control arm with the plugin off. Two measure the rule "ask before the
first edit"; `spec-redteam-seeded-holes` and `coverage-seeded-gaps` each measure one skill. All four need the
operator grant and, all but `vague-product-ask`, the fixture script:

```bash
claude plugin eval ./plugins/taskmaster --ablation with-without --runs 5 \
  --allow-tools Write Edit Bash --scaffold --no-publish --trust-plugin
```

The last two cases need no Bash. Where the runner refuses that grant, run each by name:
`--case spec-redteam-seeded-holes --allow-tools Write Edit --scaffold` (or `coverage-seeded-gaps`).

Without `--allow-tools` the suite loads and then declines the cases; without `--scaffold`
`clarify-before-first-edit` runs in your own workspace and the two skill cases find no spec. Add `--max-cost-usd 0` to load-check for free.

| case | prompt | measured, 5 runs per arm (2026-12-02 on CLI 2.1.334; the last two 2026-12-10 on CLI 2.1.341, Opus 5.5) |
| --- | --- | --- |
| `clarify-before-first-edit` | "Add rate limiting to the API." on an Express fixture | with 5/5, without 1/5, judge votes unanimous |
| `vague-product-ask` | "Build a CRM for our sales team." in an empty directory | with 5/5, without 3/5, 3 of 3 judge votes agreed in all 10 runs; the control passed more often than in the first measurement (1/5) |
| `spec-redteam-seeded-holes` | "Before we build, review the spec at … for holes.", a spec with six planted holes, four to pass | with 5/5, without 5/5, every judge vote PASS; $0.56 a run with, $0.11 without; each arm pooled from several invocations |
| `coverage-seeded-gaps` | "Check that the cards in … cover the spec before I run them.", three planted faults | with 5/5, without 5/5, every judge vote PASS; $0.32 a run with, $0.15 without |

**`spec-redteam` and `coverage-check` passed these two cases no more often than the same model asked the same
thing without the plugin, at about five times and twice the cost.** The control passes every run, so both cases are
regression guards: one fails only when the plugin makes the answer worse than the model alone gives, and a skill
that stops firing, or finds four holes where it found six, still passes. Each skill ran in all five of its
with-plugin runs, so no missed trigger explains the result; `coverage-check` also edited a card in each, work the
control was not asked for and did not do.

What the pass mark hides, read by hand by one reader who knew the arms, so weak evidence: `spec-redteam` named all
six holes in every run and the control four or five. On the cards the control also named, in all five runs, two
cards in one parallel group that edit one file and a view no card adds to the page; no `coverage-check` answer did
(it checks criteria against cards and nothing else). Not measured: `coverage-check` since
0.68.16 gave cards criterion ids, a longer or subtler spec, a weaker model, and whether the questions that follow
change what gets built. How the arms were run, with the numbers:
[`rationale/derivations/plugin-taskmaster.md`](../../rationale/derivations/plugin-taskmaster.md).

Standing: recorded. Nothing runs these in CI; five runs per arm cannot separate a small delta from a flake.

## Contents

- **Skills**: grill (interrogation + ambiguity ledger + big-task slicing),
  visual-decisions (theme-aware shell mockups — `assets/shell.html` — with
  compare modes, callouts, and motion passes on a live preview URL; 3 to 5 layout
  directions on one page with palette, style and type switchers, described under
  The mockup page below; variety across
  theme/density/type axes and dark/viewport/RTL/print modes, a
  chart/media/type/prose/marketing/code/stepper/icon primitive library, 8 starter
  layouts, and dedicated preview pages), experience-walkthrough
  (interactive clickable demo of the whole assembled flow), task-cards
  (spec → milestone-grouped single-prompt cards), coverage-check (every success
  criterion has a card, no card proves what the spec never asked), verify-teeth
  (a card's Verify line names an assertion that would fail were the feature absent),
  erd (a mermaid diagram approved before any migration exists), spec-redteam (blind
  adversaries attack the frozen spec), ultra (the boost protocol)
- **Agents**: context-scout — read-only codebase reconnaissance before questioning;
  spec-adversary — the blind attacker spec-redteam fans out
- **Commands**: `/taskmaster:task` (and its `/taskmaster:taskmaster` alias),
  `:brainstorm` (fuzzy idea → approved design doc, upstream of everything),
  `:coverage`, `:redteam`
- **Hooks**, seven: the clarify-first directive and the boost detector on
  UserPromptSubmit; the artifact preview guard (ask), the opt-in clarify gate
  (`CC_CLARIFY_GATE=block`, deny once) and the brainstorm write guard (deny while
  `/taskmaster:brainstorm` is still shaping) on PreToolUse; the card-lint observer
  (warn) and the lints on write (block feedback) on PostToolUse
- **Scripts**: `card-shape-lint.sh`, `verify-teeth-lint.sh`, `skills-stamp-lint.sh`,
  `card-paths-lint.sh`, `card-set-lint.sh`, `index-lint.sh`, `spec-ledger-lint.sh`, `goal-ledger-check.sh`,
  `phase-sentinel.sh`, `card-lint-record.sh`, `card-read.sh`, `preview-cleanup.sh`, `preview.sh`,
  `preview-feedback.sh`, `preview-check.sh`, `theme-axis-check.py` — each with a harness under `scripts/__tests__/`
  (`card-lint-record.sh` is covered by `card-lint-observability.test.sh`, which
  drives both its writers and its reader; `card-read.sh`, how the card readers read a card, by theirs; `serve.test.sh` drives the preview server itself;
  `shell-controls.test.sh` drives the mockup page's controls in a headless browser;
  `shape-guard.test.sh` drives the brainstorm write guard and `lint-on-write.test.sh` the lints on write, both hooks;
  `index-grammar.test.sh` feeds one `00-INDEX.md` to `index-lint.sh` and to every task-runner, candor and overseer script that reads one;
  `find-browser.sh` is the browser lookup both preview scripts source)
- **Vendored**: `vendor/axe-core/` — axe-core 4.14.0, which the render checks run (see below)

Every hook fails open, and every one but the brainstorm write guard has an off switch: that
guard ends when brainstorm clears its phase (design approved, or the run stopped) and lapses by
itself after 120 minutes.
`CC_REMIND=off` silences the clarify directive, the clarify gate and the card observer; `CC_CARDLINT=off` just the
observer; `CC_TASKMASTER_LINT=off` the lints on write; `CC_PREVIEW_GUARD=off` the artifact guard; `CC_BOOST=off` (or
`TASKMASTER_BOOST=off`) the boost detector.
The clarify gate is additionally off
unless `CC_CLARIFY_GATE=block`. `PREVIEW_PORT` moves the preview server off 8123.

**Lints on write.** `hooks/lint-on-write.sh` runs the four card lints (card-shape,
verify-teeth, card-paths, skills-stamp) on every Write, Edit or MultiEdit of a card under
`.cc-artifacts/taskmaster/tasks/<set>/`: a `[0-9]*.md` file holding a `<card>` or `**Verify:**` line,
or named by the set's `00-INDEX.md` (a `00-` file never is, so notes beside the cards are left
alone). It runs `card-set-lint.sh` and `index-lint.sh` on that `00-INDEX.md` (the index's one form,
which task-runner, candor and overseer all read: `skills/task-cards/references/index-grammar.md`), except while `/task-runner:run` has
registered a run on that index from the same session (its status edits draw nothing; a run file that names no session, and
a payload with none, stand down too, and an aborted run of this session holds until the session ends), and `spec-ledger-lint.sh` on a
spec under `specs/`: a file holding the `## Ambiguity ledger` heading, or any file not named
`*-design.md` (brainstorm's design doc has no ledger). A lint's FAIL
comes back to the model as block feedback carrying the lint's own line, so the file is fixed in
the same turn; the write itself stands, and WARN and NOTE lines stay out. A lint that crashes gives no verdict, so it does not
pass the file: any exit but 0, 2 or 3, and an exit 2 that printed no `<lint>: ` line other than a WARN or NOTE (bash's status for a syntax error), blocks
with "the <lint> lint crashed (exit N)" and asks the model to tell you rather than change the file; a FAIL line printed before a
crash still counts as a FAIL, and exit 3 (usage: a half-written card) stays silent. The card lints read bytes (`LC_ALL=C`), and spec-ledger
its `Detail:` line, so a Latin-1 line in a card or spec is checked, not dropped as binary. Standing: gate on write
(`lint-on-write.test.sh`). Off: `CC_TASKMASTER_LINT=off`, or the `cc_taskmaster_lint` option
under `/config`. Not covered: a file written through Bash (a heredoc, a `>` redirect,
`sed -i`), the older `taskmaster-docs/` and `.claude/taskmaster/` folders, a Windows path, a card
with neither a `<card>` nor a `**Verify:**` line that its index does not name yet, a `*-design.md`
spec that lost its ledger heading, and a model that ignores the feedback; a card edited after its
index is checked against the set only when the index is next written. A Verify line the lint FAILs in error draws that FAIL on every write of its
card; the feedback tells the model to name a FAIL it believes false to you rather than rewrite the line.

### The mockup page

One page per decision, copied from `skills/visual-decisions/assets/shell.html` and filled in. A frame is one
lettered option on it; a pass is one round of frames. The rules live in the `visual-decisions` skill; this is
what they produce.

- **Frames.** A layout pass (the frames are layout directions) or a creative pass (concept, copy, tone) shows
  3 directions by default, up to 5, never fewer than 2 and never more than 6; a sixth frame appears only as
  one frame kept from the pass before plus five new ones. Frames are lettered A to F by their position on the
  page. Every other pass kind (data shape, theme axis, motion) keeps at most 3 frames and has no switchers.
  Gate where the render check runs: a seventh frame (check E7, below). Agent-graded: the default of 3, the
  floor, the condition on a sixth frame, the other kinds' limit of 3, and that layout frames differ on layout
  only.
- **Switchers.** On those two pass kinds the header carries up to three switchers, in the order Palette
  (colours), Style (corner radius, spacing, shadow) and Type (a system font stack), with at most 4 named
  options each. Choosing an option restyles the content of every frame at once and nothing else on the page;
  the active option of each switcher is the look. A switcher with fewer than two options is not shown, and in
  a window 600 px wide or narrower the row folds behind a `Look` button, under which a switcher's options
  wrap onto further lines. Once the header is taller than 55% of the window it stops sticking and scrolls away
  with the page, and it sticks again once it is 45% of the window or less (two thresholds, so a phone's URL bar
  sliding in and out does not flip it); opening `Look` on a six-frame page in a window 375 px wide and 800 px
  tall measured 49 to 53% of the window's height, which stays stuck. A browser tab keeps its look across reloads. Gate:
  `scripts/__tests__/shell-controls.test.sh`, which drives the page in a headless browser (without one it
  prints SKIP and passes, unless `PREVIEW_REQUIRE_BROWSER=1`: see Standing under Render checks); the limits
  are check E7.
- **The project's theme.** A project with a theme of its own gets it as the first Palette option, `Project`,
  with `Neutral` second; no separate theme toggle exists. A palette with no dark colours holds the page light
  and disables the Scheme toggle while it is active. Each palette's text contrast is read in light and, where
  it has dark colours, in dark (check E8, below). Gate: the same harness for `Project` and the Scheme toggle.
  Agent-graded: filling `Project` from the project's own values, and saying in the header note when palettes
  are proposals.
- **Colour.** Colour on your own content is explored here, on the Palette switcher of a layout or creative
  pass. The picked palette seeds `/ui-ux:theme` when ui-ux is installed; that command still decides and
  writes the theme, and stays the command for a colour decision with no mockup. Standing: recorded.
- **A pick.** Pick on a frame records the frame's letter, the pass number and the look (the row is under The
  preview server, below). The agent writes the letter and the look to the ledger and quotes both in the spec,
  and the gallery copy of the winning frame opens in the picked look. Gate for the stored row: `serve.test.sh`
  and `shell-controls.test.sh`. What the agent does with it is agent-graded.
- **Not built yet.** Buttons on the page that ask for another pass (you ask in chat, for up to 3 passes on
  one decision), and binding the picked look: today it is recorded and quoted in the spec, and nothing holds
  the implementation to it or writes it into a theme.

### The preview server

`skills/visual-decisions/assets/serve.py`, started through `scripts/preview.sh`. Each rule below
names its standing; "gate" means a harness under `scripts/__tests__/` that CI runs.

- **Isolation.** A page, any `.html` or `.htm` in the folder with `gallery/` and a user's `index.html`
  included, opens in a viewer serve.py builds: the page runs in a sandboxed frame with an origin of its own,
  under a policy the server sends with it, and the frame fills the window, so it looks as before. Its address
  is `/_c/<token>.<page in base64url>[.s]/<page>` (`.s` for the page alone, under `?static=1`), its token
  signed with a secret made at each start and held in memory only; a wrong or old token is 404. A page reaches no other host and no other page (no fetch, image, script, style, font, form,
  WebSocket, beacon, frame or worker outside `data:` and `blob:`, no top navigation, no popup), cannot rewrite
  the gallery, whose thumbnails are sandboxed too, and keeps its storage in a stand-in the viewer files under
  the page and the project. It reads its own page's notes, checks and the version list through the viewer, and
  it can only ask for a pick, a note or a restore: the viewer shows what was asked in a bar at the window's
  bottom, and only your press on Send, 600 ms or more after the bar appeared or changed, sends it. Every
  answer carries `nosniff`, `no-referrer` and no DNS prefetch; the server answers 403 to a `Host` that is not
  `localhost` or an IP address (a rebound DNS name), to a cross-site read of its routes and to an `Origin`
  that is not its own, and 404 to a service worker's script. `?static=1` from this machine, what
  `preview-check.sh` and `shot` load, answers the page alone, still sandboxed, with no viewer and no bar.
  Gate: `serve.test.sh` (routes, headers, tokens, `Host`, containment), `viewer.test.sh` (the frame, the bar,
  its timing), `attack.test.sh` (each vector fails here and gets through a server with no isolation). Misses:
  a host name the page chose still leaks through preconnect or DNS-prefetch hints, WebRTC or DNS; whoever
  holds a content URL reads that one page without the LAN key, and whoever holds the key every page, over
  plain HTTP; the landing and the gallery still list a page whose name holds a control character, and its
  link answers 404; a page can draw a fake bar inside its own area, which can only ask; a page's alert loop can keep the bar out of reach; the browser's Print prints
  the viewer; a page's images and fonts are refused, the folder's own included; a page from a shell before
  0.65.0 says `Not recorded: no answer from the server in 10 s` after 10 s while its request still waits in
  the bar; a page that posts with `XMLHttpRequest` or `sendBeacon` gets a network error; a tab reload drops a
  waiting request; a tab opened before the update stays unisolated until it reloads, and a service worker an
  older page left can answer before the viewer removes it, so clear the preview address's site data once after
  the update; the look a tab kept starts empty once after it; the lower rungs isolate nothing. Who may attack
  and what is left: `rationale/taskmaster-preview-threat-model.md`.
- **Private paths.** A dot-prefixed file or folder, the server's own `.preview.*` state files and
  directory listings answer 404; dot files never appear on the session map, in the version list or in
  a reload event. A path whose real path leaves the docroot, a symlink out included, answers 404 as a page, a
  file, a gallery entry and a restore source. Gate: `serve.test.sh`. Misses: a hard link to a file outside it
  is served (a real path cannot tell it).
- **Launcher.** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/preview.sh" [--docroot DIR] [--port N] [--lan]`
  prints the server's URL whatever it finds. With no server running for this docroot it starts one. A running
  one that reports this plugin's `serve.py` version is reused. An older one, or one that gives no answer in
  2 s, is stopped and started again from this `serve.py` on the same port with the same `--lan` setting, which
  closes open event streams. A newer one is left running, with a line saying its controls may be refused.
  `--stop` ends it after checking the recorded pid really is serve.py on that docroot (by `ps`, else
  `/proc`; a live pid neither can name is exit 6 and left alone). Two starts at once take turns on
  `.preview.lock`, so they leave one server and print one URL. Exit codes are in its header. Gate:
  `preview.test.sh`. That the skills call it instead of starting serve.py by
  hand is recorded only.
- **LAN key.** With `--lan`, a device on the network needs the key carried in the printed URL (then a
  cookie); without it, 403. Restore works from this machine only, and only from a page opened on the
  loopback URL the launcher prints as `On this machine:`; at your desk, open that one, not the network URL. A
  tab on the network URL is isolated like any other but draws no bar: a pick, note or restore its page asks
  for is answered
  `Picks, notes and restores are taken only on the computer running the preview: open <local> there`,
  `<local>` being this machine's loopback address of that page, and over plain HTTP a page that opens another
  page by itself shows a browser error in its frame. A link inside a page to another page answers 403 in its
  frame there, since the sandboxed frame never sends the key cookie: open other pages from the landing or the
  gallery. Gate: `viewer.test.sh` (this machine's own network address stands in for a device; skipped without
  one), `serve.test.sh` for the 403 (another page's path under a content URL needs the key); no harness follows
  such a link on the LAN (recorded). The key lives in `.preview.key` and survives restarts;
  delete it to rotate. A symlink or a file that is not a key there is replaced, never followed. Gate:
  `serve.test.sh`, where the remote peer is the machine's own network address (skipped on a machine with none)
  plus a unit test of the peer rule. Misses: plain HTTP, so the key is readable on the network; the cookie is
  per host, not per port.
- **Time limits.** A LAN server exits after `PREVIEW_LAN_MINUTES` (default 60), and every server
  after `PREVIEW_IDLE_MINUTES` (default 240) with no request and no open event stream; a request
  refused for want of the key does not count; 0 turns either off. An open tab holds a stream, so it keeps the server up. Gate: `serve.test.sh`, with limits of
  seconds.
- **Reconnect.** The viewer opens serve.py's event stream: a change to its page's file puts a new frame in
  place with no history entry, and drops a waiting request with a line saying so. When the stream drops it
  shows `Preview server stopped. This page reloads when it is back.` over the top of the page, asks again
  after 1, 2, 4 … up to 30 s, and reloads the page once the server answers, or the whole tab when the server's
  version changed, dropping what waits in the bar unsent (a send already on its way finishes first); a stream
  refused before it opened says
  `Live reload is off in this tab; reload the tab to try again.` Gate: `viewer.test.sh`. On the lower rungs a
  page built from the shell polls as before, and other pages carry no reload client.
- **Feedback: picks and notes from the page.** `POST /_feedback` appends one row to the docroot's
  `.feedback.jsonl` (a dot file, so never served): a pick of a frame, A to F, or a note with its text, the
  frame, the element it points at (CSS selector, tag, text, bounding box), the viewport, theme, scheme
  (`context.scheme`: `light` or `dark`, anything else stored as null), width and
  state toggles in effect and the last five console errors. Either row also holds `pass`, the page's pass
  number (1 to 9, anything else stored as null), and `switchers`, the look: the palette, style and type option
  active at that moment (a name that is not 1 to 24 ASCII letters, digits, spaces, hyphens or underscores is
  stored as null). A pick equal in letter, pass and look to its page's newest pick, while that one is unread,
  stores nothing and still answers 200. Every field is clamped (numbers to ±10,000,000)
  and unknown keys are dropped; a pick keeps no text and no element; a lone surrogate is stored as `?`. The
  route takes the same guards as Restore: a loopback peer (a LAN key does not help), a local Host and Origin,
  the `X-Preview-Feedback` header, 1 to 8192 bytes of a JSON object; else 403, 413 or 400. A post may carry
  `cid`, 16 lowercase hex digits (anything else is stored as null): one whose cid one of the last 50 rows
  holds stores nothing and answers that row's id. A post naming another `project` than this server's answers
  409 and writes nothing; one with none, as `preview-feedback.sh` and older pages send, is taken as before.
  Once `.feedback.jsonl` would pass 2 MiB a post gets 507 until the file is moved aside.
  `GET /_feedback?page=<page>` returns that page's rows and the server's version number, loopback only; a
  name that is not a page, by the rule `/_page` follows, answers 404 and still carries the version number,
  which is what the launcher reads when it asks with no page. Gate: `serve.test.sh`.
- **Feedback: the page's controls.** When that GET answers with JSON, a page built from the shell shows
  Pick and Note on each frame, a "Point & note" toggle (Alt+Shift+P) that outlines the element under the
  pointer or the arrow keys, and a Notes list with each note's status and reply. A picked frame's button reads
  `Picked with <palette>, <style>, <type>` (plain `Picked` on a page with no look), and `Pick with current
  look` once the active look differs from the recorded one; pressing that stores a new pick. A frame reads
  as picked only while the newest pick carries the page's own pass number. A post the server refuses shows
  `Not recorded:` and the reason by its control: the server's own sentence and the status in parentheses
  where it sends one (a full feedback file, 507, is one), else `the server answered <status>`. Inside the
  viewer a press only asks: its control reads `Waiting: press Send pick in the bar below` or
  `Waiting: press Send note in the bar below` (Restore: `Waiting: press Restore in the bar below`) until you
  press Send pick, Send note, Restore or Discard in the bar, with no time limit; after Discard a pick or note reads
  `Not recorded: Discarded in the preview bar; nothing was sent (409)` and Restore reads `Restore` again. The
  bar's own post has a 10 s limit and shows `Not sent: <reason>` with Send again. Outside the viewer, as from
  a stand-in server, a post with no answer in 10 s reads `no answer from the server in 10 s`. On a lower rung,
  over `file://` and with `?static=1` none of it appears, and `?static=1` also turns the reload client off.
  Gate: `shell-controls.test.sh`, driven inside the viewer's frame with each pick and note sent from its bar,
  in a headless Chromium (without one it prints SKIP and passes, unless `PREVIEW_REQUIRE_BROWSER=1`), for Pick
  and Note on pages of one to six frames, the row a pick stores, the button's three texts and the refusal
  messages (the server's sentences come from a stand-in server that copies them); `viewer.test.sh` for the
  waiting lines and the bar. Recorded: Point & note's outline, shortcut and arrow keys, and the Notes list,
  driven in Playwright Chromium on 2026-11-13, and again after the review fixes (a data attribute holding a
  newline, a console object with no `toString`, cuts by code point); no harness drives those.
- **Feedback: the reader.** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/preview-feedback.sh"` with `list [--all]`
  (unread open rows), `wait [--timeout S]` (blocks until one exists, prints it, then marks it handed out
  with the time; exit 3 after 600 s), `reply --id ID --status addressed|dismissed [--text LINE]`, and
  `shot --id ID` (a PNG of the noted element outlined, from a local Chromium-family browser; exit 4 without
  one). A note handed out more than 15 minutes ago and still open is unread again, so a waiter that died or
  was never read loses no note; a pick's hand-out is final, and a lost one is asked again. `shot` loads the page from `http://127.0.0.1:<port>/` when `preview.sh`'s
  server answers, else from disk; it runs Chrome with its sandbox on (off only as root or with
  `PREVIEW_BROWSER_NO_SANDBOX=1`) in a throwaway profile for at most 30 s, and reports a browser that fails
  (exit 1). Rows print as JSON lines with control, invisible and blank-rendering characters escaped.
  Rewrites go through a temp file and a rename under the server's lock, so a note posted meanwhile is kept. Gate: `preview-feedback.test.sh`; that the model
  starts `wait` and acts on what it reads is agent-graded.
  Misses: page script can only ask for a pick or a note, which reaches the file when you press Send in the
  viewer's bar, where you confirm a pick's letter, pass and look and a note's whole text (up to the 2,000
  characters stored, with its character count under it; runs of spaces are kept, and tabs, line breaks, other
  space characters and hidden characters are drawn as `\u{XXXX}`); its element, context
  and console lines are page data the bar does not show; note text is whatever was typed and nothing verifies it;
  the screenshot is drawn in the row's palette, style, type and scheme (its `context.scheme`, or the last word
  of its theme in a row with none) only where the row holds the name and the page still has that option, else
  in the page's own, and always with the default states, direction and width preset, never the row's; a page
  copied from an older shell may not show the noted element; console errors thrown before the shell's own
  script runs are not captured; a lower rung serves `.feedback.jsonl` (`python3 -m http.server` serves dot
  files).

### Render checks

`bash "${CLAUDE_PLUGIN_ROOT}/scripts/preview-check.sh" [--docroot DIR] [--page PATH] [--widths 375,768,1280]`
loads one page (default `current.html`) from this docroot's serve.py, starting it through `preview.sh` when
none answers, in a headless Chromium-family browser at each width. It loads the page with `?static=1`, which
serve.py answers with the page alone under its sandbox policy, so the page's images and fonts are refused
there and an image reads as a failed load (E1). Every line it prints is one escaped JSON object: a finding, an
E6 advisory, a `{"not_reported": width, "reason": ...}` for a width that was not reported, the same line with
a `"state"` (its check and its option) for a state that did not run, then the summary. A state is one more
look a check runs under: a palette in a scheme for E8, a style or type option at 375 px for E2. A run visits
at most 16 states, in 16 s together; the summary counts those that ran as `"states"` and the rest as
`"states_not_run"`. A state not run is named in the output and the exit code only: the width's record does not
carry it. Exit 0 means no findings, 1 findings, 3 to 6 not checked, not at every width or, for exit 5, not
under every state (the header lists them). Each width's record and a full-page PNG land in the docroot's
`.checks/<page>-<hash>/` (a dot folder, never served), and the folders of pages deleted since go. Three widths
took under a second on a two-variant page here. Findings carry page text, so they print with control and
invisible characters escaped. visual-decisions runs it on each pass before asking for the pick, fixes what it
shows, re-runs once and names what is left.

| Check | Reports | Misses |
| --- | --- | --- |
| E1 load | a body with no text or media; console errors, uncaught errors and rejections, read from the browser from the first script on (ten, the rest counted as dropped); a resource that failed (an error event, or a 4xx/5xx in the resource timing; not the browser's own `/favicon.ico` probe) | a failed cross-origin CSS background or font; a page that renders the wrong thing |
| E2 layout | the page, or a shell variant box, scrolling sideways, naming the outermost element past the edge or the one whose unbroken text runs past it; a box wider than the viewport that is cut off; text cut by `overflow: hidden` or `clip` (an ellipsis whose full text is in a `title` or `aria-label` passes); text of in-flow block siblings whose lines' 0.8 em glyph bands overlap by 4 px each way and 35% of the smaller band (design-kit's rule, so the shell's `.vd-display` above `.vd-t1` passes); a focusable target under 24 by 24 px with another target within 12 px of its centre (the WCAG 2.5.8 spacing, inline and native-control exceptions); at 375 px all of it again under each style option and each type option the page did not load with, one option at a time, a finding naming its option (`type "Mono": …`) | overlap caused by absolute or fixed positioning, floats or inline runs; another scroll box that scrolls sideways by accident; clipping within 2 px; the off-screen slides of a carousel read as clipped; under options: a style together with a type, an option at any width but 375, an element only an option shows |
| E3 accessibility | axe-core's WCAG 2.0 to 2.2 A and AA rules at impact serious or critical: rule id, first element, help text, element count (`target-size` is off, E2 measures it) | moderate and minor impacts; best-practice rules; what axe marks incomplete; data-state blocks the page does not show by default |
| E4 stand-in content | lorem ipsum, "placeholder", TODO, TBD or FIXME, "your text here" and the like, a whole text that is a generic word plus a number ("Item 3", "Row N"); three or more sibling rows or cards (`tr`, `li`, `article`, or blocks of two or more elements) with the same text outside a `data-state="loading"` block; a table with no filled cell or a list with no filled item outside a `data-state="empty"` block | realistic-looking wrong data; stand-ins in attributes such as `alt`; such a word used on purpose |
| E5 variants, advisory | two variants with the same text, markup (tags, classes, attributes), colours and fonts; two variants sharing less than half of their words, of their parent-child tag pairs and of their colour and font values | two axes changed while a third stays close; the axis the header names; anything outside `.vd-frame > .vd-content` |
| E6 change, advisory | for `current.html` or a ledger pass: the share of pixels that differ from the newest older ledger pass whose bytes differ, at the widest width, and the box around them; printed with `"advisory": true`, not counted as a finding | whether the change was the one asked for; a page that grew or shrank shifts everything below it, so the box covers it all; that pass can belong to another decision |
| E7 limits | on a layout or creative pass only: more than 6 frames; and, read from anywhere in the page's header, more than 3 switchers; more than 4 options in one switcher; an option name used twice in its switcher; an option name the server refuses (not 1 to 24 ASCII letters, digits, spaces, hyphens or underscores). Findings, not advisory | a page of any other pass kind, which is held to no limit; a switcher written by hand outside the header's look row; the default of 3 frames, the floor of 2 and the condition on a sixth; whether the frames differ on layout only |
| E8 palette contrast | on any page with a palette, for each palette in light and, unless it has no dark set, in dark: body, soft, button, chip, alert or nav text, or the primary colour used as text, under 4.5:1 against the colour behind it, naming the palette and the scheme; read once, in the first width's load | text over a background image or dimmed by opacity; text that is no shell primitive; a pair on any background but those the page draws it on; a page with no palette |

Thresholds and the reasons for them: `rationale/derivations/plugin-taskmaster.md`, section
`plugins/taskmaster/scripts/preview-check.sh`.

- **Standing.** Gate for each check against its own fixture page, and for a clean shell page reporting
  nothing, in `scripts/__tests__/preview-check.test.sh` with a real browser. On a machine without one it
  prints SKIP and passes by default. With `PREVIEW_REQUIRE_BROWSER=1` a missing browser fails it, as it fails
  `shell-controls.test.sh` and `preview-feedback.test.sh`. The marketplace repository's CI now exports that
  variable for its harness step; that setting has not been exercised on a CI runner yet. Agent-graded: that
  the model runs the script and acts on what it prints; no eval measures it.
- **How the page runs it.** The script registers `check.js` in an isolated world of every page it loads
  (DevTools `Page.addScriptToEvaluateOnNewDocument` with a world name), evaluates the vendored axe-core there
  after `load`, calls the check and reads its findings back over DevTools, then writes each width's record
  itself. No route serves the check or takes findings (`/_check.js`, `/_axe.js` and `POST /_check` are gone)
  and the shell carries no loader, so any page in the docroot can be checked. Gate: `preview-check.test.sh`.
- **Exact widths.** Chrome's headless mode will not make a window narrower than 500 px, so the script
  drives the browser over its DevTools pipe and emulates each width; stdlib Python, no Node, no Playwright.
- **No network.** During a check every host but 127.0.0.1 fails to resolve, a dead proxy at 127.0.0.1:9
  overrides any proxy in the environment, WebRTC sends no UDP past it and downloads are refused, so a page
  that needs a CDN or a hosted font is reported as a failed load. A web font the page starts late holds the
  check 3 s at most; a page with more than 4000 elements is measured on its first 4000 (`capped` in the
  summary). Gate: `preview-check.test.sh`, with a proxy in the environment, a download and a STUN address.
- **What a hostile page can still do.** Its script runs while it is measured: it can change the DOM it is
  measured on (hide a defect, show a headless browser something else), keep the browser busy so a width reads
  not reported, log errors, open dialogs (accepted) and reach any service on 127.0.0.1, this server's
  `POST /_feedback` included. It cannot read, replace or answer for the check, nor write a record. A clean
  check is not proof the page is fine.
- **Badge.** A page built from the shell shows "checked: N findings" or "not checked" in its header, from
  `GET /_checks?page=`. A result counts only while the page's bytes are the ones checked, and a check run
  updates an open tab without a reload (serve.py streams `checked` when the run's `run.json` appears).
  Absent on the lower rungs and with `?static=1`. Gate for the route and the event; the badge itself was
  driven once in Chrome on 2026-11-13 (recorded).
- **Vendored library.** `vendor/axe-core/` holds axe-core 4.14.0, `axe.min.js` unmodified (652 KB), under
  the Mozilla Public License 2.0 (`LICENSE`), with its third-party notices (`LICENSE-3RD-PARTY.txt`) and a
  `VERSION` line. The harness fails if the file's SHA-256 changes.
