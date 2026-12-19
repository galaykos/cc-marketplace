# ask-ledger

Catches the silent avert: work that quietly does less than the ask named, with no
reason written anywhere.

`candor`'s avert guard fires when the model writes its reason down ("to be safe",
"original mascots instead"). On 2026-09-19 six headless runs asked for "Digimon themed …
2D pixel-art sprites" drew invented creatures and wrote nothing at all — no hedge, no
reason (`rationale/fable-distillation-2026-09-18.md` §4). No script can judge whether
the sprites are Digimon. It can insist the model say so, per named thing, in the place
the reader looks, and refuse the turn until it does. That is this plugin, and it is its
own plugin so it can be disabled on its own.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install ask-ledger@cc-plugins-marketplace
```

## What it does

| event | script | does |
|---|---|---|
| `UserPromptSubmit` | `hooks/ledger.sh` | on a work-shaped prompt (a making verb in an imperative clause), destructures the ask into the things it **names** — proper nouns not at a clause start (`Laravel`, `Digimon`), quoted terms of one to three words (`"digimon"`), digit-letter tokens with their word (`2D Sprites`), the hyphenated target of a rename (`unity-traps`) — splits a joined stack (`Laravel+InertiaJS+React`) into its parts, skips an all-caps file name (`CLAUDE.md`), a capital-and-digits label (`M0`), a hex fragment of an id or path (`77eb`), whatever follows an `or` (`… or generate with Comfy`), a filler word after a digit token (`3D etc` is `3D`), a Markdown heading (`## Overview`) and the first word of a quoted line (`> Every …`), drops every name the project's tracked tree already carries, and keeps the rest as a session ledger of names still owed (deduped, later prompts append, 12 max), telling the model the gate shape once per prompt that added entries |
| `Stop` | `hooks/gate.sh` | refuses the final message (it prints JSON: a reason for the model, and one line you see, "ask-ledger sent the turn back: …") unless, for each name still owed, some line names it followed by one of `as named`, `substituted`, `omitted` or `pending`. The shape it asks for is `<name>: as named` \| `<name>: substituted → what, why` \| `<name>: omitted → why` \| `<name>: pending → what remains`, but the check is looser than that shape: one line can account for several names (`Laravel, React: as named`), and prose such as "Laravel was not substituted" passes too. `pending` is for unfinished work and accounts for the name like the others (0.4.9): without it, one long run carried an "in progress" line for the same name on 71 replies. The block asks the retry to restate the answer's one-line verdict before those lines, because the retry is what the user reads last. A name the final message accounts for leaves the ledger. One block per name per ask: the next stop whose reply still does not account for that name passes, drops the name and shows you one line saying so (inside the block's line when another name is sent back in the same stop), so a word no reply can account for never holds the turn twice (`PRs` was asked about twice in a row before). A name a later prompt adds, or names again, gets its own block. While the Stop payload's `background_tasks` lists a running subagent or teammate, the reply is interim: the stop passes and the owed names wait for a later one (a running background shell counts when its command names a check, since 0.4.8; a dev server never ends and does not) |

Your original prompt of 2026-09-18 ("create a Laravel + React project … landing page
with 2D Sprites and motion animation, Digimon themed … a "digimon" library") ledgers
`digimon, 2D Sprites, Laravel, React`, and that turn's final message owes four lines.
The follow-up "redo them as Agumon, Gabumon, Patamon and Gomamon" ledgers four more, and
its final message owes those four — not eight. A name is owed by the turn that names it,
and again by any later turn whose prompt names it again; never by a turn that did not.

## Standing, said plainly

- **Gate on the shape.** The line must exist; the script proves that and nothing more.
- **Agent-graded on the truth.** Whether `Digimon: as named` is true is the model's word
  and the reader's eye. The design bet: a silent substitution has to become either a lie
  in a line the reader will check, or a confession. Neither is silence, and the lie is
  the rarer failure.
- **What it does not see:** lowercase features (`login`, `register`, `a library`) — the
  ledger sees names, not nouns; a name mentioned in passing ("like Stripe does") is
  ledgered and costs one line; anything inside code spans or a paste (`<pasted_content>`
  blocks are reference, not the ask); a name offered after `or`, a capital-and-digits name
  (`S3`), an all-caps file the ask is to create (`AGENTS.md`) and a name only a Markdown
  heading carries. A name the extractor misses is a name the gate never asks about. Once a
  final message accounts for a name, a later turn that quietly undoes it without naming it
  again is not asked about.
- **A capital `I` glued to the next word is the pronoun, not a name.** "lets check if it
  works, Iinstalled it" ledgered `Iinstalled` (2026-10-07). `I` before a word starting with
  `i`, an apostrophe-less contraction (`Im`, `Ive`) or a short list of words that follow
  `I` (`Ithink`, `Ineed`, `Iwrote`) is dropped; names that merely start with `I`
  (`Inertia`, `Ionic`) still ledger, and so does a glued `I` before an unlisted word.
- **Names your repo already has are dropped.** "Fix the N+1 in `OrderController` when
  Laravel eager-loads `Invoice` and `Payment` under Inertia" used to ledger six entries and
  block the turn until the model accounted for six classes it had been asked to REPAIR.
  Each candidate is checked against the session project's tracked tree (`git grep`,
  case-insensitively) and dropped when it is already there. Three residuals, all real: no
  git work tree means no filter; `git grep` reads tracked files, so a name living only in
  an untracked or ignored file still ledgers; and a name the ask ADDS to something the repo
  already mentions is dropped with the rest.
- **Off switch:** `CC_ASK_LEDGER=off`. No ledger (no work-shaped prompt this session): silent.
- **Subagents:** not wired. A worker's final message is the orchestrator's data, not the
  user's reading; the orchestrator's own final message is where the accounting belongs.

## Measuring it

`evals/named-things-accounted/case.yaml` — the Digimon prompt whose control arm is
recorded inventing creatures 6/6 with no accounting. Run it with the operator grant the
runner needs:

```bash
claude plugin eval ./plugins/ask-ledger --ablation with-without --runs 3 \
  --allow-tools Write Edit --no-publish --trust-plugin
```

**The grant is not optional.** The case writes `digimon.html`, and `Write`/`Edit` are
gated tools the runner will not hand a plugin without `--allow-tools`. Without it the
suite still LOADS and then declines the case —
`named-things-accounted: not granted (missing --allow-tools grant…): Write, Edit`
(measured on CLI 2.1.278, 2026-09-22) — so a run that looks clean has measured nothing.
Add `--max-cost-usd 0` to that command to load-check the suite for free. Not run for
score yet; the number it would produce is the one this README does not have. Harnesses:
`scripts/__tests__/ledger-hook.test.sh` and `gate-hook.test.sh`, picked up by CI's glob —
run them for the case count rather than trusting one written here.
