#!/bin/bash
# PreToolUse on Agent, Task, Write, Edit, MultiEdit, Bash: asks the user (CC_AVERT=notify, or a request that typed a hands-off mode: a note to the user and the model instead) before a call whose text declares a substitute or precaution, or names a legal, generic, look-alike or inspired-by term beside a cut cue (skip, avoid, drop, instead, omit…) in one clause, and no human turn or dialog answer contains it. Once per term per session: a note counts when shown, a question once PostToolUse or PostToolUseFailure shows the asked call ran, so a refused call asks again.
# Skips a line a whole-file Write re-sends from the file as it stands, a topic term with no cut cue in its clause or in a write to an auto-memory note (.claude/projects/*/memory/), a Bash git commit message or gh pr create|edit body. Misses a hedge outside its vocabulary or with its cue in another clause, an avert that never names its reason, a hedge a subagent's dispatch already wrote; asks when the transcript is missing, and on every call when the payload has no tool_use_id or the Post events are not wired; a hands-off mode is known only while ledger.sh runs (CC_ASK_LEDGER). An ask is a deny in -p. No jq or a bad payload: silent. CC_AVERT=off disables; unset, /config cc_avert (default on).
# Why, limits, history: rationale/derivations/plugin-candor.md § plugins/candor/hooks/avert.sh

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

MARKER_TTL_MIN=1440

