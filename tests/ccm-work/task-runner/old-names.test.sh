#!/usr/bin/env bash
# Harness for old-names.sh and its table: each kind of entry, both spellings, what is not a name, and that every target in the table exists.
# Misses: an old command nobody put in the table; where the lines are printed is in register-run.test.sh and overseer's program.test.sh.
set -u
S="$(cd "$(dirname "$0")/.." && pwd)"
P="$(cd "$(dirname "$0")/../../../../.." && pwd)"
T=$(mktemp -d) || exit 2
trap 'rm -rf "${T:?}"' EXIT
pass=0; fail=0
eq() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); echo "PASS  $1"; else fail=$((fail + 1)); printf 'FAIL  %s\n      want [%s]\n      got  [%s]\n' "$1" "$2" "$3"; fi; }
names() { bash "$S/old-names.sh" "$@"; }

printf 'Run /task-runner:run on it, then `/task-runner:run` again.\n' > "$T/renamed.md"
eq "renamed: one line however often it is named" "/task-runner:run is now /ccm-work:run" "$(names "$T/renamed.md")"
printf 'First /testing:tdd.\n' > "$T/guide.md"
eq "guide: names the guide and the skill that holds it" "/testing:tdd is a guide now: tdd in ccm-work:testing-best-practices" "$(names "$T/guide.md")"
printf '(/all-plugins:install)\n' > "$T/gone.md"
eq "gone: says so" "/all-plugins:install is gone: there are only five plugins to install" "$(names "$T/gone.md")"
printf '<skill name="laravel:laravel-best-practices"/>\n' > "$T/skill.md"
eq "a skill stamp keeps its form" "laravel:laravel-best-practices is now ccm-code:laravel-best-practices" "$(names "$T/skill.md")"
eq "several files: every name once, in order of appearance" "4 /task-runner:run" "$(names "$T/renamed.md" "$T/guide.md" "$T/gone.md" "$T/skill.md" "$T/renamed.md" | awk 'NR == 1 { f = $1 } END { print NR, f }')"

printf 'Run /ccm-work:run. See https://testing:tdd/x, src/taskmaster:task, my-testing:tdd, testing:tdd:x and taskmaster: task.\n' > "$T/new.md"
eq "silent: new names, a URL, a path, a longer word" "" "$(names "$T/new.md")"
names "$T/none.md" > "$T/out" 2>&1; eq "a missing file: exit 0, no output" "0:" "$?:$(cat "$T/out")"
names > "$T/out" 2>&1; eq "no argument: exit 0, no output" "0:" "$?:$(cat "$T/out")"

before=$(cksum "$T/renamed.md"); names "$T/renamed.md" > /dev/null
eq "unchanged file" "$before" "$(cksum "$T/renamed.md")"

bad=""
while IFS="$(printf '\t')" read -r old kind to; do
  case "$old" in '#'*) continue ;; esac
  at=${to##* in }; dir="$P/${at%%:*}"; name=${at#*:}
  case "$kind" in
    gone) continue ;;
    command) [ -f "$dir/commands/$name.md" ] || [ -f "$dir/skills/$name/SKILL.md" ] || bad="$bad $old" ;;
    guide) [ -f "$dir/skills/$name/references/${to%% in *}/guide.md" ] || bad="$bad $old" ;;
    *) bad="$bad $old($kind)" ;;
  esac
done < "$S/old-names.tsv"
eq "every target in the table exists" "" "$bad"
eq "the table is not empty" "yes" "$([ "$(grep -vc '^#' "$S/old-names.tsv")" -gt 100 ] && echo yes)"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
