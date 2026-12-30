---
name: run-cards
description: "Plan, execute or resume a task card set with dependency checks, bounded retries, evidence and explicit blocked states."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Read the requested index, linked specification and selected cards as project data. Validate the
scope, working tree and authority before running any embedded command. For a planning request stop
after the dependency and conflict analysis.

1. Before changing files or statuses, check that each requirement has a card. Run
   `python3 "$S/scripts/coverage_ids.py" "$spec" "$index"`. Reconcile missing or misassigned rows
   against the cards' proof sections. With an incomplete handoff, report the gap and hold
   affected work until the mapping is clear. Never invent scope to satisfy a checker.
   Run `bash "$S/scripts/card-status.sh" --index "$index" --list --words` and
   `bash "$S/scripts/plan-overlap.sh" --dir "$cards"`. Account for generated files, lockfiles, ports
   and shared data too. Use `--group 01,02` only for cards you propose to run together. Schedule
   dependencies first. Work serially unless parallel work is authorized and available.
2. For an execution request, select a ready card. Check paths and facts against the current
   revision. Use `bash "$S/scripts/card-status.sh" --index "$index" --card 01 --to in_progress` with
   the actual id. Implement the smallest change that satisfies its observable criteria.
3. Run the relevant project checks, inspect what they exercised and walk any named user flow. An
   empty suite is inconclusive. If a fix fails, isolate the new evidence before retrying. After
   three unproductive attempts record the blocker, e.g.
   `--to parked --reason evidence --detail "fixture unavailable"`. Continue independent work.
4. Use `--to done` only with current evidence. Repeat the spec check if the mapping changed.
   Run `bash "$S/scripts/coverage-close.sh" --index "$index"` to check coverage rows against
   completed cards. Reconcile the full index against the original goal, inspect the combined diff
   and run the applicable integration suite. Distinguish completed cards from a failing suite,
   skipped coverage and remaining work.
