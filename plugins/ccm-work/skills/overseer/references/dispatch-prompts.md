# Dispatch prompts — the brief, the worker, the reviewer, the browser tester

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

A delegate sees your prompt, its own agent file and (Explore and Plan aside) the project's
CLAUDE.md, never this conversation. `cat` this plugin's
`skills/delegation-contracts/references/discipline-preamble.md` into a worker's prompt;
never retype it, because a retyped preamble drifts clause by clause. Write each prompt to
`milestones/<id>/dispatch/<n>.md` and run
`program.sh dispatch check <file>` before spawning: it refuses a worker prompt in which any
line of any preamble clause is missing or reworded (whitespace folded, so a reflow passes),
or that lacks `TOUCH ONLY`, `VERIFY`, or a `…/SKILL.md` path that exists. A reader or
reviewer carries NO preamble — it is worker discipline (implement, verify, test the change) and
contradicts a seat that writes nothing; its gate is the read-only line, `RETURN`, `MODEL:`
and a skill path (§ Reviewer). Exit 0 records the file's
checksum and kind in `dispatch/.gated`; `accept` counts only gated, unchanged files, so a
prompt sent without the check — or edited after it — is not part of the record. The minimal rules below apply either way:
absolute paths everywhere; the scope lock stated as touch/do-not-touch; the verify
commands inside the prompt; the return shape and length cap stated; "your final message
is data for the orchestrator, not prose for a human".

## Resolving a skill path (do it yourself; the delegate cannot)

```bash
"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/skill-path.sh" <plugin> <skill>            # installed plugin skill
"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/skill-path.sh" project <skill> --project <root>   # <root>/.claude/skills/<skill>
```

It resolves through the CLI's `installPath` when the plugin is enabled in this session and
falls back to the newest cache directory that HAS the file, printing which route it used.
A skill name that resolves only to an old version has been renamed or retired — read the
plugin's current skill list before pinning it (a `database-design` skill existed only in an <!-- removed-ok -->
old release).

Inject as: `Read <abs-path> before writing; it is the authoritative best-practice source
for this stack.` A miss is skipped silently, never invented.

## The model per seat — one line every prompt carries, bound by the program tier

`MODEL: <value>` names the model the Agent call runs for this seat; `dispatch check`
refuses a prompt without it, with a value above the program's tier (`init --model`,
default `opus`), or with `inherit` on a worker under any tier. Pass the same value as the
call's `model:` (`MODEL: inherit`: pass none, the Agent tool has no `inherit` value): an
`inherit` agent (`ccm-work:task-executor`) given none silently runs on the session model.
While a program is open, `parts/overseer/hooks/model-gate.sh` denies an Agent call
whose prompt's `MODEL:` line names another model than it will run, the agent's frontmatter
default counted when no `model:` is passed (**gate**; a prompt with no `MODEL:` line is
outside it).

| Seat | tier `opus` (default) | tier `auto` (`/ccm-work:start … --model auto`) |
| --- | --- | --- |
| card worker (task-executor, web-developer, engineers) | `opus` | `opus` — a card with a locked file set and a DONE WHEN list does not need more |
| direction, adversary, reviewer, critic | `opus` | `inherit` (the session model) — the judgment seats are where capability shows |
| scout, explorer | `sonnet` or `opus` | same — native is enough for a read |

Tier `opus` is a program-level cost cap, on record here: it overrides `delegation-contracts`
`references/role-floors.md` (judgment seats float to `max(session, opus)`) and task-executor's
"nothing lowers my tier" — it keeps subagent turns off the session model unasked. `auto` is
the tier that honours role-floors. Below the tier is always allowed (`sonnet`, `haiku`). The tier binds only prompts the
overseer writes: ccm-work's own red-team and coverage seats resolve `auto` against the
session model under `goal`, so the one way to hold every seat at opus is to start the
session with `claude --model opus`.

## State files and siblings — two lines every prompt carries

