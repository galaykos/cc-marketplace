# ui-ux: the comment text moved out of the code (2026-10-04)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-ui-ux.md § <heading>`. taskmaster's `plugins/taskmaster/hooks/preview-guard.sh` is the twin of the first file, identical save its TWIN line, and points at the same heading. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/ui-ux/hooks/preview-guard.sh

### Header: the failure it exists for

```text
PreToolUse guard on the Artifact tool.

The failure this exists for: a visual decision gets published as a remote
artifact instead of served from the local preview server. The skills that
route to that server (visual-decisions, ui-ux:theme) load by JUDGMENT, so a
run where they never load never sees their rule — that is exactly how it goes
wrong. This fires on the tool call instead.
```

### Header: the tiers

```text
TIERED, because the strong signal is absent in precisely the population that
needs guarding. An earlier version keyed solely on taskmaster-docs/mockups/
existing; that directory is only ever created by the flows whose non-loading
IS the root cause, so the guard was silent exactly when it mattered and noisy
afterwards (one server start arms it for the life of the checkout).

  STRONG — a per-purpose preview basename, or a path under a mockups docroot,
           or a mockups docroot present in this project: ask EVERY time, with
           the mockup rule.
  WEAK   — any other .html artifact: ask ONCE PER SESSION to confirm the remote
           publish is intended — a note proved ignorable, and a for-you page
           must not slip out.
  NONE   — not .html (a markdown report is not a mockup): silent.
```

### Header: why the weak tier is bounded and the strong tier is not

```text
WHY WEAK IS BOUNDED AND STRONG IS NOT. Every Artifact .html is a remote
publish, so the weak signal never clears: the tier asked on every HTML
artifact for the life of the session, which is a standing veto in the name of
a CONVENTION (render it on the local preview server) rather than a blast
radius. One deliberate answer is what a convention is worth; the rest is noise
the user learns to click through, which costs the STRONG asks their weight
too. Bound pattern: comment-discipline/hooks/scan.sh and
taskmaster/hooks/clarify-gate.sh, once-per-session for the same reason.
STRONG stays unbounded — unreleased design work leaving the machine is blast
radius, not convention.
```

### Header: honest limitation

```text
HONEST LIMITATION. After the session's first plain-.html publish, the next one
goes unasked: a different for-you page, or a retry of the one just denied. The
tier buys one deliberate answer per session and is not a standing veto; the
population the guard exists for (STRONG) is unaffected. With no session_id in
the hook input the bound cannot be recorded, so the tier falls back to asking
every time — an ask can never wedge a session, so failing toward the question
is safe here, the mirror of a deny gate, which must fail toward allowing.
```

### Header: fail-open

```text
Fails open on any error: a broken guard degrades to a no-op, never to a
blocked tool call.
```

### Header: the twin and the off-switch

The first line is the ui-ux copy's TWIN line as it stood; the file keeps it cut after "save this line.", which is all `pc_twin_files` reads.

```text
TWIN: plugins/taskmaster/hooks/preview-guard.sh is an identical copy save this line. ui-ux
ships the theme flow but declares no taskmaster dependency, and a user may
install ui-ux without taskmaster — without its own copy that path would have
no mechanical guard at all. ${CLAUDE_PLUGIN_ROOT} is per-plugin so the file
cannot be shared; change one, change both. With BOTH plugins installed the
guard fires twice on the same call — an extra line in one prompt, which is
the cheap side of the trade against leaving ui-ux unguarded. On the WEAK tier
not even that: both copies hash the same session_id to the same marker, so the
mkdir race leaves exactly one asker.
OFF-SWITCH. Until 2026-09-15 this guard had none: the only way out was
uninstalling the plugin. With BOTH twins installed it asks twice on a strong
signal (see TWIN above), which makes "turn it off here" a real need.
```

### The docroot walk

```text
Walk UP looking for the docroot. A git worktree or a session started in a
subdirectory would otherwise miss it — taskmaster-docs is untracked wherever the
project ignores it (as this marketplace does), so a worktree may not carry one
even while the shared server is live. The walk does not depend on that either way.
```

### Strong signal: the artifact first

```text
The artifact itself is the more reliable signal than project state.
```

### The weak tier's one ask per session

```text
WEAK only: one ask per session (see header). Keyed by session and NOT by
path — the convention is answered once, not once per page. Recording it is
what makes this the session's one weak ask, so the mkdir comes first; a
marker that cannot be recorded at all leaves the old unbounded behaviour.
```

### PREVIEW_PORT validation

```text
Never interpolate an unvalidated env value into text shown at a permission
decision: jq keeps the JSON well-formed, but a crafted PREVIEW_PORT would
still read as prose in the guard's own authoritative voice.
```

### The payload cwd

```text
.cwd is the session root; $PWD is only this script's cwd, so prefer it.
```
Editor's note (2026-10-04): false as moved — the payload cwd follows the model's cd.

### 2026-12-22: only the mockups folder

The tiers above are gone. The Opus 5.6 audit (finding s1, 4) ran the guard twice in one session on an unrelated `report.html` in a project with a mockups folder: it asked both times, because a docroot at or above the cwd promoted every page to the strong tier. An unattended run has nobody to answer. The owner chose to ask only for pages under a mockups folder. So the docroot walk, the reserved basenames and the once-per-session weak tier went, with the marker and its sweep (`preview-guard-pins.test.sh` pinned only that sweep and was deleted). What the weak tier was for is lost: a run that never loads the preview skills, and so saves a mockup somewhere else, publishes it with no ask. A relative path is now joined to the payload's cwd, since the folder is all that counts. Standing: gate, `scripts/smoke/preview-guard-tests.sh` (three of its silent cases fail on the previous hook, run 2026-12-22).

