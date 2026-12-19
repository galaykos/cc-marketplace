#!/usr/bin/env bash
# Drives scripts/phase.sh and the phase-writer block it carries: which taskmaster phase-sentinel.sh runs for a project, the
# arguments it gets, and the block's fallback writer when none runs. Every path has a space in it. The repo cases (skipped outside
# the marketplace repo) hold the three phase.sh copies equal, the block's drift gate, and a real reader of the fallback's file.
set -u
unset CLAUDE_PROJECT_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR
here=$(cd "$(dirname "$0")" && pwd)
PLUGIN=$(cd "$here/../.." && pwd)
PH="$PLUGIN/scripts/phase.sh"
TOP=$(cd "$PLUGIN/../.." && pwd)

pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS: $1"; pass=$((pass + 1)); else echo "FAIL: $1 — want [$2], got [$3]"; fail=$((fail + 1)); fi; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT

# ---- repo checks, no jq needed: the copies and the drift gate -------------------------------------------------------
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
else
  echo "SKIP: not in the marketplace repo — the copy and drift-gate cases"
fi
# The close clears the sentinel through this script, never by hand: run-close.md calls scripts/close-run.sh with the session (0.68.13),
#   and close-run.sh calls phase.sh clear (close-run.test.sh proves the file goes).
CLOSE="$PLUGIN/skills/task-execution/references/run-close.md"
c=$(grep -c 'scripts/close-run.sh" --session "${CLAUDE_SESSION_ID}"' "$CLOSE")
s=$(grep -c '"$here/phase.sh" clear --session' "$PLUGIN/scripts/close-run.sh")
h=$(cat "$PLUGIN/commands/run.md" "$CLOSE" | tr '\n' ' ' | grep -oE '(rm|delete|remove)[^|]{0,80}cc-phase/|\{ *"phase" *:' | wc -l | tr -d ' ')
check "the close clears this session's sentinel through scripts/phase.sh (run-close.md calls close-run.sh), never by hand" "1 1 0" "$c $s $h"

command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available — the resolver cases"; echo "---- phase.sh: $pass passed, $fail failed ----"; [ "$fail" -eq 0 ]; exit; }
command -v git >/dev/null 2>&1 || { echo "SKIP: git not available — the resolver cases"; echo "---- phase.sh: $pass passed, $fail failed ----"; [ "$fail" -eq 0 ]; exit; }

export HOME="$WS/home dir"; CFG="$HOME/.claude"; CACHE="$CFG/plugins/cache"; mkdir -p "$CACHE"
export RAN="$WS/ran log"
# path_without <name>...: PATH with those commands left out; a directory holding one is replaced by links to everything else in it.
path_without() {
  printf '%s' "$PATH" | tr ':' '\n' | { n=0; while IFS= read -r d || [ -n "$d" ]; do
    hit=0; for x in "$@"; do [ -x "$d/$x" ] && hit=1; done
    if [ "$hit" = 1 ]; then n=$((n + 1)); s="$WS/path $*$n"; mkdir -p "$s"
      for e in "$d"/*; do keep=1; for x in "$@"; do [ "${e##*/}" = "$x" ] && keep=0; done; [ "$keep" = 0 ] || ln -s "$e" "$s/" 2>/dev/null; done
      printf '%s:' "$s"
    else printf '%s:' "$d"; fi; done; } | sed 's/:$//'
}
NOCLI=$(path_without claude)
STUB="$WS/stub bin"; mkdir -p "$STUB"

PROJ="$WS/my proj"; mkdir -p "$PROJ/app/sub dir"
git -C "$PROJ" init -q && git -C "$PROJ" config user.email t@t.t && git -C "$PROJ" config user.name t && git -C "$PROJ" commit -q --allow-empty -m init
PROJP=$(cd "$PROJ" && pwd -P)
SF="$PROJ/.cc-artifacts/cc-phase/S1.json"
# The caller as installed: <cache>/<marketplace>/task-runner/<version>/scripts/phase.sh, where no source sibling exists.
INST="$CACHE/mk-own/task-runner/1.0.0/scripts/phase.sh"; mkdir -p "${INST%/*}"; cp "$PH" "$INST"

