#!/usr/bin/env bash
# ccm-edits-tests.sh — checks the fixes only the ccm-* build has (scripts/ccm-edits/*.txt): how the build applies them, then one check per script or hook fix from scripts/ccm-edits/tests/*.sh against a fresh build.
# Misses: text-only edits (the build's own checks read them), whether a description triggers, and Chrome, Node or ffmpeg cases on a machine without them.
set -u
cd "$(dirname "$0")/../.." || exit 2
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_CODE_SESSION_ID
for tool in jq git python3 node; do command -v "$tool" >/dev/null 2>&1 || { echo "FAIL: $tool not on PATH"; exit 1; }; done
REPO=$PWD
T=$(mktemp -d) || exit 2
# The guards treat a path under the temp root as scratch, so the project sits elsewhere.
mkdir -p "$HOME/.cache" && P=$(mktemp -d "$HOME/.cache/ccm-edits.XXXXXX") || exit 2
trap 'rm -rf "${T:?}" "${P:?}"' EXIT
git -C "$P" init -q
pass=0; fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL %s: %s\n' "$1" "$(printf '%s' "$2" | head -c 600)"; }

out=$(python3 scripts/build-ccm.py --out "$T/ccm" 2>&1) || { echo "FAIL build: $out"; exit 1; }
work=$T/ccm/ccm-work code=$T/ccm/ccm-code design=$T/ccm/ccm-design guard=$T/ccm/ccm-guard

# refused <name> <reason> <edits text>: a build with these edits stops and says why.
refused() {
  local say; mkdir -p "$T/edits"; printf '%s\n' "$3" > "$T/edits/x.txt"
  say=$(python3 scripts/build-ccm.py --edits "$T/edits" --out "$T/refused" 2>&1) && { bad "$1" "it built"; return; }
  case "$say" in *"$2"*) ok ;; *) bad "$1" "$say" ;; esac
}
at='@@ ccm-guard/skills/straight-talk/SKILL.md'
refused "an edit whose old text is gone stops the build" 'the old text is there 0 times' "$at"$'\n<old>\nno such words here\n<new>\nx\n<end>'
refused "an edit whose old text is ambiguous stops the build" 'times: ' "$at"$'\n<old>\nthe\n<new>\nx\n<end>'
refused "a block without an end stops the build" 'has no <end>' "$at"$'\n<old>\nthe\n<new>\nx'
refused "text outside a block stops the build" 'is outside a block' "$at"$'\nstray words'
refused "an edit to a file that is not built stops the build" 'the old text is there 0 times' $'@@ ccm-guard/skills/gone/SKILL.md\n<old>\nx\n<new>\ny\n<end>'

# route <project> <file>: what the file nudge says after an edit, in the session named by S; a skill is named once per session.
S=one
route() {
  jq -cn --arg d "$1" --arg f "$1/$2" --arg s "$S" '{session_id:$s,transcript_path:($d+"/"+$s+".jsonl"),cwd:$d,hook_event_name:"PostToolUse",tool_name:"Edit",tool_input:{file_path:$f,old_string:"a",new_string:"b"},tool_response:{success:true}}' \
    | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$1" bash "$guard/parts/skill-router/hooks/route.sh" 2>&1
}
said() { # <name> <project> <file> <wanted> [<unwanted>]
  local out; out=$(route "$2" "$3"); case "$out" in *"$4"*) ;; *) bad "$1" "$out"; return ;; esac
  [ -n "${5:-}" ] && case "$out" in *"$5"*) bad "$1" "$out"; return ;; esac
  ok
}
new() { mkdir -p "$P/$1" && git -C "$P/$1" init -q; printf '%s' "$P/$1"; }
put() { mkdir -p "$(dirname "$1")"; printf '%b' "$2" > "$1"; }

m=$(new mui); put "$m/package.json" '{"dependencies":{"@mui/material":"7.0.0","react":"19.0.0"}}'; put "$m/src/Grid.tsx" 'import { Box } from "@mui/material"\nexport const G = () => <Box/>\n'
said "a manifest that lists MUI draws package hygiene, not the MUI guide" "$m" package.json package-hygiene mui-best-practices
said "a component that imports MUI draws the MUI guide" "$m" src/Grid.tsx mui-best-practices
g=$(new golang); put "$g/go.mod" 'module x\n'; put "$g/q.sql" 'select 1;\n'; put "$g/compose.yaml" 'services:\n  db:\n    image: postgres:18\n'
said "a Postgres project draws the SQL skill without the MariaDB guide" "$g" q.sql sql-best-practices mariadb
said "compose.yaml draws the Docker skill" "$g" compose.yaml docker-best-practices
put "$g/main.tf" 'resource "x" "y" {}\n'; put "$g/.gitlab-ci.yml" 'build: {}\n'
said "Terraform draws the DevOps skill" "$g" main.tf devops-practices
S=two said "GitLab CI draws the DevOps skill" "$g" .gitlab-ci.yml devops-practices
put "$g/store_test.go" 'package x\n'; said "a Go test draws the testing skill" "$g" store_test.go testing-best-practices
put "$g/src/admin/service.py" 'x = 1\n'; out=$(route "$g" src/admin/service.py); case "$out" in *information-design*) bad "a script under admin/ is no dense screen" "$out" ;; *) ok ;; esac
w=$(new workspace); put "$w/package.json" '{"private":true}'; put "$w/apps/web/package.json" '{"dependencies":{"next":"16.0.0"}}'; put "$w/apps/web/app/page.tsx" 'export default () => null\n'
said "a workspace app draws its own stack's skill" "$w" apps/web/app/page.tsx nextjs-best-practices

prime() { jq -cn --arg d "$1" '{session_id:"p",cwd:$d,source:"startup",hook_event_name:"SessionStart"}' | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$1" bash "$guard/parts/skill-router/hooks/prime.sh" 2>&1; }
for d in "$m" "$(new empty)"; do out=$(prime "$d"); case "$out" in *'a question or a plan included, load that skill before you answer.'*) ok ;; *) bad "a session starts with the rule for questions" "$out" ;; esac; done

for t in "$REPO"/scripts/ccm-edits/tests/*.sh; do before=$((pass + fail)); . "$t"; [ $((pass + fail)) -gt "$before" ] || bad "${t##*/}" "it ran no check"; cd "$REPO" || exit 2; done

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
