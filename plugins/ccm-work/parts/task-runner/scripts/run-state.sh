#!/usr/bin/env bash
# run-state.sh status [--cwd <dir>] [--session <id>] [--closed] — prints, writing nothing, the run registered at <dir>'s project root, one key=value line each: run (live, idle, other-session, other-branch, closed-cards, or none: no active-run.json), slug, branch, owner, start_sha, index (as registered, relative to the root or absolute), and for a live run one scope= per scope file in force. live is cc_run_live; any other word is the first of its tests to fail, in that order. With --closed, where there is no active-run.json, the same lines of closed-run.json under run=closed; without it that run reads none. Prints nothing when the project has no task-runner directory. Exit 0, 1 <dir> cannot be read or jq is missing, 2 usage.
# Misses: a closed run ccm-guard's Stop gate has already retired, or a later registration deleted; a run's owner when --session is not given; a malformed active-run.json, which reads as scope.sh takes it, live with empty values; a state directory no run made (a suite receipt's), which reads none.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/run-state.sh
set -uo pipefail

PROG=run-state
usage() { printf '%s: %s\nusage: %s.sh status [--cwd <dir>] [--session <id>] [--closed]\n' "$PROG" "$1" "$PROG" >&2; exit 2; }
die() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 1; }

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

[ "${1:-}" = status ] || usage "the first argument must be status"
shift
cwd=$PWD sid="" closed=0
while [ $# -gt 0 ]; do
  case "$1" in
    --cwd) [ $# -ge 2 ] || usage "--cwd needs a directory"; cwd=$2; shift 2 ;;
    --session) [ $# -ge 2 ] || usage "--session needs an id"; sid=$2; shift 2 ;;
    --closed) closed=1; shift ;;
    *) usage "unknown argument: $1" ;;
  esac
done
command -v jq >/dev/null 2>&1 || die "jq not found"
cwd=$(CDPATH= cd -- "$cwd" 2>/dev/null && pwd) || die "cannot read the directory"
root=$(cc_state_root "$cwd") || die "cannot read $cwd"

# Run state sat in .claude/task-runner/ before 2026-11-14: read it until .cc-artifacts/task-runner/, its copy, exists.
tr_dir="$root/.cc-artifacts/task-runner"
[ -d "$tr_dir" ] || tr_dir="$root/.claude/task-runner"
[ -d "$tr_dir" ] || exit 0
run="$tr_dir/active-run.json"
now=""
if [ ! -r "$run" ]; then
  # Opt-in: ccm-guard's parts/skill-router/hooks, installed copies included, take any word but none for an open run.
  [ "$closed" = 1 ] && [ -r "$tr_dir/closed-run.json" ] || { echo run=none; exit 0; }
  run="$tr_dir/closed-run.json" now=closed
fi

cards="$(dirname "$0")/card-status.sh"
# cc_run_live answers yes or no. Past a no, each probe lifts the tests not yet named: no session, a git that names no branch,
# /dev/null as card-status.sh (no card reads closed). The first probe still answered no names the test that fails.
state() {
  cc_run_live "$tr_dir" "$root" "$sid" "$cards" && { echo live; return; }
  (git() { return 1; }; cc_run_live "$tr_dir" "$root" "" /dev/null) || { echo idle; return; }
  (git() { return 1; }; cc_run_live "$tr_dir" "$root" "$sid" /dev/null) || { echo other-session; return; }
  cc_run_live "$tr_dir" "$root" "" /dev/null || { echo other-branch; return; }
  echo closed-cards
}
[ -n "$now" ] || now=$(state)
printf 'run=%s\n' "$now"
jq -rs 'def s: (. // "") | tostring | gsub("[[:cntrl:]]"; " ");
  .[0] | if type == "object" then . else {} end
  | "slug=\(.slug | s)", "branch=\(.branch | s)", "owner=\(.session_id | s)", "start_sha=\(.start_sha | s)", "index=\(.index_path | s)"' \
  "$run" 2>/dev/null || printf 'slug=\nbranch=\nowner=\nstart_sha=\nindex=\n'
[ "$now" != live ] || cc_run_scopes "$tr_dir" | sed 's/^/scope=/'
exit 0
