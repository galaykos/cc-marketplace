#!/usr/bin/env bash
# register-run.sh — the one writer of .cc-artifacts/task-runner/active-run.json: resumes a same branch+slug+index run (its mtime is where gate records count from, kept even when a resume from another session moves session_id, the owner ccm-guard's Stop gate holds; --fresh, or no --index, registers anew); else deletes stale gate records and saved reviewer returns, arms rv/ rt/ bg/ nc/ reductions/, writes slug, base, branch, start_sha, session_id. A fresh registration makes and moves to a new branch only with --branch <name>, and works on the default branch only with --stay, remembered for the run; there with neither it registers nothing and exits 5 with a message that names both, for Claude to ask the user. It also exits 5 when the index already has cards done or in progress, unless --from-here says their commits are on the default branch. Sets this session's phase build through phase.sh: ccm-work's writer, else its fallback (none without --session); seeds env-notes.md. A fresh registration, or a resume that changes its owner, says on stderr when ccm-guard's Stop gate (clause 4) will not check this run's close, and nothing when that cannot be told.
# Misses: whether the model runs the line it reads, or asked before it passed --branch or --stay (agent-graded); a default branch that is neither origin/HEAD nor a local main or master, an earlier run whose finished cards the index does not show, or whose commits are not on the branch --from-here was passed on; a sentinel written by hand, which carries no start_sha and so does not arm the range-review check; an owner when CLAUDE_CODE_SESSION_ID is unset (every session is then held); a phase writer that may not be the copy Claude Code loaded (phase.sh's Misses); for the no-gate line: a session started in a subdirectory the shell has left, a CLI that outlives its 10 s through a child (perl's alarm ends the CLI alone), a candor or a settings file the session alone was started with (--plugin-dir, --settings), a switch set for this command alone, disableAllHooks, managed settings other than managed-settings.json when the CLI does not answer, and then an enabled candor that is not installed.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/register-run.sh (marketplace repository)

# Usage:
#   register-run.sh [--index <00-INDEX.md>] [--slug <name>] [--session <id>] [--fresh] [--branch <name> | --stay] [--from-here]
#
# Exit: 0 registered or resumed, 3 usage, 5 not a git work tree, not writable, the user's branch answer missing, or no run branch made.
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

INDEX=""; SLUG=""; SESSION=""; FRESH=0; STAY=0; HERE=0; NEWBR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --index) [ $# -ge 2 ] || usage "--index needs an argument"; INDEX="$2"; shift 2 ;;
    --slug) [ $# -ge 2 ] || usage "--slug needs an argument"; SLUG="$2"; shift 2 ;;
    --session) [ $# -ge 2 ] || usage "--session needs an argument"; SESSION="$2"; shift 2 ;;
    --fresh) FRESH=1; shift ;;
    --branch) [ $# -ge 2 ] || usage "--branch needs an argument"; NEWBR="$2"; shift 2 ;;
    --stay) STAY=1; shift ;;
    --from-here) HERE=1; shift ;;
    -h | --help) grep -E '^#' "$0" | sed 's/^#!.*//; s/^# \{0,1\}//'; exit 0 ;;
    *) usage "unknown argument: $1" ;;
  esac
done
[ -z "$NEWBR" ] || [ "$STAY" = 0 ] || usage "--branch and --stay answer the same question; pass one"
[ -z "$NEWBR" ] || { [ "$NEWBR" != HEAD ] && git check-ref-format "refs/heads/$NEWBR" && case "$NEWBR" in -*) false ;; esac; } || usage "--branch is not a name git takes for a branch: $NEWBR"

TOP=$(git rev-parse --show-toplevel 2>/dev/null) || case "$(LC_ALL=C git rev-parse --show-toplevel 2>&1)" in
  # Not git's other refusals (a broken worktree link, dubious ownership, a bare repository), which `git init` does not fix.
  *"not a git repository (or any"*) die "not inside a git work tree; run \`git init\` here and make a first commit, then register again" ;;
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

