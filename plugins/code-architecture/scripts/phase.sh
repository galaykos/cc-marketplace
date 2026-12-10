#!/bin/bash
# phase.sh <phase-sentinel.sh's own arguments: write <phase> … | clear …> — runs taskmaster's scripts/phase-sentinel.sh, the one writer of a session's phase sentinel when taskmaster is installed, with them; without it, the block's fallback writes or clears the same file.
# Misses: without jq, the registry is not read, so a copy left in the plugin cache can run; a writer that is not the copy Claude Code loaded; a CLI that outlives its timeout (cc_phase_writer's Misses).
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/phase.sh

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

# Shared block templates/blocks/phase-writer.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-writer.md
# cc_phase_writer <root> <plugin_root> [<cwd>] prints taskmaster's scripts/phase-sentinel.sh, status 0, from the first step that has one:
# the source-checkout sibling <plugin_root>/../taskmaster; the registry's taskmaster for this project (`claude plugin list --json` under a
# 10 s timeout, else installed_plugins.json; needs jq), local, then project, then user scope, the higher version directory name on a tie,
# a missing installPath skipped; <plugin_root>'s own marketplace's newest; the plugin cache's newest (said on stderr). This project is
# <root>, <cwd>, CLAUDE_PROJECT_DIR (each also physically) or, for a project-scope row, the main checkout of a git worktree. A version
# is compared by its directory name alone (sort -V), never the full path. A registry naming no enabled taskmaster: no output, status 1.
# cc_phase_newest reads directories on stdin and prints the one holding scripts/phase-sentinel.sh whose name sorts last; status 1: none.
# cc_phase_run <plugin_root> <phase-sentinel.sh arguments> runs that writer for the project --cwd names (else $PWD), returning its status
# (paste templates/blocks/state-root.md and phase-file.md first). With no writer, or one that exits 0 leaving no per-session file (a
# taskmaster before 0.56.0, said on stderr), it is the fallback: a write puts the same minimal JSON at cc_phase_file, a clear removes it.
# Misses: an install recorded under a path that is none of those; without the CLI a disabled install counts; without jq the registry
# is not read; a CLI that outlives its timeout through a child holding stdout (only coreutils/gtimeout kill it; perl alarm, its last
# resort, ends the CLI alone); no timeout tool and no perl: none.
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
  local root="${1:-}" self="${2:-}" cwd="${3:-}" f=scripts/phase-sentinel.sh cfg="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}"
  local pd="${CLAUDE_PROJECT_DIR:-}" rp="" cp="" pdp="" mw="" mwp="" json="" rows="" k p d tab nl prog
  tab=$(printf '\t'); nl=$(printf '\nx'); nl=${nl%x}
  if [ -n "$self" ] && [ -f "$self/../taskmaster/$f" ]; then
    p=$(cd "$self/../taskmaster" 2>/dev/null && pwd) && { printf '%s/%s\n' "$p" "$f"; return 0; }
  fi
  if command -v jq >/dev/null 2>&1; then
    [ -z "$root" ] || rp=$(cd "$root" 2>/dev/null && pwd -P) || rp=""
    [ -z "$cwd" ] || cp=$(cd "$cwd" 2>/dev/null && pwd -P) || cp=""
    [ -z "$pd" ] || pdp=$(cd "$pd" 2>/dev/null && pwd -P) || pdp=""
    # A worktree shares the main checkout's tracked .claude/settings.json (project scope), not its untracked settings.local.json (local).
    [ -z "$root" ] || mw=$(cd "$root" 2>/dev/null && d=$(git rev-parse --git-common-dir 2>/dev/null) && cd "$d/.." 2>/dev/null && pwd) || mw=""
    [ -z "$mw" ] || mwp=$(cd "$mw" 2>/dev/null && pwd -P) || mwp=""
    # Lines out: "ok" once the input parsed; "seen" per enabled taskmaster install; "<rank>\t<installPath>" per one for this project,
    # rank 0 local, 1 project, 2 user (a row with no scope, as in an installed_plugins.json v1, reads as user).
    prog='def here: [$r, $rp, $c, $cp, $pd, $pdp] | map(select(. != ""));
      def main: [$mw, $mwp] | map(select(. != ""));
      def row: select(type == "object" and .enabled != false)
        | "seen", (((.projectPath // "") | tostring) as $pp
          | (if $pp == "" then (if (.scope // "user") == "user" then 2 else empty end)
             elif .scope == "local" then (if (here | map(select(. == $pp)) | length) > 0 then 0 else empty end)
             elif .scope == "project" then (if (here + main | map(select(. == $pp)) | length) > 0 then 1 else empty end)
             else empty end) as $k
          | ((.installPath // "") | tostring) | select(. != "" and index("\t") == null and index("\n") == null)
          | "\($k)\t\(.)");
      if type == "array" then "ok", (.[] | select(type == "object" and ((.id // "") | tostring | startswith("taskmaster@"))) | row)
      elif type == "object" and (.plugins | type) == "object" then
        "ok", (.plugins | to_entries[] | select(.key | startswith("taskmaster@")) | .value
          | if type == "array" then .[] elif type == "object" then . else empty end | row)
      else empty end'
    if command -v claude >/dev/null 2>&1; then
      json=$( { cd "${root:-.}" || exit 1
        if command -v timeout >/dev/null 2>&1; then exec timeout 10 claude plugin list --json
        elif command -v gtimeout >/dev/null 2>&1; then exec gtimeout 10 claude plugin list --json
        elif command -v perl >/dev/null 2>&1; then exec perl -e 'alarm shift; exec @ARGV' 10 claude plugin list --json
        else exec claude plugin list --json; fi; } </dev/null 2>/dev/null) || json=""
      [ -z "$json" ] || rows=$(printf '%s\n' "$json" | jq -r --arg r "$root" --arg rp "$rp" --arg c "$cwd" --arg cp "$cp" \
        --arg pd "$pd" --arg pdp "$pdp" --arg mw "$mw" --arg mwp "$mwp" "$prog" 2>/dev/null) || rows=""
    fi
    if [ -z "$rows" ] && [ -f "$cfg/plugins/installed_plugins.json" ]; then
      rows=$(jq -r --arg r "$root" --arg rp "$rp" --arg c "$cwd" --arg cp "$cp" --arg pd "$pd" --arg pdp "$pdp" \
        --arg mw "$mw" --arg mwp "$mwp" "$prog" "$cfg/plugins/installed_plugins.json" 2>/dev/null) || rows=""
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
  local self="${1:-}" cwd=$PWD prev="" a cmd phase="" owner="" sid="" root w="" rc=0 pf before="" after o s now
  [ $# -eq 0 ] || shift
  cmd="${1:-}"
  [ "$cmd" != write ] || phase="${2:-}"
  for a in ${1+"$@"}; do
    case "$prev" in --cwd) cwd=$a ;; --owner) owner=$a ;; --session) sid=$a ;; esac
    case "$a" in --cwd=*) cwd=${a#--cwd=} ;; --owner=*) owner=${a#--owner=} ;; --session=*) sid=${a#--session=} ;; esac
    prev=$a
  done
  root=$(cc_state_root "$cwd") || root=$cwd
  pf=$(cc_phase_file "$root" "$sid") || pf=""
  [ "$cmd" != write ] || [ -z "$pf" ] || before=$(cat "$pf" 2>/dev/null) || before=""
  if w=$(cc_phase_writer "$root" "$self" "$cwd"); then
    bash "$w" ${1+"$@"} || rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
  else
    w=""
  fi
  case "$cmd" in write | clear) ;; *) return 0 ;; esac
  if [ "$cmd" = clear ]; then
    [ -z "$pf" ] || rm -f "$pf" "$(cc_phase_file_legacy "$root" "$sid")" 2>/dev/null
    [ -n "$pf" ] || [ -n "$w" ] || { printf 'cc_phase_run: clear requires --session <id>\n' >&2; return 3; }
    return 0
  fi
  case " understand shape decide plan build verify review ship " in
    *" $phase "*) ;;
    *) [ -n "$w" ] && return 0; printf 'cc_phase_run: unknown phase %s\n' "'$phase'" >&2; return 3 ;;
  esac
  if [ -z "$pf" ] || [ -z "$owner" ]; then
    [ -n "$w" ] && return 0
    printf 'cc_phase_run: write requires --owner <plugin:command> and --session <id>\n' >&2; return 3
  fi
  o=$(printf '%s' "$owner" | tr -d '"\\' | tr -d '\000-\037'); s=$(printf '%s' "$sid" | tr -d '"\\' | tr -d '\000-\037')
  if [ -n "$w" ]; then
    # The writer's own file is new and names this phase, owner and session; one unchanged since before it ran is not its.
    after=$(cat "$pf" 2>/dev/null) || after=""
    if [ -n "$after" ] && [ "$after" != "$before" ]; then
      case "$after" in "{\"phase\":\"$phase\",\"owner\":\"$o\",\"session_id\":\"$s\""*) return 0 ;; esac
    fi
    printf 'cc_phase_run: %s wrote no per-session sentinel (a taskmaster before 0.56.0?); writing it here\n' "$w" >&2
  fi
  now=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null) || now=""
  if { mkdir -p "${pf%/*}" && { [ -e "${pf%/*}/.gitignore" ] || printf '*\n' > "${pf%/*}/.gitignore"; } \
    && printf '{"phase":"%s","owner":"%s","session_id":"%s","started_at":"%s"}\n' "$phase" "$o" "$s" "$now" > "$pf.$$.tmp" \
    && mv -f "$pf.$$.tmp" "$pf"; } 2>/dev/null; then
    return 0
  fi
  rm -f "$pf.$$.tmp" 2>/dev/null
  printf 'cc_phase_run: could not write %s\n' "$pf" >&2
  return 3
}

cc_phase_run "$(cd "$(dirname "$0")/.." && pwd)" "$@"
