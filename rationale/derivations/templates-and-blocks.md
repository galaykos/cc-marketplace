# Shared blocks and chassis templates: the comment text moved out of the code (2026-10-04, 2026-10-28)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/templates-and-blocks.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

The second move, on 2026-10-28, held each block to its first line, its pointer line, each function's contract and one line per trap, and each chassis template to a header of at most three lines (the `generated from` line, what the hook does and misses, the pointer). Its text is every `### Moved 2026-10-28` below: the lines as they stood, with the `# ` leader and the indentation before it removed, each introduced by where it sat; the file kept the one-line form named there, or nothing. Every paste of a changed block was rewritten byte-for-byte in the same change.

## templates/blocks/option-resolver.md

### Banner and canonical copy

```text
--- option resolver -----------------------------------------------------------
Canonical copy: templates/blocks/option-resolver.md. Every hook defining cc_option must
carry this block byte-for-byte (pc_shared_blocks); generated hooks include it.
```

### cc_option: contract and why the shell wins

```text
cc_option <ENV_NAME> <default> [<level-file>] prints one line, the first non-empty of: the
variable ENV_NAME; the first word of <level-file>, if given and readable; the userConfig
option CLAUDE_PLUGIN_OPTION_<ENV_NAME>, true/false read as on/off; <default>. The shell wins
because the environment is the one state independently installed plugins share (CC_REMIND
or CC_BOOST there mutes every plugin at once); the option gives one plugin a /config row.
```

### cc_option: status

```text
Status 0, no stderr: a malformed name, an expansion error that exits bash 5, yields <default>.
```

### cc_option: what it does not catch

```text
WHAT IT DOES NOT CATCH: a caller passing a variable instead of a literal name, or a value
outside the switch's vocabulary — each hook still validates the value it gets.
```

### Moved 2026-10-28

Between the `The host exports only SAVED options` line and the `Misses:` line; nothing kept in its place, since the contract above it already orders the variable before the option:

```text
A non-empty variable beats the option: the environment is shared, so one export before launch
switches every plugin that reads it.
```

### false, 0 and no (2026-12-10)

Backlog row LINT-1. The /config option was read as on/off for its `true`/`false`; the variable was not, so `CC_SECRET_SCAN=false` left the plugin on and said nothing. A caller with the default `on` is an on/off switch (every boolean option read through `cc_option` defaults to true), so there the word is read as `off`, the one value callers compare against. Every other default belongs to a variable whose plugin reads a level, a number or a file (`CC_TERSE`, `CC_AVERT`, `CC_CANDOR_GATE`, `CC_EVIDENCE_GATE`, `CC_COVERAGE_GATE`, `TASK_RUNNER_STOP_GATE`, `CC_CLARIFY_GATE`, `CLAUDE_DESTRUCTIVE_GUARD`, `CC_SPAWN_CAP`): there the value arrives as written, `CC_CANDOR_GATE=false` included, which is still not `off`. `CC_UI_CHECK` defaults to `on` and also takes `warn`, which passes through. A value of spaces alone stays as written.

`CC_SECRET_PROMPT` is read twice, by secret-scanning's `scan.sh` and by its mod's `switchOn`. The two must not part: with the mod masking and the check off, a mask would be written over the real value. Until 2026-12-10 `switchOn` did not know `no`, so `scan.sh` read that variable raw; now `templates/mods/cc-kit.ts` takes the same four words, trimmed, in any case, and `scan.sh` reads it here (L389-F1).

Standing: gate — `scripts/smoke/option-resolver-tests.sh`, and through a hook `probe-guard.test.sh` and `scan-hook.test.sh`.

## templates/blocks/state-root.md

### Banner and canonical copy

```text
--- state root ----------------------------------------------------------------
Canonical copy: templates/blocks/state-root.md. Every hook defining cc_state_root must
carry this block byte-for-byte (pc_shared_blocks); generated hooks include it.
```

### cc_state_root: the measurement and the resolution order

```text
The payload's `cwd` is the SHELL's cwd and follows the model's `cd` — measured
2026-09-25: app/Enums, then app/Models, then the repo root in one session, each leaving
its own `.claude/` state dir and each re-firing a "once per session" nudge. State lives
at the project root instead (pc_state_root refuses a raw `$cwd/.claude` path in a hook):
the git toplevel reached by walking UP from cwd (`--show-cdup`, so a symlinked /tmp keeps
the caller's spelling and path-prefix comparisons still hold); outside git,
CLAUDE_PROJECT_DIR when cwd sits under it; else cwd. A cwd that no longer exists yields
nothing and status 1 — the caller exits rather than resurrect a deleted project.
```

### A cwd that is a link into a work tree (2026-12-10)

Backlog row L378-Q3. `--show-cdup` counts the `..` from the directory a link names, and the shell's `cd` applied them to the link's own path: for `repo/link -> packages/a/b`, `../../../` from `repo/link` is two directories above the repository, and state was written there. The shell's answer stands while it is the directory git means (`-ef`, a builtin: the common path costs no process more). When it is not, the parents of the cwd are tried, so a link inside the work tree keeps the caller's spelling under a symlinked /tmp, and `pwd -P` is left for a link from outside the work tree, whose own path holds no parent that is the root. A caller that compares path prefixes there compares real paths with the link's: such a file reads as outside the root, and a hook that looks only inside it says nothing of that file (the wrong root, a parent of the link, happened to hold it). task-runner's `scope.sh` resolves a path its allow list does not name before it warns, as a card declares `packages/app/x` where the edit names `link/x`. A link to the toplevel itself is still printed as the cwd spells it, as `--show-cdup` is empty there.

Not the same code: `rootOf` in `templates/mods/cc-kit.ts` joins the same `--show-cdup` onto the mod's cwd as text.

Standing: gate — `route.test.sh` case 4a.

## templates/blocks/plugin-state.md

### Banner and canonical copy

```text
--- plugin state --------------------------------------------------------------
Canonical copy: templates/blocks/plugin-state.md. Every hook defining cc_plugin_state must
carry this block byte-for-byte (pc_shared_blocks); generated hooks include it.
```

### cc_plugin_state: contract, key and host constraint

```text
cc_plugin_state <root> <name> prints the directory holding a plugin's own per-project hook
state, <root> being the hook's cc_state_root result: ${CLAUDE_PLUGIN_DATA}/<key>/<name> when
the host sets that variable, else <root>/.claude/<name>, the path hooks used before it.
<key> is the root's basename with every character outside [A-Za-z0-9_-] turned into -, a -,
and the root's cksum: the host gives one data dir per plugin id, not per project (measured
2.1.282), and a raw path inside a filename names parents that never exist. tr runs under
LC_ALL=C because a UTF-8 tr stops at the first invalid byte. Status 0, no stderr; it
creates nothing, so the caller keeps its own mkdir -p.
```

### cc_plugin_state: why it exists

```text
WHY: state read by no one but the plugin's own hooks does not belong in the user's repo —
the 2026-09-29 review found .claude/code-review/ and .claude/skill-router/ created by one
prompt and one edit in a fresh repo.
```

### cc_plugin_state: what it does not catch

```text
WHAT IT DOES NOT CATCH: state another plugin, a skill or the user reads must not use it; the
fallback path is still in the repo; the data dir is keyed by plugin id, so install scopes of
one plugin share it (inferred from the docs' id rule), while a --plugin-dir copy gets its
own `-inline` directory and never sees the installed copy's state. The variable was measured
only in a SessionStart hook; other events are doc-stated. An event that lacks it falls back
to the repo path, which splits a writer from a reader running on another event.
```

2026-11-14: the in-repo fallback moved from `<root>/.claude/<name>` to `<root>/.cc-artifacts/<name>`.
The user wanted every plugin artifact in one folder to gitignore and leave out of a deploy, and
`.claude/` is a protected path: a `claude -p --permission-mode acceptEdits` Write into
`.claude/artifacts/t/a.md` was refused as "a sensitive file", while `.cc-artifacts/t/c.md` was
written. The fallback is a cache, so nothing is carried over from the old dir.

## templates/blocks/bash-write-targets.md

### Banner and canonical copy

```text
--- bash write targets --------------------------------------------------------
Canonical copy: templates/blocks/bash-write-targets.md. Every hook defining
cc_bash_write_targets must carry this block byte-for-byte (pc_shared_blocks).
```

### cc_bash_write_targets: why it exists

```text
The host steers file writes through Bash (auto mode `bashFirst`); in one measured session
233 of 238 main-thread writes were `cat > file <<EOF`, invisible to a hook matching
Write|Edit.
```

### cc_bash_write_targets: contract

```text
Prints one target path per line, as spelled in the command (relative or absolute).
Heredoc BODIES are dropped and quoted text is masked before matching, so PHP `->`/`=>`,
HTML `>` and a sed script's `s|a|b|` never read as redirects or pipes; a here-string
(`<<<`) is not a heredoc. Catches `>`/`>>` onto a path (cat, echo, printf, any command),
`[sudo] tee [-a] <paths>`, and every file operand of `sed -i`/`-I`/`--in-place` / `perl -i`
after the script or its `-e`/`-f` arguments, never a redirect word or its target. BSD's
`-I` always takes the next word as its backup suffix; a `''` or a `.`-led word with no `/`
right after sed's bare `-i` is read as one too, unless it would be the only file.
```

### cc_bash_write_targets: what it does not catch, and what it reads too much