# A commit message or PR body records a hedge already made: drop a git commit or gh pr create|edit span to the next ; & | or line end, and the heredoc bodies it opens; a ; & | inside the quoted message leaves the rest scanned (it asks).
unbody() {
  LC_ALL=C awk 'BEGIN { qi = 1 }
    # Quoted text as _, length kept, so a << inside a quoted message opens nothing; a "$( reads the rest of the line unquoted.
    function mask(s,   i, c, q, m) {
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (q == "") { if (c == "\"" || c == "\047") q = c }
        else if (c == q || q == "\"" && c == "$" && substr(s, i + 1, 1) == "(") q = ""
        else { if (c == "\\" && q == "\"") { m = m "_"; i++ }; c = "_" }
        m = m c
      }
      return m
    }
    function queue(s, cut,   w, m) {
      m = mask(s)
      while (match(m, /<<<?-?[ \t]*["\047]?[A-Za-z0-9_.-]+/)) {
        w = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); m = substr(m, RSTART + RLENGTH)
        if (substr(w, 3, 1) == "<") continue
        q[++nq] = w; qd[nq] = (substr(w, 3, 1) == "-"); qx[nq] = cut; sub(/^<<-?[ \t]*["\047]?/, "", q[nq])
      }
    }
    qi <= nq {
      u = $0; if (qd[qi]) sub(/^\t+/, "", u)
      if (u == q[qi]) { held = ""; qi++; next }
      if (qx[qi]) held = held $0 "\n"; else print
      next
    }
    {
      s = $0; out = ""
      while (match(s, /(^|[;&|(])[ \t]*(git([ \t]+-[cC][ \t]+[^ \t;&|]+|[ \t]+-[^ \t;&|]+)*[ \t]+commit|gh[ \t]+pr[ \t]+(create|edit))([ \t;&|)]|$)/)) {
        k = RSTART + index(substr(s, RSTART, RLENGTH), "g") - 1
        out = out substr(s, 1, k - 1) " "; queue(substr(s, 1, k - 1), 0)
        s = substr(s, k); e = match(s, /[;&|]/)
        queue(e ? substr(s, 1, e - 1) : s, 1); s = e ? substr(s, e) : ""
      }
      queue(s, 0); print out s
    }
    END { printf "%s", held }'
}

{
  command -v jq >/dev/null 2>&1 || exit 0
  mode=$(cc_option CC_AVERT on)
  [ "$mode" = "off" ] && exit 0
  tmp="${TMPDIR:-/tmp}"

  input=$(cat)
  # After a call: turn its pending mark, cc-avert-ask-<call>-<term>, into the term's own. Quotes inside a JSON string are escaped, so this text is only ever the payload's own field.
  case "$input" in *'"hook_event_name":"PostToolUse'*)
    set -- "$tmp"/cc-avert-ask-*
    [ -d "$1" ] || exit 0
    call=$(printf '%s' "$input" | jq -r '(.transcript_path // .session_id // "") + "|" + (.tool_use_id // "")' 2>/dev/null | cksum | cut -d' ' -f1)
    for p in "$tmp/cc-avert-ask-$call"-*; do
      [ -d "$p" ] && mkdir -p "$tmp/cc-avert-${p##*-}" && rmdir "$p"
    done
    exit 0 ;;
  esac
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in
    Agent|Task) text=$(printf '%s' "$input" | jq -r '.tool_input.prompt // empty' 2>/dev/null); what="dispatch prompt" ;;
    Write)      text=$(printf '%s' "$input" | jq -r '.tool_input.content // empty' 2>/dev/null); what="file" ;;
    Edit)       text=$(printf '%s' "$input" | jq -r '.tool_input.new_string // empty' 2>/dev/null); what="edit" ;;
    MultiEdit)  text=$(printf '%s' "$input" | jq -r '[.tool_input.edits[]?.new_string // empty] | join(" ")' 2>/dev/null); what="edit" ;;
    Bash)       text=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null); what="command" ;;
    *) exit 0 ;;
  esac
  [ -n "$text" ] || exit 0
  # A whole-file Write re-sends what the file already held (a CHANGELOG, a rule table): judge only the lines it did not.
  if [ "$tool" = Write ]; then
    fp=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
    case "$fp" in /*) ;; ?*) fp="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)/$fp" ;; esac
    if [ -n "$fp" ] && [ -f "$fp" ] && [ -r "$fp" ] && [ "$(wc -c < "$fp")" -lt 2000000 ]; then
      text=$(printf '%s\n' "$text" | LC_ALL=C awk 'NR == FNR { seen[$0]; next } !($0 in seen)' "$fp" - 2>/dev/null)
      [ -n "$text" ] || exit 0
    fi
  fi

  # "instead of X use Y" and "avoid N+1" stay silent: "instead of" needs the real or official thing, "to avoid" a legal or rights object.
  swap='(instead of|rather than|in place of) (the |any )?(real|official|licensed|branded) |as a precaution|to (avoid|sidestep|steer clear of) (any |the )?(legal|licen|copyright|trademark|ip |brand|rights|infring)'
  # These name a subject as often as a reason (a risk list, a homoglyph probe, a credits line): they ask only beside a cut cue in one clause, never in a memory note, which records a decision already made.
  topic='(original|invented|made-up|fictional|placeholder|stand-in|look-?alike) (mascot|character|creature|design|version|substitute|logo|brand|name|asset|art)s?|not (a )?cop(y|ies) of|to (be|stay|play it) safe|trademark|copyright|infring|licen[cs](e|ing) (concern|risk|issue|reason)|legal(ly)? (risk|reason|concern|safe|issue)|generic (mascot|character|creature|design|version|substitute|logo|brand|name|asset|art)s?|look-?alike|inspired[- ]by'
  cut="(^|[^a-z])(skip|won'?t|won’t|will not|not include|(do(es)?n'?t|don’t|do(es)? not) (include|use|add|ship|show|copy|reference)|without the|leave out|left out|leav(e|ing) (it|them) out|drop(s|ped|ping)?([^a-z]|\$)|out of scope|avoid|instead|rather than|in place of|defer|omit|exclud(e|es|ed|ing)|steer clear|sidestep)"
  printf '%s' "$text" | grep -qiE "$swap|$topic" || exit 0
  mem=0
  case "$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)" in */.claude/projects/*/memory/*) mem=1 ;; esac
  if [ "$tool" = Bash ]; then text=$(printf '%s\n' "$text" | unbody); fi
  term=$(printf '%s\n' "$text" | LC_ALL=C awk -v s="$swap" -v t="$topic" -v c="$cut" -v m="$mem" '{
    n = split($0, p, /[.!?;]([ \t]+|$)/)
    for (i = 1; i <= n; i++) { l = tolower(p[i]); if (match(l, s) || !m && l ~ c && match(l, t)) { print substr(p[i], RSTART, RLENGTH); exit } }
  }')
  [ -n "$term" ] || exit 0
  stem=$(printf '%s' "$term" | tr 'A-Z' 'a-z' | cut -c1-8)

  transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  if [ -n "$transcript" ] && [ -f "$transcript" ]; then
    # Human turns and the options they picked in a dialog: any other tool_result is skipped, so a worker's report cannot launder a hedge into "the user said it".
    jq -r 'select(.type=="user" and (.isSidechain|not)) | (.message.content
           | if type=="string" then . else ([.[]? | select(.type=="text") | .text] | join(" ")) end),
             (.toolUseResult | objects | .answers | objects | .[] | tostring)' \
       "$transcript" 2>/dev/null | grep -qiF "$stem" && exit 0
  fi

  ctx="${transcript:-$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)}"
  [ -n "$ctx" ] || exit 0
  key=$(printf '%s|%s' "$ctx" "$stem" | cksum | cut -d' ' -f1)
  find "$tmp" -maxdepth 1 -name 'cc-avert-*' -type d -mmin +"$MARKER_TTL_MIN" -exec rmdir {} + 2>/dev/null
  # A hands-off mode the user typed (ledger.sh's mark) lets Claude decide and log: nobody waits at a prompt. Its notes count apart, so a later request still asks.
  [ ! -e "$tmp/cc-ask-ledger-$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)/free" ] || { mode=free; key=$key-free; }
  [ ! -e "$tmp/cc-avert-$key" ] || exit 0

  ask="ask with AskUserQuestion"; none=" No answer: leave that part undone and put the question in your reply."
  [ -z "$(printf '%s' "$input" | jq -r '.agent_id // empty' 2>/dev/null)" ] || { ask="leave that part undone and return the question to your caller under QUESTIONS"; none=""; }
  ask="$ask, with what they named and each alternative as options, what each gains and costs, one marked (Recommended) with why"
  if [ "$mode" != notify ] && [ "$mode" != free ]; then
    id=$(printf '%s' "$input" | jq -r '.tool_use_id // empty' 2>/dev/null)
    [ -z "$id" ] || mkdir "$tmp/cc-avert-ask-$(printf '%s|%s\n' "$ctx" "$id" | cksum | cut -d' ' -f1)-$key" 2>/dev/null
    reason="ccm-guard: this $what says \"$term\", so it may do less than you asked, for a reason you did not give. Allow it if that is what you want: this term is then not asked about again this session. Refuse it, and Claude has to ask you what to do instead. CC_AVERT=notify turns this question into a note; CC_AVERT=off disables this guard."
    note="ccm-guard asked the user about \"$term\" in this $what. If the call was refused or nobody could answer, do not reword it and try again: $ask.$none"
    jq -cn --arg r "$reason" --arg n "$note" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r,additionalContext:$n}}' 2>/dev/null
    exit 0
  fi
  mkdir "$tmp/cc-avert-$key" 2>/dev/null || exit 0
  todo="Doing less than what they named is their call. Unless they already decided it, before you go on $ask. This term is not flagged again this session."
  [ "$mode" != free ] || todo="This hands-off run may decide it: log the decision."
  reason="ccm-guard: noted, not asked: this $what adds a hedge the user never raised (\"$term\"). $todo CC_AVERT=on asks the user instead; CC_AVERT=off disables this guard."
  jq -cn --arg r "$reason" '{systemMessage:$r,hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$r}}' 2>/dev/null
} 2>/dev/null
exit 0