`STATE FILES: brief <abs>, findings <abs>, decisions <abs>` — a delegate told to "apply the
recorded decisions" without a path reports "decisions.md does not exist" (it did, elsewhere).
`dispatch check` warns when one of those names appears without an absolute path.
`SIBLINGS: <who else is editing this tree, which files are theirs>` — or "none". A worker
that sees unexplained changes in `git status` stops to report them; tell it first.

## Brief (`milestones/<id>/brief.md`) — what taskmaster or the cards are built from

```
# <id> — <title>
Program: <goal>  ·  Branch: <branch>  ·  Depends on: <ids or none>
## Goal
One paragraph: what a user can do when this is done, and why it is next.
## Acceptance (each line is something a browser can show; it ends in (user) when the user stated or approved it, else in (open))
- [ ] <user action> → <visible result> (user | open)
- [ ] <invalid input> → <named error, input preserved> (user | open)
- [ ] Works at 375, 768 and 1280 px wide; no horizontal scroll; primary action reachable (user)
- [ ] Console clean; suite green (`<verify command>`) (user)
- [ ] The main path is kept as a browser test in the project's suite, and it fails with the feature broken (user)
      (drop this line when neither Playwright nor Pest's browser plugin is installed; never install one for it)
## Binding decisions (from charter.md)
Library: … · Motion: … · States: … · Dependencies: none without the user's yes in decisions.md
Amended since the charter: <decisions.md rows that change a promise or carry a user instruction, or none>
Primitives to ADD to the owned library first: <list or none> — approved with the charter, never chosen by a worker
## Scope
Touch: <dirs/files>. Do not touch: <dirs/files>.
## Skills to read (absolute paths)
- <path> — why
## Project rules
<the lines from CLAUDE.md/AGENTS.md that bind: deps, structure, docs, verification>
## Verify
<exact commands: suite, types, lint, build>
Verify: range
Milestone: <id>
```

