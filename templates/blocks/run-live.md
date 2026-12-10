# Shared block templates/blocks/run-live.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/run-live.md
# cc_run_live <tr_dir> <root> <session_id> <card-status.sh>: status 0 when <tr_dir>/active-run.json is a live run: it, its index or a
# scope file there modified within cc_run_ttl_min, naming <session_id> or no session (or no <session_id> given), registered on the branch
# <root> has checked out (or HEAD detached), and its index unreadable or holding a card whose status word is not in --closed.
# cc_run_scopes <tr_dir>: each scope.json or scope-*.json there not older than active-run.json, one per line.
# Misses: a run idle past the TTL (no write to any of those); a scope path holding a newline.
cc_run_ttl_min=1440
cc_run_live() {
  local run="$1/active-run.json" idx owner rb here closed open
  [ -r "$run" ] || return 1
  idx=$(jq -r '.index_path? // empty' "$run" 2>/dev/null)
  case "$idx" in '') ;; /*) ;; *) idx="$2/$idx" ;; esac
  [ -n "$idx" ] && [ -r "$idx" ] || idx=""
  # -L: card-status.sh writes a symlinked index at its target, so the link's own mtime never moves.
  [ -n "$(find -L "$run" ${idx:+"$idx"} "$1"/scope.json "$1"/scope-*.json -prune -mmin -"$cc_run_ttl_min" 2>/dev/null)" ] || return 1
  owner=$(jq -r '.session_id? // empty' "$run" 2>/dev/null)
  [ -z "$owner" ] || [ -z "$3" ] || [ "$owner" = "$3" ] || return 1
  rb=$(jq -r '.branch? // empty' "$run" 2>/dev/null)
  here=$(git -C "$2" symbolic-ref -q HEAD 2>/dev/null) && here=${here#refs/heads/} || here=""
  [ -z "$rb" ] || [ -z "$here" ] || [ "$rb" = "$here" ] || return 1
  [ -n "$idx" ] || return 0
  closed=$(bash "$4" --closed 2>/dev/null) || closed=""
  open=$(bash "$4" --index "$idx" --list --words 2>/dev/null |
    awk -F'\t' -v C=" $closed " '{ t++; if (!index(C, " " $2 " ")) o++ } END { if (t > 0) print o + 0 }')
  [ "$open" != 0 ]
}
cc_run_scopes() {
  local run="$1/active-run.json" s
  for s in "$1"/scope.json "$1"/scope-*.json; do
    [ -r "$s" ] || continue
    # bash before 5 reads -nt to the whole second; find -newer decides when neither direction holds.
    if [ "$run" -nt "$s" ] || { ! [ "$s" -nt "$run" ] && [ -n "$(find -L "$run" -prune -newer "$s" 2>/dev/null)" ]; }; then continue; fi
    printf '%s\n' "$s"
  done
}
