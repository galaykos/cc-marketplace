#!/usr/bin/env bash
# gate-mutations.sh — plants each named defect in scripts/gate-mutations.tsv into a scratch copy of the working tree and runs its harness: a harness still green (SURVIVED), a find text not exactly once in its file (CANNOT PLANT) or a harness red before any defect (BASELINE RED) fails the run.
# Misses defects nobody named in the registry and a harness that turns red for an unrelated reason (it reads as KILLED); a harness hung past --max-seconds is TIMEOUT, a failure, never a kill.
# Why, limits, history: rationale/derivations/scripts.md § scripts/gate-mutations.sh
#
#   gate-mutations.sh [--only <name>] [--shard I/N] [--list] [--registry FILE] [--max-seconds N]
#
# Exit: 0 every mutant killed · 1 a SURVIVED, TIMEOUT or CANNOT PLANT row · 2 usage, a malformed row, BASELINE RED or no git
set -u
PROG=${0##*/}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
REG="$ROOT/scripts/gate-mutations.tsv"; only=""; list=0; maxs=600; shard=""
while [ $# -gt 0 ]; do
  case "$1" in
    --only) [ $# -ge 2 ] || { echo "$PROG: --only needs a name" >&2; exit 2; }; only=$2; shift 2 ;;
    --registry) [ $# -ge 2 ] || { echo "$PROG: --registry needs a file" >&2; exit 2; }; REG=$2; shift 2 ;;
    --max-seconds) [ $# -ge 2 ] || { echo "$PROG: --max-seconds needs a number" >&2; exit 2; }; maxs=$2; shift 2 ;;
    --shard) [ $# -ge 2 ] || { echo "$PROG: --shard needs I/N" >&2; exit 2; }; shard=$2; shift 2 ;;
    --list) list=1; shift ;;
    -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "$PROG: unknown argument $1" >&2; exit 2 ;;
  esac
done
case "$maxs" in ''|*[!0-9]*) echo "$PROG: --max-seconds takes whole seconds" >&2; exit 2 ;; esac
[ -r "$REG" ] || { echo "$PROG: no registry at $REG" >&2; exit 2; }
command -v git >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || { echo "$PROG: git and python3 are required" >&2; exit 2; }

# Rows: name<TAB>file<TAB>find<TAB>replace<TAB>harness. In find and replace, \t and \n stand for a tab and a newline, \\ for a backslash.
rows=$(awk -F'\t' '/^[ \t]*(#|$)/ { next } { sub(/\r$/, "") } NF != 5 || $1 !~ /^[a-z0-9][a-z0-9-]*$/ { printf "%s: line %d is not name<TAB>file<TAB>find<TAB>replace<TAB>harness\n", FILENAME, FNR > "/dev/stderr"; bad = 1; next } { gsub(/\t/, "\037"); print } END { exit bad }' "$REG") || exit 2
# Rows travel with a 0x1f separator from here on: tab is whitespace to read, so an empty replace field would collapse and shift the harness into it.
US=$'\037'
[ -n "$only" ] && rows=$(printf '%s\n' "$rows" | awk -F"$US" -v n="$only" '$1 == n')
# The registry groups rows by harness, so taking every Nth row spreads the slow harnesses across shards.
[ -n "$rows" ] || { echo "$PROG: no mutant to run${only:+ named $only}" >&2; exit 2; }
if [ -n "$shard" ]; then
  case "$shard" in *[!0-9/]*|/*|*/|*/*/*|[!0-9]*) echo "$PROG: --shard takes I/N, as 0/6" >&2; exit 2 ;; esac
  si=${shard%/*}; sn=${shard#*/}
  [ "$sn" -gt 0 ] && [ "$si" -lt "$sn" ] || { echo "$PROG: --shard I/N needs 0 <= I < N" >&2; exit 2; }
  rows=$(printf '%s\n' "$rows" | awk -v i="$si" -v n="$sn" '(NR - 1) % n == i')
