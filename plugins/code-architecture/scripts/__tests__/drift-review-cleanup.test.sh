#!/usr/bin/env bash
# Runs the reservation and delete lines skills/drift-review/SKILL.md gives the independent path, from that file, in scratch repos: the reservation works at the root from any
#   subdirectory, prints an absolute path of its own per run (two at one HEAD differ), writes the .gitignore once, sweeps its diff-* files a day old or older and keeps younger ones,
#   other names and symlinks; the delete takes that one file; command-guard asks about neither. Misses whether a session runs them (recorded) and odd clocks or filesystems.
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/__tests__/drift-review-cleanup.test.sh
set -u
skill="$(cd "$(dirname "$0")/../.." && pwd)/skills/drift-review/SKILL.md"
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

reserve=$(grep -m1 -F 'mktemp "$PWD/$rv/diff-' "$skill" | sed 's/^[[:space:]]*//')
ph='<the path the reservation printed>'
del=$(grep -m1 -F "rm -f -- '$ph'" "$skill" | sed 's/^[[:space:]]*//')
[ -n "$reserve" ] || { echo "FAIL  skills/drift-review/SKILL.md carries no reservation line"; exit 1; }
[ -n "$del" ] || { echo "FAIL  skills/drift-review/SKILL.md carries no line deleting the reserved file"; exit 1; }
aged() { # hours file... -> set each file's mtime that many hours back (GNU date, else BSD)
  local h=$1 e s; shift
  e=$(( $(date +%s) - h * 3600 ))
  s=$(date -d "@$e" +%Y%m%d%H%M.%S 2>/dev/null || date -r "$e" +%Y%m%d%H%M.%S)
  touch -h -t "$s" "$@"
}
repo() { mkdir -p "$1" && (cd "$1" && git init -q && git -c user.name=harness -c user.email=harness@example.invalid -c commit.gpgsign=false commit -q --allow-empty -m init) && (cd "$1" && pwd -P); }
reserve_in() { (cd "$1" && bash -c "$reserve") 2>&1; }
delete_in() { (cd "$1" && bash -c "${del/"$ph"/$2}") 2>&1; }

p=$(repo "$T/with space/project"); a="$p/.cc-artifacts/code-architecture"; rv="$a/rv"; short=$(cd "$p" && git rev-parse --short HEAD)
mkdir -p "$p/src/billing"
out=$(reserve_in "$p/src/billing"); rc=$?
case "$out" in "$rv/diff-$short."??????) ok "from a subdirectory the reservation prints an absolute path under the root's rv/" ;;
  *) bad "from a subdirectory the reservation prints an absolute path under the root's rv/" "rc=$rc out=$out" ;; esac
[ "$rc" -eq 0 ] && [ -f "$out" ] && [ ! -s "$out" ] && ok "the reserved file exists, empty, and the line exits 0" || bad "the reserved file exists, empty, and the line exits 0" "rc=$rc"
[ ! -e "$p/src/billing/.cc-artifacts" ] && ok "nothing is made under the subdirectory" || bad "nothing is made under the subdirectory" "src/billing/.cc-artifacts exists"
[ "$(cat "$a/.gitignore" 2>/dev/null)" = '*' ] && ok "the .gitignore beside rv/ holds *" || bad "the .gitignore beside rv/ holds *" "$(cat "$a/.gitignore" 2>&1)"
first=$out; second=$(reserve_in "$p")
[ -f "$second" ] && [ "$second" != "$first" ] && ok "two reservations at one HEAD get two files" || bad "two reservations at one HEAD get two files" "[$first] [$second]"

