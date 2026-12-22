---
name: authoring-skills
description: Use when writing or editing a SKILL.md — trigger-rich descriptions, byte and line-length budgets, one-capability scoping, validator frontmatter rules.
---

## Anatomy

One skill is one directory holding one file:

    plugins/<plugin>/skills/<skill-name>/SKILL.md

YAML frontmatter between dash-fence lines, then the body — the instructions
loaded when the skill fires:

    ---
    name: <skill-name>
    description: Use when <trigger> — <what it delivers>.
    ---
    <body>

`scripts/validate.sh` enforces: line 1 is exactly `---` with a closing `---`;
`name:` present and equal to the directory name; `description:` present; and the
body within the budget below. Measure it before committing:

    awk '/^---$/{c++; next} c>=2' SKILL.md | wc -c   # bytes; validate.sh also checks line length

## The description is the trigger

The body is only ever read AFTER the skill fires; whether it fires at all is
decided by the description alone. Treat the description as a routing rule,
not a summary.

- Start with "Use when …" and name the concrete situations: the file types,
  the actions, the phrases a user would actually type.
- Then say what the skill delivers, so the dispatcher can weigh it against
  neighbors: one sentence, "Use when X — does Y.", or several short ones, the
  first opening "Use when …". The effect of the several-sentence form on
  triggering is unmeasured.
- Include trigger vocabulary verbatim. If users say "review my diff", the
  words "review" and "diff" belong in the description, not synonyms.
- Trigger conditions ONLY, never a workflow recap — a description that
  summarizes steps makes the model follow the summary and skip the body.
  It answers "should I load this now?", not "what does this do?".
- A skill that never fires is dead weight: it costs registry space and
  reader attention while delivering nothing. Write the description for the
  dispatcher, then test it: given the target request, would THIS line win
  against every other installed skill?
- Baseline a NEW behavioral skill: run the scenario WITHOUT it and record the
  failure — none means the skill restates what the model already does. Loop in
  `references/behavioral-testing.md` (RUNNER: `claude plugin eval` or the official
  `skill-creator` plugin, not ours). <!-- host-ok --> Check
  `rationale/measured-zero-shapes.md` first — four shapes measured at zero. Standing: **recorded** — no script runs the baseline.

## Activation fields — measured, not assumed

`paths:` fires on an EDIT to a matching file — not a read, not mere existence —
and on a PLUGIN skill it does NOT drop the description from the listing, so it
buys reach, never budget. `disable-model-invocation: true` does drop it, at the
cost of the skill's only automatic channel: right for a command's implementation,
wrong for a prompt-shaped trigger. Measured on 2.1.237, with the meter's own
error: `references/activation-fields.md`. The current docs also name a read as
activating a `paths:` skill, so re-measure before relying on the "not a read" half.

## One capability per skill

Scope a skill to a single capability with a single trigger.

- The test: state what the skill does in one sentence without "and". If you
  cannot, it is two skills.
- Split when the body needs headings for unrelated behaviors: a reader who came
  for section A and never needs section B is two skills fighting one trigger.

## The body budget — bytes and line length, no line cap, no floor

A body fails the build over **16,000 bytes, or 300 characters on one line**
(`pc_skill_budget`, **gate**). Bytes are what a load costs, and a body must
survive compaction whole: Claude Code re-attaches the first 5,000 tokens of a
skill, and 16,000 B is about 4,000–4,600. Lines are not counted: a line cap makes
authors jam rules onto existing lines and cut reasons to stay under it. Wrap prose at
~90 characters; the 300-char check catches a jammed line. There is **no floor** —
60 lines that say their piece is finished, not thin. Over a measure means two
skills, or a `references/` file: a body keeps every rule that must hold for the
whole task (Claude Code does not re-read the skill), and points to a path for
detail read once. History: `rationale/derivations/scripts-lib.md` § pc_skill_budget.
Compressing to fit is where `unless`, `not` and a flag in backticks fall out: an edit
that rewrites prose shorter draws a `Prose fidelity` warning from
`scripts/authoring-guard.sh` naming each one lost. The script never blocks; putting each
back unless the cut was the point is **agent-graded** (§ pc_prose_fidelity, same file).

## Body structure

Order the body the way a reader under time pressure consumes it:

