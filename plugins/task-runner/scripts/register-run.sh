#!/usr/bin/env bash
# register-run.sh — the one writer of .cc-artifacts/task-runner/active-run.json: resumes a same branch+slug+index run (its mtime is where gate records count from, kept even when a resume from another session moves session_id, the owner candor's Stop gate holds; --fresh, or no --index, registers anew); else deletes stale gate records and saved reviewer returns, arms rv/ rt/ bg/ nc/ reductions/, writes slug, base, branch, start_sha, session_id. Sets this session's phase build through phase.sh: taskmaster's writer, else its fallback (none without --session); seeds env-notes.md. A fresh registration, or a resume another session takes over, says on stderr when candor's Stop gate (clause 4) will not check this run's close, and nothing when that cannot be told.
# Misses: whether the model runs the line it reads (agent-graded); a sentinel written by hand, which carries no start_sha and so does not arm the range-review check; an owner when CLAUDE_CODE_SESSION_ID is unset (every session is then held); a phase writer that may not be the copy Claude Code loaded (phase.sh's Misses); for the no-gate line: a candor or a settings file the session alone was started with (--plugin-dir, --settings), a switch set for this command alone, disableAllHooks, managed settings other than managed-settings.json when the CLI does not answer, and then an enabled candor that is not installed.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/register-run.sh (marketplace repository)

# Usage:
#   register-run.sh [--index <00-INDEX.md>] [--slug <name>] [--session <id>] [--fresh]
#
# Exit: 0 registered or resumed, 3 usage, 5 not a git work tree or not writable.
set -euo pipefail

PROG=register-run
usage() { printf '%s: usage error: %s\n' "$PROG" "$1" >&2; exit 3; }
die() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 5; }
esc() { printf '%s' "$1" | tr -d '\000-\037' | sed 's/\\/\\\\/g; s/"/\\"/g'; }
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

INDEX=""; SLUG=""; SESSION=""; FRESH=0
while [ $# -gt 0 ]; do
  case "$1" in
    --index) [ $# -ge 2 ] || usage "--index needs an argument"; INDEX="$2"; shift 2 ;;
    --slug) [ $# -ge 2 ] || usage "--slug needs an argument"; SLUG="$2"; shift 2 ;;
    --session) [ $# -ge 2 ] || usage "--session needs an argument"; SESSION="$2"; shift 2 ;;
    --fresh) FRESH=1; shift ;;
    -h | --help) grep -E '^#' "$0" | sed 's/^#!.*//; s/^# \{0,1\}//'; exit 0 ;;
    *) usage "unknown argument: $1" ;;
  esac
done

TOP=$(git rev-parse --show-toplevel 2>/dev/null) || case "$(LC_ALL=C git rev-parse --show-toplevel 2>&1)" in
  # Only git's own "not a git repository": `git init` does not fix dubious ownership or a bare repository.
  *"not a git repository"*) die "not inside a git work tree; run \`git init\` here and make a first commit, then register again" ;;
  *) die "not inside a git work tree" ;;
