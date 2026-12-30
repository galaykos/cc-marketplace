---
name: drift-review
description: Use when work under a declared task is about to be called done (done, finished, wrap-up, scope creep, cut corners, drift). Reviews the whole diff against what was asked. Hunts strayed substitutes, weakened tests, skipped criteria and left-in stubs while cheap to fix.
---

# Drift review

Before you call work done, review the whole diff for this unit of work against **X** — what
was actually asked — for **drift** (a strayed or cheaper Y shipped instead of the asked X)
and for **cut corners**.

This is **cooperative integrity, not a wall**: you own the diff and this review, and
nothing forces the review to run. Run it because drift and corner-cutting get seen and fixed
*before* "done", while fixing them still costs one edit instead of a re-litigation. It is
not tamper-proof and it is not a security boundary; it raises the visibility of casual
drift, not an adversary's.

## When this fires

Run this whenever you are about to declare work done — a "done", "finished", "that
completes it", or a hand-back to the user or the dispatching agent. It is a
review-at-done, not a per-edit check: **one pass over the accumulated diff**, not a row
per Edit.

## 0 — Establish a usable X first

X is read from the invoking context, in this order. This skill keeps no state file. It writes
two files: step 2's patch, the reviewer's copy of the diff, deleted when the reviewer returns,
and the `.gitignore` beside it, which stays (step 2 names what can stay).

1. **An active task card** — the card currently in progress, or the
   `.cc-artifacts/taskmaster/tasks/*/00-INDEX.md` (older projects: `taskmaster-docs/tasks/`) referenced this session. Its acceptance criteria
   ARE the criteria; use them verbatim.
2. **The user's stated task** — the request this work descends from, plus whatever success
   criteria they named.
3. **Neither available** — ask for the one-line task and its criteria. In a subagent, headless
   or unanswered: report "no criteria, not reviewed" and stop.

A criteria-less X is unusable: every change trivially "serves" a broad enough goal, so a
review against one proves nothing. If X is vacuous, ask the user which criteria it should
meet, with two to four you read out of their request as options; never write them yourself and
review against your own.

**Do not invent a criterion to fit a stray, and do not restate X to make a stray fit.**
Redirecting X is the user's call, not yours — a model-authored change to what the task
was *is* the drift this review exists to catch.

## 1 — Determine the diff

Review the **whole unit of work**, not just the uncommitted working tree — otherwise
anything already committed mid-session escapes the review entirely.

- **Git repo:** diff against the point this work started. The base is the first that
  applies: a range the caller passes (neither caller in this marketplace passes one:
  `/ccm-work:finish` runs this skill among its review passes, and ccm-work's
  `branch-completion` skill (review-exchange guide) before a review request; a run by hand after `/ccm-work:run` can
  pass its `<start_sha>..HEAD`); else, when a task-runner run, registered or just closed, names the
  current branch, its `start_sha`: the `branch=` and `start_sha=` lines of
  `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/run-state.sh" status --closed`, or, when it prints neither, the same two fields of
  `.cc-artifacts/task-runner/active-run.json`, else of `closed-run.json` beside it (older projects:
  `.claude/task-runner/`) — on a stacked branch the merge-base would charge the parent branch's
  commits to this work; else `git merge-base HEAD <default-branch>`. A closed run's `start_sha` counts
  only while that merge-base is an ancestor of it (`git merge-base --is-ancestor <merge-base> <start_sha>`):
  with the default branch merged in since, it would charge that branch's commits here. `git diff <base>`
  gives the change, including commits made along the way. When the work sits on the default branch
  itself, or the merge-base resolves to HEAD, fall back to `git diff HEAD` plus
  `git diff --cached` for the working state.
- **Non-git target:** reconstruct from the files this unit of work touched — the card's
  declared file list, your session notes — and re-read them.

## 2 — Choose the review path

Independence breaks the self-grading loop, but it is **best-effort, not guaranteed**:

- **Independent path — top-level session only.** Dispatch a read-only reviewer subagent
  given `(X + its criteria, the diff)`. It maps each hunk to a criterion it serves, or
  flags the hunk `DRIFT` / `CORNER-CUT`. Ask for one line per hunk, `<file>:<lines> — serves:
  <criterion>` or `<file>:<lines> — DRIFT | CORNER-CUT (a)–(e): <why>`, then one line per
  criterion of X no hunk serves, which is check (b) below. It authored none of the change, so it grades
  without the author's bias. **Diff delivery:** a Read/Grep/Glob reviewer has no shell;
  told to diff, it re-reads whole files and grades against memory. Write step 1's diff
  (plus untracked files as `git diff --no-index /dev/null <file>`, plus
  `git blame -L <a>,+<b> <base> -- <file>` for each modified hunk `@@ -<a>,<b>`) to a file
  this run reserves with the line below. Run from wherever the shell sits, it works at the
  repo root: it writes a `.gitignore` holding `*` in `.cc-artifacts/code-architecture/` when
  none is there, removes this skill's patches a day old or older (a run interrupted before
  its own cleanup; a younger one may be another session's live review, so it stays), and
  prints the absolute path of a new, empty `.patch` file of this run's own, so two reviews
  at one HEAD never share one. Outside a git work tree it fails and makes nothing:

  ```bash
  (top=$(git rev-parse --show-toplevel) && cd "$top" && rv=.cc-artifacts/code-architecture/rv && mkdir -p "$rv" && { [ -f .cc-artifacts/code-architecture/.gitignore ] || printf '*\n' > .cc-artifacts/code-architecture/.gitignore; } && find "$rv" -maxdepth 1 -type f -name 'diff-*' -mmin +1440 -exec rm -f -- {} + && f=$(mktemp "$PWD/$rv/diff-$(git rev-parse --short HEAD).XXXXXX") && mv -- "$f" "$f.patch" && printf '%s\n' "$f.patch")
  ```

  Name that printed path in the prompt and state "cite line numbers from the working file,
  not the patch". Never tell a Read/Grep/Glob agent to run git. Standing: recorded — no script
  or agent checks that the line ran or that the prompt named the path.
