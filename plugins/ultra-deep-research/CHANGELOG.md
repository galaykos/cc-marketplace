# Changelog

All notable changes to the ultra-deep-research plugin. Entries start at 0.6.0, when
this file was created; earlier releases have no entries rather than invented ones.
The verdict lint referenced below landed in 0.5.0, before that.

## 0.9.6 — 2026-12-22

- A refutation is checked against the researcher's quote before a claim is dropped; one that misread its source leaves the claim unconfirmed. Standing: agent-graded.
- The skill names the built-in `/deep-research` and what this plugin adds to it. Standing: recorded.

## 0.9.5 — 2026-12-19

- **A claim no second source backs lands `unconfirmed`, not `contested`.** The verifier was told to answer `contested` when it found no independent corroboration, "landing `unconfirmed`", while the 3-vote panel and the report template read `contested` as real disagreement, so such a claim reached the contradiction ledger as a dispute that never happened. The verifier now answers `unverifiable-this-session (no independent corroboration)`, or `(search budget spent)`, and keeps `contested` for counter-evidence. The lint's fix line for a `confirmed` with no corroboration names that verdict (it said "demote to contested"), and the skill demotes a `confirmed` that fails the lint to `unconfirmed`. Standing: gate for the lint's line (`verdict-lint.test.sh`); recorded for the verifier and the orchestrator, which no script reads.
- **Each dispatch names its agent.** The standard path's steps name `ultra-deep-research:researcher` and `ultra-deep-research:verifier` as the `subagent_type`, the names the return hook matches. `/ultra-deep-research:research` with no topic prints its usage and stops when no one can be asked, and a broad topic is researched as given with the narrowing questions listed under Open questions. A researcher marks an inferred claim `claim: (inference)`. Standing: recorded.
- **Lane rows for /ultra-deep-research:research and its skill.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.9.4 — 2026-12-09

- **A `CORROBORATION:` source wrapped onto the next line is checked.** `sources-check.sh` read only the line a `url:`, `FETCH:` or `CORROBORATION:` label starts, so an unfetched URL on the line below passed, and `verdict-lint.sh` read `CORROBORATION:` with its source on the next line as empty and sent a sound verdict back. Both now read the value on over the lines below, to a blank line or the next field name, in any case, bulleted or bold, with or without a space after the colon (`COUNTER-EVIDENCE:`, `**Counter evidence:**`, `COUNTER_EVIDENCE:https://…`). A `FETCH:` or `CORROBORATION:` value ends only on the verifier's field names, so a researcher label inside it (`Tier: 2`) does not hide the URL below; a `url:` value also ends on the researcher's. A `- url:` line and a bulleted source list under `CORROBORATION:` are read now too. A note wrapped below `none found` still fails the lint, and so does a none written as a list item or in bold (`- none found`, `- N/A`, `**none found**`). Standing: gate (`verify-return.test.sh`, `verdict-lint.test.sh`).
- **A confirmed verdict corroborated by a source with no URL is named as unverifiable.** `verdict-lint.sh` prints a `verdict-lint: warning:` line for it and keeps exit 0, so a verifier that corroborated from a document it read is not sent back. The skill and `/ultra-deep-research:research` now say such a claim lands `unconfirmed`. When `hooks/verify-return.sh` sends a return back for a real violation, it leaves warning lines out of the reason. Standing: agent-graded for the orchestrator's step (the skill and command state it, nothing checks it); gate for the hook's filtering (`verify-return.test.sh`).
- **Trailing punctuation no longer reads as an unfetched URL.** A fetched URL followed by `]`, `**`, `!`, `?`, `:`, `|` (an unpadded table cell), a curly quote or an ellipsis sent the agent back to fetch a page it had fetched. A trailing run of these is cut before the compare: ] ) } > . , ; : ! ? * " ' ` | and ” “ ’ ‘ … » « — – 。 、 ） 」 』. A URL whose path ends in non-ASCII letters is compared whole. Standing: gate (`verify-return.test.sh`).

## 0.9.3 — 2026-12-02

