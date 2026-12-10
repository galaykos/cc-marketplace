---
description: Grill a task to zero ambiguity, decide visuals with mockups, then emit a spec and single-prompt task cards
argument-hint: [task-description]
---

<!-- Canonical pipeline — commands/taskmaster.md is a thin alias that delegates here (validate.sh enforces its shape) -->

Run the full taskmaster pipeline on $ARGUMENTS (if empty, ask for a one-paragraph task
description first). Do not write implementation code at any step. If $ARGUMENTS is
still an idea without a concrete capability list, run `/taskmaster:brainstorm` first —
its approved design doc becomes this pipeline's input and
pre-seeds the ledger.

<!-- boost-preamble:start — byte-identical across the four full taskmaster commands (taskmaster.md is a thin alias, gated separately); scripts/validate.sh enforces parity and hook-token agreement -->
**Run-status line (always):** print ONE status line as the first visible output of
every run — a boosted run prints the ⚡ banner (owned by the taskmaster `ultra`
skill; the banner IS its status line); a standard run prints
`▷ taskmaster standard run — session <model> · subagents inherit it unless their agent pins a tier · effort: <effort> · boost: off` — substitute `<model>` with the session model and `<effort>` with `$CLAUDE_EFFORT` (resolve via `echo ${CLAUDE_EFFORT:-inherit}`); when the harness does not expose it, that prints the literal `inherit`.

**Boost flags:** Extreme Boost fires ONLY when $ARGUMENTS *begins* with a bare
`ultra` (boost) or `goal` (boost + hands-off) token, or contains the explicit
`ultra-task`/`ultratask` or `ultra-goal`/`ultragoal` token. Only the explicit
tokens cross a command boundary — a bare token owned by an earlier chained
command (e.g. `caveman ultra` preceding this command) NEVER triggers this run.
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

**Goal in this command:** auto-take every pipeline recommendation (derive one
first when none is labeled Recommended); the handoff auto-selects "Run now" and
runs through execution to a green suite; branch-finish/merge/PR stay manual.