here=$(cd "$(dirname "$0")" && pwd)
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

resumed=0; reclaimed=0; moved=0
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
      moved=1; [ -z "$OWNER" ] || reclaimed=1
    fi
  fi
fi

# recorded_branch <state file>: the branch it names when it records this slug and index, else nothing. grep and sed, since jq may be absent.
recorded_branch() {
  [ -r "$1" ] && grep -qF -- "\"slug\":\"$(esc "$SLUG")\"" "$1" || return 0
  if [ -n "$IDX_REL" ]; then grep -qF -- "\"index_path\":\"$(esc "$IDX_REL")\"" "$1" || return 0
  elif grep -qF '"index_path"' "$1"; then return 0; fi
  sed -n 's/.*"branch":"\([^"]*\)".*/\1/p' "$1"
}
# default_branch: origin/HEAD's, unless a rename left it naming a branch that is gone; else a local main or master; else nothing.
default_branch() {
  local d c
  d=$(git -C "$ROOT" symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null || true)
  if [ -n "$d" ] && git -C "$ROOT" show-ref --verify --quiet "$d"; then printf '%s' "${d#refs/remotes/origin/}"; return 0; fi
  for c in main master; do
    if git -C "$ROOT" show-ref --verify --quiet "refs/heads/$c"; then printf '%s' "$c"; return 0; fi
  done
}
started_cards() {
  { bash "$here/card-status.sh" --index "$INDEX" --list --words 2>/dev/null || :; } | awk -F'\t' '$2 == "done" || $2 == "in_progress" { n++ } END { print n + 0 }'
}
# name_taken <name>: a branch, a tag or a remote's branch has it, or branches live under it; show-ref sees the other spelling on a case-insensitive disk.
name_taken() {
  [ -n "$(git -C "$ROOT" for-each-ref --count=1 "refs/heads/$1" "refs/tags/$1" "refs/remotes/*/$1" "refs/remotes/*/$1/**")" ] \
    || git -C "$ROOT" show-ref --verify --quiet "refs/heads/$1"
}
# free_name <name>: <name> cleaned to what git takes, with -2, -3 … when it is taken: a proposal for the question, never used unasked.
free_name() {
  local stem name n=1
  stem=$(printf '%s' "$1" | LC_ALL=C tr -cs 'A-Za-z0-9_-' '-' | sed 's/^-*//; s/-*$//')
  case "$stem" in '' | HEAD) stem=run ;; esac
  name=$stem
  while name_taken "$name"; do n=$((n + 1)); name=$stem-$n; done
  printf '%s' "$name"
}
# held_elsewhere <default>: exits 5 when this index has started cards and nothing says their commits are on <default>.
held_elsewhere() {
  local def="$1" at
  [ -n "$IDX_REL" ] && [ "$HERE" = 0 ] && [ "$(started_cards)" != 0 ] || return 0
  at=$(recorded_branch "$SENT"); [ -n "$at" ] || at=$(recorded_branch "$TR/closed-run.json")
  [ "$at" = "$def" ] || die "cards in this index are already done or in progress, and their commits may not be on $def${at:+ (the run was last registered on $at)}: switch to the branch that holds them and register again, or pass --from-here when $def has them, or, when the user wants to go on on $def, --stay"
}
# ask_branch <default>: exits 5 with the question the user has to answer; nothing is registered.
ask_branch() {
  local pr="a pull request can be opened from it"
  [ -n "$(git -C "$ROOT" remote)" ] || pr="there is no remote here, so no pull request can be opened from it"
  die "$1 is the default branch and neither --branch nor --stay was given, so nothing is registered. Which branch the run works on is the user's choice: ask them, then register again with --branch <name> (a new branch, for example $(free_name "$SLUG"); uncommitted changes come along, and $pr) or --stay (every card is committed straight onto $1)"
}
# make_branch <name>: makes the branch the user named from HEAD, moves this run to it and sets BRANCH. `git switch`, since checkout drops a merge waiting for its commit.
make_branch() {
  local name="$1" from=${BRANCH:-HEAD}
  ! name_taken "$name" || die "$name is taken here (a branch, a tag or a remote's branch has that name, or branches live under it): ask the user for another, for example $(free_name "$name"), or, when they meant the branch that exists, switch to it and register again without --branch"
  # A post-checkout hook's exit status is git's own here, so the branch HEAD is on afterwards is what counts.
  git -C "$ROOT" switch -q --no-track -c "$name" >&2 || :
  [ "$(git -C "$ROOT" symbolic-ref -q HEAD 2>/dev/null || :)" = "refs/heads/$name" ] \
    || die "could not move this run from $from to a new branch $name (git's reason is above); fix that and register again"
  BRANCH=$name
  printf '%s: this run works on the new branch %s, made from %s\n' "$PROG" "$name" "$from" >&2
}
if [ "$resumed" = 1 ]; then
  [ -z "$NEWBR" ] || [ "$NEWBR" = "$BRANCH" ] || die "this run is already registered on $BRANCH and goes on there without --branch; to start it over on $NEWBR, pass --fresh too"