- **A verifier's `CORROBORATION:` source must be fetched too.** The check covered `url:` and `FETCH:` lines only, so a verdict could become `confirmed` on a second source the agent never opened, or invented. A URL on a `CORROBORATION:` line now needs the same WebFetch (or redirect target) as a `FETCH:` URL, and the agent is sent back to fetch it, drop it or mark the claim unverifiable. A source named without a URL is still not checked. Standing: gate (`verify-return.test.sh`, 4 cases fail without the change).

## 0.9.2 — 2026-11-23

- **The verifier handles URL claims only, with a retrieval date.** A claim about a local document is checked by the orchestrator against the document; the verifier returns `unverifiable-this-session` for one. "Retrieval timestamp" became "retrieval date": the agent has no clock. Standing: recorded.

## 0.9.1 — 2026-11-21

- **The SubagentStop check now reads the report a verifier actually hands back.** On current Claude Code a verifier returns through a `SubagentHandback` tool_use, and `last_assistant_message` holds only its closing text, so `verdict-lint.sh` never saw the verdict. In a live ultra run on 2026-11-21, 13 of 24 verdict blocks failed the lint and none was sent back. `hooks/verify-return.sh` now checks the last hand-back after the agent's last user-text entry first (the rule candor's gate uses, so a resumed agent is not judged again on an old report), then falls back to `last_assistant_message`. Standing: gate; `scripts/__tests__/verify-return.test.sh`, 15 cases (4 new).
- **`VERDICT:` carries the bare token.** `agents/verifier.md` says caveats go in `REASON`; the lint already rejected `confirmed (with caveats below)`. Standing: gate (lint) once the hook sees the return.
- **A spent WebSearch budget lands as `unconfirmed`, never as disagreement.** `references/orchestration.md`. Standing: recorded.

## 0.9.0 — 2026-11-14

- **Reports are saved to `.cc-artifacts/ultra-deep-research/<topic>-<date>.md`** (was `research/`), the one folder a project gitignores for what plugins write during development. The skill, the report template, the command and the plugin description name the new path; reports from before this version stay in `research/`, which nothing writes or deletes. Standing: recorded — no script checks where a report is written.

## 0.8.0 — 2026-11-07

- **Cited means fetched, enforced at the agent's stop.** New SubagentStop hook `hooks/verify-return.sh`, matched to `ultra-deep-research:researcher` and `ultra-deep-research:verifier`. It sends a return back (exit 2, reason on stderr) when a URL on a `url:` or `FETCH:` line never appears in that agent's own WebFetch calls or their results. New `scripts/sources-check.sh` does that check; a redirect target counts, and a URL seen only in WebSearch results does not. The hook also runs `verdict-lint.sh` on every verifier return, which was only prose before. An agent is let through after two blocked returns. Standing: gate; `scripts/__tests__/verify-return.test.sh`, 11 cases.

## 0.7.4 — 2026-10-28

### Changed
- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/verdict-lint.sh`: each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.7.3 — 2026-10-15

### Fixed
- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/ultra-deep-research:research` and its skill's `verdict-lint.sh` line passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.7.2 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** orchestration.md no longer tells the orchestrator to paste prompt-hardening rules the skill removed in 0.6.x — the agent files carry them; the 0.6.0 references and "used to live here" note are gone. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.7.1 — 2026-09-16

### Changed
- **README gains a boundary section with the host's built-in `/deep-research`** (trend
  audit C1, `rationale/marketplace-trend-audit-2026-09-16.md`): what the bundled
  workflow does, read from the 2.1.273 binary — one fixed pass, 5 angles, 15 sources, 25
  claims through a 3-vote panel, a structured object returned in-session and no file —
  and what this plugin adds (the contradiction ledger, the gated `confirmed`, `--ultra`
  loop-until-dry, the report file, the single-document engine), then when to reach for
  which. Which of the two fires on "deep research" is still unmeasured, and the section
  says so.
- **`scripts/verdict-lint.sh` is re-tiered from "one mechanical gate" to agent-graded**
  (endgame review §5.6 / audit K2): only the skill's and command's prose invokes it, no
  hook or CI step runs it over a live run, and the fixture harness proves the script,
  not that a run called it.
