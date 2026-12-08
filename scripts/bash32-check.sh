#!/usr/bin/env bash
# bash32-check.sh — fails when a tracked *.sh does not parse under bash 3.2 (macOS /bin/bash): bash -n in 3.2 on every file, plus a grep for a case arm with no leading ( inside a $(…), which 3.2 closes at that arm's ) and which bash -n misses when the $(…) sits in double quotes.
# Misses (each in the derivation's Not checked): files not named *.sh; a case reached in its $(…) after a ), after a keyword other than do then else elif ! (time, while), or on a later line than the $(; a case word with an unquoted space (${a% *}) or an escaped quote; an esac word inside an arm body, which ends the case early; bash-4-only syntax (|& ;& ;;& coproc) inside a $(…), <(…) or >(…) body, which 3.2 parses only when it runs; an even count of stray ' (a heredoc body, a comment in "$(…)") or a stray ) in a heredoc body in "$(…)", which 3.2's scan pairs or closes on unseen; 3.2 faults past the parser (${x,,}, mapfile, declare -A), which bash32-harnesses.sh meets where a plugin harness reaches them. False hits: $(case in single-quoted data, a heredoc body, a trailing comment. Exit 2 when no bash 3.2 can run (BASH32=<path>, macOS /bin/bash, or docker, pulled in 3 tries) or it parsed a count other than the tracked one.
# Why, limits, history: rationale/derivations/scripts.md § scripts/bash32-check.sh

