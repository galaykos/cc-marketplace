---
description: Grill a task to zero ambiguity, decide visuals with mockups, then emit a spec and single-prompt task cards
argument-hint: [ultra|goal|goal-lean] [task-description-or-brief]
---

<!-- Canonical pipeline — commands/taskmaster.md is a thin alias that delegates here (validate.sh enforces its shape) -->

Run the full taskmaster pipeline on $ARGUMENTS (if empty, ask for a one-paragraph task
description first). Do not write implementation code at any step. If the ask is
still an idea without a concrete capability list, run `/ccm-work:brainstorm` first —
its approved design doc becomes this pipeline's input and
pre-seeds the ledger.

<!-- boost-preamble:start — byte-identical across the four full taskmaster commands (taskmaster.md is a thin alias, gated separately); scripts/validate.sh enforces parity and hook-token agreement -->
**Run-status line (always):** print ONE status line as the first visible output of
every run — a boosted run prints the ⚡ banner (owned by the taskmaster `ultra`
skill; the banner IS its status line); a standard run prints
`▷ taskmaster standard run — session <model> · subagents inherit it unless their agent pins a tier · effort: <effort> · boost: off` — substitute `<model>` with the session model and `<effort>` with `$CLAUDE_EFFORT` (resolve via `echo ${CLAUDE_EFFORT:-inherit}`); when the harness does not expose it, that prints the literal `inherit`.

**Boost flags:** Extreme Boost fires only when the arguments open with its token:
`ultra` or `ultra-task`/`ultratask` (boost), `goal` or `ultra-goal`/`ultragoal`
(boost + hands-off). Later in the text, quoted, in pasted content or owned by an
earlier chained command (`caveman ultra`), the word is text, not a flag. A
hands-off token counts only when the user typed it in this request, or a
hands-off run they started passes it on (the `ultra` skill, § Triggers).
No tier suffixes: the tier is fixed at model=auto, effort=xhigh (`auto` =
session model or opus, whichever is higher — escalate, never downgrade). On a
match, strip the matched token and apply the taskmaster `ultra` skill
(`skills/ultra/SKILL.md`) — `ULTRA-TASK ACTIVE`, or `ULTRA-GOAL ACTIVE` in Goal
mode for `goal`/`ultra-goal` — ⚡ banner first, `Ultra:`/`Goal:` markers per
that skill. A bare `goal-lean` first token is hands-off WITHOUT the boost: strip
it and apply the `ultra` skill's Goal-lean section (`ULTRA-GOAL ACTIVE (boost=off)`:
every Goal auto-take rule, standard tier, no red-team mandate, `▷` status line not
the ⚡ banner, marker `Goal: true (boost=off)`). It has no free-text form.
<!-- boost-preamble:end -->

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options, each
with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list the open
questions and stop. Only a hands-off mode typed in this request decides without them.

**Goal in this command:** auto-take every pipeline recommendation (derive one
first when none is labeled Recommended); the handoff auto-selects "Run now" and
runs through execution to a green suite; branch-finish/merge/PR stay manual.