- `agents/researcher.md` and `agents/verifier.md` each state in the body why WebSearch
  and WebFetch are granted beyond the six default tools (audit E4) — the reason
  `authoring-agents` requires and neither carried.

## 0.7.0 — 2026-09-15

### Changed
- **The single-document mode is now reachable from the skill's description.** The
  plugin has carried a whole second engine since `references/local-corpus.md` shipped —
  hand it a contract, RFP, standard, filing or long PDF and it swaps corroboration for
  coverage — and the description, which is the only thing that decides whether a skill
  fires, named none of those words. The mode shipped reachable only by naming the
  plugin. `contract, RFP, standard, filing, PDF` are in the description now, the fork
  is declared at step 1 of the loop instead of being wedged between steps 6 and 7, and
  the README carries a two-engine table. **Budget-neutral by construction**: the four
  metered descriptions total 878 bytes against 893 before, so the always-on baseline
  falls by 3 tokens. Honest limitation — `rationale/2026-09-15-listing-eviction-probe.md`
  measured description TEXT as making no difference to firing (47/50 both arms) with a
  meaningful skill name; `ultra-deep-research` is not a name that suggests reading a
  contract, which is why this was worth the bytes, but the benefit is reasoned, not
  measured.
- **`/ultra-deep-research:research` is a thin entry point again.** It restated the
  skill's whole loop, and the copy had already drifted: no verdict lint, no
  local-corpus fork, so invoking the command was weaker than reading the skill. It now
  resolves the depth flag, carries the caller's constraints, names the fork, and hands
  off. It also states what to do with an empty `$ARGUMENTS`, which it did not.
- **The skill body no longer keeps a third copy of the prompt-hardening rules.** Those
  rules live in `agents/researcher.md` and `agents/verifier.md`, and since 0.6.0 both
  dispatch paths bind those files, so a shard already carries them. The body now states
  what the ORCHESTRATOR owes on top — the caller's domain constraints, the confidence
  rubric, not laundering a labelled inference into a fact — and says re-pasting the
  shard rules into a prompt is wrong. Body: 140 lines → 134, with a duplicated section removed and the fork moved.

## 0.6.3

### Fixed
- **"Local corpus, one authoritative source" is a section again.** It was inserted
  between steps 6 and 7 of the numbered loop with no heading or blank line, so an entire
  alternate operating mode rendered as a continuation of list item 6. Not caused by the
  line cap — it landed 34 lines under it.

## 0.6.2

### Changed
- **The verification loop states its structural limitation**: refutation is
  one-directional — the researcher never sees or answers a refutation, so a
  claim killed on a misread source dies undefended. The majority-vote panel is
  named as the mitigation, not a cure.

## 0.6.1

### Added
- **`lane.tsv`** — declares territory and phase for this plugin's researcher and
  verifier agents, so `pc_lanes_territory` can prove neither collides with another
  plugin's reviewer on the same job.

## 0.6.0

### Fixed

- **The ultra pipeline never spawned this plugin's own agents.** The recipe in
  `skills/ultra-deep-research/references/orchestration.md` says "spawn one
  `researcher` per facet" and "spawn `verifier` agents", then showed
  `agent(researcherPrompt(facet), {schema, phase})` — a `Workflow` `agent()` call
  with no `agentType`, which spawns the generic workflow subagent. The prompt
  arrived; `agents/researcher.md` and `agents/verifier.md` — source tiering, the
  verbatim-quote requirement, refute-by-default, never-fabricate-a-URL — did not.
  The transcript of an unbound run is indistinguishable from a bound one, so the
  panel read as if it had run under those contracts.

  Both calls now pass `agentType`, and the sample says why it is not optional.

### Notes

- `scripts/validate.sh` gates this from now on: a shipped `agent(<args>)` sample
  that names an agent this marketplace ships must bind it with `agentType`
  (`pc_dispatch_binding`, fixtures under
  `scripts/smoke/validate-fixtures/dispatch-binding/`). The standard
  parallel-Agent path was never affected — it dispatches by `subagent_type`.