esac
ROOT=$(cd "$TOP" && pwd -P)
HEAD=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null) || die "no commit at HEAD"
# symbolic-ref, not --abbrev-ref (a same-named tag printed `heads/<branch>`); exit 1 is a detached head, any other failure records no branch, which every reader takes as a match.
BRANCH=$(git -C "$ROOT" symbolic-ref -q HEAD 2>/dev/null) && rc=0 || rc=$?
case $rc in 0) BRANCH=${BRANCH#refs/heads/} ;; 1) BRANCH=HEAD ;; *) BRANCH="" ;; esac

IDX_REL=""
if [ -n "$INDEX" ]; then
  [ -f "$INDEX" ] || usage "--index names no file: $INDEX"
  abs="$(cd "$(dirname "$INDEX")" && pwd -P)/$(basename "$INDEX")"
  case "$abs" in "$ROOT"/*) IDX_REL=${abs#"$ROOT"/} ;; *) IDX_REL=$abs ;; esac
  [ -n "$SLUG" ] || SLUG=$(basename "$(dirname "$abs")")
fi
[ -n "$SLUG" ] || SLUG=run

# The host's id for this session, equal to the Stop payload's session_id; not --session, which a route may type or omit.
OWNER=${CLAUDE_CODE_SESSION_ID:-}
case "$OWNER" in *[!A-Za-z0-9._-]*) OWNER="" ;; esac
[ "${#OWNER}" -le 128 ] || OWNER=""

TR=$(tr_state_dir "$ROOT")
SENT="$TR/active-run.json"
mkdir -p "$TR/rv" "$TR/rt" "$TR/bg" "$TR/nc" "$TR/reductions" 2>/dev/null || die "cannot create $TR"
[ -e "$TR/.gitignore" ] || printf '*\n' > "$TR/.gitignore"
[ -e "$TR/env-notes.md" ] || printf '%s\n' '# Run environment notes' '' \
  'Every worker reads this before its first command. Add a fact here once; do not paste it into each dispatch.' '' \
  '- Never read, grep or print `.env` or a `.env.*` file other than `.env.example`: they hold credentials.' > "$TR/env-notes.md" || die "cannot write $TR/env-notes.md"

# Each write of active-run.json goes through a temp file of its own beside it, with the mode a plain redirect gives; an interrupted one is removed.
tmp=""
trap '[ -z "$tmp" ] || rm -f "$tmp"' EXIT
trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM
mk_tmp() { tmp=$(mktemp "$TR/.active-run.XXXXXX") && chmod "$(printf '%o' $(( 0666 & ~0$(umask) )))" "$tmp"; }

resumed=0; reclaimed=0
if [ "$FRESH" = 0 ] && [ -n "$IDX_REL" ] && [ -r "$SENT" ] && command -v jq >/dev/null 2>&1; then
  if [ "$(jq -r '[.branch // "", .slug // "", .index_path // ""] | join("\t")' "$SENT" 2>/dev/null)" \
       = "$(printf '%s\t%s\t%s' "$BRANCH" "$SLUG" "$IDX_REL")" ]; then
    resumed=1
    # A resume from another session takes the run over; touch -r keeps the mtime every gate record counts from.
    if [ "$(jq -r '.session_id // empty' "$SENT" 2>/dev/null)" != "$OWNER" ]; then
      mk_tmp || die "cannot write $SENT"
      jq -c --arg o "$OWNER" 'if $o == "" then del(.session_id) else .session_id = $o end' "$SENT" > "$tmp" 2>/dev/null \
        && touch -c -r "$SENT" "$tmp" && mv -f "$tmp" "$SENT" || die "cannot write $SENT"
      tmp=""
      [ -z "$OWNER" ] || reclaimed=1
    fi
  fi
fi

if [ "$resumed" = 0 ]; then
  DEF=$(git -C "$ROOT" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
  for c in main master origin/main origin/master; do
    [ -z "$DEF" ] || break
    git -C "$ROOT" rev-parse -q --verify "$c^{commit}" >/dev/null 2>&1 && DEF=$c
  done
  BASE=""
  [ -z "$DEF" ] || BASE=$(git -C "$ROOT" merge-base HEAD "$DEF" 2>/dev/null || true)
  [ -n "$BASE" ] || { BASE=$HEAD; printf '%s: no default branch to merge-base with; base is HEAD\n' "$PROG" >&2; }

  rm -f "$TR/gate-pass.json" "$TR/bg/bg-$HEAD.json" "$TR/closed-run.json" "$TR"/rv/return-*.md "$TR"/rt/return-*.md
  idx_json=""; own_json=""
  [ -z "$IDX_REL" ] || idx_json=$(printf ',"index_path":"%s"' "$(esc "$IDX_REL")")
  [ -z "$OWNER" ] || own_json=$(printf ',"session_id":"%s"' "$OWNER")
  mk_tmp || die "cannot write $SENT"
  # closer: this task-runner ships close-run.sh, so candor's clause 4 asks for its gate pass on this run.
  printf '{"slug":"%s","base":"%s","branch":"%s","start_sha":"%s","closer":"close-run.sh"%s%s}\n' \
    "$(esc "$SLUG")" "$BASE" "$(esc "$BRANCH")" "$HEAD" "$idx_json" "$own_json" > "$tmp" && mv -f "$tmp" "$SENT" \
    || die "cannot write $SENT"
  tmp=""
fi

here=$(cd "$(dirname "$0")" && pwd)

# no_gate_line: one stderr line when nothing will check this run's close: candor not enabled here, or its run clause switched off.
# Enablement is candor beside this plugin in a source checkout, else `claude plugin list --json`, else the settings files, local over
# project over user. "Not enabled" needs a source that names candor as off or names this task-runner as on; anything else is silence.
no_gate_line() {
  command -v jq >/dev/null 2>&1 || return 0
  local cfg="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}" pd="${CLAUDE_PROJECT_DIR:-}" main f rows="" on="" k v how off="" prog
  local cap files mfiles
  cap=(); files=(); mfiles=()
  [ -n "$pd" ] && [ -d "$pd" ] || pd=$ROOT
  # In a git worktree the host also reads the main checkout's untracked settings.local.json (measured on CLI 2.1.341).
  main=$(cd "$pd" 2>/dev/null && f=$(git rev-parse --git-common-dir 2>/dev/null) && cd "$f/.." 2>/dev/null && pwd) || main=$pd
  for f in "$cfg/settings.json" "$pd/.claude/settings.json" "$main/.claude/settings.local.json" "$pd/.claude/settings.local.json" \
    "/Library/Application Support/ClaudeCode/managed-settings.json" /etc/claude-code/managed-settings.json; do
    [ -f "$f" ] || continue
    files+=("$f")
    case "$f" in "$cfg/settings.json" | */managed-settings.json) mfiles+=("$f") ;; esac
  done
  # Rows {id, enabled[, projectPath]} in: "on" when candor is, "off" when it is not, nothing when the rows cannot say. The CLI lists
  # every project's installs, so a disabled row with a projectPath may be another project's and says nothing alone.
  prog='[.[] | select(type == "object") | {n: ((.id // "") | tostring | split("@")[0]), e: (.enabled != false), p: ((.projectPath // "") != "")}] as $r
    | if any($r[]; .n == "candor" and .e) then "on"
      elif any($r[]; (.n == "candor" and (.p | not)) or (.n == "task-runner" and .e)) then "off" else empty end'
  if [ -f "$here/../../candor/hooks/gate.sh" ]; then
    on=on
  else
    if command -v timeout >/dev/null 2>&1; then cap=(timeout 10)
    elif command -v gtimeout >/dev/null 2>&1; then cap=(gtimeout 10)
    elif command -v perl >/dev/null 2>&1; then cap=(perl -e 'alarm shift; exec @ARGV' 10); fi
    if [ ${#cap[@]} -gt 0 ] && command -v claude >/dev/null 2>&1; then
      rows=$(cd "$pd" && exec "${cap[@]}" claude plugin list --json </dev/null 2>/dev/null) || rows=""
      on=$(printf '%s\n' "$rows" | jq -r "if type == \"array\" then . else empty end | $prog" 2>/dev/null) || on=""
    fi
    if [ -z "$on" ] && [ ${#files[@]} -gt 0 ]; then
      rows=$(jq -c -s 'map(.enabledPlugins // {}) | add | to_entries | map({id: .key, enabled: .value})' "${files[@]}" 2>/dev/null) || rows=""
      on=$(printf '%s\n' "$rows" | jq -r "$prog" 2>/dev/null) || on=""
    fi
  fi
  case "$on" in
    off)
      printf '%s: candor is not enabled here, so nothing checks this run'"'"'s close; install it with `claude plugin install candor@cc-plugins-marketplace --scope local`, or enable it where it is installed (`claude plugin enable`)\n' "$PROG" >&2 ;;
    on)
      # The variable wins over the saved /config option, as in candor's own cc_option.
      for k in CC_CANDOR_GATE TASK_RUNNER_STOP_GATE; do
        v=${!k:-}; how="$k=off"
        if [ -z "$v" ] && [ ${#mfiles[@]} -gt 0 ]; then
          how="its /config option $(printf '%s' "$k" | tr 'A-Z' 'a-z') = off"
          v=$(jq -r -s --arg k "$(printf '%s' "$k" | tr 'A-Z' 'a-z')" '[.[] | .pluginConfigs? | objects | to_entries[]
            | select(.key | startswith("candor@")) | .value.options[$k]? | select(. != null) | if . == false then "off" else tostring end]
            | last // empty' "${mfiles[@]}" 2>/dev/null) || v=""
        fi
        [ "$v" != off ] || off="$off${off:+ and }$how"
      done
      [ -z "$off" ] || printf '%s: candor'"'"'s run check is switched off by %s, so nothing checks this run'"'"'s close; turn it back on to have it checked\n' "$PROG" "$off" >&2 ;;
  esac
  return 0
}

# One sentinel per session (taskmaster 0.56.0): no --session, no sentinel; the key is templates/blocks/phase-file.md's.
# phase.sh runs taskmaster's writer, or without one its block's fallback writes the same file; the shell's directory lets an install recorded there match.
KEY=$(printf '%s' "$SESSION" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
if [ -z "$KEY" ]; then
  printf '%s: no --session, so no build phase sentinel was written\n' "$PROG" >&2
else
  bash "$here/phase.sh" write build --owner task-runner:run --cwd "$PWD" --session "$SESSION" >/dev/null || true
fi

if [ "$resumed" = 1 ]; then
  printf 'resumed %s on %s, registered at start_sha=%s%s (--fresh registers anew)\n' "$SLUG" "${BRANCH:-an unknown branch}" \
    "$(jq -r '.start_sha // "none" | .[0:12]' "$SENT")" "$([ "$reclaimed" = 0 ] || printf ', now owned by this session')"
else
  printf 'registered %s on %s start_sha=%s\n' "$SLUG" "${BRANCH:-an unknown branch}" "${HEAD:0:12}"
fi
[ "$resumed$reclaimed" = 10 ] || no_gate_line || :
