# Content source — the copy that already exists, ingested before any is written

A rebuild, a redesign, or a front-door refresh usually arrives with the words already
written: a live marketing site, a deck, a PDF, a page the client pasted into the brief.
Ask whether copy exists before generating any. The failure this prevents is specific and
expensive: a run that cannot reach the client's own copy substitutes
whatever facts it does have — endpoints, auth scopes, rate limits — and ships a sales
page that reads as documentation, clearing every gate on the way.

This file owns the artifact that closes it: **`craft/content-source.md`**, persisted at
step 0/1 beside `craft/offer-contract.md` and `craft/divergence-record.md`, in the run's
working area (the taskmaster docs area when the project has one, otherwise the session
scratch) — never in the shipped tree. The audit globs for it by that exact name.

## Asked at the concept fork

- **The question is part of the fork's call** (`concept-deck.md` § The concept fork):
  *"is there copy for this page already?"* Its options say what each one costs:
  - **it exists** — a live site, a doc or a deck the user names or pastes: their own approved words;
    they have to hand it over;
  - **leave visible `{{lorem}}` slots** — nothing is invented; the page is not ready to publish until
    someone fills them;
  - **write it for me** — the page reads finished; every sentence needs the user's check, and it is
    recorded as invented (next section).
- **A brief-named URL or path is not a question at all.** It is a SUPPLIED INPUT: read it,
  do not ask permission to. The ask exists for the case where the brief names no source.

**No answer → stop**, with the question left open: neither placeholder copy nor written copy is a
choice this run may make for the client. In a hands-off run the source is
`none-located` and every prose slot nobody supplied ships as a visible `{{lorem}}`, because such a
run must never invent the client's claims. A brief that itself orders the copy invented is the one
exception, next.

## `invented-by-request` — the user ordered the copy made up

Sometimes nothing exists to look for: a fictional company, a concept page. Record
`source: invented-by-request` with an `Ordered:` line quoting the user's words, from the brief
("write the copy", "make up the testimonials") or the fork's answer. Calling the company, product or
page fictional, made up or a demo is not that order yet: it is the reason to recommend *write it for
me* when you ask. **No quote, no value**: a brief that only names a product nobody can find is
`none-located`. The prose slots the quote covers then ship
written copy in place of `{{lorem}}`. An order for PART of the page ("make up the testimonials")
keeps `partial` or `none-located` on the `source:` line, marks only those rows of the gaps
table `invented-by-request`, and every other slot ships as before. What does not change:

- a source the user owns or named as theirs still owes its row and is reproduced verbatim; a
  style reference ("like that site") owes a row and is never copied;
- prices, figures, capability claims, and customer names and logos keep `content-depth.md`'s rules,
  unless the order names them;
- no quote, endorsement or figure is put in the mouth of a real person or company.

## Locating the copy

In order, stopping at the first that yields the page's words:

1. **What the brief hands you** — a URL, a repo path, a pasted block, an attached file.
2. **The target's own brand assets** — Lane C of `design-research/references/mining-method.md`
   already directs the run at the existing marketing site; this artifact is where what it
   finds is written DOWN.
3. **What the user supplies at the fork** — the answer to the question above.

