---
description: Run a deep, multi-source, fact-checked research pass — writes a cited report to .cc-artifacts/ultra-deep-research/<topic>-<date>.md; --ultra forces the Workflow loop-until-dry engine, --standard the portable path.
argument-hint: <topic or question> [--ultra|--standard]
---

Invoke the `ultra-deep-research` skill from this plugin and research `$ARGUMENTS`
under its loop, which owns the method, every threshold and the report shape. **If
`$ARGUMENTS` is empty, ask what to research first** — never infer a topic from the
surrounding conversation; headless, print `usage: /ccm-work:research <topic> [--ultra|--standard]`
and stop. The steps below are the only things this command decides;
the loop itself lives in the skill and is not restated here.

1. **Resolve depth.** `--ultra` forces the Workflow
   `loop-until-dry` engine with multi-vote refutation panels; `--standard` forces the
   portable parallel-Agent fan-out; the literal phrase `ultra-deep-research` anywhere
   in the topic also forces ultra. With no flag, ask once via AskUserQuestion:
   standard — one pass and one refuter per claim, fewer agents and tokens / ultra — several rounds and
   three refuters per claim, slower and several times the cost. Recommend ultra for an ask that is
   contested, high-stakes, or hangs on "the latest", else standard, and say why. No answer or nobody
   there: print the command with each flag and stop.
2. **Carry the caller's constraints into every shard prompt** — region, timeframe,
   language, jurisdiction. The skill makes this the orchestrator's job because no agent
   file can know them. If the topic is too broad to research well, or a term has two
   meanings, ask 2–3 narrowing questions before fanning out, each with its options; no answer or
   nobody there: print them and stop.
3. **Take the local-corpus fork when it applies.** One authoritative document rather
   than a web-distributed question → the skill's coverage engine, not its corroboration
   loop.
4. **Run the loop as written**, the skill's verdict lint and demotion rules included.
5. **Print the report inline, then report the path** it was written to.

Do not fabricate sources, dates, or figures. An explicit "not found" beats a guess.
