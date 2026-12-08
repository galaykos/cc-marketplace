#!/usr/bin/env bash
# Drives scripts/phase.sh and the cc_phase_writer block it carries (templates/blocks/phase-writer.md): which taskmaster
# phase-sentinel.sh runs for a project, the arguments it gets, and silence when there is none. Every path has a space in it.
# The repo cases (skipped outside the marketplace repo) hold the three phase.sh copies equal and the block's drift gate.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR
here=$(cd "$(dirname "$0")" && pwd)
PLUGIN=$(cd "$here/../.." && pwd)
PH="$PLUGIN/scripts/phase.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available"; exit 0; }
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available"; exit 0; }

pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS: $1"; pass=$((pass + 1)); else echo "FAIL: $1 — want [$2], got [$3]"; fail=$((fail + 1)); fi; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
export HOME="$WS/home dir"; CFG="$HOME/.claude"; CACHE="$CFG/plugins/cache"; mkdir -p "$CACHE"
export RAN="$WS/ran log"
# PATH without claude: a directory holding it is replaced by links to everything else in it, so a jq or git beside it stays.
NOCLI=$(printf '%s' "$PATH" | tr ':' '\n' | { n=0; while IFS= read -r d || [ -n "$d" ]; do
  if [ -x "$d/claude" ]; then n=$((n + 1)); s="$WS/no cli $n"; mkdir -p "$s"
    for e in "$d"/*; do [ "${e##*/}" = claude ] || ln -s "$e" "$s/" 2>/dev/null; done; printf '%s:' "$s"
  else printf '%s:' "$d"; fi; done; }); NOCLI=${NOCLI%:}
STUB="$WS/stub bin"; mkdir -p "$STUB"

PROJ="$WS/my proj"; mkdir -p "$PROJ/app/sub dir"
git -C "$PROJ" init -q && git -C "$PROJ" config user.email t@t.t && git -C "$PROJ" config user.name t && git -C "$PROJ" commit -q --allow-empty -m init
PROJP=$(cd "$PROJ" && pwd -P)
# The caller as installed: <cache>/<marketplace>/task-runner/<version>/scripts/phase.sh, where no source sibling exists.
INST="$CACHE/mk-own/task-runner/1.0.0/scripts/phase.sh"; mkdir -p "${INST%/*}"; cp "$PH" "$INST"

# tm <marketplace>/taskmaster/<version>: a stub writer that logs its own place and its arguments.
tm() { mkdir -p "$CACHE/$1/scripts"; printf '#!/bin/sh\nprintf "%%s|%%s\\n" "%s" "$*" >> "$RAN"\n' "$1" > "$CACHE/$1/scripts/phase-sentinel.sh"; }
untm() { rm -rf "${CACHE:?}/$1"; }
# reg <projectPath> <jq rows>: installed_plugins.json, each row {id, scope, projectPath?, v}, installed at <cache>/<marketplace>/<plugin>/<v>.
reg() {
  jq -n --arg p "$1" --arg c "$CACHE" "$2"' | reduce .[] as $r ({version: 2, plugins: {}};
      .plugins[$r.id] += [{scope: $r.scope, installPath: ($c + "/" + ($r.id | split("@")[1]) + "/" + ($r.id | split("@")[0]) + "/" + $r.v)}
        + (if $r.projectPath then {projectPath: $r.projectPath} else {} end)])' > "$CFG/plugins/installed_plugins.json"
}
noreg() { rm -f "$CFG/plugins/installed_plugins.json"; }
# run <PATH> <cwd> <script> <args...>: GOT = the writers that ran (place|args), ERR = stderr, OUT = stdout, RC.
run() {
  local p=$1 wd=$2 s=$3; shift 3
  rm -f "$RAN"
  OUT=$(cd "$wd" && PATH="$p" bash "$s" "$@" 2>"$WS/err"); RC=$?
  ERR=$(cat "$WS/err"); GOT=$(cat "$RAN" 2>/dev/null | tr '\n' ' ' | sed 's/ $//')
}
W="write build --owner task-runner:run --session S1"

