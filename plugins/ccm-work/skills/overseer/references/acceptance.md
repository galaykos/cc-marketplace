# Acceptance — a milestone is done when a user could use it

`parts/overseer/scripts/program.sh accept --id <id>` closes a milestone only when its kind's evidence
kinds are recorded — these nine for every kind with a screen (the `ui` evidence profile,
`kinds.tsv` column 4, the default; a kind with no screen is "Headless kinds" below) —
each with a `--file` that exists at record time and still exists at
accept time, and each recorded after the last gated worker or follow-up dispatch and at the milestone
branch's current tip (**gate**, exit 2 otherwise; a screenshot deleted after recording
un-accepts; a walk before the last fix cycle or the last commit is re-run, not re-dated;
an edit left uncommitted after the walk is not seen). Nine rows on one file, and a milestone with neither a
gated reviewer dispatch nor a gated brief, each draw a WARN, not a refusal.
That the file was LOOKED AT is a **gate** since 0.4.0: `parts/overseer/hooks/track-read.sh` ledgers every
`Read` while a program is open, and `evidence add` refuses a file no Read in this session
touched since it last changed (a re-captured screenshot is unread again). Open the artifact
with `Read` — a PNG renders — before recording it. What it must SHOW is judged by you
(**agent-graded**); that the run behind it was real stays **unenforceable**, which is why
every item names a file a human can open. Without a session id (a plain terminal) or with
no Read tracked for the session (hook not loaded) the gate says so and records — fail-open,
never silent.

| Kind | What was done | The file |
| --- | --- | --- |
| `tests` | the project's full suite plus types, lint and build ran on the milestone branch at HEAD | one saved output holding EVERY command's tail — a `tests.txt` with only the suite is a partial claim |
| `browser-happy` | every acceptance line's happy path performed in a real browser | screenshot per line under `milestones/<id>/evidence/`, **with the success feedback in frame** (toast, confirmation, new row); a screenshot after the toast has faded proves the page, not the feedback — capture within the toast's lifetime or freeze it |
| `browser-error` | every acceptance line's error path performed: invalid input, too large, wrong type, unauthorised | screenshot of the error state, input preserved; an error path the browser cannot reach with one user (a 403 for another member) is proven by a named test and said so in the note |
| `viewport:mobile` | the feature walked at 375 px wide | screenshot; no horizontal scroll; primary action reachable; tap targets measured |
| `viewport:tablet` | same at 768 px | screenshot |
| `viewport:desktop` | same at 1280 px | screenshot |
| `console-clean` | browser console and network panel read after the walk, since the last navigation | the dump — zero errors the milestone introduced; one that also shows on the base branch is named in the note and goes to step 6 as a suggestion |
| `keyboard` | the full path driven with Tab, Enter, Space and Escape only, from page load to the success feedback, including the destructive action's confirm | screenshot with the focus ring visible on the primary action, plus the key sequence in the note |
| `motion` | `prefers-reduced-motion: reduce` emulated — Playwright MCP: `browser_emulate_media` with `reducedMotion: "reduce"` (an older MCP without it: `browser_run_code_unsafe`, RCE-equivalent, with `await page.emulateMedia({ reducedMotion: 'reduce' })`; `browser_evaluate` cannot), Chrome MCP: DevTools rendering — and the walk repeated | screenshot; the note says which animations stopped and that none looped |

## Headless kinds — the milestone with no screen

A kind whose `kinds.tsv` row carries the `headless` profile (`audit`, `library`) has no
viewport to walk, so `accept` requires exactly two kinds (**gate**) and none of the browser
rows above. The nine rows assume a screen; a research pass or a CLI change has none.

| Kind | What was done | The file |
| --- | --- | --- |
| `tests` | as above; on an `audit` milestone it is the baseline suite, proving the tree the pass read is still green and nothing was edited in passing | one saved output holding EVERY command's tail |
| `run-log` | the command the milestone exists to make work, run and captured: the CLI invocation, the script, the query, the harness, the analysis that produced the findings | the saved output with the command line at its head and the exit status at its foot — the run itself, not a note saying it ran |

