#!/bin/bash
# SessionStart (startup|resume|clear): one advisory line naming a registered run at the project root (slug, branch, open cards, this session's phase if it declared one), so a cold session knows it before ccm-guard's Stop gate refuses a clean stop.
# Misses: a live run from an abandoned one (no TTL), work the index's status column does not record, an index with no card table scripts/card-status.sh --list can read (no count), a run registered this session. CC_REMIND=off, else /config cc_remind; fails open.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/announce.sh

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

# Shared block templates/blocks/phase-file.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-file.md
# cc_phase_file <root> <session_id> prints <root>/.cc-artifacts/cc-phase/<key>.json, that session's own phase sentinel; <key> is
# <session_id> with every byte outside A-Za-z0-9_- dropped. An empty key: no output, status 1. Creates nothing.
# cc_phase_file_legacy: the same key under <root>/.claude/cc-phase/, where plugins wrote it before 2026-11-14; read it, never write it.
# Misses: two ids equal once those bytes are dropped share one file (a UUID loses none).
cc_phase_file() {
  local key
  key=$(printf '%s' "${2:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
  [ -n "$key" ] || return 1
  printf '%s/.cc-artifacts/cc-phase/%s.json\n' "$1" "$key"
}
cc_phase_file_legacy() {
  local key
  key=$(printf '%s' "${2:-}" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
  [ -n "$key" ] || return 1
  printf '%s/.claude/cc-phase/%s.json\n' "$1" "$key"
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
  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  src=$(printf '%s' "$input" | jq -r '.source // empty' 2>/dev/null) || exit 0
  case "$src" in startup|resume|clear|'') ;; *) exit 0 ;; esac
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null) || exit 0
  [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0

  sentinel="$(tr_state_dir "$root")/active-run.json"
  [ -r "$sentinel" ] || exit 0
  slug=$(jq -r '.slug // empty' "$sentinel" 2>/dev/null) || exit 0
  branch=$(jq -r '.branch // empty' "$sentinel" 2>/dev/null)
  index=$(jq -r '.index_path // empty' "$sentinel" 2>/dev/null)

  cards=""
  if [ -n "$index" ]; then
    abs="$index"
    case "$abs" in /*) ;; *) abs="$root/$abs" ;; esac
    if [ -r "$abs" ]; then
      # card-status.sh's parser, classifier and vocabulary, shared with every task-runner reader: <id> TAB <word, else -> TAB <cell>.
      cs="$(dirname "$0")/../scripts/card-status.sh"
      cards=$(bash "$cs" --index "$abs" --list --words 2>/dev/null |
        awk -F'\t' -v C=" $(bash "$cs" --closed 2>/dev/null) " -v V="$(bash "$cs" --statuses 2>/dev/null)" '
        {
          total++
          if (index(C, " " $2 " ")) closed++
          else if ($2 == "-" && $3 != "") odd++
        }
        END {
          gsub(/ /, ", ", V)
          if (total > 0) printf "%d of %d cards still open", total - closed, total
          if (odd > 0) printf " (%d with a status outside %s: counted open)", odd, V
        }
      ')
    fi
  fi

  # Another session's phase is not this one's: a new session (startup, clear) has none, a resumed one may.
  phase=""
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  f=$(cc_phase_file "$root" "$sid") || f=""
  [ -z "$f" ] || [ -r "$f" ] || f=$(cc_phase_file_legacy "$root" "$sid") || f=""
  if [ -n "$f" ] && [ -r "$f" ]; then
    p=$(jq -r '.phase // empty' "$f" 2>/dev/null)
    o=$(jq -r '.owner // empty' "$f" 2>/dev/null)
    [ -n "$p" ] && phase=", phase \`$p\`${o:+ set by $o}"
  fi

  # symbolic-ref, not --abbrev-ref: a tag named like the branch makes that print heads/<branch>. Exit 1 is a detached HEAD; other failures are never compared.
  here=$(git -C "$root" symbolic-ref -q HEAD 2>/dev/null)
  case $? in 0) here=${here#refs/heads/} ;; 1) here=HEAD ;; *) here="" ;; esac
  elsewhere=""
  [ -n "$branch" ] && [ -n "$here" ] && [ "$branch" != "$here" ] \
    && elsewhere=" (you are on \`$here\`)"

  msg=$(printf '[ccm-work] Run in progress: `%s`%s%s%s%s. When the user asks to go on with it, use /ccm-work:run%s; do not delete .cc-artifacts/task-runner/active-run.json until the run is finished.' \
    "$slug" "${branch:+ on branch \`$branch\`}" "$elsewhere" "${cards:+ — $cards}" "$phase" "${index:+ (cards in $index)}")
  jq -cn --arg m "$msg" \
    '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:$m}}' 2>/dev/null
} 2>/dev/null
exit 0
