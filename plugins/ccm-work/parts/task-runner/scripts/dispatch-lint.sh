#!/usr/bin/env bash
# dispatch-lint.sh [--intent] [--fork] [--transcript <jsonl>] [file] (stdin when none) — one drafted subagent prompt: the four string-checkable contract parts (absolute path, scope lock, return shape, closing data line); then, for a design, visual or copy prompt, intent (the user's words, who it is for, a reference, a done-when a reviewer can check; --fork skips the first two) and over-constraint (fixed copy, a typeface or medium the user's turns never name, a ban list of 4+, a fixed section list). --intent: the design checks only. Exit 0 clean, 1 each finding printed.
# Misses: quality, only phrasing — a scope lock on the wrong scope, a made-up "the user said", a reference the user never gave all pass; a .md or .txt file the user attached or named counts as their words, whoever wrote it (five files, 64 KiB each); design work is a word heuristic (a making verb, two design words, no test, QA or refactor word in the first sentence), so a UI-heavy engineering prompt that opens otherwise is held to it, a design prompt opening on a test word is not, nor one in other words; curly-quoted copy is not seen.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/dispatch-lint.sh
set -u

intent=0 fork=0 transcript="" src=""
while [ $# -gt 0 ]; do
  case "$1" in
    --intent) intent=1 ;;
    --fork) fork=1 ;;
    --transcript) transcript="${2:-}"; shift ;;
    *) src="$1" ;;
  esac
  shift
done

input=$(cat "${src:-/dev/stdin}") || exit 2
fail=0

has() { printf '%s\n' "$input" | grep -qiE "$1"; }
say() { printf 'dispatch-lint: %s\n' "$1"; fail=1; }

need() { # need <label> <ERE> <hint>
  has "$2" || say "missing $1 — $3"
}

if [ "$intent" -eq 0 ]; then
  need "absolute path" \
    '(^|[[:space:]"'"'"'`(=])/[[:alnum:]_.-]+/[[:alnum:]_./-]+' \
    "name every file in full; the agent's cwd is not yours"
  need "scope lock" \
    'do not (modify|touch|edit)|only (edit|modify|touch|write)|write only\b|only (that|this) file|do not write (any )?files|write no files|read-only|scope (lock|:)|no other files|allowed files|nothing outside|outside .* (is|are) (blast radius|out of scope)' \
    "state what NOT to touch, not just what to touch"
  need "return shape" \
    'return (exactly|at most|only|as )|one line (each|per)|final message must|format:|as json|as a table|length cap|[0-9]+ lines? (max|total|or fewer)|in (under|at most|fewer than|no more than) [0-9]+ words|after each (fact|item|finding|claim)|[0-9]+ words (max|or fewer|or less)' \
    "say exactly what the final message contains: format, per-item shape, cap"
  need "closing data instruction" \
    'final message is data|not prose for a human|no preamble' \
    "tell it the return is data for the orchestrator, or you get an essay"
fi

# Design, visual or copy work: a making verb, two distinct design words, no read-only marker.
make_re='\b(draft|design|redesign|restyle|build|create|make|write|rewrite|mock ?up|sketch|illustrate|render|animate|produce|generate|craft)(s|es|ed|ing)?\b'
design_re='\b(hero|landing page|marketing|typograph(y|ic)|typefaces?|fonts?|palette|illustrations?|graphics?|visuals?|motion|animat(e|ed|ion|ions)|mock-?ups?|artboards?|branding|brand (voice|identity|colou?rs?)|copywriting|microcopy|(marketing|page|site|hero|landing|web|ad|product|email|ux|button|onboarding) copy|headlines?|taglines?|slogans?|look and feel|aesthetic|art direction|design direction|imagery|wireframes?|renders?|logo|tone of voice)\b'
readonly_re='read-only|read only|do not write (any )?files|write no files|change no (source )?files|report only|no file writes'
# Engineering on a design surface (tests, QA, a refactor, a fix) names it in the task's first sentence.
eng_re='\b(tests?|testing|e2e|end-to-end|playwright|cypress|vitest|jest|pest|phpunit|qa|refactor(s|ed|ing)?|regressions?|fix(es|ed|ing)?|bugs?|debug(s|ged|ging)?|jank|crash(es|ed|ing)?|perf(ormance)?)\b'
task=$(printf '%s\n' "$input" | awk 'NF { print; exit }' | sed -E 's/([.!?])[[:space:]].*/\1/')
words=$(printf '%s\n' "$input" | grep -oiE "$design_re" | tr '[:upper:]' '[:lower:]' | sort -u | grep -c .)
{ has "$make_re" && ! has "$readonly_re" && ! printf '%s\n' "$task" | grep -qiE "$eng_re" && [ "$words" -ge 2 ]; } || exit "$fail"

