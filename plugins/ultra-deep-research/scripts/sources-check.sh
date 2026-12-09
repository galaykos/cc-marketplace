#!/usr/bin/env bash
# sources-check.sh --transcript <agent.jsonl> [return-file] (stdin when none) — every URL a researcher `url:` line, verifier `FETCH:` line or verifier `CORROBORATION:` line cites, in any case, bulleted or bold, or a line wrapped below one before a blank or field line, must appear in that agent's own WebFetch calls or their results (a redirect target counts). Exit 0 all fetched, 1 one `sources-check: not fetched this session: <url>` line per miss, 2 usage or no cited URL.
# Misses: whether the fetched page says what the quote claims, URLs cited in prose outside those lines, a source named without a URL (verdict-lint.sh warns on a confirmed one), a URL itself broken across lines, a fetch made by another agent, and a page fetched through a tool other than WebFetch.
# Why, limits, history: rationale/derivations/plugin-ultra-deep-research.md § plugins/ultra-deep-research/scripts/sources-check.sh
set -u

usage() { printf 'sources-check: %s\n' "$1" >&2; exit 2; }
tr_file=""
while [ $# -gt 0 ]; do
  case "$1" in
    --transcript) [ $# -ge 2 ] || usage "--transcript needs a path"; tr_file=$2; shift 2 ;;
    -h | --help) usage "usage: sources-check.sh --transcript <agent.jsonl> [return-file]" ;;
    *) break ;;
  esac
done
[ -n "$tr_file" ] && [ -r "$tr_file" ] || usage "no readable --transcript"
command -v jq >/dev/null 2>&1 || usage "jq is required"
ret=$(cat "${1:-/dev/stdin}") || usage "cannot read the return"

# Cuts, on both sides of the compare, a trailing run of ] ) } > . , ; : ! ? * " ' ` | and the Unicode punctuation listed; a non-ASCII letter is kept.
norm() { LC_ALL=C sed -E 's/([])}>.,;:!?*"'"'"'`|]|”|“|’|‘|…|»|«|—|–|。|、|）|」|』)+$//; s/#.*$//; s|^http://|https://|; s|/+$||'; }

# A cited value runs on to a blank line or the next field line: a url: value to a field name of either agent's format, a FETCH: or
#   CORROBORATION: value to the verifier's names alone, the list verdict-lint.sh ends CORROBORATION on.
cited=$(printf '%s\n' "$ret" | awk '
    function verifier(s) { return s ~ /^[ \t]*([-*][ \t]+)?(\*\*)?(claim|verdict|fetch|reason|corroboration|counter[-_ ]?evidence|confidence)(\*\*)?:/ }
    function researcher(s) { return s ~ /^[ \t]*([-*][ \t]+)?(\*\*)?(facet|claims|quote|url|date|tier|unverified|not[-_ ]?found)(\*\*)?:/ }
    function cites(s) { return s ~ /^[ \t]*([-*][ \t]+)?(\*\*)?(url|fetch|corroboration)(\*\*)?:/ }
    { sub(/\r$/, ""); t = tolower($0) }
    /^[ \t]*$/ || verifier(t) || (on == "url" && researcher(t)) { on = "" }
    cites(t) { on = (researcher(t) ? "url" : "verdict") }
    on != ""' | grep -oE 'https?://[^[:space:]<>"`]+' | norm | sort -u)
[ -n "$cited" ] || usage "no cited URL on a url:, FETCH: or CORROBORATION: line"

# URLs in WebFetch inputs, plus any URL in the results of those calls (redirect targets are reported there).
fetched=$(jq -r '
  if .type == "assistant" then (.message.content // [])[] | select(.type == "tool_use" and .name == "WebFetch") | "ID " + .id, (.input.url // empty)
  elif .type == "user" and ((.message.content | type) == "array") then
    (.message.content[] | select(.type == "tool_result") | "RES " + .tool_use_id + " " + ((.content | if type == "array" then map(.text? // "") | join(" ") else tostring end) | gsub("\n"; " ")))
  else empty end' "$tr_file" 2>/dev/null | awk '
    /^ID / { ids[$2] = 1; next }
    /^RES / { if ($2 in ids) { $1 = ""; $2 = ""; print } ; next }
    { print }' | grep -oE 'https?://[^[:space:]<>"`]+' | norm | sort -u)

miss=0
while IFS= read -r u; do
  [ -n "$u" ] || continue
  printf '%s\n' "$fetched" | grep -qxF "$u" && continue
  printf 'sources-check: not fetched this session: %s\n' "$u"
  miss=1
done <<EOF
$cited
EOF
exit "$miss"
