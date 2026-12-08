#!/usr/bin/env bash
# bash32-harnesses.sh — runs every plugins/*/scripts/__tests__/*.test.sh under bash 3.2 (macOS /bin/bash) in a container built from scripts/bash32-harnesses.Dockerfile and fails on a red one; its summary names each harness that ran no case. --shard I/N runs every Nth, harness paths given run only those, --list prints the set and runs nothing.
# Misses: macOS's own userland (BSD tools, APFS); hook cases that live only in scripts/smoke/; the cases a harness skips itself (no browser, Playwright, pytest, ffmpeg or docker), listed when a line starts SKIP or says NOT exercised or '... skipped', not failed; a harness green only after another ran in the same container. Exit 2 when it cannot run: no docker, an image not built in 3 tries, a stale skip-list entry, a run reporting a harness count other than the one sent.
# Why, limits, history: rationale/derivations/scripts.md § scripts/bash32-harnesses.sh

set -uo pipefail
DOCKERFILE=scripts/bash32-harnesses.Dockerfile
PER_HARNESS=600 # seconds; the slowest took 140 s in the container on 2026-12-08

# Whole harnesses not run, one "<path> <reason>" per line, each for a reason that is not a bash difference; a harness red under bash 3.2 is a fault to fix, never an entry.
SKIPS=''
# A self-skip line starts SKIP or skip, or says NOT exercised, not exercised, or unittest's "... skipped".
SKIP_ERE='^[[:space:]]*(SKIP|skip)([: ]|$)|NOT exercised|not exercised|[.][.][.] skipped'

# ran_no_case <output file>: 0 when the output skipped something and reports no case passing (a PASS or ok line not saying "nothing ran", or a pass count above 0).
ran_no_case() {
  awk -v skip="$SKIP_ERE" '
    $0 ~ skip { s = 1 }
    /^[[:space:]]*(PASS|ok)([: ]|$)/ && !/nothing ran/ { p = 1 }
    /(^|[^0-9])[1-9][0-9]* (tests? )?passed|(^|[^[:alpha:]])pass [1-9]|Ran [1-9][0-9]* tests?/ { p = 1 }
    END { exit !(s && !p) }' "$1"
}

# run_list <harness>...: runs each with bash, at most PER_HARNESS s, prints its output and then a summary; exit 1 when one is red.
run_list() {
  local t s rc n=0 nred=0 nnone=0 red='' none='' out skips
  out=$(mktemp) && skips=$(mktemp) || exit 2
  for t in "$@"; do
    n=$((n + 1)); s=$(date +%s)
    echo "== $t"
    timeout -k 10 "$PER_HARNESS" bash "$t" > "$out" 2>&1 < /dev/null; rc=$?
    cat "$out"
    echo "-- $t: exit $rc, $(($(date +%s) - s)) s"
    if [ "$rc" -ne 0 ]; then
      nred=$((nred + 1)); red="$red  $t: exit $rc"
      [ "$rc" -ne 124 ] || red="$red, ended after $PER_HARNESS s"
      red="$red
"
    fi
    if [ "$rc" -eq 0 ] && ran_no_case "$out"; then
      nnone=$((nnone + 1)); none="$none  $t
"
    fi
    grep -E "$SKIP_ERE" "$out" | sed -e 's/^[[:space:]]*//' -e "s|^|  $t: |" >> "$skips"
  done
  echo "bash32-harnesses: cases the harnesses skipped themselves (printed, not failed):"
  if [ -s "$skips" ]; then cat "$skips"; else echo "  none"; fi
  echo "bash32-harnesses: harnesses that ran no case, every case skipping itself (counted, not failed):"
  if [ -n "$none" ]; then printf '%s' "$none"; else echo "  none"; fi
  [ -z "$red" ] || printf 'bash32-harnesses: red under bash 3.2:\n%s' "$red"
  rm -f "$out" "$skips"
  echo "bash32-harnesses: bash $BASH_VERSION ran $n harnesses, $nred red, $nnone ran no case"
  [ "$nred" -eq 0 ]
}