**Every brief-named source owes a ROW, fetched or failed.** This is the artifact that gives
Lane C its teeth (`design-research/references/mining-method.md` § "Lane C is the ENFORCED
lane"): the lane already directs the run at the target's own marketing site at every tier,
and what was missing when a run walked past a `403` was not the rule but the record. So the
Sources table below carries ONE ROW per URL, repo path or attached file the brief named,
with its `Method` and its date, whether or not it came back. `fetch-failed` with a reason is
a complete row; an absent row is not, and the audit rebuilds the expected list from the
contract's `Raw brief:` — stored verbatim, so every URL the user typed is still there to
compare against. A named source with no row is one finding naming the source. It binds at
EVERY tier, because this artifact is written at every tier; a boosted run's reference board
carries the same source a second time as a brand-assets row, which is an addition on top,
never the thing that carries this elsewhere.

**When a retrieval fails, escalate before concluding the source is unavailable.** The
ladder — `403 || 5xx || empty document` → a real browser when one is available → only then ask the
user for the content — is stated once, in
`../../ultra-craft/references/research-mandate.md` § "When a fetch fails",
and binds at EVERY tier including this step. Do not restate it here and do not invent a
second version of it. Recording an obstacle is not the same as clearing one.

## The rules that bind ingested copy

- **Claims, numbers, prices and names are VERBATIM.** They are the client's assertions
  about their own product, and the build has no standing to restate them. Copy may be
  re-broken across sections and re-ordered. Headings stay as published unless the user agrees to new
  ones: show each old heading beside the proposed one, say what the concept's voice gains and what
  recognition or search ranking it may cost, and let them pick. The claim itself may not be
  rewritten, softened, sharpened, or "improved".
- **Legal blocks reproduce IN FULL** — risk warnings, disclaimers, regulatory notices,
  terms excerpts. Never trimmed, never softened, never hidden behind an accordion, a modal,
  or a "read more". They are also usually the best answer the page will ever get for the
  offer spine's **objection** slot ("what is the catch?"): they state the limits in the
  client's own approved words, which is exactly what the build must not write for itself.
- **No copy for a slot → ask, never an invented substitute.** The fork's answer already settles the
  slots it covers: *leave visible slots* and *write it for me* are not asked again. When the user's own
  copy turns out to lack some slots, list those and ask for each: paste it, leave a visible
  `{{lorem}}`, or order it written (`invented-by-request`). A plausible
  marketing sentence the run wrote is indistinguishable, to every later reader, from a
  sentence the client approved — so it ships as their claim. A placeholder is visible,
  cheap to fill, and honest. Record every one of them in the artifact's gaps table.
- **A `{{lorem}}` slot is not the raw-mustache failure.** `content-depth.md` requires a
  typed CLAIM slot (`{{metric:*}}`, `{{capability:*}}`) to render as a labeled illustrative
  sample, because a plausible sample value is both honest and finished. Prose the CLIENT
  owns is the opposite case: there is no honest sample of someone else's positioning. So
  the two coexist — typed claim slots render as labeled samples, unsupplied prose slots
  stay visibly empty — and a `{{lorem}}` this artifact accounts for is never counted as
  raw mustache shipped.
- **Ingestion is implementation, not authorship.** Placing a client's already-published
  copy into a redesign of their own page is not writing persuasive copy for them. A refusal
  to AUTHOR new claims is correct and unchanged; extending it into "write no persuasive
  content at all" is what turns a sales page into a spec sheet.

## What cannot be captured, and says so

Some copy is on the page but not in the document: FAQ answers collapsed behind JS, prices
assembled from a database, a testimonial in a carousel that renders one slide, text baked
into an image. Mark each one `uncapturable` with its reason rather than paraphrasing what
it probably said. An uncapturable slot is a gap like any other: ask for the words.

## Staleness — a fetch date the audit reads

Every source row carries `Last verified: <fetch date>`, the repo's existing convention for
a file asserting something observed. Prices, tiers and claims move, and copy captured a
season ago can ship as a live commitment the client no longer makes.

The artifact declares `Staleness window: <n> days` — **30 by default** for live-site copy.
A fetch date older than the declared window is a **FINDING at audit**, not a note: it is
reported on the same list as a failed gate, and it is cleared by re-fetching, not by
explaining. Where the copy genuinely cannot be re-fetched, say so in the row and let the
finding stand.

## Posture

Ingested copy is the client's own material, reproduced at their instruction — the same
standing as their logo, their brand palette, or a repo they pointed the run at. Copy from
an origin the user neither owns nor named as theirs is a third-party source: cite it as a
reference, never paste it into the page.

## The artifact

```markdown
# Content source — <product>
Run: 2026-07-26T14:32Z · clickinator · /Users/dev/src/clickinator-craft-test
source: located | partial | none-located | invented-by-request
Ordered: "<the user's words>"   ← only where copy was ordered invented
Staleness window: 30 days

## Sources
| # | Origin (URL / path / "pasted by user") | Method | Last verified: <fetch date> | Owned by user |
| 1 | https://…/product | browser (escalated ← 403) | 2026-07-26 | yes |
| 2 | brand-deck.pdf (attached) | file | 2026-07-26 | yes |

## Captured copy — VERBATIM
### Hero
<the words, exactly as published>
### Pricing — 3 tiers
<tier names, prices, per-tier lines, exactly as published>
### Risk warning  ·  reproduce IN FULL
<the complete block>

## Gaps — shipping as {{lorem}}
| Spine slot | Why | Placeholder |
| proof | no testimonial published | {{lorem:proof_quote}} |
| how it works | FAQ answers collapsed behind JS — uncapturable | {{lorem:steps}} |

## Notes
- <anything re-broken across sections, and where each block landed>
```

`Method` is the same retrieval-method vocabulary the reference board uses — `fetch`,
`browser (escalated ← <status>)`, `browser (observed, …)` for a JS-rendered page nothing refused,
`file`, `pasted`, or `fetch-failed` with its reason — so a
browser-retrieved row is distinguishable from a plain fetch on both artifacts. `fetch-failed`
is not optional here: the every-source-owes-a-row rule above is what gives Lane C its teeth,
and a source that never came back still owes a row saying so. `search-layer` is the one value
that does NOT cross over — it records a search discharged with no page retrieved, which is a
research lane's half-result and never a capture of the client's published words.

## What the audit checks (agent-graded)

**Standing: `agent-graded` except for the stamp.** `divergence.mjs`'s `craft-stamp`
assertion is the only script that reads this artifact, and it checks only that the stamp
agrees with its siblings; every claim-to-block trace below is a reviewing agent's read.
`/ccm-design:craft-audit` globs `**/craft/content-source.md` with the other artifacts and, when
one exists, verifies:

- every claim, price, tier name and product name on the page traces to a captured block —
  a rewritten claim is one finding naming the block it came from (copy under
  `invented-by-request` has no block and owes none);
- every legal block in the artifact appears in the shipped tree IN FULL and is not behind
  an interaction (a disclaimer inside an accordion is a finding);
- every gaps-table row not marked `invented-by-request` shipped as a visible `{{lorem}}` rather
  than as invented copy, and no such row quietly acquired a sentence the run wrote;
- every source row's `Last verified:` date is inside the declared staleness window;
- every URL, repo path and attachment named in the contract's `Raw brief:` (and its
  `Upgraded brief:`) has a row here carrying a `Method` — fetched or failed. A named source
  with no row is one finding naming the source, at every tier: it is the shape a run leaves
  behind when it read the brief's URL, met a refusal, and built around it;
