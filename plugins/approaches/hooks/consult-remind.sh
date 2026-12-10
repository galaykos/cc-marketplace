#!/bin/bash
# generated from templates/reminder-hook.sh.tmpl by scripts/generate.sh — edit the template or .chassis.json, not this file
# Fail open: one reminder when the prompt's first 400 characters ask for the work it nudges about: one line, plus at most one per route or exception the manifest adds (routeAlso, armsClarifyGate). Misses an ask past them or phrased as a question.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/reminder-hook.sh.tmpl
command -v jq >/dev/null 2>&1 || exit 0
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

# Shared block templates/blocks/phase-guard.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/phase-guard.md
# No template directive in these comments: _expand_includes copies this file raw, then conditionals and substitution run over all of it.
# cc_phase_guard returns 1 only when this session's sentinel (cc_phase_file of the cc_state_root and $sid, else cc_phase_file_legacy), unexpired,
# names a phase past $1's phase in this plugin's own lane.tsv; else 0. It deletes every sentinel older than cc_phase_ttl_min.
# cc_phase_now: the phase this session's unexpired sentinel names, or empty; another session's sentinel never counts.
# Set $cwd, or $input (the hook payload; an empty $cwd is then assigned its .cwd), and $sid before the call: without
# $sid, or with neither $cwd nor $input, it always proceeds.
# Misses: a bare prompt writes no phase, so nothing stands down outside a run a command declared; without jq, cc_state_root or cc_phase_file it proceeds.
cc_phase_ttl_min=120
cc_phase_now=""
cc_phase_guard() { # $1 = this artifact's id, e.g. taskmaster:remind. 0 = proceed.
  local sentinel lane want have root d
  command -v jq >/dev/null 2>&1 || return 0
  [ -n "${cwd:-}" ] || cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] || return 0
  root=$(cc_state_root "$cwd") || return 0
  [ -d "$root/.cc-artifacts/cc-phase" ] || [ -d "$root/.claude/cc-phase" ] || return 0
  for d in "$root/.cc-artifacts/cc-phase" "$root/.claude/cc-phase"; do
    if [ -d "$d" ]; then find "$d" -maxdepth 1 -name '*.json' -mmin +"$cc_phase_ttl_min" -exec rm -f {} + 2>/dev/null; fi
  done
  sentinel=$(cc_phase_file "$root" "${sid:-}") || return 0
  [ -r "$sentinel" ] || sentinel=$(cc_phase_file_legacy "$root" "${sid:-}") || return 0
  [ -r "$sentinel" ] || return 0
  [ -z "$(find "$sentinel" -maxdepth 0 -mmin +"$cc_phase_ttl_min" 2>/dev/null)" ] || return 0

  have=$(jq -r '.phase // empty' "$sentinel" 2>/dev/null) || return 0
  [ -n "$have" ] || return 0
  cc_phase_now="$have"

  lane="${CLAUDE_PLUGIN_ROOT:-}/lane.tsv"
  [ -r "$lane" ] || return 0
  want=$(awk -F'\t' -v a="$1" '$1==a {print $3; exit}' "$lane" 2>/dev/null)
  [ -n "$want" ] || return 0
  [ "$want" = any ] && return 0

  cc_phase_ix() { case "$1" in
    understand) echo 1 ;; shape) echo 2 ;; decide) echo 3 ;; plan) echo 4 ;;
    build) echo 5 ;; verify) echo 6 ;; review) echo 7 ;; ship) echo 8 ;; *) echo 0 ;;
  esac; }
  local wi hi; wi=$(cc_phase_ix "$want"); hi=$(cc_phase_ix "$have")
  { [ "$wi" = 0 ] || [ "$hi" = 0 ]; } && return 0
  [ "$hi" -gt "$wi" ] && return 1
  return 0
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

