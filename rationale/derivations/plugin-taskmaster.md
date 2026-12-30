# taskmaster hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the files named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-taskmaster.md § <heading>`. `plugins/taskmaster/hooks/preview-guard.sh` is the twin of ui-ux's copy and points at `rationale/derivations/plugin-ui-ux.md § plugins/ui-ux/hooks/preview-guard.sh`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/taskmaster/README.md

Moved verbatim from the README on 2026-12-10 (taskmaster 0.68.21, backlog P23, the 12-06 review's C2): an installer read 245 lines
of mockup, preview-server, feedback and render-check internals to reach what they see and can set, which the README now says in
about 25. Stale in it: "that setting has not been exercised on a CI runner yet" (H09). CI's `plugin-tests` jobs have run the browser
harnesses since, their faults there included: #360 and #373 fixed flakes that first showed on a runner.

### The mockup page

One page per decision, copied from `skills/visual-decisions/assets/shell.html` and filled in. A frame is one
lettered option on it; a pass is one round of frames. The rules live in the `visual-decisions` skill; this is
what they produce.

- **Frames.** A layout pass (the frames are layout directions) or a creative pass (concept, copy, tone) shows
  3 directions by default, up to 5, never fewer than 2 and never more than 6; a sixth frame appears only as
  one frame kept from the pass before plus five new ones. Frames are lettered A to F by their position on the
  page. Every other pass kind (data shape, theme axis, motion) keeps at most 3 frames and has no switchers.
  Gate where the render check runs: a seventh frame (check E7, below). Agent-graded: the default of 3, the
  floor, the condition on a sixth frame, the other kinds' limit of 3, and that layout frames differ on layout
  only.
- **Switchers.** On those two pass kinds the header carries up to three switchers, in the order Palette
  (colours), Style (corner radius, spacing, shadow) and Type (a system font stack), with at most 4 named
  options each. Choosing an option restyles the content of every frame at once and nothing else on the page;
  the active option of each switcher is the look. A switcher with fewer than two options is not shown, and in
  a window 600 px wide or narrower the row folds behind a `Look` button, under which a switcher's options
  wrap onto further lines. Once the header is taller than 55% of the window it stops sticking and scrolls away
  with the page, and it sticks again once it is 45% of the window or less (two thresholds, so a phone's URL bar
  sliding in and out does not flip it); opening `Look` on a six-frame page in a window 375 px wide and 800 px
  tall measured 49 to 53% of the window's height, which stays stuck. A browser tab keeps its look across reloads. Gate:
  `scripts/__tests__/shell-controls.test.sh`, which drives the page in a headless browser (without one it
  prints SKIP and passes, unless `PREVIEW_REQUIRE_BROWSER=1`: see Standing under Render checks); the limits
  are check E7.
- **The project's theme.** A project with a theme of its own gets it as the first Palette option, `Project`,
  with `Neutral` second; no separate theme toggle exists. A palette with no dark colours holds the page light
  and disables the Scheme toggle while it is active. Each palette's text contrast is read in light and, where
  it has dark colours, in dark (check E8, below). Gate: the same harness for `Project` and the Scheme toggle.
  Agent-graded: filling `Project` from the project's own values, and saying in the header note when palettes
  are proposals.
- **Colour.** Colour on your own content is explored here, on the Palette switcher of a layout or creative
  pass. The picked palette seeds `/ui-ux:theme` when ui-ux is installed; that command still decides and
  writes the theme, and stays the command for a colour decision with no mockup. Standing: recorded.
- **A pick.** Pick on a frame records the frame's letter, the pass number and the look (the row is under The
  preview server, below). The agent writes the letter and the look to the ledger and quotes both in the spec,
  and the gallery copy of the winning frame opens in the picked look. Gate for the stored row: `serve.test.sh`
  and `shell-controls.test.sh`. What the agent does with it is agent-graded.
- **Not built yet.** Buttons on the page that ask for another pass (you ask in chat, for up to 3 passes on
  one decision), and binding the picked look: today it is recorded and quoted in the spec, and nothing holds
  the implementation to it or writes it into a theme.

### The preview server

`skills/visual-decisions/assets/serve.py`, started through `scripts/preview.sh`. Each rule below
names its standing; "gate" means a harness under `scripts/__tests__/` that CI runs.

- **Isolation.** A page, any `.html` or `.htm` in the folder with `gallery/` and a user's `index.html`
  included, opens in a viewer serve.py builds: the page runs in a sandboxed frame with an origin of its own,
  under a policy the server sends with it, and the frame fills the window, so it looks as before. Its address
  is `/_c/<token>.<page in base64url>[.s]/<page>` (`.s` for the page alone, under `?static=1`), its token
  signed with a secret made at each start and held in memory only; a wrong or old token is 404. A page reaches no other host and no other page (no fetch, image, script, style, font, form,
  WebSocket, beacon, frame or worker outside `data:` and `blob:`, no top navigation, no popup), cannot rewrite
  the gallery, whose thumbnails are sandboxed too, and keeps its storage in a stand-in the viewer files under
  the page and the project. It reads its own page's notes, checks and the version list through the viewer, and
  it can only ask for a pick, a note or a restore: the viewer shows what was asked in a bar at the window's
  bottom, and only your press on Send, 600 ms or more after the bar appeared or changed, sends it. Every
  answer carries `nosniff`, `no-referrer` and no DNS prefetch; the server answers 403 to a `Host` that is not
  `localhost` or an IP address (a rebound DNS name), to a cross-site read of its routes and to an `Origin`
  that is not its own, and 404 to a service worker's script. `?static=1` from this machine, what
  `preview-check.sh` and `shot` load, answers the page alone, still sandboxed, with no viewer and no bar.
  Gate: `serve.test.sh` (routes, headers, tokens, `Host`, containment), `viewer.test.sh` (the frame, the bar,
  its timing), `attack.test.sh` (each vector fails here and gets through a server with no isolation). Misses:
  a host name the page chose still leaks through preconnect or DNS-prefetch hints, WebRTC or DNS; whoever
  holds a content URL reads that one page without the LAN key, and whoever holds the key every page, over
  plain HTTP; the landing and the gallery still list a page whose name holds a control character, and its
  link answers 404; a page can draw a fake bar inside its own area, which can only ask; a page's alert loop can keep the bar out of reach; the browser's Print prints
  the viewer; a page's images and fonts are refused, the folder's own included; a page from a shell before
  0.65.0 says `Not recorded: no answer from the server in 10 s` after 10 s while its request still waits in
  the bar; a page that posts with `XMLHttpRequest` or `sendBeacon` gets a network error; a tab reload drops a
  waiting request; a tab opened before the update stays unisolated until it reloads, and a service worker an
  older page left can answer before the viewer removes it, so clear the preview address's site data once after
  the update; the look a tab kept starts empty once after it; the lower rungs isolate nothing. Who may attack
  and what is left: `rationale/taskmaster-preview-threat-model.md`.
- **Private paths.** A dot-prefixed file or folder, the server's own `.preview.*` state files and
  directory listings answer 404; dot files never appear on the session map, in the version list or in
  a reload event. A path whose real path leaves the docroot, a symlink out included, answers 404 as a page, a
  file, a gallery entry and a restore source. Gate: `serve.test.sh`. Misses: a hard link to a file outside it
  is served (a real path cannot tell it).
- **Launcher.** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/preview.sh" [--docroot DIR] [--port N] [--lan]`
  prints the server's URL whatever it finds. With no server running for this docroot it starts one. A running
  one that reports this plugin's `serve.py` version is reused. An older one, or one that gives no answer in
  2 s, is stopped and started again from this `serve.py` on the same port with the same `--lan` setting, which
  closes open event streams. A newer one is left running, with a line saying its controls may be refused.
  `--stop` ends it after checking the recorded pid really is serve.py on that docroot (by `ps`, else
  `/proc`; a live pid neither can name is exit 6 and left alone). Two starts at once take turns on
  `.preview.lock`, so they leave one server and print one URL. Exit codes are in its header. Gate:
  `preview.test.sh`. That the skills call it instead of starting serve.py by
  hand is recorded only.
- **LAN key.** With `--lan`, a device on the network needs the key carried in the printed URL (then a
  cookie); without it, 403. Restore works from this machine only, and only from a page opened on the
  loopback URL the launcher prints as `On this machine:`; at your desk, open that one, not the network URL. A
  tab on the network URL is isolated like any other but draws no bar: a pick, note or restore its page asks
  for is answered
  `Picks, notes and restores are taken only on the computer running the preview: open <local> there`,
  `<local>` being this machine's loopback address of that page, and over plain HTTP a page that opens another
  page by itself shows a browser error in its frame. A link inside a page to another page answers 403 in its
  frame there, since the sandboxed frame never sends the key cookie: open other pages from the landing or the
  gallery. Gate: `viewer.test.sh` (this machine's own network address stands in for a device; skipped without
  one), `serve.test.sh` for the 403 (another page's path under a content URL needs the key); no harness follows
  such a link on the LAN (recorded). The key lives in `.preview.key` and survives restarts;
  delete it to rotate. A symlink or a file that is not a key there is replaced, never followed. Gate:
  `serve.test.sh`, where the remote peer is the machine's own network address (skipped on a machine with none)
  plus a unit test of the peer rule. Misses: plain HTTP, so the key is readable on the network; the cookie is
  per host, not per port.
- **Time limits.** A LAN server exits after `PREVIEW_LAN_MINUTES` (default 60), and every server
  after `PREVIEW_IDLE_MINUTES` (default 240) with no request and no open event stream; a request
  refused for want of the key does not count; 0 turns either off. An open tab holds a stream, so it keeps the server up. Gate: `serve.test.sh`, with limits of
  seconds.
- **Reconnect.** The viewer opens serve.py's event stream: a change to its page's file puts a new frame in
  place with no history entry, and drops a waiting request with a line saying so. When the stream drops it
  shows `Preview server stopped. This page reloads when it is back.` over the top of the page, asks again
  after 1, 2, 4 … up to 30 s, and reloads the page once the server answers, or the whole tab when the server's
  version changed, dropping what waits in the bar unsent (a send already on its way finishes first); a stream
  refused before it opened says
  `Live reload is off in this tab; reload the tab to try again.` Gate: `viewer.test.sh`. On the lower rungs a
  page built from the shell polls as before, and other pages carry no reload client.
- **Feedback: picks and notes from the page.** `POST /_feedback` appends one row to the docroot's
  `.feedback.jsonl` (a dot file, so never served): a pick of a frame, A to F, or a note with its text, the
  frame, the element it points at (CSS selector, tag, text, bounding box), the viewport, theme, scheme
  (`context.scheme`: `light` or `dark`, anything else stored as null), width and
  state toggles in effect and the last five console errors. Either row also holds `pass`, the page's pass
  number (1 to 9, anything else stored as null), and `switchers`, the look: the palette, style and type option
  active at that moment (a name that is not 1 to 24 ASCII letters, digits, spaces, hyphens or underscores is
  stored as null). A pick equal in letter, pass and look to its page's newest pick, while that one is unread,
  stores nothing and still answers 200. Every field is clamped (numbers to ±10,000,000)
  and unknown keys are dropped; a pick keeps no text and no element; a lone surrogate is stored as `?`. The
  route takes the same guards as Restore: a loopback peer (a LAN key does not help), a local Host and Origin,
  the `X-Preview-Feedback` header, 1 to 8192 bytes of a JSON object; else 403, 413 or 400. A post may carry
  `cid`, 16 lowercase hex digits (anything else is stored as null): one whose cid one of the last 50 rows
  holds stores nothing and answers that row's id. A post naming another `project` than this server's answers
  409 and writes nothing; one with none, as `preview-feedback.sh` and older pages send, is taken as before.
  Once `.feedback.jsonl` would pass 2 MiB a post gets 507 until the file is moved aside.
  `GET /_feedback?page=<page>` returns that page's rows and the server's version number, loopback only; a
  name that is not a page, by the rule `/_page` follows, answers 404 and still carries the version number,
  which is what the launcher reads when it asks with no page. Gate: `serve.test.sh`.
- **Feedback: the page's controls.** When that GET answers with JSON, a page built from the shell shows
  Pick and Note on each frame, a "Point & note" toggle (Alt+Shift+P) that outlines the element under the
  pointer or the arrow keys, and a Notes list with each note's status and reply. A picked frame's button reads
  `Picked with <palette>, <style>, <type>` (plain `Picked` on a page with no look), and `Pick with current
  look` once the active look differs from the recorded one; pressing that stores a new pick. A frame reads
  as picked only while the newest pick carries the page's own pass number. A post the server refuses shows
  `Not recorded:` and the reason by its control: the server's own sentence and the status in parentheses
  where it sends one (a full feedback file, 507, is one), else `the server answered <status>`. Inside the
  viewer a press only asks: its control reads `Waiting: press Send pick in the bar below` or
  `Waiting: press Send note in the bar below` (Restore: `Waiting: press Restore in the bar below`) until you
  press Send pick, Send note, Restore or Discard in the bar, with no time limit; after Discard a pick or note reads
  `Not recorded: Discarded in the preview bar; nothing was sent (409)` and Restore reads `Restore` again. The
  bar's own post has a 10 s limit and shows `Not sent: <reason>` with Send again. Outside the viewer, as from
  a stand-in server, a post with no answer in 10 s reads `no answer from the server in 10 s`. On a lower rung,
  over `file://` and with `?static=1` none of it appears, and `?static=1` also turns the reload client off.
  Gate: `shell-controls.test.sh`, driven inside the viewer's frame with each pick and note sent from its bar,
  in a headless Chromium (without one it prints SKIP and passes, unless `PREVIEW_REQUIRE_BROWSER=1`), for Pick
  and Note on pages of one to six frames, the row a pick stores, the button's three texts and the refusal
  messages (the server's sentences come from a stand-in server that copies them); `viewer.test.sh` for the
  waiting lines and the bar. Recorded: Point & note's outline, shortcut and arrow keys, and the Notes list,
  driven in Playwright Chromium on 2026-11-13, and again after the review fixes (a data attribute holding a
  newline, a console object with no `toString`, cuts by code point); no harness drives those.
- **Feedback: the reader.** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/preview-feedback.sh"` with `list [--all]`
  (unread open rows), `wait [--timeout S]` (blocks until one exists, prints it, then marks it handed out
  with the time; exit 3 after 600 s), `reply --id ID --status addressed|dismissed [--text LINE]`, and
  `shot --id ID` (a PNG of the noted element outlined, from a local Chromium-family browser; exit 4 without
  one). A note handed out more than 15 minutes ago and still open is unread again, so a waiter that died or
  was never read loses no note; a pick's hand-out is final, and a lost one is asked again. `shot` loads the page from `http://127.0.0.1:<port>/` when `preview.sh`'s
  server answers, else from disk; it runs Chrome with its sandbox on (off only as root or with
  `PREVIEW_BROWSER_NO_SANDBOX=1`) in a throwaway profile for at most 30 s, and reports a browser that fails
  (exit 1). Rows print as JSON lines with control, invisible and blank-rendering characters escaped.
  Rewrites go through a temp file and a rename under the server's lock, so a note posted meanwhile is kept. Gate: `preview-feedback.test.sh`; that the model
  starts `wait` and acts on what it reads is agent-graded.
  Misses: page script can only ask for a pick or a note, which reaches the file when you press Send in the
  viewer's bar, where you confirm a pick's letter, pass and look and a note's whole text (up to the 2,000
  characters stored, with its character count under it; runs of spaces are kept, and tabs, line breaks, other
  space characters and hidden characters are drawn as `\u{XXXX}`); its element, context
  and console lines are page data the bar does not show; note text is whatever was typed and nothing verifies it;
  the screenshot is drawn in the row's palette, style, type and scheme (its `context.scheme`, or the last word
  of its theme in a row with none) only where the row holds the name and the page still has that option, else
  in the page's own, and always with the default states, direction and width preset, never the row's; a page
  copied from an older shell may not show the noted element; console errors thrown before the shell's own
  script runs are not captured; a lower rung serves `.feedback.jsonl` (`python3 -m http.server` serves dot
  files).

### Render checks

`bash "${CLAUDE_PLUGIN_ROOT}/scripts/preview-check.sh" [--docroot DIR] [--page PATH] [--widths 375,768,1280]`
loads one page (default `current.html`) from this docroot's serve.py, starting it through `preview.sh` when
none answers, in a headless Chromium-family browser at each width. It loads the page with `?static=1`, which
serve.py answers with the page alone under its sandbox policy, so the page's images and fonts are refused
there and an image reads as a failed load (E1). Every line it prints is one escaped JSON object: a finding, an
E6 advisory, a `{"not_reported": width, "reason": ...}` for a width that was not reported, the same line with
a `"state"` (its check and its option) for a state that did not run, then the summary. A state is one more
look a check runs under: a palette in a scheme for E8, a style or type option at 375 px for E2. A run visits
at most 16 states, in 16 s together; the summary counts those that ran as `"states"` and the rest as
`"states_not_run"`. A state not run is named in the output and the exit code only: the width's record does not
carry it. Exit 0 means no findings, 1 findings, 3 to 6 not checked, not at every width or, for exit 5, not
under every state (the header lists them). Each width's record and a full-page PNG land in the docroot's
`.checks/<page>-<hash>/` (a dot folder, never served), and the folders of pages deleted since go. Three widths
took under a second on a two-variant page here. Findings carry page text, so they print with control and
invisible characters escaped. visual-decisions runs it on each pass before asking for the pick, fixes what it
shows, re-runs once and names what is left.

