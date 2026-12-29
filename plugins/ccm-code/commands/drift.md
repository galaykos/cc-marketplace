---
description: "Scan the current change (or repo) for documentation drift — README claims, changelog gaps, stale examples, dead links — and list exact fixes."
when_to_use: Use when the user says the docs, README or CHANGELOG are out of date, or a change altered behaviour, a flag, a version or a path that a document describes.
argument-hint: [path-range-or-repo]
---

# Documentation Drift Check

1. **Determine scope from $ARGUMENTS.** If arguments name files, directories, a commit range, or "repo", scan that. Otherwise default to the current change: uncommitted work (`git diff` + `git diff --staged` + untracked files), and if the working tree is clean, the branch diff against the default branch (`git diff <default-branch>...HEAD`).

2. **Read `${CLAUDE_PLUGIN_ROOT}/skills/api-design/references/docs-upkeep.md` and apply its drift catalog and freshness signals** to the scoped change — the catalog (which documentation surfaces to check per touched behavior) and the freshness-signal list are stated once in that file; apply them from there rather than from any summary here.

3. **Output one line per drift found**, in the format:

    doc-path:line — what drifted — the fix

   Group lines by document. If no drift is found, say so explicitly and list which surfaces were checked.

4. **Let the user pick the fixes**, unless they already asked for them (then ask only where the
   document or the code may be the wrong one). AskUserQuestion, multiSelect: one drift per option with
   the new text it would get, up to 4 questions of 4 a call and further calls for the rest, one
   slot a call being "Stop, change nothing more", (Recommended) with why on the ones you would
   take. When the document may be right and the code wrong, ask that first: change the document,
   or change the code. Removing a document or a section is its own question too. Plain fix list
   only when headless. Edit what they picked so the doc updates ride in the same change that
   caused them, and leave the rest listed.
