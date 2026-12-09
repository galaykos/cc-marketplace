#!/bin/bash
# PostToolUse on Edit/Write/MultiEdit outside a live run (an active-run.json under 24 h old naming this session or none, on this branch with a card open): asks once per request when 12+ files (p90 of measured edit-turns) were edited since the last human prompt and at least half go unnamed in it; new-directory files and breadth words ("rename", "everywhere") exempt.
# The prompt is candor gate.sh's `human`: no meta line, compact summary or tool result, no text opening `<`, [SYSTEM NOTIFICATION, Stop hook feedback:, Caveat: or Another Claude session sent; read back at most 8 MiB, past which it says it could not find it.
# Misses: depth inside a named file, a fan-out's total, a request built over several messages, wide phrasings off the word list; advisory. CC_REMIND=off or CC_DRIFT=off, else /config cc_remind / cc_drift; fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/drift.sh

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    (CDPATH= cd -- "$1/$up" 2>/dev/null && pwd) && return 0
  fi
  if [ -n "$pd" ] && [ -d "$pd" ]; then
    case "$1/" in "$pd"/*) printf '%s\n' "$pd"; return 0 ;; esac
  fi
  printf '%s\n' "$1"
}

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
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
  printf '%s\n' "$v"
  return 0
}

# Plugins before 2026-11-14 kept run state in .claude/task-runner/: copied once while the new dir is absent, never iso/ (git worktrees), the old dir left as it was.
tr_state_dir() {
  local new="$1/.cc-artifacts/task-runner" old="$1/.claude/task-runner" tmp="$1/.cc-artifacts/.task-runner.$$" e
  if [ ! -d "$new" ] && [ -d "$old" ] && mkdir -p "$tmp" 2>/dev/null; then
    for e in "$old"/* "$old"/.[!.]*; do
      [ -e "$e" ] && [ "${e##*/}" != iso ] || continue
      cp -Rp "$e" "$tmp/" 2>/dev/null || :
    done
    [ -d "$new" ] || mv "$tmp" "$new" 2>/dev/null || :
    rm -rf "$tmp"
  fi
  printf '%s\n' "$new"
}

