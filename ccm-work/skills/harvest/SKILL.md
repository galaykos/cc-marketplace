---
name: harvest
description: Use when /ccm-work:harvest runs or the user asks what keeps going wrong across PAST sessions. Recurring friction in session and subagent transcripts (corrections repeated, chores redone, fixes abandoned twice) is proposed as CLAUDE.md rules, memory entries and skill ideas on approval.
---

Deep mining happens here, on demand: the SessionEnd hook only collects cheap
stats, a script ranks the candidates, and every FINDING is read out of a
transcript. Nothing is written without an explicit user pick.

## Select

Run the selector; do not rank or parse the ledger by hand:

    bash "${CLAUDE_PLUGIN_ROOT}/parts/hindsight/scripts/select.sh" [--top N|all] [--since DAYS] [--all-projects]

- `$ARGUMENTS` maps straight on: a number or `all` is `--top` (default 5);
  "last week" or "since the 1st" is `--since <days>`.
- It prints one TSV row per unmined transcript — `score kind agent_type ts_end
  transcript` — ledger rows first by `3 × friction_events + 2 × errors + turns`,
  then transcripts the hook never recorded (`score` is `-`), newest first. A
  resumed session is one row, and a forked session folds into the copy that
  ranks highest, so each row is a distinct conversation. A transcript the host already deleted is dropped
  and counted on stderr; carry that count into the report.
- `kind` is `session` or `agent`. An agent row is a subagent transcript, and
  `agent_type` is the spawned name, e.g. `ccm-code:code-reviewer`.
- **Current project by default.** Pass `--all-projects` only when the user asks
  for every project in so many words: it reads other repositories' session
  history. Standing: recorded — the flag is the only thing between the two.

Data, for reference: the ledger is `$HOME/.claude/hindsight/<slug>/ledger.jsonl`,
transcripts are `${CLAUDE_CONFIG_DIR:-~/.claude}/projects/<slug>/*.jsonl` (the active profile's) and
`<session_id>/subagents/agent-*.jsonl`; `<slug>` is the absolute cwd with every
non-alphanumeric character replaced by `-`. The host deletes transcripts after
`cleanupPeriodDays` (default 30), so a harvest older than that has nothing to read.

## Fan out

Before dispatching, tell the user in one line that the miners read transcripts under
the active profile's `projects/` folder (`~/.claude/projects/` unless `CLAUDE_CONFIG_DIR` names
another), outside this project, so a read may raise a permission prompt or be denied, and
suggest `/add-dir` on that folder's `<slug>` (the folder itself with `--all-projects`) to make
those files readable without one.

Dispatch one `ccm-work:transcript-miner` agent (`subagent_type`) per selected row, in parallel, in waves
of at most 20 to a message, less any subagent this session already has running. Twenty fits the host's limit on
subagents running at once in a session on every version: 64 from CLI 2.1.349 (32 with 4 GB of memory or less), 20
before it (code.claude.com/docs/en/sub-agents § Concurrent subagent limit; `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`
moves it). Send the next wave once the last has returned. A launch
refused with `Concurrent subagent limit reached` mined nothing and is no miner failure: that row goes into the
next wave, never retried within the same one. Each miner is read-only and returns compressed findings:
corrections the user gave, repeated chores, failed fix attempts, and the context
around friction events. Pass each agent its transcript path and the row's
`kind` — never load raw transcripts into the main context. For an agent row,
also pass `agent_type` and say it is a subagent transcript: its "user" turns are
the orchestrator's dispatch prompt, so a correction there is a re-dispatch, not
a human redirect. A miner failing on one transcript does not abort the harvest;
record the failure and continue.

## Synthesize

- Dedupe and cluster findings across sessions: the same correction
  phrased differently, the same chore repeated, the same fix attempted
  and abandoned twice — each cluster keeps its source session ids.
- Recurrence gate: propose a CLAUDE.md rule or a skill/plugin idea only
  when the cluster has evidence from ≥2 distinct sessions. A single-session
  pattern is listed under the report's digest as a candidate, not proposed.
