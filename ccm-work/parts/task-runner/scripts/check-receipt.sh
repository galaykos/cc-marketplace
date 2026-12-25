#!/usr/bin/env bash
# check-receipt.sh — `run` runs a check from the repo root and records it in .cc-artifacts/task-runner/receipt.json (under a noclobber lock, so runs at once keep every entry; a tee failure records the run with no output tail, saying why); `check` says it still holds: same HEAD, exit 0, its own log ending `exit 0`, an unchanged digest of tracked changes, untracked files and root .env* files.
# Misses: skip-worktree/assume-unchanged files, other gitignored files, untracked files inside submodules, nested non-submodule repos, a receipt written by hand, a lock holder stalled past RECEIPT_LOCK_STALE_SECONDS between its token check and its rename.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/check-receipt.sh
set -uo pipefail

PROG=check-receipt
# The log keeps the command's last TAIL_LINES lines of output; CHECK_RECEIPT_TAIL_LINES sets another whole number.
TAIL_LINES=${CHECK_RECEIPT_TAIL_LINES:-60}
# A receipt lock this old was left by a killed run: its holder reads and rewrites two small files in milliseconds.
RECEIPT_LOCK_STALE_SECONDS=10
RECEIPT_LOCK_TRIES=150 # 0.1 s apart: past the stale age, so a lock a killed run left is always taken over
RECEIPT_WRITE_TRIES=5

print_usage() {
  printf '%s\n' "usage: $PROG run --name <name> [--timeout <seconds>] [--replaces-failed <why>] -- <command...>" \
    "       $PROG check --name <name> [--cmd <expected command>]" \
    "run exits with the command's status (3 usage, 5 not a git work tree); check exits 0 fresh, 1 stale."
}
usage() { printf '%s: usage error: %s\n' "$PROG" "$1" >&2; exit 3; }
stale() { printf 'stale: %s\n' "$1"; exit 1; }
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

MODE=${1:-}
case "$MODE" in
  run | check) shift ;;
  -h | --help) print_usage; exit 0 ;;
  *) usage "the first argument must be run or check" ;;
esac
bad() { [ "$MODE" = check ] && stale "usage error: $1"; usage "$1"; }

NAME=""; TIMEOUT=""; WHY=""; WANT=""; HAS_WANT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) [ $# -ge 2 ] || bad "--name needs an argument"; NAME=$2; shift 2 ;;
    --timeout) [ "$MODE" = run ] || bad "--timeout belongs to run"; [ $# -ge 2 ] || bad "--timeout needs an argument"; TIMEOUT=$2; shift 2 ;;
    --replaces-failed) [ "$MODE" = run ] || bad "--replaces-failed belongs to run"; [ $# -ge 2 ] && [ -n "$2" ] || bad "--replaces-failed needs its reason"; WHY=$2; shift 2 ;;
    --cmd) [ "$MODE" = check ] || bad "--cmd belongs to check"; [ $# -ge 2 ] || bad "--cmd needs an argument"; WANT=$2; HAS_WANT=1; shift 2 ;;
    --) shift; break ;;
    *) bad "unknown argument: $1" ;;
  esac
done
case "$NAME" in
  "") bad "need --name <name>" ;;
  *[!a-zA-Z0-9._-]*) bad "--name takes letters, digits, '.', '_' and '-' only: $NAME" ;;
