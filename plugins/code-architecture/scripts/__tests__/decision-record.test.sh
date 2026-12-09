#!/usr/bin/env bash
# Runs the step-1 line of skills/plan-before-code/SKILL.md § Decision records, from that file, in scratch repos: it prints the absolute path of .adr-dir's directory, else of
#   the first of docs/adr, docs/decisions, doc/adr, adr that exists, else "none <absolute root>"; exits 0; finds the root from a subdirectory; leaves the cwd. Also: system-architect's cited section exists.
#   Misses whether a session runs the line, judges a boundary move, or asks before writing (all recorded), and records kept anywhere else.
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/__tests__/decision-record.test.sh
set -u
plugin="$(cd "$(dirname "$0")/../.." && pwd)"
skill="$plugin/skills/plan-before-code/SKILL.md"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "want [$2], got [$3]"; fi; }
phys() { [ -d "$1" ] && (cd "$1" && pwd -P); }
none_at() { # label root output -> PASS when the output is "none" and the absolute path of that root
  case "$3" in "none /"*) check "$1" "$(phys "$2")" "$(phys "${3#none }")" ;; *) bad "$1" "want [none <absolute path to $2>], got [$3]" ;; esac
}
at_dir() { # label repo-relative-dir output -> PASS when the output is an absolute path naming that directory
  case "$3" in /*) check "$1" "$(phys "$2")" "$(phys "$3")" ;; *) bad "$1" "want an absolute path to $2, got [$3]" ;; esac
}

line=$(grep -m1 -F 'docs/adr docs/decisions doc/adr adr' "$skill" | sed 's/^[[:space:]]*//')
[ -n "$line" ] || { echo "FAIL  skills/plan-before-code/SKILL.md carries no decision-record directory line"; exit 1; }
grep -q '^## Decision records' "$skill" && grep -qF 'plan-before-code/SKILL.md` § Decision' "$plugin/agents/system-architect.md" \
  && ok "system-architect cites plan-before-code § Decision records, and the section exists" \
  || bad "system-architect cites plan-before-code § Decision records, and the section exists" "the citation or the heading is missing"
has_git=0; command -v git >/dev/null 2>&1 && has_git=1
repo() { # repo <name> <dir>... -> a scratch repo holding those directories; prints its path
  local r="$T/$1"; shift; mkdir -p "$r"
  [ "$has_git" = 0 ] || (cd "$r" && git init -q)
  for d in "$@"; do mkdir -p "$r/$d"; done
  printf '%s\n' "$r"
}
run_in() { (cd "$1" && bash -c "$line"); }

r=$(repo adr docs/adr); out=$(run_in "$r"); rc=$?
at_dir "a repo with docs/adr/ gets its absolute path" "$r/docs/adr" "$out"; check "the line exits 0 when it finds one" 0 "$rc"
r=$(repo decisions docs/decisions); at_dir "a repo with docs/decisions/ gets its absolute path" "$r/docs/decisions" "$(run_in "$r")"
r=$(repo neither src docs); out=$(run_in "$r"); rc=$?
none_at "a repo with neither prints none and its root" "$r" "$out"; check "the line exits 0 when it finds none" 0 "$rc"
[ ! -e "$r/docs/adr" ] && [ ! -e "$r/docs/decisions" ] && [ ! -e "$r/adr" ] && ok "a repo with neither gets no directory made" || bad "a repo with neither gets no directory made" "one was created"
r=$(repo both docs/adr docs/decisions); at_dir "a repo with both gets docs/adr, the first in the order" "$r/docs/adr" "$(run_in "$r")"
r=$(repo docadr doc/adr); at_dir "adr-tools' default doc/adr is found" "$r/doc/adr" "$(run_in "$r")"
r=$(repo bare adr); at_dir "a top-level adr/ is found" "$r/adr" "$(run_in "$r")"
r=$(repo adrdir docs/adr architecture/decisions); printf 'architecture/decisions\n' > "$r/.adr-dir"
at_dir ".adr-dir's directory wins over docs/adr" "$r/architecture/decisions" "$(run_in "$r")"
r=$(repo adrdirgone docs/decisions); printf 'gone/records\n' > "$r/.adr-dir"
at_dir ".adr-dir naming a missing directory falls through to the list" "$r/docs/decisions" "$(run_in "$r")"
r=$(repo adrdirabs docs/adr); mkdir -p "$T/shared records"; printf '%s\n' "$T/shared records" > "$r/.adr-dir"
at_dir ".adr-dir holding an absolute path with a space is used as it is" "$T/shared records" "$(run_in "$r")"
r=$(repo afile docs); printf 'x\n' > "$r/docs/adr"
none_at "a file named docs/adr is not a records directory" "$r" "$(run_in "$r")"
if [ "$has_git" = 1 ]; then
  r=$(repo sub docs/adr src/billing)
  at_dir "run from a subdirectory, the line prints the root's records directory" "$r/docs/adr" "$(run_in "$r/src/billing")"
  r=$(repo subnone src/billing)
  none_at "run from a subdirectory of a repo keeping none, the line prints the root, not the subdirectory" "$r" "$(run_in "$r/src/billing")"
  r=$(repo sub docs/adr src/billing)
  check "the line leaves the caller's directory where it was" "$r/src/billing" "$(cd "$r/src/billing" && bash -c "$line >/dev/null; pwd -P" | sed "s#^$(cd "$T" && pwd -P)#$T#")"
  r=$(repo "with space" docs/decisions src)
  at_dir "a repo path holding a space is printed whole" "$r/docs/decisions" "$(run_in "$r/src")"
else
  echo "skip: git is absent, so the subdirectory cases did not run"
fi
r="$T/nogit"; mkdir -p "$r/docs/decisions"
at_dir "outside a git repo the current directory is the root" "$r/docs/decisions" "$(cd "$r" && GIT_CEILING_DIRECTORIES="$T" bash -c "$line")"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
