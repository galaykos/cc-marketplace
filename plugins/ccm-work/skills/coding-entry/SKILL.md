---
name: coding-entry
description: Use before the first edit of ad-hoc coding work typed straight into a session — loads the comment rules, primes the other house-rule and stack skills by path, and recommends in one line whether the task goes inline or to the /ccm-work:task pipeline; the user decides. Not for work that already has a spec or cards.
---

## The window this covers

A taskmaster card names its skills in `<skill>` stamps, primed at dispatch. With ccm-guard
installed, its hooks name the repo's stack skills at session start and again after a file is
edited. Neither covers the house rules for a coding request typed straight into a session,
where the first line is written before anything says what they are.

This skill owns that window and nothing else. It does not run a clarifying round (grill
owns that), write a spec or cards (`/ccm-work:task`), or execute a list (`/ccm-work:run`).

## Load, then prime — two different things

**Load** means read the body now. One skill applies to every line of code, whatever the
stack or surface: `ccm-code:comment-discipline`, where each fact belongs.

**Prime** means name the skill with the moment to read it, and read it only then: by its
resolved absolute path, or by loading its qualified name. Four house-rule skills:

| Prime | Read it before |
|---|---|
| `ccm-work:testing-best-practices` | writing or changing a test; its `proportionality.md` says how many |
| `ccm-work:plan-before-code` | the first edit, when more than one source file changes |
| `ccm-work:low-cognitive-load` | adding a function, a class or a layer |
| `ccm-code:code-smells` | a refactor |

A one-line fix with no test change reaches none of them. Stack skills are primed the
same way:

    prime: laravel-best-practices — Read /abs/path/to/ccm-code/skills/laravel-best-practices/SKILL.md
           before editing any .php file

Everything but the comment rules is primed, never loaded. Loading the full set eagerly
measures 17.9k tokens on a Laravel + Inertia + React repo and 37k worst case — more than
every always-on description in this marketplace combined — paid before a line is read,
most of it for surfaces the task never touches. A primed line costs ~15 tokens and expands to the same
body only if the work reaches that file. The router's post-edit nudge is the backstop when
a stack or test skill goes unread; nothing backs up the other three house-rule skills.

`references/skill-map.md` has the signal → skill table. Resolve each path against the
installed plugins root; name any signal whose plugin is absent rather than skipping it
silently.

## The triage line — required, not optional

Typing a slash command SILENCES two things that fire on a plain prompt:
`ccm-work/parts/taskmaster/hooks/remind.sh` exits on `/*` ("slash commands manage their own flow"), and
so does `ccm-guard/parts/skill-router/hooks/route-prompt.sh`. So this skill does not run alongside the
clarify nudge — it replaces it, and must carry the decision itself or the user loses a
guardrail by using the command.

**Ask the ownership question first** — after the risk clause below, which is checked before
every row except the idea, whole-product and research ones (each ends in a spec or writes no code): a risky ask needs a spec even when a
row matches, and a risky bug goes to `/ccm-work:debug --diagnose` first, its diagnosis then to
`/ccm-work:task`. A deeper command may already own this shape of
work, in which case recommend handing over instead of sizing the task. Only when no
row matches does the size question below apply.

| The ask is | Hand to | Because |
|---|---|---|
| one component, layout, or restyle | `/ccm-design:build` | it already resolves the stack skill and injects the Read paths into its worker |
| a landing page, a marketing site, one crafted app surface | `/ccm-design:craft` | owns the direction → sections → build → audit chain |
| an idea without a concrete capability list ("an app for X, not sure what it should do") | `/ccm-work:brainstorm` | owns shaping an idea into an approved design doc; checked before the whole-product row |
| a whole product across sessions (a CRM, a SaaS, "clone X") | `/ccm-work:start` | owns the milestone loop; craft and taskmaster are its per-milestone tools — the hand-off is the printed `route:` line the user runs, never a Skill-tool load |
| a page decided section by section | `/ccm-design:sections` | owns the batched option rounds |
| colours, tokens, a theme | `/ccm-design:theme` | owns the live-preview loop |
| an error, a failing test, a symptom | `/ccm-work:debug` | owns root-cause-before-fix |
| "what is the state of X", an unfamiliar library or vendor | `/ccm-work:research` | owns cited, date-stamped findings |

A landing page or marketing site keeps `/ccm-design:craft`'s hero-first order on every route, spec or
program included, and the ask handed on says so: the first viewport at production fidelity, shot at
1440 and 390 and looked at, before any infrastructure milestone (deploy config, waitlist backend, CI, legal pages).

**Ask before handing over**: that command (Recommended, with the reason), or the work done here without
its steps and checks, each with what it costs. A command the user named in the ask is already the answer,
the whole-product row waits for the user to type its line, and under `/ccm-work:work` its step 4 asks this.
No answer: print the `route:` line and stop.

Handing over is not a smaller answer. Those commands prime their own skills and carry
their own gates; re-implementing any of that here would be the fourth pipeline this
skill exists to avoid.

When none matches, emit exactly one line. It is a recommendation: ask whether to take that lane or the
next one that fits, with what each costs (under `/ccm-work:work`, its step 4 asks this), then act on
the answer:

