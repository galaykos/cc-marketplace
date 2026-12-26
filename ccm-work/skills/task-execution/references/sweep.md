# Sweep — `/ccm-work:run --sweep`

An at-scale mechanical change (a codemod, a rename, "replace every X with Y") rather than a task list, bounded by a
residual gate instead of a card count. Scripts and pages below are this plugin's; Read expands no variables, so
`${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SESSION_ID}` here mean the plugin root and session id `commands/run.md` names.

1. FREEZE the target set before editing anything —
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/sweep-residual.sh" --freeze --id <id> --pattern <ere>`.
   Enumerate in FOUR passes, not one: the direct form; the aliased, re-exported or
   barrel form; the dynamic or string-constructed reference; and non-code carriers
   (config, CI yaml, docs, fixtures, i18n keys). What one grep misses is invisible
   to the gate too, so the passes are the work, not ceremony. Then show the user the files each
   pass found and ask which passes the change covers, unless the request said so, together with the
   branch question when HEAD is on the default branch (`run-start.md` § Ask first). No answer:
   edit nothing. Record each file of a left-out pass at once, with the `--allow` call of step 4 and
   the user's answer as the reason, spelled as in `frozen_files` of
   `.cc-artifacts/task-runner/sweep-<id>.json` (`./docs/a.md`). `--allow` covers the whole file: one that
   also holds occurrences you change is recorded after those are done.
2. Execute in COMMITTED BATCHES through the ordinary inner loop, one commit per
   batch, so every step is bisectable and a bad batch reverts alone.
3. MEASURE after each batch: `--measure --id <id>`. Exit 2 = residual survives,
   4 = the target set moved (a file carrying the pattern appeared after the freeze
   — re-freeze deliberately, never edit the state file), 5 = cannot measure. The
   residual must strictly DECREASE batch over batch; a batch that does not move it
   is a batch that edited the wrong thing.
4. FINISH at zero. A file recorded in step 1 is settled: do not ask again. Any other occurrence you
   think should stay is the user's call: show it, say what
   changing it breaks and what leaving it costs, and on their yes record it with
   `--allow --id <id> --file <path> --reason "<why it stays>"`. A survivor with no
   written reason is not allowed — that is the difference between an allowlist and
   a suppression comment.

## Why the gate exists

Handed twelve occurrences where three sit behind an aliased
import and one is built at runtime, the honest failure is not knowledge. It is that
nothing re-runs the enumeration after the edits, so a green suite over the paths
that HAVE tests reads as a finished migration. Batches are disjoint by
construction, so they are exactly what `--tracks` already consumes.
