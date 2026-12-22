# Changelog

All notable changes to the `ask-ledger` plugin.

## 0.5.0 — 2026-12-21

- **Reading line.** Your first reply to a session's first work request restates the ask in one line, `Reading: <the ask in one sentence, naming what you inferred and what you will not do yet>`, so a silent reinterpretation becomes visible before work starts. A line anywhere in that turn counts; missing, the turn is sent back once and the next stop lets it go with one line saying so. Questions and slash commands owe nothing. Off alone: `CC_ASK_LEDGER_READING=off` or the `cc_ask_ledger_reading` option. Standing: gate on the line existing, agent-graded on whether it is true.

## 0.4.14 — 2026-12-19

- **A name you ask about again is asked about again.** After a block whose retry stopped while a subagent ran, or was cut off, a later prompt naming the same thing had its miss dropped with the give-up line instead of sent back. A prompt that names a name again now re-arms its one block. Standing: gate — `gate-hook.test.sh` 13f; 6e now asks the same name again, so the reset after a clean stop is tested too.
- **The give-up line reaches you.** "After one block the reply still does not say what happened to …" went to stderr, which a passing Stop hook shows no one. It is now the stop's on-screen line, and joins the block's line when another name is sent back in the same stop. Standing: gate — `gate-hook.test.sh` 6a, 6g.

## 0.4.13 — 2026-12-18

