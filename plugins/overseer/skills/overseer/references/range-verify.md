# Range verification — `Verify: range` in the index

Every milestone brief carries a literal `Verify: range` line (`dispatch-prompts.md` § Brief), so
every taskmaster run overseer starts verifies the range once instead of per card. taskmaster's
task-cards copies the line into the index; `/task-runner:run` writes it itself on a run of 8 or
more cards, when the user picks range review or, under `Goal:`, without asking. An index without
the line is a per-card run.

The procedure, per card and at close, is task-runner's: its `task-execution` skill,
`references/range-verification.md`. It is not restated here, so the two cannot drift.

Overseer's part: `program.sh dispatch check --kind brief` refuses a brief without the line
(**gate when run**); `accept` and `git-workflow:finish` reuse the run's suite receipt while it is
fresh (**agent-graded**).
