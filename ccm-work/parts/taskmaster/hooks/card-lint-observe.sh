#!/bin/bash
# card-lint-observe.sh — PostToolUse, main thread only: once per transcript and card set, warns (never blocks) when a card of the registered taskmaster-index run (.cc-artifacts/task-runner/active-run.json at the project root, else the older .claude/task-runner/ one) has no card-shape, verify-teeth, skills-stamp or card-paths lint record. Off: CC_CARDLINT=off or CC_REMIND=off (unset: /config options cc_cardlint / cc_remind). Fails open.
# Misses: a set run without /ccm-work:run, a recorded `block` verdict, hand-written records, spec-ledger records (written, not graded), cards past 60, a run ccm-work's parts/task-runner/scripts/run-state.sh does not call live (with task-runner installed); in a fanned-out run the first main-thread write may follow the first card.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/hooks/card-lint-observe.sh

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
  case "$(cc_option CC_CARDLINT on)" in off) exit 0 ;; esac
  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac
  command -v jq >/dev/null 2>&1 || exit 0

  input=$(cat)
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null) || exit 0
  [ -n "$cwd" ] || exit 0
  aid=$(printf '%s' "$input" | jq -r '.agent_id // empty' 2>/dev/null)
  [ -z "$aid" ] || exit 0                        # a subagent: main thread only, see header
  root=$(cc_state_root "$cwd") || exit 0

  # Cheapest test first: a session with no registered run must cost one git rev-parse and one stat.
  sentinel="$root/.cc-artifacts/task-runner/active-run.json"
  # task-runner before 2026-11-14 registered runs under .claude/task-runner/; read it only while the new dir is absent,
  # since task-runner copies the old dir in and leaves it, and a run closed after that copy must stay closed.
  [ -d "$root/.cc-artifacts/task-runner" ] || sentinel="$root/.claude/task-runner/active-run.json"
  [ -r "$sentinel" ] || exit 0
  # A run task-runner calls anything but live (another session's, another branch's, idle over 24 h, every card closed) is not this edit's.
  sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)
  if st=$(cc_run_state "$(dirname "$0")/.." "$root" "$cwd" "$sid"); then
    [ "$(printf '%s\n' "$st" | cc_run_get run)" = live ] || exit 0
    index=$(printf '%s\n' "$st" | cc_run_get index)
  else
    index=$(jq -r '.index_path // empty' "$sentinel" 2>/dev/null) || exit 0
  fi
  [ -n "$index" ] || exit 0                      # a non-index run has no card set
  case "$index" in /*) ;; *) index="$root/$index" ;; esac
  [ -r "$index" ] || exit 0

  # The relative fallback lets the harness drive this file directly; the warning quotes this root.
  tmroot="${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}"
  . "$tmroot/scripts/card-lint-record.sh" 2>/dev/null || exit 0
  command -v cardlint_has >/dev/null 2>&1 || exit 0
  . "$tmroot/scripts/card-read.sh" 2>/dev/null || exit 0
  command -v cc_card_file >/dev/null 2>&1 || exit 0

  set_dir=$(dirname "$index")
  total=0; miss_n=0; named=""
  for card in "$set_dir"/[0-9]*.md; do
    [ -f "$card" ] || continue
    cc_card_file "$card" "$index" || continue
    base=$(basename "$card")
    total=$((total + 1))
    [ "$total" -gt 60 ] && break                # bounded: this runs inside the turn
    gaps=""
    cardlint_has card-shape "$card"   || gaps="card-shape"
    cardlint_has verify-teeth "$card" || gaps="${gaps:+$gaps+}verify-teeth"
    cardlint_has skills-stamp "$card" || gaps="${gaps:+$gaps+}skills-stamp"
    cardlint_has card-paths "$card"   || gaps="${gaps:+$gaps+}card-paths"
    [ -n "$gaps" ] || continue
    miss_n=$((miss_n + 1))
    [ "$miss_n" -le 4 ] && named="${named:+$named; }$base ($gaps)"
  done
  [ "$miss_n" -gt 0 ] || exit 0                  # every card has a record — silent

  # The index path in the key lets a second card set in one transcript warn too.
  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  key=$(printf '%s|%s' "${tp:-no-transcript}" "$index" | cksum | cut -d' ' -f1)
  marker="${TMPDIR:-/tmp}/cc-cardlint-warned-$key"
  # A bound that cannot be recorded means no warning: one with no working one-shot repeats on every edit.
  mkdir "$marker" 2>/dev/null || exit 0
  find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'cc-cardlint-warned-*' -type d -mmin +1440 \
    -exec rmdir {} + 2>/dev/null

  [ "$miss_n" -gt 4 ] && named="$named; +$((miss_n - 4)) more"
  msg=$(printf '[ccm-work] card-lint: %s of %s card(s) in %s reached this run with no recorded lint — %s. Per card, before executing it: %s/scripts/card-shape-lint.sh --card <card> (blocks a role-tagged card missing a section or an attribute), %s/scripts/verify-teeth-lint.sh --card <card> (blocks a toothless Verify line), %s/scripts/skills-stamp-lint.sh --card <card> (blocks a framework card stamped "none") and %s/scripts/card-paths-lint.sh --card <card> (blocks an unreplaced template token, a missing edit file or a verify path nothing creates). Warning only, nothing is blocked.' \
    "$miss_n" "$total" "$(basename "$set_dir")" "$named" "$tmroot" "$tmroot" "$tmroot" "$tmroot")
  jq -cn --arg r "$msg" \
    '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$r}}'
} 2>/dev/null
exit 0
