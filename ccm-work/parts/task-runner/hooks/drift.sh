#!/bin/bash
# PostToolUse on Edit/Write/MultiEdit outside a live run (templates/blocks/run-live.md: under 24 h idle, this session's or none, this branch, a card open): asks once per request when 12+ files (p90 of measured edit-turns) were edited since the last human prompt and at least half go unnamed in it; new-directory files and breadth words ("rename", "everywhere") exempt.
# The prompt is candor gate.sh's `human` after leading IDE-context text is dropped, or a slash command with arguments; read back at most 8 MiB, past which it says once it could not find it and then reads only what is written after.
# Misses: depth inside a named file, a fan-out's total, a request built over several messages, wide phrasings off the word list; advisory. CC_REMIND=off or CC_DRIFT=off, else /config cc_remind / cc_drift; fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/drift.sh

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares. A <cwd> that is a link into
# a work tree: the parent of <cwd> that is git's toplevel, as <cwd> spells it, else (a link from outside it) its real path.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up top d pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    if top=$(CDPATH= cd -- "$1/$up" 2>/dev/null && pwd); then
      # The shell's .. leaves a link by the link's own path, git's by the directory it names.
      if ! [ "$top" -ef "$1/$up" ]; then
        d="$1"
        while [[ "$d" == ?*/* ]]; do
          d="${d%/*}"
          [ "$d" -ef "$1/$up" ] && { printf '%s\n' "$d"; return 0; }
        done
        top=$(CDPATH= cd -P -- "$1/$up" 2>/dev/null && pwd -P) || top="$1"
      fi
      printf '%s\n' "$top"; return 0
    fi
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

# Shared block templates/blocks/run-live.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/run-live.md
# cc_run_live <tr_dir> <root> <session_id> <card-status.sh>: status 0 when <tr_dir>/active-run.json is a live run: it, its index or a
# scope file there modified within cc_run_ttl_min, naming <session_id> or no session (or no <session_id> given), registered on the branch
# <root> has checked out (or HEAD detached), and its index unreadable or holding a card whose status word is not in --closed.
# cc_run_scopes <tr_dir>: each scope.json or scope-*.json there not older than active-run.json, one per line.
# Misses: a run idle past the TTL (no write to any of those); a scope path holding a newline.
cc_run_ttl_min=1440
cc_run_live() {
  local run="$1/active-run.json" idx owner rb here closed open
  [ -r "$run" ] || return 1
  idx=$(jq -r '.index_path? // empty' "$run" 2>/dev/null)
  case "$idx" in '') ;; /*) ;; *) idx="$2/$idx" ;; esac
  [ -n "$idx" ] && [ -r "$idx" ] || idx=""
  # -L: card-status.sh writes a symlinked index at its target, so the link's own mtime never moves.
  [ -n "$(find -L "$run" ${idx:+"$idx"} "$1"/scope.json "$1"/scope-*.json -prune -mmin -"$cc_run_ttl_min" 2>/dev/null)" ] || return 1
  owner=$(jq -r '.session_id? // empty' "$run" 2>/dev/null)
  [ -z "$owner" ] || [ -z "$3" ] || [ "$owner" = "$3" ] || return 1
  rb=$(jq -r '.branch? // empty' "$run" 2>/dev/null)
  here=$(git -C "$2" symbolic-ref -q HEAD 2>/dev/null) && here=${here#refs/heads/} || here=""
  [ -z "$rb" ] || [ -z "$here" ] || [ "$rb" = "$here" ] || return 1
  [ -n "$idx" ] || return 0
  closed=$(bash "$4" --closed 2>/dev/null) || closed=""
  open=$(bash "$4" --index "$idx" --list --words 2>/dev/null |
    awk -F'\t' -v C=" $closed " '{ t++; if (!index(C, " " $2 " ")) o++ } END { if (t > 0) print o + 0 }')
  [ "$open" != 0 ]
}
cc_run_scopes() {
  local run="$1/active-run.json" s
  for s in "$1"/scope.json "$1"/scope-*.json; do
    [ -r "$s" ] || continue
    # bash before 5 reads -nt to the whole second; find -newer decides when neither direction holds.
    if [ "$run" -nt "$s" ] || { ! [ "$s" -nt "$run" ] && [ -n "$(find -L "$run" -prune -newer "$s" 2>/dev/null)" ]; }; then continue; fi
    printf '%s\n' "$s"
  done
}

# Shared block templates/blocks/human-prompt.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/human-prompt.md
# cc_human_jq prints jq definitions over one transcript entry, for a filter to put first: atext (its text blocks, joined),
#   utext (its text, a string or blocks), lead (utext less one leading space or newline), ide_skip (a user entry with its leading
#   <ide_…>…</ide_…> context cut, kept whole when that is all it holds), human (a message the user typed: type user, not isMeta,
#   no isCompactSummary or tool_result, and lead opening with no harness frame: a task notification, a slash or local command's tags,
#   a system reminder, a relayed <hc from=…> or <relay from=…> prompt, IDE context alone, the Create PR button, a ! shell line or its
#   output, another session's or a CI event, [SYSTEM NOTIFICATION, Stop hook feedback:, Caveat:), cmd_args (a slash command's
#   <command-args> text) and typed (a slash command: no compaction summary, lead opening with <command-message> or <command-name>,
#   cmd_args holding more than blanks): `human or typed` is the person asking. ide_skip goes first.
# Misses: a harness frame not in that list, read as typed; a subagent's prompt (isSidechain), which a caller that can see one rules out.
cc_human_jq() {
  printf '%s\n' '
  def atext: [(.message.content // [])[]? | select(type == "object" and .type == "text") | .text] | join("\n");
  def utext: if (.message.content | type) == "string" then .message.content else atext end;
  def lead: utext | ltrimstr(" ") | ltrimstr("\n");
  def human: .type == "user" and (.isMeta != true) and (.isCompactSummary | not)
    and ([(.message.content // [])[]? | select(type == "object" and .type == "tool_result")] | length) == 0
    and (lead as $l | any("<task-notification", "<command-name>", "<command-message>", "<command-args>", "<local-command-",
      "<system-reminder>", "<hc from=", "<relay from=", "<ide_", "<create-pr-command>", "<bash-input>", "<bash-stdout>", "<bash-stderr>",
      "<agent-message", "<cross-session-message", "<ci-monitor-event", "<side-sessions-event", "[SYSTEM NOTIFICATION",
      "Stop hook feedback:", "Caveat:", "Another Claude session sent"; . as $p | $l | startswith($p)) | not);
  def cmd_args: [utext | capture("<command-args>(?<a>[\\s\\S]*?)</command-args>") | .a] | first // "";
  def typed: .type == "user" and (.isMeta != true) and (.isCompactSummary | not) and (.message.content | type == "string")
    and (lead | startswith("<command-message>") or startswith("<command-name>")) and (cmd_args | test("\\S"));
  def ide_skip: if .type == "user" and (.message.content | if type == "string" then contains("<ide_")
      elif type == "array" then any(.[]; type == "object" and .type == "text" and (.text | type == "string" and contains("<ide_")))
      else false end) then .message.content |= (
      def strip: sub("^\\s*(<ide_[a-z_]+>[\\s\\S]*?</ide_[a-z_]+>\\s*)+"; "");
      if type == "string" then (strip as $s | if $s == "" then . else $s end)
      elif type == "array" then ([ .[] | if type == "object" and .type == "text" then .text |= strip else . end
          | select((type == "object" and .type == "text" and .text == "") | not) ] as $s | if ($s | length) == 0 then . else $s end)
      else . end) else . end;'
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

  # A live run owns the turn, scope file or not: an inline run writes none, and its request ("/ccm-work:run …") names no file,
  # so every edit would read as unnamed. A leftover scope.json with no live run mutes neither hook.
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  cc_run_live "$tr_dir" "$root" "$sid" "$(dirname "$0")/../scripts/card-status.sh" && exit 0

  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  [ -n "$tp" ] && [ -r "$tp" ] || exit 0            # no transcript → nothing to compare against

  # The threshold is the p90 of 169 measured edit-turns; re-derive it from your own transcripts before changing it.
  DRIFT_FLOOR=12          # p90 of 169 measured edit-turns; see the header
  UNNAMED_RATIO=2         # at least half the files unnamed in the ask (1/N where N=2)
  TAIL_MAX_BYTES=8388608  # 8 MiB: how far back the request is looked for; past it, drift says so rather than guess
  TAIL_FIRST_BYTES=262144 # the first read; each miss reads four times as much, up to TAIL_MAX_BYTES

  # The request is the last `human or typed` entry after ide_skip (the human-prompt block, its copies held equal by pc_shared_blocks).
  # Lines are read raw and parsed one by one (`fromjson?`), so a line cut by the byte window or still being written is skipped.
  # Prints "A <ask as JSON>", then "F <path>" per file edited since and "C <path>" per file created since; with no request, "N",
  # then "F <path>" per file edited.
  TURN_JQ="$(cc_human_jq)"'
    def edited: [.[] | .message.content // [] | if type == "array" then .[] else empty end
      | select(type == "object" and .type == "tool_use")
      | select(.name == "Edit" or .name == "Write" or .name == "MultiEdit")
      | .input.file_path // empty | strings] | unique;
    [inputs | fromjson? | select(type == "object") | ide_skip] as $e
    | ([range(0; $e | length) | select($e[.] | human or typed)] | last) as $h
    | if $h == null then "N", ($e | edited | .[] | "F " + .)
      else "A " + ($e[$h] | utext | tojson),
        ($e[$h + 1:] | edited | .[] | "F " + .),
        ($e[$h + 1:][] | .toolUseResult | select(type == "object" and .type == "create") | .filePath // empty | strings | "C " + .)
      end'
  size=$(wc -c < "$tp" 2>/dev/null | tr -d ' ')
  case "$size" in '' | *[!0-9]*) exit 0 ;; esac
  # Past the bound with no request found, the marker keeps "<size> <said>", then each file edited, one per line: nothing before <size>
  # is a request, so later calls read only what was written since; a line still being written at <size> is dropped, not read.
  far="$tr_dir/drift-far-$(printf '%s' "$tp" | cksum 2>/dev/null | cut -d' ' -f1)"
  was="" seen="" said=0
  [ -f "$far" ] && { read -r was said; seen=$(cat); } < "$far" 2>/dev/null
  case "$was$said" in '' | *[!0-9]*) was="" seen="" said=0 ;; esac
  if [ -n "$was" ] && [ "$was" -le "$size" ] && [ $((size - was)) -le "$TAIL_MAX_BYTES" ]; then
    cut=$(tail -c +"$was" "$tp" 2>/dev/null | head -c 1)
    since=$(tail -c +$((was + 1)) "$tp" 2>/dev/null | if [ -n "$cut" ]; then tail -n +2; else cat; fi | jq -nrR "$TURN_JQ" 2>/dev/null) || exit 0
    whole=0
  else
    [ -z "$was" ] || { rm -f "$far" 2>/dev/null; was="" seen="" said=0; }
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
  fi
  case "$since" in
    A\ *) [ ! -e "$far" ] || rm -f "$far" 2>/dev/null ;;
    N*)
      # No request in the whole transcript: nothing to compare against. One past the bound: say so, once per such stretch.
      [ "$whole" = 0 ] || exit 0
      seen=$( { printf '%s\n' "$seen"; printf '%s\n' "$since" | sed -n 's/^F //p'; } | grep . | sort -u)
      count=$(printf '%s' "$seen" | grep -c . 2>/dev/null)
      mkdir -p "$tr_dir" 2>/dev/null && [ -w "$tr_dir" ] || exit 0
      [ -e "$tr_dir/.gitignore" ] || printf '*\n' > "$tr_dir/.gitignore" 2>/dev/null
      if [ "$said" = 1 ] || [ "${count:-0}" -lt "$DRIFT_FLOOR" ]; then printf '%s %s\n%s\n' "$size" "$said" "$seen" > "$far" 2>/dev/null; exit 0; fi
      printf '%s 1\n%s\n' "$size" "$seen" > "$far" 2>/dev/null || exit 0
      jq -cn --arg ctx "$(printf 'ccm-work: %s files were edited in the last 8 MiB of this transcript, and the request they answer lies further back, so drift cannot check them against it and does not guess from an older line. Name any file that was not asked for and ask the user whether to keep that change. (Advisory; CC_DRIFT=off silences it.)' "$count")" \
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

  msg=$(printf 'ccm-work: %s files edited since the request, %s of them not named in it. Breadth is not wrongness — a wide change can be exactly right. The question is whether each of those files was asked for, implied by what was asked, or picked up on the way past. If some were picked up, name them now and ask the user which of those changes to keep before editing more. (Advisory: counts breadth only, never depth — an unasked refactor inside a named file is invisible to this. CC_DRIFT=off silences it.)' \
    "$count" "$unnamed")
  jq -cn --arg ctx "$msg" \
    '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}'
} 2>/dev/null
exit 0
