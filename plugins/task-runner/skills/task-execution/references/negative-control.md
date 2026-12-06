# Negative control — run-time red-before-green

The inner loop accepts a card when its verify command exits 0. But a verify that passes
whether the code works or not proves nothing — the empty-suite-reports-PASS class of
false-green. Before a card flips to done, the negative control proves the verify actually
**discriminates** working code from broken code.

## The gate

After the card's verify passes and before the status flips, run:

```
"${CLAUDE_PLUGIN_ROOT}/scripts/negative-control.sh" --verify "<the card's exact verify>" \
  --target <impl-file> --auto --record-dir .cc-artifacts/task-runner/nc --card <cardId>
```

**`--record-dir` and `--card` are not optional.** They are what writes
`nc-pass-<cardId>.json`, and the completion gate refuses a clean stop when done cards
outnumber the records in `.cc-artifacts/task-runner/nc/` — so a control that RAN without them
counts as a control that never ran, and the run blocks having done nothing wrong. A
documented skip (`--skip "<reason>"`, same flags, a non-empty reason) writes
`nc-skip-<cardId>.json`, which counts the same, after filing the reduction
`coverage-nc-<cardId>` in the `reductions/` beside the record dir; when that write fails it
halts (exit 5) and writes neither. The closing report must name `nc-<cardId>` and why:
candor's gate refuses a clean stop that does not, and a PreToolUse hook notes the skip as it
is recorded. Never hand-write an `nc-skip` record: it counts as a control and files no
reduction. Pass the record dir as an ABSOLUTE path whenever the control runs against a copy
of the tree (`--root`, a track worktree): the gate reads the live repo's dir, not the copy's.

It works entirely in an isolated temp copy — the live working tree is never mutated. It
applies a targeted disabling of the feature under test, re-runs the verify there, and
requires the result to go RED **by a behavioural failure**, not a build, collection or import
error. Then it confirms the verify is GREEN on the un-mutated copy and discards the temp. A red no
runner signature matches (a plain `exit 1` with a diff) still passes, but its record says
`"signature":"unknown"` and the completion report must name `nc-<card>` and how the Verify failed
(0.66.0; candor's gate checks the name is there).

## Exit codes and loop handling

| Exit | Meaning | Inner-loop action |
|------|---------|-------------------|
| 0 | discriminating — red on the disabled feature (an assertion, or an unknown signature the report must name), green on the real one | record evidence, flip status to done |
| 2 | vacuous — verify stayed green even with the feature disabled | back into the SAME bounded 3-cycle loop: the verify has no teeth, sharpen it |
| 4 | invalid-control — the red was a build/collection/import error, not an assertion | back into the same loop: the mutation or verify is wrong, not the feature |
| 5 | isolation/restore failure | halt-with-evidence (do not flip; the gate could not run safely) |
| 3 | usage | fix the invocation |

**Branch on the EXIT CODE, not on stdout.** Exits 0/2/4 each echo their verdict word
(`discriminating` / `vacuous` / `invalid-control`) on stdout, but exits 5 and 3 print prose
to **stderr and leave stdout empty** — there is no `isolation-halt` token anywhere in the
script. A caller matching stdout for one falls through its halt branch instead of taking it.

A `vacuous` or `invalid-control` result consumes the card's existing 3-cycle budget — it does
NOT open a new loop. On the third failed cycle, halt the card as usual.

## Exemptions

- **Manual / visual verify lines** ("dialog renders centered") have no executable command to
  run red-then-green — skip the control, but the skip note MUST state WHY the line is
  **non-automatable** (what makes it a genuine human observation, not a dodged executable
  check), and that justification MUST be written into the run's status log so the skip is
  auditable. A manual/visual skip with no recorded why-non-automatable justification is not a
  valid skip: do not silently pass, and do not fabricate a control.
- **`--target` cannot be resolved** (the card names no single implementation file) — skip
  with a note and rely on the behavioral-gate + reviewer pass; record that the control was
  not applicable.

### Residual (named): the manual-skip justification is instruction-layer (Honest limitation law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

The why-non-automatable requirement above is enforced by instruction, not by a script.
That a skip is named in the closing report is gated (the `nc-<cardId>` reduction); that its
reason is true is not —
nothing mechanically rejects a manual/visual skip whose justification is missing or hollow.
A verify line self-classified "manual/visual" that in fact wraps a shell command, an
exit-code assertion, or a greppable expectation can still dodge this control; verify-teeth
flags that shape at author time, but the runtime skip stays an honor-system gate. This is a
known residual, recorded here so the status-log justification is the compensating audit trail
rather than a claimed hard block.

## Under ultra-goal (hands-off)

A `vacuous` result is NOT auto-taken. Under `Goal:`, a card that cannot pass the negative
control after its bounded budget **parks-and-stops** with evidence — the hands-off run does
not close a card whose verify has no teeth. An isolation failure (exit 5) always halts,
regardless of mode.
