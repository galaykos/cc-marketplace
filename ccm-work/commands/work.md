---
description: Start any coding work here. Proposes quick (done inline), spec (questions and a spec first) or program (milestone by milestone). Prints why and the steps ahead, asks, then starts. `--explain` prints the route only. Not for work that already has cards.
argument-hint: [what you want done] [--explain] [--lane quick|spec|program]
---

Start work on $ARGUMENTS in one of three lanes, or hand it to the command that owns it,
and show which and the steps ahead before anything runs.

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options, each
with what it gains and costs, one marked (Recommended) with why. No answer or nobody there: list the open
questions and stop. Only a hands-off mode typed in this request decides without them.

1. Take the flags out of $ARGUMENTS; the rest is the ask. `--explain` prints the route
   and stops. `--lane quick|spec|program` sets the lane; any other value: print the three
   valid ones and stop. If the ask is empty, ask for a one-line request first (nobody
   there: print the argument hint and stop).

2. Invoke the `coding-entry` skill from this plugin and triage the ask with its rule,
   § The triage line — the order of its checks included. Cite it; do not restate it. Read
   the manifests (`composer.json`, `package.json`, a compose file, `components.json`,
   `.github/workflows/`, whether `migrations/` or `tests/` exist): a few file reads, no
   network, no subagents. Map its result:

   | triage result | lane | steps |
   |---|---|---|
   | `trivial` | quick | 1. load the comment rules, prime the other house-rule and stack skills · 2. make the change here · 3. verify before calling it done (`work-verification`): run the check, show its output |
   | `needs a spec` | spec | 1. `/ccm-work:task <ask>` · 2. `/ccm-work:run` · 3. `/ccm-work:finish` |
   | `needs a spec` for a bug, error or failing test (the risk clause fired) | spec | 1. `/ccm-work:debug --diagnose <ask>` — reproduce, find the root cause, change nothing · 2. `/ccm-work:task` with the diagnosis · 3. `/ccm-work:run` · 4. `/ccm-work:finish` |
   | `already spec'd` | spec | 1. `/ccm-work:run` · 2. `/ccm-work:finish` |
   | the idea row (`/ccm-work:brainstorm`) | spec | 1. `/ccm-work:brainstorm <ask>` · 2. `/ccm-work:task` with its design doc · 3. `/ccm-work:run` · 4. `/ccm-work:finish` |
   | the whole-product row | program | 1. `/ccm-work:start <ask>`, typed by the user |
   | any other ownership row | handed to that command | 1. that command with the ask |

   Residual: `/ccm-work:brainstorm` hands off to `/ccm-work:task`, not to overseer. With
   `--lane`, take that lane's steps (quick: the `trivial` row; spec: `needs a spec`; program: the
   whole-product row). A
   step whose plugin is not installed is printed with `(not installed)`, never dropped.

3. Print one block before anything runs. It replaces `coding-entry`'s `triage:` or
   `route:` line; the rest of that skill's Output shape follows it in the same block —
   `stack:`, `loaded:`, `primed:`, `budget:` on quick, `stack:` and
   `budget: 0 files, handed off` on every other lane:

       lane: spec — questions and a spec first, then the build
       why: changes how passwords are checked: auth work always gets a spec
       steps:
         1. /ccm-work:task <ask>
         2. /ccm-work:run
         3. /ccm-work:finish
       stack: laravel 11 · inertia · react 18
       budget: 0 files, handed off

   The lane words: quick — "done here, now"; spec — "questions and a spec first, then the
   build"; program — "a product built milestone by milestone"; a handover reads
   `lane: handed to /ccm-design:build — it owns this kind of work`. `why:` is one plain line;
   when the risk clause fired it names the risk (auth, stored data, money, a migration, an
   effect that cannot be undone). An override says so and keeps the triage's reading:
   `lane: quick — set by --lane (the triage said spec: changes how passwords are checked)`.
   **`--explain` prints the `lane:`, `why:` and `steps:` lines and stops:** nothing loaded
   but `coding-entry`, nothing written, no step started.

4. Ask in one AskUserQuestion batch, then act on the lane the user picked.
   - **Which lane**, unless `--lane` set it or it is program: the one the triage found,
     marked (Recommended) with the `why:`, against the next one that fits. Quick starts now
     and leaves no spec to check the result against; spec asks more first and takes longer; a
     handover brings that command's own steps and checks.
   - **For quick, every open choice** that affects the user, each its own question. With none
     open, ask them to confirm your reading: what will change, where, and what stays as it is.
     Ask these in the same batch when quick is the lane you recommend or `--lane` set it. When
     the user picks quick over another recommended lane, ask them next, before any edit. When
     they pick another lane, hand the answers they gave on to it with the ask.
   - **No answer, or nobody there:** the block and the questions are the whole output. Stop.

   Then, by lane:
   - **quick:** take versions from `ccm-code`'s `installed-versions` skill
     when that plugin is installed, else from the manifests; say which.
     Load `comment-discipline`, prime the four house-rule skills in `coding-entry` § Load, then prime, and prime the
     stack-matched ones per `coding-entry/references/skill-map.md`.
     Name every signal whose plugin is not installed. Then write the phase file with
     ccm-work's writer, never by hand —
     `bash "${CLAUDE_PLUGIN_ROOT}/parts/code-architecture/scripts/phase.sh" write build --owner ccm-work:work --session "${CLAUDE_SESSION_ID}"`.
     It runs `parts/taskmaster/scripts/phase-sentinel.sh`. Do the work, reading a primed path when the work reaches
     that surface, and asking before you go on when a new choice comes up; verify it; then clear it
     (`bash "${CLAUDE_PLUGIN_ROOT}/parts/code-architecture/scripts/phase.sh" clear --session "${CLAUDE_SESSION_ID}"`; never
     delete the file yourself, nor another session's). No other lane writes it: the receiving commands write their own.
   - **spec, and a handover:** load and prime nothing — the receiving command loads its
     own. Run step 1 now. Each later step is offered by the one before it.
   - **program:** print step 1 for the user to type and stop; `/ccm-work:start` runs only
     when typed.

Standing: recorded — no script or agent checks the lane picked or that the risk clause was
honoured; the printed block makes both visible and arguable in the transcript.