| Reading | Line | Then |
|---|---|---|
| small and reversible — mechanical, already decided, or a few lines each across a few files | `triage: trivial — inline once you confirm` | in the same batch, ask every open choice that affects the user, each its own question; with none open, ask them to confirm your reading. Then do the work |
| large — a redesign, a new subsystem, wide non-mechanical edits — OR the risk clause below, OR an unknown that a question or two cannot settle | `triage: needs a spec — <the unknown>` | write no code; on the user's yes, hand to `/ccm-work:task` |
| a spec or cards already exist for this work | `triage: already spec'd` | hand to `/ccm-work:run` |

**The risk clause — auth, data, migrations, concurrency, money, PII, or an irreversible
effect.** Irreversible means the world does not roll back: a mass email or notification, a
delete or purge, a payment, a third-party write, anything a scheduler will fire
unattended. It fires on one line as readily as on fifty. It is the same set the
`code-reviewer` agent names, on purpose.

File count is not the term and never was a good proxy: a 3-file rename is not a 3-file
redesign. Size is lines and non-mechanical spread. Schema and infrastructure work has no
entry command of its own for the same reason: a migration or a deploy change lands in the
second row by the risk clause, and `/ccm-work:task` (whose `erd` skill owns data
modelling) is where it should go anyway.

Both errors are real. Skipping a spec that was needed gave the run with 2x this
repository's comment density and 8x its tests-per-integration, every gate green. Running
the pipeline on a small task buys a spec doc, an index, cards, and a range review and a
red-team round at close, for a change one edit would have finished — the same volume problem seen from the other
side. When you ask, recommend by blast radius, not by unease. **Reversible means the effect is
reversible, not that the commit is** — `git revert` restores code, never a sent email, a
deleted object, or a charged card; those are the risk clause, whatever the diff size.

**Standing: recorded.** No script or agent checks that "trivial" was judged honestly, that the
size call was, or that the budget line below was met. The lines are mandatory so the
judgments are at least visible and arguable in the transcript; that is the whole of their
enforcement, and pretending otherwise would be the over-claim this marketplace's has-teeth
convention forbids.

## Output shape

Five lines, then the question and the work, or the handoff. No preamble, no restatement of the ask.

    stack: laravel 11 · inertia · react 18 · mariadb      (or: no manifest recognised)
    loaded: comment-discipline
    primed: ccm-work:testing-best-practices, ccm-work:plan-before-code, ccm-work:low-cognitive-load,
            ccm-code:code-smells, ccm-code:laravel-best-practices, ccm-code:inertia-best-practices, ccm-design:a11y-audit
    triage: trivial — inline once you confirm
    budget: 1 file, 1 test (the boundary case), no comment, no delegation

`budget:` states this task's minimum BEFORE any code is written — files, tests, comments,
and actions — so overshoot is visible and arguable in the transcript instead of discovered
in review. More than that is the user's choice: when blast radius or an observed defect speaks
for an extra file, test or action, name it, say what it buys and costs, and ask before you
do it. What a stated criterion needs, or the user asked for, is already answered. Unasked
excess is the failure.

Two floors the budget cannot go under. Minimum means risk coverage, not a count: never
drop a test that exists because a defect, a mutation, or an incident proved the suite
missed it. And a budget never argues a gate down — if this work later becomes cards, each
card's `Verify` must still name a specific test or asserted outcome (`verify-teeth-lint`
blocks a bare suite pass), and a negative control returning `vacuous` means the check had
no teeth, which is a coverage gap to fix, never an excess to trim.
The surfaces the budget prices are code, tests, comments, files and actions.

When a work-type row matches, the `route:` line replaces the triage and budget lines, the question
follows it, and nothing is loaded or primed — the receiving command sets its own:

    route: this is a component build → /ccm-design:build <the ask>

Triage comes before loading, too: load and prime only on `trivial`. On `needs a spec` or
`already spec'd` the block is `stack:`, `triage:` and `budget: 0 files, handed off` — the
pipeline that takes the work loads its own skills, and bodies loaded ahead of a
handoff were read for nothing in a real session. Standing: recorded.

## Boundaries

Standing: recorded — specs, cards and red-teams are `/ccm-work:task`; scope lock and
verify loops are `/ccm-work:run`; per-file routing stays with ccm-guard's hooks; what the
plan says is `plan-before-code`. This skill recommends only whether to plan at all; the user decides.

## Anti-patterns

- Loading a primed skill "to be safe" — that is the 37k version, and the budget it spends
  is invisible to `context-budget.sh` because skill bodies are unmetered by design.
- Emitting the triage line and then ignoring it. A `needs a spec` verdict followed by code
  is worse than no triage: it launders the decision.
- Running this when cards already exist. That is `/ccm-work:run`, and re-priming
  duplicates what the card's `<skill>` stamps already carry.
- Growing a question round here. One batch before inline work is this skill's; an unknown it
  cannot settle is grill's job, and this skill's ends at naming it.
- Settling an open choice yourself because the task is small. Small is why the question is short.
