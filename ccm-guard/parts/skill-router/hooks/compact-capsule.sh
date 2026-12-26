#!/bin/bash
# SessionStart (matcher compact): lists the task state on disk at the project root a compaction summary may drop (this session's phase sentinel, task-runner run and scope lock, taskmaster ledgers) and logs whether a sentinel present is the payload session's. Advisory; fails open.
# Misses whether a ledger is still live (it prints started_at; each owner's TTL decides), state kept outside the paths named here, and the reasoning behind a phase or a card.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/hooks/compact-capsule.sh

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

# Shared block templates/blocks/plugin-state.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/plugin-state.md
# cc_plugin_state <root> <name> prints the plugin's own state dir for <root>, a cc_state_root result:
# CLAUDE_PLUGIN_DATA/<basename>-<cksum>/<name> if non-empty, else <root>/.cc-artifacts/<name>. Status 0; creates nothing.
# The host keeps one data dir per plugin id, not per project (2.1.282); LC_ALL=C: a UTF-8 tr stops at an invalid byte.
# Misses: state another plugin, a skill or the user reads must not use it; an event lacking the variable uses the repo.
cc_plugin_state() {
  local key sum
  if [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
    key=$(printf '%s' "$(basename -- "$1")" | LC_ALL=C tr -c 'A-Za-z0-9_-' '-')
    sum=$(printf '%s' "$1" | cksum | cut -d' ' -f1)
    printf '%s/%s-%s/%s\n' "${CLAUDE_PLUGIN_DATA%/}" "$key" "$sum" "$2"
  else
    printf '%s/.cc-artifacts/%s\n' "$1" "$2"
  fi
  return 0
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

# compact.ts asks for the same status through here: compact-capsule.sh --run-state <root> <cwd> <session_id>.
if [ "${1:-}" = --run-state ]; then
  cc_run_state "$(dirname "$0")/.." "${2:-}" "${3:-}" "${4:-}" 2>/dev/null
  exit
fi

{
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  src=$(printf '%s' "$input" | jq -r '.source // empty' 2>/dev/null) || exit 0
  [ "$src" = "compact" ] || exit 0
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null) || exit 0
  [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
  # The ledgers live at the project root: under the payload cwd, a compaction after `cd app/Models` would find none of them.
  root=$(cc_state_root "$cwd") || exit 0
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)

  lines=""
  add() { lines="${lines}- $1
"; }

  # Only this session's phase: another session's sentinel is not this conversation's state.
  own=$(cc_phase_file "$root" "$sid") || own=""
  if [ -n "$own" ] && [ ! -f "$own" ]; then
    old=$(cc_phase_file_legacy "$root" "$sid") && [ -f "$old" ] && own="$old"
  fi
  if [ -n "$own" ] && [ -f "$own" ]; then
    phase=$(jq -r '.phase // empty' "$own" 2>/dev/null)
    owner=$(jq -r '.owner // empty' "$own" 2>/dev/null)
    since=$(jq -r '.started_at // empty' "$own" 2>/dev/null)
    [ -n "$phase" ] && add "arc phase \`$phase\`${owner:+ owned by $owner}${since:+ since $since}, declared by this session — ${own#"$root"/} (reminder hooks outside this phase stand down; the owner clears it)"
  fi

  # Run state sat in .claude/task-runner/ before 2026-11-14: read it until .cc-artifacts/task-runner/, its copy, exists.
  trd="$root/.cc-artifacts/task-runner"
  [ -d "$trd" ] || trd="$root/.claude/task-runner"
  f="$trd/active-run.json"
  # ccm-work's own answer (cc_run_state); with none, the files: a run is there or not, and any scope file is a lock.
  run=""; scopes=""
  if st=$(cc_run_state "$(dirname "$0")/.." "$root" "$cwd" "$sid"); then
    run=$(printf '%s\n' "$st" | cc_run_get run)
    slug=$(printf '%s\n' "$st" | cc_run_get slug)
    branch=$(printf '%s\n' "$st" | cc_run_get branch)
    idx=$(printf '%s\n' "$st" | cc_run_get index)
    scopes=$(printf '%s\n' "$st" | cc_run_get scope)
  else
    if [ -f "$f" ]; then
      run=live
      slug=$(jq -r '.slug // empty' "$f" 2>/dev/null)
      branch=$(jq -r '.branch // empty' "$f" 2>/dev/null)
      idx=$(jq -r '.index_path // empty' "$f" 2>/dev/null)
    fi
    for s in "$trd"/scope.json "$trd"/scope-*.json; do
      [ -f "$s" ] && scopes="${scopes}$s
"
    done
  fi
  case "$run" in
    idle) note=", idle over 24 h" ;;
    other-session) note=", registered by another session" ;;
    other-branch) note=", not the branch checked out" ;;
    closed-cards) note=", every card closed" ;;
    *) note="" ;;
  esac
  if [ -n "$run" ] && [ "$run" != none ]; then
    add "registered task-runner run${slug:+ \`$slug\`}${branch:+ on branch $branch}$note${idx:+, cards at $idx} — ${f#"$root"/} (the completion gate owes a recorded behavioral-gate pass before this run may stop clean; ccm-guard's Stop hook enforces it)"
  fi

  # Each card a worker holds has its own scope-<id>.json, beside or instead of scope.json: at most 4 are named.
  n=0; names=""
  while IFS= read -r s; do
    [ -n "$s" ] || continue
    n=$((n + 1))
    [ "$n" -gt 4 ] || names="${names:+$names, }${s#"$root"/}"
  done <<EOF