{
  is_machinery_prompt() {
    printf '%s' "$head" | grep -qiE 'hook (success|feedback|output)|task-notification|SYSTEM NOTIFICATION|UserPromptSubmit'
  }
  # The noun must start a word or directly follow the verb, else `fix the webhook handler` counts as a hook change.
  # A plugin, reminder, hook or trigger edit is about Claude Code only with a Claude Code word in `head` or `ctx`, the same unpasted, unfenced prompt with
  # what backticks quote kept, so a backticked hooks.json counts. A Vite plugin, a React hook and a DB trigger are work, and the reminder speaks; so are
  # a plain stop and notification: those two count only as the host spells the event, beside hook.
  is_about_hooks() {
    printf '%s' "$head" | grep -qiE '(delete|remove|uninstall|disable|install|list|which|audit|fix|update|change|write|rewrite|edit)([a-z -]{0,39}[ -])?(plugin|hook|reminder|trigger)' || return 1
    ctx="$head $ctx"
    printf '%s' "$ctx" | grep -qiE '(^|[^a-z])(claude[ -]code|claude[ -]plugins?|(claude|reminder|plugin)[ -]hooks?|marketplace)([^a-z]|$)|plugin\.json|(^|[^a-z])/plugin([^a-z]|$)|hooks\.json|\.claude/(settings|hooks)' && return 0
    printf '%s' "$ctx" | grep -qE '(^|[^A-Za-z])(UserPromptSubmit|PreToolUse|PostToolUse(Failure)?|SessionStart|SessionEnd|SubagentStart|SubagentStop|PreCompact|PermissionRequest|(Stop|Notification)[ -]hook)([^A-Za-z]|$)'
  }
  is_own_echo() {
    printf '%s' "$head" | grep -qF '/approaches:consult'
  }
  # Asking whether to do the work is not asking for it; one imperative trigger clause is enough to speak.
  is_question_only() {
    clauses=$(printf '%s' "$head" | awk '{gsub(/\?/," __Q__\n"); gsub(/\. /,"\n"); print}')
    if printf '%s\n' "$clauses" | grep -qiE '(tried everything|third time|drop table|force.push|rm -rf|reset --hard|migrate:fresh|delete all)'; then
      printf '%s\n' "$clauses" | grep -iE '(tried everything|third time|drop table|force.push|rm -rf|reset --hard|migrate:fresh|delete all)' \
        | grep -qvE '(__Q__|^[[:space:]]*(can|could|should|would|shall|is|are|was|were|do|does|did|am|will|what|why|how|when|where|which|who|whether)[^a-z])' \
        || return 0
    fi
    return 1
  }
  # Flat, never nested under a per-key dir: the sweep's rmdir at -maxdepth 1 cannot clear a nested one.
  claim_rank() {
    mkdir "${TMPDIR:-/tmp}/cc-remind-$key-rank-20" 2>/dev/null
  }
  best_rank() {
    ls -d "${TMPDIR:-/tmp}/cc-remind-$key-rank-"* 2>/dev/null \
      | sed 's/.*-rank-//' | sort -n | head -1
  }
  sweep_stale_markers() {
    find "${TMPDIR:-/tmp}" -maxdepth 1 \( -name 'cc-remind-*' -o -name 'cc-workprompt-*' \) -type d -mmin +1440 -exec rmdir {} + 2>/dev/null
  }

  input=$(cat)
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
  case "$prompt" in "" | "/"*) exit 0 ;; esac # empty, or slash commands manage their own flow
  # CC_REMIND=off silences every reminder hook, the cc_remind /config option only this plugin's; a non-empty CC_REMIND wins.
  case "$(cc_option CC_REMIND on)" in off) exit 0 ;; esac
  # Only the head outside fences and backtick spans counts: a pasted log or quote buries its keywords.
  scrub=$(printf '%s' "$prompt" | awk '/^```/{f=!f; next} !f')
  ctx=$(printf '%s' "$scrub" | tr -d '`' | tr '\n' ' ' | cut -c1-400)
  head=$(printf '%s' "$scrub" | sed 's/`[^`]*`//g' | tr '\n' ' ' | cut -c1-400)
  is_machinery_prompt && exit 0
  is_about_hooks && exit 0
  is_own_echo && exit 0
  is_question_only && exit 0
  # sid before cc_phase_guard: its session check reads it.
  sid=$(printf '%s' "$input" | jq -r '.session_id // ""' 2>/dev/null)
  cc_phase_guard 'approaches:consult-remind' || exit 0
  if printf '%s' "$head" | grep -qiE '(tried everything|third time|drop table|force.push|rm -rf|reset --hard|migrate:fresh|delete all)'; then
    # MONOTONIC PRECEDENCE: the best rank eligible this turn always speaks; a worse rank that reads before it claims also prints.
    key=$(printf '%s%s%s' "$sid" "$prompt" "$cc_phase_now" | cksum | cut -d' ' -f1)
    claim_rank
    best=$(best_rank)
    if [ -z "$best" ] || [ "$best" = '20' ]; then
      msg='ℹ approaches: for an irreversible step or a third try at a failing fix, a blind second opinion can help'
      printf '%s (%s).\n' "$msg" '/approaches:consult'
    fi
    sweep_stale_markers
  fi
} 2>/dev/null
exit 0