```text
Does NOT catch: sed/perl/tee operands after a `&` in `$(( ))` or `${ }` (it ends the command),
interpreter writes (python open(), php file_put_contents), cp/mv/install destinations,
`{ …; } > f` groups, a path held in a variable (`> "$f"` is skipped, never guessed),
a globbed operand (`sed -i … tests/*.js`: a word with `*`/`?` is dropped), a `\` line
continuation, sed/perl behind another command word (`gsed`, `/usr/bin/sed`, `env`,
`xargs`, `command`, `sudo -u x`, `find … -exec sed -i`), a digit- or `&`-led redirect onto
a file (`2> f`, `&> f`) and `>&` onto one (`cmd >& f.json`), a `-`-led sed/perl operand
with no `/` or `.` in it. Reads too much: a `-`-led perl script argument that has one.
```

### cc_bash_write_targets: caller contract

```text
The caller filters to existing files under its root.
```

### Moved 2026-10-28

Below the contract; kept as one line, ``A backup suffix is never a target: the word after BSD sed's -I, or a `''` or `.`-led word after a bare sed -i unless it is the only file.``:

```text
BSD sed's -I always takes the next word as its backup suffix, so that word is never a target; after a bare sed -i,
a `''` or `.`-led word is read as one too, unless it would be the only file.
```

## templates/blocks/bash-write-chunks.md

### Banner and canonical copy

```text
--- bash write chunks --------------------------------------------------------
Canonical copy: templates/blocks/bash-write-chunks.md. Every hook defining
cc_bash_write_chunks must carry this block byte-for-byte (pc_shared_blocks).
```

### cc_bash_write_chunks: contract and the two sources

```text
cc_bash_write_chunks <command> — what a Bash command puts INTO files: the text a content
guard reads on Bash where its Write path reads tool_input.content. Prints chunks: a line that
starts with \036 and carries the WRITER — the pipeline (split on ; && || and a `&` outside
`&>` `>&` `<&` `|&`, never inside quotes) whose targets the caller resolves with
cc_bash_write_targets — then the chunk's text lines. Two sources, and only two:
  - a heredoc BODY: the lines between `<<TERM` (`<<-`, quoted or `\`-escaped TERM too)
    and TERM; writer = the pipeline holding the `<<` (`cat > f <<EOF`,
    `cat <<EOF | tee -a f`);
  - the ARGUMENTS of an `echo`/`printf` segment, as written: the rest of the segment after
    the command word, quotes, escapes and any `> file` redirect kept (so match inside the
    text, never anchored at its start); writer = its pipeline
    (`echo "K=v" >> .env.example`, `printf '%s\n' v | tee f`).
```

### cc_bash_write_chunks: over-read, accepted

```text
A chunk whose writer names no file is dropped by the caller, so `git commit -F - <<EOF`
and `echo x | grep y` yield nothing. The body of ANY heredoc whose pipeline writes a file
is read, whatever consumes it — `python3 - <<PY > out.txt` included, where the script is
not what lands in out.txt. Accepted: the text sits in a file-writing command either
way.
```

### cc_bash_write_chunks: not read, stated

```text
NOT read, stated: a `{ echo …; } > f` group (the redirect sits on the closer, not on
the echo's pipeline); a here-string `<<<`; printf's format substitution (`printf
'K=%s' v` is read as written: the format and the argument, never the substituted
line); a quoted string or a `\` continuation spanning lines; a second heredoc opened
on one line; text in a command that a `&` inside `$(( ))` or `${ }` ends early.
```

### cc_bash_write_chunks: why mask() is duplicated

```text
mask() copies the one inside cc_bash_write_targets: the block is byte-locked and its
awk functions are not reachable from outside it.
```

## templates/blocks/bash-write-effects.md

### Banner and canonical copy

```text
--- bash write effects --------------------------------------------------------
Canonical copy: templates/blocks/bash-write-effects.md (added 2026-10-15). Every hook
defining cc_bash_effects_mark or cc_bash_write_effects must carry this block
byte-for-byte: pc_shared_blocks keys it on one ERE, so either function pasted alone
fails like an edited copy (gate-fixtures-check.sh pins both arms).
```

### Why it exists

```text
The 2026-10-13 session retro (rationale/session-retro-2026-10-13.md, Tier 1 §5): in four
sessions 40-85% of code writes went through interpreter heredocs (python3 - <<'EOF' ...
open(p, 'w') ...), a miss bash-write-targets names. Auth logic, migrations, composer.json
and a Dockerfile drew no router nudge, comment check, SQL guard or security scan; in one
session the security-review rule against a post-authentication refusal that leaks account
state was never loaded. Parsing interpreter source cannot keep up (a path in a variable,
a loop, Path.write_text, a library call), so this block reads the EFFECT instead: what
git sees changed since the hook's previous call.
```

### Contract

```text
cc_bash_effects_mark <root> <marker> <session> — nothing unless <root>/.git exists:
  outside git there is no effect to read, and a marker there is a stray file in the
  user's directory. Makes <marker>'s directory when it is missing and gives it a `*`
  .gitignore whenever it has none, so a repo-path fallback state dir stays invisible to
  git even when another hook of the plugin made the dir first; then rewrites <marker>
  with the cksum of <session> (a write, not touch: a write always moves mtime).
cc_bash_write_effects <root> <marker> <command> <max> <session> — nothing, and no git,
  unless <marker> exists, <root> is not $HOME, <command> holds python, php, ruby, perl or
  node (any version suffix, any directory before it), nodejs, deno, bun, cp, mv, install
  or patch as a word (after the start, whitespace, ; & | ( or a backtick; before
  whitespace, ; & | ) a backtick, < or >, or at the end), and <marker> holds the cksum of
  <session>. Then nothing when git config status.showUntrackedFiles is no (false, off,
  0). Else, in <root>: GIT_OPTIONAL_LOCKS=0 git status --porcelain -z
  --untracked-files=all --no-renames --ignore-submodules=all, each path led by ./,
  through one xargs -0 find … -prune -newer <marker> -type f, capped by head -n <max>,
  printed as <root>/<path>. The regex runs under LC_ALL=C.
Caller: read the effects with the OLD marker, then mark — on every call the hook sees,
  an Edit or a command that wrote nothing too; pass the payload's session_id to both;
  register the hook on PostToolUseFailure for Bash as well and answer in that event's
  envelope; feed each path to the per-file logic the Write branch uses, deduped against
  cc_bash_write_targets; name the <max> constant.
```

### Where it departs from the design sketch, and why

```text
- The filter matches any interpreter word, not only a heredoc, -c/-e or a script path:
  python -m black . writes files and has none of the three. A wrong match costs one git
  status, never a wrong report — the mtime test decides what is printed.
- One find over git's whole list, capped after it. The first cut walked the list in a
  bash `read -d ''` loop, a byte per syscall, testing each path with -f and -nt before
  the cap: 30,000 untracked files cost 325 ms a hook, eight hooks a call (2026-10-15
  range review B8/E5). tr|sed|tr strips git's `XY ` prefix without a loop (sed -z is
  GNU-only); xargs splits the list under ARG_MAX; find -newer, sub-second on GNU and
  BSD, decides alone, so macOS bash 3.2's whole-second -nt no longer admits the previous
  call's file to a cap slot. The ./ lead keeps a path named -delete a path: find reads
  a leading - as an expression.
- LC_ALL=C around the regex: in a UTF-8 locale glibc's matcher is quadratic on a long
  token with no separator, and `echo '<150 kB base64>' | base64 -d > logo.png` cost
  scan.sh 244 ms where it cost 14 (2026-10-15 range review E3).
- The marker holds the session's cksum, and another session's marker reads as none: a
  marker that outlived its session read the user's overnight edits as the next
  session's first run (B4/E2, measured with an AWS key id and an eval() in an IDE
  edit). Stored as a cksum, the form pc_marker_key asks of a key that reaches a path;
  session_id, not transcript_path, so a session's subagents share one window. Cost: the
  first call of each session that reaches the hook reads nothing, and two sessions in
  one repo at once read nothing whenever the other session's call came last.
- No read when <root> is $HOME or status.showUntrackedFiles is no: a session in a
  non-git folder under a dotfiles $HOME took $HOME for its root, and
  --untracked-files=all overrode the config there: 150,000 files, 1.5 s a hook, and
  the session's own transcript under .claude/projects reported as written (E4).
- No path filter: plugin state stays out by its dir's `*` .gitignore. The first cut of
  the B7 fix (a sibling plugin's fresh marker read as the command's write) also dropped
  every path under a .claude/ dir, which hid tracked, user-authored .claude/settings.json,
  .claude/skills/** and .claude/agents/** from secret-scanning, security and the scope
  lock: python3 -c writing an API key into a tracked settings.json drew no warning
  (2026-10-15 Tier 2 review B8). route.sh and code-review's comment hooks still skip
  .claude/ by their own target rule, as they do for a Write. cc_bash_effects_mark gives
  each marker dir the .gitignore on every call. On 2026-10-15 every hooks.json hook,
  fired with CLAUDE_PLUGIN_DATA unset in a scratch repo through a prompt, Edits, python
  Bash calls (Pre, Post, PostToolUseFailure), Stop, Session and Subagent events, left no
  .claude/ path in git status: candor, code-review, comment-discipline, secret-scanning,
  security, skill-router, testing and ui-ux state dirs each carried one. Read, not run
  (no active run, no mod host): task-runner's, overseer's and prompt-coach's dirs are
  written with one.
- PostToolUseFailure: a Bash command that exits non-zero fires that event and not
  PostToolUse (the range review's live probe, CLI 2.1.300; the binary builds its payload
  from the same base as PostToolUse's, so it carries tool_input, session_id,
  transcript_path and cwd — read from the 2.1.293–2.1.300 binaries, 2.1.291 not on disk). An adopter registered on PostToolUse alone read
  nothing for it, and the next call re-dated the marker past its writes (B1). The
  envelope must name the event it ran for: the host rejects a hookEventName mismatch.
- GIT_OPTIONAL_LOCKS=0: a plain git status refreshes the index under index.lock, and a
  parallel agent's git add or commit then fails on the lock. The cost is the racy-index
  case under Measured.
- --no-renames: one path per entry; a staged rename reads as a delete and an add.
  --ignore-submodules=all: a submodule is a directory, never a file to route.
- One marker per hook per root, in the hook's cc_plugin_state dir, as sketched: shared by
  every hook it would be dated by the first to run and hide the effect from the rest.
  Per context was weighed and rejected: each parallel agent's Edits would read as the
  others' writes for the whole window between calls. Per root, a write is lost only when
  another context's call ends during this command's run.
- Marked where the effects are read, not in an EXIT trap: the tool has finished before
  PostToolUse runs, so the two are one time, and an adopter may own its EXIT trap.
- <max> is an argument, so each adopter names its cap where its header can state it.
```

### Measured 2026-10-15

```text
route.sh, 20 runs, median (max). The largest git repo `find / -maxdepth 6 -name .git`
found on the authoring machine: 2,786 tracked files, 75,692 on disk with ignored dirs.
  (a) ls -la && git status, no match:           13.6 ms (14.3); before: 7.5. Reading cwd
      and the state root on every call, which the marker needs.
  (b) python3 -c 'print(1)', match, no write:   18.5 ms (19.6)
  (c) a python heredoc writing three .php files, fresh context, on a /tmp clone:
      164.4 ms (169.5). One Edit of one of those files costs 73.1 ms: the run costs less
      than the three Edits it stands for; per-file routing, not detection, is the bulk.
A synthetic 100,000-file repo: (a) 13.5, (b) 50.0, (c) 191.5 ms.
Racy index: right after a clone or checkout, until a git command that may take
index.lock runs, a GIT_OPTIONAL_LOCKS=0 status re-hashes every racily clean file — (b)
127.5 ms on the clone above, raw status ~197 ms on the 100k repo. One ordinary git
status brings both back to the numbers above. An Edit costs the same as before.

Second round, same day (range review fixes), 20 runs, median (max), before → after, on
a synthetic 2,786-file repo (the work repo above was not cloned again):
  (a) route.sh 11.4 (11.7) → 12.8 (13.0); every adopter +1.2 to +1.7 ms, the cksum
      the marker now holds. PreToolUse lanes unchanged.
  (b) route.sh 18.2 (19.3) → 22.8 (25.1); every adopter +4.2 to +5.3 ms: the
      showUntrackedFiles read and the tr|sed|tr|xargs|find|head pipeline.
  30,000 untracked files, no write: route.sh 281.1 → 51.5 ms, scan.sh 282.3 → 57.1.
  echo '<150 kB base64>' | base64 -d > logo.png, no match: scan.sh 244.1 → 21.2,
  density.sh 242.8 → 21.0, route.sh 419.4 → 198.7 (the rest is bash-write-targets'
  mask), write-scan.sh 432.7 → 210.6, unicode-scan.sh 416.9 → 207.9. A 1 MB token
  through route.sh: 15 s → 115 ms (route.test.sh case 25 bounds it at 3 s).
```

### busybox find (2026-12-10)

Backlog row L345-1. busybox's `find -newer` compares whole seconds, so a file an interpreter wrote in the second the marker was dated in read as not newer. Where `find --help` names BusyBox, find lists the files and bash's `-nt`, which reads the sub-second part from bash 5, orders them, before the cap as find's own test is. Everywhere else the single `find -newer` stands: the bash loop it once replaced cost 325 ms a hook on 30,000 untracked files. The form scope.sh uses on one file (`-nt`, else `find -L … -newer`) is a process per file here. Left: busybox under bash 3 or 4, where nothing on the machine reads the part that differs.

Cost: `find --help`, one process, and only after the interpreter match and the marker test. route.sh in a 2,000-file repository, 40 runs, twice, median before → after: no match 14.1 → 14.6 and 13.9 → 14.2 ms, match 22.0 → 22.2 and 21.7 → 21.9 ms.

Standing: gate — `route.test.sh` case 25b, through a stand-in for busybox and, where one is on PATH, busybox itself; under bash older than 5 both skip themselves.

### What it does not catch, stated

```text
- A writer named only through another word: npx prettier --write, vendor/bin/pint,
  eslint --fix, make, git apply, git stash pop, uv run.
- Gitignored outputs, a repo with no git, a file outside <root> (/tmp), a file in a
  submodule.
- A root that is $HOME, or a repo with status.showUntrackedFiles=no: nothing at all.
- A file written and reverted in one command, or rewritten byte-identical when clean:
  not dirty; a file written and committed, or staged and committed, in one command.
- mv, cp -p and cp -a destinations keep the source's mtime: reported only when that is
  newer than <marker>.
- Files past <max>, taken in git's path order, not newest first. The cap counts files
  before the caller's own filters (its file types, its scope exemptions), so a changed
  file the caller skips can take the slot of one it would judge.
- The first call of each session that reaches the hook (no marker, or another
  session's); with two sessions in one repo at once, any call after the other
  session's.
- A run_in_background command: the hook runs at its launch, before its writes. The next
  matching Bash call reads them as its own; any other call first dates them away.
- A path with a newline in its name.
- PreToolUse lanes: the effect does not exist yet. testing's protect-tests, command-guard's
  config-guard, database's guard and devops's workflow-guard stay blind to it.
Reads too much: anything that changed a file since the hook's previous call in the
session — an IDE save, a parallel agent's tool this hook does not match, a watcher or
a job, everything changed while the hook was switched off, a state file another tool
keeps under .claude/ without a .gitignore (the host's .claude/settings.local.json where
its own ignore rule is absent, written when a permission is granted) — is reported as
this command's write. task-runner's scope.sh says so in its warning for such a path and
never tells the agent to revert it.
Standing: the byte lock is a gate (pc_shared_blocks); behaviour is gated per adopter
harness; the over-read and the racy-index cost are recorded here, nothing reads them.
```

### Adopters (2026-10-15)

```text
All eight PostToolUse hooks carrying cc_bash_write_targets, each also registered on
PostToolUseFailure for Bash: skill-router route.sh (route.test.sh cases 24 and 25),
task-runner scope.sh (a marker older than active-run.json reads nothing, so a new run
does not inherit the gap between runs; a path only the effects found is worded as
"changed since the previous tool call", may not be this command's, never "revert this
edit"), code-review density.sh
(judged only when the file holds more prose than its HEAD copy), scan.sh and
conventions.sh, security write-scan.sh, secret-scanning unicode-scan.sh and scan.sh (a
new warn-only PostToolUse lane; its Pre lane cannot see an effect). Content scanners
judge the `+` lines against HEAD, or the whole file when HEAD lacks it. The four
PreToolUse-only guards (testing protect-tests, command-guard config-guard, database
guard, devops workflow-guard) cannot judge an effect before it happens and do not adopt.
Recount: grep -rl 'cc_bash_write_effects() {' plugins/
```

### Moved 2026-10-28

The first three contract lines; the clause after `read <marker>` left, and the contract around it stayed, rewrapped:

```text
cc_bash_effects_mark <root> <marker> <session> rewrites <marker> to hold <session>'s cksum when <root> holds a .git, and gives its
directory a `*` .gitignore when it has none. Call it on EVERY call the hook sees (Write, Edit, Bash, a failed Bash too), after
cc_bash_write_effects read <marker>: the tool has finished when the hook runs, so <marker> then post-dates every write of that call.
```

## templates/blocks/prompt-shape.md

### Banner and canonical copy

```text
--- prompt shape --------------------------------------------------------------
Canonical copy: templates/blocks/prompt-shape.md (added 2026-10-14). Every hook defining
any cc_prompt_* function must carry this block byte-for-byte: pc_shared_blocks keys the
block on the ERE cc_prompt_[a-z_]+, so a partial paste fails like an edited one. A
reminder hook includes it through the template when its manifest sets promptShape: true,
and generate.sh --check holds that copy to the block as well.
```

### Why it exists

```text
The 2026-10-13 session retro (rationale/session-retro-2026-10-13.md, Tier 1 §6; its
cross-cutting finding 7) found four UserPromptSubmit hooks each deciding "is this the
user asking for work" with their own partial filters. ask-ledger and skill-router's
route-prompt.sh carried one harness-frame prefix list and code-review's review-debt.sh a
third copy that already differed (`<task-notification` without the `>`). Only ask-ledger
cut <pasted_content> spans. The defects it closes: the tool-fit check fired on a question,
a hands-off ask and chat naming an error; taskmaster's work-shaped reminder fired on
"create PR"-shaped git chores, on verbs inside a paste, and on subagent hand-backs, where
it also armed the clarify gate.

The first cut (2026-10-14) erred toward silence, and a review the next day found the
prompts the hooks had spoken on before it and now silenced: a conjunction filling the slot
before a ship noun ("fix this and push"), an edit verb on a PR ("fix the failing PR"), a
ship noun used as a feature ("add tags", "add a branch to the store locator"), every
`?`-ended request ("can you fix the login bug?"), any object after "don't work on",
an unclosed paste tag eating the rest of the prompt, and the hand-back marker matched
mid-sentence. Each was turned toward speaking: a false nudge costs one line, a false
silence costs the nudge in the moment it exists for.

A second review (2026-10-15) found more of the same: `?`-ended requests with no listed
request form ("why isn't the build passing…?", "is it possible to add…?", "can someone
look?"), a hands-off clause beside the work it constrains ("Refactor the importer, but
don't touch anything yet in the exporter"), and a ship noun as the object of feature work
("add PRs to the dashboard"). The fix narrows when the test may silence instead of listing
more phrases: the question test takes an ERE from its adopter and stays out of the way
of any prompt matching it, and a ship phrase no longer ends at to, into, onto or with.

A scheduled wakeup (2026-10-15) was still read as the user's work. In the retro's six
scheduled fires (two sessions), every prompt was text the model had passed to
ScheduleWakeup itself as a fallback ("check whether the agents finished; then build…"),
and taskmaster's reminder spoke on all three fires of one of them. Read from CLI 2.1.300: a dynamic
/loop passes the user's /loop text back as the prompt, or the sentinel
<<autonomous-loop-dynamic>>, which the host expands BEFORE the hook into text opening
"# Autonomous loop check" (first fire) or "# Autonomous loop tick", and a loop.md loop
into "# /loop tick — …". The UserPromptSubmit payload carries no origin field (session_id,
transcript_path, cwd, prompt_id, permission_mode, agent_*, effort, prompt, session_title).
The transcript's scheduled_task_fire entry is no help either: the hook started 12-28 ms
after the fire in all three measured fires, and the host batches transcript writes at
100 ms. What IS on disk is the call that scheduled the prompt, at least 60 s older (the
tool clamps delays to 60-3600 s), so cc_prompt_scheduled matches the prompt to a
ScheduleWakeup or CronCreate call in the transcript. It found all six fires in their
transcripts, including the 1,136 lines written before the first one, in 5-7 ms on a 10 MB
file, and none of the typed prompts.
Silence is the decision because the first firing was already silent: the user typed
`/loop …`, a slash command every adopter skips, so speaking on the re-fire nudges about an
ask that never drew the nudge, on a turn the host's own preamble says runs "while the user
is away". review-debt does not call it: a re-fired prompt that says push still gets its
ship line, because a push nobody is watching is the one most worth a review.

The auth half of V-20 (2026-10-15): a session took taskmaster's "state why this is
trivial" skip on a prompt disabling registration, and review found the invite dead-end it
left. The words review-debt already read on changed paths moved into the block as
cc_prompt_auth_surface, so taskmaster's reminder reads the same list on the prompt and
pc_shared_blocks keeps the two from drifting. The list gained registration and sign-up:
without them it would have missed the one measured case.

The third review (2026-10-15, Tier 2) found three over-reads. The hands-off test checked
what was left beside the clause for any strong-tier word, nouns included, so "I got a
question about the deploy, don't work on it" fired skill-router's 1,759-byte check; a
match there now counts only when it opens a clause or follows to, please, a modal or a
conjunction (`the deploy` is a noun, `then deploy` an ask). On a corpus written for this
fix (8 hands-off questions, 13 hands-off prompts carrying work), the old test fired on
7 of 8 questions and the new one on none; all 13 work prompts fire under both.
Unanchored `sign[-_ ]?up` matched DesignUpdatesController and AssignUploadsToFolder; on
paths it now needs a non-letter before it or a capital S (UserSignUpController). On this
repository's ~1,160 tracked paths the path list's 90 matches did not change; it holds no
application code, so that shows only that the rewrite from grep to awk kept the words.
On prompts the path words withheld taskmaster's skip on every near miss the review tried
("design tokens", "session retro", "guard clause", "max tokens"), so prompts read their
own word-anchored list, cc_prompt_auth_ask: no bare session, token, guard or crypt; add
account, invite, csrf, 2FA/MFA/SSO/SAML, JWT, api/access/refresh/reset tokens and keys,
session cookies, logged-in and sign-in; a camelCase name is split first (handleLogin).
On a synthetic corpus of 33 auth asks and 42 near misses, written for this fix rather than
sampled from sessions (so it favours the words it was written beside), the path list
matched 22/33 and 29/42 and the prompt list 33/33 and 12/42. A reviewer's own
measurement on a different corpus found 16/17 and 6/35 for its candidate list.
```

### Contract

```text
cc_prompt_frame <prompt> — status 0 when the prompt OPENS with <system-reminder>,
  <task-notification (attributes allowed), [SYSTEM NOTIFICATION, Stop hook feedback:,
  Another Claude session sent a message: or <agent-message, or a line opens with
  [Subagent hand-back] (after optional spaces, `*` or `_`), or opens as a host /loop
  tick: "# Autonomous loop check", "# Autonomous loop tick" or "# /loop tick". A real ask
  quoting a marker mid-sentence is an ask. The grep runs only when the marker is present.
cc_prompt_scheduled <prompt> <transcript> — status 0 when the transcript has a line
  holding `"prompt":` plus the prompt JSON-encoded by jq (the whole value, so a prefix of
  a scheduled prompt does not match) and naming a ScheduleWakeup or CronCreate call.
  Status 1 with no prompt, no such file, or no jq.
cc_prompt_auth_surface — stdin filter for paths, case-insensitive (awk, C locale): prints
  each line holding auth (not author), authorise/authorize, login, passw, token, secret,
  credential, polic, permission, role, guard, middleware, impersonat, session, oauth,
  webhook, payment, crypt, registration, a migrations/ directory, or sign-up/signup/
  sign up/sign_up after a non-letter or as a camelCase part (SignUp, Signup).
cc_prompt_auth_ask <text> — status 0 when <text>, camelCase split, holds as a word: auth
  (also un-, re-, o-; not author or authority), log in/out, logged in/out, sign in/up/out,
  passw, passkey, secret, credential, polic, permission, role, middleware, impersonat,
  webhook, payment, encrypt/decrypt/bcrypt, cryptograph, registration, account, invite,
  invitation, api/access/refresh/bearer/reset token or key, session cookie/token/id/
  fixation/hijack, 2FA, MFA, two-factor, SSO, SAML, JWT, CSRF/XSRF, or a migrations/ path.
cc_prompt_unpaste — stdin filter: each <pasted_content …>…</pasted_content …> span
  goes, text on the tag's own line stays, a line left blank by a cut is dropped. An
  opening tag with no closing tag anywhere after it is cut alone (to its `>`), and the
  text after it stays; without a `>` the line stays as it was.
cc_prompt_unrelay — stdin filter: while the text opens with <hc from=, drops one
  coordinator relay through its matching </hc> (each nested <hc from= one level deeper)
  and the blank space after it; a relay with no closing tag leaves nothing. Text opening
  with anything else passes through whole. One awk pass, linear in the prompt.
cc_prompt_unbutton — stdin filter: text opening <create-pr-command> with a
  </create-pr-command> after it prints what follows the first closing tag, leading blank
  space dropped, when that is not blank; anything else passes through whole. One awk pass.
cc_prompt_ship_only <text> <verb-ERE> — status 0 when the text has at least one
  <verb-ERE> match and every match is create, add, open or make governing a ship noun:
  the verb, any of a fixed list of determiners and modifiers (a, the, new, draft,
  feature, release…), at most one other word, then the noun, ended by punctuation, the
  end, a joined name, or for, from, off, against, called or named; to, into, onto and
  with make the noun an object ("add PRs to the dashboard" is work). `and`, `then`
  and `&` are turned into `;` first, so a conjunction is never the word before a noun.
  PR, pull request and commit are ship nouns always; branch, push, merge, tag and
  release only when the text also names a PR, pull request, commit or `git`, a joined
  name sits beside the noun, or feature/hotfix/release precedes it.
  A hyphen-, slash-, dot- or underscore-joined token is one word with no verb in it.
  Status 0 too when the text opens <create-pr-command>, the desktop app's Create PR button.
cc_prompt_question <text> <verb-ERE> — status 1 when the ERE is empty. Status 0 when
  the text ends in `?` and holds no <verb-ERE> match and no request form (can/could/
  would/will you|u|we|someone|anyone, please, why, any idea|ideas); or holds "don't
  (start) work(ing) on anything|it|this|that" before punctuation, the end, yet, for now,
  until or before, "don't <making verb> anything yet|for now|until|before", or is,
  whole, "(please) don't <making verb> anything" — and, once those clauses are cut, no
  <verb-ERE> match opens a clause (the start, after .,;:!? and any non-alphanumerics) or
  follows and, but, then, so, also, first, just, now, please, to, should, must, can,
  could, will, would or let's.
```

### What it does not catch, stated

```text
- frame: a harness frame under any other prefix is a human turn, and so is a /loop tick
  whose heading the host renames. A prompt the user types under one of the three
  headings is silenced.
- scheduled: a re-fire the transcript cannot show — a durable task from an earlier
  session, a prompt ending in a newline (the hook's read strips it), a prompt holding DEL
  (jq escapes it, the host does not) — is a human turn. A prompt the user retypes
  verbatim while its call is in the transcript is silenced, and so is one equal to a
  subagent's prompt on a JSONL line that also names ScheduleWakeup. Each call reads the
  whole transcript, so adopters call it only once the prompt would otherwise speak.
- auth_surface: path words, not prompt words; `tokens.css` and a `SessionTimer` component
  match. A sign-up glued to a lowercase prefix (presignup.tsx) no longer counts.
- auth_ask: role, policy, middleware, secret, account, invite and "log in" still over-match
  ("the role of the sidebar", a privacy policy page, a timing middleware, a secret santa
  draw, an account balance, invited speakers, "a debug log in the job"), which withholds
  the skip for one clarifying round; narrowing them needed a phrase list per word. Missed:
  a guard, token or session named alone ("add a new guard for the API"), "register the
  listener", "user", and a surface named by brand (Sanctum, Clerk).
- unpaste: a name or verb that appears only inside a paste no longer counts.
- ship_only: a feature-sense branch, tag, merge or release ending its clause reads as
  ship when the prompt also names a PR or commit ("create the PR and add tags" is
  silenced), or when a joined or dotted name sits beside it ("add the next.js tag",
  "add a tag v-shaped" with nothing after them). A version tag is a dotted name
  (v1.2.0), so a dotted name cannot be dropped from git context.
  Every other miss errs toward speaking: "create a PR into main" (into ends no ship
  phrase), "create a new branch" (no git context), "fix the failing PR" (an edit
  verb), "write a commit message", a branch name holding a
  verb spelled as separate words (the verb counts), "create and add a PR" (each verb
  needs its own noun).
- question: a `?`-ended symptom report with no <verb-ERE> match and no request form is a
  question on purpose ("the login is broken?"; skill-router passes its strong tier, so
  "what's causing the 500s?" speaks); a `?`-ended prompt naming a making verb as a noun
  ("what does the build script do?") reaches the adopter's work test, which it passes,
  and so does a polite question ("could you explain this?"), which stays silent only if
  that test does. A hands-off clause silences only when no match outside it opens a
  clause or follows a lead word, so "quick question, don't work on anything yet: why is
  the import slow" waits and "fix the parser first and don't work on it until it passes"
  speaks. A strong-tier noun opening a clause still speaks ("don't work on it; test setup
  question"), and a deferred ask without a listed lead goes quiet ("we'll fix it later,
  don't work on it yet"); the next work prompt draws the check. "don't touch the API",
  "do not work on the legacy importer" and "don't change anything in vendor/" are
  constraints, not hands-off.
- Nothing here judges intent. Standing: the shapes are gated by each adopter's harness
  (ask-ledger ledger-hook.test.sh, scripts/smoke/prompt-route-tests.sh, skill-router
  route.test.sh case 18, review-debt.test.sh, scripts/smoke/hook-guard-tests.sh); the
  byte lock by pc_shared_blocks and generate.sh --check. Which shape a live host sends a
  wakeup in was read from the 2.1.300 binary and six recorded fires, not probed live.
```

### Adopters (2026-10-14, 2026-10-15)

```text
ask-ledger ledger.sh: frame, unpaste, scheduled. skill-router route-prompt.sh: frame,
unpaste (a prompt that is only a paste is read whole), question with its strong tier and
scheduled (the tool-fit check only; the digest still flushes on a re-fire, as on a slash
command). code-review review-debt.sh: frame (ship detection skips frames) and
auth_surface on changed paths. The reminder template with promptShape: frame, unpaste,
and scheduled once the trigger matched; ship_only on the manifest's shipVerbs; with
armsClarifyGate too (taskmaster) auth_ask on the prompt head. promptShape is set by
taskmaster's remind.sh and, since 2026-10-15, by approaches' remind.sh (build-vs-buy),
debugging's and api-design's. shipVerbs is set by taskmaster, approaches (their regex)
and api-design (its extraGuard verbs; its regex is nouns, so ship_only had never
silenced it). debugging sets none: its stuck phrases hold no making verb, and the
template then renders no ship test. approaches' consult-remind.sh keeps it off: it is a
phase-any guard on irreversible commands, a paste may hold the command the user asks to
run, and no misfire on a frame was measured. candor's preamble.sh (2026-10-15): frame and
unpaste, before its one-shot marker; not ship_only or scheduled (rationale in
plugin-candor.md § preamble.sh "Prompt shape").
Recount: grep -rl 'cc_prompt_frame() {' plugins/
```

### Moved 2026-10-28

The cc_prompt_frame contract; kept as one line without its last clause:

```text
cc_prompt_frame <prompt>: status 0 when <prompt> opens as a harness frame or a host /loop tick, or a line opens with the hand-back
  marker — not a human turn.
```

### 2026-12-18: relays, frames and the Create PR button

Measured over the 436 main-session transcripts written 2026-12-01 to 12-18, counting UserPromptSubmit attachments per prompt (older plugin versions included): typed prompts drew 1.15 on average (2,337 prompts, max 6); coordinator relays opening `<hc from=` 2.67 to 3.76 (78, max 6); the desktop app's `<create-pr-command>` 5.14 (7, max 6); task notifications 0.43 to 1.01 (5,970), almost all of it candor's budget line. The first typed prompt after a compaction drew 1.24 (87): the one-shot markers outlive a compaction, so it is no worse than any typed prompt.

- No opener joined `cc_prompt_frame`. `<hc from=` and `<relay from="coordinator"` are coordinator relays, kept out of the shared list by the relayQuiet review (§ templates/reminder-hook.sh.tmpl). `<wake reason="mention">` carries a person's message (`from="human"`); `<create-pr-command>`, `<artifact-view-context>` and `<bash-input>` are a person's own action.
- `<create-pr-command>` stays a typed prompt, and `cc_prompt_ship_only` reads it as a ship ask: its body is the host's steps ("stage and commit them", "Write a title"), and taskmaster's reminder spoke on 7 of 7 presses. review-debt reads its own ship words, so the review line before a PR stays.
- `cc_prompt_unrelay` is the relayQuiet strip moved into the block; candor's `mode.sh` reads it to drop the budget line on a bare relay (plugin-candor.md § mode.sh).
- Hooks that do not call `cc_prompt_frame`, by decision: candor's `mode.sh` (a frame's reply reaches a person), review-debt's count line (a frame is often the coordinator's merge turn), `fix-chain.sh`, `unread-pick.sh` and `restore-notice.sh` (they read state, not the prompt), the boost hooks (none fired on a frame) and approaches' `consult-remind.sh` (5 relays, no frame).
- A `<system-reminder>` the desktop app writes before a typed prompt (worktree or fork notice) is in the transcript, but on the one prompt that can show it the payload lacked it: four frame-honouring hooks spoke there. Inferred, not probed.

### 2026-12-19: text typed after the Create PR button (L1)

The 2026-12-18 cut read a prompt opening `<create-pr-command>` as a ship ask whatever followed it, and the reminder template reads only the first 400 characters, all of them the app's steps. So the button pressed with "also fix the login guard" typed after it drew no clarify reminder, armed no clarify gate and printed no auth line (taskmaster), and "also implement a rate limiter for our billing api" drew no build-vs-buy line (approaches); both printed 0 bytes, run 2026-12-19. `cc_prompt_unbutton` hands on only what follows the first `</create-pr-command>`; the template pipes `scrub` through it under promptShape, ahead of `cc_prompt_unpaste`, so `head` and `ctx` are the typed text. `$prompt` is untouched, so the rank key and `cc_prompt_scheduled` read what the host sent. The button alone, or with no closing tag, still reaches `cc_prompt_ship_only` opening with the tag. Same awk shape as `cc_prompt_unrelay`; identical output under mawk, nawk and busybox awk.

- Adopters: the four promptShape reminders (taskmaster, approaches, debugging, api-design) and skill-router's `route-prompt.sh` (0.35.8, ahead of `cc_prompt_unpaste` too). candor, ask-ledger and code-review carry the function by the paste rule and do not call it.
- Not adopted, on purpose: code-review's `review-debt.sh` reads the prompt only for ship words, and the button's own steps hold one ("Create a pull request"), so the pipe could only drop the ship line for a press with text typed after it. Probed 2026-12-19 on a repo with an untracked auth file: the button plus "also fix the login guard" draws "Before this ships" as shipped and nothing with the pipe. Residual: text typed before the button is judged together with the app's steps, as before.
- Standing: gate — `scripts/smoke/hook-guard-tests.sh` (taskmaster: the button plus a typed auth fix prints the auth line; approaches: the button alone stays silent, the button plus typed work speaks); skill-router's `route-prompt-pins.test.sh` (a hook fix typed after the button stays silent). Both typed-text cases fail with the pipe removed; the approaches button case fails with `cc_prompt_ship_only`'s tag case removed. The byte lock is `pc_shared_blocks` and `generate.sh --check`.

### 2026-12-19: three host headers checked, none added

A review named three openers as relayed text the frame list lacks: `Another Claude session sent a message while you were working:`, `A peer session sent a message while you were working:` and `Activity was observed in the bound conversation:`. All three are strings in the 2.1.353 binary (`LC_ALL=C grep -ao`), stored beside "The user sent their latest message while you were working", the render text of a queued message; the binary holds bytecode, so the code applying them was not read. In this repository's transcripts (CLI 2.1.341) all 11 peer messages are `queued_command` attachments whose `prompt` opens `<cross-session-message` and whose header is only in `rendered` (`renderedRole: system`), each followed by the UserPromptSubmit attachments. Replayed through the hooks on this branch, the first of them with the header put in front draws skill-router's tool-fit line (398 bytes) and an ask-ledger names line (351 bytes), and as recorded draws nothing; in the session only candor's budget line followed it (ask-ledger is enabled for this project today; whether it was on 12-10 is not recorded). So a hook reads the queued prompt, which `cc_prompt_frame` already matches on `<cross-session-message`, and the block stays as it is. Not seen: any sample of the other two headers. A host that starts passing the rendered text would make all three human turns.

## templates/blocks/heredoc-bodies.md

### Banner and canonical copy

```text
--- heredoc bodies ------------------------------------------------------------
Canonical copy: templates/blocks/heredoc-bodies.md. Every hook defining
cc_strip_heredoc_bodies must carry this block byte-for-byte (pc_shared_blocks).
```

### cc_strip_heredoc_bodies: why it exists

```text
Five hooks dropped heredoc bodies before reading a command, with two scanners. command-guard's
destructive-guard.sh had a quote-aware scan, built when a 21 KB `python3 - <<'EOF'` took
22.6 s against the hook's 15 s timeout (0.8.5). A one-line awk was copied into testing
protect-tests.sh, security write-scan.sh, git-workflow merge-checks.sh and code-review
paths.sh. That awk opened a body at a `<<` inside quotes or after a `#`, read one heredoc per
line, cut a delimiter at its first non-word character (`<<END-X` never closed) and dropped an
unterminated body to the end of the command. code-review made up for it with a "loose"
fallback that counted every `cd` once a `<<` sat in quotes. The block is command-guard's scan
with its reader test made a mode, so a fix to it reaches every adopter (2026-10-15).
```

### cc_strip_heredoc_bodies: contract

```text
cc_strip_heredoc_bodies <mode> <command> [<reader ERE>] prints the command without the bodies
the scan can place; a terminator goes with its body and the opener line stays.
  - all: drop every placed body. For a caller that reads the command for a word (a cd test, a
    `gh pr merge` match), where a body is text whatever reads it.
  - inert (any word other than all and cd): keep a body a reader may run. The reader is
    named on the opener's line (a shell, rbash and mksh included, ssh, su, sudo -i/-s,
    runuser, chroot, exec, xargs, eval, source, `.`, or the caller's ERE, tested on that line
    lowercased, unquoted, an escaped non-word character dropped, `<>|;&()` spaced out and
    space-padded) or sits off the line (the header lists the shapes). Once a body is
    dropped, every line is kept when a later line pipes into a reader with any words before
    it (`} | sudo -u deploy bash`, `} | timeout 60 bash`, `} | mysql`) but not a grep or rg
    lead, or into a `$` command word, or, after a body inside x=$( ) or x="$( )", holds
    eval, a shell's -c or a `$` command word. For a guard that judges what runs.
  - cd: inert with eval, source, `.` and the ERE the only named readers. For a cd test: a
    cd in a body this shell runs (`. /dev/stdin <<EOF`, `eval "$(cat <<EOF …)"`) moves it,
    one in a body a named subshell runs (`bash <<EOF`) does not.
The ERE reaches awk through the environment, not `awk -v`, which would process the
backslashes in it. Every mode keeps every line after a `<<` the scan cannot place (one
inside `${ }` or `$[ ]` included; a `#` glued to a closing `)` is a word, not a comment),
and keeps a body with no terminator. Keeping is the direction every adopter is safe in:
more command text means a guard reads more and a cd test skips more relative targets.
```

### cc_strip_heredoc_bodies: what it does not catch

```text
inert drops a body fed to anything not named (python3 -, node, at, a function, alias or
coproc), a body written to a script a later line runs, and one read into a variable by `read`
and run later. all drops a body a shell runs (`bash <<EOF`), by contract. cd keeps the
off-line shapes inert keeps, so a cd in a body piped into a subshell (`cat <<EOF |` then `sh`
on the next line) still counts. A case pattern's `)` inside `$( )` closes the substitution
early for the scan. The later-line rules read a quoted `|` as a pipe (`sed 's|a|$b|'`), so a
command with one and a dropped body is read whole. A huge kept body is still slow for a caller
that judges it line by line, and a `\`-continued line is joined by repeated concatenation,
quadratic in its length (408 KB, 0.44 s).
```

### Range-review fixes (2026-10-15)

```text
Every input here was deny or ask on command-guard 0.8.4 and allow on the block as first
extracted; each is now a destructive-guard.test.sh case asserting 0.8.4's verdict.
  - A pipe into a reader after the body allowed only option flags between `|` and the shell,
    and never the ERE: `} | sudo -u deploy bash`, `timeout 60 bash`, `env X=1 bash`,
    `nice -n 5 bash`, `$SHELL`, `done | sudo -u deploy bash`, `} | mysql`. Any words may now
    sit before the reader. Loosened only that far: a `.`, source, eval or `$` word counts
    only first in the pipe, and an escaped character is dropped before the test, after the
    first draft of this fix read `grep -rn "a\|b" .` as a pipe into `.` and took a 220-line
    TSX body line by line (0.3 s to 16.6 s, past the 15 s timeout).
  - No `${ }` or `$[ ]` frame: `echo ${v%<<EOF }` and `echo $[x<<EOF ]` opened a body and hid
    the commands under them; a `#` right after `<(true)` was read as a comment, so the quote
    after it never opened. Both are frames now, a `<<` in either cannot be placed, and every
    `)` leaves a word character behind it (after a bare subshell's `)` bash does start a
    comment; reading it as a word only keeps more).
  - `x=$(cat <<'EOF' … EOF)` then `eval "$x"`, `bash -c "$x"` or `$x` ran the body. These
    count only after a body inside x=$( ) or "$( )": unconditioned, `docker exec app sh -c`
    after any python heredoc read 49 of the 2,705 transcript commands whole.
  - rbash, mksh, `sudo -i`, `runuser -l` were not readers. The shell list is still explicit:
    `[a-z]*sh` matched `git push` and `refresh` on 10 transcript openers (commit messages,
    PR bodies), each then judged line by line.
  - all hid a cd the current shell runs: `. /dev/stdin <<'EOF'` holding `cd packages/api`,
    then `echo "it.skip('x')" > a.test.js`, had protect-tests judge <cwd>/a.test.js. The cd
    tests in protect-tests.sh, write-scan.sh and paths.sh cd_has_cd call mode cd.
Measured on 2,705 distinct `<<` transcript commands against the block as first extracted:
inert output differs on 31 (18 read whole, 3.6 s at most through destructive-guard; 13 drop
a body the old later-pipe test kept for a `bash` script inside `<( )` or `$( )`, or for a `(`
it read out of quoted text), the guard's verdict on none;
all output on none; mawk and busybox awk agree on every command. cd against all, the cd test
alone: the same verdict on all 1,111 commands holding `<<` and a cd word. The 20 KB /
7-heredoc command 335-365 ms, `git status && ls -la` 24.4-24.8 ms median.
```

### Tier-2 review fixes (2026-10-15)

```text
  - The later-pipe test matched a reader's name anywhere in the piped segment, so
    `| grep -c bash`, `| grep -i ssh`, `| grep -v su` and `| grep exec` kept a dropped body.
    A 19 KB `python3 -` body then went through destructive-guard line by line in 62 s against
    the 15 s timeout, and the `git reset --hard` after it ran unjudged. A segment led by grep,
    egrep, fgrep or rg is now a filter whatever its pattern names. Every other lead still
    counts a reader named anywhere after it (`| sudo -u postgres psql`, `| docker exec -i db
    psql`, `| php artisan tinker`), because a command-word-only test would drop those bodies;
    so `| awk '/bash/'` still keeps one, the over-read side.
  - Any `"$( )"` armed the later eval / -c / `$` test, so `git commit -m "$(cat <<'EOF' …)"`
    followed by `&& bash -c 'npm test'` read the message as commands. Only an assigned one
    does now: a `"` right after `=` (`x="$(`, `export X="$(`), as the unquoted form already
    required, so `--message="$(cat <<EOF …)"` still arms it.
Modes all and cd: the grep/rg rule changes nothing (cd mode names no shell and no ERE). The
`"$( )"` rule keeps fewer lines in cd mode after a commit-message body and a later eval or `$`
word, so a relative target there is judged. Every adopter's harness passed; destructive-guard
gains 10 checks (7 fail on the block before this change).
```

### Adopters and measured verdict changes (2026-10-15)

```text
Measured on 2,611 distinct `<<` Bash commands from local session transcripts plus 24
hand-written edge shapes, each old scanner against the block:
  - command-guard destructive-guard.sh, inert with SQL_CLIENT_RE: output identical on every
    command. 20 KB / 7-heredoc command 350-359 ms (old 348-351), `git status && ls -la`
    median 25.9-26.2 ms over 20 runs (old 26.3-26.6).
  - testing protect-tests.sh and security write-scan.sh, all, cd test: no change on the
    transcripts. On the hand-written shapes a cd after a quoted, commented, backticked,
    escaped or arithmetic `<<`, or in a body whose terminator is indented, blank-padded or
    missing, now counts (relative targets skipped). A cd in the body of a second heredoc on
    one line no longer counts.
  - code-review paths.sh cd_has_cd, all: the loose fallback is gone, because the block keeps
    the lines it guarded. 2 transcript commands with a cd inside a single-quoted argument and
    a real heredoc later now read as holding no cd.
  - git-workflow merge-checks.sh, all: 3 transcript commands, all from sessions building
    merge-checks itself, are no longer silent. Each had a `gh pr merge` line inside a
    multi-line quoted string after a quoted `<<`, which the awk had wrongly opened as a body.
    The same rule now reads a real merge on a line after a quoted `<<`, which the awk hid.
Every adopter's harness passed unchanged.
Not adopted: skill-router route.sh route_cmd_mask, which blanks bodies and masks quotes in
one pass for the command rows. code-review's file-content heredoc tracking (scan.sh,
paths.sh cd_classify), which reads a shell FILE's comments, not a command. The body skipping
inside bash-write-targets and bash-write-chunks, which are byte-locked blocks of their own.
```

## templates/blocks/write-scope.md

### Banner and canonical copy

```text
--- write scope ---------------------------------------------------------------
Canonical copy: templates/blocks/write-scope.md. Every hook defining a cc_scope_*
function must carry this block byte-for-byte (pc_shared_blocks).
```

### Why it exists

```text
database's guard.sh and security's write-scan.sh each skip a scratch target (a probe under
/tmp, a test fake outside the repo), and each held a hand copy of the rule. The copies had
already diverged: database judged a path not created yet by its nearest existing directory,
write-scan judged it whenever the dirname was missing. Both took the project root from
cc_state_root of the payload cwd, which follows the shell's cd, so with the shell in a sibling
repo a DROP TABLE migration written into the project was skipped, CLAUDE_PROJECT_DIR set or
not; before the rule existed (7caa8bd9) it asked. Tier-2 review B1 and B10, 2026-10-15.
```

### Contract

```text
cc_scope_init <state root> resolves, with cd and pwd -P, CLAUDE_PROJECT_DIR, <state root> (the
caller's cc_state_root of the payload cwd, empty for none) and $TMPDIR (default /tmp).
cc_scope_skip <path> is status 0 for scratch:
  - a target under neither root, when either is set, or
  - a target under the temp dir while the root holding it is not.
A path not created yet is judged by its nearest existing directory (cc_scope_dir). The roots
are a union, not CLAUDE_PROJECT_DIR alone: the project dir alone would skip a write into the
repo the shell cd'd into, which the cwd rule judged, so every target the hand copies judged
is still judged. cc_scope_root <dir> sets cc_scope_r to the root holding a resolved dir, the
state root first, so database's SQLite probe stops where it did when only the cwd counted; a
variable rather than stdout, so the caller pays no subshell.
```

### What it does not catch

```text
A sibling repo or worktree written by absolute path from outside both roots is skipped. With
no payload cwd and no CLAUDE_PROJECT_DIR only the temp-dir rule holds. With CLAUDE_PROJECT_DIR
set and no cwd, a target outside it is skipped where the temp-dir rule alone judged it; the
host sends a cwd on every tool call, so that is a harness shape. A directory symlinked out of
the project resolves out of it, so a write through it is skipped, as before.
```

### Adopters and measured verdict changes (2026-10-15)

```text
  - database guard.sh: scope_init calls cc_scope_init once, only for a target that would ask.
    A target under CLAUDE_PROJECT_DIR but outside the cwd's root now asks; with no cwd and
    CLAUDE_PROJECT_DIR set, a target outside the project dir is now skipped.
  - security write-scan.sh: the same two changes to its warnings, and a target whose
    directory is missing is judged by its nearest existing one (a PostToolUse target exists
    by then; no case found where it differs). A plain Write with CLAUDE_PROJECT_DIR set:
    34-35 ms per call against 34 ms (30 calls, two rounds).
guard.test.sh and write-scan.test.sh gain three scope cases each; the write into the project
from a sibling repo fails on the hand copies, the write into the cwd's repo and the target
outside both pass on both.
```

## templates/blocks/phase-file.md

`cc_phase_file <root> <session_id>` names a session's own phase sentinel,
`<root>/.claude/cc-phase/<key>.json`. It exists so the writer
(`taskmaster/scripts/phase-sentinel.sh`), the phase-guard block and every hand-written
reader (shape-guard, compact-capsule, announce, design-kit's unread-pick) compute one path:
a reader that drifted from the writer by one allowed byte would silently read no sentinel,
which means "proceed". `pc_shared_blocks` gates the copies. The mod kit's `phaseFile` is the
TypeScript mirror and is not gated against this block; its harness pins the same three keys.

The key drops every byte outside `A-Za-z0-9_-`, under `LC_ALL=C` so a multibyte character
drops whole bytes rather than stopping `tr`. A UUID loses nothing; `.` is excluded so no
key can be `..`. An empty key is status 1: the caller writes and reads nothing rather than
a file no session owns. Added 2026-11-12 (taskmaster 0.56.0).

2026-11-14: sentinels moved to `<root>/.cc-artifacts/cc-phase/` (same reason as plugin-state.md
above). `cc_phase_file_legacy` names the old `.claude/cc-phase/` path so a reader still sees a
sentinel written by a plugin from before the move; nothing writes there. Version skew is
fail-open: an old reader misses a new sentinel and its hook proceeds, as with no sentinel.

## templates/blocks/phase-guard.md

### Banner

```text
--- phase guard -------------------------------------------------------------
```

### Why the block file is named .md

```text
NOTE ON THE EXTENSION: this block is shell, not markdown. It is named .md because
template-engine.sh:50 hardcodes `<blocksdir>/<name>.md` for every include directive.
Teaching the engine other extensions is a change to a gated shared component and
is not worth it for one file — the engine only ever copies raw bytes.
```

### No directive in the block's comments

```text
Do NOT write a literal include or substitution directive in this file's comments:
includes are expanded once and not rescanned, but substitution runs over the whole
rendered text afterwards, so a directive quoted here becomes a missing-key error.
```

### cc_phase_guard: why the sentinel only narrows

```text
Stand down when the arc is in a phase this artifact does not own. The sentinel
only ever NARROWS: absent, foreign, stale or malformed all mean "everyone is
eligible", which is byte-for-byte today's behaviour. That is deliberate — the
plain-prompt path is the overwhelming case and must not change, so turn-taking
engages only once an entry command has actually declared a phase.
```

### cc_phase_guard: where the sentinel lives

```text
WHERE IT LIVES: <state root>/.claude/cc-phase.json, the root cc_state_root resolves
from the payload cwd. That function comes from the state-root block
(templates/blocks/state-root.md), which the reminder template includes just above
this one; a hand copy of this guard must paste it too, or the call fails and the
guard proceeds as if no sentinel existed. It read `<payload cwd>/.claude/` until
2026-09-25, and the payload cwd follows the model's `cd` (finding 2 of
rationale/2026-09-25-session-plugin-usage-review.md): a sentinel written at the root
was absent to a hook whose cwd had drifted into a subdirectory, and absent means
proceed. taskmaster/scripts/phase-sentinel.sh writes at the same root, so writer and
reader agree from any directory of the project.
```

### cc_phase_guard: reader contract

```text
Reader contract, in order:
  absent .............. proceed (no sentinel, no turns)
  jq missing .......... proceed (fail open, as every hook here does)
  unparseable ......... proceed
  session_id differs .. proceed (several sessions share one .claude/ dir)
  older than TTL ...... proceed, and unlink — a run that died mid-way must not
                        mute this project's channel in every future session.
                        The cited precedent .claude/task-runner/active-run.json
                        is cleared by a MODEL INSTRUCTION, which is why
                        candor's gate.sh (clause 4) says of it "Nothing clears it";
                        that gate survives only because it SPEAKS when it
                        blocks. A silent reader has no such remedy, so the TTL
                        is the whole of this one's safety.
  phase == our lane ... proceed
  lane is `any` ....... proceed (guards are not phase steps)
  otherwise ........... stand down, silently
```

### cc_phase_guard: why the TTL is short

```text
TTL is deliberately SHORT. Expiring early degrades to the status quo (the nudge
fires when it maybe should not); expiring late mutes a real channel. Those costs
are not symmetric, so this errs toward speaking.
```

### cc_phase_guard: how often it engages

```text
HOW OFTEN THIS ACTUALLY ENGAGES — state it plainly, because the answer is "less
often than the word turn-taking suggests". Four commands write a sentinel:
taskmaster:task (shape), task-runner:run (build), git-workflow:finish (ship), and
code-architecture:coding-task on its `trivial` verdict (build). A BARE PROMPT writes
none. So on the plain-prompt path — which this design's own notes call the
overwhelming case — no phase exists, every voice stays eligible, and what arbitrates
is the rank tiebreak, not the arc. That is collision-avoidance, not turn-taking.
Turn-taking engages once work enters through a command that declares a phase.

This is a real limit, not a defect to route around: nothing can observe "the arc"
without something declaring it, and inferring a phase from prompt text would be the
routing-table-in-shell that route-prompt.sh's own header refuses. The honest claim is
the narrow one — say the guard engages on the pipeline path, never that the
marketplace takes turns everywhere.
```

### cc_phase_guard: standing

```text
Standing: the GATE (pc_phase_guard) proves a hook READS the sentinel. No gate
can prove an artifact HONOURS it in every branch — that half is agent-graded.
```

### cc_phase_now: why it is published

```text
Also publishes cc_phase_now — the phase in force, or empty. The rank marker key
includes it, which is what lets a voice that stood down at one phase
claim a FRESH key and speak when its own phase arrives. Without it a rank claim
written on turn 1 outlives the eligibility that produced it and permanently gags
whichever hook is later the highest ELIGIBLE one.
```

### cc_phase_guard: why staleness is read from mtime

```text
Stale? mtime, not started_at — no ISO-8601 parsing in portable shell, and the
file is rewritten whenever the phase changes, so mtime IS the phase's age.
```

### cc_phase_guard: why the session test is nested ifs

```text
Nested ifs: a conjunction of two bracket tests here once tripped
chassis-template-tests.sh's "hook(plain): no extraGuard when null" assertion,
then a substring match over the whole rendered file. Since 2026-09-25 it pins the
trigger line instead — the state-root block carries that shape legitimately — so
the nesting is no longer load-bearing. It stays; it reads the same either way.
```

### cc_phase_guard: why it reads its own lane.tsv

```text
Our own lane, read from the plugin's OWN lane.tsv — never a sibling's, so this
works when the plugin is installed alone (spec S2b).
```

### cc_phase_guard: why phases are compared by position

```text
ORDERED, not equal. Exact equality was the first cut and it was a global mute: the
phases COMMANDS write (shape, build, ship) and the phases ADVISORIES declare
(understand, decide) are disjoint sets, so `want = have` was unreachable and every
phase-owning voice stood down whenever any sentinel existed. Only `any` lanes spoke.
The two vocabularies are disjoint for a real reason — "what phase is this command"
and "what phase does this advice belong to" are different questions — so the fix is
to compare position, not string.

An advisory speaks while the arc is AT or BEFORE its phase, and stands down once the
arc has moved PAST it. Clarify-the-requirements is useful at understand and shape; on
turn 40 of an executing build it is the defect this guard exists to kill.
```

### Closing banner

```text
--- end phase guard ---------------------------------------------------------
```

### Moved 2026-10-28

Below the pointer line; kept as one line, `No template directive in these comments: _expand_includes copies this file raw, then conditionals and substitution run over all of it.`:

```text
No template directive of any kind in these comments: _expand_includes copies this file raw, then conditionals and
substitution run over the whole text.
```

### 2026-11-12: this session's sentinel only

The reader takes the sentinel path from `cc_phase_file "$root" "$sid"` (the phase-file
block, included just above it by the reminder template; a hand copy must paste both, and
`pc_shared_blocks` now holds both copies byte-for-byte). The "session_id differs" row of
the reader contract is gone: another session's sentinel is a different file, never read.
Without `$sid` nothing counts, where before another session's sentinel counted.
`cc_phase_now` is now this session's phase, so the rank key no longer changes when another
session writes. The TTL sweep widened from the one file to every expired `*.json` under
`.claude/cc-phase/`; the reader still re-checks its own file's mtime after the sweep, so a
failed `rm` cannot make an expired file count. Residual (code review, 2026-11-12): the
sweep decides on mtime and `rm` runs a moment later, so a session that renames a fresh
sentinel over its own expired one inside that window loses the new one until its next
write. Milliseconds wide; recorded, not fixed. The nested-ifs session test and its
subsection above describe code that no longer exists. Why: `plugin-taskmaster.md` §
`plugins/taskmaster/scripts/phase-sentinel.sh`, 2026-11-12.

2026-11-14: reads `cc_phase_file`, else `cc_phase_file_legacy`, and sweeps expired sentinels in
both dirs. Harness: `scripts/smoke/hook-guard-tests.sh` (new dir, plus one legacy-dir case).

## templates/blocks/quote-match.md

Written 2026-10-29 when the block shipped (code-review 0.34.4), not moved from code. Standing: `recorded`; the byte-for-byte copies are a **gate** (`pc_shared_blocks`, pair `quote-match:cc_quote_match`).

### Why it exists

Improvement plan item 8 (`rationale/improvement-plan-2026-10-26.md`, row 8): a review finding that quotes code should quote what the file holds. Two callers judge the same rule: code-review's `scripts/quote-check.sh`, which `/code-review:review` runs before its verdict, and candor's Stop gate, which blocks a turn whose marked quote is not in the cited file (user decision 2026-10-29). Plugins install alone, so the rule is pasted, not sourced, and the two copies cannot drift.

### What it decides, and why that way

A wrong mismatch costs a reviewer a dropped finding and, in candor, a blocked turn; a wrong match costs one unchecked quote. Every rule errs toward the match.

- **Window ±3 lines by default.** A reviewer cites the line a hunk header or a blame excerpt gave, and the quote is often the statement above or below it. Seven lines tolerate that drift and still tell a quote from a line elsewhere in the file.
- **An optional fourth argument sets the window** (fix cycle 1, 2026-10-29): a whole number of lines either side, or `all` for the whole file. candor's Stop clause is specified to call it with `all` (m14 fix cycle 1), so it blocks only on a quote that is nowhere in the file: a blocked turn costs more than a review's dropped finding, and a citation a few lines off is the citation clause's business, not this one's. Anything else is status 2.
- **Three tries, as typed and then unescaped** (fix cycle 3, 2026-10-29): the quote as typed; then with one leading `+` or `-` dropped; then cut at its ellipses. Failing all three, every `\|` is read as `|` in the quote AND the window, and the three tries run again. Cycle 2 rewrote the quote in place before the `+` and `…` tries, so a true quote of a real `\|` (a grep alternation) failed whenever it also carried a `…` or a `+`: all 12 of 671 reference-implementation divergences the correctness review found had that shape. Unescaping the window too lets a table cell mixing the file's own `\|` with an escaped pipe (`'TODO\|FIXME' "$1" \| wc -l`) match.
- **`\|` is a Markdown table cell's escape** (fix cycle 2): a quote written in a table must escape its pipes, so `a | b` arrives as `a \| b`. Trying as typed first keeps a real `\|` in the file matching.
- **One leading `+` or `-` forgiven** (fix cycle 1 for `+`, cycle 3 for `-`): a reviewer copying a line from the patch keeps its marker. Dropping can only shorten the needle, so code that opens with `++` or `--` still matches. A `-` line is deleted code: the working file lacks it, but candor also searches the HEAD copy, which holds it.
- **ASCII whitespace and no-break spaces dropped, both sides,** not runs collapsed to one space: a collapse still fails `foo(a,b)` against `foo(a, b)`, a tab-indented file against a space-typed quote, and a call the file wraps over three lines against a quote typed on one. The window's lines are joined before the compare, so a quote may span lines. No-break space (U+00A0) is dropped too since fix cycle 3 (correctness review #12: the header said "every whitespace character" while only `[ \t\r\n\f\v]` was dropped, and a NBSP against a space blocked in candor); the header now names the set. Other Unicode spaces (U+2000-U+200A, U+3000) are not dropped.
- **Literal first, then `…`/`...` as cuts.** JavaScript's spread and Go's variadic `...` are code, so the quote is first matched as typed. Failing that, each ellipsis cuts it into parts that must appear in order; a leading or trailing one is then a suffix or prefix match, which is the brief's rule, and an inner one is an elided middle, which the brief did not name.
- **Under 8 non-space characters is status 0.** Counted after the cuts, in characters (UTF-8 continuation bytes are not counted), so `…;` or `x = 1` is never judged, nor a 6-letter Cyrillic word of 12 bytes.
- **Status 2 is checked first and never means a wrong quote:** a path that is not a readable regular file, over 1 MiB, a NUL in the first 8000 bytes (git's own binary test), a line that is not a whole number from 1. Past the end of the file is status 1: the file read and the text is not there.
- **The caller resolves the path.** candor already resolves a cited path its own way (`cite.sh`), and quote-check.sh resolves against the repository root; a block that searched too would answer the same question twice, differently.
- **Portable.** No shell function call, no `declare -A`, no GNU-only flag; the compare runs in one awk under `LC_ALL=C` (its one awk function, `found`, holds the three tries), the quote passed through `ENVIRON`, since `-v` would turn a `\n` in quoted code into a newline. Run under mawk 1.3.4 and busybox awk on 2026-10-29; bash 3.2 not run.

### What it misses

- A true quote that proves nothing about the finding, and a quote that matches anywhere in the window while the finding points at another line in it; with `all`, anywhere in the file.
- A file edited between the review and the check; text repeated within the window. A quote whose first character is a real `+` or `-` the file lacks matches with it dropped, and one holding `\|` matches a file with a bare `|` there.
- A Unicode space other than U+00A0 against an ASCII one.
- A quote holding a backtick, unless the caller reads a doubled-backtick marker (quote-check.sh does).

### Cost

Five processes per call (`wc`, `head | tr | wc`, `awk`). Through quote-check.sh, on findings quoting real tracked files of this repository (2026-10-29, Linux, mawk): 25 findings 93 ms, 200 findings 744 ms, median of 5. With `all` the awk reads the whole file, at most 1 MiB.

## templates/blocks/process-cost.md

Written 2026-10-29 when the block shipped (task-runner 0.49.9, overseer 0.7.4), not moved from code. Standing: `recorded`; the byte-for-byte copies are a **gate** (`pc_shared_blocks`, pair `process-cost:cc_process_cost`).

### Why it exists

The improvement plan's deferred "cost of the process" line (`rationale/improvement-plan-2026-10-26.md`, Deferred), built when the user asked for it on 2026-10-29, for task-runner and overseer only: when a `/task-runner:run` finishes and when overseer accepts a milestone, the person sees one plain line of what the process itself cost since it began — subagents, tokens with cache reads apart, minutes — measured from the session's own transcripts, never estimated, and with no prices, because prices change and the transcript carries none. Two callers, task-runner's `scripts/run-cost.sh` and overseer's `program.sh accept`; plugins install alone, so the counting is pasted, not sourced.

### What it decides, and why that way

- **The transcript is found by globbing `~/.claude/projects/*/<session id>.jsonl`,** never by rebuilding the project slug: a session opened in one directory and moved into a worktree keeps its transcript where it started (this session's first `cwd` is the main repository, its transcript sits in the worktree's directory). A session id holding anything but letters, digits, `-` and `_` is refused before it reaches the glob.
- **Agent transcripts are `subagents/agent-*.jsonl` and `subagents/workflows/*/agent-*.jsonl` beside the main one.** The first holds subagents and forks: a fork at spawn depth 2 (2026-10-15) sat there beside its parent's siblings. The second holds Workflow agents, one directory per workflow run (`wf_<id>/`, with `.meta.json` and `.prefix.json` beside each transcript, `agentType` `workflow-subagent`). That layout was read on one CLI 2.1.295 session, `e87bdd99`, 23 Workflow agents; that 2.1.310 writes it the same way is assumed, not measured. Fix cycle 1 (2026-10-29) added the second glob: the first version read only `subagents/agent-*.jsonl`, so a Workflow run counted nothing. Forked skills were not found in any transcript of this project to check where they write.
- **Every record counts by its own timestamp, at or after `<since>`, in the main transcript and in every agent transcript alike.** The first version counted a subagent transcript whole when its first record came after `<since>` and not at all otherwise, so a resumed agent's later work was lost and an early agent's whole cost was dropped (fix cycle 1). A record with no timestamp is not counted: it cannot be placed.
- **Once per `message.id`, across all files.** One API response is written as one record per content block, each carrying the same usage; m2 measured a 2.15× overcount without the dedupe (`scripts/turn-cost.sh`). The first record of an id stands for the request; the main transcript is read first, so a record a fork copies from its parent counts once, in main. A `<synthetic>` record (a locally generated notice) is skipped, as turn-cost.sh skips it.
- **Tokens are the four top-level usage fields:** `input_tokens`, `output_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens`. The per-iteration breakdown under `usage.iterations` is not added again. Cache reads are summed apart and shown as a share of the total.
- **Agents are the agent transcripts holding at least one counted record** (fix cycle 1). The first version counted the main thread's `Agent`/`Task` calls, which misses Workflow agents (spawned by a `Workflow` call) and every agent an agent spawns. A transcript whose records are all before `<since>`, untimed or copies of an id already counted is not an agent here.
- **`<since>` is epoch seconds or ISO-8601 with `Z` or an offset;** a time with no zone is refused, because ISO-8601 reads it as local time and the transcript is UTC. A space for the `T` and fractional seconds are accepted.
- **One jq process reads every file once,** line by line with `fromjson`, so a torn last line of a transcript still being written is skipped instead of failing the whole read; `input_filename` tells the main transcript from an agent's. The label is local time, `HH:MM` today and the date before it otherwise; the numbers are `M` with two decimals from 999,500 tokens, rounded `k` from 1,000.
- **Status 0 always.** A cost line that fails a run's closing step or an accept would make the measurement the thing that breaks the work; every failure is `Process cost: unknown — <reason>`.

### What it misses

- Another session's transcript: a run or milestone that spans sessions shows only the session that prints the line.
- Compaction: it writes no usage record, so its tokens are not in any figure.
- Records without a timestamp (none carried usage in the transcripts read), and any usage a transcript does not record.
- An agent writing its transcript anywhere but the two globs.
- Prices, and the difference between a cheap and an expensive model: a token is a token here.

### Checked (2026-10-29, CLI 2.1.310, this repository's overseer session)

Against an independent per-record count in Python (the same rules, written apart: every record at or after `<since>`, once per message id across files, `<synthetic>` skipped, agents = agent transcripts with a counted record), with the block's `tok` formatting removed:

- the m15 window, since 2026-10-29T12:49:05Z: 2 agents, main 5,694,428 and subagents 50,769,082 tokens, 98% cache reads, in both; 69 files read (main and 68 agents);
- a 3-hour window: 5 agents, main 20,004,965 and subagents 82,404,678, 95%, in both;
- the 2.1.295 session `e87bdd99` since 2026-10-12: 23 agents, all Workflow agents, main 9,240,244 and subagents 197,806,242, in both.

turn-cost.sh prints requests and an estimated spend, not tokens; its request count over the same instant equals the Python count of main-thread requests (8 = 8, 29 = 29). Its `--workflow` mode finds no blocks for this session: the session's first `cwd` is the main repository while its transcript sits in the worktree's directory, and that mode needs both to name one project. Before fix cycle 1 the same two-step check, under the old whole-transcript rule, matched too (4 = 4 and 136 = 136 requests; equal token sums over an hour and a day).

### Cost

One jq process per call, plus two globs. On this session's transcripts (20 MB main, 68 agent transcripts totalling 177 MB), 1.83–1.84 s over three runs, Linux, jq 1.8.1: every file is read whatever `<since>` is. Not run under bash 3.2 or an older jq.

## templates/blocks/phase-writer.md

2026-12-30: the block is gone, and with it the search and the fallback. Both served plugins installed alone; since the ccm-* plugins became the only ones (2026-12-29) `phase-sentinel.sh` ships in the same plugin as the three `phase.sh` that ran the block, so its first step always answered. Each `phase.sh` now runs that file with its caller's arguments. Compared on 29 calls in scratch projects, one difference: two equal writes within one second no longer print "wrote no per-session sentinel; writing it here", which was false. What follows is history.

Written 2026-12-08 when the block shipped (task-runner, git-workflow and code-architecture `scripts/phase.sh`; backlog P03, rows WP7, F47, H07), not moved from code; round 2 the next day. Standing: `recorded`; the byte-for-byte copies are a **gate** (`pc_shared_blocks`, pair `phase-writer:cc_phase_(writer|newest|run)`), the resolver's and the fallback's behaviour is a **gate** through `plugins/task-runner/scripts/__tests__/phase.test.sh` (CI runs every plugin harness, under bash 5 and bash 3.2), and a command, agent or skill telling the model to write or delete the sentinel by hand fails `validate.sh` (`pc_phase_handwrite`).

### Why it exists

Four places found taskmaster's `phase-sentinel.sh` from another plugin, each its own way. git-workflow's `commands/finish.md` tried the source-checkout sibling, then `find ~/.claude/plugins/cache -path '*/taskmaster/*/scripts/phase-sentinel.sh' | sort -V | tail -1`, with no step for the copy the host loaded (F47). code-architecture's `commands/work.md` described the CLI's `installPath` step in prose for the model to run. task-runner's `register-run.sh` had the fullest chain in code (sibling, `claude plugin list --json`, its own marketplace by version name, the cache-wide find). Three of the four also wrote the sentinel JSON by hand when the writer missed or was older than 0.56.0, while `phase-sentinel.sh` called itself the one writer (H07), and `task-runner/commands/run.md` deleted the file by hand at the run's close. Plugins install alone, so the resolver cannot be sourced from one place: it is a block, pasted whole into one small script per calling plugin, `scripts/phase.sh`, which is its header, the state-root, phase-file and phase-writer blocks, and one line calling `cc_phase_run`.

### What it decides, and why that way

- **The order:** the source-checkout sibling `<plugin_root>/../taskmaster` (it exists only in a source tree, `plugins/<name>/`, where it is the copy matching the caller's commit; an installed plugin sits at `<cache>/<marketplace>/<plugin>/<version>/` and never has it); the registry (decision K1, 2026-12-06: the installPath the plugin registry records, before any cache-wide search); the caller's own marketplace's newest; the cache-wide newest, said on stderr.
- **The registry is `claude plugin list --json` when the CLI is on PATH, else `installed_plugins.json`.** The existing resolvers (overseer's `skill-path.sh`, task-runner's `register-run.sh`) used the CLI, and it alone knows `enabled`; the file is read when there is no CLI, or the CLI fails, times out or prints something that is not the expected array. Both go through one jq program, so they rank the same way. The CLI runs from `<root>` with stdin closed, under `timeout 10`, else `gtimeout 10`, else perl's `alarm` in exec form, else none (round 2: the coordinator's review found it could hang `/git-workflow:finish`, `/code-architecture:work` and `register-run.sh`). Observed 2026-12-08 on the owner's machine: the file is `{"version": 2, "plugins": {"<name>@<marketplace>": [{scope, projectPath?, installPath, version, …}]}}`, scopes `user`, `project`, `local`; the CLI prints an array of rows with `id`, `scope`, `enabled`, `projectEnabled`, `projectPath` (null for user scope) and `installPath`, and listed this worktree's `local` taskmaster row among 115 taskmaster rows, almost all other projects'. A version-1 file (each plugin's value one object, no scope) is read too, its row as a user install (round 2).
- **Which row:** an install for this project only. This project is `<root>`, the caller's `--cwd` (round 2: a project-scope install recorded from a subdirectory), `CLAUDE_PROJECT_DIR`, each also physically, and, for a project-scope row only, the main checkout of a git worktree (the parent of `git rev-parse --git-common-dir`): a linked worktree shares the main checkout's tracked `.claude/settings.json` but not its untracked `settings.local.json` (round 2). Another project's `project` or `local` row is never used. Rank local, then project, then user: Claude Code's settings precedence and stack-scan's `references/sync.md` (the first cut ranked project first, from the brief; the coordinator corrected it in round 2). Within a rank, the higher version directory name by `sort -V`. The name alone, never the full path: over full paths `sort -V` orders by marketplace name first, so `a-cache/taskmaster/0.10.0` lost to `z-cache/taskmaster/0.9.0`. A tie on the name keeps the first row seen. An installPath with no `scripts/phase-sentinel.sh` (an update moved it) is skipped. A row with another scope and a projectPath is skipped.
- **Not installed.** A registry that was read and names no enabled taskmaster at all (any scope, any project; a disabled one counts as none, from the CLI) means no writer: `cc_phase_writer` prints nothing, status 1, nothing on stderr. Copies left in the cache are not used then: they are code the user uninstalled. A registry naming taskmaster only for other projects, or only stale installPaths, goes on to the marketplace and cache steps instead (code review, 2026-12-08: a session in a git worktree, or one whose CLI was launched in a subdirectory, otherwise wrote nothing where its loaded taskmaster should have).
- **The fallback writer (round 2, the coordinator's correction to the brief).** The brief said a host without taskmaster gets no sentinel "as today"; on 3aa2dd12 `register-run.sh` (lines 122-141), `finish.md` and `work.md` each wrote it by hand then, and approaches, debugging, api-design, design-kit and skill-router read that file to stand their reminders down. So `cc_phase_run` carries one fallback, byte-locked with the rest of the block: with no writer, or with a writer that exits 0 and leaves no per-session file it wrote (a taskmaster before 0.56.0; the file is compared with what it held before the writer ran, and must name this phase, owner and session), a `write` puts `{"phase","owner","session_id","started_at"}` at `cc_phase_file`, through a `.$$.tmp` beside it and a rename, with the directory's `*` `.gitignore`, the same minimal file the hand-writes made; a `clear` removes this session's file and its legacy twin. It refuses a phase outside the arc and a write without `--owner` or `--session` (exit 3), as the writer does, so the typo the writer exists to catch is caught here too. It is silent when no writer ran and says so on stderr when a writer left nothing, as register-run did. A writer that refuses (non-zero) is final: no fallback.
- **`cc_phase_run` holds the wrapper.** The `--cwd` scan (both `--cwd <dir>` and `--cwd=<dir>`, the forms `phase-sentinel.sh` takes; its harness pins both), the root by `cc_state_root` and the sentinel path by `cc_phase_file` (blocks calling other blocks' functions, as `phase-guard.md` does), the run and the fallback. It sat in each `phase.sh` outside the block in the first cut, where `pc_shared_blocks` could not see it (structural review, 2026-12-08).
- **`CLAUDE_CONFIG_DIR`** moves the registry and the cache with it; the old code read `$HOME/.claude` only.
- **Safe under `set -euo pipefail`:** every capture that may fail carries its own `|| …`, no pipeline ends on an early-exiting reader, and the functions return a status instead of exiting. No arrays, no `mapfile`, no `local -x` (bash 3.2); arguments pass as `${1+"$@"}`.

### What it misses

- An install recorded under a path that is none of `<root>`, the caller's `--cwd`, `CLAUDE_PROJECT_DIR` or (project scope) the main checkout reads as another project's, so the marketplace or cache step picks the copy instead of the registry.
- Without the CLI, a disabled install counts: the file does not record `enabled`.
- Without jq, the registry is not read at all; the marketplace and cache steps still run, so a copy left in the cache after an uninstall can run.
- A CLI that outlives its timeout through a child holding stdout: `timeout`/`gtimeout` end the CLI, and the capture still waits for the child (as task-runner's `review-skip.sh` notes for perl and busybox); with neither nor perl, no timeout at all.
- Whether the copy it picks is the one Claude Code loaded, when it comes from the marketplace or cache steps.
- The fallback's format and the writer's are kept equal only by the harness's real-reader case (taskmaster's `remind.sh` stands down on the fallback's file); a writer format change elsewhere is not compared.

### Checked

`plugins/task-runner/scripts/__tests__/phase.test.sh`, every path with a space in it. 2026-12-08: 30 cases at the first cut, nine mutations of the block each turning at least one red: full-path sorting (2 cases), no not-installed stop (3), no stale skip (7), the rank order reversed (4), no CLI (2), `enabled` ignored (1), no own-marketplace step (2), no physical-path match (1), `CLAUDE_CONFIG_DIR` ignored (1). The review round added four, each red on the first cut: a git worktree of the project, an install only for another project, `--cwd=<dir>`, and `cc_phase_run` under `set -u` with no arguments. 2026-12-09, round 2: the fallback (not installed, a writer that writes nothing, a refused phase, no session, clear), local first, a subdirectory install, a worktree's local install not matched, a version-1 registry, a hanging CLI (a stub `exec sleep 60`, ended in 10 s), no jq, and a real reader (taskmaster's `remind.sh` speaks without a sentinel and stands down on the fallback's); each red with its fix reverted (`.scratch/REPORT.md`, Round 2).

## templates/blocks/run-live.md

Written 2026-12-09 when the block shipped (task-runner 0.68.12, PR #362 round 2, backlog P01; the coordinator's Q3), not moved
from code. Standing: `recorded`; the byte-for-byte copies are a **gate** (`pc_shared_blocks`, pair `run-live:cc_run_(live|scopes)`),
the behaviour a **gate** through task-runner's `drift.test.sh` and `scope-hook.test.sh` (CI runs every plugin harness, under
bash 5 and bash 3.2).

### Why it exists

Two task-runner hooks decide whether a registered run owns the turn: `scope.sh` warns on edits outside the run's scope, and
`drift.sh`, the ad-hoc nudge, stays silent wherever scope.sh speaks. Each had its own test. scope.sh stood down on another
branch, on a run whose cards were all closed, and when no scope file was newer than the run; drift muted on any
active-run.json, later on one under 24 h old naming this session. So both were silent on a run on another branch, and both
spoke on an abandoned one. One block, pasted into both hooks, makes both read "a live run" alike; scope.sh then also needs a
scope file, and drift does not (an inline run writes none, and its request names no file).

### Contract

- `cc_run_live <tr_dir> <root> <session_id> <card-status.sh>`: status 0 when `<tr_dir>/active-run.json` is readable; it, the
  index its `index_path` names (relative to `<root>`, a symlink followed) or a scope file was modified within `cc_run_ttl_min` (1440); its `session_id` is
  absent, or equals `<session_id>`, or `<session_id>` is empty; its `branch` is absent, or HEAD is detached (a track leaf), or
  it equals the branch `<root>` has checked out; and the index is unreadable or holds a card whose status word
  (`card-status.sh --list --words`) is not one of `card-status.sh --closed`. Else 1.
- `cc_run_scopes <tr_dir>`: each readable `scope.json` / `scope-*.json` there not older than active-run.json, one per line;
  "older" is `-nt`, and `find -newer` when bash's whole-second `-nt` cannot order the two.
- Needs jq, git and find; the caller passes card-status.sh's path (both hooks: `$(dirname "$0")/../scripts/card-status.sh`).

### What it does not catch

A run idle past the TTL (nothing written to active-run.json, its index or a scope file for a day, one long card) is dead to both
hooks until a card moves or arms its scope file. A card-status.sh that fails reads every card open, so the run stays live. A scope path holding a newline.

## templates/blocks/run-state.md

Written 2026-12-10 when the block shipped (skill-router 0.35.4, brain 0.5.3, taskmaster 0.68.15, code-review 0.39.4; backlog P07, rows WP12, F50), not moved from code. Standing: `recorded`; the byte-for-byte copies are a **gate** (`pc_shared_blocks`, pair `run-state:cc_run_(state|get)`), the behaviour a **gate** through task-runner's `run-state.test.sh`.

Four hooks in four plugins read task-runner's `active-run.json` and scope files with code of their own, and none read `scope-<id>.json` (F50) or could tell a live run from an abandoned one. Plugins install alone, so task-runner's `scripts/run-state.sh` cannot be sourced: the block finds it and runs it, and each caller keeps its own read for status 1.

- **Not `phase-writer.md`'s chain** (that block is gone since 2026-12-30). That block asks `claude plugin list --json` first. Measured 2026-12-10: 0.81-0.85 s a call, and one caller runs on every Edit. So the registry file is read (19 ms with a 60-row registry), and `enabledPlugins` in the project's and the user's settings stands in for the CLI's `enabled`: the first of settings.local.json, settings.json, the user's settings.json that names the plugin decides. Its marketplace and cache steps are left out too: a copy the registry does not name for this project is not one to run from a hook, and the caller has its own read.
- **Nothing is said.** A missing, older or failing script is status 1 with no output; the callers are hooks whose stderr a user sees.
- **`run-state.sh` itself:** 17 ms on a live run, 35 ms at worst (every probe), bash 5, 2026-12-10.
- **What it misses:** an install recorded under a path that is none of the root, the payload cwd, `CLAUDE_PROJECT_DIR` or (project scope) the main checkout; a plugin turned off by managed settings. Both end in the caller's own read or in a read of the same files by another version.

## templates/blocks/card-file.md

Written 2026-12-10 when the block shipped (taskmaster 0.68.14, task-runner 0.68.15; backlog P04c, rows L354-Q1, L354-Q4, L354-Q7). Standing: `recorded`; the copies are a **gate** (`pc_shared_blocks`, pair `card-file:cc_card_(file|depends)`), the behaviour a **gate** through `card-set-lint.test.sh`, `lint-on-write.test.sh`, `card-lint-observability.test.sh` and `plan-overlap.test.sh`.

Four scripts in two plugins decided which numbered file is a card, with three different tests, and two carried one awk for `<depends-on>` under a comment saying nothing compared the copies. Plugins install alone, so task-runner cannot source taskmaster's file: it is a block, pasted into taskmaster's `scripts/card-read.sh` (which its lints and hooks source) and task-runner's `scripts/plan-overlap.sh`. Both functions sit in one block because plan-overlap needs both and a script pasting one alone is held to the whole.

What counts as a card, and why each arm: a `<card>` line (indented or not, as every other card tag may be) or a `**Verify:**` label (the legacy shape card-shape-lint accepts); else the index naming it, by whole file name (`1-a.md` is not named by `11-a.md`; `_03-c.md_` in italics is), by a row opening with its number, or by its number on a milestone's `Cards:` line. A `00-` file never is. Residual: a notes file the index mentions by name is a card; so is one that shares a card's number (`03-notes.md` beside `03-foo.md` and a `| 03 |` row) or quotes a card or a `**Verify:**` label.

Until 2026-12-10 (backlog row L384-F1) the fence test flipped on either mark, so a `~~~` line inside a ``` fence closed it there: an example `<depends-on>` after it was read as the card's, and the closing mark then hid the card's own. A fence now closes on the mark that opened it, in a run at least as long, as `card_criterion_refs` in `card-read.sh` does for the mark alone. Three backticks with inline code on their line open none. Any indentation still counts, as a card's elements may be indented. Residual: a fence nested in one of the same mark and length (an outer ``` holding a ```xml) reads as closed at the inner mark, info string or not, as before; CommonMark would keep it open and the card's `<depends-on>` after an unbalanced pair would be hidden, the worse miss.

## templates/blocks/milestone-heading.md

Written 2026-12-10 when the block shipped (taskmaster 0.68.14, task-runner 0.68.15; backlog P04c, row L357-F2). Standing: `recorded`; the copies are a **gate** (`pc_shared_blocks`, pair `milestone-heading:cc_milestone_awk`), the behaviour a **gate** through `index-lint.test.sh`, `plan-overlap.test.sh` and `park-check.test.sh`.

index-lint.sh, plan-overlap.sh and park-check.sh each parsed a milestone heading; #357 aligned their tests by hand on plan-overlap's case pattern `##*[Mm]ilestone\ *` and left three copies. The block is a shell function that prints an awk function, because two of the readers are single awk programs: `awk "$(cc_milestone_awk)"'…'`. A shell function name is what `pc_shared_blocks` finds. `milestone_id()` returns the whole line for a heading that holds "milestone " out of the grammar's form: that is the id plan-overlap and park-check already gave it, and index-lint tests for it to FAIL `milestone-heading`. It is printed with `printf`, not a here-document, which needs a temp file.

## templates/blocks/human-prompt.md

Written 2026-12-19 when the block shipped (task-runner 0.69.8, command-guard 0.13.0; open finding W14c item 3). Standing: `recorded`; the copies are a **gate** (`pc_shared_blocks`, pair `human-prompt:cc_human_jq`, fixture `gate-fixtures-check.sh` "a human-prompt copy dropping an opening it skips is named"), the behaviour a **gate** through `drift.test.sh` and `destructive-guard.test.sh`.

task-runner's `hooks/drift.sh` (the request edits are compared against) and command-guard's `user_asked_branch_delete` (the message that may pass a remote branch delete) each carried their own jq test for "a message the user typed". They had drifted: the guard's skipped any message opening with `<`, IDE context included, so a later "keep the branch" typed in an IDE was passed over and an older "delete it" let the delete through; drift dropped the IDE text first. The block holds drift's text, because `drift.test.sh` already held those defs equal to candor `gate.sh`'s CLOSING_JQ. The guard adds `.isSidechain != true` outside the block: whether a subagent's own transcript, all sidechain, should yield no request is drift's open question (skill-router's residual on `transcript_path`), not decided here. Like milestone-heading, it is a shell function that prints text the caller's program puts first (`"$(cc_human_jq)"'…'`), since `pc_shared_blocks` finds function names. Pasted 2026-12-19 into candor `hooks/gate.sh` (TEXT_DEFS, CLOSING_JQ and `run_aside`, candor 0.18.12) and ui-ux `hooks/ui-check.sh` (its prompt event, beside a copy of drift's `typed`, ui-ux 0.36.0); each changed what counts as the person's last prompt there, told in `plugin-candor.md` and `plugin-ui-ux.md`.

2026-12-19, open finding W18: `typed` (a slash command whose `<command-args>` hold more than blanks) moved into the block. drift.sh and ui-check.sh each carried a copy, ui-check's commented "as drift.sh defines it"; both now read `human or typed` from one definition. command-guard and candor paste it and do not call it: the branch-delete pass wants the user's own sentence, and candor's readers take `human` alone. candor's reversal clause moved from its own "any user line with text" to `human` the same day (`plugin-candor.md`). Standing: the copies a **gate** (`pc_shared_blocks`); `typed` a **gate** through `drift.test.sh`'s two slash-command cases and `ui-check.test.sh`'s bare slash command case.

2026-12-19, review R3 finding 1: `human` named its rejected openings as "anything opening with `<`", so a prompt the person typed starting with markup (`<Hero> overlaps the nav, fix it`) was no prompt in any of the four hooks: ui-check kept the turn chain and the told list, drift compared the edits with an older request, candor's readers looked past it. It now rejects a fixed list of harness openings, read with `startswith` (no regex compiled per entry): `<task-notification`, `<command-name>`, `<command-message>`, `<command-args>`, `<local-command-` (stdout, stderr, caveat), `<system-reminder>`, `<hc from=`, `<relay from=` (the coordinator relay `templates/reminder-hook.sh.tmpl` § relayQuiet names), `<ide_` (an entry of IDE context alone, which `ide_skip` keeps whole), `<create-pr-command>`, `<bash-input>`, `<bash-stdout>`, `<bash-stderr>`, and `cc_prompt_frame`'s `<agent-message`, `<cross-session-message`, `<ci-monitor-event`, `<side-sessions-event`, beside the four text openings it already had. The list is every tag opening this repository's hooks name, plus the shell-mode tags the task named; over this project's 28 main-session transcripts (run 2026-12-19), the non-meta user entries with no tool result whose text opens with `<` were `system-reminder` (11), `command-name` (8), `task-notification` (7), `local-command-stdout` (5) and `command-message` (5), all listed; across its 993 transcript files, subagents and meta entries included, one more opening appeared, `<!--`, which the list does not name and so reads as typed. `cmd_args` (a slash command's `<command-args>` text) left `typed` as a def of its own, because candor reads a slash command's prompt as its arguments. Residual: a harness frame the list does not name reads as typed; `<wake reason="mention">` and `<artifact-view-context>` are a person's message and action by the 2026-12-18 notes, so they are not listed. Standing: the copies a **gate** (`pc_shared_blocks`); the markup prompt a **gate** through `ui-check.test.sh` "a prompt the person types opening with markup" (red with `startswith("<")` restored, run 2026-12-19); command-guard's copy is re-pasted by the coordinator after its own fix.

2026-12-19, review V1 finding 1 (high): `typed` took any non-meta string entry containing `<command-name>` anywhere, past `human`'s frame list and `isCompactSummary`. So `<hc from="lead"><command-name>/x</command-name><command-args>Delete feature/x on origin.</command-args></hc>`, a relayed prompt, was a slash command the person typed, and its arguments passed command-guard's remote branch delete, which the CHANGELOG says a relayed prompt never does. `typed` now requires the lead (after `ide_skip`) to open with `<command-message>` or `<command-name>`, the two orders the host writes (this repository's fixtures hold both), and no compaction summary. Every slash-command fixture in the four hooks' harnesses opens that way; all four stay green. Not checked: whether a skill or slash command the model invokes itself leaves the same tags without `isMeta`; one that does reads as typed. Standing: the copies a **gate** (`pc_shared_blocks`); the rule a **gate** through `destructive-guard.test.sh` "the latest typed message keeps it; a relayed or summarised slash command is none" (red on the previous hook, and with each clause planted back: `human-prompt-typed-lead`, `human-prompt-typed-compact` in `scripts/gate-mutations.tsv`).

## templates/blocks/build-ask.md

Written 2026-12-22 when the block shipped (review of the 2026-12-21 render-kit and intake branch, findings H1, M3 and M4). Standing: `recorded`; the copies are a **gate** (`pc_shared_blocks`, pair `build-ask:cc_build_ask[a-z_]*`), the behaviour a **gate** through taskmaster's `build-ask.test.sh`, which runs every copy on one prompt set, and each hook's own harness.

Four hooks asked "does this prompt ask to build or redesign a product surface": taskmaster `intake.sh` (`intake_surface_ask`), craft-layer `look-first.sh` and `render-nudge.sh` (`build_ask`, a copy of intake's plus want/need) and all-plugins `notice.sh` (a regex of its own). They had drifted: only craft-layer read "want/need a <surface>", so site-A-1's "We want a full website… Build it now" armed look-first but not intake; only notice read a noun-first "Single page landing for a Blender render studio, build it"; "build the app" was a compile in three and an ask in notice. The block is the intake test plus the three readings the copies had added, decided once: want or need counts before a, an or new (three of four copies already read it); a noun-first sentence counts when a site, landing, homepage, app, storefront or portfolio is followed within ten words by build, create, design, redesign, restyle or craft it/one/this/that (notice's rule, its 60 characters as ten words; make dropped, since "the app is slow, make it faster" is no build); a sentence opening with a question word is skipped (notice's clause filter, so "should we build a site?" is silent everywhere, where intake and the craft-layer hooks had read it as an ask). "build the site/website" joined the compile nouns (finding M3: "the CI fails to build the site, fix it" armed intake and look-first), except with a fresh-folder signal, so "build the site from scratch" still counts.

`cc_build_ask_head` is the one normalizer: IDE context and system-reminder spans, fenced code and backtick spans cut, then the first 400 characters; a record still opening with `<` is a harness frame. It reads \003-separated records, so `cc_build_ask_seen` hands it a whole transcript's prompts in one awk run. Finding H1: look-first and render-nudge dropped any prompt opening with `<`, so a prompt typed in an IDE (its `<ide_opened_file>` or `<ide_selection>` block first, the shape candor's `gate.test.sh` replays) never armed them; the IDE spans are now cut before that test. Residual: a harness frame that opens with something else than `<` reads as typed; an ask in the passive, after make or improve, past 400 characters or 5+ words from its noun is missed; the noun-first rule also reads "our app needs a hero, design it", a feature, as an ask. Measured: none beyond the harnesses; no live session replayed.

Same day, the branch review's H1: the noun-first rule looked only at the word after the noun, so "The app needs a new migration for orders, create one" and "Fix the login bug in the app, then build it" read as asks, and since `cc_build_ask_seen` reads every typed prompt, one of them armed look-first (which denies a migration write in a Laravel+Vite repo) and intake for the rest of the session. Now a stop-list noun anywhere between the noun and the verb ends the reading; "build it" after app, site or website with no fresh-folder signal is a compile, the noun-first twin of "build the app"; and a prompt whose first verb is fix, debug or repair is no ask without a fresh-folder or rework signal. Both prompts and "fix the checkout bug, then build it" joined `build-ask.test.sh`'s negatives, the first two red before the fix. New residual: "a website for my bakery, build it" with no fresh-folder signal is missed, and so is a fix-led prompt that also asks for a new surface ("fix the footer, then build a landing page").

2026-12-22, seven misreads found by the Opus 5.6 audit's effort runs and confirmed with a probe. Two asks were missed ("Build a Next.js landing page for my bakery", split at the dot; "Create a clean, modern landing page", stopped at the comma) and five other prompts read as asks ("Don't redesign the page, just fix the padding bug"; "Create a design for the retry queue"; "Create the app migrations for orders"; "The new design breaks the app on Safari"; "Build the iOS app and fix the type errors"). The rules now: a dot ends a sentence only before a blank or the end; a comma passes after a listed or hyphenated adjective; a verb near a negation is no ask, in both word orders; build, design, plan and the other verbs that are also nouns are nouns after an article, an owner or a surface noun; "a design for" or "of" needs a surface in its object; "build the app" stays a compile with platform words between; make, generate, scaffold and implement count before a, an, new, me, us or landing. The stop list lost its plurals (`engineering()` strips them) and gained the nouns the probes hit.

A first version let a comma pass after any one or two words and stopped only at a list of verbs. An independent agent, which wrote its prompts before it read the code, showed that this scored no better than the old block on ordinary prompts and misread new ones ("create a backup, restart app"); the adjective list replaced it. Measured, old block then new, false yes and false no: 68 prompts written by the author, 34 wrong then 1; the agent's first 133, 0 and 37 then 0 and 27 (seen before the second version was written); its 71 probes for bugs, 34 and 14 then 13 and 5; its 120 new prompts, run once on the final text, 0 and 22 then 0 and 20. So the block rarely interrupts engineering work, and still misses nearly half of the asks a person may type: they use a verb or a noun on no list (come up with a logo, build a kanban board). More words would raise that slowly; a reader of meaning would be another design. Over this project's 220 distinct typed prompt heads no verdict changed. New residuals: "create a fresh design for the blog" and "a design for my bakery", asks before this change. Run under mawk and busybox awk, and the first version under gawk; not under the macOS awk. The review of the pull request found that intake.sh drops a transcript prompt holding none of its own `intake_verbs` before it asks this block, so its send-back never fired after "make a website"; the list now holds every verb the block knows (gate: `intake.test.sh`, "the first all-technical batch after 'make a website' is sent back").

## templates/reminder-hook.sh.tmpl

### Off switch

```text
OFF SWITCH. CC_REMIND=off silences every reminder hook in the marketplace —
the reminder twin of the boost hooks' CC_BOOST. Environment is the one state
independently-installed plugins genuinely share. The cc_remind option in /config
silences only this plugin's reminder hooks; a set CC_REMIND still wins over it.
```

### Trigger narrowing

```text
TRIGGER NARROWING (the boost hooks' C17 pattern, applied to reminders). The
keyword used to be grepped from the WHOLE prompt, so a pasted transcript, a
task notification, or a request to change the hook itself fired the nudge.
In order: drop fenced code and backticked spans; read only the head of the
prompt (a pasted log buries its keywords deep); refuse prompts that are
ABOUT the reminder machinery; refuse this hook's own output echoed back.
LIMITATION (honest scope): heuristic, not parsing — an unquoted keyword in
the head still fires, a real request past the head no longer does.
CC_REMIND=off is the reliable control, this is the cheap one.
```

### is_about_hooks: why the noun must start a word

```text
The noun must START a word: `[ -]` before it, or the verb abutting it directly.
Without that separator `fix the webhook handler` matched `...web`+`hook` and
silently disarmed the nudge on any webhook/API prompt — measured 2026-09-15.
```

### is_own_echo

```text
own suggestion quoted back = transcript, not intent
```

### is_question_only: question-shaped prompts

```text
QUESTION-SHAPED PROMPTS (misfire regression, live transcript 2026-08-25). The
trigger is a bare verb list matched anywhere in the head, so "can I BUILD a
tool on Claude Code?" and "if we needed to BUILD from scratch, what would you
do?" both scored as work-shaped. Asking WHETHER to do the work is not asking
for it, and a clarify nudge on a question is pure noise: the deliverable is
prose, and there is no edit for the nudge to sit in front of.

CLAUSE-LEVEL, not prompt-level, because one prompt can do both ("that looks
wrong. fix the parser"). Split the head into clauses, keep only those actually
carrying the trigger, and stand down only when EVERY one of them is
interrogative — a clause counts as interrogative when it ended in `?` or opens
with a question word. A single imperative trigger clause is enough to speak.

LIMITATION (honest scope): heuristic, not parsing. "how do I add caching?" is
refused even though the user may well want it built; the nudge returns on their
next, imperative, prompt. A delayed nudge is the cheaper error than a false one,
and CC_REMIND=off remains the reliable control.
```

### Turn-taking

```text
TURN-TAKING. Evaluated only after the prompt already matched this
hook's own trigger, so an out-of-phase artifact costs one lane.tsv read and
nothing else. sid is needed by the guard's session check, so resolve it first.
```

### claim_rank and best_rank: monotonic precedence, flat markers, the phase key

```text
MONOTONIC PRECEDENCE. Rank arbitrates only between hooks that
share a phase; the phase sentinel does the real turn-taking. Guaranteed:
among hooks eligible THIS TURN, the best rank always speaks, in every
invocation order. NOT guaranteed: exactly one line — a worse-ranked sibling
that reads before its better-ranked peer claims will also print. Output is
bounded at one line per eligible hook. Claiming determinism here would be an
over-claim; hooks launch in parallel and single-voice needs a settle window,
which would cost latency on every prompt.

Markers are FLAT (cc-remind-<key>-rank-<NN>), never nested under a per-key
directory. Nested claims fail ENOENT without an -p, so no hook would ever
yield and ALL would print; and the shipped sweep below uses rmdir with
-maxdepth 1, which can neither remove a non-empty directory nor descend into
it, so every prompt would leak a marker forever and each leak is a permanent
gag. Flat markers are cleaned by that same sweep unchanged.

The key carries the PHASE, so a voice that stood down earlier gets a fresh
claim namespace when its own phase arrives instead of meeting a stale claim.
```

### The clarify-gate marker: a cross-plugin signal

```text
CROSS-PLUGIN SIGNAL, deliberately outside the yield decision. This marker is
the sole producer for taskmaster's optional clarify gate (PreToolUse, off by
default); it must be dropped whenever this hook's trigger matched, even if a
better-ranked sibling speaks instead, or retiring the old budgetExempt branch
would silently disarm that gate for everyone who set CC_CLARIFY_GATE=block.
Gated on an explicit manifest flag, not on rank, so exactly one plugin arms
it — making it unconditional would widen a deny gate's trigger to five hooks.
```

### shipVerbs: the ship test reads the manifest's verbs

```text
cc_prompt_ship_only takes a verb ERE. The template passed regex, which is verbs for
taskmaster and approaches but nouns for api-design (its verbs sit in extraGuard), so
api-design's ship test could never silence: "create a PR for the webhook changes" drew
the docs reminder (Tier 2 review, 2026-10-15). The manifest now names the verbs in
shipVerbs, and a manifest without it renders no ship test, so that reminder speaks on a
ship prompt rather than reading nouns as verbs. Every verb the reminder counts as work
belongs in the list: a verb left out is a verb the test never sees, which turns "integrate
X and create a PR" into a ship-only prompt. The cost runs the other way: api-design's
integrat\w* also reads the noun, so "create a PR for the Stripe integration" still speaks.
Needs promptShape for the function. Standing:
gate (scripts/smoke/hook-guard-tests.sh, api-design "ship-only prompt" and "work beside a
ship step").
```

### The auth-surface line (armsClarifyGate)

```text
The clarify gate's reminder offers a way out: "state in one line why this task is
trivial enough to skip it". A session took it on a prompt disabling registration
(2026-10-13 retro, V-20). Where the manifest sets armsClarifyGate, a second line
follows the message when cc_prompt_auth_ask matches the prompt head: the trivial
skip does not apply. The words are the prompt-shape block's prompt-side list (review-debt
reads the path list beside it), so the line also needs promptShape; without it the call
fails and no line is printed. Keyed on armsClarifyGate rather than a new manifest key
because the skip it withdraws belongs to the clarify gate's message. Standing: gate for
the line (scripts/smoke/hook-guard-tests.sh, the tm_auth cases); whether the model then
runs the round is agent-graded.
```

2026-12-22: taskmaster's message no longer offers a skip. It pushed for questions, or a reason to have none, on every prompt with a making verb; the Opus 5.6 prompting guide lists unneeded check-ins among the behaviours to reduce, and the owner chose to limit it to vague or large asks. The message now says which ask gets questions, and the auth line says to treat an auth prompt as a large one. A hook cannot tell a vague prompt from a clear one, so it still speaks on the same prompts and the model decides (recorded; `plugins/taskmaster/evals/clarify-before-first-edit` has no run with the new text).

### Moved 2026-10-28

Header, between the `generated from` line and the pointer; kept as one line naming what the hook does and misses:

```text
Fail open: never block the prompt. Print a reminder only when the prompt reads
like the work it nudges about — a mere mention of the words stays silent.
```

Above `cc_prompt_ship_only "$head" '{{shipVerbs}}' && exit 0`; kept as `shipVerbs, not regex: a regex of nouns (api-design's) never matches a verb. Needs promptShape.`:

```text
Every shipVerbs match being create, add, open or make on a PR or commit (or, in git context, a branch, push, merge, tag or release)
asks to ship. Its own key, since a regex of nouns (api-design's) never matches a verb; needs promptShape.
```

Above `cc_prompt_auth_ask "$head" && printf …`; kept as the standing fact `An auth change is never trivial: the skip is withheld on the prompt-shape block's auth words (needs promptShape).`:

```text
The trivial skip let an auth change through: withheld on the block's prompt-side auth words (needs promptShape).
```

### 2026-12-06 review, WP5 (F39, F40)

- F39: `is_about_hooks` silenced any fix/update/write verb followed by `hook` or `trigger`. Measured on the old taskmaster hook: "fix the React hook that refetches twice", "update the useAuth hook" and "write a trigger that audits salary changes" printed 0 bytes. Each silence forfeits the measured +0.8 (`clarify-before-first-edit`, 5/5 vs 1/5, 2026-12-02). Now `plugin`, `hook`, `reminder` and `trigger` need a Claude Code word (no bare "plugin"; event names case-sensitive and bounded) in the same unpasted, unfenced 400 characters the verb is read from. Residual: a React prompt that also says "claude code" stays silent; "uninstall the puppeteer plugin" with no such word now speaks.
- F40: `routeNeeds` / `messageSolo` / `routeAlso` / `routeAlsoText` (taskmaster only). `cc_sibling_state` looks for the sibling directory beside the plugin root (flat `plugins/` or `cache/<marketplace>/<plugin>/<version>`). Residual: on-disk presence is not enablement (fixed 2026-12-10, below), a sibling from another marketplace reads as absent, and an unrecognised layout is "unknown" (old text, no overseer). D21 (`/work` forbids a question round while the reminder asks for one first) is not addressed here.

### 2026-12-10, backlog P18b (L-333, L374-F1, R333-res)

- `is_about_hooks` reads skill-router's `route-prompt.sh` word list, over `head` joined to `ctx`: `head` drops backticked spans, so a `hooks.json` after 400 characters of them is in it. `ctx` loses its backticks, so a backticked `Stop` is the word before `hook`. One difference: a `Stop` or `Notification` counts only with the host's capital, inside a sentence, before the singular `hook` ("Stop hook calls firing twice" is an order). The two texts are joined by a newline, which grep reads as two lines: a space made "plugin Hook" out of a last and a first word. "a Vite plugin hook" now reads as Claude Code, as it does in skill-router.
- `cc_plugin_off`: an installed sibling the settings turn off counts as absent. Versioned layout only: there the marketplace is the directory above the plugin, so the key is exact; a source checkout is not governed by enabledPlugins. Residual: server-managed settings, `managed-settings.d`. A sibling no file lists counts as absent once this plugin is listed as on: installed at local scope in another project, its directory is in the shared cache all the same.
- `routes` is a key `generate.sh` derives (`routeNeeds` or `routeAlso`): the sibling test used to render for `routeNeeds` alone, so a manifest with only `routeAlso` called a function that was not there.

`relayQuiet` (2026-12-18, taskmaster only). A coordinator relay, a prompt opening `<hc from="…">`, is already-clarified work, so the clarify reminder is noise there. A first version put `<hc from=` in the shared prompt-shape frame list (PR #408); Claude Code's review showed it silenced seven more hooks a relayed worker benefits from (candor's preamble, skill-router's routing, ask-ledger, code-review's ship nudge on a relayed "merge, then push") and ignored the user's own text after `</hc>`. The flag is the narrow form: only the hook whose misfire was measured takes it, and the text after a closed relay is judged alone. A second review of the flag found the first strip, `${prompt#*</hc>}`, quadratic (1.8 s on a 120 KB relay), blind to a second relay or a quoted `</hc>`, deaf to a frame after the relay, and overwriting `$prompt` that the rank key and `cc_prompt_scheduled` read; the strip is now one awk pass counting nesting, the remainder goes through `cc_prompt_frame`, and `$prompt` is restored before the key. Later the same day the strip moved into the prompt-shape block as `cc_prompt_unrelay`, so candor's `mode.sh` reads a relay with the same grammar.


## templates/boost-hook.sh.tmpl

### Off switch

```text
OFF SWITCH. CC_BOOST=off disables every boost hook in the marketplace;
{{envVar}}=off disables this one. Environment is the only state three
independently-installed plugins genuinely share, so this works cross-plugin
even though a co-activation GUARD does not (see the skill's residual note).
Either switch's option in /config silences only this plugin's boost hook; a set
environment variable still wins over the option.
```

### Trigger narrowing

```text
TRIGGER NARROWING. The token used to be grepped from the WHOLE prompt, so a
pasted log, a quoted transcript, or the sentence "don't use <token> here"
injected the directive — before the model could read the skill's claim that
such a mention is inert. Three narrowings, in order:
  1. drop fenced code blocks and inline backticked spans (quoted text)
  2. only look at the first 200 characters — a real invocation is typed at
     the top of the prompt; a pasted log buries the token deep
  3. do not fire when the token is negated
LIMITATION (honest scope): heuristic, not parsing. It converts "any mention
anywhere fires the boost" into "a mention that reads like an invocation
fires it". A quotation in the first 200 chars with no negation still fires,
and an invocation past 200 chars no longer does — the off switch above is
the reliable control, this is the cheap one.
```

### Self-echo: why the boost tokens are enumerated

```text
  4. do not fire on this hook's OWN output echoed back. The injected directive
     opens "ULTRA-<X> ACTIVE"; a prompt quoting that is a transcript paste, not
     an invocation. Catching the self-echo is worth a line because the commonest
     way a boost banner reaches a prompt is a previous run's output.
     The boost tokens are ENUMERATED here, not `ultra-?[a-z]+`: the loose form
     also matched Claude Code's own vocabulary, so "ultracode active — now
     <token> X" (and "ultrathink active, …") silently suppressed the boost the
     user had just typed. Regression cases: scripts/smoke/hook-guard-tests.sh.
     This list is shared by every boost hook the chassis renders — a new boost
     token is added HERE, in the template, or the sibling hooks will not
     recognise its banner and will fire on a pasted one.
```

### Why a quoted heredoc

```text
The directive is emitted through a quoted heredoc: no expansion, so the
manifest text is the wire text — backticks, quotes and $ are all literal.
```

### Moved 2026-10-28

Header, between the `generated from` line and the pointer; kept as one line naming what the hook does and misses. The manifest's `intro` line, which sat between the first line below and the second, did not move out: it renders above the hook's main `{` now, so the header stays at three lines:

```text
Fail open: never block the prompt. Inject the boost directive when the prompt asks.
No suffix grammar — bare tokens only, fixed tier model=auto effort=xhigh
(auto = session model or opus, whichever is higher on haiku<sonnet<opus<fable).
```

Above `plugin_switch={{envVar}}`; kept as one line:

```text
CC_BOOST=off silences every boost hook and the variable plugin_switch names silences this one; either
/config option silences only this plugin's hook, and a non-empty environment variable wins over it.
```

### expandRoot (2026-12-19, task-runner 0.69.8)

A directive naming a file under the plugin (ultra-assess's contract) gave it relative to the plugin root, and the model resolved it against the project it was in, where it does not exist. A manifest with `"expandRoot": true` writes the path as `${CLAUDE_PLUGIN_ROOT}/…`; the template then defines `cc_boost_root` and pipes the hook's output through it, which puts the installed root in place of each such token (awk `index`/`ENVIRON`, so a root holding `&`, `|` or a backslash is copied as it is). The heredoc stays quoted, so the rest of the text is still the wire text. It is a conditional slot, not a change to every boost hook; craft-layer's `ultra-craft.sh` and taskmaster's `ultra.sh`, which named their skills the same relative way, opted in the same day (craft-layer 0.64.0, taskmaster 0.68.28; `hook-guard-tests.sh` "every skill file it cites resolves outside the plugin"). The pipe sits on the block's closing brace because the engine does not nest `{{#if}}`, and the second branch is already inside one. Test: `scripts/smoke/hook-guard-tests.sh`, "contract path resolves outside the plugin".
