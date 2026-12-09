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

Backlog L322-3, a residual of #322/#323. Reproduced 2026-12-09: `CORROBORATION:` with its URL on the next line failed the lint as empty, sending a legitimate verdict back, and a confirmed verdict corroborated by a source named without a URL passed silently. The value now runs over the lines below to a blank line or the next `<word>:` line, the rule `sources-check.sh` uses. The none-check reads the value's first non-empty line only, so `none found` with a note wrapped below it still fails as before.

A confirmed CORROBORATION with no URL anywhere in its value prints a `verdict-lint: warning:` line and leaves the exit status alone. FAIL was the other option; the brief asked for the one that does not block a legitimate report, and a verifier may corroborate from a document it read with Read, which has no URL. The warning reaches the orchestrator, which pipes each verifier return through the lint (SKILL.md step 4); the SubagentStop hook prints lint output only on exit 1, so the agent itself sees it only beside a real violation. A value holding at least one URL draws no warning even when it also names a source without one: one fetched independent source meets the confirmed rule, and `sources-check.sh` checks that URL. Harness: `verdict-lint.test.sh`, 5 new cases, 2 failing before the change.

## plugins/ultra-deep-research/scripts/sources-check.sh

Added 2026-11-07 (Process track PR3; `rationale/plugin-landscape-comparison-2026-10-31.md` rank 7, after
199-bio's citation check, which has no licence, so the idea was reimplemented and no code copied). The verifier's
rule 1 ("fetch the cited source THIS session") and the researcher's "only cite pages you actually opened" were prose.
The check reads the agent's own transcript: WebFetch `input.url` plus every URL in those calls' results, because
WebFetch reports a cross-host redirect in its result rather than following it. URLs are compared after dropping a
fragment, trailing punctuation and trailing slashes, and with http folded to https.

2026-12-09 (0.9.4, backlog L322-3): a URL wrapped onto the line below its `url:`, `FETCH:` or `CORROBORATION:` line went unchecked, so a verdict could rest on an unfetched second source by putting it on a continuation line. The value now runs over the following lines up to a blank line or a `<word>:` line; `https:` followed by `//` is not one. A source named without a URL is `verdict-lint.sh`'s to flag. Reproduced the same day: a trailing `]`, `**`, `!`, `?`, `:`, a curly quote or an ellipsis after a fetched URL read as a different, unfetched URL and sent the agent back. `norm` now cuts those and any trailing non-ASCII run, on both sides of the compare, under `LC_ALL=C`. Still missed: a URL itself broken across two lines. Harness: `verify-return.test.sh`, 5 new cases, 4 failing before the change.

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
