# overseer hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the files named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-overseer.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved. The usage text `program.sh` and `skill-path.sh` print from their own comment lines stayed in the files.

## plugins/overseer/hooks/announce.sh

### Header

```text
Absolute-path shebang: the fail-open guarantee must hold under a stripped PATH.
SessionStart announcer for the `overseer` plugin. Prints ONE line when the project
has an open program (a milestone that is neither done nor parked) so a fresh session
knows to /overseer:resume instead of starting cold. Resolves the project the same way
program.sh does — the git toplevel of the session cwd, else the cwd itself — so a
session opened in a subdirectory is still announced. Silent when no program exists,
when every milestone is done or parked (that program is closed; `program.sh close`
archives it), or on any error. Pure read — writes nothing.
Killed (timeout 10s): prints nothing; the resume command still works, so a missed
announcement costs one manual /overseer:status, never state.
```

## plugins/overseer/hooks/track-read.sh

### Header

The `# context-key-ok:` marker and its reason stay in the file unchanged.

```text
Absolute-path shebang: the fail-open guarantee must hold under a stripped PATH.
PostToolUse on Read for the `overseer` plugin — the read ledger behind the read-before-record
gate. While a program is open in the session's project, every Read of a regular file appends
one row, "<epoch>\t<session_id>\t<physical path>", to <project>/.claude/overseer/.reads.
`program.sh evidence add --file X` then refuses a file no Read in THIS session touched since
X last changed: a screenshot nobody opened proves nothing, and before this ledger "the file
exists, not what it shows" was the plugin's own unenforceable row. Lifted from the
verify-gate in anthropics/cwc-long-running-agents (a PreToolUse deny unless the evidence
file was Read first); here the deny sits in program.sh, which is where accept already lives.
Prints NOTHING on stdout — zero context cost per Read. Silent when no program is open in
the project (every non-overseer project pays nothing), on a relative path that does not
resolve, on a missing file, and on any error. Killed (timeout 5s): the row is lost and
program.sh says the gate is inactive for the session, never that the file was read.
LIMITATION: a Read proves the bytes reached a context, not that a judgment was made on
them; that half stays agent-graded. A subagent shares the parent's session_id, so a
browser-tester's Read counts for the session that dispatched it — intended: the walk may
be delegated, the look must happen somewhere in this session.
```

### IDE reads

```text
`.*read_file` covers an IDE-MCP read, which uses the same `file_path` key (JetBrains
MCP schema, read 2026-09-14). A session reading every artifact through the IDE would
otherwise satisfy no evidence kind that requires the artifact to have been opened.
```

## plugins/overseer/scripts/program.sh

### Header

```text
program.sh — the overseer's state machine. The ONLY writer of .claude/overseer/program.json
(serialised by an O_EXCL lock file, so two invocations of this script cannot lose each other's write).

What it gates: a milestone cannot reach `done` without the evidence kinds its KIND's evidence
profile requires (kinds.tsv column 4 — `ui`, the default: the nine-kind browser walk; `headless`:
`tests` + `run-log`, for a kind with no screen); accept exits 2 and lists them; every file kind
must carry a --file that exists at add time AND at accept time (a deleted screenshot
un-accepts); every required
evidence row must be newer than the last worker/follow-up dispatch that passed `dispatch check`
(a walk recorded before the last fix cycle is a walk of older code); at least one dispatch
under the milestone passed `dispatch check` unchanged since (recorded in dispatch/.gated —
a file that never went through the check is not a gated dispatch, whatever it pins); the
kind's skill groups are pinned by paths that EXIST; a hands-off program must carry at least
one ASSUMED decision before its first accept; statuses, kinds, sizes and rigour profiles come
from fixed vocabularies. What it does NOT check: that the evidence is true — a screenshot of
the wrong page still passes; the acceptance reference says why that residual stays.
```

### Evidence profiles

```text
Evidence profiles (kinds.tsv column 4) — what `accept` demands of a milestone of that kind.
`ui` is the default and the original nine: a milestone with a screen is proven in a browser.
`headless` exists because that list is impossible for a kind with no screen — a research pass or a
CLI/script/library change can never record a viewport, so every such milestone ended `parked`
(measured 2026-09-16, a program run over this marketplace itself). Its two kinds are the two a
script CAN check: the suite ran, and the command the milestone exists to make work ran and was
captured. Both are file kinds, so `accept`'s "every row points at one file" WARN still bites.
```