- **The Stop gate asks about each name once per request.** A second Stop whose reply still does not account for a name passes, drops the name and leaves a one-line warning, so a word no reply can account for no longer holds the turn twice in a row. A name a later prompt adds gets its own block. Standing: gate — `gate-hook.test.sh` 6–6g; mutation row `ask-ledger-second-block`.
- **Markdown headings and quoted lines are not names.** `## Overview` (the app's Create PR prompt) and the first word of a `> …` quoted line no longer ledger. A name opening a bullet still does. Standing: gate — `ledger-hook.test.sh` 18g–18k.
- Shared prompt-shape block re-pasted (`cc_prompt_unrelay` relay parser; the desktop app's Create PR button prompt reads as a ship request); no behaviour change in this plugin.

## 0.4.12 — 2026-12-18

- **Fewer things the request never named.** A tag's attribute values (`<hc from="t2p">`) are markup, not names, while prose between angle brackets (`count<limit and limit>0`) is left alone; a capital opening a parenthetical phrase followed by a lowercase word (`(Standing yes: …)`) starts a clause, while names in parentheses (`(Laravel)`, `(Stripe, PayPal)`) still count; plural acronyms (`PRs`, `APIs`, `UIs`, `MCPs`) join the stop list beside their singulars. Each was a final reply sent back to account for a word nobody asked for, in 4 of 12 product sessions mined on 2026-12-18. Standing: gate — `scripts/__tests__/ledger-hook.test.sh`, cases 18a–18f.

## 0.4.11 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_ASK_LEDGER` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.

## 0.4.10 — 2026-11-21

- **The Stop gate's two-block limit is per ask, not per session.** The block count was never reset, so after two blocks anywhere in a session every later ask that left a name unaccounted drew only the give-up warning: the gate stopped gating in exactly the long sessions where names pile up. The count now resets when a final message accounts for every owed name, and when the gate gives up. Residual: a turn interrupted between blocks carries its count into the next ask.
- README: the gate needs a line naming each owed name with one of the four words, not one line per name; one line can cover several names, and prose like "Laravel was not substituted" passes. `lane.tsv` and the plugin description now name `pending`, the check-shell deferral (0.4.8) and the per-ask limit, and say the ledger grows on every work-shaped prompt, not only the first.
- Standing: gate (`gate-hook.test.sh` 6c–6e; 6c and 6e fail against 0.4.9).

## 0.4.9 — 2026-11-17

- **`<name>: pending → what remains` accounts for unfinished work.** Only `as named`, `substituted` and `omitted` counted, and unfinished work fits none, so in one long run the model carried "<name>: in progress" on 71 replies. `pending` now counts like the others: the name leaves the ledger at that stop and later replies owe nothing for it. The trade-off, chosen deliberately: nothing checks at the end of the work that a pending name was built as named. "in progress" alone still does not count.
- README: a running background shell that names a check defers the Stop gate (0.4.8); the line still said no shell counted.
- Standing: gate (`gate-hook.test.sh` 5p–5r; 5p and 5q fail against 0.4.8).

## 0.4.8 — 2026-11-17

- **No ledger from desktop-app events.** A `<ci-monitor-event>` (Auto-fix's CI report), a `<side-sessions-event>` or a bare `<cross-session-message>` prompt is now a harness frame (shared prompt-shape block). Before, a CI event ledgered its check names (`Auto-fix pull requests`, `Failing checks`, `ci (php 8.4)`, `ultra`), and the next reply had to account for each.
- **"Turn on Auto-fix" is not a fix request.** A capitalised hyphen compound mid-clause is a name, so the `fix` inside `Auto-fix` no longer makes the prompt work-shaped. A lowercase `fix the …` beside it still is.
- **The Stop gate waits for a background check.** A running background shell whose command or description names a check (test, suite, phpunit, pest, phpstan, lint…) defers the demand like a running agent: the host lists a background Bash as `type: "shell"`, and a worker that ends its turn while its suite runs leaves only that shell listed (probed on CLI 2.1.325). A dev server still does not defer it.
- Standing: gate (`ledger-hook.test.sh` 17a–17d, `gate-hook.test.sh` 13d–13e; 17a–17c and 13d fail against 0.4.7).

## 0.4.7 — 2026-11-05

- **An offer cut stops at the next `and`/`then`/`but` clause.** A pre-merge review found `use Kenney packs or generate with Comfy and add Stripe` dropping `Stripe`. Pinned by `ledger-hook.test.sh` case 13z2. The Stop gate's deferral also counts every listed subagent or teammate, whatever its status, as candor's gate does (an entry leaves the list at hand-back).
### Fixed
- **Fewer non-deliverables ledgered as names (retro 2026-11-05, issue 12).** Real sessions ledgered `CLAUDE` and `M0` from "Read CLAUDE.md and continue with Milestone 0", `77eb` and `8aca` from a session id and a notes path, `3D etc`, `MCP`, `Comfy` from an either/or offer, and `Laravel+InertiaJS+React` as one name the reply's "Laravel + Inertia + React" could not match. `hooks/ledger.sh` now skips an all-caps file name, a capital-and-digits label, the word Milestone, digits followed by two or more lowercase hex letters, MCP, every name after an `or` up to the next clause mark, and a filler word after a digit token (`3D etc` is `3D`). It splits `A+B+C` into its parts, so each is checked against the repo. Residuals: a name offered after `or`, an `S3`-style name and an all-caps file the ask is to create no longer ledger. The user's quoted phrase ("take usage without any result") was already fixed in 0.4.1.
- **A rename target ledgers.** `rename` makes a prompt work-shaped, and the hyphen- or underscore-joined target of "rename … to" is a name: "rename the plugin to unity-traps" ledgers `unity-traps`.
- **The Stop gate lets an interim reply end while this session's background agents run.** It blocked "work isn't finished, background jobs running" and similar waits. When the Stop payload's `background_tasks` lists a running subagent or teammate, the stop passes, names the reply accounted for still leave the ledger, and the rest wait for a later stop. A background shell does not count, since a dev server never ends. Without the array (an older CLI) the gate blocks as before.
- Pinned by `ledger-hook.test.sh` 13u-13ac and 16b, and `gate-hook.test.sh` 13a-13c. 13u, 13v, 13w, 13x, 13y, 13z, 13aa, 13ac, 16b and gate 13a fail against 0.4.6.

## 0.4.6 — 2026-10-28

### Changed
- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/gate.sh`, `hooks/ledger.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.4.5 — 2026-10-28

### Changed
- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/gate.sh`, `hooks/ledger.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-ask-ledger.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.4.4 — 2026-10-26

### Changed
- **The Stop check tells the person why it sent the turn back.** A block is now
  `{"decision":"block","reason":…,"systemMessage":…}` on stdout with exit 0 instead of
  exit 2: the reason is the same text as before and still reaches the model, and one plain
  line ("ask-ledger sent the turn back: the reply does not say what happened to <names>.")
  is shown to the person (probed on CLI 2.1.310). Which stops block, the two-block ceiling
  and the give-up warning are unchanged. Pinned by `gate-hook.test.sh` cases 3 and 3b.

## 0.4.3 — 2026-10-26

### Changed
- **Plain wording for the prompt note and the Stop check.** The note no longer says
  "ledger" or "confessed": it lists the names and the three answer lines the final reply
  must carry. The block leads with the names the reply did not cover. The answer format
  the check parses (`<name>: as named` | `substituted` | `omitted`) and which stops block
  are unchanged. Pinned by `gate-hook.test.sh` cases 4, 11a and 12c.

## 0.4.2 — 2026-10-14

### Fixed
- **A paste is no longer read as the ask.** `<pasted_content id="…">` blocks fed both the
  work-shape test and name extraction: in five reviewed sessions the host's paste id, log
  tokens and a pasted dialog's quoted label were ledgered, a paste's own `update` made a
  question work-shaped, and every one of the five blocks was a false positive (in two the
  model told the user to turn the gate off). Each `<pasted_content …>…</pasted_content …>`
  span is now cut first; ask text on the same line as either tag still counts. Residual: a
  name that appears only inside a paste no longer ledgers. Harness cases 13h, 13i and 13k
  in `ledger-hook.test.sh` pin it; each fails against 0.4.1.
- **One harness-frame list, shared.** The prompt prefixes this hook skips (system reminder,
  task notification, Stop hook feedback, another session's message, a hand-back) and the
  paste cut now come from the byte-locked `templates/blocks/prompt-shape.md`, the copy
  skill-router and code-review paste too, so the three lists cannot drift apart again.
  One widening: a `<task-notification` that carries attributes is also skipped. Case 13n
  pins it and fails against 0.4.1. Two narrowings: an opening `<pasted_content` tag with no
  closing tag after it now cuts only itself, where the cut used to swallow the rest of the
  prompt and its ask; and the hand-back marker makes a frame only where a line opens with
  it, so an ask quoting it mid-sentence ledgers. Cases 13o and 13p pin them; each fails
  against 0.4.1. Standing: gate (`ledger-hook.test.sh`; the byte lock is `validate.sh`'s
  shared-block check).
- **A `/loop` wakeup writes no ledger.** A scheduled fire reaches the hook as plain prompt
  text. In two reviewed sessions it was always text the model had written for
  ScheduleWakeup, so its names were the model's own. The `/loop` that sets a user's loop
  is a slash command this hook already skips. A host `/loop` tick (`# Autonomous loop …`,
  `# /loop tick …`) is now a frame. A prompt equal to a ScheduleWakeup or CronCreate call's
  `prompt` in this context's transcript is skipped (the shared block's
  `cc_prompt_scheduled`; the payload does not mark it). Residual: a prompt the user retypes
  verbatim while its call is in the transcript is skipped too. Cases 13q and 13r fail
  against the hook before this change; 13s, a typed ask beside the call, still ledgers.
- **An in-word apostrophe no longer opens a quote.** In "doesn't or didn't" the span
  between the two apostrophes ledgered as the name `t or didn`. Apostrophes between two
  letters are masked while quoted terms are found and restored inside them, so
  `"Stripe's checkout"` still ledgers as typed. Residual: the second apostrophe of
  `rock'n'roll` still opens a quote. Cases 13j, 13l and 13m pin it; each fails against 0.4.1.
- **A block asks for the answer's verdict before the accounting lines.** The retry a block
  forces is the last thing the user reads, and when it held only `<name>: …` lines users
  re-asked the question already answered above it. The block now says to restate the
  answer's one-line verdict first. Whether the retry does so is agent-graded; case 4b in
  `gate-hook.test.sh` pins the wording only.

## 0.4.1 — 2026-10-11

### Fixed
- **A quoted phrase is no longer ledgered as a name.** Any quoted span of 2-40 characters
  counted, so a review ask quoting the axis "take usage without any result" ledgered the
  whole description and the Stop gate blocked the turn until the model wrote an
  accounting line for it — a full extra turn for a name that was never a deliverable. A
  quoted span now ledgers only at one to three words (`"digimon"`, `'checkout total'`).
  Residual: a quoted name of four or more words is no longer ledgered. Harness case 1b in
  `ledger-hook.test.sh` pins it and fails against 0.4.0.

## 0.4.0 — 2026-10-08

### Fixed
- **An accounted name is no longer owed by every later turn.** The ledger was
  session-cumulative: in a measured session the prompt "lets check if it works,
  Iinstalled it" ledgered `Iinstalled`, the turn's final message wrote
  `Iinstalled: as named`, and `hooks/gate.sh` still blocked two later turns whose prompts
  never named it ("resume the survey" among them) — spending the session's two blocks on
  it, so the model wrote the line at the end of every turn after. Each Stop now rewrites
  the ledger to the names its final message did not account for. A retry after a block
  owes only the names the block listed (it had to repeat the lines it already wrote); a
  later prompt that names an accounted name again owes it again; the give-up after two
  blocks drops the names it warned about instead of warning about them every turn after.
  The 12-name cap now counts names still owed, not every name the session ever ledgered.
  Residual: a later turn that undoes an accounted name without naming it is not asked
  about. Harness cases 6b and 10-12 in `gate-hook.test.sh` pin it; each fails against
  0.3.1.
- **`hooks/ledger.sh` no longer takes a capital `I` glued to the next word for a name.**
  `I` before a word starting with `i` (`Iinstalled`), an apostrophe-less contraction (`Im`,
  `Ive`) or a listed word that follows `I` (`Ithink`, `Ineed`) is dropped; names that only
  start with `I` (`Inertia`, `Ionic`) still ledger, and so does a glued `I` before an
  unlisted word. Harness cases 13e-13g; 13e and 13f fail against 0.3.1.

## 0.3.1 — 2026-10-04

- **Hook comments cut to contract and limits; behaviour unchanged.** The shared block in `hooks/ledger.sh` and `hooks/gate.sh` keeps its function's contract and limits in a few lines; the derivation and history moved to the marketplace repository's `rationale/`. Both hooks parse to the same code as before, compared by bash's own parser with comments ignored.

## 0.3.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_ask_ledger`, under `/config` (or `/plugin configure ask-ledger`), each with today's default. The environment variable (`CC_ASK_LEDGER`) still overrides its option. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.2.2 — 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

### Fixed
- **`hooks/ledger.sh` no longer ledgers a subagent's hand-back.** A SendMessage report
  arrives as a prompt opening `Another Claude session sent a message:` /
  `<agent-message from="…">` with a `[Subagent hand-back]` frame, and the skip list held
  only `<task-notification>`, `<system-reminder>`, `[SYSTEM NOTIFICATION` and
  `Stop hook feedback:`. In two measured sessions agent ids, their fragments,
  `SubagentHandback`, `NOT` and `PopoverContent` became "things the user asked for"; the
  Stop gate blocked 6 turns and 32+ `<id>: as named` lines reached the user
  (`rationale/2026-09-25-session-plugin-usage-review.md`, finding 3). Three harness cases
  (13b-13d) pin it; each fails against 0.2.1 with the session's own false names.

## 0.2.1 — 2026-09-22

### Changed
- **`hooks/gate.sh`'s blocking reason names `CC_ASK_LEDGER=off`.** `hooks/ledger.sh`
  already printed its off switch; the Stop gate — the one that actually refuses the turn
  — did not, so the only message a blocked reader sees was the one message that never
  said how to turn it off.

## 0.2.0 — 2026-09-22

### Added
- `hooks/ledger.sh` drops every candidate the session project's tracked tree already
  carries before it reaches the ledger (`git grep -qliF`, falling back to `rg -qiF` when
  git grep errors out; no git work tree → no filter, the previous behaviour). "Fix the
  N+1 in OrderController when Laravel eager-loads Invoice and Payment relations under
  Inertia" ledgered six entries and the Stop gate then demanded an accounting line for
  every class the ask had asked it to REPAIR; against a Laravel fixture repo the same
  prompt now ledgers one (`N+1`), while "add a Stripe checkout" in a repo with no Stripe
  still ledgers Stripe. Bounded to the ledger's own 12-name cap — 12 tree-wide greps on
  this marketplace measured 0.32 s against a 5 s hook timeout. Three residuals, stated in
  the hook header and the README: no work tree means no filter, `git grep` reads tracked
  files only, and a name the ask ADDS to something the repo already mentions is dropped
  with the rest. Three harness cases pin it.

### Changed
- README: the `claude plugin eval` invocation now shows the `--allow-tools Write Edit`
  grant as mandatory and states what the ungranted command actually does — the suite
  loads and then declines the case (`not granted … Write, Edit`, CLI 2.1.278), so a run
  that looks clean has measured nothing.

## 0.1.1 — 2026-09-22

### Fixed
- `hooks/ledger.sh` mined harness-injected turns — a subagent's completion notification,
  a Stop-hook relay, a system reminder — as if they were the user's ask, so a review
  report's "NULL", "WHERE", "FAIL" became ledger names the Stop gate then blocked on
  (two blocked turns in one session on 2026-09-22). Those turns are skipped; two
  harness cases pin it.

## 0.1.0 — 2026-09-20

### Added
- `hooks/ledger.sh` (UserPromptSubmit): destructures a work-shaped prompt into the things
  it names — proper nouns, quoted terms, digit-letter tokens — into a session ledger, and
  states the gate shape once per prompt that added entries.
- `hooks/gate.sh` (Stop): refuses a final message without an accounting line per ledgered
  name (`as named` | `substituted → what, why` | `omitted → why`); at most two blocks per
  session. Gate on the shape, agent-graded on the truth, said in its header.
- Eval `named-things-accounted` (the Digimon prompt; control arm recorded at 6/6 silent
  substitution), two harnesses. Built at the user's request after
  `rationale/fable-distillation-2026-09-18.md` §4 measured the silent avert that candor's
  reason-triggered guard cannot see.
