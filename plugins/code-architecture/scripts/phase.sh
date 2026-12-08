#!/bin/bash
# phase.sh <phase-sentinel.sh's own arguments: write <phase> … | clear …> — runs taskmaster's scripts/phase-sentinel.sh, the one writer of a session's phase sentinel, with them; usage, refusals, output and exit are the writer's.
# Misses: no taskmaster in the plugin registry, where it runs nothing, prints nothing and exits 0 (a write and a clear alike); without jq, a copy left in the plugin cache can run; a writer that is not the copy Claude Code loaded (cc_phase_writer's Misses).
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/phase.sh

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

# Shared block templates/blocks/phase-writer.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-writer.md
# cc_phase_writer <root> <plugin_root> prints taskmaster's scripts/phase-sentinel.sh, status 0, from the first step that has one: the
# source-checkout sibling <plugin_root>/../taskmaster; the registry's taskmaster for <root> or its main worktree (`claude plugin list --json`,
# else installed_plugins.json; needs jq): project, local, then user scope, the higher version directory name on a tie, a
# missing installPath skipped; <plugin_root>'s own marketplace's newest; the plugin cache's newest (said on stderr). A version is
# compared by its directory name alone (sort -V), never the full path. A registry naming no enabled taskmaster at all: no output,
# status 1, silent; one naming only other projects' or stale installs goes on to the marketplace and cache steps.
# cc_phase_newest reads directories on stdin and prints the one holding scripts/phase-sentinel.sh whose name sorts last; status 1: none.
# cc_phase_run <plugin_root> <phase-sentinel.sh arguments> runs that writer for the project --cwd names (else $PWD) as cc_state_root
# resolves it (paste templates/blocks/state-root.md first), returning its status; no writer: runs nothing, status 0, silent.
# Misses: an install recorded under a path other than <root>, its main worktree or CLAUDE_PROJECT_DIR reads as another project's; without
# the CLI a disabled install counts; without jq the registry is not read, so a copy left in the cache after an uninstall can run.
cc_phase_newest() {
  local d best=""
  while IFS= read -r d; do
    d=${d%/}
    [ -n "$d" ] && [ -f "$d/scripts/phase-sentinel.sh" ] || continue
    if [ -z "$best" ] || [ "$(printf '%s\n%s\n' "${best##*/}" "${d##*/}" | sort -V | tail -n 1)" != "${best##*/}" ]; then
      best=$d
    fi
  done
  [ -n "$best" ] || return 1
  printf '%s\n' "$best"
}
cc_phase_writer() {
  local root="${1:-}" self="${2:-}" f=scripts/phase-sentinel.sh cfg="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}"
  local pd="${CLAUDE_PROJECT_DIR:-}" rp="" pdp="" mw="" mwp="" json="" rows="" k p d tab nl prog
  tab=$(printf '\t'); nl=$(printf '\nx'); nl=${nl%x}
  if [ -n "$self" ] && [ -f "$self/../taskmaster/$f" ]; then
    p=$(cd "$self/../taskmaster" 2>/dev/null && pwd) && { printf '%s/%s\n' "$p" "$f"; return 0; }
  fi
  if command -v jq >/dev/null 2>&1; then
    [ -z "$root" ] || rp=$(cd "$root" 2>/dev/null && pwd -P) || rp=""
    [ -z "$pd" ] || pdp=$(cd "$pd" 2>/dev/null && pwd -P) || pdp=""
    # A git worktree's project-scope install is recorded at the main checkout, the parent of the common git dir.
    [ -z "$root" ] || mw=$(cd "$root" 2>/dev/null && d=$(git rev-parse --git-common-dir 2>/dev/null) && cd "$d/.." 2>/dev/null && pwd) || mw=""
    [ -z "$mw" ] || mwp=$(cd "$mw" 2>/dev/null && pwd -P) || mwp=""
    # Lines out: "ok" once the input parsed; "seen" per enabled taskmaster install; "<rank>\t<installPath>" per one for this project,
    # rank 0 project, 1 local, 2 user.
    prog='def here: [$r, $rp, $pd, $pdp, $mw, $mwp] | map(select(. != ""));
      def row: select(type == "object" and .enabled != false)
        | "seen", (((.projectPath // "") | tostring) as $pp
          | (if $pp == "" then (if .scope == "user" then 2 else empty end)
             elif (here | map(select(. == $pp)) | length) > 0 then (if .scope == "project" then 0 elif .scope == "local" then 1 else empty end)
             else empty end) as $k
          | ((.installPath // "") | tostring) | select(. != "" and index("\t") == null and index("\n") == null)
          | "\($k)\t\(.)");
      if type == "array" then "ok", (.[] | select(type == "object" and ((.id // "") | tostring | startswith("taskmaster@"))) | row)
      elif type == "object" and (.plugins | type) == "object" then
        "ok", (.plugins | to_entries[] | select(.key | startswith("taskmaster@")) | .value
          | if type == "array" then .[] else empty end | row)
      else empty end'
    if command -v claude >/dev/null 2>&1; then
      json=$(cd "${root:-.}" 2>/dev/null && claude plugin list --json </dev/null 2>/dev/null) || json=""
      [ -z "$json" ] || rows=$(printf '%s\n' "$json" | jq -r --arg r "$root" --arg rp "$rp" --arg pd "$pd" --arg pdp "$pdp" \
        --arg mw "$mw" --arg mwp "$mwp" "$prog" 2>/dev/null) || rows=""
    fi
    if [ -z "$rows" ] && [ -f "$cfg/plugins/installed_plugins.json" ]; then
      rows=$(jq -r --arg r "$root" --arg rp "$rp" --arg pd "$pd" --arg pdp "$pdp" --arg mw "$mw" --arg mwp "$mwp" \
        "$prog" "$cfg/plugins/installed_plugins.json" 2>/dev/null) || rows=""
    fi
    case "$rows" in
      ok*)
        for k in 0 1 2; do
          p=$(printf '%s\n' "$rows" | sed -n "s/^$k$tab//p" | cc_phase_newest) && { printf '%s/%s\n' "$p" "$f"; return 0; }
        done
        case "$rows" in *"${nl}seen"*) ;; *) return 1 ;; esac
        ;;
    esac
  fi
  if [ -n "$self" ] && d=$(cd "$self/../.." 2>/dev/null && pwd); then
    p=$(for k in "$d/taskmaster"/*/; do printf '%s\n' "$k"; done | cc_phase_newest) && { printf '%s/%s\n' "$p" "$f"; return 0; }
  fi
  p=$(for k in "$cfg/plugins/cache"/*/taskmaster/*/; do printf '%s\n' "$k"; done | cc_phase_newest) || return 1
  printf 'cc_phase_writer: %s/%s is the plugin cache'"'"'s newest; it may not be the copy Claude Code loaded\n' "$p" "$f" >&2
  printf '%s/%s\n' "$p" "$f"
}
cc_phase_run() {
  local self="${1:-}" cwd=$PWD prev="" a root w
  [ $# -eq 0 ] || shift
  for a in ${1+"$@"}; do
    case "$prev" in --cwd) cwd=$a ;; esac
    case "$a" in --cwd=*) cwd=${a#--cwd=} ;; esac
    prev=$a
  done
  root=$(cc_state_root "$cwd") || root=$cwd
  w=$(cc_phase_writer "$root" "$self") || return 0
  bash "$w" ${1+"$@"}
}

cc_phase_run "$(cd "$(dirname "$0")/.." && pwd)" "$@"
