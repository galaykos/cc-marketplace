# ultra-deep-research scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the file named in the `##` heading, with only each comment's `# ` leader removed; the lines the file kept are not repeated here. A pointer by name was left in the file's header, `# Why, limits, history: rationale/derivations/plugin-ultra-deep-research.md § <heading>`. Standing: `recorded` — no gate reads this file, and its citations are as they stood on the day it moved.

## plugins/ultra-deep-research/scripts/verdict-lint.sh

### Header

```text
verdict-lint.sh — mechanical format check over verifier verdict blocks.
Usage: verdict-lint.sh [file]   (reads stdin when no file is given)

Enforces the two invariants agents/verifier.md declares but nothing checked:
  confirmed  => FETCH carries a verbatim quote ("...") AND a retrieval timestamp
  confirmed  => CORROBORATION names a real source (present, not "none found"/"n/a")
  unverifiable-this-session => FETCH carries a failure reason (non-empty)
plus basic shape: CLAIM present, VERDICT one of the four values.

Exit 0: every block passes. Exit 1: violations (one line each on stdout).
Exit 2: no verdict block found at all.

Residual (honest limitation): this is a FORMAT check. It proves a confirmed
verdict carries quote+timestamp+corroboration fields — not that the quote is
real, the fetch happened, or the corroborating source is independent. Those
stay with the orchestrator's judgment and the verifier's own rules.
```

### Wrapped and URL-less CORROBORATION (0.9.4, 2026-12-09)

Backlog L322-3, a residual of #322/#323. Reproduced 2026-12-09: `CORROBORATION:` with its URL on the next line failed the lint as empty, sending a legitimate verdict back, and a confirmed verdict corroborated by a source named without a URL passed silently. The value now runs over the lines below to a blank line or the next field line: in lower case, an optional indent, `-` or `*` bullet and `**`, then one of the verifier's field names (`claim`, `verdict`, `fetch`, `reason`, `corroboration`, `counter evidence` joined by `-`, `_`, a space or nothing, `confidence`), a `:` with an optional `**` either side, and a space or the line end. So `COUNTER-EVIDENCE:`, `**COUNTER_EVIDENCE:**` and `Counter evidence:` end it, while a bulleted source list (`- Xata (Tier-2): https://…`) is read as part of it. Each line loses a trailing CR first. `sources-check.sh` ends a value the same way, with the researcher's names added. The none-check reads the value's first non-empty line only, so `none found` with a note wrapped below it still fails as before.

A confirmed CORROBORATION with no URL anywhere in its value prints a `verdict-lint: warning:` line and leaves the exit status alone. FAIL was the other option; the brief asked for the one that does not block a legitimate report, and a verifier may corroborate from a document it read with Read, which has no URL. The warning reaches the orchestrator, which pipes each verifier return through the lint (SKILL.md step 4); the SubagentStop hook prints lint output only on exit 1, so the agent itself sees it only beside a real violation. A value holding at least one URL draws no warning even when it also names a source without one: one fetched independent source meets the confirmed rule, and `sources-check.sh` checks that URL. Harness: `verdict-lint.test.sh`, 5 new cases, 2 failing before the change; 6 more in the PR #360 review round, 5 failing before it.

Coordinator review of PR #360 (round 2): `- none found`, `- N/A` and `**none found**` under an empty `CORROBORATION:` read as a source and drew only a warning, where 0.9.3 failed them; the none-check now reads the first line with a list marker and bold stripped. A field name with no space after its colon (`COUNTER_EVIDENCE:https://…`) did not end the value; the space is no longer required. `sources-check.sh` ends a `FETCH:` or `CORROBORATION:` value on these same verifier names, so a researcher label inside one (`Tier: 2`) can no longer hide a URL from it while the lint reads that URL. The orchestrator's rule for the warning now lives in SKILL.md step 4 and `commands/research.md` step 4: such a claim lands `unconfirmed`. Harness: 5 more cases, 4 failing before it.

2026-12-19 (0.9.5, prompt fault sweep): the fix line for a `confirmed` with no corroboration said "demote to contested". The hook forwards it to the verifier, and `contested` is the token the 3-vote reducer (`references/orchestration.md`) and the report template read as source-vs-source disagreement, so a claim that merely lacked a second source reached the contradiction ledger as a dispute. The line now names `unverifiable-this-session (no independent corroboration)`, which the reducer counts as neither vote and the report lands `unconfirmed`. Harness: the existing "confirmed without corroboration" case asserts the new line; it fails against the old text (24 passed, 1 failed). `commands/research.md` step 4 no longer restates the demotion rules; SKILL.md step 4 is their one home.

## plugins/ultra-deep-research/scripts/sources-check.sh

