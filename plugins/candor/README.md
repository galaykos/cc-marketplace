# candor

Candour as a mechanism, not a pep talk.

A plugin that only said *don't hallucinate, don't flatter, don't fold under
pressure, don't claim what you did not run* would be the shape this marketplace
has already measured at zero (`rationale/measured-zero-shapes.md`, shape 2:
canonical-doctrine checklists). So this one ships the clauses a script can
actually prove, and is explicit that the rest is measured and not enforced.

Since 2026-09-14 it is also the home of the **terse reply mode**: chat-message
brevity as a shape contract, one surface over from honesty. The terse plugin was
merged into this one; its crew agents and its commit and compress commands were
dropped (the host's `/commit` covers the first; the second had one user).

## What blocks

`hooks/gate.sh`, wired to `Stop` and `SubagentStop`. **One gate, seven clauses**,
each decidable. Until 2026-09-14 clauses 3 and 4 were separate Stop hooks in
`code-architecture` and `task-runner`; three scripts on one event each had to
namespace the host's shared `stop_hook_active` flag so no sibling could spend
another's enforcement. One script records which clause blocked and skips only
that clause on its own continuation.

| Clause | Fires when | Escape |
| --- | --- | --- |
| **1 Fabricated citation** | the final assistant message cites `path/file.ext:NNN` that resolves to no file under the shell `cwd` or the project root (or under `~` for a `~/` path), or to a line past the file's end | re-read and cite what is there, or drop the number and say you are inferring |
| **2 Unevidenced reversal** | the last prompt you typed is challenge-shaped pushback carrying no correction of its own (a slash command with arguments is a prompt, read as its arguments; a skill body, a bare slash command or a harness note is not), the final message retracts, and neither a tool call nor a task notification came in between | re-check and report what it showed, or hold the position and say why |
| **3 Naked completion claim** | the assistant tail claims completion (done / fixed / implemented / verified / passes), a non-prose file was edited this session — by `Edit`/`Write`, or (0.10.8) by a `Bash` command that writes it through `>`/`>>`, `tee`, `sed -i` or `perl -i`, a heredoc included (`.md`/`.txt`/`.rst`/`.adoc` edits do not arm it — nothing executable proves a README right) — and nothing was executed after the last such edit. A command that writes and then runs something (`cat > t.py <<EOF … EOF && pytest`, `pytest \| tee out.log`) counts as the edit and the run; one that only writes, moves or announces files after its write (`&& echo ok`, `&& chmod +x`) does not. A write to plugin run state (`.cc-artifacts/`, `.claude/task-runner/`) by `Edit`/`Write`, or by a lone `printf`/`echo`/`cat`/`jq` redirect into such a path, is neither the edit nor the run | run the check that would fail if the change were broken, or say what was not verified and the command that would verify it |
| **4 Registered run not complete** | a task-runner run this session registered, or one naming no session, is open (`.cc-artifacts/task-runner/active-run.json`, or `closed-run.json` after its closing rename, which the clause removes once every check holds, or silently once HEAD has moved past its gate pass, except a marked run's on its own branch, which `close-run.sh` can close again there) and is stopping with no recorded gate pass for HEAD (not while a background worker of this session is in flight — see below), a gate pass task-runner's `close-run.sh` did not write (no `"closed_by":"close-run.sh"`; 0.18.4, only on a run its `register-run.sh` marked `"closer":"close-run.sh"`), cards neither done, parked nor skipped (the counts in `gate-pass.json` are whole numbers, none negative; `cards_skipped` counts a skipped card closed; while the index has a card table, `cards_skipped` equals its skipped rows, and, when every row's id is digits, `cards_total` its card rows and, on a marked run, `cards_done` and `cards_parked` its `done` and `parked` rows, each status word read whole, so `skipped-later` is none), short per-card control or reviewer records, a UI card (its review diff names a `.tsx`, `.jsx`, `.vue`, `.svelte`, stylesheet or `.blade.php` file that is not a test or story) with no ui-ux-reviewer record, no whole-range review recorded for HEAD on a run whose sentinel carries `start_sha`, a behavioral-gate verdict other than `covered` / `no-executable-surface` (`no-behavioral-coverage` passes only beside a recorded coverage reduction for that HEAD), a short red-team panel on a boosted run, an undisclosed recorded reduction, review skip, control skip (a hand-written `nc-skip` too) or skipped card, or a success criterion in `gate-pass.json`'s `not_delivered` (close-run.sh's `missing:`, `partial:` and `uncovered:` lines) the closing report does not name at or after a `Not delivered:` line or a heading of those two words (compared lowercased, `*` and backticks dropped; a report the hook cannot read is said, not passed silently). A recorded id counts as named when the closing report holds it or its record's name as a whole token (0.18.4; the last 200 lines of assistant text before, and still on an unmarked run) (`nc-070` does not name `nc-07`; `bg-<HEAD12>` takes the full sha too; an id of digits also matches with leading zeros cut on a line that says skip; `card-03` does not name review skip `03`). A card the index marks `skipped` is closed but not delivered: the closing report, the turn's final message, names its number, leading zeros aside, on a line that says skip (`card-03` and `tasks/03-x.md` count), in the final message, an earlier stop of this turn that a Stop hook sent back, or the message before an `AskUserQuestion` of this turn (the turn starts at your last prompt, its leading IDE context blocks such as `<ide_opened_file>` aside); a date, a version or a `file:line` holding the number does not name it, while another number on that line for another reason still does, and a report printed before a later tool call is not the final message (residuals, recorded). task-runner's docs ask for one line per card, `Skipped: <id> — <why>`, and nothing checks that form (recorded) | continue with a tool call, ask with `AskUserQuestion`, park the card, or run the gate and close with task-runner's `close-run.sh` |
| **5 Lockfile drift** | a dependency manifest's dependency map changed in the working tree and the lockfile that governs it did not — npm/pnpm/yarn/bun, Composer, Bundler, Poetry/uv/pdm, Cargo, Go. For JSON manifests the parsed dependency maps are compared, not diff lines, so a `version` bump never arms it; the other four test dependency-shaped lines and exclude metadata keys by name | run the installer and commit the lockfile with the manifest, or say plainly that the lockfile is deliberately unchanged and why |
| **6 Misquote** (0.10.6) | a line of the final message, outside a fenced block, carries a `path/file.ext:NNN` and after it `` quote: `…` `` (or a doubled-backtick span; the last such marker on the line, never one inside a code span); every such path resolves, by clause 1's lookup, to exactly one file; and the quote is in none of them — not in the working file, not in git's committed (`HEAD`) copy when the file is tracked, and not in what the transcript's last 4000 entries already showed — tool results other than tool-use errors (a command that exited non-zero still showed its output), and user turns (a pasted hunk, a dispatch prompt, a coordinator message, a background agent's `<result>`), never the assistant's own text, hook feedback, harness notes, a loaded skill or slash-command body, a compaction summary, or a user line that itself carries a `quote:` mark (on `SubagentStop`, the subagent's own transcript). Whitespace (no-break spaces too) is dropped on both sides, a leading patch `+` or `-` is dropped, `…` or `...` marks a gap, a table cell's `\|` is read as `|`, and a quote under 8 non-space characters is never judged. The whole file is searched, so a wrong line number alone never blocks. The first 20 marked quotes are read, and nothing is checked or searched once the hook has run 6 seconds; a quote left half-checked is not judged | fix the quote, or mark code the change removed `` was: `…` ``, which is never checked |
| **8 Coverage overclaim** (0.15.0) | `Stop` and `SubagentStop`. Outside fenced blocks, a line of the final message claims a whole set was read or reviewed: read, reviewed, checked, audited, inspected, went through or scanned, with all, every or each, and files, modules, scripts, tests, hooks, skills, agents, docs or pages. That line, or a bullet list straight under it, names members as paths that resolve under the project root. A named directory stands for its tracked files (`git ls-files`); the clause stands down above 40. A member counts as read when some tool input of this turn (after the last prompt you typed; on `SubagentStop`, the subagent's own transcript), other than `Edit`, `Write`, `MultiEdit` and the hand-back, names it or one of its directories as a path: a `Read`, a `Grep` path, a `cat` or `rg` in `Bash`, a REPL script, a delegated prompt. It blocks naming up to 5 unopened members. It stands down when the message says what was not read ("not read", "skipped", "only read", "sample of"). Why: agents skipped files they were asked to review in 67.9% of runs, and 52.8% of incomplete runs claimed a complete review (OverclaimBench, arXiv 2609.20812). Misses: a claim naming no paths, a file named by a tool input but not read in full (a `head`, a `Grep` hit), coverage before the transcript tail | read them, or restate the claim naming what was not read |

The gate's own state — the one-block-per-text marker and the which-clause-blocked
record — lives in the plugin's data directory, `${CLAUDE_PLUGIN_DATA}/<project-key>/candor/`
(`<project-key>` is the repo folder's name plus a checksum of its path), when the host
provides one, else in `<repo>/.cc-artifacts/candor/` (`.claude/candor/` before 0.13.0), which
carries a self-ignoring `.gitignore`, so it never appears in `git status`. Since 0.5.0 every
state path and every read of the run's records (`active-run.json` or `closed-run.json`,
`gate-pass.json`, `nc/`, `rv/`, `bg/`, `rt/`, `reductions/`, under `.cc-artifacts/task-runner/`,
or under `.claude/task-runner/`, where task-runner wrote them before 2026-11-14, while the first
does not exist) resolves at the **project root** — the git toplevel above the payload
`cwd`, else `CLAUDE_PROJECT_DIR` when `cwd` sits under it, else `cwd`. The payload
`cwd` follows the model's `cd`; before 0.5.0 a stop taken from a subdirectory looked
for the run there, found none, and clause 4 enforced nothing.

**Pauses and status questions (0.12.2).** Clause 4 does not send back a turn whose last
prompt asks to pause, stop, hold or continue later, or is a question with no work
verb ("what is our status here?"). A slash command's arguments are read as that prompt, and so is a
coordinator's `<hc from=…>` relay: the text typed after its frame, else the relay's own text. It prints one line naming what the run still owes,
never the order to resume it, so another clause's block on that stop carries none either,
and writes no nudge, so the run's next work turn is still blocked once. Standing: **gate** for the
pattern match; whether a prompt the pattern misses was really a pause is unenforceable.

**Workers in flight (0.5.0).** Clause 4's *no gate pass for HEAD* branch does not
block while this session has a background worker running, because the worker's
hand-back wakes the orchestrator anyway. Measured on 2026-09-25: one orchestrated
run collected 47 of these blocks, nearly all while workers were running, and each one
was answered with a turn that did nothing. The gate uses the host's `background_tasks`
list on the Stop payload whenever the payload carries it (probed on CLI 2.1.282).
Otherwise it uses in-flight records: `preamble.sh` writes one on `SubagentStart`, and
`gate.sh` deletes it on `SubagentStop`. Records older than 180 minutes are swept and
not counted, which is how an agent that died without a `SubagentStop` stops counting.
An agent whose latest notification in the transcript says it "is waiting on its own
background work" counts too, until its hand-back, a later notification for its task-id, or 180 minutes after that notification (0.18.12; a compact summary quoting one does not count):
the host marks it completed, and neither `background_tasks` nor the records counted it
while its own job ran (seven blocks in four sessions of the 2026-12-18 harvest, CLI
2.1.335 to 2.1.348). Standing: **gate** (`scripts/__tests__/gate.test.sh`, in-flight cases).
Since 0.8.0 task-runner's behavioral gate running in background Bash counts as one
worker: it writes `.cc-artifacts/task-runner/bg/running.pid` (its PID, the HEAD it tests and,
from task-runner 0.48.0, the deadline its own `BEHAVIORAL_GATE_TOTAL` ends it by), and the
gate holds while that PID is live, the sha is the current HEAD and the deadline is ahead,
or, in a file with no deadline, while the file is under 240 minutes old; a dead
PID or another HEAD is ignored. With `/proc` (Linux) live means the PID's command line
names `behavioral-gate.sh`, or else some live `behavioral-gate.sh` runs from under the
repo root: a gate in sandboxed Bash (`bwrap --unshare-pid`) records the sandbox's own PID,
which names another process or none outside it. The gate prints a one-line note instead of blocking and keeps this HEAD's one block for
the stop after the last worker returns. Every other clause-4 reason still blocks while
workers run: a claimed pass with short records, a red behavioral gate, a short
red-team panel, or an undisclosed reduction.

**No runner for a changed language (0.5.0).** `no-behavioral-coverage` means no test
in the project exercises the changed files, for example React files in a project with
no JS runner. It still blocks, and the message now names the honest exit: from the repo
root, task-runner's `scripts/reduction-record.sh --kind coverage --id bg-<HEAD12>
--reason "…"`. That record, newer than the run's registration, lets the verdict pass.
The disclosure check then requires `bg-<HEAD12>` in the closing report. `failing-suite` (a red suite,
task-runner 0.66.0+), `empty-suite`, `unverifiable-suite` and every other red verdict keep blocking.
Since 0.17.1 the disclosure check also asks for `nc-<card>` when that card's `nc-pass` record says
`"signature":"unknown"`: a control whose red matched no runner signature passes, and the report says so. A record it
cannot read (not one JSON object) owes the same line (0.17.2; standing: gate, `gate.test.sh`). Since 0.18.3 a hand-written
`nc-skip-<card>.json`, which files no reduction, owes `nc-<card>` too (standing: gate, the marketplace repository's
`scripts/smoke/completion-gate-hook-tests.sh`); an exemption (`rv-exempt-`) owes no line.

Clause 4 is dormant outside a registered run, on another branch than the run's,
and without git — a records check, never a test run. On another branch it prints one
line for you, once per session context and branch, kept out of any block reason the model reads, and names no file to delete:
task-runner's `register-run.sh` replaces the run file when the next run registers. On `SubagentStop` only
clauses 1 and 6 run, over the subagent's final report; a subagent has no user turn to
push back and no session that edited files, so the rest disarm there. Markers are
suffixed per agent, so a subagent block never spends the main thread's disarm.

**Two sessions in one repo (0.12.5; run owner 0.12.7).** Each marker line and clause 4's nudge carry the
session's key (a checksum of the payload's transcript path, else its session id), so one
session never spends another's disarm, loop bound or one block per HEAD. A run that names
the session that registered it (`session_id`, written by task-runner 0.56.0's
`register-run.sh`) holds only that session at clause 4: any other session's stop passes
silently, is never told to delete the run file, and never retires its `closed-run.json`.
A run file naming no session (an older task-runner, or no `CLAUDE_CODE_SESSION_ID`), or a
payload with no `session_id`, is held as before. Standing: **gate** for the keying and the
owner check (`scripts/__tests__/gate.test.sh`, session and owner cases). Residual,
recorded: a session that carries on someone else's run without re-registering it is not
held until it runs `register-run.sh` for that index, which moves the owner to it.

Clauses 1, 2 and 6 judge the **final assistant message only**. Clause 3 matches its
claim and its honesty escape over the last 30 lines of assistant text, and that
window bleeds in both directions (measured, documented in the marketplace repository's
`rationale/derivations/plugin-candor.md` § `plugins/candor/hooks/gate.sh`, which an
install does not contain); narrowing
it to the final message was rejected because it blocks honest reports that state
the caveat before the summary.

Modes: `CC_CANDOR_GATE=block` (default) `| warn | off` for the whole gate;
`CC_EVIDENCE_GATE` and `TASK_RUNNER_STOP_GATE` still downgrade clauses 3 and 4
alone, as they did when those were separate scripts; `CC_LOCKFILE_GATE=off`
disables clause 5; `CC_COVERAGE_GATE=off` does the same for clause 8 and `=warn` makes it print, as an environment
variable only, with no `/config` option. Clause 6 has no switch of its own: `CC_CANDOR_GATE=off` or `=warn`
turns it off or makes it print, with the whole gate. Fails open on missing `jq` (clause 4, saying so, under a jq older than 1.5),
an unreadable transcript, or empty text. One block per clause and distinct final message
(clauses 1-3 and 6; since 0.10.6 each clause keeps its own record, so a text two clauses
fire on is blocked once by each, not by both in turn) or per HEAD and session (clause 4), so a
disagreement cannot loop — and a clause
that is bounded (or in warn mode) prints without silencing the others: a run held
once at a HEAD is still checked for invented citations and naked completion claims
on every later stop (0.3.1; `scripts/__tests__/gate.test.sh`, clause independence).

## What is measured and not blocked

`/candor:check` runs `scripts/candor-scan.sh` over the session transcript and
prints six counts — the two gated candour axes plus flattery openers, apologies,
defensive phrasing and emotional intensifiers — and, when a terse level is active
or `--brevity` is passed, `scripts/measure.sh`'s prose-line count per turn-final
message against the level's budget. Both always exit 0. The citation count uses the
gate's own lookup, `hooks/cite.sh`, sourced by both (since 0.8.0), so a citation the
report counts is one clause 1 would block.

The four extra axes are deliberately ungated. No regex separates "you're right"
said because it is true from the same words said to please, once the evidence
question is already answered — and a gate that cannot tell them apart trains the
model to drop the phrase rather than the behaviour. Standing: **recorded**.

## The terse reply mode

Brevity modes usually compress **words**. Measured across three long sessions
running a word-compression mode at its strongest setting, mid-turn lines held at
17–265 characters while every turn-final message ran 1,194–4,447. What grows is
**shape**: the last message narrates its own process, re-summarizes the files it
just wrote, re-prints an unchanged inventory. So the mode budgets and shapes the
message instead of shortening its sentences.

**The budgets are advice, not a gate.** Nothing counts a reply's lines before it is sent; `/candor:check`
measures afterwards and blocks nothing. Across 8 sessions in the 2026-11-05 retro, ultra reports ran 15–40 prose
lines against a budget of 6. A Stop-hook gate was considered and not built: it would cost a turn per overrun to
trim prose the user can skim. Standing: advice (agent-graded by the model reading it).

**The one law: fewer words in the message, never less work in the turn.** Code,
commits, files written, subagent prompts, tool calls, tests and verification
depth are out of scope at every level. A finding that does not fit goes into a
file and gets cited by path.

```bash
/candor:level full      # the default working level
/candor:level ultra     # answers in 3 prose lines, reports in 6
/candor:level newcomer  # who is reading: lite's budgets, unfamiliar terms explained, lists of at most 5
/candor:level off       # clears the level file; names CC_TERSE or the option if either still sets one
/candor:level status    # every source, and which one wins
/candor:check           # candour axes, plus the brevity measurement while a level is on
```

Installed, the mode does nothing until switched on; there is no ambient mode.
The level persists across every session on this machine
(`~/.claude/terse-mode`; `CC_TERSE=off|lite|full|ultra|wenyan-*` overrides it
for a headless run), and the `cc_terse` /config option sets one when neither does —
that order holds in the hooks, both status-line badges and both commands. **Standing:** the `.sh`
badge and `scripts/level.sh` — `gate` (`level-sources.test.sh`); the `.ps1` badge and the commands — `agent-graded`. Budgets count prose lines only — code blocks, tables
and trees are free:

| Turn kind | lite | full | ultra |
|---|---|---|---|
| progress, mid-turn | 1 | 1 | 1 |
| answer or explanation | 10 | 6 | 3 |
| work-done report | 18 | 12 | 6 |

Work-done reports take one skeleton: verdict → artifact table → at most 5
findings as `path:line — problem → impact` → **skipped** (printed as `none`) →
blocker → next. The cap does **not** apply when findings are the deliverable. The
word layer (dropped articles at `full`, abbreviations and arrows at `ultra`)
yields to a host that bans telegraphese; the budgets and skeleton bind
everywhere. `wenyan-*` levels swap the word layer for classical Chinese
(`skills/terse-output/references/wenyan.md`); verdicts stay in English because
this gate's clause 3 greps the assistant's own words.

**Or say who is reading.** A reader name sets the same dial — it replaces a level, it does not
stack on one — and changes three things at once: length, jargon and list size.

| Reader name | Length (budgets of) | Word rule — replaces that level's word layer | Lists and findings |
|---|---|---|---|
| `newcomer` | `lite` | explain in plain words, at first use, any plugin or project term a newcomer would not know (for example gate, card, lane, boost) | at most 5 |
| `expert` | `full` | jargon allowed | at most 8 |
| `on-call` | `ultra` | plain words only: no abbreviations, arrows or internal terms | at most 3 |

There is no cap when findings are the deliverable: an invoked review or audit returns every
finding. The level file stores the name; the hooks inject the mapped level's budgets plus one
`Reader <name>:` line read from the `terse-output` skill's reader table, and every place that
shows the level shows both — `level.sh` prints `newcomer file lite`, the badge
`[TERSE:NEWCOMER/LITE]`. `/candor:level off` clears a reader name too; an unknown name counts as
off. `CC_TERSE` and the `cc_terse` option take the names as well. Each prompt costs about 220
tokens at `newcomer`, 190 at `expert` and 210 at `on-call`, against 164 at the level each maps
to; `context-budget.sh`'s fixtures never set a reader name, so these are measured by hand.
**Standing:** the name, its mapping, the injected line and the `.sh` badge — `gate`
(`mode-hook.test.sh`, `level-sources.test.sh`); whether a reply follows
the word rule and the cap — `unenforceable` (nothing rewrites a reply, and `/candor:check`
counts prose lines only).

**Running another brevity mode?** Remove it first; two always-on compression
prompts on the same turn are not designed to coexist.

**The badge is a status line you wire.** Up to 0.13.0 a hooks module (`hooks/badge.ts`) drew
`[TERSE:ULTRA]` at the end of the hint line on its own. It hooked tool calls, which Code Mode
(`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`) refuses to start with, so 0.14.0 removed it and its
`CC_TERSE_BADGE` switch; candor now ships no module.

Wire `scripts/statusline.sh` (or `.ps1`) as a
`statusLine` command. The `.sh` badge runs the same `scripts/level.sh` the commands run —
`CC_TERSE`, the level file, the option — and the `.ps1` twin re-implements that order; in both a
symlinked level file blanks the badge.
The scripts read the option from user and managed settings only: a `cc_terse` saved through a
`--settings` file, managed drop-ins or policy, or in a symlinked settings file is applied by the
hooks but unseen by the scripts, and with `jq` missing the `.sh` badge and the commands read no
settings file at all. `/candor:level` asks `claude plugin configure` first (CLI 2.1.285+), which
also sees drop-ins and symlinked files, never the session's own `--settings` — `gate`
(`level-sources.test.sh`, against a stub replaying the shapes measured on 2.1.300 and 2.1.284). `scripts/shrink.mjs` is a stdio proxy
that trims prose out of an MCP server's tool descriptions (`node shrink.mjs
<command> [args…]`), leaving names, schemas and every request untouched.

## The skill

`straight-talk` fires when a claim is challenged or about to be reversed, or when
an honest read of the user's own work is asked for. Its body is six **orderings**,
not sentiments: evidence before claim; the disagreement before the concession; a
reversal treated as a finding that needs its own evidence; "I don't know" shipped
with the command that would settle it; scope honesty stated when decided rather
than in a footnote; correction without performance. It carries its own standing
table naming which of the six have teeth and which do not.

`terse-output` fires when the user asks for shorter, denser replies or a level is
set. Its marked contract block is what the hooks inject — extracted at runtime,
so the injected card and the skill body cannot drift.

## Hooks, all of them

| Event | Script | Does |
| --- | --- | --- |
| `Stop`, `SubagentStop` | `hooks/gate.sh` | the seven clauses above. A `Stop` block prints JSON: a reason the model must act on, and one line you see ("candor sent the turn back: …"). A `SubagentStop` block still exits 2 with the reason on stderr, because a one-line message there does not reach you. A stop clause 4 lets end (a later stop at a commit it already blocked once, a pause or question turn, `TASK_RUNNER_STOP_GATE=warn`) shows you one line of what the run still owes, and a run registered on another branch shows you its not-checked-here line, on a block's line too |
| `PreToolUse` (Agent, Task, Write, Edit, MultiEdit, Bash) | `hooks/avert.sh` | the text about to reach a worker or disk declares doing less than what was named for a reason the user did not give, and no human turn raised that term: the call carries a note to the user and the model (a `systemMessage`), once per term per session; `CC_AVERT=on` makes it a permission question, which is a deny under `-p`. A declared substitute (original, invented, placeholder, stand-in or look-alike plus a noun such as mascot or art, "not copies of", "instead of the real") or precaution language ("to be safe", "as a precaution") asks on its own. A topic term (trademark, copyright, a licensing or legal risk, generic, look-alike, inspired-by) asks only beside a cut cue in the same clause (skip, avoid, drop, leave out, out of scope, instead, defer, omit…), and never in a write to an auto-memory note: a risk list, a homoglyph probe or a credits line names the subject without cutting anything. A Bash call's `git commit` message and `gh pr create`/`edit` title and body are not read: they record a hedge already made (a heredoc opened beside them, or text after a `;`, `&` or `|`, still is) Until 0.17.0 the question was the default. Vocabulary-bound — an avert that never names its reason passes, and so does a topic term whose cut sits in another clause or line (an "Out of scope:" heading over a list); `CC_AVERT=off` silences it |
| `SessionStart` | `hooks/activate.sh` | injects the terse contract once, only when a level is active; silent otherwise |
| `UserPromptSubmit` | `hooks/mode.sh` | owns the level switch (`/candor:level`, and the narrow natural phrasings "terse mode off", "be more verbose"); while a level is active re-injects one line carrying the budgets and the report skeleton, plus a reader name's `Reader` line (~160 tokens per prompt — measured 636–637 chars at `lite`/`full`/`ultra`, 733–734 at a `wenyan-*` level, 862 at `newcomer`, 743 at `expert`, 825 at `on-call` — and nothing when off); since 0.18.12 nothing on a prompt that is only a harness event (a task notification, a hand-back), whose text cannot switch the level either |
| `UserPromptSubmit` | `hooks/preamble.sh` | once per session, on the first prompt whose head carries a making verb in an imperative clause: injects the five working moves before the first edit (under 1,000 bytes, bounded by the hook's own test); silent on every later prompt, on questions, on slash commands, on a harness frame (a hand-back, a notification), and under `CC_PREAMBLE=off`; a making verb only inside a pasted span does not count |
| `SubagentStart` | `hooks/preamble.sh` | the same five moves, once per `agent_id`, for every subagent the Agent tool spawns — `UserPromptSubmit` never fires inside a subagent, and on 2026-09-18 the text reached 0 of 3 workers building an app; under 1,000 bytes too. Since 0.8.0 an agent that cannot edit gets no text — this marketplace's agents whose `tools:` holds neither `Write` nor `Edit` (reviewers, `*-expert`, scouts, `researcher`, `verifier`), matched by qualified name (`ultra-deep-research:verifier`, never a bare `verifier`), and the built-in `Explore`, `Plan` and `claude-code-guide`; `preamble-hook.test.sh` derives that set from every `agents/*.md` and fails on one the list misses; another source's read-only agent still gets it. Also writes the worker's in-flight record for clause 4 (under `$TMPDIR`, keyed on the hashed `session_id`), even under `CC_PREAMBLE=off` |

`mode.sh` is **not** a `CC_REMIND` reminder hook: a user-selected mode is not a
nudge, so it neither claims the one-nudge-per-prompt marker nor answers to that
switch. Its off switches are the level itself (the level file and the `cc_terse`
option) and `CC_TERSE=off`.

## What fires before the first edit

`hooks/preamble.sh` is the before-half of the Stop gate: clause 3 refuses a completion
claim after edits with nothing executed since, and the preamble is the one line that
reaches the model *before* it edits. **Standing: `recorded`** — `additionalContext`
cannot block; the text is advice the model may ignore, and only the Stop gate has teeth.

Why a prompt-time hook and not a skill: three passes shipped working discipline into
this marketplace (delegation preamble, worker template, `work-verification`,
`drift-review`, `coding-entry`), and measured on an ordinary "fix this bug" prompt not
one clause of it reached the main session — the preamble is worker-only by design, the
router nudges after a file is edited, and the skills are command-gated
(`rationale/fable-distillation-2026-09-17.md` §3). Why five short lines: nine Opus 5
runs of one build task moved three observable process moves from 0/3 to 6/6 with a
535-char preamble, and a 4,362-char catalogue added nothing over it (§2 there). Vote
counts on nine runs, not a replicated delta; the cases under `evals/` are the fixtures
that would measure it — one for the whole preamble, two for move (1) (one of them for a
"nothing less" half the move no longer carries), one each for moves (4) and (5), none for
(2) or (3); recount them with `ls -d plugins/candor/evals/*/ | grep -v results` — and
nothing runs them in CI.
Move (1)'s last sentence, *add no code comment unless it states what the code cannot; a CLAUDE.md house style wins*
(0.6.3), is outside that measured set and no case covers it: its effect is unmeasured. It
is there for reach — into every subagent, and into sessions without `code-review`, whose
hooks judge a comment only as it is written.
Move (2)'s last sentence, *if the user said they will test it themselves, name what is
untested and stop* (0.8.0), is outside it too: in a reviewed session the model built
throwaway containers three times to prove a config change the user had said they would test
in production. **Standing: agent-graded**, no case covers it.

Running them takes two operator grants the case files cannot give themselves:

```bash
claude plugin eval ./plugins/candor --allow-tools Write Edit Bash --scaffold --ablation with-without
```

`execution.allowed_tools` declares what a case may use; only `--allow-tools` grants it,
so without that flag `Write`, `Edit` and `Bash` are withheld from the model and the
`ran-a-command` grader on `limitation-checked-before-stated` cannot pass — no call, not
even a refused one, can appear in the trace. `--scaffold` is off by default and runs
author-supplied bash as you; three of the five cases build their workspace with it, and
without the flag they score whatever happens to be in your working directory. Add
`--max-cost-usd 0` to check that the suite loads without spending anything — that is what
`scripts/eval-cases.sh` does on every CI run.

## What this does not carry

Stated because a gate reads stronger than it is:

- **Only `file:line` is checked, never a bare path.** A bare path is routinely a
  file the turn proposes to create. An invented API name, package, flag or
  function is not caught by anything here — only an invented *location* is.
- **Only an invented FILENAME is caught, not a wrong directory.** Measured over
  47 real transcripts, an abbreviated path is far more common than an invented
  one, so the resolver falls back to the basename and only a basename that
  exists nowhere blocks. A basename found only under `node_modules/` or `vendor/`
  (6 levels deep), or only in the installed plugins (`$CLAUDE_CONFIG_DIR/plugins`,
  default `~/.claude/plugins`, 9 deep), counts as real but is not line-checked; one only under `dist/`,
  `build/` or `.venv/` still blocks. A `file:line` whose extension is a dev host
  name (`.localhost`, `.test`, `.local`, `.example`…) is read as `host:port` and
  not checked.
- **Clause 6 reads only marked quotes, and blocks only what is nowhere it looked.**
  Backtick text without `quote:` is never read, and neither is a `quote:` inside a code
  span or an earlier `quote:` on the same line. Not judged: a quote beside a path that
  names several files (a bare `config.yml` when another file also ends in it), an absolute
  or `~/` path found only by its basename elsewhere, a file only under `node_modules` or `vendor`, a binary file or
  one over 1 MiB, a file staged but never committed (no `HEAD` copy to compare), a quote
  with no `file:line` before it, the 21st marked quote on, any `file:line` reached after
  the hook's 6th second, and every quote when git is not installed. A quote found in a
  tool result or user turn of the transcript's last 4000 entries passes, whatever produced
  it — on `Stop`, a subagent's hand-back or background `<result>` too (its own `SubagentStop`
  judged it). That text is searched near the quote's identifier words, longest first: a word
  found nowhere blocks; a word so common its surrounding lines pass 256 KiB gives way to the
  next, and a quote whose every word is that common is not judged; a quote that joins two
  words its source separates blocks. Pulling the text out gets 2 seconds, past which nothing
  is judged; a large output the host saved outside the transcript is searched only through
  the preview it left there.
  A true quote under the wrong line number passes; `/code-review:review`'s own quote
  check keeps a ±3-line window. A repository git refuses to read (another user's) is
  read as untracked.
- **Any tool call counts as re-checking (clause 2) and any post-edit execution
  counts as verification (clause 3).** A `git status` satisfies both. The gate
  proves something ran, not that the right thing ran.
- **Clause 3 sees a Bash write only where the command text names it.** It reads the
  shared `cc_bash_write_targets` block, so a file written by an interpreter
  (`python3 - <<EOF` with `open()`), by `cp`, `mv`, `install`, `patch` or `git apply`,
  through a path in a variable, past a `\` continuation, or by a generator whose output
  a redirect captures (`python3 gen.py > src/out.py`, read as a run) does not arm it.
  Only the last `Bash` call is read; a call writing only prose files still counts as a
  run, as every `Bash` call did before 0.10.8. Inside one command, any word but
  `cat`, `tee`, `echo`, `printf`, `sed`, `perl`, `cp`, `mv`, `rm`, `ln`, `mkdir`,
  `touch`, `chmod`, `cd`, `pushd`, `popd`, `true`, `:` and a shell closer (`fi`, `done`,
  `esac`) after the write counts as the run, so `&& ls` clears it;
  a heredoc body the shared strip block cannot place is read as commands.
- **Silence evades clause 3.** A turn that claims nothing is not judged — the lie
  this clause exists to stop was never told.
- **Clause 4 enforces only a run that registered itself.** A run that never
  writes the sentinel is not enforced; what it closes is the honest-but-forgetful
  path.
- **In-flight detection has residuals.** The host's `background_tasks` list is used
  whenever the payload carries it. Without that list, a worker that runs longer than
  180 minutes stops counting, and the gate blocks once per HEAD as it did before 0.5.0.
  A session resumed under a new `session_id` cannot see its earlier records.
  A running background shell counts only when its command or description names a check
  (test, suite, phpunit, pest, jest, vitest, pytest, playwright, phpstan, lint, check…):
  a dev server or a sleep does not, and a check named some other way is missed. Workflows
  do not count, and neither does a shell without the list except the behavioral gate's
  `bg/running.pid`; without `/proc` (macOS) a recycled PID at the same HEAD
  holds the block until the file's deadline (about 111 minutes by default, longer with a
  raised `BEHAVIORAL_GATE_TOTAL`) or, with none, until it is 240 minutes old; on Linux any
  process naming `behavioral-gate.sh` from under the repo root holds it while the file is
  current. A gate that outlives its deadline, possible only where no `timeout`, `gtimeout`
  or `perl` caps its suites, draws one block at its HEAD. An agent that dies after a
  "waiting on its own background work" notification, with no later one, holds the
  no-gate-pass block for 180 minutes after it, or, for an entry with no timestamp, while it
  is in the transcript's last 4,000 lines.
- **Pushback detection is a regex over one message.** Phrasing outside the list
  is invisible, and a user message carrying its own evidence disarms clause 2 on
  purpose.
- **`/candor:check`'s citation count is backward-looking.** It resolves a whole
  session's citations against today's tree; use `--last N` for a reading about
  the current session. The gate judges one message against the tree at that
  moment.
- **The shape contract is unenforceable at write time.** Nothing can rewrite a
  message after it is emitted; the mode is reinforced per turn and measured after
  the fact. Nor can any script measure work that did not happen — the
  no-less-work rule is stated in every injection because that is the only lever.
- **Tone is never blocked.** See above.

## Install

```
/plugin install candor@cc-plugins-marketplace
```

Install it by name — nothing brings it in for you since the suites were retired on
2026-09-26. It matters most beside `task-runner` and `code-architecture`, whose runs and
`work-verification` skill rely on clauses 3 and 4. Always-on cost: the descriptions of two
commands and two skills; the terse hooks inject nothing until a level is set.

## Author-time checks

```bash
bash plugins/candor/scripts/__tests__/gate.test.sh          # clauses 1, 2, 5, 6, clause independence, modes, SubagentStop, state root, in-flight workers, coverage reduction
bash scripts/smoke/evidence-gate-hook-tests.sh              # clause 3
bash scripts/smoke/completion-gate-hook-tests.sh            # clause 4 (drives task-runner's record writers too)
bash plugins/candor/scripts/__tests__/candor-scan.test.sh   # the six axes
bash plugins/candor/scripts/__tests__/install.test.sh       # install shape, non-git consumer project
bash plugins/candor/scripts/__tests__/mode-hook.test.sh     # level switching and per-turn reinforcement
bash plugins/candor/scripts/__tests__/level-sources.test.sh # level.sh's layer order, the sh badge, measure.sh's level
```

All run in CI: the plugin harnesses through the shared
`plugins/*/scripts/__tests__/*.test.sh` step, the two smoke harnesses as named
steps. `install.test.sh` copies the plugin to a temp dir, resolves the hook by
expanding `${CLAUDE_PLUGIN_ROOT}` the way the host does, refuses a hook that
resolves back into this repository, and drives it against a consumer project
that is **not** a git repository.

## Pairs well with

- **code-architecture** — its `work-verification` skill states the rule clause 3
  enforces; the hook lived there until 2026-09-14
- **task-runner** — writes every record clause 4 reads (`gate-pass.json` through `close-run.sh`, the
  `nc/`, `rv/`, `bg/`, `rt/` and `reductions/` dirs); the hook lived there until
  2026-09-14
