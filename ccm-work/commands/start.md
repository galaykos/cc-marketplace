---
description: Start an overseer program — one sentence of product intent, delivered milestone by milestone across sessions and branches
argument-hint: [product-goal] [--hands-off] [--program] [--model opus|auto] [--budget-tokens <n>]
disable-model-invocation: true
---

Invoke the `overseer` skill from this plugin and open a program for $ARGUMENTS (if
empty, ask for one sentence naming the product and who it is for, then continue; headless:
print `/ccm-work:start <product and who it is for>` and stop). Strip
trailing `--hands-off`, `--program`, `--model <tier>` and `--budget-tokens <n>` tokens before using the goal
text; pass the tier to `program.sh init --model` (default `opus`: no seat runs above opus;
`auto`: the user chose to let judgment seats inherit the session model) and the budget to
`program.sh init --budget-tokens` (after it, `dispatch check` refuses every dispatch once this
session, with those that handed over to it, has spent that many tokens since the program began; **gate**, fail-open with a WARN when
this session's transcript cannot be read). `--hands-off` with no
budget draws a WARN from `init`: relay it, and suggest a budget once. Then:

1. Refuse to start when `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" status` reports a
   program with milestones — print its board and tell the user to type `/ccm-work:resume` (or run
   `program.sh close` when every milestone is done or parked). Two programs over
   one tree is two roadmaps fighting one working copy. Require a git repository; when
   there is none, ask via AskUserQuestion "Initialise git and commit a baseline now
   (Recommended)" / "Stop" — headless or `--hands-off`: initialise.
   **Size check, before Discover (skipped with `--program`).** A program is an ask that needs
   two or more milestones a user could try on their own: a new product, or several screens,
   flows or roles. One feature, one screen, one bug or one refactor fits one spec and is not
   a program: a roadmap, a branch and an acceptance walk per slice would stretch it. For
   such an ask, say in one line why it reads as one spec, then ask via AskUserQuestion
   "Hand it to /ccm-work:task (Recommended)" / "Run it as a program anyway". On the first,
   write nothing under `.cc-artifacts/overseer/` and invoke `/ccm-work:task <ask>` (Skill
   tool). Headless or `--hands-off`:
   do not start; print `/ccm-work:task goal-lean <ask>` and
   `/ccm-work:start <ask> --program` as the two ways on, and stop. When unsure, it is a
   program. Standing: agent-graded — no script sizes an ask.
   A program it is: open the record before Discover, which writes into it —
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" init --goal "<goal>" --slug <a-z0-9-> --model <tier>`,
   plus `--budget-tokens <n>` when given and, under `--hands-off` or headless,
   `--hands-off --reason "<why nobody can answer>"` — a user at the keyboard is a reason to
   ask, not a reason to assume.
2. Run the skill's **Discover** step: the project inventory and
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/capability-scan.sh"`, both written to the program dir.
3. Run the skill's **Clarify** step: one batched AskUserQuestion round, only for the
   questions the skill's rule admits. Under `--hands-off` or headless, derive each answer
   and record it with `program.sh decision add --assumed …` instead of asking.
4. Write the charter and register the roadmap with
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" milestone add … --kind <kind> --size <S|M|L|XL>`,
   one call per milestone; the kind is the routing row in `kinds.tsv` (a form that
   collects user data is `form`, never `feature`), the size decides whether the milestone
   is briefed to taskmaster (M and up) or may go to one worker (S). The rigour profile is
   scored from the brief at Deliver step 2, not here, unless the roadmap already shows a
   surface (`--rigour adversarial` on an auth milestone).
5. Go on to the first milestone: a roadmap alone gives the user nothing to try. Interactive: enter
   the skill's **Deliver** loop in this session, and after each Finish ask what `accept`'s `next:`
   line says. Under `--hands-off`: put everything agreed in this conversation into the charter and
   `decisions.md`, then run
   `"${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" relay --id <first milestone>` as the last call
   and end the turn. Claude Code then clears this conversation and starts the milestone in a clean
   one, and each `accept` leads to the same call for the next, so nobody has to type.
   `relay` says so where that cannot work (`claude -p`, the desktop app, `CC_RELAY=off`): then
   deliver every runnable milestone in this session and, before m1, print this line once for the user to run (a command
   cannot set a goal; headless: `claude -p --permission-mode auto "/goal …"`, since a `-p` run in the default mode is denied its edits), with `<N>` twice the milestone count:
   `/goal "${CLAUDE_PLUGIN_ROOT}/parts/overseer/scripts/program.sh" next prints none (run it and show its output at the end of every turn), or stop after <N> turns`.
   The host's `/goal` evaluator starts another turn until that holds, so the program no longer
   stops after m1 when nobody is at the keyboard. Standing: recorded — nothing checks that the
   line was printed or run.