# In the image, in the unpacked tree, which no git repo holds yet: every way a harness reaches bash must be 3.2, and the tree a git repo, as a checkout is.
in_container() {
  local how
  git rev-parse --git-dir > /dev/null 2>&1 && { echo "bash32-harnesses: --in-container runs only in the image's unpacked tree; $PWD is already in a git repo, so nothing was committed"; exit 2; }
  for how in bash /bin/bash '/usr/bin/env bash'; do
    [ "$($how -c 'echo "${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}"' 2> /dev/null)" = 3.2 ] \
      || { echo "bash32-harnesses: '$how' is not bash 3.2 in the image"; exit 2; }
  done
  { git init -q && git add -A && git commit -qm snapshot; } > /dev/null || { echo "bash32-harnesses: the tree did not commit in the image"; exit 2; }
  run_list "$@"
}

# try3 <what> <command>...: 3 tries, 5 s then 15 s apart, each failure's last 20 lines printed; an answer no retry changes (not found, manifest unknown, unauthorized) ends it at once.
try3() {
  local what=$1 try=1 err
  shift
  while :; do
    err=$("$@" 2>&1) && return 0
    printf 'bash32-harnesses: %s failed (try %s of 3):\n%s\n' "$what" "$try" "$(printf '%s\n' "$err" | tail -n 20)"
    case $err in
      (*'not found'* | *'manifest unknown'* | *unauthorized*) echo "bash32-harnesses: $what: not retried, a retry cannot fix that"; exit 2 ;;
    esac
    [ "$try" -lt 3 ] || { echo "bash32-harnesses: $what did not succeed in 3 tries"; exit 2; }
    sleep $((try * 10 - 5)); try=$((try + 1))
  done
}

# pick <shard> <count> <skips> <harness>...: prints the harnesses of shard I of N by file index, less the skip list's; exit 2 on a skip entry that names no harness.
pick() {
  local shard=$1 count=$2 skips=$3 i=0 t path why
  shift 3
  while read -r path why; do
    [ -n "$path" ] || continue
    case " $* " in (*" $path "*) ;; (*) echo "bash32-harnesses: the skip list names $path, which is no harness" >&2; exit 2 ;; esac
    [ -n "$why" ] || { echo "bash32-harnesses: the skip list gives $path no reason" >&2; exit 2; }
  done <<< "$skips"
  for t in "$@"; do
    i=$((i + 1))
    [ $(((i - 1) % count)) -eq "$shard" ] || continue
    case "
$skips" in (*"
$t "*) continue ;; esac
    printf '%s\n' "$t"
  done
}

image() {
  local base
  docker info > /dev/null 2>&1 || { echo "bash32-harnesses: no docker daemon answers (docker info failed), so no bash 3.2 to run"; exit 2; }
  tag=cc-bash32-harnesses:$(git hash-object "$DOCKERFILE" | cut -c1-12)
  docker image inspect "$tag" > /dev/null 2>&1 && return 0
  base=$(sed -n 's/^FROM \([^ ]*\).*/\1/p' "$DOCKERFILE" | head -n 1)
  docker image inspect "$base" > /dev/null 2>&1 || try3 "docker pull $base" docker pull -q "$base"
  try3 "docker build" build
}
# Plain progress: quiet mode (-q) leaves a failed RUN step's log out, so apk's reason would never reach the job log.
build() { docker build --progress=plain -t "$tag" - < "$DOCKERFILE"; }
# The working tree's files, tracked and untracked but not ignored, less those deleted on disk.
tree() {
  local f
  git ls-files -z -co --exclude-standard | while IFS= read -r -d '' f; do
    { [ -e "$f" ] || [ -L "$f" ]; } && printf '%s\0' "$f"
  done
}