1. Write the arc phase sentinel by running
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/phase-sentinel.sh" write shape --owner ccm-work:task --session "${CLAUDE_SESSION_ID}"`
   — never by hand-writing the JSON: the script is the one writer that checks the phase
   name against the vocabulary the reader uses, and a misspelled phase reads to every
   hook as no sentinel at all, silently. This is what makes the prompt channel take
   turns: once the phase moves on, reminder hooks that own an earlier phase stand down
   (a `build` sentinel silences this plugin's own `shape` reminder), instead of every
   installed one talking over one prompt. **Clear it when
   this command finishes** — `bash "${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/phase-sentinel.sh" clear --session "${CLAUDE_SESSION_ID}"`, which removes this session's sentinel only —
   on the hand-off to `/ccm-work:run` (which writes its
   own `build` sentinel), and equally on an abandoned or interrupted run. A stale
   sentinel is bounded by a TTL rather than trusted, but the clear is still yours.

   Then, if the ccm-code plugin is installed (the installed-versions skill or
   /ccm-code:report is available), run its inventory and hand the
   required-vs-installed table to step 2 (to context-scout, when it is dispatched) as hard
   constraints. If it is not installed, skip that — step 2 reads the manifests itself.
2. Invoke the grill skill from this plugin. Learn what the repo answers first (grill's Step 0:
   read it yourself, or dispatch the context-scout agent on the task description when it is
   large or unfamiliar, with the brain map's absolute path and any `brain map is behind HEAD`
   line), and fold those facts into the ambiguity ledger BEFORE asking the
   user anything. Then, after that fold and before the question rounds, derive the
   upgraded task statement from the raw prompt plus those facts per grill's
   prompt-upgrade reference.
3. Run batched question rounds per the grill skill until every ledger row is CLEAR,
   or ASSUMED because the user handed that row over. For whole-experience tasks, slice first
   per the grill skill's big-task rule. Switch to the visual-decisions skill when a
   choice is between options that look or flow differently (layout, flow,
   architecture shape, data shape) — the skill asks fidelity consent (full mockups
   / ASCII only / none) on first use per session, with Step 0's visual
   surface as the prior. Colour on the user's own content is explored on
   the Palette switcher of a layout or creative pass; the picked palette seeds
   `/ccm-design:theme`, which still decides and writes the theme and stays the command
   for a colour decision with no mockup. Every visual option renders on the local
   preview server at `${PREVIEW_PORT:-8123}` — never publish one as a remote
   artifact, which bypasses the consent gate, the ledger, and the viewport and
   push-reload controls those previews carry.
4. For multi-screen or whole-experience tasks (three-plus screens, or a flow whose
   sequence is itself a requirement), invoke the experience-walkthrough skill once
   visual decisions land: assemble the accepted picks into one clickable demo on
   the live preview URL, walk the user through it with a task script, and fold
   every discovered gap back into the ledger before freezing anything.
5. Write the spec per the grill skill's Stopping section — grill OWNS the
   spec-write sequence (approach decision → spec → lint); this step summarizes it,
   never run a stage twice. Settle the approach first when structurally different
   implementations exist (slate or panel per grill Stopping §1, the user picks; skip for
   mechanical tasks). Then write `.cc-artifacts/taskmaster/specs/YYYY-MM-DD-<slug>.md`: a header with
   the raw + upgraded statement pair (under the `**Raw prompt:**` /
   `**Upgraded statement:**` labels), goal, decisions with sources, accepted
   assumptions (the rows the user handed over), the approach with rejected alternatives and kill-trigger,
   non-goals, success criteria, the brief's `Verify: range`, `Milestone: <id>` and `Tracks: true` lines
   verbatim when the task came from an overseer brief (task-cards copies them into the index from there,
   so a cards session without the brief keeps them), and the converged ledger embedded as
   `## Ambiguity ledger (final)`; run
   `"${CLAUDE_PLUGIN_ROOT}/parts/taskmaster/scripts/spec-ledger-lint.sh" --spec <file>`
   until exit 0 (task-cards re-runs it later as the final gate; a `WARN no-invariants` here is
   expected, step 6 writes that section) — plus the
   walkthrough file path and cross-screen contracts when step 4 ran.
6. Plan check, then red-team. Every spec that will become two or more cards gets a
   plan check before splitting: file-level change plan, unit ownership, interfaces,
   written into the spec as `## Shared state & invariants` and `## Module map` per
   grill's `references/contracts.md`, built from Step 0's reuse candidates and the
   decisions. Use the plan-before-code skill. Ask about every cell that traces to neither a
   `path:line` nor an answer, show both sections, and get the user's yes before cards.
   Then red-team the spec: run the `spec-redteam` skill to attack the
   frozen spec for holes (missing edge cases, unstated assumptions, conflicts,
   failure/security gaps, an invariant with no exit or two writers). The user decides what
   happens to each hole before cards, and whether a trivial spec skips the red-team.
7. Invoke the task-cards skill to split the spec into single-prompt task cards
   under `.cc-artifacts/taskmaster/tasks/YYYY-MM-DD-<slug>/` with a `00-INDEX.md`, grouped into
   milestones when the run is large — every card one sitting or smaller (task-cards
   splits anything bigger) — and its coverage check, whose findings the user settles.
8. Final output: the ledger summary (counts of CLEAR and handed-over rows), the spec path, and
   the card list in execution order with parallel groups (and milestones) marked.
9. Handoff — do not just print a command and stop:
   - **Skip the ask only when the user already said to run this task's cards**, in words such
     as "write the cards and run them". Then invoke `/ccm-work:run` on the index directly. An
     answer that chose the size of the process, or a "Run now" for an earlier task, does not
     cover these cards.
   - **A red card lint stops the run.** A card lint from task-cards' lint step still red
     after one fix means no run, whatever was answered: report it and print the command below.
   - **Never substitute prose for the ask.** Ending a turn with "next: run the cards,
     or I edit the file now" is not a handoff — those two labels are the same work, so
     the choice is false, and a plain-text offer yields a dead turn with nothing started.
     Either the ask below runs as an AskUserQuestion, or execution begins.
   - **`Tracks: true` in the index** (copied from an overseer brief, where the user chose it): every
     route here invokes `/ccm-work:run --tracks <index>`, Goal's auto-selected "Run now" included;
     with fewer than two eligible milestones it asks: one after the other, or change the cards first.
   - If nothing above settled it, ask via
     AskUserQuestion: "Cards are ready. Start execution now?" with options "Run now
     (Recommended)" — the build starts in this session, after the run's own start questions —
     and "Stop here — I'll run it later" — nothing is built; the cards stay for later. On "Run now",
     immediately invoke the command itself —
     `/ccm-work:run .cc-artifacts/taskmaster/tasks/YYYY-MM-DD-<slug>/00-INDEX.md` (Skill tool,
     `ccm-work:run`); the command is the handoff.
   - On "Stop here", no answer, or no AskUserQuestion (headless), print that exact command as the
     next step. The handoff adds `--tracks` only when the index carries `Tracks: true`: any other caller who wants milestones run as
     concurrent tracks stops here and runs `/ccm-work:run --tracks` on the index.
