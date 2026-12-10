# Shared block templates/blocks/milestone-heading.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/milestone-heading.md
# cc_milestone_awk prints the awk function milestone_id(line), for the head of an awk program: "" when <line> is no milestone heading of a
# 00-INDEX.md; its id, the one token after "Milestone ", on a "## Milestone <id>" heading of any level from ##; the whole line on another ##
# heading that holds "milestone " (## Plan by milestone (overview)), which every reader takes as a milestone and index-lint.sh FAILs.
# Misses: a heading inside a code fence (read as one); "MILESTONE", "Milestones" and a heading ending in "Milestone" are none. Strip a CR first.
cc_milestone_awk() {
  printf '%s\n' 'function milestone_id(s) {
    if (s !~ /^##.*[Mm]ilestone /) return ""
    if (s ~ /^#+ +[Mm]ilestone +[^ ]/) { sub(/^#+ +[Mm]ilestone +/, "", s); sub(/ .*/, "", s) }
    return s
  }'
}
