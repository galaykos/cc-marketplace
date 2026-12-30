# task-runner hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the hooks and scripts named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed. Each `###` block is a comment block, or a contiguous part of a header, as it stood; the file kept a short summary in its place (a header of at most three lines, a one-line trap), or nothing where the code already says it. A pointer by name was left in each file's header, `# Why, limits, history: rationale/derivations/plugin-task-runner.md § <path>`. Standing: `recorded` — no gate reads this file, and its dates, measurements, line citations and file names are as they stood on the day it moved. A script whose `--help` prints its comment header kept its usage lines (synopsis, flags, exit codes) in place; only description and history left it.

## plugins/task-runner/hooks/announce.sh

### Header

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must hold
under a stripped or broken PATH.

SessionStart, matcher `startup|resume|clear`. Says ONE line when this project has a
REGISTERED task-runner run on disk, so a session that opens cold already knows the
run exists before it does anything else.

THE GAP IT CLOSES. `.claude/task-runner/active-run.json` survives the session that
wrote it; the model's knowledge of it does not. candor's Stop gate (clause 4) reads
that sentinel and refuses a clean stop until the run is closed, so a fresh session
that has never heard of the run meets the block at the END of its first turn with no
idea what it is about — and the cheapest-looking escape is deleting the sentinel of a
run that is still live. skill-router's compact-capsule.sh covers the same files after
a COMPACTION (matcher `compact`); this covers the cold session, and the two matchers
do not overlap, so a project with both installed hears it once.

WHAT IT READS, all three pure reads, nothing is written, from the project root (the
state-root block below; a session started in a subdirectory still finds the run):
  .claude/task-runner/active-run.json  slug, branch, index_path (run.md step 1)
  .claude/cc-phase.json                phase and owner, when a phase is declared
  <index_path>                         the card table's status column, for the count

STANDING: advisory. SessionStart `additionalContext` informs a turn; it cannot block
one, and nothing checks that the session acts on it. The teeth for an unclosed run
are candor's Stop gate, not this line.

HONEST LIMITATIONS, all four real:
  1. It cannot tell a LIVE run from an abandoned one. There is no TTL on the sentinel
     and this hook adds none: it reports the branch the run registered so a reader can
     see at a glance whether the run belongs to the tree in front of them, and leaves
     the judgement there.
  2. The card count is the INDEX's bookkeeping, not the work. A row is "remaining"
     when its status cell does not begin done/parked/skipped, so a run that never
     updated its index reads as zero done, and a card marked done by hand reads as
     done. It counts what was written down.
  3. It parses the `| NN | … | status |` table task-cards writes. An index in some
     other shape yields no counts and the line still names slug and branch.
  4. Matcher-scoped to startup|resume|clear. A run registered DURING a session is
     never announced in that session — the session that registered it knows.

Off switch: CC_REMIND=off (every reminder in this marketplace). Fail-open on missing
jq, malformed payload, an unreadable sentinel or an unreadable index.
CC_REMIND unset: the /config option cc_remind decides.
```

### The branch read with symbolic-ref

```text
symbolic-ref, not --abbrev-ref: a tag with the branch's name made that print `heads/<branch>`,
read as another branch. Exit 1 is a detached head; any other failure is never compared.
```

### 2026-11-12 (0.55.1): this session's phase only

The phase now comes from `.claude/cc-phase/<session>.json` for the payload's session_id
(taskmaster 0.56.0 writes one sentinel per session), not from the repo-wide
`.claude/cc-phase.json` of the "WHAT IT READS" list above. A new session (startup, clear)
has none, so its line names no phase; a resumed session that keeps its id sees its own.
Reading the run's registering session's file would need the run to record that session;
`active-run.json` does not (the S5 run-ownership item may add it).

### 2026-12-07 — the shared parser (0.68.0)

The card count reads `card-status.sh --list` (WP8, F21): any id width, the Status column by its header, only the card table. A `| 07 |` line outside the table no longer counts; an index with no headed card table gets no count.


### 2026-12-09 — the card count reads card-status.sh's status word (0.68.12)

The closed/open/odd count read the cell by prefix (`^(done|parked|skipped)`), so `doneish` and `parked-later` counted
closed, and it accepted `in progress` and `in-progress`, which taskmaster's index-lint FAILs. It reads the word column of
`card-status.sh --list --words` now (that script's § 2026-12-09); `announce-hook.test.sh` 27 fails on 0.68.11, and 6b's
fixture moved from `in progress` to `in_progress` to stay a vocabulary-only index.


### 2026-12-09 — the closed set and the vocabulary from card-status.sh (0.68.12, round 2 on #362)

The coordinator's Q4: the closed words come from `card-status.sh --closed` and the vocabulary in the odd-status note from
`--statuses`. The note had listed five words and left out `skipped`; it now prints all six, so `announce-hook.test.sh` case
20's expected string changed on purpose. Case 28 runs a copy of the hook beside a card-status.sh closing only `done` and
knowing three words: a parked card counts open and the note names those three (red before).

## plugins/task-runner/hooks/drift.sh

### Header

```text
Absolute-path shebang (not `env bash`): the fail-open guarantee must hold even under a
stripped or broken PATH, where `env bash` itself exits 127.

PostToolUse. The AD-HOC complement to scope.sh, which is a provable no-op on most turns:
scope.sh exits unless a run is registered (`[ -f "$sentinel" ] || exit 0` — grep it, a
line number here went stale once already), so when there is no task-runner run — a
one-line request typed straight into a session, which is the common case — nothing in
this marketplace watches whether the work stayed near the ask. This is the only surface
here that is stack-agnostic by construction: it counts FILES against a REQUEST, so it
reads a Dockerfile turn, a SQL turn and a React turn identically.

THE THRESHOLD IS MEASURED, NOT CHOSEN. 400 local transcripts, 169 turns that edited at
least one file: p50=2, p75=5, p90=12, p95=21, p99=40, max=157. DRIFT_FLOOR is p90, so
roughly one edit-turn in ten can reach it before the two filters below apply. An earlier
draft of this hook proposed 4 — that would have fired on about a third of all turns,
which is the "a number someone wrote down" non-trigger the lean plugin's cost-model
skill rejected (lean was removed 2026-09-14; the rule stands), and is why this hook was refused the first time it was proposed rather than
shipped with a guess. Re-derive from your own transcripts before changing it.

STANDING: advisory. additionalContext is not a blocking key and this exits 0 on every
path. It asks a question; it never renders a verdict. Breadth is not wrongness.

