#!/usr/bin/env bash
# brief-lint.sh [file] (stdin when none) — scores a brief for an outside tool (design canvas, Codex, an image, 3D or video generator) against the eight fields of delegation-contracts' references/external-brief.md; prints "score n/8" and one "missing" line per field it cannot find. Exit 0 all eight, 1 otherwise. Not approaches' brief-lint.sh, which flags leaning phrasing in a consult brief.
# Misses: truth and quality — a field is found by its heading, label or phrasing, so an audience marked confirmed that nobody confirmed passes and a field written in other words is missed.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/brief-lint.sh
set -u

input=$(cat "${1:-/dev/stdin}") || exit 2
score=0 missing=""

has() { printf '%s\n' "$1" | grep -qiE "$2"; }
# section <ERE, lower case>: the lines under a heading or "Label:" line that matches, up to the next heading (or label, for a label).
section() {
  printf '%s\n' "$input" | awk -v re="$1" '
    { h = ($0 ~ /^#+[ \t]/); lab = (!h && $0 ~ /^[*_]*[A-Za-z][A-Za-z ()\/'"'"'-]{1,40}:[*_]*([ \t]|$)/)
      if (h || (lab && !inhead)) on = 0
      if ((h || lab) && tolower($0) ~ re) { on = 1; inhead = h }
      if (on) print }'
}
pass() { score=$((score + 1)); }
miss() { missing="$missing
brief-lint: missing $1 — $2"; }

aud=$(section 'audience|who (it|this|the [a-z]+) is for|for whom|^[*_]*(target|viewers?|readers?)[*_]*:')
[ -n "$aud" ] || aud=$(printf '%s\n' "$input" | grep -iE 'audience|who (it|this) is for')
if [ -z "$aud" ]; then
  miss "audience the user confirmed" "say who it is for, as the user confirmed it"
elif has "$aud" 'confirm(ed|s)?|(user|owner|client|founder|customer)(.s)? (own )?(words|said|chose|picked|answered|answer)|(said|chose|picked|answered) by (the )?(user|owner|client)'; then
  pass
else
  miss "audience the user confirmed" "an audience is there, but not marked as the user's: confirm it with them and say how"
fi

if [ -n "$(section 'job|one message|key message|goal|objective|purpose|what (it|this|the [a-z]+) must')" ] \
   || has "$input" 'one message|the job (is|of)|must (land|get across|make (it )?clear|convince)'; then pass
else miss "the job or one message" "the one thing the piece must land or make easy"; fi

ref_re='https?://|[a-z0-9-]+\.(com|io|dev|app|so|co|design|studio|net|org|ai|xyz)\b|\.(png|jpe?g|webp|gif|mp4|mov)\b'
# A References section when there is one; otherwise lines that name a reference anywhere.
refs=$(section 'references?|inspiration|mood ?board|benchmarks?|examples' | grep -iE "$ref_re")
[ -n "$refs" ] || refs=$(printf '%s\n' "$input" | grep -iE 'liked?|loves?|reference|inspired by|as good as|in the style of|on par with|disliked?|hates?' | grep -iE "$ref_re")
nref=$(printf '%s\n' "$refs" | grep -c .)
bare=$(printf '%s\n' "$refs" | grep -viE 'take|borrow|steal|keep|for (its|the|their)|liked?|because|what (we|they|i) (like|want)|disliked?|avoid|leave' | grep -c .)
if [ "$nref" -lt 2 ]; then miss "references with what to take from each" "$nref given; name two or more, each with what to take from it"
elif [ "$bare" -gt 0 ]; then miss "references with what to take from each" "$bare of $nref say nothing about what to take"
else pass; fi

if [ -n "$(section 'assets?|attach(ed|ments?)|inputs?|materials?|files? (provided|available)')" ] \
   || has "$input" '\battach(ed|ments?)?\b|assets?:|screenshots? (attached|of)'; then pass
else miss "assets available" "list what is attached and what the tool must make itself"; fi

if has "$input" '(user|owner|client|founder|customer)(.s)? (own )?(words|said|says|wrote|asked|quote)|in (their|the user.s|the owner.s|my|our) (own )?words|verbatim'; then pass
else miss "constraints in the user's own words" "quote the user, marked as theirs; a constraint they did not state goes under Open"; fi

if has "$input" 'acceptance|accept(ed)? (if|when)|done when|definition of done|success (criteria|means|looks like|is)|\bthe bar\b|quality bar|good enough (means|when|if|is)|judged? (by|against)|sign[- ]?off|approved? (if|when)|it works if'; then pass
else miss "acceptance bar" "how the user will judge it, in their words, or a check a reviewer can run"; fi

if [ -n "$(section 'deliver|deliverables?|output|format|hand ?back|what to (return|send)')" ] \
   || has "$input" 'deliverables?|[0-9]{3,4} ?(px )?wide|[0-9]{3,4} ?[x×] ?[0-9]{3,4}|file format|export (as|to)'; then pass
else miss "deliverable format" "count, sizes, states and file format"; fi

if has "$input" 'ask (me |us )?(any )?(clarifying )?questions? (before|first)|questions? before (you )?(start|begin|design)|if anything is unclear|ask (me |us )?(first|before)|raise (any )?questions'; then pass
else miss "an ask-first line" "end with: Ask me questions before you start if anything is unclear."; fi

printf 'brief-lint: score %d/8 (template: delegation-contracts references/external-brief.md)\n' "$score"
[ -z "$missing" ] || printf '%s\n' "${missing#?}"
[ "$score" -eq 8 ]