1. Write the arc phase sentinel by running
   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/phase-sentinel.sh" write shape --owner taskmaster:task --session "${CLAUDE_SESSION_ID}"`
   — never by hand-writing the JSON: the script is the one writer that checks the phase
   name against the vocabulary the reader uses, and a misspelled phase reads to every
   hook as no sentinel at all, silently. This is what makes the prompt channel take
   turns: once the phase moves on, reminder hooks that own an earlier phase stand down
   (a `build` sentinel silences this plugin's own `shape` reminder), instead of every
   installed one talking over one prompt. **Clear it when
   this command finishes** — `bash "${CLAUDE_PLUGIN_ROOT}/scripts/phase-sentinel.sh" clear --session "${CLAUDE_SESSION_ID}"`, which removes this session's sentinel only —
   on the hand-off to `/task-runner:run` (which writes its
   own `build` sentinel), and equally on an abandoned or interrupted run. A stale
   sentinel is bounded by a TTL rather than trusted, but the clear is still yours.

   Then, if the stack-scan plugin is installed (the installed-versions skill or
   /stack-scan:report is available), run its inventory and hand the
   required-vs-installed table to step 2 (to context-scout, when it is dispatched) as hard
   constraints. If it is not installed, skip that — step 2 reads the manifests itself.
2. Invoke the grill skill from this plugin. Learn what the repo answers first (grill's Step 0:
   read it yourself, or dispatch the context-scout agent on the task description when it is
   large or unfamiliar, with the brain map's absolute path and any `brain map is behind HEAD`
   line), and fold those facts into the ambiguity ledger BEFORE asking the
   user anything. Then, after that fold and before the question rounds, derive the
   upgraded task statement from the raw prompt plus those facts per grill's
   prompt-upgrade reference.
3. Run batched question rounds per the grill skill until every ledger row is CLEAR
   or explicitly accepted as ASSUMED. For whole-experience tasks, slice first per
   the grill skill's big-task rule. Switch to the visual-decisions skill when a
   choice is between options that look or flow differently (layout, flow,
   architecture shape, data shape) — the skill asks fidelity consent (full mockups
   / ASCII only / none) on first use per session, with context-scout's Visual
   surface section as the prior. Colour on the user's own content is explored on
   the Palette switcher of a layout or creative pass; the picked palette seeds
   `/ui-ux:theme`, which still decides and writes the theme and stays the command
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
   never run a stage twice. Decide the approach first when structurally different
   implementations exist (slate or panel per grill Stopping §1; skip for mechanical
   tasks). Then write `.cc-artifacts/taskmaster/specs/YYYY-MM-DD-<slug>.md`: a header with
   the raw + upgraded statement pair (under the `**Raw prompt:**` /
   `**Upgraded statement:**` labels), goal, decisions with sources, accepted
   assumptions, the approach with rejected alternatives and kill-trigger,
   non-goals, success criteria, the brief's `Verify: range`, `Milestone: <id>` and `Tracks: true` lines
   verbatim when the task came from an overseer brief (task-cards copies them into the index from there,
   so a cards session without the brief keeps them), and the converged ledger embedded as
   `## Ambiguity ledger (final)`; run
   `"${CLAUDE_PLUGIN_ROOT}/scripts/spec-ledger-lint.sh" --spec <file>`
   until exit 0 (task-cards re-runs it later as the final gate; a `WARN no-invariants` here is
   expected, step 6 writes that section) — plus the
   walkthrough file path and cross-screen contracts when step 4 ran.
6. Plan check, then red-team. Every spec that will become two or more cards gets a
   plan check before splitting: file-level change plan, unit ownership, interfaces,
   written into the spec as `## Shared state & invariants` and `## Module map` per
   grill's `references/contracts.md`, built from the scout's Reuse candidates and the
   decisions, never asked of the user. Use the plan-before-code skill when the
   code-architecture plugin is installed; do it inline otherwise. Then red-team the
   spec when its blast radius warrants: run the `spec-redteam` skill to attack the
   frozen spec for holes (missing edge cases, unstated assumptions, conflicts,
   failure/security gaps, an invariant with no exit or two writers) and resolve each
   before cards.
7. Invoke the task-cards skill to split the spec into single-prompt task cards
   under `.cc-artifacts/taskmaster/tasks/YYYY-MM-DD-<slug>/` with a `00-INDEX.md`, grouped into
   milestones when the run is large — every card one sitting or smaller (task-cards
   splits anything bigger).
8. Final output: the ledger summary (counts of CLEAR/ASSUMED), the spec path, and
   the card list in execution order with parallel groups (and milestones) marked.
9. Handoff — do not just print a command and stop:
   - **Skip the ask when execution is already authorized.** If the user settled it
     earlier this session — an answer that chose the pipeline's weight, an explicit
     "just do it", a prior "Run now" — the decision is granted; invoke `/task-runner:run`
     on the index directly and report the result. Re-asking a settled decision stalls the turn.
   - **Coverage findings carry this question.** When coverage-check had findings, its one
     ask already offered "Apply and run now" (a granted run, as above) / "Apply, stop here"
     alongside the resolutions; never ask twice. After its "Walk through each", ask below.
   - **A red card lint stops the run.** A card lint from task-cards' lint step still red
     after one fix means no run, whatever was answered: report it and print the command below.
   - **Never substitute prose for the ask.** Ending a turn with "next: run the cards,
     or I edit the file now" is not a handoff — those two labels are the same work, so
     the choice is false, and a plain-text offer yields a dead turn with nothing started.
     Either the ask below runs as an AskUserQuestion, or execution begins.
   - **`Tracks: true` in the index** (copied from an overseer brief): every route here invokes
     `/task-runner:run --tracks <index>`, Goal's auto-selected "Run now" included; it runs serially
     when fewer than two milestones are eligible.
   - If the task-runner plugin is installed and nothing above settled it, ask via
     AskUserQuestion: "Cards are
     ready. Start execution now?" with options "Run now (Recommended)" and "Stop
     here — I'll run it later". On "Run now", immediately invoke the command itself —
     `/task-runner:run .cc-artifacts/taskmaster/tasks/YYYY-MM-DD-<slug>/00-INDEX.md` (Skill tool,
     `task-runner:run`); the command is the handoff. Since task-runner 0.47.0 every
     task-runner entry point registers the run (`active-run.json`, the `build` sentinel)
     through `scripts/register-run.sh`, so the skill route no longer skips registration,
     which once left the review observer, candor's completion clause and the closing
     gate silently off.
   - On "Stop here" or "Apply, stop here", or when AskUserQuestion is unavailable
     (headless), print that exact command as the next step. The handoff adds `--tracks` only
     when the index carries `Tracks: true`: any other caller who wants milestones run as
     concurrent tracks stops here and runs `/task-runner:run --tracks` on the index.
   - Without task-runner installed, give the card paths and note each card is
     designed to run in a fresh session.
