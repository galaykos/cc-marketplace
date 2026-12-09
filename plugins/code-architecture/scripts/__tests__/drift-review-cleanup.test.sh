#!/usr/bin/env bash
# Runs the two patch-cleanup lines skills/drift-review/SKILL.md gives the independent path, from that file, in scratch dirs: the sweep takes its own diff-*.patch a day old
#   or older (an interrupted run's), keeps younger ones, other names, symlinks and a symlinked rv/; the delete takes this run's patch only; command-guard asks about neither.
#   Misses whether a session runs either line (recorded), a reviewer still reading a patch a day old, and clocks or filesystems that report odd mtimes.
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/__tests__/drift-review-cleanup.test.sh
set -u
skill="$(cd "$(dirname "$0")/../.." && pwd)/skills/drift-review/SKILL.md"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

sweep=$(grep -m1 -F 'find .cc-artifacts/code-architecture/rv' "$skill" | sed 's/^[[:space:]]*//')
del=$(grep -m1 -F 'rm -f -- .cc-artifacts/code-architecture/rv/diff-<short HEAD>.patch' "$skill" | sed 's/^[[:space:]]*//')
[ -n "$sweep" ] || { echo "FAIL  skills/drift-review/SKILL.md carries no rv/ sweep line"; exit 1; }
[ -n "$del" ] || { echo "FAIL  skills/drift-review/SKILL.md carries no line deleting the run's own patch"; exit 1; }
aged() { # hours file... -> set each file's mtime that many hours back (GNU date, else BSD)
  local h=$1 e s; shift
  e=$(( $(date +%s) - h * 3600 ))
  s=$(date -d "@$e" +%Y%m%d%H%M.%S 2>/dev/null || date -r "$e" +%Y%m%d%H%M.%S)
  touch -h -t "$s" "$@"
}
run_in() { (cd "$1" && bash -c "$2") 2>&1; }
del_for() { printf '%s\n' "$del" | sed "s/<short HEAD>/$1/"; }

