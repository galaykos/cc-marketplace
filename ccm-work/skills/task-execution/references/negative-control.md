# Negative control — run-time red-before-green

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

The inner loop accepts a card when its verify command exits 0. But a verify that passes
whether the code works or not proves nothing — the empty-suite-reports-PASS class of
false-green. Before a card flips to done, the negative control proves the verify actually
**discriminates** working code from broken code.

## The gate

After the card's verify passes and before the status flips, run:

```
"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/negative-control.sh" --verify "<the card's exact verify>" \
  --target <impl-file> --auto --record-dir .cc-artifacts/task-runner/nc --card <cardId>
```

`--auto` makes the first of eight edits that changes the file: a `true`, `false` or whole-number return,
`===`, `==`, `!=`, `>=`, `<=`. A target with none of them exits 5, "`--auto` found no feature-disabling
edit". That is not a halt: run it again with `--mutate '<sed expression>'` in place of `--auto`, one edit
that switches the feature off, such as `--mutate 's/return a+b/return a-b/'`.

**`--record-dir` and `--card` are not optional.** They are what writes
`nc-pass-<cardId>.json`, and the completion gate refuses a clean stop when done cards
outnumber the records in `.cc-artifacts/task-runner/nc/` — so a control that RAN without them
counts as a control that never ran, and the run blocks having done nothing wrong. A
skip the user agreed to (`--skip "<reason>"`, same flags, a non-empty reason) writes
`nc-skip-<cardId>.json`, which counts the same, after filing the reduction
`coverage-nc-<cardId>` in the `reductions/` beside the record dir; when that write fails it
halts (exit 5) and writes neither. The closing report must name `nc-<cardId>` and why:
ccm-guard's gate refuses a clean stop that does not, and a PreToolUse hook notes the skip as it
is recorded. Never hand-write an `nc-skip` record: it counts as a control and files no
reduction. Pass the record dir as an ABSOLUTE path whenever the control runs against a copy
of the tree (`--root`, a track worktree): the gate reads the live repo's dir, not the copy's.

It works entirely in an isolated temp copy — the live working tree is never mutated. It
applies a targeted disabling of the feature under test, re-runs the verify there, and
requires the result to go RED **by a behavioural failure**, not a build, collection or import
error. Then it confirms the verify is GREEN on the un-mutated copy and discards the temp. A red no
runner signature matches (a plain `exit 1` with a diff) still passes, but its record says
`"signature":"unknown"` and the completion report must name `nc-<card>` and how the Verify failed
(ccm-guard's gate checks the name is there).

## Exit codes and loop handling

| Exit | Meaning | Inner-loop action |
|------|---------|-------------------|
| 0 | discriminating — red on the disabled feature (an assertion, or an unknown signature the report must name), green on the real one | record evidence, flip status to done |
| 2 | vacuous — verify stayed green even with the feature disabled | back into the SAME bounded 3-cycle loop: the verify has no teeth, sharpen it |
| 4 | invalid-control — the red was a build/collection/import error, not an assertion | back into the same loop: the mutation or verify is wrong, not the feature |
| 5 | `--auto` found no edit; or the baseline is red in the copy, or the isolation failed | the first: run again with `--mutate`. The others: halt-with-evidence (do not flip; the gate could not run safely) |
| 3 | usage | fix the invocation |

**Branch on the EXIT CODE, not on stdout.** Exits 0/2/4 each echo their verdict word
(`discriminating` / `vacuous` / `invalid-control`) on stdout, but exits 5 and 3 print prose
to **stderr and leave stdout empty** — there is no `isolation-halt` token anywhere in the
script. A caller matching stdout for one falls through its halt branch instead of taking it.

A `vacuous` or `invalid-control` result consumes the card's existing 3-cycle budget — it does
NOT open a new loop. On the third failed cycle, halt the card as usual.

## Exemptions

A control that cannot run is skipped only on the user's yes. The review-mode question names the cards
this holds for, and picking per card settles them (`run-start.md` § Review mode); one found later is a
question like any other: skip the control (the card closes, nothing shows its check can fail) or change
the check so that it can run (more work, and proof). Hands-off: skip and log. The cases:

- **Manual / visual verify lines** ("dialog renders centered") have no executable command to
  run red-then-green — skip the control with `--skip "<reason>"` and the same `--record-dir`
  and `--card`, the reason stating WHY the line is **non-automatable** (what makes it a genuine
  human observation, not a dodged executable check). A skip with no such reason is not a valid
  skip: do not fabricate a control.
- **`--target` cannot be resolved** (the card names no single implementation file) — skip
  the same way, `--skip "control-not-applicable: <why>"`, and rely on the behavioral-gate +
  reviewer pass.
- **The verify runs outside the copy** (`docker exec`, `docker compose exec`, `sail`, a served URL): it
  never sees the mutated file, so `vacuous` says nothing about the test. Skip the same way,
  `--skip "control-not-applicable: the suite runs in <container>, not in the copy"`, and leave the
  verify as it is.

### Residual (named): the manual-skip justification is instruction-layer (Honest limitation law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

The why-non-automatable requirement above is enforced by instruction, not by a script.
That a skip is named in the closing report is gated (the `nc-<cardId>` reduction); that its
reason is true is not —
nothing mechanically rejects a manual/visual skip whose justification is missing or hollow.
A verify line self-classified "manual/visual" that in fact wraps a shell command, an
exit-code assertion, or a greppable expectation can still dodge this control; verify-teeth
flags that shape at author time, but the runtime skip stays an honor-system gate. This is a
known residual, recorded here so the `--skip` reason, which the closing report names, is the compensating audit trail
rather than a claimed hard block.

## Under ultra-goal (hands-off)

A `vacuous` result is NOT auto-taken. In a hands-off run, a card that cannot pass the negative
control after its bounded budget **parks-and-stops** with evidence — the hands-off run does
not close a card whose verify has no teeth. An isolation failure (exit 5) always halts,
regardless of mode.