- Existing-coverage check, before any proposal reaches the report: grep
  the project's CLAUDE.md, the installed skills' descriptions, and the brain map
  (`.cc-artifacts/brain/`; older projects `brain/`) when it exists for the rule the
  candidate states — and, for a fixed pattern, the lint config and CI workflows for a
  check that already enforces it.
  Already covered → report it as a routing or
  compliance gap ("the rule exists at X and was not followed"), never as
  a new rule — the approving user otherwise sees evidence FOR the rule
  and no evidence it already exists, which is how duplicates accumulate.
  A gap seen in two or more sessions whose signal is mechanical also goes to the check
  destination under Apply gate: prose that already failed twice is the case for a check.
- Supersede check, the same grep by TOPIC, not only by wording: when the cluster
  contradicts a line already written — a CLAUDE.md rule, a memory entry, a brain note,
  an `anti-patterns.md` warning the user has since reversed or the code has outgrown —
  the proposal is a **replacement** of that line, old and new both quoted, or its
  removal when nothing takes its place. Never append the opposite beside it: two
  entries that disagree leave the next session to pick one. The recurrence gate
  applies; one reversal is a candidate. Standing: agent-graded — no script compares a
  proposal with what is already written.

## Report

Produce exactly four sections:

1. **Friction stats digest** — transcripts mined (full vs sampled, from each miner's
   `coverage` line), top friction contexts,
   single-session candidates, plus any dropped or failed transcripts. When agent
   rows were mined, add a per-`agent_type` line (rows, findings) — attribution
   of WHERE friction landed, not proof of what caused it.
2. **CLAUDE.md rule and check candidates** — one proposed rule line each,
   or the proposed check for a fixed pattern (apply gate, Rules), backed
   by evidence quotes from ≥2 sessions with session ids.
3. **Skill/plugin ideas and defects** — recurring chores or missing capabilities
   worth capturing, each with its cross-session evidence. When a cluster's
   evidence comes from agent rows whose `agent_type` carries a `plugin:`
   prefix, or from a session where a named plugin's hook or skill was active,
   name the artifact (`<plugin>/agents/<name>.md`, the hook, the skill) and
   file it as a **defect** against it, not as a new idea — and tier the
   evidence: *defect* (the artifact's own rule or tool was active and failed; a
   transcript quote is enough), *recurrence* (≥2 sessions; a proposal, with
   the control arm still owed). A change to a shipped plugin is not an
   improvement until an eval case built from the friction — prompt = the
   request, grader = the correction — fails without the artifact and passes
   with it.
4. **Failed-approach warnings** — approaches tried and abandoned, with
   what worked instead when the transcripts show it.

Show the report inline AND save a copy to
`$HOME/.claude/hindsight/<slug>/reports/YYYY-MM-DD.md` (today's date,
creating the directory if needed; a same-day re-harvest overwrites the
file). Reports are machine-local, beside the ledger — never in the project.

## Apply gate

Ask via AskUserQuestion with multiSelect, one question per non-empty
category, each proposal a separate option and every question carrying a
"Skip this category" option. A question holds four options, so a category offers its top
three by distinct-session count; the rest are listed in the report as candidates. Headless
(no AskUserQuestion): apply nothing, say the proposals are in the saved report, and skip Mark
mined, so the next interactive harvest offers the same transcripts again. On approval only:

- A replacement (Synthesize, supersede check) edits the line where it stands — in
  CLAUDE.md, the memory file, the brain note — and its option label starts `replaces:`.
  In a memory file it rewrites the frontmatter `description` and the `MEMORY.md` pointer
  line with the entry: the index is what every session loads, and a pointer still stating
  the old rule is the second entry that disagrees. A removal deletes the memory file and
  its `MEMORY.md` pointer together. An entry
  holds what cannot be looked up again: when the fact already lives in a tracked file,
  an issue or a PR, write the pointer (path, id, URL) and why it matters, never a copy
  that goes stale beside its source.
