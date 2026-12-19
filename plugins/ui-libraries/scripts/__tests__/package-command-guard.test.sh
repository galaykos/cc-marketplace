#!/usr/bin/env bash
# package-command-guard.test.sh — asserts hooks/package-command-guard.sh's deny / note / silent verdict per command against throwaway package.json and lockfile fixtures under mktemp.
# Misses: the host's rendering of the verdict and real registry resolution (the payload and lockfiles are hand-built).
set -u

here=$(cd "$(dirname "$0")" && pwd)
HOOK="${1:-$here/../../hooks/package-command-guard.sh}"
[ -x "$HOOK" ] || { printf 'FAIL: %s not executable\n' "$HOOK"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not installed (the hook fails open without it)"; exit 0; }

WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
export CLAUDE_PLUGIN_DATA="$WS/data"
pass=0; fail=0
verdict() { # cwd command -> deny|note|silent|bad (note: a systemMessage and no decision, 0.7.0)
  local out d
  out=$(jq -cn --arg c "$2" --arg d "$1" '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:$c},cwd:$d}' | "$HOOK")
  [ -z "$out" ] && { echo silent; return; }
  [ "$(printf '%s\n' "$out" | wc -l)" -eq 1 ] || { echo bad; return; }
  d=$(printf '%s' "$out" | jq -r 'if .hookSpecificOutput.permissionDecision then .hookSpecificOutput.permissionDecision elif (.systemMessage | length > 0) and .systemMessage == .hookSpecificOutput.additionalContext then "note" else "bad" end' 2>/dev/null)
  case "$d" in deny|note) echo "$d" ;; *) echo bad ;; esac
}
expect() { # want label cwd command
  local got; got=$(verdict "$3" "$4")
  if [ "$got" = "$1" ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$2"
  else fail=$((fail+1)); printf 'FAIL  %s (want %s, got %s)\n' "$2" "$1" "$got"; fi
}

# --- Astryx ---
mkdir -p "$WS/nocli" "$WS/dep" "$WS/devdep" "$WS/mono/packages/web"
echo '{"dependencies":{"@astryxdesign/core":"^0.7.0"}}' > "$WS/nocli/package.json"
echo '{"dependencies":{"@astryxdesign/cli":"^0.7.0"}}' > "$WS/dep/package.json"
echo '{"devDependencies":{"@astryxdesign/cli":"^0.7.0"}}' > "$WS/devdep/package.json"
echo '{"devDependencies":{"@astryxdesign/cli":"^0.7.0"}}' > "$WS/mono/package.json"
echo '{"name":"web"}' > "$WS/mono/packages/web/package.json"
expect deny   'astryx: npx astryx init, no CLI declared'                  "$WS/nocli" 'npx astryx init'
expect deny   'astryx: npx -y astryx, no CLI declared'                    "$WS/nocli" 'npx -y astryx component Button'
expect deny   'astryx: bunx astryx, no CLI declared'                      "$WS/nocli" 'bunx astryx doctor'
expect deny   'astryx: npm exec astryx, no CLI declared'                  "$WS/nocli" 'npm exec astryx -- init'
expect deny   'astryx: after a cd into the project'                       "$WS" 'cd nocli && npx astryx init'
expect silent 'astryx: npx @astryxdesign/cli (the fix itself)'            "$WS/nocli" 'npx @astryxdesign/cli init'
expect silent 'astryx: CLI in dependencies'                               "$WS/dep" 'npx astryx init'
expect silent 'astryx: CLI in devDependencies'                            "$WS/devdep" 'npx astryx template --list'
expect silent 'astryx: CLI declared at the monorepo root'                 "$WS/mono/packages/web" 'npx astryx init'
expect deny   'astryx: astryx@latest names the registry package'          "$WS/dep" 'npx astryx@latest init'
expect deny   'astryx: pnpm dlx always fetches'                           "$WS/dep" 'pnpm dlx astryx init'
expect silent 'astryx: pnpm exec runs the local bin'                      "$WS/dep" 'pnpm exec astryx init'
expect silent 'astryx: grep for the word'                                 "$WS/nocli" 'grep -rn "npx astryx" src'

# --- PrimeReact ---
mkdir -p "$WS/npm10" "$WS/npm11" "$WS/pnpm10" "$WS/yarn10" "$WS/berry10" "$WS/bun10" "$WS/nolock"
echo '{"lockfileVersion":3,"packages":{"node_modules/primereact":{"version":"10.9.9"}}}' > "$WS/npm10/package-lock.json"
echo '{"lockfileVersion":3,"packages":{"node_modules/primereact":{"version":"11.2.3"}}}' > "$WS/npm11/package-lock.json"
printf 'lockfileVersion: %s\n\npackages:\n\n  primereact@10.9.9:\n    resolution: {integrity: x}\n' "'9.0'" > "$WS/pnpm10/pnpm-lock.yaml"
printf '"@primereact/ui@^11.0.0":\n  version "11.2.3"\n\nprimereact@^10.9.0:\n  version "10.9.9"\n' > "$WS/yarn10/yarn.lock"
printf '"primereact@npm:^10.9.0":\n  version: 10.9.9\n' > "$WS/berry10/yarn.lock"
printf '{\n  "packages": {\n    "primereact": ["primereact@10.9.9", "", {}, "sha512-x"],\n  }\n}\n' > "$WS/bun10/bun.lock"
expect note   'primereact: npm install primereact on a v10 lock'          "$WS/npm10" 'npm install primereact'
expect note   'primereact: npm i primereact@latest'                       "$WS/npm10" 'npm i primereact@latest'
expect note   'primereact: pnpm add primereact@11'                        "$WS/pnpm10" 'pnpm add primereact@11'
expect note   'primereact: yarn add @primereact/ui (classic lock)'        "$WS/yarn10" 'yarn add @primereact/ui'
expect note   'primereact: yarn add primereact@^11 (berry lock)'          "$WS/berry10" 'yarn add primereact@^11.1.0'
expect note   'primereact: bun add @primeuix/themes@3'                    "$WS/bun10" 'bun add @primeuix/themes@3'
expect note   'primereact: npm install @primeuix/themes bare (latest 3)'  "$WS/npm10" 'npm install @primeuix/themes'
expect silent 'primereact: pinned primereact@^10'                         "$WS/npm10" 'npm install primereact@^10'
expect silent 'primereact: primereact@v10-stable'                         "$WS/npm10" 'npm install primereact@v10-stable'
expect silent 'primereact: lock already on 11'                            "$WS/npm11" 'npm install @primereact/ui'
expect silent 'primereact: no lockfile at all'                            "$WS/nolock" 'npm install primereact'
expect silent 'primereact: an unrelated package on a v10 lock'          "$WS/yarn10" 'yarn add primeicons'
mkdir -p "$WS/scoped10"; printf '"@primereact/core@^10.0.0":\n  version "10.0.0"\n' > "$WS/scoped10/yarn.lock"
printf 'packages:\n\n  /@primereact/core@10.0.0:\n    resolution: {integrity: x}\n' > "$WS/scoped10/pnpm-lock.yaml"
expect silent 'primereact: a scoped @primereact/* 10.x entry is not primereact' "$WS/scoped10" 'npm install primereact'
expect silent 'primereact: npm ls is not an install'                      "$WS/npm10" 'npm ls primereact'
expect silent 'primereact: @primeuix/themes@^1 is not the v11 pair'       "$WS/npm10" 'npm install @primeuix/themes@^1'
msg=$(jq -cn --arg d "$WS/npm10" '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:"npm install primereact"},cwd:$d}' | CLAUDE_PLUGIN_DATA="$WS/npm10/package-lock.json/x" "$HOOK" | jq -r '.systemMessage')
case "$msg" in
  *"primereact@^10"*"only when neither held another change, then reinstall"*) pass=$((pass+1)); echo 'PASS  primereact: with no copy possible, the note undoes with a v10 install, and with git only when nothing else changed' ;;
  *) fail=$((fail+1)); echo "FAIL  primereact: the note's undo: $msg" ;;
