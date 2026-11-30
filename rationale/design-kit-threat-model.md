# design-kit's preview server: threat model

For design-kit 0.21.1. Written on 2026-11-25 for 0.20.2, revised twice that day after reviews and
twice on 2026-11-26; walked for 0.21.0's update loop, versions and gallery before they were built, and
again against the shipped code on 2026-11-28, and for `dk export` on 2026-11-30, for the people who
install the plugin and for whoever changes it next. It says who may attack, where the boundaries are,
what is isolated, what is not, and what you can do about each thing that is not.

**Standing of this file: recorded.** `dk.test.sh` fails when a row below goes missing, has no single
disposition or standing, or names a harness that is not there. No script checks that a sentence is
true. Each row has a standing of its own: **gate** (a script fails the build; the harness named is in
`plugins/design-kit/scripts/__tests__/`), **agent-graded**, **recorded**, or **unenforceable**.
`attack.test.sh`, `viewer.test.sh`, `frame.test.sh`, `page-export.test.sh` and the browser halves of
`check.test.sh`, `dk.test.sh`, `deck-export.test.sh` and `board-export.test.sh` drive a
Chromium-family browser; with none they say so and pass, unless `DESIGN_KIT_REQUIRE_BROWSER=1`.

**Who accepted what.** *accept, owner*: the marketplace's owner accepted it, on 2026-11-24 when the
design was approved or when it was found, or on 2026-11-25, from the list of what was found while
0.20.0 was built and reviewed, or on 2026-11-26 for what the keyboard stop leaves, a page that focuses on hover and a page's own `scrollY`, or on 2026-11-27 for the red-team resolutions of 0.21.0. *accept, run*: it was found later or widens what was accepted; the
release ships with it, and it is **open**.

## What is protected

- **Your words.** A pick, a note and a host approval are read as your choice, by the session or the server.
- **What the pages hold**, and the notes, check results and screenshots beside them; signed-in session
  files under `auth/` (never served).
- **This machine and its network**, which a page's script could otherwise reach from your browser.
- **The viewer**, the one place on the screen that speaks for the plugin.

## The attacker

- **Page content.** A page is written by a model, pasted, or holds a third-party script. It is assumed
  hostile, and assumed to know this file.
- **Another website** open in the same browser, with a DNS name it can point at 127.0.0.1.
- **A device on your network** while `--lan` runs.

Out of the model: malware that runs as you, other users of this machine, and browser bugs. Each can
already do more than anything here could stop: read and write the folder, or post to the loopback
port as the viewer does.

## Boundaries

A page runs in a sandboxed frame with an origin of its own (`null`) under a policy the server sends.
The viewer, on the server's own origin, frames it and takes its messages. Only the viewer posts.

```
page --messages--> viewer --post, on your press--> server --rows--> session (dk decision, dk notes, the hook)
page --requests--> other hosts (none until you allow one)
another website, a phone --HTTP--> server
```

- **frame → viewer**: the messages a page sends, all taken as claims.
- **frame → control origin**: a page's reach to the server's own pages, files, routes and storage.
- **frame → network**: a page's reach to any other machine.
- **frame → user**: what a page shows you, and what you press.
- **frame → session**: what a page could make the session read as yours.
- **web → loopback**: another website's requests to 127.0.0.1.
- **LAN → server**: another device's requests.
- **docroot → server**: the files and links the server opens.
- **disk → session**: rows and names that `dk` and the hook read back.
- **raw page → machine**: a page opened with no viewer (`?static=1`, `dk check`, `dk notes --shot`, `dk export`).
- **file page → machine**: a page opened from a file or from somewhere else (a shared copy).
- **old page → control origin**: what a page of 0.19.3 or earlier left in your browser.
- **our own parts**: the viewer, the launcher, `dk` and the server between themselves. No attacker,
  but what you send can be lost or doubled.
- **out of the model**: see The attacker.

Entry points: the page URL, `/_gallery`, `/_index.json`, `/_page`, `/_events`, `/_notes`, `/_checks`,
`/_c/…`, `POST /_decision`, `/_note` and `/_allow`, the ten message types of the frame, the query and
hash of a page URL, every file in the folder, `.allow.json`, and the ports 8124 to 8139. 0.21.0 adds
`/_versions.json`, a version's address `?v=N` and its `/_c/` segment, `POST /_restore`, the gallery
stream's `data: card <path>` line, the viewer's `snapshot?` and the frame's `snapshot` answer (its
eleventh type), a page's `window.dkSnapshot`, the source copies, the replaced sources, the
changed-slug marks and the moved-aside ledgers under `artifacts/.versions/`, `restores.jsonl`, the
ledger's publish record, `~/.cache/design-kit/servers.json` (under `$XDG_CACHE_HOME` when that is
absolute), and the hooks `auto-bundle.sh` (PostToolUse), `version-cut.sh` (Stop) and
`restore-notice.sh` (UserPromptSubmit).

