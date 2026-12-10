#!/usr/bin/env bash
# rv-sweep.test.sh — runs the rv/ sweep line commands/review.md has the review run before it writes a patch, in scratch dirs: its own
#   diff-*.patch and arch-*.md files 14 days old go, younger ones, other names, symlinks and a symlinked rv/ stay, no rv/ exits 0, run from a subdirectory it clears the root's rv/, outside a work tree it removes nothing and fails.
#   Also feeds the line to command-guard's destructive-guard when that plugin sits beside this one: it must not ask. Misses whether a
#   review session runs the line at all (agent-graded) and clocks or filesystems that report odd mtimes.
# Why, limits, history: rationale/derivations/plugin-code-review.md § plugins/code-review/scripts/__tests__/rv-sweep.test.sh
set -u
review="$(cd "$(dirname "$0")/../.." && pwd)/commands/review.md"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

sweep=$(grep -m1 -F 'find .cc-artifacts/code-review/rv' "$review")
[ -n "$sweep" ] || { echo "FAIL  commands/review.md carries no rv/ sweep line"; exit 1; }
aged() { # hours file... -> set each file's mtime that many hours back (GNU date, else BSD)
  local h=$1 e s; shift
  e=$(( $(date +%s) - h * 3600 ))
  s=$(date -d "@$e" +%Y%m%d%H%M.%S 2>/dev/null || date -r "$e" +%Y%m%d%H%M.%S)
  touch -h -t "$s" "$@"
}
sweep_in() { (cd "$1" && GIT_CEILING_DIRECTORIES="$T" bash -c "$sweep") 2>&1; }