Added 2026-11-07 (Process track PR3; `rationale/plugin-landscape-comparison-2026-10-31.md` rank 7, after
199-bio's citation check, which has no licence, so the idea was reimplemented and no code copied). The verifier's
rule 1 ("fetch the cited source THIS session") and the researcher's "only cite pages you actually opened" were prose.
The check reads the agent's own transcript: WebFetch `input.url` plus every URL in those calls' results, because
WebFetch reports a cross-host redirect in its result rather than following it. URLs are compared after dropping a
fragment, trailing punctuation and trailing slashes, and with http folded to https.

2026-12-09 (0.9.4, backlog L322-3): a URL wrapped onto the line below its `url:`, `FETCH:` or `CORROBORATION:` line went unchecked, so a verdict could rest on an unfetched second source by putting it on a continuation line. The value now runs over the following lines up to a blank line or a field line of either agent's format: an optional indent, `-` or `*` bullet and `**`, then a field name in any case (the researcher's `facet`, `claims`, `claim`, `quote`, `url`, `date`, `tier`, `unverified`, `not_found`, and the verifier's names `verdict-lint.sh` lists), a `:` with an optional `**` either side, and a space or the line end. A value starts on the same shape with `url`, `fetch` or `corroboration`, so `- url:` and `URL:` lines are read; each line loses a trailing CR first. A source named without a URL is `verdict-lint.sh`'s to flag. Reproduced the same day: a trailing `]`, `**`, `!`, `?`, `:`, a curly quote or an ellipsis after a fetched URL read as a different, unfetched URL and sent the agent back. `norm` now cuts, on both sides of the compare, a trailing run of ASCII punctuation and of `” “ ’ ‘ … » « — – 。 、 ） 」 』`, each written as a UTF-8 alternative because the `sed` runs under `LC_ALL=C`, where a bracket expression reads bytes; a path ending in non-ASCII letters is compared whole. Review round (PR #360): the first version ended a value at any `<word>:` line and cut any trailing non-ASCII run; a review showed a drifted `COUNTER-EVIDENCE:` label passing an empty confirmed corroboration, CRLF doing the same, and …/wiki/東京 matching a fetched …/wiki/大阪. Still missed: a URL itself broken across two lines, and a wrapped line opening with a label outside both formats (`Note:`), which is read as part of the value. Harness: `verify-return.test.sh`, 5 new cases, 4 failing before the change; 6 more in the review round, 4 failing before it. Coordinator review (round 2): `|` joined the cut set, so a URL closing an unpadded table cell (`…/a|`) is not read as unfetched; the full ASCII set is ] ) } > . , ; : ! ? * " ' ` |. A `url:` value ends on either format's field names, a `FETCH:` or `CORROBORATION:` value on the verifier's only, the list `verdict-lint.sh` uses, and no name needs a space after its colon. 3 more cases, 3 failing before it, and a pin that a `url:` value still ends at `quote:`.

## plugins/ultra-deep-research/hooks/verify-return.sh

Added 2026-11-07 with sources-check.sh. SubagentStop fields used: `agent_type` (also the matcher), `agent_id`,
`agent_transcript_path`, `last_assistant_message`, as the hooks reference lists them (fetched 2026-11-07). A
SubagentStop block is exit 2 with the reason on stderr, the same as candor's gate. The reason is built inside the
fail-open `{ … } 2>/dev/null` block and printed after it; the first draft printed it inside, where it was swallowed.
The bound of two blocks per agent keeps an agent that cannot fetch a page from looping.

2026-11-21 (0.9.1): the hook linted `last_assistant_message` only. A verifier that returns through `SubagentHandback`
leaves its report in that tool_use's `input.message` in its own transcript. Candor measured the same on 2.1.284
(`rationale/candor-subagent-probe-2026-09-29.md`). In a live ultra run (24 verifier dispatches, CLI 2.1.330), 13 verdict
blocks failed `verdict-lint.sh` and no verifier was bounced. Two `cc-udr-return-*` counters were written, both by
researchers, which end in plain text. The hand-back is now read first, after the transcript's last user-text entry, with
candor's jq filter. Not reproduced against the live host in a harness; the fixture mirrors the transcript shape observed.

2026-12-09 (0.9.4, PR #360 round 2): when a lint violation sends a return back, `verdict-lint: warning:` lines are dropped from the reason. A warning marks a source named with no URL; forwarded under "Fix it before stopping", it could lead a verifier to relabel a sound verdict `unverifiable-this-session`, which `agents/verifier.md` keeps for unfetchable pages. The orchestrator still sees the warning when it lints the return itself. Harness: one case, failing before the change.

## plugins/ultra-deep-research/agents/verifier.md

2026-12-19 (0.9.5, prompt fault sweep). Step 3 said a claim with no independent corroboration gets `contested` and "lands as `unconfirmed` in the report". Nothing could make it land there: the orchestrator sees only the token, `reduceRefutePanel` returns `contested` for any `contested` vote, and the report template defines `contested` as sources that genuinely disagree. Three readings of one token, two outputs. The verifier now returns `unverifiable-this-session (no independent corroboration)` when the cited page supports the claim, no second source turns up and step 4 found no counter-evidence, and `(search budget spent)` when it could not search; `contested` stays for counter-evidence and partial support. The hard rule that called `unverifiable-this-session` "a statement about fetchability" now says it covers what the session could not check. `verdict-lint.sh` already accepted the token with a parenthesised reason (`unverifiable with reason passes`), so no script changed shape. Not measured: whether verifiers follow the new step; no eval case covers it.

## plugins/ultra-deep-research/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set.