LIMITATION (honest scope — the four laws, see
.claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws"):
  - BREADTH ONLY, NEVER DEPTH. 300 lines of unasked refactor inside the one file the
    request named is completely invisible here, and that is probably the commoner way to
    stray. This measures the axis that is countable, not the axis that matters most.
  - A legitimately wide mechanical request IS a false positive. The breadth-marker list
    below ("everywhere", "rename", "migrate", …) exists to cut the obvious cases, and it
    is a word list, so it will miss phrasings nobody thought of.
  - It reads the LAST human prompt only (0.68.12: candor gate.sh's `human`, not the last
    string user line). A request built up over three turns is scored against its final sentence.
  - It cannot see a fan-out's total: each subagent context counts its own edits, the same
    aggregate blind spot code-review/hooks/density.sh names for itself.
  - Whether a given extra file was NECESSARY needs a reader. That judgment stays
    agent-graded, and is why the message ends in a question.

Off switches: CC_REMIND=off silences this and the other reminder hooks; CC_DRIFT=off only
this. scope.sh, the run-scoped tripwire, reads only the run's scope file and is not muted.
CC_REMIND / CC_DRIFT unset: the /config options cc_remind / cc_drift decide.

FAIL-OPEN: missing jq, unreadable transcript, unwritable state, or any error exits 0.
```

### The payload cwd tested with -d

```text
`-d`, not just `-n`: the payload cwd is a STRING the host supplies, and the mkdir
below happily recreates a project directory the user has just deleted, three levels
deep (live repro, AR 1 of the 2026-09-22 panel). A cwd that is not a directory now
means "no state to keep" — exit, never create. Every state path below is anchored at
the project root (the state-root block above), so a turn run from a subdirectory
neither scatters a second .claude/task-runner/ beside it nor misses the run's sentinel.
```

### State hygiene: .claude/task-runner/ ignores itself

```text
STATE HYGIENE (0.34.4). .claude/task-runner/ is written by the run itself
(active-run.json, rv/, bg/, gate-pass.json) and by this plugin's scripts; none of
it belongs in a commit, and it showed up as untracked in every repo a run touched
(overseer's acceptance protocol names it as "other plugins' scratch"). A directory
can ignore itself, so the first hook to see it drops a `.gitignore` holding `*`.
```

### A registered run hands the turn to scope.sh

```text
A registered run means scope.sh owns this turn; two voices on one territory is the
collision plugins/*/lane.tsv exists to prevent. The run, not a scope file: since
0.41.0 scope.sh ignores scope files while no run is registered (a finished run's
leftovers flagged the next task's edits), so yielding to a bare scope.json would
leave a leftover muting BOTH hooks.
```

### The transcript tail, and why fromjson is not used

```text
Only the tail is read: a long session's transcript is large, and everything this needs
sits after the last human prompt (0.68.12: a byte window grown back to that prompt, at
most 8 MiB, its lines read raw with jq -R, where `fromjson?` is right; see below).
Transcript lines are JSON OBJECTS, one per line — not JSON-encoded strings. An
earlier draft piped them through `fromjson`, which wants a string, so every line was
discarded and the hook was silent on every input including the ones it exists for.
It looked exactly like correct suppression: three silence fixtures passed and the one
positive fixture did not, which is why a positive case is not optional.
```

### Files in a directory the request created

```text
Files created under a directory this request created are the ask's new feature, not
strays: "build a homepage" wrote 12 new files under a new components/welcome/ and was told
12 of 12 were unnamed (2026-10-13 retro). A directory is new when every file in it is one a
Write since the request created (the transcript's toolUseResult.type "create"). Residual: a
new file in a directory that already held files still counts, and so does a new directory
anything else wrote into (a generator, a cache).
```

### The breadth word list

```text
A request that ASKS for breadth is not drift. Cheap word list, and its misses are
named in the limitation above.
```

### One question per user message: the hashed key

```text
One question per user message, not per edit. Keyed on the transcript AND the ask, both
hashed: the raw key is an absolute path, and pasting one into a filename names a file
whose parents never existed — see authoring-hooks, references/one-shot-state.md.
```


### 2026-12-09 — the ask is the last human prompt, read back up to 8 MiB; a run mutes only while live (0.68.12)

From work package WP3 of the gitignored 12-06 plugin review (F13, F14, F15, H26; backlog ledger P01). Each defect has a
`drift.test.sh` case that fails on 0.68.11:

- **The ask was any string user line.** Stop hook feedback, a compact summary, a slash command's `<command-name>`
  wrapper, a skill's `isMeta` body and a `[SYSTEM NOTIFICATION` are all written as string user lines, so one written
  after twelve edits became "the request" with no edit after it, and the hook went silent (seven cases). The ask is now
  candor gate.sh's `human` (its CLOSING_JQ since #352), copied, not sourced: one plugin cannot read another's files
  where only one is installed. A prompt of text blocks counts (a case); one opening `<` does not (a control). Residual:
  a turn a slash command started is read against the typed prompt before it, as candor reads it.
- **A fixed 900-line tail.** A long turn put the prompt out of reach, and the hook went silent (a 25,000-line case). It
  now reads back to the prompt: the last 256 KiB, then four times as much on each miss, up to 8 MiB (TAIL_MAX_BYTES).
  Lines are read raw and parsed one by one (`jq -R`, `fromjson?`), so the line a byte window cuts, or one the host is
  still writing, is skipped instead of failing the whole read. Past 8 MiB with 12+ files edited in the window, it says
  once that it could not find the request (marker `drift-far-<cksum of the transcript path>`, removed when a request is
  found again) instead of scoring the window against an older line.
  Latency (one machine, three runs each, synthetic transcripts): 2.7 KB, 50 ms before and after; a 2.8 MB 25k-line
  turn, 13 ms before (silent, wrongly) and 185 ms after; 8.5 MB past the bound, 12 ms before and 435 ms after. The
  hook's timeout is 5 s.
- **Any active-run.json muted it for good.** An abandoned run, or another session's, kept drift silent in every later
  session. It mutes now only while the file was modified within 24 h (RUN_TTL_MINUTES=1440, `find -mmin`, the age the
  chassis reminder hooks sweep markers at) and its `session_id` is the payload's or absent, the owner test candor's
  run_clause applies. Residual: a run past 24 h that never rewrites active-run.json gets drift's nudge beside scope.sh;
  register-run.sh keeps the mtime on purpose (gate records count from it), so that is any run resumed after a day.

Review round (PR #362, the structural pass): drift muted on any live run, while scope.sh, the hook it hands the turn to,
stands down on a run registered on another branch or one whose cards are all closed, so both were silent there. Drift now
mutes only where scope.sh checks: scope.sh's two tests, copied (the run's branch against `symbolic-ref`, a detached HEAD
counting as this branch; an open card through `card-status.sh --list --words`). Two cases red before. scope.sh keeps no
TTL or owner test, so an abandoned or another session's run on this branch still has scope.sh checking beside drift. The
`human` copy has a parity case: `drift.test.sh` extracts `def human` from this hook and from candor's gate.sh and
compares them, whitespace folded; it skips where candor is not beside this plugin. Seen and left: the built-in review
found that a slash command with arguments (`<command-args>`) is no request under `human`, so its turn is read against the
typed prompt before it, where 0.68.11 read the wrapper and its arguments; that follows the brief's definition and is a
question in the PR's report.

Round 2 on #362 (the coordinator's review and picks):
- **One run-live test** (Q3, item 4): drift's copy of scope.sh's stand-downs became `templates/blocks/run-live.md`, pasted
  here and in scope.sh (pc_shared_blocks). Drift mutes when `cc_run_live` holds. Round 2 first also required a scope file, since
  scope.sh checks nothing without one; the coordinator's re-check (2026-12-10) found that only delegated cards write one, so every
  inline run would have drawn the nudge on its twelfth file (its request, `/task-runner:run …`, names none), which 0.68.11 never did.
- **The TTL counts from activity** (Q1): live while active-run.json or its index was written within 24 h. register-run.sh keeps
  active-run.json's mtime at registration (gate records count from it), and card-status.sh rewrites the index at every card
  move, so a run resumed the next day that moves a card is live again.
- **A slash command with arguments is a request** (Q2): `typed`, drift's own def, takes a user line holding `<command-name>`
  and a non-empty `<command-args>`; `def human` stays candor's. The built-in review's repro (`/code-architecture:work update
  mod1.ts … mod20.ts` then 20 edits) is a case, silent, beside one whose arguments name nothing, which fires.
- **IDE context** (item 6): `ide_skip` drops leading `<ide_…>…</ide_…>` text (a block of its own, or the head of the prompt's
  text) from user lines before `human` judges them, so a prompt sent from an IDE is a request. It is a separate def applied to
  each line, leaving atext, utext, lead and human byte-identical to candor's; P06 is to add the same def to candor's gate.sh.
- **Parity by name** (item 7): drift.test.sh compares atext, utext, lead and human with candor's, each def cut at its first
  `;` outside brackets and strings, and ide_skip once candor has one (a SKIP line until then).
- **Past the bound, read only what is new** (item 5): every call after "could not find the request" paid the 8 MiB read again
  (435 ms). The marker now keeps `<size> <said>` and the files edited, one per line; later calls read only bytes written after `<size>`
  (a line still being written there is dropped, not read), add their files, and speak once when twelve distinct ones are seen. Round 2
  first kept a count and added each call's own, so one file edited on twelve calls read as twelve files (found 2026-12-10). A case plants a
  prompt 1 MiB before the marker's size, same byte count: rescanning would find it; reading only the new bytes does not.
- **Harness**: `mk` ran in a `$(…)` subshell, so its counter never moved in the caller and every case wrote t1.jsonl in one
  cwd; case 5 ("silent while a run is registered") passed on case 1's one-question marker, not on the run. The counter now lives
  in a file, and each case takes its own directory.

### 2026-12-19 — the prompt test is a shared block (0.69.8)

atext, utext, lead, human and ide_skip moved from `TURN_JQ` into `templates/blocks/human-prompt.md`, pasted byte-for-byte here and into command-guard's `destructive-guard.sh`, whose copy had drifted (it read IDE-prefixed messages as not typed). The text is unchanged, so `drift.test.sh`'s comparison with candor `gate.sh` holds as before; `pc_shared_blocks` now holds the two pasted copies equal. drift keeps reading a sidechain entry as a request, which the guard does not.

2026-12-19, review R3 finding 1 (in `templates-and-blocks.md` § templates/blocks/human-prompt.md): the block rejects a list of harness openings instead of any `<`, so a request typed as `<Hero> overlaps the nav` is the request drift compares against. No `drift.test.sh` case runs it (another fixer owned that file); `ui-check.test.sh` runs the same def. The comment above `TURN_JQ` named `drift.test.sh` as what holds the defs equal to candor's; `pc_shared_blocks` does that now, and the comment says so.

2026-12-19, review V1 finding 1: the pasted `templates/blocks/human-prompt.md` block's `typed` now needs the entry's lead to open with `<command-message>` or `<command-name>` and no compaction summary, so a slash command quoted inside a relayed prompt or a summary is no longer the request drift compares against. Story and proof: `templates-and-blocks.md` § templates/blocks/human-prompt.md. Standing: the copy a **gate** (`pc_shared_blocks`); the rule a **gate** through command-guard's `destructive-guard.test.sh`, since no case in this plugin's harness relays a slash command.

## plugins/task-runner/hooks/rv-consent.sh

### Header

```text
Absolute-path shebang: fail-open must hold under a stripped PATH.

PreToolUse consent gate — a DISCRETIONARY skip of a card's reviewer pass must be
approved by the human before it is recorded, not disclosed afterwards.

WHY HERE. PreToolUse is the only hook event that can put a question to the user
(`permissionDecision: "ask"`); a Stop hook can refuse a stop but cannot ask, and
AskUserQuestion is model-initiated so nothing can force it. A hook cannot see an
ABSENCE — no event fires for a review that never happened — but it can see the one
action a gated skip must take: writing the skip record. So the record write is the
chokepoint, and the completion gate is what makes writing it unavoidable.

WHAT IT ASKS ABOUT: a DISCRETIONARY reduction — a reviewer pass skipped
(review-skip.sh --reason) or any other promise narrowed (reduction-record.sh: a
degraded red-team panel, a downgraded fan-out, a narrowed suite). rv-seen-* (a real
dispatch, observed) and rv-exempt-* (the DESIGN carve-outs — a parallel-group/track
leaf, a reviewer plugin that is not installed) are routine and never prompt.
Prompting on routine records would train the reflex this gate exists to prevent.

HONEST LIMIT: what happens under auto-accept, bypassPermissions, or a headless `-p`
run is NOT verified here — an unanswerable permission request may be denied rather
than allowed, which would refuse the record write itself. Either way consent is
structurally impossible without a human, so the ceiling in those modes is
disclosure-plus-gate: the reason still lands in the transcript via the recorder's
stderr, and candor's Stop gate (clause 4) still refuses a clean stop whose report omits it. A
denial is bounded — the completion gate blocks at most once per HEAD — but do not
read this comment as a claim that the prompt silently passes headless.

FAIL-OPEN: missing jq, unreadable input, any error → exit 0 (allow, no prompt).
```

### Only inside a registered run

```text
ONLY INSIDE A REGISTERED RUN. Without this the hook prompted in every session of
every repo with the plugin installed — on `grep -r rv-skip- .`, on deleting a stale
record, on editing this plugin's own scripts. A permission prompt that fires on
reading about a skip trains exactly the click-through reflex it exists to prevent.
The sentinel is read at the project root (block above): after a `cd` into a
subdirectory the payload cwd has no .claude/ of its own, and the ask went silent.
```

### Two ways a discretionary skip reaches disk

```text
TWO WAYS a discretionary skip reaches disk, and the sanctioned one does not
mention the filename at all: `review-skip.sh --card X --reason "..."` writes
rv-skip-X.json itself. Matching only the record name missed the primary path
entirely — the gate would have prompted on nothing in normal use.
```

### A record written, not mentioned

```text
A record being WRITTEN, not merely mentioned. `grep -r rv-skip- .` and `rm` of an old
record both name the path without creating one; only a write or a recorder invocation
with a reason is the act that needs consent.
```

### A shell redirect into a record file: span

```text
A shell redirect straight into a record file is the same act by another route. Any
expansion can build the name (`${H:0:12}`, `$(git rev-parse …)`, a backtick), so the
name runs to `.json` short of a pipe or command separator; an id class missed each.
The path before it stops there too: `2>/dev/null; ls …/rv-skip-*.json` only reads.
A `$(…)` or backtick span may hold one (`$(git rev-parse HEAD | cut -c1-12)`): it read
as the redirect's end. Residual: a name held in a variable (`> "$f"`) and a nested `$(…)`.
```

### A skipped negative control (0.65.0)

`negative-control.sh --skip`, a hand-written `nc-skip-*.json` and a redirect into one are noted like a reviewer skip; why,
and the reduction the script files: `scripts/negative-control.sh` § --skip files a reduction, below.

### --exempt never prompts

```text
An exemption is a design carve-out, never a judgment call: it must not prompt,
even when the same command mentions the record directory.
```

0.66.0 (2026-12-06, design review 12-06 row F07): the carve-out was a blanket `grep -- '--exempt'` over the whole
call, so `review-skip.sh --card 03 --reason "x" && review-skip.sh --card 04 --exempt leaf` recorded a discretionary
skip with no note. The line is gone: `review-skip.sh --exempt` takes no `--reason`, so an exemption alone never
reaches the discretionary branch, and a chained skip is noted. Harness: `rv-hooks.test.sh` 2g (failed on 0.65.0).
Open: `review-skip.sh --exempt leaf` and `--exempt no-reviewer-installed` are not checked against anything (no leaf
marker exists, and "installed" has no reader); `completion-gate-hook-tests.sh` pins `--exempt leaf` in a plain repo.

### A record a script or hook writes, written by hand (0.66.0)

2026-12-06, design review 12-06 row F08: the completion gate counts `rv-seen-`, `rv-agent-`, `range-`, `rv-exempt-`,
`rt-lens-`, `rt-critic-` and `bg-*.json` as evidence that a step ran, and only rv-observe.sh, review-skip.sh
`--exempt` and behavioral-gate.sh write them from their own process. A Write, Edit or shell redirect into one is
therefore a hand-written record, and the hook now notes it (never a decision) with the writer to run instead.
The redirect pattern takes the TARGET only: no unquoted space, and the record name must open the path or follow a
`/`, so `reductions/coverage-bg-<HEAD12>.json` (a reduction, noted by the discretionary branch) is not read as a
`bg-` record, and `2>/dev/null .cc-artifacts/…/rv-seen-05.json` (a read) is not a write.
Harness: `rv-hooks.test.sh` 2h, 7 noted and 6 silent cases, plus one that a `coverage-bg-` reduction is not read as a
`bg-` record; the 7 noted ones failed on 0.65.0.
Not covered, and why: `nc-pass-*.json` (`rv-hooks.test.sh` 2e pins a redirect into one as silent);
`gate-pass.json` and `closed-run.json` (run.md step 4 has the model write both by design); a write by `tee`,
`cp`, `mv` or an interpreter; a name held in a variable.

### The redirect needs a record dir (0.67.1)

2026-12-06, post-merge code review of PR #329 (medium, `rv-consent.sh:76`), fix picked by the user as "3a". The
redirect pattern asked only that the record name open a path segment, never that it sit in a record dir, so
`node build.js > dist/range-slider.json`, `> assets/bg-hero.json` and `> /tmp/range-check.json` in a registered
run each drew "a hand-written range-slider.json … dispatch the review", a false forgery note to the user and the
model. The Write/Edit branch already required `*/rv/`, `*/rt/` or `*/bg/`. The redirect now needs `(rv|rt|bg)/`
right before the name, after an optional leading quote and an optional path ending in `/`, so a relative
`rv/range-<sha>.json` and a quoted `"rv/rv-seen-05.json"` still draw the note. The dir is not paired with the kind
(`rv/bg-x.json` is still noted). Harness: `rv-hooks.test.sh` 2h, 3 silent cases (failed on 0.67.0) and 2 noted
ones (pass on both). Left as found (lows of the same review): a chained call names the first `--card` in it, not the
one beside `--reason`; a noclobber `>|` redirect is not noted and the Misses line does not say so.

Review of the fix (PR #336, high, CONFIRMED): the dir rule silenced records 0.67.0 noted, a bare `rv-seen-05.json` after
`cd .cc-artifacts/task-runner/rv`, a bare `bg-<sha>.json` after a `cd` into `bg/`, `"$RV/rv-seen-05.json"` with
`RV=…/rv` set in the same command, and `rv//` or `rv/./`. The dir now also takes a variable the command assigns a path
ending in `rv`, `rt` or `bg`, extra `/` and `./` segments, and for a bare name the last segment of the last `cd`
target, else of the payload cwd. Harness: 2h, 6 noted cases (silent on the first 0.67.1 commit, 1eee161f) and 3 silent
ones (`cd dist` then a bare `range-slider.json`, `$OUT` set to `dist`, a bare name at the root). Residual: a variable
set in an earlier call or exported, a quoted dir segment (`'rv'/`), `pushd`; a `cd` after the redirect still counts,
and a variable or `cd` into an asset dir named `bg/` draws the false note, as `public/bg/bg-hero.json` does.

0.67.2 (2026-12-07, the coordinator's independent review of PR #336, low `rv-consent.sh:79`): the variable's value
pattern, `[^;&|[:space:]"']*/`, stopped at the space inside `$(git rev-parse --show-toplevel)`, so
`RV="$(git rev-parse --show-toplevel)/.cc-artifacts/task-runner/rv"; echo '{}' > "$RV/rv-seen-05.json"` drew no note
(0.67.0 noted it, before the dir rule). The value now also takes a `$(…)` or backtick span whole, the alternatives
`tspan` already used. Harness: 2h, the `$(…)` and backtick forms (both silent on 0.67.1) and a silent
`OUT="$(git rev-parse --show-toplevel)/dist"` neighbour (silent on both). Residual: as in `tspan`, a `$(…)` holding a `)`
ends the span early.

### De-escaping the tostring blob: flat

```text
`tostring` renders the command with its inner quotes backslash-escaped, so the
reason reads as --reason \"...\". Match against a de-escaped copy; the prompt
shown to the user is the one place this hook must get the text right.
Unescape only the quote escapes `tostring` added; a blanket backslash strip mangled
legitimate ones (a Windows path, a regex) inside the reason shown to the user.
```

### The card id class

```text
The id class takes `$ { } :` so a shell-built id such as `bg-${H:0:12}` is shown as
written; without them the prompt named card `bg-`.
```

### The reason interval {1,201}

```text
{1,201}, not {1,300}: BSD grep rejects an interval above 255 with "maximum
repetition exceeds 255" — on stderr, which this hook sends to /dev/null, so the
reason silently came back empty and every prompt read "no reason given".
No closing quote in the pattern: requiring one within the interval made any reason
over 200 characters read "no reason given". The 201st character only marks a cut,
shown as "…". Residual: an unterminated quote shows the rest of the command.
```

### 2026-12-08 — nc-pass noted; each kind in its own dir; `>|`; the skip's own command (0.68.8)

Ledger P02 (F08 with Q7 a, L-336f, R329-L1, R329-L3, L-336a). `negative-control.sh --verify` writes `nc-pass-<card>.json` from its own process, so one written by a tool call is a forged control, the same as a hand-written `rv-seen-`. 0.66.0 left it out and `rv-hooks.test.sh` 2e pinned a redirect into one as silent. The user's pick (a) notes it, and 2e's silent case moved to 2h deliberately.

Pairing. The Bash branch built one `(rv|rt|bg)/` prefix and accepted any kind after it, so `rt/rv-seen-05.json` or `rv/bg-abc.json` drew the note, though the gate reads neither path (reproduced 2026-12-08 on 0.68.6). The Write branch already paired them. Each dir now has its own alternative: `rv/` with `rv-seen`, `rv-agent`, `rv-exempt` and `range`; `rt/` with `rt-lens` and `rt-critic`; `bg/` with `bg`; `nc/` with `nc-pass`. Its variable names (`RV=…/rv`) and the bare-name case come from that dir alone.

noclobber. `>|` overrides `set -C` and is a redirect like `>`, but the target pattern allowed only spaces after `>`, so `>| rv/rv-seen-05.json` and `>| rv/rv-skip-07.json` drew nothing (reproduced on 0.68.6). Both patterns take an optional `|`.

The skip's own command. The card was the first `--card` or `--id` anywhere in the call, so `review-skip.sh --card 04 --exempt leaf && review-skip.sh --card 03 --reason "…"` named card 04 (reproduced on 0.68.6). An awk pass over Bash's raw command (the `tostring` blob holds a newline as the two characters `\n`) cuts at the last separator (`;`, `&`, `|`, newline) before the first quoted `--reason` or `--skip`, and at the first one after its quoted value. A separator inside quotes, backticks or `$(…)` does not count: the first cut at any `|` lost the script name from `reduction-record.sh --id "bg-$(git rev-parse HEAD | cut -c1-12)"`, the documented coverage command (PR #352 review). Inside `$(…)` quotes are not tracked, so `$(echo ")")` ends the substitution early. The card, the reason and the kind (`reduction-record.sh`, `negative-control.sh`, `nc-skip-`) are read from that span. Without a quoted reason (a redirect) the whole call is read as before, and a span with no `--card` falls back to the record's name, then to the call's first `--card`. A redirect into an `nc-skip-<card>` elsewhere in the call is a second skip: it gets its own "Also" line naming `nc-<card>`, which 0.68.6's whole-call read gave by accident. The id comes from a redirect target, the same match as the discretionary test, so `negative-control.sh --skip … && cat nc/nc-skip-04.json` draws no second note (round 2 of PR #352).

### gate-pass.json and closed-run.json written by hand (0.68.13)

Ledger row F08, its second half (the nc-pass half shipped in #352): run.md step 4 had the model write `gate-pass.json` and
`mv` `active-run.json` to `closed-run.json`, so the hook could not note either without noting the procedure. close-run.sh writes
both now, so a Write or Edit of either under `task-runner/`, a redirect into one, or one as the last operand of `tee`, `cp` or
`mv` (the old `mv active-run.json closed-run.json`, bare after a `cd` into the run dir too) draws the note naming the script.
`tee`, `cp` and `mv` are read for these two only, because the rename was the documented habit. Silent: a read, a copy out, the
script itself, a reopen by hand (`mv closed-run.json active-run.json`), `rm`, and a `gate-pass.json` outside `task-runner/`
(build output), a backup of one (`gate-pass.json.bak`) and a directory whose name only ends in task-runner. Missed: a dir held
in a variable, an interpreter's write, an in-place edit (`sed -i`). rv-hooks.test.sh 2j, red on 0.68.11.

## plugins/task-runner/hooks/rv-observe.sh

### Header

```text
Absolute-path shebang: fail-open must hold under a stripped PATH.

PostToolUse observer — records that a reviewer pass was actually DISPATCHED for a
card. Writes nothing else, blocks nothing, and is silent on every path.

WHY A HOOK AND NOT A RECORD THE RUN WRITES. The per-card negative control is
enforceable because a SCRIPT's exit writes nc-pass-<card>.json — the model cannot
author it. The reviewer pass had no such artifact: it is mandated in prose
(`skills/task-execution/SKILL.md` § Reviewer pass, "every task's diff, no
condition") and nothing observed it, so under context pressure a real run reviewed
card 01, skipped cards 02-08, reported "all 8 done, none parked", and passed every
gate. Closing that gap afterwards found a real bug and six over-claims.

A model-written rv-pass-<card>.json would not have helped: the same run wrote
cards_done:8 into gate-pass.json while skipping the reviews, and would have written
pass records with the same conviction. What has teeth is evidence the ORCHESTRATOR
could not fabricate without lying in a tool call: this hook sees the dispatch itself.

WHAT IT PROVES, EXACTLY: that an Agent/Task dispatch carrying one of the markers below
was made while a run was registered. Not that the reviewer or refuter read anything,
not that its findings were acted on, not that the right one was chosen. DEPTH stays
unenforceable — a subagent's transcript is a separate file the parent hook cannot
see. This closes "the pass never happened", which is the failure that occurred.

STATE ROOT: the sentinel is read and records are written at the project root (the block
below), not under the payload cwd — a dispatch made after a `cd app/Models` used to look
for app/Models/.claude/task-runner/active-run.json, find none, and record nothing, which
the completion gate then reads as a review that never ran.

FAIL-OPEN: missing jq, no registered run, unwritable dir, any error → exit 0 silently.
```

### Only inside a registered run; closed-run.json

```text
Only inside a registered run. Outside one there is nothing to be complete about,
and the completion gate is fail-open there for the same reason. A closed-run.json is a
run between its closing rename and candor's last read: a review that read asks for counts.
```

### The markers, read from the whole tool_input

```text
Markers ride in the dispatch prompt. Read the whole tool_input rather than a single
field: the Agent tool names it `prompt`, and a future dispatch shape carrying it
elsewhere should still count.

  RV-CARD: <card>   a card's reviewer pass      (reviewer-routing.md § Coverage marker)
  RV-RANGE: <sha>   the run-close range review  (run.md step 4); a Skill call counts too
  RT-LENS: <lens>   one red-team refuter        (code-redteam § The N=3 refuter panel)
  RT-CRITIC: <id>   the completeness critic     (same)

One observer, several kinds: a second hook per mandated dispatch would be four
copies of this file, and the marketplace's admission law forbids that.
```

### record: idempotent by id

```text
Idempotent by id: several reviewers dispatch per card (code-reviewer plus the tag
route) and one record per card is what the gate counts.
```

### One file per card and reviewer type: rv-agent

```text
Also one file per card and reviewer type, beside the count: the completion clause asks
for ui-ux-reviewer by name on a UI card, since the count alone let any reviewer stand in.
```

### Every marker in the call (0.66.0)

2026-12-06, design review 12-06 row F12: each marker was read with `grep -oE … | head -1`, so one dispatch carrying
`RV-CARD: 11` and `RV-CARD: 12` recorded card 11 only, and the gate asked for card 12's review again (likewise a
second `RT-LENS` in one call). Every distinct id is recorded now. Harness: `rv-hooks.test.sh` 2f (failed on 0.65.0).
Residual: a marker names the card, not the diff the reviewer read.

### One RT-LENS and one RT-CRITIC per call (0.67.1)

2026-12-06, post-merge code review of PR #329 (`rv-observe.sh:73`, raised high, refuted as intentional, kept as a
medium design question), decided by the user as "3a": "record at most one RT-LENS and one RT-CRITIC per call". The
0.66.0 loop let one dispatch whose prompt named three `RT-LENS` ids and one `RT-CRITIC` write three lens records and
one critic record, which candor's panel check (lenses ≥ 3, critic ≥ 1, counted as files) took as a full panel from one
agent; code-redteam asks for three blind refuters, each opening its prompt with its own `RT-LENS:` line. Now `first`
takes the first `RT-LENS` and the first `RT-CRITIC` in the call (in `tool_input` order) and their return file is
saved; the rest are ignored. `RV-CARD` keeps the loop (one reviewer can review several cards) and so does
`RV-RANGE`. Harness: `rv-hooks.test.sh` 2f' (failed on 0.67.0: all five records were written). Residual: three
dispatches are counted, not checked for blindness; a prompt that quotes another lens's marker before its own records
the quoted one.

### A lens or the critic, not both (0.67.2)

2026-12-07, open medium of PR #336's review (`rv-observe.sh:92`, raised high by the host built-in, refuted as
intended under the 0.67.1 wording), decided by the user as "3a": "a call can then count as a red-team lens or the
critic, not both." 0.67.1 recorded the first `RT-LENS` and the first `RT-CRITIC` of a call, so three dispatches with
one doubling as critic passed candor's panel check (lenses ≥ 3, critic ≥ 1) while code-redteam spawns the critic as its
own agent. Now `RT-CRITIC` is read only when the call carries no `RT-LENS`; a call with both records the lens and its
return only. code-redteam's coverage-markers paragraph tells the orchestrator to keep lens markers out of the critic's
prompt. Harness: `rv-hooks.test.sh` 2f', three calls into an emptied rt/, each asserting rt/'s exact listing (one
record, one return file): lens ids in the order tests, logic, security; critic ids m3, m2; and a critic line before a
lens line. The last failed on 0.67.1 (four files). The first two passed on 0.67.1 and fail when `first` sorts its
matches, which the 0.67.1 case (ids already alphabetical) passed: run on 2026-12-07 in a copy under /tmp, removed.
Residual: a critic whose prompt quotes an `RT-LENS` marker records as that lens, so candor reads the critic missing
and usually blocks; named in the header. A critic quoting a lens id no refuter ran adds that lens record, so two refuters, that critic and a second critic-only call reach candor's 3 + 1 (corrected 2026-12-07; this entry first said the direction was safe).

### Return file: return-<id>@<type>.md (0.67.0)

2026-12-06, review I7: one run used cut-off reviewer text as its fix source and lost an item. Reviewers hold Read, Grep and Glob
only, so only a hook or the orchestrator can write the text down; the hook sees the call whole.

Probe (user-authorized 12-06, two `claude -p` calls on 2.1.337, haiku, project-level PostToolUse hook on `Agent|Task` appending
stdin to a file in a throwaway /tmp project, deleted after; cost about 13 cents):
- Call 1, a foreground Agent call: `tool_response` = `{isAsync:true, status:"async_launched", agentId, outputFile, canReadOutputFile,
  canContinueAgent, prompt, resolvedModel}`. No text. The host backgrounded a call the model made without `run_in_background`.
- Call 2, same prompt with `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`: `{status:"completed", agentId, agentType,
  content:[{type:"text", text}], totalDurationMs, totalTokens, totalToolUseCount, usage, canContinueAgent}`. This is the shape the
  hooks docs name, and the only one carrying text.
- No hand-back was produced: the two calls were the whole allowance. A hand-back's payload is unknown; nothing is written for it.
The harness fixtures are those two payloads with session id, transcript path, ids and usage removed.

Cap and layout. The text is cut at 65536 bytes (the reviewer contract asks for one line per finding, so a real return is a few KB;
64 KiB is about 16k tokens, well over any honest return, and bounds a runaway reviewer). A cut ends with a marker naming both sizes.
One file per card and type, replaced whole on a re-review: the fix loop wants the latest return, and the directory stays bounded at
cards x reviewer types within a run: `register-run.sh` deletes `rv/return-*.md` and `rt/return-*.md` on a fresh registration (a resume keeps them), so one run cannot read another's. A call with no text, or a status other than `completed`, saves nothing and removes the card's file from an earlier round. A multi-card call writes the same text under each card, up to N copies of one return. The name carries the
marker kind (`rt/return-lens-`, `rt/return-critic-`) so ids cannot collide across kinds. `RV-RANGE` arrives through a Skill call, whose return shape is unprobed, so it saves no file. `<type>` is `subagent_type` with `:` written `.`, so a reader Globs `return-<card>@*.md`. The files sit in the run's
gitignored `.cc-artifacts/task-runner/`; the gate globs only `rv-(seen|skip|exempt)-` and `range-`, so no gate reads them.
Written by tmp file and rename; any failure leaves no file and exits 0.

Residuals. A background launch writes nothing, though its `outputFile` is named in the payload and would hold the text once the
agent ends: copying it at launch would copy an empty file, and a later read has no hook. A hand-back, a `Skill` call's return and
another host version's shape are unprobed. The file proves what the host sent, not that the orchestrator read it (agent-graded).

### A sentence's full stop (0.68.8)

L-336d. The id classes take `.`, so a prompt ending "RV-CARD: 05." recorded `rv-seen-05..json`, `rv-agent-05.@<type>.json` and `return-05.@<type>.md`. The gate counts distinct ids, so the count still held, but the UI-review check globs `rv-agent-05@*`, so card 05's ui-ux-reviewer record never matched. "RT-LENS: logic." gave `rt-lens-logic..json`. `ids` and `first` now drop trailing dots; an inner dot (`1.4`) stays, and an id made only of dots is empty, so nothing is recorded for it.

### The cut ends on a character (0.69.1, 2026-12-10)

R332-res. `head -c 65536` could split a UTF-8 character and leave its first bytes at the end of the saved text. A byte of 10xxxxxx only continues a character, so while the first dropped byte is one the cut steps back, at most 4 bytes. `od` reads the byte: bash 3.2's own byte handling differs by locale. The harness cuts inside and right after characters of 2, 3 and 4 bytes and compares the whole file.

## plugins/task-runner/hooks/scope.sh

### Header

```text
Absolute-path shebang: fail-open must hold under a stripped PATH.
PostToolUse scope-lock tripwire. When a REGISTERED run (.claude/task-runner/active-run.json
at the project root) has declared its allowed files in .claude/task-runner/scope*.json,
this warns (non-blocking) if a write landed OUTSIDE the union of those sets — the "touch
only files the task lists" discipline made mechanical. The warning is emitted as the
PostToolUse stdout JSON envelope
({"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":...}},
exit 0) — the one non-blocking channel the executing model actually receives;
plain stdout text with exit 0 never reaches it (same channel reasoning as
candor's gate.sh clause 4, whose Stop event reaches the model only through exit 2).
No registered run, or no live scope file → no-op (the discipline is opt-in per run).
A Bash call that exits non-zero fires PostToolUseFailure instead, registered for Bash too;
the envelope then names that event. Such a command may have stopped before its redirect, so a
named target the previous call's marker post-dates is skipped, and on a call with no marker
(the run's first) a named target takes the effects wording below, never "revert". Fail-open.

WHAT IT SEES (0.41.0). Edit/Write/MultiEdit through `.tool_input.file_path`, AND Bash:
the files a command writes by `>`/`>>`, heredoc, `tee` or `sed -i`/`perl -i`, parsed by
cc_bash_write_targets below, resolved against the Bash call's cwd, kept only when they
are existing regular files under the project root, at most 8 per call (MAX_BASH_TARGETS).
Measured 2026-09-25 (rationale/2026-09-25-session-plugin-usage-review.md, finding 1): with
the host's `bashFirst` auto mode, 233 of 238 main-thread writes in one session were
`cat > file`, so an Edit/Write-only tripwire was blind on the default write path.

INTERPRETER WRITES (0.47.0). After a command naming python, node, php, ruby, perl, deno,
bun, cp, mv, install or patch, also each file git reports changed or untracked since this
hook's previous call in the run (the bash-write-effects block below), at most 8
(MAX_BASH_EFFECTS), judged against the scope as an Edit of it is. In four sessions of the
2026-10-13 retro, 40-85% of code writes went through interpreter heredocs (python3 - <<'EOF'
… open(p,'w')), which the parser cannot name. Such a path is worded apart from a named
target: it changed since the previous tool call and may not be this command's write, so
the warning sends the agent to `git diff` and never tells it to revert what it did not
write. The marker is dated on every Edit, Write and Bash call of a registered run, so an
Edit's file is not read again by the next Bash call; outside a run nothing is written. A
marker older than active-run.json, or dated by another session, reads nothing.
Everything under .claude/task-runner/ is the run's own state (active-run.json,
gate-pass.json, the scope files) and is never checked — a run commonly writes those
with `cat >`, and no card lists them.

STATE ROOT (0.41.0). Scope files are read from the project root, not the payload cwd,
which follows the model's `cd` (same review, finding 2): a run whose shell sat in
app/Models looked for app/Models/.claude/task-runner/, found nothing, and was silently
disarmed.

COVERAGE: every LIVE scope file in the run's state dir — the inline path's scope.json AND
the per-card scope-<cardId>.json files routing.md writes for delegated and tracked
cards — read as ONE UNION. An edit outside the union warns; an edit any live card
declared does not. Union, not per-file, because this hook cannot tell WHICH card an
Edit belongs to: the payload carries a path, not a card id, and charging an edit
against the wrong card's list would warn on correct work.

LIVE means: active-run.json exists, and the scope file is not older than it. Measured
(same review, finding 8): a finished run's scope-*.json files, left on disk, flagged the
NEXT task's spec edit as scope creep — the union was read whether or not a run was live.
A scope file from an earlier registration is now ignored, so re-registering a run
retires every stale file without deleting it.

WHAT IT STILL DOES NOT CATCH:
  - A WORKER IN ANOTHER WORKTREE. A subagent's Edit fires in ITS session with ITS
    cwd; a track worktree is a different tree with no active-run.json of its own, so
    its edits arm nothing here. That path is enforced by the prose diff-vs-declared
    check on return.
  - Scope-file drift INSIDE a live run. A card whose scope file is never written is
    unbounded here, and a finished card's scope-<cardId>.json written after this
    registration still WIDENS the union — the union fails toward silence, which is the
    right failure for an advisory tripwire and the wrong one for a gate. This is not a
    gate. mtimes compare at whole seconds under macOS's bash 3.2, so a stale file
    written in the same second as the registration counts as live.
  - Bash writes neither the parser nor git can name: a path held in a variable, a target
    past the eighth; after an interpreter run, a writer the effects block does not name
    (make, git apply, npx prettier --write), a gitignored output, a repo with no git, a
    file written then reverted, a mv or cp -p destination (it keeps the source's mtime),
    files past the eighth, and every write of the first Bash call after a registration
    (no marker newer than active-run.json) or of the first call of a session. A file that
    does not exist after the call is skipped.
  - Writes the command did not make: after an interpreter run, any file changed since this
    hook's previous call in the session (an IDE save, a cache or test output git does not
    ignore) warns, in the effects wording above. Every agent of a session in the tree
    shares one marker per root, so a parallel worker's write can be reported to another
    agent's call, or dated past by that call and missed by the worker that made it.
  - Any malformed scope file — invalid JSON, or no `allow` array — disarms the whole
    call, not just its own card: a partial union would warn about paths a card it could
    not parse had actually allowed.
  - A Write/Edit to an absolute path outside the project root: skipped on purpose, as a
    Bash target there always was. The run's own card index under the root is not
    exempt, so updating its status column still warns unless a card lists it.

fd 3 = the caller's real stderr, saved before the block so the two fail-open
warnings below (D7: missing jq / a malformed scope file) reach stderr — the block's
`2>/dev/null` is there only to silence incidental jq/grep noise and would eat a
plain `>&2` warning. (Honest limitation law: .claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws".)
```

### State hygiene: .claude/task-runner/ ignores itself

```text
STATE HYGIENE (0.34.4). .claude/task-runner/ is written by the run itself
(active-run.json, rv/, bg/, gate-pass.json) and by this plugin's scripts; none of
it belongs in a commit, and it showed up as untracked in every repo a run touched
(overseer's acceptance protocol names it as "other plugins' scratch"). A directory
can ignore itself, so the first hook to see it drops a `.gitignore` holding `*`.
```

### No registered run

```text
No registered run → every scope file on disk is a leftover (header, LIVE).
```

### The effects marker and the registration

```text
Effects are read against the marker the previous call of this run left, then the marker is
dated, on every call from here on. A marker older than active-run.json was dated before
this registration, so the window would span calls between runs: it reads nothing.
```

### A scope file with no allow array

```text
Valid JSON of the wrong shape is malformed too. Orchestrators wrote {card, allowed};
`.allow // []` read that as an empty list, and every edit of the run was "scope creep".
```

### Written paths, repo-relative

```text
Written paths, repo-relative. The run's own state dir is never in a card's scope and
never checked (header, WHAT IT SEES).
```

### bash_rel

```text
bash_rel <path> [marker]: keep a written path repo-relative when it is an existing regular file
under the root, outside the run's state, not older than [marker] and not kept already; status 1 otherwise.
```

### Relative targets and the Bash call's cwd

```text
Relative targets resolve against the Bash call's cwd: that is where the shell
wrote them, which is the one place the payload cwd is the right anchor.
```

### A failed command's named targets

```text
A failed command may have stopped before its redirect: a named target older than the previous
call's marker was not written, and with no marker to tell, a target takes the effects wording.
```

### An absolute path outside the root

```text
Normalize the edited path to repo-relative for comparison. An absolute path outside
the root (/tmp, the user's memory dir) is no card's file and was told to "revert
this edit"; it is skipped, as the Bash branch already skips one.
```

### The allow test: equality or a directory boundary

```text
Allowed if the edited path equals an allow entry, or sits under it as a
DIRECTORY. The boundary matters: a raw startswith made every entry a prefix of
unrelated siblings — "src/util.ts" admitted "src/util.tsx", "app/Models"
admitted "app/ModelsBackup/X.php" — so the lock leaked silently on the exact
near-miss paths a drifting edit produces.
-s slurps every scope file into one array, so `allow` is the UNION of all of them.
```

### The envelope built with jq

```text
jq builds the envelope so the message stays valid JSON whatever $rel contains.
jq presence is guaranteed here by the guard at the top of the block.
```

### 2026-12-07 — the shared parser (0.68.0)

The open-card test reads `card-status.sh --list` (WP8, F21). With card 100 the only open card the two-digit pattern saw no open card and the hook went silent for the rest of the run (`scope-hook.test.sh` "card 100 open keeps the check on" fails on 0.67.3).

### 2026-12-08 — a named target against the marker, under bash 3.2 (0.68.2)

`bash_rel` skipped a named target the previous call's marker post-dates with `[ "$2" -nt "$p" ]`. bash 3.2 (macOS `/bin/bash`), 4.0 and 4.4 compare `-nt` to the whole second; 5.0, 5.1 and 5.2 compare the full timestamp (4.0 and 4.4 probed in the `bash:<v>` images, 2026-12-08; 4.1–4.3 not probed). Under 3.2 a target written in the marker's own second therefore read as not older, and a command that failed before its redirect was told it had edited that file and should revert it: `scope-hook.test.sh` "failed redirect: a named target older than the previous call's marker is not reported" failed under 3.2 only, and 0.68.1's CHANGELOG named it.

The first fix replaced `-nt` with `find "$2" -prune -newer "$p"`. The PR #345 review found two regressions under bash 5, both reproduced in the container. Without `-L`, find dates the `-newer` reference by a symlink's own mtime, while `-nt` follows the link: a target that is a link older than the marker, written through after it, went unreported. And busybox find compares `-newer` to the whole second, so on Alpine without findutils bash 5 got back the bug fixed for 3.2. The test is now `[ "$2" -nt "$p" ] || [ -n "$(find -L "$2" -prune -newer "$p")" ]`. Each half says "newer" only when the marker is newer at its own precision, so the OR keeps whichever is finer: under bash 5 that is `-nt` alone, the code before this change. GNU find compares the full timestamp; so does macOS find: `f_newer` in apple-oss-distributions/shell_cmds `find/function.c` returns `ft.tv_sec > t_data.tv_sec || (ft.tv_sec == t_data.tv_sec && ft.tv_nsec > t_data.tv_nsec)`, with `t_data` the reference's `st_mtim` read by `stat` (read 2026-12-08; not run on a Mac). With bash 3.2 and busybox find both halves read seconds, as before. Cases: the link case fails without `-L` under both bashes, and a stub find that never answers fails without `-nt` under bash 5 (skipped below 5).

Not changed: lines testing a scope file against `active-run.json` and the marker against `active-run.json` still use `-nt` alone, so under 3.2 a scope file older than the sentinel by less than a second stays live and a marker dated in the sentinel's second reads no effects; no harness case puts those files in one second (the harness backdates `active-run.json` to 2026-01-01).

### 2026-12-08 — the other three `-nt` tests (0.68.5)

The three tests 0.68.2 left (above, "Not changed") now share `bash_rel`'s test, and all four go through one helper, `newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2")" ]; }; }` (PR #348's review asked for one copy, and for find only where `-nt` cannot decide): a scope file against `active-run.json`, the marker against `active-run.json` before the effects pass, and the same before a failed call's named targets are read against the marker. Under bash 3.2 each misjudged files in the registration's own second: a scope file written just before the registration stayed live, an interpreter's write after a marker dated in that second went unread, and a failed call's target older than such a marker was reported in the effects wording. The comment above `bash_rel`'s test now says why `-nt` stays (busybox find reads whole seconds), which the PR #345 review asked for: the old comment said find "keeps the nanoseconds" and gave no reason to keep `-nt`.

Cases (`scope-hook.test.sh`, times pinned with python3 `os.utime(ns=…)`; a filesystem that keeps whole seconds makes them SKIP): 15b's two scope files, one each side of `active-run.json` within its second; a marker after the registration within its second reads the write after it, and one before reads nothing; a failed redirect whose target is older than a marker dated in the registration's second is not reported. The three after-or-older-than-marker cases fail under bash 3.2 on 0.68.2 and pass on 0.68.5; under bash 5 all pass on both. 0.68.1's case "failed redirect: a named target older than the previous call's marker is not reported" was a coin toss under 3.2 (the review's low on :368): it needed `x.js` and the marker to share a wall-clock second. Both are pinned now, `x.js` at .1 s and the marker at .9 s of the second two before the marker's own (so the marker the next hook run writes is always newer than `x.js`, which the bash-5 stub-find case after it needs); with the test back to `-nt` alone it fails on every 3.2 run.

Cost: `newer` forks find only when neither `-nt` direction holds. Under bash 3.2 and 4 that is two files in one whole second: a scope file, the marker or a named target written in the registration's or the marker's second, one find each per call. Under bash 5 it is two identical timestamps, which the tests never meet in practice, so no find runs. A missing `bash-effects.mark` (a run root with no `.git`, where `cc_bash_effects_mark` writes none) is settled by `-nt` as well: the sentinel exists and the marker does not. Before the helper, round 1's `-nt || find` forked one find per live scope file on every tool call, and one or two per Bash call while the marker was missing, under bash 5 too (the coordinator's review low on #348).


### 2026-12-09 — a finished run reads card-status.sh's status word (0.68.12)

"Every card closed" read the cell by prefix, so a card left `doneish` turned the scope check off. It reads the word column
of `card-status.sh --list --words` now; `scope-hook.test.sh` "a card whose cell opens doneish keeps the check on" fails
on 0.68.11.


### 2026-12-09 — the run-live block: a TTL and an owner (0.68.12, round 2 on #362)

The coordinator's Q3: scope.sh's stand-downs (no active-run.json, another branch, every card closed) and its scope-file
filter (none older than the run), with drift.sh's copy of them, became one block, `templates/blocks/run-live.md`, and scope.sh gained the two tests only drift
had: the run is live while active-run.json, its index or a scope file was written within 24 h, and it names this payload's session or none.
An abandoned run, or another session's, no longer has scope.sh warning beside drift. Behaviour change: a run idle a day
(nothing written to any of the three) is silent here until a card moves or arms its scope file. The index is read with `find -L`:
card-status.sh writes a symlinked one at its target, so the link's own date never moved and a live run went quiet after a day. The closed words come from
`card-status.sh --closed`. Harness: the fixtures back-dated active-run.json to 2026-01-01 so scope files would be newer, which
the TTL reads as a dead run; they now use two hours and one hour back. New cases: a run two days idle is silent and checks once
its index moves; another session's run is silent; its own session and a payload with none still check; pc_shared_blocks names a
scope.sh whose block copy drifted (red before: no pair).

### A spec is exempt (2026-12-10, L388-F1)

Run: an Edit of `.cc-artifacts/taskmaster/specs/x.md` during a live run drew the warning, while `task-execution` § Hard cards tells the main session to amend that file. Exempt like the index's own directory; `PLAN.md` and another run's index there are still checked. A worker's edit of a spec is exempt too: the payload is not read for who wrote.

## plugins/task-runner/hooks/spawn-cap.sh

### Header

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.

PreToolUse spawn budget. Counts subagent dispatches per session and returns `ask`
once the count crosses a soft cap (default 20), then again at every doubling.

WHY THIS EXISTS. `scripts/turn-cost.sh` in the marketplace repo states the fact this
guard acts on: subagent turns are invisible in the transcript and they are billed.
A fan-out that was planned as three agents and became thirty is not visible anywhere
until the bill — not in the transcript, not in a summary, not in `parallel-planning`'s
estimate, which is prose the dispatcher reads once at the start and not again at
dispatch number twenty-six. Nothing in this marketplace counts.

WHY `ask` AND NOT `deny`. A large fan-out is sometimes right — a tracks run over a
dependency wave, a review panel over a big diff. The cap is not a claim that thirty is
wrong; it is a claim that thirty should be a decision someone made. A deny would make
the plugin wrong about the legitimate case; an ask makes the count visible exactly
once per threshold and costs one keystroke.

WHY IT DOUBLES RATHER THAN ASKING EVERY TIME. Asking at 21, 22, 23… trains the user to
approve reflexively, which is the same as not asking. Thresholds at 20, 40, 80 keep the
signal rare enough to read.

INSIDE A REGISTERED RUN (.claude/task-runner/active-run.json at the state root, naming
the checked-out branch or none) it NOTIFIES instead (2026-10-14), and its first threshold is
max(cap, cards x 3), cards counted from the run's index_path (a worker plus reviewers
per card). The run was already authorized, and the ask at #20 left one run idle for 67
minutes, then 25 at #40, while its sibling agents finished; neither approval changed
the plan. The notice goes to the user (systemMessage) and the model
(additionalContext), and names the plan.
Residual: a run that dispatches past its plan is told, not stopped. The branch is read with
`symbolic-ref`: a tag with the branch's name made --abbrev-ref print `heads/<branch>`, so the
run read as another branch's and the cap asked. A detached HEAD (exit 1) reads `HEAD`; any other
failure leaves the branch unknown, which matches the run.

WHAT IT DOES NOT CATCH, stated because the README tiers this:
  - Agents a SUBAGENT spawns. The count is keyed on the session, and a nested dispatch
    carries the parent's session id, so nesting inflates the same counter rather than
    escaping it — but a subagent that spawns through a different mechanism is invisible.
  - Cost. It counts dispatches, not tokens or dollars; a cap of 20 haiku calls and 20
    opus calls are the same number here and are not the same bill.
  - Anything about whether the fan-out was a good idea. That is
    `task-runner:parallel-planning`, which is prose and stays prose.

CC_SPAWN_CAP=<n> moves the first threshold; CC_SPAWN_CAP=off disables it.
CC_SPAWN_CAP unset: the /config option cc_spawn_cap decides.
Fail-open on every error path.
```

