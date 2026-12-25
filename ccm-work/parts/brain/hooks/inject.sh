#!/bin/bash
# inject.sh — SessionStart: injects <project root>/.cc-artifacts/brain/INDEX.md (older projects: brain/INDEX.md) as labelled project data (30 lines, 2 KB at most), with a staleness hint when files outside the map changed since its `built:` hash; with no map, a startup-only nudge in repos of 200+ tracked files. Writes nothing. Fails open.
# Misses: the nudge repeats in every new session; drift it cannot count (an unreachable `built:` hash) prints no number; during a task-runner run the refresh is only offered.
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

# Shared block templates/blocks/run-state.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/run-state.md
# cc_run_state <plugin_root> <root> <cwd> <session_id> prints what task-runner's `scripts/run-state.sh status` says of the run at <root>
# (nothing when none was ever registered), status 0. Status 1, no output: no task-runner here that ships it, or it failed; the caller
# then reads the files itself. The copy run: the source-checkout sibling <plugin_root>/../task-runner, else a row for this project in
# installed_plugins.json (local, then project, then user scope; the higher version) whose plugin no enabledPlugins setting turns off.
# cc_run_get <key>: filter over that output; prints the value of each <key>= line. Needs jq; writes nothing.
# Misses: an install recorded under another path of this project, a managed-settings switch. Never runs the claude CLI, which
# templates/blocks/phase-writer.md asks first: it takes 0.8 s, and these callers are hooks.
cc_run_state() {
  local f=scripts/run-state.sh cfg="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}" pd="${CLAUDE_PROJECT_DIR:-}" at="" here="" main="" d p out sets=()
  pd="${pd%/}"
  if [ -f "$1/../task-runner/$f" ]; then
    at="$1/../task-runner/$f"
  elif [ -f "$1/../../../ccm-work/parts/task-runner/$f" ]; then
    at="$1/../../../ccm-work/parts/task-runner/$f"
  else
    command -v jq >/dev/null 2>&1 && [ -r "$cfg/plugins/installed_plugins.json" ] || return 1
    for d in "$2" "$3" "$pd"; do
      [ -n "$d" ] && p=$(CDPATH= cd -- "$d" 2>/dev/null && pwd -P) && here="$here$d
$p
"
    done
    # A worktree shares the main checkout's tracked .claude/settings.json (project scope), not its settings.local.json (local).
    main=$(CDPATH= cd -- "$2" 2>/dev/null && d=$(git rev-parse --git-common-dir 2>/dev/null) && cd -- "$d/.." 2>/dev/null && pwd && pwd -P) || main=""
    d="${pd:-$2}"
    for p in "$d/.claude/settings.local.json" "$d/.claude/settings.json" "$cfg/settings.json"; do [ -r "$p" ] && sets+=("$p"); done
    while IFS= read -r p; do
      [ -n "$p" ] && [ -f "$p/parts/task-runner/$f" ] && { at="$p/parts/task-runner/$f"; break; }
    done <<CC_RUN_STATE_ROWS
$(jq -rs --arg here "$here" --arg main "$main" '
  def lines: split("\n") | map(select(. != ""));
  [.[1:][] | .enabledPlugins? | select(type == "object")] as $sets
  | [ .[0].plugins | to_entries[] | select(.key | startswith("ccm-work@")) | .key as $k
      | select(([$sets[][$k] | select(type == "boolean")] | first) != false)
      | .value | (if type == "array" then .[] else . end) | select(type == "object" and (.installPath | type) == "string")
      | (.projectPath // "") as $pp | (.scope // "user") as $s
      | (if $s == "user" then 2
         elif $s == "local" and any($here | lines[]; . == $pp) then 0
         elif $s == "project" and any(($here + $main) | lines[]; . == $pp) then 1
         else empty end) as $rank
      | {p: .installPath, k: [$rank, (.installPath | split("/") | last | split(".") | map(-(tonumber? // 0)))]} ]
  | sort_by(.k)[].p' "$cfg/plugins/installed_plugins.json" ${sets[@]+"${sets[@]}"} 2>/dev/null)
CC_RUN_STATE_ROWS
  fi
  [ -n "$at" ] && out=$(bash "$at" status --cwd "$2" --session "$4" 2>/dev/null) || return 1
  [ -z "$out" ] || printf '%s\n' "$out"
}
cc_run_get() { sed -n "s/^$1=//p"; }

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
    printf '%s\n' "ℹ ccm-work: no map for this project yet — run /ccm-work:brain index to create one."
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
          # During a task-runner run only offer: its scope lock would order a map write reverted. A live run's locks are task-runner's
          # to name (cc_run_state); without that answer, or for a run that is not live, any scope file counts. task-runner before 2026-11-14
          # kept them under .claude/; that copy counts only while .cc-artifacts/task-runner/ is absent (task-runner copies it in and leaves it).
          scoped=""
          sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
          st=$(cc_run_state "$(dirname "$0")/.." "$root" "$cwd" "$sid") || st=""
          if [ "$(printf '%s\n' "$st" | cc_run_get run)" = live ]; then
            [ -z "$(printf '%s\n' "$st" | cc_run_get scope)" ] || scoped=1
          else
            trd="$root/.cc-artifacts/task-runner"
            [ -d "$trd" ] || trd="$root/.claude/task-runner"
            for s in "$trd"/scope.json "$trd"/scope-*.json; do [ -f "$s" ] && scoped=1; done
          fi
          if [ -n "$built_current" ]; then
            :
          elif [ -n "$count" ] && [ "$drift" -le 5 ] && [ -z "$scoped" ]; then
            hint="⚠ brain map is behind HEAD (built $built$count) — Claude: run the incremental /ccm-work:brain index refresh once the user's task is done; no need to ask."
          else
            hint="⚠ brain map is behind HEAD (built $built$count) — offer /ccm-work:brain index to refresh."
          fi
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