{
  [ "$(cc_option CC_REMIND on)" = "off" ] && exit 0
  [ "$(cc_option CC_DRIFT on)" = "off" ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0

  input=$(cat) || exit 0
  [ -n "$input" ] || exit 0
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)
  case "$tool" in Edit|Write|MultiEdit) ;; *) exit 0 ;; esac

  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  # `-d`, not just `-n`: the mkdir below would recreate a project directory the user deleted; no directory means no state to keep.
  [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0

  # Nothing in .cc-artifacts/task-runner/ belongs in a commit: the first hook to see the directory makes it ignore itself.
  tr_dir=$(tr_state_dir "$root")
  if [ -d "$tr_dir" ] && [ ! -e "$tr_dir/.gitignore" ]; then printf '*\n' > "$tr_dir/.gitignore" 2>/dev/null; fi

  # A live run, not a scope file, hands the turn to scope.sh: a leftover scope.json would mute both hooks. Live: touched
  # within RUN_TTL_MINUTES and owned by this session or none, so an abandoned or another session's run mutes nothing.
  # And only where scope.sh checks (its own two tests, copied): this branch or a detached HEAD, and a card still open.
  RUN_TTL_MINUTES=1440
  run="$tr_dir/active-run.json"
  if [ -r "$run" ] && [ -n "$(find "$run" -prune -mmin -"$RUN_TTL_MINUTES" 2>/dev/null)" ]; then
    owner=$(jq -r '.session_id? // empty' "$run" 2>/dev/null)
    sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
    if [ -z "$owner" ] || [ -z "$sid" ] || [ "$owner" = "$sid" ]; then
      mute=1
      run_branch=$(jq -r '.branch // empty' "$run" 2>/dev/null)
      here=$(git -C "$root" symbolic-ref -q HEAD 2>/dev/null) && here=${here#refs/heads/} || here=""
      [ -n "$run_branch" ] && [ -n "$here" ] && [ "$run_branch" != "$here" ] && mute=0
      run_index=$(jq -r '.index_path // empty' "$run" 2>/dev/null)
      case "$run_index" in '') ;; /*) ;; *) run_index="$root/$run_index" ;; esac
      if [ "$mute" = 1 ] && [ -n "$run_index" ] && [ -r "$run_index" ]; then
        open=$(bash "$(dirname "$0")/../scripts/card-status.sh" --index "$run_index" --list --words 2>/dev/null |
          awk -F'\t' '{ t++; if ($2 != "done" && $2 != "parked" && $2 != "skipped") o++ } END { if (t > 0) print o + 0 }')
        [ "$open" = 0 ] && mute=0
      fi
      [ "$mute" = 0 ] || exit 0
    fi
  fi

  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  [ -n "$tp" ] && [ -r "$tp" ] || exit 0            # no transcript → nothing to compare against

  # The threshold is the p90 of 169 measured edit-turns; re-derive it from your own transcripts before changing it.
  DRIFT_FLOOR=12          # p90 of 169 measured edit-turns; see the header
  UNNAMED_RATIO=2         # at least half the files unnamed in the ask (1/N where N=2)
  TAIL_MAX_BYTES=8388608  # 8 MiB: how far back the request is looked for; past it, drift says so rather than guess
  TAIL_FIRST_BYTES=262144 # the first read; each miss reads four times as much, up to TAIL_MAX_BYTES

  # The request is the last human prompt, as candor gate.sh's CLOSING_JQ `human` defines it: a Stop hook's feedback, a compact
  # summary, a slash command's <command-name> wrapper or a notification is no request. Lines are read raw and parsed one by
  # one (`fromjson?`), so a line cut by the byte window or still being written is skipped, never fatal. Prints "A <ask as JSON>",
  # then "F <path>" per file edited since and "C <path>" per file created since; with no human prompt, "N <files edited>".
  TURN_JQ='
    def atext: [(.message.content // [])[]? | select(type == "object" and .type == "text") | .text] | join("\n");
    def utext: if (.message.content | type) == "string" then .message.content else atext end;
    def lead: utext | ltrimstr(" ") | ltrimstr("\n");
    def human: .type == "user" and (.isMeta != true) and (.isCompactSummary | not)
      and ([(.message.content // [])[]? | select(type == "object" and .type == "tool_result")] | length) == 0
      and (lead | (startswith("<") or startswith("[SYSTEM NOTIFICATION") or startswith("Stop hook feedback:")
                   or startswith("Caveat:") or startswith("Another Claude session sent")) | not);
    def edited: [.[] | .message.content // [] | if type == "array" then .[] else empty end
      | select(type == "object" and .type == "tool_use")
      | select(.name == "Edit" or .name == "Write" or .name == "MultiEdit")
      | .input.file_path // empty | strings] | unique;
    [inputs | fromjson? | select(type == "object")] as $e
    | ([range(0; $e | length) | select($e[.] | human)] | last) as $h
    | if $h == null then "N " + ($e | edited | length | tostring)
      else "A " + ($e[$h] | utext | tojson),
        ($e[$h + 1:] | edited | .[] | "F " + .),
        ($e[$h + 1:][] | .toolUseResult | select(type == "object" and .type == "create") | .filePath // empty | strings | "C " + .)
      end'
  size=$(wc -c < "$tp" 2>/dev/null | tr -d ' ')
  case "$size" in '' | *[!0-9]*) exit 0 ;; esac
  n=$TAIL_FIRST_BYTES
  while :; do
    [ "$n" -lt "$TAIL_MAX_BYTES" ] || n=$TAIL_MAX_BYTES
    if [ "$size" -le "$n" ]; then
      since=$(jq -nrR "$TURN_JQ" < "$tp" 2>/dev/null) || exit 0; whole=1
    else
      # The first line of a byte window is cut mid-line: dropped, so the window starts at a line of its own.
      since=$(tail -c "$n" "$tp" 2>/dev/null | tail -n +2 | jq -nrR "$TURN_JQ" 2>/dev/null) || exit 0; whole=0
    fi
    case "$since" in A\ *) break ;; esac
    [ "$whole" = 0 ] && [ "$n" -lt "$TAIL_MAX_BYTES" ] || break
    n=$((n * 4))
  done
  far="$tr_dir/drift-far-$(printf '%s' "$tp" | cksum 2>/dev/null | cut -d' ' -f1)"
  case "$since" in
    A\ *) [ ! -e "$far" ] || rm -f "$far" 2>/dev/null ;;
    N\ *)
      # No human prompt in the whole transcript: nothing to compare against. One past the bound: say so, once per such stretch.
      [ "$whole" = 0 ] || exit 0
      count=${since#N }
      case "$count" in '' | *[!0-9]*) exit 0 ;; esac
      [ "$count" -ge "$DRIFT_FLOOR" ] || exit 0
      [ -e "$far" ] && exit 0
      mkdir -p "$tr_dir" 2>/dev/null && [ -w "$tr_dir" ] || exit 0
      [ -e "$tr_dir/.gitignore" ] || printf '*\n' > "$tr_dir/.gitignore" 2>/dev/null
      : > "$far" 2>/dev/null || exit 0
      jq -cn --arg ctx "$(printf 'task-runner: %s files were edited in the last 8 MiB of this transcript, and the request they answer lies further back, so drift cannot check them against it and does not guess from an older line. Whether each was asked for is yours to say. (Advisory; CC_DRIFT=off silences it.)' "$count")" \
        '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}'
      exit 0 ;;
    *) exit 0 ;;
  esac

  ask=$(printf '%s\n' "$since" | sed -n '1s/^A //p' | jq -r '. // ""' 2>/dev/null)
  [ -n "$ask" ] || exit 0
  files=$(printf '%s\n' "$since" | sed -n 's/^F //p')
  count=$(printf '%s\n' "$files" | grep -c . 2>/dev/null)
  [ "${count:-0}" -ge "$DRIFT_FLOOR" ] || exit 0

  # Files in a directory holding only files this request created are the ask's new feature, not strays.
  created=$( { printf '%s\n' "$since" | sed -n 's/^C //p'
    printf '%s' "$input" | jq -r 'select(.tool_response.type? == "create") | .tool_input.file_path // empty' 2>/dev/null
  } | grep . | sort -u)
  if [ -n "$created" ]; then
    nc=$(printf '%s\n' "$created" | grep -c .)
    kept=""; newdirs=""; olddirs=""
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      d=$(dirname "$f")
      if printf '%s\n' "$created" | grep -qxF -- "$f"; then
        case "$d/" in "$root"/?*/) ;; *) olddirs="$olddirs$d