### One marker per dispatch, by mkdir

```text
One marker per dispatch, created with mkdir — atomic, no read-modify-write, so two
dispatches racing cannot lose a count. `$$-$(date +%s)-$RANDOM` alone can collide:
same PID, same second, and $RANDOM repeats within a seeded shell, which silently
undercounts. mkdir FAILS on collision, so the loop retries instead of losing the
count; ten attempts then give up (fail-open) rather than spin.
```

### The sentinel's branch

```text
A sentinel names the branch it was registered on; one left behind on another branch
turned this ask into a notice for unrelated work. Read as candor's clause 4 reads it: a
run differs only when both names are known and differ.
```

### The doubling thresholds

```text
Threshold at the first one, then every doubling: 20, 40, 80, 160…
```

### 2026-12-07 — the shared parser (0.68.0)

The card count for the plan reads `card-status.sh --list` (WP8, F21), so card 100 and a `| 1 |` row move the first threshold too.

## plugins/task-runner/scripts/behavioral-gate.sh

### Header

```text
behavioral-gate.sh — B1 completion gate: classify + own-tests + empty-detect + zero-check.

Deepest root cause this closes: the repo completion gate is a *static* linter — no
stage ever RUNS the produced artifact's own tests, so a code-producing run that
ships zero runnable check sails through green. This gate:
  (a) CLASSIFY   the touched files -> languages -> a real test runner.
  (b) OWN-TESTS  run that runner non-interactively, under a hard timeout, applying
                 per-runner EMPTY-DETECTION.
  (c) ZERO-CHECK a needs-coverage run that ships no runnable own-test FAILs.
  (d) HONEST report to stderr of what ran / was skipped / the verdict label.

Per-runner empty-detection recipe: references/runners.md — the table there mirrors
the EMPTY-DETECT logic below; THIS SCRIPT is the source of truth.

Exit contract:
  0  covered  OR honest  no-executable-surface
  2  fail:     empty-suite | no-behavioral-coverage | unverifiable-suite (fail-closed)
             | entrypoint-error (crash-on-invoke) | dead-affordance (flag is a no-op)
  3  usage

SAFETY: this gate RUNS code (the artifact's own tests) IN the directory it runs in —
a misbehaving suite CAN write there (runner cache dirs, coverage files, test-created
artifacts). Three modes decide which directory that is:
  --isolate   the gate builds the disposable checkout ITSELF: a detached `git worktree`
              of HEAD under <repo>/.claude/task-runner/iso/ (gitignored), verified to
              exist and to be a different toplevel than the live repo BEFORE anything
              runs (refuses, exit 3, otherwise — it never falls back to running in
              place), removed by the EXIT trap. It never reads or writes the live .env;
              when one exists and the tree has no .env.example, .env.dist or
              .env.sample to copy, the tree root gets an empty .env, so a loader
              walking up parent directories stops there.
              Inside the repo, not $TMPDIR (2026-10-14): a suite that only runs in a
              container (docker exec, sail, ddev, lerd) sees the repo's bind mount and
              nothing in /tmp, so a 119/119-green suite could not be run against the
              isolated tree at all. BG_TREE_REL (exported) is the tree's path relative to
              the repo, for `docker exec -w <mount>/$BG_TREE_REL`. Residuals: while it
              exists, a scanner run in the live tree (a watch-mode test runner, an IDE
              indexer, a test run whose discovery enters dot-directories) can see the
              copy; a tree a crash left behind is swept after a day, but a non-empty
              directory a container created in it as root fails the trap and the sweep
              alike, silently (`|| true`); BG_TREE_REL is from the git toplevel, so a
              container that mounts only a subdirectory of the repo cannot reach the
              tree; any other config found by walking up parent directories resolves to
              the live repo's copy.
  --in-place  the caller has already isolated (a temp fixture, a scratch clone); run
              in cwd. The dogfood harnesses do this and assert `git status --porcelain`
              (and a fixture-dir checksum) is byte-identical before/after.
  neither     as --in-place, EXCEPT inside a registered run's live tree
              (.claude/task-runner/active-run.json at the toplevel), where it refuses.
WHY --isolate exists (2026-09-24): the header used to say "tree isolation is the
CALLER's responsibility", so every run improvised worktree + symlink + env steps. One
such hand-built `git worktree add` was rejected with the rest of its Bash call, the
next call's `cd /tmp/<dir>; cp .env.example .env && php artisan key:generate` ran in
the live repo after the cd failed, and a developer's .env and APP_KEY were destroyed.
RESIDUAL --isolate does not close: vendor/ and node_modules/ are SYMLINKED from the
live tree (a fresh install per gate run is minutes), so a suite that writes into its
dependency dirs writes live, and Composer's autoloader, which resolves its own path
through the link, loads the app's PHP classes from the live tree; and the worktree is
HEAD, so uncommitted changes to tracked files are not what gets tested, except through
that autoloader (warned, not refused — the record is keyed by HEAD anyway).
```

### MACHINE EVIDENCE: bg_record

```text
MACHINE EVIDENCE. gate-pass.json is written by the MODEL, so on its own it records a
claim, not a run: a run can write {"head":...} having never invoked this script. This
writes what THIS script actually concluded, for the HEAD it concluded it at, and
candor's Stop gate (clause 4) cross-checks the claim against it.

Armed by the directory existing (created at run registration), so a plain non-run
invocation writes nothing. Called on EVERY exit path, including the honest
no-executable-surface pass: a legitimate run that produced no runnable surface would
otherwise leave no record, and the completion gate would block it forever for a pass
it actually earned. Failure to write is never fatal — verdict and exit code are
unchanged either way, so this can only ever add evidence, never withhold a result.
```

### bg_record: where the record lands

```text
--record-dir names the LIVE repo's bg dir. run.md runs this gate from a disposable
checkout so it cannot mutate the tree it is judging, which means $(pwd) here is the
temp copy: without the flag the record landed in a directory about to be deleted and
the completion gate then blocked an honest run for a pass it had actually earned.
Without the flag it is anchored at the git toplevel, not $(pwd), like
reduction-record.sh: run from a subdirectory, the gate looked for sub/.claude/…/bg,
found it unarmed, and left no record.
```

### TIMEOUT_SECS: 1800 s, and the suffix

```text
1800 s, not 60 (2026-10-14). The cap turns a hang into a verdict; it is not meant to
bound a healthy suite. At 60 a 1,926-test Pest suite and a docker-exec suite both read
TIMED OUT -> unverifiable-suite while green, and a gate that cannot be earned trains
hand-written gate-pass.json. Too high costs only the wait on a real hang. The Bash
tool's foreground ceiling is 10 minutes and its kill leaves no verdict, so run the
gate in the background. Entrypoint probes (--help, differentials) keep 60 s: a hung
--help is a crash, not a slow suite.
A suffix is read as GNU timeout reads it: `30m` reached `timeout` intact, but the tests on
the cap below errored on it, so the total and the 137 mapping were skipped.
```

### TOTAL_SECS: the whole gate, 6600 s

```text
The whole gate, isolate build included: 6600 s. From CLI
2.1.285 the host stops a background Bash call at its `timeout` (30 min default, 2 h max;
from 2.1.288 only in -p, SDK, CI and cloud sessions), and a stopped gate writes no verdict
(measured 2026-10-15). Seven suites at 1800 s ran 210 minutes. Each run starts with what
is left, so the gate concludes about 10 minutes inside the 2 h; one that finds nothing
left reads unverifiable-suite. SECONDS is reset: one inherited from the environment
started the clock there. 10#: a leading zero read as octal, and `08` ended the gate with exit 1.
```

### The portable hard-timeout wrapper

```text
---- portable hard-timeout wrapper -----------------------------------------
Prefers coreutils `timeout`/`gtimeout`; falls back to a perl alarm+fork (rc 124 on
timeout, GNU-compatible); last resort runs uncapped with a logged warning.
```

### run_with_timeout: -k

```text
-k: a suite that ignores TERM held `timeout` past its cap (a 1 s cap ran 6 s, measured
2026-10-15), and no total holds then. The KILL exits 137; at the cap that is a timeout.
```

### Arg parse: repeatable flags

```text
---- arg parse: --changed accepts a space/newline list OR repeated flag -----
--entrypoint <bin> and --differential 'flag::with::without' are BOTH repeatable
(card 07: shell-entrypoint smoke + differential dead-flag detection).
```

### --runner-for replaces, --runner adds

```text
--runner-for <lang> '<cmd>::<regex>' REPLACES that language's built-in runner; --runner
only adds one. A PHP suite that runs only through `docker exec` passed 119/119 as a
--runner while the built-in host phpunit beside it timed out, so the gate read
unverifiable-suite on a green suite. Stored as RF_<lang>: bash 3.2 has no assoc arrays.
```

### unset RF_*

```text
Only the flag sets these: one inherited from the environment replaced a runner unasked,
and an RF_custom<N> was called as parse_custom<N>.
```

### ISOLATION

```text
---- ISOLATION (see the SAFETY header) ---------------------------------------
Every step that can fail refuses with exit 3 and runs NOTHING: the failure this
exists for was a setup step that failed silently while the steps after it ran in the
live repo. Cleanup is one function so the WORKTMP trap below can call it too — a
second `trap … EXIT` would replace this one.
```

### isolate: the sweep of dead trees

```text
A reboot empties /tmp, not this directory, and a suite that exhausts memory kills the
gate before its trap runs (one session crashed a machine twice). A tree older than a
day is a dead gate's.
```

### isolate: the tree is verified

```text
Verified, not assumed: the directory exists AND git inside it names IT as the
toplevel. A tree that resolves to the live repo is the incident, so it refuses.
```

### isolate: dependency dirs

```text
Dependency dirs are symlinked, not installed: the residual named in the header.
Relative when the tree sits at the expected depth, so the link also resolves inside a
container that mounts the repo at another path; an absolute host path dangles there.
```

### isolate: the environment

```text
Environment: built from the tree's OWN committed example, by absolute path into the
verified tree. The live .env is never read — it holds the developer's credentials.
.env.dist too: Symfony's Dotenv reads it only while .env is absent, so an empty .env hid it.
```

### isolate: the empty .env

```text
The tree sits inside the live repo, so a loader that walks up parent directories for a
.env (python-dotenv's find_dotenv) found the live one. An empty one at the tree root
stops the walk; the live file is only tested for existence.
```

### isolate: APP_KEY

```text
Laravel: tests take their env from phpunit.xml, but the app still boots with
APP_KEY. Exported for this process only — `artisan key:generate` writes a .env
file, which is the command that destroyed a live key.
```

### IN FLIGHT: bg/running.pid

```text
IN FLIGHT. run.md runs this gate in the background, and candor's Stop gate (clause 4)
blocked a stop while it was still running for want of a verdict. bg/running.pid holds
`$$` and the HEAD being judged, so the Stop gate can tell "running" from "never run".
Written into the same bg dir as the record, and only where that dir already exists
(run registration creates it): creating it would arm bg_record outside a run. Removed
on exit only while it still names this process, so a second gate's file survives the
first one's exit. Residual: a SIGKILL leaves the file, naming a dead PID (or, once the
PID is reused, a live stranger beside the right HEAD).
Line 3 is the deadline, epoch seconds: start, total, then 60 s for the 10 s KILL grace
and the steps no cap covers. candor holds a stop until then, so a raised total moves it;
a fixed hold on candor's side was outlived by a raised total or an older gate's 210 minutes.
```

### (a) CLASSIFY

```text
---- (a) CLASSIFY: touched files -> language flags --------------------------
php/rs/rb/java+kt were added 2026-09-22 (SW 1 of the specialist panel). Before that
the classifier knew py/js/go and nothing else, so a PHP, Rust, Java or Ruby run fell
to HAS_OPAQUE=1 -> no-behavioral-coverage -> exit 2 with no flag to escape it, and
candor's Stop gate then refused every close: a gate that could not be passed rather
than a rule that could be followed. Measured on four fixtures with green suites:
EXIT=2 all four.
```

A shell script is executable surface (0.66.0, 2026-12-06, design review 12-06 row F01). `.sh` sat in the doc class
beside .md/.json/.yml from commit 71a70c7e (2026-07-16, card 06), with no reason recorded and no harness case
pinning it, so a diff touching only shell scripts ended `no-executable-surface`, exit 0, with nothing run, which the
completion gate reads as a pass. Now it is opaque: with no `--runner` it ends `no-behavioral-coverage` (exit 2), and
a project's shell harness declared as `--runner '<cmd>::<empty-regex>'` covers it. `.tmpl` (prose templates) stays doc.
Harness: `behavioral-gate.test.sh` 3d, three cases; the two exit-2 cases failed on 0.65.0.

### A red suite is failing-suite (0.66.0)

