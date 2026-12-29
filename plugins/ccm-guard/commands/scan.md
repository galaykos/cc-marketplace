---
description: Sweep a path, diff, or the whole repo for already-committed secrets against the secret-scanning patterns
argument-hint: [path-or-diff]
---

Scan existing content for leaked credentials — the on-demand complement to the
write-time guard hook.

1. Determine scope from $ARGUMENTS: a range (`<base>..HEAD`; a bare branch name means
   `<branch>..HEAD`), one or more paths, or nothing — the staged lines (`--cached`) when
   `git diff --cached --quiet` exits 1, else the whole tracked tree (the path printed by
   `git rev-parse --show-toplevel`, so a run from a subdirectory still covers the repo).

2. Run the pattern scanner first, before reading any file yourself:
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/secret-scanning/scripts/scan-range.sh" <range | --cached | path…>`
   It applies the hook's own `parts/secret-scanning/hooks/patterns.tsv` to the lines a range or the index added
   (named from the repo root), or to whole files for a path. Exit 1: each stdout line is
   `file:line label (masked value)`, a **confirmed** hit. Exit 0: no pattern matched;
   stderr says how many lines were read.
   Exit 2: nothing was scanned — report its message and stop. Never substitute regexes of
   your own for the script's: its result is what the patterns say, not what you remember.

3. Then invoke the `secret-scanning` skill from this plugin and layer the review-time
   suspicions the patterns cannot carry (`.env`/config/CI files, connection strings on
   unlisted schemes, base64 blobs, committed `.pem`/`.key`, hardcoded fallbacks, a value
   split across lines). Each of those is **suspected** (needs a human look). Do not print
   a secret value in full; quote the script's masked form.

4. Output one line per finding:
   path:line — type — confirmed/suspected — why-it-looks-real — remediation
   Confirmed first, placeholders last.

5. For each confirmed secret, the remediation is: move to env/secret store, and
   rotate the exposed credential (a committed secret is compromised regardless of
   later removal). Say so explicitly — do not imply deletion un-leaks it. A range reads
   added lines only, so a secret a later commit removed is still in history.

6. This is regex-and-heuristic, not proof of absence — end by recommending a full
   scanner (gitleaks, trufflehog) in CI for coverage the patterns miss; the script's exit
   code can gate a CI step too. Run from /ccm-work:finish: return the findings and ask nothing.
   Otherwise, when findings exist, ask which to fix with AskUserQuestion: a
   multi-select, one option per finding (four to a question), each with what its fix changes and
   what leaving it costs, the confirmed ones marked (Recommended) with why. Where a value should
   live, when the repo has no place for secrets, and any history rewrite are questions of their
   own. Fix only what they pick. No answer or nobody there: change nothing, end with the report
   and the open questions.
