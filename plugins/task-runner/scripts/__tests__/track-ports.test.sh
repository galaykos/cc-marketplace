#!/usr/bin/env bash
# Harness for track-ports.sh. Load-bearing: two tracks never get one port, a worktree claims from the main
# repository's registry, and a port something listens on is skipped, so a clean claim is not vacuous. Every block a case
# names exactly sits in a stretch this harness probed free first: a listener on the runner never moves an expected block.
set -u
here=$(cd "$(dirname "$0")" && pwd)
C="$here/../track-ports.sh"
[ -x "$C" ] || { printf 'FAIL: track-ports.sh not executable\n'; exit 1; }
pass=0; fail=0
T=$(mktemp -d); trap 'kill "${LPID:-}" 2>/dev/null; rm -rf "$T"' EXIT
ok()  { printf 'PASS: %s\n' "$1"; pass=$((pass+1)); }
bad() { printf 'FAIL: %s\n' "$1"; fail=$((fail+1)); }
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

R="$T/repo"; mkdir -p "$R"
git -C "$R" init -q && git -C "$R" config user.email t@t.t && git -C "$R" config user.name t \
  && echo a > "$R/a.txt" && git -C "$R" add a.txt && git -C "$R" commit -qm seed || { printf 'FAIL: cannot build a repository\n'; exit 1; }
# BASE is the first of 200 ports this harness finds no listener on, by the script's own connect probe, so a listener on the
#   runner cannot move an expected block; below 32768, so no port-0 listener (Linux hands those out from 32768-60999, macOS
#   from 49152) can land there between the probe and the claims.
listening() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
none_listen() { # <first> <last>: status 0 when nothing listens on any port from first to last
  local p=$1
  while [ "$p" -le "$2" ]; do listening "$p" && return 1; p=$((p + 1)); done
  return 0
}
free_stretch() { # <from> <length>: the first base >= from, in steps of <length>, whose <length> ports nothing listens on
  local b=$1
  while [ $((b + $2)) -le 32768 ]; do
    none_listen "$b" $((b + $2 - 1)) && { printf '%s\n' "$b"; return 0; }
    b=$((b + $2))
  done
  return 1
}
listen() { # <port>: a python3 listener in the background (LPID), its readiness in $T/up; status 1 when none could start
  rm -f "$T/up"
  python3 -c 'import socket,time,sys
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1", int(sys.argv[1]))); s.listen(1); print("up", flush=True); time.sleep(60)' "$1" > "$T/up" 2>/dev/null &
  LPID=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do [ -s "$T/up" ] && return 0; sleep 0.1; done
  return 1
}
SCAN=21100
# The finder itself: with a listener planted in the first stretch, it must hand out a later one.
if command -v python3 >/dev/null 2>&1 && listen $((SCAN + 3)); then
  found=$(free_stretch "$SCAN" 200)
  [ -n "$found" ] && [ "$found" -gt "$SCAN" ] && ok "the harness's free-stretch finder skips a stretch holding a listener" \
    || bad "the free-stretch finder handed out $SCAN, where $((SCAN + 3)) listens (got: ${found:-none})"
  kill "$LPID" 2>/dev/null; wait "$LPID" 2>/dev/null
else
  printf 'SKIP: the free-stretch finder self-check (no python3, or %s could not be bound)\n' "$((SCAN + 3))"
fi
BASE=$(free_stretch "$SCAN" 200) || { printf 'FAIL: no 200 free ports between %s and 32768\n' "$SCAN"; exit 1; }
B1=$((BASE + 10)); B2=$((BASE + 20)); B3=$((BASE + 30))
run() { (cd "$1" && shift && bash "$C" "$@" 2>&1); }
expect() { # name rc grep cwd args...
  local name=$1 want=$2 has=$3 cwd=$4; shift 4
  out=$(run "$cwd" "$@"); rc=$?
  if [ "$rc" = "$want" ] && { [ -z "$has" ] || printf '%s' "$out" | grep -q -- "$has"; }; then ok "$name"; else bad "$name (rc=$rc out=$out)"; fi
}

expect "the first claim gets the base block" 0 "Ports $BASE-$((BASE + 9)) are this track's (alpha)" "$R" claim --id alpha --base $BASE
expect "a second track gets the next block" 0 "Ports $B1-$((B1 + 9)) are this track's (beta)" "$R" claim --id beta --base $BASE
expect "claiming again returns the same block" 0 "Ports $BASE-$((BASE + 9))" "$R" claim --id alpha --base $BASE
expect "list names both claims" 0 "beta $B1-$((B1 + 9))" "$R" list
[ -f "$R/.cc-artifacts/task-runner/.gitignore" ] && ok "the registry is gitignored" || bad "no .gitignore beside the registry"

git -C "$R" worktree add -q "$T/wt" -b track-x 2>/dev/null
expect "a worktree sees the main repository's claims" 0 "Ports $B2-$((B2 + 9)) are this track's (gamma)" "$T/wt" claim --id gamma --base $BASE
[ ! -e "$T/wt/.cc-artifacts/task-runner/ports" ] && ok "nothing is written inside the worktree" || bad "the worktree got its own registry"

expect "release frees the block" 0 "" "$R" release --id alpha
expect "the freed block is handed out again" 0 "Ports $BASE-$((BASE + 9)) are this track's (delta)" "$R" claim --id delta --base $BASE
expect "releasing an unknown id is not an error" 0 "" "$R" release --id nobody

expect "a count sizes the block" 0 "Ports $B3-$((B3 + 2)) are this track's (small)" "$R" claim --id small --count 3 --base $BASE

