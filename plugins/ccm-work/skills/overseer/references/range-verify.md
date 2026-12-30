# Range verification — `Verify: range` in the index

Every milestone brief carries a literal `Verify: range` line (`dispatch-prompts.md` § Brief), so
every taskmaster run overseer starts verifies the range once instead of per card. ccm-work's
task-cards copies the line into the index; on any other index `/ccm-work:run` asks the user, range or
per card. The user hears of it in the rigour question (`dispatch-prompts.md` § Rigour): every profile
reviews the milestone once as a whole.

The procedure, per card and at close, is ccm-work's: its `task-execution` skill,
`references/range-verification.md`. It is not restated here, so the two cannot drift.

Overseer's part: `program.sh dispatch check --kind brief` refuses a brief without the line
(**gate when run**); `accept` and `ccm-work:finish` reuse the run's suite receipt while it is
fresh (**agent-graded**).