### The recordable vocabulary

```text
the recordable vocabulary is every profile's kinds plus the optional ones: a headless milestone
that did open a browser may record the screenshot, and a `ui` one may record its run log
```

### lock

```text
lock: bash's noclobber creates the lock file with O_EXCL inside the shell itself. Not mkdir(1): uutils
coreutils (Ubuntu 26.04's /usr/bin/mkdir) stats first and exits 0 when its mkdir(2) loses the race, so two
writers held the lock at once and 20 concurrent `evidence add` kept 14-19 rows (measured 2026-10-07).
Not flock: macOS does not ship it.
```

### kind_profile

```text
kind_profile <kind>: column 4 of the kind's row — its EVIDENCE profile. Absent (every row written
before profiles existed) reads as `ui`, so the nine browser kinds stay the default for a kind with
a screen; `milestone add` refuses any other word, or a typo here would silently demand a browser
walk of a headless milestone — the failure this column was added to fix.
```

### session_root_check

```text
session_root_check: this Claude session's transcript lives under ~/.claude/projects/<encoded cwd>/;
when that cwd is not this project, the pipeline commands (taskmaster, task-runner, craft) are
unreachable and both simulations ran on hand-dispatch without noticing. Fail-open when the
session id or transcript is unknown (plain terminal, other harness); refuse when it is known and foreign.
```

### pinned_groups_status and pins_in

```text
pinned_groups_status <kind> <files...>: one line per group: "ok <group>" / "missing <group>" / "uninstalled <group>".
A pin counts only when the path EXISTS — a review found the text match alone let /nowhere/…/SKILL.md close an
auth milestone. `stack` is installed only when a project skill or a laravel/web-dev cache skill really is there.
pins_in <files...>: every …/SKILL.md path in the files that EXISTS, one per line. Two passes per line: the strict
match stops at a space, the lenient one allows spaces inside the path (a project under "…/my proj" could never pin
its own skill); a lenient over-capture across two pins on one line is a path that does not exist and drops out.
```

### gated_files

```text
gated_files <id> [kind-filter]: the dispatch files under milestones/<id>/dispatch/ whose current checksum matches the one
`dispatch check` recorded at its last exit 0 — a file edited after the check, or never checked, is not gated
```

### record_gated

```text
record_gated <file> <kind>: the row accept reads — checksum, kind, basename (the last row per file wins). Only a file
under its milestone's dispatch/ dir is recorded; a prompt checked elsewhere passes but is not a milestone dispatch
```

### evidence add: read-before-record

```text
read-before-record: hooks/track-read.sh appends "epoch\tsession\tphysical path" per Read while a
program is open. A file kind needs a row from THIS session at or after the file's last change —
a screenshot nobody opened proves nothing, and one re-captured after the look is unread again.
No session id (plain terminal) or no row at all for this session (hook not loaded) → WARN and
record, fail-open said out loud; a session that read other files but not this one → refused.
```

### accept: gated dispatches only

```text
only dispatches that passed `dispatch check` and are unchanged since count: a review closed an auth milestone
with zero dispatch files and a hand-written pin to a path that did not exist
```

### accept: stale evidence

```text
a walk recorded before the last worker or follow-up dispatch walked older code (simulation 4 ran three fix
cycles after its first browser pass); the newest gated worker file's mtime is the line every required row must be after
```

### accept: sized vs actual

```text
the size was a roadmap guess; print what it actually took next to it so the next milestone's guess has an anchor
(nothing scores the miss — the bands would be invented; the reader compares)
```

### accept: the process-cost line

Written 2026-10-29 when it shipped (0.7.4), not moved from code. After the `actual:` line, accept prints the shared block's line (`rationale/derivations/templates-and-blocks.md` § `templates/blocks/process-cost.md`), pasted above the command dispatch.

One start, computed once, feeds both the cost line and the `actual:` minutes: the earliest of the milestone's `briefed` and `building` history times and the gating times stored in `dispatch/.gated`. `queued` is when the roadmap was written, which can be days before any work, and a reader dispatch can come before the brief. The times are compared as `%Y-%m-%dT%H:%M:%SZ` strings. Until fix cycle 1 the `actual:` minutes counted from `briefed`/`building` only and the cost line also read dispatch files' modification times, so the two lines could disagree, and an edit to a dispatch file moved the start.