# ---- source checkout: the sibling taskmaster, the real writer, round trip -------------------------------------------
if [ -f "$PLUGIN/../taskmaster/scripts/phase-sentinel.sh" ]; then
  run "$NOCLI" "$PROJ/app/sub dir" "$PH" $W
  check "source checkout: the sibling taskmaster writes this session's sentinel at the project root" "0 build|S1" \
    "$RC $(jq -r '.phase + "|" + .session_id' "$PROJ/.cc-artifacts/cc-phase/S1.json" 2>/dev/null)"
  run "$NOCLI" "$PROJ" "$PH" clear --session S1
  check "source checkout: clear removes it" "0 gone" "$RC $([ -e "$PROJ/.cc-artifacts/cc-phase/S1.json" ] && echo kept || echo gone)"
  # No CLAUDE_CODE_SESSION_ID is read: the key is --session alone, and an empty one is the writer's refusal (exit 3), no file.
  run "$NOCLI" "$PROJ" "$PH" write build --owner task-runner:run --session ""
  check "no session id: --session '' is the writer's refusal (exit 3) and nothing is written" "3 0" \
    "$RC $(ls "$PROJ/.cc-artifacts/cc-phase/" 2>/dev/null | grep -c '\.json$')"
else
  echo "SKIP: no source-checkout taskmaster beside this plugin (the sibling and no-session cases)"
fi

# commands/run.md is what the model reads at the run's close: the sentinel is cleared through this script, never deleted by hand.
c=$(grep -c 'scripts/phase.sh" clear --session "${CLAUDE_SESSION_ID}"' "$PLUGIN/commands/run.md")
h=$(tr '\n' ' ' < "$PLUGIN/commands/run.md" | grep -oE 'delete[^.;)]*\.(cc-artifacts|claude)/cc-phase|\{"phase": ?"' | wc -l | tr -d ' ')
check "commands/run.md clears this session's sentinel through scripts/phase.sh, never by hand" "1 0" "$c $h"

# ---- the registry file, no CLI ---------------------------------------------------------------------------------------
tm mk-a/taskmaster/0.10.0; tm mk-z/taskmaster/0.9.0
reg "" '[{id: "taskmaster@mk-a", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-z", scope: "user", v: "0.9.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "two marketplaces, both user scope: the higher version by its directory name (mk-a 0.10.0), not by full path (mk-z 0.9.0)" \
  "0 mk-a/taskmaster/0.10.0|$W" "$RC $GOT"
check "a registry pick says nothing on stderr" "" "$ERR"
untm mk-a; untm mk-z
tm a-market/taskmaster/0.9.0; tm z-market/taskmaster/0.10.0
reg "" '[{id: "taskmaster@a-market", scope: "user", v: "0.9.0"}, {id: "taskmaster@z-market", scope: "user", v: "0.10.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "a-market 0.9.0 beside z-market 0.10.0: 0.10.0" "z-market/taskmaster/0.10.0|$W" "$GOT"