- `source: none-located` with page copy that reads as authored marketing prose is a
  finding — the run wrote what it said it had not located;
- `invented-by-request` on the `source:` line or a gaps row makes the written prose the
  user's order, not a finding. No `Ordered:` quote beside it is one finding.

No artifact persisted → `not checked (no content source persisted)`, never a pass and
never a fail. A build that never ran the ingestion step is not a build that failed it.

## Anti-patterns

- **Substituted register** — the client's marketing copy unreachable, so the page is built
  from whatever facts were to hand (endpoints, schemas, rate limits). Dense, specific, and
  selling nothing.
- **Obstacle recorded as outcome** — a 403 written into a findings list and the run
  carrying on without the content, with a browser one command away.
- **Improved claim** — a verbatim line "tightened" into something the client never said.
- **Trimmed disclaimer** — a risk warning shortened, softened, or folded behind a toggle
  because it was long.
- **Invented filler** — a plausible sentence nobody ordered, written into an unsupplied slot instead of a
  visible `{{lorem}}`, indistinguishable ever after from approved copy.
- **Never asked** — the cheapest question in the flow ("what content do you have?") skipped
  for a whole run, and raised by the user at the end.
- **"Demo" read as an order** — a brief that says demo or fictional, and a page full of written copy
  the user never asked for.
- **Handed a URL, left no row** — the brief named a live site or a source repo and the
  Sources table has nothing about it. Read-and-not-recorded and never-read are the same
  artifact, which is why the missing row is the finding rather than the missing reading.