$scopes
EOF
  [ "$n" -le 4 ] || names="$names, +$((n - 4)) more"
  [ "$n" -gt 0 ] && add "scope lock active — $names (edits outside it are warned; the run owns the list)"

  # ledgers <glob>: names in .cc-artifacts/taskmaster/, else in .claude/taskmaster/ (written there before 2026-11-14); sets names and tmd.
  ledgers() {
    local f
    for tmd in .cc-artifacts/taskmaster .claude/taskmaster; do
      names=""
      for f in "$root/$tmd"/$1; do
        [ -f "$f" ] || continue
        names="${names}${names:+, }${f##*/}"
      done
      [ -z "$names" ] || return 0
    done
    return 1
  }
  ledgers 'ledger-*.md' && add "open taskmaster ambiguity ledger(s): $names — $tmd/ (grill offers Resume / Start fresh; for the task a ledger is about, do not re-ask what the user answered in it: its UNKNOWN rows are still open, and it settles nothing for another task)"
  ledgers 'goal-ledger-*.md' && add "goal ledger(s) from a hands-off run: $names — $tmd/ (every choice that run made itself is listed there; it does not make a later request hands-off)"

  # A sentinel on disk but none under this session's key: the id changed across the compaction, or the file is another session's.
  if [ -n "$sid" ] && [ -n "$(find "$root/.cc-artifacts/cc-phase" "$root/.claude/cc-phase" -maxdepth 1 -name '*.json' 2>/dev/null | head -n 1)" ]; then
    match=false; [ -n "$own" ] && [ -f "$own" ] && match=true
    dir=$(cc_plugin_state "$root" skill-router)
    mkdir -p "$dir" 2>/dev/null && { [ -e "$dir/.gitignore" ] || printf '*\n' > "$dir/.gitignore" 2>/dev/null; } && printf '{"event":"compact","sentinel_session_matches_payload":%s}\n' "$match" >> "$dir/compact-log.jsonl" 2>/dev/null
  fi

  [ -n "$lines" ] || exit 0

  printf '[ccm-guard] Context was compacted. Task state on disk that the summary may have dropped:\n%s' "$lines"
  printf 'Read each file before acting on it; a stale entry is bounded by its owner'"'"'s TTL, not by this notice.\n'
} 2>/dev/null || exit 0
exit 0
