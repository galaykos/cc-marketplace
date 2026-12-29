#!/bin/bash
# PreToolUse on Agent/Task: counts subagent dispatches per session and notes to the user and the model (never a decision) at a soft cap (default 20), then at each doubling; in a registered run on this branch, first at max(cap, cards x 3).
# Misses: spawns outside Agent/Task, cost (dispatches, not tokens), whether the fan-out was wise; a fan-out past its plan is told, not stopped. CC_SPAWN_CAP=<n> or off, else /config cc_spawn_cap; fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/spawn-cap.sh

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

{
  cap=$(cc_option CC_SPAWN_CAP 20)
  case "$cap" in off) exit 0 ;; ''|*[!0-9]*) cap=20 ;; esac
  [ "$cap" -lt 1 ] && exit 0

  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0

  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null) || exit 0
  case "$tool" in Agent|Task) ;; *) exit 0 ;; esac

  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  [ -n "$sid" ] || exit 0
  # context-key-ok: the counter is per SESSION by design — a spawn budget that reset on
  # every prompt would never reach a threshold, which is the whole mechanism.
  key=$(printf '%s' "$sid" | cksum 2>/dev/null | cut -d' ' -f1)
  [ -n "$key" ] || exit 0

  dir="${TMPDIR:-/tmp}/cc-spawn-$key"
  mkdir -p "$dir" 2>/dev/null || exit 0

  # One mkdir per dispatch: mkdir(2) fails on a colliding name and the loop retries; uutils mkdir(1) may not, so a race can undercount by one. Ten tries, then fail open.
  n_try=0
  while :; do
    mkdir "$dir/d-$$-$(date +%s)-$RANDOM-$n_try" 2>/dev/null && break
    n_try=$((n_try + 1))
    [ "$n_try" -ge 10 ] && exit 0
  done
  n=$(ls -1 "$dir" 2>/dev/null | grep -c '^d-' || true)
  case "$n" in ''|*[!0-9]*) exit 0 ;; esac

  # Sweep sessions older than a day so /tmp does not accumulate one dir per session.
  find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'cc-spawn-*' -type d -mtime +1 -exec rm -rf {} + 2>/dev/null

  # No threshold sits below the cap, so the run lookup waits until the count reaches it.
  [ "$n" -ge "$cap" ] || exit 0
  first="$cap"; run=""; plan=""
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  root=$(cc_state_root "$cwd") || root=""
  sent=""; [ -z "$root" ] || sent="$(tr_state_dir "$root")/active-run.json"
  # The run is another branch's only when both names are known and differ; symbolic-ref, since a tag named like the branch makes --abbrev-ref print heads/<branch>.
  if [ -n "$root" ] && [ -r "$sent" ] && sb=$(jq -r '.branch // empty' "$sent" 2>/dev/null) &&
     { cb=$(git -C "$root" symbolic-ref -q HEAD 2>/dev/null); [ $? -ne 1 ] || cb=HEAD; cb=${cb#refs/heads/}; [ -z "$sb" ] || [ -z "$cb" ] || [ "$sb" = "$cb" ]; }; then
    run=$(jq -r '.slug // empty' "$sent" 2>/dev/null); [ -n "$run" ] || run=run
    idx=$(jq -r '.index_path // empty' "$sent" 2>/dev/null)
    idxp="$idx"; case "$idx" in '' | /*) ;; *) idxp="$root/$idx" ;; esac
    cards=0
    [ -n "$idx" ] && [ -r "$idxp" ] &&
      cards=$(bash "$(dirname "$0")/../scripts/card-status.sh" --index "$idxp" --list 2>/dev/null | grep -c .)
    case "$cards" in '' | *[!0-9]*) cards=0 ;; esac
    if [ "$cards" -gt 0 ]; then
      plan="$cards cards in $idx, about $((cards * 3)) dispatches at 3 per card"
      [ $((cards * 3)) -gt "$first" ] && first=$((cards * 3))
    else
      plan="no card index to plan from, so the session threshold of $cap applies"
    fi
  fi

  t="$first"
  while [ "$t" -lt "$n" ]; do t=$((t * 2)); done
  [ "$n" -eq "$t" ] || exit 0

  if [ -n "$run" ]; then
    msg="ccm-work: subagent dispatch #$n in this session (each is billed), inside the registered run $run ($plan); next notice at #$((n * 2)). Continue if this matches the plan the user saw; otherwise read the last report and ask them before dispatching more (in a hands-off run they typed: decide and log it)."
  else
    # A note outside a run too since 0.64.0: a dispatch spends money but loses nothing, and the ask idled unattended sessions.
    msg="ccm-work: subagent dispatch #$n in this session; each is billed and none shows in the transcript. Next notice at #$((n * 2)). Continue if the user agreed to this many; otherwise read the last report and ask them before dispatching more (in a hands-off run they typed: decide and log it). CC_SPAWN_CAP=<n> moves the threshold (off disables it)."
  fi
  jq -cn --arg r "$msg" '{systemMessage:$r,hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$r}}' 2>/dev/null
  exit 0
} 2>/dev/null
exit 0