if command -v python3 >/dev/null 2>&1; then
  if listen $((BASE + 105)); then
    expect "a block holding a listening port is skipped" 0 "Ports $((BASE + 110))-$((BASE + 119)) are this track's (busy)" "$R" claim --id busy --base $((BASE + 100))
  else
    printf 'SKIP: could not open a listener on %s\n' "$((BASE + 105))"
  fi
  kill "$LPID" 2>/dev/null; wait "$LPID" 2>/dev/null
else
  printf 'SKIP: listening-port case (python3 is required)\n'
fi

mkdir -p "$R/.cc-artifacts/task-runner/ports/.lock"; touch -d '5 minutes ago' "$R/.cc-artifacts/task-runner/ports/.lock"
expect "a lock left by a killed run is taken over" 0 "this track's (late)" "$R" claim --id late --base $BASE

# A stale lock is broken by a rename: a lock another claim took between this claim's look and its rename is linked back,
#   not deleted. This mv stands in for that claim: it swaps in a fresh lock holding A just before the rename, notes a second
#   later whether A's lock is still there, then releases it as A would.
MVD="$T/mv-race"; mkdir -p "$MVD"
cat > "$MVD/mv" <<'EOF'
#!/bin/sh
case "$1" in */ports/.lock)
  if [ ! -e "$RACE_FLAG" ]; then
    : > "$RACE_FLAG"; rm -rf "$1"; printf 'A\n' > "$1"
    ( sleep 1; if [ "$(cat "$1" 2>/dev/null)" = A ]; then echo kept; else echo lost; fi > "$RACE_OUT"; rm -f "$1" ) &
  fi ;;
esac
exec "$REAL_MV" "$@"
EOF
chmod +x "$MVD/mv"
rm -rf "$R/.cc-artifacts/task-runner/ports/.lock"; printf 'old\n' > "$R/.cc-artifacts/task-runner/ports/.lock"
touch -d '5 minutes ago' "$R/.cc-artifacts/task-runner/ports/.lock"
out=$(REAL_MV=$(command -v mv) RACE_FLAG="$T/race.flag" RACE_OUT="$T/race.out" PATH="$MVD:$PATH" run "$R" claim --id raced --base $BASE); rc=$?
sleep 1.5
[ "$rc" = 0 ] && [ "$(cat "$T/race.out" 2>/dev/null)" = kept ] && printf '%s' "$out" | grep -q "this track's (raced)" \
  && ok "a lock another claim took since the stale look is put back, not deleted; this claim waits, then claims" \
  || bad "stale-lock race (rc=$rc race=$(cat "$T/race.out" 2>&1) out=$out)"

# Eight claims started together: each gets its own block. A mkdir lock let two through under uutils mkdir.
CR="$T/conc"; mkdir -p "$CR"
git -C "$CR" init -q && git -C "$CR" config user.email t@t.t && git -C "$CR" config user.name t \
  && echo a > "$CR/a.txt" && git -C "$CR" add a.txt && git -C "$CR" commit -qm seed || { printf 'FAIL: cannot build a repository\n'; exit 1; }
for i in 1 2 3 4 5 6 7 8; do run "$CR" claim --id "c$i" --base 48100 > "$T/conc.$i" & done; wait
starts=$(cat "$T"/conc.* | grep -o 'Ports [0-9]*' | sort -u | wc -l | tr -d ' ')
[ "$starts" = 8 ] && ok "eight claims started together get eight blocks" || bad "eight concurrent claims got $starts distinct blocks: $(cat "$T"/conc.*)"

expect "an id with a slash is a usage error" 3 "usage" "$R" claim --id ../x
expect "claim with no id is a usage error" 3 "usage" "$R" claim
expect "a privileged base is a usage error" 3 "usage" "$R" claim --id low --base 80
expect "a zero count is a usage error" 3 "usage" "$R" claim --id z --count 0
expect "an unknown mode is a usage error" 3 "usage" "$R" grab --id z
expect "outside a repository is a usage error" 3 "not inside a git repository" "$T" claim --id z
# The ceiling block is fixed, so it is probed first; a listener there skips the two cases rather than failing them.
if none_listen 65526 65535; then
  expect "the last block under the port ceiling is claimable" 0 "Ports 65526-65535" "$R" claim --id top --base 65526
  expect "no block left under the ceiling exits 1" 1 "no free block" "$R" claim --id over --base 65526
else
  printf 'SKIP: something listens in 65526-65535, so the ceiling cases cannot name their block\n'
fi

# Claims made before 2026-11-14 sit in .claude/task-runner/ports/: copied once, they still hold their blocks, and the old
# registry is left as it was.
O="$T/old"; mkdir -p "$O/.claude/task-runner/ports"
git -C "$O" init -q && git -C "$O" config user.email t@t.t && git -C "$O" config user.name t \
  && echo a > "$O/a.txt" && git -C "$O" add a.txt && git -C "$O" commit -qm seed || { printf 'FAIL: cannot build a repository\n'; exit 1; }
printf '%s 10\n' "$BASE" > "$O/.claude/task-runner/ports/alpha.claim"; before=$(cd "$O/.claude" && find . -type f -exec cksum {} + | sort)
expect "a claim held under .claude/task-runner/ports/ keeps its block" 0 "Ports $B1-$((B1 + 9)) are this track's (beta)" "$O" claim --id beta --base $BASE
[ -f "$O/.cc-artifacts/task-runner/ports/beta.claim" ] && [ "$(cd "$O/.claude" && find . -type f -exec cksum {} + | sort)" = "$before" ] \
  && ok "the new claim lands in .cc-artifacts/task-runner/ports/, the old registry untouched" || bad "legacy registry"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