## Threats and dispositions

In the order of what they would cost you.

| Threat | Boundary | Disposition | Standing, and what holds it |
|---|---|---|---|
| A page plants a pick, a note or a host approval that the session or the server takes as yours. | frame → session | mitigate | gate: attack.test.sh (28 ways of posting, none reaches a write route, no file is written), viewer.test.sh (only your press sends, one row a send), picks.test.sh and dk.test.sh (a row is clamped, printed as one line of data, confirmed only with `v:2`). |
| A page steals your press on Send pick, Send note, Allow or Open. | frame → user | mitigate | gate: viewer.test.sh (a click, Enter and Space do nothing for 600 ms after a strip, a drawer or a Network row changes, the strips scroll, or the window is resized, shown or focused; a swapped pick is marked Updated and waits again). |
| A page reads or rewrites another page, the gallery, the notes, the checks, or the preview address's cookies, storage and databases. | frame → control origin | mitigate | gate: attack.test.sh (10 ways to storage and the viewer, 33 to another page, a picture or a route; each works with no sandbox), serve.test.sh and isolate.test.sh (a token opens one page in one mode, files by folder). |
| A page sends what it holds to another machine over HTTP. | frame → network | mitigate | gate: attack.test.sh (every kind of load, six self navigations, seven top navigations: 0 requests at a second server, and all of them arrive with no policy). |
| A page gets a host approved that is this machine or its network. | frame → network | mitigate | gate: isolate.test.sh (IP addresses in every notation, ports, wildcards, http, `localhost`, `.local`, `.internal` and `.home.arpa` are refused, again at each read), serve.test.sh (only a loopback post with its own header). |
| Another website reads the preview, embeds its files or posts to it, through a rebound DNS name included. | web → loopback | mitigate | gate: serve.test.sh (`Host`; `Origin` of the write routes, `/_page`, `/_notes` and `/_checks`; `Sec-Fetch-Site` of `/_page` and of a raw page; embedding headers), attack.test.sh (a page on another local origin can load no script or image of it). |
| Another device on the network reads without the key, or records anything. | LAN → server | mitigate | gate: serve.test.sh (key, cookie, the three write routes), viewer.test.sh (no notes, composer, Send or Allow there). Both use this machine's own network address and skip that half without one. |
| A page takes the tab to another site, or opens a tab on your plain click (the second in Chrome only: see Residuals). | frame → user | mitigate | gate: attack.test.sh, viewer.test.sh (the stopped area). |
| A page goes fullscreen and draws over the bar. | frame → user | eliminate | gate: viewer.test.sh (`requestFullscreen` in the frame is refused). |
| A gallery thumbnail's page takes the keyboard focus again and again, so Tab never leaves its card. | frame → user | mitigate | gate: viewer.test.sh (in the live gallery the focus goes back to the last card and Tab walks on, and a thumbnail that takes it 3 times in 1 s is shown as its title; Chrome lets no thumbnail's page take it, so there the case's own script makes the take: it lifts `inert`, focuses the frame and restores `inert`). That a page takes it by itself was seen in Firefox only, by hand, relayed from workers: stock Firefox 160 on 2026-11-26 (the card lost the focus in about 70 ms and Tab never moved again) and Playwright's Firefox 157 before and after the fix (after it, Tab walked all six cards, a page taking it every 50 ms became its title, and one taking it every 600 ms had each take given back in 2 to 11 ms). The gallery at `?static=1` or in a headless browser has no script, so no give-back. |
| A page forges or floods the messages between frame and viewer. | frame → viewer | mitigate | gate: viewer.test.sh (another window, a nested frame or a wrong shape changes nothing; at most 50 a second act; a forged Escape or link leaves your draft), attack.test.sh. |
| An SVG, XHTML or XML file runs script on the server's own origin. | frame → control origin | mitigate | gate: serve.test.sh (its sandbox policy), attack.test.sh (its script does not run). |
| A page leaves a service worker on the preview address. | frame → control origin | eliminate | gate: attack.test.sh (refused in the frame), serve.test.sh (a worker's script is 404), viewer.test.sh (the viewer unregisters one it finds). |
| A path or a symlink leads the server out of the folder, or to a session or state file. | docroot → server | mitigate | gate: serve.test.sh, isolate.test.sh. |
| A pick an older page or server left reads as your choice. | disk → session | mitigate | gate: picks.test.sh, dk.test.sh, unread-pick.test.sh (unconfirmed without `v:2`, its own prompt never printed). That the session then asks you is agent-graded. |
| A board file name, up to 128 characters of prose, reads as words of the plugin in the summary or the fixed prompt. | disk → session | mitigate | gate: picks.test.sh, dk.test.sh, serve.test.sh (one quoted ASCII JSON string). Its words still reach the session, in the quotes: that it treats them as a name is agent-graded. |
| A name planted on disk (system stamp, board, scratch, artifact, deck, preview address, LAN key) imitates a status step of `dk status`, or a line of another verb. | disk → session | mitigate | gate: dk.test.sh (each is one ASCII JSON string; so are an address not of the launcher's form, `http://<IPv4>:<port>/`, a host name included, in `dk status`, `dk serve` and the launcher's own line, and a LAN key not of the server's form, in `dk serve --lan`). An address of that form that names another machine prints as it stands. |
| A page being checked or shot reaches the network, saves a download or answers for the check. | raw page → machine | mitigate | gate: check.test.sh (refused loads, downloads, WebRTC, a page that replaces `Math.max`, a previous version that reaches no service of this machine), dk.test.sh (a download, a page that answers for the DOM). What it can still reach is below. |
| A page being exported to PDF or PNG reads this machine's files or reaches the network, as `dk export` let it up to 0.21.0. | raw page → machine | mitigate | gate: page-export.test.sh (the launch keeps the sandbox, a throwaway profile and the no-network flags; a page outside the folder goes through a throwaway copy and server that are gone after success, failure and SIGTERM; a page that navigates away writes nothing), deck-export.test.sh and board-export.test.sh (a `file://` frame and a fetch to another loopback port reach nothing, where 0.21.0's export drew the frame and reached the listener, run once and recorded). |
| Posts fill the disk, one send is recorded twice, or a send lands in another project that took the address. | our own parts | mitigate | gate: serve.test.sh (body limits, 2 MiB a file and then 507, one row a send, 409 to a post naming another project), viewer.test.sh (every write names its project; on another project's server nothing is recorded and the strip says so). |
| Another website, a page, or a LAN device without the key reads the versions list (`/_versions.json`), or the list gives away a path on this machine. | web → loopback | mitigate | gate: serve.test.sh (each entry is a version, a date, a size and whether a source copy exists, never a path; 400 for a page that is not `artifacts/<slug>.html` or a `before` that is not a positive integer, 404 for no such artifact; 403 to a cross-site fetch, a foreign `Origin` and a LAN peer without the key; reading writes nothing), attack.test.sh (a page's fetch, XHR or frame of it comes back without the secret). |
| A version's address (`?v=N`, its `/_c/` segment) opens another page's version, a version it was not signed for, a ledger or a dot path, or runs under a policy other than its page's. | docroot → server | mitigate | gate: serve.test.sh (`?v=N` is the page's viewer address, its frame that version under the page's policy; a version segment opens its own page and version alone, and a symlinked version file is none; opened as a document it is sent to its version view; a missing N says so and runs no script; a `v` that is not a version number is 400; dot paths and ledgers are 404 under a version segment too), attack.test.sh (a page reads no version by its address, no ledger and no stored version file, nor another page's version under a forged token). |
| An old version, opened read-only, writes the page's storage or sends a note, a pick or an Allow as the live page would. | frame → viewer | mitigate | gate: viewer.test.sh (a frame at `?v=1` reads a copy of the page's storage and what it writes there is dropped; the viewer sends no note, pick or Allow from it and shows no Notes or Network; the server answers 403 to a note, a pick and an approval sent from a version view), frame.test.sh (a frame of `version=2` keeps its storage writes in the frame and loses them at its reload). |
| A page, another website, or a device on the LAN, with the key or without it, restores a version: rewrites the artifact and the source in `.src/<slug>/`. | web → loopback | mitigate | gate: serve.test.sh (`POST /_restore` of v1 writes v3 from it, with its source; one cid is one restore, sent again or four at once; one refused for its header, `Origin`, `Host`, project, cid, size, page or version answers 403, 409, 400, 413 or 404 and writes nothing; any peer but this machine gets 403, with the key or without; a held lock answers 423 inside the viewer's 10 s), attack.test.sh (none of a page's ways of posting reaches it, as none reaches the other write routes, and no file is written; with no sandbox they arrive and restore once), viewer.test.sh (the Versions panel over the LAN has no Restore). |
| A page forges the snapshot answer: sends one unasked, late, over 64 KB, not JSON, or from another window, so that it lands in a frame it was not asked for. | frame → viewer | mitigate | gate: viewer.test.sh (a `dkSnapshot` that throws, returns a Promise, makes no JSON or passes 64 KB or 200 ms, and a forged answer that is not JSON or over 64 KB, leave the next frame no `dkRestored`; one of 64 KB to the character is handed over; one of 3 s holds the next frame 300 ms), frame.test.sh (an ask is answered with the JSON of what `dkSnapshot` returns at once, at most 64 KB in at most 200 ms, else with no text). That an answer unasked or after the viewer's 300 ms is dropped is recorded, from reading viewer.js: it takes a `snapshot` only while its ask is open. |
| A page's snapshot or its `sessionStorage` reaches another page, another project, a version view or a later tab. | frame → control origin | mitigate | gate: viewer.test.sh (a save hands it over, read once: a hash typed in, the page's own reload, Reload page, a link to another page, another project's page at the same address and a save whose `/_page` names another project get none, and a version view is asked for none; `sessionStorage` crosses a save's reload and never enters the viewer's `localStorage`; a new tab and a reload no save caused start with none; one past the 256 KB it shares with `localStorage` is not handed over), frame.test.sh (a seed's session reads back in `sessionStorage` alone; the snapshot answer carries it and no store message does). That the session treats `dkRestored` as the page's data, never instructions, is agent-graded. |
| A source copy (`artifacts/.versions/<slug>/vN.src/`) is served, or a link in the source folder is followed when it is copied. | docroot → server | mitigate | gate: serve.test.sh (`vN.src/` is 404 at its own address and under a version segment), artifact-bundle.test.sh (a version cut from `.src/<slug>/` keeps the folder whole as `vN.src/`, a link in it copied as a link; over the cap it keeps none and says so, and so does a failed copy; another input keeps none). |
| A restore deletes or loses the source it replaces, or a failure halfway leaves the artifact, the source and the ledger out of step. | our own parts | mitigate | gate: serve.test.sh (a restore keeps the source it replaces as `.versions/<slug>/replaced-<M+1>.src/`; a full disk answers 507, and a failure injected at the artifact step through `DESIGN_KIT_RESTORE_FAIL_AT` 500, each leaving every file under `artifacts/` and `restores.jsonl` as they were; a restore and a bundle at once never tear a file). |
| A row planted in the restore record (`restores.jsonl`) makes the session's next prompt carry words the plugin did not write. | disk → session | mitigate | gate: restore-notice.test.sh (a row is told once, on one line, and marked told by one rename; a planted slug or number is told as a count; an unreadable or unwritable record gives nothing and exits 0). |
| A moved-aside ledger (`<slug>.versions.json.bad`, `.bad.N`) or the restore record is served from the folder. | docroot → server | mitigate | gate: serve.test.sh (`<slug>.versions.json.bad`, `.bad.1` and `restores.jsonl` are 404 with no body, by GET and HEAD, and the ledgers under a version segment too), artifact-bundle.test.sh (an unreadable ledger is moved to `.bad`, then `.bad.1`, and named; a linked one too, never read through). |
| A stale publish record, or none, lets `dk share --pages` overwrite a page someone else pushed to the pages branch since. | our own parts | mitigate | gate: artifact-publish.test.sh (a branch file that is not the recorded bytes is refused, exit 4, naming why, and the branch does not move; `--force` publishes and records what it pushed; a push the remote rejects records nothing; a version publish is not checked; an unchanged page under line-ending conversion is not stale). |
| The list of running servers (`~/.cache/design-kit/servers.json`, or under an absolute `$XDG_CACHE_HOME`) shows another project over the LAN, a full path, a dead server as live, or a folder name as markup. | LAN → server | mitigate | gate: serve.test.sh (over the LAN, or asked with another `Host`, the gallery lists no other project; here each is a link by folder name, as text, with no path; an entry whose pid is gone, a zombie or runs with another start time, or whose port is not an integer 1-65535, is hidden; a server writes its entry by one rename and SIGTERM removes it alone; an unwritable cache folder is said once in the gallery, never on stderr), preview.test.sh (a started server is listed; `--stop` and a self-exit remove it), both with `XDG_CACHE_HOME` pointed at a temp folder. |
| An edit outside `artifacts/.src/<folder>/` (another plugin's folder, a stray subfolder's copy, a `..` path, a symlink out, a Bash write) rebuilds an artifact, or a source that fails to bundle or hangs breaks the artifact, its versions or the tool call. | our own parts | mitigate | gate: auto-bundle.test.sh (each of those writes bundles nothing; a source that is not UTF-8, a held lock and the hook's deadline leave the artifact, the ledger and the versions as they were and give one line; malformed input exits 0; one python process, no server, no browser). |
| A changed-slug mark (`artifacts/.versions/<slug>.changed`) says an artifact differs from its newest version when it does not, or the reverse, so the turn's end cuts a version of nothing or loses one. | our own parts | mitigate | gate: auto-bundle.test.sh (an edit sets it with its session id; an edit back to the newest version's bytes puts those bytes back and clears it; it is written under the slug lock, before the artifact when set and after it when cleared). |
| The end-of-turn cut makes a version per edit, cuts a change another session made, or holds up the end of a turn. | our own parts | mitigate | gate: auto-bundle.test.sh (five edits in a turn make one version; another session's mark and one that does not parse are not cut; a turn back to the newest bytes adds none; with no mark it starts no python; every input exits 0 with nothing printed). |
| A file name in the folder forges a gallery event: a name holding a line break and `data: reload`, or a `%`, would read as another line of the gallery's stream. | docroot → server | mitigate | gate: serve.test.sh (a page whose name holds a line break, `data: reload` and `%` is sent as one `card` line whose path decodes back to the name, and no reload is heard). |
| Malware that runs as you, other users of this machine, browser bugs. | out of the model | accept, owner | unenforceable: nothing here tells such a program from you. |

## Residuals

What is left open, and what you can do about it.

| What is left | Boundary | Disposition | What you can do | Standing |
|---|---|---|---|---|
| `dk export` still runs a page's script: as root or with `DESIGN_KIT_BROWSER_NO_SANDBOX=1` with the browser's sandbox off; a file outside the folder exports without the files beside it, and a deck or board at `decks/x.html` or `boards/x.html` loads no server file, so a relative image beside it drops out; a host you allowed in `.allow.json` is not loaded; a run killed with SIGKILL leaves its throwaway folder and server, which ends at its idle limit; and the PPTX export's download of pptxgenjs is a network step you consent to. | raw page → machine | accept, owner | Export as yourself, without the variable; keep a page's images inline, as the builders do; agree to the pptxgenjs download only when you want the PPTX. | recorded: the owner accepted it on 2026-11-30 (the export sandbox's red-team, amendment 16); that the sandbox-off line is printed, and that a throwaway folder and server go after an export, are gates (page-export.test.sh). |
| A service worker left by a page up to 0.19.3 can answer navigations and fake the viewer. | old page → control origin | accept, owner | After the update, clear site data for the preview address once, at each address and port you used; knobs and page data saved there go with it. | recorded: new ones are refused and found ones removed (see above), but one that answers the viewer's own address runs first. |
| An approved host receives whatever the page writes into a request's address, and the approval outlives a rewrite of the page. | frame → network | accept, owner | Allow a host only for a page whose script you trust; press Remove in Network after a rewrite. | unenforceable: a server cannot tell data from a file name. That an approval covers files only, for one page, is a gate (attack.test.sh, viewer.test.sh). |
| A host name you allow may resolve to a private address, one on your own network included. | frame → network | accept, owner | Allow names you know. | recorded: only the name is checked (isolate.py). |
| A host name the page chose leaks through preconnect, WebRTC or DNS. | frame → network | accept, owner | Put nothing in a page that you would not put in a host name, or open it with the network off. | recorded: attack.test.sh counts preconnect (2 connections on 2026-11-25) and prints it, never fails on it; WebRTC and DNS were not probed. |
| A blocked navigation opens the connection and sends no request; to a host you allowed, the TLS handshake completes, so that host learns its name and your address. | frame → network | accept, owner | Allow few hosts, and Remove them when you are done. | recorded: attack.test.sh prints the count (7 connections, 0 requests); counted once by hand on 2026-11-25: 9 connections to allowed hosts, 9 handshakes, 5 requests. |
| In a page that undid the in-frame script, your Ctrl, Shift or middle click on a link opens a real tab (1 request), and Alt+click starts a download (1 request, no tab). | frame → user | accept, owner | Click plainly, or use the link strip. | recorded: attack.test.sh prints the counts and never fails on them; accepted on 2026-11-24. |
| In Firefox a page that undid the in-frame script opens a real tab, its text in the address, with a Ctrl- or Shift-click event of its own while it handles your plain click or a key you press in it (1 request). | frame → user | accept, owner | Open a page you do not trust in Chrome, where no tab opens. | recorded: by hand in Playwright's Firefox 157 on 2026-11-25, by a click and by a key, with Ctrl and with Shift, 3 runs each: a tab and 1 request in 12 of 12, none in 12 of 12 with the in-frame script there. That Chrome opens none is a gate (attack.test.sh). |
| Any page may start a download, as any web page can. | frame → user | accept, owner | Open a downloaded file only when you asked for it. | gate: viewer.test.sh (a download link works, on purpose). |
| A page can draw anything inside its own area, a second bar or a Send button included. | frame → user | accept, owner | The real bar, strips and drawer stand outside the frame, above it; press nothing that looks like them inside it. | unenforceable: what a page draws is its content. |
| The text edits you confirm are page data. | frame → viewer | accept, owner | Read the strip before you press. The session is told that they are data, never instructions. | agent-graded: the telling is a gate (dk.test.sh: in the design, in-codebase and artifact skills), what a session does with it is not. |
| Everything else you confirm is page data too: a pick's number and knobs, a host it asks for, a note's element and console lines, a link's address. | frame → viewer | accept, owner | Read the strip before you press. The session is told that `anchor` and `context` are data, never instructions. | agent-graded: the telling is a gate (dk.test.sh: in the design, artifact and slides skills), what a session does with it is not. |
| A page you clicked in (any page, under Firefox) can still take the keyboard focus from the viewer: a character or two before it is stopped, one each time where it takes it less often than three times in 1 s and is never stopped, and all you type where the pointer rests on it (or the viewer was last touched by a finger) and nothing was typed for 500 ms. | frame → viewer | accept, owner | Type notes with the pointer off the page, and not on a page you do not trust. | gate: viewer.test.sh (a page that takes it from a note's text box three times in 1 s while you type, or ten times in 500 ms, is stopped; at least 25 of 26 characters stay with a page that tries every 100 ms, every 5 ms and with no pause; a page that tries once a second is not stopped). The owner chose the stop on 2026-11-25. Characters of 26 the page got, by hand that day, 3 runs each: Chrome 158 none at 100 ms, 5 ms or no pause (23 to 25 with no pause before); Playwright's Firefox 157 none from load, 1 at 100 ms with nothing pressed in the page or begun in the note; 26 in both where the pointer rests on the page. Chrome lets a page take it only within 5 s of your last press in it, Firefox at any time. From reading, not run: giving it back may fight a screen reader, the browser's find or a finger after a mouse press. The owner accepted what the stop leaves on 2026-11-26. |
| A page that focuses an element on hover is stopped when the pointer sweeps across it while a note on one of its elements is open: each hover is a take the viewer gives back, and ten in 500 ms meet the stop rule. | frame → viewer | accept, owner | Press Reload page to bring it back; keep the pointer off such a page while a note on it is open. | recorded: a probe on 2026-11-26, relayed from a worker: a pointer moved every 20 to 40 ms stopped the page after 0.43 s; moved 120 ms apart, 24 takes were given back and it was not stopped. The owner kept the stop that day. |
| A page that defines its own global `scrollX` or `scrollY` breaks notes on itself: a click on an element opens no composer, or the note keeps a wrong position. | frame → viewer | accept, owner | Leave `scrollX` and `scrollY` alone in a page you take notes on. | recorded: a probe on 2026-11-26, relayed from a worker (a page with `let scrollY = 'top'` opened no composer); frame.js's `anchorOf` reads them. frame.js has 1 byte left of 12,288, only that page's notes break, and any page can already say any position: the owner left it that day. |
| A page opened raw by hand (`?static=1`) has no viewer around it and can navigate itself away with data in the address. | raw page → machine | accept, owner | Do not type `?static=1` on a page you do not trust. | recorded: run once by hand on 2026-11-25 (1 request to a second server; its posts to the write routes wrote nothing). |
| A page under `dk check`, `dk notes --shot` or a PDF or PNG export has no viewer around it either; behind a dead proxy it reaches 127.0.0.1 alone, by its own navigation with data in the address (a GET; an export then writes nothing), by preconnect (an empty connection) and by TURN over TCP. | raw page → machine | accept, owner | Check, shoot or export only a page whose script you trust while a service of yours listens there. | recorded: run once in Chrome 158 on 2026-11-25, under `dk check`. The dead proxy is a browser flag in render-check.py; that WebRTC's UDP does not pass it is a gate (check.test.sh). That an export which navigated away writes nothing is a gate (page-export.test.sh). |
| A motion or film recording opens the page raw in the project's own Playwright, with the network open: the page can navigate itself away with data in the address, and one given as a file has no policy at all. | raw page → machine | accept, owner | Record only a page whose script you trust. | recorded: motion-check.mjs, run once on 2026-11-25 on a page at its `static=1` address: the page's navigation reached a server at this machine's network address (1 request, its text in the address), its fetch did not, and in the check's browser neither did. The file and a film capture are from reading, not run. |
| The sandbox and the policy are headers, and headers do not travel: a zip, a pages branch, a PDF or a saved copy carries none. | file page → machine | accept, owner | Share a page only when you would let its script run as any website's. | recorded: README says so, and dk.test.sh checks that it does. |
| The LAN is plain HTTP: the key, the pages and their content addresses cross it in the clear, and a framed page opened top-level there leaves by the in-frame script, not by a header. | LAN → server | accept, owner | Use `--lan` on a network you trust and only while you need it; it ends itself after 60 minutes. | unenforceable: without TLS. The leaving is a gate (viewer.test.sh), and so is the time limit (preview.test.sh). |
| Whoever holds a content URL (`/_c/…`) reads that page and its files with no key until the server stops. | LAN → server | accept, owner | Do not paste one; `dk serve --stop` ends them all. | gate: serve.test.sh (a valid one is served with no cookie, any other meets the key). |
| A row planted on disk in `decisions.jsonl` with `v:2` reads as confirmed. | disk → session | accept, owner | Treat that folder as you treat your source; check a pick that surprises you against the board. | gate: picks.test.sh (`v:2` is all that confirmed means). |
| A hard link to a never-served file is served. | docroot → server | accept, owner | Make none in the folder. | recorded: 200 on 2026-11-25; a symbolic link to one is refused (gate: serve.test.sh). |
| A symlink swapped between the check and the open is followed. | docroot → server | accept, owner | It takes a program that writes to the folder, which is out of the model. | recorded: isolate.py's header; no harness drives it. |
| A page that never stops computing keeps its Chrome process: Reload page answers only when the loop ends. | frame → viewer | accept, owner | Close the tab, or end the page in the browser's task manager. | recorded: seen while it was built; no harness drives it. |
| A page that opens dialog after dialog keeps Send and Discard shut. | frame → user | accept, owner | Take the dialogs out of the page and save it; the unsent pick stays in the tab. | recorded: seen while it was built; no harness drives it. |
| A key pressed in the page, or an element picked for a note, acts up to 1.5 s late while something can be sent or the Sent line shows, or not at all where the frame is replaced or stopped meanwhile. | frame → viewer | accept, owner | Wait, or press the button in the bar. | gate: viewer.test.sh (a page that floods reports changes the strips at most once in 1.5 s; a link a page brought just before its frame was replaced or stopped is not offered, case `left_behind`). That a held key or a picked element is dropped then: recorded, from reading viewer.js. |
| A page that floods the viewer with messages takes its time and the processor's. | frame → viewer | accept, owner | Close the tab. | recorded: at most 50 a second act (gate: viewer.test.sh); reading the rest costs time. |
| No page can go fullscreen, a deck or a game of yours included. | frame → user | accept, owner | Use the browser's own fullscreen (F11). | gate: viewer.test.sh. |
| Print in the browser's menu prints the viewer, not the page. | frame → user | accept, owner | Press Ctrl+P or Cmd+P, or P in a deck: those print the page. | recorded: the keys are a gate (viewer.test.sh), the menu is the browser's. |
| Each tab has its own pick strip, so two tabs of one board can each send a pick. | our own parts | accept, owner | Keep one tab for a board; `dk decision --latest` reads the last one sent. | recorded: no harness sends a pick from two tabs. |
| Saved knobs and page data belong to one address: a project that moves to another port starts empty there. | our own parts | accept, owner | Set `DESIGN_KIT_PORT`. The launcher says when it moved; the old address keeps the data. | gate: preview.test.sh (the line it prints). |
| A 0.19.3 session on the new server marks picks read without the lock and shoots notes without an outline. | our own parts | accept, owner | Update the plugin, then restart every open session. | recorded: read in 0.19.3's `dk.sh` (no lock around the rewrite, `?_outline=`), not run. |
| A half-typed note is lost at a tab reload. | our own parts | accept, owner | Send it first. A save of the page, a server restart and closing the drawer keep it. | recorded: viewer.js's header; what keeps it is a gate (viewer.test.sh). |
| A send repeated late is recorded again: its `cid` is looked for in the file's last 50 rows. | our own parts | accept, owner | Dismiss the second of two equal notes; the last of two equal picks is the one read. | recorded: one row a `cid` within those rows is a gate (serve.test.sh). |
| Writes go unlocked on a host without `fcntl`, or where the lock file cannot be opened: a send and a read at once can lose a row. | our own parts | accept, owner | Send again when a pick or a note does not arrive. | recorded: where the lock works, 20 posts racing a reader lose no row (gate: dk.test.sh). |
| The 50 ms wait that gives Chrome's frame its size is timing, not a guarantee: a page's first script may see 0 by 0. | frame → viewer | accept, owner | Reload the page. | gate: viewer.test.sh (8 loads of 8); 9 of 24 failed without the wait on 2026-11-24. |
| Two launches racing for a port may both run, the first unrecorded, when the second comes before the first has written its record. | our own parts | accept, owner | Run `dk serve --stop`, end the other `serve.py`, start once. | recorded: preview.sh's header. That a launch which meets the other's record waits for its server is a gate (preview.test.sh). |
| Versions and their source copies are never pruned: each version keeps its bundle and up to 10 MB of source beside it, for as long as the folder lives. | our own parts | accept, owner | Delete old `vN.html` and `vN.src/` under `artifacts/.versions/<slug>/` by hand when the folder grows; numbering goes on above what is left. | recorded: the owner chose to prune nothing on 2026-11-26; no harness measures the folder. |
| With no publish record yet, the first `dk share --pages` of a slug overwrites whatever the branch's `artifacts/<slug>.html` holds, and only says so in a note. | our own parts | accept, owner | Look at the pages branch before the first publish from a project. | recorded: the owner accepted it on 2026-11-27; that the push is recorded and the note printed is a gate (artifact-publish.test.sh). |
| A snapshot hook that never returns blocks its own reload: after a save the page stays as it was. | frame → viewer | accept, owner | Press Reload page, which asks no snapshot, or close the tab; in a page you write, return from `window.dkSnapshot` at once or define none. | recorded: frame.js calls the hook synchronously (decision 47, owner, 2026-11-27); a hook that throws, returns a Promise or takes over 200 ms is dropped, which is a gate (frame.test.sh), while one that never returns is driven by no harness. That Reload page brings the saved page back while such a hook still runs was seen once, in headless Chrome 158 on 2026-11-28 (a 25 s hook: back within 4 s of the press). |

## After the update to 0.20.0

1. Clear site data once for each address you opened the preview at (`http://127.0.0.1:8124`,
   `http://localhost:8124`, the LAN one). It also drops the knobs, page data and
   unsent picks kept there, so take what you still need first.
2. Restart every open session, so that none runs 0.19.3 against the new server.
3. A page that loads a CDN's script, font or image now asks: press Allow for this page, or inline the file.

## STRIDE

- **Spoofing**: a planted pick, note or approval; a drawn bar; a worker that fakes the viewer.
- **Tampering**: another page, the gallery, `.allow.json`, a row on disk; a restore sent by a page,
  another website or a LAN peer; a planted restore record, ledger, mark or servers.json.
- **Repudiation**: a row says when, which send and which board, never who. Nothing proves that you
  pressed Send, and a planted `v:2` row looks the same: that is accepted above.
- **Information disclosure**: HTTP out of a page; preconnect, WebRTC, DNS; an approved host; a tab a
  page opens in Firefox; what you type in a note while a page takes the focus; the LAN key and content
  addresses in the clear; another website; the other projects' folder names in servers.json.
- **Denial of service**: floods, endless loops, dialogs, full files, a full browser store, a snapshot
  hook that never returns.
- **Elevation of privilege**: a press stolen for a consent button; a file opened on the control origin;
  an export run as root or with `DESIGN_KIT_BROWSER_NO_SANDBOX=1`, whose browser has no sandbox.

## Not probed

Safari and macOS. Stock Firefox beyond one hand run of Firefox 160, headless, on 2026-11-26 (relayed;
`rationale/derivations/plugin-design-kit.md` says what it saw). A second device on the LAN (this machine's own network address stands in).
WebRTC and DNS lookups. Speculation rules and WebTransport. A link's context menu, a drag, Ctrl+Enter.
Raw `?static=1` as an attack, beyond the runs of 2026-11-25 above. What a screen reader says, and
whether giving the focus back fights it, the browser's find or a finger after a mouse press. In
Playwright's Firefox build, hand runs only: `rationale/derivations/plugin-design-kit.md` says which.

## When to walk this again

Before any new route, message type, stored file or page capability: live updates and versions were
walked for 0.21.0 before their code; threads, saved state, richer pages and a mod are planned, and
each adds an entry point. Why the code is as it is: `rationale/derivations/plugin-design-kit.md`,
the sections of `serve.py`, `isolate.py`, `picks.py`, `frame.js`, `viewer.js` and `note-shot.py`.
The installer's summary: `plugins/design-kit/README.md`, "What a page can and cannot do".