The `Verify: range` and `Milestone: <id>` lines are literal and always present. task-cards
copies both into the index header (ccm-work's `task-cards/references/index-grammar.md`):
`Milestone:` is how `dispatch check` and resume find this milestone's card index, and a brief
without it draws a WARN at `dispatch check --kind brief`. With `Verify: range` task-runner
verifies once per run — range review, one red-team round with the teeth lens, the suite once by receipt — instead of a reviewer pass and a negative control
per card (`references/range-verify.md`). Per-card review was
30–50 % of each card's wall time and passed cards the range review then found critical
(`rationale/session-retro-2026-11-05.md` § 1, in the marketplace repository).

Add a `## Rigour` block (next section), then gate the brief before handing over:
`program.sh dispatch check <abs>/milestones/<id>/brief.md --kind brief` (the `Verify: range`
line, `## Acceptance`, `## Scope`, a skill path that exists). A gated brief is recorded like
a dispatch, so the skills it lists satisfy the kind's groups at `accept` and the taskmaster
route owes no reviewer of yours just to carry a pin (**gate**; that task-cards copied the
skills into the cards is **agent-graded**). Amend the brief and you gate it again. Hand it over as
`/ccm-work:task <brief>`. Grill records an acceptance line that ends in `(user)` as CLEAR; one that
ends in `(open)`, or in neither, is UNKNOWN and grill asks it, together with whatever else the brief
leaves open. So mark a line `(user)` only when the user stated it or approved those words; a line you
wrote yourself is `(open)`, however obvious it looks. The template's last three lines stand in every
brief: name them in the charter, so the user's yes to it covers them. Use
`/ccm-work:task ultra <brief>` when the user picked adversarial. Hands-off: `/ccm-work:task goal-lean <brief>` (lean/standard: autonomy
without the boost) and `goal <brief>` (adversarial: autonomy plus the boost); there grill takes the
open lines itself, as ASSUMED rows with Source `hands-off`. Every milestone sized M
or larger goes to taskmaster; only an S milestone goes straight to the worker template below, after
you asked its open lines yourself. Skipping taskmaster for a larger one is the user's choice, recorded in
`decisions.md` (`dispatch check --milestone` WARNs). When
the cards could run as concurrent tracks, ask first (sooner done, for more tokens at once), then add a
`Tracks: true` line under `Milestone:` before
handing over: task-cards copies it and ccm-work's handoff then runs `/ccm-work:run --tracks`,
hands-off included (serial when fewer than two of its milestones are eligible). Without the line
the handoff never adds the flag.

## Rigour — what scrutiny a milestone buys, recommended from the brief, picked by the user

The size letter says how much work a milestone is; it says nothing about how wrong the
work can be. The boost buys the full code red-team over the shipped diff (three refuters, a
completeness critic with browser probes, up to three rounds), coverage loop-until-dry and
tier escalation. Nothing is free: the run's range review and teeth lens (`Verify: range`)
and ccm-work's spec red-team (three or more criteria, more than one module, a security, auth, data or external surface, or an ASSUMED row) are bought every time,
so rigour buys only what sits on top of them.

Score four signals from the brief, one line each in the block; the sum is your recommendation,
overrides first. Then ask once, naming for each profile what it catches and what it costs, the scored one marked
(Recommended). Say in the question that all three review the milestone once as a whole: a review of every
card is not available inside a program, whose brief must carry `Verify: range` (**gate**); hands-off, take the scored one (**agent-graded** — no script reads a brief for blast radius). Novelty and
volume are not signals: they made every game milestone `adversarial` (retro above, § 1c):

| # | signal | where it shows |
| --- | --- | --- |
| 1 | irreversible or data surface: kind `auth`/`api`/`data-model`/`form`, or Scope touches auth, session, payment, PII, migration, money arithmetic | kind, § Scope |
| 2 | a numeric or parsing contract in the acceptance lines (computed value, format, range, parser) | § Acceptance |
| 3 | shared blast radius — `Primitives to ADD` non-empty, tokens/layout/middleware a later milestone consumes, two-plus dependants | brief, roadmap |
| 4 | reviewer history — the previous milestone's `findings.md` has a reproduced `critical`/`high` that bought a fix dispatch (first milestone: 0; a milestone that needed none resets it) | `milestones/*/findings.md` |

- **signal 1 → never lean**, whatever the sum (`dispatch check` WARNs on a lean surface kind).
- **sum ≤ 1 → `lean`**: `/ccm-work:task <brief>`; the run's range review and teeth lens,
  nothing on top. Most milestones, including a new screen or a batch of game content.
- **sum 2 → `standard`**: `/ccm-work:task <brief>`; after the run, the correctness lens
  (plus security with a surface) over the same range as reviewer dispatches (`--kind
  reviewer`) — the run already ran the teeth lens — then the fix loop.
- **sum ≥ 3 → `adversarial`**: `/ccm-work:task ultra <brief>`, only once the user picked it
  (hands-off: `goal`, never `goal-lean`): the
  full code red-team; stop after the critic round unless its fixes touched source no test
  covers. A first milestone with money maths and new primitives scores 3; an application
  form (name, email, phone) is signal 1 → adversarial, which `--kind feature` never
  reaches — register it `--kind form`.

Record the profile the user picked: `program.sh milestone set --id <id> --rigour <profile> --reason
"<the signals; the answer>"`;
`status` prints it; `dispatch check --milestone` WARNs while it is unset, when a surface
kind is lean, and when the card index disagrees with it — a boosted `Goal:`/`Ultra:` marker
on a lean/standard milestone (interactive: brief without the token; hands-off: `goal-lean`,
whose marker is `Goal: true (boost=off)`) or no boost on an adversarial one (**WARN**; the
score itself is recorded). Budget
left is not a rigour input. It is a ceiling: with `--budget-tokens` (or `program.sh budget
--tokens`), `dispatch check` refuses every dispatch once this session's spend reaches it
(**gate**; one session's transcripts only, so a fresh session counts from zero; fail-open
with a WARN when the spend cannot be read — no session id or no transcript).
What no profile cuts: the run's range review and
teeth lens.

```
## Rigour: <lean | standard | adversarial>
1 surface: <yes/no — why> · 2 numeric/parsing: … · 3 blast radius: … · 4 history: …
```

## Worker (no pipeline, or a card dispatched directly)

```
<the discipline preamble, cat-ed in verbatim — top of this reference>
You are implementing one card in <abs project root>. Cwd resets between commands: use
absolute paths or `git -C`.
CARD: <title>. DONE WHEN: <criteria copied from the brief>. A DONE WHEN line only a
browser can show is proven by the orchestrator's acceptance walk: list it as untested.
AGENT: <agent type this prompt is sent to, e.g. ccm-work:task-executor — close counts it>.
MODEL: <opus | sonnet | haiku — the seat table; the Agent call passes the same value>
STATE FILES: brief <abs>, findings <abs>, decisions <abs>.   SIBLINGS: <none | who, files>.
OWNER: you own exactly TOUCH ONLY; a sibling owns <files> — do not read-modify-write theirs.
TOUCH ONLY: <files, listed — never "the files in the brief">. DO NOT TOUCH: <files>.
Adding a dependency is out of scope. A gap, contradiction or choice the user would notice is not
yours: leave that part undone and return it under QUESTIONS, with the options and what each costs.
Never leave a dev server running: stop what you
start and delete the hot file before returning.
READ FIRST: <skill abs paths, one per line, with why — at least one, always>.
DESIGN (page or component builds only; binding, from charter.md § Product decisions):
  layout per width (375 / 768 / 1280) · states (empty, loading, error, success — the copy)
  · every interactive element and its keyboard path · focus after each action · data-test
  hooks · which primitives to ADD to the owned library when one is missing (say it here,
  or the worker will build a local one) · motion: what moves, ≤ N ms, motion-safe only.
CONVENTIONS: <project rules>. Match sibling files for structure and naming.
VERIFY: run <commands>; paste the last 15 lines of each. For a guard you add, paste a
control run with the guard removed showing the new test fail. For a token, variant or
shared-primitive change: list every consumer you checked (grep the class or token).
RETURN (max 25 lines): completion table; files touched; behaviour no test exercises;
parked items; QUESTIONS. No narrative. Your final message is data for the orchestrator.
```

QUESTIONS in any return go to the user with their options; never answer them for the user (hands-off:
answer, and record an ASSUMED row). An answer is not a fix. Until the milestone has an evidence row, an
`accepting` status or a gated reviewer, put it with the work it leaves into a fresh worker prompt,
`dispatch/<n>.md` (no `fix` in the name): `dispatch check` does not count that one, while a follow-up
always spends one of the three. After that point every worker counts, so send the answer with the next batch.

## Direction (a read-only creative or technical direction, BEFORE a build)

```
You are the <creative director | architect> for <surface> in <abs root>.
You write no file; you return a document the orchestrator saves as milestones/<id>/direction.md.
READ FIRST: <skill abs paths — ccm-design's creative-direction, section-decisions,
motion-tiers, … or the stack's design skills>; the project's tokens/files: <abs paths>.
RAW BRIEF (the user's words win): "<…>". Ambition: <…>. Dependencies allowed: <list>.
SIZE THE ENGINE FIRST: any perf budget you write must sit above the floor of the
libraries you mandate (motion core + features ≈ 42 KB gz; say the number, then budget).
PRODUCT VOCABULARY: <the nouns and counts the other milestones ship — stages, roles,
object names>; never describe a capability that is not in a done or queued milestone.
MODEL: <opus under the default tier; inherit only when the program was started --model auto>
RETURN (max 120 lines, this structure): <sections>; QUESTIONS: each choice the user would notice,
2-4 options with what each gains and costs, yours marked. No narrative outside it.
```
Gate it with `program.sh dispatch check <file> --kind reader`. Check the returned direction
against the other milestones' contracts (a direction that sells four renameable stages
contradicts a product that ships five fixed ones), then show it to the user and ask: take it, change
what, or another direction. The build worker sees it only after that; the answer is a
`decisions.md` row.

