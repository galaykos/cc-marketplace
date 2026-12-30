#!/usr/bin/env bash
# scan-range.test.sh — scripts/scan-range.sh in throwaway git repos: a token on an added line is named by file:line, masked; a removed line, a placeholder
#   (a local-dev default URL at a loopback host, any letter case), a binary file and a clean range are silent; every mode, hooks/patterns.sh, git-quoted
#   names, bad input. Misses: BSD userland, submodules under --tracked, a merge commit's own changes. Secrets are built at runtime: the guard would deny this file.
# Why, limits, history: rationale/derivations/plugin-secret-scanning.md § plugins/secret-scanning/scripts/__tests__/scan-range.test.sh
set -u
SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/scan-range.sh"
PAT="$(cd "$(dirname "$0")/../.." && pwd)/hooks/patterns.tsv"
command -v git >/dev/null 2>&1 || { echo "SKIP: git is required"; exit 0; }
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

TOK=$(printf 'AK%s%s' 'IA' 'Q7ZT9WM2RP4LX8VN')
R="$T/repo"; mkdir -p "$R"
g() { git -C "$R" -c user.email=t@t -c user.name=t "$@" >/dev/null 2>&1; }
g init -q
printf 'one\nkey=%s\nthree\n' "$TOK" > "$R/old.txt"; printf 'clean\n' > "$R/keep.txt"
g add -A; g commit -qm base
# The token leaves old.txt and lands on new.txt's third line; a `++` content line and a binary file ride along.
printf 'one\nthree\n' > "$R/old.txt"
printf '++ not a header\nb\nconst k = "%s";\n' "$TOK" > "$R/new.txt"
printf 'x\000%s\n' "$TOK" > "$R/blob.bin"
printf 'api_key = "%s"\n' "example_Kq7Zt9WmRp4Lx8Vn3Bc6Yd" > "$R/fixture.txt"
g add -A; g commit -qm add
printf 'more\n' >> "$R/keep.txt"; g add -A; g commit -qm clean
printf 'a\nb\n' > "$R/new.txt"; g add -A; g commit -qm remove

run() { out=$(cd "$R" && bash "$SCRIPT" "$@" 2>"$T/err"); rc=$?; }

run HEAD~3..HEAD~2
case "$out" in *"new.txt:3 an AWS access key ID"*) ok "a token on an added line is named by file:line and label" ;;
  *) bad "a token on an added line is named by file:line and label" "rc=$rc out=${out:-<none>}" ;; esac
[ "$rc" -eq 1 ] && ok "a match exits 1" || bad "a match exits 1" "rc=$rc"
case "$out" in *"$TOK"*) bad "the value is masked, never printed whole" "$out" ;;
  *"(AKIA****, 20 chars)"*) ok "the value is masked, never printed whole" ;;
  *) bad "the value is masked, never printed whole" "${out:-<none>}" ;; esac
case "$out" in *old.txt*) bad "the same token on a removed line is not reported" "$out" ;; *) ok "the same token on a removed line is not reported" ;; esac
[ "$(printf '%s\n' "$out" | grep -c .)" -eq 1 ] && ok "a placeholder value, a binary file and a ++ content line add nothing" \
  || bad "a placeholder value, a binary file and a ++ content line add nothing" "$out"

run HEAD~1..HEAD
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "a range that only removes the token exits 0, silent" || bad "a range that only removes the token exits 0, silent" "rc=$rc out=$out"
run HEAD~2..HEAD~1
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "a clean range exits 0, silent" || bad "a clean range exits 0, silent" "rc=$rc out=$out"
grep -q '1 line(s) scanned, 0 matched' "$T/err" && ok "the count on stderr says what was read" || bad "the count on stderr says what was read" "$(cat "$T/err")"

g checkout -q HEAD~1
run new.txt
case "$out" in "new.txt:3 an AWS access key ID (AKIA****, 20 chars)") [ "$rc" -eq 1 ] ;; *) false ;; esac \
  && ok "a file path is read whole" || bad "a file path is read whole" "rc=$rc out=$out"
mkdir -p "$R/sub"; cp "$R/new.txt" "$R/sub/untracked.txt"
run .
case "$out" in *"new.txt:3"*) case "$out" in *untracked*|*blob.bin*) false ;; *) true ;; esac ;; *) false ;; esac \
  && ok "a directory in git reads its tracked text files only" || bad "a directory in git reads its tracked text files only" "rc=$rc out=$out"

