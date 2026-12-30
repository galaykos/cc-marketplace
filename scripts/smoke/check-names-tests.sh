#!/usr/bin/env bash
# check-names-tests.sh — plants one fault at a time in a scratch copy of plugins/ccm-* and holds check-names.py to that file, that line and that reason; the copy without a fault, and the places where an old name is allowed, stay silent.
# Misses: the ported rules nobody planted a fault for (a missing plugin-root or parts/ path, the size limits, the README's hook rows, a hook script that cannot run).
set -u
cd "$(dirname "$0")/../.." || exit 2
for tool in git python3; do command -v "$tool" >/dev/null 2>&1 || { echo "FAIL: $tool not on PATH"; exit 1; }; done

T=$(mktemp -d) || exit 2
trap 'rm -rf "${T:?}"' EXIT
planted=0; fail=0
bad() { fail=$((fail + 1)); printf 'FAIL %s: %s\n' "$1" "$(printf '%s' "$2" | head -c 500)"; }
check() { python3 -B scripts/check-names.py --root "$1" 2>&1; }
track() { git -C "$1" init -q && git -C "$1" add -A; }
unseen() { grep -vxF -f "$T/before"; }

tree="$T/tree"; mkdir -p "$tree/plugins" "$tree/openai"
cp -R plugins/ccm-* "$tree/plugins/" && printf 'Notes.\n' | tee "$tree/notes.md" "$tree/README.md" "$tree/openai/notes.md" > "$tree/practice.md" && track "$tree" || { echo "FAIL: no scratch copy"; exit 1; }
check "$tree" > "$T/before"
# The three repo-wide rules may still find real leftovers in the plugins; every other rule must find nothing.
false_alarms=$(grep -vE ': (old-command|old-path|dead-file): ' "$T/before")
[ -z "$false_alarms" ] || bad "plugins/ccm-* are clean for the plugin rules" "$false_alarms"

# plant <name> <file> <line> <reason>: with the line added, all the check says beyond before is that file, that line and that reason.
plant() {
  local at out rc
  cp "$tree/$2" "$T/kept"
  printf '\n%s\n' "$3" >> "$tree/$2"; at="$2:$(grep -c '' "$tree/$2"): "
  out=$(check "$tree"); rc=$?; out=$(printf '%s\n' "$out" | unseen)
  cp "$T/kept" "$tree/$2"
  case "$rc:$out" in "1:$at"*"$4"*) ;; *) bad "$1" "exit $rc: $out"; return ;; esac
  out=$(printf '%s\n' "$out" | grep -vF "$at"); [ -z "$out" ] && planted=$((planted + 1)) || bad "$1: only that line" "$out"
}
skill=plugins/ccm-work/skills/testing-best-practices/SKILL.md; hook=plugins/ccm-guard/parts/candor/hooks/gate.sh
old=taskmaster; gone=generate.sh; dead=deference-check.sh  # spelled apart, so this file is no finding itself
plant "a dropped agent's name" "$skill" 'Hand it to the performance-engineer.' 'is not in ccm-*'
plant "a folded skill's path" "$skill" 'Read skills/yagni-check/SKILL.md first.' 'is a guide now'
plant "an old plugin given to skill-path.sh" "$skill" 'Run skill-path.sh candor straight-talk.' 'names an old plugin'
plant "an old version floor" "$skill" 'Hands-off needs task-runner ≥0.11.0.' "compares an old plugin's version"
plant "an old version floor in a script" "$hook" 'msg="taskmaster 0.61.0 or later writes it"' "compares an old plugin's version"
plant "an old install check" "$skill" 'When Taskmaster is installed, ask it.' 'asks for an old plugin'
plant "an old plugin's absence" "$skill" 'Size S, or no taskmaster: ask here.' 'asks for an old plugin'
plant "a missing path in a message" "$hook" "msg=\"Run ccm-work's scripts/gone.sh first\"" 'ccm-work has no scripts/gone.sh'
plant "a script that asks for an old plugin" "$hook" 'msg="session: candor is enabled here"' 'asks for an old plugin'
plant "a pointer to a missing README section" plugins/ccm-design/skills/in-codebase/SKILL.md 'See the notes (README, "No such part").' 'the README has no section'
plant "an old command" notes.md "Then type /$old:task and wait." "/$old:task: old-command"
plant "an old path" notes.md "It is in plugins/$old/hooks/intake.sh." "plugins/$old: old-path"
plant "a deleted build file" notes.md "Run bash scripts/$gone --check." "scripts/$gone: dead-file"
plant "a deleted harness" notes.md "Run bash scripts/smoke/validate-fixtures/$dead." "scripts/smoke/validate-fixtures/$dead: dead-file"
plant "a command no plugin ships, in practice.md" practice.md 'Then type /ccm-work:no-such-part.' 'ccm-work:no-such-part: resolves to nothing'
plant "a command no plugin ships, in README.md" README.md 'Then type /ccm-work:no-such-part.' 'ccm-work:no-such-part: resolves to nothing'
plant "a command no plugin ships, in an openai document" openai/notes.md 'Then type /ccm-work:no-such-part.' 'ccm-work:no-such-part: resolves to nothing'
plant "a command no plugin ships, in a hook's message" "$hook" 'msg="Run /ccm-work:no-such-part first"' 'ccm-work:no-such-part: resolves to nothing'
plant "a pointer to a section the root README lost" practice.md 'The checks in `README.md`, "No such part", tell them apart.' 'the README has no section'
plant "a Claude command typed as a Codex skill" practice.md 'Then type $ccm-code:review.' '$ccm-code:review: resolves to nothing'

