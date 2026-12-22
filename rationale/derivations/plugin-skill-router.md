# skill-router hooks and harnesses: the comment text moved out of the code (2026-10-04)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-skill-router.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/skill-router/hooks/route.sh

### Header: shebang, contract and delivery channel

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH, where `env bash` itself exits 127.
PostToolUse router. Given the edited file, match rules.tsv and inject one
directive to load the relevant skill — every `high` row fires inline once per
signal per session (a `glob` row on the path, a `content` row on the file's
contents, a `command` row on a Bash command string); `low` content matches
accumulate into the session-state digest. All inline nudges for one edit are delivered as
a SINGLE {"hookSpecificOutput":{"hookEventName":"PostToolUse",
"additionalContext":...}} envelope — the one non-blocking channel the
executing model actually receives; plain stdout with exit 0 never reaches it
(same channel doctrine as task-runner/hooks/scope.sh and
comment-discipline/hooks/scan.sh). Fail-open: any error, or a
missing jq, exits silently and never blocks the edit.
```

### Header: BASH WRITES ROUTE TOO

```text
BASH WRITES ROUTE TOO (0.20.0) — the matcher carries `Bash`. Measured 2026-09-25
(rationale/2026-09-25-session-plugin-usage-review.md, finding 1): with the host's
`bashFirst` steering, one session wrote 233 of 238 main-thread files through
`cat > f <<EOF`, and this hook, matched on Edit|Write only, routed ONE edit across
~40 items of auth, token and HTTP-client work — the "Signals from recent edits"
digest fired zero times there. A Bash payload is now routed exactly as if each
target the command names had been Edited: `cc_bash_write_targets` (shared block
below) lists them, the first 8 are examined, and only one that is an EXISTING
REGULAR FILE UNDER THE PROJECT ROOT routes — a `>` into /tmp, into a log outside the
repo, or onto a path the command then deleted routes nothing. Same one-shot, same
single envelope per call, however many files one command wrote.
```

### Header: COST

```text
COST, because this now runs after EVERY Bash call: a call with no write target and no
`command` row match exits after two jq reads, at most one awk, one grep selecting
rules.tsv's `command` rows and one `grep -E` per such row — before plugins-dir.sh or
any state is touched. The `case` prefilter drops `git status` before awk even starts.
Only a raw `command` row hit pays one more awk (route_cmd_mask) and a second grep.
```

### Header: COMMAND ROWS

```text
COMMAND ROWS (routing review 2026-09-26, S8): a CLI that writes its own files —
`npx shadcn@latest add @magicui/marquee` — names no redirect target, so no file row
could ever see it; the installed component routed only on its first LATER edit. A
`command` row matches its ERE against the Bash command string and fires inline, once
per signal per context, like a `high` glob row. `high` only: a `low` command row is
ignored (there is no file to list in the digest). The ERE runs against the command with
single- and double-quoted text masked and heredoc bodies blanked (route_cmd_mask), so a
commit message, a grep pattern, an echoed string or a heredoc writing a doc that MENTIONS
the command neither routes nor spends the one-shot; `$(…)` inside double quotes is live
code and still routes. LIMITATION: an unquoted mention (`echo run shadcn add`, `\"`
escapes) still routes; a quoted CLI name (`npx "shadcn" add`) is masked and does not;
backtick substitution inside double quotes is masked; a CLI invoked through a script or
an npm `scripts` alias names nothing the row can see. `@base`/`@path` markers see an
empty string on a command row.
```

### Header: NOT CAUGHT, and the unmetered Bash output

```text
NOT CAUGHT (the block's own list): interpreter writes (python open(), php
file_put_contents), cp/mv/install destinations, `{ …; } > f` groups, a path held in a
variable. The
dynamic budget probe (scripts/context-budget.sh) sends Edit payloads only, so a Bash
call's output is unmetered there; per target it is the text an Edit of that file gets.
```

### Header: no lock, the off switch and where state lives

```text
Honest limitation: state writes are read-modify-write with no lock — two
concurrent invocations in one session can drop a pending_low entry (tool
calls are serialized in practice; not worth a lock).
CC_REMIND unset: the /config option cc_remind decides.
State: per project under CLAUDE_PLUGIN_DATA (cc_plugin_state); <root>/.claude/skill-router/ is only the fallback.
```

### route_cmd_mask

```text
route_cmd_mask <command> — the command as COMMAND rows see it (header: COMMAND ROWS):
single- and double-quoted text replaced by `_`, heredoc bodies blanked. A stack of
U(nquoted)/S/D/C states tracks nesting, so `$(…)` inside double quotes stays live code
and a heredoc opened there (`git commit -m "$(cat <<'EOF'`) is still recognised.
```

### OFF SWITCH: why CC_REMIND is read and CC_ROUTE is not

```text
OFF SWITCH. `CC_REMIND=off` is the marketplace-wide advisory mute, and eight
sibling READMEs promise it silences "every advisory nudge in this marketplace"
— a promise this plugin's own README repeated while this hook, its headline
advisory channel, never read the variable. route-prompt.sh has honoured it
since it shipped; the per-edit nudges did not, so a user who muted the
marketplace still got them on every Edit. `CC_ROUTE` is deliberately NOT read
here: it names the prompt-level tool-fit check only (route-prompt.sh:26), and
widening an existing switch silently is worse than the gap it closes. There is
no file-routing-only switch, and the README says so.
```

### The Bash no-target exit

```text
BASH, no-target exit first (header: COST). The `case` is a superset of every
shape the block can return (`>`, tee, sed/perl -i), so it is safe to skip awk on.
```

### COMMAND rows in the Bash block

```text
COMMAND rows (header). One `skill<TAB>plugin<TAB>marker<TAB>matched text` line per
hit; the installed, marker and one-shot filters run in the high pass below, once
the project root is known. An empty marker is spelled `-`: `read` with a tab IFS
collapses an empty field and would shift the matched text into its place.
```

### CONTEXT KEY

`.transcript_path // .session_id`, hashed: one key per session and root, not one per context. Inside a subagent the payload's `session_id` and `transcript_path` are both the main session's (settled 2026-12-19, below), so a subagent working under the main session's root shares its state file, and each dedupes the other's nudges. Until 2026-12-19 this note said a subagent got its own transcript, a premise copied from code-review/hooks/conventions.sh that no payload on record here bears out.
### pathInProject and apply_patch

```text
`pathInProject` is the JetBrains-MCP create_new_file key (schema read 2026-09-14);
an IDE-driven session writes every file through it and would otherwise route nothing.
apply_patch carries no single path, so it stays unrouted — stated, not hidden.
```

### The -d guard on the payload cwd

```text
`-d`, not just `-n`: the state write below is `mkdir -p` under the project root,
which RECREATES a project directory the session has deleted — reproduced live three
levels deep (2026-09-22 panel, architecture #1). A payload naming a directory that no
longer exists has no state worth keeping and no file worth routing. Same guard as
the `[ -d "$cwd" ]` test in plugins/overseer/hooks/track-read.sh. LIMITATION: it proves the path EXISTS, not
that it is the project — a payload whose cwd is `/` or `$HOME` outside any git repo
still passes, and the state dir is created there. Nothing available to a hook can
tell those apart.
```

### STATE ROOT

```text
STATE ROOT (finding 2 of the review named in the header). The payload cwd follows
the model's `cd`; state, manifests and the repo-relative path all key on the
project root instead, so one session keeps one state file however often it moves.
```

### TARGETS

```text
TARGETS, as two parallel arrays: the spelling recorded in pending_low, and the file
on disk. An Edit is one target, spelled as its payload spelled it (unchanged). A Bash
target resolves against the payload `$cwd` (the Bash tool's cwd), is canonicalised
through its directory (so `../x` cannot slip out of the root test), and must already
exist as a regular file under the root (PostToolUse runs after the command, so a
target that is absent now was never written or was removed again). LIMITATION: a `cd`
INSIDE the same command (`cd app && cat > f`) moves the base the shell really used;
whether the host samples cwd before or after the command is unverified here, so such
a relative target may resolve wrong — it then usually fails the existence test and
stays silent, and at worst routes a same-named file.
```

### The sibling plugins directory

```text
Sibling plugins directory, for the installed-plugin filter. Resolved by
hooks/plugins-dir.sh, which handles both the flat and the versioned-cache
layouts — see that file's header for why dirname alone silently disabled this
hook on every real install. Empty when it cannot be determined, and empty
means fire anyway (bias to surface). A missing lib lands on the same default.
```

### The hashed state key

```text
Hashed, not raw: the CONTEXT KEY read above takes `.transcript_path` first and that is
an absolute path, so `fired-$session_id.json` names a nested file whose parents are
never created. The write fails, `fired` is empty on every call, and the "same skill is
not re-nudged on later edits" property (`already_fired`) never holds — every edit
re-injects directives the model already has. Same idiom as
code-review/hooks/conventions.sh (hashed state key).
```

### set_target: the root-relative path

