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
2. Reads the codebase before asking you anything, dispatching the context-scout agent when
   it is large or unfamiliar
3. Asks batched clarifying questions until every item in the ambiguity ledger is
   resolved. Round 1 always asks the detail level (Guided: the worker picks the
   implementation; Exact: cards prescribe the edits) and lists the known bugs of what
   the task builds (a form's double submit, a list's empty state) as rows with
   recommended defaults, so each becomes a success criterion. Choices between options that look or flow differently are decided via
   shell-based mockups on a live preview URL — built from a shipped template with
   a sticky decision header, side-by-side/stacked/flip compare modes, and numbered
   callouts pairing tradeoff bullets to mockup regions, rendered in the project's
   own theme tokens when the first read of the codebase finds them (the first option, `Project`,
   of the page's Palette switcher, beside `Neutral`). A layout choice shows 3
   directions by default, all restyled at once by the page's palette, style and
   type switchers (see The mockup page below). The visual surface found in
   that first read decides what counts as visual,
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
6. For a spec of two or more cards, runs a plan check (code-architecture's when installed,
   inline otherwise) that writes its shared-state invariants and module map; then red-teams the spec when it is big
   enough to earn it (three or more success criteria, more than one module, a security, auth,
   data or external surface, or an unconfirmed assumption): a blind adversary reads only the
   spec and each hole is resolved before cards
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
ship noun before to, into, onto or with is a feature object) still fire. It says
that a small, clear ask is done with no questions, that a vague one gets its open questions
in one batch before the first code edit, and that a large one goes to the pipeline, which asks
them; the model judges which it is (recorded). It holds `arcRank` 25 in the shared reminder-rank election
(at most one reminder per eligible hook, never a guarantee of one per prompt; this one adds a
line when overseer is installed and one when the prompt names an auth surface) — no plugin is privileged there, so it earns its place by arc position:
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

Claude:  Read the codebase first: orders page at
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
0.68.16 gave cards criterion ids or since it stopped dispatching a subagent, a longer or subtler spec, a weaker model, and whether the questions that follow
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

One page per decision, in your browser. Pick or Note on a frame, or "Point & note" (Alt+Shift+P) on an element; nothing is
stored until you press Send in the bar at the bottom. Ask for another pass in chat, up to 3 on one decision.

- **Frames and look.** A layout or creative pass shows 3 frames by default (2 to 6, lettered A to F) and up to three switchers,
  Palette, Style and Type, that restyle every frame; your project's theme is the first palette, `Project`. Other passes show at
  most 3 frames. The picked palette seeds `/ui-ux:theme` when ui-ux is installed.
- **The preview server.** `scripts/preview.sh [--docroot DIR] [--port N] [--lan]` starts or reuses it and prints the URL; `--stop`
  ends it. Pages run sandboxed with no network, so a page's images and fonts must be inlined; the fallback where it cannot run
  (no python3, a `file://` page) isolates nothing. `--lan` lets your network view it, over plain HTTP with a key in the URL (delete
  `.preview.key` to change it); picks, notes and Restore work on this computer only, from the URL printed as `On this machine:`.
  It exits after `PREVIEW_IDLE_MINUTES` (240) unused and, with `--lan`, after `PREVIEW_LAN_MINUTES` (60); 0 means never.
  `?static=1` shows a page alone.
- **Picks and notes** land in `.feedback.jsonl` in the docroot, `.cc-artifacts/taskmaster/mockups/` (at 2 MiB, move it aside).
  `scripts/preview-feedback.sh` reads them: `list [--all]`, `wait [--timeout S]`, `reply --id ID --status addressed|dismissed [--text LINE]`,
  `shot --id ID` (a PNG).
- **Render checks.** `scripts/preview-check.sh [--docroot DIR] [--page PATH] [--widths 375,768,1280]` reports load, layout,
  accessibility (axe-core, MPL 2.0), stand-in content, frame-limit and palette-contrast faults (E1 to E8; E5 and E6 only
  advise). It and `shot` run your Chromium (`PREVIEW_BROWSER` names one, `PREVIEW_BROWSER_NO_SANDBOX=1` or root drops its
  sandbox). Clean is not proof it looks right.
- **Standing.** Gate: harnesses in CI, with a real browser; without one they print SKIP and pass unless `PREVIEW_REQUIRE_BROWSER=1`.
  Agent-graded: the model runs the checks and acts on your picks. Recorded: nothing holds the implementation to a picked look.
  Every rule and what it misses: `rationale/derivations/plugin-taskmaster.md` § plugins/taskmaster/README.md; what a hostile page
  can still do: `rationale/taskmaster-preview-threat-model.md`.
