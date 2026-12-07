#!/usr/bin/env bash
# bash32-check.sh — fails when a tracked *.sh does not parse under bash 3.2 (macOS /bin/bash): bash -n in 3.2 on every file, plus a grep for a case arm with no leading ( inside a $(…), which 3.2 closes at that arm's ) and which bash -n misses when the $(…) sits in double quotes.
# Misses: files not named *.sh; a case reached in its $(…) after a ) or on a later line than the $(; any other stray ) (a heredoc body, a comment) inside "$(…)", which 3.2 also closes early unseen; 3.2 faults past the parser (${x,,}, mapfile, declare -A). Exit 2 when no bash 3.2 can run (/bin/bash on macOS, BASH32=<path>, or docker).
# Why, limits, history: rationale/derivations/scripts.md § scripts/bash32-check.sh

set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
IMAGE='bash:3.2@sha256:2556c2da19c32c1614d318645c73a7bf64d38be21cf69e98e3ca51f053983719'

files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z -- '*.sh')
[ "${#files[@]}" -gt 0 ] || { echo "bash32-check: no tracked *.sh found"; exit 2; }

# 1. The grep: every arm of a case that opens a $(…), <(…) or >(…), or follows ; & | { in it, must start with "(".
hits=$(awk '
  function bad() { printf "%s:%d: case arm with no leading ( inside $(…): bash 3.2 closes the $(…) at its )\n", FILENAME, FNR }
  # text starts at a pattern position when at_pat; each ;; starts another. Sets incase and expect.
  function arms(text, at_pat,    n, segs, i, s) {
    n = split(text, segs, /;;/)
    for (i = 1; i <= n; i++) {
      s = segs[i]; sub(/^[[:space:]&]+/, "", s)
      if (s ~ /^esac([^[:alnum:]_]|$)/) { incase = 0; expect = 0; return }
      if (i == 1 && !at_pat) continue
      if (s == "" || s ~ /^#/) { expect = 1; continue }
      if (s !~ /^\(/) { bad(); incase = 0; expect = 0; return }
      expect = 0
    }
  }
  FNR == 1 { incase = 0; expect = 0 }
  /^[[:space:]]*#/ { next }
  incase { line = $0; sub(/^[[:space:]]+/, "", line); arms(line, expect); next }
  match($0, /[$<>]\(([^)]*[;&|{])?[[:space:]]*case[[:space:]]+[^[:space:]]+[[:space:]]+in([[:space:]]|$)/) {
    incase = 1; expect = 1
    arms(substr($0, RSTART + RLENGTH), 1)
  }
' "${files[@]}")
nhits=0; [ -n "$hits" ] && nhits=$(printf '%s\n' "$hits" | wc -l | tr -d ' ')

# 2. bash -n under bash 3.2 itself: macOS /bin/bash, BASH32=<path>, else the pinned docker image fed a tar on stdin.
loop='n=0; while IFS= read -r f; do n=$((n + 1)); e=$(bash -n "$f" 2>&1) || printf "FAIL %s\n%s\n" "$f" "$e"; done; echo "bash $BASH_VERSION parsed $n files"'
b32=${BASH32:-}
[ -z "$b32" ] && [ -x /bin/bash ] && [ "$(/bin/bash -c 'echo "${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}"' 2>/dev/null)" = 3.2 ] && b32=/bin/bash
if [ -n "$b32" ]; then
  parse=$(printf '%s\n' "${files[@]}" | PATH="$(dirname "$b32"):$PATH" "$b32" -c "$loop" 2>&1); rc=$?
elif command -v docker >/dev/null 2>&1; then
  parse=$(printf '%s\0' "${files[@]}" | tar --null -T - -cf - \
    | docker run --rm -i "$IMAGE" bash -c "mkdir /w && cd /w && tar xf - && find . -type f -name '*.sh' | sed 's|^\./||' | sort | { $loop; }" 2>&1); rc=$?
else
  echo "bash32-check: no bash 3.2 to run: not macOS /bin/bash, BASH32 unset, no docker for $IMAGE"; exit 2
fi
case "$parse" in *"bash 3.2."*" parsed "*) ;; *) printf 'bash32-check: bash 3.2 did not run (exit %s):\n%s\n' "$rc" "$parse"; exit 2 ;; esac
nfail=$(printf '%s\n' "$parse" | grep -c '^FAIL ')

[ -n "$hits" ] && printf '%s\n' "$hits"
printf '%s\n' "$parse"
printf 'bash32-check: %d tracked *.sh, %d fail bash -n under 3.2, %d case-arm grep hits\n' "${#files[@]}" "$nfail" "$nhits"
[ "$nfail" -eq 0 ] && [ "$nhits" -eq 0 ]