## plugins/ui-ux/hooks/palette-default.sh

### Header: the shebang

```text
Absolute-path shebang (not `env bash`): the fail-open guarantee must hold even under a
stripped or broken PATH, where `env bash` itself exits 127.
```

### Header: what it names

```text
PostToolUse on a written UI file. Names the category-default accent — the indigo/violet/
purple band — when it arrives through Tailwind utility classes or a literal default
swatch, i.e. through the channel a stylesheet-reading check cannot see.
```

### Header: why this exists and why here

```text
WHY THIS EXISTS AND WHY HERE. craft-layer's `divergence.mjs` already grades this, and
grades it harder: `utility-palette` there is a GATE with a waiver lane. But that file is
invoked only by `/craft-layer:audit` step 4 — a `/craft-layer:craft` run reaches it only
because craft step 7 calls that command, which is one call site, not two. A plain
"build me an app" turn runs neither. Measured, not assumed: in a control/treatment run
on 2026-08-17, a Laravel build shipped 23 indigo utilities across 5 Blade views with
every gate green, because none of them was on that path. The reach asymmetry:
craft-layer NEEDS ui-ux — a README notice and a plugin-scout companion line, not a
manifest key, since no plugin may declare `dependencies` (retired with the suites,
2026-09-26) — so a craft-layer install that followed its README carries this hook,
while ui-ux is routinely installed where craft-layer is not.
PostToolUse fires on any write, so this is the reach half of a rule craft-layer
already owns the depth of.
```

### Header: standing

```text
STANDING: advisory. `additionalContext` is not a blocking key and this exits 0 on every
path. It is deliberately NOT a gate: a violet brand is a legitimate answer, and the only
thing separating "chose it" from "reached for the default" is intent, which no script
reads. craft-layer's gate can demand a written waiver because a craft run has a contract
to write it in; a bare edit has nowhere to record consent, so blocking here would punish
the legitimate case with no way to say so.
```

### Header: limitation

```text
LIMITATION (honest scope — the four laws, see
.claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws"):
  - It counts a hue, never a composition. Three equal cards, a ribbon on the middle one
    and a centred hero are the rest of the fingerprint and are not detected here.
  - Literal class strings only. A palette assembled in a variable, behind `cn(...)`, or
    arriving through a component prop is invisible.
  - The hex list is the DEFAULT swatches by value, not a hue range. Reading hue from hex
    would be wrong at this band: sRGB puts indigo-500 (#6366f1) at 238.7 degrees, far
    below the 275-315 band those same swatches occupy in oklch — the mismatch recorded
    in craft-layer's CHANGELOG 0.47.0. A short literal list is honest; hue math here
    would silently miss the exact colours it names.
  - PostToolUse: the file is on disk already. This informs the NEXT edit.
  - Its cost is unmetered by construction — context-budget.sh measures the dynamic
    channel with one synthetic Edit that is not a UI file, so this scores 0 while
    emitting ~70 tokens on a real hit. The one-shot below is what stands in for a meter.
```

### Header: off switches

```text
Off switches: CC_REMIND=off silences every advisory nudge in this marketplace;
CC_PALETTE=off silences only this one.
```

### Header: fail-open

```text
FAIL-OPEN: missing jq, unreadable file, unwritable state dir, or any error exits 0.
```

### Header: state at the project root

```text
STATE AT THE PROJECT ROOT (state-root block below), not the payload cwd. The cwd
follows the model's `cd` — measured 2026-09-25 (finding 2,
rationale/2026-09-25-session-plugin-usage-review.md): one session's cwd moved through
app/Enums, app/Models and the root, so a per-cwd state dir is a new one-shot in every
directory and "says so once per session" became once per directory.
```

### The cwd test

Stale on the day it moved: `cc_state_root` also returns 1 for a cwd that no longer exists, so the `-d` test is no longer the only guard, and the state dir sits under `CLAUDE_PLUGIN_DATA` when the host sets it.

```text
-d, not just -n: the state-dir `mkdir -p` below RECREATES a project directory the
session deleted, three levels deep, from a payload field nobody validated
(overseer/hooks/track-read.sh:30-31 is the shape this copies).
```
Editor's note (2026-10-28): the `track-read.sh:30-31` line number above is stale; the shape is the line in `plugins/overseer/hooks/track-read.sh` holding `[ -n "$cwd" ] && [ -d "$cwd" ] || exit 0`.

### The context key

```text
CONTEXT KEY, hashed before it becomes a filename. The key is normally an absolute
path; interpolated raw it names a file whose parents never existed, every write fails,
and the one-shot below silently stops bounding anything. See the authoring-hooks skill,
references/one-shot-state.md. Gated by pc_context_key and pc_marker_key.
```

### The three families

```text
The three families whose oklch hues sit inside craft-layer's 275-315 default band:
indigo ~277.1, violet ~292.7, purple ~303.9. Neighbours are outside it — blue ~259.8,
fuchsia ~322.1 — so the list is derived from that band rather than from taste. If the
band moves, re-derive; never extend by feel.
```

### Default swatch values

```text
Default swatch VALUES, matched literally — see the limitation note on hue vs hex.
```

### Unwritable state

```text
A bound that cannot be recorded is not a bound: unwritable state means silence rather
than the same nudge on every edit for the rest of the run.
```

### The state dir's .gitignore

```text
the state dir ignores itself
```

## plugins/ui-ux/scripts/__tests__/palette-default.test.sh

### Header