`dispatch check` appends the gating time as the fourth field of its `.gated` row (`<checksum> <kind> <file> <time>`). A row written before 0.7.4 has three fields and still gates: `gated_files` strips a trailing time before it names the file, and the `awk` that keeps the last row per file keys on field 3 in both shapes. With no history time and no stored gating time the line says the start is unknown, and the `actual:` minutes read `-`.

Accept's exit status does not depend on the line. It reads only the session that runs accept, so a milestone delivered across sessions shows that session's part; the line says nothing about other sessions, and that is the residual.

### accept: the next step

```text
the moment after accept is where simulation 4 stopped (m1 of 3 done, "resume later", nobody there): say the
next step here, at the decision point, not only in the skill text the model read two hours earlier
```

### resume: the five lines

Written 2026-10-29 when it shipped (0.7.5), not moved from code. The program this repository ran (`marketplace-ux-dx-ax`, 19 milestones) needed a hand-written `RESUME.md` to be picked up across sessions; m1's audit filed a suggestion to generate that note from the state files instead. On demand only, by the user's check-in answer of 2026-10-29 (decisions.md): `program.sh resume` and `/overseer:resume` print it, and the SessionStart hook stays one line, so nothing is added to every session's context.

- **Now** prefers a milestone in progress (briefed, building, accepting) over `NEXT_FILTER`'s pick. `NEXT_FILTER` takes the first open milestone in roadmap order whose dependencies are done, which can be a queued one ahead of the one being built; `milestone set` does not check dependencies, so a milestone in progress may not be runnable at all.
- **100 characters** are counted as code points by jq (`length`, string slices), not bytes, so a goal in a non-Latin script is not cut early. The last line names paths relative to the project root: the absolute path to `suggestions.md` in this repository's worktree is 117 characters on its own.
- **A bad `program.json` still prints five lines and exits 0.** Lines 4 and 5 read their own files, so the reader keeps the last decision and the suggestion count; `program.sh status` exits 5 with the parse error, which is where to look next. The validity check also requires every milestone to be an object, because jq stops with an error, not a line, on a milestone that is not one.
- The newest decision is the last row by position in `decisions.md`, read the way `program.sh log` reads it (` | ` separates the columns), so a decision text holding ` | ` is cut there.

### dispatch check: the preamble's path

```text
resolved like a skill pin (skill-path.sh: the CLI's enabled install, else the newest cache dir that has the file) —
`find | sort -V | tail -1` across two marketplaces picked the alphabetically later marketplace's older version
```

### dispatch check: followup

```text
a message to a worker that is still alive: the preamble is already in its context, so the
follow-up must SAY it still binds, keep the scope lock, verify and return shape, and name the
dispatch file it continues — simulation 2 sent two of these with none of that recorded
```

### dispatch check: the preamble is worker discipline

```text
the preamble is worker discipline — implement, verify, full suite. A reader/reviewer carries none of it: gating
it in put "run the full check suite" verbatim into every prompt that also had to say "you write no file"
```

### dispatch check: every clause line

```text
every line of every numbered clause, not only its first: clauses 2-9 of the canonical file span two to ten lines,
and "skip diagnosis and guess" on clause 2's second line passed the first-line check. Whitespace is folded so a
reflowed paragraph still counts as verbatim; a changed word does not.
```

### dispatch check: MODEL

```text
MODEL: the seat's model, bound by the program tier — a dispatch that names none inherits the session
model silently, which is how simulation 3 ran its card workers on the most expensive tier without a decision
```

### dispatch check: size routes the pipeline

```text
size routes the pipeline: S may go straight to a worker; M+ is briefed to taskmaster, and the proof it was
is a card index newer than the brief. "The brief is so complete grill would ask nothing" is not a reason —
both earlier simulations said exactly that for every milestone they hand-dispatched
```

### dispatch check: the card index

```text
the index must name this milestone (its dir or heading: 2026-09-12-m2-landing, "# m2 landing") and be newer than
the milestone's registration — not newer than the brief: amending the brief mid-milestone (normal) made the
index look stale and swapped the boost WARN for a false "pipeline skipped" one. Newest such index wins.
```

### dispatch check: the boost marker

