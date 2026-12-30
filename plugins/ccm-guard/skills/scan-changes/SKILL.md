---
name: scan-changes
description: "Scan selected files, staged changes or outgoing commits for accidentally embedded secrets without reproducing credential values."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Work locally with the smallest requested scope. From the project root run
`bash "$S/scripts/scan-range.sh"` with one of these arguments.

- `--cached` for staged lines or `--tracked` for changes to tracked files against HEAD.
- `base..head` for additions in a net diff or `--outgoing=origin` for commits outside the specified
  remote's tracking refs. Check ref freshness separately.
- Explicit file paths for individual files, including untracked ones. A directory in Git covers
  tracked files only.

Exit 0 means no match in the scanned data, 1 indicates a finding and 2 means the scan could not be
completed. Report path, line and category only. Keep even masked prefixes out of the response. Do
not send suspected secrets to network services. Explain gaps including removed lines, split values,
encodings and unrecognized formats.

For a confirmed exposure, flag rotation through the credential owner and remove the literal from the
affected source if requested. Deleting the current line alone leaves history intact. This skill
cannot redact chat input or guarantee interception of writes.