" ;; esac
        if ! printf '%s' "$newdirs$olddirs" | grep -qxF -- "$d"; then
          listed=$(find "$d" -type f 2>/dev/null | head -n $((nc + 1)))
          if [ -n "$listed" ] && [ -z "$(printf '%s\n' "$listed" | grep -vxF -- "$created")" ]; then newdirs="$newdirs$d
"; else olddirs="$olddirs$d
"; fi
        fi
        printf '%s' "$newdirs" | grep -qxF -- "$d" && continue
      fi
      kept="$kept$f
"
    done <<EOF
$files
EOF
    files=$kept
    count=$(printf '%s' "$files" | grep -c . 2>/dev/null)
    [ "${count:-0}" -ge "$DRIFT_FLOOR" ] || exit 0
  fi

  printf '%s' "$ask" | grep -qiE '\b(everywhere|every file|all (the )?(files|of them)|across the|entire|whole (repo|codebase|project)|rename|migrate|sweep|bulk|each of|throughout|codebase-wide|repo-wide)\b' && exit 0

  unnamed=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    b=$(basename "$f")
    printf '%s' "$ask" | grep -qF "$b" || unnamed=$((unnamed + 1))
  done <<EOF
$files
EOF
  [ $((unnamed * UNNAMED_RATIO)) -ge "$count" ] || exit 0

  # One question per user message, keyed on transcript and ask, hashed: a raw path in a filename names parents that never exist.
  ctx=$(printf '%s%s' "$tp" "$ask" | cksum 2>/dev/null | cut -d' ' -f1)
  [ -n "$ctx" ] || exit 0
  dir="$tr_dir"
  mkdir -p "$dir" 2>/dev/null || exit 0
  [ -w "$dir" ] || exit 0
  [ -e "$dir/.gitignore" ] || printf '*\n' > "$dir/.gitignore" 2>/dev/null
  marker="$dir/drift-$ctx"
  [ -e "$marker" ] && exit 0
  : > "$marker" 2>/dev/null || exit 0

  msg=$(printf 'task-runner: %s files edited since the request, %s of them not named in it. Breadth is not wrongness — a wide change can be exactly right. The question is whether each of those files was asked for, implied by what was asked, or picked up on the way past. If some were picked up, say so now rather than at the end. (Advisory: counts breadth only, never depth — an unasked refactor inside a named file is invisible to this. CC_DRIFT=off silences it.)' \
    "$count" "$unnamed")
  jq -cn --arg ctx "$msg" \
    '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}'
} 2>/dev/null
exit 0