## Reviewer (read-only)

```
Review the diff in <abs patch file> (Read it) against <skill abs paths>.
You are read-only: you write no file and run no command that changes the tree.
MODEL: <opus | inherit — the seat table>
Report only lines this diff added or changed; a defect already on <base> goes under LATER.
BLOCKING (max 10 lines): `path:line — critical|high — problem — fix` — only what breaks an
acceptance line in <brief abs path>, loses or exposes data, or fails for a real user.
LATER (max 5 lines): anything lower; the user picks what becomes of it.
RETURN `CLEAN` when BLOCKING is empty.
```

Show both lists and ask which lines to fix, drop or put off. Recommend a fix only for a BLOCKING line
you reproduced, and `program.sh suggestion add --from <id>` for the rest: every fix is a re-walk
(`acceptance.md` step 6). Hands-off: do exactly that. A reviewer asked for "findings" returns thirty.

No preamble: that file is worker discipline and its clauses contradict a seat that writes
nothing. Save it as `dispatch/<n>-review-<name>.md` and gate it with `--kind reviewer` before
sending — a reviewer is a dispatch, and the record of a fix cycle is incomplete without
the prompt that produced its findings (`accept` WARNs when a milestone has none). Write the
patch it names first, `git -C <root> diff <base>...<branch> > <abs>/milestones/<id>/dispatch/<n>-review-<name>.patch`:
a reviewer seat bound to a Read, Grep, Glob agent has no Bash to run git. On the
taskmaster path the run's close already reviewed the range (`Verify: range`); this template
is for the direct-worker path and the extra lenses a `standard` profile adds.