# The user's own turns: typed prompts (queued mid-turn ones too; a string, or the text blocks beside a pasted image), text files they attached with @
# or named and AskUserQuestion answers with the picked option's description, leading IDE context cut; hand-backs, notifications and summaries are not theirs.
utext="" seen=0
if [ -n "$transcript" ] && [ -r "$transcript" ] && command -v jq >/dev/null 2>&1; then
  seen=1
  utext=$( { grep -F -e '"queue-operation"' -e '"role":"user","content":"' -e 'questions have been answered' -e 'User has answered' -e '"answers":{' -e '"attachment":{"type":"file"' -- "$transcript"
      grep -F '"role":"user","content":[' -- "$transcript" | grep -vF '"tool_result"'; } 2>/dev/null \
    | jq -Rr 'fromjson? |
        def ide: sub("^\\s*(<ide_[a-z_]+>[\\s\\S]*?</ide_[a-z_]+>\\s*)+"; "");
        def human: strings | ide | select(test("^\\s*(<|\\[Subagent hand-back\\]|Another Claude session sent|This session is being continued)") | not);
        if .type == "queue-operation" then (select(.operation == "enqueue") | .content | human)
        elif .type == "attachment" then
          (.attachment | objects | select(.type == "file" and ((.filename // "") | test("\\.(md|mdx|markdown|txt)$"; "i")))
           | .content | objects | .file | objects | .content | strings | .[0:65536])
        elif .type == "user" and ((.toolUseResult | type) == "object") and ((.toolUseResult.answers | type) == "object") then
          (.toolUseResult as $r | $r.answers | to_entries[] | .key as $q | (.value | tostring) as $a
           | $a, ($r.questions[]? | select(.question == $q) | .options[]? | select(.label as $l | $a == $l or ($a | split(", ") | index($l))) | .description // empty))
        elif .type == "user" and ((.isMeta // false) | not) then
          (.message.content
           | if type == "string" then human
             elif ([.[]? | objects | select(.type == "tool_result")] | length) == 0 then ([.[]? | objects | select(.type == "text") | .text | ide] | join("\n") | human)
             else (.[]? | objects | select(.type == "tool_result") | .content
                   | (if type == "string" then . else ([.[]? | objects | .text // empty] | join(" ")) end)
                   | select(test("^(Your questions have been answered|User has answered)"))
                   | [scan("\"=\"([^\"]*)\"") | .[0]] | join("\n"))
             end)
        else empty end' 2>/dev/null)
  named=0
  while IFS= read -r f; do
    case "$f" in /*) ;; *) f="${CLAUDE_PROJECT_DIR:-$PWD}/$f" ;; esac
    [ -f "$f" ] && [ -r "$f" ] || continue
    utext="$utext
$(head -c 65536 "$f")"
    named=$((named + 1)); [ "$named" -lt 5 ] || break
  done < <(printf '%s\n' "$utext" | grep -oE '[A-Za-z0-9_@./-]+\.(md|mdx|markdown|txt)' | sort -u)
fi
said() { [ -n "$utext" ] && printf '%s\n' "$utext" | grep -qiF -- "$1"; }
clean() { printf '%s' "$1" | sed -E 's/^[[:space:]]+//; s/[[:space:].!?,;:]+$//'; }
unsaid() { # the lines of stdin the user's turns never name, comma-joined
  local out="" x
  while IFS= read -r x; do
    [ -n "$x" ] || continue
    said "$x" && continue
    out="${out:+$out, }$x"
  done
  printf '%s' "$out"
}
who="never named in the user's turns"; [ "$seen" -eq 1 ] || who="did the user choose it?"

quoted=$(printf '%s\n' "$input" | grep -oE '"[^"]{4,200}"' | sed -E 's/^"//; s/"$//')
if [ "$fork" -eq 0 ]; then
  user_quoted=0
  while IFS= read -r q; do
    t=$(clean "$q")
    case "$t" in *[[:space:]]*[[:space:]]*) said "$t" && { user_quoted=1; break; } ;; esac
  done <<EOF
$quoted
EOF
  [ "$user_quoted" -eq 1 ] \
    || has '(user|owner|client|customer|founder|stakeholder)(.s)? (own )?(words?|said|says|wrote|asked|asks|wants|wanted|liked|likes|disliked|verdict|feedback|request|quote)|in (their|the user.s|his|her) (own )?words|verbatim from|raw brief|(they|he|she) (said|wrote|asked)' \
    || say "missing: the user's own words — quote them, marked as theirs"
  has 'audience|who (it|this|the page|the site) is for|for whom|target (users?|readers?|visitors?|customers?|buyers?|market)|visitors?|readers?|viewers?|buyers?|persona|customers? who|users? who|people who|the goal is|goal:|purpose:|the job (is|of)|one message|must (land|convince|persuade)' \
    || say "missing: who it is for and why — the audience and the one thing it must land"
fi
has 'https?://|\b[a-z0-9-]+\.(com|io|dev|app|so|co|design|studio|net|org|ai)\b|\breference|as good as|on par with|quality bar|in the style of|inspired by|mood ?board|exemplar|benchmark' \
  || say "missing: a reference or quality bar — a site or image the user named, and what to take from it"
if ! has 'done when|done-when|definition of done|acceptance|accepted (if|when)|success (criteria|means|is)|it worked if|passes (if|when)|a reviewer (can|could|will|should)|\bbar (is|:)|must (pass|match)'; then
  v=$(printf '%s\n' "$input" | grep -oiE '(until|when) it looks [a-z ,]+|looks? (finished|good|great|polished|premium|distinctive|right|nice|professional|clean|amazing|stunning|modern)[a-z ,]*|fix what looks [a-z ]+' | head -n 1 | sed -E 's/[[:space:],]+$//')
  if [ -n "$v" ]; then say "missing: a done-when a reviewer can check (\"$v\" is the worker grading itself) — name a check someone else can run"
  else say "missing: a done-when a reviewer can check — name a check someone else can run"; fi
fi

copy=$( { printf '%s\n' "$input" | grep -oiE '(headline|heading|title|tagline|slogan|cta|call to action|button|hero|h1|subhead(ing|line)?|lead)[^"]{0,30}"[^"]{4,120}"' | sed -E 's/^[^"]*"//; s/"$//'
          printf '%s\n' "$quoted" | grep -E '[.!?]$'; } | awk 'NF && !s[$0]++')
n=0 first=""
while IFS= read -r c; do
  [ -n "$c" ] || continue
  t=$(clean "$c")
  case "$t" in *[[:space:]]*) said "$t" && continue ;; esac
  n=$((n + 1)); [ -n "$first" ] || first=$c
done <<EOF
$copy
EOF
if [ "$n" -gt 0 ]; then
  more=""; [ "$n" -gt 1 ] && more=" (+$((n - 1)) more)"
  say "over-constrained: fixed copy \"$first\"$more — ask the user for the words, or have the worker return options"
fi
f=$(printf '%s\n' "$input" | grep -oE '\b(Inter|Archivo|IBM Plex|Roboto|Helvetica|Arial|Geist|Satoshi|Manrope|Poppins|Montserrat|Lato|Raleway|Nunito|Outfit|Sora|Syne|Space Grotesk|Space Mono|DM Sans|DM Serif|Work Sans|Sohne|Neue Montreal|Clash Display|General Sans|Cabinet Grotesk|Instrument Sans|Instrument Serif|Playfair|Fraunces|Recoleta|JetBrains Mono|Fira Sans|Fira Code|Source Sans|Source Serif|Open Sans|Noto Sans|Lexend|Rubik|Urbanist|Bricolage Grotesque|Unbounded|Mona Sans|Public Sans|Plus Jakarta Sans|Figtree|Onest)\b' | awk '!s[$0]++' | unsaid)
[ -z "$f" ] || say "over-constrained: typeface $f, $who — ask the user, or have the worker return two to pick from"
m=$(printf '%s\n' "$input" | grep -oiE '\b(isometric|axonometric|technical drawing|line drawing|line art|hand-drawn|3d (render|model|scene)s?|blender|three\.js|webgl|photograph(y|s)?|stock photos?|pixel art|watercolou?r|claymation|collage|flat illustration|vector illustration|lottie|svg (scene|drawing|illustration|path)s?|python[- ]generated|generated (svg|image|drawing)s?)\b' | tr '[:upper:]' '[:lower:]' | awk '!s[$0]++' | unsaid)
[ -z "$m" ] || say "over-constrained: medium $m, $who — ask the user, or have the worker return a choice"
bans=$(printf '%s\n' "$input" | grep -oiE '(^[[:space:]]*([-*][[:space:]]+)?|[,;:(][[:space:]]*)(no|never|avoid) [a-z][a-z-]*' \
  | grep -viE '(no|never|avoid) (other|preamble|more|longer|need|files?|changes?|edits?|writes?|prose|essays?)$' | grep -c .)
[ "$bans" -lt 4 ] || say "over-constrained: a $bans-item ban list — keep only the bans the user asked for"
secs=$(printf '%s\n' "$input" | grep -oiE '\b(hero|sections?|strips?|blocks?|bands?|faq|cta|footer|testimonials?|pricing table|feature (list|grid)|how it works|comparison table|link row|legend)\b' | grep -c .)
seqs=$(printf '%s\n' "$input" | grep -oiE '\b(then|below|followed by|after that|finish with|ends? with)\b' | grep -c .)
if [ "$secs" -ge 5 ] || { [ "$secs" -ge 3 ] && [ "$seqs" -ge 2 ]; }; then
  say "over-constrained: a fixed section list ($secs named) — state the page's job, and ask the user for the structure or have the worker return options"
fi

exit "$fail"