p="$T/project"; a="$p/.cc-artifacts/code-architecture"; rv="$a/rv"; mkdir -p "$rv" "$T/outside"
printf '*\n' > "$a/.gitignore"
for f in diff-1111111.patch diff-2222222.patch diff-3333333.patch diff-4444444.patch notes.md arch-1111111.md; do printf 'x\n' > "$rv/$f"; done
printf 'x\n' > "$T/outside/diff-5555555.patch"; ln -s "$T/outside/diff-5555555.patch" "$rv/diff-5555555.patch"
aged 72 "$rv/diff-1111111.patch" "$rv/notes.md" "$rv/arch-1111111.md" "$a/.gitignore" "$T/outside/diff-5555555.patch" "$rv/diff-5555555.patch"
aged 25 "$rv/diff-2222222.patch"; aged 23 "$rv/diff-3333333.patch"
out=$(run_in "$p" "$sweep"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "the sweep exits 0 and prints nothing" || bad "the sweep exits 0 and prints nothing" "rc=$rc out=$out"
[ ! -e "$rv/diff-1111111.patch" ] && ok "a 3-day-old patch is swept" || bad "a 3-day-old patch is swept" "still there"
[ ! -e "$rv/diff-2222222.patch" ] && ok "a 25-hour-old patch, an interrupted run's, is swept" || bad "a 25-hour-old patch, an interrupted run's, is swept" "still there"
[ -f "$rv/diff-3333333.patch" ] && ok "a 23-hour-old patch, maybe another session's live review, stays" || bad "a 23-hour-old patch, maybe another session's live review, stays" "removed"
[ -f "$rv/diff-4444444.patch" ] && ok "a fresh patch stays" || bad "a fresh patch stays" "removed"
[ -f "$rv/notes.md" ] && [ -f "$rv/arch-1111111.md" ] && ok "files of other names in rv/ are never swept" || bad "files of other names in rv/ are never swept" "one was removed"
[ -f "$a/.gitignore" ] && ok "the .gitignore beside rv/ is never swept" || bad "the .gitignore beside rv/ is never swept" "removed"
[ -L "$rv/diff-5555555.patch" ] && [ -f "$T/outside/diff-5555555.patch" ] && ok "a symlink in rv/ and the file it names are kept" || bad "a symlink in rv/ and the file it names are kept" "removed"

out=$(run_in "$p" "$(del_for 4444444)"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && [ ! -e "$rv/diff-4444444.patch" ] && ok "the delete removes this run's patch, silently" || bad "the delete removes this run's patch, silently" "rc=$rc out=$out"
[ -f "$rv/diff-3333333.patch" ] && [ -f "$rv/notes.md" ] && [ -f "$a/.gitignore" ] && ok "the delete leaves another run's patch, other names and the .gitignore" || bad "the delete leaves another run's patch, other names and the .gitignore" "one was removed"
out=$(run_in "$p" "$(del_for 4444444)"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "a second delete of a gone patch exits 0, silently" || bad "a second delete of a gone patch exits 0, silently" "rc=$rc out=$out"

i="$T/interrupted"; irv="$i/.cc-artifacts/code-architecture/rv"; mkdir -p "$irv"
printf 'x\n' > "$irv/diff-6666666.patch"; aged 30 "$irv/diff-6666666.patch"
run_in "$i" "$sweep" >/dev/null; printf 'x\n' > "$irv/diff-7777777.patch"; run_in "$i" "$(del_for 7777777)" >/dev/null
[ -z "$(ls -A "$irv")" ] && ok "an interrupted run's patch is gone after the next run's sweep and delete" || bad "an interrupted run's patch is gone after the next run's sweep and delete" "left: $(ls -A "$irv" | tr '\n' ' ')"

none="$T/none"; mkdir -p "$none"
out=$(run_in "$none" "$sweep"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && [ ! -e "$none/.cc-artifacts" ] \
  && ok "no .cc-artifacts/code-architecture at all: exit 0, nothing printed or made" || bad "no .cc-artifacts/code-architecture at all: exit 0, nothing printed or made" "rc=$rc out=$out"

lnk="$T/linked"; mkdir -p "$lnk/.cc-artifacts/code-architecture" "$T/elsewhere"
printf 'x\n' > "$T/elsewhere/diff-8888888.patch"; aged 72 "$T/elsewhere/diff-8888888.patch"
ln -s "$T/elsewhere" "$lnk/.cc-artifacts/code-architecture/rv"
run_in "$lnk" "$sweep" >/dev/null
[ -f "$T/elsewhere/diff-8888888.patch" ] && ok "an rv/ that is a symlink is not followed" || bad "an rv/ that is a symlink is not followed" "the file it points into was removed"

dg="$(cd "$(dirname "$0")/../../.." && pwd)/command-guard/hooks/destructive-guard.sh"
if [ -f "$dg" ] && command -v jq >/dev/null 2>&1; then
  gd="$T/guarded"; mkdir -p "$gd/.cc-artifacts/code-architecture/rv"; (cd "$gd" && git init -q)
  guard() { jq -cn --arg c "$1" --arg d "$gd" '{session_id:"dr",transcript_path:"/nowhere/dr.jsonl",cwd:$d,tool_name:"Bash",tool_input:{command:$c}}' \
    | env -u CLAUDE_DESTRUCTIVE_GUARD -u CLAUDE_PLUGIN_OPTION_CLAUDE_DESTRUCTIVE_GUARD bash "$dg" 2>/dev/null; }
  out=$(guard "${sweep%-exec rm -f -- \{\} +}-delete")
  case "$out" in *permissionDecision*) ok "control: the guard asks about the same sweep written with -delete" ;;
    *) bad "control: the guard asks about the same sweep written with -delete" "${out:-<silent>}" ;; esac
  for c in "$sweep" "$(del_for abc1234)"; do
    out=$(guard "$c")
    case "$out" in *permissionDecision*) bad "command-guard's destructive-guard lets [$c] run unasked" "$out" ;;
      *) ok "command-guard's destructive-guard lets [$c] run unasked" ;; esac
  done
else
  echo "skip: command-guard's destructive-guard.sh or jq is absent, so the guard cases did not run"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
