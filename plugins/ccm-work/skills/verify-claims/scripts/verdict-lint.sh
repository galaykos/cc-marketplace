#!/usr/bin/env bash
# verdict-lint.sh [file] (stdin when none) — format check over verifier verdict blocks (agents/verifier.md): CLAIM present, VERDICT one of four values; confirmed needs a verbatim quote ("...") and a retrieval timestamp in FETCH and a CORROBORATION naming a real source (one wrapped onto the lines below counts; one with no URL draws a `verdict-lint: warning:` line, as unverifiable); unverifiable-this-session needs a failure reason. Exit 0 all pass (warnings may print), 1 violations (one line each on stdout), 2 no verdict block.
# Misses: whether the quote is real, the fetch happened, or the corroborating source is independent — the orchestrator's judgment and the verifier's own rules.
# Why, limits, history: rationale/derivations/plugin-ultra-deep-research.md § plugins/ultra-deep-research/scripts/verdict-lint.sh
set -u

input=$(cat "${1:-/dev/stdin}") || exit 2
fail=0
blocks=0

# Split on CLAIM: lines; lint each block independently.
while IFS= read -r start; do
  blocks=$((blocks + 1))
  block=$(printf '%s\n' "$input" | awk -v s="$start" '
    NR >= s { if (NR > s && $0 ~ /^CLAIM:/) exit; print }')
  claim=$(printf '%s\n' "$block" | sed -n '1s/^CLAIM:[[:space:]]*//p' | cut -c1-50)
  verdict=$(printf '%s\n' "$block" | sed -n 's/^VERDICT:[[:space:]]*//p' | head -1 | tr -d '[:space:]')
  # FETCH runs until the next ALL-CAPS field line.
  fetch=$(printf '%s\n' "$block" | awk '/^FETCH:/{f=1} f && /^[A-Z_]+:/ && !/^FETCH:/{f=0} f{print}')
  # CORROBORATION runs on to a blank line or the next field line of the verifier's format, the names sources-check.sh ends FETCH: and CORROBORATION: on.
  corr=$(printf '%s\n' "$block" | awk '
    function field(s) { return s ~ /^[ \t]*([-*][ \t]+)?(\*\*)?(claim|verdict|fetch|reason|corroboration|counter[-_ ]?evidence|confidence)(\*\*)?:/ }
    { sub(/\r$/, "") }
    on && (/^[ \t]*$/ || field(tolower($0))) { exit }
    /^CORROBORATION:/ { on = 1; sub(/^CORROBORATION:[ \t]*/, "") }
    on { sub(/^[ \t]+/, ""); print }')
  # Its first non-empty line is what the none-check reads, so a note wrapped below "none found" cannot pass it.
  corr_head=$(printf '%s\n' "$corr" | awk 'NF { print; exit }')
  # A list marker or bold does not hide a none: "- none found" and "**N/A**" fail like the bare word.
  corr_none=$(printf '%s' "$corr_head" | sed -E 's/^([-*+][[:space:]]+)?(\*\*)?//; s/\*\*([[:space:].]*)$/\1/')

  bad() { printf 'verdict-lint: block %d (%s): %s\n' "$blocks" "${claim:-no claim}" "$1"; fail=1; }
  warn() { printf 'verdict-lint: warning: block %d (%s): %s\n' "$blocks" "${claim:-no claim}" "$1"; }

  case "$verdict" in
    confirmed|refuted|contested|unverifiable-this-session*) : ;;
    "") bad "missing VERDICT line" ; continue ;;
    *)  bad "invalid VERDICT '$verdict'" ; continue ;;
  esac

  if [[ "$verdict" == "confirmed" ]]; then
    printf '%s' "$fetch" | grep -q 'retrieved' \
      || bad "confirmed without a retrieval timestamp in FETCH"
    [[ $(printf '%s' "$fetch" | grep -c '"') -ge 1 && "$fetch" == *'"'*'"'* ]] \
      || bad "confirmed without a verbatim quote in FETCH"
    if [[ -z "$corr_none" ]] || printf '%s' "$corr_none" | grep -qiE '^(none( found)?|n/a|-|—)[[:space:].]*$'; then
      bad "confirmed with empty/none CORROBORATION — impossible combination; with no independent source the verdict is unverifiable-this-session (no independent corroboration)"
    elif ! printf '%s' "$corr" | grep -qE 'https?://'; then
      warn "CORROBORATION names no URL ($(printf '%s' "$corr_head" | cut -c1-60)): unverifiable, since no check can show it was fetched this session; add the URL of the page you fetched"
    fi
  elif [[ "$verdict" == unverifiable-this-session* ]]; then
    frs=$(printf '%s' "$fetch" | sed 's/^FETCH:[[:space:]]*//' | tr -d '[:space:]')
    [[ -n "$frs" || "$verdict" == *"("*")"* ]] \
      || bad "unverifiable-this-session without a failure reason"
  fi
done < <(printf '%s\n' "$input" | grep -n '^CLAIM:' | cut -d: -f1)

if [[ $blocks -eq 0 ]]; then
  echo "verdict-lint: no CLAIM block found in input" ; exit 2
fi
[ "$fail" -eq 0 ] || exit "$fail"
python3 "$(dirname "$0")/distinct_sources.py" <<< "$input"
