---
description: Verify a task-card set covers its spec's success criteria — flag gaps, orphans, and drift, and resolve each before execution
argument-hint: [ultra|goal|goal-lean] [tasks-dir-or-slug]
---

Run the coverage-check skill from this plugin on $ARGUMENTS (a
`.cc-artifacts/taskmaster/tasks/<slug>/` directory or a slug; if empty, look under
`.cc-artifacts/taskmaster/tasks/*/00-INDEX.md`, or an older project's `taskmaster-docs/tasks/*/00-INDEX.md`:
take the only one there, and with several ask which, the most recent recommended).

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

**Goal in this command:** standalone under goal, auto-resolve every
GAP/ORPHAN/DRIFT WITHIN this command (derive-then-take), writing no execution
marker; only task-cards stamps the `Goal: true` marker.

1. Resolve the target: the `00-INDEX.md` and the spec it links under
   `.cc-artifacts/taskmaster/specs/` (older projects: `taskmaster-docs/specs/`).
2. Invoke the coverage-check skill — cross-check the spec's `## Success criteria`
   against every card's `<proof>` criteria in both directions (coverage
   and traceability), plus the drift check.
3. Present the coverage matrix with a recommended fix per finding, then ask as
   the skill says — each gap, orphan and drift on its own, small card corrections as
   separate options of one question; block until the user has settled every finding.
4. Write the `## Coverage` section into `00-INDEX.md`. On a clean pass, print the
   matrix and stop.