```text
the Ultra:/Goal: marker is taskmaster's Extreme Boost. What it buys on top of a standard run: the spec red-team
unconditionally (a standard run already runs it past three criteria or an ASSUMED row), coverage loop-until-dry,
a code red-team over the shipped diff, and tier escalation; `goal` adds autonomy. Reviewers per card and the
negative control are task-runner's baseline, boosted or not — 0.2.1 charged them to the boost and priced it wrong.
The rigour profile says whether the code red-team is worth buying here; the marker says whether it was.
`Goal: true (boost=off)` is taskmaster's goal-lean (≥0.42.1, task-runner ≥0.32.0): hands-off without the boost.
```

### close: divergence

```text
divergence: two done branches that contain neither the other were never seen in one tree
(simulation 2 closed with the homepage from master and the board from m1 never combined)
```

### close: other plugins' scratch dirs

```text
other plugins' hooks (candor, comment-discipline) key their scratch dir on the edited file's directory and
leave .claude/ dirs under dispatch/; they are never overseer's and do not belong in the record
```

### close: evidence paths

```text
evidence rows hold absolute paths under $dir/milestones; the archive is the record a reader
follows, so every path is rewritten to where the file now lives (checked by the harness)
```

**2026-11-07, token budget (Track 1 PL8, `taskmaster-docs/integration-roadmap-2026-11-07.md`; 10-31 item O2;
retro 2026-11-05 shape C).** `dispatch-prompts.md` said budget could not be an input because the plugin had no cost
channel, but 0.7.4 had already pasted the process-cost block for `accept`'s cost line. `dispatch check` now parses that
block's token figure (rounded to k/M, so the comparison is approximate) against `budget_tokens`. It is per session by
construction: the block reads one session's transcripts. A refusal, not a priority-ordered rationing of checks (shape C
in full); what was not bought goes to decisions.md by instruction (recorded). The `/goal` line (O1) uses the host's
`/goal`, verified on code.claude.com/docs/en/goal on 2026-11-07: a session-scoped prompt Stop hook, condition up to
4,000 characters, works with `claude -p`, and the docs suggest a turn clause to bound it.

**2026-11-11, fix cap and gated brief (0.10.0).** The user's report: the overseer "always has things to fix, kind of
in a loop". Read from the text, not measured in a new run: any confirmed finding bought a cycle (SKILL.md step 4),
"three cycles, then park" appeared in four places and no script counted it, every follow-up made all nine evidence
rows stale, and on the taskmaster route `accept` demanded a gated dispatch and the kind's pins although the overseer
writes no prompt there, so reviewers were dispatched to carry pins and each returned findings. Retro 2026-11-05 issue 5
has the same shape one layer down (5 fix rounds, 84 agents, 1,366 min, each round introducing a new high).
`fix_cycles` counts by what `.gated` already records: kind `followup`, or kind `worker` with `fix` in the basename.
A name is the only signal available without a new field in `.gated`, whose rows older releases wrote. Misses: a fix
dispatched under another name, and task-runner's own cycles. The stale-evidence gate was left as it is: a narrower
"only the kinds the fix touched" rule would need the worker to declare its own blast radius.

**2026-11-21, three gates the thinking-disciplines follow-up review found missing (0.14.0).** Each was read in the
code, reproduced in the harness against the 0.13.0 `program.sh`, and approved by the user as a build item.