# One source: a copy of the plugin layout whose patterns.tsv lacks the AWS row finds nothing; without the file, nothing runs.
C="$T/copy"; mkdir -p "$C/scripts" "$C/hooks"; cp "$SCRIPT" "$C/scripts/"
cp "$PAT" "$C/hooks/patterns.tsv"
out=$(cd "$R" && bash "$C/scripts/scan-range.sh" new.txt 2>&1); rc=$?
[ "$rc" -eq 2 ] && ok "a missing hooks/patterns.sh, scan.sh's reader, exits 2" || bad "a missing hooks/patterns.sh, scan.sh's reader, exits 2" "rc=$rc out=$out"
cp "$(dirname "$PAT")/patterns.sh" "$C/hooks/"
grep -v 'an AWS access key ID' "$PAT" > "$C/hooks/patterns.tsv"
out=$(cd "$R" && bash "$C/scripts/scan-range.sh" new.txt 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "the patterns are hooks/patterns.tsv's (without the row, no match)" \
  || bad "the patterns are hooks/patterns.tsv's (without the row, no match)" "rc=$rc out=$out"
rm -f "$C/hooks/patterns.tsv"
out=$(cd "$R" && bash "$C/scripts/scan-range.sh" new.txt 2>&1); rc=$?
[ "$rc" -eq 2 ] && ok "a missing patterns.tsv exits 2" || bad "a missing patterns.tsv exits 2" "rc=$rc out=$out"
printf 'secret\tx\t-\tab(\n' > "$C/hooks/patterns.tsv"
out=$(cd "$R" && bash "$C/scripts/scan-range.sh" new.txt 2>&1); rc=$?
[ "$rc" -eq 2 ] && ok "a row grep -E rejects exits 2" || bad "a row grep -E rejects exits 2" "rc=$rc out=$out"
{ cat "$PAT"; printf 'secret\tx\t-\tx\\d+\n'; } > "$C/hooks/patterns.tsv"
out=$(cd "$R" && bash "$C/scripts/scan-range.sh" new.txt 2>&1); rc=$?
case "$out" in *"escapes a character"*) [ "$rc" -eq 2 ] ;; *) false ;; esac && ok "a row scan.sh rejects for its dialect exits 2 here too" \
  || bad "a row scan.sh rejects for its dialect exits 2 here too" "rc=$rc out=$out"

# A well-known local-dev default (patterns.tsv's loopback placeholder row) passes here as in scan.sh, the host in any letter case;
#   a real password at a loopback host, and the default at a host that only starts like one, are still found.
L="$T/local"; mkdir -p "$L"
{ printf 'DATABASE_URL=postgres://postgres:%s@localhost:5432/app\n' 'postgres'
  printf 'DB2=postgres://postgres:%s@LOCALHOST:5432/app\n' 'password'
  printf 'DB3=mysql://root:%s@LocalHost/app\n' 'secret'
  printf 'DB4=postgres://postgres:%s@[::1]:5432/app\n' 'postgres'
  printf 'DB5=redis://default:%s@[::1]\n' 'password'; } > "$L/.env.example"