tm mk-p/taskmaster/0.1.0; tm mk-l/taskmaster/0.2.0
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-l", scope: "local", projectPath: $p, v: "0.2.0"},
      {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "scopes: this project's project-scope install beats local and user, whatever their versions" "mk-p/taskmaster/0.1.0|$W" "$GOT"
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-l", scope: "local", projectPath: $p, v: "0.2.0"}]'
run "$NOCLI" "$PROJ/app/sub dir" "$INST" $W
check "scopes: local beats user, from a subdirectory of the project" "mk-l/taskmaster/0.2.0|$W" "$GOT"
reg "$WS/another project" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "another project's project-scope install is not this project's: user scope runs" "z-market/taskmaster/0.10.0|$W" "$GOT"
ln -s "$PROJ" "$WS/link to proj"
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$WS/link to proj" "$INST" $W
check "a project reached through a symlink matches the physical projectPath" "mk-p/taskmaster/0.1.0|$W" "$GOT"
run "$NOCLI" "$WS" "$INST" $W --cwd "$PROJ"
check "--cwd names the project when the shell is elsewhere; the writer gets --cwd too" "mk-p/taskmaster/0.1.0|$W --cwd $PROJ" "$GOT"
run "$NOCLI" "$WS" "$INST" $W --cwd="$PROJ"
check "--cwd=<dir> names it as well" "mk-p/taskmaster/0.1.0|$W --cwd=$PROJ" "$GOT"
# A git worktree of the project: the project-scope install is recorded at the main checkout.
git -C "$PROJ" worktree add -q "$WS/the worktree" -b wt 2>/dev/null
run "$NOCLI" "$WS/the worktree" "$INST" $W
check "a git worktree of the project: the main checkout's project-scope install runs" "mk-p/taskmaster/0.1.0|$W" "$GOT"

# A registry installPath that no longer exists (an update moved it) is skipped, never fatal.
reg "$PROJP" '[{id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.0.1-gone"}, {id: "taskmaster@mk-l", scope: "local", projectPath: $p, v: "0.2.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "a stale project-scope installPath: the next install for this project runs" "0 mk-l/taskmaster/0.2.0|$W" "$RC $GOT"
tm mk-own/taskmaster/0.3.9; tm mk-own/taskmaster/0.3.10
reg "$PROJP" '[{id: "taskmaster@mk-own", scope: "project", projectPath: $p, v: "0.3.1-gone"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "every install for this project stale: the caller's own marketplace's newest runs (0.3.10 over 0.3.9)" "0 mk-own/taskmaster/0.3.10|$W" "$RC $GOT"

# Installs only for other projects (or recorded under a path this one does not match): the next steps run, not silence.
tm mk-own/taskmaster/0.4.0
reg "$WS/another project" '[{id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "taskmaster installed only for another project: the caller's own marketplace's copy runs" "0 mk-own/taskmaster/0.4.0|$W" "$RC $GOT"
untm mk-own/taskmaster/0.4.0

# ---- not installed: nothing runs, nothing is said, exit 0 --------------------------------------------------------------
reg "" '[{id: "task-runner@mk-own", scope: "user", v: "1.0.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "taskmaster not installed (the registry lacks it, copies sit in the cache): nothing runs, no output, exit 0" "0|||" "$RC|$GOT|$OUT|$ERR"
run "$NOCLI" "$PROJ" "$INST" clear --session S1
check "taskmaster not installed: a clear is as silent" "0|||" "$RC|$GOT|$OUT|$ERR"
for m in mk-own/taskmaster a-market z-market mk-p mk-l; do untm "$m"; done
noreg
run "$NOCLI" "$PROJ" "$INST" $W
check "no registry, no CLI, no copy anywhere: nothing runs, no output, exit 0" "0|||" "$RC|$GOT|$OUT|$ERR"

# ---- no registry file, no CLI: the caller's own marketplace, then the cache ------------------------------------------
tm mk-own/taskmaster/0.5.0; tm zz-other/taskmaster/9.9.9
run "$NOCLI" "$PROJ" "$INST" $W
check "no registry, no CLI: the caller's own marketplace's copy, not another marketplace's newer one, nothing on stderr" \
  "mk-own/taskmaster/0.5.0|$W|" "$GOT|$ERR"
untm mk-own/taskmaster; tm a-cache/taskmaster/0.10.0
run "$NOCLI" "$PROJ" "$INST" $W
check "none in its own marketplace: the plugin cache's newest by version name (zz-other 9.9.9)" "zz-other/taskmaster/9.9.9|$W" "$GOT"
case "$ERR" in *"may not be the copy Claude Code loaded"*) e=said ;; *) e="not said: $ERR" ;; esac
check "a cache-wide pick says on stderr it may not be the loaded copy" said "$e"
untm zz-other; tm z-cache/taskmaster/0.9.0
run "$NOCLI" "$PROJ" "$INST" $W
check "cache-wide: a-cache 0.10.0 beats z-cache 0.9.0 (sort -V over full paths takes z-cache)" "a-cache/taskmaster/0.10.0|$W" "$GOT"
untm a-cache; untm z-cache

# ---- the CLI, when it is on PATH --------------------------------------------------------------------------------------
tm mk-c/taskmaster/1.0.0; tm mk-f/taskmaster/2.0.0
reg "" '[{id: "taskmaster@mk-f", scope: "user", v: "2.0.0"}]'
jq -n --arg c "$CACHE" '[
  {id: "taskmaster@mk-f", scope: "user", enabled: false, projectPath: null, installPath: ($c + "/mk-f/taskmaster/2.0.0")},
  {id: "taskmaster@mk-f", scope: "local", enabled: true, projectPath: "/elsewhere", installPath: ($c + "/mk-f/taskmaster/2.0.0")},
  {id: "taskmaster@mk-c", scope: "user", enabled: true, projectPath: null, installPath: ($c + "/mk-c/taskmaster/1.0.0")}]' > "$WS/list.json"
printf '#!/bin/sh\n[ "$*" = "plugin list --json" ] && cat "%s"\n' "$WS/list.json" > "$STUB/claude"; chmod +x "$STUB/claude"
run "$STUB:$NOCLI" "$PROJ" "$INST" $W
check "with the CLI: its enabled install for this project runs, not the file's, a disabled one, or another project's" "mk-c/taskmaster/1.0.0|$W" "$GOT"
printf '#!/bin/sh\necho "not json"; exit 1\n' > "$STUB/claude"
run "$STUB:$NOCLI" "$PROJ" "$INST" $W
check "a CLI that fails: the registry file is read instead" "mk-f/taskmaster/2.0.0|$W" "$GOT"
printf '#!/bin/sh\necho "[]"\n' > "$STUB/claude"
run "$STUB:$NOCLI" "$PROJ" "$INST" $W
check "a CLI listing no taskmaster: not installed and silent, though the file and the cache have one" "0||" "$RC|$GOT|$ERR"
untm mk-c; untm mk-f; noreg

