# approaches hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the files named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-approaches.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/approaches/hooks/compact-recovery.sh

### Header

```text
Absolute-path shebang (not `/usr/bin/env bash`): the fail-open guarantee must
hold even under a stripped/broken PATH.

SessionStart, matcher `compact` ONLY. Re-asserts the deliberation marker after a
compaction has taken the decision out of the model's context.

WHY THIS HOOK EXISTS. approach-deliberation's own SKILL.md says, under "Double-run
guard", "Check the MARKER, never memory" — a heading citation, not a line number,
because the line number here was 4 rows stale by 2026-09-15. The marker is
`.claude/approaches/deliberated.json` and
it survives compaction perfectly well. What does NOT survive is the model's
knowledge that a deliberation happened at all, so it never thinks to look. The
documented failure is a compacted session re-litigating a shape that was already
decided: the marker was on disk the whole time and nothing pointed at it.

WHY SessionStart AND NOT PreCompact. PreCompact is the intuitive choice and it
does not work: Claude Code writes PreCompact stdout to the debug log and never
adds it to the model's context. The documented exceptions are UserPromptSubmit,
UserPromptExpansion, SessionStart and PostModelSwitch. SessionStart is also the
event that carries a `compact` source, so it is both the only channel that
reaches the model and the only one that knows a compaction just happened.

WHY IT COSTS NOTHING IN THE COMMON CASE. The matcher is `compact`, so this is
silent on startup, resume, clear and fork. A session that never compacts never
pays. A session that compacts pays ~40 tokens once per compaction — set against
re-running a four-persona blind panel, which is what it prevents.

LIMITATION (honest scope):
  - Advisory. SessionStart stdout informs a turn; it cannot block one. If the
    model re-deliberates anyway, nothing here stops it.
  - It re-asserts THAT a decision exists and which task it was for. It does not
    restore the REASONING — the alternatives weighed, the kill-trigger. Those
    live in the transcript the compaction just summarized, and no hook can pull
    them back.
  - It cannot tell whether the marker's task is still the task in hand. A marker
    from an abandoned task is announced exactly like a live one for as long as it
    is inside the TTL below; the skill's own staleness rules still apply. What the
    TTL removes is only the UNBOUNDED case — a marker with no writer left alive
    announcing a decision forever, because nothing but this hook ever read it and
    nothing at all ever deleted it (AR 11, 2026-09-22).
  - Marker-shaped only. A deliberation that ran and never wrote the marker is
    invisible here, the same blind spot the skill already carries.

WHERE IT LOOKS: the project root (state-root block below), not the payload cwd. The
cwd follows the model's `cd` (finding 2, rationale/2026-09-25-session-plugin-usage-
review.md), so a compaction after `cd app/Models` looked for the marker in
app/Models/.claude/ and announced nothing. The message names the absolute path it
found, for the same reason.
```

### The source check

```text
Belt and braces: the hooks.json matcher already scopes this to compaction, but
a hand-edited settings.json could wire it without one.
```

### The TTL

```text
TTL, mtime, 120 minutes — the same number and the same mechanism as the shared
phase sentinel (templates/blocks/phase-guard.md, cc_phase_ttl_min), deliberately,
because the two files have the same shape of problem: prose writes them, nothing
deletes them, and a silent reader that trusts a dead one has no remedy. mtime, not
a timestamp field: portable shell cannot parse ISO-8601, and the file is rewritten
whenever a new deliberation lands, so mtime IS the decision's age.

Past the TTL: IGNORE and DELETE. Deleting is the point — leaving it would re-run
this find on every compaction of every future session for a decision nobody can
still act on. Expiring early degrades to today's pre-hook behaviour (the model
re-deliberates, which is a cost in tokens); expiring late re-asserts a decision the
session has moved past, which is a cost in WRONG WORK. The two are not symmetric,
so this errs toward forgetting.
```

## plugins/approaches/scripts/brief-lint.sh

### Header

```text
brief-lint.sh — leaning detector for a consult brief.
Usage: brief-lint.sh [file]   (reads stdin when no file is given)

The blind rule (skills/consult/SKILL.md) says the brief must carry facts, not
the session's conclusion. The session composing the brief is the party with
the anchor, so the rule was self-policed; this lint is the mechanical part.
Exit 0: no leaning phrasing found. Exit 1: offending lines listed.

Residual (honest limitation): this catches conclusion PHRASING, not smuggled
conclusions. "The cache layer, which is broken, is at path X" passes the lint
and still leans. A clean lint is necessary, never sufficient — reread the
brief for framing before dispatch.
```

## plugins/approaches/scripts/mark-deliberated.sh