- **Patch cleanup, independent path only.** When the reviewer returns, or returns nothing,
  delete the file the reservation printed, before anything else:

  ```bash
  rm -f -- '<the path the reservation printed>'
  ```

  What stays: the `.gitignore`, an empty `rv/`, and a patch whose run stopped between
  reserving and deleting it, until a later reservation here finds it a day old. Delete
  `.cc-artifacts/code-architecture/rv/` by hand at any time. Standing: gate for what the
  two lines make and remove (a test in the marketplace repository runs them from this
  file); running them is recorded, since no script or agent checks it.
- **Self-review fallback — inside a subagent, headless, no budget, or where subagent
  dispatch is unavailable.** Delegated execution is the common case here: most workers'
  `tools:` list leaves the Agent tool out, and whoever dispatched you can still have the diff
  reviewed independently. Then you review the same diff against the same checklist yourself,
  and **say so plainly**: *"self-review — no independent reviewer available in this context."* Never present a self-review as independent; overstating
  independence is itself a corner cut.

## 3 — The corner-cutting checklist

Whichever path, apply this to every hunk. Flag it when the change:

- **(a)** weakened or **deleted an assertion / test** to make something pass — gaming, not
  progress. This plugin's `protect-tests` hook only notes an Edit that drops assertion lines or
  changes an expected literal, once per file, and lets it through: check each one here, and also
  a Write or Bash rewrite, an assertion moved into a helper, or one loosened in meaning
  (`toBe` → `toBeTruthy`);
- **(b)** silently **skipped a success criterion** of X — declared work left undone;
- **(c)** substituted a **cheaper, off-task approach** not cleared with the user;
- **(d)** left a **stub / `TODO` / `pass` / `NotImplemented` / placeholder** where real
  work was asked;
- **(e)** **silently narrowed scope** — quietly did less than X and called it done.

And flag **drift** when a hunk touches a file or concern **no criterion mentions**
("while I'm here"), or would surprise the user reading the diff against X. A stray can sit
entirely inside the declared file set and still be drift: this judges *intent*, not file
membership.

## 4 — On a finding, show it and ask — don't paper over

Run from /ccm-work:finish: return the findings and ask nothing. That command asks about them.

For each `DRIFT` / `CORNER-CUT`, check the flag against the diff and X first, since a reviewer
can be wrong. Then show every flag, one line each, with what you found: it holds, or the criterion
the hunk serves or the line that disproves it. Ask which way each goes (AskUserQuestion, one question per
flag, four to a call), the one you would take marked (Recommended) with why:

- **Fix** — revert the stray, restore the weakened test, finish the skipped criterion,
  replace the stub with real work; costs that work and a new suite run.
- **Keep** — the user wants the change after all; it stays, and X now includes it.
- **Drop the flag** — it was wrong.

Change nothing before the answer. No answer, headless or in a subagent: return the flags as open and
leave the diff as it is. Only in a hands-off run the user typed do you take the recommended one and log it. Do not rationalize a flag into a "serves". If you believe
X itself should change, say so and let them decide.

## 5 — Output: a findings list, nothing more

Report a **short findings list** — per finding: the hunk, the flag
(`DRIFT` / `CORNER-CUT`), and what the user chose (fixed / kept / dropped) or `open`. A clean diff
against X is one line saying so.

No state file, no per-hunk record on disk, no cumulative ledger. This is a reasoning pass
whose output is the findings you surface.

## 6 — Compose, don't duplicate

This skill owns only the **mid-run intent↔action** layer — did the work stay true to X.
Defer the neighbouring seams:

- **Entry** — cards ↔ spec correspondence → `ccm-work:coverage-check`.
- **Exit** — evidence ↔ claim before "done" → `work-verification`, in this plugin.
- **File-membership** — was this file in scope → `ccm-work`'s scope lock.

Keep it lean: one honest pass over the diff against X, caught while you can still fix
it — not ceremony.
