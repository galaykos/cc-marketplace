# Changelog — design-kit

Consumer-facing changes only. Newest first.

## 0.26.2 — 2026-12-25

- Nothing changes when you use it: one test waited too little for the gallery to load on a slow machine. Standing: gate (`viewer.test.sh`).

## 0.26.1 — 2026-12-22

- **Artifacts get an improvement step.** For a page other people will see, Claude looks at it rendered and improves its weakest part, two rounds at most. Standing: recorded.
- Film review findings are checked against their frame before they are fixed. Standing: agent-graded.
- The motion and slides skills say how they differ from the built-in `/motion` and `/slides`. Plain wording instead of capitals and repeated rules. Standing: recorded.
- Reference pages with runnable commands say what `${CLAUDE_PLUGIN_ROOT}` stands for, since a page that is read does not expand it. Standing: recorded.

## 0.26.0 — 2026-12-21

- **`dk check --site <url>` checks a whole site in one run.** It crawls your dev server's same-origin pages (30 by default, or `--pages`), scrolls each through at 1440, 768 and 390 px, and fails on HTTP errors, console errors, same-origin 4xx/5xx, a missing or doubled h1, sideways scroll (naming the widest elements), broken links or #anchors, and axe WCAG 2.1 AA serious/critical. Each page gets one contact-sheet PNG with the widths side by side, so a check is one image per page rather than a screenshot per width; `report.json` and a failures-only summary land in `.cc-artifacts/design-kit/.checks/site-<ts>/`, which the preview server does not serve. Firefox and WebKit join when your project's Playwright has them. Exit 1 failures, 0 clean, 2 not fully measured (read the notes). It follows a first redirect only to the same host (http to https, bare to www) and stops with exit 2 on another host, such as a login page. Standing: gate for its own fixtures (`check.test.sh`).
- **A board opened as a file no longer loses your pick.** "Pick this" on a `file://` board said "Picked X" and sent nothing; it now copies the pick as a prompt and says to paste it into the session. Standing: gate (`board-file-pick.test.sh`).
- **/design-kit:design judges execution, not chrome.** Eyebrows, numbered markers, icon cards and arrow links are no longer defects by being present; a new rule asks for production value instead: hero art at render or photo fidelity, display type with stated size, weight and tracking, and real brand marks. Standing: agent-graded, from a small blind check (3 pairs) and one site comparison.

## 0.25.1 — 2026-12-20

- The plugin description says `/design-kit:design` draws 2 to 6 artboards, the range `--screens` takes; it said 3-5. Standing: recorded.

## 0.25.0 — 2026-12-19

- **/design-kit:design and /design-kit:slides offer Claude Code's own `/design` and `/slides` first**, where the session has them. Picking that option sends your brief, and whatever the host's skill uses from the session and the project, to claude.ai. The option says so, it is asked for every design and deck, and nothing is sent without it. The local board and deck are one option below, and carry "(Recommended)" when the project has a recorded `tokens.json`. The host's route is not mentioned with artifacts off, in a headless run, when you ask for a local result, when craft-layer's section decisions stage the board, when a skill of your own is named `design` or `slides`, or with a flag only the local builder reads (`--tokens`, `--theme`, `--pdf`, `--pptx`, an outline path). A design picked on claude.ai is recorded in `DECISIONS.md` with its link and can go on to `/design-kit:in-codebase`; older local picks still unread are settled first. A review deck of such a design uses a PNG you export, never another board's. Rules: `skills/design/references/host-route.md`. Standing: agent-graded; not yet run in a session with artifacts on.

## 0.24.12 — 2026-12-19

- **Every skill says what to do headless.** Under `-p` or with no TTY there is no AskUserQuestion, and the seven skills asked anyway. Each now names its headless path: nothing shared, published, downloaded or written into the project tree, and a stop that says what is needed where a question had no safe default. Design, artifact and slides start no `notes --wait`, since nobody can send a note there, and in-codebase's plan-only run reads a pick without `--consume`, so the render that follows still finds it. Run interactively, a `notes --wait` that comes back empty after its 600 s is started again at most twice, not for as long as the page is open; what arrives later is counted at the user's next message. Standing: gate for the words (`dk.test.sh`); following them is agent-graded.
- **/design-kit:design takes `--tokens FILE`.** Its hint offered `--theme FILE`, a flag the board builder does not have: typed, it was dropped; passed to `dk board`, it failed.
- **/design-kit:system matches what dk.sh does.** It writes four files (`components.json` too), its default output sits under the shell's working directory, and dk.sh adds `.cc-artifacts/design-kit/` to `.gitignore` itself (the skill said never to). The step 2 dry run is named as its one direct script call.
- **/design-kit:slides builds through `dk slides` only.** It built the deck twice, once without the workshop record. A `pick` row from `notes --wait` is left to the board flow, and "exactly one title" is no longer claimed as checked: only a missing title is. The outline reference and the rules table now say the same about remote content: a link to `https://`, `http://` or `//` fails the build, and so does an image inside a line of text, which is read as a link; an image on its own line whose path is a URL is skipped with a warning. `deck-build.test.sh` proves all four failing forms. Standing: gate for the link refusal.
- **/design-kit:motion records at the frame's size.** The recorder command carries `--viewport` and `--scale` (the defaults recorded a smaller stage), the reference's example records the intro as well as the cycle (`--ms 14600`), the 800×500 GIF recipe replaces the 960 px scale instead of stacking on it, `--website` and `--no-export` are read, and the Figma token has a name: `FIGMA_TOKEN`, unless the user names another.
- **/design-kit:film.** The contact-sheet command carries its required `--out` and writes the delivered sheet to `<ws>/sheet/`, not among the raw frames in `.frames/`, which the preview server does not list; hand-rolled HTML is not stopped by `doctor`'s renderer row; the motion-blur encode blends each frame's own subframes (it mixed three of the previous frame's into each, smearing counters) and halves the 2x capture to the format's size, which the size probe checks; the mux copies the mastered AAC instead of encoding it again after loudness was measured; the muted test has its dispatch prompt. `test_film.py` now proves `check --video` and `loudness` fail off the brief. Standing: gate for those two; agent-graded for the rest.
- **/design-kit:in-codebase.** The Entry hands over to the Procedure instead of restating it in another order, no second `--consume` is asked for, `stack=vite` gets the same question as `stack=unknown`, and a drift table with no declared tokens is reported as measuring nothing instead of being settled row by row.
- **Two notices read right.** A held slug's line names `dk.sh bundle <folder> --name <another slug>` with the folder shell-quoted, so a path with a space pastes as one argument (it named `dk bundle --name`, no such command, with no input), and a restore notice says `<slug> was restored`, because a `dk.sh restore` the session ran writes the same notice. Standing: gate (`auto-bundle.test.sh`, `restore-notice.test.sh`).
- **The `CC_DESIGN_KIT_PICK` option says all it mutes.** Its /config text named only the board-pick notice; it also mutes the count of waiting notes, page actions and replies, and the restore notice. Standing: recorded.
- **`dk --help` names the calls its one permission rule does not cover**: `handoff-drift.py`, `system-extract.py --dry-run`, `film.py` and `node motion-check.mjs`, as the README does. Standing: gate (`dk.test.sh`).
- **The permission rules the README and `dk --help` give match an installed copy.** `Bash(bash */design-kit/scripts/dk.sh*)` and its `python3` and `node` siblings needed `/design-kit/scripts/` in the path, which an installed copy (`…/cache/<marketplace>/design-kit/<version>/scripts/`) never has, so a rule added from them matched only a checkout. They read `*/design-kit/*scripts/…` now, which matches both. Standing: gate (`dk.test.sh` matches each rule it finds against both path shapes, with the host's `*`, which matches any text).
- **Upstream names checked against their sources (2026-12-19).** HyperFrames needs Node 22.19+, and its Core Skills install with `npx hyperframes skills update`: `npx skills add heygen-com/hyperframes` offers them in a picker, but run by an agent it has none and installs all ten; Remotion's with `npx remotion skills add` inside a Remotion project. The `pptx` skill is Anthropic's, synced from claude.ai or installed from `anthropics/skills`, not built into Claude Code. Standalone claude.ai/design has closed and `/design sync|import|export` is no longer listed, so the README's host section says what `/design-sync` does instead. Standing: recorded.
- **The README names the host's `/slides` and `/motion`** beside `/design` and `/design-sync`, and says when design-kit's own fit better: a deck that must be a file in the repo, a PDF or an editable `.pptx`, or made from the terminal on any provider; a motion pass on a design you already have, or a product film. Standing: recorded.
- **`viewer.test.sh` runs in under 3 minutes, not 15.** Its 87 parts run in up to six processes, each with its own docroot, server and browser, balanced by measured seconds (167 s with six, 245 s with four, against 925 s serial; the same 734 checks pass). Standing: gate.

## 0.24.11 — 2026-12-18

- **A page's first script sees its frame's real size on a slow machine too.** Chrome starts a framed page at 0×0 and sizes it a moment later; the preview server used to hold the page's own part for a fixed 50 ms, which a loaded machine outran (a deck measuring `innerWidth` in its first script laid out for 0×0, one load in 8 on a CI runner). Now the frame says when it has a size, the viewer passes that on once (`/_sized`), and the server sends the rest then: 50 ms at least, as before, and 300 ms at most. A gallery thumbnail keeps the old 50 ms, since held thumbnails would take the six connections its gallery needs to say so. A client that never says (a script, `curl`) waits the 300 ms. Standing: gate — `serve.test.sh` (held, released by `/_sized` after the floor, a thumbnail not held, the cap) and `viewer.test.sh` (8 loads, each sized).
- **`frame.test.sh` clicks a framed link only once the frame hears the mouse.** Its first click could land on the viewer for a moment after the frame painted, and the test went red on CI with no link reported. Standing: gate.

## 0.24.10 — 2026-12-10

- **A browser harness launches Chrome a second time when the first launch does not start**, and prints a `NOTE` when it did. Only the launch: no test and no assertion is tried again. `attack.test.sh` went red once on a CI runner with "the browser did not start: no answer from the browser in time". Standing: gate — `frame.test.sh`.

## 0.24.9 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_DESIGN_KIT_AUTO_BUNDLE`, `CC_DESIGN_KIT_PICK` and `CC_REMIND` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.24.8 — 2026-12-10

- **No Chrome temp files are left behind when design-kit has to kill a browser.** `dk check`, `dk notes --shot`, the exports, the diagram render and the signed-in shoot give the browser its own profile as temp folder, which goes when the run ends; a Chrome killed while it starts used to leave files in yours. Where that path is too long for Chrome's socket (over 58 bytes, macOS's temp folder among them) it is as before. Standing: gate — `check.test.sh` cases, red on 0.24.7.
- **One save is told as one burst on a slow machine.** A live stream that took long to read the files counted that time as quiet and could tell a save's second half separately. Standing: gate — a `serve.test.sh` case, red on 0.24.7.
- **Harness only.** `attack.test.sh` clicks once the mouse is heard over the button, `serve.test.sh` reads a burst as what one read of the stream brought, and `attack.test.sh`'s waits for what must come last at most `BROWSER_TEST_WAIT_S` (30 s) and say what never came.

## 0.24.7 — 2026-12-09

- **A browser design-kit drives cannot outlive it after a signal, a stopped pipe or a wrapper.** `dk check`, `dk notes --shot`, page and board export and the diagram render share one driver. A TERM or Ctrl-C that arrived while it closed the browser, or just as it started one, could end the run with the browser still running and its profile left in your temp directory; signals now wait for the start or the close to finish, and `dk check` and the diagram render start the browser inside the step that closes it. A browser that stopped reading its commands could hold the driver for good once a large command (axe-core is about 500 KB) filled the pipe; every write now ends at its call's deadline, the run reads it as the browser failing (`dk check`: not checked, exit 4), and nothing more is sent after a command the browser took only part of. `dk snapshot --storage-state` gets the same write deadline and starts its browser in a process group of its own and kills that group, so a wrapper that forks the browser and waits (snap's chromium, a shell script) no longer leaves the real browser running; a Ctrl-C there closes the browser and then ends the shoot as interrupted (killed by SIGINT, so a loop around `dk snapshot` stops too). Standing: gate for the shared driver's signal holds, the write deadlines, the group kill and the Ctrl-C exit — cases in check.test.sh and snapshot.test.sh through a stand-in browser, each red with its part reverted. Recorded: that a second signal is ignored (no case can time a signal into the few statements where only that rule acts), and `dk snapshot`'s monotonic timers. Not covered: `dk notes --shot` and page and board export still start the browser before their own cleanup step, so a signal in that moment leaves the browser's profile (Chrome itself exits about 3 s after its pipe closes); under `dk bundle` the diagram render keeps artifact-bundle.py's handler, which raises on every TERM outside the start and the close; SIGKILL; a browser killed before it made its singleton link.
- **A relative `TMPDIR` no longer leaves Chrome's singleton folder.** Chrome wrote its link with the relative path and the cleanup, which follows absolute links only, skipped it; the browser now gets `TMPDIR` made absolute. Standing: gate — a case in check.test.sh and in snapshot.test.sh.
- **`--lan` on a machine with no network address is refused** with `preview.sh: no LAN address found; rerun without --lan` and exit 4, before anything is stopped or started; it used to start a LAN server and print `http://:<port>/` where `hostname -I` printed an empty line. The address now also comes from a Mac's default-route interface when en0 has none, and from a route lookup (`ip route get`, which sends nothing) where `hostname` has no `-I` (busybox), places where the old code printed `http://127.0.0.1:<port>/` to other devices. A LAN server restarted for its version on a machine that has lost its address comes back on this machine's own address, said on stderr, instead of failing every start. Standing: gate — dk.test.sh, with stubbed `hostname`, `ipconfig`, `route` and `ip`.
- **The diagram render no longer signals the process group of a browser it already reaped**, whose number the system may have given to another process: it closes the browser through the driver's own close, which kills the group only before reaping. Standing: gate — check.test.sh.
- **The three copies of the driver's write, environment and singleton-folder code are held identical** (render-check.py, snapshot.sh and taskmaster's preview-check.sh): `scripts/validate.sh` fails on any drift, and check.test.sh and taskmaster's preview-check.test.sh compare them too. Standing: gate.
- **Harness only.** check.test.sh and snapshot.test.sh share one stand-in browser (`devtools_stand_in`, in export-lib.sh) that exits when its pipe closes, and the harnesses kill it on exit, so an interrupted run leaves none; the two close-signal cases fail unless the signal landed while the close waited; snapshot.test.sh's no-browser line starts `SKIP:`; viewer.test.sh's focus-thief case fails when the page could take no focus at all (its press had lapsed), where it used to pass; frame.test.sh compares its link reports in any order, since two of them came back swapped on a loaded machine; a `kill` and a comment in check.test.sh and dk.test.sh.