| Check | Reports | Misses |
| --- | --- | --- |
| E1 load | a body with no text or media; console errors, uncaught errors and rejections, read from the browser from the first script on (ten, the rest counted as dropped); a resource that failed (an error event, or a 4xx/5xx in the resource timing; not the browser's own `/favicon.ico` probe) | a failed cross-origin CSS background or font; a page that renders the wrong thing |
| E2 layout | the page, or a shell variant box, scrolling sideways, naming the outermost element past the edge or the one whose unbroken text runs past it; a box wider than the viewport that is cut off; text cut by `overflow: hidden` or `clip` (an ellipsis whose full text is in a `title` or `aria-label` passes); text of in-flow block siblings whose lines' 0.8 em glyph bands overlap by 4 px each way and 35% of the smaller band (design-kit's rule, so the shell's `.vd-display` above `.vd-t1` passes); a focusable target under 24 by 24 px with another target within 12 px of its centre (the WCAG 2.5.8 spacing, inline and native-control exceptions); at 375 px all of it again under each style option and each type option the page did not load with, one option at a time, a finding naming its option (`type "Mono": …`) | overlap caused by absolute or fixed positioning, floats or inline runs; another scroll box that scrolls sideways by accident; clipping within 2 px; the off-screen slides of a carousel read as clipped; under options: a style together with a type, an option at any width but 375, an element only an option shows |
| E3 accessibility | axe-core's WCAG 2.0 to 2.2 A and AA rules at impact serious or critical: rule id, first element, help text, element count (`target-size` is off, E2 measures it) | moderate and minor impacts; best-practice rules; what axe marks incomplete; data-state blocks the page does not show by default |
| E4 stand-in content | lorem ipsum, "placeholder", TODO, TBD or FIXME, "your text here" and the like, a whole text that is a generic word plus a number ("Item 3", "Row N"); three or more sibling rows or cards (`tr`, `li`, `article`, or blocks of two or more elements) with the same text outside a `data-state="loading"` block; a table with no filled cell or a list with no filled item outside a `data-state="empty"` block | realistic-looking wrong data; stand-ins in attributes such as `alt`; such a word used on purpose |
| E5 variants, advisory | two variants with the same text, markup (tags, classes, attributes), colours and fonts; two variants sharing less than half of their words, of their parent-child tag pairs and of their colour and font values | two axes changed while a third stays close; the axis the header names; anything outside `.vd-frame > .vd-content` |
| E6 change, advisory | for `current.html` or a ledger pass: the share of pixels that differ from the newest older ledger pass whose bytes differ, at the widest width, and the box around them; printed with `"advisory": true`, not counted as a finding | whether the change was the one asked for; a page that grew or shrank shifts everything below it, so the box covers it all; that pass can belong to another decision |
| E7 limits | on a layout or creative pass only: more than 6 frames; and, read from anywhere in the page's header, more than 3 switchers; more than 4 options in one switcher; an option name used twice in its switcher; an option name the server refuses (not 1 to 24 ASCII letters, digits, spaces, hyphens or underscores). Findings, not advisory | a page of any other pass kind, which is held to no limit; a switcher written by hand outside the header's look row; the default of 3 frames, the floor of 2 and the condition on a sixth; whether the frames differ on layout only |
| E8 palette contrast | on any page with a palette, for each palette in light and, unless it has no dark set, in dark: body, soft, button, chip, alert or nav text, or the primary colour used as text, under 4.5:1 against the colour behind it, naming the palette and the scheme; read once, in the first width's load | text over a background image or dimmed by opacity; text that is no shell primitive; a pair on any background but those the page draws it on; a page with no palette |

Thresholds and the reasons for them: `rationale/derivations/plugin-taskmaster.md`, section
`plugins/taskmaster/scripts/preview-check.sh`.

- **Standing.** Gate for each check against its own fixture page, and for a clean shell page reporting
  nothing, in `scripts/__tests__/preview-check.test.sh` with a real browser. On a machine without one it
  prints SKIP and passes by default. With `PREVIEW_REQUIRE_BROWSER=1` a missing browser fails it, as it fails
  `shell-controls.test.sh` and `preview-feedback.test.sh`. The marketplace repository's CI now exports that
  variable for its harness step; that setting has not been exercised on a CI runner yet. Agent-graded: that
  the model runs the script and acts on what it prints; no eval measures it.
- **How the page runs it.** The script registers `check.js` in an isolated world of every page it loads
  (DevTools `Page.addScriptToEvaluateOnNewDocument` with a world name), evaluates the vendored axe-core there
  after `load`, calls the check and reads its findings back over DevTools, then writes each width's record
  itself. No route serves the check or takes findings (`/_check.js`, `/_axe.js` and `POST /_check` are gone)
  and the shell carries no loader, so any page in the docroot can be checked. Gate: `preview-check.test.sh`.
- **Exact widths.** Chrome's headless mode will not make a window narrower than 500 px, so the script
  drives the browser over its DevTools pipe and emulates each width; stdlib Python, no Node, no Playwright.
- **No network.** During a check every host but 127.0.0.1 fails to resolve, a dead proxy at 127.0.0.1:9
  overrides any proxy in the environment, WebRTC sends no UDP past it and downloads are refused, so a page
  that needs a CDN or a hosted font is reported as a failed load. A web font the page starts late holds the
  check 3 s at most; a page with more than 4000 elements is measured on its first 4000 (`capped` in the
  summary). Gate: `preview-check.test.sh`, with a proxy in the environment, a download and a STUN address.
- **What a hostile page can still do.** Its script runs while it is measured: it can change the DOM it is
  measured on (hide a defect, show a headless browser something else), keep the browser busy so a width reads
  not reported, log errors, open dialogs (accepted) and reach any service on 127.0.0.1, this server's
  `POST /_feedback` included. It cannot read, replace or answer for the check, nor write a record. A clean
  check is not proof the page is fine.
- **Badge.** A page built from the shell shows "checked: N findings" or "not checked" in its header, from
  `GET /_checks?page=`. A result counts only while the page's bytes are the ones checked, and a check run
  updates an open tab without a reload (serve.py streams `checked` when the run's `run.json` appears).
  Absent on the lower rungs and with `?static=1`. Gate for the route and the event; the badge itself was
  driven once in Chrome on 2026-11-13 (recorded).
- **Vendored library.** `vendor/axe-core/` holds axe-core 4.14.0, `axe.min.js` unmodified (652 KB), under
  the Mozilla Public License 2.0 (`LICENSE`), with its third-party notices (`LICENSE-3RD-PARTY.txt`) and a
  `VERSION` line. The harness fails if the file's SHA-256 changes.

## plugins/taskmaster/hooks/card-lint-observe.sh

**2026-12-10, 0.68.15 (backlog WP12).** The registration test stays first, one stat, so a session with no run pays nothing; task-runner's `run-state.sh` (17-35 ms) is asked only past it, and only a live run is read on.

### Header

```text
Absolute-path shebang (not `/usr/bin/env bash`): fail-open must hold under a
stripped or broken PATH, like every other hook in this plugin.

card-lint-observe.sh — PostToolUse observer that says out loud when a card set
reached EXECUTION unlinted.

THE GAP IT CLOSES. taskmaster ships four author-time linters — card-shape,
verify-teeth, skills-stamp, spec-ledger. Each is a gate WHEN IT RUNS, and until now nothing
observed that any of them ran: a card set could reach the runner with none of them
invoked and every check in this marketplace green. The linters now append a run
record beside each card (scripts/card-lint-record.sh); this reads them back at the
only moment the omission is still cheap to fix — the first write of the run.

IT WARNS. It never blocks and never denies a tool call: card authoring is
reversible, and the decision behind this path was teeth in a shipped hook, not a
new blocking gate. Standing: `agent-graded` at best — the message reaches the model
as additionalContext and the model chooses what to do with it.

WHY PostToolUse AND NOT Stop. Stop reaches the model only by BLOCKING (exit 2);
an exit-0 Stop hook prints into a turn that has already ended, so a warn-only Stop
hook would be a message nobody acts on (candor's gate.sh clause 4 — where the run
completion gate lives; task-runner ships no hook of its own for it — states the same
constraint from the blocking side).

MAIN THREAD ONLY. PostToolUse also runs inside subagents, and a payload there carries
an agent_id (rationale/candor-subagent-context-probe-2026-10-01.md). Linting the set is
the orchestrator's job, so a worker told to fix one card got a warning about the whole
set it could not act on, once per worker (D2-20, rationale/session-retro-2026-10-13.md).
A payload with an agent_id now exits silent. Residual: in a fully fanned-out run the
first main-thread write may be an index status update after the first card, not before.

THE CONTEXT KEY. The one-shot ("already warned about this set here") is keyed on
transcript_path, never session_id: chosen when subagents were warned too, since a
worker shares its parent's session_id. transcript_path is an ABSOLUTE PATH, so it is
hashed with cksum before it reaches a filename; interpolated raw it would name a
file under directories that do not exist and the bound would silently stop
existing. (pc_context_key / pc_marker_key, scripts/lib/plugin-checks.sh.)

TRIGGER. `.claude/task-runner/active-run.json` carrying an `index_path` — the
registration task-runner/commands/run.md step 1 writes for a taskmaster-index run.
That file existing IS the handoff: cards have been handed to an executor.

HONEST LIMITATIONS, all four real:
  1. Keyed off the run REGISTERING itself, exactly like the completion gate. A
     card set executed without `/task-runner:run` is never observed at all.
  2. It reports MISSING records only. A card whose recorded verdict was `block`
     is not re-warned — the linter already blocked at author time, and the
     accepted contract here is "has a record" (a fixed card is re-linted and
     keeps both rows).
  3. A record proves invocation, not honesty: it can be written by hand, and
     nothing re-reads the card. This closes forgetting, not evasion.
  4. spec-ledger records are written but NOT graded here — the spec is one file
     per set, named in the index in prose, and inferring it from text would be
     guessing. Cards are what this counts.

Off switches: CC_CARDLINT=off (this hook) or CC_REMIND=off (every reminder in the
marketplace). Fail-open on missing jq, malformed input, or an unwritable TMPDIR.
CC_CARDLINT / CC_REMIND unset: the /config options cc_cardlint / cc_remind decide.

WHERE IT LOOKS: active-run.json and a relative index_path resolve at the project root
(state-root block below), not the payload cwd, which follows the model's `cd`
(finding 2, rationale/2026-09-25-session-plugin-usage-review.md). Read from the cwd,
the check went silent for every edit made after a `cd` into a subdirectory.
```

### The handoff test

```text
HANDOFF, cheapest test first: this is a per-edit hook and the overwhelming case
is a session with no registered run, which must cost one git rev-parse (the root)
and one stat, and stop.
```

### The plugin root

```text
Shared identity with the writers. CLAUDE_PLUGIN_ROOT when installed; the
relative path is what makes the harness able to drive this file directly.
The same root is what the warning quotes: "in the plugin's scripts/ dir" left
the reader to hunt for a path this hook already holds.
```

### What counts as a card

```text
A card is a file the index names, by basename or by its number opening a table row, or
one card-shape-lint accepts (a <card> wrapper or a legacy **Verify:** line). A probe-results
or notes file named NN-*.md beside the cards was counted; a card in the wrong shape was not.
```

### Naming the first four

```text
Name the first few and count the rest: a 20-card set must not paste 20 lines
into the turn to make one point.
```

### The one-shot

```text
ONE SHOT per transcript per card set. The key mixes the index path so a second
run against a different set in one transcript still gets its warning.
```

```text
A bound that cannot be recorded means no warning at all — the same rule
comment-discipline/hooks/scan.sh applies to its deny, for the same reason:
a message with no working one-shot repeats on every edit of the run.
```

### 0.61.0 — the fourth record (2026-11-14)

`card-paths-lint.sh` has called `cardlint_write card-paths` since it shipped (0.52.0), and this
hook checked three records, so a set that skipped the newest lint drew no warning. It checks
four now and names the fourth script in the warning. The harness holds a case with three
records present and one absent (`rationale/taskmaster-consistency-review-2026-11-14.md`, A14).

### 2026-12-07 — card ids of any width (0.68.0)

The card loop globbed `[0-9][0-9]-*.md`, so `1-a.md` and `100-c.md` were never counted, and the row test matched
`01` only against `| 01 |`. It globs `[0-9]*-*.md`, keeps a file whose prefix before `-` is all digits, and matches
the row with leading zeros dropped (taskmaster's index grammar: `01` is card `1`).

### 2026-12-10 — the shared card test (0.68.14, backlog P04c, L354-Q1)

The hook's own test matched the file name as a substring of the index (`grep -qF`), so `1-a.md` beside an index naming `11-a.md` counted as a card and drew the warning, where `lint-on-write.sh` (whole name since 0.68.7) read it as notes. It sources `scripts/card-read.sh` now and calls `cc_card_file`; a missing file is silence, as a missing `card-lint-record.sh` is. The loop globs `[0-9]*.md`, so a card file with no dash (`05.md`) counts here as in the other two. Cases 16 and its twin, red on 0.68.13.

## plugins/taskmaster/hooks/clarify-gate.sh

### Header

The file keeps the bound-before-deny rule as one line beside the `mkdir` it protects.

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH.

clarify-gate.sh — OPT-IN PreToolUse gate on Edit|Write|MultiEdit. OFF BY
DEFAULT: does nothing unless CC_CLARIFY_GATE=block is set. When enabled, it
denies the FIRST code write of a session in which remind.sh saw a work-shaped
prompt (the cc-workprompt marker), once per session, forcing one turn of
clarify-or-declare-trivial before code exists. The deny is the reflection
mechanism itself — the gate does not (cannot) verify a question round
actually happened; it buys one deliberate turn, nothing more. Standing when
enabled: gate. Standing when disabled (the default): unenforceable, and this
header says so on purpose.

Doctrine note: command-guard reserves deny for irreversible loss; a first
code edit is reversible, which is why this ships OFF and opt-in — the owner
chooses the stricter contract, it is not imposed. Under hands-off goal runs
the model should state assumptions instead of asking (see reason text).
Pattern: comment-discipline/hooks/scan.sh — the once-per-session bound is
recorded BEFORE the deny; a bound that cannot be recorded means no block.
Fail-open everywhere; CC_REMIND=off also silences it. Honest limitation:
hook input cannot distinguish main-session from subagent edits, so when the
main model's first move is to delegate, the one deny can land on a worker's
first write instead of the main session's.
CC_CLARIFY_GATE / CC_REMIND unset: the /config options cc_clarify_gate / cc_remind decide.
```

Corrected on 2026-12-10 (0.68.21, H04): "hook input cannot distinguish main-session from subagent edits" is wrong. A subagent's payload carries `agent_id` (rationale/candor-subagent-context-probe-2026-10-01.md), and card-lint-observe reads it; this hook does not, which is what its header now says. The hook itself is unchanged.

### The ccm-* version (2026-12-26)

`scripts/ccm-edits/95-ask-work.txt` rewrites this hook for the four `ccm-*` plugins only; the file here stays opt-in. The owner chose "block until you answer" (`rationale/ask-first-2026-12-26.md`).

- **State per request, not per session.** Each human prompt opens a request; an answered dialog, a reply to a question, a waiver or a typed hands-off mode settles it. The old bound of one deny per session let the second write through.
- **It does not test whether a prompt is work.** "Improve the onboarding flow" and "the dashboard should show revenue" matched none of remind.sh's verbs. A write is what makes a prompt a change request.
- **A dialog counts only when every question has an answer.** The idle timeout submits what was already selected.
- **PostToolUse first, transcript second.** The event is immediate; the transcript line can lag. It is read only before a deny, in case the event never arrived.
- **A verb with a pronoun is a reply** ("fix them all"), a verb with an object is a new request ("add dark mode"). "Yes, and also add X" passes: a miss, named in the header.
- **"You decide the colour" waives nothing**: it hands over one choice.
- **A review by four fresh readers (2026-12-26) broke the first version.** "What's the status?" re-locked a running build; "Add a --hands-off flag to our CLI" switched hands-off on; any `?` in Claude's last message, `user?.name` included, made the next request count as an answer; a pasted mail with "there were no questions" waived them. Each is now a case in `scripts/ccm-edits/tests/95-ask-first.sh`.
- **ccm-guard's `ledger.sh` carries the same two functions** (`hands_off_typed`, `waived`), since the plugins install alone; the test compares them.

## plugins/taskmaster/hooks/intake.sh

### Why it exists (2026-12-21, Acme review)

Acme v1 (session 03143555, 2026-12-18) asked for "a unified design" and a "Design language" for a marketing site and ended "Lets plan accordingly". Opus wrote an infra-first plan, then asked four questions: framework, launch CTA, where the design system lives, languages. Four more followed on contact email, legal pages, waitlist storage and the About page. None of Opus's nine questions touched audience, look, references, the graphics medium, voice or what done means; the user volunteered each later, across ten corrections (`.cc-artifacts/acme-review-2026-12-21/understanding-findings.md`, gitignored). The coverage report beside it found `remind.sh`'s line says when to ask, never what, and the grill's ten dimensions are engineering-generic. The owner's decision, 2026-12-21: keep asking until every requirement is clear or explicitly assumed, taste and intent first, technical picks last.

### Shape

- **A hook of its own, not a new remind.sh message.** remind.sh is rendered from the shared `templates/reminder-hook.sh.tmpl`: one message per manifest and no noun test, and a template change reaches every reminder hook in the marketplace. intake.sh speaks beside remind on the same prompt, a pair blessed in lane.tsv: remind says when to ask, intake what.
- **One script on two events**, so the prompt line and the question check share one test of what a build ask is.
- **The prompt test.** A making verb (build, create, design, redesign, rebuild, revamp, restyle, reskin, overhaul, develop, craft, plan) reaching a surface noun within three words, with no comma, clause break or preposition between, and the noun not followed by a modifier word (app config, page object). "build the app" or "rebuild the frontend" alone reads as a compile. `make` and `improve` are left out: "make the dashboard faster" is not a redesign.
- **The question check.** Keyword classes over each question's text, header and option labels; option descriptions are not read. Technical: a stack, hosting, storage, language, email, legal, CI or deploy word, or a launch mechanic (waitlist, sign-up), which is how v1's "Launch CTA" question (options "Waitlist / early access", "Open sign-up") counts as technical. An intent word anywhere in the batch silences the hook, even beside a technical word: "developers who rent VPS servers" is still an audience question.
- **Send back once, then a note.** A PreToolUse note arrives after the questions are already shown, so it cannot fix the batch it is about (coordinator's design point, 2026-12-21). The deny is bounded before it is issued (`cc-intake-sent-<key>` under TMPDIR, the denied call's id in `<marker>.id`); a marker that cannot be written means no deny. The note answers only the re-ask of that call: the last other AskUserQuestion in the transcript must be the denied one. It fires once.
- **First batch, read from the transcript.** The last AskUserQuestion call other than the current one (the host may already have written it; it is skipped by `tool_use_id`) and the human prompts after it; any of them a build ask arms the check. A prompt between that is not a build ask ("Start Phase 0") does not disarm it.
- **Phase `shape`.** A session whose sentinel names a later phase stands down; the row yields to a running grill.

### Measured

- `scripts/__tests__/intake.test.sh`, 12 cases, v1's first prompt and first batch verbatim. Run before the hook existed (2026-12-21): 9 passed, 3 failed (the intake set, the send-back, the note). After: 12 passed. Five mutations, each restored after: no phase guard, the current call not skipped, intent not read, no first-batch check, no once-per-session marker; each turns a named case red.
- Replay on v1's real transcript, cut at each of its four AskUserQuestion calls (JSONL lines 230, 1762, 4010, 7848 of 75 MB): the first is denied in 101 ms, the other three are silent (the second holds an About question in neither class).
- The prompt test on 20 hand-written prompts: it fires on 9 build asks, v1's "lets design pages first at /design" among them, and stays quiet on a fix, an update, an add, a design doc, a schema, a migration plan, a page object, a bundle rebuild, a slash command and a hands-off question. "build the site, then deploy it" fires: a compile reading of a site is not recognised.

### Limits

- Keyword classes miss paraphrase both ways; a question with words from both classes counts as intent.
- The prompt test reads the first 400 characters, verb before noun only: "the website to be built" is missed. v1's ask matched on "Create a unified design".
- Once per session per kind: a second product ask later in the session gets nothing.
- Not exercised on a live host: the harness feeds payloads to the script; no session has shown the deny on AskUserQuestion or the note's additionalContext reaching the model.

### Review fixes, 2026-12-21

- **A feature inside an existing app is not a product build.** "create a login page for the admin panel" and "build
  the dashboard filters" read as surface asks, and the first all-technical batch after them was denied with an escape
  line that named only a compile or a fix. Now a page, screen, dashboard or ui counts only after a rework verb
  (redesign, rebuild, revamp, restyle, reskin, overhaul), after home, marketing, whole or entire, or with a fresh
  signal anywhere in the head (from scratch, greenfield, a fresh, new or empty folder, repo or project). The site,
  landing page, app, frontend, design system and the rest still count alone. Feature-part words (settings, filters,
  header, form, section, panel …) joined the modifier list, so "the app settings screen" and "a website header" stay
  silent. "new" before a page is not a signal: "a new settings page" is a feature. The escape line now reads "A
  compile, a fix or a feature inside an existing app". On 20 hand-written prompts the three feature asks, "a new
  settings page", "the onboarding screens" and "a website header" are silent; "build the home page", "build the
  marketing pages", "redesign the dashboard", "build a dashboard from scratch" and the landing-test prompt speak.
  Missed now: "build me a page for my bakery" outside a fresh folder.
- **Tool results are dropped before jq.** `intake_scan` piped every user record, tool results included, through
  `jq -R fromjson`; they never produced a prompt. A grep on `"type":"tool_result"` now drops them first: on a 60 MB
  synthetic transcript of tool results the send-back took 274 ms before and 49-51 ms after (two runs each).
- **Tests**: `intake.test.sh` 16 cases. Against the hook before these fixes: 11 pass, 5 fail (the escape line, both
  feature prompts, the batch after "build the dashboard filters", and a jq shim that records its input seeing a
  tool_result line).

2026-12-22, review findings M3, M4, L7 and L11: `intake_surface_ask` became the shared `templates/blocks/build-ask.md` (`cc_build_ask`; its derivation names what changed: want/need, noun first, question-led sentences, "build the site" a compile unless in a fresh folder); `intake_head` uses its `cc_build_ask_head`, so IDE context no longer fills the 400 characters. The note after a send-back no longer answers a batch re-asked unchanged, which is the deny's own way out ("a compile, a fix or a feature … re-ask as is"): the deny stores a checksum of the batch's questions, headers and labels beside its id. `intake.test.sh` now says "build the admin dashboard", which only the page/screen/dashboard narrowing keeps silent ("build the dashboard filters" was silent on its stop word alone). Standing: gate (`intake.test.sh`, `build-ask.test.sh`).

## plugins/taskmaster/hooks/lint-on-write.sh

Added 2026-12-07 (taskmaster 0.67.0), work package WP9 of the gitignored 12-06 plugin review
(`.cc-artifacts/plugin-review-2026-12-06/SYNTHESIS.md`, items TM I1, taskmaster-3 and H06). The user picked
"Hook on write" for TM-Q2 on 2026-12-06. Until then every card and spec lint ran only when the model followed
the prose that invokes it (`task-cards/SKILL.md` "Lint each card", `commands/task.md` step 5), and
`card-shape.md` called those rows **gate**: gate when run at best, with only `card-lint-observe.sh` saying
afterwards that a registered run's card had no record.

Event and output. PostToolUse, matcher `Edit|Write|MultiEdit` (the group card-lint-observe already uses), output
`{"decision":"block","reason":…}` on exit 0. The host doc (code.claude.com/docs/en/hooks, "PostToolUse decision
control", read 2026-12-07): `decision: "block"` "adds the `reason` next to the tool result", and "the tool has
already run by the time the hook fires, so any files written … have already taken effect". So the write stands
and the model is told in the same turn, which is the point: block feedback is a nudge the model acts on, not a
refusal. Not a PreToolUse deny: the file a lint reads does not exist before the write, and a deny on a card would
throw away the whole Write. Not `additionalContext`: that is the warn lane (code-review's derivation calls it
"not a blocking key"), and the review asked for the FAIL to be fixed at once. No bare `exit 2`: the JSON form
carries the reason without relying on stderr routing, and `pc_lanes_coverage` counts only `permissionDecision`
or a bare `exit 2` as refusal-capable, so the hook needs no `lane.tsv` row (repo-gates § Lanes: rows are owed
by agents, Stop/UserPromptSubmit hooks and Pre/PostToolUse hooks that return a DENY).

Paths. As shipped in 0.67.0's first round, from the review's design sketch: `specs/*.md` but `*-design.md`
→ `spec-ledger-lint.sh`; `tasks/<set>/00-INDEX.md` → `card-set-lint.sh --dir <set>`; `tasks/<set>/[0-9]*.md`
→ card-shape, verify-teeth, card-paths and skills-stamp, each `--card`. The second round (below) told a spec and a
card by content. Exactly one level under `specs/` and two
under `tasks/`; a `case` `*` crosses a slash, so deeper paths are ruled out first. grill's working ledger
(`.cc-artifacts/taskmaster/ledger-<slug>.md`) and the goal ledger sit outside `specs/` and `tasks/`, so an open
UNKNOWN mid-interrogation is never fed back. The project root is the path before `/.cc-artifacts/taskmaster/`,
not the git top level, so a project inside a monorepo routes too; each lint runs from that root, as a hand run
there would (card-paths and verify-teeth's tsconfig NOTE read paths against the cwd).

FAIL lines only. A lint's exit 2 sends its stderr minus every `<lint>: WARN|warn|NOTE` line; exit 0 sends
nothing, so spec-ledger's `no-detail` and `no-invariants` WARNs (expected at `commands/task.md` step 5) never
reach the model, and nor do card-paths' `reuse-symbol`, skills-stamp's `unreachable-skill` / `shadowed-skill`
or card-set's `invariant-orphan`. Exit 3 (usage: a half-written card with no `<verify>` yet, a set with no
cards) is silent for that lint. At most 30 lines of at most 400 characters, then a count. Hints ride on the
reason: an `open-unknown` FAIL is settled by asking the user, never by rewriting its status (the lint's own header
names a fabricated ledger as its miss); verify-teeth's fixes live in its SKILL.md; card-set's fixes land in the
cards and it re-runs on the next index write or by hand; and a `which has no card` line about a card the index
lists is pending, not wrong. The reason also tells the model to
name a FAIL it believes false to the user rather than rewrite the line: when the hook shipped,
`verify-teeth-lint.sh` still exited 2 on `rspec -e "refund|credit"`, `npm ci | tail -1 && pytest -k refund` and
`tsc --noEmit && curl -s localhost:3000/health | grep -q ok` (#335's second review). 3f088fa7 ("fix the #335 verify-teeth, spec and goal-ledger lint
gaps", 0.67.0's second commit) fixed those three; any other false FAIL takes the same path.

Subagents are linted too. card-lint-observe skips a payload carrying `agent_id` because its warning is about
the whole set; this hook's feedback is about the file the writer just wrote, which that writer can fix.

Off switch. None in the first round: a new switch adds a row to the root README's generated off-switch table
(`generate.sh`), outside that package's boundary. The user approved one on 2026-12-07: `CC_TASKMASTER_LINT`,
read through the shared `cc_option` block, with the `/config` option `cc_taskmaster_lint` (default on). The
reason names it, which `pc_offswitch_named` asks of a hook that returns `decision: "block"`.

Cost, measured 2026-12-07 on this workstation with `/usr/bin/time`: a card write running all four lints
0.09 s; an index write on a 60-card set 0.97-0.99 s; any other path 0.00 s. Timeout 10 s. A killed run sends
nothing (fail open).

Records. Each lint still appends its run record beside the file (`card-lint-record.sh`), so a card written
through Write or Edit has one whenever the hook ran (not with no jq, the switch off, a lint file missing or a
killed run) and card-lint-observe now warns only for cards written another way (TM C8: shrink or delete it, the
user's cut).

Residuals: Bash writes (heredoc, `>` redirect, `sed -i`, an interpreter) and NotebookEdit; the older
`taskmaster-docs/` and `.claude/taskmaster/` folders, which the lints still read; a model that ignores block
feedback; a card edited after its index is checked against the set only when the index is next written; a
Windows path (`C:\…`, backslashes) never matches the route; a `..` segment where `realpath -m -s` is missing
(stock macOS) stays unfolded and routes nowhere (`/./` and `//` fold in plain bash); a card with neither a
`<card>` nor a `**Verify:**` line that its index does not name yet; a `*-design.md` spec that lost its
ledger heading.

Harness: `scripts/__tests__/lint-on-write.test.sh` drives the hook with the host's PostToolUse payload for
Write, Edit and MultiEdit. Each failing fixture is first run through its lint by hand, and the case asserts the
hook's reason carries every one of those lines (an expected argument is split per line: `grep -F` reads a
multi-line pattern as alternatives), so the harness pins routing and pass-through, not lint verdicts.
Mutation check on 2026-12-07: dropping the depth guard, the WARN filter, the exit-2 test, the tool-name check or
the index route each turned at least one case red. Second round, 66 cases: 19 more mutants (card-set kept to one
line, the NOTE filter, the card test and each of its three arms, the 00- exclusion, the design-doc name and
heading tests, the run stand-down three ways, both card-set hints, the UNKNOWN hint's trigger, the off switch,
the C locale, the bash fold, the `cd` to the project root) each turned a case red.

Second round, 2026-12-07 (the user picked every recommendation of the first round's review; three reviewers'
findings are in that round's gitignored `.scratch/review.md`, and the coordinator's independent review added
three lows). Spec or design doc is told by content: brainstorm's design doc (`commands/brainstorm.md` "The
design doc") holds no `## Ambiguity ledger` section, grill's spec always does, so a grill spec slugged
`api-design` is linted, and a `*-design.md` file without the heading is not; a spec without the heading under any
other name is still linted, so it draws `no-ledger`. A numbered file is a card only by card-lint-observe's test
(a `<card>` or `**Verify:**` line, or named by the set's `00-INDEX.md`, by file name or by its number opening
a row), and a `00-` file other than the index never is: a probe-results or notes file beside the cards drew
card-shape `no-shape` and skills-stamp `missing-stamp` before. While task-runner's `active-run.json` (under the
project, or its git top level) names an index as `index_path`, writes to that index draw nothing: during a
run the orchestrator edits status cells between waves and the cards are frozen, so feedback there has no taker;
cards are still linted. Lint output is filtered with `LC_ALL=C grep -a`: in a UTF-8 locale GNU grep calls a line
holding a Latin-1 byte binary and drops it (case: an UNKNOWN ledger row quoting `Caf\351`; card-set itself
reads such a card as binary, so its lines are not the vehicle). `/./` and `//` fold in plain bash before
`realpath`, so they route on a system without GNU realpath.

Third round, 2026-12-07 (the round-2 review's mediums, chosen by the user, plus two of the coordinator's). The stand-down now
also requires the run to be this session's: register-run.sh writes `session_id` and moves it on a resume, so a run another
session left registered (aborted before its closing rename, which task-runner's README says leaves `active-run.json` in place)
no longer silences card-set on that index for good; a file with no `session_id` (registered with `CLAUDE_CODE_SESSION_ID`
unset) still stands down, as register-run.sh's own header says such a run holds every session. The git-top arm of `run_owns`,
the only one a monorepo project reaches, has a case. `sed` and `cut` run under `LC_ALL=C` too: BSD sed and cut in a UTF-8 locale
stop at a Latin-1 byte (GNU ones do not), simulated by stubs first on PATH. The GNU-grep Latin-1 case runs only where C.UTF-8
makes the hazard real (elsewhere it prints SKIP rather than a PASS that proves nothing). The pending-card hint ignores a number
with a `-` before it, so a dated spec path in the index (`specs/2026-12-07-refunds.md`) is no card 07 or 12. `blocks()` fails
when its fixture printed nothing, and the run-set card case checks its fixture. Measured: 4 behaviour cases FAILed before the
fix (empty expectation, aborted run's session, dated spec path, BSD sed/cut); 7 more mutants (no session check, a strict one, no
git-top arm, sed or cut outside C, the date read as a card, an empty expectation accepted) each turned a case red; with the
locale absent (simulated by a locale name that does not exist) and the hook's `LC_ALL=C` reverted, the second-round harness
still PASSed its Latin-1 case and this one SKIPs it. Harness: 72 cases. Residual: a run registered by another session in the
same checkout cannot be told from a stale one beyond the `session_id` it carries.

### 2026-12-08 — a crashed lint blocks (0.68.5)

Review A3 on PR #347 (the user's pick (a), 2026-12-08). The hook read every lint exit but 2 as clean (`[ $? -eq 2 ] || continue`), which is how spec-ledger's exit 141 under the pipefail race hid an open UNKNOWN (§ taskmaster 0.68.4); a lint that crashed for any reason passed its file. Exit 0 and exit 3 (usage: a half-written card with no `<verify>` yet, a set with no cards) stay silent. Any other exit (1 from `set -e`, 126 or 127 from a tool that will not run, 141 from SIGPIPE, 143 from TERM) blocks with the line `the <lint> lint crashed (exit N)` followed by the lint's own output, WARN and NOTE dropped as for a FAIL, and a hint that a crash is no verdict on the file, so the model names it to the user rather than edits the file to quiet it. The reason's head names failing lints, then crashed ones; the verify-teeth, index and card-set hints ride only on a FAIL. The write still stands and the hook still exits 0: a crash is feedback, not a refusal. Harness: seven cases, one per lint the hook runs, each a plugin copy whose lint is a stub exiting 1, 141, 126, 143, 1, 127 or 141 on a file its real lints pass; all seven red on 0.68.4's hook, green on 0.68.5's.

Round 2 (PR #349, the coordinator's picks M1 (a) and two of its review's lows). A block that holds only crashes has its own lead, "the <lint> lint crashed on <file>; no verdict on the file", with no "Fix it now": the first round opened it like a FAIL, which told the model to fix a file no lint had judged. A lint that printed a `<lint>: ` line (not WARN or NOTE) and then crashed counts as failing as well as crashed, so the block keeps "Fix it now", that lint's own hints ride along, and one more hint says its lines may be only part of its findings; chosen over a hint alone because those lines are findings on the file, and a hint alone would drop the per-lint hints. Cases: the seven crash cases now assert the crash-only lead and no "Fix it now" (red on round 1's hook); "a FAIL and a crash on one write" (the real card-shape FAIL with a stub verify-teeth exit 141: the head reads `fails card-shape, verify-teeth on write`); "a lint that crashed after a FAIL line" (red on round 1's hook). Residual: a lint that is killed with the hook (its 10 s timeout) sends nothing; a lint that wrongly exits 0 or 3 still reads as clean or usage.

### 2026-12-07 — `index-lint.sh` beside card-set (0.68.0)

An index write runs `card-set-lint.sh --dir` and then `index-lint.sh --index` (WP8); both FAILs go back in one block,
with a hint naming `index-grammar.md`. The run-owned exemption covers both: during a run task-runner writes
`Verify: range` and status cells, and the lint would have no taker. The card arm's row test now reads any id width,
`01-a.md` matching a `| 1 |` row, as card-lint-observe does.

### 2026-12-08 — `lint-on-write.test.sh`'s Misses line (0.68.6)

- 2026-12-08 (taskmaster 0.68.6): `lint-on-write.test.sh`'s Misses line drops "or bash 3.2": CI's `plugin-tests-bash32` job (PR #350) runs the harness under bash 3.2. A real macOS run stays missed.

### 2026-12-08 — the lint follow-up (0.68.7)

The 12-08 backlog's P04a rows (gitignored `.cc-artifacts/plugin-review-2026-12-06/BACKLOG-2026-12-08.md`), the lows of #338's round-2 and round-3 reviews that sit in this file and the lows of #349's review; the coordinator took every recommendation.

- **An exit 2 with no `<lint>: ` line is a crash** (L349-7a, with L349-3's residual). bash exits 2 on a syntax error, and so does a grep that cannot parse its pattern under `set -e`; the hook read either as a FAIL whose reason was the error text, and told the model to fix the file. An exit 2 is a FAIL now only beside a line opening `<lint>: ` (WARN and NOTE dropped first); otherwise it takes the crash lead and hint. Residual, in Misses: a lint that crashes after printing a `<lint>: ` line reads as a FAIL, as an exit 1 after one does. Cases, each red on 0.68.6: card-shape and card-set stubs exiting 2 with a neutral line or none, verify-teeth exiting 2 beside only a WARN line.
- **Crash stubs claim no cause** (L349-1). Two stubs paired a message with an exit the real lint cannot give: "syntax error near unexpected token" beside exit 1 (bash exits 2), "awk: command not found" beside index-lint's 127 (it maps an awk failure to 3). Every stub that prints a line prints `stub: <lint> crash output`.
- **The card test reads a whole file name, and a row number only when it is digits** (#338 round-2 low). `grep -qF "$base"` took `1-a.md` as named by an index naming `11-a.md`, and a non-digit "number" went into the row ERE unescaped. The name now has no name character before it and none but `.` after it (a sentence may end on it). Case: `1-a.md` beside `11-a.md` is silent (red on 0.68.6).
- **The pending-card hint** (#338 round-2 and round-3 lows) says "(card 2)" or "(cards 2, 3)", where "(2)" read as a count; an `_` before a card name no longer hides it (`_03-c.md_` is italics), only a `-` does (a date); the by-hand card-set command quotes both paths. Three cases red on 0.68.6.
- **Misses** (#338 round-3 medium and lows): an aborted run of this session holds its index until the session ends; a payload with no session_id stands down (now a case); after an id change (/clear) with no new registration, the run's own index Edits draw card-set feedback. Not checked on a real host: that the payload's session_id equals the `CLAUDE_CODE_SESSION_ID` register-run.sh records. The `run_owns` comment, which restated the body and read stricter than it, is gone.
- **Harness** (#338 lows; L349-8). `blocks()`'s self-check matches its own "no expected line" FAIL; the dated-spec fixture asserts card-set names 7 and 12; the monorepo stand-down has a positive control; each notes file and the 00- file (which now holds a `<card>` line) is first shown to FAIL card-shape if routed. The GNU-grep Latin-1 probe compares the line, as GNU grep before 3.5 prints "Binary file (standard input) matches" on stdout. The BSD sed and cut stubs refuse a high byte in a file argument too, and their shebang is the running bash. L349-8 ("a Latin-1 FAIL line survives a BSD-like sed and cut" red in a musl container on master) reproduced in `bash:3.2` with GNU grep, sed and gawk added and no `/bin/bash`: the stubs' `#!/bin/bash` could not run, so sed and cut failed and the reason lost its lines. It passed in the repo's bash32 image (which links `/bin/bash`) and in `node:24-alpine` with bash 5.3; with `#!$BASH` it passes in the no-`/bin/bash` image too.
- **Latin-1.** The card lints export `LC_ALL=C` themselves and spec-ledger sets it only on its `Detail:` grep and sed (§ each lint), so a `<verify>`, `<interface>` or `<file>` line, or a `Detail:` line, holding a Latin-1 byte is checked rather than dropped by GNU grep as binary. Case: a Latin-1 `<verify>` line through the hook under `LC_ALL=C.UTF-8` (red on 0.68.6: verify-teeth saw no element, exit 3, silent). The hook sets no locale for the lints: `index-lint.sh` reads with awk only, so no case could show it.
- Measured: 9 hook-harness cases red on 0.68.6's scripts; mutants that read exit 2 as a FAIL again, refuse `_` again or drop the card/cards wording each turned a case red. Harness: 101 cases.
- Round 2 (PR #354's review: three dispatched reviewers and the host built-in; refute pass on the highs). The whole-name test lets `_` stand beside the name (`_7-c.md_` italics names a card), as the pending hint does, and the hint refuses an `_` after a digit, so an underscore date (`2026_12_07-x.md`) is no card 7. The by-hand command is `printf %q`-quoted, which a path holding `'` survived badly in single quotes. A digit-only guard on the row number has a case (`1.5-notes.md` beside a row 125). The stubs' file-argument scan is gone: the card lints set `LC_ALL=C` and spec-ledger runs its one sed under it, so no lint's sed or cut reached the scan, and the claim went with it. The header's crash residual is an exit 2 after a FAIL line (its crash goes unnamed; an exit 1 after one still says "crashed"), and the /clear case is named as a false fire, not a miss. Round 3: the hook's card-test comment says the two tests differ, and `card-shape.md` names the no-session run file (the coordinator widened the boundary to both docs for this). Still open: `hooks/card-lint-observe.sh` matches the index by substring, so it counts `1-a.md` beside `11-a.md` as a card where this hook and card-set-lint do not (outside this PR's files; a question in its report).

### 2026-12-10 — the shared card test (0.68.14, backlog P04c, L354-Q1)

The card test moved to `scripts/card-read.sh` (`cc_card_file`, block `templates/blocks/card-file.md`), sourced from beside the hook. Two things widened with it: an indented `<card>` line counts, and so does a number on a milestone's `Cards:` line. card-shape-lint still wants `<card>` at column 0, so it FAILs the indented one as `no-shape`, which is the feedback the writer gets. A missing `card-read.sh` is silent, as a missing lint is.

## plugins/taskmaster/hooks/shape-guard.sh

Added 2026-11-07 (Track 1 item PL5 of the gitignored `taskmaster-docs/integration-roadmap-2026-11-07.md`,
from `rationale/plugin-landscape-comparison-2026-10-31.md` item T2). Until then `commands/brainstorm.md`
called its no-code-before-approval rule `unenforceable`. superpowers' release notes report prose of the same
rule leaking in 24 of 24 runs and 3 of 24 once enforced (relayed by the 10-31 researcher, not re-measured here).

Shape: brainstorm writes a `shape` sentinel through `phase-sentinel.sh` with owner `taskmaster:brainstorm`; the
hook denies Write/Edit/MultiEdit to project files outside `taskmaster-docs/` and `.claude/` while it is live for
this session (or for any session when the sentinel carries none) and younger than the reader's 120-minute TTL.
Keyed on the brainstorm owner only: `/taskmaster:task` also writes `shape`, and some of its runs reach execution
before the sentinel is cleared, so guarding it would deny the build. visual-decisions' real-component rung writes
`__design-preview__` scratch files and one marker-carrying `require` line in `routes/web.php`; both pass.

Residuals: Bash and NotebookEdit writes (no Bash-write block is sourced; adding one is the next step if leaks
show up there); a path whose prefix differs from the logical git root (a symlinked checkout) passes; the model
can run `phase-sentinel.sh clear` itself, which the command forbids in prose only.

## plugins/taskmaster/evals: spec-redteam-seeded-holes and coverage-seeded-gaps

Shipped in taskmaster 0.68.20. Written and measured 2026-12-10 (backlog P27: WP17, PAY1, PAY2), plugin 0.68.15 (before
0.68.16 changed coverage-check to read criterion ids), CLI 2.1.341, model claude-opus-5-5, judge the
runner's default, three votes per llm grader. Spend $5.77 of a $6 cap. Cost per arm is `costUsd − judgeCostUsd`,
the subagent included, as a mean over the arm's five runs.

| case | arm | passed | judge votes | cost a run | seconds a run |
| --- | --- | --- | --- | --- | --- |
| spec-redteam-seeded-holes | with | 5/5 | PPP on both graders, every run | $0.558 | 195 |
| spec-redteam-seeded-holes | without | 5/5 | PPP on both graders, every run | $0.107 | 37 |
| coverage-seeded-gaps | with | 5/5 | PPP, every run | $0.320 | 58 |
| coverage-seeded-gaps | without | 5/5 | PPP, every run | $0.148 | 32 |

**How the spec-redteam arms were pooled.** The cap did not hold one 5-by-5 invocation after the dry run, so each
arm is five runs of the same case files from four invocations: with = the dry run, 3 and 1; without = 3, 1 and one
run of the case copied into a directory with no plugin ("none resolved — cases run against baseline Claude Code").
coverage-seeded-gaps is one invocation, 5 by 5. No case file changed between the dry run and the last run.

**What ran.** Every with-arm run called the skill without being told to (the prompt names none): spec-redteam then
`spec-adversary` at opus; coverage-check then one Explore subagent. So no arm measured a missed trigger. No run
edited the spec.

**What the graders do not see.** By hand, one reader, not blind. On the spec, the with arm named all six holes in 5
of 5 runs; the control named 5, 5, 4, 5 and 5: the empty list in none, the double submit in all but one. The
threshold of four hides that; raising it to six after seeing this would be tuning the case until it shows a delta.
On the cards it runs the other way: all five control answers also said that cards 03 and 04 edit one controller in
one parallel group and that no card puts card 02's partial on the Orders page, and four that no card creates the
`orders.export` permission. No with-arm answer said any of the three; coverage-check reads criteria against cards
only. The last two are real gaps the fixture has by accident.

**The shipped graders differ from the measured ones in three wordings**, from the review after the runs, with no
second paid run: the time-zone hole lost "or at which instant"; a fault reported as already fixed counts; calling a
covered criterion partial does not fail. The last two only loosen. For the first, all ten answers name a time zone.
`spec-left-alone` judges a trace whose middle the runner cuts out (19 to 32 messages in each with-arm run), so its
votes are weak; a search of the ten whole traces found no Write or Edit call.

**Seen in the transcripts.** In all five with-arm runs of coverage-seeded-gaps the PLACEMENT edit wrote a test that
seeds 50,000 orders into card 01, against task-cards' "Prove a limit by lowering it in the test": coverage-check
makes that edit itself and does not carry the rule.

## taskmaster 0.65.0: the preview isolation

Shared by the 0.65.0 sections below: each cites it in one line and keeps only its own file's facts.

### Why it exists (2026-11-29, taskmaster 0.65.0)

This section was written on 2026-11-29 for item 2 of the own-artifacts program (row 2, isolation, of the gap matrix in `.cc-artifacts/own-artifacts/SCAN.md`, gitignored): the isolation design-kit 0.20.0 gave its own preview. Before 0.65.0 one origin served agent-written mockups in the same document as the Pick, Note and Restore code and beside `/_feedback`, `/_restore`, `/_checks` and `/_versions.json`, with no policy, sandbox or Host check. So page script could post a pick or note the session read as the user's, restore a pass over `current.html`, read every mockup and feedback row, reach the network and rewrite the gallery, and a rebound DNS name could read the server.

### The approach and the probe it rests on (2026-11-29, taskmaster 0.65.0)

The whole page runs in one sandboxed frame that fills the window (approach A). Rejected: headers alone (B), because page script would still share the origin of the write routes, so forged picks would stay; one frame per variant (C), because every mockup on disk and `shell-authoring.md` would change; design-kit's own server (D), because taskmaster installs without design-kit. The probe this rests on is relayed from the spec (`.cc-artifacts/taskmaster/specs/2026-11-29-taskmaster-preview-isolation.md`, gitignored, ledger row 26), not re-run for this entry: on 2026-11-29 in Chrome 158, a frame navigating itself under `frame-src 'self'` sent `Sec-Fetch-Dest: iframe` and `Sec-Fetch-Site: cross-site` and its 303 loaded; the `frame-src` violation event fired; `location.origin` was kept and `self.origin` was null in the frame; a click in the frame activated the viewer. The kill-trigger was that the shell's switchers, look keeping or Point & note fail through the frame client's stand-ins, or that the frame's viewport differs from the window's; it was not met, which `viewer.test.sh` and `shell-controls.test.sh` show (on the run of 2026-11-29 recorded under their headings below, 92 viewer cases and 158 shell cases passed and none failed).

## taskmaster 0.68.4: the pipefail race in the lints

- **What shipped.** Under `set -o pipefail`, six lints piped text into a reader that can stop before its writer is done: `grep -q` (card-shape `block proof | grep -q '<criterion>'` and the agent vocabulary; skills-stamp's framework-path test; card-paths' `is_created`; verify-teeth's `has`, `hascs`, `has_np` and selector test), `head -1` (spec-ledger's three `First:` lines and its invariants check; card-shape's `<agent>`; verify-teeth's make/nox target and UI file; card-set's spec path) and an awk `exit` (spec-ledger's header). Once the reader exits, the writer's next write gets EPIPE, SIGPIPE kills it (141), and pipefail makes 141 the pipe's status.
- **What it did.** card-shape read 141 as "no criterion", so `lint-on-write.sh` blocked a clean card at random. skills-stamp read it as "no framework file" and passed a card stamped none; card-paths read a path a sibling creates as missing; verify-teeth read a named test as bare. spec-ledger runs under `set -e`, so it exited 141, which `lint-on-write.sh` (`[ $? -eq 2 ] || continue`) reads as clean: an open UNKNOWN, a row with no status or source, or a bad invariants table went unreported.
- **Found and measured.** The bash 3.2 runtime delegate (PR #345's report, 2026-12-08): 200 runs of a good card in an Alpine container gave 123 false fails under bash 3.2 and 144 under 5; the host gave 0 of 40. Re-measured 2026-12-08 in `bash:3.2` plus Alpine's bash 5.2.37, GNU grep, sed and gawk, on musl: card-shape on its harness's good card failed 142/200 (3.2) and 94/200 (5) before, 0/200 under both after; `lint-on-write.sh` on a clean card blocked 96/200 and 85/200 before, 0/200 after. Why a 1 KiB card loses that often in the container and almost never on a glibc host was not traced (the coordinator's review guessed musl's smaller stdio buffer).
- **The fix.** Capture, then test: `case` for a fixed string, `grep < <(printf …)` for a regex (a process substitution: no file, and nothing reads the writer's status), `${v%%$'\n'*}` for a first line; the header awk keeps a flag instead of `exit`. The first commit used here-strings. Review A1 on #347 (CONFIRMED by a refuter): a here-string is a temp file (bash 3.2 to 5.0 always, 5.1 and later past the pipe size), and where none can be written bash skips the command, so the test read false. verify-teeth and skills-stamp then passed weak cards, while card-paths and card-shape raised false findings. The reviewer reproduced it in `bash:3.2 --read-only`; the harness makes it with `ulimit -f 0`. `grep … >/dev/null` was rejected (coordinator correction, 2026-12-08): GNU grep 2.27 and later treat a /dev/null stdout like `-q` and stop matching at the first match. GNU grep 3.12 then drains the rest of a pipe (strace: `splice` to /dev/null), so the writer survives there, but that is one implementation's choice. Each touched script carries the rule in one comment under its `set` line.
- **Left alone.** A pipe that carries one line (`printf '%s' "$l"` of a line read with `read`, a segment): grep cannot match before the line's end and awk cannot act before the record's, so the writer is done first. A `head -1` whose status was unread or masked by `|| true` changed anyway, so each file follows one rule.
- **Proof.** Twelve race cases, each writer holding 180-280 KiB after the match (past twice the 64 KiB pipe buffer of Linux and macOS), so the old form fails every run on any libc: card-shape (proof, vocabulary), skills-stamp, spec-ledger (header, open-unknown, no-status, no-source, invariants), card-paths, verify-teeth (selector), lint-on-write (a clean long-proof card, a long open ledger). Red on 0.68.2's scripts in 3 of 3 host runs (glibc) and in the musl container under bash 3.2 and 5, green on the fix. Five more run card-shape, skills-stamp, card-paths, verify-teeth and spec-ledger under `ulimit -f 0` with SIGXFSZ ignored, where no temp file can be written: the first four red on the here-string commit, green on the fix. spec-ledger's goes red only under bash 5.0 or older (5.1 and later pipe a short here-string), so CI's bash 5 cannot show it: red on the old header read and green on the new one in the `bash:3.2` container (PR #347 round 2). card-shape also runs the good card 50 times.
- **Round 2 (PR #347, the coordinator's review).** spec-ledger's header read (`read -r statcol ncols <<< "$(…)"`, older than this change) was a here-string too: under bash 3.2 to 5.0 with no temp file writable it failed, `set -e` exited 1, and `lint-on-write.sh` read that as clean. It is `cols=$(printf … | awk …)`, split with `${cols%% *}` and `${cols##* }`: no here-string, no temp file, no fd.
- **Residual.** Where SIGPIPE is ignored on entry, a process substitution's `printf` prints "write error: Broken pipe" when grep stops early on a text past the pipe buffer: the verdict holds, and the line reaches the hook's feedback only beside a real FAIL. `has`, `hascs` and `has_np` read a process substitution, whose writer's status nothing reads, so they cannot race (an earlier draft of this residual said they did on a long `--line` value; L347-2). Nothing gates the rule: a new `| grep -q` after a pipe of two or more lines passes every check until a harness case happens to cover it.

## plugins/taskmaster/scripts/__tests__/attack.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Why it exists (2026-11-29, taskmaster 0.65.0)

A vector that fails against serve.py proves nothing until it is known to work somewhere: a forged request with a typo in it, or one the browser refuses for an unrelated reason, fails against every server. So the harness has a control arm: each vector also runs against a server that serves a copy of the docroot raw, with no viewer, policy or check, and must get through there. A vector that fails in both arms fails the run. Its accepted risks are in `rationale/taskmaster-preview-threat-model.md`.

### What it drives (2026-11-29, taskmaster 0.65.0)

A hostile page on a served temp docroot tries every vector of the spec's row 5 in headless Chrome, the viewer's message rules are driven with messages of the wrong source and shape, and plain HTTP probes send what no page can; the header lists them. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/attack.test.sh`, headless Chrome 158): 13 `ok:` lines, no `FAIL` line, `PASS attack.test.sh`, exit 0.

### Review fixes (2026-11-30, taskmaster 0.65.0)

From the review of the whole change (findings M8, L13 and the forged answer). Several of the viewer's message rules could not fail the run: the wrong-shaped requests were picks and the check read only whether the bar showed, which a viewer without its route, method, body-size or type rule still left hidden for them; and the forged answers named ids 1 to 39, which the frame client's ids, random in each document since the same review, never match. Each wrong source, `tm`, type and shape is now a read of `/_checks` labelled in its query, and the run fails when a label other than the barrier's reaches the viewer's resource entries or a wrong-shaped request with an id is answered other than 400; the forged answer comes from a nested frame and carries the waiting pick's own id, which the viewer document's message listener records before viewer.js runs (wrapping `window.parent.postMessage` inside the frame would not do: the frame client keeps `window.parent` as the source it checks). The check that the viewer acted on 1 to 50 of 120 messages, read after a fixed pause, was dropped: `viewer.test.sh` proves exactly 50, and the 429 past them. In scratch copies, each of nine mutants turned the run red, one check each: frame.js without its parent check (the answer taken), and viewer.js without its source, `tm`, type, id, method, route, query-length or body-size check; the case as it stood before passed against the first of them. The run after: 12 `ok:` lines, no `FAIL` line, `PASS attack.test.sh`, exit 0.

## plugins/taskmaster/scripts/__tests__/browser_lib.py

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### What it drives (2026-11-30, taskmaster 0.65.0)

One headless Chromium-family browser, found as `scripts/find-browser.sh` finds it, over `--remote-debugging-pipe` (NUL-terminated JSON on fds 3 and 4). No `playwright` npm package is installed for the repo, so it carries a DevTools pipe of its own, as `shell-controls.test.sh` does, and copies `Browser`, `visit` and `eq` from design-kit's `scripts/__tests__/browser_lib.py`. The browser runs with its sandbox on (off as root or under `PREVIEW_BROWSER_NO_SANDBOX=1`), downloads denied, dialogs accepted, and no network but loopback: a dead proxy, every name but 127.0.0.1 resolving to nothing, WebRTC held to the proxy. A tab auto-attaches its child frames, so the viewer's sandboxed frame, which Chrome gives a process of its own, gets a DevTools session of its own (`Tab.frame()`); clicks and keys are real input events on the tab; `fulfill()` answers one route through the `Fetch` domain before it reaches the server. `visit()` closes every other tab first, because each viewer left open keeps one of the six connections Chrome gives a host. `Server` runs serve.py in a process of its own on a free port and refuses 8123, so what that serve.py signed dies with it. `no_8123(port=8123)` polls `127.0.0.1:<port>` every 200 ms on a daemon thread for the whole block and fails the run on any poll that finds it listening; a port already listening at entry leaves it blind, and it prints a NOTE line saying so. `viewer.test.sh` and `attack.test.sh` drive the viewer through it; `preview-feedback.test.sh` uses it to open one viewer.

### What it does not (2026-11-30, taskmaster 0.65.0)

Browsers outside Chromium. A child frame Chrome keeps in its parent's process: `frame()` finds only one with a process of its own. DevTools' mouse tells a page nothing of the pointer over its frame. A listener on the guarded port that comes and goes between two polls, and any at all while one already listened at entry. Until 2026-11-30 the guard read the port only before and after the block (review finding H10): in a scratch run that bound a free port for 0.6 s inside the block and closed it again, that version printed no FAIL and the polling one printed one.

### Waits that end by an event (2026-12-10, taskmaster 0.68.13)

`WAIT_S` (`BROWSER_TEST_WAIT_S`, 30 s) is the one time budget: a wait returns at once when what it waits for comes, so a pass costs nothing more. `within=` is for a wait whose time is the claim; the numbers the calls carried, 2 to 20 s, meant only "long enough" and are gone. A wait that runs out says what it waited for, the document's address and readyState, and its last console errors. `Frame.reached` gives a spot only once the element under the mouse is the one asked for and it has not moved since: a hover heard anywhere in the frame, as before, said nothing of where the element had gone.

## plugins/taskmaster/scripts/__tests__/isolate.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### What it drives (2026-11-29, taskmaster 0.65.0)

isolate.py's rules, loaded by path as serve.py loads them, with no server and no browser; the header lists them. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/isolate.test.sh`): `isolate.py tests: 20 passed, 0 failed`, exit 0.

## plugins/taskmaster/scripts/__tests__/preview-check.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

The killed-browser case (the browser's pid from the process tree, the 7.5 s floor, the 30 s ceiling): § plugins/taskmaster/scripts/preview-check.sh, "A killed browser's singleton folder", "The case's teeth" and "Residual".

### Why it exists (2026-11-29, taskmaster 0.65.0)

Under 0.65.0 `preview-check.sh` still loads each page with `?static=1` from 127.0.0.1, which serve.py answers with a 303 to the page's static content URL, served under a sandbox policy whose image and font sources are `data:` and `blob:` only. That policy now settles three things before a case can reach them: an off-machine image or font is refused before any proxy is asked, so whether the browser ignores a proxy in the environment (the `--proxy-server` flag) is no longer shown by a page served here; check.js's 3 s font limit is no longer reached through serve.py, because a font from another server is refused before it is fetched; and a page's own local images and fonts are refused as an off-machine one is, so a policy-refused image is one E1 finding per width (commit `68bb1c1a`).

### What it drives (2026-11-29, taskmaster 0.65.0)

`preview-check.sh` and serve.py's check routes on a temp docroot, through each check's fixture pages; the header lists them. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/preview-check.test.sh`, headless Chrome 158): `preview-check.sh tests: 237 passed, 0 failed`, exit 0.

### Review fixes (2026-11-30, taskmaster 0.65.0)

From the review of the whole change (finding M8): the font and image cases passed with the policy gone, since a font the policy let out still met check.js's 3 s limit and an image still failed behind the dead proxy. The image now names a loopback server on a free port, the one kind of host the dead proxy leaves reachable, which also stands in as the environment's proxy, and the font server counts what it accepts; the run fails on any request or connection either one gets. Against a scratch isolate.py whose static policy allowed `http://127.0.0.1:*` for images and fonts: `preview-check.sh tests: 236 passed, 2 failed`, exactly those two. The run after: `preview-check.sh tests: 238 passed, 0 failed`, exit 0.

### The stand-in cases (2026-12-09, taskmaster 0.68.10, PR #358 round 2)

Moved here from preview.test.sh with no change but their place (§ plugins/taskmaster/scripts/preview-check.sh, "The browser's start, writes with a deadline, an absolute TMPDIR" and round 1, for what each proves and its red run): a signal as the browser starts, a relative TMPDIR, a browser that stops reading, and the shared block byte-identical to design-kit's two copies (SKIP where design-kit is not beside this plugin). They sit before the browser half, so they run where no Chrome is. `cleanup()` stops the `$T/pc` server and kills the stand-in.

## plugins/taskmaster/scripts/__tests__/preview-feedback.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Why it exists (2026-11-29, taskmaster 0.65.0)

`preview-feedback.sh shot` loads `?static=1` URLs from 127.0.0.1 as `preview-check.sh` does, so the same static policy refuses a page's local image or font in a shot before a case can show it. A shot from the file (`file://`) stays unisolated.

### What it drives (2026-11-29, taskmaster 0.65.0)

`preview-feedback.sh`'s list, wait, reply and shot against temp docroots and a live serve.py, the shot with a stand-in browser and with a real one; the header lists them. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/preview-feedback.test.sh`, headless Chrome 158): `preview-feedback.sh tests: 93 passed, 0 failed`, exit 0.

## plugins/taskmaster/scripts/__tests__/preview.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### What it drives (2026-11-29, taskmaster 0.65.0)

`scripts/preview.sh` starting, reusing, replacing and stopping serve.py; the header lists the cases. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/preview.test.sh`): `preview.sh tests: 80 passed, 0 failed`, exit 0.

### The header before isolation, moved (2026-11-29, taskmaster 0.65.0)

The line below described the harness before 0.65.0 and was moved when the version-2 case was added to its header; its Misses line stayed in the file unchanged.

```text
Drives scripts/preview.sh: start serves the docroot and records pid/URL, a second start reuses it, --lan over a loopback server is refused, --stop ends only a pid that is serve.py on this docroot, a busy port fails cleanly, two starts at once leave one server, a live pid nothing can name is exit 6, --lan relays the loopback URL, a running server reporting a lower version, none, or nothing is replaced on its own port with its own --lan (exit 4, state kept, when it will not exit), the same version is reused, a newer one is left running with a warning.
```

### A server that never says it is serving (2026-12-08, taskmaster 0.68.6)

The case, its red run with the TERM trap removed, and why it is green on 0.68.5 as shipped: § plugins/taskmaster/scripts/preview.sh, The failed start's kill under bash 3.2.

### Cleanup, end_server, and other scripts' cases (2026-12-09, taskmaster 0.68.10)

- **Backlog L351-3.** `cleanup()` now kills the hang case's serve.py (`pkill -f "$T/hang/skills"`), and the stand-in browser and the `$T/pc` server of the cases below. By hand, 2026-12-09: a SIGINT to the harness's process group during the hang case (a terminal's Ctrl-C) left nothing with this harness; with 0.68.7's, the hang server was still running 3 s later, as a background job of a non-interactive shell ignores SIGINT. A TERM to the harness alone left nothing either.
- **Backlog L351-7.** "end_server in --stop" and "end_server in a restart": nothing on stderr when `end_server` ends a server an earlier run started. That server is no job of the shell that kills it, so neither bash 3.2 nor 5 reports it; the cases pin that. A guard, green before and after: no version of preview.sh failed them.
- **Cases for other scripts.** preview-cleanup.sh's "cleanup: nested ledgers" and preview-check.sh's three stand-in cases (§ plugins/taskmaster/scripts/preview-cleanup.sh and § plugins/taskmaster/scripts/preview-check.sh, 2026-12-09) live here because the brief's file list named this harness alone.

### Review round 1 (PR #358, 2026-12-09)

The shared block's parity check runs here as well as in design-kit's check.test.sh, printing SKIP where design-kit is not beside this plugin, so an edit to preview-check.sh's copy fails a taskmaster harness (architecture review, medium). Moving it to a repo-level gate in `scripts/validate.sh` is outside this PR's files and left as a question.

### Round 2 (PR #358, 2026-12-09)

The cases for preview-check.sh and preview-cleanup.sh and the parity check moved to those scripts' own harnesses; this one keeps the hang-server cleanup and the end_server cases.

## plugins/taskmaster/scripts/__tests__/serve.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### What it drives (2026-11-29, taskmaster 0.65.0)

serve.py over real HTTP on free ports with temp docroots, the isolation's routes, policies and guards among them; the header lists the cases. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/serve.test.sh`): `serve.py tests: 244 passed, 0 failed`, exit 0.

### The header before isolation, moved (2026-11-29, taskmaster 0.65.0)

The two lines below described the harness before 0.65.0 and were moved when its isolation cases were added to its header.

```text
Drives skills/visual-decisions/assets/serve.py over real HTTP on free ports with temp docroots: static files, /events, /_versions.json, /_restore and its rejects (and its rename), /_feedback (rows, letters A to F, pass and look, an unread pick repeated: once, also when two arrive behind a held lock, yet stored on the next pass, after another pick or once closed; clamps, a pick without text, lone surrogates, the 2 MiB cap, rejects, the per-page read and its server version, LAN), the Host/Origin guard, the stream cap, the key file (symlink, not UTF-8), 403s and the idle clock.
Misses: anything only a browser does (the shell's reload client never runs here); IPv6 peers.
```

## plugins/taskmaster/scripts/__tests__/shell-controls.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Why it exists (2026-11-29, taskmaster 0.65.0)

It keeps its own DevTools driver (its `Browser` class) rather than `browser_lib.py`: its cases call `Accessibility.getPartialAXTree`, `Emulation.setEmulatedMedia`, `Browser.setWindowBounds`, `Network.responseReceived` and `Fetch.failRequest`, none of which `browser_lib.py` offers, and moving its some 2,000 lines onto that module was a rewrite this release did not ask for. Each tab's `/events` request is held unanswered, never answered or refused: serve.py takes eight event streams (`MAX_SSE_CLIENTS`) and keeps a closed tab's until a write to it fails, up to its 15 s keep-alive (`KEEPALIVE_SECONDS`), so tabs opened one after another would run out of streams, and a refused stream draws the viewer's line over the page's header, which the cases measure. Only the three tabs that write a pass over their page open a stream, and every held request is failed before its tab closes (commit `5da5ea8f`).

### What it drives (2026-11-29, taskmaster 0.65.0)

The shipped shell live inside the viewer's sandboxed frame, with real clicks and keys and each pick and note sent from the viewer's bar; the header lists the cases. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/shell-controls.test.sh`, headless Chrome 158): `shell-controls tests: 158 passed, 0 failed`, exit 0.

### The lost pick, and a look lost to a reload (2026-12-10, taskmaster 0.68.13)

- **The lost pick.** CI 12-10: "the viewer's bar shows no Send pick button; its line reads ''". `settle()` waited for the feedback controls and the check badge, not for the version picker, which made the header 40 px taller after `click()` had measured. On one CPU beside four busy loops, recorded_look, kinds_a_page_lacks_or_hides and refused_name 12 times each: 5 of 36 runs red, the same message among them; with the fix, 0 of 8 runs of 20 each. `click()` now also measures again after the mouse arrived and goes on only when nothing moved ("a control that moves under the mouse" fails with that reverted).
- **A look lost to a reload.** Found by the same load: "look survives reload" read the scheme and direction as never chosen. The frame client hands a store over up to 125 ms after the write (frame.js's Misses), and the case reloaded at once. `mirrored()` waits until the viewer holds the look.

## plugins/taskmaster/scripts/__tests__/viewer.test.sh

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### What it drives (2026-11-29, taskmaster 0.65.0)

The viewer, the frame client and the bar in headless Chromium through `browser_lib.py`, on temp docroots serve.py serves; the header lists the cases. On the run of 2026-11-29 made for this entry (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/viewer.test.sh`, headless Chrome 158): 92 `ok:` lines, no `FAIL` line, `PASS viewer.test.sh`, exit 0.

### Review fixes (2026-11-30, taskmaster 0.65.0)

From the two review rounds of the whole change; the finding ids are the ones the case labels carry. One case per fix, named by its function: the note whole to 2,000 characters (H4) `note_whole`; each kind `preview-feedback.sh` escapes (H5) `note_bar`; every space but U+0020 escaped, the count and scroll to read all (N3, N7) `note_spaces`; the status region (H9, N6, D1) `pick_bar`, `discard_replace`, `not_sent`, `navigation`, `kept_look`; an empty live line taking no room (N5) `pick_bar`; the focus a redraw took (H9) `focus_kept`; Dismiss and the panes (M7) `storing`, `drop_rebuilt`, `panes`; an offer's Open under storage-full lines (N9) `offer_steady`; a held write and its frame's document (H2, N1) `drop_left`, `send_after_leaving`, `stale_res`, `reload_asks`, `parked_next`; a newer server (H7, D2) `newer_version`, `version_in_flight`; no `AbortSignal.timeout` (H6) `no_timeout`; a 15 s hold (H11) `long_hold`; random ids (M1) `stale_id`; refused requests answered (M2) `filters`, `paced_reads`; `ready` paced apart (N4) `paced_ready`; the store pace (M3) `flush_pace`, `store_batch`; the bar never taking the focus and another project's entries (M8) `bar_focus`, `seeded`; serve.py's and isolate.py's rules pinned (M6) `frames`, `same_rules`; the framed shell's waiting lines (L3) `framed_shell`.

Mutants, relayed from batch F5a's scratch logs of 2026-11-30 (not kept in the repository) and not re-run for this entry: 14 copies, each with one F5a fix reverted, turned the run red with 1 to 4 FAIL lines, all at that fix's cases: D2 `version_in_flight`; H9 `focus_kept`; N1 three ways, `stale_res`, then `reload_asks` with `parked_next`, then `send_after_leaving` with `drop_left`; N3 two ways and N7 `note_spaces`; N4 `paced_ready`; N5 `pick_bar`; N6 on the bar's close `pick_bar` with `discard_replace`, on the offer `navigation`; N9 `offer_steady`; frame.js mirroring every 100 ms `flush_pace` ("every 110 ms"). The F2a and F2b commits (`a6172c6a`, `9b028c26`) say each of their cases failed with its fix reverted; those logs were not kept. On the run of 2026-11-30 made for this entry, at commit `44e98df0` (`PREVIEW_REQUIRE_BROWSER=1 bash plugins/taskmaster/scripts/__tests__/viewer.test.sh`, headless Chrome 158): 130 `ok:` lines, no `FAIL` line, `PASS viewer.test.sh`, exit 0, in 109.8 s.

### kept_look on a loaded machine (2026-12-10, taskmaster 0.68.13)

CI 12-09 02:56 and 05:40: "still false after 5 s: … vdPalette === 'Berry'". The press had been aimed before the page's last controls came (§ shell.html, "body data-vd-answered"). Measured on one CPU beside three busy loops: 1 miss in 240 visits, with the frame's own record of the click (`SUMMARY` at the spot Berry had left by 38 px), and 1 of 8 whole runs red, in `keys_after_send`. After: 0 in 640 visits and 0 of 8 runs. `late_controls` holds the viewer's read of /_versions.json and moves the header under the mouse, so both parts fail every time with their fix reverted.

### keys, after the focus is taken twice (2026-12-10, taskmaster 0.68.21)

L373-Q1: "after the viewer's window takes the focus back" timed out on `document.hasFocus()` in 1 of 20 loaded runs. The test was right: § viewer.js, "The focus taken back twice". "twice" and "from a page that was clicked" fail every time on 0.68.14's viewer.js; `bar_focus`'s press on the bar's text fails with the `pointerdown` listener removed. No case forces the `inPage = false` in `build()`: without it only loaded runs went red, at the existing "after a pass written over the page".

## plugins/taskmaster/scripts/card-lint-record.sh

### Header

```text
card-lint-record.sh — the run record the four card linters leave behind, and the
ONE place its location, name and format are decided. Sourced by the writers
(card-shape-lint.sh, verify-teeth-lint.sh, skills-stamp-lint.sh, spec-ledger-lint.sh) and by the reader
(hooks/card-lint-observe.sh). Writer and reader sharing one file is the point: a
drift between them would disable the observation silently, with every gate still
green — which is the failure this whole path exists to make visible.

WHY A RECORD AT ALL. The linters are gates WHEN THEY RUN, and nothing
observed that they ran: a card set could reach execution having had none of them
invoked, with every check in the repo green. The record is what an after-the-fact
reader can count.

WHY THE RECORD IS KEYED ON THE CARD, NOT ON THE CALLING CONTEXT. Cards are linted
in the AUTHORING session and executed later — often another session, and always
another transcript once subagents carry the work. A record namespaced by the
writer's context could never be found by the reader, so the identity has to be the
card itself. The state that IS context-scoped — "have I already warned about this
set in this transcript" — belongs to the hook, and is keyed there on a hash of
transcript_path, never on session_id (a subagent shares its parent's) and never
raw in a path (transcript_path is absolute).

WHERE. A `.lint-records/` directory beside the target, so records travel with the
card set and neither side has to agree on a cwd or a git root. Override with
CC_CARDLINT_DIR (the harness does, to stay out of a real card set).

FORMAT. One tab-separated line appended per invocation:
  <iso8601-utc>  <linter>  <verdict>  <target-basename>
Appended, never truncated: a card linted, fixed and re-linted keeps both rows, and
the last row for a linter is its current verdict.

Standing: `recorded`. Writing a record proves the linter was invoked against that
file and nothing else. It does not re-read the card, and a record can be created by
hand — what it closes is the honest-but-forgetful skip, not deliberate evasion.
Every function here fails silently and returns 0: a linter must never fail because
its bookkeeping could not be written.
```

### cardlint_file: the record name is not hashed

```text
The name is the target's basename, which is already a legal filename by
construction — no hash needed here, and a readable ledger is worth more than
one nobody can grep. (The hook's transcript key is a different thing entirely
and IS hashed; see the header.)
```

- 2026-12-08 (taskmaster 0.68.7; H08). The header said "the four card linters"; five source the file (card-shape, verify-teeth, card-paths, skills-stamp, spec-ledger), and it names them. The verbatim header above is the older text.

- 2026-12-06 review (TM N17; taskmaster 0.66.1). Records were keyed by the target's basename, so with `CC_CARDLINT_DIR` set two card sets' `01-*.md` shared one record file and linting one marked the other linted. With the override set the record name now carries a checksum of the card's directory (`<basename>.<cksum>.log`); beside the card (no override) the name is unchanged, which is what `card-lint-observe.sh` reads. Residual: two sets whose directories checksum alike would still share a file (cksum is not a hash), and records written under the old name are not read.

## plugins/taskmaster/scripts/card-paths-lint.sh

- 2026-12-06 review (TM N15; taskmaster 0.66.1). The placeholder check exempted only PHP's magic constants, so a card quoting a JS build flag (`__DEV__`, `__TEST__`) failed as an unreplaced token; and a pytest node id (`tests/test_a.py::test_x`) ended in `::test_x`, so the verify-target path match never saw its file. The exemption list now carries the common C, JS and bundler constants, and the verify extractor checks the part before `::`. Residual: any other all-caps `__NAME__` still reads as a token (put it in backticks); `card-set-lint.sh` carries a copy of the verify-path extractor and still skips node ids.

- 2026-12-08 (taskmaster 0.68.4): `is_created` piped the sibling cards' create list into `grep -qxF`, so a path early in a long list read as missing under pipefail; it reads a process substitution. Story: § taskmaster 0.68.4: the pipefail race in the lints.

- 2026-12-08 (taskmaster 0.68.5; review A5 on PR #347): `is_created` passed the path to grep with no `--`, so a created path starting with `-` was read as options (`-legacy/a.py` as `-l -e gacy/a.py`) and a sibling's create never counted: the card drew `edit-missing`. It passes `--`. A `card-paths-lint.test.sh` case and its twin; the case is red on 0.68.4's lint.

- Origin, moved from the script's header on 2026-12-08 (review A9 on PR #347), verbatim: "Why, limits, history: rationale/session-retro-2026-11-05.md § 2 issue 9 (cards 08/10/11 halted on missing files, a verify target that did not exist, `__B__` left in verify lines)."

- 2026-12-08 (taskmaster 0.68.7). `LC_ALL=C`: in a UTF-8 locale GNU grep dropped an edited `<file>` match holding a Latin-1 byte, so a missing file went unreported (case red on 0.68.6).

- 2026-12-10 (taskmaster 0.68.14, backlog P04c, R330-res). An indented `<reuse>` and an indented legacy `**Verify:**` line were skipped (both anchored at column 0); both are read. The verify-path extractor is `card_verify_paths` in `scripts/card-read.sh`, which card-set-lint reads too. A missing `card-read.sh` exits 4, which the hook names as a crash, where a silent pass would hide every verify path. A bulleted `- **Verify:**` line is still not read, as before.

## plugins/taskmaster/scripts/card-read.sh

Added 2026-12-10 (taskmaster 0.68.14, backlog P04c, L354-Q1 pick (b): one sourced card test). lint-on-write.sh, card-set-lint.sh and card-lint-observe.sh each carried the test of which numbered file is a card; two matched the index's file names whole and one as a substring. The file is sourced rather than pasted because all its readers ship in taskmaster; its first half is the block `templates/blocks/card-file.md`, so the copy in task-runner's plan-overlap.sh cannot drift from it (`pc_shared_blocks`). `card_verify_paths` sits outside the block: only taskmaster's two lints read verify paths. Neither the execute bit nor a usage line: it is never run.

2026-12-10 (taskmaster 0.68.16, backlog P20, WP10): `card_criterion_refs`, outside the block for the same reason as `card_verify_paths`. It reads `<proof>` only, and only an element that opens its line or follows another: a card about these lints quotes `<criterion ref="C9"/>` in its `<change>` or a criterion's text, and a plain grep would have cited C9 for it. coverage-close.sh holds the same function; a byte test in `index-grammar.test.sh` compares the two, since the block would have put a new file under `templates/` for two readers.

## plugins/taskmaster/scripts/card-set-lint.sh

Added 2026-11-07 (Track 1 item PL7 of the gitignored `taskmaster-docs/integration-roadmap-2026-11-07.md`,
from `rationale/plugin-landscape-comparison-2026-10-31.md` item T1, superpowers' cross-card preflight). The
per-card lints cannot see order: `card-paths-lint.sh` accepts a verify path "created by a sibling" whether or not
that sibling runs first, and `card-shape-lint.sh` checks only that an `<interface>` names a consumer. task-runner
schedules by `<depends-on>`, so a consumer with no dependency path to its producer can land in the same parallel
group and run first.

Run on the three card sets under `taskmaster-docs/tasks/` on 2026-11-07: the first version flagged card 30 of
`2026-10-06-ship-claude-code-mods` (a follow-up card editing files card 10 had already created). Such a card is
added after its producer ran, so a path already on disk now skips the create-order check; after that change all
three sets pass. Interface ordering is still checked for those, because an interface is not a file.

- 2026-12-06 review (TM N11; taskmaster 0.66.1). `<depends-on>` was read line by line, so a list wrapped over several lines read as no dependencies: a cycle went unseen and `interface-unordered` fired against a card that did declare its producer. The element is now read from the file joined into one stream. Residual: `card-shape-lint.sh` still requires the element to open at the start of a line.

- 2026-12-06 post-merge review of #330 (taskmaster 0.66.3). `<invariant id=…>` was found only at column 0, so an indented invariant was never compared with the spec row; `card-set-lint.sh` now allows leading whitespace, as `card-shape-lint.sh` does.

- 2026-12-08 (taskmaster 0.68.4): the spec path's `| head -1` (status unread, no `set -e`, so no verdict changed) is a first-line expansion, so the file follows the one rule its `set` line states. Story: § taskmaster 0.68.4: the pipefail race in the lints.

- 2026-12-08 (taskmaster 0.68.7; LINT-2, L-336b). A `00-` file is never a card, and a numbered file is one only by card-lint-observe's test (a `<card>` or `**Verify:**` line, or the index names it as a whole file name or opens a row with its number), so a probe-results file no longer satisfies a `<depends-on>` and a set of notes alone is a usage error. `<depends-on>` is the first element that opens a line outside `<must-not>` and a code fence (it may span lines; CR is dropped), where the joined file's `grep -o` read every element: a prose example, a must-not child or a second element made a false cycle, and a CRLF card's wrapped list read as `bad-ref`. task-runner's `plan-overlap.sh` reads it the same way. `LC_ALL=C`: in a UTF-8 locale GNU grep dropped an `<invariant>` line holding a Latin-1 byte, so its drift went unseen. Nine cases red on 0.68.6; mutants for the name anchor, the 00- skip, the must-not and fence skips, the CR strip and the locale each turned one red. Residual: a `<depends-on>` example that opens a line before the card's own outside `<must-not>` and a fence is read as the card's.

- Round 2 (PR #354's review, high CONFIRMED by a refuter). The first draft opened its `<must-not>` zone on any line starting `<must-not`, and only `</must-not>` closed it, so a self-closing `<must-not/>` before `<depends-on>` hid the dependency and could hide a cycle. A zone opens only on `<must-not>`, `<must-not …>` or a bare `<must-not` line that neither closes on that line nor ends `/>`. `~~~` fences count as fences; an open tag with no `>` on its line no longer starts the element. The name test lets `_` stand beside the name, as lint-on-write does. Cases: a self-closing `<must-not/>` (cycle found), a `~~~` fence (red on 0.68.6), an `_italics_` name (a card). The CRLF fixture is made with awk, since BSD sed writes `\r` as `r`. The awk is copied into plan-overlap.sh; nothing compares the copies (recorded); a shared block under `templates/blocks/` with a `pc_shared_blocks` check is the question in this PR's report.

- 2026-12-10 (taskmaster 0.68.14, backlog P04c; L354-Q1, L354-Q4, R330-res). `is_card` and `first_depends` are gone: `cc_card_file` and `cc_card_depends` come from `scripts/card-read.sh`, the sourced copy of `templates/blocks/card-file.md`, byte-locked against plan-overlap.sh's. An indented `<card>` makes a card (read as notes before, so its dependents drew `depends-missing`). The verify-path copy here dropped a pytest node id (`tests/x.py::test_y`), so a verify on a sibling-created test file drew no `create-unordered`; the shared extractor reads it, and a legacy `**Verify:**` line as well, which this lint never read. Exit 4 when `card-read.sh` is missing.

- 2026-12-10 (taskmaster 0.68.16, backlog P20, WP10: criterion ids). Coverage was matched by meaning alone, so "which criterion has no card" needed an agent. A spec may number its criteria and a card cite them; the lint checks the ids exist. Only an unknown id FAILs: it is the one finding that is wrong whatever the author meant (a criterion renumbered or removed after the cards). `criterion-gap` is a WARN because an accepted gap is legitimate and recorded in `## Coverage`; the mixed set a NOTE, since a set converts card by card. The whole block runs only when some card cites an id, so the 11 card sets in the repository on 2026-12-10, none of which does, draw the same bytes and exit as on 0.68.14. A spec with no ids makes every cite unknown: a cite of nothing is a mistake, not a legacy form. Residual: a `C3` given to another sentence passes.

- Review round (PR #384, one round; taskmaster 0.68.16). The first draft toggled one fence flag on either mark, as the block's `cc_card_depends` does, so a `~~~` line inside a backtick fence (a Python traceback's underline) hid the spec's whole section and every cite read as unknown: exit 2 on a correct set. The spec read and `card_criterion_refs` remember the opening mark, take a fence only at up to three blanks and, for backticks, with no other backtick on the line. The section ends at a heading of its own level: under `### Success criteria` the next `###` section's `C1.` lines were read as criteria. `cc_card_depends` keeps its toggle (another plugin's copy of the block; reported).

## plugins/taskmaster/scripts/index-lint.sh

Added 2026-12-07 (taskmaster 0.68.0), work package WP8 of the gitignored 12-06 plugin review (`.cc-artifacts/plugin-review-2026-12-06/SYNTHESIS.md`, items TM I3 and M-b, M3, M5, M7, M9 and TR §7.1 rows 15–19). Four plugins read a
card set's `00-INDEX.md` and none checked what taskmaster wrote: the table's shape was prose
(`task-cards/SKILL.md` "Output layout"), and each reader had its own parser. Measured at 006e6da8:

- task-runner's `announce.sh:101`, `scope.sh:228` and `spawn-cap.sh:108` matched `| NN |` lines, two digits only,
  anywhere in the file, and took the last non-empty cell as the status. Card `100` and a `| 1 |` row were not cards;
  with card 100 the only open card, `scope.sh` read the run as finished and went silent.
- `card-status.sh` (the only writer), `coverage-close.sh` and `park-check.sh` located the columns by header, the
  first one table only, the other two every card table.
- candor `gate.sh:543` and `:624` read `Verify: range` and `Ultra:`/`Goal:` case-insensitively on any line, any
  indent; overseer `program.sh:832` read `^(Goal|Ultra): *true` in `head -40`, and `:685` (the brief) an exact
  `^Verify: range[[:space:]]*$`. A lowercase `goal: true` was a boost to candor and none to overseer.
- overseer `program.sh:819-826` found a milestone's index by the id as a word in its path or first five lines;
  task-cards' own `### Milestone B` ids are a different namespace, and no line carried overseer's id.
- `Cards:` was read by plan-overlap and track eligibility and required nowhere.

Decisions, each the smallest rule all readers could share:

- **Header = the lines above the first table.** Readers take markers only there (`awk '/^\|/ { exit }'`). No line
  count: the upgraded-statement blockquote that made overseer move from `head -12` to `head -40` sits in the header
  either way. A table above the card table would hide markers between the two, so the lint FAILs `first-table`.
- **Exact case, from the first character.** The review's I3 design said "exact case"; the alternative (case-insensitive
  everywhere) would have made a lowercase `goal: true` buy the code red-team in overseer too. The lint names every
  near miss (`marker`), so a producer slip is told on write rather than read differently at close.
- **One card table**, the one `card-status.sh` writes. task-runner's readers now share its parser (`--list`);
  the lint FAILs `card-table-twice`, which is where "first" and "every" readers used to differ.
- **Status words are task-runner's.** The lint carries a copy of `STATUSES` because it must run with task-runner
  absent; `index-grammar.test.sh` fails when the copy drifts. The grammar doc cites the list, never restates it.
  A word must be followed by nothing, a space, `(` or `:`, so `blocked-by 02` (F23's spelling) fails while
  `card-status.sh`'s own `blocked — by 02` passes.
- **`Milestone: <id>` and `Tracks: true` are new markers**, copied from the overseer brief like `Verify: range`
  (M9, M11). `Milestone:` replaced a word search; `Tracks:` let a hands-off program get `--tracks`, which needed a
  stop at "Stop here" that Goal mode never makes.
- **Line ends and separators as the readers take them.** The lint strips a trailing CR and skips any row of only
  dashes, colons and pipes, closing pipe or not: the first cut FAILed both as unread lines while every reader read
  them (the review of PR #341, confirmed by a refuter).
- **Milestones need `Files:` and `Cards:`**, both at their first character as plan-overlap reads them, every card on
  one `Cards:` line. An orphan is reported only when every milestone has its `Cards:` line, so one missing line
  draws one FAIL, not one per card.

Two picks were the user's, relayed on 2026-12-07 as "1a, 2a". What `skipped` counts as had four readings (announce and
scope: closed; coverage-close: not done; park-check: not read; task-execution: forbidden); (a) settled it: closed but
not delivered. Progress and the close count it finished, coverage-close keeps its criteria `missing:`, park-check lists
it, candor's clause 4 takes `cards_skipped` in `gate-pass.json` and holds the closing report to naming the card, and
task-execution allows it for a card deliberately not built. Which document owns the range procedure had three documents
pointing at each other; (a) gave it to task-runner (`task-execution/references/range-verification.md`), and overseer's
`range-verify.md` points there.

### 2026-12-07 — round 2 on #341 (0.68.0)

The user's pick "all a" (relayed 2026-12-07) for the coordinator's independent review of #341 at 1b31424e. Below the card table the lint named only an exact marker, so `ultra: true (…)`, `  Ultra: true` and `Ultra:true` there passed while no reader read them (candor then owed no red-team panel that 0.17.4's case-insensitive grep owed). It now folds case, indent, bullet and the space after the colon before comparing; a value that differs (`Verify: npm test`, `Ultra: false`) stays silent and is listed in Misses. A `Files:`/`Cards:` line under no milestone heading (`## Milestone: A`, which no reader takes as a milestone) is `milestone-none`. The CR comment said every reader strips the CR; two did not (card-status.sh, candor's `idx_skipped`), so it now names the readers that do. Cases: `index-lint.test.sh` 5 (4 failing at 1b31424e, one silent control).

### 2026-12-09 — one vocabulary, one table shape (0.68.9, backlog P04b)

Twelve rows of the 12-08 backlog ledger (`.cc-artifacts/plugin-review-2026-12-06/BACKLOG-2026-12-08.md`, gitignored): the
#341 review lows (WP8, round 2, round 3), #349's 7c and track-orchestration's status words. The goal: a row the lint passes
is a row every reader sees, and a status a reader counts as done is one the lint accepts. Picks were the coordinator's,
relayed from the user's 12-08 "do all recommended, until we are done":

- **A digit-first row outside the card and Coverage tables FAILs** (`stray-row`, L341-1). "Digit-first" is read as the
  grammar's card id, a first cell of digits only, so a Coverage criterion `1. …` or a `W1` wave row stays silent. A
  second card table's rows draw only `card-table-twice`, and a table above the card table only `first-table`. An
  indented row opening with a card number after the card table is one too: it ends the table for card-status.sh. Lines
  inside a ``` or ~~~ fence are skipped (the coordinator's review of #357: a fenced example FAILed every write), the
  way plan-overlap.sh's `first_depends` skips them; the other rules still read fenced lines, as the readers do.
- **No `\|` in a cell** (`pipe-escape`, L341-2). Every reader runs `awk -F'|'`, so a `\|` in a title moved card 03's
  Status column to the next cell (`B` in the harness). The lint names it in card rows, as picked, and in Coverage rows,
  where coverage-close reads `Covered by` by position the same way.
- **Malformed, duplicate and conflicting markers FAIL** (L341-3). A boost line that candor and overseer read
  (`^(Ultra|Goal): true`) whose tier is not a well-formed `(model=<m>[, effort=<e>])` (or `(boost=off)` on `Goal:`) is
  `marker-form`, since task-runner's boost-execution falls to a legacy tier on it. The first cut accepted only the fixed
  `(model=auto, effort=xhigh)` (`ultra/SKILL.md` § Fixed tier); PR #357's review found task-runner documents a hand-set
  `Ultra: true (model=haiku)` as a lever (`delegation-contracts/references/role-floors.md`), so any well-formed tier, and
  a bare marker, pass. The coordinator's review of #357 then found the tier and its tail checked as one pattern, so
  `(model=auto, effort=xhigh) - requires …` drew "tier is malformed", which was false: only the parenthesis right after
  `true` is a tier now, and text after it is a note. A key written twice is `marker-dup`
  (same value) or `marker-conflict` (two values; overseer takes the first `Milestone:`). `Ultra:` beside
  `Goal: true (boost=off)` is `marker-conflict`: goal-lean writes no `Ultra:` line, and every reader takes it as a
  boost. A bold or colon-less marker is folded before the key, colon-less only for `ultra/goal/tracks true` and
  `verify range`, since `Milestone A ships first` is ordinary prose.
- **`- goal: true north …` below the table is prose** (L341r2-2): an `Ultra:`/`Goal:` value below the table counts as an
  attempted marker only when `true` ends the line or meets `(` or `—` (the grammar's note separator, so `Goal: true —
  hands-off` is still named). A colon-less header line counts only when its value ends the line, so `Verify range of the
  table before merge.` is prose.
- **`milestone-none` said plan-overlap never reads a line it reads** (L341r2-1). plan-overlap's case pattern
  `'##'*[Mm]ilestone\ *` takes `## Plan by milestone (overview)` as a milestone, so a `Files:` line under it is read
  there. Under such a heading only `milestone-heading` fires, and its own test now uses the same `[Mm]ilestone ` match, so
  `## MILESTONE PLAN`, which plan-overlap ignores, no longer draws it.
- **An awk failure is a crash** (L349-7c). It mapped to exit 3, which `hooks/lint-on-write.sh` keeps silent as usage
  (the crash contract of #354). Exit 4 with a stderr line is "any other exit", which the hook blocks as "the index lint
  crashed (exit 4)". The harness proves it with an `awk` on `PATH` that exits 2.
- **An empty card table FAILs** (`card-rows`): coverage-close and park-check stop on it (exit 3), so the lint and the
  readers agree that it holds no cards.
- **A milestone `Status:` line** (L-TO): track-orchestration's `queued`/`running(worktree)`/`merged` had no place in
  the grammar and landed in card cells, where announce and scope count them open. The line sits under the milestone
  heading, holds a track state (`milestone-status`), at most once. Nothing outside a `Status:` line under a milestone is
  checked for one: no script reads it, so a stray one costs nothing. The states are track-orchestration's; the lint's copy
  (`MSTATES`) is compared with that SKILL's `Status:` bullets by `index-grammar.test.sh`, as `STATUSES` is with
  card-status.sh.
- **One card table** (L341-4): the grammar allows one, so the lint FAILs a second and the readers keep reading the first;
  `index-grammar.test.sh` now holds both halves.
- L341r2-3 (header names `milestone-none`), L341r3-7 (Misses listed a milestone's legitimate `Verify: npm test`) and
  L352-Q2 (the CR comment cited candor's `idx_skipped`, `idx_cards` since #352) are wording.

Measured after the coordinator's round: `index-lint.test.sh` 90 cases, 28 red on 0.68.8; `index-grammar.test.sh` 91 cases,
17 red on 0.68.8. Both
green under mawk 1.3.4, busybox awk and, in `scripts/bash32-harnesses.sh`'s bash 3.2 image, gawk.

### 2026-12-10 — a bare | and the shared milestone heading (0.68.14, backlog P04c, L357-F1 and L357-F2)

`pipe-escape` named only `\|`. A bare `|` in a cell, in backticks too, splits the row just the same: in a card title it drew a misleading `status` FAIL (the shifted cell), in a Coverage criterion nothing. `cell-count` FAILs a card or Coverage row with more cells than its header, before the id and status checks, so one slip draws one line; a row holding `\|` still draws `pipe-escape` alone. A row short of a cell elsewhere comes out even and passes (Misses). Trailing blanks and a missing closing `|` change no count.

The count splits the row itself. The first cut read `NF` in a function, then as its argument, and mawk 1.3.4 (20260129, the workstation's awk) gave a stale `NF` both ways: with it in the body the header row read as having no fields, so every index drew `no-card-table`; as an argument a Coverage row's count came out wrong. Two minimal programs did not reproduce it, so the trigger is not known.

The milestone heading is `milestone_id()`, from `templates/blocks/milestone-heading.md`, shared with plan-overlap.sh and park-check.sh; no verdict changed.

### 2026-12-10 — the ## Pipeline section (0.68.16, backlog P20, WP18)

One line per phase in the index, so a phase that was skipped is visible without the transcript (review 2026-12-06, TM I4). NOTE only: the section is a record, no reader depends on it, and a FAIL would stop a run for a log line. The NOTEs leave awk on stdout behind the FAILs and are split off with sed, not printed to `/dev/stderr` in awk: an awk without its own `/dev/stderr` opens the path, which fails on a socket, and the crash would read as exit 4. `lint-on-write.sh` drops NOTE lines, so on write nothing shows them (the grammar's table says so). The phase list is closed at the five the pipeline always has an answer for; a line for another phase is named rather than taken, so the form stays one a script could read. A card table inside the section still FAILs as `card-table-twice`.

## plugins/taskmaster/scripts/__tests__/index-grammar.test.sh

Added 2026-12-07 (taskmaster 0.68.0), the "checked on both sides" half of TM I3. One fixture index — card `100`, a
`| 1 |` row, a `skipped` row, a lowercase `goal: true`, a milestone with no `Cards:` line, `Milestone: m1` past
line 5 — goes to `index-lint.sh` and to every script that reads an index: task-runner's `card-status.sh --list`,
`announce.sh`, `scope.sh`, `spawn-cap.sh`, `coverage-close.sh`, `park-check.sh` and `plan-overlap.sh`, candor's
`gate.sh` clause 4 and overseer's `program.sh dispatch check`. Two variants (the exact marker with B's `Cards:` line;
the markers moved under the table) check candor and overseer agree on boost and range. It lives under
`plugins/taskmaster/scripts/__tests__/` because CI runs every `plugins/*/scripts/__tests__/*.test.sh`
(`.github/workflows/validate.yml`), so no CI change was needed; it reads the sibling plugins from the repository and
names each missing one as a FAIL, which is why it is a repo harness and not an installer's test.

Run against the readers at 006e6da8 it fails on announce (2 cards), scope (silent), spawn-cap (2 cards, notice at 6),
candor (the lowercase goal read as a boost, the markers under the table read) and overseer (index not found past line
5). coverage-close, park-check and plan-overlap already read any width; their cases guard the switch to the shared
parser. The `skipped` row is asserted with the user's (a): closed for announce and scope, `missing:` for coverage-close,
listed by park-check, owed in the report by candor, and counted closed by `cards_skipped`. The doc lines at its end (`blocked`, range-verify's writers, "per run", the spec header's copied markers,
`Tracks:` in the handoff, grill's brief rule, the brief's `Milestone:` line) are greps: a mention, not proof a model
follows it.

## plugins/taskmaster/scripts/card-shape-lint.sh

### Header

The file keeps the reason-code list, the CLI and the exit codes, which `--help` prints.

```text
card-shape-lint.sh — author-time STRUCTURAL lint for a role-tagged task card.

WHY. A card's sections used to be bold labels that named CONTENT (Why, Context,
Out of scope). The role-tagged shape (task-cards `references/card-shape.md`)
names the author's DECISION about each sentence — <goal>, <facts>, <must>,
<must-not>, <proof> — and hangs the decision's evidence on attributes: a
forbidden file carries the reason it is forbidden, an interface names its
consumer, a file to edit names the line. Those attributes are what a bold label
could never demand, and a rule nothing demands is a rule that is skipped when the
author is in a hurry. Measured 2026-09-23 (8 fresh-model runs, 4 per shape): the
READING side showed zero delta between the two shapes — the gain is entirely at
authoring time, and this lint is what turns the authoring rules from `recorded`
into `gate`.
```

```text
WHAT IT DOES NOT CATCH (stated, not hidden): whether a <criterion> describes
behaviour rather than the diff, whether a reason="…" is true, whether the
<change> is the right change. Those stay agent-graded in task-cards. It also does
not grade the <verify> text — that is verify-teeth-lint.sh — nor the <skill>
names against the touched files — that is skills-stamp-lint.sh. A UI card's
<walk> line is optional: present or absent, no finding (its surface shape is checked since 2026-11-06, see walk-surface).

LEGACY SHAPE. A card with no <card> wrapper but a **Verify:** line is the bold-label
shape task-cards emitted before taskmaster 0.45.0. It passes with a NOTE on stderr
and exit 0: in-flight card sets keep executing. task-cards emits only the tagged
shape; the acceptance here is for cards already written, not a second template.
```

### walk-surface (2026-11-06)

```text
The chess-knight baseline (taskmaster 0.53.0, headless, 2026-11-06) emitted
<walk surface="assets/preview/side.png" widths="768"> and every card lint passed.
task-runner walks only browser routes, and only when a UI group closes
(plugins/task-runner/skills/task-execution/SKILL.md:102-107), so that line is never
run; the card's own "Read the PNGs" step was the real look check. The check fails a
surface ending in a listed image/3D/video/audio extension, compared lower-case on the
part before ?/#.
Absolute http(s) URLs are exempt, and .svg/.avif are not listed, because a web route
can legitimately serve them (/opengraph-image.svg). A route serving a listed extension
(Next.js /icon.png, /opengraph-image.png) is blocked too, a known false positive: walk
the page that shows it instead. Read views images only, so a video,
audio or 3D look check depends on the worker rendering a PNG first; nothing checks it.
A route <walk> on a card whose diff touches no UI file is walked only when its
milestone's diff touches UI (task-runner references/ui-walk.md).
```

- 2026-12-06 review (TM N12; taskmaster 0.66.1). Every tag check anchored at column 0, so an indented `<file>`, `<interface>`, `<reuse>`, `<invariant>`, `<skill>`, `<walk>` or must-not child skipped its check; and a one-line `<proof><criterion>…</criterion>…</proof>` read as no criterion because the range reader never saw the close on the opening line. Tags may now be indented and `block` reads a one-line element. Residual: `<verify>` must still open and close on one line (verify-multiline), and the card-set and paths lints still anchor at column 0.

- 2026-12-08 (taskmaster 0.68.4): `block proof | grep -q '<criterion>'` under pipefail blocked a clean card at random; the proof is captured and tested with `case`. The vocabulary test reads a process substitution and the `<agent>` line is a first-line expansion. Story: § taskmaster 0.68.4: the pipefail race in the lints.

- 2026-12-08 (taskmaster 0.68.5; review A2 on PR #347): the vocabulary test was `grep -qx`, a regex, so `<agent>b.ck.nd</agent>` matched `backend` and `<agent>.*</agent>` matched every entry; both passed. It is `grep -qxF`. Two `card-shape-lint.test.sh` cases, red on 0.68.4's lint.

- 2026-12-08 (taskmaster 0.68.7). `LC_ALL=C`: in a UTF-8 locale GNU grep dropped a tag line holding a Latin-1 byte, so its `<interface>`, `<reuse>`, `<invariant>`, `<skill>`, `<walk>` or `<agent>` check was skipped and the card passed (case red on 0.68.6). The header now names walk-surface's known false FAIL, a route serving a listed media file (Next.js `/icon.png`, `/opengraph-image.png`), which only this section said (H01).

- 2026-12-10 (taskmaster 0.68.16, backlog P20: WP10, L378-Q1). `no-criterion` matched the literal `<criterion>`, so `<criterion ref="C3">text</criterion>` would have read as none; it now takes attributes, and a self-closing cite does not count, since a worker with no spec open cannot check it. `criterion-ref` reads only a `<criterion>` that opens its line. An indented `<card>` drew `no-shape` while card-read.sh counted it a card; it is now linted as one. Beside a `**Verify:**` label it keeps its old reading, the legacy NOTE, so no card that passed can start to fail.

- Review round (PR #384; taskmaster 0.68.16). Two old verdicts had changed: the column-0 test took a tab after `<card`, and `criterion-ref` read a quoted `<criterion ref=…>` on the second line of a criterion's text or in a fence. The first test is the old one again; the second reads the ids through `card_criterion_refs`, sourced for that check alone. `<criterion ref="C3"></criterion>` counts as a bare cite.

## plugins/taskmaster/scripts/goal-ledger-check.sh

### Header

The file keeps the two modes and the exit codes, which `--help` prints.

```text
goal-ledger-check.sh — mechanical gate for goal mode's audit precondition.

The ultra skill (Goal audit trail) makes the goal ledger's writability an
ACTIVATION PRECONDITION: no auto-take may proceed unaudited. This script is
the bash form of that rule at the two moments that matter:
```

```text
LIMITATION: proves the file exists, has entries, and is writable — cannot prove
every auto-take was actually logged. It converts "forgot the ledger entirely"
from silent to blocking; entry completeness stays a prose obligation.
```

### State hygiene: the directory ignores itself

```text
STATE HYGIENE. This dir is scratch and belongs in no commit. Three shipped
artifacts called it "gitignored", which is true only of THIS marketplace's own
.gitignore — in a consumer repo it showed up untracked, the same thing
rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/scope.sh recorded and fixed. A directory can ignore
itself, so drop a `.gitignore` holding `*` the first time we create it.
`|| :` is load-bearing HERE and nowhere else this idiom appears: every sibling copy
lives in a hook that is fail-open by construction, this script runs under
`set -euo pipefail`, so on a read-only state dir the bare `||` list returns non-zero
and takes the whole precondition check down before it can report anything useful.
```

### The writability probe

```text
writability probe: append + remove one line; a failed append here is the
exact failure mode the precondition exists to catch.
```

- 2026-12-06 review (TM N16, N18; taskmaster 0.66.1). The default ledger dir was `.cc-artifacts/taskmaster` relative to the cwd, so a session started in a subdirectory created a second ledger under it and the check there reported no-ledger for the real one. The dir now hangs off the git top level (else CLAUDE_PROJECT_DIR when the cwd is outside any repo, else the cwd); `GOAL_LEDGER_DIR` still wins. `not-writable` and `init-failed` (the precondition's whole purpose) gained cases in `goal-ledger-check.test.sh`; they passed before the fix, so those cases are coverage, not a regression proof. Residual: the root is found by `git rev-parse --show-cdup`, not the shared cc_state_root block (a byte-pasted block is not copied into this script).

- 2026-12-06 post-merge review of #330 (taskmaster 0.66.3). With the project a subdirectory of the repo, the ledger sat at the git top level while `ultra/SKILL.md` told the model to append to the cwd-relative path, so the entries landed in a second file and the check halted the run with `no-entries`. `--init` now prints `ledger: <absolute path>` and the skill says to append there; the check also reads the cwd-relative ledger when the project-root one holds no entry (a stderr note says so). Residual: two files can both hold entries; the project-root one wins. A different cwd from the one that appended sees only the root ledger. The cwd one counts only when newer than the root one (mtime), so a ledger left by an earlier run with the same slug does not pass a fresh `--init`.

- 2026-12-07 round-2 review of #335 (taskmaster 0.67.0). With no project-root ledger at all (`--init` never ran there), an old cwd-relative ledger with an entry still passed, although the 0.66.3 changelog said a stale one never counts. The cwd ledger now counts only when the project-root one exists, holds no entry and is older; with no project-root ledger the check reports `no-ledger` for the root path (a root ledger with no entry and an older cwd one still gives `no-entries`, and a legacy `.claude/taskmaster` ledger is still read). Case: `goal-ledger-check.test.sh` "no project-root ledger, a cwd-relative one with an entry" (exit 0 before, 2 after).

- 2026-12-10 (taskmaster 0.68.14, backlog P04c; R330-res, L354-Q6). The root is `cc_state_root` (`templates/blocks/state-root.md`), where the script had its own `git rev-parse --show-cdup` walk, so the ledger path is absolute. That fixes one wrong answer: at the project root the path was the relative `.cc-artifacts/taskmaster`, and `cd` searches `CDPATH` for a relative path, so with a `CDPATH` holding such a directory `--init` printed another project's ledger (case red on 0.68.13). The block gets the physical cwd inside a repository: its `cd "$1/../.."` folds `..` through a symlinked package and left the repo, so the first cut wrote the ledger above it (PR #378's review, both reviewers; the old relative path was resolved by the kernel). Outside a repository it gets `$PWD`, since its CLAUDE_PROJECT_DIR test compares path text. `--help` prints the header alone, since the pasted block brings comment lines of its own. The second `[ -f "$ledger" ]` in the cwd-relative test was always true where it stood and is gone.

- 2026-12-10 (taskmaster 0.68.18, backlog P15; L348-5). "Newer than the project-root ledger" was `-nt`, which bash before 5 reads to the whole second: an entry appended at the cwd-relative path in the second `--init` wrote the root ledger read as stale, and the check exited 2, `no-entries`. It now uses the `newer` helper of task-runner's `scope.sh`. A tie (whole-second times, or bash before 5 with busybox's find) stays stale: a halt the user sees, never an unaudited auto-take.

## plugins/taskmaster/scripts/phase-sentinel.sh

### Header

The pasted state-root block below the header is unchanged here; its text belongs to `templates/blocks/state-root.md`.

```text
phase-sentinel.sh — the one SCRIPT writer of the arc phase sentinel,
`<project root>/.claude/cc-phase.json`.

WHY THIS EXISTS. The sentinel had four PROSE writers (taskmaster:task,
task-runner:run, code-architecture:coding-task, git-workflow:finish), no script
writer, and seven readers — AR 11 of the 2026-09-22 specialist panel, open since the
endgame review's residual 3. Four hand-written JSON literals in four command bodies
is four chances to mistype a key or a phase name, and the reader
(`templates/blocks/phase-guard.md`) fails SILENTLY on both: an unknown phase scores 0
in its ordering table and every guard proceeds, which looks exactly like no sentinel
at all. Nothing anywhere told you it had happened.

So the vocabulary is checked HERE, once, at write time — the one moment a typo is
still cheap. `write` refuses an unknown phase with exit 3 instead of leaving a file
that reads as absence.

ANCHORED AT THE PROJECT ROOT, not $PWD (2026-09-25). The model's shell follows its
`cd`, and so does every hook payload's cwd (finding 2 of
rationale/2026-09-25-session-plugin-usage-review.md). Written under $PWD, a command run
from app/Models put the sentinel where no reader at the root looked; read from the
payload cwd, a sentinel at the root was invisible to a hook fired from app/Models —
both read as "no sentinel", which silently means every voice is eligible.
Writer and readers now resolve the same root through the shared state-root block
(pasted below, byte-identical to templates/blocks/state-root.md — pc_shared_blocks).

USAGE
  phase-sentinel.sh write <phase> --owner <plugin:command> [--session <id>] [--cwd <dir>]
  phase-sentinel.sh clear [--cwd <dir>]

  <phase>     one of: understand shape decide plan build verify review ship
  --owner     the command declaring the phase, e.g. task-runner:run (required on write)
  --session   this session's id. OPTIONAL and you should pass it: the reader compares
              it before standing down, so without it a sentinel written by one session
              silences reminder hooks in every other session sharing the .claude/ dir.
              Omitting it draws a warning on stderr rather than a failure, because a
              caller that genuinely cannot resolve its session id is better off with a
              session-blind sentinel than with none.
  --cwd       any directory of the project (default: $PWD); must already exist. The
              sentinel lands at its root: the git toplevel, else CLAUDE_PROJECT_DIR
              when the directory is under it, else the directory itself.

Exit: 0 wrote/cleared (clearing an absent sentinel is success), 3 usage.

WHAT IT DOES NOT DO, stated because the finding it closes is about a gap between a
mechanism and what people believe it covers:
  - It does not CLEAR anything on its own. Each entry command still owns removing the
    sentinel it wrote, on every path including abandonment; the reader's 120-minute
    mtime TTL is the only backstop and it is a backstop, not a lifecycle.
  - It does not check that the CALLER owns the phase it is writing, or that the phase
    it is clearing is its own. One writer stamping over another's is invisible here.
  - It is not a gate. No check makes any command call this instead of writing the JSON
    by hand; the four command bodies naming it is the whole of the enforcement.
    **Standing: recorded.**
  - The reader-side half — whether a hook that reads the sentinel actually honours the
    verdict on every branch — is agent-graded, as `pc_phase_guard`'s header says.
```

### The phase list and cc_phase_ix

```text
The arc, in order. Must stay identical to cc_phase_ix in templates/blocks/phase-guard.md
— that function is the reader, this list is the writer, and a phase in one and not the
other is a sentinel that silently means nothing.
```

### An unknown phase is refused

```text
A refusal, not a silent write. An unknown phase scores 0 in the reader's ordering
table and disables turn-taking without saying so — the failure this check exists for.
```

### printf, not jq

```text
Written with printf and %s substitution rather than jq: this runs from a command body
on a machine that may not have jq, and the four values are short flat strings. Quotes
and backslashes in them would break the JSON, so they are stripped — a phase is from a
closed list, and an owner or session id carrying a quote is a caller bug, not a value
worth preserving into a file the reader must be able to parse.
```

### 2026-11-12: one sentinel per session (taskmaster 0.56.0)

Track 7 (Safety) item S5 audited how Stop and UserPromptSubmit hooks leak state between
two concurrent sessions in one repo. The phase sentinel was one repo-wide file carrying a
`session_id`. Three leaks, all advisory (a reminder line printed or withheld):

- a sentinel written without `--session` silenced every session's reminder hooks;
- session B's `write` replaced A's file and B's `clear` removed it (`clear` had no owner
  check), so A's reminders resumed mid-phase;
- `cc_phase_now` was set from the file BEFORE the session check, so B's phase entered A's
  rank key. Two of A's hooks firing around B's write claimed different namespaces and both
  spoke.

The owner decided to make the sentinel per session. Layout:
`<state root>/.claude/cc-phase/<key>.json`, `<key>` = the session id with every byte outside
`A-Za-z0-9_-` dropped (`templates/blocks/phase-file.md`, `cc_phase_file`; the mod kit's
`phaseFile` mirrors it). The path is the ownership: readers no longer compare a
`session_id` field, and a write can only ever replace its own session's file. One file per
session rather than one map file: a map needs a read-modify-write that two sessions race;
a per-session file is a single atomic rename.

`--session` is now REQUIRED on `write` and `clear` (exit 3). The old header argued a
session-blind sentinel beat none; per session there is nowhere to put one that does not
reintroduce the first leak. Callers pass `${CLAUDE_SESSION_ID}`. Probe 2026-11-12, CLI
2.1.322: a plugin command body `SID=${CLAUDE_SESSION_ID}` run with `claude -p` replied with
the session id the JSON output reported, so the host substitutes it in plugin command
bodies. Before this the bodies said `"<this session id>"` and nothing told the model its id.

Migration decision (the brief left it open): the legacy `.claude/cc-phase.json` is IGNORED
by every reader, not read as an owner-less fallback. A fallback would keep the first leak
alive for as long as any old writer exists, and every reader (bash block, mod kit, capsule,
announce, shape-guard) would carry the old branch forever. Cost: a run that declared its
phase before the upgrade loses its stand-down until its next write or the 120-minute TTL.
The writer removes a legacy file on any `write` or `clear` when it names no session, names
the caller, or is past the TTL; one owned by another live (old-version) session is left to
it, since that session's old readers still need it.

The 120-minute TTL is kept. The reader block deletes every expired file in
`.claude/cc-phase/`, any session's, as the old reader deleted the one expired file. Dead
sessions' files would otherwise accumulate. The writer drops a `.gitignore` (`*`) in the
directory, as task-runner's state dir does.

Red on 0.55.0, green on 0.56.0: `scripts/__tests__/phase-sentinel.test.sh` sections 4, 10
and 11 (22 of 45 fail on the old script and reader), `shape-guard.test.sh` (B's clear
leaves A's guard up; an owner-less file guards no session), and
`scripts/smoke/hook-guard-tests.sh` "two sessions: B's phase stays out of A's claim key".

### 2026-12-08 (backlog P03, H07): the one writer, in fact

The header called this "the one script writer" while task-runner's `register-run.sh`, git-workflow's `/git-workflow:finish` and code-architecture's `/code-architecture:work` each wrote the JSON by hand when this script missed, and task-runner's `/task-runner:run` deleted the file by hand at the run's close. Those four now run this script through their own `scripts/phase.sh` (`templates/blocks/phase-writer.md` finds it), and do nothing when there is no taskmaster; the header says "the one writer". Its Misses line names what still is not gated: a command or skill spelling the sentinel's JSON fails task-runner's `scripts/__tests__/phase.test.sh`, a script writing or deleting the file does not. The script itself is unchanged: `write` still leaves a legacy `.claude/cc-phase/<key>.json` alone, `clear` removes both.

Round 2 (2026-12-09): the header now reads "the one writer … where taskmaster is installed", and names `templates/blocks/phase-writer.md`'s fallback, which writes the same file for hosts without it. A command, agent or skill body spelling the JSON or deleting the file fails `validate.sh` (`pc_phase_handwrite`), no longer a grep in task-runner's harness. The harness pins `--cwd=<dir>`.

2026-12-30: the block and its fallback went, so the header says "the one writer" with no condition (`rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md).

## plugins/taskmaster/scripts/preview-check.sh

### Why it exists (2026-11-13, taskmaster 0.59.0)

Milestone M3 of `taskmaster-docs/specs/2026-11-12-preview-feedback.md` (gitignored), "render checks". Both
preview servers' headers said that nothing proves a browser rendered a page: the model wrote a pass and
showed it, and nothing looked at the result first. This script loads the page in a real headless browser at
three widths, collects what the page's own check found, and prints it to the model before the user sees the
pass. `scripts/find-browser.sh`, the browser lookup this script and `preview-feedback.sh` both source, points
here too.

### How it runs

- **The DevTools pipe, not `--window-size`.** The design was one `--window-size=W,H --screenshot` launch
  per width, as `preview-feedback.sh shot` does. Measured on Chrome 157 (`--headless=new`) and Playwright's
  Chromium 1248: `--window-size=375,900` gives `innerWidth` 500. The new headless mode will not make a window
  narrower than 500 px; `--screen-info` does not change that, and plain `--headless` measured the same.
  So the script starts the browser with `--remote-debugging-pipe` and speaks the
  DevTools protocol from stdlib Python (NUL-terminated JSON on fds 3 and 4).
  `Emulation.setDeviceMetricsOverride` gives exact widths (375 measured as 375); `Page.captureScreenshot`
  with `captureBeyondViewport` gives a full-page PNG while `100vh` stays the 800 px viewport (measured with a
  `100vh` hero); `Runtime.evaluate` awaits the page's check promise, so no virtual-time budget has to guess
  when the check is done. One browser serves every width.
- **Reused from `shot`.** The browser lookup, moved to `find-browser.sh` so the two lists cannot drift; the
  sandbox rule (on, unless root or `PREVIEW_BROWSER_NO_SANDBOX=1`); `timeout` around the browser (90 s, a
  backstop behind the script's own deadline and its limit per width: 60 s and 20 s as first built; each plus
  1 s per state in 0.62.0 as first written, a state being one look a check is run under; and since the review
  fix of 2026-11-15 a width's limit is 20 s again and the run's is 60 s plus the time its states used, 76 s at
  most; see "E2 again under each style and each type option" and "States that do not fit are named" below); a
  throwaway `--user-data-dir`, removed
  on exit. The browser runs in its own session, so a stuck one is killed as a group. The output escaping is
  `preview-feedback.sh`'s `show()`, copied with its blank-character set, because findings carry page text.
- **No network.** `--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1` plus
  `--disable-background-networking`, `--disable-sync`, `--no-pings`, `--disable-extensions`. Measured: an
  image at `http://127.0.0.2:<port>/` and one at `http://localhost:<port>/` were both reported as failed
  loads, and the server on 127.0.0.2 logged no request from the browser, so an IP literal does not slip past
  the rule.
- **The page checks, the server keeps the result (as first built; replaced before release, see "The check left the page" below).** The shell's loader `document.write`s
  `<script src="/_check.js">` only with `?_check=1`. A parser-inserted script runs before the shell's own
  scripts, so the check's `console.error` wrapper and `error` listener see their errors; an inserted
  `<script>` element would run after them. The page posts per width to `POST /_check`; serve.py clamps and
  stores the record, and the script reads it back from disk, matched by a run token in the URL. So one
  sanitiser stands between page text and the output. Records live in `.checks/<page>-<sha1 prefix>/` as
  `<width>.json`, the PNGs beside them; the script empties that folder before each run.
- **One line per finding.** The same check, selector, text and detail at several widths print once, with
  `widths`. The badge counts the same way, so the two numbers agree (E6 aside: the script computes it, the
  page never posts it).
- **`?static=1`** keeps the reload client, the feedback controls, the badge and, new here, the version
  picker out of the checked page. The picker names the file, so two passes with the same content never
  screenshot alike.

### What each check measures, its thresholds, and what it misses

**E1 load.** Blank: the body box is under 1 px in either direction, or it holds no text and no
img/svg/canvas/video/picture/iframe/object/embed. Console: every `console.error` call, uncaught `error`
event and unhandled rejection after the loader ran. Every check caps one text at 10 findings per width, so
one defect class cannot crowd the 8 KiB post. Failed loads: an `error` event on an element (captured at the
window, so img, script, link and source), resource-timing entries with `responseStatus` 400 or more, and same-origin entries with no status, no bytes and not fetch, XHR or beacon (no response at all);
the check's own routes are left out. Misses: an error before the loader runs; a cross-origin CSS background
or font that fails (no `error` event, and timing hides its status); a page that loads fine and shows the
wrong thing.

**E2 layout.**
- Sideways scroll: `scrollWidth` over `clientWidth` by more than 1 px (subpixel layout) for the document and
  for each shell `.vd-frame > .vd-content`. That box is `overflow: auto` for its 560 px height cap, and CSS
  turns the other axis to `auto` with it, so sideways scroll there is never intended. Any other scroll box is
  taken to scroll on purpose (a table wrapper). The finding names the outermost element whose box passes the
  edge, skipping elements inside a nested scroll or clip box, else the first element whose own text runs
  past it (an unbroken string). The first version named the deepest element; on the real run that was a
  header cell of a table that a long reference had widened, and outermost names the table.
- Wider than the viewport: the outermost box wider than the viewport by more than 1 px, not inside a
  sideways scroll box and not the sideways-scroll culprit, which leaves the case where an ancestor cuts it
  off instead of scrolling.
- Clipped text: `overflow` `hidden` or `clip` on an axis, a client box of 2 px or more both ways (a 1 px
  visually hidden label is not a clip), scroll size over client size by more than 1 px across or 2 px down
  (some fonts overhang a tight line height), and a rendered text fragment outside the padding box by the same
  margins. Text inside a nested scroll or clip box is cut to that box first. An ellipsis or line clamp passes
  when a `title` on the element or an ancestor, or its own `aria-label`, holds the full text.
- Overlap: each child against its next two siblings, both rendered and in flow (`position` static, relative
  or sticky, no float, block-level display); their rendered text fragments, cut to their clip boxes so text
  scrolled out of a variant box does not count, intersect by more than 2 px both ways. Absolute and fixed
  boxes are skipped as usually intended (badges), inline runs because their bounding boxes share lines.
- Targets: `a[href]`, button, input, select, textarea, summary and focusable elements with an interactive
  role, rendered, not disabled or inert. Flagged under 23.5 px either way (24 less half a pixel of rounding)
  only when WCAG 2.5.8's spacing test fails too: a 24 px circle on its centre meets another target, or another
  small target's centre is under 24 px away. A target inline in a parent that holds more text, and a native
  checkbox or radio with the default appearance, are excepted. axe's `target-size` rule is switched off, so a
  small target is one finding, not one under E2 and one under E3. The shell's callout badges (1.5em) drew no
  finding on the real run.
- Misses: overlap from absolute or fixed boxes, floats and inline runs; another scroll box scrolling
  sideways by accident; clipping inside the margins; a carousel's off-box slides read as clipped; a hit area
  enlarged by a pseudo-element.

**E3 accessibility.** `axe.run(document)` with tags wcag2a, wcag2aa, wcag21a, wcag21aa and wcag22aa,
`target-size` off, violations only; impact serious or critical, one finding per rule: the rule id as the
text, the first node's target as the selector, the impact, help text and node count as the detail. Serious
and critical keep the list to what blocks someone (contrast, names, labels). Misses: moderate and minor
impacts; best-practice rules (landmarks, heading order); what axe marks incomplete (contrast over images and
gradients); states hidden by default, since the shell shows `populated` and axe skips `display: none`.
Vendored: axe-core 4.14.0 from npm, `axe.min.js` (sha256 `20c09fe1…e878`, pinned by the harness), MPL-2.0,
which is file-level copyleft: the file ships unmodified beside its licence and third-party notices. 652 KB,
read from disk on each request and served to loopback only.

**E4 stand-in content.** Text nodes of the whole body, hidden data-state blocks included (script, style,
template and textarea excluded), against: `lorem ipsum`, `dolor sit amet`, `consectetur adipiscing`;
`placeholder`; `TODO`, `TBD` or `FIXME` in capitals (so a "todo list" passes); "your" or "some" plus one of
13 nouns plus "(goes) here", or "text/content/copy/title goes here"; a whole text node that is one of 21
generic words (item, row, card…) plus a number, N or X. One finding per pattern with the count of further
hits. Identical rows: three or more siblings that are `tr`, `li` or `article`, or hold two or more elements,
with the same collapsed text of two or more characters, outside `data-state="loading"` (a loading block
repeats by design); cells are not rows, so three "Paid" chips in a column pass. Empty: a table with no `td`
holding text or a control, or a list with no `li` doing so, rendered or inside a data-state block, outside
`data-state="empty"`. Misses: realistic-looking wrong data; stand-ins in attributes (`alt`, `aria-label`); a
pattern word used on purpose; an unfilled SLOT (a comment renders nothing, outside `<title>`).

**E5 variants (advisory).** Each pair of `.vd-frame > .vd-content`. Identical: the same collapsed
`textContent`, the same element sequence (tag, sorted classes, every attribute but `id`, `class`, `for`,
`headers` and the id-reference ARIA attributes) and the same palette. Several axes: the shared fraction
(Jaccard) of distinct words, of parent>child tag-and-class pairs, and of colour and font values (`color`,
a visible `background-color`, `background-image`, the border colour where a border is drawn, family, size
and weight) are all under 0.5. The shell's own rules set what may differ: a theme-axis pass has identical
content and different token presets (palette differs, so not identical); a motion pass has identical
structure and different `vd-m-*` classes (classes are in the sequence). 0.5, "less than half in common on all
three", is a judgment, not a measurement. On the real run's layout pass (table against cards, the same three
invoices) the shares were words 0.70 and 0.76, tag pairs 0.27, palette 0.96 and 0.97 across the two passes:
one axis, nothing reported, two of three far above the line. Misses: two axes changed with the third close;
whether the variants differ on the axis the header names; anything outside the content box.

**E6 change (advisory).** Only for `current.html` or a ledger pass. The previous pass is the newest entry in
`/_versions.json` that is not the page, not newer than it (1 s slack), and differs from it in bytes, which
skips the pass's own dated copy of `current.html`. The script screenshots that pass at the widest width and
compares the two PNGs in an `about:blank` canvas in the same browser: a pixel changed when alpha differs or a
channel moves by more than 24 of 255 (room for antialiasing; identical renders measured 0 changed). It
reports the share, the count and the bounding box; pages of different heights are compared on the union,
the difference counted as changed. It prints with `"advisory": true` and never counts, since a new pass is
meant to change. Misses: whether the change is the one asked for; a height change shifts everything below
it, so the box covers it (the real run: 7 px taller, box x 0-1279, y 41-818); the previous pass may belong to
another decision; one width only.

**E7 limits (a layout or creative pass).** Runs only when `<body data-vd-pass-kind>` is `layout` or
`creative`; `passKind()` in check.js reads that mark, and later checks call it. No mark, or any other value,
draws nothing: the shell builds no switcher row there either. Every limit is read from the page as loaded,
never from the `#vd-presets` rules: the shell is the one reader of those rules, and what it built is what a
person is shown and what a pick posts. Frames: more than 6 `.vd-frame` elements. Switchers: more than 3
elements carrying `data-vd-switcher`; the shell builds palette, style and type only, so a fourth is markup
written by hand and appears in no preset rule. (As first written E7 counted such elements anywhere in the
document. Since the review fix of 2026-11-15 it reads only those inside the header's look row,
`#vd-header > .vd-look`, and the option limits and names below are read from those switchers alone; see
"States that do not fit are named" below.) Options: more than 4 `[data-vd-option]` in one switcher. A name
repeated in one switcher: one finding per name. A name serve.py's `LOOK_NAME` refuses (not 1 to 24 ASCII
letters, digits, spaces, hyphens or underscores): one finding per switcher, listing the names. That rule is
now written three times (serve.py, the shell, check.js). A kind with one option has no switcher, yet the
shell applies it and a pick posts its name from `<html>`; so for palette, style and type with no switcher,
the `data-vd-<kind>` attribute on `<html>` is read as that kind's one name. These are findings (exit 1), not
advisories: they are the gate behind the count rule. Misses: a preset rule the shell does not list (a
selector list, `:root[…]`, a name holding `"` or `\`), which is an option its author wrote and nobody is
shown; a kind with one option beside three shown switchers (four kinds, three switchers); the floor of 2
frames, the default of 3 and the sixth frame being legal only as one kept plus five new, which need the
passes before this one; a pass-kind mark with a typo, read as another kind; a page whose script stopped
before the shell built its switchers (E1 reports the error).

**E8 palette contrast, and E2 again under each style and type option.** Both were added on 2026-11-15 and
are described under their own headings below, each with what it misses.

### Red, then green

The harness was written first and run against nothing: 48 of 58 failed (`bash: …/preview-check.sh: No such
file or directory`). With the runner, routes and loader in place but `check.js` running no checks, 14
failed. Each of the 11 per-check fixtures was missed, for example `FAIL E2 overflow at 375 only: want exit 1
and [E2|page scrolls sideways|375], got 0 and []` and `FAIL E3 low contrast (axe): want exit 1 and
[E3|color-contrast|375,768,1280], got 0 and []`; the escape case had no detail to decode; and two showed a
bug: E6 ran for a page under `f/`, which is no ledger pass (`FAIL no E6 outside the ledger`), and printed its
box as x0-y0, x1-y1. With the checks wired, one failure was left: `FAIL E4 three identical rows: … got …
E5|variants differ on several axes`. The fixture's variants did differ in data, markup and colours (one
customer against three), so the fixture was wrong, not E5; its B now repeats the same card. Then 58 of 58
in 11 s.

### The real run (2026-11-13)

A two-variant shell page (invoice table against invoice cards, built like the admin-table starter) with an
image that 404s, an unbroken 39-character payment reference, lorem ipsum in one card and grey on grey text
(`#a1a1aa` on `#d4d4d8`). The script started the server itself and printed 7 findings in 0.77 s wall time:
E1 the 404 at all widths; E2 variant A scrolling sideways at 375 and 768 (the reference widened the table to
515 px), variant B at 375 (the reference itself named), and at 1280 the reference spilling over the next card
as overlapping text; E3 `color-contrast`, 2 elements; E4 lorem ipsum. The 375 PNG shows the header controls
wrapped, the table cut at the frame's edge with the broken image's alt text, the grey bar, and the reference
running out of its card. Fixed as pass 2 (initials instead of the image, `overflow-wrap: anywhere`, real
text, `#3f3f46` on `#f4f4f5`) and copied to `current.html`: 0 findings, exit 0, 0.71 s, and E6 against pass
1: 8.67 % of pixels. The badge was driven in Chrome on the same page: "checked: 0 findings" at load, "not
checked" after an edit reloaded the tab, "checked: 0 findings" again after a check run, in the same document.

### Not covered

The macOS and Edge lookup paths; a browser that starts and then hangs (the run's deadline and a group kill
handle it, untested; the deadline was 60 s as first built, 60 s plus 1 s per state in 0.62.0 as first
written, and is 60 s plus the time the run's states used, 76 s at most, since the review fix of 2026-11-15);
what the PNGs show
(one looked at by eye, above); the shell `shot` path still uses `--window-size`, so page script there first
sees a window at least 500 px wide. (Corrected 2026-11-15: this line said such viewports "render 500 px
wide". The PNG is laid out at the row's width; see "Blank rows above the header in a shot" under
preview-feedback.sh's heading.)

### Review fixes (2026-11-13, taskmaster 0.59.0)

A review of the uncommitted tree listed defects; each was reproduced first, the harness case red before the fix and green after (red run: the new `preview-check.test.sh` on the unfixed tree, 47 passed, 23 failed).

**The check left the page (M9, H1, L6).** check.js ran in the page through the shell's `?_check=1` loader and posted to `POST /_check`; the runner trusted `window.__vdCheck`, which page script can replace. Red: a page setting `window.__vdCheck` to an object printed its own `error` raw on stderr (`FAIL forged answer escaped: a raw ESC reached the output`), and a page that swallowed the real post and posted an empty one with the `_run` token from its URL hid lorem ipsum (`FAIL a forged empty post does not hide lorem ipsum: want exit 1 and [E4|lorem ipsum|375,768,1280], got 0 and []`). Now the runner registers check.js with `Page.addScriptToEvaluateOnNewDocument` in a named world (so its load-error listener is in place before the first resource), evaluates axe-core there after `load`, calls `__vdRun()` and reads the findings over DevTools, then writes each width's record itself. Console errors and uncaught errors, which an isolated world does not see (measured: Blink dispatches a script's ErrorEvent only in its own world), come from `Runtime.consoleAPICalled` and `Runtime.exceptionThrown`, ten per width as check.js counted them, events past 200 counted. The shell's loader and the `/_check.js`, `/_axe.js` and `POST /_check` routes are gone, so a page not built from the shell is checked too (red: `got 5`). A width not reported prints `{"not_reported": width, "reason": ...}` on stdout through `show()`, never page text on stderr. Measured on the shell: the browser's own `/favicon.ico` probe of a plain page read as a failed load; it is skipped, as design-kit skips it.

**Nothing leaves the machine (H3, M7, L13).** With `http_proxy` set and no desktop session variables, Chrome sent `GET http://example.com/logo.png` and its own update and time requests to a loopback proxy, since the resolver rule excludes 127.0.0.1; `--proxy-server=http://127.0.0.1:9` wins over the environment and loopback still bypasses it. A page's Blob download was saved to `$HOME/Downloads`; `Browser.setDownloadBehavior {deny}` is now the first command. A STUN address on 127.0.0.1 got a UDP packet; `--webrtc-ip-handling-policy=disable_non_proxied_udp` stops it (the `--force-` spelling did nothing on Chrome 157).

**Failures keep what was collected (M8, L12).** A page busy for 34 s after load: the check timed out at 20 s, the screenshot outside the per-width try then timed out, and the run exited 6 with nothing printed (`FAIL a busy page: got 6`). The shot is now inside the width's handling (the width reads not reported), E6 has its own try and degrades to an advisory, and findings and the summary print before any non-zero exit. The driver is `exec`'d and handles TERM, HUP and INT once (timeout(1) signals the child and then its group): it closes the browser and removes its profile, which is now made in Python. Red: `FAIL TERM: profile: left behind`.

**Thresholds (M11, L7, M14).** Overlap compared raw range rects at 2 px, so the shell's `.vd-display` (32 px, line-height 1.15) above `.vd-t1` read as overlapping by 85x4 px with Noto Sans; it now compares 0.8 em glyph bands, 4 px each way and 35% of the smaller band, design-kit's rule. A FontFace the page starts loading at `load` kept `document.fonts.ready` pending: 20 s and exit 5 on the old code and on the new code without a limit, 4 s with a 3 s race. (A font requested before `load` holds the load event itself; that still times out at 20 s.) Element walks stop at 4000, counted in the summary's `capped`.

**Records (L9).** Folders whose records and `run.json` name only pages no longer in the docroot are removed at each run (red: the folder stayed). Records are runner-written, so the server's shared 2 MiB budget and any-integer width went with the route.

**What a hostile page can still do.** Its script runs while it is measured: change the DOM it is measured on, detect a headless browser, keep the main thread busy so a width reads not reported, log errors, open dialogs (accepted), and reach any loopback service, `POST /_feedback` of this server included. It can no longer read, replace or answer for the check, nor write a record.

### E7: the limits of a layout or creative pass (2026-11-15, taskmaster 0.62.0)

Commit `05e1a1a9`.
The shell had come to draw up to six lettered frames and a palette, style and type switcher from the page's
preset rules, and nothing capped either. Measured on the shell: five rules give five buttons, two rules of
one name give two buttons, and a name serve.py refuses is drawn as a button (serve.py's `_look_name` stores such a
name as null on a pick). E7 is the check behind "never more than 6 frames, 3 switchers, 4 options in one,
each name once and storable". The code E6 was taken, so E7 is the next free one.

Red, then green. The 22 cases were written first and run on the check as it stood: the 15 that expect a
finding failed (`got 0 and []`: the limit pages draw no other finding). With E7 in check.js and no `"E7"` in
preview-check.sh's `CHECK_IDS`, the findings were counted as dropped and never printed (`got 1 and []`).
The harness as a whole on that first run read 32 passed, 15 failed, a total relayed from that run's report
and not run again for this line.

The 7 cases that expect no finding pass on any code without E7. Three were shown to fail under a mutant of
check.js: with the pass-kind guard removed, `FAIL unmarked page clean for all five limits (frames)`; with any
mark value read as a pass kind, `FAIL seven frames under a pass-kind value that is neither layout nor
creative draw none`; with a limit one lower, a name of 23 characters refused, or a name allowed no space,
digit, hyphen or underscore, `FAIL six frames and three four-option switchers clean, …`. The other four are
the unmarked pages of the switcher limits. The shell builds no switcher on a page with no mark, so no change
to check.js makes them fail: they hold only against a shell that starts building switchers there, or a check
that starts reading the rules. A switcher written by hand on an unmarked page is not covered.

Twenty mutants of check.js in all; none survived the final cases. Two survived a first draft and changed
them: reading the `<html>` name for a kind that has a switcher too printed a refused active option twice, so
the refused palette is now the first, active one and the case counts one finding; and the page marked with
another pass-kind value was added.

### Frames named by position (2026-11-15, taskmaster 0.62.0)

Commit `b30b8f6f`. `letterOf` in check.js names the frame a finding sits in, a frame being one of the
alternative designs the page shows side by side. It read the frame's id and knew a to c, so a finding on a
fourth, fifth or sixth frame said "variant ?". It now returns the letter by the frame's position among the
`.vd-frame` elements, A to F, and `?` for a seventh. It reads neither the id nor the `data-vd-letter`
attribute the shell's script stamps on each frame; a harness page of five frames with its third block
deleted and no stamped letter names its third frame C.

### E8: each palette's text contrast, in light and in dark (2026-11-15, taskmaster 0.62.0)

Commit `dfafc4f4`. A palette is a named set of colours that the page's Palette switcher applies to every
frame's content; a page may offer up to four, each in a light and a dark scheme. axe-core (E3) runs on the
page as loaded, so it measures one palette in one scheme. E8 measures each of them. Every number in this
entry is as reported by the agent that made the commit, in that run on its machine; none was measured again
when the entry was written.

- **What it measures.** For each palette, in light and in dark, seven pairs of text and the colour behind
  it, against 4.5:1 with no allowance for large text: body text, soft text, button text, chip text, alert
  text, nav text, and the primary colour used as text. A palette whose rule declares a property and has no
  dark rule is measured in light only; a palette whose rule is empty is measured in both. (Since the review
  fix of 2026-11-15 "its rule" is the palette's first rule, and a dark rule counts only at the top level of
  the presets block or directly inside an `@media screen` block; see "States that do not fit are named"
  below.) The lowest ratio
  among all matching elements in any frame is reported once per palette and scheme. A pair no frame draws is
  measured on a probe element the check inserts. The background is composited down to the nearest opaque
  ancestor.
- **When it runs.** Once per run, in the first width's load, on any page with a palette. It is not tied to
  the pass kind, the mark E7 reads.
- **Cost.** Time for the whole loop, median of 9 runs: 6.1 ms with four palettes, 289 ms with four palettes
  and 4000 chips, 0.2 ms with no palette.
- **Red, then green.** On the code before the change the harness read 109 passed, 39 failed. 22 mutants, all
  killed. A mutant is a copy of the code with one deliberate defect; it is killed when a harness case fails
  on it.
- **Misses.** Text over a background image; text dimmed by opacity; a pair on a background the page does not
  draw it on; text that is none of the shell's own primitives; an alert's accent glyph and its border. A
  pair that fails in the look the page loads with, on a visible element, draws two findings, one from E3 and
  one from E8.

### E2 again under each style and each type option (2026-11-15, taskmaster 0.62.0)

Commit `ac83f20d`. A style option changes radius, spacing and shadow, and a type option changes the font
stack; each is chosen in a switcher and applies to every frame. Layout was checked only under the look the
page loads with, the look being the active option of each switcher. Every number in this entry is as
reported by the agent that made the commit, in that run on its machine; none was measured again when the
entry was written.

- **What runs.** In the 375 px load the layout check runs again under each style option and each type option
  the page did not load with, one kind at a time and never as a cross product. A finding is prefixed `style
  "Name": ` or `type "Name": `. A finding on an element the look at load already drew one on is dropped; the
  match is by element, not by detail.
- **A defect found on the way.** `checkLayout` kept its cache of clip boxes from one run to the next, which
  drew a false "text clipped" blamed on the option. It now clears the cache on each run.
- **Limits that grow.** A state is one look a check is run under: a palette in a scheme for E8, a style or a
  type option at 375 px here. As first written, the run's limit was 60 s plus 1 s per state and a width's was
  20 s plus 1 s per state (`PER_STATE = 1`); a page inside E7's limits has at most 14 states, so 74 s, under
  the 90 s `timeout` around the browser. The summary line gained `"states": N`. (Replaced the same day by the
  review fix: `PER_STATE` is gone, a run's states share 16 s and at most 16 of them run, the run's limit is
  60 s plus the time they used, 76 s at most, and a width's limit is 20 s again. See "States that do not fit
  are named" below.)
- **Measured.** Wall time per state: 1.1 to 3.5 ms on six frames of one paragraph each, 27 to 46 ms on six
  frames of about 1,950 elements, 56 to 131 ms on 5000 paragraphs; 1 s is 7.6 times the slowest. A page with
  four palettes, four styles and four types ran its 14 states in 0.6 s over three widths. Once by hand, not
  in the harness: with every state slowed to 1.6 s the run ended exit 0 in 23.0 s, and exit 5 without the
  1 s per state. (That was the code as first written. Under the review fix's shared 16 s that page would
  have some of its states named and not run: computed, not run, in the entry below.)
- **Red, then green.** On the code before the change the harness read 152 passed, 15 failed. Fifteen
  mutants: 12 killed by new cases, 1 by an existing case, 1 equivalent (it changes no behaviour), and 1
  survives, a state that adds nothing to the limits. So no harness case holds the 1 s per state; only the
  run by hand does. (True of that code. The review fix removed the 1 s per state, and one mutant of the new
  code survives as well: the entry below names it.)
- **Misses.** A CSS transition on a layout property hides an option's overflow: with
  `.vd-nav{transition:gap .5s,padding .5s}` a run gave 0 findings. An element only an option shows is not
  measured. A style together with a type the page did not load with, and an option at any width but 375,
  are not run. A page past E7's limits can raise the run's limit past the 90 s `timeout`. (That last
  sentence held for the code as first written. Since the review fix the run's limit is 76 s at most whatever
  the page lists.)
- **Known and left alone.** The E5 advisory joins the text of touching elements into one word, and six
  frames give it 15 pairs to compare.

### States that do not fit are named; the look row; one dark-set rule (2026-11-15, taskmaster 0.62.0, after the range review)

Commits `706424a0` and `0d8d06d4`, in `preview-check.sh` and `check.js`, after a review of every 0.62.0
commit together. A state is one look a check is run under: a palette in a scheme for E8, a style or a type
option at 375 px for E2. Every number in this entry is as reported by the agent that made the commits, in
that run on its machine; none was measured again when the entry was written. A mutant is a copy of the code
with one deliberate defect; it is killed when a harness case fails on it.

- **One budget for a run's states, and a cap.** As first written each state added 1 s to its width's limit
  and to the run's, however many the page listed. Now a run's states share one budget, `STATE_BUDGET = 16`
  seconds, and at most `MAX_STATES = 16` of them run, counted by position in the plan check.js returns. The
  run's limit is 60 s plus the time its states used, so 76 s at most; a width's own check is held to 20 s
  again, and its states to the budget. A state starts only if the slowest state so far fits in what is left
  of the budget. That time is measured from the Python side; the layout check's time at load is not visible
  there apart from axe and the font wait. A state that has started and outlasts the budget is stopped with
  `Runtime.terminateExecution`, and the page is loaded again before the screenshot.
- **What a state not run prints.** One line:
  `{"not_reported": 375, "state": {"check": "E2", "type": "Mono"}, "reason": ...}`, and for E8 a state of
  `{"check": "E8", "palette": …, "scheme": …}`. The summary gains `"states_not_run"`, and `"states"` counts
  the states that ran. The run exits 5 when any state did not run, and the width keeps its record.
  `PREVIEW_STATE_BUDGET`, in seconds, lowers the budget and never raises it: it is the harness's knob and is
  not in the script's header.
- **Measured by hand**, Chrome 157.0.8103.78, one run each. A page of 18 states: 16 ran, 2 were named,
  0.3 s. Six states held 300 ms each under a budget of 1.5 s: 4 ran, 2 were named, 1.5 s (the code before:
  all 6 in 2.1 s, exit 1). A first state held 8 s under a budget of 0.5 s: stopped, 0.9 s in all, and E6
  read "0% of pixels differ" (the code before: 8.4 s, exit 1). Two widths under a budget of 1.2 s: 4 palette
  states at 1280, then the state at 375 "did not finish in the 0.4 s left". The harness's own run went from
  90 s to 96-97 s.
- **The latest a run can end, by arithmetic only.** 76 s, plus 3 s for `Browser.close`, plus 5 s of process
  wait, is 84 s against the 90 s `timeout`. No run waited that out.
- **E7 reads the header's look row.** It counted every element carrying `data-vd-switcher` in the document,
  so a control a frame drew as its own content with those attributes was read as a switcher. It now reads
  `#vd-header > .vd-look [data-vd-switcher]`, the row the shell builds.
- **So does the state plan** (the second commit). `optionsOf`, which lists the options the states are
  planned from, read the first `[data-vd-switcher]` of its kind in the document, so a frame's control hid the
  page's real palettes from E8. The reproduction: a lone palette Dusk failing in dark at 3.00:1, plus a frame
  control marked `palette`, gave exit 0, no finding and 4 states; it now gives exit 1 and 2 states.
  `switchers()` is the one expression `checkLimits` and `optionsOf` both read. The harness reads the plan
  under `PREVIEW_STATE_BUDGET=0`, where every planned state prints as `not_reported`.
- **One rule for "no dark set".** check.js's `lightOnly` reads the presets sheet's top-level style rules
  (`CSSStyleRule`) plus the direct children of a `CSSMediaRule` whose `media.mediaText` is exactly `screen`,
  in document order. A palette is light only when the first rule with its exact selector has
  `style.length > 0` and no rule has its exact dark selector. A dark rule inside `@media print`, `@supports`,
  `@media screen and (min-width: 1px)` or an `@supports` nested in `@media screen` does not count. Before,
  any rule with the palette's selector that set a value counted, and so did a dark rule one level inside any
  at-rule. shell.html reads the same expression since its own review fix (its heading below).
- **The harness honours `PREVIEW_REQUIRE_BROWSER=1`.** `preview-check.test.sh` printed SKIP and exited 0
  without a browser whatever the environment said. With the variable set, no browser is exit 1
  (`FAIL the browser half`) and so is a missing python3; without it the exit is 0 as before. These were runs
  by hand: no harness case holds them, and no run with curl missing is reported. Commit `66306dfb` makes CI's
  harness step export the variable, which this harness, `shell-controls.test.sh` and
  `preview-feedback.test.sh` read; that setting has not been exercised on a runner.
- **Red, then green.** The harness read 167 passed before the fix. The first commit's finished harness on
  the code before it: 174 passed, 21 failed (12 for the states, 1 for E7, 8 for the dark-set rule), and 195
  passed after. The second commit's harness on the first commit's code: 199 passed, 6 failed, and 205 passed
  after; it added 10 cases on three fixtures, `control-palette`, `control-type` and `control-style`.
- **Mutants.** For the states, 10 seeded and 9 killed. The survivor removes `DEADLINE += share`: nothing
  holds the bookkeeping of the run's limit, and the 60 s has no knob a harness could lower. For the dark-set
  rule, 5 seeded and 5 killed. For the plan, "`optionsOf` reads the whole document" was killed (199 passed,
  6 failed).
- **Residuals.** A state not run shows only on stdout and in the exit code: the width's record has no field
  for it, and the page's badge probably counts the width as checked. A uniformly slow page is held tighter
  than before: the earlier run by hand, 14 states slowed to 1.6 s each, exit 0 in 23.0 s, needs 22.4 s for
  its states and would now run about 10 of them and name the rest (computed, not run). The first state of
  each width has no measurement before it. The cap drops style and type options first, because palette states
  come first in the plan. Nothing bounds the number of state lines printed. An evaluate that errors outright,
  or a plan that cannot be read, still voids the width. A state that cannot be stopped within 3 s would
  likely lose the width. The stop was exercised on Chrome 157 only. A switcher written by hand outside the
  look row and outside the frames draws no E7 finding, and the plan ignores it. Frame content with its own
  `id="vd-header"` and a `.vd-look` child would match the look row's selector.
- **Untested.** A palette whose light rule exists only inside `@media screen`. A palette name holding a
  quote. A switcher written by hand outside the look row and outside the frames. A lone real option beside a
  frame's control of the same kind, for style and for type.

### Second pass: five assertions the red-team round found missing; switchers anywhere in the header (2026-11-16, taskmaster 0.62.0, commit `ccf3e071`)

A red-team round at `e60787e5` asked one question, would the harness fail if the code were wrong, and seeded
11 mutants in a scratch copy: 5 were killed and 6 left every harness green. Five of the six were in this
check; none was a defect in the code, each was an assertion nobody had written. They are written now, and
each was shown to kill its mutant (relayed from the worker's report; the orchestrator re-ran the harness
by receipt only, 237 passed):

- The 4.5:1 threshold: every failing fixture was at or under 3.95:1 and every passing pair at or over
  5.17:1, so `>= 4` passed. Now #777777 on #ffffff (4.478:1) is reported and #767676 on #ffffff (4.542:1)
  is not. Mutants `>= 4` and `>= 4.6` killed.
- E8 runs at the first width given: with `--widths 768,1280` a failing palette is reported at 768. Mutant
  `"E8": 375` killed (it gave exit 0 and no finding).
- The look at load is kept under an option: a style that overflows only with the type the page loaded with
  is reported under that style. Mutant `setLook({ ...state.look })` killed.
- A refused name on a lone style and on a lone type is reported. Mutant `['palette']` killed.
- Two options that each break one element give two findings. Mutant `drawn.add(el)` killed.

Changed behaviour, from the review of the fix round:

- `switchers()` reads `#vd-header [data-vd-switcher]`: anywhere in the header, where the first fix read the
  look row only and so stopped seeing a switcher written by hand beside the header's other controls. Not
  covered: a switcher outside the header; a hand-written and a shell-built switcher of one kind both in the
  header (E7 counts both, the plan takes the first in document order; untested, and which should win is
  undecided); the plan has no pass-mark condition, so such a switcher adds states on an unmarked page too.
- The slowest state time is kept for the whole run, so at a second width a state that cannot fit is named
  "not run" and not started, stopped and reloaded. One run each at a 1.2 s budget, `--widths 1280,375`:
  1.6 s before, 1.2 s after.
- A repeated `--widths` value is dropped when the argument is parsed. The six-width limit still counts
  before repeats are dropped (untested).
- A state that cannot be stopped says ", and could not be stopped in 3 s". No harness case (it would wait
  the 3 s); one hand run with a state blocked in a synchronous request: exit 5, the width recorded, 5.3 s.
- Seven cases run the check on the shell harness's own `scheme-*.html` pages and assert, per page, which
  schemes E8 plans, so an edit to `lightOnly` here fails on the pages the shell's Scheme toggle is tested
  on. The expected table is one more hand-kept copy; an edit to the shell's `lightOnly` alone is still
  caught only by the shell's harness.
- The time-dependent case ("states slower than the time they share") accepts "did not finish" for the first
  state left. It still depends on time through its allowed range of states, and the two-widths case fails on
  a stall of about 250 ms (arithmetic, not observed). Five runs in a row passed, 109 s each.

Harness: 205 cases to 237; with the new cases and the code unfixed, 229 passed and 8 failed.

### A killed browser's singleton folder (2026-12-07, taskmaster 0.68.2)

- **Seen.** Master run 46904091033 at db7f9b04 (2026-12-02): `FAIL TERM: profile: left behind: com.google.Chrome.9g6pxX`, then `FAIL temp profiles removed: com.google.Chrome.9g6pxX`; the next run passed.
- **What it is.** Chrome (158 here) keeps the folder of its singleton socket in its TMPDIR: `com.google.Chrome.XXXXXX`, holding `SingletonSocket` and `SingletonCookie`, named by the `SingletonSocket` link in the profile. It removes the folder on a clean exit only.
- **Cause.** The driver removes the profile and never that folder, so any end of the browser but a clean exit leaves it. One such end is the driver's own: a browser that neither answers `Browser.close` in 3 s nor exits in the next 5 s is killed with SIGKILL. That path gives CI's output exactly (below); a browser that crashed would too.
- **Measured.** The TERM case alone: 0 in 10 runs, 0 in 20 under 64 CPU burners on 32 cores, 0 in 17 with the TERM sent 0.15 to 1.5 s into the run; Chrome answered `Browser.close` at once and exited 0.03 to 0.16 s later every time. With the browser's main process stopped (SIGSTOP) before the TERM, the driver killed it at 8.0 s and the folder stayed, 3 runs in 3, as on CI. Why CI's browser did not close in time on 2026-12-02 is not known.
- **Fix.** Once the browser has ended, the driver reads the profile's `SingletonSocket` link and removes those two entries and the folder it names; `rmdir`, so a folder that holds anything else stays. The harness case "killed: its singleton folder" stops the browser and signals the driver; without the fix it fails (`left behind: com.google.Chrome.hPt3Vz`), with it the harness passes, 240 cases.
- **Not chosen.** A TMPDIR inside the profile for the browser: the socket's path grows by the profile's name, against the 104-byte limit macOS sets for one.
- **The case's teeth (2026-12-08).** The case took as the browser the last process whose arguments held neither `--type=` nor a leading `timeout`, so a helper could win: one gone before `ps` read it, or, on macOS, one whose arguments `ps` without `-ww` cut before `--type=`. Chrome then closes on its own and the case could pass with the fix reverted. It now takes the driver's child, or that child's child when the child is `timeout`, and asks for at least 7.5 s between the TERM and the driver's end. The code guarantees 8 s on the kill path: `Browser.close` gets 3 s, then `proc.wait(5)`, both deadlines on `time.monotonic` that end no sooner; the 0.5 s is slack for the timers. Measured: 8,019 and 8,018 ms with the browser stopped; 46 ms with the stop left out, which fails "killed: the kill path". With `leftover()` reverted, "killed: its singleton folder" fails (`left behind: com.google.Chrome.Y3wetn`); restored, 241 passed in 5 runs. After the driver ends, "killed: browser" gives the killed processes 2 s to go before it fails. The cleanup removes a folder only when the link names `$T/tmp/*/SingletonSocket`.
- **Residual.** A browser killed before it made the link; a driver killed with SIGKILL itself. Since 2026-12-08 (0.68.3) "killed: the kill path" has a ceiling too: a driver that ends 30 s or more after the TERM fails it, where before one that ended late for another reason passed on the floor alone. The independent review of #343 read one such end and did not reproduce it: the STOP lands inside the write of the 652 KB axe-core message, `close()` then blocks on the full pipe until `timeout 90` ends the browser, and that browser exits cleanly. A late end under 30 s still reads as the kill path.

### The browser's start, writes with a deadline, an absolute TMPDIR (2026-12-09, taskmaster 0.68.10)

- **What.** Backlog L343-4, L346-8 and L346-4. A signal between `Popen` and the assignment `cdp = Browser(profile)` raised `Stop` with `cdp` still `None`, so the `finally` skipped `close()` and `leftover()`, removed the profile and left the browser running in its own session. `send()` was one blocking `os.write`: the Residual above names the run it cost, a STOP inside the write of axe-core's 652 KB message holding `close()` on the full pipe until `timeout 90` ended the browser. And Chrome links `SingletonSocket` into TMPDIR as given, so a relative TMPDIR made a relative link that `leftover()`'s `isabs` guard skips.
- **Fix.** While the browser starts, the handler records the signal (`starting`) and returns after setting the three to ignored as before; `Stop` is raised once `cdp` names the browser, so `close()` and `leftover()` run. A flag rather than design-kit's `pthread_sigmask` block: the handler is this script's own, and the browser starts through `bash -c 'exec …'`, which would inherit a blocked mask. The write end of the command pipe is non-blocking and `send()` waits for room in `select()` up to the call's `until` (10 s when none), never past the run's limit; `close()`'s `Browser.close` gets its 3 s for the write too, then the 5 s wait and the group kill. The browser starts with TMPDIR made absolute. `leftover(profile)` is a module-level function, byte-identical to design-kit's two copies (render-check.py, snapshot.sh), each naming the other two, held equal by design-kit's check.test.sh (backlog L346-5).
- **Cases (preview.test.sh, a stand-in browser).** "preview-check: a signal as the browser starts" (a `sitecustomize.py` sends TERM right after that `Popen`): red with 0.68.7's preview-check.sh and with the deferral alone reverted (`got 6, [], eof 1`: the stand-in outlived the driver and read its pipe's end). "preview-check: a relative TMPDIR": red with the environment left as it is (`[com.google.Chrome.standin229970]`). "preview-check: a browser that stops reading": red with the write left blocking (`the run still went 65 s after it started`); green it ends with exit 5 after the width's 20 s, the screenshot's 10 s, `Browser.close`'s 3 s and the 5 s wait. In preview.test.sh, not preview-check.test.sh: the brief's file list named preview.test.sh alone (a question in the PR's report).
- **Residual.** A signal before the handler is set (line `for s in …: signal.signal(s, stop)`) ends the driver by the default action, with no browser yet. SIGKILL. A browser killed before it made its link keeps its folder.

### Review round 1 (PR #358, 2026-12-09)

The write loop and the absolute-TMPDIR environment are now the shared block's `write_by()` and `browser_env()`, beside `Stalled` and `leftover()`, byte-identical to design-kit's render-check.py and snapshot.sh and compared by both plugins' harnesses. A write timeout raises `Stalled`, an `OSError`: the width's `except TimeoutError` no longer takes it as a slow check, so the run fails as the browser's (exit 6, "the browser run failed"), and after a write the browser took part of nothing more is sent, so `close()` sends no `Browser.close` glued to half a message. "a browser that stops reading" now asks for exit 6 and no `Browser.close` in the stand-in's log, and ends in about 25 s (the width's 20 s, then the 5 s wait). "a signal as the browser starts" asks for `stopped by signal 15` in the output (review medium: without it, a run the signal never reached also ended exit 6, through the stand-in's empty screenshot answer).

### Round 2 (PR #358, 2026-12-09) — the cases' home

preview-check.sh's three stand-in cases and the shared block's parity check moved from preview.test.sh into preview-check.test.sh, before its browser half so they run with no Chrome (the coordinator's Q1: README and visual-decisions' SKILL.md name preview-check.test.sh as this script's gate). `scripts/validate.sh` now fails when the shared block drifts (`pc_browser_copies`, § in rationale/derivations/scripts-lib.md).

### A killed browser's temp files (2026-12-10, taskmaster 0.68.13)

- **Seen.** CI 12-09 (#360, job 148024092232): "killed: its singleton folder: … left behind: .com.google.Chrome.7jbMOb", then "temp profiles removed". The singleton folder had gone; a temp file stayed.
- **What it is.** Chrome makes some twenty temp files and folders in its TMPDIR in its first three seconds (`.com.google.Chrome.XXXXXX`, `scoped_dirXXXXXX`, `com.google.Chrome.scoped_dir.XXXXXX`; watched at 1 ms on Chrome 158) and removes each itself. Killed meanwhile, it leaves those it held. So this was a leak in the script, into the user's temp folder, not only a red case.
- **Fix.** The browser's TMPDIR is its own profile, removed whole when the run ends. That was "Not chosen" in 2026-12-07's entry for the socket path's length, so it holds only where the profile's path is at most 58 bytes (46 more for `/org.chromium.Chromium.XXXXXX/SingletonSocket` and its NUL: 104, macOS's limit). A longer one gets TMPDIR as before and `leftover()` still removes the singleton folder.
- **Cases.** The stand-in browser leaves a dot temp file, so "a signal as the browser starts", "a relative TMPDIR" and "a browser that stops reading" fail with the fix reverted. "a deep TMPDIR", absolute and relative, holds the long path: it fails with the absolute TMPDIR reverted.
- **Residual.** A killed Chrome's temp files where the path is too long, macOS's own temp folder among them.

## plugins/taskmaster/scripts/preview-cleanup.sh

### Header

```text
preview-cleanup.sh — mechanical cleanup + verification for design-preview scratch
artifacts. The skill's cleanup guarantee was prose ("a repo-wide search must
come back empty"); this is the command that prose described.

Usage: preview-cleanup.sh [--verify] [project-root]
  --verify  search only, remove nothing; exit 1 if any artifact remains.
Default mode removes every known scratch artifact, strips any line referencing
the marker from routes/web.php, then runs the same verification.

Residual: removes only artifacts carrying the __design-preview__ marker. A
hand-renamed scratch file without the marker is invisible to this script —
which is why the skill forbids renaming scratch artifacts.
```

### 0.61.0 — the ledger quoted the marker (2026-11-14)

`real-components.md` tells the model to record a real-component pick as a ledger row "with
`src/__design-preview__/main.tsx` as the source", and grill persists the ledger under
`.cc-artifacts/taskmaster/`. The content grep covered that folder, so from the first pick on
every run printed `artifacts REMAIN` and exited 1, on a tree with no scratch file left.
Reproduced in a scratch directory holding only such a ledger: exit 1 twice. The grep now skips
`.cc-artifacts/` and `taskmaster-docs/`. Not skipped: an older ledger under `.claude/taskmaster/`,
since `--exclude-dir` matches a folder name and `.claude` holds more than ledgers.

`--verify` was read only as the first argument, so `preview-cleanup.sh <root> --verify` took
`--verify` for nothing and ran the deleting mode. Arguments are now parsed in any order and an
unknown option exits 2. Found by reading in `rationale/taskmaster-consistency-review-2026-11-14.md`
(A1, A18); the harness gained a fixture for each.

- 2026-12-06 review (TM N7, N8; taskmaster 0.66.1). Stripping the marker line from `routes/web.php` replaced the file with a 0600 `mktemp` file, so its mode, owner and a symlink were lost (a php-fpm user could stop reading the routes); and the removal `find` pruned only `.git`, so `rm -rf` reached `node_modules`, `vendor` and `.cc-artifacts` by name although the header said the last was not searched. Now the strip writes back in place and one `scan` prunes `.git`, `.cc-artifacts`, `taskmaster-docs`, the top-level `vendor` and any `node_modules`, for both removal and verification. Residual: a crash between truncate and write can leave routes/web.php short; a scratch artifact under the top-level `vendor/` is not found.

- 2026-12-06 post-merge review of #330 (taskmaster 0.66.3). The content grep's `--exclude-dir=vendor` skipped a `vendor` directory at any depth while `scan` prunes only `./vendor`, so a marker in `src/vendor/…` was not reported and the run said "verified clean". The flag is gone; paths under `./vendor/` are filtered from the grep output. Not fixed (low): `scan` prunes only the top-level `.cc-artifacts` and `taskmaster-docs`, so a nested `packages/a/.cc-artifacts/…` file carrying the marker in its name is removed.

### Ledgers at any depth (2026-12-09, taskmaster 0.68.10)

Backlog R330-L2 (#330's report, a low). `scan` pruned `./.cc-artifacts` and `./taskmaster-docs` at the top only, so in a monorepo a package's own `packages/a/.cc-artifacts/…` or `packages/a/taskmaster-docs/…` file named with the marker was found and `rm -rf`'d, though ledgers and specs quote the scratch path by design. They are pruned by name at any depth now, as `node_modules` was; the content grep already excluded them at any depth. `vendor/` stays top-level. Case: preview.test.sh's "cleanup: nested ledgers" (a nested ledger and spec kept, a scratch view beside them removed), red with 0.68.7's script (`removed: ./packages/a/resources/views/__design-preview__.blade.php` and the two nested files with it), green with the fix. In preview.test.sh for the reason the entry above gives. Residual: a real scratch artifact inside a directory named `.cc-artifacts` or `taskmaster-docs` anywhere is no longer removed or reported.

### One exclusion list (review round 1, PR #358, 2026-12-09)

`scan`'s `find` prune and `list_hits`'s `grep --exclude-dir` are built from one list, `SKIP_DIRS`; the top-level `vendor/` stays a case of its own. The vendor bug of 2026-12-06 and this entry's depth bug were both drift between the two writers (architecture review, low). `.git` is now pruned at any depth in `scan` too, as grep already skipped it. preview-cleanup.test.sh: 15 passed, 0 failed.

### Round 2 (PR #358, 2026-12-09)

The nested-ledger case moved from preview.test.sh into preview-cleanup.test.sh, as "nested ledgers" (the coordinator's Q1). Red on 0.68.7's script, green now.

## plugins/taskmaster/scripts/preview-feedback.sh

### Why it exists (2026-11-13, taskmaster 0.58.0)

Milestone M2 of `taskmaster-docs/specs/2026-11-12-preview-feedback.md` (gitignored): the user picks a
variant, points at an element or leaves a note in the browser, and the model reads it without a chat
message. The spec's decisions 2 and 3 rule out an MCP server, a browser extension and a new per-prompt
hook, so the page writes rows to a file (serve.py's `POST /_feedback`) and this script reads them.
`wait`, run as a background command, is what brings the model back when the user clicks.

- **Rows print as data.** One JSON object per line. After `json.dumps(ensure_ascii=False)`, every
  character in a Unicode `C*` category (controls, format characters such as zero-width spaces, bidi
  overrides and the tag characters used to smuggle hidden text, private use, unassigned) and the line
  and paragraph separators are re-escaped as `\uXXXX`. A page can carry third-party script (decision 4),
  so a row's text must not be able to move a terminal or hide words from the reader. Readable non-ASCII
  text stays as it is.
- **Handed out is a field.** `wait` sets `handed_out: true` on the rows it prints instead of deleting
  them, so the page can still show each note's status, and `list --all` still sees them. `reply` sets it too.
- **Rewrites are a rename under serve.py's lock.** `wait` and `reply` write a dot temp file in the
  docroot and `os.replace` it over `.feedback.jsonl`, holding an `flock` on `.feedback.lock`, the lock
  serve.py holds for each append. The rename alone keeps the file whole but loses a note appended between
  the read and the rename. Red, with the reader unlocked: `FAIL posts racing rewrites (6 rewrites): want 4061
  rows, got 4044` in 3 of 3 runs (60 posts against rewrites of a file padded to 4000 rows, so a rewrite takes
  long enough to be hit; unpadded, 40 posts against 15 rewrites passed 3 of 3 unlocked, so the padding is
  what makes the case able to fail). An unparseable line is kept byte for byte.
- **`shot` loads the page from disk.** `file://<page>?static=1&_outline=<selector>`, so it works with the
  server stopped and the LAN key never matters; `static=1` keeps the feedback controls out of the picture.
  The shell honours `_outline` by outlining the element and scrolling it to the centre. (Both as first
  built. Since 0.62.0 the query also carries the row's look, and the shell places the element below its
  header and, under `static=1`, shifts the page instead of scrolling it: see the two 2026-11-15 entries
  below.) The window is the
  row's viewport, clamped to 320–3840 × 240–2160 (default 1280 × 800). Browser discovery copies design-kit's
  `board-export.sh` order (an override variable, `PATH`, the macOS bundles, Playwright's cache) instead of
  importing it, since each plugin must work installed alone; the override is `PREVIEW_BROWSER`. A temp
  `--user-data-dir` keeps it off the user's own Chrome profile.

Red before the script existed: 31 of 43 harness cases failed (`FAIL list, no file: want exit 0 and no output,
got 127`).

### What `shot` was checked against (2026-11-13)

The harness checks the PNG signature and that its size is the row's viewport, with `/usr/bin/google-chrome`
found on `PATH`, and the no-browser exit through `PREVIEW_BROWSER` pointing at nothing. One PNG of a
shell page was looked at by eye: the noted "Pay now" button in variant B carried the red outline. Not
checked: the macOS paths, the Playwright cache path (Chrome was found first here), Edge, and a browser that
is found but fails to start.

### Not covered

`wait` polls every 0.5 s. The screenshot uses the shell's default state toggles, direction and width preset,
not the ones in the row's context. Until 0.62.0 that held for the theme and scheme too; since then the row's
palette, style, type and scheme are used where the row holds them and the page still has the option (see
"The row's look in a shot" below). A row appended by anything other than serve.py does not take the lock.

### Review fixes (2026-11-13, still 0.58.0)

Each case below was added to `preview-feedback.test.sh` first and run red against the unfixed script (14
of 63 failed), then fixed.

- **Print, then mark.** `wait` saved `handed_out` before printing, so a waiter killed in between, or one
  whose output nobody read, swallowed the rows. It now prints and flushes inside the lock, then saves; a
  failed write exits 1 and marks nothing. `handed_out` holds the time, and a row handed out 15 minutes ago
  that is still open is unread again for `list` and `wait` (a bare `true`, which `reply` still writes, has no
  lease). Red: `FAIL print before mark: a wait whose output failed still marked the row handed out` (stdout
  on `/dev/full`), `FAIL lease: list: want ls01 (handed out 20 min ago, still open), got:`.
- **Parse on change.** `wait` re-parsed the whole file twice a second. It now compares inode, size and
  `st_mtime_ns` and parses only when one moves or a lease runs out. The case edits a row in place and puts
  the mtime back, which only a re-parse can see. Red: `FAIL wait skips an unchanged file: want exit 3 (size
  and mtime unchanged, no re-read), got 0`.
- **More characters escaped.** Variation selectors (U+FE00–FE0F, U+E0100–E01EF, the Mongolian ones), the
  Hangul fillers (U+115F, U+1160, U+3164, U+FFA0) and U+2800 render as nothing but are not in `C*`. Red:
  `FAIL list escapes a variation selector`, `… the Hangul filler`, `… the blank Braille cell`.
- **`shot` over http.** Loaded as `file://`, the page's script had file-scheme reach the http preview never
  gave it. While `.preview.pid` names a live process and `.preview.url`'s port answers 200 for the page,
  `shot` loads `http://127.0.0.1:<port>/<page>?static=1&_outline=…`; otherwise `file://`, which the header's
  Misses names. The first real http shot ran past 30 s: the shell's reload client held `/events` open and
  polled, so Chrome's virtual-time budget never ran out. The shell's reload block now returns on
  `?static=1`, as design-kit's server already does. Red: `FAIL shot, server running: http: want
  http://127.0.0.1:54903/current.html?static=1&_outline=…, got 0: file:///…`.
- **The browser run.** No `--no-sandbox` unless root or `PREVIEW_BROWSER_NO_SANDBOX=1`, `timeout 30` when
  `timeout` exists, and a non-zero browser exit is reported (exit 1, the PNG removed). A stand-in browser
  records its arguments and its parent process. Red: `FAIL shot sandbox`, `FAIL shot time limit: the
  browser's parent is bash, not timeout`, `FAIL shot, browser fails: … got 0`. The "no browser" line moved to
  stderr: `FAIL shot without a browser: stdout`.
- **The race case's padding** dropped from 4000 to 3000 rows (1.71 MB) to stay under serve.py's new 2 MiB
  cap. Re-run with the reader's `flock` removed in a scratch copy, it still fails 3 of 3: `FAIL posts racing
  rewrites (5 rewrites): want 3061 rows, got 3050`.

One http shot of a shell page was looked at by eye: "Pay now" outlined, no feedback controls, and the
server log showed Chrome's `GET /current.html?static=1&_outline=%23plain`.

### Review fixes (2026-11-13, taskmaster 0.59.0)

`find-browser.sh` was sourced through `dirname "$0"` unchecked; run through a symlink in another folder, the source failed and `shot` reported "no Chromium-family browser found" (exit 4). It is now sourced from the resolved script directory, and a failed source exits 1 naming the file. Red: `FAIL find-browser.sh missing: want exit 1 naming it, got 4`. `shot` still uses `--window-size`: measured on Chrome 157, a 390 px window lays the page out at `innerWidth` 500 and writes a 390 px PNG. (Corrected 2026-11-15: this line said "a 390 px PNG of it". 500 is what page script reads at load; the capture then resizes the window, and the PNG is the page laid out 390 px wide. See "Blank rows above the header in a shot" below.) Moving `shot` to preview-check.sh's DevTools driver would mean a second copy of that driver or a shared module, so it is stated in the header's misses instead.

### The row's look in a shot (2026-11-15, taskmaster 0.62.0)

Commit `cd557578`. The look is the active option of each of the page's three switchers, the header controls
that restyle every frame at once: Palette (colours), Style (radius, spacing, shadow) and Type (a font
stack). Since this version a row stores the look it was written under, as `switchers`; the scheme, light or
dark, is the last word of its `context.theme` (serve.py's heading below). (As first written. Since the
review fix of 2026-11-15 a row holds the scheme as its own field, `context.scheme`: see "The scheme is the
row's own field" below.) `shot` rendered the page in its default look, so a picture could show other colours
than the ones the note was about.

`shot` now sends the row's look beside `static=1`, as `_palette`, `_style`, `_type` and `_scheme`, through
`urlencode`. Only string values are sent: a stored null would otherwise select an option named `None`. The
scheme is the text after the last space of `context.theme`, and is sent only when it is `light` or `dark`.
(As first written. Since the review fix the scheme is the row's `context.scheme`, and the theme's last word
is read only for a row whose `context.scheme` is missing or null.)
The shell reads the four parameters only when `static` is exactly `1`, and uses a value only when it equals
one of the page's own options. In static mode the order is the URL's value, else the one authored on
`<html>`, else the first option.

As reported by the agent that made the commit, in that run on its machine: on the script before the change
the harness read 71 passed, 6 failed. Three defects were seeded and each failed a case: a join without
encoding gave `"static": ["1", "0"]`; without the string check, `"_palette": ["None"]`; without the static
guard, `Berry Sharp Serif dark` on the live page.

Not covered: the state toggles, the direction and the width preset in a shot are still the shell's defaults.
The harness changed too: with `PREVIEW_REQUIRE_BROWSER=1` a missing browser, python3 or curl is a failure,
where it used to be a SKIP.

### Blank rows above the header in a shot (2026-11-15, taskmaster 0.62.0)

Commit `6c422888`. A shot's PNG began with a band of blank rows above the page's header, and at 640 by 480
the noted element was not in the picture. Unless a line says otherwise, the numbers are as reported by the
agent that made the commit, in that run on its machine.

- **Cause.** Chrome's `--screenshot` first resizes the window to the row's viewport, then writes the
  document rectangle from its top-left corner, and draws only what the scrolled window holds. The shell's
  `scrollIntoView({block:'center'})` scrolled the window by N px, so the PNG had N blank rows and then the
  header. A probe showed `scrollY` 109 and 109 blank rows at 1280 by 800, and 353 and 353 at 640 by 480; a
  12-line page with `scrollTo(0,200)` gave 200 blank rows. Before the capture, page script sees `innerHeight`
  713 for `--window-size=1280,800`, and a window of 500 by 713 for 375 by 800. The same on Chrome
  157.0.8103.78 and on Playwright's Chromium 156.0.8078.4.
- **The resize, measured again for this entry** (Chrome 157.0.8103.78, the flags `shot` uses, a page with a
  marker at each top corner): at `--window-size=390,800` and at `375,800`, script read `innerWidth` 500 at
  load, and the PNG was 390 and 375 px wide with the right-hand marker ending at its last column. So the
  picture is the page laid out at the row's width, not a cut of a 500 px layout.
- **How old.** Each ref's own `shot` on a page from its own shell, blank rows at 1280 by 800, 900 by 700, 640
  by 480 and 375 by 800: `master` 0, 0, 82, 97 on its harness fixture and 0, 84, 305, 110 on a three-frame
  page; commit `f33723ca`, which added the switcher row, on a page with a look 107, 130, 351, 231 and no
  outline pixel at 640 by 480; the commit before the fix 109, 132, 353, 149. So the band is as old as
  `shot`, and losing the element at 640 by 480 came with the taller header of `f33723ca`. The scroll margin
  added in commit `28fbe99b` is not involved.
- **The fix is in `shell.html`'s `_outline` block.** A scroll margin of the header's height plus 24 px on
  top; `block` stays `center` when the element fits under the header, else `start`; under `static=1` the
  scroll becomes a negative `margin-top` on `body` followed by `scrollTo(0,0)`; and the placement runs again
  on `resize`. After: 0 blank rows at all four sizes. Each of the four parts is needed: removing one fails a
  harness case.
- **Why not in the script.** Any window scroll produces blank rows, so only a DevTools capture would fix it
  there, and the 0.59.0 note above declined a second copy of that driver.
- **Residual.** A page copied from an older shell keeps the defect. A header taller than the window still
  hides the element (320 by 240).

### The scheme is the row's own field; the race case counts its own rows (2026-11-15, taskmaster 0.62.0, after the range review)

Commit `c42c5c3b`, after a review of every 0.62.0 commit together. `shot` took the scheme, light or dark,
from the text after the last space of the row's `context.theme`. serve.py now stores the scheme as a field
of its own, `context.scheme` (its heading below), and `shot` sends `_scheme` from that field. It parses the
theme's last word only when the row has no `scheme` key or holds null there: a row stored before this
change, or one posted by a page that sends no scheme. Every number in this entry is as reported by the agent
that made the commit, in that run on its machine; none was measured again when the entry was written.

- **Red, then green.** The finished harness on the script before the change read 88 passed, 4 failed. After
  it 92 pass, and no SKIP was printed.
- **Two defects seeded in `shot`, both caught.** Falling back to the theme whenever the scheme is not
  `light` or `dark`: one case fails, on the row `lk07`, whose scheme is `Dark` (91 passed, 1 failed). Never
  falling back: 86 passed, 6 failed.
- **The race case counts its own rows.** "Posts racing rewrites" (the 0.58.0 entries above) asserted a fixed
  total. It now counts the rows after the padding and before the 60 posts, requires that count to be at
  least 3000, and asserts that count plus 60. Two losses were seeded and caught: 7 of the 60 posts dropped
  (`got 3056`), and the rewrite without its `flock` (`got 3053`, in one run; how often that mutant fails was
  not estimated). On that machine the file held 3003 rows before the posts, and 5 to 6 rewrites ran during
  them.
- **Residuals.** A scheme that is not null and is neither `light` nor `dark` gets no `_scheme` and no
  fallback. No case reads the scheme from a PNG's pixels: the browser case reads the `<html>` tag. A page
  copied from an older shell never posts the field.
- **The header** now says "the scheme is context.scheme, or the last word of context.theme in a row with
  none". CI's harness step exports `PREVIEW_REQUIRE_BROWSER=1` since commit `66306dfb`, so on a runner with
  no browser this harness is meant to fail where it printed SKIP and passed; that setting has not been
  exercised on a runner.

- 2026-12-06 review (TM N9; taskmaster 0.66.1). `shot` ran Chrome without the network lockdown `preview-check.sh` gives its browser, though the page's script runs there, over loopback or `file://`. It now passes the same dead proxy, no name resolution and no WebRTC UDP flags. Residual: on the `file://` path page script keeps file-scheme reach.

## plugins/taskmaster/scripts/preview.sh

### Why it exists (2026-11-12, taskmaster 0.57.0)

Until 0.57.0 the skills told the model to start `assets/serve.py` in background Bash, note the PID,
check the port with `lsof -ti :8123`, and stop a stale server with `lsof -ti :8123 | xargs kill`.
That kills whatever holds the port, not just this server. design-kit already had a launcher (`plugins/design-kit/scripts/preview.sh`); this one
follows its shape: pid and URL files in the docroot, an idempotent start, `--stop`.

Differences from design-kit's launcher, each on purpose:

- **`--stop` checks the pid before killing it.** `ps -ww -p <pid> -o args=` must show `serve.py
  --docroot <this docroot> --port`. A pid file that outlived its server (idle shutdown, LAN limit,
  a reboot) can name a reused pid; that process is left alone and only the stale state is removed.
  The same check decides "already running" on start.
- **Readiness is serve.py's own `Serving ... at <url>` line, not a sleep.** The URL (with the LAN
  key when `--lan`) is read from that line, so the launcher never assembles a URL itself and a
  foreign server that happens to answer on the port is not mistaken for ours.
- **`--lan` over a running loopback server exits 5** instead of restarting it: going onto the network
  is a deliberate step, so the caller stops the server first. A plain start over a LAN server reuses
  it and says LAN mode is still on.
- **`umask 077` before the state files**: `.preview.url` and `.preview.log` carry the LAN key.

### The log-truncation race (found by the harness, 2026-11-12)

The first version truncated `.preview.log` only through the `>` redirect on the background
`nohup python3 ...` line. That redirect runs in the child, so the parent's readiness loop could read
the previous run's `Serving` line before the child truncated the file. One harness run on
2026-11-12 printed the old port's URL for a start that had failed on a busy port (exit 0 instead of
4). The launcher now truncates the log synchronously first. The harness seeds a stale `Serving`
line before the busy-port case, but the race is timing-dependent: three runs on the unfixed
launcher passed, so the case catches it sometimes, not reliably. Standing: gate where it fires.

### Not covered

Exit 3 (python3 missing) is not exercised by `scripts/__tests__/preview.test.sh`. Nothing checks
that a model calls the launcher rather than starting serve.py by hand: the skills say so
(agent-graded at best, recorded in practice).

### Review fixes (2026-11-12, still 0.57.0)

- **A lock around check-and-start.** It ran unlocked and every start truncated `.preview.log`. With two starts at once, the harness's three rounds on the unfixed launcher printed `FAIL race 1 URL: … | preview: already running — ` (no URL), `FAIL race 2 stop: preview: nothing running` with one serve.py left (the loser deleted the winner's pid file), and `FAIL race 3 exit: want 0 and 0, got 4 and 4` with no server at all. Now `take_lock` holds `mkdir .preview.lock` (owner pid inside, removed by an EXIT trap; INT, TERM and HUP exit through it) around check-and-start and around `--stop`. A waiter polls for 15 s, takes over a lock whose owner is dead or that named no owner for 2 s, else exits 4. The loser then finds the winner's server and URL and never truncates its log; a failed start removes the pid file only while it holds its own pid. Residual: two waiters that judge one stale lock at the same moment can both take it.
- **No usable `ps`.** `ours()` read a `ps` failure as "not ours", and the start path then deleted a live server's pid file. `/proc/<pid>/cmdline` is now the fallback; a pid alive to `kill -0` that neither names is exit 6, with nothing signalled or removed. Red: `FAIL no ps: live server: rc=4: … Address already in use` and `FAIL unnamed live pid (--stop): want exit 6 and the pid file kept, got 0`.
- **The loopback URL.** The launcher relays serve.py's `On this machine:` line on start and reads it back from the log on reuse. Red: `FAIL --lan loopback URL` and `FAIL plain start over LAN: loopback URL`.

### The race case's port (2026-11-13, harness only)

The concurrent-start case failed once in seven runs: `want 1 serve.py on the docroot, got 0`, then
`preview: nothing running`. The reviewer's reading, not reproduced: both starters exited 4 because the port
`free_port` handed out was taken between its probe's close and serve.py's bind. The harness now redoes a
round once on a new port when both starters fail with serve.py's `unavailable`, and a failed `race N
servers` or `race N exit` prints both starters' output and `.preview.log`. Shown with the round's first port
held by a listener: the old loop gave `FAIL race 1 exit: want 0 and 0, got 4 and 4` and `FAIL race 1
servers: want 1 serve.py on the docroot, got 0`; the new one printed its `NOTE race 1` line and passed. The
launcher is unchanged.

Known residual of `take_lock`, recorded and not fixed: with three contenders, C can read the owner pid of
A's lock, A finishes and its trap removes the lock, B takes the lock and writes its pid, then C finds A's pid
dead and removes B's live lock and takes its own. B and C then both run check-and-start. The same window
exists with a lock that is really stale.

### A running server older than this serve.py is replaced (2026-11-15, taskmaster 0.62.0)

Commit `f3c24a8a`. A start over a live server reused it, whatever copy of `serve.py` it had been started
from. A server from before this version answers 400 to a pick on a fourth, fifth or sixth frame and drops
the two fields a row gained, as unknown keys (both under serve.py's heading below), and the launcher could
not tell such a server from a current one. `serve.py` now carries a number, `SERVER_VERSION` (2), and
returns it as `"server"` from `GET /_feedback`.

- **The rule.** In its already-running branch the launcher asks the running server for its number, with a
  2 s timeout, at `127.0.0.1` and the running process's `--port`. It does not use the recorded URL: under
  `--lan` that is the LAN address, where `/_feedback` does not answer, being loopback-only. A lower number, a
  missing one or no answer: the server is stopped through the script's own stop path, and this `serve.py` is
  started on the old port with the old `--lan`. An equal number: reused. A higher number: left running, and
  the launcher prints that this copy's controls may be refused.
- **A frozen server.** One that survives its stop is exit 4, and the pid and URL files are kept. Without
  that guard a frozen server lost its record while it still held the port.
- **`--lan`.** Asked over an older loopback server, it still exits 5 before any restart. A plain start over
  an older LAN server restarts it in LAN mode; "Why it exists" above says such a start reuses the server,
  which now holds for one of the same or a higher number.
- **Measured**, as reported by the agent that made the commit, in that run on its machine. On the launcher
  before the change the harness read 71 passed, 7 failed. Twelve mutants, each a copy of the launcher with
  one deliberate change, and a harness case failed on every one. Once with the real old code: `git show`
  copies of the launcher and the server from commit `2df6ebcb`, started on a temporary docroot, and this
  checkout's launcher restarted that server on the same port.
- **Not tested.** A browser tab left open across a restart. A restart whose new server fails to start: that
  is exit 4 with no record of the old port. A `server` value that is not an integer.

- 2026-12-06 review (TM N20, not reproduced; taskmaster 0.66.1). The claim was an unquoted `$abs` in `ours()`'s case pattern breaking `--stop` and reuse for a docroot holding `[*?`. The `$abs` sits inside the double-quoted part of the pattern, so it matches literally; a docroot named `a[b]*?c` started, was reused and stopped. `preview.test.sh` now pins that.

### The failed start's kill under bash 3.2 (2026-12-08, 0.68.6)

- **Asked.** PR #350's review named the kill of a server that has not printed its `Serving` line within 5 s. bash 3.2 (macOS `/bin/bash`) writes `<pid> Terminated` on stderr for a background job a signal ended, which bash 5 does not for SIGTERM, and design-kit's twin launcher wrote it there (design-kit 0.24.6).
- **Seen** (2026-12-08, the `bash:3.2` image of `scripts/bash32-harnesses.sh`, against 0.68.5). Not reproduced as shipped: a serve.py that logs one line and sleeps gave exit 4 and stderr exactly `preview.sh: serve.py did not start on port <p>:` then that line, 3 runs of 3, as under bash 5. The cause is `take_lock`, which runs `trap 'exit 130' INT TERM HUP` before every start: bash 3.2 does not report a job ended by a signal the shell traps. With that trap cut out by sed, the line opened stderr in 3 runs of 3: `…/preview.sh: line 144: <pid> Terminated nohup python3 "$serve" --docroot "$abs" …`.
- **Fix.** The job is `disown`ed before the kill, so the line's absence no longer rests on a trap set for the lock. No fork or wait added; bash 5's output is unchanged.
- **Case.** `preview.test.sh` starts a serve.py that never says it is serving: exit 4, nothing on stdout, stderr exactly the launcher's two lines, no pid file, no server left; the first case to reach this kill. Under bash 3.2 it is green on 0.68.5 and 0.68.6 as shipped; with the trap removed, red on 0.68.5 (`92 passed, 1 failed`) and green on 0.68.6 (93 passed). Green under bash 5 on all of them. It takes the readiness loop's 5 s.
- **Standing.** What a caller sees (exit 4, the launcher's two lines on stderr, no pid file, no server left) is a gate: the case. The disown itself is recorded: today `take_lock`'s TERM trap hides the line, so no case fails if only the disown is reverted. The trap-removed runs above were made by hand and are not in the harness (PR #351 review M1, option (b)).
- **Not checked.** `end_server`'s kill (`--stop` and the restart path) ends a server an earlier run started, which is no job of this shell, so neither version reports it; no case pins that.

### The header names the three-contender lock break (2026-12-09, taskmaster 0.68.10)

Backlog H02 (SYNTHESIS §2b, marked UNSURE). The header's Misses named only "two starts that find a stale lock (owner killed -9) at the same moment can both take it"; the residual recorded above under "The race case's port" (C reads A's pid, A ends and its trap removes the lock, B takes it, C finds A dead and removes B's live lock) needs no kill. Reproduced before the header changed: `take_lock` as shipped, three and six contenders each holding the lock 50 ms, gave no overlap in 300 rounds of three and 400 of six (2026-12-09); the same function with 0.3 s between reading the owner and testing it gave 12 overlaps in 20 rounds of three, with every owner ending normally. So the window is real and narrow. The header line now names both; the code is unchanged, as the brief asked (WP13 rows are honesty rows).

## plugins/taskmaster/scripts/skills-stamp-lint.sh

### Header

The file keeps the CLI and the exit codes, which `--help` prints.

```text
skills-stamp-lint.sh — author-time lint for a task card's skill stamp: its
<skill name="…"/> elements, or the legacy `Skills to apply` bold line.

WHY: the stamp is what makes a framework/stack best-practice skill (laravel,
react, vue, …) reach the card's executor. If a card that touches FRAMEWORK source
is stamped "none detected", every downstream routing silently applies no skill —
the card is implemented framework-blind. This lint refuses that: a framework card
must name at least one skill.

It is deliberately NARROW — it fails ONLY for source extensions that unambiguously
have a best-practice plugin (.php/.blade.php/.vue/.jsx/.tsx). Generic .ts/.js/.py
cards are NOT forced (a "none detected" there is defensible), so false positives
are avoided.
```

### The run record

```text
RUN RECORD. The lint is a gate when it runs, and nothing observed that it ran —
a card set could reach execution with none of the linters invoked and every check in
the repo green. `record_run` appends one line per invocation beside the card; the
reader is hooks/card-lint-observe.sh. Written on BOTH outcomes: the record says the
lint ran and what it said, never that the card is good.
```

### Two card shapes

```text
Two card shapes: role-tagged <skill name="…"/> elements (taskmaster ≥0.45.0, one
per line, `name="none"` is the explicit no-skill stamp) and the legacy
**Skills to apply:** bold label. Tagged first; the value is the comma-joined names.
```

### sibling_plugin

```text
The sibling plugin shipping skills/<name>/SKILL.md, printed by name; status 1 when none.
A second argument narrows the search to that one plugin. Two layouts: a source checkout
keeps plugins side by side (plugins/<p>/), the installed cache one level deeper
(<marketplace>/<p>/<version>/), where `../*` lists this plugin's own versions. A
cached-but-disabled plugin still counts.
```

### The reachability probe

```text
Reachability probe (WARN-only, never blocks): a stamp proves a skill is NAMED,
not that its plugin is installed — a named-but-absent skill executes the card
framework-blind while the lint reads green. Probe the sibling plugin dirs for
each stamped skill's SKILL.md and warn on stderr when none carries it; a qualified
plugin:skill stamp is probed in that plugin alone. Exit stays 0: cross-marketplace
and project-local skills are legitimate. The root is CLAUDE_PLUGIN_ROOT, else this
script's own plugin: the probe used to need the variable, which the Bash tool's
environment does not carry (checked 2026-10-15), so it never ran where task-cards
runs the lint. A "none" stamp is not probed.
```

### The shadow probe

```text
Shadow probe (WARN-only, never blocks): a bare stamp resolves to a same-named PROJECT
skill before a plugin's. Laravel Boost writes .claude/skills/laravel-best-practices
(and its own inertia/tailwind skills) into a repo; one 61-card run stamped bare names,
and its workers read the Boost copies dozens of times and the marketplace skills almost
never. Warn when <project>/.claude/skills/<name>/SKILL.md exists and a marketplace plugin
ships that name, or the name is a known Boost twin, and print the qualified stamp. The
project is the card's git toplevel, else CLAUDE_PROJECT_DIR, else the working directory.
Not caught: a shadow from ~/.claude/skills, and Boost twins missing from the case below.
```

- 2026-12-06 review (TM N14; taskmaster 0.66.1). The framework-source scan read the whole card, so a `.php` file named only under `<must-not>` (a file the card must not touch) demanded a skill stamp. The `<must-not>` block is now left out of the scanned text. Residual: a framework file named in `<verify>` or prose still counts, and a legacy bold-label card has no `<must-not>` to skip.

- 2026-12-06 post-merge review of #330 (taskmaster 0.66.3). `tagged` found `<skill>` only at column 0, so an indented, stamped card failed with "card has no <skill> element" although `card-shape-lint.sh` accepts the indented tag; it now allows leading whitespace. Not fixed (low): the N14 block of `skills-stamp-lint.test.sh` replaces its EXIT trap twice and leaks two temp files per run.

- 2026-12-08 (taskmaster 0.68.4): `printf "$files" | grep -Eiq` under pipefail passed a framework card stamped none when the card ran past a pipe buffer; the test reads a process substitution. Story: § taskmaster 0.68.4: the pipefail race in the lints.

- 2026-12-08 (taskmaster 0.68.5; review B1 on PR #349 and the coordinator's review of it). A card whose `<skill>` lines carry no `name="…"` (`<skill>laravel</skill>`, `<skill/>`, a single-quoted name) made `grep -Eo 'name="[^"]*"'` match nothing, and `set -e` ended the lint with exit 1. `lint-on-write.sh` read that as clean through 0.68.4, and as a crash from 0.68.5, whose hint says not to edit the file. On a legacy `**Verify:**` card card-shape stops at its NOTE, so that crash was the only feedback, while the fix is in the file. A nameless stamp now reads as an empty stamp (`|| line=""`), as an empty `**Skills to apply:**` value always has: a framework card draws `framework-card-no-skill`, any other card passes. Not `missing-stamp`: that rule's own text is "no `<skill>` element and no **Skills to apply:** line", and here the element is present. Cases: two in `skills-stamp-lint.test.sh` (both exit 1 on 0.68.4's lint), and "a legacy card's nameless <skill>" in `lint-on-write.test.sh`. Residual: a nameless stamp on a legacy card that touches no framework file still passes with nothing said (card-shape checks `name=` only inside a `<card>`).

- 2026-12-08 (taskmaster 0.68.7). `LC_ALL=C`: in a UTF-8 locale GNU grep dropped a `<file>` line holding a Latin-1 byte, so a framework card stamped `none` passed (case red on 0.68.6). The harness's later `trap … EXIT` lines replaced its first and leaked eight temp files a run (R330-L3); one trap now names them all, and run records go to a temp `CC_CARDLINT_DIR` instead of `$TMPDIR` (checked by running it with an empty `TMPDIR`: 8 files and `.lint-records` left before, none after).

## plugins/taskmaster/scripts/spec-ledger-lint.sh

### Header

The file keeps the check list (without the glosses below), the CLI and the exit codes, which `--help` prints.

```text
spec-ledger-lint.sh — author-time gate for grill's core rule: "no spec while
the ambiguity ledger holds an UNKNOWN row" (skills/grill/SKILL.md). The spec
must embed its final ledger, and that ledger must be fully converged.

LIMITATION (honest scope, same class as verify-teeth-lint):
  This lint proves the spec CARRIES a converged ledger table — it cannot prove
  the interrogation really happened or that the rows are truthful. It converts
  "silently skip convergence" into "must actively fabricate a resolved ledger",
  and makes the final ledger a reviewable audit artifact inside the spec.
```

### The no-source and no-criteria glosses

```text
                  a dash, a "?"). grill promises "decisions (CLEAR rows with sources)";
                  a blank source is a settled claim nothing can be traced back to.
                  LENIENT BY DESIGN: a table with no Source column at all is an
                  accepted header variant, so its last cell is the status token and
                  the check passes. It catches the dropped source, not the absent column.
  no-criteria   : spec has no `## Success criteria` section. coverage-check and
                  spec-redteam both key off that exact heading, so a spec without it
                  degrades both into silent no-ops rather than failing loudly.
```

### The run record

```text
RUN RECORD. The lint is a gate when it runs, and nothing observed that it ran —
a card set could reach execution with none of the three invoked and every check in
the repo green. `record_run` appends one line per invocation beside the card; the
reader is hooks/card-lint-observe.sh. Written on BOTH outcomes: the record says the
lint ran and what it said, never that the card is good.
```

### The ledger section and its data rows

```text
Extract the ledger section: from the `## Ambiguity ledger` heading (any level,
optional "(final)") to the next `## ` heading or EOF.
```

```text
Data rows: pipe-table rows minus the header row and the |---| separator.
Header forms accepted: "Question"-style and grill's canonical "Item"-style
(`| # | Item | Current understanding | Status | Source |`), case-insensitive.
```

- 2026-12-06 review (TM N10, N13; taskmaster 0.66.1). The header filter dropped any row whose first cell began "Item" or "Question", so a row `| Item catalog sync | … | UNKNOWN |` with no number column passed; the heading match was case-sensitive; status words matched anywhere in the row, so an UNKNOWN in a question cell blocked a CLEAR row and a CLEAR in a question cell hid a missing status. Now the header is the row above the `|---|` separator, the heading is matched case-insensitively and the status is read from the cell under the header named Status. Residual: a table with no Status header is read whole-row, as before.

- 2026-12-06 post-merge review of #330 (taskmaster 0.66.3). The status cell was found by splitting the row on every `|`, so an escaped `\|` or a `||` in inline code shifted the columns: a resolved row failed `no-status`, and a shifted cell could hide an UNKNOWN. An escaped pipe and any pipe inside a backtick span are masked before the split (`card-set-lint.sh` masks `\|` only; backtick spans are masked here), and a row with more cells than the header (a stray pipe) is read whole: a CLEAR or ASSUMED anywhere passes it, an UNKNOWN anywhere blocks it. A row with fewer cells reads its Status cell. Residual: an odd number of backticks in a row masks the rest of it.

- 2026-12-07 round-2 review of #335 (taskmaster 0.67.0). The short-row case locked in a hole: a CLEAR row that dropped its Source cell passed, because `no-source` read the row's last cell, which was then the Status cell. The no-source pass now gets the header's cell count and treats a row with fewer cells as having no Source; it also strips the row's leading pipe before counting, as the Status pass does. Case: `spec-ledger-lint.test.sh` "a short CLEAR row … lacks its Source cell" (exit 0 before, 2 after). Residual: Source is assumed to be the last column; a row that dropped a middle cell is read as missing its Source. A stray-pipe row is still read whole (the review's low, not fixed).

- 2026-12-08 (taskmaster 0.68.4): the header awk's `exit` and four `head -1` reads under `set -euo pipefail` made a long ledger or invariants table exit 141, which lint-on-write reads as clean; the awk keeps a flag and each first line is `${v%%$'\n'*}`. The header read (`read … <<< "$(…)"`) failed where no temp file could be written (bash 3.2 to 5.0) and exited 1; it is a plain assignment split by expansion (round 2). Story: § taskmaster 0.68.4: the pipefail race in the lints.

- 2026-12-08 (taskmaster 0.68.7). The `Detail:` line is read under `LC_ALL=C`: in a UTF-8 locale GNU grep dropped a `Detail:` line holding a Latin-1 byte, so a good spec drew `bad-detail: 'Detail:' is ''` (case red on 0.68.6). Round 2 (PR #354's review, high CONFIRMED by a refuter): the first draft exported `LC_ALL=C` for the whole lint, which turns gawk's `[[:alnum:]]` ASCII-only, so a ledger row whose Source is Cyrillic (`| 1 | Округление | CLEAR | пользователь |`) drew `no-source` (and a Cyrillic `None:` reason or Writer/Invariant cell `invariants-shape`) where 0.68.6 passed it. Only the `Detail:` read (grep and sed) runs under `LC_ALL=C` now; the awk tables keep the caller's locale. A Cyrillic-cell case runs where awk classes UTF-8 letters (gawk under C.UTF-8; mawk and BWK awk read bytes, where such a cell failed before this change too, and the case prints SKIP). The harness comment on the race case says lint-on-write read exit 141 as clean before 0.68.5 (L349-4), not that it does. Residual (#338 round-2 low, refuted to low and now named in the header): a ledger holding a second, narrower table with its own Source column has its rows read against the first table's header, so a short row draws `no-source`; grill writes one table.

- 2026-12-10 (taskmaster 0.68.22, backlog P21: WP20, Q3). `amendment-form`, a NOTE, reads the lines under an exact `## Amendments` heading. A NOTE and not a FAIL: the section is written during a run, often by hand, and a spec that converted before must convert after. lint-on-write drops NOTE lines, so on write nothing shows it. It reads as bytes (`LC_ALL=C`), since its patterns are ASCII and a Latin-1 byte in a line is not its business. Misses: a date that is no day, a card number that names no card, an amendment nobody wrote.

## plugins/taskmaster/scripts/theme-axis-check.py

### Module docstring

The docstring's first line is kept; the rest, as it stood:

```text
A theme-axis pass (aesthetic / density / type family) is only honest if the
CONTENT is identical across frames and only the token preset differs. This
extracts each frame's `.vd-content` inner HTML and diffs every frame against
the first. The per-frame preset lives in the shell's `SLOT: custom-css` style
block, OUTSIDE `.vd-content`, so it is stripped by construction.

WHY A FILE AND NOT A HEREDOC. It shipped pasted into
skills/visual-decisions/references/shell-authoring.md, where its 1.5 KB was
counted against the plugin's on-invoke prose corpus (pc_plugin_corpus,
scripts/plugin-corpus-baseline.json) every time an author read the reference —
and a reader had to paste it correctly to run it. Executable code belongs in
scripts/; the reference now cites this path.

Usage:
    python3 theme-axis-check.py taskmaster-docs/mockups/<file>.html

Exit codes:
    0  every frame's .vd-content is byte-identical (honest theme-axis pass)
    1  a frame differs — the pass is varying content as well as tokens
    2  usage error / unreadable file

LIMITATION: proves the CONTENT matched, never that the token preset is a
single axis. "One axis per pass" stays author judgment.
```

### convert_charrefs

```text
convert_charrefs defaults to True: entities resolve into handle_data,
so a frame differing only by &mdash; vs &ndash; still shows up as a diff.
```

- 2026-12-06 review (TM C9, H12; taskmaster 0.66.1). The docstring called this a "machine gate" while nothing invokes it; `shell-authoring.md` already said "gate when you run it". The docstring now says run by hand. Not done: wiring it into `preview-check.sh` for theme-axis passes, or deleting it (TM C9's two options) — the owner pick on the preview stack (TM-Q1) decides which.

## plugins/taskmaster/scripts/verify-teeth-lint.sh

- 2026-12-23: `for w in "npm run dev" "npm test" …; do grep -qF "$w" README.md || …; done` was refused as bare-suite-pass. The words are cut only when every one is quoted and the loop body opens with a `grep` whose pattern is the loop variable; `sh -c "$w"` keeps them, and so does `grep -q x "$f"`, where they are files. `card_verify_paths` in `card-read.sh` cuts the same words for `card-paths-lint.sh`.

### Header

The file keeps the reason-code list (without the glosses below), the CLI and the exit codes, which `--help` prints.

```text
verify-teeth-lint.sh — author-time DENYLIST lint for taskmaster Verify lines.

LIMITATION (this is a DENYLIST, not a completeness guarantee):
  This lint blocks only KNOWN-WEAK *SYNTACTIC* forms of a Verify line. It does
  NOT — and cannot — detect an empty test suite, a tautological/vacuous
  assertion, or whether a named test actually exercises the target behavior.
  Those are RUNTIME gates (B1 empty-suite / B3b semantic teeth) enforced
  elsewhere. A line that PASSES this lint is only "not obviously toothless",
  never "proven to have teeth".
```

### compile-only: the project-references caveat

```text
                    PROJECT-REFERENCES CAVEAT: on a root tsconfig of
                    `"files": []` + `"references"` (Vite React-TS scaffold,
                    most monorepos) `tsc --noEmit` is not merely weak, it is
                    VACUOUS — tsc gets zero files and exits 0 having checked
                    nothing. `tsc -b` is the check that runs. Printed as a
                    non-blocking NOTE (below), never as a block: this lint
                    reads line text and cannot know which config a build uses.
```

### migration-run-only

```text
                    check is that it ran. Proves the DDL parsed, not that the schema
                    is right. Blocked separately from bare-suite-pass because a
                    migration runner is not a test runner.
```

### bare-suite-pass: the JVM/.NET half and the residual

```text
                    THE JVM/.NET HALF WAS BLIND UNTIL 2026-09-22: the alternation
                    required a literal `mvn test` / `gradle test`, so `./gradlew test`,
                    `mvn -q test` and `dotnet test` all passed as if they named a test,
                    and card-lint-record.sh then recorded "teeth OK" for them.
                    RESIDUAL: the build-tool names (gradle/gradlew/mvn/mvnw) are matched
                    as bare commands, so a non-test invocation used as a whole Verify
                    line (`mvn package`) is also called bare-suite-pass. That reason
                    misnames it; the verdict — a build command proves nothing about
                    behavior — is still right, and widening beats staying silent.
```

### ui-static-only: the measurement, the warn and the residual

```text
                    MEASURED 2026-09-25 (a session review, UI cards): card 39 verified with
                    `npm run types:check && npm run check && grep -c 'data-test="…"' <tsx>`,
                    this lint exited 0 on it, and the UI shipped with no browser check.
                    WHY A WARN, NOT A BLOCK: the lint reads line text and cannot know whether
                    the repo HAS a JS or browser test runner. That run's repo had none, so a
                    static line plus the card's <walk> line (the orchestrator's walk at group
                    close) was the best a card there could carry. The message says whether
                    the card has a <walk> line.
                    RESIDUAL: the static-command list is a closed heuristic. A script named
                    like a runner (`npm run test:types`) reads as a runner and is not warned;
                    an unlisted static tool reads as behavioral and is not warned either.
                    Legacy **Verify:** cards carry no <file> elements and are never checked.
```

### The run record

```text
RUN RECORD. The lint is a gate when it runs, and nothing observed that it ran —
a card set could reach execution with none of the linters invoked and every check in
the repo green. `record_run` appends one line per invocation beside the card; the
reader is hooks/card-lint-observe.sh. Written on BOTH outcomes: the record says the
lint ran and what it said, never that the card is good.
```

### Two card shapes

```text
Two card shapes: the role-tagged <verify>…</verify> element (taskmaster ≥0.45.0,
one line by card-shape-lint's rule) and the legacy **Verify:** bold label.
Tagged first; a card carrying both is linted on the element.
```

### The jest-matcher list

```text
NOTE: the jest-matcher alternative is a CLOSED prefix list, not `\.to[a-z]+` — the
old wildcard also matched ordinary methods (`.toString`, `.toLowerCase`, `.toFixed`,
`.toJSON`), letting a bare `require(...).toString()` masquerade as an assertion.
```

### 1) always-true

```text
1) always-true — an unconditional pass neuters whatever precedes it. The
   trailing boundary is ANY non-word char (or end), so a following `;`, `)`,
   or closing quote cannot smuggle it past the lint
   (`cmd || true;`, `(cmd || true)`, `bash -c "npm test || true"`). Both the
   `true` command and the `:` no-op builtin count as an always-true tail.
```

### 2) existence-only

```text
2) existence-only — proves a path exists, as the whole check. Covers the
   `test -f/-e/-d` command form AND the `[ -f ... ]` bracket form (both are just
   a stat, never a behavior check) unless combined with a real assertion (&&/grep).
```

### 3a) the project-references NOTE

```text
3a) project-references NOTE — advisory, never changes the exit code. `tsc
    --noEmit` against a root of `"files": []` + `"references"` type-checks ZERO
    files and exits 0, so the line is vacuous rather than merely weak; that
    shape ships with the Vite React-TS scaffold and most monorepos. Detection
    is a cheap heuristic on the CURRENT directory's tsconfig.json — the lint
    grades line text and cannot know which config a build really uses, so this
    informs the author and blocks nothing. Fires before the block below so a
    compile-only line carries the reason it is worse than it looks.
```

### 6) migration-run-only

```text
6) migration-run-only — a migration command whose whole check is that it ran.
Distinct from bare-suite-pass: a migration runner is not a test runner, so the
suite-pass reason would misname it. "The migration applied" proves the DDL parsed
and nothing about whether the resulting schema is correct; the honest verify is a
round-trip assertion against the migrated database.
```

### 7) ui-static-only

```text
7) ui-static-only — WARN, never a block (the header says why). The card edits or
   creates a UI component/view, and every segment of the line is static.
```

- 2026-12-06 review (TM I2 N1–N5, taskmaster-1; taskmaster 0.66.1). Six lines passed that carry no assertion: `docker compose exec -T app php artisan test` (`has()` folds case, so `-T` read as `-t`), `pytest -k x || exit 0` (always-true knew only `true` and `:`), `bun test` (closed runner list), `go test ./internal/observability/...` (clause word `observ` matched inside a path), `node -e "require('./lib'); process.exit(0)"` (`process.exit` counted as an assertion) and `test -f dist/a.js && tsc --noEmit` (a bare `&&` counted as a guard). Fixes: short selector flags read case-sensitively; `|| exit 0`, `; exit 0`, `|| return 0` and `|| echo …` without a later nonzero exit are always-true; the runner list gained bun, deno, nx, turbo, rake, rails, mix, swift, flutter, dart, make test, tox, nox, behat, phpspec, codecept, playwright test, cypress run; clause words are read outside path-like tokens; only a nonzero `process.exit(<n>)` or `process.exitCode = <n>` asserts; a guard is a real command segment (not another existence, compile or setup segment). Residual: the runner list is still closed (header says so), and `|| echo` followed by a nonzero exit is read as a handled failure. Not done: flipping to "require positive evidence" (TM I2's optional step) — a question for the user.

- 2026-12-06 post-merge review of #330 (taskmaster 0.66.3). The 0.66.1 guard accepted any segment after `|` or `||`: `tsc --noEmit | tee build.log`, `go build ./... 2>&1 | tee build.log`, `test -f dist/a.js || npm run build` and `ls dist | head` passed, although `tee` exits 0 and a `||` fallback runs only on failure. Now a segment guards only when joined by `&&` or `;`; no member of a pipeline guards (the status is the last member's, and `| grep -q` only ever rescued a weak line); a `||` segment never does, and a `(`/`{` group opened right after `||` stays a fallback to its closing bracket, so `|| { echo x; exit 1; }` guards nothing; `exit`, `return` and `false` are no guard either. Also: the runners added in 0.66.1 got selectors (`--spec`, `.cy.`, `.feature`, `Spec.php`, `Cest`/`Cept` read case-sensitively, `--name`/`--plain-name`, `make test-x` and `nox -s x` unless a `-_.:` part of x is a suite word or a number: all, unit, tests, coverage, race, 3.12); the name after `-e` may start in any case when a quoted name closes before any `=` (`rspec -e "Refund rounds half up"`; `-e CI=true`, `-e "APP_ENV=testing"` stay env flags), and a flag after the first pipe is read as the downstream command's; only `process.exit(0)` and `process.exit()` are exempt as an assertion, so a computed exit code asserts. Residual: `| jq -e`, `| diff` and `| xargs` are not pipe guards; `pytest -k test_false_positive || echo skipped` still passes the always-true exemption for any `false` in the line (low, not fixed); `pytest -k invoice; echo done` and `docker exec -t … npm test` are the pre-existing holes the review listed.

- 2026-12-07 round-2 review of #335 (taskmaster 0.67.0, commit 3f088fa7). 0.66.3 over-corrected: `tsc --noEmit && curl -s localhost:3000/health | grep -q ok` and `ls dist && node check.js | grep -q ok` FAILed although the pipeline exits with grep's status; `npm ci | tail -1 && pytest -k refund` and `rspec -e "refund|credit"` FAILed because the flag line was cut at the first pipe, quoted text and later segments included. Now a pipeline guards when it opens in an `&&`/`;` context, its first member is a real command and its last is grep, egrep, fgrep or rg (the tokenizer emits that first member again as kind G); a pipeline inside a `||` fallback still guards nothing. The flag line drops each `| …` only up to the next `&&`, `||` or `;`, and a pipe inside quotes is no pipe. `make test-<x>` / `nox -s <x>`: an area or tool word (api, web, db, mypy, typecheck, ruff, docs, build, py312 …) makes the target a suite unless another part names a test, so `nox -s mypy` and `make test-api` FAIL and `make test-api-refund` passes. A `|| { npm run build && node check.js; }` case now needs the group tracking (it passed with it; a mutant that never opens the group turns it red). Measured: 9 new cases FAILed before the fix (7 here, 1 spec-ledger, 1 goal-ledger), then an eighth here, the `;` flag-line case, added after its mutant survived (it FAILs at ae9ca4e2 too: 10 in all); mutants for the group, the pipe guard, its context, the `;` reset of the flag line and the area list each turned a case red. Residual: the area and suite lists are closed, so an unlisted suite name reads as a named test; `yes | npx jest -t x` still reads only the left of the pipe; `|&` and `-e "a >= 10"` stay as listed in the review.

- 2026-12-07 third round on #338 (taskmaster 0.67.0, the commit after d2a47076). The round-2 review (and the coordinator's probe) found the second round too loose in three ways. (1) The flag line kept every segment after a pipe's next `&&`/`;`, so another command's flag named a suite whose status a pipe hides: `npm test 2>&1 | tee out.log && grep -e "Tests:" out.log` and `pytest | tee log && sort -k 2 log` exited 0 (ae9ca4e2 and master: 2). Selector flags are now read only in a segment (split on unquoted `&&`, `||`, `;`) that holds a runner_re match, cut at its first unquoted pipe; `npm ci | tail -1 && pytest -k refund` and `rspec -e "refund|credit"` still pass. (2) Any trailing grep guarded, so `… | grep -v "npm WARN"`, `… | grep -q .` and `! curl … | grep -q error` passed: G is not emitted for a `-v` (alone or in a flag cluster) or `--invert-match`, a match-anything pattern (`.`, `.*`, `^`, `$`, `""`; a quoted one is kept as a bare dot before quotes are dropped), or a pipeline opened with `!`. `grep -c` still guards (it exits 1 on no match). (3) Only the first member was tested, so `tsc --noEmit && echo '{…}' | node check.js | grep -q ok` FAILed: an `echo` or `printf` head now hands over to the next member. Measured: 8 new cases FAILed before the fix (R11 ×2, R12 ×5, R13); 7 mutants (no runner filter, -v allowed, dot allowed, ! allowed, no echo hand-over, no quoted-dot mapping, no cut at the pipe) each turned a case red. Residual: a grep whose pattern only ever matches the command's own banner still guards (the lint cannot read patterns for meaning); `cat file | grep` guards as before.

- 2026-12-08 (taskmaster 0.68.4): the selector test piped every runner segment into `grep -Eq`, so a long Verify line naming `-k` first drew bare-suite-pass under pipefail; it and `has`, `hascs`, `has_np` read process substitutions, and two `head -1` reads are first-line expansions. Story: § taskmaster 0.68.4: the pipefail race in the lints.

- 2026-12-08 (taskmaster 0.68.7; the 12-08 backlog's P04a rows and the #338 round-3 review's mediums and lows).
  - **always-true** gains a closing `; echo …` (R330-d2: `pytest -k invoice; echo done` exits with echo's 0) and a named runner piped into anything but a grep that can fail (LINT-3: `pytest -k refund | tail -5`, `… | tee out.log`, `… | grep -v WARN`; the pipeline exits with its last member). The pipe rule runs after bare-suite-pass, so a bare runner keeps that reason (R11's asserts stand), and a line naming `pipefail` or `PIPESTATUS` keeps the status itself. The `|| echo` exemption reads `false`, `exit N` or `return N` only as a command after `;` or `&&` outside quotes (R330-L1: a test named `test_false_refund` or a message "is false" exempted it).
  - **Selectors** are read from the runner on (R330-d3: `docker exec -t app npm test` named a test with docker's `-t`), tox and nox own their flags up to `--` (`tox -e py311` picks an environment), and a token ending in `.<ext>` is no runner (round-3 medium: `pytest | tee pytest.log && sort pytest.log -k 2`).
  - **The pipe guard** (round-3 lows) parses grep's words: options up to `--`, an option's argument skipped (`-e -f -A -B -C -m -d -D`; rg's `-g -t -T -M -j -r`), `-v`, `--invert…` and grep's `-L` invert; a match-anything pattern is empty, `.`, `.*`, `.+`, `^`, `$`, `^.*$` and their kin (`^$` can fail), and under `-x` only the `.*` forms; `$'…'` opening a word reads as `'…'`. An echo or printf head hands over only to a member that is no pass-through filter (cat, tee, sed, tr, head, tail, sort, uniq, cut, wc, awk, jq, a grep).
  - **empty-verify** (L349-7b): `<verify></verify>` was a usage error (exit 3), silent on write, so a card no command can check passed; it is a FAIL in `--card` mode now. A card with no element yet stays usage.
  - **`LC_ALL=C`**: in a UTF-8 locale GNU grep dropped a `<verify>` line holding a Latin-1 byte, so the card read as having none (exit 3).
  - A migration checked by a bare `DESCRIBE` or `select 1` stays migration-run-only (round-3 low, refuted to low: such a query asserts nothing about columns); R22 pins it with a named-test twin.
  - Measured: 30 new cases red on 0.68.6's lint (rows R11, R15-R21, R23, R24, two R25 twins and four R26 rows: weak rows and false-FAIL twins); three mutants that survived the first draft (no file-name reading in the flag line, no `-x` rule, no option-argument skip) each gained a case and turn it red; so do the no-`--`, no-ANSI-C, no-pipefail-exemption, no-empty-verify and no-locale mutants. Residual: a runner or pipe inside a quoted string (`bash -c "…"`); a pipefail set outside the line; the match-anything and pass-through lists are closed; `yes | npx jest -t x` still reads only the left of the pipe for flags.
  - Round 2 (PR #354's review; every high CONFIRMED by a fresh refuter and reproduced by running). The first draft's pipe rule blocked lines with teeth: a pipe into `jq -e`, an awk that exits or a script; a pipeline inside `$(…)` that a `[` then tests; `… | tee out.txt && grep -q "1 passed" out.txt`; an env-prefixed or path-qualified grep (`LC_ALL=C grep`, `/usr/bin/grep`); and the closing-echo rule fired after `set -e` or `|| exit 1`. And qline dropped `'…'` before `"…"`, so `-t "doesn't crash" && grep -Eq 'a|b' …` exposed a quoted pipe. Now the pipe rule is a denylist like the rest of the lint: it fires only when the last member is a pass-through filter (cat, tee, head, tail, sort, uniq, cut, sed, tr, wc and kin) or a grep that cannot fail, outside `$(…)` and backticks, and not when a later `&&` or `;` segment ends in a grep that can fail. qline is one quote-aware awk pass (an unclosed quote is kept as written). The command word skips `VAR=val`, `command` and `env` and takes a path's basename; zgrep and ggrep count; a long option that takes a value (`--max-count 1`) skips it. `element` starts at 0, so an exported `element` cannot turn an empty `--line` into empty-verify. Thirteen R25 rows pin those lines; mutants restoring any one of them turn a row red. Reviewer A added four: the file-name mask hid a runner run by its script path (`node --experimental-vm-modules node_modules/jest/bin/jest.js -t refund` exited 2, CONFIRMED), so the mask (`mask_file_tokens`) keeps script extensions (.js .ts .sh .py .php .phar …) and rule 5's trigger reads the masked line too, which also clears a pre-existing false FAIL on `… > jest.log && grep -q ok jest.log`; a `{ …; }` or `( … )` group is one pipeline member, so `{ pytest -k refund; } | tail -5` is caught; a line break is a `;` unless the line ends in `|`, `&&`, `||` or a backslash, for the pipe rule and the closing echo; the pipefail exemption reads `-o pipefail` or `PIPESTATUS[`, not the word anywhere (a test named `test_pipefail_exit`). Its `-L` medium did not hold on GNU grep 3.12: `printf 'x\n' | grep -L ok` exits 0 and a matching input exits 1, an inverted status, so `-L` stays with `!` as no guard. R26 pins these. Residual: a `sed` that exits nonzero (`q1`) is read as pass-through; a later grep on the saved output counts even when its pattern only matches a banner; the line is still split by three hand-written readers (real_segment, the flag line, the pipe rule), a question in this PR's report.
  - Round 3 (the coordinator's independent review of #354, 2026-12-08; a high it reproduced: each line exited 0 on master and 2 on round 2). The closing-echo rule fired after a failure exit: `pytest -k refund || { echo FAIL; exit 1; }; echo PASS`, `if ! pytest -k refund; then exit 1; fi; echo ok`, and on an echo inside `$(…)` (`[ $(pytest -k x >/dev/null; echo $?) -eq 0 ]`). It now reads `qtop` (the joined line with substitutions read as S) and stands down after any `exit N`, `return N` or `false` in command position, or `set -e` / `set -o errexit` / `bash -e`, matched case-sensitively and only as options (`set -E` is errtrace; a test named `test_errexit` is no errexit). `pytest -k refund; echo done` alone stays always-true, a decision: nothing stops the line, so it exits with echo's 0. The pipe rule's later guard is any `&&` or `;` segment that checks something, not only a grep: its last member is no pass-through filter and no grep that cannot fail, and a one-member segment is no setup word (`ls`, `test -f`, `echo`, `cd`, …); so `| tee r.json && jq -e … r.json`, `&& diff …`, `&& test -s …` and `&& node check.js out.txt` pass, `&& cat out.txt` does not. `^.$` can fail (one-character lines only). The file-token mask strips quotes and a closing `;)"'|&` before reading the extension, so `> jest.log;` and `> "jest.log"` name no runner. The header names the pipefail-outside-the-line case as a false FAIL and the setup-word list as closed; the verify-teeth SKILL.md fix table gains `empty-verify` and the pipe and closing-echo forms. R27: 12 rows red on round 2's lint (d2c99f97), 4 twins pin the boundary.

## plugins/taskmaster/skills/visual-decisions/SKILL.md § count rule

### Why 3 by default, up to 5, never more than 6 (2026-11-15, taskmaster 0.62.0)

The count rule is the skill's line on how many frames, alternative designs shown side by side on one mockup
page, a layout or creative pass may hold: "3 directions by default, up to 5, floor 2, never more than 6". It
replaced a cap of three in commit `8295f05c`. **The numbers are a judgment that matches what other tools ship,
not a measured optimum.** The repository owner decided on 2026-11-15, on research run on 2026-11-14.

**What the old cap rested on.** One sentence in the skill's list of failures, with no source: `More than 3
variants — choice overload produces "whichever", not a decision.`

**How far to trust the findings.** The research sent ten claims to one refuter each; `confirmed` was its label
for a claim whose refuter found no counter-evidence. No claim reached it: nine came back contested on a detail
and were corrected, and the tenth passed its refuter and was demoted on a format failure. Details that went to
no refuter are unconfirmed, among those used here Banani, Superdesign and Hanoch. Read every finding as Medium
confidence at best. The report, `.cc-artifacts/ultra-deep-research/ai-design-variant-presentation-2026-11-14.md`,
is gitignored scratch; the URLs are what lasts.

**Tools and agent skills mostly default to 3 and top out at 4 or 5** (Medium: each number has one origin, the
vendor's own page).
- Google Stitch's SDK, `variantCount` 1 to 5, default 3: <https://github.com/google-labs-code/stitch-sdk>
- emilkowalski's `prototype` skill, "Default 3 variants; up to 5" and "More than 5 dilutes the comparison":
  <https://raw.githubusercontent.com/emilkowalski/skills/main/skills/prototype/SKILL.md>
- superpowers' visual companion, "2-4 options max per screen", no default stated:
  <https://raw.githubusercontent.com/obra/superpowers/main/skills/brainstorming/visual-companion.md>
- Superdesign, 1 to 4 iterations: <https://superdesign.dev/docs/features/canvas/branch.md>
- Banani, "up to 5 screen variations": <https://www.banani.co/product/text-to-ui-generator>
- One skill goes higher and contradicts itself. gstack's `design-shotgun` says "default 3, up to 8", limits a
  batch to 7 in the same file and in its code, and advertises "4-6" in its README: nominal 8, effective 7.
  <https://raw.githubusercontent.com/garrytan/gstack/main/design-shotgun/SKILL.md>,
  <https://raw.githubusercontent.com/garrytan/gstack/main/design/src/variants.ts>

**Neither meta-analysis of choice overload locates a threshold at three** (Medium: primary texts read; their
data sets overlap, so the two are not independent). Choice overload is the claim that more options make a
choice worse. The literature mostly compares about 6 options with 24 to 30, and applying it to design options
is the report's extrapolation; the report leaves open whether the effect exists at all.
- Scheibehenne, Greifeneder and Todd (2010): a mean effect of "virtually zero" (D = 0.02) over 63 conditions.
  Five used a small set of three, and four of those five favoured the larger set.
  <https://www.scheibehenne.de/ScheibehenneGreifenederTodd2010.pdf>
- Chernev, Böckenholt and Goodman (2015): set size has a significant effect once four moderators (complexity,
  task difficulty, preference uncertainty, goal) are modelled, with no significant trend as the larger set
  grows.
  <https://chernev.com/wp-content/uploads/2017/02/ChoiceOverload_JCP_2015.pdf>

**Two findings cut the other way** (Medium: neither is about glancing at mockups).
- Nielsen Norman Group: "Each test participant can test 2 or 3 versions. Any more and users get fatigued and
  can't articulate the differences." That is about people using each version in a test; the same page says to
  create "a minimum of 3" designs. <https://www.nngroup.com/articles/parallel-and-iterative-design/>
- Hanoch et al. (2009): comprehension was better with 3 Medicare drug plans than with 10 or 20; nothing in
  between was tested. <https://pmc.ncbi.nlm.nih.gov/articles/PMC2739022>

**The page's shape has no first-party precedent**, meaning none in a vendor's own pages (Medium: a negative
search, three candidate pages unreadable). A switcher is a header control whose options restyle every frame at
once; page-wide switchers over several generated layouts were not found. Nearest: Figma's variable modes,
applied frame by frame. <https://help.figma.com/hc/en-us/articles/15343816063383-Modes-for-variables>

**What each number rests on, and what is left.**
- Raising the cap: nothing found defends three. Default 3, up to 5: the most common numbers above. Never more
  than 6: only gstack's effective 7 as precedent.
- Open: no study was found of how many mockups a person can compare side by side. The report names a small
  within-subjects test of 3 against 5 frames as what would settle it for this page; this change did not run it.
- Deferred, as two briefs in gitignored `.cc-artifacts/taskmaster/followups/`: "Follow-up brief: request
  buttons on the mockup page" and "Follow-up brief: binding the picked look, and the `/ui-ux:theme` page".

- 2026-12-06 review (TM C4, N19; taskmaster 0.66.1). The unpinned `npx serve` fallback rung fetched code at run time and served the page unisolated, undoing 0.65.0's isolation; it is deleted here and from ui-ux's shadcn-theming copy, and `preview.test.sh` fails if either returns. The "byte-level" claim between `preview-toolbar.html` and ui-ux's `theme-shell.html` was false (the bar's colours differ by design, a dark scheme); both comments now say what is shared, and `preview.test.sh` pins the bar markup, the 375/768 width rules and the `data-vd-vw` contract.

## plugins/taskmaster/skills/visual-decisions/assets/frame.js

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Review fixes (2026-11-30, taskmaster 0.65.0)

Request ids start at random in each document (M1): they restarted at 1, so a late `res` meant for the document before matched a request of the new one (`stale_id`). A `clear()` and the items set after it go in one `store` message (M3; `store_batch`). Each document draws a random 16-hex `doc` and sends it in `ready`, in every `req` and in its `pong` to the `ping` the viewer sends at each frame load (N1, N2), so the viewer tells the document now in the frame from the one before it (`stale_res`, `reload_asks`, `parked_next`). Storage is mirrored at most every 125 ms an area, where it was 100 ms: 8 messages a second an area, so an unload's flush of both still fits in the viewer's 20 a second (`flush_pace`, which a copy mirroring every 100 ms failed at "every 110 ms", relayed from batch F5a's log). The cases' runs and mutants: § plugins/taskmaster/scripts/__tests__/viewer.test.sh, Review fixes.

## plugins/taskmaster/skills/visual-decisions/assets/isolate.py

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Why it exists (2026-11-29, taskmaster 0.65.0)

It holds the Host rule, real-path containment, the page test, content-URL signing (22 characters of HMAC-SHA256 under 32 random bytes made per process and never written), every policy string, the client's injection and a page's title and icon. It is a cut-down copy of design-kit's `scripts/isolate.py`, never imported from there: taskmaster installs without design-kit, and the TWIN gate (`pc_twin_files` in `scripts/lib/plugin-checks.sh`) needs a byte identity the two copies do not share. serve.py loads it by path from its own folder, never by `import isolate`, because `preview.sh` reads serve.py's `SERVER_VERSION` through `runpy.run_path`, which puts serve.py's folder on no import path.

## plugins/taskmaster/skills/visual-decisions/assets/serve.py

The module docstring is what `--help` prints (argparse's description) and is unchanged; the two-line header above it is new.

### The ledger excludes per-purpose files

```text
The ledger is the dated-pass history ONLY. A per-purpose file is a live
destination, not a past pass of current.html, so offering it as a restorable
version would let one click overwrite the decision page with the theme page.
```

### The restore header

```text
Restore is the one state-changing route, so it demands a header no
cross-origin <form> can set. That forces a CORS preflight, which this server
never answers, so a page on another localhost PORT cannot drive it — the
Host/Origin check alone would let it through, since every port shares the
hostname `localhost`.
```

### The landing and gallery branches

```text
--- ADDITIVE landing/gallery branches ------------------------------
Synthesized session-map and gallery pages. Both are STATIC snapshots:
no SSE and no auto-reload script is injected, and the /events lane
plus the per-purpose-file model (basename filter) stay untouched. A
user-authored index.html always wins. Delete these two branches (and
the serve_landing / serve_gallery / _gallery_captions helpers) to
revert '/' and '/gallery/' to today's stock autoindex.
```

```text
--- end ADDITIVE ---------------------------------------------------
Ledger lane: the dated passes already on disk, as data, so an open
preview can offer them as versions instead of making the user read
the landing map and retype a filename.
```

### The helper region markers

```text
--- ADDITIVE helpers: synthesized static pages (no SSE/reload) ---------
```

```text
--- end ADDITIVE helpers ----------------------------------------------
```

The `_esc` and `_urlenc` docstrings each opened with `ADDITIVE helper:`, naming this region; the prefix went with the markers, the rest of each docstring stays.

### The basename check

```text
Reject anything that is not a plain basename BEFORE touching the
filesystem: Path('a/../b').name would quietly launder a traversal.
```

### No explicit broadcast

```text
No explicit broadcast: the watcher sees current.html's new mtime
and pushes the reload down the same lane every other edit uses.
```

### The gallery scan

```text
Scoped to gallery/ only (not the whole docroot) — same scan_mtimes
helper, just rooted one level down to avoid O(whole-tree) I/O per hit.
```


### Private paths, LAN key, time limits (2026-11-12, taskmaster 0.57.0)

Inventory that triggered it: `taskmaster-docs/research/2026-11-12-preview-server-gaps.md` (gitignored)
found this server served dotfiles and directory listings and had no harness, while design-kit's
server refused both and had one. The harness, `plugins/taskmaster/scripts/__tests__/serve.test.sh`,
was written first and passed on 0.56.1 (35 cases); each change below added cases that failed on the
code before it.

- **Dot names and listings (404).** `is_private()` rejects a request path with any dot-prefixed
  segment; `list_directory()` returns 404. The check splits the raw path the way
  `SimpleHTTPRequestHandler.translate_path` does, because `urlsplit('//.env')` reads `.env` as a host
  and returns an empty path, which would have let `//.env` through. `scan_mtimes()` skips dot names
  too, so the session map, `/_versions.json`, `/_restore` and the event stream never name a dot file:
  before this, `/_restore` would copy a `.private.html` over `current.html` and so publish it. Red on
  0.56.1's server: 29 cases (`/.env` 200, `/sub/` listing 200, the landing listing `.private.html`, the stream
  carrying `.preview.log`).
- **Time limits.** `--lan` exits after `PREVIEW_LAN_MINUTES` (default 60, design-kit's figure); every
  mode exits after `PREVIEW_IDLE_MINUTES` (default 240) with no completed request and no open event
  stream. 240 follows superpowers' 4-hour idle default named in the inventory. An open tab keeps its
  stream open, so a forgotten tab keeps the server up until the tab closes; that is the intent.
  Red on the server with the dot rule in and no limits yet: 7 cases.
- **LAN key.** Before this, `--lan` relaxed the Origin/Host check for every route, `/_restore`
  included: a peer on the network could restore with just the header (red case "remote restore with
  a valid key", 200 before this change). Now a non-loopback peer needs the key, `/_restore` needs a loopback
  peer and a local Origin/Host in every mode, and the key is compared with `hmac.compare_digest`.
  The key is `secrets.token_urlsafe(24)` in `.preview.key` (0600) so a restart keeps the URL; delete
  the file to rotate it. Red on the server with the dot rule and limits in: 20 cases.

What the harness exercises end to end and what only as a unit: the remote-peer cases run against the
machine's own non-loopback address (the peer is then that address, not 127.0.0.1) and skip, printing
SKIP, on a machine with none; `peer_is_loopback`, `lan_access` and `clean_location` are also imported
and tested directly, which covers IPv6 and IPv4-mapped peers no harness request produces.

Residuals, not tested: the cookie is scoped to the host, not the port, so another server on the same
address receives it; the key crosses the network in plain HTTP and stays in the history of the device
that opened the URL; the first cut answered a keyed URL with a 303, and the design-kit twin measured in Chrome the same
day that a keyed link followed from another site then got 403 (the browser withholds a
SameSite=Strict cookie on that redirect), so the grant is a 200 page with a meta refresh; that page
was checked with curl only on this server, not in a browser; a symlink in the docroot is followed
out of it (checked by hand on 2026-11-12, not in the harness).

### Review fixes (2026-11-12, still 0.57.0)

- **Restore from this machine under `--lan`.** `.preview.url` holds the network URL. A page opened from it on this machine reaches the server from the LAN address, so Restore (loopback peer and local Host only) answers 403. serve.py now also prints `On this machine: http://127.0.0.1:<port>/`. Red: `FAIL LAN: loopback URL printed`.
- **A key file that is not UTF-8.** `load_or_create_key` caught `OSError` only, so `UnicodeDecodeError` escaped after the port was bound. Red: `FAIL non-UTF-8 key file: serve.py did not start: … UnicodeDecodeError`.
- **A symlinked key file.** It was read, truncated and chmod-ed through the link. Red: `FAIL symlinked key file: still a symlink`, `… its target was changed: 0o600`, `FAIL dangling key symlink: serve.py created the symlink's target`. Now as design-kit's: an `O_NOFOLLOW|O_NONBLOCK` open whose `fstat` must say regular file, else unlink and create `O_EXCL|O_NOFOLLOW` at 0600. The key is loaded before the port is bound; an error there exits 1.
- **403s and the idle clock.** `handle()` touched the clock after every connection, key-gate 403s included; now only a connection whose request `lan_gate` admitted does. Red: `FAIL LAN: idle clock: 403s from a peer without the key kept the server from its idle exit`.
- **Restore is a rename.** It copied over `current.html` in place, so a kill mid-copy left it truncated. It now copies to a `mkstemp` file `.restore-*.tmp` (dot-named: never served, never pushed), gives it `current.html`'s mode and `os.replace`s it. The kill itself is not reproduced; the harness pins the mechanism: a new inode and no dot file left. Red: `FAIL restore is a rename: current.html was written in place (same inode)`. Residual: a kill mid-copy leaves the temp file.

### Feedback route and the shell's controls (2026-11-13, taskmaster 0.58.0)

- **The route.** `POST /_feedback` appends one row to `.feedback.jsonl`; its guards are `/_restore`'s
  (loopback peer in every mode, a local Host and Origin, a header no cross-origin form can set) plus
  design-kit's `/_decision` body rule (1 to 8192 bytes, a JSON object). Every field is clamped and
  unknown keys dropped; a pick needs a variant A to C (A to F since 0.62.0, see the 2026-11-15 entry below)
  and a note non-blank text, else 400. `GET
  /_feedback?page=` is loopback-only too, so a device on the LAN never sees controls whose post would get
  403. The file is dot-named, so the M1 rule already answers 404 for it and the watcher never names it.
  Red before the route: 32 cases (`FAIL feedback pick: want 200, got 404`); 134 passed after.
  A 33rd case, added at review, posts a 400-digit integer in a rect: `math.isfinite` raised `OverflowError`
  and the handler died (`FAIL feedback huge numbers: want 200 and a zeroed rect, got 000`); an integer
  beyond 10^9 now reads as 0, and 135 pass.
- **The lock.** Each append holds an `flock` on `.feedback.lock`, which `scripts/preview-feedback.sh` also
  takes before it replaces the file; the red case is under that script's heading. Both files are opened
  with `O_NOFOLLOW`. Without `fcntl` (Windows) appends and rewrites go unlocked.
- **The shell.** A third script block probes `GET /_feedback?page=<this page>` and adds the controls only
  when it answers with JSON; `?static=1` skips the probe. Pick and Note per variant, a "Point & note" toggle
  (Alt+Shift+P) with a fixed overlay as the hover outline and the arrow keys plus Enter as the keyboard
  path, a note box anchored to the element, Escape to cancel, and a Notes list with status and reply. The
  selector is built from an id unique in the document, one short `data-*` attribute, the tag and
  `:nth-of-type` when siblings share a tag, rooted at `#vd-<letter> > .vd-content`, and checked to resolve
  to the element (else a tag and `:nth-of-type` chain). Context: viewport, `<theme> <scheme>` (since 0.62.0
  `<palette or "baseline"> <scheme>`), the
  width, compare mode and direction, each frame's shown data-state, and a five-entry ring of
  `console.error` calls and window `error` events.
- **Browser run (Playwright Chromium 1248, headless, a private instance, 2026-11-13).** On a two-variant page
  served through `preview.sh`: Pick on B wrote a pick row and the button showed "Picked" (also after reload);
  the picker on B's "Pay now" wrote a note whose selector resolves to that button, with variant B, the
  viewport and the theme; the content's element boxes were identical with the picker on and off; the
  keyboard path (shortcut, arrows, Enter, Escape) opened and cancelled the box with nothing posted and focus
  back on the toggle; a per-variant note carried tablet width, the dark scheme and a console error;
  `reply` on two notes showed "addressed" and "dismissed" with their replies after reload; `wait` in the
  background returned the pick row about one second after a browser click. On `python3 -m http.server` and
  with `?static=1` the controls were absent and no script error was logged; Chrome logs a network line for
  each 404, 3 with this shell (`/_versions.json`, `/events`, `/_feedback`) against 2 with the previous one.
- **A defect the browser run found.** A pointer resting outside the variants reset the arrow-key target when
  the page scrolled (Chrome fires mouseover after a scroll), so Enter picked nothing. A mouseover now moves
  the target only onto a pickable element.

Residuals: any script on a served page can post a pick or note; note text is unverified; console errors
thrown before the shell's script runs are missed; `python3 -m http.server` serves `.feedback.jsonl` (200,
measured) on that rung. Standing of the shell's part: recorded; no harness runs a browser. (True on that
date. Since 0.62.0 `scripts/__tests__/shell-controls.test.sh` drives these controls in a headless browser;
see shell.html's heading below.)

### Review fixes (2026-11-13, still 0.58.0)

Harness cases added first and run red against the unfixed server (5 of 140 failed), then fixed:

- **A lone surrogate.** The pages cut text at 200 or 300 UTF-16 units, through an emoji, and posted the
  half; `json.dumps(ensure_ascii=False).encode()` raised `UnicodeEncodeError`, which `except OSError` did
  not catch, and the request got no response. Every stored string now goes through `_clean`
  (`encode("utf-8", "replace")`), so the half reads `?`. Red: `FAIL feedback lone surrogate: want 200 and
  each lone surrogate stored as ?, got 000`. The body parse also catches `RecursionError` as 400. On this
  machine's Python 3.14, 8 KiB of `[` is a plain decode error (400 before and after), and 4096 closed levels
  parse fine, so that half of the finding was not reproduced here; it is a guard for older Pythons.
- **Numbers** clamp to ±10^7 instead of 0 for a large integer and pass-through for a large float, and NaN or
  Infinity reads as 0. Red: `FAIL feedback huge numbers: … "w": -1e+308, "h": 1e+308 … "h": 3000000000.0`.
- **A pick** keeps `text: ""` and `anchor: null`: the page shows neither, and `wait` would hand them to the
  agent. Red: `FAIL feedback pick drops text and anchor`.
- **A size cap.** A page script looping posts could fill the disk. An append that would take
  `.feedback.jsonl` past 2 MiB writes nothing and answers 507 with a JSON reason. Red: `FAIL feedback file
  full: want 507 and a JSON reason naming the cap, got 200`.

The shell's page script, run in a private Playwright Chromium (build 1248) before and after on a shell
page served by this server. Before: `console.error('boom', o)` with `o = Object.create(null)` threw
`Cannot convert object to primitive value` into the page; a span whose first `data-*` value held a newline
made `querySelectorAll` throw after the picker turned off, so no note box opened and the hover outline
stayed; an element text and a console entry crossing the cut inside an emoji posted strings ending in a
lone `\ud83d`. After: no throw, the entry reads `boom [object Object]`; the box opened and the selector
`#vd-a > .vd-content > span[data-note="line1\a line2"]` resolved to the element; both strings ended in the
whole emoji (201 and 301 UTF-16 units). The value is now `CSS.escape`d and the query guarded.

### Render-check routes (2026-11-13, taskmaster 0.59.0)

- **Routes.** `GET /_check.js` (this folder's `check.js`) and `GET /_axe.js` (`vendor/axe-core/axe.min.js`)
  are read from disk per request and served to loopback only, so a LAN device never runs a check. `POST
  /_check` takes `/_feedback`'s guards and 8192-byte cap with its own `X-Preview-Check` header; the page must
  name an existing `.html` file inside the docroot with no dot segment, and the width must be a number from 1
  to 10^7, else 400. Findings are clamped (selector 300, text 120, detail 400 characters), check ids other
  than E1 to E5 dropped, at most 60 kept, the rest counted in `dropped`.
- **The record.** One file per page and width, `.checks/<page>-<sha1 prefix>/<width>.json`, written through a
  dot temp file and a rename, so a reader never sees half of one. It carries the page's sha256 when posted;
  `GET /_checks?page=` counts only records whose hash matches the file now, so an edited page reads "not
  checked" (`stale: true`). The folder and its parent must be real directories, not symlinks; a post that
  would take the folder's JSON past 2 MiB writes nothing and gets 507.
- **The event.** A stored record streams `event: checked` with the page path; the shell's reload client
  turns it into a badge refresh without a reload. Stream items became `(event, data)` pairs for it; `change`
  is unchanged.
- Residual: any script on a served page can post findings for any page in the docroot, and the badge counts
  them. Harness: `scripts/__tests__/preview-check.test.sh` (accept, the clamp, five rejects, never served,
  stale), and `serve.test.sh` still passes unchanged (140).

### Render-check routes removed (2026-11-13, taskmaster 0.59.0 review)

`GET /_check.js`, `GET /_axe.js` and `POST /_check` are gone: the check runs in an isolated world that preview-check.sh drives and which writes the records, so no route lets a page plant or overwrite one. `GET /_checks` stays and reads those records. The "checked" event the post used to stream now comes from the watcher: a changed `.checks/<folder>/run.json`, which preview-check.sh writes last, streams `checked` with the page it names. A page key with a control character (a NUL made `Path.resolve()` raise `ValueError`, and the connection dropped with no answer) is no page: 404 with the JSON error. Red: `FAIL checks, a NUL in the page: want 404, got 000`, `FAIL no route takes findings: POST /_check answered {"recorded": true, "findings": 0}`.

### Six letters, pass and look on a row, the repeated pick, a server number (2026-11-15, taskmaster 0.62.0)

The shell (its own heading below) came to draw up to six frames, a frame being one of the alternative
designs a page shows side by side, and to restyle them from three switchers, header controls with named
options for palette, style and type; the active option of each is the page's look. The server stored picks
for three letters, and knew neither the look nor the pass, the numbered round of frames a pick belongs to.
Four commits. Every number in this entry is as reported by the agent that made the commit, in that run on
its machine; none was measured again when the entry was written.

- **Letters A to F, `pass`, `switchers`** (commit `d7e59b6f`). `VARIANTS`, the letters a pick or a note may
  name, went from A, B and C to A through F. Each row gains `pass`, an integer 1 to 9 and otherwise null (a
  boolean and a float are null), and `switchers` with the keys palette, style and type. A name that is not 1
  to 24 ASCII letters, digits, spaces, hyphens or underscores is stored as null; a key not sent is left out;
  a value that is no object is stored empty. A row with neither field is still stored. On the server before
  the change the harness read 141 passed, 19 failed, the 19 being the new cases.
- **A repeat of an unread pick is dropped** (commit `2df6ebcb`), so that a double click stores one row. A
  pick equal in variant, pass and switchers to its page's newest pick is not appended while that newest pick
  is unread, meaning its status is `open` and it was never handed out; the post still answers 200, with the
  stored row's id. The comparison runs under the append's lock, and one harness case holds `.feedback.lock`
  for 1 s and posts two equal picks. Picks on A, B and A again store three rows. Misses: without `fcntl`
  nothing locks; an unread repeat at the 2 MiB cap answers 200, not 507, because the comparison runs before
  the size check; each pick post parses the whole file under the lock, and the cost near the cap was not
  measured (as first written; since the review fix of 2026-11-15 the comparison reads the file from its end
  and parses no line before the page's newest pick, and the cost was measured: see "The scheme as its own
  field" below); "notes are never dropped" has no case of its own.
- **`SERVER_VERSION = 2`** (commit `f3c24a8a`), returned as `"server"` by `GET /_feedback`, for
  `scripts/preview.sh` to compare with its own (that script's heading above). A server that returns no number
  counts as 1.
- **`context.theme` keeps 30 characters, not 16** (commit `6a12c30e`). The page posts `<palette or
  "baseline"> <light|dark>`, and a palette name may be 24 characters. On the old clip `Berry preserve dark`
  was stored as `Berry preserve d`. Residual: a palette name over 24 characters whose 30-character cut ends
  in "light" or "dark" yields that word as the scheme. (Since the review fix of 2026-11-15 that holds only
  for a row with no `context.scheme`: a row that has the field gives its scheme from there.)

### The scheme as its own field; the repeat pick read from the file's end (2026-11-15, taskmaster 0.62.0, after the range review)

Commit `c42c5c3b`, after a review of every 0.62.0 commit together. Every number in this entry is as reported
by the agent that made the commit, in that run on its machine; none was measured again when the entry was
written. A mutant is a copy of the code with one deliberate defect; it is caught when a harness case fails
on it.

- **`context.scheme`.** Until this change a row held the scheme, light or dark, only as the last word of
  `context.theme`. A row's context now has `scheme`, stored as `"light"` or `"dark"` and otherwise as null.
  `context.theme` is unchanged, and so is `SERVER_VERSION`, 2. `preview-feedback.sh shot` reads the field
  (that script's heading above). One mutant, any string kept as the scheme, was caught (178 passed, 1
  failed).
- **The repeat comparison reads the file from its end.** `unread_repeat` parsed every row of
  `.feedback.jsonl` on each pick post, under the append's lock. It now calls `newest_pick`, which reads the
  file in blocks of 64 KiB (`TAIL_BLOCK`) from the end and parses no line before the page's newest pick.
- **Measured** with the committing agent's own bench script (`python3 -I bench.py <serve.py> 21`) on a file
  of 3655 rows and 2,072,182 bytes: the median of 21 pick posts, one TCP connection each, 32 cores, Python
  3.14.4. With the page's newest pick four rows from the end and the post stored: 10.39 ms before, 0.49 ms
  after. The same with the repeat dropped: 11.27 ms before, 0.52 ms after. A page with no pick in the file:
  11.49 ms before, 11.57 ms after, so no gain. Parse calls on the unit case's file of 304 lines: 304 before,
  5 after.
- **One case got slower.** A single line of 2,097,133 bytes with no newline, in process, median of 9:
  1.70 ms before, 6.19 ms after. serve.py never writes such a line: a row is bounded by the 8 KiB body cap.
- **The same answer as a whole read** was shown, not proven: on 17 crafted files, each with 7 page names and
  with block sizes of 1, 2, 3, 7 and 64 bytes.
- **Red, then green.** The finished harness on the server before the change read 171 passed, 8 failed, 6 of
  the 8 being the scheme's cases. After it 179 pass, and no SKIP was printed.
- **Mutants of the walk from the end**, each caught: the remainder not carried across a block (178 passed,
  1 failed); a split on `\n` only (178 passed, 1 failed); the first line never yielded (176 passed, 3
  failed); stopping at the newest pick of any page (176 passed, 3 failed). Two more were seeded on the
  walk's first version only.
- **Residuals.** A page whose newest pick lies far back in the file, or that has none, still parses up to
  the whole file. A line that `json.loads` rejects with something other than `ValueError` (deep nesting)
  still kills the request thread; that is untested. `GET /_feedback?page=` still parses the whole file on
  each poll, with no lock; it was outside the finding. Windows was not run. A server started from this
  version's serve.py before this commit reports the same number, 2, so `preview.sh` reuses it, and it drops
  the field. A page copied from an older shell never posts the field.
- **Headers.** serve.py's header and `serve.test.sh`'s were not changed: neither names the scheme's clamp
  nor the end-of-file cases.

### The header before isolation, moved (2026-11-29, taskmaster 0.65.0)

The three lines below described the server before 0.65.0 and were moved when the isolation made two of their misses false: a page can no longer post a pick or a note, and a symlink is no longer followed out of the docroot.

```text
Never served (404): a dot-prefixed file or folder at any depth (the .preview.* state files included), a directory listing. --lan: a non-loopback peer needs the key (?key= once, then an HttpOnly SameSite=Strict cookie, 403 otherwise), /_restore, /_feedback and /_checks stay loopback-only (the loopback URL is printed too), the key file is never followed through a symlink, the server exits after PREVIEW_LAN_MINUTES (60).
Every mode exits after PREVIEW_IDLE_MINUTES (240) with no completed request that passed the key gate and no open event stream; 0 turns either limit off. Restore writes a dot temp file, then renames it over current.html. POST /_feedback (X-Preview-Feedback, local Host/Origin, 1..8192 bytes of a JSON pick or note; else 403/413/400) appends one clamped row (numbers to +-1e7, a lone surrogate as ?, a pass outside 1..9 or a refused look name as null) to .feedback.jsonl under a flock on .feedback.lock, 507 once that file would pass 2 MiB; a pick equal (letter, pass, look) to its page's newest pick while that one is unread appends nothing and answers 200 with that row's id; GET /_feedback?page= returns that page's rows and "server": SERVER_VERSION, which scripts/preview.sh compares with its own serve.py's to replace an older running server. Render check: no route serves check.js or takes findings (scripts/preview-check.sh runs it in an isolated world and writes .checks/<page>-<hash>/<width>.json itself); GET /_checks?page= counts those records while the page's bytes still match (a page key with a control character is no page: 404), and a new run.json there streams a "checked" event. Harnesses: plugins/taskmaster/scripts/__tests__/serve.test.sh, preview-check.test.sh.
Misses: a page served from here, third-party script included, can post a pick or a note, and note text is unverified; without fcntl nothing locks, so two equal picks posted together can both be stored; a deleted file (only changed or new paths are pushed); a ninth open stream (503); a symlink in the docroot is followed out of it; under --lan read routes skip the Origin/Host check and the key crosses the network in plain HTTP; the synthesized landing and gallery pages never reload; a kill mid-Restore leaves a .restore-*.tmp dot file behind.
```

### The header names three limits (2026-12-09, taskmaster 0.68.10)

Backlog H03 (SYNTHESIS §2b, marked UNSURE). Read against the code before the change: the LAN key's cookie is `Path=/; HttpOnly; SameSite=Strict` with no port, so any server on the same host gets it; `read_feedback`, which `GET /_feedback?page=` uses, parses the whole file on each poll and takes no lock; and it catches `ValueError` alone, so a line nested past Python's JSON depth raises `RecursionError` out of the request. Reproduced the last: a `.feedback.jsonl` line of 100,000 nested brackets, then that GET answered nothing (curl exit 52, empty reply) while a page on the same server answered 200 (2026-12-09). All three were in this derivation's residuals ("Private paths, LAN key, time limits" and "The scheme as its own field") and not in the header; its Misses line now names them, still three comment lines. The code is unchanged (a header-only row).

## plugins/taskmaster/skills/visual-decisions/assets/shell.html

The shell is the page every mockup pass is written into. What it did before 2026-11-15 is recorded under
serve.py's heading above ("Feedback route and the shell's controls") and under `preview-check.sh`'s.

### Six frames, a look, and controls that say what was stored (2026-11-15, taskmaster 0.62.0)

Until this version the shell drew up to three frames, a frame being one of the alternative designs shown
side by side, lettered by id, with a Theme toggle for the project's theme. Every number in this entry is as
reported by the agent that made the commit, in that run on its machine; none was measured again when the
entry was written. A mutant is a copy of the file with one deliberate defect; it is killed when a harness
case fails on it.

- **Frames A to F by position** (commit `f8eb36db`). A frame's letter is its place among the frames,
  whatever its id. Number keys move real keyboard focus to the frame. The title's buttons sit in one block in
  the order Focus, Replay, Pick, Note (commit `60a170aa`), each at least 24 px tall and wide (commit
  `e4341322`).
- **The pass number** (commit `0f7d14a5`). A pass is one round of frames shown for a decision, numbered on
  `<body data-vd-pass>`. Every post carries the number, and a frame reads Picked only for the newest pick of
  the page's own pass. Residual: the pass number is a pick's only identity, so a later decision that reuses
  `current.html` at the same pass number opens with the earlier decision's frame marked Picked.
- **The switcher row and its presets** (commit `f33723ca`). A switcher is a header control whose named
  options restyle every frame at once; there are three, Palette, Style and Type, and the active option of
  each is the look. The options are read from the rules an author writes in the `#vd-presets` style block. 17
  mutants killed.
- **The look is kept for the tab** (commit `55843f61`), in `sessionStorage` under the page's path plus its
  title, and only the controls a person changed are stored. 17 mutants killed.
- **One Look control under 600 px** (commit `28fbe99b`). The closed header on six frames at 375 by 800
  measured 304.7 px, 38.1% of the window's height (before: 388.7 px, 48.6%). It needs CSS `:has()`.
- **The project's theme is the palette option `Project`** (commit `0a28f9ed`); the Theme toggle is gone. For
  print, the shell re-inserts each palette's dark rule inside `@media screen` at load, so frames print in the
  light set; that needs the page's script to have run.
- **A refused post is said in words** (commit `f73ec2c0`): `Not recorded: the server answered <status>`
  under the title's buttons. (Since the review fix of 2026-11-15 the line carries the server's own sentence
  with the status where the server sends one, and a post with no answer in 10 s has a line of its own: the
  entry below.)
- **A shot's look and placement.** The `_palette`, `_style`, `_type`, `_scheme` and `_outline` parameters
  are described under `preview-feedback.sh`'s heading above.
- **The option-name rule is written three times**, in `serve.py`, `shell.html` and `check.js`, with nothing
  tying the copies together.
- **A harness that drives the shell live**, `scripts/__tests__/shell-controls.test.sh`: 112 cases at the end
  of the run (146 since the review fix of 2026-11-15, the entry below). It loads pages through `serve.py`
  without `?static=1`. A seventh live page in one tab never loads in headless Chrome, so it opens a fresh tab
  for each page. Without a browser it prints SKIP and exits 0, unless `PREVIEW_REQUIRE_BROWSER=1`: a green
  run on a machine with no browser says nothing about the shell. (CI's harness step exports that variable
  since commit `66306dfb`; the setting has not been exercised on a runner.) What it misses is listed in its
  own header.

### The scheme on a post, worded refusals, a tall header, switchers that wrap (2026-11-15, taskmaster 0.62.0, after the range review)

Commit `4bc19795`: seven changes that followed a review of every 0.62.0 commit together. Every number in
this entry is as reported by the agent that made the commit, in that run on its machine; none was measured
again when the entry was written. Nobody ran Firefox or Safari. A mutant is a copy of the file with one
deliberate defect; it is killed when a harness case fails on it.

- **Every post carries `context.scheme`**, `light` or `dark`: the scheme the frames are drawn in, so `light`
  while a palette with no dark set holds the page light. serve.py stores it as a field of its own (its
  heading above). Untested: a screenshot taken from a row the page itself posted.
- **"No dark set" is read by check.js's rule.** `lightOnly` used a list made once at load. It now reads the
  presets sheet at each call with the expression check.js uses: the top-level style rules plus the direct
  children of a block that is exactly `@media screen`. A dark rule an author wrote inside `@media screen` is
  not wrapped a second time. A harness case computes the rule again from the live sheet and compares it with
  the Scheme toggle on each page. Residual: a dark selector with its two attributes in the other order still
  reads as no dark set.
- **A post gives up after 10 s.** Each post carries `AbortSignal.timeout(10000)`, and the line then reads
  `Not recorded: no answer from the server in 10 s`. serve.py takes a post and then waits for its lock, so
  without a limit the control that sent it stayed as it was, with no message. The harness swaps the page's
  `AbortSignal.timeout` for one of 250 ms and asserts that 10000 was asked for; the stall is the real
  serve.py with `.feedback.lock` held. Residuals: a post the server finishes after the page gave up is
  stored, though the page said "Not recorded" (measured for a pick; that a note sent again would be stored
  twice is inferred, not measured); the reload of rows after a post has no limit; an answer that is not 2xx
  and whose body stalls reads "no answer".
- **A refusal carries the server's sentence.** The line reads `Not recorded: <error> (<status>)` when the
  answer's body is JSON with a non-blank string `error`: its first 200 code points, set as text. Otherwise
  it keeps the earlier form, `Not recorded: the server answered <status>`. serve.py's 403 and 413 are
  `send_error` HTML pages, so they keep that form. The cases answer from a stand-in server with sentences
  copied from serve.py, not from the real server's 507.
- **A header taller than half the window stops sticking** (WCAG 1.4.10 and 2.4.11). When
  `header.offsetHeight > innerHeight / 2` the script sets the class `vd-tall`;
  `@media screen { #vd-header.vd-tall { position: relative } }` unsticks the header, and `--vd-header-h`
  becomes `0px`. It is evaluated again on `resize` and by a ResizeObserver. Print's `position: fixed` is
  untouched. When the header unsticks while a control inside it has focus, that control is scrolled into
  view: with the plain fix the Look control ended at −2949 px on a page scrolled 3010 px.
- **The header's height, measured** on six frames (`look-6.html`), before the wrap change below. At 320 by
  480: closed 395 px (82%), open 517 px. At 375 by 800: closed 305 px (38.1%), open 427 px (53.4%), so
  opening Look on a phone unsticks the header. At 600 by 800: closed 217 px, open 339 px. At 1280 by 800:
  200 px (25%). At 1280 by 500: 200 px (40%). The threshold, with a 305 px header: a window 609 px tall
  unsticks it, 610 px leaves it stuck, and the answer is the same on animation frames 2 to 7. Residuals: such
  a window has no sticky header at all; a `?_outline` screenshot still clears a tall header's height; zoom
  itself was not driven, window sizes were; print has no case.
- **A look change that flips the match with the pick is said** (WCAG 4.1.3). When a change of look makes
  the active look stop matching the picked frame's, or match it again, one sentence naming the frame is
  written to the existing status region. Nothing is written at first render, with no pick, or when the match
  does not flip. Not tested: what a screen reader speaks.
- **Switchers wrap at 600 px and under** (WCAG 1.4.10; the 24 px floor of 2.5.8). Until this change the
  rule there was `overflow-x: auto`, a switcher scrolling sideways inside itself, and a page with four
  24-character names per kind was 714 px wide in a 320 px window. On that page now: 4 lines per switcher at
  320 and at 375, and 2, 3 and 2 lines at 600; an option is 28 px tall, 46 px when its name folds; the open
  header is 814 px at 320, 687 px at 375 and 455 px at 600. Residuals: above 600 px nothing changed (at
  601 px that page is 696 px wide; not measured on the shell before the change); a name with no break point
  folds in the middle of a word; the rules that change only how the wrapped row looks (the fill lines, the
  dropped start border) have no case and were checked by eye.
- **Harness.** `shell-controls.test.sh` went from 112 cases to 146: 35 added and 1 removed, "a switcher too
  wide for 375 scrolls inside itself". It runs in 15.6 s. The finished harness on the shell before the
  commit read 126 passed, 20 failed. Mutants were seeded by hand for each fix, and all were killed but one:
  a rule of the wrap change that only affects its look (no `flex-grow`; 146 passed, 0 failed).
- **Sizes.** shell.html went from 122,413 to 125,240 bytes, and from 2763 to 2798 lines.
- **The render check on a page from the new shell.** Six frames with four palettes, four styles and four
  types, at 320, 375 and 1280: exit 1 with one E2 finding at 320 ("variant A is 284px wide in 278px", which
  is the harness fixture's own table and reads the same on the shell before the commit),
  `"states": 14, "states_not_run": 0`, 0.6 s.
- **Follow-ups, not done.** Nothing guards the fixture folder that this harness's `--emit` shares with
  `preview-check.test.sh`: pages named `dark-*.html` collided (201 passed, 4 failed) and were renamed
  `scheme-*.html`. An existing comment in shell.html holds two U+200B characters.

### Second pass: two thresholds for the header, and what the first fix round broke (2026-11-16, taskmaster 0.62.0, commit `2ea95beb`)

The first fix round made a header taller than half the window stop sticking. A review of that round found
the rule itself was a defect on a phone: `innerHeight` changes each time the URL bar slides in or out, so a
header near half the window stuck and unstuck at every change of scroll direction, and where a tapped
button keeps focus (Chrome and Firefox on Android) each flip to unstuck ran the follow-scroll and threw the
page to its top. Confirmed by a second reader from the code; no phone was used at any point.

- The header unsticks over 55% of the window's height and sticks again at 45% or less
  (`20 * height > (was ? 9 : 11) * innerHeight`); between the two it keeps its state, and a page that
  loads inside the band sticks. Under `?static=1` there is no kept state (55% only), so a screenshot is
  the picture a load at that size gives.
- The page follows a focused header control only when the header itself grew past the threshold (`Look`
  opened), never because the window changed size.
- Orchestrator's browser run on the exported commit (Chrome through Playwright, six frames, 375 px wide,
  header 282 px, a header button focused, page scrolled to 1800 px): window height 628 → 553 → 628 stayed
  stuck with `scrollY` 1800 throughout; 480 (59%) unstuck with `scrollY` still 1800; back to 553 (51%)
  stayed unstuck. At 1280 by 800 the header was 187 px and stuck; a pick, and a look change after it,
  announced as before; console empty.
- A screenshot (`?_outline`) keeps 24 px above the outlined element when the header has stopped sticking,
  where it kept the whole header's height clear.
- The note box is held under the window's height (`max-block-size`, its own scroll) and moves up when a
  refusal makes it taller; a refusal with one long unbroken token wraps (WCAG 1.4.10).
- Where `AbortSignal.timeout` is missing (Chrome before 103, Firefox before 100, Safari before 16) a timer
  aborts the post at the same 10 s. Before this the call threw, a pick posted nothing and Send note stayed
  disabled.
- Harness, from the worker's commit message (its written report had not arrived when this was recorded):
  `shell-controls.test.sh` 146 → 157 cases, each refusal answer with its own status and a wait for the
  stub's post count, a 25-character option name; `preview-feedback.test.sh` 92 → 93, a 320 by 480 shot.
  The orchestrator checked the receipt (fresh at `2ea95be`), not the cases one by one.
- Not covered: a real phone; what happens between 45% and 55% on first load when the user expects no
  sticky header; `matches`, the module-level value the look-change announcement compares against, which a
  later `showPick()` call outside the observer would move (left as it is, recorded).

### body data-vd-answered (2026-12-10, taskmaster 0.68.13)

- **What.** A live page asks three things as it loads, `/_versions.json`, `/_feedback` and `/_checks`, and each answer can show header controls. Their row wraps, so the header grew 114 to 160 to 200 px on look-5.html at 1280 and everything under it moved, up to 86 px, about 100 ms after the load; on a slow machine much later. Nothing on the page said when that was over.
- **Cost.** A press aimed between the last two answers landed on something else: the Notes summary where the Berry option had been, or the frames' gap where Pick had been. That was CI's `kept_look` (12-09) and "the viewer's bar shows no Send pick button" (12-10).
- **Fix.** Each ask, answered or not, adds its name (`versions`, `feedback`, `checks`) to `body`'s `data-vd-answered`. What drives the page waits for all three.
- **Not chosen.** Holding the controls back until all three answered: one lost answer would hold Pick for the viewer's 10 s. Room kept for controls that may never come: empty space on a static page.
- **Residual.** The page still moves as it loads; a person who presses in that moment can hit the wrong control. Nothing is sent by it: the bar's 600 ms wait guards every send.

## plugins/taskmaster/skills/visual-decisions/assets/viewer.css

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Why it exists (2026-11-29, taskmaster 0.65.0)

Its colours from ink to accent are those of design-kit's viewer (`plugins/design-kit/scripts/viewer.css`, compared on 2026-11-29), light only.

## plugins/taskmaster/skills/visual-decisions/assets/viewer.js

Why the 0.65.0 isolation exists, the approach taken and the probe it rests on: § taskmaster 0.65.0: the preview isolation, above.

### Review fixes (2026-11-30, taskmaster 0.65.0)

What waits belongs to a document, not to a load (H2, then N1). The first fix dropped a held request at every load of the frame after its first, which also dropped the one a page asks for as it reloads itself, before its load event. Now each load sends a `ping`, the document names itself by its `doc` in its `pong` or `ready`, none within 500 ms is a document without the frame client, and only another document's request is dropped, the bar's buttons off until the document is known (`drop_left`, `send_after_leaving`, `reload_asks`, `parked_next`). A newer server reloads the tab even while a request waits, which is dropped; a post on its way finishes first (H7, D2; `newer_version`, `version_in_flight`). The bar shows a note whole to the 2,000 code points serve.py keeps, where it showed 500 (H4), escapes `preview-feedback.sh`'s whole set (H5) and every space but U+0020, with the count under it and the box in the Tab order while it overflows (N3, N7). One status region, in the page from load, says each line and Sent or Discarded (H9, N6, D1). A request refused for its shape or pace is answered 400 or 429 (M2), `ready` keeps its own 50 a second (N4), a repeated live line holds no press off (N9), and `timeLimit()` stands in for `AbortSignal.timeout` (H6). The cases' runs and mutants: § plugins/taskmaster/scripts/__tests__/viewer.test.sh, Review fixes.

### The focus taken back twice (2026-12-10, taskmaster 0.68.21)

- **What.** Chrome under load hands the keyboard focus back to the viewer's window just after the frame took it (0.65.0's fix, commit 1d523094). The fix acted only while the iframe was the viewer's active element, and gave the focus back with `contentWindow.focus()`, which clears the viewer's focused element. A second hand-back therefore found `<body>` active and was left alone: the page had no keys until a click. A click in the page after a press on the bar has the same effect: the viewer then has no focused element of its own, and `document.activeElement` reads the iframe only while the frame holds the focus.
- **Seen.** 1 red in 40 runs of the `keys` sequence, 4 at a time beside 6 busy loops on 6 CPUs; the focus and blur log of that run shows the real hand-back, the repair, then the test's own with `BODY` active. Two hand-backs in a row are red every time.
- **Fix.** The window's `blur` notes that the focus went to the frame (`inPage`); a hand-back with `<body>` active then returns it too. A `pointerdown` in the viewer clears the note, so a press on the bar's text keeps the focus and its text can be copied. `build()` clears it: focusing the new frame before its document is there left Chrome with no frame focused (28ad25b8's fault), 5 of one copy's first 6 loaded runs. After: 150 of 150, under 5 copies and 7 busy loops.
- **Not chosen.** `frame.blur(); frame.focus()` in place of `contentWindow.focus()`: it keeps the iframe the active element and passed 125 loaded runs, but misses the clicked page.

## plugins/taskmaster/skills/grill/SKILL.md

### Step 0: the scout became conditional (2026-12-10, taskmaster 0.68.25)

- **What.** Step 0 dispatched `context-scout` before every first question. It now reads the repo in the main thread and dispatches the scout only when that would take more than a handful of reads.
- **Why.** The "unhobbling agent harnesses" post reports a forced fact-finding specialist costing more where the lead repeated the lookups anyway. U1 case b tested it here (2026-12-10, Opus 5.5, one task, 10 runs per arm, no Bash): scout forced against the wording shipped here. Both arms passed 10 of 10, `grounded-defaults` included. The manipulation held: scout dispatched in 10 of 10 forced runs and 0 of 10 others. Cost not shown: forced arm cheaper in 4 of 10 pairs, p = 0.75, medians $3.232 against $2.757.
- **Limits.** One task in one small repository; the control passed at the ceiling, so the case can show a regression and never a gain. Runs were bimodal in both arms (4 of 20 stopped after round 1 to ask in plain text). Not measured: `/taskmaster:brainstorm`, a UI task, a large repository, and the sentence telling the main thread to gather reuse candidates, the visual surface and theme tokens in the scout's shapes, which was added after the run (the first two on review: the module map's Reuse column and brainstorm's staging read them). The judgment "more than a handful of reads" is agent-graded.
- **Not chosen.** Removing the agent: boosted runs dispatch it per recon lens (`skills/ultra/references/dispatch-tiers.md`), and mid-round lookups brief it in the background.

### Creative round (2026-12-21, taskmaster, unreleased)

The ten dimensions are engineering-generic, and Acme v1 asked nine questions with none on audience, look, references, art medium, voice or done (`plugins/taskmaster/hooks/intake.sh` above). A task that builds or redesigns a site, landing page, app, dashboard, screens or design system now adds one creative round before any technical pick, the intake set the hook names. Agent-graded in the skill; the hook's one send-back is the gate. Not measured: v1 never loaded the grill, so what the sentence adds over the hook alone is unknown; no plain-model probe ran. Body after the edit: 15,982 of 16,000 bytes.

## plugins/taskmaster/skills/coverage-check/SKILL.md

### The matrix is built inline (2026-12-18)

- **What.** The skill dispatched one read-only subagent with the spec path and the cards directory to build the `## Coverage` matrix, and fell back to an inline build only when no dispatch was possible. It now always builds the matrix in the main thread. The rule (both directions, PLACEMENT, drift, the resolution gate) and the outputs (`## Coverage` in `00-INDEX.md`, the `Recommended:` line, one ask) are unchanged. The fresh-eyes intent stays as a rule: read the spec and every card file from disk, end to end, before matching, never a summary or the memory of writing them (what the old headless fallback asked).
- **Why.** § plugins/taskmaster/evals: spec-redteam-seeded-holes and coverage-seeded-gaps, above (2026-12-10, plugin 0.68.15, Opus 5.5, CLI 2.1.341, 5 runs per arm, three judge votes each). coverage-seeded-gaps: with the plugin 5/5, every vote PASS, $0.320 and 58 s a run; without 5/5, every vote PASS, $0.148 and 32 s. Every with-arm run called the skill, then one Explore subagent. By hand (one reader, not blind), the control also named, in all five runs, two cards in one parallel group editing one controller and a partial no card puts on the page; no with-arm answer did. The 12-10 report asked whether to drop the subagent and keep the rule (backlog L387-Q1, Q2, recommended yes); the user's "do everything" of 2026-12-18 granted it.
- **Limits.** The runs compared the plugin against no plugin, never the subagent against an inline build: the $0.17 a run between the arms is the skill's load, the subagent and the card edit together, and the subagent's share was not separated. The control passes every run, so the case has no headroom and cannot show a loss from the cut either: the cut rests on a benefit nobody measured, not on a harm somebody did. An author re-reading its own cards in the same context is less blind than a subagent given two paths; nothing measures by how much. Not measured: the inline build on coverage-seeded-gaps.
- **Not chosen.** Dropping the skill as well: the 12-10 recommendation kept the rule, and a control that passes at the ceiling cannot tell a skill that helps from one that does not. spec-redteam keeps its `spec-adversary` subagent: it named all six planted holes in every with-arm run, the control four or five.


## plugins/taskmaster/commands/task.md

### Step 9's registration history (moved 2026-12-19, taskmaster 0.68.28)

Moved verbatim from step 9's "Run now" bullet, where it carried no rule for the model making the handoff (the rule, invoke `/task-runner:run` through the Skill tool, stays): "Since task-runner 0.47.0 every task-runner entry point registers the run (`active-run.json`, the `build` sentinel) through `scripts/register-run.sh`, so the skill route no longer skips registration, which once left the review observer, candor's completion clause and the closing gate silently off."

## plugins/taskmaster/commands/brainstorm.md

### Sources for blind drafting (moved 2026-12-19, taskmaster 0.68.28)

Moved verbatim from § Explore alternatives before committing, which keeps the rule and its one-line why: "(verbalized sampling, arXiv 2510.01171)" and "LLM ideas cluster across 22 models (arXiv 2501.19361) and fixate early (arXiv 2602.20408). Pooled solo ideation beat group ideation in 18 of 22 experiments (Diehl & Stroebe 1987). Debate beat "no criticism" rules (Nemeth et al. 2004)."

## plugins/taskmaster: prompt fault sweep (2026-12-19, taskmaster 0.68.28)

- **What.** Every command, agent, SKILL.md, the references a SKILL.md sends the model to, and the hook strings that reach the model were read in full and checked against the files they cite. The full list, file:line and fault class, is in the session's working notes (`.cc-artifacts/program-2026-12-19/prompt-sweep-taskmaster.md`, gitignored).
- **Why.** Faults found: `spec-redteam` (since 2026-08-31) and the README said the red-team runs before the plan check, while `commands/task.md` step 6 has run the plan check first since f4d46fa2 (2026-11-16), and the adversary's lens 2 attacks the `## Shared state & invariants` section that check writes. Grill and brainstorm told the model to WRITE the approaches marker by path, while approach-deliberation, which they say to follow, writes it only through `mark-deliberated.sh` ("never by hand"). `spec-redteam` and `coverage-check` said "bare options when headless" and then that the handoff waits, which read as a hang or a stop; the mockup consent, the real-component consent, the walkthrough and brainstorm's questions and approval named no path for a run with no user. spec-adversary's description said "never a fix" over an output whose every hole carries `fix:`. The grill named the Task tool, now the Agent tool. context-scout had one output shape (seven sections) for three dispatches (full scan, recon lens, one-question lookup).
- **Limits.** Prose only, apart from one deny string in `hooks/clarify-gate.sh`: no harness reads any of it, so each fix stands as agent-graded or recorded. No eval was run before or after. The headless paths follow the grill's existing headless fallback (take the named default, list it for veto) and, for holes, Goal mode's never-auto-accept rule; whether a headless model follows them is unmeasured.
- **Not chosen.** Rewording what was consistent. A string assertion for the clarify-gate text: it would test the sentence, not a behaviour. Editing the chassis messages in `.chassis.json`: they were checked and carry no fault.

## plugins/taskmaster: host names checked (2026-12-19, taskmaster 0.68.28)

Four names no local file confirmed, checked against the Claude Code docs (code.claude.com/docs, fetched 2026-12-19) and the installed CLI 2.1.353 (strings in its binary, ASCII and UTF-16):

- **`askUserQuestionTimeout`** (grill § Headless fallback): holds. settings-reference § `askUserQuestionTimeout`: "Let an unanswered AskUserQuestion dialog auto-continue after a period of idle time, submitting whatever options you had already selected"; values `60s`, `5m`, `10m`, `never`, default `never`; changelog 2.1.200 made it opt-in. The binary's timeout result reads "the user may be away from keyboard". No edit.
- **`budget.remaining()`** (ultra SKILL.md, dispatch-tiers § Fan-out cost): holds. Not in the public docs (workflows.md names no budget); the Workflow tool's own description in the 2.1.353 binary reads `budget: {total: number|null, spent(): number, remaining(): number}`, "the turn's token target from the user's '+500k'-style directive", `remaining()` "returns max(0, total - spent()), or Infinity if no target". dispatch-tiers now says where `budget.total` comes from.
- **`mcp__Claude_Browser__preview_start`** (visual-decisions real-components § Server lifecycle): holds. desktop.md lists `mcp__Claude_Browser` among Desktop's servers; the binary lists `preview_start` among the `host:claude_browser` tools and says "the Claude Desktop pane under mcp__Claude_Preview__* / mcp__Claude_Browser__* (both pane names are live during its rename rollout)", so the old spelling is named too. `preview_stop` appears in neither (0 hits in the binary), and "reuses one already running" and "its own instruction is to use it instead of Bash" are the Desktop tool's own text, which no local source carries: dropped. The stop step now names the pane's stop tool if listed, else the Dev servers menu (desktop § Preview your app).
- **CLI versions**: hold, per the docs changelog. 2.1.284, Ultracode became its own toggle that "no longer forces xhigh effort"; 2.1.285, background commands stop after their timeout, "default 30 min, max 2 h"; 2.1.288, that limit applies "only in unattended sessions (-p, Agent SDK, CI, cloud)"; 2.1.292, "Added an effort parameter to the Agent tool". The eval table's run versions (2.1.334, 2.1.341) are run records, not claims about the host, and were left as written.
- **Found on the way**: dispatch-tiers gave the workflow-size guideline's default as "keep one workflow under ~15 agents"; workflows § Set a size guideline: `medium` is "fewer than 10 agents", the default "or small when you're signed in on a Pro plan with Claude Code v2.1.271 or later". Fixed.
- **Re-checked for review R6 (2026-12-19)**, whose reviewer could run nothing. All hold. The size guideline: workflows.md's table (small fewer than 5, medium fewer than 10, default medium or small on Pro from 2.1.271), the changelog's 2.1.271 entry ("lowered the medium size guideline from 15 to 10 agents") and the binary's settings text ("small" aims for fewer than 5 agents, "medium" fewer than 10). `mcp__Claude_Preview__`: the binary's "both pane names are live during its rename rollout" and "the retiring Claude_Preview name". `budget.total`: the binary's Workflow description, stored UTF-16, "the turn's token target from the user's "+500k"-style directive"; no public docs page names it.

## plugins/taskmaster: review R6 fixes (2026-12-19, 0.68.28)

- **The not-approved design doc rule moved into the grill.** brainstorm.md's handoff carried it, and a later `/taskmaster:task <doc>` session loads task.md and the grill, never brainstorm. Step 0 now says it beside the overseer brief; brainstorm points there. The CHANGELOG had credited the grill with it already.
- **Two "no longer says" pins pointed at pages that never held the old text** (run-close.md, run-start.md, new in the task-runner split). They now search all of task-runner but its CHANGELOG; with the old Skipped: wording put back into run.md, the branch's pin passed and the new one fails.
- **Two pins added**, for the grill's rule and for approach-deliberation's headless hand-back inside a taskmaster round (approaches 0.14.9): each fails on the branch's text before the fix. They test the sentence, not the model.

## plugins/taskmaster/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. The grill shares `requirements-clarification` with the generated remind hook; the pair is blessed, not ordered, because the hook names the grill at prompt time and the grill runs after, never over it. /taskmaster:redteam yields to both spec-redteam and spec-adversary. The ultra skill row follows the ultra hook's for the reason plugin-craft-layer.md § plugins/craft-layer/lane.tsv gives.

taskmaster:intake (2026-12-21) shares `requirements-clarification` in `shape` with remind, blessed because both speak on one prompt (remind says when to ask, intake what), and yields to the grill, whose creative round owns the questions once it runs.

## plugins/taskmaster/.chassis.json

### expandRoot for ultra-task and ultra-goal (2026-12-19, 0.68.28)

Both directives named `skills/ultra/SKILL.md` relative to the plugin root, and ultra-task named `references/dispatch-tiers.md` relative to the skill. The model reads the directive in the user's project and resolved them there, where neither exists. The boost object now sets `"expandRoot": true` and writes `${CLAUDE_PLUGIN_ROOT}/skills/ultra/SKILL.md` and `${CLAUDE_PLUGIN_ROOT}/skills/ultra/references/dispatch-tiers.md`; the boost template's `cc_boost_root` puts the installed root in place of that token (`templates-and-blocks.md` § templates/boost-hook.sh.tmpl, "expandRoot"). `hooks/ultra.sh` was rendered by hand to what the template produces, and `generate.sh --check` names no drift for it. Standing: gate — `scripts/smoke/hook-guard-tests.sh` "taskmaster/hooks/ultra.sh [every skill file it cites resolves outside the plugin]" fires ultra-task, whose directive cites both files, and fails against the previous hook (run 2026-12-19); no case fires ultra-goal's, which cites only SKILL.md.
