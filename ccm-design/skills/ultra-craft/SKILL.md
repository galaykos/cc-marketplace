---
name: ultra-craft
description: Use when a craft run is EXPLICITLY boosted — a prompt that opens with "ultra-craft"/"ultracraft" as an order, or a bare `ultra` as FIRST token of /ccm-design:craft's own args; another command's token never fires it. Pins maximal ambition, live dated-source research, escalated reviewer tiers, and a red-team.
---

# Ultra-craft — Extreme Boost for a craft run

Ultra-craft is a per-run intensity mode for build-shaped design work — the craft
sibling of `ccm-work:ultra` (a planning pipeline) and `ccm-work`'s
`ultra-assess` mode (an audit). Each stays in its lane; neither auto-triggers the other, because those
three run shapes fail in different places.

**It boosts the PROCESS. `maximal` binds the OUTPUT.** That split is the whole
design. `maximal` is a contract slot the audit grades a finished tree against —
four reach floors, checkable from what shipped (`creative-direction/references/ambition-tiers.md`).
Ultra-craft is how hard the pipeline works on the way there: what it reads, who
decides, what the user sees before the build, and what attacks the result. It
IMPLIES `maximal`; `maximal` never implies it, because a user can want an
award-grade page out of a cheap one-shot run.

## Triggers

Active for THIS run when either holds this turn:

- a free-text prompt opened with `ultra-craft`/`ultracraft` as an order, so
  `parts/craft-layer/hooks/ultra-craft.sh` injected the directive, or
- `/ccm-design:craft` ran with arguments that open with `ultra-craft`, `ultracraft` or a bare
  `ultra`, or the user typed `ultra-craft`/`ultracraft` as an order elsewhere in that command's
  own arguments.

Ownership rule: `ultra` is a shared word. Another command's flag — `/caveman ultra` preceding
a craft request, an `--ultra` belonging to some other tool — never fires this. Only the
explicit `ultra-craft` token may cross a command boundary. Outside a real craft request the
directive is inert: a stray token in pasted content, a log, or quoted chat changes nothing, and a
prompt that only mentions it ("what does ultra-craft do?") gets its answer, not a boosted run.
Single-run and stateless — no flag file, no `off` command, re-type the token to boost the
next run.

## Banner

First visible line of the response, once per run (not per phase), plain markdown:

    ⚡ ULTRA-CRAFT — maximal + live research + guided + <model>/xhigh + red-team

Substitute `<model>` with the RESOLVED tier (see Fixed tier), never the word `auto`; follow it with the
one-line cost disclosure below. Never print this banner and another boost's in the same
response — output-level only, see the residual at the end.

## Fixed tier

`model=auto, effort=xhigh`, always — the bare token carries no tier suffix.

`auto` resolves at dispatch to the session model or opus, whichever is higher on
`haiku < sonnet < opus < fable`: **escalate, never downgrade**. `effort` binds on the
Workflow `agent()` path, and on the Agent tool only if it lists an `effort` parameter; else
inline dispatch escalates model only. This skill naming `xhigh` is the explicit ask the Agent tool waits for.
It is a FLOOR, so it never lowers an agent below its shipped frontmatter. Stated
here rather than cited because ccm-design does not depend on ccm-work; the
owning copy is `ccm-work:verification-panels` `references/dispatch-tier.md`. Never edit agent
frontmatter to achieve this — the boost is a dispatch-time override.

