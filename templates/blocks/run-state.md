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