```text
Fixture tests for hooks/palette-default.sh. Picked up by the shared CI step globbing
plugins/*/scripts/__tests__/*.test.sh.

The FIRST fixture is the real regression this hook was written for: on 2026-08-17 a
control/treatment run shipped 23 indigo utilities across 5 Blade views of a Laravel
build, with every gate in this marketplace green, because craft-layer's equivalent gate
runs only inside a craft run. If that fixture ever stops firing, the hook has lost the
only failure it is known to catch.

The silence cases carry equal weight. An advisory that fires on a deliberate palette is
noise, and a reader who learns to skip it has lost the signal too.
```

### fire(): a fresh cwd and the real payload shape

```text
Each call gets a fresh cwd so the one-shot never masks an unrelated case. The payload
carries a path-shaped transcript_path — the shape the host actually sends, which is what
pc_harness_payload exists to require after three hooks shipped broken without it.
```

### Case 4: neighbouring hues

```text
Flagging them would make the family list taste rather than a derivation.
```

### Case 8: a deleted cwd

Stale on the day it moved: the hook no longer builds `$cwd/.claude/ui-ux`; it resolves the state dir through `cc_state_root` and `cc_plugin_state`.

```text
The hook `mkdir -p "$cwd/.claude/ui-ux"`. With only `-n` on the payload field, a session
whose project directory was deleted got it resurrected three levels deep — the live
repro in the 2026-09-22 panel (architecture finding 1).
```

### Case 9: a subdirectory cwd

```text
The payload cwd follows the model's `cd` (measured 2026-09-25, finding 2 of
rationale/2026-09-25-session-plugin-usage-review.md). State must land at the repo root,
never under the subdirectory, and a later edit from the root must see the same one-shot.
```

## plugins/ui-ux/hooks/ui-check.sh

Written 2026-10-27 when the hook shipped (ui-ux 0.32.0), not moved from the code. Standing: `recorded`.

### Why it exists

`rationale/2026-09-25-session-plugin-usage-review.md` (P1): 34 UI worker subagents made 0 browser calls, and the one 2-minute browser check found two defects the review cycles had missed (two nav items highlighted at once; Generate enabled with no provider configured). Playwright was available throughout; what stopped the walk was access (a password the model correctly would not type, data and API keys that did not exist). So the hook asks for the walk, and the reason it sends lets the model answer in one line why it cannot, rather than demanding a render it may be unable to do.

It is a ui-ux Stop hook, not a candor clause (decision 2026-10-27, `.claude/overseer/decisions.md`): ui-ux is installed by people doing UI and already declares the UI file shapes in its lane, and candor's Stop gate stays about honesty.

### What it decides, and why that way

Every rule errs toward silence: a wrong block costs the person a turn, a wrong "checked" costs one missed reminder. Two reviewer lenses (correctness, false-block adversary, about 150 fixture cases) set that order on 2026-10-27, a re-check found two more false blocks and nine misses the same day, and the rules below are those findings as decided.

- **The window.** A browser call clears every edit before it. A turn opener clears only the session's own edits: the person's prompt (text, or content that starts with an image), and a `<task-notification>`. Not a turn opener: `isMeta` records, compact summaries (`isCompactSummary`), and other frames (`<system-reminder>`, `[SYSTEM NOTIFICATION`, `Stop hook feedback:`, `<local-command-`). So an edit made during the hook's own continuation is not raised at the end of a later, unrelated turn, while a background subagent's edits survive the notification that reports its completion.
- **Once per edit.** The per-session state file holds the newest edit's timestamp, what was done (`blocked`, `declined`, `noticed`) and, while declined, the blocked edit's timestamp. The check acts again only on a strictly newer edit. Keying on the newest edit's id let the eight-command Bash window shift which edit read as newest, and the same edits blocked twice.
- **Declined.** After a block, a later decision that finds no browser call after the blocked edit prints instead. The decline ends with a browser call, the person's second prompt since the block, or a Bash dev-server start (`npm|pnpm|yarn run dev|serve|start`, `vite`, `next dev`, `php artisan serve`). It stands down on `stop_hook_active`, which every Stop hook shares, so another hook's block also defers it.
- **Availability.** A `deferred_tools_delta` in the session transcript decides alone: added and re-added names minus removed ones, pending servers ignored, matched on `playwright`, `browser_`, `chrome`, `puppeteer`. A screenshot tool is evidence of a call, not of a browser. Without a delta, settings decide: `enabledPlugins` local over project over user; user and local MCP servers minus `disabledMcpServers`; `.mcp.json` servers only once approved (`enableAllProjectMcpServers` or `enabledMcpjsonServers`) and not in `disabledMcpjsonServers`. Unsure prints "no browser check was seen", since a browser tool it does not recognise may exist.
- **Subagents.** Finished ones (`.meta.json` says `"finished": true`, the join `scripts/turn-cost.sh --workflow` uses) are read, and every call is ordered by its record `timestamp`. The check stands down, recording nothing, only for a running background agent (`"requestShape": "background"`) whose transcript changed in the last 30 minutes and holds UI or browser words, matched in any case. Any other running subagent is skipped and the stop is judged now. A line that does not parse drops only its subagent; in the session transcript it silences the check, since it could be the browser call. A record with no timestamp takes the previous timestamped record's in the same file.
- **Paths.** Judged root-relative, the root being `cc_state_root` of `CLAUDE_PROJECT_DIR`, else of the cwd. A leading `.claude/worktrees/<name>/` is set aside first, so an isolated-worktree subagent's edits count. Never counted:
  - dot-directories and `taskmaster-docs/` at the top;
  - `dist`, `build`, `out`, `coverage`, `storybook-static`, `node_modules`, `.next`, `.nuxt` and `.svelte-kit` at any depth;
  - tests, mocks, e2e, specs, stories and `setupTests.*`.

  A relative Bash target is skipped when the command, heredoc bodies aside, holds `cd ` or `pushd `, and is otherwise resolved against the record's `cwd`. A redirect that only moves file descriptors (`2>&1`, `>&2`) or goes to `/dev/null` is not a write and does not use up the eight-command window. An Edit, Write or MultiEdit whose `tool_result` has `is_error: true` is not an edit; an edit later reverted still counts.