## Follow-up to a worker that is still alive

Every follow-up is one of the milestone's three fix dispatches; so is a fresh worker sent to
fix — name it `<n>-fix.md`. `dispatch check` also counts any worker gated once the milestone
has an evidence row, an `accepting` status or a gated reviewer, whatever its name (**gate**
on the count: the fourth is refused; a review-step fix sent before any reviewer was gated is
not counted). Batch the items.

A second message to a running worker IS a dispatch: one that skips `dispatch/` and the
gate leaves the record with a fix cycle no prompt explains. Write it to `dispatch/<n>-followup.md`
and gate it with `--kind followup`: no preamble text (the worker holds it), but the message
must say the preamble still binds, keep or extend TOUCH ONLY, repeat VERIFY and RETURN, and
name the dispatch file it continues by absolute path.

```
Fix cycle <n> — same preamble and rules as your card <abs>/dispatch/<k>.md; same TOUCH ONLY
set plus <files>; same VERIFY; same RETURN shape. Items: 1. … 2. …
```

## Browser tester (the acceptance walk, when delegated)

```
You walk <url> in a real browser for <id>. You change no code and write no file except the
screenshots the browser tool saves. Credentials: <how to log in>.
Tools: <Playwright MCP | Chrome MCP>.
MODEL: <opus | inherit — the seat table's reviewer row>
READ FIRST: <skill abs path: ccm-design's a11y-audit when installed, else this plugin's skills/overseer/SKILL.md, whose references/acceptance.md keyboard and motion rows apply> — the keyboard and focus rules.
For each acceptance line in <brief abs path>: perform it at 375, 768 and 1280 px wide and
screenshot each with the success feedback or the error state in frame. Then the whole path by
keyboard only (click a blank area before the first Tab), then once more with reduced motion
emulated (Playwright MCP: `browser_emulate_media` with `reducedMotion: "reduce"`; an older one without
it: `browser_run_code_unsafe` with `await page.emulateMedia({ reducedMotion: 'reduce' })`). Read the
console and network panel since the last navigation.
RETURN (max 40 lines), one line per acceptance line per width, then keyboard, motion, console:
`<line> — <375|768|1280|keyboard|motion|console> — PASS|FAIL — <abs screenshot path> — <note>`.
No narrative; your final message is data for the orchestrator.
```

Save it as `dispatch/<n>-walk.md`, gate it with `--kind reader`, and send it to an agent type
that holds the browser tools (`general-purpose`; a Read, Grep, Glob reviewer has none). Move
each returned screenshot into `milestones/<id>/evidence/`, `Read` it, and record it with
`program.sh evidence add` (`acceptance.md` step 7); a FAIL on an acceptance line goes to the user as a finding
(`acceptance.md` step 6); you never soften the line yourself.
