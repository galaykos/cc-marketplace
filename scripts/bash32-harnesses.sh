#!/usr/bin/env bash
# bash32-harnesses.sh — runs every plugins/*/scripts/__tests__/*.test.sh under bash 3.2 (macOS /bin/bash) in a container built from scripts/bash32-harnesses.Dockerfile and fails on a red one; its summary names each harness that ran no case. --shard I/N runs the Ith of N shares balanced by scripts/bash32-harnesses.weights, harness paths given run only those, --list prints the set and runs nothing; with --weights FILE it is another job's list: balanced by FILE, the skip list not applied.
# Misses: macOS's own userland (BSD tools, APFS); hook cases that live only in scripts/smoke/; the cases a harness skips itself (no browser, Playwright, pytest, ffmpeg or docker), listed when a line starts SKIP or says NOT exercised or '... skipped', not failed; a harness green only after another ran in the same container; a case that needs the internet, which the container does not reach. Exit 2 when it cannot run: no docker, an image not built in 3 tries, a stale skip-list entry, an offline container that does not start, a run reporting a harness count other than the one sent.
# Why, limits, history: rationale/derivations/scripts.md § scripts/bash32-harnesses.sh

set -uo pipefail
DOCKERFILE=scripts/bash32-harnesses.Dockerfile
PER_HARNESS=600 # seconds; the slowest took 154 s in CI on 2026-12-09
KILL_AFTER=10   # seconds between a harness's TERM at that limit and its KILL
PIDS=512        # the container's limit on tasks (processes and threads); a full run held 89 at once at most on 2026-12-10
WEIGHTS=scripts/bash32-harnesses.weights # seconds per harness, for the shards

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

# run_list <harness>...: runs each with bash, at most PER_HARNESS s, prints its output as it comes and then a summary; exit 1 when one is red.
# One file per harness, followed by tail until the marker sleep ends: a process a harness left behind would hold a pipe open.
run_list() {
  local t s rc n=0 nred=0 nnone=0 red='' none='' d out skips mark tp
  d=$(mktemp -d) && skips=$(mktemp "$d/XXXXXX") || exit 2
  for t in "$@"; do
    n=$((n + 1)); out=$(mktemp "$d/XXXXXX") || exit 2
    echo "== $t"
    sleep $((PER_HARNESS + KILL_AFTER + 60)) > /dev/null 2>&1 & mark=$!
    tail -n +1 -s 0.1 -f --pid="$mark" "$out" & tp=$!
    s=$(date +%s)
    timeout -k "$KILL_AFTER" "$PER_HARNESS" bash "$t" > "$out" 2>&1 < /dev/null; rc=$?
    s=$(($(date +%s) - s))
    { kill "$mark"; wait "$mark"; } 2> /dev/null
    wait "$tp"
    echo "-- $t: exit $rc, $s s"
    if [ "$rc" -ne 0 ]; then
      nred=$((nred + 1)); red="$red  $t: exit $rc"
      case $rc in (124 | 137) [ "$s" -lt "$PER_HARNESS" ] || red="$red, ended after $PER_HARNESS s" ;; esac
      [ "$rc" -ne 137 ] || { [ "$s" -lt "$PER_HARNESS" ] && red="$red, killed before its $PER_HARNESS s (out of memory?)" || red="$red: deaf to TERM, so KILL followed $KILL_AFTER s later"; }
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
  rm -rf "$d"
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
  how=$?
  [ ! -r /sys/fs/cgroup/pids.peak ] || echo "bash32-harnesses: most tasks at once: $(cat /sys/fs/cgroup/pids.peak) of $(cat /sys/fs/cgroup/pids.max); refused at the limit: $(sed -n 's/^max //p' /sys/fs/cgroup/pids.events)"
  return "$how"
}

# try3 <what> <command>...: 3 tries, 5 s then 15 s apart, each failure's last 20 lines printed, and every WARNING or error line above them; an answer no retry changes (not found, manifest unknown, unauthorized) ends it at once.
try3() {
  local what=$1 try=1 err
  shift
  while :; do
    err=$("$@" 2>&1) && return 0
    printf 'bash32-harnesses: %s failed (try %s of 3):\n%s\n' "$what" "$try" "$(printf '%s\n' "$err" | awk '{ l[NR] = $0 } END { for (i = 1; i <= NR; i++) if (i > NR - 20 || l[i] ~ /WARNING|ERROR|[Ee]rror/) print l[i] }')"
    case $err in
      (*'not found'* | *'manifest unknown'* | *unauthorized*) echo "bash32-harnesses: $what: not retried, a retry cannot fix that"; exit 2 ;;
    esac
    [ "$try" -lt 3 ] || { echo "bash32-harnesses: $what did not succeed in 3 tries"; exit 2; }
    sleep $((try * 10 - 5)); try=$((try + 1))
  done
}