out=$(cd "$L" && bash "$SCRIPT" .env.example 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "a local-dev default URL at a loopback host, in any letter case, exits 0, silent" \
  || bad "a local-dev default URL at a loopback host, in any letter case, exits 0, silent" "rc=$rc out=$out"
{ printf 'ok=postgres://postgres:%s@LOCALHOST/app\n' 'postgres'
  printf 'DATABASE_URL=postgres://admin:%s@LOCALHOST:5432/app\n' 'Sup3rS3cretVal'
  printf 'DB2=postgres://postgres:%s@localhost.localdomain/app\n' 'postgres'; } > "$L/.env"
out=$(cd "$L" && bash "$SCRIPT" .env 2>/dev/null); rc=$?
want=$(printf '%s\n' '.env:2 a credential embedded in a URL (post****, 42 chars)' '.env:3 a credential embedded in a URL (post****, 29 chars)')
[ "$rc" -eq 1 ] && [ "$out" = "$want" ] && ok "a real password at LOCALHOST and a default at localhost.localdomain are found, the default at LOCALHOST is not" \
  || bad "a real password at LOCALHOST and a default at localhost.localdomain are found, the default at LOCALHOST is not" "rc=$rc out=$out"

run; [ "$rc" -eq 2 ] && ok "no argument exits 2" || bad "no argument exits 2" "rc=$rc"
run nope..nada; [ "$rc" -eq 2 ] && ok "a range git cannot diff exits 2" || bad "a range git cannot diff exits 2" "rc=$rc"
run missing.txt; [ "$rc" -eq 2 ] && ok "a missing path exits 2" || bad "a missing path exits 2" "rc=$rc"

# Names git quotes or pads: a space (git appends a tab to the +++ line), a quote, a tab, a newline. Each keeps its line number and
# prints in git's escapes, unquoted, in both modes; a newline in a path-mode name no longer shifts the rows after it.
Q="$T/names"; mkdir -p "$Q/sub"
q() { git -C "$Q" -c user.email=t@t -c user.name=t "$@" >/dev/null 2>&1; }
q init -q; q commit -q --allow-empty -m base
printf 'x\nk=%s\n' "$TOK" > "$Q/a b.txt"; printf 'k=%s\n' "$TOK" > "$Q/q\"uo.txt"
printf 'k=%s\n' "$TOK" > "$Q/$(printf 't\tab.txt')"; printf 'k=%s\n' "$TOK" > "$Q/nl
x.txt"; printf 'y\nk=%s\n' "$TOK" > "$Q/z.txt"
q add -A; q commit -qm names
want=$(printf '%s\n' 'a b.txt:2' 'nl\nx.txt:1' 'q\"uo.txt:1' 't\tab.txt:1' 'z.txt:2')
out=$(cd "$Q" && bash "$SCRIPT" HEAD~1..HEAD 2>/dev/null | sed 's/ an AWS access key ID.*//' | LC_ALL=C sort)
[ "$out" = "$want" ] && ok "a range names a padded or quoted file by file:line, without git's quotes or b/" \
  || bad "a range names a padded or quoted file by file:line, without git's quotes or b/" "$(printf '%s' "$out" | tr '\n' '|')"
out=$(cd "$Q" && bash "$SCRIPT" . 2>/dev/null | sed 's/ an AWS access key ID.*//' | sed 's#^\./##' | LC_ALL=C sort)
[ "$out" = "$want" ] && ok "path mode keeps one record per name holding a tab or newline, escaped as git would" \
  || bad "path mode keeps one record per name holding a tab or newline, escaped as git would" "$(printf '%s' "$out" | tr '\n' '|')"

# --cached reads what is staged, not the working tree, and works from a subdirectory.
printf 'clean\n' > "$Q/sub/s.txt"; q add -A; q commit -qm sub
printf 'k=%s\n' "$TOK" >> "$Q/sub/s.txt"; q add sub/s.txt; printf 'clean\n' > "$Q/sub/s.txt"
out=$(cd "$Q/sub" && bash "$SCRIPT" --cached 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "sub/s.txt:2 an AWS access key ID (AKIA****, 20 chars)" ] \
  && ok "--cached scans the staged added lines from a subdirectory, not the working tree" \
  || bad "--cached scans the staged added lines from a subdirectory, not the working tree" "rc=$rc out=${out:-<none>}"
q commit -qm staged
out=$(cd "$Q" && bash "$SCRIPT" --cached 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "--cached with nothing staged exits 0, silent" || bad "--cached with nothing staged exits 0, silent" "rc=$rc out=$out"
out=$(cd "$T" && bash "$SCRIPT" --cached 2>/dev/null); rc=$?
[ "$rc" -eq 2 ] && ok "--cached outside a repository exits 2" || bad "--cached outside a repository exits 2" "rc=$rc out=$out"

# --tracked reads what `commit -a` records: unstaged tracked lines, not untracked files; an unborn HEAD diffs against the empty tree.
printf 'k=%s\n' "$TOK" >> "$Q/z.txt"; printf 'k=%s\n' "$TOK" > "$Q/untracked.txt"
out=$(cd "$Q" && bash "$SCRIPT" --tracked 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "z.txt:3 an AWS access key ID (AKIA****, 20 chars)" ] \
  && ok "--tracked reads an unstaged tracked line, not an untracked file" || bad "--tracked reads an unstaged tracked line, not an untracked file" "rc=$rc out=${out:-<none>}"
U="$T/unborn"; git init -q "$U"; printf 'k=%s\n' "$TOK" > "$U/n.txt"; git -C "$U" add n.txt
out=$(cd "$U" && bash "$SCRIPT" --tracked 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "n.txt:1 an AWS access key ID (AKIA****, 20 chars)" ] \
  && ok "--tracked on an unborn HEAD reads the index's files" || bad "--tracked on an unborn HEAD reads the index's files" "rc=$rc out=${out:-<none>}"
out=$(cd "$Q" && bash "$SCRIPT" --tracked extra 2>&1); rc=$?
[ "$rc" -eq 2 ] && ok "--tracked with another argument exits 2" || bad "--tracked with another argument exits 2" "rc=$rc out=$out"

# --outgoing reads each commit a push sends, so a secret a later outgoing commit removed is still found; a pushed one is not.
O="$T/out"; git init -q --bare "$T/remote.git"; git init -q -b main "$O"
o() { git -C "$O" -c user.email=t@t -c user.name=t "$@" >/dev/null 2>&1; }
printf 'base\n' > "$O/a.txt"; o add -A; o commit -qm base; o remote add origin "$T/remote.git"; o push -q -u origin main
printf 'x\nk=%s\n' "$TOK" > "$O/s.txt"; o add s.txt; o commit -qm secret; printf 'x\n' > "$O/s.txt"; o commit -qam scrub
want="$(git -C "$O" rev-parse --short HEAD~1):s.txt:2 an AWS access key ID (AKIA****, 20 chars)"
out=$(cd "$O" && bash "$SCRIPT" --outgoing 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "$want" ] && ok "--outgoing names commit:file:line for a secret a later outgoing commit removed" \
  || bad "--outgoing names commit:file:line for a secret a later outgoing commit removed" "rc=$rc out=${out:-<none>}"
out=$(cd "$O" && bash "$SCRIPT" --outgoing HEAD 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "$want" ] && ok "--outgoing <rev> reads the same commits" || bad "--outgoing <rev> reads the same commits" "rc=$rc out=${out:-<none>}"
o push -q
out=$(cd "$O" && bash "$SCRIPT" --outgoing 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "--outgoing after the push exits 0, silent" || bad "--outgoing after the push exits 0, silent" "rc=$rc out=$out"
out=$(cd "$O" && bash "$SCRIPT" --outgoing --output=x 2>&1); rc=$?
[ "$rc" -eq 2 ] && [ ! -e "$O/x" ] && ok "--outgoing refuses a -led revision, exit 2" || bad "--outgoing refuses a -led revision, exit 2" "rc=$rc out=$out"

# Under this script's LC_ALL=C the service_role row took 4 s on 5 MB of JWTs whose payloads differ in length, other rows 0.1 s; a 9.4 MB commit took 7.2 s of the hook's 10.
jwts() { # jwts <files> <bytes each>: jwt0.txt and on, each line a random token of that shape
  awk -v files="$1" -v size="$2" '
    function r(n,  s) { s = ""; while (length(s) < n) { x = x * 16807 % 2147483647; s = s substr("ABCDEFHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_", int(x / 65536) % 63 + 1, 1) } return s }
    BEGIN { x = 7; for (f = 0; f < files; f++) for (n = 0; n < size; n += length(l) + 1) { l = "eyJ" r(33) ".eyJ" r(50 + int(x / 65536) % 146) "." r(43); print l > ("jwt" f ".txt") } }'
}
J="$T/jwts"; mkdir -p "$J"; (cd "$J" && jwts 1 3000000)
row_ms() { # row_ms <label>: the milliseconds a scan of that file takes with only this row in patterns.tsv
  local t TIMEFORMAT=%R
  grep "^secret$(printf '\t')$1$(printf '\t')" "$PAT" > "$C/hooks/patterns.tsv"
  t=$( { time (cd "$J" && bash "$C/scripts/scan-range.sh" jwt0.txt >/dev/null 2>&1); } 2>&1 ); printf '%s' "$((10#${t/[.,]/}))"
}
role=$(row_ms "a Supabase service_role key"); other=$(row_ms "a GitHub token")
[ "$role" -lt $((4 * other + 300)) ] && ok "the service_role row costs no more than another on 3 MB of JWTs" \
  || bad "the service_role row costs no more than another on 3 MB of JWTs" "$role ms against $other ms"
printf 'caf\351 \377\376\nk=%s\n' "$TOK" > "$J/latin1.txt"
out=$(cd "$J" && bash "$SCRIPT" latin1.txt 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "latin1.txt:2 an AWS access key ID (AKIA****, 20 chars)" ] \
  && ok "still: bytes that are no UTF-8 hide no key on another line" || bad "still: bytes that are no UTF-8 hide no key on another line" "rc=$rc out=${out:-<none>}"

K="$T/keys"; mkdir -p "$K/tests"; git -C "$K" init -q
PH="-----BEGIN RSA PRIVATE ""KEY-----"; PE='-----END RSA PRIVATE KEY-----'; R64='Kq7Zt9Wm2Rp4Lx8Vn3Bc6Yd5Hf1Jg0TsKq7Zt9Wm2Rp4Lx8Vn3Bc6Yd5Hf1Jg0Ts'
printf 'const key = "%s\\n%s\\n%s";\n' "$PH" "$(printf 'A%.0s' {1..200})" "$PE" > "$K/tests/auth.test.ts"
printf '%s\n%s\n%s\n%s\n' "$PH" "$R64" "$R64" "$PE" > "$K/tests/real.test.ts"
git -C "$K" add -A
out=$(cd "$K" && bash "$SCRIPT" --cached 2>/dev/null); rc=$?
[ "$rc" -eq 1 ] && [ "$out" = "tests/real.test.ts:1 a private key block (----****, 31 chars)" ] \
  && ok "a test file's bodiless fixture key passes, a real body in one still matches" \
  || bad "a test file's bodiless fixture key passes, a real body in one still matches" "rc=$rc out=${out:-<none>}"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