Added 2026-11-07 (Process track, item A4 of `rationale/plugin-landscape-comparison-2026-10-31.md`). The marker had three
prose writers (this plugin's skill, taskmaster's grill and brainstorm) and two readers (`hooks/compact-recovery.sh`,
brain's indexer); a hand-written marker with a quote or a missing `at` read as no marker, silently. The script is the
writer phase-sentinel.sh is for taskmaster's sentinel: it validates the slug, writes through `jq -n` so the JSON always
parses, and resolves the project root with the shared state-root block, as the hook does. The 120-minute expiry in
`check` matches compact-recovery's TTL. Not done: taskmaster's grill and brainstorm still tell the model to write the
marker by hand. taskmaster's skills corpus sits 29 bytes under its cap, so pointing them at the script waits for cuts
there. Brain's indexer reads only `task`, `by` and `at`; it ignores the new optional fields until its agent file names them.

Exit 4 (2026-12-19, 0.14.9, review R6): exit 3 meant a bad slug or flag and also no jq, no project root and an unwritable
marker, while the skill read 3 as "fix the slug". The environment failures now exit 4 and the skill says the guard is off
there. `mark-deliberated.test.sh` runs `check` with PATH holding no jq; it fails with the jq line switched back to exit 3.

## plugins/approaches/ prompt sweep 2026-12-19

Every command, agent, skill and reference under the plugin was read for faults a model trips on (0.14.9). Why each change:

- **Headless.** The skill and both deliberation commands ended in an AskUserQuestion whose only way out was `CC_AUTOPROCEED` or a goal run. Under `-p` the question cannot be asked and nothing said what to print. `CC_AUTOPROCEED` is a user convention (root CHANGELOG, added with the ask) that no script reads, so the model now checks it with `printenv`.
- **One question.** `/approaches:compare` asked the skill's step-4 approval and then its own hand-off offer: two questions for one decision.
- **The panel reference.** `/approaches:opinions` said `references/blind-panel.md` was in context once the skill loaded. A Skill load brings the body; the reference is a separate Read.
- **The lens sketch.** blind-panel.md's `ungrounded` verdict keys on a take naming a file it read; the lens's return format never asked for one.
- **The slug.** The kebab-case rule and exit 3 lived only in `mark-deliberated.sh`. "Add CSV export" drew exit 3, which a model could read as "no marker".
- **L5 of the 2026-12-18 open findings.** 0.14.8's gate claim: `scripts/smoke/hook-guard-tests.sh` has one Create PR case, on taskmaster's remind.sh, and none on this plugin's.

Standing of the prose: recorded. No harness was added: a text pin per sentence would test the wording, not the model.

Review R6 (2026-12-19): the headless stop conflicted with taskmaster's headless path. The grill and brainstorm hand their
approach step to this skill, so `claude -p "/taskmaster:task …"` with approaches installed stopped before the spec. Inside a
taskmaster round the pick now goes back as an ASSUMED row, which the grill's headless fallback lists for a veto; only a
standalone headless round stops. taskmaster's `index-grammar.test.sh` pins the sentence, since it protects that pipeline.
rollout-planning named "sql and mariadb skills"; the real names are written as `database:<skill>` tokens, which
`pc_handoff_refs` resolves (a misspelled one printed `handoff … database:sql-best-practice`, rc=1). The consult skill's
`/advisor` dates were re-checked against the changelog: 2.1.117 carries "Advisor Tool (experimental): dialog now carries an
"experimental" label", 2.1.300 "Added `/advisor` on Claude Platform on AWS". They hold.

## plugins/approaches/skills/approach-deliberation/references/blind-panel.md

### Citations checked (2026-12-19)

Both arXiv citations in Synthesis step 1 were read back from the arXiv API (`export.arxiv.org/api/query?id_list=2605.29800,2506.07962`) on 2026-12-19, and both hold as cited; nothing changed.

- 2605.29800: "Nine Judges, Two Effective Votes: Correlated Errors Undermine LLM Evaluation Panels", Guneet Kohli, submitted 2026-05-28, no venue (a preprint). The abstract: 9 frontier LLMs from 7 model families on three natural language inference datasets carry about 2 independent votes' worth of information. The text's "one preprint (NLI tasks), nine judges from seven families … about two votes' worth" matches.
- 2506.07962: "Correlated Errors in Large Language Models", Elliot Kim, Avi Garg, Kenny Peng, Nikhil Garg, submitted 2025-06-09, arXiv comment "Accepted to ICML 2025". The abstract: errors correlate substantially, and larger, more accurate models have highly correlated errors even across distinct architectures and providers. The text's "errors correlate across providers, more so for stronger models (Kim et al., ICML 2025)" matches.

## plugins/approaches/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. `/approaches:compare` and `/approaches:opinions` share `change-shape-deliberation` with the skill and are blessed as a pair: they are the skill's two mechanisms, and its `deliberated.json` marker stops the second from running for a task the first decided. rollout planning sits at `ship`, pattern selection at `decide`. The comment above the skill's row said no co-fire blessing was needed or present, from before these rows; it now points at the blessing (review R6).
