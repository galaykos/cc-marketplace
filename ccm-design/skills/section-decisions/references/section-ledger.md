# The section ledger — where picks live, and what enforces them

A pick the build does not read is a wasted exchange. The ledger is the artifact
that carries decisions from the user to `/ccm-design:build` and then to the audit, and
it is the reason a guided run produces a different page from a one-shot run.

It is the section-level sibling of ccm-work's `## Visual contract`: same job,
same teeth, different granularity. Where a visual contract binds a spec's staged
picks, this binds a page's per-section treatment.

## Where it lives

The ledger is WORKING material, not a shipped file. It lives at a FIXED path so a later
session's audit can find it without being told: `craft/section-ledger.md` under the run's
working area — the taskmaster docs area, `.cc-artifacts/taskmaster/craft/`, when the project has
one (an older project: `taskmaster-docs/craft/`), otherwise the session's scratch area — alongside
`craft/offer-contract.md` and `craft/divergence-record.md`. Never inside a plugin or a shipped
`src/` tree. The audit globs for `**/craft/section-ledger.md`.

Never write it into the built application. A landing page that ships a table of
the decisions behind it is the kit-page-as-route mistake in another form.

## Schema

One row per agenda item, in spine order:

| Field | Holds |
| --- | --- |
| `slot` | the offer-contract spine slot (`plain-what`, `audience`, `problem`, `how-it-works`, `price`, `proof`, `objection`, `cta`), or `order-and-rhythm` / `signature` / `concept` |
| `section` | the section this became, by id/anchor — the handle the audit greps for |
| `choice` | the picked option, one line: what the section IS |
| `locks` | what the pick commits: a component, an instrument, a data need, a copy slot |
| `why` | the one-line tradeoff that decided it |
| `source` | `user` (picked), `delegated: "<the user's words>"` (a row they handed over), or `auto` (only in a hands-off run) |
| `staged` | optional: where the option was drawn — a `/ccm-design:design` board and artboard number, or a mockup path — so a later session can reopen the pick |

A `long-scroll` run adds one `order-and-rhythm` row covering sequence, section-shape
variety, CTA cadence, and where the heavy instruments sit.

When the Signature round runs (or is skipped as unambiguous), add one `signature` row naming
the section that owns the concept's ONE signature interaction, with the move and its owning
craft skill in `locks`. Skipped-as-unambiguous still gets a row — `why: settled by the concept
pick`, with `source: user`, or `source: auto` in a hands-off run, where nobody picked the concept.
The craft flow's motion step reads it to resolve the build task's `Signature:` line, and the audit's signature gate greps that section for the named
mechanism. No row (a `one-shot` run) means the motion plan asks the user which section owns it.

A hands-off run of `/ccm-design:sections` on its own has no contract row to say so, so it writes
`Hands-off: typed` on the line under the ledger's `Run:` stamp. The line records who made the `auto`
rows; it never switches a later command on.

Rows are append-only within a run. A revision replaces `choice`/`why` in place and
keeps the row — the audit checks the FINAL state, not the history.

## How it reaches the build

`design-research`'s build task is the only channel into `/ccm-design:build`, so the
ledger travels in it: each section's `choice` and `locks` become that section's
line in the build task, alongside the patterns mining supplied. The build task
already names which spine slots each section carries
(`design-research/references/brief-templates.md`); the ledger makes those lines
DECIDED rather than inferred.

A ledger written and left in the working directory, with a build task that does
not carry it, is the same failure mode as a concept generated and never threaded
into the briefs — the artifact exists, the build defaults anyway.

## What the audit checks (agent-graded)

**Standing: `agent-graded`.** No script reads the ledger — `divergence.mjs` has no ledger
assertion — so conformance is a reviewing agent comparing rows to markup, and a run that
never dispatches the audit is never checked at all. When a ledger exists for the run,
`/ccm-design:craft-audit` reads it and verifies CONFORMANCE — the built page against what was
chosen:

- every ledger row has a corresponding section in the build (grep the `section`
  id/anchor); a row with no section is a dropped decision;
- no marketing section exists that no row accounts for; an unledgered section is
  scope the user never approved;
- each row's `locks` is present — the named instrument, component, or copy slot
  actually ships;
- `source: delegated` rows are REPORTED, not flagged: the user should see which parts of
  the page they handed over. So are `source: auto` rows when the contract's `Mode` row says
  `hands-off`, or the ledger carries `Hands-off: typed`; on any other run an `auto` row is a
  decision nobody asked about, one finding per row.

A mismatch is one finding per row, naming the slot. Absent ledger → this gate does
not run at all; a one-shot build is not a finding, it simply was not guided.

The conformance check is presence and correspondence, never a judgement about
whether the chosen treatment was good — that decision was the user's.

## Anti-patterns

- **Ledger in the shipped tree** — committing decision material into `src/` or a
  plugin directory; it is working material.
- **Ledger not threaded** — picks recorded but the build task written from the
  concept alone.
- **Retro-fitting** — writing ledger rows after the build to describe what was
  made; the ledger records DECISIONS, and a retro-fitted one makes the
  conformance gate tautological.
- **Source hidden** — omitting `source` so the user cannot tell which sections
  they actually chose.
- **Rows without `locks`** — a pick that commits nothing checkable, which the
  build can satisfy with anything.
