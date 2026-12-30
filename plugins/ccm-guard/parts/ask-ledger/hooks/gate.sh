#!/bin/bash
# gate.sh — Stop: sends the turn back (JSON block on stdout) when a name ledger.sh ledgered has no line in the final reply naming it with `as named`, `pending` (unfinished: it leaves the ledger too), or `substituted` or `omitted` beside `(you approved)`, or when the replies since the session's first work-shaped prompt hold no `Reading:` line, do not say what is open or ask the user nothing; once per name per ask and once per session for Reading: the next stop still lacking it drops it and passes, telling the person in one systemMessage line; a request that typed a hands-off mode needs no approval and no question; accounted names leave the ledger. Off: CC_ASK_LEDGER=off (unset: /config option cc_ask_ledger); Reading alone: CC_ASK_LEDGER_READING=off, read by ledger.sh. Fails open.
# Misses: whether "as named", "(you approved)" or the Reading sentence is true (the model's word, agent-graded), whether the question was about the open choices, came after Reading or was answered, and a later turn quietly undoing an accounted name it does not name again. Silent with no ledger, no final message, for Reading with no readable transcript, or, for names only, while the payload's background_tasks lists a subagent, a teammate or a running shell naming a check (owed names wait for a later stop); a check named otherwise is missed.
# Why, limits, history: rationale/derivations/plugin-ask-ledger.md § plugins/ask-ledger/hooks/gate.sh

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
# With <default> on (an on/off switch) false, 0, no or off in any case, spaces around it dropped, prints off; any other <default> (a level, a number) changes nothing.
# The host exports only SAVED options, so <default> must equal the manifest's default.
# Misses: a malformed name, which yields <default>; a variable passed instead of a literal name; a value outside the vocabulary.
cc_option() {
  local v="" opt
  case "${1:-}" in '' | [0-9]* | *[!A-Za-z0-9_]*) printf '%s\n' "${2:-}"; return 0 ;; esac
  v="${!1:-}"
  if [ -z "$v" ] && [ -n "${3:-}" ] && [ -f "$3" ] && [ -r "$3" ]; then
    read -r v _ 2>/dev/null < "$3" || :
  fi
  if [ -z "$v" ]; then
    opt="CLAUDE_PLUGIN_OPTION_$1"; v="${!opt:-}"
    case "$v" in true) v=on ;; false) v=off ;; esac
  fi
  [ -n "$v" ] || v="${2:-}"
  if [ "${2:-}" = on ]; then
    opt="${v#"${v%%[![:space:]]*}"}"; opt="${opt%"${opt##*[![:space:]]}"}"
    case "$opt" in [Ff][Aa][Ll][Ss][Ee] | 0 | [Nn][Oo] | [Oo][Ff][Ff]) v=off ;; esac
  fi
  printf '%s\n' "$v"
  return 0
}