# tm <marketplace>/taskmaster/<version>: a stub writer that logs its place and arguments and writes or clears the session's file as
# the real one does; tm_mute: one that exits 0 and writes nothing, as a taskmaster before 0.56.0 did.
cat > "$WS/stub writer" <<'EOF_STUB'
#!/bin/bash
printf '%s|%s\n' "@LABEL@" "$*" >> "$RAN"
c=${1:-}; p=${2:-}; o=""; s=""; d=$PWD; prev=""
for a in "$@"; do case $prev in --owner) o=$a ;; --session) s=$a ;; --cwd) d=$a ;; esac; case $a in --cwd=*) d=${a#--cwd=} ;; esac; prev=$a; done
r=$(cd "$d" && git rev-parse --show-toplevel 2>/dev/null || pwd)
[ "$c" = write ] && mkdir -p "$r/.cc-artifacts/cc-phase" && printf '{"phase":"%s","owner":"%s","session_id":"%s","started_at":"%s"}\n' "$p" "$o" "$s" "$(date +%s)-$$" > "$r/.cc-artifacts/cc-phase/$s.json"
[ "$c" = clear ] && rm -f "$r/.cc-artifacts/cc-phase/$s.json"
exit 0
EOF_STUB
tm() { mkdir -p "$CACHE/$1/scripts"; sed "s|@LABEL@|$1|" "$WS/stub writer" > "$CACHE/$1/scripts/phase-sentinel.sh"; }
tm_mute() { mkdir -p "$CACHE/$1/scripts"; printf '#!/bin/sh\nprintf "%%s|%%s\\n" "%s" "$*" >> "$RAN"\n' "$1" > "$CACHE/$1/scripts/phase-sentinel.sh"; }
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
phase_of() { sed -n 's/.*"phase":"\([^"]*\)","owner":"\([^"]*\)","session_id":"\([^"]*\)".*/\1|\2|\3/p' "$1" 2>/dev/null; }
W="write build --owner task-runner:run --session S1"

# ---- source checkout: the sibling taskmaster, the real writer, round trip -----------------------------------------
if [ -f "$PLUGIN/../taskmaster/scripts/phase-sentinel.sh" ]; then
  run "$NOCLI" "$PROJ/app/sub dir" "$PH" $W
  check "source checkout: the sibling taskmaster writes this session's sentinel at the project root" "0 build|task-runner:run|S1" "$RC $(phase_of "$SF")"
  run "$NOCLI" "$PROJ" "$PH" clear --session S1
  check "source checkout: clear removes it" "0 gone" "$RC $([ -e "$SF" ] && echo kept || echo gone)"
  # No CLAUDE_CODE_SESSION_ID is read: the key is --session alone, and an empty one is the writer's refusal (exit 3), no file.
  run "$NOCLI" "$PROJ" "$PH" write build --owner task-runner:run --session ""
  check "no session id: --session '' is the writer's refusal (exit 3) and nothing is written" "3 0" \
    "$RC $(ls "$PROJ/.cc-artifacts/cc-phase/" 2>/dev/null | grep -c '\.json$')"
else
  echo "SKIP: no source-checkout taskmaster beside this plugin (the sibling and no-session cases)"
fi

# ---- the registry file, no CLI -------------------------------------------------------------------------------------
tm mk-a/taskmaster/0.10.0; tm mk-z/taskmaster/0.9.0
reg "" '[{id: "taskmaster@mk-a", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-z", scope: "user", v: "0.9.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "two marketplaces, both user scope: the higher version by its directory name (mk-a 0.10.0), not by full path (mk-z 0.9.0)" \
  "0 mk-a/taskmaster/0.10.0|$W" "$RC $GOT"
check "a registry pick says nothing on stderr, and the writer's file stands" "|build|task-runner:run|S1" "$ERR|$(phase_of "$SF")"
untm mk-a; untm mk-z
tm a-market/taskmaster/0.9.0; tm z-market/taskmaster/0.10.0
reg "" '[{id: "taskmaster@a-market", scope: "user", v: "0.9.0"}, {id: "taskmaster@z-market", scope: "user", v: "0.10.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "a-market 0.9.0 beside z-market 0.10.0: 0.10.0" "z-market/taskmaster/0.10.0|$W" "$GOT"

tm mk-p/taskmaster/0.1.0; tm mk-l/taskmaster/0.2.0
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"},
      {id: "taskmaster@mk-l", scope: "local", projectPath: $p, v: "0.2.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "scopes: this project's local install beats project and user, as Claude Code's settings rank them" "mk-l/taskmaster/0.2.0|$W" "$GOT"
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ/app/sub dir" "$INST" $W
check "scopes: project beats user, from a subdirectory of the project" "mk-p/taskmaster/0.1.0|$W" "$GOT"
reg "$WS/another project" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "another project's project-scope install is not this project's: user scope runs" "z-market/taskmaster/0.10.0|$W" "$GOT"
reg "$PROJ/app/sub dir" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ/app/sub dir" "$INST" $W
check "an install recorded from a subdirectory matches when the shell is there" "mk-p/taskmaster/0.1.0|$W" "$GOT"
ln -s "$PROJ" "$WS/link to proj"
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$WS/link to proj" "$INST" $W
check "a project reached through a symlink matches the physical projectPath" "mk-p/taskmaster/0.1.0|$W" "$GOT"
run "$NOCLI" "$WS" "$INST" $W --cwd "$PROJ"
check "--cwd names the project when the shell is elsewhere; the writer gets --cwd too" "mk-p/taskmaster/0.1.0|$W --cwd $PROJ" "$GOT"
run "$NOCLI" "$WS" "$INST" $W --cwd="$PROJ"
check "--cwd=<dir> names it as well" "mk-p/taskmaster/0.1.0|$W --cwd=$PROJ" "$GOT"
# A git worktree shares the main checkout's tracked settings (a project-scope install), not its untracked local ones.
git -C "$PROJ" worktree add -q "$WS/the worktree" -b wt 2>/dev/null
run "$NOCLI" "$WS/the worktree" "$INST" $W
check "a git worktree of the project: the main checkout's project-scope install runs" "mk-p/taskmaster/0.1.0|$W" "$GOT"
reg "$PROJP" '[{id: "taskmaster@z-market", scope: "user", v: "0.10.0"}, {id: "taskmaster@mk-l", scope: "local", projectPath: $p, v: "0.2.0"}]'
run "$NOCLI" "$WS/the worktree" "$INST" $W
check "a git worktree: the main checkout's local install is not the worktree's; user scope runs" "z-market/taskmaster/0.10.0|$W" "$GOT"
# installed_plugins.json version 1: each plugin's value one object, no scope: read as a user install.
jq -n --arg c "$CACHE" '{version: 1, plugins: {"taskmaster@mk-l": {version: "0.2.0", installPath: ($c + "/mk-l/taskmaster/0.2.0")}}}' > "$CFG/plugins/installed_plugins.json"
run "$NOCLI" "$PROJ" "$INST" $W
check "a version-1 registry (one object per plugin, no scope): its install runs as a user one" "mk-l/taskmaster/0.2.0|$W" "$GOT"

# A registry installPath that no longer exists (an update moved it) is skipped, never fatal.
reg "$PROJP" '[{id: "taskmaster@mk-l", scope: "local", projectPath: $p, v: "0.0.1-gone"}, {id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "a stale local installPath: the next install for this project runs" "0 mk-p/taskmaster/0.1.0|$W" "$RC $GOT"
tm mk-own/taskmaster/0.3.9; tm mk-own/taskmaster/0.3.10
reg "$PROJP" '[{id: "taskmaster@mk-own", scope: "project", projectPath: $p, v: "0.3.1-gone"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "every install for this project stale: the caller's own marketplace's newest runs (0.3.10 over 0.3.9)" "0 mk-own/taskmaster/0.3.10|$W" "$RC $GOT"
reg "$WS/another project" '[{id: "taskmaster@mk-p", scope: "project", projectPath: $p, v: "0.1.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "taskmaster installed only for another project: the caller's own marketplace's copy runs" "0 mk-own/taskmaster/0.3.10|$W" "$RC $GOT"

# ---- not installed: no writer runs, the block's fallback writes the same file, silently -----------------------------
rm -f "$SF"
reg "" '[{id: "task-runner@mk-own", scope: "user", v: "1.0.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
check "taskmaster not installed (the registry lacks it, copies sit in the cache): no writer runs, nothing is said, exit 0" "0|||" "$RC|$GOT|$OUT|$ERR"
check "taskmaster not installed: the fallback writes this session's build sentinel, with a started_at" "build|task-runner:run|S1 1" \
  "$(phase_of "$SF") $(grep -c '"started_at":"[0-9T:Z-]*"}' "$SF" 2>/dev/null)"
check "the fallback leaves the sentinel directory ignoring itself in git" "*" "$(cat "$PROJ/.cc-artifacts/cc-phase/.gitignore" 2>/dev/null)"
run "$NOCLI" "$PROJ" "$INST" clear --session S1
check "taskmaster not installed: a clear removes the fallback's file, silently" "0||gone" "$RC|$ERR|$([ -e "$SF" ] && echo kept || echo gone)"
run "$NOCLI" "$PROJ" "$INST" write biuld --owner task-runner:run --session S1
check "the fallback refuses a phase outside the arc (exit 3) and writes nothing" "3 gone" "$RC $([ -e "$SF" ] && echo kept || echo gone)"
run "$NOCLI" "$PROJ" "$INST" write build --owner task-runner:run
check "the fallback refuses a write without --session (exit 3)" "3" "$RC"
for m in mk-own/taskmaster a-market z-market mk-p mk-l; do untm "$m"; done
noreg
run "$NOCLI" "$PROJ" "$INST" $W
check "no registry, no CLI, no copy anywhere: the fallback writes, nothing is said, exit 0" "0|||build|task-runner:run|S1" "$RC|$GOT|$ERR|$(phase_of "$SF")"
rm -f "$SF"

# ---- a writer that exits 0 and leaves no per-session file (a taskmaster before 0.56.0) --------------------------------
tm_mute mk-old/taskmaster/0.55.0
reg "" '[{id: "taskmaster@mk-old", scope: "user", v: "0.55.0"}]'
run "$NOCLI" "$PROJ" "$INST" $W
case "$ERR" in *"wrote no per-session sentinel"*) e=said ;; *) e="not said: $ERR" ;; esac
check "a writer that leaves no per-session file: it ran, the fallback writes the file and says so on stderr" "0 mk-old/taskmaster/0.55.0|$W build|task-runner:run|S1 said" \
  "$RC $GOT $(phase_of "$SF") $e"