# every_harness: the whole set.
every_harness() {
  local t
  for t in plugins/*/scripts/__tests__/*.test.sh; do [ -f "$t" ] && printf '%s\n' "$t"; done
}

# skip_list <skips>: the skip list's one reader: "<path from the top level><tab><reason>" per entry, given relative or absolute; exit 2 on an entry with no reason or naming no harness.
skip_list() {
  local path why set
  set=$(every_harness)
  while read -r path why; do
    [ -n "$path" ] || continue
    path=${path#"${top:-}/"}; path=${path#./}
    grep -qxF -e "$path" <<< "$set" || { echo "bash32-harnesses: the skip list names $path, which is no harness" >&2; exit 2; }
    [ -n "$why" ] || { echo "bash32-harnesses: the skip list gives $path no reason" >&2; exit 2; }
    printf '%s\t%s\n' "$path" "$why"
  done <<< "$1"
}

# pick <shard> <count> <skips> <weights> <harness>...: prints the harnesses of shard I of N, less the skip list's: heaviest first, each to the shard holding the fewest seconds. <weights> holds "<seconds> <path>" lines; a harness with none weighs 1.
pick() {
  local shard=$1 count=$2 skips weights=$4
  skips=$(skip_list "$3") || exit 2
  shift 4
  printf '%s\n' "$@" | SKIPPED=$skips WEIGHED=$weights awk '
    BEGIN {
      n = split(ENVIRON["SKIPPED"], l, "\n"); for (i = 1; i <= n; i++) { split(l[i], f, "\t"); skip[f[1]] = 1 }
      n = split(ENVIRON["WEIGHED"], l, "\n"); for (i = 1; i <= n; i++) if (split(l[i], f, " ") >= 2 && f[1] + 0 > 0) w[f[2]] = f[1] + 0
    }
    !($0 in skip) { print (($0 in w) ? w[$0] : 1) "\t" $0 }' \
    | LC_ALL=C sort -t "$(printf '\t')" -k1,1nr -k2 \
    | awk -F '\t' -v shard="$shard" -v count="$count" '
      { b = 0; for (i = 1; i < count; i++) if (load[i] + 0 < load[b] + 0) b = i; load[b] += $1; if (b == shard + 0) print $2 }' \
    | LC_ALL=C sort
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
# --load: a buildx builder of the docker-container kind leaves the image in its own cache without it.
build() { docker build --progress=plain --load -t "$tag" - < "$DOCKERFILE"; }
# offline: sets ns to a container with no network but an address and a default route on its own lo; the harness container joins it, for the LAN cases (design-kit check, preview, serve; taskmaster preview, serve).
offline() {
  ns=$(docker run -d --rm --pull=never --network none --hostname bash32 --add-host bash32:10.32.0.2 --dns 127.0.0.1 --dns-option timeout:1 --dns-option attempts:1 --cap-drop=ALL --cap-add=NET_ADMIN -u 0 "$tag" sleep 3600 < /dev/null) \
    && docker exec "$ns" sh -c 'ip addr add 10.32.0.2/32 dev lo && ip route add default dev lo src 10.32.0.2' < /dev/null \
    || { echo "bash32-harnesses: the offline network did not start"; exit 2; }
}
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
  fixture_harness "$t/h/deaf.test.sh" 'trap "" TERM; sleep 30' && fixture_harness "$t/h/oom.test.sh" 'kill -9 $$' || exit 2
  out=$(PER_HARNESS=1 KILL_AFTER=1 run_list "$t/h/deaf.test.sh" 2>&1); rc=$?
  got=$rc; case "$out" in (*"deaf.test.sh: exit 137, ended after 1 s: deaf to TERM, so KILL followed 1 s later"*) ;; (*) got="$rc, no deaf-to-TERM line" ;; esac
  check 'run: a harness that ignores TERM is killed, named with the limit it passed' 1 "$got"
  out=$(run_list "$t/h/oom.test.sh" 2>&1); rc=$?
  got=$rc; case "$out" in (*"ended after"*) got="$rc, an ended-after line" ;; (*"oom.test.sh: exit 137, killed before its 600 s"*) ;; (*) got="$rc, no killed-before line" ;; esac
  check 'run: a harness killed before its limit is not said to have passed it' 1 "$got"
  # late.test.sh leaves a process that writes to its output once next.test.sh runs, which waits for that and fails if it never comes.
  fixture_harness "$t/h/late.test.sh" 'echo "PASS a"; (until [ -e ../next ]; do sleep 0.1; done; echo "SKIP: a late line"; : > ../late) &' \
    && fixture_harness "$t/h/next.test.sh" 'echo "PASS b"; : > ../next; i=0; until [ -e ../late ]; do [ $i -lt 100 ] || exit 1; sleep 0.1; i=$((i + 1)); done' || exit 2
  out=$(cd "$t/h" && run_list late.test.sh next.test.sh 2>&1); rc=$?
  got=$rc; case "$out" in (*"a late line"*) got="$rc, the late line in the output" ;; esac
  check 'run: what a harness left running writes later reaches no other harness' 0 "$got"
  # live.test.sh passes only once its first line has been seen in the run's output.
  fixture_harness "$t/h/live.test.sh" 'echo "first line"; i=0; while [ $i -lt 100 ]; do [ ! -e "'"$t"'/seen" ] || { echo "PASS seen"; exit 0; }; sleep 0.1; i=$((i + 1)); done; exit 1' || exit 2
  (i=0; while [ $i -lt 100 ]; do ! grep -qs "^first line" "$t/live.out" || { : > "$t/seen"; break; }; sleep 0.1; i=$((i + 1)); done) &
  run_list "$t/h/live.test.sh" > "$t/live.out" 2>&1; rc=$?
  check "run: a harness's output is printed while it runs" 0 "$rc"
  fixture_harness "$t/h/two.test.sh" 'echo out; echo err >&2' || exit 2
  got=$(run_list "$t/h/two.test.sh" "$t/h/green.test.sh" 2>&1 | sed -n '/^== /,/^-- /p' | grep -v '^[=-][=-] ' | tr '\n' '|')
  check "run: each harness's output is printed whole, once, in order" 'out|err|ok|SKIP: no browser here|' "$got"
  mkdir "$t/slow" && printf '#!/bin/sh\nsleep 1\nexec "%s" "$@"\n' "$(command -v tail)" > "$t/slow/tail" && chmod +x "$t/slow/tail" || exit 2
  got=$(PATH="$t/slow:$PATH"; run_list "$t/h/two.test.sh" 2>&1 | sed -n '/^== /,/^-- /p' | sed 's/^== .*/==/; s/^-- .*/--/' | tr '\n' '|')
  check "run: a harness's output comes whole before its exit line, however far tail is behind" '==|out|err|--|' "$got"
  fixture_harness "$t/h/none1.test.sh" 'echo "SKIP: no browser here"' && fixture_harness "$t/h/none2.test.sh" 'echo "SKIP: x"; echo "PASS a.test.sh (no browser: nothing ran)"' \
    && fixture_harness "$t/h/none3.test.sh" 'echo "SKIP: x"; echo "0 passed, 0 failed"' && fixture_harness "$t/h/some.test.sh" 'echo "SKIP: x"; echo "3 passed, 0 failed"' \
    && fixture_harness "$t/h/wide.test.sh" 'echo "PASS a"; echo "x: the SHOOT path was NOT exercised"; echo "test_x ... skipped %no ffmpeg%" | tr % "\047"' || exit 2
  out=$(cd "$t/h" && run_list none1.test.sh none2.test.sh none3.test.sh some.test.sh wide.test.sh 2>&1); rc=$?
  got="$rc: $(printf '%s\n' "$out" | sed -n '/harnesses that ran no case/,/^bash32-harnesses: bash /p' | sed -n 's/^  //p' | tr '\n' ' ')| $(printf '%s\n' "$out" | tail -n 1 | sed 's/.* red, //')"
  check 'run: a harness whose every case skipped itself is named as running no case' '0: none1.test.sh none2.test.sh none3.test.sh | 3 ran no case' "$got"
  got=no; case "$out" in (*"wide.test.sh: x: the SHOOT path was NOT exercised"*"wide.test.sh: test_x ... skipped 'no ffmpeg'"*) got=yes ;; esac
  check 'run: a NOT exercised line and a unittest skipped line reach the skip summary' yes "$got"

  set -- a b c d e
  every_harness() { printf '%s\n' a b c d e; }
  got="$(pick 0 2 '' '' "$@" | tr '\n' ' ')| $(pick 1 2 '' '' "$@" | tr '\n' ' ')"
  check 'pick: two shards with no weights take turns, every harness once' 'a c e | b d ' "$got"
  got="$(pick 0 2 '' '3 b
9 d' "$@" | tr '\n' ' ')| $(pick 1 2 '' '3 b
9 d' "$@" | tr '\n' ' ')"
  check 'pick: two shards balance by seconds: the 9 s harness alone, the rest, 6 s, together' 'd | a b c e ' "$got"
  got="$(pick 0 2 '' '3 b' e c a d b | tr '\n' ' ')| $(pick 0 2 '' '3 b' "$@" | tr '\n' ' ')"
  check 'pick: the order the harnesses come in does not change a shard' 'b e | b e ' "$got"
  got=$(pick 0 1 'c no browser at all' '' "$@" | tr '\n' ' ')
  check 'pick: a skip-list entry leaves its harness out' 'a b d e ' "$got"
  got=$(top=/r; pick 0 1 '  b spaces before it
/r/c an absolute path
./d a dotted path' '' "$@" | tr '\n' ' ')
  check 'pick: a skip-list entry is read one way, indented, absolute or dotted' 'a e ' "$got"
  got=$(pick 0 1 'c no browser at all' '' a b 2>&1 | tr '\n' ' ')
  check 'pick: a skip-list entry for a harness that was not asked for is no fault' 'a b ' "$got"
  got=$( (pick 0 1 'z gone' '' "$@") 2>&1; echo "rc=$?")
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
  ! grep '^docker build ' "$t/bcalls" | grep -qv -e ' --load ' || got="$got, one without --load"
  case "$out" in (*'try 3 of 3'*'(no such package)'*) ;; (*) got="$got, apk's reason not in the last try's lines" ;; esac
  check 'try3: a build failing on a package is retried, with --load, with apk'"'"'s reason in the log' '2: 3 plain builds, 2 sleeps' "$got"
  got=no; out=$( (PATH="$t/pull:$PATH"; try3 'a build' sh -c 'echo "#5 0.9 WARNING: fetching main: temporary error (try again later)"; i=0; while [ $i -lt 40 ]; do i=$((i + 1)); echo "#5 log line $i"; done; exit 1') 2>&1)
  case "$out" in (*'temporary error'*'log line 21'*) case "$out" in (*'log line 20
'*) got='yes, with lines that say nothing' ;; (*) got=yes ;; esac ;; esac
  check 'try3: a WARNING above the last 20 lines is printed with them' yes "$got"

  # The host path on a two-harness repo, docker a stub that prints the banner each case asks for.
  mkdir -p "$t/repo/plugins/p/scripts/__tests__" "$t/repo/scripts" "$t/run" \
    && : > "$t/repo/scripts/bash32-harnesses.Dockerfile" && : > "$t/repo/plugins/p/scripts/__tests__/a.test.sh" && : > "$t/repo/plugins/p/scripts/__tests__/b.test.sh" \
    && (cd "$t/repo" && git init -q && git add -A) \
    && printf '#!/bin/sh\necho "docker $*" >> "%s/dcalls"\ncase "$1 $2" in "run -d") echo ns1; exit "${NSRC:-0}" ;; esac\ncase $1 in run) cat > /dev/null; printf "%%s\\n" "$BANNER"; exit "${RC:-0}" ;; exec) exit "${EXRC:-0}" ;; esac\nexit 0\n' "$t" > "$t/run/docker" \
    && printf '#!/bin/sh\necho "COPYFILE_DISABLE=${COPYFILE_DISABLE:-unset}" > "%s/tarenv"\nexec "%s" "$@"\n' "$t" "$(command -v tar)" > "$t/run/tar" && chmod +x "$t/run/docker" "$t/run/tar" || exit 2
  host() { (cd "$t/repo" && PATH="$t/run:$PATH" BANNER="$1" RC="$2" "$BASH" "$self" 2>&1); }
  out=$(host 'bash32-harnesses: bash 3.2.57(1)-release ran 2 harnesses, 0 red, 0 ran no case' 0); rc=$?
  check 'host: a run that reports every harness sent and none red exits 0' 0 "$rc"
  got=$(grep '^docker run --rm ' "$t/dcalls"); for want in '--network container:ns1' '--cap-drop=ALL' '--pids-limit [1-9]'; do
    printf '%s\n' "$got" | grep -qe " $want" || out="$want missing from: $got"
  done
  case $got in (*--cap-add*) out="--cap-add in: $got" ;; esac
  case $out in (*' missing from: '* | --cap-add*) got=$out ;; (*) got=locked ;; esac
  check 'host: the harness container has no capability, a process limit, and the offline container for its network' locked "$got"
  got="$(grep '^docker run -d ' "$t/dcalls" | grep -c -e ' --network none ') offline, $(grep '^docker run -d ' "$t/dcalls" | grep -c -e ' --cap-add=NET_ADMIN ') NET_ADMIN, $(grep -c '^docker exec ns1 .*ip addr add .*ip route add default ' "$t/dcalls") address, $(grep -c '^docker run --rm .*--name cc-bash32-ns1 ' "$t/dcalls") named, $(grep -c '^docker kill ns1 cc-bash32-ns1$' "$t/dcalls") ended"
  check 'host: the offline container has no network, gets an address, and both containers are ended with the run' '1 offline, 1 NET_ADMIN, 1 address, 1 named, 1 ended' "$got"
  check "host: the tree is packed without macOS's ._ files" COPYFILE_DISABLE=1 "$(cat "$t/tarenv")"
  out=$(NSRC=1 host 'x' 0); rc=$?
  got=$rc; case "$out" in (*"the offline network did not start"*) ;; (*) got="$rc, no offline line" ;; esac
  check 'host: an offline container that does not start exits 2' 2 "$got"
  : > "$t/dcalls"; out=$(EXRC=1 host 'x' 0); rc=$?
  got="$rc, $(grep -c '^docker kill ns1 ' "$t/dcalls") ended, $(grep -c '^docker run --rm ' "$t/dcalls") run"
  check 'host: an offline container whose address is refused exits 2 and is ended, with nothing run' '2, 1 ended, 0 run' "$got"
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
  printf '9 plugins/p/scripts/__tests__/b.test.sh\n' > "$t/w" && sed "s|^SKIPS=''|SKIPS='plugins/p/scripts/__tests__/a.test.sh a reason'|" "$self" > "$t/skipping.sh" || exit 2
  got=$(cd "$t/repo" && for v in 0 1; do "$BASH" "$t/skipping.sh" --weights "$t/w" --shard $v/2; printf '| '; done 2>&1 | tr '\n' ' ')
  check "args: --weights lists by that file's seconds, every harness in one shard, a skipped one too" 'plugins/p/scripts/__tests__/b.test.sh | plugins/p/scripts/__tests__/a.test.sh | ' "$got"
  (cd "$t/repo" && "$BASH" "$self" --weights "$t/nope" --shard 0/2) > /dev/null 2>&1; rc=$?
  check 'args: --weights with a file that is not there exits 2, so no job runs unbalanced in silence' 2 "$rc"
  out=$(cd "$t/repo" && "$BASH" "$self" --list "$t/h/none1.test.sh" 2>&1); rc=$?
  got=$rc; case "$out" in (*"outside this repo"*) ;; (*) got="$rc, no outside line" ;; esac
  check 'args: a harness outside the repo exits 2' 2 "$got"
  if grep -qix 'en_US[.]utf-\{0,1\}8' <<< "$(locale -a 2> /dev/null)"; then
    : > "$t/repo/plugins/p/scripts/__tests__/B.test.sh" && : > "$t/repo/plugins/p/scripts/__tests__/a-b.test.sh" && : > "$t/repo/plugins/p/scripts/__tests__/ab.test.sh" || exit 2
    got=$(cd "$t/repo" && LC_ALL=en_US.UTF-8 "$BASH" "$self" --list --shard 0/2)
    check 'pick: a shard holds the same harnesses in the C and the en_US.UTF-8 locale' "$(cd "$t/repo" && LC_ALL=C "$BASH" "$self" --list --shard 0/2)" "$got"
  else
    echo 'SKIP pick: a shard in the C and the en_US.UTF-8 locale (no en_US.UTF-8 here)'
  fi

  echo "bash32-harnesses --self-test: $fails failed"
  [ "$fails" -eq 0 ]
}

case $0 in (/*) self=$0 ;; (*) self=$PWD/$0 ;; esac
shard=0 count=1 list='' named='' only=()
while [ $# -gt 0 ]; do
  case $1 in
    (--in-container) shift; in_container "$@"; exit ;;
    (--self-test) cd "$(git rev-parse --show-toplevel)" || exit 2; self_test; exit ;;
    (--list) list=1 ;;
    # plugin-tests' list (bash 5): what the bash 3.2 image cannot run is still that job's, so no skip leaves CI.
    (--weights) shift; WEIGHTS=${1:-} SKIPS='' list=1 named=1 ;;
    (--shard) shift; v=${1:-}; shard=${v%/*} count=${v#*/} ;;
    (-* | '') echo "usage: bash32-harnesses.sh [--shard I/N] [--list] [--weights FILE] [harness...] | --self-test" >&2; exit 2 ;;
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
[ -z "$named" ] || [ -r "$WEIGHTS" ] || { echo "bash32-harnesses: no weights file $WEIGHTS" >&2; exit 2; }
if [ "${#only[@]}" -eq 0 ]; then
  while IFS= read -r t; do [ -n "$t" ] && all+=("$t"); done < <(every_harness)
fi
[ "${#all[@]}" -gt 0 ] || { echo "bash32-harnesses: no plugins/*/scripts/__tests__/*.test.sh found"; exit 2; }
picked=$(pick "$shard" "$count" "$SKIPS" "$(cat "$WEIGHTS" 2> /dev/null)" "${all[@]}") || exit 2
run=()
while IFS= read -r t; do [ -n "$t" ] && run+=("$t"); done <<< "$picked"
if [ -n "$list" ]; then [ "${#run[@]}" -eq 0 ] || printf '%s\n' "${run[@]}"; exit 0; fi
[ "${#run[@]}" -gt 0 ] || { echo "bash32-harnesses: shard $shard/$count holds no harness"; exit 2; }

echo "bash32-harnesses: shard $shard/$count, ${#run[@]} of ${#all[@]} harnesses, under bash 3.2"
if [ -z "$SKIPS" ]; then echo "bash32-harnesses: skip list: empty"; else
  skip_list "$SKIPS" | while IFS="$(printf '\t')" read -r path why; do echo "bash32-harnesses: skipped, not a bash difference: $path — $why"; done
fi
image
ns=''
log=$(mktemp) || exit 2
# Both are killed: an interrupted run would leave its harness container running to the end of the set.
trap 'rm -f "$log"; [ -z "$ns" ] || docker kill "$ns" "cc-bash32-${ns:0:12}" > /dev/null 2>&1' EXIT
offline
# COPYFILE_DISABLE: without it macOS's tar packs a ._ file beside each file with extended attributes, and a ._*.sh reaches the harnesses as a script.
tree | COPYFILE_DISABLE=1 tar --null -T - -cf - \
  | docker run --rm -i --init --name "cc-bash32-${ns:0:12}" --pull=never --network "container:$ns" --cap-drop=ALL --pids-limit "$PIDS" "$tag" \
    bash -c 'mkdir w && cd w && tar xf - && exec bash scripts/bash32-harnesses.sh --in-container "$@"' sh "${run[@]}" 2>&1 \
  | tee "$log"
rc=${PIPESTATUS[2]}
n=$(sed -n 's/^bash32-harnesses: bash 3\.2\.[^ ]* ran \([0-9][0-9]*\) harnesses, [0-9][0-9]* red, [0-9][0-9]* ran no case$/\1/p' "$log" | tail -n 1)
[ -n "$n" ] || { echo "bash32-harnesses: the bash 3.2 run did not finish (exit $rc)"; exit 2; }
[ "$n" -eq "${#run[@]}" ] || { echo "bash32-harnesses: bash 3.2 ran $n harnesses of ${#run[@]} sent (exit $rc)"; exit 2; }
case $rc in (0 | 1) exit "$rc" ;; (*) exit 2 ;; esac