- **Browser evidence.** A tool name holding `playwright`, `browser_`, `chrome`, `puppeteer` or `screenshot`, in any case. Or a Bash command segment holding `playwright`, `puppeteer`, `cypress`, `dusk`, `browser`, `test-storybook`, `wdio`, `lighthouse`, `lhci`, `pa11y`, `e2e`, `chrom`, `--screenshot`, `--headless`, `backstop` or `axe`. That segment must not be run by a reader, writer, VCS or `cd` command (`cat`, `grep`, `git`, `echo`, `tee`, `cp`, …), nor be a package install (`npm i`, `pnpm add`, `npx playwright install`, …); quoted text is masked first. A command holding a heredoc is judged on `cc_strip_heredoc_bodies inert` output: a body a shell runs is kept, one written to a file is not. Only the newest eight such commands since the last certain check are judged; one older than that check changes nothing, and past eight none counts (2026-12-19; before, the older ones counted as checks). A write and a check in one command count in that order. A subagent's Bash command needs evidence the browser opened the app (2026-12-19, below).
- **No `declare -A`.** The fix list asked for one to dedupe file names; `/bin/bash` on macOS is 3.2, which has none, so the dedupe runs in the awk pass instead, with no per-event process either way.
- **State it cannot save** prints instead of blocking: an unrecorded block would repeat on every stop.

### What it misses

- SubagentStop is not hooked: a subagent ends its own turn unchecked, and only its parent is sent back.
- The live host's display of `systemMessage` on a Stop block was probed for candor's gate on CLI 2.1.310, not for this hook.
- Browsers it does not recognise: a tool or command holding none of the words above (a node script driving Playwright under another name, `curl`, `npm test` wrapping Playwright), or a browser run hidden in quotes (`bash -c '…'`).
- It reads too much as a check: the words are substrings, so `npx eslint e2e/`, `taxes` or a `chrome-ext` path count. That costs a missed reminder, never a wrong block. A task notification hides the session's own edits made before it.
- Writes it cannot see: interpreter, `cp` and `mv` writes, and the rest `cc_bash_write_targets` lists in its header; past the eight newest Bash commands that could write a UI file, none is read.
- A CLI that writes no `finished` flag reads every subagent as unfinished: a recent background one doing UI work stops the check, any other is skipped. Subagents nested below `subagents/` are not read.
- Only lines that can hold an event are parsed: a tool call naming a UI extension, a browser or dev-server word, a tool list, an error result, or a prompt. A truncated line holding none of those is not seen.
- Timestamps compare as strings in the CLI's ISO form; an edit whose file has no timestamp before it stands the check down. A file reached both by an Edit and by a Bash write can be counted twice in "and N more".

### Cost

Median over 5 runs (2026-10-27, Linux, jq 1.8.1), first stop then the repeat stop that finds its state file: 31.0 ms on a 2 MB transcript that ends in a block; 66.8 / 63.5 ms with 1,000 UI edits; 286.8 / 283.1 ms with 6,000; 227.6 / 225.4 ms on a 50 MB transcript beside 100 finished 0.5 MB subagent files, 20 of them with UI edits (105 MB in all); 7.6 ms when no UI file appears. The repeat stop saves little because reading dominates, not the walk. jq compiles a regex on every `test()` call, so per-record checks are `contains`/`endswith`, and awk passes on only the lines that can hold an event: the same 105 MB took 1,131.8 ms when every tool-call line was parsed.

### Comments moved from the code (2026-10-28)

Moved verbatim on 2026-10-28, with only each comment's `# ` leader and indentation removed; the file keeps a one-line form of each.

The event lines:

```text
One line per event: time (inherited within a source when a record has none), source (m session, s<n> subagent), then U UI edit,
  C Bash command that may write one, B browser call, W browser word in a command holding a heredoc, S dev-server start,
  P the person's prompt, N another turn opener, F failed tool call, D0/D+/D- tool list, X bad line.
Only lines that can hold one are parsed; jq compiles a regex on every test() call, so per-record checks are string checks first.
```

The summary pass:

```text
Calls interleave by time. A bad session line silences the check (it could be the browser call); a bad subagent line drops that subagent.
A browser call clears every edit before it; a turn opener clears only the session's own. Printed: availability from the tool list
  (unknown without one), the last browser call, unique UI files, prompts and a dev-server start since the decline anchor, then edits newest first.
```

The decline:

```text
After a block with no browser call since, the session declined: print, until a browser call, the person's second prompt since the
  block, or a dev-server start.
```

### 2026-12-18: once per unchecked file set in a turn chain

