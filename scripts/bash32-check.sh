#!/usr/bin/env bash
# bash32-check.sh — fails when a tracked *.sh does not parse under bash 3.2 (macOS /bin/bash): bash -n in 3.2 on every file, plus a grep for a case arm with no leading ( inside a $(…), which 3.2 closes at that arm's ) and which bash -n misses when the $(…) sits in double quotes.
# Misses: files not named *.sh; a case reached in its $(…) after a ), after a keyword other than do then else elif ! (time, while), or on a later line than the $(; a case word with an unquoted space (${a% *}) or an escaped quote; an esac word inside an arm body (echo esac, a nested case with no $( of its own), which ends the case early; any other stray ) (a heredoc body, a comment) inside "$(…)", which 3.2 also closes early unseen; 3.2 faults past the parser (${x,,}, mapfile, declare -A). Exit 2 when no bash 3.2 can run (BASH32=<path>, macOS /bin/bash, or docker).
# Why, limits, history: rationale/derivations/scripts.md § scripts/bash32-check.sh

set -uo pipefail
case $0 in /*) self=$0 ;; *) self=$PWD/$0 ;; esac
cd "$(git rev-parse --show-toplevel)" || exit 2
IMAGE='bash:3.2@sha256:2556c2da19c32c1614d318645c73a7bf64d38be21cf69e98e3ca51f053983719'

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

# 2. bash -n under bash 3.2 itself: BASH32 when set, else macOS /bin/bash when it reports 3.2, else the pinned docker image fed a tar on stdin.
loop='n=0; while IFS= read -r f; do n=$((n + 1)); e=$("$BASH" -n "$f" 2>&1) || printf "FAIL %s\n%s\n" "$f" "$e"; done; echo "bash $BASH_VERSION parsed $n files"'
b32=${BASH32:-}
[ -z "$b32" ] && [ -x /bin/bash ] && [ "$(/bin/bash -c 'echo "${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}"' 2>/dev/null)" = 3.2 ] && b32=/bin/bash
no32() { echo "bash32-check: no bash 3.2 to run: not macOS /bin/bash, BASH32 unset, no docker for $IMAGE"; exit 2; }
ran32() { case "$1" in *"bash 3.2."*" parsed "*) ;; *) printf 'bash32-check: bash 3.2 did not run (exit %s):\n%s\n' "$2" "$1"; exit 2 ;; esac; }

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
    out=$(printf '%s\n' "$t/f1.sh" | PATH="$t/stub:$PATH" "$b32" -c "$loop" 2>&1); rc=$?
  elif command -v docker >/dev/null 2>&1; then
    out=$(docker run --rm -i "$IMAGE" /usr/local/bin/bash -c 'cat > /f1.sh && mkdir /stub && printf "#!/bin/sh\nexit 0\n" > /stub/bash && chmod +x /stub/bash && echo /f1.sh | PATH=/stub:$PATH /usr/local/bin/bash -c "$1"' sh "$loop" < "$t/f1.sh" 2>&1); rc=$?
  else
    no32
  fi
  ran32 "$out" "$rc"
  got=no; case "$out" in *"FAIL "*) got=yes ;; esac
  check 'flow: bash -n runs the 3.2 shell, not a stub bash first on PATH (FAIL line printed)' yes "$got"

  mkdir "$t/repo" && (cd "$t/repo" && git init -q && echo 'echo ok' > a.sh && cp a.sh b.sh && git add a.sh b.sh && rm a.sh) || exit 2
  out=$(cd "$t/repo" && "$BASH" "$self" 2>&1); rc=$?
  got=$rc; case "$out" in *"awk exited"*) ;; *) got="$rc, no awk-exit line" ;; esac
  check 'flow: a tracked .sh missing on disk exits 2' 2 "$got"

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
  parse=$(printf '%s\0' "${files[@]}" | tar --null -T - -cf - \
    | docker run --rm -i "$IMAGE" bash -c "mkdir /w && cd /w && tar xf - && find . -type f -name '*.sh' | sed 's|^\./||' | sort | { $loop; }" 2>&1); rc=$?
else
  no32
fi
ran32 "$parse" "$rc"
nfail=$(printf '%s\n' "$parse" | grep -c '^FAIL ')

[ -n "$hits" ] && printf '%s\n' "$hits"
printf '%s\n' "$parse"
printf 'bash32-check: %d tracked *.sh, %d fail bash -n under 3.2, %d case-arm grep hits\n' "${#files[@]}" "$nfail" "$nhits"
[ "$nfail" -eq 0 ] && [ "$nhits" -eq 0 ]