names="/$old:task in plugins/$old/hooks"
put() { mkdir -p "$(dirname "$tree/$1")" && printf '%s\n' "$2" > "$tree/$1"; }
for f in ARCHIVE.md CHANGELOG.md plugins/ccm-code/CHANGELOG.md rationale/derivations/x.md scripts/removed-plugins.tsv; do put "$f" "$names, from scripts/$gone"; done
for f in templates/blocks/x.md scripts/smoke/ccm-install-tests.sh openai/test_port.py plugins/ccm-work/parts/task-runner/scripts/old-names.tsv tests/ccm-work/testing/x.test.sh; do put "$f" "$names"; done
put .claude-plugin/marketplace.json "{\"renames\": {\"$old\": \"ccm-work\"}}"
put openai/install.py "MOVED = {\"$old\": \"ccm-work\"}"
put notes.md "parts/$old/hooks/intake.sh writes .cc-artifacts/$old/ (rationale/derivations/x.md § plugins/$old/hooks/intake.sh; rationale/derivations/x.md § scripts/$gone); git show old-plugins:plugins/$old/README.md"
put practice.md "$(printf '## Old and new names\n\n| %s | ccm-work |\n\n## After\n\n%s' "$names" "/$old:task")"
cp scripts/check-names.py "$tree/scripts/"; git -C "$tree" add -A
out=$(check "$tree" | unseen)
[ "$out" = "practice.md:7: /$old:task: old-command: that plugin is gone" ] || bad "an old name is allowed in those places and nowhere else" "$out"

put ../small/plugins/ccm-updater/notes.md 'Notes.'; track "$T/small"
out=$(check "$T/small"); rc=$?; [ "$rc:$out" = "0:" ] || bad "a clean checkout exits 0 and says nothing" "exit $rc: $out"
mkdir "$T/none"; out=$(check "$T/none"); rc=$?; [ "$rc" = 2 ] || bad "a folder that is no checkout exits 2" "exit $rc: $out"

printf '%s planted faults reported, %s false alarms on plugins/ccm-*, %s failed\n' "$planted" "$(printf '%s' "$false_alarms" | grep -c '')" "$fail"
[ "$fail" -eq 0 ]