A coordinator was sent back after each subagent's UI edit (about 12 times in one run; 39 of 74 hook blocks across 12 sessions in the 12-18 re-measure). Three causes, found by replaying two harvested coordinator transcripts: a subagent's browser call or dev-server start ended the parent's "declined" state (`sed -n 1,80p vite.config.ts` and `lerd vite:start` counted as starts); the same files blocked again whenever that state ended; a file a subagent had checked in a browser and touched again blocked the parent. Now only the session's own browser call or dev-server start, or the person's second prompt, ends "declined". The state file's first line carries the chain key (the time of the person's last prompt) and its second the base64 paths named, by a block or a print, since then. Replays: 6 → 2 and 11 → 7 blocks, none added. Residuals: heredoc text naming a browser or "vite" still re-arms; a subagent's `node walk.mjs` browser walk is unseen; Bash-written files are never marked as checked.

### 2026-12-19: a subagent's real check answers a block; a script name is not a check

Findings M7 and L11 and the residuals above (`.cc-artifacts/marketplace-focus-2026-12-18/open-findings.md`), fixed in ui-ux 0.36.0.

- **L11 first, because M7 rests on it.** Any browser word in a subagent's Bash command (`npm run test:e2e`) marked every pending file checked. A subagent's command now counts only when `opens_app` holds: it names a local app URL (`http(s)://` with `localhost`, `127.0.0.1`, `0.0.0.0`, `[::1]` or a `*.test`/`*.localhost` host, or a bare `localhost:<port>`), holds a driver word (`OPEN_WORDS`: `playwright`, `puppeteer`, `cypress`, `dusk`, `chrom`, `selenium`, `webdriver`, `wdio`, `lighthouse`, `lhci`, `pa11y`, `backstop`, `axe-core`, `--screenshot`, `--headless`; not `e2e`, which names a script), and runs a checker segment (`is_check`) or an interpreter (node, deno, bun, tsx, ts-node, python). A subagent's browser tool call counts as before. The session's own Bash keeps the looser word rule: there a wrong "checked" costs one reminder, while a subagent's marks files the parent never sees checked.
- **M7.** A block answered by a subagent's browser call read as declined, so the next UI edit in the chain only printed. The 12-18 change had stopped every subagent browser call from re-arming because script names counted. With L11 a subagent's call is evidence, so any browser call now re-arms (`lastb` from every source); a dev-server start still re-arms only from the session. `ui-check.test.sh`'s case "a subagent's browser call after the block answers it" went from a print to a block on purpose.
- **The walk script.** A subagent's `node - <<'EOF'` walk is judged with its heredoc body kept: `cc_strip_heredoc_bodies` gets a reader ERE naming the interpreters. `node walk.mjs` reads the first three script files the command runs (64 KB of each, relative to the record's cwd, else the root) for a local URL and a driver word. The awk prefilter passes a subagent's interpreter-runs-a-script line (`RUN_SCAN_RE`), which also brings a finished subagent with no UI or browser word into the read set.
- **Heredoc text.** A dev-server word beside a heredoc (`Y`) is judged on the command with its bodies stripped, so `cat > notes.md <<'EOF'` naming vite starts nothing. A browser word beside one (`W`) is judged only when newer than the last certain check, the newest eight, and past eight none counts.
- **`verb` and empty segments.** The shared `segs` split feeds `is_check`, `interp` and `scripts`. An empty segment (`a && (b)`) has no verb; `// ""` keeps `ascii_downcase` from failing the whole jq pass, which through `pipefail` would silence the hook.
- **Cost.** At most eight judged commands per kind per stop. Measured 2026-12-19 on harness-shaped fixtures, mean of five stops: eight subagent runs of a script file, each read, add about 53 ms to a 24 ms stop; eight session heredoc commands about 25 ms. Not re-measured on the harvested transcripts.
- **Misses.** A subagent check aimed at a remote preview or at `$BASE_URL` does not count; a local URL in a script that never opens it does; a walk script deleted before the stop is unseen.

### 2026-12-19: the person's prompt is the human-prompt block's

`ui-check.sh` pastes `templates/blocks/human-prompt.md`. A session `P` is `human` after `ide_skip`, or `typed` (drift.sh's def, kept equal: a slash command whose `<command-args>` holds text); `N` is a task notification, read on `lead`. Before, every non-meta user line whose first text block missed `FRAME_RE` was a prompt: the `<command-name>/plugin` and `/reload-plugins` lines the host writes with empty arguments (non-meta in this repository's own transcripts), a relayed `<hc from=…>` or "Another Claude session sent" message. Each cut the files named since the person last spoke and counted toward the two prompts that end a decline. The text read is now every text block joined, not the first. A custom command typed with no arguments (`/ui-ux:build` alone) is no longer a prompt either: its body arrives as an isMeta line, and nothing in the command line tells it from `/model`. Standing: gate — `ui-check.test.sh` "a bare slash command (/reload-plugins) is not the person asking: the edit before it blocks" fails against the previous filter (run 2026-12-19); the copy by `pc_shared_blocks`. No ui-check case runs `typed`; `drift.test.sh` runs drift's copy.

### 2026-12-19: review R3 (findings 1, 2, 13, 14)