esac

mkdir -p "$WS/undo/web"
echo '{"name":"app","dependencies":{"left-pad":"^1.3.0"}}' > "$WS/undo/package.json"
echo '{"name":"web","dependencies":{"primereact":"^10.9.0"}}' > "$WS/undo/web/package.json"
echo '{"lockfileVersion":3,"packages":{"node_modules/primereact":{"version":"10.9.9"}}}' > "$WS/undo/package-lock.json"
cp -R "$WS/undo" "$WS/undo.orig"
copy_back() { # label cwd command [text the note holds]: after a simulated install, the note's own cp -R puts $WS/undo back byte for byte
  local msg back f
  msg=$(jq -cn --arg c "$3" --arg d "$2" '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:$c},cwd:$d}' | "$HOOK" | jq -r '.systemMessage')
  for f in package.json web/package.json package-lock.json; do echo '{"primereact":"11.2.3"}' > "$WS/undo/$f"; done
  back=$(printf '%s' "$msg" | sed -n 's/.*undo it exactly with `\(cp -R [^`]*\)`, then `npm install` in .*/\1/p')
  if [ -n "$back" ] && eval "$back" && diff -r "$WS/undo.orig" "$WS/undo" >/dev/null && case "$msg" in *"${4:-}"*) true ;; *) false ;; esac; then pass=$((pass+1)); echo "PASS  primereact: $1"
  else fail=$((fail+1)); echo "FAIL  primereact: $1: $msg"; fi
}
copy_back "the note's copy-back restores both package.json files and the lockfile byte for byte" "$WS/undo/web" 'npm install primereact@latest'
echo '{"name":"app","workspaces":["web"]}' | tee "$WS/undo/package.json" > "$WS/undo.orig/package.json"
copy_back "an install run from the workspace root with -w restores the workspace's package.json too, and the note says every one was copied" "$WS/undo" 'npm install primereact@latest -w web' "every package.json under $WS/undo and the lockfile were copied"

out=$(printf 'not json' | "$HOOK"; echo "rc=$?")
if [ "$out" = "rc=0" ]; then pass=$((pass+1)); echo 'PASS  malformed payload: silent, exit 0'
else fail=$((fail+1)); echo "FAIL  malformed payload: $out"; fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