esac
case "$TIMEOUT" in "" | *[!0-9]*) [ -z "$TIMEOUT" ] || bad "--timeout takes whole seconds: $TIMEOUT" ;; esac
[ "$MODE" = check ] && [ $# -gt 0 ] && bad "check takes no command"
[ "$MODE" = run ] && [ $# -eq 0 ] && bad "need the command after --"
[ "$MODE" = check ] || case "$TAIL_LINES" in '' | *[!0-9]*) bad "CHECK_RECEIPT_TAIL_LINES takes a whole number: $TAIL_LINES" ;; esac

if ! ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || [ -z "$ROOT" ]; then
  [ "$MODE" = check ] && stale "not inside a git work tree"
  printf '%s: not inside a git work tree; nothing was run\n' "$PROG" >&2; exit 5
fi
TR=$(tr_state_dir "$ROOT")
RECEIPT_REL=.cc-artifacts/task-runner/receipt.json
RECEIPT="$ROOT/$RECEIPT_REL"
HEAD=$(git -C "$ROOT" rev-parse -q --verify HEAD 2>/dev/null) || HEAD=""
LOG_REL=".cc-artifacts/task-runner/receipts/$NAME-${HEAD:0:12}.txt"

# The working tree's digest, which every reader of the receipt recomputes byte for byte. Reads ROOT; never writes the repository's index.
tree_digest() {
  local diff=(diff --binary --no-color --no-ext-diff --no-textconv --no-renames --submodule=diff --ignore-submodules=none)
  local idx tmp f p mode out rc n=0 paths=() hashed=() hashes=()
  idx=$(git -C "$ROOT" rev-parse --git-path index) || return 1
  case "$idx" in /*) ;; *) idx="$ROOT/$idx" ;; esac
  tmp=$(mktemp "${TMPDIR:-/tmp}/receipt-index.XXXXXX") || return 1
  if ! cp -p "$idx" "$tmp" 2>/dev/null; then rm -f "$tmp"; return 1; fi
  # Declared with its value: bash 3.2 exports a bare `local -x` as an empty string, and git then reads the index path `./`.
  local -x GIT_INDEX_FILE="$tmp"
  if ! { git -C "$ROOT" ls-files -z --others --exclude-standard -- . ':(exclude).claude/' ':(exclude).cc-artifacts/' ':(exclude)taskmaster-docs/' &&
    git -C "$ROOT" ls-files -z --others --exclude-standard -- .claude/skills .claude/agents .claude/commands .claude/hooks .claude/settings.json &&
    git -C "$ROOT" ls-files -z --others --ignored --exclude-standard -- '.env*'; } > "$tmp.paths"; then
    rm -f "$tmp" "$tmp.paths"; return 1
  fi
  while IFS= read -r -d '' f; do
    paths+=("$f")
    p="$ROOT/$f"
    if [ -f "$p" ] && [ ! -L "$p" ] && [ -r "$p" ] && [[ $f != *$'\n'* ]]; then hashed+=("$f"); fi
  done < "$tmp.paths"
  if [ ${#hashed[@]} -gt 0 ]; then
    out=$(printf '%s\n' "${hashed[@]}" | git -C "$ROOT" hash-object --no-filters --stdin-paths) || { rm -f "$tmp" "$tmp.paths"; return 1; }
    hashes=($out)
    [ ${#hashes[@]} -eq ${#hashed[@]} ] || { rm -f "$tmp" "$tmp.paths"; return 1; }
  fi
  out=$({
    printf 'staged\n' && git -C "$ROOT" "${diff[@]}" --cached &&
      printf 'unstaged\n' && git -C "$ROOT" "${diff[@]}" &&
      printf 'untracked\n' &&
      if [ ${#paths[@]} -gt 0 ]; then
        for f in "${paths[@]}"; do
          p="$ROOT/$f"
          mode=100644; [ -x "$p" ] && mode=100755
          if [ -L "$p" ]; then printf '%s\0link %s\n' "$f" "$(readlink "$p")"
          elif [ $n -lt ${#hashed[@]} ] && [ "${hashed[$n]}" = "$f" ]; then printf '%s\0blob %s %s\n' "$f" "${hashes[$n]}" "$mode"; n=$((n + 1))
          elif [ -f "$p" ]; then printf '%s\0blob %s %s\n' "$f" "$(git -C "$ROOT" hash-object --no-filters -- "$f" 2>/dev/null || echo unreadable)" "$mode"
          else printf '%s\0other\n' "$f"
          fi
        done
      fi
  } | git -C "$ROOT" hash-object --stdin)
  rc=$?
  rm -f "$tmp" "$tmp.paths" "$tmp.lock"
  [ "$rc" = 0 ] && printf '%s\n' "$out"
}

# Each argument as one shell word, single-quoted only when it needs to be, so the recorded command reruns as it ran.
words() {
  local a q out=""
  for a in "$@"; do
    case "$a" in
      "" | *[!A-Za-z0-9_./:@%+,-]*)
        q=""
        while [[ $a == *"'"* ]]; do q="$q${a%%"'"*}'\\''"; a=${a#*"'"}; done
        a="'$q$a'" ;;
    esac
    out="$out${out:+ }$a"
  done
  printf '%s' "$out"
}

if [ "$MODE" = check ]; then
  command -v jq >/dev/null 2>&1 || stale "jq is not installed, so the receipt cannot be read"
  [ -f "$RECEIPT" ] || stale "no receipt has been written ($RECEIPT_REL)"
  [ -n "$HEAD" ] || stale "the repository has no commit yet"
  field() { jq -r --arg n "$NAME" "$1" "$RECEIPT" 2>/dev/null; }
  [ "$(field 'type == "object" and .version == 1 and (.head | type) == "string" and (.tree | type) == "string" and (.checks | type) == "object"')" = true ] ||
    stale "the receipt cannot be read ($RECEIPT_REL)"
  was=$(field .head)
  [ "$was" = "$HEAD" ] || stale "the receipt is for another commit (${was:0:7}), not ${HEAD:0:7}"
  [ "$(field '.checks[$n] | type')" = object ] || stale "the receipt holds no $NAME check"
  cmd=$(field '.checks[$n].cmd | strings | gsub("[[:cntrl:]]"; " ")')
  # The run records a whole check as bash -c '<check>', and a caller asks for the check itself.
  [ "$HAS_WANT" = 0 ] || [ "$(field '.checks[$n].cmd | strings')" = "$WANT" ] || [ "$(field '.checks[$n].cmd | strings')" = "$(words bash -c "$WANT")" ] || stale "recorded command differs: $cmd"
  code=$(field '.checks[$n].exit | tojson')
  [ "$code" = 0 ] || stale "$NAME failed at ${HEAD:0:7} (exit $code)"
  log=$(field '.checks[$n].log | strings')
  # A receipt copied over from .claude/task-runner/ (before 2026-11-14) names its log there, which is left in place.
  [ "$log" = "$LOG_REL" ] || [ "$log" = ".claude/task-runner/receipts/$NAME-${HEAD:0:12}.txt" ] || stale "the $NAME log is not the one this script writes (${log:-none recorded})"
  [ -f "$ROOT/$log" ] || stale "the $NAME log is missing ($log)"
  [ "$(tail -n 1 "$ROOT/$log")" = "exit 0" ] || stale "the $NAME log does not end with exit 0 ($log)"
  now=$(tree_digest) || stale "the working tree could not be read"
  [ "$(field .tree)" = "$now" ] || stale "files changed since $NAME ran at ${HEAD:0:7}"
  gone=$(field '.checks[$n].replaced | select(type == "object") | "; it replaced the failed run of \(.cmd) (exit \(.exit)): \(.why)" | gsub("[[:cntrl:]]"; " ")')
  printf 'fresh: %s passed at %s (%s)%s\n' "$NAME" "${HEAD:0:7}" "$cmd" "$gone"
  exit 0
fi

# Runs at once share receipt.json: a noclobber (O_EXCL) file serializes the read-modify-write, not mkdir (uutils mkdir lets two
# win, rationale/derivations/plugin-candor.md § Marker lock) or flock (not on macOS); `printf`, since a failed redirect on `:` exits POSIX mode.
# The lock holds this run's token. A stale one is broken by a rename, which only one waiter wins, and a lock another run
# took since the stat is linked back; a run removes only a lock holding its own token.
lock_file="$TR/.receipt.lock"; lock_held=""; lock_token="$$.$(date +%s).$RANDOM"
mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null; }
lock_take() {
  local n=0 m rc
  while [ "$n" -lt "$RECEIPT_LOCK_TRIES" ]; do
    set -C; { printf '%s\n' "$lock_token" > "$lock_file"; } 2>/dev/null; rc=$?; set +C
    [ "$rc" = 0 ] && { lock_held=1; return 0; }
    m=$(mtime "$lock_file")
    case "$m" in
      '') [ -e "$lock_file" ] || [ -w "$TR" ] || return 1 ;;
      *[!0-9]*) sleep 0.1 ;;
      *)
        if [ $(( $(date +%s) - m )) -le "$RECEIPT_LOCK_STALE_SECONDS" ]; then sleep 0.1
        elif mv "$lock_file" "$lock_file.stale.$$" 2>/dev/null; then
          m=$(mtime "$lock_file.stale.$$")
          case "$m" in '' | *[!0-9]*) ;; *) [ $(( $(date +%s) - m )) -gt "$RECEIPT_LOCK_STALE_SECONDS" ] || ln "$lock_file.stale.$$" "$lock_file" 2>/dev/null ;; esac
          rm -f "$lock_file.stale.$$" 2>/dev/null
        fi ;;
    esac
    n=$((n + 1))
  done
  return 1
}
lock_drop() {
  [ -z "$lock_held" ] || [ "$(cat "$lock_file" 2>/dev/null)" != "$lock_token" ] || rm -f "$lock_file" 2>/dev/null
  lock_held=""
}

CMD=$(words "$@")
TREE=""
[ -z "$HEAD" ] || TREE=$(tree_digest) || TREE=""
same_tree() {
  jq -r --arg h "$HEAD" --arg t "$TREE" 'type == "object" and .version == 1 and .head == $h and .tree == $t and (.checks | type) == "object"' \
    "$RECEIPT" 2>/dev/null || echo false
}
# The failed run of another command the receipt holds under this name, as {cmd, exit}; else nothing.
failed_other() {
  jq -c --arg n "$NAME" --arg c "$CMD" '.checks[$n] | select(type == "object" and .exit != 0 and .cmd != $c) | {cmd: (.cmd | tostring), exit: .exit}' "$RECEIPT" 2>/dev/null
}
kept() { printf 'the receipt keeps the failed run of a different command at this commit (%s)' "$(printf '%s' "$1" | jq -r .cmd)"; }
HOW_TO_REPLACE='run that command again to replace it, or, when it was not this check, add --replaces-failed "<why>"'
# Said before the run too: the command may be a long suite, and its result will go nowhere.
if [ -z "$WHY" ] && [ -n "$HEAD" ] && [ -n "$TREE" ] && command -v jq >/dev/null 2>&1 && [ "$(same_tree)" = true ]; then
  FAILED=$(failed_other)
  [ -z "$FAILED" ] || printf "%s: running %s, but its result will not be recorded: %s; %s\n" "$PROG" "$NAME" "$(kept "$FAILED")" "$HOW_TO_REPLACE" >&2
fi
# The output tail is kept from a temp file. With none the command still runs, but the tree digest needed one in the same TMPDIR,
# so no receipt is written (said below); a tee that fails leaves the run recorded without its tail.
OUT=$(mktemp "${TMPDIR:-/tmp}/check-receipt.XXXXXX" 2>/dev/null) || OUT=""
trap '[ -z "$OUT" ] || rm -f "$OUT"; lock_drop' EXIT

CAP=()
if [ -n "$TIMEOUT" ]; then
  for bin in timeout gtimeout; do
    command -v "$bin" >/dev/null 2>&1 || continue
    if "$bin" -k 1 1 true >/dev/null 2>&1; then CAP=("$bin" -k 10 "$TIMEOUT"); else CAP=("$bin" "$TIMEOUT"); fi
    break
  done
  [ ${#CAP[@]} -gt 0 ] || printf '%s: no timeout or gtimeout here; running without the %ss cap\n' "$PROG" "$TIMEOUT" >&2
fi

run_cmd() { cd "$ROOT" || exit 1; if [ ${#CAP[@]} -gt 0 ]; then exec "${CAP[@]}" "$@"; else exec "$@"; fi; }
NOTAIL=""
if [ -n "$OUT" ]; then
  # A tee that stops early hands the rest of the output to cat, so the command never dies of a closed pipe.
  (run_cmd "$@") 2>&1 | { tee "$OUT" || { s=$?; cat; exit "$s"; }; }
  PS=("${PIPESTATUS[@]}"); RC=${PS[0]}
  [ "${PS[1]:-1}" = 0 ] || NOTAIL="tee exited ${PS[1]:-?} writing the temp log"
else
  (run_cmd "$@") 2>&1
  RC=$?; NOTAIL="no temp file could be made in ${TMPDIR:-/tmp}"
fi

skip() { printf '%s: %s exited %s; no receipt written: %s\n' "$PROG" "$NAME" "$RC" "$1" >&2; exit "$RC"; }
[ -n "$HEAD" ] || skip "the repository has no commit yet"
if [ -z "$TREE" ]; then
  [ -n "$OUT" ] || skip "no temp file could be made in ${TMPDIR:-/tmp}, so the working tree could not be read"
  skip "the working tree could not be read"
fi
command -v jq >/dev/null 2>&1 || skip "jq is not installed"
mkdir -p "$TR/receipts" 2>/dev/null || skip "cannot create .cc-artifacts/task-runner/receipts"
[ -e "$TR/.gitignore" ] || printf '*\n' > "$TR/.gitignore" 2>/dev/null
AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)
# The rename into receipt.json happens only while the lock still holds this run's token: a lock another run broke and took
# meanwhile is seen there, and the read-modify-write starts over from a fresh read, at most RECEIPT_WRITE_TRIES times.
tries=0
while :; do
tries=$((tries + 1))
lock_take || printf '%s: %s is held past %ss; writing the receipt unlocked\n' "$PROG" "${lock_file#"$ROOT"/}" "$((RECEIPT_LOCK_TRIES / 10))" >&2
# Read under the lock: another run may have rewritten the receipt while this one ran.
SAME=$(same_tree)
# A passing run of another command replaces a failed one only when --replaces-failed says why; the entry then keeps both, and
# a later run of the same check at this commit and tree keeps saying so.
REPL=null
if [ "$SAME" = true ]; then
  FAILED=$(failed_other)
  if [ -n "$FAILED" ]; then
    keeps=$(kept "$FAILED")
    [ -n "$WHY" ] || skip "$keeps; $HOW_TO_REPLACE"
    [ "$RC" = 0 ] || skip "$keeps; --replaces-failed takes a passing run"
    REPL=$(printf '%s' "$FAILED" | jq -c --arg w "$WHY" '. + {why: $w}') || skip "cannot build the receipt entry"
  else
    REPL=$(jq -c --arg n "$NAME" '.checks[$n].replaced? // null' "$RECEIPT" 2>/dev/null) || REPL=null
  fi
fi
{
  printf '$ %s\n' "$CMD"
  if [ -n "$NOTAIL" ]; then
    printf '(output not kept: %s)\n' "$NOTAIL"
  else
    tail -n "$TAIL_LINES" "$OUT"
    [ ! -s "$OUT" ] || [ "$TAIL_LINES" = 0 ] || [ -z "$(tail -c 1 "$OUT")" ] || printf '\n'
  fi
  printf 'exit %s\n' "$RC"
} > "$ROOT/$LOG_REL" 2>/dev/null || skip "cannot write $LOG_REL"

ENTRY=$(jq -n --arg cmd "$CMD" --argjson exit "$RC" --arg log "$LOG_REL" --arg at "$AT" --argjson r "$REPL" \
  '{cmd: $cmd, exit: $exit, log: $log, at: $at} + (if $r == null then {} else {replaced: $r} end)') || skip "cannot build the receipt entry"
if [ "$SAME" = true ]; then
  jq --arg n "$NAME" --argjson e "$ENTRY" '.checks[$n] = $e' "$RECEIPT" > "$RECEIPT.tmp.$$"
else
  jq -n --arg n "$NAME" --argjson e "$ENTRY" --arg h "$HEAD" --arg t "$TREE" '{version: 1, head: $h, tree: $t, checks: {($n): $e}}' > "$RECEIPT.tmp.$$"
fi || { rm -f "$RECEIPT.tmp.$$"; skip "cannot write $RECEIPT_REL"; }
if [ -z "$lock_held" ] || [ "$(cat "$lock_file" 2>/dev/null)" = "$lock_token" ]; then
  mv "$RECEIPT.tmp.$$" "$RECEIPT" || { rm -f "$RECEIPT.tmp.$$"; skip "cannot write $RECEIPT_REL"; }
  break
fi
rm -f "$RECEIPT.tmp.$$"; lock_held=""
[ "$tries" -lt "$RECEIPT_WRITE_TRIES" ] || skip "another run took the receipt lock $tries times while this one wrote; run it again"
done
lock_drop
printf '%s: %s exited %s at %s; recorded in %s%s\n' "$PROG" "$NAME" "$RC" "${HEAD:0:7}" "$RECEIPT_REL" "${NOTAIL:+ with no output in its log: $NOTAIL}" >&2
exit "$RC"
