#!/usr/bin/env bash
# goal-ledger-check.sh — mechanical gate for goal mode's audit precondition (the ultra skill, Goal audit trail): no auto-take may proceed unaudited.
# Misses: whether every auto-take was logged — it proves the ledger exists, has entries and is writable; entry completeness stays a prose obligation.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/goal-ledger-check.sh (marketplace repository)

#   --slug <slug>         verify .cc-artifacts/taskmaster/goal-ledger-<slug>.md exists,
#                         is non-empty, and contains at least one decision entry
#                         (a "## " or "- " line beyond the header). Run it BEFORE
#                         task-cards stamps `Goal: true` into 00-INDEX.md.
#   --init --slug <slug>  create the ledger with a header if absent, then verify
#                         writability by appending+removing a probe line. Run it
#                         at goal activation. Prints `ledger: <absolute path>`: append there.
#
# Exit codes:
#   0  ledger present/writable (per mode)
#   2  violation (reason on stderr)
#   3  usage error
set -euo pipefail

PROG=goal-ledger
usage() { printf '%s: usage error: %s\n' "$PROG" "$1" >&2; exit 3; }
violation() { printf '%s: %s\n' "$PROG" "$1" >&2; exit 2; }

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

# newer <a> <b>: a is newer than b. bash before 5 reads -nt to the whole second, so find -L -newer (-L follows a link as -nt does)
# decides only when neither -nt direction holds. GNU and current BSD find keep the nanoseconds; -nt stays for a find that does not (busybox).
newer() { [ "$1" -nt "$2" ] || { ! [ "$2" -nt "$1" ] && [ -n "$(find -L "$1" -prune -newer "$2" 2>/dev/null)" ]; }; }

slug=""; init=0
# The default ledger dir hangs off the project root, so a session started in a subdirectory does not nest a second ledger under it.
if [ -n "${GOAL_LEDGER_DIR:-}" ]; then base=$GOAL_LEDGER_DIR; else
  # In a repository the physical path: the block climbs by .., which a symlinked cwd would take out of the project.
  cwd=$PWD; ! git rev-parse --git-dir >/dev/null 2>&1 || cwd=$(pwd -P)
  root=$(cc_state_root "$cwd") || root=$cwd
  base="$root/.cc-artifacts/taskmaster"
fi
while [ $# -gt 0 ]; do
  case "$1" in
    --slug) [ $# -ge 2 ] || usage "--slug needs an argument"; slug="$2"; shift 2 ;;
    --init) init=1; shift ;;
    -h|--help) awk 'NR > 1 && !/^#/ && NF { exit } NR > 1 && /^#/ { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) usage "unknown argument: $1" ;;
  esac
done
[ -n "$slug" ] || usage "need --slug <slug>"
case "$slug" in *[!a-zA-Z0-9._-]*) usage "slug carries path characters: $slug" ;; esac

ledger="$base/goal-ledger-$slug.md"
# Plugins before 2026-11-14 kept the ledger in .claude/taskmaster/; read it while the new one is absent, and --init copies it over once.
old=""; [ -n "${GOAL_LEDGER_DIR:-}" ] || old="${base%.cc-artifacts/taskmaster}.claude/taskmaster/goal-ledger-$slug.md"

if [ "$init" = 1 ]; then
  mkdir -p "$base" 2>/dev/null || violation "init-failed: cannot create $base"
  # The ledgers ignore themselves, and only themselves: specs and cards share this dir and a consumer repo may track them.
  # `|| :` is load-bearing: under set -e a read-only state dir would end the check before it reports.
  [ -e "$base/.gitignore" ] || printf '/goal-ledger-*.md\n/ledger-*.md\n' > "$base/.gitignore" 2>/dev/null || :
  if [ ! -e "$ledger" ] && [ -n "$old" ] && [ -f "$old" ]; then
    cp -p "$old" "$ledger" 2>/dev/null || violation "init-failed: cannot copy $old to $ledger"
  fi
  [ -f "$ledger" ] || printf '# Goal ledger — %s\n\n' "$slug" > "$ledger" 2>/dev/null \
    || violation "init-failed: cannot create $ledger"
  # A failed probe append is the exact failure this precondition exists to catch.
  if ! printf '<!-- probe -->\n' >> "$ledger" 2>/dev/null; then
    violation "not-writable: append to $ledger failed — halt, never proceed unaudited"
  fi
  grep -vF '<!-- probe -->' "$ledger" > "$ledger.tmp" && mv "$ledger.tmp" "$ledger"
  # The model appends at this path: from a package inside the repo it is not the cwd-relative one.
  printf 'ledger: %s/goal-ledger-%s.md\n' "$(cd "$base" && pwd)" "$slug"
  exit 0
fi

# A ledger appended at the cwd-relative path (a project below the repo root) counts when the project-root one exists, holds no entry and is older: a stale one from an earlier run must not pass a fresh --init, nor stand in for an --init that never ran. A tie counts as stale: no auto-take goes unaudited.
here_ledger=".cc-artifacts/taskmaster/goal-ledger-$slug.md"
if [ -z "${GOAL_LEDGER_DIR:-}" ] && [ -f "$here_ledger" ] && grep -Eq '^(## |- )' "$here_ledger" && [ -f "$ledger" ] && newer "$here_ledger" "$ledger" \
     && ! grep -Eq '^(## |- )' "$ledger"; then
  printf '%s: note: no entry in %s, reading %s\n' "$PROG" "$ledger" "$here_ledger" >&2
  ledger="$here_ledger"
fi

[ -f "$ledger" ] || [ -z "$old" ] || [ ! -f "$old" ] || ledger="$old"
[ -f "$ledger" ] || violation "no-ledger: $ledger missing — goal mode may not stamp 'Goal: true' without its audit trail"
[ -s "$ledger" ] || violation "empty-ledger: $ledger is empty — no auto-take was audited"
grep -Eq '^(## |- )' "$ledger" \
  || violation "no-entries: $ledger holds no decision entries (no '## '/'- ' lines) — auto-takes were not audited"
exit 0