```text
`rel` is the path RELATIVE TO THE PROJECT ROOT when the file sits under it, so a
`**/dir/**` row and an `@path` marker see `app/Enums/Status.php` whether the write
came from the root, from `cd app/Enums`, or as an absolute path — and a checkout
that merely lives under a directory named `tests/` or `app/` no longer matches those
rows on every file. A file outside the root keeps the payload's spelling (the
pre-0.20.0 behaviour for every file).
```

### inline_ext

```text
A code or style file, the only kind a `content`+`high` row fires inline on (high pass).
```

### match_glob: case-insensitive directory segments

```text
DIRECTORY SEGMENTS MATCH CASE-INSENSITIVELY, on purpose. The same framework
directory ships under two casings depending on the scaffolder that made it:
Laravel's current Inertia starter kits generate `resources/js/pages/` while
the older convention (and rules.tsv) says `Pages`. A case-SENSITIVE test
meant `**/resources/js/Pages/**` — inertia's ONLY routing row — fired on
zero files in every lowercase project, so the plugin routed nothing there
and `/inertia:review` had to be typed by hand. `**/Livewire/**` had the same
exposure, masked only because livewire has a second row (`*.blade.php`).

LIMITATION: case is checkable, a wrong directory NAME is not. A row naming a
directory the framework does not use still matches nothing, and no gate here
can see that.
```

### marker_ok: the marker grammar

```text
$1 stack_marker — 0 = fire, 1 = suppress. `||`-separated
alternatives, each `[!]<manifest>~<ERE>`, tried in order: the FIRST
decisive alternative wins — its grep verdict (exit 0 fire / exit 1
suppress, after `!` inversion) is final, so an authoritative source
(installed node_modules version) listed first overrides a looser declared
range behind it. Indecisive alternatives — absent/unreadable manifest,
missing `~`, empty side, grep exit >= 2 — are skipped. No decisive
alternative at all fires: an undetectable stack keeps today's behavior.

`@base` as the manifest name matches the ERE against the edited file's
BASENAME instead of a file's content, so a row can exclude a file SHAPE:
`!@base~\.config\.` suppresses on `vite.config.js`. Added 0.16.0 because the
`*.js`/`*.ts` design-principle rows fired SOLID and cognitive-load nudges on
`tailwind.config.js`, `eslint.config.js`, `*.d.ts` and `*.min.js` — files with
no classes, no design and nothing to review against those skills — and a
bare-extension glob has no way to say "except these". Before 0.16.0 an
`@base` alternative was indecisive (no such file) and skipped, so a rules.tsv
carrying one is safe under an older route.sh: it simply fires.

`@path` is the same device one level up: the ERE runs against the edited
file's PATH (`rel`, see set_target), so a row can exclude a
DIRECTORY. `!@path~(^|/)dist/` keeps the markup a11y rows off built output —
a bundled `dist/index.html` has the same BASENAME as its source, so `@base`
cannot tell them apart, and match_glob's one path-aware form (`**/dir/**`)
can only say "inside", never "not inside". LIMITATION (honest scope): the
value is root-relative only for a file under the project root — outside it,
whatever the payload carried — so an exclusion must anchor on `(^|/)`, never
on `^` alone, and a build directory under a name nobody listed is still routed. Unknown to an
older route.sh, where `@path` is just a manifest that does not exist and the
alternative is skipped: the row fires, the same safe fallback as `@base`.
`?` PREFIX — `?package.json~"next"` — makes the alternative REQUIRE its manifest:
absent or unreadable is then decisive-SUPPRESS instead of skipped, so a chain of
`?` alternatives reads "fire only on a manifest that exists and says yes". It is
the general form of the `||!@base~.` default-deny tail 0.18.0 bolted onto four
rows; those rows now carry `?` instead, so one mechanism expresses it. Per-row and
opt-in — an unprefixed alternative keeps the fire-if-uncertain default. Write `?`
first when negating too (`?!composer.json~laravel/framework`).
LIMITATION: absent/unreadable manifest is the ONLY indecisiveness it converts. A
malformed ERE (grep exit >= 2) still skips the alternative, so a row with a broken
regex and a present manifest keeps firing; and marker_ok reads `$root/<manifest>`
only, so a monorepo whose package.json sits in a workspace subdirectory is "absent"
here and a `?` row suppresses there. Until 0.20.0 it read the payload cwd, which
followed the model's `cd` (a write after `cd app/Enums` read app/Enums/composer.json)
and, as a side effect, served a session STARTED inside a workspace that workspace's
manifest; that session now reads the repo root's. Walking up from the file to the
nearest manifest was rejected: a Laravel app's per-module composer.json (nwidart
modules, local packages/) would then suppress laravel-best-practices on the very
files it is for. Unknown to an older route.sh, where
`?package.json` is a manifest name that does not exist: the alternative is skipped
and the row fires — the same safe fallback `@base` and `@path` have.
```

### emit_nudge

```text
When the SKILL.md is locatable, name its path: a subagent context has no
Skill tool, so "load the skill" is only actionable there as a Read.
Under a versioned cache the SKILL.md sits one level below the plugin dir, so
the path comes from pr_plugin_root rather than a join onto the plugins root.
$3 replaces the "This edit touches <file>" subject for a command row, which has
no file; every file row omits it, so their text is unchanged.
```

### The high-confidence pass

```text
---- high-confidence pass: EVERY surviving, not-yet-fired match nudges ----
All relevant skills for THIS edit fire (e.g. a11y alongside ui-ux, and the
stack skill, on a single .tsx) — no break after the first. Session dedup via
`fired` still prevents re-nudging the same skill on later edits; emitted_now
dedups two rules — or two files of one Bash call — that map to one skill.

CONTENT + HIGH (routing review 2026-09-26, finding 1): a `content` row marked `high`
fires here on a code or style file (inline_ext), from the file ON DISK, and never
enters the digest below. Every library row (MUI, component libraries, motion,
three.js …) used to be `content`+`low`, so its skill surfaced on the NEXT user prompt
— in a build turn, after the last file was written — and in a subagent never, because
UserPromptSubmit does not fire there and only the main thread's digest is flushed.
Inline PostToolUse context reaches both. On any other file (a NOTES.md mentioning
gsap, a .py holding `new THREE.`, which used to fire and spend the one-shot) the match
goes to the digest below, as a `low` row's does. The digest pass reuses this pass's
one read per target (`hcs`).
COMMAND rows matched in the Bash block above. No file, so `@base`/`@path` see "".
```

### Delivery

```text
---- deliver: ONE envelope per invocation, before state persistence so an
unwritable state dir cannot swallow a nudge the model should have seen ----
```

### The low-confidence pass

**Removed in 0.34.0 (2026-11-17).** Across every local transcript the next-prompt digest named 945
skills and 8 were loaded within the following turn, against 31 of 322 for the per-edit nudges. Its 8
`low` rows matched any `catch`/`throw`, `async`/`await`, `token`/`secret`, `logger`, `fetch(`, so one
ordinary file tripped four at once (error-handling-design on game scripts, concurrency-safety on test
files). The rows, the queue (`queue_low_matches`, `pending_low`) and route-prompt.sh's flush and
`route_hold` went together; validate.sh now fails a non-`high` row. A `high` content row, which used to
fall into the same digest on any file outside `inline_ext`, now fires inline on every non-prose file:
the bpy, steam-deploy, Aseprite and Unity-seed rows were written for exactly those files. The text below
is the pass as it stood before.


```text
---- low-confidence pass: accumulate content matches (no inline output) ----
Read from the file ON DISK, so a Bash heredoc's body is judged exactly as an
Edit's result would be. One `skill<TAB>file` line per hit. A `high` content row
on a code or style file was handled inline above and is skipped here, so it never
reaches the digest; on any other file it lands here like a `low` row.
```

### Persistence

```text
---- persist state only if something changed ----
The README has said "(gitignored)" of this directory since it existed; nothing
made that true, and the per-session file showed up as untracked in every repo
without a hand-written ignore line. A directory can ignore itself.
```

### 0.26.0: qualified names, exclusions, the loaded check and the cap (session retro 2026-10-13)

```text
Measured across 13 days of sessions in four Laravel + Inertia repos running Laravel
Boost: a bare "load the `testing-best-practices` skill" resolved to the project's
same-named .claude/skills copy, and in the largest run workers read Boost's copies 94
times and ours 0. Every name this hook prints is now plugin:skill. Main-thread
follow-through on post-edit nudges was 0-19%: they fired on taskmaster-docs evidence
files, gitignored scratch, vendored copies and skills already loaded, several at once.
Now: no nudge for a target outside the root, under taskmaster-docs/ or .claude/, or
git-check-ignored; none for a skill the transcript shows loaded (the host's "Base
directory for this skill" line, a Read of our SKILL.md, or a qualified Skill call —
one fixed-string grep, +35 ms on a 56 MB transcript, run only when a nudge is
pending; a tail read would miss a skill loaded at session start, the common case);
at most two per edit — import and command rows first, then file rows, then the
`# nudge-last:` skills in rules.tsv. A skill over the cap is not marked fired, so a
later edit carries it. Rationale: rationale/session-retro-2026-10-13.md (Tier 1 §1).
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
route.sh — PostToolUse, and PostToolUseFailure on a Bash call that exited non-zero; fails open: matches the edited file, each existing file a Bash command wrote under the project root (named by
the command, or — after an interpreter, cp, mv, install or patch run — changed in git since this hook's previous call), and the
command itself against rules.tsv; prints one additionalContext envelope of at most NUDGE_CAP `high` nudges naming plugin:skill, each skill
once per context and none the context already loaded; queues other content matches as pending_low, none from a doc or style file.
Speaks about no target outside the root, under taskmaster-docs/ or .claude/, or ignored by git.
Off: CC_REMIND=off, or unset with the /config option cc_remind off. CC_ROUTE is not read here: it silences route-prompt.sh, the tool-fit check and the flush of what this hook queues.
Misses: two concurrent calls can drop a pending_low entry; a payload cwd of `/` or `$HOME` outside git is taken for the project root;
a directory row matches only the directory name it spells (in any case); a command row routes an unquoted mention of its CLI
and misses a CLI run through a script or an npm alias; a Bash command's write targets past the eighth (MAX_BASH_TARGETS) are not read,
nor changed files past the eighth (MAX_BASH_EFFECTS); the bash-write-effects block's own misses apply, and a file anything else changed
between this hook's calls (an IDE, a parallel agent) is read as that run's write.
```

Above `cc_bash_effects_mark "$root" "$effects_mark" "$sess"`:

```text
Every call dates the marker, an Edit or a command that wrote nothing too, so a run's effects are only what changed after the
previous call. The tool has finished before PostToolUse runs, so dating it here equals dating it as the hook exits.
```

Above `route_target_ok() {`:

```text
route_target_ok <path> — a file worth a rubric: under the project root, outside taskmaster-docs/ and .claude/, not ignored by git.
Nudges fired on gitignored scratch scripts, taskmaster-docs evidence files and vendored copies, where nobody applies one.
Misses: an ignored file outside any git repo routes; a committed vendored tree routes; a path spelled through another symlink than the root's reads as outside.
```

Above `[ -r "$state_file" ] && fired=$(jq -r '((.fired // []) + (.loaded // []))[]' "$state_file" 2>/dev/null)`:

```text
`loaded` holds skills the transcript showed loaded before any nudge: skipped like fired ones, but kept out of `fired`, which the
SessionEnd ledger reports as surfaced by this router.
```

Above `local sp=""`:

```text
Qualified: a bare name loaded a project's own .claude/skills copy of the same name instead of this plugin's file.
A subagent has no Skill tool, so the nudge names the SKILL.md path to Read when one is found.
```

Above `NUDGE_CAP=2`:

```text
At most NUDGE_CAP nudges per call: arriving several at once (seven on one vendored copy) they were almost never followed, 0 of 25
and 0 of 14 in two measured sessions. Rank 0, an import or command row (the edit named that library or CLI), beats rank 1, any other
row, which beats rank 2, the skills rules.tsv's `# nudge-last:` line names: they match every file of their language, so the next
such edit draws them again, where a path-specific skill may not recur. Ties keep target and rules.tsv order. A skill left over is
not marked fired, so a later edit can carry it.
```

Above `loaded=""`:

```text
A skill whose own file is already in this context: the "Base directory for this skill: <dir>" line a Skill call writes, a Read of
its SKILL.md, or a qualified Skill call. One fixed-string grep over the whole transcript, only while a candidate exists: 32 ms on
the largest local transcript (56 MB), about 1 ms at the median (0.7 MB). A tail read would miss a skill loaded at session start,
the common case. A project's copy of the same bare name is another path and never counts. Misses: a load the host has not yet
written to the file; a cache path from before a mid-session plugin update. Counts: a load a compaction has since summarised away.
```

Above `queue_low_matches() {`:

```text
Reads hcs, the one head per target nudge_high_matches read.
Doc and style files queue nothing: `token` in a spec or a CSS file queued security-review. Same exemption as database's guard.sh;
the cost is a doc that really is about the concern (a security runbook) drawing no signal.
```

### 2026-12-18: a subagent's own loads, and nudges already in the transcript

The 12-18 harvest reported 16 repeat nudges for one file; a sweep of 256 transcripts found no skill nudged more than twice in one transcript (the 16 was likely every `skill-router` line, other hooks included). Three real gaps were fixed: a skill a subagent had already Read was nudged anyway, because inside a subagent the payload's `transcript_path` names the main session's file (read from the hooks docs and this repo's probes, not captured live; it contradicts this file's CONTEXT KEY note and authoring-hooks' one-shot rule 1, both left for a checked correction, made 2026-12-19 below), so the hook now also reads `<main transcript dir>/<session>/subagents/agent-<agent_id>.jsonl`; moving into another git repo restarted the per-repo list; an unwritable state folder re-nudged on every write. A nudge already in the transcript now counts as fired and is recorded under `seen`. Residuals: parallel tool calls can both nudge; transcript lag means the check helps only later calls.

### 2026-12-19: transcript_path inside a subagent, settled; a worker in another worktree (M6)

Three sources agree. The hooks reference (code.claude.com/docs/en/hooks.md, § SubagentStop input, read 2026-12-19): "The `transcript_path` is the main session's transcript, while `agent_transcript_path` is the subagent's own transcript stored in a nested `subagents/` folder". The same page gives a tool event inside a subagent `agent_id` and `agent_type`; only SubagentStop's input lists `agent_transcript_path`. A live probe on CLI 2.1.353 with skill-router 0.35.6 installed: a subagent ran a Bash command matching the `shadcn add` row; the nudge reached the subagent, and the hook added the skill to `fired-<cksum of the main transcript path>.json`, while no file keyed by the cksum of the subagent's own `subagents/agent-<id>.jsonl` appeared. The state on disk agrees: on the probing machine none of 4,453 subagent transcripts hashes to a skill-router `fired-` or `dispatch-` file, 17 `fired-` files hash to main transcripts and 18 to none on disk, and a 2026-12-18 subagent's nudges (`component-libraries`, `mui-best-practices`) sit in its session's main-transcript `fired-` file while that main transcript holds neither nudge. The CONTEXT KEY note above and authoring-hooks' one-shot rule 1 are corrected; the comment at route.sh's key line was already right.

M6 followed from it. `scan_loaded` grepped the main transcript in a subagent too, so a skill nudged in the main session counted as seen by a worker in another worktree or repo, whose root has its own state file and which never saw that nudge. A subagent now greps only its own transcript. In the main session's root the shared state file (same root, same key) still dedupes it, kept on purpose. Residuals: with an unwritable state dir a same-root subagent gets one nudge the main session already had; a skill the main session loaded but never had routed is nudged in a same-root subagent; two subagents in one worktree share a state file, so the second is deduped against the first; a subagent's own load is recorded as `loaded` in the shared file and then silences the main session for that skill in that root. Test: route.test.sh case 29, a subagent in a real `git worktree add` of the main session's repo (silent on 0.35.7) and one in the main session's root (silent before and after).

## plugins/skill-router/hooks/route-prompt.sh

Editor's note (2026-10-04, card 03): citations below that have moved since they were written — route.sh's "CONTEXT KEY block" is now a one-line "Context key" comment in its main block (its text: § plugins/skill-router/hooks/route.sh, ### CONTEXT KEY); route.sh's "deliver block" is now the function `deliver_nudges`; `testing/hooks/test-shape.sh:90` is now near its line 157; "the block above the heredoc" is ### The protocol, not a catalog, below.

Editor's note (2026-10-04): § plugins/skill-router/hooks/route.sh, ### OFF SWITCH: why CC_REMIND is read and CC_ROUTE is not, says `CC_ROUTE` "names the prompt-level tool-fit check only". In this hook `CC_ROUTE=off` exits before the pending-signal flush, so it also withholds the next-prompt flush of low-confidence signals; they then appear only in summary.sh's SessionEnd line (probed 2026-10-04; the README states it).

### Header: shebang, contract and history

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH, where `env bash` itself exits 127.

UserPromptSubmit tool-fit check. This hook does NOT decide which command fits —
it hands the model the rules for judging and points at the command list the HOST
already put in this session. A previous version matched prompt patterns to
commands in a table; a table only ever routes the phrasings its author thought
of, and every new plugin needed a new row. The judgment belongs to the model,
which reads meaning; the hook's job is the discipline around that judgment.

It used to rebuild the list too — one truncated frontmatter line per installed
command — which cost ~5.2 kB per session to restate what the model could already
read, and grew with every plugin. See the block above the heredoc for what that
removal gave up (the repo-evidence filter went with it).

Fires once per session, on the first work-shaped prompt: a chat-only session
pays nothing, and once injected the catalog stays in context for later prompts.
Fail-open: any error, or a missing jq, exits silently and never blocks.
CC_REMIND / CC_ROUTE unset: the /config options cc_remind / cc_route decide.
State: per project under CLAUDE_PLUGIN_DATA (cc_plugin_state); <root>/.claude/skill-router/ is only the fallback.
```

### OFF SWITCHES

```text
OFF SWITCHES. CC_REMIND=off silences every advisory nudge in the marketplace
(this is one); CC_ROUTE=off silences only this check. Environment is the one
state independently-installed plugins genuinely share.
```

### The pending-signal flush, its context key and state root

```text
---- pending-signal flush. Low-confidence signals route.sh accumulated are
surfaced on the NEXT prompt — a channel the model receives in time to act —
instead of only at SessionEnd, an event after which no model turn exists.
Each entry surfaces once (marked flushed in the state file); summary.sh's
SessionEnd ledger still records everything. Runs before every later exit —
slash-command prompts included (a /task-runner:run session must still see a
pending security signal), and "looks good, continue" is exactly the prompt
where one must not stay buried. Honest limitation: if the state file is
unwritable the flushed flag cannot persist and entries re-surface next
prompt — fail-open toward repetition, never toward losing a signal.
CONTEXT KEY — must match route.sh's CONTEXT KEY block exactly, field order
included: read `.transcript_path // .session_id`, then hash. Reading the raw
`.session_id` here named a file route.sh never writes, so this flush found nothing
on every prompt and the whole low-confidence channel was dead. The cksum applies to
the fallback branch too, so no payload shape makes the two spellings coincide.
STATE ROOT — the same rule, one level up: route.sh writes under cc_state_root of
ITS payload cwd, so this reads under cc_state_root of this one. Reading the raw cwd
after the model had `cd`-ed would look in a directory the writer never used.
```

### Trigger narrowing

```text
TRIGGER NARROWING, identical in shape to the reminder hooks': drop fenced and
backticked spans, read only the head, refuse prompts ABOUT this machinery, and
refuse this hook's own output echoed back. LIMITATION (honest scope): heuristic,
not parsing — CC_ROUTE=off is the reliable control, this is the cheap one.
```

### The work-shaped gate: one grep, three tiers, and the weak-tier bound

```text
WORK-SHAPED GATE. The one pattern left, and deliberately not a routing table:
it asks "is this a request to do work?", never "which tool". Everything about
WHICH is the model's, downstream. A miss here costs a check, not a wrong route.

ONE grep, three tiers: validate.sh budgets four prompt-matching greps here and
calls a fifth a routing table regrowing in shell, so the tiers are alternations
inside this pattern rather than lines of their own.

  MAKING VERBS — build, refactor, deploy … : match bare. Unchanged.
  STRONG symptom — 500s, regressed, why is, investigate, not working: match
    bare. A prompt carrying one of these is about a defect whatever the
    surrounding grammar.
  WEAK symptom — down, slow, broken, failing, fails, leak, stuck, and since
    skill-router 0.26.0 error(s) and crash: match ONLY after a state verb
    (is/are/went/keeps/got/an/with/see/throw/…), with at most one word
    between, or for `Error` opening a sentence. These are ordinary English
    before they are incident vocabulary: bare `error` fired on `?`-ended error
    reports and chat, measured in four sessions (CHANGELOG 0.26.0).

WHY THE WEAK TIER IS BOUND AND THE STRONG ONE IS NOT. Symptom phrasing was
added because `production is down` and `why is the checkout page broken`
reached this gate and were dropped, while `fix …` sailed through — an incident
is reported by its effect, not by a verb, so the one moment where tool choice
matters most was the moment the catalog never reached. But bare `down` also
matches `scroll down and tell me what you see`, and bare `slow` matches `the
meeting ran slow today`. Each false positive injects the ~2.6k-token catalog
into a session that would otherwise pay nothing, and no gate can see it:
context-budget.sh measures one fixed making-verb prompt in an empty sandbox,
so this cost is real and structurally unmeasurable. The state verb is what
separates a system in a bad state from an ordinary sentence. Bound pattern:
taskmaster/hooks/preview-guard.sh, whose weak .html tier is bounded for the
same reason — a weak signal that never clears is noise wearing a gate's name.

HONEST LIMITATION. The bound is grammatical, not semantic. A symptom phrased
without a state verb — `payment failures spiking`, `memory leak in the worker`
— is missed, and a chat sentence that happens to carry one (`the build is slow
to watch`) still fires. It trades recall on the weak tier for the silence of
the plain-prompt path, which §1 calls the overwhelming case; the STRONG tier
is what carries recall, and it is unbounded. A miss here costs a check, never
a wrong route.
```

### Once per session: the raw session_id

```text
ONCE PER SESSION. The catalog stays in context after the first injection, so a
second copy buys nothing and costs the same tokens again.

`.session_id` RAW is correct here and is NOT the pc_context_key defect. That gate
exists because a subagent shares its parent's session_id, so a one-shot keyed on it
dedups the worker against a nudge only the parent saw — but UserPromptSubmit never
fires in a subagent at all (route.sh's CONTEXT KEY block and testing/hooks/test-shape.sh:90
both state PostToolUse is the only channel that reaches one). There is no second context to starve. The flush block above keys on
`.transcript_path // .session_id` for a different reason: it READS the state file
route.sh writes, so it must spell the key exactly as route.sh does.
```

### The catalog marker: fail open on an unwritable TMPDIR, `-e` not `-d`

```text
FAIL OPEN on an unwritable TMPDIR. `mkdir || exit 0` conflated two causes with
opposite correct responses: the marker already exists (fired this session —
suppress, the whole point), or TMPDIR is not writable so the marker can never
exist (suppressing costs the catalog on EVERY prompt of EVERY session, silently).
route.sh's deliver block states this plugin's doctrine for exactly this case — "an unwritable
state dir cannot swallow a nudge the model should have seen" — and delivers before
persisting. This is the same rule on the bigger payload. mkdir stays the atomic
first attempt; the existence test only runs once it has already failed.

`-e`, not `-d`: the first version of this fix tested for a DIRECTORY, so a plain
FILE squatting the marker path fell through both branches and the ~9 KB catalog
injected on every prompt of the session — a worse failure than the one being
fixed. Anything at the path means the marker state is either "fired" or unusable;
suppressing is right in both (one lost catalog beats 9 KB per prompt), and the
fail-open branch stays reachable only when the path is genuinely vacant, i.e. the
parent is unwritable.
```

### The protocol, not a catalog

```text
---- the protocol, not a catalog --------------------------------------------
This hook used to rebuild every installed plugin's commands as one truncated line
each: 61 rows, 5,179 of the 6,892 chars it emitted, a second copy of a listing the
host had already sent this session and one row longer per command installed. What
the model does NOT have from that listing is the discipline below, which is the
whole reason this hook exists; the rows were the part it could already read.

LIMITATION (honest scope), and it is a real trade. The host listing is not filtered
by repo evidence, so a Laravel repo now sees the Next.js review in it where the
built catalog hid that row — the stack-relevance walk went with the rows it filtered.
Step 1 below ("most requests fit none of them") is the only thing left holding that
down, and it is the model's judgment, not a gate. Nothing here can verify the host
actually sent a listing either; if a session has none, step 1 reads as vacuous and
the hook is silent rather than wrong.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
route-prompt.sh — UserPromptSubmit, fails open: on any prompt but a harness frame, prints once each the low-confidence signals route.sh queued for this context;
  then, on the session's first work-shaped prompt that no ScheduleWakeup or CronCreate call scheduled (a /loop re-fire), the rules
  for judging the host's own command listing. It picks no command.
Off: CC_REMIND=off (every advisory nudge in this marketplace) or CC_ROUTE=off (this hook); unset, the /config options cc_remind / cc_route decide.
Misses: a symptom phrased without a state verb (`payment failures spiking`, `login error after the upgrade`); fires anyway on a chat sentence
  carrying one (`the build is slow to watch`) or a `?`-ended one naming a making verb (`what does the build script do?`); waits out
  a `?`-ended symptom with no making verb and no request form (`the login is broken?`). Repeats a signal on the next prompt when
  its state file cannot be rewritten.
```

Above `cc_prompt_frame "$prompt" && exit 0`:

```text
A harness frame is not a human turn. The flush below ran on task notifications, hand-backs and Stop hook feedback, spending
the digest where nobody judged it (45 of 65 in one measured session); skipped here, it waits for the next human prompt.
The list is the shared prompt-shape block's, as in ask-ledger and code-review. Misses: a frame it does not name, which still flushes.
```

Above `scrub=$(printf '%s' "$prompt" | cc_prompt_unpaste)`:

```text
A paste is reference, as in ask-ledger and taskmaster: its verbs are not the ask, and it no longer pushes the ask out of the head.
Nothing typed beside it: the paste is the ask, read whole.
```

Above `strong='build|create|make|add|implement|develop|write|rewrite|refactor|migrate|port|fix|debug|review|audit|design|redesign|restyle|theme|style|test|deploy|ship|optimi[sz]e|speed up|scaffold|set ?up|plan|spec|integrate|automate|investigate|500s?|regress(ed|ion)?|not working'`:

```text
A question or a hands-off ask is not a work request (2026-10-13: the check fired on "I got a question, don't work on anything"
and on `?`-ended error reports); one asking for strong-tier work outside the hands-off clause (`then fix…`, not `the deploy`),
or a request form (`can you…?`), is.
```

Above `printf '%s' "$head" | grep -qiE "\b($strong|why is)\b|\b(is|are|was|were|been|went|going|get(s|ting)?|got|keeps?|kept|still|now|seems?|looks?|am|an|with|see(s|ing)?|saw|throw(s|ing|n)?|threw)\b[[:space:]]+([a-z]+[[:space:]]+)?\b(down|slow(er)?|broken|failing|fails|leak(s|ing)?|stuck|crash(es|ed|ing)?|errors?)\b|(^|[.!?;:][[:space:]]+)errors?\b" || exit 0`:

```text
A weak symptom (down, slow, broken…) counts only after a state verb: bare, it matches `scroll down` and `the meeting ran slow`.
error/crash count after a weak-tier verb (`an`, `with`, `see`, `throw` added for them) or opening a sentence (`Error: …`):
bare, they fired on `that error message in the log`; dropped entirely, `I'm getting an error` went silent.
```

Above `cc_prompt_scheduled "$prompt" "$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)" && exit 0`:

```text
A /loop or ScheduleWakeup re-fire is answered like the slash command that set it, after the flush: the payload does not mark it,
so cc_prompt_scheduled looks in the transcript for the call that scheduled it, once the check would otherwise speak.
A host /loop tick is a frame, above.
```

### The machinery refusal needs a Claude Code word (0.35.2, 2026-12-10)

- PR #333 gave the reminder template this rule (`templates-and-blocks.md`, "2026-12-06 review, WP5"; its word-start group is older, from 2026-09-15). This hook kept the old pattern, so "fix the React hook", "fix the useAuth hook", "fix the webhook handler" and "write a DB trigger" drew no check.
- Words added to #333's list, because "fix the plugin hook" and "write a Stop hook" hold none of its words: `plugin hook` and `stop hook` (adjacent: a bare Stop is English). Review added `claude hook`, `claude plugin`, `.claude/hooks`, skill-router and the remaining event names. Notification is left out: a React `Notification hook` is ordinary.
- `ctx` is the head plus the same opening with only the backtick characters removed. Reading the second alone lost a `hooks.json` that long backtick spans pushed past 400 characters, and keeping the characters split "a `Stop` hook".
- router, route and catalog are this hook's own nouns and need no such word: "fix the router hook" holds none. So "fix the API route" stays silent, as before.
- `pc_route_prompt_greps` allows four greps over the head. The refusal is still one; its follow-ups read that grep's match and `ctx`, and pick no tool.

### Text typed after the Create PR button (0.35.8, 2026-12-19)

The desktop app's Create PR button sends its steps inside `<create-pr-command>`, 519 bytes in the harness copy, so the 400 characters `head` reads were all the app's and text typed after the button was never judged: "also update the skill-router hook so it skips this" typed there still drew the command-listing line. `scrub` now runs through `cc_prompt_unbutton` before `cc_prompt_unpaste`, as the reminder template does (`templates-and-blocks.md`, "text typed after the Create PR button (L1)"). `$prompt` is untouched, so `cc_prompt_frame`, the slash-command case and `cc_prompt_scheduled` read what the host sent. Proof: `route-prompt-pins.test.sh`, "a skill-router hook fix typed after the Create PR button" stays silent, red without the pipe (57 passed, 1 failed); 58 pass, bash 3.2 too.

The button pressed alone, same day: silent. `cc_prompt_unbutton` passes a bare press through whole, so `scrub` still opens with `<create-pr-command>`, and the hook exits there. Until then the press spoke, because its "Create a pull request" step matched the strong tier: a ship request whose steps the app wrote (`gh pr create`) drew a line asking the model to weigh listed commands. The reminder hooks read the button the same way through `cc_prompt_ship_only`; this hook does not call that function, so a typed ship ask ("create a PR for this") still speaks, where a listed command can fit. A `case`, not a grep over `head`, so `pc_route_prompt_greps`' count of four is unchanged. Proof: "the Create PR button pressed alone" stays silent; the hook without the `case` line prints the catalog line for it (checked 2026-12-19 by running the edited script text through `bash -c`); 59 pass.

Review R5, same day: the bare-press `case` masked the pipe. Without `cc_prompt_unbutton`, `scrub` opens with the button and that exit silences the prompt whatever is typed after it, so both silent cases passed with the pipe removed and mutation row `route-prompt-unbutton` survived (`gate-mutations.sh --only route-prompt-unbutton`: 0 of 1 killed). The case that kills it has to speak: "work typed after the Create PR button", the button and then "also fix the React hook that refetches twice", speaks with the pipe and is silent without it (1 of 1 killed); `route-prompt-bare-button` is still killed by the bare-press case. 60 pass, bash 3.2 too.

### Design pivot re-arm (2026-12-21)

- Why: a 26-hour session that built a marketing website started before the marketplace plugins were enabled (hooks arrived 2026-12-19 15:40, correction of 2026-12-21), and replaying its prompts through today's hook showed the gap: once the first-prompt marker is spent, three later prompts judging the look draw nothing: "You are rushing to deploy, the site looks empty and generic"; "in terms of design, not quite there I think, … we also want some custom graphics, and motion"; "the font is ugly, some of it screams AI". The craft pipeline was never invoked (acme review R3, `.cc-artifacts/acme-review-2026-12-21/REVIEW.md`, a gitignored working file; counts there are the reviewer's).
- What: a prompt judging the look or asking for visual craft prints one more line per session, the same rules scoped to design and craft commands. It names no command. Its marker, `cc-route-pivot-<cksum of session_id>`, is separate from the catalog marker, swept by the same 1,440-minute TTL and claimed by the same `mkdir` (a squatting file suppresses, an unwritable TMPDIR delivers). While the catalog marker is free, a prompt passing both tests gets the general line and the pivot marker stays free, so a later look judgement still speaks. A look judgement before any work prompt gets the scoped line and leaves the catalog marker for the first work prompt. `CC_REMIND=off` and `CC_ROUTE=off` exit before either test, and so does a `?`-ended prompt with no strong verb or request form.
- The test, one grep over the head: an unambiguous look word (ugly, bland, boring, dull, cluttered, amateurish, soulless, uninspired, meh, not quite there …) after a UI noun and a copula or look verb, within 30 characters of one sentence; generic, templated or stock after a page-level noun (site, landing, hero, design, ui, layout …) with a copula, or after any UI noun with a look verb; empty, plain, sparse, flat, thin, basic, cheap, dated or off only after a look verb; "not quite there" or "not right" within 30 characters of design, ui, visuals, styling or layout; a craft ask (custom, more, new, add, want, need, polish, change … then graphics, illustrations, animations, motion, typography, fonts, imagery, icons …); polish followed by a UI noun; screams, looks or feels (like) AI or a template after a UI noun. Review fix, 2026-12-21: that last branch had no UI noun and took "reads", so "it reads a template from disk and crashes" and "this looks like a template literal bug" spoke; both are silent cases in the harness now, red against the old branch.
- Decided silent: "the CI log is ugly" (a look word counts only after a UI noun; a log is not the look); "the page is empty after login" (empty with a copula is a data bug, so it needs a look verb); "the Button component is generic now" (generic with a copula needs a page-level noun: on a component it means reusable).
- Misses: a judgement with no UI noun in the head's 400 characters ("it looks generic", "it screams AI"); "the page reads like a template"; a `?`-ended look question with no request form ("does the font look ugly?"); phrasing outside the word lists ("the hero has no personality"). Fires on: a non-visual design or a non-web font ("the API design is generic", "change the font size in the terminal"), "the docker images look dated". A false fire costs one line once per session, and the line tells the model to say nothing about commands when none fits.
- Grep budget: `pc_route_prompt_greps` allows four greps over the head. The own-output refusal (`[skill-router]`) became an alternation in the frame-word refusal; both exit 0, so their order does not matter, and it now matches in any case. The four are two refusals, the look test and the work gate. validate.sh's FAIL text and `pc_route_prompt_greps`' header still describe them as three refusals and one work gate.
- Header fix, review round 2 (2026-12-21): line 4 listed `screams AI` as a trigger, but that branch needs a UI noun first (the review fix above), so "it screams AI" is silent. It now reads `the site screams AI` and names `it screams AI` beside `it looks generic` among the misses. Behaviour and the four-grep budget are unchanged; no test reads a header.
- Proof: `scripts/smoke/prompt-route-tests.sh`. Each of the three prompts speaks the scoped line once after a first work prompt, and the next one in the same session stays silent; "fix the failing test in waitlist.ts" and "the CI log is ugly" stay silent; a pivot before any work prompt leaves the general line for the first one. 98 pass. The same harness against HEAD's hook (a `git archive` mirror): 94 pass, 4 fail, the three pivots and the before-work case. The two silent controls pass on both, since the old hook spoke at most once per session. `route-prompt-pins.test.sh`: 60 pass. Latency, 60 runs per arm under other workers' load: 16 to 56 ms per run for the old hook and the new, no difference above the noise.

## plugins/skill-router/hooks/summary.sh

Editor's note (2026-11-21, 0.34.1): the SessionEnd print of unflushed `pending_low` entries ("Low-confidence signals seen this session — consider: …") is removed, with its header clause. route.sh has written no `pending_low` since 0.34.0 (`route.test.sh` case 18 asserts it), so the block could not fire; `route.test.sh` case 18b asserts the hook prints nothing. The three `pending_low*` ledger fields stay, empty, because `scripts/turn-cost.sh --skills` still reads them from older rows. The header text below describes the hook before that change.

Editor's note (2026-10-04, card 03): route.sh's "CONTEXT KEY block" is now a one-line "Context key" comment in its main block (its text: § plugins/skill-router/hooks/route.sh, ### CONTEXT KEY).

### Header: shebang, contract and state

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH.
SessionEnd ledger + cleanup. The model-visible surfacing of low-confidence
signals happens in route-prompt.sh's next-prompt flush — SessionEnd is an
event after which no model turn exists, so the digest line printed here is
transcript residue covering only entries the flush never surfaced. The real
jobs are the surfaced.jsonl ledger append and removing the state file.
Fail-open: any error exits silently.
CC_SURFACED_LOG unset: the /config option cc_surfaced_log decides.
State: per project under CLAUDE_PLUGIN_DATA (cc_plugin_state); <root>/.claude/skill-router/ is only the fallback.
```

### Two values, two jobs: ctx_src and session_id

```text
TWO VALUES, TWO JOBS — do not collapse them.
 ctx_src   addresses the state FILE and must match route.sh's CONTEXT KEY block
           exactly, field order included. route.sh reads `.transcript_path // .session_id` and
           hashes it; this hook used to read the raw `.session_id`, so it named a
           file the writer never creates — the ledger below never got a row and
           the `rm -f` never ran. The cksum is applied to the fallback branch too,
           so there is no payload shape where the two spellings coincide.
 session_id is a RECORDED FIELD in surfaced.jsonl, never a key. It stays the raw
           session id: a reader grepping the ledger wants the id the host reports,
           not a transcript path. Same distinction hindsight/hooks/skill-use.sh
           blesses with `context-key-ok`.
Change one side of ctx_src and you must change all three (route.sh, route-prompt.sh, here).
The DIRECTORY is the same three-hook contract: all three resolve it with cc_state_root,
so the file route.sh wrote from `app/Enums` is the one found here from the repo root.
```

### A deleted cwd

```text
A cwd that no longer exists yields no root and this exits; a state file left under
the root by that session is gitignored and orphaned, not misread by the next one
(the key is per transcript).
```

### The surfaced ledger

```text
SURFACED LEDGER. Before the state file goes, append what this session's
router actually surfaced to a machine-local JSONL. This file is the only
record anywhere that a routing rule did anything: until it existed, every
argument this marketplace made about a plugin's worth was made from token
counts and trigger-phrase overlap, because there was no denominator. A rule
that surfaced nothing across N sessions is the cheapest possible retirement
argument, and that sentence was unwriteable while this line was `rm -f` alone.

It records what the router OFFERED, not what the model loaded — hence
`surfaced`, never `usage`. Nothing reads it automatically; the one reader in
this repo is `scripts/turn-cost.sh --skills`, a maintainer path that ranks
skills and never proposes a deletion. (This comment used to name
/hindsight:harvest; grep of plugins/hindsight/ finds zero references to this
ledger — that command has never read it.)
Machine-local ($HOME, never the project tree), same slug rule as
hindsight/hooks/collect.sh, fail-silent, and skipped entirely when
CC_SURFACED_LOG=off. The slug is taken from the PROJECT ROOT, not the payload cwd:
a session that ended after `cd app/Models` filed its row under a slug of its own,
so one project could split into one ledger per directory the model ended in. The only
reader (turn-cost.sh --skills) globs every slug, so the rows it already has stay
counted; they just stop multiplying.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
summary.sh — SessionEnd, fails open: appends what the router surfaced in this context to $HOME/.claude/skill-router/<root-slug>/surfaced.jsonl,
  prints the signals no prompt flushed (transcript residue: no model turn follows) and removes the context's state and dispatch files.
Off: CC_SURFACED_LOG=off skips the ledger append; unset, the /config option cc_surfaced_log decides.
Misses: a context whose payload cwd no longer exists keeps its state file, orphaned.
```

Above `pending_low: ((.pending_low // []) | map(.skill) | unique),`:

```text
SPLIT ON `flushed`, not one bucket. route-prompt.sh marks an entry
flushed only when it actually printed the digest to the model, so
collapsing both states into `pending_low` made "accumulated but
never shown" indistinguishable from "surfaced" — and that is the
exact number the turn-cost --skills queue ranks skills by. Measured before
this fix: four skills read 47 pending_low across 17 local sessions
with 0 fired, and nothing could say whether any reached the model.
`pending_low` is kept as the union so an older reader keeps working.
```

## plugins/skill-router/hooks/prime.sh

Editor's note (2026-10-04, card 03): `scripts/generate.sh:216-221` below is stale — the chassis dispatch is now the `case` in `render_chassis` (generate.sh:288-297 on this date), and it renders three chassis types plus `optout`, not four. The rows "PHP side" and "JS side" name skills (plain php, react) that this file no longer primes.

### Header: shebang and contract

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH.
SessionStart primer. Sniffs the repo's manifests directly and injects a
one-line index of the skills relevant to this stack, filtered to installed
plugins. Does NOT read stack-scan — that is a conversational skill with no
persisted output a hook could read. Fail-open: any error exits silently.
```

### Header: manifests are read at the project root

```text
MANIFESTS ARE READ AT THE PROJECT ROOT (0.20.0), through the shared `cc_state_root`
block below — the same root route.sh reads its stack markers at. The payload cwd follows
the model's `cd` (rationale/2026-09-25-session-plugin-usage-review.md, finding 2), and
SessionStart fires again on resume and compact, so a session compacted while `cd`-ed
into `app/Enums` was re-primed from THAT directory: no composer.json there, and the
index dropped laravel-best-practices mid-session. Same trade route.sh states: a session
started inside a monorepo workspace used to be primed from that workspace's manifests
and is now primed from the repo root's.
```

### Header: two callers, one table

```text
TWO CALLERS, ONE TABLE. The evidence rows live in `sr_repo_skills` below, and
hooks/subagent-skills.sh SOURCES this file to call it: a subagent is handed the skills
its frontmatter declares only where these same rows find the stack. The rows stay in
THIS file because two gates read them here by path — pc_prime_coverage and
validate.sh's skill-resolution loop both grep prime.sh for `add <skill>` — so moving
them to a separate library would blind both. The hook body at the bottom runs only
when the file is executed; a caller that sources it gets the functions and nothing else.
```

### has, has_dir and dep

```text
Bounded checks against $SR_ROOT — maxdepth caps cost, -print -quit stops at the first hit.
$1 manifest, $2 ERE — a dependency-name match, not a substring anywhere
```

### sr_repo_skills and the skill map it mirrors

```text
sr_repo_skills <project-root> — calls `add <skill> <owning_plugin>` once per row whose
evidence holds. `add` is the CALLER's: the hook body below filters it to installed
plugins and dedups; subagent-skills.sh records the pair and intersects it with an
agent's declared list.

Rows below mirror coding-entry/references/skill-map.md, which is the documented
manifest-shaped map. Keep the two in step; skill-map.md's own header warns that
"two copies of one matcher guarantees that one goes stale", and this file WAS the
unacknowledged third copy. Generating this table from that file is the follow-up
(it needs a fifth chassis type — scripts/generate.sh:216-221 dispatches four and
dies on anything else), so until then the comment is the only thing holding them
together, which is a `recorded` tier and stated as such.
```

### The rows

```text
PHP side. laravel and plain php are stack-EXCLUSIVE per skill-map.md — a Laravel
rules.tsv applies via its `!composer.json~laravel/framework` markers.
JS side. react-native and react are exclusive the same way.
next and vite: declared in skill-map.md's Frontend table since it was written and
absent here, so a Next + Vite + Tailwind repo was primed with package-hygiene,
a11y-audit and tailwind-best-practices and told nothing about the two skills whose
whole subject is those two tools. pc_prime_coverage only checks this file against
the map, never the map against this file, so the gap was structurally invisible.
NOT exclusive of each other: a Next app can carry vite for its test runner, and both
skills are wanted then.
Tailwind requires an actual Tailwind signal. This line previously read
grep -qE '"(react|vue|@?tailwind)' — so ANY React or Vue dependency asserted
tailwind-best-practices on a repo with no Tailwind in it. That is the falsehood
this card exists to remove: it was emitted in the session's FIRST line, and every
blocking gate passed it, because no gate reads this map.
The two rows skill-map.md declared and this file never primed — both were standing
`map-unprimed` WARNs from pc_prime_coverage, and both are file-presence sniffs of the
same shape as the rows above. LIMITATION: `.github/workflows/` is the GitHub signal
only, so a GitLab, CircleCI, Jenkins or Buildkite pipeline primes nothing; and the
MariaDB sniff reads the two canonical compose filenames at the repo root, so a
`.yaml` spelling, a compose file in a subdirectory, or a MariaDB reached over the
network is missed — the same known misses rules.tsv's mariadb rows carry.
```

### The hook body: the plugins directory

```text
Both the flat and the versioned-cache layouts — see hooks/plugins-dir.sh.
```

### 0.26.0: the shadow line

```text
The prime line is qualified (plugin:skill). When <root>/.claude/skills/<bare>/SKILL.md
exists for a primed skill — Laravel Boost ships laravel-best-practices,
testing-best-practices and inertia-react-development there — one extra line names the
collision: a bare name loads that copy, a different file. Ours carries rules Boost's
does not (Inertia v3's Page.layout = [X] would have saved one session a three-round
bundle detour). Renaming our skills was rejected: the qualified name fixes it without
breaking references. A shadow in ~/.claude/skills is not checked.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
prime.sh — SessionStart, fails open: prints one line naming, as plugin:skill, the skills whose sr_repo_skills rows hold at the project
  root, filtered to installed plugins, and one more naming any the project shadows with its own .claude/skills/<name>/SKILL.md.
  Sourced (subagent-skills.sh), it only defines functions, sr_repo_skills and cc_state_root among them.
Misses: a CI other than GitHub Actions; a MariaDB outside an image line of a root docker-compose.yml or compose.yml (a single-quoted or variable image value, a .yaml spelling,
  a subdirectory, a networked server); a workspace's own manifests, read at the repo root instead; a shadowing skill in ~/.claude/skills.
```

Above `sr_repo_skills() {`:

```text
sr_repo_skills <project-root> calls the caller's `add <skill> <owning_plugin>` once per row whose evidence holds.
The rows stay in this file, where pc_prime_coverage and validate.sh read them by path, and mirror coding-entry/references/skill-map.md.
```

Above `skills=""; shadowed=""`:

```text
Qualified names: a bare `Skill("testing-best-practices")` loaded a project's own .claude/skills copy of the same name
(Laravel Boost ships several), so the plugin's file never reached the session. A shadowed name draws one more line.
```

## plugins/skill-router/hooks/compact-capsule.sh

**2026-12-10, 0.35.4 (backlog F50, WP12).** The run and its locks come from task-runner's `run-state.sh` (`templates/blocks/run-state.md`), else from the files. A run that is not live is named with what it is rather than left out: a resumed session can hold a new id, and the notice is advisory. `--run-state` prints the script's lines for `hooks/compact.ts`, so the resolver is written once.

Editor's note (2026-11-21, 0.34.1): the run line said "the completion gate still requires a recorded behavioral-gate pass". task-runner registers no Stop hook; the only enforcer is candor's `hooks/gate.sh` clause 4, which `TASK_RUNNER_STOP_GATE=off` turns off. The line now names candor's Stop hook and says it applies only when candor is installed, as task-runner's own `task-execution` skill words it. It is printed unconditionally rather than gated on `pr_plugin_installed candor`, because the requirement is still task-runner's rule (`commands/run.md` step 4) without candor.

### Header: shebang and what it re-states

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH.

SessionStart, matcher `compact` ONLY. After a compaction, re-states the task
state that lives on disk and that the summary may have dropped: the arc phase
sentinel, a registered task-runner run and its scope lock, and any open
taskmaster ledgers. Every one of those files survives compaction; what does not
survive is the model's knowledge that they exist, so it never thinks to look.
approaches/hooks/compact-recovery.sh solves this for ONE ledger (its own
deliberation marker) and this hook covers the rest; it deliberately does not
mention that marker, so a session with both installed hears each once.
```

### Header: why SessionStart and not PreCompact

```text
WHY SessionStart AND NOT PreCompact. PreCompact stdout goes to the debug log and
never reaches the model — the documented context-injecting events are
UserPromptSubmit, UserPromptExpansion, SessionStart and PostModelSwitch. So the
capsule cannot be planted before the summary; it is re-asserted after it, once.
```

### Header: why skill-router, and the cost

```text
WHY skill-router. It already owns the SessionStart catalog and the per-session
routing state, and it is the plugin most bundles share, so the capsule fires in
the most installs for the fewest declarations.

COST. Matcher `compact` — silent on startup, resume, clear and fork, so the
always-on budget reads 0 (context-budget.sh drives SessionStart with
source=startup). A session that compacts pays one short block per compaction,
and only when at least one ledger exists.
```

### Header: the measurement rider

```text
MEASUREMENT RIDER. The phase sentinel records the session_id that wrote it and
the payload carries the session_id after compaction. Whether those match is the
open question in rationale/collective-taskforce-backlog.md #6 (two shipped
mechanisms key on it). Each firing appends one line to
.claude/skill-router/compact-log.jsonl saying whether they matched. Standing:
recorded — nothing reads it yet; it exists so the answer accrues on real
sessions instead of waiting for a probe that has not been run in 25 days.
The log lives per project under CLAUDE_PLUGIN_DATA (cc_plugin_state); <root>/.claude/skill-router/ is only the fallback.
```

2026-11-12 (0.31.1): each session now writes its own sentinel,
`.claude/cc-phase/<session>.json` (taskmaster 0.56.0), and the capsule reports only the
payload session's. The rider now logs whenever any sentinel is under `.claude/cc-phase/`,
before the capsule decides whether it has anything to print: `true` when one is keyed by the
payload's session_id, `false` when none is (the id changed across the compaction, or every
file is another session's). The question it measures matters more now: if the id does not
survive a compaction, the session loses its own phase. Before, it logged only when the
capsule printed, and "declared by another session" was one of the lines it printed.

### Header: limitation

```text
LIMITATION (honest scope):
  - Advisory. SessionStart stdout informs a turn; it cannot block one.
  - Names the files and their headline fields; the reasoning behind a phase or a
    card lives in the summarized transcript and no hook can pull it back.
  - Cannot tell a live ledger from a stale one. It prints the sentinel's own
    started_at and defers to each owner's TTL (taskmaster's reminder hook
    unlinks a sentinel older than its cc_phase_ttl_min).
  - Knows the ledgers it names. A plugin that keeps state elsewhere is invisible
    here — add its path to this file, which is why the list is short and literal.
```

### The project root

```text
Every ledger below lives at the PROJECT root. Read under the payload cwd, a
compaction after `cd app/Models` would find none of them and stay silent while a
run, a scope lock and a phase sentinel sat two levels up (review finding 2 measured
that drift, rationale/2026-09-25-session-plugin-usage-review.md).
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
compact-capsule.sh — SessionStart (matcher compact), fails open: lists the task state on disk at the project root a compaction summary
  may drop (phase sentinel, task-runner run and scope lock, taskmaster ledgers) and logs whether the sentinel's session_id is the payload's.
Misses: whether a ledger is still live (it prints the sentinel's started_at; each owner's TTL decides); state a plugin keeps outside the
  paths named here; the reasoning behind a phase or a card. Advisory: it cannot block a turn.
```

## plugins/skill-router/hooks/subagent-skills.sh

### Header: shebang and contract

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH.
SubagentStart: hand a plugin subagent the Read paths of the skills its own frontmatter
declares in `bestpractices-skill:`, kept to the ones THIS project's stack uses. One
`hookSpecificOutput.additionalContext`, a few hundred characters: an instruction line and
one absolute SKILL.md path per kept skill. The body is NOT injected — the agent Reads it.
```

### Header: why

```text
WHY. `bestpractices-skill:` is this marketplace's own frontmatter key; Claude Code does
nothing with it. Only task-runner's dispatcher turns it into Read paths, so an agent
spawned any other way starts with no rubric. Measured 2026-09-25
(rationale/2026-09-25-session-plugin-usage-review.md, finding 6): three ad-hoc
`ui-ux:ui-ux-reviewer` spawns made 95-101 Read/Grep/Glob calls each and read ZERO
SKILL.md files, while task-runner-dispatched workers in another session read them 156+
times. The host's `skills:` preload was the other fix and was rejected for these lists:
it is stack-blind, so frontend-reviewer in a Laravel/Inertia repo would carry the React
Native and Next.js bodies (~4.4k tokens) on every spawn. Only the stack-independent
`ui-ux:a11y-audit` is preloaded that way.
```

### Header: the filter

```text
THE FILTER is prime.sh's own evidence table (`sr_repo_skills`, sourced from that file so
the SessionStart index and this hook cannot disagree about what the stack is), read at
the project root through `cc_state_root` — which prime.sh defines — so a spawn from a
model `cd`-ed into a subdirectory sees the same stack. A declared skill is kept only when
a row there finds its evidence AND its owning plugin is installed AND its SKILL.md exists.
Declared order is kept. A skill the agent already preloads through the host's `skills:`
key is dropped — its body is in context before this line arrives.
```

### Header: off switches and the silent cases

```text
OFF SWITCHES: CC_SUBAGENT_SKILLS=off silences this hook alone; CC_REMIND=off does too.
CC_SUBAGENT_SKILLS / CC_REMIND unset: the /config options cc_subagent_skills / cc_remind decide.
SILENT also when: the agent type is not plugin-scoped (`Explore`, `general-purpose`, a
project agent), its plugin is not in this marketplace's install root or is disabled, the
definition has no `bestpractices-skill:`, nothing declared matches the stack, or jq is
missing. No marker file: the host itself re-injects a SubagentStart context only when
the subagent's context no longer holds the earlier copy (docs, hooks § SubagentStart,
read 2026-09-25), so a resumed agent does not pay twice.
```

### Header: cost

```text
COST. Every plugin-scoped spawn (the hooks.json matcher keeps built-in agents out) runs
one jq read, one awk over the agent file and, when a list exists, prime.sh's evidence
rows: manifest greps plus up to ten `find -maxdepth 3 -print -quit` calls — measured
200-265 ms per spawn on two real Laravel/Inertia repos with 282 MB and 422 MB of
node_modules (2026-09-25). The output is capped at CAP characters, about 600 in practice;
a path past the cap is dropped whole, never cut mid-path.
`scripts/context-budget.sh` executes SessionStart, UserPromptSubmit and Pre/PostToolUse
hooks only, so this channel is NOT metered there.
```

### Header: limitations

```text
LIMITATIONS, stated rather than implied:
  - A declared skill prime.sh has NO evidence row for (motion-best-practices,
    security-review, performance-tuning, observability-design) is never injected: no
    manifest can say it applies, and an unconditional Read is the stack-blind cost this
    hook exists to avoid. Those agents get what their own body text tells them, as before.
  - The filter inherits prime.sh's misses: a11y-audit is evidenced by a .tsx/.jsx file
    within three levels of the root, so a11y-engineer in a Vue- or Blade-only repo is
    told nothing; devops-practices needs `.github/workflows/`; a monorepo whose manifests
    sit in a workspace below the root reads as having none.
  - Advisory: additionalContext cannot make the agent Read. Probed ONCE live (CLI
    2.1.282, haiku, --plugin-dir, a Laravel/Inertia repo): web-dev:frontend-reviewer
    received exactly the inertia and vite paths, as "SubagentStart hook additional
    context" in its own transcript, and quoted them back. Whether an agent then READS
    them on a real task is unmeasured.
  - "This marketplace" means the plugins root resolved from this hook's own
    CLAUDE_PLUGIN_ROOT (hooks/plugins-dir.sh). Another marketplace's plugin with the
    same name as one here is resolved against this one's definition.
```

### No plugins root

```text
No root, no path to name: unlike route.sh's fire-if-uncertain, silence is the only
honest output here.
```

### Finding the agent definition

```text
The host reports the frontmatter `name`, not the filename; they agree across this
marketplace today, and the scan covers the day one does not.
```

### Reading the frontmatter

```text
Frontmatter only — the same read validate.sh's stack-authoring guard uses. `skills:`
is read inline (`[a, b]` or `a, b`) and as a block list; a plugin prefix is dropped.
```

### 0.26.0: generic dispatches and surface skills

```text
SubagentStart path injection was the one channel that worked (~92% of injected
paths read), but its matcher skipped general-purpose and claude agents, which built
money and role features with no stack skills. Probed on the real host (CLI 2.1.299):
at SubagentStart the dispatch prompt is nowhere on disk, so the hook also runs on
PreToolUse(Agent|Task), prints nothing there, and records the file kinds the prompt
names in dispatch-<ctx>.tsv. A generic agent gets the primed skills as Read paths
when its dispatch named a repo file. Surface skills (vite, sql/mariadb,
package-hygiene, docker, ci) ride only a dispatch naming their file kind — vite was
injected 20 times and read twice — except for an agent whose whole list is surface
skills (database-engineer keeps sql). Misses: dispatches within 120 s share one
record; an Agent call held longer than that for approval reads as naming nothing.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
subagent-skills.sh — SubagentStart for a plugin-scoped agent, fails open: hands it the absolute SKILL.md Read paths of the skills its
  bestpractices-skill: frontmatter declares and prime.sh's rows find at the project root, owner installed, minus its skills: preloads.
  A general-purpose or claude agent gets every skill prime.sh's rows find, when its dispatch named a repo file. PreToolUse on the Agent
  call records what the dispatch named, since nothing on disk holds the prompt at SubagentStart; a surface skill (Vite, SQL, manifests,
  Docker, CI) rides only a dispatch naming its file kind, unless the agent declares nothing else.
Off: CC_SUBAGENT_SKILLS=off (this hook) or CC_REMIND=off (every advisory nudge); unset, the /config options cc_subagent_skills / cc_remind decide.
Misses: a declared skill with no prime.sh row (motion-best-practices, security-review, performance-tuning, observability-design) and
  prime.sh's own misses; a path past the CAP-character output. Advisory: it cannot make the agent Read. Another marketplace's plugin of
  the same name resolves against this one's definition. Dispatches of one agent type within DISPATCH_TTL seconds share one record, so
  a parallel fan-out is judged as a whole; a dispatch whose Agent call waits longer than that for approval reads as naming nothing;
  a file named without a path-shaped word (a migration described, not named) does not count.
```

Above `ctx=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null)`:

```text
The parent's transcript in both events (measured, CLI 2.1.299), hashed as route.sh hashes its context key.
```

## plugins/skill-router/hooks/skills-used.sh

### Why it exists

The person asked for a line like "skills used: xxx" after each reply (2026-12-22). They are
measuring whether this marketplace's skills get loaded at all: a review had found skills listed
for a whole build and never loaded. So the line must say what loaded in THIS reply, and only
what loaded. A Stop hook was chosen over a mod because a mod draws only in the terminal, and
session-hud (the mod that shows usage) cannot run beside Code Mode, which hooks every tool call.

### What counts as a load

- A `Skill` tool_use whose tool_result is not `is_error: true`. Failures are real: the
  transcripts of 2026-12-20 hold `Unknown skill: design` and a `disable-model-invocation` refusal.
- A `Read` tool_use of a path ending `/SKILL.md` that did not fail. Code Mode records
  `tools.Skill`, `tools.Read` and `file(p).text()` as virtual tool_use entries
  (`isVirtual: true`, id `repl_…`) in the same transcript, so one reader serves both modes.
- Path to name: `…/plugins/cache/<marketplace>/<plugin>/<version>/skills/<skill>/SKILL.md` →
  `<plugin>:<skill>`; `…/.claude/skills/<name>/SKILL.md` (project or user skill) → `<name>`;
  `…/plugins/<plugin>/skills/<skill>/SKILL.md` (a checkout, or the marketplaces clone) →
  `<plugin>:<skill>`; any other `…/skills/<name>/SKILL.md` → `<name>`. A `--plugin-dir` plugin
  outside a `plugins/` directory therefore shows its bare skill name.
- Not counted: a SKILL.md read through Bash (`cat`, `sed`) or Grep, since a command naming the
  file does not prove it was read; a skill started by a slash command the person typed, which is
  recorded as `<command-name>` text, not a tool call (commands and skills share that form, so the
  line cannot tell them apart); a `references/` file.

### The span: since the previous stop

The span opens after the later of the last `system`/`stop_hook_summary` entry and the last
real prompt. A real prompt is a `user` entry that is not `isMeta` (skill bodies, "Stop hook
feedback:", peer hand-backs), not `isCompactSummary`, not `isSidechain`, and carries no
`tool_result`. Queued messages and task notifications are `attachment` entries, so they open
nothing. The host writes the stop summary after the Stop hooks finish (it holds their
durations), so the current stop's summary is not yet on disk while this hook reads.

Why the stop summary and not only the prompt: a turn another Stop hook sends back stops twice,
and a turn a task notification starts has no new prompt. Keyed on the prompt alone, both would
print loads a line already reported. Keyed on the stop, each load is reported once, by the first
stop after it. A sent-back turn can therefore show two lines: the first stop's, and the second
stop's when something loaded after the send-back. A turn the person interrupted (Esc) has no
stop, so the next prompt opens the span and the interrupted turn's loads are never listed.

Speed: grep keeps only stop-summary and user lines that are neither a tool_result nor meta
before jq parses any, and jq reads the last 1,000 of those (the 45 MB transcript below held 25). Then grep keeps only the span's lines naming `Skill`,
`SKILL.md` or `is_error`. Measured 2026-12-22: 94 ms on a 45 MB, 10,529-line live coordinator
transcript, under 20 ms on 14-17 MB ones; the harness's 30,000-line case stays under its bound.

### Subagents: shown apart

Choice: subagent loads are listed after the main thread's, as `(+ subagents: …)`, not dropped.
The measurement this serves is about builds, and builds run in workers: task-runner and
general-purpose agents are told to Read SKILL.md paths (subagent-skills.sh hands them over).
Dropping their loads would print nothing for exactly the run the review found wanting.
Keeping them apart says which thread loaded what.

Since 2.1.x each subagent writes `<transcript minus .jsonl>/subagents/agent-<id>.jsonl`, every
entry `isSidechain: true`. The hook picks files changed within the span (`find -mmin`, from
the span's start stamp plus two minutes) and keeps entries stamped at or after the span's start.
So a background agent still running at this stop has its later loads listed by the next stop. An
`isSidechain` entry inside the main file (the older layout) counts as a subagent's too. When the
main thread loaded nothing but a subagent did, the line reads `skills used: none (+ subagents: …)`.

### Output channel

`{"systemMessage": "…"}` on stdout, exit 0, no `decision`. Live check 2026-12-22, CLI 2.1.355,
`claude -p --plugin-dir plugins/skill-router --setting-sources project` in a scratch repo with
one project skill, three turns. (1) A Skill call: the hook returned
`{"systemMessage":"skills used: hello-probe"}` and the host wrote a `hook_system_message`
attachment, `hookEvent: "Stop"`, with that text, the attachment the CLI shows the person.
(2) A Read of that SKILL.md gave the same line. (3) A turn with no tool printed nothing.
The desktop app was not checked: that it shows a Stop systemMessage is inferred from the
host's hooks contract, not seen.

### Off switches

`CC_SKILLS_USED=off`, or the `cc_skills_used` /config option, which the variable overrides.
`CC_SKILLS_USED=always` also prints `skills used: none` when nothing loaded, since a silent
line cannot be told from a broken hook. `CC_REMIND=off` does not mute it. That switch mutes
reminders, guidance added to the model's context, and this line reaches only the person and
changes nothing the model does. No house rule says otherwise: `CC_REMIND` is read per hook, and
the report-only hooks (summary.sh's ledger, all-plugins' hint) do not read it either.

### Limits

- "Used" means loaded, not followed. No transcript shows whether the model obeyed the body.
- One skill named two ways (`grill` through Skill, `taskmaster:grill` from a path) is listed twice.
- A transcript torn mid-line skips that line; a missing transcript or jq prints nothing.
- No stop summary or real prompt among the last 1,000 candidate lines (none in a transcript
  that has neither): the hook reads the whole file and can list an earlier turn's loads.

## plugins/skill-router/hooks/plugins-dir.sh

Editor's note (2026-10-04, card 03): route-prompt.sh no longer sources this file or builds a catalog; its callers are route.sh, prime.sh and subagent-skills.sh.

### Header: what it is and why it exists

```text
Layout-agnostic resolution of the installed-plugins root. Sourced by prime.sh,
route.sh and route-prompt.sh — the three hooks that need to see SIBLING plugins.
Not executable and has no shebang: it is only ever sourced.

WHY THIS EXISTS. All three hooks used `dirname "$CLAUDE_PLUGIN_ROOT"`, which is
the plugins root only under a FLAT layout (`<plugins>/<plugin>`). A real install
is VERSIONED (`<marketplace>/<plugin>/<version>`), so dirname landed on
`<marketplace>/<plugin>`, whose only children are version directories. Every
`[ -d "$plugins_dir/<sibling>" ]` check then reported the sibling missing, the
installed-filter suppressed every rule, and `route-prompt.sh`'s catalog glob
matched nothing — the router was silent on every real install. The smoke
fixtures build a flat layout by construction, so CI stayed green throughout.
Both layouts are now resolved, and `versioned-layout-tests.sh` runs the whole
suite a second time against a versioned fixture so this cannot regress silently.
```

### Header: detection is one rule

```text
DETECTION IS ONE RULE: `CLAUDE_PLUGIN_ROOT`'s basename is version-shaped
(`0.10.0`, `v1.2`, `2`) → versioned, the root is two levels up; anything else →
flat, one level up. It needs neither a plugin.json nor a probe of sibling
directories, so it holds on a partially populated cache and on a checkout whose
siblings are bare directories. No plugin is named like a bare version number.
```

### Header: residual — the version pr_plugin_root picks

```text
RESIDUAL, stated rather than implied: the cache keeps every version ever
installed (6 of skill-router on the machine this was found on) and nothing on
disk marks which one is enabled. `pr_plugin_root` returns the highest version it
can order, which is a guess — a good one, and the callers only use it to name a
path they have already confirmed exists. It is not a claim about which version
Claude Code loaded.
```

### pr_resolve_plugins_dir

```text
Empty PLUGINS_DIR is the fire-if-uncertain case every caller already handles:
route.sh and prime.sh surface the skill anyway, route-prompt.sh skips its
catalog. Both are the safe direction for their respective jobs.
Version-shaped: reject anything with a character a version cannot carry,
so a plugin named `2fa-helper` stays on the flat branch.
```

### pr_load_enabled: enablement

```text
---- enablement -------------------------------------------------------------
WHY THIS EXISTS. pr_plugin_roots walks every directory under PLUGINS_DIR. On a
real install that root is the versioned CACHE, which keeps every plugin ever
installed — including plugins later dropped from the marketplace and bundles the
user switched off. Version dedup ran on that list and the stack filter ran on it;
enablement never did. So route-prompt.sh's catalog advertised commands that
cannot be invoked, at the exact surface where the model picks a tool. Measured on
the machine this was found on: 20 of 108 advertised commands were unreachable,
16 of them owned by plugins no longer present in marketplace.json.

FAIL OPEN, deliberately, and it is the same bias the rest of this file declares.
PR_ENABLED stays EMPTY whenever enablement cannot be read — jq absent, no
settings file, no enabledPlugins key — and an empty set filters nothing, which is
byte-for-byte the previous behaviour. Only a plugin we can positively prove is
not enabled gets suppressed.

LAYERS. enabledPlugins is settable at user and project scope, so the set is the
UNION of every file readable here. Reading one layer would suppress plugins that
another layer legitimately enables. A key is `<name>@<marketplace>`; the
marketplace half is dropped because every consumer here addresses plugins by
bare name.

HONEST LIMIT, stated rather than implied: managed-policy settings are not read.
On a fleet that enables plugins ONLY through managed policy, some other layer
will usually still list something, and those policy-enabled plugins would then be
filtered out. That is the one case where this can suppress a live plugin, and it
is why the union above is as wide as it is.
```

### pr_load_enabled: the scope guard

```text
SCOPE GUARD, and it is the whole reason this is safe. `enabledPlugins`
describes the user's OWN install and nothing else. PLUGINS_DIR is not always
that tree: smoke harnesses build scratch roots under $TMPDIR, a vendored
checkout resolves here, and so does a second marketplace. Against those trees
the enabled set is not an authority, and applying it suppressed every row —
which is exactly how this was caught, by versioned-layout-tests.sh and
route-marker-tests.sh going red the first time the filter shipped without
this guard.

So the settings under <config> govern only trees UNDER <config>. Anything
else falls back to the undeterminable path and keeps every plugin, which is
the previous behaviour. A name-overlap heuristic was tried first and is not
enough: a scratch tree that happens to contain one real plugin name would
activate the filter and then suppress every fixture-only sibling.
```

### pr_plugin_installed: fire-if-uncertain

```text
"Fire-if-uncertain" is the router's declared bias: a nudge toward a plugin that
turns out to be absent costs one line; a suppressed nudge costs the whole point
of the router, which is exactly the failure this file was written for.
```

### pr_plugin_root

```text
$1 owning_plugin → prints that plugin's CONTENT root (the directory holding
skills/, commands/, agents/), or nothing. Under the versioned layout that is one
level deeper than the plugin directory, which is why callers cannot just join
paths onto PLUGINS_DIR themselves.
Highest version wins. `sort -V` is not POSIX and is absent on some BSD
userlands; a lexical sort can pick 0.9.0 over 0.10.0, which is a valid
installed version and a worse guess, never a broken path.
```

### pr_plugin_roots

```text
Exactly one line per plugin whatever the layout — a versioned cache holding six
releases of one plugin must not put six copies of its commands in a catalog.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
plugins-dir.sh — sourced, never run, by route.sh, prime.sh and subagent-skills.sh: resolves the installed-plugins root from CLAUDE_PLUGIN_ROOT
  under a flat (<plugins>/<plugin>) or versioned (<marketplace>/<plugin>/<version>) layout, and which plugins there are installed and enabled.
Misses: managed-policy settings (a plugin enabled only there is filtered out once another layer enables any plugin); pr_plugin_root's
  version is the highest it can order, not necessarily the one Claude Code loaded.
```

### Precedence, not a union (2026-12-10, R333-res)

`enabledPlugins` was unioned over the layers, so a user-scope `true` outlived a project's `false`. The files are now merged per `name@marketplace`, later wins: user, project, local, managed. A bare name is on when any of its marketplaces is. An off with nothing on anywhere used to leave the list empty, which filters nothing: `PR_DISABLED` holds those names. `pr_managed_settings` is a function so the harness can replace it.

## plugins/skill-router/scripts/__tests__/route.test.sh

### Header

```text
Author-time tests for hooks/route.sh — the PostToolUse file router — and for the
state-root contract it shares with route-prompt.sh (flush) and summary.sh (ledger).

Drives the hooks with host-shaped payloads (tool_name, session_id, transcript_path,
cwd, tool_input) against temp GIT repos, because both halves of 0.20.0 depend on one:
a Bash write routes only under the project root, and the project root is the git
toplevel (rationale/2026-09-25-session-plugin-usage-review.md, findings 1 and 2).
Every Bash case RUNS its command first, in the payload cwd — PostToolUse fires after
the tool, and the hook reads the file the command left on disk.

Asserts: a heredoc write routes the same skills an Edit of that file does, and its
content signal reaches pending_low; a Bash call with no write target, with a target
that is missing afterwards, or with a target outside the root is silent and creates
no state; a payload cwd in a subdirectory keeps state at the repo root, leaves no
`.claude/` in the subdirectory, and still matches `**/app/**` and reads the root's
manifest; directory globs match the ROOT-relative path; the per-signal one-shot holds
across an Edit then a Bash write; one envelope per call; the 8-target cap; CC_REMIND.
This session exports it, pointing at the marketplace repo; cc_state_root honours it
outside git, so a stray value would make a fixture look like part of this repo.
```

### The 2026-09-26 routing review cases

```text
---- routing review 2026-09-26: content+high inline, wrong-route fixes, new rows, and the
     Bash `command` signal. Every case uses its own transcript unless it tests the
     one-shot, so a skill fired by an earlier case cannot mask a later one.
```

### Case 28, 2026-12-10

The 2026-12-02 landing-page run never loaded `ui-ux:motion-best-practices`: its CSS held only `transition:` declarations (one broken after the colon) and its script `sg.animate(` with the array on the next line. Both shapes are cases. Against the 0.35.2 rules every positive case but `@keyframes` fails; that one already routed and is kept as a guard. A prompt saying "animate" about a chart has no case: `route-prompt.sh` reads no rules, so one could not fail. The review of PR #380 dropped `duration-N` (a `transition-colors duration-200` hover drew the skill) and tightened the declaration branch against four shapes that declare no CSS, cases d1 to d4.

### Case 30 and the hero row, 2026-12-21

rules.tsv has no section here; its rows' history sits with the case that proves them, as case 28's does. Four fresh Opus 5.5 `claude -p` sessions with the branch plugins loaded built "a single-page landing, marketable, with motion design" and made 0 Skill calls, drawing no art beyond CSS/SVG, even after asset-sourcing's description named landing pages and hero art (transcripts `~/.claude/projects/-tmp-landing-test-run-{1..4}/`). Prompt-shaped routing is model judgment here by design, so the new row keys on what the build writes: a content row matching an id, class or className value holding the word `hero`, routed to craft-layer's asset-sourcing, whose "Render it" lane renders hero art with headless Blender. It is the fifth craft-layer skill with a row.

The marker had to be one `@path` ERE. marker_ok returns on the first decisive alternative and `@base`/`@path` are always decisive, so "a markup extension" and "not under dist/, build/, .next/, .astro/" cannot be two alternatives ANDed; the ERE spells a path segment that is none of those four, then a .html/.astro/.jsx/.tsx/.vue/.svelte basename. Proof: `route.test.sh` case 30, 304 pass. Without the row (a mirror of `plugins/` with only that row removed) 301 pass, 3 fail: the three positives (index.html, a .tsx, an .astro). With no marker, the .css whose comment quotes the markup and dist/index.html fail; with only the directory half the .css fails; with only the extension half dist/index.html fails. Misses: a `<Hero>` component, Astro's `class:list`, Svelte's `class:hero`, a value after a `${…}` in a JSX template literal, .blade.php and .erb templates, and build directories outside the four unless git ignores them. Whether the model then loads the skill and renders is `recorded`, not measured.

Removed the same day. Two more fresh sessions with the row loaded got the line after their index.html Write and did not load the skill (`~/.claude/projects/-tmp-landing-test-run-{5,6}/`). A "load this skill" line names no fact the model lacks, so craft-layer's own `hooks/render-nudge.sh` replaced it: the same hero ERE, plus a check that the file holds no art and that find-blender.sh finds Blender, and a message naming the Blender path and the commands (plugin-craft-layer.md § plugins/craft-layer/hooks/render-nudge.sh). The row, case 30 and the rules.tsv comment mention went, so the count is back to four; two nudges on one write would be noise.

## plugins/skill-router/scripts/__tests__/compact-capsule.test.sh

### Header

```text
Author-time tests for hooks/compact-capsule.sh — the SessionStart(compact)
capsule that re-states on-disk task state after a compaction.

Drives the hook with the payload shape the host sends on SessionStart
(session_id, cwd, source) and asserts: silent on every non-compact source,
silent when no ledger exists, names each ledger it knows with its file path,
says whether the phase sentinel was written by this session, appends one
measurement line per firing, fails open on malformed ledgers, and — with the payload
cwd in a SUBDIRECTORY of a git repo — still reads the ledgers at the repo root and
writes nothing into the subdirectory.
This session exports it (pointing at the marketplace repo); cc_state_root honours it
outside git, so the harness must not inherit it.
```

## plugins/skill-router/scripts/__tests__/subagent-skills.test.sh

### Header

```text
Author-time tests for hooks/subagent-skills.sh — the SubagentStart hook that hands a
plugin subagent the Read paths of its declared `bestpractices-skill:` list, filtered to
this project's stack by prime.sh's evidence rows — and for prime.sh reading manifests
at the project root rather than the payload cwd (0.20.0).

Runs the REAL hooks against a FAKE installed marketplace: the versioned cache layout a
real install uses (`<cache>/<marketplace>/<plugin>/<version>/`), holding the real agent
files of web-dev, laravel, ui-ux and code-review (their frontmatter is what is under
test) and a stub SKILL.md for every skill those plugins ship. CLAUDE_PLUGIN_ROOT points
into that cache, which is all hooks/plugins-dir.sh reads to find the siblings.
Payload shape per the hooks docs § SubagentStart (session_id, transcript_path, cwd,
hook_event_name, agent_id, agent_type), agent_type plugin-scoped (`web-dev:frontend-reviewer`).

Asserts: a Laravel/Inertia repo gives frontend-reviewer inertia (plus vite when
package.json declares it) and never react-native or nextjs; a Next.js repo gives it
nextjs; a declared skill whose plugin is absent is dropped; a skill the agent preloads
via `skills:` is dropped; an agent without the field, a built-in or unknown agent type,
and both off switches are silent; a subdirectory cwd gives the same output as the root;
the output is one SubagentStart envelope under the byte cap, paths whole; and prime.sh
primes the same line from a subdirectory as from the root.
This session exports it, pointing at the marketplace repo; cc_state_root honours it
outside git, so a stray value would make a fixture look like part of this repo.
```

### Section banners

```text
--- fake installed marketplace ------------------------------------------------------
--- fixture repos -------------------------------------------------------------------
--- drivers ---------------------------------------------------------------------------
```

## plugins/skill-router/scripts/__tests__/skills-used.test.sh

Runs hooks/skills-used.sh on transcripts built line by line in the shape 2.1.353 writes:
Code Mode's virtual Skill and Read calls (`isVirtual`, `repl_…` ids), a model-issued call
with a text block first, tool_results with `is_error`, `stop_hook_summary`, meta skill bodies,
"Stop hook feedback:", a peer hand-back, a `queued_command` attachment, a compaction summary,
an `isSidechain` entry and a `subagents/agent-<id>.jsonl` file. Shapes were read off this
repo's live transcripts on 2026-12-22. Cases: two Skill calls in order; path mapping for cache,
checkout, marketplaces-clone and project paths plus a bare built-in; one skill loaded three ways
listed once; a previous turn's load silent after a stop and after an interrupt; subagent loads
apart, one stamped before the span left out; failed calls left out; a sent-back stop; mid-turn
entries opening no span; both off switches, `CC_REMIND=off` still printing, `always`; fail-open
on a missing transcript, no `transcript_path`, a torn line and no jq; 30,000 earlier lines
inside the timeout. Red before the hook existed: 27 of 28 checks failed (case 12's timing passed
on an empty run).
