---
name: plan-cards
description: "Clarify a product idea, compare visual flows or turn requirements into a validated specification and executable task cards."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Resolve facts from the repo first. Ask together about the open choices, each with its options, and
keep asking until every one is answered or handed to you. Never fill one with a default. For a site,
landing page, app or design system ask taste and intent first: audience, the one message, references
liked and disliked, art medium and tools, voice, what done means, and look before plumbing. Ask
technical picks last. Open your first reply with one sentence restating the request and naming what
you inferred. Distinguish decisions the user made from choices they handed to you in their own words.
For visual choices show materially different approaches with the same content and compare a complete
path including an error or empty state. Use a local preview only when supported.

For a durable plan, use the project's requested location or `.cc-artifacts/taskmaster/`. Read
`references/cards.md` for the specification, index and card formats. Challenge the design with one
realistic counterexample, then map each numbered success criterion to behavior a fresh session could
verify. Order producers before consumers and specify the data contract at each boundary.

From the project root run the bundled lints with `bash "$S/scripts/<name>.sh"` and the indicated
arguments. They check structure, references, paths and obvious weak checks. Reconcile omissions
manually.

- `spec-ledger-lint --spec "$spec"`
- For each task, `card-shape-lint --card "$card"`, `card-paths-lint --card "$card"` and
  `verify-teeth-lint --card "$card"`.
- `card-set-lint --dir "$cards" --spec "$spec"` and `index-lint --index "$cards/00-INDEX.md"`.

Run `python3 "$S/scripts/coverage_ids.py" "$spec" "$cards/00-INDEX.md"` to catch missing, duplicate
or unknown criterion IDs and mismatches between coverage rows and proof references. Report what you
picked for each choice handed to you and the sequence ready for execution. Keep a planning-only
request at the plan stage.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [cards](references/cards.md)
- [agent tags](skills/task-cards/references/agent-tags.md)
