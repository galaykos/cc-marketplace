---
paths:
  - "plugins/*/evals/**"
  - "scripts/eval-cases.sh"
---

# Plugin evals

`claude plugin eval` reads `evals/<case>/case.yaml`, or `evals/<case>/prompt.md` + `graders/*.md`, or
both, plus an optional `scaffold.sh`. `scripts/eval-cases.sh` gates the `case.yaml` schema and each
grader's `type:`. Nothing runs evals in CI. A design doc parked under `evals/` breaks the doc-location
rule and no script can tell it from a grader.

- **A case whose control arm passes cannot measure the skill.** It catches the plugin breaking something
  and can never show it helping. Run `--ablation with-without` for the control arm (the default when a
  plugin resolves; no shipped `case.yaml` sets it) and say which kind of case you wrote.
- **Three runs cannot separate a regression from a flake.** State the run count and the vote spread with
  any delta, or do not state the delta.
- **Score without cost is half a result.** Report agent cost per arm (`costUsd - judgeCostUsd`, subagents
  included) beside any pass count. A plugin that costs more at an equal score is a finding.

Measured runs: the 2026-12-09 and 2026-12-10 amendments in
`rationale/marketplace-endgame-review-2026-09-14.md` §8 wave D, not the table above them.