untm mk-old; noreg; rm -f "$SF"

# ---- no registry file, no CLI: the caller's own marketplace, then the cache ----------------------------------------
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

# ---- no jq: the registry is not read, so the marketplace copy runs even where the registry says not installed ---------
tm mk-own/taskmaster/0.6.0
reg "" '[{id: "task-runner@mk-own", scope: "user", v: "1.0.0"}]'
NOJQ=$(path_without claude jq)
if (PATH="$NOJQ"; command -v jq >/dev/null 2>&1); then check "no-jq PATH" "no jq" "jq still found"
else
  run "$NOJQ" "$PROJ" "$INST" $W
  check "no jq: the registry is not read; the caller's own marketplace's copy runs" "0 mk-own/taskmaster/0.6.0|$W" "$RC $GOT"
fi
untm mk-own/taskmaster; noreg

# ---- the CLI, when it is on PATH ----------------------------------------------------------------------------------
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
printf '#!/bin/sh\nexec sleep 60\n' > "$STUB/claude"
s0=$(date +%s); run "$STUB:$NOCLI" "$PROJ" "$INST" $W; took=$(( $(date +%s) - s0 ))
check "a CLI that hangs is ended after its timeout and the registry file is read" "mk-f/taskmaster/2.0.0|$W under 30 s" \
  "$GOT $([ "$took" -lt 30 ] && echo 'under 30 s' || echo "took $took s")"