else
  def=$(default_branch)
  if [ -n "$BRANCH" ] && [ "$BRANCH" != HEAD ] && [ "$BRANCH" = "$def" ]; then
    # Every unnamed inline list has the slug run, so a --stay recorded under it may be another list's.
    if [ "$STAY$FRESH$HERE" = 000 ] && [ -z "$NEWBR" ] && [ "$IDX_REL$SLUG" != run ] && [ "$(recorded_branch "$SENT")" = "$BRANCH" ] && grep -qF '"stay":true' "$SENT"; then
      STAY=1; printf '%s: staying on %s, as this run was first registered with --stay\n' "$PROG" "$def" >&2
    fi
    if [ "$STAY" = 0 ]; then
      [ "$NEWBR" != "$def" ] || die "$def is the default branch; pass --stay to work on it"
      held_elsewhere "$def"
      [ -n "$NEWBR" ] || ask_branch "$def"
    fi
  fi
  [ -z "$NEWBR" ] || [ "$NEWBR" = "$BRANCH" ] || make_branch "$NEWBR"
fi

if [ "$resumed" = 0 ]; then
  DEF=$(git -C "$ROOT" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
  gone=""
  git -C "$ROOT" rev-parse -q --verify "$DEF^{commit}" >/dev/null 2>&1 || { gone=${DEF##*/}; DEF=""; }
  for c in main master origin/main origin/master; do
    [ -z "$DEF" ] || break
    [ "${c##*/}" != "$gone" ] || continue
    git -C "$ROOT" rev-parse -q --verify "$c^{commit}" >/dev/null 2>&1 && DEF=$c
  done
  BASE=""
  [ -z "$DEF" ] || BASE=$(git -C "$ROOT" merge-base HEAD "$DEF" 2>/dev/null || true)
  [ -n "$BASE" ] || { BASE=$HEAD; printf '%s: no default branch to merge-base with; base is HEAD\n' "$PROG" >&2; }

  rm -f "$TR/gate-pass.json" "$TR/bg/bg-$HEAD.json" "$TR/closed-run.json" "$TR"/rv/return-*.md "$TR"/rt/return-*.md
  idx_json=""; own_json=""; stay_json=""
  [ "$STAY" = 0 ] || stay_json=',"stay":true'
  [ -z "$IDX_REL" ] || idx_json=$(printf ',"index_path":"%s"' "$(esc "$IDX_REL")")
  [ -z "$OWNER" ] || own_json=$(printf ',"session_id":"%s"' "$OWNER")
  mk_tmp || die "cannot write $SENT"
  # closer: this task-runner ships close-run.sh, so ccm-guard's clause 4 asks for its gate pass on this run.
  printf '{"slug":"%s","base":"%s","branch":"%s","start_sha":"%s","closer":"close-run.sh"%s%s%s}\n' \
    "$(esc "$SLUG")" "$BASE" "$(esc "$BRANCH")" "$HEAD" "$idx_json" "$own_json" "$stay_json" > "$tmp" && mv -f "$tmp" "$SENT" \
    || die "cannot write $SENT"
  tmp=""
fi

# no_gate_state <dir> prints "on <ids>" when candor is enabled for a session started in <dir>, "off" when it is not, else nothing (or
# "unsure"): from the CLI, else the settings files. "off" needs a source naming candor as off or this task-runner as on.
no_gate_state() {
  local d="$1" top main f rows="" on="" prog cap files
  cap=(); files=()
  top=$(git -C "$d" rev-parse --show-toplevel 2>/dev/null) || top=$d
  main=$(cd "$d" 2>/dev/null && f=$(git rev-parse --git-common-dir 2>/dev/null) && cd "$f/.." 2>/dev/null && pwd -P) || main=$top
  # A disabled row with a projectPath may be another project's, so it proves nothing; one above or below <dir> may be where this session started.
  prog='[.[] | select(type == "object") | {i: ((.id // "") | tostring), e: (.enabled != false), p: ((.projectPath // "") | tostring)}
      | . + {n: (.i | split("@")[0])}] as $r
    | [$r[] | select(.n == "ccm-guard" and .e) | .i] as $on
    | if ($on | length) > 0 then "on " + ($on | unique | join(" "))
      elif any($r[] | select(.n == "ccm-guard" and .p != "" and .p != $m) | .p;
        (startswith($d + "/") and (startswith($d + "/.claude/worktrees/") | not)) or (. as $p | $d | startswith($p + "/"))) then "unsure"
      elif any($r[]; (.n == "ccm-guard" and .p == "") or (.n == "ccm-work" and .e)) then "off" else empty end'
  if command -v timeout >/dev/null 2>&1; then cap=(timeout 10)
  elif command -v gtimeout >/dev/null 2>&1; then cap=(gtimeout 10)
  elif command -v perl >/dev/null 2>&1; then cap=(perl -e 'alarm shift; exec @ARGV' 10); fi
  if [ ${#cap[@]} -gt 0 ] && command -v claude >/dev/null 2>&1; then
    rows=$(cd "$d" && exec "${cap[@]}" claude plugin list --json </dev/null 2>/dev/null) || rows=""
    on=$(printf '%s\n' "$rows" | jq -r --arg d "$d" --arg m "$main" "if type == \"array\" then . else empty end | $prog" 2>/dev/null) || on=""
  fi
  if [ -z "$on" ]; then
    # The host reads settings.json where the session started, settings.local.json there, at the git toplevel and in a worktree's main checkout (CLI 2.1.341).
    for f in "$cfg/settings.json" "$d/.claude/settings.json" "$main/.claude/settings.local.json" "$top/.claude/settings.local.json" \
      "$d/.claude/settings.local.json" "$managed_mac" "$managed"; do
      [ ! -f "$f" ] || files+=("$f")
    done
    [ ${#files[@]} -gt 0 ] || return 0
    rows=$(jq -c -s 'map(.enabledPlugins // {}) | add | to_entries | map({id: .key, enabled: .value})' "${files[@]}" 2>/dev/null) || rows=""
    on=$(printf '%s\n' "$rows" | jq -r --arg d "$d" --arg m "$main" "$prog" 2>/dev/null) || on=""
  fi
  printf '%s\n' "$on"
}
# no_gate_line: the one stderr line when candor is not enabled here, or its run clause is switched off; silence when that cannot be told.
no_gate_line() {
  command -v jq >/dev/null 2>&1 || return 0
  local cfg="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}" managed=/etc/claude-code/managed-settings.json pd="${CLAUDE_PROJECT_DIR:-}" cwd on k key v how off="" files
  local managed_mac="/Library/Application Support/ClaudeCode/managed-settings.json"
  files=()
  [ -n "$pd" ] && [ -d "$pd" ] || pd=$ROOT
  pd=$(cd "$pd" && pwd -P) && cwd=$(pwd -P) || return 0
  if [ -f "$here/../../../../ccm-guard/parts/candor/hooks/gate.sh" ]; then
    on="on ccm-guard@inline"
  else
    on=$(no_gate_state "$pd")
    # The session may have started in the shell's directory instead: not enabled is said only when both say so.
    if [ "$on" = off ] && [ "$cwd" != "$pd" ]; then on=$(no_gate_state "$cwd"); fi
  fi
  case "$on" in
    off)
      printf '%s: ccm-guard is not enabled here, so nothing checks this run'"'"'s close; install it with `claude plugin install ccm-guard@cc-plugins-marketplace --scope local`, or enable it where it is installed (`claude plugin enable`)\n' "$PROG" >&2 ;;
    "on "*)
      for k in "$cfg/settings.json" "$managed_mac" "$managed"; do [ ! -f "$k" ] || files+=("$k"); done
      # The variable wins over the saved /config option, as in ccm-guard's own cc_option; an option is saved per plugin id.
      for k in CC_CANDOR_GATE TASK_RUNNER_STOP_GATE; do
        v=${!k:-}; how="$k=off"
        if [ -z "$v" ] && [ ${#files[@]} -gt 0 ]; then
          key=$(printf '%s' "$k" | tr 'A-Z' 'a-z'); how="its /config option $key = off"
          v=$(jq -r -s --arg k "$key" --arg ids "${on#on }" '. as $f | [$ids | split(" ")[] | . as $i
            | [$f[] | (try .pluginConfigs[$i].options[$k] catch null) | select(. != null) | tostring] | last // "block"]
            | if all(.[]; . == "off" or . == "false") then "off" else empty end' "${files[@]}" 2>/dev/null) || v=""
        fi
        [ "$v" != off ] || off="$off${off:+ and }$how"
      done
      [ -z "$off" ] || printf '%s: ccm-guard'"'"'s run check is switched off by %s, so nothing checks this run'"'"'s close; turn it back on to have it checked\n' "$PROG" "$off" >&2 ;;
  esac
  return 0
}

# One sentinel per session (taskmaster 0.56.0): no --session, no sentinel; the key is templates/blocks/phase-file.md's.
# phase.sh runs ccm-work's writer, or without one its block's fallback writes the same file; the shell's directory lets an install recorded there match.
KEY=$(printf '%s' "$SESSION" | LC_ALL=C tr -cd 'A-Za-z0-9_-')
if [ -z "$KEY" ]; then
  printf '%s: no --session, so no build phase sentinel was written\n' "$PROG" >&2
else
  bash "$here/phase.sh" write build --owner ccm-work:run --cwd "$PWD" --session "$SESSION" >/dev/null || true
fi

if [ "$resumed" = 1 ]; then
  printf 'resumed %s on %s, registered at start_sha=%s%s (--fresh registers anew)\n' "$SLUG" "${BRANCH:-an unknown branch}" \
    "$(jq -r '.start_sha // "none" | .[0:12]' "$SENT")" "$([ "$reclaimed" = 0 ] || printf ', now owned by this session')"
else
  printf 'registered %s on %s start_sha=%s\n' "$SLUG" "${BRANCH:-an unknown branch}" "${HEAD:0:12}"
fi
[ "$resumed$moved" = 10 ] || no_gate_line || :
# A card set written before 2026-12-29 names commands of plugins that are gone; the run goes on, and the file is not touched.
[ -z "$INDEX" ] || bash "$here/old-names.sh" "$INDEX" "$(dirname "$INDEX")"/[0-9]*.md 2>/dev/null | sed "s/^/$PROG: these cards were written for the old plugins: /" >&2 || :