- *Stale evidence on the taskmaster route.* The only stale-evidence line compared each row with the newest gated
  worker/follow-up file, and on the taskmaster route the only gated file is the brief (kind `brief`), so `lastw`
  stayed empty and the check never ran: a walk recorded before the run's last commit, or before a main-thread commit,
  was accepted. `evidence add` now stores `git rev-parse <branch>^{commit}` in the row; `accept` refuses when the
  newest row of a required kind carries another sha than the branch's tip, on every route. A row with no sha (before
  0.14.0) is refused while the branch resolves; a branch that does not resolve is a WARN, because the harness repos and
  a deleted branch have none. The reviewer also proposed a dirty-tree flag; it was not built, since acceptance leaves
  untracked scratch (`.playwright-mcp/`, other plugins' dirs) in a normal walk and nobody measured how often a tracked
  file is dirty at a legitimate walk. Misses: edits left uncommitted after the walk, and a walk served from another
  checkout than the branch.
- *The state file had no guard.* "Only writer" was written in four places and nothing read it back: one Write set
  `"status":"done"` or added evidence rows. A path guard on Write/Edit would miss every Bash write, so the decidable
  check sits in the one writer: `write()` stores the state's `cksum` in `program.json.sum` under the lock, and the
  next write, `accept`, `close` or `dispatch check` exits 2 on a mismatch (read under the lock, so a concurrent writer
  between its `mv` and its seal is never misread). `reseal --reason` is the recorded override, the same shape as
  `--over-cap` and `--divergent-ok`. A missing sum passes so a 0.13.0 program keeps working; its first write seals it.
  Misses: a sum forged with the state, and `.gated`, `.reads` and `decisions.md`, which carry no seal.
- *A fix under another name escaped the cap.* `fix_cycles` now also counts any worker gated after `fix_since` — the
  earliest of the milestone's first evidence row, its first `accepting` status and its first gated reviewer — unless
  the same file with the same checksum was gated by then (a re-check is not a cycle). Every one of those times is
  already recorded, so `.gated` gained no field. Stamps are whole seconds and a tie counts as "before", so a card
  gated in the same second as a reviewer is not a fix. Misses: a review-step fix sent before any reviewer was gated.

The no-session-id branch of `evidence add` skipped the read gate in silence since 0.4.0, while the code comment, the
CHANGELOG, this file and three docs said it WARNs; the harness had asserted the silence. It now WARNs, as documented.

### 2026-12-07 — the card index by `Milestone: <id>`, markers by the grammar (0.15.0)

From work package WP8 of the gitignored 12-06 plugin review (`.cc-artifacts/plugin-review-2026-12-06/SYNTHESIS.md`, items M9, M11, H34 and TR D2). `dispatch check --milestone` found the milestone's card index by its id as a word
in the index path or its first five lines. An index whose upgraded statement sat above its markers named the id past
line 5 and was missed (the pipeline-skipped WARN fired), and a newer index of another milestone whose path held the id
was taken (the rigour WARN read the wrong boost). task-cards' own `### Milestone B` headings name slices of one card
set, not overseer milestones, so the grammar added a header marker: the brief carries `Milestone: <id>`, task-cards
copies it above the card table, and `dispatch check` takes an index whose marker names the milestone. An index with no
`Milestone:` line (taskmaster before 0.68.0) is matched by the old word search, so a run in flight keeps working. The
brief gate WARNs on a missing line rather than refusing: refusing would have changed what a brief dispatch blocks on.
The boost read moved from `head -40` and `^(Goal|Ultra): *true` to the grammar's header and exact form, as candor reads
it. `Tracks: true` in a brief (M11) lets a hands-off program get `--tracks`: taskmaster's handoff adds the flag when the
index carries the line, where before overseer had to stop the handoff at "Stop here", which Goal mode never does.
The user's D3 pick (a), same day: the range-verification procedure is task-runner's. `range-verify.md` keeps overseer's
part (every brief carries the line; the brief gate; the receipt reuse) and points at task-runner's
`task-execution/references/range-verification.md` for the per-card and close steps instead of restating them.

### 2026-12-10 — two card indexes in one second (0.15.5)

Backlog P15, L348-5. "The newest wins" compared indexes with `-nt`, which bash before 5 reads to the whole second, so of
two indexes of one milestone written in one second `find`'s first was read and the rigour WARN could name the wrong
boost. It uses the `newer` helper of task-runner's `scope.sh`. On a tie (whole-second times, or bash before 5 with
busybox's find) the first listed still wins: neither marker is the safe one to assume, and only a WARN reads it. The
registration test above it compares whole-second stamps and takes a tie as new, so it needed nothing.

## plugins/overseer/hooks/model-gate.sh

**2026-11-21 (0.14.0).** The skill said "the Agent call passes the same `model:`" and labelled it a gate, but
`dispatch check` reads only the file and never sees the Agent call. That is the simulation-3 failure: two thirds of the
subagent turns ran on the session model unasked, because `task-runner:task-executor` declares `model: inherit` and the
call passed none. The hook reads the prompt's first line-start `MODEL:` (the same reading as `dispatch check`, a
trailing period dropped) and compares it with what the call will run: `tool_input.model`, else the agent type's
frontmatter `model:` when every cached copy agrees (no key reads `inherit`). It denies rather than asks: the signal is
decidable, the fix is one argument, and an unanswered ask under `-p` or a hands-off run is a deny anyway. On
2026-11-21 a grep found no line-start `MODEL:` in any other plugin's prompts, so taskmaster's and task-runner's own
dispatches stay silent. Run against this machine's cache the same day, `task-runner:task-executor` and
`web-dev:web-developer` resolve to `inherit` (deny without `model:`) and `code-review:code-reviewer` passes. Not built:
the reviewer's optional second check, that the prompt's checksum is a `.gated` row. Not verified: whether the host
fires PreToolUse for an Agent call made inside a Code Mode REPL.