p="$T/project"; rv="$p/.cc-artifacts/code-review/rv"; mkdir -p "$rv" "$T/outside"; (cd "$p" && git init -q)
printf '*\n' > "$p/.cc-artifacts/code-review/.gitignore"
for f in arch-1111111.md arch-2222222.md arch-3333333.md diff-1111111.patch diff-2222222.patch notes.md; do printf 'x\n' > "$rv/$f"; done
printf 'x\n' > "$T/outside/arch-4444444.md"; ln -s "$T/outside/arch-4444444.md" "$rv/arch-4444444.md"
aged 720 "$rv/arch-1111111.md" "$rv/diff-1111111.patch" "$rv/notes.md" "$p/.cc-artifacts/code-review/.gitignore" "$T/outside/arch-4444444.md"
aged 324 "$rv/arch-3333333.md"; printf 'x\n' > "$rv/arch-7777777.md"; aged 348 "$rv/arch-7777777.md"
aged 720 "$rv/arch-4444444.md"
out=$(sweep_in "$p"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "the sweep exits 0 and prints nothing" || bad "the sweep exits 0 and prints nothing" "rc=$rc out=$out"
[ ! -e "$rv/arch-1111111.md" ] && ok "a 30-day-old arch-<tip>.md is swept" || bad "a 30-day-old arch-<tip>.md is swept" "still there"
[ ! -e "$rv/diff-1111111.patch" ] && ok "a 30-day-old diff-<sha>.patch is swept" || bad "a 30-day-old diff-<sha>.patch is swept" "still there"
[ -f "$rv/arch-2222222.md" ] && [ -f "$rv/diff-2222222.patch" ] && ok "fresh files are kept" || bad "fresh files are kept" "one was removed"
[ -f "$rv/arch-3333333.md" ] && ok "a file 13.5 days old stays" || bad "a file 13.5 days old stays" "removed"
[ ! -e "$rv/arch-7777777.md" ] && ok "a file 14.5 days old is swept" || bad "a file 14.5 days old is swept" "still there"
[ -f "$rv/notes.md" ] && ok "a file of another name in rv/ is never swept" || bad "a file of another name in rv/ is never swept" "removed"
[ -f "$p/.cc-artifacts/code-review/.gitignore" ] && ok "the .gitignore beside rv/ is never swept" || bad "the .gitignore beside rv/ is never swept" "removed"
[ -L "$rv/arch-4444444.md" ] && [ -f "$T/outside/arch-4444444.md" ] && ok "a symlink in rv/ and the file it names are kept" || bad "a symlink in rv/ and the file it names are kept" "removed"

fresh="$T/fresh"; mkdir -p "$fresh/.cc-artifacts/code-review/rv"; (cd "$fresh" && git init -q)
printf 'x\n' > "$fresh/.cc-artifacts/code-review/rv/arch-5555555.md"; printf 'x\n' > "$fresh/.cc-artifacts/code-review/rv/diff-5555555.patch"
out=$(sweep_in "$fresh"); rc=$?
[ "$rc" -eq 0 ] && [ "$(ls "$fresh/.cc-artifacts/code-review/rv" | wc -l | tr -d ' ')" = 2 ] \
  && ok "an rv/ holding only fresh files keeps them all" || bad "an rv/ holding only fresh files keeps them all" "rc=$rc out=$out"

none="$T/none"; mkdir -p "$none"; (cd "$none" && git init -q)
out=$(sweep_in "$none"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && [ ! -e "$none/.cc-artifacts" ] \
  && ok "no .cc-artifacts/code-review at all: exit 0, nothing printed or made" || bad "no .cc-artifacts/code-review at all: exit 0, nothing printed or made" "rc=$rc out=$out"

lnk="$T/linked"; mkdir -p "$lnk/.cc-artifacts/code-review" "$T/elsewhere"; (cd "$lnk" && git init -q)
printf 'x\n' > "$T/elsewhere/arch-6666666.md"; aged 720 "$T/elsewhere/arch-6666666.md"
ln -s "$T/elsewhere" "$lnk/.cc-artifacts/code-review/rv"
sweep_in "$lnk" >/dev/null
[ -f "$T/elsewhere/arch-6666666.md" ] && ok "an rv/ that is a symlink is not followed" || bad "an rv/ that is a symlink is not followed" "the file it points into was removed"

# Run from a subdirectory, the sweep still clears the repository root's rv/, where the review writes its patch.
sd="$T/subdir"; mkdir -p "$sd/.cc-artifacts/code-review/rv" "$sd/src/deep"; (cd "$sd" && git init -q)
printf 'x\n' > "$sd/.cc-artifacts/code-review/rv/arch-9999999.md"; printf 'x\n' > "$sd/.cc-artifacts/code-review/rv/diff-9999999.patch"
aged 720 "$sd/.cc-artifacts/code-review/rv/arch-9999999.md"
out=$(sweep_in "$sd/src/deep"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && [ ! -e "$sd/.cc-artifacts/code-review/rv/arch-9999999.md" ] && [ -f "$sd/.cc-artifacts/code-review/rv/diff-9999999.patch" ] \
  && ok "run from a subdirectory, the sweep clears the repository root's rv/" || bad "run from a subdirectory, the sweep clears the repository root's rv/" "rc=$rc out=$out"
[ ! -e "$sd/src/deep/.cc-artifacts" ] && ok "and makes nothing in the subdirectory" || bad "and makes nothing in the subdirectory" "created"

# Outside a work tree there is no root to resolve: nothing is removed, and git's error is the output.
og="$T/nogit"; mkdir -p "$og/.cc-artifacts/code-review/rv"
printf 'x\n' > "$og/.cc-artifacts/code-review/rv/arch-1212121.md"; aged 720 "$og/.cc-artifacts/code-review/rv/arch-1212121.md"
out=$(sweep_in "$og"); rc=$?
[ "$rc" -ne 0 ] && [ -f "$og/.cc-artifacts/code-review/rv/arch-1212121.md" ] && case "$out" in *'not a git repository'*) true ;; *) false ;; esac \
  && ok "outside a work tree the sweep fails with git's error and removes nothing" || bad "outside a work tree the sweep fails with git's error and removes nothing" "rc=$rc out=$out"

dg="$(cd "$(dirname "$0")/../../.." && pwd)/command-guard/hooks/destructive-guard.sh"
if [ -f "$dg" ] && command -v jq >/dev/null 2>&1; then
  g="$T/guarded"; mkdir -p "$g/.cc-artifacts/code-review/rv"; (cd "$g" && git init -q)
  printf 'x\n' > "$g/.cc-artifacts/code-review/rv/arch-8888888.md"
  guard() { jq -cn --arg c "$1" --arg d "$g" '{session_id:"rv",transcript_path:"/nowhere/rv.jsonl",cwd:$d,tool_name:"Bash",tool_input:{command:$c}}' \
    | env -u CLAUDE_DESTRUCTIVE_GUARD -u CLAUDE_PLUGIN_OPTION_CLAUDE_DESTRUCTIVE_GUARD bash "$dg" 2>/dev/null; }
  out=$(guard "${sweep/-exec rm -f -- \{\} +/-delete}")
  case "$out" in *permissionDecision*) ok "control: the guard asks about the same sweep written with -delete" ;;
    *) bad "control: the guard asks about the same sweep written with -delete" "${out:-<silent>}" ;; esac
  out=$(guard "$sweep")
  case "$out" in *permissionDecision*) bad "command-guard's destructive-guard lets the sweep run unasked" "$out" ;;
    *) ok "command-guard's destructive-guard lets the sweep run unasked" ;; esac
else
  echo "skip: command-guard's destructive-guard.sh or jq is absent, so the guard case did not run"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