Two kinds, two files: the suite tail and the run are different runs, and `accept` WARNs
when every row points at one file. Of the Protocol below, steps 2-5 (serve, walk three
widths, read the console) have nothing to act on; 1, 4's charter check, 6, 7 and 8 bind
unchanged — the file is still `Read` before it is recorded, the row is still newer than
the last gated worker dispatch, and a FAIL is still a finding, not a softened line. A
headless milestone may record any other kind too; only these two are demanded.

Optional kinds, recorded when produced: `a11y` (`/ccm-design:audit` result), `review` (the
reviewer pass), `perf` (a measured metric), `dark-mode` (required by judgment, not by
script, when the app ships a theme switch — one screenshot per width in the dark theme),
`progress` (an in-flight capture under a throttled network for any upload or long action;
the loading state the charter promised must be seen, not inferred from the code).

## Protocol

1. **Suite first, by receipt.** Each command in the brief's verify set that has a fresh
   receipt at the milestone branch HEAD — ccm-work's `parts/task-runner/scripts/check-receipt.sh check --name
   <name> --cmd "<it>"` or ccm-work's `parts/git-workflow/scripts/receipt-fresh.sh` (each plugin's root is a
   `skill-path.sh <plugin> <skill>` result minus `/skills/<skill>/SKILL.md`) prints `fresh:`; the run's
   close records the suite as `--name suite` — is not re-run. Run only the rest, each through
   `check-receipt.sh run --name <name> -- bash -c '<it>'` so `ccm-work:finish` reuses it too. The
   `tests` evidence is one file listing every command with its receipt log path or its tail.
   The same tree is never suite-tested twice. Red → back to the fix loop; acceptance
   never starts on a red suite. Then
   `git status --short --untracked-files=all`: every untracked path is in the milestone's
   scope or explained (a compiled `a.out`; other plugins' scratch — `.cc-artifacts/`, or from
   older plugins `.claude/candor-last-*`, `.claude/comment-discipline/`, `.claude/code-review/`,
   `.claude/task-runner/`, `.claude/taskmaster/`). Name them in the walk note or
   propose the ignore lines as a suggestion; "not mine" is an explanation only once written.
2. **Serve the app from the BUILT assets.** Kill any dev server a worker left (`lsof -i`
   on the Vite port), delete the framework's hot file (`public/hot` in Laravel) — a walk
   served from HMR modules is not a walk of what ships; then use the project's own serve
   command (`composer run dev`, a compose stack, `php artisan serve`); pick a port
   nothing else holds (the marketplace's preview server sits on 8123) and confirm the URL
   answers with the page you expect before opening a browser — a 404 on a route the suite
   passes is a wrong port, a 500 is usually a migration the tests ran and the dev database
   did not. Seed or register whatever the walk needs (a user, a team) through the app's own
   paths, not by editing the database.
3. **Walk it, three widths.** Prefer the Playwright MCP (`browser_resize`, `browser_snapshot`,
   `browser_take_screenshot`, `browser_console_messages`) or the Chrome MCP; delegate the
   walk with the browser-tester prompt when the walk is long. Without any browser tool,
   `npx playwright test` with a generated spec is the last resort — and if that is also
   unavailable, the milestone stays `accepting`: tell the user what is missing and ask how to
   go on. Never substitute a `curl` of the HTML for a browser.
   **Newcomer pass**, when the milestone changes how a user gets something done: one reader (`dispatch
   check --kind reader`) with a browser, told who the user is, what they want and the URL, never the
   screens or the acceptance lines, tries it and returns where someone new gets stuck, one line each.
   Those lines are findings for step 6.
4. **Charter and product-truth check.** Open `charter.md` § Product decisions next to the
   running app: every state it promised (empty, loading, skeleton, progress, success,
   error) is seen, or the user picks: build it, or take it out of the charter
   (`program.sh decision add` records the answer) before accept. For any marketing or summary
   surface (a homepage, a dashboard card, an onboarding screen): every capability, noun and count it shows exists in a done or
   queued milestone with the same words — the overseer is the only one who sees all the
   milestones, so this check is yours, not a reviewer's. Take your own product look
   here, before anything is recorded (full-page screenshots at 1280 and 375, light and
   dark): reviewers grade code against a spec; only you grade the spec against the
   product. What you see goes to step 6. For an `integration` milestone
   (or the last one when every branch already contains the others) the walk crosses
   features in one tree — landing page → sign in → each feature in the order a new user
   meets them — and that walk is the evidence, not a re-run of each milestone's own.
5. **Read the console** after the walk, not before: hydration warnings, 404s on assets,
   failed XHRs are findings. Read since the last navigation — a log carrying an earlier
   wrong-port error is not "clean because we fixed it".
6. **Triage once, with the user, before recording anything.** Finish steps 3 to 5 first, then list
   every finding from the whole walk, numbered, and ask in one pass which to fix now, drop or put
   off: a multi-select, one option per finding, saying what the fix costs and what leaving it means.
   Recording first means the first fix voids all
   nine rows (the stale-evidence gate), and fixing as you go means one re-walk per finding.
   Hands-off: do what you would recommend.
   - **Recommend a fix:** a brief acceptance line that FAILs, or a reproduced `critical`/`high`
     on something this milestone built or changed. Never soften an acceptance line to make it
     pass; only the user changes one.
   - **Recommend a suggestion** (`program.sh suggestion add --from <id>`):
     everything lower; anything that also shows on the base branch; a miss against the
     list below on a screen the milestone did not touch.
   - Send all the picked fixes as one dispatch (`<n>-followup.md` to a live worker, `<n>-fix.md`
     to a fresh one), then walk again. The second walk is a regression pass over the same
     lines: recommend a suggestion, not another cycle, for a new observation below the bar.
   - A milestone buys three fix dispatches, counted across review and acceptance — every
     worker gated during acceptance is one, whatever its name (**gate** — `dispatch check`
     refuses the fourth). Then ask: park it with the failing line as the reason, buy one more
     (`--over-cap "<their words>"`), or change the line. Hands-off parks it (**agent-graded**).
7. **Record**, one call per item. A browser tool writes screenshots only inside its own
   allowed roots (the Playwright MCP: its `.playwright-mcp/` dir under the session cwd);
   save there, then move the files into `milestones/<id>/evidence/`, `Read` each one (the
   read gate refuses a file this session never opened), then record:
   `program.sh evidence add --id m1 --kind browser-happy --note "upload → toast" --file <png>`.
8. **Accept.** `program.sh accept --id m1`. Exit 2 lists what is missing; produce it.

## What the browser walk is checking for, beyond "it renders"

On the screens this milestone built or changed. A miss is a failed line when the brief's
acceptance names it or it blocks the path a user takes; otherwise step 6 recommends it as a
suggestion (**agent-graded**).

- The primary action is findable without instructions; the empty state tells a new user
  what to do; an error names the fix and keeps the input.
- Nothing depends on hover on the mobile width; tap targets ≥ 44 px; text does not
  overflow its container; images keep their aspect ratio.
- Animations respect `prefers-reduced-motion` (the `motion` kind) and nothing loops.
- Keyboard: the whole path, not one Tab (the `keyboard` kind); focus is visible and lands
  somewhere sensible after a destructive action removes the element that had it.
- After a reload the state the user created is still there.

Harness note (three simulations, three false alarms): a Playwright page has no focused element
until something is clicked — click a blank area before the first `Tab`, or the keyboard walk
"does nothing" and the finding is yours, not the product's.
