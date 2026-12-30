---
description: Start an overseer program — one sentence of product intent, delivered milestone by milestone across sessions and branches
argument-hint: [product-goal] [--hands-off] [--program] [--model opus|auto] [--budget-tokens <n>]
disable-model-invocation: true
---

Invoke the `overseer` skill from this plugin and open a program for $ARGUMENTS (if
empty, ask for one sentence naming the product and who it is for, then continue; nobody there:
print `/ccm-work:start <product and who it is for>` and stop). Strip
trailing `--hands-off`, `--program`, `--model <tier>` and `--budget-tokens <n>` tokens before using the goal
text; pass the tier to `program.sh init --model` (`opus`: no seat runs above opus;
`auto`: judgment seats inherit the session model; not typed: ask which, with what each costs;
hands-off: `opus`) and the budget to
`program.sh init --budget-tokens` (after it, `dispatch check` refuses every dispatch once this
session, with those that handed over to it, has spent that many tokens since the program began; **gate**, fail-open with a WARN when
this session's transcript cannot be read). `--hands-off` with no
budget draws a WARN from `init`: relay it, and suggest a budget once.

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options,
each with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list
the open questions and stop. Only `--hands-off` typed in this request decides without them; a
headless run without it is not hands-off. Then:

1. Refuse to start when `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" status` reports a
   program with milestones — print its board and tell the user to type `/ccm-work:resume` (or run
   `program.sh close` when every milestone is done or parked). Two programs over
   one tree is two roadmaps fighting one working copy. Require a git repository; when
   there is none, ask: "Initialise git and commit a baseline now (Recommended)" — each milestone gets
   its own branch and can be undone; it adds a repository and one commit here / "Stop" — nothing
   changes, and no program starts. `--hands-off`: initialise.
   **Size check, before Discover (skipped with `--program`).** A program is an ask that needs
   two or more milestones a user could try on their own: a new product, or several screens,
   flows or roles. One feature, one screen, one bug or one refactor fits one spec and is not
   a program: a roadmap, a branch and an acceptance walk per slice would stretch it. For
   such an ask, or when you are not sure, say in one line what speaks for each reading, then ask
   "Hand it to /ccm-work:task" — one spec and its cards, done sooner / "Run it as a program" — a
   roadmap, and a branch and a browser walk per milestone, at a higher cost; recommend the one that
   fits. On the first, write nothing under `.cc-artifacts/overseer/` and invoke `/ccm-work:task <ask>`
   (Skill tool). Nobody there, or `--hands-off` with an ask that is not a program: do not start; print
   `/ccm-work:task <ask>` (`goal-lean` before the ask when `--hands-off` was typed) and
   `/ccm-work:start <ask> --program` with the flags that were typed as the two ways on, and stop.
   Standing: agent-graded — no script sizes an ask.
   A program it is: open the record before Discover, which writes into it —
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" init --goal "<goal>" --slug <a-z0-9-> --model <tier>`,
   plus `--budget-tokens <n>` when given and, only when `--hands-off` was typed,
   `--hands-off --reason "typed: <the request that carries the flag>"`.
2. Run the skill's **Discover** step: the project inventory and
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/capability-scan.sh"`, both written to the program dir.
3. Run the skill's **Clarify** step: AskUserQuestion batches until no choice is open.
   `--hands-off`: take each answer yourself and record it with `program.sh decision add --assumed …`.
4. Write the charter with the roadmap in it, show both, and ask the user to approve them or say what to
   change (`--hands-off`: an ASSUMED row instead). After the yes, not before, register the roadmap with
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" milestone add … --kind <kind> --size <S|M|L|XL>`,
   one call per milestone; the kind is the routing row in `kinds.tsv` (a form that
   collects user data is `form`, never `feature`), the size decides whether the milestone
   is briefed to taskmaster (M and up) or may go to one worker (S). The rigour profile is
   scored from the brief and picked by the user at Deliver step 2, not here.
5. Once approved, go on to the first milestone: a roadmap alone gives the user nothing to try. Interactive: enter
   the skill's **Deliver** loop in this session, and after each Finish ask what `accept`'s `next:`
   line says. Under `--hands-off`: put everything agreed in this conversation into the charter and
   `decisions.md`, then run
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" relay --id <first milestone>` as the last call
   and end the turn. Claude Code then clears this conversation and starts the milestone in a clean
   one with `/ccm-work:resume <milestone> --hands-off`, and each `accept` leads to the same call for the
   next, so nobody has to type.
   `relay` says so where that cannot work (`claude -p`, the desktop app, `CC_RELAY=off`): then
   deliver every runnable milestone in this session and, before m1, print this line once for the user to run (a command
   cannot set a goal; from a script: `claude -p --permission-mode auto "/goal …"`, since a `-p` run in the default mode is denied its edits), with `<N>` twice the milestone count:
   `/goal "${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" next prints none (run it and show its output at the end of every turn), or stop after <N> turns --hands-off`.
   The host's `/goal` evaluator starts another turn until that holds, so the program does not
   stop after m1 when nobody is at the keyboard. Standing: recorded — nothing checks that the
   line was printed or run.
