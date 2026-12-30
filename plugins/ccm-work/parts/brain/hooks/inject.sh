#!/bin/bash
# inject.sh — SessionStart: injects <project root>/.cc-artifacts/brain/INDEX.md (older projects: brain/INDEX.md) as labelled project data (30 lines, 2 KB at most), with a staleness hint when files outside the map changed since its `built:` hash; with no map, a startup-only nudge in repos of 200+ tracked files. Writes nothing. Fails open.
# Misses: the nudge repeats in every new session; drift it cannot count (an unreachable `built:` hash) prints no number.
# Why, limits, history: rationale/derivations/plugin-brain.md § plugins/brain/hooks/inject.sh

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

{
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null) || exit 0
  [ -n "$cwd" ] || exit 0
  [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0

  # brain before 2026-11-14 kept the map in brain/: read it there until the indexer has copied it over.
  mapdir="$root/.cc-artifacts/brain"
  [ -d "$mapdir" ] || mapdir="$root/brain"
  index="$mapdir/INDEX.md"
  # The nudge is the plugin talking, not project data, so it sits outside the fenced block; the hook has no matcher, hence the startup test.
  if [ ! -f "$index" ] || [ ! -s "$index" ]; then
    [ "$(printf '%s' "$input" | jq -r '.source // "startup"' 2>/dev/null)" = startup ] || exit 0
    if command -v git >/dev/null 2>&1; then
      nfiles=$(git -C "$root" ls-files 2>/dev/null | wc -l | tr -d ' ') || nfiles=0
      [ "${nfiles:-0}" -ge 200 ] || exit 0
    fi
    printf '%s\n' "ℹ ccm-work: no map for this project yet — offer /ccm-work:brain index to create one."
    exit 0
  fi

  # Prefix-match `built:` against the full HEAD hash: a `--short` hash can widen after a fetch.
  built=$(head -1 "$index" | grep -oE 'built: [0-9a-f]+' | awk '{print $2}')
  hint=""; built_current=""
  if [ -n "$built" ] && command -v git >/dev/null 2>&1; then
    head_full=$(git -C "$root" rev-parse HEAD 2>/dev/null)
    if [ -n "$head_full" ]; then
      case "$head_full" in
        "$built"*) ;;  # current HEAD begins with the built prefix → map is fresh
        *)
          # git's own exit status, not a pipeline's: an unreachable hash must print no count. Both map dirs are excluded: a committed map is not drift.
          if changed=$(git -C "$root" diff --name-only "$built"..HEAD -- . ':(exclude).cc-artifacts/brain' ':(exclude)brain' 2>/dev/null); then
            drift=$(printf '%s' "$changed" | grep -c . | tr -d ' ')
            [ "$drift" = 0 ] && built_current=1
          else
            drift=""
          fi
          count=""
          [ -n "$drift" ] && [ "$drift" -ge 1 ] 2>/dev/null && count=", $drift files changed"
          [ -n "$built_current" ] || hint="⚠ brain map is behind HEAD (built $built$count) — offer /ccm-work:brain index to refresh it, and run it only when the user says so."
          ;;
      esac
    fi
  fi

  printf '%s\n' "--- BRAIN MAP (project data) ---"
  [ -n "$hint" ] && printf '%s\n' "$hint"
  head -c 2048 "$index" | head -n 30
  printf '\n%s\n' "--- END BRAIN MAP ---"
} 2>/dev/null
exit 0