printf 'keep\n' > "$a/.gitignore"
for f in diff-1111111.patch diff-2222222.Ab12Cd diff-3333333.Xy34Zq diff-4444444.patch notes.md arch-1111111.md; do printf 'x\n' > "$rv/$f"; done
printf 'x\n' > "$T/outside"; ln -s "$T/outside" "$rv/diff-5555555.patch"
aged 72 "$rv/diff-1111111.patch" "$rv/notes.md" "$rv/arch-1111111.md" "$a/.gitignore" "$T/outside" "$rv/diff-5555555.patch"
aged 25 "$rv/diff-2222222.Ab12Cd"; aged 23 "$rv/diff-3333333.Xy34Zq"
third=$(reserve_in "$p"); rc=$?
[ "$rc" -eq 0 ] && [ -f "$third" ] && ok "a reservation in a full rv/ exits 0 and prints its file" || bad "a reservation in a full rv/ exits 0 and prints its file" "rc=$rc out=$third"
[ ! -e "$rv/diff-1111111.patch" ] && ok "an older version's 3-day-old diff-<sha>.patch is swept" || bad "an older version's 3-day-old diff-<sha>.patch is swept" "still there"
[ ! -e "$rv/diff-2222222.Ab12Cd" ] && ok "a 25-hour-old reservation, an interrupted run's, is swept" || bad "a 25-hour-old reservation, an interrupted run's, is swept" "still there"
[ -f "$rv/diff-3333333.Xy34Zq" ] && ok "a 23-hour-old reservation, maybe another session's live review, stays" || bad "a 23-hour-old reservation, maybe another session's live review, stays" "removed"
[ -f "$rv/diff-4444444.patch" ] && [ -f "$first" ] && [ -f "$second" ] && ok "fresh files stay" || bad "fresh files stay" "one was removed"
[ -f "$rv/notes.md" ] && [ -f "$rv/arch-1111111.md" ] && ok "files of other names in rv/ are never swept" || bad "files of other names in rv/ are never swept" "one was removed"
[ "$(cat "$a/.gitignore")" = keep ] && ok "an existing .gitignore is neither swept nor rewritten" || bad "an existing .gitignore is neither swept nor rewritten" "$(cat "$a/.gitignore" 2>&1)"
[ -L "$rv/diff-5555555.patch" ] && [ -f "$T/outside" ] && ok "a symlink in rv/ and the file it names are kept" || bad "a symlink in rv/ and the file it names are kept" "removed"

out=$(delete_in "$p/src/billing" "$first"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && [ ! -e "$first" ] && ok "the delete removes this run's file by its absolute path, from a subdirectory, silently" || bad "the delete removes this run's file by its absolute path, from a subdirectory, silently" "rc=$rc out=$out"
[ -f "$second" ] && [ -f "$rv/diff-3333333.Xy34Zq" ] && [ -f "$rv/notes.md" ] && ok "the delete leaves the other reservation at the same HEAD and other files" || bad "the delete leaves the other reservation at the same HEAD and other files" "one was removed"
out=$(delete_in "$p" "$first"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "a second delete of a gone file exits 0, silently" || bad "a second delete of a gone file exits 0, silently" "rc=$rc out=$out"

i=$(repo "$T/interrupted"); left=$(reserve_in "$i"); aged 30 "$left"
mine=$(reserve_in "$i"); delete_in "$i" "$mine" >/dev/null
[ -z "$(ls -A "$i/.cc-artifacts/code-architecture/rv")" ] && ok "an interrupted run's file is gone after the next run's reservation and delete" || bad "an interrupted run's file is gone after the next run's reservation and delete" "left: $(ls -A "$i/.cc-artifacts/code-architecture/rv" | tr '\n' ' ')"

l=$(repo "$T/linked"); mkdir -p "$l/.cc-artifacts/code-architecture" "$T/elsewhere"
printf 'x\n' > "$T/elsewhere/diff-8888888.patch"; aged 72 "$T/elsewhere/diff-8888888.patch"
ln -s "$T/elsewhere" "$l/.cc-artifacts/code-architecture/rv"
reserve_in "$l" >/dev/null
[ -f "$T/elsewhere/diff-8888888.patch" ] && ok "an rv/ that is a symlink is not swept through" || bad "an rv/ that is a symlink is not swept through" "the file it points into was removed"

dg="$(cd "$(dirname "$0")/../../.." && pwd)/command-guard/hooks/destructive-guard.sh"
if [ -f "$dg" ] && command -v jq >/dev/null 2>&1; then
  gd=$(repo "$T/guarded")
  guard() { jq -cn --arg c "$1" --arg d "$gd" '{session_id:"dr",transcript_path:"/nowhere/dr.jsonl",cwd:$d,tool_name:"Bash",tool_input:{command:$c}}' \
    | env -u CLAUDE_DESTRUCTIVE_GUARD -u CLAUDE_PLUGIN_OPTION_CLAUDE_DESTRUCTIVE_GUARD bash "$dg" 2>/dev/null; }
  out=$(guard "$(printf '%s\n' "$reserve" | sed 's/-exec rm -f -- {} +/-delete/')")
  case "$out" in *permissionDecision*) ok "control: the guard asks about the same reservation written with -delete" ;;
    *) bad "control: the guard asks about the same reservation written with -delete" "${out:-<silent>}" ;; esac
  for c in "$reserve" "${del/"$ph"/$gd/.cc-artifacts/code-architecture/rv/diff-abc1234.Q1w2E3}"; do
    out=$(guard "$c")
    case "$out" in *permissionDecision*) bad "command-guard's destructive-guard lets [$c] run unasked" "$out" ;;
      *) ok "command-guard's destructive-guard lets [$c] run unasked" ;; esac
  done
else
  echo "skip: command-guard's destructive-guard.sh or jq is absent, so the guard cases did not run"
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
