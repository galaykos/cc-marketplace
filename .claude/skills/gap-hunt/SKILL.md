---
name: gap-hunt
description: Use when asked what this marketplace's plugins miss or do not cover — "find the weak spots", "what cases are not covered", "hunt for gaps", "where do the guards fail", "test the plugins against real inputs" — before proposing a fix, a new rule or a new plugin. Turns each suspected gap into a runnable probe with a control, and the survivors into a plan. Reviewing one diff is code-review; a failing gate is repo-gates.
---

## Rules

- **A gap is a probe, not a sentence.** It counts only when `scripts/gap-probe.py` shows the
  shipped hook or script missing the input, beside a control that fires and a benign
  neighbour that stays silent. The runner refuses an id with no firing control: a dead
  fixture and a real miss look the same from outside.
- **Read the host's rules before blaming a hook.** Fetch the four pages in step 1 first. A host
  rule can void a gap (a `Bash` matcher also gets `Monitor` commands since CLI 2.1.314) and
  can void a limit a plugin records as impossible (`updatedToolOutput` lets a command hook
  replace a tool's output).
- **Old findings before new ones.** Reviews leave mediums that no later ledger carries. Check
  what is still open before looking for more.
- **Declined stays declined.** A gap that `rationale/`, a CHANGELOG or a README turned down with
  a reason is listed as decided, with the citation. Only the owner reopens it. A header that
  names a miss and gives no reason is not a decision. A decision whose stated reason is now
  false goes to the owner as a question, with the proof.
- **Stay inside claimed ground.** Quote the plugin sentence that claims the case. No sentence, no
  gap. `rationale/measured-zero-shapes.md` rules out checklists and version idiom maps.
- **Never run what a guard is tested on.** A dangerous command travels only as JSON on a hook's
  stdin. Split a synthetic credential, or a redaction marker, with `{+}` so the probe file holds
  no such shape; the installed write guard refuses it otherwise.
- **No plugin file changes during the hunt.** The output is probes, a ledger and a plan.

Standing: the probe verdicts are exact for shell hooks and scripts; everything else here is
**recorded**, and no CI step runs it. Skill prose is not measured by this skill. That needs
`claude plugin eval` with a control arm and the owner's yes to the spend.

## Steps

**0. Set up.** Work on a branch. Artifacts go to `.cc-artifacts/gap-hunt-<date>/`, gitignored. Run
`python3 .claude/skills/gap-hunt/scripts/gap-probe.py --self-test` first.

**1. Refresh the host facts.** Save `hooks.md`, `tools-reference.md`, `code-mode.md` and
`changelog.md` from `https://code.claude.com/docs/en/` into a new scratch directory. Then grep
`rationale/derivations/` and the plugin READMEs for `cannot`, `unenforceable` and
`not possible`, and test each such sentence against those pages.

**2. Run three lenses in parallel**, one subagent each, all with the rules above and the four saved
pages. Each lens writes its table and its raw probe script to the artifact directory, and names
what it did not read.

| Lens | Reads | Looks for |
|---|---|---|
| open ledger | every review in `rationale/` and `.cc-artifacts/`, then the tree | proposed, never built, never declined |
| guards | `ccm-guard/parts/secret-scanning`, `ccm-code/parts/` security, database and devops, `ccm-work/parts/git-workflow` | an input class that falls through |
| honesty and workflow | every other part's hooks and checker scripts | a clean verdict over unread input, a wrong refusal |

**3. Rewrite every candidate as probes.** One JSONL file per plugin, format in
`references/probe-format.md`. Run them with `--expect open`. Fix an INVALID id or drop it; never
report it. When somebody built a prototype fix, run the probe against that copy with `--root`: it
shows the id can close, and the `benign` lines show whether the fix is too wide. Two shapes to try on every guard and checker, because they found the most in
2026-12: the same command with an option or a wrapper in a new place, and an input the script
cannot read (does it say so, or print the clean verdict?).

**4. Refute.** Up to three blind subagents, split by plugin, told to kill each claim: decided,
covered elsewhere, out of scope, wrong expectation, harmful fix. Each returns KILL, NARROW or
STANDS with a quote, a severity, and two benign inputs the fix must not hit. Add those to the
probes as `benign` lines. Do not show them your ranking.

**5. Write the ledger**, `LEDGER.md` in the artifact directory: one row per id (state, severity,
plugin, probe file), the decided list with citations, and what nobody checked. The next hunt
starts from this file.

**6. Plan.** Hand high and medium survivors to `/ccm-work:task`, one milestone per theme. Each
card's `<verify>` runs `gap-probe.py <file> --ids <ID> --expect closed` and the plugin's own
harness, and the card moves the probe's inputs into that harness. A probe that only ever lived
in `.cc-artifacts/` protects nobody.

**7. Ask before building** what the owner decided before, what needs a machine you do not have
(Windows, macOS), and what costs money.

## What goes wrong

- **Reporting from the matcher alone.** `Monitor` is in no `hooks.json`, so it looked uncovered, and
  the owner was told so. The host routes it. Step 1 exists for this.
- **The silent control.** Two of the first 43 ids had a fixture whose control stayed silent. Without
  the control both would have read as gaps.
- **The temp-root fixture.** Guards treat a path under the temp root as scratch. The runner keeps its
  throwaway repository under `~/.cache`; a hand-written fixture under `/tmp` can prove the wrong thing.
- **Counting spellings as gaps.** Twenty-eight spellings of one missed option are one gap.
- **A fix that trades a miss for a false block.** A guard that denies the preview it recommends is
  switched off by its user, and then it covers nothing.
