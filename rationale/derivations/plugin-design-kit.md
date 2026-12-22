# design-kit hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the file named in the `##` heading, with only each comment's `# ` leader removed; the lines the file kept are not repeated here (the `set -e` rule stays in the file as one line above the first switch read). A pointer by name was left in the file, `# Why, limits, history: rationale/derivations/plugin-design-kit.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/design-kit/hooks/unread-pick.sh

### Header

```text
unread-pick.sh — UserPromptSubmit: one line, only when a board pick is waiting.

WHAT IT CATCHES. The user picked an artboard on a design-kit board (the board
posted it to the server's loopback /_decision route → .design-kit/decisions.jsonl)
and then typed a prompt without telling the session. Prints ONE line naming the
board and artboard so the session reads the pick instead of asking for it — the
"session watching the board" half of the decision channel, without polling.

WHAT IT DOES NOT DO. It never blocks, never reads the prompt, and says nothing
when every row is consumed or no board exists. Turn-taking is not hand-rolled here:
it runs the marketplace's shared phase guard (templates/blocks/phase-guard.md,
inlined below) against its OWN lane.tsv row, so the phase list cannot drift from
the declaration the way a hardcoded one did — that copy read build|verify|review|ship
and spoke through `plan`, and had no TTL and no session check, so a sentinel left by
a run that died muted this channel in every later session. Off with CC_REMIND=off or
CC_DESIGN_KIT_PICK=off.
CC_REMIND / CC_DESIGN_KIT_PICK unset: the /config options cc_remind / cc_design_kit_pick decide.

WHERE IT LOOKS. The phase sentinel and .design-kit/decisions.jsonl are read at the
project root, not the payload cwd, which follows the model's `cd` (finding 2,
rationale/2026-09-25-session-plugin-usage-review.md) — so both shared blocks are
inlined below: state-root (held byte-identical to templates/blocks/state-root.md by
pc_shared_blocks) and phase-guard. dk.sh resolves its .design-kit/ with the same
state-root block, so writer and reader agree from any directory. An explicit
DESIGN_KIT_DIR elsewhere is not seen here. NO gate holds the phase-guard copy to its
block — keeping the two identical is by hand, **recorded**.

FAIL-OPEN, like every hook here: no python3, no jq, no readable sentinel, a foreign
session or a stale one all mean "proceed" or "say nothing", never an error on the
user's prompt. `set -e` is deliberately absent — an unset variable or a non-zero
probe must not take the prompt down with it.

Standing: scripts/__tests__/unread-pick.test.sh drives silent, one-line, consumed,
phase-gated, stale-sentinel, subdirectory-cwd and no-python3 cases — **gate** (CI globs every
plugins/*/scripts/__tests__/*.test.sh). Nothing proves the model ACTS on the line
(agent-graded), and nothing here proves the guard is honoured on a branch the
harness does not drive.
```

### The root's board only

```text
The root's board only. dk.sh anchors .design-kit/ at this same root (the same
cc_state_root), and `dk decision --consume` clears rows there — so a stray
<subdir>/.design-kit/ left by a dk.sh before 0.5.1 is not announced: the consume this
line tells the model to run could never clear it, and it would repeat on every prompt.
```

### 2026-11-12 (0.13.2): per-session sentinel; the paste is gated

The phase guard now reads only this session's sentinel, `.claude/cc-phase/<session>.json`
(taskmaster 0.56.0), through the pasted phase-file block. Both pasted blocks, phase-file and
phase-guard, are now held byte-for-byte by `pc_shared_blocks`, which superseded the "NO gate
holds the phase-guard copy" paragraph above. The test payloads carry a `session_id`, and a
case proves another session's build phase does not silence this one.

### 2026-11-13 (0.15.0 review): board names, artboard numbers, the notes lease

A page posts the board string and the artboard number, and this line enters the model's context on every
prompt. The name was filtered with `[\w.-]{1,128}`, and Python's `\w` takes any Unicode letter, so a name
spelled with U+3164 (a Hangul filler that renders as nothing) in place of spaces read as a sentence. The
name is now printed only as ASCII `[A-Za-z0-9._-]{1,59}\.html?` (64 characters at most) naming a file in
`.design-kit/boards/`, the artboard only in 1..99, else the line gives a count. Notes count with dk notes'
15-minute lease (a timestamped `handed_out` older than that, status still open, counts again). Red, in a
scratch copy with the harness's exits made non-fatal: `FAIL: the hook printed a board name made of
blank-rendering letters`, `FAIL: the hook named a board with no file under boards/`, `FAIL: the hook printed a
board name over 64 characters`, `FAIL: the hook printed an artboard number out of range`, `FAIL: the hook
should count the note whose 15-minute lease ran out`. The harness's boards now exist as files.

### 0.20.0, 2026-11-24 — a row without v:2

Until 0.19.3 a page's own script posted the pick, so the line told the session of a choice the user may never have
made. A pick sent from the viewer is stored with `v: 2`; a latest row without it is now called `unconfirmed pick from
an older preview page; ask the user before acting on it`, with the clamped board name or a count and no artboard. A
row planted on disk with `v: 2` reads as confirmed. The number is a literal here, not `picks.VERSION`: the hook loads
no module of the plugin on a prompt.

### 0.20.2 review, 2026-11-26 — -I

The hook ran `python3 -` on every prompt in the project's folder, so a project's own `json.py`, `re.py`, `time.py` or `calendar.py` stood in for the module it imports. It runs `python3 -I` now. Case (`unread-pick.test.sh`): the hook, run in a folder holding all four, each of which exits with a message, still prints its line. (0.20.2's review round, relayed.)

### 0.22.0, 2026-11-30 — counts of notes, actions and your replies

The hook reads `.notes-cursor` and folds for itself (the newest status row per root, the waiting mark, a 0.21 `handed_out`), importing nothing of serve.py, so a broken plugin file never takes the prompt down. It counts open notes not handed in 15 minutes and not waiting on you, actions, and your replies and status changes not handed, never a row's words; the line keeps "prints them as data" and names `dk.sh notes --reply ID [--text TEXT] [--status addressed|dismissed]`.

## plugins/design-kit/hooks/auto-bundle.sh

### 0.21.0, 2026-11-27 — why it exists

Until 0.21.0 an artifact was bundled only by hand (`dk bundle`), so an edited source went stale in the viewer. The milestone 2 ledger rows 15, 37 and 47 (owner, 2026-11-26 and 2026-11-27) chose a plugin PostToolUse hook that rebuilds in its own process with no version (the Stop hook cuts one per turn), keeps the artifact on a failure with one line, never starts the server or a browser, leaves Bash writes out, and has an off option (`cc_design_kit_auto_bundle`, `CC_DESIGN_KIT_AUTO_BUNDLE`).

The payload goes to python on stdin, never in argv: a Write payload carries the whole file and can pass the 128 KB one-argument limit. The raw text is matched for `/.cc-artifacts/design-kit/artifacts/.src/` first, so every other edit costs no python. Containment compares realpaths on both sides, so a `..` path or a `.src/<folder>` symlinked out of `.src/` falls outside. The deadline is 28 s (`DESIGN_KIT_HOOK_DEADLINE` lowers it), so the line is out before the host kills the hook at 30 s; its `GaveUp` is a BaseException, so no `except OSError` inside the bundler swallows it. `versions.live_rebuild` writes the changed-slug mark before the artifact and clears it after, so the mark is never absent while the artifact differs; a stop between the two renames leaves a mark whose end-of-turn cut finds the bytes equal and clears. The script carries `# context-key-ok:` because the session id is data here: the mark names the session whose Stop cuts it, and a subagent's edits share it on purpose. render-check.py's version regex reads `<slug> v<digits>` then a space or a quote, so it reads no `v<M>+` stamp, and `dk check` of a live rebuild compares with no earlier version.

### 0.21.0 milestone C review, 2026-11-27 — each ledger's own page, no takeover, a deadline that only lowers

The review reproduced two takeovers (relayed). The hook bundled the folder's entry page under the first slug by name whose ledger source lay in the folder, so with `index.html` as `site` and `about.html` as `about` in one `.src/site/`, an edit of `about.html` wrote `index.html`'s page as `about`; now each such slug is rebuilt from its own ledger source, one `--live` bundle each under the one deadline, a failure with its own line. With no such ledger the fallback `slugify(<folder>)` never read that slug's ledger, so after `dk bundle docs/report.html` a write to `.src/report/index.html` took over `report` and cut it as v2; a fallback slug whose ledger records a source now rebuilds nothing and names it. `DESIGN_KIT_HOOK_DEADLINE` could raise the deadline past the host's 30 s kill; it is `min(value, 28)` now. Cases y, z and aa of `auto-bundle.test.sh` each failed on the code before the fix.

### 0.24.0, 2026-12-01 — compile and render under the deadline

0.24.0 has the hook do to a script entry and to a page with Mermaid fences what `dk bundle` does (spec resolution 35), so a component or a diagram page edited under `.src/` is not left stale until the next `dk bundle`. The host kills the hook at 30 s and the hook gives up at 28 s, so it passes the seconds left to the bundler as `--deadline-s`, rounded down to a tenth so the bundler never plans past them. The render gets that less one second: with under a second left it starts no browser, and a render that runs out of time keeps the page's fences as code for that rebuild; the page is still rebuilt and the hook's line says "diagrams render at the next dk bundle". esbuild prints context lines before its error, so the hook reports its first line holding `[ERROR]`, else its last (resolution 26), escaped as `dk bundle` escapes it. The hook runs the esbuild the bundler finds (the variable, the project's `node_modules/.bin`, PATH) on a Write under `.src/` with no Bash prompt (resolution 43): a committed `node_modules/.bin/esbuild` runs that way, a residual (accept, run) whose answer is the off switch. SIGTERM, SIGHUP and SIGINT raise the same `GaveUp` as the deadline, so the bundler's `finally` kills every tool it started before the hook prints its line. The header's 0.21.0 "never starts a browser" became "starts a browser only for a page with a fence"; auto-bundle.test.sh keeps its no-browser check for a page with no fence and checks a fenced page for no browser left running.

2026-12-19: the held-slug line said `dk bundle --name <another slug>`: `dk` is no command on the
session's PATH and the input was missing, so the line could not be run as written. It now names
`dk.sh bundle <folder> --name <another slug>`, the folder being the realpath the hook already holds.
The R8 review found the folder went in unquoted, so a project under `/Users/a/My Site/` gave a
command that split into two arguments; it is `shlex.quote`d now. auto-bundle.test.sh's case z writes
under `.src/my report/` and was red on the unquoted line (`... dk.sh bundle /tmp/…/.src/my report --name`).

## plugins/design-kit/hooks/version-cut.sh

### 0.21.0, 2026-11-27 — why it exists

The milestone 2 red-team found that an edit hook cutting a version per edit would make a version of every half-finished state (ledger row 37, owner, 2026-11-27). So an edit now marks the slug changed, and this Stop hook cuts one version per slug the session changed; `dk bundle` still cuts at once.

It reads `session_id` and cuts only that session's marks: a payload without one cuts nothing, since `cut(…, None)` means any mark. The glob runs in bash, so a turn with no mark costs no python. The mark is read once before the lock, so another session's mark never waits on a busy lock. The cut takes the live artifact, never the source again: the live artifact is already the bundle of what the edits left, and a second bundle could pick up a write that came after the turn. A failure (a busy lock, a disk error) leaves the mark for the next turn's end. SubagentStop is not hooked: a subagent shares its parent's session id, so a cut there would make versions inside one turn.

## plugins/design-kit/hooks/restore-notice.sh

### 0.21.0, 2026-11-27 — why it exists

A restore from the Versions panel or `dk restore` puts an older version's source back under `artifacts/.src/<slug>/` while the session may still hold the newer one, so its next edit would undo the restore (milestone 2, ledger row 43, owner 2026-11-27). versions.py appends one row per restore to `restores.jsonl`, and this hook says each once, after putting the file back with `told:true` by one rename under `.restores.lock`, the lock versions.py's append takes (I10: told at most once; a file it cannot read or rewrite gives no line rather than the same line on every prompt). It is its own hook with a lane of phase `any`, not a line of unread-pick.sh, because unread-pick's lane is phase decide and a restore matters most while a build edits; a second lane id inside unread-pick.sh would not resolve (pc_lanes_resolve wants `hooks/<name>.sh`). The slug and number are clamped as board names are, else counted; `CC_REMIND=off` and `CC_DESIGN_KIT_PICK=off` silence it and leave the rows untold.

### 0.21.0 milestone H review, 2026-11-28 — a bundle-only restore is told as one

A version that kept no source copy (cut before 0.21.0, from a source outside `.src/<slug>/`, or over the 10 MB cap) restores its bundle alone and leaves the newer source in `.src/<slug>/`. The one line said "re-read its source before editing" for every row, and the artifact skill said the files had changed, so the session's next edit there rebuilt the live page from the newer source and undid the user's restore with nothing said (review finding 1, confirmed). A row with `source: false` now gets its own line, which says only the bundle came back and asks before editing; any other value keeps the first line. Case a2 of `restore-notice.test.sh` failed on the code before the fix, and case f, `versions.py restore` of a version with no source copy, now expects the bundle-only line and failed there too.

2026-12-19: the notice said "the user restored", but `versions.py` writes the same `told:false` row
for a `dk.sh restore` the session itself ran, so the session was told the user had acted. It now says
"<slug> was restored"; the instruction after it is unchanged.

## plugins/design-kit/scripts/dk.sh

2026-12-19, the permission rule its header and the README give (R8 review, finding 2).
`Bash(bash */design-kit/scripts/dk.sh*)` needs `/design-kit/scripts/` in the command, and an installed
copy runs from `~/.claude/plugins/cache/<marketplace>/design-kit/<version>/scripts/` (this machine's
cache holds `cc-plugins-marketplace/design-kit/0.24.10/` and older), so the rule, and its `python3`
and `node` siblings in the README, matched only a checkout. Claude Code's permissions page, "Wildcard
patterns" (code.claude.com/docs/en/permissions, read 2026-12-19): "A `*` in a Bash rule matches any
text, including spaces". `*/design-kit/*scripts/…` matches both shapes. dk.test.sh takes every
`Bash(…design-kit…)` rule from `dk --help` and the README and matches it, with bash `case`, against a
call from each shape; all three rules were red before. Not run: a live host prompt with the rule saved.

Moved verbatim on 2026-10-28 from the body; lines 2-51 stay as they were because `dk --help` prints them (`sed -n '2,51p'`) and an unknown verb prints lines 7-24. The `#` lines inside the python heredocs are code and stay too.

### Help before ensure_ignored

```text
help writes nothing — it used to run after ensure_ignored, so `dk --help` edited .gitignore
```

### ensure_ignored

```text
ensure_ignored — the plugin's scratch paths never reach a commit by accident.
Once per repo: inside a git work tree, when .design-kit/ or __design-kit__/ is not
already ignored, append one managed block to .gitignore (idempotent — re-runs
rewrite the block, never duplicate it) and say so in one line. design-system/ is
NOT added: it is the tracked record. Outside git, nothing. DESIGN_KIT_IGNORE=off
skips it (a repo that wants the previews committed).
```

### drift

```text
WHAT IT CATCHES. Literal hex/rgb/hsl/oklch colours and named Tailwind palette
utilities in .tsx/.jsx/.vue/.blade.php/.css/.scss that resolve to no declared
token. WHAT IT DOES NOT. Spacing, radius, shadow and font drift; a colour
computed at runtime; a token used in the wrong role. handoff-drift.py's header
carries the full residual list.

--staged and --diff resolve the FILE LIST here, in git, so the python stays
git-free and one reader serves both modes. --diff compares against the WORKING
TREE, not HEAD: a check run before committing that reads HEAD is blind to the
edit it was run for, which is the trap this repo has already paid for once.
```

### drift: an empty selector

```text
AN EMPTY SELECTOR SCANS NOTHING, never the whole tree. `--staged` with nothing
staged, or `--diff <base>` with no changed file, used to fall through to `.`
and red a --ci run over code the change never touched.
```

### drift --print-hook

Added 2026-11-09 (design-kit 0.13.0, roadmap D6 dk6). It runs before `ensure_ignored`, like
`--help`, so printing a snippet writes no `.gitignore` block, no `.design-kit/` and no usage line.
The hook calls `handoff-drift.py` directly, not `dk drift`, for the same reason: `dk` logs and
creates state on every call, and a hook fires on every edit. It exits 2 only on `--ci`'s 1, so a
project with no tokens (2) or a file it does not scan (0) stays silent; exit 2 is the PostToolUse
code whose stderr reaches Claude. The path is absolute because a settings.json hook has no
`${CLAUDE_PLUGIN_ROOT}`; it names the installed version and goes stale on update, which the
printed note says.

### system --source rendered

Changed 2026-11-09 before 0.13.0 shipped, from review finding `dk.sh`/system SKILL.md:95. `dk system`
ran a `--dry-run` before every extraction, so a rendered source loaded the page twice, and its
`|| fail … 1` turned system-extract's exit 3 (no Playwright) into 1, against the skill's promise.
A rendered run now skips the dry-run, and the extraction's exit code passes through for every
source. `dk.test.sh` drives it with a stand-in `node` that counts its calls.

### snapshot and review

```text
Both live in snapshot.sh, which owns the exit codes — 0 rendered, 1 bad
arguments, 2 the browser or the server was unreachable — and they pass through
here unchanged, so a wired-up caller reads the same number either way.
```

### status: no URL for a dead server (2026-11-12)

`dk status` printed `.preview.url` whenever the file existed, so after a `kill -9` it printed a dead URL. It now prints it only when `.preview.pid` names a live pid (`os.kill(pid, 0)`, pid > 0). Residual: a recycled pid reads as live; the launcher's `ours()` check is not repeated here. Red: `FAIL: dk status printed a URL for a killed server`.

### notes: review fixes (2026-11-13, 0.15.0)

Cases added to `dk.test.sh` first and run red in a scratch copy of the unfixed plugin with the harness's
exits made non-fatal, then fixed. taskmaster's `preview-feedback.sh` is the twin; the two copy each other's
rules, never import them.

- **The pick as data.** `--wait` printed an unconsumed pick's `prompt` raw after the JSON rows: a page posts
  up to 4096 characters with newlines and escape codes kept, enough to forge a row or the hook's line. It now
  prints `{kind: "pick", ts, board, picked, prompt}` as one escaped JSON line. Red: `FAIL: --wait should
  print an unconsumed pick as one escaped JSON line (rc=0): implement artboard 1 of x`.
- **A pick announced once.** An unconsumed pick ended every `--wait` at once and was never marked, so a
  re-armed wait returned it forever. The wait keeps the printed row's fingerprint in `.notes-pick` (a dot
  file, never served) and waits past it until a newer pick or a note. Red: `FAIL: a second --wait returned
  the pick the first one announced`.
- **Escaping.** Rows printed `json.dumps(ensure_ascii=False)` as is. They now take taskmaster's set: `C*`,
  `Zl`, `Zp`, variation selectors, the Hangul fillers and U+2800. Red: `FAIL: dk notes printed the raw bytes
  \302\205` (U+0085), and the same for U+009B, U+200B, U+2028, U+202E, U+E0041, U+E0100, U+3164, U+2800.
- **Print, then mark; a lease.** Rows were marked before they were printed; now they print and flush under
  the lock, then the mark is saved, and a note handed out 15 minutes ago and still open is unread again.
  Red: `FAIL: a reader whose output failed still marked the note handed out` (stdout on `/dev/full`), `FAIL:
  dk notes should hand out again a note handed out 20 min ago and still open, and only that one`.
- **Parse on change.** `--wait` re-parsed both files twice a second; it now compares inode, size and mtime.
  Red: `FAIL: --wait re-read a notes file whose size and mtime did not move (rc=0)`.
- **One parse for `--shot`.** Python validated the last `--shot` value while the shell named the PNG after
  `$2`, so `--shot ../../logo --shot <id>` removed and wrote `../../logo.png`; `--all --shot <id>` took no
  PNG and exited 0. `--shot ID` must now be the whole argument list, every option may appear once, verbs do
  not mix, and the PNG path is built from the id Python printed. Red: `FAIL: --shot ../../logo --shot <id>
  should exit 2 and write nothing (rc=0, …/logo.png: PNG…)` and six usage cases that exited 0.
- **The browser run.** No `--no-sandbox` unless root or `DESIGN_KIT_BROWSER_NO_SANDBOX=1`, a throwaway
  `--user-data-dir` (it used the user's own Chrome profile), `timeout 30`, and a failed run is reported
  (exit 4) instead of hidden by `|| true`. Red: `FAIL: --shot passed --no-sandbox …`, `… (no
  --user-data-dir)`, `… with no time limit (parent bash)`, `FAIL: a browser that exits 7 should be reported`.
- **Rewrites.** A rewrite kept only lines that parsed as objects and wrote a fixed-name
  `.notes.jsonl.tmp` opened with `"w"`, which a planted symlink redirected. Now raw lines carry through,
  reads use `O_NOFOLLOW`, and the rewrite goes through `mkstemp`. Red: `FAIL: --reply dropped a line it
  could not parse`, `FAIL: --reply wrote through a symlinked temp file`.

### scratch --cleanup and --verify from the root (0.19.3)

`$DK` was anchored at the project root in 0.5.1, but `dk scratch --cleanup` and `--verify` still ran
`codebase-cleanup.sh` in the shell's cwd, which scans from there down. Run from `src/` after a
`--create` at the root, `--verify` printed `cleanup: clean` while `__design-kit__/hero.html` and
the route line stayed: a false clean in the check the in-codebase skill treats as proof (reviewer
finding, 2026-11-21). Both now run from `$ROOT` in a subshell. `--detect` and `--create` keep the
cwd on purpose: the scaffold reads `package.json`, `artisan` and `vite.config.*` there, and in a
monorepo the app's own directory is not the git root. Red against the 0.19.2 script:
`FAIL: scratch --verify from a subdirectory missed the root's scratch` (`dk.test.sh`).

### 0.20.0, 2026-11-24 — the lock, -I, mktemp, share paths, v:2

- **`.decisions.lock`.** `--consume` read decisions.jsonl, marked rows and wrote the file back with nothing held, while
  the server appended: a pick posted in between was lost, and a reader could see half a file. Both writers now hold
  the lock, and the rewrite is put in place in one step. A 0.19.3 session and a host without `fcntl` take no lock.
- **`-I`.** A python that reads its program from stdin has the cwd on its path, so a project's own `html.py` stood in
  for the module serve.py imports. `dk bundle`, `share`, `decision`, `notes` and `status` start python isolated.
- **`mktemp`.** The builders' stderr went to `/tmp/dk-board.$$` and `/tmp/dk-bundle.$$`, names another user of the machine
  can plant (I6 of the scan of 2026-11-23). It is one `mktemp` file now, gone on every exit.
- **Share paths.** `dk share` cut `$DK/` off what was typed, so only a path from the project root worked (D5). It finds
  its page as `dk check` does and refuses, with exit 2, what that refuses; a symlinked page publishes under its
  target's name, and `zip:` is an absolute path.
- **`v: 2`.** `dk decision` and the pick of `dk notes` print `picks.pick_line`, clamped again at read, as one escaped JSON
  line; `confirmed` is true for a row with `v: 2` alone, and a row's own prompt is never printed. `--consume` writes a
  clamped board into workshop.json, or nothing. Red lines and the rest: the 0.20.0 sections of serve.py and picks.py.

### 0.20.0 review, 2026-11-25 — --lan that shared nothing, and checks that held nothing

`dk share <page> --lan` and `dk serve --lan` printed a 127.0.0.1 URL and logged ok when preview.sh had left a newer
server as it was: the user was told of a share that did not exist. dk now reads `.preview.bind` after a `--lan` start
and fails with exit 4, nothing on stdout. Red: `FAIL: dk serve --lan should fail when the server stays on this machine
alone (rc=0): url=http://127.0.0.1:…/`, the same for share. The two rewrites go through `isolate.replace_file` and the
report lines through `serve.escape`, the one copy of each; `render-check.resolve` raises, and share prints its own name
before the reason (it used to say "so it cannot be checked").

Three mutants of the 0.20.0 code had survived `dk.test.sh`; each is red now, run on a copy: `dk notes` without
`.notes.lock` (`each note is handed out once`, `kept 18 of 20 posts`, 4 runs of 4) and `--reply` without it (`kept 17 of 20
posts`, 4 of 4), from 20 posts racing three readers and three repliers over a padded file; `--consume` marking every
board's rows (`consuming b.html's pick marked a.html's read`); `--board` ignored (`--board FILE should print that board's
pick`).

### 0.20.1, 2026-11-25 — a confirmed pick read unprinted, and a pick filed under another board

`--consume` marked every unread row of the printed row's board, so an unconfirmed row read last took the confirmed pick under it along, unprinted. A `v:2` row is read only with a `v:2` line now; a confirmed line still reads what is under it, older confirmed picks included. `workshop.json` took `board.file` from the board built last; when its name is not the picked board's it becomes `<DK>/boards/<picked board>`, a path like the others there. A board in a subfolder of `boards/` is recorded without the folder, because a row holds only the name. Red on the old lines: `FAIL: consuming a newer unconfirmed row marked the confirmed pick under it read`, `FAIL: a pick on a.html was filed under the board built last`.

Two checks of `dk.test.sh` held nothing. The time limit of `dk notes --shot` was asserted only beside a real browser: with `note-shot.py` cut to 10 s a call and no browser the old harness passed. Three stand-ins (a first answer 11 s late, a second one, none) run everywhere now and add 17 s; the one that starts the real browser late stays in the browser half. And the threat-model check named 36 of 38 residuals, so deleting either of the two rows that were split off on 2026-11-25 passed; both are named, and a row of either table that no word names fails. Deleting each of the 55 rows in turn: the old check was silent on those two, the new one on none. A row swapped for another that holds the same word still passes. (Runs of 0.20.1's workers, relayed.)

**Second round, after the review of 0.20.1.** `file` moved to another board and `spec` and `at` of the board built last stayed, so a pick read as made from another board's spec; they go when it moves. An unconfirmed row replaced the path of a real board with any name; it needs a regular file in `boards/`, reached through no symlink, or the rule of 0.20.0 holds. `dk status` prints an address not of the launcher's form as one JSON string: a second line planted in `.preview.url` read as a status line. `dk serve` and preview.sh print that file as it stands, open. Left: an unconfirmed row on an unknown board still overwrites `picked` and `confirmed` of the recorded one, as in 0.20.0, and a `deck.file` that is no string ends `dk status` with a TypeError.

### 0.20.2, 2026-11-26 — wrong shapes, the recorded board, -I everywhere

- **Wrong shapes.** `ws_set` and `--consume` stopped with a traceback on a `workshop.json` that was a list or a string, or on a step or `artifacts` of another type, and `dk status` did too, with a TypeError for a `deck.file` that was no string. A value of another shape is read as absent at every step now: a verb writes its own step and keeps every other key, and a file that was no object is replaced by one. Cases: four shapes under `decision --latest --consume`, `scratch --cleanup`, `bundle` and `board`; four shapes and three deck files under `dk status`.
- **The recorded board.** 0.20.1 kept the recorded board's path when an unconfirmed row named a board that is neither it nor a regular file in `boards/`, and still wrote the row's `picked`, `confirmed` and time over that board. Such a row leaves the entry as it is now; with no board recorded its name is filed as before. The case compares the whole file, not the path alone.
- **`-I`** on every python3 that dk.sh runs from inline code, and on the `python3 -c` of the hook `drift --print-hook` prints; 0.20.0 had it on five verbs. Case: a project with its own `html.py`, `json.py`, `re.py`, `time.py`, `hashlib.py`, `shlex.py` and `zipfile.py`, each of which exits with a message, under eight verbs and a project's first one (the `.gitignore` block, the move out of `.design-kit/`).
- **Prose gates in `dk.test.sh`.** The pick sentences of dk.sh, the README and the design, in-codebase and artifact skills are matched whole, so a phrase inside a sentence that says the opposite no longer passes. Each gate row of the threat model must name harnesses that contain its subject word (a table of 18 threats and 8 residuals), so a row whose gate moved to an unrelated harness fails. (0.20.2's workers, relayed.)

### 0.20.2 review, 2026-11-26 — workshop.json under a lock, values as given, one address

- **The lock and one rename.** `ws_set` and `--consume` wrote `workshop.json` in place with nothing held: a kill or a full disk mid-write left it empty, and the next verb kept only its own key; two verbs at once lost an artifacts entry. Both, and the first verb's rewrite of the `workshop.json` it copied from an older `.design-kit/`, go through serve.py's `workshop()` now (serve.py below); the `cp -Rp` copy before it takes no lock. Cases: six `dk bundle` at once over a file padded to 100,000 entries keep all six; a verb, and the first verb's rewrite of the copy, killed while they write leave a whole file.
- **Values as given.** `ws_set` took a JSON text built by shell interpolation, so a path or slug holding a double quote or a backslash stopped it with a traceback. It takes `name=text` and `name:=json` fields now, and a path is stored as it is (case: `dk slides` on `notes "v2".md` and `notes\v2.md`). `dk bundle` reads the bundler's three fields NUL-separated, so a docroot whose path holds a space is kept whole (case: `$tmp/dk space`).
- **The recorded board.** A `board.file` that is not a non-empty string counted as a board, so an unconfirmed pick never updated `workshop.json`; it counts as none now, and `left_alone` names what `b = None` meant. The wrong-shape cases also check that each verb wrote its own step.
- **One address.** `url` and `keyed` are gone: every `url=` line is `picks.py address` (picks.py below). `dk status` reads `.preview.url` through `state_text`, so bytes that are not UTF-8 print as U+FFFD inside the quotes; a planted `\xff` stopped it before.
- **The subject check** of the threat model matched loose substrings: `check.test.sh` passed as the LAN row's gate through `lang="en"`. Its patterns are now tokens only the right harness holds (`/_decision`, `600 ms` and `507` as whole words, `X-Design-Kit-Allow` or `set_allow(`, `Origin: `, `--lan` as an argument), and a negative case fails when `frame.test.sh` would pass as the LAN row's gate. The texts pass added the gallery-thumbnail threat row, with its word and its subject, `thumbnail`.
- **Cases for 0.20.2's -I:** `dk snapshot --storage-state` and `dk review` now run beside the shadowing modules, and `drift.test.sh` runs the pasted hook in a folder whose `json.py` must not load. (0.20.2's review round, relayed.)

### 0.21.0, 2026-11-27 — dk share --version

Spec rows 20 and 47 (user and owner, 2026-11-26 and 2026-11-27): `dk share <slug|page> --version N --zip` writes `<slug>-vN.zip` beside the artifact, one member `<slug>-vN.html` holding version N's bytes; `--version N --pages [--push]` publishes it as `artifacts/<slug>-vN.html` on the pages branch, where index.html lists it by its title and the live `artifacts/<slug>.html` stays as it was. artifact-publish.sh takes `--version N` itself. A slug stands for `artifacts/<slug>.html` only with `--version`, and only when no path of that name exists.

- **Read from disk, never served.** `render-check.resolve` still refuses a `.versions/` path as a dot path (`dk.test.sh`, "is never served"), so dk resolves the live page and reads `.versions/<slug>/vN.html` beside it. The ledger is not read: the file is the version.
- **No link.** When `.versions/`, `.versions/<slug>/` or `vN.html` is a symlink, dk and artifact-publish.sh say the slug has no version N and exit 2, writing nothing: a link would export whatever file it names under the version's name. N is 1 to 9 digits with no leading zero, so it cannot carry a path; a page outside `artifacts/` exits 2 before any version is read. artifact-publish.sh checks N while it reads its flags, so `--version ''` exits 2 instead of publishing the live page.
- **No `--lan`.** A LAN share hands out the URL of a served page, and a version has none; the viewer's `?v=N` (the Versions panel) is how another device opens one. So `--version` with `--lan` exits 2.
- **For the stale check.** In artifact-publish.sh `$version` is non-empty exactly for a version publish, so the stale-publish check planned for 0.21.0 can skip one: a version is an old page on purpose.

Red on the old lines: `FAIL: dk share shared --version 1 --zip exited non-zero: dk share: no page shared under .cc-artifacts/design-kit`, `FAIL: --version 1 --push exited non-zero: artifact-publish: unknown flag --version`.

### 0.22.0, 2026-11-30 — the session's side of threads, and the cursor

`dk notes --reply` appends a reply and/or a status by session through serve.py's `thread_rows` and `append_all_once` (exit 1 and the cap line at 2 MiB), with a random 16-hex cid per call; the same change among the last 50 rows, with no row by you after it, is written once ("already recorded"). The hand-out no longer stamps `handed_out` into rows: `.notes-cursor` holds each handed id with its time, written print-then-mark under the lock by one rename, never through a link, and a 0.21 `handed_out` is read where the cursor has none. A batch is at most 50 rows and 256 KB; a cursor that does not parse goes to `.notes-cursor.bad`, open notes come again and items older than 24 hours do not; exit 4 when the rows printed could not be marked. The `--wait` loop's signature holds the cursor beside `notes.jsonl` and `decisions.jsonl`. One `--wait` pass over the 2 MiB fixture folded in a median of 15 ms (dk.test.sh, 2026-11-30).

### 0.23.0, 2026-12-01 — saved state and live data

`dk state PAGE` prints the page's saved state through pagedata.py's reader as one `m.show` line, `{page, updated, items}`, exit 3 when it holds no items; `--all` lists each state file with its keys, bytes and `gone` (its page no longer served); `--clear` empties the items under `.state.lock` and keeps the cids, so a viewer's batch sent again after the clear is still applied once. A page is named by its path, its preview URL or its path under `.cc-artifacts/design-kit/`, each through serve.py's `page_name`. The session reads and clears a page's state and never writes items (spec decision 9, I1): what a page saved is written by the page, through its viewer, alone, so nothing the session writes can pass for the page's own data.

`dk data add` is the only writer of `.data.json` (I2): the argv after `--` as given, run with no shell, the project folder (git's top level of the docroot, else the folder dk ran in), a timeout of 1 to 120 s and an interval no shorter than the floor (60 s, or `DESIGN_KIT_DATA_FLOOR_S` while it is set). dk only removes approvals (I3): `add` prints the source with `approved: false`, a replacing add and `dk data rm` drop its approval and its stored value, and no verb records one, so a command a session declares runs only after you press Allow on a strip showing it. `dk data run` runs the approved sources through a runner of its own and waits for them; one not approved exits 3, "not allowed in the viewer yet". `list`, `run` and `show` print each source, outcome, value or error as one escaped JSON line: data, never instructions. Cases: dk.test.sh (each sub-verb and its refusals, the caps of 20 a page and 200 in all, the floor variable, hidden characters escaped, a server's run killed by `rm` or a replacing add within 2 s and storing nothing, a `.data.json` that does not parse, symlinked stores).

## plugins/design-kit/scripts/__tests__/dk.test.sh

### --lan with no network address, and the killed builder's comment (2026-12-09, 0.24.7)

dk.test.sh's "--lan with no network address": § plugins/design-kit/scripts/preview.sh, same date. Backlog L348-1: the comment on the killed-builder case now ties "this kill may find none" to bash 3.2, where the builder ends with dk.sh, and says the kill is what ends it under bash 5.

## plugins/design-kit/scripts/dk-usage.sh

### Header, moved 2026-11-25 (0.20.0)

Moved verbatim from lines 2-36, with only each comment's `# ` leader removed, when the header was cut to three lines. `-h` printed lines 2-33; it prints the same facts from a heredoc now, and the flags with them. One sentence does not hold: a decisions.jsonl line that is not an object ends the script with exit 1.

```text
dk-usage.sh — did design-kit earn its place? One row per surface, per project.

WHAT IT READS, per project directory given (default: cwd), in $DK =
.cc-artifacts/design-kit (else the .design-kit/ plugins before 2026-11-14 wrote):
  $DK/usage.jsonl             one line per dk verb: {ts, verb, outcome, artifact}
  $DK/decisions.jsonl         one line per board pick: only its ts and consumed are
                              read, so a row adds counts and never text of its own
  $DK/{decks,boards,artifacts,previews,exports}/  file mtimes
  $DK/design-system/DECISIONS.md  the decision ledger, if any (else design-system/);
                              component paths come from here alone
  git log                     commits touching those paths within 7 days of a decision

WHAT EACH COLUMN MEANS
  created    pages of that surface that exist
  revisited  pages whose mtime moved more than a day after their first version
  picked     decision rows (boards) / consumed decision rows (in-codebase)
  rendered   scratch verbs with outcome ok (in-codebase only)
  exported   export verbs with outcome ok, or .pdf/.png beside a deck or board
  shared     share verbs with outcome ok (LAN, pages branch, zip)
  followed-by-commit  commits in the 7 days after a decision that touch a path
             DECISIONS.md names; `n/a` when it names none — never 0, because
             0 would claim a measurement this script did not make

WHAT IT CANNOT SEE. Subagent turns; a pick pasted via the clipboard instead of the
board's decision route (that is prose in a transcript, not a decision row); a deck
opened in a browser (no request log); anything in a project you did not pass.
Zero proves nobody used it HERE; non-zero proves it fired, not that it helped.

THE VERDICT LINE. The plugin README commits to a kill trigger: 30 days after 0.2.0,
at least three projects with a design-kit folder present, followed-by-commit = 0 AND
shared = 0 across all of them → retire. This script prints that line with the
numbers it measured; it does not decide.

Standing: scripts/__tests__/dk-usage.test.sh drives a fabricated project (every
column non-zero) and an empty one (all zeros, n/a). Always exits 0.
```

## plugins/design-kit/scripts/__tests__/dk-usage.test.sh

### Header, moved 2026-11-25 (0.20.0)

Moved verbatim, with only each comment's `# ` leader removed.

```text
Drives dk-usage.sh on (a) a fabricated project where every column is non-zero — a
usage ledger, two decision rows, a DECISIONS.md line naming a component path, a git
commit touching that path inside the 7-day window, a revisited artifact, a deck with a
PDF — and (b) an empty project: all zeros and followed-by-commit = n/a. A decision row
adds counts, never text or a path of its own. Exit is 0 throughout.
```

## plugins/design-kit/scripts/__tests__/snapshot.test.sh

### Header, moved 2026-11-25 (0.20.0)

Moved verbatim, with only each comment's `# ` leader removed, when the case of sets outside `shots/` was added.

```text
Drives snapshot.sh: the argument errors (exit 1), the unreachable exit (exit 2,
NOT MEASURED — never a green), the pairing of two fixture shot sets through
`review` in BOTH diff-engine branches (Pillow present → a heatmap and a
percentage; Pillow absent → `no diff engine: install Pillow` and the pair alone,
forced with a PYTHONPATH stub so the branch runs on a machine that has Pillow),
the --storage-state checks (a missing, malformed or empty file, one inside a repo
that git does not ignore, a TRACKED one → exit 1; an ignored one reaches the browser
layer → exit 2 at a dead URL), a review run from a SUBDIRECTORY landing in the root's
.cc-artifacts/design-kit/ with a git-ref base read from the toplevel (and one whose shots sit under
the pre-2026-11-14 .design-kit/), and — only when a
Chromium-family browser is installed — one real shoot of two routes at two device
sizes off a throwaway python3 -m http.server, plus a cookie-guarded route shot
through a state file, where the SERVER logs the cookie and a localStorage beacon,
and an expired session that must shoot with a WARN naming the login URL.

WHAT THIS DOES NOT PROVE. That a shot LOOKS right: nothing here opens a browser
at a pixel and judges it, which is the agent-graded half snapshot.sh's header
claims. The fixture PNGs are flat 4x4 colour fields, so the percentage they
produce is 0 or 100 and never exercises a partial-page change. That a state file
SAVED by Playwright replays here — the fixture is hand-written in its shape; the
save was run by hand once (CHANGELOG 0.5.1). With no browser installed both shoots
are skipped and this file says so on stdout. Every server start retries on a fresh
port, but the two dead-URL picks ($port_dead, $port_free) still trust bind-then-close:
they misfire only if another process binds that exact port AND answers HTTP in the run.
```

### A browser killed for not closing (2026-12-08, 0.24.4)

A stand-in browser (`stuck-browser`, python3) lays out the singleton folder as Chrome 158 does: `com.google.Chrome.XXXXXX` in TMPDIR holding `SingletonSocket` and a `SingletonCookie` link, named by the profile's `SingletonSocket` link. It answers every command but `Browser.close` with an empty result and never exits. The signed-in shoot then fails at once (no `targetId`) and takes the kill path: `Browser.close` 5 s, the 10 s wait, then the kill. The case asks for exit 2 within 14.5 to 30 s, no stand-in left, and TMPDIR empty. Red with snapshot.sh of 0.24.3: `FAIL: killed: its singleton folder: left behind in TMPDIR: com.google.Chrome.t7tyl4gh`. Green with the fix, 3 runs in 3.

Why not a real browser stopped, as check.test.sh's case does: every call of the shoot waits 30 s for its answer, so a stopped Chrome holds the case 45 s (measured, § plugins/design-kit/scripts/snapshot.sh). The real layout is the one check.test.sh's case meets. The stand-in's `SingletonSocket` is a plain file, not a socket: a socket's path under a deep TMPDIR can pass the 104 bytes macOS allows. The case sits in the half that has a browser, for its site server, so it is not run where no browser is found.

### A stand-in that ends with its pipe, a wrapper, a relative TMPDIR (2026-12-09, 0.24.7)

- **Backlog L346-3.** The stand-in slept an hour on its pipe's end and the EXIT trap did not kill it, so an interrupted run left it running. It now writes `eof` to `STAND_IN_LOG` and exits, and `stop_all` kills any process with its path. By hand, 2026-12-09: TERM to the harness during the killed case left nothing with 0.24.7's harness; with 0.24.6's, the stand-in and the shoot's driver were still running 3 s later.
- **Teeth kept.** With the stand-in now leaving by itself, "still running" alone could not tell a kill from an orphan, so `killed_by_shoot` also fails on an `eof` in the log: a stand-in the shoot killed never reads its pipe's end.
- **New cases.** "deaf behind a wrapper" and "a relative TMPDIR" (§ plugins/design-kit/scripts/snapshot.sh, 2026-12-09). In the browser half, beside the killed case, for its site server.
- **Backlog L350-C5.** The no-browser line starts `SKIP:`, so `bash32-harnesses.sh` lists it among the cases a harness skipped.

### Round 2 (PR #358, 2026-12-09)

`stuck-browser` is export-lib.sh's `devtools_stand_in`: the killed case asks `STAND_IN_TABS=0 STAND_IN_CLOSE=never`, the wrapper case `STAND_IN_READ=deaf-at:Page.addScriptToEvaluateOnNewDocument`, the relative-TMPDIR case `STAND_IN_TABS=0 STAND_IN_CLOSE=quit`. New: "a Ctrl-C mid-shoot" (§ plugins/design-kit/scripts/snapshot.sh, round 2).

## plugins/design-kit/scripts/__tests__/unread-pick.test.sh

### Header, moved 2026-11-25 (0.20.0)

Moved verbatim, with only each comment's `# ` leader removed.

```text
Drives hooks/unread-pick.sh: silent without decisions, one line with an unread pick,
silent once consumed, silent past the decide phase, off-switch honoured, silent with
no python3, and SPEAKING again once a dead run's sentinel ages past the guard's TTL.
Notes: a count of open, not-yet-handed-out rows and the command; an instruction-shaped
note text, selector, page and board name must never reach the line; a board is named only as short
ASCII naming a file in boards/, an artboard only in 1..99; a note's 15-minute lease runs out.
A latest row without v:2 is called unconfirmed and gives a clamped board name or a count, nothing else of its own.

CLAUDE_PLUGIN_ROOT is exported because the shared phase guard resolves the hook's lane
from ${CLAUDE_PLUGIN_ROOT}/lane.tsv — the host sets it for every plugin hook, and
without it the guard fails open and every phase case below would pass for the wrong
reason. What this does NOT prove: that the model acts on the line (agent-graded).
```

### 0.22.0, 2026-11-30 — the counts against dk notes

Its notes cases write roots, actions, replies and status rows with a cursor beside them, and hold the hook's counts equal to the rows `dk notes` hands out on the same fixture; an instruction-shaped reply, action name and payload leave none of their words in the line.

## plugins/design-kit/scripts/__tests__/auto-bundle.test.sh

### 0.21.0, 2026-11-27

The payload is the host's PostToolUse shape (`session_id`, `transcript_path`, `cwd`, `hook_event_name`, `tool_name`, `tool_input`, `tool_response`), with `tool_input` as Write, Edit, MultiEdit and Bash send it. Limits are lowered, never exceeded: `DESIGN_KIT_LOCK_WAIT` for the busy line, `DESIGN_KIT_HOOK_DEADLINE` for the deadline. A `python3` stub first on `PATH` logs each start, which is what "in-process" means here: one python for an edit under `.src/`, none for a write elsewhere. The mark's order is seen through an artifact whose rename fails (a folder in its place): the mark is set all the same, and stays when the source goes back to v1's bytes. The host's matcher and timeout are not run.

## plugins/design-kit/scripts/__tests__/restore-notice.test.sh

### 0.21.0, 2026-11-27

Case (f) runs the real writer, `versions.py restore`, so the field names of writer and reader cannot drift apart. Case (c) needs a non-root user: root writes into a folder of mode 555. Case (g) proves registration, which the host alone exercises.

## plugins/design-kit/scripts/__tests__/export-lib.sh

Added in design-kit 0.21.1 (review fix G1-8, 2026-11-30) so the three export harnesses and dk.test.sh share one copy of the stand-in browser, its launch check, the 90 s listener, the PDF page reader and the leftover and port-8123 probes. The no-network flag list is read from render-check.py rather than copied, so a flag added there needs no harness edit. Its limit: the 8123 probe sees only a process whose arguments name the harness's own temp folder, so a preview another tool starts meanwhile cannot fail a run.

### devtools_stand_in (2026-12-09, 0.24.7, PR #358 round 2)

One stand-in browser for check.test.sh and snapshot.test.sh, which each had their own with the same contract (the coordinator's Q3). It speaks the DevTools pipe on fds 3 and 4, lays out Chrome's singleton folder in its TMPDIR as given (relative stays relative), goes on when its profile is gone, and logs each method, `eof` on its pipe's end and `closed` at the end of a slow close to `STAND_IN_LOG`. A stand-in its driver killed never writes `eof`, which is how the cases tell a kill from an orphan. The knobs: `STAND_IN_TABS=0`, `STAND_IN_LOAD=1`, `STAND_IN_READ` (one, deaf, slow, deaf-at:<method>) and `STAND_IN_CLOSE` (answer, never, quit, slow); the header's comment above the function lists what each does. Taskmaster's preview-check.test.sh keeps a stand-in of its own: taskmaster installs without design-kit.

## plugins/design-kit/scripts/__tests__/page-export.test.sh

### 0.21.1, 2026-11-30

Stand-in browsers need no browser: `export-lib.sh`'s `stand_in`, which logs its arguments, says a line on stderr (Chrome's sandbox error unless given another) and exits 1 (the launch, the sandbox line only on that error, another line passed on with "exited before answering", `DESIGN_KIT_BROWSER_NO_SANDBOX=1`); `mute`, which never answers, beside `deaf.py`, a server that ignores SIGTERM (the time limit, and a cleanup that ends both within 12 s); `twice`, which sends SIGTERM twice while the run closes and reads the private server's port (the cleanup, and a port that is neither 8123 nor one of 8124 to 8139); and an in-process stand-in for `render()`'s refusals (a first URL that is not the static content URL, a 404 document). Limits are lowered in-process (`m.check.TOTAL_S` to 2 and 6, `m.check.LOAD_S` to 1), never waited out. The inside cases use `DESIGN_KIT_DIR`, and a free `DESIGN_KIT_PORT` for the server `preview.sh` starts. Teeth: with `stay()`'s navigation check removed in a scratch copy, the navigate-away case failed ("FAIL: a page that navigates away: rc=0"), run on 2026-11-30 in Google Chrome 158.0.8127.36. After the review's request fence, the same removal fails the case that replaced it ("FAIL: a page that navigates itself to a loopback port answering 204: rc=0, 0 connections"), and with the fence's `Fetch.enable` removed instead it fails with "rc=4, 1 connections", both run on 2026-11-30 in Google Chrome 158.0.8127.36.

## plugins/design-kit/scripts/__tests__/deck-export.test.sh

Moved verbatim on 2026-11-30, with only each line's `# ` leader removed; the file keeps a three-line header.

### Header (0.21.0)

```text
Drives deck-export.sh: usage exit 2; --pdf with no browser exits 3 and names
what to install; --pdf with a browser on this machine writes a real PDF (skipped
with a note when none is found); --pptx without pptxgenjs and without consent
exits 3 naming the variable; --pptx with DESIGN_KIT_TEST_NETWORK=1 installs and
writes a PPTX whose slide count matches the deck (opt-in: it downloads).
```

### 0.21.1, 2026-11-30

Parity and the control arm, as line 2 of the header records them: the fixture prints 3 pages of 960 x 540 pt, 0.21.0's print measured on 2026-11-30 in Google Chrome 158.0.8127.36; 0.21.0's print of the probe deck drew the frame, 4 magenta fills where the deck's own block alone gives 2, and reached the listener, 1 connection, run once on 2026-11-30 in Google Chrome 158.0.8127.36. The control arm is run once and recorded here, not on every run (the export-sandbox spec's decision 6). The inner run with no browser under `DESIGN_KIT_REQUIRE_BROWSER=1` (`DESIGN_KIT_BROWSER=/nonexistent` and a temp `HOME`; the override returns before any search, so `PATH` stays whole) is its criterion-8 check: the harness fails rather than skips.

- **The probe's block.** The probe deck first drew only the frame, and the harness asserted 0 magenta fills, which a reader that reads nothing also gives. A magenta block on the last slide, another page and so another content stream, now prints alone as `block.pdf`, and the probe must give exactly that count: a scratch copy whose reader counts nothing failed ("0 magenta fills where its own block alone gives 0"), and 0.21.0's print gives 4 where the block gives 2. The count is taken from that export, not written in, since it is how many times Chrome's PDF writer sets the colour, not a property of the export.
- **The listener** runs 90 s, writes its count by rename, and is checked alive before the count is read (`export-lib.sh`'s `listen`, which the board and page harnesses share); the stand-in browser's case checks exit 4, an earlier PDF kept, and that no folder or server is left. `--help` prints the script's header lines, checked for the synopsis and the exit-3 sentence.

## plugins/design-kit/scripts/__tests__/board-export.test.sh

Moved verbatim on 2026-11-30, with only each line's `# ` leader removed; the file keeps a three-line header.

### Header (0.21.0)

```text
Drives board-export.sh: no browser → install hint and exit 3; missing meta tags →
exit 2; with a browser on this machine, one artboard exports to a real PNG and
--pdf writes a PDF. The browser half is skipped with a message when none exists.
```

### 0.21.1, 2026-11-30

Parity and the control arm, as line 2 of the header records them: artboard 2 alone is a 375 x 812 PNG and the board prints 2 pages of 612 x 792 pt, 0.21.0's sizes measured on 2026-11-30 in Google Chrome 158.0.8127.36; 0.21.0's capture of the probe artboard, before its 50 x 40 block was added, showed the frame, 120000 of 120000 pixels magenta, and reached the listener, 1 connection, run once on 2026-11-30 in Google Chrome 158.0.8127.36. While the work was planned, a virtual-time budget set after the load event gave artboard PNGs byte-identical to 0.21.0's (relayed from the planning run, not rerun). The control arm is run once and recorded here, not on every run (the export-sandbox spec's decision 6). The inner run with no browser under `DESIGN_KIT_REQUIRE_BROWSER=1` (`DESIGN_KIT_BROWSER=/nonexistent` and a temp `HOME`) is its criterion-8 check. The probe's listener runs 90 s, writes its count by rename and is checked alive before the count is read, as the deck harness's is. `--help` and the missing-board error are checked for the synopsis and the exit-3 sentence of the header lines `--help` prints.

## plugins/design-kit/scripts/snapshot.sh

Moved verbatim on 2026-10-28. The header is what `--help` prints (`usage` echoes line 2 down to `set -euo pipefail`), so it keeps its usage text and loses only the history: the two paragraphs below are as they stood, and the file keeps them minus the session finding, the measurement date and the scattered-dir story. The pointer sits after `set -euo pipefail`, out of the help. The `#` lines inside the python heredocs are code and stay.

### Header: behind a login

```text
BEHIND A LOGIN. Every authenticated app in the measured sessions sat behind a login
this script could not pass, so none of them could get a before/after here (the
marketplace's rationale/2026-09-25-session-plugin-usage-review.md, UI/UX section).
--storage-state FILE replays a signed-in session: a Playwright storageState JSON,
{"cookies": [...], "origins": [{"origin", "localStorage": [{name, value}]}]}, saved
by whoever signed in
through the project's walk access, a self-registered or seeded test user and never
the user's own account (README, "Behind a login", has the one-call way to save it).
The browser's --screenshot CLI has no way to take a cookie, so this path drives the
same browser over the DevTools protocol on a pipe (--remote-debugging-pipe, python3
stdlib only): cookies set before the first navigation, localStorage seeded on each
new document of a matching origin, one browser for every shot. It settles in REAL
time — the load event, then 500 ms with no request in flight, at most 3 s — because
a virtual-time budget left CDP screenshots hanging (measured 2026-09-25, Chrome 153).
A route that ends on another URL (a sign-in redirect, an expired session) is still
shot, with a WARN naming where it landed; a file holding cookies for other hosts than
the base URL's draws a WARN too. The file holds a live session token: one
inside a git work tree that git does not ignore (a tracked file never counts as
ignored) is REFUSED, exit 1 — keep it under .design-kit/, which dk.sh keeps ignored,
or outside the repo.
```

### Header: where shots go

```text
WHERE SHOTS GO. $DESIGN_KIT_DIR (dk.sh exports it, anchored at the project root),
else .design-kit at the git toplevel — not under a subdirectory the shell cd'd into,
which scattered a second .design-kit/ (finding 2 of the same rationale file).
```

### check_state

```text
check_state <file> — exit 1 unless it exists, reads as a storageState, and cannot be
committed. `git check-ignore` never reports a tracked file as ignored, so a tracked
state file is refused even when a .gitignore pattern matches it.
```

### The browser probe

```text
The browser lives in board-export.sh; this asks it rather than re-implementing the
probe order, so a new install path is added once.
```

### review: git archive from the toplevel

```text
From the toplevel, with a toplevel-relative path: `git archive` refuses a pathspec
outside the cwd, so run from a subdirectory it never found the root's shots.
```

### 2026-11-13 — the 500 px floor, stated

Measured on Chrome 157: `--headless=new --window-size=390,844 --screenshot` writes a 390x844 PNG of a page laid out with `innerWidth` 500. So `--device mobile` shots are the left 390 px of a 500 px layout. Stated in the header's misses; not reworked (dk check emulates exact widths over DevTools).

### 0.20.0 review, 2026-11-25 — a review shows copies

From 0.20.0 a review page may load images from `shots/` and `reviews/diff/` alone, so one whose sets lie elsewhere (task-runner's walk writes `<docroot>/<group>-before` and `<docroot>/<group>`; `dk snapshot --out`) showed broken images. The rule stays: a PNG outside `shots/` is copied to `reviews/diff/<review>/<side>__<device>__<route>.png` and the page shows the copy; the folder is removed first, so a review written again holds its own copies alone. A PNG that is a symlink is not copied, since the copy would serve what it points to. Sets under `shots/` are shown where they are, the dot folder of a `--base <ref>` (404, older) included. Red: `FAIL: a review page of sets outside shots/ should load every image it shows` (HTTP 404).

### 0.20.1, 2026-11-25 — the help

The help said that shots outside the docroot open from disk and are 404 through the server; since 0.20.0 `review` copies them. `snapshot.test.sh` takes the folder from `--help` and looks for the copy there.

### 0.20.2, 2026-11-26 — a git ref's shots, and the printed address

- `--base <ref>` reads the committed shots into `shots/_base-<ref>/` at their path in the repository, so `.cc-artifacts/` (or `.design-kit/`, for a ref from before 2026-11-14) lies on the way. The server serves no dot folder, so the review page showed them as 404, which the 0.20.0 review's section above records. `shown()` copies a shot with a dot folder on its way under `shots/` into `reviews/diff/`, as it copies one outside `shots/`.
- Case (`snapshot.test.sh`): the review page of a git-ref base loads every image it shows, with the shots committed under the new path and under `.design-kit/shots`.
- The `url=` line printed `.preview.url` and the LAN key as they stood; both go through `picks.py`, so a planted `shots=forged` line stays inside one JSON string (two cases).

### 0.20.2 review, 2026-11-26 — -I, and the address

- The inline python3 of `find_set`, `check_state`, the base-URL probe, the signed-in shoot and the `--base` path run with `-I`: a project's own `json.py` at the root ran under `dk snapshot --storage-state` and `dk review`. The review-page writer is the exception: it drops the cwd, `''` included, from `sys.path` instead, so a Pillow installed with `pip --user`, and `PYTHONPATH`, still load. `dk.test.sh`'s shadow case runs both verbs.
- The `url=` line is `picks.py address` with the review's path (picks.py above). (0.20.2's review round, relayed.)

### A killed browser's singleton folder (2026-12-08, 0.24.4)

- **What.** The signed-in shoot's `finally` kills a browser that neither answers `Browser.close` in 5 s nor exits in the next 10 s (`proc.kill()`, the main process alone), and then removed the profile. So Chrome's singleton folder stayed in TMPDIR (§ plugins/design-kit/scripts/render-check.py has the layout).
- **Fix.** After the kill it waits up to 5 s for the browser to end. Once it has, `leftover()` removes that folder as render-check.py's does. It is a copy in the heredoc, not an import of render-check.py: loading that file runs its module code, which loads serve.py and reads check.js, a dependency the shoot has no other use for; and taskmaster's preview-check.sh, the third copy, installs without design-kit. (Corrected 2026-12-09, 0.24.7: this line first gave "keeps to the standard library" as the reason, which all three copies do. Since 0.24.7 check.test.sh holds the three byte-identical.)
- **Measured.** Chrome 158.0.8127.107, 2026-12-08. A route that never loads, its browser stopped (SIGSTOP) as soon as its `SingletonLock` named it: the shoot's pending call ran out at 30 s, then the kill path, exit 2 after 44,969 to 45,018 ms. Before the fix, TMPDIR kept the singleton folder in 4 runs of 4. In 1 of them it kept the profile too (`dk-snapshot-k397m61z`). The `rmtree` ran right after the kill with no wait; read as the browser's helpers still writing into the profile, not shown. With the fix, TMPDIR was empty in 4 runs of 4.
- **Residual.** The kill reaches the main process alone, since the browser shares the shoot's process group. Its helpers end on their own once it is gone, and the profile's removal could still meet one; not seen in 4 runs.
- **Case.** snapshot.test.sh's "killed: its singleton folder", through a stand-in browser (§ plugins/design-kit/scripts/__tests__/snapshot.test.sh).

### A group kill, writes with a deadline, signals (2026-12-09, 0.24.7)

- **What.** Backlog L346-8 and the wrapper case the brief settled (#346's L2 had been left). The signed-in shoot's `call()` wrote with a blocking `os.write`, so a browser that stopped reading held it for good once the pipe filled; its deadlines and the settle used `time.time()`, which a clock step moves; the browser shared the shoot's process group and the kill was `proc.kill()`, the direct child alone, so behind a wrapper that forks the browser and waits (snap's chromium, a shell wrapper) the browser lived on while its profile was removed; and the shoot had no signal handler, so a TERM ended it with no `finally`.
- **Fix.** The browser starts in a session of its own and the kill is `os.killpg` of that group while the browser is not yet reaped. The command pipe's write end is non-blocking and each write ends at its call's deadline, all deadlines on `time.monotonic()`. The first TERM, HUP or INT raises `SystemExit(2)` (NOT MEASURED), which runs the cleanup; later ones are ignored; the three are blocked while the browser starts and while it is closed. The browser gets TMPDIR made absolute, and `leftover(profile)` is the byte-identical copy (§ plugins/design-kit/scripts/render-check.py).
- **Cases (snapshot.test.sh).** "deaf behind a wrapper": a wrapper that forks the stand-in and waits, the stand-in stopping its reads as a 400 KB localStorage seed is written; want exit 2 in 44.5 to 60 s (the call's 30 s, `Browser.close` 5 s, the 10 s wait), the stand-in killed, TMPDIR empty. Red with 0.24.6's snapshot.sh and with the write left blocking (`the shoot still ran 70 s after it started`), red with `proc.kill()` back (`the browser was not killed: running [230658], read its pipe's end 0 time(s)`). "a relative TMPDIR": red with the environment left as it is (`[com.google.Chrome.stuck254470]`). Green with the fix (2026-12-09).
- **Residual.** In its own session the browser no longer gets a signal sent to the shoot's group, from a terminal's Ctrl-C say; the shoot's handler then closes it. A shoot killed with SIGKILL leaves its profile, as before: Chrome 158 exits by itself within 3 s once its DevTools pipe closes (probe, 2026-12-09, a driver SIGKILLed 4 s after start: no Chrome left, its singleton folder removed by Chrome). The plain path (`--screenshot`) kills nothing and is unchanged.

### Review round 1 (PR #358, 2026-12-09)

The shared block (`Stalled`, `write_by()`, `browser_env()`, `leftover()`, § plugins/design-kit/scripts/render-check.py, same round) replaces the shoot's own write loop and environment; a cut command stops further sends, so "deaf behind a wrapper" now ends after the call's 30 s and the 10 s wait (case window 39.5 to 60 s). `held()` is `signals_held()`, as in render-check.py, and no longer shares a name with `leftover()`'s variable. Standing of the shoot's signal handler, its held start and cleanup, and its monotonic timers: recorded (no case signals the shoot or steps the clock); the CHANGELOG's first cut called them gate.

### Round 2 (PR #358, the coordinator's review, 2026-12-09) — a Ctrl-C ends the shoot as interrupted

The handler turned a Ctrl-C into `SystemExit(2)`: Python 3.8 and later had ended on the uncaught KeyboardInterrupt killed by SIGINT, and bash, seeing a child that exited normally after a SIGINT, takes the interrupt as handled, runs `not_measured` and lets a calling loop go on. After the cleanup, a shoot whose first signal was SIGINT restores its default action and sends SIGINT to itself, so the heredoc, then snapshot.sh, end killed by SIGINT. A TERM still exits 2 (NOT MEASURED). Case: snapshot.test.sh "a Ctrl-C mid-shoot" sends SIGINT to the shoot's process group while a route loads and wants snapshot.sh killed by SIGINT after `Browser.close`; red with the re-raise removed (`got [2 closed]`).

## plugins/design-kit/scripts/codebase-scaffold.sh

Moved verbatim on 2026-10-28. Lines 2-34 stay as they were: `--help` prints them by number (`sed -n '2,34p'`).

### Header: what it does not catch

```text
WHAT IT DOES NOT CATCH. A project with two stacks (Laravel + a separate Vite SPA)
resolves to Laravel because `artisan` outranks `vite.config.*`; pass --stack to
override. It never starts the dev server and never composes the design — the
model does both; the strip proves the imports resolve, nothing more. Inertia with
the Svelte adapter stays `laravel`. An APP_URL that is not the URL the app is served
on (the skeleton's bare http://localhost under `php artisan serve`) is printed as is.
A Tailwind v4 entry stylesheet the scaffold cannot find (Nuxt's, any but
resources/css/app.css on Laravel) gets no @source line. Standing:
scripts/__tests__/codebase.test.sh drives --detect and --create on a Vite React
fixture (plain, inventory-filled, alias-imported), a Laravel fixture and Laravel +
Inertia React and Vue fixtures, and cmp's the stylesheet and routes file after cleanup.
```

### mark_line

```text
mark_line <file> <line>: append once, after a newline only when the file ends without one
(a routes file with no final newline had its last route joined, then deleted by cleanup)
```

### laravel: the plain template

```text
the wrapper (<x-app-layout> vs a standalone page with the layout's @vite) is
evidence-based, so the plain template also goes through scaffold-fill.py
```

## plugins/design-kit/scripts/codebase-cleanup.sh

Moved verbatim on 2026-11-21, when the header went to three lines (`--help` prints lines 2-5).

### Header before 0.19.3

```text
codebase-cleanup.sh — remove every scratch file codebase-scaffold.sh wrote.

WHAT IT CATCHES. Any path containing `__design-kit__` under the project (skipping
node_modules, vendor, .git, .cc-artifacts, .design-kit) is deleted, and every line carrying the
`__design-kit__ scratch` marker is stripped from routes/web.php and from any .css
file (the scaffold's Tailwind v4 `@source` line), restoring each file's bytes —
including a missing final newline. `--verify` only lists leftovers and exits 1 if
any exist — the gate a command runs after the pick, so "cleaned up" is proven, not
asserted.

WHAT IT DOES NOT CATCH. A scratch import the model added to an EXISTING file
(a provider registered in app.tsx, a route in a file other than routes/web.php)
carries no marker and survives; the skill forbids that edit and `git status`
is the check. A marked line in a .css under node_modules or vendor is not searched.
Standing: scripts/__tests__/codebase.test.sh drives remove and --verify on its
fixtures and cmp's the stylesheet and routes file against their originals.
```

### routes/web.php at any depth (0.19.3)

Only `./routes/web.php` was read. Once `dk.sh` ran cleanup from the project root, a Laravel app in a
subdirectory (`apps/api/routes/web.php`) would have kept its marked route line while `--verify`
said clean, so the route file is now found at any depth, by name, outside the pruned directories.
Red against the 0.19.2 script: `FAIL: verify from above the app missed its routes/web.php`
(`codebase.test.sh`).

## plugins/design-kit/scripts/handoff-drift.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints only its first line, which the file keeps) and one `#` block.

### Module docstring

```text
handoff-drift.py — how far shipped code drifts from the repo's declared tokens.

TWO MODES, ONE TOKEN READER.

BUNDLE MODE (the default, `handoff-drift.py <dir>`) — how far a Claude Design
handoff bundle drifts. Every colour (hex, rgb(), hsl(), oklch()) and font-family
the bundle's .html/.css files use, against every token the repo declares: `--name:`
custom properties in CSS under src/, resources/, app/, styles/ and the repo root
(this covers Tailwind v4 `@theme` blocks), `key: '#hex'` pairs in tailwind.config.*,
and `$value`s in design-system/tokens.json. Prints one DRIFT TABLE row per distinct
bundle value: nearest token, distance, verdict `match` (exact), `near` (RGB
distance <= --near, default 24) or `no token`. Exit 0 always — the table is the
output; a `no token` row is a question for the user, not a failure.

SCAN MODE (`--scan PATH...`, what `dk drift` runs) — the same question asked of the
project's OWN components. Reads .tsx/.jsx/.vue/.blade.php/.css/.scss and reports
two hit kinds: a literal colour that resolves to no declared token, and a NAMED
TAILWIND PALETTE utility (`bg-indigo-500`, `text-slate-700/50`) whose palette name
is not a declared token name — the shape that bypasses the token layer entirely, so
`dk check` and the bundle table above both stay green while the components drift.
`--ci` exits 1 on any hit; without it the table is the output and the exit is 0.
No token source anywhere exits 2 (`not measured`) in either mode: a drift check
that cannot find the tokens has not cleared anything.

WHAT SCAN MODE DOES NOT CATCH, named rather than implied. Spacing, radius, shadow
and font drift (colour only here). A colour computed at runtime, or one arriving
through a CSS file the token reader already treats as a DECLARATION site — a
literal on a `--name:` or `$name:` line is the token being defined, never a hit.
An `href`/`to` attribute value is blanked before the scan, so a `#dad` anchor is
not read as a colour, but any other 3-hex-digit slug in other syntax still is.
`bg-primary` and `var(--primary)` are clean BY CONSTRUCTION — this check proves a
component went through the token layer, never that it picked the right token, and
semantic misuse (the right token on the wrong role) is invisible to it. A named
palette utility is judged on the class STRING, so a project that renamed a scale to
`indigo` in tailwind.config is reported unless tokens.json declares that name too.
Standing: scripts/__tests__/handoff.test.sh drives bundle mode, drift.test.sh
drives scan mode (hit, clean, --ci exit, not-measured).
```

### TW_SCALES

```text
The Tailwind default palette scales. A utility naming one of these reaches a
colour without passing the token layer at all, which is why the class STRING is
the evidence here and no value lookup happens: `bg-indigo-500` resolves inside
Tailwind, never inside design-system/tokens.json. `bg-primary`, `bg-brand-600`
and any other semantic name are clean by construction — that is the whole point.
black/white/transparent/current/inherit are deliberately absent: `text-white` on
a dark button is not drift, and a row that fires on every real page is a row
someone switches off within a day.
```

## plugins/design-kit/scripts/serve.py

### 0.20.0, 2026-11-24 — pages leave the control origin

Milestone 1 of the "own artifacts" work; the scan, the spec and the red-team record live in the gitignored `.cc-artifacts/`. What a page, another site or a phone can still do, and what a user can do about it: `rationale/design-kit-threat-model.md`.

**What shipped that made it exist.** Until 0.19.3 one origin served model-written pages, the gallery, the notes, the check results and the write routes, with no policy header, no sandbox and no `Host` check on GET. The scan of 2026-11-23 ran what follows from that: a page's script posted a pick and a note and read other pages and their notes (I1); a page framed in the gallery rewrote the gallery's DOM (I2); `Host: evil.example` got pages and the index (I3); a symlink in the docroot was followed (I4); `dk decision --latest` printed a planted prompt raw, and the skill treated pick text as requirements (I5).

**One port, two kinds of document.** A page URL answers the viewer; the page itself is served only under `/_c/<segment>/`, sandboxed into an opaque origin by its own answer (isolate.py below). Rejected when the user chose the approach on 2026-11-24: a second port (pages keep their storage but share one real origin, so a page reads another page's data, and the LAN needs two ports) and headers on the page alone (a top-level page can leak by navigating itself away, and notes leave the page). The trigger to go back to a second port, deck keys, print or downloads that cannot work inside the frame, was probed in Chrome 158 the same day and not met.

**What the code does that the spec does not say.** A framed GET is written up to the in-page client, then the rest once the viewer passes on that the frame has a size: 50 ms at least (`FRAME_FLOOR_S`), 300 ms at most (`FRAME_WAIT_S`). Chrome starts an out-of-process frame at 0x0. frame.js polls `innerWidth` every 10 ms for 300 ms and posts `sized`; the viewer asks `/_sized?p=<the frame's path>` once per frame, which sets every request of that path still waiting. The frame's own policy allows no connection outside its folder, hence the parent. Waiters are keyed by path, so a second load of the same page (two tabs) can be released by the first one's size: the floor keeps that case where the fixed wait left it. A gallery thumbnail (Referer `/_gallery`, or `/` with no index.html) gets the floor alone: Chrome gives a host six connections, the gallery's stream holds one, and five held thumbnails would leave the gallery's `/_sized` nowhere to go, so each would sit out the 300 ms (Claude Code's review, 2026-12-18). Five or more viewer tabs on one server meet the same queue and wait up to 300 ms. Until 2026-12-18 this was a fixed 50 ms: a page's first script saw 0x0 in 9 of 24 loads with no wait and 0 of 24 with it on a quiet machine, but CI runners still hit it (one load in 8 on 2026-12-18, viewer.test.sh). Re-measured that day with a throwaway probe of 24 viewer loads through `browser_lib.py`, on a machine doing nothing else: no wait 6 of 24, 50 ms 0 of 24 at a 117 ms median load, the handshake without the floor 0 of 24 at 100 ms. A slower machine was not measured: a run under CPU load was refused by the session's permission check. A client that never passes the size on (a script, `curl`) waits the full 300 ms; two loads of one path at once release each other. `may_load` is asked about the resolved path too, so a motion folder that is itself a symlink inside the docroot loses its files. The 404 of a path the page may load carries `Access-Control-Allow-Origin`, so the page reads it as a 404. `without_key` keeps the query as it was typed, and only an exact `static=1` asks for the raw page. `/_page` is `writable` only where a POST would be taken, which a loopback peer naming a LAN `Host` is not. `host_ok` matches a strict form before `urlsplit`, which drops tabs and newlines and skips userinfo, so a POST to `user@localhost` is refused too. A page's own stream (`/_events?page=`) ignores the other pages of its folder, which the page can never load. `/_notes` also returns rows filed under the folder form of an index page, so notes left on `/motion/x/` before the update still list.

**Measured on 2026-11-25 for the threat model** (a served temp docroot, one run each): a hard link to `workshop.json` inside the docroot answered 200 while `/workshop.json` answered 404; a page opened at `?static=1` navigated itself to a second server with its data in the address (1 request), the same page framed made 0 and was replaced by the stopped area; a raw page's XMLHttpRequest, beacon, fetch and form to the write routes left no file.

### 0.20.0 review, 2026-11-25 — a cid is required, and the viewer gets its rules

- **A cid.** A pick or a note posted with none was recorded, so a send repeated after a lost answer could make a second row; `/_decision` and `/_note` answer 400 without 16 hex digits now. `/_allow` needs none: an approval sent twice is one approval.
- **Rules.** `viewer.js` held its own copy of the knob table, the limits, the hidden characters, the sandbox tokens and the gallery's address. They travel in `data-rules` of the viewer's document instead; `/_page` keeps the fields the spec fixed.
- **`SERVER_VERSION` 2.** `viewer.js` is read from disk at each request and the document comes from the running process, so a server started before the review would hand the new script a document with no rules: it is restarted.
- **One home each.** What a page is, the content prefix, the opener that follows no link and the replace in one step are isolate.py's; the escape is `escape`, which `show`, dk.sh and the report lines share; a row and its version are picks.py's. `flow_steps` no longer builds a fake row to read `workshop.json` through.

### 0.20.0, 2026-11-25 — the Firefox hand run

Playwright's Firefox build 1555 (157.0, BuildID 20261002045259), headless, Linux, with the prefs Playwright ships in the build. Each run had a network namespace of its own with only the loopback address in it (`unshare -rn`). The spec's criteria 2, 6, 19, 28 and 33, two ways:

- **With no driver**, once: `firefox --headless --profile DIR --no-remote URL` on nine pages of `attack.test.sh` (frame.js there; loads, top and self navigations, posts, the SVG and the XHTML; no click), a second local server counting what arrived: 0 requests, and 56 from the same nine on the control server.
- **With the build's own WebDriver BiDi server** (`--remote-debugging-port`), three times or more, the same result each time. A page cannot report by POST from inside the sandbox, and none can see the viewer or press a key in it. So the bodies of `viewer.test.sh` (the parts `files`, `picks`, `once`, `place`, `prints`, `keeps`) and `attack.test.sh` (without its approved-host part, which needs Chrome's host map) ran as they are on a scratch stand-in for `browser_lib.py` outside the repository. `notes` stops at the second failure below, so its steps were driven one by one.

**Criterion 2: held for every vector it lists; one more vector failed.** Fetch, beacon, EventSource, WebSocket, image, form, popup, top navigation, the six self navigations, the own-folder SVG and XHTML: 0 requests, frame.js there and undone. The control: 6 of 6 self navigations with the driver and without, 71 of the 73 other paths. 36 of attack.test.sh's 39 assertions there held; the other three are the tab and the request below, and the two control paths that did not arrive. **Failed:** in a page that undid frame.js, a Ctrl- or Shift-click event that the page's script makes itself on a link, while it handles the user's plain click or key press (ArrowRight), opens a real tab or window: 1 request, the page's text in its address. Chrome 158, the same probe: no tab, no request. None with no user action, with frame.js there, or for a Meta or a middle click. The user's own Ctrl, Shift and middle click there open a tab and make 1 request each, Alt+click nothing. Says nothing here: `<a ping>` and `<link rel=prefetch>` did not arrive from the control either; DNS prefetch and WebRTC were switched off. Preconnect opened 0 connections, since the build holds `network.http.speculative-parallel-limit` at 0.

**With stock values.** A copy of the build whose `playwright.cfg` lost seven prefs (the pop-up blocker, the two delays after which input counts, `focusmanager.testmode`, the site isolation strategy, `fission.bfcacheInParent`, the speculative connections) gave the same for attack.test.sh, the script's own click and the focus below, but for preconnect: 2 connections.

**Criterion 6: held**, framed and raw, 9 assertions: the `a;b, c ü` folder's script, module, font, image, audio and JSON, a review's `shots/` image, a deck that loads no server file.

**Criterion 19: held**, 45 assertions: the strip and no row before Send pick, one row a send, a double click, a held and a lost answer, a tab reload after it, a change after it as a second row.

**Criterion 28: held but for the focus.** Arrows right after load; P and Ctrl+P fire `beforeprint` in the frame; Alt+N from page and viewer, not in a field of either; hover outlines; a click picks, and the composer has the focus; Tab then Enter picks; Note on this page with viewport, theme and console; Escape in the composer closes it, then the drawer, then the focus is on Notes. **Failed:** after Tab then Enter the composer opens and the focus stays on the element in the page, so what is typed next goes to the page (3 of 3) until the text box is clicked or Shift+Tab leaves the page. Escape pressed there closes the drawer, and the focus does not go to Notes (3 of 3 with no composer open; after one, the second Escape did put it there). Both fixed the same day (viewer.js below, the review). The cause: a `focus()` the viewer calls does not take the focus from an element focused inside the frame (a plain `#notes.focus()` did not either); after `iframe.blur()` it does. Also where a script put the focus on the frame, not where it is there from the load or a click on text.

**Criterion 33: held**, 18 assertions, with one wait added: a write less than 100 ms old when the driver closed the window was lost (frame.js names it), and `keeps` closes it that early, because its wait for the entry of `boards/going.html` is met by the second docroot's entry of the same name. Given 0.4 s, the deleted page's entry was there and went on the next load (4 of 4).

**Not driven:** the print dialog (with it the key press never returned, so `print.always_print_silent` was set); a window that really loses the focus; a tab brought to the front (BiDi's call did not answer, so each page had a window of its own). Not run: stock Firefox, Firefox on the LAN, the dark scheme, the other criteria.

### Header, moved 2026-11-25 (0.20.0)

Moved verbatim from the module docstring, whose first line and pointer stayed, when it was cut to three lines. `--help` prints the first line only.

```text
Serves a docroot (default ./.cc-artifacts/design-kit) on 127.0.0.1:8124: /_gallery, and / and /index.html while the docroot has no index.html, a gallery (flow strip, token badges, each page in a sandboxed frame; a design-system/ folder in it is not listed), /_events SSE (0.75 s poll: reload at any change; with ?page= at a change of that page's inode, size or mtime, or of the newest mtime of a file in its own folder that is not a page, gone when its file goes, 404 where there is no page), /_index.json, /_page?page= (Sec-Fetch-Site absent or same-origin: a page's title and framed content URL, and its allowed hosts for a peer that may write), /_c/<segment>/ (GET and HEAD, with no LAN key once isolate.open_segment opens the segment: its page with frame.js first, or a file isolate.may_load gives that page both by its path and by what it resolves to, each under page_policy, readable from any origin, no-store; a framed one opened as a document is 303 to its page URL), a page URL (text/html, .html, .htm, a folder's index.html or index.htm) the viewer (/_viewer.js, /_viewer.css), never the page itself, except that a loopback peer with a headless user agent or ?static=1, and Sec-Fetch-Site absent or none, is sent (303) to the page's static segment, any other file as it is; three write routes, POST /_decision (a v:2 pick of the fields picks.py keeps and the server's own prompt into decisions.jsonl, <= 64 KiB of JSON), POST /_note (a note row with text, every field clamped, numbers to +-1e7, into notes.jsonl, <= 8 KiB), both one row per cid among the file's last 50, and POST /_allow (a host one page may load from, in or out of .allow.json through isolate.set_allow, <= 8 KiB), each under its file's lock, loopback peer and Host, an Origin, when sent, of http:// and that Host, its own X-Design-Kit-* header, else 403 / 413 / 400; a lone surrogate in a stored text is stored as ?, a file that would pass 2 MiB answers 507, a failed write a JSON 500, and no file is followed through a symlink; GET /_notes?page= and /_checks?page= (loopback) list a page's notes and its last dk check (.checks/results.json, which render-check.py alone writes: no route takes findings). Never served (404 to GET and HEAD, origin- or absolute-form target): dot paths, auth/, the IGNORED state files, *.versions.json, directory listings, a path that resolves outside the docroot or to one of these. GET, HEAD and POST answer 403 unless Host is localhost or an IP literal, and 404 to Service-Worker: script; every answer carries isolate.py's headers, an XML type (SVG, XHTML) its sandbox policy. --lan binds 0.0.0.0, asks every non-loopback peer for the key in <docroot>/.preview.key (?key= once, then an HttpOnly SameSite=Strict cookie; else 403) and exits after DESIGN_KIT_LAN_MINUTES (60); every mode exits after DESIGN_KIT_IDLE_MINUTES (240; 0 = off) with no request that passed the key gate and no open stream, and on a self-exit (idle limit, LAN limit, Ctrl-C; not a kill) removes .preview.pid/.url/.bind/.ver while the pid file names it.
Misses: whoever holds the keyed URL reads every non-state file under the docroot, signed-in screenshots included, and the key crosses the network in clear (plain HTTP); whoever holds a content URL reads that page and its files with no key until the server stops; a hard link to a never-served file is served; a raw page opened by hand (?static=1) runs with no viewer around it; where no Sec-Fetch-Dest is sent (plain-HTTP LAN) only frame.js takes a top-level framed page to its page URL; a cid older than its file's last 50 rows is recorded again; a page's stream says nothing of a file that comes into its folder older than the newest there; a host without fcntl, or a lock file that cannot be opened, leaves a write unlocked; export and publish are scripts, not routes, and nothing restores an old version; port 8123 is never the default (the taskmaster/ui-ux mockup server); a page is rendered and checked only when dk check runs (render-check.py), never on its own.
```

### 0.16.0, 2026-11-13 — the check's routes (M3, render checks)

Milestone M3 of the preview-server work (the spec lives in the gitignored `taskmaster-docs/`). The header's last miss, "nothing proves a browser rendered a page", now reads: a page is rendered and checked only when `dk check` runs. The server's part: a loopback `?_check=<run>` gets `CHECK_TAG`, one same-origin `import()` of `/_check.js` (96 bytes), instead of the reload client, so the reload snippet is unchanged (758 bytes before and after, ceiling 800). The tag goes before `</body>`, or at the end of a page that has none, since the parser takes a trailing script into the body; the reload client keeps its old rule. `/_check.js` (`scripts/check.js`) and `/_check-axe.js` (`vendor/axe-core/axe.min.js`) sit in one `SCRIPTS` table with `/_note.js`, both loopback only (404 otherwise). `POST /_check` reuses `/_note`'s guards with its own `X-Design-Kit-Check` header; `check_row` keeps named fields, needs a run id matching `[A-Za-z0-9_.-]{1,48}`, keeps at most 60 findings whose id matches `[A-Za-z0-9][A-Za-z0-9._-]{0,63}`, clamps selector 300, text 200, detail 300, and appends under `.checks/.lock` to `.checks/inbox.jsonl`. `.checks/` is a dot folder on purpose: the dot rule keeps it unserved and `_newest_mtime` skips it, so a check never reloads an open page; `checks_dir` makes it 0700 and refuses a symlink there (500, nothing written). `GET /_checks?page=` (loopback, like `/_notes`) answers the page's entry in `.checks/results.json` and whether its mtime moved since. `show()` and its blank-character set moved here from `dk notes` so both readers escape page text with one function. Red, all in `check.test.sh` against a server without the routes: `FAIL: ?_check= from loopback did not inject the check import`, then each reject and the never-served probes.

### 0.15.0, 2026-11-13 — notes on any served page (M2, the feedback loop)

Milestone M2 of the preview-server work: A1, A2, A3, A4, A6 and A1c for design-kit. The spec lives in the gitignored `taskmaster-docs/`.

**Route (A1).** `POST /_note` shares `/_decision`'s guard code, refactored into `_not_local` plus one body reader: the key gate first, then a loopback peer even with a valid LAN key, a loopback `Host`, a loopback `Origin` when sent, its own `X-Design-Kit-Note` header (the decision header does not open it), 1..8192 bytes, a JSON object. `note_row` builds the row from named fields only, clamps each, and turns NaN, Infinity, booleans and strings in number slots into 0 (Python's `json.loads` accepts `Infinity`). `notes.jsonl` joined `IGNORED`, so it is never served and its writes do not reload open pages; `_newest_mtime` now also skips dot files (the `.notes.lock` lock and dk's `.notes.jsonl.tmp`), which are never served either. Without that, the first note created the lock, every open tab reloaded, and a half-typed note in another tab was lost. Appends and dk's rewrites hold `fcntl.flock` on `.notes.lock`, so a note posted while `dk notes --reply` rewrites the file is not dropped by `os.replace`. Red, run against HEAD's serve.py in a scratch copy: `POST /_note` 501, `GET /notes.jsonl` 200, `GET /_notes` 404, no outline tag on `?_outline=`.

**Widget (A2, A4, A6).** The reload client grew by one statement, `import(location.origin+"/_note.js").catch(function(){})`: 702 bytes before, 758 after, ceiling 800. `location.origin` rather than a bare path because a page's `<base href>` would otherwise send the import to another host. The script is `scripts/note.js`, served from the plugin, never from the docroot, so the opt-outs are the reload client's own: a headless browser, `?static=1`, a file, another server (the import 404s and the catch swallows it). The gallery gets the client without the import. Red: `FAIL: the reload client does not load the note widget from its own origin`, then `FAIL: /_note.js should be 200 JavaScript, got 404`. One exception to "not for headless": a loopback request carrying `?_outline=` gets `<script type="module" src="/_note.js">` and no reload client, and the script then draws only an outline, for `dk notes --shot`.

**Reader (A3).** `dk notes` hands out unread open rows and marks them (`handed_out`, a timestamp), `--all` lists without marking, `--wait` polls every 0.5 s and also returns on an unconsumed pick, printing it as `dk decision --latest` does and leaving it unconsumed, `--reply` rewrites one row under the lock, `--shot` runs the browser `board-export.sh --which` finds against `http://127.0.0.1:<port>` (not the URL file's host, which is the LAN address in LAN mode) into `.design-kit/.notes/` (0700, a dot folder, so never served). Red: `FAIL: dk --help does not document dk notes`. **Hook (A1c).** Red: `FAIL: notes line:` (silent). It counts open, not-handed-out notes and prints no page string; the board name of a pick, also page-posted, is now printed only when it is a plain file name, else "a board".

**Browser run, 2026-11-13** (Playwright's Chromium 157, headed user agent, through the Playwright MCP). On an artifact page: the toggle opened the panel and every element's bounding box was unchanged; the hover outline followed the pointer; a click on the Churn card's `2.1%` paragraph opened the box anchored under it with focus in the textarea; Send wrote `div[data-metric="churn"]:nth-of-type(2) > p`, which `querySelectorAll` resolves to exactly that element, viewport 1241×1252, theme `light`. A `dk notes --wait` started before the click returned with that row, exit 0. A page note carried `console.error('chart failed', new Error('boom'))` and an uncaught error as `["chart failed boom", "Uncaught Error: late failure"]`. `dk notes --reply … --status addressed` showed on the page after a reload. `?static=1`: no widget, no request for `/_note.js`, no console error. From a file and from another server serving a saved copy: no widget, no exception. On a board: Pick still recorded (`picked: 2`, toast, `dk decision --latest` read it), and typing `f`, `e`, `k` in the note box left the board's fit, edit and knobs alone. `dk notes --shot` wrote a PNG with the noted button outlined and no widget. Alt+N toggled; Tab to a page button and Enter opened the box on it. Two defects the harness could not see were found and fixed in this run: the module called `start()` above its `const` declarations, so it threw in the temporal dead zone and the import's catch hid it (no widget at all); and Escape kept the draft, so a reopened box doubled the text.

Not exercised: a screen reader (Chrome's accessibility tree lists the toggle as `button:Notes`; nothing more), Firefox and Safari, a page that styles every `div` or uses its own capture-phase handlers, a phone over LAN (the widget stays hidden off loopback by design). Residuals: a page carrying third-party script can post a note from the same origin; note text is user-typed and unverified; selectors that rely on `nth-of-type` break when the page's structure changes before a shot; no screenshot without a Chromium-family browser; notes do not travel with an exported or published page. The spec's A2 proof named a `variant` field on board rows; the row shape this milestone was given has none, so a board note's variant is only in its selector (`#board-1 …`).

### 0.15.0 review, 2026-11-13 — writes that answer, and stop

Cases added to `serve.test.sh` first and run red in a scratch copy of the unfixed server, then fixed:

- **A lone surrogate** (the widget cut text through an emoji) made the append raise `UnicodeEncodeError`,
  which nothing caught, so the post got no response; `knobs` and `text` in a decision could do the same.
  `_clean` replaces each with `?`, inside nested objects too. Red: `FAIL: a note with a lone surrogate should
  be 200 and stored with ? (000)`, the same for a decision. `RecursionError` is caught as 400 on the parse
  and the record; Python 3.14 here parses 8 KiB of `[` as a plain decode error, so that half was not
  reproduced.
- **Empty notes and failed writes** match taskmaster: a note without text is 400, a failed append a JSON
  500. Red: `FAIL: a note without text ({}) should be 400, got 200`, `FAIL: an append that fails (notes.jsonl
  is a folder) should answer 500, got 000`.
- **Numbers** clamp to ±10^7; `1e308` was a 309-digit integer per rect field. Red: `FAIL: note numbers are
  not clamped to +-1e7`.
- **A size cap.** `notes.jsonl` and `decisions.jsonl` stop at 2 MiB (507 with a JSON reason). Red: `FAIL: a
  post to a full notes.jsonl should be 507 …, got 200`, the same for `decisions.jsonl`.
- **No symlink.** `notes.jsonl` was opened with `open("a")`, so a tracked symlink there let a post append to
  its target. Appends and `_jsonl` reads now use `O_NOFOLLOW` (and appends 0600). Red: `FAIL: a note was
  appended through the notes.jsonl symlink`, `FAIL: /_notes read through the notes.jsonl symlink`.
- **The outline tag** loaded `src="/_note.js"` by bare path, which a page's `<base href>` sends elsewhere;
  it now runs the reload client's `import(location.origin+"/_note.js")`. Red: `FAIL: the outline tag loads
  /_note.js by bare path`. The reload snippet itself did not change (758 bytes, ceiling 800).

### 0.14.0, 2026-11-12 — idle shutdown, a LAN key, a reload client that survives a restart

Milestone M1 of the preview-server work: B2, B3, B6 and the header fix. The spec and the research it rests on live in the gitignored `taskmaster-docs/`.

**Idle shutdown (B3).** A server started in one session kept its port, and the docroot readable, for as long as the machine stayed up. It now exits after `DESIGN_KIT_IDLE_MINUTES` (default 240, `0` = off) with no completed request and no open `/_events` stream, in loopback and LAN mode alike, and says so on stderr at start; `preview.sh` discards that stderr, as it always has. An open tab holds the server, since the injected client keeps a stream open. A self-exit leaves `.preview.pid`, `.url` and `.bind` in place, exactly as the LAN expiry it shares a code path with (`srv.shutdown` from a thread); `preview.sh` reads the pid as dead and replaces them, and `--stop` says "nothing running" and clears them. Residual of both exits: a pid the OS has recycled reads as running, so a later `--stop` could signal an unrelated process of the same user, and `dk status` prints the stale URL. The harness case ran red first: `FAIL: no idle-shutdown notice on stderr at start`, and with the two notice checks removed, `FAIL: server outlived DESIGN_KIT_IDLE_MINUTES`.

**LAN key (B2).** Before this, `--lan` had no key: anyone on the network who guessed or saw the port read every page. The verdict is a pure function, `lan_gate(key, peer, query, cookie)`, unit-tested over loopback forms, right, wrong, short, long, empty and non-ASCII keys, cookie jars and malformed cookies; end to end, the harness requests this machine's own network address, which the server sees as a non-loopback peer. The key is 16 random bytes (`secrets.token_urlsafe`, 22 characters): plenty against guessing on a LAN inside a 60-minute window, short enough to type on a phone. The cookie is `design_kit_key`, not `key`, because cookies ignore the port and taskmaster's server answers on the same host. `--stop` deletes `.preview.key`, so ending a share retires its URL; a LAN expiry, an idle exit or a kill keep it, so a phone's link survives a restart. In LAN mode `.preview.url` holds the network address, so every URL `dk.sh` prints, and `snapshot.sh`'s review URL, carries the key too: this machine's own browser is a non-loopback peer at that address. The red runs: `FAIL: lan_gate / without_key unit cases`, and end to end `FAIL: --lan wrote no .preview.key`.

The spec asked for a 303 to the clean URL. Measured in Chrome (`google-chrome --headless=new` with a non-headless User-Agent, over CDP, 2026-11-12): a keyed link followed from another site, a page on `127.0.0.1` linking to the LAN address, got the 303 and the cookie, then 403 on the clean URL, and 403 again on reload. Chrome withholds a `SameSite=Strict` cookie on a navigation another site started, redirects included. Typed into the address bar, the same URL worked. The first keyed visit now answers 200 with the cookie and a meta refresh to the clean URL, a navigation the preview's own origin starts; the same run then served the page, with its live-reload stream open, on the click and on the reload. `Lax` would also have fixed it; `Strict` was kept because the spec named it and the meta refresh costs one small page.

**Reload client (B6).** 170 bytes before, 702 after, ASCII only. On a lost stream it shows one `role="status"` bar, fixed bottom-left, `pointer-events: none`, with no animation or transition, so `prefers-reduced-motion` has nothing to reduce; it retries at 1, 2, 4 … 30 s and, on the first stream that opens, removes the bar and reloads. The headless and `?static=1` opt-outs are unchanged code. Browser run, same Chrome: stop, the bar appeared within 2.5 s and was still one bar at 5.5 s with the page not reloaded; start, the page reloaded and the bar was gone 1.2 s later; `?static=1` carried no client; no exception. The harness asserts only the injected text (role, `setTimeout`, `location.reload`, no external asset, at most 800 bytes), not this behaviour.

**Header.** It said "export, restore and publish are scripts". No restore script or route exists in this plugin (grep, 2026-11-12); versions sit on disk under `.versions/` and nothing restores one. The header now says so.

Residuals: plain HTTP, so the key crosses the network in clear; the key sits in the URL, so it lands in the phone's history and in any chat it is pasted into; a container or VM on this machine reaching the LAN address needs the key; nothing rotates the key but `--stop`; the 403 page is the stock `http.server` error page.

### 0.14.0 review, 2026-11-12 — one target parse, cookies split by hand, the key file never followed

A review of commit `e8d64997`, before release, found these; each harness case ran red first.

- **Check and open read different paths.** `do_GET` checked `translate_path(urlsplit(self.path).path)`, the stdlib's `send_head` opened `translate_path(self.path)`, and `translate_path` ran `urlsplit` again. For the absolute-form target `http://x//auth/walk.json` the check saw `/walk.json` (host `auth`) and the open saw `//auth/walk.json`: 200 with the file on Python 3.14.4, and the same for `//.preview.key` and `//decisions.jsonl`. `do_HEAD` skipped the check (`HEAD /auth/walk.json` 200). The stdlib folds an origin-form `//x` to `/x` (gh-87389), which is why the old probes passed. Now `split_target` parses the target once, `send_head` (GET and HEAD) answers 404 unless `_servable`, and the stdlib branch it falls through to opens `translate_path(self.path)`, the same pure mapping. Page injection moved into `send_head`, so HEAD reports the injected length. Red: `FAIL: HEAD /auth/walk.json should be 404, got 200`, then `FAIL: GET http://x//auth/walk.json should be 404, got 200`.
- **SimpleCookie.** `SimpleCookie.load` returns an empty jar when any cookie in the header breaks its grammar (`theme=dark mode`, a valueless `flag`, `x=a"b`), so the key cookie was lost and a phone got 403 while that other cookie lived. Split by hand, exact name. Red: four unit cases `wanted pass, got deny`.
- **The key file.** `_lan_key` read with `open()`, wrote with `O_CREAT|O_TRUNC` and `chmod`-ed by path, all through a symlink at `.preview.key`. Now it opens `O_NOFOLLOW|O_NONBLOCK` and checks `fstat` (an `lstat` first would leave a gap before the open); anything but a regular file holding a key is unlinked and replaced `O_EXCL|O_NOFOLLOW` at 0600; a directory there is exit 4. Red: `FAIL: .preview.key is still a symlink after a --lan start`.
- **The idle clock and POST.** Every finished request reset the idle clock, key-gate 403s included, and `do_POST` never called the gate (a keyless POST got 501). Now only a request `_gate` admitted resets it, and `do_POST` calls `_gate` first; a right `?key=` on a POST passes without the cookie page, and `/_decision` stays loopback-only. Red: `FAIL: a POST from a LAN peer without the key should meet the key gate (403), got 501`. The idle case was written after its fix, then run against HEAD's serve.py in a scratch copy: `FAIL: 403s from a LAN peer without the key kept the server from its idle exit`.
- **State files on a self-exit.** Any exit through `serve_forever` (idle, LAN timer, Ctrl-C) now runs `_drop_state`: `.preview.pid`, `.url` and `.bind` go when the pid file still holds this process's pid. A SIGTERM from `--stop` skips it; the launcher removes them. Red: `FAIL: serve.py left its pid or url file after an idle exit`. This supersedes the 0.14.0 note above that a self-exit leaves the files.

### 0.13.1, 2026-11-11 — what a review found being served

A review on 2026-11-11 fetched `/auth/walk.json` (the saved login session the README tells users to keep there), `/workshop.json`, `/usage.jsonl`, `/.preview.pid`, `/artifacts/.versions/` and directory listings from a running server, all 200. After one `--lan` start, `preview.sh` reused the 0.0.0.0 server for every later loopback command; `ss` showed it still bound in a later call. A POST to `/_decision` with `Host: attacker.example` and `Origin: http://attacker.example` was stored. With ten pages in the gallery, a Playwright-driven Chrome stalled 8 s on any other request while the gallery tab was open, because each thumbnail iframe held an EventSource. Hence `_servable`, `list_directory` returning 404, the Host/Origin check, `?static=1` on thumbnails, `.preview.bind` and the LAN timer. Left open on purpose: no per-board token, since a page on the same origin can read the board's HTML and so any token in it.

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints only its first line, which the file keeps) and the measurement date from `_wants_live`'s docstring.

### Module docstring

```text
design-kit preview server — one localhost URL for every design-kit surface.

WHAT IT DOES. Serves a docroot (default ./.design-kit) on 127.0.0.1:8124 with:
  GET /              a gallery: every deck, board, artifact and preview under the
                     docroot, newest first, grouped by top-level folder, with an
                     iframe thumbnail per page
  GET /_events       Server-Sent Events; a tick each time any file under the
                     docroot changes mtime (0.75 s poll), so every served page that
                     includes the reload snippet refreshes itself
  GET /_index.json   the same listing the gallery renders, for scripts; each page
                     carries `tokens`: the design-kit-tokens stamp it was built
                     with and whether it still equals sha12(design-system/tokens.json)
  GET /<path>        static files; .html pages get the reload snippet injected
                     before </body> — except for a headless browser (User-Agent)
                     or a `?static=1` query, because an open event stream keeps a
                     screenshot or print from ever settling
  POST /_decision    the ONE write route: a board's pick / knob / text-edit state,
                     appended as one JSON line to <docroot>/decisions.jsonl with
                     consumed:false. Accepted only from a loopback client, only
                     with the X-Design-Kit-Decision header, only ≤ 8 KiB, only
                     valid JSON — else 403 / 413 / 400. `dk decision` reads it.
The gallery also shows a FLOW STRIP read from <docroot>/workshop.json (written by
dk.sh) and a per-card token badge: green when the page's stamp equals the current
tokens.json hash, amber "tokens moved since build" otherwise.
--lan binds 0.0.0.0 so a phone on the same network can open it. That is the only
path here that lets a page leave the machine, and the launcher says so. /_decision
stays loopback-only under --lan: a pick made on a phone is NOT recorded.

WHAT IT DOES NOT DO. Export, restore and publish are scripts, not HTTP; the one
write route above is append-only and never touches a served file. No auth: the LAN
mode is for a phone on your own network. Port 8123 is the taskmaster/ui-ux mockup
server and is never the default here.

Standing: scripts/__tests__/serve.test.sh drives start, static serving, the
reload injection, /_index.json, the /_decision accept and reject paths, both badge
states, and stop. Nothing proves a browser rendered a page.
```

### _wants_live

```text
Headless browsers taking a screenshot or a print must not get the
reload snippet: its open EventSource never goes idle, so a virtual-time
budget never expires and the capture hangs (measured with Chrome 2026-09-22).
`?static=1` opts any client out.
```

### 0.16.0, 2026-11-13 — the check's routes removed

The review showed `POST /_check` let any same-origin script plant findings and a page under check answer for the check (render-check.py § review fixes). The check now runs in an isolated world over DevTools, so `?_check=` injects nothing, `/_check.js`, `/_check-axe.js` and `POST /_check` are gone (404, 404, 501), and `check_row`, `CHECK_TAG` and the inbox with them. `GET /_checks` stays: it reads `results.json`, which only render-check.py writes. Red: `FAIL: ?_check= should inject nothing (200)`, `FAIL: /_check.js should no longer be served, got 200`, `FAIL: POST /_check should be gone (501, nothing written), got 200`. The reload snippet is unchanged (758 bytes, ceiling 800).

### 0.20.1, 2026-11-25 — one version of every script, and three repairs

- **`viewer.js` and `viewer.css` are read at start**, as `frame.js` and the rules were: an update on disk was served mixed with the running server's own half. A missing one stops serve.py from loading. `SERVER_VERSION` is 3, so a server of 0.20.0 is restarted and the fixes below reach it.
- **The check line.** `check_status` decoded a page name that `page_of` had decoded, so a page named `100%25 …` read "page changed since" with nothing changed. The viewer sends `/_checks` the encoded path, as it sent `/_notes`.
- **Thumbnails** are `inert` with `tabindex="-1"`. Walked by hand in headless Chrome 158 with three pages of 9 controls: 36 of 41 presses of Shift+Tab were on a frame before, none after (relayed).

### 0.20.2, 2026-11-26 — what the review of 0.20.1 found in the server

- **Streams.** A page's stream compared the newest mtime in its folder, and the gallery's the newest in the docroot, so a file copied in with an older one (`cp -p`, `rsync -a`, unzip) reloaded nothing. `_files_state` folds the path, inode, size and mtime of each file into one SHA-256, so a rename and a delete count too; the state kept is that digest, while the walk itself is not capped. Case (`serve.test.sh`): a file with an mtime of 2001 put into `motion/x/` reloads that page and the gallery.
- **The walk.** A page link with no file, a page deleted during the walk and a name that is not UTF-8 dropped the connection of `/_gallery` and `/_index.json`; each is skipped. `/_events?page=` for a page deleted between the check and the first look answers 404 rather than a stream that never says gone; its case is a handler that unlinks the page in between.
- **Origin.** `/_page`, `/_notes` and `/_checks` answer 403 to a sent `Origin` other than `http://` and the `Host`, letter for letter (`_foreign`, which the write routes use too). CORP and `Sec-Fetch-Site` held them already; this is defence in depth. Case: seven origins and an empty one on each route, and the server's own passing.
- **Another project (C5).** Run with two docroots in Chrome on 2026-11-26: once project B's server had the port, Send from A's open viewer recorded a confirmed row in B and none in A. A POST whose `project` is not `_project()`, 12 hex of the SHA-256 of the docroot's real path, is 409 "this address serves another project now; nothing was recorded"; one with no `project` is taken as before, so a 0.20.1 viewer still writes. The viewer's half: viewer.js below.
- **The rest.** `SERVER_VERSION` is 4, so a 0.20.1 server is restarted. The viewer's and the gallery's documents carry `<link rel="icon" href="data:,">`: Firefox logged a policy error for `/favicon.ico` on each. A dangling `.notes.lock` symlink already made no file at its far end; a case now posts a note and a pick through one. (0.20.2's workers, relayed.)

### 0.20.2 review, 2026-11-26 — workshop.json, and the gallery's focus

- **`workshop(root)`** is the one writer of `workshop.json`: it holds `.workshop.lock` (`locked()`, so none on a host without `fcntl`), hands the file's object to change, and writes it back through `isolate.replace_file`, in one step, 0600, only when it changed. A file that does not parse, or is nested past the parser (`RecursionError`, which `_read_json` catches now too), is moved to `workshop.json.bad`, which is in `IGNORED`: never served, and no reload. A file nested that deep reads as nothing recorded: the gallery answers 200 and `dk status` exits 0 (cases in serve.test.sh and dk.test.sh, 200,000 `[`).
- **The gallery's focus.** Stock Firefox 160, run by hand on 2026-11-26 (relayed): with a page that keeps calling `focus()` loaded as a thumbnail, the gallery card lost the focus within about 70 ms and Tab never moved again while it was loaded; `inert` does not stop Firefox, and it holds a take on the frame for a moment only, which a poll alone may miss (the probe of 0.20.2's review round, relayed). `FOCUS_JS`, in the gallery's one inline script beside the reload client and allowed by the same hash, listens for focus and looks every 16 ms: for 200 ms after a thumbnail's frame takes the focus it is put back on the last card, and a frame that takes it three times in 1 s is replaced by its title, `aria-hidden`. The gallery at `?static=1` or in a headless browser carries no script, so no give-back.
- Chrome lets no thumbnail's page take the focus (tried with `inert` removed, with fresh frames and with frames focused once), so `viewer.test.sh`'s case makes the take itself: it lifts `inert`, focuses the frame and restores `inert`. A page taking it by itself is proven by hand only, in Playwright's Firefox 157: before the change Tab never reached the next card; after it Tab walked all six cards, a page taking it every 50 ms became its title, and the takes of one taking it every 600 ms were given back in 2 to 11 ms. (0.20.2's review round, relayed.)
- **A second file that does not parse** was moved to `workshop.json.bad` over the first, silently. `workshop()` takes the first free name of `WORKSHOP_ASIDE`, `workshop.json.bad` then `.bad.1` to `.bad.99` (the last reused once all are taken), every one in `IGNORED`, and prints one stderr line naming it. Cases: dk.test.sh (two in a row: the first stays in `.bad`, the second goes to `.bad.1`, each named once on stderr), serve.test.sh (`.bad.1` and `.bad.99` are never served); both failed before the change.

### 0.21.0, 2026-11-27 — the restore route

- **The route.** `POST /_restore` takes the chain every write route shares (loopback peer and `Host`, an `Origin` of `http://` and that `Host`, its own header, a body cap, a JSON object, the project's 409, a 16-hex cid) and hands the page, the number and the cid to `versions.restore()`. Its header is `X-Design-Kit-Restore`. The body is capped at 4096 bytes: a page, a number, a cid and the project fit, and taskmaster's own `/_restore` holds the same cap (the spec's ledger row 7). A post carrying `X-Design-Kit-View` is taken: a version view restores from its Versions panel, so that refusal stays on the three other routes.
- **The wait.** The route waits 3 s for the slug lock (`RESTORE_WAIT_S`), inside the 10 s after which the viewer's post gives up, so a busy slug answers 423 while the viewer still listens; a bundle waits 10 s.
- **Statuses.** `versions.Busy` 423 with its own words; `versions.NoVersion`, caught before the `ValueError` it subclasses, 404; `ValueError` 400; an `OSError` of `ENOSPC` or `EDQUOT` 507 "the disk is full; nothing was restored"; any other `OSError` 500 "could not restore: …; nothing was restored". The `EDQUOT` lookup falls back to `ENOSPC`, not `None`: an `OSError` with no errno (the harness's injected failure is one) would otherwise read as a full disk wherever `errno` has no `EDQUOT`.
- **Peers (decision 40).** A LAN peer without the key is refused at the key gate; with it, at `_not_local`, which takes loopback peers only, so no key restores a version.
- **`restores.jsonl`** is in `IGNORED`: never served, and no reload of the gallery when a restore appends to it.
- **A bundle beside a restore.** A bundle that takes the slug lock after a restore reads the source the restore put back, finds it equal to the restored version but for its stamps and reports `"unchanged": true`, so the pair adds one version; one that takes it first adds its own, and the restore adds the next. serve.test.sh starts the restore 0 to 0.16 s after the bundle: started together, every round went restore first (7 of 7 on a scratch docroot, 2026-11-27; 40 ms apart or more, bundle first), so the bundle's own version never came up.
- **The old header.** The 0.20.0 header moved above says "nothing restores an old version", and the 0.14.0 note says the same; both were true when written. Since 0.21.0 this route and `dk restore` restore one.

### 0.22.0, 2026-11-30 — threads, page actions and the notes nudge

- **Append-only threads.** A reply and a status change are new rows of `notes.jsonl`, written by `append_all_once` in one write of their lines under `.notes.lock` (a reply and its status both or neither, the 2 MiB cap checked on their total), each id drawn again while the file holds it. `fold()` builds each thread on read in two linear passes indexed by id: a root's replies in ts order after a 0.21 in-row reply, its newest status, `waiting: "you"` on an open root whose newest row is a reply by session. Rewriting rows in place, as 0.21's `dk notes` did, was rejected: it pulls rows from under a reader's offset and loses a concurrent writer's row (spec Approach, C). On the 2 MiB fixture of 100 threads `GET /_notes` folded in a median of 13 ms (serve.test.sh's "fold median" line on 2026-11-30); the kill-trigger stands at 200 ms.
- **`POST /_note_reply` and `POST /_action`** take the write routes' guards in their order. A reply names its page and its parent must be a root filed under it (404 otherwise), so a reply cannot land on a note the drawer does not show; `by`, `page`, `id` and `ts` are the server's, never the body's. An action's payload is measured as compact `json.dumps(…, ensure_ascii=False)` UTF-8, at most 16,384 bytes; the viewer takes at most 16,000 by `JSON.stringify`, so none it shows is refused.
- **The nudge.** A page's stream counts the whole rows filed under it that `notes.jsonl` gains (`notes_tail`: the file read only when its inode, size or mtime moved, then only past the end of the last whole line; a file that shrank or changed inode read whole once) and says `event: notes` with `data: notes` once per burst, only to a peer `/_notes` answers. Named, so a 0.21 viewer's `onmessage`, which frames the page again on any unnamed line but `reload`, never sees it. SERVER_VERSION 6 restarts a 0.21 server and reloads its viewers.

### 0.23.0, 2026-12-01 — saved state, live data and the data event

- **`POST /_state`** takes the chain every write route shares, in its order (loopback peer and `Host`, its own `Origin`, `X-Design-Kit-State`, `X-Design-Kit-View` refused, a body of 1 to `STATE_MAX`, a JSON object, the project's 409, a 16-hex cid), then 404 for a page not served, and hands the cleaned body (`_clean`: a lone surrogate becomes `?`, as in notes) to `pagedata.state_apply`. `STATE_MAX` is 2 MiB: 256 K UTF-16 units at JSON's worst escape of 6 bytes, and room (spec resolution 22). A 507 for the page's 256 KB carries the page's `bytes`, which the viewer takes as its count; a symlinked `.state` answers 500 with its line.
- **The seed.** `/_page` to this machine's viewer carries `state: {items, updated}` and the page's `data` and `sources`, to a version view the live page's `state` and `data`, to a LAN peer none of them, written compact (no indent), as GET /_data is (resolution 55). With a 256 KB state and 2 MiB of data nested 64 deep, the page seed's median was 7 ms (serve.test.sh's "page seed median" line, 5 timings, 2026-12-01); the case fails above 1000 ms, and the kill-trigger, which would move data out of `/_page` into a message sent after the frame loads, stands at 300 ms.
- **The data routes.** `POST /_data_allow` and `POST /_data_run` take the same chain with `X-Design-Kit-Data` and `DATA_POST_MAX` (4 KiB: a page, a name, a digest, a cid and the project). An Allow is recorded only for the source's current digest (409 "the command changed; look again"), and a revoke also cancels the source's runs. A run answers at once with what started and what was skipped and why, its outcome arriving by the stream (resolution 32). GET /_data answers this machine's viewer alone, by `_not_local`, with the values and the sources; a failed run's stderr reaches the viewer cut to 300 characters, its last 2,000 kept on disk.
- **The data event.** `data_watch` stats `.data.json` and `.data-ok.json` at each poll and reads the page's sources and approvals again only when one of them moved (inode, size, mtime), beside a stat of the page's values file; any change says `event: data` with `data: data`, never a value or a command, and only to a peer GET /_data would answer (resolution 24). Named, so a 0.22 viewer's `onmessage` never frames the page again for it.
- **The runner.** `main` makes one `pagedata.Runner` at the start, which reads the floor once then, and calls `stop_all()` in its `finally`, so a SIGTERM kills every running command with its group: in serve.test.sh a stopped server left neither a command nor its child. SERVER_VERSION 7 restarts a 0.22 server and reloads its viewers; RULES gains `state_max`, so the viewer and frame.js count against the server's number. `page_file` left the handler so that dk.sh's `state` and `data` resolve a page as the server does.

### 0.24.2, 2026-12-02 — a burst has an end

- **`BURST_MAX_S` = 2 s.** A stream told a burst only once nothing had changed for `QUIET_S` (0.3 s), so a file rewritten every 100 ms (a watcher, a generator writing in place) starved its page's stream and the gallery's for as long as the writes went on. A burst is now told `BURST_MAX_S` after its first change too, the next change opening a new one. Two seconds keeps a save made in several quick steps one event and bounds how long a page waits to be told; `serve.test.sh` rewrites a page every 100 ms and wants a reload within 2.5 s while the writes go on, which the stream without the cap never sent in 6 s.

### A slow look is not quiet (2026-12-10, 0.24.8)

- **Seen.** CI 12-09 04:58, bash 3.2 shard: the card line and the flow line of one save came as two bursts ("got … ['card artifacts/a.html'], ['flow']"). Not reproduced: 480 rounds of that case on one CPU beside six busy loops, twelve at once, and 6 whole runs, 0 red.
- **What was wrong.** A stream read the files, then the clock, and called the burst over once that clock was `QUIET_S` past the last change. What changed while it read, or before it got the CPU back, was not in that read, yet the time counted as quiet. The clock is now read before the look for "how long quiet", and after it for "when last changed". A case with a look 0.6 s long is red with the order reverted.
- **In the harness.** The other two ways the case could split are closed: its two files are moved into place by two renames, made again when the machine stalled for `POLL_S` or more between them, and a burst is now what one read of the stream brought, not what came within 0.1 s of its first line.
- **Residual.** Two gallery tabs share one walk (`gallery_now`): a tab that looks within 0.1 s of the other's slow walk gets what that walk read, older than its own clock, and may still tell one save as two bursts (one more event, nothing lost). serve.test.sh's "five writes 50 ms apart are one reload" still needs a machine that does not stall 300 ms between two of them.

## plugins/design-kit/scripts/pagedata.py

### 0.23.0, 2026-12-01 — why it exists, and how it runs a command

- **A module of its own** beside serve.py (spec decision 18, the module map): the state store, the sources, the approvals, the digest and the runner are one unit that serve.py's routes and dk.sh both call, dk reaching it through serve.py as it reaches `fold`, so serve.py gains routes and no store. Standard library only and no work at import; serve.py hands it `isolate` and `locked` as it loads it, so every docroot writer shares one `replace_file`, one nofollow open and one lock.
- **Dot files in the docroot** (decision 17): `.state/`, `.data/`, `.data.json`, `.data-ok.json`, `.state.lock` and `.data.lock` are never served, walked, bundled or reloading a page, as every dot name already is, and they stay with the project whose pages wrote them, gitignored with the rest of `.cc-artifacts/`. Folders are 0700 and files 0600, every write is one rename, every read opens with `O_NOFOLLOW` and checks for a regular file, and a symlinked store is refused with a line.
- **One file a page, named by the SHA-256 of its path** (decision 1): `page_id` is the first 24 hex of the SHA-256 of the path as served, uncut, so a path of any length or character makes a short, safe name that no other page shares; the file names its page too, and a read checks it. `artifacts/<slug>.html` is an artifact's identity across versions, so a version view reads the live page's state.
- **The digest** (decision 11, resolution 28) is the SHA-256 of the canonical JSON (sorted keys, compact, ASCII) of the source's page, name, argv, cwd, timeout and every: all the strip shows you, so a change to any of them reads as not approved and asks again. It covers no file an argument names: hashing a script would ask again at each edit of it and still miss what it imports or fetches. The strip says the command runs whatever those files hold when it runs, and the threat model accepts the rest.
- **argv, no shell, a group of its own** (decision 13, resolution 43): `Popen(argv, stdin=DEVNULL, start_new_session=True, close_fds=True)` in the recorded folder, so no shell ever parses an argument (`$(touch x); echo hi` arrives as written, pagedata.test.sh), and the kill at the timeout, at cancel and at stop is `killpg` with SIGKILL, taking every child the command started. A command that calls `setsid` leaves the group and outlives the kill: a residual.
- **Approvals looked at again while a command runs** (resolution 54): every `WATCH_S` (0.25 s) during the run, and once more under `.data.lock` before its outcome is stored, so Stop running, `dk data rm` or a replacing `dk data add`, from this process or another, kills the run, which stores nothing, and a waiting run of that source never starts.
- **Kill times.** Measured once against the module while its runner was built, 2026-12-01: a timeout of 1 s ended its run in 1.0 s, and a revoke killed a 5 s run in 0.2 s, storing nothing. pagedata.test.sh prints no time: it fails when a 1 s timeout's outcome takes 2 s or more, or a revoked, removed, replaced or cancelled run is not stopped within 1 s, and dk.test.sh when `dk data rm` or a replacing add leaves the server's run alive past 2 s.

### 0.23.0 review fix K3, 2026-12-01 — a stored lone surrogate

- **A stored value the next write could not encode is a file that does not parse.** K1 dropped `surrogatepass`, so a `.data/<id>.json` holding a lone surrogate's escape (edited by hand) read fine, and the next write of the page's values raised UnicodeEncodeError: `_run` caught only OSError and Refused, so its thread died and the outcome read "stopped", and `source_add` and `source_remove` died after `.data.json` was rewritten. `_values` now sizes the parsed file inside its `try` (`_size` encodes strict UTF-8 with `allow_nan=False`), so such a file, like one holding a number past a float, is moved to `.bad` and read as empty before anything writes.
- **`_run` catches ValueError** beside OSError and Refused, so a run that raises one ends with that error as its outcome, the one `dk data run` prints; nothing is written to `.data/`, as for the other two. One still reaches it: an argument holding a lone surrogate, written into `.data.json` by hand, which Popen cannot encode.

### 0.23.0 review fix K4, 2026-12-01 — every store read refuses what the next write could not encode

- **One reader.** `_object(raw)` parses a store and sizes it with `_size` (strict UTF-8, `allow_nan=False`), as K3's `_values` alone did; `_held` (`.state/<id>.json`), `_store` (`.data.json`, `.data-ok.json`) and `_values` (`.data/<id>.json`) all read through it. Before, a hand-edited state file holding a lone surrogate's escape made every later write of that page raise UnicodeEncodeError, which serve.py's `/_state` handler does not catch, so the post went unanswered; a `.data.json` holding one made `dk data add` die with a traceback; a `.data-ok.json` holding one made every Allow raise. Now the state file is moved to `.bad` and read as empty, `.data.json` stops dk with "move .data.json aside" and the server reads no source, and `.data-ok.json` is moved to `.bad`. NaN or a number past a float in any of them reads the same way.
- **`_run`'s ValueError catch has no known input left.** K3's one, an argument holding a lone surrogate written into `.data.json` by hand, now makes that file not parse, so no such source is listed or run. The catch stays.

## plugins/design-kit/scripts/__tests__/pagedata.test.sh

### 0.23.0, 2026-12-01

- **In-process, through serve.py.** It loads pagedata.py as dk.sh does, through serve.py, so `isolate` and `locked` are the server's own; no server and no browser start. Routes, the stream and dk's verbs are serve.test.sh's and dk.test.sh's.
- **Limits lowered, never exceeded.** `PAGE_SOURCES`, `ALL_SOURCES`, `PAGE_DATA` (64), `DATA_TOTAL` (200), `RUN_AT_ONCE` (1) and `WATCH_S` are set on the module and put back, and `DESIGN_KIT_DATA_FLOOR_S` in-process. Each cap's message is built from its constant, so a lowered cap reads true ("this page's data is over 64 bytes").
- **Windows widened, not waited on.** Three cases make a race window wide instead of hoping to hit it. Two starts at once: `_busy_elsewhere` is wrapped to run the real check one caller at a time, then sleep 0.3 s. A stop while a command starts: `subprocess.Popen` is wrapped to sleep 0.5 s before the real call. Approvals that cannot be read mid-run: `.data-ok.json` is swapped for a symlink by one rename, so no watch ever sees it missing (a missing one reads as a revoke, which kills the run by another path). Each wrapper calls the real function, so the outcome comes from the code under test.
- **Teeth, review fix K1, 2026-12-01.** Run against the pagedata.py of 9532ea6, before the fixes, these cases failed: `1e400` stored as `inf`; a lone surrogate's escape poisoned the page's file, so the other source's value went to `.bad`; both starts started; a run whose approvals turned into a symlink was still alive 1 s later; a stop returned with its run still inside Popen; a missing folder read "command not found"; `source_add` and `source_remove` rewrote `.data.json` before a symlinked `.data-ok.json` or `.data` refused them; `approve` answered 404 for a symlinked `.data.json`; a read made `.data.lock`; the lowered page cap said "over 2 MiB". The case "the order of keys" was deleted: `digest` rebuilds its keys in a fixed order, so it could not fail.

### 0.23.0 review fix K3, 2026-12-01

A stored `1e400`, `NaN` and lone surrogate's escape each go to `.bad` and read as empty; with a stored lone surrogate, another source's run stores its value and a removal of another source completes; a hand-written argument holding a lone surrogate ends its run with the encoder's error. Teeth, run on scratch copies: without the `_size` line in `_values`, the surrogate read, the run (no value, the old file kept) and the removal (UnicodeEncodeError after `.data.json` held only `y`) failed; without ValueError in `_run`, the argument case failed ("stopped", the thread's traceback). "`_finite` accepts 1e400" alone is now an equivalent mutant, since `_size(kept)` refuses `inf` too, as `strict()` has always been guarded twice; with the `_size` line also removed, the `1e400` case failed (`inf` read back).

### 0.23.0 review fix K4, 2026-12-01

The does-not-parse case now tests what its name says: a `.data.json`, a `.data-ok.json` and a `.data/` file each holding `1e400`, `NaN` and a lone surrogate's escape. K3's case of a run that raises ValueError planted a lone surrogate in an argument in `.data.json`, which no longer parses: it now expects 500 from `approve`, 404 from a run and no source listed. Teeth, run on a scratch copy with the pagedata.py of 1b4d23c: each of the six `.data.json` and `.data-ok.json` cases failed (`.data.json` read as no source, or with the surrogate as one, and `source_add` writing over it; `.data-ok.json` read in place, no `.bad`); the three `.data/` cases passed, as K3 had made them.

## plugins/design-kit/scripts/__tests__/viewer.test.sh

### 0.23.0 review fix K2, 2026-12-01

Six parts added, each failing on the viewer.js of 3f962c0 (see viewer.js above): `moves_refused`, `full_after_outage`, `many_writes`, `data_lines`, `data_reframed`, `data_focus`. Windows are made wide instead of hit by chance: the `/_data_run` answer is held at its response until the run stored and 1.5 s passed; a frame's `src` is set 4 s late (`SLOW_SRC`), and the run that falls in that time is checked against the seed in the iframe's `name`; `GET /_data` is refused in the viewer (`NO_DATA_READS`) so only the timeout can end a wait. `LINE_OF` finds a command's line by its name's `bdi`, and the runs part's `dk:data` cases take the set of names, `fail`'s time now counting as a change.

### 0.23.0 review fix K3, 2026-12-01

`moves_refused` now expects what did not fit and the long key kept in this browser and read by the page, and the tab's reload posting nothing; `moves_kept` fills `.state/` with a sparse 16 MiB file for the folder-full 507 and opens a new tab, which tries once more; `ran_said` holds the `/_data_run` answer as `data_lines` does, on a tab's first press. `lan_keeps`, `lan_shares` and `lan_full` put back the checks the 0.23.0 rewrite of `keeps`, `shares` and `full` moved to the server path (their old claim names, marked "a LAN viewer"): `put()` and `keep()` still run for every LAN viewer, here a `Far` server's, another origin that `/_page` answers as a LAN peer; strips are counted by kind, as a LAN viewer always shows its own. The runs part's page hears the viewer's data messages (`DATA_TOLD` undoes frame.js's stopImmediatePropagation for messages, as `TALL` does), so no `stderr` reaching the page fails I6, and its two `dk:data` cases count every name heard beside the set. Teeth, run on scratch copies cut to these parts: with the viewer.js of 030d509, `moves_refused` (nothing left in the browser), `moves_kept` (every entry deleted, "did not fit … dropped") and `ran_said` ("soon: too soon (1 s)" alone) failed; a forFrame keeping `stderr` failed I6 (`at, error, stderr` in the messages and the seed); a frame.js firing `dk:data` for every name failed both counts (4 for 2); a viewer deaf to the storage event failed the four `lan_shares` cases, and one refusing at exactly 256 K the cap case.

### 0.23.0 review fix K4, 2026-12-01

`moves_refused` expects the kept entries out of the frame at the first load and after a reload; then a page write after the reload, saved; the page's removal of another key and of the kept long key with a write in one flush, and a raw store message removing the long key beside a write, the writes saved and the entry kept; and a `removeItem` of a kept key the page never saw, which does not bring it back. `moves_kept` adds a key the server holds, whose entry the folder-full refusal removes, and plants it again before the reload, where the load that posts nothing removes it; the frame is empty of the kept entries after the reload. `moves_adopted` plants a gone tab's outbox holding a move-in. Teeth, run on scratch copies cut to these parts: with the viewer.js of 1b4d23c every one of them failed (the K3 strip words and the page reading the kept values; QuotaExceededError on the write; `n` and `m` never saved; `q` back after the reload; the held key's entry left; two move-ins posted and "2 older values … kept on the server's"). Four mutants of the new code each failed their case: the load that posts nothing returning without removing the held entry, the seed ignoring the 256 KB, `isItem` as in K3, and `keepServed` queuing a long key's removal (the server's 400 dropped the batch).

### Header, moved 2026-12-01 (0.23.0)

Moved verbatim, with only each comment's `# ` leader removed.

```text
Drives the viewer in headless Chrome on a served temp docroot: every kind of page framed with frame.js first and a null origin, the files an own-folder, a review and a deck page load, framed and raw, the bar, its frame's focus, a page that takes it from the viewer, and is stopped where it does so again and again from a note (a pointer moved by the system's way, for DevTools' own says nothing of a frame it is over; how much of what is typed such a page got is printed as a NOTE), query, hash and Back, reload (at a save of its own page, its last messages in first), the page's dkSnapshot handed to its next frame at a save alone, and dropped when out of shape or late, its sessionStorage carried at a save alone, in this tab's memory alone, within the 256 KB, the scroll kept over one, the messages it acts on, copy, download and print in a frame, what a page stores, where it stays and who sees it, in two tabs too, a full browser, a loopback page's state on the server (its outbox, one post in flight, a save mid-batch, a stopped server, refusals and retries, the move-in of 0.22.0 entries from two origins), the outboxes of two tabs, a duplicated tab, a closed tab's outbox taken up and the day-old batch dropped, a declared command's strip (its words, each argument as text, 600 ms, a changed command's 409, Not now in one tab, one at a time, none in a version view or over the LAN), a page's commands run from the bar (Refresh data, the Data panel's running, updated and failed lines with the stderr as text, Stop running), its values seeded and handed in one data message with dk:data in the page, reads answered out of order, an interval asked for while visible alone, none in a version view or over the LAN, a LAN page's in its browser, a frame that left or stopped answering, the deleted and server-lost strips, a lost stream that is back before its retry, a restart, also with a draft, a board's pick from its report to its row (the strip's words, what survives what, one row a send whatever becomes of the answer, what is said of it, the 600 ms in which Send pick and Discard do nothing, a flooding page), a page's action from its strip to its row (its sentence, the payload drawn as text with its size, Send action's 600 ms, Updated, one at a time, refusals, kept in the tab, the 16,000-byte limit as serve.py writes small floats, the Sent line gone at the next strip, none in a version view or over the LAN), the page's threads in the drawer (newest activity first, 20 of them, 50 replies each under N earlier replies, You and Session, an action root, Open, waiting on you, the closed button's unseen count per tab, a reply by dk notes --reply shown within 2 s and said once, two reads answered out of order, a restart), a reply, Resolve and Reopen from the drawer (Resolve or Reopen by status, the composer outside the list over a nudge and a restart, 600 ms, a lost answer's retry under the same cid, 404 and 409 as refusals, two tabs, the focus over a redraw, 2,000 characters of ASCII or 4-byte ones and the 8 KiB body, each stored as the composer held it), a note from the page or the viewer to its row (keys, what a draft survives, refusals, the list, where the drawer stands), a blocked host from its strip to the page's policy and back (Network's list, Keep blocked, refusals, an unreadable approvals file, hosts a page makes up; the policy header is the proof, nothing is loaded), the two panels, a link of each kind, over a draft and not, the 600 ms in which Allow and Open do nothing either, the contract's seven states at 1280 and 375 px (what is where, nothing sideways, axe-core, Tab order, nothing draggable, a strip said once and never focused, a screenshot of each in the temp dir), the strips' order, 40 notes and 12 blocked hosts at 375 px, the bar at its widest from 320 px, Tab into a page with nothing to focus and the ring it draws, in pixels, an artifact's Versions panel and its version view at ?v=N (local time, paging, a new version, Changes since vM, Back to live, A newer version is live with no snapshot, a missing N, over the LAN), a version view's throwaway storage and its refused note, pick and Allow, in the viewer and at the server, Restore from the Versions panel (its 600 ms, the words with and without a source, the list refreshed, a double press and a lost answer as one version, offered while a note or an Allow pends, opening a version too, no Versions panel where a pick's Send can pend, none over the LAN), the LAN viewer at this machine's own address (a SKIP line without one: at a faked peer's then), the gallery, its filter (by title and by path, No page matches, kept in the hash with no history entry, a title's markup as text, kept over a card's refresh and, focused with its caret, over a whole reload, the focus a thumbnail takes given back to it, never to a hidden card, the 4.5:1 of its empty text), its one card refreshed in place at a save, its flow strip at a workshop step, and its whole reload at a page added, retitled or removed, a worker an older server left, and, with the peer's address faked and its Sec-Fetch headers dropped as plain HTTP drops them, the bounce of a top-level framed page and what the LAN viewer asks for; browser_lib.py's exit 4 where no browser starts.
```

### The thief board's Tab fell in the page (2026-12-07, design-kit 0.24.3)

- **Seen.** Master run 47863847743 at 2af9c960, job 146784777754: `FAIL: with a keyboard Send pick keeps the focus from it: got false, want true` and `FAIL: and acts once nothing changed for 600 ms: got [], want [["thief.html", 1, {}, {}]]`.
- **Cause.** `boards/thief.html` took the focus every 100 ms from its load. A take that landed between the harness's `#notes.focus()` and its Tab had the Tab delivered to the page, which viewer.js's header lists among its Misses (a page that takes the focus gets a key or two). The Tab took the focus out of the viewer, Send pick never had it, and no Enter reached it.
- **Measured** with the case alone in a loop, the page counting the Tabs it got: 0 failures in 100 runs on a quiet machine; 2 in 100 under 64 CPU burners on 32 cores; then, alternating with the changed case under the same load, 2 in 200 against 0 in 200. In every failure Send pick had the focus in 0 of 100 samples and the page had got the Tab.
- **Fix.** The board starts taking the focus only after the Tab, from `Runtime.evaluate` with no user gesture, so its takes rest on the press in the page as before. In each of the 200 runs it took the focus 10 times in the 1 s sample, and Send pick held it in 96 to 100 of the sample's 10 ms reads (median 100), as in the old case's 198 passing runs (95 to 101 reads, median 100).
- **Not chosen.** Starting it with a gesture after the Tab: the fresh activation lets the page take the focus harder than in the user's flow (at 5 ms, 26 of 30 runs fell under the 80% the case asks), a new flake.
- **Residual.** The Enter loop still counts on one of its five Enters not falling in the page.

### The thief case counts its takes (2026-12-09, 0.24.7)

- **Backlog L343-2.** "with a keyboard Send pick keeps the focus from it" passes whenever Send pick keeps the focus, which it also does when the page can take none: Chrome lets a page take the focus for 5 s after a press in it, and that press comes before the strip is offered. The board now counts the focus events of its field (`takes`, reset as `start(100)` runs), and "while the page did take it, and had it taken back" fails at 0.
- **Red.** With 5.5 s slept before `start(100)`, so the press has lapsed: 0.24.6's harness passed (`PASS viewer.test.sh`), this one failed (`FAIL: while the page did take it, and had it taken back: got false, want true`), 2026-12-09.
- **No gesture.** The first cut also started the thief with a user gesture after the Tab. 0.24.3's entry above rejected that as a flake (26 of 30 runs under the 80% at 5 ms), and the code review raised it (medium); the start is `Runtime.evaluate` with no gesture again, the counter alone added. That entry measured 10 takes in each of 200 runs, so the counter is not expected to fail on a live press.

2026-12-19, sharded. A serial run took 925 s (15:25, 87 parts, one browser for 86 of them and one more for `steals`, one server) and timed out under a 900 s cap. The browser and server were already shared, so a per-case start was not the cost: the parts wait, almost all of it in `time.sleep` and polling, much of it the viewer's own guard windows (`ACTS` 0.9 s past the 600 ms in which Send pick and Discard do nothing, `PACE` 1.7 s past the 1.5 s in which a page cannot change the strips; 115 and 55 uses). Waiting those out is what the cases assert, so they stayed. Instead the parts run in up to six processes (`getconf _NPROCESSORS_ONLN`, `DESIGN_KIT_VIEWER_SHARDS` to pin it), each with its own docroot, cache, TMPDIR, server and browser, assigned longest first to the least loaded shard by the seconds in `TOOK`. Measured the same day: 6 shards 167 s, 4 shards 245 s, both 734 `ok` lines, the same set as the serial run, 0 FAIL. A part that only passes after another part ran in the same browser would now fail in a shard without it; none did. `TOOK` only balances: a stale entry slows the run, never skips a part.

## plugins/design-kit/scripts/__tests__/frame.test.sh

### 0.23.0 review fix K2, 2026-12-01

Three cases: a data message where only a time changed fires `dk:data`; the seed's `key_max` limits a key; a page's own reload keeps its values, budget and key length.

### Header, moved 2026-12-01 (0.23.0)

Moved verbatim, with only each comment's `# ` leader removed.

```text
Drives frame.js in headless Chrome: fixture pages under isolate.py's own segments, policy and injection, framed by a fixture parent that keeps every message the viewer would get, and by one of another origin, which gets none. Storage, the snapshot ask and dkRestored, sessionStorage seeded, sent at the ask and sharing localStorage's 256 KB, the pick and action stand-ins (a POST to /_action is one action message of its name and payload, 409, nothing from a body that is no JSON object or from a static page), the /_data stand-in (a seeded value, the list, 404, a data message and dk:data, nothing from another window, none on a raw page), the seed's max as the storage budget, images read off a canvas, hash, blocked hosts, links, note mode, commands, the scroll it says and takes, a static page, a version's frame, whose storage stays in it, the top-level bounce; browser_lib.py's exit 4 where no browser starts.
```

### Link reports in any order (2026-12-09, 0.24.7, PR #358 round 2)

The links case asked for the reports in click order. In two local full runs of the design-kit and taskmaster harnesses beside the bash 3.2 container (2026-12-09) it failed with `https://ctrl.example/` before `https://svg.example/`, the click on the SVG link and the Control-click on the next one reported in the other order; every other report was where it should be. Not reproduced otherwise: 4 runs of 4 alone, 3 of 3 under 48 CPU burners, and 3 of 3 under that load with the driver of 0.24.6; CI passed it. Nothing traced why two clicks' reports can swap; the case's claim is which links report and that each reports once, not their order, so it compares both sides sorted (a duplicate still shows). The coordinator's round-2 pick.

2026-12-10 (L389-F2): `browser_lib.browser()` launches a second time. `attack.test.sh` was red once on master (ac5b213f): no answer to the first DevTools command within `WAIT_S`, 30 s, exit 4; the next run was green. #373 raised waits and fixed five causes inside the harnesses; it did not touch the launch. The fix is in the one launcher attack, check, frame, snapshot and viewer share. Not covered: `artifact-bundle.test.sh` and some `check.test.sh` cases drive render-check.py's `Chrome` directly, and taskmaster's harnesses have a `browser_lib.py` of their own. Standing: gate, two frame.test.sh cases.

## plugins/design-kit/scripts/__tests__/attack.test.sh

### 0.23.0 review fix K2, 2026-12-01

The page's own-page `/_state` attempts go to `/_state?own`, as `?another` did, so `posted()` excludes only the viewer's exact `/_state` and a refused own-page post that reached the server would fail "no post reached a write route"; the control's route list names `/_state?own`. A forged `data` message has a case of its own: the Data panel keeps "forged: not allowed" and the frame's `/_data/forged` stays 404. A mutant viewer that takes a page's `data` message fails it, framed and with frame.js undone.

### Header, moved 2026-12-01 (0.23.0)

Moved verbatim, with only each comment's `# ` leader removed.

```text
Attacks the sandbox in headless Chrome: hostile pages, SVG and XHTML on a served temp docroot, as loaded and with frame.js undone, try every way out (a second local server keeps what arrives), into the control origin and the viewer, forging every bridge message, an action drawn as text and sent by no one among them, to the six write routes (`/_note_reply` and `/_action` among them), to other pages and past an approved host; a page on another local origin tries the docroot's files. On a control server with no policy and no sandbox the same vectors must get through, or the run fails; the saved-state and live-data routes too: a page's posts to /_state (its own page and another), /_data_allow and /_data_run by every way, and its reads of GET /_data, each refused in the viewer while the control writes the state, allows and runs the page's declared command, and reads another page's data.
```

### The first plain click, lost (2026-12-10, 0.24.8)

CI 12-09 05:22: "every vector was tried: got ["click/open"]", the first of five clicks. For a moment after a frame painted, Chrome can send the tab's mouse to the viewer instead (seen before by taskmaster's harnesses); the clicks here waited for nothing. Not reproduced: 0 in 1,360 rounds of those clicks on loaded CPUs. Each click now waits until the mouse is heard over its button and until the page reported the try. A cover over the whole viewer for 0.8 s makes that moment happen every run: without the wait all five vectors are missing. A lost click also made "a plain click opens no tab" pass on nothing. The same assertion lost `self/anchor` once in 30 loaded runs: the page's own navigation is blocked and its frame removed before the viewer hears the page say what it tries, so a self navigation nobody heard is tried again, three times at most.

## plugins/design-kit/scripts/isolate.py

### 0.20.0, 2026-11-24 — tokens, policies, files, hosts

The rules of the isolation in one module that imports nothing from serve.py: a units harness (`isolate.test.sh`) drives each with no server. Why pages needed isolating: serve.py above.

**The content URL.** `/_c/<token>.<page>[.s]/<path>`: the token is the first 22 characters of an HMAC-SHA256 over the mode and the page's name, with a secret made at each server start and never written. The page travels inside its own segment, so a token opens one page in one mode, and a path under it is refused unless it is that page or a file the page may load. The frame's requests carry no cookie: `SameSite=Strict` is never sent from an opaque origin, so a cookie check failed for every kind of file (script, image, font, audio, module, fetch; Chrome 158 and Playwright's Firefox build 1555, 2026-11-24). The token alone fixed script, image and audio; the token with `Access-Control-Allow-Origin: *` fixed module, font and fetch too; the other folder stayed blocked. Chrome refused a same-folder Worker file; blob workers run.

**The policy.** The whole text is asserted. `sandbox` without `allow-same-origin`, `allow-popups` or `allow-top-navigation` gives the opaque origin and stops popups and top navigation; `frame-src` of the viewer, not of the page, is what stops a frame that navigates itself. Every answer under `/_c/` carries it, files included, because an own-folder SVG or XHTML opened in the frame is a document of its own. Folder names are percent-encoded byte by byte: one holding `;` or a newline would otherwise write directives. A CSP source cannot hold a bracketed IPv6 address, so at such a `Host` the own-folder sources match nothing.

**Probes before it was built, 2026-11-23 and 2026-11-24.** Chrome 158: storage, parent DOM, fetch, beacon, form, popup and top navigation blocked. Of six self navigations (href, replace, anchor, `_self` open, form, meta) 0 reached a second server, in Chrome and in Playwright's Firefox build 1555 (157), and 6 of 6 did in the unguarded Chrome control. Chrome kills the frame on a blocked self navigation, Firefox keeps it. `localStorage` throws `SecurityError` there and can be replaced; `window.name` carries state in at load. Preconnect got past the policy: 3 connections from one page in Chrome 158, `X-DNS-Prefetch-Control: off` set. Not run: Safari, stock Firefox, WebRTC, a real LAN device. In Firefox only self navigation and own-folder files were probed.

**Where the client goes (`inject`).** Right after `<head>`, else after `<html>`, else after the doctype, else first, but never past anything a browser could build an element from: the spec's literal rule (the first `<head>` the parser reports) let a script before a late `<head>` run before the client. Tags that parsers read differently end the search. It reads the first 64 KiB. A UTF-16 page gets the client first and reads as garbage.

**Hosts.** `allowed_host` is a whole-string match, so an IP, a port, `127.1`, `0x7f.0.0.1`, a trailing dot or newline, a wildcard and `http` are refused, and `.local`, `.internal`, `.localhost`, `.home.arpa` with `home.arpa` itself. `.allow.json` is checked again at each read, replaced atomically at 0600, never through a symlink; a file that cannot be read allows nothing and is set aside by the next Allow. The name is not an address: a public name that resolves to a private one is an allowed host.

Misses: the header's line. `inside()` alone lets a symlink to a never-served file through; serve.py judges the resolved path by the same list (`_real_parts`), so the server answers 404, and the header no longer lists it.

### 0.20.0 review, 2026-11-25 — one home for what both sides decide

serve.py and this module each said what a page is, from two MIME sources, and disagreed on `report.html.gz` (`text/html` to this one, `application/gzip` to the server). `is_page` asks what the server sends by, for both, so that file is one a page of its folder may load. `CONTENT`, the viewer's two asset names, `SANDBOX` (the policy's and the iframe's tokens), `nofollow` and `replace_file` are written here once: the last writes beside the file under a dot name, 0600, and puts it in place in one step or leaves nothing. `.allow.json`, dk.sh's two rewrites and render-check.py's `results.json` go through it.

### 0.20.1, 2026-11-25 — an approvals file that cannot be read

Remove on it answered 200 with nothing written, so the host was allowed again once the file parsed; it is refused with the reason, which the viewer already showed. Allow moved the bad file aside before the new one existed, so a failed write lost every approval and the warning: `replace_file` takes the name to move the old file to, does it once the new one is written, and moves it back when the last step fails. A process killed between the two moves leaves only `.bad`; when the last step fails an earlier `.bad` is gone. Red: `FAIL: an Allow that cannot be written leaves the bad file, its warning and nothing more` (a disk that takes no byte, a failing `replace_file`, a failing last move; a read-only folder fails the same way before and after).

### 0.20.2, 2026-11-26 — Python 3.8

- `inside()` caught the `ValueError` that `realpath` raises on a NUL; Python 3.8's `realpath` keeps the NUL and raises nothing, so there such a path could read as inside. A path holding a NUL is refused before `realpath` now, on every version.
- `isolate.test.sh` failed on 3.8, on master too: its `is_page` cases took a type added to `mimetypes` after import, and `.html.br`, for pages, and 3.8's handler, which types from a table copied at import, does not send them as `text/html`. `is_page` already asks what the server sends; the cases ask the handler as well, and pin the newer behaviour from 3.9 on.
- Run under `python:3.8-slim` with podman on 2026-11-26: 9 of the browser-free harnesses that use python exit 0 as they are; dk-usage, drift, preview, serve and unread-pick need git, curl and jq (serve also `/etc/mime.types`), which the image lacks, and with those added all exit 0. The harness lost its section banners. (Relayed.)

## plugins/design-kit/scripts/picks.py

### 0.20.0, 2026-11-24 — what a pick may hold, and the one line a session reads

Before, `decisions.jsonl` kept the board's own `prompt` (up to 4096 characters of page text) and `dk decision --latest` printed it, under a skill that said every line of it was a requirement: any page could put words into the session (I5 of the scan of 2026-11-23). The module decides what a posted pick may hold, and composes the line; `serve.py` stores through `clean_pick`, `dk.sh` prints through `pick_line`, which clamps again at read, because an older server or another hand may have written the row. `confirmed` is true only for `v:2`, which the server writes for a loopback post that carries the route's header; in a browser only the viewer can send one, and it does on a press. A row's own `prompt` is never printed; the one the server stores is fixed text with the board's name and the number, so a session of 0.19.3 still learns the pick.

**Bounds.** A board is a base name of 1 to 128 characters with no slash, backslash or hidden character, else 400; a picked number is 1 to 99 or null; knob scopes are `all` or 1 to 99; space and radius 0 to 64, hue 0 to 360, type and density 0.5 to 3, scheme light or dark (the board's sliders are narrower: 6 to 14, 0 to 24, 0.85 to 1.25 and 0.85 to 1.2); at most 100 text edits, the lowest artboards first, each `was` and `now` at most 500 characters. A knob's number past its bound is moved to it, a picked number past its own is null, anything else out of shape is dropped. `viewer.js` gets this table in the viewer's document (the review below), and `viewer.test.sh` compares what each makes of the same report.

**Open, by choice.** The name is quoted nowhere: a file of 128 characters of prose in `boards/` reaches the session inside the summary and the fixed prompt (run on 2026-11-25: 123 characters of words and `.html` came out whole, in the line and in the prompt). A name may hold `]`, a middle dot or an arrow and so imitate a step of `dk status`. A row written into `decisions.jsonl` by hand with `v:2` reads as confirmed.

### 0.20.0 review, 2026-11-25 — the viewer reads this table

`LIMITS` holds the knobs with their bounds and words, the decimals, the artboards, the patterns of a scope and a path, and the caps on edits and characters; serve.py hands it to the viewer, which kept a copy before. `VERSION` and `new_row` are the one home of a row's version and shape; the hook keeps its own 2, because it must not load modules. Numbers read the same in the strip and in the summary: two decimals, a tie up, as JavaScript's `toFixed` words them (density 1.125 is ×1.13 in both; Python's `%.2f` says 1.12, and the strip used to show 1.2345 whole).

### 0.20.1, 2026-11-25 — names are quoted

What 0.20.0 left open by choice (a board's name quoted nowhere) is closed by the owner's decision of 2026-11-25: `quoted_name` makes one ASCII JSON string of a name, and the summary, the fixed prompt, `dk decision`'s no-pick line and every step of `flow_steps` (stamp, board, scratch, artifact with its version, deck) go through it. The fields `board` and `file` keep the raw name; nothing reads a name back from the words (grep over plugins, scripts, templates, .github and .claude, relayed). The words still reach the session, in the quotes. Rows stored before keep their unquoted prompt, which `dk decision` never prints. Each site has a mutant that fails. The hook keeps its own rule (plain ASCII of at most 64).

### 0.20.2, 2026-11-26 — one rule for an address or a key read back

- `URL` and `KEY` are the forms the launcher writes to `.preview.url` and serve.py to `.preview.key`; `shown()` prints a text of its form as it stands and any other through `quoted_name`, and `picks.py address DOCROOT [PATH]` prints, for the shell, the whole address of a path (the review round below). serve.py's `_lan_key` reads the key through `KEY` too.
- 0.20.1 quoted the address in `dk status` alone. Every `url=` line of dk.sh, preview.sh's lines and snapshot.sh's review URL print through `shown()` now, so a planted second line stays inside one JSON string.
- Cases: a `.preview.url` of `http://x/` and a status line, and a key of `x` and a `url=` line, in `dk status`, `dk serve` and `dk serve --lan` (`dk.test.sh`), and in `dk review` with `shots=forged` lines (`snapshot.test.sh`). `picks.test.sh` lost its section banners.

### 0.20.2 review, 2026-11-26 — one mode that prints the address

- `URL` took any host and no port, so a planted `http://evil.example/` printed raw beside the real LAN key. It is the launcher's own form now, `http://<IPv4>:<port>/`, and the header names what still passes: an address of that form naming another machine.
- The address was put together in three scripts, dk.sh, preview.sh and snapshot.sh, each adding its own `?key=`. `address(docroot, path)` is the one place now: the recorded URL as `shown` gives it, the path after it (after the closing quote of a quoted one), and the key while `.preview.bind` says `0.0.0.0`; `picks.py address DOCROOT [PATH]` runs it for the shell. `state_text` reads a state file as UTF-8, U+FFFD for the rest, and the key is stripped before it is matched, as serve.py strips it, so a key file that ends in CRLF prints as the key.
- Cases (`dk.test.sh`): `http://evil.example/` prints as one JSON string beside the real key, in `dk serve --lan` and the launcher's line; a key that ends in CRLF prints as the key; a `.preview.url` of `http://x/\xff` prints as `"http://x/\ufffd"`. (0.20.2's review round, relayed.)

## plugins/design-kit/scripts/frame.js

### 0.20.0, 2026-11-24 — the client inside the frame

A page in an opaque origin has no `localStorage`, cannot post its pick and cannot be read by the viewer, so a board, a deck or an artifact already on disk would lose its state, its pick and its links. This script runs before any of the page's own and stands in for each, so nothing on disk had to be rebuilt. It is a convenience, not a boundary: a page can undo or imitate all of it, and `attack.test.sh` runs every vector both ways. `frame.test.sh` holds it under 12 KB.

**What it does, and why it looks so.** `localStorage` is a map seeded from `window.name`, which the viewer sets before `src`; keys lose the page's own `/_c/<segment>`, or a board's key (`design-kit:` and the path) would change at every server start. A key over 256 characters and a write past 256 KB throw `QuotaExceededError`, as a full store does. A POST to `/_decision` becomes a `pick` message and is answered 409, so an old board shows no "Recorded". Writes go out at most every 100 ms, on `beforeunload` as well as `pagehide`, and before each pong: Chrome's `pagehide` messages from a frame that reloads itself carry a null source, and are not delivered at all when the viewer removes the frame, so the viewer pings and waits (at most 300 ms) before it replaces one. `window.name` is written again on leaving, for a page that reloads itself. A link's target becomes `_blank` for one task, so the page's own handlers decide first wherever they listen, and the sandbox refuses the window. An empty hash is sent as `#`. A download link to a file of the page's own folder navigates the frame and is reported as a link. A click on `html` or `body` reports no element. A framed page opened top-level where no `Sec-Fetch-Dest` is sent (plain HTTP on the LAN) is taken to its page URL before its own script runs.

**Probed in Chrome 158, 2026-11-24:** `beforeprint` fires in the frame on `window.print()`, a blob download lands. Firefox was not run for these that day; `beforeprint` was on 2026-11-25 (serve.py above, the Firefox hand run).

**The modified click.** The sandbox does not stop a trusted Ctrl, Shift or middle click on a link: Chrome opens a real tab, past the viewer's link strip. `frame.js` prevents it and reports the address, but a page can avoid `frame.js`; then each such click opens a tab with 1 request, and Alt+click starts a download with 1 request and no tab (`attack.test.sh` prints the counts as NOTE lines and never fails on them). The user accepted this on 2026-11-24. In Playwright's Firefox a page needs no modifier from the user: its own Ctrl- or Shift-click event, made while it handles a plain click or a key, opens the tab (the Firefox hand run, found on 2026-11-25, after that; run again that day on the code after the review: 12 of 12, none with frame.js there).

### 0.20.0 review, 2026-11-25 — an image whose src a script sets

A page of an opaque origin reads its own folder's files across origins, so an image drawn into a canvas taints it and a WebGL texture refuses it (`SecurityError`), which broke pages that worked under 0.19.3. The client gives `crossOrigin = 'anonymous'` to an image whose `src` a script sets to a file of this server, where the page set none, and takes it back when that image goes to another address; the server sends `Access-Control-Allow-Origin: *` under `/_c/`. Run in Chrome 158 on 2026-11-25, framed and static: such an image reads back and loads as a texture; one in the markup, one by `srcset`, `setAttribute` or `innerHTML`, and a video do not unless they carry `crossorigin="anonymous"`, which the markup's, the `srcset` and the video then do. Not covered by choice: patching those too costs bytes, and the file is 12,287 of the 12,288 it may have.

### 0.20.1, 2026-11-25 — the scroll

A pong says where the page is scrolled to and whether the user moved it by wheel, key or press (`moved`); `scroll` from the viewer is taken until then. The natives are bound first, so a page's own `scrollTo` does not matter; a page can report any numbers, which go back to itself alone. The file is 12,287 of 12,288 bytes: room came from `home`, catch with no binding, template strings and shorter comments; the note outline's fill is `#1a56db14` (.078, was .08).

### 0.22.0, 2026-11-30 — the action stand-in

A POST to `/_action` is answered 409 `{recorded: false}` as one to `/_decision` is, and becomes one `action` message holding the body's `name` and `payload` alone: the viewer draws its own cid and names its own project and page, so a page steers neither. The branch sits above `if (!framed) return;`, so a raw page gets the 409 and `send` sends nothing. The file is 14,111 of the 16,384 bytes frame.test.sh allows (`len(SOURCE) <= 16 * 1024`); the 12,288 of 0.20.1 above was that release's cap.

### 0.23.0, 2026-12-01 — the /_data stand-in

A GET of `/_data` or `/_data/<name>` under the page's own origin is answered in the frame, from the seed's `data` replaced by each `data` message from the viewer; the server is never asked, so a page reads its own page's values alone and no request carries its words out. Every such path is answered here, so a name like `__proto__` gets 404 rather than reaching the network. `/_data` gives each name's time and error, never a value; a raw page, or a frame seeded with no data, gets 404 for every one. A `data` message fires `dk:data` with the names whose value or error changed, and none for the same message again; one from another window, or from a frame inside the page, changes nothing. The seed's `max` is the storage budget, the server's `state_max` passed on by the viewer, so the frame, the viewer and the server count against one number. The file is 15,835 of the 16,384 bytes frame.test.sh allows.

### 0.23.0 review fix K2, 2026-12-01 — a page's own reload keeps its values and limits

The seed `flush()` writes for a page that reloads itself carried the store alone, so its `fetch('/_data/<name>')` answered 404 until a later run changed a value, and its budget went back to 256 KB. It carries `max`, `key_max` and `data` now, and the key length comes from the seed's `key_max` (RULES's), not a 256 of its own. `dk:data` fires when a value's time changed too, so a run that prints the same value moves the page's "as of" (spec decision 15 said value or error). Each of the three cases of frame.test.sh failed on the frame.js of 3f962c0.

### Header, moved 2026-12-01 (0.23.0)

Moved verbatim, with only each comment's `// ` leader removed.

```text
frame.js — first in every page under /_c/: stands in for localStorage and sessionStorage (one 256 KB between them), an image's src and a POST to /_decision or /_action; framed, sends the viewer what its bridge takes (an action: its name and payload alone) and, asked at a save, the JSON of the page's own dkSnapshot() (at most 64 KB, made in 200 ms), which seeds its next frame's dkRestored, with its sessionStorage, which seeds that frame's; a version's frame keeps its storage writes to itself and loses them at its reload; answers a page's fetch of /_data/<name> with the value its viewer seeded or last sent (404 for none) and of /_data with each name's time and error, never asking the server, and fires dk:data with the names a data message changed; a raw page's every /_data fetch is 404; the seed's max is the storage budget.
```

## plugins/design-kit/scripts/viewer.js

### 0.20.0, 2026-11-24 — the bar around the frame

The viewer is the only thing that records: it runs on the control origin, under a policy that allows its own script file and nothing inline, with trusted types required, and it builds no markup from text (`viewer.test.sh` greps for `innerHTML` and its kin). Everything the page says arrives as a message, acted on only when its source is the viewer's own frame, its type is known and its shape fits, at most 50 a second but for storage.

**Consent.** A press on Send pick, Discard, Allow, Remove, Open or Send note counts only 600 ms after the last change was painted: of a strip, a drawer, a Network row, the window's size, its visibility, its focus, fullscreen. Any mutation in `#strips` or `#drawer` holds the guard. The window's focus is a poll of `document.hasFocus()` every 100 ms: the focus event also fires when the focus leaves the frame, and not when it comes back with the focus inside it. A page that changed its strip on purpose could keep the buttons shut for ever, so while a consent control shows, what a page brings is drawn no sooner than 1.5 s after the last change; that is why a page's key or a picked element can act up to 1.5 s late. A page that opens dialog after dialog still keeps them shut. While a POST is pending its buttons are `aria-disabled`, not `disabled`, which would drop the focus; one with no answer in 10 s offers Send again with the same `cid`.

**The pick strip** shows every report a board sends, the same again included, with the clamped snapshot that Send posts, and is kept in the tab's `sessionStorage`; no "last sent" memory (a user could not send the same pick twice). Two tabs of a board each have their own.

**Storage.** One `localStorage` entry per page key, `dk-store:<project>:<page>:<key>`, with `%` and `:` of the page's name percent-coded; the project is 12 hex digits of the docroot's real path. 0.19.3's `design-kit:/<page>` entry is moved in once. Entries of a page that is gone go only when `/_page` answers 404 for it, because `/_index.json` leaves out `.shtml` pages and `design-system/`. A store message of more than 262144 items is dropped, and at most 1000 refused keys are remembered.

**The frame.** A new `iframe` element for each load, so a load adds no history entry. It is pinged every 2 s; 8 s without an answer while the window shows draws "This page is not answering", and any later answer takes it away; dialog time counts and nothing reloads by itself. Reload page on a page that never stops computing gets the same Chrome process, so it answers only when the loop ends. A `frame-src` violation replaces the frame by the stopped area. A lost stream asks `/_page` before it says the server is lost. A kind of file refused 300 ms or more after its host's first is said with the host again; at most 10 strips, then a count, and at most 100 hosts; a host not refused again within 1 s of the next load leaves the list.

**Walked by hand on 2026-11-24** (Playwright MCP, Chrome, 1280 and 375 px, by the run's orchestrator, relayed here): boards empty and picked, a deck at `#/3`, a blocked artifact, notes, a note sent, network, stopped, gallery; no sideways scroll, frame origin null, focus rings, no page error but the fixture's two refused outside files. Not observed: the LAN, the dark scheme, a screen reader.

### 0.20.0 review, 2026-11-25 — the focus a page takes, and the key of 0.19.3

**The focus.** After one click inside a page, that page's `focus()` takes the focus out of the viewer, whatever its sandbox says: of "secret typed into the note" the composer got "se" and the page the rest. `inert`, `visibility:hidden` and `allow="focus-without-user-activation 'none'"` did not stop it, `display:none` did (the review's probes, Chrome 158, relayed). The viewer gives it back when it went from a viewer control to the frame and the user did not move it there by Tab or by a press: that is, unless the pointer is over the page, or was last a finger, with nothing typed for 500 ms, and no note is being written on an element picked in the page, where a press picks another. It looks at the window's blur and every 16 ms, gives back at most 8 times in 16 ms, and `pressed` trusts no key of a page that holds the focus otherwise.

Characters of 26 the page still got, typed at 60 ms a key, 3 runs each on 2026-11-25: Chrome 158 0 at 100 ms, 0, 0 and 3 at 5 ms, 25 with no pause; for a note on the page itself 26 with the pointer resting on the page for 0.9 s, and 26 after a touch; none where nothing was pressed in the page. Playwright's Firefox 157: 1, 1 and 2 at 100 ms, 21, 21 and 22 at 5 ms. `viewer.test.sh` prints its own counts as a NOTE. From reading, not run: giving the focus back may fight a screen reader, the browser's find, or a finger after a mouse press.

**Firefox.** `iframe.blur()` before `focus()` takes the focus out of the frame. In Playwright's build on 2026-11-25: after Tab then Enter the composer has the focus and gets what is typed (3 of 3), Escape pressed in the page with no composer open closes the drawer and focuses Notes (3 of 3). Tab from Notes stays on Notes, as before the review (3 of 3).

**The key of 0.19.3** was built with `new URL` on a raw file name, so `#`, `?`, a backslash or `%2e%2e` in it named another page and moved that page's state. Those characters are encoded first now, and the key is also looked up in the form Python's `quote()` gave the gallery's links.

**One home each:** the rules come from `data-rules`; the note list's label, "Send note", the JSON-or-null fetch and the tab's storage are one helper each.

### 0.20.1, 2026-11-25 — what the review of 0.20.0 left open

- **The scroll over a save.** One pair of finite numbers, clamped to ±10,000,000, in memory, handed to the same page's next frame at `ready` and at load after 0, 150, 400, 700 and 1000 ms, because a page may grow. None after a hash typed in the address or where the docroot changed. Not covered: a scroll inside an element, a tab reload; until a second after the load a page's own scroll is put back, and a user's made with no wheel, key or press; a page that reaches its height later loses its place.
- **The Sent line and the reason.** A recorded pick draws a strip of its own in the live region for 5 s, at most until the next pick strip, which comes no sooner than 1.5 s. A failed one's reason is kept as "Last Send: …" in the strips after it: it could be replaced before it was read.
- **A note while it is sent.** A context that came then changed what Send again posts, under a new `cid`. Refusing it while the POST is pending was not enough (a mutant: one that came after the lost answer made a second row); the ask ends when the note is sent.
- **256 KB across tabs.** A `storage` event marks the count stale and the next write counts again: 397 ms against 395 for 2,000 writes over 20,000 keys with one tab, 2,488 against 2,650 with a second tab writing. Writes at one instant may still pass it.
- **The stream** is connected at once when a lost page is there again; `show()` before the retry timer left a gap where a save went unseen.
- **The focus.** While a page is stopped, Discard left it on `body`; it goes to the stopped text. One finding was not fixed: dropping the holder when the window comes back with the frame active, so that Shift+Tab from the browser's toolbar is not bounced. The toolbar cannot be reached through DevTools; run in a copy, that change let a page that calls `focus()` as its tab comes back get 26 of 26 typed characters, where it gets none. A case holds it.
- **0.19.3's state:** only the key that was moved is removed.

**The stop (the owner's decision of 2026-11-25, second round).** A take is each time the viewer gives the focus back to a text box of its own. Three in 1 s, each within 500 ms of a key in the viewer, or ten in 500 ms, with or without a key, replace the frame by the stopped area with "Page stopped: it kept taking the keyboard."; the count starts anew at each `build()`, and a take from a button never counts. The second clause exists because a loop with no pause leaves the viewer no key to see: with the first alone 0, 13 and 19 of 26 characters were kept. While the pointer is over the page, or was last a finger, a take of the first kind counts only after another key, because a click within 500 ms of a key is given back and a triple click would have counted three. Characters of 26 the page got, three runs each, at 60 ms a key: Chrome 158 none at 100 ms, 5 ms and no pause (24, 23, 24 before with no pause), also when the loop began in the note or the pointer moved onto the page while typing; Playwright's Firefox 157 none from load, 25 of 26 kept at 100 ms begun in the note, 1 at 100 ms with nothing pressed in the page; 26 in both with the pointer resting on the page and nothing typed for 500 ms. Chrome lets a page take the focus within 5 s of the last press in it and never with none; Firefox has neither limit. In about 1 run of 40 Chrome has the page believe the focus is its own: it gets nothing and is not stopped, so a scenario is repeated up to five times where nothing was taken. A press by a driver that moves no pointer (DevTools' mouse) can count as a take.

**Also in that round:** with the notes open a press in the page did not end the scroll asks (an earlier listener stopped the event), `frame.test.sh` and `viewer.test.sh` had two assertions that could hardly fail or could fail by timing, and all 14 colours of viewer.css are pinned.

Chrome 158; 25 mutants, 3 survived, two got cases and one redundant check went. Playwright's Firefox 157: the scroll and the ring, one run. (Runs of 0.20.1's worker, relayed.)

### 0.20.2, 2026-11-26 — another project's server, pending writes, the lows

- **Another project (C5).** With two docroots in Chrome on 2026-11-26, once project B's server had the port, Send pick from A's open viewer recorded a confirmed row in B and none in A, and the viewer said "Sent…", then cleared the strips or showed "This page was deleted". Every POST carries `project` now, and serve.py's 409 for another project's shows in the strip or the composer as "Not recorded: this address serves another project now; nothing was recorded", with Send again. Case `swapped`: Send pick, Send note and Allow on B's server write nothing in either docroot.
- **Pending writes.** A page link followed, or a reload for a newer server, while a Send pick or an Allow waited for its answer lost that answer. `busy()` holds both: the link is offered in a strip, and a newer server only frames the page again (case `underway`).
- **The lows of 2d1af233.** "Preview server stopped; retrying" only when `/_page` gets no answer; the blocked list stops at 100 plus the hosts removed in that view (it was `=== 100`, which a Remove could step past); one animation-frame request at a time, where a hidden tab piled them up; a page note's context asked again of a frame that replaced the one asked; with no site data, `clear()` takes the full strip away and nothing throws; what a replaced or stopped frame brought and was not drawn is dropped; held page keys are all done, in order (two Alt+N toggled the drawer once); `aria-invalid` on an empty note; Network's refusal written only when it changes; a note's tag drawn as the composer draws it; the bar's title as its tooltip.
- **Teeth.** Mutants that survived `viewer.test.sh` have a case each: a text path of 200 characters shown and one of 201 not, an artboard below 1 read as none, Send held after the strips scroll, Updated kept when the newer report repeats, Keep blocked for one page only, the retry after 1 s and then 2, the 256 KB cap to the character, a sixth console line refused. `frame.test.sh` has a parent of another origin that hears nothing; frame.js already posted to the viewer's origin alone.
- **Not reproduced, or left.** Shift+Tab from the tab strip of Playwright's Firefox 157 into a note did not reach the page; Chrome's toolbar cannot be driven over DevTools and stays untested. Left by the owner on 2026-11-26: a page that focuses an element on hover is stopped when the pointer sweeps across it while a note on one of its elements is open, since each hover is a take given back and ten in 500 ms meet the stop rule (Reload page brings it back); and frame.js's `anchorOf` adds the page's own `scrollX` and `scrollY`, so a page that defines them breaks notes on itself (frame.js has 1 byte left of 12,288, and a page can already say any position).
- **Not the viewer's.** In Playwright's Firefox a framed dark page shows its own light scrollbar track, about 12 px at the right edge, as in any iframe; the page's own `scrollbar-color` removes it. (0.20.2's workers, relayed.)

### 0.20.2 review, 2026-11-26 — the project of each write, the LAN key, the lows

- **The project of each write.** `post()` sent the project of whatever was framed when it posted: once project B had the port, the retry about 1 s later framed B's page, and a note half typed on A's page, or an Allow for A's host, was written into B with "Sent." (`swapped` held the retry 60 s, so no case reached it). A pick takes its project when the page reports it, a note when its composer opens, a blocked host when it is refused, and the post names that one; one made before `/_page` ever answered names none. When `build()` frames a page of another project it clears the refused hosts and the last Allow failure and marks a half-typed note "This address serves another project now: this note is not recorded here"; the pick's key in the tab holds the project, so the old pick is hidden and kept. Cases: `swapped` lets the retry run; `before_any_page`.
- **The LAN key.** A LAN viewer whose key was replaced got 403 from `/_page` and retried with no word; it shows "This address needs its new key: open the URL dk serve --lan prints" (case `rekeyed`).
- **Lows.** A second Allow that fails as the first did is read out again, since `refusal` is emptied at each press; a notes row whose `anchor.tag` is no string is drawn as `String(tag)`, where `drawn()` threw and the list never redrew; a link clicked while an Allow is pending survives the rebuild its answer starts (`reframedByAllow`; case `link_over_allow`, answered 0.5 s later); a same-origin link whose HEAD check was in flight when the frame was replaced is dropped (`link_of_replaced`). The header's miss says a held key is done late, or not at all where the frame is replaced or stopped meanwhile. The comments over viewer.test.sh's stand-in scripts became their names.
- **Stock Firefox 160**, one hand run, headless over Marionette, on 2026-11-26 (relayed; nothing edited): Send pick and the Sent line, a note on an element, the scroll kept over a save (1200), the dark scheme (the bar stays light and the frame follows; a 12 px white scrollbar track on a dark page that sets no `color-scheme`), the gallery's Tab walk, no favicon policy error, the focus stop (the page got 1, 0 and 0 of 26; stopped in 3 of 3), a link offered while a Send was pending, and a change of project answered "Not recorded: …" with no row in either project, about 1 s by hand. Firefox logs "Permissions Policy: Skipping unsupported feature name clipboard-write" at every page load. The defect it found in the gallery: serve.py above.
- **The mark on the way back.** `build()` marked a half-typed note when a page of another project was framed, and kept the mark once a page of the note's own project was framed again, though Send note then records it there. It clears that mark then; any other line under the note stays. Case `swapped`: A, then B, then A again shows no mark, and Send note records into A alone; before the change the mark stayed (the send already recorded into A).

### 0.21.0, 2026-11-27 — Restore

- **Who sees Restore.** The button is drawn when `/_versions.json` says `restore: true`, which serve.py answers by the same `_not_local("restores")` rule its `/_restore` route applies, not from `local` (whether Notes shows). A version view hides Notes yet runs on this machine, so it keeps Restore; a LAN peer, keyed or faked, is told `restore: false` and its panel lists and opens versions with no Restore (decision 40; case "the LAN Versions panel lists versions with no Restore").
- **One version per press.** Restore is guarded, so it does nothing for 600 ms after the drawer changed, and every Restore is `aria-disabled` while a post is out, so a double click sends once. The cid is made when a version is pressed and kept for it until an answer says the restore was done or would be refused again (400, 403, 413, 507); a lost answer, 404, 409, 423 or 500 keeps it, and the next press of that version is answered by serve.py's repeat of the first result, no second version (I7). Pressing another version starts a new cid. The cid lives in the tab's memory only: a Restore sent again after a tab reload is a new cid and a second version, the header's miss.
- **A pending restore is busy().** A reload of the viewer, or a link followed, while the post is out loses its answer and the cid with it; `busy()` holds it as it holds a Send pick or an Allow, so a link is offered rather than followed, and a newer server frames the page anew rather than reloading the viewer.
- **The strip.** While a note is half typed, or a pick, an Allow or a restore is being sent, Restore and a click on a version's link are offered in the `version` strip, after `link`: "A note is half typed. Restore version N anyway?" (or "A pick is being sent", "An approval is being sent", "A restore is being sent"; "Open version N anyway?" for the link), with a guarded Restore or Open and Dismiss; nothing is written until its button. A pick's Send pends only on a board, which has no Versions panel and whose `/_page?…&v=1` answers 400, so the pick words never show; the board's own address at `?v=1` is its live viewer, not a refusal.
- **The words.** "Version M+1 restored from version N, with its source." or "Version M+1 restored from version N; the source was not restored, as version N kept no copy of it." in the panel's status line, there before any restore so a screen reader hears it; a refusal is post()'s "Not recorded: …" read as "Not restored: …", so a 423 reads "Not restored: another bundle or restore of <slug> is running".
- **Teeth.** Before the change the `restores` part stopped at its first press, there being no button. Six mutants each failed their case: Restore unguarded, a new cid at each press, Restore done while busy, the link never offered, Restore for every peer, the focus not kept on Restore when the list is rebuilt. A press right after the panel opened landed where the frame had been and passed "Restore does nothing in its first 600 ms" with nothing pressed; the case waits 0.2 s and checks that the press landed within the 600 ms, as `consent` does for the strips.

### 0.22.0, 2026-11-30 — the action strip, live threads, Reply and Resolve

- **The action strip** takes an `action` message only on this machine outside a version view, with a name of `[a-z0-9][a-z0-9-]{0,39}` and a plain-object payload of at most 16,000 bytes of `JSON.stringify`; it draws the 2-space JSON's first 2,000 characters through `drawnLines()` (each line by `drawn()`, the JSON's own line breaks kept, which `drawn()` alone shows as U+A), its size, and a guarded Send action and Discard, with the pick's Updated and mid-send rules. An unsent strip is kept in sessionStorage (`dk-action:<project>:<page>`) and counted by `busy()`. A 404 or 409 to `/_action` or `/_note_reply` is a refusal (`REFUSED_TOO`); other routes keep 409 as Send again.
- **The drawer** reads `/_notes` at the page stream's named `notes` event and draws only the newest read's answer (a counter). It orders threads by their newest row; for rows of one second it puts the root later in the answer first, since the answer carries no file position for rows of different threads. It draws 20 threads and 50 replies each, and keeps per tab in sessionStorage (`dk-seen:<project>:<page>`) the newest row it drew, the ids at that second and the replies by session it has had: the closed button's count and the one "Session replied on …" come from them. A reply's text keeps its line breaks; every other hidden character is a U+ code.
- **Reply, Resolve, Reopen.** One composer above the list keeps the whole `/_note_reply` body within 8 KiB as you type (of what was inserted, the most that fits, by code point); its bytes-left line is a change of the drawer, so Send reply acts 600 ms after the last key. Resolve and Reopen keep their cid while the server has not answered, and a redraw puts the focus back on the same thread's control, or its first one.

### 0.23.0, 2026-12-01 — the outbox, the data strip, Refresh data and the Data panel

- **The outbox.** In a loopback viewer of the live page a `store` message goes to the server, not to this origin: each key is checked against `RULES.state_max` as the server counts it, then queued in this tab's outbox (`dk-outbox:<project>:<page>:<tab>`), which is written to this origin before anything in it is sent. A batch gets its cid when it is made and keeps it for every resend, so the server applies it once while that cid is among the page's last 20; one sent again after 20 other batches reached the page is applied twice, a residual of the threat model. One batch is in flight at a time and the next takes new ops, a later op on a key replacing an earlier one and a `clear()` dropping all before it; a batch past 256 K units is split. No answer or a 500 is retried at 1, 4 and 16 s, then kept until the next frame build or stream reconnect; 400, 403, 404, 409 and 413 drop the batch with the server's line in the Not saved strip, and a 507 for the page's cap refuses the batch's sets and sends its removals on (spec resolutions 45, 47).
- **The seed** is the server's items, then this origin's 0.22.0 entries for keys the server lacks, then the batches taken up and this tab's own in their order, so a frame rebuilt mid-write reads every op it wrote (criterion 25).
- **The move-in.** This origin's 0.22.0 `dk-store:` entries and the 0.19.3 board key go once as one `movein` batch; the server sets only the keys the page lacks, the entries leave this origin after a recorded answer, and how many of them the server's own values outweighed is said once (resolutions 30, 48).
- **Tabs.** `dk-tab` in sessionStorage names the tab, and a duplicated tab whose id names an outbox alive under 60 s takes a new one. The owner refreshes `alive` every 30 s and sets it to 0 at `pagehide`; a tab building the page's frame takes up an outbox whose `alive` is 0 or over 2 minutes old, sends its batches under their own cids before its own and deletes it once empty, and a batch older than a day is dropped and counted in the strip (resolution 46). Two tabs building at one instant may both take one up; each batch then goes twice under its one cid, which the server applies once while it is among the page's last 20.
- **The data strip** shows the first command by name that is not allowed and that Not now did not hide in this tab: "The session set this page to run <name>:", each argument through `drawn()` in a list reachable by Tab, its folder and interval in the `where` line, and that it runs whatever these files hold when it runs (resolutions 28, 36). Allow and Not now are guarded; Allow posts the digest it showed, and a 409 draws the strip again from a fresh read. Not now keeps the digest in sessionStorage, so the strip comes back when the command changes.
- **Refresh data and the Data panel.** Refresh data is in the bar while a command of the page is allowed and is `aria-disabled` until its answer. The panel lists each command as running, updated at a local time, or failed with its error and the first 300 characters of its stderr as text, with a guarded Stop running, which removes the approval and so ends its run. `busy()` counts a state batch not yet recorded, an Allow or Stop running out and a run press waiting for its answer.
- **The interval.** A check each second asks for a command with an interval while the page's frame is shown, the document visible and the last run older than its interval, each request carrying `interval: true` and the command's name (resolutions 51, 52); a hidden tab asks nothing.
- **Numbered reads.** Each GET /_data at an `event: data` takes a number, and its answer is applied only while it is the newest asked, so two answers out of order leave the newer (resolution 39); the frame is handed the whole set in one `data` message, values with no stderr (I6).

### 0.23.0 review fix K2, 2026-12-01 — runs that store nothing, values a loading frame missed, refused move-ins, the panel's focus

- **A run waited on ends.** The time a run is waited on from is taken before its `/_data_run` post, and a stored time, cut to the second, counts from that second, so a run that ends before its answer arrives is not left "running". An entry goes when its source is no longer allowed, changed (its digest) or gone, when the page is framed anew, and when its timeout and 5 s have passed with no outcome read (a run cancelled by Stop running elsewhere, a replacing `dk data add`, a restart, a run lock `dk data run` held). Before, such a line said "running" for good and the interval never asked for that command again.
- **Values a loading frame missed.** A `data` message posted while a new frame was still loading reached `about:blank`, and the same values were never sent again. The frame's `ready` now brings the current values again; frame.js fires `dk:data` only for what changed, so the repeat of the same values says nothing.
- **A refused move-in is not sent at every load.** A key over `RULES.key_max` is left out of the move-in, and a move-in the server refuses for its size or shape (400, 413, 507) is sent again with the entries that fit the page's bytes the 507 named, else dropped; either way the entries leave this origin and the `kept` strip says once how many did not fit. A 409 or 404 keeps the old behaviour (Not saved with the server's line): the entries belong to that project, and `prune` takes a deleted page's.
- **A 507 after an outage** resets the Not saved line and the retry count, so the FULL strip shows rather than "kept in this browser".
- **Stop running and Refresh data say what happened.** A Stop running the server does not record keeps the run shown and says why under its line ("Not stopped: …"). Refresh data writes to a `role=status` line in the bar, shown before its words so they are read out: each command the press skipped and why (`not allowed` left out, as the strip already asks), a refused press ("Not run: …"), and how each pressed run went, with the Data panel closed too (WCAG 4.1.3).
- **The Data panel over a redraw.** A failure opened stays open, and the focus goes back to the same command's summary, stderr or Stop running by its name, where it fell to `body` (WCAG 2.4.3).
- **One store message, one write.** `queue` takes a message's ops at once and writes the outbox once (it filtered the batch and wrote it per key: 120,000 keys froze the viewer); a batch is cut at 1.5 MiB of JSON as well as 256 K units, as tiny ops past 2 MiB got 413.
- **Teeth.** Run on 2026-12-01 against the viewer.js and viewer.css of 3f962c0, before these changes, each new case of viewer.test.sh failed: `moves_refused` (the move-in was 400 and sent again at the next load), `full_after_outage` (Not saved stayed), `many_writes` (the viewer stopped answering), the five of `data_lines`, `data_reframed` (the page kept the seed's value) and `data_focus` (the details closed, the focus on `body`). Three mutants of the new code each failed their case: the wait taken after the answer, no byte cut (413, "Not saved: body must be 1..2097152 bytes"), no reset at a new frame.

### 0.23.0 review fix K3, 2026-12-01 — a refused move-in keeps its entries, the status line's latest words

- **A refused move-in keeps its entries** (resolution 30; replaces K2's drop). K2 deleted every entry of a move-in refused without bytes (a folder-full 507, a 413, a 400), the rest of one refused with them, and a key over `key_max`, while resolution 30 removes nothing unposted but keys the server held. Now a 507 with bytes posts the entries that fit the bytes it named and keeps the rest; a folder-full 507, a 413 or a 400 keeps every entry, those the server held too; a key over `RULES.key_max` stays, never posted. A move-in batch is `{ movein, names, gone, stay }`: each entry's name, the names of keys the server held, and `[why, keys]` for what stays.
- **Once a tab.** The keys left are written to this tab's sessionStorage (`dk-stay:<project>:<page>`); while a load finds the same keys to move, this tab posts nothing and says nothing, so the resend at every load is gone without a delete. A new tab, or a load that finds other keys, tries once more. The `kept` strip says how many stay and why: the server's line, or "a key is over 256 characters". Kept entries still seed the frame, so the page reads them; they are in this one browser only, a residual of the threat model.
- **The status line's latest words.** `sayRan`'s animation-frame callback wrote the text of its own call, so a second `sayRan` in that frame (a tab's first press: one command skipped as too soon, another already read when the answer came) was overwritten by the first; the callback writes the latest.

### 0.23.0 review fix K4, 2026-12-01 — a 0.22.0 entry is a migration source, never live page state

- **The cause of K3's breaks.** K3 kept a refused move-in's entries and still seeded every 0.22.0 `dk-store:` entry into the frame at each load, counted in its budget. So a page-cap refusal left the frame's shared budget over 256 KB and every page write threw; a kept key over `key_max` reached the frame, and its `removeItem` (`[key, null]`) failed `isItem` and sank the whole store message; a `removeItem` of a kept key came back at the next load, and a new tab could move a value the page had deleted onto the server.
- **The seed** is the server's items, then the batches taken up and this tab's own in order (resolution 45); a move-in batch adds its entries for keys not held while they fit the page's 256 KB. An entry no queued move-in carries is never seeded or counted, so a page whose server state is empty still shows its 0.22.0 values in the frame and posts them once (criterion 5).
- **A refused move-in leaves a dormant backup.** Its entries stay in this origin untouched (resolution 30), seeded again only by a later move-in of them: a new tab, or a load that finds other keys. The page's `setItem`, `removeItem` and `clear()` go to the server alone. The entries of keys the server held leave this origin on a refusal too, and at a load that posts nothing because the keys match `dk-stay`. In the one load whose move-in the server refused whole, the frame was seeded before the answer and shows those values until the next load.
- **The strip** says "N older values are kept in this browser but not shown to the page: <why>". A page-cap 507's reason is the viewer's own "this page's saved state would pass 256 KB", since part of the move-in may have been saved; a full folder, 413 or 400 gives the server's line.
- **One odd key.** `isItem` takes a null value (a removal) at any key length, and `keepServed` drops such a removal alone, as the server holds no such key.
- **One move-in.** `moveIn` also looks in the outboxes this tab took up, so a gone tab's queued move-in is not posted beside a new one of the same entries.

### Header, moved 2026-12-01 (0.23.0)

Moved verbatim, with only each comment's `// ` leader removed.

```text
viewer.js — serve.py's /_viewer.js: the bar around a page's sandboxed frame. Asks /_page where the page is and frames it at the address's query and hash, seeded with what the page stored in this browser (its 0.19.3 board state moved in once); keeps the frame's hash, writes and print key, pings it, hands the scroll it answers with to the page's next frame and, at a save of the page, the JSON its own dkSnapshot returns, as that frame's dkRestored, kept nowhere else, and its sessionStorage with it, the same way, and says when it stops answering or left; frames it again, once its last messages are in, when the page's own /_events says so or a lost server is back; shows a board's reported pick in a strip, clamped as picks.py clamps it, until this tab sends or discards it, one row a send, by a press made 600 ms or more after the strips, the drawer or the window last changed, and says that it was sent or why not; asks in a strip for each host the page was refused, at most 10, posts an approval to /_allow and frames the page again, and lists the hosts allowed and blocked in a drawer; there too lists the page's threads, the newest 20 by their newest row, each its 50 newest replies and status changes by You or Session, read anew at the page stream's notes event, the newest read alone drawn, the closed Notes button counting the threads with a reply by session, an action or a status change this tab has not seen, a reply by session said once while the drawer is open, and has one typed, on an element picked in the page or on the page itself, and sent as a pick is; offers a link in a strip, or goes to it when it is a page here, the user acted, no note is half typed and no Send or Allow is pending; on another device has no pick, approval or note to send and says where they are; shows the last dk check, focuses the frame on load and by Tab, gives back the focus the page takes from a control of the viewer, and stops a page that took it from a text box ten times in 500 ms, or three times in 1 s, each within 500 ms of a key (while the pointer is over the page, or the viewer was last touched by a finger, each also after another key), forgets what deleted pages stored, and unregisters service workers; lists an artifact's versions in a panel, newest 20 in local time, older by number, and opens one read-only at ?v=N, marked Version N of M with Back to live, saying when a newer one is live; in a version view, hands the frame a copy of the page's storage, keeps none of its writes, and sends no note, pick or Allow; restores a version from its row on this machine alone, once per press, its reload handing the restored version no snapshot or sessionStorage, offered in a strip, as opening one is, while a note is half typed or a send, an Allow or a restore pends; takes a page's action, a name and a plain-object payload of at most 16,000 bytes of JSON, into a strip of its own with the payload's JSON as text and its size, sent as a pick is, with 404 and 409 as refusals, and kept in the tab until it is recorded, refused or discarded; on this machine alone, replies to, resolves and reopens a thread from the drawer through /_note_reply, once per press, the reply kept within 2,000 characters and its whole body within 8 KiB as it is typed, its errors said in its own composer, a 404 or 409 read as a refusal, and keeps the focus on a thread's control across a redraw; a loopback viewer's page keeps its localStorage on the server (POST /_state): each write checked against the page's 256 KB, queued in this tab's outbox, written to this origin before it is sent, one batch in flight under its own cid until an answer records or refuses it, retried at 1, 4 and 16 s, the frame seeded with the server's items and the outbox laid over them, the Not saved strip saying why, and this origin's 0.22.0 entries and 0.19.3 board key moved in once; a duplicated tab takes an id of its own, and a tab building a page's frame sends what a gone tab left in its outbox (its owner said goodbye or was last seen 2 minutes ago), each batch under its own cid, then deletes it; a batch older than a day is dropped and counted in the strip; shows, on this machine, one strip at a time for a command the session declared for the page and you have not allowed — its name, each argument and its folder drawn as text, its interval, and that it runs whatever those files hold — whose Allow posts its digest once per press, a changed command answered by the strip drawn again, and Not now hides it in this tab until the command changes; reads the page's commands again at each data event of its stream, the newest read alone taken; while a command of the page is allowed, Refresh data in the bar runs them once per press, and the Data panel lists each as running, updated at a local time, or failed with its error and the first 300 characters of its stderr as text, with Stop running, which removes its approval and stops its run; asks for a command with an interval while the page is shown and visible and its last run is older than its interval; seeds the frame with the page's values and the storage budget, and hands it the values of the newest read in one data message.
Misses: a page that takes the focus gets what is typed until it is given back, a character or two, and all of it where nothing was typed for 500 ms and the pointer rests on the page or was last a finger; one that takes it more seldom, or from a button, is never stopped, and one that takes it as the pointer moves over it is, while a note on an element is open; the focus a screen reader, the browser's find or toolbar or a finger after a mouse moves into the page from a control of the viewer, given back too; a scroll inside an element of the page, or at a tab reload; until a second after the load, a page's own scroll, and a user's made with no wheel, key or press; the place in a page that reaches its height later; a host that an allowed one redirects to, which a browser reports under the allowed one's name; a host a page makes up, asked for like one it was refused; a host refused more than a second after a reload, off the list until then; an approval another tab made, until the next load; a kind of file a host is refused 300 ms or more after its first, said with the host again; the ring of a frame reached by Tab, there until the focus is back in the viewer; a note half typed at a tab reload; what a page says a note is on; the end of a long note, where what the page says of it leaves too little of the server's 8 KiB; a key or an element picked in the page while something can be sent or the Sent line shows, done up to 1.5 s late, or not at all where the frame is replaced or stopped meanwhile; messages of a frame that takes over 300 ms to answer; two tabs of one page overwrite each other's keys, and by writes at one instant pass its 256 KB; a frame that opened a blank page or a file of its own folder reads as one that does not answer; a page that never stops computing may block its own reload, which gets the same process, and so may a dkSnapshot that never returns, past the 300 ms the viewer waits for it; a page that floods it with messages slows the viewer too, and one that opens dialog after dialog keeps its Send and Discard from acting; a window that lost the focus for under 100 ms; a page drawing a bar of its own inside the frame; a Restore sent again after a tab reload is a second version; a restore made elsewhere (dk restore, another tab) hands the restored version the newer one's snapshot and sessionStorage, as a save does, and a save in the 5 s after this viewer's own restore, before its reload, hands none; an action's payload past its first 2,000 characters is sent unseen, and one of 16,001 to 16,384 bytes, which the server would take, is dropped; a reply by session that lands while the drawer is closed is counted, never said; threads past the newest 20 and replies past the newest 50 show only in dk notes --all; two threads whose newest rows share a second are ordered by their roots; a half-typed reply is lost at a tab reload; what is left changes as you type, so Send reply acts 600 ms after the last key; a write another tab made reaches this tab's frame only at its next build, and its count of the page's 256 KB only then or at a 507; a batch the server never answers stays in this browser until a frame build or a reconnect; two tabs that build one page's frame at one instant may both take up a gone tab's outbox, each batch then sent twice under its one cid, which the server applies once; what the files a command names hold, which the strip cannot show; a run that ends while the tab is hidden is shown at the next read; an interval in a hidden tab waits until it is shown.
```

## plugins/design-kit/scripts/viewer.css

### 0.20.0, 2026-11-24 — the contract's look

The palette is Project, the colours of the notes panel 0.19.3 drew, light only and with 6 px corners, chosen with the top bar in the mockup the user picked on 2026-11-24. `viewer.test.sh` places seven states (empty, pick, blocked, network, notes, stopped, LAN) at 1280 and 375 px, with 0 axe-core violations in the viewer's document, and takes a screenshot of each into a temp directory; a frame row keeps at least a fifth of the window. No rules for print or forced colours.

### 0.20.0 review, 2026-11-25 — the palette that was picked

The first build had the mockup's Neutral colours, 8 px and a dark scheme, because the brief of its card asked for one; the pick says neither. Two values are in no pick. The edge of a control is the notes panel's (3.03:1 on the strips). The error colour is darker than Neutral's `#dc2626`, which has 4.23:1 on the picked surface; `#b91c1c` has 5.67:1. The frame keeps `color-scheme: light dark`: in Chrome 158 with a dark scheme, a page in a frame of a light-only viewer was told that the reader's scheme is light, and one in a frame with that rule was told dark (a probe, one run). `viewer.test.sh` pins the colours, the radius and both schemes under a dark reader's scheme.

### 0.20.1, 2026-11-25 — after the second reader

With the dark accent gone, the ring of a frame reached by Tab was `#1a56db` alone over a page the frame keeps dark: 2.96:1 on `#151514`. It has a second ring in `--paper` inside it (18.27:1 there, and 6.18:1 between the two); an iframe paints none of its own over its page, hence `#frame::after`. The bar wraps at 600 px and below: at 320 px the document was 329 px wide, now 320; 375, 768 and 1280 are as they were. `viewer.test.sh` reads the eight colours of the picked palette under a dark reader's scheme, `--err` included, which 0.20.0 pinned nowhere (and the six `--ok` and `--warn` ones since the second round), and asks the page in the frame for its scheme beside reading the rule.

### 0.23.0, 2026-12-01 — the where line and the Data panel

The data strip's `where` line (the folder, the interval and that the command runs whatever its files hold) takes the strip's whole width, as `why` and `size` do, so it wraps under the command rather than beside it. In the Data panel each command's line wraps with its Stop running pushed to the end (`margin-inline-start: auto`), and a failure's `details` takes the whole width, its stderr in the strips' monospace box under a 40vh cap. viewer.test.sh walks the data and data-ask states at 1280 and 375 px with the others, 0 axe-core violations among them.

### 0.23.0 review fix K2, 2026-12-01 — one box rule, the argv's border, the status line

The stderr box of the Data panel and the strips' `pre` are one rule with the panel's `margin-top`. The data strip's argv list has the border card 11's walk named ("a bordered scrolling list"). A command's name and its colon are one element, and the panel's line gap is 4 px, so a line reads "tick: updated …" where a flex gap stood between the name and its colon. The bar's status line of Refresh data (`#ran`) shrinks and wraps; at 375 px it takes a row of its own while it says something. Seen in two screenshots, 1280 and 375 px, headless Chrome 158, 2026-12-01.

## plugins/design-kit/scripts/note-shot.py

### 0.20.0, 2026-11-24 — the outline over DevTools

`dk notes --shot` used to ask the server for `?_outline=<selector>`, which put the plugin's own script into the page it shot, in the page's world, where the page's script can replace the DOM methods it used. `?_outline=` and `/_note.js` are gone (`dk.test.sh` asserts both) and the outline is drawn in an isolated world over DevTools, by render-check.py's Chrome; `dk.test.sh`'s hostile page answers for `querySelector` and two more and the outline still lands. The selector is page data: it travels as an argument of a function, and a NUL in it as U+FFFD, since an argument list cannot carry one.

**Choices.** 2 s of real time after the load event, not a virtual-time budget: on that clock what a scroll reveals never gets its frames. The element is scrolled to first, then the wait, then the outline is placed again. A selector that matches nothing still shoots, and says so on stderr, because the page as it is still says where the note was. The window is the note's own viewport, held to 320 to 3840 by 240 to 2160. The browser runs behind the check's dead proxy, so a host the user allowed is not loaded. With the browser's sandbox off, its line says `dk check: the browser's sandbox is off`, since the two share the class. Misses: the header's.

### 0.20.0 review, 2026-11-25 — one limit

0.19.2 gave the browser 60 s because a cold Chrome ran past 30 s on CI. Over DevTools the first answer was held to `START_S` (30 s) and each later call to 10 s, so the old failure was back. A shot is one page: its calls wait for the run's deadline, 60 s in all, and `Chrome.close` no longer waits `START_S` more for a browser that never answered. The browser lookup, the server's start and the signal handlers, copied here and drifted, are render-check.py's. Red: `FAIL: a browser that starts 11 s late should still shoot`, `FAIL: a later answer that takes 11 s should still be waited for`, `FAIL: a browser that never answers should end at the limit with exit 4`.

### 0.20.2, 2026-11-26 — a page that never loads, or leaves first

- The answer of the wait for the load event was dropped: a page not loaded in 10 s (`LOAD_S`) was shot as it was, and one that navigated away before its load was shot as the page it went to, both with exit 0. Each is exit 4 now, "the page did not finish loading in 10 s" or "the page left for another address before it loaded"; the second is when the frame's `loaderId` is no longer the navigation's.
- Cases in `dk.test.sh`'s browser half: a page that calls `location.replace` before a body of 400,000 characters has loaded, and one whose script blocks for 3 s under a wait lowered to 1 s; neither leaves a PNG. A page named `a #1?.html` is shot with its outline, not as the page its cut name would be: the name was quoted already, the case was missing. The stand-in browser of the time-limit cases answers `Page.getFrameTree` with the navigation's `loaderId`.
- The review's finding at line 124 of 2d1af233 left no text to act on; nothing changed for it. (Relayed.)

## plugins/design-kit/scripts/page-export.py

### 0.21.1, 2026-11-30 — dk export on the static lane

0.21.0's `deck-export.sh` and `board-export.sh` ran `chrome --headless --no-sandbox --print-to-pdf|--screenshot file://…`: a page's script ran outside the OS sandbox, could frame this machine's files and reached the network. That was red-team R30 of 2026-11-24, accepted then as a later milestone. page-export.py renders the page as `dk check` does. It reuses render-check.py's `Chrome` (pipe launch, the sandbox rule, `NO_NETWORK`, a throwaway profile), `resolve`, `exit_on_signals`, `CONTENT` and `SETTLE_JS`, loading render-check.py by path as note-shot.py does. The browser is handed in by the calling script (`--browser`), so each script's own lookup still decides which browser exports.

**Choices.** Measured while the work was planned, on 2026-11-30 in Google Chrome 158.0.8127.36 with a scratch script (relayed from the planning run, not rerun here): a virtual-time budget set before `Page.navigate` ran out before the navigation committed, and the capture then failed "Not attached to an active page"; set after the load event it worked (what it gave against 0.21.0: § plugins/design-kit/scripts/__tests__/board-export.test.sh). `Chrome.sealed()`'s context printed the deck as 1 Letter page, since its proxy takes loopback too and the page never loaded from the server, so the export opens its tab with `Chrome.open`, under the launch's own no-network flags. A page navigating itself to another loopback port gave a second top-frame navigation, `chrome-error://chromewebdata/`. So the navigation guard reads `Page.frameNavigated` of the top frame and refuses when a later address is not the first static content URL, its hash aside (a hash change fires none). Inside or outside the folder is decided by the typed file's real path. The sandbox-off line says `dk check:` since the class is shared, as note-shot.py's does. Misses: the header's.

### 0.21.1 review, 2026-11-30 — a server of its own, a request fence, the sandbox line on Chrome's word

The first cut started the folder's server through `preview.sh` when none answered and stopped it at its end, even when another export, `dk serve` or `dk check` had begun using it; it served a throwaway on the port it set in `DESIGN_KIT_PORT`; it refused a page inside the folder that its server never serves, with exit 2; it sent Chrome's stderr to DEVNULL, so a browser that never answered, not as root and without the variable, was reported as a sandbox that could not start; and a page's own navigation reached a loopback port before the guard refused to write. The review (batch G1) changed each:

- **Server.** A server answering for the folder (`.preview.pid` names a live process and the port in `.preview.url` answers) is reused and left. Otherwise the export runs a `serve.py` of its own on the folder or the throwaway, on a port bound to 0 (tried once more when taken before its bind), with `DESIGN_KIT_PORT` and `DESIGN_KIT_OPEN` out of its environment, writing no `.preview.*` file, and stops it with SIGTERM, then SIGKILL after 2 s; it is listed in `servers.json` while it runs, and SIGTERM drops the entry. A page inside the folder that its server never serves (a dot path, `auth/`, a name not `.html`) is exported from a throwaway copy, which always goes under `decks/`: a page two parts deep loads no server file under either folder.
- **Fence.** The tab's requests pass through `Fetch`: the static content URL it is sent to and files under that URL's segment continue, and every other request fails with `BlockedByClient`, a navigation included. The profile's Preferences turn Chrome's network prediction off (`net.network_prediction_options` 2). Teeth: § plugins/design-kit/scripts/__tests__/page-export.test.sh. Whether that preference stops a `<link rel=preconnect>` is not settled: to a loopback listener it connected in 1 of 3 exports without it and 0 of 3 with it, run on 2026-11-30 in Google Chrome 158.0.8127.36.
- **Sandbox line.** Chrome's stderr goes to a file in its profile, and the line is printed only when that file names Chrome's sandbox error (`No usable sandbox`, `Failed to move to new namespace`, `FATAL:zygote_host_impl_linux`) before the browser answered. A browser that exits before answering for another reason gets the last 5 lines of its stderr and "the browser exited before answering".
- **Output and cleanup.** The PDF is read from `Page.printToPDF`'s stream 1 MiB at a time, and render-check.py's pipe reader joins its chunks once a NUL arrives instead of re-copying its buffer at each one (a PDF of over 20 MB exports within a 6 s limit). A symlink at `--out` is written through to its target, which keeps its mode. The cleanup ignores further signals and waits at most 2 s a step.

## plugins/design-kit/scripts/note.js (removed in 0.20.0)

The widget ran in the page. Its button, composer and list are the viewer's (viewer.js above), its selector and context are the in-page client's (frame.js), its outline for a shot is note-shot.py's. The text below stays as history; check.js still holds a copy of its selector.

### 0.15.0, 2026-11-13 — why it looks the way it does

Loaded as a module by the reload client's `import()`, so it costs the injected snippet 56 bytes instead of its own size. Everything renders in an open shadow root on a host appended to `<html>`, not `<body>`: page CSS cannot restyle it, a fixed host takes no layout space, and it does not become the body's `:last-child`, which a page's `body > :last-child` rule would otherwise stop matching. Chrome's accessibility tree still lists it. Key events are stopped at the host because a board's and a deck's document-level shortcuts read `e.target`, which shadow DOM retargets to the host, a `div`, so their "typing in a field" check fails and `f`, `e`, `k` or Space would act on the page. While picking, capture-phase listeners on `window` stop pointer and click events so a click picks instead of navigating, picking an artboard or panning a board. Alt+N, not a bare letter, because boards use F/E/K and decks S/O/P; a deck ignores Alt. Console capture wraps `console.error` and listens for `error` (capture phase, so failed `<img>`/`<script>` loads count) and `unhandledrejection`, from the moment the module runs; earlier errors are missed. The entry block sits at the end of the file: a call above the `const` declarations throws in the temporal dead zone, which the snippet's catch hides. The browser run is in the serve.py section above.

### 0.15.0 review, 2026-11-13 — browser run before and after

A private Playwright Chromium (build 1248, headed user agent) on a test page served by this server, once
with the pre-fix `note.js` and once with the fixed one. Before: `console.error('boom', o)` with a circular
`Object.create(null)` threw `Cannot convert object to primitive value` into the page, and the
`unhandledrejection` listener threw too; Alt+N in the page's own input turned the widget on; Alt+N in the
widget's textarea closed it and wiped the draft `dise`; turning the widget off and on wiped `kept draft`; an
anchor text and a console entry cut through an emoji posted strings ending in a lone `\ud83d`; with
`?_outline=#target` and a block above it growing 400 px at 300 ms, the outline box sat 416 px above the
element. After: no throw (entries `boom [object Object]` and `unhandled rejection: [object Object]`); the
page's input kept Alt+N; the draft `dise` stayed with the box open; `kept draft` survived the toggle; both
strings ended in the whole emoji; the box sat exactly on the element (screenshots looked at for both). A
real `dk notes --shot` on the same page, sandbox on, outlined "Churn 2.1%" after the shift. The list
finding (a page note's text shown twice) did not reproduce with this file: the item read `open` and the text
once, both in the DOM and the accessibility tree. The fix asked for is applied anyway: an anchorless note is
labelled `Page`, an anchored one `<tag>`, then the text once, with spaces between, so the accessible text
reads `open Page Whole page: add a Q2 column` instead of `openWhole page: …`.

### 0.16.0, 2026-11-13 — the check line

The panel's second paragraph reads `GET /_checks?page=` on every refresh: "Checked <ts> UTC: N findings" (plus "; the page changed since" when the file's mtime moved), or "Not checked". Run in Chrome 157 over CDP with a headed user agent on 2026-11-13: a checked deck showed `Checked 2026-11-13 04:59 UTC: 1 finding`, a never-checked page `Not checked` (screenshot looked at). It fetches `location.origin + '/_checks'`; the widget's older `/_notes` and `/_note` fetches are still bare paths, which a page's `<base href>` would send to another host — not changed here.

### 0.16.0, 2026-11-13 — every fetch from the page's origin

`/_notes` and `POST /_note` were still fetched by bare path, which a page's `<base href>` sends to another host; both now go through `location.origin`, as `/_checks` and the import already did. Red: the harness's static check, `FAIL: note.js fetches a bare path`. A browser run of the panel was not repeated for this change.

## plugins/design-kit/scripts/check.js

### 0.20.0, 2026-11-24 — the selector

`note.js` is gone; the copied algorithm now also lives in `frame.js`, which runs in the page's own world, where check.js cannot trust it.

### 0.16.0, 2026-11-13 — what each check measures, and why these thresholds

The in-page half of `dk check`. As first built it was imported by a loopback `?_check=<run>` page and posted to `/_check`; before release it moved to an isolated world and returns its findings over DevTools (render-check.py § review fixes), and the route is gone. It waits for `load`, `document.fonts.ready` (at most 3 s) and two frames (at most 200 ms), measures, runs axe-core, and posts one body of at most 8000 bytes to `/_check`, dropping findings from the end and counting them. Every group runs in its own `try`; one that throws is a `skipped:` line, not a lost run. Selectors are `note.js`'s algorithm, copied, because importing `note.js` would start its widget.

**Page kinds and the stage.** A board (a `design-kit-board` meta) is loaded with `#board=N`, the shell's own isolate mode, at the frame's size, and its stage is `.dk-board.isolated .dk-frame`; a deck (generator meta `design-kit slides …`) has `.deck` as its stage and is measured slide by slide (`current` moved, every fragment `shown`, transitions off, then restored, at most 60 slides); anything else measures against the viewport. That is how the designed fixed stage stays out of the overflow check: content is measured against the stage, not the window. Before this, a 1440 px artboard on a 375 px window would have been 1065 px of "overflow".

**E1.** `E1.blank`: the stage has no visible text line, image, SVG, canvas, video or control. Misses a page drawn only with CSS backgrounds. The rest of E1 comes from the browser (render-check.py below).

**E2.** `E2.overflow` / `E2.wide`: elements and text lines whose right edge passes the stage by more than 1 px, outermost first, at most 3 elements plus text up to 4, skipping anything a scroll or clip container between it and the stage holds. When the root scrolls sideways (`overflow-x` visible on `html` and `body`) each is `E2.overflow`; otherwise (a clipped root, a deck or an artboard) only those with text, media or a control are `E2.wide`, so a decorative shape bleeding off a clipped page is not reported. Text lines are measured as well as boxes because an unbroken string overflows its line while its `<p>` box stays inside. `E2.clipped`: a text node's line rects against its nearest `overflow` ancestor; reported only when the node is partly inside and partly more than 1 px outside a `hidden`/`clip` edge, so a carousel's next slide or a collapsed panel (wholly outside) is not; `auto`/`scroll` is reachable, so skipped; the stage's and the root's horizontal edge belong to the overflow check. An ellipsis or line clamp passes only when a `title` or `aria-label` on the element or an ancestor holds text. One finding per clipping box, at most 5. `E2.overlap`: text grouped by its nearest block; two blocks neither containing the other overlap when a pair of their line bands overlaps by at least 4 px each way and 35% of the smaller band. The band is the middle 0.8 em of a range rect, not the rect: a range rect is the font's content area, up to 1.4 em with Noto Sans, so at `line-height: 1` the deck's big figure and its caption "overlapped" by 53% while the glyphs had clear space between them (screenshot looked at, 2026-11-13); with the band, that slide is clean and the fixture with a `-2.2em` margin still trips. Blocks under `visibility: hidden` or an effective opacity below 0.1 are skipped (scroll reveals start at 0). `E2.target`: axe-core's `target-size` rule, off by default in 4.14.0 and turned on here, because it already implements WCAG 2.5.8's 24 px minimum with the spacing and inline exceptions a box measure would get wrong; a lone small target with nothing near it passes, two adjacent 16 px buttons fail. `E2.viewport`: no `<meta name="viewport">` at a width under 600 px; the runner emulates a desktop browser at that width, so without this line a page a phone would lay out at 980 px and shrink would read as fine.

**E3.** `axe.run(document)` (a deck: the document, then each slide), `resultTypes: ['violations']`, impact `serious` or `critical` only, at most 3 elements per rule, each with axe's own message (for contrast: the ratio, both colours, the size). Moderate and minor rules (region, landmark-one-main, page-has-heading-one) are left out: generated pages are often fragments, and those rules fired on every fixture. axe is loaded with a classic script tag removed after load, since its UMD wrapper registers with a page's AMD loader if a module is imported; a page defining `define` or `module` would hide `window.axe` and E3 would be a `skipped:` line. Misses whatever axe marks incomplete (contrast over images and gradients), dark mode, and states after interaction.

**E4.** Over every text node of the stage, hidden ones too, because a deck's later slides and speaker notes are content: `lorem ipsum`, `dolor sit amet`, `consectetur adipiscing` (any case); `TODO` and `FIXME` (upper case only, so "todo list" is not one); "placeholder", "your <one to three words> here", "insert <one or two words> here", "sample text", "dummy text"; a whole text that is a stand-in noun and a number ("Item 3", "Card 1", "Feature 2"), reported when the same noun appears twice. "Step", "Option" and "Slide" are not on that list: numbered steps and options are real content. `E4.repeat`: three or more same-tag siblings whose whole text (8+ characters, at least one letter) is identical; table cells are left out, since "Yes" or "—" down a column is normal. `E4.empty`: a table with no `<td>` holding text, an image or a control, or a list with no item holding any. At most 3 findings per id. Misses: a word list in another language, placeholder images, numbers that are made up.

Red, before each was written: the harness's fixtures ran against a check.js that only had E1.blank, in a copy that kept going past the first FAIL (2026-11-13): `FAIL: e2-overflow: wanted exit 1 and [E2.overflow 375], got exit 0 and []`, and the same line for `e2-clipped`, `e2-overlap`, `e2-target`, `e2-viewport`, `e3-contrast`, `e4-lorem`, `e4-repeat`, `e4-todo`, `e4-placeholder`, `e4-generic` and `e4-empty`; `e1-blank` red in a copy with that check disabled.

### 0.16.0, 2026-11-13 — review fixes: false findings and caps

Each verified in Chrome 157 on a fixture through the runner before the change (2026-11-13), then a harness case. **M12**: `<h3 style="font-family:system-ui,sans-serif;font-size:24px;line-height:1.2;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">Short title</h3>` read as clipped (with the default serif font, Noto Serif here, it did not: its content area fits a 1.2 line); vertical edges now use the line's 0.8 em band, as overlap does, and the ellipsis wording is kept for a horizontal cut (a line clamp's for a vertical one). **M13**: a `position:fixed; transform:translateX(100%)` drawer read as three `E2.wide` "cut off"; a box whose left edge is at or past the right edge, and what it holds, is skipped. **M14**: a fixed cookie bar over a long page read as `E2.overlap`; blocks inside a fixed or sticky box are skipped, and inside the viewport a pair is dropped when `elementFromPoint` at the overlap's centre finds neither block; pairs are swept by top, so 3000 blocks no longer cost 4.5 million comparisons. **M15**: "Track your order here" and "Insert your card here" read as placeholders and a TODO in a quoted diff as `E4.todo`; the filler pattern now needs taskmaster's template nouns (one word may precede them, so "your company name here" still counts), and E4 skips `pre`, `code`, `kbd`, `samp`. Red lines, in order: `FAIL: m12-ellipsis: wanted exit 0 and [], got exit 1 and [E2.clipped 375,768,1280]`, `FAIL: m13-drawer: … [E2.wide 375,768,1280]`, `FAIL: m14-bar: … [E2.overlap 375,768]`, `FAIL: m15-copy: … [E4.placeholder 375,768,1280 …`. **Caps**: element walks stop at 4000 with a `capped` note (red `FAIL: a 6000-paragraph page did not say it was capped`), and a deck past 60 slides says which were not checked. check.js now runs as one function in an isolated world and returns its findings (60, the rest counted) instead of posting them; see render-check.py.

## plugins/design-kit/scripts/render-check.py

### 0.20.0, 2026-11-24 — the raw page under its own policy

A check opens `?static=1`, which the server sends on to the page's static content URL, so what is measured is the page in an opaque origin under the policy it has in the viewer, with the in-page client first. Three things follow. A load the policy refuses is a finding of its kind and no console error: `E1.external` off the machine, else `E1.resource`, read from the network events or, for a fetch, media, a frame, a WebSocket or a form, which the network says nothing of, from the browser's log line (`REFUSED`, linear, since the page picks the URL). The lines the client adds before a page's own are passed over, so an exception is placed in the file on disk. A content URL opens its page without the LAN key, so none is printed. What a hostile page can still do to a check: the 0.16.0 paragraph below, less its last clause: `POST /_note` and `/_decision` are refused by the page's policy now, and 127.0.0.1 is reachable by navigation (a GET), by preconnect and by TURN over TCP alone (the review below).

### 0.20.0 review, 2026-11-25 — the previous version, sealed

E6 opened an artifact's `.versions/<slug>/v<N-1>.html` from `file://`, with no policy and no sandbox, so the script of a version nobody looks at ran during `dk check` and reached every loopback service. Its bytes are now shown as the server would send the page: `Fetch.fulfillRequest` answers a static content URL of the server's origin with the page's policy (no approved host: a check loads none) and the client first. The tab sits in a browser context of its own whose proxy is the dead one, with `<-loopback>` in the bypass list, and which may save no file (a mutant without that last call survives: Chrome 158 saves nothing from such a context anyway).

Measured in Chrome 158.0.8127.36, one run each, a raw listener on 127.0.0.1 beside a page that tries a POST, a beacon, a WebSocket, an EventSource, an image, a form, a frame, a prefetch, a preconnect, a worker's fetch, TURN over TCP and a navigation. From `file://`: 8 HTTP requests, the navigation's GET and the TURN bytes. Under the policy alone: the navigation's GET, the TURN bytes and 3 empty connections (2 with no navigation), as a preconnect makes. Policy and sealed context: no connection. So a page under check, which has the policy alone, reaches loopback by navigation, preconnect and TURN. Misses: an artifact three folders deep or more loads no file of its own folder in its previous version. Red: `FAIL: a previous version reached a service of this machine: b'POST /post HTTP/1.1' …`, and `FAIL: a version drawn by its script, under the page's policy, should look like the next one`.

`find_browser`, `start_server` and `exit_on_signals` are the one copy for this script, note-shot.py and the harnesses' browser_lib.py; results.json is written through `isolate.replace_file`.

### 0.16.0, 2026-11-13 — why the DevTools pipe, and what the runner adds

**Not the CLI screenshot.** The design was to launch the browser per width as `dk notes --shot` does. Measured on Chrome 157 (`--headless=new`, 2026-11-13): `--window-size=375,812` gave `innerWidth` 500 and `innerHeight` 725, while the PNG came out 375×812; `750,1624` with a device scale factor of 2 gave 750; `--screen-info` changed nothing. New headless clamps a window to 500 px wide, so a 375 px check would have measured a 500 px layout and drawn a 375 px picture of it. (`dk snapshot --device mobile`, which asks for 390 px on that path, lays out at 500 px for the same reason; not changed here.) The runner therefore drives one browser over `--remote-debugging-pipe` with `Emulation.setDeviceMetricsOverride`, python3 stdlib only, the way `snapshot.sh`'s signed-in path already does, so no requirement is added. Three widths of a plain page took 0.6 to 0.8 s.

**Guards.** The browser is the one `board-export.sh --which` finds; its sandbox stays on unless the user is root or sets `DESIGN_KIT_BROWSER_NO_SANDBOX=1` (the `--shot` rule); a throwaway profile; `--proxy-server=http://127.0.0.1:9` and `--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1`, so every request but loopback fails and nothing leaves the machine (an IP literal included, measured). The run stops at 60 s, a page's load event at 10 s, the check at 15 s, and `check.js` must appear within 5 s of `load`. A page that hangs, or never runs the check, does the same at every width, so the first such width is one finding (`E1.no-report`) or a `not checked:` line and the rest are skipped: an infinite loop took 45.3 s across three widths before, 10.5 s after; a page with no `</body>` 39.4 s before (it got no check at all), 0.6 s after the server learned to append the tag. SIGTERM, SIGINT and SIGHUP raise, so the browser is closed and its profile removed on the way out; a browser that ignores `Browser.close` for 10 s is killed by process group. The harness asserts no browser with a `dk-check-` profile is left.

**E1 from the browser.** `Runtime.exceptionThrown`, `Runtime.consoleAPICalled` (error, assert), `Log.entryAdded` errors other than network and JavaScript (those duplicate the two above and the network events; this keeps CSP and mixed-content errors), `Network.responseReceived` at 400 and over, and `Network.loadingFailed`: a URL off this origin is `E1.external`, anything else `E1.resource`. Enabled before navigation, so an error in the first inline script is caught, which the in-page capture `note.js` uses cannot do. `/favicon.ico`, the check's own routes and cancelled requests are ignored. Red, in a scratch copy with this collection returning nothing: `FAIL: e1-image: wanted exit 1 and [E1.resource 375,768,1280], got exit 0 and []`, and the same for `e1-console`, `e1-exception` and `e1-external`. An image at an IP literal (`http://93.184.216.34/`) and one at a name both came back `E1.external` under these flags (2026-11-13).

**Merging and output.** Findings from every width are merged on (check, selector, text); a merged finding keeps the first width's detail and lists every width in `widths`. Each is printed through `serve.show`, the escaping `dk notes` uses: the harness posts an ESC, a U+202E and a newline through `console.error` and asserts one escaped line. The posted rows are taken out of `.checks/inbox.jsonl` under its lock; rows of other runs younger than an hour stay.

**E6, best effort.** Built: the widest width (on a board, each artboard) is compared with the previous shot of the same page, `dk review`'s comparison (the union canvas filled white, a pixel changed when a channel moves by more than 10), giving the share and the bounding box with Pillow, and "changed" or "same pixels" without it. The previous shot is the last check's when the file's sha256 changed since (the current shots move to `prev-*.png`); "byte-identical to the last check's" when it did not; for an artifact never checked before, its previous bundled version, `.versions/<slug>/v<N-1>.html`, rendered from `file://` at the same size; else "nothing to compare". Decks and boards keep no versions, so they compare with the last check only. Misses: a deck's later slides; anything below 6000 px; an animation still running at the shot reads as change.

**Board twins.** When two artboards of the same size render to identical pixels (Pillow) or identical PNG bytes, the second is `E4.identical`. Cheap, since the shots exist; it does not catch two artboards that differ only in a word.

**Real run, 2026-11-13.** An artifact page in the shell (blockers, build, rollout cards, a burn-down image, a footnote) bundled with `dk bundle`, with four defects: an image file that does not exist, a 71-character sha256 checksum in a `<code>`, lorem ipsum in one card, a footnote in `#a9a7a0`. `dk check` found exactly those, in 0.69 s wall: `E1.resource` (HTTP 404) at all widths, `E2.overflow` at 375 and 768 (the grid's two columns are too narrow for the checksum at 768 too), `E3.color-contrast` at 2.32:1, `E4.lorem`. A first pass of that page used a hyphenated file path instead of the checksum, and it wrapped at the hyphens, so no overflow was reported, correctly; the same pass flagged the shell's own `.pill.warn` at 4.1:1, which is why the shell's `--warn` changed. The fix moved the checksum into a `<pre>`, and the second run caught what that broke: `E3.scrollable-region-focusable`, a sideways-scrolling block no keyboard can reach. With the checksum wrapping instead, the third run was clean (exit 0, 0.71 s) and E6 said 4.12% of pixels changed inside x 88–1192, y 182–743 at 1280 px. The 375 px PNG of the first run shows the checksum running off the Build card's right edge, the broken-image icon with its alt text, the pale footnote and the lorem card. Repeated on the final code with the wrapping fix straight away: the same four findings in 0.73 s, then clean in 0.71 s, E6 4.57%.

### 0.16.0, 2026-11-13 — review fixes: an isolated world, JSON-only output, one deadline

A review of the uncommitted M3 tree listed defects; each was reproduced first, then fixed, the harness case red before and green after (red runs: the new `check.test.sh` against a copy of the unfixed tree with `fail` made non-fatal).

**The check moved out of the page's reach (M9, H2, M1, M10).** check.js was imported into the page itself and posted to `POST /_check`; a page script could preset `window.__designKitCheck` so check.js never ran, post its own findings with the run id from its URL, and render-check.py took the last inbox row for that id. Red: a fixture doing both printed `FAIL: forged: wanted exit 1 and [E4.lorem 375,768,1280], got exit 1 and [Trust-this-page 375,768,1280]`; a preset `Promise.resolve(1)` and a replaced `Math.max` each ended in a traceback and exit 1, which dk.sh logs as ok. Now, after `load`, the runner calls `Page.createIsolatedWorld` on the page's frame, evaluates `vendor/axe-core/axe.min.js` and then check.js there, and takes check.js's completion value over DevTools; `HEIGHT_JS` runs in that world too. Measured on Chrome 157 before building it: a page's prototype override of `getBoundingClientRect` and its globals are invisible in the isolated world, DOM `error` events of failed elements reach a listener there, and console calls and script errors do not (they come from `Runtime.*` events, as E1 already did). `take()` keeps only named fields of a dict answer and ids matching `E[1-4](\.[a-z][a-z0-9-]*)?`; anything else is "not checked". No route serves the check or takes findings any more, so a server from before 0.16.0 checks as well: red `FAIL: clean: wanted exit 0 and [], got exit 4` ("the check script never ran (… Content-Security-Policy …)") against a stand-in old server. `main()` is wrapped: an unexpected exception exits 4 naming only its type, never 1 and never page text.

**Every printed line is one JSON object (H2).** The `skipped:` lines carried page-posted strings and the `summary:` line the page's path and the prefix of any posted id, as prose under the tool's voice. Notes are now `{"note", "at", "text"}` (`change`, `not checked`, `skipped`, `dropped`, `capped`, `shot`) and the summary `{"summary": {...}}`, all through `serve.show`. Red: `FAIL: a line dk check printed is not one JSON object`.

**Bounds on what the page names (M2, M3, L4).** Board metas: ids of 1 to 3 digits (a 300-digit one is ignored), widths clamped to 240-3840 and heights to 100-6000, and `open()` inside the per-job try. Red: `FAIL: a board with a huge width and a 300-digit id: want exit 0, artboard-1 only, got 4` with the sandbox hint. The previous-version slug must be one plain name (`[A-Za-z0-9][A-Za-z0-9._-]*`) and the file's realpath must sit under the page's `.versions/`: red `FAIL: a version slug climbing out of .versions/ was followed`. Artboards past the eighth and slides past the sixtieth are a note, not silence (red, both).

**The browser (M4, M5, M6, M7, L1, L3, L11, L13).** The first command is `Browser.setDownloadBehavior {deny}`: red `FAIL: a page-started download was saved: …/home/Downloads/dk-planted.txt` (HOME pointed at the harness's temp dir). A `Page.javascriptDialogOpening` is accepted in `read()` (`call()` now matches its own id, since the answer to the dialog is sent from inside a read): red `FAIL: m6-alert: wanted exit 0 and [], got exit 1 and [E1.no-report 375]` after 10 s. Only the events E1 reads are kept, at most 400 per page with the rest counted, request URLs in a separate map, a closed page's events dropped; browser findings stop at 10 per id, text 200 and detail 300 characters, the rest a `dropped` note: red `FAIL: a console flood: 300 lines, longest 4127, dropped []`. One absolute deadline goes into every read (close calls excepted): timed by hand on a page that spends 9 s before `load` and 14 s after, 69.9 s before, 60.1 s after with "not checked: the 60 s limit ran out" for the last width; `CHECK_S` now covers world, axe and check together (a separate 10 s on `createIsolatedWorld` read a busy page as a failed browser). The profile goes when `Popen` raises: red `FAIL: a browser that cannot start: want exit 4 and no profile left`. The sandbox hint is printed only when the browser never answered a command, worded as a question for the user; red on both fake browsers. Turning the sandbox off is said on stderr: red. WebRTC: `--force-webrtc-ip-handling-policy` had no effect on Chrome 157 (4 STUN packets reached a loopback listener with it), `--webrtc-ip-handling-policy=disable_non_proxied_udp` stopped them (0); red `FAIL: WebRTC: 1 UDP packet(s) reached a STUN address the page named`.

**Results (L2, L9).** The stored mtime is the one `fstat` gives with the bytes read: red `FAIL: a page edited during its check reads as unchanged`. Shots folders and `results.json` entries of pages no longer under the docroot are removed at each run: red `FAIL: a deleted page's shots or result were kept`. A symlinked `.checks` exits 4, nothing written (was a traceback, exit 1).

**The artifact shell in dark mode (N1).** Measured: ok, warn and bad on `#151514` / `#1f1f1d` were 3.44/3.10, 3.29/2.97 and 2.80/2.53:1. Dark values `#5fc48f`, `#e0a43c`, `#f2847c` give 8.51/7.69, 8.31/7.50 and 7.28/6.58. The harness builds a page from the shell with its dark block forced on and runs `dk check`: red `FAIL: n1-dark: wanted exit 0 and [], got exit 1 and [E3.color-contrast 375`.

**What a hostile page can still do.** Its script runs while it is measured: change the DOM it is measured on, detect a headless browser, keep the main thread busy (a width reads not checked), log errors, open dialogs, and reach any loopback service, `POST /_note` and `/_decision` of this server included. It can no longer read, replace or answer for the check, nor write a result.

### 0.20.2, 2026-11-26 — two fixtures of check.test.sh that could not fire

`m1-answer` set `window.__designKitCheck`, and `forged` posted to `/_check` when `_check` was in its address. Since 0.16.0 the check runs in an isolated world, reads no such global, puts no `_check` in the address, and `POST /_check` answers 501, so both passed whatever the code did. They are removed. That a page cannot answer for the check rests on `m1-max` here (a page that replaces `Math.max`) and on `dk.test.sh`'s page that answers for the DOM; the threat model's row says so. (Relayed.)

### 0.21.0, 2026-11-27 — widths by themes

The render set is widths x themes (spec rows 17 and 47, the owner's accepted default 2026-11-26 and "All A" 2026-11-27). No flags: 390, 768 and 1280 px light, 390 and 1280 px dark, labelled `390`, `768`, `1280`, `390-dark`, `1280-dark`. `--themes` renders every width (given, else 390, 768, 1280) in each theme asked, `--widths` alone renders light, and more than 6 renders exits 2 naming the count, before the page, the browser or the server is looked at. A board renders each artboard light unless `--themes` asks. 390 replaces 375, as row 17 says. Each finding carries the labels it was seen at, so a finding inside `@media (prefers-color-scheme: dark)` names the dark labels only.

Dark is `Emulation.setEmulatedMedia` with `prefers-color-scheme` set per tab before the page loads. On this machine's Chrome (2026-11-27), on a tab made by `Chrome.open`, it turned `matchMedia('(prefers-color-scheme: dark)').matches` from false to true. A page's own theme switch (a class, a stored choice) is never pressed. `Chrome.open` emulates only when it is given a theme, so browser_lib.py and note-shot.py keep the browser's own scheme.

The board twin compare stays inside one theme. An artboard and its own dark render have the same size, and on a board with no dark styles (board-build.py has none) the same pixels. Without the theme in the comparison they read as two identical directions. Measured 2026-11-28: a copy without it printed a second `E4.identical`, "artboards 1 and 1 render the same", on the harness's board. The stored `widths` in results.json list each width once, so a default run stores `[390, 768, 1280]`, and serve.py's `/_checks`, which keeps 8, reads it unchanged. E6 compares the widest light render, or the widest dark one when only dark is asked. A live rebuild stamped `v<M>+` compares with vM, a plain `v<N>` with v(N-1), and `v0+` and `v1` with nothing.

Time: the five default renders of the clean page took 0.9 s in check.test.sh here (Chrome 158.0.8127.36, 2026-11-28); the three renders before took 0.6 s. CI's design-kit step prints the same `ok: the five default renders finish inside 60 s (<seconds> s)` line; that number is not recorded here yet. `TOTAL_S`, `LOAD_S` and `CHECK_S` are unchanged. Red, on the code before the change (2026-11-28, a copy that kept going past the first FAIL): `FAIL: 8 renders should be refused naming the count`, `FAIL: clean summary: … "at": ["375", "768", "1280"]`, `FAIL: clean: wanted exit 0 and [], got exit 2 and []` for each `--themes` run, `FAIL: dark-only: wanted exit 1 and [E3.color-contrast 390,1280], got exit 0 and []`, `FAIL: a live rebuild stamped v1+ should compare with v1: 1280 px|nothing to compare …` and `FAIL: a board with --themes dark`.

### A killed browser's singleton folder (2026-12-08, 0.24.4)

- **What.** Chrome keeps the folder of its singleton socket in its TMPDIR: `com.google.Chrome.XXXXXX`, holding `SingletonSocket` and `SingletonCookie`, named by the `SingletonSocket` link in the profile. It removes that folder on a clean exit only (taskmaster's § plugins/taskmaster/scripts/preview-check.sh, "A killed browser's singleton folder", has CI's sighting). `Chrome.close()` kills the group of a browser that neither answers `Browser.close` in 5 s nor exits in the next 10 s, and then removed the profile alone, so the folder stayed. Raised by the built-in review of taskmaster's fix in #343 as pre-existing here.
- **Fix.** Once the browser has ended (`proc.returncode` set), `close()` calls `leftover()`, a copy of preview-check.sh's. It reads the profile's link and goes on only for an absolute path whose last part is `SingletonSocket`. It unlinks those two entries and `rmdir`s the folder, so a folder that holds anything else stays. A browser still alive 2 s after the kill keeps its folder. Every caller of `close()` gets it: `dk check`, note-shot.py, page-export.py's `ExportChrome` (page and board export), the harnesses' browser_lib.py and diagram-render.py's graceful close. diagram-render.py's `_stop` keeps its own removal (an `rmtree` of the folder when its parent is the temp dir), which runs on both its paths: on the graceful one, `Chrome.leftover()` inside `close()` runs first and `_stop`'s `rmtree` after it.
- **Measured.** Chrome 158.0.8127.107, 2026-12-08, one run each. A `dk check` of a page that never loads, its browser stopped (SIGSTOP), then the driver sent TERM: exit 4 after 20,037 ms, and TMPDIR then held `com.google.Chrome.oPf3NV`. With the fix: 20,041 ms, TMPDIR empty. The 20 s are the job's `Target.closeTarget` (5 s), `Browser.close` (5 s) and the 10 s wait.
- **Case.** check.test.sh's "killed: its singleton folder" (§ plugins/design-kit/scripts/__tests__/check.test.sh).

### Signals held, writes with a deadline, an absolute TMPDIR (2026-12-09, 0.24.7)

- **What.** Three gaps the independent review of #346 left as pre-existing (backlog L346-8, L346-4). The handler of `exit_on_signals()` stayed armed while `close()` ran, so a TERM or INT then raised `SystemExit` inside the close and skipped the wait, the group kill, `leftover()` and the profile's removal; a signal between `Popen` and the assignment of `self.proc` left the browser running in its own session with nothing to kill it. `send()` wrote with a blocking `os.write`: once a browser stopped reading (stopped, or its main thread hung) and the 64 KiB pipe filled, the driver waited in the write for good, since only reads had a deadline; axe-core's evaluate alone is about 500 KB. And Chrome links its profile's `SingletonSocket` into TMPDIR as given, so under a relative TMPDIR the link is relative, `leftover()`'s `isabs` guard skips it and the folder stays: real Chrome 158 under `TMPDIR=rel` wrote `rel/com.google.Chrome.19We6a/SingletonSocket` and the folder stayed (probe, 2026-12-09).
- **Fix.** The handler raises once (`_STOPPING`); a later signal is ignored. `signals_held()` blocks SIGTERM, SIGHUP and SIGINT with `pthread_sigmask`, whatever handler is set (artifact-bundle.py's, under diagram-render), around the `Popen` and the closing of the child's pipe ends in `Chrome.__init__`, and for the whole of `close()`; the child unblocks them in `preexec_fn`. A signal that came meanwhile is handled as the block ends: in `__init__` it raises inside the `try`, whose `except` runs `close(grace=0)` (the group killed at once, reaped, `leftover()`, the profile removed); after `close()` it raises once the cleanup is done. `close()` runs once (`closed`) and closes each pipe end once, set to `None`, so a second call closes no fd number a later file took. The command pipe's write end is non-blocking and `send()` waits for room in `select()` up to a deadline: the call's (`call()` now computes it before the send), the read's for the dialog and Fetch answers `read()` sends, else `call_s` from now within the run's; past it, `TimeoutError`, which every caller already reads as a browser that did not answer. The browser starts with TMPDIR made absolute (`browser_env()`), so its link is absolute; the guard stays, since a relative link would be read against this process's directory, not the browser's.
- **leftover().** `Chrome.leftover()` is now the module-level `leftover(profile)`, byte-identical to snapshot.sh's and taskmaster's preview-check.sh's. A comment line in each names the other two, and check.test.sh fails when they differ (backlog L346-5). Not merged into one file: WP21 may move this code (the brief's pick).
- **Cases (check.test.sh, stand-in browsers, no Chrome needed).** Each was red with its part reverted in a scratch copy and is green with the fix (2026-12-09): "a second signal during close()" red with 0.24.6's render-check.py (`got 4, [com.google.Chrome.standin104021 …`: the folder and the profile left); "a signal during a close no signal began" red with `close()`'s block alone reverted (the folder left); "a signal as the browser starts" red with `__init__`'s block alone reverted (`eof 1`: the browser outlived the driver and read its pipe's end); "a relative TMPDIR" red with `browser_env()` reverted (`[com.google.Chrome.standin4126645]`); "a browser that stops reading" red with the write left blocking (`exit 142`, the case's 20 s alarm). With both the once-only handler and the block, the second-signal case passes when either one is reverted alone: the two cover the same window there.
- **Residual.** A second signal in the few statements between the first `SystemExit` and `close()`'s block is held off by the once-only handler alone; no case can time a signal into a window of a few bytecodes. A caller whose own handler raises on every signal (artifact-bundle.py) still gets a raise per signal outside the two blocks. SIGKILL. A browser killed before it made its link keeps its folder. macOS not run (`pthread_sigmask` exists there).

### Review round 1 (PR #358, 2026-12-09) — Stalled, one cut command, the read's deadline, close's order

- **A write timeout is the browser's failure, not the page's.** It raised `TimeoutError`, which the check block reads as a page that kept the browser busy: `E1.no-report` and exit 1 against a page that may be fine. A browser process stops reading its pipe only when it is stopped or hung, which no page script does (the page runs in a renderer). The write now raises `Stalled`, an `OSError` like a closed pipe, so every caller's browser-failed path takes it: `dk check` "the browser failed", not checked (exit 4).
- **One cut command.** A write that timed out part-way left half a JSON message in the pipe, and the next command (`Target.closeTarget`, `Browser.close`) was glued to it and never answered. `send()` now raises at once after a write the browser took part of, so `close()` goes to its wait and kill without a 5 s wait for an answer that cannot come.
- **The read's deadline.** `send()` with no deadline used `call_s` from now within the run's: past the run's deadline, inside `close()`, it raised at once, and page-export.py's `ExportChrome.read`, which answers `Fetch.requestPaused` with a bare `send()`, then cut `close(STOP_S)`'s wait for `Browser.close` short. `read()` records its deadline and a bare `send()` keeps to it.
- **Write first.** `write_by()` tries the write and waits in `select()` only on `EAGAIN`, so a send whose deadline just passed still writes into a pipe with room.
- **close()'s order.** `closed` was set before the signals were held, so a first TERM in between left `closed` set and no close done; both now happen inside the held block. `close()` takes `reap`, the wait after the kill, for diagram-render's `STOP_S`.
- **One shared block.** `Stalled`, `write_by()`, `browser_env()` and `leftover()` sit together under one comment line naming the three copies, byte-identical in snapshot.sh and taskmaster's preview-check.sh; check.test.sh and taskmaster's preview.test.sh each compare all three, so an edit to any copy fails both plugins' harnesses (the architecture review's point: only design-kit's checked before).
- **Left.** The helpers stay in this module rather than a module of their own with no import side effects (architecture review, medium): WP21 may move this code, and the brief kept the copies apart until then.

### Round 2 (PR #358, the coordinator's review, 2026-12-09) — start(), a scoped deadline, the once-only rule recorded

- **start().** The browser was launched inside `Chrome.__init__`, so a first signal between its return and the caller's `try` (render-check.py's `main()` built it before its `try`; diagram-render.py's `render()` inside it, but after the assignment's bytecodes) raised with no `close()` to come: the profile stayed and the browser ran until its pipe closed. `Chrome(…, start=False)` builds the driver only; `start()`, called first inside the `try` whose `finally` closes it, launches the browser with the signals held, as before. `close()` copes with a driver never started. The default `start=True` keeps note-shot.py, page-export.py and the harnesses' browser_lib.py as they were: they are outside this PR's files, so their gap is named in the CHANGELOG's "Not covered". Case: check.test.sh "a signal as the browser's launch returns" patches `start` (or `__init__` on a driver without `start`) to send TERM as it returns and runs `main()`: red on round 1's render-check.py (`eof 1, [dk-check-7mg8xrpw]`), green now.
- **The deadline of the call or wait under way.** Round 1 had `read()` record its deadline for a bare `send()`, and nothing cleared it, so a `send()` made after a call whose deadline had passed raised `Stalled` at once (review medium). `call()` and `wait_for()` now set `until` for as long as they run and put back what was there; outside them a bare `send()` takes `call_s` from now within the run's, and page-export.py's `ExportChrome.read`, which sends inside a call, still keeps to that call's deadline. Case: a call answered, a second that times out at 0.3 s against a stand-in that reads again 1.5 s later, then a 300 KB `send()`: it gets through; red with the old rule (`stalled: the browser took 5158 of a command's 300070 bytes in time`).
- **The once-only handler is recorded, not gated.** Round 1's CHANGELOG called "a second signal is ignored" a gate; no case goes red with `_STOPPING` alone reverted. A new case sends INT and TERM together as the browser starts: both wait in `start()`'s held block and are handled before its cleanup begins, so it passed with the rule reverted too (2026-12-09). The rule's own window, a second signal between the first one's raise and a close's held block, is a few bytecodes no case can time. The CHANGELOG now says so.

### A killed browser's temp files (2026-12-10, 0.24.8)

`browser_env()` takes the profile now and gives the browser that folder as its TMPDIR, so the temp files a killed Chrome leaves go with it; rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/preview-check.sh, "A killed browser's temp files", has the cause, the path limit and the residual. The three copies stay byte-identical. The stand-in of export-lib.sh leaves such a file, which turns check.test.sh's "a second signal during close()" and those after it red with the fix reverted; "a deep TMPDIR" holds the long path.

## plugins/design-kit/scripts/site-check.py

### unreleased, 2026-12-21 — one run for the whole site

**Why it exists.** The acme review (`.cc-artifacts/acme-review-2026-12-21/REVIEW.md` R6 and `miner-6.md` §6, gitignored) found a 26-hour marketing-site build spending about 160 Browser-pane screenshot calls and four compactions checking pages one screenshot at a time, and comparing the port with its preview rather than asking whether each page was sound. The competing build checked 14 pages at 11 widths in one script with assertions and looked at tiled sheets. `dk check --site <url>` is that script: a crawl, assertions per page and width, one contact sheet per page, a summary of failures only.

**Shape.** Python, driving Chromium through render-check.py's `Chrome` (the DevTools pipe, the sandbox rule, the throwaway profile and its cleanup, dialogs accepted, downloads denied, the console, exception and network events it keeps), so Chromium needs no Playwright. One difference on purpose: `NO_NETWORK` is emptied for this run, so a site loads its fonts and CDNs as a visitor's browser does; `dk check <page>` keeps its seal. The crawl is breadth-first from the base URL over the same-origin `a[href]` site-check.js finds at every width after the page's scripts ran; a URL with a file extension that is not a page (`.pdf`, images, feeds, fonts) is only asked for its status; `--max-pages` (30) caps it and says how many more were found. A same-origin link target the crawl did not measure gets a HEAD (a GET when HEAD is refused) from urllib, 8 at a time, at most 400; an `#anchor` must name an `id` or `a[name]` on its target, read from the browser when the target was measured and from its HTML otherwise; `#` and `#top` are skipped. A failure is merged per page on its kind and key and lists every width (and engine) it was seen at; an overflow is keyed by its widest element. Console errors are `console.error`/`assert` and the browser's own error lines; its network lines are left to the request check, which counts same-origin 4xx/5xx only.

**Sheets without Pillow or ffmpeg.** film.py's ffmpeg `tile` was the suggested reuse; it was not used, because the run needs a browser anyway and ffmpeg is not on every machine. The same browser draws the sheet: a file:// page of clipped `<img>` slices of the raw captures, captured at its own size, the raw PNGs removed after. Each capture (up to 16000 px tall, up to twice the viewport wide when the page scrolls sideways, with a red line at the viewport's edge) is cut into slices of the band's height laid left to right, at the largest scale up to 1 that fits 1560 px across: a band 1000 px tall for one engine, 1500 for several. Read back on 2026-12-21: v2's home (4,000 to 5,100 px tall) at about 0.28, headings, sections and controls legible; v1's tallest guide (14,236 px at 390) at about 0.15, headings and blocks legible, body text not. A sheet is for layout, not copy.

**Exits.** 0 clean, 1 failures, 2 not fully measured: no browser, the site did not answer, bad arguments, a first redirect to another host, the browser failed or the run's hour ran out with nothing found. A run that stopped partway and found failures exits 1; its notes say what was not measured. A signal exits 2 (render-check's handler raises 4, read here as not measured). The skills say "exit 2: not fully measured; read the notes" (review round 2: they said nothing was measured).

**Real runs, 2026-12-21** (this machine's Google Chrome, one tab at a time). The test fixture, 4 pages at 2 widths: 10 s. acme-website-v2 on its dev server (`127.0.0.1:4321`): 14 pages x 1440, 768, 390 in 75 s, exit 0, no failure. acme-website (v1) on its dev server (`127.0.0.1:4502`): 18 pages x 3 widths in 144 s, exit 1, 4 failures: on `/`, axe `color-contrast` (serious) on 15 elements, the faded "What happens when you push" steps (`.x-step` h3 and p), at every width; `scrollable-region-focusable` on a code `pre` of `/guides/migrate-from-heroku` at every width, and of `migrate-from-replit` (2) and `migrate-from-vercel` (1) at 390 only. With NODE_PATH at a local Playwright 1.64.0 whose Firefox was installed, Firefox found the fixture's overflow and console error as Chromium did; WebKit could not start here (`libevent-2.1.so.7` missing), which the run said in one note. Red: the harness's site case against the committed scripts printed `FAIL: site: want exit 1 naming the overflow at 390 px on /plans.html and the console error on /status.html, and nothing else; got exit 2: … unrecognized arguments: --site`.

**Limits.** One tab at a time: about 2.5 s per page and width on a dev server. No cookies, so a page behind a sign-in is measured as whatever the server sends a visitor; every same-origin link is followed with a GET, a logout or delete link included: with no session a logout does nothing, but a GET that changes data without one still runs. `/` and `/index.html` are two pages. Output goes to `$DK/.checks/site-<timestamp>/` unless `--out` names a folder. The first cut wrote to `$DK/checks/`, which the preview server serves and whose files count in its reload digest; a dot folder is neither. `.checks` comes from serve.py's `checks_dir`, as `dk check <page>`'s results do: made 0700 when missing, and a symlink or non-folder there is exit 2 with nothing written. Run 2026-12-21 on a one-page fixture: the default run wrote `index.png`, `report.json` and `summary.txt` under `.checks/site-<ts>/` (mode 700), the preview server answered 404 for that `report.json`, and a symlinked `.checks` exited 2 with its target left empty. The Firefox and WebKit runs evaluate in the page's own world (site-engines.mjs).

**Review fixes, 2026-12-21.** (1) Past the run's deadline, `other_engines` kept nothing: `out = ""` dropped the Firefox and WebKit records already printed, and a KILL to node's group skipped Playwright's cleanup while missing its browsers, which Playwright starts `detached`, each in a group of its own. Now the records printed before the deadline are kept (`TimeoutExpired.output`), node's group gets a TERM and, 5 s later, a KILL, and a note says the engines stopped at the limit. Records printed after the TERM are dropped: playwright-core 1.57.0's TERM handler (`processLauncher.js`, `sigtermHandler`) closes the browsers without exiting, so the page in flight reports the closed browser as its error, which would read as a load failure. A browser still open after the KILL is left running. Proven by hand, not in a harness, since the wait has a 60 s floor: a stand-in `node` printing one record and then sleeping, with the floor patched to 2 s. The old code returned no record and no note; the new one returned the record and the note, the stand-in got the TERM, and one ignoring TERM was killed 5 s later. Round 2 (4) below puts this in check.test.sh. (2) Links were kept only on the `--site` origin, while site-check.js reports them on the origin the page landed on, so a root redirecting to another origin (http to https, bare to www) gave one page and a clean exit 0. The first urllib fetch now returns its final URL; another origin there becomes the base and origin before the crawl, and a note says so. Misses: a redirect by script or meta refresh to another origin still crawls one page.

**Review fixes, round 2, 2026-12-21.** Each red below is check.test.sh's site block run alone (its setup lines and the site cases) against a copy of the plugin with that one fix undone; the working tree passed the same block in 53 s.

- **A redirect to another host.** The first redirect was adopted whatever origin it reached, though the comment promised http to https and bare to www. A preview that redirects to a sign-in host (vercel.com/login, a Cloudflare Access page) was crawled there and could exit 0. Now a redirect is followed only when the host matches apart from a leading `www.`; the scheme and port may change. Another host exits 2 before any output folder, naming the host it landed on. Red, the host test removed (127.0.0.1 to localhost on the same port): `FAIL: site: a root redirecting to another host: want exit 2 naming localhost and no output folder; got exit 1: site-check http://localhost:37871/: 4 pages x 390 px (chromium), 2 failures on 2 pages, 5 s`. Misses: a sign-in page on the same host (`/login`), measured as a page.
- **--pages after the redirect.** `--pages` was resolved against the `--site` base before the redirect was seen, so explicit pages kept the old origin: each navigation went through the redirect and report.json named the old URLs. The list is parsed first (an empty one is still exit 2 before any browser), then resolved against the base the redirect landed on; a full URL on the old origin is refused by name. Red with HEAD's site-check.py: `FAIL: site: --pages through a redirected root: want exit 1 and the one page at http://127.0.0.1:44297/plans.html in report.json; got exit 1`.
- **The run's own limit, named.** A TimeoutError past the run's deadline read "the browser failed (the 60 s limit ran out)": render-check's message names its own `TOTAL_S`. `rc.TOTAL_S = RUN_S` makes every deadline message name this run's limit (a late sheet's "no sheet for /: the 15 s limit ran out" too). The crawl's catch now says "the run's N s limit ran out" when the deadline has passed. A second note says the Playwright engines found were not checked, since they run after Chromium. Red, that branch disabled: `FAIL: site: a run whose limit runs out in Chromium: want exit 2, the run's 4 s limit named, firefox unchecked and never started; got exit 2`.
- **TERM then KILL, in the harness.** `DESIGN_KIT_SITE_RUN_S` (a positive whole number; anything else means 3600) shortens the run. The crawl's 120 s reserve and the engines' 60 s floor are now `RUN_S / 30` and `RUN_S / 60`, capped at 120 and 60, so the default run is unchanged. A stand-in `node` on PATH answers `--which` with Firefox. On `--run` it prints one record for the first page, logs the TERM it gets and loops on. With a 15 s run the record is reported (`FAIL / load [firefox 390]`), the note names firefox, and the stand-in is gone 4.5 to 7 s after its TERM. The engines' note names the engines found, where it said "Firefox and WebKit" when one ran. Red, `out = ""` restored: `FAIL: site: a Firefox run past the run's limit: want exit 1 with its record kept, a note, a TERM, then the stand-in gone 4500 to 7000 ms later (got 5008 ms, left: []); got exit 0`. Misses: a real Playwright's TERM handler; a browser Playwright started in a group of its own, still left running after the KILL.

- **Round 3, 2026-12-21.** A Firefox or WebKit run stopped by the run's limit with no failure in the kept records exited 0, against the promised 2. `other_engines` now returns `(runs, cut)` and the exit is 2 when `cut` is set; `broke` stays unused for it, since it drops the contact sheets. Red, check.test.sh's new no-error stand-in case: `FAIL: site: a Firefox run cut by the run's limit with no failure kept: want exit 2 and no FAIL line; got exit 0`. The first case now asserts `note: no sheet for /: the 15 s limit ran out`; red with `rc.TOTAL_S = RUN_S` commented out: the first case's FAIL line, the note saying 60 s. A queue that breaks before any page was measured (Chromium up within ~0.13 s of the limit) now adds the "not checked" note too; that timing was not forced in a test.

## plugins/design-kit/scripts/site-check.js

### unreleased, 2026-12-21 — a probe of its own, not check.js

check.js is built for one designed page: E1 to E4 over a 4000-element walk, overlap, clipping and content heuristics, and axe-core with every rule plus WCAG 2.2's target size. The site check asks for named assertions: exactly one h1 (one with a layout box, so a `display: none` copy does not count), axe-core limited to the `wcag2a`, `wcag2aa`, `wcag21a` and `wcag21aa` tags at serious or critical, and sideways overflow with the elements that cause it. check.js's E2.overflow lists the first few escapees in document order; this lists the outermost elements past the right edge, widest first, skipping fixed boxes and those inside an ancestor whose `overflow-x` is not visible. Sideways means the root does not clip `overflow-x` and the scrolling element's `scrollWidth` passes its `clientWidth` by more than 1 px. Before measuring, it scrolls in steps of 80% of the viewport every 100 ms (at most 120 steps), waits 400 ms at the bottom, returns to the top and waits 700 ms, so reveal-on-scroll content and lazy images are shown when measured and drawn. Misses: a page scrolled inside its own container; scroll-scrubbed animations, read back at the top; content a root's `overflow-x: hidden` cuts off (`dk check <page>`'s E2.wide sees that).

## plugins/design-kit/scripts/site-engines.mjs

### unreleased, 2026-12-21 — Firefox and WebKit when they are there

Playwright resolves as chromium.mjs's `loadPlaywright` resolves it (the project, its parents, NODE_PATH); an engine counts when its `executablePath()` exists, so a Playwright whose browsers are not installed is said once, with the install command, and nothing is installed. A browser that does not start is one note naming the browser's own `[err]` line (Playwright's first line, "Target page, context or browser has been closed", says nothing). Measured 2026-12-21 with Playwright 1.64.0 and its Firefox: the fixture's overflow at 390 px and its console error, the same as Chromium; WebKit untested, it could not start on this machine. Playwright's `page.evaluate` runs axe-core and the probe in the page's main world, so a page's script can see and replace them there, which the Chromium path's isolated world prevents.

## plugins/design-kit/scripts/__tests__/board-file-pick.test.sh

### unreleased, 2026-12-21 — a pick on a board opened as a file

**What shipped.** A board opened from `file://` has no server to send a pick to. Pressing "Pick this" there showed "Picked <title>" and sent nothing, seen in a 2026-12-19 session: the acme v1 build, where the served board rendered blank in the desktop app's Browser pane and was reopened from its file (`.cc-artifacts/acme-review-2026-12-21/REVIEW.md` R3, chunk-2 L993 and L1011, gitignored). The fix in board-shell.html: off http(s), a pick copies the board's prompt (the "Copy edits as prompt" text) and the toast says so and to paste it into the session; a toast now stays up 50 ms per character, at least 1.8 s, so the longer line can be read.

**The test.** board-build.py builds a two-artboard board; browser_lib's headless Chrome opens it as `file://` with `navigator.clipboard.writeText` stubbed to record its text, clicks the first "Pick this" with real mouse events, and needs the toast to say "copied it as a prompt" and the recorded text to start "From the design board". browser_lib's exit 4 (no browser) is a PASS that says nothing ran. Red, 2026-12-21: the same test against HEAD's board-shell.html (in a copy of the plugin) printed `FAIL: a pick on a file:// board should say it copied the pick as a prompt, got toast 'Picked Dense table'`; against the working tree, PASS.

**Misses.** The real system clipboard: the stub records what the page passed, not what a paste gets, and a refused `writeText` goes to `fallback()` (a selected textarea and `execCommand('copy')`), which this test never reaches. A board served over http, whose Send pick path is viewer.test.sh's. Browsers outside Chromium.

## plugins/design-kit/scripts/__tests__/check.test.sh

### Header (2026-12-08, 0.24.4)

The pointer came in as the third comment line. The first line gained the killed browser, and "no browser left running" became "no browser of its own left running" (below).

### A browser killed for not closing (2026-12-08, 0.24.4)

- **What it does.** `render-check.py` runs on a page that logs a line and then loops (`for (;;) {}`), through a wrapper that adds `--enable-logging=stderr` to the real browser. Once that line is in the profile's `browser-stderr`, the job's tab is open. Before that, the job's `Target.closeTarget` is not sent (its tab id is not set yet), so a TERM then takes the 15 s path and fails the floor. The case waits up to 60 s for the line, since a cold browser may take `START_S` (30 s) to its first answer, and fails by name when the line never comes (review fix, 2026-12-08: the wait was 10 s, and its comment had `Browser.close` waiting `START_S`, which it never does: `close()` passes `last=True`). The browser's pid is the one Chrome writes into the profile's `SingletonLock`. It is stopped (SIGSTOP) only when that process's arguments name this run's profile, and then the driver gets TERM.
- **Teeth.** The kill path takes 20 s at least: the job's `Target.closeTarget` (5 s), `Browser.close` (5 s), then `proc.wait(10)`, each on `time.monotonic`. The case asks for 19.5 to 30 s between the TERM and the driver's end, no browser with the run's profile 2 s after, and the folder the link named gone with TMPDIR empty. A browser that closed cleanly would remove its folder itself and end the driver within a second, which fails the floor. Measured: 20,037 and 20,041 ms (§ plugins/design-kit/scripts/render-check.py). Red with render-check.py of 0.24.3: `FAIL: killed: its singleton folder: link '…/tmpd/com.google.Chrome.20s8Iq/SingletonSocket', left behind in TMPDIR: com.google.Chrome.20s8Iq`. Green with the fix, 3 runs in 3.
- **Cleanup.** Before any `fail`, which exits, the case kills what is left of the run's browser. It removes the folder only when the link names `$tmp/tmpd/*/SingletonSocket`. The EXIT trap kills a browser with the run's profile too.
- **Residual.** A browser killed before it made the link; a late end under 30 s for another reason still reads as the kill path.

### Only its own browsers (2026-12-08, 0.24.4)

The last check asked `pgrep` for any process with a `dk-check-` profile on the machine. So it failed while another session ran a design-kit browser: `dk check`, an export, a diagram render or a harness's browser_lib.py. #343's report traced one such failure to another worktree's viewer.test.sh (relayed). It now names the harness's own TMPDIR, `$tmp/tmpd/dk-check-`. Proof, 2026-12-08: a headless Chrome on `--user-data-dir=<another temp dir>/dk-check-other` stayed alive through both runs. check.test.sh of 0.24.3 failed (`FAIL: a browser from dk check is still running: <that browser's pid> …`), and this one passed.

### Stand-in browsers: signals, a stopped reader, a relative TMPDIR, a reaped pid, the copies (2026-12-09, 0.24.7)

- **The stand-in.** A python3 `stand-in` given as `DESIGN_KIT_BROWSER` lays out Chrome's singleton folder in its TMPDIR as given (relative stays relative, as Chrome's does; it goes on when its profile is already gone, as a browser its driver lost would), logs each command, and on its pipe's end writes `eof` and exits. So a stand-in its driver killed never writes `eof`, and one the driver left does once the driver is gone: that is how a case tells a kill from an orphan, and why an interrupted run leaves none. `STAND_IN_MODE` picks a slow close (2 s), one answer and out, or no reading after the first answer; `STAND_IN_TABS=0` answers no tab, so the run fails at once and goes to `close()`. The cases run before the browser check, so they run where no Chrome is (the bash 3.2 container) too.
- **What they drive.** A second signal during `close()`; a first signal during a close no signal began; a signal sent by a `sitecustomize.py` on `PYTHONPATH` right after the browser's `Popen` returns, the one way to land a signal in that window on every run; a relative TMPDIR; a 300 KB command to a browser that stopped reading, under a 20 s alarm; diagram-render's `_stop` with a reaped `Popen` whose `pid` is set to a live group of the harness's own; and the three `leftover()` copies byte for byte, printing SKIP where taskmaster is not beside this plugin. Reds: § plugins/design-kit/scripts/render-check.py and § plugins/design-kit/scripts/diagram-render.py, 2026-12-09 entries; the copies' check was red with one word of snapshot.sh's copy changed.
- **The EXIT trap** kills every process with `--user-data-dir=$tmp/` or the stand-in's path. A TERM to the harness during the second-signal case left no stand-in and no `dk-check-` profile of its own (checked by hand, 2026-12-09).
- **Backlog L346-1.** The killed case's `kill -TERM "$drv"` is `2>/dev/null || true`: under `set -e` a driver already gone ended the run with no named FAIL.

### Review round 1 (PR #358, 2026-12-09)

The comment over the stand-in helpers named a `held <log>` that does not exist (review high, CONFIRMED by a refuter); it now says what `standins` and `standin_clear` do. The two signal cases fail by name when their setup did not happen (no `Page.navigate` or `Browser.close` in the log, or a driver already gone), where they could pass with no signal during the close. The parity check covers the whole shared block; the stopped-reader case catches `rc.Stalled`; the diagram-render case runs the real `Chrome.close()` on an object in a cleanly-closed, reaped state.

### Round 2 (PR #358, 2026-12-09)

- **One stand-in.** The inline `stand-in` and snapshot.test.sh's `stuck-browser` are export-lib.sh's `devtools_stand_in` (§ plugins/design-kit/scripts/__tests__/export-lib.sh), driven by `STAND_IN_TABS`, `STAND_IN_LOAD`, `STAND_IN_READ` and `STAND_IN_CLOSE`.
- **The signal landed during the close.** Both close-signal cases could pass with the signal arriving after `close()` ended. The slow close now writes `closed` to the log as it exits and the harness writes `sent` after its `kill`; `in_close` fails unless `sent` comes first. Red with `closed` written before the 2 s wait instead of after (`13:closed 14:sent`).
- **New cases:** INT and TERM together as the browser starts (a guard, not the once-only rule's proof: § plugins/design-kit/scripts/render-check.py, round 2); a signal as the browser's launch returns; a send after a call whose deadline passed.

### Review fixes, 2026-12-21

- **The site cases run Chromium only**: from an empty folder with `NODE_PATH=` blank, so a Playwright with Firefox or WebKit resolvable from the caller's environment no longer adds engine labels to the `[390]` lines. Red: the old harness under `NODE_PATH` at a stub `playwright` whose Firefox "launches" failed on `FAIL /plans.html overflow [chromium 390]`; the new one passes under the same stub. Misses: a `node_modules` in `/tmp` or `~/.node_modules` still resolves.
- **A root redirecting to another origin**: a loopback server answering every request with a 301 to the bad site on another port must give both failures at 390 px and the redirect note. Red against the old site-check.py: `1 page x 390 px (chromium), 0 failures`, exit 0.
- **Fixture servers leaked**: `site_serve` runs inside `$(…)`, so the pid it added to `bgpids` never reached the EXIT trap and every run left its servers up. The pids now go to `$tmp/site.pids`, which the trap reads; a run on 2026-12-21 left none.

### Site cases, review round 2 (2026-12-21)

Four cases joined the site block: `--pages` through the redirected root must name the page on the origin it lands on in report.json; a root redirected to another host (127.0.0.1 to localhost) must exit 2 naming localhost and write no folder; with `DESIGN_KIT_SITE_RUN_S=4` a 200,000 px page outlasts the run in Chromium's scroll-through, and the run's limit and the unchecked Firefox must be named; with 15 s a stand-in `node` must have its record kept and be gone 4.5 to 7 s after its TERM. The stand-in lives at `$tmp/stand-in-node/node`, so the EXIT trap's `$tmp/stand-in` pattern kills it on a failure. The reds are in § plugins/design-kit/scripts/site-check.py, review fixes round 2. Cost: the 15 s run takes about 20 s, the 4 s one about 5 s.

## plugins/design-kit/scripts/preview.sh

### Header, moved 2026-11-25 (0.20.0)

Moved verbatim from lines 2-4, with only each comment's `# ` leader removed, when the header was cut again; `--help` still prints lines 2-4.

```text
preview.sh [--lan|--stop] [--port N] [--docroot DIR] — starts serve.py on DIR (default ./.cc-artifacts/design-kit) at 127.0.0.1 once, writing DIR/.preview.{pid,url,bind,port,ver}; a second start reuses it, on whatever port it runs, but first restarts one on its own port and bind when DIR/.preview.ver ("<pid> <serve.py's SERVER_VERSION>") is missing, names another pid or is lower (exit 4 when it does not stop); a higher one is kept as it is. --stop ends it, only when the recorded pid is serve.py on DIR, and deletes those files but .port, and DIR/.preview.key. Port: --port or a non-empty DESIGN_KIT_PORT, or exit 4; else the first of DIR/.preview.port's (1024-65535), 8124, 8125 to DESIGN_KIT_PORT_LAST (8139) whose serve.py is alive after 0.3 s, never 8123 (taskmaster's), or exit 4.
--lan binds 0.0.0.0 (restarting a loopback server) and prints the URL with the ?key= another device needs; a plain start over a LAN server says LAN mode is still on. serve.py ends itself (DESIGN_KIT_LAN_MINUTES, DESIGN_KIT_IDLE_MINUTES) and removes the pid, url, bind and ver files that still name it. Exit 6: the recorded pid is alive and neither ps nor /proc names it; nothing signalled or removed.
Misses: serve.py's own output is discarded, so a start that fails for another reason reads as a busy port, and a serve.py slower than 0.3 s to its bind as started; the LAN host is a guess (en0, else hostname -I's first); two starts at once are not locked (taskmaster's launcher is), so both may run, the first unrecorded. Harness: scripts/__tests__/preview.test.sh.
```

### 0.20.0, 2026-11-24 — a free port, and a server of its own version

A second project could not start a server on the fixed port 8124: page written, no URL, exit 4 (D3 of the scan of 2026-11-23). The order is now the port this project last had, 8124, then 8125 to 8139. A server left running across a plugin update kept serving pages with no isolation, so `.preview.ver` records `<pid> <SERVER_VERSION>`, counts only when its pid equals `.preview.pid`, and a missing, unmatched or lower one restarts the server on its own port and bind; a higher one is kept (another session of a newer plugin). Saved knobs and page data belong to the address, so a start on another port says so. Nine digits of the recorded version are read: `[` fails on a number past the shell's integers, which would read as not lower. Open: two starts at once are not locked; with no port set, any other start failure tries all 16 ports and then says no free port. (A `serve.py` slower than 0.3 s to its bind read as started until the review below.)

### 0.20.0 review, 2026-11-25 — proof that the port is bound

Alive 0.3 s after the start counted as bound. With a python3 that started 0.6 s late and a port another project held, the second project printed and recorded the first one's URL, exit 0, while its own server was dead (reproduced by the review). `.preview.ver` was written only after that wait, so a second `dk` verb in it took the server for an old one, killed it, and the first launcher moved to the next port.

- **The proof is the server's own line.** `serve.py` prints where it listens once it is bound; the launcher reads that for up to 10 s from a temp file with no name, since the line holds the LAN key. A server that ends first is a taken port, and the next candidate is tried; one that says nothing in 10 s is ended, exit 4.
- **`.preview.ver` before the bind** reads `<pid> <version> starting <launcher's pid>`, moved into place so that no reader meets an empty one. It is no version record yet; another launch waits (at most 15 s) while that launcher lives, and then uses its server.
- **Open:** a launch that looks before the other has written that record starts a server of its own, and the first one goes unrecorded.

### Header, moved 2026-11-12 (0.14.0)

Moved verbatim from lines 2-17, with only each comment's `# ` leader removed, when the LAN key and the idle limit were added and the header was cut to three lines and a pointer. `--help` prints the new lines 2-4. Two sentences no longer hold: `--stop` now also deletes `.preview.key`, and the LAN URL it prints carries `?key=`.

```text
preview.sh — launcher for serve.py, design-kit's own preview server.

WHAT IT DOES. Starts serve.py (gallery at /, SSE live reload at /_events,
/_index.json listing) on <docroot> (default ./.design-kit) at 127.0.0.1:<port>
(default 8124 — 8123 is the taskmaster/ui-ux mockup server, reserved), records
the PID in <docroot>/.preview.pid and the URL in <docroot>/.preview.url (dk.sh
reads it — no script assembles a URL from a literal port), prints the URL.
`--stop` kills that PID. `--lan` binds 0.0.0.0 so a phone on the same network can
open it — that is the only path here that lets a page leave the machine, and the
command using it says so first; a pick made on that phone is not recorded (the
decision route is loopback-only). The bind is recorded in <docroot>/.preview.bind:
`--lan` restarts a loopback server, a plain start reuses a LAN one and says it is
still open to the network, and serve.py ends a LAN server after
DESIGN_KIT_LAN_MINUTES (default 60). Standing: scripts/__tests__/preview.test.sh
drives start, idempotent restart, a served body, the URL file, and stop; nothing
proves a browser rendered.
```

### 2026-11-12, review of 0.14.0 — the recorded pid must be this server

`--stop` and the `--lan` restart signalled the recorded pid after `kill -0` only, and since the idle exit a stale pid file is routine. `ours()` now follows taskmaster's launcher: `ps -ww -p <pid> -o args=`, else `/proc/<pid>/cmdline`, must show `serve.py --docroot <dir> --port`, where `<dir>` is the absolute docroot this launcher now passes or the docroot as given, which a server started by the previous launcher shows. Not ours: left running, its state removed, a fresh server started. Alive and named by neither: exit 6, nothing signalled, state kept. Red: `FAIL: --stop killed a recorded pid that is not serve.py`; then, with a `ps`-only `ours()`, `FAIL: with no usable ps a live server was not recognised: preview.sh: server did not start (port 21450 busy?)`. That run left its server running with its pid file deleted, the defect itself; it was killed by pid. The unnamed case uses a zombie (alive to `kill -0`, empty `/proc/<pid>/cmdline`) under a `ps` that exits 1. Not done: no lock, unlike taskmaster's launcher, so two starts at once can both launch and one fail on the port.

### 0.20.1, 2026-11-25 — a port that answers, and a wait that ends

- **A free port** was one that could be bound. macOS and BSD let 0.0.0.0 be bound beside another 127.0.0.1 server, so a port that answers a connect there within 1 s is skipped, the recorded one included. Linux cannot show the double bind; a stand-in that says it serves and binds nothing shows the skip. The bound is needed: a plain connect to a listener with a full queue was still waiting after 6 s. Not seen: a server bound elsewhere, one that takes no connect in 1 s, a bash without `/dev/tcp`. From reading: a port in the ephemeral range may connect to itself.
- **The 15 s wait** for another launcher's server went on when it ran out, and could end that server; exit 4 now, nothing stopped, `--stop` named for a record whose pid is another process by now.
- **The record comes first.** The look at the ports would have widened the time before `.preview.ver` says "starting", 1 s a port that hangs; it is written before the look, with `-` for a pid. Red without it: 2 servers for one docroot.
- **`--stop` waits too.** In that second it read the pid file alone, said "nothing running" and deleted the record, and the launch then started its server. It waits as a launch does, 15 s at most, then goes on as before; a record whose pid is another process by now takes those 15 s to clear. Before the first record it still stops nothing.

### 0.20.2, 2026-11-26 — the printed address, and port 8123

- The "already running" line printed `.preview.url`, and on a LAN server the key, as they stood, so a planted second line read as a line of the launcher's; both go through `picks.py address DOCROOT [PATH]` now (picks.py above).
- `SERVER_VERSION` is 4 in serve.py, so a 0.20.1 server, recorded as 3, is restarted on its own port and bind at the first launch; `preview.test.sh` restarts one recorded as 3 by that number.
- The README said that port 8123 is never used here. With neither `DESIGN_KIT_PORT` nor `--port` the search never tries it, a last port of 8123 included; either one set to 8123 starts there. The code is as it was; the README says so now.

### 0.20.2 review, 2026-11-26 — the address from picks.py

The launcher's two printed addresses, "already running" and the one after a start, are `picks.py address` now, and `keyq` is gone. A server found running with no `.preview.url` prints `http://127.0.0.1:<port>/` with no key; a LAN start whose host is not an IPv4 address prints it quoted. `preview.test.sh`'s stand-in `python3`, which says it serves and binds nothing, hands a call with `-I` to the real one, since the launcher runs picks.py through it. (0.20.2's review round, relayed.)

### 0.21.0, 2026-11-28 — --open

- **When.** Spec decision rows 24 and 47: off by default; `dk serve --open`, or `DESIGN_KIT_OPEN=1`, opens the server once per start with `DESIGN_KIT_OPENER`, else `xdg-open`, or `open` on macOS. Headless is `CI` set, or Linux with neither `DISPLAY` nor `WAYLAND_DISPLAY`; there nothing opens and the launcher says why. `DESIGN_KIT_OPEN=1` counts only where this launch started the server, so a verb that finds one running opens nothing; an explicit `--open` also opens a running one.
- **What.** `http://127.0.0.1:<port>/`, the port this launch bound or, on a running server, the one in that server's own process arguments; never `.preview.url`, the LAN address or a keyed URL, since a file write can plant `.preview.url`. The harness plants `http://evil.example/` there and the stub opener is still handed the loopback address.
- **How.** In the background, with stdin, stdout, stderr and fds 3 and 4 (the unnamed file with serve.py's line) closed: dk.sh reads the launcher's output through a command substitution, which waits for every holder of that pipe, and `xdg-open` may live as long as the browser. A stub opener that sleeps 30 s made `dk serve --open` take 30 s with stdout left open or run in the foreground, and under 10 s as shipped.
- **Red before the change:** `FAIL: dk serve --open should open http://127.0.0.1:21835/ once at the start:  url=http://127.0.0.1:21835/`.
- **Residual:** whether a browser opened is not seen; the opener's output is discarded.

### A --stop that waited on a start removed the address it printed (2026-12-07, 0.24.3)

- **Seen.** `preview.test.sh`'s "--stop waits for a launch that still looks at a port that hangs, then stops its server" failed on CI three times, each passing on re-run: #326 run 46907238464 (2026-12-02), #340 run 47856297414 (2026-12-07) and once more on 2026-12-02 by the coordinator's count (that run not read here). In the two runs read, the launch printed `preview: ` with no address, and the --stop `preview: stopped`.
- **Cause.** The start wrote its last record (`<pid> <version>`, no `starting`) and only then ran `picks.py address`, which reads `.preview.url`. A --stop waiting in `settled()` goes on at that record: it stops the server and removes the state files. A `picks.py` that took longer to read the URL than the --stop took to remove it (about 0.1 to 0.2 s) found none.
- **Fix.** The start reads its address before that record.
- **Measured.** The case alone, copied out of the harness: 0 failures in 50 runs, and 0 in 50 under 64 CPU burners on 32 cores, so the window was never hit on this machine. With a python3 that reads the address only once the pid file is gone, or after 2 s: 20 failures in 20 runs before the change, with the output CI printed, and 0 in 20 after. The harness case "--stop waits for a launch until it has read its address" drives that python3; with the old `preview.sh` it fails (`the launch: exit 0, preview: ; --stop: exit 0 preview: stopped`), with the new one the harness passes.
- **Residual.** A start and a --stop are still not locked (the header's Misses).

### A server ended for a slow bind left a `Terminated` line under bash 3.2 (2026-12-08, 0.24.6)

- **Seen.** In the bash 3.2 container (`scripts/bash32-harnesses.sh`, `bash:3.2` with `--init`), `preview.test.sh`'s "a server that does not bind in time is ended" failed 3 runs of 3: the output held, besides the exit-4 message, `preview.sh: line 159: <pid> Terminated ( unset DESIGN_KIT_PORT; exec python3 "$here/serve.py" … )`. PR #348's full-suite run found it first.
- **Cause.** bash 3.2 (macOS `/bin/bash`) writes a status line on stderr for a background job a signal ended, at the next command boundary after it is reaped; bash 5 writes none for SIGTERM. The start kills the server job it launched when the bind takes over 10 s, then reports at line 159. The class candor's `gate.sh` fixed in 0.18.1.
- **Fix.** The job is disowned before the kill, so bash holds no job to report. `wait` would also take the line, but blocks for as long as a server that ignores SIGTERM lives.
- **Measured.** After the fix the case passed 3 runs of 3 under bash 3.2 in the container. The harness then reached the port-order cases and hung there: see `preview.test.sh` below.

### --lan with no network address (2026-12-09, 0.24.7)

- **Seen.** Backlog L343-3 (#343's residuals). The host was `ipconfig getifaddr en0 || hostname -I | awk '{print $1}' || echo 127.0.0.1`. On a host with no address `hostname -I` prints an empty line and awk exits 0, so the last fallback never ran: the start wrote `http://:<port>/` to `.preview.url` and printed it, with a LAN server running. 0.24.6's preview.sh with a `hostname` that prints an empty line and an `ipconfig` that fails: exit 0, `.preview.url` `http://:28978/`, a server bound to 0.0.0.0 (2026-12-09).
- **Fix.** The address is looked up before anything is stopped or started, in a restart as in a start (`need_lan`): macOS's `ipconfig getifaddr en0`, else the first of `hostname -I`, else the source address of `ip -4 route get 1.1.1.1`, a route lookup that sends nothing; no early `exit` in the awks (the pipefail rule of § taskmaster 0.68.4, in taskmaster's derivation). None found: `preview.sh: no LAN address found; rerun without --lan` on stderr, exit 4, no server started or stopped, no URL written. Exit 4 is the code a start that did not happen already had, and dk.sh's `ensure_server` reads any failure as 4.
- **The route lookup.** The first cut had the two old sources alone, and the bash 3.2 container then refused every `--lan` start, so check.test.sh, snapshot.test.sh, preview.test.sh and dk.test.sh went red there (exit 4 at their first `--lan`): busybox's `hostname` has no `-I` (it prints its usage and exits 1). Before this version a start there printed `http://127.0.0.1:<port>/`, not an empty host: under `set -o pipefail`, which the command substitution inherits, the failing `hostname -I | awk` fell through to `echo 127.0.0.1` (corrected in review round 1; the first text said `http://:<port>/`). In that image `ip -4 route get 1.1.1.1` names `src 172.17.0.2`. The target is a public address: this machine holds 192.0.2.1 on an interface of its own, so a TEST-NET target named that address.
- **Case.** dk.test.sh's "--lan with no network address", in two halves: `dk serve --lan` over a running loopback server (exit 4, the line, the server and its pid, URL and bind files as they were), and `preview.sh --lan` on a fresh docroot (exit 4, no URL or pid file, no server). Red with 0.24.6's preview.sh: `FAIL: dk serve --lan with no network address should exit 4, say so and leave the loopback server and its state as they were (rc=0): url="http://:20031/"?key=…`. Green with the fix.
- **Residual.** The first address found may still be one other devices cannot reach (the header's "the LAN host is a guess"); an `en0` with no address on macOS falls back to `hostname -I`, which macOS lacks, so such a Mac is refused.

### Review round 1 (PR #358, 2026-12-09) — a Mac off en0, and a LAN server replaced with no address

- **A Mac whose network is not on en0** (Wi-Fi on en1, an adapter on en7) found no address: en0 had none, macOS's `hostname` has no `-I` and macOS has no `ip`, so `--lan` was refused where 0.24.6 had started the server and printed `http://127.0.0.1:<port>/` (both review highs CONFIRMED by a refuter). `lan_address` now asks `route -n get default` for the default route's interface and `ipconfig getifaddr` of it. Not run on a Mac; dk.test.sh's case stubs `ipconfig` (en0 none, en7 `192.0.2.77`), `route`, `hostname` and `ip`, and fails on the first cut's preview.sh (`rc=4, url ` empty).
- **A LAN server restarted for its version** keeps its bind, so on a machine that had lost its address a plain start, `dk check`'s among them, exited 4 "rerun without --lan" though nobody typed `--lan`, and so did every rerun. `need_lan` now refuses only a `--lan` the user typed; a LAN bind taken over from the server being replaced becomes loopback, said on stderr. Case: an older LAN server (its `.preview.ver` set to 1), then a plain start with the no-address stubs: exit 0, bind and URL on 127.0.0.1, the line, no "rerun without --lan"; red on the first cut (`rc=4, bind 0.0.0.0`).
- **One lookup.** `need_lan` sets `host` once: the restart path called it before the kill and again before the start, and an address lost between the two exited 4 after the old server was stopped.

## plugins/design-kit/scripts/__tests__/preview.test.sh

### Header, 2026-12-08 (0.24.3)

The two lines listing what the harness drives became one when this pointer came in, so the header keeps three comment lines; the join changed no word, and the line it made carries the clause "a --stop while it reads its address", which 0.24.3's first round (commit `417d842c`) had added.

### A python3 that reads the address late (2026-12-07, 0.24.3)

"--stop waits for a launch until it has read its address" puts a `python3` first on PATH that holds a call whose second argument is `picks.py` (after `-I`) until the docroot's `.preview.pid` is gone, or 2 s, then hands every call to the real one. The --stop's removal of the state files then always falls between the start's last record and its address read, the window CI hit: with the `preview.sh` of 0.24.2 the launch prints `preview: ` with no address, as on CI; with 0.24.3's it prints the address. Cause, fix and counts: § plugins/design-kit/scripts/preview.sh, "A --stop that waited on a start removed the address it printed".

### The stand-in sleep that never woke (2026-12-08, 0.24.6)

- **Seen.** With `preview.sh`'s `Terminated` line fixed (above), `preview.test.sh` hung under bash 3.2 in the `bash:3.2` container to the job's 600 s limit, and under bash 5 with `--init` PR #348 saw the same hang (600 s and 900 s, not traced then). `ps` while hung: `preview.sh --docroot …/p4` waiting on the port-order cases' stand-in `sleep 0.01`, which spun on `cat …/p4/.preview.pid`; the file did not exist.
- **Cause.** The stand-in waited `while kill -0 "$(cat <pid file>)"`. With no pid file that is `kill -0 ""`: busybox sh (the image's `/bin/sh`) and bash 5.3 in sh mode answer 0, dash answers 2 and bash 3.2 answers 1 (probed 2026-12-08). So it hung only where `/bin/sh` is busybox or bash 5, never on Ubuntu (dash) or macOS (bash 3.2). Under bash 3.2 the case before it had failed and ended the harness, which hid the hang until that case passed.
- **Fix.** The stand-in reads the file into a variable and stops when it is absent or empty. The harness then passed 3 runs of 3 under bash 3.2 in the container (55 s each).

## plugins/design-kit/scripts/artifact-publish.sh

### Header, moved 2026-11-27 (0.21.0)

Moved verbatim from lines 2-23, with only each comment's `# ` leader removed, when the stale check came in and the header was cut to three lines and a pointer; `--help` prints the new lines 2-4.

```text
artifact-publish.sh — put one artifact on an orphan pages branch, in a scratch
worktree, and push ONLY with --push.

  artifact-publish.sh <artifact.html> [--branch design-kit-pages] [--remote origin] [--version N] [--push]

WHAT IT DOES. Fetches <remote>/<branch> if it exists (else starts an orphan),
checks it out in a temporary worktree, copies the artifact to artifacts/<slug>.html
(with --version N, its .versions/<slug>/vN.html as <slug>-vN.html), regenerates index.html from every artifacts/*.html
(title from <title>), commits, and — only with --push — pushes. Then it removes
the worktree. Your current branch, index and working tree are never touched:
everything happens in the scratch worktree. Without --push it prints the commit
it made locally and stops; the command asks you, then re-runs with --push.

It prints the Pages URL it EXPECTS for a github.com or gitlab.com remote and
says in the same breath that it never turns Pages on — enabling Pages for the
branch (GitHub: Settings › Pages › branch <branch>, root; GitLab: a pages CI job)
is yours to do once.

WHAT IT DOES NOT DO. No force-push, no deletion, no other branch, no attribution
trailers in the commit. It refuses when the artifact is not a .html file or the
repo has no such remote. Standing: scripts/__tests__/artifact-publish.test.sh
drives it against a bare remote.
```

### 0.21.0, 2026-11-27 — the publish record

Spec rows 21 (a stale publish is refused unless `--force`, accepted default 2026-11-26) and 41 (where the record lives, owner "All A", 2026-11-27). The record is the ledger's top-level `published`, `{"sha256", "date", "branch"}`, written only by `versions.record_publish` under the slug lock, so versions.py stays the ledger's one writer (I1, I11). It is written after `git push` succeeded, from the bytes committed in the scratch worktree, not the live file, which a live rebuild may change meanwhile; a dry run and a push the remote refuses leave it as it was. A record of another branch reads as none. With no record and a file on the branch, the first publish goes through, prints `artifact-publish: note:` and is recorded. A record that cannot be read (the lock busy, a bad slug, an I/O error) refuses, exit 4, unless `--force`, which publishes without it. A version publish (`--version N`, spec 34) and a page with no ledger are neither checked nor recorded. A record that fails to write after the push warns and exits 0, and the next publish is refused as stale until `--force`. Residuals, as header line 4 says: two publishes of one slug at once are not locked against each other (git refuses the second push when the branch moved after its fetch); a link elsewhere on the branch is kept as a link.

### 0.21.0, 2026-11-27 — no link followed on the branch

Until 0.21.0 the `cp` (line 67 at dd0286a0), the index redirect and the `touch` wrote through a symbolic link the fetched branch held, and `title_of` read a linked page's title into the pushed index, so whoever could push the pages branch could make a publish overwrite a file of the user's. The owner chose to fix it here ("all a", 2026-11-27, spec row 49). A link at the four paths the script writes (`artifacts/`, the page, `index.html`, `.nojekyll`) is removed, `artifacts/` first, and a plain file or folder written in its place, with a note; other links are kept and never read, so a linked `artifacts/*.html` is left out of the index.

### 0.21.0, 2026-11-28 — committed blobs, and a version name another artifact holds

Milestone F review. The stale check hashed the checked-out `artifacts/<slug>.html` while the record held the hash of the bytes copied in before `git add`, so with `core.autocrlf=true` (Git for Windows' default) an unchanged page came back with CRLF, was refused as stale, and `--force` recorded the pre-add hash again. Both sides now hash a committed blob: the branch's from the scratch worktree's HEAD before the commit (the fetched commit; `FETCH_HEAD` is per worktree and does not resolve there), the record's from HEAD after it. A version publish of S writes `artifacts/S-vN.html`, the live name of an artifact whose slug is S-vN (slugify emits `landing-v2`), and skipped the stale check, so it overwrote that artifact on the branch, whose next publish was then refused as stale; `dk share --version N --zip` overwrote its `S-vN.zip` the same way. Spec decision 47 keeps the names, so both exit 2 when `S-vN.versions.json` or `S-vN.html` sits in the artifacts folder, before any worktree or file is made. Residual: a branch `S-vN.html` that no local artifact names (another clone's) is still replaced.

## plugins/design-kit/scripts/__tests__/artifact-publish.test.sh

### Header, moved 2026-11-28 (0.21.0)

Moved verbatim from lines 2-5, with only each comment's `# ` leader removed, when the milestone F review cut the header to what it catches and misses and a pointer.

```text
Drives artifact-publish.sh against a bare remote: without --push nothing reaches
the remote; with --push the orphan branch carries artifacts/<slug>.html and an
index.html listing it; a second artifact joins the index; --version N beside the live artifact; a missing,
empty, zero, non-numeric or symlinked version refused; the publish record: a stale branch file refused unless --force, recorded only after a push that succeeded, a note with no record; a link on the branch replaced, never followed; the source repo's branch, HEAD and working tree are untouched throughout; no attribution trailer.
```

## plugins/design-kit/scripts/artifact-bundle.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints argparse's own description), `dk_dir`'s docstring and two section banners.

### 0.20.0, 2026-11-24 — index pages and sources

The default slug was the file's base name, so every `index.html` became the artifact `index` and two pages shared one history (D2 of the scan of 2026-11-23). An input named `index.html` or `index.htm` now takes its folder's name. The ledger gains `source`, the input's real path: another source for a slug is written and warned about, naming `--name`; a ledger with none (from 0.19.3) adopts the next one silently; a moved project reads as another source. An `artifacts/index.html` left by an earlier bundle is kept and named. `dk bundle` reads `unresolved_links` (it read `unresolved`, so the lines the skill asks to fix never printed: D1).

### 0.21.0, 2026-11-27 — the ledger moves to versions.py

The ledger writer moved to scripts/versions.py, its own section below; the slug rule, the warnings and the output are as they were.

### 0.24.0, 2026-12-01 — compiled entries, the converter's forms, rendered fences

- **The project's own esbuild, never an install.** A `.tsx`, `.jsx`, `.ts`, `.js` or `.mjs` entry is compiled by the esbuild the project already has (spec decision 1). Downloading one on first use, the approach's rejected C, would fetch an executable from the internet at write time, against the plugin's no-install rule. The lookup (resolution 23): `DESIGN_KIT_ESBUILD`, then `node_modules/.bin/esbuild` in the entry's folder and each parent up to the project root, only when the entry is under that root, then the root's, then PATH. The root is the git top level above the entry, else `CLAUDE_PROJECT_DIR` when the entry is under it, else the folder dk runs in; an entry outside the root never searches its own parents, so a file in a downloads folder cannot pick up a binary planted above it.
- **How it runs.** As argv with no shell, cwd the project root, stdin /dev/null, in its own process group, its bundle and metafile in a `dk-tool-` folder in the temp folder, outside the project. One `finally` kills the group with SIGKILL and removes the folder after a normal exit, the 60 s timeout (`DESIGN_KIT_ESBUILD_S` lowers it for harnesses), SIGTERM or SIGHUP (raised as `SystemExit`) and the hook's `GaveUp` alike (resolutions 25, 42). SIGKILL of the bundler leaves the tool: a residual.
- **Outside the slug's lock.** A compile can take seconds, and the slug's lock keeps `dk restore`, the hook and the end-of-turn cut waiting, so the compile runs before the lock (resolution 24). esbuild reads the entry where it is, so resolution 33 replaced 24's "read once": the input's inode, size and mtime and the slug's newest version are taken before the compile and compared under the lock; when either moved it compiles once more, and when they moved again it exits 2 with "the source changed while it was bundled", writing nothing. A file the entry imports that changes during the compile is not compared (the header's Misses). A page with Mermaid fences takes the same path.
- **The read boundary.** esbuild writes `--metafile`, and every input it names must resolve, by real path, under the project root, or under the entry's own folder when the entry is outside a project (resolutions 22, 34); a name in another namespace counts as outside. So a package linked from outside the project (npm link, a global store) is refused, which README names as a limit. An external import from `http:`, `https:` or `//` exits 2 with "imports from a URL cannot be bundled" (32), since passing it through would leave a remote script in a page that loads none. esbuild's own `.json` and `.txt` loaders stay on beside the data-URL loaders for images and fonts, so a data file the entry imports ships in the page, as a build would ship it: a residual in the threat model.
- **An HTML page's module scripts are reported, never compiled.** Decision 3 compiled a `<script type="module">` that imports; resolution 31 withdrew it, with resolutions 18 and 20, because compiling would change pages that bundle today. The script is inlined as before and each specifier it holds prints as `unresolved-import:`, with esbuild or without. A specifier built at run time is not seen.
- **The converter, extended.** SCAN's row 5 suggested a vendored Markdown library; decision 4 and resolution 16 kept the standard-library converter and added nested and task lists, reference links and images, setext headings, autolinks, aligned tables, footnotes and front matter, because a JavaScript library would need a browser for every `.md`. The page title is a front matter `title:`, else the first ATX h1, else the first setext h1, else the slug, which the file name or `--name` sets, last (resolution 50): the edit hook passes `--name` on every rebuild, so putting it first, as resolution 44 did, would title hook-built pages by their slug and make them differ from `dk bundle`'s (resolution 35).
- **Fences through diagram-render.py.** A page with a Mermaid fence is rendered by diagram-render.py before the lock (resolution 14, replacing decision 5's mmdc); its section below says why.
- **What the harness proves, and what only a real esbuild does.** artifact-bundle.test.sh's stub esbuild records its argv, cwd and stdin, writes the bundle, a CSS file and the metafile the bundler reads, and fails, hangs, writes nothing or names an extra input or a URL import on demand; so the lookup, the argv, the group kill, the boundary and every refusal are proven wherever the suite runs, CI included. That a real esbuild's metafile and CSS file have the shape the stub writes, and that a real TSX page compiles, mounts and passes `dk check`, is check.test.sh's real-esbuild case alone, which skips with no esbuild unless `DESIGN_KIT_REQUIRE_TOOLS=1`. Spec resolution 46 wanted it run once before release against an esbuild installed into a scratch folder outside the repository. On 2026-12-01 no esbuild was on this machine (`command -v esbuild` found none) and installing one was denied by the run's permission rules (as the orchestrating session reported; not retried), so it was not run, and CI has none. To run it: `npm i -D esbuild` in a scratch folder outside the repository, then `DESIGN_KIT_REQUIRE_TOOLS=1 DESIGN_KIT_ESBUILD=<that folder>/node_modules/.bin/esbuild bash plugins/design-kit/scripts/__tests__/check.test.sh`.

### 0.24.0 review fix, 2026-12-01 — the header's usage line, and what the review changed

The whole-range review of 0.24.0 found the docstring's what-it-does line grown to about 2,780 characters on one physical line, which meets CLAUDE.md's three-line rule in letter only. The docstring now says what the bundler catches in one line; this is the line it replaced, verbatim:

```text
Usage: artifact-bundle.py <page.html | page.md | entry.tsx|.jsx|.ts|.js|.mjs | dir> [--name slug] [--out-dir .cc-artifacts/design-kit/artifacts] [--shell page-shell.html] [--zip] [--json] [--live [--session ID]]. --live (the edit hook's call) rewrites <slug>.html stamped v<M>+ and marks the slug changed, adding no version. A folder's page is its index.html, else index.tsx, else index.jsx, else its only .html or .md, else (with neither) its only .tsx, .jsx, .ts or .js. A bundle equal to the newest version but for its stamps adds none and says unchanged (--json: "unchanged": true); one from artifacts/.src/<slug>/ keeps that folder beside its version. Inlines every local stylesheet, script, image, media and CSS url() target as text or a data URI; reports http(s) refs as `network:` and relative links as `unresolved-link:` and each import an HTML page's module script holds as `unresolved-import:` (the script inlined as it is, never compiled); refuses non-UTF-8 input; compiles a script entry with the project's own esbuild (DESIGN_KIT_ESBUILD, node_modules/.bin from the entry's folder up to the project root, PATH; never installed), as argv in its own process group killed at 60 s, before the slug's lock, into one inline script after #root; no esbuild, a failure, a timeout or no output exits 2 with esbuild's first 20 lines escaped, writing nothing; a compiled entry may inline files under the project root alone (its own folder when outside a project), read from esbuild's metafile, and an import from a URL exits 2; renders each Mermaid fence (a .md fence, an HTML pre.mermaid) to inline SVG before the slug's lock in one headless browser from the vendored mermaid.js through diagram-render.py, light and dark for a .md page, at most 20 and 60 s a page, keeping a fence it cannot render as code with a diagram: line; a compile runs outside the slug's lock, which is taken only to number and write: when the input's inode, size or mtime, or the slug's newest version, moved meanwhile it compiles once more, and when they moved again exits 2 writing nothing; refuses .mdx; stamps a design-kit-artifact meta; writes <slug>.html (an index.html, index.htm, index.tsx or index.jsx is named after its folder unless --name says otherwise), keeps every version under .versions/<slug>/ through versions.py, numbered under the slug's lock above the ledger and the files on disk (a linked or unreadable ledger is moved to .bad, never read through a link, and rebuilt); warns over 16 MiB, and when the slug's ledger names another source. A .md input goes through a small stdlib converter (ATX and setext headings, nested and task lists, reference links and images, autolinks, aligned pipe tables, footnotes, a front matter whose title: names the page; raw HTML passes through).
```

The same review changed the bundler:

- **A fence found under the lock is rendered.** A page whose render before the lock saw no fence, or could not read the page (a restore's aside window, a fence written in between), was bundled under the lock with its fences as code and no `diagram:` line. Such a page now counts as moved, as a script entry does, and renders once more.
- **One fence definition per page kind.** The check before the render and the matcher that replaced fences disagreed: an HTML page holding one `pre.mermaid` had its highlighted `language-mermaid` sample replaced too. An HTML page's fences are its `pre.mermaid` alone; a `.md`'s are the converter's `language-mermaid` blocks and its raw `pre.mermaid` lines, which the check before the render now sees as well.
- **The render's share of a deadline.** From the edit hook the render gets the deadline less 1.5 s: the second it had, and the half second diagram-render.py may take past its time to kill the browser.
- **Attributes from held text.** A reference image's alt was built from text that still held the converter's placeholders, so a code span's raw `"` landed inside `alt="…"`; inline links and images were built after the autolink hold from text escaped with quote=False, so `[x](<https://a.b>)` nested a held autolink inside `href`, a `"` in an inline address opened an attribute of its own, and the footnote pass rewrote a `[^n]` inside one. An alt is now plain text (each placeholder's markup with its tags stripped, entities decoded) escaped with quote=True; an inline link or image is built before the autolink pass, a `<…>` destination's brackets stripped, its address escaped with quote=True and its tag held, so no later pass reads inside it. An inline address holding a code span is no longer a link.
- **Smaller ones.** An entry path holding `=` is refused, since esbuild reads `out=in`; `.ttf`, `.otf`, `.eot`, `.avif`, `.ico` and `.bmp` join the data-URL loaders (amending resolution 17's list); front matter needs `key: value` lines, so a leading `---` rule keeps what follows it; the text report escapes `unresolved-import:` and `diagram:` lines as `dk bundle` does; the index names and folder script extensions come from versions.py.

### 0.24.0 review fix L3, 2026-12-01 — regressions of L1 and L2, one clock a bundle

- **An image inside a link.** L2 built inline links and images in one pass, so `[![CI](ci.svg)](https://ci.example)` matched the outer `[` with the label `![CI` and linked the image file, and `[![x](i.png)][ref]` broke the same way. Images now take their own pass first, and a link's label may hold the image's placeholder.
- **Autolinks first again.** L2 held inline links before the autolink pass, whose address class also matched the held placeholders, so `<https://x.example/[a](b)>` wrote NUL bytes into the page. The autolink pass runs first again, as before L2, skips a `<…>` right after `](` (an inline link's destination, the reason L2 moved it), and its address class excludes the placeholder byte.
- **Front matter with a comment, or empty.** L1's key: value rule refused a `# comment` line, so the comment became the page's h1 and title, and `---` then `---` rendered two rules. A comment line now counts, a key: value line is still needed (the guard for a leading rule), and an empty block is empty front matter.
- **One clock a bundle.** Each pass took its render time from `--deadline-s`, and its esbuild time from 60 s, anew, so a pass after a moved source or a 10 s lock wait had the whole budget again: the edit hook's alarm fired mid-render and the page was not rebuilt, against resolution 35, and a page could take two compiles and two renders of 60 s each, against resolution 42 (host mark and drift review). `main` takes one `time.monotonic()`, and each compile and render gets what is left of the page's 60 s of esbuild or of rendering, the render also what is left of the hook's deadline less 1.5 s. A compile is not cut at the hook's deadline: the hook's own alarm gives up on it with its line, which auto-bundle.test.sh asserts.
- **Smaller ones.** A fence tagged `Mermaid` is a fence in any case, as diagram-render.py already read the converter's block; the text report escapes its `network:`, `unresolved-link:` and `WARN:` lines too; esbuild gets the entry as `./` and its path from the project root, where it runs, so the `=` refused is one in that path, never one in a folder above the root.

### Module docstring

```text
artifact-bundle.py — make ONE self-contained HTML artifact, versioned.

    artifact-bundle.py <page.html | page.md | dir> [--name slug]
                       [--out-dir .design-kit/artifacts] [--shell page-shell.html]
                       [--zip] [--json]

WHAT IT DOES (each a gate the harness drives):
  - inlines every LOCAL <link rel=stylesheet>, <script src>, <img src>, <source src>,
    <video/audio src>, and CSS url(...) target (images, fonts) as text or a data URI,
    resolved relative to the file that referenced it;
  - leaves absolute http(s) references in place and REPORTS each one as `network:` —
    an artifact that needs the network says so instead of pretending;
  - reports every relative <a href> to another file as `unresolved-link:` (a single
    page has nothing beside it; use in-page anchors);
  - refuses input that is not strict UTF-8, naming byte offset, line and column;
  - stamps <meta name="design-kit-artifact" content="<slug> v<N> <ISO date>">;
  - writes <out-dir>/<slug>.html, keeps every prior version at
    <out-dir>/.versions/<slug>/v<N>.html, and appends to <out-dir>/<slug>.versions.json;
  - warns (exit 0) when the result is over 16 MiB; `--zip` also writes <slug>.zip.
  A `.md` input is rendered through the shell with a small stdlib converter:
  ATX headings, paragraphs, one-level `-`/`1.` lists, blockquotes, `---` rules,
  fenced code, pipe tables, links, images, inline code, **bold**, *italic*. NOT
  supported: nested lists, reference-style links, footnotes, setext headings,
  task lists; raw HTML passes through untouched.

WHAT IT DOES NOT DO. It does not execute scripts, so a page that loads assets
from JavaScript at runtime keeps those references and they are not reported.
`srcset` attributes are reported as unsupported, not rewritten. A `../` or absolute
local ref that resolves outside the input's directory tree is never read: it is left
in the page as-is and reported as a warning, so nothing outside the tree is inlined.
```

### dk_dir

```text
$DESIGN_KIT_DIR (dk.sh exports it, anchored at the project root), else .design-kit
at the git root — never under a subdirectory the shell had cd'd into, which scattered
a second .design-kit/ (finding 2 of the marketplace's
rationale/2026-09-25-session-plugin-usage-review.md).
```

### Section banners

```text
--- minimal markdown -------------------------------------------------------
--- versioning ---------------------------------------------------------------
```

## plugins/design-kit/scripts/__tests__/artifact-bundle.test.sh

### 0.24.0 review fix, 2026-12-01 — the header's what-it-drives line, moved verbatim

The header's first line had grown to about 2,300 characters. It now names what the harness drives in one line; this is the line it replaced:

```text
# Drives artifact-bundle.py: a page with local css/js/png/woff and a relative link becomes ONE file (data URIs, no local refs left), stamped, v1 then v2 kept; an https script is reported not inlined; a markdown fixture renders headings, a table and code through the shell; the converter's nested and task lists, reference links and images, setext headings, autolinks, aligned tables, footnotes and front matter render escaped, with the title from front matter, an ATX h1, a setext h1 or the slug; a stray # or | line is a paragraph, not a hang; --zip writes an archive; a Latin-1 file is refused with a position; a retitled page keeps its slug; two bundles at once wait for the slug's lock, read their source then and take two numbers, one above the ledger and the files on disk; a bundle started while a restore has .src/<slug>/ moved aside, or whose slug changes under the lock, waits on that slug's lock and reads its source then; a lock held past DESIGN_KIT_LOCK_WAIT writes nothing; an unreadable ledger moves to .bad, then .bad.N, and is rebuilt from the version files, a linked one too, never read through; an index page is named after its folder, and a slug whose ledger names another source warns; a bundle equal to the newest but for its stamps adds none and puts back a missing or stale artifact and ledger entry; a bundle from artifacts/.src/<slug>/ keeps that folder as vN.src/ within DESIGN_KIT_SRC_CAP, links as links, none from elsewhere, a size walk that fails a copy warning; a folder's entry is index.html, else index.tsx, else index.jsx, else its only .html or .md, else its only .tsx, .jsx, .ts or .js; a script entry compiled by a stub esbuild (argv, cwd, lookup order, failures, a lowered timeout, SIGTERM, .mdx), refused for an input outside its boundary, a URL import or no metafile; an HTML page's module scripts inlined as they are, each import reported, esbuild never run; a compile holds no lock: a restore meanwhile is not busy, and a source that moved twice is refused; Mermaid fences rendered to inline SVG through the vendored mermaid.js (five kinds, light and dark, unique ids, 20 diagrams timed) and through a stub mermaid.js (every refused form, a repeated id, the 21st diagram, a lowered cap, the hook's deadline), or kept as code with no browser or one that fails.
```

## plugins/design-kit/scripts/diagram-render.py

### 0.24.0, 2026-12-01 — why it exists

- **One browser a page, the one `dk check` runs.** A page's Mermaid fences render at write time in one headless browser through render-check.py's `find_browser` and `Chrome` (spec resolution 14): the browser `dk check` finds, its sandbox rule, its throwaway `dk-check-` profile and its no-network flags, so the render adds no launch code and no rule of its own. The browser loads a temp page in a `dk-render-` folder beside a copy of the script and calls `mermaid.render` once per fence and variant; one `finally` closes it, kills its group and removes the profile and the folder.
- **Vendored mermaid.js 12.4.0.** `vendor/mermaid/mermaid.min.js` is the npm package's `dist/mermaid.min.js`, unmodified: tarball `https://registry.npmjs.org/mermaid/-/mermaid-12.4.0.tgz` (sha1 `54ebf95eb2f0b49ae8d7c6fdf9cff434e0c9b975`), 5,756,654 bytes, SHA-256 `c0891e4c0413d0710ad193b431d8cbbe9d031636e51c467d11daa4721ba22094`, pinned in check.test.sh with its LICENSE and VERSION (commit `74cd292f`, 2026-12-01). Vendored, not loaded from a CDN, because the render browser has no network and a page loads no remote script; not mmdc, decision 5's plan, because mmdc must be installed in the project with a browser of its own, while design-kit already drives one. `DESIGN_KIT_MERMAID_JS` points the render at another script, for the harness's refusal stubs (resolution 39): a residual for whoever sets it.
- **Light and dark.** A `.md` page goes through the shell, whose tokens have a light and a dark set, so each fence renders twice in mermaid's `base` theme with `themeVariables` from those tokens (hex values only, since mermaid derives its other colours from hex) and the shell's CSS shows one by `prefers-color-scheme` (resolution 36). An HTML page's `pre.mermaid` is not drawn through the shell, so there are no tokens to colour it from: it renders once in mermaid's `default` theme, with no swap.
- **Render ids.** Mermaid can write the same marker and style ids in two diagrams, so one diagram in a page could take another's markers (resolution 37). Each SVG renders as `dk-diagram-<n>-<variant>` and every id inside it is prefixed with that id, with its `url(#…)`, `href="#…"`, `xlink:href="#…"`, `aria-labelledby`, `aria-describedby` and `<style>` references; an id that still repeats keeps the fence as code.
- **A check, not a sanitizer.** An SVG holding `<script`, an `on…=` handler, `javascript:`, `foreignObject`, an `href` that is not `#…` or `data:`, a `url()` with a scheme or `//`, or `@import` keeps its fence as code with a line naming why (resolutions 15, 40). Anything else Mermaid emits goes into the page as it is: a residual, accept, run. `securityLevel: "strict"` and `htmlLabels: false`, at the top level and under `flowchart`, keep labels as SVG text; under 12.4.0 none of flowchart, sequenceDiagram, stateDiagram-v2, classDiagram and timeline emitted a `foreignObject`, so no per-kind `htmlLabels` key was added (commit `c759954e`).
- **Bounds.** At most 20 diagrams a page, the rest kept as code with a line, and 60 s for all of a page's renders (`DESIGN_KIT_RENDER_S` lowers it for harnesses); from the edit hook the render gets the hook's deadline less a second (resolution 35).
- **Measured.** The kill-trigger (resolution 38) fires when a 20-diagram page takes over 90 s to bundle or keeps a fence. artifact-bundle.test.sh's 20 flowcharts, each light and dark, in one browser printed `bundle diagrams 0.8` (seconds, one run) on this machine (Chrome 158.0.8127.36, 2026-12-01, `DESIGN_KIT_REQUIRE_BROWSER=1`), far under 90 s, so light and dark stay two passes.

### 0.24.0 review fix, 2026-12-01 — a sealed tab on about:blank, tags read, killed at its time

- **A sealed context.** The render tab opened in the browser's default context, where the no-network flags leave 127.0.0.1 reachable, and mermaid 12.4.0 loads an image node's `img` before its SVG reaches the refusal list: a fence `A@{ img: "http://127.0.0.1:…" }` sent a GET to a local service from `dk bundle` and from the edit hook (reviewer A; reproduced 2026-12-01, Chrome 158, one request in the default context and none in a sealed one). The tab now opens in render-check.py's `sealed()` context, as `dk check`'s tabs do, after downloads are denied.
- **about:blank, no file://.** The temp page was a file:// URL in a `dk-render-` folder, which a snap Chromium with a private /tmp cannot open, so every fence stayed code there. The tab stays on about:blank and the script's text runs through `Runtime.evaluate` (0.16 s for the 5.7 MB file); no folder is made. Not run against a snap browser.
- **Tags and styles, never text.** The list scanned the whole SVG, so a sequence label `set online=true` read as a handler and `A[JavaScript: React]` as `javascript:`. It now reads an SVG only in the form Chrome serializes, each value double-quoted with its `<`, `>` and `"` escaped and each `<style>` closed (the ten diagrams of that probe all were), and reads its tags and its `<style>` contents and `style=` values, character references and CSS escapes decoded. Other markup is refused as "markup this check does not read": in it the browser could cut a tag elsewhere (a quoted `>`, an unclosed tag or style, a comment), and text the list skipped would become an attribute or a style, in this SVG or the next. The same pass refuses a handler after `/` or a quote, an escaped or entity-encoded `url(` or `@import`, and a quoted URL with a scheme or `//` in a style, `image-set("https://…")` among them.
- **Killed at its time.** A render cut by its time closed the browser gracefully, about 4 s, so the edit hook's alarm fired inside the close and the page was not rebuilt, against resolution 35. A graceful close now runs only with 2 s of the render's time left; otherwise the group is killed at once, within `STOP_S` (0.5 s), which the bundler keeps back from the hook's deadline.

### 0.24.0 review fix L3, 2026-12-01 — every element and attribute read, and the folder's fourth file

- **Elements and attributes.** The list read `href`, `url()`, quoted URLs in styles and `@import` alone, while the header, the CHANGELOG and the threat model said any reference to another host was refused: an `<img src="https://…">`, which the HTML parser lifts out of an inline SVG, and a `<set attributeName="href" to="//…">` passed (fix-checker and host marks of L2). An element SVG does not define now keeps the fence as code, and so does any attribute but `xmlns`, `xmlns:*` and `style` (whose CSS has its own checks) whose value, or a `;`-separated item of it as SMIL's `values` lists them, starts with a scheme other than `data:`, with `//` or with `\\`, read as a URL parser reads it (tabs and newlines dropped, C0 and spaces before it skipped). Six diagrams of the five kinds, labels such as `Note: x` and `Mail: x` among them, held no such element or attribute through mermaid 12.4.0 in light, dark and default (probe, 2026-12-01, Chrome 158), so the rule refuses no diagram the render made before.
- **CRLF before an escape.** CSS reads CRLF, CR and FF as one LF before its escapes; a hex escape followed by CRLF consumed only the CR, so `u\72` CRLF `l(https://…)` decoded to `ur` LF `l(` and passed every url() check. The decoded forms now turn those into LF first.
- **The cap's line names the cap.** A render now gets what is left of the page's 60 s (artifact-bundle.py's L3 note), so the line of a render the cap cut names the cap, not the seconds its pass had.
- **THIRD_PARTY_NOTICES.** `vendor/mermaid/` holds four files, not the three card 02 named: review fix L1 (commit `babb0d23`) added the package's THIRD_PARTY_NOTICES, the MIT notice of the layout code (ported from Pele) that mermaid.min.js bundles, because that licence asks for its notice in every copy. check.test.sh pins it by SHA-256 beside the script.

### _stop and a reaped pid (2026-12-09, 0.24.7)

- **What.** Backlog L346-8. On the graceful path `ch.close()` reaps the browser, and `_stop`'s `finally` then sent SIGKILL to the process group of that pid. A reaped pid's number is free, so a group that took it since would be killed.
- **Fix.** The group is killed only while the browser is not reaped (`returncode` still `None`): until then its pid, and so its group's id, cannot be another process's. (Review round 1 moved this into `Chrome.close()`, below.)
- **Case.** check.test.sh's "diagram-render's _stop": a reaped `Popen` whose `pid` is set to a live process group of the harness's own, as the system could reuse it; the real reuse cannot be timed in a case. Red with 0.24.6's diagram-render.py and with the guard alone reverted (`FAIL: diagram-render's _stop signalled the group of a pid close() had already reaped`), green with the fix.
- **Residual.** The non-graceful path still removes the singleton folder by its own `rmtree` and not through `leftover()` (#346's M3, option (a), left).

### Review round 1 (PR #358, 2026-12-09) — one owner of the close

`_stop` ran the close from outside `Chrome`: its own group kill, wait, fd closes, profile `rmtree` and an `rmtree` of the singleton folder, and its non-graceful branch closed the fds without marking them closed. It is now `ch.close(grace, reap)`: `CLOSE_S / 2` and 2 s when graceful, 0 and `STOP_S` when not. `Chrome.close()` kills the group only in its kill branch, before reaping, and removes the singleton folder through `leftover()` once the browser has ended (#346's M3, option (a), which waited for this file to be touched). The check.test.sh case builds the `Chrome` that `close()` sees after a clean close and reap, its pid set to a live group of the harness's own; red with 0.24.6's `_stop`. Residual: after a clean close the group is not killed, so a helper still in it, or a browser a wrapper left, lives on (a clean Chrome exit ends its helpers); a non-graceful close whose browser is not reaped within `STOP_S` keeps its singleton folder, which the old `rmtree` took while the browser might still run.

## plugins/design-kit/scripts/versions.py

### 0.21.0, 2026-11-27 — one writer for the versions

artifact-bundle.py wrote the ledger itself: the next number was the count of entries plus one, read without a lock, so two bundles at once could take one number, a vN.html with no entry was overwritten, and an unreadable ledger restarted at v1 over v1.html. 0.21.0 adds four writers (a bundle, the edit hook, the end-of-turn cut, a restore, from the server and from dk), so the ledger, the version files and the lock live here. The next number is one above both the ledger's highest and the highest vN.html on disk; an unreadable ledger is moved to .bad (.bad.N when taken) and rebuilt from the files, never restarted. The lock polls flock every 50 ms until its wait ends, so a holder that never lets go costs a bundle 10 s, not forever. It is re-entrant within one thread, so a bundle can hold it from reading its source to writing the ledger, and two server threads still exclude each other.

### 0.21.0, 2026-11-27 — restore

`restore()` puts version N back in eight steps, named for `DESIGN_KIT_RESTORE_FAIL_AT`, which raises just before the step it names (a harness hook, never documented to users): copy (vN.html and vN.src/ into `.versions/<slug>/.tmp-restore-*/`, the source twice), lock (the slug lock), aside (`.src/<slug>/` renamed to `replaced-<M+1>.src/`), source (one copy of N's source renamed into `.src/<slug>/`), version (`v<M+1>.html`, and `v<M+1>.src/` from the other copy), artifact, ledger (the entry with `from` and `cid`), record (one row of `<docroot>/restores.jsonl`). Each step past the lock notes its inverse once it has run; a failure runs them newest first, every one even when an earlier one fails, and says so when one did, so a failed restore leaves every file as it was.

The copy comes before the lock because a version file is never rewritten (I1): reading one needs no lock, so the lock covers renames and small writes alone, and the restore route's 3 s wait is spent on the slug, not on copying a 10 MB source.

`v<M+1>.src/` is written so the new version restores with its source later too, and so its `source` flag says what this restore put back; `_repeat` answers a retried cid from that flag.

The design-kit-tokens meta stays N's: it records the tokens N was built against, and `stamp()` would write a new one from git, claiming tokens N never read. Only the design-kit-artifact meta is rewritten, in place.

A restore always adds a version, even when N's bytes equal the newest version's (spec 26, decision 42): the user sees that it happened. It does not go through `add_version`, whose equal-bytes path adds none.

A replaced source is never deleted, pruned or overwritten (I3): it holds the user's edits since the last cut. When a restore killed between two steps left `replaced-<M+1>.src/`, the next takes `replaced-<M+1>.<k>.src/`, k the first free number from 1.

One cid is one restore within the slug's last 50 restore entries (entries holding `from`), not its last 50 versions, so bundles and cuts in between never push a retried restore out of the window.

`restores.jsonl` is appended under `<docroot>/.restores.lock` (0600, never through a link, the flock helper `slug_lock` uses); restore-notice.sh takes the same lock while it rewrites the file with `told:true` by one rename, so a row appended meanwhile is not lost.

### 0.21.0 test-teeth red-team, 2026-11-28 — a restore never writes through a linked artifact or ledger

A failed restore put the artifact and the ledger back by reading each through a link and writing the bytes as a plain file: with `artifacts/rs.html` a link to a key outside the project and `restores.jsonl` made a folder so the last step failed, `rs.html` came back as a plain file holding the key, which the server serves (reproduced 2026-11-28). serve.py's `/_restore` refused a linked page; `dk restore` and `versions.py restore` did not. `restore()` now refuses a linked artifact or ledger before it copies anything, as `NoVersion` (exit 2, a 404 from the route), and the undo keeps a link a link: `_held_bytes` returns its target and never opens through one, and `_put_back` writes the same link back by one rename. dk.test.sh runs the refusal at each of the eight steps, and plants the link after the refusal has looked so the undo is proved too; the first failed on the code before the fix, the second with the refusal alone (at the ledger and record steps). The same red-team found two refusals no case reached, each shown by a mutation that survived: a linked `vN.src/` (dropping `not os.path.islink(src)` copied an outside folder into `.src/<slug>/` and `v<M+1>.src/`), and a linked `.versions/` or `.versions/<slug>/` under `--version N` (dropping either `-L` test published an outside file with exit 0, and `dk share --zip` zipped it); dk.test.sh and artifact-publish.test.sh now plant each, and each mutation fails them. Still open: a linked `.versions/<slug>/` is followed by a bundle and by a restore, which write `vN.html` into the folder it names (probe, 2026-11-28).

### 0.21.0 fix-pass review, 2026-11-28 — no ledger or `.src/` read through a link; a failed restore leaves no repaired ledger

The review of the red-team fix (`58032c01..eb95081e`) found three more of the same class; the owner chose to fix all three before the PR ("recommended", 2026-11-28). A restore through a linked `artifacts/.src/` renamed the folder the link names into `replaced-<M+1>.src/` and wrote the restored source there: `restore()` now refuses a linked `.src/` with the artifact and the ledger, before its first step. `load_ledger` opened the ledger with a plain `open()`, so a bundle read a linked ledger's target and wrote its keys into a plain ledger: `_read_ledger` never opens through a link (`isolate.nofollow`), and a link is moved aside to `.bad` like a file that does not parse, the warning saying "was a symbolic link". A restore repaired an unreadable ledger (the `.bad` move and the rewrite) under the lock before its undo list began, so a restore that then failed left the repair behind: it now reads the ledger without writing and moves it to `.bad` at its ledger step, undone with the rest. dk.test.sh plants a linked `.src/` at each of the eight steps and an unreadable ledger under a failure at each step; artifact-bundle.test.sh plants a linked ledger. Still open, unchanged: a linked `.versions/<slug>/` is followed by a bundle and by a restore.

### 0.21.0 second fix pass, 2026-11-29 — the edit hook never reads a linked ledger; a failed restore leaves no `.src/` it made

The fix-only review of `eb95081e..af0bd5f2` confirmed one high: the changelog said a ledger is never read through a link, but `auto-bundle.sh`'s `ledger_source()` opened it with a plain `open()`. A linked ledger whose target names a source outside the folder put that path into the session's context and skipped the rebuild; one whose target names a source inside the folder rebuilt another slug from it. The owner chose one more round ("all recommended", 2026-11-29). `ledger_source()` now opens with `O_NOFOLLOW`, so a linked ledger names no source and the rebuild's `load_ledger` moves it to `.bad`; auto-bundle.test.sh plants both links, and a plain `open()` in either the slug lookup or the folder listing fails it. A restore that created `artifacts/.src/` (none was there) and then failed left it behind empty, against the changelog's "leaves every file as it was": the directory is now on the undo list, and dk.test.sh runs a failure at each step with no `.src/`. The same pass corrected `versions.py`'s Misses (a linked `.versions/<slug>/`, a `.src/` swapped for a link after the up-front check), the `NoVersion` docstring and `artifact-bundle.py`'s usage. Still open, unchanged: a linked `.versions/<slug>/`; a FIFO ledger blocks a bundle under the lock; a restore over an unreadable ledger rebuilds it without `published` or `source`.

### 0.24.0, 2026-12-01 — the folder entry rule

A folder's entry is `index.html`, else `index.tsx`, else `index.jsx`, else its only top-level `.html` or `.md` (counted together, as before), and only when the folder holds no `.html` or `.md` at all, its only `.tsx`, `.jsx`, `.ts` or `.js` (spec resolution 28; an `.mjs` compiles as a file input, not as a folder's entry). A script never beats a page because a folder that bundled a page before 0.24.0 must bundle the same page after it: a folder with `page.html` and `widget.jsx` keeps picking `page.html`. `index.tsx` and `index.jsx` name their folder, as `index.html` does (resolution 27).

## plugins/design-kit/scripts/board-build.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints argparse's own description) and the history in `_color_to_hsl`'s and `dk_dir`'s docstrings.

### 0.20.0 review, 2026-11-25 — a board outside boards/

The viewer takes a pick from a page under `boards/` alone (decision 11 of the spec), so a board built with `--out` elsewhere opened, let the user pick, and sent nothing without a word. The builder warns on stderr and still builds. Both paths are resolved before they are compared. Red: `FAIL: a board written to b8.html should warn that its picks cannot be sent`.

### Two to six artboards (2026-11-15, design-kit 0.18.0)

The gate was "fewer than 2 or more than 4 artboards", as the docstring below records. It is now 2 to 6, in commit `cc8e4365`, so that this board and taskmaster's mockup page state one count rule: 3 by default, up to 5, never more than 6. Before the change the two disagreed (2 to 4 here, 3 there) with no stated reason for either. The reasoning and its sources are in `rationale/derivations/plugin-taskmaster.md` under `plugins/taskmaster/skills/visual-decisions/SKILL.md § count rule`; the numbers are a judgment that matches what other tools ship, not a measured optimum.

What the gate catches: a spec with 1 or 7 artboards (exit 2, the message names the bound and the count). What it does not: whether three was the right number for a given brief, and whether a fourth or fifth artboard is really a different direction; both are agent-graded. The harness cases "six artboards build" and "seven artboards refused" fail on the builder before the change (exit 1, `a board holds 2–4 artboards; spec has 6`). The canvas is a flex row on a pan and zoom surface, so a six-artboard board needed no layout change; no other design-kit script was found to assume four.

### Module docstring

```text
board-build.py — render a design board (2–4 artboards on one canvas) from a spec.

WHAT IT DOES. Reads a JSON or markdown spec (shape: skills/design/references/
spec-format.md), fills skills/design/assets/board-shell.html, writes
.design-kit/boards/YYYY-MM-DD-<slug>.html and prints the path. Theme defaults come
from --tokens (default design-system/tokens.json when it exists): a DTCG file is
walked for an accent colour, a base spacing, a corner radius and a body font
family, each by path-name heuristic, each falling back to the shell's neutral
default when absent; the accent is read from hex, rgb(), hsl() or oklch(), and a token
file that maps no accent says so on stderr. Standing: scripts/__tests__/board-build.test.sh.

WHAT IT GATES (exit 2). Fewer than 2 or more than 4 artboards; an empty body;
"lorem ipsum" anywhere in a body; any external reference in a body (`http(s)://`
in src/href/url()/@import, a <link>, a <script src>) — the board must render with
the network off. WHAT IT DOES NOT CATCH: content that is realistic-looking but
wrong, an artboard that is a palette swap of its neighbour (the skill's rule,
agent-graded), and accessibility of the bodies (the shell's primitives carry the
floor; a hand-written body can undo it).
```

### _color_to_hsl

```text
(h, s, l) from a 6-digit hex, rgb(), hsl() or oklch() — the shapes system-extract.py
passes through from a stylesheet. Until 0.10.0 only hex was read, so a Tailwind v4
@theme in oklch drew the board in the default blue without a word. Residual: oklab(),
lab(), lch(), color() and a `{color.x}` alias read as no colour.
```

### dk_dir

```text
$DESIGN_KIT_DIR (dk.sh exports it, anchored at the project root), else .design-kit
at the git root — never under a subdirectory the shell had cd'd into, which scattered
a second .design-kit/ (finding 2 of the marketplace's
rationale/2026-09-25-session-plugin-usage-review.md).
```

## plugins/design-kit/scripts/deck-build.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints argparse's own description) and the history in `dk_dir`'s docstring.

### Module docstring

```text
deck-build.py — outline markdown → one self-contained HTML deck.

WHAT IT DOES. Reads an outline (grammar: skills/slides/references/outline-format.md),
renders every slide into skills/slides/assets/deck-shell.html, inlines local images
as data URIs, applies theme tokens from design-system/tokens.json or
design-system/DESIGN-SYSTEM.md when either exists, and writes
.design-kit/decks/YYYY-MM-DD-<slug>.html (or --out) — .design-kit/ at the git root,
or $DESIGN_KIT_DIR when set. Stdlib only.

WHAT IT CHECKS (exit 2 on any): a deck title (`# `) exists; at least one slide;
no slide body over --max-lines (default 6) visible lines — the rule the model
breaks most, so the script holds it rather than the prose; the output contains
no external `src=`/`href=` (self-containment is what makes the PDF and the LAN
path work). `--allow-long` downgrades the line rule to a warning.

WHAT IT DOES NOT CHECK. Whether the headline states a claim, whether numbers
belong in a figure — those stay agent-graded in the skill.
```

### dk_dir

```text
$DESIGN_KIT_DIR (dk.sh exports it, anchored at the project root), else .design-kit
at the git root — never under a subdirectory the shell had cd'd into, which scattered
a second .design-kit/ (finding 2 of the marketplace's
rationale/2026-09-25-session-plugin-usage-review.md).
```

### What the external-reference check catches (2026-12-19)

The check is `(?:src|href)="(https?:)?//` on the written page. Run on an outline line holding
`[a](https://x/a)`, `[b](http://x/b)`, `[c](//x/c)` and `![d](https://x/d.png)`, it counted 4 and exited 2:
`inline()` reads an image inside text as a `!` and a link. The same `![e](https://x/e.png)` on its own
line is an image block, `data_uri` finds no such file, and the build goes on with "image not found,
skipped". `mailto:` and `#/2` links pass. The R8 review found the outline reference saying only an
`https://` link fails and the slides skill saying any external reference does; both now say the
above, and deck-build.test.sh asserts the count of 4.

## plugins/design-kit/scripts/scaffold-fill.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints argparse's own description) and the measurements in `required_fill`'s and `laravel_wrapper`'s docstrings.

### Module docstring

```text
scaffold-fill.py — write a scratch page body from the extracted component inventory.

WHAT IT DOES. Given the detected stack, a slug and design-system/components.json
(written by system-extract.py), prints the full scratch source file to stdout:
  - the ownership marker on line 1 (codebase-scaffold.sh's contract with cleanup);
  - one import per component — a relative path from the scratch directory to the
    component's source, or the alias from tsconfig.json/jsconfig.json `paths`
    (`@/components/Button`) when one covers it; Nuxt uses `~/`;
  - a comment block per component carrying its prop signature verbatim from
    components.json (name, type, default, required);
  - a `<section data-design-kit="strip">` rendering every component × every
    union-typed variant value, children text from --brief (or the component name),
    so the page opens with the real library in every real variant before the
    model composes anything;
  - for every `gaps` entry, a comment naming the file to open before using that
    component — the extractor's blind spot made visible, never guessed around.
Stacks: vite-react (tsx/jsx), next (page.tsx), vite-vue and nuxt (SFC with
<script setup>), laravel (Blade <x-…> tags derived from the view path),
laravel-inertia-react and -vue (an Inertia page that names a bare layout of its own:
a page-level layout outranks createInertiaApp's default `layout`, which in the stock
starter kits wraps every unnamed page in the signed-in AppLayout; React takes it in
an array because Inertia 3 reads a bare arrow there as a layout callback).

WHAT IT DOES NOT DO. It does not compile or type-check the imports — the dev
server's overlay is the check; it does not pass a required prop it cannot fill
(those lines are emitted commented out, naming the prop — a bare render of a
component missing `rows` threw and blanked the page in the simulation), and it does not
resolve barrel re-exports (a component exported only from an index file is
imported from its own source path). Without components.json the caller keeps the
plain template; this script is never on that path.
Standing: scripts/__tests__/codebase.test.sh drives the vite-react path with and
without an alias and the gap comment; the other stacks are exercised for shape only.
```

### required_fill

```text
(attrs, unfillable) for the required props not already set — the strip
renders every component it can without a runtime throw, and comments out the
ones it cannot fake rather than rendering them bare (measured 2026-09-22: a
DataTable with `rows` undefined threw and blanked the whole page).
```

### laravel_wrapper

```text
(open lines, close lines, note): `<x-app-layout>` only when the project defines
it (Breeze/Jetstream: app/View/Components/AppLayout.php or an anonymous
components/app-layout.blade.php); otherwise a standalone page carrying the first
`@vite([...])` directive found in the project's layouts, so the real stylesheet
loads; otherwise a bare page. Measured 2026-09-22: a fixture with only
resources/views/layouts/app.blade.php has no <x-app-layout> and the scratch page
would have thrown "Unable to locate a class or view for component [app-layout]".
```

## plugins/design-kit/scripts/system-extract.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints argparse's own description and usage) and one `#` block.

### Module docstring

```text
system-extract.py — extract a design system from a repo, a live URL, or a brand
asset directory into design-system/: tokens.json (DTCG-shaped), DESIGN-SYSTEM.md
(the plain `## Design system` block plus a component inventory) and kit.html (a
UI-kit page whose every card carries an `@dsCard` marker).

WHAT IT CATCHES. Every token it emits points back to a source line; nothing is
invented. A value that is not in the source does not appear, which is the rule
the model gets wrong from memory — it "remembers" a palette the repo never had.
Deterministic: same input, byte-identical output, so a diff of design-system/
after a re-run is a real change in the source.

WHAT IT DOES NOT CATCH. Repo mode reads text with regexes — no JS evaluation, so
a Tailwind config built from imports or functions yields only its literal
entries. URL mode fetches HTML and linked stylesheets without running JS, so
styles injected at runtime (CSS-in-JS, Tailwind CDN builds) are invisible; it says
so in the output. Naming (which of two primaries is THE primary) is the
reader's judgment, flagged, never decided here. Component "approximations" in
kit.html are static HTML carrying the real component's name, path and props —
they are not the component.

Standing: scripts/__tests__/system-extract.test.sh drives the three sources on
fixtures and asserts the output shape; the determinism claim is asserted by
running twice and comparing bytes.

Usage:
  system-extract.py <repo-dir | https://url | brand-dir> [--source repo|url|brand]
                    [--out design-system] [--kit-shell path] [--project-name X]
                    [--dry-run]
```

### Rendered source

Added 2026-11-09 (design-kit 0.13.0). `--source rendered` runs `system-render.mjs` with `node` and
takes its tokens as found: each keeps its value as the light mode, its element sources and its
`uses`. Its exit codes pass through (3 a missing Playwright or Chromium, 4 a page that did not
load), so `dk system` fails with the missing piece named instead of writing an empty record. A
`typography.size` token is a dimension: the kit renders it as a size specimen and the markdown as a
`Type sizes:` line, never as a typeface card.

Two review fixes before release (2026-11-09). A rendered run reads no stylesheet, motion, shadow or
component, yet `## Not found` listed "a dark mode (no … `prefers-color-scheme: dark` block …)" on
any page, including one that has a dark mode, and the system skill forbids deriving one. The
extraction now records the sections its mode never reads (`ex.unread`), and the markdown lists
them under `## Not read` and the kit's empty slots say "Not read (rendered mode)". And each token
now carries system-render's `roles` and `merged`, the only role hint a computed colour has.

### Blade class components

```text
A Blade view without @props may be the template of a class component
(app/View/Components/<Name>.php) whose promoted constructor parameters ARE
the props — Laravel's own convention; the Blade-first walk hid it (measured
2026-09-22 on a fixture: Alert.php's type/message/dismissible read as "no props").
```

## plugins/design-kit/scripts/deck-export.sh

Moved verbatim on 2026-11-30, with only each line's `# ` leader removed; the file keeps a three-line header, and `--help` prints its own usage text.

### Header (0.21.0)

```text
deck-export.sh <deck.html> --pdf|--pptx [--out <file>]

WHAT IT DOES. --pdf prints the deck (its print CSS is one 1280x720 page per
slide) with a headless Chromium-family browser: $DESIGN_KIT_BROWSER if set,
else the first found of Chrome / Chromium / Edge / Brave on macOS and Linux
paths, else a Playwright-installed chromium under the user's cache. --pptx
runs deck-export-pptx.mjs with pptxgenjs, read from
.cc-artifacts/design-kit/.cache/node_modules (at the git root, or under $DESIGN_KIT_DIR),
which this script installs ONLY when
DESIGN_KIT_PPTX_INSTALL=1 — the command sets that after the user consented.

EXIT CODES. 0 written · 2 usage · 3 a tool is missing (stderr says exactly
what to install or which consent is needed) · 4 the tool ran and produced
nothing usable. Standing: scripts/__tests__/deck-export.test.sh drives the
missing-browser path, the consent-gated pptx path, and a real PDF when a
browser exists on the machine running the harness. Nothing here proves the PDF
looks right — open it.
```

### 0.21.1, 2026-11-30 — through page-export.py

`--pdf` runs page-export.py (`--kind pdf`) with the browser this script's own lookup found and passes its exit code through, then checks the file starts `%PDF` as before. With no `DESIGN_KIT_DIR` it exports dk.sh's (`.cc-artifacts/design-kit` at the project root, found by the shared state-root block), so the page is served by the folder `dk` serves. The lookup, its no-browser message and exit 3, the usage line, the flags and `--pptx` are as they were; `--help` prints the header's two lines, which leave the sandbox, network and throwaway rules to page-export.py's header. `python3` is needed now: without it, exit 3. Parity and the control arm: § plugins/design-kit/scripts/__tests__/deck-export.test.sh.

## plugins/design-kit/scripts/board-export.sh

Moved verbatim on 2026-11-30, with only each line's `# ` leader removed; the file keeps a three-line header, and `--help` prints its own usage text.

### Header (0.21.0)

```text
board-export.sh — export a design board's artboards to PNG (one per artboard) or PDF.

WHAT IT DOES. `board-export.sh <board.html> --png [--board N]` opens
`file://…#board=N` in a headless Chromium-family browser at that artboard's own
frame size (read from the page's `<meta name="design-kit-board" content="N:WxH">`
tags; the shell isolates one artboard when the hash is set) and writes
`<board>-board-N.png` beside the file — every artboard unless --board names one.
`--pdf` prints the whole board through the shell's print CSS, one artboard per
page, to `<board>.pdf`. `--which` prints the browser it would use and exits.

BROWSER RESOLUTION, first hit wins: $DESIGN_KIT_BROWSER; google-chrome, chromium,
chromium-browser, microsoft-edge, chrome on PATH; the macOS app bundles for
Chrome, Chromium, Edge; a Playwright-installed Chromium under ~/Library/Caches or
~/.cache/ms-playwright. None found → the exact install hint, exit 3.

WHAT IT DOES NOT DO. No Safari or Firefox (their headless screenshot flags
differ; not wired). No scaling: PNGs are 1× at frame size. Standing:
scripts/__tests__/board-export.test.sh drives the no-browser exit and, when a
browser is present on the machine running it, one real PNG.
```

### 0.21.1, 2026-11-30 — through page-export.py

`--pdf` and each `--png` artboard run page-export.py (`--kind pdf`, or `--kind png` with the artboard's number and the size its meta tag gives) with the browser this script's own lookup found, and pass its exit code through; a run that fails at one artboard keeps the PNGs written before it, their paths printed. With no `DESIGN_KIT_DIR` it exports dk.sh's, as deck-export.sh does. The lookup, its install hint and exit 3, `--which` (render-check.py calls it), the flags and the exit codes are as they were; `--help` prints the header's two lines, which leave the sandbox, network and throwaway rules to page-export.py's header and no longer give Firefox's screenshot flags as the reason it is not wired. `python3` is needed now: without it, exit 3. Parity and the control arm: § plugins/design-kit/scripts/__tests__/board-export.test.sh.

## plugins/design-kit/scripts/deck-export-pptx.mjs

Moved verbatim on 2026-10-28, with only each line's `// ` leader removed; the script has no `--help`.

### Header

```text
deck-export-pptx.mjs <deck.html> <out.pptx>

WHAT IT DOES. Reads the native content of a design-kit deck — every
<section class="slide"> with its data-title, data-notes, headings, list items,
paragraphs, code blocks, big figures and data-URI images — and writes a PPTX
with real text boxes and pictures via pptxgenjs, so the deck is editable in
PowerPoint/Keynote/Google Slides. Not a screenshot exporter.

WHAT IT DOES NOT DO. Fragments, transitions, nested-list indentation beyond one
level and CSS theme colours are not carried; the theme's accent is read from
--dk-accent when present, everything else is PowerPoint defaults. Driven by
deck-export.sh, which owns the pptxgenjs install consent.
```

## plugins/design-kit/scripts/chromium.mjs

Written 2026-11-09 for design-kit 0.13.0 (roadmap 2026-11-07, Track 5 D6). Standing: `recorded`.

### Why one launcher

`motion-check.mjs` and `system-render.mjs` both drive Playwright, and the design track's rule is that
browser work runs on what the project already has: its own `playwright`, `playwright-core` or
`@playwright/test` (resolved from the project's `package.json` with `createRequire`, so Node's
`NODE_PATH` counts too), never an install. One module keeps the resolution order and the "installs
nothing" message in one place, the way `board-export.sh --which` does for the shell scripts.

### Launch order

An explicit `--browser` / `DESIGN_KIT_BROWSER` (the variable `board-export.sh` already reads), then
Playwright's own Chromium, then `channel: 'chrome'`. Measured 2026-11-09 on the author's machine: the
only Playwright on disk (1.65.0-alpha in the npx cache) wanted `chromium_headless_shell-1252` while
the cache held 1234 and 1248, so its own launch failed with "Executable doesn't exist"; the installed
Google Chrome 156 launched through `channel: 'chrome'`. Without the third step the scripts would have
reported a missing browser on a machine that has one. Every failed step's first error line is
printed with the exit 3, so "missing" is never a guess.

## plugins/design-kit/scripts/motion-check.mjs

Written 2026-11-09 for design-kit 0.13.0 (roadmap D6, dk5). Standing: `recorded`.

### Why it exists

`/design-kit:motion` told the model to write the recorder per project from the snippet in
`references/capture-export.md`; each project got its own copy and none of the skill's motion rules
was checked by anything. The script is that snippet generalised (fake clock, whole-millisecond
steps, `__start` inside the same evaluate as the seek, every animation paused and seeked from the
mark it was created under) plus the checks.

### The rules and their numbers

Taken from `skills/motion/SKILL.md` Part B and `references/motion-system.md`: the cheap set is
transform, opacity, filter and clip-path ("Cheap properties only"); a layout property is a fail and
any other property a warning, because the roadmap item asked for "no layout-shifting properties"
and a colour tween does not re-lay out the page. The duration band 500–1100 ms is the Values table's
span: the 0.5 s dissolve is the shortest CSS motion it names, the 1.1 s slow wipe the longest;
stories, typing and accents run on the JS clock, so a longer CSS animation is either a loop the
capture seek restarts or a value the table does not have. 16 ms or less is exempt so a reset class
and the common `0.01ms !important` reduced-motion override do not fail. Blur 14 px is "animated blur
≤ 14 px". Reduced motion: the skill renders the still frame, so the second pass, under
`reducedMotion: 'reduce'`, fails on anything but opacity still moving.

### JS-driven motion

A `MutationObserver` on `style` attributes, installed before any page script, records each changed
inline property per element; three changes is the threshold, so a style set once at start-up is
not "animated". Durations are not checked there: an inline tween has no declared duration.

### Exit codes

0 held, 1 broke, 2 usage, 3 missing Playwright or Chromium, 4 not measured (page did not load,
recording failed, or nothing animated). Nothing animated is 4, not 0: a check that saw no motion has
not cleared any.

### Review fixes before release (2026-11-09)

Each reproduced on the ff1d37fd build and now a harness case.

- **Page-paused animations.** Every animation was paused and seeked from first sight, so
  `@media (prefers-reduced-motion: reduce) { .orb { animation-play-state: paused } }` was played
  and failed reduced-motion. A CSS animation's computed `animation-play-state` is now read each
  frame, and any animation already paused when first seen is left alone until the page plays it.
  One that never ran is not judged. Residual: a JavaScript `pause()` after the recorder took the
  animation over is indistinguishable from the recorder's own.
- **`.finished` chains.** A paused animation never resolves `finished`, so a page chaining a
  second animation on it stalled. An animation whose seek time reaches its `endTime` is now
  `finish()`ed once and left alone.
- **Inline motion** is limited to properties that move something when rewritten: layout, the
  cheap set and a list of paint properties (colours, shadows, radii, positions). A `display` or
  `z-index` swap written 3+ times had drawn paint warnings and a reduced-motion fail.
- **Names in the table.** Element ids, classes and animation names are page-controlled; they are
  reduced to `[\w#.:()-]` and capped (80, and 40 for a name) before they reach the markdown table.
- **--static times.** A shorthand with no literal time is 0s, and an item at or under 16 ms is
  now dropped, not judged: `.snap { transition: height 0s }` had failed layout-property and
  reduced-motion. A time held in `var()`/`calc()` is unknown, so its duration is `null` and one
  note counts them; a whole-`var()` transition no longer falls back to `all`.
- **--static reduce path.** It is an `@media` prelude naming `prefers-reduced-motion`, or a script
  with a `matchMedia(` call and the query, both with comments stripped; the bare words anywhere had
  counted. A branch under `not (…: reduce)` or `(…: no-preference)` is the motion branch, judged.

## plugins/design-kit/scripts/system-render.mjs

Written 2026-11-09 for design-kit 0.13.0 (roadmap D6, "the dembrandt idea"). Standing: `recorded`.

### Why it exists

`system-extract.py`'s url mode fetches HTML and stylesheets and runs no JavaScript, and says so: an
SPA or a CSS-in-JS site yields next to nothing. The rendered source reads what the browser computed
instead. The idea of extracting tokens from a rendered page's computed styles is dembrandt's, as the
roadmap names it; this was written from that one-line description, without reading its code.

### Names are values

A computed style carries no role, so the names are the values (`color.1f2937`, `spacing.16px`;
`.` in a value becomes `_` because DTCG names cannot hold a dot and `flat()` splits paths on it).
Naming one of them "primary" would be the invented token the system skill forbids; the skill sends
the naming back to the source.

### Clustering

Colours: opaque sRGB within RGB distance 8 of a more-used colour of the same alpha merge into it (the
more-used one names the cluster); alpha 0 is dropped; `oklch()` and `color(srgb …)` convert, any
other space is kept as written under a slug name. Font family: the first family of the computed
stack, generic families dropped (a system stack is not a family). Dimensions: px rounded to 0.5,
zero and negative dropped, the first value of an elliptical radius. Anything used once is dropped
(`--min-uses 2`). The same samples give byte-identical output; `--dump-samples` / `--samples` exist
so a read can be re-clustered and so the harness can test clustering with no browser.

### Review fixes before release (2026-11-09)

- **`uses` counts elements.** One `<div style="padding:13px;border:1px solid #e2e8f0;border-radius:7px">`
  produced spacing 13px, colour e2e8f0 and radius 7px at 4 uses each, past `--min-uses 2`. A
  sample now carries its element's index, and a value counts each element once; a dump without
  the index counts samples, as before.
- **Visibility** is `checkVisibility({opacityProperty, visibilityProperty})`, which also sees an
  ancestor at opacity 0; the element's own computed opacity missed a hidden wrapper's children.
- **The page background.** `html` was never sampled and `body`'s background is one sample, so
  `--min-uses 2` always dropped the base colour. `html` is sampled, `html` and `body` are sampled even at
  zero height, and their background is exempt from `--min-uses`.
- **No margins.** A computed margin is a used value: `margin: 0 auto` at 1440 px read as
  `spacing.120px`. Only padding and flex/grid gaps are read; a margin scale is not inferred.

## plugins/design-kit/skills/ (prompt sweep, 2026-12-19)

Every SKILL.md and the references each tells the model to read, checked against dk.sh, the scripts
it wraps and the harnesses each Standing line names (two read-only reviewers swept the files, each
finding re-checked here before an edit). What was wrong, by kind: no skill had a headless path for
its AskUserQuestion steps; four flags or commands did not exist as written (`--theme` on boards,
`film.py sheet` without its required `--out`, `dk bundle` in a hook line, `doctor` on the hand-rolled
path); three skills said every call goes through dk.sh while calling scripts directly (system dry
run, slides build, handoff-drift), and slides built the deck twice; two gate claims had no failing
case (deck-build's https refusal, film's probes and loudness), now added; "exactly one title" was
never checked, only a missing one; the film encode recipe blended the wrong subframes
(`select=not(mod(n,4))` keeps subframes 4k-3..4k; measured with a 240 fps luma ramp: output frame 1
averaged inputs 1-4, and with `eq(mod(n,4),3)` plus `setpts=N/(60*TB)` it averages 4-7), kept the
2x capture at double size, and re-encoded the mastered AAC; motion's recorder command left out the
viewport and scale its own reference requires. Cut as repeats: in-codebase's Entry, which restated
Procedure 1-6 in a different order, and artifact's Building one step 3. Left as found: the `dk.sh`
header's "one permission rule" line (printed by `dk --help`; README now names the exceptions).

R8 review, the same day. Design, artifact and slides told the model to start `notes --wait` again
"while the page is open" after each empty 600 s, with nothing that ends it and no headless rule, so a
`-p` run could wait on notes nobody can send. Now headless starts none, and an interactive wait is
started again at most twice; after that unread-pick.sh counts what arrived at the user's next prompt
(its header: "COUNTING what dk notes would hand out"). In-codebase's headless plan-only run called
`--consume`, using up the pick a later interactive run would render; it reads `dk.sh decision
--latest` without it. Film's delivered contact sheet went to `.frames/`, the directory step 2 calls
unlisted; it goes to `<ws>/sheet/`. dk.test.sh asserts the headless and re-arm words; all four
skills were red on the text before.

Upstream claims re-read on 2026-12-19 with curl (the R8 reviewer had no network):
- HyperFrames README (raw.githubusercontent.com/heygen-com/hyperframes/main/README.md): "Requirements:
  Node.js 22.19+ and FFmpeg"; `npx skills add heygen-com/hyperframes  # pick "Core Skills" in the
  picker`, and "A non-interactive or agent run of `npx skills add` without `--skill` installs all 10
  skills", while "`npx hyperframes skills update` installs exactly the core set". The film skill named
  the picker command, which an agent cannot drive; it names `npx hyperframes skills update` now.
- Remotion (www.remotion.dev/docs/ai/skills): "In a Remotion project, install them by running: npx
  remotion skills add", else `npx skills add remotion-dev/skills`. As the skill says.
- Claude Code commands page (code.claude.com/docs/en/commands.md): `/design consent`, `/design
  revoke`, `/design-login` "Removed in v2.1.349, because standalone Claude Design at claude.ai/design
  has closed"; `/design-sync` "Publish your repo's React design system to claude.ai as a Design System
  artifact"; no `/design sync|import|export` row. As the README says. The same page lists bundled
  `/slides` and `/motion` skills, which the README's host section does not name yet. Named the same
  day from that page's rows: `/slides` needs v2.1.265+, artifacts and the Slides template; `/motion`
  needs v2.1.323+, the Desktop app or a cloud session ("not in the terminal or IDE extensions") and a
  Team or Enterprise account; both are absent on Bedrock, Google Cloud's Agent Platform, Microsoft
  Foundry and Claude Platform on AWS. The README's split by where the result lives and what it starts
  from (a brief, or a design in hand) is this plugin's judgment, not the docs'.
- `anthropics/skills` holds `skills/pptx/SKILL.md` (HTTP 200).