- Rules → **four destinations, and the pick names which.** A rule that binds the
  REPO — a convention, a command to run, a constraint any contributor inherits —
  is appended to the project's CLAUDE.md, where it is committed and reviewed in a
  PR. A rule that binds how THIS USER wants to be worked with — a correction they
  gave, an approach they confirmed — belongs in Claude Code's own memory instead:
  one file under `${CLAUDE_CONFIG_DIR:-~/.claude}/projects/<slug>/memory/` with `metadata.type:
  feedback`, the fact followed by its **Why:** and **How to apply:** lines, plus a
  one-line pointer appended to that directory's `MEMORY.md` index. It is
  machine-local and personal, so committing it to a shared CLAUDE.md would impose
  one person's preference on the team. A finding that describes the CODEBASE —
  where something lives, a trap in one specific module, a choice that was
  settled — is neither a rule nor a preference: when the ccm-work plugin's map exists
  (`.cc-artifacts/brain/INDEX.md`), offer it as a **brain note**, one bullet appended under a
  `## Notes` heading in the `.cc-artifacts/brain/<area>.md` whose `## Files` lists the module
  (`decisions.md` there for a settled choice; the area's `INDEX.md` line names it
  when unsure). A map from before 2026-11-14 is in `brain/`: when `.cc-artifacts/brain/`
  does not exist, copy it over once first and never touch `brain/`:
  `mkdir -p .cc-artifacts/brain && cp -Rp brain/. .cc-artifacts/brain/`. The note is
  shared exactly as far as the map is; the indexer carries `## Notes` over verbatim, so
  tell the user no `/brain index` is needed after a note. When the correction is
  mechanical — the same call, import or path every time — prose asks the model to
  remember what a machine can refuse: propose the **check** instead, in the tool the repo already runs (its linter, its pre-commit
  hooks, its CI). When the existing-coverage check found that check configured
  but never invoked, wiring it is the proposal. On a pick, print the exact
  change — file and lines — for the user to apply, and write nothing. Standing:
  recorded — no script tells a fixed pattern from a judgement call. Offer the
  destination as part of the
  option's label; when the memory directory or the brain map is not present,
  fall back to CLAUDE.md and say that is what happened. The recurrence gate
  applies to all four alike.
- Ideas → write each pick as a one-paragraph brief in the harvest output, ready to paste as a
  prompt: what to create and where (a skill at `.claude/skills/<name>/SKILL.md`, a subagent at
  `.claude/agents/<name>.md`, a hook in `.claude/settings.json`; a plugin only when several
  projects need it), when it should fire, what it does, and the evidence behind it. Create
  nothing from here. When the project has a scaffold command of its own for that kind (look in
  `.claude/skills/` and `.claude/commands/`), name it as something the user can type.
- Warnings → write picks to `<project>/.cc-artifacts/hindsight/anti-patterns.md` — the
  ONE project-tree file this plugin writes, and only on an explicit pick. Before
  2026-11-14 it was `.claude/hindsight/anti-patterns.md`: when `.cc-artifacts/hindsight/`
  does not exist and `.claude/hindsight/` does, copy it over once first and never touch
  the old file:
  `mkdir -p .cc-artifacts/hindsight && cp -Rp .claude/hindsight/. .cc-artifacts/hindsight/`.
  `.cc-artifacts/` is meant to be gitignored, so the file stays on this machine unless
  the team tracks `.cc-artifacts/hindsight/`; say so beside the pointer. Everything else stays machine-local. Then propose exactly ONE pointer line
  for CLAUDE.md referencing that file (or replacing one that still names
  `.claude/hindsight/`) — the pointer is itself an option, never auto-added.

Nothing is written without an explicit pick; declining every option is
a valid outcome and still counts as a completed harvest.

## Mark mined

After the report is shown, mark every transcript a miner read, including the
ones whose findings were all declined:

    bash "${CLAUDE_PLUGIN_ROOT}/parts/hindsight/scripts/select.sh" --mark <transcript> [<transcript> ...]

It sets `"mined": true` on every ledger row for that transcript and its forks, and
adds a row for one the hook never recorded, so the next harvest does not offer it again.
Do not edit the ledger by hand. A transcript whose miner failed, or reported `denied:`,
stays unmarked: a denied read mined nothing.

## Boundaries

Never edits application code: outputs are CLAUDE.md lines (added, replaced or removed
on a pick), `feedback` memory
files under `${CLAUDE_CONFIG_DIR:-~/.claude}/projects/<slug>/memory/`, brain notes under `.cc-artifacts/brain/`
(only when the ccm-work plugin's map exists), files under
`$HOME/.claude/hindsight/<slug>/`, the project's `.cc-artifacts/hindsight/anti-patterns.md`
(and the one-time copies above), and the briefs above, which are text in the report. Never writes a lint config, pre-commit hook or CI
file: a proposed check is printed for the user to apply. No auto-apply — every write
passes the apply gate above. Whether an applied rule helped is not measured here:
that takes an eval with a control arm, not a before-and-after count. Transcript
JSONL is officially unstable: skip malformed lines, tolerate missing fields, never
hard-fail on format drift.