# ---- CLAUDE_CONFIG_DIR, and the block under set -euo pipefail -----------------------------------------------------------
ALT="$WS/alt config"; mkdir -p "$ALT/plugins/cache/mk-x/taskmaster/3.0.0/scripts"
printf '#!/bin/sh\nprintf "%%s|%%s\\n" alt "$*" >> "$RAN"\n' > "$ALT/plugins/cache/mk-x/taskmaster/3.0.0/scripts/phase-sentinel.sh"
jq -n --arg c "$ALT/plugins/cache" '{version: 2, plugins: {"taskmaster@mk-x": [{scope: "user", installPath: ($c + "/mk-x/taskmaster/3.0.0")}]}}' > "$ALT/plugins/installed_plugins.json"
rm -f "$RAN"; (cd "$PROJ" && CLAUDE_CONFIG_DIR="$ALT" PATH="$NOCLI" bash "$INST" $W >/dev/null 2>&1); GOT=$(cat "$RAN" 2>/dev/null)
check "CLAUDE_CONFIG_DIR: its registry and cache are the ones read" "alt|$W" "$GOT"
sed -n '/^# Shared block templates\/blocks\/state-root.md/,$p' "$PH" | sed '$d' > "$WS/block.sh"
got=$(cd "$PROJ" && PATH="$NOCLI" bash -c 'set -euo pipefail; . "$1"; p=$(cc_phase_writer "$2" "") || p=none; echo "$p"; cc_phase_writer "$2" "" >/dev/null && echo found || echo "status $?"' _ "$WS/block.sh" "$PROJ" 2>&1)
check "the block under set -euo pipefail: nothing found is status 1, and the shell lives on" "none status 1" "$(printf '%s' "$got" | tr '\n' ' ' | sed 's/ $//')"
got=$(cd "$PROJ" && PATH="$NOCLI" bash -c 'set -euo pipefail; . "$1"; cc_phase_run ""; echo "run 0"; cc_phase_run; echo "bare 0"' _ "$WS/block.sh" 2>&1)
check "cc_phase_run under set -u with no writer, and with no arguments at all: status 0, silent" "run 0 bare 0" "$(printf '%s' "$got" | tr '\n' ' ' | sed 's/ $//')"

# ---- repo checks: the copies, the drift gate and the by-hand JSON --------------------------------------------------
TOP=$(cd "$PLUGIN/../.." && pwd)
if [ -f "$TOP/templates/blocks/phase-writer.md" ] && [ -f "$TOP/scripts/lib/plugin-checks.sh" ]; then
  # phase.sh is copied whole into each plugin that writes a sentinel through taskmaster; only the pointer line differs.
  ref=$(grep -v '^# Why, limits, history: rationale/derivations/plugin-' "$PH")
  for p in git-workflow code-architecture; do
    o=$(grep -v '^# Why, limits, history: rationale/derivations/plugin-' "$TOP/plugins/$p/scripts/phase.sh" 2>/dev/null)
    check "the $p copy of phase.sh equals task-runner's but for its pointer line" same "$([ "$o" = "$ref" ] && echo same || echo differs)"
  done
  F="$WS/fx/plugins"; mkdir -p "$F/a/scripts" "$F/b/scripts"
  cp "$PH" "$F/a/scripts/phase.sh"; sed 's/sort -V | tail -n 1/sort | tail -n 1/' "$PH" > "$F/b/scripts/phase.sh"
  got=$( (. "$TOP/scripts/lib/plugin-checks.sh" && cd "$TOP" && pc_shared_blocks "$F" templates/blocks) 2>/dev/null | sed "s|$F/||")
  check "pc_shared_blocks fails a phase.sh whose cc_phase_newest drifted from the block, and only that one" "shared-block-drift b/scripts/phase.sh phase-writer.md" "$got"
  # A command, skill or agent spelling the sentinel's JSON, or deleting the file, tells the model to do by hand what only phase-sentinel.sh does.
  got=$(cd "$TOP" && for f in plugins/*/commands/*.md plugins/*/agents/*.md $(find plugins/*/skills -name '*.md' 2>/dev/null); do
    [ -f "$f" ] && tr '\n' ' ' < "$f" | grep -qE '\{ *"phase" *:|(rm( -f)?|delete) +.?\.(cc-artifacts|claude)/cc-phase' && printf '%s ' "$f"; done)
  check "no command, skill or agent spells the sentinel's JSON or deletes the file for the model" "" "$got"
else
  echo "SKIP: not in the marketplace repo — the copy, drift-gate and by-hand JSON cases"
fi

echo "---- phase.sh: $pass passed, $fail failed ----"
[ "$fail" -eq 0 ]