## 0.24.6 — 2026-12-08

- **A preview server that does not bind in time is ended without a stray `Terminated` line under bash 3.2.** When the server did not bind its port within 10 s, `preview.sh` ended it and exited 4 with its own message. macOS's `/bin/bash` (bash 3.2) then also wrote `preview.sh: line 159: <pid> Terminated …` on stderr, as it does for any background job a signal ended; bash 5 writes none for SIGTERM. The server's job is now disowned before the kill, so bash has no job to report. `preview.test.sh`'s "a server that does not bind in time is ended" holds the output to the one message; it failed under bash 3.2 and passes now.
- **`preview.test.sh` no longer hangs where `/bin/sh` is busybox, or bash 5 in sh mode.** Its stand-in `sleep` for the port-order cases waited while `kill -0` on the pid file's content succeeded. Once the file was gone that was `kill -0 ""`, which busybox sh and bash 5's sh mode answer with 0, so the wait never ended: the harness hung to its limit in the bash 3.2 container. It now ends when the file is absent or empty. Dash and bash 3.2 refuse an empty pid, so Ubuntu's and macOS's `/bin/sh` never hung. Harness only.
- **The bash 3.2 cases are a gate now.** The repo's CI job `plugin-tests-bash32` runs every plugin harness under bash 3.2.57 in a Linux container and fails the build on a red one. 0.24.5 called `dk.test.sh`'s bash 3.2 run recorded because no CI job ran bash 3.2; that standing is now gate. The render cases still need a browser, which the container lacks, so they run under bash 5 only.

## 0.24.5 — 2026-12-08

- **`dk.test.sh` runs to its end under bash 3.2 (macOS `/bin/bash`).** Its killed-builder case sends TERM to `dk.sh` and then kills the hung builder itself. Under bash 3.2 the builder ends with `dk.sh`, whose EXIT trap is set, so that `kill` found no process and `set -e` ended the run with exit 1 before the cases after it. The `kill` now accepts a builder already gone; no assertion changed. Harness only. Standing: recorded — it passes under bash 3.2 now (Linux container), and no CI job runs bash 3.2 yet. Known, not changed: under bash 5 a builder outlives a `dk.sh` that TERM killed, until it ends on its own.

## 0.24.4 — 2026-12-08

- **A browser design-kit had to kill leaves no singleton folder in your temp directory.** When the browser did not close in time, `dk check`, `dk notes --shot`, page and board export and `dk snapshot --storage-state` killed it, and Chrome's `com.google.Chrome.XXXXXX` folder (its singleton socket) stayed in `$TMPDIR`. Each now removes that folder once the browser has ended, found through the link in the browser's profile. `dk snapshot --storage-state` also waits for the browser it killed before it removes the profile, which a kill left behind in 1 run of 4: that is less likely now, not gone, since the kill reaches the browser's main process only and its helpers can still be writing into the profile. Standing: gate (`check.test.sh` and `snapshot.test.sh`, "killed: its singleton folder"). Not covered: a browser killed before it made that link, or one still running 2 s (`dk check`) or 5 s (`dk snapshot`) after the kill; other files a killed Chrome leaves in `$TMPDIR`, such as `.com.google.Chrome.XXXXXX` and `com.google.Chrome.chrome_chrome_url_fetcher_.XXXXXX`, seen once from a browser killed 0.5 s after its start.
- **`check.test.sh` passes while another session runs a design-kit browser.** Its last check looked for a `dk-check-` browser anywhere on the machine; it now looks in its own temp directory. Harness only.

## 0.24.3 — 2026-12-07

- **A start that a `--stop` waited on prints its address.** `preview.sh` read the address it prints only after it had marked the start done, so a `preview.sh --stop` waiting on that start could remove the address first, and the start printed `preview: ` with nothing after it. The start now reads its address before it marks itself done.
- **Checked.** `viewer.test.sh`'s thief board starts taking the focus only after the harness has pressed Tab, which fell in the page in 2 runs of 100 under load.
- **Standing.** Gate: the address (`preview.test.sh`, "--stop waits for a launch until it has read its address").

## 0.24.2 — 2026-12-02

- **A bundle-only restore says where the source is.** The restore notice names `.src/<slug>/` only when that folder is there; a page bundled from elsewhere (`dk bundle src/charts/q4.tsx`, `dk bundle report.md`, a folder not named as its slug) is told that its source was not restored and still sits where it was bundled from.
- **A cut that fails says so.** At the end of a turn, a version that cannot be cut (a full disk, a `.versions/` folder it cannot write) is named with its error in one message; a busy slug stays silent, and its mark waits for the next turn's end.
- **The port-move line is right.** `preview: moved from port N` now says a LAN viewer's saved knobs and page data stay on the old address: a loopback viewer's have followed the server since 0.23.0.
- **Standards mode is kept.** A page that opens with `<!-->`, `<!-- gen --!>` or `<!x>` before `<!doctype html>` gets the viewer's frame client after its doctype, so it no longer renders in quirks mode in the viewer and `dk check`.
- **Keys reach the page after Chrome hands the focus back.** When Chrome gives the viewer's window the focus while the frame is still its active element, the frame takes it again, unless a control of the viewer holds it.
- **`restores.jsonl` is never read through a link.** The restore notice says nothing when it is a symbolic link.
- **Diagram labels stay as written.** An `id="…"` or `url(#…)` in a Mermaid label's text is no longer rewritten with the render id, nor read as a repeated id that refuses a diagram.
- **A busy page is still told.** A page or the gallery whose files change less than 300 ms apart gets its reload 2 s into the changes, not only once they stop.
- **A compiled page holding `<!--` renders.** A bundle whose script holds `<!--` and later `<script` (in a string, a template literal or a regex) no longer renders blank: `<!--` is written `\x3C!--`.
- **A folder named other than its slug follows its new entry.** For `.src/Q4 Report/` (slug `q4-report`), when the entry it was bundled from is deleted and another takes its place, the end-of-turn version records the new entry, as a folder named as its slug already did.
- **No warning about a source that is gone.** A bundle or cut whose recorded source no longer exists takes the new one silently; the "already holds versions of" warning stays for a source still on disk.
- **The README says where board knobs are kept,** that `dk data run` runs commands with no viewer open, that a LAN viewer's saved state stays on the old address after a port move, and the auto-bundle lane row says a browser starts for a page with a Mermaid fence.
- **Checked.** The browser harnesses stop waiting when `serve.py` exits at its start and name the end of its stderr. Shipped comments no longer cite numbered tags of an unshipped spec, nor compare `page-export.py` with the command line it replaced.
- **A running server is replaced.** The preview server's version is now 8, so the next `dk` verb replaces one started before the update and the burst cap applies at once.
- **Standing.** Gates: the restore line and the linked record (`restore-notice.test.sh`), the failed cut, the renamed folder and the gone source (`auto-bundle.test.sh`), the port-move line (`preview.test.sh`), the doctype (`isolate.test.sh`), the focus hand-back (`viewer.test.sh`), diagram labels and `<!--` in a bundle (`artifact-bundle.test.sh`), the 2 s burst cap (`serve.test.sh`).

## 0.24.1 — 2026-12-02

- **Pages are written with your umask again.** `dk bundle`, an edit's rebuild and `dk restore` write `artifacts/<slug>.html` and each `.versions/<slug>/vN.html` as a plain write would (0644 under umask 022), not 0600 as since 0.21.0; an artifact keeps a mode you gave it, so one written 0600 by 0.21.0 to 0.24.0 stays 0600 until you change it.
- **A replaced entry rebuilds.** When the file a slug was bundled from is deleted from its `.src/<slug>/` folder and another entry takes its place, an edit rebuilds the slug from that entry instead of saying "did not rebuild: no such file" until the next `dk bundle`, and the end-of-turn version records it; an entry another slug was bundled from is never taken over (the slug keeps its page and its line), and a slug of another name whose source left the folder is not rebuilt from it.
- **Disabling no longer calls the folder safe to delete.** The README says `.cc-artifacts/design-kit/` is your work, not a cache, and that deleting it removes your pages, page sources, versions, notes, picks, approvals and saved data.
- **Every write route is named.** The README lists all nine loopback-only, header-gated write routes, not four.
- **Restore says what a failure leaves.** `versions.py restore` no longer claims a raise writes nothing: every step is undone, and an undo that fails is named with its write left in place.
- **Checked.** `viewer.test.sh` waits for a command's last redraw before it presses Stop running, and a press that sends no request fails naming its route.
- **Standing.** Gates: the modes (`dk.test.sh`), the replaced entry and its cut (`auto-bundle.test.sh`).

## 0.24.0 — 2026-12-01

- **Component pages.** A `.tsx`, `.jsx`, `.ts`, `.js` or `.mjs` file, or a folder whose entry is `index.tsx` or `index.jsx`, is compiled at `dk bundle` and at each edit under `.src/` by the project's own esbuild (`DESIGN_KIT_ESBUILD`, `node_modules/.bin`, PATH; never installed), as argv in its own process group, killed at 60 s, outside the slug's lock; with none, or when it fails, the bundle exits 2 and writes nothing. It inlines files under the project root alone; an import from a URL fails it. Its CSS becomes a style, and the images (`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`, `.svg`, `.avif`, `.ico`, `.bmp`) and fonts (`.woff`, `.woff2`, `.ttf`, `.otf`, `.eot`) it imports become data URLs. `.mdx`, and an entry whose path from the project root holds `=` (esbuild reads it as `out=in`), are refused.
- **Diagrams.** A Mermaid fence becomes inline SVG at write time in design-kit's own headless Chrome from the vendored mermaid.js 12.4.0 (`vendor/mermaid/`: the published `mermaid.min.js`, its LICENSE, its THIRD_PARTY_NOTICES, the MIT notice of layout code bundled in it, which must travel with every copy, and a VERSION file), light and dark for a Markdown page (an HTML page's `<pre class="mermaid">`, and such a line in a Markdown page, get one SVG in Mermaid's default theme), in a sealed tab on `about:blank` that reaches no network, this machine's own services included, and downloads nothing; a render cut by its time kills that browser at once. A fence it cannot render stays code with a `diagram:` line, and so does one whose SVG holds a script, an `on…=` handler, `javascript:`, `foreignObject`, an element SVG does not define (`img`, `iframe`…), a reference to another host in any attribute or style (one form is not read: a quoted URL inside an attribute other than `style`, as in `mask="image-set('https://…')"`), or markup not written as the browser writes it: the check reads tags and styles, with entities and CSS escapes decoded, and never label text. The page ships no Mermaid.
- **Markdown.** Nested and task lists, reference links and images, setext headings, autolinks, aligned tables, footnotes and a front matter title (a leading `---` block is front matter when it is empty or holds a `key: value` line, with only blank, indented, `- ` and `#` comment lines beside it). An image's alt and a link's or image's address stay inside their attribute, a quote, a code span or a `<…>` destination in them included. A line that starts with an HTML tag passes through; HTML inside a line is shown as text. `_em_`, `~~strike~~`, shortcut reference links, backslash escapes, `~~~` fences and indented code, wrapped list items, multi-line footnotes and link titles are not handled: the artifact skill's `references/patterns.md` names them.
- **The page contract.** The artifact skill's `references/page-contract.md` and `references/diagrams.md` say how a page is made; two eval cases (`evals/diagram-page`, `evals/chart-report`) ship unrun, to measure them against no plugin when the owner runs them.
- **Departures, open to veto.** Charts ship as inline-SVG rules, not a chart library. An HTML page's module scripts are reported (`unresolved-import:`), never compiled: only a script entry is. The Markdown converter stays the standard-library one, extended, not a vendored library.
- **Upgrading.** A `.js` or `.ts` file bundled as a page before 0.24.0 shipped as raw text; it is now compiled, or refused with exit 2 when the project has no esbuild. A rollback to 0.23.0 ships a `.tsx` as raw text again and leaves every fence as code.
- **Checked.** Before release every design-kit harness ran with `DESIGN_KIT_REQUIRE_BROWSER=1` (Chrome 158), each compile through a stub esbuild. A page compiled by a real esbuild was not checked: installing one where this release was built was denied by that session's permission classifier, and CI has none, so `check.test.sh` skips that case. Still open: run it once with `npm i -D esbuild` in a scratch folder outside the repository, then `DESIGN_KIT_REQUIRE_TOOLS=1 DESIGN_KIT_ESBUILD=<that folder>/node_modules/.bin/esbuild bash plugins/design-kit/scripts/__tests__/check.test.sh`.
- **Standing.** Gates: the compile, its boundary and the module-script report (`artifact-bundle.test.sh`, `check.test.sh` with a real esbuild), the render and its refusals (`artifact-bundle.test.sh`), the vendored file's pin (`check.test.sh`), the edit hook (`auto-bundle.test.sh`), `dk bundle`'s lines (`dk.test.sh`), that the eval cases load (`scripts/eval-cases.sh`). Agent-graded: the page contract and the diagram rules.

## 0.23.0 — 2026-12-01