printf '#!/bin/sh\necho "[]"\n' > "$STUB/claude"
run "$STUB:$NOCLI" "$PROJ" "$INST" $W
check "a CLI listing no taskmaster: not installed, though the file and the cache have one; the fallback writes" "0||build" "$RC|$GOT|$(phase_of "$SF" | cut -d'|' -f1)"
untm mk-c; untm mk-f; noreg; rm -f "$SF"

# ---- CLAUDE_CONFIG_DIR, and the block under set -euo pipefail --------------------------------------------------------
ALT="$WS/alt config"; mkdir -p "$ALT/plugins/cache/mk-x/taskmaster/3.0.0/scripts"
printf '#!/bin/sh\nprintf "%%s|%%s\\n" alt "$*" >> "$RAN"\n' > "$ALT/plugins/cache/mk-x/taskmaster/3.0.0/scripts/phase-sentinel.sh"
jq -n --arg c "$ALT/plugins/cache" '{version: 2, plugins: {"taskmaster@mk-x": [{scope: "user", installPath: ($c + "/mk-x/taskmaster/3.0.0")}]}}' > "$ALT/plugins/installed_plugins.json"
rm -f "$RAN"; (cd "$PROJ" && CLAUDE_CONFIG_DIR="$ALT" PATH="$NOCLI" bash "$INST" $W >/dev/null 2>&1); GOT=$(cat "$RAN" 2>/dev/null)
check "CLAUDE_CONFIG_DIR: its registry and cache are the ones read" "alt|$W" "$GOT"
rm -f "$SF"
sed -n '/^# Shared block templates\/blocks\/state-root.md/,$p' "$PH" | sed '$d' > "$WS/block.sh"
got=$(cd "$PROJ" && PATH="$NOCLI" bash -c 'set -euo pipefail; . "$1"; p=$(cc_phase_writer "$2" "") || p=none; echo "$p"; cc_phase_writer "$2" "" >/dev/null && echo found || echo "status $?"' _ "$WS/block.sh" "$PROJ" 2>&1)
check "the block under set -euo pipefail: nothing found is status 1, and the shell lives on" "none status 1" "$(printf '%s' "$got" | tr '\n' ' ' | sed 's/ $//')"
got=$(cd "$PROJ" && PATH="$NOCLI" bash -c 'set -euo pipefail; . "$1"; cc_phase_run ""; echo "run 0"; cc_phase_run; echo "bare 0"; cc_phase_run "" write build --owner x:y --session U1; echo "fallback 0"' _ "$WS/block.sh" 2>&1)
check "cc_phase_run under set -euo pipefail: no arguments, no writer, and the fallback, each status 0" "run 0 bare 0 fallback 0 build" \
  "$(printf '%s' "$got" | tr '\n' ' ' | sed 's/ $//') $(phase_of "$PROJ/.cc-artifacts/cc-phase/U1.json" | cut -d'|' -f1)"