verdict() { # prints the stop's JSON from $missing, $swapped, $again, $kept, $rgap and $rdrop: a block, a line for the person, or nothing
  local dropped="" reason="" lead sm=""
  [ -z "$again" ] || dropped="ccm-guard: after one block the reply still does not say what happened to $again; it will not ask again, so treat those as unverified."
  [ -z "$kept" ] || dropped="$dropped${dropped:+
}ccm-guard: after one block the reply still swaps or drops $kept without your yes; it will not ask again, so say if you want it as named."
  [ -z "$rdrop" ] || dropped="$dropped${dropped:+
}$rdrop"
  if [ -z "$missing$swapped$rgap" ]; then [ -z "$dropped" ] || jq -cn --arg m "$dropped" '{systemMessage:$m}'; return 0; fi
  case "$rgap" in
    line) reason='ccm-guard: your first reply to this request does not restate the ask. Put this line before any question or work:'; sm="the first reply does not restate the ask in a Reading line" ;;
    open) reason='ccm-guard: your Reading line does not say which choices are still open. Write it again:'; sm="the Reading line does not say what is still open" ;;
    ask) reason='ccm-guard: your first reply to this request asks the user nothing.'; sm="the first reply asks you nothing about the request" ;;
  esac
  case "$rgap" in line | open) reason="$reason
  \`Reading: <the ask in one sentence>. Open: <each choice the user has not made, or nothing>\`" ;; esac
  if [ -n "$rgap" ]; then
    [ -n "$rquiet" ] || reason="$reason
  Ask about each open choice they did not hand to you with AskUserQuestion: 2-4 options, what each gains and costs, one marked (Recommended) with why; nothing open: ask them to confirm the reading. A choice you already made without them is open too. No dialog or no answer: write the questions in the reply and stop."
    reason="$reason
"
  fi
  if [ -n "$missing" ]; then
    # The verdict leads the retry: it is the last thing the user reads, and name lines alone made users re-ask.
    lead="Restate the answer's one-line verdict first"
    [ -z "$rgap" ] || lead="After that, restate the answer's one-line verdict"
    reason="$reason$(printf 'ccm-guard: your final reply does not say what happened to %s, which the request named. %s, then one line per name, then stop again:\n  `<name>: as named` | `<name>: substituted → what, why%s` | `<name>: omitted → why%s` | `<name>: pending → what remains`\n  A substitution you never raised is "substituted", not "as named".' "$missing" "$lead" "$yes" "$yes")
"
    sm="$sm${sm:+, and }the reply does not say what happened to $missing"
  fi
  if [ -n "$swapped" ]; then
    reason="${reason}ccm-guard: your final reply swaps or drops $swapped, which the request named, with no yes from the user on the line. That is their choice: ask with AskUserQuestion, with keeping it as named and each alternative as options, what each gains and costs, one marked (Recommended) with why. After their yes end the line with \`(you approved)\`; no answer: \`<name>: pending → the question\`.
"
    sm="$sm${sm:+, and }the reply swaps or drops $swapped without your yes"
  fi
  reason="${reason}ccm-guard: CC_ASK_LEDGER=off turns this check off."
  [ -z "$rgap" ] || reason="$reason Setting cc_ask_ledger_reading to false in /config drops only the Reading line."
  jq -cn --arg r "$reason" --arg m "ccm-guard sent the turn back: $sm.${dropped:+
$dropped}" '{decision:"block",reason:$r,systemMessage:$m}'
}

# fate <name>: what the final reply says of it, from the first status word after the name on each line: ok, swapped (substituted or omitted with no yes on the line), or nothing.
fate() {
  local esc l out=""
  esc=$(printf '%s' "$1" | sed 's/[][\.*^$/|+?(){}]/\\&/g')
  while IFS= read -r l; do
    case "$(printf '%s\n' "$l" | grep -ioE '\b(as named|substituted|omitted|pending)\b' | head -n 1 | tr 'A-Z' 'a-z')" in
      '') ;;
      substituted | omitted)
        if [ -n "$free" ] || printf '%s\n' "$l" | grep -qi '(you approved'; then echo ok; return 0; fi
        out=swapped ;;
      *) echo ok; return 0 ;;
    esac
  done < <(printf '%s\n' "$final" | grep -ioE "$esc.*")
  printf '%s' "$out"
}

{
  command -v jq >/dev/null 2>&1 || exit 0
  [ "$(cc_option CC_ASK_LEDGER on)" = "off" ] && exit 0
  input=$(cat)
  ctx=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null) || exit 0
  [ -n "$ctx" ] || exit 0
  key=$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)
  dir="${TMPDIR:-/tmp}/cc-ask-ledger-$key"
  free=""; yes=" (you approved)"
  [ ! -e "$dir/free" ] || { free=1; yes=""; }
  rstate=""; roff=0; rquiet=""
  [ -f "$dir/reading" ] && read -r rstate roff rquiet _ < "$dir/reading"
  case "$rstate" in owed | asked) ;; *) rstate="" ;; esac
  case "$roff" in '' | *[!0-9]*) roff=0 ;; esac
  [ -s "$dir/entries" ] || [ -n "$rstate" ] || exit 0

  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  final=$(printf '%s' "$input" | jq -r '.last_assistant_message // empty' 2>/dev/null)
  if [ -z "$final" ] && [ -f "$tp" ]; then
    final=$(jq -r 'select(.type=="assistant") | .message.content | if type=="string" then . else ([.[]? | select(.type=="text") | .text] | join("\n")) end' "$tp" 2>/dev/null | awk 'BEGIN{RS="\0"} {print}' | tail -c 20000)
    last_uuid=$(jq -r 'select(.type=="assistant") | .uuid' "$tp" 2>/dev/null | tail -1)
    [ -n "$last_uuid" ] && final=$(jq -r --arg u "$last_uuid" 'select(.type=="assistant" and .uuid==$u) | .message.content | if type=="string" then . else ([.[]? | select(.type=="text") | .text] | join("\n")) end' "$tp" 2>/dev/null)
  fi
  [ -n "$final" ] || exit 0

  # The Reading line counts in any reply since ledger.sh marked the prompt: written first, it sits above the turn's last message.
  rgap=""; rdrop=""
  if [ -n "$rstate" ]; then
    said=$(printf '%s\n' "$final"; [ ! -f "$tp" ] || tail -n +"$((roff + 1))" "$tp" | LC_ALL=C grep -E '"type": ?"assistant"' \
      | jq -rR 'fromjson? | select(.type=="assistant") | .message.content | if type=="string" then . else (.[]? | if .type=="text" then .text elif .type=="tool_use" and .name=="AskUserQuestion" then "cc:asked" else empty end) end')
    rre='^[[:space:]>*_#-]*reading[*_]*[[:space:]]*:[*_]*[[:space:]]*'
    if ! printf '%s\n' "$said" | grep -qiE "$rre[^[:space:]*_]"; then rgap=line
    elif ! printf '%s\n' "$said" | grep -qiE "($rre(.*[^[:alnum:]_-])?|^[[:space:]>*_#-]*(still )?)open([^[:alnum:]_-]|\$)"; then rgap=open
    # A question mark ending a word counts, one inside a URL or a ternary does not.
    elif [ -z "$rquiet" ] && ! printf '%s\n' "$said" | grep -qE "^cc:asked\$|[[:alnum:])\"'\`]\?([[:space:])*_\"']|\$)"; then rgap=ask
    fi
    if [ -z "$rgap" ]; then
      printf 'done\n' > "$dir/reading"
    # With no transcript to read (claude -p --no-session-persistence), what an earlier reply opened with or asked is unknown.
    elif [ ! -f "$tp" ] || [ ! -r "$tp" ]; then rgap=""
    elif [ "$rstate" = asked ]; then
      printf 'done\n' > "$dir/reading"
      case "$rgap" in line) rdrop="still has no Reading line" ;; open) rdrop="still does not say what is open" ;; ask) rdrop="still asks you nothing" ;; esac
      rdrop="ccm-guard: after one block the first reply $rdrop; it will not ask again this session."; rgap=""
    else
      printf 'asked %s %s\n' "$roff" "$rquiet" > "$dir/reading" || rgap=""
    fi
  fi

  missing=""; swapped=""; owed=""; again=""; kept=""
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    [ "$(fate "$name")" = ok ] || owed="${owed}${name}
"
  done < "$dir/entries"
  printf '%s' "$owed" > "$dir/entries"
  [ -n "$owed" ] || { rm -f "$dir/asked"; verdict; exit 0; }
  # A running background agent hands back and wakes this session, so this reply is interim. So is a running shell that names a check (a worker
  # that ended its turn leaves only its suite's shell listed); a shell that names none may be a server that never ends.
  waiting=$(printf '%s' "$input" | jq -r '[.background_tasks? // [] | .[]? | select(.type == "subagent" or .type == "teammate"
    or (.type == "shell" and .status == "running" and (((.command // "") + " " + (.description // "")) | test("\\b(tests?|testing|suite|phpunit|pest|jest|vitest|pytest|playwright|dusk|phpstan|psalm|eslint|tsc|lint|behavioral-gate|mutation|infection|checks?)\\b"; "i"))))] | length' 2>/dev/null)
  case "$waiting" in '' | 0 | *[!0-9]*) ;; *) verdict; exit 0 ;; esac

  # One block per name per ask: a name the last block asked about leaves the ledger, so a word no reply can account for never loops the turn.
  ask=""
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    if grep -qixF -- "$name" "$dir/asked" 2>/dev/null; then
      if [ "$(fate "$name")" = swapped ]; then kept="${kept}${kept:+, }$name"; else again="${again}${again:+, }$name"; fi
      continue
    fi
    if [ "$(fate "$name")" = swapped ]; then swapped="${swapped}${swapped:+, }$name"; else missing="${missing}${missing:+, }$name"; fi
    ask="${ask}${name}
"
  done < "$dir/entries"
  # A failed write would let the next stop ask about the same names again, so it withholds their block.
  if printf '%s' "$ask" > "$dir/asked"; then printf '%s' "$ask" > "$dir/entries"; else missing=""; swapped=""; again=""; kept=""; fi
  verdict
  exit 0
} 2>/dev/null
exit 0