set -uo pipefail
case $0 in /*) self=$0 ;; *) self=$PWD/$0 ;; esac
# The one bash:3.2 pin is the FROM line of the image bash32-harnesses.sh builds, beside this script.
IMAGE=$(sed -n 's/^FROM \([^ ]*\).*/\1/p' "${self%/*}/bash32-harnesses.Dockerfile" 2>/dev/null | head -n 1)
# A relative BASH32 names a file from where it was given, so it is made absolute before the cd below.
case ${BASH32:-} in ([!/]*/*) BASH32=$PWD/$BASH32 ;; esac
cd "$(git rev-parse --show-toplevel)" || exit 2

# 1. The grep: every arm of a case that opens a $(…), <(…) or >(…), follows ; & | { ( ! do then else elif in it, or nests in an arm body there, must start with "(".
arm_grep() { awk '
  BEGIN {
    q = "\047"; w = "(\"[^\"]*\"|" q "[^" q "]*" q "|[^[:space:]\"" q "])+"
    cre = "[$<>]\\(([^)]*[;&|{(!]|([^)]*[^[:alnum:]_])?(do|then|else|elif)[[:space:]])?[[:space:]]*case[[:space:]]+" w "[[:space:]]+in([[:space:]]|$)"
  }
  function bad() { printf "%s:%d: case arm with no leading ( inside $(…): bash 3.2 closes the $(…) at its )\n", FILENAME, FNR }
  # depth: cases open here and on the lines before; at_pat: text starts where an arm pattern goes. Leaves expect for the next line.
  function scan(text, at_pat,    p, c, n, e) {
    while (1) {
      if (!depth) {
        if (!match(text, cre)) return
        text = substr(text, RSTART + RLENGTH); depth = 1; at_pat = 1
      }
      if (at_pat) {
        sub(/^[[:space:]&]+/, "", text)
        if (text == "" || text ~ /^#/) { expect = 1; return }
        if (text !~ /^(\(|esac([^[:alnum:]_]|$))/) { bad(); depth = 0; return }
      }
      p = index(text, ";;")
      c = match(text, cre) ? RSTART : 0; n = RLENGTH
      e = match(text, /(^|[;[:space:]])esac([^[:alnum:]_]|$)/) ? RSTART : 0
      if (!p && !c && !e) { expect = 0; return }
      if (p && (!c || p < c) && (!e || p < e)) { text = substr(text, p + 2); at_pat = 1 }
      else if (c && (!e || c < e)) { text = substr(text, c + n); depth++; at_pat = 1 }
      else { text = substr(text, e); sub(/^[;[:space:]]?esac/, "", text); depth--; at_pat = 0 }
    }
  }
  FNR == 1 { depth = 0; expect = 0 }
  /^[[:space:]]*#/ { next }
  { scan($0, expect) }
' "$@"; }

# 2. bash -n under bash 3.2 itself: BASH32 when set, else macOS /bin/bash when it reports 3.2, else the pinned docker image fed a tar on stdin and the list as arguments.
loop='n=0; while IFS= read -r f; do n=$((n + 1)); e=$("$BASH" -n "./$f" 2>&1) || printf "FAIL %s\n%s\n" "$f" "$e"; done; echo "bash $BASH_VERSION parsed $n files"'
b32=${BASH32:-}
[ -z "$b32" ] && [ -x /bin/bash ] && [ "$(/bin/bash -c 'echo "${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}"' 2>/dev/null)" = 3.2 ] && b32=/bin/bash
no32() { echo "bash32-check: no bash 3.2 to run: not macOS /bin/bash, BASH32 unset, no docker for $IMAGE"; exit 2; }
# ran32 <output> <exit> <files sent>: exit 2 unless the output's last 3.2 banner counts every file sent.
ran32() {
  local n
  n=$(printf '%s\n' "$1" | sed -n 's/^bash 3\.2\.[^ ]* parsed \([0-9][0-9]*\) files$/\1/p' | tail -n 1)
  [ -n "$n" ] || { printf 'bash32-check: bash 3.2 did not run (exit %s):\n%s\n' "$2" "$1"; exit 2; }
  [ "$n" -eq "$3" ] || { printf 'bash32-check: bash 3.2 parsed %s files of %s sent, so the list did not reach it whole (exit %s):\n%s\n' "$n" "$3" "$2" "$1"; exit 2; }
}
# No daemon: exit 2 at once. An image already here is not pulled; a failed pull gets 3 tries, 5 s then 15 s apart, but not a missing reference or a refused login.
pull32() {
  local try=1 err
  [ -n "$IMAGE" ] || { echo "bash32-check: no bash 3.2 to run: no FROM line in ${self%/*}/bash32-harnesses.Dockerfile"; exit 2; }
  docker info >/dev/null 2>&1 || { echo "bash32-check: no bash 3.2 to run: docker is installed but no daemon answers (docker info failed)"; exit 2; }
  docker image inspect "$IMAGE" >/dev/null 2>&1 && return 0
  while :; do
    err=$(docker pull -q "$IMAGE" 2>&1) && return 0
    printf 'bash32-check: docker pull failed (try %s of 3): %s\n' "$try" "$err"
    case $err in (*'not found'* | *'manifest unknown'* | *unauthorized*) echo "bash32-check: no bash 3.2 to run: $IMAGE: not retried, a retry cannot fix that"; exit 2 ;; esac
    [ "$try" -lt 3 ] || { echo "bash32-check: no bash 3.2 to run: $IMAGE did not pull in 3 tries"; exit 2; }
    sleep $((try * 10 - 5)); try=$((try + 1))
  done
}

# Fixture text writes @( for $( and % for ', so this file never holds the forms it greps for.
fixture() { local f=$1; shift; printf '%s\n' "$@" | sed -e 's/@(/$(/g' -e "s/%/'/g" > "$f"; }
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: want [$2], got [$3]"; fails=$((fails + 1)); fi; }
gcase() {
  local label=$1 want=$2 got; shift 2
  gn=$((gn + 1)); fixture "$t/g$gn.sh" "$@"
  got=$(arm_grep "$t/g$gn.sh" | cut -d: -f2 | tr '\n' ' ')
  check "grep: $label" "$want" "${got% }"
}
self_test() {
  local out rc got
  fails=0 gn=0
  t=$(mktemp -d) || exit 2
  trap 'rm -rf "$t"' EXIT
  gcase 'single-line form' 1 'y="@(case $a in a) echo 1 ;; esac)"'
  gcase 'multi-line form' 2 'fm=@(case "$t" in' '  *:*) ls ;;' '  *) ls ;;' ' esac)'
  gcase 'second case on a line' 1 'y="@(case $a in (a) echo 1 ;; esac)@(case $b in b) echo 2 ;; esac)"'
  gcase 'case after then' 1 'y="@(if :; then case $a in a) echo 1 ;; esac; fi)"'
  gcase 'case after do' 1 'y="@(for f in a b; do case $f in a) echo 1 ;; esac; done)"'
  gcase 'case after else' 1 'y="@(if false; then :; else case $a in a) echo 1 ;; esac; fi)"'
  gcase 'case after !' 1 'y="@(! case $a in a) echo 1 ;; esac)"'
  gcase 'double-quoted word with a space' 1 'y="@(case "$a $b" in x) echo 1 ;; esac)"'
  gcase 'single-quoted word with a space' 1 'y="@(case %a b% in x) echo 1 ;; esac)"'
  gcase 'offender after a ; esac) line' 2 'x=@(case $v in (1) echo 1;; (*) echo 2; esac)' 'y="@(case $b in b) echo 1 ;; esac)"'
  gcase 'case nested in an arm body' 1 'y="@(case $x in (a) echo "@(case $y in b) echo 2;; esac)" ;; esac)"'
  gcase 'every arm written (pat)' '' 'y="@(case $a in (a) echo 1 ;; esac)"' \
    'fm=@(case "$t" in' '  (*:*) ls ;;' '  (*) ls ;;' ' esac)' \
    'y="@(case $a in (a) echo 1 ;; esac)@(case $b in (b) echo 2 ;; esac)"' \
    'y="@(if :; then case $a in (a) echo 1 ;; esac; fi)"' \
    'y="@(for f in a b; do case $f in (a) echo 1 ;; esac; done)"' \
    'y="@(if false; then :; else case $a in (a) echo 1 ;; esac; fi)"' \
    'y="@(! case $a in (a) echo 1 ;; esac)"' \
    'y="@(case "$a $b" in (x) echo 1 ;; esac)"' 'y="@(case %a b% in (x) echo 1 ;; esac)"' \
    'x=@(case $v in (1) echo 1;; (*) echo 2; esac)' 'y="@(case $b in (b) echo 1 ;; esac)"' \
    'y="@(case $x in (a) echo "@(case $y in (b) echo 2;; esac)" ;; esac)"'
  gcase 'top-level case after a ; esac) line' '' 'x=@(case $v in (1) echo 1;; (*) echo 2; esac)' 'case $y in' '  1) a ;;' '  2) b ;;' 'esac'
  gcase 'backquoted case' '' 'y=`case a in a) echo 1 ;; esac`'
  gcase 'case after a closed $(…)' '' 'x=@(foo); case $x in a) ;; esac'

  fixture "$t/f1.sh" 'fm=@(case "$t" in' '  *:*) ls ;;' '  *) ls ;;' ' esac)'
  if [ -n "$b32" ]; then
    mkdir "$t/stub" && printf '#!/bin/sh\nexit 0\n' > "$t/stub/bash" && chmod +x "$t/stub/bash" || exit 2
    out=$(cd "$t" && printf 'f1.sh\n' | PATH="$t/stub:$PATH" "$b32" -c "$loop" 2>&1); rc=$?
  elif command -v docker >/dev/null 2>&1; then
    pull32
    out=$(docker run --rm -i --network none --pull=never "$IMAGE" /usr/local/bin/bash -c 'cat > /f1.sh && mkdir /stub && printf "#!/bin/sh\nexit 0\n" > /stub/bash && chmod +x /stub/bash && cd / && echo f1.sh | PATH=/stub:$PATH /usr/local/bin/bash -c "$1"' sh "$loop" < "$t/f1.sh" 2>&1); rc=$?
  else
    no32
  fi
  ran32 "$out" "$rc" 1
  got=no; case "$out" in *"FAIL f1.sh"*"syntax error"*) got=yes ;; esac
  check 'flow: bash -n runs the 3.2 shell, not a stub bash first on PATH (FAIL line printed)' yes "$got"

  mkdir "$t/repo" && (cd "$t/repo" && git init -q && echo 'echo ok' > a.sh && cp a.sh b.sh && git add a.sh b.sh && rm a.sh) || exit 2
  out=$(cd "$t/repo" && "$BASH" "$self" 2>&1); rc=$?
  got=$rc; case "$out" in *"awk exited"*) ;; *) got="$rc, no awk-exit line" ;; esac
  check 'flow: a tracked .sh missing on disk exits 2' 2 "$got"

  # bad.sh parses under bash 5 and has no grep hit; only 3.2's scan of "$(…)" reads the comment's ' as an open quote. -v.sh must parse as a file, not as options.
  mkdir "$t/two" && fixture "$t/two/-v.sh" 'echo ok' && fixture "$t/two/bad.sh" 'y="@(' '# it%s here' 'echo 1' ')"' \
    && (cd "$t/two" && git init -q && git add -- -v.sh bad.sh) || exit 2
  out=$(cd "$t/two" && "$BASH" "$self" 2>&1); rc=$?
  got=$rc; case "$out" in *"FAIL bad.sh"*" parsed 2 files"*"2 tracked *.sh, 1 fail bash -n under 3.2, 0 case-arm grep hits"*) ;; *) got="$rc, not [FAIL bad.sh, parsed 2 files, 1 fail, 0 hits]" ;; esac
  check 'flow: the main path on a two-file repo fails the one file only 3.2 rejects, and reads -v.sh as a file' 1 "$got"

  mkdir "$t/short" && printf '#!/bin/sh\necho "bash 3.2.57(1)-release parsed 1 files"\n' > "$t/short/bash" && chmod +x "$t/short/bash" || exit 2
  out=$(cd "$t/two" && BASH32="$t/short/bash" "$BASH" "$self" 2>&1); rc=$?
  got=$rc; case "$out" in *"parsed 1 files of 2 sent"*) ;; *) got="$rc, no count line" ;; esac
  check 'flow: a 3.2 that parsed fewer files than were sent exits 2' 2 "$got"

  mkdir "$t/two/sub" || exit 2
  out=$(cd "$t/two/sub" && BASH32=../../short/bash "$BASH" "$self" 2>&1); rc=$?
  got=$rc; case "$out" in *"parsed 1 files of 2 sent"*) ;; *) got="$rc, no count line" ;; esac
  check 'flow: a relative BASH32 names the file from the directory it was given in' 2 "$got"

  mkdir "$t/link" && printf 'echo ok\n' > "$t/link/run" && ln -s run "$t/link/link.sh" \
    && (cd "$t/link" && git init -q && git add run link.sh) || exit 2
  out=$(cd "$t/link" && "$BASH" "$self" 2>&1); rc=$?
  got=$rc; case "$out" in *"1 tracked *.sh, 0 fail bash -n under 3.2"*) ;; *) got="$rc, not [1 tracked, 0 fail]" ;; esac
  check 'flow: a tracked .sh symlink to a file not named *.sh is parsed through the link' 0 "$got"

  mkdir "$t/pull" && printf '#!/bin/sh\necho "docker $*" >> "%s/calls"\n[ "$1" != info ] || exit "${INFO:-0}"\necho "${MSG:-connection reset}"\nexit 1\n' "$t" > "$t/pull/docker" \
    && printf '#!/bin/sh\necho "sleep $*" >> "%s/calls"\n' "$t" > "$t/pull/sleep" && chmod +x "$t/pull/docker" "$t/pull/sleep" || exit 2
  out=$(PATH="$t/pull:$PATH"; pull32 2>&1); rc=$?
  got="$rc: $(grep -c '^docker pull ' "$t/calls") pulls, $(grep '^sleep ' "$t/calls" | tr '\n' ' ')"
  check 'flow: a pull that fails 3 times exits 2, 5 s then 15 s apart' '2: 3 pulls, sleep 5 sleep 15 ' "$got"
  : > "$t/calls"; out=$(PATH="$t/pull:$PATH"; MSG='manifest unknown' pull32 2>&1); rc=$?
  got="$rc: $(grep -c '^docker pull ' "$t/calls") pulls, $(grep -c '^sleep ' "$t/calls") sleeps"
  check 'flow: a pull the registry answers manifest unknown is not retried' '2: 1 pulls, 0 sleeps' "$got"
  : > "$t/calls"; out=$(PATH="$t/pull:$PATH"; INFO=1 pull32 2>&1); rc=$?
  got="$rc: $(grep -c '^docker pull ' "$t/calls") pulls"; case "$out" in *"no daemon answers"*) ;; *) got="$got, no daemon line" ;; esac
  check 'flow: a docker whose daemon does not answer exits 2 before any pull' '2: 0 pulls' "$got"
  if [ -n "$b32" ]; then
    echo "SKIP flow: the main path pulls through the retry (it runs $b32, not docker)"
  else
    : > "$t/calls"; out=$(cd "$t/two" && PATH="$t/pull:$PATH" "$BASH" "$self" 2>&1); rc=$?
    got="$rc: $(grep -c '^docker pull ' "$t/calls") pulls, $(grep '^sleep ' "$t/calls" | tr '\n' ' ')"
    check 'flow: the main path pulls through the retry: 3 pulls, exit 2' '2: 3 pulls, sleep 5 sleep 15 ' "$got"
    zeros=$(printf '0%.0s' $(seq 64))
    mkdir "$t/pin" && cp "$self" "$t/pin/bash32-check.sh" && printf 'FROM bash:3.2@sha256:%s\n' "$zeros" > "$t/pin/bash32-harnesses.Dockerfile" || exit 2
    : > "$t/calls"; out=$(cd "$t/two" && PATH="$t/pull:$PATH" "$BASH" "$t/pin/bash32-check.sh" 2>&1)
    check 'flow: the image pulled is the FROM line of the Dockerfile beside the script, so the two pins cannot drift' "docker pull -q bash:3.2@sha256:$zeros" "$(grep -m 1 '^docker pull ' "$t/calls")"
  fi

  echo "bash32-check --self-test: $fails failed"
  [ "$fails" -eq 0 ]
}
[ "${1:-}" = --self-test ] && { self_test; exit; }

files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z -- '*.sh')
[ "${#files[@]}" -gt 0 ] || { echo "bash32-check: no tracked *.sh found"; exit 2; }

hits=$(arm_grep "${files[@]}"); arc=$?
[ "$arc" -eq 0 ] || { echo "bash32-check: the grep's awk exited $arc before reading every file (a tracked *.sh missing on disk?)"; exit 2; }
nhits=0; [ -n "$hits" ] && nhits=$(printf '%s\n' "$hits" | wc -l | tr -d ' ')

if [ -n "$b32" ]; then
  parse=$(printf '%s\n' "${files[@]}" | "$b32" -c "$loop" 2>&1); rc=$?
elif command -v docker >/dev/null 2>&1; then
  pull32
  parse=$(printf '%s\0' "${files[@]}" | tar --null -h -T - -cf - \
    | docker run --rm -i --network none --pull=never "$IMAGE" bash -c "mkdir /w && cd /w && tar xf - && printf '%s\n' \"\$@\" | { $loop; }" sh "${files[@]}" 2>&1); rc=$?
else
  no32
fi
ran32 "$parse" "$rc" "${#files[@]}"
nfail=$(printf '%s\n' "$parse" | grep -c '^FAIL ')

[ -n "$hits" ] && printf '%s\n' "$hits"
printf '%s\n' "$parse"
printf 'bash32-check: %d tracked *.sh, %d fail bash -n under 3.2, %d case-arm grep hits\n' "${#files[@]}" "$nfail" "$nhits"
[ "$nfail" -eq 0 ] && [ "$nhits" -eq 0 ]