# ---- a real reader takes the fallback's file as the build phase -----------------------------------------------------
RH="$TOP/plugins/taskmaster/hooks/remind.sh"
if [ -f "$RH" ]; then
  RP="$WS/reader proj"; mkdir -p "$RP"; git -C "$RP" init -q
  say() { printf '{"hook_event_name":"UserPromptSubmit","prompt":"build a login page","cwd":"%s","session_id":"R1","transcript_path":"/nowhere/R1.jsonl"}' "$RP" \
    | CLAUDE_PLUGIN_ROOT="$TOP/plugins/taskmaster" TMPDIR="$(mktemp -d "$WS/tmp.XXXXXX")" bash "$RH" 2>/dev/null; }
  before=$(say)
  (cd "$RP" && PATH="$NOCLI" bash "$INST" write build --owner task-runner:run --session R1 >/dev/null 2>&1)
  after=$(say)
  check "taskmaster's remind.sh speaks with no sentinel and stands down on the fallback's build sentinel" "spoke silent" \
    "$([ -n "$before" ] && echo spoke || echo silent) $([ -n "$after" ] && echo spoke || echo silent)"
else
  echo "SKIP: not in the marketplace repo — the real-reader case"
fi

echo "---- phase.sh: $pass passed, $fail failed ----"
[ "$fail" -eq 0 ]