- **A page keeps what it saves.** A page's `localStorage`, on this machine's viewer, is kept by the preview server in `.state/`, one file a page (`POST /_state`, a batch of writes applied once while its cid is among the page's last 20, 256 KB a page and 16 MiB in all): another browser, a cleared one and a restart read the same items. A tab sends one batch at a time, keeps unsent writes in its browser while the server is away under a "Not saved" strip, and a closed tab's unsent writes are sent by the next tab that opens the page. `dk state PAGE` prints a page's state, `dk state --all` lists them, `dk state PAGE --clear` empties one.
- **Live data.** `dk data add PAGE NAME [--every S] -- CMD ARG...` declares a command for a page; the viewer shows exactly what it would run, and nothing runs until you press Allow. Then Refresh data runs it, and with `--every` the viewer asks for it while the page is open and visible. The page reads the value with `fetch('/_data/<name>')` and hears `dk:data`, with no reload; the Data panel shows each command's last run and Stop running, and the bar's status line says how a pressed run went or why it did not start. `dk data list`, `dk data rm`, `dk data run` and `dk data show` complete it.
- **Upgrading.** A 0.22 server is restarted at the first launch and an open viewer reloads itself (SERVER_VERSION 7). What a page saved in a browser under 0.22.0 moves to the server at that browser's first visit of the page; keys the server already holds keep the server's, and values the server cannot take (past the page's 256 KB or the folder's 16 MiB, or a key over 256 characters) stay in that browser but are not shown to the page, with a strip saying once a tab how many and why: past 256 KB free keys on that page or run `dk state PAGE --clear`, with the folder full clear other pages, then open the page in a new tab; a key over 256 characters stays in that browser alone. A rollback to 0.22.0 shows every page with empty saved state, as the state is in `.state/`, and runs no command.
- **Standing.** Gates: the store, routes, stream and runner (`serve.test.sh`, `pagedata.test.sh`), the viewer's outbox, data strip and bar (`viewer.test.sh`), the page's `/_data` stand-in (`frame.test.sh`), `dk state` and `dk data` (`dk.test.sh`), a hostile page's reach (`attack.test.sh`). Agent-graded: that a session declares self-contained commands and reads state and values as data.

## 0.22.0 — 2026-11-30

- **A note is a thread.** The notes drawer shows each note, and each action a page asked to send, as a thread: its status, then its replies and status changes labelled You or Session, the 20 threads with the newest activity first and the 50 newest replies of each. Reply, Resolve and Reopen work from the drawer on this machine (`POST /_note_reply`), once per press, 600 ms after the drawer last changed; `dk notes --reply ID [--text "…"] [--status addressed|dismissed]` answers as the session, its text kept up to 2000 characters with its line breaks. A reply and a status change are new lines of `notes.jsonl`: nothing rewrites the file any more, and a 0.21 reply stored in its note reads as the session's first reply.
- **The drawer is live.** A page's stream tells this machine's own viewer `event: notes`, with none of a row's words, when a row lands under that page: an open drawer redraws within a second and says "Session replied on …" once, the closed Notes button counts the threads you have not seen, and a half-typed note or reply stays.
- **A page can ask to send an action.** `fetch('/_action', {method: 'POST', body: JSON.stringify({name, payload})})` resolves 409 in the page and draws a strip, "This page asks to send <name> to the session", with the payload as text and its size; only Send action records it, as a thread of its own (`POST /_action`). Any page kind can ask, and an unsent strip stays in the tab.
- **One wait hands out everything.** `dk notes --wait` and `dk notes` hand out open notes, actions and your replies and status changes in batches of at most 50 rows and 256 KB, marked in `.notes-cursor` instead of a rewrite of `notes.jsonl`; a note the session answered waits on you and is not handed again until you write on it; a cursor that does not parse is moved to `.notes-cursor.bad`; exit 4 when rows were printed but could not be marked. The pick hook counts notes, actions and your replies.
- **Upgrading.** A 0.21 server is restarted at the first launch and an open viewer reloads itself (SERVER_VERSION 6). Until every session is restarted and every viewer reloaded, a 0.21 hook or `dk notes` reads action and Reopen rows as open notes, ignores `.notes-cursor` and, at its hand-out, rewrites `notes.jsonl`; a 0.21 viewer drops a page's action until it reloads; and after a rollback to 0.21, reply, status and action rows show in the drawer as notes. Replies and status changes fill `notes.jsonl`'s 2 MiB cap sooner than notes alone, and moving it aside empties the drawer.
- **Standing.** Gates: the routes, the fold and the nudge (`serve.test.sh`), `dk notes` and the cursor (`dk.test.sh`), the hook (`unread-pick.test.sh`), the drawer and the action strip (`viewer.test.sh`, `frame.test.sh`), a page's posts (`attack.test.sh`). Agent-graded: that a session reads a reply's text and an action's name and payload as data and acts within the current task.

## 0.21.1 — 2026-11-30

- **`dk export` renders a page sandboxed, with no network.** `--pdf` (a deck or a board) and `--png` (a board) open the page as `dk check` does: at its static content URL under its own policy, in Chrome with its sandbox on, a throwaway profile, no network, downloads refused and every request failed but the page's own. Before, the browser ran with `--no-sandbox` on the `file://` page, so the page's script could frame this machine's files and reach the network. An export uses the folder's preview server when one is running and leaves it running; otherwise it runs a private server on a free port and stops it after, and other projects' galleries on this machine list that server while it runs. A file outside `.cc-artifacts/design-kit/` (or `$DESIGN_KIT_DIR`), or one the server never serves, is exported from a throwaway copy, removed after, without the files beside it, and the export says so. A page that navigates itself away exports nothing, and an export that runs past 60 s stops. The file is written under a temporary name beside it and renamed at the end, so a failed export keeps an earlier file at that path, and a board whose PNG fails at one artboard keeps those before it. As root, or with `DESIGN_KIT_BROWSER_NO_SANDBOX=1`, the sandbox is off and stderr says so; only where Chrome reports that its sandbox cannot start does the export suggest that variable, and the slides and design skills ask you before setting it. A PDF's page count and page size, and a PNG's pixel size, are as 0.21.0 made them on the test pages. `--pdf` and `--png` now need `python3`; `--pptx` is unchanged.
- **Standing.** Gates: `page-export.test.sh`, `deck-export.test.sh` and `board-export.test.sh`. Agent-graded: that a session asks you before turning the sandbox off. Recorded: what an export still leaves open, in the threat model's residuals.

## 0.21.0 — 2026-11-28

- **An edited source rebuilds its page, and the end of a turn makes the version.** A Write, Edit or MultiEdit of a file under `.cc-artifacts/design-kit/artifacts/.src/<slug>/` rebuilds `artifacts/<slug>.html` at once, without a version, and the Versions panel shows "Changes since vM"; at the end of the turn one version is cut for each slug the session changed. Before, a page was rebuilt only by `dk bundle`, and every bundle added a version. A file written through Bash does not rebuild; `dk bundle` still cuts a version at once. A source that fails to bundle keeps the page and its versions as they were and tells the session in one line. The plugin option `cc_design_kit_auto_bundle` off, or `CC_DESIGN_KIT_AUTO_BUNDLE=off`, turns both hooks off, and an edit then needs `dk bundle`.
- **Identical bytes add no version.** A bundle equal to the newest version, its `design-kit-artifact` and `design-kit-tokens` stamps aside, prints `unchanged` and exits 0; with `--json`, `"unchanged": true` and `"version": M`. `dk bundle` prints `artifact=… vM unchanged` and adds no `workshop.json` entry.
- **Each version keeps its source.** A bundle of a folder under `artifacts/.src/<slug>/` that totals 10 MB or less keeps a copy of it as `.versions/<slug>/vN.src/`. Two bundles at once get two numbers, the next number is above every `vN.html` on disk, and an unreadable or linked ledger is moved to `<slug>.versions.json.bad`, never read through a link, and rebuilt from the version files, never restarted at v1. A folder's entry file is `index.html`, else its only `.html` or `.md`.
- **Versions in the viewer.** An artifact's viewer has a Versions panel: the newest 20, older ones paged, each with its version, local date and time and size. A version opens read-only at the page's address with `?v=N`, marked "Version N of M", with Back to live, and says "A newer version is live" when a save lands meanwhile; its frame gets a throwaway copy of the page's storage, and a note, pick or Allow from it is refused. It opens on the LAN with the key too.
- **Restore.** Restore in the Versions panel, on this machine only, or `dk restore <slug> <N>`, writes version M+1 from N's bundle and puts N's source back; the source it replaces is kept under `.versions/<slug>/`, and nothing is deleted. A version with no source copy restores the bundle only and says so. A linked page, ledger or `artifacts/.src/` is refused, and a restore that fails at any step leaves every file as it was, an unreadable ledger included. Pressed twice, or sent again after a lost answer, it makes one version; one that meets another bundle or restore of the page says so within 10 s. While a note is half typed or a Send or an Allow waits, opening a version or Restore is offered in a strip, not done. The session's next prompt is told once to re-read the source, or, after a bundle-only restore, that `.src/<slug>/` still holds the newer source and to ask before editing; `CC_REMIND=off` or `CC_DESIGN_KIT_PICK=off` silences it.
- **A save refreshes only its own page and card.** A page's viewer and its gallery card reload once per burst of saves, 300 ms after the last; another page's viewer and the other cards stay as they are. The gallery reloads whole only when a page is added, removed or retitled.
- **A page can keep its state across a save.** A page that sets `window.dkSnapshot` to a function gets what it returns (JSON, at most 64 KB, within 200 ms, called synchronously) back as `window.dkRestored` after a reload its own save caused, read once; Reload page, a link, another page and a version view get none, and a hook that never returns holds its own reload. `sessionStorage` is carried across the same reloads, counted in the 256 KB, in the viewer tab's memory only.
- **`dk check` sees dark mode and a 390 px phone.** With no flags it renders 390, 768 and 1280 px light and 390 and 1280 px dark (390 replaces 375). `--themes light|dark|light,dark` picks the schemes, `--widths` alone renders light, a finding only the dark scheme has is reported under the dark labels, and more than 6 renders (widths × themes) is refused; a board renders each artboard instead.
- **Share a version; a stale publish is refused.** `dk share <slug> --version N --zip` writes `<slug>-vN.zip`, and `--version N --pages` publishes `artifacts/<slug>-vN.html` beside the live page. `dk share --pages` refuses when the branch's `artifacts/<slug>.html` is not what this project last published, unless `--force`; the record is written only after a push succeeds.
- **The gallery can be searched and opened.** A filter narrows the cards by title and path and stays in the address as `#q=…`. On this machine the gallery links the other projects' running servers by folder name (each server lists itself in `servers.json` under `$XDG_CACHE_HOME/design-kit/` when that is an absolute path, else `~/.cache/design-kit/`); over the LAN it lists none. `dk serve --open` opens the gallery, a running one too, and `DESIGN_KIT_OPEN=1` once per server start; never with `CI` set, nor on Linux without a display.
- **A server left by 0.20.2 is restarted** at the first launch after the update, and an open viewer of it reloads itself, unless a note is half typed or a Send or an Allow waits for its answer.
- **Standing.** Gates: the edit rebuild and the end-of-turn cut (`auto-bundle.test.sh`, which drives `version-cut.sh` too), versions and restore (`serve.test.sh`, `viewer.test.sh`, `dk.test.sh`), the stale-publish refusal (`artifact-publish.test.sh`) and the restore notice (`restore-notice.test.sh`). Agent-graded: whether a session re-reads the source, or asks first, after a restore.

## 0.20.2 — 2026-11-26

- **A Send on another project's server records nothing, and says so.** When another project's preview server took the port of a page you had open, Send pick, Send note and Allow wrote into that project, and the viewer said "Sent…". Every write now names the project it was made in: a pick from when the page reported it, a note from when its composer opened, a blocked host from when it was refused. The server refuses one of another project with 409, and the strip or the composer shows "Not recorded: this address serves another project now; nothing was recorded", with Send again. Once the viewer frames the other project's page, a half-typed note stays, marked "This address serves another project now: this note is not recorded here" until a page of its own project is framed again, the old project's blocked hosts go, and its unsent pick is hidden, kept in the tab for that project. A post that names no project, as an open viewer of 0.20.1 sends, or one written before the server first answered, is taken as before.
- **While a Send or an Allow waits for its answer**, a link to another page here is offered in a strip instead of followed, and a newer server only frames the page again, so the answer still shows; before, both reloaded the viewer and the answer was lost.
- **Addresses and keys read from disk print quoted everywhere.** `.preview.url` in every `url=` line of `dk`, in `dk serve`, in the launcher's "already running" line and in `dk review`, and `.preview.key` in every `?key=`, print as one JSON string unless they have the form the launcher or the server writes: `http://<IPv4>:<port>/` for the address, so a host name prints quoted, `localhost` included, while another machine's address in that form still prints as it stands; a key of the server's form prints without surrounding space or line ends. 0.20.1 did this in `dk status` alone; elsewhere a planted second line printed as a line of its own. `dk status` reads a `.preview.url` that is not UTF-8, where it stopped.
- **A `workshop.json` of the wrong shape is read as absent.** A file or a step that is not an object, `artifacts` that is not a list, a `deck.file` that is not a string, or a file nested past what Python's parser takes: `dk status` exits 0, where it stopped with a traceback (a TypeError for the deck file), and the gallery answers; every verb that writes the file writes its own step, keeps every other key, and replaces a file that was not an object at all, where `dk decision --consume` and others stopped with a traceback.
- **`workshop.json` is written safely.** Every verb that writes it, the first verb's rewrite of the `workshop.json` it copied from an older `.design-kit/` included (the copy itself takes no lock), holds `.workshop.lock` and puts the file in place in one step (mode 0600; a symlink there is replaced, not written through), and only when something changed. Two verbs at once keep each other's changes, where one could lose the other's artifact; a verb killed or a disk full while it writes leaves a whole file, where it could leave an empty one. A file that does not parse is moved aside to the first free one of `workshop.json.bad`, `workshop.json.bad.1` … `workshop.json.bad.99` (the last is reused once all are taken), none of them ever served, and the verb names it on stderr. A path holding a double quote or a backslash, given to `dk slides`, `board`, `system`, `bundle` or `export --pdf`, is stored as it is; it stopped the verb with a traceback.
- **A pick that is not confirmed leaves the recorded board alone** when it names a board that is neither the recorded one nor a file in `boards/`; it overwrote that board's `picked` and `confirmed`. A recorded `board.file` that is not a string, or is empty, counts as no board, so such a pick is recorded under its own name.
- **A page reloads on any change in its own folder**, but to another page or a dot file there. A file copied in with an older time (`cp -p`, `rsync -a`, unzip), renamed or deleted reloads a page with a folder of its own, and the gallery; before, a change that left the folder's newest time as it was went unseen.
- **The gallery survives broken pages.** A page link with no file, a page deleted while the list is made and a file name that is not UTF-8 are left out of the gallery and `/_index.json`; before, the connection dropped. The live reload of a page deleted just as it was asked for answers 404.
- **The read routes refuse another origin too.** `/_page`, `/_notes` and `/_checks` answer 403 to a request that sends an `Origin` other than the preview's own address, as the write routes did. A write refused for its `Origin` now says "… from a page opened on this machine's own address", as their other refusals did.
- **`dk notes --shot`** says so and exits 4 for a page that has not loaded in 10 s, or that leaves for another address before it loads; it shot the first as it was and the second as the page it went to, with exit 0.
- **`dk bundle`** works in a project whose design-kit folder's path holds a space; it split the path.
- **`dk review --base <ref>`** copies the committed shots into `reviews/diff/`, so the review page shows them: they sit under a dot folder, which the server never serves, and were broken images.
- **The viewer.** "Preview server stopped; retrying" shows only when the server gives no answer, not when a stream drops while it answers; a viewer on the LAN whose key was replaced says "This address needs its new key: open the URL dk serve --lan prints". Keys pressed in the page while something can be sent are all done, in order, up to 1.5 s late; two Alt+N were one. What a page sent just before its frame was replaced or stopped, a link or a key, is dropped. A page link clicked while an Allow is pending is offered once the Allow's answer frames the page again; one whose check was running when the frame was replaced is neither followed nor offered. An empty note marks its field invalid. Network says a refusal once, not at each redraw, so a screen reader does not repeat it, and again when a second press fails the same way; its blocked list stays at 100 hosts plus those you removed, where a Remove let it grow. A note's tag in the list is drawn as the composer draws it, and one that is not a string as its text, where it blanked the list; the bar's title shows in full as its tooltip, a tab in the background no longer piles up frame requests, a page that clears its storage in a browser that keeps no site data takes "Storage is full" away, and a note on the page itself is asked of a frame that replaced the one asked.
- **Python.** Every `python3` that `dk.sh` runs from inline code starts isolated (`-I`), and so do those of `dk snapshot` and `dk review`, the one in the hook `dk drift --print-hook` prints and the pick hook's, so a project's own `json.py` or `re.py` no longer stands in for the module; run `--print-hook` again after the update. The writer of the review page drops the folder it runs in from Python's path instead, so a Pillow installed with `pip --user` still loads. On Python 3.8 the server refuses a path holding a NUL byte, as it did on later versions.
- **Firefox** logs no policy error for `/favicon.ico` on the viewer and the gallery, whose icon is now `data:,`. In Firefox a dark page that sets no `color-scheme` shows a light scrollbar track, about 12 px, at the right edge of its frame, as in any iframe; `color-scheme: dark` or `scrollbar-color` in the page's own CSS removes it. Stock Firefox 160 had one hand run, headless, on 2026-11-26.
- **The gallery gives back the keyboard focus a thumbnail takes.** Firefox lets the page in a thumbnail take it, and one that kept taking it stopped Tab in the gallery for as long as it was loaded. The live gallery gives the focus back to the card it was on, and shows a thumbnail that takes it three times in a second as its title. Chrome lets no thumbnail take it. The gallery at `?static=1` or in a headless browser has no script, so nothing gives it back there.
- **A server left by 0.20.1 is restarted** at the first launch after the update, and an open viewer of it reloads itself, unless a note is half typed.
- **Left as they are, by the marketplace owner's choice of 2026-11-26.** A page that focuses an element on hover is stopped when the pointer sweeps across it while a note on one of its elements is open; Reload page brings it back. A page that defines a global `scrollX` or `scrollY` of its own breaks notes on itself: a click opens no composer, or the note keeps a wrong position.
- **Measured.** The thirty-day reading was not taken: the marketplace's owner overrode the kill trigger on 2026-11-26.
- **The README** no longer says that port 8123 is never used: with no port set it is never tried, but `DESIGN_KIT_PORT=8123` starts there.

## 0.20.1 — 2026-11-25

- **Reading a pick no longer swallows a confirmed one.** When the row printed was not confirmed, `dk decision --consume` also marked read a pick you had sent from the viewer on the same board, unprinted. It stays unread now and prints next. An older confirmed pick of that board is still read with a newer confirmed one.
- **A pick is filed under its own board.** `workshop.json` kept the board built last as `board.file` when the pick was on another one; it now holds that board's path, `<design-kit folder>/boards/<board>`, and `spec` and `at` of the other board are dropped. A row that is not confirmed moves the entry only to a board that is there.
- **Names read from disk are quoted.** A board's file name in a pick's `summary`, in the row's `prompt` and in `dk decision`'s no-pick line, the board, scratch, artifact and deck names and the tokens stamp in `dk status` and the gallery's strip, and in `dk status` an address not of the launcher's form, are each one ASCII JSON string (`board ["a.html" · picked 2]`). `dk serve` prints `.preview.url` as it stands. Before, up to 128 characters of a planted name reached the session as plain words, and one could imitate a status step.
- **Send pick says what happened.** A pick that was recorded shows "Sent. The session reads it with dk decision." for 5 s, or until the next pick strip; before, the strip only went away. One that failed keeps its reason in the strips that follow, until a Send, a Discard, or the tab reloads or leaves the page.
- **A page that keeps taking the keyboard from a note is stopped**, as one that tries to open another site is: "Page stopped: it kept taking the keyboard.", with Reload page. Three takes in a second while you type, or ten in half a second, and the note, its caret and the focus stay. Of 26 characters a page that never pauses got 23 to 25 in Chrome; it gets none. One that takes it less often is never stopped and may get a character each time, and where the pointer rests on the page and nothing was typed for half a second, a page can still take what you type next.
- **A save keeps the page's scroll.** 0.20.0 went to the top at every save; 0.19.3 did not. Not a scroll inside an element, at a tab reload, or where you typed another `#hash`. Until a second after the load a page's own scroll is put back, and so is one of yours made without wheel, key or press; a page that reaches its height later loses its place.
- **Notes.** What a page answers while a note is being sent no longer makes a second row of it.
- **The viewer misses no save** made while its stream to the server was lost, names the last check of a page whose name holds `%`, `?` or `#`, and keeps two tabs of one page within its 256 KB together, except by writes at the same instant. When two old addresses held 0.19.3 board state, the one not moved is kept.
- **Focus and narrow screens.** Discard pressed while a page is stopped puts the focus on the text that says so, the ring of a page reached by Tab shows on a dark page too, gallery thumbnails take no Tab, and the bar wraps at 600 px and below, where it ran off the side at 320 px.
- **Network, Remove.** With an approvals file that cannot be read, Remove answered 200 and did nothing; it is refused with the reason. An Allow that cannot be written leaves the unreadable file and its warning where they are; before, every approval and the warning were lost.
- **The launcher** skips a port that answers on 127.0.0.1 (macOS and BSD let a server bind beside another), looked at for at most 1 s. A launch that met another still starting went on after 15 s and could end its server; it stops with exit 4 and stops nothing. `--stop` waits for a launch that is still starting, up to 15 s, and stops its server; it said "nothing running" and the server came up after it.
- **A server left by 0.20.0 is restarted** at the first launch after the update. `viewer.js` and `viewer.css` are read when the server starts, like the rest, so an update waits for a restart.
- **`dk snapshot --help`** says where `dk review` copies shots kept elsewhere.

## 0.20.0 — 2026-11-25

- **Every page opens in a viewer the plugin owns, inside a sandbox.** Until 0.19.3 one address served the pages a model writes together with the gallery, the notes, the check results and the write routes, so a page's script could plant a pick or a note that the session read as your words, read other pages and rewrite the gallery. A page's address now answers a bar (Gallery, the title, the last check, Network, Notes), strips under it, and the page in a frame with an origin of its own, under a policy the server sends. From there it cannot read or change the viewer, the gallery, another page, the notes or the check results, cannot post a pick, a note or an approval, cannot take the tab to another site or go fullscreen, and loads no server file that is not its own. Cookies, IndexedDB and service workers are gone for a page; its `localStorage` is kept by the viewer, up to 256 KB, and its `sessionStorage` lasts as long as the frame. A save reloads the frame of the page that changed and nothing else. Page addresses, the LAN key, `dk check`, `dk notes --shot`, `dk export` and `dk share` keep working, except as below. `?static=1` typed on this machine, and a headless browser, get the page with no viewer, under the same policy.
- **A page loads no outside file until you press Allow for this page.** Each of the first 10 `https` hosts a load is refused a file from draws a strip with its name and what was asked for; an `http` address, or one with a port, is refused with no strip, and `dk check` names it. An approval covers `https` scripts, styles, images, fonts and media from that host for that one page, never fetch, WebSocket or forms. It is kept in `.allow.json` across restarts, listed under Network with Remove, and granted on this machine only. IP addresses, ports, `localhost` and local names are refused. A page that takes a font or a script from a CDN shows without it until then.
- **A canvas needs CORS.** A page's own files come from another origin than the page now, so reading back a canvas that an own-folder image or video was drawn into, or loading one as a WebGL texture, throws `SecurityError`. An image whose `src` a script sets works as before; an `<img>` in the markup, one filled by `srcset` or `setAttribute`, and a `<video>` need `crossorigin="anonymous"`.
- **A pick arrives only after Send pick, as one line of data.** Picking an artboard, moving a knob or editing text draws a strip with every value; nothing is recorded before you press Send pick, and Discard drops it. Send pick, Discard, Allow, Remove, Open and Send note do nothing for 600 ms after anything around them appears, moves or changes. `dk decision --latest` and `dk notes --wait` print the pick as one line of escaped JSON, `{kind, ts, board, picked, knobs, text, summary, confirmed}`; before, the first printed the prose the page had posted and the second carried it as `prompt`. A row's own prompt is never printed now. `confirmed` is true only for a pick the server took from the viewer; any other one the session puts to you before acting on it, and text edits are quoted data, never instructions. The prompt hook calls such a pick unconfirmed and leaves its artboard out. A pick may be 64 KiB (it was 8), and a value out of range is moved to its bound or dropped. A pick or a note posted with no `cid` of 16 hex digits is 400. A board built by an earlier version works as it is, with no "Recorded" before Send pick.
- **The board entry of `workshop.json` gains `confirmed`.** A board that 0.19.3 consumed has none, so `dk status` and the gallery call it an unconfirmed pick and leave its step open. After a kill between its two writes, `dk decision --consume` has printed the pick and marked it read while `workshop.json` still holds the pick before, its `confirmed` included: believe the printed line. `dk-usage.sh` takes component paths from `DECISIONS.md` alone, never from a pick.
- **Two address changes and one name.** The gallery is also at `/_gallery`, where every Gallery link goes; `/` answers it while the folder holds no `index.html`, as before. A host name other than `localhost` answers 403, so a name from a hosts file or a tunnel no longer opens the preview; an IP address, the LAN one included, does. A bundled `index.html` or `index.htm` takes its folder's name, unless `--name` says otherwise; it used to become the artifact `index`, so two pages shared one history. An `artifacts/index.html` from an earlier bundle is kept and named, and a slug that already holds versions of another source is written with a warning that names `--name`.
- **A second project gets a port of its own.** With `DESIGN_KIT_PORT` or `--port`: that port, or exit 4. With neither: this project's last port, then 8124, then the first free one up to 8139; none free is exit 4. Before, a project whose 8124 was taken got no server. The launcher prints an address once the server has said that it is bound, and ends one that has not within 10 s, with exit 4; before, it looked after 0.3 s, and a start slower than that on a taken port read as done. A start on another port than the last prints `preview: moved from port <old>; saved knobs and page data stay on the old address`: they belong to an address, so a project that moved starts empty there.
- **A server left by an older version is restarted** on its own port and bind at the first launch after the update; a newer one is kept (the number is the server's own, not the plugin's). `dk serve --lan` and `dk share --lan` fail with exit 4 when nothing was opened to the network, as when a newer server keeps running on this machine's address alone. The launcher writes `.preview.port` and `.preview.ver` beside its other state files.
- **What 0.19.3 stored in the browser.** The board state it kept under `design-kit:/<page>` is moved in once, at the same address. Any other key a page had stored there is not carried over.
- **Notes live in the viewer.** The drawer opens from the bar or with Alt+N, lists the page's newest 20 notes, and keeps a half-typed one through a save and a server restart. The page says only which element you picked. `/_note.js` and `?_outline=` are gone; `dk notes --shot` draws its outline over DevTools, where the page's script cannot reach it, and loads no host you allowed. One send is one row, a double click and a retry after a lost answer included.
- **`dk share` takes the paths `dk check` takes, and refuses what it used to take.** A typed path, one relative to `.cc-artifacts/design-kit/` and a preview URL work for `--lan`, `--pages` and `--zip`. A page outside that folder, a file that is not a page, a state file or a missing page is exit 2; `--zip` and `--pages` took any file. `zip:` prints an absolute path, and a symlinked page is published, and zipped, under its target's name.
- **`dk bundle` prints its `unresolved-link:` lines**, which the skill asks to fix and which never printed. A page's own text stays on its line.
- **`dk check` measures a page under the policy it has in the viewer.** A load that policy refuses is `E1.external`, or `E1.resource` for a file here; the bar shows the last result. An artifact's previous version, which it compares a first check with, is drawn under that policy too and reaches no service of this machine; its script ran from a file before, with neither.
- **A review shows copies of shots kept elsewhere.** A review page may load images from `shots/` and `reviews/diff/` only, so `dk review` copies a shot that lies outside `shots/` to `reviews/diff/<review>/`.
- **A board built outside `boards/` gets a warning**, since the viewer takes a pick from a page under `boards/` only.
- **Another website can no longer read or embed the preview**, through a DNS name pointed at 127.0.0.1 included. A symlink that leaves the folder, or leads to a session or state file, answers 404, and an SVG or XML file opened directly runs no script.
- **An open 0.19.3 session on the new server** marks picks read without the lock, so a pick sent at that moment can be lost; it shoots notes without an outline, and it learns a pick only from a fixed sentence that names the board and the artboard.
- **After the update, once.** Clear site data for each address you opened the preview at (`http://127.0.0.1:8124`, `http://localhost:8124`, the LAN one): it removes a service worker an older page may have left, and also the knobs and page data saved there, so take what you need first. Restart every open session. Press Allow for this page where a page needs a CDN's file, or inline the file.
- **What is still possible.** Each line is a risk this release ships with. The marketplace repository's `rationale/design-kit-threat-model.md` says which of them its owner accepted, which are open, and what you can do about each.
  - `dk export` runs a page's script with no browser sandbox and an open network.
  - A service worker left by a page of 0.19.3 or earlier can fake the viewer until you clear site data.
  - A host you allowed receives what the page writes into a request's address, and the approval outlives a rewrite of the page.
  - A host name you allow may resolve to a private address.
  - A host name the page chose leaks through preconnect, WebRTC or DNS.
  - A blocked navigation opens the connection and sends no request; to a host you allowed, the TLS handshake completes.
  - In a page that undid the in-frame script, your Ctrl, Shift or middle click on a link opens a real tab and Alt+click starts a download, one request each.
  - In Firefox such a page opens a real tab, its text in the address, with a click event of its own while it handles your plain click or a key press; Chrome opens none.
  - Any page may start a download.
  - A page can draw anything inside its own area, a second bar or a Send button included.
  - What you confirm is page data: a pick's values, a host it asks for, a note's element and console lines, a link's address.
  - A page you clicked in can take the keyboard focus from the viewer. The viewer gives it back, so it gets little of a note you type when it pauses, and most or all of it when it never does, when the pointer rests on it or the viewer was last touched by a finger, and in Firefox when it tries every 5 ms.
  - A page opened raw (`?static=1`, `dk check`, `dk notes --shot`) has no viewer around it and can navigate itself away with data in the address. Under `dk check` and `--shot` it reaches this machine alone: by that navigation (a GET), by preconnect and by TURN over TCP.
  - A motion or film recording opens the page raw with the network open.
  - The sandbox and the policy are headers: a zip, a pages branch, a PDF or a saved copy carries none.
  - The LAN is plain HTTP: the key, the pages and their content addresses cross it in the clear.
  - Whoever holds a content URL (`/_c/…`) reads that page and its files with no key until the server stops.
  - A board file name, up to 128 characters of prose, reaches the session unquoted.
  - A row written into `decisions.jsonl` by another hand with `v:2` reads as confirmed.
  - A planted board name can imitate a step of `dk status`.
  - A hard link to a never-served file is served.
  - A symlink swapped between the check and the open is followed.
  - A page that never stops computing blocks its own reload.
  - A page that opens dialog after dialog keeps Send and Discard shut.
  - A key pressed in the page, or an element picked there, acts up to 1.5 s late while something can be sent.
  - A page that floods the viewer with messages takes its time and the processor's.
  - No page can go fullscreen, a deck of yours included.
  - Print in the browser's menu prints the viewer, not the page.
  - Each tab has its own pick strip, so two tabs of one board can each send a pick.
  - Saved knobs and page data belong to one address, so a project that moves to another port starts empty there.
  - A 0.19.3 session on the new server marks picks read without the lock and shoots notes without an outline.
  - A half-typed note is lost at a tab reload.
  - A send repeated after 50 newer rows is recorded again.
  - Writes go unlocked on a host without `fcntl`, or where the lock file cannot be opened.
  - A page's first script may see a frame of 0 by 0; the 50 ms wait against it is timing, not a guarantee.
  - Two launches racing for a port may both run, the first unrecorded.
  - Out of the model: malware that runs as you, other users of this machine, browser bugs.
- **In Firefox** (Playwright's build 157, by hand), Tab from Notes stays on Notes: click in the page to reach it. Safari and stock Firefox are untested.

Standing: gate — `viewer.test.sh`, `attack.test.sh` (a hostile page tries every way out, in and through, beside an unguarded control that must succeed) and `frame.test.sh` in a Chromium-family browser, `isolate.test.sh`, `picks.test.sh`, `serve.test.sh`, `preview.test.sh`, `dk.test.sh`, `check.test.sh`, `artifact-bundle.test.sh`, `board-build.test.sh`, `snapshot.test.sh`, `unread-pick.test.sh` and `dk-usage.test.sh`; with `DESIGN_KIT_REQUIRE_BROWSER=1`, which CI sets, a missing browser is a failure. That a session reads a pick or a note this way is agent-graded; the Firefox runs are recorded (`rationale/derivations/plugin-design-kit.md` in the marketplace repository).

## 0.19.3 — 2026-11-21

- **`dk scratch --verify` no longer says `cleanup: clean` from a subdirectory.** `--cleanup` and `--verify` scanned from the shell's directory down, so after a `--create` at the project root, a run from `src/` missed `__design-kit__/` and the route line and reported clean. Both now run from the project root. `--detect` and `--create` still use the shell's directory, which in a monorepo is the app's own. Cleanup also finds a marked `routes/web.php` at any depth, so a Laravel app in a subdirectory is cleaned from the root. Standing: gate (`dk.test.sh`, `codebase.test.sh`; both new cases fail on 0.19.2).
- **Text fixes.** Contrast is measured wherever `dk check` runs (axe's `E3.color-contrast`). The design and slides skills and the README said nothing measured it, or that `/design-kit:system` did, and it does not. The artifact skill no longer says pages have no comment channel; the Notes button is one, and notes do not travel with a shared copy. `/design-kit:in-codebase` settles every `no token` drift row in one question round instead of one call per row, and labels the drift table's run order **recorded**, not **gate**. `/design-kit:system`'s CLAUDE.md offer is step 5. The README names Motion and Film beside the five picker skills.

## 0.19.2 — 2026-11-17

- **`dk notes --shot` gives the browser 60 s (was 30).** On a CI runner the headless Chrome behind a note screenshot ran past 30 s on a cold first start, so the shot failed with exit 4 and nothing was captured; a warm browser takes well under a second (0.2 s, three local runs). A user's first `--shot` on a cold machine paid the same cost. A browser that truly hangs now waits 60 s before the same exit-4 line.
- Standing: recorded — no test waits out the limit (it would cost a minute per run).

## 0.19.1 — 2026-11-17

- **`/design-kit:in-codebase` no longer deletes the scratch page right after the pick.** The page stays up while any follow-up question about it is open, and cleanup is offered last as its own question ("Remove the scratch page now" / "Keep it while I build"). Kept, the skill says the `__design-kit__` paths remain and offers the cleanup again once the real page renders. Before, step 6 ran `scratch --cleanup` the moment the user picked, so the page vanished while the agent was still asking about it.
- Standing: agent-graded (skill text); `scratch --verify` still gates the cleanup once chosen.

## 0.19.0 — 2026-11-16

- **`/design-kit:system` drafts a design contract.** For a repo target, a new step 4 writes `contract.json` beside `tokens.json` from the component inventory (the card or panel primitive as `surface`, its folder as `primitives`, layout files as `shell.owner`, the UI root as `scope`) and asks once to keep, edit or skip it. It never names a component the inventory did not find. Shape and readers: `skills/system/references/contract.md`. ui-ux 0.35.0's `contract-check` hook and its engineer and reviewer read it.
- Standing: agent-graded (skill text); the file's readers are gated on their side.

## 0.18.1 — 2026-11-16

- **`dk check` waits up to 30 s for a cold browser's first answer** (was 10 s, the default for every command). On CI runners a fresh Chrome took longer than 10 s to answer its first command in 2 of 3 runs, so the clean fixture read "the browser failed (no answer from the browser in time)" and nothing was checked. Later commands keep their own limits, and the whole run keeps its 60 s cap.
- Standing: gate for the run (`scripts/__tests__/check.test.sh`); the timing itself is not measured by any harness.

## 0.18.0 — 2026-11-15

- **A board holds 3 artboards by default, up to 5, and never more than 6.** The builder refused anything but 2 to 4. It now accepts 2 to 6, and `--screens` defaults to 3 and is clamped to 2-6: ask for 4 or 5 when the directions are really different. A spec with 1 or 7 artboards still fails with exit 2, and the message names the bound. The reason: taskmaster's mockup page and this board now state one count rule, where they disagreed (3 against 2 to 4). The numbers are a judgment that matches what other design tools ship, not a measured optimum; the sources are in the marketplace repository's `rationale/derivations/plugin-taskmaster.md`, under "count rule".

Standing: gate for the bound (`scripts/__tests__/board-build.test.sh`: six artboards build, seven are refused); the default of 3 and when to go to 4 or 5 are agent-graded.

## 0.17.0 — 2026-11-14

- **Everything design-kit writes now sits in `.cc-artifacts/design-kit/`, so one ignore line covers it.** `.design-kit/` (decks, boards, artifacts, previews, shots, reviews, the motion and film workspaces, `workshop.json`, `decisions.jsonl`, `notes.jsonl`, `usage.jsonl`, `.cache/`, `.checks/`, `.notes/` and the server's `.preview.*` files) moved to `.cc-artifacts/design-kit/`, and `design-system/` (`tokens.json`, `DESIGN-SYSTEM.md`, `components.json`, `kit.html`, `DECISIONS.md`) to `.cc-artifacts/design-kit/design-system/`. `__design-kit__/`, the scratch entry inside your source tree, did not move. The `dk.sh` managed `.gitignore` block now names `.cc-artifacts/design-kit/`, so the design system is ignored too; `git add -f` it to keep it in git. `serve.py`, `preview.sh`, every builder and `snapshot.sh` default to the new folder, the gallery does not list the `design-system/` folder now inside its docroot, and the `/design-kit:system` skill's default `--out`, its `.gitignore` check (now `.cc-artifacts/`) and every skill's paths follow.
- **An older project keeps its work.** The first `dk` verb in a project that has only `.design-kit/` copies `workshop.json`, `decisions.jsonl`, `notes.jsonl`, `usage.jsonl`, `boards/`, `decks/` and `artifacts/` (with `.versions/`) into the new folder once, and repoints the paths `workshop.json` holds at the copies. Caches, server state, shots, check results and the motion and film workspaces start fresh; the motion and film skills copy an older workspace over before resuming it. Every reader of the design system (`dk check`, the board, deck and drift tokens, the scaffold's `components.json`, the gallery badge, `dk-usage.sh`) takes a `design-system/` file while the new folder lacks it, and `dk decision --record` carries `DECISIONS.md` over before appending. The unread-pick hook reads `.design-kit/` until the new folder exists, and `dk review --base <ref>` reads a ref's `.design-kit/shots/` when it holds no shots at the new path. Nothing writes to, moves or deletes `.design-kit/` or `design-system/`, and the managed `.gitignore` block keeps naming `.design-kit/` while it exists, since it may hold a signed-in session under `auth/`.
- **The hook's shared phase blocks changed.** `hooks/unread-pick.sh` reads this session's phase sentinel at `.cc-artifacts/cc-phase/<session>.json`, else the `.claude/cc-phase/` copy plugins wrote before 2026-11-14, and sweeps expired sentinels in both.
- What you lose: `--pptx` asks to download `pptxgenjs` again, into the new `.cache/`. A preview server started before the update keeps port 8124 until it idles out (4 hours) or `bash <plugin>/scripts/preview.sh --docroot .design-kit --stop` ends it; until then `dk` reports that the server did not start. A script run on its own (not through `dk`) before the first `dk` verb creates the new folder, and the one-time copy then does not run.

Standing: gate — `dk.test.sh` (an old-only project: the pick read, the copy made once without caches or workspaces, `workshop.json` repointed, the old tokens checked, the ledger carried over, `.design-kit/` kept ignored, the old folders byte-identical), `unread-pick.test.sh` (an old-only pick announced, silent once the new folder exists, a legacy phase sentinel read), and the fallback cases in `board-build`, `deck-build`, `codebase`, `handoff`, `dk-usage`, `serve` and `snapshot`'s harnesses. That a skill copies an older motion or film workspace before resuming it is agent-graded.

## 0.16.0 — 2026-11-13

- **`dk check <page>` looks at a page in a real browser before you do.** A deck, board or artifact was written and shown with nothing looking at the rendered result first. `dk check <page> [--widths 375,768,1280]` now loads it in the Chromium-family browser the plugin already finds, at each width (a board: each artboard at its own frame size; a deck: every slide), and prints one escaped JSON object per line: each finding, notes (`change`, `not checked`, `skipped`, `dropped`, `capped`), and a summary naming the PNGs it saved under `.design-kit/.checks/shots/`, so no page text reads as the tool's own words. Exit 0 clean, 1 findings, 2 bad arguments, 4 not checked. It reports: a blank page, failed or off-machine requests, console errors and uncaught exceptions (E1); sideways overflow, content cut off past the viewport, slide or artboard, text cut by `overflow: hidden`, overlapping text, targets under 24×24 px, a missing viewport meta at phone widths (E2); axe-core's serious and critical violations (E3); lorem ipsum, TODO, "your name here" and the like, "Item 1"-style labels, three identical sibling rows, empty tables and lists, two identical artboards (E4); and how much of the widest shot changed since the last check, or since an artifact's previous version, and where (E6, the share and box need Pillow). A plain page takes under a second for three widths; a run stops at 60 s, every wait included. Nothing leaves the machine during a check (a dead proxy that wins over the environment's, no DNS, no WebRTC UDP), downloads are refused and dialogs accepted. `dk check` with no page is still the design-system line. The `artifact`, `design` and `slides` skills run it before presenting, fix what it shows, run it once more and name what is left.
- **The check runs where the page's script cannot reach it.** axe-core and `scripts/check.js` are evaluated in an isolated world of the page over DevTools, and the findings come back the same way: no route serves the check or takes findings, so a script on the page cannot preset its answer, post forged findings or hide real ones, and a server started before this version checks as well. Results and shots live in `.design-kit/.checks/`, a dot folder: never served, never a reload; those of deleted pages are dropped. `GET /_checks?page=` (loopback) feeds a line in the Notes panel: "Checked … UTC: N findings" or "Not checked". The reload client is unchanged at 758 bytes.
- **Fewer false findings, bounded output.** A one-line ellipsis that fits, an off-canvas drawer, a fixed bar over scrolling text, copy such as "Track your order here" and a TODO inside `pre` or `code` are no longer reported. Browser-event findings stop at ten per id with a `dropped` count; past 4000 elements, 8 artboards or 60 slides a note names what was not checked; a board's sizes and ids and an artifact's version slug are bounded before use; the sandbox hint appears only when the browser never answered, as a question for the user.
- **axe-core 4.14.0 is vendored** under `vendor/axe-core/` (Deque Systems, MPL-2.0, 652 KB, unmodified, with its licence files), used only by a check.
- The artifact shell's `--warn` colour moved from `#a86400` to `#975a00`: on a card it measured 4.1:1, under the 4.5:1 body-text minimum, and the new check flagged every warn pill. In dark mode the ok, warn and bad pills measured 2.5 to 3.4:1; they now have dark values (`#5fc48f`, `#e0a43c`, `#f2847c`, 6.6:1 or more on both surfaces).
- What is not closed: a check finds what it measures, not what a reviewer would; it renders light mode at first paint, so dark mode, hover and focus states go unchecked; E6 and the PNGs show a deck's first slide; a page's own script still runs while it is measured and can change what is measured (hide a defect, keep the browser busy, reach loopback services such as `POST /_note`), so a clean check is not proof; a page that needs a CDN font or image is checked without it.

Standing: gate — `scripts/__tests__/check.test.sh` (a clean page with no finding, one fixture per check id tripping that id alone at the widths it should, a deck, a board, a hung page, E6 with and without Pillow, JSON-only escaped output, a preset answer and a forged post, hostile metas, dialogs, downloads, WebRTC, a console flood, the caps, pruning, an older server, the removed routes, never-served results, the vendored file's sha256; the browser half skips without a browser). That a skill runs the check and acts on it is agent-graded.

## 0.15.0 — 2026-11-12

- **Leave a note on any element of a served page, and the session reads it.** Feedback on a deck or artifact had to be typed into the chat, describing the element in words. Every page the preview server serves live (decks, boards, artifacts, previews; not the gallery) now has a small **Notes** button, bottom right, and **Alt+N**: point at an element (it is outlined), click it, or Tab to it and press Enter, and type a note; "Note on this page" leaves one on no element; Escape cancels. The panel lists the page's notes with status and reply. A note lands in `.design-kit/notes.jsonl` through a new `POST /_note` with `/_decision`'s guards (loopback only even in LAN mode, loopback `Host` and `Origin`, an `X-Design-Kit-Note` header, at most 8 KiB of JSON) with a CSS selector, tag, text and box for the element, the viewport, the page's colour scheme and the last five console errors, every field clamped. On a board, Pick works as before. The reload client grew from 702 to 758 bytes to import the script from the server's own origin; a headless browser, `?static=1`, a file, another server and a phone on the LAN get no widget.
- **`dk notes`** prints unread notes as one JSON object per line and marks them handed out (`--all` lists all). `dk notes --wait` blocks until a note or an unconsumed board pick arrives (exit 3 after `--timeout`, default 600 s), so run in the background it brings the session back when you click Send. `dk notes --reply ID --status addressed|dismissed --text "…"` answers a note, and the page shows the answer on its next load. `dk notes --shot ID` saves a PNG of the page with the element outlined into `.design-kit/.notes/`, through the Chromium-family browser `board-export.sh` already finds; with none it says so and exits 4. The `design`, `artifact` and `slides` skills start the wait after giving the URL and reply to each note they handle.
- **The unread-pick hook counts unread notes** and names `dk.sh notes`; it never prints note text, a selector or a page path. A pick's board name, which a page also posts, is now printed only when it is a plain file name.
- **Review fixes before release.** `dk notes --wait` printed a pick's page-posted prompt raw after the rows, where newlines and escape codes could forge a row; it now prints the pick as one escaped JSON line, and the next wait waits past a pick it already printed instead of returning it forever. Note rows now escape what taskmaster's reader escapes (controls, bidi and zero-width characters, line separators, variation selectors, Hangul fillers, the blank Braille cell). A note is marked handed out only after it is printed, and a note handed out 15 minutes ago that is still open is unread again, so a killed reader no longer swallows it (the hook counts the same way). `--shot` takes the id it checked, refuses `--shot` mixed with any other option or given twice (exit 2: `--shot ../../x --shot <id>` used to write outside `.notes/`), runs Chrome with its sandbox on (off as root or with `DESIGN_KIT_BROWSER_NO_SANDBOX=1`), in a throwaway profile instead of yours, for at most 30 s, and reports a browser that fails. The server refuses a note with no text (400), stores a lone surrogate as `?` instead of dropping the connection, clamps numbers to ±10,000,000, answers 507 once `notes.jsonl` or `decisions.jsonl` would pass 2 MiB and a JSON 500 when a write fails, and never follows `notes.jsonl` through a symlink; `dk notes` rewrites through a fresh temp file and keeps lines it cannot parse. The hook names a pick's board only when the name is plain ASCII, at most 64 characters and a file in `.design-kit/boards/`, and the artboard only from 1 to 99; otherwise it gives a count. In the widget, Alt+N typed in a text field is the field's (macOS Option+N types ñ), turning the widget off keeps the draft, a console object with no `toString` no longer throws into the page, text is cut by code point, the `--shot` outline follows a late layout shift, and the outline script imports from the page's own origin.
- What is not closed: a page carrying third-party script can post a note from the same origin; note text is what someone typed, not verified; a selector built on element order goes stale when the page changes; notes do not travel with an exported, zipped or published page.

Standing: gate — `serve.test.sh` (the route's accept, six rejects and clamps, `/_notes`, `/_note.js`, the injected import and its size, `?_outline=`, `notes.jsonl` never served, a LAN peer with the key refused), `dk.test.sh` (every `dk notes` mode, a real `--shot` where a browser exists) and `unread-pick.test.sh` (a count, and none of an instruction-shaped note's text, selector or page). The widget in a browser was run in Chromium on 2026-11-13, before and after the review fixes (recorded); no harness drives it. That the model acts on a note is agent-graded.

## 0.14.0 — 2026-11-12

- **A LAN server asks other devices for a key.** `--lan` let anyone on the network who found the port read every page under `.design-kit/`. A LAN server now keeps a random key in `.design-kit/.preview.key` (mode 0600, never served), and `preview.sh`, `serve.py` and every `dk` verb that prints a URL while LAN mode is on print it with `?key=…`. Any device but this machine's loopback needs that key once, then an `HttpOnly`, `SameSite=Strict` cookie; with neither it gets 403, `/_events` and `/_index.json` included. `/_decision` still refuses every other device, key or not. A restart keeps the key; `dk serve --stop` deletes it, so the next LAN start prints a new URL. The first keyed visit is a small page that sets the cookie and refreshes to the clean URL, not a 303: in Chrome a 303 left a link followed from another site on 403, reload included. What you lose: a LAN URL without its key no longer opens, so a phone needs the whole printed URL. Not closed: the server speaks plain HTTP, so the key crosses your network in clear, and it sits in the phone's history and anywhere the URL is pasted.
- **Every server exits after 4 hours idle.** A server started in one session kept its port, and the files under it readable, for as long as the machine stayed up. It now exits after `DESIGN_KIT_IDLE_MINUTES` (default 240; `0` turns it off) with no request and no open page, LAN or not; an open tab counts as open, since its reload client holds a stream. The pid and URL files stay behind, as after a LAN expiry, and the next `dk` verb starts a fresh server. What you lose: a server left running with no tab open for longer than that, unless you set `0`.
- **An open page says when the server is gone, and comes back with it.** The page gave no sign that the server had stopped. The injected reload client now shows a small "Preview server stopped; retrying" bar (`role="status"`, no animation), retries after 1, 2, 4 … 30 seconds, and reloads once the server answers, so a change written meanwhile shows. It grew from 170 to 702 bytes on every served page. A headless browser and `?static=1` still get no client.
- `serve.py`'s header no longer names a restore script; none exists.
- **Review fixes before release.** A request written in absolute form (`GET http://x//auth/walk.json`) was checked as one path and served as another, so `auth/walk.json`, `.preview.key` and `decisions.jsonl` came back 200; `HEAD` skipped the check entirely. One parse of the request target now feeds the check and the open, for `GET` and `HEAD`. Any other malformed cookie in the same header (`theme=dark mode`, a valueless cookie) used to void the key cookie and leave a phone on 403; cookies are now split by hand. `--stop` and a `--lan` restart killed whatever process held the recorded pid; they now act only when `ps` (else `/proc`) shows `serve.py` on this docroot, and a live pid neither can name stops the launcher with exit 6, signalling nothing. A server that ends itself removes its pid, URL and bind files, and `dk status` no longer prints the URL of a dead server. A request refused for want of the key no longer keeps an idle server up, and `POST` now meets the key gate first. A symlink at `.preview.key` was followed for the read, the `chmod` and the write; it is now replaced, never followed. Standing: gate — `serve.test.sh` and `preview.test.sh`, each case red before its fix.

Standing: gate — `scripts/__tests__/serve.test.sh` (the key as a unit, and end to end from this machine's network address, which skips on a machine without one; the reload client's injected text and size) and `preview.test.sh` (the idle limit in both modes, and `0`). Not measured by any harness: the bar's behaviour in a browser and a keyed link followed from another site; both were run once in Chrome on 2026-11-12 (recorded). A second physical device was not tried.

## 0.13.2 — 2026-11-12

- **`unread-pick.sh` reads only this session's phase sentinel** (`.claude/cc-phase/<session>.json`, written by taskmaster 0.56.0's `phase-sentinel.sh`). A build phase declared by another session in the same repo no longer silences the unread-pick line. Its pasted phase-file and phase-guard blocks are now held byte-for-byte to the shared blocks by a gate. Standing: gate; `scripts/__tests__/unread-pick.test.sh`.

## 0.13.1 — 2026-11-11

- **The preview server no longer hands out session and state files.** `scripts/serve.py` returned every file under `.design-kit/`, so the saved login session the README keeps at `.design-kit/auth/walk.json`, `workshop.json`, `usage.jsonl`, old artifact versions and directory listings were readable by any local client, and by the whole network under `--lan`. It now answers 404 for a dot-prefixed file or folder, `auth/`, those state files, `*.versions.json` and any directory listing. Pages, images and other assets are served as before, so a signed-in screenshot under `.design-kit/` is still readable by whoever can reach the port.
- **LAN mode ends, and says when it is on.** After one `--lan`, every later command reused the network-wide server with no word about it, in later sessions too. A LAN server now exits after 60 minutes (`DESIGN_KIT_LAN_MINUTES`, `0` for no limit), and a command that reuses one prints that LAN mode is still on. `dk share <page> --lan` while a loopback server was running printed a `127.0.0.1` URL no other device could open; it now restarts the server on the network address.
- **`/_decision` refuses a page that is not this machine's own.** It checked the client address and a header only, so a site whose DNS name was rebound to `127.0.0.1` could plant a pick and its prompt text. It now also requires a loopback `Host` and, when the browser sends one, a loopback `Origin`. Not closed: a page served by this server (a bundled artifact carrying third-party script) can still post.
- **An open gallery no longer blocks picks.** Each gallery thumbnail held a live-reload connection; with six or more pages the browser's per-host limit was reached and a board's pick in another tab was never recorded. Thumbnails now load without live reload.

Standing: gate — `scripts/__tests__/serve.test.sh` and `preview.test.sh`; the LAN half skips on a machine with no network address.

## 0.13.0 — 2026-11-09

- **`scripts/motion-check.mjs` — the motion recorder, shipped, with the motion skill's rules as checks.** It drives the project's own Playwright (or `NODE_PATH`'s) on a stepped fake clock, seeks every CSS and Web Animations animation per frame (one the page pauses stays paused; one past its end is finished, so a `.finished` chain runs), drives a page's `__start`/`__tick`, and with `--frames` writes the PNGs, plus `loop-time.json` when the page defines `__start`/`__tick`, so `/design-kit:motion` no longer writes a recorder per project. It exits 1 on an animated layout property (an inline visual property changed 3+ times by JavaScript counts; a `display` or `z-index` swap does not), a CSS animation or transition outside 500–1100 ms (`--min-ms`/`--max-ms`; 16 ms or less is a reset), blur above 14 px (`--max-blur`), or anything but opacity moving under `prefers-reduced-motion: reduce`; paint properties and `transition: all` warn. `--static <file.html>` checks the CSS rules, local stylesheets and scripts with no browser: a 0s time moves nothing, a `var()`/`calc()` time is noted and not judged, `@media not (prefers-reduced-motion: reduce)` is the motion branch, and the reduce path is an `@media` query or a `matchMedia()` test, never the words in a comment. Exit 3 names a missing Playwright or a Chromium it can launch (its own, `--browser`/`DESIGN_KIT_BROWSER`, then the installed Chrome) and installs nothing; exit 4 is a page that did not load or did not animate. Standing: gate where run — `scripts/__tests__/motion-check.test.sh`. Not checked: duration of JavaScript-driven motion, a custom property feeding a transform, a JavaScript `pause()` after the recorder took an animation over, motion started by hover or click; seam, overflow, empty-beat and rest stay agent-graded.
- **`dk drift --print-hook`** prints a `PostToolUse` hook for `.claude/settings.json` that runs `handoff-drift.py --scan --ci` on each edited file and hands Claude the drift table (exit 2) on a hit; a clean or unscanned file, a project with no tokens and a malformed payload stay silent. It prints, installs nothing and writes nothing into the project; the snippet names this version's path, so re-run it after an update. Standing: gate — `drift.test.sh` runs the printed command against those payloads.
- **`/design-kit:system` gains a rendered source** (`--source rendered`, `scripts/system-render.mjs`): the page loaded in the project's own Playwright Chromium after its JavaScript ran, computed colours, font families and sizes, padding, gaps and radii of every visible element and of `html` read (an element under an `opacity: 0` ancestor is not visible; margins are not read, since a computed `margin: auto` is a viewport width), colours within RGB distance 8 merged, values on fewer than two elements dropped except the `html`/`body` background, written in `tokens.json`'s shape with `uses` (elements), the colour's `roles` and the elements as sources, plus a new `typography.size` group. `DESIGN-SYSTEM.md` lists dark mode, motion, shadows and components under `## Not read`, never as not found, and `dk system --source rendered` renders once and passes exit 3 and 4 through. Token names are the values (`color.1f2937`), never roles. `--dump-samples` / `--samples` re-cluster a saved read with no browser. The idea is dembrandt's (computed styles to DTCG tokens); no code was copied. Standing: gate where run — `scripts/__tests__/system-render.test.sh`. `dk check` still re-reads the repo, so after a rendered or url run its lines are not drift.

## 0.12.5 — 2026-10-31

- **DTCG Format Module 2025.10 is named as the final report it is.** The README, the `system` skill and `references/tokens-format.md` called 2025.10 a draft carrying "Do not attempt to implement this version". 2025.10 is a Final Community Group Report of 28 October 2025 that says it is intended for implementation. The warning is on the later editor's draft at designtokens.org/tr/drafts/format/. The places `tokens.json` diverges from 2025.10 are unchanged and now complete: colour, dimension and duration values, named easings and shadows stay the strings the source wrote. The README had said "exactly two places", which left out duration, easings and shadows. No change to what the script writes.

## 0.12.4 — 2026-10-28

- **The `system` skill's description now reads in short, plain sentences.** Same sources and outputs; it keeps the words the model matches it on.

## 0.12.3 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/artifact-bundle.py`, `scripts/board-build.py`, `scripts/codebase-scaffold.sh`, `scripts/deck-build.py`, `scripts/deck-export-pptx.mjs`, `scripts/dk.sh`, `scripts/handoff-drift.py`, `scripts/scaffold-fill.py`, `scripts/serve.py`, `scripts/snapshot.sh`, `scripts/system-extract.py`; `hooks/unread-pick.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain. `--help` of `scripts/snapshot.sh` no longer prints the history prose; usage, flags and exit codes are unchanged.

## 0.12.2 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/unread-pick.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-design-kit.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.12.1 — 2026-10-26

- **`film.py sheet` tiles start at 0 and the index carries each tile's real time.** It sampled with ffmpeg's `fps=` filter, which picks a frame mid-interval (the first tile of a 16-frame sheet over 6 s was 0.167 s, not 0) and re-stamps frames onto its own grid, so the index's times did not match the pictures a reviewer cites. It now selects the first frame of each interval, frame 0 included, and `index.json` lists `tile_times_s` read from the selected frames. Standing: gate — `film.test.sh`; a mutation back to `fps=` fails it.
- **The five ffmpeg cases now run, with positive cases.** First run with ffmpeg 8.0.1 on 2026-10-26: all pass. `pops` now has to find a one-frame white flash at frame 45, and `cuts` a real cut at 2.0 s in a two-source concat, besides passing a clean clip. CI still has no ffmpeg, so there they skip as before.

## 0.12.0 — 2026-10-26

- **`/design-kit:film` — a product film from a brief.** Demo, launch film, explainer or beat-synced reel rendered from code (HyperFrames by default, Remotion, or hand-rolled `seek(t)` HTML), with music, sound effects or voice, for X, 16:9 or 9:16. The order is the skill: brief with every blank decided and logged, tools checked, facts pulled into `facts.json`, the UI captured at 2x, a 3-second draft render, sound first, three storyboard directions, a style lock from three stills, a build where every value is computed from the frame, review rounds by a fresh blind subagent each round, a muted-viewer test, then delivery with a ledger. Remotion's company licence (for-profit organisations over 3 employees) is asked about before it is chosen; HyperFrames' and Remotion's own agent skills are offered, not restated. Adapted from a "Motion Studio" brief the user supplied, plus pipeline facts from the 703 prompts in [yihui-dev/awesome-opus5-5-videos](https://github.com/yihui-dev/awesome-opus5-5-videos) @92aee2f (MIT list; each prompt belongs to its creator, so none is reproduced).
- **`scripts/film.py`** carries the measurable steps: `doctor` (exit 3 names a missing tool), `music` (a seeded, beat-gridded 48 kHz WAV that writes its grid into `timing.json`), `beats` (tempo, beats and drop of a track; `--verify` holds a grid to within a frame), `peak` (where an effect's peak sits after its file start), `cuts`, `sheet`, `loudness` (two-pass loudnorm to −14 LUFS under −1 dBTP, re-measured after the AAC encode), `pops`, and `check` (every on-screen line traced to `facts.json` with no stray number, holds, cuts and actions on the beat, 4.5:1 text pairs, six colours, the bottom 8%, overlaps, and with `--video` duration, fps, size, H.264/yuv420p, AAC 48 kHz and moov-before-mdat). Standing: gate — `scripts/__tests__/film.test.sh` (19 cases). The five ffmpeg cases skip where ffmpeg is absent and were NOT run where this was written; the beat detector held ten tempos from 60 to 190 BPM within 0.23 frames of the synthesized grid, and without `--bpm-hint` reads a 174 BPM track as half-time.
- **`/design-kit:motion`'s X MP4 opens on the loaded frame.** X shows frame 0 as the thumbnail, so the empty first frame posted a blank card; the seamless loop's window now starts at the rest frame for that file, and the GIFs keep the empty start. Standing: agent-graded.

## 0.11.0 — 2026-10-26

- **`/design-kit:motion` — a static design, alive.** A new skill rebuilds a Figma frame, dashboard, card set or screenshot as an exact stage under `.design-kit/motion/<slug>/`, animates it from the empty state with a story per visual, and exports `<name>-x.mp4`, `<name>-loop.gif` and `<name>-800x500.gif` from a fake-clock Playwright capture through `ffmpeg`; on a website it runs the same stories on bento and feature cards. Frames go in the dot directory `.frames/`, which the preview server neither lists nor watches, and the capture loads `?capture&static=1` so the live-reload stream is not injected. Needs Node with Playwright's Chromium, `ffmpeg`, and a Figma token for a Figma source. Standing: agent-graded — the PSNR, overflow, seam, empty-beat and rest checks are the model's to run; no script captures or encodes yet. Credit: adapted from `design-to-motion` in [elayadesign/ai-design-skills](https://github.com/elayadesign/ai-design-skills) @a2735a3 (MIT, © 2026 Elaya), restructured; unmeasured.
- **Copy that explains the layout is a layout defect.** The design skill's rules now say to cut taglines, helper text and secondary labels and fix the artboard's hierarchy or grouping instead; an input's label, a field's required format, error text and units stay. Standing: agent-graded.

## 0.10.1 — 2026-10-15

- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** The artifact, design, in-codebase and slides skills' `dk.sh`, `handoff-drift.py` and `deck-build.py` lines passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.10.0 — 2026-10-15

- **The board reads oklch, hsl() and rgb() tokens, and says when it maps no colour.** `board-build.py` read a hex accent only, so a Tailwind v4 `@theme` in oklch, which `/design-kit:system` passes through to `tokens.json` as written, drew the board in the default blue without a word, as it did in a real session. The accent now comes from a hex, `rgb()`, `hsl()` or `oklch()` value, and a token file that maps no accent prints `tokens: no colour mapped from <file>` on stderr. The stock Laravel starter kit also needed a `/design-kit:system` fix. Its `@theme inline` sets `--color-primary: var(--primary)` and `:root` sets `--primary` itself; both name the path `color.primary`, so the token came out as the alias `{color.primary}`, pointing at itself. The `:root` value now replaces that self-reference, and `.dark`'s value stays in the token's dark mode. A reference that loops or names an undeclared property is dropped with a `system-extract: … alias dropped` line on stderr, never written as a cycle. Residual: `oklab()`, `lab()`, `lch()`, `color()` and an alias to another token, such as `{color.clay-500}`, still read as no colour on the board. Standing: gate — `board-build.test.sh` runs an oklch `@theme` and a stock-kit-shaped `app.css` through `system-extract.py` into the board, checks sRGB red, green and blue written four ways, and checks the warning. `system-extract.test.sh` checks the dark mode, the dropped cycle and the dropped undefined reference. The oklch and stock-shaped cases fail against 0.9.4.
- **in-codebase renders a Laravel + Inertia app as Inertia.** Every Laravel app got a Blade view and a `Route::view`, which cannot render a React or Vue component. With composer's `inertiajs/inertia-laravel` plus `@inertiajs/react` or `@inertiajs/vue3` installed, `--detect` now prints `stack=laravel-inertia-react|vue`, and `--create` writes `resources/js/pages/__design-kit__/<slug>.tsx` (`.jsx`, `.vue`) and a marked `Route::inertia` line. The page names its own bare layout, because a page-level layout outranks `createInertiaApp`'s default `layout`, which in the starter kits wraps every unnamed page in the signed-in shell. React takes that layout in an array, because Inertia 3 reads a bare arrow there as a layout callback. Laravel's `dev_url` is `.env`'s `APP_URL`, the only key read; it fell back to `127.0.0.1:8000`, which a Herd- or lerd-served site does not answer. A cloned repo's `.env` is untrusted, so the value is assigned and never re-parsed by a shell, and one carrying a quote, `;`, `#`, `$` or a space is refused for `127.0.0.1:8000`. Plain Laravel keeps the Blade path. Residual: the Svelte adapter stays Blade, and an `APP_URL` the app is not served on is printed as is. Standing: gate — `codebase.test.sh` drives React and Vue Inertia fixtures and checks that no other `.env` value reaches the output and that an `APP_URL` carrying `';id>…;#` runs nothing and is refused; that case fails against the pre-fix scaffold, which ran the command.
- **The scratch page's Tailwind classes compile.** dk.sh gitignores `__design-kit__/`, and Tailwind v4's automatic source detection skips gitignored paths, so the page rendered with only the classes used elsewhere in the app. When the entry stylesheet imports Tailwind v4, `--create` now appends one marked `@source` line naming the scratch dir, once; cleanup strips it and `--verify` lists it while it remains. Every appended line keeps the file's own final-newline state. Before this fix, a `routes/web.php` with no final newline had the route joined to its last real line, and cleanup then deleted that route. Residual: Nuxt's stylesheet, and a Laravel entry stylesheet other than `resources/css/app.css`, get no line. Standing: gate — `codebase.test.sh` scaffolds then cleans up and `cmp`s the stylesheet and routes file against the originals, with and without a final newline; a Tailwind v3 stylesheet stays untouched, including one that imports `tailwindcss/utilities` (that case failed against the first cut of this fix). The no-newline routes case fails against 0.9.4.
- design's next-step offer passes the board ref, `/design-kit:in-codebase <board>#board=N`. The pick is consumed by then, so a bare entry found none. The offer marks in-codebase "(Recommended)" only when drift is plausible: no `tokens.json`, a handoff bundle, or a board on the neutral defaults. Otherwise "Build it now" is recommended, because a render that finds no drift is thrown away when the real build starts. Standing: agent-graded.
- **`dk decision --record` dates a line once.** It put today's date in front of whatever it was given, so a line written in the file's own `YYYY-MM-DD — …` shape landed in `design-system/DECISIONS.md` as `- <date> — <date> — board …`, as it did in a real session. A leading `YYYY-MM-DD` followed by a spaced em dash, en dash or hyphen is now dropped and today's date stands. Residual: a leading date with no dash after it stays in the text, and so does a date-named slug such as `2001-02-03-hero.html`. Standing: gate — `dk.test.sh` records a dated line and a date-named slug; the first fails against 0.9.3.

## 0.9.3 — 2026-10-03

- in-codebase says where the scaffold's comments belong: the prop signatures, `gap:` lines and commented-out renders live only on the throwaway `__design-kit__/` page that cleanup removes, and none is copied into the real component. With code-review installed, a full rewrite of that page can be denied for its comment volume (mostly the prop-signature blocks), so the skill tells the model to change it with Edit around them. The scaffold itself is unchanged.
- **Shared-block comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/unread-pick.sh` and `scripts/dk.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. Both scripts parse to the same code as before, compared by bash's own parser with comments ignored.

## 0.9.2 — 2026-10-01

- Test harnesses only; nothing an installer runs changed. The local server the system-extract harness starts is now stopped when the harness ends, and the snapshot harness's two server-start failures name a crashed server where they blamed a busy port. The background-server one prints that server's last stderr lines; the review one cannot, because `preview.sh` discards its server's stderr.

## 0.9.1 — 2026-10-01

- The plugin description calls the five entries skills, as the README has since 0.9.0. No behaviour change.

## 0.9.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_design_kit_pick`, `cc_remind`, under `/config` (or `/plugin configure design-kit`), each with today's default. The environment variable (`CC_DESIGN_KIT_PICK`, `CC_REMIND`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.8.0 — 2026-09-29

### Changed
- **The five slash entries are now the skills themselves.** `slides`, `design`,
  `in-codebase`, `system` and `artifact` each shipped as a command and a skill of one name,
  and the command hid the skill: `claude plugin details` listed ten skills, and a session
  asked to quote its listing returned the commands' descriptions, never the skills' "Use
  when" lines. The five command files are gone. Each skill now carries the command's
  `argument-hint` and its entry steps as a first `## Entry: /design-kit:<name>` section, so
  `/design-kit:<name> <args>` works unchanged and the listing shows each skill's own "Use
  when" description. Standing: **gate** — validate.sh's `pc_cmd_skill_shadow` fails a
  same-name `commands/<n>.md` + `skills/<n>/SKILL.md` pair (escape `<!-- shadow-ok: <why> -->`).
- **An Entry section runs only when a new deck, board, render, extraction or artifact
  starts.** The model and routing rules now load these skills mid-task with no arguments;
  a mid-task load skips to the next section instead of consuming an unread pick or opening
  a question. Standing: **recorded** — prose the model follows; nothing checks it.
- The design command's "Local twin of the host's `/design`" line was not carried: the
  skill's opening paragraph already said it and now adds "needs no sign-in". That paragraph
  keeps the `<!-- host-ok -->` marker it already had; the command's own marker is gone.
  `design` is not a name the host-overlap check knows, so neither marker silenced anything.

## 0.7.1 — 2026-09-29

### Fixed
- **The snapshot harness no longer fails on a busy port.** Its first review silently used the
  default preview port 8124, so a running design-kit preview or a second copy of the test made
  it exit with `server did not start (port 8124 busy?)`; a port picked free could also be taken
  before the server bound it. Every server start now takes a fresh port and retries up to five
  times. Test-only: nothing users run changed. Standing: **recorded** — 10/10 by hand with 8124
  held and a second copy running; CI runs the harness but never collides a port.

## 0.7.0 — 2026-09-26

### Fixed
- **A `dk-dialog` no longer escapes its artboard.** `.dk-frame` had no `position`, so the
  dialog's `position:absolute; inset:0` resolved against the canvas and the overlay landed
  outside the frame. Found by a headless `/design-kit:design` run on a game brief, which
  patched it in the spec's `css` and reported it (`rationale/2026-09-26-design-kit-game-sim/`).
  The frame is now `position:relative`; `board-build.test.sh` asserts it. Standing: **gate**.

### Added
- **Play primitives and a second accent.** `dk-cells` (a grid of square 44px-floor buttons on
  the radius and spacing knobs), `dk-note` (a designer's annotation inside the frame, for a
  duration, a runtime, a face the board cannot load) and `--dk-accent-2`, 170° from the first
  accent so both follow the hue knob and a colour-blind reader can still tell two sides apart.
  Two headless runs on a tic-tac-toe brief hand-wrote all three; the shell now carries them.
  `board-build.test.sh` asserts they render. Standing: **gate** for presence, **recorded** for use.
- **The design skill says what a game brief diverges on.** First screen (board or pick), where
  turn and result feedback lives (banner, the pieces, the surface), how a result is announced;
  a nav, sidebar, stat tile or data table on such a brief is the primitive set leaking in. Four
  rules the raw-brief run got wrong: a sprite is a character with states, not a glyph; motion
  must read on a still frame (`dk-note` beside a frozen element; Lottie/Rive cannot load); a
  game's real content is names, score, round, winning line and who starts next, not an invented
  timer or lobby; the board cannot show a display face, so name it in a note and decide it in
  the token file. `/design-kit:design` reads "game" and "play" as `phone`. Standing:
  **agent-graded**. Measured n=1 per arm: with the raw ten-word brief the drafter produced a
  CRM with a board in it; with a research-derived brief it produced two drawn characters with
  states on phone frames — and so did the base model with no plugin at all. The brief carried
  the design; the plugin carries the mechanism (knobs, pick channel, gates) and, now, the
  brief-shaped rules a user would otherwise have to type. Re-run once with these rules in a
  clean fixture, the raw brief drew two characters with states on phone frames using the new
  primitives — one run, so a landing, not a delta.

## 0.6.1 — 2026-09-26

- The four meta-bundles (core-, frontend-, craft-, workflow-suite) were retired on 2026-09-26; install through `all-plugins` or `/stack-scan:suggest`. The `system` skill's install hint names design-kit directly instead of the retired `craft-suite`.

## 0.6.0 — 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

### Fixed
- **The unread-pick nudge reads the phase sentinel and the board at the project root, not
  wherever the shell had `cd`'d to.** The hook's payload `cwd` follows the model's `cd`
  (finding 2 of `rationale/2026-09-25-session-plugin-usage-review.md`, in the marketplace
  repository), so a `build` phase declared at the root was invisible from `app/Models` and
  the nudge spoke through it, and a board built at the root went unannounced after a `cd`.
  It now resolves the git root (outside git, `CLAUDE_PROJECT_DIR` when the cwd is under
  it) and reads `.claude/cc-phase.json` and `.design-kit/decisions.jsonl` there, and only
  there. A stray `<subdir>/.design-kit/` left by an older `dk.sh` is no longer announced:
  `dk decision --consume` could never clear it, so the line would repeat on every prompt.
  The harness gained the subdirectory-cwd cases.
- **`.design-kit/` lives at the project root, whichever directory the shell is in.**
  `dk.sh` wrote `./.design-kit`, so a verb run after the model had `cd`'d into `src/` built
  a second one there, with its own board, decisions and usage log. The unread-pick hook
  never saw it, and `dk decision` run from the root never saw it either. `dk.sh` now
  resolves the root with the same shared state-root block the hook uses, and exports
  `DESIGN_KIT_DIR` so every script it runs writes there. Run on their own, `deck-build.py`,
  `board-build.py`, `artifact-bundle.py`, `deck-export.sh` and `snapshot.sh` fall back to
  `.design-kit/` at the git toplevel. At the root every printed path is unchanged; from a
  subdirectory it is absolute. An explicit `DESIGN_KIT_DIR` is still used exactly as given.
  The `.gitignore` block stays root-relative. `dk review --base <git-ref>` now reads the
  committed shots from the toplevel: `git archive` refuses a path outside the cwd, so from
  a subdirectory it found none. `dk --help` no longer writes the `.gitignore` block before
  printing. `design-system/` is not anchored: `dk check` and `dk decision --record` still
  read the shell's directory. Standing: **gate**. `dk.test.sh` runs board, slides,
  decision, a standalone `deck-build.py` and an explicit override from a subdirectory.
  `snapshot.test.sh` runs a review from one, with a directory base and with a git-ref base.
  `unread-pick.test.sh` checks that the stray board stays silent.

### Added
- **`dk snapshot --storage-state <file>`: before/after behind a login.** Until now a route
  behind a login shot the login page, so none of the authenticated apps in the measured
  sessions could get a before/after. The file is a Playwright `storageState` JSON (cookies,
  plus localStorage per origin), saved once from the walk user's sign-in and never from the
  user's own account. The README's "Behind a login" gives a one-call save for the
  Playwright MCP browser. That call keeps only the app's cookies: a plain `storageState()`
  from a browser attached to a real profile saved 48 cookies of the user's own sessions
  beside the app's one. The CLI screenshot cannot take a cookie, so this path drives the
  same Chromium browser over the DevTools protocol on a pipe (python3 stdlib only). It
  settles in real time: the load event, then 500 ms of network quiet, at most 3 s. A route
  that ends on another URL (a sign-in redirect, an expired session) is still shot, with a
  `WARN` naming where it landed. A file holding cookies for other hosts draws a `WARN` too.
  **A state file inside a git work tree that git does not ignore is refused with exit 1**,
  and a tracked file never counts as ignored: it holds a live session token. Keep it under
  `.design-kit/` or outside the repo. Standing: **gate** for the refusals (missing,
  malformed, empty, un-ignored, tracked). With a browser installed, the harness shoots a
  cookie-guarded route where the server logs the cookie and the seeded localStorage, and an
  expired session that must `WARN`. Run by hand once on 2026-09-25 (Chrome 153, Playwright
  MCP): signed in through a form on a throwaway app, saved with the README call (2 cookies
  plus localStorage), then `dk snapshot` from `app/Models` shot the signed-in dashboard at
  1440 and 390. Not carried: sessionStorage, IndexedDB, HTTP auth headers.

## 0.5.0 — 2026-09-22

### Added
- **`dk snapshot` and `dk review` — the before/after this plugin could not show.** Every
  surface here produced a picture of a design and none of them could show what a change
  did to a screen: the only shots taken anywhere were the current-state ones a craft gate
  writes, with nothing to compare them to. `scripts/snapshot.sh` adds
  `dk snapshot [--routes …] [--device desktop|mobile|both] [--base-url …] [--out …]`,
  which loads each route in the Chromium-family browser `board-export.sh` already locates
  (asked for as `board-export.sh --which`, so the discovery and its install hint stay in
  one place) and writes `<out>/<device>/<route-slug>.png` under
  `.design-kit/shots/<git short sha, else a UTC timestamp>/`; and
  `dk review --base <dir|git-ref>`, which pairs the newest shot set against that base and
  writes `.design-kit/reviews/<pair>.html` — before | after | a pixel-diff heatmap per
  route — served on the same preview URL, with one table row per route carrying the
  changed-pixel percentage. A second shoot at the same commit writes `<sha>-2` rather than
  over the set you are about to compare against. The heatmap and the percentage need
  `python3` with Pillow; without it the page shows the pair alone and every row reads
  `no diff engine: install Pillow`. No hook, no command, no threshold.
  Standing: **gate** for the exit codes and the pairing — `0` shot/rendered, `1` bad
  arguments, `2` browser or server unreachable, printed as `NOT MEASURED` and never as
  "no change"; `scripts/__tests__/snapshot.test.sh` drives the argument errors, that
  exit, both diff-engine branches, the pairing over fixture PNG dirs, and one real shoot
  when a browser is installed, saying so when there is none. Reading the pair is
  **agent-graded**: nothing here asserts a pixel. Not covered: auth flows, per-component
  crops, settling past one 3 s budget, device emulation beyond the viewport size.

## 0.4.0 — 2026-09-22

### Added
- **`dk drift` — the literal-colour check on the project's own components.** Until now the
  only drift reader ran on an imported handoff bundle; `dk check` compared `tokens.json` to
  its own re-extraction, and the palette nag fired once a session on nine hexes. A component
  hardcoding `#6366f1`, or reaching a colour through `bg-indigo-500`, went unseen by all
  three — the named palette utility never reaches a stylesheet, so every token-reading check
  stays green over it. `handoff-drift.py` gained a `--scan` mode over
  `.tsx/.jsx/.vue/.blade.php/.css/.scss` sharing the bundle mode's token reader, and
  `dk drift [PATHS|--staged|--diff <base>] [--ci]` drives it. `--ci` exits 1 on any hit; no
  token source anywhere exits 2 (`not measured`), never a green; an empty `--staged`/`--diff`
  selection scans nothing rather than the whole tree. `bg-primary` and `var(--primary)` are
  clean by construction, a `--name:` declaration line is the token being defined and never a
  hit, and `href`/`to` values are blanked so a `#dad` anchor is not read as a colour.
  Standing: **gate where you wire it** — nothing in this plugin runs it for you, so not run
  is not clean; `scripts/__tests__/drift.test.sh` drives hit, clean, both exits and the git
  selectors, and CI runs it with every other plugin harness.

### Fixed
- **`hooks/unread-pick.sh` starts `#!/bin/bash`.** A hook that promises to fail open cannot
  depend on `/usr/bin/env` resolving: on a stripped PATH the kernel returns 127 before the
  fail-open code runs.

## 0.3.0 — 2026-09-22

### Fixed
- **`hooks/unread-pick.sh` could fail on every prompt, and could be muted forever by a run
  that died.** It was the only hook in the marketplace carrying `set -euo pipefail` and it
  called `python3` unguarded, so a machine without `python3` on PATH got rc=127 on each
  prompt. It also hand-rolled the phase-sentinel read: no TTL, no `session_id` check, and a
  hardcoded `build|verify|review|ship` list that let it speak through `plan` while its own
  `lane.tsv` row claims `decide`. It now guards `python3` like `jq`, drops `set -e`, and runs
  the marketplace's shared phase guard against its OWN `lane.tsv` row, so the phase list
  cannot drift from the declaration. `unread-pick.test.sh` gained the two probes:
  python3 off PATH → exit 0, silent; a dead session's sentinel aged past the 120-minute TTL
  → the hook speaks again and the stale file is unlinked.

### Added
- **design-kit is in a bundle.** It joined `craft-suite` (0.8.0) alongside craft-layer and <!-- removed-ok -->
  ui-ux, which had zero references to it between them, and craft-layer's Reuse map now names
  the two moves it owns: pre-build artboards, and the extracted `design-system/` record.
- **A DTCG interop paragraph in the README.** Names the Format Module 2025.10 draft, the two
  places `tokens.json` deviates from it (colour and dimension stay the strings the source
  wrote), and Tokens Studio and Style Dictionary as the consumers that read this structure
  and need those two forms converted. The "Figma import or export: not in this release" line
  now points at it instead of reading as a dead end.
- The `system` skill says in one line that it RECORDS values and `/ui-ux:theme` GENERATES
  them, which is the next move when the `## Not found` list says the source has no palette.

### Changed
- `/design-kit:in-codebase` glosses what the "scratch entry" consent actually buys at the
  point of the ask, rather than offering an undecodable label.
- Two more steps route through `dk.sh` (`scratch --detect`, `export`). The README's claim of
  "one permission rule" is corrected rather than repeated: four steps deliberately call a
  script directly because `dk` has no verb that does only what they need, and the README now
  names all four and the second rule they draw.

## 0.2.0 — 2026-09-22

The experience pass after the simulation (`rationale/design-kit-experience-ideas-2026-09-22.md` ideas 1–4, 6).

### Added
- `scripts/dk.sh`: one entry point for every surface (one permission rule); `.design-kit/workshop.json` state so commands default their next step; `.design-kit/usage.jsonl` per verb; `dk status`; `dk check` before every command.
- Decision channel: the board posts picks, knobs and text edits to the server's loopback-only `/_decision` route; `dk decision --latest --consume` reads them back as the copy-as-prompt prose; `dk decision --record` appends to tracked `design-system/DECISIONS.md`; a UserPromptSubmit hook names an unread pick in one line (`CC_DESIGN_KIT_PICK=off`).
- Gallery: flow strip and a per-page token badge (green current / amber moved) from the `design-kit-tokens` stamp; `_index.json` carries it.
- `/design-kit:system`: writes `design-system/components.json` (typed props, defaults, required flags, variants, stories, honest `gaps`); `--check` compares a fresh extraction against the committed tokens and exits 1 with one `check:` line per moved token.
- `/design-kit:in-codebase`: the scratch page is pre-filled from components.json — stylesheet, alias-aware imports, prop signatures, a variant strip with required props filled or commented out, a `gap:` comment per extractor blind spot.
- Every deck, board and artifact is stamped `design-kit-tokens` (tokens sha12 + git revision).
- Measured: skill-router rows for every surface and `scripts/dk-usage.sh` (created / revisited / picked / rendered / exported / shared / followed-by-commit per project); the README states the kill trigger as a number — 30 days after 0.2.0, ≥3 projects, followed-by-commit = 0 and shared = 0 → retire.

### Fixed (second simulation, a Laravel Blade fixture)
- `/design-kit:system`: a Blade view without `@props` that is the template of a class component now takes its props from `app/View/Components/<Name>.php`'s promoted constructor parameters, with types.
- `/design-kit:in-codebase`: a required Blade prop with no declared type is filled from the brief instead of commenting the component out; the scratch page wraps in `<x-app-layout>` only when the project defines one, otherwise it is a standalone page carrying the layout's `@vite` directive.

### Added (scratch hygiene)
- The first `dk` verb inside a git repo appends a managed `.gitignore` block for `.design-kit/` and `__design-kit__/`; never for a path with tracked files; `DESIGN_KIT_IGNORE=off` skips it.

### Changed
- The server's contract: "no write route" became one loopback-only, header-gated, append-only route; export and publish stay scripts.

## 0.1.0 — 2026-09-22

### Added
- First release: five commands mirroring the Claude Desktop design picker as local
  files — `/design-kit:slides`, `/design-kit:design`, `/design-kit:in-codebase`,
  `/design-kit:system`, `/design-kit:artifact` — plus the plugin's own preview server
  (`scripts/serve.py`: gallery, live reload, `--lan`) and a harness per script.
- `/design-kit:slides`: outline → self-contained HTML deck with notes, overview and print CSS; PDF via a local Chromium-family browser, editable PPTX via consent-gated pptxgenjs; the builder gates the 6-line rule and self-containment.
- `/design-kit:in-codebase`: render a design with the project's own components on its dev server (Vite React/Vue, Next, Nuxt, Laravel) behind a consent gate, with marked scratch files a verify-gated cleanup removes; Claude Design handoff bundles get a colour/font drift table against the repo's tokens first.
- `/design-kit:artifact`: one self-contained HTML artifact from a page, markdown, folder or brief — bundled and versioned by script into a local gallery; LAN, pages-branch (dry run, then `--push` on a second yes) and zip sharing, each behind a question.
- `/design-kit:design`: local artboard board (2–4 directions, editable text, adjustment knobs, pick-and-copy prompt) with `board-build.py` gates and `board-export.sh` PNG/PDF.
- `/design-kit:system`: extract tokens, typefaces and a component inventory from a repo, URL or brand folder into `design-system/` (DTCG-shaped `tokens.json` with sources and dark modes, `DESIGN-SYSTEM.md` with the host-readable block, an `@dsCard` UI-kit page); deterministic, harness-gated.
