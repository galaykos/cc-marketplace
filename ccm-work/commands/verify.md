---
description: Verify completed work against success criteria with evidence
argument-hint: [task-or-change]
---
<!-- host-ok --> Shares its name with the host's /verify, which drives the changed flow end-to-end and which only the user can start; this checks declared success criteria with command evidence, and uses the host's run skill for a criterion only the running app can show.

Invoke the work-verification skill from this plugin to verify $ARGUMENTS (the task or change
described there, or the current uncommitted work if no argument is given). Steps:

1. Invoke the work-verification skill and follow its evidence-before-assertion discipline.
2. Identify or restate the success criteria for the work (tests, lint, type-check, manual
   checks). When none were defined up front, ask what "done" has to show (AskUserQuestion),
   with two to four bars read from the change and the project's scripts, each with what it proves
   and what it leaves unproven. No answer or headless: run the project's own test and lint
   scripts, report their results, and say that no criteria were agreed, so nothing is called done.
3. Run the project's actual test and lint commands (and any other relevant checks, such as a
   build or type-check step). Do not assume — run them.
4. A criterion only the running app can show (a screen, an endpoint's response, what a CLI
   prints) that step 3 did not exercise: when the skill listing has a bare `verify` (a recipe
   this project recorded; the built-in is never listed) or else the host's bare `run`
   (`ccm-work:run` is not a hit), invoke it through the Skill tool with that criterion, and
   quote what it observed as the evidence. Neither listed → start the app the way the project
   documents, observe it yourself, and stop it before you report, so a re-run after a fix does
   not meet the old process. The app cannot start here → that criterion is
   "not verified", with the reason. Standing: agent-graded.
5. Report pass/fail for each criterion with the exact command and its actual output, per the
   exact-command + expected-output discipline. Include failures and warnings, not just passes.
   When the change is user-facing, end with one line: the user can type `/verify` for the
   host's own end-to-end pass. The Skill tool refuses the built-in one, so never report it as run.
6. If something fails, report it plainly and stop short of claiming the work is done.
7. If any criterion failed, ask via AskUserQuestion: "Fix the failing checks
   now (Recommended)" — say which files that touches / "Stop here — report only": nothing changes
   and the work stays unfinished. On fix, address the
   failures, then re-run the failed checks and any check the fix could affect. Headless: report only.