- **A prompt that opens with markup is the person's (1).** The block's `human` rejected any text opening with `<`, so "`<Hero>` overlaps the nav, fix it" made no `P`: the turn chain and told list carried over and the prompt never counted toward ending a decline. The block now lists the harness openings it rejects (`templates-and-blocks.md` § templates/blocks/human-prompt.md). Standing: gate — "a prompt the person types opening with markup (<Hero> overlaps the nav) is theirs: silent", red with `startswith("<")` restored.
- **Script runs by agents that edited are judged first (2).** Only the newest eight `V` commands (a subagent's interpreter running a script) were judged across the session, so a subagent's `node walk.mjs` after its edit fell out of the window once other subagents ran eight `node scripts/gen.mjs`. The pre-pass now keeps two lists: `V` from a source that made a UI edit or Bash write before it, newest eight, then `V` from sources with none, filling the slots left. The cap and its cost are unchanged; a non-editing agent's walk (a QA subagent) still counts when slots remain. Residual: more than eight script runs by the editing agents after a walk still crowd it out. Standing: gate — "a subagent's walk is still judged after eight script runs by a subagent that edited nothing: silent", red on the single newest-eight list.
- **The script-file branch has a negative case (13).** "a subagent's script run that opens no local URL is not its check: block" (`node scripts/build.mjs`, the file present, no URL) is red with `sub_opened` returning 0 for any script.
- **Config-file URLs (14).** A subagent's `npx playwright test`, `npx cypress run` or `php artisan dusk` keeps its URL in a config file, so it never shows the app opened and is not its check; the README names it now. Standing: recorded.

2026-12-19, review V1 finding 1: the pasted `templates/blocks/human-prompt.md` block's `typed` now needs the entry's lead to open with `<command-message>` or `<command-name>` and no compaction summary, so a slash command quoted inside a relayed prompt or a summary is no longer a `P` (the person asking). Story and proof: `templates-and-blocks.md` § templates/blocks/human-prompt.md. Standing: the copy a **gate** (`pc_shared_blocks`); the rule a **gate** through command-guard's `destructive-guard.test.sh`, since no case in this plugin's harness relays a slash command.

## plugins/ui-ux/scripts/contrast.mjs

The twin of `plugins/craft-layer/template/craft-gates/contrast.mjs`, identical save its TWIN line (`pc_twin_files`). Its header points at that file's heading, `rationale/derivations/plugin-craft-layer.md` § `plugins/craft-layer/template/craft-gates/contrast.mjs`, where the comment text both copies carried until 2026-10-28 was moved verbatim. Standing: `recorded`.

## plugins/ui-ux/scripts/axe-run.mjs

Written 2026-11-09 (ui-ux 0.33.0, roadmap item D2). Standing of this text: `recorded`.

### Why it exists

Before it, `plugins/ui-ux/scripts/` held only `contrast.mjs`, so a ui-ux install without craft-layer had no rendered WCAG run at all. craft-layer's `gates.spec.ts` runs axe, but it needs craft-layer, `@playwright/test` and `@axe-core/playwright` in the project. `/ui-ux:audit` read the markup and the token block; nothing loaded the page. This script is the rendered pass that command runs, and step 5's static checklist still runs whatever it returns.

### Choices

- **Nothing is installed.** The driver resolves from the project's `node_modules` in the order `playwright`, `@playwright/test`, `playwright-core`, `puppeteer`; axe from `axe-core`, else the `axe-core` that `@axe-core/playwright` or `@axe-core/puppeteer` depends on (resolved from that package's own location, so a pnpm layout that does not hoist it still works). Both are resolved before any launch, so one run names every missing piece. A failed launch is the missing Chromium, also exit 3.
- **`AXE_RUN_CHROMIUM`.** Measured on 2026-11-09 on the machine that wrote it: the only Playwright present (1.65.0-alpha-2026-10-30, in the npx cache) wanted `chromium_headless_shell-1252`, while builds 1234 and 1248 and Google Chrome 156 were installed. Without an override the rendered pass could not run anywhere on that machine. With `executablePath` pointed at either existing binary it launched. The variable names a binary already present; the script never fetches one.
- **Tags** `wcag2a wcag2aa wcag21a wcag21aa wcag22aa`, the set craft-layer's `gates.spec.ts` uses. Output keeps only the `wcag*` tags, so the criterion is readable from the line.
- **`color-contrast` stays on**, unlike `gates.spec.ts`, which turns it off because `contrast.mjs` is its gate of record. Here axe's rendered contrast covers what `contrast.mjs` cannot parse (hex, HSL, colour written in a class). axe-core before 4.14.0 (2026-10-05) mis-parsed `oklch(… none)` colours, which Tailwind v4 emits; its changelog lists "color-contrast: handle "none" and exponents in color strings" (#5422, references #4007). `/ui-ux:audit` step 3 says `contrast.mjs`'s verdict stands where both measured a pair.
- **`iframes: false`.** axe is injected into the top frame only. With iframes on, axe asks each child frame to run and waits for an answer from a frame that has no axe. That wait was not measured here; turning it off removes it. Since the 2026-11-09 review the run counts the frames it skipped from the driver (`page.frames()`, not the page's DOM) and prints `N iframe(s) not tested` and `framesSkipped`: a Storybook URL had printed OK while axe saw only the manager chrome.
- **Failed main-frame scripts and stylesheets exit 4** (review of 2026-11-09). A Vite build opened as `dist/index.html` was a vacuous pass: its root-absolute `/assets/…` URLs resolve to `file:///assets/…` (`net::ERR_FILE_NOT_FOUND`) and a relative `type="module"` script is CORS-blocked over `file://` (`net::ERR_FAILED`), both measured here with Playwright 1.65.0-alpha. `#root` stayed empty, axe found nothing and the run printed OK, exit 0, with contrast read off unstyled text. Now a `requestfailed` event, or an HTTP status of 400 or more, on a script or stylesheet of the main frame stops the run before axe, naming up to five of them. Third-party assets count too, so an offline CDN stylesheet also exits 4; the line says which.
- **A `file://` URL with a host** (`file://dist/index.html`, host `dist`) made `fileURLToPath` throw `ERR_INVALID_FILE_URL_HOST`, uncaught, exit 1, which `/ui-ux:audit` reads as violations. It is a usage error, exit 2, since the same review.
- **Page text is data.** A selector carries page-authored ids and attribute values. Each is stripped of control and line-separator characters, capped at 200 characters and printed JSON-quoted, so a page cannot add a line to the output or pose as a finding. `failureSummary` and the `html` snippet are not printed at all. The axe fields come from `window.axe`, which the page can rewrite, so since 2026-11-09 each prints bare only in its known shape (a rule id, one of the four impacts, a `wcag…` tag, an `https://` help URL, a semver axe version) and JSON-quoted otherwise; text axe throws is quoted too.
- **`process.exitCode`, never `process.exit`, after the report.** Measured 2026-11-09 on node 20.20.2, Linux: a 2 MB `console.log` followed by `process.exit` delivered 8,192 bytes to a pipe, and a 400-element `--json` report was cut the same way.
- **Exit 4 on an HTTP status of 400 or more**, so an error page is never audited as if it were the page asked for.
- **One render:** 1280×800, light scheme, at the `load` event, 30 s navigation timeout, 90 s watchdog.

### Limits

What axe cannot test (keyboard flow, screen-reader output, whether a label or alt text means anything); iframe content (counted, not tested); states not on screen at load (hover, focus, open menus, data fetched later); dark mode; other viewports. A page that rewrites `window.axe` or the built-ins it uses can forge the result. The real-axe path was not exercised on the machine that wrote it: no `axe-core` was installed there, and the harness says so with a SKIP line.

## plugins/ui-ux/scripts/__tests__/axe-run.test.sh

Written 2026-11-09 with `axe-run.mjs`. Standing of this text: `recorded`.

- The static half always runs: `node --check`, six usage errors (exit 2, named), `--help`, and four missing-piece projects built from fake packages: nothing at all, a driver without axe, axe without a driver, and axe reached only through `@axe-core/playwright` with a driver whose launch fails. Each must exit 3 naming exactly its missing piece, and the fake launch must never be called when axe is missing. The empty-project case skips itself when a `playwright` resolves from a parent directory of the temp dir, because there an empty project is not empty.
- The rendered half needs a Playwright whose Chromium launches. It looks in `$AXE_RUN_PLAYWRIGHT`, `$CRAFT_GATES_PLAYWRIGHT`, then the npx cache. When the Playwright's own browser does not launch, it tries the Chromium builds under `~/.cache/ms-playwright` and a `chromium` or `google-chrome` on PATH, and passes the one that works as `AXE_RUN_CHROMIUM`. These cases run the real driver against a stub axe that flags each `<img>` without `alt` and throws on unexpected run options. An unreachable URL and a local server answering 404 must each exit 4. The stub tests the plumbing, the quoting and the exit codes, never axe's rules.
- The real-axe half needs an `axe-core` or `@axe-core/playwright` in `$AXE_RUN_AXE` or beside that Playwright, and prints a SKIP line otherwise.
- Mutation check, 2026-11-09: six single-edit breaks of the script (no control-character cleaning, unquoted selector, missing pieces exit 4, iframes on, always exit 0, tags unfiltered) each turned 1 to 3 cases FAIL.
- Added after the 2026-11-09 review, each failing on the script as first written (ff1d37fd) and passing after: a `file://` URL with a host exits 2; a Vite-shaped page over `file://` exits 4 naming its three failed assets, and a served page's 404 script exits 4 naming only it, while a page whose relative classic script and stylesheet load stays silent; an iframe prints `1 iframe(s) not tested` and `framesSkipped: 1`; a forged `window.axe` has every field JSON-quoted and its thrown text quoted on one line; a 400-element `--json` (over 8 KB) parses whole from a pipe. The stub now reports one incomplete rule; dropping the incomplete line or the JSON array from the script each turned a case FAIL.
- `launches` times the probe out inside node, not with coreutils `timeout`: stock macOS has none, and every rendered case skipped there with a false reason. Checked by running the old and new harness with a PATH that has no `timeout`: the old one skipped the rendered cases, the new one ran them. A real macOS run has not been made.

## plugins/ui-ux/hooks/contract-check.sh

Added 2026-11-16 (ui-ux 0.35.0). A reading of real sessions found a project whose frontend held about 230 hand-built `rounded-* border` boxes against 7 uses of its shadcn `Card`, plus 62 raw palette classes, 47 arbitrary px values and 24 `text-[Npx]`; a restyle became a sweep across pages (one PR touched 25 files and rewrote about 360 test lines) instead of a token and shell change. The rule "components reference the semantic token" already existed as prose in `design-tokens` (Standing: recorded) and was not followed. Decisions taken with the user: warn on the edit rather than block at Stop (another Stop gate costs turns when it misfires), let `design-kit:system` draft the contract, and look only at lines the edit added so legacy pages do not flood the agent. Silent without a contract file, so a project that never declared one sees nothing.

## plugins/ui-ux/scripts/component-reuse.mjs

Written 2026-12-19 (ui-ux 0.36.0) for the owner's direction of that day: components and reusability. Standing of this text: `recorded`.

### Why it exists

`ui-ux-engineer`'s step 2 said "reuse existing components and tokens", and nothing listed the components: a worker in a fresh context knows the files it opens. The script gives `/ui-ux:build` an inventory to hand over and `/ui-ux:reuse` a ranked list to act on.

### Choices

- **No dependencies, no compiler.** A tolerant scanner runs under any Node 18+ on a project whose `node_modules` may be absent. JSX is markup only after an operator, `(`, `,`, `=>` or a keyword such as `return`, so `useState<string>()` and `a < b` are not; strings, template literals, comments and regex literals are skipped. Vue reads its outer `<template>`; Svelte, Blade and HTML the whole file, `<script>` and `<style>` bodies skipped.
- **Files.** `git ls-files` (tracked and untracked, not ignored) inside a repository; outside one, or when git lists no source file there (a directory it ignores, named on purpose), a walk that skips dot-directories, `node_modules`, `vendor`, `dist`, `build`, `.next`, `coverage` and kin; tests, stories and files over 512 KB are left out.
- **The project root.** The nearest directory at or above the scanned one holding `package.json` or `composer.json`, inside the git work tree, or below the home directory outside one. Every path is relative to it and the stack is read from its manifest and those below, so `/ui-ux:reuse src` sees a root `package.json`'s `class-variance-authority` and prints `src/…` paths a worker at the root can open.
- **Fingerprint.** A hash per element over its tag, sorted class tokens and its children's hashes; each run of text, or a `{expr}` without markup, is one opaque slot. Svelte `{#if}`/`{:else}`/`{/if}` and Blade `@if`/`@foreach` are slots of their own, so control flow is structure and never a prop (the first run on shadcn-svelte offered `{#if plan}` as a prop).
- **Groups.** Same framework only: laravel/breeze's React and Vue stubs of one form matched, and the "props" were `htmlFor` against `for`. Two files or three places; largest first, each reported copy's subtree set aside; `template` is never a root.
- **Existing components.** A copy that is a component's top-level markup makes the group "use <X>"; two or more such components make it "merge", and the pair is not repeated under near-duplicates. Copies wholly inside one component are a candidate however often that component is used (three tier cards in a PricingTable on two pages): the rule that dropped them when the owner was used twice is gone (review R3, finding 11).
- **Directories per framework.** `stack.componentDirs` lists up to three directories per framework, each with its `kind` (react, vue, svelte, blade), and each candidate carries its own `kind`, so `/ui-ux:reuse` puts a Vue pick beside Vue components in a Laravel and Inertia app (finding 9).
- **Props.** The copies are walked in parallel; an attribute or text run whose value differs is a prop, named by where it sits (`h1`–`h6` title, `p` description, `a`/`button` label, `img[src]` imageSrc, `@click` onClick). Logic attributes (`key`, `v-for`, `x-data`, …) never are, nor a Blade `@` directive; Vue's bare `@click` is an event and a prop (until finding 8 a catch-all `@[a-z]+` dropped it while `@click.prevent` passed).
- **`--top` on the inventory.** With `--inventory`, `--top K` keeps the K most used and counts the rest, so `/ui-ux:build` hands its worker 40 rows and the command for the others instead of every component (734 on shadcn v4; finding 6).
- **Lines saved.** The copies' lines, minus a call site per copy (one line up to three props, else props + 2), minus the new component (the mean copy + 4). A candidate that saves nothing is still listed, last: one source of truth is the point of the fixture's two-card case.
- **Class strings.** Token sets of five or more in three places, outside reported markup and across frameworks (a design-system fact); sets sharing at least five tokens and differing by at most four become its variants, offered as `cva` or `tv` when the manifest has one.
- **Near-duplicates.** Each component's set of parent>child element signatures; Jaccard of 0.8 or more over sets of three or more.

### Measured

2026-12-19, Node 20.20.2, Linux, shallow clones in `/tmp`: shadcn-ui `apps/v4`, 445 files, 204 ms (734 components; the dashboard section cards, 6 copies, about 57 lines); laravel/breeze, 167 Blade, React and Vue files, 138 ms; shadcn-svelte `docs/src`, 2,125 files, 368 ms; vitepress `src/client`, 66 Vue files, 107 ms, no candidate.

### Limits

Markup in plain `.js`/`.ts` files or render functions; uses through renamed or re-exported imports (uses are counted by tag name, so two components sharing a name share a count, flagged "name shared"); classes built at run time; Blade class components' constructor props; only exported React components are listed.

## plugins/ui-ux/scripts/__tests__/component-reuse.test.sh

Review R3 (2026-12-19) added a PricingTable with three tier cards used on two pages, two Vue pages sharing a block whose `@click` handlers differ, `class-variance-authority` in the root manifest, a scan of `src/`, `--inventory --top 2` and a git-ignored directory. Each new check went red on the code before its fix, run that day: the nested-copies rule, the `@[a-z]+` catch-all, `root = scan`, no `kind`, no `--top` on the inventory, no walk after an empty git list. "The block that occurs once is not flagged" could fail only with `d.length === 1`, so it went (finding 10); "those three are the only candidates" holds that line now. Svelte, `reuse`, `merge`, near-duplicates and `--min-size` have no case, and the README and `reuse.md` say so.

Added 2026-12-19 with the script. One fixture: two React pages hand-writing one card with different text and `href`, a React `Badge` used once, a Vue SFC, a Blade component used twice, a six-class string in three places (one reordered, one in Blade), and an article that occurs once. Each check went red on a hand-planted defect that day: two-files-or-three-places reduced to three places, class tokens left unsorted, the `x-` prefix dropped, every attribute treated as equal.

## plugins/ui-ux/scripts/__tests__/command-rules.test.sh

Added 2026-12-10. Two pins added 2026-12-19: `/ui-ux:build` hands its worker the component inventory with the reuse rule, and `/ui-ux:reuse`'s headless run picks the top three by savings and says so. Later that day the headless rule moved to the authoring-commands convention: without `--apply` a headless run reports only and prints the `--apply` line; with it, it extracts the top three and says so. One pin per branch. Review R3 (finding 6) added the row cap: `/ui-ux:build` runs `--inventory --top 40`, pinned so a rewrite back to the whole table is red. A landing-page run of 2026-12-02 was told to make no fix round, and every audit's Recommended answer was one; its costliest bug was a 600 ms pulse that ran 0.6 ms in production because Lightning CSS minified the token to `.6s`, and no skill named the trap. The rules are prose, so the cases pin prose: all but the interactive-offer case fail on 0.35.3. A re-wrap does not trip them; a rewording does, on purpose.

## plugins/ui-ux/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. Lane adjacency, 2026-12-19: `*.tsx`, `*.jsx`, `*.vue` and `*.blade.php` at build each held three or more artifacts with no edge. Resolved per pair from the triggers: ui-ux-engineer yields to a11y-engineer (a WCAG fix list is the latter's; manifest `.chassis.json` and the generated row changed together); shadcn-best-practices yields to a11y-audit and a11y-engineer on accessibility. The WCAG checklist and its worker beside a stack rubric or another worker are complementary, a check beside what it checks, so those pairs are blessed here; the UI worker beside a stack rubric it does not list in bestpractices-skill is blessed for the same reason. No trigger was narrowed: the shapes come from skill-router's rules.tsv globs, which other plugins own.