fi
[ -n "$rows" ] || { [ -n "$shard" ] && { echo "gate-mutations: shard $shard holds no row"; exit 0; }; echo "$PROG: no mutant to run${only:+ named $only}" >&2; exit 2; }
if [ "$list" = 1 ]; then printf '%s\n' "$rows" | awk -F"$US" '{ printf "%-40s %s  →  %s\n", $1, $2, $5 }'; exit 0; fi

if command -v timeout >/dev/null 2>&1; then run_capped() { timeout --kill-after=10 "$maxs" "$@"; }
else run_capped() { "$@"; }; fi

T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
trap 'exit 130' INT TERM
# One base copy of the working tree (tracked and untracked-not-ignored files), committed so harnesses that read git still can.
mkdir -p "$T/base" || exit 2
( cd "$ROOT" && git ls-files -z --cached --others --exclude-standard ) | ( cd "$ROOT" && tar --null -T - -cf - 2>/dev/null ) | tar -xf - -C "$T/base" \
  && ( cd "$T/base" && git init -q . && git add -A && git -c user.email=m@m -c user.name=gate-mutations -c commit.gpgsign=false commit -qm base --no-verify ) \
  || { echo "$PROG: could not build the scratch copy" >&2; exit 2; }

# Baseline: every harness the registry names must be green on the unmutated copy, or a red after planting proves nothing.
# Each runs in its own copy, so residue a harness leaves never reaches the base every mutant is cloned from.
while IFS= read -r h; do
  rm -rf "$T/b" && cp -a "$T/base" "$T/b" || exit 2
  ( cd "$T/b" && run_capped bash -c "$h" ) >"$T/baseline.log" 2>&1 \
    || { echo "BASELINE RED  $h — fix the harness first; tail of its output:"; tail -n 5 "$T/baseline.log"; exit 2; }
done <<EOF_H
$(printf '%s\n' "$rows" | cut -d "$US" -f5 | sort -u)
EOF_H

killed=0 total=0 bad=0
while IFS=$US read -r name file find repl harness; do
  total=$((total + 1))
  rm -rf "$T/m" && cp -a "$T/base" "$T/m" || exit 2
  planted=$(python3 -I - "$T/m/$file" "$find" "$repl" <<'PY'
import sys
def unesc(s):
    out, i = [], 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s) and s[i + 1] in "tn\\":
            out.append({"t": "\t", "n": "\n", "\\": "\\"}[s[i + 1]]); i += 2
        else:
            out.append(s[i]); i += 1
    return "".join(out)
path, find, repl = sys.argv[1], unesc(sys.argv[2]), unesc(sys.argv[3])
try:
    text = open(path, encoding="utf-8", newline="").read()
except OSError:
    print("no-file"); sys.exit(0)
n = text.count(find)
if n != 1:
    print("count-%d" % n); sys.exit(0)
open(path, "w", encoding="utf-8", newline="").write(text.replace(find, repl))
print("ok")
PY
)
  if [ "$planted" != ok ]; then
    case "$planted" in
      no-file) why="$file is missing" ;;
      *) why="$file holds the find text ${planted#count-} times, not once" ;;
    esac
    echo "CANNOT PLANT  $name — $why; the code moved or the row is stale"
    bad=1; continue
  fi
  ( cd "$T/m" && run_capped bash -c "$harness" ) >/dev/null 2>&1
  case $? in
    0) echo "SURVIVED      $name — $harness stayed green with the defect planted in $file"; bad=1 ;;
    124|137) echo "TIMEOUT       $name — $harness ran past ${maxs}s with the defect planted; a hang is not a catch"; bad=1 ;;
    *) echo "KILLED        $name"; killed=$((killed + 1)) ;;
  esac
done <<EOF_ROWS
$rows
EOF_ROWS
echo "gate-mutations: $killed of $total killed"
exit "$bad"
