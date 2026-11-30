# taskmaster's preview server: threat model

For taskmaster 0.65.0. Written on 2026-11-29 against the shipped code, for the
people who install the plugin and for whoever changes it next. It says who may attack, where the boundaries
are, what is isolated, what is not, and what you can do about each thing that is not.

**Standing of this file: recorded.** No script reads it back. Each row has a standing of its own: **gate**
(a script fails the build; the harness named is in `plugins/taskmaster/scripts/__tests__/`),
**agent-graded**, **recorded**, or **unenforceable**. `attack.test.sh`, `viewer.test.sh`,
`shell-controls.test.sh` and the browser halves of `preview-check.test.sh` and `preview-feedback.test.sh`
drive a Chromium-family browser; with none they say so and pass, unless `PREVIEW_REQUIRE_BROWSER=1` (CI sets it).

**Who accepted what.** *accept, run*, with "taken under the owner's 2026-11-29 grant; open to veto" in its
standing: it was accepted under the grant "take recommended approach" the marketplace's owner gave on
2026-11-29, as one of the spec's accepted assumptions or, on 2026-11-30, in the review fixes. *accept, run*
without it: it was found while the release was carded or built; it ships with the release, and it is **open**.

## What is protected

- **Your words.** A pick, a note and a restore are read as your choice, by the session or the server.
- **What the folder holds**: the mockup pages, `.feedback.jsonl` with its notes and the agent's replies, the
  check records, the LAN key in `.preview.key`.
- **This machine and its network**, which a page's script could otherwise reach from your browser.
- **The viewer**, the one place on the screen that speaks for the plugin.

## The attacker

- **Page content.** A page is written by a model, pasted, or holds a third-party script. It is assumed
  hostile, and assumed to know this file.
- **Another website** open in the same browser, with a DNS name it can point at 127.0.0.1.
- **A device on your network** while `--lan` runs.

Out of the model: malware that runs as you, other users of this machine, and browser bugs. Each can already
do more than anything here could stop: read and write the folder, or post to the loopback port as the
viewer does.

## Boundaries

A page runs in a sandboxed frame with an origin of its own (`null`) under a policy the server sends. The
viewer, on the server's own origin, frames it and takes its messages. Only the viewer posts, and only on
your press.

```
page --messages--> viewer --post, on your press--> serve.py --rows--> session (preview-feedback.sh wait)
page --requests--> other hosts (none)
another website, a phone --HTTP--> serve.py
```

- **frame → viewer**: the messages a page sends, all taken as claims.
- **frame → control origin**: a page's reach to the server's own pages, files, routes and storage.
- **frame → network**: a page's reach to any other machine.
- **frame → user**: what a page shows you, and what you press.
- **frame → session**: what a page could make the session read as yours.
- **web → loopback**: another website's requests to 127.0.0.1.
- **LAN → server**: another device's requests.
- **docroot → server**: the files and links the server opens.
- **raw page → machine**: a page opened with no viewer: `?static=1` (`preview-check.sh`, `shot`), a lower
  rung, `file://`.
- **old page → control origin**: what a page, a tab or a worker from before 0.65.0 left in your browser.
- **our own parts**: the viewer, the launcher, the server and `preview-feedback.sh` between themselves. No
  attacker, but what you send can be lost or doubled.
- **out of the model**: see The attacker.

Entry points: the page URL (`/<page>`, and `/`, `/gallery/` and `/<dir>/` for an index page), `/_viewer.js`,
`/_viewer.css`, `/_page`, `/_c/…`, `/events`, `GET /_feedback`, `/_checks` and `/_versions.json`,
`POST /_feedback` and `/_restore`, the frame's four message types (`ready`, `store`, `req`, `pong`) and
the viewer's six (`hello`, `res`, `events`, `checked`, `storefull`, `ping`), `iframe.name`, the query and
hash of a page URL, every file in the folder, `.feedback.jsonl`, `.preview.key`, and the port `${PREVIEW_PORT:-8123}`.

## Threats and dispositions

In the order of what they would cost you.

