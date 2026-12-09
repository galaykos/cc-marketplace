#!/usr/bin/env bash
# Runs the step-1 line of skills/plan-before-code/SKILL.md § Decision records, from that file, in scratch repos: it prints .adr-dir's directory, else the first of
#   docs/adr, docs/decisions, doc/adr, adr that exists, else nothing; exits 0; finds the root from a subdirectory; leaves the cwd. Also: the section agents/system-architect.md cites exists.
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
check "a repo with docs/adr/ gets docs/adr" docs/adr "$out"; check "the line exits 0 when it finds one" 0 "$rc"
r=$(repo decisions docs/decisions); check "a repo with docs/decisions/ gets docs/decisions" docs/decisions "$(run_in "$r")"
r=$(repo neither src docs); out=$(run_in "$r"); rc=$?
check "a repo with neither prints nothing" "" "$out"; check "the line exits 0 when it finds none" 0 "$rc"
[ ! -e "$r/docs/adr" ] && [ ! -e "$r/docs/decisions" ] && [ ! -e "$r/adr" ] && ok "a repo with neither gets no directory made" || bad "a repo with neither gets no directory made" "one was created"
r=$(repo both docs/adr docs/decisions); check "a repo with both gets docs/adr, the first in the order" docs/adr "$(run_in "$r")"
r=$(repo docadr doc/adr); check "adr-tools' default doc/adr is found" doc/adr "$(run_in "$r")"
r=$(repo bare adr); check "a top-level adr/ is found" adr "$(run_in "$r")"
r=$(repo adrdir docs/adr architecture/decisions); printf 'architecture/decisions\n' > "$r/.adr-dir"
check ".adr-dir's directory wins over docs/adr" architecture/decisions "$(run_in "$r")"
r=$(repo adrdirgone docs/decisions); printf 'gone/records\n' > "$r/.adr-dir"
check ".adr-dir naming a missing directory falls through to the list" docs/decisions "$(run_in "$r")"
r=$(repo afile docs); printf 'x\n' > "$r/docs/adr"
check "a file named docs/adr is not a records directory" "" "$(run_in "$r")"
if [ "$has_git" = 1 ]; then
  r=$(repo sub docs/adr src/billing)
  check "run from a subdirectory, the line looks at the repo root" docs/adr "$(run_in "$r/src/billing")"
  check "the line leaves the caller's directory where it was" "$r/src/billing" "$(cd "$r/src/billing" && bash -c "$line >/dev/null; pwd -P" | sed "s#^$(cd "$T" && pwd -P)#$T#")"
else
  echo "skip: git is absent, so the subdirectory cases did not run"
fi
r="$T/nogit"; mkdir -p "$r/docs/decisions"
check "outside a git repo the current directory is the root" docs/decisions "$(cd "$r" && GIT_CEILING_DIRECTORIES="$T" bash -c "$line")"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