fixture_harness() { printf '#!/bin/bash\n%s\n' "$2" > "$1"; }
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: want [$2], got [$3]"; fails=$((fails + 1)); fi; }
self_test() {
  local out rc got
  fails=0
  t=$(mktemp -d) || exit 2
  trap 'rm -rf "$t"' EXIT
  mkdir -p "$t/h" && fixture_harness "$t/h/green.test.sh" 'echo ok; echo "SKIP: no browser here"' \
    && fixture_harness "$t/h/red.test.sh" 'echo "FAIL one"; exit 3' && fixture_harness "$t/h/slow.test.sh" 'sleep 30' || exit 2
  out=$(run_list "$t/h/green.test.sh" "$t/h/red.test.sh" 2>&1); rc=$?
  got=$rc; case "$out" in (*"$t/h/green.test.sh: SKIP: no browser here"*"red under bash 3.2:"*"$t/h/red.test.sh: exit 3"*" ran 2 harnesses, 1 red, 0 ran no case") ;; (*) got="$rc, not [the SKIP line, red.test.sh exit 3, ran 2, 1 red, 0 ran no case]" ;; esac
  check 'run: a red harness fails the run, named with its exit; a SKIP line is printed' 1 "$got"
  out=$(PER_HARNESS=1 run_list "$t/h/slow.test.sh" 2>&1); rc=$?
  got=$rc; case "$out" in (*"slow.test.sh: exit 124, ended after 1 s"*) ;; (*) got="$rc, no ended-after line" ;; esac
  check 'run: a harness past its time is ended and red' 1 "$got"
  fixture_harness "$t/h/none1.test.sh" 'echo "SKIP: no browser here"' && fixture_harness "$t/h/none2.test.sh" 'echo "SKIP: x"; echo "PASS a.test.sh (no browser: nothing ran)"' \
    && fixture_harness "$t/h/none3.test.sh" 'echo "SKIP: x"; echo "0 passed, 0 failed"' && fixture_harness "$t/h/some.test.sh" 'echo "SKIP: x"; echo "3 passed, 0 failed"' \
    && fixture_harness "$t/h/wide.test.sh" 'echo "PASS a"; echo "x: the SHOOT path was NOT exercised"; echo "test_x ... skipped %no ffmpeg%" | tr % "\047"' || exit 2
  out=$(cd "$t/h" && run_list none1.test.sh none2.test.sh none3.test.sh some.test.sh wide.test.sh 2>&1); rc=$?
  got="$rc: $(printf '%s\n' "$out" | sed -n '/harnesses that ran no case/,/^bash32-harnesses: bash /p' | sed -n 's/^  //p' | tr '\n' ' ')| $(printf '%s\n' "$out" | tail -n 1 | sed 's/.* red, //')"
  check 'run: a harness whose every case skipped itself is named as running no case' '0: none1.test.sh none2.test.sh none3.test.sh | 3 ran no case' "$got"
  got=no; case "$out" in (*"wide.test.sh: x: the SHOOT path was NOT exercised"*"wide.test.sh: test_x ... skipped 'no ffmpeg'"*) got=yes ;; esac
  check 'run: a NOT exercised line and a unittest skipped line reach the skip summary' yes "$got"

  set -- a b c d e
  got="$(pick 0 2 '' "$@" | tr '\n' ' ')| $(pick 1 2 '' "$@" | tr '\n' ' ')"
  check 'pick: two shards split the set by index, every harness once' 'a c e | b d ' "$got"
  got=$(pick 0 1 'c no browser at all' "$@" | tr '\n' ' ')
  check 'pick: a skip-list entry leaves its harness out' 'a b d e ' "$got"
  got=$( (pick 0 1 'z gone' "$@") 2>&1; echo "rc=$?")
  check 'pick: a skip-list entry naming no harness exits 2' "bash32-harnesses: the skip list names z, which is no harness
rc=2" "$got"

  mkdir "$t/pull" && printf '#!/bin/sh\necho "docker $*" >> "%s/calls"\ncase $1 in info) exit 0 ;; esac\necho "%s"\nexit 1\n' "$t" "\${MSG:-connection reset}" > "$t/pull/docker" \
    && printf '#!/bin/sh\necho "sleep $*" >> "%s/calls"\n' "$t" > "$t/pull/sleep" && chmod +x "$t/pull/docker" "$t/pull/sleep" || exit 2
  out=$(PATH="$t/pull:$PATH"; try3 'docker pull x' docker pull x 2>&1); rc=$?
  got="$rc: $(grep -c '^docker pull ' "$t/calls") pulls, $(grep '^sleep ' "$t/calls" | tr '\n' ' ')"
  check 'try3: a pull failing 3 times exits 2, 5 s then 15 s apart' '2: 3 pulls, sleep 5 sleep 15 ' "$got"
  : > "$t/calls"; out=$(PATH="$t/pull:$PATH"; MSG='manifest unknown' try3 'docker pull x' docker pull x 2>&1); rc=$?
  got="$rc: $(grep -c '^docker pull ' "$t/calls") pulls, $(grep -c '^sleep ' "$t/calls") sleeps"
  check 'try3: a missing image is not retried' '2: 1 pulls, 0 sleeps' "$got"
  # apk says "(no such package)" for a package Alpine lacks and for a mirror it cannot reach, so a failed build is retried.
  mkdir "$t/bld" && printf '#!/bin/sh\necho "docker $*" >> "%s/bcalls"\nprintf "#5 1.3 ERROR: unable to select packages:\\n#5 1.3   cc-x (no such package):\\n" >&2\nfor i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo "#5 log line $i" >&2; done\necho "ERROR: failed to build: did not complete successfully: exit code: 1" >&2\nexit 1\n' "$t" > "$t/bld/docker" \
    && chmod +x "$t/bld/docker" || exit 2
  : > "$t/calls"; out=$(PATH="$t/bld:$t/pull:$PATH"; tag=x DOCKERFILE=/dev/null try3 'docker build' build 2>&1); rc=$?
  got="$rc: $(grep -c '^docker build --progress=plain ' "$t/bcalls") plain builds, $(grep -c '^sleep ' "$t/calls") sleeps"
  case "$out" in (*'try 3 of 3'*'(no such package)'*) ;; (*) got="$got, apk's reason not in the last try's lines" ;; esac
  check 'try3: a build failing on a package is retried, with apk'"'"'s reason in the log' '2: 3 plain builds, 2 sleeps' "$got"

  # The host path on a two-harness repo, docker a stub that prints the banner each case asks for.
  mkdir -p "$t/repo/plugins/p/scripts/__tests__" "$t/repo/scripts" "$t/run" \
    && : > "$t/repo/scripts/bash32-harnesses.Dockerfile" && : > "$t/repo/plugins/p/scripts/__tests__/a.test.sh" && : > "$t/repo/plugins/p/scripts/__tests__/b.test.sh" \
    && (cd "$t/repo" && git init -q && git add -A) \
    && printf '#!/bin/sh\ncase $1 in run) cat > /dev/null; printf "%%s\\n" "$BANNER"; exit "${RC:-0}" ;; esac\nexit 0\n' > "$t/run/docker" && chmod +x "$t/run/docker" || exit 2
  host() { (cd "$t/repo" && PATH="$t/run:$PATH" BANNER="$1" RC="$2" "$BASH" "$self" 2>&1); }
  out=$(host 'bash32-harnesses: bash 3.2.57(1)-release ran 2 harnesses, 0 red, 0 ran no case' 0); rc=$?
  check 'host: a run that reports every harness sent and none red exits 0' 0 "$rc"
  out=$(host 'bash32-harnesses: bash 3.2.57(1)-release ran 2 harnesses, 1 red, 0 ran no case' 1); rc=$?
  check 'host: a run with a red harness exits 1' 1 "$rc"
  out=$(host 'bash32-harnesses: bash 3.2.57(1)-release ran 1 harnesses, 0 red, 0 ran no case' 0); rc=$?
  got=$rc; case "$out" in (*"ran 1 harnesses of 2 sent"*) ;; (*) got="$rc, no count line" ;; esac
  check 'host: a run that reports fewer harnesses than were sent exits 2' 2 "$got"
  out=$(host 'bash32-harnesses: bash 5.2.37(1)-release ran 2 harnesses, 0 red, 0 ran no case' 0); rc=$?
  got=$rc; case "$out" in (*"did not finish"*) ;; (*) got="$rc, no did-not-finish line" ;; esac
  check 'host: a run whose banner is not bash 3.2 exits 2' 2 "$got"
  out=$(cd "$t/repo" && "$BASH" "$self" --in-container plugins/p/scripts/__tests__/a.test.sh 2>&1); rc=$?
  got=$rc; case "$out" in (*"already in a git repo"*) ;; (*) got="$rc, no git-repo line" ;; esac
  ! git -C "$t/repo" rev-parse -q --verify HEAD > /dev/null || got="$got, a commit was made"
  check 'in-container: a directory already in a git repo is refused, nothing committed' 2 "$got"
  got=$(cd "$t/repo/plugins" && "$BASH" "$self" --list p/scripts/__tests__/a.test.sh "$t/repo/plugins/p/scripts/__tests__/b.test.sh" 2>&1 | tr '\n' ' ')
  check 'args: a harness given from a subdirectory or as an absolute path is sent as its path from the top level' 'plugins/p/scripts/__tests__/a.test.sh plugins/p/scripts/__tests__/b.test.sh ' "$got"
  out=$(cd "$t/repo" && "$BASH" "$self" --list "$t/h/none1.test.sh" 2>&1); rc=$?
  got=$rc; case "$out" in (*"outside this repo"*) ;; (*) got="$rc, no outside line" ;; esac
  check 'args: a harness outside the repo exits 2' 2 "$got"

  echo "bash32-harnesses --self-test: $fails failed"
  [ "$fails" -eq 0 ]
}