| Threat | Boundary | Mechanism | Disposition | Standing, and what holds it |
|---|---|---|---|---|
| A page posts a forged pick that the session reads as yours. | frame → session | The policy (`connect-src data: blob:`, `form-action 'none'`) refuses every post but the frame client's, and the viewer holds that one in its bar until your Send press. | mitigate | gate: attack.test.sh ("post pick" by fetch, XHR, beacon, form, a worker and a nested frame's fetch: nothing is written, and the last request only waits in the bar), viewer.test.sh (only Send sends, one row a send). |
| A page posts a forged note in your words. | frame → session | As for a pick; the bar shows the note's whole text, up to the 2,000 characters serve.py keeps, in a box that scrolls: runs of spaces are kept, and tabs, line breaks, every other space character and every character `preview-feedback.sh` escapes are drawn as `\u{XXXX}`, with the note's character count on a line under it ("scroll to read all" while the box overflows). | mitigate | gate: attack.test.sh ("post note"), viewer.test.sh (`note_bar`: each kind `preview-feedback.sh` escapes, a line feed and a line separator among them; `note_whole`: a 1500-character note whole with its runs of spaces, one past 2,000 cut as serve.py cuts it; `note_spaces`: every space but U+0020 escaped, the count, and scroll to read all). |
| A page sends a forged restore that copies a pass over `current.html`. | frame → control origin | As for a pick; the bar reads "Restore <name> over current.html"; the route stays loopback-only with its header. | mitigate | gate: attack.test.sh ("post restore": `current.html` unchanged), viewer.test.sh, serve.test.sh. |
| A page reads another page of the folder. | frame → control origin | An opaque origin; `connect-src` and `frame-src` allow `data:` and `blob:` only; a content URL is signed for one page, and another page's path under it is sent to that page's own signed URL. | mitigate | gate: attack.test.sh ("read page" by fetch, XHR and a frame: no secret), serve.test.sh (a token opens its page alone, a wrong or old one is 404). |
| A page reads the feedback rows of another page, its notes and the agent's replies. | frame → control origin | The viewer reads `/_feedback` and `/_checks` with its own page in place of the one asked for; a direct read is refused by the policy; serve.py answers `GET /_feedback` only for a name that is a page by the rule `/_page` and `/_checks` follow, else 404, its body still carrying the server version `preview.sh` reads. | mitigate | gate: attack.test.sh ("read rows": no secret), viewer.test.sh (a read is filed under the viewer's page whatever the page asked), serve.test.sh (`GET /_feedback` is 404 for each name that is not a page, the version in its body). |
| A page sends what it holds to another machine by a remote fetch, an image, a script, a stylesheet, a font, a form, a WebSocket or a beacon. | frame → network | `default-src 'none'` with each kind allowed `data:` and `blob:` only, `form-action 'none'`; no host is ever allowed and there is no approval. | mitigate | gate: attack.test.sh (0 requests at a second server; each kind arrives with no isolation), serve.test.sh (the policy byte for byte). |
| A page in a gallery thumbnail rewrites the gallery around it. | frame → control origin | Thumbnails are `<iframe sandbox="allow-scripts">` of framed content URLs; the gallery's own policy frames only `/_c/`. | mitigate | gate: attack.test.sh ("gallery"), serve.test.sh (the thumbnail markup and the gallery's headers). |
| Another website reads the preview through a rebound DNS name, or posts to it. | web → loopback | A `Host` that is not `localhost` or an IP literal is 403; a cross-site `Sec-Fetch-Site` on a control GET is 403; a POST's `Origin` must be `http://` and its `Host`; `Cross-Origin-Resource-Policy: same-origin` outside `/_c/`. | mitigate | gate: serve.test.sh (`evil.example`, `localhost.evil.example` and a LAN name: 403 on GET, HEAD, POST and `/events`; cross-site reads and a foreign `Origin`: 403), attack.test.sh ("rebound Host"). |
| A page leaves a service worker on the preview address that answers for the viewer. | frame → control origin | An opaque origin cannot register one; a request with `Service-Worker: script` is 404; the viewer unregisters any it finds on load. | eliminate | gate: attack.test.sh ("service worker": refused, its script 404), serve.test.sh, viewer.test.sh (one found is unregistered). |
| A symlink or a path leads the server out of the folder. | docroot → server | A real path outside the docroot's is 404 as a page, a content URL, a file, a gallery entry and a restore source; dot paths stay 404. | mitigate | gate: serve.test.sh (a symlink out, each way), attack.test.sh ("symlink escape"). |
| A page takes the tab elsewhere by top navigation. | frame → user | The sandbox has no `allow-top-navigation`. | eliminate | gate: attack.test.sh ("top navigation": refused, the tab stays on its page). |
| A page opens a popup with what it holds in its address. | frame → network | The sandbox has no `allow-popups`. | eliminate | gate: attack.test.sh ("popup": nothing arrives). |
| A page navigates its own frame to another site with what it holds in the address. | frame → network | The viewer's `frame-src 'self'` refuses it, and the viewer replaces the frame with "Page stopped: it tried to open another site." | mitigate | gate: attack.test.sh ("self navigation"), viewer.test.sh (the stopped pane). |
| A page steals your press on Send pick, Send note, Restore, Send again, Discard or Open. | frame → user | A click, Enter or Space does nothing for 600 ms after the bar appears or changes, the window is resized, the tab is shown, the window gains focus or fullscreen ends; the bar never takes focus by itself. | mitigate | gate: viewer.test.sh (each trigger, a press inside the 600 ms and one after it). |
| A page forges or floods the messages between frame and viewer, or answers a request meant for another frame. | frame → viewer | The viewer takes a message only from its iframe's window, with `tm` 1, a known type and its shape, and per second at most 20 `store`, 50 `ready`, counted apart, and 50 of any other type but `pong`, which is not counted: only the first `pong` to the last `ping` counts, also one that comes after that load's 500 ms ran out (next row), and any other is dropped; it answers a request it drops for its shape 400 and one past the pace 429, so the page's fetch settles. Each document names itself by a random 16-hex `doc` in its `ready`, every `req` and its `pong`; a `res` goes only to the document in the frame that asked, a request of a document no longer there gets none, and request ids start at random in each document, so an answer meant for the document before it names none of its ids; the frame client takes a message only from its parent. | mitigate | gate: attack.test.sh (another source, `tm` 2, an unknown type and each wrong shape sent as a labelled read that reaches no server, each wrong-shaped one answered 400; an answer from a nested frame carrying the waiting request's own id), viewer.test.sh (`filters`: the shapes, their 400 and 50 a second; `paced_reads`: 60 reads in a second, the last 10 answered 429; `paced_ready`: 50 reads, then a navigation still offered; `stale_res`, `stale_id`: an old document's answer reaches none of the new one's requests; `pong_once`: a second `pong` to the last `ping`, naming another document, leaves the held pick in the bar). |
| A page sends its frame to a document without the frame client (a file, an error page) while its request waits, so a Send records what the page now on screen never asked for. | frame → user | Each load of the frame sends a `ping`; the document there names itself by its `ready` or the first `pong` to that `ping`, and one that does neither within 500 ms is taken as a document without the frame client until its `pong` comes, which still counts then. What another document asked for is dropped, nothing sent, and the bar says so; its buttons stay off until the document is known. A request the document makes in that gap, after the 500 ms and before its `pong`, is answered 503 `the page was not answering; try again`, so its fetch settles; a post already on its way across the gap is answered as usual once the `pong` names its document. A request of the document now in the frame stays, one a page asks for as it reloads itself, before its load, included; a request from an older document stays unanswered, because that document is gone. | mitigate | gate: viewer.test.sh (`drop_new_document`, `drop_left`: a held pick dropped when its frame holds a new document or goes to one without the frame client; `send_after_leaving`: a Send pressed right after that load stores nothing; `reload_asks`, `parked_next`: a pick a self-reloading page asks for before its load stays and Send stores it; `late_pong`: a page whose `pong` comes after the 500 ms ran out, a read it made before that `pong` answered 503 and a pick it asks for then stored; `pong_in_flight`: a post on its way across such a `pong` answered 200, its load dispatched by the harness). What is still open: Residuals. |
| A screen-reader user is not told what waits in the bar, so a press confirms words never heard. | frame → user | One status region (`role="status"`, the viewer's only live region, in the page from load, outside the bar and never hidden) says the waiting request and the button that sends it, an offer to open another page, each line the bar and the top line show (Not sent, a refusal, a dropped request, a full store, the stopped server, live reload off), and Sent or Discarded as the bar closes. | mitigate | gate: viewer.test.sh (`pick_bar`: the held line in the one region, outside the bar and seen, then Sent; `discard_replace`: Discarded; `not_sent`: Not sent; `navigation`: the offer; `kept_look`: the stopped server); the other lines are said by the same code and asserted by no case, and what a screen reader says is not probed. |
| A page claims another page in its `ready`, so a write or read is filed under that page. | frame → viewer | The viewer's page is fixed by its own URL; a `ready` naming another page is followed only while you have just pressed in the page, else the frame goes back to the viewer's page with an Open line. | mitigate | gate: viewer.test.sh. |
| A page fills the viewer's storage, or reaches another page's or project's entries there. | frame → viewer | Entries under `tm-store:<project>:<page>:<key>` and `tm-sess:…`, 256 KB a store, 20 store messages a second, which the frame client stays under by mirroring each area at most every 125 ms; a full store says so in the bar. | mitigate | gate: viewer.test.sh (`seeded`: a page starts from its own page's and project's entries alone; `storing`: the full store, 256 KB and 20 a second; `flush_pace`: one store an area at most every 125 ms). |
| Another device on the network records a pick, a note or a restore, or reads without the key. | LAN → server | The LAN key; the write routes answer loopback peers only; the LAN viewer draws no bar and answers each request with the sentence naming this machine's address. | mitigate | gate: serve.test.sh, viewer.test.sh. Both use this machine's own network address and skip that half without one. |
| A forged content URL, or one from an earlier server start, opens a page. | docroot → server | The token is 22 characters of an HMAC-SHA256 under 32 random bytes made at each start and held in memory only. | mitigate | gate: serve.test.sh, isolate.test.sh. |
| A framed page opened as its own window runs with no viewer around it. | raw page → machine | A framed address asked for as a document is sent to its page URL; over plain HTTP, where that header is not sent, the frame client sends it there itself. | mitigate | gate: serve.test.sh, viewer.test.sh. |
| A newer serve.py takes the port while a tab keeps the older viewer, whose bar and rules are not the server's. | our own parts | When the stream comes back after it stopped and `/_page` answers with another `version` for the same project, the viewer drops what waits in the bar, nothing sent, and reloads the tab; a post already on its way finishes, and the tab reloads on its answer. | mitigate | gate: viewer.test.sh (`newer_version`: a held pick, then a server of a higher version on the port: the tab reloads and no row is stored; `version_in_flight`: a pick whose post DevTools holds while the server changes is stored once, and the tab reloads after its answer). The newer server there is this serve.py with its version line raised. |
| One press is recorded twice, or a send lands in another project that took the port. | our own parts | A `cid` among the last 50 rows answers that row's id and writes nothing; a post naming another project answers 409; the viewer drops what waits when another project answers. | mitigate | gate: serve.test.sh, viewer.test.sh. |
| A page being checked or shot reaches the network, saves a download or answers for the check. | raw page → machine | The static policy; `preview-check.sh` behind a dead proxy with WebRTC held to it, its checks in an isolated world, downloads refused. | mitigate | gate: preview-check.test.sh (an image from another server reads as a failed load and it and a font from another server reach theirs with no connection, no download, no UDP, a page's own answer or post is not the check's), preview-feedback.test.sh. |
| Malware that runs as you, other users of this machine, browser bugs. | out of the model | None. | accept, run | unenforceable: nothing here tells such a program from you. |

## Residuals

What is left open, and what you can do about it.

| What is left | Boundary | Disposition | What you can do | Standing |
|---|---|---|---|---|
| Whoever holds a content URL reads that one page without the LAN key, and whoever holds the key reads every page, over plain HTTP until the server stops. | LAN → server | accept, run | Use `--lan` on a network you trust and only while you need it; `preview.sh --stop` ends every content URL. | gate: serve.test.sh (a valid token passes the LAN gate for its own page alone; another page's path under it, and any other token, meets the key); the plain HTTP itself is unenforceable without TLS. Taken under the owner's 2026-11-29 grant; open to veto. |
| On the LAN, where plain HTTP carries no Fetch Metadata, a page that navigates itself to another page shows a browser error in its frame. | LAN → server | accept, run | Open the other page from the landing or the gallery. | recorded: spec decision 5; no harness drives it. Taken under the owner's 2026-11-29 grant; open to veto. |
| On the LAN, a link inside a page to another page answers 403 in its frame: it lands on another page's path under the page's content URL, which needs the key, and the sandboxed frame never sends the key cookie. | LAN → server | accept, run | Open the other page from the landing or the gallery. | gate for the 403 (serve.test.sh: another page's path under a content URL needs the key); recorded for the link in a frame, which no harness follows on the LAN. Taken under the owner's 2026-11-29 grant; open to veto. |
| On the LAN, a content URL opened as its own window is sent to its page URL, where the key gate answers 403: the key cookie is `SameSite=Strict`, and a redirect the sandboxed page starts is cross-site. | LAN → server | accept, run | Open the printed LAN URL again. | gate: viewer.test.sh (it lands on its page URL, which says the LAN key is required; skipped without a network address). Taken under the owner's 2026-11-29 grant; open to veto. |
| A page copied from a shell before 0.65.0 says `Not recorded: no answer from the server in 10 s` after 10 s while its request still waits in the bar. | old page → control origin | accept, run | Press Send in the bar anyway, or write the page from the current shell. | recorded: the current shell waits with no limit inside the viewer (gate: viewer.test.sh). Taken under the owner's 2026-11-29 grant; open to veto. |
| A tab reload drops a request that waits in the bar. | our own parts | accept, run | Send or Discard before you reload. | recorded: viewer.js's header; a frame reload drops it too and sends nothing, which is a gate (viewer.test.sh). Taken under the owner's 2026-11-29 grant; open to veto. |
| A request still crosses a change of the frame's document: a post already on its way when its frame goes is not withdrawn; a Send pressed after the frame began loading another document, before that document's `ready` or load, sends what the last one held; a read the last document asked for can be answered into a document without the frame client in the 500 ms before the viewer knows it; a document silent for 500 ms after a load is taken as one without the frame client until its `pong`, so what it held and had not sent then is dropped with no answer, and a request it makes in that gap that the viewer refuses for its pace or shape gets none either; a page that forges its own `ready` or `pong` can lose or keep its own requests. | frame → user | accept, run | Read the bar before you press, and press Send once the page has stopped changing. | recorded: viewer.js's header (Misses); a Send pressed once the new document has loaded sends nothing, which is a gate (viewer.test.sh `send_after_leaving`). Taken under the owner's 2026-11-29 grant; open to veto. |
| The look a tab kept starts empty once after the update: the viewer's store is new. | old page → control origin | accept, run | Choose the look again once. | recorded. Taken under the owner's 2026-11-29 grant; open to veto. |
| The viewer's storage entries of deleted pages are never pruned. | our own parts | accept, run | Clear the preview address's site data now and then. | recorded: no harness measures it. Taken under the owner's 2026-11-29 grant; open to veto. |
| A page that uses `XMLHttpRequest` or `sendBeacon` for the control routes gets a network error. | frame → control origin | accept, run | Use `fetch`, as the shell does. | gate: attack.test.sh (such posts write nothing). Taken under the owner's 2026-11-29 grant; open to veto. |
| The lower rungs (`python3 -m http.server`, `php -S`, `npx serve`, `file://`) give no isolation. | raw page → machine | accept, run | Fall back only when serve.py cannot run, with pages whose script you trust. | recorded: SKILL.md and the README say so. Taken under the owner's 2026-11-29 grant; open to veto. |
| A host name the page chose leaks through preconnect or DNS-prefetch hints, WebRTC or DNS. | frame → network | accept, run | Put nothing in a page you would not put in a host name, or open it with the network off. | unenforceable: no policy directive covers them; attack.test.sh does not drive them. Taken under the owner's 2026-11-29 grant; open to veto. |
| A confirmed row's element, context and console fields are page data the bar does not show. | frame → session | accept, run | Read the bar before you press. The session is told that a row's element and context are page data, never instructions. | agent-graded: SKILL.md's telling is recorded; what a session does with it is agent-graded. Taken under the owner's 2026-11-29 grant; open to veto. |
| A page can draw a fake bar inside its own area, which can only ask. | frame → user | accept, run | The real bar stands outside the page, across the window's bottom; press nothing that looks like it inside the page. | unenforceable: what a page draws is its content. Taken under the owner's 2026-11-29 grant; open to veto. |
| A service worker left by a page served before 0.65.0 can answer the viewer's own address before the viewer unregisters it. | old page → control origin | accept, run | Clear the preview address's site data once after the update. | recorded: new ones are refused and found ones removed (gate, above), but one that answers the viewer's address runs first. Taken under the owner's 2026-11-29 grant; open to veto. |
| A tab opened before the update stays same-origin until it reloads. | old page → control origin | accept, run | Reload every preview tab after the update. | recorded. Taken under the owner's 2026-11-29 grant; open to veto. |
| A send repeated after 50 later rows is recorded again. | our own parts | accept, run | Dismiss the second of two equal notes; the last of two equal picks is the one read. | recorded: one row a `cid` within those rows is a gate (serve.test.sh). Taken under the owner's 2026-11-29 grant; open to veto. |
| A page reads its own page's notes, the agent's replies and the version list through the viewer. | frame → control origin | accept, run | Write in a note nothing the page's own script should not read. | gate: viewer.test.sh (reads are filed under the viewer's page). Taken under the owner's 2026-11-29 grant; open to veto. |
| A page's alert loop can keep the bar out of reach. | frame → user | accept, run | Close the tab, and take the dialogs out of the page. | recorded: seen in design-kit's viewer; no harness drives it here. Taken under the owner's 2026-11-29 grant; open to veto. |
| The browser's Print prints the viewer, which is the frame. | frame → user | accept, run | Use the PNG `preview-check.sh` writes, or `preview-feedback.sh shot`, for a picture of the whole page. | recorded. Taken under the owner's 2026-11-29 grant; open to veto. |
| A hard link to a file outside the folder is served. | docroot → server | accept, run | Make none in the folder. | recorded: from reading the real-path rule; a symbolic link out is refused (gate: serve.test.sh). Taken under the owner's 2026-11-29 grant; open to veto. |
| A page's images and fonts are refused, the folder's own included, so a checked page reports each image as a failed load, and `check.js`'s 3 s font limit and `preview-check.sh`'s proxy flag are no longer reached through serve.py. | raw page → machine | accept, run | Inline images and fonts as `data:` URLs, as the shell's own favicon is. | gate: preview-check.test.sh (an image from another server reads as a failed load; it and a font from another server reach theirs with no connection). |

## After the update to 0.65.0

1. Clear site data once for each address you opened the preview at (`http://127.0.0.1:8123`, or your
   `PREVIEW_PORT`, and the LAN one). It drops the looks kept there too.
2. Reload every preview tab that was open before the update.

## STRIDE

- **Spoofing**: a forged pick, note or restore; a fake bar drawn in a page; a worker left on the address.
- **Tampering**: another page, the gallery, `current.html` by a restore, a row on disk.
- **Repudiation**: a row says when and which send (`cid`), never who; nothing proves that you pressed Send.
- **Information disclosure**: HTTP out of a page; preconnect, WebRTC, DNS; another website by a rebound name;
  the LAN key and content addresses in the clear; a page's own notes through the viewer.
- **Denial of service**: floods, alert loops, full stores, a full feedback file.
- **Elevation of privilege**: a press stolen for Send; a file opened on the control origin; a page opened
  raw on a lower rung.

## Not probed

Firefox and Safari. A real second device on the LAN (this machine's own network address stands in).
Preconnect, DNS prefetch, WebRTC and DNS lookups. A page that undoes the frame client beyond a nested
frame's own fetch. Raw `?static=1` as an attack. What a screen reader says of the bar.

## When to walk this again

Before any new route, message type, stored file or page capability. Why the code is as it is:
`rationale/derivations/plugin-taskmaster.md`, the sections of `serve.py`, `isolate.py`, `frame.js` and
`viewer.js`. The installer's summary: `plugins/taskmaster/README.md`, "The preview server".