**2026-12-10 (0.15.5).** The header said it fails open on a run-time error, with no exception (#344's review, Q-J). Run with an
agent file of mode 000 and with none: `MODEL: opus` and no `model` passed denies both, "could not be read";
`MODEL: inherit` lets both through. The deny is the intended side (the fix is one argument); only the header changed.

## plugins/overseer/scripts/capability-scan.sh

### Header

```text
capability-scan.sh — which installed plugins cover which pipeline phase, for THIS project,
plus the CI facts the Discover step kept missing.

Unions three sources because each alone lies: `claude plugin list --json` filtered to
user scope or this project's path (the CLI is machine-wide); `enabledPlugins` in
.claude/settings.json, .claude/settings.local.json and ~/.claude/settings.json (a
--persist or hand-edited entry the CLI does not always report). Without the `claude`
CLI the installed column reads `unknown` and every preferred plugin is listed as missing
with its install command — the scan never guesses. The preferred column names only
plugins this marketplace ships; official plugins (playwright) are not install hints.
The CI block lists every workflow file, the branches it triggers on, and flags a trigger
that does not name the base branch — the mismatch that made one simulation's CI never run.
Exit 0 always; report-only.
```

## plugins/overseer/scripts/skill-path.sh

### Header: resolution

```text
Resolves through `claude plugin list --json` (installPath of the ENABLED install) so the pinned file
is the one the CLI would load; falls back to the newest cache directory only when the CLI is absent,
and says so on stderr. A `sort -V` over full cache paths is NOT a version sort of the middle
segment — that shortcut pinned database 0.4.2 while 0.7.0 was installed (simulation 2, lesson 12).
The CLI list is NOT cwd-scoped: it carries every project's local/project installs, each with its
`projectPath`. Taking the first enabled row pinned another project's taskmaster 0.41.7 while THIS
project had 0.41.9 (simulation 3 pinned ui-ux 0.20.3 against an installed 0.21.0). So the row must
belong to this project (`projectPath` = --project root, else the git toplevel of the cwd, else the cwd)
or be a user-scope install; a row from another project is never a candidate.
```

## plugins/overseer/commands/start.md

### 2026-11-11 — the size check

Nothing turned a single task away once `/overseer:start` was typed: the skill's description says "not for a
single task", which bears on auto-loading only, and the command is `disable-model-invocation`. A grep of the skill
and the command for a size or routing rule found none. `rationale/session-retro-2026-11-05.md` § 1 has the cost
of the ceremony on asks that did not need it (`c5294305`: 1 h 42 m from start to first card, about 11 h for a
scaffold milestone). The rule is the one `/code-architecture:work` already uses to pick its program lane, stated
as "two or more milestones a user could try on their own"; it is judged by the model, so it can be wrong in both
directions, which is why "when unsure, it is a program" and why `--program` exists. Headless and hands-off runs
print the two commands and stop, since an `AskUserQuestion` there would idle the run. Not run on a real ask yet;
no eval case covers it.

### 2026-12-19 — the prompt fault sweep (0.16.0)

No prompt named `program.sh init` or its required `--goal` and `--slug` (`scripts/program.sh` exits on usage without both), and step 3 told the model to pass `--hands-off` to init after Discover had already written into the program dir. The init line now ends step 1, after the size check; the hands-off reason moved with it. The empty-goal ask had no headless path; a usage line and a stop matches the size check's headless rule above.

## plugins/overseer/skills/overseer/references/dispatch-prompts.md

2026-12-19 (0.16.0, prompt fault sweep). The browser tester template predated `dispatch check --kind reader`: filled in as written it drew four misses (no `MODEL:`, no `RETURN`, no read-only line, no skill path) and exit 2, so the only way to send it was to rewrite it by hand at dispatch time. It also told the tester to save screenshots in the evidence dir, which the browser tool cannot do (`acceptance.md` step 7 has the overseer move and `Read` each one). The rewrite adds the four lines, the keyboard and reduced-motion passes `acceptance.md`'s kinds require (`browser_emulate_media` checked present in the Playwright MCP), and a return line per acceptance line and width. `program.test.sh` now extracts the fenced block under "## Browser tester", fills only `MODEL:` and `READ FIRST:`, and runs it through `dispatch check --kind reader`: 463 passed; against the HEAD template, 462 passed and that case failed. The same sweep made `MODEL: inherit` mean no `model:` on the Agent call (its enum is sonnet, opus, haiku, fable; `hooks/model-gate.sh` denies a passed `inherit`), and wrote down the nine-clause fallback `dispatch check` applies when task-runner's preamble file is not found.

2026-12-19 (0.16.0, review R7). The template's `READ FIRST` named only ui-ux's `a11y-audit`, so a project without ui-ux had no skill to pin and `dispatch check` (`pins_in`, "no skill pinned by an absolute path that exists") refused the walk; the fallback is the overseer's own `SKILL.md`, always installed while a program runs, whose `acceptance.md` keyboard and motion rows are the rules the walker needs. The motion step named only `browser_emulate_media`; `acceptance.md`'s motion row already gave the `browser_run_code_unsafe` route for an older Playwright MCP, now repeated where the walker reads it. `program.test.sh` still fills `READ FIRST` with one path and passes (463). Two more slips from the same review: SKILL.md's model-per-seat line exempted an agent whose frontmatter "pins it", which read as covering `task-executor`'s `inherit` pin, the case it meant to contradict (`hooks/model-gate.sh` denies a passed model that differs, and with none passed compares the frontmatter default), and the capability map's understand row listed `/stack-scan:suggest`, which carries `disable-model-invocation: true` since stack-scan 0.21.10, as a command the overseer runs.

## plugins/overseer/skills/overseer/references/state.md

2026-12-19 (0.16.0, prompt fault sweep). The page said Claude Code refuses a Write under `.claude/`, while `worktree.md` creates worktrees at `.claude/worktrees/<branch>`. code.claude.com/docs/en/permission-modes § Protected paths (read 2026-12-19) lists `.claude` as protected "with a few exceptions", the first being Claude's own git worktrees under `.claude/worktrees/`, and gives the per-mode rule: prompted in `default` and `acceptEdits`, the classifier in `auto`, denied in `dontAsk`, allowed in `bypassPermissions`; settings allow rules do not pre-approve it. Probe on Claude Code 2.1.353: `claude -p --model haiku --permission-mode dontAsk --allowedTools Write Edit Read "Bash(git worktree add:*)" --settings '{"disableAllHooks": true}'` in a throwaway repository with a worktree at `.claude/worktrees/pre`. Write `.claude/worktrees/pre/new.txt` → "File created successfully"; Edit `.claude/worktrees/pre/edit-me.txt` → "updated successfully"; Write `.claude/worktrees/plain/new.txt` (no worktree there) → created; Write `.claude/notes/new.txt` → "Permission to use Write has been denied because Claude Code is running in don't ask mode"; Bash `git worktree add .claude/worktrees/viabash -b viabash` → "Preparing worktree". So both pages were true of different paths, and the worktree location stays. Re-probed for review R7 the same day (2.1.353, `--setting-sources project --permission-mode dontAsk --allowedTools Write`, haiku): with the worktree made by plain `git worktree add -b probe .claude/worktrees/probe`, a Write inside it succeeded, a Write to `.claude/other/` was denied, and one to the repository root succeeded; `worktree.md` now says a `git worktree add` tree is exempt too, since the docs' wording is "Claude's own git worktrees". The refusal sentence became the per-mode rule, since in `default` mode a write there prompts rather than fails.

The same sweep checked the `goal-lean` floor the dispatch page and `program.sh` quote (taskmaster ≥0.42.1, task-runner ≥0.32.0). `git log -S 'goal-lean' --oneline -- plugins/taskmaster` ends at `ec3522a3`, the commit that introduced it, which moved taskmaster's `plugin.json` from 0.41.9 to 0.42.1 and task-runner's from 0.31.6 to 0.32.0. Its commit message says "taskmaster 0.42.0", a version that never shipped, so the floor stands as written.