1. Rules first — the imperatives the skill exists to enforce.
2. Examples second — one concrete good/bad pair beats three qualifications.
3. Anti-patterns last — failure modes with names, so reviews can cite them.

Style:

- Imperative voice, no filler: "Start with", "Split when" — never "it is
  recommended that"; no intro restating the title, no closing summary.
- Headings carry the skeleton; a reader skimming only headings should still
  reconstruct the skill's argument.
- Show commands and paths as literal, copyable text, not prose descriptions
  of them.

Write for the current models, which follow a plain sentence and act on what it says:

- State a rule once, in sentence case, with its reason beside it. Capitals, "no exceptions" and
  repeats make a model apply the rule where it does not belong.
- Name the check to run and when: what the change touched, once, and the full suite once at the
  end. "Verify again" or "loop until clean" without a number buys repeated work.
- Give any review or fix loop a maximum number of rounds, and say what happens to what is left.
- Another agent's finding gets checked against the code before anyone acts on it.
- Give the goal, the limits and the way to check, and number steps only where order matters.
- On a visual task, ask for a polished result. Without that the work stays simple.
- Pin no `effort:` you have not measured. Sources and numbers:
  `rationale/opus-5-6-alignment-2026-12-22.md`.

## Handoff offers, not homework

When a skill or command finishes and a logical next step exists as another
command (run the cards, apply the fixes, review the diff):

- OFFER it as a selectable choice (AskUserQuestion): "Run X now
  (Recommended)" / "Skip — I'll run it later". The user picks; nobody types.
- Print the bare command as text ONLY in headless runs where selection UI
  is unavailable — and print it exactly, copy-paste ready.
- Never auto-run the next step silently; the offer IS the consent gate, and one
  offer per moment — a completion that spawns three questions is a quiz.

## The four laws

Applying sites cite `.claude/skills/authoring-skills/SKILL.md`, "The four
laws", by path — a path citation works without this skill firing. This is a
project skill of the marketplace repository, not a shipped plugin: an installer
of any one plugin reads the citation as a repo path, and the derivation it points
at is tracked in git.
Derivation: `references/doctrine.md`. Standing: **recorded** — nothing checks
that an applying site cites it; law 4's ratchet is the only partial gate.

- **Proportionality.** Size the ceremony to the blast radius. Counts are
  ceilings, not quotas — pick the smallest N covering the risk; never fill a
  number because it was written down. Local thresholds stay local.
- **Honest limitation.** A gate names what it converts from silent to blocking,
  and what stays prose. State the residual; a hidden one gets trusted.
- **The theater test.** Name what the ceremony catches that nothing else
  catches. No answer means theater — a check that cannot fail included.
- **Admission.** An artifact earns existence by carrying a rule nothing else
  carries. Prefer the smallest artifact that works; delete, don't deprecate.

## Say what has teeth

The taxonomy for the honest-limitation law above. Some rules are checked by a
script, some judged by an agent, most only written down — and a reader cannot
tell which from the sentence. Name a rule's standing where it is stated:

| Standing | Means |
| --- | --- |
| **gate** | a script fails the build — name the script and check |
| **agent-graded** | a reviewer judges it; real variance, still a real check |
| **recorded** | written to an artifact; nothing reads it back |
| **unenforceable** | cannot be checked as stated — say why |

Naming a blind spot is not weakness; calling an agent-graded check a gate is
the over-claim. A rule that keeps being broken is in the wrong tier — it needs
a hook, script, or tool, not another paragraph. Real cases: a "never write
component APIs from memory" line broken three times in one session by the model
that had it loaded; a design axis chosen every run and checked by no assertion.

Model-tier scoping applies the same honesty to WHO needs a rule: procedure that
compensates weaker models over-constrains stronger ones. Mark **All models** vs
**Compensation (worker-tier)**, give every procedure skill a skip-clause —
`references/model-tier-scoping.md`; agent MODEL minimums are role-floors.

## Common failures

- Vague descriptions. "Helps with testing" gives the dispatcher nothing to match
  on. Name the trigger: "Use when writing pytest fixtures — …".
- Overlapping skills. Two descriptions that both plausibly match one request
  fire unpredictably — merge, or sharpen until requests partition cleanly.
- Restating general knowledge. The model knows what a unit test is; spend lines
  only on what is local — conventions, thresholds, paths, commands.
- Body before description. Author the trigger first — no sharp "Use when …"
  means the capability is not yet a skill.