case $0 in (/*) self=$0 ;; (*) self=$PWD/$0 ;; esac
shard=0 count=1 list='' only=()
while [ $# -gt 0 ]; do
  case $1 in
    (--in-container) shift; in_container "$@"; exit ;;
    (--self-test) cd "$(git rev-parse --show-toplevel)" || exit 2; self_test; exit ;;
    (--list) list=1 ;;
    (--shard) shift; v=${1:-}; shard=${v%/*} count=${v#*/} ;;
    (-* | '') echo "usage: bash32-harnesses.sh [--shard I/N] [--list] [harness...] | --self-test" >&2; exit 2 ;;
    (*) only+=("$1") ;;
  esac
  shift
done
case "$shard/$count" in (*[!0-9/]* | /* | */ | */0 | */*/*) echo "bash32-harnesses: --shard wants I/N, 0 <= I < N" >&2; exit 2 ;; esac
[ "$shard" -lt "$count" ] || { echo "bash32-harnesses: --shard wants I/N, 0 <= I < N" >&2; exit 2; }
top=$(git rev-parse --show-toplevel) && top=$(cd "$top" && pwd -P) || exit 2

all=()
if [ "${#only[@]}" -gt 0 ]; then
  # Read from where it was given, sent as its path from the top level, the only path the image has.
  for t in "${only[@]}"; do
    case $t in (/*) ;; (*) t=$PWD/$t ;; esac
    d=$(cd "${t%/*}" 2> /dev/null && pwd -P) && [ -f "$d/${t##*/}" ] || { echo "bash32-harnesses: no harness $t"; exit 2; }
    case $d/${t##*/} in ("$top"/*) all+=("${d#"$top"/}/${t##*/}") ;; (*) echo "bash32-harnesses: $t is outside this repo ($top)"; exit 2 ;; esac
  done
fi
cd "$top" || exit 2
if [ "${#only[@]}" -eq 0 ]; then
  for t in plugins/*/scripts/__tests__/*.test.sh; do [ -f "$t" ] && all+=("$t"); done
fi
[ "${#all[@]}" -gt 0 ] || { echo "bash32-harnesses: no plugins/*/scripts/__tests__/*.test.sh found"; exit 2; }
picked=$(pick "$shard" "$count" "$SKIPS" "${all[@]}") || exit 2
run=()
while IFS= read -r t; do [ -n "$t" ] && run+=("$t"); done <<< "$picked"
if [ -n "$list" ]; then [ "${#run[@]}" -eq 0 ] || printf '%s\n' "${run[@]}"; exit 0; fi
[ "${#run[@]}" -gt 0 ] || { echo "bash32-harnesses: shard $shard/$count holds no harness"; exit 2; }

echo "bash32-harnesses: shard $shard/$count, ${#run[@]} of ${#all[@]} harnesses, under bash 3.2"
if [ -z "$SKIPS" ]; then echo "bash32-harnesses: skip list: empty"; else
  printf '%s\n' "$SKIPS" | while read -r path why; do [ -n "$path" ] && echo "bash32-harnesses: skipped, not a bash difference: $path — $why"; done
fi
image
log=$(mktemp) || exit 2
trap 'rm -f "$log"' EXIT
tree | tar --null -T - -cf - \
  | docker run --rm -i --init --pull=never "$tag" \
    bash -c 'mkdir w && cd w && tar xf - && exec bash scripts/bash32-harnesses.sh --in-container "$@"' sh "${run[@]}" 2>&1 \
  | tee "$log"
rc=${PIPESTATUS[2]}
n=$(sed -n 's/^bash32-harnesses: bash 3\.2\.[^ ]* ran \([0-9][0-9]*\) harnesses, [0-9][0-9]* red, [0-9][0-9]* ran no case$/\1/p' "$log" | tail -n 1)
[ -n "$n" ] || { echo "bash32-harnesses: the bash 3.2 run did not finish (exit $rc)"; exit 2; }
[ "$n" -eq "${#run[@]}" ] || { echo "bash32-harnesses: bash 3.2 ran $n harnesses of ${#run[@]} sent (exit $rc)"; exit 2; }
case $rc in (0 | 1) exit "$rc" ;; (*) exit 2 ;; esac
