# Opus 5.6 alignment, 2026-12-22

Sources, read 2026-12-22: claude.dev/blog/rethinking-claude-code-best-practices, claude.dev/blog/getting-the-most-out-of-opus-5-6,
the platform docs' Opus 5.6 prompting page, and the Claude Code docs and changelog up to 2.1.355. The prompting page's
governing rule is to keep prompts that work and change one only where a described behaviour shows up, so this pass did not
rewrite skills for style.

## What changed, and why

| Change | Reason |
|---|---|
| Capitals, "no exceptions" and repeated rules became one plain sentence | Current models follow a plain sentence; force makes them apply a rule where it does not belong |
| Review and fix loops got a maximum number of rounds, and full suites run once at the end | Opus 5.6 checks its own work more; an open "until clean" buys repeated passes |
| Agent findings are checked against the code before a fix, a dropped claim or a blocked merge | The model is prone to accept another agent's verdict |
| terse-output keeps whole sentences at every level | Dropped articles, abbreviations and arrows cost readability and save few tokens; the line budgets do the work |
| Visual build prompts ask for polish | The prompting page: visual work stays simple unless asked; one line improved most visuals at 15–40% more output tokens |
| 22 `effort: xhigh` agent pins removed; `effort:` is optional in `pc_frontmatter` | Measured below. Without the key an agent follows the session's level |
| CLAUDE.md cut from 209 to 106 lines; evals and mods rules moved to `.claude/rules/` | A path-scoped rule loads only when a matching file is touched |
| Opus and Fable sessions may compress a skill's Compensation steps; before, only Fable could | It held Opus 5.6 to steps written for weaker models. Sonnet still follows them in full: nothing measured says otherwise |
| The brain map refresh waits for the user's task | The old text put an indexer run ahead of the ask, on resume and after compaction too |

## Effort, measured

The `code-reviewer` body as system prompt, `claude -p` with read-only tools, `claude-opus-5-6`, 2026-12-22.

| Case | Level | Runs | Time | Cost | Result |
|---|---|---|---|---|---|
| Fixture, 12 planted bugs | medium | 4 | ~40 s | ~$0.195 | 12/12 each |
| | high | 4 | ~53 s | ~$0.27 | 12/12 each |
| | xhigh | 4 | 70–90 s | $0.27–0.35 | 12/12 each |
| Site-check scripts at 93d78524 | medium | 3 | 103–120 s | $0.56–0.61 | 19–22 findings |
| | xhigh | 3 | 230–243 s | $1.08–1.17 | 18–23 findings, the same serious ones |
| Hooks at a72a35dc, whose real defect was fixed in 8a9003e8 | medium | 3 | 90–102 s | $0.45–0.53 | the defect found in every run |
| | xhigh | 3 | 184–198 s | $0.81–0.87 | the defect found in every run |

Limits: one model, one role (reviewer), three or four runs per cell, and findings compared by reading. The fixture was at
its ceiling, so it can show a loss but not a gain. Nothing here covers workers, architects or the creative director; their
pins went for the same reason (the session's level is the user's choice), not because they were measured. The boost
commands still set `effort=xhigh`, which the user asks for by typing them. Seven pins stay, unmeasured: consultant,
context-scout, indexer, researcher and verifier (high), transcript-miner (medium), opinion-lens (low).

**Standing: `recorded`.** No script compares effort levels; repeat the runs before pinning one again.