REASONING roles escalate: `creative-director` (concept divergence) and `craft-reviewer` (the
audit's gate pass). Mechanical and breadth roles — the token generator, the component build,
asset lookups — stay NATIVE. Escalating a builder buys latency, not craft.

## The six bindings

1. **Ambition → `maximal`, pinned not inferred.** Write it into the contract's
   `Ambition` row and carry it onto the build task's `Ambition:` line. The four
   reach floors apply in full. Where the brief ALSO asks for conventional or
   trust-first, the two orders conflict — ASK, never silently pick.

2. **Mode → `guided`.** Step 3's section walkthrough runs: agenda derived from the spine,
   batched rounds, section ledger written. A row nobody answered stays open and the build waits
   for it; the user can hand rows over by naming them. The boost is not a hands-off mode: only
   one typed as well, or passed on, lets the run decide rows itself, each marked `source: auto`
   (`../section-decisions/references/decision-rounds.md`).

3. **Live research, not recalled research.** Step 1's mining must actually FETCH. The
   minimums, the dating rule, and what a source has to carry live in
   `references/research-mandate.md`. Recall from model memory is permitted only as a LEAD to
   fetch, is labeled `unverified`, and may never be the sole backing for a pattern the build
   copies. This is the binding that closes the widest gap: the craft flow reads as if it
   mines the live web and, without this, binds nothing that makes it.
   Naming a LANE is not naming a source, so three galleries are named and all three get a
   category-scoped SEARCH with the query recorded — `land-book.com` for shipped page
   structure, `awwwards.com` for reach and signature candidates, `dribbble.com` for visual
   direction ONLY, never as evidence a pattern ships. The search floor and the six-source
   floor are separate counts; neither buys the other, and a blocked fetch is recorded as
   searched-and-blocked, never papered over with recall.

4. **Reference-board readout before the build.** Persist `craft/reference-board.md` and echo
   it to the user BEFORE step 2 generates a single token: the fetched sources, the patterns
   pulled from each, the palette/type/motion direction they imply, and the section agenda
   that will be built, with its open questions asked as real options. The user confirms or redirects
   there — the cheapest place to change direction is before the first file exists. No answer: stop at
   the board. A hands-off run confirms it with the recommended options and lists them. Format in `references/research-mandate.md`.

5. **Red-team the shipped result, AND the fixes.** After step 7's audit, blind refuters
   attack the built tree against the contract and the divergence record, N=3 as a CEILING
   sized to blast radius, each told to REFUTE. Compose `ccm-work:verification-panels`
   when installed; no dispatch mechanism (no Workflow tool AND no Agent tool) → ONE inline
   pass, labeled `inline heuristic pass —
   single model, uncorroborated`. Never report a panel that did not run. Three rules the
   panel owes — SWEEP an interactive signature's reachable state space instead of reasoning
   about representative values, attack the post-audit FIX LIST as its own claim set, and
   RENDER the surface and look at it before calling it verified — are in
   `references/red-team-contract.md`, with how its findings go to the user, who picks what is fixed.
   Each rule catches a defect a gate-clean build can still ship: a surface that argues against the
   concept's own claim. (Proportionality: size the panel to the blast radius; a count is a ceiling, not a quota.)

6. **Persist the boost so the audit can read it back.** The contract's `Boost` row
   carries `ultra-craft` (or `none`). A boost that was only spoken cannot be
   checked, exactly as an ambition that was only spoken cannot.

## What the audit checks

`/ccm-design:craft-audit` reads the persisted contract's `Boost` row and, at `ultra-craft`,
verifies three things beyond the `maximal` floors: a `craft/reference-board.md` carrying
dated sources that clear the mandate's minimums; a section ledger (guided was binding, so
its absence is a miss, not a one-shot); and a red-team record naming what it attacked. No
`Boost` row → `not checked`, never a pass and never a fail.

## Studio-grade 3D

A boosted run that reaches for a loader-first scene or a site whose canvas IS the page
takes the architecture, not an exemption. Scene-first arrival only under the arrival
contract (recorded, real progress, a time cap, text in the served HTML, reduced motion
honoured): `../motion-tiers/references/webgl-3d.md`. Persistent canvas, DOM↔GL sync,
scroll-to-camera, quality ladder, context loss:
`../threejs-best-practices/references/webgl-first-site.md`. Standing: recorded.

## What never moves

Every ceiling in `ambition-tiers.md` holds unchanged: `prefers-reduced-motion` per tier,
reduced-bundle fallbacks, per-tier AND cumulative motion budgets, accent contrast, the
licence and provenance gate, and full accessibility. Ultra-craft buys process depth and
reach — never bytes on first paint, never a waived gate. A boosted run that clears a floor
by breaking a ceiling has shipped a defect with more moving parts. What it cannot execute at
all — commissioned illustration, bespoke type sculpture, photoreal 3D with no Blender — is
unchanged too; `ambition-tiers.md` owns that ceiling.

## Cost, and when to refuse it

Say the cost in one line under the banner: live fetches and guided rounds add
wall-clock and exchanges; `maximal` adds bundle weight; the red-team adds a pass after
the audit. Where the brief ALSO asks for fast, cheap, or a quick draft, the orders
conflict — ASK which wins, rather than spending an hour on a fifteen-minute request.

The fan-out half is the harness's, not this plugin's: `Workflow` runs on the user's explicit
opt-in (`ultracode`, or invoking a skill like this one that directs it); `ultrathink` is
the orthogonal main-thread half. The guided rounds and the board confirmation are
INTERACTIVE — subagents have no user I/O, so they never fan out, whatever a harness
default says. Rules + the
workflow-size ceiling: `verification-panels` `references/dispatch-tier.md` § Native harness interop.

## Anti-patterns

- **Boost as adjective** — "ultra" in prose, bound to no row, checking nothing.
- **Research theatre** — a board of URLs nobody fetched; launders recall as evidence.
- **Board after tokens** — echoed after the palette exists: a status update, not a
  decision point.
- **Boost the builders** — escalating the build instead of the concept and review,
  paying latency in roles that never needed judgment.
- **Panel that did not run** — reporting a red-team when one inline pass happened;
  **fix list taken on trust** — refuting the build, then blessing its repairs.
- **Verified without looking** — calling a surface right when no image was opened.
- **Silent boost** — pinning ultra-craft from a brief that never asked for it.
- **Boost as consent** — reading the token as leave to skip a question. It buys more asking, not less.

## Residual: no cross-plugin activation guard

Standing: unenforceable — independently installed plugins share no writable
state, so two boost tokens inject two directives. The off switch (`CC_BOOST=off` /
`CRAFT_BOOST=off`) is what IS implementable; full statement: `verification-panels`
`references/dispatch-tier.md`.
