---
name: verification-panels
description: Use when deciding whether agent findings can be trusted, verifying subagent output, planning a review fan-out, judging competing solutions, or when discovery may stop too early — refuter voting, judge panels, loop-until-dry, completeness-critic.
---

# Verification Panels

Single-agent review accepts plausible-but-wrong, because plausible is what
generated output is optimized to be. A panel of independent agents buys
accuracy with tokens — spend those tokens only where wrongness is expensive.

## The cost gate

This section comes first deliberately: the default verification for any
output is still ONE reviewer. A panel is an escalation, and it must be
paid for, by the user: outside a command or run that already includes one,
offer it with the number of agents and what one reviewer would miss, and
convene it on their yes. Offer one only when the output clears at least one bar:

- **High blast radius.** The output drives an irreversible action, a
  security finding someone will act on, an architecture pick that locks
  in months of work, a production data change.
- **Prone to plausible-but-wrong.** The output class is one where a
  confident wrong answer reads identically to a right one: subtle bug
  reports, root-cause claims, "this code is unused" assertions,
  performance attributions.

Everything else — typo fixes, formatting, mechanical renames, output you
will immediately verify by running it — gets one reviewer or none. A
five-agent panel voting on a typo fix is theater: it costs real tokens,
delays the change, and teaches everyone to ignore panel verdicts. (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## Panel width — this skill owns N

Sized to blast radius, never filled to a quota. This is the sizing authority for every
consumer; one that re-derives its own N does not inherit corrections to this.

| Blast radius | Panel |
|---|---|
| **Small** — ≤2 files, isolated, low risk | 2 refuters |
| **Medium** — the default shape | 3 |
| **Large** — irreversible, security/auth/data, or cross-module | 3, and round up one row when two risk factors stack |
| **Lens-fixed** — `ccm-work:code-redteam` alone | 3 at any radius, 1 (the test-teeth lens) on a range run with no boost: its N is a lens taxonomy, not a radius call. The one blessed exception; a new one belongs in this table or it is an invention |

No dispatch mechanism (no `Workflow` tool AND no Agent tool) → 1 inline pass, labelled per
§ A panel verdict is a claim about process. That label and the boost dispatch tier
(`references/dispatch-tier.md`) are owned here; consumers cite, never restate.

A consumer may map its OWN triggers onto these rows — `spec-redteam`'s four gate bullets,
`ultra`'s recon/coverage columns — because which conditions signal "large" is domain
knowledge they hold. It may not invent a different N for the same radius.

## Refuter voting

For a single finding whose truth matters: spawn N independent skeptics,
each prompted to REFUTE it, never to confirm it. The prompt shape is
adversarial by construction — "here is a claim and its evidence; try to
disprove it; when uncertain, default to refuted." Majority-refute marks the
finding refuted. It is still shown, with the votes and the line that
disproves it: dropping it is the user's call.

Two design rules carry the whole mechanism:

- **Diverse lenses, not clones.** Give each refuter a different attack
  angle — one checks correctness of the reasoning, one checks security
  implications, one tries to actually reproduce the claim. N identical
  refuters share the same blind spots and fail in unison; diversity
  catches the failure modes N copies of one skeptic cannot.
- **Independence is the point.** Each refuter gets the finding and the
  raw evidence — never another panelist's verdict. The moment refuter
  two sees refuter one's "confirmed", you have one opinion echoed N
  times, and the vote measures anchoring, not truth.
- **Votes buy less independence than N suggests.** Blind refuters still share a model's
  errors. In one preprint (NLI tasks), nine judges from seven families carried about two
  votes' worth of information, and the hindsight-best single judge matched or beat the
  panel (https://arxiv.org/abs/2605.29800). Errors correlate across providers
  (https://arxiv.org/abs/2506.07962), and majority voting accounts for most of what
  multi-agent debate gains (https://arxiv.org/abs/2508.17536). So buy independence by
  varying the EVIDENCE each refuter gets: a different file set, a tool run, an executed
  check. Adding voters does not buy it. Widening past the table's N names what votes 4+
  see that votes 1–3 do not. Standing: agent-graded.

## A panel verdict is a claim about process

"Panel", "refuter vote", and "verified" may be reported ONLY when N separate
agents actually ran — dispatches countable in the transcript (Workflow
`agent()` calls or Agent-tool spawns). No dispatch mechanism available, or
the budget refused? Then run one inline pass and report it as exactly that:
**"inline heuristic pass — single model, uncorroborated"** — never as a
panel, a vote, or a verified finding. A reader must be able to tell from the
report alone whether independence existed. Naming the degraded mode is not
optional politeness; an unlabeled fallback converts the panel's entire value
into theater.

## Judge panels

Refuters test a claim that already exists. When the solution space is
wide open — "design this API", "pick the migration strategy", "name this
abstraction" — there is no single claim to attack. Use a judge panel:

1. Spawn N attempts from deliberately different angles: MVP-first,
   risk-first, user-first. The angle assignment forces the attempts
   apart; N unconstrained attempts converge on the same median answer.
2. Spawn parallel judges that score every attempt against the stated
   criteria. Judges see all attempts; attempts never see each other.
3. Show the user the top two to four attempts: what each gains and costs, its
   score, and the runner-up ideas worth grafting in, with the one the judges
   scored highest marked (Recommended) and why. The scores inform the pick;
   the user makes it. No answer: nothing is built on any of them.
4. Synthesize from the attempt they picked, with the grafts they took.

This beats one-attempt-then-iterate exactly when the SHAPE of the answer
is genuinely open. Iteration refines a shape; it rarely escapes one.

## Loop until dry

Discovery tasks — find the bugs, find the violations, find the edge
cases — have unknown size. A fixed quota ("find 10 issues") stops at 10
whether the codebase holds 6 or 60; the tail is where the worst findings
live. Loop instead:

1. Spawn a round of finders. Collect findings.
2. Dedup the round against everything SEEN so far — every finding from
   every prior round, including the ones a judge or refuter rejected.
3. If two consecutive rounds produce nothing new, the well is dry; stop.
   Stop at **3 rounds** regardless — a capped-at-3-rounds ceiling, whichever comes
   first. Two-dry is the quality exit; the cap is the bound that keeps a diff which
   keeps surfacing findings from looping forever. Consumers that already state a cap
   (`ccm-work:ultra`, ccm-work's ultra-assess boost) match this; consumers that
   re-derive their own loop do not inherit it.

The dedup rule is load-bearing. Dedup against confirmed findings only,
and every judge-rejected finding is "new" again next round: finders keep
resurfacing it, no round ever comes up empty, and the loop never
converges. SEEN means seen, not accepted.

## Completeness critic

Refuters and judges evaluate what was produced; nobody above asks what
was never produced. Close with one final agent whose only question is
"what is missing?" — an angle nobody searched, a claim asserted but
never verified, a file everyone reasoned about but nobody read, an
input class no attempt handled.

Its output is a work-list, not a verdict. Each gap it names becomes the
next round's tasking: a new finder angle, a new refuter target, a file
to actually read. A critic that finds no gap lists what it checked: the
angles, the files, the input classes. With that list an empty result is a
valid end. A bare "looks complete" is not a check, and it means the
question was framed to invite approval.

## Anti-patterns

Each breaks a rule above: panel theater (a panel on a typo fix); confirmation-prompted
"refuters"; identical refuters; panelists sharing verdicts; dedup against confirmed only (dedup
against SEEN); a critic that names neither a gap nor what it checked; an imagined panel — no separate agents
ran, so label it "inline heuristic pass — single model, uncorroborated".
