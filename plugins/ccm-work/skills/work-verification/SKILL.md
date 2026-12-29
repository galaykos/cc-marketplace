---
name: work-verification
description: Use before claiming work done, fixed, or that it works and the tests pass — success criteria up front, run the verification, show the exact command and its output, never assert without evidence.
---

## Define success criteria before starting work

Decide what "done" means *before* you write the code, not after, while you're motivated to
believe it already works. The bar is the user's: take it from the request, the card or the spec, and
where those leave it open, ask before the work starts, with two to four bars and what each costs. Do
not fill it in yourself. Success criteria should be concrete and checkable by someone who
didn't write the change:

- The exact command(s) that must succeed (`npm test`, `pytest tests/test_export.py`, `npm run
  lint`, a specific curl request and expected status code).
- The expected output or behavior, stated in advance — not "it should work" but "returns 200
  with `{ok: true}`" or "all 42 tests pass, 0 failed."
- Any manual check required (e.g., "clicking Export downloads a `.md` file containing the note
  title as an H1").

Writing these down first prevents the natural drift toward whatever the code happens to do
being retroactively declared correct.

## Evidence before assertion

**Never claim "it passes," "it works," or "tests are green" without having just run the command
and looked at its actual output in this session.** Memory of a similar change working before,
confidence in the code, or the fact that it "should" pass are not evidence. The only acceptable
basis for a completion claim is: you ran the exact command, and you are looking at output that
demonstrates the criterion was met.

This rule has mechanical teeth. Standing: **gate, with ccm-guard installed** — clause 3 of
ccm-guard's Stop gate (`parts/candor/hooks/gate.sh`) blocks a turn which claims completion after editing files with no command
executed after the last edit. Its escape is honesty: prose naming what is unverified
("not tested — run X to verify") passes. Residuals it names itself: silence evades it, and any
post-edit execution satisfies it — proving the RIGHT verification ran stays with you.
`CC_EVIDENCE_GATE=warn|off` downgrades it.

```
# Not evidence — an assertion with nothing backing it:
"I've updated the function, so the tests should pass now."

# Evidence — command run, output shown, claim matches output:
$ npm test -- tags.test.ts
 PASS  services/tags.test.ts
  ✓ addTagToNote adds a new tag (4 ms)
  ✓ addTagToNote dedupes existing tag (2 ms)
  ✓ removeTagFromNote removes a tag (1 ms)
Tests: 3 passed, 3 total
"All 3 tests pass — output above."
```

If you haven't run the command yet, the correct claim is "not yet verified," not an optimistic
guess dressed up as a result.

## A zero result is not evidence until the check can find something

A search, scan, or lint reporting zero hits has two explanations — the thing is absent, or
the check itself is broken — and the output looks identical either way. Reading the zero as
proof of absence picks one of the two for no reason.

Before a zero counts as evidence, run the *same* check against a known-positive: a git ref
where the thing demonstrably exists (`git archive master -- <path> | ...`), a deliberately
re-introduced instance, or a fixture line. It must report at least one hit there. Zero on the
known-positive means the check is broken, not the code clean — fix the check, re-validate,
and only then trust the real run. This is red-before-green applied to searches; for a task's
test command, ccm-work's `negative-control.sh` gate is the counterpart.

Checks fail silently in ways that read exactly like success:

- `grep -rn "\$emit" src/` finds every call on one machine and nothing on the next: the shell
  hands the engine `$emit`, and engines disagree about a `$` in mid-pattern — BSD grep reads it
  as a literal and matches, a drop-in such as ugrep reads it as an end-of-line
  anchor and can never match. `grep -F` removes the ambiguity. Verify which binary `grep`
  actually resolves to before believing either answer.
- A non-greedy regex over a nested block terminates at the first inner delimiter, so only the
  first of N occurrences is ever examined.
- A wrong `--include` glob, a path aimed at built output instead of source, or a
  case-sensitive pattern against mixed-case code.

Apply this to zeros that carry weight: one used to claim "absent", "clean", or "fixed", and
above all one from a check you wrote yourself for this task. An exploratory grep whose output
you are about to read anyway needs no ceremony.

## Exact-command + expected-output discipline

When reporting verification, state three things together, every time:

1. **The exact command run** (copyable, with any relevant flags/paths) — not a paraphrase.
2. **The actual output** (or the relevant excerpt of it — don't cherry-pick only the passing
   part if there were also warnings or skipped tests; report those too).
3. **How the output maps to the success criterion** — "criterion was 0 failed; output shows
   `Tests: 12 passed, 0 failed` — criterion met."

This discipline also applies to lint/type-check/build steps, not just tests — a green test
suite with a red type-checker is not "done."

## What to do when verification fails

- **Report the failure plainly**, with the same command + actual output discipline used for
  success. Don't soften a failing result into "mostly working" or bury it after a paragraph of
  unrelated context.
- **Don't re-run the same command hoping for a different result** without changing something —
  if it's flaky, say so explicitly and investigate the flakiness rather than retrying silently
  until green.
- **Don't narrow the check to dodge the failure** (e.g., switching from the full test suite to
  just the file you touched). A narrower check is the user's choice: say what it would leave
  unchecked and ask. Shrinking scope to manufacture a pass is worse than reporting the original failure.
- **Fix or escalate, don't declare done anyway.** If the failure is out of scope for the current
  task (e.g., a pre-existing failing test unrelated to your change), name it explicitly as a
  known, pre-existing issue rather than silently ignoring it or claiming full success, and ask
  whether to fix it now or leave it.

## Before / after

**Before:** "I refactored the export service and updated the tests. This should handle the
edge cases correctly now." (No command was run. "Should" is doing all the work.)

**After:** "Ran `npm test -- noteExporter.test.ts`: `Tests: 5 passed, 5 total`, including the
new empty-notes-array case. Ran `npm run lint`: `0 problems`. Both criteria from the task
(tests pass, lint clean) are met — output above."

## Checklist before claiming done

- [ ] Success criteria were written down (even informally) before or during the work, not
      invented after the fact to match whatever happened.
- [ ] The exact verification command(s) were actually run in this session.
- [ ] The actual output is visible and quoted, not summarized from memory.
- [ ] The output was compared line-by-line against the criterion, including warnings or partial
      failures that a quick skim might miss.
- [ ] Any failing or skipped check is named explicitly, not omitted from the report.
- [ ] A claim to have read or reviewed every file of a set names the set and rests on each file
      opened this session; otherwise it names what was not read. Standing: **gate, with ccm-guard
      installed** — clause 8 of its Stop gate blocks the claim when a named file was never
      opened; a set described without paths is invisible to it.
- [ ] Any zero-result check used as evidence of absence was first shown to report at least one
      hit against a known-positive.
- [ ] If verification wasn't possible (e.g., no test harness exists), that limitation is stated
      plainly instead of substituting an assertion for evidence.

## Verification is proportional, not theatrical

This doesn't mean every one-line change needs a paragraph of ceremony — it means the *claim*
made should never exceed the *evidence* gathered. For a trivial fix, running the single
relevant test and quoting its result is enough. For a larger change, the criteria and commands
are correspondingly broader (full suite, lint, type-check, a manual smoke check). Scale the
rigor to the risk, but never skip straight to the conclusion.

## When to apply

Apply this once per piece of work, before saying it is done: the tests for what changed while
you work, then the full suite once at the end for anything larger than a trivial fix. That run also covers the handoff, the commit and the
PR while nothing has changed since; after a later edit, re-run what the edit could affect.
Treat "I verified it" as a claim that itself needs the command and output to back it up.