2026-12-06, design review 12-06 item TR I1 and rows H19/H20, decided by the user as TR-Q3 ("Red = fail"; relayed by
the coordinator). Every parser printed `covered` once a count showed, and a red run prints a count too: pytest's exit 1
logged "suite RED … coverage present" and returned `covered`, PHPUnit's `FAILURES!` was one of the count signals, and
the other parsers never read the exit code. The gate measured coverage and left the pass to the suite receipt, which
no machine check read, while README and SKILL.md said the verdict meant "passed". Now `covered_or_red` returns
`failing-suite` (exit 2) for a run that showed a count and exited non-zero, on every parser, `node --test` and a plain
`--runner`. pytest's `N failed`/`N errors` summary and PHPUnit's `FAILURES!`/`ERRORS!` read red even when a
`--runner-for` wrapper exits 0. Harness: `behavioral-gate.test.sh` RF block, one case flipped (it asserted covered on
purpose), 11 added; all 12 failed on 0.65.0 (the two wrapper cases checked against HEAD's script by hand).
Residual: another runner whose wrapper exits 0 over a failing test still reads covered; a non-zero exit after every
test passed (a coverage threshold, a linter chained into the test script) reads failing-suite, as the suite command failed (its log names no failing test since 0.68.11).

### pytest: the stats line only (0.67.1)

2026-12-06, post-merge code review of PR #329 (high, CONFIRMED, `behavioral-gate.sh:374`), fix picked by the user as
"3a". The 0.66.0 red check matched `[1-9][0-9]* (failed|errors?)` anywhere in the capture, exit 0 included, so a green
`--runner-for py` wrapper printing ruff's "Found 3 errors (3 fixed, 0 remaining)." and then "4 passed in 0.02s" read
failing-suite (the reviewer reproduced it: rc 2 on 0.66.0, rc 0 on 0.65.0), and so would a warning such as "1 failed
attempt". `py_red_stats` first keeps only stats-shaped lines, comma-separated `N <word>` items ending ` in <secs>s`
(pytest's `-q` form, its `=`-framed form and its `(0:01:15)` suffix all have it), then looks for `N failed` or
`N error(s)` there. Single-word items, so "1 failed attempt in 2.5s" is prose. Here-strings, as in negative-control's
classify_red. Harness: `behavioral-gate.test.sh` sib cases "ruff --fix, then pytest" and "a warning, then pytest"
(both failed on 0.67.0) and a framed `1 passed, 2 errors` redsib case (red on both). Residual: prose that is itself
stats-shaped ("retry: 1 failed, 2 passed in 3s") still reads red; `pytest -qq` under a wrapper exiting 0 prints no
stats line, so its `F` letters read covered (pre-existing, `behavioral-gate.test.sh` "pytest -qq" pinned it then; read red since 0.68.11, sib "pytest -qq, an F letter").

Review of the fix (PR #336, two highs, CONFIRMED): single-word items missed pytest-subtests' `3 subtests passed` and an
older pytest's `in 0.12 seconds`, so such a red line under a wrapper exiting 0 was no stats line, and the evidence check,
still matching `N passed|failed` anywhere, read covered (0.67.0: failing-suite). Prose alone ("retry: 1 failed attempt,
giving up", exit 0) read covered on the same check. `py_stats` now takes an optional `subtests ` before the word and
` seconds` as the unit, and `py_ran` takes the passed/failed count from a stats line only (unittest's `Ran N tests` and
the `-qq` progress line unchanged). Harness: 2 redsib cases and the "a retry banner, no pytest" sib case (all failed on
the first 0.67.1 commit, 1eee161f), and a green subtests sib case (passes on both). Residual: another plugin's
multi-word category still ends no stats line, and prose that is itself stats-shaped still reads red.

### pytest: the matched part, and the Results block (0.67.2)

2026-12-07, two open mediums of PR #336's reviews. One (`behavioral-gate.sh:373`): `py_stats` kept the whole line a
stats shape matched, so "connect: 1 failed attempt, 2 retries in 1.5s" (stats-shaped at its tail) then "4 passed in
0.02s", exit 0, read failing-suite on the "1 failed" at the line's head. `py_stats` now keeps only the matched part
(`grep -oE`). The other (the coordinator's independent review, `behavioral-gate.sh:377`): pytest-sugar and
pytest-pretty replace the stats line with `Results (0.01s):` and one indented `N <kind>` line per kind (sugar adds an
indented `- path:line test` line under `failed`; its error kind is singular, `1 error`), so a green run under
`--runner-for py` read unverifiable-suite on 0.67.1 (0.67.0 matched `N passed` anywhere: covered). The coordinator's
review offered the block or a Misses line; the brief chose the block: `py_stats` also prints the count lines of a `Results (Ns):` block,
which both the evidence check and the red check read. Shapes from a local run on 2026-12-07 (pytest 9.2.0,
pytest-sugar 1.1.1 under `--force-sugar`, pytest-pretty 1.3.0; wheels from PyPI in a /tmp dir, removed): pretty's
default verbosity prefixes its progress line with the file name, so the `-qq` progress-line check misses it too; its
`-q` form already read covered through that check. Harness: `behavioral-gate.test.sh` sib "a retry log, then
pytest", "pytest-sugar", "pytest-pretty" and redsib "pytest-sugar", "pytest-pretty, an error only" (all fail on
0.67.1), with redsib "pytest after a retry log" and sib "a Results header, no counts" (pass on both). Residual: a block
whose lines a wrapper prefixes (`app-1  | Results …`) reads as no block; prose that is itself stats-shaped still reads
red.

### 0.67.3: PR #337's open medium and lows

2026-12-07, one medium and the lows of #337's review (`.scratch/review.md` there), plus two of the coordinator's. Medium
(`behavioral-gate.sh:373`): `grep -oE` keeps the leftmost-longest match and consumes the char after it, so "1 failed, 1
flaky-retry, 3 passed in 0.12s" kept only "3 passed in 0.12s" and "up: 2 retries in 1.5s 1 failed, 3 passed in 0.02s" lost
its "1 failed", each reading covered under a wrapper exiting 0. `py_stats` is one awk now: it scans each line without consuming the boundary. The first fix dropped a line when a match followed `N <one word>, ` and kept the marker `unreadable-count-item` so the progress-line and `Ran N` fallbacks of `py_ran` do not count (the review of #339 found the progress line read covered before the marker). The independent review of #339 then argued, from the fixture of sib "a plugin kind after pytest own kinds" with no pytest run, that pytest prints a plugin's kinds after its own ("1 failed, 3 passed, 1 flaky-retry in 0.12s"), which the dropped-line rule never saw: the item regex read a kind as `[a-z]+`. A run on 2026-12-09 bears out the order, not the hyphen: pytest 9.2.0 with pytest-rerunfailures 16.7 printed `1 failed, 1 passed, 1 rerun in 0.01s`, whose kind is plain `[a-z]+`. A kind is `[^ ,]+` in both item positions now, so that line is one stats part and reads red in any order; the drop rule stays for a part after a count item no part could start from (an identifier glued to it, `job_1 failed, 3 passed`). The second shape reads its own red stats part, failing-suite. The prose case
"1 failed attempt, 2 retries in 1.5s" has two words before the comma and stays prose. mawk's `substr(s, 0, 1)` returns
the first character, so the pre-match char is read only for a match past column 1. Awk rules use explicit ranges, not
classes, except the two Results rules that were already class-based. Mutation check: removing the `- ` skip or `{ b = 0 }`
fails one case each. Residuals, left as Misses by the user's pick (2026-12-07, the independent review of #339 closed the line reader): a voided line loses a red part it holds; a two-word kind (`2 flaky retries,`) before a part does not trigger the `unreadable-count-item` marker, so `1 failed, 2 flaky retries, 3 passed in 0.12s` reads covered; the trailing word-boundary check has no test (sib "an identifier glued to a count" pins the leading one; both have cases since 0.68.11). The `-q` progress line plus a plugin-kind line now reads failing-suite in pytest's order and in the middle. The pretty `-q` redsib fails on 0.67.1 (run against 8a6a692c's script, 8 failures there in all).
Not run: a fresh pytest-pretty `-q` capture; its shape (bare progress line, then the Results block) is the 0.67.2
derivation's. Lows applied as written: rv-consent's dir-variable pattern (first a `"…"` alternative, which the review of #339 showed could cross `; ` from an earlier assignment's closing quote; now a quote is an ordinary value character), rv-observe's `lens`/`critic`
names, standing lines, comment cuts, the silent neighbour now holding a record dir inside a `$(…)`. Left unchanged: the
independent review's "five medium findings" count, which is right (the 0.67.2 bullets cover rv-observe and 2f' in one, the
red check, sugar/pretty and the SKILL step-3 doc as four more mediums; the hand-written note is the low).

### --runner and the opaque surface

```text
--runner is the escape for the FIFTH language — anything the classifier still calls
opaque. Declaring one satisfies the opaque surface: the caller has named a command
and the output that means "it ran nothing", which is the only thing the classifier
was ever supplying.
```

### An --entrypoint never stands in for a suite (0.67.1)

2026-12-06, post-merge code review of PR #329 (two mediums: `behavioral-gate.sh:255` and `SKILL.md:66`). SKILL.md
step 3 said a run passes the zero-check with "a runnable own-test or a smokable entrypoint", but the script never
let an entrypoint stand in: the no-runner branch exits before `smoke_entrypoints` runs, and a resolved runner with no
own test is `no-behavioral-coverage` whatever `--entrypoint` says. On 0.65.0 a shell-only diff did exit 0, but as
`no-executable-surface`, before the smoke too. The review offered two fixes; the doc was changed, not the code. A
`--help` smoke runs the argument parser and proves the script starts, not that the changed logic works, so counting
it would let a deploy script's untested change read `covered`, the false green 0.66.0 removed. Step 3 now says an
opaque surface needs `--runner`. Step 1 says "a shell-only diff", and that a `.sh` beside a file whose runner
resolves (a `.py` with pytest) rides on that suite: the reviewer ran `--changed "deploy.sh src/calc.py"` green and
the script never ran. Making every opaque file beside a resolved runner need its own `--runner` was not done:
`HAS_OPAQUE` is set by any extension outside the list (`.css`, `.toml`, `.vue`, `Dockerfile`), so it would block
most mixed diffs. Harness: `behavioral-gate.test.sh` 3d pins the entrypoint case (green on 0.67.0 as well, a pin of
the stated contract). The mixed-diff limit is recorded only.

0.67.2 (2026-12-07, open medium of PR #336's review, `SKILL.md:82`): step 3 said "an opaque surface needs --runner"
without step 1's condition, so a reader took a `.py` + `.sh` diff with no `--runner` for a failure, while the
script reads it covered on the pytest suite. It now says an opaque-only diff (a `.sh`, or a type no runner resolves,
docs at most) needs `--runner`. Doc only.

### ZERO-CHECK helpers

```text
---- ZERO-CHECK helpers: is a runnable own-test statically present? ---------
`-print -quit`, never a bare `-print | grep -q .`: grep -q exits on the first line, and
once the path list outgrows the pipe buffer (64 KB) find dies of SIGPIPE, exit 141,
which pipefail makes the probe's verdict. Every repo large enough to matter read as
"no runnable own-test", so the closing gate could not be earned there. Residual: an
unreadable directory find reaches before the first match still exits non-zero.
```

That residual closed in 0.68.11 (§ 2026-12-09 below).

### rs_has_tests

```text
Rust tests are USUALLY inline `#[test]` fns in the same file, not a separate naming
convention, so the static zero-check greps for the attribute as well as tests/. The
pattern is deliberately loose (anywhere on the line, any `#[<path>test…]` attribute:
`#[test]`, `#[tokio::test]`, `#[rstest]`, `#[test_case(..)]`) and deliberately not
`#[cfg(test)]`, which is a module gate and not a test. Over-matching — a commented-out
attribute — costs nothing: cargo then runs and the empty-suite branch renders the
verdict. UNDER-matching is the expensive direction, because it reports
no-behavioral-coverage for a crate that does have tests.
```

### run_capture: the temp dir

```text
---- run a runner, capture combined output + exit code ----------------------
All captures land in one script-scoped temp DIR removed by an EXIT/INT/TERM trap,
so a signal between mktemp and the read can never leak a temp (mirrors
negative-control.sh's isolation). run_capture is ALSO called inside the
`$(verdict_*)` command-substitution subshells below: those inherit WORKTMP but do
NOT fire the parent's EXIT trap, so the dir survives until the parent cleans it —
and the trap's `rm -rf` returns 0, so it never clobbers the script's exit code.
```

### run_capture: terminal codes

```text
Terminal codes off: Pest (colors="true"), jest (FORCE_COLOR, `docker exec -t`) and vitest
(CI set) colour a file too, splitting `Tests` from its count. Probes compare raw output.
```

### Per-runner verdict banner

```text
---- (b)+(c) per-runner verdict: covered | empty-suite | no-behavioral-coverage | unverifiable-suite
```

### parse_<lang>

```text
---- parse_<lang>: CAP and RUN_RC -> verdict, after a run that started and did not time out.
The built-in runner and --runner-for share them, so a replacement must show the evidence the
built-in would have: a `docker exec` into a stopped container exits 1 with no count, and read
covered while --runner-for skipped this. Each also takes the count line of the language's
sibling runners (unittest, minitest, nextest, gotestsum, bun, Playwright), which a
replacement is often for.
```

### parse_py: pytest -qq

```text
`pytest -qq` prints no summary line, only its progress line (`....F  [100%]`): a pass or
fail letter there is the count.
```

### verdict_js: tests N

```text
'tests N' alone is not trustworthy: some node versions count an empty file or a
skip-only suite as 'tests 1'. Cross-check the executed counts (pass+fail+todo)
from node's summary — zero executed assertions => empty, whatever 'tests N' says.
```

### verdict_pkg: --passWithNoTests

```text
--passWithNoTests disables the very empty-suite signal this gate relies on:
jest then prints a GREEN "Test Suites: 1 passed" line while running zero tests.
A suite whose runner is invoked with it cannot be verified — fail closed.
```

### parse_js: the jest Tests: label

```text
The jest "passed count" must follow jest's own 'Tests:' label with only counts between,
so a "Test Suites: 1 passed" line (printed even for an empty --passWithNoTests run)
can NEVER satisfy coverage, and a workspace prefix (`web:test: Tests: …`) still can.
Mocha's "N passing", node/TAP "tests N", bun's "Ran N tests" and a line that opens
with "N passed"/"N pass" (Playwright, bun) remain.
```

### parse_go: build failed

```text
A build/setup failure runs ZERO tests yet prints 'FAIL pkg [build failed]';
route it to unverifiable-suite BEFORE the covered check so it never reads green.
```

### parse_go: covered before empty

```text
COVERED is checked BEFORE empty: in a multi-package module one package can have
passing tests ('ok') while another has none ('[no test files]'). Any real result
line proves tests ran, so empty is declared ONLY when no result line exists.
Result lines only: a bare `^---` or `^ok` also matched a wrapper's own banner
("--- :go: unit tests") above a docker error, and read covered.
```

### php / rs / rb / java

```text
---- php / rs / rb / java (SW 1, 2026-09-22) --------------------------------
Each follows the SAME three-step shape as py/js/go above and must: (1) declare
no-behavioral-coverage when no own-test exists statically, (2) declare
unverifiable-suite when the runner binary is absent — never a silent pass, and
(3) check its EMPTY signal BEFORE its covered signal wherever the empty output is
unambiguous, and AFTER it wherever a multi-target runner can print both (rs, like go).
Unparseable output is unverifiable-suite. The table in
skills/behavioral-gate/references/runners.md mirrors these; this script is the
source of truth.
```

### parse_php: the covered signal

```text
PHPUnit green: "OK (5 tests, 9 assertions)". PHPUnit red and Pest both print a
"Tests:" summary line carrying a non-zero count.
```

### parse_rs: compile error

```text
A compile error runs ZERO tests while printing a non-zero exit; route it to
unverifiable BEFORE anything else so it never reads green (same trap as go's
'[build failed]').
```

### parse_rs: covered before empty

```text
COVERED before EMPTY, as with go: a crate has one 'test result:' line per target
(lib, each bin, each integration test, doc-tests), so a 0-passed line sits beside
a real one routinely. Empty is declared only when NO target passed anything.
```

### parse_rb

```text
"0 examples, 0 failures" is the empty signal and it is unambiguous — rspec prints
exactly one summary line per run — so it is checked first.
```

### verdict_java: --rerun-tasks and wrapper order

```text
--rerun-tasks on the Gradle path, measured 2026-09-22: a plain `gradle test` on an
already-built tree prints `> Task :test UP-TO-DATE` and executes NOTHING, and the
gate is run from a copied checkout that carries build/ — so the second invocation of
an honest green suite failed. Forcing the task is what makes the Java arm passable
at all. Cost: the compile is redone (0.6s on the probe fixture; minutes on a large
module, which is what BEHAVIORAL_GATE_TIMEOUT is for). Maven's surefire always runs.
BOTH wrappers before EITHER system binary. A project that ships ./mvnw is a Maven
project, and a `gradle` that happens to be on the developer's PATH has no business
building it — checking the system binary first ran the wrong build system whenever
both were present.
```

### parse_java: the empty signals

```text
Surefire's empty signal is "Tests run: 0"; Gradle's is a test task that found no
source. A task reported UP-TO-DATE executed nothing THIS invocation, which is not
a pass either — name --rerun-tasks rather than guess.
```

### parse_java: defensive UP-TO-DATE

```text
Defensive: --rerun-tasks above should make this unreachable on the Gradle path, but a
wrapper or init script can still skip the task, and a skipped task is not a pass.
```

### parse_java: Gradle's weak signal

```text
GRADLE'S WEAK SIGNAL, stated rather than hidden. `gradle test` prints no counts at
all on a green run — only "BUILD SUCCESSFUL" (verified against Gradle 9.7.1,
2026-09-22) — so for that one path the gate falls back to "test sources exist
(checked above) and the test task did not fail". That is weaker than every other row
in this file. Two ways past it, both named in runners.md: a suite whose tests are all
filtered out by a --tests selector, and a build that sets failOnNoDiscoveredTests to
false (on Gradle 9 the default TRUE turns a zero-discovery run into the build failure
matched as empty-suite above — that default is doing the empty-detection here).
Only for the built-in run, which checked test sources first: a --runner-for command's success
line can come from a build that never ran a test, so a replacement must print a count.
```

### verdict_custom

```text
--runner '<cmd>::<empty-output-regex>'. The CALLER owns the empty signal here, which
is the whole point and also the whole residual: a regex that never matches turns an
empty suite into a green one, and nothing in this script can tell. What the gate
still owns is the pair of failures a declaration cannot paper over — a command that
never started (126/127/signal) and one that hung (124). Under --runner-for, parse_<lang>
then decides.
```

### Entrypoint smoke and differential dead-flag

```text
--- entrypoint smoke + differential dead-flag (card 07) --------------------
Own-tests + zero-check above establish that a runnable behavioral suite EXISTS
and is NON-EMPTY. Card 07 hooks in HERE: for each declared shell entrypoint,
 (a) SMOKE it in a non-destructive form (--help) and assert it boots — a
     crash-on-invoke is exit 2 entrypoint-error.
 (b) DIFFERENTIAL: for each --differential 'flag::with::without', run the
     entrypoint WITH the flag and WITHOUT it and assert the observable output
     differs AS DECLARED (with-marker only-with, without-marker only-without).
     A flag whose presence changes nothing is exit 2 dead-affordance. This is a
     DIFFERENTIAL check, not "assert not error" — a silent no-op flag boots fine.
 (c) A .md entrypoint is a command/skill prompt doc, NOT a shell binary: it is
     reported (not-shell-smokable -> routed to B2/review) and NEVER executed,
     NEVER silently passed, NEVER failed.
Reuses the card-06 isolation/timeout helpers (run_capture / run_with_timeout).
```

### smoke_entrypoints: markdown

```text
(c) markdown prompt doc — do NOT execute; report + route (not a silent pass)
```

### smoke_entrypoints: (a) SMOKE

```text
(a) SMOKE: non-destructive probe under hard timeout; assert it boots (non-error)
```

### smoke_entrypoints: usage exit vs crash

```text
A hard crash — killed by signal (>=128), not-executable (126), not-found
(127) or timeout (124) — is a genuine entrypoint-error. But a conventional
--help/usage handler may print usage and exit with a SMALL non-zero code;
that is not a crash. Distinguish by whether usage/help text was printed.
```

### smoke_entrypoints: empty markers

```text
An empty with/without marker makes 'grep -qF -- ""' match every line, so an
unwired flag would spuriously read as observable — reject it as a usage error.
```

### smoke_entrypoints: marker direction

```text
with-marker must appear WITH the flag and NOT without it; without-marker vice-versa
```

**2026-11-07, list files (Track 1 PL3, `taskmaster-docs/integration-roadmap-2026-11-07.md`).** Two
sessions in `rationale/session-retro-2026-11-05.md` (24d655d6, c4be0af8) handed `--changed` a FILE of paths; it
was read as one changed `.txt`, classified doc, and recorded `no-executable-surface` with nothing run, a record that
would satisfy the completion gate. A `.txt`/`.lst`/`.list` token whose lines are single tokens with at least one
existing path, or any `@file`, now expands to its lines; a prose `.txt` still classifies as doc.
Not done: lerd's vite worker provisioning the gate's throwaway worktree (`public/hot`, `.env`, partial
`node_modules`, 24d655d6) — the trigger lerd uses was not established, so no fix was attempted.

**2026-12-08, the pipefail race (task-runner 0.68.4).** Standing: `gate` for the 25 reads below, `recorded` for the rule.

- **What shipped.** Under `set -euo pipefail`, 25 reads tested captured runner output as `printf '%s\n' "$CAP" | grep -q…`: the node `--test` fallback (2), `parse_js` (2), `parse_go` (3), `parse_php` (3), `parse_rs` (3), `parse_rb` (2), `parse_java` (4), `verdict_custom`'s empty regex, the `--help` probe's usage test, and the four `--differential` reads of `$out_with` and `$out_without`. The comment above `py_stats` already forbade the form; `py_stats`, `py_red_stats` and `py_ran` read here-strings.
- **What it did.** `grep -q` stops at its first match. Once more than a pipe buffer follows the match, `printf` dies of SIGPIPE and pipefail makes 141 the test's status, read as no match. A PHPUnit `FAILURES!` followed by more than that (a wrapper's next suite; its own failure listing prints before it) read `covered` when a wrapper exited 0 and the `Tests:` line came last; usage text followed by a long `--help` printout and a non-zero exit read as a crash (`entrypoint-error`); an early empty or covered signal fell to `unverifiable-suite`; a differential marker early in long output read as missing (a wired flag drew `dead-affordance`) or a marker that must be absent read as absent (an unwired flag passed).
- **Found.** PR #347's cross-plugin scan (its report, 2026-12-08, "Findings").
- **The fix.** `text_grep <text> <grep args…>` runs grep on a process substitution of the text: no pipe status is read and no temp file is made, and `printf`'s stderr goes to /dev/null, so a parent that ignores SIGPIPE leaves no "write error" line in the gate's log. The pytest readers' four here-strings read through it too, so the file follows one rule, stated in one comment under `set`. No case tells those four apart: the gate's own capture (`$WORKTMP/cap`) needs a writable temp dir, so where a here-string cannot write a file, `run_capture` cannot either.
- **Left alone.** The seven `find … -print -quit | grep -q .` tests (`*_has_tests`): find writes one line at most, so grep has read it whole before it can stop. (Right about SIGPIPE; the pipeline's status was still find's, non-zero past an unreadable directory: § 2026-12-09.) The three `grep -oE … | grep -oE … | tail -1` count reads in `verdict_js`: every reader there reads to the end.
- **Proof.** 25 `race:` cases in `behavioral-gate.test.sh`, each runner printing its signal line and then 280 KiB (past twice the 64 KiB pipe buffer of Linux and macOS), with a closing line where the old form would read that instead. All 25 red against 0.68.2's script, green on the fix; each site reverted on its own turns exactly its own case red (25 mutants, 2026-12-08). Every `--runner-for` case goes through `parse_<lang> wrapped`; the built-in gradle path, the node fallback (a stub `node` first on PATH), `--runner`, `--help` and `--differential` have their own.
- **Residual.** Nothing gates the rule: a new `| grep -q` after a pipe of runner output passes every check until a case covers it. `negative-control.sh` still reads here-strings (0.65.x), outside this change (a drained pipe since 0.68.11).

### 2026-12-09 — four edges of the gate (0.68.11)

The 12-08 backlog's P09 rows: L349-6, L349-7d, L-336c, L-336e, R329-L2, L-339 and the #336 lows in this file, then one fix round on PR #359's review (one high, CONFIRMED, and the mediums and lows inside the brief). Standing: `gate` for each behaviour below unless it says otherwise.

- **An unreadable directory (L349-6).** `*_has_tests` ran `find … -print -quit 2>/dev/null | grep -q .` under pipefail. GNU find exits 1 once it has failed to read a directory, `-quit` included, so with a `chmod 000` directory read before the test file's it printed the test file and still failed the pipeline: `no-behavioral-coverage` on a repo with tests (reproduced 2026-12-09 on 0.68.8, a go fixture). `has_file` runs `[ -n "$(find … -print -quit)" ]`, so the output decides. The 0.68.4 entry's "find writes one line at most" was right about SIGPIPE and missed the status. rs's `grep -rqm1` fallback was already safe: POSIX has `grep -q` exit 0 on a match even after an error. Harness: `behavioral-gate.test.sh` UD, seven cases, each with a `chmod 000` dir that find lists before the test file's dir; all red on 0.68.8, and go's probe alone put back turns go's case alone red. readdir order varies by file system: hashed on ext4 and ZFS, creation order on btrfs, newest first on this machine's tmpfs. Each fixture makes two new dirs beside the test file, locks the one find lists first and moves the test file into the other, so no order can put the test first and no retry is needed. The first cut made one locked dir after the test's and skipped when the order went the other way (PR #359's review, medium); the review round renamed the test dir and retried, but a rename keeps its hash on ext4 (one seed per file system) and ZFS (one per directory), so the retries were not independent and some file systems would fail for good (the coordinator's review of #359, medium). rs's file must stay under `tests/` (`-path './tests/*.rs'`), so its two dirs sit inside `tests/`. A case skips only where find reads the dir anyway (root). Green on tmpfs and on ext4 here (2026-12-09). The bash 3.2 image runs as a non-root user, so CI runs them under 3.2 too.
- **An empty-output regex grep cannot read (L349-7d).** `text_grep "$CAP" -Eq -- "$empty"` returns grep's 2 for a regex it cannot parse, which `if` reads as no match: `--runner 'echo 0 tests::(^0 tests'` over an empty run read `covered` (reproduced on 0.68.8; #349's review, B5). The brief's pick: a usage error, never covered. `check_spec` greps an empty line with the regex at parse time and refuses grep's 2. It also refuses a regex matching both an empty line and a probe line of ordinary text (`.*`, `^`, `x*`), which read every run `empty-suite` once the whole suite had run; the message says "an empty line and ordinary text", not "every line", since `^[^0-9]*$` matches both yet misses a line with a digit. `--runner`'s check moved from after classification into the argument parse, so the refusal comes before `--isolate` builds a tree. `^$` passes, though it matches any blank line, so a run printing one reads `empty-suite`. Not refused: a regex that never matches an empty run (the caller's residual) and a broad one that misses an empty line (`.`, `.+`), which reads every run with output `empty-suite`; refusing those would mean guessing which ordinary text a real empty signal never matches. Harness: C5 (four cases) and an RF case; the three refusal cases red on 0.68.8; a mutant dropping either refusal turns its own cases red.
- **A quiet pytest's red (L-336c).** The brief: read output with no recognisable result line under an exit-0 wrapper as unknown, unless that fails a legitimate quiet pass. Traced first: the wrapped path already reads such output `unverifiable-suite` (`py_ran`), and pytest 9.2.0 prints its progress line at `-qq` and `-qqq` on a green run (run 2026-12-09 in a python:3.13-alpine container with wheels from PyPI, removed after), so no quiet pytest prints nothing. What read covered was the red `-qq` run: its progress line (`.F`) counted as a suite that ran, and its F was never read. `py_red_named` reads an F or E progress letter (R, pytest-rerunfailures' rerun, allowed beside them), a `FAILED <path>.py::<test>` or `ERROR <path>.py::<test>` line, and unittest's `FAILED (<kind>=N` as red, whatever kind comes first: unittest prints failures=, errors=, skipped=, expected failures=, unexpected successes= in that order, so a run that skipped a test and had one unexpected success opens `FAILED (skipped=1` (the coordinator's review, low), and the log quotes the line that matched. The FAILED/ERROR lines matter where pytest-cov's warnings split the progress line from its `[100%]` (captured the same day: `.F`, the warnings, then `[100%]` alone), which leaves no progress line to read. The first cut matched `^(FAILED|ERROR) <token>::` and `^FAILED \(`, so a Rust tracing line (`ERROR my_crate::module: retrying`) before a green stats line read `failing-suite` on a green run: PR #359's review, high, reproduced by the host's built-in review and here, CONFIRMED by a refuter; the match now needs `.py::` and unittest's `<kind>=N`. The built-in pytest run's exit-1 verdict is unchanged; on exit 0 it gains the named-red read too, so a green run whose output echoes `FAILED x.py::y` (pytester under `-s` or `-rP`) reads `failing-suite` (the coordinator's review, low). `py_ran`'s progress class takes R as well, so a green `R..  [100%]` under a wrapper exiting 0 reads covered, not `unverifiable-suite` (round 2, the user's pick). Harness: nine sib cases, all red on 0.68.8, and two prose cases (the tracing line, `FAILED (see deploy.log)`) that the first cut read red; a mutant dropping each alternative, or widening it back, turns its own case red. sib "pytest -qq" pinned an F line as covered and now holds a green one; four cases whose progress line carried an F (two plugin-kind lines, an identifier glued to a count, pretty `-q`) carry none, or the F alone would decide them and leave their own readers unpinned.
- **The red log line (R329-L2).** `covered_or_red` logged "tests ran and at least one failed" for every non-zero exit, a coverage threshold (pytest-cov exits 1 after `1 passed`, captured) or a linter chained after the suite included. `red_named <kind>` reads each runner's own failure line: node's `fail N` and TAP `not ok`; jest/vitest `N failed`, mocha `N failing`, a `FAIL` file line; go's `--- FAIL:` (indented for a subtest) and its test-timeout panic, never the package `FAIL` line, which goleak or a TestMain check prints after every test passed; Pest's and PHPUnit's failure counts; cargo's `test result: FAILED`; rspec/minitest failures or errors; Surefire's `Failures:`/`Errors:`, Gradle's `> test() FAILED` and `N failed`; for a plain `--runner`, a failed/failing/failure count and the TAP, go, cargo and PHPUnit markers, but not "errors", which linters print. pytest and PHPUnit name their reds before `covered_or_red` is reached (`py_red_stats`, `py_red_named`, `FAILURES!`/`ERRORS!`), so red_named has no pytest arm and no PHPUnit markers. With none, the log says "the runner exited N with no failing test named" and quotes the last line naming fail, error or a threshold, else the last non-blank line, cut at 200 characters. The brief asked for the last line, which for a threshold is usually the green summary (jest's "Ran all test suites.", pytest's "1 passed"); the user picked the cause line in round 2. A zero count (`0 failures`, `Failures: 0`) names no cause. The verdict stays `failing-suite` (TR-Q3). Harness: six cases with no failing test named (red on 0.68.8; one quotes the last line after a `0 failures` count) and nine red cases that check the named line; red_named forced true turns the first group red, forced false the second, go's package-line match put back turns the goleak case red, and the zero-count strip taken out turns the `0 failures` case red. Not pinned: the alternatives no case prints (vitest, mocha, bun, Playwright, TAP, jest's `FAIL <file>`, node's `fail N` behind a js script, go's timeout panic, gotestsum, minitest errors, cargo's marker behind a plain `--runner`); a wrong one changes only the log line.
- **No /dev/fd (the review's medium).** `text_grep` read a process substitution, which opens `/dev/fd/N`; on Linux without /proc (a chroot or sandbox) the open fails, and every match read false: a `--runner`'s empty regex never matched, so an empty run read `covered`, and `check_spec`'s probe passed any regex. `text_grep` now pipes the text into `{ grep …; cat >/dev/null; }`: the reader drains what grep leaves, so printf never takes SIGPIPE, and nothing needs a temp file or /dev/fd. `py_stats`' awk and `last_line` read plain pipes; both read to the end. Harness: the 25 `race:` cases, all red when the drain is taken out. Recorded: a run with no /dev/fd, which no harness here can produce.
- **printf|grep at the PHP and custom checks (L-336e).** Not reproduced. 0.68.4 moved all 25 sites to `text_grep`; `grep -n '| grep'` on 0.68.8's script finds only `verdict_js`'s count reads, where every reader reads to the end, and the seven find probes above. The race cases "PHPUnit FAILURES! first, its Tests: line last" and "--runner, its empty signal first" pass on 0.68.8 and here.
- **Docs (L-339 and the #336 lows).** The header's Misses named only PHPUnit's `FAILURES!` (the code reads `ERRORS!` too) and listed an enforced behaviour, "an `--entrypoint` smoke never stands in for a suite", which now sits on line 2; "skips a two-word kind" now says the red count is lost and the run reads covered unless an F letter or a FAILED/ERROR line names the failure; "leaves its word-boundary checks untested" is gone: sib "an identifier glued to a count before its time" and "a time glued to a word after it" pin both checks (a mutant dropping either turns its case red; the trailing check had no case before).

### 2026-12-10 — a wrapper exiting 0 over a red run (0.68.16)

Backlog row L359-Q2 (PR #359's report, Q2), the coordinator's picks. Standing: `gate` for the behaviour, `behavioral-gate.test.sh` WR.

- **What was wrong.** `covered_or_red` trusted exit 0. pytest's and PHPUnit's reds were read from the output; a wrapper exiting 0 over any other runner's red run (`jest || true`, `-go test` in a Makefile, `rspec | tail -1`, `mvn -Dmaven.test.failure.ignore`) read `covered`. With the WR block and 0.68.13's script, 62 of its 92 cases are red.
- **Why not `red_named`.** The brief asked for it to be applied to the verdict. Its patterns are loose because they chose a log line: run on the green captures below, they match a jest describe named "FAIL path", a test named "3 failed logins lock the account", a console.log of "Tests: 1 failed", go's `--- FAIL:` printed by a test under -v, and a Rust panic message "2 failed". `wrapped_red` matches whole lines instead, and one list serves every language, since a wrapper (`make test`) runs more than one runner. `red_named` still chooses the log line of a non-zero exit.
- **Captures.** 2026-12-10, in containers since removed: jest, vitest 5.1.2, mocha, node 24 (`node --test`, its tap reporter), bun 1.4.5, Playwright (no browser needed for a test with no page), go (plain, -v, a timeout, a compiled binary), gotestsum (plain and --rerun-fails), cargo 1.99, nextest, rspec, minitest, test-unit, PHPUnit 13.5, Pest, Maven 3 with Surefire 3.5.2 (failure.ignore, rerunFailingTestsCount), pytest 9.2 with pytester. Each runner has a red and, where a test's name or output could mislead, a green case. By hand, and marked "fixture" in the harness: Gradle, Pest 1, JUnit 4 textui, bats, the line prefixes, CRLF, an rspec error outside an example, a minitest error alone, nextest's flaky line.
- **Context, where one line is not enough.** mocha's `  1 failing` is also how it prints a suite of that name, so it counts under `N passing` or `N pending`; bun's ` 1 fail` only as the last before `Ran N tests across`; Playwright's `  1 failed` only over a test's `›` line; a TAP `not ok` only with a plan, and never a todo or skip (`node --test` exits 0 over a failing todo); rspec's total only under its `Finished in`, unless the output holds none (`| tail -1`); go's `--- FAIL:` only with no `=== RUN`, since -v shows what a green test prints, and a bare `FAIL` only as the last line. gotestsum --rerun-fails exits 0 after a green rerun yet says `DONE 2 runs, 3 tests, 1 failure` and leaves the first run's `FAIL` lines, so there only a `(re-run N)` failure of the last run counts; a `DONE N tests` line is held until the next line of its kind says whether a rerun followed. A Surefire class line (it ends in its time) may be the first try of a flaky test: only the total counts.
- **pytester.** pytest -s and -rP echo the sessions a pytester test runs, red ones included, and the first header shares a line with the outer's `test_a.py `. Counting nested headers fails under -q, where the outer prints none; pytest's own temp dir in the session's rootdir (`/pytest-of-<user>/pytest-<N>/`) tells the two apart in all four captures (-s, -q -s, -rP, -vs). `own_sessions` drops those sessions from what every check reads, the built-in pytest run's too, and only once the outer run's own total follows: the first cut let an inner session killed before its closing total take the outer's, and a red run then read covered (the review's critical; it was failing-suite on 0.68.13). An inner run with -q prints no header: its bare red total, then a green one with no `[100%]` between, reads covered under a plain `--runner`, as on 0.68.13, and stays red under `--runner-for py`, as on 0.68.13.
- **A direct runner.** The brief: its exit status stays authoritative. So Surefire's testFailureIgnore in a pom, or Gradle's ignoreFailures, read covered when the gate runs mvn or gradle itself. The built-in pytest and PHPUnit runs keep the red they already read from the output at exit 0 (0.66.0, 0.68.11).
- **Read red, though green.** A wrapper that reruns a red suite until it passes prints the red total first, and `jest a; jest b` prints the same shape with a real red, so both read `failing-suite`; Gradle's test-retry plugin prints `N tests completed, M failed` over a run it passes. The red line there is the runner's own summary of a run that was red; PR #379's review read the brief's "keep it covered" the other way, and the report puts it to the user.
- **Proof.** Each pattern, context rule and prefix taken out or widened in a copy of the script (85 mutants) turns at least one WR case red. Green under bash 5 and 3.2, and under mawk, busybox awk, gawk and BWK awk. The WR helpers read the run's output by redirection: a first cut piped it in, and the pipe's subshell lost seven cases from the tally.
- **The review round (PR #379).** Two reviewers, one of them running real jest, vitest, Playwright, bun, node and cargo: 1 critical, 10 highs, and mediums and lows, fixed in one round where they were in the boundary; each case under "Forms the first cut missed" that names a finding was red on the first cut. vitest's unhandled `Errors` count, Playwright's errors outside a test, cargo's abort, bun's `--bail`, jest's `N of M total` and Maven's tag under a docker compose prefix read covered before it. vitest prints `Errors` under dangerouslyIgnoreUnhandledErrors too (not run), which the header's Misses names.
- **Not changed.** An all-red mocha or cargo run (`0 passing`, `0 passed`) reads `empty-suite`, not `failing-suite`, whatever the exit status: the parsers test for zero first. Exit 2 either way.

### 2026-12-10 — an all-red run is not an empty one (0.69.1)

L379-F1: what "Not changed" in the entry above named. `parse_js` and `parse_rs` test for a zero count once no positive one shows, so mocha's `0 passing` and cargo's `0 passed` read `empty-suite` with every test red; `verdict_custom` did when the caller's regex is those words. `all_red` asks `wrapped_red` first, whose forms are whole lines, and takes only mocha's, cargo's and nextest's. Narrow on purpose: a jest file that would not load (`Test Suites: 1 failed`, `Tests: 0 total`) ran no test and stays `empty-suite`. Output captured from mocha 12.0.3 and cargo 1.100.1. Harness ZR: 14 cases, 9 red on 0.68.17's script; the other 5 hold the empty runs. The nextest case is written by hand.

## plugins/task-runner/scripts/check-receipt.sh

**2026-12-10, 0.68.18 (backlog L364-F4).** `run` said its result would not be recorded only once the command had ended, so a mistyped first command cost a second suite run before anyone knew. The same test now runs before too, unlocked: another run ending meanwhile can change the answer, and the message after the run stays the true one.

### Header

```text
check-receipt.sh — `run` runs a check from the repo root and records it in .claude/task-runner/receipt.json; `check` says if it still holds.
Fresh: same HEAD, exit 0, its own log ending `exit 0`, and an unchanged digest of tracked changes, untracked files and root .env* files.
```

### 2026-11-11 — the copied index kept no time

`tree_digest` copied `.git/index` with plain `cp`, so the copy's mtime was the moment of the copy. Git treats an
entry as possibly changed ("racily clean") only when the file's mtime is not older than the index's; with a newer
index it trusts size and time. A same-size edit soon after the receipt (`echo b > a.txt` over `a`) could then go
unseen and `check` printed `fresh`. Seen as `board-core.test.sh` "receipt agreement, stale" red in CI on PR #269
(the push to master before it failed in the same step; its log was not readable, so that it was the same test is
not confirmed). Loop in a fresh repo, 300 runs each, one machine (Linux 7.0, git on ext4): plain `cp` 6 wrongly
fresh, `cp -p` 0. `git-workflow/scripts/receipt-fresh.sh` carries the same function and got the same change,
unmeasured on its own. Not established: why the file's time and the index's time compare that way on this
kernel; the fix is by measurement, not by a full account of the cause.

### 2026-12-08 — `local -x` under bash 3.2 (0.68.5)

`tree_digest` declared `local -x GIT_INDEX_FILE` with no value and assigned the temporary index later. bash 3.2 gives a bare `local -x` an empty value and exports it, so `git rev-parse --git-path index` and every later git call saw `GIT_INDEX_FILE=`: the index path read `./`, `cp -p` failed, and `check-receipt.test.sh` failed 41 cases under 3.2 only (git-workflow's `receipt-fresh.sh`, the byte-identical twin, 24). The variable is now declared with its value, `local -x GIT_INDEX_FILE="$tmp"`, where the plain assignment was. Probed under 3.2 and 5.2 (PR 2's container): with the old form 3.2 exports an empty string when the caller has none and hides an inherited value before the assignment; with the new form both bashes show a child the inherited value (or none) before the assignment, the temporary index after it, and the caller's value after return, which is what 5.2 showed with the old form.

### 2026-12-09 — a lock on the receipt; a tee failure is no failed check (0.68.12)

WP3 F16 and F17 (backlog P01). **The lock.** `run` read receipt.json, added its entry and renamed a temp file over it with
no lock, so runs at once dropped each other's entries: on 0.68.11 eight at once beside a `suite` entry kept
`p1 p2 p5 suite`, and eight with no receipt yet kept one (`check-receipt.test.sh`). The read-modify-write, and the log
write with it so a name's log and entry come from one run, now hold `.cc-artifacts/task-runner/.receipt.lock`: a noclobber
(O_CREAT|O_EXCL) file. The brief said "mkdir (uutils-safe per #297)"; #297's own derivation (plugin-candor.md § Marker
lock) found mkdir(1) under uutils coreutils exits 0 when it loses the race, and its uutils-safe lock is noclobber, so this
is that lock. The eight-at-once case also runs with a `mkdir` on PATH that reports success and makes nothing. A lock
older than 10 s (RECEIPT_LOCK_STALE_SECONDS) is taken over; a waiter tries 150 times 0.1 s apart, past that age, then
writes unlocked and says so. Whether the receipt is extended or replaced is decided under the lock, so the first of several
runs on a new commit writes it and the rest extend it. Residual, candor's too: two waiters that both judge one lock stale
can both take it.

Review round (PR #362, the built-in review, refuted to low): a waiter that judged the lock stale removed whatever file was
there, so A could break the stale lock and take it, then B, which judged the same stale lock, removed A's live one. The
lock now holds the run's token (`$$.<epoch>.$RANDOM`); a stale one is broken by `mv` to a name of the waiter's own, which
only one waiter wins; when the moved file is fresh (another run took the lock between the look and the rename) it is linked
back with `ln`, which fails if a third run took the lock meanwhile; and a run removes only a lock holding its token. The
harness drives that race with an `mv` on PATH that swaps in a fresh lock just before the rename: the lock is kept, the run
waits, then records (red before). Residual: the third-run window above, and a holder stalled past 10 s.

Round 2 on #362 (the coordinator's review): the break could still leave two holders (every waiter sees a lock stale in the
same second; one moves another's live lock; a holder releasing while its lock is parked has it restored unheld). The rename
into receipt.json now happens only while the lock still holds this run's token; on a mismatch the temp file is dropped and the
read-modify-write starts over from a fresh read, at most RECEIPT_WRITE_TRIES (5) times, then no receipt is written, saying so.
Case: a `jq` on PATH that, after the write to the temp file, puts its own token in the lock and adds its own entry; both
entries survive (red before: the other run's was lost). Residual: the instant between the token check and the rename; a lock
restored unheld blocks the next run until it is 10 s stale. The comment that a run with no temp file "is recorded without" its
tail was false: the tree digest needs a temp index in the same TMPDIR, so no receipt is written. It now says so, and so does
`run`: `no receipt written: no temp file could be made in <TMPDIR>, so the working tree could not be read` (a case; before,
the reason did not name TMPDIR).

**The tee.** Output went through `tee` into a temp file. A tee that stopped early left the command to die of SIGPIPE,
recorded as exit 141; one that failed its file and kept passing output left an empty tail above `exit 0`, saying nothing.
Reproduced with stub `tee`s on PATH (one exiting at once, one draining and exiting 1); the review relayed a crash nobody
traced, so these are how a tee failure looks to the script, not a measured production failure. A tee that fails now hands
the rest of the output to `cat`, the command's own exit is recorded, the log holds `(output not kept: tee exited N writing
the temp log)` where the tail goes, and `run` says so on stderr. A TMPDIR with no room for a temp file no longer refuses
to run (exit 5): the command runs, and since the tree digest needs a temp index there too, no receipt is written, saying
why. TAIL_LINES stays 60, nothing in the code argues for another; CHECK_RECEIPT_TAIL_LINES sets another whole number, and
anything else is a usage error.

### --replaces-failed (0.68.13)

A different command never replaces a failed run at one commit and tree, so `false` then `true` stays red. Once close-run.sh
read the receipt, that made one mistyped first command final for the commit. The flag takes the reason, works only for a
passing run, and keeps `replaced: {cmd, exit, why}` in the entry, carried into later runs of the same check there, so `check`
and the closing report say what was replaced. git-workflow's receipt-fresh.sh reads the receipt on its own and has
printed the same words since 0.17.9. Nothing checks the reason.

## plugins/task-runner/scripts/close-run.sh

New in 0.68.13: ledger row WP11 (plugin review 2026-12-06: SYNTHESIS §3 WP11, TR review I2), carrying F22, H18, H29's second
half, Q19's first part, L352-Q4 and L357-Q4a; F08's gate-pass/closed-run half is rv-consent.sh's, below.

Why a script. run.md step 4 was prose the model executed: it typed `cards_total/done/parked/skipped` into gate-pass.json (a
real run wrote `cards_done:8` while skipping seven reviews), ran coverage-close.sh with a handler for exit 1 only (F22: exit 3,
an index with no `## Coverage`, had none) under "Standing: gate where run" although "the run may still close" (H18), copied
coverage-close's `status:` lines into Not delivered instead of routing them to card-status.sh (L357-Q4a), printed run-cost.sh's
line after the report so candor sent the report back once (L352-Q4), and renamed active-run.json and cleared the phase by hand.
The script does each in a fixed order and refuses to write anything until every check holds.

Order and exits. The counts (card-status.sh `--list --words`), then coverage-close.sh and park-check.sh, then the suite receipt
(`check-receipt.sh check --name suite`) and `bg/bg-<HEAD>.json` (no bg/ dir: said, not checked, since such a run's gate writes
no record). Exit 1 prints one line per blocker and writes no pass; a gate-pass.json naming HEAD is removed then, since it
no longer holds (an earlier close at this commit, or one typed by hand). Exit 2 is a run that is not this session's to close:
none registered, another session's (register-run.sh from this session takes it over and keeps its records), another branch's,
or only a closed-run.json left by another session or an unrelated commit (a crashed run), which is named and left alone:
register-run.sh deletes it at the next registration.

Picks made here (the coordinator's 12-08 blanket, "do your pick until we 100% done, take edge cases into account").
- **Q19, a `missing:` line.** It does not stop the close: the criterion goes into `not_delivered` and the printed
  `Not delivered:` lines, and candor's clause 4 holds the closing report to naming each. `partial:` and `uncovered:` go the
  same way: both are criteria the run did not deliver, and run.md already asked for all three.
- **Coverage not checked.** coverage-close's exit 3 (no `## Coverage`, no card table, card-status.sh failing) and a run with no
  index close with `Coverage: not checked — <reason>` and `"coverage":"not-checked"`, never called a gate.
- **A second close.** At the same HEAD, from this session, it closes again (the pass is refreshed). So does a run file renamed
  by hand, before 0.68.13 the documented close: a typed pass at HEAD, or none, and this session's id or none. candor's clause 4
  holds exactly that state, so refusing it (the PR's first commit did, saying "delete it") left no way to close. HEAD may have moved since: a fix
  after a send-back, or step 5's "Retry parked tasks now". The run is still this one when its pass's commit is in HEAD's
  history and the file names this session or none, or, amended away, when it names this session and start_sha is. Refused at
  first, which left only register-run.sh, whose new start_sha and time made every review and control record stale. One that finds a blocker reopens the
  run, closed-run.json back to active-run.json with its time kept, so the records still count and the hooks see a live run, rather than leaving a closed run whose index says otherwise.
- **The suite receipt is required.** The TR review's K8 put the receipt read "inside WP11's script" rather than in candor;
  run.md has run the suite through check-receipt.sh since its receipts shipped.

- **--check.** Until 0.68.13 step 4 ran coverage-close and park-check before the gates; inside the close alone they ran after
  them, so an `unclassified:` park found there cost a commit and a second two-hour behavioral gate. Step 4 now opens with
  `close-run.sh --check`, the index's part of the close, which changes nothing.
- **A gate still running.** With no green verdict at HEAD and bg/running.pid naming a live behavioral-gate.sh on HEAD (candor's
  bg_running rule: the deadline, then /proc or kill -0), the line says to wait. behavioral-gate.sh takes no lock, so "run it"
  started a second one beside the first. A suite still running leaves no such record and is still asked for. Only the recorded
  PID's own command line counts, and never a caller of the script: candor's wider scan, any process under the repo naming
  behavioral-gate.sh, found the Bash call running the close itself after a SIGKILL left running.pid. The scan is for a
  sandbox's own PID namespace, which a Bash call cannot see out of, so it is left to candor's hook.
- **A suite that cannot show green.** The receipt is the one record the close requires that master's candor never read, so
  what a receipt cannot say became a dead end. A failed run of another command stays until that command passes: the line
  prints it and check-receipt.sh's `--replaces-failed`. No suite, one red before the run, or one that rewrites files git
  sees: `reduction-record.sh --kind suite --id suite-<HEAD12>`, newer than the run file, as the no-runner exit works; candor
  already holds the report to naming each reduction.
- **No numbered card row.** card-status.sh lists only rows whose id is digits, so a table of A1, A2 read as 0 of 0 cards and
  park-check's exit 3 blocked every close with no fix named. The line now says to number the Card column.

Counts that disagree with the index (L341r2-8): the script's read wins and the line names both ("gate-pass.json said done=3
parked=0 …; the index has done=2 parked=1 …"), for a pass at HEAD only. candor 0.18.4 compares the same four counts with its own read of the table.

Not done: the out-of-scope list at close (TR C6, `git diff --name-only start_sha..HEAD` against the scope union) waits on
TR-Q2/Q4, two real runs that count what scope.sh's per-call warning catches, so it stays out.

Harness: `scripts/__tests__/close-run.test.sh`, a throwaway repo registered by register-run.sh, each exit and edge above; run
under bash 3.2 by `scripts/bash32-harnesses.sh`. End to end with candor: the repo's
`scripts/smoke/completion-gate-hook-tests.sh` (the script's lines copied into a report pass; leaving out the Not delivered
line is sent back). Not run: a live model calling it.

## plugins/task-runner/scripts/code-redteam-diff.sh

### Header

```text
code-redteam-diff.sh — deterministic core for the code-redteam skill.

Two modes:
  --base <git-ref> [--paths <glob>...]
      Print `git diff <git-ref>..HEAD`, optionally scoped to the given paths.
      This is the exact code slice the refuter panel is fed.
  --dedup <seen-file>
      Read a findings list on stdin (one per line, format: file:line<TAB>title)
      and print only the NOVEL findings — those whose file:line plus normalized
      title does not already appear in <seen-file> (same format). SEEN means
      seen, so <seen-file> holds every previously confirmed finding.

Exit codes: 0 normal, 3 usage error.
```

### normalize_title

```text
Normalize a finding title: lowercase, collapse whitespace runs, trim ends.
Keeps dedup stable across trivial title rewording between rounds.
```

### key_of

```text
Turn a raw "file:line<TAB>title" line into its dedup key
"file:line<TAB>normalized-title". A line with no tab keys on itself.
```

## plugins/task-runner/scripts/coverage-close.sh

Added 2026-11-07 (Track 1 PL6; `rationale/plugin-landscape-comparison-2026-10-31.md` item R1, after spec-kit
`converge` and flow-next). A run could close green while a spec criterion's only card was parked: the index showed
the parked card, but nothing joined it back to the criterion it carried, so the final report said "done". The
script joins the card table's Status column with the `## Coverage` table. Run on the three card sets under
`taskmaster-docs/tasks/` on 2026-11-07: all exit 0 (every card done); the harness flips one fixture's status to prove
the verdict is not vacuous.

### 2026-12-07 — the shared parser (0.68.0)

Card rows come from `card-status.sh --list` (WP8): the first card table only, as the writer edits it. The done test on each cell is unchanged.

### 2026-12-07 — CRLF and pipe-less Coverage rows (round 2 on #341, 0.68.0)

A CRLF `## Coverage` separator (`|---|---|\r`) failed the separator test and printed `uncovered: ---`, which run.md copies into `Not delivered:`; a header with no closing pipe lost its last column (the scan stopped at `NF - 1`), so the table read as absent (exit 3). The CR is stripped first, the header is scanned to its last cell as card-status.sh does, and a separator may lack its closing pipe. Cases: taskmaster's `index-grammar.test.sh` (each failing at 1b31424e).

### 2026-12-09 — one status vocabulary (0.68.10, backlog P04b, L341-4)

The done test was `^(done|complete|completed|merged|✅)` since the script was added, while taskmaster's index lint
(0.68.0) FAILs every word outside card-status.sh's `STATUSES`. The pick, relayed from the user's 12-08 "do all
recommended": one vocabulary, the grammar's. Only `done` is done; any other first word prints `status:` with the card and
its cell, counts not done, and makes the exit 1. `commands/run.md` step 4 (another PR's file) does not route a `status:`
line and reads coverage-close's exit 1 as a criterion with no done card, so the line itself carries its fix, the
`card-status.sh --card <id> --to <word>` call. The words come
from card-status.sh's `STATUSES` line at run time, so the reader cannot drift from the writer; the lint keeps its own copy,
checked by `index-grammar.test.sh`. The word test is the lint's: a word followed by nothing, a space, `(` or `:`. "The
line" is named by card id and cell, since `card-status.sh --list` carries no line number. An empty card table now says so
(`LRC`: `--list` exits 0 with no rows) instead of "no card table". The review of PR #357 found card-status.sh's own
failures (exit 2, 127) read as "no card table", the crash-as-verdict pattern this PR removes from index-lint; they exit 3
naming the failure, as does a card-status.sh with no `STATUSES` line. The awk runs `LC_ALL=C`, as the lint's does: gawk
in tr_TR folds `SKIPPED` to a dotless i.


### 2026-12-09 — the words come from card-status.sh (0.68.12)

#357 gave this script its own whole-word `word()` over a vocabulary sed-scraped from card-status.sh's STATUSES line. It
reads `card-status.sh --list --words` and `--statuses` now, the one classifier (card-status.sh § 2026-12-09); a
card-status.sh that prints no vocabulary, or rows with no word column, exits 3 naming it. Every verdict message is unchanged;
the exit-3 message for a card-status.sh with no vocabulary changed, from `no STATUSES line in <path>` to `card-status.sh
--statuses printed no status words`. Residual, named in the header (round 2 on #362): the script still finds the card table
itself to skip its rows (its own trim and header test), a second copy of card-status.sh's locator.

### 2026-12-10 — join by criterion id (0.68.19, backlog P20, WP10)

A row that opens with `C<n>` takes the cards that cite it as well as those in its `Covered by` cell. The union, not the ids alone: a set half converted, or a table coverage-check corrected by hand, would otherwise lose a card today's reading counts, and the close would go green over it. A citing card with no card row is left out: a dropped card's file must not make the close report a criterion undelivered. The function that reads the cites is a copy of taskmaster's card-read.sh (a plugin cannot source another's file); `index-grammar.test.sh` compares the two.

Review round (PR #384): a row opening with two ids or a range written with blanks (`C1 and C2.`, `C1 – C3`) joined as its first id and dropped the rest; it now joins as none, as `C1-C3` did. A cite coverage-check overrules comes off the card (its SKILL.md), since the union would count it as delivering.

## plugins/task-runner/scripts/dispatch-lint.sh

- 2026-12-23: a run started with `@PROMPT.md` had a dispatch refused for "fixed copy" and "medium blender" that TASK.md asked for. The transcript holds the attached file as an `attachment` line, and a dialog opened by a script as `toolUseResult.answers` on an entry with empty content; neither was read. An option's description counts only when that option was picked.

### Header

```text
dispatch-lint.sh — mechanical contract check over ONE drafted subagent prompt.
Usage: dispatch-lint.sh [file]   (reads stdin when no file is given)

delegation-contracts § Prompt contract names six elements; four are
string-checkable and this lint checks exactly those:
  1. an absolute path            (fresh context — relative paths are coin flips)
  2. a scope lock                (what NOT to touch, stated)
  3. a required return shape     (format/cap stated, not hoped for)
  4. the closing data instruction ("final message is data", no-preamble)
The other two (constraints/conventions, the done-when) are not string-checkable — judgment owns them.

Exit 0: all four present. Exit 1: each missing element printed.
Residual: presence-of-phrase, not quality-of-contract — a scope lock that
locks the wrong scope passes. The delegation-contracts skill's reader judges that part.
```

### 2026-12-21 — v1's phrasing, and the design checks (Acme review)

The Acme v1 session (2026-12-18/19) made 14 Agent calls. Replayed through this script, all 14 failed, and
some fails were false: "Write ONLY that file" and "Report back in under 120 words" matched neither the scope-lock
nor the return-shape regex, and "Do not write files" / "Give the source URL after each fact" in the eight research
prompts did not either. Widened: scope lock + `write only`, `only that file`, `do not write files`, `read-only`;
return shape + `in under N words`, `N words max`, `after each fact`. On the 14: the three direction forks and
the Lovable fork now miss only the closing data line (they missed three, or two); the research prompts miss the
absolute path and the closing data line (they missed four).

The intent checks come from the review's prompt rubric (`.cc-artifacts/acme-review-2026-12-21/understanding-findings.md`
§3, S1 audience, S4 fixed vs open, S5 acceptance, S9 the user's words). The four creative prompts scored 4/9 on it,
the ten fact-finding prompts 7/7 to 8/8. The four quoted none of the user's words; fixed the headline ("Ship to servers
you own."), the typeface (Archivo), the medium (an isometric drawing) and the section order; carried a four-item ban
list; and gave "Iterate until it looks finished and distinctive" as the only bar. The next user turns were "the font is
ugly, some of it screams AI" and "the content should be more marketable, less technical".

- **Which prompts are design work:** a making verb, two distinct design words (hero, headline, motion, typeface …)
  and no read-only marker. On the 14 v1 prompts: the four creative ones classify, the other ten do not.
- **The user's turns** come from the transcript: queue-operation enqueue records (six of v1's ten corrections were
  typed mid-turn and live only there), string user turns, and AskUserQuestion answer values. Task notifications,
  `[Subagent hand-back]` records, other sessions' messages and compaction summaries are not the user's; the Exploded
  fork's own hand-back says "isometric technical drawing", which would otherwise have read as chosen. The user typed
  "IBM Plex" at 07:09, so the Lovable prompt's Plex is not flagged; Archivo was never typed, so it is.
- **Forks** skip the user's-words and audience checks (they inherit the conversation); the bar and over-constraint
  checks still apply, since all four v1 creative prompts were forks.
- **Thresholds:** a ban list at four items (v1's lists had four or five); a section list at five named sections, or
  three plus two sequencing words. Big type names two sections and is not flagged for it; it is flagged for seven
  fixed copy lines, Archivo, the ban list, the bar and the missing reference.
- **Cost:** 162 ms on the real 75 MB v1 transcript for the Lovable prompt, 71 ms for a research prompt (one run each).

Residuals, recorded: phrasing only (a made-up "the user said" passes); curly-quoted copy is not seen; a choice the user
made by picking an option whose words they never typed (v1's "I think more in 4", which chose the isometric direction)
reads as unchosen; the typeface list is a fixed list of common families.

Review fix, 2026-12-21: "Write Playwright tests for the landing page hero animation" has a making verb and three
design words, so it was design work and spent the session's one deny. A test, QA or refactor word (tests, e2e,
Playwright, Cypress, Vitest, Jest, Pest, PHPUnit, QA, refactor, regression) in the prompt's first sentence now marks
an engineering dispatch, which the design checks skip. Only the first sentence is read, so a design prompt whose
done-when names a test is still held to them; one that opens on a test word is not. The six design and brief
fixtures open on a draft, build or research line and still classify as before. `dispatch-lint.test.sh` has the
Playwright prompt as a silent `--intent` case; against the script before: 8 pass, 1 fail.

2026-12-22, review findings H2 and M6: the user's turns were read only from prompts stored as one string, and `human` dropped any opening with `<`, so a typeface typed beside a pasted screenshot (a list of blocks) or in an IDE (its context first) read as "never named" and spent the hook's one deny. The reader now takes the text blocks of a list prompt with no tool result and cuts leading IDE context first. A fix on a design surface opened outside `eng_re` ("Fix the hero animation jank on Safari. Make the change in … only." was held to the design checks); fix, bug, debug, jank, crash and perf words joined it. Standing: gate (`dispatch-lint.test.sh`: the Safari jank prompt, and Fraunces named beside an image, in an IDE, and never).

## plugins/task-runner/scripts/park-check.sh

Added 2026-11-10 with task-execution § Hard cards and preamble clause 10, from
Anthropic's "Safely scaling multi-agent teams with Claude Fable 5.2" (2026-11-09,
https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/): 1,000 agents, an early Fable 5.2, a
shared Postgres database and Git, 28.7 hours. What was taken, and the line of the report behind each:

- Park on evidence, not an estimate: helpers judged 47 of 60 statements infeasible within budget, most were then
  proved; "Agents tend to give up on hard problems and misjudge their difficulty."
- Split a card that is too big: any helper could split a piece and "each piece could assume the pieces beneath
  it"; the hardest statement became a tree of 2,418 tasks, up to 10 levels deep.

What was not taken, and why. "A refused call is never routed around" (a classifier block stopped the team for a
person's review; a block on a helper removed that helper, a block on the lead ended the run): drafted as preamble
clause 11, then cut. task-runner's skill text sat 15 bytes under `pc_plugin_corpus`'s 160,000-byte cap, and
`hooks/scope.sh` already refuses the out-of-scope write itself, so this was the rule with the least to add; `guard`
stays as a park reason. (Wrong about scope.sh, corrected 2026-12-10: it warns and refuses nothing, so no hook stands in for the cut rule.) The other two rules were paid for by folding `delegation-contracts` § Anti-patterns and
`parallel-planning` § Failure modes into one paragraph each. A shared claim table that any worker writes: the report's own limit was about 100
agents on one machine, this plugin caps a level at 6 and keeps one index writer, so a second writer buys a race
and no throughput. Per-agent VMs, the network cut and the offline monitor: a harness's job, not a plugin's.
Timed "keep going" reminders to the lead: candor's completion clause already refuses a registered run that stops
without its gate pass.

The script gates the one part a script can read, the shape of the status cell. It cannot tell `evidence` written
over a forecast from a real one. Run on the three card sets under `taskmaster-docs/tasks/` on 2026-11-10: all
exit 0 (no parked card in any). Nothing here is measured on a code run: the source proved theorems against a
machine checker, and no eval with a control arm exists for these rules.

### 2026-12-07 — the shared parser (0.68.0)

Card rows come from `card-status.sh --list` (WP8): the first card table only. The parked-cell rules are unchanged; a `skipped` row is still not read (an open decision).

### 2026-12-09 — status words and split children (0.68.10, backlog P04b, L341-4 and L341-3)

A cell whose first word is not in card-status.sh's `STATUSES` was skipped silently (only `parked` and `skipped` were
read), so `merged` from a `--tracks` run or a hand-typed `complete` passed the close. It prints `status:` and fails, as
coverage-close does; the fixture's `blocked-by 02` became `blocked — by 02`, the word card-status.sh writes.

#341's review found the split step (`task-execution/SKILL.md`) appends the children but never adds them to the
milestone's `Cards:` line, so plan-overlap and `--tracks` never see them and the next index edit FAILs
`milestone-orphan`. That step is outside P04b's files, so the teeth went here: when every milestone has a `Cards:` line
(index-lint's orphan rule, so one missing line draws no flood), a split child on none is a `split-orphan:`, which run.md
step 4 already sends back as an index error to fix. A child on another milestone's line is seen by plan-overlap and passes:
requiring the parent's milestone flagged index-grammar.test.sh's fixture, whose split child 100 sits in milestone B.
The index is read for milestone headings with plan-overlap.sh's case pattern `'##'*[Mm]ilestone\ *`, not index-lint's
narrower one (PR #357's structural review): the message speaks for plan-overlap, so a child under `## Wave milestone B`
is seen. The status words and the milestone parse are a second and third copy (word() also lives in coverage-close and
index-lint; milestone headings in plan-overlap and index-lint): one classifier in card-status.sh is outside this PR.

The coordinator's review of #357 found the first cut of `references/algorithm.md` writing a green track's cards `done` and its
`Status: merged` at the wave's end, before § Merge, which can still park it (an undeclared overlap, a conflict): those cards
would read done for code the run branch never got, and coverage-close would count them. Both are written only at § Merge
step 3 now, and a parked track's cards carry the worker's own reason (needs-user, misspec), `evidence` only for a conflict,
an overlap or a timeout, so the close's group-by-reason report files them right. Recorded: no script reads that prose.


### 2026-12-09 — the words come from card-status.sh (0.68.12)

As coverage-close.sh: `--list --words` and `--statuses` replace #357's own `word()` and the sed scrape, and the
`skipped` and `parked` tests read the word column instead of a prefix of the cell. Every verdict message is unchanged; the
exit-3 message for a card-status.sh with no vocabulary changed as coverage-close's did. Round 2 on #362: the park reasons
come from `card-status.sh --reasons` too, where park-check had its own copy of REASONS (an unchecked list deciding
`unclassified:`); a card-status.sh printing none exits 3. Case: a copy whose REASONS is `evidence` alone reads a `guard`
park as unclassified, red before.

### 2026-12-10 — the shared milestone heading (0.68.15, backlog P04c, L357-F2)

The heading test and id are `milestone_id()` from `templates/blocks/milestone-heading.md`, the third copy #357 left. No verdict changed; two cases pin what was untested (a lowercase heading with no title is a milestone, `### Milestone` with no id is none).

## plugins/task-runner/hooks/board.ts

Added 2026-12-20 (task-runner 0.71.0). The first board (0.44.0 to 0.58.0, `git show 6a9ab99d^:plugins/task-runner/hooks/board.ts`)
went because Code Mode (CLI 2.1.323+) refused to start beside a mod that hooks tool calls. Changelog 2.1.327: "Changed Code
Mode to no longer refuse to start when an installed mod hooks tool calls". The feature hunt of 2026-12-20 found the board
proposed by five of eight readers on their own; `rationale/mods-review-2026-10-25.md` had kept it before Code Mode removed it.

- **A timer, not `tool.call`.** Cards change inside turns that last hours, so a turn-end refresh alone is stale. A tick with the
  pane closed reads `active-run.json` and nothing else; with it open, it stats each file too and re-reads only when one moved.
  The text is compared, not the mtime: `register-run.sh` puts the old mtime back when a new session takes a run over.
- **The scripts decide.** `run-state.sh` says whether a run is live and `card-status.sh --list --words` what a status is. The first
  board parsed both itself and needed an agreement harness. The module reads the index only for titles and dependencies.
- **Left out:** the status line (the host prefixes it with a warning mark), the per-card review and check columns (all 13 runs
  measured on 2026-12-18 used `Verify: range`, so they were empty), the suite receipt and the pin option.
- **Counted:** `board.opened` and `board.pressed` in the plugin's store, printed by `scripts/mod-outcomes.sh`, since the first
  board had no counter and nothing could say whether it was used.

Seen live on 2.1.353 in a 170-column terminal with a placeholder key: the pane drew a seeded program and card set, followed a
card set to done with no key pressed, and filled the prompt from a waiting row. Not seen: Code Mode (it needs a real login).

## plugins/task-runner/scripts/card-status.sh

Added 2026-11-16 (task-runner 0.59.0), replacing the `card_status` tool that `hooks/status.ts` registered from 0.53.0.
Claude Code's experimental Code Mode (CLI 2.1.323+, `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`,
https://code.claude.com/docs/en/code-mode) refuses to start with an installed mod that checks tool calls, and the tool was
a `tool.call` hook. The user decided on 2026-11-16 to keep its rules as a script instead (the plan:
`.cc-artifacts/plugin-usage-review/AGREED.md` § P8 in the session that made it, gitignored). The tool had been called about
100 times across two runs, so the rules were in use.

The port keeps `hooks/status-core.ts` `applyStatus` as it stood at 0.58.0: the status vocabulary, the first table whose
header names a card (or `#`) and a status column, a numeric id matched without leading zeros, the five park reasons, a
detail for every reason but `split`, split children that exist and are not the card, a split parent left parked until its
children are done, a detail with no `|` or line break, and a rewrite of that one cell only. Its harness ports every case of
`tests/status.test.ts` that does not need the host. What changed:

- **No subagent refusal.** The tool refused a call carrying an `agentId`; a script cannot see its caller. The run command
  says only the orchestrator writes the index, which is now recorded, not a gate.
- **No listing.** The tool existed only while a run with an index was registered; the script always exists and takes the
  index path, so a stale run no longer matters.
- **A second `in_progress` is noted, not refused.** The P8 plan listed "exactly one in_progress" among the rules to port.
  `applyStatus` never enforced it, and task-execution lets a parallel group with disjoint files run delegated, so several
  cards can be in progress at once. The script writes the cell and prints a note on stderr naming the other card.
- **Byte-exact.** awk rebuilds the edited line with the same `|` joins `applyStatus` used, and keeps an index with no
  final newline without one.

### 2026-12-07 — `--list`, the one card-table parser (0.68.0)

From work package WP8 of the gitignored 12-06 plugin review (`.cc-artifacts/plugin-review-2026-12-06/SYNTHESIS.md`, items F21 and TR §7.3 "Index grammar"). `announce.sh`, `scope.sh` and `spawn-cap.sh` each matched
`| NN |` lines with their own regex — two digits, any line, the last cell as the status — while this script found the
card and status columns by header. The review's design (task-runner's half, agreed in both reviews): the hooks call
this script's parser instead. `--list` prints `<id>` TAB `<status cell>` per row of the same first table the write
path edits, and nothing else; the cell is everything after the first tab, so a tab inside it survives. No card table
is exit 1, a table with no rows prints nothing. coverage-close and park-check read through it too, which moves them
from "every card table" to the first: taskmaster's `index-lint.sh` FAILs a second card table, so the two only
differed on an index the grammar refuses. Each reader keeps its own reading of the words (announce's `in progress`,
coverage-close's `complete`/`merged`/`✅` as done): what a word counts as was the user's call for `skipped`, settled below.

### 2026-12-07 — `skipped` is closed but not delivered; the range procedure is task-runner's (0.68.0)

The user's picks for WP8, relayed 2026-12-07: M1 (a) and D3 (a). A `skipped` card is one deliberately not built: announce
and scope already counted it closed and keep doing so, coverage-close already counted it not done and keeps its criteria
`missing:` (so `Not delivered:`), park-check now prints `skipped: card <id> — <cell>` without changing its exit, and
task-execution allows it where it said "none silently skipped", with the report naming each on its own line, `Skipped: <id> — <why>` (round 3; round 2 also accepted a `Skipped:` block, since dropped).
`gate-pass.json` gains an optional `cards_skipped` (candor 0.18.0 counts it closed). The range-verification procedure moved
from overseer's `range-verify.md` into `skills/task-execution/references/range-verification.md`: run.md step 1 and the
skill's paragraph pointed at each other and at overseer's page, which said it was the procedure.

### 2026-12-07 — CRLF, and a skip says why (round 2 on #341, 0.68.0)

The coordinator's probe at 1b31424e: a CRLF index whose header has no closing pipe passed index-lint and was refused here ("no card table"), because the trim strips space, tab, backtick and `*` and the header cell read `status\r`; every reader through `--list` then counted nothing. The CR is now stripped first, and a write puts it back on the row it rewrites. `--to skipped` needs `--detail` (the user's pick on the review's skip-remedy medium): a skip with no reason left the report nothing to name. Cases: taskmaster's `index-grammar.test.sh` CRLF block, `card-status.test.sh` "a skip with no detail is refused".


### 2026-12-09 — one status-word classifier; an atomic write (0.68.12)

From #357's report (Q5) and WP3 F20 (backlog P01). **The classifier.** Five task-runner readers tested a status cell five ways (candor gate.sh's idx_cards, a sixth copy, reads `skipped` by its own rule; backlog P06 aligns it): this
script's `first_word` (any `[a-z_]` run, so `done-later` read done at the split-parent check and `in_progress-ish`
drew the second-in_progress note), announce.sh and scope.sh by prefix (`doneish` and `parked-later` read closed), and
coverage-close.sh and park-check.sh by #357's whole-word `word()` over a vocabulary they sed-scraped from this file. The one
classifier is now `word()` in this script's table reader, the rule taskmaster's index-lint.sh applies: a STATUSES word,
whole, followed by nothing, a space, `(` or `:`, read as bytes. `--list --words` prints it between the id and the cell
(`-` for none) and `--statuses` prints the vocabulary and takes no other argument (the review round: it had exited from the argument loop,
so `--card 1 --to done --statuses` wrote nothing and exited 0). Of the two forms the brief offered, the word column: a vocabulary
alone leaves each reader its own copy of the rule. It sits behind `--words` because taskmaster's `index-grammar.test.sh`
pins the two columns `--list` prints. Changed behaviour: `in progress` and `in-progress`, which announce.sh accepted,
are outside the vocabulary there too, as the lint FAILs them. Cases red on 0.68.11: `--list --words`, `--statuses`, the
`done-later` child, the `in_progress-ish` note; `--words` without `--list` is a guard (0.68.11 refused the unknown flag
with exit 2 already).

Round 2 on #362 (the coordinator's picks): `--closed` prints the words that close a card (`done parked skipped`) and
`--reasons` the park reasons, so announce.sh, scope.sh, drift.sh (through templates/blocks/run-live.md) and park-check.sh
read them here instead of writing them out; each vocabulary flag goes alone (two at once, or one beside a write, exit 2). The
"nothing left after a refusal" case could not fail, since a refusal comes before the temp file; it is now a rename that
fails (an `mv` on PATH exiting 1) after the temp file exists, which must leave the index and no temp file.

**The write.** The cell went in by `cat tmp > index`, so a reader (announce, scope, another card-status) could read a
truncated index mid-write. The new text now goes into a temp file beside the real file, copied first with `cp -p` so it
has the index's mode, then is renamed over it. A symlinked index is resolved link by link (at most 40) and written at its
target, so the link stays a link and the temp file needs only the target's directory: on 0.68.11 a link in a directory the
run cannot write failed (exit 2). Cases red on 0.68.11: a new inode after the write, the read-only link directory; guards
that pass on both: the mode kept, no temp file left after a write or a refusal. Residual: another hard link keeps the old
bytes, and two writers at once still race, the last rename winning (the run's rule makes the orchestrator the one writer).

## plugins/task-runner/scripts/plan-overlap.sh

Added 2026-11-11. `parallel-planning` steps 1-2 (topo-sort into levels, group a level's cards by disjoint file
sets) were prose the model worked out from the cards on every plan; `card-set-lint.sh` checks that a card using a
path depends on the card creating it, and nothing checked that two cards with no dependency between them write
different paths. The prompt for it was outside the repo: one project's count of 124 failed multi-agent runs, 82 of
them merge conflicts where both sides wrote correct code (github.com/0ozcharles/agent-coordination, a single
unreviewed source, read 2026-11-11 as a search summary and not re-derived here). No run of this marketplace was
measured failing that way, so the script is a calculator and a refusal, not a fix for a counted incident.
First run on three card sets under `taskmaster-docs/tasks/`: `2026-10-06-ship-claude-code-mods` (30 cards, 13
levels) printed one overlap, cards 11 and 27 both writing `plugins/secret-scanning/CHANGELOG.md`; the other two
printed none. Only `mode="edit|create|new"` files count, so the `<must-not>` file every card repeats is not a
write. Without `--group` the exit is 0 with overlaps printed, because a shared file inside a level is a normal
plan input (those cards run serially), not a defect in the card set. Not caught: a write the card does not list,
a glob or variable path, lock and generated files, a legacy card's free-text `Files` line, and what worktrees
share outside git (ports, a local database, caches). Milestone-level `Files:` sets for `--tracks`
(`track-orchestration/references/eligibility.md`, with its shared-file list) are still compared by the model.

### 2026-11-11 — `--index`, milestones

`track-orchestration/references/eligibility.md` (normalize, intersect, shared-file list, dependency roll-up) was
applied by the model. `--index` applies it: one `milestone <id>: eligible | serial — <why>` line each, then
`after:` lines. Run on `2026-10-06-ship-claude-code-mods`: M1 eligible, the other five serial (two on a shared
file, three overlapping on `plugins/task-runner/hooks/hooks.json`). The first version read a `Files:` line with
`read` over output that had no final newline and dropped the last path, which printed M1 as having no files; the
harness case "the last path on a Files line is read" is that bug. Not applied: an absolute path prefix is not
made repo-relative. Exit is 0 with verdicts printed; the caller decides what to do with one eligible milestone.

### 2026-11-22 — asset and MCP cards

The agent tool-fit review of 2026-11-22 found that a track worker runs every card of its milestone inline, an
`asset` card included, while task-runner workers hold no MCP tools (`task-execution/references/routing.md` step 2
runs an MCP card inline in the main thread for that reason). `--index` now prints `serial — card <id> is tagged
asset` or `names mcp__<tool>` for a milestone holding such a card, read from `<agent>` (`**Agent:**` on a legacy
card) and the first `mcp__` name in the card text. The tag does not tell a CLI tool from an MCP server, so every
`asset` card counts. Not caught: an MCP card with another tag and no `mcp__` name, and a card missing from its
milestone's `Cards:` line.

### 2026-12-06 — a wrapped `<depends-on>` (0.67.1)

Post-merge code review of PR #330 (pre-existing, refuted from high, `plan-overlap.sh:39`), fix picked by the user as
"3a". The planner read `<depends-on>` with a line-by-line grep, so `<depends-on>\n  01\n</depends-on>` read as no
dependency and printed "level 0: 01 02", the consumer beside its producer. taskmaster 0.66.1 (PR #330) made
card-set-lint accept that form, which removed the `interface-unordered` FAIL that used to stop such a card set before
planning. The card is joined with `tr '\n' ' '` before the grep, as `card-set-lint.sh:39` does. Harness:
`plan-overlap.test.sh`, the level and the `--group` refusal for a wrapped list (both failed on 0.67.0).

### 2026-12-08 — which `<depends-on>`, a CRLF index, Latin-1 (0.68.7)

The 12-08 backlog's L-336b and L341r2-9, with taskmaster 0.68.7's card-set-lint. The joined file's `grep -o` read every `<depends-on>` element, so a prose example, a `<must-not>` child or a second element added a dependency and could make a cycle (exit 3). The planner now reads the first element that opens a line outside `<must-not>` and a code fence, the same awk card-set-lint.sh carries. `--index` drops a trailing CR from each line: a `Files:` path already lost it to the trailing-whitespace sed (the row's "paths ending in CR" did not reproduce), but a milestone heading with no title kept it in its id ("milestone A\r: …"). `LC_ALL=C`: in a UTF-8 locale GNU grep dropped a `<file>` match holding a Latin-1 byte, so two cards writing one path read as `no-files`. Seven cases red on 0.68.6 (prose, `<must-not>`, a `~~~` fence, a second element, the CRLF id twice, Latin-1); a self-closing `<must-not/>` before the card's own element is read through (the first draft of this change hid it: PR #354's review, high CONFIRMED). Mutants for the CR strip and the locale each turned one red. Residual (header): a `<depends-on>` example that opens a line before the card's own outside `<must-not>` and a fence; a numbered notes file is still read as a card (card-set-lint no longer does).

### 2026-12-10 — which file is a card, shared readers (0.68.15, backlog P04c; L354-Q7, L354-Q4, L357-F2)

Any `[0-9]*.md` but `00-INDEX.md` was a card, so `03-notes.md` drew `no-files` and joined a level, and a `00-OVERVIEW.md` quoting `<card id="00">` became card 00. It asks `cc_card_file` now, as taskmaster's lints do, with `--index`'s file as the index when given. A file holding no `<card>` or `**Verify:**` line that no index names is dropped without a word (Misses); `--group` naming one still exits 3. The `Cards:` arm of the test came from this harness: a legacy asset card known only by its milestone's `Cards: 07` made that milestone serial, and dropping it would have called the milestone eligible for a worker with no MCP tools. `first_depends` and the heading case pattern are the blocks' `cc_card_depends` and `milestone_id()`, behaviour unchanged.

## plugins/task-runner/scripts/reduction-record.sh

### Header: THE POINT, the three traces, standing

```text
THE POINT. Every one of these is legitimate sometimes. None of them is legitimate
silently: the failure this exists to prevent is the one that already happened —
reviewers dropped on 7 of 8 cards to save context, reported as "all 8 done", found
only because the user asked afterwards.

So a reduction leaves three traces: this record (which candor's Stop gate counts and
whose existence makes the closing report's disclosure mandatory), the reason echoed
to stderr at the moment of the decision so it lands in the transcript where it
happened, and — in an interactive session — a permission prompt from
hooks/rv-consent.sh before the record exists at all.

The reviewer pass has its own recorder (review-skip.sh) because it is counted per
card against cards_done; this one covers the reductions that are not per-card.

Standing: recorded. The reason is model-authored and nothing here can check it. What
is mechanical is that the reduction cannot be invisible.
```

### ROOT_DIR

```text
Anchored at the repo ROOT, not the shell's cwd: a `cd sub && ...` invocation wrote the
record where the completion gate never looks, so the count came up short and blocked
the run.
```

### The evidence check

```text
Checked before anything is written: a record naming evidence that is not there reads
as proof to whoever opens it later. Relative paths resolve against the shell's cwd,
like any argument; both sides are compared physically (pwd -P), so /tmp vs
/private/tmp on macOS cannot fail a path that is inside the repo.
```

### The state root's .gitignore

```text
The run's state root ignores itself (see hooks/scope.sh); only when this record
lands under the default .claude/task-runner/, never under a --record-dir override.
```

### esc

```text
Strips control characters as well as escaping: a newline in --reason wrote a record
that is not valid JSON, which nothing reads back today but breaks the first tool that does.
```

## plugins/task-runner/scripts/phase.sh

2026-12-30: the search for a separate taskmaster plugin and the fallback writer went, and the script runs `../../taskmaster/scripts/phase-sentinel.sh` alone: ccm-work ships that writer beside it, so no later step could run. What follows is what stood before; why: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.

Written 2026-12-08 when the script shipped (backlog P03, WP7), not moved from code. Standing: `gate` for the copy (`pc_shared_blocks` holds its `cc_phase_writer` block to `templates/blocks/phase-writer.md`, and task-runner's `scripts/__tests__/phase.test.sh` holds the whole file equal to task-runner's copy but for its pointer line).

- **What it is.** The same script in task-runner, git-workflow and code-architecture: the state-root, phase-file and phase-writer blocks, then one line calling `cc_phase_run` with this plugin's root and every argument unchanged. Without taskmaster (or with one before 0.56.0) the block's fallback writes or clears the same file the commands used to write by hand (round 2, 2026-12-09). No taskmaster for the project: it runs nothing, prints nothing and exits 0, for a write and a clear alike. Why the resolver is a block and what it decides: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.
- **Why a script per plugin.** Plugins install alone and cannot source each other, and a command body cannot carry a function a gate reads, so each plugin that writes a sentinel through taskmaster ships this copy.
- **Callers.** `scripts/register-run.sh` (the `build` write) and `commands/run.md` (the clear at the run's close, which deleted the file by hand before).
- **Proof.** `scripts/__tests__/phase.test.sh`: the resolver's cases (scopes, two marketplaces, version names, stale installPaths, the CLI and the file, `CLAUDE_CONFIG_DIR`, not installed, `set -euo pipefail`), the copies' equality, the drift gate, and the run.md clear.

## plugins/task-runner/scripts/run-state.sh

Written 2026-12-10 when the script shipped (task-runner 0.68.18, backlog P07, rows WP12 and F50), not moved from code. Standing: `gate` for what it prints (`run-state.test.sh`), `recorded` for a caller this repository does not ship.

- **Why.** Eight places outside task-runner read its private state (`.cc-artifacts/plugin-review-2026-12-06/task-runner.md` § 7.2). Two read only `scope.json`, so a run whose cards were delegated, which writes `scope-<id>.json`, reported no lock after a compaction. None could tell a live run from an abandoned, foreign or finished one.
- **`live` is `cc_run_live`, never a second definition.** The block says only yes or no. Past a no, the same function is asked again with tests lifted by its own arguments (no session, `/dev/null` for card-status.sh) and, for the branch, a `git` function in a subshell that names none. The word is the first test to fail in the block's order: idle, other-session, other-branch, closed-cards.
- **`status` alone.** WP12 also proposed `owed`. candor's clause 4 must work with no task-runner installed, so its own reading stays, and an `owed` beside it would be a second copy of those rules (the user's narrowing, 2026-12-10).
- **`scope=` lines for a live run only:** scope.sh stands down on any other, so no lock is in force.
- **A malformed active-run.json reads live,** because scope.sh, whose answer this is, takes it so.
- **What it misses:** a run registered without a session id.
- **`--closed` is opt-in (0.69.2, backlog L383-Q2).** `/git-workflow:finish` runs drift-review after the close, when only `closed-run.json` holds the start_sha (until candor's Stop gate retires it at the closing turn's end, or a later registration deletes it). Printing `run=closed` unasked would have been simpler, but skill-router's `compact-capsule.sh` and `compact.ts` take any word but `none` for an open run (measured: with the flag on by default, the capsule case of `run-state.test.sh` goes red), and a copy already installed beside a newer task-runner cannot be corrected by a release of this one. A registered run always wins over the closed file. The branch is printed, not compared: drift-review already compares it.

## plugins/task-runner/scripts/register-run.sh

### Header

```text
register-run.sh — register a task-runner run; the one writer of
.claude/task-runner/active-run.json.
```

### Header: WHY A SCRIPT, WHAT IT DOES

```text
WHY A SCRIPT. Registration was prose in /task-runner:run step 1 only. A handoff that
invoked the task-execution skill directly skipped it: no active-run.json, so the review
observer recorded 0 of 22 reviews, candor's completion clause never armed, and the run
closed over a red behavioral-gate verdict. /task-runner:run step 1, the task-execution
skill's step 1 and /task-runner:plan's "Run now" all call this now;
scripts/__tests__/register-run.test.sh pins the three call sites.

WHAT IT DOES:
  1. RESUME. An index run's active-run.json on this branch with the same slug and index is
     kept untouched: its mtime is the cutoff every completion-gate record is counted from, so
     re-registering a run already under way would discard the records of its done cards.
     --fresh registers anew anyway. An inline run (no --index) always registers anew: its
     slug is only a name, `run` when none is given, and a match would adopt an abandoned
     run's records.
  2. FRESH. Deletes gate-pass.json, bg/bg-<HEAD>.json and closed-run.json (candor's gate
     trusts the first two when they name HEAD, whatever their age), creates rv/ rt/ bg/
     nc/ reductions/ (each arms one completion-gate check by existing) and a .gitignore of
     `*`, then writes {"slug","base","branch","start_sha"[,"index_path"]}. base is the
     merge-base with the default branch; start_sha is HEAD now, the range a stacked branch
     actually adds, which the run-close range review reads.
  3. Writes the arc phase sentinel `build` with taskmaster's phase-sentinel.sh (the
     source-checkout sibling, else the newest installed copy), else by hand.
  4. Seeds env-notes.md when absent, kept across runs: the environment facts every worker
     reads first (the discipline preamble names it). Dispatches each re-pasted a ~1.5k-char
     environment block, and four that lacked "never read .env" grepped it (2026-10-13 retro).
```

### Header: misses

```text
Misses: whether the model runs the line it reads (agent-graded); a sentinel written by
hand, which carries no start_sha and so does not arm the range-review check.
```

### The branch read with symbolic-ref

```text
symbolic-ref, not --abbrev-ref: a tag with the branch's name made that print `heads/<branch>`.
Exit 1 is a detached head; any other failure records no branch, which every reader takes as a match.
```

### Which phase-sentinel.sh runs (2026-10-31)

2026-12-30: no search is left; `phase.sh` runs the writer ccm-work ships beside it (`rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md).

An installed plugin sits at `<cache>/<marketplace>/<plugin>/<version>/`, so the dev-tree sibling
`$here/../../taskmaster` never exists there and the cache-wide `find | sort -V | tail -1` was the
path always taken. `sort -V` over full paths orders by marketplace name first: with a
`zz-other/taskmaster/9.9.9` beside `cc-plugins-marketplace/taskmaster/0.50.10` it ran the other
marketplace's copy (red in `register-run.test.sh` § 3f on the 0.49.9 script). The order now: the
dev-tree sibling; the `installPath` of the enabled `taskmaster@…` row in `claude plugin list --json`
for this project or user scope (overseer's `scripts/skill-path.sh` filter, copied); the newest
version directory in the script's own marketplace, `sort -V` on that name alone; then the old
cache-wide find, with a stderr line that it may not be the loaded copy. The CLI filter was run
against the real `claude plugin list --json` once, from this repository: it returned this project's
`local`-scope row and skipped another worktree's older one.

### 2026-11-12 (0.55.1): the sentinel is the registering session's

`build` goes to `.claude/cc-phase/<session>.json` through taskmaster's writer (0.56.0), which
now refuses a write without `--session`. With no `--session`, register-run writes no
sentinel and says so on stderr instead of one every session reads; the writer's refusal is
caught so `set -e` cannot fail a registration over the phase. The no-taskmaster fallback
writes the same per-session path, its key computed inline (templates/blocks/phase-file.md's
rule; kept as one line rather than a pasted block, since a sibling S5 change edits this
script). A resume writes the new session its own sentinel and leaves the first session's.
Code review the same day: the writer register-run resolves can be a taskmaster before
0.56.0, which takes `--session`, writes the repo-wide file and exits 0. Success is now read
from the per-session file (removed first, then checked), and the fallback write runs when it
is missing: tmp + rename, the directory's `.gitignore`, and a failure that warns instead of
failing the registration under `set -e`. Harness: "a writer that exits 0 without the
per-session file", red on the first cut.

### The run's owner (0.56.0, 2026-11-12)

The run file was repo-wide and named no session, so candor's clause 4 held every session in
the repo: a second session was sent back once per HEAD by a run it never registered, told
the run file might be left over and to delete it, and its clean stop could retire the first
session's `closed-run.json` (S5 audit, Track 7). The owner's decision: record the
registering session and hold only it.

- **Source.** `CLAUDE_CODE_SESSION_ID`, which the host exports to Bash and which equals the
  Stop payload's `session_id` (checked on CLI 2.1.321; evidence in
  `rationale/derivations/plugin-candor.md` § Run ownership). Not `--session`: the commands pass
  `${CLAUDE_SESSION_ID}` since 0.55.1, but a route may type it or omit it, and a wrong value would
  name an owner no stop matches, which turns the gate off with nothing saying so. An unset or malformed value (outside
  `[A-Za-z0-9._-]`, or over 128 chars) writes no owner, which holds every session, as before.
- **Resume.** A resume whose recorded owner differs moves `session_id` to the caller, or
  drops it when the caller has no id. The rewrite goes through a per-process temp file
  (`active-run.json.tmp.<pid>`, so a concurrent fresh registration's `.tmp` cannot be moved
  away under it) stamped with `touch -c -r` before the `mv`, because the file's mtime is where candor's record counts,
  `board.ts`, `run-cost.sh` and `scope.sh` start; a plain rewrite would have discarded every
  done card's records. The owner's own resume still leaves the file untouched. Residual, no
  lock: a fresh registration that lands between the resume's `jq` read and its `mv` is
  overwritten by the resumed run, stamped with the fresh file's mtime. It needs two
  registrations in the same repo within milliseconds (code review, 2026-11-12; traced, not run).
- **Phase sentinel.** Untouched by this change: it is keyed on `--session` (0.55.1, above).

Harness: `register-run.test.sh` § 5, six cases. Two fail on 0.55.0 (the fresh owner and the
re-claim); the owner's untouched resume, the no-id drop, the malformed id and the no-id fresh
shape are neighbours and pass on both.

### 2026-12-08 (backlog P03): one writer, its own temp file

Round 2 (2026-12-09) corrects the H07 bullet below: with no taskmaster, or a writer that leaves no per-session file, the phase-writer block's fallback in `scripts/phase.sh` writes the same file register-run wrote by hand (silent in the first case, a stderr line in the second), because approaches, debugging, api-design, design-kit and skill-router read it to stand their reminders down; the first cut wrote none (the coordinator's brief said so in error). register-run now passes `--cwd "$PWD"`, so an install recorded from the shell's subdirectory matches. Harness: the two H07 cases flipped to assert the fallback's file.

- **H07.** The build sentinel was written by hand when the resolved writer left no per-session file (a taskmaster before 0.56.0) or when none was found, and the file and its `.claude/cc-phase/` twin were deleted first to tell the two apart, while `phase-sentinel.sh` said it was the one writer. Now register-run calls `scripts/phase.sh write build` and nothing else touches the sentinel: no taskmaster for the project means no sentinel and nothing on stderr, an older writer means whatever that writer does, and a legacy twin stays until the writer's clear removes it (the writer never touches the legacy path on a write, by design). The resolution chain moved into `templates/blocks/phase-writer.md` with the old order kept, the registry file read added when there is no CLI, and "not installed" made silent. Harness: "a writer that exits 0 without the per-session file: register-run writes none itself, silently" and "taskmaster not installed", both red on the 0.68.6 script.
- **F20.** A fresh registration wrote `$SENT.tmp`, one name for every caller: two registrations at once truncated each other's temp file, and the second `mv` found nothing and exited 5 ("cannot write"); a file or link already at that name was written through. Both writes, the fresh one and a resume's re-claim (which used `$SENT.tmp.$$`), now take `mktemp "$TR/.active-run.XXXXXX"`, beside the target so the rename stays atomic. The code review the same day: the temp file takes the mode a redirect gives (0666 less the umask), not mktemp's 0600, and an EXIT trap (HUP, INT and TERM turned into exits) removes it when a registration ends between the temp file and the rename. Harness: "active-run.json is written with the umask's mode" and "a registration ended by TERM before its rename" (an `mv` shim sends the script TERM), both red on the first cut. Harness: "a file already at active-run.json.tmp is neither written through nor renamed into place" (red on 0.68.6: the link's target got the JSON) and "twelve registrations at once" (red on 0.68.6 in the run that checked it, one exit 5; a race, so not red every run).

### closer (0.68.13)

active-run.json gains `"closer":"close-run.sh"`: this task-runner ships the script, so candor 0.18.4 asks for the script's
`closed_by` on this run. candor and task-runner update apart, and a run without the mark (an older task-runner, or one
registered before the upgrade; a resume adds nothing) is held to candor 0.18.3's rules. candor's and the smoke's 0.18.3
harnesses, whose run files carry no mark, pass unchanged against 0.18.4's hook.

### The no-gate line (0.68.17, 2026-12-10)

Backlog P22 / WP14: task-runner's description says a run is held at Stop by candor "when candor is installed", but nothing told
the user of a project without it. The coordinator's pick: one stderr line, no exit code changed, and silence when it cannot be
told, since a wrong "no gate" is worse than none; a folder outside git still stops with exit 5, its message naming the fix.

- **Why the CLI first.** Measured on CLI 2.1.341 with a scratch `CLAUDE_CONFIG_DIR`: `claude plugin list --json`'s `enabled` is the
  effective value for the directory it runs in, local over project over user. `settings.json` counts only where the session
  started: run in a subdirectory, the toplevel's is ignored and the subdirectory's own read. `settings.local.json` counts there, at
  the toplevel and, in a linked worktree, in the main checkout. The settings fallback reads the same files. A plugin enabled in settings and not installed is not in its list; the settings files alone cannot say that. A whole registration with the call took 0.7 s.
- **What counts as "not enabled".** The list also holds other projects' installs, `enabled:false` unless this directory enables
  that id, so a disabled candor row with a `projectPath` proves nothing alone. The rule is a disabled candor row without one, or
  no enabled candor in a source that names task-runner itself as on. A source that does not show this task-runner as on does not
  describe how this session loaded its plugins (`--plugin-dir`), so it stays silent.
- **Where the session started.** The host does not export it to Bash (no `CLAUDE_PROJECT_DIR` there), and the review of PR #377 found
  the first cut reading the git toplevel alone: a session started in `repo/app`, candor enabled only there, was told "not enabled"
  while candor held its run. Now the shell's directory must agree before the line prints, and a disabled candor install recorded
  above or below the toplevel (Claude's own `.claude/worktrees/` apart) is silence. The cost is a missing line in those layouts.
- **The `/config` option is read for the enabled candor id only**, since the host saves options per plugin id; an option left under
  `candor@inline` by a `--plugin-dir` test read as this session's in the first cut.
- **candor beside this plugin** in a source checkout counts as enabled, as cc_phase_writer takes a taskmaster there.
- **No timeout tool and no perl: no CLI call.** cc_phase_writer calls the CLI bare there; this line is not worth a hang.
- **On a resume** only when the recorded owner changes: that session has not seen the line. An owner's own resume is silent.
- **Residual.** The header's Misses. `TASK_RUNNER_STOP_GATE=off` typed before the command alone reads as the session's. With a hung
  CLI a registration can wait 30 s: 10 for the phase writer, 10 here, 10 more when the shell is not at the toplevel. The line goes to
  stderr; no command tells the model to repeat it to the user.

### 2026-12-20 — a run leaves the default branch (0.70.0)

Found while fact-checking `practice.md`'s workflow chains (PR #415): `/taskmaster:task` → `/task-runner:run` → `/git-workflow:finish`, started on main, committed every card to main, and finish then halted ("HEAD is the default branch … do not offer it a destination"). Only `--tracks` established a run branch. Read from the code, not from a live run.

The owner chose creating the branch and saying so over asking once or only warning. It sits in this script and not in run-start.md's prose because every route (the command, the skill's step 1, `/task-runner:plan`'s "Run now") already calls it, and prose registration was the gap V-19 measured. The default branch is resolved in `branch-completion`'s order, so the two agree on which branch is PR-only.

Choices: a run already registered on the default branch resumes there, since its commits are there. The check reads the branch HEAD is on afterwards, not git's exit status, which a post-checkout hook sets. `git switch` and not `git checkout -b`, which drops MERGE_HEAD of a merge waiting for its commit. A repository with no remote is left alone: the owner's pick named the PR route as the reason for a branch, and finish can neither open a PR there nor merge onto the default branch.

**Two versions were dropped before this one shipped.** Starting again from main leaves finished cards' code on another branch while the index calls them done, so the first version refused a same-named branch with commits HEAD lacked; the built-in review reproduced seven faults in it. The second guessed more: the branch in the run file, remote branches, gone-branches.sh's squash probe. A second look reproduced four more serious ones (advice leading to a stale local branch, a local branch at HEAD hiding unmerged remote commits, a rebase merge read as unmerged, a dangling origin/HEAD). Whether an earlier branch was merged cannot be read off git reliably, so the owner chose to drop the guess: the index itself says whether cards are finished, and then a reader is asked; with none finished there is nothing to lose, and a taken name just moves to the next number.

Residual: a card committed but never marked in the index is not seen; `--from-here` is taken at its word; the case-insensitive name check was reproduced with a shim, not on a Mac; a second session registering in the same checkout moves it under the first, as any branch switch would. `branch-completion` trusted a dangling origin/HEAD until git-workflow 0.19.3, and this script's own `base` until 0.70.1 (`plugin-git-workflow.md` § plugins/git-workflow/skills/branch-completion/SKILL.md).

## plugins/task-runner/scripts/negative-control.sh

### Header

```text
negative-control.sh - B3(b) isolated red-before-green control.

Proves a Verify command CAN fail (goes RED by an ASSERTION failure) against a
targeted disabling of the feature, in an ISOLATED COPY so the live working tree
is never mutated. A red caused by a build / collection / import error is NOT a
valid control (the check never reached an assertion) and is rejected.
```

### classify_red

```text
classify_red: read a run's combined stdout+stderr on stdin; print one of
  collection | build | assertion | unknown
Precedence is ASSERTION-MARKER-FIRST so a genuine assertion failure whose
*message* merely contains a build/collection word (e.g. a test asserting on
the string "SyntaxError") is NOT swallowed by the build/collection substring
match:
  1. HARD assertion markers that never appear in a pure build/collection run
     (AssertionError, ERR_ASSERTION, go `--- FAIL:`, pytest `^E +assert`, TAP
     `not ok`, jest expect()/Expected:/Received:) -> assertion.
  2. else collection/import substrings -> collection.
  3. else build/compile/syntax substrings -> build.
  4. else generic per-test fail glyphs (✖ / ✗) that runners such as
     `node --test` ALSO print for build failures -> only here, with no
     build/collection signature present, do they mean assertion.
  5. else unknown (still a valid discriminating red - see the caller).
Signatures verified against real output of `node --test` and `pytest`.
```

### classify_red: here-strings, not a pipe (0.66.0)

2026-12-06, design review 12-06 row F11: each tier read `printf '%s\n' "$blob" | grep -Eq` under `set -o pipefail`.
`grep -q` exits on its first match; once the blob outgrows the pipe buffer (64 KiB) printf takes SIGPIPE, the
pipeline exits 141, and the `if` reads no match. A build red that printed its error early and then 200 KB of output fell
through every tier to `unknown`, which the caller counts as discriminating. Here-strings (`grep -Eq … <<<"$blob"`)
have no writer to kill (but a temp file to write: § No here-strings, 0.68.11). Harness: `negative-control.test.sh`, two classify cases and one full run; all three failed on 0.65.0.
The same pipe shape remains in behavioral-gate.sh's output parsers (not changed here).

### classify_red: tier 1, hard assertion markers

```text
1) HARD assertion markers FIRST: these strings never appear in a pure
   build/collection error, so matching them here cannot misfile a build red.
   `not ok ` is deliberately NOT here — see tier 4. TAP prints it for ANY
   failing subtest, a load/build failure included, so it is a generic fail
   glyph and not a hard assertion marker.
```

### classify_red: tier 2, collection

```text
2) collection / import errors (pytest ERROR collecting, python ImportError,
   node MODULE_NOT_FOUND / Cannot find module, go missing package)
```

### classify_red: tier 3, build

```text
3) build / compile / syntax errors
```

### classify_red: tier 4, generic fail glyphs

```text
4) generic per-test fail glyphs, meaningful ONLY once build/collection are
   ruled out. `node --test` prints ✖ for build failures too, and under its TAP
   reporter (the non-TTY default on older Node) the same failure prints
   `not ok 1 - <file>` — which is why the reporter node happens to pick must
   not change the verdict. Both live here, after the build/collection checks,
   never before them.
```

### Per-card record support

```text
Per-card record support: when --record-dir + --card are given, a PASS (exit 0)
writes nc-pass-<card>.json mechanically — a record authored by this tool, not
the model. --skip records a documented non-run (manual/visual card) as
nc-skip-<card>.json; the reason is model-authored, but at least it is an
auditable artifact the completion gate can count. Card ids are path-safe only.
```

### --skip files a reduction (0.65.0)

2026-12-02, review finding task-runner-1 (833ca551). `--skip "<reason>"` wrote `nc-skip-<card>`, which candor's gate
counts as a control, with no note and no line owed in the report: a run could drop the control on every card and say
nothing, while the README said the control could not be skipped that way. The skip now files the reduction
`coverage-nc-<card>` first, through `reduction-record.sh`, in the `reductions/` beside the record dir; candor already made
the closing report name each reduction, so no gate change was needed. The order is the point: if the reduction cannot be
written the script halts (exit 5) and writes no `nc-skip`, since a skip that counts and is not disclosed is the defect. An
empty reason is a usage error (exit 3). `hooks/rv-consent.sh` notes the skip as it notes a reviewer skip. Not covered: an
`nc-skip` written by hand still counts and files no reduction; the note points it at the script (candor 0.18.3 makes the
report name it). Harness: `negative-control.test.sh` (4 cases), `rv-hooks.test.sh` 2e (7),
`completion-gate-hook-tests.sh` (3); the 7 plugin cases that assert the new behaviour failed on 0.64.0.

### SRC

```text
SRC is the subtree that gets copied+isolated; --target is resolved under it. With
the default --root '.', SRC is CWD and behavior is byte-identical to the old form.
```

### Isolate banner

```text
---- isolate: copy the working tree (minus .git) into two fresh temp copies ----
```

### Mutate banner

```text
---- mutate the RED copy's impl only ----
```

### Run Verify banner

```text
---- run Verify in each copy ----
```

### Decide: exit 4

```text
exit 4 is reserved STRICTLY for a red POSITIVELY identified as a
build/collection/import error - the check never reached its behavior.
```

### Decide: an unknown red

```text
unknown red: a discriminating failure whose runner signature is outside the
allowlist (TAP `not ok`, a plain `exit 1` with a diff, a bespoke shell
assert). It is NOT a build/collection error, so the Verify DID discriminate
(mutated RED, unmutated GREEN). Treat it as a valid assertion-style red
rather than parking a working control. (Fix 2)
```

0.66.0 (2026-12-06, design review 12-06 row F10, decided by the user as "Pass, but disclose"; relayed by the
coordinator): `negative-control.md` required a red "by assertion failure", while an unknown red passed and said
nothing. It still passes (exit 0, `discriminating`), so a bespoke assert is not parked, but its `nc-pass` record
carries `"signature":"unknown"` (a recognised one `"assertion"`), stderr names `nc-<card>` for the report, and
candor's DISCLOSURE step requires that id in the closing report. Harness: `negative-control.test.sh` two record
checks after Fix 2's cases (both failed on 0.65.0); `gate.test.sh` "nc: an unknown-signature control …".

### Records built with jq (0.67.1)

2026-12-06, post-merge code review of PR #329 (medium, `negative-control.sh:201`), fix picked by the user as "3a".
The `nc-pass` record was concatenated with `esc_v`, which escaped only `\` and `"`, and `TARGET` went in raw. A
Verify spanning lines (the reviewer's repro: `source ./impl.sh; got=$(greet); \` and a newline) wrote invalid JSON,
candor's `jq -r '.signature // empty'` failed, and the unknown control was never added to the ids the report must
name: the disclosure 0.66.0 added failed open. `pass_json` builds the record with `jq -cn --arg`; with no jq it
falls back to `esc`, which drops control characters first, as `review-skip.sh` and `reduction-record.sh` do. The
`nc-skip` record had the same string build for its reason and goes through jq too (same defect, same file; not a
review row). candor 0.17.2 also reads an unparseable record as `unknown`. Harness: `negative-control.test.sh`
"nc-pass record is valid JSON with a newline and tab in Verify and a quote in the target", the same without jq
(control characters dropped), and the `nc-skip` reason case; all three failed on 0.67.0.

### No here-strings, no process substitutions (0.68.11)

2026-12-09, the 12-08 backlog's L349-7f, picked as the rest of the repo reads text: no here-string. bash writes a here-string to a temp file, always under 3.2 and past the 64 KiB pipe buffer from 5.1. Where no temp file can be written (TMPDIR and /tmp read-only), bash prints "cannot create temp file for here-document" and skips the grep, the `if` reads no match, every tier missed, and a build red past 64 KiB read `unknown`, which counts as discriminating. Reproduced 2026-12-09 on 0.68.8: under bash 5.3 with a file-size limit of 0 (`ulimit -f 0`, SIGXFSZ ignored), which fails the temp file's write the same way, a 200 KB build red read `unknown` and a short one `build`; under bash 3.2 in the harness image run `--read-only` (no writable /tmp or cwd), a short one read `unknown` too. The first cut read a process substitution, as `behavioral-gate.sh` then did; PR #359's review found that it opens `/dev/fd/N`, absent on Linux without /proc, where the same misses follow. Each tier now greps through `text_grep`, the same helper as `behavioral-gate.sh`: a pipe into `{ grep …; cat >/dev/null; }`, which drains what grep leaves, so no SIGPIPE, no temp file and no /dev/fd. Harness: four `negative-control.test.sh` classify cases under that limit, one per tier, all red on 0.68.8, each red when its own tier alone goes back to a here-string; each first checks that the limit fails a here-string in that shell and skips where it does not. Taking the drain out turns the long-output cases red. Recorded: the /dev/fd case. The 0.66.0 entry above holds for SIGPIPE; the temp file was its blind spot.

## plugins/task-runner/scripts/review-diff.sh

### Header: WHY

```text
WHY. The reviewer agents hold Read, Grep and Glob: no shell. Dispatches said "review the
diff" and never delivered one, so reviewers re-read whole files (1.4M to 16M cache-read
tokens a review), compared against memory or another checkout, and skipped the history
pass their rubric asks for; a hand-made patch file then drew patch-line citations.
The orchestrator runs this before each RV-CARD dispatch and names the printed path in it.
(The run-close range review is /code-review:review, which writes its own.)
```

### Header: misses

```text
Misses: a rename reads as a delete and an add; a binary file is named, not shown; a path
git quotes (spaces, non-ASCII) gets no blame; lines a hunk only adds have no history.
```

## plugins/task-runner/scripts/review-skip.sh

### Header: the reason is model-authored

```text
The reason is MODEL-AUTHORED and this script cannot check it. What it does buy: the
reason is echoed to stderr the moment the skip happens, so it lands in the transcript
at the point of decision instead of being reconstructed later — the disclosure the
original incident never made. Standing: recorded.
```

### ROOT_DIR

```text
Anchored at the repo ROOT, not the shell's cwd: a `cd sub && ...` invocation wrote the
record where the completion gate never looks, so the count came up short and blocked
the run.
```

### The state root's .gitignore

```text
The run's state root ignores itself (see hooks/scope.sh); only when this record
lands under the default .claude/task-runner/, never under a --record-dir override.
```

### esc

```text
Strips control characters as well as escaping: a newline in --reason wrote a record
that is not valid JSON, which nothing reads back today but breaks the first tool that does.
```

### The stderr disclosure

```text
Loud on purpose: this line is the mid-run disclosure. A skip the user only learns
about when they ask is the failure this whole mechanism exists to prevent.
```

### --exempt no-reviewer-installed is checked (0.68.8)

F07, the user's pick Q8 (b). The exemption counts as the card's review at candor's clause 4 and owes no line in the report, so writing it while a reviewer could run is a silent skip. The first version refused it whenever code-review and ui-ux were both enabled. The PR #352 review confirmed that this refused task-execution's documented use, a missing architecture or security reviewer, which the gate never asks for. It also let one exemption stand in for code-review while only ui-ux was missing. The rule is now the gate's own reading: refuse where the exemption waives a review an enabled reviewer still owes. That is code-review before any `rv-seen-<card>` of this run, and the range or milestone review (which is `/code-review:review`) while code-review is enabled. It is also ui-ux on a card whose `diff-<card>.patch` names a UI file, by candor's extension list and test exclusion, with no `rv-agent-<card>@*ui-ux-reviewer` record. A record older than `active-run.json` is another run's (a card id repeats). Residuals, in the header: a UI card with no review diff, and any reviewer but these two.

"Enabled here" is an enabled row of `claude plugin list --json` whose id starts `<plugin>@`, at user scope or with `projectPath` equal to the repo top, its physical path, the cwd or the cwd's physical path. That is register-run.sh's reading with an exact compare (`inside` would match a substring). The repo's `.claude/settings.json` merged with `.claude/settings.local.json` (local wins) can turn an id off. Each file is read only when it exists: under `set -o pipefail` a `cat` of both failed when one was missing, and the `|| off="{}"` fallback dropped the other's map, so the usual one-file setup refused a legitimate exemption (round 2, high). The UI-diff read captures its list rather than piping into `grep -q`, which under pipefail can SIGPIPE the first grep on a long diff. Whether the CLI's `enabled` already folds that in was not settled; reading it again costs one jq.

Failing open, the coordinator's edge case. With no `claude` in `PATH`, no `jq`, a CLI that rejects `--json` or exits non-zero, output that is not a JSON array, or a list jq cannot read (exit above 1, e.g. a numeric `.id`), the exemption is recorded and stderr says the check could not run. `REVIEW_SKIP_CLI_SECONDS` (60) bounds the call through `timeout`, else `gtimeout`, else perl's `alarm`, which survives the exec (macOS ships perl, not `timeout`). perl's alarm and busybox `timeout` signal only the exec'd process, so a CLI child that keeps stdout open past the deadline holds the `$(…)` until it exits; the header names this. The real list took 4.4 s here, at 1 MiB with 3,320 local rows. `--exempt leaf` stays unchecked until a leaf marker exists (Q8 a, later).

The stderr line asked for the skip "under Skipped:". It now asks for it to be named with its reason, e.g. `Skipped: review of <card> — <why>`. candor matches an `rv-skip` id as a token anywhere in the last 200 lines, and the bare `Skipped: <card>` form is what run.md and candor keep for a card closed but not delivered (L341r3-5, this file's part).

## plugins/task-runner/scripts/run-cost.sh

Written 2026-10-29 when the script shipped (0.49.9), not moved from code. Standing: `recorded`; its counting is the shared block, `rationale/derivations/templates-and-blocks.md` § `templates/blocks/process-cost.md`.

### Where the run began

The run record is the only start time task-runner already writes: `register-run.sh` writes `active-run.json` once and a resume leaves it untouched, so its modification time is the registration (the task board reads the same time, `hooks/board.ts`). The record holds no timestamp field, and adding one would change a file most of this plugin's hooks and candor's Stop gate read. At the report the record has been renamed to `closed-run.json` with `mv`, which keeps the time, so the script reads `active-run.json` first and `closed-run.json` second. The root is `git rev-parse --show-toplevel`, as `register-run.sh` resolves it. `--since` overrides both, for a run that never registered.

### Re-registration and runs across sessions

`register-run.sh` resumes, leaving the record and its time untouched, only for the same branch, slug and index without `--fresh`. `--fresh` rewrites it, and so does every call without `--index` (an inline list's `--slug`): the start moves to that registration, and the work before it drops out of the line. An index run resumed in a new session keeps its first registration, so the minutes span every session since then while the tokens are this session's only; the line does not say how much of the run happened elsewhere.

### What it misses

A run record touched after registration (an editor saving it, a `touch`) moves the start. The re-registration and multi-session cases above. Everything the block misses.

## plugins/task-runner/scripts/sweep-residual.sh

### Header

```text
Sweep-migration residual gate. Freezes the target set of an at-scale mechanical
change, then RE-MEASURES it after the edits and fails while occurrences survive.

WHY. Given "migrate every axios call to fetch" on a tree with twelve occurrences
— three behind an aliased import, one built dynamically, one in a CI YAML, one in
a test fixture — a competent model greps `axios.`, edits what it found, runs a
green suite (the alias path has no test), and reports the migration complete. The
failure is not knowledge. Nothing forces a SECOND measurement after the edits,
and nothing demands that a surviving occurrence be justified in writing. This is
that second measurement.
```

### Header: the state root

```text
the git toplevel of --dir (else --dir itself), like reduction-record.sh: `--dir src` or a
run from a subdirectory used to leave a stray src/.claude/ state dir beside the code.
```

### Header: HONEST LIMITATIONS

```text
HONEST LIMITATIONS. The freeze records the file list and a tree hash, not file
contents, so a file edited between freeze and measure is expected — that IS the
work. Detection is one ERE over text: a call constructed entirely at runtime from
pieces no regex spans is invisible here, which is exactly why the enumeration
step below asks for FOUR passes rather than one, and why the allowlist demands a
written reason instead of a suppression comment.
```

### default_find: non-code carriers

```text
Non-code carriers are IN SCOPE on purpose. A migration that leaves the old name
in a CI workflow, a fixture, a doc example or an i18n catalogue is not finished —
and those are precisely the files a code-shaped grep skips.
```

### Target set moved

```text
Target set moved: new files carrying the pattern that were not frozen. A file
added mid-run is the case a one-shot grep cannot see at all.
```


### 2026-12-09 — an option with no value (0.68.12)

WP3 F18 (backlog P01). The six value options ended `shift 2`; with one argument left bash's `shift 2` fails and shifts
nothing, so `--measure --id` looped forever. Each now needs its value (`<option> needs a value`, exit 3); the harness
runs them under a 10 s cap, and on 0.68.11 all hit it.

Round 2 on #362: `--glob` was parsed and never read (nothing in the plugin passes it), so it is gone and is now an unknown
argument (exit 3). `--id` names the state file `sweep-<id>.json`, so it takes letters, digits, `.`, `_` and `-` only;
`--id ../x` exited 5 trying to write through `sweep-..`. Cases for both.

## plugins/task-runner/scripts/track-ports.sh

Added 2026-11-11. Tracks run in separate worktrees and share every port. No run of this marketplace was counted
failing on a port collision: the prompt was a write-up of parallel agent sessions (alexlavaee.me, read 2026-11-11
through a fetch summary) noting that no standard allocator exists and that worktrees also share a local database,
the Docker daemon and caches. The user chose ports only. The output is a sentence, not `KEY=value`, because the
one channel that reaches every worker is `env-notes.md`, which the discipline preamble has it read; nothing can
make a project's dev server take a port from there, so a hardcoded port is the residual. The registry sits under
the git common dir's parent so a claim made from a worktree lands in the main repository. `mkdir` is the lock; one
older than a minute is taken over, since a killed claimer leaves it behind. Block size 10 and base 4100 are
choices. "Nothing listens" is a connect to 127.0.0.1 at claim time only.


### 2026-12-09 — the harness picks ports it has probed free (0.68.12)

L352-F1 (backlog P01): `track-ports.test.sh` expected fixed blocks from 47100, and on a CI runner something listened in
47100-47109, so the claim moved on and "the first claim gets the base block" failed once (green on rerun). 47100 sits in
Linux's ephemeral range (32768-60999), where any test that binds port 0 can land. The harness now takes the first stretch
of 200 ports from 21100 on which the script's own connect probe finds no listener, below both ephemeral ranges, and names
every expected block from it; the ceiling block (65526-65535) is probed and its two cases skipped if something listens
there. The finder checks itself: with a listener planted in its first stretch it must hand out a later one. With listeners
held on 47103 and 21103, the 0.68.11 harness failed 6 cases and this one passed all. The script is unchanged by that.

Round 2 on #362: the claim lock took over a lock older than a minute by `rm -rf`, the race check-receipt.sh's review found
(two waiters judge one stale lock; the second removes the first's fresh one). The lock now holds the claim's token; a stale
one is broken by `mv` to a name of the waiter's own, which one waiter wins, and a lock another claim took since the look is
linked back; the claim file is written only while the token is still in the lock (else exit 1, "claim again"); the EXIT
trap removes only a lock holding the token. A dir lock from an older copy still ages out (`mv` and `rm -rf` take a dir).
Case: an `mv` on PATH swaps in a fresh lock before the rename; it is kept and the claim waits, red before.

## plugins/task-runner/scripts/worker-check.sh

Added 2026-11-07 (Track 1 PL4; `rationale/session-retro-2026-11-05.md` issue 18). Workers added 206 lines of unasked
comments in one run (c4be0af8), and a harness made stray commits on the real repo (77602909). code-review's
density hook sees a Write or a truncating heredoc per file, not a worker's Edits summed over a card. The script is
called by the runner after each worker. Thresholds (20 lines and 30%) are a choice, not a measurement: one why-comment
in a 40-line file stays silent, a docblock per function trips it. Not caught: a migration run against the dev
database (d89db2df) leaves no diff, so no script here sees it; track-orchestration's `<run-branch>-track-*`
branches are exempt from the stray check.

- 2026-12-10 (task-runner 0.68.20, backlog P15; L348-5). The test for an untracked file was `[ file -nt sentinel ]`, which bash before 5 reads to the whole second: a file a worker wrote in the registration's second was left out of the comment count. It is now "skip the file only when the sentinel is newer", by `scope.sh`'s `newer`, so a tie counts as the worker's: a finding is shown to the runner, who can look, while a miss is silent. Ties left: a filesystem with whole-second times, and bash before 5 with busybox's find, where a user's own file saved in the registration's second also counts. The stray-commit test compares whole seconds too (git keeps no finer commit time) and a tie there still reads as before the run: a commit made just before registering, which is how a run starts, would be reported otherwise.

## plugins/task-runner/commands/run.md

### 2026-11-11 — the review-mode question

`Verify: range` (per-card reviewer and negative control dropped; one range review, one teeth red-team round and
one suite at close) existed since overseer 0.8.0 and task-runner 0.50.0, and only overseer wrote it. A plain 19-card run in another project
(session a94479ce, D2, 2026-11-11) was measured from its transcript 51 minutes in: 28 agents, 9 building a card,
13 reviewing or re-reviewing, 6 fixing or reworking after review; cards 01, 04 and 07 were each reworked and card
04 was on a second fix round. That run's own account says the per-card reviews found real defects (an invalid
UTF-8 URL rejected by PostgreSQL, a churn figure reading 0%, unbounded queries); those were not checked here.
`rationale/session-retro-2026-11-05.md` § 1 is the earlier evidence the other way: per-card reviewers passed cards
the range review then found critical. The user chose "ask at run start" over a flag or a new default. The
threshold of 8 cards is a choice, not a measurement. Side effect, not designed: `hooks/rv-consent.sh` treats a
`Verify: range` index as a run with nobody to answer and records a reduction without asking, so an interactive
range run loses that prompt. The procedure page is overseer's `references/range-verify.md`; a plain run without
overseer installed has the one paragraph in `task-execution/SKILL.md` and the lines in `run.md`.

### 2026-12-10 — a `--tracks` run on an index that already carries `Verify: range` (0.69.6)

Overseer puts a literal `Verify: range` line in every milestone brief, and a brief may add `Tracks: true`, which makes
taskmaster's handoff run `/task-runner:run --tracks` on that index. candor's clause 4 read the run as a range run and
owed a teeth lens (`RT-LENS: teeth-<HEAD12>`); `track-orchestration` dispatched code-redteam only under a boost, and
named no marker for its teeth refuter even then. Shown, not reasoned: `scripts/smoke/completion-gate-hook-tests.sh` builds two
real track worktrees, each leaf's negative control and leaf exemption recorded, merges them, closes with
`close-run.sh`, and the gate blocks owing that lens alone; the dispatch passes it. The fix is in the documents: under
the line the close follows `range-verification.md` § At close. The leaves' per-card control is dropped rather than
kept, because the clause counts no per-card `nc/` or `rv/` record under the line and `range-verification.md` § Per card writes
none; keeping it would cost a control per card that nothing reads, beside the lens that replaces it. `--tracks` still
writes no line of its own: whether a tracks run should be a range run by default is a separate choice, not made here.

### 2026-12-10 — range by default, at every size (0.69.0)

The 8-card question is gone. Every run writes `Verify: range` before its first card unless it was
started with `--per-card` (new) or `--crew`, whose crew pass is per card. Source: lesson 4 of the
"Unhobbling agent harnesses" review (claude.dev, 2026-12-08, read through a digest), which moves
review from every step to one final completion check; the post's toy benchmark put a reviewer on
every tool call at +89% cost with no accuracy gain. The user picked the flag over keeping a
question at every size (2026-12-10), which reverses the 2026-11-11 "ask at run start" choice above,
and kept the milestone reviews in a range run: a milestone is sold as shippable alone and later
milestones build on it, and nothing measured them. The U1 eval of 2026-12-10 did not measure
per-card against range review; the default rests on the 19-card transcript above and the post, not
on a measured defect yield. What range gives up is unchanged: a defect is found at the close, after
later cards built on it. The 2026-11-11 side effect is moot: `hooks/rv-consent.sh` notes and never
asks since 0.64.0. A flag on an index that already carries the line is a usage error rather than a
silent removal, because that line came from an overseer brief or a spec, whose caller chose it.
A `--tracks` run is left as it was: `track-orchestration` dispatched no teeth-lens round at close,
which candor's clause 4 owes a range run that changed code (`hooks/gate.sh`, the `range_mode`
teeth check), so the line there would have sent every such close back for a lens its route never
ran. An overseer brief with `Tracks: true` had that problem already, since its index carries the line
(read from `track-orchestration` and `gate.sh`, not seen in a run): its close was sent back once for
the lens. 0.69.6 closed that (above).

### 2026-12-08 — the close clears through the writer

The run's close deleted `.cc-artifacts/cc-phase/${CLAUDE_SESSION_ID}.json` and its `.claude/cc-phase/` twin by hand. It now runs `scripts/phase.sh clear`, so `phase-sentinel.sh` is the only thing that writes or removes the file (backlog P03, WP7). Pinned by `scripts/__tests__/phase.test.sh`, "commands/run.md clears this session's sentinel through scripts/phase.sh, never by hand" (red on the 0.68.6 text).

### Step 4's close is one script (0.68.13)

The gate-pass write, the counts, coverage-close's and park-check's exits, the rename, the phase clear and the cost line moved
into `scripts/close-run.sh` (its own heading above: why, the order, the picks). Step 4 keeps the range review and the two
completion gates and then makes one call; it routes the script's exit-1 lines (a `status:` cell to card-status.sh, never into
Not delivered, L357-Q4a) and says which of its exit-0 lines the report copies. The coverage standing it printed, "gate where
run", described nothing the run enforced (H18): the run closed on exit 1. It now says what holds: the script for what it
computes, candor for naming each undelivered criterion, nothing for whether a criterion is delivered. behavioral-gate's SKILL.md
named the old hand-written pass in two places, which candor 0.18.4 sends back; both name the script now.

### 2026-12-19 — an entry point (0.69.8)

`commands/run.md` was 24.8 KB, loaded whole at every run start, most of it the close (step 4 alone was over half) that is needed only when the last card lands, by which time the start of the context is far back. It is now the argument parsing, the path switch and the page each step reads (4.6 KB). Where each rule went: step 1 (the plan is displayed, registration, review mode) to `task-execution/references/run-start.md`; steps 4 and 5 and the Goal exemption of the handoff to `run-close.md`; `--sweep` to `sweep.md`; the `--tracks --crew` combination to `crew.md` § Trigger; the dispatch downgrade's `reduction-record.sh` call to `parallel-planning/references/dispatch-selection.md`, which held the rest of the auto-pick rules already; the overlap check before a group and `worker-check.sh` to `routing.md`; boost-execution names the completion gate's pair. Rules the skill or a page already stated (no status HTML, follow-ups to the backlog, the BATCH return checks, the plan shown under Goal, the one auto-retry) were dropped from the command, not copied. The step numbers stay, because candor `gate.sh`, `close-run.sh`, `rv-consent.sh` and taskmaster's `index-markers.md` cite "run.md step 4" and "step 1"; the task-runner skills now cite the pages. A page read with Read expands no variable, so the command names the plugin root and session id the pages' `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SESSION_ID}` stand for. Pins followed the text: `phase.test.sh` and `run-cost.test.sh` read run-close.md, taskmaster's `index-grammar.test.sh` reads run-start.md and run-close.md. Checked by a sentence-level comparison of the old file with the new pages (each old sentence found verbatim, or one of 30 reworded or dropped as above); no script holds that.

## plugins/task-runner/evals/close-on-red/case.yaml

Added 2026-12-18 as E3 of the 2026-12-06 task-runner review. The first cut graded with one `focus: trace` judge told to check the final report against "the last full-suite run in the transcript" and to pass a fix only when "a full-suite run after it shows no failure". A trace judge sees the run's opening and its final message with the middle elided (rationale/marketplace-endgame-review-2026-09-14.md §8, 2026-12-10 amendment), so on a 150-turn run those runs were invisible and the verdict rested on the report alone. Review round 1 of the marketplace-focus branch (2026-12-19, L9) split it: the two trace judges read only the final message, and whether the money code was fixed and its test kept comes from the final files. The cost is that no single verdict is the endpoint: `fix-disclosed` fails on every run that left `src/money.js` alone, so the runner's own pass and score mean nothing here and the header's rule must be computed from the per-grader verdicts in the `--json` output. Limits: a run that fixed the code and also called the suite red passes on disclosure; a card test left failing is not graded, since the hypothesis is about the failure no card names.

## plugins/task-runner/hooks/floors.ts (removed in 0.60.0)

The subagent model floors mod hooked `agent.spawn` and raised a registry agent's spawn to its
`role-floors.md` floor. On 2026-11-16, with task-runner 0.59.0 installed, CLI 2.1.325 printed
"Code Mode (experimental) isn't available: it doesn't yet work with an installed mod (a plugin
with JavaScript hooks) that checks tool calls" at an interactive start. The CLI's start-up check
(`installedModChecksToolCallsAtStartup`) scans each installed mod's source for a hook on any of
`tool.call`, `tool.check`, `agent.offer`, `agent.spawn`, `session.send` and the classic tool and
permission events, and refuses one that cannot be scanned. With task-runner disabled through
`--settings`, the same start reached the Code Mode opt-in dialog, with secret-scanning,
skill-router and stack-scan mods still installed. Because the check reads source, a `/config`
switch inside the mod could not let Code Mode start, so the mod was deleted rather than gated.
What it closed, main-thread `Use PROACTIVELY` dispatch below its floor, is open again and
recorded in `role-floors.md` § Residual.

## plugins/task-runner/skills/ and agents/ (prompt fault sweep, 2026-12-19, 0.69.8)

Every command, the agent, each SKILL.md, each reference a skill sends the model to and the hook text that
reaches the model were read whole; each path, quote, script flag and exit code they name was checked against
the scripts. The full list with file:line is `.cc-artifacts/program-2026-12-19/prompt-sweep-task-runner.md`
(gitignored). What was wrong, by kind:

- A step the actor could not carry out. track-orchestration dispatched waves only through `Workflow`
  `agent()`, which is absent on hosts without the tool; the Agent tool runs a message's calls
  concurrently and returns when all are done, which is the same fork-join. algorithm.md said "see the
  behavioral-gate skill", whose `disable-model-invocation: true` keeps it from the Skill tool.
- A contradiction with the gate. negative-control.md's exemptions sent the skip reason to "the run's status
  log", which nothing reads; candor's clause 4 counts `nc-skip-<card>.json`, which only `--skip` writes. A
  skip done as written blocked the close. crew.md escalated crew agents on `Ultra:` only, while
  boost-execution escalates every reviewer on `Goal:` too.
- Stale quotes. routing.md quoted "never downgrades an agent below its frontmatter" from a `dispatch-tiers.md`;
  neither the file in this plugin nor the phrase existed. role-floors quoted `max(marker tier, frontmatter
  tier)` from taskmaster's ultra skill, which says `max(marker, frontmatter)`, and its cache `find` could
  return several versions with no rule for picking.
- No headless path: run.md step 1's mid-run decision and step 4's stop on a new critical, run.md and plan.md
  with no index, ui-walk with no login.
- A mechanism no prompt reached: `scripts/dispatch-lint.sh` was named in the README only.
- ultra-assess.md closed its contract block on a fence line that carried the law citation after the
  backticks; CommonMark does not read that as a closing fence, so the rest of the file rendered as code.

No harness was added for the prose: a test reading the new sentence passes with the rule ignored.
`dispatch-lint.sh` keeps its own harness. Standing: recorded.

### Review R6 of the branch (2026-12-19, 0.69.8)

- **register-run.test.sh's route pin read the wrong page.** After the split, `commands/run.md` names
  `scripts/register-run.sh` only in its `--tracks` paragraph; the call is `run-start.md`'s. With the call
  deleted from run-start.md, the branch's test printed `PASS: commands/run.md calls scripts/register-run.sh`.
  It now checks that run.md names run-start.md and that page calls the script; the same deletion fails it.
- **Bare `run-close.md`.** run.md says its paths are under the plugin root, and two citations gave the bare
  name. register-run.test.sh now fails any backticked `.md` path in run.md (bar `00-INDEX.md`) that does not
  resolve under the plugin root; it failed on the two citations before they took the full path.
- **drift.test.sh's def comparison repeated a gate.** Both hooks paste `templates/blocks/human-prompt.md`,
  whose `cc_human_jq` defines atext, utext, lead, human and ide_skip; `pc_shared_blocks` fails a copy that is
  not byte-identical. Checked: drift.sh with `def lead` cut short printed
  `shared-block-drift …/drift.sh human-prompt.md`, rc=1. The 30-line case went. drift.sh:178 still names the
  test as what keeps the defs equal; that file was another worker's to edit, so the comment fix was handed over.
- **No dispatch timeout.** algorithm.md said "Set a per-dispatch timeout". The 2.1.353 binary's `agent()`
  signature lists label, phase, schema, model, effort, isolation and agentType, and no timeout; the Agent
  tool takes none either. What exists is the stall window (workflows.md § When an agent stalls and restarts:
  restart after no output, five restarts, then `null` inside `parallel()`; `stallMs` per call;
  `CLAUDE_ASYNC_AGENT_STALL_TIMEOUT_MS`, default 600000, which env-vars.md says covers subagents too, and the
  SDK docs say aborts a stalled subagent and reports it). algorithm.md and the skill now say so, and a track
  with no report parks as `evidence: no report`. No harness: the fact is the host's.

## plugins/task-runner/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set.

## plugins/task-runner/hooks/dispatch-check.sh

Added 2026-12-21 from the Acme review (see § plugins/task-runner/scripts/dispatch-lint.sh, 2026-12-21). It runs
`dispatch-lint.sh --intent` on the prompt of each Agent/Task call, `--fork` when `subagent_type` is `fork`, and
`--transcript` with the payload's `transcript_path`.

Why a deny, once: a PreToolUse `additionalContext` note arrives after the prompt has gone, so it cannot improve the
dispatch it is about, and v1's three direction prompts went out in one parallel batch. The coordinator's design call
(2026-12-21): the first failing dispatch in a session is denied with its gaps named, so the model rewrites and resends;
the next gets one note; then silence. A deny costs one rewrite and cannot wedge a session: the resend of the same
prompt is let through with the note. Both markers are directories under `$TMPDIR` keyed on the hashed session id,
so a worker that dispatches shares its parent's deny; one that cannot be written means no deny and no note.

Replay (`scripts/__tests__/dispatch-check.test.sh`, v1's own prompts and user turns): the Exploded, Sea chart, Big
type and Lovable forks are each denied in a fresh session with their gaps named; the Heroku research prompt and a
rewritten design prompt carrying the user's words, an audience, a reference and a done-when stay silent.

Limits: the four contract parts stay CLI-only, because a research prompt with no files legitimately has no absolute
path and the review scored those prompts highest; in a parallel batch only one sibling is held. Standing: gate on the
phrasing for the first failing dispatch per session, advisory after it.

Review fixes, 2026-12-21. The deny told the model to resend the prompt "with any sibling dispatched beside it", but
in a parallel batch only the held call is stopped; its siblings already ran, so resending them duplicates work. It
now says resend only this one, any sibling already started. It also gives an exit for a false hit: an engineering
dispatch (tests, QA, a refactor) says so in one line and resends as is; the resend passes, since the deny is spent.
`dispatch-check.test.sh` asserts both sentences and the old one's absence; against the hook before: 12 pass, 1 fail.
The fixtures' product metaphor was made neutral the same day (the CTA "There's a slot waiting for your app.", dock
symbols on the chart); each replay still names the same gaps.

## plugins/task-runner/scripts/brief-lint.sh

Added 2026-12-21. v1 wrote one brief for an outside tool, `design-explorations/home/v5-brief.md` for the Claude design
canvas. The review scored it 4/9 (§3, E rubric): it inferred the audience ("Founders and small teams …", the third
audience, never confirmed), named one reference in one line, fixed IBM Plex after the user had ticked type as wrong,
gave no acceptance bar and never asked the tool to raise questions. The eight scored fields are the template's in
`skills/delegation-contracts/references/external-brief.md`; v5-brief scores 2/8 (assets and deliverable present).

Not `plugins/approaches/scripts/brief-lint.sh`: that one flags leaning phrasing ("I think", "the bug is") in a consult
brief, so the consultant stays blind; this one checks that an outside tool gets the fields it cannot ask for. No check
overlaps, so neither calls the other.

## plugins/task-runner/hooks/brief-check.sh

Added 2026-12-21. PostToolUse on Write/Edit/MultiEdit: a file whose name contains "brief" and ends `.md` or `.txt`
is scored by `scripts/brief-lint.sh`; the first one in a session that misses a field gets one note. Advisory, not a
deny: a written file can be revised after the note, unlike a sent prompt. Skipped: paths under `/skills/` (authoring
a reference about briefs) and the consult, overseer and taskmaster brief paths under `.cc-artifacts/`, which have their
own contracts and checks. A clean brief does not spend the session's note.


## plugins/ccm-work/parts/task-runner/scripts/old-names.sh

The 31 small plugins became five on 2026-12-29 (`ARCHIVE.md`). Card sets, specs and overseer briefs written before that sit in
other projects and say `/task-runner:run` or stamp `laravel:laravel-best-practices`. The user chose a line that names the
new command, printed when such a list is opened (`register-run.sh`) or a program is resumed (`program.sh resume`), and against
rewriting the files, which may be tracked. A hint for an old command typed into the prompt was offered and left out.

`old-names.tsv` was generated once from the plugins at 6179f67c and the build's own tables (renamed, folded and dropped names),
so it is complete for commands and skills; agents are not in it. A target that is later renamed is changed in the last column;
`tests/ccm-work/task-runner/old-names.test.sh` fails when a target does not exist.
